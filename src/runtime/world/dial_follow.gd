class_name DialFollow
extends RefCounted
## The game's side of the distance dial (FEAT.294, DistanceDial), held by MapExplorer and asked each frame (follow()): it sends
## the shaders where the figure stands (`focus_point`, which the water over a room at its bottom and a dark wood's crowns read
## too), the zoom (`dial_zoom`), the numbers (`dial_reach`, `dial_grow`) and the detail window's square (`dial_window`,
## window_square()), and counts the ranks drawn.

const FOCUS_META: StringName = &"dial_focus"
const ZOOM_META: StringName = &"dial_zoom"
const LEVELS_META: StringName = &"dial_levels"
const COUNT_META: StringName = &"dial_count"
const DIAL: int = 0
const FOCUS: int = 1
const ZOOM: int = 2
const LEVELS: int = 3
var levels_wanted: bool = true
var _numbers: Dictionary = {}
var _focus_sent := Vector3(INF, INF, INF)
var _zoom_sent: float = -1.0
var _revision: int = -1
var _band: int = -1
var _levels: bool = false
var _focus_counted := Vector3(INF, INF, INF)
var _square_sent := Rect2()
var _framed: Array = []
var _held: Array = []

## `dial`'s reach of every kind of words over the world with the camera seen at `size` (LabelKinds.frame()).
static func label_reaches(dial: Dictionary, size: float) -> Dictionary:
	var found: Dictionary = {}
	for kind: StringName in LabelKinds.ORDER:
		found[kind] = DistanceDial.label_reach(dial, kind, size)
	return found

## The detail window's square on the world's ground plane (x, z), where its rooms stand in detail: half a cell past its reach
## round its current room's middle (MapWindow.window_rooms() holds the rooms whose cell meets it). A piece standing in for a
## room's wood beyond the window (DistanceDial.BEYOND) is at nothing inside it. Everything is inside it (nothing of that
## kind shows) where there is no window or no current room.
static func window_square(window: MapWindow) -> Rect2:
	var all := Rect2(-1.0e9, -1.0e9, 2.0e9, 2.0e9)
	if window == null or window.catalogue == null or not window.catalogue.rooms.has(window.current):
		return all
	var middle: Vector3 = window.global_transform * window.center(window.current)
	var half: float = (float(window.reach_for(window.current)) + 0.5) * Grid.SIZE
	return Rect2(middle.x - half, middle.z - half, half * 2.0, half * 2.0)

func follow(window: MapWindow, focus: Vector3, size: float, first_person: bool, third: bool = false, camera: Camera3D = null,
		delta: float = 0.0) -> void:
	var dial: Dictionary = DistanceDial.numbers(window.catalogue if window != null else null)
	if not is_same(dial, _numbers):
		_numbers = dial
		RenderingServer.global_shader_parameter_set("dial_reach", DistanceDial.reach(dial))
		RenderingServer.global_shader_parameter_set("dial_grow", DistanceDial.grow(dial))
		_revision = -1
		_framed = []
	if not focus.is_equal_approx(_focus_sent):
		_focus_sent = focus
		window.set_meta(FOCUS_META, focus)
		RenderingServer.global_shader_parameter_set("focus_point", focus)
	var zoom: float = DistanceDial.zoom_of(dial, size, first_person)
	var holding: bool = not first_person and holds_here(window)
	var framed: Array = [size, focus, third, first_person, holding, DistanceDial.tier_of(dial), LabelKinds.live]
	if framed != _framed:
		_framed = framed
		_held = []
		LabelKinds.frame(label_reaches(dial, size), DistanceDial.label_fade(dial), focus, third and not first_person)
		LabelKinds.dial_frame(held_rule(dial, focus, zoom) if holding else Callable())
	LabelKinds.declutter(camera, delta)
	var held: Array = [LabelKinds.live.held_version, window.get_instance_id() if window != null else 0,
		window.revision if window != null else 0] + LabelKinds.view_of(camera if holding else null)
	if held != _held:
		_held = held
		hold_landmarks(window, dial, focus, zoom, camera if holding else null)
		hold_thinned(window, dial, focus, zoom)
		if window != null:
			BuildingFront.hold_structures(window.space_roots_drawn().values(), dial, focus, zoom)
	if absf(zoom - _zoom_sent) > 0.0005:
		_zoom_sent = zoom
		window.set_meta(ZOOM_META, zoom)
		RenderingServer.global_shader_parameter_set("dial_zoom", zoom)
	var square: Rect2 = window_square(window)
	if square != _square_sent:
		_square_sent = square
		RenderingServer.global_shader_parameter_set("dial_window", Vector4(square.position.x, square.position.y, square.end.x, square.end.y))
	if window != null and window.is_inside_tree():
		DrawReach.follow_window(window.get_tree(), square)
	if window == null:
		return
	var levels: bool = levels_wanted and levels_on(dial, first_person)
	if levels != bool(window.get_meta(LEVELS_META, false)):
		window.set_meta(LEVELS_META, levels)
	var band: int = DialLevels.band_of(zoom)
	if window.revision == _revision and band == _band and levels == _levels \
			and Vector2(focus.x - _focus_counted.x, focus.z - _focus_counted.z).length() < DialLevels.SLACK * 0.5:
		return
	_revision = window.revision
	_band = band
	_levels = levels
	_focus_counted = focus
	window.set_meta(COUNT_META, [dial, focus, float(band) / DialLevels.BANDS, levels])
	for view: Variant in window.views.values():
		if is_instance_valid(view) and view is Node3D:
			recount(window, view)

static func arrive(window: MapWindow, room: Node3D) -> void:
	LabelKinds.held_changed()
	recount(window, room)

static func recount(window: MapWindow, room: Node3D) -> void:
	var last: Array = window.get_meta(COUNT_META, [])
	if not last.is_empty() and room.is_inside_tree():
		count(last[DIAL], room, last[FOCUS], last[ZOOM], last[LEVELS])

static func levels_on(dial: Dictionary, first_person: bool) -> bool:
	return not first_person and DistanceDial.on(dial) and DistanceDial.saving(dial)

## The held size rule (FEAT.299, ReadableSize) for the figure at `focus` and t_zoom `zoom`: (point, pixels) -> the factor a
## CRITICAL thing at `point`, a figure-sized one of which stands `pixels` tall on screen, is drawn at (DistanceDial.held()).
static func held_rule(dial: Dictionary, focus: Vector3, zoom: float) -> Callable:
	return func(point: Vector3, pixels: float) -> float:
		return DistanceDial.held(dial, DistanceDial.t_at(dial, point, focus, zoom), pixels)

## Draws the landmark of each of `window`'s rooms (DialRanks.LANDMARK, FEAT.328) at its size on the dial now, seen by `camera`
## (DistanceDial.landmark_at(), at its own height's pixels there: ReadableSize.pixels_tall()); at its size as built where the
## held sizes do not apply (`camera` null: the eyes, the figure's room off the dial).
static func hold_landmarks(window: MapWindow, dial: Dictionary, focus: Vector3, zoom: float, camera: Camera3D) -> void:
	if window == null:
		return
	for view: Variant in window.views.values():
		if not is_instance_valid(view) or not (view as Node).has_meta(DialRanks.LANDMARK):
			continue
		var mark: Array = (view as Node).get_meta(DialRanks.LANDMARK)
		var holder := (mark[0] as WeakRef).get_ref() as Node3D
		if holder == null or not holder.is_inside_tree():
			continue
		var at: Vector3 = holder.global_position
		DialRanks.size_landmark(view as Node3D, 1.0 if camera == null else
			DistanceDial.landmark_at(dial, DistanceDial.t_at(dial, at, focus, zoom), ReadableSize.pixels_tall(camera, at, float(mark[2]))))

## Draws the thinning props of each of `window`'s rooms (DialRanks.THINNED: a scattered or littered item's spares, FIX.754) at
## their size on the dial now.
static func hold_thinned(window: MapWindow, dial: Dictionary, focus: Vector3, zoom: float) -> void:
	if window == null:
		return
	var t_of: Callable = func(point: Vector3) -> float: return DistanceDial.t_at(dial, point, focus, zoom)
	for view: Variant in window.views.values():
		if is_instance_valid(view) and (view as Node).has_meta(DialRanks.THINNED):
			DialRanks.size_thinned(view as Node3D, dial, t_of)

## Whether the held sizes (ReadableSize, FEAT.299) apply where the figure is: its room is on the dial (outdoors, in the world,
## no miniature: DialRanks.on_dial()).
static func holds_here(window: MapWindow) -> bool:
	if window == null or window.catalogue == null:
		return false
	var room := window.views.get(window.current) as MapRoomView
	return room != null and DialRanks.on_dial(room, window.catalogue)

static func count(dial: Dictionary, room: Node3D, focus: Vector3, zoom: float, levels: bool = true) -> void:
	if room.has_meta(DialRanks.BATCHES):
		count_ranks(dial, room, focus, zoom)
	DialLevels.size_room(dial, room, focus, DialLevels.least_zoom(zoom), levels)

static func count_ranks(dial: Dictionary, room: Node3D, focus: Vector3, zoom: float) -> void:
	var saving: bool = DistanceDial.saving(dial)
	var live: Array = []
	for held: Variant in room.get_meta(DialRanks.BATCHES, []):
		var batch := (held as WeakRef).get_ref() as MultiMeshInstance3D
		if batch == null or batch.multimesh == null:
			continue
		live.append(held)
		if batch.is_inside_tree():
			batch.multimesh.visible_instance_count = shown(dial, batch, focus, zoom) if saving else -1
	room.set_meta(DialRanks.BATCHES, live)

## How many of `batch`'s pieces can show before the next count: its own, and the extras whose start lies under the largest t
## any of its pieces can have.
static func shown(dial: Dictionary, batch: MultiMeshInstance3D, focus: Vector3, zoom: float) -> int:
	var box: AABB = batch.global_transform * (batch.get_meta(DialRanks.FEET, AABB()) as AABB)
	var across := Vector2(maxf(absf(focus.x - box.position.x), absf(focus.x - box.end.x)),
		maxf(absf(focus.z - box.position.z), absf(focus.z - box.end.z)))
	var most: float = maxf(DistanceDial.t_of(dial, across.length() + DialLevels.SLACK), zoom)
	var starts: PackedFloat32Array = batch.get_meta(DialRanks.STARTS, PackedFloat32Array())
	return int(batch.get_meta(DialRanks.BASE, 0)) + starts.bsearch(most, true)
