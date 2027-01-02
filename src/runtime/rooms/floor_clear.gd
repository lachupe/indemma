class_name FloorClear

## FIX.571: the one owner of a prop piece's clearance over the floor it stands on. Two faces at one height fight in the depth
## buffer (patches that move with the camera; the user, 2026-11-20, round 105219: "All rooms around flicker actually"): a
## flower bed's ground patch, a fountain's or a pool's base, laid with its foot on the floor (MapProps.kit_piece() stands a
## model's bounds' bottom at 0), drew its flat top in the floor's plane. lift() is how far a piece must rise so that no face
## of it lying flat lies within CLEAR of the floor's level (its holder's y 0), the clearance a deck keeps over what lies under
## its walk (ObjectBridges.WALK_CLEAR, FIX.525). MapProps.place() applies it to every piece it stands, whichever builder
## made it (a pack model, a town piece, a built shape); tests/prop_floor_clear_smoke.gd holds the rule over every kind.

## The clearance: no face lying flat of a prop lies nearer than this to the floor under it, above or below.
const CLEAR: float = ObjectBridges.WALK_CLEAR
## A face whose normal's y is at least this lies flat (within about 11 degrees of level): only such a face fights a floor it lies in.
## A sloped face crossing the floor (a sunk pool's rim, a spring's stones) meets it along a line, which does not fight, and is not
## counted: counted by its highest corner it could raise a piece sunk on purpose (`dy`) by its whole sink.
const UP: float = 0.98
## What lift() keeps over CLEAR, for the rounding of a model's heights (tops()).
const MARGIN: float = ObjectBridges.CLEAR_MARGIN
## The meta on a piece: how far lift() raised it, at most across the band, 2 (CLEAR + MARGIN): a piece sunk on purpose keeps its
## sink (tests/prop_floor_clear_smoke.gd).
const LIFTED: StringName = &"floor_clear_lift"
## The meta under which a mesh keeps the heights of its faces lying flat (tops(): sorted, in its own units).
const META: StringName = &"floor_clear_tops"
const GRAIN: float = 0.0001

## How far `node` (a piece under a prop's holder, turned as it stands, its origin at height `at` in the holder's frame) must rise
## so that no face lying flat (UP) of any mesh it draws has its highest point within CLEAR of the holder's y 0. Read through each mesh's
## turned-up faces' heights (tops(), kept on the mesh), so standing a prop costs no pass over its faces after the first; a mesh
## turned off the level (rolled, a wrecked cart on its wheel) face by face (turned_tops()).
## Whether a kind of `spec` (data/props/rules.json) is lifted at all: never a span (a bridge, a drawbridge), whose deck IS the walk at the
## floor's level, held there by its own owner (ObjectBridges: the walk within WALK_CLEAR of the floor, its other pieces UNDER_WALK under it,
## FIX.525); lifted, the drawbridge's planks stood 0.062 over the floor and its pieces over its walk (bake1204's props_smoke). MapProps.place()
## and tests/prop_floor_clear_smoke.gd ask here.
static func applies(spec: Dictionary) -> bool:
	return str(spec.get("place", "")) != "span"

static func lift(node: Node3D, at: float) -> float:
	var heights: PackedFloat32Array = []
	var own := Transform3D(node.basis, Vector3(0.0, at, 0.0))
	for drawn: MeshInstance3D in drawn_under(node):
		var xform: Transform3D = own * relative(drawn, node)
		if absf(xform.basis.x.y) > 1e-4 or absf(xform.basis.z.y) > 1e-4 or xform.basis.y.y <= 0.0:
			heights.append_array(turned_tops(drawn.mesh, xform))
			continue
		for top: float in tops(drawn.mesh):
			heights.append(xform.origin.y + top * xform.basis.y.y)
	var d: float = lift_of(heights)
	node.set_meta(LIFTED, d)
	return d

## The heights of the highest point of each face lying flat of `mesh` drawn through `xform`, one turned off the level (a wrecked cart
## rolled onto its wheel): read face by face, as it is turned (rare: kept on nothing).
static func turned_tops(mesh: Mesh, xform: Transform3D) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var tris: PackedVector3Array = GpuReadback.faces(mesh)
	for i: int in range(0, tris.size() - 2, 3):
		var a: Vector3 = xform * tris[i]
		var b: Vector3 = xform * tris[i + 1]
		var c: Vector3 = xform * tris[i + 2]
		var n: Vector3 = (c - a).cross(b - a)
		if n.length() > 1e-12 and n.normalized().y >= UP:
			out.append(maxf(a.y, maxf(b.y, c.y)))
	return out

## The least rise d >= 0 that leaves none of `heights` (+ d) within CLEAR of 0 (MARGIN more, for what a model's heights are
## rounded to). The least such rise is 0 or puts one height just CLEAR over 0, so those are tried from the lowest up.
static func lift_of(heights: PackedFloat32Array) -> float:
	var sorted: PackedFloat32Array = heights.duplicate()
	sorted.sort()
	var reach: float = CLEAR + MARGIN
	var tries: Array[float] = [0.0]
	for h: float in sorted:
		if reach - h > 0.0:
			tries.append(reach - h)
	tries.sort()
	for d: float in tries:
		# the first height over -reach - d (a bisection of the sorted heights) must lie at or past reach - d
		var at: int = sorted.bsearch(-reach - d + 1e-6)
		if at >= sorted.size() or sorted[at] + d >= reach - 1e-6:
			return d
	return tries[tries.size() - 1]

static func tops(mesh: Mesh) -> PackedFloat32Array:
	if mesh == null:
		return PackedFloat32Array()
	if mesh.has_meta(META):
		return mesh.get_meta(META)
	PropPrefabs.held().note_tops()
	var out: PackedFloat32Array = tops_of_corners(GpuReadback.corners(mesh))
	mesh.set_meta(META, out)
	return out

static func tops_of_corners(corners: PackedVector3Array) -> PackedFloat32Array:
	var found: Dictionary[float, bool] = {}
	for i: int in range(0, corners.size() - 2, 3):
		var a: Vector3 = corners[i].snappedf(GRAIN)
		var b: Vector3 = corners[i + 1].snappedf(GRAIN)
		var c: Vector3 = corners[i + 2].snappedf(GRAIN)
		var n: Vector3 = (c - a).cross(b - a)
		if n.length() < 1e-12 or n.normalized().y < UP:
			continue
		found[snappedf(maxf(a.y, maxf(b.y, c.y)), GRAIN)] = true
	var out := PackedFloat32Array(found.keys())
	out.sort()
	return out

static func tops_of_arrays(arrays: Array) -> PackedFloat32Array:
	if arrays.size() <= Mesh.ARRAY_VERTEX or not arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array:
		return PackedFloat32Array()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	if arrays.size() <= Mesh.ARRAY_INDEX or not arrays[Mesh.ARRAY_INDEX] is PackedInt32Array:
		return tops_of_corners(points)
	var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var corners := PackedVector3Array()
	corners.resize(order.size())
	for i: int in order.size():
		corners[i] = points[order[i]]
	return tops_of_corners(corners)

static func tops_of_surfaces(surfaces: Array) -> PackedFloat32Array:
	var corners := PackedVector3Array()
	for entry: Variant in surfaces:
		var surface: Array = entry
		var points: PackedVector3Array = surface[0]
		var order: PackedInt32Array = surface[1]
		if order.is_empty():
			corners.append_array(points)
			continue
		var at: int = corners.size()
		corners.resize(at + order.size())
		for i: int in order.size():
			corners[at + i] = points[order[i]]
	return tops_of_corners(corners)

static func apply_tops(mesh: Mesh, calculated: PackedFloat32Array) -> void:
	if mesh == null or mesh.has_meta(META):
		return
	PropPrefabs.held().note_tops()
	mesh.set_meta(META, calculated)

static func make_ready(node: Node3D) -> void:
	for drawn: MeshInstance3D in drawn_under(node):
		tops(drawn.mesh)

static func drawn_under(node: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	if node is FireView:
		return out
	var drawn := node as MeshInstance3D
	if drawn != null and drawn.mesh != null:
		out.append(drawn)
	for child: Node in node.get_children():
		out.append_array(drawn_under(child))
	return out

## The transform of `drawn` in `node`'s own frame (the identity for `node` itself); works out of the tree.
static func relative(drawn: Node3D, node: Node3D) -> Transform3D:
	var xform := Transform3D.IDENTITY
	var at: Node = drawn
	while at != node and at is Node3D:
		xform = (at as Node3D).transform * xform
		at = at.get_parent()
	return xform
