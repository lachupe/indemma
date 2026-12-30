# tier: fast
extends "res://tests/test_support.gd"

const WINDOWED_MODEL: String = "res://made-up/prancing_pony_inn.glb"

class Space extends Node3D:
	var catalogue: MapCatalogue = null
	var entry: Dictionary = {"room": "1", "dir": "east"}

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func add(map: MapCatalogue, id: String, cell: Vector3i, exits: Dictionary) -> void:
	var built: Dictionary = {}
	for direction: String in exits:
		built[direction] = {"flags": ["DOOR", "EXIT"], "outgoing": [str(exits[direction])], "door_name": "",
			"door_flags": ["HIDDEN"], "fields": {}}
	map.index_room({"room_id": id, "server_id": "", "name": "Room " + id, "attributes": {}, "map_position_enu": [cell.x, cell.y, cell.z],
		"fields": {"terrain": ["FIELD"]}, "exits": built})

func made_up(street: Dictionary, inside: Dictionary) -> MapCatalogue:
	var map := MapCatalogue.new()
	add(map, "1", Vector3i(0, 0, 0), {"east": "2"})
	add(map, "2", Vector3i(1, 0, 0), {"west": "1"})
	var secret := {"secret": true, "seamless": false, "delayed": false, "label": ""}
	BakedFixture.edge_rows(map, {"exit_doors": {"1:east": secret, "2:west": secret}})
	var cover := {"of": "kit", "family": "worked", "kit": "", "reach": [0.7, 0.7]}
	var file := WayRecords.new()
	file.found = true
	file.side_rows = {"1:east|2:west": {"key": "1:east|2:west", "kind": "door", "states": ["open", "closed"],
		"leaf": {"kind": "slab", "hinge": "a"}, "faces": {
		"a": {"room": "1", "dir": "east", "secret": true, "covered": true, "cover": cover}.merged(street, true),
		"b": {"room": "2", "dir": "west", "secret": true, "covered": true, "cover": cover}.merged(inside, true)}}}
	map.set_meta(&"way_records", file)
	return map

func porch(map: MapCatalogue) -> Node3D:
	var space := Space.new()
	space.catalogue = map
	root.add_child(space)
	var icon := PortalIcon.new()
	space.add_child(icon)
	icon.extent = AABB(Vector3(-4.0, 0.0, -4.0), Vector3(8.0, 6.0, 8.0))
	icon.model_path = WINDOWED_MODEL
	icon.attach_inhabited_porch("house", {"id": "space:made-up"})
	return icon

func lit_holder() -> Node3D:
	var holder := Node3D.new()
	root.add_child(holder)
	PropLights.attach_porch(holder, Vector3.UP * 2.0)
	ModelWindows.attach(holder, WINDOWED_MODEL, Transform3D.IDENTITY, {"id": "space:made-up"})
	return holder

func roof(map: MapCatalogue) -> Node3D:
	var made := MapRoof.new()
	root.add_child(made)
	PropLights.attach_porch(made, Vector3.UP * 2.0)
	ModelWindows.attach(made, WINDOWED_MODEL, Transform3D.IDENTITY, {"id": "space:made-up"})
	made.roof_facts = {"ways": [[Vector3i(1, 0, 0), Grid.SIDES.find("west"), "1", true, "2"]]}
	var covered: Array[Vector3i] = [Vector3i(1, 0, 0)]
	made.darken_secret_front(covered, map)
	return made

func legend(map: MapCatalogue) -> Node3D:
	var made := lit_holder()
	LegendHouse.darken_secret_front(made, map, {"front": {"room": "1", "dir": "east", "to": "2"}})
	return made

func shows(holder: Node3D, lit: bool, message: String) -> void:
	var lamps: int = 0
	var windows: int = 0
	for part: Node in holder.find_children("*", "GeometryInstance3D", true, false):
		var drawn := part as GeometryInstance3D
		if drawn.has_meta(PropLights.PORCH_LAMP):
			lamps += 1
			var lamp: OmniLight3D = drawn.get_meta(PropLights.PORCH_LAMP)
			check((float(lamp.get_meta("energy")) > 0.0) == lit, message + ": the lamp's light")
			var glow: Variant = (drawn.material_override as ShaderMaterial).get_shader_parameter("glow_strength")
			check(glow != null and (float(glow) > 0.0) == lit, message + ": the lamp's glow")
		elif drawn is MultiMeshInstance3D:
			windows += 1
			var dark: Variant = (drawn.material_override as ShaderMaterial).get_shader_parameter(SecretDark.PANE_PARAMETER)
			check((dark == null or float(dark) == 0.0) == lit, message + ": the windows")
			check(drawn.visible, message + ": the window frames stay")
	check(lamps == 1 and windows == 1, message + ": one porch lamp and its windows are there")

func seen_by_visit(make: Callable, map: MapCatalogue, room: String, message: String) -> void:
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	var holder: Node3D = make.call(map)
	shows(holder, false, message + ", not seen yet")
	policy.visit(room)
	await process_frame
	shows(holder, true, message + ", seen while it stands")
	shows(make.call(map), true, message + ", built after it was seen")

func dark_after_a_visit_inside(make: Callable, map: MapCatalogue, message: String) -> void:
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	var holder: Node3D = make.call(map)
	shows(holder, false, message + ", not seen yet")
	policy.visit("2")
	await process_frame
	shows(holder, false, message + ", visited inside while it stands")
	shows(make.call(map), false, message + ", built after the visit inside")
	policy.learn("1", "east")
	shows(holder, true, message + ", found while it stands")
	shows(make.call(map), true, message + ", built after the find")

func stairway(from: String, direction: String) -> void:
	var map := MapCatalogue.new()
	add(map, "1", Vector3i(0, 0, 0), {"up": "2"})
	add(map, "2", Vector3i(0, 0, 1), {"down": "1"})
	var secret := {"secret": true, "seamless": false, "delayed": false, "label": ""}
	BakedFixture.edge_rows(map, {"exit_doors": {"1:up": secret, "2:down": secret}})
	var file := WayRecords.new()
	file.found = true
	map.set_meta(&"way_records", file)
	var what: String = "a secret way " + direction + " with no side row"
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	var record := {"front": {"room": from, "dir": direction, "to": "2" if from == "1" else "1"}}
	var holder: Node3D = lit_holder()
	LegendHouse.darken_secret_front(holder, map, record)
	shows(holder, false, what + ", not found")
	policy.learn(from, direction)
	shows(holder, true, what + ", found while it stands")
	var built: Node3D = lit_holder()
	LegendHouse.darken_secret_front(built, map, record)
	shows(built, true, what + ", built after the find")

func one_way_dark_only() -> void:
	var map: MapCatalogue = made_up({}, {})
	DiscoveryPolicy.of(map).configure(map, {}, true)
	var dark: Node3D = porch(map)
	var lit: Node3D = lit_holder()
	shows(dark, false, "the house of the way not found")
	shows(lit, true, "its neighbour, which has no such way")

func run() -> void:
	one_way_dark_only()
	for make: Callable in [porch, roof, legend]:
		var map: MapCatalogue = made_up({}, {})
		var policy: DiscoveryPolicy = DiscoveryPolicy.of(map)
		var what: String = str(make.get_method())
		policy.configure(map, {}, true)
		var holder: Node3D = make.call(map)
		shows(holder, false, what + ", a secret way not found")
		policy.learn("2", "west")
		shows(holder, true, what + ", the way found while it stands")
		shows(make.call(map), true, what + ", built after the find")
		policy.configure(map, {}, true)
		shows(holder, false, what + ", a profile that has not found it")
		policy.configure(map, {}, false)
		shows(holder, true, what + ", Discovery off")
		var described: MapCatalogue = made_up({"covered": false}, {"covered": false})
		DiscoveryPolicy.of(described).configure(described, {}, true)
		shows(make.call(described), true, what + ", a secret way the rooms describe openly")
		await dark_after_a_visit_inside(make, made_up({}, {"covered": false, "exit": true}),
			what + ", a way covered from the street and open inside")
		await seen_by_visit(make, made_up({"secret": false, "covered": false, "exit": true}, {}), "1",
			what + ", a way secret only from inside")
	stairway("1", "up")
	stairway("2", "down")
	print("secret_lamp_smoke: %s" % ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
