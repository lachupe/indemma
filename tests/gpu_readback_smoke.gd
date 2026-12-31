# tier: fast
extends "res://tests/test_support.gd"

# FEAT.154 (the laptop's stutters, 2026-10-29): a mesh's arrays read back from the GPU make the main thread wait for every
# frame of GPU work in flight (tools/gpu_sync_probe.gd), 100-520 ms of the laptop's `room.dressing` and `kit.mesh`.
# GpuReadback is the one way to read them: counted calls, synthetic, no map:
#   - a mesh made with GpuReadback.add_surface() reads its arrays with no read back, and what a caller writes into the
#     arrays it was given does not reach the ones kept;
#   - a mesh made elsewhere is read back once, then read from what was kept; a primitive (SphereMesh) is never read back;
#   - a model's mesh read back is kept on the disk: the same model's mesh in a later run (a new mesh, the same resource
#     path, the model file unchanged) reads from the disk, not the GPU; one of another size is read back;
#   - a texture's picture is read back once;
#   - a mesh copied (GpuReadback.copy(), the one copy of a mesh: Mesh.duplicate() reads every surface back): a mesh made
#     with add_surface() or commit() is made again from its arrays and levels of detail, no read back; another mesh is read
#     back once for all its copies; a copy has the source's surfaces, levels, materials, name, metadata and bounds; a kit
#     piece's copy (a room's toned tree) reads nothing back;
#   - an imported model's mesh and an imported picture on a cold cache (no kept arrays, no disk copy): read from the
#     imported files (ImportedSource), never through the GPU read path (counted: meshes, images and copy_reads stay),
#     and what is read equals what the renderer holds (surface_get_arrays(), `_surfaces`, get_image(): the dummy
#     renderer's own decoding of the same data; tools/imported_source_check.gd compares every asset on a real GPU);
#   - a mesh made at run time through GpuReadback.made()/add_held() and a picture kept with keep_image() read without
#     the GPU read path (counted: meshes and images stay), and what they give equals what the renderer gives back
#     (ImportedSource.held() against surface_get_arrays() for normals with and without tangents, colours, two UVs,
#     unnormalised normals, colours out of range);
#   - a kit tree (NatureKit): its trunk at five heights, its crown and its trunk again read back at most once a surface of
#     the model, and nothing the second time round (the dressing of a wood asks for every tree's trunk).
#
#   ./run.sh --headless --script tests/gpu_readback_smoke.gd

class DiskProbe extends GpuReadback:
	static func finish(path: String, aside: String, size: int, result: Error) -> Error:
		return _finish_disk(path, aside, size, result)

	static func replace_and_read(path: String, mesh: Mesh, expected: Array) -> Array:
		if _write_disk(path, mesh.resource_path, expected) != OK:
			return []
		return _from_disk(mesh, 0)

var failed: bool = false

func shapes() -> Array[PrimitiveMesh]:
	var box := BoxMesh.new()
	box.size = Vector3(1.2, 0.4, 3.0)
	var cut := box.duplicate() as BoxMesh
	cut.subdivide_width = 2
	cut.subdivide_height = 1
	cut.subdivide_depth = 3
	var prism := PrismMesh.new()
	prism.size = Vector3(2.0, 1.5, 0.7)
	prism.left_to_right = 0.3
	var steps := prism.duplicate() as PrismMesh
	steps.subdivide_width = 1
	steps.subdivide_height = 2
	steps.subdivide_depth = 1
	var plane := ShapeLibrary.make_plane(Vector2(4.0, 6.0), 3)
	plane.center_offset = Vector3(0.1, 0.2, 0.3)
	var side := plane.duplicate() as PlaneMesh
	side.orientation = PlaneMesh.FACE_X
	var open_tube := ShapeLibrary.make_cylinder(0.5, 0.2, 2.0, 7, 0)
	open_tube.cap_top = false
	return [box, cut, prism, steps, plane, side, open_tube, ShapeLibrary.make_quad(Vector2(2.0, 1.0), Vector3.UP), ShapeLibrary.make_cylinder(0.5, 0.0, 2.0, 12),
		ShapeLibrary.make_cylinder(0.5, 0.4, 2.0), ShapeLibrary.make_sphere(1.5, 2.0), ShapeLibrary.make_sphere(1.0, 1.0, 14, 5, true),
		ShapeLibrary.make_capsule(0.4, 2.0), ShapeLibrary.make_torus(0.6, 1.0)]

func shapes_laid() -> void:
	var before: Dictionary = GpuReadback.count()
	for shape: PrimitiveMesh in shapes():
		var laid: Array = GpuReadback.arrays(shape, 0)
		var engine: Array = shape.get_mesh_arrays()
		var name := "%s %s" % [shape.get_class(), ShapePoints.numbers_of(shape)]
		check(laid[Mesh.ARRAY_INDEX] == engine[Mesh.ARRAY_INDEX], name + ": the same triangles in the same order as the engine's")
		var worst: float = 0.0
		for kind: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL]:
			var ours: PackedVector3Array = laid[kind]
			var theirs: PackedVector3Array = engine[kind]
			check_eq(ours.size(), theirs.size(), name + ": as many points as the engine's")
			for index: int in mini(ours.size(), theirs.size()):
				worst = maxf(worst, ours[index].distance_to(theirs[index]))
		var turns: PackedFloat32Array = laid[Mesh.ARRAY_TANGENT]
		var engine_turns: PackedFloat32Array = engine[Mesh.ARRAY_TANGENT]
		check_eq(turns.size(), engine_turns.size(), name + ": as many tangents as the engine's")
		for index: int in mini(turns.size(), engine_turns.size()):
			worst = maxf(worst, absf(turns[index] - engine_turns[index]))
		var spots: PackedVector2Array = laid[Mesh.ARRAY_TEX_UV]
		var engine_spots: PackedVector2Array = engine[Mesh.ARRAY_TEX_UV]
		check_eq(spots.size(), engine_spots.size(), name + ": as many texture places as the engine's")
		for index: int in mini(spots.size(), engine_spots.size()):
			worst = maxf(worst, spots[index].distance_to(engine_spots[index]))
		check(worst < 0.0005, name + ": the engine's points, normals, tangents and texture places (%.6f off)" % worst)
	check(GpuReadback.count()["meshes"] == before["meshes"], "the points of a basic shape are worked out, never read back")
	var box := BoxMesh.new()
	GpuReadback.arrays(box, 0)
	box.size = Vector3(4.0, 1.0, 1.0)
	var grown: PackedVector3Array = GpuReadback.arrays(box, 0)[Mesh.ARRAY_VERTEX]
	check(is_equal_approx(absf(grown[0].x), 2.0), "a shape given another size has that size's points")
	box.flip_faces = true
	before = GpuReadback.count()
	GpuReadback.arrays(box, 0)
	check(GpuReadback.count()["meshes"] == before["meshes"] + 1, "a shape we do not work out is read back and counted")

func run() -> void:
	shapes_laid()
	var sphere: Array = SphereMesh.new().get_mesh_arrays()
	var made := ArrayMesh.new()
	var before: Dictionary = GpuReadback.count()
	GpuReadback.add_surface(made, Mesh.PRIMITIVE_TRIANGLES, sphere)
	check(GpuReadback.kept(made), "add_surface() keeps the arrays")
	var read: Array = GpuReadback.arrays(made, 0)
	check(GpuReadback.count()["meshes"] == before["meshes"], "a mesh made with add_surface() reads with no read back")
	check((read[Mesh.ARRAY_VERTEX] as PackedVector3Array) == (sphere[Mesh.ARRAY_VERTEX] as PackedVector3Array),
		"the arrays read are the ones given")
	var vertices: PackedVector3Array = read[Mesh.ARRAY_VERTEX]
	var first: Vector3 = vertices[0]
	vertices[0] += Vector3(5, 5, 5)
	read[Mesh.ARRAY_VERTEX] = vertices
	check((GpuReadback.arrays(made, 0)[Mesh.ARRAY_VERTEX] as PackedVector3Array)[0] == first,
		"what a caller writes into its arrays does not reach the kept ones")

	var plain := ArrayMesh.new()
	plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, sphere)
	before = GpuReadback.count()
	GpuReadback.arrays(plain, 0)
	GpuReadback.arrays(plain, 0)
	GpuReadback.arrays(plain, 0)
	check(GpuReadback.count()["meshes"] - before["meshes"] == 1, "a mesh made elsewhere is read back once, then kept: %d" % [GpuReadback.count()["meshes"] - before["meshes"]])

	# A primitive makes its arrays on the CPU: no read back, read as often as asked (smial.gd's trees, town_model.gd).
	var ball := SphereMesh.new()
	before = GpuReadback.count()
	for i: int in range(3):
		check((GpuReadback.arrays(ball, 0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() == (ball.get_mesh_arrays()[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(),
			"a primitive's arrays are its own")
	check(GpuReadback.count()["meshes"] == before["meshes"], "a primitive reads nothing back")

	# A model's mesh: its resource path names a file, whose modified time keys the disk's copy.
	var model_file: String = test_path("gpu_readback_model.glb")
	FileAccess.open(model_file, FileAccess.WRITE).store_string("a model")
	var first_run := ArrayMesh.new()
	first_run.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, sphere)
	first_run.resource_path = model_file + "::ArrayMesh_a"
	before = GpuReadback.count()
	GpuReadback.arrays(first_run, 0)
	var disk_file: String = GpuReadback._disk_file(first_run, 0)
	check(not disk_file.is_empty() and FileAccess.file_exists(disk_file), "a model's mesh read back is kept on the disk: %s" % disk_file)
	check_staging(first_run, disk_file, sphere)
	first_run.resource_path = ""
	var later_run := ArrayMesh.new()
	later_run.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, sphere)
	later_run.resource_path = model_file + "::ArrayMesh_a"
	var from_disk: Array = GpuReadback.arrays(later_run, 0)
	check(GpuReadback.count()["meshes"] - before["meshes"] == 1, "the same model's mesh in a later run reads from the disk")
	check(from_disk.size() == Mesh.ARRAY_MAX and (from_disk[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() == later_run.surface_get_array_len(0),
		"what the disk gives is the surface's arrays")
	later_run.resource_path = ""
	var other := ArrayMesh.new()
	var box: Array = BoxMesh.new().get_mesh_arrays()
	other.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, box)
	other.resource_path = model_file + "::ArrayMesh_a"
	before = GpuReadback.count()
	var fresh: Array = GpuReadback.arrays(other, 0)
	check(GpuReadback.count()["meshes"] - before["meshes"] == 1 and (fresh[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() == other.surface_get_array_len(0),
		"a surface of another size than the disk's copy is read back")
	other.resource_path = ""
	DirAccess.remove_absolute(disk_file)

	var picture := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	picture.fill(Color.RED)
	var texture := ImageTexture.create_from_image(picture)
	before = GpuReadback.count()
	GpuReadback.image(texture)
	var again: Image = GpuReadback.image(texture)
	check(GpuReadback.count()["images"] - before["images"] == 1, "a texture's picture is read back once")
	check(again != null and again.get_width() == 8, "the kept picture is the texture's")

	check_shared(box)
	check_copies(sphere, box)
	check_imported()
	check_held(sphere, box)
	check_born(sphere, box)
	check_helpers(sphere, box)

	var piece: String = "tree_broadleaf"
	var model: Mesh = NatureMeshes.mesh(piece)
	if model == null:
		skip("no kit tree %s in this checkout" % piece)
		return
	# Room building's rule: a kit piece copied for its room's palette (TerrainDressing.toned_mesh(), canopy_mesh()) reads
	# nothing back from the GPU.
	before = GpuReadback.count()
	var toned: Mesh = GpuReadback.copy(model)
	check(GpuReadback.count()["copy_reads"] == before["copy_reads"] and GpuReadback.count()["meshes"] == before["meshes"],
		"a kit piece's copy reads nothing back: %s" % str(GpuReadback.count()))
	check(toned.get_surface_count() == model.get_surface_count(), "a kit piece's copy has its surfaces")
	for surface: int in range(model.get_surface_count()):
		check((toned as ArrayMesh).surface_get_array_len(surface) == (model as ArrayMesh).surface_get_array_len(surface)
			and (toned as ArrayMesh).surface_get_array_index_len(surface) == (model as ArrayMesh).surface_get_array_index_len(surface)
			and toned.surface_get_material(surface) == model.surface_get_material(surface), "a kit piece's copy, surface %d, is the piece's" % surface)
	before = GpuReadback.count()
	for height: float in [0.1, 0.3, 0.5, 0.7, 0.9]:
		NatureMeshes.trunk_at(piece, height)
	NatureMeshes.crown(piece)
	var first_round: int = GpuReadback.count()["meshes"] - before["meshes"]
	check(first_round <= model.get_surface_count(), "a kit tree's trunks and crown read back at most once a surface: %d of %d" % [first_round, model.get_surface_count()])
	before = GpuReadback.count()
	for height: float in [0.2, 0.4, 0.6, 0.8, 1.0]:
		NatureMeshes.trunk_at(piece, height)
	check(GpuReadback.count()["meshes"] == before["meshes"], "a kit tree read again reads nothing back")
	end_test(1 if failed else 0)

func check_staging(mesh: ArrayMesh, path: String, expected: Array) -> void:
	var original: PackedByteArray = FileAccess.get_file_as_bytes(path)
	var aside: String = test_path("gpu_stage.part")
	for failure: Error in [ERR_FILE_CANT_WRITE, OK]:
		var file := FileAccess.open(aside, FileAccess.WRITE)
		file.store_8(1)
		file.close()
		var result: Error = DiskProbe.finish(path, aside, 2, failure)
		check(result != OK and not FileAccess.file_exists(aside) and FileAccess.get_file_as_bytes(path) == original,
			"a failed or short write leaves the last complete disk copy and removes the partial file")
	var blocked: String = test_path("gpu_blocked")
	var block := FileAccess.open(blocked, FileAccess.WRITE)
	block.store_8(1)
	block.close()
	var stage := FileAccess.open(aside, FileAccess.WRITE)
	stage.store_8(1)
	stage.close()
	check(DiskProbe.finish(blocked.path_join("file"), aside, 1, OK) != OK and not FileAccess.file_exists(aside),
		"a rename into a file fails and removes the stage")
	check(GpuReadback.arrays(mesh, 0)[Mesh.ARRAY_VERTEX] == expected[Mesh.ARRAY_VERTEX],
		"retained arrays survive staging failure")
	var restored: Array = DiskProbe.replace_and_read(path, mesh, expected)
	check(restored.size() == Mesh.ARRAY_MAX and restored[Mesh.ARRAY_VERTEX] == expected[Mesh.ARRAY_VERTEX],
		"retained arrays survive staging failure and can replace the disk copy")

static func read_shared(mesh: ArrayMesh, surface: int, box: Array) -> bool:
	for i: int in range(32):
		if not GpuReadback.at_hand(mesh):
			return false
		var other: Array = GpuReadback.arrays(mesh, 1 - surface)
		if other.size() != Mesh.ARRAY_MAX or other[Mesh.ARRAY_VERTEX] != box[Mesh.ARRAY_VERTEX]:
			return false
		GpuReadback.keep(mesh, surface, box)
		if not GpuReadback.kept(mesh, surface) or GpuReadback.surface_box(mesh, surface).size != Vector3.ONE:
			return false
	return true

func check_shared(box: Array) -> void:
	var mesh := ArrayMesh.new()
	GpuReadback.add_held(mesh, Mesh.PRIMITIVE_TRIANGLES, box)
	GpuReadback.add_held(mesh, Mesh.PRIMITIVE_TRIANGLES, box)
	var held: Array = mesh.get_meta(GpuReadback.HELD)
	var before: Dictionary = GpuReadback.count()
	var worker := Thread.new()
	var started: Error = worker.start(read_shared.bind(mesh, 0, box))
	check(started == OK, "a second mesh reader starts")
	var main_ok: bool = read_shared(mesh, 1, box)
	var other_ok: bool = started == OK and worker.wait_to_finish() == true
	check(main_ok and other_ok and GpuReadback.count()["meshes"] == before["meshes"],
		"concurrent reads and retention across two surfaces leave both available without GPU reads")
	check(held[0] is Array and held[1] is Array, "promoting held arrays leaves earlier snapshots intact")
	var boxes: Array = mesh.get_meta(GpuReadback.BOXES)
	var previous: Array = mesh.get_meta(GpuReadback.KEPT)
	var old: Array = previous[0]
	var returned: Array = GpuReadback.keep(mesh, 0, box)
	returned.clear()
	check(boxes[0] is Array and is_same(previous[0], old) and GpuReadback.arrays(mesh, 0).size() == Mesh.ARRAY_MAX,
		"earlier bounds and retained snapshots stay intact and callers cannot edit the retained arrays")

## GpuReadback.copy(): a mesh made through add_surface() is made again from its arrays and levels (no read back), any other
## read back once and its later copies made from what was kept; either way the copy has the source's surfaces, levels,
## materials, name and metadata, and the copy's own arrays read without the GPU. A SurfaceTool's mesh made through commit()
## copies with no read back.
func check_copies(sphere: Array, box: Array) -> void:
	var paint := StandardMaterial3D.new()
	var made := ArrayMesh.new()
	var indices: PackedInt32Array = sphere[Mesh.ARRAY_INDEX]
	var coarse: PackedInt32Array = indices.slice(0, (indices.size() / 6) * 3)
	GpuReadback.add_surface(made, Mesh.PRIMITIVE_TRIANGLES, sphere, [], {0.5: coarse})
	GpuReadback.add_surface(made, Mesh.PRIMITIVE_TRIANGLES, box)
	made.surface_set_material(0, paint)
	made.resource_name = "made"
	made.set_meta(&"trunks", {0.5: Vector2.ONE})
	made.custom_aabb = AABB(Vector3.ZERO, Vector3.ONE * 4.0)
	var before: Dictionary = GpuReadback.count()
	var copy: Mesh = GpuReadback.copy(made)
	var counted: Dictionary = GpuReadback.count()
	check(counted["copies"] - before["copies"] == 1 and counted["copy_reads"] == before["copy_reads"] and counted["meshes"] == before["meshes"],
		"a mesh made with add_surface() copies with no read back: %s" % str(counted))
	check(copy != made and copy.get_surface_count() == 2 and copy.surface_get_material(0) == paint and copy.resource_name == "made"
		and copy.get_meta(&"trunks", {}) == {0.5: Vector2.ONE} and (copy as ArrayMesh).custom_aabb == made.custom_aabb,
		"the copy has the source's surfaces, materials, name, metadata and bounds")
	for surface: int in range(2):
		check((copy as ArrayMesh).surface_get_array_len(surface) == made.surface_get_array_len(surface)
			and (copy as ArrayMesh).surface_get_array_index_len(surface) == made.surface_get_array_index_len(surface)
			and (copy as ArrayMesh).surface_get_format(surface) == made.surface_get_format(surface), "the copy's surface %d is the source's" % surface)
	# The levels of detail: what the renderer holds for each surface (the dummy renderer keeps it on the CPU).
	var theirs: Array = made.get(&"_surfaces")
	var ours: Array = copy.get(&"_surfaces")
	check((ours[0] as Dictionary).get("lods", []) == (theirs[0] as Dictionary).get("lods", []) and (theirs[0] as Dictionary).get("lods", []).size() > 0,
		"the copy keeps the source's levels of detail")
	check((ours[0] as Dictionary).get("vertex_data") == (theirs[0] as Dictionary).get("vertex_data"), "the copy's vertex data is the source's")
	before = GpuReadback.count()
	GpuReadback.arrays(copy, 0)
	GpuReadback.copy(copy)
	check(GpuReadback.count()["meshes"] == before["meshes"] and GpuReadback.count()["copy_reads"] == before["copy_reads"],
		"a copy's arrays and its own copy need no read back")

	var plain := ArrayMesh.new()
	plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, sphere)
	plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, box)
	before = GpuReadback.count()
	var first: Mesh = GpuReadback.copy(plain)
	var second: Mesh = GpuReadback.copy(plain)
	check(GpuReadback.count()["copy_reads"] - before["copy_reads"] == 2, "a mesh made elsewhere is read back once (2 surfaces) for its copies: %d"
		% [GpuReadback.count()["copy_reads"] - before["copy_reads"]])
	check(first.get_surface_count() == 2 and second.get_surface_count() == 2 and (second as ArrayMesh).surface_get_array_len(1) == plain.surface_get_array_len(1)
		and not second.has_meta(GpuReadback.SURFACES), "its copies are its surfaces, and keep nothing of the read")

	var tool := SurfaceTool.new()
	tool.create_from_arrays(sphere)
	var committed: ArrayMesh = GpuReadback.commit(tool)
	before = GpuReadback.count()
	GpuReadback.copy(committed)
	check(GpuReadback.count()["copy_reads"] == before["copy_reads"] and committed.surface_get_array_len(0) == (sphere[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(),
		"a SurfaceTool's mesh made with commit() copies with no read back")

## The cold start's rule (FEAT.154): an imported model's mesh and an imported picture, with nothing kept and no disk
## copy, read without the GPU read path.
const IMPORTED_MODEL: String = "res://assets/nature/naturekit/rock_tallA.glb"
const IMPORTED_PICTURE: String = "res://assets/dungeonkit/Textures/colormap.png"
func check_imported() -> void:
	if not FileAccess.file_exists(IMPORTED_MODEL + ".import") or not FileAccess.file_exists(IMPORTED_PICTURE + ".import"):
		skip("no imported %s or %s in this checkout" % [IMPORTED_MODEL, IMPORTED_PICTURE])
		return
	var disk: String = OS.get_environment(GpuReadback.DISK_ENV)
	OS.set_environment(GpuReadback.DISK_ENV, "0")
	var scene: PackedScene = ResourceLoader.load(IMPORTED_MODEL, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP)
	var root: Node = scene.instantiate()
	var mesh: ArrayMesh = (root.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	check(not mesh.resource_path.is_empty() and not GpuReadback.kept(mesh), "a fresh imported mesh: %s" % mesh.resource_path)
	var before: Dictionary = GpuReadback.count()
	var all_same: bool = true
	for surface: int in range(mesh.get_surface_count()):
		var read: Array = GpuReadback.arrays(mesh, surface)
		all_same = all_same and var_to_bytes(read) == var_to_bytes(mesh.surface_get_arrays(surface))
	var counted: Dictionary = GpuReadback.count()
	check(counted["meshes"] == before["meshes"] and counted["sources"] - before["sources"] == mesh.get_surface_count(),
		"an imported mesh on a cold cache is read from its imported file, not the GPU: %s" % str(counted))
	check(all_same, "the imported file's arrays are the renderer's")
	var other: Node = (ResourceLoader.load(IMPORTED_MODEL, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as PackedScene).instantiate()
	var fresh: ArrayMesh = (other.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	before = GpuReadback.count()
	var copy: Mesh = GpuReadback.copy(fresh)
	counted = GpuReadback.count()
	check(counted["copy_reads"] == before["copy_reads"] and counted["source_copies"] - before["source_copies"] == fresh.get_surface_count(),
		"an imported mesh's copy reads its surfaces from the imported file, not the GPU: %s" % str(counted))
	var ours: Array = copy.get(&"_surfaces")
	var theirs: Array = fresh.get(&"_surfaces")
	check(ours.size() == theirs.size() and (ours[0] as Dictionary).get("vertex_data") == (theirs[0] as Dictionary).get("vertex_data")
		and (ours[0] as Dictionary).get("index_data") == (theirs[0] as Dictionary).get("index_data")
		and copy.surface_get_material(0) == fresh.surface_get_material(0), "the copy is the imported mesh's")
	root.free()
	other.free()
	var texture: Texture2D = ResourceLoader.load(IMPORTED_PICTURE, "", ResourceLoader.CACHE_MODE_IGNORE)
	before = GpuReadback.count()
	var picture: Image = GpuReadback.image(texture)
	counted = GpuReadback.count()
	check(counted["images"] == before["images"] and counted["source_images"] - before["source_images"] == 1,
		"an imported picture is read from its .ctex file, not the GPU: %s" % str(counted))
	var want: Image = texture.get_image()
	check(picture != null and picture.get_format() == want.get_format() and picture.get_size() == want.get_size()
		and picture.get_data() == want.get_data(), "the .ctex file's picture is the renderer's")
	OS.set_environment(GpuReadback.DISK_ENV, disk)

## Meshes made at run time (FEAT.154, the 20 left on a cold walk: town models, way stones, stems, turned stairs) and
## the land's noise picture: what they give is what the renderer gives back, and nothing is read back.
func check_held(sphere: Array, box: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 154
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in range(90):
		tool.set_color(Color(rng.randf_range(-0.2, 1.3), rng.randf(), rng.randf(), rng.randf()))
		tool.set_uv(Vector2(rng.randf_range(-3.0, 3.0), rng.randf()))
		tool.set_uv2(Vector2(rng.randf(), rng.randf_range(0.0, 9.0)))
		tool.add_vertex(Vector3(rng.randf_range(-5.0, 5.0), rng.randf_range(-5.0, 5.0), rng.randf_range(-5.0, 5.0)))
	tool.generate_normals()
	var odd: Array = box.duplicate(true)
	var bent: PackedVector3Array = odd[Mesh.ARRAY_NORMAL]
	for i: int in range(bent.size()):
		bent[i] = bent[i] * rng.randf_range(0.3, 3.0) + Vector3(rng.randf_range(-0.2, 0.2), 0.0, rng.randf_range(-0.2, 0.2))
	odd[Mesh.ARRAY_NORMAL] = bent
	odd[Mesh.ARRAY_TANGENT] = null
	var cases: Dictionary[String, Array] = {"sphere": sphere, "box": box, "tool": tool.commit_to_arrays(), "odd normals": odd}
	for name: String in cases:
		var plain := ArrayMesh.new()
		plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, cases[name])
		var held: Array = ImportedSource.held(cases[name])
		check(not held.is_empty() and var_to_bytes(held) == var_to_bytes(plain.surface_get_arrays(0)),
			"what the renderer gives back for %s is worked out on the CPU, bit for bit" % name)
	var before: Dictionary = GpuReadback.count()
	var made: ArrayMesh = GpuReadback.made(tool)
	var added := ArrayMesh.new()
	GpuReadback.add_held(added, Mesh.PRIMITIVE_TRIANGLES, sphere)
	var read_made: Array = GpuReadback.arrays(made, 0)
	var read_added: Array = GpuReadback.arrays(added, 0)
	GpuReadback.arrays(made, 0)
	var counted: Dictionary = GpuReadback.count()
	check(counted["meshes"] == before["meshes"] and counted["held"] - before["held"] == 2,
		"a mesh made through made() or add_held() reads without the GPU, once: %s" % str(counted))
	check(var_to_bytes(read_made) == var_to_bytes(made.surface_get_arrays(0)) and var_to_bytes(read_added) == var_to_bytes(added.surface_get_arrays(0)),
		"and gives what the renderer gives back")
	var empty := SurfaceTool.new()
	empty.begin(Mesh.PRIMITIVE_TRIANGLES)
	check(GpuReadback.made(empty).get_surface_count() == 0, "an empty tool makes an empty mesh, as commit() does")
	var picture := Image.create(16, 16, true, Image.FORMAT_RGBA8)
	picture.fill(Color(0.2, 0.4, 0.6))
	var texture := ImageTexture.create_from_image(picture)
	GpuReadback.keep_image(texture, picture)
	before = GpuReadback.count()
	var got: Image = GpuReadback.image(texture)
	GpuReadback.image(texture)
	counted = GpuReadback.count()
	check(counted["images"] == before["images"] and counted["held_images"] - before["held_images"] == 1,
		"a picture kept with keep_image() reads without the GPU: %s" % str(counted))
	check(got != null and got.get_data() == texture.get_image().get_data() and got.get_format() == texture.get_image().get_format(),
		"and is the texture's")

func check_born(sphere: Array, box: Array) -> void:
	var first := SurfaceTool.new()
	first.create_from_arrays(sphere)
	var second := SurfaceTool.new()
	second.begin(Mesh.PRIMITIVE_TRIANGLES)
	second.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	for corner: Vector3 in [Vector3.ZERO, Vector3.RIGHT, Vector3.BACK]:
		second.set_custom(0, Color(corner.x, 0.25, corner.z, 1.0))
		second.add_vertex(corner)
	var before: Dictionary = GpuReadback.count()
	var mesh: ArrayMesh = GpuReadback.made(first)
	GpuReadback.made(second, mesh)
	GpuReadback.add_held(mesh, Mesh.PRIMITIVE_TRIANGLES, box, [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
	check(mesh.get_surface_count() == 3 and GpuReadback.at_hand(mesh), "a mesh made surface by surface through made() and add_held() has its arrays at hand")
	var early := GpuReadback.copy(mesh) as ArrayMesh
	var custom: Array = GpuReadback.arrays(mesh, 1)
	check(custom[Mesh.ARRAY_CUSTOM0] is PackedFloat32Array and (custom[Mesh.ARRAY_CUSTOM0] as PackedFloat32Array).size() == 12,
		"a surface with a custom channel reads it as it was made")
	GpuReadback.arrays(mesh, 0)
	GpuReadback.arrays(mesh, 2)
	var late := GpuReadback.copy(mesh) as ArrayMesh
	for copied: ArrayMesh in [early, late]:
		var same: bool = copied != null and copied.get_surface_count() == 3 and GpuReadback.at_hand(copied)
		for surface: int in range(3 if same else 0):
			same = same and copied.surface_get_array_len(surface) == mesh.surface_get_array_len(surface) \
				and (copied.surface_get_format(surface) & GpuReadback.CARRIED_FORMAT) == (mesh.surface_get_format(surface) & GpuReadback.CARRIED_FORMAT)
			GpuReadback.arrays(copied, surface)
		check(same, "its copy has its surfaces, their custom channels and flags, and its own arrays at hand")
	check(GpuReadback.faces(mesh) == GpuReadback.triangles(mesh).get_faces() and GpuReadback.faces(mesh).size() > 0, "faces() gives the mesh's triangles")
	var counted: Dictionary = GpuReadback.count()
	check(counted["meshes"] == before["meshes"] and counted["copy_reads"] == before["copy_reads"],
		"making, reading and copying it reads nothing back: %s" % str(counted))
	var sheet: ArrayMesh = GpuReadback.shown(first)
	GpuReadback.add_shown(sheet, Mesh.PRIMITIVE_TRIANGLES, box)
	check(sheet.get_surface_count() == 2 and GpuReadback.is_shown(sheet) and not GpuReadback.at_hand(sheet) and not GpuReadback.is_shown(mesh),
		"a mesh declared shown only keeps no arrays and says so")

func check_helpers(sphere: Array, box: Array) -> void:
	var place := Transform3D(Basis(Vector3.UP, 0.7).scaled(Vector3(2.0, 0.5, 1.5)), Vector3(3.0, 1.0, -2.0))
	var kept := ArrayMesh.new()
	GpuReadback.add_surface(kept, Mesh.PRIMITIVE_TRIANGLES, sphere)
	var cube := BoxMesh.new()
	for source: Mesh in [kept, cube]:
		var engine := SurfaceTool.new()
		engine.begin(Mesh.PRIMITIVE_TRIANGLES)
		engine.append_from(source, 0, place)
		engine.append_from(source, 0, Transform3D.IDENTITY)
		var ours := SurfaceTool.new()
		ours.begin(Mesh.PRIMITIVE_TRIANGLES)
		var before: Dictionary = GpuReadback.count()
		GpuReadback.append(ours, source, 0, place)
		GpuReadback.append(ours, source, 0, Transform3D.IDENTITY)
		check(GpuReadback.count()["meshes"] == before["meshes"], "append() of a %s reads nothing back" % source.get_class())
		var want: Array = engine.commit_to_arrays()
		var got: Array = ours.commit_to_arrays()
		for slot: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_INDEX]:
			check(want[slot] == got[slot], "append() of a %s gives the engine's arrays, slot %d" % [source.get_class(), slot])
		check(near(want[Mesh.ARRAY_NORMAL], got[Mesh.ARRAY_NORMAL], 3) and near(want[Mesh.ARRAY_TANGENT], got[Mesh.ARRAY_TANGENT], 4),
			"append() of a %s gives the engine's normals and tangents, within the GPU's packing of them" % source.get_class())
	var plain := ArrayMesh.new()
	plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, box)
	plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, sphere)
	var before_tri: Dictionary = GpuReadback.count()
	var shape: TriangleMesh = GpuReadback.triangles(plain)
	check(GpuReadback.count()["meshes"] - before_tri["meshes"] <= 2, "a mesh's triangles read each surface back at most once")
	check(shape.get_faces() == plain.get_faces(), "triangles() gives the engine's faces")
	before_tri = GpuReadback.count()
	check(GpuReadback.triangles(plain) == shape and GpuReadback.count()["meshes"] == before_tri["meshes"],
		"a mesh's triangles are kept: asked again, the same, nothing read back")
	GpuReadback.keep(plain, 0, sphere)
	check(GpuReadback.triangles(plain) != shape, "arrays kept anew drop the kept triangles")
	var block := BoxMesh.new()
	var boxed: TriangleMesh = GpuReadback.triangles(block)
	check(GpuReadback.triangles(block) == boxed, "a primitive's triangles are kept")
	block.size = Vector3(4.0, 1.0, 1.0)
	var reshaped: TriangleMesh = GpuReadback.triangles(block)
	check(reshaped != boxed and reshaped.get_faces() == block.get_faces(), "a primitive reshaped drops its kept triangles")
	var lines := ArrayMesh.new()
	var line_arrays: Array = []
	line_arrays.resize(Mesh.ARRAY_MAX)
	line_arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO, Vector3.UP])
	lines.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, line_arrays)
	for faceless: Mesh in [ArrayMesh.new(), lines]:
		var none: TriangleMesh = GpuReadback.triangles(faceless)
		check(none != null and none.get_faces().is_empty() and none.intersect_ray(Vector3(0.0, 5.0, 0.0), Vector3.DOWN).is_empty(),
			"a mesh without triangles gives an empty TriangleMesh, never null (%d surfaces)" % faceless.get_surface_count())
	check(FloorClear.tops(lines).is_empty() and FloorClear.turned_tops(lines, Transform3D.IDENTITY).is_empty(),
		"a floor read of a mesh without triangles finds no tops")

func near(want: Variant, got: Variant, width: int) -> bool:
	if want == null or got == null:
		return want == got
	var a: PackedFloat32Array = []
	var b: PackedFloat32Array = []
	if width == 3:
		var wa: PackedVector3Array = want
		var ga: PackedVector3Array = got
		for v: Vector3 in wa:
			a.append_array([v.x, v.y, v.z])
		for v: Vector3 in ga:
			b.append_array([v.x, v.y, v.z])
	else:
		a = want
		b = got
	if a.size() != b.size():
		return false
	for i: int in range(a.size()):
		if absf(a[i] - b[i]) > 0.01:
			return false
	return true

func _initialize() -> void:
	call_deferred("run")
