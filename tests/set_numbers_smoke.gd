# tier: fast
extends "res://tests/test_support.gd"


var failed: bool = false

func run() -> void:
	check(RoomProps.load_rules(), "The prop rules load: " + RoomProps.error)
	check_set("column", 20, "in rows", "", ["north", "south"])
	check_set("column", 12, "along the walls", "a hall that is perfectly round", ["north", "east"])
	check_set("column", 12, "", "", ["north", "south", "east", "west"])
	check_set("column", 10, "along the walls", "", ["north", "south"])
	check_set("statue", 8, "along the walls", "", ["north", "south"])
	for count: int in [10]:
		check_set("statue", count, "along the walls", "", ["north", "south", "east", "west"])
	for count: int in [6, 8]:
		check_set("statue", count, "along the walls", "", ["north", "south", "east"])
	check_set("column", 12, "along the walls", "a hall that is perfectly round", ["north", "east"], true)
	end_test(1 if failed else 0)

func check_set(kind: String, count: int, where: String, evidence: String, ways: Array, ramped: bool = false) -> void:
	var beyond: Dictionary = {"north": [Vector3i(0, 1, 0), "south"], "south": [Vector3i(0, -1, 0), "north"],
		"east": [Vector3i(1, 0, 0), "west"], "west": [Vector3i(-1, 0, 0), "east"]}
	var exits: Dictionary = {}
	var rooms: Dictionary = {"1": {"cell": Vector3i.ZERO, "terrain": "INDOORS", "exits": exits}}
	for way: String in ways:
		var there: String = str(rooms.size() + 1)
		var side: Array = beyond[way]
		exits[way] = there
		rooms[there] = {"cell": side[0], "terrain": "INDOORS", "exits": {side[1]: "1"}}
	var map: MapCatalogue = made_up_catalogue(rooms)
	var overlay := MapOverlay.new()
	for held: Dictionary in [overlay.data, overlay.base]:
		held["rooms"]["1"] = {"props": [{"prop": "table"}, {"prop": kind, "n": count, "where": where, "evidence": evidence}]}
	overlay.forget_resolved()
	bake_made_up(map, overlay)
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(map, overlay, "1")
	if ramped:
		view.ground_facts.relief = ramp_up(1, 2.3)
	if not view.has_node("Props"):
		MapProps.build(view, map, overlay)
	var area: ActiveArea = RoomArea.dressing_of(view)
	var stood: Array[Vector3] = []
	var in_a_way: int = 0
	var tables: int = 0
	var ramps: Array[BedStair.Flight] = BedStair.flights(view.ground_facts.relief)
	var on_ramp: int = 0
	for holder: Node3D in view.get_node("Props").get_children():
		tables += int(str(holder.get_meta("kind", "")) == "table")
		if str(holder.get_meta("kind", "")) != kind:
			continue
		var at := Vector3(holder.position.x, 0.0, holder.position.z)
		stood.append(at)
		for flight: BedStair.Flight in ramps:
			on_ramp += int(flight.space().grow(0.01).has_point(Vector3(at.x, flight.space().get_center().y, at.z)))
		in_a_way += int(area.on_way(at, float(holder.get_meta("footprint", 0.5))))
	var least: float = INF
	for a: int in range(stood.size()):
		for b: int in range(a + 1, stood.size()):
			least = minf(least, stood[a].distance_to(stood[b]))
	if not ramped:
		check(stood.size() == count, "A set of %d %s %s stands that many: %d" % [count, kind, where, stood.size()])
	else:
		check(not ramps.is_empty() and on_ramp == 0 and stood.size() > count / 2,
			"With a ramp up to a way, no %s stands on it: %d of %d do, %d ramps" % [kind, on_ramp, stood.size(), ramps.size()])
	check(in_a_way == 0 and least >= 1.99, "clear of the ways and apart: %d in a way, %.2f apart" % [in_a_way, least])
	check(tables == 1, "and the room keeps its table: %d" % tables)
	view.free()

func ramp_up(side: int, gap: float) -> PackedFloat32Array:
	var relief := PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, float(1 << ReliefMaths.BUILT_AT),
		0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
	relief[ReliefMaths.LIFT_AT + 1 + side] = gap
	relief.append_array(PackedFloat32Array([float(side) + ReliefMaths.STRAIGHT_CODE + ReliefMaths.RAMP_CODE, -8.0, 8.0, gap, 0.0, 0.0]))
	return relief
