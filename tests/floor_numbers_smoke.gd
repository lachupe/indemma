# tier: fast
extends "res://tests/test_support.gd"

const LayoutOrder = preload("res://tests/layout_order_smoke.gd")
const SECRET_WEST: String = "21"
const SECRET_MIDDLE: String = "22"
const SECRET_EAST: String = "23"
const ROOMS: Dictionary = {"1": "FIELD", "2": "ROAD", "3": "WATER", "4": "INDOORS", "5": "SHALLOW", "6": "CAVERN", "7": "FOREST", "8": "HILLS", "9": "CITY"}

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
	add_secret_road(Vector3i(40, 0, 0))
	overlay = LayoutOrder.empty_overlay()
	LayoutSpaces.apply_spaces(catalogue.layout, {}, null, {})
	check_eq(BakedFixture.layout(catalogue, overlay), "", "the made-up map's layout is baked")
	check_eq(BakedFixture.ways(catalogue, overlay), "", "the fixture has baked edges and ways")
	baked_equals_live()
	await floor_names_decide_the_kind()
	kinds_need_pictures()
	numbers_decide_the_digest()
	another_answer_can_change_the_numbers()
	print("floor_numbers_smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func add_way(id: String, cell: Vector3i, exits: Dictionary) -> void:
	var built: Dictionary = {}
	for direction: String in exits:
		var hidden: bool = str(exits[direction]).begins_with("*")
		built[direction] = {"flags": ["DOOR", "EXIT"] if hidden else ["EXIT"], "outgoing": [str(exits[direction]).trim_prefix("*")],
			"door_name": "", "door_flags": ["HIDDEN"] if hidden else [], "fields": {}}
	catalogue.index_room({"room_id": id, "server_id": "", "name": "Room " + id, "attributes": {}, "map_position_enu": [cell.x, cell.y, cell.z],
		"fields": {"terrain": ["ROAD"]}, "exits": built})

func add_secret_road(at: Vector3i) -> void:
	add_way(SECRET_WEST, at, {"east": SECRET_MIDDLE})
	add_way(SECRET_MIDDLE, at + Vector3i(1, 0, 0), {"west": SECRET_WEST, "east": "*" + SECRET_EAST})
	add_way(SECRET_EAST, at + Vector3i(2, 0, 0), {"west": "*" + SECRET_MIDDLE})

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
		var live: Dictionary = FloorNumbers.numbers_as_drawn(floor_now)
		var baked: Variant = bytes_to_var(var_to_bytes(live))
		check(baked is Dictionary, "%s: the numbers survive the file" % id)
		check_eq(FloorNumbers.digest(baked as Dictionary), FloorNumbers.digest(live), "%s: the baked digest is the live digest" % id)
		var made: Dictionary = FloorNumbers.entry(floor_now)
		if not made.is_empty():
			var held: Variant = bytes_to_var(made["raw"])
			check_eq(FloorNumbers.digest(held as Dictionary), str(made["digest"]), "%s: the stored digest matches its stored numbers" % id)

func seed_floors(name: String, records: Dictionary) -> String:
	var folder: String = ProjectSettings.globalize_path(test_path("floor_numbers_smoke_" + name))
	DirAccess.make_dir_recursive_absolute(folder)
	var file := FileAccess.open(folder.path_join(RoomFloors.FILE), FileAccess.WRITE)
	file.store_string(JSON.stringify({"rooms": records}))
	file.close()
	BakedFixture.twin(folder.path_join(RoomFloors.FILE))
	return folder

func numbers_named(folder: String, id: String) -> Dictionary:
	catalogue.bake_folder = folder
	return await BakedFixture.within(folder, func() -> Dictionary:
		return FloorNumbers.numbers_as_drawn(RoomFloor.of(catalogue, overlay, id, RecordingKnowledge.new())))

func floor_names_decide_the_kind() -> void:
	var city: int = GroundKinds.TYPES["CITY"]
	var unnamed: String = seed_floors("unnamed", {})
	var planks: String = seed_floors("planks", {"1": "planks", "3": "planks", "9": "planks"})
	var earth: String = seed_floors("earth", {"1": "earth", "3": "planks", "9": "earth"})
	var field_own: Dictionary = await numbers_named(unnamed, "1")
	var field_planks: Dictionary = await numbers_named(planks, "1")
	var field_earth: Dictionary = await numbers_named(earth, "1")
	check(int(field_own["terrain_type"]) != city, "a land room with no name keeps its own kind")
	check_eq(int(field_planks["terrain_type"]), city, "a named land room is CITY in its numbers")
	check_eq(int(field_earth["terrain_type"]), city, "a land room named another floor is CITY too")
	check(FloorNumbers.digest(field_own) != FloorNumbers.digest(field_planks), "a name on a land room changes the digest")
	check_eq(FloorNumbers.digest(field_planks), FloorNumbers.digest(field_earth), "another name on the same land room keeps the digest: the kind is what is drawn")
	var water_own: Dictionary = await numbers_named(unnamed, "3")
	var water_planks: Dictionary = await numbers_named(planks, "3")
	check_eq(int(water_planks["terrain_type"]), int(water_own["terrain_type"]), "a named water room keeps its kind")
	check_eq(FloorNumbers.digest(water_planks), FloorNumbers.digest(water_own), "a name on a water room keeps the digest")
	var town_own: Dictionary = await numbers_named(unnamed, "9")
	var town_planks: Dictionary = await numbers_named(planks, "9")
	check_eq(int(town_own["terrain_type"]), city, "a CITY room is CITY")
	check_eq(FloorNumbers.digest(town_planks), FloorNumbers.digest(town_own), "a name on a room that is CITY already keeps the digest")
	check_eq(RoomFloors.drawn_kind(GroundKinds.TYPES["HILLS"], "planks"), city, "the shared rule: named land is CITY")
	check_eq(RoomFloors.drawn_kind(GroundKinds.TYPES["HILLS"], ""), GroundKinds.TYPES["HILLS"], "the shared rule: no name keeps the kind")
	for water: String in ["UNDERWATER", "WATER", "SHALLOW", "RAPIDS"]:
		check_eq(RoomFloors.drawn_kind(GroundKinds.TYPES[water], "planks"), GroundKinds.TYPES[water], "the shared rule: %s keeps its water" % water)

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
	check(not FloorNumbers.needs_picture(with({"relief": PackedFloat32Array([0.0, 1.0]), "holes": [] as Array[Rect2]})), "a floor with relief alone needs no picture")
	check(FloorNumbers.needs_picture(with({"key": GroundProducer.WATER, "water_edges": Vector4(1.0, 0.0, 0.0, 0.0)})), "a water floor with a shore needs a picture")
	check(FloorNumbers.needs_picture(with({"key": GroundProducer.WATER, "bank_lit": true})), "a water floor with a bank needs a picture")
	check(FloorNumbers.needs_picture(with({"room_scale": Vector2(2.0, 1.0), "road_widths": Vector4(1.0, 0.0, 0.0, 0.0)})), "a stretched room with a road needs a picture")
	check(not FloorNumbers.needs_picture(with({"road_widths": Vector4(1.0, 0.0, 0.0, 0.0), "hidden": true})), "a hidden floor needs none")
	check(not FloorNumbers.needs_picture(with({"key": GroundProducer.WATER, "hidden": true})), "a hidden water floor needs none")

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
	check_eq(FloorNumbers.digest(relief), FloorNumbers.digest(base()), "relief is not part of the digest")
	var wet: Dictionary = with({"key": GroundProducer.WATER, "water_edges": Vector4(1.0, 0.0, 0.0, 0.0), "marsh": 0.2})
	var wetter: Dictionary = wet.duplicate()
	wetter["marsh"] = 0.8
	check(FloorNumbers.digest(wet) != FloorNumbers.digest(wetter), "the marsh of a water floor changes the digest")
	var propped: Dictionary = props_moved("2")
	check_eq(propped["after"], propped["before"], "a moved prop keeps the floor's digest")

func props_moved(id: String) -> Dictionary:
	var looks: Dictionary = overlay.resolve(catalogue, id)
	looks["props"] = [{"prop": "lamp", "at": [2.0, 3.0, 0.5]}]
	var rule_was: Callable = overlay.look_rule
	overlay.look_rule = func(_overlay: MapOverlay, _map: MapCatalogue, room: String) -> Dictionary:
		return looks.duplicate(true) if room == id else {}
	var before: String = FloorNumbers.digest(FloorNumbers.numbers_as_drawn(RoomFloor.of(catalogue, overlay, id, RecordingKnowledge.new())))
	looks["props"] = [{"prop": "lamp", "at": [-2.0, -3.0, 0.5]}]
	var after: String = FloorNumbers.digest(FloorNumbers.numbers_as_drawn(RoomFloor.of(catalogue, overlay, id, RecordingKnowledge.new())))
	overlay.look_rule = rule_was
	return {"before": before, "after": after}

func another_answer_can_change_the_numbers() -> void:
	var knowledge := RecordingKnowledge.new()
	var ground: RoomFloor = RoomFloor.of(catalogue, overlay, SECRET_MIDDLE, knowledge)
	var made: Dictionary = FloorNumbers.entry(ground)
	var asks: Array = knowledge.peek()
	check(not made.is_empty(), "the room on a secret road needs a picture")
	check(asks.size() >= 1, "the room on a secret road asks the player's knowledge")
	check_eq(knowledge.peek(), asks, "peek keeps the asks")
	var held: Dictionary = RoomEmit.floor_numbers(catalogue, overlay, SECRET_MIDDLE, ground, asks)
	var others: Array = held.get("others", [])
	var changed: int = 0
	for ask: Array in asks:
		var flipped: Dictionary = FloorNumbers.entry(RoomFloor.of(catalogue, overlay, SECRET_MIDDLE, FlippedKnowledge.of(ask)))
		if flipped.is_empty() or str(flipped["digest"]) == str(made["digest"]):
			continue
		changed += 1
		check(others.any(func(other: Dictionary) -> bool: return str(other["digest"]) == str(flipped["digest"])), "a flipped answer's digest is written to others")
	check(changed >= 1, "a flipped answer gives another digest")
	check(not others.is_empty(), "others holds the other digests")
	print("floor_numbers_smoke: %d asks, %d change the numbers" % [asks.size(), changed])
