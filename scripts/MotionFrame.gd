class_name MotionFrame
extends RefCounted

var frame_number: int
var timestamp: float

var root_position: Vector3 = Vector3.ZERO

var joint_positions: Dictionary = {}
var joint_rotations: Dictionary = {}


func interpolate(
	next: MotionFrame,
	playback_time: float
) -> MotionFrame:

	var duration = next.timestamp - timestamp

	if duration <= 0.0:
		return next

	var weight = clampf(
		(playback_time - timestamp) / duration,
		0.0,
		1.0
	)

	var result = MotionFrame.new()

	result.frame_number = frame_number
	result.timestamp = lerpf(
		timestamp, next.timestamp, weight
	)

	result.root_position = root_position.lerp(
		next.root_position, weight
	)

	for joint in joint_positions:
		var position: Vector3 = joint_positions[joint]

		if next.joint_positions.has(joint):
			position = position.lerp(
				next.joint_positions[joint],
				weight
			)

		result.joint_positions[joint] = position

	for joint in joint_rotations:
		var rotation: Quaternion = joint_rotations[joint]

		if next.joint_rotations.has(joint):
			rotation = rotation.slerp(
				next.joint_rotations[joint],
				weight
			).normalized()

		result.joint_rotations[joint] = rotation

	return result
