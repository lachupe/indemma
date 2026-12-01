# tier: map
extends "res://tests/animation_support.gd"

# Checks that the bodies show what MUME says of them, headlessly, by where their bones and skin
# actually end up rather than by clip names alone (the helpers: tests/animation_support.gd; the floor, the bash, the
# gaits, riding and the weapon hand are in animation_floor_smoke, animation_people_smoke and animation_hands_smoke).
#
#     ./run.sh --headless --script tests/animation_smoke.gd
#
# - Every position word goes to the intended pose and clip, on a Meshy body, a GLB
#   body, a Quaternius Modular person, the player's profile body and the default body, and on a
#   Quaternius animal with its own clips (resting and sleeping as the head held low, since no
#   animal clip lies down).
# - appearance["clips"] overrides take, and appearance["accessories"] hang on the right bones,
#   emissive and never a light.
# - A bow (KayKit's Character Animations 1.1, baked onto the library) is held at the ready on guard,
#   standing; a shot raises the bow hand ahead at shoulder height and brings it back, the figure on
#   its feet and in its place; an entangled archer does not shoot.

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	await pose_table_checks()
	await creature_checks()
	await dressing_checks()
	await bow_checks()
	finish("animation smoke", "every position word shows its pose on FBX, GLB, Modular, profile, default and animal bodies; clip overrides and accessories take; a bow is held and shot")

# -- The pose table --------------------------------------------------------------------

## Word, pose key and clip, in an order that goes through every transition once.
const TABLE: Array[Array] = [
	["sitting", "sit", "Pose_Sit"],
	["resting", "rest", "Pose_Rest"],
	["sleeping", "sleep", "Pose_Lie"],
	["standing", "idle", "Idle"],
	["bashed", "bashed", "Pose_Lie"],
	["standing", "idle", "Idle"],
	["stunned", "down", "Pose_Lie"],
	["incapacitated", "down", "Pose_Lie"],
	["mortally wounded", "down", "Pose_Lie"],
	["dying", "down", "Pose_Lie"],
	["fighting", "idle", "Idle"],
	["resting", "rest", "Pose_Rest"],
	["sitting", "sit", "Pose_Sit"],
	["standing", "idle", "Idle"],
	["dead", "die", "Death01"],
]

func pose_table_checks() -> void:
	var races := ProfileRaces.new()
	var hobbit: PackedStringArray = races.bodies("hobbit", "warrior")
	check(not hobbit.is_empty(), "the race table gives the hobbit a body")
	# The player's figure, as map_explorer builds it and then gives it the profile's body.
	var player := EntityView.new()
	root.add_child(player)
	player.configure(Color(0.24, 0.8, 0.82), "")
	check(player.skeleton != null and not player.find_children("*", "RetargetedBody", true, false).is_empty(),
		"the default body is a retargeted Meshy body")
	var built: Array[Node] = player.find_children("*", "", true, false)
	check(not built.any(func(node: Node) -> bool: return node.scene_file_path.begins_with("res://assets/characters/")),
		"and no Kenney character")
	await table_on(player, "the default body")
	# Dead, and given the profile's body, it lies where it fell.
	player.rebody({"model": hobbit[0] if not hobbit.is_empty() else CHILD, "height": races.height("hobbit")}, "")
	await process_frame
	check(player.shown == "die" and player.dead, "a dead figure given a new body stays dead")
	player.free()
	var profile := EntityView.new()
	root.add_child(profile)
	profile.configure(Color(0.24, 0.8, 0.82), "")
	profile.rebody({"model": hobbit[0] if not hobbit.is_empty() else CHILD, "height": races.height("hobbit")}, "")
	await table_on(profile, "the hobbit profile body")
	profile.free()
	# A Meshy body, a GLB body, and a Modular person, who ships 24 clips of her own but
	# none for sitting, sleeping or casting, and takes the library's instead.
	var table_bodies: Array[String] = [KNIGHT, GOBLIN]
	var people: PackedStringArray = CreatureCatalogue.find_model_paths("res://assets/creatures/quaternius/people")
	for path: String in people:
		if "Woman" in path and not path in table_bodies:
			table_bodies.append(path)
	check(table_bodies.size() == 3, "the Medieval Woman is installed")
	for path: String in table_bodies:
		var view: EntityView = build({"model": path})
		check(not view.find_children("*", "RetargetedBody", true, false).is_empty(), "%s is animated from the library" % path.get_file())
		await table_on(view, path.get_file())
		view.free()
	await process_frame

func table_on(view: EntityView, label: String) -> void:
	await create_timer(0.3).timeout
	check(view.clips.get("idle", "") == "Idle", "%s: stands in Idle (%s)" % [label, view.clips.get("idle", "")])
	for row: Array in TABLE:
		var word: String = str(row[0])
		view.set_engaged(word == "fighting")
		view.set_pose(word)
		await idle_out(view)
		var expected: String = str(row[2])
		if word == "fighting":
			expected = "Sword_Idle"
		check(view.shown == str(row[1]) or (row[1] == "idle" and view.shown == "idle"),
			"%s: %s shows %s (shows %s)" % [label, word, row[1], view.shown])
		# Standing a while, a figure may fidget.
		check(current(view) == expected or (expected == "Idle" and current(view) == view.action_clips.get("fidget", "")),
			"%s: %s plays %s (plays %s)" % [label, word, expected, current(view)])
		if row[1] == "down":
			check(float(view.life.get("daze")) > 0.0, "%s: %s is dazed" % [label, word])
		elif row[1] in ["sit", "rest", "sleep", "bashed"]:
			check(float(view.life.get("breathe")) > 0.0 and float(view.life.get("daze")) == 0.0,
				"%s: %s breathes, not dazed" % [label, word])
		elif row[1] == "idle":
			check(float(view.life.get("breathe")) == 0.0, "%s: standing leaves breathing to the clip" % label)
	check(view.is_down() and view.dead, "%s: the dead lie dead" % label)
	view.set_engaged(false)

# -- Creatures with their own clips ----------------------------------------------------

func creature_checks() -> void:
	var horse_path: String = creature_path(["Horse", "Horse_White"], "uaa/Horse.gltf")
	if not horse_path.is_empty():
		var horse: EntityView = build({"model": horse_path, "height": 2.0})
		await create_timer(0.2).timeout
		var wanted: Dictionary = {"idle": "Idle", "walk": "Walk", "jog": "Gallop", "run": "Gallop",
			"rest": "Idle_Headlow", "sleep": "Idle_Headlow", "down": "Idle_Headlow", "die": "Death"}
		for pose: String in wanted:
			check(str(horse.clips.get(pose, "")).ends_with(str(wanted[pose])),
				"the horse's %s is %s (%s)" % [pose, wanted[pose], horse.clips.get(pose, "")])
		for action: String in ["attack", "hit_head", "hit_body", "die", "fidget", "knockdown"]:
			check(horse.has_action(action), "the horse can " + action)
		for word: String in ["resting", "sleeping", "standing", "dead"]:
			horse.set_pose(word)
			await create_timer(0.3 if word != "dead" else 1.8).timeout
		check(horse.shown == "die" and horse.dead, "a horse dies")
		horse.free()
	# The husky: the Quaternius animals' clips (the wolf the same, now only a clip source for the Tripo retarget, FEAT.399).
	var husky_path: String = creature_path(["Husky"], "uaa/Husky.gltf")
	if not husky_path.is_empty():
		var husky: EntityView = build({"model": husky_path, "height": 1.0})
		await create_timer(0.2).timeout
		check(str(husky.clips.get("rest", "")).ends_with("Idle_2_HeadLow"), "a husky rests with its head low (%s)" % husky.clips.get("rest", ""))
		check(str(husky.action_clips.get("attack", "")).ends_with("Attack"), "and attacks (%s)" % husky.action_clips.get("attack", ""))
		husky.free()
	# The Tripo warg (docs/current/assets-and-models.md, "Tripo"): found by the name of a warg, with the wolf's clips retargeted onto its own rig.
	var catalogue := CreatureCatalogue.load_default()
	var warg_look: Dictionary = catalogue.resolve("A hungry warg")
	check(str(warg_look.get("model", "")).ends_with("tripo/Warg_Tripo.glb"), "a warg is the Tripo warg: %s" % warg_look.get("model", ""))
	if str(warg_look.get("model", "")).ends_with("Warg_Tripo.glb"):
		var warg: EntityView = build(warg_look)
		await create_timer(0.2).timeout
		check(str(warg.clips.get("walk", "")).ends_with("Walk") and str(warg.clips.get("run", "")).ends_with("Gallop")
			and str(warg.clips.get("rest", "")).ends_with("Idle_2_HeadLow"), "it walks, gallops and rests head low: %s" % str(warg.clips))
		check(str(warg.action_clips.get("attack", "")).ends_with("Attack") and str(warg.action_clips.get("die", "")).ends_with("Death")
			and str(warg.action_clips.get("hit_head", "")).ends_with("Idle_HitReact1"), "bites, flinches and dies: %s" % str(warg.action_clips))
		warg.free()
	# The Tripo kraken, pinned by hand in mobs.json with its own clip names: Slam is its bash.
	var mobs: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/mobs/mobs.json"))
	var pin: Dictionary = ((mobs.get("mobs", mobs) as Dictionary).get("kraken", {}) as Dictionary).get("model", {})
	check(str(pin.get("model", "")).ends_with("tripo/Fornost_Cephalopod_Tripo.glb"), "the kraken is pinned to the Tripo kraken: %s" % pin)
	var kraken_look: Dictionary = CreatureCatalogue.with_choice(catalogue.appearance_of("beast", ""), pin)
	var kraken: EntityView = build(kraken_look)
	await create_timer(0.2).timeout
	check(str(kraken.clips.get("idle", "")).ends_with("Idle") and str(kraken.clips.get("walk", "")).ends_with("Walk"),
		"the kraken floats and crawls: %s" % str(kraken.clips))
	check(str(kraken.action_clips.get("attack", "")).ends_with("Attack") and str(kraken.action_clips.get("attack_bash", "")).ends_with("Slam")
		and str(kraken.action_clips.get("die", "")).ends_with("Death") and str(kraken.action_clips.get("hit_head", "")).ends_with("HitReact"),
		"lashes, slams, flinches and dies: %s" % str(kraken.action_clips))
	kraken.free()
	# The super mobs' Tripo bodies (docs/current/assets-and-models.md, "Tripo"), each pinned with its signature clips on the slots.
	var smobs: Dictionary = {
		"mithnaur the dragon": {"clips": {"sleep": "Sleep", "walk": "Walk", "run": "Gallop"},
			"actions": {"attack": "Attack", "cast_release": "FireBreath", "attack_bash": "TailSweep", "die": "Death"}},
		"scaly beast": {"clips": {"walk": "Walk", "run": "Gallop"},
			"actions": {"attack": "Attack", "attack_bash": "TailSlap", "attack_heavy": "ClawRake", "fidget": "Hiss"}},
		"mormaeg the spider": {"clips": {"walk": "Walk", "run": "Gallop"},
			"actions": {"attack": "Attack", "attack_heavy": "PoisonBite", "cast_release": "WebCast", "die": "Death"}},
	}
	for key: String in smobs:
		var smob_pin: Dictionary = ((mobs.get("mobs", mobs) as Dictionary).get(key, {}) as Dictionary).get("model", {})
		var look: Dictionary = CreatureCatalogue.with_choice(catalogue.appearance_of(str(smob_pin.get("archetype", "")), ""), smob_pin)
		var body: EntityView = build(look)
		await create_timer(0.2).timeout
		var wanted: Dictionary = smobs[key]
		for slot: String in wanted["clips"]:
			check(str(body.clips.get(slot, "")).ends_with(str(wanted["clips"][slot])),
				"%s's %s is %s: %s" % [key, slot, wanted["clips"][slot], body.clips.get(slot, "")])
		for slot: String in wanted["actions"]:
			check(str(body.action_clips.get(slot, "")).ends_with(str(wanted["actions"][slot])),
				"%s's %s is %s: %s" % [key, slot, wanted["actions"][slot], body.action_clips.get(slot, "")])
		body.free()
	# Easy Enemy names every clip after its creature (the rat this checked was deleted by FEAT.399; the spider is kept).
	var spider_path: String = creature_path(["Spider"], "polypizza/Spider.glb")
	check(not spider_path.is_empty(), "the Easy Enemy spider is installed")
	if not spider_path.is_empty():
		var spider: EntityView = build({"model": spider_path, "height": 0.6})
		await create_timer(0.2).timeout
		check(str(spider.clips.get("idle", "")).ends_with("Spider_Idle") and str(spider.clips.get("jog", "")).ends_with("Spider_Walk"),
			"a spider's clips bind by their suffix, and it walks where it has no run: %s" % str(spider.clips))
		check(str(spider.action_clips.get("attack", "")).ends_with("Spider_Attack") and str(spider.action_clips.get("die", "")).ends_with("Spider_Death"),
			"its attack and death too: %s" % str(spider.action_clips))
		spider.free()
	await process_frame

# -- Overrides and accessories ---------------------------------------------------------

func dressing_checks() -> void:
	var zombie: EntityView = build({"model": KNIGHT, "clips": {"idle": "Zombie_Idle", "walk": "Zombie_Walk_Fwd", "attack": "Zombie_Scratch"}})
	await create_timer(0.3).timeout
	check(current(zombie) == "Zombie_Idle", "a clip override takes: stands in %s" % current(zombie))
	check(zombie.action_clips.get("attack", "") == "Zombie_Scratch", "and for an action")
	zombie.move_to(zombie.position + Vector3(2.0, 0.0, 0.0), 0.5)
	await process_frame
	check(current(zombie) == "Zombie_Walk_Fwd", "and walks its own walk (%s)" % current(zombie))
	zombie.free()

	# A wizard in a plain man's body: a wizard's body may wear a hat of its own already.
	var wizard: EntityView = build({"model": HUNTER, "accessories": ["staff", "hat",
		{"kind": "light", "style": "lantern"}, "cloak"]})
	watch(wizard)
	await create_timer(0.4).timeout
	for kind: String in ["staff", "hat", "light", "cloak"]:
		var worn: Node = wizard.find_child("Worn_%s" % kind, true, false)
		check(worn is BoneAttachment3D, "the wizard wears a %s" % kind)
		if worn is BoneAttachment3D:
			var prop: Node3D = (worn as Node).get_child(0)
			check(prop.visible, "and it is shown: %s" % kind)
			check(not prop.find_children("*", "MeshInstance3D", true, false).is_empty(), "made of shapes: %s" % kind)
	var staff: BoneAttachment3D = wizard.find_child("Worn_staff", true, false)
	var hat: BoneAttachment3D = wizard.find_child("Worn_hat", true, false)
	if staff != null and hat != null:
		check(staff.bone_name == "RightHand", "the staff is in the right hand (%s)" % staff.bone_name)
		var foot: Vector3 = (staff.get_child(0) as Node3D).global_position
		check(absf(foot.y) < 0.1, "its foot on the floor while standing (%.2f)" % foot.y)
		var brim: float = (hat.get_child(0) as Node3D).global_position.y
		check(brim > HEIGHT * 0.8 and brim < HEIGHT * 1.05, "the hat sits on the head (%.2f)" % brim)
		# Sized to the head beneath it, which on these bodies is big, but not to the ears.
		var widest: float = 0.0
		for shape: Node in hat.find_children("*", "MeshInstance3D", true, false):
			var cylinder := (shape as MeshInstance3D).mesh as CylinderMesh
			if cylinder != null:
				widest = maxf(widest, cylinder.bottom_radius * (shape as MeshInstance3D).global_basis.get_scale().x)
		check(widest > HEIGHT * 0.1 and widest < HEIGHT * 0.3, "the hat's brim is a hat's, not a parasol (%.2f)" % widest)
		# It moves with the head: lying down takes it to the floor.
		wizard.set_pose("sleeping")
		await idle_out(wizard)
		check((hat.get_child(0) as Node3D).global_position.y < HEIGHT * 0.4,
			"and goes down with the head (%.2f)" % (hat.get_child(0) as Node3D).global_position.y)
	check(wizard.find_children("*", "Light3D", true, false).is_empty(), "nothing worn gives off light")
	var lantern: Node = wizard.find_child("Worn_light", true, false)
	if lantern != null:
		var glowing: bool = false
		for shape: Node in lantern.find_children("*", "MeshInstance3D", true, false):
			var tint := (shape as MeshInstance3D).material_override as StandardMaterial3D
			if tint != null and tint.emission_enabled and tint.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
				glowing = true
		check(glowing, "the lantern glows by an emissive, unshaded shape")
	# Kept through a new body.
	wizard.attach_accessory("crown", {})
	wizard.rebody({"model": KNIGHT, "height": HEIGHT, "accessories": ["staff"]}, "")
	check(wizard.find_child("Worn_crown", true, false) != null and wizard.find_child("Worn_staff", true, false) != null,
		"props are kept through a new body")
	watched = null
	wizard.free()
	# A GLB body wears them too, and the default body.
	var goblin: EntityView = build({"model": GOBLIN, "accessories": ["circlet", "light"]})
	await create_timer(0.3).timeout
	check(goblin.find_child("Worn_circlet", true, false) != null and goblin.find_child("Worn_light", true, false) != null,
		"a GLB body wears a circlet and carries a torch")
	goblin.free()
	var plain := EntityView.new()
	root.add_child(plain)
	plain.configure(Color.WHITE, "", "someone")
	check(plain.attach_accessory("cloak", {"tint": Color(0.3, 0.1, 0.1)}) != null, "the default body wears a cloak")
	check(plain.attach_accessory("wings", {}) == null, "an unknown prop is refused")
	plain.free()
	await process_frame

## A bow on the Knight: on guard it stands in the bow's ready pose; a shot's draw puts the left hand,
## which holds the bow, ahead of the chest at shoulder height, and the body stays standing where it is.
func bow_checks() -> void:
	var view: EntityView = build({"model": KNIGHT})
	watch(view)
	await create_timer(0.3).timeout
	var standing: float = float(seen.get("hips", 0.0))
	var start: Vector3 = view.global_position
	view.weapons.set_weapon("an embellished longbow")
	view.set_engaged(true)
	await idle_out(view)
	check(current(view) == "Ranged_Bow_Idle", "an engaged archer stands at the ready: %s" % current(view))
	check(float(seen.get("hips", 0.0)) > standing * 0.85, "on its feet (hips %.3f against %.3f)" % [seen.get("hips", 0.0), standing])
	var skeleton: Skeleton3D = view.skeleton
	var forward: Vector3 = view.global_basis.z.normalized()
	check(view.weapons.act_armed("swing", "shoot") and current(view) == "Ranged_Bow_Shoot", "a shot plays the bow's: %s" % current(view))
	var ahead: float = -INF
	var raised: float = -INF
	var lowest: float = INF
	var began: int = Time.get_ticks_msec()
	while view.actions.acting == "shoot_bow" and Time.get_ticks_msec() - began < 3000:
		var hand: Vector3 = bone_at(skeleton, "LeftHand")
		var chest: Vector3 = bone_at(skeleton, "UpperChest")
		ahead = maxf(ahead, (hand - chest).dot(forward) / view._height)
		raised = maxf(raised, (hand.y - chest.y) / view._height)
		lowest = minf(lowest, float(seen.get("hips", INF)))
		await process_frame
	var took: float = (Time.get_ticks_msec() - began) / 1000.0
	check(ahead > 0.2 and raised > -0.05, "the draw holds the bow out ahead at shoulder height (%.2f ahead, %.2f above the chest)" % [ahead, raised])
	check(lowest > standing * 0.85, "standing through the shot (hips %.3f against %.3f)" % [lowest, standing])
	check(took > 1.0 and took < 2.0, "the shot takes %.2f s" % took)
	check(view.global_position.is_equal_approx(start), "and the archer stays where it stood")
	await idle_out(view)
	check(current(view) == "Ranged_Bow_Idle", "then stands at the ready again: %s" % current(view))
	view.marks.set_affect("entangled", true)
	check(not view.weapons.act_armed("swing", "shoot"), "an entangled archer does not shoot")
	view.marks.set_affect("entangled", false)
	view.queue_free()
	await process_frame
