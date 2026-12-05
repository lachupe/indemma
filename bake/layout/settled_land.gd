extends RefCounted


const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")

var surface: WorldSurfaceScript
var _layout: WeakRef
var _lock := Mutex.new()
var _classes: Image
var _shown_classes: Image
var _footprints: Array[Dictionary] = []
var _class_feet: Dictionary[int, Array] = {}
var _key: Array = []
var _forested: Image
var forest: Dictionary[Vector2i, Array] = {}
var forest_specs: Dictionary = {}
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
		_footprints = LayoutLand.standing_miniatures(layout)
		_class_feet = class_feet(surface.classes, _footprints)
		_forested = forested(surface.classes)
		_classes = classes_with(_forested, {})
		_shown_classes = null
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


const FOREST_EASE := Vector2(0.08, 0.35)

func set_forest(cells: Dictionary[Vector2i, Array], specs: Dictionary) -> void:
	lay()
	_lock.lock()
	forest = cells.duplicate()
	forest_specs = specs
	if surface.classes != null:
		_forested = forested(surface.classes)
		_classes = classes_with(_forested, {})
		if _shown_classes != null:
			_shown_classes = classes_with(_forested, hidden)
	_lock.unlock()

func forested(baked: Image) -> Image:
	if baked == null or forest.is_empty() or surface.width <= 0:
		return baked
	var image: Image = baked.duplicate() as Image
	var mipmapped: bool = image.has_mipmaps()
	if mipmapped:
		image.clear_mipmaps()
	var w: int = image.get_width()
	var h: int = image.get_height()
	var per: int = maxi(w / surface.width, 1)
	var side: float = 1.0 / per
	for cell: Vector2i in forest:
		var entry: Array = forest[cell]
		if float(entry[4]) <= 0.0:
			continue
		var spec: Dictionary = forest_specs.get(entry[1], {})
		var keep: Array = spec.get("keep", ForestBand.DEFAULT_KEEP)
		var band: int = int(spec.get("band", ForestBand.REACH_MOST))
		var i0: int = (cell.x - surface.west) * per
		var j0: int = (surface.north - cell.y) * per
		for j: int in range(j0, j0 + per):
			for i: int in range(i0, i0 + per):
				if i < 0 or j < 0 or i >= w or j >= h:
					continue
				var was: Color = image.get_pixel(i, j)
				if was.b > ForestBand.WATER_CLASS or was.a > ForestBand.ROAD_CLASS:
					continue
				var point := Vector2(surface.west - 0.5 + (i + 0.5) * side, surface.north + 0.5 - (j + 0.5) * side)
				var share: float = smoothstep(FOREST_EASE.x, FOREST_EASE.y, ForestBand.keep_at(point, entry[3], keep, band))
				if share > was.r:
					was.r = share
					image.set_pixel(i, j, was)
	if mipmapped:
		image.generate_mipmaps()
	return image


var hidden: Dictionary[StringName, bool] = {}
var generation: int = 0

func footprints() -> Array[Dictionary]:
	lay()
	return _footprints

func shown_classes() -> Image:
	lay()
	_lock.lock()
	if not hidden.is_empty() and _shown_classes == null and _classes != null:
		_shown_classes = _classes.duplicate() as Image
		_relay(_class_feet.keys())
	var result: Image = _shown_classes if not hidden.is_empty() and _shown_classes != null else _classes
	_lock.unlock()
	return result if result != null else surface.classes

func hide(spaces: Dictionary[StringName, bool]) -> bool:
	lay()
	_lock.lock()
	var changed: Dictionary[StringName, bool] = {}
	for space: StringName in spaces:
		if not hidden.has(space):
			changed[space] = true
	for space: StringName in hidden:
		if not spaces.has(space):
			changed[space] = true
	if changed.is_empty():
		_lock.unlock()
		return false
	hidden = spaces.duplicate()
	if _shown_classes != null:
		var class_texels: Array = []
		for at: int in _class_feet:
			for entry: Variant in _class_feet[at]:
				if changed.has(_footprints[int((entry as Array)[0])]["space"]):
					class_texels.append(at)
					break
		_relay(class_texels)
	_lock.unlock()
	return true

func _relay(class_texels: Array) -> void:
	if _shown_classes == null or class_texels.is_empty():
		return
	var baked: Image = _forested if _forested != null else surface.classes
	var cw: int = baked.get_width()
	var mipmapped: bool = _shown_classes.has_mipmaps()
	if mipmapped:
		_shown_classes.clear_mipmaps()
	for at: Variant in class_texels:
		_shown_classes.set_pixel(int(at) % cw, int(at) / cw, class_value(baked, int(at), _class_feet[at], hidden))
	if mipmapped:
		_shown_classes.generate_mipmaps()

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
		var reach: Rect2i = LayoutLand.texels_in(rect.grow(LayoutLand.MINIATURE_CLASS_RING + LayoutLand.MINIATURE_WANDER), per,
			surface.west, surface.north, w, h)
		for j: int in range(reach.position.y, reach.end.y):
			for i: int in range(reach.position.x, reach.end.x):
				var point := Vector2(surface.west - 0.5 + (i + 0.5) * side, surface.north + 0.5 - (j + 0.5) * side)
				var share: float = LayoutLand.miniature_share(rect, point, LayoutLand.MINIATURE_CLASS_RING)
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
