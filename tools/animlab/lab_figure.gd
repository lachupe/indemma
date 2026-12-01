extends Node3D

# One figure of the animation lab (tools/animation_lab.gd): a body built the way the game builds one (BodyModel), sized
# to a height, holding what WeaponProps hangs in its hands, and playing whatever clip the lab names. A humanoid body is
# put on the library's rig through the retarget (RetargetedBody), even one that ships clips of its own, so that every
# humanoid pack plays on it; for an animal set or the body's own clips it is built as it is, with its own player.

const WeaponProps = preload("res://src/runtime/bodies/weapon_props.gd")
const WeaponKinds = preload("res://src/runtime/data/weapon_kinds.gd")

var model: Dictionary = {}
var height: float = 1.8
var retarget: bool = true
var body: Node3D
var skeleton: Skeleton3D
var player: AnimationPlayer
var failure: String = ""
var weapon: String = ""
var two_handed: bool = false
var shield: String = ""
## The clip playing, its name on the player.
var clip: String = ""

## Builds the body of `entry` (a LabModels entry), `tall` high; through the retarget where `through_library` and the
## rig allows. False, with `failure`, where it cannot be built.
func build(entry: Dictionary, tall: float, through_library: bool) -> bool:
	clear()
	model = entry
	height = tall
	failure = ""
	var path: String = str(entry.get("path", ""))
	retarget = through_library and str(entry.get("rig", "")) == "humanoid"
	if retarget:
		var rig := RetargetedBody.new()
		add_child(rig)
		if rig.build(path):
			body = rig
			skeleton = rig.target_skeleton
			player = rig.player
		else:
			failure = rig.failure
			rig.free()
			retarget = false
	if body == null:
		var scene: PackedScene = BodyModel.load_scene(path)
		if scene == null:
			failure = "the model does not load"
			return false
		body = scene.instantiate() as Node3D
		add_child(body)
		skeleton = RetargetedBody.first_skeleton(body)
		player = RetargetedBody.first_player(body)
		if player == null:
			player = AnimationPlayer.new()
			player.name = "LabPlayer"
			body.add_child(player)
			player.root_node = player.get_path_to(body)
	RetargetedBody.bind_skins(body)
	var bounds: AABB = BodyModel.measure(body)
	if bounds.size.y > 0.001:
		var factor: float = height / bounds.size.y
		body.scale = Vector3.ONE * factor
		body.position.y = -bounds.position.y * factor
	hang()
	return true

func clear() -> void:
	if body != null and is_instance_valid(body):
		body.free()
	body = null
	skeleton = null
	player = null
	clip = ""

## The skeleton's path from the player's root, which an animal set's tracks need (LabPacks.prepare()).
func skeleton_path() -> String:
	if player == null or skeleton == null:
		return ""
	return str(player.get_node(player.root_node).get_path_to(skeleton))

## Hangs `name` in the right hand (both with `both`), `shield_name` on the left arm; "" for nothing.
func arm(name: String, both: bool, shield_name: String) -> void:
	weapon = name
	two_handed = both
	shield = shield_name
	hang()

func hang() -> void:
	if skeleton == null:
		return
	# The mounts and a two-hander's GripReach (Worn_weapon_grip), all named so by WeaponProps.
	for mount: Node in skeleton.find_children("Worn_*", "", false, false):
		mount.free()
	if not weapon.is_empty():
		WeaponProps.attach(self, skeleton, "weapon", weapon, WeaponKinds.kind_of(weapon), height, two_handed,
			func() -> bool: return two_handed, func() -> bool: return false)
	if not shield.is_empty():
		WeaponProps.attach(self, skeleton, "shield", shield, "shield", height, false)

## Plays `name` (a name on the player), looped or once, `blend` seconds from what played before.
func play(name: String, loop: bool, blend: float = 0.15) -> float:
	if player == null or not player.has_animation(name):
		return 0.0
	var animation: Animation = player.get_animation(name)
	# A library's clips are shared by both figures: the loop asked for is the clip's for both.
	var wanted: Animation.LoopMode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	if animation.loop_mode != wanted:
		animation.loop_mode = wanted
	clip = name
	player.play(name, blend)
	player.seek(0.0, true)
	return animation.length

## Holds the clip playing at its last frame (a death).
func hold_end() -> void:
	if player != null and not clip.is_empty():
		player.seek(player.get_animation(clip).length, true)
		player.pause()

func set_speed(speed: float) -> void:
	if player != null:
		player.speed_scale = speed

## Where the figure's chest is, for the camera.
func chest() -> Vector3:
	return global_position + Vector3.UP * height * 0.6
