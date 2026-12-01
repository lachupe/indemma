extends SceneTree

# Runs Indemma's own RetargetedBody on an MPFB GLB, without touching retargeted_body.gd, by
# renaming the MPFB bones beforehand so one of the existing TARGET_RIGS entries picks it up:
#   --as=modular  MPFB names -> the Modular rig's names: that entry turns the rests to the
#                 library's T (match_rest), which is what a real MPFB entry would do
#   --as=ual      only head -> Head, so the existing Unreal-named (UAL) entry matches: no
#                 match_rest, which is what an MPFB body would get today
# then plays library clips and compares each limb's world direction with the mannequin's.
#   cd Indemma && ./run.sh --headless --script /abs/retarget_check.gd -- --file=/abs/man.glb --as=modular

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const TO_MODULAR: Dictionary = {
	"pelvis": "Body", "spine_01": "Abdomen", "spine_02": "Torso", "spine_03": "Chest",
	"neck_01": "Neck", "head": "Head",
	"clavicle_l": "Shoulder.L", "upperarm_l": "UpperArm.L", "lowerarm_l": "LowerArm.L", "hand_l": "Wrist.L",
	"clavicle_r": "Shoulder.R", "upperarm_r": "UpperArm.R", "lowerarm_r": "LowerArm.R", "hand_r": "Wrist.R",
	"index_01_l": "Index1.L", "index_01_r": "Index1.R",
	"thigh_l": "UpperLeg.L", "calf_l": "LowerLeg.L", "foot_l": "Foot.L",
	"thigh_r": "UpperLeg.R", "calf_r": "LowerLeg.R", "foot_r": "Foot.R",
}
const TO_UAL: Dictionary = {"head": "Head"}
const SEGMENTS: Array[Array] = [
	["LeftUpperArm", "LeftLowerArm"], ["LeftLowerArm", "LeftHand"],
	["RightUpperArm", "RightLowerArm"], ["RightLowerArm", "RightHand"],
	["LeftUpperLeg", "LeftLowerLeg"], ["LeftLowerLeg", "LeftFoot"],
	["RightUpperLeg", "RightLowerLeg"], ["Hips", "Neck"], ["Neck", "Head"],
]
const CLIPS: PackedStringArray = ["Idle", "Walk", "Sword_Attack", "Pose_Sit"]

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var file: String = ""
	var mode: String = "modular"
	file = HeadlessWorld.argument("file", file)
	mode = HeadlessWorld.argument("as", mode)
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	if document.append_from_file(file, state) != OK:
		print("CHECK load failed")
		quit(1)
		return
	var scene: Node3D = document.generate_scene(state) as Node3D
	RetargetedBody.rename_rig(RetargetedBody.first_skeleton(scene), TO_MODULAR if mode == "modular" else TO_UAL)
	for node: Node in scene.find_children("*", "", true, false):
		node.owner = scene
	var packed := PackedScene.new()
	packed.pack(scene)
	var saved: String = file.get_basename() + "_" + mode + ".scn"
	ResourceSaver.save(packed, saved)
	scene.free()

	var figure := RetargetedBody.new()
	root.add_child(figure)
	var started: int = Time.get_ticks_msec()
	if not figure.build(saved):
		print("CHECK build failed: ", figure.failure)
		quit(1)
		return
	print("CHECK %s as %s: built in %d ms, %d clips" % [file.get_file(), mode, Time.get_ticks_msec() - started, figure.clips().size()])
	for clip: String in CLIPS:
		if not figure.has_clip(clip):
			print("CHECK no clip ", clip)
			continue
		figure.pose(clip, 0.4)
		for _frame: int in range(3):
			await process_frame
		var worst: float = 0.0
		var parts := PackedStringArray()
		for segment: Array in SEGMENTS:
			var a: Vector3 = direction(figure.source_skeleton, segment)
			var b: Vector3 = direction(figure.target_skeleton, segment)
			if a == Vector3.ZERO or b == Vector3.ZERO:
				continue
			var off: float = rad_to_deg(a.angle_to(b))
			worst = maxf(worst, off)
			parts.append("%s %.0f" % [str(segment[0]), off])
		var arm: Vector3 = direction(figure.source_skeleton, ["LeftUpperArm", "LeftLowerArm"])
		var thigh: Vector3 = direction(figure.source_skeleton, ["LeftUpperLeg", "LeftLowerLeg"])
		var body_arm: Vector3 = direction(figure.target_skeleton, ["LeftUpperArm", "LeftLowerArm"])
		print("CHECK %-13s library arm (%.2f %.2f %.2f) thigh (%.2f %.2f %.2f); body arm (%.2f %.2f %.2f)" % [clip, arm.x, arm.y, arm.z, thigh.x, thigh.y, thigh.z, body_arm.x, body_arm.y, body_arm.z])
		print("CHECK %-13s worst %5.1f deg | %s" % [clip, worst, ", ".join(parts)])
	quit(0)

## A bone-to-child line in world space, as currently posed.
func direction(skeleton: Skeleton3D, segment: Array) -> Vector3:
	var from: int = skeleton.find_bone(str(segment[0]))
	var to: int = skeleton.find_bone(str(segment[1]))
	if from < 0 or to < 0:
		return Vector3.ZERO
	var basis: Basis = skeleton.global_transform.basis
	return (basis * (skeleton.get_bone_global_pose(to).origin - skeleton.get_bone_global_pose(from).origin)).normalized()
