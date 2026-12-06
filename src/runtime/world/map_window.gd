class_name MapWindow
extends WindowSurface

var overlay: MapOverlay
## The window's subsystems, each owning its own state and reaching the window through its `window` (R3 of
## docs/tasks/optimize/PLAN.md): the reach preload, the rooms at rest, the local spaces' roots, the lids and
## ceilings, and the walls faded for the camera.
var reach_preload: ReachPreload = ReachPreload.new(self)
var resting_pool: RestingPool = RestingPool.new(self)
var local_spaces: LocalSpaces = LocalSpaces.new(self)
var roofing: WindowRoofs = WindowRoofs.new(self)
var wall_fade: WallFade = WallFade.new(self)
## Which rooms are the inside of one building, and the lid each of those buildings wears.
## The index belongs here rather than to a room: a room cannot see the others it is joined
## to, and the window is what knows which of them are resident.
var buildings := MapBuildings.new()
var desired: Array[String] = []
var pending: Array[String] = []
var radius: int = 8
## How far round the body the rooms are built in detail while the eyes are the camera (ViewRegime.EYES): under a roof
## or rock, where nothing further than the next rooms can be seen, a little way; in the open, a field or two. The
## distant map draws the rest, as it does past `radius`. At eye level every room of the window stood in view --
## behind a cave's walls too, which the renderer draws all the same -- five times what the map camera draws, and
## in a cave in Dunland the frames came slowly: "There are some extreme slowdowns, when i entered 117184 in FPS".
const EYES_REACH: int = 5
const EYES_REACH_INSIDE: int = 2
## What the camera is, for what is drawn (ViewRegime: map, third, eyes); set by the camera controller alone (set_view_regime()).
var regime: StringName = ViewRegime.MAP
var limit: int = 289
## The most rooms an instance's storey may hold for the window to build it whole (storey_reach()), above `limit`, which
## caps the window's square: the Old Forest with its northern maze is 305 rooms on one storey (the user, 2026-10-02:
## "raise the cap for building a storey whole to about 320"); only Moria's great storey (1,057) is over it.
const WHOLE_STOREY_MOST: int = 320
## Counts the window's own changes: refresh() (a step or a rebuild), switch_frame() and reload_visuals() each add one. A
## hook that remembers it knows the window was worked on since, without asking each of its parts (ARCH.14).
var revision: int = 0
var current: String = ""
## What a space's root has cost lately, in microseconds (a running average).
var _space_cost: int = 4000
## The closed building masses standing in the frame's holes near the room (MapLayout.holes), by cell.
var masses: Dictionary[Vector3i, Node3D] = {}
## The frames and storeys put away, kept built and hidden to be shown as they were left (docs/current/world-streaming.md, "The frame
## cache"; the user: "Sometimes you flee in/out/in/out. This must NOT take ages."): hide_frame()'s, by frame and storey. A switch frees
## nothing but what the budget evicts (MemoryBudget), a few nodes a frame (_process()).
var cache := FrameCache.new()
## The storey the rooms drawn were built round: with `active_frame`, the key the frame drawn is put away under (key_storey(), FIX.71).
var drawn_storey: int = 0
## The lowest storey the window draws (floor_storey()): every storey from it up to the body's is drawn (window_rooms()).
var lowest_storey: int = 0
## The storeys of the frame drawn that are drawn now, lowest first: what SideDraw asks (the one place it does), from lowest_storey up to the horizon's level.
func storeys_drawn() -> Array[int]:
	var out: Array[int] = []
	out.assign(range(mini(lowest_storey, horizon.level), horizon.level + 1))
	return out
## The storey the surround is made for (surround_storey()): `lowest_storey`, but the body's own where the space shows what lies below.
var surround_level: int = 0
## The room the body is in while the eyes are elsewhere (a ghost; MapNavigator.view_room()), or "": its way out is kept as the room drawn's (pin_way_out()).
var body_pin: String = ""
## The frame and storey last put away, [frame, storey], or []: kept whatever the budget says where it held at most
## LEFT_PIN_MOST rooms, as the instance last left was before the cache, so that a machine with little memory to give
## still has the frame a flight goes back into.
var _left: Array = []
const LEFT_PIN_MOST: int = 160

## The room grid's mode (FEAT.385): "off", "full" (every cell's edges) or "soft" (only the cells of rooms, fainter). The icon,
## the Settings row and the room_grid action step through GRID_MODES in that order (the user, 2026-11-28).
const GRID_MODES: PackedStringArray = ["off", "full", "soft"]
var grid_mode: String = "off"
## Whether any grid is shown (full or soft): what the guides, the boundaries and the frame's stamp ask.
var grid_enabled: bool:
	get:
		return grid_mode != "off"
	set(value):
		grid_mode = "full" if value else "off"
var transparent_walls: bool = true
var created_count: int = 0
## Where the rooms' builds spend their time, for whoever sets one (RoomPhases: the probe, the tests); null otherwise.
var room_phases: RoomPhases
## The rooms built in steps (RoomPlans, TODO P.13 stage 2): a room built out of sight leaves its bands' bodies and its
## floor's arrays to a worker thread and is laid when they are made. Off with INDEMMA_ROOM_PLANS=off in the environment,
## or by a test for its window: every room is then built at once, as before.
const PLANS_ENV: String = "INDEMMA_ROOM_PLANS"
var plans := RoomPlans.new()
## The closed edges' barriers, each built once (EdgeLayer, FEAT.91 package 11).
var edges := EdgeLayer.new()
## The kits' files read in the background ahead of the rooms that stand them (KitWarmer; fill-stalls, 2026-10-11): a
## room other than the body's is built once they are in memory (warm_first_pending(), build_next_ahead()).
var warmer := KitWarmer.new()
## The barriers' meshes made on a worker from the window's first frame, while the map loads (BarrierPreload, FEAT.91 package 3).
var barrier_preload := BarrierPreload.new()
## Whether the next room built ahead waits for its files this frame (build_next_ahead()): the loops building ahead stop.
var _warm_held: bool = false
## A room built ahead waits for its kits' files (ReachPreload.build_next_ahead()): nothing more is built ahead this frame.
func hold_for_kits() -> void:
	_warm_held = true
var plans_enabled: bool = OS.get_environment(PLANS_ENV) != "off"

# --- What outside code asks of the subsystems (ARCH.14): the window answers, so that no caller reaches two hops in ------
## The moves typed ahead, as a line of rooms: the reach preload raises the rooms along it (ReachPreload.hint_moves()).
func hint_line(line: Array[String]) -> void:
	reach_preload.hint_moves(line)

## The reach waits while the start's first view is held for the shader warm-up (ReachPreload.reach_waits).
func hold_reach(waiting: bool) -> void:
	reach_preload.reach_waits = waiting

## The search for the rooms within reach (ReachPreload.reach), for whoever draws it or reads its plan.
func reach_search() -> Reach:
	return reach_preload.reach

## What the camera is, for what is drawn (ViewRegime): every drawer reads this, none asks the camera.
func view_regime() -> StringName:
	return regime

## Whether the roofed rooms' ceilings and what goes with them (a vast place's dark canopy, a house model's rooms' ceilings) are
## shown: the roofs' own state, which the eyes' regime turns on (set_view_regime()). Not a camera test: drawers read this or the regime.
func ceilings_shown() -> bool:
	return roofing.ceilings

## The camera controller's alone (CameraController.follow_regime()). Into the eyes: the rooms round the body built as far as the
## eyes see (EYES_REACH), then the ceilings, those near the body at once and the rest over the next frames (WindowRoofs.set_ceilings():
## all at once were 57-63 ms in Bree). Out of them: the ceilings off, then the rooms as far as the map camera builds them.
func set_view_regime(next: StringName) -> void:
	if next == regime:
		return
	var was_eyes: bool = regime == ViewRegime.EYES
	regime = next
	var eyes_now: bool = regime == ViewRegime.EYES
	if eyes_now == was_eyes:
		return
	if not eyes_now:
		roofing.set_ceilings(false)
	if catalogue != null and not current.is_empty():
		refresh(current)
	if eyes_now:
		roofing.set_ceilings(true, true)

## The root of a local space drawn in the frame, or null (a freed one reads as null through is_instance_valid()).
func space_root(space: StringName) -> Variant:
	return local_spaces.space_roots.get(space)

## The roots of the local spaces drawn, by space (LocalSpaces.space_roots), and the lids standing, by key (WindowRoofs.roofs): what
## MapWindowDigest.frame_digest() and the distance dial's buildings (DialFollow, BuildingFront.hold_structures()) read.
func space_roots_drawn() -> Dictionary:
	return local_spaces.space_roots

func lids_drawn() -> Dictionary:
	return roofing.roofs

## The spaces drawn are looked at again for what changed (LocalSpaces.resync_spaces()).
func resync_local_spaces() -> void:
	local_spaces.resync_spaces()

## The view of a room the window keeps built and does not draw (RestingPool.kept_view()), or null.
func hidden_view(id: String) -> MapRoomView:
	return resting_pool.kept_view(id)

## How many rooms at rest are being woken (RestingPool.waking).
func waking_count() -> int:
	return resting_pool.waking.size()

## Fades the walls and lids the camera looks through (WallFade.update_walls()).
func fade_walls(camera: Camera3D, focus: Vector3) -> void:
	wall_fade.update_walls(camera, focus)
# --- End of what outside code asks of the subsystems ------------------------------------------------------------------
## How many rooms may wait for their plan before another is begun: the main thread never runs far ahead of the worker,
## so that a room the window comes to has most likely been laid.
const PLANS_WAITING_MOST: int = 24
var horizon := MapHorizon.new()
## What stands round the rooms of an instance in place of the world, which is hidden there (TODO 1.16):
## ground, or rock, by each room's sky. Made in refresh() for the storey drawn; hidden in the world.
var surround := InstanceSurround.new()
var shaped := ShapedRooms.new()  ## The rooms whose ground is shaped, and the ground looked up over them (ARCH.27 part 3).
## Names the prop under the mouse; fed the camera each frame with the wall fading.
var tooltip := PropTooltip.new()
## Nodes outside the room views that also want a tooltip, set by whoever owns them.
var extra_tooltip_targets: Array[Node3D] = []
## Rooms that have left the window and wait, hidden, to be freed a few at a time. A straight
## step on a road leaves fourteen behind at once, and freeing them all in the step's own frame
## cost 5-10 ms of it.
var retiring: Array[MapRoomView] = []
const RETIRE_PER_FRAME: int = 3
## The room whose exit labels are showing, so that a step turns off only that room's.
var _labelled: String = ""
## The rooms whose exits' marks on the floor are showing (sync_exit_marks()): the body's room and the rooms round it
## (MapPresentation.mark_rooms()), and the room they were worked out for, so that a step touches only the rooms that
## come into them or leave them.
var _marked: Dictionary[String, bool] = {}
var _marked_for: String = ""

# --- Exit lines hook (src/runtime/world/exit_lines.gd) -------------------------------------------------------
const ExitLinesScript = preload("res://src/runtime/world/exit_lines.gd")
## The lines MMapper draws for exits that jump across the map, for the window's rooms. They watch the
## window themselves: built again whenever its rooms change, and faded with the camera.
var exit_lines: ExitLinesScript = ExitLinesScript.new()
# --- End of the exit lines hook, but for the one line in _init() that adds them ---------------------

# --- Maze mist hook (src/runtime/world/maze_mist.gd) ---------------------------------------------------------
const MazeMistScript = preload("res://src/runtime/world/maze_mist.gd")
## A thin mist along the sides of the window's maze rooms (TODO 3.2). It watches the window itself, as
## the exit lines do.
var maze_mist: MazeMistScript = MazeMistScript.new()
# --- End of the maze mist hook, but for the one line in _init() that adds it ------------------------

# --- Waterfalls hook (src/runtime/world/waterfalls.gd, TODO Y.15) ---------------------------------------------
const WaterfallsScript = preload("res://src/runtime/world/waterfalls.gd")
## The waterfalls of the window's rooms where the readings place one over a drawn drop. They watch the window
## themselves, as the maze mist does.
var waterfalls: WaterfallsScript = WaterfallsScript.new()
# --- End of the waterfalls hook, but for the one line in _init() that adds them ----------------------

# --- Place cover and particles hook (src/runtime/world/place_cover.gd, place_particles.gd, TODO Y.12) ---------
## What the readings say lies on the window's rooms' ground and moves in their air. They watch the window themselves.
var place_cover: WindowHook = preload("res://src/runtime/world/place_cover.gd").new()
var place_particles: WindowHook = preload("res://src/runtime/world/place_particles.gd").new()
# --- End of the place cover hook, but for the line in _init() that adds them --------------------------

## The envelopes of the vast places drawn (PlaceEnvelope, TODO FEAT.29): the floor, the dark and the dressing past their
## rooms, beside the surround. It watches the window itself, as the place cover does.
var place_envelope := PlaceEnvelope.new()

# --- Durin's Chimney hook (src/runtime/world/chimney_shaft.gd, MAPEDIT.22) --------------------------------------------
## The Chimney's shaft and its one tower, drawn with the body on a storey of the Chimney. It watches the window itself.
var chimney_shaft: WindowHook = preload("res://src/runtime/world/chimney_shaft.gd").new()
# --- End of the Durin's Chimney hook, but for the line in _init() that adds it -------------------------------

# --- Forest band hook (src/runtime/world/map_filler.gd, TODO 2.13: the filler's first slice) ----------------------------
## The trees of the forest band past the forest rooms (ForestBand). It watches the window itself, as the place cover does.
var map_filler: WindowHook = preload("res://src/runtime/world/map_filler.gd").new()
# --- End of the forest band hook, but for the line in _init() that adds it ------------------------------------

func _init() -> void:
	link_subsystems()
	horizon.name = "DistantMap"
	add_child(horizon)
	add_child(surround)
	for hook: WindowHook in [exit_lines, maze_mist, waterfalls, place_cover, place_particles, place_envelope, map_filler, chimney_shaft]:
		hook.attach(self)
	# The surround keeps what it gathered for the frames the cache keeps, and no longer for one it let go.
	cache.released.connect(surround.forget)
	# A frame let go of may have held rooms built ahead: the plan is made again.
	cache.released.connect(reach_preload.on_cache_released)
	tooltip.name = "PropTooltip"
	add_child(tooltip)
	add_child(exit_lines) # Exit lines hook.
	add_child(maze_mist) # Maze mist hook.
	add_child(waterfalls) # Waterfalls hook.
	add_child(place_cover); add_child(place_particles) # Place cover hook (Y.12).
	add_child(place_envelope) # The vast places' envelopes (FEAT.29).
	add_child(map_filler); var sides := SideDraw.new(); sides.async = true; sides.attach(self); add_child(sides) # Forest band hook (2.13); the bake's side pieces (P1.6).
	edges.name = "Edges"; add_child(edges) # One barrier per edge (FEAT.91 package 11).
	for layer: String in ["cover", "grass"]: var cover: WindowHook = preload("res://src/runtime/world/cover_clutter.gd").new(); cover.set("layer", layer); cover.attach(self); add_child(cover) # The land cover's near pieces (FEAT.290: crops, plants, tufts) and the near grass (FEAT.298).
	add_child(chimney_shaft) # Durin's Chimney hook (MAPEDIT.22). The Endless Stair is its rooms' own (SpiralStair, MAPEDIT.17).
	_marks = FrameMarks.pair(budget)
	for mark: FrameMarks in _marks:
		add_child(mark)

var _marks: Array[FrameMarks] = []

func take_budget(handed: FrameBudget) -> void:
	budget = handed
	for mark: FrameMarks in _marks:
		mark.budget = handed

## Hands each subsystem the others it works with, once: they do not reach each other through the window (ARCH.14).
func link_subsystems() -> void:
	reach_preload.resting_pool = resting_pool
	reach_preload.local_spaces = local_spaces
	resting_pool.reach_preload = reach_preload
	resting_pool.wall_fade = wall_fade
	resting_pool.local_spaces = local_spaces
	resting_pool.roofing = roofing
	local_spaces.resting_pool = resting_pool
	wall_fade.reach_preload = reach_preload
	wall_fade.roofing = roofing
	wall_fade.local_spaces = local_spaces
	roofing.local_spaces = local_spaces

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for sub: Variant in [reach_preload, resting_pool, local_spaces, roofing, wall_fade]:
			sub.unlink()

func configure(map_data: MapCatalogue, visual_data: MapOverlay, first: String) -> void:
	catalogue = map_data
	overlay = visual_data
	buildings.configure(map_data, visual_data)
	origin = catalogue.coordinate(first)
	# Whatever was kept was another map's, or another origin's.
	cache.drop_all()
	resting_pool.flush_resting()
	reach_preload.restart()
	if follow_memory:
		MemoryBudget.apply(cache, MemoryBudget.read())
		_budget_wait = MemoryBudget.REFRESH_SECONDS
	note_built_from()
	refresh(first)

## Where a room's middle is drawn: the origin of its placement().
func center(id: String) -> Vector3:
	return placement(id).origin

## Where a room is drawn, as a whole transform, its rectangle's size included: the layout's, for the frame
## the window draws, from the window's origin. What a room's view is placed by. A room of a miniature is a
## rectangle of the frame it is entered from (MapLayout.realise()), placed as any.
func placement(id: String) -> Transform3D:
	return RectIndex.room_transform(catalogue.layout, id, active_frame, origin)

## The room's places, as the room was built with them, or as they would be if it has not been: with
## its ways up and down, as a view resolves them (MapRoomView.build_map_room()), for a room of a
## miniature the body is walking into before it is built.
func places(id: String) -> Dictionary:
	var view: MapRoomView = view_of(id)
	if view != null:
		return view.anchors
	var ways: Array[String] = []
	var exits: Dictionary = catalogue.exits_of(id) if catalogue.rooms.has(id) else {}
	for direction: String in ["up", "down"]:
		if MapPresentation.visible_exit(exits.get(direction, {})):
			ways.append(direction)
	return RoomLayout.resolve(catalogue, overlay, id, ways)

## The view a room is drawn by in detail, the window's own; null where it is not built. A room of a
## miniature is one of them (MapLayout.realise()).
func view_of(id: String) -> MapRoomView:
	return views.get(id)

## Every room drawn in detail, by id.
func drawn_views() -> Dictionary[String, MapRoomView]:
	return views

## How large a room's contents are drawn where the window draws it: its scale (MapLayout.scale_of()), 1 for a
## room of a cell and less for a smaller room -- a room of a miniature at the miniature's scale -- the size
## its people stand at, and how far the camera closes in on it (docs/current/map-layout.md, "Rooms as rectangles"; formerly "Contents, people
## and the camera").
func drawn_scale(id: String) -> float:
	if catalogue == null or not catalogue.rooms.has(id):
		return 1.0
	return clampf(catalogue.layout.scale_of(id), 0.01, 1.0)

## A point of a room's own frame -- east and north of its middle in room units, and up -- where it is
## drawn: through the room's whole placement, over its rectangle, and up at its scale (drawn_scale()), so
## that it is smaller in a small room. Up, a mild miniature's (ReliefScale) is not: the heights of its spots are heights
## of its ground, which is drawn at the land's scale (MapRoomView.ground, R.3 P2; GroundHeight.in_room() reads it
## so), and at the room's scale an authored spot on a rise stood under its ground.
func in_room(id: String, local: Vector3) -> Vector3:
	var up: float = drawn_scale(id)
	if catalogue != null and catalogue.rooms.has(id):
		up /= maxf(ReliefScale.of(catalogue.layout, id), 0.01)
	return placement(id) * Vector3(local.x, local.y * minf(up, 1.0), local.z)

## A point of a room's ground -- east and north of its middle in room units, and up -- where it is drawn: as in_room()
## for any room but a mild miniature (ReliefScale), whose ground is drawn at the land's scale whatever its contents are
## drawn at (MapRoomView.ground, R.3 P2): there a place on its ground -- a way up or down, the route over it, its mouth
## -- is where the ground draws it, at full size east, north and up.
func in_ground(id: String, local: Vector3) -> Vector3:
	var relief: float = ReliefScale.of(catalogue.layout, id) if catalogue != null and catalogue.rooms.has(id) else 1.0
	if relief >= 1.0 - ReliefScale.NONE_EPSILON:
		return in_room(id, local)
	return ground_placement(id) * local

## Where a room's ground is drawn, as a whole transform (MapRoomView.ground): placement(), and for a mild miniature
## (ReliefScale) its scale east and north turned back to the land's.
func ground_placement(id: String) -> Transform3D:
	var relief: float = ReliefScale.of(catalogue.layout, id) if catalogue != null and catalogue.rooms.has(id) else 1.0
	return placement(id) * Transform3D(RoomGroundFrame.ground_basis(relief), Vector3.ZERO)

## Where one of a room's spots is in the world: "player", "mobs", "group", or a role's. The
## room's middle for a spot nobody has moved, which is where everyone always stood.
func spot(id: String, name: String) -> Vector3:
	var anchor: Dictionary = places(id).get("spot:" + name, {})
	return in_room(id, RoomLayout.point(anchor) if not anchor.is_empty() else Vector3.ZERO)

## The spots set for roles in a room, by role, in the world.
func role_spots(id: String) -> Dictionary:
	var result: Dictionary = {}
	var anchors: Dictionary = places(id)
	for role: String in RoomLayout.ROLES:
		if anchors.has("spot:" + role):
			result[role] = in_room(id, RoomLayout.point(anchors["spot:" + role]))
	return result

func refresh(id: String) -> void:
	revision += 1
	# The step's own work, the room stepped into built first: charged to the body's room, whatever it costs, in the
	# frame the step is taken in (FrameBudget.Mode.STEP, set by _process() after it).
	budget.open(BODY_ROOM)
	var layout: MapLayout = catalogue.layout
	# A step: the body is walking while they come this fast (the fill's pace, room_due()).
	var now_msec: int = Time.get_ticks_msec()
	var walking: bool = id != current and reach_preload.walking(now_msec)
	if id != current:
		reach_preload.note_step(current, id, now_msec)
	current = id
	var around: String = id
	# The rooms wanted first: they follow the layout alone, and say whether a frame kept shares any room with them.
	desired = window_rooms(around, reach_for(id) * Grid.SIZE)
	desired = desired.filter(func(room: String) -> bool: return catalogue.drawn(room) and Storeys.drawn_with(layout, room, id))
	pending.clear() # Superseded neighborhoods never finish building behind a teleport.
	var wanted: Dictionary[String, bool] = {}
	for candidate: String in desired:
		wanted[candidate] = true
	reach_preload.wanted = wanted
	# Through the character's eyes in a space that shows what lies below, which rooms stand over the body's head
	# changes with the step, and with it which show a ceiling (MapRoomView.ceiling_overhead()).
	if roofing.ceilings and Storeys.below_shown(layout, layout.frame_of(id)):
		for shown: String in views:
			var view: MapRoomView = views[shown]
			if view != null and is_instance_valid(view) and view.sky != RoomSky.OPEN:
				view.overhead = over_head(shown)
				view.set_ceiling(true)
	pin_way_out()
	# A miniature's rooms are rooms of the frame it is entered from (MapLayout.realise()): the window stays
	# in that frame while the body walks into one, and draws its storeys as they follow the body.
	var frame: StringName = layout.frame_of(id)
	# The storey the frame is drawn round: the room's own, or the town's under a storey that stands over it (FIX.71,
	# key_storey()), which the window then draws from up to the body's.
	var storey: int = key_storey(id)
	lowest_storey = floor_storey(id)
	surround_level = surround_storey(id)
	# Another frame, or another storey of this one (a way up or down in an instance or in the world: the window holds
	# the rooms of one storey, so every room would be retired, and built again coming back): what is drawn is put
	# away, and what is kept of the frame and storey wanted is shown again (switch_frame()). The storeys of a
	# miniature are not these: its rooms stand on its anchor's storey (MapLayout.realise()). Nor is a step up from a
	# town's street onto its wall: the wall walk's storey is kept under the town's (key_storey()).
	var switched: bool = false
	var kept_shown: bool = false
	_shown_retired.clear()
	reach_preload.shown_ahead = false
	if frame != active_frame or storey != drawn_storey:
		budget.open(STEP_SWITCH)
		kept_shown = switch_frame(frame, storey, wanted)
		budget.close()
		switched = true
	var relevelled: bool = false
	# The distant map's level is the highest storey drawn (shown_storey()): the banks' over a river (FIX.908 R6).
	var level: int = shown_storey(around)
	if horizon.needs_rebuild_in(active_frame, level):
		relevelled = horizon.built and horizon.frame == active_frame and horizon.level != level
		budget.open(STEP_LEVEL)
		# The level a load starts on is made over the next frames (make_distant()), drawn once made: the world's
		# ground floor, 21,000 rooms, was 460-600 ms of the load's last frame. So is the one after the overlay
		# was taken up from disk (spread_distant).
		# Spread on every step too: a level never kept (a storey of the world relocated to, the ground floor come out
		# onto before it was made ahead) was made whole in the step's frame, the ground floor 460-600 ms of it, and
		# one being made on its worker was waited for there.
		horizon.build_level(catalogue, overlay, around, origin, true, level)
		spread_distant = false
		horizon.set_grid(grid_enabled, grid_mode == "soft")
		budget.close()
	budget.open(STEP_SURROUND)
	surround.follow(catalogue, overlay, self, id)
	budget.close()
	resting_pool.check_resting()
	var changed: Array[String] = _shown_retired.duplicate()
	for previous: String in views.keys():
		if not wanted.has(previous):
			# A room a reload left standing is not worth keeping: it would be built again anyway.
			if _stale.has(previous):
				retire(views[previous])
			else:
				resting_pool.rest(views[previous])
			erase_view(previous)
			changed.append(previous)
	# The rooms the window wants that stand at rest are taken back as they are: those beside the body in the step,
	# the others over the frames after, a few a frame, nearest first (`waking`, wake_some()). Fifteen to twenty rooms
	# come into a window at a step on a road, and shown in one frame they were two frames of 50-70 ms of the renderer's
	# time after every step (tools/reach_probe.gd --ab, off screen), where built one a frame they never met at once.
	resting_pool.waking.clear()
	if not resting_pool.resting.is_empty():
		var body: Vector2 = layout.centre_of(id)
		for candidate: String in desired:
			if resting_pool.resting.has(candidate) and not views.has(candidate):
				var apart: Vector2 = (layout.centre_of(candidate) - body).abs()
				# One built in steps whose plan has not come waits for it with the others (wake_some()), but the room
				# arrived in, which is finished here: the body does not stand in a room half built.
				if maxf(apart.x, apart.y) <= RestingPool.WAKE_AT_ONCE_CELLS and (candidate == id or not resting_pool.resting[candidate].plan_pending):
					resting_pool.wake(candidate)
					changed.append(candidate)
				else:
					resting_pool.waking.append(candidate)
		resting_pool.trim_resting()
	if catalogue.drawn(id) and (not views.has(id) or _stale.has(id)):
		renew(id) # The arrival surface exists before the actor/camera move.
		changed.append(id)
	welcome_body()
	# The rooms a reload left standing (_stale) wait with those not built, in the window's order: nearest first.
	for candidate: String in desired:
		if (not views.has(candidate) and not resting_pool.resting.has(candidate)) or _stale.has(candidate):
			pending.append(candidate)
	# While the body walks the rooms waiting come along its way first, those behind it last (order_along()).
	if walking and pending.size() > 1:
		reach_preload.order_along()
	_filling = pending.size() * 2 > desired.size()
	_refreshed_frame = Engine.get_process_frames()
	# A frame shown from the cache with most of it still to build (built ahead only as far as the reach went) is told
	# of as one built anew is.
	note_building(switched)
	# A step leaves the models of the spaces coming into the window to its frames (spaces_waiting); a window built
	# again builds them here, as it always did.
	# So does a frame shown again as it was kept: what it lacks (it was left half built) comes in its frames.
	budget.open(STEP_SPACES)
	# Every space coming into the window is left to its frames but the one the body is at (sync_spaces()' `defer`),
	# whatever the step was: a frame switched into, a relocation or a load built every space of the window here at
	# once, 24-65 ms of the step's own frame (docs/current/world-streaming.md, "The frame cache"). Only a window built again in place for
	# another overlay or mode (reload_visuals()) still builds them at once, so that none goes missing meanwhile.
	local_spaces.sync_spaces(wanted, not _spaces_at_once)
	_spaces_at_once = false
	budget.close()
	roofing.order_ceilings()
	sync_masses(id)
	budget.open(STEP_BOUNDS)
	if switched and (not kept_shown or _whole_pass):
		update_boundaries()
	elif switched:
		resume_boundaries(changed, reach_preload.shown_ahead)
	elif relevelled:
		# Another storey of the frame drawn without a switch -- up from a town's street onto its wall, FIX.71: the
		# distant map took up the batch of the body's level, which hides nothing yet, and the lids of the buildings
		# that stand on both levels are cut at the body's storey again, as on a frame shown again.
		resume_boundaries(changed)
	else:
		# Which walls the rooms beside those that came and went show, and their lids, wait for the window's next
		# frame (sync_boundaries()): in the step's own frame they were 3-4 ms of an iGPU's 11-23.
		update_boundaries_near(changed, true)
	budget.close()
	# What is kept is what the way out comes to, now that the frame left is among the frames kept.
	if switched:
		pin_way_out()
	# The rooms the window holds, and will once it has filled, count against the budget the frames kept share.
	reserve_rooms()
	budget.close_spent(true)

## What the digest of the window's state opens with (MapWindowDigest.frame_digest()): the frame, storey, room, room labelled and room welcomed.
func digest_head() -> String:
	return "frame %s storey %d current %s labelled %s welcomed %s" % [active_frame, horizon.level, current, _labelled, _welcomed]

## The room of a miniature the body was last let into (welcome_body()), or "".
var _welcomed: String = ""
## `view` goes to rest: a miniature lit for it is left (RestingPool.put_to_rest()).
func unwelcome(view: MapRoomView) -> void:
	if _welcomed == view.id:
		LocalSpaceRoot.leave(view)
		_welcomed = ""

## Lights the room of a miniature the body stands in as the window's rooms are lit, and puts out the one it
## has left: a miniature's rooms are built with no lamp (MapRoomView.miniature), the parent's light falling
## on them, and the room the body is in has its lamp, its reach at the room's size, and the daylight in a
## cave's mouth.
func welcome_body() -> void:
	if _welcomed == current and views.has(current):
		return
	if views.has(_welcomed):
		LocalSpaceRoot.leave(views[_welcomed])
	_welcomed = ""
	if views.has(current) and views[current].miniature:
		LocalSpaceRoot.welcome(views[current], drawn_scale(current))
		_welcomed = current

## The window's streaming shares one FrameBudget a frame (src/runtime/core/frame_budget.gd, package 1.8): 6 ms at rest,
## 12 ms while it fills, 3 ms in a step's own frame, taken in this order of priority -- the body's room (refresh(),
## the step's own work, spent whatever it costs), the window's fill (the walls of the rooms a step left, ceilings,
## rooms and the spaces standing with them), the lids (sync_dirty_roofs()), the distant map's level being made
## (make_distant()), and the world's ground floor made ahead (prefetch). Before it each had a constant of its own
## (rooms 12 or 3 ms, lids 2, the distant map 4 or 8, the floor ahead 4), and a frame that met them all ran 30-50 ms.
##
## The mode (frame_mode()): STEP in the frame refresh() ran in; FILLING while most of the window is to be built again
## (_filling: after a load, a frame switch, a storey changed, a relocation) or the level the distant map draws is
## being made over frames (a load's, MapHorizon.building); REST otherwise, as a walk streams.
##
## What goes on whatever the budget says, so that nothing starves: one room a frame while rooms wait and the body
## stands (walking, and for the rooms built out of sight for the body's reach, see room_due() and its grades), and the
## spaces that stand with it; one ceiling and one lid a frame while any wait; DISTANT_FLOOR_USEC of the distant map's level
## a filling frame while it is made (one chunk, MapHorizon.MAKE_CHUNK rooms, at least). None of these in a step's
## frame, which has built the room stepped into already. What such work runs past what the budget gave it is spent as
## forced (charge_split()), so the log tells a frame over its cap by budgeted work from one over it by a floor. Beyond
## those, another piece is started only while what the budget has left is at least what such a piece has cost lately
## (the running averages below; for a room, the dearest lately), and at rest no more than REST_ROOMS rooms a frame.
const BODY_ROOM: StringName = &"body_room"
## The parts of a step noted apart from the body's room (FrameBudget's scopes): the frame or storey switched, the
## distant map's level made or taken up, the instance's surround gathered, the spaces' roots built at once, and the
## walls and lids of the rooms that came and went. Noted, not budgeted: they name a long frame's cause.
const STEP_SWITCH: StringName = &"step.switch"
const STEP_LEVEL: StringName = &"step.level"
const STEP_SURROUND: StringName = &"step.surround"
const STEP_SPACES: StringName = &"step.spaces"
const STEP_BOUNDS: StringName = &"step.bounds"
## The window's own frame past its streaming, the camera's walls and lids, the budget read again, and what the cache
## evicted being freed.
const WINDOW: StringName = &"window"
const WALLS: StringName = &"walls"
## The parts of the camera's pass apart from the rooms' walls: the lids (the window's, the bridge's deck, the covered
## bridge's roof, the miniatures'), the surround's rock seen through and its tufts, and the prop under the mouse.
const WALLS_LIDS: StringName = &"walls.lids"
const WALLS_SURROUND: StringName = &"walls.surround"
const WALLS_TOOLTIP: StringName = &"walls.tooltip"
const CACHE_BUDGET: StringName = &"cache.budget"
const CACHE_FREE: StringName = &"cache.free"
const FILL: StringName = &"fill"
## The roots of the spaces a step left to the frames (build_waiting_spaces()): the fill's, named apart since a
## space is built whole and a big one is the dearest single piece the window has.
const SPACES: StringName = &"spaces"
const ROOFS: StringName = &"roofs"
const DISTANT: StringName = &"distant"
const PREFETCH: StringName = &"prefetch"
const PRIORITY_BODY_ROOM: int = 0
const PRIORITY_FILL: int = 1
const PRIORITY_ROOFS: int = 2
const PRIORITY_DISTANT: int = 3
const PRIORITY_PREFETCH: int = 4
const REST_ROOMS: int = 2
## And of the rooms built in steps (RoomPlans), which cost a few milliseconds each and never tens: as many as fit.
const REST_ROOMS_IN_STEPS: int = 6
## While the level the distant map draws is made over frames (MapHorizon.building) the window leaves it this much of a
## filling frame, and gives it this much even where the rooms took the rest: given only what the rooms left, it was a
## chunk a frame, against the 4 ms it had while rooms waited before.
const DISTANT_FLOOR_USEC: int = 2000
## The least the budget must have left for the ground floor made ahead to start a chunk (make_distant()).
const PREFETCH_LEAST_USEC: int = 1000
## The window's own budget, until the typed contexts hand one shared budget round (FrameBudget's header).
var budget := FrameBudget.new()
## What a room, a ceiling and a lid have cost lately, in microseconds (a running average, cost_after()).
var _room_cost: int = 6000
## The dearest room lately, falling by a quarter with every room built: rooms of one place vary from 2 to 60 ms (the
## plains at 4657), and a second room admitted by the average alone ran frames of 30-45 ms while the window filled.
var _room_cost_high: int = 6000
## The same of a room built in steps (note_room_cost()' `ahead`): what the main thread's part of it cost.
var _step_cost: int = 4000
var _step_cost_high: int = 4000
var _ceiling_cost: int = 500
var _lid_cost: int = 500
var _filling: bool = false
var _refreshed_frame: int = -1
## Whether the next level the distant map makes is made over frames, as a load's is (refresh()): set by whoever
## builds the whole window again for a new layout (MapExplorer.adopt_laid_out()).
var spread_distant: bool = false
## The editor is replacing this layout. Speculative rooms would be discarded on take-up; let that worker finish.
var layout_pending: bool = false

func _process(delta: float) -> void:
	budget.open(WINDOW)
	stream(delta)
	# And again once the frame's streaming has shown and hidden rooms: an edge showed a frame after its only room was hidden
	# (FEAT.132: what the window draws must not hang on when it is looked at).
	edges.sync()
	budget.close()

## The window's frame: the budget followed, then its streaming under the frame's budget (BODY_ROOM's comment).
func stream(delta: float) -> void:
	local_spaces.apply_shells()
	# The barriers' meshes need no map: made from the window's first frame, while the map loads.
	barrier_preload.poll()
	# Each edge's barrier shows while a room that claimed it shows.
	edges.sync()
	_budget_wait -= delta
	if _budget_wait <= 0.0 and follow_memory and catalogue != null:
		follow_budget()
	var stepped: bool = _refreshed_frame == Engine.get_process_frames()
	budget.begin_frame(frame_mode(stepped))
	var built: int = 0
	var changed: Array[String] = []
	# The rooms built in one go share where their ways up and down stand (RoomLayout.placed_ways()).
	var ways_cache: Dictionary = {}
	var at: int = lap()
	var left: int = 0
	_warm_held = false
	if not stepped and not layout_pending and catalogue != null and overlay != null:
		budget.open(&"fill.warm")
		warm_ahead()
		budget.close(&"fill.warm")
	if not stepped:
		left = budget.take(FILL, PRIORITY_FILL)
		sync_boundaries()
		at = charge_split(FILL, at, left)
		left = budget.take(FILL, PRIORITY_FILL)
		var done: int = roofing.build_waiting_ceilings(at + left - _ceiling_cost)
		if done > 0:
			_ceiling_cost = cost_after(_ceiling_cost, (Time.get_ticks_usec() - at) / done)
		at = charge_split(FILL, at, left)
	# The plans the worker has made are laid into their rooms (RoomPlans.finish_ready()): the floor's surface and the
	# bands' batches, a fraction of a millisecond a room; one a frame whatever the budget says, more while it lasts.
	if not stepped and plans.pending() > 0:
		left = budget.take(FILL, PRIORITY_FILL)
		plans.poll()
		budget.open(&"fill.plans")
		plans.finish_ready(at + left)
		budget.close(&"fill.plans")
		at = charge_split(FILL, at, left)
	if not stepped and not resting_pool.waking.is_empty():
		budget.open(&"fill.wake")
		changed.append_array(resting_pool.wake_some(RestingPool.WAKE_PER_FRAME))
		budget.close(&"fill.wake")
	var now_msec: int = Time.get_ticks_msec()
	var walking: bool = reach_preload.walking(now_msec)
	# The dearest room lately is forgotten with time too, not only as rooms are built: while a room is built only where
	# it fits (room_due()), one dear room would otherwise keep every other out for good.
	_room_cost_high = maxi(_room_cost, _room_cost_high * 63 / 64)
	_step_cost_high = maxi(_step_cost, _step_cost_high * 63 / 64)
	# The rooms the body can be in within a second and those of the moves typed ahead, built out of sight ahead of
	# everything (plan_ahead()'s critical rooms): whatever the budget says, one a frame.
	while not stepped and not layout_pending and not _warm_held and reach_preload.critical_waiting() and room_due(built, GRADE_NOW, now_msec, true):
		left = budget.take(FILL, PRIORITY_FILL)
		if reach_preload.build_next_ahead(ways_cache):
			built += 1
			note_room_cost(Time.get_ticks_usec() - at, true)
		at = charge_split(FILL, at, left)
	# The rooms drawn. Standing, the first is built whatever the budget says (the floor: what it runs past the budget
	# is spent as forced) and the others only where they fit; walking, a room beside the body is, and one further off
	# where it fits or FORCED_GAP_MSEC after the last, so that a walk is not a long frame after every frame.
	# A room the window draws that is not the body's is built in steps too where rooms are (in_steps()): hidden, among
	# the rooms at rest, and woken when its plan is laid (`waking`), so that no room is one long piece of a frame.
	while not pending.is_empty() and not stepped \
			and room_due(built, view_grade(pending[0], walking), now_msec, in_steps(pending[0])):
		if not warm_first_pending():
			break
		left = budget.take(FILL, PRIORITY_FILL)
		var id: String = pending.pop_front()
		var stepwise: bool = in_steps(id)
		if build_pending_room(id, ways_cache, stepwise):
			if not stepwise:
				changed.append(id)
			built += 1
			note_room_cost(Time.get_ticks_usec() - at, stepwise)
		at = charge_split(FILL, at, left)
	if pending.is_empty():
		_filling = false
		roofing.settle_stale_roofs()
		note_built()
	if not changed.is_empty():
		left = budget.take(FILL, PRIORITY_FILL)
		update_boundaries_near(changed)
		at = charge_split(FILL, at, left)
	if not stepped:
		left = budget.take(ROOFS, PRIORITY_ROOFS)
		var done: int = roofing.sync_dirty_roofs(at + left - _lid_cost)
		if done > 0:
			_lid_cost = cost_after(_lid_cost, (Time.get_ticks_usec() - at) / done)
		at = charge_split(ROOFS, at, left)
	# The spaces the step left waiting, each in the frame the first room of the window holding it is built in, so that
	# it stands with its rooms as before, when it stood in the step's own frame ahead of them: a cave under its rock
	# was 13-19 ms of that frame the first time. Once every room is built, any left (its rooms not drawn), one a frame.
	if not stepped and not local_spaces.spaces_waiting.is_empty():
		left = budget.take(SPACES, PRIORITY_FILL)
		# Each with the first room holding it, which the fill builds a room or two a frame: so they come a few a
		# frame, never the window's twenty at once as where a step built them (refresh()).
		local_spaces.build_waiting_spaces(func(_done: int) -> bool: return true)
		if pending.is_empty():
			local_spaces.build_waiting_spaces(func(done: int) -> bool: return done == 0, true)
		at = charge_split(SPACES, at, left)
	left = budget.take(FILL, PRIORITY_FILL)
	var were_retiring: bool = not retiring.is_empty()
	budget.open(&"fill.retire")
	free_retiring(RETIRE_PER_FRAME)
	budget.close(&"fill.retire")
	if were_retiring and retiring.is_empty():
		reserve_rooms()
		reach_preload.after_retiring()
	# What the cache evicted, a few nodes a frame, behind the rooms retiring: a window of 286 rooms freed in the frame
	# that evicted it was the cost `retiring` was made for.
	charge_split(FILL, at, left)
	if cache.evicting_count() > 0:
		budget.open(CACHE_FREE)
		freed_most = maxi(freed_most, free_evicted(delta))
		budget.close()
	make_distant()
	if not stepped and not layout_pending:
		budget.open(ReachPreload.REACH)
		reach_preload.follow_reach()
		budget.close()
		# The rooms within reach, built out of sight behind everything the frame drawn waits for (the rooms drawn, the
		# level being made): nearest first, at the pace ahead_grade() gives the next one.
		at = lap()
		# The surround of an instance's storey near by, gathered a slice a frame (InstanceSurround.prepare_some()).
		if surround.preparing() or reach_preload.surround_waiting():
			budget.open(ReachPreload.SURROUND_AHEAD)
			if not surround.preparing():
				var next: Array = reach_preload.next_surround()
				surround.prepare(catalogue, overlay, self, next[0], int(next[1]))
			surround.prepare_some(Time.get_ticks_usec() + ReachPreload.SURROUND_SLICE_USEC)
			budget.close()
			at = lap()
		# The roots of the spaces the rooms built ahead hold (spaces_ahead), hidden: one a frame whatever the budget
		# says, before the reach's next rooms -- a root is wanted with its room, which stands already.
		if not local_spaces.spaces_ahead.is_empty() and local_spaces.spaces_waiting.is_empty() and pending.is_empty():
			left = budget.take(SPACES, PRIORITY_FILL)
			if local_spaces.build_space_ahead():
				_space_cost = cost_after(_space_cost, Time.get_ticks_usec() - at)
			at = charge_split(SPACES, at, left)
		local_spaces.sweep_if_due()
		# No further ahead of the worker than PLANS_WAITING_MOST rooms: one the window comes to before its plan is made
		# is finished on the main thread (wake()).
		while reach_preload.ahead_waiting() and not _warm_held and pending.is_empty() and not horizon.building \
				and plans.pending() < PLANS_WAITING_MOST and room_due(built, reach_preload.ahead_grade(walking, now_msec), now_msec, true):
			left = budget.take(FILL, PRIORITY_FILL)
			if reach_preload.build_next_ahead(ways_cache):
				built += 1
				note_room_cost(Time.get_ticks_usec() - at, true)
			at = charge_split(FILL, at, left)
	# The bodies of the theoretical mobs in the rooms drawn (RoomMobs.step()): behind everything the rooms wait for.
	if mobs != null and not stepped:
		at = lap()
		left = budget.take(RoomMobs.OWNER, PRIORITY_FILL)
		mobs.step(at + left)
		charge_split(RoomMobs.OWNER, at, left)

## The mobs standing in the rooms where they in theory belong (RoomMobs), or null: off as shipped, when nothing of
## them is read or built. set_theory_mobs() switches it.
var mobs: RoomMobs = null

## Switches the mobs that in theory belong in the rooms on or off, and builds the rooms again where that changes
## what stands in them. Its `resolver` and `yields` are the caller's to set (MapExplorer).
func set_theory_mobs(on: bool) -> void:
	if on == (mobs != null):
		return
	if on:
		mobs = RoomMobs.new()
		add_child(mobs)
		mobs.load_layer()
	else:
		mobs.queue_free()
		mobs = null
	if catalogue != null:
		reload_visuals()

## A room's cost into the running average and the dearest lately; `ahead`: of a room built out of sight, which where
## rooms are built in steps (plans_enabled) costs the main thread a fraction of a room built at once and is counted
## apart, so that neither keeps the other out of a frame it would fit.
func note_room_cost(cost: int, ahead: bool = false) -> void:
	if ahead and plans_enabled:
		_step_cost = cost_after(_step_cost, cost)
		_step_cost_high = maxi(cost, _step_cost_high * 3 / 4)
		return
	_room_cost = cost_after(_room_cost, cost)
	_room_cost_high = maxi(cost, _room_cost_high * 3 / 4)

## How pressing a room is (room_due()): built this frame whatever the budget says; built past the budget only
## FORCED_GAP_MSEC after the last such room; or built only in a frame whose budget it fits.
const GRADE_NOW: int = 0
const GRADE_PACED: int = 1
const GRADE_FITS: int = 2

## Whether one more room may be built in this frame, `built` built already (outside a step's frame, which stream()
## keeps out): any room while the budget has a room's cost left -- and DISTANT_FLOOR_USEC besides while the level drawn
## is being made -- at rest REST_ROOMS at most; and the frame's first room past the budget where it is pressing
## enough (`grade`).
func room_due(built: int, grade: int, now_msec: int, ahead: bool = false) -> bool:
	var stepwise: bool = ahead and plans_enabled
	if budget.mode == FrameBudget.Mode.REST and built >= (REST_ROOMS_IN_STEPS if stepwise else REST_ROOMS):
		return false
	var room: int = (maxi(_step_cost, _step_cost_high) if stepwise else maxi(_room_cost, _room_cost_high)) \
		+ (DISTANT_FLOOR_USEC if horizon.building else 0)
	if budget.take(FILL, PRIORITY_FILL) >= room:
		return true
	if built > 0 or grade == GRADE_FITS:
		return false
	if grade == GRADE_PACED:
		return reach_preload.forced_due(now_msec)
	return true

## How pressing the next room drawn is: at once while the body stands (the window fills as it always did) and for a
## room within two cells of the body; paced for the rest of the window while the body walks.
func view_grade(id: String, walking: bool) -> int:
	if not walking or _filling or not catalogue.rooms.has(current):
		return GRADE_NOW
	var layout: MapLayout = catalogue.layout
	var apart: Vector2 = (layout.centre_of(id) - layout.centre_of(current)).abs()
	return GRADE_NOW if maxf(apart.x, apart.y) <= 2.5 else GRADE_PACED

func _enter_tree() -> void:
	budget.watch(get_tree()) # Each frame timed from its start (FrameBudget's header).
	budget.share() # Whoever has no budget at hand notes its work to this one (FrameBudget.begin()).

func _exit_tree() -> void:
	QuitClock.mark("the window leaves the tree (its children, the cached frames' among them, have)")
	# The plans' jobs still running end before the tree goes: their data is theirs, but a mesh they ask its bounds
	# must not be freed under them. Jobs not yet started are dropped: nothing takes their results up (FIX.190).
	# A quit that ends without the free (QuitExit) does not wait for the plans either.
	# The barriers' worker is stopped whatever the quit: it may wait on the server's queue (BarrierPreload.drain()).
	barrier_preload.drain()
	# The kits' files still being read are waited for, so that none is left to the loader at exit (KitLoad.drain()).
	KitLoad.drain()
	if not QuitExit.planned():
		plans.queue.drain(false)
		QuitClock.mark("the window's plans drained")
	budget.unshare()
	budget.unwatch()
	budget.flush() # The long frames not yet written (FrameBudget's header).
	QuitClock.mark("the window's frame log written")

## The frame's cap by what the window knows (see BODY_ROOM's comment): STEP in the frame refresh() ran in, FILLING
## while most of the window waits or the level drawn is being made over frames, REST otherwise. A refresh() run after
## the window's _process in its frame (a deferred call: Discovery's flush_discovery_refresh()) is not seen as a step:
## that frame keeps the mode it began with, and the room stepped into shows in the log as the body's room, forced.
func frame_mode(stepped: bool) -> FrameBudget.Mode:
	if stepped:
		return FrameBudget.Mode.STEP
	if _filling or horizon.building:
		return FrameBudget.Mode.FILLING
	# Standing, with the camera still, while rooms within reach wait to be built: the frame has the room to fill by,
	# and nothing moves that a frame of 12 ms rather than 6 would show.
	if reach_preload.ahead_waiting() and reach_preload.reach_on():
		if reach_preload.standing_still(Time.get_ticks_msec()):
			return FrameBudget.Mode.FILLING
	return FrameBudget.Mode.REST

## A running average of a piece's cost, `usec` the last one's.
static func cost_after(average: int, usec: int) -> int:
	return (average * 3 + usec) / 4

## Works on the distant map's level being made over frames: the level drawn, which waits for it, at least
## DISTANT_FLOOR_USEC a frame while the window fills (none in a step's frame but what the budget has left), more while
## the budget lasts, drawn once made with the rooms built in detail hidden in it; and with nothing waiting at all, the
## world's ground floor made ahead where the body is elsewhere (MapHorizon), only while the budget has
## PREFETCH_LEAST_USEC left: MapHorizon.make_some() makes one chunk whatever its deadline says.
func make_distant() -> void:
	if catalogue == null:
		return
	var now: int = lap()
	if horizon.building:
		var left: int = budget.take(DISTANT, PRIORITY_DISTANT)
		if left <= 0 and budget.mode == FrameBudget.Mode.STEP:
			return
		var allowed: int = maxi(left, DISTANT_FLOOR_USEC) if budget.mode == FrameBudget.Mode.FILLING else left
		if horizon.make_some(now + allowed):
			distant_made()
		charge_split(DISTANT, now, left)
	elif pending.is_empty() and retiring.is_empty() and cache.evicting_count() == 0:
		var left: int = budget.take(PREFETCH, PRIORITY_PREFETCH)
		if left < PREFETCH_LEAST_USEC:
			return
		if horizon.making_any():
			horizon.make_some(now + left)
		elif active_frame != MapLayout.WORLD or horizon.level != 0:
			horizon.prefetch(catalogue, overlay, origin, 0)
		charge_split(PREFETCH, now, left)

## Charges the time since `since` to `owner`: what was within `left` (what take() gave) as budgeted, the rest -- the
## piece that had to be built whole, or the chunk MapHorizon finishes past its deadline -- as forced. Returns now, for
## the next charge.
func charge_split(owner: StringName, since: int, left: int) -> int:
	var now: int = Time.get_ticks_usec()
	# What a scope inside the stretch took is its owner's already (FrameBudget.attributed since lap()).
	var spent: int = maxi(0, now - since - (budget.attributed - _lap_attributed))
	var within: int = mini(spent, maxi(left, 0))
	budget.spent(owner, within)
	if spent > within:
		budget.spent(owner, spent - within, true)
	_lap_attributed = budget.attributed
	return now

## Starts a stretch charge_split() charges: now, with what the budget has attributed so far kept beside it.
func lap() -> int:
	_lap_attributed = budget.attributed
	return Time.get_ticks_usec()

var _lap_attributed: int = 0

## The level drawn has its batch: the rooms and spaces built in detail are hidden in it, as update_boundaries() does.
func distant_made() -> void:
	var none: Dictionary[String, MapRoomView] = {}
	horizon.sync_details(views if details_shown else none)
	horizon.sync_spaces(local_spaces.space_roots if details_shown else {})

## How many of the rooms waiting in `pending` warm_first_pending() looks at, and of the rooms ahead past the next one
## warm_ahead() reads for their files.
const WARM_PENDING_LOOK: int = 8
const WARM_SCAN_PENDING: int = 16

## The frame's part of the kits' reading (KitWarmer): the reads finished taken, the files of the rooms the window
## builds next (`pending`'s first, `ahead` past its pointer) asked for.
func warm_ahead() -> void:
	warmer.follow(catalogue, overlay)
	warmer.warm_kit()
	warmer.poll()
	var next: Array[String] = []
	next.append_array(pending.slice(0, WARM_SCAN_PENDING))
	next.append_array(reach_preload.upcoming(KitWarmer.LOOK_AHEAD))
	warmer.scan(next)

## Puts at the front of `pending` a room whose kits' files are in memory (KitWarmer.ready_for()), of its first
## WARM_PENDING_LOOK, the order kept otherwise; the body's room is built whatever is read. Whether there is one.
func warm_first_pending() -> bool:
	for index: int in range(mini(WARM_PENDING_LOOK, pending.size())):
		var id: String = pending[index]
		if id == current or warmer.ready_for(id):
			if index > 0:
				pending.remove_at(index)
				pending.push_front(id)
			return true
	return false

## Builds one room waiting in `pending`. Whether it was built. `stepwise` (in_steps()): begun, hidden among the rooms at
## rest with its plan left to a worker (RoomPlans), and woken when that is laid (`waking`, wake_some()).
func build_pending_room(id: String, ways_cache: Dictionary = {}, stepwise: bool = false) -> bool:
	if catalogue == null or not catalogue.drawn(id) or (views.has(id) and not _stale.has(id)):
		return false
	# Waiting for a side it freed (side_stale()): not built again where the room across came back meanwhile.
	if _side_stale.has(id):
		_side_stale.erase(id)
		if not still_wants_side(id):
			_stale.erase(id)
			return false
		rebuilt_for_sides += 1
		rebuilt_for_sides_rooms[id] = int(rebuilt_for_sides_rooms.get(id, 0)) + 1
		# Which walls it shows is looked at with the next pass, wherever it is built (build_all_pending() too).
		_owners_dirty[id] = true
	if stepwise:
		if resting_pool.resting.has(id):
			return false
		resting_pool.resting[id] = make_room(id, ways_cache, active_frame, false, false, true, true)
		created_count += 1
		if not id in resting_pool.waking:
			resting_pool.waking.append(id)
		return true
	renew(id, ways_cache)
	return true

## Whether a room the window draws is built in steps (build_pending_room()): where rooms are (plans_enabled), but the
## room the body is in, and a room a reload left standing, which is shown until the room built again replaces it in
## the same frame (renew()).
func in_steps(id: String) -> bool:
	return plans_enabled and id != current and not _stale.has(id) and not views.has(id)

## The rooms a reload from disk left standing (reload_visuals()' `gradual`), each shown until the room built again in
## its place replaces it (renew()): they are in `views` meanwhile, so that the walls, the distant map's hidden rooms,
## the lids and whatever looks a room up see a whole window.
var _stale: Dictionary[String, bool] = {}

## The one place a room's view leaves `views`: its stale mark goes with it, so `_stale` never holds an id without a
## view (FIX.254; stale_without_view() is the contract check). The caller retires or rests the view itself.
func erase_view(id: String) -> void:
	views.erase(id)
	_stale.erase(id)
	_side_stale.erase(id)

## The ids `_stale` holds that have no view: always empty.
func stale_without_view() -> Array[String]:
	var orphans: Array[String] = []
	for id: String in _stale:
		if not views.has(id):
			orphans.append(id)
	return orphans

## Builds room `id`, the one a reload left standing in its place (_stale) retired in the same frame, so that nothing
## blinks: hidden at once and freed with the rooms retiring.
func renew(id: String, ways_cache: Dictionary = {}) -> void:
	if _stale.has(id) and views.has(id):
		retire(views[id])
		erase_view(id)
		if _welcomed == id:
			_welcomed = ""
		create_room(id, ways_cache)
		if id == current:
			welcome_body()
		# A space standing inside this room (a hut in a yard) hides it where the body is in its cellar: built at the
		# reload, before the room was built again (settle_spaces()).
		for root: LocalSpaceRoot in local_spaces.space_roots.values():
			if bool(root.record.get("inside", false)) and root.outside_room() == id:
				local_spaces.settle_spaces()
				break
		return
	create_room(id, ways_cache)

## Takes down at once the rooms and lids a reload left standing, for whatever cannot wait for them to be built again
## in their turn: the window built again whole. (A frame switched takes them with it: hide_frame().)
func flush_stale() -> void:
	drop_stale_rooms()
	for key: String in roofing.stale_roofs:
		if roofing.roofs.has(key):
			remove_child(roofing.roofs[key])
			roofing.roofs[key].queue_free()
			roofing.roofs.erase(key)
	roofing.stale_roofs.clear()

## Retires the rooms a reload left standing that are still waiting to be built again.
func drop_stale_rooms() -> void:
	for id: String in _stale:
		if views.has(id):
			retire(views[id])
			views.erase(id)
			if _welcomed == id:
				_welcomed = ""
	_stale.clear()
	_side_stale.clear()

## Builds everything waiting at once, as the frames would one or two rooms at a time, and the distant map's level
## the window waits for: for a window made to be looked at straight away, as the tests make them.
func build_all_pending() -> void:
	var woken: Array[String] = resting_pool.wake_some(resting_pool.waking.size(), true)
	if not woken.is_empty():
		update_boundaries_near(woken)
	var ways_cache: Dictionary = {}
	while not pending.is_empty():
		build_pending_room(pending.pop_front(), ways_cache)
	_filling = false
	roofing.settle_stale_roofs()
	local_spaces.build_waiting_spaces(func(_done: int) -> bool: return true, true)
	roofing.build_waiting_ceilings(-1)
	sync_boundaries()
	roofing.sync_dirty_roofs(-1)
	if horizon.finish_making():
		distant_made()

## For the tests only (the game never calls it): the window's streaming done at once, whatever the FrameBudget says --
## what its frames would do a piece at a time (_process()): the walls the rooms a step left show, the ceilings, the
## rooms waiting, the walls beside the rooms built, the lids, the spaces, the rooms retiring, and the distant map's level
## being made or, with nothing else waiting, the world's ground floor made ahead (make_distant()). A test that wants the
## window settled calls it instead of waiting frames for it; tests/frame_budget_smoke.gd tests the frames and the budget
## themselves. Rounds until nothing waits, at most SETTLE_ROUNDS (a level made can leave a floor ahead to make).
func settle_now() -> void:
	for round: int in range(SETTLE_ROUNDS):
		var built: Array[String] = resting_pool.wake_some(resting_pool.waking.size(), true)
		sync_boundaries()
		roofing.build_waiting_ceilings(-1)
		var ways_cache: Dictionary = {}
		while not pending.is_empty():
			var id: String = pending.pop_front()
			if build_pending_room(id, ways_cache):
				built.append(id)
		_filling = false
		roofing.settle_stale_roofs()
		if not built.is_empty():
			update_boundaries_near(built)
		roofing.sync_dirty_roofs(-1)
		local_spaces.build_waiting_spaces(func(_done: int) -> bool: return true, true)
		free_retiring(retiring.size())
		cache.step(-1)
		if catalogue != null and horizon.making_any():
			if horizon.make_some(-1):
				distant_made()
		elif catalogue != null and (active_frame != MapLayout.WORLD or horizon.level != 0) \
				and horizon.prefetch(catalogue, overlay, origin, 0):
			continue
		local_spaces.apply_shells()
		if settled():
			return

const SETTLE_ROUNDS: int = 8

## Whether everything the window draws stands: no room waits to be built, none built in steps waits to be laid and
## woken, and no space waits for its room. What a test waits for before it looks at the rooms drawn: `pending` empty
## said as much until the window's rooms were built in steps (2026-10-02), and says only that every room is begun.
## settled() is this and the lids, the ceilings, the rooms being freed and the distant map besides.
func drawn_whole() -> bool:
	return pending.is_empty() and resting_pool.waking.is_empty() and local_spaces.spaces_waiting.is_empty()

## Whether nothing waits for the window's frames (settle_now()).
func settled() -> bool:
	return pending.is_empty() and resting_pool.waking.is_empty() and roofing.ceilings_pending.is_empty() and local_spaces.spaces_waiting.is_empty() \
		and retiring.is_empty() and roofing.roofs_dirty.is_empty() and _owners_dirty.is_empty() and not horizon.making_any()

## Takes the window from the frame and storey it draws to another: what is drawn is put away, built and hidden, in
## the cache (put_away()), whatever it is; what the cache keeps of the frame and storey wanted is shown again as it
## was left (show_frame()), and otherwise the window draws nothing until its rooms are built, as a window is. Nothing
## is freed here but what the budget evicts, over the frames after. The distant map changes batch in refresh(), and
## keeps the one left for coming back. `id` is the room the window goes to and `wanted` the rooms it will hold: a
## frame kept that shares none of them (Moria by its other gate, the world after a teleport) is given to the cache to
## free rather than shown and retired room by room. Whether a kept frame is shown.
func switch_frame(frame: StringName, storey: int, wanted: Dictionary[String, bool]) -> bool:
	# What is about to be shown is not evicted to make room for what is left: held until the pins are set again.
	revision += 1
	cache.hold(frame, storey)
	put_away(frame == active_frame)
	active_frame = frame
	drawn_storey = storey
	_labelled = ""
	wall_fade.fade_again()
	roofing.lids_changed()
	_whole_pass = false
	var held: FrameCache.Entry = cache.peek(frame, storey)
	if held == null:
		cache.misses += 1
		return false
	# A frame that holds the way out and shares no room with the rooms wanted -- the body in Bree, the eyes on the far
	# side of the world -- stays kept for the way out, and the window builds the rooms wanted beside it (put_away()
	# then retires them rather than replace it).
	if holds_way_out(held) and not shares_room(held, wanted):
		cache.misses += 1
		return false
	return show_frame(cache.take(frame, storey), wanted)

## Whether a frame kept holds a room on the way out of the room drawn or of the body's (pin_way_out()).
func holds_way_out(entry: FrameCache.Entry) -> bool:
	for room: String in _way_out:
		if FrameCache.holds(entry, room):
			return true
	return false

## The rooms the ways out come to (pin_way_out()): the anchors up from the room drawn, and the body's room and the
## anchors up from it while the eyes are elsewhere.
var _way_out: Array[String] = []

## Whether a frame kept holds any of these rooms.
static func shares_room(entry: FrameCache.Entry, rooms: Dictionary[String, bool]) -> bool:
	for id: String in rooms:
		if FrameCache.holds(entry, id):
			return true
	return false

## Whether the pass over every room is still to be run for the frame just shown (show_frame(): the grid switched
## while it was hidden), and the rooms of it retired as it was shown, whose neighbours' walls refresh() looks at.
var _whole_pass: bool = false
var _shown_retired: Array[String] = []

## What the frame drawn is built for, kept with it when it is put away and compared when it is taken up again
## (show_frame()): the map, the overlay and the layout as they stand, the window's origin, what Discovery mode has
## shown so far, and the grid.
func stamp() -> Dictionary:
	var policy: DiscoveryPolicy = catalogue.discovery
	return {"catalogue": catalogue.get_instance_id(), "overlay": overlay.get_instance_id() if overlay != null else 0,
		"version": catalogue.layout.version, "origin": origin, "revision": policy.map_revision, "enabled": policy.enabled,
		"grid": grid_mode}

## Puts what the window draws away in the cache, built and hidden, under its frame and storey; the window then draws
## nothing. Nothing where the window draws nothing. Where the cache
## already keeps that frame and storey with the way out in it (not shown because the eyes went elsewhere in the
## frame: switch_frame()), the one kept stays and what is drawn is taken down instead; any other kept under the key
## gives way to what is drawn (FrameCache.put()). `same_frame`: for another storey of
## the frame, which is then kept whatever its size, as the frame left is where it is small (_left). The rooms at rest
## beside it go with it (hide_frame()), and come back with it.
func put_away(same_frame: bool = false) -> void:
	if views.is_empty() and roofing.roofs.is_empty() and local_spaces.space_roots.is_empty() and masses.is_empty() and resting_pool.resting.is_empty():
		return
	if cache.has(active_frame, drawn_storey) and holds_way_out(cache.peek(active_frame, drawn_storey)):
		take_down()
		return
	# Where memory is tight the rooms at rest do not go into the cache with the frame: a frame on the way out is never
	# evicted, and with its pool it could alone hold the cache over its budget.
	@warning_ignore("integer_division")
	var room: int = maxi(0, cache.low_rooms() / 2 - views.size())
	if resting_pool.resting.size() > room:
		for id: String in resting_pool.resting.keys().slice(0, resting_pool.resting.size() - room):
			retire(resting_pool.resting[id])
			resting_pool.resting.erase(id)
	_left = [active_frame, drawn_storey] if same_frame or views.size() + resting_pool.resting.size() <= LEFT_PIN_MOST else []
	pin_way_out()
	# Its rooms are the cache's now, and no longer the window's own to count beside it.
	cache.reserve(0)
	var frame: StringName = active_frame
	var storey: int = drawn_storey
	var built_for: Dictionary = stamp()
	cache.put(frame, storey, hide_frame(), built_for)

## Takes down what the window draws of its frame: its rooms, to be freed a few at a time, and its lids, spaces and
## masses at once.
func take_down() -> void:
	flush_stale()
	resting_pool.flush_resting()
	for view: MapRoomView in views.values():
		retire(view)
	views.clear()
	for roof: MapRoof in roofing.roofs.values():
		remove_child(roof)
		roof.queue_free()
	roofing.roofs.clear()
	for root: LocalSpaceRoot in local_spaces.space_roots.values():
		remove_child(root)
		root.queue_free()
	local_spaces.space_roots.clear()
	for mass: Node3D in masses.values():
		remove_child(mass)
		mass.queue_free()
	masses.clear()
	_owners_dirty.clear()
	roofing.roofs_dirty.clear()
	_welcomed = ""
	wall_fade.forget_covers()
	roofing.ceilings_pending.clear()
	local_spaces.spaces_waiting.clear()

## Whether the cache's budget follows the machine's memory (MemoryBudget): set in configure() and read again every
## MemoryBudget.REFRESH_SECONDS. Off for a test that sets the cache's budget by hand.
var follow_memory: bool = true
var _budget_wait: float = 0.0
## The room budget last told of in the log (follow_budget()).
var _budget_told: int = -1
## Whether the nodes the cache evicted are freed faster than usual: the RAM available is under the low-water mark
## (follow_budget()).
var _free_fast: bool = false
## What the cache evicted is freed by the clock, not by the frame: FREE_PER_SECOND nodes a second (3 a frame at 60
## frames a second, as the rooms retiring are; more a frame where the frames are slow, so that a window drawn once a
## second still empties the list), FREE_FAST_PER_SECOND while the machine is short of memory; never more than
## FREE_MOST in a frame, nor for longer than FREE_USEC of it (FREE_FAST_USEC), one node at least.
const FREE_PER_SECOND: float = 180.0
const FREE_FAST_PER_SECOND: float = 1440.0
const FREE_MOST: int = 24
const FREE_USEC: int = 1500
const FREE_FAST_USEC: int = 4000
var _free_owed: float = 0.0
## The most rooms the cache held this session (MemoryBudget.plan()'s `held_most`): the heap they took stays the game's.
var rooms_held_most: int = 0
## The most nodes the cache freed in one frame, for the tests and the probe.
var freed_most: int = 0

## Reads the machine's memory again and brings the cache's budget to it (MemoryBudget.read(), apply()): it shrinks
## as the RAM available does, the frames evicted freed a few nodes a frame as ever, and grows again when memory
## comes free. Under the low-water mark everything but the way out is dropped and freed at once. One line in the
## log when it shrinks by a tenth or more, or drops everything; none for growing.
func follow_budget() -> void:
	budget.open(CACHE_BUDGET)
	follow_budget_now()
	budget.close()

func follow_budget_now() -> void:
	_budget_wait = MemoryBudget.REFRESH_SECONDS
	var held_now: int = cache.rooms_held + cache.reserved_rooms
	rooms_held_most = maxi(rooms_held_most, held_now)
	var facts: Dictionary = MemoryBudget.read(held_now, {}, rooms_held_most)
	var done: Dictionary = MemoryBudget.apply(cache, facts)
	# Under the low-water mark everything not pinned is let go of at once, and freed over the frames after, more of
	# it a frame than usual while the machine is short (stream()): freed in this frame, a few thousand rooms were one
	# frame of seconds, the very hang the eviction is there to prevent.
	_free_fast = bool(done["low"])
	# Nothing is built ahead while memory is short; what the reach may hold follows the budget (note_memory()).
	reach_preload.note_memory(facts, done)
	var rooms: int = int(facts["rooms"])
	if _budget_told < 0 or rooms > _budget_told:
		_budget_told = rooms
	if (bool(done["low"]) and int(done["evicted"]) > 0) or rooms * 10 <= _budget_told * 9:
		_budget_told = rooms
		print("%s; it shrank, %d frames evicted" % [MemoryBudget.words(facts), int(done["evicted"])])

## The frames never evicted: those on the way out of the room drawn and of the room the body is in (`body_pin`),
## each at the storey its way out comes to and where what is kept of it holds the room the way out comes to, and the
## frame last left where it is small (_left).
func pin_way_out() -> void:
	if catalogue == null:
		return
	var layout: MapLayout = catalogue.layout
	var frames: Array[StringName] = []
	var storeys: Dictionary[StringName, int] = {}
	var every: Dictionary[StringName, bool] = {}
	var pinned: Array = []
	_way_out.clear()
	for room: String in [current, body_pin]:
		var at: String = room
		var steps: int = 0
		while catalogue.rooms.has(at) and steps < 16:
			var frame: StringName = layout.frame_of(at)
			var storey: int = key_storey(at)
			# Not a window of the frame kept somewhere else in it: that is no way out (the body jumped away from it).
			var held: FrameCache.Entry = cache.peek(frame, storey)
			if held == null or FrameCache.holds(held, at):
				pinned.append([frame, storey])
			if at != current and not at in _way_out:
				_way_out.append(at)
			if frame == MapLayout.WORLD or layout.space(frame).is_empty():
				break
			at = str(layout.front_way(frame).get("room", ""))
			steps += 1
	if not _left.is_empty():
		pinned.append(_left)
	# What the window is about to show: the frames of the spaces standing among the rooms it holds (the town whose
	# gate is in sight), each at its entrance's storey. Evicted at the gate, the town was built again on the step in.
	for space: StringName in at_hand():
		var entrance: String = str(layout.front_way(space).get("to", ""))
		if catalogue.rooms.has(entrance) and layout.frame_of(entrance) == space:
			pinned.append([space, key_storey(entrance)])
	for pin: Array in pinned:
		var frame: StringName = pin[0]
		if not frame in frames:
			frames.append(frame)
			storeys[frame] = int(pin[1])
		elif storeys.get(frame, int(pin[1])) != int(pin[1]):
			every[frame] = true
	# A frame wanted at two storeys is kept at every one.
	for frame: StringName in every:
		storeys.erase(frame)
	cache.pin(frames, storeys)

## Frees some of the nodes the cache evicted, as many as this frame owes (see FREE_PER_SECOND). Behind the rooms
## retiring, which come first, but not waiting for them: while a walk goes on they never run out, and the evicted were
## never freed. Returns how many it freed.
func free_evicted(delta: float) -> int:
	_free_owed = minf(_free_owed + delta * (FREE_FAST_PER_SECOND if _free_fast else FREE_PER_SECOND), float(FREE_MOST))
	var count: int = int(_free_owed)
	if count <= 0:
		return 0
	var freed: int = cache.step(count, Time.get_ticks_usec() + (FREE_FAST_USEC if _free_fast else FREE_USEC))
	_free_owed -= float(freed)
	if cache.evicting_count() == 0:
		_free_owed = 0.0
	return freed

## The rooms the window holds, and will once it has filled, with those at rest beside it and those hidden and waiting
## to be freed (they hold their memory until they are): counted against the budget the frames kept share
## (FrameCache.reserve()).
func reserve_rooms() -> void:
	cache.reserve(rooms_held_here())

func rooms_held_here() -> int:
	return maxi(views.size(), desired.size()) + resting_pool.resting.size() + retiring.size()

## The spaces drawn in a frame of their own whose main way's room (MapLayout.front_way()) the window holds or will hold (`desired`): the frames
## a step may take the window into next (pin_way_out()).
func at_hand() -> Array[StringName]:
	var found: Array[StringName] = []
	if catalogue == null or desired.is_empty():
		return found
	var layout: MapLayout = catalogue.layout
	var holding: Dictionary[String, bool] = {}
	for id: String in desired:
		holding[id] = true
	for space: StringName in local_spaces.held_spaces(holding):
		if not layout.miniature_space(space) and holding.has(str(layout.front_way(space).get("room", ""))):
			found.append(space)
	return found

const DOOR_WAYS: Array[String] = ["north", "east", "south", "west", "up", "down"]

## Hides what the window draws of its frame, every room at rest (put_to_rest()) and nothing freed, and hands it back as a
## FrameState: the rooms drawn and those at rest beside them, the lids, the spaces' roots, the masses, the rooms and lids a
## reload left standing, those whose walls and lids still wait to be looked at and the rooms with a wall faded, which go
## with it; the window then draws nothing until show_frame() or its rooms are built.
func hide_frame() -> FrameState:
	# The roots at rest go with the frame among its roots, hidden as they all are there: show_frame() takes them back
	# and sync_spaces() puts to rest again those the window does not stand for.
	for space: StringName in local_spaces.resting_spaces:
		local_spaces.space_roots[space] = local_spaces.resting_spaces[space]
	local_spaces.resting_spaces.clear()
	local_spaces.spaces_ahead.clear()
	var kept := FrameState.new(active_frame)
	stash(kept)
	# At rest (put_to_rest()): what the body's stay and the camera left is on a few rooms only -- the room labelled and
	# the body's, the room of a miniature lit, the bridge seen through, the covered bridge -- so those are put to
	# rest, and the others only hidden: the whole of it for each of the world's 286 rooms was the step's time.
	for id: String in [_labelled, _welcomed, current]:
		if views.has(id):
			resting_pool.put_to_rest(views[id])
	# The marks on the floor round the body go off with it, to be shown round wherever it is when the frame is drawn again.
	for id: String in _marked:
		if views.has(id):
			RoomExits.set_exit_marks_visible(views[id], false)
	_marked = {}
	_marked_for = ""
	for id: int in wall_fade.covers():
		var node: Node = instance_from_id(id) as Node if id != 0 else null
		while node != null and is_instance_valid(node) and not node is MapRoomView:
			node = node.get_parent()
		if node is MapRoomView and views.get((node as MapRoomView).id) == node:
			resting_pool.put_to_rest(node as MapRoomView)
	# The rooms with a wall faded go with it (`faded`), to be put right when it is drawn again; every wall is looked at
	# afresh then anyway (switch_frame() forgets what the walls were faded for).
	for view: MapRoomView in views.values():
		view.visible = false
	for roof: MapRoof in roofing.roofs.values():
		roof.visible = false
	for root: LocalSpaceRoot in local_spaces.space_roots.values():
		root.visible = false
	for mass: Node3D in masses.values():
		mass.visible = false
	restore(FrameState.new(active_frame))
	_welcomed = ""
	wall_fade.forget_covers()
	roofing.ceilings_pending.clear()
	local_spaces.spaces_waiting.clear()
	resting_pool.waking.clear()
	return kept

## Writes what the window and its subsystems hold of the frame drawn into `state` (the dictionaries themselves, not
## copies): each part stashes its own (ARCH.14). The reach preload's `ahead` is not among them: only a frame made for rooms
## built ahead has it (ReachPreload.build_ahead()).
func stash(state: FrameState) -> void:
	state.views = views
	state.masses = masses
	state.stale = _stale
	state.owners_dirty = _owners_dirty
	state.side_stale = _side_stale
	resting_pool.stash(state)
	roofing.stash(state)
	local_spaces.stash(state)
	wall_fade.stash(state)

## Takes what `state` holds as what the window and its subsystems hold of the frame drawn: the reverse of stash(). With a
## new FrameState it is the window going on with nothing drawn once its frame is put away; what the cache's entry for a
## frame not yet drawn begins as is a FrameState too (ReachPreload.build_ahead()). The reach preload's `ahead` and the
## resting pool's stamp are for show_frame() alone.
func restore(state: FrameState) -> void:
	views = state.views
	masses = state.masses
	_stale = state.stale
	# A room of the frame shown again that waited for a side it freed still waits for it alone: built again only if the
	# window still shows that side when its turn comes (build_pending_room(), still_wants_side()).
	_side_stale = state.side_stale
	_owners_dirty = state.owners_dirty
	resting_pool.restore(state)
	roofing.restore(state)
	local_spaces.restore(state)
	wall_fade.restore(state)

## Draws a frame the cache kept again, as it was left, if it still stands for what the window draws: its stamp is
## compared (stamp()), and what changed while it was hidden is taken in, as level 0 takes a change in rather than
## being made again:
##   - another map, overlay object, layout or origin, or Discovery mode switched or read again since: it is not
##     shown (the cache frees it; another map or origin frees everything kept);
##   - no room of it among the rooms `wanted`: not shown either;
##   - rooms found in Discovery mode since (DiscoveryPolicy.changes_since()), and the rooms beside them
##     (discovery_beside()), and the rooms a change named while it was hidden (rebuild_rooms(), the entry's
##     `dirty`): each stays shown until the room built again in its place replaces it (_stale, renew()), nearest
##     first under the budget, as after a reload from disk; more than a quarter of it, or a frame marked stale
##     whole, and every room and lid of it is, its spaces and masses built again at once;
##   - a frame kept through a relayout (reload_visuals()): a room no longer where the layout places it is retired;
##   - the grid switched: the pass over every room is run again (_whole_pass).
## The window's own rooms must have gone first. Whether it is shown.
func show_frame(entry: FrameCache.Entry, wanted: Dictionary[String, bool]) -> bool:
	var policy: DiscoveryPolicy = catalogue.discovery
	var now: Dictionary = stamp()
	var was: Dictionary = entry.stamp
	if was.get("catalogue") != now["catalogue"] or was.get("origin") != now["origin"]:
		cache.discard(entry)
		cache.drop_all()
		return false
	if was.get("overlay") != now["overlay"] or was.get("version") != now["version"] or was.get("enabled") != now["enabled"] \
			or int(was.get("revision", -1)) < policy.configured_at:
		cache.discard(entry)
		return false
	if not shares_room(entry, wanted):
		cache.discard(entry)
		return false
	# The rooms at rest beside it come back with it, at rest still: refresh() wakes those the window wants.
	restore(entry.state)
	resting_pool.stamp(policy.map_revision)
	reach_preload.restore(entry.state)
	# What changed while it was hidden.
	var again: Dictionary[String, bool] = entry.dirty.duplicate()
	if int(was.get("revision", -1)) < policy.map_revision:
		# The rooms found and the rooms a secret way was found in, and every room beside them or that they lead to
		# (DiscoveryNeighbours.beside(): the room a secret way leads to shows it too, and the change names only the room it was
		# found in).
		var found: Array[String] = []
		for change: Array in policy.changes_since(int(was.get("revision", -1))):
			var room: String = str(change[2])
			if not room in found:
				found.append(room)
			again[room] = true
		for room: String in DiscoveryNeighbours.beside(catalogue, found):
			again[room] = true
		# A lid whose building grew or shrank with the rooms drawn, under the key it had: built again when synced.
		for key: String in roofing.roofs:
			var lid: MapRoof = roofing.roofs[key]
			var cluster: Dictionary = MapBuildings.on_level(buildings.building(key), int(lid.get_meta("level", horizon.level)), int(lid.get_meta("level", horizon.level)), catalogue.layout)
			var rooms: Array = cluster.get("rooms", [])
			if rooms.size() != lid.rooms.size() or rooms.any(func(room: Variant) -> bool: return not str(room) in lid.rooms):
				roofing.stale_roofs[key] = true
	var held: int = 0
	for id: String in again:
		if views.has(id):
			held += 1
	# A room at rest that changed is not worth keeping: it is built again when the window, or the reach, wants it.
	var gone: Array[String] = []
	gone.assign(again.keys())
	resting_pool.retire_resting(gone)
	if entry.stale or held * 4 > views.size():
		resting_pool.flush_resting()
		for id: String in views:
			_stale[id] = true
		for key: String in roofing.roofs:
			roofing.stale_roofs[key] = true
		for root: LocalSpaceRoot in local_spaces.space_roots.values():
			remove_child(root)
			root.queue_free()
		local_spaces.space_roots.clear()
		for mass: Node3D in masses.values():
			remove_child(mass)
			mass.queue_free()
		masses.clear()
	else:
		for id: String in again:
			if views.has(id):
				_stale[id] = true
	if bool(was.get("relaid", false)):
		for id: String in views.keys():
			if not catalogue.drawn(id) or not views[id].transform.is_equal_approx(placement(id)):
				retire(views[id])
				erase_view(id)
				_shown_retired.append(id)
		for id: String in resting_pool.resting.keys():
			if not catalogue.drawn(id) or not resting_pool.resting[id].transform.is_equal_approx(placement(id)):
				retire(resting_pool.resting[id])
				resting_pool.resting.erase(id)
	_whole_pass = was.get("grid") != now["grid"]
	# Its walls are looked at afresh, the camera having moved since they were last faded (switch_frame() forgets what
	# they were faded for), and those left faded are put right whether or not they could fade now (_faded_rooms).
	for id: String in views.keys():
		var view: MapRoomView = views[id]
		# A room the window does not want where the body now is stays hidden and goes to the rooms at rest (it is at
		# rest as it was put away): shown and put to rest again by refresh(), a frame come back to far from where it
		# was left was hundreds of rooms shown and hidden in the step. Its neighbours' walls are looked at (refresh()).
		if not wanted.has(id) and not _stale.has(id):
			views.erase(id)
			resting_pool.resting[id] = view
			_shown_retired.append(id)
			continue
		view.visible = details_shown and not local_spaces.under_shell(id)
		# Its ceiling as the first-person view now wants it, which may have been toggled while it was hidden.
		if view.ceiling != null:
			view.set_ceiling(roofing.ceilings)
		elif roofing.ceilings and view.sky != RoomSky.OPEN:
			roofing.ceilings_pending.append(view.id)
	for roof: MapRoof in roofing.roofs.values():
		roof.visible = true
	for root: LocalSpaceRoot in local_spaces.space_roots.values():
		root.visible = details_shown
	for mass: Node3D in masses.values():
		mass.visible = details_shown
	return true

## A place the window builds over many frames: a frame it has drawn before and no longer keeps (evicted, or never
## kept), or one entered for the first time. Its rooms come nearest first under the frame's budget, never at once, so
## while they come the player is told what is going on: `rooms` rooms of `place` are to be built (building_place),
## and that they are (place_built), with how long it took. Also said on the command line.
signal building_place(place: String, rooms: int)
signal place_built(place: String, rooms: int, milliseconds: int)
## From how many rooms waiting a place is told of: at a room or two a frame, a second or more of building.
const NOTICE_ROOMS: int = 30
var _building: String = ""
var _building_rooms: int = 0
var _building_started: int = 0

## Tells of the place being built where a frame newly drawn (`fresh`) has many rooms waiting (refresh()).
func note_building(fresh: bool) -> void:
	if not fresh or pending.size() < NOTICE_ROOMS or catalogue == null:
		return
	var place: String = place_name(active_frame)
	if place == _building:
		return
	_building = place
	_building_rooms = pending.size()
	_building_started = Time.get_ticks_msec()
	print("Building %s: %d rooms, over the next frames..." % [place, _building_rooms])
	building_place.emit(place, _building_rooms)

## Tells that the place told of is built, once nothing waits (stream()).
func note_built() -> void:
	if _building.is_empty():
		return
	var took: int = Time.get_ticks_msec() - _building_started
	print("Built %s: %d rooms in %d ms." % [_building, _building_rooms, took])
	place_built.emit(_building, _building_rooms, took)
	_building = ""

## What a frame is called in a notice: the name of the room its space is entered by, or "the land" for the world.
func place_name(frame: StringName) -> String:
	if frame == MapLayout.WORLD or catalogue == null:
		return "the land"
	var record: Dictionary = catalogue.layout.space(frame)
	var named: String = str(record.get("name", ""))
	if not named.is_empty():
		return named
	var front: Dictionary = catalogue.layout.front_way(frame)
	for key: String in ["to", "room"]:
		var room: String = str(front.get(key, ""))
		if catalogue.rooms.has(room) and catalogue.mapped(room):
			return str(catalogue.rooms[room].get("name", "a place"))
	return "a place"

## Whether the next refresh() builds every space of the window at once (reload_visuals()).
var _spaces_at_once: bool = false

## The rooms the window holds round a room (docs/current/map-layout.md, "Rooms as rectangles"): the room first, then every
## room of its frame and storey whose rectangle meets the square `reach` units either way of its rectangle's
## centre (MapLayout.near_point(), nearest ring of cells first), at most `limit`, no deathtraps. By units, not
## cells: small rooms cost less, a long room its length. For rooms of whole cells the 17 by 17 cells it held.
## On a storey that stands over its town (FIX.71, floor_storey()) the rooms of each storey under it down to the
## town's follow, the same way, its own first: the wall walk stands on its town, not alone on bare land. A storey of the
## world over the ground likewise draws the ground under it (FIX.211): the Treetop Enclave stands over its grove.
## From a room of open water drawn with its banks' storey (shown_storey(), FIX.908 R6) that storey comes first, the
## water's own after it: the town over the river is drawn from the river.
func window_rooms(around: String, reach: float) -> Array[String]:
	var layout: MapLayout = catalogue.layout
	var result: Array[String] = [around]
	# Past the window's own square (a whole storey, storey_reach()) it holds as many as such a storey may have.
	var most: int = maxi(limit, WHOLE_STOREY_MOST) if reach > EYES_REACH * Grid.SIZE and storey_reach(around) > 0 else limit
	var storey: int = layout.storey_of(around)
	var levels: Array[int] = []
	# From the highest storey drawn (shown_storey(): the banks' over a river, FIX.908 R6) down to the lowest.
	levels.assign(range(shown_storey(around), floor_storey(around) - 1, -1))
	# Through the character's own eyes in a space that shows what lies below (Storeys.below_shown()), the storeys OVER
	# the body's too, after its own: from the floor of a shaft one looks up at the turns overhead (the user on the
	# chasm of Unqalome, 2026-10-08: "from below the player sees UP the shaft, not a slab"). Never for the map's
	# camera, which looks down: the turns overhead would cover the body.
	if regime == ViewRegime.EYES and Storeys.below_shown(layout, layout.frame_of(around)):
		var above: Array[int] = []
		above.assign(range(storey + 1, Storeys.highest_storey(layout, layout.frame_of(around)) + 1))
		levels = levels.slice(0, 1) + above + levels.slice(1)
	for level: int in levels:
		for candidate: String in RectIndex.near_point(layout, layout.centre_of(around), reach / Grid.SIZE, layout.frame_of(around), level):
			if result.size() >= most:
				break
			if candidate != around and not layout.deathtrap(candidate):
				result.append(candidate)
	return result

## Whether a room stands over the body's head in a space that shows what lies below (Storeys.below_shown()): more than
## half a storey over the floor the body stands on. Such a room's ceiling is seen only from UNDER its floor (a floor is
## drawn from above alone), where it is a vault hung in the shaft: from the floor of the chasm of Unqalome the rooms of
## the last turn, 15 overhead, showed theirs ("looking up from the floor there is a ceiling, not the shaft", the
## pictures of 2026-10-08). MapRoomView.overhead; asked again at every step there (refresh()).
func over_head(id: String) -> bool:
	if catalogue == null or current.is_empty() or not catalogue.rooms.has(id) or not catalogue.rooms.has(current):
		return false
	var layout: MapLayout = catalogue.layout
	if layout.frame_of(current) != layout.frame_of(id) or not Storeys.below_shown(layout, layout.frame_of(id)):
		return false
	return layout.ground.stand_height(id) > layout.ground.stand_height(current) + Grid.LEVEL_HEIGHT * 0.5

## The storey the window keeps a room's frame drawn round, and puts it away under (FrameCache's key, `drawn_storey`):
## the room's own storey, or, for a storey of an instance that stands over its town -- a wall walk, a roof, a tower
## top, an observation post, the upper floors over the streets -- the town's storey under it (Storeys.town_base()).
## FIX.71: Atop the City Wall (1710), up from Rampart Road (1611) in the Grey Havens, was drawn alone, a walled box on
## bare land, since the window drew one storey at a time. One key for every room of a storey, so that a room is kept
## in one frame put away and no other (FrameCache's `_room_entry`): a step up from the street onto the wall switches
## nothing, the wall's rooms at rest beside the town until then; the body's storey says which of them are drawn
## (window_rooms()). Kept by frame and storey for the layout, the map and the overlay it was worked out for.
## In the world a storey over the ground -- up a tree, a flet, a talan, a pass a storey up -- is kept under the
## ground's, storey 0, and drawn from it up (FIX.211): the Treetop Enclave (110653), a storey over the Dense Grove
## (110643) by hand since FIX.111, was drawn alone, the grove and the forest round it put away under storey 0.
## A storey under the ground (a cave, underwater, under a bridge) keeps its own, as it always did.
func key_storey(id: String) -> int:
	var layout: MapLayout = catalogue.layout
	var storey: int = layout.storey_of(id)
	var frame: StringName = layout.frame_of(id)
	if frame == MapLayout.WORLD:
		return 0 if storey > 0 else storey
	return storey_key(frame, storey)

## key_storey() for a storey of an instance: its town's (town_base()), or, where a room of open water on it is drawn with
## its banks' storey (bank_rooms(), FIX.908 R6), the key of that storey: the river under Tharbad's bridges is kept with
## the town over it, so that a step from the street down to the water switches nothing, and a room is kept under one
## key only (the river's storey's rooms are drawn from the water with the town's).
func storey_key(frame: StringName, storey: int, depth: int = 0) -> int:
	if depth < 16 and not bank_rooms(frame, storey).is_empty():
		return storey_key(frame, storey + 1, depth + 1)
	return town_base(frame, storey)

## Storeys.town_base() of a storey of an instance, kept (_town_bases).
func town_base(frame: StringName, storey: int) -> int:
	var bases: Dictionary = storey_answers(_town_bases, frame)
	if not bases.has(storey):
		bases[storey] = Storeys.town_base(catalogue, overlay, catalogue.layout, frame, storey)
	return bases[storey]

## Storeys.bank_rooms() of a storey of an instance, kept (_bank_rooms): its rooms of open water drawn with their banks' storey.
func bank_rooms(frame: StringName, storey: int) -> Dictionary:
	var banked: Dictionary = storey_answers(_bank_rooms, frame)
	if not banked.has(storey):
		banked[storey] = Storeys.bank_rooms(catalogue, overlay, catalogue.layout, frame, storey)
	return banked[storey]

## The highest storey the window draws with the body in a room (window_rooms()): its own, or the next one up for a room
## of open water drawn with its banks' storey (Storeys.bank_rooms(), FIX.908 R6): from the Greyflood the town over both
## banks, its bridges and quays are drawn, the distant map and the lids are the banks' storey's, and the frame's land
## is not cut under the banks (surround_storey()).
func shown_storey(id: String) -> int:
	var layout: MapLayout = catalogue.layout
	var storey: int = layout.storey_of(id)
	var frame: StringName = layout.frame_of(id)
	if frame == MapLayout.WORLD or not bank_rooms(frame, storey).has(id):
		return storey
	return storey + 1

## The answers by storey kept for one frame in `kept` (_town_bases, _bank_rooms), all of them dropped where the layout,
## the map or the overlay they were worked out for changed.
func storey_answers(kept: Dictionary, frame: StringName) -> Dictionary:
	var overlay_id: int = overlay.get_instance_id() if overlay != null else 0
	var layout: MapLayout = catalogue.layout
	if layout.version != _town_version or catalogue.get_instance_id() != _town_catalogue or overlay_id != _town_overlay:
		_town_bases.clear()
		_bank_rooms.clear()
		_town_version = layout.version
		_town_catalogue = catalogue.get_instance_id()
		_town_overlay = overlay_id
	if not kept.has(frame):
		kept[frame] = {}
	return kept[frame]

## The lowest storey drawn with the body in a room: its town's (town_base(); key_storey() in the world), but its own for a room under rock, which draws
## its storey alone as it always did (a cell, a cellar of the castle beside the battlements, a cave). Under rock as it
## is drawn (RoomSky.look_sky_of()): which storeys are drawn is the look's, not the layout's; the Old Castle's Dungeons
## (4008), under rock by their `look_sky` alone, took the gate's storey under them, whose rock and land stood over
## their rooms (MAPEDIT.34, the user 2026-10-15: "some terrain covered the rooms completely").
## In a space that shows what lies below (Storeys.below_shown()) the space's lowest storey, under rock too: there the
## cave's levels are drawn from the body's down.
func floor_storey(id: String) -> int:
	var storey: int = catalogue.layout.storey_of(id)
	var frame: StringName = catalogue.layout.frame_of(id)
	# The town's storey under it, not its key: a river's storey is kept with its banks' (storey_key()), drawn from its own down.
	var base: int = key_storey(id) if frame == MapLayout.WORLD else town_base(frame, storey)
	if base == storey:
		return storey
	if Storeys.below_shown(catalogue.layout, catalogue.layout.frame_of(id)):
		return base
	if RoomSky.look_sky_of(catalogue, overlay, id) == RoomSky.UNDERGROUND:
		return storey
	return base

## The storey the instance's surround is made for with the body in a room (InstanceSurround.follow()): the lowest
## drawn (floor_storey(), the town's under a wall walk, whose ground the wall stands on); but the body's own in a space
## that shows what lies below (Storeys.below_shown()), as before the word: the rock stands round the storey the body is
## on, and its holes -- the void's, where a fall's rectangle is cut out -- are what the storeys below are seen through.
## A frame with a land of the bake's (FrameLand, FEAT.231) stands on it from its lowest storey: only the rock is the body's storey's.
func surround_storey(id: String) -> int:
	var frame: StringName = catalogue.layout.frame_of(id)
	if Storeys.below_shown(catalogue.layout, frame):
		return catalogue.layout.storey_of(id)
	return shown_storey(id) if FrameLandFile.has(frame) else floor_storey(id)

## key_storey()'s answers by frame, each by storey, and the layout's version, the map and the overlay they were
## worked out for: asked for every room of the reach at every search, so no key is made per call.
var _town_bases: Dictionary[StringName, Dictionary] = {}
## bank_rooms()' answers by frame, each by storey, kept with _town_bases.
var _bank_rooms: Dictionary[StringName, Dictionary] = {}
var _town_version: int = -1
var _town_catalogue: int = 0
var _town_overlay: int = 0

## How far round a room the window builds rooms in detail, in cells (times Grid.SIZE for units):
## `radius`, or less while the eyes are the camera; in an instance whose storey is small enough, the whole storey
## (storey_reach()).
func reach_for(id: String) -> int:
	if catalogue == null or not catalogue.rooms.has(id):
		return radius
	if regime != ViewRegime.EYES:
		return maxi(radius, storey_reach(id))
	var inside: bool = RoomSky.look_sky_of(catalogue, overlay, id) != RoomSky.OPEN
	return mini(radius, EYES_REACH_INSIDE if inside else EYES_REACH)

## How far round a room of an instance the window reaches to hold every room of its storey, in cells, where the
## storey has no more rooms than WHOLE_STOREY_MOST (or `limit`, if larger); 0 in the world and in a larger storey. Past `radius` the
## distant map drew a town's far streets as flat grey cells with no walls (Fornost Erain, Tharbad, every instance wider
## than 17 cells); the user chose "Inside a town instance, build the whole storey in detail instead of handing far rooms
## to the distant map, so the town is paved and walled to its edge" (2026-10-02). The storey's count and box are kept
## by frame, storey and layout version.
func storey_reach(id: String) -> int:
	var layout: MapLayout = catalogue.layout
	var frame: StringName = layout.frame_of(id)
	if frame == MapLayout.WORLD:
		return 0
	# The storeys drawn with it (window_rooms()): its own or its banks' (shown_storey()), and those under it down to its town's (FIX.71), as one.
	var storey: int = shown_storey(id)
	var low: int = floor_storey(id)
	var key: String = "%s|%d|%d|%d|%d" % [frame, storey, low, layout.version, limit]
	if not _storey_boxes.has(key):
		var rooms: Dictionary[String, bool] = {}
		var box := Rect2i()
		var index: Dictionary = layout.index_of(frame)
		for cell: Vector3i in index:
			if cell.z > storey or cell.z < low:
				continue
			for room: String in index[cell]:
				rooms[room] = true
			box = Rect2i(cell.x, cell.y, 1, 1) if box.size == Vector2i.ZERO else box.expand(Vector2i(cell.x, cell.y)).expand(Vector2i(cell.x + 1, cell.y + 1))
		if _storey_boxes.size() > 64:
			_storey_boxes.clear()
		_storey_boxes[key] = box if rooms.size() <= maxi(limit, WHOLE_STOREY_MOST) else Rect2i()
	var whole: Rect2i = _storey_boxes[key]
	if whole.size == Vector2i.ZERO:
		return 0
	var middle: Vector2 = layout.centre_of(id)
	return ceili(maxf(maxf(middle.x - whole.position.x, whole.end.x - middle.x), maxf(middle.y - whole.position.y, whole.end.y - middle.y)))
## The boxes storey_reach() found, by its key; an empty box for a storey too large to hold whole.
var _storey_boxes: Dictionary[String, Rect2i] = {}

## The closed building masses in the frame's holes near the room: built as it comes near them, taken down as it goes.
func sync_masses(id: String) -> void:
	var layout: MapLayout = catalogue.layout
	var centre: Vector3i = layout.cell_of(id)
	var near_holes: Dictionary[Vector3i, bool] = {}
	var reach: int = reach_for(id)
	# In a cave's frame (SpaceFloor) a cell its rooms left is rock, which the surround closes: Goblin-town had three tiled houses
	# standing in the cave. Nor in a palisaded village entered as an instance: the white box under a lid stood as Bree's house
	# among the Dunlending huts of 12998 (the user, 2026-11-07).
	var houses: bool = SpaceFloor.of_space(layout, active_frame) != SpaceFloor.CAVE \
		and not (Settlements.ring_on_footprint(layout, active_frame) and Settlements.palisaded_space(catalogue, overlay, layout, active_frame))
	# On every storey the window draws, from the town's under a wall walk up to the body's (FIX.71), or its banks' (FIX.908 R6).
	var low: int = mini(centre.z, floor_storey(id))
	var top: int = shown_storey(id)
	for cell: Vector3i in SpaceNesting.holes(layout, active_frame):
		if houses and cell.z <= top and cell.z >= low and maxi(absi(cell.x - centre.x), absi(cell.y - centre.y)) <= reach \
				and catalogue.discovery.hole_drawn(catalogue, active_frame, cell):
			near_holes[cell] = true
	for cell: Vector3i in masses.keys():
		if near_holes.has(cell):
			continue
		var old: Node3D = masses[cell]
		remove_child(old)
		old.queue_free()
		masses.erase(cell)
	for cell: Vector3i in near_holes:
		if not masses.has(cell):
			var mass: Node3D = build_mass(cell)
			mass.visible = details_shown
			masses[cell] = mass

## A closed building standing in a hole of the frame: walls to the eaves under a lid of its own,
## and no door. It stands in for what the filler will build there.
func build_mass(cell: Vector3i) -> Node3D:
	var mass := Node3D.new()
	mass.name = "VacatedMass_%d_%d_%d" % [cell.x, cell.y, cell.z]
	mass.set_meta("vacated_cell", cell)
	# Why it stands here: a room of this frame stood in the cell on MMapper's grid and the local
	# layout took it away, into a space of its own or onto another storey.
	mass.set_meta("origin", "vacated")
	mass.set_meta("evidence", "a room of %s stood in this cell and now stands elsewhere" % ("the world" if active_frame == MapLayout.WORLD else str(active_frame)))
	add_child(mass)
	var step: Vector3i = cell - origin
	# In the world it stands on the land there (the world surface).
	var land: float = catalogue.layout.ground.at_cell(cell) if active_frame == MapLayout.WORLD else 0.0
	mass.position = Vector3(step.x * Grid.SIZE, step.z * Grid.LEVEL_HEIGHT + land, -step.y * Grid.SIZE)
	var flank: String = ""
	var flanking: Array = []
	for side: int in range(4):
		var beyond: Vector3i = cell + Grid.OFFSETS[side]
		for room: String in catalogue.layout.taken_by(RectIndex.cell_rect(beyond), active_frame, beyond.z):
			flanking.append(room)
			if flank.is_empty():
				flank = room
	var colours: Array = Palette.for_room(overlay.resolve(catalogue, flank) if not flank.is_empty() else {})
	var tint: Color = (colours[0] as Color).lerp(Color.WHITE, 0.35)
	var walls := MeshInstance3D.new()
	walls.name = "Walls"
	var box := ShapeLibrary.make_box(Vector3(Grid.SIZE - 0.1, MapRoof.BASE, Grid.SIZE - 0.1))
	walls.mesh = box
	walls.position = Vector3(0.0, MapRoof.BASE * 0.5, 0.0)
	walls.material_override = Palette.shade(null, tint * Color(0.82, 0.78, 0.72), 1.0, 0.0, Palette.DETAIL_ROCK)
	walls.set_meta("opaque_material", walls.material_override)
	mass.add_child(walls)
	var eaves: Array = []
	var own: Array[Vector3i] = [cell]
	for side: int in range(4):
		eaves.append(buildings.eave_reaches(cell + Grid.OFFSETS[side], own, active_frame))
	var roof := MapRoof.new()
	roof.map_catalogue = catalogue
	roof.map_overlay = overlay
	mass.set_meta("lid", roof)
	mass.add_child(roof)
	roof.build({"rooms": [], "cells": [cell], "anchor": "hole:%d:%d:%d" % [cell.x, cell.y, cell.z], "ridge_x": true,
		"place": MapRoof.flank_place(catalogue, overlay, flanking), "capped": [false], "eaves": [eaves]}, {"tint": colours[0], "saturation": float(colours[1]),
		"roof": Color(0.63, 0.47, 0.33) * tint, "gable": Color(0.58, 0.53, 0.45) * tint})
	MaterialLibrary.keep_under(mass)
	return mass

## Takes a room out of sight to be freed over the next frames. Renamed, so that the room built
## again in its place, if the character turns back, has its own name.
func retire(view: MapRoomView) -> void:
	plans.forget(view)
	# The roots at rest are looked at again: one whose rooms have all gone goes (sweep_resting_spaces()).
	local_spaces.room_retired()
	view.visible = false
	view.name = "Retired_" + view.name
	retiring.append(view)

## Frees up to `count` of the rooms waiting to be, oldest first.
func free_retiring(count: int) -> void:
	var freed: int = 0
	while not retiring.is_empty() and freed < count:
		var old: MapRoomView = retiring.pop_front()
		if is_instance_valid(old):
			remove_child(old)
			old.queue_free()
		freed += 1

## `ways_cache` is RoomLayout.placed_ways()'s, for the rooms built in one go; dropped with it.
func create_room(id: String, ways_cache: Dictionary = {}) -> void:
	if not catalogue.drawn(id):
		return
	# Built anew, the one at rest is not wanted (it was not taken back: rebuild_rooms(), a room no longer as built).
	if resting_pool.resting.has(id):
		retire(resting_pool.resting[id])
		resting_pool.resting.erase(id)
	views[id] = make_room(id, ways_cache, active_frame, details_shown, roofing.ceilings)
	wall_fade.look_again(id)
	created_count += 1

## Builds a room's view as a room of `frame` -- the frame drawn, or the frame a room built ahead of the body belongs
## to (build_ahead()): it stands where that frame places it -- shown or hidden, and gives it back; whose it is (the
## rooms drawn, the rooms at rest, an entry of the cache) is the caller's to say. `ways_cache` as create_room()'s.
## `stepwise` (a room built out of sight): its bands' bodies and its floor's arrays are left to a worker thread
## (RoomPlans) and laid when they are made (stream(), or wake() where the window comes to the room first); `urgent`:
## a room the window draws, whose plan is made before those of the rooms built for the body's reach.
func make_room(id: String, ways_cache: Dictionary, frame: StringName, shown: bool, ceiling: bool, stepwise: bool = false,
		urgent: bool = false) -> MapRoomView:
	var layout: MapLayout = catalogue.layout
	var timer: RoomPhases = room_phases
	if timer != null: timer.begin()
	warmer.note_built(id)
	var view := MapRoomView.new()
	# A room of a miniature is built as the miniature built it (MapRoomView.miniature): no lamp but while the
	# body is in it (welcome_body()), and its floor level, but for a perch over its foot.
	view.miniature = layout.realised(id)
	view.visible = shown
	view.phases = timer
	view.plans = plans
	# The window's edge layer, known to the room while it rests out of the tree too (EdgeLayer.of(): a band laid then, RoomPlans).
	view.edge_layer = edges; view.ground_facts.shaped = shaped
	view.drawn_view_of = view_of; view.model_walled = turf_walled
	add_child(view)
	view.transform = RectIndex.room_transform(layout, id, frame, origin)
	shaped.shaped_changed()  # where a room stands is what the surface index is keyed by
	if timer != null: timer.lap(RoomPhases.NODE)
	if stepwise:
		plans.begin(view, urgent)
		view.soil_near = resting_pool.soil_shared()
	# The room's shell, its ground and what grows on it (room.dressing inside it), named in the long-frame log.
	FrameBudget.begin(&"room.build", id)
	view.build_map_room(catalogue, overlay, id, buildings, ways_cache)
	FrameBudget.end(&"room.build")
	view.soil_near = null
	if stepwise:
		plans.end(view)
	# Its walls and floor in what the readings say they are made of (TODO Y.21): once its sides and floor stand.
	RoomMaterials.dress(view, catalogue, overlay)
	# Its walls up to a ceiling that hangs higher than they stand (TODO FEAT.18, step 2): once they are dressed.
	RoomSides.raise_walls(view, catalogue, overlay, buildings)
	view.build_vault_fill(catalogue, overlay)
	# After the room, so that props can see what the terrain put down and keep out of it.
	FrameBudget.begin(&"room.props")
	MapProps.build(view, catalogue, overlay)
	GemStand.stand(view, catalogue); ZoneDressing.lay(view)   # the gem in its socket (FEAT.287); a play zone's dressing at its scale (FEAT.268)
	FrameBudget.end(&"room.props")
	if timer != null: timer.lap(RoomPhases.PROPS)
	# The walls at a raised bridge's ends, which read its prop's look (BridgeAbutment).
	BridgeAbutment.build(view, catalogue, overlay)
	# The mobs that belong in it (RoomMobs; Game > Mobs, off as shipped): each one's stand under the view, its body over its frames (stream()).
	if mobs != null:
		mobs.build(view, catalogue)
	# A room drawn over a rectangle other than a cell is drawn stretched over it; what stands in it keeps its
	# shape, at the room's scale (docs/current/map-layout.md, "Rooms as rectangles").
	LocalSpaceRoot.unstretch_by(view, layout.dims_of(id), drawn_scale(id))
	if view.miniature:
		LocalSpaceRoot.quiet_labels(view, drawn_scale(id))
	# The deck of a bridge whose banks cannot rise arches over its river (GroundHeight.deck_arch(), the bake's verdict): bent once its prop
	# stands at its final scale, and the river's view told, for the walk.
	BridgeArch.settle(view, catalogue)
	# Molten rock over the floor of a room that is lava, and its red light (LavaPool).
	LavaPool.build(view, catalogue, overlay)
	view.mark_rock()
	# The ice of the chasm of Unqalome over all of it (TODO FEAT.50): its rooms alone.
	IceCoat.coat(view, catalogue)
	view.overhead = over_head(view.id)
	if ceiling:
		view.set_ceiling(true)
	if timer != null: timer.lap(RoomPhases.FINISH)
	# The shaders of whatever it is drawn in stay when it goes (MaterialLibrary's header): a room's own material of
	# a combination nothing else had took its shader with it as the room was freed, and the game waited.
	MaterialLibrary.keep_under(view)
	if timer != null:
		timer.lap(RoomPhases.KEEP)
		timer.note(id)
		view.phases = null
	return view

## Builds these rooms again from the map and the overlay as they now stand, and leaves the
## rest of the window as it is. What an edit to one room's props costs, instead of the whole
## window that reload_visuals() takes down. A room that is not built in detail is skipped: it
## has no props to show, and it will be built from the new entry when the character nears it; one kept built and
## hidden is: at rest beside the window it goes, and in a frame put away it is marked, to be built again when the
## frame is shown (FrameCache.mark_rooms(), show_frame()).
func rebuild_rooms(ids: Array[String]) -> void:
	resting_pool.soil_near = {}
	var rebuilt: bool = false
	var ways_cache: Dictionary = {}
	var hidden: Array[String] = []
	for id: String in ids:
		if resting_pool.resting.has(id):
			retire(resting_pool.resting[id])
			resting_pool.resting.erase(id)
			reach_preload.replan_ahead()
		if not views.has(id):
			hidden.append(id)
			continue
		var old: MapRoomView = views[id]
		remove_child(old)
		old.queue_free()
		erase_view(id)
		if _welcomed == id:
			_welcomed = ""
		create_room(id, ways_cache)
		rebuilt = true
	if not hidden.is_empty():
		cache.mark_rooms(hidden)
	if rebuilt:
		welcome_body()
		update_boundaries_near(ids)

## Builds every room, roof and space of the window again, and the distant map with them, unless
## `keep_distant`: Discovery mode switched fogs the batch it has (MapHorizon.apply_discovery()) rather
## than resolving every room of the level again.
##
## `gradual` (the overlay taken up from disk, MapExplorer.adopt_laid_out()): the rooms are built again over the
## window's frames instead, under its budget (FILLING), nearest the focus first, each old room shown until its
## replacement stands (_stale, renew()) and each old lid until its building is synced (stale_roofs). Built down at once,
## the window stood empty but for the room the body is in while ~200 rooms came back, a room a frame, for seconds. An
## old room no longer drawn, or drawn elsewhere now, goes at once: shown where the room no longer is, it would stand
## doubled. The spaces and masses are built again at once, as before (a few ms), and so is the room the body is in.
## Not where the body's room now lies in another frame than the one drawn: that is built down whole.
##
## `changed_frames` says what of the frames put away (the cache) the change reached: every frame (ALL_FRAMES, the
## default: an overlay taken up in place, Discovery mode switched, anything with no diff at hand), or the frames a
## relayout changed (relayout_frames(), read before the call by OverlayDocument.take_up() and the geometry
## editor's): those are dropped and the rest kept, taken up to the new layout (their stamp; a room of theirs that
## moved all the same is retired when they are shown). Level 0's ground is not the cache's: it stays resident
## through `keep_distant` whatever is dropped here.
func reload_visuals(keep_distant: bool = false, gradual: bool = false, changed_frames: Array[StringName] = ALL_FRAMES) -> void:
	revision += 1
	# Every room is built again: none waits for a side alone (side_stale()).
	_side_stale.clear()
	if not keep_distant:
		horizon.built = false
	if ALL in changed_frames:
		cache.drop_all()
	else:
		cache.drop(changed_frames)
		for entry: FrameCache.Entry in cache.entries.values():
			entry.stamp["overlay"] = overlay.get_instance_id() if overlay != null else 0
			entry.stamp["version"] = catalogue.layout.version
			entry.stamp["relaid"] = true
	resting_pool.flush_resting()
	free_retiring(retiring.size())
	# The spaces may have changed with the overlay: the room's frame is the layout's word now.
	var frame: StringName = catalogue.layout.frame_of(current) if catalogue.rooms.has(current) else MapLayout.WORLD
	if gradual and frame == active_frame:
		# A reload during another's rebuild keeps what that one left standing: it is as old as the rest.
		for id: String in views.keys():
			if catalogue.drawn(id) and views[id].transform.is_equal_approx(placement(id)):
				_stale[id] = true
			else:
				retire(views[id])
				erase_view(id)
		for key: String in roofing.roofs:
			roofing.stale_roofs[key] = true
		if not views.has(_welcomed):
			_welcomed = ""
	else:
		flush_stale()
		for view: MapRoomView in views.values():
			remove_child(view)
			view.queue_free()
		views.clear()
		for roof: MapRoof in roofing.roofs.values():
			remove_child(roof)
			roof.queue_free()
		roofing.roofs.clear()
		_welcomed = ""
	roofing.lids_changed()
	roofing.roofs_dirty.clear()
	_owners_dirty.clear()
	for root: LocalSpaceRoot in local_spaces.space_roots.values():
		remove_child(root)
		root.queue_free()
	local_spaces.space_roots.clear()
	for mass: Node3D in masses.values():
		remove_child(mass)
		mass.queue_free()
	masses.clear()
	buildings.configure(catalogue, overlay)
	surround.key = ""
	# Which storeys stand over their towns, and which rooms of water are drawn with their banks, follow the skies the
	# overlay states (key_storey(), shown_storey()).
	_town_bases.clear()
	_bank_rooms.clear()
	note_built_from()
	_spaces_at_once = true
	# The rooms round the body are the new layout's to say (sync_exit_marks()).
	_marked_for = ""
	# Where the body's room now lies in another frame, or on another storey, than the one drawn, refresh() takes the
	# window there (switch_frame()): what is left of the frame drawn, built down above, is nothing to put away.
	refresh(current)
	if keep_distant:
		horizon.apply_discovery(catalogue)
		horizon.sync_details(views)

## reload_visuals()' `changed_frames` for a change that may have reached every frame put away.
const ALL: StringName = FrameDiff.ALL
const ALL_FRAMES: Array[StringName] = [FrameDiff.ALL]

## The layout and the overlay the frames put away were built from, as they stood (a said_snapshot(): the
## geometry editor edits its overlay in place, and its groups and entries are the same objects, so that
## relayout_frames() tells a write from what came before by identity): what relayout_frames() compares a
## layout laid out again with.
var _built_layout: MapLayout
var _built_version: int = -1
var _built_overlay: MapOverlay

## Keeps what the window's frames are built from now (relayout_frames()).
func note_built_from() -> void:
	_built_layout = catalogue.layout if catalogue != null else null
	_built_version = _built_layout.version if _built_layout != null else -1
	_built_overlay = OverlayCopies.said_snapshot(overlay) if overlay != null else null

## The frames a layout laid out again or an overlay taken up changed, of those the cache may keep: reload_visuals()'
## `changed_frames`, read after LayoutPipeline.commit() and before reload_visuals(). ALL_FRAMES where it cannot be
## told by the frame (FrameDiff).
func relayout_frames() -> Array[StringName]:
	if catalogue == null or cache.entries.is_empty():
		return ALL_FRAMES
	# The same layout laid out again in place (MapLayout.apply_spaces()) has other tables under the same object: there
	# is nothing to compare them with.
	if is_same(_built_layout, catalogue.layout) and _built_version != catalogue.layout.version:
		return ALL_FRAMES
	return FrameDiff.changed_frames(_built_layout, catalogue.layout, _built_overlay, overlay, catalogue)

func update_boundaries() -> void:
	var none: Dictionary[String, MapRoomView] = {}
	horizon.sync_details(views if details_shown else none)
	horizon.sync_spaces(local_spaces.space_roots if details_shown else {})
	roofing.sync_roofs()
	_owners_dirty.clear()
	roofing.roofs_dirty.clear()
	_labelled = current
	_marked = MapPresentation.mark_rooms(catalogue, current)
	_marked_for = current
	for id: String in views:
		var view: MapRoomView = views[id]
		RoomExits.set_exit_labels_visible(view, id == current)
		RoomExits.set_exit_marks_visible(view, _marked.has(id))
		update_owners(id)
	owner_passes += 1

## Shows the marks on the floor at the exits of the body's room and of the rooms round it, and hides them everywhere
## else (RoomExits.build_exit_marker() builds them hidden): after a step, the rooms that left the body's
## neighbourhood and those that came into it; and of `changed`, the rooms built or taken back since, each as it should
## be. Nothing is built or freed.
func sync_exit_marks(changed: Array[String]) -> void:
	if _marked_for != current:
		var near: Dictionary[String, bool] = MapPresentation.mark_rooms(catalogue, current)
		for id: String in _marked:
			if not near.has(id) and views.has(id):
				RoomExits.set_exit_marks_visible(views[id], false)
		for id: String in near:
			if views.has(id):
				RoomExits.set_exit_marks_visible(views[id], true)
		_marked = near
		_marked_for = current
	for id: String in changed:
		if views.has(id):
			RoomExits.set_exit_marks_visible(views[id], _marked.has(id))

## How many times the pass over every room of the window ran (update_boundaries()), and how many rooms were asked
## which walls they show (update_owners()): for the tests and the probes.
var owner_passes: int = 0
var owner_updates: int = 0
## How many times update_owners() changed which copy of a side is shown, and how many of those were a barrier side
## (RoomBorders.BARRIER); the first call for a room only sets (FEAT.91 package 1, tools/long_frames_probe.gd).
var owner_flips: int = 0
var owner_flips_barrier: int = 0
## Of owner_flips, how many turned a side from hidden to shown: each would build a side again where a room stops building the shared
## sides it does not own (ARCH.15).
var owner_flips_shown: int = 0

## update_boundaries() for a frame shown again as it was left (show_frame()): its rooms show the walls they showed,
## and their labels are off (put_to_rest()), so only the rooms that came and went since (`changed`) and the rooms
## beside them are looked at, in the window's next frame, with those that waited when it was hidden; the lids are
## synced (those keyed anew, or built for another level, go and come) and the distant map hides the rooms and spaces
## drawn in detail again. The whole pass over a frame left exactly as it was cost 12-14 ms of every way out to the
## world (update_owners() for its 286 rooms).
##
## `fresh`: the frame was never drawn (its rooms were built ahead of the body, show_frame()), so it has no lid yet:
## only the lid over the body is built here, and the others wait for the frames after as the walls do
## (update_boundaries_near() marks them, sync_dirty_roofs() builds them under the budget), rather than every lid of a
## town in the step that enters it.
func resume_boundaries(changed: Array[String], fresh: bool = false) -> void:
	var none: Dictionary[String, MapRoomView] = {}
	horizon.sync_details(views if details_shown else none)
	horizon.sync_spaces(local_spaces.space_roots if details_shown else {})
	if fresh:
		var key: String = buildings.key_of(current) if catalogue.rooms.has(current) and not catalogue.layout.realised(current) else ""
		if not key.is_empty():
			var over_body: Dictionary[String, bool] = {key: true}
			roofing.sync_roofs_near(over_body)
	else:
		roofing.sync_roofs(true)
	update_boundaries_near(changed, true)

## update_boundaries() for a window in which only `changed` came or went: those rooms and the
## rooms beside them, the only ones whose walls can have changed hands. A pass over the whole
## window cost 1.4-9 ms, and it ran on every step and again after every room streamed in.
##
## `deferred` (a step, refresh()) leaves which walls the rooms show to the window's next frame (sync_boundaries()), and
## the lids always wait for the frames (sync_dirty_roofs()).
func update_boundaries_near(changed: Array[String], deferred: bool = false) -> void:
	if details_shown:
		horizon.sync_rooms(views, changed)
	var touched: Dictionary[String, bool] = {}
	var layout: MapLayout = catalogue.layout
	for id: String in changed:
		touched[id] = true
		for side: int in range(4):
			for candidate: String in layout.beside(id, side):
				touched[candidate] = true
	for id: String in touched:
		var key: String = buildings.key_of(id) if not layout.realised(id) else ""
		# A lid follows the rooms of its building and measures the walls beside it, so only a change
		# among those rooms can matter to one.
		if not key.is_empty():
			roofing.roofs_dirty[key] = true
		if deferred:
			_owners_dirty[id] = true
		elif views.has(id):
			update_owners(id)
	roofing.fit_space_lids(changed)
	if _labelled != current or touched.has(current):
		if views.has(_labelled):
			RoomExits.set_exit_labels_visible(views[_labelled], false)
		_labelled = current
	for id: String in changed:
		if views.has(id):
			RoomExits.set_exit_labels_visible(views[id], id == current)
	if views.has(current):
		RoomExits.set_exit_labels_visible(views[current], true)
	sync_exit_marks(changed)

## The rooms whose walls wait to be looked at again (update_boundaries_near()'s `deferred`), and the buildings whose lids
## wait to be synced (sync_dirty_roofs()), in the order they came.
var _owners_dirty: Dictionary[String, bool] = {}

## Which walls the rooms a step left waiting show (update_boundaries_near()'s `deferred`), those still in the window.
func sync_boundaries() -> void:
	if _owners_dirty.is_empty():
		return
	for id: String in _owners_dirty:
		if views.has(id):
			update_owners(id)
	_owners_dirty.clear()

## The rooms standing across one piece of a room's side (MapRoomView.long_sides: [shell, wall group, cell across,
## boundary, its stretch of the side]): beside the room there, just past the piece, along its stretch. By the rectangles,
## not the cell across: several rooms of a miniature share a cell of the world (MapLayout.realise()), and the one
## asked first of the cell was not always the one across, so that both hid their walls.
##
## `next`, where given, is layout.beside(id, side), which update_owners() asks once for all the side's pieces.
func across_piece(id: String, side: int, piece: Array, next: Variant = null) -> Array[String]:
	var layout: MapLayout = catalogue.layout
	var found: Array[String] = []
	if piece.size() < 5 or not piece[4] is Vector2:
		var there: Vector3i = piece[2]
		return layout.taken_by(RectIndex.cell_rect(there), layout.frame_of(id), there.z, [id])
	var rect: Rect2 = layout.rect_of(id)
	var stretch: Vector2 = piece[4]
	# The piece's whole stretch, a tenth in from either end, just past the side: a room drawn small across part of it (a hut in
	# the cell across, 104736 beside 104689) stands across the piece as much as one across its middle (update_owners()).
	var inset: float = (stretch.y - stretch.x) * 0.1
	var from: float = stretch.x + inset
	var to: float = stretch.y - inset
	var reach: float = MapLayout.BESIDE_GAP * 0.5
	var line: Rect2
	match side:
		0: line = Rect2(Vector2(rect.position.x - reach, from), Vector2(0.0, to - from))
		1: line = Rect2(Vector2(from, rect.end.y + reach), Vector2(to - from, 0.0))
		2: line = Rect2(Vector2(rect.end.x + reach, from), Vector2(0.0, to - from))
		_: line = Rect2(Vector2(from, rect.position.y - reach), Vector2(to - from, 0.0))
	for other: String in (next as Array if next is Array else layout.beside(id, side)):
		var theirs: Rect2 = layout.rect_of(other).grow(MapLayout.BESIDE_GAP)
		if theirs.intersects(line, true):
			found.append(other)
	return found

## Whether a room's copy of a wall it shares with `other` is the one shown: the smaller room's, whose walls stand
## at its scale -- a miniature's room beside a room of the world round it (MapLayout.realise()), whose full-height
## wall stood over the miniature's lid -- and between rooms of one scale, the lower id's, as ever.
## But the larger room's where that room is under a lid (FIX.103): its wall carries its roof, and with the smaller
## room's low copy shown the building stood open from that wall's top to its eaves, a slot under the roof over the
## smaller house (a house at a quarter size beside one at full size: 3.4 of its 4.5 units open). Not where a way
## joins the two: the doorway is the smaller room's, where it is drawn.
func shows_over(id: String, other: String) -> bool:
	var layout: MapLayout = catalogue.layout
	var mine: float = layout.scale_of(id)
	var theirs: float = layout.scale_of(other)
	if absf(mine - theirs) > 0.001:
		if carries_roof(other if mine < theirs else id, id if mine < theirs else other):
			return mine > theirs
		return mine < theirs
	# A building's wall is the building's (one base, review 2026-10-18 point 2): between a room under a lid and one in the open, the
	# building's room shows it, from the building's floor. The open room's copy stood on its own floor, and the Small Hut 7730's walls
	# sank into the slope at 7623 Base of a Cliff, 7600 and 7602, under a roof laid on the hut's own.
	if buildings != null and buildings.catalogue != null:
		var built: bool = not buildings.key_of(id).is_empty()
		if built != (not buildings.key_of(other).is_empty()):
			return built
	return int(id) < int(other)

## Whether the larger of two rooms drawn at different scales shows the wall they share (shows_over()): it is under a
## lid, and no way leads from either into the other.
func carries_roof(larger: String, smaller: String) -> bool:
	if buildings == null or buildings.catalogue == null or buildings.key_of(larger).is_empty():
		return false
	for direction: String in Grid.SIDES:
		if smaller in ExitRule.of_room(catalogue.rooms, larger, direction) or larger in ExitRule.of_room(catalogue.rooms, smaller, direction):
			return false
	return true

## Whether room `id` is under a standing hobbit-house model (MapRoof.build_turf_model()): its building's lid has one and
## the body is not in the building, so its walls are not drawn round the model.
func turf_walled(id: String) -> bool:
	var key: String = buildings.key_of(id)
	if not key.is_empty() and roofing.roofs.has(key):
		var lid: MapRoof = roofing.roofs[key]
		return is_instance_valid(lid) and lid.has_meta("turf_model") and (lid.house_inside or not lid.holds(current))
	# A miniature's lids are its root's (LocalSpaceRoot): Maggot's Farm's hobbit house.
	var root: LocalSpaceRoot = local_spaces.space_roots.get(catalogue.layout.space_of(id)) as LocalSpaceRoot if catalogue != null else null
	if root == null or not is_instance_valid(root):
		return false
	for lid_key: Variant in root.roofs:
		var lid: MapRoof = root.roofs[lid_key]
		if is_instance_valid(lid) and id in lid.rooms:
			return lid.has_meta("turf_model") and (lid.house_inside or not lid.holds(current))
	return false

## What the rooms' edge rule reads of this window (EdgeLayer.owns_side()).
func edge_context() -> EdgeContext:
	var context := EdgeContext.new()
	context.catalogue = catalogue
	context.overlay = overlay
	context.views = views
	context.shows_over = shows_over
	context.turf_walled = turf_walled
	return context

## Which of its four walls one room shows, and its grid guides with them.
func update_owners(id: String) -> void:
	owner_updates += 1
	var view: MapRoomView = views[id]
	var layout: MapLayout = catalogue.layout
	# Under a standing hobbit-house model the room's own floor and what stands on it are put away with its walls: its square floor
	# showed past the model's round foot as a plate it stood on (the user, 2026-10-18 at 2178: "the hobbit homes need special
	# flooring. Not the square one"); the model's turf apron (MapRoof.build_turf_model(), Smial.apron_mesh()) is the ground there.
	var under_model: bool = turf_walled(id)
	for part: String in ["Ground", "Props"]:
		var node: Node3D = view.get_node_or_null(part) as Node3D
		if node != null:
			node.visible = not under_model
	for side: int in range(4):
		# A long side of a room drawn over several cells: each cell's piece is a wall of its own, shared
		# with whoever stands across that cell (MapRoomView.build_long_side()).
		if not (view.long_sides[side] as Array).is_empty():
			view.wall_shells[side].visible = not under_model     # none under a standing house model, as owns_side() says of one cell
			view.guides[side].visible = grid_enabled
			var next: Array = layout.beside(id, side)
			for piece: Array in view.long_sides[side]:
				# against every room across the piece that the window draws (below)
				var shown: bool = not under_model
				for candidate: String in across_piece(id, side, piece, next):
					if views.has(candidate):
						shown = shown and shows_over(id, str(candidate))
				(piece[0] as Node3D).visible = shown
				(piece[1] as Node3D).visible = shown
				# What the piece puts on the ground (a face, a lip), in the room's Ground (MapRoomView.ground_side()).
				RoomGroundFrame.show_side(view, piece[1] as Node3D, shown)
			continue
		# Whose copy of the side shows: one rule of the edge, a function of the pair alone (EdgeLayer.owns_side()), never of which
		# room was built first.
		var context: EdgeContext = edge_context()
		var owner: bool = EdgeLayer.owns_side(context, view, side)
		view.guides[side].visible = grid_enabled and owner
		if view.is_in_group(&"owner_seen") and view.wall_shells[side].visible != owner:
			owner_flips += 1
			owner_flips_shown += int(owner)
			owner_flips_barrier += int(side < view.wall_groups.size() and view.wall_groups[side].is_in_group(RoomBorders.BARRIER))
		# A copy the window does not show is freed (RoomSides.free_side(), ARCH.15); one freed that it comes to show has the room
		# built again (side_stale()): a side under a hobbit-house model too, whose rooms are built again as the body goes in.
		# What is still only hidden: a side whose plan is pending, and every copy where free_unowned is off (a test comparing both).
		if owner and view.freed_sides.has(side):
			side_stale(id)
		elif not owner and free_unowned and RoomSides.free_side(view, side):
			sides_freed += 1
		view.wall_shells[side].visible = owner
		# What the side puts on the ground (a face, a lip), in the room's Ground (MapRoomView.ground_side()).
		if side < view.wall_groups.size():
			RoomGroundFrame.show_side(view, view.wall_groups[side], owner)
	view.add_to_group(&"owner_seen")

## The copy of room `id`'s side `side` the window shows (EdgeLayer.owns_side()): [the view, its side], the room's own or that of the
## first room across it the window draws; [] where the room is not drawn. What a test or a tool reads of a shared side: the other copy
## is freed (RoomSides.free_side(), ARCH.15).
func shown_copy(id: String, side: int) -> Array:
	if not views.has(id):
		return []
	var view: MapRoomView = views[id]
	if EdgeLayer.owns_side(edge_context(), view, side) or not (view.long_sides[side] as Array).is_empty():
		return [view, side]
	for candidate: String in catalogue.layout.beside(id, side):
		if views.has(candidate):
			return [views[candidate], (side + 2) % 4]
	return [view, side]

## Whether update_owners() frees the copies the window does not show (RoomSides.free_side()): off only in a test that compares the two
## rooms' builds of one side (tests/cliff_face_smoke.gd: both rooms build the same cliff, point for point); hidden then, as before.
var free_unowned: bool = true

## How many sides update_owners() freed (RoomSides.free_side()), and how many rooms were built again for a side freed that the
## window came to show (side_stale(), build_pending_room()): for the tests and the probes (ARCH.15).
var sides_freed: int = 0
var rebuilt_for_sides: int = 0
## The same by room, how often each was built again for a side (the one rebuild a freed side that comes back to show is owed).
var rebuilt_for_sides_rooms: Dictionary[String, int] = {}
## The rooms waiting to be built again for a side they freed and now show (side_stale()), among `_stale`.
var _side_stale: Dictionary[String, bool] = {}

## Room `id` freed a side the window now shows (update_owners()): it waits with the rooms not built, in `pending`, and stands as it
## is until built again in its place (renew()), as a room a reload left standing does. Mostly a room at the window's edge whose
## neighbour across left; often that neighbour, or another, comes back before the room's turn, and it is not built at all
## (still_wants_side()).
func side_stale(id: String) -> void:
	if _side_stale.has(id):
		return
	_side_stale[id] = true
	_stale[id] = true
	if not id in pending:
		pending.append(id)

## Whether room `id`, waiting for a side it freed (side_stale()), still shows one: else its mark goes and it is not built again.
func still_wants_side(id: String) -> bool:
	if not views.has(id):
		return false
	var view: MapRoomView = views[id]
	var context: EdgeContext = edge_context()
	for side: int in view.freed_sides:
		if EdgeLayer.owns_side(context, view, side):
			return true
	return false

## Draws the rooms in detail, or leaves the level to the distant map alone, which is what the
## whole-map view wants: there every room is a few pixels across and the distant map already
## draws each of them, while the detailed rooms cost thousands of draws no one can read.
func set_details_shown(on: bool) -> void:
	if on == details_shown:
		return
	details_shown = on
	surround.visible = on and active_frame != MapLayout.WORLD and surround.body != null
	for view: MapRoomView in views.values():
		view.visible = on and not local_spaces.under_shell(view.id)
	for root: LocalSpaceRoot in local_spaces.space_roots.values():
		root.visible = on
	for mass: Node3D in masses.values():
		mass.visible = on
	var none: Dictionary[String, MapRoomView] = {}
	horizon.sync_details(views if on else none)
	horizon.sync_spaces(local_spaces.space_roots if on else {})

## The next of GRID_MODES: off, full, soft, off (FEAT.385).
func toggle_grid() -> void:
	set_grid_mode(GRID_MODES[(GRID_MODES.find(grid_mode) + 1) % GRID_MODES.size()])

## A saved value as a mode: a mode's word as it is; the older on/off flag as full/off; anything else off (FEAT.385).
static func grid_mode_of(value: Variant) -> String:
	if value is bool:
		return "full" if value else "off"
	var word: String = str(value)
	return word if word in GRID_MODES else "off"

func set_grid_mode(mode: String) -> void:
	grid_mode = mode if mode in GRID_MODES else "off"
	horizon.set_grid(grid_enabled, grid_mode == "soft")
	RoomExits.set_guides_soft(grid_mode == "soft")
	# The grid icon is always in the HUD, so it can be pressed before a map is loaded: the flag is kept for the map.
	if catalogue != null:
		update_boundaries()
