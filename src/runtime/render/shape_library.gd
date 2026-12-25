class_name ShapeLibrary
extends RefCounted

const STEP: String = "%.4f"
const ROUND_GAP: float = 0.002
const ROUND_MIN: int = 8
const ROUND_MAX: int = 32

var _meshes: Dictionary[String, Mesh] = {}
var asked: int = 0

func box(size: Vector3) -> BoxMesh:
	var key: String = "box|" + _v(size)
	var found := _found(key) as BoxMesh
	if found != null:
		return found
	var made: BoxMesh = make_box(size)
	_meshes[key] = made
	return made

func cylinder(bottom: float, top: float, height: float, radial_segments: int = -1, rings: int = -1) -> CylinderMesh:
	var key: String = "cyl|%s|%s|%s|%d|%d" % [STEP % bottom, STEP % top, STEP % height, radial_segments, rings]
	var found := _found(key) as CylinderMesh
	if found != null:
		return found
	var made: CylinderMesh = make_cylinder(bottom, top, height, radial_segments, rings)
	_meshes[key] = made
	return made

func sphere(radius: float, height: float, radial_segments: int = -1, rings: int = -1, hemisphere: bool = false) -> SphereMesh:
	var key: String = "sph|%s|%s|%d|%d|%s" % [STEP % radius, STEP % height, radial_segments, rings, hemisphere]
	var found := _found(key) as SphereMesh
	if found != null:
		return found
	var made: SphereMesh = make_sphere(radius, height, radial_segments, rings, hemisphere)
	_meshes[key] = made
	return made

func capsule(radius: float, height: float) -> CapsuleMesh:
	var key: String = "cap|%s|%s" % [STEP % radius, STEP % height]
	var found := _found(key) as CapsuleMesh
	if found != null:
		return found
	var made: CapsuleMesh = make_capsule(radius, height)
	_meshes[key] = made
	return made

func plane(size: Vector2) -> PlaneMesh:
	var key: String = "plane|%s|%s" % [STEP % size.x, STEP % size.y]
	var found := _found(key) as PlaneMesh
	if found != null:
		return found
	var made: PlaneMesh = make_plane(size)
	_meshes[key] = made
	return made

func quad(size: Vector2, centre: Vector3 = Vector3.ZERO) -> QuadMesh:
	var key: String = "quad|%s|%s|%s" % [STEP % size.x, STEP % size.y, _v(centre)]
	var found := _found(key) as QuadMesh
	if found != null:
		return found
	var made: QuadMesh = make_quad(size, centre)
	_meshes[key] = made
	return made

func torus(inner: float, outer: float, rings: int = -1, ring_segments: int = -1) -> TorusMesh:
	var key: String = "tor|%s|%s|%d|%d" % [STEP % inner, STEP % outer, rings, ring_segments]
	var found := _found(key) as TorusMesh
	if found != null:
		return found
	var made: TorusMesh = make_torus(inner, outer, rings, ring_segments)
	_meshes[key] = made
	return made

func built(key: String, make: Callable) -> Mesh:
	var found: Mesh = _found("built|" + key)
	if found != null:
		return found
	KitLoad.open_scope()
	var made: Mesh = make.call()
	var handed: PackedStringArray = KitLoad.close_scope()
	if not handed.is_empty():
		push_error("ShapeLibrary.built(%s) was made of a stand-in (%s): a mesh made of a model file is ModelMeshes.of()'s" % [key, handed[0]])
		return made
	_meshes["built|" + key] = made
	return made

func has_built(key: String) -> bool:
	return _found("built|" + key) != null

static func make_box(size: Vector3) -> BoxMesh:
	var made := BoxMesh.new()
	made.size = size
	return made

static func make_cylinder(bottom: float, top: float, height: float, radial_segments: int = -1, rings: int = -1) -> CylinderMesh:
	var made := CylinderMesh.new()
	made.bottom_radius = bottom
	made.top_radius = top
	made.height = height
	made.radial_segments = radial_segments if radial_segments >= 0 else round_segments(maxf(bottom, top))
	if rings >= 0:
		made.rings = rings
	return made

static func make_sphere(radius: float, height: float, radial_segments: int = -1, rings: int = -1, hemisphere: bool = false) -> SphereMesh:
	var made := SphereMesh.new()
	made.radius = radius
	made.height = height
	made.radial_segments = radial_segments if radial_segments >= 0 else round_segments(maxf(radius, height * 0.5))
	made.rings = rings if rings >= 0 else made.radial_segments / 2 - 1
	made.is_hemisphere = hemisphere
	return made

static func make_torus(inner: float, outer: float, rings: int = -1, ring_segments: int = -1) -> TorusMesh:
	var made := TorusMesh.new()
	made.inner_radius = inner
	made.outer_radius = outer
	made.rings = rings if rings >= 0 else round_segments(outer)
	made.ring_segments = ring_segments if ring_segments >= 0 else round_segments((outer - inner) * 0.5)
	return made

static func make_prism(size: Vector3) -> PrismMesh:
	var made := PrismMesh.new()
	made.size = size
	return made

static func make_plane(size: Vector2, subdivide: int = -1) -> PlaneMesh:
	var made := PlaneMesh.new()
	made.size = size
	if subdivide >= 0:
		made.subdivide_width = subdivide
		made.subdivide_depth = subdivide
	return made

static func make_quad(size: Vector2, centre: Vector3 = Vector3.ZERO) -> QuadMesh:
	var made := QuadMesh.new()
	made.size = size
	made.center_offset = centre
	return made

static func make_capsule(radius: float, height: float) -> CapsuleMesh:
	var made := CapsuleMesh.new()
	made.radius = radius
	made.height = height
	made.radial_segments = round_segments(radius)
	made.rings = made.radial_segments / 4 - 1
	return made

static func round_segments(radius: float) -> int:
	var needed: float = PI / acos(1.0 - ROUND_GAP / maxf(radius, ROUND_GAP))
	return clampi(ceili(needed / 4.0) * 4, ROUND_MIN, ROUND_MAX)

func size() -> int:
	return _meshes.size()

func _found(key: String) -> Mesh:
	assert(Threads.main(), "ShapeLibrary is main-thread only")
	asked += 1
	return _meshes.get(key) as Mesh

static func _v(value: Vector3) -> String:
	return "%s|%s|%s" % [STEP % value.x, STEP % value.y, STEP % value.z]
