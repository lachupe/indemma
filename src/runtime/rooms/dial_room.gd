class_name DialRoom
extends DialLevel

class Batch:
	extends RefCounted
	var node: MultiMeshInstance3D
	var feet := AABB()
	var far: float = 1.0
	var starts := PackedFloat32Array()
	var base: int = 0
	var plan := Rect2()
	var share: float = 1.0
	var shown: int = -2

class Mark:
	extends RefCounted
	var holder: Node3D
	var scale := Vector3.ONE
	var end: float = 0.0
	var tall: float = 0.0
	var pieces: Array[Node] = []

var room: Node3D
var batches: Array[Batch] = []
var plan := Rect2()
var sized: bool = false
var placed: bool = false
var slot: int = -1
var landmark: Mark = null
var thinned: Array[Mark] = []

static func of(view: MapRoomView) -> DialRoom:
	if view.dial == null:
		view.dial = DialRoom.new(view)
	return view.dial

func _init(of_room: Node3D) -> void:
	room = of_room

func keep(node: MultiMeshInstance3D, far: float, feet: AABB, starts: PackedFloat32Array, base: int) -> void:
	var batch := Batch.new()
	batch.node = node
	batch.far = far
	batch.feet = feet
	batch.starts = starts
	batch.base = base
	batches.append(batch)
	level_again()

func stand(node: MultiMeshInstance3D, feet: AABB) -> void:
	for batch: Batch in batches:
		if batch.node == node:
			batch.feet = feet
			level_again()

func level_again() -> void:
	now = -1.0
	low = -INF
	placed = false

func place() -> void:
	var under: Transform3D = room.global_transform
	var live: Array[Batch] = []
	var whole := AABB()
	sized = false
	for batch: Batch in batches:
		if not is_instance_valid(batch.node):
			continue
		live.append(batch)
		var box: AABB = batch.node.transform * batch.feet
		batch.plan = DialLevels.plan_of(under * box)
		if batch.far < 1.0:
			whole = whole.merge(box) if sized else box
			sized = true
	batches = live
	plan = DialLevels.plan_of(under * whole)
	placed = true
