class_name ShapeLibrary
extends RefCounted

# The procedural shapes the built props are drawn with -- a box, a cylinder, a sphere, a capsule, a torus -- one mesh
# per set of parameters, shared by every piece that asks for the same one (TODO P.1, docs/current/world-streaming.md, "Batching"; landing
# L1). RoomObjectView made a new BoxMesh, CylinderMesh or SphereMesh for every piece: Bree's 1,686 prop pieces held
# 1,328 meshes, each with its own vertex buffers on the GPU and its own build, where they are 220 shapes. Shared, they
# cost less memory and less time to build, and they are what a later landing can draw as one MultiMesh per shape and
# block (L5): a MultiMesh instances one mesh, so pieces holding equal but distinct meshes could not join one.
#
# The contract, as MaterialLibrary's: a mesh from here is shared, so nothing changes it after it is handed out. A
# piece that wants another shape asks for other parameters; a piece that wants it bigger asks for the bigger shape,
# not for a scale (a scale would stretch the shape's UVs and its normals' grain, and change what the props' tests and
# tooltips measure). Nothing is normalised: each set of parameters is its own mesh, exactly as it was built before.
#
# Keys are the class and the parameters at 0.1 mm, so that a size worked out in floats (0.13 - i * 0.012) finds the
# shape asked for before with the same literal; the first parameters asked for in a step are the ones built, at most
# 0.05 mm from any other in it.
#
# The one instance is owned by MaterialLibrary's cache (MaterialLibrary.shapes()), main thread only, and goes with
# MaterialLibrary.clear(): no static var of its own. The pieces already built keep the meshes they hold.

## The parameters' step in the key: 0.1 mm.
const STEP: String = "%.4f"

var _meshes: Dictionary[String, Mesh] = {}
## How many shapes were asked for, for the tests and the probe (the misses are size()).
var asked: int = 0

## A box `size` across, as BoxMesh.new() with that size.
func box(size: Vector3) -> BoxMesh:
	var key: String = "box|" + _v(size)
	var found := _found(key) as BoxMesh
	if found != null:
		return found
	var made: BoxMesh = make_box(size)
	_meshes[key] = made
	return made

## A cylinder, or a cone cut off where `top` differs from `bottom`, as CylinderMesh.new() with these. A segment or ring
## count left at -1 is the mesh's own default, here and below.
func cylinder(bottom: float, top: float, height: float, radial_segments: int = -1, rings: int = -1) -> CylinderMesh:
	var key: String = "cyl|%s|%s|%s|%d|%d" % [STEP % bottom, STEP % top, STEP % height, radial_segments, rings]
	var found := _found(key) as CylinderMesh
	if found != null:
		return found
	var made: CylinderMesh = make_cylinder(bottom, top, height, radial_segments, rings)
	_meshes[key] = made
	return made

## A sphere, squashed where `height` is not twice `radius`, or its upper half, as SphereMesh.new() with these.
func sphere(radius: float, height: float, radial_segments: int = -1, rings: int = -1, hemisphere: bool = false) -> SphereMesh:
	var key: String = "sph|%s|%s|%d|%d|%s" % [STEP % radius, STEP % height, radial_segments, rings, hemisphere]
	var found := _found(key) as SphereMesh
	if found != null:
		return found
	var made: SphereMesh = make_sphere(radius, height, radial_segments, rings, hemisphere)
	_meshes[key] = made
	return made

## A capsule, as CapsuleMesh.new() with these (its own segments).
func capsule(radius: float, height: float) -> CapsuleMesh:
	var key: String = "cap|%s|%s" % [STEP % radius, STEP % height]
	var found := _found(key) as CapsuleMesh
	if found != null:
		return found
	var made := CapsuleMesh.new()
	made.radius = radius
	made.height = height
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

## A ring, as TorusMesh.new() with these.
func torus(inner: float, outer: float, rings: int = -1, ring_segments: int = -1) -> TorusMesh:
	var key: String = "tor|%s|%s|%d|%d" % [STEP % inner, STEP % outer, rings, ring_segments]
	var found := _found(key) as TorusMesh
	if found != null:
		return found
	var made: TorusMesh = make_torus(inner, outer, rings, ring_segments)
	_meshes[key] = made
	return made

## A mesh built in code elsewhere, by its maker's own key (WallPieces' wall pieces, TODO Y.21): made by `make` the first
## time it is asked for, then shared as every shape here is.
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

## Whether built() holds the mesh of `key` already.
func has_built(key: String) -> bool:
	return _found("built|" + key) != null

## A new box `size` across, not shared: the primitive builders, for a caller that keeps its own cache or changes the
## mesh it gets (WeaponProps gives each tinted shape its material). Each is the mesh the shared one above is.
static func make_box(size: Vector3) -> BoxMesh:
	var made := BoxMesh.new()
	made.size = size
	return made

## A new cylinder or cut cone, not shared (make_box()); a segment or ring count of -1 is the mesh's own default.
static func make_cylinder(bottom: float, top: float, height: float, radial_segments: int = -1, rings: int = -1) -> CylinderMesh:
	var made := CylinderMesh.new()
	made.bottom_radius = bottom
	made.top_radius = top
	made.height = height
	if radial_segments >= 0:
		made.radial_segments = radial_segments
	if rings >= 0:
		made.rings = rings
	return made

## A new sphere, not shared (make_box()).
static func make_sphere(radius: float, height: float, radial_segments: int = -1, rings: int = -1, hemisphere: bool = false) -> SphereMesh:
	var made := SphereMesh.new()
	made.radius = radius
	made.height = height
	if radial_segments >= 0:
		made.radial_segments = radial_segments
	if rings >= 0:
		made.rings = rings
	made.is_hemisphere = hemisphere
	return made

## A new ring, not shared (make_box()).
static func make_torus(inner: float, outer: float, rings: int = -1, ring_segments: int = -1) -> TorusMesh:
	var made := TorusMesh.new()
	made.inner_radius = inner
	made.outer_radius = outer
	if rings >= 0:
		made.rings = rings
	if ring_segments >= 0:
		made.ring_segments = ring_segments
	return made

## A new wedge `size` across, not shared (make_box()).
static func make_prism(size: Vector3) -> PrismMesh:
	var made := PrismMesh.new()
	made.size = size
	return made

## A new flat square or rectangle, not shared (make_box()): a plane `size` across lying flat, cut `subdivide` times each
## way where that is 0 or more.
static func make_plane(size: Vector2, subdivide: int = -1) -> PlaneMesh:
	var made := PlaneMesh.new()
	made.size = size
	if subdivide >= 0:
		made.subdivide_width = subdivide
		made.subdivide_depth = subdivide
	return made

## A new upright quad, not shared (make_box()), `centre` away from its middle where that is not zero.
static func make_quad(size: Vector2, centre: Vector3 = Vector3.ZERO) -> QuadMesh:
	var made := QuadMesh.new()
	made.size = size
	made.center_offset = centre
	return made

## A new capsule, not shared (make_box()), its own segments.
static func make_capsule(radius: float, height: float) -> CapsuleMesh:
	var made := CapsuleMesh.new()
	made.radius = radius
	made.height = height
	return made

## How many shapes are held.
func size() -> int:
	return _meshes.size()

func _found(key: String) -> Mesh:
	assert(Threads.main(), "ShapeLibrary is main-thread only")
	asked += 1
	return _meshes.get(key) as Mesh

static func _v(value: Vector3) -> String:
	return "%s|%s|%s" % [STEP % value.x, STEP % value.y, STEP % value.z]
