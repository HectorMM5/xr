class_name FileInput
extends RefCounted

var frames: Array = []
var current_index: int = 0

var elapsed: float = 0.0
var capture_frequency: float = 120.0


# Loads and validates the given JSON
func load_file(file_path: String) -> bool:
	if not FileAccess.file_exists(file_path):
		push_error("File does not exist: " + file_path)
		return false

	var file = FileAccess.open(
		file_path, FileAccess.READ
	)

	if file == null:
		push_error("Could not open: " + file_path)
		return false

	var json = JSON.new()
	var error = json.parse(file.get_as_text())

	file.close()

	if error != OK:
		push_error(json.get_error_message())
		return false

	if not json.data is Array:
		push_error("Recording must contain a JSON array")
		return false

	if json.data.is_empty():
		push_error("Recording is empty")
		return false

	frames = json.data

	current_index = 0
	elapsed = 0.0

	print("Recording loaded")
	print("Total frames: ", frames.size())
	print("Capture frequency: ", capture_frequency)

	return true


# Periodically calls receive DTO with the given JSON frame
func feed_frames(delta: float, receiver: Callable):
	elapsed += delta

	while current_index < frames.size():
		var dto: Dictionary = frames[current_index]

		var scheduled_time = (
			current_index / capture_frequency
		)

		if scheduled_time > elapsed:
			break

		receiver.call(dto, scheduled_time)

		if current_index == 0:
			print("Playback started")

		current_index += 1

		if is_finished():
			print("All recording frames delivered")


func is_finished() -> bool:
	return current_index >= frames.size()
