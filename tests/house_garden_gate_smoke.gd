# tier: fast
extends "res://tests/test_support.gd"

const SpaceFixture = preload("res://tests/space_fixture.gd")
const WayFixture = preload("res://tests/way_fixture.gd")
const BakedSide = preload("res://tests/baked_side.gd")

# The garden gate of a house in an instance (MAPEDIT.1528, 2026-12-25): a way into a place that has a model of its own, whose hand
# door look is `fence` and whose outside room's side is a fence, is drawn as a field gate on the outside face (it opens and shuts, a
# label and a click like any way's); without the look the house model draws the way and hangs its leaf inside only.
#
#   ./run.sh --headless --script tests/house_garden_gate_smoke.gd

const SPACE: String = "space:test-garden-gate-house"
const HOUSE: String = "res://assets/props/meshy-houses/Timbered_House.glb"

var failed: bool = false
var scratch: Array[String] = []

func _initialize() -> void: call_deferred("run")

func add_room(map: MapCatalogue, id: String, cell: Vector3i, terrain: String, room_name: String) -> void:
	map.index_room({"room_id": id, "server_id": str(9000 + int(id)), "name": room_name,
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": [terrain]}, "exits": {}})

func both(map: MapCatalogue, a: String, direction: String, b: String) -> void:
	var flags: Array = ["EXIT", "DOOR"]
	map.room_table.set_exit(a, direction, {"flags": flags, "door_flags": [], "door_name": "gate", "outgoing": [b]})
	map.room_table.set_exit(b, MapPresentation.opposite(direction), {"flags": flags, "door_flags": [], "door_name": "gate", "outgoing": [a]})

func made_map() -> MapCatalogue:
	var map := MapCatalogue.new()
	add_room(map, "1", Vector3i(0, 0, 0), "FIELD", "A Meadow")
	add_room(map, "2", Vector3i(0, -1, 0), "INDOORS", "Inside the House")
	both(map, "1", "south", "2")
	return map

func baked(stated: bool) -> Array:
	var map: MapCatalogue = made_map()
	var file: String = "user://house-garden-gate-%d-%s.json" % [OS.get_process_id(), str(stated)]
	scratch.append(file)
	var rooms: Dictionary = {}
	if stated:
		rooms["1"] = {"door_looks": {"south": "fence"}, "side_kinds": {"south": {"kind": "fence"}}}
	var spaces: Dictionary = {SPACE: {"rooms": ["2"], "front": "1 south", "origin": "hand", "display": "instance", "icon": "house", "model": HOUSE,
		"portals": {"1 south": {"at": [0.0, -1.0], "size": [1.0, 1.0]}}}}
	AtomicFile.write_text(file, JSON.stringify(SpaceFixture.file(spaces, rooms)))
	var overlay := MapOverlay.new()
	check(OverlayMerge.load_files(overlay, [file], map), "overlay loads: %s" % overlay.error)
	LayoutSpaces.apply_spaces(map.layout, overlay.spaces(), SpaceRulesLoad.derive(map, BakedFixture.baking(overlay), false), OverlayPositions.room_positions(overlay))
	check_eq(BakedFixture.layout(map, overlay), "", "the made-up map's layout is baked")
	check_eq(BakedFixture.ways(map, overlay), "", "the made-up map's ways are baked")
	return [map, overlay]

func outside_face(row: Dictionary) -> String:
	var faces: Dictionary = TypedRead.dict(row, "faces")
	for f: String in faces:
		if TypedRead.text(TypedRead.dict(faces, f), "room") == "1":
			return f
	return ""

func row_of(map: MapCatalogue) -> Dictionary:
	var rows: Dictionary = WayRecords.sides(map)
	for key: String in rows:
		var row: Dictionary = rows[key]
		if not outside_face(row).is_empty() and TypedRead.text(TypedRead.dict(TypedRead.dict(row, "faces"), outside_face(row)), "dir") == "south":
			return row
	return {}

func run() -> void:
	var plain: Array = baked(false)
	var plain_row: Dictionary = row_of(plain[0])
	check(not plain_row.is_empty(), "the way south of the meadow has a row without the look")
	check(not WayObject.seats_face(plain_row, outside_face(plain_row)), "without the look the house model draws the way: no leaf outside (%s)" % plain_row.get("drawer", ""))
	var gate: Array = baked(true)
	var map: MapCatalogue = gate[0]
	var row: Dictionary = row_of(map)
	check(not row.is_empty(), "the way south of the meadow has a row")
	var f: String = outside_face(row)
	check_eq(str(row.get("drawer", "")), WayObject.DRAWER, "a stated fence look on a house way: WayObject draws it")
	check_eq(str(TypedRead.dict(row, "leaf").get("kind", "")), "field_gate", "its leaf is the field gate")
	check(WayObject.seats_face(row, f) and WayObject.hangs_leaf(row, f), "the leaf hangs on the outside face (%s)" % f)
	check(WayRecords.shuts(row), "the way shuts and opens")
	var side: int = Grid.SIDES.find("south")
	var laid: Array[Dictionary] = BakedSide.pieces_of(map, "1", side)
	var plain_laid: Array[Dictionary] = BakedSide.pieces_of(plain[0], "1", side)
	check(not laid.is_empty(), "the gate's side has pieces: the fence stands there, the side is not left open (%d)" % laid.size())
	check(plain_laid.size() != laid.size(), "the stated fence changes the side's pieces (%d with, %d without)" % [laid.size(), plain_laid.size()])
	var posts: Array[float] = []
	var xs: Array[float] = []
	for one: Dictionary in laid:
		xs.append(float(one["x"]))
		if str(one["mesh"]).contains("post"):
			posts.append(float(one["x"]))
	if not xs.is_empty():
		var middle: float = (xs.min() + xs.max()) * 0.5
		var beside: Array[float] = posts.filter(func(x: float) -> bool: return absf(x - middle) > 0.01)
		check(beside.any(func(x: float) -> bool: return x < middle) and beside.any(func(x: float) -> bool: return x > middle),
			"a post stands each side of the gate (%s of %s)" % [str(posts), str(xs.size())])
	var front: Dictionary = BuildingFront.of(map, {"room": "1", "dir": "south"})
	check(not front.is_empty(), "the bake gave the house a front row")
	check(float(front.get("gap", 0.0)) >= 5.0, "free ground lies between the fence line and the house: gap %s, at least the course gate's 5.0" % str(front.get("gap", 0.0)))
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(map, gate[1], "1")
	var doors := WayFixture.FakeDoors.new()
	root.add_child(doors)
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(map)
	policy.configure(map, {}, false)
	var holder := Node3D.new()
	holder.name = WayObject.HOLDER
	view.add_child(holder)
	var way: WayObject = WayObject.make(row, f)
	check(way != null, "the outside face makes a WayObject")
	if way != null:
		holder.add_child(way)
		way.follow(map, doors, policy)
		check_eq(way.shown, WayObject.LEAF, "the gate stands in its way")
		check(not WayFixture.swung_open(way), "shut: its leaf stands across the way")
		doors.open(doors.key_of(map, "1"), "south", true)
		check(WayFixture.swung_open(way), "open: its leaf is swung aside")
		doors.open(doors.key_of(map, "1"), "south", false)
		check(not WayFixture.swung_open(way), "shut again")
		way.still_leaves()
		holder.remove_child(way)
		way.free()
	for path: String in scratch:
		DirAccess.remove_absolute(path)
	print("House garden gate smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
