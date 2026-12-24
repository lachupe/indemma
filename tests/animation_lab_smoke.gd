# tier: fast
extends "res://tests/test_support.gd"

# The animation lab (tools/animation_lab.gd, ./animlab.sh; docs/current/animation-lab.md), headless:
#
#     ./run.sh --headless --script tests/animation_lab_smoke.gd
#
# - The model list has bodies, humanoid and not; its filters narrow it (in the game, source, rig, name).
# - Every baked humanoid pack (tools/bake_animation_packs.gd) loads, its clips address only bones the library's
#   skeleton has, and each is longer than nothing.
# - A body with finger bones (a Tripo finger body where installed, else the Bestiary's, on the library's own rig) plays
#   a Kevin Iglesias clip whose fingers move, and its finger bones turn away from where they stood.
# - Dead, that body lies on the floor, its cloak (the elf's) holding it up nowhere.
# - A weapon hangs in its hand; an animal set (Mesh2Motion's fox) plays on its own body and moves its bones.
# - The demo battle runs to the end with a clip for each beat (the death included) and Reset stands the two apart.
# Skipped where the packs are not baked.

const Lab = preload("res://tools/animlab/lab.gd")
const LabFigure = preload("res://tools/animlab/lab_figure.gd")
const LabPacks = preload("res://tools/animlab/lab_packs.gd")

func run() -> void:
	if not ResourceLoader.exists(LabPacks.output("kevin_melee")):
		skip("the animation packs are not baked (tools/bake_animation_packs.gd)")
		return
	var lab := Lab.new()
	root.add_child(lab)
	await settle()
	var models: Array[Dictionary] = lab.models.models
	check(models.size() > 20, "the lab lists the models (%d)" % models.size())
	var humanoids: Array[Dictionary] = lab.models.filtered("", "", "", "humanoid")
	var own: Array[Dictionary] = lab.models.filtered("", "", "", "own")
	var used: Array[Dictionary] = lab.models.filtered("", "used", "", "")
	check(not humanoids.is_empty() and not own.is_empty(), "humanoid and own-rig bodies (%d, %d)" % [humanoids.size(),
		own.size()])
	check(not used.is_empty() and used.size() < models.size(), "the in-game filter narrows the list (%d of %d)" % [
		used.size(), models.size()])
	check(lab.models.filtered("orc", "", "", "").size() < models.size(), "the name filter narrows the list")
	check(lab.models.filtered("", "", "meshy", "").all(func(entry: Dictionary) -> bool: return entry["source"] == "meshy"),
		"the source filter keeps one source")

	check_packs(lab)

	# A body with fingers.
	var fingered: Array[Dictionary] = lab.models.filtered("", "", "", "fingers")
	var body: Dictionary = {}
	for stem: String in ["Noldo_Warden_Tripo", "Elf_Fingers_Tripo", "Man_Fingers_Tripo"]:
		for entry: Dictionary in fingered:
			if str(entry["stem"]) == stem and body.is_empty():
				body = entry
	check(not body.is_empty(), "a body with finger bones is listed (%d with fingers)" % fingered.size())
	if not body.is_empty():
		await check_fingers(lab, body)

	await check_animal(lab)
	await check_battle(lab)
	lab.queue_free()
	await settle()
	end_test(0)

func check_packs(lab: Lab) -> void:
	var library: Skeleton3D = null
	var figure := LabFigure.new()
	root.add_child(figure)
	for pack: Dictionary in lab.packs.packs:
		if not str(pack["kind"]) in ["fbx", "gltf"]:
			continue
		var baked: AnimationLibrary = lab.packs.library(str(pack["id"]))
		if baked == null:
			if not str(pack["id"]) in ["mixamo", "kaykit_animations"]:  # the latter: bake it (not in the store yet)
				check(false, "%s is baked" % pack["id"])
			continue
		if library == null:
			var rig := RetargetedBody.new()
			figure.add_child(rig)
			check(rig.build_source(), "the library builds")
			library = rig.source_skeleton
		var strays: int = 0
		var empty: int = 0
		for name: StringName in baked.get_animation_list():
			var animation: Animation = baked.get_animation(name)
			if animation.length <= 0.0:
				empty += 1
			for track: int in range(animation.get_track_count()):
				var path: NodePath = animation.track_get_path(track)
				if path.get_subname_count() == 0 or library.find_bone(str(path.get_subname(0))) < 0:
					strays += 1
		check(strays == 0 and empty == 0, "%s: %d clips, all on the library's bones (%d stray tracks, %d empty)" % [
			pack["id"], baked.get_animation_list().size(), strays, empty])
	figure.queue_free()

func check_fingers(lab: Lab, body: Dictionary) -> void:
	lab.choose_model(0, body)
	lab.choose_pack(0, "kevin_melee")
	var figure: LabFigure = lab.figures[0]
	check(figure.retarget and figure.skeleton != null, "%s is built through the retarget" % body["stem"])
	var clip: String = ""
	for name: String in lab.clip_names:
		if bool(figure.player.get_animation(name).get_meta(&"fingers", false)):
			clip = name
			break
	check(not clip.is_empty(), "kevin_melee has a clip whose fingers move")
	if clip.is_empty():
		return
	var bone: int = figure.skeleton.find_bone("RightIndexIntermediate")
	if bone < 0:
		bone = figure.skeleton.find_bone("LeftIndexIntermediate")
	check(bone >= 0, "%s has an index finger" % body["stem"])
	if bone < 0:
		return
	figure.play(clip, true)
	var turned: float = 0.0
	var first: Quaternion = Quaternion.IDENTITY
	for frame: int in range(40):
		await process_frame
		var now: Quaternion = figure.skeleton.get_bone_pose_rotation(bone)
		if frame == 0:
			first = now
		turned = maxf(turned, rad_to_deg(first.angle_to(now)))
	check(turned > 5.0, "%s's index finger turns in %s (%.1f degrees)" % [body["stem"], clip, turned])
	# Lying dead, the body is on the floor: loose skin (the finger elf's cloak, skinned to its shoulders) holds nobody
	# up (RetargetedBody.LOOSE_SKIN; it held the elf a metre in the air).
	var death: String = "kevin_melee/M CombatDeath01"
	if figure.player.has_animation(death):
		figure.play(death, false)
		await await_until(func() -> bool: return not figure.player.is_playing(), 10.0, "the death's end")
		var hips_at: Array[float] = [INF]
		var watch := func() -> void:
			hips_at[0] = (figure.skeleton.global_transform
				* figure.skeleton.get_bone_global_pose(figure.skeleton.find_bone("Hips"))).origin.y
		figure.skeleton.skeleton_updated.connect(watch)
		await settle(4)
		figure.skeleton.skeleton_updated.disconnect(watch)
		check(hips_at[0] < figure.height * 0.25, "%s lies dead on the floor (hips %.2f m up, %.2f m tall)" % [body["stem"],
			hips_at[0], figure.height])
	figure.arm("engraved broadsword", false, "")
	check(not figure.skeleton.find_children("Worn_weapon", "BoneAttachment3D", false, false).is_empty(),
		"a sword hangs in %s's hand" % body["stem"])

func check_animal(lab: Lab) -> void:
	var fox: Dictionary = lab.model_named("Fox_Mesh2Motion")
	if fox.is_empty() or lab.packs.library("m2m_fox") == null:
		print("animation_lab_smoke: no Mesh2Motion fox installed; its check is left out")
		return
	check(lab.packs.fits(lab.packs.entry("m2m_fox"), fox), "the fox's set fits the fox")
	check(not lab.packs.fits(lab.packs.entry("kevin_melee"), fox), "a humanoid pack does not fit the fox")
	lab.choose_model(0, fox)
	lab.choose_pack(0, "m2m_fox")
	var figure: LabFigure = lab.figures[0]
	check(not figure.retarget and not lab.clip_names.is_empty(), "the fox plays its own set (%d clips)" % lab.clip_names.size())
	if lab.clip_names.is_empty() or figure.skeleton == null:
		return
	figure.play(lab.clip_names[0], true)
	var moved: float = 0.0
	var first: Array[Quaternion] = []
	for frame: int in range(30):
		await process_frame
		for bone: int in range(figure.skeleton.get_bone_count()):
			var now: Quaternion = figure.skeleton.get_bone_pose_rotation(bone)
			if frame == 0:
				first.append(now)
			else:
				moved = maxf(moved, rad_to_deg(first[bone].angle_to(now)))
	check(moved > 3.0, "the fox's bones move in %s (%.1f degrees)" % [lab.clip_names[0], moved])

func check_battle(lab: Lab) -> void:
	var humanoid: Dictionary = {}
	for stem: String in ["Man_Warrior_Male_Fists_Meshy", "Orc_Warrior_Meshy"]:
		if humanoid.is_empty():
			humanoid = lab.model_named(stem)
	if humanoid.is_empty():
		humanoid = lab.models.filtered("", "used", "", "humanoid")[0]
	lab.choose_model(0, humanoid)
	lab.choose_model(1, humanoid)
	for index: int in range(2):
		lab.choose_pack(index, "kevin_melee")
	(lab.ui["speed"] as HSlider).value = 2.5
	var lines: RichTextLabel = lab.ui["log"]
	lines.clear()
	lab.start_battle()
	check(lab.battle.running, "the battle starts")
	await await_until(func() -> bool: return not lab.battle.running, 40.0, "the battle's end")
	var text: String = lines.get_parsed_text()
	check("-- over" in text, "the battle runs to its end")
	check("death: kevin_melee/" in text, "the death is the pack's own clip")
	check(not "(no clip)" in text, "every beat has a clip")
	lab.reset_battle()
	await settle()
	var apart: float = lab.figures[0].position.distance_to(lab.figures[1].position)
	check(apart > lab.figures[0].height, "Reset stands the two apart (%.2f m)" % apart)
