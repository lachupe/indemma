# tier: fast
extends "res://tests/test_support.gd"

const SpaceFixture = preload("res://tests/space_fixture.gd")

const ROOMS: Dictionary = {
	"H": [[0, 0, 0], "CAVERN", {"west": "1", "east": "B", "north": "D", "down": "W1"}],
	"B": [[1, 0, 0], "CAVERN", {"west": "H", "east": "K", "down": "W2"}],
	"K": [[2, 0, 0], "CAVERN", {"west": "B"}],
	"D": [[0, 1, 0], "CAVERN", {"south": "H"}],
	"G": [[1, 1, 0], "CAVERN", {"east": "S"}],
	"S": [[2, 1, 0], "CAVERN", {"west": "G"}],
	"W1": [[0, 0, -1], "WATER", {"up": "H", "east": "W2", "north": "X"}],
	"W2": [[1, 0, -1], "WATER", {"west": "W1", "east": "W3", "up": "B"}],
	"W3": [[2, 0, -1], "WATER", {"west": "W2", "east": "L"}],
	"L": [[3, 0, -1], "CAVERN", {"west": "W3"}],
	"X": [[0, 1, -1], "CAVERN", {"south": "W1"}],
}
const OPENS_WITHIN: float = 60.0
const STAYS_SHUT_FOR: float = 0.25
const ROCK: String = "6a6058"
const HIDDEN_WAY: String = "t-W1:north"
const PARTY: Array[String] = ["t-B", "t-H", "t-K"]
const WATERS: Array[String] = ["t-W1", "t-W2", "t-W3"]
const OUTSIDE_WATER: String = "t-L"
const HIDDEN_ABOVE: Array[String] = ["t-D", "t-G", "t-S"]

var failed: bool = false
var app: MapExplorer
var hidden_edges: BakedEdges

func _initialize() -> void:
	run.call_deferred()

func add_room(map: MapCatalogue, id: String, cell: Vector3i, exits: Dictionary, terrain: String) -> void:
	var built: Dictionary[String, Dictionary] = {}
	for direction: String in exits:
		var hidden: bool = "%s:%s" % [id, direction] == HIDDEN_WAY
		built[direction] = {"flags": ["EXIT", "DOOR"] if hidden else ["EXIT"], "outgoing": [str(exits[direction])], "door_name": "crack" if hidden else "",
			"door_flags": ["HIDDEN"] if hidden else [], "fields": {}}
	map.index_room({"room_id": id, "server_id": "", "name": "cave %s" % id, "attributes": {}, "map_position_enu": [cell.x, cell.y, cell.z],
		"fields": {"terrain": [terrain], "description": ["Rock closes in overhead in this deep cavern."]}, "exits": built})

func made_up_map() -> MapCatalogue:
	var map := MapCatalogue.new()
	add_room(map, "1", Vector3i(0, 0, 0), {"east": "t-H"}, "ROAD")
	var positions: Dictionary[String, Dictionary] = {}
	var rooms: Array[String] = []
	for name: String in ROOMS:
		var row: Array = ROOMS[name]
		var at: Array = row[0]
		var ways: Dictionary[String, String] = {}
		for direction: String in row[2]:
			var to: String = str(row[2][direction])
			ways[direction] = to if to == "1" else "t-" + to
		add_room(map, "t-" + name, Vector3i(10 + int(at[0]), int(at[1]), int(at[2])), ways, str(row[1]))
		positions["t-" + name] = {"local": {"space": "town", "at": at, "origin": "hand"}}
		rooms.append("t-" + name)
	LayoutSpaces.apply_spaces(map.layout, SpaceFixture.section({"town": {"rooms": rooms, "front": "1 east", "origin": "hand",
		"display": "instance", "name": "cave"}}), null, positions)
	return map

func shells(frame: String, layout: MapLayout) -> TileStore:
	var store := TileStore.new()
	var owned: Array[String] = ["t-G", "t-S", "t-L", "t-X"]
	owned.append_array(WATERS)
	for id: String in owned:
		store.owned[id] = true
		store.rock_of[id] = ROCK
		store.frame_of[id] = frame
	var sights: Dictionary[String, Array] = {}
	for id: String in PARTY:
		sights[id] = WATERS
	for id: String in WATERS:
		sights[id] = PARTY
	var middle: Vector2 = layout.centre_of("t-W1") * Grid.SIZE
	var secrets: Dictionary[String, Dictionary] = {HIDDEN_WAY: {"storey": layout.storey_of("t-W1"), "other": "t-X", "block": [],
		"rect": [middle.x - 2.0, -middle.y - 10.0, middle.x + 2.0, -middle.y - 6.0]}}
	store.frames = {frame: {"rooms": owned, "storeys": {}, "fields": [], "rock": ROCK, "sights": sights, "secrets": secrets}}
	return store

func go(id: String) -> void:
	app.navigator.confirm_room(id, true)
	await await_frames_until(func() -> bool: return app.window.drawn_whole())
	for frame: int in range(4):
		await process_frame

func drawn() -> Array[String]:
	var found: Array[String] = []
	for id: String in app.window.views:
		var view: Node3D = app.window.views[id]
		if view.visible and view.is_inside_tree():
			found.append(id)
	return found

func all_of(wanted: Array[String], shown: Array[String]) -> bool:
	return wanted.all(func(id: String) -> bool: return id in shown)

func none_of(unwanted: Array[String], shown: Array[String]) -> bool:
	return not unwanted.any(func(id: String) -> bool: return id in shown)

func deck_faded(id: String) -> bool:
	var view: Node3D = app.window.views.get(id) as Node3D
	return view != null and bool(view.get_meta("deck_faded", false))

func mask_at(cells: CaveShellCells, cell: Vector3i) -> bool:
	var material := ShaderMaterial.new()
	material.shader = RockMass.SHELL_SHADER
	cells.apply(material)
	if not bool(material.get_shader_parameter("shell_cells_on")):
		return true
	var grid: Vector4 = material.get_shader_parameter("shell_cells_grid")
	var storeys: Vector2 = material.get_shader_parameter("shell_cells_storeys")
	var row: int = cell.z - roundi(storeys.x)
	if row < 0 or row >= roundi(storeys.y):
		return false
	var picture: Image = (material.get_shader_parameter("shell_cells") as Texture2D).get_image()
	var at := Vector2i(clampi(cell.x - roundi(grid.x), 0, roundi(grid.z) - 1), clampi(cell.y - roundi(grid.y), 0, roundi(grid.w) - 1))
	return picture.get_pixel(at.x, row * roundi(grid.w) + at.y).r > 0.5

func final_mask(map: MapCatalogue, store: TileStore) -> void:
	var layout: MapLayout = map.layout
	var frame: String = str(layout.frame_of("t-W1"))
	var upper: Array[int] = [layout.storey_of("t-B")]
	var lower: Array[int] = [layout.storey_of("t-W1")]
	var cells := CaveShellCells.new()
	cells.follow(store, frame, map, false, upper, WATERS)
	for id: String in WATERS:
		check(mask_at(cells, layout.cell_of(id)), "From the bridge the rock of the water %s is drawn" % id)
	check(mask_at(cells, layout.cell_of("t-W2") + Vector3i(0, 1, 0)), "and the rock round it, where no room stands")
	check(not mask_at(cells, layout.cell_of(OUTSIDE_WATER)), "but not that of the cave beside the last water")
	for id: String in ["t-G", "t-S"] as Array[String]:
		check(mask_at(cells, layout.cell_of(id)), "On the bridge's own storey the dry grotto %s stands as ever" % id)
	cells.follow(store, frame, map, false, lower, PARTY)
	for id: String in ["t-G", "t-S"] as Array[String]:
		check(not mask_at(cells, layout.cell_of(id)), "From the water the rock of the dry grotto %s overhead is not drawn" % id)
	check(mask_at(cells, layout.cell_of(OUTSIDE_WATER)), "On the water's own storey the cave past it stands as ever")
	cells.follow(store, frame, map, true, upper, WATERS)
	check(mask_at(cells, layout.cell_of(OUTSIDE_WATER)), "From the eyes the whole shell stands")

	var policy: DiscoveryPolicy = DiscoveryPolicy.of(map)
	var visited: Dictionary[String, bool] = policy.visited.duplicate()
	policy.enabled = true
	policy.visited.assign({"t-B": true, "t-W2": true})
	policy.map_revision += 1
	var known: Array[String] = WATERS.filter(func(id: String) -> bool: return map.drawn(id))
	check(known == (["t-W2"] as Array[String]), "With Discovery on only the water entered is known: %s" % [known])
	cells.follow(store, frame, map, false, upper, known)
	check(mask_at(cells, layout.cell_of("t-W2")), "Discovery: the known water's rock is drawn")
	for id: String in ["t-W1", "t-W3", OUTSIDE_WATER] as Array[String]:
		check(not mask_at(cells, layout.cell_of(id)), "Discovery: the unknown %s beside it is not" % id)
	for id: String in ["t-G", "t-S"] as Array[String]:
		check(not mask_at(cells, layout.cell_of(id)), "Discovery: nor the unknown grotto %s of the bridge's storey" % id)
	policy.visited.assign(visited)
	policy.enabled = false
	policy.map_revision += 1

func every_cell_of_a_room() -> void:
	var map := MapCatalogue.new()
	var places: Dictionary[String, Array] = {"long": [Vector3i(0, 0, 0), Vector2(1.0, 0.0), 3.0], "wide": [Vector3i(1, 4, 0), Vector2(1.5, 4.0), 2.0],
		"off": [Vector3i(1, 8, 0), Vector2(1.5, 8.0), 1.0], "by-wide": [Vector3i(3, 4, 0), Vector2(3.0, 4.0), 1.0], "by-off": [Vector3i(3, 8, 0), Vector2(3.0, 8.0), 1.0]}
	for id: String in places:
		add_room(map, id, places[id][0] as Vector3i, {}, "CAVERN")
		map.layout.rects.centres[id] = places[id][1] as Vector2
		map.layout.rects.sizes[id] = Vector2(float(places[id][2]), 1.0)
	var store := TileStore.new()
	store.frames = {"cave": {"rooms": places.keys()}}
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(map)
	policy.enabled = true
	policy.visited.assign({"long": true, "by-wide": true, "by-off": true})
	policy.map_revision += 1
	var cells := CaveShellCells.new()
	cells.follow(store, "cave", map, false, [0] as Array[int])
	for x: int in range(3):
		check(mask_at(cells, Vector3i(x, 0, 0)), "Discovery: cell %d of the found room of three cells is drawn" % x)
	for row: int in [4, 8] as Array[int]:
		for x: int in [1, 2] as Array[int]:
			check(not mask_at(cells, Vector3i(x, row, 0)), "Discovery: cell %d, %d of the unfound room is not drawn" % [x, row])
		check(mask_at(cells, Vector3i(3, row, 0)), "Discovery: the found room beside it is drawn (row %d)" % row)

func hidden_way_open(store: TileStore, frame: String, window: MapWindow, discovers: bool, found: bool, seconds: float = OPENS_WITHIN) -> bool:
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(window.catalogue)
	var secrets: Dictionary = policy.secrets
	app.process_mode = Node.PROCESS_MODE_DISABLED
	policy.secrets = {"t-W1": {"north": true}} if found else {}
	policy.enabled = discovers
	var edges: BakedEdges = BakedEdges.of(window.catalogue)
	window.catalogue.set_meta(BakedEdges.HELD, hidden_edges)
	var middle: Vector2 = window.catalogue.layout.centre_of("t-W1") * Grid.SIZE
	var shell := CaveShellDraw.new()
	root.add_child(shell)
	var rock := shell.material_for(CaveShellMeshes.WALLS, store.look_of(frame)) as ShaderMaterial
	var cut := func() -> bool:
		shell.follow(store, frame, window.storeys_drawn(), Vector3i.ZERO, Vector3(middle.x, 0.0, -middle.y), window)
		return int(rock.get_shader_parameter("secret_cut_count")) > 0
	var open: bool = await await_frames_until(cut, seconds)
	root.remove_child(shell)
	shell.free()
	window.catalogue.set_meta(BakedEdges.HELD, edges)
	policy.enabled = false
	policy.secrets = secrets
	app.process_mode = Node.PROCESS_MODE_INHERIT
	return open

func hidden_way_stays_shut(store: TileStore, frame: String, window: MapWindow) -> void:
	for discovers: bool in [false, true] as Array[bool]:
		for found: bool in [false, true] as Array[bool]:
			check(not await hidden_way_open(store, frame, window, discovers, found, STAYS_SHUT_FOR),
				"From %s the hidden way of the water's storey stays rock (Discovery %s, found %s)" % [window.current, discovers, found])

func light_at(id: String) -> Array[float]:
	await go(id)
	var lighting: MapLighting = app.lighting
	lighting.advance(60.0)
	lighting.advance(60.0)
	check(lighting.sky == BakedRooms.UNDERGROUND, "%s is lit as under rock" % id)
	return [lighting.sun.light_energy, lighting.darkness(), lighting.environment.ambient_light_energy, lighting.environment.fog_density,
		lighting.lantern.light_energy]

func light_is_the_same(store: TileStore, frame: String) -> void:
	var record: Dictionary = store.frames[frame]
	var sights: Dictionary = record["sights"]
	var bodies: Array[String] = ["t-H", "t-B", "t-W2"]
	var unlinked: Array[Array] = []
	record["sights"] = {}
	for id: String in bodies:
		unlinked.append(await light_at(id))
		check(app.window.sight_rooms.is_empty(), "%s: no other storey is drawn for the control" % id)
	record["sights"] = sights
	await go("t-G")
	for k: int in bodies.size():
		var linked: Array[float] = await light_at(bodies[k])
		check(not app.window.sight_rooms.is_empty(), "%s: the other storey is drawn" % bodies[k])
		for part: int in linked.size():
			check(absf(linked[part] - float(unlinked[k][part])) < 0.01, "%s: the light is as without the other storey: %s, %s" % [bodies[k], linked, unlinked[k]])

func run() -> void:
	var map: MapCatalogue = made_up_map()
	var layout: MapLayout = map.layout
	var overlay := MapOverlay.new()
	for name: String in ROOMS:
		overlay.set_room_entry("t-" + name, {"sky": "underground", "look_sky": "underground", "origin": "words", "evidence": "in this deep cavern"})
	var frame: StringName = layout.frame_of("t-H")
	var upper: int = layout.storey_of("t-H")
	var lower: int = layout.storey_of("t-W1")
	check(frame != MapLayout.WORLD and lower == upper - 1, "The cave is an instance, its water a storey under its halls")
	var store: TileStore = shells(str(frame), layout)
	map.set_meta(TileStore.SHELL_META, store)

	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.catalogue = map
	app.overlay = overlay
	check_eq(BakedFixture.layout(map, overlay), "", "the made-up map's layout is baked")
	hidden_edges = BakedFixture.edge_rows(map, {"exit_doors": {HIDDEN_WAY: {"secret": true, "seamless": false, "delayed": false, "label": ""}}})
	map.set_meta(BakedEdges.HELD, BakedEdges.new())
	map.set_meta(&"way_records", WayRecords.new())
	app.window.configure(map, overlay, "t-H")
	var window: MapWindow = app.window
	for id: String in ["t-H", "t-W2"] as Array[String]:
		check(BakedRooms.look_sky(map, id) == BakedRooms.UNDERGROUND, "%s is underground" % id)
		check(window.levels_drawn(id) == ([layout.storey_of(id)] as Array[int]), "%s draws its own storey alone" % id)
	final_mask(map, store)
	every_cell_of_a_room()

	await go("t-D")
	check(window.sight_rooms.is_empty() and none_of(WATERS, drawn()), "On the way to the bank the water is not drawn yet: %s" % [drawn()])
	for bank: String in ["t-H", "t-K"] as Array[String]:
		await go(bank)
		check(all_of(WATERS, drawn()) and none_of([OUTSIDE_WATER], drawn()), "From the bank %s the water is drawn, and no more: %s" % [bank, drawn()])
		check(not deck_faded("t-B"), "%s: the bridge beside the body is solid" % bank)
		await hidden_way_stays_shut(store, str(frame), window)

	await go("t-B")
	check(all_of(WATERS, drawn()) and all_of(PARTY, drawn()), "On the bridge the water under it is drawn: %s" % [drawn()])
	check(none_of([OUTSIDE_WATER], drawn()), "and the unrelated cave of the water's storey is not")
	check(window.storeys_drawn() == ([upper] as Array[int]) and window.sight_storeys == ([lower] as Array[int]), "The water's storey is linked, not drawn whole")
	check(not deck_faded("t-B"), "On the bridge the deck is solid")
	await hidden_way_stays_shut(store, str(frame), window)
	var opened := InstanceSurround.key_of(map, window, frame, upper)
	var state := InstanceSurround.gather_begin(map, overlay, window, frame, upper, opened)
	InstanceSurround.gather_some(state, -1)
	var voids: Array = TypedRead.arr(InstanceSurround.gather_end(state), "holes").filter(func(hole: Dictionary) -> bool: return TypedRead.flag(hole, "void"))
	check(voids.size() == WATERS.size(), "The rock round the halls is open over each water and nowhere else: %d" % voids.size())

	await go("t-W2")
	check(all_of(PARTY, drawn()) and all_of(WATERS, drawn()) and "t-L" in drawn(), "In the water the bridge and both banks are drawn: %s" % [drawn()])
	check(none_of(HIDDEN_ABOVE, drawn()), "and neither the dry grotto nor the room behind the hall: %s" % [drawn()])
	check(await hidden_way_open(store, str(frame), window, false, false), "In the water its own storey's hidden way is open with Discovery off")
	check(await hidden_way_open(store, str(frame), window, true, true), "and with Discovery on once it is found")
	check(not await hidden_way_open(store, str(frame), window, true, false, STAYS_SHUT_FOR), "and stays rock while it is not found")
	check(deck_faded("t-B") and not deck_faded("t-H") and not deck_faded("t-K"), "Only the deck over the body is seen through")
	await go("t-W1")
	check(not deck_faded("t-B") and all_of(PARTY, drawn()), "Beside the bridge the deck is solid again")

	for id: String in ["t-D", "t-G", "t-L"] as Array[String]:
		await go(id)
		check(window.sight_rooms.is_empty() and window.sight_storeys.is_empty(), "%s sees no other storey" % id)
		check(drawn().all(func(shown: String) -> bool: return layout.storey_of(shown) == layout.storey_of(id)), "%s draws its own storey alone: %s" % [id, drawn()])

	await light_is_the_same(store, str(frame))
	print("Open rock sights smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
