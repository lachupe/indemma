# tier: fast
extends "res://tests/test_support.gd"

# FEAT.144 T11 and T12 (the user's D5 answers 3 and 4, 2026-11-08), rules on rooms made here, not rooms of the map. A way with
# no door between two rooms:
#   T11  two different inside rooms (the map's INDOORS, roofed or under rock) are a wall with a doorway, no leaf (kind stone,
#        opening, no door); two rooms of one corridor, or of one name, stay open to each other;
#   T12  a tunnel or a cavern against a built inside: the wall and the doorway, the same from both rooms; a tunnel against a
#        tunnel, or a cavern, stays open;
#   FIX.65  a way whose words name an archway is the named wall (`named`), as before.
#
#   ./run.sh --headless --script tests/doorways_smoke.gd

const PropsLayerFixture = preload("res://tests/props_layer_fixture.gd")

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func add_room(map: MapCatalogue, id: String, cell: Array, terrain: String, name: String, description: String, exits: Dictionary) -> void:
	map.index_room({"room_id": id, "server_id": str(9000 + int(id)), "name": name, "attributes": {},
		"map_position_enu": cell, "fields": {"terrain": [terrain], "description": [description], "area": ["the Test Mines"]}, "exits": exits})

func way(target: String) -> Dictionary:
	return {"flags": ["EXIT"], "outgoing": [target], "door_name": "", "door_flags": [], "fields": {}}

## Two rooms in a row, each with its way to the other: [terrain, name] each.
func pair(map: MapCatalogue, first: String, row: int, a: Array, b: Array) -> void:
	var one: String = str(first)
	var two: String = str(int(first) + 1)
	add_room(map, one, [0, row * 3, 0], a[0], a[1], str(a[2]) if a.size() > 2 else "A room.", {"east": way(two)})
	add_room(map, two, [1, row * 3, 0], b[0], b[1], str(b[2]) if b.size() > 2 else "A room.", {"west": way(one)})

func run() -> void:
	var map := MapCatalogue.new()
	pair(map, "10", 0, ["INDOORS", "End of a Corridor"], ["INDOORS", "Dark Hallway"])
	pair(map, "20", 1, ["INDOORS", "A Long Corridor"], ["INDOORS", "End of a Corridor"])
	pair(map, "30", 2, ["INDOORS", "Kitchen"], ["INDOORS", "A Kitchen"])
	pair(map, "40", 3, ["TUNNEL", "A Narrow Tunnel"], ["INDOORS", "Great Hall"])
	pair(map, "50", 4, ["TUNNEL", "A Narrow Tunnel"], ["TUNNEL", "Bend in a Tunnel"])
	pair(map, "60", 5, ["CAVERN", "A Cavern"], ["INDOORS", "Guard Room"])
	pair(map, "70", 6, ["CITY", "Back Yard", "A low archway leads out to the street to the east."], ["CITY", "Quiet Street"])
	pair(map, "80", 7, ["TUNNEL", "A Narrow Tunnel"], ["CAVERN", "A Cavern"])
	pair(map, "90", 8, ["INDOORS", "A Small Cave"], ["INDOORS", "A Cave"])
	var overlay := MapOverlay.new()
	PropsLayerFixture.lay(overlay, map)
	LayoutSpaces.apply_spaces(map.layout, overlay.spaces())
	bake_made_up(map, overlay)

	# T11: a corridor and a different room.
	for side_of: Array in [["10", 2, "End of a Corridor east"], ["11", 0, "Dark Hallway west"]]:
		var told: Dictionary = MapPresentation.boundary(map, overlay, str(side_of[0]), int(side_of[1]))
		check(str(told["kind"]) == "stone" and bool(told["opening"]) and not bool(told["door"]), "T11: a doorway, no leaf, at %s (%s)" % [side_of[2], told])
	# One corridor, one hall: open.
	for pair_of: Array in [["20", 2, "two rooms of one corridor"], ["30", 2, "Kitchen and A Kitchen"], ["90", 2, "two caves the map calls INDOORS"]]:
		var told: Dictionary = MapPresentation.boundary(map, overlay, str(pair_of[0]), int(pair_of[1]))
		check(str(told["kind"]) == "none" and bool(told["opening"]), "T11: %s stay open (%s)" % [pair_of[2], told])
	# T12: the built side's doorway, the same from both rooms; tunnel to tunnel open.
	for side_of: Array in [["40", 2, "tunnel"], ["41", 0, "hall"], ["60", 2, "cavern"], ["61", 0, "guard room"]]:
		var told: Dictionary = MapPresentation.boundary(map, overlay, str(side_of[0]), int(side_of[1]))
		check(str(told["kind"]) == "stone" and bool(told["opening"]) and not bool(told["door"]), "T12: the %s's copy is the wall and its doorway (%s)" % [side_of[2], told])
	for side_of: Array in [["50", 2, "tunnel"], ["51", 0, "tunnel"], ["80", 2, "tunnel to a cavern"]]:
		var told: Dictionary = MapPresentation.boundary(map, overlay, str(side_of[0]), int(side_of[1]))
		check(str(told["kind"]) == "none" and bool(told["opening"]), "T12: %s stays open (%s)" % [side_of[2], told])
	# FIX.65: the words' archway is still the named wall.
	var arch: Dictionary = MapPresentation.boundary(map, overlay, "70", 2)
	check(str(arch["kind"]) == "stone" and bool(arch["opening"]) and bool(arch.get("named", false)),
		"FIX.65: a named archway is a wall with its opening (%s)" % arch)
	end_test(1 if failed else 0)
