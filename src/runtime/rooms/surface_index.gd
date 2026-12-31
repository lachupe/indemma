class_name SurfaceIndex
extends RefCounted
const LapSpy = preload("res://tools/lap_spy.gd")

const CELL: float = Grid.SIZE
const PAD: float = 0.05
const SPARE: int = 64

var _cells: Dictionary[Vector2i, Array] = {}
var _outside: Array[WeakRef] = []
var _held: int = 0
var _living: int = 0

func add(entries: Array[WeakRef], room: Node3D) -> void:
	LapSpy.lap("surface_index:14")
	entries.append(weakref(room))
	LapSpy.lap("surface_index:15")
	if _held == entries.size() - 1 and entries.size() <= _living * 2 + SPARE:
		LapSpy.lap("surface_index:16")
		_put(entries[-1])

func at(entries: Array[WeakRef], point: Vector3) -> Array:
	LapSpy.lap("surface_index:19")
	if _held != entries.size() or _outside.any(_entered):
		LapSpy.lap("surface_index:20")
		_build(entries)
	LapSpy.lap("surface_index:21")
	return _cells.get(Vector2i(floori(point.x / CELL), floori(point.z / CELL)), [])

static func _entered(entry: WeakRef) -> bool:
	LapSpy.lap("surface_index:24")
	var room := entry.get_ref() as Node3D
	LapSpy.lap("surface_index:25")
	return room != null and room.is_inside_tree()

func _build(entries: Array[WeakRef]) -> void:
	LapSpy.lap("surface_index:28")
	for i: int in range(entries.size() - 1, -1, -1):
		LapSpy.lap("surface_index:29")
		if entries[i].get_ref() == null:
			LapSpy.lap("surface_index:30")
			entries.remove_at(i)
	LapSpy.lap("surface_index:31")
	_cells = {}
	LapSpy.lap("surface_index:32")
	_outside = []
	LapSpy.lap("surface_index:33")
	_held = 0
	LapSpy.lap("surface_index:34")
	_living = entries.size()
	LapSpy.lap("surface_index:35")
	for entry: WeakRef in entries:
		LapSpy.lap("surface_index:36")
		_put(entry)

func _put(entry: WeakRef) -> void:
	LapSpy.lap("surface_index:39")
	_held += 1
	LapSpy.lap("surface_index:40")
	if not _entered(entry):
		LapSpy.lap("surface_index:41")
		_outside.append(entry)
		LapSpy.lap("surface_index:42")
		return
	LapSpy.lap("surface_index:43")
	var place: Transform3D = (entry.get_ref() as Node3D).global_transform
	LapSpy.lap("surface_index:44")
	var low := Vector2(INF, INF)
	LapSpy.lap("surface_index:45")
	var high := Vector2(-INF, -INF)
	LapSpy.lap("surface_index:46")
	for corner: Vector3 in [Vector3(-8, 0, -8), Vector3(8, 0, -8), Vector3(8, 0, 8), Vector3(-8, 0, 8)]:
		LapSpy.lap("surface_index:47")
		var world: Vector3 = place * corner
		LapSpy.lap("surface_index:48")
		low = Vector2(minf(low.x, world.x), minf(low.y, world.z))
		LapSpy.lap("surface_index:49")
		high = Vector2(maxf(high.x, world.x), maxf(high.y, world.z))
	LapSpy.lap("surface_index:50")
	for cx: int in range(floori((low.x - PAD) / CELL), floori((high.x + PAD) / CELL) + 1):
		LapSpy.lap("surface_index:51")
		for cz: int in range(floori((low.y - PAD) / CELL), floori((high.y + PAD) / CELL) + 1):
			LapSpy.lap("surface_index:52")
			var key := Vector2i(cx, cz)
			LapSpy.lap("surface_index:53")
			if not _cells.has(key):
				LapSpy.lap("surface_index:54")
				_cells[key] = []
			LapSpy.lap("surface_index:55")
			_cells[key].append(entry)
