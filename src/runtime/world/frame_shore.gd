extends RefCounted

const ROUNDING := 0.45
const SMOOTHINGS: int = 4
const OWN_FULL: float = 0.5
const OWN_REACH: float = 1.5
const GRASS_PIGMENT := Color(0.76, 0.94, 0.65)
const TREAD_REACH: int = 3
const TREAD_EDGE: float = 0.0001

static func contour(corners: PackedFloat32Array, heights: PackedFloat32Array, kinds: PackedByteArray, waters: PackedByteArray,
		wide: int, deep: int, spacing: float, levels: Dictionary, gradients: PackedVector3Array) -> Dictionary:
	var offsets: Dictionary[int, Vector3] = {}
	var links: Dictionary[int, Array] = {}
	if levels.is_empty():
		return offsets
	for j: int in range(1, deep):
		for i: int in range(1, wide):
			var k := j * wide + i
			var round_corner: Array[int] = [k - wide - 1, k - wide, k - 1, k]
			var a := waters[round_corner[0]] != 0
			var b := waters[round_corner[1]] != 0
			var c := waters[round_corner[2]] != 0
			var d := waters[round_corner[3]] != 0
			if (a == b and b == c and c == d) or not is_nan(corners[k + j]):
				continue
			var level := -INF
			var lowest := INF
			for n: int in round_corner:
				if waters[n] != 0:
					var held: float = levels.get(waters[n], INF)
					level = maxf(level, held)
					lowest = minf(lowest, held)
			var natural := is_finite(level)
			for n: int in round_corner:
				if waters[n] == 0:
					if kinds[n] != FrameLandFile.OPEN or heights[n] < lowest or heights[n] > level + spacing * 0.5:
						natural = false
				elif kinds[n] != FrameLandFile.WATER:
					natural = false
			if not natural:
				continue
			if a == d and b == c:
				continue
			var ways: Array[Vector2i] = []
			for way: Array in [[a != b, Vector2i.UP], [c != d, Vector2i.DOWN], [a != c, Vector2i.LEFT], [b != d, Vector2i.RIGHT]]:
				if way[0]:
					ways.append(way[1])
			links[k + j] = ways
			offsets[k + j] = Vector3.ZERO
			corners[k + j] = level
			gradients[k + j] = FrameLand.gradient_of(heights[round_corner[0]], heights[round_corner[1]], heights[round_corner[2]], heights[k], spacing)
	for step: int in SMOOTHINGS:
		offsets = smoothed(offsets, links, wide + 1, spacing)
	return offsets

static func smoothed(offsets: Dictionary[int, Vector3], links: Dictionary[int, Array], across: int, spacing: float) -> Dictionary[int, Vector3]:
	var moved: Dictionary[int, Vector3] = {}
	for at: int in offsets:
		var shift: Vector3 = offsets[at] * 0.5
		for way: Vector2i in links[at]:
			var beside: Vector3 = offsets.get(at + way.y * across + way.x, Vector3.ZERO)
			shift += (beside + Vector3(way.x, 0.0, way.y) * spacing) * 0.25
		moved[at] = shift.limit_length(spacing * ROUNDING)
	return moved

static func own_ground(verts: PackedVector3Array, cols: PackedColorArray, own: Array) -> void:
	if own.is_empty():
		return
	var reach := OWN_REACH * Grid.SIZE
	var all: Rect2 = own[0][0]
	for room: Array in own:
		var plot: Rect2 = room[0]
		all = all.merge(plot)
	all = all.grow(reach)
	for i: int in range(verts.size()):
		var at := Vector2(verts[i].x, verts[i].z)
		if cols[i].a < 1.0 or not all.has_point(at):
			continue
		var nearest := reach
		var total := 0.0
		var laid := Color(0.0, 0.0, 0.0)
		for room: Array in own:
			var rect: Rect2 = room[0]
			var away := at.distance_to(at.clamp(rect.position, rect.end))
			if away >= reach:
				continue
			nearest = minf(nearest, away)
			var weight := 1.0 / ((away + 0.5) * (away + 0.5))
			var ground: Color = room[1]
			laid += ground * weight
			total += weight
		if total <= 0.0:
			continue
		laid = Color(laid.r / total / GRASS_PIGMENT.r, laid.g / total / GRASS_PIGMENT.g, laid.b / total / GRASS_PIGMENT.b)
		cols[i] = cols[i].lerp(laid, 1.0 - smoothstep(OWN_FULL * Grid.SIZE, reach, nearest))

static func falls(waters: PackedByteArray, kinds: PackedByteArray, wide: int, deep: int, levels: Dictionary) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if levels.size() < 2:
		return found
	for k: int in range(wide * deep):
		var here := waters[k]
		if not levels.has(here) or kinds[k] == FrameLandFile.ROCK:
			continue
		for step: int in [1, wide]:
			var next := k + step
			if next >= wide * deep or (step == 1 and (k + 1) % wide == 0):
				continue
			var beside := waters[next]
			if not levels.has(beside) or kinds[next] == FrameLandFile.ROCK or is_equal_approx(levels[here], levels[beside]):
				continue
			found.append({"cell": Vector2i(k % wide, floori(float(k) / wide)), "down": step != 1,
				"body": here if levels[here] > levels[beside] else beside, "from": levels[here], "to": levels[beside]})
	return found

static func treads(verts: PackedVector3Array, waters: PackedByteArray, wide: int, start: Vector2, spacing: float, bodies: Array, levels: Dictionary,
		sands := PackedInt32Array()) -> Dictionary:
	var courses: Dictionary[int, bool] = {}
	for info: Dictionary in bodies:
		if info.has("course"):
			courses[TypedRead.int_of(info, "id")] = true
	if courses.is_empty() and sands.is_empty():
		return {}
	var cells: Dictionary[Vector2i, PackedInt32Array] = {}
	for k: int in range(waters.size()):
		if not courses.has(waters[k]):
			continue
		reach_round(cells, Vector2i(k % wide, floori(float(k) / wide)))
	for k: int in sands:
		reach_round(cells, Vector2i(k % wide, floori(float(k) / wide)))
	var points := PackedVector3Array()
	var sheets := PackedFloat32Array()
	for n: int in range(0, verts.size(), 3):
		var a := (Vector2(verts[n].x, verts[n].z) - start) / spacing
		var b := (Vector2(verts[n + 1].x, verts[n + 1].z) - start) / spacing
		var c := (Vector2(verts[n + 2].x, verts[n + 2].z) - start) / spacing
		var first := Vector2i((a.min(b).min(c) + Vector2.ONE * TREAD_EDGE).floor())
		var last := Vector2i((a.max(b).max(c) - Vector2.ONE * TREAD_EDGE).floor())
		var held: int = -1
		for j: int in range(first.y, last.y + 1):
			for i: int in range(first.x, last.x + 1):
				var cell := Vector2i(i, j)
				if not cells.has(cell):
					continue
				if held < 0:
					held = sheets.size()
					var middle := Vector2i(((a + b + c) / 3.0).floor())
					points.append_array(PackedVector3Array([verts[n], verts[n + 1], verts[n + 2]]))
					sheets.append(TypedRead.num(levels, waters[middle.y * wide + middle.x], NAN))
				var among := cells[cell]
				among.append(held)
				cells[cell] = among
	return {"points": points, "sheets": sheets, "cells": cells, "start": start, "spacing": spacing}

static func reach_round(cells: Dictionary[Vector2i, PackedInt32Array], middle: Vector2i) -> void:
	for dj: int in range(-TREAD_REACH, TREAD_REACH + 1):
		for di: int in range(-TREAD_REACH, TREAD_REACH + 1):
			cells[middle + Vector2i(di, dj)] = PackedInt32Array()

static func tread_at(laid: Dictionary, at: Vector2) -> Dictionary:
	if laid.is_empty():
		return {}
	var start: Vector2 = laid["start"]
	var spacing: float = laid["spacing"]
	var cells: Dictionary[Vector2i, PackedInt32Array] = laid["cells"]
	var points: PackedVector3Array = laid["points"]
	var sheets: PackedFloat32Array = laid["sheets"]
	var found: Dictionary = {}
	var highest: float = -INF
	var cell := Vector2i(((at - start) / spacing).floor())
	if not cells.has(cell):
		return {}
	for held: int in cells[cell]:
		var a := points[held * 3]
		var b := points[held * 3 + 1]
		var c := points[held * 3 + 2]
		var ab := Vector2(b.x - a.x, b.z - a.z)
		var ac := Vector2(c.x - a.x, c.z - a.z)
		var span := ab.cross(ac)
		if is_zero_approx(span):
			continue
		var from_a := at - Vector2(a.x, a.z)
		var u := from_a.cross(ac) / span
		var v := ab.cross(from_a) / span
		if u < -TREAD_EDGE or v < -TREAD_EDGE or u + v > 1.0 + TREAD_EDGE:
			continue
		var wet := not is_nan(sheets[held])
		var y := sheets[held] if wet else a.y + u * (b.y - a.y) + v * (c.y - a.y)
		if y > highest:
			highest = y
			found = {"y": y, "wet": wet}
	return found

static func bank(verts: PackedVector3Array, norms: PackedVector3Array, cols: PackedColorArray, points: Array[Vector3],
		shades: Array[Color], center: Vector3, shade: Color, slopes: Array[Vector3]) -> void:
	var middle := (slopes[0] + slopes[1] + slopes[2] + slopes[3]).normalized()
	for i: int in 4:
		var a := points[i - 1]
		var b := points[i]
		verts.append_array(PackedVector3Array([center, a, b]))
		norms.append_array(PackedVector3Array([middle, slopes[i - 1], slopes[i]]))
		cols.append_array(PackedColorArray([shade, shades[i - 1], shades[i]]))
