class_name DialFollow
extends RefCounted

var levels_wanted: bool = true
var _numbers: Dictionary = {}
var _focus_sent := Vector3(INF, INF, INF)
var _zoom_sent: float = -1.0
var _square_sent := Rect2()
var _framed: Array = []
var _held: Array = []

static func label_reaches(dial: Dictionary, size: float) -> Dictionary:
	var found: Dictionary = {}
	for kind: StringName in LabelKinds.ORDER:
		found[kind] = DistanceDial.label_reach(dial, kind, size)
	return found

static func window_square(window: MapWindow) -> Rect2:
	var all := Rect2(-1.0e9, -1.0e9, 2.0e9, 2.0e9)
	if window == null or window.catalogue == null or not window.catalogue.room_table.has(window.current):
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
		_framed = []
	if not focus.is_equal_approx(_focus_sent):
		_focus_sent = focus
		window.dial_table.focus = focus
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
		window.dial_table.zoom = zoom
		RenderingServer.global_shader_parameter_set("dial_zoom", zoom)
	var square: Rect2 = window_square(window)
	if square != _square_sent:
		_square_sent = square
		RenderingServer.global_shader_parameter_set("dial_window", Vector4(square.position.x, square.position.y, square.end.x, square.end.y))
	if window != null and window.is_inside_tree():
		DrawReach.follow_window(window.get_tree(), square)
		window.dial_table.follow(dial, focus, DialLevels.band_of(zoom), levels_wanted and levels_on(dial, first_person), window.global_transform)

static func arrive(window: MapWindow, room: MapRoomView) -> void:
	LabelKinds.held_changed()
	if room.dial != null:
		window.dial_table.add(room.dial)

static func levels_on(dial: Dictionary, first_person: bool) -> bool:
	return not first_person and DistanceDial.on(dial) and DistanceDial.saving(dial)

static func held_rule(dial: Dictionary, focus: Vector3, zoom: float) -> Callable:
	return func(point: Vector3, pixels: float) -> float:
		return DistanceDial.held(dial, DistanceDial.t_at(dial, point, focus, zoom), pixels)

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

static func hold_thinned(window: MapWindow, dial: Dictionary, focus: Vector3, zoom: float) -> void:
	if window == null:
		return
	var t_of: Callable = func(point: Vector3) -> float: return DistanceDial.t_at(dial, point, focus, zoom)
	for view: Variant in window.views.values():
		if is_instance_valid(view) and (view as Node).has_meta(DialRanks.THINNED):
			DialRanks.size_thinned(view as Node3D, dial, t_of)

static func holds_here(window: MapWindow) -> bool:
	if window == null or window.catalogue == null:
		return false
	var room := window.views.get(window.current) as MapRoomView
	return room != null and DialRanks.on_dial(room, window.catalogue)

static func shown(dial: Dictionary, batch: MultiMeshInstance3D, focus: Vector3, zoom: float) -> int:
	var box: AABB = batch.global_transform * (batch.get_meta(DialRanks.FEET, AABB()) as AABB)
	var across := Vector2(maxf(absf(focus.x - box.position.x), absf(focus.x - box.end.x)),
		maxf(absf(focus.z - box.position.z), absf(focus.z - box.end.z)))
	var most: float = maxf(DistanceDial.t_of(dial, across.length() + DialLevels.SLACK), zoom)
	var starts: PackedFloat32Array = batch.get_meta(DialRanks.STARTS, PackedFloat32Array())
	return int(batch.get_meta(DialRanks.BASE, 0)) + starts.bsearch(most, true)
