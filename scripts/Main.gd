extends Node3D

@export var avatar_controller: Node3D

var mock = MockInput.new()
var translator = QualisysTranslator.new()

var capture_fps: float = 30.0
var playback_delay: float = 0.1

var elapsed: float = 0.0
var next_capture_time: float = 0.0

var frames: Array[MotionFrame] = []


func _process(delta: float):
	elapsed += delta

	generate_mock_frames()
	update_avatar()


func generate_mock_frames():
	var capture_interval = 1.0 / capture_fps

	while next_capture_time <= elapsed:
		var dto = mock.get_frame(next_capture_time)
		var frame = translator.translate(dto)

		receive_frame(frame)

		next_capture_time += capture_interval


func receive_frame(frame: MotionFrame):
	if not frames.is_empty():
		if frame.timestamp <= frames.back().timestamp:
			return

	frames.append(frame)


func update_avatar():
	var playback_time = elapsed - playback_delay

	if playback_time < 0.0:
		return

	if frames.size() < 2:
		return

	# Remove frames that are no longer needed.
	while frames.size() > 2:
		if frames[1].timestamp > playback_time:
			break

		frames.pop_front()

	var previous = frames[0]
	var next = frames[1]

	var interpolated = previous.interpolate(
		next, playback_time
	)

	avatar_controller.apply_pose(
		interpolated.joint_rotations
	)


func export_recording(
	file_path: String,
	duration: float,
	fps: float
):
	var recorder = MockInput.new()
	var recording: Array = []

	var frame_count = int(duration * fps)

	for i in range(frame_count + 1):
		var timestamp = float(i) / fps
		var dto = recorder.get_frame(timestamp)

		recording.append(dto)

	var file = FileAccess.open(
		file_path,
		FileAccess.WRITE
	)

	if file == null:
		push_error("Could not create recording")
		return

	file.store_string(JSON.stringify(recording, "\t"))
	file.close()

	print("Recording exported: ", file_path)
	print("Frames: ", recording.size())



func _ready():
	export_recording(
		"res://recording.json",
		10.0,
		60.0
	)
