class_name GpuReadback
extends RefCounted

## The one way to read a mesh's arrays or a texture's picture back from the GPU (FEAT.154). Godot keeps a mesh's
## vertices and a texture's texels on the GPU only: ArrayMesh.surface_get_arrays() and Texture2D.get_image() copy them
## back, and to do that the renderer submits every piece of GPU work recorded so far and waits for it
## (tools/gpu_sync_probe.gd: with 30 ms of work pending either call takes 30 ms; an upload takes 0.2 ms). On a slow
## GPU that is behind by a frame or two that is the 100-520 ms the laptop's frame log found in `room.dressing` and
## `kit.mesh` (drm_syncobj_array_wait_timeout, 2026-10-29).
##
## So a mesh whose arrays are read again (a kit piece: its trunk, its crown, its LOD copies, its mean colour) is made
## through add_surface(), which keeps the arrays it was given on the mesh (KEPT); arrays() reads those and goes to the
## GPU only for a mesh made elsewhere (an imported model's, read once when the kit makes its piece). Every read back
## counts (count()) and is named "gpu.readback" in the long-frame log, so a stall left is named where it happens. A
## model's mesh read back is also kept on the disk (DISK_DIR) for the next runs.
## Thread-safe: BarrierPreload makes pieces on a worker.

## The arrays a mesh was made from, one entry a surface (add_surface()), kept on the mesh.
const KEPT: StringName = &"gpu_readback_arrays"
const BOXES: StringName = &"gpu_readback_boxes"
const TRIANGLES: StringName = &"gpu_readback_triangles"
const SINGLES: StringName = &"gpu_readback_singles"
## The read backs counted (count()), meshes' surfaces and pictures: static, under a lock, since BarrierPreload reads on a
## worker. Never reset: count() is read as a difference (the tests, the long-frame probe). (A RefCounted tally in
## Engine's meta crashed Godot on exit.)
static var _lock := Mutex.new()
static var _tally: PackedInt64Array = PackedInt64Array([0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])

## Set to 1, every read back is printed ("READBACK mesh|image <resource> ... frame=N"): what still waits for the GPU.
const LOG_ENV: String = "INDEMMA_READBACK_LOG"
static func logging() -> bool:
	return OS.get_environment(LOG_ENV) == "1"

## With INDEMMA_READBACK_LOG=1, who asked: " from=" and the first callers outside this file (script:line function), so a
## read back left names its maker. Empty on a thread (no stack there) or in a build without the debugger.
static func _callers() -> String:
	var found: PackedStringArray = []
	for frame: Dictionary in get_stack():
		if str(frame.get("source", "")).ends_with("gpu_readback.gd"):
			continue
		found.append("%s:%d %s" % [str(frame["source"]).get_file(), TypedRead.int_val(frame["line"]), frame["function"]])
		if found.size() >= 6:
			break
	return " from=" + ",".join(found) if not found.is_empty() else ""

static func _named(resource: Resource) -> String:
	return resource.resource_path if not resource.resource_path.is_empty() else "%s#%s" % [resource.get_class(), resource.resource_name]

static func _counted(kind: int) -> void:
	_lock.lock()
	_tally[kind] += 1
	_lock.unlock()

static func surface_box(mesh: Mesh, surface: int) -> AABB:
	if surface >= mesh.get_surface_count():
		return mesh.get_aabb()
	var custom: Variant = mesh.get("custom_aabb")
	if (mesh is PrimitiveMesh or mesh.get_surface_count() == 1) and (not custom is AABB or custom == AABB()):
		return mesh.get_aabb()
	var boxes: Array = mesh.get_meta(BOXES) if mesh.has_meta(BOXES) else []
	var count: int = (mesh as ArrayMesh).surface_get_array_len(surface) if mesh is ArrayMesh else -1
	if surface < boxes.size() and boxes[surface] is Array and boxes[surface][1] == count:
		return boxes[surface][0]
	var points: PackedVector3Array = PackedVector3Array()
	var read: Array = arrays(mesh, surface)
	if read.size() > Mesh.ARRAY_VERTEX and read[Mesh.ARRAY_VERTEX] is PackedVector3Array:
		points = read[Mesh.ARRAY_VERTEX]
	var box: AABB = mesh.get_aabb()
	if not points.is_empty():
		box = AABB(points[0], Vector3.ZERO)
		for point: Vector3 in points:
			box = box.expand(point)
	if boxes.size() <= surface:
		boxes.resize(surface + 1)
	boxes[surface] = [box, count]
	mesh.set_meta(BOXES, boxes)
	return box

static func _forget(mesh: Mesh, surface: int) -> void:
	if mesh.has_meta(TRIANGLES):
		mesh.remove_meta(TRIANGLES)
	if not mesh.has_meta(BOXES):
		return
	var boxes: Array = mesh.get_meta(BOXES)
	if surface < boxes.size():
		boxes[surface] = null
		mesh.set_meta(BOXES, boxes)

## Surface `surface` of `mesh`, as surface_get_arrays() gives it: the arrays kept on it (made with add_surface(), or
## read back once before), a deep copy (a packed array is shared by reference, and callers write theirs); else, for a
## model's mesh read back in an earlier run, from the disk (DISK_DIR); else read back from the GPU, kept on the mesh and
## on the disk, so that a model's mesh is read back once a model version, not once a run or once a call. Kept arrays
## whose vertex count is no longer the surface's (the mesh made again in place) are read again.
static func arrays(mesh: Mesh, surface: int) -> Array:
	# A primitive (a SphereMesh, a BoxMesh) makes its one surface's arrays on the CPU.
	if mesh is PrimitiveMesh and surface == 0:
		return (mesh as PrimitiveMesh).get_mesh_arrays()
	var held: Variant = mesh.get_meta(KEPT) if mesh.has_meta(KEPT) else null
	if held is Array:
		var held_list: Array = held
		if surface < held_list.size() and held_list[surface] is Array:
			var mine: Array = held_list[surface]
			if _fits(mine, mesh, surface):
				return mine.duplicate(true)
	var made_from: Array = _from_held(mesh, surface)
	if not made_from.is_empty():
		return made_from
	var stored: Array = _from_disk(mesh, surface)
	if not stored.is_empty():
		keep(mesh, surface, stored)
		return stored
	var source: Array = _from_source(mesh, surface)
	if not source.is_empty():
		return source
	_counted(0)
	_orphan(mesh, "surface=%d" % surface)
	FrameBudget.begin(&"gpu.readback")
	var read: Array = mesh.surface_get_arrays(surface)
	FrameBudget.end(&"gpu.readback")
	_to_disk(mesh, surface, keep(mesh, surface, read))
	return read

## Surface `surface` of an imported model's mesh read from its imported file on the CPU (ImportedSource), counted
## (count()["sources"]) and named "readback.source" in the long-frame log; kept on the mesh and on the disk as a read back
## is. Empty when the file cannot be read so (then the GPU is asked). The whole mesh's surfaces are decoded at once and
## kept, since a model's other surfaces are asked for next.
static func _from_source(mesh: Mesh, surface: int) -> Array:
	if OS.get_environment(SOURCE_ENV) == "0":
		return []
	FrameBudget.begin(&"readback.source")
	var raw: Array = ImportedSource.surfaces(mesh, source_path(mesh))
	var wanted: Array = []
	var decoded_count: int = 0
	for at: int in range(raw.size()):
		var raw_surface: Dictionary = raw[at]
		var decoded: Array = ImportedSource.decode(raw_surface)
		if not _fits(decoded, mesh, at):
			continue
		decoded_count += 1
		_to_disk(mesh, at, keep(mesh, at, decoded))
		if at == surface:
			wanted = decoded
	FrameBudget.end(&"readback.source")
	_lock.lock()
	_tally[8] += decoded_count
	_lock.unlock()
	if decoded_count > 0 and logging():
		print("READBACK source mesh %s surfaces=%d frame=%d" % [_named(mesh), decoded_count, Engine.get_process_frames()])
	return wanted

const HELD_ENV: String = "INDEMMA_READBACK_HELD"
const HELD: StringName = &"gpu_readback_held"
const SHOWN: StringName = &"gpu_readback_shown"
const CARRIED_FORMAT: int = (0xFFF << Mesh.ARRAY_FORMAT_CUSTOM_BASE) | Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES

static func made(tool: SurfaceTool, onto: ArrayMesh = null) -> ArrayMesh:
	var at: int = onto.get_surface_count() if onto != null else 0
	var mesh: ArrayMesh = tool.commit(onto)
	if mesh.get_surface_count() == at + 1:
		_hold(mesh, at, tool.commit_to_arrays())
	return mesh

static func add_held(mesh: ArrayMesh, primitive: Mesh.PrimitiveType, arrays: Array, blend_shapes: Array = [],
		lods: Dictionary = {}, flags: int = 0) -> void:
	var at: int = mesh.get_surface_count()
	mesh.add_surface_from_arrays(primitive, arrays, blend_shapes, lods, flags)
	if mesh.get_surface_count() != at + 1:
		return
	if lods.is_empty() and blend_shapes.is_empty():
		_hold(mesh, at, arrays.duplicate(true))
	else:
		keep(mesh, at, arrays)

static func shown(tool: SurfaceTool, onto: ArrayMesh = null) -> ArrayMesh:
	var mesh: ArrayMesh = tool.commit(onto)
	mesh.set_meta(SHOWN, true)
	return mesh

static func add_shown(mesh: ArrayMesh, primitive: Mesh.PrimitiveType, arrays: Array, blend_shapes: Array = [],
		lods: Dictionary = {}, flags: int = 0) -> void:
	mesh.add_surface_from_arrays(primitive, arrays, blend_shapes, lods, flags)
	mesh.set_meta(SHOWN, true)

static func is_shown(mesh: Mesh) -> bool:
	return mesh != null and mesh.has_meta(SHOWN)

static func _orphan(mesh: Mesh, what: String) -> void:
	var line: String = "READBACK %s %s %s frame=%d%s" % ["shown mesh" if is_shown(mesh) else "mesh", _named(mesh), what,
		Engine.get_process_frames(), _callers()]
	if logging():
		print(line)
	if OS.is_debug_build():
		push_error("GpuReadback: a mesh with no arrays at hand is read back from the GPU (make it through made(), add_held(), commit() or add_surface()): " + line)

static func _hold(mesh: ArrayMesh, surface: int, arrays: Array) -> void:
	var held: Array = mesh.get_meta(HELD) if mesh.has_meta(HELD) else []
	if held.size() <= surface:
		held.resize(surface + 1)
	held[surface] = arrays
	mesh.set_meta(HELD, held)
	_forget(mesh, surface)

static func _held_at(mesh: Mesh, surface: int) -> Array:
	if not mesh.has_meta(HELD) or OS.get_environment(HELD_ENV) == "0":
		return []
	var held: Array = mesh.get_meta(HELD)
	if surface >= held.size() or not held[surface] is Array:
		return []
	var arrays: Array = held[surface]
	return arrays

static func _from_held(mesh: Mesh, surface: int) -> Array:
	var held_arrays: Array = _held_at(mesh, surface)
	if held_arrays.is_empty():
		return []
	FrameBudget.begin(&"readback.source")
	var read: Array = ImportedSource.held(held_arrays) if not ImportedSource.renderer().is_empty() else []
	FrameBudget.end(&"readback.source")
	if read.is_empty():
		read = held_arrays
	var held: Array = mesh.get_meta(HELD)
	held[surface] = null
	if not _fits(read, mesh, surface):
		return []
	_counted(11)
	if logging():
		print("READBACK held mesh %s surface=%d frame=%d" % [_named(mesh), surface, Engine.get_process_frames()])
	keep(mesh, surface, read)
	return read.duplicate(true)

static func _born(mesh: ArrayMesh) -> Array:
	var found: Array = []
	if not mesh.has_meta(HELD) or mesh.get_blend_shape_count() > 0 or OS.get_environment(HELD_ENV) == "0":
		return found
	var kept: Array = mesh.get_meta(KEPT) if mesh.has_meta(KEPT) else []
	for surface: int in range(mesh.get_surface_count()):
		var arrays: Array = _held_at(mesh, surface)
		if arrays.is_empty() and surface < kept.size() and kept[surface] is Array:
			arrays = kept[surface]
		if not _fits(arrays, mesh, surface):
			return []
		found.append(arrays)
	return found

## Keeps `picture` as `texture`'s (ImageTexture.create_from_image(picture)), so image() needs no GPU: where the renderer
## gives back the same data (ImportedSource's formats; elsewhere image() reads the GPU as before). Counted when read
## (count()["held_images"]).
const HELD_IMAGE: StringName = &"gpu_readback_held_image"
static func keep_image(texture: Texture2D, picture: Image) -> void:
	if picture == null or ImportedSource.renderer().is_empty():
		return
	var mine: Image = ImportedSource._as_texture(picture.duplicate() as Image)
	if mine != null:
		texture.set_meta(HELD_IMAGE, mine)

## Set to 0, imported models' meshes and pictures are read back from the GPU as before, not from their imported files.
const SOURCE_ENV: String = "INDEMMA_READBACK_SOURCE"

## Whether `arrays` still are surface `surface` of `mesh`: as many vertices (an ArrayMesh says how many; another kind
## of mesh, any).
static func _fits(arrays: Array, mesh: Mesh, surface: int) -> bool:
	if arrays.size() <= Mesh.ARRAY_VERTEX or not arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array:
		return false
	if not mesh is ArrayMesh:
		return true
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	return vertices.size() == (mesh as ArrayMesh).surface_get_array_len(surface)

## Where the arrays of a model's meshes read back are kept between runs: one file a mesh's surface, named by the mesh's
## resource path ("res://assets/x.glb::ArrayMesh_id"), holding the model file's modified time and the arrays
## (FileAccess.store_var()). A model changed, or a surface of another size, is read back again. A mesh made at run time
## (no resource path) is not kept here. INDEMMA_READBACK_DISK=0 turns it off.
const DISK_DIR: String = "user://cache/readback"
const DISK_ENV: String = "INDEMMA_READBACK_DISK"
const DISK_VERSION: int = 1

static func _disk_file(mesh: Mesh, surface: int) -> String:
	if source_path(mesh).is_empty() or OS.get_environment(DISK_ENV) == "0":
		return ""
	return "%s/%s-%d.bin" % [DISK_DIR, source_path(mesh).md5_text(), surface]

static func _source_time(source: String) -> int:
	return FileAccess.get_modified_time(source.get_slice("::", 0))

const FROM: StringName = &"gpu_readback_from"
static func source_path(mesh: Mesh) -> String:
	return mesh.resource_path if not mesh.resource_path.is_empty() else str(mesh.get_meta(FROM, ""))

static func _from_disk(mesh: Mesh, surface: int) -> Array:
	var path: String = _disk_file(mesh, surface)
	if path.is_empty() or not FileAccess.file_exists(path):
		return []
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return []
	var record: Variant = file.get_var()
	if not record is Array:
		return []
	var fields: Array = record
	if fields.size() != 4 or fields[0] != DISK_VERSION or fields[1] != source_path(mesh) \
			or TypedRead.int_val(fields[2]) != _source_time(source_path(mesh)) or not fields[3] is Array:
		return []
	var stored: Array = fields[3]
	if not _fits(stored, mesh, surface):
		return []
	return stored

static func _to_disk(mesh: Mesh, surface: int, kept_arrays: Array) -> void:
	var path: String = _disk_file(mesh, surface)
	if path.is_empty() or not _fits(kept_arrays, mesh, surface):
		return
	IoQueue.in_order(_write_disk.bind(path, source_path(mesh), kept_arrays), path)

static func _write_disk(path: String, source: String, kept_arrays: Array) -> void:
	DirAccess.make_dir_recursive_absolute(DISK_DIR)
	var aside: String = "%s.%d.part" % [path, Threads.current()]
	var file := FileAccess.open(aside, FileAccess.WRITE)
	if file == null:
		return
	file.store_var([DISK_VERSION, source, _source_time(source), kept_arrays])
	file.close()
	DirAccess.rename_absolute(aside, path)

const IMAGE: StringName = &"gpu_readback_image"
static func image(texture: Texture2D) -> Image:
	var held: Variant = texture.get_meta(IMAGE) if texture.has_meta(IMAGE) else null
	if held is Image:
		var held_image: Image = held
		return held_image.duplicate() as Image
	# A picture made at run time and kept (keep_image()).
	var made_picture: Variant = texture.get_meta(HELD_IMAGE) if texture.has_meta(HELD_IMAGE) and OS.get_environment(HELD_ENV) != "0" else null
	if made_picture is Image:
		_counted(12)
		if logging():
			print("READBACK held image %s frame=%d" % [_named(texture), Engine.get_process_frames()])
		texture.set_meta(IMAGE, made_picture)
		texture.remove_meta(HELD_IMAGE)
		var made_image: Image = made_picture
		return made_image.duplicate() as Image
	# An imported picture: from its .ctex file, the data the GPU texture was made from (ImportedSource), no GPU.
	if OS.get_environment(SOURCE_ENV) != "0":
		FrameBudget.begin(&"readback.source")
		var source: Image = ImportedSource.image(texture)
		FrameBudget.end(&"readback.source")
		if source != null:
			_counted(9)
			if logging():
				print("READBACK source image %s frame=%d" % [_named(texture), Engine.get_process_frames()])
			texture.set_meta(IMAGE, source.duplicate())
			return source
	_counted(1)
	if logging():
		print("READBACK image %s frame=%d" % [_named(texture), Engine.get_process_frames()] + _callers())
	FrameBudget.begin(&"gpu.readback")
	var read: Image = texture.get_image()
	FrameBudget.end(&"gpu.readback")
	if read != null:
		texture.set_meta(IMAGE, read.duplicate())
	return read

static func screen(texture: ViewportTexture) -> Image:
	if texture == null or DisplayServer.get_name() == "headless":
		return null
	_counted(1)
	if logging():
		print("READBACK screen frame=%d" % Engine.get_process_frames() + _callers())
	FrameBudget.begin(&"gpu.readback")
	var read: Image = texture.get_image()
	FrameBudget.end(&"gpu.readback")
	return read

## Adds a surface to `mesh` from `arrays` (ArrayMesh.add_surface_from_arrays()) and keeps the arrays on it, so that
## arrays() reads them without the GPU. For a mesh whose arrays are read again; the copy costs its memory once.
static func add_surface(mesh: ArrayMesh, primitive: Mesh.PrimitiveType, arrays: Array, blend_shapes: Array = [],
		lods: Dictionary = {}, flags: int = 0) -> void:
	var at: int = mesh.get_surface_count()
	mesh.add_surface_from_arrays(primitive, arrays, blend_shapes, lods, flags)
	var kept: Array = mesh.get_meta(KEPT) if mesh.has_meta(KEPT) else []
	kept.resize(at + 1)
	kept[at] = arrays.duplicate(true)
	mesh.set_meta(KEPT, kept)
	_forget(mesh, at)
	# The levels of detail too, for copy(); a surface added otherwise (no entry) leaves the mesh to be read back.
	var levels: Array = mesh.get_meta(WHOLE) if mesh.has_meta(WHOLE) else []
	if levels.size() == at:
		levels.append(lods.duplicate(true))
		mesh.set_meta(WHOLE, levels)

static func keep(mesh: Mesh, surface: int, arrays: Array) -> Array:
	var kept: Array = mesh.get_meta(KEPT) if mesh.has_meta(KEPT) else []
	if kept.size() <= surface:
		kept.resize(surface + 1)
	var mine: Array = arrays.duplicate(true)
	kept[surface] = mine
	mesh.set_meta(KEPT, kept)
	_forget(mesh, surface)
	return mine

## Whether `mesh`'s surface `surface` reads without the GPU.
static func kept(mesh: Mesh, surface: int = 0) -> bool:
	var held: Variant = mesh.get_meta(KEPT) if mesh.has_meta(KEPT) else null
	if not held is Array:
		return false
	var held_list: Array = held
	return surface < held_list.size() and held_list[surface] is Array

static func at_hand(mesh: Mesh) -> bool:
	if mesh is PrimitiveMesh or not source_path(mesh).is_empty():
		return true
	var held: Array = mesh.get_meta(HELD) if mesh.has_meta(HELD) else []
	var holds: bool = OS.get_environment(HELD_ENV) != "0"
	for surface: int in range(mesh.get_surface_count()):
		if not kept(mesh, surface) and not (holds and surface < held.size() and held[surface] is Array):
			return false
	return true

static func own_meta(key: StringName) -> bool:
	return str(key).begins_with("gpu_readback")

## Read backs since the start: {"meshes": surfaces read, "images": pictures read, "copies": meshes copied (copy()),
## "copy_reads": the surfaces those copies read back from the GPU}; and what was read from imported files instead, no
## GPU (ImportedSource): "sources" surfaces decoded, "source_images" pictures, "source_copies" surfaces of copies; and
## what meshes and pictures made at run time gave from what they were made from: "held" surfaces, "held_images" pictures.
static func count() -> Dictionary:
	_lock.lock()
	var result: Dictionary = {"meshes": _tally[0], "images": _tally[1], "copies": _tally[2], "copy_reads": _tally[3],
		"sources": _tally[8], "source_images": _tally[9], "source_copies": _tally[10], "held": _tally[11], "held_images": _tally[12],
		"appends": _tally[13], "append_usec": _tally[14], "triangles": _tally[15], "triangles_usec": _tally[16]}
	_lock.unlock()
	return result

static func append_arrays(tool: SurfaceTool, arrays: Array, place: Transform3D) -> void:
	var held: Array[Array] = [arrays]
	tool.append_from(CpuMesh.new(held, PackedInt32Array([Mesh.PRIMITIVE_TRIANGLES])), 0, place)

static func append(tool: SurfaceTool, mesh: Mesh, surface: int, place: Transform3D) -> void:
	var at: int = Time.get_ticks_usec()
	var held: Array[Array] = [_cpu_arrays(mesh, surface)]
	tool.append_from(CpuMesh.new(held, PackedInt32Array([_primitive(mesh, surface)])), 0, place)
	_timed(13, Time.get_ticks_usec() - at)

static func faces(mesh: Mesh) -> PackedVector3Array:
	return triangles(mesh).get_faces()

static func triangles(mesh: Mesh) -> TriangleMesh:
	var at: int = Time.get_ticks_usec()
	var sizes: PackedInt32Array = _sizes(mesh)
	if mesh.has_meta(TRIANGLES):
		var kept: Array = mesh.get_meta(TRIANGLES)
		var kept_sizes: PackedInt32Array = kept[1]
		if kept_sizes == sizes:
			var known: TriangleMesh = kept[0]
			_timed(15, Time.get_ticks_usec() - at)
			return known
	var held: Array[Array] = []
	var primitives: PackedInt32Array = []
	for surface: int in range(mesh.get_surface_count()):
		held.append(_cpu_arrays(mesh, surface))
		primitives.append(_primitive(mesh, surface))
	var found: TriangleMesh = CpuMesh.new(held, primitives).generate_triangle_mesh()
	if found == null:
		found = TriangleMesh.new()
	mesh.set_meta(TRIANGLES, [found, sizes])
	if mesh is PrimitiveMesh and not mesh.changed.is_connected(_reshaped.bind(mesh.get_instance_id())):
		mesh.changed.connect(_reshaped.bind(mesh.get_instance_id()), CONNECT_ONE_SHOT)
	_timed(15, Time.get_ticks_usec() - at)
	return found

static func _reshaped(id: int) -> void:
	var mesh: Mesh = instance_from_id(id) as Mesh
	if mesh != null and mesh.has_meta(TRIANGLES):
		mesh.remove_meta(TRIANGLES)

static func drawn_surface(mesh: Mesh, surface: int) -> Dictionary:
	return RenderingServer.mesh_get_surface(mesh.get_rid(), surface)

static func _primitive(mesh: Mesh, surface: int) -> int:
	if mesh is ArrayMesh:
		return (mesh as ArrayMesh).surface_get_primitive_type(surface)
	return Mesh.PRIMITIVE_TRIANGLES

static func _sizes(mesh: Mesh) -> PackedInt32Array:
	var sizes: PackedInt32Array = []
	if mesh is ArrayMesh:
		for surface: int in range(mesh.get_surface_count()):
			sizes.append((mesh as ArrayMesh).surface_get_array_len(surface))
	return sizes

static func _cpu_arrays(mesh: Mesh, surface: int) -> Array:
	if mesh is PrimitiveMesh and surface == 0:
		return (mesh as PrimitiveMesh).get_mesh_arrays()
	if mesh.has_meta(KEPT):
		var held: Array = mesh.get_meta(KEPT)
		if surface < held.size() and held[surface] is Array:
			var mine: Array = held[surface]
			if _fits(mine, mesh, surface):
				return mine
	return arrays(mesh, surface)

static func singles(mesh: Mesh) -> Array[Mesh]:
	var parts: Array[Mesh] = []
	if mesh.get_surface_count() == 1:
		parts.append(mesh)
		return parts
	if mesh.has_meta(SINGLES):
		parts.assign(mesh.get_meta(SINGLES) as Array)
		return parts
	for surface: int in range(mesh.get_surface_count()):
		var single := ArrayMesh.new()
		add_held(single, mesh.surface_get_primitive_type(surface), arrays(mesh, surface))
		parts.append(single)
	mesh.set_meta(SINGLES, parts)
	return parts

static func corners(mesh: Mesh) -> PackedVector3Array:
	var found := PackedVector3Array()
	for surface: int in range(mesh.get_surface_count()):
		if _primitive(mesh, surface) != Mesh.PRIMITIVE_TRIANGLES:
			continue
		var read: Array = _held_at(mesh, surface)
		if read.is_empty() or not _fits(read, mesh, surface):
			read = _cpu_arrays(mesh, surface)
		var points: PackedVector3Array = read[Mesh.ARRAY_VERTEX]
		if not read[Mesh.ARRAY_INDEX] is PackedInt32Array:
			found.append_array(points)
			continue
		var order: PackedInt32Array = read[Mesh.ARRAY_INDEX]
		var at: int = found.size()
		found.resize(at + order.size())
		for i: int in order.size():
			found[at + i] = points[order[i]]
	return found

static func _timed(kind: int, usec: int) -> void:
	_lock.lock()
	_tally[kind] += 1
	_tally[kind + 1] += usec
	_lock.unlock()

const WHOLE: StringName = &"gpu_readback_whole"
const SURFACES: StringName = &"gpu_readback_surfaces"
static func copy(mesh: Mesh) -> Mesh:
	if not mesh is ArrayMesh:
		return mesh.duplicate()
	var source := mesh as ArrayMesh
	var result := ArrayMesh.new()
	var whole: bool = _whole(source)
	var born: Array = [] if whole else _born(source)
	_lock.lock()
	_tally[2] += 1
	_lock.unlock()
	if not born.is_empty():
		for surface: int in range(source.get_surface_count()):
			var born_arrays: Array = born[surface]
			result.add_surface_from_arrays(source.surface_get_primitive_type(surface), born_arrays, [], {},
				source.surface_get_format(surface) & CARRIED_FORMAT)
	elif whole:
		var kept: Array = source.get_meta(KEPT)
		var levels: Array = source.get_meta(WHOLE)
		for surface: int in range(source.get_surface_count()):
			var kept_arrays: Array = kept[surface]
			var kept_levels: Dictionary = levels[surface]
			result.add_surface_from_arrays(source.surface_get_primitive_type(surface), kept_arrays, [], kept_levels)
	else:
		result.set(&"_surfaces", surfaces_of(source))
		result.blend_shape_mode = source.blend_shape_mode
		if not source.resource_path.is_empty():
			result.set_meta(FROM, source.resource_path)
	for surface: int in range(source.get_surface_count()):
		result.surface_set_material(surface, source.surface_get_material(surface))
		result.surface_set_name(surface, source.surface_get_name(surface))
	result.resource_name = source.resource_name
	result.custom_aabb = source.custom_aabb
	result.shadow_mesh = source.shadow_mesh
	result.lightmap_size_hint = source.lightmap_size_hint
	for key: StringName in source.get_meta_list():
		if key == SURFACES:
			continue
		var value: Variant = source.get_meta(key)
		# The kept arrays' list is the copy's own (keep() writes into it), its arrays shared: arrays() hands out copies.
		var carried: Variant = value
		if value is Array:
			var value_list: Array = value
			carried = value_list.duplicate()
		elif value is Dictionary:
			var value_table: Dictionary = value
			carried = value_table.duplicate()
		result.set_meta(key, carried)
	return result

static func surfaces_of(source: ArrayMesh) -> Array:
	var surfaces: Variant = source.get_meta(SURFACES) if source.has_meta(SURFACES) else null
	if not surfaces is Array or TypedRead.arr_of(surfaces).size() != source.get_surface_count():
		surfaces = _source_surfaces(source)
	if not surfaces is Array or TypedRead.arr_of(surfaces).size() != source.get_surface_count():
		_lock.lock()
		_tally[3] += source.get_surface_count()
		_lock.unlock()
		_orphan(source, "copy surfaces=%d" % source.get_surface_count())
		FrameBudget.begin(&"gpu.readback")
		surfaces = source.get(&"_surfaces")
		FrameBudget.end(&"gpu.readback")
		source.set_meta(SURFACES, surfaces)
	var listed: Array = surfaces
	return listed

static func reskin(mesh: ArrayMesh, skins: Dictionary) -> bool:
	var given: Array = surfaces_of(mesh)
	var surfaces: Array = []
	for surface: int in range(given.size()):
		var entry: Dictionary = given[surface]
		surfaces.append(entry.duplicate())
	for surface: Variant in skins:
		var at: int = TypedRead.int_val(surface)
		var skin: Array = skins[surface]
		if at < 0 or at >= surfaces.size():
			return false
		var entry: Dictionary = surfaces[at]
		var binds: PackedInt32Array = skin[0]
		var weights: PackedFloat32Array = skin[1]
		var made: Dictionary = ImportedSource.reskinned(entry, binds, weights)
		if made.is_empty():
			return false
		surfaces[at] = made
	mesh.set(&"_surfaces", surfaces)
	mesh.set_meta(SURFACES, surfaces)
	for surface: Variant in skins:
		var at: int = TypedRead.int_val(surface)
		var entry: Dictionary = surfaces[at]
		var read: Array = ImportedSource.decode(entry)
		if not read.is_empty():
			keep(mesh, at, read)
	return true

## An imported model's mesh's `_surfaces` from its imported file (ImportedSource), as ArrayMesh._get_surfaces() gives
## them from the GPU (its materials and names put in), kept on it (SURFACES) for its later copies; null when not read so.
static func _source_surfaces(mesh: ArrayMesh) -> Variant:
	if OS.get_environment(SOURCE_ENV) == "0":
		return null
	FrameBudget.begin(&"readback.source")
	var raw: Array = ImportedSource.surfaces(mesh)
	FrameBudget.end(&"readback.source")
	if raw.size() != mesh.get_surface_count():
		return null
	for surface: int in range(raw.size()):
		var data: Dictionary = raw[surface]
		data.erase("material")
		data.erase("name")
		if mesh.surface_get_material(surface) != null:
			data["material"] = mesh.surface_get_material(surface)
		if not mesh.surface_get_name(surface).is_empty():
			data["name"] = mesh.surface_get_name(surface)
	_lock.lock()
	_tally[10] += raw.size()
	_lock.unlock()
	if logging():
		print("READBACK source copy %s surfaces=%d frame=%d" % [_named(mesh), raw.size(), Engine.get_process_frames()])
	mesh.set_meta(SURFACES, raw)
	return raw

## Whether every surface of `mesh` was made through add_surface() (its arrays and levels kept, no blend shapes), so that
## copy() makes it again without the GPU.
static func _whole(mesh: ArrayMesh) -> bool:
	if not mesh.has_meta(WHOLE) or not mesh.has_meta(KEPT) or mesh.get_blend_shape_count() > 0:
		return false
	var levels: Array = mesh.get_meta(WHOLE)
	var kept: Array = mesh.get_meta(KEPT)
	if levels.size() != mesh.get_surface_count() or kept.size() < mesh.get_surface_count():
		return false
	for surface: int in range(mesh.get_surface_count()):
		if not levels[surface] is Dictionary or not kept[surface] is Array:
			return false
		var kept_arrays: Array = kept[surface]
		if not _fits(kept_arrays, mesh, surface):
			return false
	return true

## A SurfaceTool's mesh (SurfaceTool.commit() of a new mesh, no custom formats) made through add_surface(), so that its
## copies (copy()) and its arrays (arrays()) need no GPU.
static func commit(tool: SurfaceTool) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	add_surface(mesh, tool.get_primitive_type(), tool.commit_to_arrays())
	return mesh

## The GPU memory the renderer holds in buffers and textures, bytes (0 without a RenderingDevice: headless, GL): what a
## frame made is the difference (an upload of a new mesh, MultiMesh or texture; frees subtract). Main thread.
static func gpu_bytes() -> int:
	var device: RenderingDevice = RenderingServer.get_rendering_device()
	if device == null:
		return 0
	return device.get_memory_usage(RenderingDevice.MEMORY_BUFFERS) + device.get_memory_usage(RenderingDevice.MEMORY_TEXTURES)

## Bytes of GPU memory made under each owner since the start (charge()): the long-frame probe's upload ledger, kept in
## the tally after the read backs (CHARGED: an owner's place), on the main thread.
const CHARGED: Dictionary[StringName, int] = {&"room.dressing": 4, &"kit.mesh": 5, &"kit.load": 6, &"kit.mesh.barrier": 7}
static func charge(owner: StringName, bytes: int) -> void:
	if CHARGED.has(owner):
		_lock.lock()
		_tally[CHARGED[owner]] += bytes
		_lock.unlock()
static func charged() -> Dictionary[StringName, int]:
	var result: Dictionary[StringName, int] = {}
	_lock.lock()
	for owner: StringName in CHARGED:
		result[owner] = _tally[CHARGED[owner]]
	_lock.unlock()
	return result
