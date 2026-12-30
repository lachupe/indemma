extends SceneTree

const OUT: String = "res://assets/props/leaf-crowns/"
const KEYS: Array[float] = [1.0, 2.0]

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1:
		push_error("Expected the absolute path to the leaf crown build manifest")
		quit(1)
		return
	var jobs := TypedRead.arr_of(JsonFile.read(args[0]))
	if jobs.is_empty():
		push_error("Empty crown build manifest")
		quit(1)
		return
	for job: Variant in jobs:
		if not _build(TypedRead.dict_of(job)):
			push_error("Failed to build crown for %s" % str(job))
			quit(1)
			return
	quit(0)

static func _build(job: Dictionary) -> bool:
	var source := TypedRead.text(job, "source")
	var original := NatureMeshes.geometry_of_scene(ResourceLoader.load(source, "PackedScene") as PackedScene)
	if original == null or original.get_surface_count() != 1:
		return false
	var atlas := load(OUT + TypedRead.text(job, "atlas")) as Texture2D
	if atlas == null:
		return false
	var restore := Vector3(TypedRead.num(job, "x"), 0.0, TypedRead.num(job, "z"))
	var first := _pair(TypedRead.text(job, "near"), restore)
	var second := _pair(TypedRead.text(job, "middle"), restore)
	var third := _distant(job, original, restore)
	var wood := _part(TypedRead.dict_of(JsonFile.read(TypedRead.text(job, "wood"))), "wood", restore)
	if first.is_empty() or second.is_empty() or third.is_empty() or wood.is_empty():
		return false
	second[NatureMeshes.TreeFoliage.WOOD] = wood
	var combined := NatureMeshes.with_lod_blocks(first, [second, third], [null, null], [Mesh.PRIMITIVE_TRIANGLES, Mesh.PRIMITIVE_TRIANGLES], KEYS, [])
	var mesh := ArrayMesh.new()
	var levels: Array[Array] = []
	var whole := TypedRead.arr_of(TypedRead.meta(combined, GpuReadback.WHOLE))
	for surface: int in 2:
		var arrays := GpuReadback.arrays(combined, surface)
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var by_key := TypedRead.dict_of(whole[surface])
		var steps: Array[PackedInt32Array] = []
		for key: float in KEYS:
			var step: PackedInt32Array = by_key[key]
			if step.is_empty() or step.size() >= indices.size():
				push_error("A level must have fewer indices than its base surface")
				return false
			steps.append(step)
		levels.append(steps)
		GpuReadback.add_surface(mesh, Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_name(surface, "wood" if surface == 0 else "leaves")
	var distant_count := (levels[0][1] as PackedInt32Array).size() + (levels[1][1] as PackedInt32Array).size()
	if distant_count > 900:
		push_error("Distant tree exceeds 300 triangles, supply a matching distant pair")
		return false
	var leaves := _leaves(atlas, source)
	var mean := WoodCrowns.card_average(first[1], leaves, Image.load_from_file(OUT + TypedRead.text(job, "atlas")))
	if mean.size() != 2:
		push_error("No opaque foliage samples for %s" % source)
		return false
	leaves.set_meta(WoodCrowns.LEAF_TEXEL, mean)
	mesh.surface_set_material(1, leaves)
	mesh.set_meta(&"source_path", source)
	mesh.set_meta(&"source_box", original.get_aabb())
	mesh.set_meta(&"bark_surface", 0)
	var sizes: Array[float] = NatureMeshes.LEVEL_PIXELS.slice(0, NatureMeshes.TreeFoliage.LEVELS)
	mesh.set_meta(&"level_pixels", PackedFloat32Array(sizes))
	mesh.set_meta(&"level_indices", levels)
	mesh.set_meta(NatureMeshes.TreeFoliage.WOOD_ERROR, TypedRead.num(job, "wood_error"))
	var path := OUT + source.get_file().get_basename() + ".res"
	var error := _save(mesh, path)
	if error != OK:
		push_error("Cannot save %s (%s)" % [path, error_string(error)])
		return false
	var saved := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as ArrayMesh
	if not NatureMeshes.TreeFoliage.fits(saved, original, source, sizes):
		push_error("Saved crown does not match the runtime geometry contract for %s" % source)
		return false
	print("Built ", path)
	return true

static func _save(mesh: ArrayMesh, path: String) -> Error:
	var fresh := path.get_basename() + ".new.res"
	var error := ResourceSaver.save(mesh, fresh)
	if error != OK:
		return error
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(fresh), ProjectSettings.globalize_path(path))

static func _leaves(atlas: Texture2D, source: String) -> StandardMaterial3D:
	var leaves := MaterialLibrary.standard(Color.WHITE, 0.94, MaterialLibrary.VERTEX_COLOURS | MaterialLibrary.CULL_OFF).duplicate() as StandardMaterial3D
	leaves.resource_name = "leaves"
	leaves.albedo_texture = atlas
	leaves.metallic_specular = 0.15
	leaves.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	leaves.alpha_scissor_threshold = 0.42
	leaves.set_meta(Palette.CANOPY_CUTOUT, true)
	leaves.set_meta(PlantColours.MODEL, PlantColours.key_of(source))
	return leaves

static func _pair(path: String, restore: Vector3) -> Array[Array]:
	var packet := TypedRead.dict_of(JsonFile.read(path))
	if packet.is_empty():
		return []
	var pair: Array[Array] = []
	for name: String in ["wood", "leaves"]:
		var arrays := _part(packet, name, restore)
		if arrays.is_empty():
			return []
		pair.append(arrays)
	return pair

static func _part(packet: Dictionary, name: String, restore: Vector3) -> Array:
	var part := TypedRead.dict(packet, name)
	var points := PackedFloat32Array(TypedRead.arr(part, "p")).to_byte_array().to_vector3_array()
	var indices := PackedInt32Array(TypedRead.arr(part, "i"))
	if points.is_empty() or indices.is_empty() or indices.size() % 3 != 0:
		return []
	for i: int in points.size():
		points[i] += restore
	for i: int in range(0, indices.size(), 3):
		var b := indices[i + 1]
		indices[i + 1] = indices[i + 2]
		indices[i + 2] = b
	var arrays := Array()
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = PackedFloat32Array(TypedRead.arr(part, "n")).to_byte_array().to_vector3_array()
	arrays[Mesh.ARRAY_TEX_UV] = PackedFloat32Array(TypedRead.arr(part, "uv")).to_byte_array().to_vector2_array()
	arrays[Mesh.ARRAY_INDEX] = indices
	if part.has("c"):
		arrays[Mesh.ARRAY_COLOR] = PackedFloat32Array(TypedRead.arr(part, "c")).to_byte_array().to_color_array()
	return arrays

static func _distant(job: Dictionary, original: Mesh, restore: Vector3) -> Array:
	var pair := TypedRead.text(job, "distant")
	if not pair.is_empty():
		return _pair(pair, restore)
	var path := TypedRead.text(job, "far")
	if not path.is_empty():
		var far := NatureMeshes.geometry_of_scene(ResourceLoader.load(path, "PackedScene") as PackedScene)
		if far == null or far.get_surface_count() != 1:
			return []
		return [GpuReadback.arrays(far, 0), null]
	var data := GpuReadback.arrays(original, 0)
	var rings := FarTree.far_rings(data, original.get_aabb().get_center())
	if rings.is_empty():
		return []
	var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
	var vertices := PackedVector3Array()
	var directions := PackedVector3Array()
	var coords := PackedVector2Array()
	for index: int in rings:
		vertices.append(points[index])
		directions.append(normals[index])
		coords.append(uv[index])
	var block := Array()
	block.resize(Mesh.ARRAY_MAX)
	block[Mesh.ARRAY_VERTEX] = vertices
	block[Mesh.ARRAY_NORMAL] = directions
	block[Mesh.ARRAY_TEX_UV] = coords
	block[Mesh.ARRAY_INDEX] = PackedInt32Array(range(rings.size()))
	return [block, null]
