extends RefCounted

const THICKET_FILE := "Thicket_Forest_Edge_Dense.glb"
const THICKET_OPEN_FILE := "Thicket_Forest_Edge_Open.glb"
const DARK_THICKET_FILE := "Forest_Edge_Thicket_Dark.glb"
const THORN_WALL_FILE := "Barrier_Thorn_Hedge.glb"
const DENSE_FILES: Array[String] = [THICKET_FILE, DARK_THICKET_FILE, THORN_WALL_FILE]
const DOUBLE_FILE := "Rustic_Bush_Double.glb"
const CORE_RECESS := Vector3(0.82, 0.94, 0.82)
const INNER_DEPTH := Vector2(0.76, 0.90)
const CARD_ASPECT := 0.69
const CARD_ROOT_SHADE := 0.12

class Sprays:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colours := PackedColorArray()
	var uv := PackedVector2Array()
	var indices := PackedInt32Array()
	var core_count := 0

	func row(center: Vector3, across: Vector3, normal: Vector3, tint: Color, tile: int, t: float) -> void:
		var first := points.size()
		var origin := Vector2(49 + 512 * (tile % 2), 12 + 512 * (tile >> 1))
		for sign_: float in [-1.0, 1.0]:
			points.append(center + across * sign_ * 0.5)
			normals.append((normal + across.normalized() * 0.23 * sign_).normalized())
			colours.append(tint)
			uv.append((origin + Vector2(229 + 228 * sign_, 485 - 484 * t)) / 1024.0)
		if t > 0.0:
			indices.append_array(PackedInt32Array([first - 2, first - 1, first, first, first - 1, first + 1]))

	func solid(point: Vector3, normal: Vector3, tint: Color) -> void:
		points.append(point)
		normals.append(normal)
		colours.append(tint)
		uv.append(Vector2(-1.0, -1.0))

	func tuck(first: int, box: AABB) -> void:
		var low := points[first]
		var high := low
		for i: int in range(first + 1, points.size()):
			low = low.min(points[i])
			high = high.max(points[i])
		var ratio := (high - low) / box.size
		var scale := 1.0 / maxf(1.0, maxf(ratio.x, maxf(ratio.y, ratio.z)))
		var origin := low.max(box.position).min(box.end - (high - low) * scale)
		for i: int in range(first, points.size()):
			points[i] = origin + (points[i] - low) * scale

	func arrays(box: AABB) -> Array:
		var data := Array()
		data.resize(Mesh.ARRAY_MAX)
		var bounds := AABB(points[0], Vector3.ZERO)
		for point: Vector3 in points:
			bounds = bounds.expand(point)
		var scale := box.size / bounds.size
		for i: int in points.size():
			points[i] = box.position + (points[i] - bounds.position) * scale
		if core_count > 0:
			var average := 0.0
			for i: int in range(core_count, colours.size()):
				average += colours[i].g
			average /= float(colours.size() - core_count)
			var uv2 := PackedVector2Array()
			uv2.resize(points.size())
			for i: int in core_count:
				var p := (points[i] - box.position) / box.size.y
				uv[i] = Vector2(-2.0, p.y)
				uv2[i] = Vector2(p.x, p.z)
				colours[i] = Color(average, average, average)
			data[Mesh.ARRAY_TEX_UV2] = uv2
		data[Mesh.ARRAY_VERTEX] = points
		data[Mesh.ARRAY_NORMAL] = normals
		data[Mesh.ARRAY_COLOR] = colours
		data[Mesh.ARRAY_TEX_UV] = uv
		data[Mesh.ARRAY_INDEX] = indices
		return data

class Leaves:
	var centers := PackedVector3Array()
	var axes := PackedVector3Array()
	var spans := PackedVector3Array()
	var normals := PackedVector3Array()
	var tints := PackedColorArray()
	var tiles := PackedInt32Array()
	var areas := PackedFloat32Array()
	var low := Vector3(INF, INF, INF)
	var high := Vector3(-INF, -INF, -INF)

	func add(made: Sprays, first: int, axis: Vector3, across: Vector3, normal: Vector3, tint: Color, tile: int) -> void:
		var sum := Vector3.ZERO
		for i: int in range(first, made.points.size()):
			sum += made.points[i]
			low = low.min(made.points[i])
			high = high.max(made.points[i])
		centers.append(sum / float(made.points.size() - first))
		axes.append(axis)
		spans.append(across)
		normals.append(normal)
		tints.append(tint)
		tiles.append(tile)
		areas.append(axis.length() * across.length())

class Spread:
	var positions: PackedVector3Array
	var chosen := PackedInt32Array()
	var nearest := PackedInt32Array()
	var gap := PackedFloat32Array()

	func _init(places: PackedVector3Array) -> void:
		positions = places
		nearest.resize(positions.size())
		gap.resize(positions.size())
		gap.fill(INF)
		for axis: Vector3 in [Vector3.UP, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
			var best := 0
			for i: int in positions.size():
				if positions[i].dot(axis) > positions[best].dot(axis):
					best = i
			if not chosen.has(best):
				pick(best)

	func pick(index: int) -> void:
		var place := positions[index]
		for i: int in positions.size():
			var distance := positions[i].distance_squared_to(place)
			if distance < gap[i] or i == index:
				gap[i] = distance
				nearest[i] = chosen.size()
		chosen.append(index)

	func fill_to(wanted: int) -> void:
		while chosen.size() < mini(wanted, positions.size()):
			var farthest := -1
			var widest := 0.0
			for i: int in gap.size():
				if gap[i] > widest:
					widest = gap[i]
					farthest = i
			if farthest < 0:
				break
			pick(farthest)

class Branches:
	var points: PackedVector3Array
	var normals: PackedVector3Array
	var colours: PackedColorArray
	var order: PackedInt32Array
	var roots := PackedInt32Array()
	var tips := PackedInt32Array()
	var mids := PackedVector3Array()
	var ends := PackedVector3Array()
	var axes := PackedVector3Array()
	var brightness := PackedFloat32Array()

	func _init(data: Array) -> void:
		var source: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		points = source.duplicate()
		normals = data[Mesh.ARRAY_NORMAL]
		colours = data[Mesh.ARRAY_COLOR]
		order = data[Mesh.ARRAY_INDEX]

	func copy_solid(made: Sprays, first: int, last: int, start: int, end: int) -> void:
		var offset := made.points.size() - first
		for i: int in range(first, last + 1):
			made.solid(points[i], normals[i], colours[i])
		for i: int in range(start, end):
			made.indices.append(order[i] + offset)

	func straight_stem(made: Sprays, first: int, last: int, start: int) -> void:
		var offset := made.points.size() - first
		for i: int in range(first, first + 3):
			made.solid(points[i], normals[i], colours[i])
		for i: int in range(last - 2, last + 1):
			made.solid(points[i], normals[i], colours[i])
		for i: int in range(start, start + 18):
			made.indices.append(order[i] + offset)

	func separate(box: AABB, dense: bool, dry: bool, near: Sprays, middle: Sprays, far: Sprays) -> void:
		var start := 0
		while start < order.size():
			var first := order[start]
			var last := first
			var end := start
			while end < order.size() and order[end] <= last:
				last = maxi(last, maxi(order[end + 1], order[end + 2]))
				end += 3
			var count := last - first + 1
			if count == 6 and end - start == 24:
				roots.append(first)
				tips.append(last)
				mids.append((points[first] + points[last]) * 0.5)
				brightness.append(colours[last].get_luminance() if dry else colours[last].r)
			elif dense:
				var foot := Vector3(box.get_center().x, box.position.y, box.get_center().z)
				for i: int in range(first, last + 1):
					var p := (points[i] - box.get_center()) / box.size.y
					var lump := 1.0 + 0.07 * sin(p.x * 17.0 + p.y * 11.0) * cos(p.z * 13.0 - p.y * 7.0)
					points[i] = foot + (points[i] - foot) * CORE_RECESS * Vector3(lump, 1.0, lump)
				for made: Sprays in [near, middle, far]:
					copy_solid(made, first, last, start, end)
					made.core_count = made.points.size()
			else:
				copy_solid(near, first, last, start, end)
				copy_solid(middle, first, last, start, end)
				if count >= 9:
					straight_stem(far, first, last, start)
				var tip := (points[last - 2] + points[last - 1] + points[last]) / 3.0
				var previous := (points[last - 5] + points[last - 4] + points[last - 3]) / 3.0
				ends.append(tip)
				axes.append(tip - previous)
			start = end

static func levels(basename: String, data: Array, box: AABB, dry: bool) -> Dictionary[String, Array]:
	var dense := basename in DENSE_FILES
	var airy := basename == THICKET_OPEN_FILE
	var double_lobes := basename == DOUBLE_FILE
	var near := Sprays.new()
	var middle := Sprays.new()
	var far := Sprays.new()
	var leaves := Leaves.new()
	var source := Branches.new(data)
	source.separate(box, dense, dry, near, middle, far)
	var rng := RandomNumberGenerator.new()
	rng.seed = 794
	var budget := Vector2i(480, 126)
	if dense:
		_shell(near, leaves, source, box, rng)
		budget = Vector2i(540, 128)
	else:
		_leafage(near, leaves, source, box, rng, airy)
		_twig_cover(near, leaves, source, box, rng)
		if airy:
			budget = Vector2i(480, 114)
		elif double_lobes:
			budget = Vector2i(536, 136)
	var spread := Spread.new(leaves.centers)
	_gather(far, leaves, spread, budget.y)
	_gather(middle, leaves, spread, budget.x)
	return {"near": near.arrays(box), "mid": middle.arrays(box), "far": far.arrays(box)}

static func _leaf_tint(brightness: float, rng: RandomNumberGenerator) -> Color:
	var green := brightness * rng.randf_range(0.86, 0.94)
	var red := green * rng.randf_range(0.73, 0.84)
	var blue := green * rng.randf_range(0.86, 0.98)
	var light := minf(1.0, Color(red, green, blue).get_luminance() / Color(0.785, 1.0, 0.92).get_luminance())
	return Color(light, light, light)

static func _leafage(made: Sprays, leaves: Leaves, source: Branches, box: AABB, rng: RandomNumberGenerator, airy: bool) -> void:
	var height := box.size.y
	var center := box.get_center()
	var spread := Spread.new(source.mids)
	spread.fill_to(100 if airy else 130)
	for k: int in spread.chosen:
		var root_i := source.roots[k]
		var mid := source.mids[k]
		var outward := (mid - center).normalized()
		var growth := ((source.points[source.tips[k]] - source.points[root_i]).normalized() * 0.55 + outward * 0.75 + Vector3.UP * 0.35).normalized()
		var length := height * 0.26 * rng.randf_range(0.76, 1.24)
		var shade := source.normals[root_i]
		var across := _side_of(growth, shade).rotated(growth, rng.randf_range(-1.0, 1.0))
		var tint := _leaf_tint(source.brightness[k] * rng.randf_range(0.93, 1.15), rng)
		var span := across * length * rng.randf_range(0.62, 0.74)
		_spray(made, leaves, mid - growth * length * 0.55, growth * length, span, shade, tint, rng.randi_range(0, 3), box)

static func _twig_cover(made: Sprays, leaves: Leaves, source: Branches, box: AABB, rng: RandomNumberGenerator) -> void:
	var height := box.size.y
	for t: int in source.ends.size():
		var along := source.axes[t].normalized()
		var side := _side_of(along, Vector3.UP).rotated(along, rng.randf_range(-PI, PI))
		for s: int in 3:
			var spot := source.ends[t] if s < 2 else source.ends[t] - source.axes[t] * 0.42
			var nearest := 0
			for i: int in source.mids.size():
				if source.mids[i].distance_squared_to(spot) < source.mids[nearest].distance_squared_to(spot):
					nearest = i
			var growth := (along + side * (0.28 if s == 0 else -0.34) + Vector3.UP * 0.12).normalized()
			var across := _side_of(growth, side).rotated(growth, PI * 0.5 * s + rng.randf_range(-0.3, 0.3))
			var length := height * rng.randf_range(0.19, 0.25)
			var shade := (Vector3.UP * 0.6 + (spot - box.get_center()).normalized() * 0.5).normalized()
			var tint := _leaf_tint(source.brightness[nearest] * rng.randf_range(0.93, 1.12), rng)
			var span := across * length * rng.randf_range(0.64, 0.76)
			_spray(made, leaves, spot - growth * length * 0.72, growth * length, span, shade, tint, rng.randi_range(0, 3), box)

static func _shell(made: Sprays, leaves: Leaves, source: Branches, box: AABB, rng: RandomNumberGenerator) -> void:
	var height := box.size.y
	var center := box.get_center()
	var half := box.size * 0.5
	var foot := Vector3(center.x, box.position.y, center.z)
	for k: int in source.mids.size():
		var mid := source.mids[k]
		var outward := ((mid - center) / (half * half)).normalized()
		var tangent := _side_of(outward, Vector3.UP).rotated(outward, rng.randf_range(-PI, PI))
		var shade := source.normals[source.roots[k]]
		var brightness := source.brightness[k] * 0.9
		for card: int in 2:
			var growth: Vector3
			var across: Vector3
			var length := height * rng.randf_range(0.21, 0.33)
			if card == 0:
				growth = (outward + tangent * rng.randf_range(-0.65, 0.65) + Vector3.UP * rng.randf_range(-0.1, 0.45)).normalized()
				across = _side_of(growth, tangent).rotated(growth, rng.randf_range(-PI, PI))
			else:
				length *= 0.88
				growth = (tangent + outward * rng.randf_range(0.12, 0.55)).normalized()
				across = _side_of(growth, outward).rotated(growth, rng.randf_range(-0.55, 0.55))
			var mirror := 1.0 if rng.randf() < 0.5 else -1.0
			var span := across * length * rng.randf_range(0.66, 0.80) * mirror
			var tint := _leaf_tint(brightness * rng.randf_range(0.86, 1.16), rng)
			var anchor := mid if card == 0 else foot + (mid - foot) * rng.randf_range(INNER_DEPTH.x, INNER_DEPTH.y)
			var first := made.points.size()
			var tile := rng.randi_range(0, 3)
			_card(made, anchor - growth * length * 0.5, growth * length, span, shade, tint, tile, box)
			leaves.add(made, first, growth * length, span, shade, tint, tile)

static func _gather(made: Sprays, leaves: Leaves, spread: Spread, triangles: int) -> void:
	spread.fill_to(floori(float(triangles * 3 - made.indices.size()) / 6.0))
	var groups: Array[PackedInt32Array] = []
	groups.resize(spread.chosen.size())
	for i: int in spread.nearest.size():
		var best := spread.nearest[i]
		var members := groups[best]
		members.append(i)
		groups[best] = members
	var bounds := AABB(leaves.low, leaves.high - leaves.low)
	for group: PackedInt32Array in groups:
		if group.is_empty():
			continue
		var area := 0.0
		var center := Vector3.ZERO
		var normal := Vector3.ZERO
		var tint := Color(0.0, 0.0, 0.0, 0.0)
		for i: int in group:
			var weight := leaves.areas[i]
			area += weight
			center += leaves.centers[i] * weight
			normal += leaves.normals[i] * weight
			tint += leaves.tints[i] * weight
		center /= area
		tint /= area
		tint.a = 1.0
		var like := group[0]
		for i: int in group:
			if leaves.centers[i].distance_squared_to(center) < leaves.centers[like].distance_squared_to(center):
				like = i
		var length := sqrt(area / CARD_ASPECT)
		var growth := leaves.axes[like].normalized()
		var across := leaves.spans[like].normalized() * length * CARD_ASPECT
		var shade := normal.normalized() if normal.length_squared() > 0.0001 else leaves.normals[like]
		_card(made, center - growth * length * 0.5, growth * length, across, shade, tint, leaves.tiles[like], bounds)

static func _side_of(axis: Vector3, hint: Vector3) -> Vector3:
	var side := axis.cross(hint)
	if side.length_squared() < 0.0001:
		side = axis.cross(Vector3.RIGHT)
	if side.length_squared() < 0.0001:
		side = axis.cross(Vector3.FORWARD)
	return side.normalized()

static func _spray(made: Sprays, leaves: Leaves, base: Vector3, axis: Vector3, across: Vector3, normal: Vector3, tint: Color, tile: int, box: AABB) -> void:
	var first := made.points.size()
	var bulge := normal * axis.length() * 0.14
	made.row(base, across, normal, tint.darkened(0.24), tile, 0.0)
	made.row(base + axis * 0.52 + bulge, across, normal, tint, tile, 0.5)
	made.row(base + axis, across, (normal + axis.normalized() * 0.3).normalized(), tint, tile, 1.0)
	made.tuck(first, box)
	leaves.add(made, first, axis, across, normal, tint, tile)

static func _card(made: Sprays, base: Vector3, axis: Vector3, across: Vector3, normal: Vector3, tint: Color, tile: int, box: AABB) -> void:
	var first := made.points.size()
	made.row(base, across, normal, tint.darkened(CARD_ROOT_SHADE), tile, 0.0)
	made.row(base + axis, across, (normal + axis.normalized() * 0.3).normalized(), tint, tile, 1.0)
	made.tuck(first, box)
