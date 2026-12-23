# tier: fast
extends "res://tests/test_support.gd"

# The found tool's way rules answer what the bake answers (ADR 0408): which room is the deck of a pair (WayRules.bridged() and
# deck_of(), the bake's deck_ends.deck_of()), the side a waterfront deck runs out to (run_out()), and a climb with nothing
# to lean on (stand_free(), way_lean.stand_free()). tests/fixtures/parity/way_rules.json is the bake's own answer, read as well by
# tests/test_bridge_one_owner.py.

var failed: bool = false

const FIXTURE: String = "res://tests/fixtures/parity/way_rules.json"

func hall(id: String, index: int, room: Dictionary) -> Dictionary:
	var exits: Dictionary = {}
	var wanted: Dictionary = TypedRead.dict(room, "exits")
	for direction: String in wanted:
		exits[direction] = {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": [str(wanted[direction])], "fields": {}}
	var terrain: String = "INDOORS" if bool(room.get("indoor", false)) else TypedRead.text(room, "terrain")
	return {"room_id": id, "server_id": "", "name": "Hall " + id, "attributes": {}, "map_position_enu": [index * 3, 0, 0],
		"fields": {"terrain": [terrain], "description": ["A place."]}, "exits": exits}

func scene(rooms: Dictionary) -> Array:
	var map := MapCatalogue.new()
	BakedFixture.bake_input(map)
	var overlay: MapOverlay = RoomLook.adopt(MapOverlay.new())
	var index: int = 0
	for id: String in rooms:
		var room: Dictionary = TypedRead.dict_of(rooms[id])
		map.index_room(hall(id, index, room))
		if room.has("waterfront"):
			overlay.set_room_entry(id, {"waterfront": room["waterfront"]})
		index += 1
	return [map, overlay]

func deck_checks(cases: Array) -> void:
	check(not cases.is_empty(), "the fixture has deck cases")
	for raw: Variant in cases:
		var case: Dictionary = TypedRead.dict_of(raw)
		var name: String = TypedRead.text(case, "name")
		var built: Array = scene(TypedRead.dict(case, "rooms"))
		var map: MapCatalogue = built[0]
		var overlay: MapOverlay = built[1]
		var under: Dictionary = TypedRead.dict(case, "under")
		for held: String in under:
			map.layout.land.under[held] = under[held]
		var id: String = TypedRead.text(case, "rid")
		var far: String = TypedRead.text(case, "far")
		check_eq(WayRules.bridged(map.layout, id, far), TypedRead.text(case, "bridged"), name + ": the bridge of the pair")
		check_eq(WayRules.deck_of(map, overlay, map.layout, id, far, TypedRead.text(case, "direction")), TypedRead.text(case, "deck"),
			name + ": the deck of the pair")

func run_out_checks(cases: Array) -> void:
	check(not cases.is_empty(), "the fixture has run-out cases")
	for raw: Variant in cases:
		var case: Dictionary = TypedRead.dict_of(raw)
		var built: Array = scene({"d": {"terrain": "FIELD", "waterfront": {"kind": "pier", "water_sides": TypedRead.arr(case, "water_sides")}}})
		var point: Vector2 = Vector2.INF
		var at: Array = TypedRead.arr(case, "point")
		if at.size() == 2:
			point = Vector2(float(at[0]), float(at[1]))
		check_eq(WayRules.run_out(built[0], built[1], "d", point), int(TypedRead.num(case, "side")), TypedRead.text(case, "name") + ": the side it runs out to")

func stand_free_checks(cases: Array) -> void:
	check(not cases.is_empty(), "the fixture has free-standing cases")
	for raw: Variant in cases:
		var case: Dictionary = TypedRead.dict_of(raw)
		var name: String = TypedRead.text(case, "name")
		var anchor: Dictionary = TypedRead.dict(case, "anchor")
		var kept: Dictionary = anchor.duplicate(true)
		var free: Dictionary = WayRules.stand_free(anchor)
		var expected: Dictionary = TypedRead.dict(case, "free")
		check_eq(free.keys().size(), expected.keys().size(), name + ": the keys it keeps")
		for key: String in expected:
			check_eq(var_to_str(free.get(key)), var_to_str(expected[key]), name + ": " + key)
		check(not free.has("climbed"), name + ": a free way is no climbed kind turned")
		check_eq(var_to_str(anchor), var_to_str(kept), name + ": the anchor given is not changed")

func run() -> void:
	var fixture: Dictionary = TypedRead.dict_of(JsonFile.read(FIXTURE))
	deck_checks(TypedRead.arr(fixture, "decks"))
	run_out_checks(TypedRead.arr(fixture, "run_out"))
	stand_free_checks(TypedRead.arr(fixture, "stand_free"))
	if failed:
		end_test(1)
		return
	print("PASS: the way rules tell the deck of a pair, the side it runs out to and a free climb as the bake does")
	end_test(0)
