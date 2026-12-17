extends Node3D

enum InputMode {
	FILE,
	LIVE
}

@export var avatar_controller: Node3D
@export var input_mode: InputMode = InputMode.FILE

var file_path: String = ""

@export var udp_port: int = 9000

@export_range(1.0, 1000.0)
var capture_frequency: float = 120.0

var file_input = FileInput.new()
var stream_input = StreamInput.new()
var translator = QualisysTranslator.new()

var playback_delay: float = 0.1
var elapsed: float = 0.0

var playback_started: bool = false

var frames: Array[MotionFrame] = []

var loaded: bool = false


func _ready():
	file_input.capture_frequency = capture_frequency
	stream_input.capture_frequency = capture_frequency

	match input_mode:
		InputMode.FILE:
			loaded = file_input.load_file(file_path)

			if loaded:
				file_input.feed_frames(0.0, receive_dto)

		InputMode.LIVE:
			loaded = stream_input.start(udp_port)


func _process(delta: float):
	if not loaded:
		return

	if playback_started:
		elapsed += delta

	match input_mode:
		InputMode.FILE:
			file_input.feed_frames(delta, receive_dto)

		InputMode.LIVE:
			stream_input.feed_frames(receive_dto)

	update_avatar()


# Accesses translated JSON frame and adds it to frames.
func receive_dto(dto: Dictionary, timestamp: float):
	var frame = translator.translate(dto, timestamp)

	if not playback_started:
		elapsed = 0.0
		playback_started = true

	receive_frame(frame)


func receive_frame(frame: MotionFrame):
	if not frames.is_empty():
		if frame.timestamp <= frames.back().timestamp:
			return

	frames.append(frame)


# Applies poses calculated by interpolation between two frames.
func update_avatar():
	if not playback_started or frames.is_empty():
		return

	var playback_time = elapsed - playback_delay

	if playback_time < 0.0:
		return

	while frames.size() > 1:
		if frames[1].timestamp > playback_time:
			break

		frames.pop_front()

	if frames.size() == 1:
		avatar_controller.apply_pose(
			frames[0].joint_rotations
		)
		return

	var previous = frames[0]
	var next = frames[1]

	var interpolated = previous.interpolate(
		next, playback_time
	)

	avatar_controller.apply_pose(
		interpolated.joint_rotations
	)


func _exit_tree():
	stream_input.stop()
