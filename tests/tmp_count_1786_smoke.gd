# tier: map
# world: readonly
extends "res://tests/test_support.gd"

const BUCKET: float = 8.0
const AWAY: float = 19.65
const PITCH: float = 0.6
const BEARINGS: int = 8

var tiles: Dictionary = {}

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var map_path: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="):
			map_path = argument.trim_prefix("--map=")
	var loaded: BakedMapLoad.Loaded = open_baked_map(map_path)
	var catalogue: MapCatalogue = loaded.catalogue
	var file: TileStore = TileStore.of(catalogue)
	var counts: Dictionary = {"rooms": 0, "small": 0, "large": 0, "no_floor": 0}
	for id: String in catalogue.room_table.ids():
		if not file.frame_of.has(id):
			continue
		var field: CaveRoomField = CaveRoomField.in_shell(file, id)
		if field == null:
			counts["no_floor"] += 1
			continue
		counts["rooms"] += 1
		var frame: String = file.frame_of[id]
		var place: Vector3 = RectIndex.room_transform(catalogue.layout, id, StringName(frame), Vector3i.ZERO).origin
		var storey: int = catalogue.layout.cell_of(id).z
		var focus: Vector3 = place + Vector3(0.0, field.floor_at(0.0, 0.0) + 1.0, 0.0)
		var most: float = 0.0
		var shown: Array[String] = []
		for turn: int in BEARINGS:
			var bearing: float = TAU * turn / BEARINGS
			var forward := Vector3(sin(bearing), 0.0, -cos(bearing))
			var eye: Vector3 = focus - forward * cos(PITCH) * AWAY + Vector3.UP * sin(PITCH) * AWAY
			var area: float = left_over(file, frame, storey, eye, focus)
			most = maxf(most, area)
			shown.append("%.2f" % area)
		counts["small"] += int(most >= 0.05)
		counts["large"] += int(most >= 0.5)
		if id == "109697" or id == "111849" or int(counts["rooms"]) <= 3:
			print("room %s place %s floor %.2f areas %s" % [id, str(place), focus.y - 1.0, str(shown)])
			check(false, "room %s place %s floor %.2f areas by bearing from north %s" % [id, str(place), focus.y - 1.0, str(shown)])
	check(false, "COUNT %s" % str(counts))
	end_test(0)

func walls_of(file: TileStore, frame: String, storey: int, cell: String) -> Dictionary:
	var key: String = "%s|%d|%s" % [frame, storey, cell]
	if tiles.has(key):
		return tiles[key]
	var out: Dictionary = {}
	var cells: Dictionary = (file.frames[frame]["storeys"] as Dictionary).get(str(storey), {})
	if cells.has(cell):
		for one: Array in CaveShellMeshes.batches_of(file, cells[cell]):
			if int(one[0]) != CaveShellMeshes.WALLS:
				continue
			var points: PackedVector3Array = one[1][Mesh.ARRAY_VERTEX]
			var index: PackedInt32Array = one[1][Mesh.ARRAY_INDEX]
			for first: int in range(0, index.size(), 3):
				var a: Vector3 = points[index[first]]
				var b: Vector3 = points[index[first + 1]]
				var c: Vector3 = points[index[first + 2]]
				var mid: Vector3 = (a + b + c) / 3.0 + Vector3(0.0, storey * Grid.LEVEL_HEIGHT, 0.0)
				var cross: Vector3 = (c - a).cross(b - a)
				var bucket := Vector2i(floori(mid.x / BUCKET), floori(mid.z / BUCKET))
				if not out.has(bucket):
					out[bucket] = PackedVector3Array()
				var held: PackedVector3Array = out[bucket]
				held.append(mid)
				held.append(cross)
				out[bucket] = held
	tiles[key] = out
	return out

func left_over(file: TileStore, frame: String, storey: int, eye: Vector3, focus: Vector3) -> float:
	var line: Vector3 = focus - eye
	var length: float = line.length()
	var axis: Vector3 = line / length
	var radius: float = SightCone.Cave.RADIUS
	var low := Vector2(minf(eye.x, focus.x) - radius, minf(eye.z, focus.z) - radius)
	var high := Vector2(maxf(eye.x, focus.x) + radius, maxf(eye.z, focus.z) + radius)
	var area: float = 0.0
	for bx: int in range(floori(low.x / BUCKET), floori(high.x / BUCKET) + 1):
		for bz: int in range(floori(low.y / BUCKET), floori(high.y / BUCKET) + 1):
			var cell: String = "%d,%d" % [floori((bx + 0.5) * BUCKET / file.tile), floori((bz + 0.5) * BUCKET / file.tile)]
			var held: PackedVector3Array = walls_of(file, frame, storey, cell).get(Vector2i(bx, bz), PackedVector3Array())
			for at: int in range(0, held.size(), 2):
				var mid: Vector3 = held[at]
				var from: Vector3 = mid - eye
				var along: float = from.dot(axis)
				if along <= 0.0 or along >= length:
					continue
				if (from - axis * along).length() > 0.72 * radius * (0.2 + 0.8 * along / length):
					continue
				var cross: Vector3 = held[at + 1]
				if cross.dot(from) >= 0.0 or cross.x * from.x + cross.z * from.z <= 0.0:
					continue
				area += cross.length() * 0.5
	return area
