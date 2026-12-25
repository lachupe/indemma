# tier: fast
extends "res://tests/test_support.gd"

const FIELD = NatureMeshes.FieldFoliage
const CELLS: int = 160
const DARKEST: float = 0.85
const BRIGHTEST: float = 1.15
const SUN: Vector3 = Vector3(0.35, 0.85, 0.4)
const AMBIENT: float = 0.45
const PITCHES: Array[float] = [0.45, 0.85, 1.25]
const TURNS: int = 4

var failed: bool = false

func run() -> void:
	var models: Dictionary = {FIELD.THICKET_FILE: Vector3(3.86, 1.4, 1.9), FIELD.THICKET_OPEN_FILE: Vector3(3.13, 1.8, 2.2),
		FIELD.TUSSOCK_FILE: Vector3(0.6, 0.5, 0.6), FIELD.LARGE_TUFT_FILE: Vector3(1.0, 0.8, 1.0)}
	for file: String in FIELD.BUSH_FILES:
		models[file] = Vector3(1.6, 1.1, 1.5)
	for file: String in models:
		var box := BoxMesh.new()
		box.size = models[file]
		var built: Dictionary = FIELD.levels(file, box, {"path": "res://" + file})
		var near: float = brightness(built["near"], box.size)
		for level: String in ["mid", "far"]:
			var ratio: float = brightness(built[level], box.size) / near
			print("%s %s shows %.3f of the near level" % [file, level, ratio])
			check(ratio > DARKEST and ratio < BRIGHTEST, "the %s level of %s is as bright as the near one: %.3f" % [level, file, ratio])
	end_test(1 if failed else 0)

func brightness(arrays: Array, size: Vector3) -> float:
	var total: float = 0.0
	var count: int = 0
	for pitch: float in PITCHES:
		for turn: int in range(TURNS):
			var yaw: float = TAU * (float(turn) + 0.13) / float(TURNS)
			var seen: PackedFloat32Array = picture(arrays, size, yaw, pitch)
			total += seen[0]
			count += int(seen[1])
	return Color(total / float(count), 0.0, 0.0).linear_to_srgb().r

func picture(arrays: Array, size: Vector3, yaw: float, pitch: float) -> PackedFloat32Array:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var back := Vector3(cos(pitch) * sin(yaw), sin(pitch), cos(pitch) * cos(yaw))
	var right: Vector3 = Vector3.UP.cross(back).normalized()
	var up: Vector3 = back.cross(right)
	var scale: float = float(CELLS) / (size.length() * 1.1)
	var places := PackedVector3Array()
	var shades := PackedFloat32Array()
	for i: int in range(points.size()):
		places.append(Vector3(points[i].dot(right) * scale + CELLS * 0.5, points[i].dot(up) * scale + CELLS * 0.5, points[i].dot(back)))
		var lit: float = AMBIENT + (1.0 - AMBIENT) * maxf(normals[i].dot(SUN.normalized()), 0.0)
		shades.append(colours[i].srgb_to_linear().get_luminance() * lit)
	var depth := PackedFloat32Array()
	depth.resize(CELLS * CELLS)
	depth.fill(-INF)
	var shown := PackedFloat32Array()
	shown.resize(CELLS * CELLS)
	for t: int in range(0, indices.size(), 3):
		var i: int = indices[t]
		var j: int = indices[t + 1]
		var k: int = indices[t + 2]
		if (points[k] - points[i]).cross(points[j] - points[i]).dot(back) <= 0.0:
			continue
		var a: Vector3 = places[i]
		var b: Vector3 = places[j]
		var c: Vector3 = places[k]
		var area: float = (b.x - a.x) * (c.y - a.y) - (c.x - a.x) * (b.y - a.y)
		if absf(area) < 0.000001:
			continue
		for y: int in range(maxi(int(minf(a.y, minf(b.y, c.y))), 0), mini(int(maxf(a.y, maxf(b.y, c.y))) + 1, CELLS)):
			for x: int in range(maxi(int(minf(a.x, minf(b.x, c.x))), 0), mini(int(maxf(a.x, maxf(b.x, c.x))) + 1, CELLS)):
				var u: float = ((b.x - x - 0.5) * (c.y - y - 0.5) - (c.x - x - 0.5) * (b.y - y - 0.5)) / area
				var v: float = ((c.x - x - 0.5) * (a.y - y - 0.5) - (a.x - x - 0.5) * (c.y - y - 0.5)) / area
				var w: float = 1.0 - u - v
				if u < 0.0 or v < 0.0 or w < 0.0:
					continue
				var z: float = u * a.z + v * b.z + w * c.z
				var cell: int = y * CELLS + x
				if z > depth[cell]:
					depth[cell] = z
					shown[cell] = u * shades[i] + v * shades[j] + w * shades[k]
	var total: float = 0.0
	var count: int = 0
	for cell: int in range(CELLS * CELLS):
		if depth[cell] > -INF:
			total += shown[cell]
			count += 1
	return PackedFloat32Array([total, count])
