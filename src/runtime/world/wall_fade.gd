class_name WallFade
extends RefCounted
## The walls faded for the camera of a MapWindow, moved out of MapWindow (R3 of docs/tasks/optimize/PLAN.md): the
## walls between the camera and the focus (update_walls()), only when what they depend on has changed and only in
## the rooms where a wall could fade; the bridge seen through over a swimmer and any room of a storey drawn over the
## body's room (update_bridge(), decks_over()), the covered bridge's roof taken off (update_cover()), and making a node
## see-through (fade_all()). It owns what the walls were last faded for, the rooms with a wall faded (`faded_rooms`, which go into the cache with their frame), and the bridge
## and the cover faded. The window owns the switch (`transparent_walls`).

## The window this belongs to: what it draws (`views`, `desired`, `pending`, `current`, the frame and storey), the
## cache, the budget, the plans and the other subsystems are the window's, reached through it.
var window: MapWindow

## The window's other subsystems this one works with, set once by MapWindow._init() (link_subsystems()) and let go of when
## the window is freed; the window is no longer the way to them (ARCH.14).
var reach_preload: ReachPreload
var roofing: WindowRoofs
var local_spaces: LocalSpaces

func _init(owner_window: MapWindow) -> void:
	window = owner_window

func unlink() -> void:
	keep_clear(AABB())
	reach_preload = null
	roofing = null
	local_spaces = null

var _faded_decks: Dictionary[int, int] = {}
var _uncovered: int = 0
var _tree_inside: int = 0
var _shared_for: Array[int] = []
var _sharing: Array[int] = []
var _trunk_inside: int = 0

var over_rooms: Dictionary[String, bool] = {}
var hidden_sight_rooms: Dictionary[String, bool] = {}
var _hidden_sight: Dictionary[int, String] = {}
var cut_rooms: Dictionary[String, float] = {}
var clear_volume := AABB()
var _cut_views: Dictionary[int, Vector2] = {}
var _cut_spaces: Dictionary[int, Array] = {}
var _cuts_for: Array = []
var _decks_for: Array = []
var _decks: Array[String] = []
const STAIR_REACH: float = 1.0
const STAIR_KEEP: float = 0.4
const STOREY_UNCUT: float = Palette.STOREY_UNCUT
const STOREY_CUT_MARGIN: float = 0.05

## While the camera moves, the walls are faded again (update_walls()) every FADE_GLIDE_FRAMES frames and only once
## it has moved past FADE_MOVE (units, the focus's too), FADE_TURN (radians) or FADE_ZOOM (a share of its size) since
## they were last; and at once for anything else of what they depend on, and once it has stopped, so that they
## settle exactly as if faded every frame. Every frame of a glide it was 2.15 ms of an iGPU's frame (0.68 standing).
const FADE_GLIDE_FRAMES: int = 2
const FADE_MOVE: float = 0.05
const FADE_TURN: float = 0.002
const FADE_ZOOM: float = 0.002
## However little it has moved, the walls are faded again at least every FADE_DRIFT_FRAMES frames while it moves.
const FADE_DRIFT_FRAMES: int = 10

## What the walls were last faded for: the camera, how it projects, the window's size, the focus
## and the see-through setting. Standing still, fading every wall of every built room again each
## frame cost 1.5-6 ms to reach the same answer, so the walls are looked at again only when one
## of these changes or a room is built.
var _fade_key: Array = []
## What of it moves as the camera glides: the camera's transform, the focus and the camera's size, as faded for, as
## seen the frame before, and the frame they were faded in (FADE_GLIDE_FRAMES).
var _fade_moving: Array = []
var _fade_seen: Array = []
var _fade_frame: int = 0
var _fade_focus := Vector3.ZERO
var _roofs_for: Array = []
var _spaces_for: Array[int] = []
var _stairs_for: Array[int] = []

## Counts the changes of `_fade_key`: a room whose Chamber.fade_pass matches has been looked at.
var _fade_pass: int = 0
var _late_seen: int = 0
var _late_pieces: int = 0
## The rooms built since the walls were last faded, to be looked at for the pass as it stands.
var _fade_fresh: Array[String] = []
## The rooms with a wall faded, by id, as the instance id of the view: these are put right even
## where the rest need not be looked at.
var faded_rooms: Dictionary[String, int] = {}
## The rooms a kit wall of the bake's is faded of (SideKitDraw.fade()), by how many: their lids fade too (WindowRoofs.walls_faded()).
var kit_faded_rooms: Dictionary = {}

var kit_fades: int = 0

func kit_walls_changed() -> void:
	kit_fades += 1

var _fade_planes: Array[Plane] = []
var _fade_eye := Vector3.ZERO
var _fade_forward := Vector3.FORWARD
var _fade_reach: float = INF
## The walls are faded again whatever moved (MapWindow.switch_frame(): another frame drawn).
func fade_again() -> void:
	_fade_key = []

func forget_covers() -> void:
	for id: int in _faded_decks:
		var deck := instance_from_id(id) as MapRoomView
		if deck != null:
			fade_all(deck, false)
			deck.set_meta("deck_faded", false)
	for id: int in _cut_views:
		var below := instance_from_id(id) as MapRoomView
		if below != null:
			apply_storey_cut(below, STOREY_UNCUT)
			below.set_meta("storey_cut", false)
	for id: int in _cut_spaces:
		var space := instance_from_id(id) as LocalSpaceRoot
		if space != null:
			apply_storey_cut(space, STOREY_UNCUT)
	_faded_decks = {}
	_uncovered = 0
	_tree_inside = 0
	_trunk_inside = 0
	clear_hidden_sight()
	over_rooms = {}
	cut_rooms = {}
	keep_clear(AABB())
	_cut_views = {}
	_cut_spaces = {}
	_cuts_for = []

## The rooms seen through over the body and the roof taken off, by instance (0 for no roof).
func covers() -> Array[int]:
	var found: Array[int] = []
	found.assign(_faded_decks.keys())
	found.append(_uncovered)
	return found

func release(view: MapRoomView) -> void:
	var vid: int = view.get_instance_id()
	var hidden_room: String = _hidden_sight.get(vid, "")
	if not hidden_room.is_empty():
		_hidden_sight.erase(vid)
		hidden_sight_rooms.erase(hidden_room)
	_faded_decks.erase(vid)
	_cut_views.erase(vid)
	_cuts_for = []
	if _tree_inside == view.get_instance_id():
		_tree_inside = 0
	if _trunk_inside == view.get_instance_id():
		_trunk_inside = 0
	var cover: Node3D = instance_from_id(_uncovered) as Node3D if _uncovered != 0 else null
	if cover != null and is_instance_valid(cover) and view.is_ancestor_of(cover):
		cover.visible = true
		_uncovered = 0

## Room `id` was built or woken: its walls are looked at for the pass as it stands, and `view`'s, where given and a wall
## of it stands faded, are put right whether or not they could fade now.
func look_again(id: String, view: MapRoomView = null) -> void:
	_fade_fresh.append(id)
	var woken: MapRoomView = window.views.get(id) as MapRoomView
	if woken != null and _faded_decks.has(woken.get_instance_id()):
		woken.set_meta("deck_faded", false)
	if view != null and view.any_wall_faded():
		faded_rooms[id] = view.get_instance_id()

func props_replaced(view: MapRoomView) -> void:
	view.remove_meta(WindowRoofs.SHELLS)
	if window.views.get(view.id) != view:
		return
	_roofs_for = []
	_fade_fresh.append(view.id)
	ask_again(view)

func _on_piece_came_late() -> void:
	_late_pieces += 1

func ask_again(view: MapRoomView) -> void:
	var vid: int = view.get_instance_id()
	if _faded_decks.has(vid):
		fade_all(view, true)
	if _cut_views.has(vid):
		_cut_views[vid] = Vector2(STOREY_UNCUT, -1.0)
		_cuts_for = []

## How far from a room's middle anything of it can reach: its corners and its tallest walls, for
## telling whether it is on screen; and its walls' measuring points, for how near it is.
const ROOM_REACH: float = 13.0
const WALL_POINTS_REACH: float = 8.2

## Fades the walls between the camera and the focus (Chamber.update_wall_visibility), takes off
## the lids in the way and names the prop under the mouse.
##
## Walls are looked at only when something they depend on has changed, and then only in the
## rooms where a wall could fade: on screen, and near enough for a wall to fill the share of the
## screen a fading one must. That leaves nothing to do in first person, where the walls are kept
## solid, or in the whole-map view, where every wall is far too small, once any wall still faded
## has been put back. While the camera glides they are looked at every FADE_GLIDE_FRAMES frames (moved_past()), and
## once it stops for exactly where it stopped; the lids, the window's and the miniatures', along with them.
func update_walls(camera: Camera3D, focus: Vector3) -> void:
	window.budget.open(MapWindow.WALLS)
	fade_walls(camera, focus)
	window.budget.close()

## The camera and the focus the walls were last faded for (fade_walls()): what SideDraw fades the bake's kit walls by (SideKitDraw.fade()).
var last_camera: Camera3D = null
var last_focus := Vector3.ZERO

func fade_walls(camera: Camera3D, focus: Vector3) -> void:
	last_camera = camera
	last_focus = focus
	var key: Array = [camera, camera.projection, camera.fov, camera.keep_aspect, camera.get_viewport().get_visible_rect().size,
		window.transparent_walls]
	var moving: Array = [camera.get_camera_transform(), focus, camera.size]
	var frame: int = Engine.get_process_frames()
	# Stopped: as it was the frame before. Faded then for exactly where it stopped, whatever was skipped on the way.
	var stopped: bool = moving == _fade_seen
	if not stopped:
		reach_preload.camera_moved()
	_fade_seen = moving
	var changed: bool = key != _fade_key or _fade_moving.is_empty()
	if not changed and moving != _fade_moving:
		var since: int = frame - _fade_frame
		changed = stopped or (since >= FADE_GLIDE_FRAMES and (since >= FADE_DRIFT_FRAMES or moved_past(moving)))
	if changed:
		_fade_key = key
		_fade_moving = moving
		_fade_frame = frame
		_fade_focus = focus
		_fade_pass += 1
		_fade_planes = camera.get_frustum()
		var eye: Transform3D = camera.get_camera_transform()
		_fade_eye = eye.origin
		_fade_forward = -eye.basis.z.normalized()
		_fade_reach = fade_reach(camera)
	var drawn: Dictionary[String, MapRoomView] = window.views
	if _late_seen != _late_pieces:
		_late_seen = _late_pieces
		for id: String in drawn:
			if drawn[id].fade_pass < 0:
				_fade_fresh.append(id)
	if changed:
		_fade_fresh.clear()
		for id: String in drawn:
			fade_room(id, drawn[id], camera, focus)
		for id: String in faded_rooms.keys():
			if not drawn.has(id) or drawn[id].get_instance_id() != faded_rooms[id]:
				faded_rooms.erase(id)
	elif not _fade_fresh.is_empty():
		# Only the rooms built since: the rest were looked at for this pass.
		for id: String in _fade_fresh:
			if drawn.has(id):
				fade_room(id, drawn[id], camera, focus)
		_fade_fresh.clear()
	update_bridge()
	var before_sight: Array[String] = hidden_sight_list()
	update_foreground_sight(camera, focus)
	if before_sight != hidden_sight_list():
		_cuts_for = []
		_stairs_for = []
		_roofs_for = []
		_spaces_for = []
	update_storey_cuts()
	var standing: Array[Node] = camera.get_tree().get_nodes_in_group(MapRoof.STANDING_HOUSE)
	var lids_for := [_fade_pass, window.current, roofing.roof_changes, kit_fades, roofing.roofs.size(), over_rooms.hash(), standing.hash()]
	window.budget.open(MapWindow.WALLS_LIDS)
	if lids_for != _roofs_for:
		_roofs_for = lids_for
		roofing.faded_rooms = faded_rooms
		roofing.kit_faded_rooms = kit_faded_rooms
		roofing.over_rooms = over_rooms
		roofing.update_roofs(camera, focus)
	update_cover()
	update_tree()
	share_tree()
	update_trunk()
	var spaces_for: Array[int] = [_fade_pass, window.current.hash(), over_rooms.hash()]
	var holding: bool = false
	for root: LocalSpaceRoot in local_spaces.space_roots.values():
		spaces_for.append(root.get_instance_id())
		spaces_for.append_array(root.lids_key())
		spaces_for.append(root.body_room.hash())
		holding = holding or root.cap_faded
	if holding or spaces_for != _spaces_for:
		_spaces_for = spaces_for
		for root: LocalSpaceRoot in local_spaces.space_roots.values():
			root.update_lids(camera, focus, window.transparent_walls, window.current, over_rooms)
	window.budget.close()
	window.budget.open(MapWindow.WALLS_SURROUND)
	window.surround.update_view(camera, focus, window.transparent_walls)
	window.chimney_shaft.see_past(camera, focus, window.transparent_walls)
	var stairs_for: Array[int] = [_fade_pass, window.current.hash(), window.views_serial, _late_pieces]
	if stairs_for != _stairs_for:
		_stairs_for = stairs_for
		see_past_stairs(camera, focus, window.transparent_walls, window.current)
	window.budget.close()
	window.budget.open(MapWindow.WALLS_TOOLTIP)
	window.tooltip.update(camera, window.views, window.catalogue, window.overlay, window.extra_tooltip_targets)
	window.budget.close()

func is_hidden_by_sight(room_id: String) -> bool:
	return hidden_sight_rooms.has(room_id)

func shown_sight_rooms(seen: Array[String]) -> Array[String]:
	if hidden_sight_rooms.is_empty():
		return seen
	return seen.filter(func(id: String) -> bool: return not hidden_sight_rooms.has(id))

func hidden_sight_list() -> Array[String]:
	var found: Array[String] = []
	found.assign(hidden_sight_rooms.keys())
	found.sort()
	return found

func shown_sight_storeys(layout: MapLayout, seen: Array[String], storeys: Array[int]) -> Array[int]:
	if hidden_sight_rooms.is_empty() or layout == null:
		return storeys
	var active: Dictionary[int, bool] = {}
	for id: String in shown_sight_rooms(seen):
		if layout.room_table.has(id):
			active[layout.storey_of(id)] = true
	var kept: Array[int] = []
	for storey: int in storeys:
		if active.has(storey):
			kept.append(storey)
	return kept

func restore_hidden_sight(vid: int) -> void:
	var room_id: String = _hidden_sight.get(vid, "")
	if room_id.is_empty():
		return
	var view := instance_from_id(vid) as MapRoomView
	if view == null or not is_instance_valid(view) or window.views.get(room_id) != view:
		_hidden_sight.erase(vid)
		return
	if not view.is_inside_tree() or not window.visible or not window.details_shown:
		return
	_hidden_sight.erase(vid)
	if local_spaces != null and local_spaces.under_shell(room_id):
		return
	view.visible = true

func clear_hidden_sight() -> void:
	for vid: int in _hidden_sight.keys():
		var room_id: String = _hidden_sight.get(vid, "")
		var view := instance_from_id(vid) as MapRoomView
		if view != null and is_instance_valid(view) and window.views.get(room_id) == view and view.is_inside_tree():
			if window.details_shown and (local_spaces == null or not local_spaces.under_shell(room_id)):
				view.visible = true
	_hidden_sight = {}
	hidden_sight_rooms = {}

func update_foreground_sight(camera: Camera3D, focus: Vector3) -> void:
	var next_hidden: Dictionary[String, bool] = {}
	var wanted: Dictionary[int, String] = {}
	var catalogue: MapCatalogue = window.catalogue
	var active: bool = window.transparent_walls and window.view_regime() == ViewRegime.MAP and catalogue != null
	if active and not window.current.is_empty() and not window.sight_rooms.is_empty() and catalogue.layout.room_table.has(window.current):
		for id: String in foreground_upper_sight(catalogue.layout, window.views, window.current, window.sight_rooms, camera, focus, hidden_sight_rooms, window, over_rooms, TileStore.kept_on(catalogue)):
			next_hidden[id] = true
			var view: MapRoomView = window.views.get(id) as MapRoomView
			if view != null and view.is_inside_tree():
				wanted[view.get_instance_id()] = id
	hidden_sight_rooms = next_hidden
	for vid: int in _hidden_sight.keys():
		if not wanted.has(vid):
			restore_hidden_sight(vid)
	for vid: int in wanted:
		var view := instance_from_id(vid) as MapRoomView
		if view != null and is_instance_valid(view) and window.views.get(wanted[vid]) == view:
			view.visible = false
			_hidden_sight[vid] = wanted[vid]

static func room_stand_height(layout: MapLayout, id: String) -> float:
	if layout.ground != null:
		return layout.ground.stand_height(id)
	return float(layout.storey_of(id)) * Grid.LEVEL_HEIGHT

static func foreground_upper_sight(layout: MapLayout, views: Dictionary, current: String, seen: Array[String],
		camera: Camera3D, focus: Vector3, already_hidden: Dictionary = {}, owner_window: MapWindow = null, over: Dictionary = {}, shells: TileStore = null) -> Array[String]:
	var found: Array[String] = []
	if shells == null:
		return found
	var frame: StringName = layout.frame_of(current)
	var here_height: float = room_stand_height(layout, current)
	for id: String in seen:
		if id == current or over.has(id) or not shells.owns(id) or not layout.room_table.has(id):
			continue
		if layout.frame_of(id) != frame or room_stand_height(layout, id) <= here_height + Grid.LEVEL_HEIGHT * 0.5 or layout.model_floor(id):
			continue
		var pos: Vector3
		var view: MapRoomView = views.get(id) as MapRoomView
		if view != null and view.is_inside_tree():
			pos = view.global_position
		elif owner_window != null and owner_window.is_inside_tree():
			pos = (owner_window.global_transform * owner_window.placement(id)).origin
		else:
			continue
		var rect: Rect2 = layout.rect_of(id)
		var size := Vector3(rect.size.x * Grid.SIZE, Grid.LEVEL_HEIGHT, rect.size.y * Grid.SIZE)
		var box := AABB(pos - Vector3(size.x * 0.5, 0.0, size.z * 0.5), size)
		var margin: float = SightCone.Upper.EXIT_MARGIN if already_hidden.has(id) else SightCone.Upper.ENTER_MARGIN
		if foreground_upper_box(box, camera, focus, margin):
			found.append(id)
	return found

static func foreground_upper_box(box: AABB, camera: Camera3D, focus: Vector3, margin: float = SightCone.Upper.ENTER_MARGIN) -> bool:
	var eye: Vector3 = camera.get_camera_transform().origin
	if eye.distance_to(focus) <= 0.001:
		return false
	var grown: AABB = box.grow(margin)
	var targets: Array[Vector3] = [
		focus - Vector3(0.0, 0.65, 0.0),
		focus,
		focus + Vector3(0.0, 0.9, 0.0),
	]
	for target: Vector3 in targets:
		if segment_hits_box(eye, target, grown):
			return true
	return false

static func segment_hits_box(start: Vector3, finish: Vector3, box: AABB) -> bool:
	var tmin: float = 0.0
	var tmax: float = 1.0
	var delta: Vector3 = finish - start
	for axis: int in range(3):
		var lo: float = box.position[axis]
		var hi: float = box.end[axis]
		var d: float = delta[axis]
		if absf(d) < 1e-6:
			if start[axis] < lo or start[axis] > hi:
				return false
		else:
			var t1: float = (lo - start[axis]) / d
			var t2: float = (hi - start[axis]) / d
			if t1 > t2:
				var tmp: float = t1
				t1 = t2
				t2 = tmp
			tmin = maxf(tmin, t1)
			tmax = minf(tmax, t2)
			if tmin > tmax:
				return false
	return tmax > 0.0 and tmin < 1.0

static func see_past_stairs(camera: Camera3D, focus: Vector3, see_through: bool, current: String = "") -> void:
	var view: Transform3D = camera.get_camera_transform()
	var aside: Vector3 = view.basis.x.normalized() * STAIR_KEEP
	var slack: Array[Vector3] = [aside, -aside, Vector3.UP * STAIR_KEEP, Vector3.DOWN * STAIR_KEEP]
	for node: Node in camera.get_tree().get_nodes_in_group(PieceSurfaces.STAIR_MODELS):
		if not node is MeshInstance3D:
			continue
		var stair: MeshInstance3D = node
		var standing_on: bool = not current.is_empty() and stair.has_meta(&"floor_of") and current in (stair.get_meta(&"floor_of") as Array)
		var in_way: bool = see_through and not standing_on and stair.mesh != null and stair.is_visible_in_tree()
		if in_way:
			var points: Array[Vector3] = [focus]
			if stair.has_meta(PieceSurfaces.IN_WAY):
				for shift: Vector3 in slack:
					points.append(focus + shift)
			in_way = stair_covers(stair, view.origin, points)
		fade_stair(stair, in_way)

static func stair_covers(stair: MeshInstance3D, eye: Vector3, points: Array[Vector3]) -> bool:
	var box: AABB = (stair.global_transform * stair.mesh.get_aabb()).grow(STAIR_REACH)
	for point: Vector3 in points:
		if box.intersects_segment(eye, point) != null and SightCone.Model.covers_figure([stair], eye, point):
			return true
	return false

static func fade_stair(stair: MeshInstance3D, faded: bool) -> void:
	PieceSurfaces.fade(stair, PieceSurfaces.IN_WAY, faded)

func look_from(planes: Array[Plane], reach: float) -> void:
	_fade_planes = planes
	_fade_reach = reach

func fade_reach(camera: Camera3D) -> float:
	if not window.transparent_walls:
		return 0.0
	var screen: Vector2 = camera.get_viewport().get_visible_rect().size
	var aspect: float = screen.x / maxf(1.0, screen.y)
	var tall: float = SightCone.Wall.HEIGHT
	match camera.projection:
		Camera3D.PROJECTION_ORTHOGONAL:
			return INF if tall * maxf(1.0, aspect) / maxf(camera.size, 0.001) > SightCone.Wall.SCREEN_SHARE else 0.0
		Camera3D.PROJECTION_PERSPECTIVE:
			var upright: float = tan(deg_to_rad(camera.fov) * 0.5)
			if camera.keep_aspect == Camera3D.KEEP_WIDTH:
				upright /= maxf(aspect, 0.001)
			var corner: float = upright * sqrt(1.0 + aspect * aspect)
			return tall * 2.0 * (2.0 + corner) / (2.0 * maxf(upright, 0.001) * SightCone.Wall.SCREEN_SHARE) + tall
	return INF

func crowned_rooms() -> Dictionary[String, bool]:
	var none: Dictionary[String, bool] = {}
	return roofing.crowned_rooms() if roofing != null else none

## Looks at one room's walls for the fade pass, unless it has been (update_walls()).
func fade_room(id: String, view: MapRoomView, camera: Camera3D, focus: Vector3) -> void:
	if view.fade_pass == _fade_pass:
		return
	if view.fade_pass < 0:
		ask_again(view)
		if not view.piece_came_late.is_connected(_on_piece_came_late):
			view.piece_came_late.connect(_on_piece_came_late)
	view.fade_pass = _fade_pass
	var was_faded: bool = faded_rooms.get(id, 0) == view.get_instance_id()
	if not was_faded and not may_fade(view):
		return
	view.transparent_walls = window.transparent_walls
	view.update_wall_visibility(camera, focus)
	if view.any_wall_faded():
		faded_rooms[id] = view.get_instance_id()
	elif was_faded:
		faded_rooms.erase(id)

## Whether the camera or the focus has moved past FADE_MOVE, FADE_TURN or FADE_ZOOM since the walls were faded.
func moved_past(moving: Array) -> bool:
	var eye: Transform3D = moving[0]
	var was: Transform3D = _fade_moving[0]
	if eye.origin.distance_to(was.origin) > FADE_MOVE or (moving[1] as Vector3).distance_to(_fade_moving[1]) > FADE_MOVE:
		return true
	if absf(float(moving[2]) - float(_fade_moving[2])) > FADE_ZOOM * maxf(float(_fade_moving[2]), 1.0):
		return true
	return eye.basis.get_rotation_quaternion().angle_to(was.basis.get_rotation_quaternion()) > FADE_TURN

## Whether any wall of this room could be faded from where the camera is: whether the room is on
## screen at all, and near enough (fade_reach()); and for a room square to the world, whether it stands
## across the way from the camera to the focus, along x or along z: a wall fades only where its plane
## parts the two (Chamber.update_wall_visibility()), and each of its walls runs along one of them.
func may_fade(view: MapRoomView) -> bool:
	if _fade_reach <= 0.0:
		return false
	var middle: Vector3 = view.global_position + Vector3.UP * (SightCone.Wall.HEIGHT * 0.5)
	var turn: Basis = view.global_transform.basis
	var stretch: float = maxf(turn.x.length(), turn.z.length())
	var reach: float = ROOM_REACH * stretch
	if absf(turn.x.z) < 0.001 or absf(turn.x.x) < 0.001:
		if (middle.x < minf(_fade_eye.x, _fade_focus.x) - reach or middle.x > maxf(_fade_eye.x, _fade_focus.x) + reach) \
				and (middle.z < minf(_fade_eye.z, _fade_focus.z) - reach or middle.z > maxf(_fade_eye.z, _fade_focus.z) + reach):
			return false
	for plane: Plane in _fade_planes:
		if plane.distance_to(middle) > reach:
			return false
	return _fade_reach == INF or (middle - _fade_eye).dot(_fade_forward) - WALL_POINTS_REACH * stretch < _fade_reach

func update_bridge() -> void:
	var wanted: Array[int] = []
	var next_over: Dictionary[String, bool] = {}
	var catalogue: MapCatalogue = window.catalogue
	var from_outside: bool = window.view_regime() != ViewRegime.EYES
	if from_outside and catalogue != null and not window.current.is_empty() and catalogue.layout.room_table.has(window.current):
		for id: String in decks_now(catalogue.layout):
			next_over[id] = true
			var view: MapRoomView = window.views.get(id) as MapRoomView
			if view != null:
				wanted.append(view.get_instance_id())
	over_rooms = next_over
	var faded_now: Array[int] = []
	faded_now.assign(_faded_decks.keys())
	var settled: bool = wanted == faded_now
	for id: int in wanted:
		var view: MapRoomView = instance_from_id(id) as MapRoomView
		settled = settled and view != null and bool(view.get_meta("deck_faded", false)) and _faded_decks[id] == view.rung
	if settled:
		return
	for id: int in _faded_decks:
		var faded: MapRoomView = instance_from_id(id) as MapRoomView
		if faded != null and is_instance_valid(faded) and not id in wanted:
			fade_all(faded, false)
			faded.set_meta("deck_faded", false)
	_faded_decks = {}
	for id: int in wanted:
		var view: MapRoomView = instance_from_id(id) as MapRoomView
		fade_all(view, true)
		view.set_meta("deck_faded", true)
		_faded_decks[id] = view.rung

func decks_now(layout: MapLayout) -> Array[String]:
	var seen: Array = [layout.get_instance_id(), layout.version, layout.places.version, window.current, window.sight_rooms]
	if seen != _decks_for:
		_decks_for = seen.duplicate(true)
		_decks = decks_over(layout, window.current, window.shown_storey(window.current), window.sight_rooms)
	return _decks

func update_storey_cuts() -> void:
	var catalogue: MapCatalogue = window.catalogue
	var seen: Array = [window.views_serial, window.global_position]
	if catalogue != null:
		seen.append_array([catalogue.layout.get_instance_id(), catalogue.layout.version, catalogue.layout.places.version])
	if seen != _cuts_for:
		_cuts_for = seen
		cut_views(catalogue)
	cut_spaces()
	keep_clear(room_volume(catalogue, window.views, window.current, cut_rooms))

func keep_clear(volume: AABB) -> void:
	if volume == clear_volume:
		return
	clear_volume = volume
	RenderingServer.global_shader_parameter_set("storey_room",
		Vector4(volume.position.x, volume.position.z, volume.end.x, volume.end.z))
	RenderingServer.global_shader_parameter_set("storey_floor", volume.position.y)

static func room_volume(catalogue: MapCatalogue, views: Dictionary, current: String, cuts: Dictionary[String, float]) -> AABB:
	var view := views.get(current) as MapRoomView
	if catalogue == null or view == null or not view.is_inside_tree() or not BakedRooms.indoor(catalogue, current):
		return AABB()
	var layout: MapLayout = catalogue.layout
	var rect: Rect2 = layout.rect_of(current)
	for id: String in cuts:
		if layout.storey_of(id) < layout.storey_of(current) and layout.frame_of(id) == layout.frame_of(current) \
				and layout.rect_of(id).intersects(rect):
			var size := Vector3(rect.size.x * Grid.SIZE, STOREY_UNCUT, rect.size.y * Grid.SIZE)
			return AABB(view.global_position - Vector3(size.x * 0.5, STOREY_CUT_MARGIN, size.z * 0.5), size)
	return AABB()

func cut_views(catalogue: MapCatalogue) -> void:
	var cuts: Dictionary[String, float] = {}
	if catalogue != null:
		cuts = storey_cuts(catalogue.layout, window.views)
	cut_rooms = cuts
	var wanted: Dictionary[int, Vector2] = {}
	for id: String in cuts:
		var view: MapRoomView = window.views.get(id) as MapRoomView
		if view != null and view.is_inside_tree():
			wanted[view.get_instance_id()] = Vector2(cuts[id], float(view.rung))
	for vid: int in _cut_views.keys():
		if not wanted.has(vid):
			var old: MapRoomView = instance_from_id(vid) as MapRoomView
			if old != null and is_instance_valid(old):
				apply_storey_cut(old, STOREY_UNCUT)
				old.set_meta("storey_cut", false)
			_cut_views.erase(vid)
	for vid: int in wanted:
		var state: Vector2 = wanted[vid]
		if _cut_views.has(vid) and _cut_views[vid].is_equal_approx(state):
			continue
		var view: MapRoomView = instance_from_id(vid) as MapRoomView
		if view != null and is_instance_valid(view):
			apply_storey_cut(view, state.x)
			view.set_meta("storey_cut", true)
			_cut_views[vid] = state

func cut_spaces() -> void:
	var cuts: Dictionary[String, float] = cut_rooms
	var wanted_spaces: Dictionary[int, float] = {}
	if local_spaces != null and not cuts.is_empty():
		for root: LocalSpaceRoot in local_spaces.space_roots.values():
			if is_instance_valid(root) and cuts.has(root.outside_room()):
				wanted_spaces[root.get_instance_id()] = cuts[root.outside_room()]
	for sid: int in _cut_spaces.keys():
		if not wanted_spaces.has(sid):
			var old_space: LocalSpaceRoot = instance_from_id(sid) as LocalSpaceRoot
			if old_space != null and is_instance_valid(old_space):
				apply_storey_cut(old_space, STOREY_UNCUT)
			_cut_spaces.erase(sid)
	for sid: int in wanted_spaces:
		var cut_y: float = wanted_spaces[sid]
		var root: LocalSpaceRoot = instance_from_id(sid) as LocalSpaceRoot
		if root == null or not is_instance_valid(root):
			continue
		var state: Array = [cut_y, root.lids_key()]
		if _cut_spaces.get(sid) != state:
			apply_storey_cut(root, cut_y)
			_cut_spaces[sid] = state

static func storey_cuts(layout: MapLayout, views: Dictionary) -> Dictionary[String, float]:
	var cuts: Dictionary[String, float] = {}
	if layout == null or views.size() <= 1:
		return cuts
	var low_z: int = 0
	var high_z: int = 0
	var first: bool = true
	for id: String in views:
		if not layout.room_table.has(id):
			continue
		var z: int = layout.storey_of(id)
		if first:
			low_z = z
			high_z = z
			first = false
		else:
			low_z = mini(low_z, z)
			high_z = maxi(high_z, z)
	if first or low_z == high_z:
		return cuts
	for id: String in views:
		if not layout.room_table.has(id):
			continue
		var z: int = layout.storey_of(id)
		if z >= high_z:
			continue
		var frame: StringName = layout.frame_of(id)
		var rect: Rect2 = layout.rect_of(id)
		var lowest: float = STOREY_UNCUT
		for upper_z: int in range(z + 1, high_z + 1):
			for other: String in layout.taken_by(rect, frame, upper_z, [id]):
				var upper: MapRoomView = views.get(other) as MapRoomView
				if upper != null and upper.is_inside_tree() and upper.visible:
					lowest = minf(lowest, upper.global_position.y - STOREY_CUT_MARGIN)
		if lowest < STOREY_UNCUT:
			cuts[id] = lowest
	return cuts

static func is_cut_applied(piece: MeshInstance3D, cut_y: float) -> bool:
	return PieceSurfaces.claims(piece, PieceSurfaces.CUT_AT, cut_y)

static func pieces_under(node: Node) -> Array[GeometryInstance3D]:
	var found: Array[GeometryInstance3D] = []
	var waiting: Array[Node] = node.get_children()
	while not waiting.is_empty():
		var child: Node = waiting.pop_back()
		if child is EntityView:
			continue
		if child is GeometryInstance3D:
			found.append(child as GeometryInstance3D)
		waiting.append_array(child.get_children())
	return found

static func apply_storey_cut(node: Node, cut_y: float) -> void:
	var active: bool = cut_y < STOREY_UNCUT * 0.5
	for child: GeometryInstance3D in pieces_under(node):
		var piece := child as MeshInstance3D
		if piece == null:
			continue
		var above: bool = active and piece.mesh != null and (piece.global_transform * piece.get_aabb()).end.y > cut_y
		PieceSurfaces.claim(piece, PieceSurfaces.CUT_AT, cut_y if above else null)

static func decks_over(layout: MapLayout, id: String, shown: int, seen: Array[String] = []) -> Array[String]:
	var found: Array[String] = []
	var deck: String = layout.ground.deck_over(id)
	if not deck.is_empty():
		found.append(deck)
	var frame: StringName = layout.frame_of(id)
	for storey: int in range(layout.storey_of(id) + 1, shown + 1):
		for other: String in layout.taken_by(layout.rect_of(id), frame, storey, found + [id]):
			found.append(other)
	var rect: Rect2 = layout.rect_of(id).grow(-MapLayout.RECT_EPSILON)
	for other: String in seen:
		if other not in found and layout.frame_of(other) == frame and layout.storey_of(other) > layout.storey_of(id) and layout.rect_of(other).intersects(rect):
			found.append(other)
	return found

## Takes the roof off a covered bridge (ObjectBridges.build_bridge_cover()) while the character is on it, as a lid
## comes off over the room it roofs (update_roofs()), and puts it back once they are off it: from above, the roof
## hid the deck and whoever stood on it. In first person (`eyes`) it stays on, overhead. Looked for only among the
## room's bridge props (MapProps names a prop's holder by its kind), a handful of nodes.
func update_cover() -> void:
	var view: MapRoomView = window.views.get(window.current) as MapRoomView if window.view_regime() != ViewRegime.EYES else null
	var holder: Node = view.get_node_or_null("Props/bridge") if view != null else null
	var roof: Node3D = holder.find_child(ObjectBridges.COVER_NODE, true, false) as Node3D if holder != null else null
	# An open watch platform's roof on its corner posts comes off the same way (WatchPlatform).
	if roof == null:
		roof = WatchPlatform.roof_of(view)
	var before: Node3D = instance_from_id(_uncovered) as Node3D if _uncovered != 0 else null
	if before == roof:
		return
	if before != null and is_instance_valid(before):
		before.visible = true
	_uncovered = roof.get_instance_id() if roof != null else 0
	if roof != null:
		roof.visible = false

func update_trunk() -> void:
	var drawer: String = TrunkOutside.drawer_of(window.catalogue, window.current)
	var view: MapRoomView = window.views.get(drawer) as MapRoomView if not drawer.is_empty() else null
	var now: int = view.get_instance_id() if view != null and view.has_node(TrunkOutside.NODE) else 0
	if now == _trunk_inside:
		return
	var before: MapRoomView = instance_from_id(_trunk_inside) as MapRoomView if _trunk_inside != 0 else null
	if before != null and is_instance_valid(before):
		TrunkOutside.show_up(before, false)
	_trunk_inside = now
	if now != 0:
		TrunkOutside.show_up(view, true)

func update_tree() -> void:
	var view: MapRoomView = window.views.get(window.current) as MapRoomView
	var now: int = view.get_instance_id() if view != null and view.has_node(RoomTrees.MODEL_NODE) else 0
	if now == _tree_inside:
		return
	var before: MapRoomView = instance_from_id(_tree_inside) as MapRoomView if _tree_inside != 0 else null
	if before != null and is_instance_valid(before):
		RoomTrees.show_up(before, false)
	_tree_inside = now
	if now != 0:
		RoomTrees.show_up(view, true)

func share_tree() -> void:
	var view: MapRoomView = window.views.get(window.current) as MapRoomView
	var shared_for: Array[int] = [window.views_serial, view.get_instance_id() if view != null else 0]
	if shared_for == _shared_for:
		return
	_shared_for = shared_for
	for id: int in _sharing:
		var before := instance_from_id(id) as MapRoomView
		if before != null and is_instance_valid(before):
			RoomTrees.share(before, false)
	_sharing.clear()
	if view == null:
		return
	for below: MapRoomView in RoomTrees.views_below(view, window.catalogue, window.views):
		RoomTrees.share(below, true)
		_sharing.append(below.get_instance_id())

## How much of a bridge's deck shows while the character is in the river under it (update_bridge()): enough
## to tell there is a bridge overhead, and little enough that whoever is under it reads through it from
## above. At a faded wall's Palette.FADE_OPACITY, with its shadow on the water, the swimmer under the
## Nen-i-Sul bridge was "barely visible"; at 0.08 the bridge itself all but vanished. With the deck 5 over the
## river (the bake's BRIDGE_CLEARANCE, bake/land/settle.py), the user chose 17% after captures at 8, 25, 45 and 70 ("Actually, go for 17", 2026-09-30).
const DECK_OPACITY: float = 0.17

## Makes everything drawn under `node` see-through at `opacity`, or solid again as it was: what is drawn
## through the palette or a plain material. A shader of its own -- a flame, water -- is left as it is. What is
## seen through casts no shadow while it is, and its own casting comes back with its materials: the deck's
## shadow lay on the water under it and on everyone in it. A bridge's abutments (BridgeAbutment) stay solid.
static func fade_all(node: Node, on: bool, opacity: float = DECK_OPACITY) -> void:
	for piece: GeometryInstance3D in pieces_under(node):
		if not on:
			PieceSurfaces.claim(piece, PieceSurfaces.DECK, null)
		elif piece.name != BridgeAbutment.NODE_NAME and PieceSurfaces.opens_over_head(piece):
			PieceSurfaces.claim(piece, PieceSurfaces.DECK, opacity)

## The frame is being put away (MapWindow.hide_frame()): the rooms with a wall faded go into `state`.
func stash(state: FrameState) -> void:
	state.faded = faded_rooms

## The frame is shown again (MapWindow.show_frame()): its faded rooms are put right when it is drawn.
func restore(state: FrameState) -> void:
	faded_rooms = state.faded
