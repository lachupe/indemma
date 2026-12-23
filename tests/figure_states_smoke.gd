# tier: fast
extends "res://tests/test_support.gd"

const Avatars = preload("res://src/runtime/profile/avatar_catalogue.gd")
const CarriedLight = preload("res://src/runtime/bodies/carried_light.gd")
const WeaponProps = preload("res://src/runtime/bodies/weapon_props.gd")
const WeaponKinds = preload("res://src/runtime/data/weapon_kinds.gd")
const BODIES: String = "res://src/runtime/bodies/"
const LIGHTS: PackedStringArray = ["torch", "lantern", "staff", "gem"]

var failed: bool = false
var warm: ShaderWarmup
var mount: EntityView
var checked: int = 0
var outside: Dictionary[String, String] = {}


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	warm = ShaderWarmup.new()
	warm.read_kinds()
	warm.drawn_kinds()
	mount = EntityView.new()
	root.add_child(mount)
	mount.configure(Color.GRAY, "")
	var figures: Array[EntityView] = one_of_each()
	check(not figures.is_empty() and figures.any(func(figure: EntityView) -> bool: return figure.skeleton != null),
		"the player bodies and the creatures give figures on a skeleton")
	for figure: EntityView in figures:
		dress(figure)
		every_setter(figure)
		await states_that_rise(figure)
		await together(figure)
	if not figures.is_empty():
		every_weapon(figures[0])
	for figure: EntityView in figures:
		figure.free()
	mount.free()
	warm.free()
	for id: String in outside:
		check(false, "%s draws a kind the warm-up does not hold: %s" % [outside[id], id])
	print("figure_states_smoke: ", "FAILED" if failed else "passed", ", %d figures, %d states" % [figures.size(), checked])
	end_test(1 if failed else 0)


func one_of_each() -> Array[EntityView]:
	var paths: PackedStringArray = Avatars.new().bodies()
	paths.append_array(CreatureCatalogue.load_default().model_paths)
	var kept: Array[EntityView] = []
	var seen: Dictionary[String, bool] = {}
	for path: String in paths:
		var figure := EntityView.new()
		figure.high_quality_preview = true
		figure.name = path.get_file().get_basename().validate_node_name()
		root.add_child(figure)
		figure.configure_creature({"model": path, "height": 1.8}, "")
		var ids: Array = drawn_by(figure).keys()
		ids.sort()
		var signature: String = "%s %s" % [figure.skeleton != null, ids]
		if seen.has(signature):
			figure.free()
			continue
		seen[signature] = true
		kept.append(figure)
	return kept


func drawn_by(figure: EntityView) -> Dictionary[String, bool]:
	var ids: Dictionary[String, bool] = {}
	for piece: Node in figure.find_children("*", "GeometryInstance3D", true, false):
		for kind: Dictionary in warm.kinds_of(piece as GeometryInstance3D):
			ids[ShaderWarmup.kind_id(kind)] = true
	return ids


func held(figure: EntityView, state: String) -> void:
	checked += 1
	for id: String in drawn_by(figure):
		if not warm.known.has(id) and not outside.has(id):
			outside[id] = "%s, %s," % [figure.name, state]


func dress(figure: EntityView) -> void:
	for kind: String in EntityView.BodyProps.KINDS:
		figure.attach_accessory(kind, {})
	for light: Dictionary in lights():
		figure.attach_accessory(str(light["kind"]), TypedRead.dict(light, "params"))
	figure.weapons.set_weapon("a sword")
	figure.weapons.set_shield("a shield")
	held(figure, "dressed")


func lights() -> Array[Dictionary]:
	var looks: Array[Dictionary] = []
	for kind: String in LIGHTS:
		for lit: bool in [true, false]:
			looks.append(CarriedLight.look("a light", {"kind": kind}, "hand", lit))
	return looks


func parts_of(figure: EntityView) -> Array[Object]:
	var parts: Array[Object] = [figure]
	for property: Dictionary in figure.get_property_list():
		if int(property["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE == 0:
			continue
		var value: Variant = figure.get(str(property["name"]))
		if not value is RefCounted:
			continue
		var part: RefCounted = value
		var script: Script = part.get_script()
		if script != null and script.resource_path.begins_with(BODIES):
			parts.append(part)
	return parts


func every_setter(figure: EntityView) -> void:
	var called: int = 0
	for part: Object in parts_of(figure):
		var script: Script = part.get_script()
		for method: Dictionary in script.get_script_method_list():
			var name: String = str(method["name"])
			if not name.begins_with("set_"):
				continue
			var calls: Array[Array] = calls_of(name, TypedRead.arr(method, "args"), figure)
			check(not calls.is_empty(), "%s.%s sets a state of a figure this test has no value for: add it to calls_of()"
				% [script.resource_path.get_file(), name])
			for given: Array in calls:
				part.callv(name, given)
				called += 1
				held(figure, "%s(%s)" % [name, given])
	check(called > 0, "%s has states to set" % figure.name)
	figure.marks.set_shell_allowed(true)


func calls_of(name: String, args: Array, figure: EntityView) -> Array[Array]:
	match name:
		"set_pose":
			return [["sleeping"], ["standing"]]
		"set_held_pose":
			return [["sit"], [""]]
		"set_water":
			return [["swim"], ["float"], ["dive"], [""]]
		"set_carried_light":
			var carried: Array[Array] = []
			for light: Dictionary in lights():
				carried.append([light])
			return carried
		"set_ring_tint":
			return [[Color.RED]]
		"set_hover":
			return [[WorldHover.rim()], [null]]
		"set_prop_overlay":
			var pieces: Array[Node] = figure.find_children("*", "MeshInstance3D", true, false)
			return [[pieces[0], WorldHover.rim()], [pieces[0], null]]
		"set_bond":
			var bonds: Array[Array] = []
			for bond: int in EntityView.Bond.values():
				bonds.append([bond])
			bonds.append([EntityView.Bond.NONE])
			return bonds
		"set_affect":
			var affects: Array[Array] = [["bleeding", true], ["bleeding", false]]
			for affect: String in EntityView.CONDITION_TINTS.keys() + BodyMarks.SHELLS.keys():
				affects.append([affect, true])
				affects.append([affect, false])
			return affects
		"set_speed":
			return [[1.0]]
		"set_mounted":
			return [[mount], [null]]
		"set_side":
			return [["evil"], [""]]
		"set_weapon", "set_offhand":
			return [["a dagger"], ["a sword"]]
		"set_shield":
			return [["a shield"]]
	if args.is_empty() or not args.all(func(arg: Dictionary) -> bool: return int(arg["type"]) == TYPE_BOOL):
		return []
	var on: Array = []
	var off: Array = []
	for index: int in args.size():
		on.append(true)
		off.append(false)
	return [on, off]


func states_that_rise(figure: EntityView) -> void:
	for shell: String in BodyMarks.SHELLS:
		figure.marks.set_affect(shell, true)
		check(await await_frames_until(func() -> bool: return figure.marks.shell_material() != null, 30.0), "%s is drawn" % shell)
		held(figure, shell)
		figure.marks.set_affect(shell, false)
	figure.marks.pulse(Color.RED)
	check(await await_frames_until(func() -> bool: return figure.marks.overlay_colour().a > 0.1, 30.0), "a pulse is drawn")
	held(figure, "pulse")
	figure.marks.bleed()
	held(figure, "bleed")
	figure.fader.apply(0.5)
	held(figure, "half faded")
	figure.fader.apply(0.0)


func together(figure: EntityView) -> void:
	figure.marks.set_affect("sanctuary", true)
	check(await await_frames_until(func() -> bool: return figure.marks.shell_material() != null, 30.0), "sanctuary is drawn with the rest")
	figure.marks.set_affect("poisoned", true)
	figure.marks.set_hover(WorldHover.rim())
	figure.set_veiled(true)
	held(figure, "veiled, tinted and hovered")
	figure.marks.set_spirit(true)
	held(figure, "a spirit, tinted and hovered")
	figure.marks.set_spirit(false)
	figure.dead = true
	figure.set_veiled(true)
	held(figure, "dead")
	figure.dead = false
	figure.set_veiled(false)
	figure.marks.set_hover(null)
	figure.marks.clear_affects()


func every_weapon(figure: EntityView) -> void:
	var names: PackedStringArray = WeaponKinds.KINDS + PackedStringArray(TypedRead.dict(WeaponProps.data(), "models").keys())
	for name: String in names:
		figure.weapons.set_weapon(name)
		held(figure, "with %s" % name)
		figure.set_veiled(true)
		held(figure, "veiled with %s" % name)
		figure.set_veiled(false)
		figure.marks.set_affect("poisoned", true)
		held(figure, "tinted with %s" % name)
		figure.marks.set_affect("poisoned", false)
		figure.marks.set_spirit(true)
		held(figure, "a spirit with %s" % name)
		figure.marks.set_spirit(false)
