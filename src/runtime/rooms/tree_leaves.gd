class_name TreeLeaves
extends RefCounted
const LapSpy_tree_leaves = preload("res://tools/lap_spy.gd")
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
	LapSpy_tree_leaves.lap("tree_leaves:19")
	if NatureKit.has(ModelSet.LEAF_CROWN):
		LapSpy_tree_leaves.lap("tree_leaves:20")
		return ModelSet.LEAF_CROWN   # PERF.35: the model set's leaf crown, a crown of its own (no trunk to cut away)
	# The broadleaf wood's own mix (NatureKit.TREES), so a tree room's leaves are the wood's beside it; the kit settings swap
	# each for the kit's broadleaves (NatureKit.trial_swap(), the one place a tree is chosen).
	LapSpy_tree_leaves.lap("tree_leaves:23")
	var wood: Array = NatureKit.TREES[NatureKit.FOREST_TREES[0]]
	LapSpy_tree_leaves.lap("tree_leaves:24")
	var looks: Dictionary = NatureKit.trial_looks()
	LapSpy_tree_leaves.lap("tree_leaves:25")
	if looks.is_empty():
		LapSpy_tree_leaves.lap("tree_leaves:26")
		return str(wood[posmod(pick, wood.size())])
	LapSpy_tree_leaves.lap("tree_leaves:27")
	return NatureKit.trial_swap(looks, str(wood[0]), pick)

## Whether `piece` is one of the kit trees of the tree trial (a Meshy model) and not a Nature Kit one.
static func is_trial_piece(piece: String) -> bool:
	LapSpy_tree_leaves.lap("tree_leaves:31")
	return NatureKit.is_kit_tree(piece)

## Whether `mesh` is a leaf mass made here, or the old blob (TerrainDressing.crown_mesh()) a checkout without the kit falls back to.
static func is_crown(mesh: Mesh) -> bool:
	LapSpy_tree_leaves.lap("tree_leaves:35")
	return mesh != null and (mesh.has_meta(&"tree_leaves") or is_same(mesh, TerrainDressing.crown_mesh()))

## The leaf mass of the `pick`th piece: a centred mesh of the old blob's box. The blob where the kit is not installed.
static func crown(pick: int) -> Mesh:
	LapSpy_tree_leaves.lap("tree_leaves:39")
	var piece: String = piece_for(pick)
	LapSpy_tree_leaves.lap("tree_leaves:40")
	var whole: Mesh = NatureMeshes.mesh(piece) if NatureKit.has(piece) else null
	LapSpy_tree_leaves.lap("tree_leaves:41")
	if whole == null:
		LapSpy_tree_leaves.lap("tree_leaves:42")
		return TerrainDressing.crown_mesh()
	LapSpy_tree_leaves.lap("tree_leaves:43")
	var made: Mesh = leaves_of(whole, piece)
	LapSpy_tree_leaves.lap("tree_leaves:44")
	return made if made != null else TerrainDressing.crown_mesh()

## cut() of `whole`, the mesh of the piece `piece`, made once and kept on it. Null where it has no leaves.
static func leaves_of(whole: Mesh, piece: String) -> Mesh:
	LapSpy_tree_leaves.lap("tree_leaves:48")
	if whole.has_meta(KEPT):
		LapSpy_tree_leaves.lap("tree_leaves:49")
		return whole.get_meta(KEPT)
	LapSpy_tree_leaves.lap("tree_leaves:50")
	var made: Mesh = cut(whole, is_trial_piece(piece) or piece == ModelSet.LEAF_CROWN, 0.0 if piece == ModelSet.LEAF_CROWN else CROWN_FROM)
	LapSpy_tree_leaves.lap("tree_leaves:51")
	if made != null:
		LapSpy_tree_leaves.lap("tree_leaves:52")
		whole.set_meta(KEPT, made)
	LapSpy_tree_leaves.lap("tree_leaves:53")
	return made

## The leaves of `whole`: for a Nature Kit tree its "leafs" surface, for a Meshy tree the triangles above `share` of its height (0 for the
## leaf crown, PERF.35: all of it);
## centred on the origin and fitted to the box of the blob. Null where there are none.
static func cut(whole: Mesh, meshy: bool, share: float = CROWN_FROM) -> Mesh:
	LapSpy_tree_leaves.lap("tree_leaves:59")
	var cards: bool = whole.has_meta(Palette.CANOPY_CUTOUT)
	LapSpy_tree_leaves.lap("tree_leaves:60")
	var material: Material = null
	LapSpy_tree_leaves.lap("tree_leaves:61")
	var arrays: Array = []
	LapSpy_tree_leaves.lap("tree_leaves:62")
	var taken: int = 0
	LapSpy_tree_leaves.lap("tree_leaves:63")
	for surface: int in range(whole.get_surface_count()):
		LapSpy_tree_leaves.lap("tree_leaves:64")
		var candidate := whole.surface_get_material(surface) as StandardMaterial3D
		LapSpy_tree_leaves.lap("tree_leaves:65")
		if cards:
			LapSpy_tree_leaves.lap("tree_leaves:66")
			if candidate == null or not candidate.has_meta(Palette.CANOPY_CUTOUT):
				LapSpy_tree_leaves.lap("tree_leaves:67")
				continue
		elif not meshy and (candidate == null or not candidate.resource_name.begins_with("leafs")):
			LapSpy_tree_leaves.lap("tree_leaves:69")
			continue
		LapSpy_tree_leaves.lap("tree_leaves:70")
		arrays = GpuReadback.arrays(whole, surface)
		LapSpy_tree_leaves.lap("tree_leaves:71")
		material = candidate
		LapSpy_tree_leaves.lap("tree_leaves:72")
		taken = surface
		LapSpy_tree_leaves.lap("tree_leaves:73")
		break
	LapSpy_tree_leaves.lap("tree_leaves:74")
	if arrays.is_empty():
		LapSpy_tree_leaves.lap("tree_leaves:75")
		return null
	LapSpy_tree_leaves.lap("tree_leaves:76")
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	LapSpy_tree_leaves.lap("tree_leaves:77")
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
	LapSpy_tree_leaves.lap("tree_leaves:78")
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV] if arrays[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
	LapSpy_tree_leaves.lap("tree_leaves:79")
	var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR] if arrays[Mesh.ARRAY_COLOR] != null else PackedColorArray()
	LapSpy_tree_leaves.lap("tree_leaves:80")
	var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	LapSpy_tree_leaves.lap("tree_leaves:81")
	if order.is_empty():
		LapSpy_tree_leaves.lap("tree_leaves:82")
		order.resize(vertices.size())
		LapSpy_tree_leaves.lap("tree_leaves:83")
		for i: int in range(order.size()):
			LapSpy_tree_leaves.lap("tree_leaves:84")
			order[i] = i
	LapSpy_tree_leaves.lap("tree_leaves:85")
	var low: float = INF
	LapSpy_tree_leaves.lap("tree_leaves:86")
	var high: float = -INF
	LapSpy_tree_leaves.lap("tree_leaves:87")
	for vertex: Vector3 in vertices:
		LapSpy_tree_leaves.lap("tree_leaves:88")
		low = minf(low, vertex.y)
		LapSpy_tree_leaves.lap("tree_leaves:89")
		high = maxf(high, vertex.y)
	LapSpy_tree_leaves.lap("tree_leaves:90")
	var floor_y: float = low + (high - low) * share if meshy and not cards else -INF
	LapSpy_tree_leaves.lap("tree_leaves:91")
	var renumber: Dictionary = {}
	LapSpy_tree_leaves.lap("tree_leaves:92")
	var kept := PackedInt32Array()
	LapSpy_tree_leaves.lap("tree_leaves:93")
	var from := PackedInt32Array()
	LapSpy_tree_leaves.lap("tree_leaves:94")
	for t: int in range(order.size() / 3):
		LapSpy_tree_leaves.lap("tree_leaves:95")
		var a: int = order[t * 3]
		LapSpy_tree_leaves.lap("tree_leaves:96")
		var b: int = order[t * 3 + 1]
		LapSpy_tree_leaves.lap("tree_leaves:97")
		var c: int = order[t * 3 + 2]
		LapSpy_tree_leaves.lap("tree_leaves:98")
		if (vertices[a].y + vertices[b].y + vertices[c].y) / 3.0 < floor_y:
			LapSpy_tree_leaves.lap("tree_leaves:99")
			continue
		LapSpy_tree_leaves.lap("tree_leaves:100")
		for i: int in [a, b, c]:
			LapSpy_tree_leaves.lap("tree_leaves:101")
			if not renumber.has(i):
				LapSpy_tree_leaves.lap("tree_leaves:102")
				renumber[i] = from.size()
				LapSpy_tree_leaves.lap("tree_leaves:103")
				from.append(i)
			LapSpy_tree_leaves.lap("tree_leaves:104")
			kept.append(renumber[i])
	LapSpy_tree_leaves.lap("tree_leaves:105")
	if kept.is_empty():
		LapSpy_tree_leaves.lap("tree_leaves:106")
		return null
	LapSpy_tree_leaves.lap("tree_leaves:107")
	var points := PackedVector3Array()
	LapSpy_tree_leaves.lap("tree_leaves:108")
	var bounds := AABB(vertices[from[0]], Vector3.ZERO)
	LapSpy_tree_leaves.lap("tree_leaves:109")
	for i: int in from:
		LapSpy_tree_leaves.lap("tree_leaves:110")
		bounds = bounds.expand(vertices[i])
	LapSpy_tree_leaves.lap("tree_leaves:111")
	var target: AABB = TerrainDressing.crown_mesh().get_aabb()
	LapSpy_tree_leaves.lap("tree_leaves:112")
	var fit := Vector3(target.size.x / maxf(bounds.size.x, 0.0001), target.size.y / maxf(bounds.size.y, 0.0001), target.size.z / maxf(bounds.size.z, 0.0001))
	LapSpy_tree_leaves.lap("tree_leaves:113")
	var made := ArrayMesh.new()
	LapSpy_tree_leaves.lap("tree_leaves:114")
	var out: Array = []
	LapSpy_tree_leaves.lap("tree_leaves:115")
	out.resize(Mesh.ARRAY_MAX)
	LapSpy_tree_leaves.lap("tree_leaves:116")
	for i: int in from:
		LapSpy_tree_leaves.lap("tree_leaves:117")
		points.append((vertices[i] - bounds.get_center()) * fit + target.get_center())
	LapSpy_tree_leaves.lap("tree_leaves:118")
	out[Mesh.ARRAY_VERTEX] = points
	LapSpy_tree_leaves.lap("tree_leaves:119")
	if not normals.is_empty():
		LapSpy_tree_leaves.lap("tree_leaves:120")
		var pushed := PackedVector3Array()
		LapSpy_tree_leaves.lap("tree_leaves:121")
		for i: int in from:
			LapSpy_tree_leaves.lap("tree_leaves:122")
			pushed.append((normals[i] / fit).normalized())
		LapSpy_tree_leaves.lap("tree_leaves:123")
		out[Mesh.ARRAY_NORMAL] = pushed
	LapSpy_tree_leaves.lap("tree_leaves:124")
	if not uvs.is_empty():
		LapSpy_tree_leaves.lap("tree_leaves:125")
		var mapped := PackedVector2Array()
		LapSpy_tree_leaves.lap("tree_leaves:126")
		for i: int in from:
			LapSpy_tree_leaves.lap("tree_leaves:127")
			mapped.append(uvs[i])
		LapSpy_tree_leaves.lap("tree_leaves:128")
		out[Mesh.ARRAY_TEX_UV] = mapped
	LapSpy_tree_leaves.lap("tree_leaves:129")
	if not colours.is_empty():
		LapSpy_tree_leaves.lap("tree_leaves:130")
		var tinted := PackedColorArray()
		LapSpy_tree_leaves.lap("tree_leaves:131")
		for i: int in from:
			LapSpy_tree_leaves.lap("tree_leaves:132")
			tinted.append(colours[i])
		LapSpy_tree_leaves.lap("tree_leaves:133")
		out[Mesh.ARRAY_COLOR] = tinted
	LapSpy_tree_leaves.lap("tree_leaves:134")
	out[Mesh.ARRAY_INDEX] = kept
	LapSpy_tree_leaves.lap("tree_leaves:135")
	GpuReadback.add_surface(made, Mesh.PRIMITIVE_TRIANGLES, out)
	LapSpy_tree_leaves.lap("tree_leaves:136")
	made.surface_set_material(0, material)
	LapSpy_tree_leaves.lap("tree_leaves:137")
	made.set_meta(&"tree_leaves", true)
	LapSpy_tree_leaves.lap("tree_leaves:138")
	made.set_meta(SURFACE, taken)
	LapSpy_tree_leaves.lap("tree_leaves:139")
	var stood := PackedVector3Array()
	LapSpy_tree_leaves.lap("tree_leaves:140")
	for i: int in from:
		LapSpy_tree_leaves.lap("tree_leaves:141")
		stood.append(vertices[i])
	LapSpy_tree_leaves.lap("tree_leaves:142")
	made.set_meta(STOOD, stood)
	LapSpy_tree_leaves.lap("tree_leaves:143")
	return made
