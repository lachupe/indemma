extends RefCounted

# The land one layout stands its rooms on, as it is drawn with that layout's classes (R.3 P1b, docs/current/ground-and-ways.md, "The land on screen";
# since the height field's step 2b, SPEC section 2, no longer its heights: the grid is the drawn land, GroundHeight).
# It holds what is still the layout's to say of the land: the classes (forest, marsh, water, roads) with the forest band's
# ground laid under the band's cells (set_forest()), the footprints of the miniatures standing on the land laid with their
# own ground's class, and which of those footprints Discovery hides until a room of the miniature is entered (hide()).
#
# It is the layout's land sampler's object (LayoutLand.set_land(), use_land()), standing in for the WorldSurface it
# wraps: everything that reads the land through the layout (TerrainFacts.lands_between(), LayoutLand.land_kind()) reads it
# here, and WorldTerrain shows its classes as the surface's `shown_classes` (WorldSurface.show_classes()), which the land's
# shader and LandHeight read.
#
# Worked out the first time it is asked for after the layout's spaces moved (version), under a lock, from any thread. It
# holds its layout weakly: the layout holds it.

const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")

## The surface wrapped.
var surface: WorldSurfaceScript
var _layout: WeakRef
var _lock := Mutex.new()
var _classes: Image
var _shown_classes: Image
var _footprints: Array[Dictionary] = []
var _class_feet: Dictionary[int, Array] = {}
var _key: Array = []
## The baked classes with the forest band's ground laid under it (forested()), what the footprints' are laid over.
var _forested: Image
## The forest band's cells as MapFiller last handed them (set_forest()): [distance, region, z, seed, factor] by cell,
## and the regions' `filler` blocks.
var forest: Dictionary[Vector2i, Array] = {}
var forest_specs: Dictionary = {}
## What the last laying did: "miniatures" standing on the land, "ms".
var laid: Dictionary = {}

func _init(surface_: WorldSurfaceScript, layout: MapLayout) -> void:
	surface = surface_
	_layout = weakref(layout)

## Works out the footprints of the miniatures standing on the land and the classes laid with their ground, once for each
## layout of the spaces (`version`). Under the lock, from any thread.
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

## The classes as drawn for this layout (forest, marsh, water, roads; WorldSurface.classes): the baked ones, with forest
## laid under the forest band's cells MapFiller found (set_forest(), forested()), then the footprints of the miniatures
## standing on the land laid with their own ground (class_feet()). class_at() keeps the baked ones, which the layout
## reads.
func drawn_classes() -> Image:
	lay()
	_lock.lock()
	var result: Image = _classes
	_lock.unlock()
	return result if result != null else surface.classes

# --- The forest band's ground (TODO 2.13; ForestBand, MapFiller) ---------------------------------------------------------
# Past the forest rooms the land is laid with forest as far as the band's trees stand, along the same wandering line
# (ForestBand.keep_at()), so that the trees stand on the wood's floor and not on a plain. Only the cells MapFiller hands
# over, which in Discovery mode are those round the seeds entered: no trace of a wood not entered. Water and roads keep
# theirs; a cell the band leaves bare (the mountains, steep slopes) keeps the bake's.

## The share of the band's growth over which its ground eases from none to whole forest.
const FOREST_EASE := Vector2(0.08, 0.35)

## Hands over the band's cells and the regions' blocks: the classes drawn are laid again with them (new images, which
## WorldTerrain.show_settled() takes up as it takes up a layout laid again). Main thread.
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

## `baked` with forest laid under the band's cells: at each texel the share ForestBand.keep_at() keeps there, eased
## (FOREST_EASE), the more of the bake's and the band's; water and roads left as baked. `baked` itself where the band is
## empty.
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

# --- Discovery: a miniature none of whose rooms is entered leaves no trace on the land shown ---------------------------
# The land shown (the shader's classes, LandHeight under the body) keeps the bake's classes over the footprint of a
# standing miniature `hidden` names, until one of its rooms is entered (WorldTerrain.show_settled(), from the
# DiscoveryPolicy): then only its texels are laid again. drawn_classes() stays whole, for the layout.

## The standing miniatures, by space, that the land shown leaves as baked.
var hidden: Dictionary[StringName, bool] = {}
## Grows each time the footprints are worked out afresh (a layout laid out again): what follows hidden() starts over.
var generation: int = 0

## The standing miniatures of the last lay() (LayoutLand.standing_miniatures()).
func footprints() -> Array[Dictionary]:
	lay()
	return _footprints

## The classes shown: drawn_classes() where nothing is hidden, else a copy with the hidden footprints' texels as baked.
func shown_classes() -> Image:
	lay()
	_lock.lock()
	if not hidden.is_empty() and _shown_classes == null and _classes != null:
		_shown_classes = _classes.duplicate() as Image
		_relay(_class_feet.keys())
	var result: Image = _shown_classes if not hidden.is_empty() and _shown_classes != null else _classes
	_lock.unlock()
	return result if result != null else surface.classes

## Hides the footprints of `spaces` (and shows every other): only the texels of the miniatures that changed are laid
## again, in shown_classes() as it stands. Whether anything changed; the caller hands the textures on
## (WorldSurface.refresh()). Main thread.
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

## Lays `class_texels` of the classes shown again by `hidden`. Under the lock.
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

## By texel of `baked` (the classes), what each footprint of `miniatures` lays there: [its index, its ground's class
## (ground_class()), its share], eased into the land's own over MINIATURE_CLASS_RING along a line that wanders
## (LayoutLand.miniature_share()). Forest under a village of fields (Inside the Gate, 13789) and water under dry rooms
## drew the land's wood and water between its rooms.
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

## The classes at a texel of `baked` the footprints reach: the ground of the one not hidden it lies furthest in, eased
## to the baked class by its share, the roads kept; the baked class where all are hidden.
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

## The baked classes with every footprint's laid but those `hiding` names; the baked image itself where none is laid.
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

## The classes a footprint laid with a terrain stands for (WorldSurface.classes' channels): wood for forest and brush,
## water for water, none for any other ground.
static func ground_class(terrain: String) -> Color:
	if terrain in ["FOREST", "BRUSH"]:
		return Color(1.0, 0.0, 0.0, 0.0)
	if terrain in Vocab.terrain("water_and_under"):
		return LandClasses.river_value()
	return Color(0.0, 0.0, 0.0, 0.0)
