class_name SettledLand
extends RefCounted


const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")

var surface: WorldSurfaceScript
var _layout: WeakRef
var _lock := Mutex.new()
var _classes: Image
var _footprints: Array[Dictionary] = []
var _class_feet: Dictionary[int, Array] = {}
var _key: Array = []
var laid: Dictionary = {}

func _init(surface_: WorldSurfaceScript, layout: MapLayout) -> void:
	surface = surface_
	_layout = weakref(layout)

func lay() -> void:
	var layout: MapLayout = _layout.get_ref() as MapLayout
	if layout == null or not surface.loaded:
		return
	_lock.lock()
	var key: Array = [GroundHeight.surface_stamp(surface), layout.version]
	if key != _key or _classes == null:
		var started: int = Time.get_ticks_usec()
		_footprints = LandRead.standing_miniatures(layout)
		_class_feet = class_feet(surface.classes, _footprints)
		_classes = classes_with(surface.classes, {})
		generation += 1
		laid = {"miniatures": _footprints.size(), "ms": snappedf((Time.get_ticks_usec() - started) / 1000.0, 0.1)}
		_key = key
	_lock.unlock()

func drawn_classes() -> Image:
	lay()
	_lock.lock()
	var result: Image = _classes
	_lock.unlock()
	return result if result != null else surface.classes


var generation: int = 0

func footprints() -> Array[Dictionary]:
	lay()
	return _footprints

func class_feet(baked: Image, miniatures: Array[Dictionary]) -> Dictionary[int, Array]:
	var feet: Dictionary[int, Array] = {}
	if baked == null or miniatures.is_empty() or surface.width <= 0:
		return feet
	var w: int = baked.get_width()
	var h: int = baked.get_height()
	var per: int = maxi(w / surface.width, 1)
	var side: float = 1.0 / per
	for k: int in range(miniatures.size()):
		var rect: Rect2 = miniatures[k]["rect"]
		var own: Color = ground_class(str(miniatures[k]["terrain"]))
		var reach: Rect2i = texels_in(rect.grow(MINIATURE_CLASS_RING + MINIATURE_WANDER), per,
			surface.west, surface.north, w, h)
		for j: int in range(reach.position.y, reach.end.y):
			for i: int in range(reach.position.x, reach.end.x):
				var point := Vector2(surface.west - 0.5 + (i + 0.5) * side, surface.north + 0.5 - (j + 0.5) * side)
				var share: float = miniature_share(rect, point, MINIATURE_CLASS_RING)
				if share >= 1.0:
					continue
				var at: int = j * w + i
				if not feet.has(at):
					feet[at] = []
				feet[at].append([k, own, share])
	return feet

func class_value(baked: Image, at: int, entries: Array, hiding: Dictionary) -> Color:
	var w: int = baked.get_width()
	var was: Color = baked.get_pixel(at % w, at / w)
	var best: Array = []
	for entry: Variant in entries:
		var e: Array = entry
		if hiding.has(_footprints[int(e[0])]["space"]):
			continue
		if best.is_empty() or float(e[2]) < float(best[2]):
			best = e
	if best.is_empty():
		return was
	var laid: Color = (best[1] as Color).lerp(was, float(best[2]))
	laid.a = was.a
	return laid

func classes_with(baked: Image, hiding: Dictionary) -> Image:
	if baked == null or _class_feet.is_empty():
		return baked
	var image: Image = baked.duplicate() as Image
	var mipmapped: bool = image.has_mipmaps()
	if mipmapped:
		image.clear_mipmaps()
	var w: int = image.get_width()
	for at: int in _class_feet:
		image.set_pixel(at % w, at / w, class_value(baked, at, _class_feet[at], hiding))
	if mipmapped:
		image.generate_mipmaps()
	return image

static func ground_class(terrain: String) -> Color:
	if terrain in ["FOREST", "BRUSH"]:
		return Color(1.0, 0.0, 0.0, 0.0)
	if terrain in Vocab.terrain("water_and_under"):
		return LandClasses.river_value()
	return Color(0.0, 0.0, 0.0, 0.0)

static func texels_in(rect: Rect2, per: int, west: int, north: int, w: int, h: int) -> Rect2i:
	var first_i: int = maxi(0, ceili((rect.position.x - west + 0.5) * per - 0.5))
	var end_i: int = mini(w, ceili((rect.end.x - west + 0.5) * per - 0.5))
	var first_j: int = maxi(0, floori((north + 0.5 - rect.end.y) * per - 0.5) + 1)
	var end_j: int = mini(h, floori((north + 0.5 - rect.position.y) * per - 0.5) + 1)
	return Rect2i(first_i, first_j, maxi(end_i - first_i, 0), maxi(end_j - first_j, 0))

const MINIATURE_CLASS_RING: float = 0.5

const MINIATURE_WANDER: float = 0.3

static func miniature_share(rect: Rect2, point: Vector2, reach: float) -> float:
	var outside: Vector2 = Vector2(maxf(maxf(rect.position.x - point.x, point.x - rect.end.x), 0.0),
		maxf(maxf(rect.position.y - point.y, point.y - rect.end.y), 0.0))
	var away: float = outside.length()
	if away <= 0.0:
		return 0.0
	var t: float = clampf((away - MINIATURE_WANDER * wander(point)) / reach, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)

static func wander(point: Vector2) -> float:
	return 0.7 * ValueHash.noise(point * 1.6) + 0.3 * ValueHash.noise(point * 4.1 + Vector2(17.3, 5.9))

static func of(layout: MapLayout) -> SettledLand:
	return layout.get_meta(&"settled_land") as SettledLand if layout.has_meta(&"settled_land") else null

static func settle(layout: MapLayout, surface_: WorldSurfaceScript) -> void:
	layout.set_meta(&"settled_land", SettledLand.new(surface_, layout))
