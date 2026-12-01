class_name RequestPicture
extends RefCounted

# FEAT.363: the picture a map request (#createticket) may carry: the player's 3D view at the moment the command was typed, and
# nothing else. It is drawn again in a SubViewport of its own that shares the game's 3D world and copies its camera, so
# no HUD window, chat, log or other 2D text can be in it by construction (the HUD's CanvasLayers live in the root
# viewport only). Encoded as lossy WebP, at most WIDTH pixels wide, aimed at TARGET bytes and never over HARD_CAP: the
# quality is lowered first, then the size. The picture is an input of intake (tools/finds.py reads it into the ticket),
# not a record: FindsShare keeps it in the outbox only until the upload succeeds.

const WIDTH: int = 1920
const TARGET: int = 300 * 1024
const HARD_CAP: int = 1024 * 1024
const QUALITIES: Array[float] = [0.8, 0.65, 0.5]
const SHRINK: float = 0.75
const MIN_WIDTH: int = 480

## The view's own SubViewport, not in the tree yet: the 3D world of `source`, seen by a copy of its camera, at most WIDTH
## pixels wide; null when `source` shows no 3D camera. The caller adds it to the tree, waits for a frame drawn and reads
## its texture (grab()).
static func view_of(source: Viewport) -> SubViewport:
	if source == null:
		return null
	var camera: Camera3D = source.get_camera_3d()
	if camera == null or source.find_world_3d() == null:
		return null
	var size: Vector2 = source.get_visible_rect().size
	if size.x < 2.0 or size.y < 2.0:
		return null
	var scale: float = minf(1.0, float(WIDTH) / size.x)
	# A SubViewport has its own 2D world: the HUD's CanvasLayers stay in `source`, so only the copied camera draws here.
	var view := SubViewport.new()
	view.name = "RequestPictureView"
	view.world_3d = source.find_world_3d()
	view.size = Vector2i(maxi(1, roundi(size.x * scale)), maxi(1, roundi(size.y * scale)))
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	view.transparent_bg = false
	view.msaa_3d = source.msaa_3d
	view.screen_space_aa = source.screen_space_aa
	var copy := Camera3D.new()
	copy.name = "Camera"
	copy.projection = camera.projection
	copy.fov = camera.fov
	copy.size = camera.size
	copy.near = camera.near
	copy.far = camera.far
	copy.keep_aspect = camera.keep_aspect
	copy.h_offset = camera.h_offset
	copy.v_offset = camera.v_offset
	copy.frustum_offset = camera.frustum_offset
	copy.cull_mask = camera.cull_mask
	copy.environment = camera.environment
	copy.attributes = camera.attributes
	copy.compositor = camera.compositor
	copy.transform = camera.global_transform
	copy.current = true
	view.add_child(copy)
	return view

## The 3D view of `source` as an Image (no 2D at all), drawn under `parent`; null where nothing can be drawn (no camera,
## a headless run). A coroutine: it waits for the frame that draws the view.
static func grab(source: Viewport, parent: Node) -> Image:
	var view: SubViewport = view_of(source)
	if view == null or parent == null or not parent.is_inside_tree():
		if view != null:
			view.free()
		return null
	parent.add_child(view)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image: Image = null
	if is_instance_valid(view):
		var texture: ViewportTexture = view.get_texture()
		image = GpuReadback.image(texture) if texture != null else null
		view.queue_free()
	if image == null or image.is_empty():
		return null
	return image

## Where the camera stood and looked when the view was taken, for the reader at intake: its position in the display frame,
## its heading in degrees (0 north, 90 east: the map's north is -z, east +x) and how far it looks down; {} without one.
static func camera_facts(camera: Camera3D) -> Dictionary:
	if camera == null or not camera.is_inside_tree():
		return {}
	var origin: Vector3 = camera.global_transform.origin
	var forward: Vector3 = -camera.global_transform.basis.z.normalized()
	var heading: float = fposmod(rad_to_deg(atan2(forward.x, -forward.z)), 360.0)
	var down: float = rad_to_deg(asin(clampf(-forward.y, -1.0, 1.0)))
	return {"position": [snappedf(origin.x, 0.01), snappedf(origin.y, 0.01), snappedf(origin.z, 0.01)],
		"heading_degrees": snappedf(heading, 0.1), "looking_down_degrees": snappedf(down, 0.1), "fov_degrees": snappedf(camera.fov, 0.1)}

## `image` as lossy WebP: {bytes, width, height, quality}; {} when it cannot be made to fit HARD_CAP.
static func encode(image: Image) -> Dictionary:
	if image == null or image.is_empty():
		return {}
	var work: Image = image.duplicate() as Image
	if work.is_compressed():
		work.decompress()
	if work.get_format() != Image.FORMAT_RGB8:
		work.convert(Image.FORMAT_RGB8)
	if work.get_width() > WIDTH:
		work.resize(WIDTH, maxi(1, roundi(work.get_height() * float(WIDTH) / work.get_width())), Image.INTERPOLATE_LANCZOS)
	var best: Dictionary = {}
	while true:
		for quality: float in QUALITIES:
			var bytes: PackedByteArray = work.save_webp_to_buffer(true, quality)
			if bytes.is_empty():
				continue
			if best.is_empty() or bytes.size() < (best["bytes"] as PackedByteArray).size():
				best = {"bytes": bytes, "width": work.get_width(), "height": work.get_height(), "quality": quality}
			if bytes.size() <= TARGET:
				return best
		# Over the target at the lowest quality: what fits the hard cap stands; else a smaller picture.
		if not best.is_empty() and (best["bytes"] as PackedByteArray).size() <= HARD_CAP:
			return best
		var width: int = roundi(work.get_width() * SHRINK)
		if width < MIN_WIDTH:
			return {}
		best = {}
		work.resize(width, maxi(1, roundi(work.get_height() * SHRINK)), Image.INTERPOLATE_LANCZOS)
	return {}
