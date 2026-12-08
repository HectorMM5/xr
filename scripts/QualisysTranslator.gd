class_name QualisysTranslator
extends RefCounted

var joint_mapping = {
	1: Joint.Type.HIPS,
	2: Joint.Type.SPINE,
	3: Joint.Type.CHEST,
	4: Joint.Type.NECK,
	5: Joint.Type.HEAD,

	6: Joint.Type.LEFT_SHOULDER,
	7: Joint.Type.LEFT_UPPER_ARM,
	8: Joint.Type.LEFT_FOREARM,
	9: Joint.Type.LEFT_HAND,

	10: Joint.Type.RIGHT_SHOULDER,
	11: Joint.Type.RIGHT_UPPER_ARM,
	12: Joint.Type.RIGHT_FOREARM,
	13: Joint.Type.RIGHT_HAND,

	14: Joint.Type.LEFT_UPPER_LEG,
	15: Joint.Type.LEFT_LOWER_LEG,
	16: Joint.Type.LEFT_FOOT,

	17: Joint.Type.RIGHT_UPPER_LEG,
	18: Joint.Type.RIGHT_LOWER_LEG,
	19: Joint.Type.RIGHT_FOOT
}


func translate(dto: Dictionary) -> MotionFrame:
	var frame = MotionFrame.new()

	frame.frame_number = int(dto["frame_number"])
	frame.timestamp = float(dto["timestamp"])

	for segment in dto["segments"]:
		var id: int = int(segment["id"])

		if not joint_mapping.has(id):
			continue

		var joint = joint_mapping[id]

		var p = segment["position"]
		var r = segment["rotation"]

		var position = Vector3(
			p[0], p[1], p[2]
		) / 1000.0

		var rotation = Quaternion(
			r[0], r[1], r[2], r[3]
		).normalized()

		frame.joint_positions[joint] = position
		frame.joint_rotations[joint] = rotation

		if joint == Joint.Type.HIPS:
			frame.root_position = position

	return frame
