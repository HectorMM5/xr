extends Node3D

@export var skeleton: Skeleton3D

var bone_ids: Dictionary = {}
var global_rest_rotations: Dictionary = {}

var BONE_MAPPING: Dictionary = {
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
		push_error("Skeleton not assigned")
		return

	# For each joint in our enum, map the corresponding bone in our dictionary
	for joint in BONE_MAPPING:
		var bone_name: String = BONE_MAPPING[joint]
		var bone_id: int = skeleton.find_bone(bone_name)

		if bone_id == -1:
			push_warning("Bone not found: " + bone_name)
			continue

		bone_ids[joint] = bone_id

		# Save rest rotations, as our rotation quaternions are given as relatives to rest
		global_rest_rotations[joint] = (
			skeleton.get_bone_global_rest(bone_id)
			.basis.orthonormalized()
			.get_rotation_quaternion()
		)

	print("Mapped bones: ", bone_ids.size())

# Rotate given joint
func rotate_joint(joint: Joint.Type, rotation: Quaternion):
	if not bone_ids.has(joint):
		return

	var bone_id: int = bone_ids[joint]

	var rest: Quaternion = global_rest_rotations[joint]

	var target_rotation: Quaternion = (
		rotation * rest
	).normalized()

	var pose: Transform3D = skeleton.get_bone_global_pose(bone_id)
	var scale: Vector3 = pose.basis.get_scale()

	pose.basis = Basis(target_rotation) * Basis.from_scale(scale)

	skeleton.set_bone_global_pose(bone_id, pose)


func apply_pose(rotations: Dictionary):
	for joint in BONE_MAPPING:
		if rotations.has(joint):
			rotate_joint(joint, rotations[joint])


func reset_pose():
	for joint in bone_ids:
		skeleton.reset_bone_pose(bone_ids[joint])
