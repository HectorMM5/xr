class_name MockInput
extends RefCounted

var frame_number: int = 0

var walk_frequency: float = 0.9
var arm_swing: float = 22.0
var arm_lowering: float = 80.0
var elbow_bend: float = 15.0
var torso_rotation: float = 4.0

# Phase, thigh angle, knee angle, ankle angle
var walk_cycle = [
	Vector4(0.00, -25.0,  5.0,  0.0),
	Vector4(0.10, -15.0, 15.0, -5.0),
	Vector4(0.30,   5.0,  5.0, -5.0),
	Vector4(0.50,  20.0, 10.0, -5.0),
	Vector4(0.60,  15.0, 40.0, 15.0),
	Vector4(0.75, -10.0, 60.0,  0.0),
	Vector4(0.90, -25.0, 20.0, -5.0),
	Vector4(1.00, -25.0,  5.0,  0.0)
]


func get_frame(time: float) -> Dictionary:
	var phase = fposmod(time * walk_frequency, 1.0)

	var left_phase = phase
	var right_phase = fposmod(phase + 0.5, 1.0)

	var left_leg = sample_leg(left_phase)
	var right_leg = sample_leg(right_phase)

	var twist = cos(phase * TAU)

	# Lower arms from T-pose
	var left_arm_down = rotation(
		Vector3.BACK, -arm_lowering
	)

	var right_arm_down = rotation(
		Vector3.BACK, arm_lowering
	)

	# Swing opposite to the corresponding leg
	var left_arm_swing = rotation(
		Vector3.RIGHT, twist * arm_swing
	)

	var right_arm_swing = rotation(
		Vector3.RIGHT, -twist * arm_swing
	)

	var segments = [
		# Hips
		create_segment(1, rotation(
			Vector3.UP, twist * torso_rotation
		)),

		# Spine: slight forward lean
		create_segment(2, rotation(
			Vector3.RIGHT, 3.0
		)),

		# Chest: counter-rotation
		create_segment(3, rotation(
			Vector3.UP, -twist * torso_rotation * 2.0
		)),

		# Neck
		create_segment(4, Quaternion.IDENTITY),

		# Head
		create_segment(5, rotation(
			Vector3.UP, twist * torso_rotation
		)),

		# Left shoulder
		create_segment(6, Quaternion.IDENTITY),

		# Left upper arm
		create_segment(
			7, left_arm_swing * left_arm_down
		),

		# Left forearm
		create_segment(8, rotation(
			Vector3.BACK, -elbow_bend
		)),

		# Left hand
		create_segment(9, Quaternion.IDENTITY),

		# Right shoulder
		create_segment(10, Quaternion.IDENTITY),

		# Right upper arm
		create_segment(
			11, right_arm_swing * right_arm_down
		),

		# Right forearm
		create_segment(12, rotation(
			Vector3.BACK, elbow_bend
		)),

		# Right hand
		create_segment(13, Quaternion.IDENTITY),

		# Left upper leg
		create_segment(14, rotation(
			Vector3.RIGHT, left_leg.x
		)),

		# Left knee
		create_segment(15, rotation(
			Vector3.RIGHT, left_leg.y
		)),

		# Left foot
		create_segment(16, rotation(
			Vector3.RIGHT, left_leg.z
		)),

		# Right upper leg
		create_segment(17, rotation(
			Vector3.RIGHT, right_leg.x
		)),

		# Right knee
		create_segment(18, rotation(
			Vector3.RIGHT, right_leg.y
		)),

		# Right foot
		create_segment(19, rotation(
			Vector3.RIGHT, right_leg.z
		))
	]

	frame_number += 1

	return {
		"frame_number": frame_number,
		"timestamp": time,
		"segments": segments
	}


func sample_leg(phase: float) -> Vector3:
	for i in range(walk_cycle.size() - 1):
		var a: Vector4 = walk_cycle[i]
		var b: Vector4 = walk_cycle[i + 1]

		if phase >= a.x and phase <= b.x:
			var weight = inverse_lerp(
				a.x, b.x, phase
			)

			weight = smoothstep(0.0, 1.0, weight)

			return Vector3(
				lerpf(a.y, b.y, weight),
				lerpf(a.z, b.z, weight),
				lerpf(a.w, b.w, weight)
			)

	return Vector3(-25.0, 5.0, 0.0)


func rotation(axis: Vector3, degrees: float) -> Quaternion:
	return Quaternion(axis, deg_to_rad(degrees))


func create_segment(id: int, q: Quaternion) -> Dictionary:
	return {
		"id": id,
		"position": [0.0, 0.0, 0.0],
		"rotation": [q.x, q.y, q.z, q.w]
	}
