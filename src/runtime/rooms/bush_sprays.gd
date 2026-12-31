extends RefCounted
const LapSpy_bush_sprays = preload("res://tools/lap_spy.gd")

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
	LapSpy_bush_sprays.lap("bush_sprays:216")
	var dense := basename in DENSE_FILES
	LapSpy_bush_sprays.lap("bush_sprays:217")
	var airy := basename == THICKET_OPEN_FILE
	LapSpy_bush_sprays.lap("bush_sprays:218")
	var double_lobes := basename == DOUBLE_FILE
	LapSpy_bush_sprays.lap("bush_sprays:219")
	var near := Sprays.new()
	LapSpy_bush_sprays.lap("bush_sprays:220")
	var middle := Sprays.new()
	LapSpy_bush_sprays.lap("bush_sprays:221")
	var far := Sprays.new()
	LapSpy_bush_sprays.lap("bush_sprays:222")
	var leaves := Leaves.new()
	LapSpy_bush_sprays.lap("bush_sprays:223")
	var source := Branches.new(data)
	LapSpy_bush_sprays.lap("bush_sprays:224")
	source.separate(box, dense, dry, near, middle, far)
	LapSpy_bush_sprays.lap("bush_sprays:225")
	var rng := RandomNumberGenerator.new()
	LapSpy_bush_sprays.lap("bush_sprays:226")
	rng.seed = 794
	LapSpy_bush_sprays.lap("bush_sprays:227")
	var budget := Vector2i(480, 126)
	LapSpy_bush_sprays.lap("bush_sprays:228")
	if dense:
		LapSpy_bush_sprays.lap("bush_sprays:229")
		_shell(near, leaves, source, box, rng)
		LapSpy_bush_sprays.lap("bush_sprays:230")
		budget = Vector2i(540, 128)
	else:
		LapSpy_bush_sprays.lap("bush_sprays:232")
		_leafage(near, leaves, source, box, rng, airy)
		LapSpy_bush_sprays.lap("bush_sprays:233")
		_twig_cover(near, leaves, source, box, rng)
		LapSpy_bush_sprays.lap("bush_sprays:234")
		if airy:
			LapSpy_bush_sprays.lap("bush_sprays:235")
			budget = Vector2i(480, 114)
		elif double_lobes:
			LapSpy_bush_sprays.lap("bush_sprays:237")
			budget = Vector2i(536, 136)
	LapSpy_bush_sprays.lap("bush_sprays:238")
	var spread := Spread.new(leaves.centers)
	LapSpy_bush_sprays.lap("bush_sprays:239")
	_gather(far, leaves, spread, budget.y)
	LapSpy_bush_sprays.lap("bush_sprays:240")
	_gather(middle, leaves, spread, budget.x)
	LapSpy_bush_sprays.lap("bush_sprays:241")
	return {"near": near.arrays(box), "mid": middle.arrays(box), "far": far.arrays(box)}

static func _leaf_tint(brightness: float, rng: RandomNumberGenerator) -> Color:
	LapSpy_bush_sprays.lap("bush_sprays:244")
	var green := brightness * rng.randf_range(0.86, 0.94)
	LapSpy_bush_sprays.lap("bush_sprays:245")
	var red := green * rng.randf_range(0.73, 0.84)
	LapSpy_bush_sprays.lap("bush_sprays:246")
	var blue := green * rng.randf_range(0.86, 0.98)
	LapSpy_bush_sprays.lap("bush_sprays:247")
	var light := minf(1.0, Color(red, green, blue).get_luminance() / Color(0.785, 1.0, 0.92).get_luminance())
	LapSpy_bush_sprays.lap("bush_sprays:248")
	return Color(light, light, light)

static func _leafage(made: Sprays, leaves: Leaves, source: Branches, box: AABB, rng: RandomNumberGenerator, airy: bool) -> void:
	LapSpy_bush_sprays.lap("bush_sprays:251")
	var height := box.size.y
	LapSpy_bush_sprays.lap("bush_sprays:252")
	var center := box.get_center()
	LapSpy_bush_sprays.lap("bush_sprays:253")
	var spread := Spread.new(source.mids)
	LapSpy_bush_sprays.lap("bush_sprays:254")
	spread.fill_to(100 if airy else 130)
	LapSpy_bush_sprays.lap("bush_sprays:255")
	for k: int in spread.chosen:
		LapSpy_bush_sprays.lap("bush_sprays:256")
		var root_i := source.roots[k]
		LapSpy_bush_sprays.lap("bush_sprays:257")
		var mid := source.mids[k]
		LapSpy_bush_sprays.lap("bush_sprays:258")
		var outward := (mid - center).normalized()
		LapSpy_bush_sprays.lap("bush_sprays:259")
		var growth := ((source.points[source.tips[k]] - source.points[root_i]).normalized() * 0.55 + outward * 0.75 + Vector3.UP * 0.35).normalized()
		LapSpy_bush_sprays.lap("bush_sprays:260")
		var length := height * 0.26 * rng.randf_range(0.76, 1.24)
		LapSpy_bush_sprays.lap("bush_sprays:261")
		var shade := source.normals[root_i]
		LapSpy_bush_sprays.lap("bush_sprays:262")
		var across := _side_of(growth, shade).rotated(growth, rng.randf_range(-1.0, 1.0))
		LapSpy_bush_sprays.lap("bush_sprays:263")
		var tint := _leaf_tint(source.brightness[k] * rng.randf_range(0.93, 1.15), rng)
		LapSpy_bush_sprays.lap("bush_sprays:264")
		var span := across * length * rng.randf_range(0.62, 0.74)
		LapSpy_bush_sprays.lap("bush_sprays:265")
		_spray(made, leaves, mid - growth * length * 0.55, growth * length, span, shade, tint, rng.randi_range(0, 3), box)

static func _twig_cover(made: Sprays, leaves: Leaves, source: Branches, box: AABB, rng: RandomNumberGenerator) -> void:
	LapSpy_bush_sprays.lap("bush_sprays:268")
	var height := box.size.y
	LapSpy_bush_sprays.lap("bush_sprays:269")
	for t: int in source.ends.size():
		LapSpy_bush_sprays.lap("bush_sprays:270")
		var along := source.axes[t].normalized()
		LapSpy_bush_sprays.lap("bush_sprays:271")
		var side := _side_of(along, Vector3.UP).rotated(along, rng.randf_range(-PI, PI))
		LapSpy_bush_sprays.lap("bush_sprays:272")
		for s: int in 3:
			LapSpy_bush_sprays.lap("bush_sprays:273")
			var spot := source.ends[t] if s < 2 else source.ends[t] - source.axes[t] * 0.42
			LapSpy_bush_sprays.lap("bush_sprays:274")
			var nearest := 0
			LapSpy_bush_sprays.lap("bush_sprays:275")
			for i: int in source.mids.size():
				LapSpy_bush_sprays.lap("bush_sprays:276")
				if source.mids[i].distance_squared_to(spot) < source.mids[nearest].distance_squared_to(spot):
					LapSpy_bush_sprays.lap("bush_sprays:277")
					nearest = i
			LapSpy_bush_sprays.lap("bush_sprays:278")
			var growth := (along + side * (0.28 if s == 0 else -0.34) + Vector3.UP * 0.12).normalized()
			LapSpy_bush_sprays.lap("bush_sprays:279")
			var across := _side_of(growth, side).rotated(growth, PI * 0.5 * s + rng.randf_range(-0.3, 0.3))
			LapSpy_bush_sprays.lap("bush_sprays:280")
			var length := height * rng.randf_range(0.19, 0.25)
			LapSpy_bush_sprays.lap("bush_sprays:281")
			var shade := (Vector3.UP * 0.6 + (spot - box.get_center()).normalized() * 0.5).normalized()
			LapSpy_bush_sprays.lap("bush_sprays:282")
			var tint := _leaf_tint(source.brightness[nearest] * rng.randf_range(0.93, 1.12), rng)
			LapSpy_bush_sprays.lap("bush_sprays:283")
			var span := across * length * rng.randf_range(0.64, 0.76)
			LapSpy_bush_sprays.lap("bush_sprays:284")
			_spray(made, leaves, spot - growth * length * 0.72, growth * length, span, shade, tint, rng.randi_range(0, 3), box)

static func _shell(made: Sprays, leaves: Leaves, source: Branches, box: AABB, rng: RandomNumberGenerator) -> void:
	LapSpy_bush_sprays.lap("bush_sprays:287")
	var height := box.size.y
	LapSpy_bush_sprays.lap("bush_sprays:288")
	var center := box.get_center()
	LapSpy_bush_sprays.lap("bush_sprays:289")
	var half := box.size * 0.5
	LapSpy_bush_sprays.lap("bush_sprays:290")
	var foot := Vector3(center.x, box.position.y, center.z)
	LapSpy_bush_sprays.lap("bush_sprays:291")
	for k: int in source.mids.size():
		LapSpy_bush_sprays.lap("bush_sprays:292")
		var mid := source.mids[k]
		LapSpy_bush_sprays.lap("bush_sprays:293")
		var outward := ((mid - center) / (half * half)).normalized()
		LapSpy_bush_sprays.lap("bush_sprays:294")
		var tangent := _side_of(outward, Vector3.UP).rotated(outward, rng.randf_range(-PI, PI))
		LapSpy_bush_sprays.lap("bush_sprays:295")
		var shade := source.normals[source.roots[k]]
		LapSpy_bush_sprays.lap("bush_sprays:296")
		var brightness := source.brightness[k] * 0.9
		LapSpy_bush_sprays.lap("bush_sprays:297")
		for card: int in 2:
			LapSpy_bush_sprays.lap("bush_sprays:298")
			var growth: Vector3
			LapSpy_bush_sprays.lap("bush_sprays:299")
			var across: Vector3
			LapSpy_bush_sprays.lap("bush_sprays:300")
			var length := height * rng.randf_range(0.21, 0.33)
			LapSpy_bush_sprays.lap("bush_sprays:301")
			if card == 0:
				LapSpy_bush_sprays.lap("bush_sprays:302")
				growth = (outward + tangent * rng.randf_range(-0.65, 0.65) + Vector3.UP * rng.randf_range(-0.1, 0.45)).normalized()
				LapSpy_bush_sprays.lap("bush_sprays:303")
				across = _side_of(growth, tangent).rotated(growth, rng.randf_range(-PI, PI))
			else:
				LapSpy_bush_sprays.lap("bush_sprays:305")
				length *= 0.88
				LapSpy_bush_sprays.lap("bush_sprays:306")
				growth = (tangent + outward * rng.randf_range(0.12, 0.55)).normalized()
				LapSpy_bush_sprays.lap("bush_sprays:307")
				across = _side_of(growth, outward).rotated(growth, rng.randf_range(-0.55, 0.55))
			LapSpy_bush_sprays.lap("bush_sprays:308")
			var mirror := 1.0 if rng.randf() < 0.5 else -1.0
			LapSpy_bush_sprays.lap("bush_sprays:309")
			var span := across * length * rng.randf_range(0.66, 0.80) * mirror
			LapSpy_bush_sprays.lap("bush_sprays:310")
			var tint := _leaf_tint(brightness * rng.randf_range(0.86, 1.16), rng)
			LapSpy_bush_sprays.lap("bush_sprays:311")
			var anchor := mid if card == 0 else foot + (mid - foot) * rng.randf_range(INNER_DEPTH.x, INNER_DEPTH.y)
			LapSpy_bush_sprays.lap("bush_sprays:312")
			var first := made.points.size()
			LapSpy_bush_sprays.lap("bush_sprays:313")
			var tile := rng.randi_range(0, 3)
			LapSpy_bush_sprays.lap("bush_sprays:314")
			_card(made, anchor - growth * length * 0.5, growth * length, span, shade, tint, tile, box)
			LapSpy_bush_sprays.lap("bush_sprays:315")
			leaves.add(made, first, growth * length, span, shade, tint, tile)

static func _gather(made: Sprays, leaves: Leaves, spread: Spread, triangles: int) -> void:
	LapSpy_bush_sprays.lap("bush_sprays:318")
	spread.fill_to(floori(float(triangles * 3 - made.indices.size()) / 6.0))
	LapSpy_bush_sprays.lap("bush_sprays:319")
	var groups: Array[PackedInt32Array] = []
	LapSpy_bush_sprays.lap("bush_sprays:320")
	groups.resize(spread.chosen.size())
	LapSpy_bush_sprays.lap("bush_sprays:321")
	for i: int in spread.nearest.size():
		LapSpy_bush_sprays.lap("bush_sprays:322")
		var best := spread.nearest[i]
		LapSpy_bush_sprays.lap("bush_sprays:323")
		var members := groups[best]
		LapSpy_bush_sprays.lap("bush_sprays:324")
		members.append(i)
		LapSpy_bush_sprays.lap("bush_sprays:325")
		groups[best] = members
	LapSpy_bush_sprays.lap("bush_sprays:326")
	var bounds := AABB(leaves.low, leaves.high - leaves.low)
	LapSpy_bush_sprays.lap("bush_sprays:327")
	for group: PackedInt32Array in groups:
		LapSpy_bush_sprays.lap("bush_sprays:328")
		if group.is_empty():
			LapSpy_bush_sprays.lap("bush_sprays:329")
			continue
		LapSpy_bush_sprays.lap("bush_sprays:330")
		var area := 0.0
		LapSpy_bush_sprays.lap("bush_sprays:331")
		var center := Vector3.ZERO
		LapSpy_bush_sprays.lap("bush_sprays:332")
		var normal := Vector3.ZERO
		LapSpy_bush_sprays.lap("bush_sprays:333")
		var tint := Color(0.0, 0.0, 0.0, 0.0)
		LapSpy_bush_sprays.lap("bush_sprays:334")
		for i: int in group:
			LapSpy_bush_sprays.lap("bush_sprays:335")
			var weight := leaves.areas[i]
			LapSpy_bush_sprays.lap("bush_sprays:336")
			area += weight
			LapSpy_bush_sprays.lap("bush_sprays:337")
			center += leaves.centers[i] * weight
			LapSpy_bush_sprays.lap("bush_sprays:338")
			normal += leaves.normals[i] * weight
			LapSpy_bush_sprays.lap("bush_sprays:339")
			tint += leaves.tints[i] * weight
		LapSpy_bush_sprays.lap("bush_sprays:340")
		center /= area
		LapSpy_bush_sprays.lap("bush_sprays:341")
		tint /= area
		LapSpy_bush_sprays.lap("bush_sprays:342")
		tint.a = 1.0
		LapSpy_bush_sprays.lap("bush_sprays:343")
		var like := group[0]
		LapSpy_bush_sprays.lap("bush_sprays:344")
		for i: int in group:
			LapSpy_bush_sprays.lap("bush_sprays:345")
			if leaves.centers[i].distance_squared_to(center) < leaves.centers[like].distance_squared_to(center):
				LapSpy_bush_sprays.lap("bush_sprays:346")
				like = i
		LapSpy_bush_sprays.lap("bush_sprays:347")
		var length := sqrt(area / CARD_ASPECT)
		LapSpy_bush_sprays.lap("bush_sprays:348")
		var growth := leaves.axes[like].normalized()
		LapSpy_bush_sprays.lap("bush_sprays:349")
		var across := leaves.spans[like].normalized() * length * CARD_ASPECT
		LapSpy_bush_sprays.lap("bush_sprays:350")
		var shade := normal.normalized() if normal.length_squared() > 0.0001 else leaves.normals[like]
		LapSpy_bush_sprays.lap("bush_sprays:351")
		_card(made, center - growth * length * 0.5, growth * length, across, shade, tint, leaves.tiles[like], bounds)

static func _side_of(axis: Vector3, hint: Vector3) -> Vector3:
	LapSpy_bush_sprays.lap("bush_sprays:354")
	var side := axis.cross(hint)
	LapSpy_bush_sprays.lap("bush_sprays:355")
	if side.length_squared() < 0.0001:
		LapSpy_bush_sprays.lap("bush_sprays:356")
		side = axis.cross(Vector3.RIGHT)
	LapSpy_bush_sprays.lap("bush_sprays:357")
	if side.length_squared() < 0.0001:
		LapSpy_bush_sprays.lap("bush_sprays:358")
		side = axis.cross(Vector3.FORWARD)
	LapSpy_bush_sprays.lap("bush_sprays:359")
	return side.normalized()

static func _spray(made: Sprays, leaves: Leaves, base: Vector3, axis: Vector3, across: Vector3, normal: Vector3, tint: Color, tile: int, box: AABB) -> void:
	LapSpy_bush_sprays.lap("bush_sprays:362")
	var first := made.points.size()
	LapSpy_bush_sprays.lap("bush_sprays:363")
	var bulge := normal * axis.length() * 0.14
	LapSpy_bush_sprays.lap("bush_sprays:364")
	made.row(base, across, normal, tint.darkened(0.24), tile, 0.0)
	LapSpy_bush_sprays.lap("bush_sprays:365")
	made.row(base + axis * 0.52 + bulge, across, normal, tint, tile, 0.5)
	LapSpy_bush_sprays.lap("bush_sprays:366")
	made.row(base + axis, across, (normal + axis.normalized() * 0.3).normalized(), tint, tile, 1.0)
	LapSpy_bush_sprays.lap("bush_sprays:367")
	made.tuck(first, box)
	LapSpy_bush_sprays.lap("bush_sprays:368")
	leaves.add(made, first, axis, across, normal, tint, tile)

static func _card(made: Sprays, base: Vector3, axis: Vector3, across: Vector3, normal: Vector3, tint: Color, tile: int, box: AABB) -> void:
	LapSpy_bush_sprays.lap("bush_sprays:371")
	var first := made.points.size()
	LapSpy_bush_sprays.lap("bush_sprays:372")
	made.row(base, across, normal, tint.darkened(CARD_ROOT_SHADE), tile, 0.0)
	LapSpy_bush_sprays.lap("bush_sprays:373")
	made.row(base + axis, across, (normal + axis.normalized() * 0.3).normalized(), tint, tile, 1.0)
	LapSpy_bush_sprays.lap("bush_sprays:374")
	made.tuck(first, box)
