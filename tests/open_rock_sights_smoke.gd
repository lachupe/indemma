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
	"W1": [[0, 0, -1], "WATER", {"up": "H", "east": "W2"}],
	"W2": [[1, 0, -1], "WATER", {"west": "W1", "east": "W3", "up": "B"}],
	"W3": [[2, 0, -1], "WATER", {"west": "W2", "east": "L"}],
	"L": [[3, 0, -1], "CAVERN", {"west": "W3"}],
}
const PARTY: Array[String] = ["t-B", "t-H", "t-K"]
const WATERS: Array[String] = ["t-W1", "t-W2", "t-W3"]
const HIDDEN_ABOVE: Array[String] = ["t-D", "t-G", "t-S"]

var failed: bool = false
var app: MapExplorer

func _initialize() -> void:
	call_deferred("run")

func add_room(map: MapCatalogue, id: String, cell: Vector3i, exits: Dictionary, terrain: String) -> void:
	var built: Dictionary = {}
	for direction: String in exits:
		built[direction] = {"flags": ["EXIT"], "outgoing": [str(exits[direction])], "door_name": "", "door_flags": [], "fields": {}}
	map.index_room({"room_id": id, "server_id": "", "name": "cave %s" % id, "attributes": {}, "map_position_enu": [cell.x, cell.y, cell.z],
		"fields": {"terrain": [terrain], "description": ["Rock closes in overhead in this deep cavern."]}, "exits": built})

func made_up_map() -> MapCatalogue:
	var map := MapCatalogue.new()
	add_room(map, "1", Vector3i(0, 0, 0), {"east": "t-H"}, "ROAD")
	var positions: Dictionary = {}
	var rooms: Array[String] = []
	for name: String in ROOMS:
		var row: Array = ROOMS[name]
		var at: Array = row[0]
		var ways: Dictionary = {}
		for direction: String in row[2]:
			var to: String = str(row[2][direction])
			ways[direction] = to if to == "1" else "t-" + to
		add_room(map, "t-" + name, Vector3i(10 + int(at[0]), int(at[1]), int(at[2])), ways, str(row[1]))
		positions["t-" + name] = {"local": {"space": "town", "at": at, "origin": "hand"}}
		rooms.append("t-" + name)
	LayoutSpaces.apply_spaces(map.layout, SpaceFixture.section({"town": {"rooms": rooms, "front": "1 east", "origin": "hand",
		"display": "instance", "name": "cave"}}), null, positions)
	return map

func shells(frame: String) -> TileStore:
	var store := TileStore.new()
	var owned: Array[String] = ["t-G", "t-S", "t-L"]
	owned.append_array(WATERS)
	for id: String in owned:
		store.owned[id] = true
	for id: String in PARTY:
		store.sights[id] = WATERS.duplicate()
	for id: String in WATERS:
		store.sights[id] = PARTY.duplicate()
	store.frames = {frame: {"rooms": owned, "storeys": {}, "sights": store.sights}}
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

func shell_cells(map: MapCatalogue, store: TileStore, policy: DiscoveryPolicy) -> void:
	var layout: MapLayout = map.layout
	var frame: String = str(layout.frame_of("t-W1"))
	var upper: int = layout.storey_of("t-B")
	var lower: int = layout.storey_of("t-W1")
	var rooms := TypedRead.arr(TypedRead.dict(store.frames, frame), "rooms")
	var from_deck := CaveShellCells.cells_of(rooms, map, policy, [upper], WATERS)
	for id: String in WATERS:
		check(from_deck.get(layout.cell_of(id), false), "From the deck the rock of the water %s is drawn" % id)
	check(not from_deck.has(layout.cell_of("t-L")), "From the deck the rock of the cave past the water is not drawn")
	check(from_deck.get(layout.cell_of("t-G"), false), "On the deck's own storey the dry grotto's rock is drawn as ever")
	var from_water := CaveShellCells.cells_of(rooms, map, policy, [lower], PARTY)
	for id: String in ["t-G", "t-S"] as Array[String]:
		check(not from_water.has(layout.cell_of(id)), "From the water the rock of the dry grotto %s overhead is not drawn" % id)
	check(from_water.get(layout.cell_of("t-L"), false), "On the water's own storey the cave past it is drawn as ever")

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
	var store: TileStore = shells(str(frame))
	map.set_meta(TileStore.SHELL_META, store)

	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.catalogue = map
	app.overlay = overlay
	check_eq(BakedFixture.layout(map, overlay), "", "the made-up map's layout is baked")
	map.set_meta(BakedEdges.HELD, BakedEdges.new())
	map.set_meta(&"way_records", WayRecords.new())
	app.window.configure(map, overlay, "t-H")
	var window: MapWindow = app.window
	for id: String in ["t-H", "t-W2"] as Array[String]:
		check(BakedRooms.look_sky(map, id) == BakedRooms.UNDERGROUND, "%s is underground" % id)
		check(window.levels_drawn(id) == [layout.storey_of(id)] as Array[int], "%s draws its own storey alone" % id)
	shell_cells(map, store, null)

	await go("t-B")
	check(all_of(WATERS, drawn()) and all_of(PARTY, drawn()), "On the bridge the water under it is drawn: %s" % [drawn()])
	check(none_of(["t-L"], drawn()), "and the unrelated cave of the water's storey is not")
	check(window.storeys_drawn() == [upper] as Array[int] and window.sight_storeys == [lower] as Array[int], "The water's storey is linked, not drawn whole")
	check(not deck_faded("t-B"), "On the bridge the deck is solid")
	var opened := InstanceSurround.key_of(map, window, frame, upper)
	var state := InstanceSurround.gather_begin(map, overlay, window, frame, upper, opened)
	InstanceSurround.gather_some(state, -1)
	var voids: Array = TypedRead.arr(InstanceSurround.gather_end(state), "holes").filter(func(hole: Dictionary) -> bool: return TypedRead.flag(hole, "void"))
	check(voids.size() == WATERS.size(), "The rock round the halls is open over each water and nowhere else: %d" % voids.size())

	await go("t-W2")
	check(all_of(PARTY, drawn()) and all_of(WATERS, drawn()) and "t-L" in drawn(), "In the water the bridge and both banks are drawn: %s" % [drawn()])
	check(none_of(HIDDEN_ABOVE, drawn()), "and neither the dry grotto nor the room behind the hall: %s" % [drawn()])
	check(deck_faded("t-B") and not deck_faded("t-H") and not deck_faded("t-K"), "Only the deck over the body is seen through")
	await go("t-W1")
	check(not deck_faded("t-B") and all_of(PARTY, drawn()), "Beside the bridge the deck is solid again")

	for id: String in ["t-D", "t-G", "t-L"] as Array[String]:
		await go(id)
		check(window.sight_rooms.is_empty() and window.sight_storeys.is_empty(), "%s sees no other storey" % id)
		check(drawn().all(func(shown: String) -> bool: return layout.storey_of(shown) == layout.storey_of(id)), "%s draws its own storey alone: %s" % [id, drawn()])

	print("Open rock sights smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
