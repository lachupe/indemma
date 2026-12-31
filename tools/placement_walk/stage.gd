extends Node3D

const _Study = preload("res://tools/placement_walk/study.gd")
const _Floor = preload("res://tools/placement_walk/floor.gdshader")

const GREYS: Array[Color] = [Color(0.42, 0.42, 0.40), Color(0.36, 0.37, 0.38), Color(0.46, 0.44, 0.40), Color(0.39, 0.40, 0.36)]
const RIM := Color(0.12, 0.10, 0.09)
const COLOURS: Dictionary[String, Color] = {
	"proposed": Color(0.24, 0.45, 0.68),
	"paper": Color(0.72, 0.52, 0.20),
	"step": Color(0.50, 0.38, 0.62),
	"broken": Color(0.70, 0.18, 0.15),
}
const BEND: float = 45.0
const SLAB: float = 0.3
const RIM_HIGH: float = 0.35
const RIM_WIDE: float = 0.15
const OVER_ROOM: float = 0.02

class Sheet:
	var points: PackedVector3Array = []
	var normals: PackedVector3Array = []
	var colours: PackedColorArray = []

	func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, colour: Color) -> void:
		var normal: Vector3 = (c - a).cross(b - a).normalized()
		var corners: PackedVector3Array = [a, b, c, a, c, d]
		if normal.y < 0.0:
			normal = -normal
			corners.reverse()
		for point: Vector3 in corners:
			points.append(point)
			normals.append(normal)
			colours.append(colour)

	func box(low: Vector3, high: Vector3, colour: Color) -> void:
		var a := Vector3(low.x, high.y, low.z)
		var b := Vector3(high.x, high.y, low.z)
		var c := high
		var d := Vector3(low.x, high.y, high.z)
		quad(a, b, c, d, colour)
		var down := Vector3.UP * (low.y - high.y)
		var ring: PackedVector3Array = [a, b, c, d]
		for k: int in 4:
			var next: Vector3 = ring[(k + 1) % 4]
			quad(ring[k], next, next + down, ring[k] + down, colour.darkened(0.35))

	func node(material: Material) -> MeshInstance3D:
		var shown := MeshInstance3D.new()
		if points.is_empty():
			return shown
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colours
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		shown.mesh = mesh
		shown.material_override = material
		return shown

var study: _Study
var material := MaterialLibrary.fresh()
var _routes: Array[MeshInstance3D] = []
var _closures: Array[MeshInstance3D] = []

func build(from: _Study) -> void:
	study = from
	material.shader = _Floor
	var floors := Sheet.new()
	for id: String in study.rooms:
		var room: _Study.Room = study.rooms[id]
		var colour: Color = GREYS[absi(id.hash()) % GREYS.size()]
		for rect: Rect2 in room.floors:
			floors.box(Vector3(rect.position.x, room.level - SLAB, rect.position.y), Vector3(rect.end.x, room.level, rect.end.y), colour)
		for edge: PackedVector3Array in room.edges:
			_rim(floors, edge)
	add_child(floors.node(material))
	for route: _Study.Route in study.routes:
		_routes.append(_route(route))
		add_child(_routes[-1])
	for closure: _Study.Closure in study.closures:
		var sheet := Sheet.new()
		var level: float = study.rooms[closure.room].level
		for edge: PackedVector3Array in closure.edges:
			_rim(sheet, edge)
		for rect: Rect2 in closure.lid:
			sheet.box(Vector3(rect.position.x, level - SLAB, rect.position.y), Vector3(rect.end.x, level, rect.end.y), GREYS[absi(closure.room.hash()) % GREYS.size()])
		_closures.append(sheet.node(material))
		add_child(_closures[-1])

func look_from(feet: Vector3) -> void:
	material.set_shader_parameter(&"feet", feet)

func show_known(unknown: Callable, here: String, walking: bool) -> void:
	for k: int in _closures.size():
		var closure: _Study.Closure = study.closures[k]
		_closures[k].visible = not _way_seen(closure.room, closure.other, unknown, here) and not (walking and not _closures[k].visible)
	for k: int in _routes.size():
		var ends: PackedStringArray = study.routes[k].ends
		_routes[k].visible = _way_seen(ends[0], ends[1], unknown, here) or (walking and _routes[k].visible)

func _way_seen(a: String, b: String, unknown: Callable, here: String) -> bool:
	if here == a or here == b:
		return _way_known(here, b if here == a else a, unknown)
	return _way_known(a, b, unknown) and _way_known(b, a, unknown)

func _way_known(from: String, to: String, unknown: Callable) -> bool:
	var ways: Array[_Study.Link] = study.drawn_between(from, to)
	if ways.is_empty():
		ways = study.drawn_between(to, from)
	return ways.any(func(link: _Study.Link) -> bool: return not TypedRead.flag_of(unknown.call(link.from, link.way)))

func road_shown(index: int) -> bool:
	return _routes[index].visible

func closed(index: int) -> bool:
	return _closures[index].visible

func _rim(sheet: Sheet, edge: PackedVector3Array) -> void:
	var low: Vector3 = edge[0].min(edge[1]) - Vector3(RIM_WIDE, 0.0, RIM_WIDE) * 0.5
	var high: Vector3 = edge[0].max(edge[1]) + Vector3(RIM_WIDE, 0.0, RIM_WIDE) * 0.5
	sheet.box(low, high + Vector3.UP * RIM_HIGH, RIM)

func _route(route: _Study.Route) -> MeshInstance3D:
	var sheet := Sheet.new()
	var colour: Color = COLOURS["broken"] if not route.broken.is_empty() else COLOURS[route.kind]
	for k: int in route.strips.size():
		_strip(sheet, route.strips[k], route.halves[k], colour)
	return sheet.node(material)

func _strip(sheet: Sheet, line: PackedVector3Array, halves: PackedFloat32Array, colour: Color) -> void:
	var lift := Vector3.UP * OVER_ROOM
	for k: int in line.size() - 1:
		var ahead := Vector3(line[k + 1].x - line[k].x, 0.0, line[k + 1].z - line[k].z).normalized()
		if ahead == Vector3.ZERO:
			continue
		var from: Vector3 = _side(line, k, ahead) * halves[k]
		var to: Vector3 = _side(line, k + 1, ahead) * halves[k + 1]
		var a: Vector3 = line[k] - from + lift
		var b: Vector3 = line[k + 1] - to + lift
		var c: Vector3 = line[k + 1] + to + lift
		var d: Vector3 = line[k] + from + lift
		sheet.quad(a, b, c, d, colour)
		var down := Vector3.DOWN * SLAB
		sheet.quad(a, b, b + down, a + down, colour.darkened(0.35))
		sheet.quad(d, c, c + down, d + down, colour.darkened(0.35))
	for k: int in range(1, line.size() - 1):
		if _turn(line, k) > BEND:
			_disc(sheet, line[k] + lift, halves[k], colour)

static func _turn(line: PackedVector3Array, k: int) -> float:
	var into := Vector2(line[k].x - line[k - 1].x, line[k].z - line[k - 1].z)
	var out := Vector2(line[k + 1].x - line[k].x, line[k + 1].z - line[k].z)
	return 0.0 if into.is_zero_approx() or out.is_zero_approx() else absf(rad_to_deg(into.angle_to(out)))

static func _side(line: PackedVector3Array, k: int, ahead: Vector3) -> Vector3:
	var own := Vector3(-ahead.z, 0.0, ahead.x)
	if k == 0 or k == line.size() - 1 or _turn(line, k) > BEND:
		return own
	var into := Vector3(line[k].x - line[k - 1].x, 0.0, line[k].z - line[k - 1].z).normalized()
	var out := Vector3(line[k + 1].x - line[k].x, 0.0, line[k + 1].z - line[k].z).normalized()
	if into == Vector3.ZERO or out == Vector3.ZERO:
		return own
	var middle: Vector3 = (into + out).normalized()
	var side := Vector3(-middle.z, 0.0, middle.x)
	return side / maxf(side.dot(own), 0.5)

func _disc(sheet: Sheet, middle: Vector3, radius: float, colour: Color) -> void:
	const SIDES := 16
	for k: int in range(0, SIDES, 2):
		var turns: Array[Vector3] = []
		for step: int in 3:
			turns.append(middle + Vector3.RIGHT.rotated(Vector3.UP, TAU * (k + step) / SIDES) * radius)
		sheet.quad(middle, turns[0], turns[1], turns[2], colour)
