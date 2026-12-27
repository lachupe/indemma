# tier: fast
extends "res://tests/test_support.gd"

const HOUSE: String = "props/meshy-houses/Small_Cabin"
const TOWER: String = "town/meshy-mannish/Stone_Watchtower"
const SEAT: Dictionary = {"kind": "field_gate", "material": "timber", "size": [1.2, 1.4]}
const CELL: float = 16.0

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var house := _model(HOUSE)
	_nothing(_way(house, HOUSE, 0.0, SEAT, "none"), "case 1: the model's own leaf stands on that face, no second leaf")
	_free(house)
	var tower := _model(TOWER)
	_on_model(_way(tower, TOWER, 0.25 * CELL, {}, "course:forest_edge"), tower, TOWER, 0.25 * CELL, "case 2: the model's doorway within half a cell")
	_on_model(_way(tower, TOWER, -0.25 * CELL, {}, "none"), tower, TOWER, -0.25 * CELL, "case 3m: a model front before the edge")
	_on_edge(_way(tower, TOWER, 0.75 * CELL, SEAT, "course:drystone_wall"), tower, TOWER, 0.75 * CELL, "case 3c: the model stands back, the course takes the gate")
	_nothing(_way(tower, TOWER, 0.75 * CELL, {}, "model:space:x"), "case 3m far: no wall at the edge and the model too far")
	_check_unfound()
	_free(tower)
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

func _front(icon: PortalIcon, key: String) -> float:
	var stands := TypedRead.dict(TypedRead.dict(OverlaySchema.plain_designs(), key), "stands")
	check(stands.has("front"), "the table says where the front of %s stands" % key)
	return (icon.global_transform * icon.model_seat * (Basis(Vector3.UP, PI) * Vector3(0.0, 0.0, TypedRead.num(stands, "front")))).z

func _row(window_z: float, seat: Variant, wall: String) -> Dictionary:
	var outer := {"room": "2", "dir": "south", "frame": "world", "wall": wall,
			"window": {"at": [0.0, -window_z], "width": 1.2, "height": 2.2, "depth": 0.2}}
	if seat != null:
		outer["seat"] = seat
	return {"key": "1:north|2:south", "drawer": "model:space:x", "kind": "door", "states": ["closed"],
			"leaf": {"kind": "plank", "material": "timber", "size": [1.2, 2.2], "hinge": "a"},
			"faces": {"a": {"room": "1", "dir": "north", "frame": "space:x", "wall": "model:space:x",
					"window": {"at": [0.0, 0.0], "width": 1.2, "height": 2.2, "depth": 0.2}}, "b": outer}}

func _way(icon: PortalIcon, key: String, behind: float, seat: Variant, wall: String) -> WayObject:
	var way: WayObject = WayObject.make(_row(_front(icon, key) - behind, seat, wall), "b")
	check(way != null, "a face with a seat gets its way object")
	if way == null:
		return null
	root.add_child(way)
	way.settle()
	return way

func _face(way: WayObject) -> Dictionary:
	return TypedRead.dict(TypedRead.dict(way.row, "faces"), "b")

func _nothing(way: WayObject, why: String) -> void:
	if way == null:
		return
	check(not WayObject.seats_face(way.row, "b"), why)
	_free(way)

func _on_model(way: WayObject, icon: PortalIcon, key: String, _behind: float, why: String) -> void:
	if way == null:
		return
	check(WayObject.seats_face(way.row, "b"), why + ": a leaf hangs")
	check_eq(TypedRead.text(_face(way), "wall"), "model:space:x", why + ": on the model")
	check(absf(way.position.z - (_front(icon, key) - WayObject.LEAF_DEPTH)) < 0.05, why + ": the leaf stands before the model's surface, at %.2f" % way.position.z)
	check_eq(WayObject.seated_leaf(way.row, "b")["kind"], "plank", why + ": the way's own leaf")
	_free(way)

func _on_edge(way: WayObject, icon: PortalIcon, key: String, behind: float, why: String) -> void:
	if way == null:
		return
	check(WayObject.seats_face(way.row, "b"), why + ": a leaf hangs")
	check(TypedRead.text(_face(way), "wall").begins_with("course:"), why + ": in the course")
	check(absf(way.position.z - (_front(icon, key) - behind)) < 0.05, why + ": the leaf stays at the edge")
	check_eq(WayObject.seated_leaf(way.row, "b")["kind"], "field_gate", why + ": the course's own gate")
	_free(way)

func _check_unfound() -> void:
	check(WayObject.make(_row(-12.0, null, "none"), "b") == null, "no seat from the bake (an unfound way, an old pack): nothing drawn")
