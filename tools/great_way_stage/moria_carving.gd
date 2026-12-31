extends RefCounted

const GreatWay = preload("res://src/runtime/rooms/great_way.gd")
const PIECE := 1.5
const CLIP := 0.11
const COURSES: Array[float] = [0.25, 0.33, 0.42]
const ARMS: Array[String] = ["Arm", "ForeArm", "Hand"]


class Carver extends RefCounted:
	var root: Node3D
	var light: Callable
	var sheets: Dictionary[String, GreatWay.Sheet] = {}
	var materials: Dictionary[String, Material]
	var triangles := 0
	var wall_line := INF

	func _init(onto: Node3D, looks: Dictionary[String, Material]) -> void:
		root = onto
		materials = looks
		for role: String in ["body", "dark", "pale", "break", "joint"]:
			sheets[role] = GreatWay.Sheet.new()

	static func noise(a: float, b: float) -> float:
		return fposmod(sin(a * 12.9898 + b * 78.233) * 43758.5453, 1.0)

	func at(x: float, n: float, y: float) -> Vector3:
		return Vector3(x, y, -n)

	func light_at(spot: Vector3) -> float:
		return light.call(spot)

	func tri(role: String, a: Vector3, b: Vector3, c: Vector3, toward: Vector3, shade: float = 1.0) -> void:
		if minf(absf(a.z), minf(absf(b.z), absf(c.z))) > wall_line:
			return
		sheets[role].triangle(a, b, c, toward, Vector3(light_at(a), light_at(b), light_at(c)) * shade)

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

	func pier(x: float, n: float, floor_at: float, high: float, size: Dictionary, grow: float = 1.0, cut: float = INF) -> void:
		var centre := Vector2(x, n)
		var shaft := TypedRead.num(size, "shaft") * grow
		var foot := TypedRead.num(size, "foot") * grow
		var head := TypedRead.num(size, "head") * grow
		var low := TypedRead.num(size, "foot_high") * grow
		var top := high - TypedRead.num(size, "head_high") * grow
		var clip := shaft * 2.0 * CLIP
		var rim := 0.12 * grow
		var under: Array[Vector3] = [Vector3(0.0, foot, rim), Vector3(low * 0.6, foot, rim), Vector3(low * 0.64, foot - 0.05 * grow, rim),
			Vector3(low * 0.64, foot - 0.13 * grow, rim), Vector3(low * 0.75, foot - 0.13 * grow, rim), Vector3(low * 0.75, foot - 0.06 * grow, rim),
			Vector3(low * 0.84, foot - 0.06 * grow, rim), Vector3(low, shaft, clip)]
		for i: int in under.size():
			under[i].x += floor_at
		low += floor_at
		turned("dark", centre, under, Vector2.ZERO)
		_shaft(centre, shaft, clip, low, minf(top, low + cut), grow)
		if low + cut < top:
			var open := ring(centre, Vector2.ONE * shaft, clip, low + cut)
			for i: int in open.size():
				tri("break", at(x, n, low + cut), open[i], open[(i + 1) % open.size()], Vector3.UP)
			return
		var over: Array[Vector3] = [Vector3(top, shaft, clip)]
		var y := top
		for step: int in 3:
			var reach := lerpf(shaft, head, (step + 1) / 3.0)
			var rise := (high - top) * COURSES[step]
			over.append(Vector3(y + rise * 0.3, reach, rim))
			over.append(Vector3(y + rise, reach, rim))
			y += rise
			over.append(Vector3(y, reach - 0.04 * grow, rim))
		turned("body", centre, over, Vector2.ZERO)
		var lid := ring(centre, Vector2.ONE * (head - 0.04 * grow), rim, y)
		for i: int in lid.size():
			tri("body", at(x, n, y), lid[i], lid[(i + 1) % lid.size()], Vector3.UP)

	func _shaft(centre: Vector2, half: float, clip: float, low: float, top: float, grow: float) -> void:
		var wide := half * 0.085
		var deep := 0.1 * grow
		var axis := half * 0.55
		for normal: Vector2 in [Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0), Vector2(0, -1)]:
			var side := Vector2(-normal.y, normal.x)
			for middle: float in [-axis, axis]:
				var left := centre + normal * half + side * (middle - wide)
				var right := centre + normal * half + side * (middle + wide)
				var inner := normal * deep
				for y: float in [low, top]:
					face("body", at(left.x, left.y, y), at(right.x, right.y, y), at(right.x - inner.x, right.y - inner.y, y),
						at(left.x - inner.x, left.y - inner.y, y), Vector3.UP if y == low else Vector3.DOWN, 0.5)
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

	func half_of(figure: Figure, plane: Plane) -> PackedVector3Array:
		var found := PackedVector3Array()
		for index: int in figure.order:
			if not plane.is_point_over(figure.points[index]):
				found.append(figure.points[index])
		return found

	func standing(figure: Figure, plane: Plane) -> PackedInt32Array:
		var owner: Dictionary[Vector3i, Vector3i] = {}
		var floors: Dictionary[Vector3i, float] = {}
		var held: Array[Vector3i] = []
		for i: int in range(0, figure.order.size(), 3):
			var keys: Array[Vector3i] = []
			for k: int in 3:
				var point := figure.points[figure.order[i + k]]
				if plane.distance_to(point) <= 0.0:
					var key := Vector3i((point * 500.0).round())
					if not owner.has(key):
						owner[key] = key
						floors[key] = point.y
					keys.append(_first(owner, key))
			for key: Vector3i in keys:
				var one := _first(owner, keys[0])
				var other := _first(owner, key)
				if one != other:
					owner[other] = one
					floors[one] = minf(floors[one], floors[other])
			held.append(keys[0] if not keys.is_empty() else Vector3i.MAX)
		var found := PackedInt32Array()
		for i: int in held.size():
			if held[i] != Vector3i.MAX and floors[_first(owner, held[i])] < 0.15:
				found.append_array(figure.order.slice(i * 3, i * 3 + 3))
		return found

	func _first(owner: Dictionary[Vector3i, Vector3i], key: Vector3i) -> Vector3i:
		var here := key
		while owner[here] != here:
			owner[here] = owner[owner[here]]
			here = owner[here]
		return here

	func stand(figure: Figure, seat: Transform3D, plane: Plane, name: String, rooted: bool = false) -> void:
		var order := standing(figure, plane) if rooted else figure.order
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rims: Array[PackedVector3Array] = []
		for i: int in range(0, order.size(), 3):
			var shape: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array()]
			var spots := PackedVector2Array()
			var rim := PackedVector3Array()
			for k: int in 3:
				var a := order[i + k]
				var b := order[i + (k + 1) % 3]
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
					var tone := light_at(placed)
					tool.set_color(Color(tone, tone, tone))
					tool.set_uv(spots[corner])
					tool.set_uv2(GreatWay.Sheet.seat_of(shape[0][corner], normal))
					tool.set_normal((seat.basis * shape[1][corner]).normalized())
					tool.add_vertex(placed)
				triangles += 1
		tool.generate_tangents()
		hang_up(GpuReadback.made(tool), materials["figure"], name)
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
					var rough := 0.0 if step.x == rows else (noise(key.x * 3.1, key.z * 5.7) - 0.5) * minf(0.3, reach[step.y % sectors].length() * 0.35)
					var height := rough * (1.0 if plane.normal.y > 0.0 else -1.0)
					corners.append(seat * (right * spot.x + up * spot.y + plane.normal * (plane.d + height)))
				var toward := seat.basis * plane.normal
				tri("break", corners[0], corners[1], corners[2], toward)
				tri("break", corners[0], corners[2], corners[3], toward)

	func hang_up(mesh: ArrayMesh, material: Material, name: String) -> MeshInstance3D:
		var instance := MeshInstance3D.new()
		instance.mesh = mesh
		instance.material_override = material
		instance.name = name
		root.add_child(instance)
		return instance

	func joints(held: Dictionary, west: float, east: float, half: float, floor_at: float, shade: float = 1.0) -> void:
		var long := TypedRead.num(held, "long")
		var wide := TypedRead.num(held, "wide")
		var joint := TypedRead.num(held, "joint") * 0.5
		var lift := floor_at + 0.004
		var rows := ceili(half * 2.0 / wide) | 1
		for row: int in rows:
			var n := -wide * rows * 0.5 + wide * row
			var next := minf(n + wide, half)
			if row > 0:
				face("joint", at(west, n - joint, lift), at(east, n - joint, lift), at(east, n + joint, lift), at(west, n + joint, lift), Vector3.UP, shade)
			var x := west + long * (0.5 if row % 2 == 1 else 1.0)
			while x < east - 0.3:
				face("joint", at(x - joint, maxf(n, -half), lift), at(x + joint, maxf(n, -half), lift), at(x + joint, next, lift), at(x - joint, next, lift), Vector3.UP, shade)
				x += long

	func hang_all() -> void:
		for role: String in sheets:
			if sheets[role].count() > 0:
				triangles += sheets[role].count()
				hang_up(sheets[role].mesh(materials[role]), materials[role], role)


class Figure extends RefCounted:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var order := PackedInt32Array()
	var material: Material

	func _init(held: Dictionary) -> void:
		var model := BodyModel.load_scene(TypedRead.text(held, "model")).instantiate()
		var instance := model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		var skeleton := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		var faces := GpuReadback.arrays(instance.mesh, 0)
		points = faces[Mesh.ARRAY_VERTEX]
		normals = faces[Mesh.ARRAY_NORMAL]
		uvs = faces[Mesh.ARRAY_TEX_UV]
		order = faces[Mesh.ARRAY_INDEX]
		lower_arms(instance.skin, skeleton, faces, deg_to_rad(TypedRead.num(held, "arms_down")))
		var source := instance.mesh.surface_get_material(0) as StandardMaterial3D
		material = Palette.shade(source, Color.WHITE)
		var low := INF
		var top := -INF
		for point: Vector3 in points:
			low = minf(low, point.y)
			top = maxf(top, point.y)
		var grow := TypedRead.num(held, "high") / (top - low)
		for i: int in points.size():
			points[i] = (points[i] - Vector3.UP * low) * grow
		model.free()

	func lower_arms(skin: Skin, skeleton: Skeleton3D, faces: Array, angle: float) -> void:
		var bones: PackedInt32Array = faces[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = faces[Mesh.ARRAY_WEIGHTS]
		var per := weights.size() / points.size()
		for side: String in ["Left", "Right"]:
			var chain := PackedInt32Array()
			var pivot := Vector3.ZERO
			for bind: int in skin.get_bind_count():
				var bone := String(skin.get_bind_name(bind))
				if bone.is_empty():
					bone = skeleton.get_bone_name(skin.get_bind_bone(bind))
				for part: String in ARMS:
					if bone == side + part:
						chain.append(bind)
						if part == "Arm":
							pivot = skin.get_bind_pose(bind).affine_inverse().origin
			var turn := angle * -signf(pivot.x)
			for i: int in points.size():
				var share := 0.0
				for k: int in per:
					if bones[i * per + k] in chain:
						share += weights[i * per + k]
				if share <= 0.0:
					continue
				var bent := Basis(Vector3.BACK, turn * share)
				points[i] = pivot + bent * (points[i] - pivot)
				normals[i] = bent * normals[i]

	func cut(low: float, high: float) -> PackedInt32Array:
		var chosen := PackedInt32Array()
		for i: int in range(0, order.size(), 3):
			var middle := (points[order[i]].y + points[order[i + 1]].y + points[order[i + 2]].y) / 3.0
			if middle >= low and middle < high:
				chosen.append_array(order.slice(i, i + 3))
		return chosen

	func bounds(seat: Transform3D, low: float, high: float) -> AABB:
		var box := AABB()
		var first := true
		for index: int in cut(low, high):
			var point := points[index]
			box = AABB(seat * point, Vector3.ZERO) if first else box.expand(seat * point)
			first = false
		return box
