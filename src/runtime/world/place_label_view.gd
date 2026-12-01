class_name PlaceLabelView
extends Node3D

# FEAT.137 P5: the far 3D map's place names. One SteadyLabel (screen-sized 3D text) for each label PlaceLabels.choose() picks for
# the view as it is now: the same candidates, the same discovery rule and the same overlap rule as the minimap's names, so the
# two views never disagree on what a place is called or which of two overlapping places wins.
#
#   set_places(cands)                       the candidates (PlaceLabels.candidates()), once per map load
#   frame(share, camera, ...)               each frame: the labels for the camera now; the choice is redone only when the camera's
#                                           size, focus or the discovery revision changed. No labels while `share` is INF (the
#                                           eyes, or no whole-map size yet)
#   shown_texts()                           the names written now, for the tests

## How tall a name stands on the screen, in pixels.
const PIXELS: float = 14.0
## The width of a character of a name, in pixels, to keep names apart (the label is 3D text, with no font to measure).
const CHARACTER_WIDTH: float = 0.58
## How far a name may grow with the view's distance to keep its pixels (SteadyLabel.max_scale): seen from thousands of units.
const MAX_SCALE: float = 4000.0
## How far over the land a name hangs, in world units.
const LIFT: float = 3.0

var ink: Color = Color(0.94, 0.91, 0.84, 0.95)
## A region's name (PlaceLabels.style_of()): brighter, larger and over a wider dark outline, to read on the land.
const REGION_INK := Color(1.0, 0.98, 0.92, 1.0)
const REGION_PIXELS: float = 18.0

## How tall a name of this style stands on the screen, in pixels.
static func pixels_of(style: StringName) -> float:
	return REGION_PIXELS if style == &"region" else PIXELS

var _places: Array[Dictionary] = []
var _pool: Array[SteadyLabel] = []
var _chosen: Array[Dictionary] = []
var _key: Array = []

func set_places(cands: Array[Dictionary]) -> void:
	_places = cands
	_key = []
	_hide_from(0)
	_chosen.clear()

## `place_of.call(cand)` -> Vector3: where the place stands in the world; `level` the storey of the cells (0, the land).
func frame(share: float, camera: Camera3D, room_shown: Callable, space_shown: Callable, place_of: Callable, revision: int = 0,
		level: int = 0) -> void:
	if share == INF or camera == null or _places.is_empty() or not camera.is_inside_tree():
		if not _key.is_empty() or visible:
			_key = []
			_chosen.clear()
			_hide_from(0)
		return
	var viewport: Viewport = camera.get_viewport()
	var key: Array = [camera.size, camera.global_transform.origin, share, revision, viewport.get_visible_rect().size]
	if key == _key:
		return
	_key = key
	var screen: Rect2 = viewport.get_visible_rect()
	var project: Callable = func(cand: Dictionary) -> Vector2:
		# A place the world draws nowhere has no spot on the far map (PlaceLabels.candidates(), "world").
		if not bool(cand.get("world", true)):
			return Vector2.INF
		var point: Vector3 = place_of.call(cand)
		if camera.is_position_behind(point):
			return Vector2.INF
		return camera.unproject_position(point)
	var measure: Callable = func(text: String, style: StringName) -> Vector2:
		var pixels: float = pixels_of(style)
		return Vector2(text.length() * pixels * CHARACTER_WIDTH, pixels * 1.2)
	_chosen = PlaceLabels.choose(_places, level, PlaceLabels.visible_tiers(&"far", share), room_shown, space_shown, project, screen,
		measure, [])
	for i: int in _chosen.size():
		var label: SteadyLabel = label_for(i)
		var entry: Dictionary = _chosen[i]
		label.text = str(entry["text"])
		var style: StringName = entry["style"]
		label.target_pixels = pixels_of(style)
		label.outline_size = 10 if style == &"region" else 6
		label.modulate = REGION_INK if style == &"region" else ink
		label.position = place_of.call(entry["cand"])
		label.visible = true
	_hide_from(_chosen.size())

## The names written now, in order.
func shown_texts() -> Array[String]:
	var out: Array[String] = []
	for entry: Dictionary in _chosen:
		out.append(str(entry["text"]))
	return out

func shown_count() -> int:
	var count: int = 0
	for label: SteadyLabel in _pool:
		if label.visible:
			count += 1
	return count

func label_for(index: int) -> SteadyLabel:
	while _pool.size() <= index:
		var label := SteadyLabel.make("", Vector3.ZERO, ink, PIXELS)
		label.no_depth_test = true
		label.kind = LabelKinds.PLACES
		label.max_scale = MAX_SCALE
		label.visible = false
		add_child(label)
		_pool.append(label)
	return _pool[index]

func _hide_from(index: int) -> void:
	for i: int in range(index, _pool.size()):
		_pool[i].visible = false
