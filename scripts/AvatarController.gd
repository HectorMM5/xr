extends Node3D

@export var skeleton: Skeleton3D

var bone_ids: Dictionary = {}
var rest_rotations: Dictionary = {}
var global_rest_rotations: Dictionary = {}

var calibration_rotations: Dictionary = {}
var calibrated: bool = false

var BONE_MAPPING = {
	Joint.Type.HIPS: "mixamorig_Hips",
	Joint.Type.SPINE: "mixamorig_Spine",
	Joint.Type.CHEST: "mixamorig_Spine2",
	Joint.Type.NECK: "mixamorig_Neck",
	Joint.Type.HEAD: "mixamorig_Head",

	Joint.Type.LEFT_SHOULDER: "mixamorig_LeftShoulder",
	Joint.Type.LEFT_UPPER_ARM: "mixamorig_LeftArm",
	Joint.Type.LEFT_FOREARM: "mixamorig_LeftForeArm",
	Joint.Type.LEFT_HAND: "mixamorig_LeftHand",

	Joint.Type.RIGHT_SHOULDER: "mixamorig_RightShoulder",
	Joint.Type.RIGHT_UPPER_ARM: "mixamorig_RightArm",
	Joint.Type.RIGHT_FOREARM: "mixamorig_RightForeArm",
	Joint.Type.RIGHT_HAND: "mixamorig_RightHand",

	Joint.Type.LEFT_UPPER_LEG: "mixamorig_LeftUpLeg",
	Joint.Type.LEFT_LOWER_LEG: "mixamorig_LeftLeg",
	Joint.Type.LEFT_FOOT: "mixamorig_LeftFoot",

	Joint.Type.RIGHT_UPPER_LEG: "mixamorig_RightUpLeg",
	Joint.Type.RIGHT_LOWER_LEG: "mixamorig_RightLeg",
	Joint.Type.RIGHT_FOOT: "mixamorig_RightFoot"
}


func _ready():
	if skeleton == null:
		push_error("Skeleton has not been assigned")
		return

	for joint in BONE_MAPPING:
		var id = skeleton.find_bone(BONE_MAPPING[joint])

		if id == -1:
			push_warning("Bone not found: " + BONE_MAPPING[joint])
			continue

		bone_ids[joint] = id

		rest_rotations[joint] = skeleton.get_bone_rest(
			id
		).basis.orthonormalized().get_rotation_quaternion()

		global_rest_rotations[joint] = skeleton.get_bone_global_rest(
			id
		).basis.orthonormalized().get_rotation_quaternion()


func rotate_joint(joint: Joint.Type, rotation: Quaternion):
	if not bone_ids.has(joint):
		return

	if not calibration_rotations.has(joint):
		return

	var bone_id: int = bone_ids[joint]

	var correction: Quaternion = calibration_rotations[joint]

	var target_rotation = (
		rotation * correction
	).normalized()

	var pose = skeleton.get_bone_global_pose(bone_id)

	pose.basis = Basis(target_rotation)

	skeleton.set_bone_global_pose(bone_id, pose)


func apply_pose(rotations: Dictionary):
	if rotations.is_empty():
		return

	if not calibrated:
		calibrate(rotations)

	for joint in BONE_MAPPING:
		if rotations.has(joint):
			rotate_joint(joint, rotations[joint])
			
			
func calibrate(rotations: Dictionary):
	calibration_rotations.clear()

	for joint in BONE_MAPPING:
		if not bone_ids.has(joint):
			continue

		if not rotations.has(joint):
			continue

		var source_rest: Quaternion = rotations[joint]
		var avatar_rest: Quaternion = global_rest_rotations[joint]

		calibration_rotations[joint] = (
			source_rest.inverse() * avatar_rest
		).normalized()

	calibrated = true

	print("Calibrated joints: ", calibration_rotations.size())


func reset_pose():
	for joint in bone_ids:
		skeleton.reset_bone_pose(bone_ids[joint])
