class_name SurfaceIndex
extends RefCounted

const CELL: float = Grid.SIZE
const PAD: float = 0.05
const SPARE: int = 64

var _cells: Dictionary[Vector2i, Array] = {}
var _outside: Array[WeakRef] = []
var _held: int = 0
var _living: int = 0

func add(entries: Array[WeakRef], room: Node3D) -> void:
	entries.append(weakref(room))
	if _held == entries.size() - 1 and entries.size() <= _living * 2 + SPARE:
		_put(entries[-1])

func at(entries: Array[WeakRef], point: Vector3) -> Array:
	if _held != entries.size() or _outside.any(_entered):
		_build(entries)
	return _cells.get(Vector2i(floori(point.x / CELL), floori(point.z / CELL)), [])

static func _entered(entry: WeakRef) -> bool:
	var room := entry.get_ref() as Node3D
	return room != null and room.is_inside_tree()

func _build(entries: Array[WeakRef]) -> void:
	for i: int in range(entries.size() - 1, -1, -1):
		if entries[i].get_ref() == null:
			entries.remove_at(i)
	_cells = {}
	_outside = []
	_held = 0
	_living = entries.size()
	for entry: WeakRef in entries:
		_put(entry)

func _put(entry: WeakRef) -> void:
	_held += 1
	if not _entered(entry):
		_outside.append(entry)
		return
	var place: Transform3D = (entry.get_ref() as Node3D).global_transform
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	for corner: Vector3 in [Vector3(-8, 0, -8), Vector3(8, 0, -8), Vector3(8, 0, 8), Vector3(-8, 0, 8)]:
		var world: Vector3 = place * corner
		low = Vector2(minf(low.x, world.x), minf(low.y, world.z))
		high = Vector2(maxf(high.x, world.x), maxf(high.y, world.z))
	for cx: int in range(floori((low.x - PAD) / CELL), floori((high.x + PAD) / CELL) + 1):
		for cz: int in range(floori((low.y - PAD) / CELL), floori((high.y + PAD) / CELL) + 1):
			var key := Vector2i(cx, cz)
			if not _cells.has(key):
				_cells[key] = []
			_cells[key].append(entry)
