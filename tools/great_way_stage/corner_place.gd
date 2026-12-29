extends RefCounted

const GreatWay = preload("res://src/runtime/rooms/great_way.gd")
const _Gate = preload("res://tools/great_way_stage/gate_place.gd")
const PIECE := 1.5
const METRES := 24.0
const CLIP := 0.11
const COURSES: Array[float] = [0.25, 0.33, 0.42]


class Work extends RefCounted:
	var data: Dictionary
	var lit: bool
	var root := Node3D.new()
	var sheets: Dictionary[String, GreatWay.Sheet] = {}
	var materials: Dictionary[String, Material]
	var figure: _Gate.Figure
	var triangles := 0

	func _init(from: Dictionary, looks: Dictionary[String, Material], statue: _Gate.Figure, torch: bool) -> void:
		data = from
		materials = looks
		figure = statue
		lit = torch
		for role: String in ["body", "dark", "pale", "break", "joint"]:
			sheets[role] = GreatWay.Sheet.new()

	func num(name: String) -> float:
		return TypedRead.num(data, name)

	func at(x: float, n: float, y: float) -> Vector3:
		return Vector3(x, y, -n)

	func dim(spot: Vector3) -> float:
		if not lit:
			return 1.0
		var light := TypedRead.dict(data, "light")
		var away := Vector2(spot.x, spot.z).length()
		return (1.0 - smoothstep(TypedRead.num(light, "near"), TypedRead.num(light, "far"), away)) \
				* (1.0 - smoothstep(TypedRead.num(light, "low"), TypedRead.num(light, "high"), spot.y))

	func tri(role: String, a: Vector3, b: Vector3, c: Vector3, toward: Vector3, shade: float = 1.0) -> void:
		sheets[role].triangle(a, b, c, toward, Vector3(dim(a), dim(b), dim(c)) * shade)

	func face(role: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, toward: Vector3, shade: float = 1.0) -> void:
		var across := maxi(1, ceili(maxf(a.distance_to(b), d.distance_to(c)) / PIECE))
		var up := maxi(1, ceili(maxf(a.distance_to(d), b.distance_to(c)) / PIECE))
		for i: int in across:
			var left := float(i) / across
			var right := float(i + 1) / across
			for j: int in up:
				var low := float(j) / up
				var high := float(j + 1) / up
				var p := a.lerp(b, left).lerp(d.lerp(c, left), low)
				var q := a.lerp(b, right).lerp(d.lerp(c, right), low)
				var r := a.lerp(b, right).lerp(d.lerp(c, right), high)
				var s := a.lerp(b, left).lerp(d.lerp(c, left), high)
				tri(role, p, q, r, toward, shade)
				tri(role, p, r, s, toward, shade)

	func ring(centre: Vector2, half: Vector2, clip: float, y: float) -> PackedVector3Array:
		var found := PackedVector3Array()
		for corner: Vector4 in [Vector4(1, 1, 0, 1), Vector4(-1, 1, 1, 0), Vector4(-1, -1, 0, 1), Vector4(1, -1, 1, 0)]:
			var first := Vector2(corner.x * (half.x - clip * corner.w), corner.y * (half.y - clip * corner.z))
			var second := Vector2(corner.x * (half.x - clip * corner.z), corner.y * (half.y - clip * corner.w))
			for spot: Vector2 in [second, first]:
				found.append(at(centre.x + spot.x, centre.y + spot.y, y))
		return found

	func turned(role: String, centre: Vector2, profile: Array[Vector3], stretch: Vector2, shade: float = 1.0) -> void:
		for k: int in profile.size() - 1:
			var here := profile[k]
			var next := profile[k + 1]
			var low := ring(centre, Vector2(here.y, here.y) + stretch, here.z, here.x)
			var high := ring(centre, Vector2(next.y, next.y) + stretch, next.z, next.x)
			for i: int in low.size():
				var j := (i + 1) % low.size()
				var out := (low[i] + low[j] + high[i] + high[j]) * 0.25 - at(centre.x, centre.y, (here.x + next.x) * 0.5)
				out.y = 0.0
				out = out.normalized() + Vector3.UP * (here.y - next.y) * 4.0
				if is_equal_approx(here.x, next.x):
					out = Vector3.UP if here.y > next.y else Vector3.DOWN
				face(role, low[i], low[j], high[j], high[i], out, shade)

	func solid(role: String, from: Vector3, to: Vector3, bevel: float = 0.05, shade: float = 1.0) -> void:
		var centre := Vector2(from.x + to.x, from.y + to.y) * 0.5
		var half := Vector2(to.x - from.x, to.y - from.y) * 0.5
		var least := minf(half.x, half.y)
		var stretch := half - Vector2(least, least)
		var shape: Array[Vector3] = [Vector3(from.z, least - bevel, bevel), Vector3(from.z + bevel, least, bevel),
			Vector3(to.z - bevel, least, bevel), Vector3(to.z, least - bevel, bevel)]
		turned(role, centre, shape, stretch, shade)
		for y: float in [from.z, to.z]:
			face(role, at(from.x + bevel, from.y + bevel, y), at(to.x - bevel, from.y + bevel, y), at(to.x - bevel, to.y - bevel, y),
				at(from.x + bevel, to.y - bevel, y), Vector3.UP if y > from.z else Vector3.DOWN, shade)

	func pier(x: float, n: float) -> void:
		var centre := Vector2(x, n)
		var high := num("height")
		var shaft := num("shaft")
		var foot := num("foot")
		var head := num("head")
		var low := num("foot_high")
		var top := high - num("head_high")
		var clip := shaft * 2.0 * CLIP
		var under: Array[Vector3] = [Vector3(0.0, foot, 0.12), Vector3(low * 0.6, foot, 0.12), Vector3(low * 0.64, foot - 0.05, 0.1),
			Vector3(low * 0.64, foot - 0.13, 0.1), Vector3(low * 0.75, foot - 0.13, 0.1), Vector3(low * 0.75, foot - 0.06, 0.12),
			Vector3(low * 0.84, foot - 0.06, 0.12), Vector3(low, shaft, clip)]
		turned("dark", centre, under, Vector2.ZERO)
		_shaft(centre, shaft, clip, low, top)
		var over: Array[Vector3] = [Vector3(top, shaft, clip)]
		var y := top
		for step: int in 3:
			var reach := lerpf(shaft, head, (step + 1) / 3.0)
			var rise := (high - top) * COURSES[step]
			over.append(Vector3(y + rise * 0.3, reach, 0.12))
			over.append(Vector3(y + rise, reach, 0.12))
			y += rise
			over.append(Vector3(y, reach - 0.04, 0.12))
		turned("body", centre, over, Vector2.ZERO)

	func _shaft(centre: Vector2, half: float, clip: float, low: float, top: float) -> void:
		var wide := half * 0.085
		var deep := 0.1
		var axis := half * 0.55
		for normal: Vector2 in [Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0), Vector2(0, -1)]:
			var side := Vector2(-normal.y, normal.x)
			var line: Array[Vector2] = [Vector2(-half + clip, 0), Vector2(-axis - wide, 0), Vector2(-axis - wide, -deep), Vector2(-axis + wide, -deep),
				Vector2(-axis + wide, 0), Vector2(axis - wide, 0), Vector2(axis - wide, -deep), Vector2(axis + wide, -deep),
				Vector2(axis + wide, 0), Vector2(half - clip, 0)]
			for i: int in line.size() - 1:
				var a := centre + normal * (half + line[i].y) + side * line[i].x
				var b := centre + normal * (half + line[i + 1].y) + side * line[i + 1].x
				var toward := normal
				var shade := 1.0
				if line[i].x == line[i + 1].x:
					toward = side * (1.0 if line[i + 1].y < line[i].y else -1.0)
					shade = 0.6
				elif line[i].y < 0.0:
					shade = 0.35
				face("body", at(a.x, a.y, low), at(b.x, b.y, low), at(b.x, b.y, top), at(a.x, a.y, top), Vector3(toward.x, 0, -toward.y), shade)
			var here := centre + normal * half + side * (half - clip)
			var next := centre + side * half + normal * (half - clip)
			var out := normal + side
			face("body", at(here.x, here.y, low), at(next.x, next.y, low), at(next.x, next.y, top), at(here.x, here.y, top), Vector3(out.x, 0, -out.y))

	func beam(x: float, n0: float, n1: float, y0: float, y1: float, half: float, deep: float) -> void:
		var under: Array[Vector3] = [at(x - half, n0, y0), at(x + half, n0, y0), at(x + half, n1, y1), at(x - half, n1, y1)]
		face("body", under[0], under[1], under[2], under[3], Vector3.DOWN)
		var lift := Vector3.UP * deep
		for hand: int in 2:
			var a := under[hand]
			var b := under[3 - hand]
			face("body", a, b, b + lift, a + lift, Vector3(-1.0 if hand == 0 else 1.0, 0, 0))

	func walls() -> void:
		var west := num("west")
		var east := num("east")
		var half := num("half")
		var high := num("crown")
		var foot: Array[Vector2] = [Vector2(0.3, 0.0), Vector2(0.3, 0.75), Vector2(0.06, 1.0), Vector2(0.06, 1.08), Vector2(0.0, 1.08), Vector2(0.0, high)]
		for i: int in foot.size() - 1:
			var here := foot[i]
			var next := foot[i + 1]
			var role := "dark" if i < 4 else "body"
			for hand: float in [-1.0, 1.0]:
				var toward := Vector3(0, 0.3, hand)
				face(role, at(west, hand * (half - here.x), here.y), at(east, hand * (half - here.x), here.y),
					at(east, hand * (half - next.x), next.y), at(west, hand * (half - next.x), next.y), toward)
		var door := TypedRead.dict(data, "door")
		var open := TypedRead.num(door, "half")
		var sill := _sill()
		var top := sill + TypedRead.num(door, "high")
		var into := Vector3.LEFT
		for hand: float in [-1.0, 1.0]:
			face("body", at(east, hand * open, 0), at(east, hand * half, 0), at(east, hand * half, high), at(east, hand * open, high), into)
			var side := open + 1.0 if hand > 0.0 else -half
			solid("dark", Vector3(east - 0.3, side, 0.0), Vector3(east + 0.1, side + half - open - 1.0, 0.95), 0.12)
		face("body", at(east, -open, top), at(east, open, top), at(east, open, high), at(east, -open, high), into)
		_door(open, sill, top, TypedRead.num(door, "deep"))

	func _sill() -> float:
		var steps := TypedRead.dict(data, "steps")
		return TypedRead.num(steps, "rise") * TypedRead.num(steps, "count")

	func _door(open: float, sill: float, top: float, deep: float) -> void:
		var east := num("east")
		var end := east + deep
		for hand: float in [-1.0, 1.0]:
			face("body", at(east, hand * open, sill), at(end, hand * open, sill), at(end, hand * open, top), at(east, hand * open, top), Vector3(0, 0, hand), 0.5)
			var near := open if hand > 0.0 else -open - 1.0
			solid("body", Vector3(east - 0.7, near, sill), Vector3(east + 0.1, near + 1.0, top - 0.1), 0.06)
			solid("dark", Vector3(east - 0.8, near - 0.06, sill), Vector3(east + 0.1, near + 1.06, sill + 0.55), 0.06)
			for step: int in 2:
				var reach := 0.32 * (step + 1)
				var low := top - 0.9 + 0.4 * step
				var from := open - reach if hand > 0.0 else -open - 1.0
				solid("body", Vector3(east - 0.78 - 0.08 * step, from, low), Vector3(east + 0.1, from + 1.0 + reach, low + 0.4), 0.05)
		face("body", at(east, -open, sill), at(end, -open, sill), at(end, open, sill), at(east, open, sill), Vector3.UP, 0.4)
		face("body", at(east, -open, top), at(end, -open, top), at(end, open, top), at(east, open, top), Vector3.DOWN, 0.4)
		solid("body", Vector3(east - 1.0, -open - 1.25, top - 0.1), Vector3(east + 0.1, open + 1.25, top + 1.0), 0.09)
		solid("dark", Vector3(east - 0.86, -open - 1.0, top + 1.0), Vector3(east + 0.1, open + 1.0, top + 1.18), 0.03)
		solid("body", Vector3(east - 1.15, -open - 1.45, top + 1.18), Vector3(east + 0.1, open + 1.45, top + 1.6), 0.09)

	func ground(slabs: bool) -> void:
		var west := num("west")
		var half := num("half")
		var steps := TypedRead.dict(data, "steps")
		var from := TypedRead.num(steps, "from")
		var wide := TypedRead.num(steps, "half")
		var east := num("east")
		face("body", at(west, -half, 0), at(from, -half, 0), at(from, half, 0), at(west, half, 0), Vector3.UP)
		for hand: float in [-1.0, 1.0]:
			face("body", at(from, hand * wide, 0), at(east, hand * wide, 0), at(east, hand * half, 0), at(from, hand * half, 0), Vector3.UP)
		var rise := TypedRead.num(steps, "rise")
		for i: int in TypedRead.int_of(steps, "count"):
			solid("pale", Vector3(from + i * TypedRead.num(steps, "tread"), -wide, rise * i), Vector3(east + 0.02, wide, rise * (i + 1)), 0.03)
		if slabs:
			_joints(west, from, half)

	func _joints(west: float, east: float, half: float) -> void:
		var held := TypedRead.dict(data, "slabs")
		var long := TypedRead.num(held, "long")
		var wide := TypedRead.num(held, "wide")
		var joint := TypedRead.num(held, "joint") * 0.5
		var lift := 0.004
		var rows := ceili(half * 2.0 / wide)
		for row: int in rows:
			var n := -wide * rows * 0.5 + wide * row
			var next := minf(n + wide, half)
			if row > 0:
				face("joint", at(west, n - joint, lift), at(east, n - joint, lift), at(east, n + joint, lift), at(west, n + joint, lift), Vector3.UP)
			var x := west + long * (0.5 if row % 2 == 1 else 1.0)
			while x < east - 0.3:
				face("joint", at(x - joint, maxf(n, -half), lift), at(x + joint, maxf(n, -half), lift), at(x + joint, next, lift), at(x - joint, next, lift), Vector3.UP)
				x += long

	func vault() -> void:
		var high := num("height")
		var aisle := num("aisle")
		var half := num("half")
		var crown := num("crown")
		for entry: Variant in TypedRead.arr(data, "stations"):
			var x := TypedRead.num_of(entry)
			for hand: float in [-1.0, 1.0]:
				pier(x, aisle * hand)
				pier(x, half * hand)
				beam(x, aisle * hand, half * hand, high, high, 0.6, 1.2)
				beam(x, aisle * hand, 0.0, high, crown, 0.6, 1.6)

	func statues() -> void:
		var held := TypedRead.dict(data, "statue")
		var spot := TypedRead.arr(held, "at")
		var x := TypedRead.num_of(spot[0])
		var n := TypedRead.num_of(spot[1])
		var base := TypedRead.arr(held, "base")
		var half := TypedRead.num_of(base[0])
		var high := TypedRead.num_of(base[1])
		for hand: float in [1.0, -1.0]:
			var at_n := n * hand
			solid("dark", Vector3(x - half - 0.2, at_n - half - 0.2, 0.0), Vector3(x + half + 0.2, at_n + half + 0.2, high * 0.4), 0.07)
			solid("dark", Vector3(x - half, at_n - half, high * 0.4), Vector3(x + half, at_n + half, high), 0.07)
			var seat := Transform3D(Basis(Vector3.UP, -PI / 2.0), at(x, at_n, high))
			if hand > 0.0:
				_figure(seat, Plane(Vector3.UP, 1000.0), "guardian")
				continue
			var tilt := TypedRead.arr(held, "tilt")
			var normal := Vector3(TypedRead.num_of(tilt[0]), 1.0, TypedRead.num_of(tilt[1])).normalized()
			var plane := Plane(normal, normal.dot(Vector3.UP * TypedRead.num(held, "cut") * TypedRead.num(held, "high")))
			_figure(seat, plane, "stump")
			var laid := Transform3D(Basis(Vector3.UP, PI * 0.5 + 0.35) * Basis(Vector3.RIGHT, -PI * 0.5 + 0.08), Vector3.ZERO)
			var parts := _half(-plane)
			var box := AABB(laid * parts[0], Vector3.ZERO)
			for point: Vector3 in parts:
				box = box.expand(laid * point)
			var lies := TypedRead.arr(held, "fallen")
			laid.origin = at(TypedRead.num_of(lies[0]), TypedRead.num_of(lies[1]), -0.05) - Vector3(box.get_center().x, box.position.y, box.get_center().z)
			_figure(laid, -plane, "fallen")

	func _half(plane: Plane) -> PackedVector3Array:
		var found := PackedVector3Array()
		for index: int in figure.order:
			if not plane.is_point_over(figure.points[index]):
				found.append(figure.points[index])
		return found

	func _figure(seat: Transform3D, plane: Plane, name: String) -> void:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rims: Array[PackedVector3Array] = []
		for i: int in range(0, figure.order.size(), 3):
			var shape: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array()]
			var spots := PackedVector2Array()
			var rim := PackedVector3Array()
			for k: int in 3:
				var a := figure.order[i + k]
				var b := figure.order[i + (k + 1) % 3]
				var from := plane.distance_to(figure.points[a])
				var to := plane.distance_to(figure.points[b])
				if from <= 0.0:
					shape[0].append(figure.points[a])
					shape[1].append(figure.normals[a])
					spots.append(figure.uvs[a])
				if (from <= 0.0) != (to <= 0.0):
					var share := from / (from - to)
					shape[0].append(figure.points[a].lerp(figure.points[b], share))
					shape[1].append(figure.normals[a].lerp(figure.normals[b], share))
					spots.append(figure.uvs[a].lerp(figure.uvs[b], share))
					rim.append(shape[0][shape[0].size() - 1])
			if rim.size() == 2:
				rims.append(rim)
			for k: int in range(1, spots.size() - 1):
				var normal := (shape[0][k + 1] - shape[0][0]).cross(shape[0][k] - shape[0][0]).normalized()
				for corner: int in [0, k, k + 1]:
					var placed := seat * shape[0][corner]
					var tone := dim(placed)
					tool.set_color(Color(tone, tone, tone))
					tool.set_uv(spots[corner])
					tool.set_uv2(GreatWay.Sheet.seat_of(shape[0][corner], normal))
					tool.set_normal((seat.basis * shape[1][corner]).normalized())
					tool.add_vertex(placed)
				triangles += 1
		tool.generate_tangents()
		_hang(GpuReadback.made(tool), materials["figure"], name)
		_cap(seat, plane, rims)

	func _cap(seat: Transform3D, plane: Plane, rims: Array[PackedVector3Array]) -> void:
		var parts: Array[PackedInt32Array] = []
		var seen: Dictionary[Vector3i, PackedInt32Array] = {}
		for i: int in rims.size():
			for point: Vector3 in rims[i]:
				var key := Vector3i((point * 500.0).round())
				var held: PackedInt32Array = seen.get(key, PackedInt32Array())
				held.append(i)
				seen[key] = held
		var left: Dictionary[int, bool] = {}
		for i: int in rims.size():
			left[i] = true
		while not left.is_empty():
			var open: Array[int] = [left.keys()[0]]
			left.erase(open[0])
			var part := PackedInt32Array()
			while not open.is_empty():
				var here: int = open.pop_back()
				part.append(here)
				for point: Vector3 in rims[here]:
					for other: int in seen[Vector3i((point * 500.0).round())]:
						if left.has(other):
							left.erase(other)
							open.append(other)
			parts.append(part)
		var right := plane.normal.cross(Vector3.BACK).normalized()
		var up := plane.normal.cross(right)
		for part: PackedInt32Array in parts:
			var flat := PackedVector2Array()
			for index: int in part:
				for point: Vector3 in rims[index]:
					flat.append(Vector2(point.dot(right), point.dot(up)))
			var hull := Geometry2D.convex_hull(flat)
			if hull.size() < 4:
				continue
			_facets(seat, plane, right, up, hull)

	func _facets(seat: Transform3D, plane: Plane, right: Vector3, up: Vector3, hull: PackedVector2Array) -> void:
		var middle := Vector2.ZERO
		for i: int in hull.size() - 1:
			middle += hull[i] / (hull.size() - 1)
		var rows := 4
		var sectors := 14
		var reach := PackedVector2Array()
		for i: int in sectors:
			var ray := Vector2.from_angle(TAU * i / sectors)
			var best := 0.0
			for k: int in hull.size() - 1:
				var met: Variant = Geometry2D.segment_intersects_segment(middle, middle + ray * 20.0, hull[k], hull[k + 1])
				if met != null:
					best = maxf(best, middle.distance_to(met as Vector2))
			reach.append(ray * best)
		for ring_at: int in rows:
			for i: int in sectors:
				var corners: Array[Vector3] = []
				for step: Vector2i in [Vector2i(ring_at, i), Vector2i(ring_at + 1, i), Vector2i(ring_at + 1, i + 1), Vector2i(ring_at, i + 1)]:
					var spot := middle + reach[step.y % sectors] * step.x / rows
					var key := (right * spot.x + up * spot.y).snappedf(0.02)
					var rough := 0.0 if step.x == rows else (_Gate.Work.noise(key.x * 3.1, key.z * 5.7) - 0.5) * 0.34
					var height := rough * (1.0 if plane.normal.y > 0.0 else -1.0)
					corners.append(seat * (right * spot.x + up * spot.y + plane.normal * (plane.d + height)))
				var toward := seat.basis * plane.normal
				tri("break", corners[0], corners[1], corners[2], toward)
				tri("break", corners[0], corners[2], corners[3], toward)

	func shards() -> void:
		for entry: Vector4 in [Vector4(5.0, -2.9, 0.34, 3), Vector4(3.9, -6.2, 0.42, 8), Vector4(3.0, -2.6, 0.2, 13), Vector4(5.0, -6.7, 0.25, 21), Vector4(2.2, -3.3, 0.14, 34)]:
			var foot := PackedVector3Array()
			var top := PackedVector3Array()
			for i: int in 5:
				var away := Vector2.from_angle(TAU * (i + 0.5 * _Gate.Work.noise(entry.w, i)) / 5.0) * entry.z * (0.8 + 0.5 * _Gate.Work.noise(entry.w, i + 9))
				foot.append(at(entry.x + away.x, entry.y + away.y, 0.0))
				top.append(at(entry.x + away.x * 0.6 + entry.z * 0.2, entry.y + away.y * 0.7, entry.z * (0.7 + 0.8 * _Gate.Work.noise(entry.w, i + 17))))
			var crown := at(entry.x, entry.y, entry.z)
			for i: int in 5:
				var j := (i + 1) % 5
				var out := (foot[i] + foot[j]) * 0.5 - at(entry.x, entry.y, 0.0)
				tri("break", foot[i], foot[j], top[j], out)
				tri("break", foot[i], top[j], top[i], out)
				tri("break", top[i], top[j], crown, Vector3.UP)

	func _hang(mesh: ArrayMesh, material: Material, name: String) -> MeshInstance3D:
		var instance := MeshInstance3D.new()
		instance.mesh = mesh
		instance.material_override = material
		instance.name = name
		root.add_child(instance)
		return instance

	func finish() -> void:
		for role: String in sheets:
			if sheets[role].count() > 0:
				triangles += sheets[role].count()
				_hang(sheets[role].mesh(materials[role]), materials[role], role)
		var night := StandardMaterial3D.new()
		night.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		night.albedo_color = Color.BLACK
		night.cull_mode = BaseMaterial3D.CULL_DISABLED
		var west := num("west")
		var east := num("east") + TypedRead.num(TypedRead.dict(data, "door"), "deep")
		var half := num("half") + 0.05
		var crown := num("lid")
		var sheet := GreatWay.Sheet.new()
		sheet.quad(at(west, -half, crown), at(east, -half, crown), at(east, half, crown), at(west, half, crown), Vector3.DOWN, 0.0)
		for x: float in [west, east]:
			sheet.quad(at(x, -half, 0), at(x, half, 0), at(x, half, crown), at(x, -half, crown), Vector3.RIGHT, 0.0)
		for n: float in [-half, half]:
			sheet.quad(at(west, n, 0), at(east, n, 0), at(east, n, crown), at(west, n, crown), Vector3.BACK, 0.0)
		_hang(sheet.mesh(night), night, "night").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func stone(folder: String, name: String, roughness: float) -> StandardMaterial3D:
	var picture := Image.load_from_file("%s/%s.png" % [folder, name])
	picture.generate_mipmaps()
	var made := StandardMaterial3D.new()
	made.albedo_texture = ImageTexture.create_from_image(picture)
	made.uv1_scale = Vector3.ONE / METRES
	made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	made.vertex_color_use_as_albedo = true
	made.roughness = roughness
	return made


static func looks(stones: Dictionary[String, StandardMaterial3D], roles: Dictionary, statue: StandardMaterial3D) -> Dictionary[String, Material]:
	var found: Dictionary[String, Material] = {}
	for role: String in ["body", "dark", "pale"]:
		found[role] = stones[TypedRead.text(roles, role)]
	var body := stones[TypedRead.text(roles, "body")]
	var broken := body.duplicate() as StandardMaterial3D
	broken.roughness = 0.92
	broken.albedo_color = Color(1.35, 1.35, 1.35)
	found["break"] = broken
	var joint := body.duplicate() as StandardMaterial3D
	joint.roughness = 0.95
	joint.albedo_color = Color(0.22, 0.22, 0.22)
	found["joint"] = joint
	var figure := statue.duplicate() as StandardMaterial3D
	figure.detail_albedo = body.albedo_texture
	figure.uv2_scale = Vector3.ONE / METRES
	figure.roughness = body.roughness
	found["figure"] = figure
	return found


static func carved(model: String) -> StandardMaterial3D:
	var scene := BodyModel.load_scene(model).instantiate()
	var instance := scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var source := instance.mesh.surface_get_material(0) as StandardMaterial3D
	var picture := source.albedo_texture.get_image()
	if picture.is_compressed():
		picture.decompress()
	picture.convert(Image.FORMAT_RGB8)
	var bytes := picture.get_data()
	if picture.has_mipmaps():
		bytes = bytes.slice(0, picture.get_width() * picture.get_height() * 3)
	var light := PackedByteArray()
	light.resize(floori(bytes.size() / 3.0))
	var total := 0.0
	for i: int in light.size():
		light[i] = roundi(bytes[i * 3] * 0.2126 + bytes[i * 3 + 1] * 0.7152 + bytes[i * 3 + 2] * 0.0722)
		total += light[i]
	var mean := total / light.size()
	for i: int in light.size():
		light[i] = clampi(roundi(light[i] / mean * 178.0), 30, 255)
	var grey := Image.create_from_data(picture.get_width(), picture.get_height(), false, Image.FORMAT_L8, light)
	grey.generate_mipmaps()
	var made := StandardMaterial3D.new()
	made.albedo_texture = ImageTexture.create_from_image(grey)
	made.albedo_color = Color(1.3, 1.3, 1.3)
	made.normal_enabled = source.normal_enabled
	made.normal_texture = source.normal_texture
	made.vertex_color_use_as_albedo = true
	made.detail_enabled = true
	made.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
	made.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2
	scene.free()
	return made


static func build(data: Dictionary, materials: Dictionary[String, Material], statue: _Gate.Figure, torch: bool, slabs: bool) -> Work:
	var work := Work.new(data, materials, statue, torch)
	work.ground(slabs)
	work.walls()
	work.vault()
	work.statues()
	work.shards()
	work.finish()
	return work
