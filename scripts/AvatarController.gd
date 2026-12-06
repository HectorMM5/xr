extends Node3D

@export var skeleton: Skeleton3D

var bone_id: int
var rest_rotation: Quaternion
var elapsed: float = 0.0

var bone_ids: Dictionary = {}
var rest_rotations: Dictionary = {}

var BONE_MAPPING = {
	Joint.Type.HIPS: "mixamorig_Hips",
	Joint.Type.HEAD: "mixamorig_Head",
	Joint.Type.LEFT_UPPER_ARM: "mixamorig_LeftArm",
	Joint.Type.LEFT_FOREARM: "mixamorig_LeftForeArm",
	Joint.Type.RIGHT_UPPER_ARM: "mixamorig_RightArm",
	Joint.Type.RIGHT_FOREARM: "mixamorig_RightForeArm"
}

func rotate_joint(joint: String, rotation: Quaternion):
	if not bone_ids.has(joint):
		return

	skeleton.set_bone_pose_rotation(
		bone_ids[joint],
		rest_rotations[joint] * rotation
	)

func _ready():
	for joint in BONE_MAPPING:
		var id = skeleton.find_bone(BONE_MAPPING[joint])
	
		if id == -1:
			push_warning("Bone not found: " + joint)
			continue
	
		bone_ids[joint] = id
		rest_rotations[joint] = skeleton.get_bone_rest(id).basis.get_rotation_quaternion()

func _process(delta):
	elapsed += delta

	var angle = deg_to_rad(45 + 45 * sin(elapsed * 2))

	var rotation = Quaternion(Vector3(1, 0, 0), angle)

	skeleton.set_bone_pose_rotation(
		bone_id,
		rest_rotation * rotation
	)
