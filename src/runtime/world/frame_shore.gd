extends RefCounted

const ROUNDING := 0.24

static func contour(corners: PackedFloat32Array, heights: PackedFloat32Array, kinds: PackedByteArray, waters: PackedByteArray,
		wide: int, deep: int, spacing: float, levels: Dictionary) -> Dictionary:
	var offsets := {}
	if levels.is_empty():
		return offsets
	for j: int in range(1, deep):
		for i: int in range(1, wide):
			var k := j * wide + i
			var a := waters[k - wide - 1]
			var b := waters[k - wide]
			var c := waters[k - 1]
			var d := waters[k]
			if (a == b and b == c and c == d) or not is_nan(corners[k + j]):
				continue
			var body := maxi(maxi(a, b), maxi(c, d))
			if not levels.has(body):
				continue
			var level: float = levels[body]
			var natural := true
			for n: int in [k - wide - 1, k - wide, k - 1, k]:
				if waters[n] == 0:
					if kinds[n] != FrameLandFile.OPEN or heights[n] < level or heights[n] > level + spacing * 0.5:
						natural = false
				elif waters[n] != body or kinds[n] != FrameLandFile.WATER:
					natural = false
			if not natural:
				continue
			var shift := Vector3.ZERO
			if a == d and b == c:
				continue
			if a != d and b == c:
				shift = Vector3.ONE * (1.0 if a == b else -1.0)
			elif b != c and a == d:
				shift = Vector3(1.0, 0.0, -1.0) * (1.0 if c == a else -1.0)
			shift.y = 0.0
			offsets[k + j] = shift * (spacing * ROUNDING)
			corners[k + j] = level
	return offsets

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

static func bank(verts: PackedVector3Array, norms: PackedVector3Array, cols: PackedColorArray, points: Array[Vector3],
		shades: Array[Color], center: Vector3, shade: Color) -> void:
	for i: int in 4:
		var a := points[i - 1]
		var b := points[i]
		var normal := (b - center).cross(a - center).normalized()
		verts.append_array(PackedVector3Array([center, a, b]))
		norms.append_array(PackedVector3Array([normal, normal, normal]))
		cols.append_array(PackedColorArray([shade, shades[i - 1], shades[i]]))
