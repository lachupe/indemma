# tier: fast
extends "res://tests/test_support.gd"

# Checks weapons in hand, headlessly and synthetic (no map):
#
#     ./run.sh --headless --script tests/weapons_smoke.gd
#
# - MUME's weapon names, as the census found them, go to their kind, damage class and two-handed
#   default (WeaponKinds), and a blow's verb to the first action a kind plays.
# - On a Meshy body and a Quaternius Modular person (the Bestiary's Puglin, on the library's own
#   rig, was deleted by FEAT.399): a broadsword hangs from the right hand's bone, set on shared meshes and
#   materials and never an override, as long as its kind says, and stays in the fist through a
#   swing; a tower shield goes on the left forearm; both are kept through a new body; bare-handed
#   the sword goes and the guard is the idle; a dagger's pierce thrusts; slashes take their clips in
#   turn; a longbow is held in the left hand at the ready (Ranged_Bow_Idle), drawn on an aim and drawn
#   and loosed on a shot (KayKit's bow, spliced), staying in the fist, while a crossbow keeps its own;
#   a two-hander hangs in the right hand with the left's reach for its grip (GripReach) beside it,
#   stands in the Grip_* guard, and the reach goes with it.
# - An animal and a capsule take a weapon without error and show none.
# - RoomOccupants dresses the player (and the ghost) from a Char.Equipment listing, and a
#   Room.Chars add and update reach the figure's hand.
# - The bearer's side (2026-10-07): with no side no name ever takes a model kept for a side; an evil bearer's
#   weapon takes one of the demonic models of its own kind for about one name in WeaponProps.EVIL_ONE_IN, the same
#   one each time, and never over a model of the weapon's own name; the catalogue gives orcs, trolls and wights the
#   side and Men, Elves and every player none; an orc in the room holds the demonic model, a soldier with the same
#   weapon and an orc player the kit's.

const SideBySide = preload("res://tests/side_by_side.gd")
const WeaponKinds = preload("res://src/runtime/data/weapon_kinds.gd")
const WeaponProps = preload("res://src/runtime/bodies/weapon_props.gd")
const BodyProps = preload("res://src/runtime/bodies/body_props.gd")

const HUNTER: String = "res://assets/creatures/meshy/Man_Ranger_Male_Meshy.glb"
const WOMAN: String = "res://assets/creatures/quaternius/people/Medieval_Woman.gltf"
const HUSKY: String = "res://assets/creatures/quaternius/animals/Husky.gltf"
const HEIGHT: float = 1.7

## Census names: name, kind, class, held in both hands by default.
const NAMES: Array[Array] = [
	["an ornate, steel-shafted warhammer", "hammer", "crush", false],
	["an ornate steel-shafted warhammer", "hammer", "crush", false],
	["an engraved broadsword", "sword", "slash", false],
	["a black runed dagger", "dagger", "pierce", false],
	["a great warsword", "greatsword", "slash", true],
	["great warsword", "greatsword", "slash", true],
	["a dark broadsword", "sword", "slash", false],
	["a mighty dwarven axe", "axe", "cleave", false],
	["a heavy morningstar", "flail", "crush", false],
	["a steel-shafted mattock", "hammer", "crush", false],
	["a war mattock", "hammer", "crush", true],
	["the hammer of belegost", "hammer", "crush", false],
	["hammer of belegost", "hammer", "crush", false],
	["an engraved warhammer", "hammer", "crush", false],
	["a double edged eket", "dagger", "pierce", false],
	["a short spear", "spear", "stab", false],
	["a blackened spear", "spear", "stab", false],
	["an orkish battle-standard", "odd", "stab", false],
	["a battle-standard", "odd", "stab", false],
	["a nasty orkish fang", "dagger", "pierce", false],
	["orkish fang", "dagger", "pierce", false],
	["a dunadan blade", "sword", "slash", false],
	["a battle axe", "greataxe", "cleave", true],
	["the axe of durin", "axe", "cleave", true],
	["a scimitar", "curved", "slash", false],
	["a great black scimitar", "curved", "slash", false],
	["a pick", "axe", "cleave", false],
	["a steel claymore", "greatsword", "slash", true],
	["a ceremonial dagger", "dagger", "pierce", false],
	["a giant spear", "spear", "stab", false],
	["a heavy runed waraxe", "greataxe", "cleave", true],
	["a two-handed sword", "greatsword", "slash", true],
	["a longsword", "sword", "slash", false],
	["a jagged-edged scimitar", "curved", "slash", false],
	["a barbed fang", "dagger", "pierce", false],
	["a cruelly-spiked mace", "mace", "crush", false],
	["a beorning sword", "sword", "slash", false],
	["an elven hunting-spear", "spear", "stab", false],
	["a very large wooden club", "club", "crush", true],
	["an iron-shod mace", "mace", "crush", false],
	["a huge, black mace", "mace", "crush", false],
	["a black runed sceptre", "mace", "crush", false],
	["a stone club", "club", "crush", false],
	["a very heavy branch", "club", "crush", false],
	["a cudgel", "club", "crush", false],
	["a bejewelled oak staff", "staff", "crush", false],
	["an oak staff", "staff", "crush", false],
	["oak staff", "staff", "crush", false],
	["an istari wand", "staff", "crush", false],
	["a quarterstaff", "staff", "crush", false],
	["an elven shortsword with a runic inscription", "sword", "slash", false],
	["a halberd", "polearm", "stab", true],
	["a lance", "polearm", "stab", true],
	["a rapier", "rapier", "pierce", false],
	["a whip", "whip", "whip", false],
	["a scourge", "whip", "whip", false],
	["a crossbow", "crossbow", "missile", true],
	["a sling", "sling", "missile", false],
	["an embellished longbow", "bow", "missile", true],
	["a black horn shortbow", "bow", "missile", true],
	["a falchion", "curved", "slash", false],
	["a cutlass", "curved", "slash", false],
	["a wightblade", "dagger", "pierce", false],
	["a sharp thorn", "dagger", "pierce", false],
	["a dark curved sword", "curved", "slash", false],
	["a backsword", "sword", "slash", false],
	["a tower shield", "shield", "", false],
	["a metal buckler", "shield", "", false],
	["a torch", "light", "", false],
	["a great warsword (flawless); it glows blue", "greatsword", "slash", true],
	["an oak staff as two-handed weapon, having no clue which end is up", "staff", "crush", false],
	["a steel claymore one-handed", "greatsword", "slash", true],
	["soul devourer", "", "", false],
	["something", "", "", false],
	["", "", "", false],
]

## A verb and a kind in a stance, and the first action it should play ("" for none: the fallbacks).
const BLOWS: Array[Array] = [
	["slash", "sword", "sword", "attack_slash"],
	["", "sword", "sword", "attack_slash"],
	["pierce", "dagger", "sword", "attack_thrust"],
	["", "dagger", "sword", "attack_thrust"],
	["stab", "spear", "sword", "attack_thrust"],
	["stab", "polearm", "heavy", "attack_thrust_heavy"],
	["", "sling", "ranged", "shoot_sling"],
	["pierces", "sword", "sword", "attack_thrust"],
	["cleave", "axe", "sword", "attack_chop"],
	["pound", "hammer", "sword", "attack_bash"],
	["crush", "mace", "shield", "attack_bash"],
	["smite", "greatsword", "heavy", "attack_heavy"],
	["smite", "hammer", "sword", "attack_heavy"],
	["", "greataxe", "heavy", "attack_heavy"],
	["whip", "whip", "sword", "attack_slash"],
	["shoot", "bow", "ranged", "shoot_bow"],
	["", "bow", "ranged", "shoot_bow"],
	["shoot", "crossbow", "ranged", "shoot"],
	["bite", "sword", "sword", ""],
	["slash", "", "unarmed", ""],
	["hit", "", "unknown", ""],
]

var failures: int = 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	checks_run += 1
	if not condition:
		failures += 1
		push_error(message)
		printerr("FAILED: " + message)

class WeaponReader extends KitLoad.Reader:
	var ready: bool = false
	var plain: StandardMaterial3D = MaterialLibrary.standard(Color.BLUE, 0.6)

	func ask(_resolved: String) -> bool:
		return true

	func status(_resolved: String) -> ResourceLoader.ThreadLoadStatus:
		return ResourceLoader.THREAD_LOAD_LOADED if ready else ResourceLoader.THREAD_LOAD_IN_PROGRESS

	func take(_resolved: String) -> Resource:
		var model := MeshInstance3D.new()
		model.name = "Sword"
		model.mesh = ShapeLibrary.make_box(Vector3.ONE)
		model.material_override = plain
		var packed := PackedScene.new()
		packed.pack(model)
		model.free()
		return packed

func sword_bearer() -> EntityView:
	var view := EntityView.new()
	view.model = Node3D.new()
	view.add_child(view.model)
	view.add_child(view.plate)
	view.skeleton = Skeleton3D.new()
	view.skeleton.add_bone("RightHand")
	view.model.add_child(view.skeleton)
	root.add_child(view)
	return view

func late_weapons() -> void:
	var ghost: EntityView = sword_bearer()
	var veiled: EntityView = sword_bearer()
	var discarded: EntityView = sword_bearer()
	var reader := WeaponReader.new()
	var previous: KitLoad.Reader = KitLoad.reader
	var previous_mode: KitLoad.Mode = KitLoad.mode
	KitLoad.reader = reader
	KitLoad.mode = KitLoad.Mode.PLAY
	var hover: Material = MaterialLibrary.standard(Color.RED, 0.5)
	for view: EntityView in [ghost, veiled, discarded]:
		view.weapons.set_weapon("a backsword")
		var before: Array[MeshInstance3D] = meshes_of(mount_of(view, "weapon"))
		check(before.size() == 1 and KitLoad.is_stand_in(before[0].mesh), "the first weapon is a stand-in")
		view.marks.set_hover(hover)
	ghost.fader.by_materials = false
	ghost.fader.apply(0.5)
	ghost.marks.set_spirit(true)
	veiled.fader.by_materials = true
	veiled.fader.veil(true)
	discarded.weapons.set_weapon("", false, true)
	reader.ready = true
	KitLoad.settle()
	KitLoad.reader = previous
	KitLoad.mode = previous_mode
	KitLoad.release(WeaponProps.model_path("a backsword", "sword"))
	check(mount_of(discarded, "weapon") == null, "late delivery keeps the empty hand empty")
	for view: EntityView in [ghost, veiled]:
		var pieces: Array[MeshInstance3D] = meshes_of(mount_of(view, "weapon"))
		check(pieces.size() == 1, "the replacement supplies exactly one mesh")
		for mesh: MeshInstance3D in pieces:
			check(not KitLoad.is_stand_in(mesh.mesh) and mesh.material_overlay == hover, "current hover covers the arriving model")
			if view == ghost:
				check(mesh.material_override == MaterialLibrary.shaded(EntityView.SPIRIT_SHADER) and is_equal_approx(mesh.transparency, 0.5), "the replacement takes current spirit and fade")
			else:
				var look := mesh.material_override as BaseMaterial3D
				check(look != null and look.albedo_color.a < 1.0, "the replacement takes the current veil")
			view.marks.set_spirit(false)
			view.marks.set_hover(null)
			view.fader.veil(false)
			view.fader.apply(0.0)
			check(mesh.material_overlay == null and mesh.material_override == reader.plain, "the replacement restores its original material")
			check(mesh.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "the solid weapon still casts no shadow")
	for view: EntityView in [ghost, veiled, discarded]:
		view.free()

func run() -> void:
	late_weapons()
	name_checks()
	await SideBySide.play(self, [body_checks.bind(HUNTER, "Meshy scout"), body_checks.bind(WOMAN, "Modular Medieval Woman")] as Array[Callable])
	await odd_body_checks()
	await equipment_checks()
	await room_checks()
	await side_checks()
	if failures > 0:
		printerr("weapons smoke: %d checks failed" % failures)
		end_test(1)
		return
	print("weapons smoke OK: %d names classed, %d blows chosen; weapons hang in the right hand and follow it, shields on the forearm, kept through a new body, shared and never overridden; the player and Room.Chars dress their figures" % [NAMES.size(), BLOWS.size()])
	end_test(0)

# -- Names and blows -------------------------------------------------------------------

func name_checks() -> void:
	for row: Array in NAMES:
		var name: String = str(row[0])
		var kind: String = WeaponKinds.kind_of(name)
		check(kind == str(row[1]), "%s is a %s (%s)" % [name, row[1], kind])
		check(WeaponKinds.class_of_kind(kind) == str(row[2]), "%s's class is %s (%s)" % [name, row[2], WeaponKinds.class_of_kind(kind)])
		check(WeaponKinds.two_handed_default(name, kind) == bool(row[3]), "%s two-handed: %s" % [name, row[3]])
	check(WeaponKinds.clean("A great warsword (flawless); it glows blue") == "great warsword", "a name is cleaned")
	check(WeaponKinds.head_phrase("the hammer of belegost") == "hammer", "and its head taken before 'of'")
	for verb: String in ["slash", "pierce", "stab", "cleave", "pound", "crush", "smite", "whip", "lash", "shoot", "bite", "claw", "hit"]:
		var damage: String = WeaponKinds.class_of_verb(verb)
		check(damage in WeaponKinds.CLASSES or damage == "natural" or (verb == "hit" and damage.is_empty()),
			"the verb %s names a class (%s)" % [verb, damage])
	check(WeaponKinds.class_of_verb("bite") == "natural" and WeaponKinds.class_of_verb("pound") == "crush"
		and WeaponKinds.class_of_verb("lash") == "whip" and WeaponKinds.class_of_verb("shoot") == "missile", "verbs map to classes")
	for row: Array in BLOWS:
		var found: PackedStringArray = WeaponKinds.actions_for("swing", str(row[0]), str(row[1]), str(row[2]))
		var first: String = found[0] if not found.is_empty() else ""
		check(first == str(row[3]), "%s with a %s (%s) plays %s (%s)" % [row[0], row[1], row[2], row[3], str(found)])
	check(WeaponKinds.actions_for("parry", "", "sword", "shield")[0] == "block", "a parry behind a shield blocks")
	check(WeaponKinds.actions_for("aim", "", "bow", "ranged") == PackedStringArray(["aim_bow", "aim"])
		and WeaponKinds.actions_for("aim", "", "crossbow", "ranged") == PackedStringArray(["aim"])
		and WeaponKinds.actions_for("shoot", "", "bow", "ranged") == PackedStringArray(["shoot_bow", "shoot"]),
		"a bow aims and shoots as a bow, then as a crossbow; a crossbow as itself")
	check(WeaponKinds.stance_of("sword", false, true) == "shield" and WeaponKinds.stance_of("sword", true, false) == "heavy"
		and WeaponKinds.stance_of("bow", true, false) == "ranged" and WeaponKinds.stance_of("", false, false) == "unknown",
		"stances by kind")
	# Lengths within a kind follow the name.
	check(WeaponKinds.length_for("a dagger", "dagger") < WeaponKinds.length_for("a broadsword", "sword")
		and WeaponKinds.length_for("a broadsword", "sword") < WeaponKinds.length_for("a short spear", "spear"),
		"a dagger is shorter than a sword, a sword than a spear")
	check(WeaponKinds.length_for("a shortsword", "sword") < WeaponKinds.length_for("a longsword", "sword"),
		"a shortsword is shorter than a longsword")
	check(WeaponKinds.length_for("a great warsword", "greatsword") <= WeaponKinds.length_of("greatsword") * WeaponKinds.LENGTH_RANGE.y + 0.0001,
		"and a great warsword no longer than the cap")
	var examples: Dictionary = WeaponKinds.examples()
	for kind: String in WeaponKinds.KINDS:
		check(examples.has(kind) and not (examples[kind] as Array).is_empty(), "examples of %s" % kind)
		for name: Variant in examples.get(kind, []):
			check(WeaponKinds.kind_of(str(name)) == kind, "the example %s is a %s (%s)" % [name, kind, WeaponKinds.kind_of(str(name))])

# -- On bodies ---------------------------------------------------------------------------

## A bow on a body with KayKit's bow clips (every body on the library: they are merged into it): the
## guard is the bow's, held low, not the crossbow's aim; an aim draws and holds (Ranged_Bow_Aim), a shot
## draws and looses (Ranged_Bow_Shoot), and the bow stays in the left fist through the shot. A crossbow
## keeps the crossbow's guard and shot. Leaves the figure engaged, holding a crossbow.
func bow_checks(view: EntityView, label: String) -> void:
	view.weapons.set_weapon("an embellished longbow")
	await until_idle(view)
	var bow: BoneAttachment3D = mount_of(view, "weapon")
	check(bow != null and bow.bone_name in BodyProps.LEFT_HAND, "%s: a longbow in the left hand" % label)
	check(view.has_action("shoot_bow") and view.has_action("aim_bow") and view.clips.has("combat_bow"),
		"%s: the body has the bow's clips (%s %s %s)" % [label, view.has_action("shoot_bow"), view.has_action("aim_bow"), view.clips.has("combat_bow")])
	check(view.weapons.guard() == "combat_bow" and view.animator.current_animation == str(view.clips.get("combat_bow", "?")),
		"%s: a bow's guard is the bow held at the ready (%s, playing %s)" % [label, view.weapons.guard(), view.animator.current_animation])
	check(view.animator.get_animation(str(view.clips.get("combat_bow", ""))) != null
		and view.animator.get_animation(str(view.clips.get("combat_bow", ""))).loop_mode == Animation.LOOP_LINEAR,
		"%s: and it loops" % label)
	check(view.weapons.act_armed("aim") and view.actions.acting == "aim_bow" and view.animator.current_animation == "Ranged_Bow_Aim",
		"%s: a bow's aim draws it (%s, %s)" % [label, view.actions.acting, view.animator.current_animation])
	await until_idle(view)
	var hand: int = BodyProps.first_bone(view.skeleton, BodyProps.LEFT_HAND)
	var prop: Node3D = bow.get_child(0) if bow != null and bow.get_child_count() > 0 else null
	var apart: Array[float] = []
	var sample: Callable = func() -> void:
		if prop != null:
			apart.append(prop.global_position.distance_to((view.skeleton.global_transform * view.skeleton.get_bone_global_pose(hand)).origin))
	view.skeleton.skeleton_updated.connect(sample)
	check(view.weapons.act_armed("swing", "shoot") and view.actions.acting == "shoot_bow" and view.animator.current_animation == "Ranged_Bow_Shoot",
		"%s: a bow's shot draws and looses it (%s, %s)" % [label, view.actions.acting, view.animator.current_animation])
	var length: float = view.animator.get_animation("Ranged_Bow_Shoot").length if view.animator.has_animation("Ranged_Bow_Shoot") else 0.0
	check(length > 1.0 and length < 1.8, "%s: the shot takes %.2f s, under a round" % [label, length])
	for frame: int in range(12):
		await process_frame
	view.skeleton.skeleton_updated.disconnect(sample)
	var farthest: float = 0.0
	for seen: float in apart:
		farthest = maxf(farthest, seen)
	check(apart.size() > 8 and farthest <= 0.06 * HEIGHT, "%s: the bow stays in the left fist through the shot (%.3f over %d poses)"
		% [label, farthest, apart.size()])
	await until_idle(view)
	view.weapons.set_weapon("a crossbow")
	await until_idle(view)
	check(view.weapons.guard() == "combat_ranged", "%s: a crossbow keeps the crossbow's guard (%s)" % [label, view.weapons.guard()])
	view.weapons.act_armed("swing", "shoot")
	check(view.actions.acting == "shoot", "%s: and its shot (%s)" % [label, view.actions.acting])
	await until_idle(view)

func build(model: String) -> EntityView:
	var view := EntityView.new()
	root.add_child(view)
	view.configure_creature({"model": model, "height": HEIGHT}, "")
	return view

## Until the figure has finished its one-shot or transition, for at most `seconds`.
func until_idle(view: EntityView, seconds: float = 4.0) -> void:
	var limit: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < limit and (not view.actions.acting.is_empty() or view.moving()):
		await process_frame
	await process_frame

func mount_of(view: EntityView, slot: String) -> BoneAttachment3D:
	if view.skeleton == null:
		return null
	return view.skeleton.get_node_or_null(str(WeaponProps.MOUNTS[slot])) as BoneAttachment3D

func meshes_of(node: Node) -> Array[MeshInstance3D]:
	var found: Array[MeshInstance3D] = []
	if node == null:
		return found
	for each: Node in node.find_children("*", "MeshInstance3D", true, false):
		found.append(each as MeshInstance3D)
	return found

func hand_at(view: EntityView) -> Vector3:
	var skeleton: Skeleton3D = view.skeleton
	var hand: int = BodyProps.first_bone(skeleton, BodyProps.RIGHT_HAND)
	return (skeleton.global_transform * skeleton.get_bone_global_pose(hand)).origin

## The prop's length along its own +Y, in the world.
func length_of(prop: Node3D) -> float:
	var bounds := AABB()
	var first: bool = true
	for mesh: MeshInstance3D in meshes_of(prop):
		var box: AABB = mesh.transform * mesh.get_aabb()
		var walker: Node = mesh.get_parent()
		while walker != prop and walker is Node3D:
			box = (walker as Node3D).transform * box
			walker = walker.get_parent()
		bounds = box if first else bounds.merge(box)
		first = false
	return bounds.size.y * prop.global_basis.y.length()

func body_checks(model: String, label: String) -> void:
	var view: EntityView = build(model)
	var twin: EntityView = build(model)
	await create_timer(0.3).timeout
	check(view.skeleton != null, "%s: has a skeleton" % label)
	if view.skeleton == null:
		view.free()
		twin.free()
		return
	view.weapons.set_weapon("an engraved broadsword")
	twin.weapons.set_weapon("an engraved broadsword")
	check(view.weapons.weapon_kind == "sword" and view.weapons.weapon_class() == "slash" and view.weapons.stance() == "sword",
		"%s: a broadsword is a sword, slashes, and stands as one (%s %s %s)" % [label, view.weapons.weapon_kind, view.weapons.weapon_class(), view.weapons.stance()])
	var mount: BoneAttachment3D = mount_of(view, "weapon")
	check(mount != null, "%s: Worn_weapon hangs" % label)
	if mount == null:
		view.free()
		twin.free()
		return
	check(mount.bone_name in BodyProps.RIGHT_HAND, "%s: on the right hand (%s)" % [label, mount.bone_name])
	var meshes: Array[MeshInstance3D] = meshes_of(mount)
	var twins: Array[MeshInstance3D] = meshes_of(mount_of(twin, "weapon"))
	check(not meshes.is_empty() and meshes.size() == twins.size(), "%s: made of shapes, alike on both figures" % label)
	for index: int in range(meshes.size()):
		var mesh: MeshInstance3D = meshes[index]
		check(mesh.material_override == null, "%s: no material override on %s" % [label, mesh.name])
		check(mesh.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "%s: no shadow" % label)
		if index < twins.size():
			check(mesh.mesh == twins[index].mesh, "%s: the two figures share the mesh" % label)
			check(mesh.mesh.surface_get_material(0) != null and mesh.mesh.surface_get_material(0) == twins[index].mesh.surface_get_material(0),
				"%s: and its material" % label)
	var prop: Node3D = mount.get_child(0)
	# A kit model where data/weapons.json has one for the kind; the shapes otherwise.
	var kit: String = WeaponProps.model_path("an engraved broadsword", "sword")
	check(kit.is_empty() == (prop.get_node_or_null("Shapes") != null), "%s: the sword is %s" % [label, kit if not kit.is_empty() else "built of shapes"])
	var wanted: float = WeaponKinds.length_for("an engraved broadsword", "sword") * HEIGHT
	var length: float = length_of(prop)
	check(absf(length - wanted) <= wanted * 0.1, "%s: the sword is %.2f long, not %.2f" % [label, length, wanted])
	# It follows the hand through a swing: the grip stays in the fist. Read as the skeleton is posed,
	# the only time the retarget's work can be seen (animation_smoke's watch()).
	view.set_engaged(true)
	await until_idle(view)
	var samples: Array[Array] = []
	var sample: Callable = func() -> void:
		samples.append([prop.global_position.distance_to(hand_at(view)), prop.global_basis.y.normalized().dot(view.global_basis.z)])
	view.skeleton.skeleton_updated.connect(sample)
	await process_frame
	await process_frame
	check(not samples.is_empty() and samples[-1][1] > 0.3, "%s: on guard the blade points ahead of the figure (%s)" % [label, str(samples.back())])
	check(view.weapons.act_armed("swing", "slash"), "%s: a slash plays" % label)
	for frame: int in range(12):
		await process_frame
	view.skeleton.skeleton_updated.disconnect(sample)
	var farthest: float = 0.0
	for seen: Array in samples:
		farthest = maxf(farthest, float(seen[0]))
	check(samples.size() > 8 and farthest <= 0.06 * HEIGHT, "%s: the grip stays in the fist through the swing (%.3f over %d poses)"
		% [label, farthest, samples.size()])
	await until_idle(view)
	# Slashes take their clips in turn.
	if view.variants.has("attack_slash"):
		var seen: Array[String] = []
		for turn: int in range(2):
			view.weapons.act_armed("swing", "slash")
			seen.append(view.animator.current_animation)
			await until_idle(view)
		check(seen[0] != seen[1], "%s: slashes rotate (%s)" % [label, str(seen)])
	# A dagger's pierce thrusts.
	view.weapons.set_weapon("a black runed dagger")
	await until_idle(view)
	view.weapons.act_armed("swing", "pierce")
	if view.has_action("attack_thrust"):
		check(view.actions.acting == "attack_thrust" and view.animator.current_animation == view.action_clips["attack_thrust"],
			"%s: a dagger's pierce thrusts (%s)" % [label, view.animator.current_animation])
	await until_idle(view)
	await bow_checks(view, label)
	# Held in both hands: hung in the right hand, the left reaching for its grip (GripReach), which goes
	# with the weapon; its guard is the two-handed grip.
	view.weapons.set_weapon("a great warsword", true)
	check(view.weapons.stance() == "heavy" and mount_of(view, "weapon") != null
		and view.skeleton.get_node_or_null("Worn_weapon_grip") is SkeletonModifier3D,
		"%s: a two-hander hangs in the right hand and the left reaches for its grip" % label)
	check(str(view.clips.get("combat_heavy", "")).begins_with("Grip_"), "%s: its guard holds it in both hands (%s)"
		% [label, view.clips.get("combat_heavy", "")])
	view.weapons.set_weapon("an engraved broadsword")
	check(view.skeleton.get_node_or_null("Worn_weapon_grip") == null, "%s: and the reach goes with it" % label)
	view.weapons.set_weapon("an engraved broadsword")
	# A shield on the left forearm.
	view.weapons.set_shield("a tower shield")
	var shield: BoneAttachment3D = mount_of(view, "shield")
	check(shield != null and shield.bone_name in BodyProps.LEFT_FOREARM, "%s: a tower shield on the left forearm (%s)"
		% [label, shield.bone_name if shield != null else "none"])
	check(view.weapons.stance() == "shield", "%s: stands behind it" % label)
	# Kept through a new body.
	view.rebody({"model": HUNTER, "height": HEIGHT}, "")
	await create_timer(0.2).timeout
	check(mount_of(view, "weapon") != null and mount_of(view, "shield") != null, "%s: kept through a new body" % label)
	# Bare-handed: no sword, and the guard is the idle.
	view.weapons.set_shield("")
	view.weapons.set_weapon("", false, true)
	await until_idle(view)
	check(mount_of(view, "weapon") == null and mount_of(view, "shield") == null, "%s: bare-handed shows nothing" % label)
	check(view.weapons.stance() == "unarmed", "%s: unarmed" % label)
	view.set_engaged(true)
	view.actions.play("idle")
	check(view.animator.current_animation == str(view.clips.get("combat_unarmed", view.clips.get("idle", "")))
		and view.animator.current_animation != str(view.clips.get("combat", "")),
		"%s: an unarmed fighter stands in its fists' guard or idle, never the sword's (%s)" % [label, view.animator.current_animation])
	view.free()
	twin.free()
	await process_frame

func odd_body_checks() -> void:
	if ResourceLoader.exists(HUSKY):
		var wolf: EntityView = build(HUSKY)
		await create_timer(0.2).timeout
		wolf.weapons.set_weapon("a broadsword")
		wolf.weapons.set_shield("a tower shield")
		check(wolf.weapons.act_armed("swing", "slash") or not wolf.has_action("attack"), "a beast (the husky) with a sword still attacks its own way")
		check(mount_of(wolf, "weapon") == null, "and holds nothing: it has no hand")
		wolf.free()
	var capsule := EntityView.new()
	root.add_child(capsule)
	capsule.configure_creature({"model": "", "height": HEIGHT}, "")
	capsule.weapons.set_weapon("a broadsword")
	capsule.weapons.set_shield("a tower shield")
	capsule.weapons.set_offhand("a longbow")
	check(not capsule.weapons.act_armed("swing", "slash") and capsule.weapons.stance() == "shield", "a capsule takes a weapon and plays nothing")
	check(capsule.weapons.learn_class("pierce") == false, "nor learns over a named one")
	capsule.free()
	# A figure whose weapon MUME never named takes its class from its blows.
	var stranger: EntityView = build(HUNTER)
	await create_timer(0.2).timeout
	check(stranger.weapons.stance() == "unknown" and mount_of(stranger, "weapon") == null, "a stranger holds nothing known")
	check(not stranger.weapons.learn_class("bite") and not stranger.weapons.learn_class("hit"), "a bite or a hit says nothing")
	check(stranger.weapons.learn_class("cleave") and stranger.weapons.weapon_class() == "cleave" and mount_of(stranger, "weapon") != null,
		"a cleave shows an axe from then on (%s)" % stranger.weapons.weapon_kind)
	stranger.weapons.set_weapon("", false, true)
	check(not stranger.weapons.learn_class("slash") and mount_of(stranger, "weapon") == null, "never on one MUME says is bare-handed")
	stranger.free()
	await process_frame

# -- The player's equipment and Room.Chars ---------------------------------------------

func equipment_checks() -> void:
	var occupants := RoomOccupants.new()
	root.add_child(occupants)
	var actor := EntityView.new()
	root.add_child(actor)
	actor.configure(Color.WHITE, "You")
	var ghost := EntityView.new()
	root.add_child(ghost)
	ghost.configure(Color.WHITE, "")
	ghost.marks.set_spirit(true)
	occupants.player = actor
	await create_timer(0.3).timeout
	RoomOccupantsBodies.set_player_equipment(occupants, [
		{"slot": "wielded", "label": "wielded two-handed", "name": "a great warsword", "twoHanded": true},
		{"slot": "shield", "label": "worn as shield", "name": "a tower shield"},
		{"slot": "held", "label": "held", "name": "a torch"},
		{"slot": "body", "label": "worn on body", "name": "a leather jerkin"},
	], [ghost])
	for view: EntityView in [actor, ghost]:
		check(view.weapons.weapon_kind == "greatsword" and view.weapons.stance() == "heavy", "the player wields the warsword in both hands: %s %s"
			% [view.weapons.weapon_kind, view.weapons.stance()])
		check(mount_of(view, "weapon") != null and mount_of(view, "shield") != null, "and it and the shield are on the body")
		check(mount_of(view, "offhand") == null, "the torch is left to the light")
	for mesh: MeshInstance3D in meshes_of(mount_of(ghost, "weapon")):
		check(mesh.material_override == MaterialLibrary.shaded(EntityView.SPIRIT_SHADER), "the ghost's sword is a spirit's too")
	ghost.set_carried_light(EntityView.CarriedLight.TRIAL)
	var lantern: Array[MeshInstance3D] = meshes_of(ghost.skeleton.get_node_or_null(BodyProps.CARRIED_MOUNT))
	check(not lantern.is_empty(), "the ghost has a lantern")
	for mesh: MeshInstance3D in lantern:
		check(mesh.material_override == MaterialLibrary.shaded(EntityView.SPIRIT_SHADER), "the new light is a spirit too")
	ghost.marks.set_spirit(false)
	for mesh: MeshInstance3D in lantern:
		check(mesh.material_override is StandardMaterial3D, "the light regains its solid material")
	RoomOccupantsBodies.set_player_equipment(occupants, [{"slot": "held", "label": "held", "name": "a black horn shortbow"}])
	check(actor.weapons.weapon_kind == "bow" and actor.weapons.stance() == "ranged" and mount_of(actor, "weapon") != null,
		"a bow held with nothing wielded is the weapon (%s)" % actor.weapons.weapon_kind)
	var bow: BoneAttachment3D = mount_of(actor, "weapon")
	check(bow != null and bow.bone_name in BodyProps.LEFT_HAND, "a bow in the left hand")
	RoomOccupantsBodies.set_player_equipment(occupants, [])
	check(actor.weapons.stance() == "unarmed" and mount_of(actor, "weapon") == null, "nothing wielded is bare-handed")
	for node: Node in [actor, ghost, occupants]:
		node.free()
	await process_frame

func room_checks() -> void:
	var chars := RoomChars.new()
	chars.apply_set([{"id": 10, "name": "an orc-guard", "position": "standing"}])
	var occupants := RoomOccupants.new()
	root.add_child(occupants)
	occupants.bind(chars)
	occupants.set_viewer(Vector3.ZERO, Vector3(0.0, 0.0, -1.0), true, Rect2())
	occupants.rebuild()
	chars.apply_add({"id": 11, "name": "a dunadan soldier", "position": "standing", "weapon": "broad spear"})
	await create_timer(0.3).timeout
	var soldier: EntityView = occupants.views.get(11)
	check(soldier != null and soldier.weapons.weapon_kind == "spear", "a Room.Chars add puts the spear in hand (%s)"
		% (soldier.weapons.weapon_kind if soldier != null else "none"))
	chars.apply_update({"id": 11, "weapon": "battle axe"})
	check(soldier != null and soldier.weapons.weapon_kind == "greataxe" and soldier.weapons.stance() == "heavy",
		"an update with weapon changes it (%s)" % (soldier.weapons.weapon_kind if soldier != null else "none"))
	chars.apply_update({"id": 10, "weapon": false})
	var guard: EntityView = occupants.views.get(10)
	check(guard != null and guard.weapons.stance() == "unarmed", "weapon false is bare-handed")
	occupants.free()
	chars.free()
	await process_frame
	await usual_gear_checks()

## A creature's usual gear (MumeDB's, MobDatabase.gear_of()) arms its figure where Room.Chars says nothing of a
## weapon; what MUME says, a weapon or false, wins.
func usual_gear_checks() -> void:
	var db := MobDatabase.new()
	db.persist = false
	root.add_child(db)
	db.take_in({"mobs": {
		"dwarven captain": {"names": ["a dwarven captain"], "room": [], "sources": {"mumedb": [{"gear": [
			{"slot": "wielded", "item": "a battle axe"}, {"slot": "worn as shield", "item": "a full metal shield"},
			{"slot": "worn on belt", "item": "a lantern"}]}]}},
		"dwarven guard": {"names": ["a dwarven guard"], "room": [], "sources": {"mumedb": [{"gear": [
			{"slot": "wielded two-handed", "item": "a two-handed axe"}, {"slot": "held", "item": "a house key"}]}]}}}})
	var chars := RoomChars.new()
	var occupants := RoomOccupants.new()
	occupants.database = db
	root.add_child(occupants)
	occupants.bind(chars)
	occupants.set_viewer(Vector3.ZERO, Vector3(0.0, 0.0, -1.0), true, Rect2())
	occupants.rebuild()
	chars.apply_set([{"id": 21, "name": "a dwarven captain", "position": "standing"},
		{"id": 22, "name": "a dwarven guard", "position": "standing"},
		{"id": 23, "name": "a dwarven captain", "position": "standing", "weapon": "dagger"},
		{"id": 24, "name": "a dwarven captain", "position": "standing", "weapon": false}])
	await create_timer(0.3).timeout
	var captain: EntityView = occupants.views.get(21)
	check(captain != null and captain.weapons.weapon_name == "a battle axe" and captain.weapons.stance() != "heavy"
		and captain.weapons.shield_name == "a full metal shield",
		"MUME silent: the usual battle axe in one hand, as it was wielded, and the usual shield (%s, %s)"
		% [captain.weapons.weapon_name if captain != null else "none", captain.weapons.stance() if captain != null else "-"])
	var guard: EntityView = occupants.views.get(22)
	check(guard != null and guard.weapons.weapon_kind == "greataxe" and guard.weapons.stance() == "heavy" and guard.weapons.offhand_name.is_empty(),
		"a weapon wielded two-handed is held in both hands, and a key held is not hung")
	var stabber: EntityView = occupants.views.get(23)
	check(stabber != null and stabber.weapons.weapon_kind == "dagger", "a weapon MUME names wins over the usual one")
	var bare: EntityView = occupants.views.get(24)
	check(bare != null and bare.weapons.weapon_name.is_empty() and bare.weapons.shield_name == "a full metal shield",
		"and so does MUME's word that it holds none; its usual shield it still wears")
	chars.apply_update({"id": 23, "weapon": false})
	check(stabber.weapons.weapon_name.is_empty(), "an update follows MUME")
	occupants.free()
	chars.free()
	db.free()
	await process_frame

# -- The bearer's side -----------------------------------------------------------------

## The mesh of the model at `path`.
func mesh_at(path: String) -> Mesh:
	var scene := load(path) as PackedScene
	if scene == null:
		return null
	var node: Node = scene.instantiate()
	var found: Array[MeshInstance3D] = meshes_of(node)
	var mesh: Mesh = found[0].mesh if not found.is_empty() else null
	node.free()
	return mesh

func side_checks() -> void:
	var named: Dictionary = WeaponProps.data().get("named_only", {})
	var sided: Dictionary = {}
	for path: String in named:
		if str((named[path] as Dictionary).get("side", "")) == "evil":
			sided[path] = str((named[path] as Dictionary)["kind"])
	check(sided.size() == 8, "eight models are kept for evil bearers (%d)" % sided.size())
	var kinds: Dictionary = {}
	for path: String in sided:
		kinds[sided[path]] = true
		check(WeaponProps.sided_models(sided[path], "evil").has(path), "%s is among the evil %ss" % [path.get_file(), sided[path]])
		check(WeaponProps.sided_models(sided[path], "").is_empty(), "no side, no sided %s" % sided[path])
	var examples: Dictionary = WeaponKinds.examples()
	var of_kinds: int = 0
	var reached: int = 0
	var reached_kinds: Dictionary = {}
	var chosen_name: String = ""
	var chosen_kind: String = ""
	for kind: String in examples:
		for name: String in examples[kind]:
			var plain: String = WeaponProps.model_path(name, kind)
			check(not named.has(plain), "%s in a hand of no side is no named-only model (%s)" % [name, plain.get_file()])
			check(WeaponProps.model_path(name, kind, "good") == plain, "%s: a side with no models changes nothing" % name)
			var dark: String = WeaponProps.model_path(name, kind, "evil")
			check(dark == WeaponProps.model_path(name, kind, "evil"), "%s keeps its model in every evil hand" % name)
			if kinds.has(kind):
				of_kinds += 1
			if dark == plain:
				continue
			reached += 1
			reached_kinds[kind] = true
			check(sided.get(dark, "") == kind, "%s in an evil hand is a demonic %s (%s)" % [name, kind, dark.get_file()])
			check(WeaponProps.size_of(name, kind, "evil") > 0.0, "%s has a size in an evil hand" % name)
			if kind == "sword" and chosen_name.is_empty():
				chosen_name = name
				chosen_kind = kind
	check(reached * 4 >= of_kinds and reached * 4 <= of_kinds * 3,
		"about one name in %d of the kinds with demonic models takes one (%d of %d)" % [WeaponProps.EVIL_ONE_IN, reached, of_kinds])
	check(reached_kinds.size() >= 5, "the demonic set shows in most of its kinds (%s)" % str(reached_kinds.keys()))
	var models: Dictionary = WeaponProps.data().get("models", {})
	for name: String in models:
		var kind: String = WeaponKinds.kind_of(name)
		check(WeaponProps.model_path(name, kind, "evil") == str(models[name]), "%s keeps its own model in an evil hand" % name)
	# The catalogue: whose side.
	var catalogue: CreatureCatalogue = CreatureCatalogue.load_default()
	for name: String in ["an orc-guard", "a cave-troll", "a dirty uruk", "a goblin archer", "a barrow-wight"]:
		check(str(catalogue.resolve(name).get("side", "")) == "evil", "%s is on the evil side" % name)
	for name: String in ["a dunadan soldier", "an elven guard", "a dwarven captain", "a hobbit", "a wolf", "a bandit"]:
		check(str(catalogue.resolve(name).get("side", "")).is_empty(), "%s is on no side" % name)
	for name: String in ["*an Orc*", "*a Troll*", "*an Elf*", "Shade"]:
		check(not catalogue.resolve_player(name).has("side"), "the player %s is on no side" % name)
	check(not chosen_name.is_empty(), "one of the example swords is demonic in an evil hand")
	if chosen_name.is_empty():
		return
	# In the room: an orc and a soldier with the same sword, and an orc player.
	var dark_mesh: Mesh = mesh_at(WeaponProps.model_path(chosen_name, chosen_kind, "evil"))
	var plain_mesh: Mesh = mesh_at(WeaponProps.model_path(chosen_name, chosen_kind))
	var chars := RoomChars.new()
	var occupants := RoomOccupants.new()
	root.add_child(occupants)
	occupants.bind(chars)
	occupants.set_viewer(Vector3.ZERO, Vector3(0.0, 0.0, -1.0), true, Rect2())
	occupants.rebuild()
	chars.apply_set([{"id": 31, "name": "an orc-guard", "position": "standing", "weapon": chosen_name},
		{"id": 32, "name": "a dunadan soldier", "position": "standing", "weapon": chosen_name},
		{"id": 33, "name": "*an Orc*", "type": "player", "position": "standing", "weapon": chosen_name}])
	await create_timer(0.6).timeout
	var wants: Dictionary = {31: dark_mesh, 32: plain_mesh, 33: plain_mesh}
	var labels: Dictionary = {31: "an orc", 32: "a soldier", 33: "an orc player"}
	for id: int in wants:
		var view: EntityView = occupants.views.get(id)
		var held: Array[MeshInstance3D] = meshes_of(mount_of(view, "weapon")) if view != null else ([] as Array[MeshInstance3D])
		check(view != null and view.weapons.side == ("evil" if id == 31 else ""), "%s's side (%s)" % [labels[id], view.weapons.side if view != null else "no figure"])
		check(held.size() == 1 and held[0].mesh == wants[id], "%s holds %s as the %s model" % [labels[id], chosen_name,
			"demonic" if id == 31 else "kit's"])
	# A side given later hangs the weapon again; taken away, the kit's comes back.
	var soldier: EntityView = occupants.views.get(32)
	if soldier != null:
		soldier.weapons.set_side("evil")
		var held: Array[MeshInstance3D] = meshes_of(mount_of(soldier, "weapon"))
		check(held.size() >= 1 and held[held.size() - 1].mesh == dark_mesh, "set_side() hangs the weapon afresh")
		soldier.weapons.set_side("")
	print("weapons smoke: the evil side reaches %d of %d example names in %d kinds (of %d example names in all); %s is %s" % [
		reached, of_kinds, reached_kinds.size(), examples.values().reduce(func(sum: int, row: Array) -> int: return sum + row.size(), 0),
		chosen_name, WeaponProps.model_path(chosen_name, chosen_kind, "evil").get_file()])
	occupants.free()
	chars.free()
	await process_frame
