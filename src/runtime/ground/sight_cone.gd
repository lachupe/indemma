class_name SightCone
extends RefCounted

const MIDDLE: float = 0.85
const FOCUS_OVER: float = 0.7
const FLOOR_SLOP: float = 0.15
const RADIUS: float = 6.0
const AT_EYE: float = 0.15
const CORE: float = 0.6
const KNEE: float = 0.1
const PLATE: float = 0.5
const PLATE_STEP: float = 0.25
const NO_PLATE: float = -1.0e6

class Props:
	const RADIUS: float = 1.6
	const CORE: float = 0.75
	const SPARE: float = 0.35
	const KNEE: float = 0.375
	const LOOSE_WIDEST: float = 3.0
	const LOOSE_SLENDER: float = 2.5

	static func radius_for(scale: float, first_person: bool) -> float:
		return 0.0 if first_person else RADIUS * scale

	static func amount(eye: Vector3, target: Vector3, width: float, point: Vector3) -> float:
		return SightCone.cone_amount(eye, target, width, point, CORE, SPARE)

	static func thinned_out(eye: Vector3, target: Vector3, width: float, point: Vector3) -> float:
		if point.y < target.y - KNEE * width:
			return 0.0
		return (1.0 - SightCone.House.FAINT) * amount(eye, target, width, point)

	static func free_standing(size: Vector3) -> bool:
		var widest: float = maxf(absf(size.x), absf(size.z))
		return widest <= LOOSE_WIDEST and widest <= LOOSE_SLENDER * minf(absf(size.x), absf(size.z))

class Model:
	const MARGIN: float = 0.3
	const CAP_MARGIN: float = 1.5
	const FIGURE_HEIGHTS: Array[float] = [0.1, SightCone.MIDDLE, 1.65]

	static func covers(pieces: Array, from: Vector3, feet: Vector3) -> bool:
		var aim: Vector3 = SightCone.figure(feet)
		for piece: Variant in pieces:
			if not piece is MeshInstance3D:
				continue
			var view: MeshInstance3D = piece
			if view.mesh == null or view.mesh.get_surface_count() == 0:
				continue
			var shape: TriangleMesh = GpuReadback.triangles(view.mesh)
			var local: Transform3D = view.global_transform.affine_inverse()
			if not shape.intersect_segment(local * from, local * aim).is_empty():
				return true
		return false

	static func covers_figure(pieces: Array, from: Vector3, focus: Vector3) -> bool:
		var feet: Vector3 = focus + Vector3.DOWN * SightCone.FOCUS_OVER
		for height: float in FIGURE_HEIGHTS:
			if covers(pieces, from, feet + Vector3.UP * (height - SightCone.MIDDLE)):
				return true
		return false

	static func blocks(pieces: Array, extent: AABB, placement: Transform3D, from: Vector3, to: Vector3) -> bool:
		var inverse: Transform3D = placement.affine_inverse()
		var margin: float = MARGIN / maxf(placement.basis.get_scale().x, 0.001)
		var box := AABB(extent.position - Vector3(margin, 0.0, margin), extent.size + Vector3(margin * 2.0, 0.0, margin * 2.0))
		if box.has_point(inverse * from):
			return true
		var feet: Vector3 = to + Vector3.DOWN * SightCone.FOCUS_OVER
		for height: float in FIGURE_HEIGHTS:
			if box.intersects_segment(inverse * from, inverse * (feet + Vector3.UP * height)) != null:
				return covers_figure(pieces, from, to)
		return false

	static func blocks_box(box: AABB, from: Vector3, to: Vector3) -> bool:
		var grown: AABB = box.grow(CAP_MARGIN)
		return grown.has_point(from) or grown.intersects_segment(from, to) != null

class Upper:
	const ENTER_MARGIN: float = 0.35
	const EXIT_MARGIN: float = 0.95

class Wall:
	const HEIGHT: float = 3.2
	const SCREEN_SHARE: float = 0.055
	const PLANE_SLOP: float = 0.03

	static func fades(camera: Camera3D, from: Vector3, to: Vector3, normal: Vector3, subject: Vector3, transparent: bool, scale: float = 1.0) -> bool:
		if not transparent:
			return false
		var plane: Vector3 = (from + to) * 0.5
		var eye: Vector3 = camera.get_camera_transform().origin
		if normal.dot(eye - plane) * normal.dot(subject - plane) >= -PLANE_SLOP * scale * scale:
			return false
		var tall: float = HEIGHT * scale
		if camera.is_position_behind(plane + Vector3.UP * (tall * 0.5)):
			return false
		var screen: float = maxf(1.0, camera.get_viewport().get_visible_rect().size.y)
		if camera.unproject_position(plane).distance_to(camera.unproject_position(plane + Vector3.UP * tall)) / screen <= SCREEN_SHARE:
			return false
		return SightCone.covers_span(eye, subject, SightCone.radius(scale, false), from, to)

	static func top_held(group: Node3D, meshes: Callable) -> float:
		var held: Vector2 = group.get_meta("wall_top", Vector2(-1.0, 0.0))
		if int(held.x) != group.get_child_count():
			var pieces: Array = meshes.call(group)
			held = Vector2(group.get_child_count(), top_of(pieces))
			group.set_meta("wall_top", held)
		return held.y

	static func top_of(pieces: Array) -> float:
		var top: float = -INF
		for piece: Variant in pieces:
			if not is_instance_valid(piece):
				continue
			if piece is MeshInstance3D:
				var single: MeshInstance3D = piece
				if single.mesh != null:
					top = maxf(top, (single.global_transform * single.mesh.get_aabb()).end.y)
			elif piece is MultiMeshInstance3D:
				var batch: MultiMeshInstance3D = piece
				var multi: MultiMesh = batch.multimesh
				if multi == null or multi.mesh == null or multi.instance_count == 0:
					continue
				if BatchPoses.has(batch):
					var shape: AABB = multi.mesh.get_aabb()
					for pose: Transform3D in BatchPoses.of(batch):
						top = maxf(top, (batch.global_transform * (pose * shape)).end.y)
					continue
				var box: AABB = batch.custom_aabb
				if box.size == Vector3.ZERO:
					box = batch.get_aabb()
				if box.size == Vector3.ZERO:
					return INF
				top = maxf(top, (batch.global_transform * box).end.y)
		return INF if top == -INF else top

class House:
	const WIDE: float = 1.32
	const TALL: float = 1.08
	const CLEAR: float = 0.9
	const SOLID: float = 1.2
	const SOLID_SQUARED: float = 1.44
	const FAINT: float = 0.24
	const SILL: float = 0.15

	static func under_sill(eye: Vector3, target: Vector3, width: float, point: Vector3) -> bool:
		var sill: float = target.y - SILL * width
		return point.y < sill and eye.y > sill

class Land:
	const RADIUS: float = 4.0
	const WIDENS: float = 0.06
	const PARALLEL_TIMES: float = 2.0
	const DEPTH_LOW: float = 0.3
	const FROM_LOW: float = 1.0
	const FULL_LOW: float = 2.5
	const DEPTH_HIGH: float = 1.6
	const FROM_HIGH: float = 4.0
	const FULL_HIGH: float = 10.0

	static func cut(material: ShaderMaterial, low: bool) -> void:
		material.set_shader_parameter("cut_width", Vector3(RADIUS, WIDENS, PARALLEL_TIMES))
		material.set_shader_parameter("cut_under", DEPTH_LOW if low else DEPTH_HIGH)
		material.set_shader_parameter("cut_away", Vector2(FROM_LOW, FULL_LOW) if low else Vector2(FROM_HIGH, FULL_HIGH))

class Cave:
	const RADIUS: float = 4.0
	const RADIUS_MOST: float = 9.0
	const THIRD_SHARE: float = 0.2

	static func third_radius(distance: float) -> float:
		return clampf(distance * THIRD_SHARE, RADIUS, RADIUS_MOST)

static func figure(feet: Vector3, scale: float = 1.0) -> Vector3:
	return feet + Vector3.UP * MIDDLE * scale

static func radius(scale: float, first_person: bool) -> float:
	return 0.0 if first_person else RADIUS * scale

static func cone_at(eye: Vector3, target: Vector3, width: float, point: Vector3, spare: float = 0.0) -> Vector2:
	var line: Vector3 = target - eye
	var length: float = line.length()
	if width <= 0.0 or length < 0.001:
		return Vector2(INF, 0.0)
	var along: float = (point - eye).dot(line) / length
	if along <= 0.0 or along >= length - spare * width:
		return Vector2(INF, 0.0)
	var reach: float = width * (AT_EYE + along / length)
	return Vector2((point - (eye + line * (along / length))).length(), reach)

static func cone_amount(eye: Vector3, target: Vector3, width: float, point: Vector3, core: float, spare: float = 0.0) -> float:
	var cone: Vector2 = cone_at(eye, target, width, point, spare)
	if cone.y <= 0.0:
		return 0.0
	return 1.0 - smoothstep(core * cone.y, cone.y, cone.x)

static func amount(eye: Vector3, target: Vector3, width: float, point: Vector3) -> float:
	return cone_amount(eye, target, width, point, CORE)

static func left_out(eye: Vector3, target: Vector3, width: float, prop_width: float, point: Vector3, in_the_way: float) -> float:
	return maxf(Props.amount(eye, target, prop_width, point), amount(eye, target, width, point)) * (1.0 - in_the_way)

static func plate_step(height: float) -> float:
	return ceilf(height / PLATE_STEP - 0.001) * PLATE_STEP

static func plate_out(back_face: bool, faces_up: bool, height: float, plate_top: float) -> bool:
	return back_face and faces_up and height < plate_top

static func under_feet(top: float, subject: Vector3, scale: float) -> bool:
	return top <= subject.y - (FOCUS_OVER - FLOOR_SLOP) * scale

static func house_amount(eye: Vector3, target: Vector3, width: float, point: Vector3) -> float:
	return 0.0 if point.y < target.y - KNEE * width else amount(eye, target, width, point)

static func covers_box(eye: Vector3, target: Vector3, width: float, box: AABB) -> bool:
	var length: float = eye.distance_to(target)
	if width <= 0.0 or length < 0.001 or under_feet(box.end.y, target, width / RADIUS):
		return false
	var steps: int = clampi(ceili(length / 2.0), 2, 64)
	for step: int in range(steps):
		var near: Vector3 = eye.lerp(target, float(step) / steps)
		var far: Vector3 = eye.lerp(target, float(step + 1) / steps)
		var reach: float = width * (AT_EYE + float(step + 1) / steps)
		var widened := AABB(box.position - Vector3(reach, 0.0, reach), box.size + Vector3(reach, 0.0, reach) * 2.0)
		if widened.has_point(near) or widened.has_point(far) or widened.intersects_segment(near, far) != null:
			return true
	return false

static func covers_span(eye: Vector3, target: Vector3, width: float, from: Vector3, to: Vector3) -> bool:
	if width <= 0.0:
		return false
	var start := Vector2(eye.x, eye.z)
	var end := Vector2(target.x, target.z)
	var a := Vector2(from.x, from.z)
	var b := Vector2(to.x, to.z)
	var far: float = width * (AT_EYE + 1.0)
	if start.distance_to(end) < 0.001:
		return Geometry2D.get_closest_point_to_segment(end, a, b).distance_to(end) <= far
	var across: Vector2 = (end - start).normalized().orthogonal()
	var near: float = width * AT_EYE
	var outline := PackedVector2Array([start - across * near, start + across * near, end + across * far, end - across * far])
	if Geometry2D.is_point_in_polygon(a, outline) or Geometry2D.is_point_in_polygon(b, outline):
		return true
	for corner: int in range(outline.size()):
		if Geometry2D.segment_intersects_segment(a, b, outline[corner], outline[(corner + 1) % outline.size()]) != null:
			return true
	return false

var _line := Vector4(INF, INF, INF, INF)
var _figure := Vector3(INF, INF, INF)
var _foliage := Vector4(INF, INF, INF, INF)
var _all: bool = false

func send(camera: Camera3D, feet: Vector3, scale: float, first_person: bool, third_person: bool) -> void:
	if third_person != _all:
		_all = third_person
		RenderingServer.global_shader_parameter_set("sight_all", third_person)
	var eye: Vector3 = camera.global_position + camera.global_basis.x * camera.h_offset + camera.global_basis.y * camera.v_offset
	var line := Vector4(eye.x, eye.y, eye.z, Props.radius_for(scale, first_person))
	if not line.is_equal_approx(_line):
		_line = line
		RenderingServer.global_shader_parameter_set("sight_line", line)
	var leaves := Vector4(eye.x, eye.y, eye.z, radius(scale, first_person))
	if not leaves.is_equal_approx(_foliage):
		_foliage = leaves
		RenderingServer.global_shader_parameter_set("foliage_line", leaves)
	var middle: Vector3 = figure(feet, scale)
	if not middle.is_equal_approx(_figure):
		_figure = middle
		RenderingServer.global_shader_parameter_set("sight_figure", middle)
