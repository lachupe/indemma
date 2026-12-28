class_name FarLevels
extends RefCounted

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

const WITHOUT: Dictionary[StringName, String] = {
	&"not_array": "a PrimitiveMesh or another mesh class of the shape library: Godot keeps levels on an ArrayMesh only",
	&"stand_in": "a stand-in shape drawn while its model file loads (PERF.3): replaced by the model when it comes",
	&"blend_shapes": "a mesh with blend shapes: a level's triangles would not follow its shapes",
	&"nothing_won": "a mesh of the memo whose clustering keeps over KEEP_SHARE of its triangles at every level (an even sheet, loose blades)",
	&"scene": "an imported model drawn as its own scene (houses, smials, ships, bridges, weapons, bodies): it keeps the levels its import gave it",
	&"built": "geometry built in code and handed straight to the renderer (ground, cliffs, roofs, ceilings, the cave shell, a way's own pieces): its arrays are the GPU's, and reading them back is a long frame",
}

static func with_levels(mesh: Mesh) -> Mesh:
	if not mesh is ArrayMesh or mesh.get_script() != null or mesh.has_meta(MADE) or (mesh as ArrayMesh).get_blend_shape_count() > 0:
		return mesh
	var source := mesh as ArrayMesh
	if carries_lods(source):
		return mesh
	var size: float = source.get_aabb().get_longest_axis_size()
	if size <= 0.0 or not heavy(source):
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
		source.set_meta(MADE, false)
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
	probe(result, source.resource_path + " " + source.resource_name)
	for key: StringName in source.get_meta_list():
		if key in [GpuReadback.KEPT, GpuReadback.WHOLE, GpuReadback.SURFACES]:
			continue
		var value: Variant = source.get_meta(key)
		result.set_meta(key, (value as Array).duplicate() if value is Array else (value as Dictionary).duplicate() if value is Dictionary else value)
	result.set_meta(MADE, true)
	return result

static func probe(result: ArrayMesh, label: String) -> void:
	var shadow: ArrayMesh = result.shadow_mesh
	if shadow == null:
		return
	for surface: int in range(mini(result.get_surface_count(), shadow.get_surface_count())):
		var main_lods: int = (RenderingServer.mesh_get_surface(result.get_rid(), surface).get("lods", []) as Array).size()
		var shadow_lods: int = (RenderingServer.mesh_get_surface(shadow.get_rid(), surface).get("lods", []) as Array).size()
		if shadow_lods < main_lods:
			print("PROBE2145 short ", label, " surface ", surface, " main ", main_lods, " shadow ", shadow_lods)
	if OS.get_environment("PROBE_2145") == "noshadow":
		result.shadow_mesh = null

static func heavy(mesh: ArrayMesh) -> bool:
	for surface: int in range(mesh.get_surface_count()):
		if mesh.surface_get_primitive_type(surface) != Mesh.PRIMITIVE_TRIANGLES or has_own(mesh, surface):
			continue
		var indexed: int = mesh.surface_get_array_index_len(surface)
		if (indexed if indexed > 0 else mesh.surface_get_array_len(surface)) / 3 >= TRIANGLES_LEAST:
			return true
	return false

static func carries_lods(mesh: ArrayMesh) -> bool:
	if mesh.get_surface_count() == 0:
		return false
	var found: bool = false
	for surface: int in range(mesh.get_surface_count()):
		if mesh.surface_get_primitive_type(surface) != Mesh.PRIMITIVE_TRIANGLES:
			continue
		found = true
		if not has_own(mesh, surface):
			return false
	return found

static func without(mesh: Mesh) -> StringName:
	if mesh == null:
		return &""
	var standing: bool = mesh.get_script() != null or mesh.has_meta(KitLoad.STAND_IN)
	var array := mesh as ArrayMesh
	if array == null:
		if mesh is PrimitiveMesh:
			var arrays: Array = GpuReadback.arrays(mesh, 0)
			var index: Variant = arrays[Mesh.ARRAY_INDEX]
			var corners: int = (index as PackedInt32Array).size() if index is PackedInt32Array else (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
			if corners / 3 < TRIANGLES_LEAST:
				return &""
		return &"stand_in" if standing else &"not_array"
	if not heavy(array):
		return &""
	if standing:
		return &"stand_in"
	if array.get_blend_shape_count() > 0:
		return &"blend_shapes"
	if array.has_meta(MADE):
		return &"nothing_won"
	return &"built" if array.resource_path.is_empty() else &"scene"

## Whether surface `surface` of `mesh` already carries levels made at run time (GpuReadback.add_surface() with levels).
static func has_own(mesh: Mesh, surface: int) -> bool:
	if not mesh.has_meta(GpuReadback.WHOLE):
		return false
	var whole: Array = mesh.get_meta(GpuReadback.WHOLE)
	return surface < whole.size() and whole[surface] is Dictionary and not (whole[surface] as Dictionary).is_empty()

## The levels surface `surface` of `mesh` carries (cell size -> index array), a copy; empty where it carries none.
static func own_levels(mesh: Mesh, surface: int) -> Dictionary:
	if not has_own(mesh, surface):
		return {}
	var whole: Array = mesh.get_meta(GpuReadback.WHOLE)
	var levels: Dictionary = whole[surface]
	return levels.duplicate(true)

## The levels of a triangle surface's `arrays` (indexed) in a mesh whose longest side is `size`: cell size -> the level's
## index array, coarser with each; empty for a surface under TRIANGLES_LEAST.
static func levels_of(arrays: Array, size: float) -> Dictionary:
	if (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3 < TRIANGLES_LEAST:
		return {}
	var islands: PackedInt32Array = islands_of(arrays)
	var levels: Dictionary = clustered(arrays, size, true, islands)
	# A surface whose vertices face every way (a field of blades, a hanging vine) wins nothing kept by facing: its cells are shared
	# whatever way they face, the light of a leaf being no surface's to keep.
	return levels if not levels.is_empty() else clustered(arrays, size, false, islands)

static func clustered(arrays: Array, size: float, by_facing: bool, islands: PackedInt32Array = PackedInt32Array()) -> Dictionary:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var levels: Dictionary = {}
	if index.size() / 3 < TRIANGLES_LEAST or points.is_empty():
		return levels
	var low: Vector3 = points[0]
	for point: Vector3 in points:
		low = low.min(point)
	var cell: float = size * CELLS_FIRST
	var cells := PackedInt32Array()
	cells.resize(points.size() * 3)
	for i: int in range(points.size()):
		var at: Vector3 = (points[i] - low) / cell
		cells[i * 3] = floori(at.x)
		cells[i * 3 + 1] = floori(at.y)
		cells[i * 3 + 2] = floori(at.z)
	var faces := PackedInt32Array()
	faces.resize(points.size())
	var normals: Variant = arrays[Mesh.ARRAY_NORMAL]
	if by_facing and normals is PackedVector3Array and (normals as PackedVector3Array).size() == points.size():
		for i: int in range(points.size()):
			faces[i] = facing((normals as PackedVector3Array)[i])
	if islands.is_empty():
		islands = islands_of(arrays)
	var lengths: Dictionary[int, float] = lengths_of(points, islands)
	var has := PackedByteArray()
	has.resize(points.size())
	var drawn: PackedInt32Array = index
	var remap := PackedInt32Array()
	remap.resize(points.size())
	for level: int in range(LEVELS_MOST):
		var first: Dictionary[Vector4i, int] = {}
		for i: int in range(points.size()):
			var key := Vector4i(cells[i * 3] >> level, cells[i * 3 + 1] >> level, cells[i * 3 + 2] >> level, islands[i] * 6 + faces[i])
			var got: int = first.get(key, -1)
			if got < 0:
				first[key] = i
				remap[i] = i
			else:
				remap[i] = got
		var coarse := PackedInt32Array()
		has.fill(0)
		for t: int in range(0, index.size(), 3):
			var a: int = remap[index[t]]
			var b: int = remap[index[t + 1]]
			var c: int = remap[index[t + 2]]
			if a != b and b != c and a != c:
				coarse.append(a)
				coarse.append(b)
				coarse.append(c)
				has[islands[a]] = 1
		var reach: float = cell * float(1 << level)
		var lost: Dictionary[int, bool] = {}
		for island: int in lengths:
			if has[island] == 0 and lengths[island] > reach:
				lost[island] = true
		if not lost.is_empty():
			for t: int in range(0, drawn.size(), 3):
				if lost.has(islands[drawn[t]]):
					coarse.append(drawn[t])
					coarse.append(drawn[t + 1])
					coarse.append(drawn[t + 2])
		if coarse.size() < 3:
			break
		if coarse.size() <= drawn.size() * KEEP_SHARE:
			levels[reach] = coarse
			drawn = coarse
	return levels

static func lengths_of(points: PackedVector3Array, islands: PackedInt32Array) -> Dictionary[int, float]:
	var least := PackedVector3Array()
	var most := PackedVector3Array()
	least.resize(points.size())
	least.fill(Vector3.INF)
	most.resize(points.size())
	most.fill(-Vector3.INF)
	for i: int in range(points.size()):
		var island: int = islands[i]
		least[island] = least[island].min(points[i])
		most[island] = most[island].max(points[i])
	var lengths: Dictionary[int, float] = {}
	for island: int in range(points.size()):
		if most[island].x >= least[island].x:
			var extent: Vector3 = most[island] - least[island]
			lengths[island] = extent[extent.max_axis_index()]
	return lengths

static func islands_of(arrays: Array) -> PackedInt32Array:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var islands := PackedInt32Array()
	islands.resize(points.size())
	var uvs: Variant = arrays[Mesh.ARRAY_TEX_UV]
	if not uvs is PackedVector2Array or (uvs as PackedVector2Array).size() != points.size():
		return islands
	var bare: Array = []
	bare.resize(Mesh.ARRAY_MAX)
	bare[Mesh.ARRAY_VERTEX] = points
	bare[Mesh.ARRAY_TEX_UV] = uvs
	var tool := SurfaceTool.new()
	tool.create_from_arrays(bare)
	tool.index()
	var welded: PackedInt32Array = tool.commit_to_arrays()[Mesh.ARRAY_INDEX]
	var parent := PackedInt32Array(range(points.size()))
	for t: int in range(0, index.size(), 3):
		var root: int = welded[index[t]]
		while parent[root] != root:
			parent[root] = parent[parent[root]]
			root = parent[root]
		for corner: int in range(t + 1, t + 3):
			var other: int = welded[index[corner]]
			while parent[other] != other:
				parent[other] = parent[parent[other]]
				other = parent[other]
			parent[other] = root
	for i: int in range(points.size()):
		var root: int = welded[i]
		while parent[root] != root:
			parent[root] = parent[parent[root]]
			root = parent[root]
		islands[i] = root
	return islands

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
