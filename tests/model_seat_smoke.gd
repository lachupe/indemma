# tier: fast
extends "res://tests/test_support.gd"

const WayFixture = preload("res://tests/way_fixture.gd")
const HOLLOW: String = "props/meshy-houses/Small_Cabin"
const TOWER: String = "props/meshy-ks2/Tower_Small_Elven"
const SUNK: String = "town/meshy-mannish/Stone_Watchtower"
const FLAT: String = "props/meshy-mapedits/Temple_Ancient_Stone"
const ARCHED_LEAF: String = "res://assets/wallkits/mannish/door-leaf.glb"
const SQUARE_LEAF: String = "res://assets/props/meshy-openings/Door_Leaf_Planks.glb"
const ELVEN_LEAF: String = "res://assets/wallkits/elven/door-leaf.glb"
const CELL: float = 16.0

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var temple := _model(FLAT)
	_check_shape(FLAT, ELVEN_LEAF, SQUARE_LEAF)
	_free(temple)
	var tower := _model(TOWER)
	_check_front(tower)
	_check_shape(TOWER, ELVEN_LEAF, ELVEN_LEAF)
	_check_shape(TOWER, "", ARCHED_LEAF)
	_check_unframed()
	_check_line()
	_check_follows()
	_check_nothing("open", "a building that already shows a door hangs nothing")
	_check_nothing("", "no seat from the bake (an unfound way, an old pack): nothing drawn")
	_free(tower)
	var cabin := _model(HOLLOW)
	_check_no_opening()
	_free(cabin)
	var sunk := _model(SUNK)
	_check_foot(sunk)
	_free(sunk)
	end_test(0)

func _model(key: String) -> PortalIcon:
	var icon := PortalIcon.new()
	icon.space = &"space:x"
	root.add_child(icon)
	check(icon.place_model("res://assets/%s.glb" % key, CELL, CELL, CELL, 0.0, false, "x"), "the model %s loads" % key)
	return icon

func _free(node: Node) -> void:
	node.get_parent().remove_child(node)
	node.free()

func _row(seat: String, worn: String = "") -> Dictionary:
	var outer := {"room": "2", "dir": "south", "frame": "world", "wall": "course:drystone_wall",
			"window": {"at": [0.0, -12.0], "width": 1.2, "height": 2.2, "depth": 0.2}}
	if seat != "":
		outer["seat"] = seat
	var row := {"key": "1:north|2:south", "drawer": "model:space:x", "kind": "door", "states": ["closed"],
			"leaf": {"kind": "plank", "material": "timber", "size": [1.2, 2.2], "hinge": "a"},
			"faces": {"a": {"room": "1", "dir": "north", "frame": "space:x", "wall": "model:space:x",
					"window": {"at": [0.0, 0.0], "width": 1.2, "height": 2.2, "depth": 0.2}}, "b": outer}}
	if worn != "":
		row["leaf"].merge({"kind": "kit", "per_face": {"b": {"model": {"file": worn, "kit": "x", "pair": false, "size": [0.82, 3.6, 0.12]}}}}, true)
	return row

func _way(seat: String, worn: String = "") -> WayObject:
	var way: WayObject = WayObject.make(_row(seat, worn), "b")
	if way != null:
		root.add_child(way)
		way.settle()
	return way

func _face(way: WayObject) -> Dictionary:
	return TypedRead.dict(TypedRead.dict(way.row, "faces"), "b")

func _check_front(icon: PortalIcon) -> void:
	var way := _way("front")
	check(way != null, "a face seated on the front gets its way object")
	if way == null:
		return
	var opening := WaySeat.doorway(WaySeat.model_key(icon))
	check(not opening.is_empty(), "the table measures the doorway of %s" % TOWER)
	var frame: Transform3D = icon.global_transform * icon.model_seat * Transform3D(Basis(Vector3.UP, PI))
	var at := frame * Vector3(TypedRead.num(opening, "x"), TypedRead.num(opening, "sill"), TypedRead.num(opening, "z"))
	check(WayObject.seats_face(way.row, "b"), "a leaf hangs")
	check_eq(TypedRead.text(_face(way), "wall"), "model:space:x", "on the model, not in the course")
	check(way.position.distance_to(at) < 0.05, "the leaf stands in the measured doorway, at %s not %s" % [way.position, at])
	var width: float = TypedRead.num(opening, "width") * frame.basis.x.length()
	check(absf(TypedRead.num(TypedRead.dict(_face(way), "window"), "width") - width) < 0.01, "as wide as the measured opening, %.2f" % width)
	way.settle()
	check_eq(TypedRead.text(_face(way), "wall"), "model:space:x", "settling twice keeps the seat")
	check(way.position.distance_to(at) < 0.05, "settling twice keeps the place")
	_free(way)

func _check_shape(key: String, worn: String, wanted: String) -> void:
	var way := _way("front", worn)
	if way == null:
		check(false, "a face seated on %s gets its way object" % key)
		return
	var leaf := WayObject.seated_leaf(way.row, "b")
	check_eq(TypedRead.text(leaf, "kind"), "kit", "a modelled leaf in the doorway of %s" % key)
	check_eq(TypedRead.text(TypedRead.dict(leaf, "model"), "file"), wanted, "the leaf of the doorway's shape on %s, over %s" % [key, worn])
	_free(way)

func _check_unframed() -> void:
	var map := MapCatalogue.new()
	for id: String in ["1", "2"]:
		map.index_room({"room_id": id, "server_id": str(500 + int(id)), "name": "Room " + id,
				"map_position_enu": [int(id), 0, 0], "fields": {"terrain": ["FIELD"]}, "exits": {}})
	var doors := WayFixture.FakeDoors.new()
	root.add_child(doors)
	var way := _way("front")
	way.follow(map, doors, DiscoveryPolicy.of(map))
	var drawn := way.find_child("LeafPiece", true, false) as MeshInstance3D
	check(drawn != null, "the arched leaf is drawn in the doorway")
	if drawn != null:
		var record := TypedRead.dict(TypedRead.dict(TypedRead.dict_of(JsonFile.fixed("res://data/leaf_skins.json")), "models"),
				ARCHED_LEAF.trim_prefix("res://assets/").get_basename())
		@warning_ignore("integer_division")
		var kept: int = TypedRead.arr(record, "faces").size() / 3
		check_eq(_triangles(drawn.mesh), kept, "with no surround of its own: the building brings its frame")
		check(drawn.mesh.surface_get_material(0) != null, "in the leaf model's own material")
	_free(way)
	_free(doors)

func _triangles(mesh: Mesh) -> int:
	var indices: PackedInt32Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
	@warning_ignore("integer_division")
	return indices.size() / 3

func _check_line() -> void:
	var way := _way("line")
	check(way != null, "a face seated in the line gets its way object")
	if way == null:
		return
	check(WayObject.seats_face(way.row, "b"), "a leaf hangs in the line")
	check_eq(TypedRead.text(_face(way), "wall"), "course:drystone_wall", "the course keeps it")
	check(absf(way.position.z - 12.0) < 0.3, "at the window of the line, not on the model: %.2f" % way.position.z)
	_free(way)

func _check_follows() -> void:
	var row := _row("line")
	TypedRead.dict(TypedRead.dict(row, "faces"), "b")["follows"] = {"room": "3", "dir": "west"}
	var map := MapCatalogue.new()
	for id: String in ["1", "2", "3"]:
		map.index_room({"room_id": id, "server_id": str(500 + int(id)), "name": "Room " + id,
				"map_position_enu": [int(id), 0, 0], "fields": {"terrain": ["FIELD"]}, "exits": {}})
	var doors := WayFixture.FakeDoors.new()
	root.add_child(doors)
	var way: WayObject = WayObject.make(row, "b")
	root.add_child(way)
	way.follow(map, doors, DiscoveryPolicy.of(map))
	check(not way.is_open(), "the gate in the line is shut with both ways shut")
	doors.open("503", "west", true)
	check(way.is_open(), "and open with the way behind it open")
	doors.open("503", "west", false)
	doors.open("502", "south", true)
	check(way.is_open(), "and open with its own way open")
	_free(way)
	_free(doors)

func _check_nothing(seat: String, why: String) -> void:
	var way := _way(seat)
	check(way == null or not WayObject.seats_face(way.row, "b"), why)
	if way != null:
		_free(way)

func _check_no_opening() -> void:
	var way := _way("front")
	if way == null:
		check(false, "a face seated on the front waits for its model")
		return
	check_eq(TypedRead.text(_face(way), "wall"), "course:drystone_wall", "a model with its own leaf is not measured: the row stays as baked")
	check(not WayObject.seats_face(way.row, "b"), "and nothing hangs")
	_free(way)

func _check_foot(icon: PortalIcon) -> void:
	var way := _way("front")
	if way == null:
		check(false, "a face seated on %s gets its way object" % SUNK)
		return
	var sill: float = TypedRead.num(WaySeat.doorway(WaySeat.model_key(icon)), "sill") * icon.model_seat.basis.x.length()
	check(absf(way.position.y - icon.global_position.y - sill) < 0.05,
		"the sill stands %.2f over the foot of a model whose mesh reaches under it, not %.2f" % [sill, way.position.y - icon.global_position.y])
	_free(way)
