extends ResourceFormatLoader

const DETAIL: StringName = &"indemma_texture_detail"
const LIMITS: Dictionary[String, int] = {"minimum": 128, "low": 256, "medium": 512, "high": 0}
const BASES: Dictionary[String, int] = {"minimum": 32, "low": 64, "medium": 128, "high": 256}
const PAINTING_BASE: int = 256
const FOLDERS: PackedStringArray = ["creatures", "texture_variants", "props", "house_parts", "wallkits", "weapons", "town", "murals"]
const Budget = preload("res://src/runtime/render/texture_budget.gd")
const DeviceHeap = preload("res://src/runtime/render/device_heap.gd")
const CutoutMips = preload("res://src/runtime/render/cutout_mips.gd")
const HOLD_MS: int = 4000
const INSPECT_MS: int = 250
const REST_MS: int = 1000
const YIELD_ROOM: int = 128 << 20
const YIELD_EASE_MS: int = 2000
const YIELD_SLOWEST: int = 3
const LEAVING_LOOK: int = 64
const UPLOAD_BASE_USEC: int = 100
const UPLOAD_MOST_USEC: int = 4000
const RATE_MOST: float = 2000.0

class Detail:
	var small: Image
	var near: Image
	var character: bool
	var above_medium: int = 0
	var seen: int = 0
	var promoted: bool = false
	var yields: int = 0
	var yielded_at: int = 0

class Round:
	var cursor: int = 0
	var begun: int = -1
	var settled: int = -1

	func turn(now: int) -> void:
		cursor = 0
		settled = begun
		begun = now

	func again(now: int) -> void:
		cursor = 0
		begun = now

var memory := Budget.new()
var main_view: Viewport
var viewpoint: Vector3
var quality: String = "low"
var watching: Array[int] = []
var scenery_round := Round.new()
var figures: Array[int] = []
var figure_round := Round.new()
var actors: Dictionary[int, Detail] = {}
var rotation: Array[int] = []
var expiry: int = 0
var usec_per_mib: float = 300.0
var saved_usec: int = 0
var worst_usec: int = 0
var tracked: Dictionary[int, bool] = {}
var inspected: Dictionary[int, bool] = {}
var inspected_at: int = -INSPECT_MS
var shader_pictures: Dictionary[int, Array] = {}
var wanted: Dictionary[int, Detail] = {}
var resident: Dictionary[int, Detail] = {}
var page_task: int = -1
var paging: Image
var attached: bool = false
var upgrades: int = 0
var downgrades: int = 0
var quiet_since: int = 0
var looked_from := Transform3D()
var looked_through := Projection()

func start(tree: SceneTree) -> void:
	if attached or GraphicsSettings.live_full_textures() or RenderPath.method() == "gl_compatibility" or RenderingServer.get_rendering_device() == null:
		return
	quality = GraphicsSettings.live_model_textures()
	memory.heap = DeviceHeap.open()
	if whole_on_card():
		print("Model textures: whole on the graphics card, no copies in memory")
		return
	attach(tree)

func whole_on_card() -> bool:
	return LIMITS[quality] == 0 and memory.holds_everything()

func attach(tree: SceneTree) -> void:
	ResourceLoader.add_resource_format_loader(self, true)
	tree.node_added.connect(observe)
	attached = true

func stop(tree: SceneTree) -> void:
	if attached:
		tree.node_added.disconnect(observe)
		ResourceLoader.remove_resource_format_loader(self)
		attached = false
	Workers.let_go(page_task)
	page_task = -1
	paging = null
	memory = Budget.new()
	watching.clear()
	figures.clear()
	actors.clear()
	rotation.clear()
	expiry = 0
	figure_round = Round.new()
	tracked.clear()
	inspected.clear()
	inspected_at = -INSPECT_MS
	shader_pictures.clear()
	saved_usec = 0
	wanted.clear()
	resident.clear()
	scenery_round = Round.new()
	quiet_since = 0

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
	var picture: ImageTexture = read_picture(path, original_path)
	if picture == null:
		return ERR_FILE_NOT_FOUND
	return picture

func read_picture(path: String, original_path: String) -> ImageTexture:
	var character: bool = original_path.contains("/creatures/")
	var painting: bool = original_path.contains("/murals/")
	var read := ImportedSource.PictureRead.new()
	var limit: int = 0 if character or painting else LIMITS[quality]
	var image: Image = ImportedSource.image_file(path, limit, read)
	if image == null or not image.has_mipmaps():
		return null
	if original_path.ends_with(CutoutMips.SHEETS):
		image = CutoutMips.covered(image, image.get_size() == read.original)
	return create_picture(image, character, painting, read)

static func limited(image: Image, limit: int) -> Image:
	var level: int = ImportedSource.mip_level(image.get_size(), limit) if image.has_mipmaps() else 0
	if level == 0:
		return image
	return Image.create_from_data(maxi(1, image.get_width() >> level), maxi(1, image.get_height() >> level), level < image.get_mipmap_count(),
		image.get_format(), image.get_data().slice(image.get_mipmap_offset(level)))

func create_picture(image: Image, character: bool, painting: bool = false, read: ImportedSource.PictureRead = null) -> ImageTexture:
	var detail := Detail.new()
	detail.character = character
	detail.near = image if character or painting else limited(image, LIMITS[quality])
	detail.small = limited(detail.near, PAINTING_BASE if painting else BASES[quality])
	memory.loaded(detail.near.get_data_size() + (detail.small.get_data_size() if detail.near != detail.small else 0), read.skipped if read != null else 0)
	if not character and quality == "high" and image.has_mipmaps():
		detail.above_medium = image.get_mipmap_offset(ImportedSource.mip_level(image.get_size(), LIMITS["medium"]))
	var picture: ImageTexture = ImageTexture.create_from_image(detail.small)
	picture.set_size_override(read.original if read != null else image.get_size())
	picture.set_meta(GpuReadback.HELD_IMAGE, detail.near)
	if detail.small != detail.near:
		picture.set_meta(DETAIL, detail)
	return picture

func observe(node: Node) -> void:
	if not (node is Decal or (node is GeometryInstance3D and not node is Label3D)):
		return
	var id: int = node.get_instance_id()
	if tracked.has(id):
		return
	tracked[id] = true
	quiet_since = Time.get_ticks_msec()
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

func pictures_of(shader: Shader) -> Array[StringName]:
	var id: int = shader.get_instance_id()
	if not shader_pictures.has(id):
		var found: Array[StringName] = []
		for uniform: Dictionary in shader.get_shader_uniform_list():
			if uniform["type"] == TYPE_OBJECT and uniform["hint_string"] == "Texture2D":
				found.append(StringName(str(uniform["name"])))
		shader_pictures[id] = found
	return shader_pictures[id]

func inspect_material(material: Material, now: int) -> void:
	if now - inspected_at >= INSPECT_MS:
		inspected.clear()
		inspected_at = now
	while material != null and not inspected.has(material.get_instance_id()):
		inspected[material.get_instance_id()] = true
		if material is BaseMaterial3D:
			var standard := material as BaseMaterial3D
			for slot: int in BaseMaterial3D.TEXTURE_MAX:
				request(standard.get_texture(slot as BaseMaterial3D.TextureParam), now)
		elif material is ShaderMaterial:
			var shaded := material as ShaderMaterial
			if shaded.shader != null:
				for name: StringName in pictures_of(shaded.shader):
					request(shaded.get_shader_parameter(name) as Texture2D, now)
		material = material.next_pass

func inspect_mesh(mesh: Mesh, now: int) -> void:
	if mesh != null:
		for surface: int in mesh.get_surface_count():
			inspect_material(mesh.surface_get_material(surface), now)

func inspect_node(node: VisualInstance3D, planes: Array[Plane], now: int) -> void:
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
	var shown := node as GeometryInstance3D
	if shown != null:
		if shown.visibility_range_end > 0.0 and distance > shown.visibility_range_end + shown.visibility_range_end_margin:
			return
		if distance < shown.visibility_range_begin - shown.visibility_range_begin_margin:
			return
	var extent: Vector3 = box.size * 0.5
	for plane: Plane in planes:
		if plane.distance_to(middle) > plane.normal.abs().dot(extent):
			return
	if node is Decal:
		var decal := node as Decal
		for slot: int in Decal.TEXTURE_MAX:
			request(decal.get_texture(slot as Decal.DecalTexture), now)
	elif shown != null:
		inspect_material(shown.material_overlay, now)
		if shown.material_override != null:
			inspect_material(shown.material_override, now)
		else:
			inspect_drawn(shown, now)

func inspect_drawn(node: GeometryInstance3D, now: int) -> void:
	if node is MeshInstance3D:
		var single := node as MeshInstance3D
		if single.mesh != null:
			for surface: int in single.mesh.get_surface_count():
				inspect_material(single.get_active_material(surface), now)
	elif node is MultiMeshInstance3D:
		var batch: MultiMesh = (node as MultiMeshInstance3D).multimesh
		if batch != null:
			inspect_mesh(batch.mesh, now)
	elif node is CPUParticles3D:
		inspect_mesh((node as CPUParticles3D).mesh, now)
	elif node is GPUParticles3D:
		var particles := node as GPUParticles3D
		for index: int in particles.draw_passes:
			inspect_mesh(particles.get_draw_pass_mesh(index), now)
	elif node is Sprite3D:
		request((node as Sprite3D).texture, now)

func scan(ids: Array[int], turn: Round, planes: Array[Plane], now: int, until: int) -> void:
	for index: int in mini(ids.size(), 128):
		if Time.get_ticks_usec() >= until:
			break
		if turn.cursor >= ids.size() or turn.begun < 0:
			turn.turn(now)
		var at: int = turn.cursor
		var node := instance_from_id(ids[at]) as VisualInstance3D
		if node == null or not node.is_inside_tree():
			tracked.erase(ids[at])
			ids[at] = ids.back()
			ids.pop_back()
			continue
		turn.cursor += 1
		inspect_node(node, planes, now)

func lapsed(detail: Detail, now: int) -> bool:
	if now - detail.seen <= HOLD_MS:
		return false
	return looked_since(figures, figure_round, detail.seen) and looked_since(watching, scenery_round, detail.seen)

static func looked_since(ids: Array[int], turn: Round, seen: int) -> bool:
	return ids.is_empty() or seen < turn.settled

func at_rest(eye: Camera3D, now: int) -> bool:
	var from: Transform3D = eye.global_transform
	var through: Projection = eye.get_camera_projection()
	if from != looked_from or through != looked_through:
		looked_from = from
		looked_through = through
		quiet_since = now
	if not actors.is_empty() or not wanted.is_empty():
		quiet_since = now
	if not (all_looked(figures, figure_round) and all_looked(watching, scenery_round)):
		return false
	if now - maxi(figure_round.begun, scenery_round.begun) < REST_MS:
		return true
	quiet_since = now
	figure_round.again(now)
	scenery_round.again(now)
	return false

func all_looked(ids: Array[int], turn: Round) -> bool:
	return ids.is_empty() or turn.settled >= quiet_since

func tick(eye: Camera3D) -> void:
	if page_task >= 0 and actors.is_empty() and wanted.is_empty() and resident.is_empty() and Workers.is_done(page_task):
		Workers.wait_and_forget(page_task)
		page_task = -1
		paging = null
	if not attached or eye == null or at_rest(eye, Time.get_ticks_msec()):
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
	scan(figures, figure_round, planes, now, started + mini(allowance >> 2, 120))
	var waiting: bool = false
	if not actors.is_empty() or not wanted.is_empty() or not resident.is_empty():
		var used: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)
		memory.refresh(now, used)
		var changes: int = upgrades + downgrades
		waiting = advance(now, used, saved_usec + allowance - (Time.get_ticks_usec() - started))
		if waiting or upgrades + downgrades != changes:
			quiet_since = now
	scan(watching, scenery_round, planes, now, started + mini(allowance >> 1, 350))
	var spent: int = Time.get_ticks_usec() - started
	saved_usec = clampi(saved_usec + allowance - spent, -UPLOAD_MOST_USEC, UPLOAD_MOST_USEC if waiting else 0)
	FrameBudget.charge(&"textures", spent)

func upload_cost(image: Image) -> int:
	return mini(UPLOAD_BASE_USEC + roundi(usec_per_mib * image.get_data_size() / 1048576.0), UPLOAD_MOST_USEC)

static func room_to_return(detail: Detail, now: int) -> int:
	if detail.yields == 0:
		return 0
	var step: int = YIELD_EASE_MS << mini(detail.yields - 1, YIELD_SLOWEST)
	@warning_ignore("integer_division")
	var eased: int = (now - detail.yielded_at) / step
	return YIELD_ROOM >> mini(eased, 62)

func first_fitting(queue: Dictionary[int, Detail], now: int, free_bytes: int) -> int:
	for step: int in mini(16, queue.size()):
		var first: int = 0
		for id: int in queue:
			first = id
			break
		var item: Detail = queue[first]
		if lapsed(item, now) or not is_instance_id_valid(first):
			item.yields = 0
			queue.erase(first)
			continue
		if item.near.get_data_size() + room_to_return(item, now) < free_bytes:
			return first
		queue.erase(first)
		queue[first] = item
	return 0

static func read_pages(image: Image) -> int:
	var bytes: PackedByteArray = image.get_data()
	var sample: int = 0
	for index: int in range(0, bytes.size(), 4096):
		sample ^= bytes[index]
	if not bytes.is_empty():
		sample ^= bytes[-1]
	return sample

func pages_ready(image: Image) -> bool:
	if page_task >= 0:
		if not Workers.is_done(page_task):
			return false
		Workers.wait_and_forget(page_task)
		page_task = -1
		var ready: bool = image == paging
		paging = null
		if ready:
			return true
	if not memory.page_in:
		return true
	paging = image
	page_task = Workers.start(read_pages.bind(image), null, true, "TextureStream.pages", true)
	return false

func advance(now: int, used: int, room: int) -> bool:
	var queue: Dictionary[int, Detail] = actors if not actors.is_empty() else wanted
	var promote: int = first_fitting(queue, now, memory.target - used)
	if promote != 0:
		var next: Detail = queue[promote]
		if upload_cost(next.near) > room or not pages_ready(next.near):
			return true
		replace(instance_from_id(promote) as ImageTexture, next, true)
		memory.charge(next.character, next.near.get_data_size() - next.small.get_data_size(), next.above_medium)
		resident[promote] = next
		rotation.append(promote)
		queue.erase(promote)
		upgrades += 1
		return false
	var leaving: int = first_leaving(now, used >= memory.target or not actors.is_empty())
	if leaving < 0:
		return false
	var id: int = rotation[leaving]
	var current: Detail = resident[id]
	var valid: bool = is_instance_id_valid(id)
	if valid and (upload_cost(current.small) > room or not pages_ready(current.small)):
		return true
	memory.charge(current.character, current.small.get_data_size() - current.near.get_data_size(), -current.above_medium)
	resident.erase(id)
	rotation[leaving] = rotation.back()
	rotation.pop_back()
	if valid:
		current.yields = 0 if lapsed(current, now) else current.yields + 1
		current.yielded_at = now
		replace(instance_from_id(id) as ImageTexture, current, false)
		downgrades += 1
	return false

func first_leaving(now: int, pressure: bool) -> int:
	var shown: int = -1
	for index: int in mini(LEAVING_LOOK if pressure else 16, rotation.size()):
		if expiry >= rotation.size():
			expiry = 0
		var at: int = expiry
		var current: Detail = resident[rotation[at]]
		if not is_instance_id_valid(rotation[at]) or lapsed(current, now):
			return at
		if shown < 0 and not current.character:
			shown = at
		expiry += 1
	if not pressure or shown < 0:
		return -1
	expiry = shown
	return shown

func replace(texture: ImageTexture, detail: Detail, sharp: bool) -> void:
	var started: int = Time.get_ticks_usec()
	var original: Vector2i = Vector2i(texture.get_size())
	texture.set_image(detail.near if sharp else detail.small)
	texture.set_size_override(original)
	detail.promoted = sharp
	var spent: int = Time.get_ticks_usec() - started
	worst_usec = maxi(worst_usec, spent)
	var mib: float = (detail.near if sharp else detail.small).get_data_size() / 1048576.0
	var measured: float = maxf(0.0, spent - UPLOAD_BASE_USEC) / mib
	usec_per_mib = clampf(lerpf(usec_per_mib, measured, 0.5 * minf(1.0, mib)), 0.0, RATE_MOST)
