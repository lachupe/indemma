class_name SightLand
extends RefCounted

# The rock that stands as land and is in no height query (MAPEDIT.12, FIX.80; the user, 2026-10-05: "Keep camera
# out"): the cliff faces between two rooms' grounds and the masses and lips at their corners (MapRoomView), the rock a
# cave stands in (RockMass), the ground of a local space's footprint (LocalSpaceRoot.ground_piece()) and a ledge's rock
# (RoomWaysBuilder). Each is a mesh of its own, drawn over what GroundField.surface() says there: at The Redhorn Pass
# (15261) the map camera's line to the character, clear of the land's heights, ran through the rock of the cave beside
# the pass, the face under it and the cave's footprint, and the picture was a rock surface.
#
# Their builders mark them (mark(): the group GROUP), and the camera asks first() where such rock first stands on a
# line: the meshes' own triangles (Mesh.generate_triangle_mesh(), the engine's own search tree, kept by the mesh),
# so what is asked is what is drawn. A batch of rock (a side's border rocks, BarrierBatch, FEAT.91 package 2) is asked
# piece by piece, from the placements and the box kept beside it (parts_of(), box_of()). Built things (walls, roofs, a portal's model) are not marked: they fade.
#
# What it costs: the marked meshes' boxes are kept (read again every REFRESH_FRAMES frames), those near a line are
# chosen once for the lines of one reading (the same body in the same frame), and a line is tried only against the
# triangles of a mesh whose box it crosses. A mesh's triangles are fetched the first time a line crosses its box
# (measured 2026-10-08 on Forward+, RTX 3060 Ti: 0.34 ms a mesh on average over 91 faces, the first 5.6 ms).

const GROUP: StringName = &"sight_land"
## After how many frames the marked meshes' boxes are read again (rooms are built and re-placed).
const REFRESH_FRAMES: int = 30
## How far round the lines of a reading the meshes are chosen.
const ROUND: float = 1.0

## Every marked mesh or batch that is drawn: [the node, its box in the world].
var _marked: Array = []
var _marked_frame: int = -1000
## The pieces near the lines of this reading: [the node, the world to the piece's own frame, the piece's own box, its
## triangles or null until a line crosses the box, its mesh].
var _near: Array = []
var _near_frame: int = -1000
var _near_body := Vector3.INF
var _near_box := AABB()

## Marks `node` as rock that stands as land: a mesh, or a batch of pieces that keeps its placements (BarrierBatch).
static func mark(node: GeometryInstance3D) -> void:
	node.add_to_group(GROUP)

## The pieces of a marked node: [its mesh, the mesh's place in the node's frame], the mesh itself or each piece of a batch.
static func parts_of(node: GeometryInstance3D) -> Array:
	var single := node as MeshInstance3D
	if single != null:
		return [[single.mesh, Transform3D.IDENTITY]] if single.mesh != null else []
	var batch := node as MultiMeshInstance3D
	if batch == null or batch.multimesh == null or batch.multimesh.mesh == null:
		return []
	var made: Array = []
	for place: Transform3D in BatchPoses.of(batch):
		made.append([batch.multimesh.mesh, place])
	return made

## A marked node's box in its own frame (AABB() for none).
static func box_of(node: GeometryInstance3D) -> AABB:
	var single := node as MeshInstance3D
	if single != null:
		return single.mesh.get_aabb() if single.mesh != null else AABB()
	return node.get_meta("box", AABB())

## How far along the line from `from` to `to` (0 at `from`, 1 at `to`) marked rock first stands in it, or -1.0 where
## none does, for a camera that looks at `body`. Rock that stands over the body's own head is no land in the way (the
## rock over a cave the body is in: a lid, which comes off) and is left out. Not `pieces`: a batch of rock pieces (a
## side's border rocks, BarrierBatch) is left out too, for the low camera, which clears them from sight (SightClear)
## rather than moving for them (ThirdPersonCamera).
func first(tree: SceneTree, body: Vector3, from: Vector3, to: Vector3, pieces: bool = true) -> float:
	var frame: int = Engine.get_process_frames()
	if frame != _near_frame or body != _near_body or not _near_box.has_point(from) or not _near_box.has_point(to):
		_choose(tree, frame, body, from, to)
	var best: float = -1.0
	for entry: Array in _near:
		if not pieces and entry[0] is MultiMeshInstance3D:
			continue
		var into: Transform3D = entry[1]
		var a: Vector3 = into * from
		var b: Vector3 = into * to
		var hit: Vector3 = _crossed(entry, a, b)
		if hit == Vector3.INF:
			continue
		var share: float = a.distance_to(hit) / maxf(a.distance_to(b), 0.000001)
		if best < 0.0 or share < best:
			best = share
	return best

## Where the line from `a` to `b` (the mesh's own frame) first crosses the mesh of `entry`, or Vector3.INF.
func _crossed(entry: Array, a: Vector3, b: Vector3) -> Vector3:
	var box: AABB = entry[2]
	if not box.intersects_segment(a, b):
		return Vector3.INF
	if entry[3] == null:
		if not is_instance_valid(entry[0]):
			return Vector3.INF
		var mesh: Mesh = entry[4]
		if mesh == null or mesh.get_surface_count() == 0:
			return Vector3.INF
		entry[3] = mesh.generate_triangle_mesh()
		if entry[3] == null:
			return Vector3.INF
	var triangles: TriangleMesh = entry[3]
	var hit: Dictionary = triangles.intersect_segment(a, b)
	if hit.is_empty():
		return Vector3.INF
	var position: Vector3 = hit["position"]
	return position

## Chooses the meshes near the lines of a reading: every line from near `body` to an eye at or steeper than `to`'s, as
## far from the body as `to` at the most. Those the upright line over the body crosses are left out.
func _choose(tree: SceneTree, frame: int, body: Vector3, from: Vector3, to: Vector3) -> void:
	if frame - _marked_frame >= REFRESH_FRAMES or frame < _marked_frame:
		_marked_frame = frame
		_marked.clear()
		for node: Node in tree.get_nodes_in_group(GROUP):
			var shape: GeometryInstance3D = node as GeometryInstance3D
			if shape == null or not shape.is_inside_tree() or not shape.is_visible_in_tree():
				continue
			var own: AABB = box_of(shape)
			if own.size == Vector3.ZERO:
				continue
			_marked.append([shape, shape.global_transform * own])
	var over: Vector3 = body + Vector3.UP * (body.distance_to(to) + ROUND)
	var box: AABB = AABB(body, Vector3.ZERO).expand(from).expand(to).expand(over).grow(ROUND)
	_near.clear()
	for marked: Array in _marked:
		var marked_box: AABB = marked[1]
		if not box.intersects(marked_box):
			continue
		# One freed since the boxes were read (a room built again) cannot even be cast: asked before it is.
		if not is_instance_valid(marked[0]):
			continue
		var shape: GeometryInstance3D = marked[0]
		if not shape.is_inside_tree():
			continue
		for part: Array in parts_of(shape):
			var mesh: Mesh = part[0]
			var part_place: Transform3D = part[1]
			var into: Transform3D = (shape.global_transform * part_place).affine_inverse()
			var entry: Array = [shape, into, mesh.get_aabb().grow(0.01), null, mesh]
			if _crossed(entry, into * body, into * over) != Vector3.INF:
				continue
			_near.append(entry)
	_near_frame = frame
	_near_body = body
	_near_box = box
