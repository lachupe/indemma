extends ResourceFormatLoader

const DETAIL: StringName = &"indemma_texture_detail"
const LIMITS: Dictionary[String, int] = {"minimum": 128, "low": 256, "medium": 512, "high": 0}
const BASES: Dictionary[String, int] = {"minimum": 32, "low": 64, "medium": 128, "high": 256}
const FOLDERS: PackedStringArray = ["creatures", "texture_variants", "props", "house_parts", "wallkits", "weapons", "town", "murals"]
const TARGET: int = 2944 << 20
const RESERVE: int = 64 << 20
const HOLD_MS: int = 4000

class Detail:
	var small: Image
	var near: Image
	var character: bool
	var seen: int = 0
	var promoted: bool = false

var main_view: Viewport
var viewpoint: Vector3
var quality: String = "low"
var watching: Array[int] = []
var cursor: int = 0
var figures: Array[int] = []
var figure_cursor: int = 0
var actors: Dictionary[int, Detail] = {}
var rotation: Array[int] = []
var expiry: int = 0
var upload_usec: int = 200
var worst_usec: int = 0
var tracked: Dictionary[int, bool] = {}
var wanted: Dictionary[int, Detail] = {}
var resident: Dictionary[int, Detail] = {}
var attached: bool = false
var upgrades: int = 0
var downgrades: int = 0

func start(tree: SceneTree) -> void:
	if attached or GraphicsSettings.live_full_textures() or RenderPath.method() == "gl_compatibility" or RenderingServer.get_rendering_device() == null:
		return
	quality = GraphicsSettings.live_model_textures()
	ResourceLoader.add_resource_format_loader(self, true)
	tree.node_added.connect(observe)
	attached = true

func stop(tree: SceneTree) -> void:
	if attached:
		tree.node_added.disconnect(observe)
		ResourceLoader.remove_resource_format_loader(self)
		attached = false
	watching.clear()
	figures.clear()
	actors.clear()
	rotation.clear()
	expiry = 0
	figure_cursor = 0
	tracked.clear()
	wanted.clear()
	resident.clear()
	cursor = 0

func _get_recognized_extensions() -> PackedStringArray:
	return PackedStringArray(["ctex"])

func _handles_type(type: StringName) -> bool:
	return type == &"Texture2D" or type == &"CompressedTexture2D"

func _get_resource_type(path: String) -> String:
	return "CompressedTexture2D" if path.get_extension() == "ctex" else ""

func _recognize_path(path: String, type: StringName) -> bool:
	return path.get_extension() == "ctex" and (type == &"" or _handles_type(type))

func _exists(_path: String) -> bool:
	return false

func _load(path: String, original_path: String, _use_sub_threads: bool, _cache_mode: int) -> Variant:
	if not original_path.begins_with("res://assets/") or original_path.get_slice("/", 3) not in FOLDERS:
		return ERR_FILE_NOT_FOUND
	var image: Image = ImportedSource.image_file(path)
	if image == null or not image.has_mipmaps():
		return ERR_FILE_NOT_FOUND
	var character: bool = original_path.contains("/creatures/")
	return create_picture(image, character)

static func limited(image: Image, limit: int) -> Image:
	var width: int = image.get_width()
	var height: int = image.get_height()
	if limit <= 0 or maxi(width, height) <= limit or not image.has_mipmaps():
		return image
	var level: int = 0
	while maxi(width, height) > limit:
		width = maxi(1, width >> 1)
		height = maxi(1, height >> 1)
		level += 1
	return Image.create_from_data(width, height, level < image.get_mipmap_count(), image.get_format(), image.get_data().slice(image.get_mipmap_offset(level)))

func create_picture(image: Image, character: bool) -> ImageTexture:
	var detail := Detail.new()
	detail.character = character
	detail.near = image if character else limited(image, LIMITS[quality])
	detail.small = limited(detail.near, BASES[quality])
	var picture: ImageTexture = ImageTexture.create_from_image(detail.small)
	picture.set_size_override(image.get_size())
	picture.set_meta(GpuReadback.HELD_IMAGE, detail.near)
	if detail.small != detail.near:
		picture.set_meta(DETAIL, detail)
	return picture

func observe(node: Node) -> void:
	if not (node is MeshInstance3D or node is MultiMeshInstance3D):
		return
	var id: int = node.get_instance_id()
	if tracked.has(id):
		return
	tracked[id] = true
	if node is MeshInstance3D and (node as MeshInstance3D).skin != null:
		figures.append(id)
	else:
		watching.append(id)

func request(texture: Texture2D, now: int) -> void:
	if texture == null or not texture.has_meta(DETAIL):
		return
	var detail: Detail = texture.get_meta(DETAIL)
	detail.seen = now
	if not detail.promoted:
		if detail.character:
			actors[texture.get_instance_id()] = detail
		else:
			wanted[texture.get_instance_id()] = detail

func inspect_material(material: Material, now: int) -> void:
	if material is BaseMaterial3D:
		var standard := material as BaseMaterial3D
		request(standard.albedo_texture, now)
		request(standard.normal_texture, now)
		request(standard.roughness_texture, now)
		request(standard.metallic_texture, now)
		request(standard.emission_texture, now)
	elif material is ShaderMaterial:
		request((material as ShaderMaterial).get_shader_parameter("source_texture") as Texture2D, now)

func inspect_node(node: GeometryInstance3D, planes: Array[Plane], now: int) -> void:
	if not node.is_visible_in_tree():
		return
	var origin: Vector3 = viewpoint
	if node.get_viewport() != main_view:
		var camera: Camera3D = node.get_viewport().get_camera_3d()
		if camera == null:
			return
		origin = camera.global_position
		planes = camera.get_frustum()
	var box: AABB = node.global_transform * node.get_aabb()
	var middle: Vector3 = box.get_center()
	var distance: float = origin.distance_to(middle)
	if node.visibility_range_end > 0.0 and distance > node.visibility_range_end + node.visibility_range_end_margin:
		return
	if distance < node.visibility_range_begin - node.visibility_range_begin_margin:
		return
	var extent: Vector3 = box.size * 0.5
	for plane: Plane in planes:
		if plane.distance_to(middle) > plane.normal.abs().dot(extent):
			return
	if node.material_override != null:
		inspect_material(node.material_override, now)
	elif node is MeshInstance3D:
		var single := node as MeshInstance3D
		if single.mesh != null:
			for surface: int in single.mesh.get_surface_count():
				inspect_material(single.get_active_material(surface), now)
	elif node is MultiMeshInstance3D:
		var batch: MultiMesh = (node as MultiMeshInstance3D).multimesh
		if batch != null and batch.mesh != null:
			for surface: int in batch.mesh.get_surface_count():
				inspect_material(batch.mesh.surface_get_material(surface), now)

func scan(ids: Array[int], at: int, planes: Array[Plane], now: int, until: int) -> int:
	for index: int in mini(ids.size(), 128):
		if Time.get_ticks_usec() >= until:
			break
		if at >= ids.size():
			at = 0
		var node := instance_from_id(ids[at]) as GeometryInstance3D
		if node == null or not node.is_inside_tree():
			tracked.erase(ids[at])
			ids[at] = ids.back()
			ids.pop_back()
			continue
		at += 1
		inspect_node(node, planes, now)
	return at

func tick(eye: Camera3D) -> void:
	if not attached or eye == null:
		return
	var budget: FrameBudget = FrameBudget.shared()
	var priority: int = 1 if not actors.is_empty() else 4
	var allowance: int = budget.take(&"textures", priority) if budget != null else FrameBudget.SLICE_CAP_USEC
	if allowance <= 0:
		return
	var started: int = Time.get_ticks_usec()
	var now: int = Time.get_ticks_msec()
	main_view = eye.get_viewport()
	viewpoint = eye.global_position
	var planes: Array[Plane] = eye.get_frustum()
	figure_cursor = scan(figures, figure_cursor, planes, now, started + mini(allowance, 120))
	if Time.get_ticks_usec() - started + upload_usec < allowance and (not actors.is_empty() or not wanted.is_empty() or not resident.is_empty()):
		advance(now, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED))
	cursor = scan(watching, cursor, planes, now, started + mini(allowance, 350))
	FrameBudget.charge(&"textures", Time.get_ticks_usec() - started)

func advance(now: int, used: int) -> void:
	var queue: Dictionary[int, Detail] = actors if not actors.is_empty() else wanted
	var promote: int = 0
	for id: int in queue:
		promote = id
		break
	if promote != 0:
		var next: Detail = queue[promote]
		if now - next.seen > HOLD_MS or not is_instance_id_valid(promote):
			queue.erase(promote)
			return
		var reserve: int = 0 if next.character else RESERVE
		if used + next.near.get_data_size() + reserve < TARGET:
			replace(instance_from_id(promote) as ImageTexture, next, true)
			resident[promote] = next
			rotation.append(promote)
			queue.erase(promote)
			upgrades += 1
			return
	for index: int in mini(16, rotation.size()):
		if expiry >= rotation.size():
			expiry = 0
		var id: int = rotation[expiry]
		var current: Detail = resident[id]
		var valid: bool = is_instance_id_valid(id)
		var pressure: bool = used >= TARGET or not actors.is_empty()
		if valid and now - current.seen <= HOLD_MS and (not pressure or current.character):
			expiry += 1
			continue
		resident.erase(id)
		rotation[expiry] = rotation.back()
		rotation.pop_back()
		if valid:
			replace(instance_from_id(id) as ImageTexture, current, false)
			downgrades += 1
			return

func replace(texture: ImageTexture, detail: Detail, sharp: bool) -> void:
	var started: int = Time.get_ticks_usec()
	var original: Vector2i = Vector2i(texture.get_size())
	texture.set_image(detail.near if sharp else detail.small)
	texture.set_size_override(original)
	detail.promoted = sharp
	var spent: int = Time.get_ticks_usec() - started
	worst_usec = maxi(worst_usec, spent)
	upload_usec = clampi(maxi(spent, roundi(upload_usec * 0.9)), 100, 1000)
