import asyncio
import json
import math
import socket
import sys
import threading
import xml.etree.ElementTree as ET

SEGMENT_IDS = {
    "Hips": 1,
    "Spine": 2,
    "Spine2": 3,
    "Neck": 4,
    "Head": 5,
    "LeftShoulder": 6,
    "LeftArm": 7,
    "LeftForeArm": 8,
    "LeftHand": 9,
    "RightShoulder": 10,
    "RightArm": 11,
    "RightForeArm": 12,
    "RightHand": 13,
    "LeftUpLeg": 14,
    "LeftLeg": 15,
    "LeftFoot": 16,
    "RightUpLeg": 17,
    "RightLeg": 18,
    "RightFoot": 19,
    # Segmenter som ikke forekommer i godot skjelettet, men som det hadde vært trist å forkaste fullstendig
    "Spine1": 20,
    "LeftForeArmRoll": 21,
    "RightForeArmRoll": 22,
    "LeftToeBase": 23,
    "RightToeBase": 24,
}

UDP_TARGET = (
    "127.0.0.1",
    9000,
)  # target port for UDP, der godot lytter for live posisjoner
MM_TO_M = 0.001

HIPS, LEFT_UPLEG, RIGHT_UPLEG = (
    SEGMENT_IDS["Hips"],
    SEGMENT_IDS["LeftUpLeg"],
    SEGMENT_IDS["RightUpLeg"],
)


# hjelpere for quaternions (x, y, z, w)
def qmul(a, b):
    ax, ay, az, aw = a
    bx, by, bz, bw = b
    return (
        aw * bx + ax * bw + ay * bz - az * by,
        aw * by - ax * bz + ay * bw + az * bx,
        aw * bz + ax * by - ay * bx + az * bw,
        aw * bw - ax * bx - ay * by - az * bz,
    )


def qconj(q):
    return (-q[0], -q[1], -q[2], q[3])


def qnorm(q):
    n = math.sqrt(sum(c * c for c in q)) or 1.0
    return tuple(c / n for c in q)


# oversette QTM koordinater osv til Godot
def segment_json(seg_id, pos, quat):
    # QTM: (X forover, Y venstre, Z opp, bruker mm) -> Godot: (X venstre, Y opp, Z forover, meter).
    x, y, z = (c * MM_TO_M for c in pos)
    qx, qy, qz, qw = quat
    return {
        "id": seg_id,
        "position": [round(y, 4), round(z, 4), round(x, 4)],
        "rotation": [round(qy, 5), round(qz, 5), round(qx, 5), round(qw, 5)],
    }


class Normalizer:
    """Funkker med QTM koordinater (før konversjon)

    1. Re-zero: første frame sin hip-posisjon blir til xy origin (Z beholdes så føttene forblir på gulvet)
       og mocap actor sin retning som vi finner via upper-leg posisjonene til venstre og høyre side blir QTM +X.
    2. kalibrering: rotasjoner blir endringer i world-space fra første frame, så det blir mer lokale endringer fra startpos og startrot
       På grunn av dette burde første frame være en pose som matcher rest-pose til avataren.
       I Godot:  bone_global_rotation = delta * bone_rest_global_rotation
    """

    def __init__(self):
        self.reset()

    def reset(self):
        self.origin = None
        self.calib = {}

    def __call__(self, segs):
        """segs: list av (id, (x, y, z), (qx, qy, qz, qw)) i QTM rom blir til samme men normalized.
        Returnerer [] fram til hip og begge upper-legs er tilgjengelige for referanseframen
        """
        if self.origin is None:
            pos = {s[0]: s[1] for s in segs}
            if not all(k in pos for k in (HIPS, LEFT_UPLEG, RIGHT_UPLEG)):
                return []
            lx = pos[LEFT_UPLEG][0] - pos[RIGHT_UPLEG][0]
            ly = pos[LEFT_UPLEG][1] - pos[RIGHT_UPLEG][1]
            yaw = math.atan2(-lx, ly)
            self.origin = (
                pos[HIPS][0],
                pos[HIPS][1],
                math.cos(-yaw),
                math.sin(-yaw),
                (0.0, 0.0, math.sin(-yaw / 2), math.cos(-yaw / 2)),
            )

        x0, y0, c, s, qyaw = self.origin
        rezeroed = []
        for sid, (x, y, z), q in segs:
            dx, dy = x - x0, y - y0
            rezeroed.append(
                (sid, (c * dx - s * dy, s * dx + c * dy, z), qnorm(qmul(qyaw, q)))
            )

        if not self.calib:
            self.calib = {sid: qconj(q) for sid, _, q in rezeroed}

        identity = (0.0, 0.0, 0.0, 1.0)
        return [
            (sid, p, qnorm(qmul(q, self.calib.get(sid, identity))))
            for sid, p, q in rezeroed
        ]


# filgreier
def convert_file(src, dst):
    frequency = 100.0
    names = []  # segment navn i kolonnerekkefølge fra header
    frames = []  # (frame_number, [segment dicts])
    norm = Normalizer()
    row = 0

    with open(src) as f:
        for line in f:
            parts = line.split()
            if not parts:
                continue

            if parts[0] == "FREQUENCY":
                frequency = float(parts[1])

            elif parts[0] == "Hips":
                # header
                names = parts[0::8]

            else:
                try:
                    vals = list(map(float, parts))
                except ValueError:
                    continue
                if not names or len(vals) < 7 * len(names):
                    continue

                row += 1
                raw = []
                for i, name in enumerate(names):
                    if name not in SEGMENT_IDS:
                        continue
                    x, y, z, qx, qy, qz, qw = vals[i * 7 : (i + 1) * 7]
                    if not all(math.isfinite(v) for v in (x, y, z, qx, qy, qz, qw)):
                        continue
                    raw.append((SEGMENT_IDS[name], (x, y, z), (qx, qy, qz, qw)))

                segs = norm(raw)
                if segs:
                    frames.append((row, [segment_json(*s) for s in segs]))

    out = [
        {"timestamp": round((n - 1) / frequency, 4), "segments": s} for n, s in frames
    ]
    with open(dst, "w") as f:
        json.dump(out, f, indent=2)
    print(f"Wrote {len(out)} frames to {dst}")


# live stuffs
async def live(host):
    import qtm_rt

    conn = await qtm_rt.connect(
        host, version="1.19"
    )  # qtm-rt funker tydeligvis ikke med nyere versjoner
    if conn is None:
        sys.exit(f"Could not connect to QTM at {host}")

    # Stream only has numeric segment ids; names come from the settings XML
    xml = ET.fromstring(await conn.get_parameters(["skeleton"]))
    skeleton = xml.find(".//Skeleton")
    if skeleton is None:
        sys.exit("No skeleton found")
    else:
        print("Skeleton found")
    ids = {
        int(s.get("ID")): SEGMENT_IDS[s.get("Name").split(":")[-1]]
        for s in skeleton.iter("Segment")
        if s.get("ID") and s.get("Name", "").split(":")[-1] in SEGMENT_IDS
    }

    sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    norm = Normalizer()

    def watch_stdin():
        for _ in sys.stdin:
            norm.reset()
            print("Calibrated: next frame is the new reference pose")

    threading.Thread(target=watch_stdin, daemon=True).start()
    print(
        "Currently streaming. Hold a T-pose facing forward and press Enter to (re)calibrate."
    )

    def on_packet(packet):
        result = packet.get_skeletons()
        if not result:
            return
        segs = norm([(ids[i], pos, rot) for i, pos, rot in result[1][0] if i in ids])
        if not segs:
            return
        sock.sendto(
            json.dumps(
                {
                    "segments": [segment_json(*s) for s in segs],
                }
            ).encode(),
            UDP_TARGET,
        )

    await conn.stream_frames(components=["skeleton:global"], on_packet=on_packet)
    await asyncio.Event().wait()


if __name__ == "__main__":
    if len(sys.argv) == 3:
        convert_file(sys.argv[1], sys.argv[2])
    else:
        try:
            asyncio.run(live(sys.argv[1] if len(sys.argv) > 1 else "127.0.0.1"))
        except KeyboardInterrupt:
            pass
