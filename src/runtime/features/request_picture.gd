class_name RequestPicture
extends RefCounted

# FEAT.363, FEAT.686: the picture a map request (#createticket) may carry: the whole screen exactly as the player saw it
# when the command was typed, HUD windows, chat and log text included (the user, 2026-12-20: many reports are about the
# HUD). It is the root viewport's last drawn frame, read at once, so the picture question drawn after it is not in it.
# Encoded as lossy WebP, at most WIDTH pixels wide, aimed at TARGET bytes and never over HARD_CAP: the quality is
# lowered first, then the size. The picture is an input of intake (tools/finds.py reads it into the ticket), not a
# record: FindsShare keeps it in the outbox only until the upload succeeds.

const WIDTH: int = 1920
const TARGET: int = 300 * 1024
const HARD_CAP: int = 1024 * 1024
const QUALITIES: Array[float] = [0.8, 0.65, 0.5]
const SHRINK: float = 0.75
const MIN_WIDTH: int = 480

## The picture `source` shows: its own texture, where its HUD CanvasLayers are drawn with the 3D view under them.
static func picture_of(source: Viewport) -> ViewportTexture:
	return source.get_texture() if source != null else null

## The screen of `source` as last drawn, everything on it, read anew each time; null where nothing is drawn (headless).
static func grab(source: Viewport) -> Image:
	var image: Image = GpuReadback.screen(picture_of(source))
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
