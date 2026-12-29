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
var cut_rooms: Dictionary[String, float] = {}
var clear_volume := AABB()
var _cut_views: Dictionary[int, Vector2] = {}
var _cut_spaces: Dictionary[int, float] = {}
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
	_faded_decks = {}
	_uncovered = 0
	_tree_inside = 0
	_trunk_inside = 0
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
	_faded_decks.erase(view.get_instance_id())
	_cut_views.erase(view.get_instance_id())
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
	if _late_seen != Chamber.late_pieces:
		_late_seen = Chamber.late_pieces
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
		for lid: MapRoof in root.roofs.values():
			spaces_for.append(lid.get_instance_id())
		spaces_for.append(root.icon.get_instance_id() if root.icon != null else 0)
		spaces_for.append(root.cap.get_instance_id() if root.cap != null else 0)
		spaces_for.append(root.shell.get_instance_id() if root.shell != null else 0)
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
	var stairs_for: Array[int] = [_fade_pass, window.current.hash(), window.views_serial, Chamber.late_pieces]
	if stairs_for != _stairs_for:
		_stairs_for = stairs_for
		see_past_stairs(camera, focus, window.transparent_walls)
	window.budget.close()
	window.budget.open(MapWindow.WALLS_TOOLTIP)
	window.tooltip.update(camera, window.views, window.catalogue, window.overlay, window.extra_tooltip_targets)
	window.budget.close()

static func see_past_stairs(camera: Camera3D, focus: Vector3, see_through: bool) -> void:
	var view: Transform3D = camera.get_camera_transform()
	var aside: Vector3 = view.basis.x.normalized() * STAIR_KEEP
	var slack: Array[Vector3] = [aside, -aside, Vector3.UP * STAIR_KEEP, Vector3.DOWN * STAIR_KEEP]
	for node: Node in camera.get_tree().get_nodes_in_group(RoomWaysBuilder.STAIR_MODELS):
		if not node is MeshInstance3D:
			continue
		var stair: MeshInstance3D = node
		var in_way: bool = see_through and stair.mesh != null and stair.is_visible_in_tree()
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
	if faded:
		PieceSurfaces.claim(stair, PieceSurfaces.IN_WAY, true)
	elif stair.has_meta(PieceSurfaces.IN_WAY):
		PieceSurfaces.claim(stair, PieceSurfaces.IN_WAY, null)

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
	view.fade_pass = _fade_pass
	var was_faded: bool = faded_rooms.get(id, 0) == view.get_instance_id()
	if not was_faded and not may_fade(view):
		return
	view.transparent_walls = window.transparent_walls
	view.update_wall_visibility(camera, focus)
	var vid: int = view.get_instance_id()
	if _cut_views.has(vid):
		_cut_views[vid] = Vector2(STOREY_UNCUT, -1.0)
		_cuts_for = []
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
	var seen: Array = [layout.get_instance_id(), layout.version, layout.places.version, window.current]
	if seen != _decks_for:
		_decks_for = seen
		_decks = decks_over(layout, window.current, window.shown_storey(window.current))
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
		if _cut_spaces.has(sid) and is_equal_approx(_cut_spaces[sid], cut_y):
			continue
		var root: LocalSpaceRoot = instance_from_id(sid) as LocalSpaceRoot
		if root != null and is_instance_valid(root):
			apply_storey_cut(root, cut_y)
			_cut_spaces[sid] = cut_y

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

static func is_fade_material(mat: Material) -> bool:
	var shaded := mat as ShaderMaterial
	return shaded != null and (shaded.shader == Palette.FADE_SHADER or shaded.shader == Palette.HOUSE_WALL_FADE)

static func is_cut_applied(piece: MeshInstance3D, cut_y: float) -> bool:
	if not piece.has_meta("storey_cut_y") or not is_equal_approx(float(piece.get_meta("storey_cut_y")), cut_y):
		return false
	if piece.has_meta("storey_faded"):
		var record: Array[Array] = piece.get_meta("storey_faded")
		return Chamber.surfaces_faded(piece, record)
	if is_fade_material(piece.material_override):
		var worn: Variant = (piece.material_override as ShaderMaterial).get_shader_parameter(&"cut_y")
		return piece.has_meta("storey_cut_fade") and worn != null and is_equal_approx(float(worn), cut_y)
	if piece.material_override is ShaderMaterial:
		return Palette.is_cut(piece.material_override)
	return piece.has_meta("storey_cut_materials")

static func apply_storey_cut(node: Node, cut_y: float) -> void:
	var active: bool = cut_y < STOREY_UNCUT * 0.5
	for child: Node in node.find_children("*", "MeshInstance3D", true, false):
		var piece := child as MeshInstance3D
		if piece.has_meta("shell_open"):
			continue
		if not active:
			PieceSurfaces.clear_storey_cut(piece)
			continue
		if piece.mesh == null:
			continue
		var box: AABB = piece.global_transform * piece.get_aabb()
		if box.end.y <= cut_y:
			PieceSurfaces.clear_storey_cut(piece)
			continue
		if PieceSurfaces.is_stair(piece):
			PieceSurfaces.claim(piece, PieceSurfaces.CUT_AT, cut_y)
			continue
		if is_cut_applied(piece, cut_y):
			continue
		if piece.has_meta("storey_cut_materials") or piece.has_meta("storey_faded"):
			PieceSurfaces.clear_storey_cut(piece)
		if is_fade_material(piece.material_override):
			piece.material_override = Palette.cut_fade(piece.material_override, cut_y)
			piece.set_meta("storey_cut_fade", true)
			piece.set_meta("storey_cut_y", cut_y)
		elif supports_cut_y(piece):
			var kept: Array = [piece.material_override]
			for index: int in range(piece.get_surface_override_material_count()):
				kept.append(piece.get_surface_override_material(index))
			piece.set_meta("storey_cut_materials", kept)
			if piece.material_override != null:
				piece.material_override = Palette.cut(piece.material_override as ShaderMaterial, cut_y)
			else:
				for index: int in range(piece.get_surface_override_material_count()):
					var mat := piece.get_active_material(index) as ShaderMaterial
					if mat != null:
						if is_fade_material(mat):
							piece.set_surface_override_material(index, Palette.cut_fade(mat, cut_y))
							piece.set_meta("storey_cut_fade", true)
						else:
							piece.set_surface_override_material(index, Palette.cut(mat, cut_y))
			piece.set_meta("storey_cut_y", cut_y)
		elif piece.visible:
			piece.set_meta("storey_faded", Chamber.fade_surfaces(piece))
			piece.set_meta("storey_cut_y", cut_y)

static func supports_cut_y(piece: MeshInstance3D) -> bool:
	if piece.material_override != null:
		return material_supports_cut_y(piece.material_override)
	if piece.mesh == null:
		return false
	var count: int = piece.mesh.get_surface_count()
	if count == 0:
		return false
	for i: int in range(count):
		var mat: Material = piece.get_active_material(i)
		if mat == null or not material_supports_cut_y(mat):
			return false
	return true

static func material_supports_cut_y(mat: Material) -> bool:
	return Palette.cuts(mat as ShaderMaterial)

## What stands over the body's room `id` and is seen through while it is there (update_bridge()): the deck over it
## (LayoutLand.deck_over(): the bridge it runs under, a deck in its cell well over its floor), then every room of each
## storey over its own up to `shown`, the highest storey drawn with the body there (MapWindow.shown_storey(), the fact
## window.storeys: decided there, only read here), whose rectangle shares area with its own: the bridge deck over the
## Greyflood (11530 over 11595, Under the Bridge), drawn from the water with the town over both banks, stood over the body.
static func decks_over(layout: MapLayout, id: String, shown: int) -> Array[String]:
	var found: Array[String] = []
	var deck: String = layout.ground.deck_over(id)
	if not deck.is_empty():
		found.append(deck)
	var frame: StringName = layout.frame_of(id)
	for storey: int in range(layout.storey_of(id) + 1, shown + 1):
		for other: String in layout.taken_by(layout.rect_of(id), frame, storey, found + [id]):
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
	for child: Node in node.find_children("*", "GeometryInstance3D", true, false):
		var piece := child as GeometryInstance3D
		var single := child as MeshInstance3D
		var batch := child as MultiMeshInstance3D
		if on == piece.has_meta("solid_materials") or (single == null and (batch == null or batch.multimesh == null or batch.multimesh.mesh == null)):
			continue
		# A bridge's abutments stand on the ground at the deck's ends, beside the river, not over it: seen through,
		# they stood as two tall panes of glass either side of the swimmer.
		if on and piece.name == BridgeAbutment.NODE_NAME:
			continue
		var surfaces: int = single.get_surface_override_material_count() if single != null else 0
		var first: Material = piece.material_override
		if first == null:
			first = single.get_active_material(0) if single != null else batch.multimesh.mesh.surface_get_material(0)
		var own := first as ShaderMaterial
		var stair: bool = single != null and PieceSurfaces.is_stair(single)
		var by_surface: bool = piece.material_override == null and single != null
		if on and not stair and own != null and not Palette.lies_over(own) and not (by_surface and any_lies_over(single)):
			continue
		if not on:
			var was: Array = piece.get_meta("solid_materials")
			if stair:
				PieceSurfaces.claim(single, PieceSurfaces.DECK, null)
			else:
				piece.material_override = was[0]
				for index: int in range(mini(was.size() - 1, surfaces)):
					single.set_surface_override_material(index, was[index + 1])
			piece.remove_meta("solid_materials")
			if piece.has_meta("solid_shadow"):
				DrawReach.put_back(piece, piece.get_meta("solid_shadow"))
				piece.remove_meta("solid_shadow")
			continue
		var kept: Array = [piece.material_override]
		for index: int in range(surfaces):
			kept.append(single.get_surface_override_material(index))
		piece.set_meta("solid_materials", kept)
		piece.set_meta("solid_shadow", int(piece.cast_shadow))
		DrawReach.none(piece)
		if stair:
			PieceSurfaces.claim(single, PieceSurfaces.DECK, opacity)
			continue
		if piece.material_override != null or single == null:
			if first != null:
				piece.material_override = over_head(first, opacity)
			continue
		for index: int in range(surfaces):
			var active: Material = single.get_active_material(index)
			if active is StandardMaterial3D or Palette.lies_over(active as ShaderMaterial):
				single.set_surface_override_material(index, over_head(active, opacity))

static func any_lies_over(piece: MeshInstance3D) -> bool:
	for index: int in range(piece.get_surface_override_material_count()):
		var active: Material = piece.get_active_material(index)
		if active is StandardMaterial3D or Palette.lies_over(active as ShaderMaterial):
			return true
	return false

static func over_head(material: Material, opacity: float) -> Material:
	var shaded := material as ShaderMaterial
	if shaded != null and Palette.lies_over(shaded):
		return Palette.faded(shaded, opacity)
	return see_through(material, opacity)

## A see-through copy of a material at `opacity`, as Chamber.translucent_copy() makes one at a faded wall's:
## a palette material's faded twin (Palette.faded()), or a plain material with its alpha at `opacity`. Any
## other is left as it is.
static func see_through(material: Material, opacity: float) -> Material:
	var shaded := material as ShaderMaterial
	if shaded != null:
		return Palette.faded(shaded, opacity) if Palette.fades(shaded) else material
	# The library's twin, kept: see Chamber.translucent_copy().
	return MaterialLibrary.see_through(material, opacity)

## The frame is being put away (MapWindow.hide_frame()): the rooms with a wall faded go into `state`.
func stash(state: FrameState) -> void:
	state.faded = faded_rooms

## The frame is shown again (MapWindow.show_frame()): its faded rooms are put right when it is drawn.
func restore(state: FrameState) -> void:
	faded_rooms = state.faded
