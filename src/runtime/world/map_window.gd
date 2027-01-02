class_name MapWindow
extends WindowSurface

var overlay: MapOverlay
var reach_preload: ReachPreload = ReachPreload.new(self)
var resting_pool: RestingPool = RestingPool.new(self)
var local_spaces: LocalSpaces = LocalSpaces.new(self)
var roofing: WindowRoofs = WindowRoofs.new(self)
var guides: WindowGuides = WindowGuides.new(self)
var wall_fade: WallFade = WallFade.new(self)
var buildings := BuildingIndex.new()
var stand_in_renew: StandInRenew = StandInRenew.new(self)
var ladder: RoomLadder = RoomLadder.new(self)
var desired: Array[String] = []
var grade_doors: Array[String] = []
var seen_places: Array = StoreyRead.seen_places()
var sight_rooms: Array[String] = []
var sight_storeys: Array[int] = []
var side_rooms: Array[String] = []
var pending: Array[String] = []
var far_galleries: Dictionary[String, MeshInstance3D] = {}
var far_rooms: Dictionary[String, bool] = {}
var far_houses: Dictionary[String, bool] = {}
var near_houses: Dictionary[String, bool] = {}
var walled_rooms: Dictionary[String, bool] = {}
var _far_stale: bool = true
var _far_cells: int = 0
var far_doorways: Dictionary[String, bool] = {}
var far_walk: FarWalk = FarWalk.new()
var far_unsure: bool = true
var _far_frame: StringName = MapLayout.WORLD
var _far_chores: Array[Callable] = []
var _walled_before: Dictionary[String, bool] = {}
var radius: int:
	get:
		return _radius_set if _radius_set > 0 else DrawReach.window_cells()
	set(value):
		_radius_set = value
var _radius_set: int = 0
var _radius_seen: int = 0
const EYES_REACH: int = 5
const EYES_REACH_INSIDE: int = 2
const HALL_HELD: int = 16
var regime: StringName = ViewRegime.MAP
var limit: int = 289
const BESIDE_CELLS: float = 1.5
const WHOLE_STOREY_MOST: int = 320
var revision: int = 0
var current: String = ""
var _space_cost: int = 4000
var masses: Dictionary[Vector3i, Node3D] = {}
var cache := FrameCache.new()
var drawn_storey: int = 0
var lowest_storey: int = 0
var hillside_top: int = Vector3i.MIN.z

func house_top() -> int:
	return maxi(horizon.level, hillside_top)

func storeys_drawn() -> Array[int]:
	var out: Array[int] = []
	out.assign(range(mini(lowest_storey, horizon.level), house_top() + 1))
	return out

func shown_sight_rooms() -> Array[String]:
	return wall_fade.shown_sight_rooms(sight_rooms) if wall_fade != null else sight_rooms

func hidden_sight_list() -> Array[String]:
	return wall_fade.hidden_sight_list() if wall_fade != null else ([] as Array[String])

func hidden_sight_rooms() -> Dictionary[String, bool]:
	return wall_fade.hidden_sight_rooms if wall_fade != null else ({} as Dictionary[String, bool])

func shown_sight_storeys() -> Array[int]:
	if wall_fade != null and catalogue != null:
		return wall_fade.shown_sight_storeys(catalogue.layout, sight_rooms, sight_storeys)
	return sight_storeys

var surround_level: int = 0
var _open_grounds: Dictionary[StringName, Dictionary] = {}
var body_pin: String = ""
var _left: Array = []
const LEFT_PIN_MOST: int = 160

const GRID_MODES: PackedStringArray = ["off", "full", "soft"]
var grid_mode: String = "off"
var grid_enabled: bool:
	get:
		return grid_mode != "off"
	set(value):
		grid_mode = "full" if value else "off"
var transparent_walls: bool = true
var created_count: int = 0
var room_phases: RoomPhases
var edges := EdgeLayer.new()
var warmer := KitWarmer.new()
var barrier_preload := BarrierPreload.new()

func hint_line(line: Array[String]) -> void:
	reach_preload.hint_moves(line)

func hold_reach(waiting: bool) -> void:
	reach_preload.reach_waits = waiting

func reach_search() -> Reach:
	return reach_preload.reach

func view_regime() -> StringName:
	return regime

func ceilings_shown() -> bool:
	return roofing.ceilings

func set_view_regime(next: StringName) -> void:
	if next == regime:
		return
	var was_eyes: bool = regime == ViewRegime.EYES
	regime = next
	var eyes_now: bool = regime == ViewRegime.EYES
	if eyes_now == was_eyes:
		return
	if not eyes_now:
		sync_far_galleries(MapLayout.WORLD)
		roofing.set_ceilings(false)
	if catalogue != null and not current.is_empty():
		refresh(current)
	if eyes_now:
		roofing.set_ceilings(true, true)

func space_root(space: StringName) -> Variant:
	return local_spaces.space_roots.get(space) if local_spaces != null else null

func space_roots_drawn() -> Dictionary:
	return local_spaces.space_roots

func lids_drawn() -> Dictionary:
	return roofing.roofs

func lids_version() -> int:
	return roofing.roof_changes

func lids_seen() -> BuildingIndex.Seen:
	return BuildingIndex.Seen.new(roofing.top_storey(), current, catalogue)

func renew_ways(keys: Array[String]) -> void:
	for root: LocalSpaceRoot in local_spaces.space_roots.values() + local_spaces.resting_spaces.values():
		if root.way_key() in keys:
			local_spaces.renew_root(root)

func resync_local_spaces() -> void:
	local_spaces.resync_spaces()

func hidden_view(id: String) -> MapRoomView:
	var view: MapRoomView = resting_pool.kept_view(id)
	if view != null and view.plan_pending:
		plans.finish(view)
	return view

func waking_count() -> int:
	return resting_pool.waking.size()

func standing(id: String) -> bool:
	return views.has(id) and not ladder.building(id)

func coming(id: String) -> bool:
	return ladder.building(id) or (not views.has(id) and (pending.has(id) or resting_pool.waking.has(id)))

func fade_walls(camera: Camera3D, focus: Vector3) -> void:
	wall_fade.update_walls(camera, focus)
const PLANS_WAITING_MOST: int = 24
var horizon := MapHorizon.new()
var surround := InstanceSurround.new()
var shaped := ShapedRooms.new()
var tooltip := PropTooltip.new()
var extra_tooltip_targets: Array[Node3D] = []
var retiring: Array[MapRoomView] = []
var _labelled: String = ""
var _marked: Dictionary[String, bool] = {}
var _marked_for: String = ""

const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")
const ExitLinesScript = preload("res://src/runtime/world/exit_lines.gd")
var exit_lines: ExitLinesScript = ExitLinesScript.new()

const MazeMistScript = preload("res://src/runtime/world/maze_mist.gd")
var maze_mist: MazeMistScript = MazeMistScript.new()

const WaterfallsScript = preload("res://src/runtime/world/waterfalls.gd")
var waterfalls: WaterfallsScript = WaterfallsScript.new()

var place_cover: WindowHook = preload("res://src/runtime/world/place_cover.gd").new()
var place_particles: WindowHook = preload("res://src/runtime/world/place_particles.gd").new()

var place_envelope := PlaceEnvelope.new()

var chimney_shaft: WindowHook = preload("res://src/runtime/world/chimney_shaft.gd").new()
var shaft_bottom: WindowHook = preload("res://src/runtime/world/shaft_bottom.gd").new()

var sides := SideDraw.new()
var house_fronts := HouseFronts.new()
var map_filler: WindowHook = preload("res://src/runtime/world/map_filler.gd").new()
var frame_filler: WindowHook = preload("res://src/runtime/world/frame_filler.gd").new()

var ladder_tail := RoomLadder.Tail.new()

func _init() -> void:
	add_to_group(QuitExit.LEAVERS)
	FrameMarks.place(self, FrameMarks.STREAMS)
	ladder_tail.ladder = ladder
	add_child(ladder_tail)
	link_subsystems()
	horizon.name = "DistantMap"
	add_child(horizon)
	add_child(surround)
	for hook: WindowHook in [exit_lines, maze_mist, waterfalls, place_cover, place_particles, place_envelope, map_filler, frame_filler, chimney_shaft, shaft_bottom]:
		hook.attach(self)
	cache.released.connect(surround.forget)
	cache.released.connect(reach_preload.on_cache_released)
	tooltip.name = "PropTooltip"
	add_child(tooltip)
	add_child(exit_lines)
	add_child(maze_mist)
	add_child(waterfalls)
	add_child(place_cover); add_child(place_particles)
	add_child(place_envelope)
	add_child(map_filler)
	add_child(frame_filler)
	sides.attach(self)
	add_child(sides)
	house_fronts.name = "HouseFronts"
	house_fronts.attach(self)
	add_child(house_fronts)
	edges.name = "Edges"; add_child(edges)
	for layer: String in ["cover", "grass"]: var cover: WindowHook = preload("res://src/runtime/world/cover_clutter.gd").new(); cover.set("layer", layer); cover.attach(self); add_child(cover)
	add_child(chimney_shaft)
	add_child(shaft_bottom)
	_marks = FrameMarks.pair(budget)
	for mark: FrameMarks in _marks:
		add_child(mark)

var _marks: Array[FrameMarks] = []

func take_budget(handed: FrameBudget) -> void:
	budget = handed
	for mark: FrameMarks in _marks:
		mark.budget = handed

func link_subsystems() -> void:
	ladder.resting_pool = resting_pool
	ladder.reach_preload = reach_preload
	ladder.local_spaces = local_spaces
	ladder.wall_fade = wall_fade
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
	sides.roofing = roofing
	local_spaces.roofing = roofing

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for sub: Variant in [reach_preload, resting_pool, local_spaces, roofing, wall_fade, ladder]:
			sub.unlink()
		warmer.drop_shells()

func configure(map_data: MapCatalogue, visual_data: MapOverlay, first: String) -> void:
	RoomFill.end_on(catalogue)
	if catalogue != map_data:
		CaveWebSeats.finish_all(catalogue)
	catalogue = map_data
	overlay = visual_data
	house_fronts.clear()
	exit_lines.use_map(map_data, visual_data)
	configure_buildings()
	RoomCeiling.halls_of(catalogue, overlay)
	var start: Vector3i = catalogue.room_table.coordinate(first)
	origin = Vector3i(start.x, start.y, 0)
	cache.drop_all()
	resting_pool.flush_resting()
	reach_preload.restart()
	if follow_memory:
		_previous_pool = 0
		MemoryBudget.apply(cache, MemoryBudget.read())
		_budget_wait = MemoryBudget.REFRESH_SECONDS
	refresh(first)

func configure_buildings() -> void:
	buildings.configure(catalogue, HouseKitCrown.wall_plans(catalogue), SideKitDraw.site_facts, HouseDoor.kept_from, DiscoveryPolicy.revealed_since)

func center(id: String) -> Vector3:
	return placement(id).origin

func placement(id: String) -> Transform3D:
	return RectIndex.room_transform(catalogue.layout, id, active_frame, origin)

func places(id: String) -> Dictionary:
	var view: MapRoomView = view_of(id)
	if view != null:
		return view.anchors
	var ways: Array[String] = []
	for direction: String in ["up", "down"]:
		if catalogue.room_table.has(id) and KnownWays.shown(catalogue, id, direction, DiscoveryPolicy.of(catalogue)):
			ways.append(direction)
	return RoomAnchors.resolve(catalogue, overlay, id, ways)

func view_of(id: String) -> MapRoomView:
	return views.get(id)

func floor_drawn(id: String) -> bool:
	var view: MapRoomView = view_of(id)
	return view != null and view.floor_drawn()

func room_of(node: Node) -> String:
	var at: Node = node
	while at != null and at != self:
		if at.has_meta(SoundMarks.ROOM):
			return str(at.get_meta(SoundMarks.ROOM))
		if at is MapRoomView:
			return (at as MapRoomView).id
		if at is EntityView:
			return body_pin if not body_pin.is_empty() else current
		at = at.get_parent()
	return ""

func drawn_views() -> Dictionary[String, MapRoomView]:
	return views

func drawn_scale(id: String) -> float:
	if catalogue == null or not catalogue.room_table.has(id):
		return 1.0
	return clampf(catalogue.layout.scale_of(id), 0.01, 1.0)

func in_room(id: String, local: Vector3) -> Vector3:
	var up: float = drawn_scale(id)
	if catalogue != null and catalogue.room_table.has(id):
		up /= maxf(catalogue.layout.ground.relief_scale(id), 0.01)
	return placement(id) * Vector3(local.x, local.y * minf(up, 1.0), local.z)

func in_ground(id: String, local: Vector3) -> Vector3:
	var relief: float = catalogue.layout.ground.relief_scale(id) if catalogue != null and catalogue.room_table.has(id) else 1.0
	if relief >= 1.0 - ReliefMaths.NONE_EPSILON:
		return in_room(id, local)
	return ground_placement(id) * local

func ground_placement(id: String) -> Transform3D:
	var relief: float = catalogue.layout.ground.relief_scale(id) if catalogue != null and catalogue.room_table.has(id) else 1.0
	return placement(id) * Transform3D(RoomGroundFrame.ground_basis(relief), Vector3.ZERO)

func spot(id: String, name: String) -> Vector3:
	var anchor: Dictionary = places(id).get("spot:" + name, {})
	return in_room(id, WholeHouse.kept_inside(catalogue, id, WayShape.point(anchor) if not anchor.is_empty() else Vector3.ZERO))

func role_spots(id: String) -> Dictionary:
	var result: Dictionary = {}
	var anchors: Dictionary = places(id)
	for role: String in RoomSpots.ROLES:
		if anchors.has("spot:" + role):
			result[role] = in_room(id, WholeHouse.kept_inside(catalogue, id, WayShape.point(anchors["spot:" + role])))
	return result

func refresh(id: String) -> void:
	revision += 1
	budget.open(BODY_ROOM)
	var layout: MapLayout = catalogue.layout
	var now_msec: int = Time.get_ticks_msec()
	var walking: bool = id != current and reach_preload.walking(now_msec)
	if id != current:
		reach_preload.note_step(current, id, now_msec)
	current = id
	hillside_top = hillside_above(id)
	if warmer.enabled:
		KitLoad.history().visit(catalogue.field(current, "area", ""))
	var around: String = id
	var linked := linked_rooms(around, reach_for(id) * Grid.SIZE)
	var routed := routed_rooms(around, reach_for(id) * Grid.SIZE, linked.size())
	desired = joined(routed, linked)
	desired = desired.filter(func(room: String) -> bool: return catalogue.drawn(room) and StoreyRead.drawn_with(layout, room, id))
	follow_linked(id, routed)
	_radius_seen = radius
	pending.clear()
	var wanted: Dictionary[String, bool] = {}
	for candidate: String in desired:
		wanted[candidate] = true
	reach_preload.wanted = wanted
	if roofing.ceilings and StoreyRead.below_shown(layout, layout.frame_of(id)):
		for shown: String in views:
			var view: MapRoomView = views[shown]
			if view != null and is_instance_valid(view) and view.ceiled:
				view.overhead = over_head(shown)
				view.set_ceiling(true)
	pin_way_out()
	var frame: StringName = layout.frame_of(id)
	var storey: int = key_storey(id)
	lowest_storey = floor_storey(id)
	surround_level = surround_storey(id)
	var switched: bool = false
	var kept_shown: bool = false
	_shown_retired.clear()
	reach_preload.shown_ahead = false
	_far_stale = true
	guides.dirty = true
	if frame != active_frame or storey != drawn_storey:
		budget.open(STEP_SWITCH)
		kept_shown = switch_frame(frame, storey, wanted)
		leave_far()
		budget.close()
		switched = true
	var relevelled: bool = false
	var level: int = shown_storey(around)
	if horizon.needs_rebuild_in(active_frame, level):
		relevelled = horizon.built and horizon.frame == active_frame and horizon.level != level
		budget.open(STEP_LEVEL)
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
			if _stale.has(previous):
				retire(views[previous])
			else:
				resting_pool.rest(views[previous])
			erase_view(previous)
			changed.append(previous)
	resting_pool.waking.clear()
	if not resting_pool.resting.is_empty():
		var body: Vector2 = layout.centre_of(id)
		for candidate: String in desired:
			if resting_pool.resting.has(candidate) and (not views.has(candidate) or _stale.has(candidate)):
				var apart: Vector2 = (layout.centre_of(candidate) - body).abs()
				var made: MapRoomView = resting_pool.resting[candidate]
				if maxf(apart.x, apart.y) <= RestingPool.WAKE_AT_ONCE_CELLS and not made.plan_pending and (made.rung == RoomRung.PROPS or not views.has(candidate)):
					resting_pool.wake(candidate)
					changed.append(candidate)
				else:
					resting_pool.waking.append(candidate)
		resting_pool.trim_resting()
	welcome_body()
	for candidate: String in desired:
		if ladder.building(candidate) or (not resting_pool.resting.has(candidate) \
				and (not views.has(candidate) or _stale.has(candidate))):
			pending.append(candidate)
	ladder.follow_wanted(wanted)
	nearest_first()
	if walking and pending.size() > 1:
		reach_preload.order_along()
		beside_first()
	reach_preload.into_first()
	if pending.has(id):
		pending.erase(id)
		pending.push_front(id)
	if not walking and overlay != null:
		warmer.follow(catalogue, overlay)
		warmer.arrive(pending.slice(0, ARRIVAL_ROOMS))
	_filling = pending.size() * 2 > desired.size()
	_refreshed_frame = Engine.get_process_frames()
	note_building(switched)
	budget.open(STEP_SPACES)
	local_spaces.sync_spaces(wanted, true)
	budget.close()
	roofing.order_ceilings()
	sync_masses(id)
	budget.open(STEP_BOUNDS)
	if switched and (not kept_shown or _whole_pass):
		update_boundaries()
	elif switched:
		resume_boundaries(changed, reach_preload.shown_ahead)
	elif relevelled:
		resume_boundaries(changed)
	else:
		update_boundaries_near(changed, true)
	if switched:
		roofing.fit_arrived_lids()
	roofing.follow_covers()
	budget.close()
	if switched:
		pin_way_out()
	reserve_rooms()
	budget.close_spent(true)

func digest_head() -> String:
	return "frame %s storey %d current %s labelled %s welcomed %s" % [active_frame, horizon.level, current, _labelled, _welcomed]

var _welcomed: String = ""
func unwelcome(view: MapRoomView) -> void:
	if _welcomed == view.id:
		LocalSpaceRoot.leave(view)
		_welcomed = ""

func welcome_body() -> void:
	if _welcomed == current and views.has(current):
		return
	if views.has(_welcomed):
		LocalSpaceRoot.leave(views[_welcomed])
	_welcomed = ""
	if views.has(current) and views[current].miniature:
		LocalSpaceRoot.welcome(views[current], drawn_scale(current))
		_welcomed = current

const BODY_ROOM: StringName = &"body_room"
const STEP_SWITCH: StringName = &"step.switch"
const STEP_LEVEL: StringName = &"step.level"
const STEP_SURROUND: StringName = &"step.surround"
const STEP_SPACES: StringName = &"step.spaces"
const STEP_BOUNDS: StringName = &"step.bounds"
const WINDOW: StringName = &"window"
const WALLS: StringName = &"walls"
const WALLS_LIDS: StringName = &"walls.lids"
const WALLS_SURROUND: StringName = &"walls.surround"
const WALLS_TOOLTIP: StringName = &"walls.tooltip"
const CACHE_BUDGET: StringName = &"cache.budget"
const CACHE_FREE: StringName = &"cache.free"
const CEILINGS: StringName = &"fill.ceilings"
const REPLACE: StringName = &"fill.stand_ins"
const WARM: StringName = &"fill.warm"
const FILL: StringName = &"fill"
const SPACES: StringName = &"spaces"
const ROOFS: StringName = &"roofs"
const DISTANT: StringName = &"distant"
const FAR: StringName = &"far.rooms"
const PREFETCH: StringName = &"prefetch"
const PRIORITY_BODY_ROOM: int = 0
const PRIORITY_FILL: int = 1
const PRIORITY_ROOFS: int = 2
const PRIORITY_DISTANT: int = 3
const PRIORITY_PREFETCH: int = 4
const PREFETCH_LEAST_USEC: int = 1000
var budget := FrameBudget.new()
var _ceiling_cost: int = 500
var _lid_cost: int = 500
var _filling: bool = false
var starting: bool = false
var _refreshed_frame: int = -1
var spread_distant: bool = false
var layout_pending: bool = false

func _process(delta: float) -> void:
	budget.open(WINDOW)
	var began: int = Time.get_ticks_usec()
	if not starting:
		follow_fill(began + RoomFill.MAKE_USEC)
	stream(delta)
	edges.sync()
	if starting:
		follow_fill(maxi(began + RoomFill.START_USEC, Time.get_ticks_usec() + RoomFill.MAKE_USEC))
	budget.close()

const FILL_ROOMS: StringName = &"fill.room_tiles"

func follow_fill(until: int) -> void:
	if catalogue == null or layout_pending:
		return
	var tiles: RoomFill = RoomFill.of(catalogue)
	if tiles.ready():
		return
	FrameBudget.begin(FILL_ROOMS)
	if tiles.stage == RoomFill.IDLE:
		var available: int = TypedRead.int_of(MachineMemory.available_bytes(), "bytes", -1)
		var shared: bool = MemoryBudget.shares_memory(RenderingServer.get_video_adapter_type())
		tiles.start(catalogue, overlay, current, buildings, available >> 20, shared)
	tiles.rooms_waiting = not drawn_whole()
	tiles.step(until)
	FrameBudget.end(FILL_ROOMS)

func nearest_first() -> void:
	var rings: Dictionary[String, float] = rings_of(pending)
	var places: Dictionary[String, int] = {}
	for index: int in range(pending.size()):
		places[pending[index]] = index
	pending.sort_custom(func(a: String, b: String) -> bool:
		return rings[a] < rings[b] if rings[a] != rings[b] else places[a] < places[b])

func beside_first() -> void:
	var rings: Dictionary[String, float] = rings_of(pending)
	var beside: Array[String] = pending.filter(func(room: String) -> bool: return rings[room] <= BESIDE_CELLS)
	var beyond: Array[String] = pending.filter(func(room: String) -> bool: return rings[room] > BESIDE_CELLS)
	pending = beside + beyond

func rings_of(rooms: Array[String]) -> Dictionary[String, float]:
	var layout: MapLayout = catalogue.layout
	var body: Vector2 = layout.centre_of(current)
	var rings: Dictionary[String, float] = {}
	for room: String in rooms:
		var apart: Vector2 = (layout.centre_of(room) - body).abs()
		rings[room] = 0.0 if room == current else maxf(apart.x, apart.y)
	return rings

var _build_seen: Dictionary = {}

func follow_build() -> void:
	var build: Dictionary = GraphicsSettings.room_build()
	if build == _build_seen:
		return
	var first: bool = _build_seen.is_empty()
	_build_seen = build
	NatureMeshes.follow_build()
	plans.forget_kit()
	for child: Node in get_children():
		if child is WindowHook:
			(child as WindowHook).forget_meshes()
	if not first and catalogue != null:
		reload_visuals(true)

func follow_reach() -> void:
	if _radius_set > 0 or catalogue == null or current.is_empty() or radius == _radius_seen:
		return
	refresh(current)

func leave_far() -> void:
	if not far_unsure:
		_walled_before = walled_rooms
	far_unsure = true
	far_walk.leave()
	_far_chores.clear()
	_far_stale = true
	far_rooms = {}
	far_doorways = {}
	far_houses = {}
	near_houses = {}
	walled_rooms = {}
	house_fronts.look_again()
	if _far_frame != active_frame:
		sync_far_galleries(MapLayout.WORLD)

const FAR_SLICE_USEC: int = 700

func far_waiting() -> bool:
	return _far_stale or far_walk.running or not _far_chores.is_empty()

func far_cells_wanted() -> int:
	return DrawReach.far_cells("", regime == ViewRegime.EYES)

func far_wanted() -> bool:
	return not layout_pending and catalogue != null and (far_waiting() or far_cells_wanted() != _far_cells)

func stream_far(stepped: bool) -> void:
	if not far_wanted():
		return
	var at: int = lap()
	var left: int = 0 if stepped else budget.take(FAR, PRIORITY_ROOFS, FAR_SLICE_USEC)
	if left > 0:
		budget.open(FAR)
		follow_far(at + mini(FAR_SLICE_USEC, left))
		budget.close(FAR)
		charge_split(FAR, at, left)
	if far_wanted():
		budget.queue(FAR, PRIORITY_ROOFS)

func follow_far(until: int = -1) -> void:
	if catalogue == null:
		return
	var cells: int = far_cells_wanted()
	if (far_walk.running or not far_unsure) and far_walk.outrun(self):
		leave_far()
	elif far_walk.running and not far_walk.fits(self, cells):
		far_walk.leave()
		_far_stale = true
	while cells != _far_cells or far_waiting():
		if not _far_chores.is_empty():
			_far_chores.pop_front().call()
			if until >= 0 and Time.get_ticks_usec() < until:
				continue
		elif far_walk.running:
			if far_walk.step(until):
				take_far()
				_far_chores = [roofing.follow_far.bind(far_walk.keys), local_spaces.follow_far]
			elif far_unsure:
				roofing.want_lids(far_walk.keys)
		else:
			_far_stale = false
			_far_cells = cells
			far_walk.begin(self, cells, _walled_before if far_unsure else walled_rooms)
			if far_unsure:
				show_far()
			continue
		if until >= 0:
			return

func show_far() -> void:
	far_rooms = far_walk.far_rooms
	far_doorways = far_walk.doorways
	far_houses = far_walk.far_houses
	near_houses = far_walk.near_houses
	walled_rooms = far_walk.walled_rooms

func take_far() -> void:
	far_unsure = false
	show_far()
	_far_frame = far_walk.frame
	house_fronts.look_again()
	sync_far_galleries(_far_frame)

func sync_far_galleries(frame: StringName) -> void:
	var wanted: Dictionary[String, bool] = {}
	if frame != MapLayout.WORLD and regime == ViewRegime.EYES:
		var gallery := RoomPlinths.frame_gallery(frame)
		var layout := catalogue.layout
		for group: String in ["stair_bays", "courts"]:
			var stair := group == "stair_bays"
			for key: String in TypedRead.arr(gallery, group):
				var lower := OverlayKeys.found_room(key, catalogue)
				if not far_rooms.has(lower):
					continue
				var below := layout.rect_of(lower)
				for upper: String in layout.taken_by(below, frame, layout.storey_of(lower) + 1):
					if not far_rooms.has(upper) or (not stair and layout.rect_of(upper) != below):
						continue
					if RoomPlinths.gallery_at(catalogue, upper, lower, stair).is_empty():
						continue
					wanted[upper] = true
					if not far_galleries.has(upper):
						var stand := RoomPlinths.distant_gallery(catalogue, upper, lower, stair)
						if stand == null:
							continue
						far_galleries[upper] = stand
						add_child(stand)
					var node := far_galleries[upper]
					node.position = RectIndex.room_transform(layout, lower, frame, origin).origin
					node.visible = details_shown and not views.has(upper)
	for id: String in far_galleries.keys():
		if not wanted.has(id):
			var old := far_galleries[id]
			remove_child(old)
			old.queue_free()
			far_galleries.erase(id)

func ladder_waiting() -> bool:
	return not pending.is_empty() or not ladder.window_whole() or not resting_pool.waking.is_empty() or not local_spaces.spaces_waiting.is_empty()

func scene_waiting() -> bool:
	return ladder_waiting() or sides.tiles_waiting() or not roofing.ceilings_pending.is_empty() or roofing.lids_waiting()

func ladder_priority() -> int:
	if ladder.building(current) or (not pending.is_empty() and pending.front() == current):
		return PRIORITY_BODY_ROOM
	return PRIORITY_FILL

func stream(delta: float) -> void:
	var stepped: bool = stepped_now()
	budget.target_held_usec = DrawReach.stream_target_usec()
	budget.begin_frame(frame_mode(stepped), not stepped and reach_preload.standing_still(Time.get_ticks_msec()), scene_waiting())
	if budget.play_turn.is_valid():
		KitLoad.poll()
	follow_build()
	if budget.yield_scenery() and not budget.turn_due():
		if horizon.building:
			budget.take(DISTANT, PRIORITY_DISTANT)
		if not layout_pending and catalogue != null and ladder_waiting():
			budget.take(FILL, ladder_priority())
		if stand_in_renew.waiting() > 0:
			budget.take(REPLACE, PRIORITY_FILL)
		if not stepped and not roofing.ceilings_pending.is_empty():
			budget.take(CEILINGS, PRIORITY_ROOFS)
		if far_wanted():
			budget.queue(FAR, PRIORITY_ROOFS)
		if not stepped and roofing.lids_waiting():
			budget.take(ROOFS, PRIORITY_ROOFS)
		return
	follow_reach()
	local_spaces.apply_shells()
	local_spaces.drop_unawaited_fronts()
	barrier_preload.poll()
	edges.sync()
	_budget_wait -= delta
	if _budget_wait <= 0.0 and follow_memory and catalogue != null:
		follow_budget()
	var changed: Array[String] = []
	var at: int = lap()
	var left: int = 0
	if horizon.building:
		make_distant()
		at = lap()
	if not layout_pending and catalogue != null:
		left = budget.take(FILL, ladder_priority() if ladder_waiting() else -1)
		if left > 0:
			plans.poll()
		var fill_at: int = Time.get_ticks_usec()
		budget.open(&"fill.ladder")
		changed.append_array(ladder.step(at + left))
		budget.close(&"fill.ladder")
		note_pace(fill_at, at + left - fill_at)
		at = charge_split(FILL, at, left)
		if changed.has(current):
			welcome_body()
		left = budget.take(FILL)
		var were_retiring: bool = not retiring.is_empty()
		budget.open(&"fill.retire")
		free_retiring(at + left)
		budget.close(&"fill.retire")
		if were_retiring and retiring.is_empty():
			reserve_rooms()
			reach_preload.after_retiring()
		at = charge_split(FILL, at, left)
	if not stepped and not layout_pending and catalogue != null and overlay != null:
		var nearby: bool = not pending.is_empty() or not local_spaces.spaces_waiting.is_empty()
		var can_warm: bool = warmer.waiting(nearby, can_predict())
		left = budget.take(WARM, PRIORITY_PREFETCH if can_warm else -1)
		if left > 0:
			at = lap()
			warm_ahead(at + left)
			at = charge_split(WARM, at, left)
	if not stepped and budget.take(FILL) > 0:
		left = budget.take(FILL)
		sync_boundaries()
		at = charge_split(FILL, at, left)
	if not stepped and not roofing.ceilings_pending.is_empty():
		at = lap()
		left = budget.take(CEILINGS, PRIORITY_ROOFS)
		var done: int = roofing.build_waiting_ceilings(at + maxi(0, left - _ceiling_cost)) if left > 0 else 0
		if done > 0:
			_ceiling_cost = cost_after(_ceiling_cost, (Time.get_ticks_usec() - at) / done)
		at = charge_split(CEILINGS, at, left)
	if filled():
		_filling = false
		roofing.settle_stale_roofs()
		note_built()
	if not changed.is_empty():
		left = budget.take(FILL)
		update_boundaries_near(changed)
		at = charge_split(FILL, at, left)
	stream_far(stepped)
	if not stepped and roofing.lids_waiting():
		at = lap()
		left = budget.take(ROOFS, PRIORITY_ROOFS)
		var done: int = roofing.sync_dirty_roofs(at + maxi(0, left - _lid_cost)) if left > 0 else 0
		if done > 0:
			_lid_cost = cost_after(_lid_cost, (Time.get_ticks_usec() - at) / done)
		at = charge_split(ROOFS, at, left)
	if stand_in_renew.waiting() > 0:
		at = lap()
		left = budget.take(REPLACE, PRIORITY_FILL)
		if left > 0:
			budget.open(REPLACE)
			stand_in_renew.step(at + left)
			budget.close(REPLACE)
			at = charge_split(REPLACE, at, left)
	if mobs != null and not stepped:
		at = lap()
		left = budget.take(RoomMobs.OWNER, PRIORITY_FILL if mobs.waiting() > 0 else -1)
		if left > 0:
			mobs.step(at + left)
			charge_split(RoomMobs.OWNER, at, left)
	if budget.take(&"fill.tail") <= 0:
		return
	if cache.evicting_count() > 0:
		budget.open(CACHE_FREE)
		freed_most = maxi(freed_most, free_evicted(delta))
		budget.close()
	make_distant()
	guides.follow()
	if not stepped and not layout_pending:
		at = lap()
		left = budget.take(ReachPreload.REACH)
		reach_preload.follow_reach(at + left)
		at = charge_split(ReachPreload.REACH, at, left)
		if (surround.preparing() or reach_preload.surround_waiting()) and budget.take(ReachPreload.SURROUND_AHEAD) > 0:
			left = budget.take(ReachPreload.SURROUND_AHEAD)
			if not surround.preparing():
				var next: Array = reach_preload.next_surround()
				surround.prepare(catalogue, overlay, self, next[0], int(next[1]), str(next[2]))
			surround.prepare_some(at + left)
			at = charge_split(ReachPreload.SURROUND_AHEAD, at, left)
		if local_spaces.ahead_waiting() and local_spaces.spaces_waiting.is_empty() and pending.is_empty():
			left = budget.take(SPACES, PRIORITY_FILL)
			if left > 0 and local_spaces.build_space_ahead():
				_space_cost = cost_after(_space_cost, Time.get_ticks_usec() - at)
			at = charge_split(SPACES, at, left)
		local_spaces.sweep_if_due()
		if budget.take(&"fill.ahead") > 0 and reach_preload.ahead_waiting() and ladder.shells_waiting() == 0 and pending.is_empty() and not horizon.building \
				and plans.pending() < PLANS_WAITING_MOST:
			reach_preload.build_next_ahead()

var mobs: RoomMobs = null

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

func _enter_tree() -> void:
	budget.watch(get_tree())
	budget.share()

func leave_at_quit() -> void:
	KitLoad.history().save()
	budget.flush()

func _exit_tree() -> void:
	QuitClock.mark("the window leaves the tree (its children, the cached frames' among them, have)")
	barrier_preload.drain()
	KitLoad.history().save()
	if not QuitExit.planned():
		RoomFill.end_on(catalogue)
		CaveWebSeats.finish_all(catalogue)
		plans.queue.drain(false)
		ladder.drain_faces()
		ladder.let_houses_go()
		warmer.drop_shells()
		QuitClock.mark("the window's plans drained")
	budget.unshare()
	budget.unwatch()
	budget.flush()
	QuitClock.mark("the window's frame log written")

func frame_mode(stepped: bool) -> FrameBudget.Mode:
	if stepped:
		return FrameBudget.Mode.STEP
	if _filling or horizon.building:
		return FrameBudget.Mode.FILLING
	if reach_preload.ahead_waiting() and reach_preload.reach_on():
		if reach_preload.standing_still(Time.get_ticks_msec()):
			return FrameBudget.Mode.FILLING
	return FrameBudget.Mode.REST

static func cost_after(average: int, usec: int) -> int:
	return (average * 3 + usec) / 4

func make_distant() -> void:
	if catalogue == null:
		return
	var now: int = lap()
	if horizon.building:
		var left: int = budget.take(DISTANT, PRIORITY_DISTANT)
		if left <= 0:
			return
		if horizon.make_some(now + left):
			distant_made()
		charge_split(DISTANT, now, left)
	elif pending.is_empty() and retiring.is_empty() and cache.evicting_count() == 0:
		var left: int = budget.take(PREFETCH)
		if left < PREFETCH_LEAST_USEC:
			return
		if horizon.making_any():
			horizon.make_some(now + left)
		elif active_frame != MapLayout.WORLD or horizon.level != 0:
			horizon.prefetch(catalogue, overlay, origin, 0)
		charge_split(PREFETCH, now, left)

func charge_split(owner: StringName, since: int, left: int) -> int:
	var now: int = Time.get_ticks_usec()
	var elapsed: int = now - since
	budget.stretch(owner, elapsed - (budget.attributed - _lap_attributed), elapsed - (budget.charged - _lap_charged), left)
	_lap_attributed = budget.attributed
	_lap_charged = budget.charged
	return now

func lap() -> int:
	_lap_attributed = budget.attributed
	_lap_charged = budget.charged
	return Time.get_ticks_usec()

var _lap_attributed: int = 0
var _lap_charged: int = 0

func distant_made() -> void:
	horizon.sync_details(shown_near())
	horizon.sync_spaces(shown_spaces())

func shown_near() -> Dictionary[String, MapRoomView]:
	var none: Dictionary[String, MapRoomView] = {}
	return roofing.lidded(views) if details_shown else none

func shown_spaces() -> Dictionary:
	return local_spaces.lidded_roots() if details_shown else {}

const WARM_SCAN_PENDING: int = 16
const ARRIVAL_ROOMS: int = 9

func can_predict() -> bool:
	return not reach_preload.memory_short() and (not budget.pacing.online or budget.pacing.reason == "clear")

func shell_draft(space: StringName) -> HouseDraft:
	return warmer.shell_drafts.get(space)

func take_portal_draft(space: StringName) -> HouseDraft:
	var draft: HouseDraft = warmer.portal_drafts.get(space)
	if draft == null or not draft.ready():
		return null
	warmer.portal_drafts.erase(space)
	return draft

func warm_ahead(until: int) -> void:
	if not warmer.enabled or KitLoad.reader.closed() or Time.get_ticks_usec() >= until:
		return
	warmer.follow(catalogue, overlay)
	warmer.scan(local_spaces.spaces_waiting, pending.slice(0, WARM_SCAN_PENDING), until)
	var predict: bool = can_predict()
	var route: Array[String] = []
	if predict and Time.get_ticks_usec() < until:
		KitLoad.history().poll()
		route = reach_preload.model_route(KitWarmer.LOOK_AHEAD)
	warmer.poll(until, KitWarmer.BACKGROUND if predict else 0, route)
	if predict and Time.get_ticks_usec() < until:
		warmer.warm_kit(mini(until, Time.get_ticks_usec() + 1000))

var _stale: Dictionary[String, bool] = {}

func stale(id: String) -> bool:
	return _stale.has(id)

func stale_count() -> int:
	return _stale.size()

func stepped_now() -> bool:
	return _refreshed_frame == Engine.get_process_frames()

var views_serial: int = 0

func views_changed() -> void:
	views_serial += 1

func set_rung(view: MapRoomView, rung: int) -> void:
	view.rung = rung
	views_changed()

func show_view(id: String, view: MapRoomView) -> void:
	views[id] = view
	if far_galleries.has(id):
		far_galleries[id].visible = false
	views_changed()
	shaped.shaped_changed()
	house_fronts.let_go(id)
	view_shown.emit(view)

func erase_view(id: String) -> void:
	views.erase(id)
	if far_galleries.has(id):
		far_galleries[id].visible = details_shown
	views_changed()
	shaped.shaped_changed()
	guides.forget(id)
	_stale.erase(id)
	_side_stale.erase(id)

func discard_view(id: String) -> void:
	var old: MapRoomView = views[id]
	plans.forget(old)
	remove_child(old)
	old.queue_free()
	erase_view(id)

func replace_view(id: String) -> void:
	if _side_stale.has(id):
		rebuilt_for_sides += 1
		rebuilt_for_sides_rooms[id] = rebuilt_for_sides_rooms.get(id, 0) + 1
		_owners_dirty[id] = true
	retire(views[id])
	erase_view(id)

func stale_without_view() -> Array[String]:
	var orphans: Array[String] = []
	for id: String in _stale:
		if not views.has(id):
			orphans.append(id)
	return orphans

func flush_stale() -> void:
	drop_stale_rooms()
	for key: String in roofing.stale_roofs:
		if roofing.roofs.has(key):
			remove_child(roofing.roofs[key])
			roofing.roofs[key].queue_free()
			roofing.roofs.erase(key)
	roofing.stale_roofs.clear()

func drop_stale_rooms() -> void:
	var dropped: Array[String] = []
	for id: String in _stale.keys():
		if views.has(id):
			retire(views[id])
			erase_view(id)
			dropped.append(id)
			if _welcomed == id:
				_welcomed = ""
	_stale.clear()
	_side_stale.clear()
	if details_shown and not dropped.is_empty():
		horizon.sync_rooms(shown_near(), dropped)

func build_all_pending() -> void:
	var woken: Array[String] = ladder.settle()
	if not woken.is_empty():
		update_boundaries_near(woken)
	welcome_body()
	_filling = false
	roofing.settle_stale_roofs()
	follow_far()
	local_spaces.build_waiting_spaces()
	roofing.build_waiting_ceilings(-1)
	sync_boundaries()
	roofing.sync_dirty_roofs(-1)
	if horizon.finish_making():
		distant_made()

func settle_now() -> void:
	for round: int in range(SETTLE_ROUNDS):
		var built: Array[String] = ladder.settle()
		welcome_body()
		sync_boundaries()
		roofing.build_waiting_ceilings(-1)
		_filling = false
		roofing.settle_stale_roofs()
		if not built.is_empty():
			update_boundaries_near(built)
		follow_far()
		roofing.sync_dirty_roofs(-1)
		local_spaces.build_waiting_spaces()
		free_retiring(-1)
		cache.step(-1)
		if catalogue != null and horizon.making_any():
			if horizon.make_some(-1):
				distant_made()
		elif catalogue != null and (active_frame != MapLayout.WORLD or horizon.level != 0) \
				and horizon.prefetch(catalogue, overlay, origin, 0):
			continue
		local_spaces.apply_shells()
		stand_in_renew.step(-1)
		house_fronts.step()
		if settled():
			return

const SETTLE_ROUNDS: int = 8

func drawn_whole() -> bool:
	return pending.is_empty() and ladder.shells_waiting() == 0 and resting_pool.waking.is_empty() and local_spaces.spaces_waiting.is_empty() \
		and not roofing.lids_missing()

func settled() -> bool:
	return pending.is_empty() and ladder.window_whole() and resting_pool.waking.is_empty() and roofing.ceilings_pending.is_empty() and local_spaces.spaces_waiting.is_empty() \
		and retiring.is_empty() and not roofing.lids_waiting() and _owners_dirty.is_empty() and not horizon.making_any() and not far_waiting()

func hooks_building() -> bool:
	return not busy_hooks().is_empty()

func busy_hooks() -> PackedStringArray:
	var busy: PackedStringArray = []
	for child: Node in get_children():
		var hook := child as WindowHook
		if hook != null and hook.building():
			busy.append(hook.name)
	return busy

func building() -> bool:
	return not settled() or surround.building or surround.city.waiting() or horizon.building or hooks_building()

func busy_reasons() -> PackedStringArray:
	var out: PackedStringArray = []
	if not pending.is_empty():
		out.append("pending")
	if not ladder.window_whole():
		out.append("ladder")
	if not resting_pool.waking.is_empty():
		out.append("waking")
	if not roofing.ceilings_pending.is_empty():
		out.append("ceilings")
	if not local_spaces.spaces_waiting.is_empty():
		out.append("spaces")
	if not retiring.is_empty():
		out.append("retiring")
	if roofing.lids_waiting():
		out.append("lids")
	if not _owners_dirty.is_empty():
		out.append("owners")
	if horizon.making_any():
		out.append("horizon_job")
	if far_waiting():
		out.append("far")
	if surround.building:
		out.append("surround")
	if horizon.building:
		out.append("horizon")
	for hook: String in busy_hooks():
		out.append("hook:" + hook)
	return out

func switch_frame(frame: StringName, storey: int, wanted: Dictionary[String, bool]) -> bool:
	revision += 1
	house_fronts.clear()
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
	if holds_way_out(held) and not shares_room(held, wanted):
		cache.misses += 1
		return false
	return show_frame(cache.take(frame, storey), wanted)

func holds_way_out(entry: FrameCache.Entry) -> bool:
	for room: String in _way_out:
		if FrameCache.holds(entry, room):
			return true
	return false

var _way_out: Array[String] = []

static func shares_room(entry: FrameCache.Entry, rooms: Dictionary[String, bool]) -> bool:
	for id: String in rooms:
		if FrameCache.holds(entry, id):
			return true
	return false

var _whole_pass: bool = false
var _shown_retired: Array[String] = []

func stamp() -> Dictionary:
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	return {"catalogue": catalogue.get_instance_id(), "overlay": overlay.get_instance_id() if overlay != null else 0,
		"version": catalogue.layout.version, "origin": origin, "revision": policy.map_revision, "enabled": policy.enabled,
		"grid": grid_mode, "build": GraphicsSettings.room_build()}

func put_away(same_frame: bool = false) -> void:
	if views.is_empty() and roofing.roofs.is_empty() and local_spaces.space_roots.is_empty() and masses.is_empty() and resting_pool.resting.is_empty():
		return
	if cache.has(active_frame, drawn_storey) and holds_way_out(cache.peek(active_frame, drawn_storey)):
		take_down()
		return
	@warning_ignore("integer_division")
	var room: int = maxi(0, cache.low_rooms() / 2 - views.size())
	if resting_pool.resting.size() > room:
		for id: String in resting_pool.resting.keys().slice(0, resting_pool.resting.size() - room):
			retire(resting_pool.resting[id])
			resting_pool.resting.erase(id)
	_left = [active_frame, drawn_storey] if same_frame or views.size() + resting_pool.resting.size() <= LEFT_PIN_MOST else []
	pin_way_out()
	cache.reserve(0)
	var frame: StringName = active_frame
	var storey: int = drawn_storey
	var built_for: Dictionary = stamp()
	cache.put(frame, storey, hide_frame(), built_for)

func take_down() -> void:
	sync_far_galleries(MapLayout.WORLD)
	ladder.drop_all()
	flush_stale()
	resting_pool.flush_resting()
	for id: String in views:
		guides.forget(id)
		retire(views[id])
	views.clear()
	views_changed()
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

var follow_memory: bool = true
var _previous_pool: int = 0
var _budget_wait: float = 0.0
var _budget_told: int = -1
var _free_fast: bool = false
const FREE_PER_SECOND: float = 180.0
const FREE_FAST_PER_SECOND: float = 1440.0
const FREE_MOST: int = 24
const FREE_USEC: int = 1500
const FREE_FAST_USEC: int = 4000
var _free_owed: float = 0.0
var freed_most: int = 0

func follow_budget() -> void:
	budget.open(CACHE_BUDGET)
	follow_budget_now()
	budget.close()

func follow_budget_now() -> void:
	_budget_wait = MemoryBudget.REFRESH_SECONDS
	var held_now: int = cache.rooms_held + cache.reserved_rooms
	var facts: Dictionary = MemoryBudget.read(held_now, {}, _previous_pool)
	_previous_pool = TypedRead.int_of(facts, "pool")
	var done: Dictionary = MemoryBudget.apply(cache, facts)
	_free_fast = bool(done["low"])
	reach_preload.note_memory(facts, done)
	var rooms: int = int(facts["rooms"])
	if _budget_told < 0 or rooms > _budget_told:
		_budget_told = rooms
	if (bool(done["low"]) and int(done["evicted"]) > 0) or rooms * 10 <= _budget_told * 9:
		_budget_told = rooms
		print("%s; it shrank, %d frames evicted" % [MemoryBudget.words(facts), int(done["evicted"])])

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
		while catalogue.room_table.has(at) and steps < 16:
			var frame: StringName = layout.frame_of(at)
			var storey: int = key_storey(at)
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
	for space: StringName in at_hand():
		var entrance: String = str(layout.front_way(space).get("to", ""))
		if catalogue.room_table.has(entrance) and layout.frame_of(entrance) == space:
			pinned.append([space, key_storey(entrance)])
	for pin: Array in pinned:
		var frame: StringName = pin[0]
		if not frame in frames:
			frames.append(frame)
			storeys[frame] = int(pin[1])
		elif storeys.get(frame, int(pin[1])) != int(pin[1]):
			every[frame] = true
	for frame: StringName in every:
		storeys.erase(frame)
	cache.pin(frames, storeys)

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

func reserve_rooms() -> void:
	cache.reserve(rooms_held_here())

func rooms_held_here() -> int:
	return maxi(views.size(), desired.size()) + resting_pool.resting.size() + retiring.size()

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

func hide_frame() -> FrameState:
	for space: StringName in local_spaces.resting_spaces:
		local_spaces.space_roots[space] = local_spaces.resting_spaces[space]
	local_spaces.resting_spaces.clear()
	local_spaces.forget_ahead()
	wall_fade.clear_hidden_sight()
	var kept := FrameState.new(active_frame)
	stash(kept)
	for id: String in [_labelled, _welcomed, current]:
		if views.has(id):
			resting_pool.put_to_rest(views[id])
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
	for view: MapRoomView in views.values():
		view.visible = false
		view.stand_solid()
	for roof: MapRoof in roofing.roofs.values():
		roof.set_faded(false)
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

func restore(state: FrameState) -> void:
	views = state.views
	views_changed()
	masses = state.masses
	_stale = state.stale
	_side_stale = state.side_stale
	_owners_dirty = state.owners_dirty
	resting_pool.restore(state)
	roofing.restore(state)
	local_spaces.restore(state)
	wall_fade.restore(state)

func show_frame(entry: FrameCache.Entry, wanted: Dictionary[String, bool]) -> bool:
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	var now: Dictionary = stamp()
	var was: Dictionary = entry.stamp
	if was.get("catalogue") != now["catalogue"] or was.get("origin") != now["origin"]:
		cache.discard(entry)
		cache.drop_all()
		return false
	if was.get("overlay") != now["overlay"] or was.get("version") != now["version"] or was.get("enabled") != now["enabled"] \
			or was.get("build") != now["build"] or int(was.get("revision", -1)) < policy.configured_at:
		cache.discard(entry)
		return false
	if not shares_room(entry, wanted):
		cache.discard(entry)
		return false
	restore(entry.state)
	resting_pool.stamp(policy.map_revision)
	reach_preload.restore(entry.state)
	var again: Dictionary[String, bool] = entry.dirty.duplicate()
	if int(was.get("revision", -1)) < policy.map_revision:
		var found: Array[String] = []
		for change: Array in policy.changes_since(int(was.get("revision", -1))):
			var room: String = str(change[2])
			if not room in found:
				found.append(room)
			again[room] = true
		for room: String in DiscoveryNeighbours.beside(catalogue, found):
			again[room] = true
		for key: String in roofing.roofs:
			var lid: MapRoof = roofing.roofs[key]
			var cluster: Dictionary = BuildingIndex.on_level(buildings.building(key), int(lid.get_meta("level", horizon.level)), int(lid.get_meta("level", horizon.level)), catalogue.layout)
			var rooms: Array = cluster.get("rooms", [])
			if rooms.size() != lid.rooms.size() or rooms.any(func(room: Variant) -> bool: return not str(room) in lid.rooms):
				roofing.stale_roofs[key] = true
	var held: int = 0
	for id: String in again:
		if views.has(id):
			held += 1
	var gone: Array[String] = []
	gone.assign(again.keys())
	resting_pool.retire_resting(gone)
	if entry.stale or held * 4 > views.size():
		resting_pool.flush_resting()
		for id: String in views:
			mark_stale(id)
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
				mark_stale(id)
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
	for id: String in views.keys():
		var view: MapRoomView = views[id]
		if not wanted.has(id) and not _stale.has(id):
			views.erase(id)
			views_changed()
			resting_pool.resting[id] = view
			_shown_retired.append(id)
			continue
		if view.plan_pending:
			plans.finish(view)
		DialFollow.arrive(self, view)
		view.visible = details_shown and not local_spaces.under_shell(id)
		if view.ceiling != null:
			view.set_ceiling(roofing.ceilings)
		elif roofing.ceilings and view.ceiled:
			roofing.ceilings_pending.append(view.id)
	for roof: MapRoof in roofing.roofs.values():
		roof.visible = true
	for root: LocalSpaceRoot in local_spaces.space_roots.values():
		root.visible = details_shown
	for mass: Node3D in masses.values():
		mass.visible = details_shown
	return true

signal building_place(place: String, rooms: int)
signal place_built(place: String, rooms: int, milliseconds: int)
signal room_dressed(id: String)
signal view_shown(view: MapRoomView)
const NOTICE_ROOMS: int = 30
var _building: String = ""
var _building_rooms: int = 0
var _building_started: int = 0
var _pace_frames: int = 0
var _pace_used: int = 0
var _pace_allowed: int = 0
var _pace_short: int = 0
var _pace_waiting_most: int = 0

static func holds_arrival(_arrived: bool, _waiting: int, _wanted: int) -> bool:
	return false

func note_building(fresh: bool) -> void:
	if catalogue == null:
		return
	var place: String = place_name(active_frame)
	if (fresh or pending.size() * 2 > desired.size()) and pending.size() >= NOTICE_ROOMS and place != _building:
		_building = place
		_building_rooms = pending.size()
		_building_started = Time.get_ticks_msec()
		_pace_frames = 0
		_pace_used = 0
		_pace_allowed = 0
		_pace_short = 0
		_pace_waiting_most = 0
		print("Building %s: %d rooms, over the next frames..." % [_building, _building_rooms])
		building_place.emit(_building, _building_rooms)

func note_built() -> void:
	if _building.is_empty():
		return
	var took: int = Time.get_ticks_msec() - _building_started
	print("Built %s: %d rooms in %d ms over %d frames; the fill ran %d ms of the %d ms it was allowed; %d frames stopped with nothing ready to build (at most %d rooms waiting for their plans)."
		% [_building, _building_rooms, took, _pace_frames, roundi(_pace_used / 1000.0), roundi(_pace_allowed / 1000.0), _pace_short, _pace_waiting_most])
	place_built.emit(_building, _building_rooms, took)
	_building = ""

func filled() -> bool:
	return pending.is_empty() and ladder.rooms_building() == 0 and resting_pool.waking.is_empty()

func note_pace(since: int, allowed: int) -> void:
	if _building.is_empty() or allowed <= 0:
		return
	var used: int = Time.get_ticks_usec() - since
	_pace_frames += 1
	_pace_used += used
	_pace_allowed += allowed
	if used < allowed and not filled():
		_pace_short += 1
	_pace_waiting_most = maxi(_pace_waiting_most, plans.waiting.size())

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
		if catalogue.room_table.has(room) and catalogue.mapped(room):
			return catalogue.room_table.name_of(room)
	return "a place"

func window_rooms(around: String, reach: float) -> Array[String]:
	var linked := linked_rooms(around, reach)
	return joined(routed_rooms(around, reach, linked.size()), linked)

static func joined(routed: Array[String], linked: Array[String]) -> Array[String]:
	var result: Array[String] = routed.duplicate()
	for room: String in linked:
		if room not in result:
			result.append(room)
	return result

func linked_rooms(around: String, reach: float) -> Array[String]:
	var layout: MapLayout = catalogue.layout
	var near := Rect2(layout.centre_of(around), Vector2.ZERO).grow(reach / Grid.SIZE)
	var through: Array[String] = seen_through_rock(around, levels_drawn(around)).filter(func(room: String) -> bool: return near.intersects(layout.rect_of(room)))
	return joined(named_rooms(around), through).slice(0, limit - 1)

func named_rooms(around: String) -> Array[String]:
	return StoreyRead.seen_with(catalogue.layout, around, seen_places).filter(func(room: String) -> bool: return not catalogue.layout.undrawn(room))

func routed_rooms(around: String, reach: float, kept: int = 0) -> Array[String]:
	var layout: MapLayout = catalogue.layout
	var result: Array[String] = [around]
	var whole: bool = reach > EYES_REACH * Grid.SIZE and storey_reach(around) > 0
	var most: int = (maxi(limit, WHOLE_STOREY_MOST) if whole else limit) - kept
	var levels := levels_drawn(around)
	if layout.frame_of(around) != MapLayout.WORLD and layout.ground_record(around).has("hb"):
		for side: int in 4:
			for to: String in catalogue.known_outgoing(around, Grid.SIDES[side]):
				if result.size() >= most:
					return result
				if to in layout.beside(around, side) and layout.storey_of(to) not in levels and to not in result and not layout.deathtrap(to):
					result.append(to)
	for level: int in levels:
		for candidate: String in RectIndex.near_point(layout, layout.centre_of(around), reach / Grid.SIZE, layout.frame_of(around), level):
			if result.size() >= most:
				break
			if candidate != around and not layout.undrawn(candidate):
				result.append(candidate)
	if regime == ViewRegime.EYES and layout.frame_of(around) != MapLayout.WORLD:
		over_ramps(around, reach, levels, most, result)
	if regime == ViewRegime.EYES:
		hold_halls(around, most, result)
	return result

func seen_through_rock(around: String, levels: Array[int]) -> Array[String]:
	var layout: MapLayout = catalogue.layout
	var frame: StringName = layout.frame_of(around)
	var known: Array[String] = []
	known.assign(TypedRead.arr(TypedRead.dict(TypedRead.dict(TileStore.of(catalogue).frames, str(frame)), "sights"), around))
	return known.filter(func(room: String) -> bool:
		return catalogue.room_table.has(room) and layout.frame_of(room) == frame and layout.storey_of(room) not in levels and not layout.undrawn(room))

func follow_linked(id: String, routed: Array[String]) -> void:
	var layout: MapLayout = catalogue.layout
	var levels := levels_drawn(id)
	var seen := joined(named_rooms(id), seen_through_rock(id, levels))
	var instanced: bool = layout.frame_of(id) != MapLayout.WORLD
	grade_doors.clear()
	sight_rooms.clear()
	sight_storeys.clear()
	side_rooms.clear()
	for room: String in desired:
		var storey: int = layout.storey_of(room)
		if storey in levels:
			continue
		if instanced and room in routed:
			grade_doors.append(room)
		if room in seen:
			sight_rooms.append(room)
			if storey not in sight_storeys:
				sight_storeys.append(storey)
		if instanced or room in seen:
			side_rooms.append(room)

func hold_halls(around: String, most: int, result: Array[String]) -> void:
	var layout: MapLayout = catalogue.layout
	var stand: Array[String] = [around]
	for side: int in 4:
		for to: String in catalogue.known_outgoing(around, Grid.SIDES[side]):
			if to in layout.beside(around, side):
				stand.append(to)
	var far: Array[String] = []
	for room: String in stand:
		for member: String in RoomCeiling.hall_of(catalogue, overlay, room).get("members", []):
			if member not in result and member not in far and not layout.undrawn(member) and not layout.deathtrap(member):
				far.append(member)
	var eye: Vector2 = layout.centre_of(around)
	far.sort_custom(func(a: String, b: String) -> bool:
		return layout.centre_of(a).distance_squared_to(eye) < layout.centre_of(b).distance_squared_to(eye))
	for at: int in mini(mini(far.size(), HALL_HELD), most - result.size()):
		result.append(far[at])

const PAST_RAMP: int = 2

func over_ramps(around: String, reach: float, levels: Array[int], most: int, result: Array[String]) -> void:
	var layout := catalogue.layout
	var ground := layout.ground
	var edge: Array[String] = []
	var past: Dictionary[String, int] = {}
	for room: String in result:
		if layout.ground_record(room).has("hb") and BakedRooms.look_sky(catalogue, room) != BakedRooms.OPEN:
			edge.append(room)
			if layout.storey_of(room) not in levels:
				past[room] = 0 if ground.on_slope(room) else 1
	var sight := layout.rect_of(around).grow(reach / Grid.SIZE)
	while not edge.is_empty():
		var room: String = edge.pop_front()
		for side: int in 4:
			for to: String in catalogue.known_outgoing(room, Grid.SIDES[side]):
				var ramp := ground.on_slope(room) or ground.on_slope(to)
				if to in result or past.get(room, 0) >= PAST_RAMP or not (ramp or past.has(room)) or layout.storey_of(to) in levels \
						or to not in layout.beside(room, side) or layout.undrawn(to) or layout.deathtrap(to) or not (ground.on_slope(room) or sight.intersects(layout.rect_of(to), true)):
					continue
				if result.size() >= most:
					return
				past[to] = 0 if ground.on_slope(to) else past.get(room, 0) + 1
				result.append(to)
				edge.append(to)

func hillside_above(id: String) -> int:
	if regime != ViewRegime.EYES:
		return Vector3i.MIN.z
	var layout := catalogue.layout
	var frame := layout.frame_of(id)
	if frame == MapLayout.WORLD:
		return Vector3i.MIN.z
	var hill := TypedRead.dict(TypedRead.dict(layout.space(frame), "entry"), "hillside")
	if hill.has("storey") and layout.storey_of(id) >= TypedRead.int_of(hill, "storey"):
		return StoreyRead.highest_storey(layout, frame)
	return Vector3i.MIN.z

func levels_drawn(around: String) -> Array[int]:
	var layout: MapLayout = catalogue.layout
	var storey: int = layout.storey_of(around)
	var levels: Array[int] = []
	var shown := shown_storey(around)
	levels.assign(range(shown, floor_storey(around) - 1, -1))
	if regime == ViewRegime.EYES and StoreyRead.below_shown(layout, layout.frame_of(around)):
		var above: Array[int] = []
		above.assign(range(storey + 1, StoreyRead.highest_storey(layout, layout.frame_of(around)) + 1))
		levels = levels.slice(0, 1) + above + levels.slice(1)
	elif regime == ViewRegime.EYES:
		var top := hillside_top if around == current else hillside_above(around)
		for level: int in range(shown + 1, top + 1):
			levels.append(level)
	return levels

func over_head(id: String) -> bool:
	if catalogue == null or current.is_empty() or not catalogue.room_table.has(id) or not catalogue.room_table.has(current):
		return false
	var layout: MapLayout = catalogue.layout
	if layout.frame_of(current) != layout.frame_of(id) or not StoreyRead.below_shown(layout, layout.frame_of(id)):
		return false
	return layout.ground.stand_height(id) > layout.ground.stand_height(current) + Grid.LEVEL_HEIGHT * 0.5

func key_storey(id: String) -> int:
	var layout: MapLayout = catalogue.layout
	var storey: int = layout.storey_of(id)
	var frame: StringName = layout.frame_of(id)
	if frame == MapLayout.WORLD:
		return 0 if storey > 0 else storey
	return storey_key(frame, storey)

func storey_key(frame: StringName, storey: int, depth: int = 0) -> int:
	if depth < 16 and not StoreyRead.bank_rooms(catalogue.layout, frame, storey).is_empty():
		return storey_key(frame, storey + 1, depth + 1)
	return StoreyRead.town_base(catalogue.layout, frame, storey)

func shown_storey(id: String) -> int:
	var layout: MapLayout = catalogue.layout
	var storey: int = layout.storey_of(id)
	var frame: StringName = layout.frame_of(id)
	var least: int = StoreyRead.hill_storey(layout, id)
	if layout.ground.on_slope(id) or least > storey:
		var risen: int = maxi(floori(layout.ground.room_floor(id) / Grid.LEVEL_HEIGHT), 0)
		return clampi(storey + risen, least, maxi(least, StoreyRead.highest_storey(layout, frame)))
	if frame == MapLayout.WORLD or not StoreyRead.bank_rooms(layout, frame, storey).has(id):
		return storey
	return storey + 1

func floor_storey(id: String) -> int:
	var storey: int = catalogue.layout.storey_of(id)
	var frame: StringName = catalogue.layout.frame_of(id)
	var base: int = key_storey(id) if frame == MapLayout.WORLD else StoreyRead.town_base(catalogue.layout, frame, storey)
	if base == storey:
		return storey
	if StoreyRead.below_shown(catalogue.layout, catalogue.layout.frame_of(id)):
		return base
	if BakedRooms.look_sky(catalogue, id) == BakedRooms.UNDERGROUND:
		return storey
	return base

func surround_storey(id: String) -> int:
	var frame: StringName = catalogue.layout.frame_of(id)
	if StoreyRead.below_shown(catalogue.layout, frame):
		return catalogue.layout.storey_of(id)
	var base := floor_storey(id)
	if not FrameLandFile.has(catalogue, frame):
		return base
	var own := catalogue.layout.storey_of(id)
	if base == own:
		return shown_storey(id)
	var entry := TypedRead.dict(catalogue.layout.space(frame), "entry")
	var surface := TypedRead.int_of(TypedRead.dict(entry, "hillside"), "storey", base)
	if base < surface and surface <= own:
		return surface
	while base < own and not StoreyRead.bank_rooms(catalogue.layout, frame, base).is_empty():
		base += 1
	return ground_storey(frame, base, own)

func ground_storey(frame: StringName, least: int, most: int) -> int:
	var highest: int = least
	for storey: int in open_grounds(frame):
		if storey <= most:
			highest = maxi(highest, storey)
	return highest

func open_grounds(frame: StringName) -> Dictionary[int, bool]:
	var layout: MapLayout = catalogue.layout
	var land := FrameLandFile.of(catalogue)
	var state: Array = [land.get_instance_id(), layout.get_instance_id(), layout.version]
	var kept: Dictionary = _open_grounds.get(frame, {})
	if kept.get("state") == state:
		return kept["storeys"]
	var storeys: Dictionary[int, bool] = {}
	for id: String in SpaceRead.members_of(layout, frame):
		var storey: int = layout.storey_of(id)
		if storeys.has(storey) or layout.frame_of(id) != frame or layout.undrawn(id) or BakedRooms.look_sky(catalogue, id) != BakedRooms.OPEN:
			continue
		var index: int = land.index_of(frame, layout.rect_of(id).get_center() + Vector2(0.5, 0.5))
		if index >= 0 and land.storey_at_index(frame, index) == storey:
			storeys[storey] = true
	_open_grounds[frame] = {"state": state, "storeys": storeys}
	return storeys

func reach_for(id: String) -> int:
	if catalogue == null or not catalogue.room_table.has(id):
		return radius
	if regime != ViewRegime.EYES:
		return maxi(radius, storey_reach(id))
	var inside: bool = BakedRooms.look_sky(catalogue, id) != BakedRooms.OPEN
	return mini(radius, EYES_REACH_INSIDE if inside else EYES_REACH)

func storey_reach(id: String) -> int:
	var layout: MapLayout = catalogue.layout
	var frame: StringName = layout.frame_of(id)
	if frame == MapLayout.WORLD or not DrawReach.whole_storey():
		return 0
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
var _storey_boxes: Dictionary[String, Rect2i] = {}

func sync_masses(id: String) -> void:
	var layout: MapLayout = catalogue.layout
	var centre: Vector3i = layout.cell_of(id)
	var near_holes: Dictionary[Vector3i, bool] = {}
	var reach: int = reach_for(id)
	var houses: bool = SpaceFloor.of_space(layout, active_frame) != SpaceFloor.CAVE \
		and not (SettleRead.ring_on_footprint(layout, active_frame) and SettleRead.palisaded(layout, active_frame))
	var low: int = mini(centre.z, floor_storey(id))
	var top: int = shown_storey(id)
	for cell: Vector3i in SpaceRead.holes(layout, active_frame):
		if houses and cell.z <= top and cell.z >= low and maxi(absi(cell.x - centre.x), absi(cell.y - centre.y)) <= reach \
				and DiscoveryPolicy.of(catalogue).hole_drawn(catalogue, active_frame, cell):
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

func build_mass(cell: Vector3i) -> Node3D:
	var step: Vector3i = cell - origin
	var land: float = catalogue.layout.ground.at_cell(cell) if active_frame == MapLayout.WORLD else 0.0
	return VacatedMass.build(self, catalogue, overlay, buildings, active_frame, cell,
		Vector3(step.x * Grid.SIZE, step.z * Grid.LEVEL_HEIGHT + land, -step.y * Grid.SIZE),
		"a room of %s stood in this cell and now stands elsewhere" % ("the world" if active_frame == MapLayout.WORLD else str(active_frame)))

func retire(view: MapRoomView) -> void:
	view.let_followers_go()
	set_rung(view, RoomRung.NONE)
	plans.forget(view)
	local_spaces.room_retired()
	view.visible = false
	view.name = "Retired_" + view.name
	retiring.append(view)

func free_retiring(until: int) -> void:
	while not retiring.is_empty() and (until < 0 or Time.get_ticks_usec() < until):
		var old: MapRoomView = retiring.pop_front()
		if is_instance_valid(old):
			remove_child(old)
			old.free()

func create_room(id: String) -> void:
	if not catalogue.drawn(id):
		return
	if resting_pool.resting.has(id):
		retire(resting_pool.resting[id])
		resting_pool.resting.erase(id)
	var view: MapRoomView = ladder.build_now(id, active_frame)
	view.visible = details_shown
	if roofing.ceilings:
		view.set_ceiling(true)
	show_view(id, view)
	DialFollow.arrive(self, view)
	wall_fade.look_again(id)
	created_count += 1
	room_dressed.emit(id)

func make_view(id: String, frame: StringName) -> MapRoomView:
	var layout: MapLayout = catalogue.layout
	var timer: RoomPhases = room_phases
	if timer != null: timer.begin()
	warmer.note_built(id)
	var view := MapRoomView.new()
	view.miniature = layout.realised(id)
	view.visible = false
	view.phases = timer
	view.plans = plans
	view.edge_layer = edges; view.ground_facts.shaped = shaped
	view.drawn_view_of = view_of; view.model_walled = turf_walled; view.course_stones = sides.course_stones; view.placed_in = frame
	add_child(view)
	view.visibility_changed.connect(views_changed)
	view.floor_changed.connect(views_changed)
	view.transform = RectIndex.room_transform(layout, id, frame, origin)
	GemStand.mark_models(view, layout, id)
	shaped.shaped_changed()
	if timer != null: timer.lap(RoomPhases.NODE)
	return view

func wants_build(id: String) -> bool:
	if catalogue == null or not catalogue.drawn(id) or (views.has(id) and not _stale.has(id)):
		return false
	if resting_pool.resting.has(id):
		return false
	if _side_stale.has(id) and not still_wants_side(id):
		var alone: bool = _side_stale[id]
		_side_stale.erase(id)
		if alone:
			_stale.erase(id)
			return false
	return true

func rest_made(view: MapRoomView) -> void:
	var id: String = view.id
	if resting_pool.resting.has(id):
		retire(resting_pool.resting[id])
	resting_pool.resting[id] = view
	created_count += 1
	if not id in resting_pool.waking:
		resting_pool.waking.append(id)

func finish_shell(view: MapRoomView, queue_props: bool = true) -> void:
	FrameBudget.begin(&"room.shell", view.id)
	RoomMaterials.dress(view, catalogue, overlay)
	view.build_vault_fill(catalogue, overlay)
	view.overhead = over_head(view.id)
	set_rung(view, RoomRung.SHELL)
	FrameBudget.end(&"room.shell")
	if queue_props:
		ladder.add_props(view)

func props_piece(view: MapRoomView, stage: StringName, until: int = FrameBudget.AT_ONCE) -> bool:
	var id: String = view.id
	var more: bool = false
	var timer: RoomPhases = view.phases
	FrameBudget.begin(stage, id)
	match stage:
		&"room.props":
			more = PropLaying.advance(view, catalogue, overlay, until)
			var props_node: Node3D = view.get_node_or_null("Props") as Node3D
			if props_node != null and turf_walled(id):
				props_node.visible = false
		&"room.gems":
			GemStand.stand(view, catalogue)
		&"room.zone":
			ZoneDressing.lay(view)
			if views.get(id) == view:
				DialFollow.arrive(self, view)
			if timer != null:
				timer.lap(RoomPhases.PROPS)
		&"room.occupants":
			BridgeAbutment.build(view, catalogue)
			if mobs != null:
				mobs.build(view, catalogue)
			LocalSpaceRoot.unstretch_by(view, catalogue.layout.dims_of(id), drawn_scale(id))
			if view.miniature:
				LocalSpaceRoot.quiet_labels(view, drawn_scale(id))
		&"room.surfaces":
			BridgeArch.settle(view, catalogue)
			LavaPool.build(view, catalogue, overlay)
			view.mark_rock()
			RockHeld.hold_room(view)
			IceCoat.coat(view, catalogue)
			if timer != null:
				timer.lap(RoomPhases.FINISH)
		&"room.materials":
			MaterialLibrary.keep_under(view)
			if timer != null:
				timer.lap(RoomPhases.KEEP)
				timer.note(id)
				view.phases = null
			if views.get(id) == view:
				FrameBudget.begin(&"room.dressed", id)
				room_dressed.emit(id)
				FrameBudget.end(&"room.dressed")
	FrameBudget.end(stage)
	return more

func renew_stand_ins(node: Node) -> bool:
	if node is MapRoof:
		return roofing.renew_roof(node as MapRoof)
	if node is LocalSpaceRoot:
		return local_spaces.renew_root(node as LocalSpaceRoot)
	if not node is MapRoomView:
		return true
	var view: MapRoomView = node as MapRoomView
	if views.get(view.id) == view:
		mark_stale(view.id)
		if not view.id in pending:
			pending.append(view.id)
		return true
	if resting_pool.resting.get(view.id) == view:
		retire(view)
		resting_pool.resting.erase(view.id)
		reach_preload.replan_ahead()
		return true
	return false

func rebuild_rooms(ids: Array[String]) -> void:
	resting_pool.soil_near = {}
	var rebuilt: bool = false
	var hidden: Array[String] = []
	for id: String in ids:
		if resting_pool.resting.has(id):
			retire(resting_pool.resting[id])
			resting_pool.resting.erase(id)
			reach_preload.replan_ahead()
		if not views.has(id):
			hidden.append(id)
			continue
		discard_view(id)
		if _welcomed == id:
			_welcomed = ""
		create_room(id)
		rebuilt = true
	if not hidden.is_empty():
		cache.mark_rooms(hidden)
	if rebuilt:
		welcome_body()
		update_boundaries_near(ids)

func renew_rooms(ids: Array[String]) -> void:
	resting_pool.soil_near = {}
	resting_pool.retire_resting(ids)
	var hidden: Array[String] = []
	for id: String in ids:
		ladder.restart(id)
		if views.has(id):
			mark_stale(id)
		else:
			hidden.append(id)
		if (views.has(id) or reach_preload.wanted.has(id)) and not id in pending:
			pending.append(id)
	if not hidden.is_empty():
		cache.mark_rooms(hidden)
	if not pending.is_empty():
		nearest_first()

func reload_visuals(keep_distant: bool = false, gradual: bool = false, changed_frames: Array[StringName] = ALL_FRAMES) -> void:
	RoomFill.halt_on(catalogue)
	revision += 1
	house_fronts.clear()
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
	free_retiring(-1)
	var frame: StringName = catalogue.layout.frame_of(current) if catalogue.room_table.has(current) else MapLayout.WORLD
	if gradual and frame == active_frame:
		for id: String in views.keys():
			if catalogue.drawn(id) and views[id].transform.is_equal_approx(placement(id)):
				mark_stale(id)
			else:
				retire(views[id])
				erase_view(id)
		for key: String in roofing.roofs:
			roofing.stale_roofs[key] = true
		if not views.has(_welcomed):
			_welcomed = ""
	else:
		flush_stale()
		for id: String in views.keys():
			discard_view(id)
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
	RoomFill.halt_on(catalogue)
	if buildings.stands_on(catalogue):
		buildings.renew_approaches()
	else:
		configure_buildings()
	surround.key = ""
	leave_far()
	_marked_for = ""
	refresh(current)
	if keep_distant:
		horizon.apply_discovery(catalogue)
		horizon.sync_details(shown_near())

func renew_house_ground() -> void:
	buildings.renew_approaches()

const ALL: StringName = &"*"
const ALL_FRAMES: Array[StringName] = [ALL]

func sync_hillside_stairs() -> void:
	if active_frame == MapLayout.WORLD or catalogue == null:
		return
	var layout := catalogue.layout
	if not TypedRead.dict(layout.space(active_frame), "entry").has("hillside"):
		return
	for id: String in views:
		var upper: MapRoomView = views[id]
		if not upper.stair_frames.has("down"):
			continue
		var down := TypedRead.dict(upper.anchors, "exit:down")
		if not down.has("column") or TypedRead.text(down, "way") != "stairs" or not WayShape.drawn_room_end(down):
			continue
		var descent := upper.stair_frames["down"].get_node_or_null("Way") as Node3D
		if descent == null:
			continue
		var lower: MapRoomView = views.get(TypedRead.text(down, "column"))
		var paired := lower != null and lower.stair_frames.has("up") and TypedRead.text(TypedRead.dict(lower.anchors, "exit:up"), "way") == "stairs" \
			and lower.stair_frames["up"].has_node("Way") \
			and (lower.stair_frames["up"].get_parent() as Node3D).visible
		descent.visible = not (paired and hillside_top != Vector3i.MIN.z and layout.storey_of(upper.id) > horizon.level)

func update_boundaries() -> void:
	sync_hillside_stairs()
	roofing.roofs_dirty.clear()
	roofing.sync_roofs()
	distant_made()
	_owners_dirty.clear()
	_labelled = current
	_marked = BakedRooms.marks(catalogue, current)
	_marked_for = current
	for id: String in views:
		var view: MapRoomView = views[id]
		RoomExits.set_exit_labels_visible(view, id == current)
		RoomExits.set_exit_marks_visible(view, _marked.has(id))
		update_owners(id)
	owner_passes += 1

func sync_exit_marks(changed: Array[String]) -> void:
	if _marked_for != current:
		var near: Dictionary[String, bool] = BakedRooms.marks(catalogue, current)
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

var owner_passes: int = 0
var owner_updates: int = 0
var owner_flips: int = 0
var owner_flips_barrier: int = 0
var owner_flips_shown: int = 0

func resume_boundaries(changed: Array[String], fresh: bool = false) -> void:
	if fresh:
		var key: String = roofing.body_key()
		if not key.is_empty():
			roofing.stand_lid(key)
	else:
		roofing.sync_roofs(true)
	distant_made()
	update_boundaries_near(changed, true)

func update_boundaries_near(changed: Array[String], deferred: bool = false) -> void:
	sync_hillside_stairs()
	var touched: Dictionary[String, bool] = {}
	var layout: MapLayout = catalogue.layout
	for id: String in changed:
		touched[id] = true
		for side: int in range(4):
			for candidate: String in layout.beside(id, side):
				touched[candidate] = true
	for id: String in touched:
		var key: String = buildings.key_of(id) if not layout.realised(id) else ""
		if not key.is_empty():
			roofing.roofs_dirty[key] = true
		if deferred:
			_owners_dirty[id] = true
		elif views.has(id):
			update_owners(id)
	roofing.stand_over_body()
	if details_shown:
		horizon.sync_rooms(shown_near(), changed)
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

var _owners_dirty: Dictionary[String, bool] = {}

func sync_boundaries() -> void:
	if _owners_dirty.is_empty():
		return
	for id: String in _owners_dirty:
		if views.has(id):
			update_owners(id)
	_owners_dirty.clear()

func across_piece(id: String, side: int, piece: Array, next: Variant = null) -> Array[String]:
	var layout: MapLayout = catalogue.layout
	var found: Array[String] = []
	if piece.size() < 5 or not piece[4] is Vector2:
		var there: Vector3i = piece[2]
		return layout.taken_by(RectIndex.cell_rect(there), layout.frame_of(id), there.z, [id])
	var rect: Rect2 = layout.rect_of(id)
	var stretch: Vector2 = piece[4]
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

func shows_over(id: String, other: String) -> bool:
	var layout: MapLayout = catalogue.layout
	var mine: float = layout.scale_of(id)
	var theirs: float = layout.scale_of(other)
	if absf(mine - theirs) > 0.001:
		if carries_roof(other if mine < theirs else id, id if mine < theirs else other):
			return mine > theirs
		return mine < theirs
	if buildings != null and buildings.catalogue != null:
		var built: bool = not buildings.key_of(id).is_empty()
		if built != (not buildings.key_of(other).is_empty()):
			return built
	return int(id) < int(other)

func carries_roof(larger: String, smaller: String) -> bool:
	if buildings == null or buildings.catalogue == null or buildings.key_of(larger).is_empty():
		return false
	for direction: String in Grid.SIDES:
		if smaller in catalogue.room_table.leads(larger, direction) or larger in catalogue.room_table.leads(smaller, direction):
			return false
	return true

func lid_of(id: String) -> MapRoof:
	var key: String = buildings.key_of(id)
	if not key.is_empty() and roofing.roofs.has(key):
		var lid: MapRoof = roofing.roofs[key]
		return lid if is_instance_valid(lid) else null
	var root: LocalSpaceRoot = local_spaces.space_roots.get(catalogue.layout.space_of(id)) as LocalSpaceRoot if catalogue != null else null
	if root == null or not is_instance_valid(root):
		return null
	var covering: MapRoof = null
	for lid_key: Variant in root.roofs:
		var lid: MapRoof = root.roofs[lid_key]
		if not is_instance_valid(lid):
			continue
		if id in lid.rooms:
			return lid
		if covering == null and lid.holds(id):
			covering = lid
	return covering

func turf_walled(id: String) -> bool:
	var lid: MapRoof = lid_of(id)
	return lid != null and lid.has_meta("turf_model") and (lid.keeps_inside or not lid.holds(current))

func inside_room() -> String:
	var lid: MapRoof = lid_of(current)
	return "" if lid != null and lid.has_meta("turf_model") and lid.keeps_inside else current

func edge_context() -> EdgeContext:
	var context := EdgeContext.new()
	context.catalogue = catalogue
	context.overlay = overlay
	context.views = views
	context.shows_over = shows_over
	context.turf_walled = turf_walled
	return context

func update_owners(id: String) -> void:
	owner_updates += 1
	var view: MapRoomView = views[id]
	var layout: MapLayout = catalogue.layout
	var under_model: bool = turf_walled(id)
	var ground_changed: bool = false
	for part: String in ["Ground", "Props"]:
		var node: Node3D = view.get_node_or_null(part) as Node3D
		if node != null:
			var shown: bool = not under_model
			if part == "Ground" and node.visible != shown:
				ground_changed = true
			node.visible = shown
	if ground_changed:
		views_changed()
	for side: int in range(4):
		if not (view.long_sides[side] as Array).is_empty():
			view.wall_shells[side].visible = not under_model
			guides.set_side(id, side, not under_model)
			var next: Array = layout.beside(id, side)
			for piece: Array in view.long_sides[side]:
				var shown: bool = not under_model
				for candidate: String in across_piece(id, side, piece, next):
					if views.has(candidate):
						shown = shown and shows_over(id, str(candidate))
				(piece[0] as Node3D).visible = shown
				(piece[1] as Node3D).visible = shown
				RoomGroundFrame.show_side(view, piece[1] as Node3D, shown)
			continue
		var context: EdgeContext = edge_context()
		var owner: bool = EdgeLayer.owns_side(context, view, side)
		guides.set_side(id, side, owner)
		if view.is_in_group(&"owner_seen") and view.wall_shells[side].visible != owner:
			owner_flips += 1
			owner_flips_shown += int(owner)
			owner_flips_barrier += int(side < view.wall_groups.size() and view.wall_groups[side].is_in_group(RoomBorders.BARRIER))
		if owner and view.freed_sides.has(side):
			side_stale(id)
		elif not owner and free_unowned and RoomSides.free_side(view, side):
			sides_freed += 1
		view.wall_shells[side].visible = owner
		if side < view.wall_groups.size():
			RoomGroundFrame.show_side(view, view.wall_groups[side], owner)
	view.add_to_group(&"owner_seen")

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

var free_unowned: bool = true

var sides_freed: int = 0
var rebuilt_for_sides: int = 0
var rebuilt_for_sides_rooms: Dictionary[String, int] = {}
var _side_stale: Dictionary[String, bool] = {}

func mark_stale(id: String) -> void:
	if _side_stale.has(id):
		_side_stale[id] = false
	_stale[id] = true

func side_stale(id: String) -> void:
	if _side_stale.has(id):
		return
	_side_stale[id] = not _stale.has(id)
	_stale[id] = true
	if not id in pending:
		pending.append(id)

func still_wants_side(id: String) -> bool:
	if not views.has(id):
		return false
	var view: MapRoomView = views[id]
	var context: EdgeContext = edge_context()
	for side: int in view.freed_sides:
		if EdgeLayer.owns_side(context, view, side):
			return true
	return false

func set_details_shown(on: bool) -> void:
	if on == details_shown:
		return
	details_shown = on
	for id: String in far_galleries:
		far_galleries[id].visible = on and not views.has(id)
	guides.dirty = true
	surround.visible = on and active_frame != MapLayout.WORLD and surround.body != null
	for view: MapRoomView in views.values():
		view.visible = on and not local_spaces.under_shell(view.id) and not wall_fade.is_hidden_by_sight(view.id)
	for root: LocalSpaceRoot in local_spaces.space_roots.values():
		root.visible = on
	for mass: Node3D in masses.values():
		mass.visible = on
	distant_made()

func toggle_grid() -> void:
	set_grid_mode(GRID_MODES[(GRID_MODES.find(grid_mode) + 1) % GRID_MODES.size()])

static func grid_mode_of(value: Variant) -> String:
	if value is bool:
		return "full" if value else "off"
	var word: String = str(value)
	return word if word in GRID_MODES else "off"

func set_grid_mode(mode: String) -> void:
	grid_mode = mode if mode in GRID_MODES else "off"
	horizon.set_grid(grid_enabled, grid_mode == "soft")
	if catalogue != null:
		update_boundaries()
	guides.follow()
