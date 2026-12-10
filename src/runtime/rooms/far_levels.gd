class_name FarLevels
extends RefCounted
## Simpler distant versions of the kits' pieces and the props (FEAT.314): every triangle surface of a kit piece (a wall kit's
## module, a cave kit's, a door's) and of a prop's model (NatureKit.mesh(): the Meshy props, the side pieces' models) gets
## Godot levels of detail made here, by vertex clustering. A level is the surface's own triangles with each vertex moved to
## the first vertex of its cell that faces its way (facing()) on a grid (cells CELLS_FIRST, then twice as coarse each level, of the mesh's longest side),
## the triangles that collapse dropped: no vertex is added, so its UVs, normals and colours are the model's own and what reads
## the mesh's arrays again reads them as before. A level is keyed its cell's size, which Godot compares with the size of a
## pixel where the mesh stands (mesh_lod_threshold, 1 pixel): a level is drawn only where its cells are a pixel or smaller on
## screen, so up close the whole model is drawn as before and the change from afar stays under a pixel.
##
## Why here and not at import: the models' imported levels (meshes/generate_lods) do not survive the copies the kits make
## (NatureKit.merged_mesh() and centred(), SideKitDraw.mirrored()), and the importer's simplifier stops early on the Meshy
## models' split, open meshes (a shelf of 6000 triangles kept one level of 3177; a mannish corner none). A mesh whose surface
## already carries levels made at run time (FarTree's far rings, a bush's reduced copies: GpuReadback.WHOLE) keeps them.
## A MultiMesh takes the level by its box as a single mesh does; its instances' own scale is not seen by Godot, so the
## drawer sets lod_bias to the largest (bias_of()).

## The share of the mesh's longest side the finest level's cells are; each next level's are twice as large.
const CELLS_FIRST: float = 1.0 / 64.0
## How many levels at most.
const LEVELS_MOST: int = 5
## A surface with fewer triangles gets no levels (a post, a box): nothing to win.
const TRIANGLES_LEAST: int = 200
## A level is kept only where it has at most this share of the last kept level's triangles (or the whole's).
const KEEP_SHARE: float = 0.7
## The meta a mesh made here carries (made()).
const MADE: StringName = &"far_levels"

## `mesh` with levels on its triangle surfaces (a new mesh in the same materials, names and metas), or `mesh` itself where
## no surface wins one, or already has levels made at run time, or the mesh has blend shapes or a script of its own (StandInMesh.Shape). Thread-safe (BarrierPreload).
static func with_levels(mesh: Mesh) -> Mesh:
	if not mesh is ArrayMesh or mesh.get_script() != null or mesh.has_meta(MADE) or (mesh as ArrayMesh).get_blend_shape_count() > 0:
		return mesh
	var source := mesh as ArrayMesh
	var size: float = source.get_aabb().get_longest_axis_size()
	if size <= 0.0:
		return mesh
	var surfaces: Array[Array] = []
	var levels: Array[Dictionary] = []
	var won: bool = false
	for surface: int in range(source.get_surface_count()):
		var arrays: Array = GpuReadback.arrays(source, surface)
		var lods: Dictionary = {}
		if source.surface_get_primitive_type(surface) == Mesh.PRIMITIVE_TRIANGLES and not has_own(source, surface):
			if arrays[Mesh.ARRAY_INDEX] == null:
				arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(range((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()))
			lods = levels_of(arrays, size)
		elif has_own(source, surface):
			lods = (source.get_meta(GpuReadback.WHOLE) as Array)[surface]
		won = won or (not lods.is_empty() and not has_own(source, surface))
		surfaces.append(arrays)
		levels.append(lods)
	if not won:
		return mesh
	var result := ArrayMesh.new()
	for surface: int in range(source.get_surface_count()):
		var compressed: int = source.surface_get_format(surface) & Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES
		GpuReadback.add_surface(result, source.surface_get_primitive_type(surface), surfaces[surface], [], levels[surface], compressed)
		result.surface_set_material(surface, source.surface_get_material(surface))
		result.surface_set_name(surface, source.surface_get_name(surface))
	result.resource_name = source.resource_name
	result.custom_aabb = source.custom_aabb
	result.shadow_mesh = source.shadow_mesh
	for key: StringName in source.get_meta_list():
		if key in [GpuReadback.KEPT, GpuReadback.WHOLE, GpuReadback.SURFACES]:
			continue
		var value: Variant = source.get_meta(key)
		result.set_meta(key, (value as Array).duplicate() if value is Array else (value as Dictionary).duplicate() if value is Dictionary else value)
	result.set_meta(MADE, true)
	return result

## Whether surface `surface` of `mesh` already carries levels made at run time (GpuReadback.add_surface() with levels).
static func has_own(mesh: Mesh, surface: int) -> bool:
	if not mesh.has_meta(GpuReadback.WHOLE):
		return false
	var whole: Array = mesh.get_meta(GpuReadback.WHOLE)
	return surface < whole.size() and whole[surface] is Dictionary and not (whole[surface] as Dictionary).is_empty()

## The levels of a triangle surface's `arrays` (indexed) in a mesh whose longest side is `size`: cell size -> the level's
## index array, coarser with each; empty for a surface under TRIANGLES_LEAST.
static func levels_of(arrays: Array, size: float) -> Dictionary:
	var levels: Dictionary = clustered(arrays, size, true)
	# A surface whose vertices face every way (a field of blades, a hanging vine) wins nothing kept by facing: its cells are shared
	# whatever way they face, the light of a leaf being no surface's to keep.
	return levels if not levels.is_empty() else clustered(arrays, size, false)

## levels_of()'s clustering, by facing too where `by_facing`.
static func clustered(arrays: Array, size: float, by_facing: bool) -> Dictionary:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var levels: Dictionary = {}
	if index.size() / 3 < TRIANGLES_LEAST or points.is_empty():
		return levels
	var low: Vector3 = points[0]
	for point: Vector3 in points:
		low = low.min(point)
	# Each vertex's cell at the finest level, as whole numbers; a coarser level's cell is a shift of it.
	var cell: float = size * CELLS_FIRST
	var cells := PackedInt32Array()
	cells.resize(points.size() * 3)
	for i: int in range(points.size()):
		var at: Vector3 = (points[i] - low) / cell
		cells[i * 3] = floori(at.x)
		cells[i * 3 + 1] = floori(at.y)
		cells[i * 3 + 2] = floori(at.z)
	# Which way each vertex faces (facing()): only vertices facing alike share a cell's vertex, so a far wall keeps its faces' light.
	var faces := PackedInt32Array()
	faces.resize(points.size())
	var normals: Variant = arrays[Mesh.ARRAY_NORMAL]
	if by_facing and normals is PackedVector3Array and (normals as PackedVector3Array).size() == points.size():
		for i: int in range(points.size()):
			faces[i] = facing((normals as PackedVector3Array)[i])
	var last: int = index.size()
	var remap := PackedInt32Array()
	remap.resize(points.size())
	for level: int in range(LEVELS_MOST):
		var first: Dictionary[int, int] = {}
		for i: int in range(points.size()):
			var key: int = (faces[i] << 60) | ((cells[i * 3] >> level) << 40) | ((cells[i * 3 + 1] >> level) << 20) | (cells[i * 3 + 2] >> level)
			var got: int = first.get(key, -1)
			if got < 0:
				first[key] = i
				remap[i] = i
			else:
				remap[i] = got
		var coarse := PackedInt32Array()
		for t: int in range(0, index.size(), 3):
			var a: int = remap[index[t]]
			var b: int = remap[index[t + 1]]
			var c: int = remap[index[t + 2]]
			if a != b and b != c and a != c:
				coarse.append(a)
				coarse.append(b)
				coarse.append(c)
		if coarse.size() < 3:
			break
		if coarse.size() <= last * KEEP_SHARE:
			levels[cell * float(1 << level)] = coarse
			last = coarse.size()
	return levels

## The way `normal` faces, 0 to 5: its largest axis and that axis's sign.
static func facing(normal: Vector3) -> int:
	var axis: int = normal.abs().max_axis_index()
	return axis * 2 + (1 if normal[axis] < 0.0 else 0)

## The one way a MultiMesh of pieces is cut for its levels and its culling (FIX.578): Godot culls a MultiMesh and takes its level by
## its whole box, so a batch spread wide stands whole in the view where a corner of it does and always draws its finest level
## (RenderDoc on the laptop, 2026-11-20: the filler's 128-unit chunks drew Mirkwood's trees at full detail, 64 % of the GPU's
## frame). The indexes of `origins` (Vector3, in the batch's own space) by the square cell of `size` units each falls in,
## the cell's Vector2i (x, -z) the key; with `parts` > 0 the cell is held to 0..parts-1 (a tile cut in `parts` squares).
static func cells_of(origins: Array, size: float, parts: int = 0) -> Dictionary[Vector2i, Array]:
	var found: Dictionary[Vector2i, Array] = {}
	for k: int in range(origins.size()):
		var origin: Vector3 = origins[k]
		var cell := Vector2i(floori(origin.x / size), floori(-origin.z / size))
		if parts > 0:
			cell = Vector2i(clampi(cell.x, 0, parts - 1), clampi(cell.y, 0, parts - 1))
		if not found.has(cell):
			found[cell] = []
		found[cell].append(k)
	return found

## The lod_bias a MultiMesh's layer needs for levels keyed in its mesh's own size (with_levels()): the largest scale of its
## instances' `poses` (Transform3D), which Godot does not see; 1 at least.
static func bias_of(poses: Array) -> float:
	var most: float = 1.0
	for pose: Transform3D in poses:
		var scale: Vector3 = pose.basis.get_scale()
		most = maxf(most, maxf(scale.x, maxf(scale.y, scale.z)))
	return most

static func plan_of(poses: Array) -> Rect2:
	var plan := Rect2()
	var first: bool = true
	for pose: Transform3D in poses:
		var spot := Vector2(pose.origin.x, pose.origin.z)
		plan = Rect2(spot, Vector2.ZERO) if first else plan.expand(spot)
		first = false
	return plan
