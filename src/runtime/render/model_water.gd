extends RefCounted

const FALL_SHADER: Shader = preload("res://src/runtime/world/shaders/fountain_fall.gdshader")

const SIDES := 32
const ROWS := 8
const GRAVITY := 9.8
const THREADS: Array[Vector3] = [Vector3(0.0, 0.6, 1.0), Vector3(-0.85, 0.32, 0.93), Vector3(0.8, 0.38, 0.88), Vector3(0.3, 0.24, 0.8)]
const SPLASH := 1.5
const FALL_LAST := 1.0
const TURN_ROWS := 32
const POOL_LOOK: Dictionary = {"wave_gain": Vector2(0.09, 0.06), "caustics": 0.2}
const STILL_LOOK: Dictionary = {"wave_gain": Vector2.ZERO, "tint": Vector3(0.035, 0.055, 0.07), "stillness": 1.0}


static func fill(model: Node3D, key: String, water: Dictionary) -> void:
	var shapes := MaterialLibrary.shapes()
	var pools := TypedRead.arr(water, "pools")
	var falls := TypedRead.arr(water, "falls")
	var swirls := TypedRead.arr(water, "swirls")
	if not pools.is_empty():
		var sheet := laid(model, "Pools", shapes.built("model_pools|" + key, pools_mesh.bind(pools)))
		var look := WaterShaders.BODY_LOOK.merged(STILL_LOOK if TypedRead.flag(water, "still") else POOL_LOOK)
		look.merge(own_look(water), true)
		WaterShaders.bind_surface(sheet, MaterialLibrary.shaded_with(WaterShaders.surface_shader(), look))
	if not falls.is_empty():
		running(model, "Falls", shapes.built("model_falls|" + key, falls_mesh.bind(falls)))
	if not swirls.is_empty():
		running(model, "Swirls", shapes.built("model_swirls|" + key, swirls_mesh.bind(swirls)))


static func running(model: Node3D, name: String, mesh: Mesh) -> void:
	var sheet := laid(model, name, mesh)
	sheet.material_override = MaterialLibrary.shaded(FALL_SHADER)
	sheet.sorting_offset = FALL_LAST


static func own_look(water: Dictionary) -> Dictionary:
	var look: Dictionary = {"body": 0.0} if TypedRead.flag(water, "clear") else {}
	var tint := TypedRead.arr(water, "tint")
	if tint.size() == 3:
		look["tint"] = Vector3(TypedRead.num_of(tint[0]), TypedRead.num_of(tint[1]), TypedRead.num_of(tint[2]))
	return look


static func laid(model: Node3D, name: String, mesh: Mesh) -> MeshInstance3D:
	var sheet := MeshInstance3D.new()
	sheet.name = name
	sheet.mesh = mesh
	sheet.set_meta(&"decorative", true)
	model.add_child(sheet)
	return sheet


static func pools_mesh(pools: Array) -> Mesh:
	var faces := PackedVector3Array()
	for value: Variant in pools:
		var pool := TypedRead.arr_of(value)
		var level := Vector3.UP * TypedRead.num_of(pool[0])
		var radius := TypedRead.num_of(pool[1])
		for side: int in SIDES:
			faces.append_array(PackedVector3Array([level, level + spoke(side) * radius, level + spoke(side + 1) * radius]))
	return WaterShaders.level_sheet(faces)


static func spoke(side: int) -> Vector3:
	return Vector3.RIGHT.rotated(Vector3.UP, -TAU * side / SIDES)


static func falls_mesh(falls: Array) -> Mesh:
	var water := FallingWater.new()
	for value: Variant in falls:
		var fall := TypedRead.arr_of(value)
		var lip := Vector2(TypedRead.num_of(fall[0]), TypedRead.num_of(fall[1]))
		var foot := Vector2(TypedRead.num_of(fall[2]), TypedRead.num_of(fall[3]))
		var strands := roundi(TypedRead.num_of(fall[4]))
		for strand: int in strands:
			water.pour(TAU * (strand + 0.5) / strands, lip, foot, TypedRead.num_of(fall[5]))
	return water.mesh()


static func swirls_mesh(swirls: Array) -> Mesh:
	var water := FallingWater.new()
	for value: Variant in swirls:
		var swirl := TypedRead.arr_of(value)
		var top := Vector2(TypedRead.num_of(swirl[0]), TypedRead.num_of(swirl[1]))
		var foot := Vector2(TypedRead.num_of(swirl[2]), TypedRead.num_of(swirl[3]))
		var strands := roundi(TypedRead.num_of(swirl[5]))
		for strand: int in strands:
			water.wind(TAU * strand / strands, top, foot, TypedRead.num_of(swirl[4]), TypedRead.num_of(swirl[6]))
	return water.mesh()


class FallingWater:
	var points := PackedVector3Array()
	var ways := PackedVector3Array()
	var marks := PackedColorArray()
	var spots := PackedVector2Array()
	var sizes := PackedVector2Array()
	var order := PackedInt32Array()

	func pour(turn: float, lip: Vector2, foot: Vector2, half: float) -> void:
		var out := Vector3.RIGHT.rotated(Vector3.UP, turn)
		var aside := out.cross(Vector3.UP)
		for thread: Vector3 in THREADS:
			var start := out * lip.y + aside * (thread.x * half) + Vector3.UP * lip.x
			var reach := (foot.y - lip.y) * thread.z
			fall(start, out * reach, lip.x - foot.x, half * thread.y)
		splash(out * foot.y + Vector3.UP * (foot.x + SurfaceRank.STEP), half * SPLASH)

	func varied() -> float:
		return fposmod(points.size() * 0.618034, 1.0)

	func fall(start: Vector3, reach: Vector3, drop: float, half: float) -> void:
		var first := points.size()
		var mark := Color(varied(), 0.0, 0.0)
		var size := Vector2(half, sqrt(2.0 * drop / GRAVITY))
		for row: int in ROWS + 1:
			var fallen := float(row) / ROWS
			var at := start + reach * fallen + Vector3.DOWN * (drop * fallen * fallen)
			var way := (reach + Vector3.DOWN * (2.0 * drop * fallen)).normalized() if row > 0 or not reach.is_zero_approx() else Vector3.DOWN
			for side: float in [-1.0, 1.0]:
				add(at, way, mark, Vector2(side, fallen), size)
		strip(first, ROWS)

	func wind(turn: float, top: Vector2, foot: Vector2, turns: float, half: float) -> void:
		var first := points.size()
		var rows := ceili(TURN_ROWS * turns)
		var line := PackedVector3Array()
		var length := 0.0
		for row: int in rows + 1:
			var share := float(row) / rows
			var gone := share * (1.0 + share) / 2.0
			line.append(Vector3.RIGHT.rotated(Vector3.UP, turn + TAU * turns * gone) * lerpf(top.y, foot.y, gone) + Vector3.UP * lerpf(top.x, foot.x, gone))
			length += line[row].distance_to(line[maxi(row - 1, 0)])
		var mark := Color(varied(), 0.0, 0.0)
		var size := Vector2(half, length * sqrt(2.0 / (GRAVITY * (top.x - foot.x))))
		for row: int in rows + 1:
			var way := (line[mini(row + 1, rows)] - line[maxi(row - 1, 0)]).normalized()
			for side: float in [-1.0, 1.0]:
				add(line[row], way, mark, Vector2(side, float(row) / rows), size)
		strip(first, rows)

	func strip(first: int, rows: int) -> void:
		for row: int in rows:
			quad(first + row * 2, first + row * 2 + 1, first + row * 2 + 3, first + row * 2 + 2)

	func splash(middle: Vector3, half: float) -> void:
		var first := points.size()
		var mark := Color(varied(), 1.0, 0.0)
		for corner: Vector2 in [Vector2(-1.0, -1.0), Vector2(1.0, -1.0), Vector2(1.0, 1.0), Vector2(-1.0, 1.0)]:
			add(middle + Vector3(corner.x, 0.0, corner.y) * half, Vector3.UP, mark, corner, Vector2(half, 0.0))
		quad(first, first + 1, first + 2, first + 3)

	func add(at: Vector3, way: Vector3, mark: Color, spot: Vector2, size: Vector2) -> void:
		points.append(at)
		ways.append(way)
		marks.append(mark)
		spots.append(spot)
		sizes.append(size)

	func quad(a: int, b: int, c: int, d: int) -> void:
		order.append_array(PackedInt32Array([a, b, c, a, c, d]))

	func mesh() -> Mesh:
		var surface: Array = []
		surface.resize(Mesh.ARRAY_MAX)
		surface[Mesh.ARRAY_VERTEX] = points
		surface[Mesh.ARRAY_NORMAL] = ways
		surface[Mesh.ARRAY_COLOR] = marks
		surface[Mesh.ARRAY_TEX_UV] = spots
		surface[Mesh.ARRAY_TEX_UV2] = sizes
		surface[Mesh.ARRAY_INDEX] = order
		var made := ArrayMesh.new()
		GpuReadback.add_held(made, Mesh.PRIMITIVE_TRIANGLES, surface)
		return made


static func warm_drawn() -> Array[Dictionary]:
	var drawn: Array[Dictionary] = []
	for still: bool in [false, true]:
		var model := MeshInstance3D.new()
		fill(model, "warm", {"still": still, "pools": [[0.0, 1.0]], "falls": [[1.0, 0.5, 0.0, 0.8, 1, 0.1]], "swirls": [[1.0, 0.5, 0.0, 0.1, 1.0, 1, 0.1]]})
		drawn.append({"piece": model})
	return drawn
