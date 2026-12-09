# tier: map
extends "res://tests/test_support.gd"

# Street lamps of neighbouring rooms keep apart across their border (FIX.184; the user, 2026-10-14, at Fornost's
# Market Square: "Two lamps from two different rooms end up right next to each other"). Mapless: pairs of street
# rooms side by side and squares of four, every room with a street-lamp in its MUME objects, as every street room of
# the square has. Each room keeps its own lamp, and no two lamps of rooms side by side or corner to corner stand closer
# than the lamp kind's `spacing` (PropSlots.spaced_slot()). Without the spacing some of the same rooms' lamps stand
# 3.4 apart, facing each other across the border, which is what the check is for.
#
#   ./run.sh --headless --script tests/lamp_spacing_smoke.gd [-- --map=/path/to/adra.xml]
#
# With a map it also builds the square's street rooms (FORNOST, under the shipped layers) and holds them to the same.

const PropsLayerFixture = preload("res://tests/props_layer_fixture.gd")

const LAMP_LINE: String = "There is an old street-lamp on the border of the street."
const PAIRS: int = 24
## Fornost's Market Square: the Crown's sign, its north, east and west neighbours, each with its street-lamp line.
const FORNOST: Array[String] = ["119803", "3885", "3890", "3920"]
const SQUARES: int = 8

var failed: bool = false

func add_room(map: MapCatalogue, id: String, cell: Vector3i) -> void:
	map.index_room({"room_id": id, "server_id": str(7000 + int(id)), "name": "Market Street " + id,
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": ["CITY"], "contents": [LAMP_LINE]}, "exits": {}})

func link(map: MapCatalogue, a: String, direction: String, b: String) -> void:
	var back: Dictionary = {"east": "west", "west": "east", "north": "south", "south": "north"}
	map.rooms[a]["exits"][direction] = {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": [b]}
	map.rooms[b]["exits"][back[direction]] = {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": [a]}

## The world positions (x, z) of each room's lamps.
func lamps_of(map: MapCatalogue, overlay: MapOverlay, ids: Array[String]) -> Dictionary:
	var result: Dictionary = {}
	for id: String in ids:
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(map, overlay, id)
		if not view.has_node("Props"):
			MapProps.build(view, map, overlay)
		var spots: Array[Vector2] = []
		if view.has_node("Props"):
			for child: Node in view.get_node("Props").get_children():
				if str(child.get_meta("kind", "")) == "lamp":
					var at: Vector3 = (child as Node3D).position
					var centre: Vector2 = map.layout.centre_of(id) * Grid.SIZE
					spots.append(Vector2(centre.x + at.x, -centre.y + at.z))
		result[id] = spots
		view.free()
	return result

## Rooms and the pairs of them that stand beside each other or corner to corner.
func fixture(map: MapCatalogue) -> Array:
	var groups: Array = []
	var next: int = 1
	for index: int in range(PAIRS):
		var west: String = str(next)
		var east: String = str(next + 1)
		next += 2
		add_room(map, west, Vector3i(index * 4, 0, 0))
		add_room(map, east, Vector3i(index * 4 + 1, 0, 0))
		link(map, west, "east", east)
		groups.append([west, east])
	for index: int in range(SQUARES):
		var ids: Array[String] = []
		for corner: int in range(4):
			ids.append(str(next + corner))
		next += 4
		var x: int = index * 4
		add_room(map, ids[0], Vector3i(x, 10, 0))
		add_room(map, ids[1], Vector3i(x + 1, 10, 0))
		add_room(map, ids[2], Vector3i(x, 9, 0))
		add_room(map, ids[3], Vector3i(x + 1, 9, 0))
		link(map, ids[0], "east", ids[1])
		link(map, ids[2], "east", ids[3])
		link(map, ids[0], "south", ids[2])
		link(map, ids[1], "south", ids[3])
		groups.append(ids)
	return groups

## How many pairs of lamps of neighbouring rooms stand closer than `spacing`, and how many rooms have no lamp.
func measure(map: MapCatalogue, groups: Array, spacing: float, overlay: MapOverlay = null) -> Vector2i:
	if overlay == null:
		overlay = MapOverlay.new()
	var close: int = 0
	var bare: int = 0
	var closest: float = INF
	for group: Array in groups:
		var ids: Array[String] = []
		ids.assign(group)
		var lamps: Dictionary = lamps_of(map, overlay, ids)
		for id: String in ids:
			if (lamps[id] as Array).is_empty():
				bare += 1
		for a: int in range(ids.size()):
			for b: int in range(a + 1, ids.size()):
				for p: Vector2 in lamps[ids[a]]:
					for q: Vector2 in lamps[ids[b]]:
						closest = minf(closest, p.distance_to(q))
						if p.distance_to(q) < spacing - 0.01:
							close += 1
	print("lamp_spacing: %d pairs closer than %.1f, %d rooms without a lamp, closest %.2f" % [close, spacing, bare, closest])
	return Vector2i(close, bare)

func check_fornost(map_path: String, spacing: float) -> void:
	var catalogue := MapCatalogue.new()
	check(catalogue.load_map(map_path), "The map loads: " + catalogue.error)
	var overlay := MapOverlay.new()
	overlay.seeding = RoomSeeding.seeded_items
	check(OverlayMerge.load_files(overlay, MapOverlay.DEFAULTS, catalogue), "The shipped layers load: " + overlay.error)
	for id: String in FORNOST:
		check(catalogue.rooms.has(id), "The map has Market Square's room %s" % id)
		if not catalogue.rooms.has(id):
			return
	var at: Vector2i = measure(catalogue, [FORNOST], spacing, overlay)
	check(at.y == 0 and at.x == 0, "At Fornost's Market Square each street room keeps its lamp, none closer than %.1f to the next room's: %s"
		% [spacing, at])

func run() -> void:
	check(RoomProps.load_rules(), "The prop rules load: " + RoomProps.error)
	var lamp: Dictionary = PropNames.kinds().get("lamp", {})
	var spacing: float = float(lamp.get("spacing", 0.0))
	check(spacing >= 6.0, "The street lamp keeps a spacing from its neighbours' lamps: %.1f" % spacing)
	check(float((lamp.get("indoor", {}) as Dictionary).get("spacing", -1.0)) == 0.0,
		"A lantern hung at a wall under a roof keeps none (its walls part it from the next room's)")
	var map := MapCatalogue.new()
	var groups: Array = fixture(map)
	# The client draws the props layer, not the words (FEAT.126 stage 3): the fixture's rooms get what the bake would hold.
	var layer := MapOverlay.new()
	PropsLayerFixture.lay(layer, map)
	var spaced: Vector2i = measure(map, groups, spacing, layer)
	check(spaced.y == 0, "Every room keeps its own lamp: %d without" % spaced.y)
	check(spaced.x == 0, "No two lamps of neighbouring rooms stand closer than %.1f: %d pairs do" % [spacing, spaced.x])
	# The same rooms without the spacing: what the check is for (before FIX.184 the lamps stood so).
	lamp["spacing"] = 0.0
	var unspaced: Vector2i = measure(map, groups, spacing, layer)
	lamp["spacing"] = spacing
	check(unspaced.x > 0, "Without the spacing some lamps of neighbouring rooms stand closer: %d pairs" % unspaced.x)
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="):
			check_fornost(argument.trim_prefix("--map="), spacing)
	end_test(1 if failed else 0)
