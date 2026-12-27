class_name TreeLeaves
extends RefCounted
## The leaf masses of a room up a tree (FIX.398): the crown clumps of the bake's canopy (SideDraw), the tree's own crown and the leaf ring
## (RoomTrees) are the nature kit's own broadleaf crowns, the pieces the forest beside the room is made of: the Nature Kit's low-poly oaks on
## the classic Trees setting, the kit trees of the tree trial (grove_*, 2k or high) on the others (NatureKit.trial_swap(), the one place a tree
## is chosen under the Trees switch). Each is a tree with its trunk cut away (the leaves alone), centred and fitted to the box of the old
## sphere blob (TerrainDressing.crown_mesh()), so a clump keeps the footprint, the reach and the scale every caller was written for.
## The made mesh is kept on the tree's mesh as meta (no static state).

## A Meshy kit tree is one surface, trunk and leaves together: the leaves are what stands above this share of its height.
const CROWN_FROM: float = 0.45
const KEPT: StringName = &"tree_leaves_crown"
## On a leaf mass: the surface of the tree's mesh it was cut from, and its points where they stand on that tree.
const SURFACE: StringName = &"tree_leaves_surface"
const STOOD: StringName = &"tree_leaves_stood"

## The kit piece the `pick`th clump is taken from under the Trees setting now.
static func piece_for(pick: int) -> String:
	if NatureKit.has(ModelSet.LEAF_CROWN):
		return ModelSet.LEAF_CROWN   # PERF.35: the model set's leaf crown, a crown of its own (no trunk to cut away)
	# The broadleaf wood's own mix (NatureKit.TREES), so a tree room's leaves are the wood's beside it; the kit settings swap
	# each for the kit's broadleaves (NatureKit.trial_swap(), the one place a tree is chosen).
	var wood: Array = NatureKit.TREES[NatureKit.FOREST_TREES[0]]
	var looks: Dictionary = NatureKit.trial_looks()
	if looks.is_empty():
		return str(wood[posmod(pick, wood.size())])
	return NatureKit.trial_swap(looks, str(wood[0]), pick)

## Whether `piece` is one of the kit trees of the tree trial (a Meshy model) and not a Nature Kit one.
static func is_trial_piece(piece: String) -> bool:
	return NatureKit.is_kit_tree(piece)

## Whether `mesh` is a leaf mass made here, or the old blob (TerrainDressing.crown_mesh()) a checkout without the kit falls back to.
static func is_crown(mesh: Mesh) -> bool:
	return mesh != null and (mesh.has_meta(&"tree_leaves") or is_same(mesh, TerrainDressing.crown_mesh()))

## The leaf mass of the `pick`th piece: a centred mesh of the old blob's box. The blob where the kit is not installed.
static func crown(pick: int) -> Mesh:
	var piece: String = piece_for(pick)
	var whole: Mesh = NatureMeshes.mesh(piece) if NatureKit.has(piece) else null
	if whole == null:
		return TerrainDressing.crown_mesh()
	var made: Mesh = leaves_of(whole, piece)
	return made if made != null else TerrainDressing.crown_mesh()

## cut() of `whole`, the mesh of the piece `piece`, made once and kept on it. Null where it has no leaves.
static func leaves_of(whole: Mesh, piece: String) -> Mesh:
	if whole.has_meta(KEPT):
		return whole.get_meta(KEPT)
	var made: Mesh = cut(whole, is_trial_piece(piece) or piece == ModelSet.LEAF_CROWN, 0.0 if piece == ModelSet.LEAF_CROWN else CROWN_FROM)
	if made != null:
		whole.set_meta(KEPT, made)
	return made

## The leaves of `whole`: for a Nature Kit tree its "leafs" surface, for a Meshy tree the triangles above `share` of its height (0 for the
## leaf crown, PERF.35: all of it);
## centred on the origin and fitted to the box of the blob. Null where there are none.
static func cut(whole: Mesh, meshy: bool, share: float = CROWN_FROM) -> Mesh:
	var cards: bool = whole.has_meta(Palette.CANOPY_CUTOUT)
	var material: Material = null
	var arrays: Array = []
	var taken: int = 0
	for surface: int in range(whole.get_surface_count()):
		var candidate := whole.surface_get_material(surface) as StandardMaterial3D
		if cards:
			if candidate == null or not candidate.has_meta(Palette.CANOPY_CUTOUT):
				continue
		elif not meshy and (candidate == null or not candidate.resource_name.begins_with("leafs")):
			continue
		arrays = GpuReadback.arrays(whole, surface)
		material = candidate
		taken = surface
		break
	if arrays.is_empty():
		return null
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV] if arrays[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
	var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR] if arrays[Mesh.ARRAY_COLOR] != null else PackedColorArray()
	var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	if order.is_empty():
		order.resize(vertices.size())
		for i: int in range(order.size()):
			order[i] = i
	var low: float = INF
	var high: float = -INF
	for vertex: Vector3 in vertices:
		low = minf(low, vertex.y)
		high = maxf(high, vertex.y)
	var floor_y: float = low + (high - low) * share if meshy and not cards else -INF
	var renumber: Dictionary = {}
	var kept := PackedInt32Array()
	var from := PackedInt32Array()
	for t: int in range(order.size() / 3):
		var a: int = order[t * 3]
		var b: int = order[t * 3 + 1]
		var c: int = order[t * 3 + 2]
		if (vertices[a].y + vertices[b].y + vertices[c].y) / 3.0 < floor_y:
			continue
		for i: int in [a, b, c]:
			if not renumber.has(i):
				renumber[i] = from.size()
				from.append(i)
			kept.append(renumber[i])
	if kept.is_empty():
		return null
	var points := PackedVector3Array()
	var bounds := AABB(vertices[from[0]], Vector3.ZERO)
	for i: int in from:
		bounds = bounds.expand(vertices[i])
	var target: AABB = TerrainDressing.crown_mesh().get_aabb()
	var fit := Vector3(target.size.x / maxf(bounds.size.x, 0.0001), target.size.y / maxf(bounds.size.y, 0.0001), target.size.z / maxf(bounds.size.z, 0.0001))
	var made := ArrayMesh.new()
	var out: Array = []
	out.resize(Mesh.ARRAY_MAX)
	for i: int in from:
		points.append((vertices[i] - bounds.get_center()) * fit + target.get_center())
	out[Mesh.ARRAY_VERTEX] = points
	if not normals.is_empty():
		var pushed := PackedVector3Array()
		for i: int in from:
			pushed.append((normals[i] / fit).normalized())
		out[Mesh.ARRAY_NORMAL] = pushed
	if not uvs.is_empty():
		var mapped := PackedVector2Array()
		for i: int in from:
			mapped.append(uvs[i])
		out[Mesh.ARRAY_TEX_UV] = mapped
	if not colours.is_empty():
		var tinted := PackedColorArray()
		for i: int in from:
			tinted.append(colours[i])
		out[Mesh.ARRAY_COLOR] = tinted
	out[Mesh.ARRAY_INDEX] = kept
	GpuReadback.add_surface(made, Mesh.PRIMITIVE_TRIANGLES, out)
	made.surface_set_material(0, material)
	made.set_meta(&"tree_leaves", true)
	made.set_meta(SURFACE, taken)
	var stood := PackedVector3Array()
	for i: int in from:
		stood.append(vertices[i])
	made.set_meta(STOOD, stood)
	return made
