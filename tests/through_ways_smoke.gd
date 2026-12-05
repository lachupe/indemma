# tier: fast
extends "res://tests/test_support.gd"

# FEAT.141 package 3, the exits study's rules R1 and R2 and contract T7 (CONCEPT.md §1.3, §4.6), on a small map made here,
# rules and not rooms: a way out of open natural ground is never closed and gets no border nobody named.
#   - an instance's room of open ground (a field) with a way out at its space's edge where nobody of its frame is across:
#     open floor (MapPresentation.boundary() kind "none", opening), a RANDOM way too, both faces of its EdgeWay;
#   - the same room in a miniature keeps its clean wall with the way in the middle (the user, 2026-09-26);
#   - a town's room of the same instance keeps its wall with the way in it (built, not open ground);
#   - a side with no way out keeps its closed border (FEAT.67; FIX.314: a missing exit stays readable);
#   - T7 over every edge of the map: no way between rooms of open natural ground has its closures shut with no opening.
#
#   ./run.sh --headless --script tests/through_ways_smoke.gd

const MapElevation = preload("res://src/shared/map/height/map_elevation.gd")
const NATURAL: Array[String] = ["FIELD", "FOREST", "BRUSH", "HILLS", "MOUNTAINS", "ROAD", "WATER", "SHALLOW", "RAPIDS"]

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func exit_to(target: String, extra: Array = []) -> Dictionary:
	return {"flags": ["EXIT"] + extra, "outgoing": [target], "door_name": "", "door_flags": [], "fields": {}}

func add_room(map: MapCatalogue, id: String, cell: Array, terrain: String, description: String, exits: Dictionary) -> void:
	map.index_room({"room_id": id, "server_id": str(9000 + int(id)), "name": "Room " + id, "attributes": {},
		"map_position_enu": cell, "fields": {"terrain": [terrain], "description": [description]}, "exits": exits})

## A world of fields with an instance (or a miniature, `display`) of two rooms entered north of room 1: 2, a field whose
## ways east and west lead to world rooms beside the front, not across it in its frame (west RANDOM), and 5 north of it,
## a street whose way east leads off too.
func make_map(display: String) -> Array:
	var map := MapCatalogue.new()
	add_room(map, "1", [0, 0, 0], "FIELD", "A meadow.", {"north": exit_to("2"), "east": exit_to("3"), "west": exit_to("4")})
	add_room(map, "2", [0, 1, 0], "FIELD", "A clearing among tall grass.", {"south": exit_to("1"), "east": exit_to("3"),
		"west": exit_to("4", ["RANDOM"]), "north": exit_to("5")})
	add_room(map, "5", [0, 2, 0], "CITY", "A paved street between houses.", {"south": exit_to("2"), "east": exit_to("3")})
	add_room(map, "3", [1, 0, 0], "FIELD", "A far meadow.", {"west": exit_to("1"), "north": exit_to("2")})
	add_room(map, "4", [-1, 0, 0], "FIELD", "Another far meadow.", {"east": exit_to("1")})
	var overlay := MapOverlay.new()
	var file: String = "user://through-ways-%d.json" % OS.get_process_id()
	AtomicFile.write_text(file, JSON.stringify({"schema": 4, "world": "mume", "spaces": {"space:made-up": {"name": "Made Up",
		"family": "patch", "rooms": ["2", "5"], "front": "1 north", "display": display, "origin": "hand",
		"portals": {"1 north": {"at": [0, 1], "size": [1, 1]}}}}}))
	check(OverlayIO.load_files(overlay, [file], map), "the made-up space loads: %s" % overlay.error)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	LayoutSpaces.apply_spaces(map.layout, overlay.spaces(), SpaceRulesLoad.derive(map, overlay, false), overlay.room_positions())
	LayoutLand.apply_elevation(map.layout, SpaceElevation.solve(map, overlay))
	return [map, overlay]

func side(map: MapCatalogue, overlay: MapOverlay, id: String, direction: String) -> Dictionary:
	return MapPresentation.boundary(map, overlay, id, MapPresentation.SIDES.find(direction), null, true, map.layout)

func run() -> void:
	var made: Array = make_map("instance")
	var map: MapCatalogue = made[0]
	var overlay: MapOverlay = made[1]
	var layout: MapLayout = map.layout
	check(layout.space_of("2") == &"space:made-up" and not layout.realised("2"), "room 2 is a room of the instance: %s" % layout.space_of("2"))
	check(MapPresentation.edge_of_space(map, "2", 2, layout), "room 2's east is its space's edge (nobody of its frame across)")

	# R1/R2: open ground at the space's edge is open floor, a RANDOM way too.
	for direction: String in ["east", "west"]:
		var b: Dictionary = side(map, overlay, "2", direction)
		check(bool(b["opening"]) and str(b["kind"]) == "none", "R1: an instance's field keeps its way %s open, no border: %s" % [direction, b])
	# A town's room keeps its wall with the way in it.
	var street: Dictionary = side(map, overlay, "5", "east")
	check(bool(street["opening"]) and str(street["kind"]) == "stone", "a town's street at its space's edge keeps its wall and gap: %s" % street)
	# A side with no way out keeps its closed border (FIX.314).
	var closed: Dictionary = side(map, overlay, "5", "west")
	check(not bool(closed["opening"]) and str(closed["kind"]) != "none", "a side with no way out stays closed: %s" % closed)

	# The owner's record says the same, on both faces of the edge.
	var owner: EdgeWays = EdgeWays.owner_for(map, overlay)
	var edge: EdgeWay = owner.record("2", "east")
	check(edge != null and not EdgeWay.closed(edge.closure_of("2")), "EdgeWay: the instance's field face of 2 east is not closed: %s" %
		(edge.to_dict() if edge != null else {}))

	# T7 over every edge: no way between rooms of open natural ground with both faces shut and no opening.
	var natural_edges: int = 0
	for each: EdgeWay in owner.all():
		if each.passage == "vertical" or each.b.is_empty() or not each.door.is_empty():
			continue
		if not map.field(each.a, "terrain", "") in NATURAL or not map.field(each.b, "terrain", "") in NATURAL:
			continue
		natural_edges += 1
		var shut_a: bool = EdgeWay.closed(each.closure_a) and not bool(each.closure_a.get("opening", false))
		var shut_b: bool = EdgeWay.closed(each.closure_b) and not bool(each.closure_b.get("opening", false))
		check(not (shut_a and shut_b), "T7: a way over open ground is never closed on both faces: %s" % each.to_dict())
	check(natural_edges >= 3, "T7 saw the open-ground edges (%d)" % natural_edges)

	# A miniature's room keeps its clean wall with the way in the middle.
	var small: Array = make_map("miniature")
	var small_map: MapCatalogue = small[0]
	if small_map.layout.realised("2"):
		var walled: Dictionary = side(small_map, small[1], "2", "east")
		check(bool(walled["opening"]) and str(walled["kind"]) != "none", "a miniature's field keeps its clean wall with the gap: %s" % walled)
	else:
		check(false, "room 2 is drawn as a miniature (realised)")
	end_test(1 if failed else 0)
