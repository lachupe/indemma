extends "res://tests/test_support.gd"

# What the animation tests share (tests/animation_smoke.gd, animation_floor_smoke.gd, animation_people_smoke.gd,
# animation_hands_smoke.gd, one file split in four on 2026-10-01 so that they run side by side): the bodies, the
# helpers that read where a body's bones and skin end up, and the checks of the floor, run on two sets of bodies. Not a
# test itself (not *_smoke.gd).
#
# The Quaternius animals and Easy Enemy creatures are taken from the project where they are
# installed, and otherwise read straight from the downloads folder.

const KNIGHT: String = "res://assets/creatures/meshy/players/Man_Warrior_Male_Meshy.glb"
const GOBLIN: String = "res://assets/creatures/meshy/Goblin_Scout_Meshy.glb"
const WIZARD: String = "res://assets/creatures/meshy/Man_Wizard_Male_Meshy.glb"
const DWARF: String = "res://assets/creatures/meshy/players/Dwarf_Warrior_Male_Meshy.glb"
const NECROMANCER: String = "res://assets/creatures/meshy/Necromancer_Sorcerer_Male_Meshy.glb"
const CHILD: String = "res://assets/creatures/meshy/Man_Child_Meshy.glb"
## The library's own people, on the rig the clips were made for: the floor checks' bodies (the Modular Men Farmer has the
## King's rig and clips; the King was deleted by FEAT.399).
const FARMER: String = "res://assets/creatures/quaternius/people/Farmer.glb"
const WOMAN: String = "res://assets/creatures/quaternius/people/Medieval_Woman.gltf"
const HUNTER: String = "res://assets/creatures/meshy/players/Man_Scout_Male_Meshy.glb"
const HEIGHT: float = 1.7
## The bones of the trunk, which a body lying or sitting on the floor rests on.
const TORSO: PackedStringArray = ["Hips", "Spine", "Chest", "UpperChest", "pelvis.L", "pelvis.R", "Pelvis"]
## Long enough for any transition (the longest, LayToIdle whole, takes 1.2 s) and its settling.
const SETTLE: float = 1.8
## The bodies the weapon hand is checked on: a Meshy scout, a Modular person, a Meshy orc.
const HAND_BODIES: Array[String] = [
	"res://assets/creatures/meshy/players/Man_Scout_Male_Meshy.glb",
	"res://assets/creatures/quaternius/people/Medieval_Woman.gltf",
	"res://assets/creatures/meshy/Orc_Warrior_Meshy.glb",
]
## How much further the right wrist must go through a blow than the left, by its path or by its reach
## (the furthest from where it began), the other at least as far.
const WRIST_LEAD: float = 1.15
## Two hands on one grip: the left wrist's greatest distance from the weapon's line, and from the
## right wrist, as shares of the height.
const GRIP_NEAR: float = 0.12
const GRIP_APART: float = 0.2

## What the watched body's skeleton looked like when it was last posed, read as it is posed.
var seen: Dictionary = {}
var watched: EntityView
var failures: int = 0

func check(condition: bool, message: String) -> void:
	checks_run += 1
	if not condition:
		failures += 1
		push_error(message)
		printerr("FAILED: " + message)

## Ends the test: `summary` printed when every check passed, exit 1 otherwise.
func finish(test: String, summary: String) -> void:
	if failures > 0:
		printerr("%s: %d checks failed" % [test, failures])
		end_test(1)
		return
	print("%s OK: %s" % [test, summary])
	end_test(0)

# -- Helpers ---------------------------------------------------------------------------

func build(appearance: Dictionary) -> EntityView:
	var view := EntityView.new()
	root.add_child(view)
	if not appearance.has("height"):
		appearance["height"] = HEIGHT
	view.configure_creature(appearance, "")
	return view

## Reads the body's skeleton every time it is posed, which is the only time a modifier's work --
## the retarget, the hip motion -- can be seen.
func watch(view: EntityView) -> void:
	watched = view
	seen.clear()
	var skeleton: Skeleton3D = view.skeleton
	if skeleton != null and not skeleton.skeleton_updated.is_connected(on_updated):
		skeleton.skeleton_updated.connect(on_updated.bind(skeleton))

func on_updated(skeleton: Skeleton3D) -> void:
	if watched == null or not is_instance_valid(watched) or not skeleton.is_inside_tree() \
			or skeleton != watched.skeleton:
		return
	var height: float = watched._height
	if skeleton.find_bone("Hips") >= 0:
		seen["hips"] = (bone_at(skeleton, "Hips").y - watched.global_position.y) / height
		seen["hips_at"] = bone_at(skeleton, "Hips")
	if skeleton.find_bone("Head") >= 0:
		seen["head"] = (bone_at(skeleton, "Head").y - watched.global_position.y) / height
	if seen.get("skin", false):
		var lows: Dictionary = lowest_skin(watched)
		seen["low"] = (float(lows["all"]) - watched.global_position.y) / height
		seen["torso"] = (float(lows["torso"]) - watched.global_position.y) / height

func bone_at(skeleton: Skeleton3D, bone: String) -> Vector3:
	return (skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(bone))).origin

## The lowest point of the body's skin, skinned as the renderer does it, as "all"; and as "torso",
## the lowest the trunk carries, a vertex counting for its heaviest bone. Every third vertex.
func lowest_skin(view: EntityView) -> Dictionary:
	var lowest: float = INF
	var torso: float = INF
	for node: Node in view.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.skin == null or not mesh.is_visible_in_tree():
			continue
		var skeleton := mesh.get_node_or_null(mesh.skeleton) as Skeleton3D
		if skeleton == null:
			continue
		var posed: Array[Transform3D] = []
		var trunk: Array[bool] = []
		for bind: int in range(mesh.skin.get_bind_count()):
			var bone: int = mesh.skin.get_bind_bone(bind)
			if bone < 0:
				bone = skeleton.find_bone(str(mesh.skin.get_bind_name(bind)))
			posed.append(skeleton.get_bone_global_pose(maxi(bone, 0)) * mesh.skin.get_bind_pose(bind))
			trunk.append(skeleton.get_bone_name(maxi(bone, 0)) in TORSO)
		for arrays: Array in skin_arrays(mesh.mesh):
			var vertices: PackedVector3Array = arrays[0]
			var bones: PackedInt32Array = arrays[1]
			var weights: PackedFloat32Array = arrays[2]
			var per: int = bones.size() / vertices.size()
			for vertex: int in range(0, vertices.size(), 3):
				var at := Vector3.ZERO
				var heaviest: int = vertex * per
				for slot: int in range(vertex * per, vertex * per + per):
					if weights[slot] > 0.0:
						at += (posed[bones[slot]] * vertices[vertex]) * weights[slot]
					if weights[slot] > weights[heaviest]:
						heaviest = slot
				var y: float = (mesh.global_transform * at).y
				lowest = minf(lowest, y)
				if trunk[bones[heaviest]]:
					torso = minf(torso, y)
	return {"all": lowest, "torso": torso}

## The skinned surfaces of `mesh` -- [vertices, bones, weights] each -- read from the mesh once: lowest_skin() runs every
## time a watched body is posed, and surface_get_arrays() copied every surface out of the mesh each time.
var _skin_arrays: Dictionary[int, Array] = {}

func skin_arrays(mesh: Mesh) -> Array:
	var key: int = mesh.get_instance_id()
	if not _skin_arrays.has(key):
		var surfaces: Array = []
		for surface: int in range(mesh.get_surface_count()):
			var arrays: Array = mesh.surface_get_arrays(surface)
			if arrays[Mesh.ARRAY_BONES] != null:
				surfaces.append([arrays[Mesh.ARRAY_VERTEX], arrays[Mesh.ARRAY_BONES], arrays[Mesh.ARRAY_WEIGHTS]])
		_skin_arrays[key] = surfaces
	return _skin_arrays[key]

## Waits until the figure has finished what it was doing -- a one-shot, a transition, a move --
## and a moment more for the pose it settles into.
func idle_out(view: EntityView, most: float = 4.0) -> void:
	# Looked at every frame (it was every 0.1 s, and so up to 0.1 s late each time, some 300 times a run).
	var until: int = Time.get_ticks_msec() + int(most * 1000.0)
	while (not view.actions.acting.is_empty() or view.moving()) and Time.get_ticks_msec() < until:
		await process_frame
	await create_timer(0.3).timeout

## The clip the figure shows: playing, or held paused on one frame.
func current(view: EntityView) -> String:
	if view.animator == null:
		return ""
	var playing: String = str(view.animator.current_animation)
	return playing if not playing.is_empty() else str(view.animator.assigned_animation)

## A model of the kind `stem` names: installed in the project if it is there, otherwise the download.
func creature_path(stems: PackedStringArray, download: String) -> String:
	for path: String in CreatureCatalogue.find_model_paths("res://assets/creatures"):
		for stem: String in stems:
			if path.get_file().get_basename().to_lower() == stem.to_lower():
				return path
	var downloads: String = _beside_checkout().path_join("assets/downloads/fetched-2026-09-24").path_join(download)
	return downloads if FileAccess.file_exists(downloads) else ""

## The folder that holds the main checkout (what tools/store_paths.py beside prints), through git's common directory.
static func _beside_checkout() -> String:
	var output: Array = []
	OS.execute("git", ["-C", ProjectSettings.globalize_path("res://"), "rev-parse", "--path-format=absolute", "--git-common-dir"], output)
	return (str(output[0]) if not output.is_empty() else "").strip_edges().get_base_dir().get_base_dir()

# -- On the floor ----------------------------------------------------------------------

## Each of `bodies` lies, sits and gets up again on the floor (animation_floor_smoke.gd: the Meshy bodies;
## animation_people_smoke.gd: Quaternius's Modular people).
func floor_checks(bodies: Array[String]) -> void:
	for path: String in bodies:
		var view: EntityView = build({"model": path})
		watch(view)
		seen["skin"] = true
		await create_timer(0.3).timeout
		var standing: float = float(seen.get("head", 0.0))
		check(standing > 0.4, "%s stands (head %.3f)" % [path.get_file(), standing])
		for word: String in ["sleeping", "standing", "bashed", "standing", "incapacitated", "standing", "sitting", "resting"]:
			view.set_pose(word)
			await idle_out(view)
			var hips: float = float(seen.get("hips", 1.0))
			var low: float = float(seen.get("low", 1.0))
			var torso: float = float(seen.get("torso", 1.0))
			var head: float = float(seen.get("head", 1.0))
			var label: String = "%s %s (hips %.3f, head %.3f, lowest %+.3f, trunk %+.3f)" % [
				path.get_file(), word, hips, head, low, torso]
			match word:
				"sleeping", "bashed", "incapacitated":
					check(hips < 0.26 and head < standing * 0.5, "lies down: " + label)
					check(torso > -0.03 and torso < 0.03, "the trunk rests on the floor: " + label)
					# The Medieval Woman's skirt is weighted to her shins, and its hem, wider than the
					# leg, reached into the floor lying (0.061 of her height): the legs are left out of
					# the lift, so that a body lies on its back rather than on its heels, and are turned
					# up at the hip instead until the hem rests on it (HipMotion.raise_leg()).
					check(low > -0.04, "nothing sinks into the floor: " + label)
				"standing":
					check(head > standing * 0.9, "gets up standing: " + label)
					check(absf(low) < 0.03, "on its feet on the floor: " + label)
				"sitting":
					check(hips < 0.1 and head > 0.28 and head < standing * 0.75, "sits on the ground: " + label)
					check(low < 0.03, "not hovering: " + label)
					check(torso > -0.065, "not sunk into the floor: " + label)
				"resting":
					check(hips < 0.2 and head < standing * 0.7, "reclines: " + label)
					# The Necromancer's robe hangs from its hips to the floor and holds it up a little.
					check(low < (0.06 if path == NECROMANCER else 0.04) and low > -0.04, "on the floor: " + label)
		watched = null
		view.free()
		await process_frame
