extends "res://tools/perf_tour.gd"
@warning_ignore_start("unsafe_cast", "unsafe_call_argument", "unsafe_method_access", "unsafe_property_access")

const SETTLE_FRAMES: int = 30
const MEASURE_FRAMES: int = 150
const WORLD_ROOMS: int = 22838
const MAX_VERTICES: int = 65535
const MB: float = 1048576.0
const CUSTOM_FORMAT_BITS: int = ((1 << (Mesh.ARRAY_FORMAT_CUSTOM_BITS * 4)) - 1) << Mesh.ARRAY_FORMAT_CUSTOM_BASE

class Record:
	extends RefCounted
	var node: GeometryInstance3D
	var storey: int = 0
	var room: String = ""
	var way: WayObject = null

class Builder:
	extends RefCounted
	var chunk: WorldChunk
	var look: WorldChunk.Look
	var material: Material
	var mask: int = 0
	var flags: int = 0
	var parts: Array[Array] = []
	var vertices: int = 0

var leg_label: String = ""
var shots: String = ""
var compress_all: bool = false
var merge_unique: bool = false
var chunks: Dictionary[Vector3i, WorldChunk] = {}
var records: Array[Record] = []
var flattened: Array[GeometryInstance3D] = []
var kept: Dictionary[String, int] = {}
var cells: Dictionary[Vector2i, Array] = {}
var rooms_in: Dictionary[String, bool] = {}
var raw: Dictionary[Vector3i, Array] = {}
var merged_of: Dictionary[String, WorldChunk.Merged] = {}
var builders: Dictionary[String, Builder] = {}
var placed_of: Dictionary[String, WorldChunk.Placed] = {}
var shader_blends: Dictionary[int, bool] = {}
var scenario := RID()
var report: Dictionary = {}
var field_chunks: WorldChunks = null

func run_leg(leg: Dictionary, first: bool) -> void:
	await super.run_leg(leg, first)
	if first:
		return
	leg_label = "%s-%s" % [label, leg["name"]]
	shots = HeadlessWorld.argument("shots", "")
	compress_all = HeadlessWorld.argument("compress", "same") == "all"
	merge_unique = HeadlessWorld.argument("merge", "single") == "unique"
	await _probe()

func _probe() -> void:
	scenario = app.window.get_world_3d().scenario
	report["leg"] = leg_label
	report["merge_unique"] = merge_unique
	report["render_thread"] = OS.get_cmdline_args().has("separate")
	report["window_rooms"] = app.window.drawn_views().size()
	var ids: Array = app.window.drawn_views().keys()
	ids.sort()
	var children: int = 0
	for child: Node in app.window.get_children():
		if child is MapRoomView:
			children += 1
	print("WCWHERE %s body=%s focus=%s camera=%s views=%d view_children=%d ids=%s" % [leg_label, app.body_view.body_room, _focus(),
		app.window.get_viewport().get_camera_3d().global_position, ids.size(), children, ids.slice(0, 40)])
	report["mem_start"] = _memory()
	report["nodes_a"] = await _measure("nodes_a")
	var began: int = Time.get_ticks_usec()
	_flatten()
	report["data_ms"] = (Time.get_ticks_usec() - began) / 1000.0
	report["kept_live"] = kept
	report["mem_data"] = _memory()
	_chunk_census()
	_hide_nodes(true)
	var pipes: int = pipelines()
	report["upload_all"] = _upload_all()
	report["mem_uploaded"] = _memory()
	report["chunks"] = await _measure("chunks")
	report["pipelines_compiled_by_chunks"] = pipelines() - pipes
	for chunk: WorldChunk in chunks.values():
		chunk.release()
	await process_frame
	report["upload_all_warm"] = _upload_all()
	_shown(false)
	_hide_nodes(false)
	report["nodes_b"] = await _measure("nodes_b")
	_hide_nodes(true)
	_shown(true)
	report["chunks_b"] = await _measure("chunks_b")
	_shown(false)
	_hide_nodes(false)
	var sun: DirectionalLight3D = _sun()
	if sun != null and sun.shadow_enabled:
		sun.shadow_enabled = false
		report["nodes_noshadow"] = await _measure("nodes_noshadow")
		_hide_nodes(true)
		_shown(true)
		report["chunks_noshadow"] = await _measure("chunks_noshadow")
		_shown(false)
		_hide_nodes(false)
		sun.shadow_enabled = true
	report["release"] = await _release_test()
	report["two_ways"] = _two_ways()
	report["fills"] = _fill_census()
	report["secret_find"] = await _secret_test()
	_hide_nodes(true)
	report["bytes_cap"] = await _bytes_cap()
	report["field"] = await _field_tests()
	report["cpu_copy"] = await _cpu_copy()
	report["world"] = _world_extrapolation()
	print("WCSUMMARY ", JSON.stringify(report))

func _memory() -> Dictionary:
	return {"rss_mb": snappedf(rss_mb(), 0.1), "static_mb": snappedf(Performance.get_monitor(Performance.MEMORY_STATIC) / MB, 0.1),
		"video_mb": snappedf(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / MB, 0.1),
		"buffer_mb": snappedf(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / MB, 0.1),
		"texture_mb": snappedf(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / MB, 0.1)}

func _video() -> int:
	return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)

func _measure(tag: String) -> Dictionary:
	for frame: int in SETTLE_FRAMES:
		await process_frame
	var viewport: RID = get_root().get_viewport_rid()
	var frames: Array[float] = []
	var gpu: Array[float] = []
	var cpu: Array[float] = []
	var draws: Array[float] = []
	var objects: Array[float] = []
	var prims: Array[float] = []
	var shadow_draws: Array[float] = []
	var shadow_prims: Array[float] = []
	var last: int = Time.get_ticks_usec()
	for frame: int in MEASURE_FRAMES:
		await process_frame
		var now: int = Time.get_ticks_usec()
		frames.append((now - last) / 1000.0)
		last = now
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(viewport))
		cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(viewport))
		draws.append(RenderingServer.viewport_get_render_info(viewport, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME))
		objects.append(RenderingServer.viewport_get_render_info(viewport, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_OBJECTS_IN_FRAME))
		prims.append(RenderingServer.viewport_get_render_info(viewport, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME))
		shadow_draws.append(RenderingServer.viewport_get_render_info(viewport, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME))
		shadow_prims.append(RenderingServer.viewport_get_render_info(viewport, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME))
	if not shots.is_empty():
		var image: Image = get_root().get_texture().get_image()
		image.save_png("%s/%s-%s.png" % [shots, leg_label, tag])
	var row: Dictionary = {"frame_p50": _pick(frames, 0.5), "frame_p90": _pick(frames, 0.9), "frame_worst": _pick(frames, 1.0),
		"gpu_p50": _pick(gpu, 0.5), "cpu_p50": _pick(cpu, 0.5), "draws": _pick(draws, 0.5), "objects": _pick(objects, 0.5),
		"prims": _pick(prims, 0.5), "shadow_draws": _pick(shadow_draws, 0.5), "shadow_prims": _pick(shadow_prims, 0.5), "mem": _memory()}
	print("WCMEASURE %s %s %s" % [leg_label, tag, JSON.stringify(row)])
	return row

static func _pick(values: Array[float], at: float) -> float:
	if values.is_empty():
		return 0.0
	var sorted: Array[float] = values.duplicate()
	sorted.sort()
	return snappedf(sorted[mini(int(at * (sorted.size() - 1) + 0.5), sorted.size() - 1)], 0.01)

func _sun() -> DirectionalLight3D:
	var stack: Array[Node] = [get_root()]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is DirectionalLight3D and (node as DirectionalLight3D).is_visible_in_tree() and (node as DirectionalLight3D).shadow_enabled:
			return node
		stack.append_array(node.get_children())
	return null

func _sources() -> Array[Node]:
	var window: MapWindow = app.window
	var found: Array[Node] = []
	for child: Node in window.get_children():
		if child is MapRoomView or child is MapRoof or child == window.sides or child == window.edges:
			found.append(child)
	return found

func _flatten() -> void:
	for view: MapRoomView in app.window.drawn_views().values():
		var cell := Vector2i(floori(view.global_position.x / Grid.SIZE), floori(view.global_position.z / Grid.SIZE))
		if not cells.has(cell):
			cells[cell] = []
		cells[cell].append(Vector2(view.global_position.y, app.catalogue.coordinate(view.id).z))
	for source: Node in _sources():
		var room: String = (source as MapRoomView).id if source is MapRoomView else ""
		var storey: int = app.catalogue.coordinate(room).z if not room.is_empty() else 0
		_collect(source, room, storey)
	var uses: Dictionary[int, int] = {}
	for record: Record in records:
		if record.node is MeshInstance3D and record.way == null:
			var mesh_id: int = (record.node as MeshInstance3D).mesh.get_instance_id()
			uses[mesh_id] = int(uses.get(mesh_id, 0)) + 1
	for record: Record in records:
		if record.way != null:
			_add_fill(record)
		elif record.node is MultiMeshInstance3D:
			_add_multimesh(record)
		else:
			var instance := record.node as MeshInstance3D
			var single: bool = int(uses[instance.mesh.get_instance_id()]) == 1 and instance.mesh.resource_path.is_empty()
			if (single or not _placeable(instance)) and merge_unique:
				_add_merged(record)
			elif single or not _placeable(instance):
				_add_single(record)
			else:
				_add_placed(record)
		flattened.append(record.node)
	for key: String in builders.keys():
		_finish(builders[key])
	builders.clear()
	for chunk: WorldChunk in chunks.values():
		for part: WorldChunk.Placed in chunk.placed:
			part.count = part.buffer.size() / part.stride()

func _collect(source: Node, room: String, storey: int) -> void:
	var stack: Array[Array] = [[source, null]]
	while not stack.is_empty():
		var top: Array = stack.pop_back()
		var node: Node = top[0]
		var way: WayObject = node as WayObject if node is WayObject else top[1]
		for child: Node in node.get_children():
			stack.append([child, way])
		if not node is GeometryInstance3D:
			continue
		var why: String = _live_reason(node as GeometryInstance3D)
		if not why.is_empty():
			kept[why] = int(kept.get(why, 0)) + 1
			continue
		var record := Record.new()
		record.node = node
		record.way = way
		record.room = room
		record.storey = storey if not room.is_empty() else _storey_at((node as Node3D).global_position)
		records.append(record)
		if not room.is_empty():
			rooms_in[room] = true

func _live_reason(node: GeometryInstance3D) -> String:
	if not node.is_visible_in_tree():
		return "hidden"
	if not (node is MeshInstance3D or node is MultiMeshInstance3D):
		return node.get_class()
	if node is MeshInstance3D and ((node as MeshInstance3D).mesh == null or (node as MeshInstance3D).skin != null):
		return "empty_or_skinned"
	if node is MultiMeshInstance3D:
		var multimesh: MultiMesh = (node as MultiMeshInstance3D).multimesh
		if multimesh == null or multimesh.mesh == null or multimesh.transform_format != MultiMesh.TRANSFORM_3D:
			return "multimesh_other"
	if node.transparency > 0.0:
		return "transparency"
	if node.material_overlay != null:
		return "overlay"
	if _blends(node.material_override):
		return "blended_material"
	var mesh: Mesh = (node as MeshInstance3D).mesh if node is MeshInstance3D else (node as MultiMeshInstance3D).multimesh.mesh
	for surface: int in mesh.get_surface_count():
		if mesh is ArrayMesh and (mesh as ArrayMesh).surface_get_primitive_type(surface) != Mesh.PRIMITIVE_TRIANGLES:
			return "not_triangles"
		if node.material_override == null and _blends(mesh.surface_get_material(surface)):
			return "blended_material"
	return ""

func _blends(material: Material) -> bool:
	if material is BaseMaterial3D:
		return (material as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED
	if material is ShaderMaterial and (material as ShaderMaterial).shader != null:
		var shader: Shader = (material as ShaderMaterial).shader
		var id: int = shader.get_instance_id()
		if not shader_blends.has(id):
			var code: String = shader.code
			var writes_alpha := RegEx.create_from_string("\\bALPHA\\s*=")
			var cut: bool = code.contains("ALPHA_SCISSOR_THRESHOLD") or code.contains("ALPHA_HASH_SCALE")
			shader_blends[id] = (code.contains("blend_add") or code.contains("blend_sub") or code.contains("blend_mul") or code.contains("blend_premul")
				or code.contains("depth_prepass_alpha") or (writes_alpha.search(code) != null and not cut) or shader.resource_path.contains("fade"))
		return shader_blends[id]
	return false

func _storey_at(at: Vector3) -> int:
	var cell := Vector2i(floori(at.x / Grid.SIZE), floori(at.z / Grid.SIZE))
	var best: float = INF
	var storey: int = roundi(at.y / Grid.LEVEL_HEIGHT)
	for dx: int in range(-1, 2):
		for dz: int in range(-1, 2):
			for entry: Vector2 in cells.get(cell + Vector2i(dx, dz), []):
				if absf(entry.x - at.y) < best:
					best = absf(entry.x - at.y)
					storey = int(entry.y)
	return storey

func _chunk(at: Vector3, storey: int) -> WorldChunk:
	var key: Vector3i = WorldChunk.key_of(at, storey)
	if not chunks.has(key):
		chunks[key] = WorldChunk.new(key)
	return chunks[key]

func _look(node: GeometryInstance3D, material: Material) -> WorldChunk.Look:
	var look := WorldChunk.Look.new()
	look.material = material
	look.cast_shadow = node.cast_shadow
	look.range_begin = node.visibility_range_begin
	look.range_end = node.visibility_range_end
	look.range_begin_margin = node.visibility_range_begin_margin
	look.range_end_margin = node.visibility_range_end_margin
	look.range_fade = node.visibility_range_fade_mode
	look.layers = node.layers
	for property: Dictionary in node.get_property_list():
		var name: String = str(property["name"])
		if name.begins_with("instance_shader_parameters/"):
			look.params[StringName(name.trim_prefix("instance_shader_parameters/"))] = node.get(name)
	return look

func _placeable(node: MeshInstance3D) -> bool:
	var overrides: int = 0
	for surface: int in node.get_surface_override_material_count():
		if node.get_surface_override_material(surface) != null:
			overrides += 1
	return overrides == 0 or node.mesh.get_surface_count() == 1

func _single_material(node: MeshInstance3D) -> Material:
	if node.material_override != null:
		return node.material_override
	if node.get_surface_override_material_count() > 0:
		return node.get_surface_override_material(0)
	return null

func _add_placed(record: Record) -> void:
	var node := record.node as MeshInstance3D
	var chunk: WorldChunk = _chunk(node.global_position, record.storey)
	var look: WorldChunk.Look = _look(node, _single_material(node))
	var key: String = "%s|%d|%s|0|0" % [chunk.key, node.mesh.get_instance_id(), look.key()]
	var part: WorldChunk.Placed = _placed(key, chunk, node.mesh, look, false, false)
	_row(part, Transform3D(Basis.IDENTITY, -chunk.origin) * node.global_transform, PackedFloat32Array())

func _add_multimesh(record: Record) -> void:
	var node := record.node as MultiMeshInstance3D
	var multimesh: MultiMesh = node.multimesh
	var count: int = multimesh.visible_instance_count if multimesh.visible_instance_count >= 0 else multimesh.instance_count
	var buffer: PackedFloat32Array = multimesh.buffer
	var stride: int = 12 + (4 if multimesh.use_colors else 0) + (4 if multimesh.use_custom_data else 0)
	var look: WorldChunk.Look = _look(node, node.material_override)
	var look_key: String = look.key()
	var at: Transform3D = node.global_transform
	for index: int in count:
		var o: int = index * stride
		var local := Transform3D(Vector3(buffer[o], buffer[o + 4], buffer[o + 8]), Vector3(buffer[o + 1], buffer[o + 5], buffer[o + 9]),
			Vector3(buffer[o + 2], buffer[o + 6], buffer[o + 10]), Vector3(buffer[o + 3], buffer[o + 7], buffer[o + 11]))
		var world: Transform3D = at * local
		var storey: int = record.storey if not record.room.is_empty() else _storey_at(world.origin)
		var chunk: WorldChunk = _chunk(world.origin, storey)
		var key: String = "%s|%d|%s|%s|%s" % [chunk.key, multimesh.mesh.get_instance_id(), look_key, multimesh.use_colors, multimesh.use_custom_data]
		var part: WorldChunk.Placed = _placed(key, chunk, multimesh.mesh, look, multimesh.use_colors, multimesh.use_custom_data)
		_row(part, Transform3D(Basis.IDENTITY, -chunk.origin) * world, buffer.slice(o + 12, o + stride))

func _placed(key: String, chunk: WorldChunk, mesh: Mesh, look: WorldChunk.Look, colors: bool, custom: bool) -> WorldChunk.Placed:
	if placed_of.has(key):
		return placed_of[key]
	var part := WorldChunk.Placed.new()
	part.look = look
	part.mesh = mesh
	part.colors = colors
	part.custom = custom
	chunk.placed.append(part)
	placed_of[key] = part
	return part

func _row(part: WorldChunk.Placed, at: Transform3D, extra: PackedFloat32Array) -> void:
	var basis: Basis = at.basis
	var row := PackedFloat32Array([basis.x.x, basis.y.x, basis.z.x, at.origin.x, basis.x.y, basis.y.y, basis.z.y, at.origin.y,
		basis.x.z, basis.y.z, basis.z.z, at.origin.z])
	if extra.is_empty():
		if part.colors:
			row.append_array(PackedFloat32Array([1.0, 1.0, 1.0, 1.0]))
		if part.custom:
			row.append_array(PackedFloat32Array([0.0, 0.0, 0.0, 0.0]))
	else:
		row.append_array(extra)
	part.buffer.append_array(row)
	var box: AABB = at * part.mesh.get_aabb()
	part.aabb = box if part.buffer.size() == row.size() else part.aabb.merge(box)

func _add_fill(record: Record) -> void:
	var node := record.node as MeshInstance3D
	if node == null:
		_add_multimesh(record)
		return
	var chunk: WorldChunk = _chunk(node.global_position, record.storey)
	var fill := WorldChunk.Single.new()
	fill.look = _look(node, node.material_override)
	fill.mesh = node.mesh
	fill.at = Transform3D(Basis.IDENTITY, -chunk.origin) * node.global_transform
	fill.way = "%s|%s" % [record.way.room_view().id if record.way.room_view() != null else "", record.way.direction()]
	fill.shown = str(node.get_parent().name) if node.get_parent() != record.way else str(node.name)
	for surface: int in node.get_surface_override_material_count():
		fill.surface_materials.append(node.get_surface_override_material(surface))
	chunk.singles.append(fill)

func _add_single(record: Record) -> void:
	var node := record.node as MeshInstance3D
	var chunk: WorldChunk = _chunk(node.global_position, record.storey)
	var single := WorldChunk.Single.new()
	single.look = _look(node, node.material_override)
	single.mesh = node.mesh
	single.at = Transform3D(Basis.IDENTITY, -chunk.origin) * node.global_transform
	for surface: int in node.get_surface_override_material_count():
		single.surface_materials.append(node.get_surface_override_material(surface))
	chunk.singles.append(single)

func _add_merged(record: Record) -> void:
	var node := record.node as MeshInstance3D
	var mesh: Mesh = node.mesh
	var chunk: WorldChunk = _chunk(node.global_position, record.storey)
	var at: Transform3D = Transform3D(Basis.IDENTITY, -chunk.origin) * node.global_transform
	var look: WorldChunk.Look = _look(node, null)
	var look_key: String = look.key()
	for surface: int in mesh.get_surface_count():
		var arrays: Array = mesh.surface_get_arrays(surface)
		var format: int = (mesh as ArrayMesh).surface_get_format(surface) if mesh is ArrayMesh else 0
		var material: Material = node.material_override
		if material == null and surface < node.get_surface_override_material_count():
			material = node.get_surface_override_material(surface)
		if material == null:
			material = mesh.surface_get_material(surface)
		var mask: int = 0
		for slot: int in Mesh.ARRAY_MAX:
			if arrays[slot] != null and slot != Mesh.ARRAY_INDEX:
				mask |= 1 << slot
		var flags: int = format & CUSTOM_FORMAT_BITS
		if compress_all or format & Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES:
			flags |= Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES
		var key: String = "%s|%s|%d|%d|%d" % [chunk.key, look_key, material.get_instance_id() if material != null else 0, mask, flags]
		var moved: Array = _moved(arrays, at)
		var count: int = (moved[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		var builder: Builder = builders.get(key, null)
		if builder != null and builder.vertices + count > MAX_VERTICES:
			_finish(builder)
			builder = null
		if builder == null:
			builder = Builder.new()
			builder.chunk = chunk
			builder.look = look
			builder.material = material
			builder.mask = mask
			builder.flags = flags
			builders[key] = builder
		var indices: PackedInt32Array = moved[Mesh.ARRAY_INDEX]
		for index: int in indices.size():
			indices[index] += builder.vertices
		moved[Mesh.ARRAY_INDEX] = indices
		builder.parts.append(moved)
		builder.vertices += count

func _moved(arrays: Array, at: Transform3D) -> Array:
	var out: Array = arrays.duplicate()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for index: int in points.size():
		points[index] = at * points[index]
	out[Mesh.ARRAY_VERTEX] = points
	if arrays[Mesh.ARRAY_NORMAL] != null:
		var turn: Basis = at.basis.inverse().transposed()
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		for index: int in normals.size():
			normals[index] = (turn * normals[index]).normalized()
		out[Mesh.ARRAY_NORMAL] = normals
	var mirrored: bool = at.basis.determinant() < 0.0
	if arrays[Mesh.ARRAY_TANGENT] != null:
		var tangents: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT]
		for index: int in tangents.size() / 4:
			var t: Vector3 = (at.basis * Vector3(tangents[index * 4], tangents[index * 4 + 1], tangents[index * 4 + 2])).normalized()
			tangents[index * 4] = t.x
			tangents[index * 4 + 1] = t.y
			tangents[index * 4 + 2] = t.z
			if mirrored:
				tangents[index * 4 + 3] = -tangents[index * 4 + 3]
		out[Mesh.ARRAY_TANGENT] = tangents
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(points.size()))
	if mirrored:
		for index: int in range(0, indices.size() - 2, 3):
			var swap: int = indices[index + 1]
			indices[index + 1] = indices[index + 2]
			indices[index + 2] = swap
	out[Mesh.ARRAY_INDEX] = indices
	return out

func _finish(builder: Builder) -> void:
	if builder.parts.is_empty():
		return
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	for slot: int in Mesh.ARRAY_MAX:
		if slot == Mesh.ARRAY_INDEX or builder.mask & (1 << slot):
			arrays[slot] = _join(builder.parts.map(func(part: Array) -> Variant: return part[slot]))
	var scratch: RID = RenderingServer.mesh_create()
	RenderingServer.mesh_add_surface_from_arrays(scratch, RenderingServer.PRIMITIVE_TRIANGLES, arrays, [], {}, builder.flags)
	var surface: Dictionary = RenderingServer.mesh_get_surface(scratch, 0) if RenderingServer.mesh_get_surface_count(scratch) == 1 else {}
	RenderingServer.free_rid(scratch)
	surface.erase("material")
	if surface.is_empty():
		kept["merge_refused"] = int(kept.get("merge_refused", 0)) + builder.parts.size()
		builder.parts.clear()
		return
	var key: String = "%s|%s" % [builder.chunk.key, builder.look.key()]
	if not merged_of.has(key):
		var part := WorldChunk.Merged.new()
		part.look = builder.look
		builder.chunk.merged.append(part)
		merged_of[key] = part
	var merged: WorldChunk.Merged = merged_of[key]
	merged.surfaces.append(surface)
	merged.materials.append(builder.material)
	if not raw.has(builder.chunk.key):
		raw[builder.chunk.key] = []
	raw[builder.chunk.key].append([arrays, builder.flags])
	builder.parts.clear()
	builder.vertices = 0

static func _join(parts: Array) -> Variant:
	match typeof(parts[0]):
		TYPE_PACKED_VECTOR3_ARRAY:
			var v3 := PackedVector3Array()
			for part: PackedVector3Array in parts:
				v3.append_array(part)
			return v3
		TYPE_PACKED_VECTOR2_ARRAY:
			var v2 := PackedVector2Array()
			for part: PackedVector2Array in parts:
				v2.append_array(part)
			return v2
		TYPE_PACKED_COLOR_ARRAY:
			var colors := PackedColorArray()
			for part: PackedColorArray in parts:
				colors.append_array(part)
			return colors
		TYPE_PACKED_FLOAT32_ARRAY:
			var floats := PackedFloat32Array()
			for part: PackedFloat32Array in parts:
				floats.append_array(part)
			return floats
		TYPE_PACKED_INT32_ARRAY:
			var ints := PackedInt32Array()
			for part: PackedInt32Array in parts:
				ints.append_array(part)
			return ints
		TYPE_PACKED_BYTE_ARRAY:
			var bytes := PackedByteArray()
			for part: PackedByteArray in parts:
				bytes.append_array(part)
			return bytes
	return parts[0]

func _hide_nodes(hide: bool) -> void:
	for node: GeometryInstance3D in flattened:
		if is_instance_valid(node):
			RenderingServer.instance_set_visible(node.get_instance(), not hide)

func _shown(shown: bool) -> void:
	for chunk: WorldChunk in chunks.values():
		chunk.set_shown(shown)

func _ordered(focus: Vector3, from: Array[WorldChunk]) -> Array[WorldChunk]:
	var order: Array[WorldChunk] = from.duplicate()
	order.sort_custom(func(a: WorldChunk, b: WorldChunk) -> bool:
		return Vector2(a.centre().x - focus.x, a.centre().z - focus.z).length() < Vector2(b.centre().x - focus.x, b.centre().z - focus.z).length())
	return order

func _focus() -> Vector3:
	var views: Dictionary[String, MapRoomView] = app.window.drawn_views()
	var body: String = app.body_view.body_room
	return views[body].global_position if views.has(body) else app.window.get_viewport().get_camera_3d().global_position

func _chunk_census() -> void:
	var rams: Array[float] = []
	var items: Array[float] = []
	var storeys: Dictionary[int, int] = {}
	var merged: int = 0
	var placed: int = 0
	var instances: int = 0
	var fills: int = 0
	var ranged_groups: int = 0
	var ranged_instances: int = 0
	for chunk: WorldChunk in chunks.values():
		for part: WorldChunk.Placed in chunk.placed:
			if part.look.range_begin > 0.0 or part.look.range_end > 0.0:
				ranged_groups += 1
				ranged_instances += part.buffer.size() / part.stride()
		for part: WorldChunk.Merged in chunk.merged:
			if part.look.range_begin > 0.0 or part.look.range_end > 0.0:
				ranged_groups += 1
		rams.append(chunk.ram_bytes() / 1024.0)
		items.append(chunk.draw_items())
		storeys[chunk.key.z] = int(storeys.get(chunk.key.z, 0)) + 1
		merged += chunk.merged.size()
		placed += chunk.placed.size()
		instances += chunk.instances()
		fills += chunk.singles.size()
	var total: float = 0.0
	for value: float in rams:
		total += value
	report["census"] = {"chunks": chunks.size(), "rooms": rooms_in.size(), "nodes_flattened": flattened.size(), "storeys": storeys,
		"ram_kb_total": snappedf(total, 1.0), "ram_kb_mean": snappedf(total / maxf(1.0, chunks.size()), 0.1),
		"ram_kb_p50": _pick(rams, 0.5), "ram_kb_worst": _pick(rams, 1.0), "draw_items_mean": snappedf(_sum(items) / maxf(1.0, chunks.size()), 0.1),
		"draw_items_worst": _pick(items, 1.0), "merged_looks": merged, "placed_groups": placed, "instances": instances, "singles": fills,
		"ranged_groups": ranged_groups, "ranged_instances": ranged_instances}
	print("WCCENSUS %s %s" % [leg_label, JSON.stringify(report["census"])])

static func _sum(values: Array[float]) -> float:
	var total: float = 0.0
	for value: float in values:
		total += value
	return total

func _upload_all() -> Dictionary:
	var times: Array[float] = []
	var videos: Array[float] = []
	var kb: Array[float] = []
	var began: int = Time.get_ticks_usec()
	for chunk: WorldChunk in _ordered(_focus(), chunks.values()):
		var video: int = _video()
		var at: int = Time.get_ticks_usec()
		chunk.upload(scenario)
		times.append((Time.get_ticks_usec() - at) / 1000.0)
		videos.append((_video() - video) / 1024.0)
		kb.append(chunk.ram_bytes() / 1024.0)
	var row: Dictionary = {"chunks": times.size(), "total_ms": (Time.get_ticks_usec() - began) / 1000.0, "ms_p50": _pick(times, 0.5),
		"ms_p90": _pick(times, 0.9), "ms_worst": _pick(times, 1.0), "video_kb_mean": snappedf(_sum(videos) / maxf(1.0, videos.size()), 0.1),
		"video_kb_worst": _pick(videos, 1.0), "ms_per_mb": snappedf(_sum(times) / maxf(0.001, _sum(kb) / 1024.0), 0.01)}
	print("WCUPLOAD %s %s" % [leg_label, JSON.stringify(row)])
	return row

func _release_test() -> Dictionary:
	_shown(true)
	_hide_nodes(true)
	for frame: int in 5:
		await process_frame
	var before: int = _video()
	var times: Array[float] = []
	for chunk: WorldChunk in chunks.values():
		var at: int = Time.get_ticks_usec()
		chunk.release()
		times.append((Time.get_ticks_usec() - at) / 1000.0)
	var by_frame: Array[float] = [snappedf((before - _video()) / MB, 0.1)]
	for frame: int in 8:
		await process_frame
		by_frame.append(snappedf((before - _video()) / MB, 0.1))
	_hide_nodes(false)
	var row: Dictionary = {"ms_p50": _pick(times, 0.5), "ms_worst": _pick(times, 1.0), "total_ms": snappedf(_sum(times), 0.01),
		"video_mb_returned_by_frame": by_frame}
	print("WCRELEASE %s %s" % [leg_label, JSON.stringify(row)])
	return row

func _two_ways() -> Dictionary:
	var ready: Array[float] = []
	var from_arrays: Array[float] = []
	for key: Vector3i in raw:
		var chunk: WorldChunk = chunks[key]
		var at: int = Time.get_ticks_usec()
		var mesh: RID = RenderingServer.mesh_create()
		for part: WorldChunk.Merged in chunk.merged:
			for surface: Dictionary in part.surfaces:
				RenderingServer.mesh_add_surface(mesh, surface)
		ready.append((Time.get_ticks_usec() - at) / 1000.0)
		RenderingServer.free_rid(mesh)
		at = Time.get_ticks_usec()
		mesh = RenderingServer.mesh_create()
		for entry: Array in raw[key]:
			RenderingServer.mesh_add_surface_from_arrays(mesh, RenderingServer.PRIMITIVE_TRIANGLES, entry[0], [], {}, int(entry[1]))
		from_arrays.append((Time.get_ticks_usec() - at) / 1000.0)
		RenderingServer.free_rid(mesh)
	var row: Dictionary = {"chunks": ready.size(), "ready_ms_p50": _pick(ready, 0.5), "ready_ms_worst": _pick(ready, 1.0), "ready_total": snappedf(_sum(ready), 0.01),
		"arrays_ms_p50": _pick(from_arrays, 0.5), "arrays_ms_worst": _pick(from_arrays, 1.0), "arrays_total": snappedf(_sum(from_arrays), 0.01)}
	print("WCTWOWAYS %s %s" % [leg_label, JSON.stringify(row)])
	raw.clear()
	return row

func _fill_census() -> Dictionary:
	var ways: Dictionary[String, Dictionary] = {}
	var meshes: Dictionary[int, int] = {}
	var bytes: int = 0
	var shown: Dictionary[String, int] = {}
	var secret_ways: int = 0
	var secret_frames: int = 0
	var secret_found: int = 0
	for view: MapRoomView in app.window.drawn_views().values():
		for way: WayObject in WayObject.of_view(view):
			var key: String = "%s|%s" % [view.id, way.direction()]
			ways[key] = way.row
			if bool(way.row.get("secret", false)):
				secret_ways += 1
				if way.has_node(WayObject.FRAME_NODE):
					secret_frames += 1
				if way.is_found():
					secret_found += 1
	for chunk: WorldChunk in chunks.values():
		for fill: WorldChunk.Single in chunk.singles:
			if fill.way.is_empty():
				continue
			shown[fill.shown] = int(shown.get(fill.shown, 0)) + 1
			var id: int = fill.mesh.get_instance_id()
			if not meshes.has(id):
				meshes[id] = _mesh_bytes(fill.mesh)
				bytes += meshes[id]
	var row: Dictionary = {"way_objects": ways.size(), "fill_instances": _sum_fills(), "distinct_meshes": meshes.size(),
		"distinct_kb": snappedf(bytes / 1024.0, 0.1), "by_part": shown, "secret_ways": secret_ways, "secret_with_way_frame": secret_frames,
		"secret_found": secret_found}
	print("WCFILLS %s %s" % [leg_label, JSON.stringify(row)])
	return row

func _sum_fills() -> int:
	var total: int = 0
	for chunk: WorldChunk in chunks.values():
		for fill: WorldChunk.Single in chunk.singles:
			if not fill.way.is_empty():
				total += 1
	return total

static func _mesh_bytes(mesh: Mesh) -> int:
	var total: int = 0
	for surface: int in mesh.get_surface_count():
		var arrays: Array = mesh.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices: int = (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() if arrays[Mesh.ARRAY_INDEX] != null else 0
		total += points.size() * 32 + indices * (2 if points.size() < 65536 else 4)
	return total

func _sides_content() -> Dictionary:
	var ids: Dictionary[int, bool] = {}
	var rows: PackedStringArray = []
	var stack: Array[Node] = [app.window.sides]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		stack.append_array(node.get_children())
		if node is MultiMeshInstance3D and (node as MultiMeshInstance3D).multimesh != null:
			var multimesh: MultiMesh = (node as MultiMeshInstance3D).multimesh
			ids[node.get_instance_id()] = true
			var count: int = multimesh.visible_instance_count if multimesh.visible_instance_count >= 0 else multimesh.instance_count
			var buffer: PackedFloat32Array = multimesh.buffer
			var stride: int = 12 + (4 if multimesh.use_colors else 0) + (4 if multimesh.use_custom_data else 0)
			var mesh_name: String = multimesh.mesh.resource_path if multimesh.mesh != null else ""
			rows.append("%s|%d|%s" % [mesh_name, count, buffer.slice(0, count * stride).to_byte_array().hex_encode().sha256_text()])
		elif node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
			ids[node.get_instance_id()] = true
			rows.append("m|%s|%s" % [(node as MeshInstance3D).mesh.get_aabb(), (node as Node3D).global_transform])
	rows.sort()
	return {"ids": ids, "digest": "\n".join(rows).sha256_text(), "count": rows.size()}

func _secret_test() -> Dictionary:
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(app.catalogue)
	var row: Dictionary = {"policy": policy != null, "enabled": policy != null and policy.enabled}
	if policy == null:
		return row
	var unknown: Array[Array] = []
	for view: MapRoomView in app.window.drawn_views().values():
		for way: WayObject in WayObject.of_view(view):
			if bool(way.row.get("secret", false)) and not way.is_found():
				unknown.append([view.id, way.direction()])
	row["unknown_secrets"] = unknown.size()
	if unknown.is_empty():
		return row
	var before: Dictionary = _sides_content()
	var learnt: int = 0
	for pair: Array in unknown.slice(0, 3):
		if policy.learn(str(pair[0]), str(pair[1])):
			learnt += 1
	for frame: int in 90:
		await process_frame
	var after: Dictionary = _sides_content()
	var replaced: int = 0
	for id: int in (before["ids"] as Dictionary):
		if not (after["ids"] as Dictionary).has(id):
			replaced += 1
	row.merge({"learnt": learnt, "content_equal": before["digest"] == after["digest"], "pieces_before": before["count"],
		"pieces_after": after["count"], "side_nodes_replaced": replaced})
	print("WCSECRET %s %s" % [leg_label, JSON.stringify(row)])
	return row

func _bytes_cap() -> Dictionary:
	var result: Dictionary = {}
	var focus: Vector3 = _focus()
	for cap_mb: float in [0.5, 2.0, 8.0, 32.0, 1024.0]:
		for chunk: WorldChunk in chunks.values():
			chunk.release()
		for frame: int in 5:
			await process_frame
		var order: Array[WorldChunk] = _ordered(focus, chunks.values())
		var frames: Array[float] = []
		var mbs: Array[float] = []
		var uploads: Array[float] = []
		var next: int = 0
		var last: int = Time.get_ticks_usec()
		while next < order.size():
			var mb: float = 0.0
			var at: int = Time.get_ticks_usec()
			while next < order.size() and (mb == 0.0 or mb + order[next].ram_bytes() / MB <= cap_mb):
				order[next].upload(scenario)
				mb += order[next].ram_bytes() / MB
				next += 1
			uploads.append((Time.get_ticks_usec() - at) / 1000.0)
			mbs.append(mb)
			await process_frame
			var now: int = Time.get_ticks_usec()
			frames.append((now - last) / 1000.0)
			last = now
		for frame: int in 3:
			await process_frame
			var now2: int = Time.get_ticks_usec()
			frames.append((now2 - last) / 1000.0)
			last = now2
		var row: Dictionary = {"frames": mbs.size(), "mb_mean": snappedf(_sum(mbs) / maxf(1.0, mbs.size()), 0.01), "mb_worst": _pick(mbs, 1.0),
			"upload_ms_worst": _pick(uploads, 1.0), "frame_p50": _pick(frames, 0.5), "frame_worst": _pick(frames, 1.0)}
		result["%.1f" % cap_mb] = row
		print("WCCAP %s cap_mb=%.1f %s" % [leg_label, cap_mb, JSON.stringify(row)])
	return result

func _field_tests() -> Dictionary:
	for chunk: WorldChunk in chunks.values():
		chunk.release()
	var low := Vector2i(1 << 20, 1 << 20)
	var high := Vector2i(-(1 << 20), -(1 << 20))
	for key: Vector3i in chunks:
		low = Vector2i(mini(low.x, key.x), mini(low.y, key.y))
		high = Vector2i(maxi(high.x, key.x), maxi(high.y, key.y))
	var span := Vector2i(high.x - low.x + 1, high.y - low.y + 1)
	var copies: int = int(HeadlessWorld.argument("field", "7"))
	var field := WorldChunks.new(scenario)
	for cx: int in range(-(copies / 2), copies / 2 + 1):
		for cz: int in range(-(copies / 2), copies / 2 + 1):
			for chunk: WorldChunk in chunks.values():
				field.add(_copy(chunk, chunk.key + Vector3i(cx * span.x, cz * span.y, 0)))
	var reach_chunks: float = float(HeadlessWorld.argument("ring", "3"))
	var ahead_chunks: float = float(HeadlessWorld.argument("ahead", "2"))
	field.reach = reach_chunks * WorldChunk.SIZE
	field.ahead = ahead_chunks * WorldChunk.SIZE
	field.budget_usec = int(HeadlessWorld.argument("budget_usec", "3000"))
	var focus: Vector3 = _focus()
	var result: Dictionary = {"field_chunks": field.chunks.size(), "span_chunks": [span.x, span.y], "ring": reach_chunks, "ahead": ahead_chunks,
		"budget_usec": field.budget_usec, "ram_mb_field": snappedf(field.ram_bytes() / MB, 0.1)}
	var video0: int = _video()
	var at: int = Time.get_ticks_usec()
	var ring: Array[WorldChunk] = field.wanted(focus, Vector3.ZERO)
	for chunk: WorldChunk in ring:
		field.upload(chunk)
	result["relocation"] = {"chunks": ring.size(), "ms": (Time.get_ticks_usec() - at) / 1000.0,
		"mb": snappedf(field.shown_bytes() / MB, 0.1), "video_mb": snappedf((_video() - video0) / MB, 0.1)}
	await process_frame
	var first: int = Time.get_ticks_usec()
	await process_frame
	result["relocation"]["next_frame_ms"] = (Time.get_ticks_usec() - first) / 1000.0
	print("WCRELOC %s %s" % [leg_label, JSON.stringify(result["relocation"])])
	var speed: float = 4.0 * Grid.SIZE
	var heading := Vector3(1.0, 0.0, 0.3).normalized()
	var start: Vector3 = focus - heading * speed * 10.0
	var frames: Array[float] = []
	var steps: Array[float] = []
	var late_frames: int = 0
	var late_worst: int = 0
	var uploads: int = 0
	var releases: int = 0
	var shown_worst: int = 0
	field.release_all()
	for chunk: WorldChunk in field.wanted(start, heading):
		field.upload(chunk)
	field.upload_usec.clear()
	var began: int = Time.get_ticks_usec()
	var last: int = began
	while Time.get_ticks_usec() - began < 10000000:
		var walked: Vector3 = start + heading * speed * ((Time.get_ticks_usec() - began) / 1000000.0)
		var step: Dictionary = field.step(walked, heading)
		steps.append(int(step["usec"]) / 1000.0)
		uploads += int(step["uploaded"])
		releases += int(step["released"])
		var late: int = 0
		var middle := Vector2i(floori(walked.x / WorldChunk.SIZE), floori(walked.z / WorldChunk.SIZE))
		for dx: int in range(-2, 3):
			for dz: int in range(-2, 3):
				for chunk: WorldChunk in field.columns.get(middle + Vector2i(dx, dz), []):
					if not chunk.uploaded() and Vector2(chunk.centre().x - walked.x, chunk.centre().z - walked.z).length() <= WorldChunk.SIZE * 1.5:
						late += 1
		if late > 0:
			late_frames += 1
			late_worst = maxi(late_worst, late)
		shown_worst = maxi(shown_worst, field.shown())
		await process_frame
		var now: int = Time.get_ticks_usec()
		frames.append((now - last) / 1000.0)
		last = now
	result["walk"] = {"rooms_per_s": 4, "seconds": 10, "frames": frames.size(), "frame_p50": _pick(frames, 0.5), "frame_p99": _pick(frames, 0.99),
		"frame_worst": _pick(frames, 1.0), "step_ms_p50": _pick(steps, 0.5), "step_ms_worst": _pick(steps, 1.0), "uploads": uploads,
		"releases": releases, "frames_with_near_chunk_missing": late_frames, "near_missing_worst": late_worst, "shown_worst": shown_worst,
		"shown_mb_worst_est": snappedf(shown_worst * field.ram_bytes() / maxf(1.0, field.chunks.size()) / MB, 0.1),
		"upload_ms_p50": _pick(_floats(field.upload_usec, 0.001), 0.5), "upload_ms_worst": _pick(_floats(field.upload_usec, 0.001), 1.0),
		"release_ms_p50": _pick(_floats(field.release_usec, 0.001), 0.5), "release_ms_worst": _pick(_floats(field.release_usec, 0.001), 1.0)}
	print("WCWALK %s %s" % [leg_label, JSON.stringify(result["walk"])])
	field.release_all()
	field_chunks = field
	return result

static func _floats(values: Array[int], scale: float) -> Array[float]:
	var out: Array[float] = []
	for value: int in values:
		out.append(value * scale)
	return out

static func _copy(chunk: WorldChunk, key: Vector3i) -> WorldChunk:
	var copy := WorldChunk.new(key)
	for part: WorldChunk.Merged in chunk.merged:
		var merged := WorldChunk.Merged.new()
		merged.look = part.look
		merged.surfaces = part.surfaces
		merged.materials = part.materials
		copy.merged.append(merged)
	for part: WorldChunk.Placed in chunk.placed:
		var placed := WorldChunk.Placed.new()
		placed.look = part.look
		placed.mesh = part.mesh
		placed.count = part.count
		placed.colors = part.colors
		placed.custom = part.custom
		placed.buffer = part.buffer
		placed.aabb = part.aabb
		copy.placed.append(placed)
	for fill: WorldChunk.Single in chunk.singles:
		var copied := WorldChunk.Single.new()
		copied.look = fill.look
		copied.mesh = fill.mesh
		copied.at = fill.at
		copied.surface_materials = fill.surface_materials
		copy.singles.append(copied)
	return copy

func _cpu_copy() -> Dictionary:
	for chunk: WorldChunk in chunks.values():
		chunk.release()
	var freed: int = 0
	for node: GeometryInstance3D in flattened:
		if is_instance_valid(node) and node.get_parent() != null:
			node.get_parent().remove_child(node)
			node.queue_free()
			freed += 1
	flattened.clear()
	records.clear()
	for frame: int in 10:
		await process_frame
	var base: Dictionary = _memory()
	for chunk: WorldChunk in chunks.values():
		chunk.upload(scenario)
	for frame: int in 10:
		await process_frame
	var uploaded: Dictionary = _memory()
	for chunk: WorldChunk in chunks.values():
		chunk.release()
	for frame: int in 10:
		await process_frame
	var released: Dictionary = _memory()
	var phases: Dictionary = await _cpu_phases()
	var row: Dictionary = {"nodes_freed": freed, "base_no_chunks_no_nodes": base, "uploaded": uploaded, "released": released, "field": phases}
	print("WCCPU %s %s" % [leg_label, JSON.stringify(row)])
	return row

func _cpu_phases() -> Dictionary:
	var row: Dictionary = {}
	if field_chunks == null:
		return row
	var meshes: Array[RID] = []
	var multimeshes: Array[RID] = []
	var instances: Array[RID] = []
	var mesh_bytes: int = 0
	var buffer_bytes: int = 0
	row["0_base"] = await _settled_memory()
	for chunk: WorldChunk in field_chunks.chunks.values():
		for part: WorldChunk.Merged in chunk.merged:
			var mesh: RID = RenderingServer.mesh_create()
			for surface: Dictionary in part.surfaces:
				RenderingServer.mesh_add_surface(mesh, surface)
				for field: String in ["vertex_data", "attribute_data", "index_data"]:
					if surface.get(field) is PackedByteArray:
						mesh_bytes += (surface[field] as PackedByteArray).size()
			meshes.append(mesh)
	row["1_meshes"] = await _settled_memory()
	row["1_mesh_mb"] = snappedf(mesh_bytes / MB, 0.1)
	for chunk: WorldChunk in field_chunks.chunks.values():
		for part: WorldChunk.Placed in chunk.placed:
			var multimesh: RID = RenderingServer.multimesh_create()
			RenderingServer.multimesh_allocate_data(multimesh, part.count, RenderingServer.MULTIMESH_TRANSFORM_3D, part.colors, part.custom)
			RenderingServer.multimesh_set_mesh(multimesh, part.mesh.get_rid())
			RenderingServer.multimesh_set_custom_aabb(multimesh, part.aabb)
			RenderingServer.multimesh_set_buffer(multimesh, part.buffer)
			buffer_bytes += part.buffer.size() * 4
			multimeshes.append(multimesh)
	row["2_multimeshes"] = await _settled_memory()
	row["2_buffer_mb"] = snappedf(buffer_bytes / MB, 0.1)
	for base: RID in meshes + multimeshes:
		var instance: RID = RenderingServer.instance_create2(base, scenario)
		RenderingServer.instance_set_visible(instance, false)
		instances.append(instance)
	row["3_instances"] = await _settled_memory()
	row["3_instance_count"] = instances.size()
	for rid: RID in instances + multimeshes + meshes:
		RenderingServer.free_rid(rid)
	row["4_freed"] = await _settled_memory()
	print("WCPHASES %s %s" % [leg_label, JSON.stringify(row)])
	return row

func _settled_memory() -> Dictionary:
	for frame: int in 10:
		await process_frame
	return _memory()

func _world_extrapolation() -> Dictionary:
	var world: Dictionary[Vector3i, bool] = {}
	for id: String in app.catalogue.rooms:
		var at: Vector3i = app.catalogue.coordinate(id)
		world[Vector3i(floori(at.x / 4.0), floori(at.y / 4.0), at.z)] = true
	var census: Dictionary = report["census"]
	var ram_kb: float = float(census["ram_kb_total"])
	var rooms: int = maxi(1, int(census["rooms"]))
	var row: Dictionary = {"catalogue_rooms": app.catalogue.rooms.size(), "world_chunks_by_grid": world.size(),
		"ram_gb_by_rooms": snappedf(ram_kb / rooms * WORLD_ROOMS / 1048576.0, 0.01),
		"ram_gb_by_chunks": snappedf(float(census["ram_kb_mean"]) * world.size() / 1048576.0, 0.01),
		"kb_per_room": snappedf(ram_kb / rooms, 0.1)}
	print("WCWORLD %s %s" % [leg_label, JSON.stringify(row)])
	return row
