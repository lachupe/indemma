# tier: fast
extends "res://tests/test_support.gd"

# The found tool's way rules answer what the bake answers (ADR 0408): which room is the deck of a pair (WayRules.bridged() and
# deck_of(), the bake's deck_ends.deck_of()), the side a waterfront deck runs out to (run_out()), and a climb with nothing
# to lean on (stand_free(), way_lean.stand_free()), the ladder a deck hangs beside itself (GroundWays.deck_ladder(), the bake's
# deck_ends.deck_ladder()) what a climb leans on (lean(), way_lean.lean()) and whether
# a side passage climbs through a piece (climbs_through(), the bake's ground_passage.climbs_through()). tests/fixtures/parity/way_rules.json is the bake's own answer, read as well by
# tests/test_bridge_one_owner.py.

var failed: bool = false

class FakeGround extends GroundHeight:
	var spec: Dictionary = {}
	var stand: Dictionary = {}
	var held: bool = true
	var level: float = NAN

	func land_holds(_id: String) -> bool:
		return held

	func stand_height(id: String) -> float:
		return float(stand[id])

	func reach_level(_id: String) -> float:
		return level

	func at(x: float, z: float, _frame: StringName = MapLayout.WORLD, _storey: int = 0) -> float:
		var args: Array = TypedRead.arr(spec, "args")
		match TypedRead.text(spec, "kind"):
			"flat":
				return float(args[0])
			"linear":
				return float(args[0]) + float(args[1]) * x + float(args[2]) * z
			"step_x":
				return float(args[2]) if x >= float(args[0]) else float(args[1])
			"step_z":
				return float(args[2]) if z >= float(args[0]) else float(args[1])
			"kink":
				return float(args[2]) + float(args[1]) * (x - float(args[0])) if x < float(args[0]) else float(args[2])
			"ramp_x":
				if x <= float(args[0]):
					return float(args[2])
				if x >= float(args[1]):
					return float(args[3])
				return float(args[2]) + (float(args[3]) - float(args[2])) * (x - float(args[0])) / (float(args[1]) - float(args[0]))
		return 0.0

class FakeLayout extends MapLayout:
	var boxes: Dictionary = {}
	var wet: bool = false

	func rect_of(id: String) -> Rect2:
		var found: Array = boxes[id]
		return Rect2(float(found[0]), float(found[1]), float(found[2]), float(found[3]))

	func water(_id: String) -> bool:
		return wet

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

func listed(value: Variant) -> Variant:
	if value is Vector3:
		return [(value as Vector3).x, (value as Vector3).y, (value as Vector3).z]
	if value is Vector2:
		return [(value as Vector2).x, (value as Vector2).y]
	if value is PackedFloat32Array or value is PackedFloat64Array:
		var items: Array = []
		for item: Variant in value:
			items.append(item)
		return items
	return value

func near(got: Variant, want: Variant) -> bool:
	if want == null:
		return got == null
	if got == null:
		return false
	if want is Dictionary:
		if not got is Dictionary or (got as Dictionary).size() != (want as Dictionary).size():
			return false
		for key: Variant in want:
			if not (got as Dictionary).has(key) or not near((got as Dictionary)[key], (want as Dictionary)[key]):
				return false
		return true
	if want is Array:
		var items: Variant = listed(got)
		if not items is Array or (items as Array).size() != (want as Array).size():
			return false
		for i: int in range((items as Array).size()):
			if not near((items as Array)[i], (want as Array)[i]):
				return false
		return true
	if want is float or want is int:
		return (got is float or got is int) and absf(float(got) - float(want)) < 0.001
	return typeof(got) == typeof(want) and got == want

func ladder_checks(cases: Array) -> void:
	check(not cases.is_empty(), "the fixture has deck ladder cases")
	for raw: Variant in cases:
		var case: Dictionary = TypedRead.dict_of(raw)
		var name: String = TypedRead.text(case, "name")
		var ground := FakeGround.new()
		ground.spec = TypedRead.dict(case, "height")
		ground.stand = TypedRead.dict(case, "stand")
		ground.held = bool(case.get("held", true))
		ground.level = NAN if case.get("level") == null else float(case["level"])
		var layout := FakeLayout.new(MapCatalogue.new())
		layout.boxes = TypedRead.dict(case, "rects")
		layout.wet = bool(case.get("water", false))
		layout.ground = ground
		var deck: String = TypedRead.text(case, "deck")
		var under: String = TypedRead.text(case, "under")
		if bool(case.get("spans", false)):
			layout.land.under[under] = [deck, 0, 0]
		var got: Dictionary = GroundWays.deck_ladder(layout, deck, under, int(TypedRead.num(case, "side")), TypedRead.num(case, "aside"))
		var want: Dictionary = TypedRead.dict(case, "ladder")
		check(near(got, want), name + ": the ladder hung beside the deck, got " + var_to_str(got) + " and the bake says " + var_to_str(want))

func vec3(value: Variant) -> Vector3:
	var items: Array = value
	return Vector3(float(items[0]), float(items[1]), float(items[2]))

func support_checks(cases: Array) -> void:
	check(not cases.is_empty(), "the fixture has support cases")
	for raw: Variant in cases:
		var case: Dictionary = TypedRead.dict_of(raw)
		var name: String = TypedRead.text(case, "name")
		var layout := FakeLayout.new(MapCatalogue.new())
		layout.boxes = TypedRead.dict(case, "rects")
		var way: Dictionary = TypedRead.dict(case, "way").duplicate(true)
		way["a"] = vec3(way["a"])
		way["b"] = vec3(way["b"])
		var ladder: Dictionary = (way["deck_ladder"] as Dictionary)
		for key: String in ["head", "foot", "out", "base"]:
			if ladder.has(key):
				ladder[key] = vec3(ladder[key])
		var got: Dictionary = WayRules.ground_support(layout, TypedRead.text(case, "rid"), way)
		var want: Dictionary = TypedRead.dict(case, "support")
		check(near(got, want), name + ": the line a ladder hangs on, got " + var_to_str(got) + " and the bake says " + var_to_str(want))

func lean_checks(cases: Array) -> void:
	check(not cases.is_empty(), "the fixture has lean cases")
	for raw: Variant in cases:
		var case: Dictionary = TypedRead.dict_of(raw)
		var name: String = TypedRead.text(case, "name")
		if case.has("stub"):
			continue
		var fars: Dictionary = TypedRead.dict(case, "far")
		var rooms: Dictionary = {"a": {"terrain": "FIELD", "exits": fars}, "b": {"terrain": "FIELD", "exits": {"up": "a"}}}
		var built: Array = scene(rooms)
		var map: MapCatalogue = built[0]
		var overlay: MapOverlay = built[1]
		var models: Dictionary = {}
		for held: Variant in TypedRead.arr(case, "modelled"):
			models[str(held)] = "a_model"
		if not models.is_empty():
			overlay.set_room_entry("a", {"way_models": models})
		var cache: Dictionary = {}
		var key: String = "%d|%d|%d|b|up" % [map.get_instance_id(), overlay.get_instance_id(), map.layout.get_instance_id()]
		cache[key] = {"up": TypedRead.dict(case, "column")}
		var result: Dictionary = TypedRead.dict(case, "result").duplicate(true)
		var depths: Array[float] = [0.5, 0.5, 0.5, 0.5]
		var depths_of: Dictionary = {"up": depths, "down": depths}
		var doorways: Array[bool] = [false, false, false, false]
		WayRules.lean(map, overlay, map.layout, "a", result, depths_of, doorways, cache)
		var want: Dictionary = TypedRead.dict(case, "after")
		check(near(result, want), name + ": what the climb leans on, got " + var_to_str(result) + " and the bake says " + var_to_str(want))

func climbs_checks(cases: Array) -> void:
	check(not cases.is_empty(), "the fixture has side passage cases")
	for raw: Variant in cases:
		var case: Dictionary = TypedRead.dict_of(raw)
		var way: Dictionary = TypedRead.dict(case, "way").duplicate(true)
		way["a"] = vec3(way["a"])
		way["b"] = vec3(way["b"])
		var box: Array = TypedRead.arr(case, "box")
		var rect := Rect2(float(box[0]), float(box[1]), float(box[2]), float(box[3]))
		check_eq(WayRules.climbs_through(way, rect, TypedRead.num(case, "floor"), TypedRead.num(case, "radius")), bool(case["through"]),
			TypedRead.text(case, "name") + ": the passage climbs through it")

func run() -> void:
	var fixture: Dictionary = TypedRead.dict_of(JsonFile.read(FIXTURE))
	deck_checks(TypedRead.arr(fixture, "decks"))
	run_out_checks(TypedRead.arr(fixture, "run_out"))
	stand_free_checks(TypedRead.arr(fixture, "stand_free"))
	ladder_checks(TypedRead.arr(fixture, "ladders"))
	support_checks(TypedRead.arr(fixture, "supports"))
	lean_checks(TypedRead.arr(fixture, "lean"))
	climbs_checks(TypedRead.arr(fixture, "climbs"))
	if failed:
		end_test(1)
		return
	print("PASS: the way rules tell the deck of a pair, the side it runs out to, a free climb, a deck ladder and what a climb leans on as the bake does")
	end_test(0)
