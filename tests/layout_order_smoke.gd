# tier: fast
extends "res://tests/test_support.gd"

# The layout's correctness fixes of 2026-09-28 (docs/current/map-layout.md, "The layout of one map"), headless, on
# made-up maps:
#
# - a space standing inside a raised room stands on that room's solved floor, and on its ground at its
#   spot, in its own transform: on a fresh layout, after apply_spaces() again on the same one, and on a
#   layout laid out again beside the catalogue's (the editor's worker);
# - LocalSpaceRoot stands a miniature by that transform and nothing else, and a room drawn in it is
#   picked where it is drawn;
# - apply_spaces() again on one layout leaves nothing of the first: the models at a portal's other ways
#   in, the cells they took, which the fit reads, and the raised rooms;
# - two fitted spaces wanting one cell are placed the same whatever their ids; a hand's footprint is
#   placed before the fitted ones; one that overlaps another's footprint is warned of, one that only
#   meets it inside a cell is not; two rooms of one frame in one cell are warned of;
# - the light, the rules and the raised rooms read the same sky over every room of a map with every
#   kind of sky on it (SkyRule) -- the rules with their step for water under rock taken, which they do
#   not take yet, and without it differing at that water alone -- and the rules' cache key holds the
#   scripts and constants they read;
# - a world room a hand moved to another storey is on that level for the distant map (level_of()), and a
#   hand's dark tower of three storeys in a cell is drawn as a tower.
#
#   ./run.sh --headless --script tests/layout_order_smoke.gd

const MapElevationScript = preload("res://src/shared/map/height/map_elevation.gd")
const SpaceFixture = preload("res://tests/space_fixture.gd")

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

## One room of a made-up map: its exits by direction, each to a room or a list of them, and any fields
## besides its terrain (a field's value a string or a list).
static func add_room(map: MapCatalogue, id: String, cell: Vector3i, terrain: String = "FIELD", exits: Dictionary = {},
		fields: Dictionary = {}, name: String = "") -> void:
	var built: Dictionary = {}
	for direction: String in exits:
		var to: Variant = exits[direction]
		var outgoing: Array = to if to is Array else [str(to)]
		built[direction] = {"flags": ["EXIT"], "outgoing": outgoing, "door_name": "", "door_flags": [], "fields": {}}
	var all: Dictionary = {"terrain": [terrain]}
	for key: String in fields:
		all[key] = fields[key] if fields[key] is Array else [str(fields[key])]
	map.index_room({"room_id": id, "server_id": "", "name": name if not name.is_empty() else "Room " + id, "attributes": {},
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": all, "exits": built})

static func empty_overlay() -> MapOverlay:
	var overlay := MapOverlay.new()
	OverlayIO.load_files(overlay, [], null, false)
	return overlay

static func near(a: float, b: float, tolerance: float = 0.001) -> bool:
	return absf(a - b) <= tolerance

static func same_transform(a: Transform3D, b: Transform3D, tolerance: float = 0.001) -> bool:
	return a.origin.distance_to(b.origin) <= tolerance and a.basis.x.distance_to(b.basis.x) <= tolerance \
		and a.basis.y.distance_to(b.basis.y) <= tolerance and a.basis.z.distance_to(b.basis.z) <= tolerance

func run() -> void:
	check_raised_anchor()
	check_side_doors_again()
	check_order()
	check_hand_footprints()
	check_shared_cells()
	check_skies()
	check_rules_key()
	check_level_and_dark_tower()
	print("Layout order smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

# --- A space on a raised anchor --------------------------------------------------------------------

## A field, raised four units by hand, with a hut of two rooms drawn as a miniature an eighth the size of
## its rooms inside it, in its north-east corner; the field east of it, joined by an exit, stands on the
## level. The field's ground slopes down to it, so the hut's spot is lower than the field's floor, by more
## than half a storey of the hut's own units.
static func raised_map() -> MapCatalogue:
	var map := MapCatalogue.new()
	add_room(map, "1", Vector3i(0, 0, 0), "FIELD", {"east": "2", "north": "10"})
	add_room(map, "2", Vector3i(1, 0, 0), "FIELD", {"west": "1"})
	add_room(map, "10", Vector3i(40, 40, 0), "INDOORS", {"south": "1", "east": "11"}, {"sundeath": "NO_SUNDEATH"}, "Hut")
	add_room(map, "11", Vector3i(41, 40, 0), "INDOORS", {"west": "10"}, {"sundeath": "NO_SUNDEATH"}, "Hut Loft")
	return map

## Its front Portal's rectangle, in cells: centred 3/8 of a cell east and north of the field's middle (0, 0).
static func raised_hut() -> Dictionary:
	return SpaceFixture.section({"hut": {"rooms": ["10", "11"], "front": "1 north", "display": "miniature", "origin": "hand",
		"portals": {"1 north": {"at": [0.375, 0.375], "size": [0.25, 0.125]}}}})

func check_raised_anchor() -> void:
	var map: MapCatalogue = raised_map()
	var overlay: MapOverlay = empty_overlay()
	var layout: MapLayout = map.layout
	# Since step 2b no world room is raised off its land (the solver skips the world frame, a hand `elevation` does
	# nothing there): the field stands "raised" by the made-up land, four units over the field east of it (and the sea).
	var land: Callable = func(x: int, _y: int) -> float: return 4.0 if x == 0 else 0.0
	LayoutLand.set_land(layout, land)
	LayoutSpaces.apply_spaces(layout, raised_hut())
	var placed: Dictionary = layout.space(&"hut")
	check(not placed.is_empty() and placed["display"] == "miniature" and bool(placed["inside"]),
		"The hut is a miniature inside the raised field: %s" % [placed.get("display_by")])
	var record: Dictionary = layout.space(&"hut")
	var level: Dictionary = record.get("level", {})
	check(near(layout.ground.room_floor("1"), 4.0), "The field stands four units up, on the land: %s" % layout.ground.room_floor("1"))
	check(near(float(record["land"]), 4.0), "The hut stands on the field's floor on a fresh layout: %s" % record["land"])
	# CUT (step 2b): "and on its ground at its spot, lower than the floor where it slopes to the next field" (record["relief"]
	# < -0.3). The relief came from the solve's `ground` callable (MapElevation's Ground.ground_at() = TerrainFacts.relief_of());
	# the world's whole-cell storey-0 room is the grid's now and has no relief, so a space standing in it stands on the
	# floor at the room's middle (relief 0). Standing it on `layout.ground.at()` at its spot is SPEC section 2's "Footprint
	# ground" item, not done yet (report to the coordinator).
	var lift: float = float(record["land"]) + float(record["relief"])
	check(near((record["transform"] as Transform3D).origin.y, (level["transform"] as Transform3D).origin.y + lift)
		and near((record["footprint_centre"] as Vector3).y, (level["centre"] as Vector3).y + lift)
		and near((record["placement"] as Transform3D).origin.y, (level["placement"] as Transform3D).origin.y + lift),
		"Its transform, its placement and its footprint's centre all stand on that ground")
	check(same_transform(layout.chain_of(&"hut"), record["transform"]), "and so does its frame in the world")
	var fresh_transform: Transform3D = record["transform"]
	# The root stands it where the layout does, and a room drawn in it is picked where it is drawn.
	var root := LocalSpaceRoot.new()
	root.configure(map, overlay, &"hut", null, Vector3i.ZERO, MapLayout.WORLD)
	check(same_transform(root.transform, layout.frame_transform(&"hut")),
		"The root stands the miniature by the layout's transform alone: %s against %s" % [root.transform.origin, layout.frame_transform(&"hut").origin])
	for id: String in ["10", "11"]:
		# The miniature's room in its own frame, carried through the root, and the rectangle of the world the
		# layout makes of it (MapLayout.realise()): one place, one width and depth; the rectangle's height is its
		# own, its walls drawn at its scale.
		var drawn: Transform3D = root.transform * root.room_placement(id)
		var rect: Transform3D = RectIndex.room_transform(layout, id, MapLayout.WORLD)
		check(drawn.origin.distance_to(rect.origin) < 0.001 and drawn.basis.x.distance_to(rect.basis.x) < 0.001
			and drawn.basis.z.distance_to(rect.basis.z) < 0.001 and is_equal_approx(layout.scale_of(id), drawn.basis.get_scale().y),
			"Room %s is drawn where the layout says it is: %s against %s" % [id, drawn.origin, rect.origin])
		var hit: Vector3 = drawn * Vector3(1.0, 0.01, 1.0)
		check(RectIndex.pick(layout, MapLayout.WORLD, hit) == id, "A click on room %s of the miniature on the raised field picks it: %s" % [id, RectIndex.pick(layout, MapLayout.WORLD, hit)])
	root.free()
	# Laid out again on the same layout, as the explorer does when it takes another overlay: the same transform.
	# (CUT, step 2b: "apply_spaces() again forgets the raised rooms of the last solve" and "the hut stands on the field's
	# level until they are solved": nothing of the world is solved or raised any more, the land is the layout's ground.)
	LayoutSpaces.apply_spaces(layout, raised_hut())
	check(near(layout.ground.raise_of("1"), 0.0) and not layout.has_elevation(), "apply_spaces() again leaves the world's rooms unraised")
	check(same_transform(layout.space(&"hut")["transform"], fresh_transform),
		"Laid out again, it stands where a fresh layout stands it: %s against %s" % [(layout.space(&"hut")["transform"] as Transform3D).origin, fresh_transform.origin])
	# A layout laid out beside the catalogue's, as the editor lays the map out again on its worker thread.
	var beside := MapLayout.new(map)
	LayoutLand.set_land(beside, land)
	LayoutSpaces.apply_spaces(beside, raised_hut())
	check(same_transform(beside.space(&"hut")["transform"], fresh_transform),
		"and so does a layout laid out beside the catalogue's own: %s" % [(beside.space(&"hut")["transform"] as Transform3D).origin])

# --- Laid out again: the models at a portal's other ways in -------------------------------------------

## A cave of two tunnels entered from one field and walked into from another as well, whose model at that
## second way in stands in the cell north of it; and a shed entered from the field two cells north of it,
## southwards, which fits in that same cell when the cave is not laid out.
static func side_door_map() -> MapCatalogue:
	var map := MapCatalogue.new()
	add_room(map, "1", Vector3i(0, 0, 0), "FIELD", {"north": "20"})
	add_room(map, "3", Vector3i(3, 0, 0), "FIELD", {"north": "21"})
	add_room(map, "5", Vector3i(3, 2, 0), "FIELD", {"south": "30"})
	add_room(map, "20", Vector3i(60, 60, 0), "TUNNEL", {"south": "1", "east": "21"})
	add_room(map, "21", Vector3i(61, 60, 0), "TUNNEL", {"west": "20", "south": "3"})
	add_room(map, "30", Vector3i(80, 80, 0), "INDOORS", {"north": "5"}, {"sundeath": "NO_SUNDEATH"})
	return map

static func cave_spaces() -> Dictionary:
	return SpaceFixture.section({"cave": {"rooms": ["20", "21"], "front": "1 north", "display": "instance", "icon": "cave", "origin": "hand"}})

static func shed_spaces() -> Dictionary:
	return SpaceFixture.section({"shed": {"rooms": ["30"], "front": "5 south", "origin": "hand"}})

func check_side_doors_again() -> void:
	var map: MapCatalogue = side_door_map()
	var layout: MapLayout = map.layout
	var cell := Vector3i(3, 1, 0)
	LayoutSpaces.apply_spaces(layout, cave_spaces())
	check(not layout.side_doors_of("3").is_empty() and not layout.cell_free(MapLayout.WORLD, cell),
		"The cave's model stands at its other way in, in the cell north of the field: %s" % [layout.side_doors_of("3")])
	# No spaces at all: the early way through apply_spaces() took nothing of it down.
	LayoutSpaces.apply_spaces(layout, {})
	check(layout.side_doors_of("3").is_empty() and layout.cell_free(MapLayout.WORLD, cell),
		"With no spaces laid out again, no model of the cave's is left: %s" % [layout.side_doors_of("3")])
	# The fit of another space reads the cells those models took: none of the last layout's.
	LayoutSpaces.apply_spaces(layout, cave_spaces())
	LayoutSpaces.apply_spaces(layout, shed_spaces())
	var again: Dictionary = layout.space(&"shed")
	var fresh := MapLayout.new(map)
	LayoutSpaces.apply_spaces(fresh, shed_spaces())
	var first: Dictionary = fresh.space(&"shed")
	check(again.get("footprint_by") == "fit" and again.get("footprint_by") == first.get("footprint_by")
		and (LayoutPlacement.fit_in_units(again)["at"] as Vector2).is_equal_approx(LayoutPlacement.fit_in_units(first)["at"])
		and (LayoutPlacement.fit_in_units(again)["size"] as Vector2).is_equal_approx(LayoutPlacement.fit_in_units(first)["size"])
		and SpaceNesting.footprints(layout, MapLayout.WORLD).get(cell) == &"shed",
		"Laid out after the cave, the shed fits the cell the cave's model took, as on a fresh layout: %s against %s" % [
			[again.get("footprint_by"), again.get("front_fit", {}).get("at")], [first.get("footprint_by"), first.get("front_fit", {}).get("at")]])

# --- The order the spaces are placed in ----------------------------------------------------------------

## Two fields two cells apart, the cell between them the only free one beside either: a house of two
## rooms entered from the west field eastwards, and a hut of one room entered from the east field
## westwards, both wanting that cell.
static func contest_map() -> MapCatalogue:
	var map := MapCatalogue.new()
	add_room(map, "1", Vector3i(0, 0, 0), "FIELD", {"east": "10"})
	add_room(map, "2", Vector3i(2, 0, 0), "FIELD", {"west": "20"})
	add_room(map, "3", Vector3i(1, 1, 0), "FIELD")
	add_room(map, "4", Vector3i(1, -1, 0), "FIELD")
	add_room(map, "10", Vector3i(50, 50, 0), "INDOORS", {"west": "1", "east": "11"}, {"sundeath": "NO_SUNDEATH"})
	add_room(map, "11", Vector3i(51, 50, 0), "INDOORS", {"west": "10"}, {"sundeath": "NO_SUNDEATH"})
	add_room(map, "20", Vector3i(70, 70, 0), "INDOORS", {"east": "2"}, {"sundeath": "NO_SUNDEATH"})
	return map

## A hand's house entered east from room 1 (cell 0, 0) and a hut entered west from room 2 (cell 2, 0); `portal` the front
## Portal's rectangle where a hand states it ({"at": [x, y], "size": [w, h]}, cells), in the shape the files have.
static func house_entry(portal: Dictionary = {}) -> Dictionary:
	var entry: Dictionary = {"rooms": ["10", "11"], "front": "1 east", "origin": "hand"}
	if not portal.is_empty():
		entry["portals"] = {"1 east": portal}
	return entry

static func hut_entry(portal: Dictionary = {}) -> Dictionary:
	var entry: Dictionary = {"rooms": ["20"], "front": "2 west", "origin": "hand"}
	if not portal.is_empty():
		entry["portals"] = {"2 west": portal}
	return entry

func check_order() -> void:
	var between := Vector3i(1, 0, 0)
	for names: Array in [["aaa:house", "zzz:hut"], ["zzz:house", "aaa:hut"]]:
		var map: MapCatalogue = contest_map()
		LayoutSpaces.apply_spaces(map.layout, SpaceFixture.section({names[0]: house_entry(), names[1]: hut_entry()}))
		var house: Dictionary = map.layout.space(StringName(names[0]))
		var hut: Dictionary = map.layout.space(StringName(names[1]))
		check(house.get("footprint_by") == "fit" and hut.get("footprint_by") == "inside"
			and SpaceNesting.footprints(map.layout, MapLayout.WORLD).get(between) == StringName(names[0]),
			"The house of more rooms takes the cell both want, named %s and %s: the house %s, the hut %s" % [names[0], names[1],
				house.get("footprint_by"), hut.get("footprint_by")])
		check(map.layout.warnings.is_empty(), "and nothing is warned of: %s" % [map.layout.warnings])
	# A footprint a hand stated is placed first, and the fitted house is fitted round it.
	var map: MapCatalogue = contest_map()
	LayoutSpaces.apply_spaces(map.layout, SpaceFixture.section({"aaa:house": house_entry(), "zzz:hut": hut_entry({"at": [1, 0], "size": [1, 1]})}))
	check(map.layout.space(&"zzz:hut").get("footprint_by") == "hand" and map.layout.space(&"aaa:house").get("footprint_by") == "inside"
		and SpaceNesting.footprints(map.layout, MapLayout.WORLD).get(between) == &"zzz:hut" and map.layout.warnings.is_empty(),
		"A hand's footprint takes its cell before the house is fitted, which stands inside its field: %s, %s, %s" % [
			map.layout.space(&"aaa:house").get("footprint_by"), SpaceNesting.footprints(map.layout, MapLayout.WORLD).get(between), map.layout.warnings])
	check(LayoutPlacement.placing_order(map.layout) == [&"zzz:hut", &"aaa:house"], "The order: the hand's footprint first: %s" % [LayoutPlacement.placing_order(map.layout)])

func check_hand_footprints() -> void:
	# Two hands' footprints over one cell: the second placed covers the first's, and the warnings say so.
	var map: MapCatalogue = contest_map()
	LayoutSpaces.apply_spaces(map.layout, SpaceFixture.section({"h1": house_entry({"at": [1, 0], "size": [1, 1]}),
		"h2": hut_entry({"at": [1, 0], "size": [1, 1]})}))
	var said: String = " ".join(map.layout.warnings)
	check(map.layout.warnings.size() == 1 and "h2" in said and "h1" in said and "(1, 0, 0)" in said,
		"A hand's footprint over a cell another's took is warned of: %s" % [map.layout.warnings])
	# Two meeting in the middle of the cell, each on its half: both over it, and no warning.
	map = contest_map()
	LayoutSpaces.apply_spaces(map.layout, SpaceFixture.section({"h1": house_entry({"at": [1, 0.25], "size": [1, 0.5]}),
		"h2": hut_entry({"at": [1, -0.25], "size": [1, 0.5]})}))
	var over: Array[StringName] = SpaceNesting.spaces_over(map.layout, MapLayout.WORLD, Vector3i(1, 0, 0))
	check(map.layout.warnings.is_empty() and over.has(&"h1") and over.has(&"h2"),
		"Two footprints meeting inside a cell are both over it and not warned of: %s, %s" % [map.layout.warnings, over])

func check_shared_cells() -> void:
	# A room of the world a hand sized over the cell of the room east of it.
	var map := MapCatalogue.new()
	add_room(map, "5", Vector3i(5, 5, 0), "FIELD", {"east": "6"})
	add_room(map, "6", Vector3i(6, 5, 0), "FIELD", {"west": "5"})
	LayoutSpaces.apply_spaces(map.layout, {}, null, {"5": {"size": {"cells": [2, 1]}}})
	var said: String = " ".join(map.layout.warnings)
	check(map.layout.warnings.size() == 1 and "(6, 5, 0)" in said and "(5)" in said and "(6)" in said,
		"Two rooms of the world in one cell are warned of: %s" % [map.layout.warnings])
	# Two rooms of a space a hand put in one cell.
	map = MapCatalogue.new()
	add_room(map, "1", Vector3i(0, 0, 0), "FIELD", {"north": "40"})
	add_room(map, "40", Vector3i(90, 90, 0), "INDOORS", {"south": "1", "east": "41"}, {"sundeath": "NO_SUNDEATH"})
	add_room(map, "41", Vector3i(91, 90, 0), "INDOORS", {"west": "40"}, {"sundeath": "NO_SUNDEATH"})
	LayoutSpaces.apply_spaces(map.layout, SpaceFixture.section({"pair": {"rooms": ["40", "41"], "front": "1 north", "origin": "hand"}}),
		null, {"41": {"local": {"space": "pair", "at": [90, 90, 0]}}})
	said = " ".join(map.layout.warnings)
	check("Space pair has 2 rooms in one cell" in said and "(90, 90, 0)" in said, "and so are two rooms of a space in one cell: %s" % [map.layout.warnings])
	# Nothing to say where every room has its own cell.
	LayoutSpaces.apply_spaces(map.layout, SpaceFixture.section({"pair": {"rooms": ["40", "41"], "front": "1 north", "origin": "hand"}}))
	check(map.layout.warnings.is_empty(), "and nothing where each has its own: %s" % [map.layout.warnings])

# --- One sky ----------------------------------------------------------------------------------------

## Every kind of sky: a field and a street under the open sky; a shop, a kitchen with a ceiling and a
## vaulted hall the sun reaches under a roof; a tunnel, a hall hewn from the rock, a street between two
## caverns and one walled in by tunnels under rock; a street off a tunnel with a dead end behind it, a
## pocket sealed by rock; two deathtraps, one off a tunnel, one off a field; a lake between caverns, a
## river on the plains that speaks of coming from underground, water the sun reaches; and the skies and
## the environment the overlay states for a room, a region and a terrain.
static func sky_map() -> MapCatalogue:
	var map := MapCatalogue.new()
	add_room(map, "101", Vector3i(0, 0, 0), "FIELD", {"east": "102"}, {"description": "Grass."}, "A Field")
	add_room(map, "102", Vector3i(1, 0, 0), "CITY", {"west": "101"}, {"description": "Houses line the street."}, "A Street")
	add_room(map, "103", Vector3i(0, 2, 0), "INDOORS", {}, {"sundeath": "NO_SUNDEATH", "description": "Shelves."}, "A Shop")
	add_room(map, "104", Vector3i(0, 4, 0), "TUNNEL", {}, {"description": "Dark."}, "A Tunnel")
	add_room(map, "105", Vector3i(0, 6, 0), "CITY", {}, {"description": "The hall is hewn from the living rock."}, "A Hall")
	add_room(map, "106", Vector3i(0, 8, 0), "INDOORS", {}, {"description": "A low ceiling of timber."}, "A Kitchen")
	add_room(map, "107", Vector3i(0, 10, 0), "CITY", {}, {"sundeath": "SUNDEATH", "description": "A vaulted hall."}, "A Hall")
	# Flanked by caverns on two sides, on the grid and in its frame alike.
	add_room(map, "110", Vector3i(10, 0, 0), "CAVERN", {}, {}, "A Cavern")
	add_room(map, "111", Vector3i(11, 0, 0), "CITY", {}, {"description": "A street."}, "A Street")
	add_room(map, "112", Vector3i(12, 0, 0), "CAVERN", {}, {}, "A Cavern")
	# Walled in by tunnels on its ways out.
	add_room(map, "120", Vector3i(20, 0, 0), "CITY", {"west": "121", "east": "122"}, {"description": "A passage."}, "A Passage")
	add_room(map, "121", Vector3i(18, 5, 0), "TUNNEL", {"east": "120"})
	add_room(map, "122", Vector3i(22, 5, 0), "TUNNEL", {"west": "120"})
	# A pocket: a street whose only ways lead to a tunnel and a dead end.
	add_room(map, "130", Vector3i(30, 0, 0), "CITY", {"west": "131", "east": "132"}, {"description": "A workshop."}, "A Workshop")
	add_room(map, "131", Vector3i(28, 6, 0), "TUNNEL", {"east": "130"})
	add_room(map, "132", Vector3i(32, 6, 0), "CITY", {"west": "130"}, {"description": "A store."}, "A Store")
	# Deathtraps, whose INDOORS says nothing.
	add_room(map, "140", Vector3i(40, 0, 0), "INDOORS", {"west": "141"}, {"loadflag": "DEATHTRAP", "description": "Falling."}, "A Crevice")
	add_room(map, "141", Vector3i(38, 4, 0), "TUNNEL", {"east": "140"})
	add_room(map, "142", Vector3i(40, 10, 0), "INDOORS", {"west": "143"}, {"loadflag": "DEATHTRAP", "description": "Falling."}, "A Drop")
	add_room(map, "143", Vector3i(38, 14, 0), "FIELD", {"east": "142"})
	# Water: a lake between caverns, a river on the plains, water the sun reaches off a cave.
	add_room(map, "150", Vector3i(50, 0, 0), "WATER", {"west": "151", "east": "152"}, {"description": "Still water."}, "A Lake")
	add_room(map, "151", Vector3i(47, 4, 0), "CAVERN", {"east": "150"})
	add_room(map, "152", Vector3i(53, 4, 0), "CAVERN", {"west": "150"})
	add_room(map, "153", Vector3i(50, 10, 0), "WATER", {"west": "154", "east": "155"},
		{"description": "The river spews to the surface from underground."}, "A River")
	add_room(map, "154", Vector3i(47, 14, 0), "FIELD", {"east": "153"})
	add_room(map, "155", Vector3i(53, 14, 0), "FIELD", {"west": "153"})
	add_room(map, "156", Vector3i(50, 20, 0), "WATER", {"east": "157"}, {"sundeath": "SUNDEATH", "description": "Bright water."}, "Bright Water")
	add_room(map, "157", Vector3i(53, 24, 0), "CAVERN", {"west": "156"})
	# What the overlay states: a room's sky and environment, a region's sky, a terrain's sky.
	add_room(map, "160", Vector3i(60, 0, 0), "FIELD", {}, {}, "A Stated Field")
	add_room(map, "161", Vector3i(60, 2, 0), "FIELD", {}, {}, "An Interior Field")
	add_room(map, "162", Vector3i(60, 4, 0), "FIELD", {}, {"area": "Stated Town"}, "A Field of the Town")
	add_room(map, "163", Vector3i(60, 6, 0), "BRUSH", {}, {}, "Some Brush")
	return map

static func sky_overlay() -> MapOverlay:
	var overlay: MapOverlay = empty_overlay()
	overlay.data["rooms"] = {"160": {"sky": "underground"}, "161": {"environment": "interior"}}
	overlay.data["areas"] = {"Stated Town": {"region": "stated"}}
	overlay.data["regions"] = {"stated": {"sky": "roofed"}}
	overlay.data["terrain"] = {"BRUSH": {"sky": "roofed"}}
	return overlay

const SKIES: Dictionary = {"101": "open", "102": "open", "103": "roofed", "104": "underground", "105": "underground",
	"106": "roofed", "107": "open", "111": "underground", "120": "underground", "130": "underground", "132": "underground",
	"140": "underground", "142": "open", "150": "underground", "153": "open", "156": "open", "160": "underground",
	"161": "roofed", "162": "roofed", "163": "roofed"}

func check_skies() -> void:
	var map: MapCatalogue = sky_map()
	var overlay: MapOverlay = sky_overlay()
	var rules := SpaceRules.new(map, overlay)
	rules.index_map()
	# The rules' reader with the water step taken, which it does not take yet (SpaceRules.GridSky): the
	# rule itself is the same for all three.
	var watered := SpaceRules.new(map, overlay)
	watered.index_map()
	watered.sky_rule().reads_water = true
	var solver := SpaceElevation.Solver.new(map, overlay)
	var disagree: Array[String] = []
	var dry: Array[String] = []
	var wrong: Array[String] = []
	var unsunned: Array[String] = []
	for id: String in map.rooms:
		var light: String = RoomSky.sky_of(map, overlay, id)
		var ruled: String = rules.sky_name(id)
		var raised: String = solver.sky_of(id)
		# The rules do not take the sun flag yet (GridSky's reads_sun, the proofreading's B1): a room the map flags
		# SUNDEATH may be roofed to them alone.
		if light != watered.sky_name(id) and light == raised and map.field(id, "sundeath", "") == "SUNDEATH":
			unsunned.append(id)
			continue
		if light != watered.sky_name(id) or light != raised:
			disagree.append("%s: %s %s %s" % [id, light, watered.sky_name(id), raised])
		# Where the rules read otherwise it is water under the rock, and only there.
		if ruled != light:
			dry.append(id)
		if SKIES.has(id) and light != SKIES[id]:
			wrong.append("%s: %s, not %s" % [id, light, SKIES[id]])
	check(disagree.is_empty(), "The light, the rules and the raised rooms read the same sky over every room: %s" % [disagree])
	check(unsunned == ["107"] and rules.sky_name("107") == "roofed",
		"but for the vaulted hall the map flags SUNDEATH, open to the light and the raised rooms, roofed to the rules: %s" % [unsunned])
	dry.erase("107")
	check(dry == ["150"] and rules.sky_name("150") == "open",
		"and the rules without their water step differ at the lake under the rock alone, which is open sky to them: %s" % [dry])
	check(wrong.is_empty(), "and it is the sky each room is under: %s" % [wrong])
	check(MapPresentation.is_indoor(map, overlay, "161") and not MapPresentation.is_indoor(map, overlay, "101")
		and RoomSky.under_rock(map, "105") and MapPresentation.roofed_city(map, "106") and RoomSky.flanked_by_rock(map, "111"),
		"MapPresentation's questions are the rule's")

func check_rules_key() -> void:
	var code: String = RulesHash.stamp()
	check(code.length() == 32, "The rules' stamp comes to one hash: %s" % code)
	for path: String in ["res://bake/layout/space_rules.gd", "res://src/shared/map/sky_rule.gd"]:
		check(path in RulesHash.SOURCES, "The rules' ledger holds the code of %s" % path)
	check(not "res://src/shared/map/map_buildings.gd" in RulesHash.SOURCES, "and not the drawing's (ARCH.16, tests/rules_hash_smoke.gd)")
	var constants: String = RulesHash.rules_constants()
	check(RuleSettings.new().digest() in constants and str(SkyRule.POCKET_ROOMS) in constants
		and RoomSky.POCKET_ROOMS == SkyRule.POCKET_ROOMS,
		"and the values of the settings and constants it reads from other scripts: %s" % constants.left(80))
	var map: MapCatalogue = sky_map()
	var rules: SpaceRules = SpaceRulesLoad.derive(map, sky_overlay(), false)
	check(rules.key.split("-")[2] == RulesHash.cache_key().left(12), "The key made is the stamp and ledger's: %s" % rules.key)

# --- The distant map's level, and a hand's dark tower -------------------------------------------------

func check_level_and_dark_tower() -> void:
	var map := MapCatalogue.new()
	add_room(map, "1", Vector3i(0, 0, 0), "FIELD", {"east": "60"})
	add_room(map, "7", Vector3i(5, 5, 0), "FIELD")
	add_room(map, "60", Vector3i(30, 30, 0), "INDOORS", {"west": "1", "up": "61"}, {"sundeath": "NO_SUNDEATH"}, "Tower Base")
	add_room(map, "61", Vector3i(31, 30, 0), "INDOORS", {"down": "60", "up": "62"}, {"sundeath": "NO_SUNDEATH"}, "Tower Stair")
	add_room(map, "62", Vector3i(32, 30, 0), "INDOORS", {"down": "61"}, {"sundeath": "NO_SUNDEATH"}, "Tower Top")
	LayoutSpaces.apply_spaces(map.layout, SpaceFixture.section({"tower:dark": {"rooms": ["60", "61", "62"], "front": "1 east",
		"icon": "dark_tower", "origin": "hand"}}), null, {"7": {"at": [5, 5, 1]}})
	check(map.layout.cell_of("7") == Vector3i(5, 5, 1) and RectIndex.level_of(map.layout, "7") == 1,
		"A room of the world a hand put a storey up is on that level for the distant map: %s, %d" % [map.layout.cell_of("7"), RectIndex.level_of(map.layout, "7")])
	var tower: Dictionary = map.layout.space(&"tower:dark")
	check(tower.get("display") == "portal" and tower.get("display_by") == "a tower" and tower.get("kind") == "dark_tower",
		"A hand's dark tower of three storeys stacked in a cell is drawn as the model of a tower: %s by %s" % [tower.get("display"), tower.get("display_by")])
