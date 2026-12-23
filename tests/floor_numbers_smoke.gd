# tier: fast
extends "res://tests/test_support.gd"

const LayoutOrder = preload("res://tests/layout_order_smoke.gd")
const ROOMS: Dictionary = {"1": "FIELD", "2": "ROAD", "3": "WATER", "4": "INDOORS", "5": "SHALLOW", "6": "CAVERN", "7": "FOREST", "8": "HILLS"}

var failed: bool = false
var catalogue: MapCatalogue
var overlay: MapOverlay

func _initialize() -> void: call_deferred("run")

func run() -> void:
	catalogue = MapCatalogue.new()
	var x: int = 0
	for id: String in ROOMS:
		LayoutOrder.add_room(catalogue, id, Vector3i(x, 0, 0), ROOMS[id])
		x += 2
	overlay = LayoutOrder.empty_overlay()
	LayoutSpaces.apply_spaces(catalogue.layout, {}, null, {})
	check_eq(BakedFixture.layout(catalogue, overlay), "", "the made-up map's layout is baked")
	check_eq(BakedFixture.ways(catalogue, overlay), "", "the fixture has baked edges and ways")
	baked_equals_live()
	kinds_need_pictures()
	numbers_decide_the_digest()
	another_answer_can_change_the_numbers()
	print("floor_numbers_smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func base() -> Dictionary:
	return {"key": GroundProducer.LAND, "hidden": false, "lift": 0.0, "ground_color": Color(0.3, 0.4, 0.2), "terrain_type": 2,
		"map_origin": Vector2(1.0, 2.0)}

func with(extra: Dictionary) -> Dictionary:
	var out: Dictionary = base()
	out.merge(extra, true)
	return out

func baked_equals_live() -> void:
	for id: String in ROOMS:
		var floor_now: RoomFloor = RoomFloor.of(catalogue, overlay, id, RecordingKnowledge.new())
		var live: Dictionary = FloorNumbers.numbers(floor_now)
		var baked: Variant = bytes_to_var(var_to_bytes(live))
		check(baked is Dictionary, "%s: the numbers survive the file" % id)
		check_eq(FloorNumbers.digest(baked as Dictionary), FloorNumbers.digest(live), "%s: the baked digest is the live digest" % id)
		var made: Dictionary = FloorNumbers.entry(floor_now)
		if not made.is_empty():
			var held: Variant = bytes_to_var(made["raw"])
			check_eq(FloorNumbers.digest(held as Dictionary), str(made["digest"]), "%s: the stored digest matches its stored numbers" % id)

func kinds_need_pictures() -> void:
	check(not FloorNumbers.needs_picture(base()), "a plain floor needs no picture")
	check(FloorNumbers.needs_picture(with({"road_widths": Vector4(1.0, 0.0, 0.0, 0.0)})), "a road needs a picture")
	check(FloorNumbers.needs_picture(with({"rect_count": 1})), "a border needs a picture")
	var cells := PackedColorArray()
	for k: int in range(9):
		cells.append(Color(0.2, 0.2, 0.2, 1.0))
	check(not FloorNumbers.needs_picture(with({"cell_grounds": cells})), "equal neighbour grounds draw no border")
	cells[1] = Color(0.7, 0.2, 0.2, 1.0)
	check(FloorNumbers.needs_picture(with({"cell_grounds": cells})), "a different neighbour ground draws a border")
	check(FloorNumbers.needs_picture(with({"water_near": true})), "a shore needs a picture")
	check(FloorNumbers.needs_picture(with({"water_edges": Vector4(1.0, 0.0, 0.0, 0.0)})), "a water edge needs a picture")
	check(FloorNumbers.needs_picture(with({"relief": PackedFloat32Array([0.0, 1.0])})), "a relief floor needs a picture")
	check(FloorNumbers.needs_picture(with({"room_scale": Vector2(2.0, 1.0), "road_widths": Vector4(1.0, 0.0, 0.0, 0.0)})), "a stretched room with a road needs a picture")
	check(not FloorNumbers.needs_picture(with({"road_widths": Vector4(1.0, 0.0, 0.0, 0.0), "hidden": true})), "a hidden floor needs none")
	check(not FloorNumbers.needs_picture(with({"road_widths": Vector4(1.0, 0.0, 0.0, 0.0), "key": GroundProducer.WATER})), "a water floor needs none")

func numbers_decide_the_digest() -> void:
	var road: Dictionary = with({"road_widths": Vector4(1.0, 0.0, 0.0, 0.0)})
	var moved: Dictionary = with({"road_widths": Vector4(1.5, 0.0, 0.0, 0.0)})
	check(FloorNumbers.digest(road) != FloorNumbers.digest(moved), "a changed road changes the digest")
	var rounded: Dictionary = with({"road_widths": Vector4(1.0 + 1.0 / FloorNumbers.STEP / 8.0, 0.0, 0.0, 0.0)})
	check_eq(FloorNumbers.digest(rounded), FloorNumbers.digest(road), "a difference below the rounding step keeps the digest")
	var dressed: Dictionary = road.duplicate()
	dressed["floor_kind"] = 3
	dressed["culture_floor"] = 1
	dressed["prop_at"] = Vector3(4.0, 0.0, 1.0)
	check_eq(FloorNumbers.digest(dressed), FloorNumbers.digest(road), "a dressing the runtime adds does not change the digest")
	var secret: Dictionary = with({"road_widths": Vector4(1.0, 0.0, 0.0, 0.0), "road_offsets": PackedFloat32Array([0.5, 0.0])})
	check(FloorNumbers.digest(secret) != FloorNumbers.digest(road), "a road offset changes the digest")
	var relief: Dictionary = with({"relief": PackedFloat32Array([0.0, 1.0, 0.5, 0.2]), "holes": [] as Array[Rect2]})
	var higher: Dictionary = relief.duplicate()
	higher["relief"] = PackedFloat32Array([0.0, 1.0, 0.5, 0.9])
	check(FloorNumbers.digest(relief) != FloorNumbers.digest(higher), "a changed relief changes the digest")
	var propped: Dictionary = props_moved("2")
	check_eq(propped["after"], propped["before"], "a moved prop keeps the floor's digest")

func props_moved(id: String) -> Dictionary:
	var looks: Dictionary = overlay.resolve(catalogue, id)
	looks["props"] = [{"prop": "lamp", "at": [2.0, 3.0, 0.5]}]
	var rule_was: Callable = overlay.look_rule
	overlay.look_rule = func(_overlay: MapOverlay, _map: MapCatalogue, room: String) -> Dictionary:
		return looks.duplicate(true) if room == id else {}
	var before: String = FloorNumbers.digest(FloorNumbers.numbers(RoomFloor.of(catalogue, overlay, id, RecordingKnowledge.new())))
	looks["props"] = [{"prop": "lamp", "at": [-2.0, -3.0, 0.5]}]
	var after: String = FloorNumbers.digest(FloorNumbers.numbers(RoomFloor.of(catalogue, overlay, id, RecordingKnowledge.new())))
	overlay.look_rule = rule_was
	return {"before": before, "after": after}

func another_answer_can_change_the_numbers() -> void:
	var asked: int = 0
	for id: String in ROOMS:
		var knowledge := RecordingKnowledge.new()
		var made: Dictionary = FloorNumbers.entry(RoomFloor.of(catalogue, overlay, id, knowledge))
		var asks: Array = knowledge.peek()
		check_eq(knowledge.peek(), asks, "%s: peek keeps the asks" % id)
		asked += asks.size()
		for ask: Array in asks:
			var flipped: Dictionary = FloorNumbers.entry(RoomFloor.of(catalogue, overlay, id, FlippedKnowledge.of(ask)))
			check(made.is_empty() or flipped.is_empty() or str(flipped["digest"]).length() == 64, "%s: a flipped answer still gives a digest" % id)
	print("floor_numbers_smoke: %d asks flipped" % asked)
