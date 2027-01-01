class_name LocalSpaces
extends RefCounted

var window: MapWindow

var resting_pool: RestingPool
var roofing: WindowRoofs

func _init(owner_window: MapWindow) -> void:
	window = owner_window

func unlink() -> void:
	roofing = null
	resting_pool = null

var space_roots: Dictionary[StringName, LocalSpaceRoot] = {}
var resting_spaces: Dictionary[StringName, LocalSpaceRoot] = {}
var spaces_ahead: Array[Array] = []
var spaces_rested: int = 0
var spaces_ahead_built: int = 0
var spaces_in_steps: int = 0
var _spaces_sweep: bool = false

func sync_spaces(holding: Dictionary[String, bool], defer: bool = false) -> void:
	var layout: MapLayout = window.catalogue.layout
	var wanted: Dictionary[StringName, bool] = {}
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(window.catalogue)
	spaces_waiting.clear()
	var at_body: StringName = layout.space_of(window.current) if window.catalogue.room_table.has(window.current) else MapLayout.WORLD
	for space: StringName in held_spaces(holding):
		var miniature: bool = layout.miniature_space(space)
		wanted[space] = true
		var root: LocalSpaceRoot = space_roots.get(space)
		if root == null and resting_spaces.has(space):
			root = wake_space(space)
		var signature: int = space_signature(space, miniature, policy)
		var rebuilt: bool = false
		if root != null and root.drawn_signature != signature:
			window.remove_child(root)
			root.queue_free()
			space_roots.erase(space)
			root = null
			rebuilt = true
		if root == null:
			if defer and not rebuilt and str(layout.front_way(space).get("room", "")) != window.current \
					and not SpaceRead.within(layout, at_body, space) and not space_stands(space):
				spaces_waiting.append(space)
				continue
			root = build_space(space, signature)
			spaces_in_steps += int(defer)
		root.follow(window.current)
	_near_held = {}
	for space: StringName in wanted:
		_near_held[space] = true
	_far_held = standing_spaces() if window.far_unsure else far_spaces()
	for space: StringName in _far_held:
		if not wanted.has(space):
			wanted[space] = true
			want_far(space)
	for id: String in holding:
		var doors: Dictionary = layout.side_models_of(id)
		if doors.is_empty() or layout.frame_of(id) != window.active_frame:
			continue
		for side: int in doors:
			if not window.catalogue.mapped(id) or policy.way_unknown(window.catalogue, id, BakedRooms.SIDES[side]):
				continue
			var key := StringName("%s|%s|%d" % [doors[side]["space"], id, side])
			wanted[key] = true
			if not space_roots.has(key):
				if resting_spaces.has(key):
					wake_space(key)
				else:
					build_side_door(key, id, side, window.active_frame, true)
	for space: StringName in space_roots.keys():
		if not wanted.has(space):
			let_go(space)
	if not spaces_waiting.is_empty():
		_spaces_waiting_frame = window.active_frame
		nearest_first_spaces()
	settle_spaces()

func let_go(space: StringName) -> void:
	var old: LocalSpaceRoot = space_roots[space]
	space_roots.erase(space)
	if space_held_at_rest(space):
		old.visible = false
		resting_spaces[space] = old
	else:
		window.remove_child(old)
		old.queue_free()

var _near_held: Dictionary[StringName, bool] = {}
var _far_held: Array[StringName] = []

func far_spaces() -> Array[StringName]:
	var layout: MapLayout = window.catalogue.layout
	var found: Array[StringName] = []
	for space: StringName in held_spaces(window.far_doorways):
		if not layout.miniature_space(space):
			found.append(space)
	return found

func standing_spaces() -> Array[StringName]:
	var found: Array[StringName] = []
	for space: StringName in space_roots:
		if side_door_room(space).is_empty() and not window.catalogue.layout.miniature_space(space):
			found.append(space)
	return found

func want_far(space: StringName) -> void:
	if space_roots.has(space) or spaces_waiting.has(space):
		return
	if resting_spaces.has(space):
		wake_space(space)
		return
	spaces_waiting.append(space)
	_spaces_waiting_frame = window.active_frame

func follow_far() -> void:
	var far: Array[StringName] = far_spaces()
	if far == _far_held:
		return
	var gone: bool = false
	for space: StringName in _far_held:
		if far.has(space) or _near_held.has(space):
			continue
		spaces_waiting.erase(space)
		if space_roots.has(space):
			let_go(space)
			gone = true
	_far_held = far
	for space: StringName in far:
		want_far(space)
	nearest_first_spaces()
	if gone:
		settle_spaces()

func space_stands(space: StringName) -> bool:
	var layout: MapLayout = window.catalogue.layout
	if window.views.has(str(layout.front_way(space).get("room", ""))):
		return true
	if layout.miniature_space(space):
		for room: String in SpaceRead.members_of(layout, space):
			if window.views.has(room):
				return true
	return false

var spaces_waiting: Array[StringName] = []
var _spaces_waiting_frame: StringName = MapLayout.WORLD

var spaces_built: int = 0

func build_space(space: StringName, signature: int) -> LocalSpaceRoot:
	spaces_built += 1
	var root := LocalSpaceRoot.new()
	root.window = window
	root.drawn_signature = signature
	root.visible = window.details_shown
	window.add_child(root)
	root.configure(window.catalogue, window.overlay, space, window.buildings, window.origin, window.active_frame)
	MaterialLibrary.keep_under(root)
	space_roots[space] = root
	return root

func renew_root(root: LocalSpaceRoot) -> bool:
	var key: Variant = space_roots.find_key(root)
	if key == null:
		key = resting_spaces.find_key(root)
		if key == null:
			return false
		resting_spaces.erase(key)
		window.remove_child(root)
		root.queue_free()
		return true
	space_roots.erase(key)
	var door: String = side_door_room(key)
	if door.is_empty():
		var made: LocalSpaceRoot = build_space(key, root.drawn_signature)
		made.follow(window.current)
		made.take_over(root)
	else:
		build_side_door(key, door, int(str(key).get_slice("|", 2)), window.active_frame, true)
	window.remove_child(root)
	root.queue_free()
	return true

func wake_space(space: StringName) -> LocalSpaceRoot:
	var root: LocalSpaceRoot = resting_spaces[space]
	resting_spaces.erase(space)
	space_roots[space] = root
	root.visible = window.details_shown
	spaces_rested += 1
	LabelKinds.held_changed()
	return root

func build_side_door(key: StringName, id: String, side: int, frame: StringName, shown: bool) -> LocalSpaceRoot:
	var door := LocalSpaceRoot.new()
	door.window = window
	door.visible = shown and window.details_shown
	window.add_child(door)
	door.configure_portal(window.catalogue, window.overlay, window.catalogue.layout.side_portal(id, side), window.buildings, window.origin, frame)
	if shown:
		space_roots[key] = door
	else:
		resting_spaces[key] = door
	return door

static func side_door_room(key: StringName) -> String:
	var text: String = str(key)
	return text.get_slice("|", 1) if text.count("|") == 2 else ""

func space_held_at_rest(space: StringName) -> bool:
	if resting_pool.resting.is_empty():
		return false
	var door: String = side_door_room(space)
	if not door.is_empty():
		return resting_pool.resting.has(door)
	var layout: MapLayout = window.catalogue.layout
	if resting_pool.resting.has(str(layout.front_way(space).get("room", ""))):
		return true
	if layout.miniature_space(space):
		for room: String in SpaceRead.members_of(layout, space):
			if resting_pool.resting.has(room):
				return true
	return false

func room_retired() -> void:
	_spaces_sweep = _spaces_sweep or not resting_spaces.is_empty()

func sweep_if_due() -> void:
	if _spaces_sweep:
		sweep_resting_spaces()

func sweep_resting_spaces() -> void:
	_spaces_sweep = false
	for space: StringName in resting_spaces.keys():
		if space_held_at_rest(space):
			continue
		var old: LocalSpaceRoot = resting_spaces[space]
		resting_spaces.erase(space)
		window.remove_child(old)
		old.queue_free()

func flush_resting_spaces() -> void:
	for root: LocalSpaceRoot in resting_spaces.values():
		window.remove_child(root)
		root.queue_free()
	resting_spaces.clear()
	spaces_ahead.clear()

func note_spaces_ahead(id: String, frame: StringName, storey: int) -> void:
	var layout: MapLayout = window.catalogue.layout
	var index: Dictionary = SpaceRead.spaces_held_by(layout, frame)
	var here: bool = frame == window.active_frame and storey == window.drawn_storey
	var kept: Dictionary = {}
	if not here:
		var entry: FrameCache.Entry = window.cache.peek(frame, storey)
		if entry == null:
			return
		kept = entry.state.space_roots
	var keys: Array[StringName] = []
	for space: StringName in spaces_held_with(id, index):
		if DiscoveryPolicy.of(window.catalogue).space_streamed(window.catalogue, space):
			keys.append(space)
	var doors: Dictionary = layout.side_models_of(id)
	if layout.frame_of(id) == frame:
		for side: int in doors:
			if window.catalogue.mapped(id) and not DiscoveryPolicy.of(window.catalogue).way_unknown(window.catalogue, id, BakedRooms.SIDES[side]):
				keys.append(StringName("%s|%s|%d" % [doors[side]["space"], id, side]))
	for key: StringName in keys:
		if (here and (space_roots.has(key) or resting_spaces.has(key))) or kept.has(key):
			continue
		var waits: bool = false
		for ahead_of: Array in spaces_ahead:
			waits = waits or (ahead_of[0] == key and ahead_of[1] == frame and int(ahead_of[2]) == storey)
		if not waits:
			spaces_ahead.append([key, frame, storey])

var _ahead: LocalSpaceRoot = null

func ahead_waiting() -> bool:
	return not spaces_ahead.is_empty() or lids_ahead()

func forget_ahead() -> void:
	spaces_ahead.clear()
	_ahead = null

func lids_ahead() -> bool:
	return is_instance_valid(_ahead) and not _ahead.is_queued_for_deletion() and not _ahead.lids_waiting.is_empty() \
		and not space_roots.values().has(_ahead)

func build_space_ahead(at_once: bool = false) -> bool:
	if lids_ahead():
		return roofing.stand_space_ahead(_ahead, at_once)
	while not spaces_ahead.is_empty():
		var next: Array = spaces_ahead.pop_front()
		var key: StringName = next[0]
		if not at_once and not window.warmer.shell_ready(key):
			spaces_ahead.append(next)
			return false
		var frame: StringName = next[1]
		var storey: int = next[2]
		var layout: MapLayout = window.catalogue.layout
		var here: bool = frame == window.active_frame and storey == window.drawn_storey
		var kept: Dictionary = {}
		if here:
			if space_roots.has(key) or resting_spaces.has(key):
				continue
		else:
			var entry: FrameCache.Entry = window.cache.peek(frame, storey)
			if entry == null or entry.state.space_roots.has(key):
				continue
			kept = entry.state.space_roots
		var door: String = side_door_room(key)
		var root: LocalSpaceRoot
		if not door.is_empty():
			if resting_pool.kept_view(door) == null:
				continue
			root = build_side_door(key, door, int(str(key).get_slice("|", 2)), frame, false)
			if not here:
				resting_spaces.erase(key)
		else:
			if layout.space(key).is_empty():
				continue
			var miniature: bool = layout.miniature_space(key)
			root = LocalSpaceRoot.new()
			root.window = window
			root.drawn_signature = space_signature(key, miniature, DiscoveryPolicy.of(window.catalogue))
			root.visible = false
			window.add_child(root)
			root.configure(window.catalogue, window.overlay, key, window.buildings, window.origin, frame)
			MaterialLibrary.keep_under(root)
			root.follow(window.current)
			_ahead = root
			spaces_built += 1
			if here:
				resting_spaces[key] = root
		if not here:
			kept[key] = root
		spaces_ahead_built += 1
		return true
	return false

func build_waiting_spaces() -> void:
	if spaces_waiting.is_empty():
		return
	if _spaces_waiting_frame != window.active_frame or window.catalogue == null:
		spaces_waiting.clear()
		return
	while not spaces_waiting.is_empty():
		var space: StringName = spaces_waiting.pop_front()
		if not space_roots.has(space):
			_build_waiting(space)
	settle_spaces()

func drop_unawaited_fronts() -> void:
	if window.warmer.portal_drafts.is_empty():
		return
	var awaited: Dictionary[StringName, bool] = {}
	for space: StringName in spaces_waiting:
		awaited[space] = true
	for ahead_of: Array in spaces_ahead:
		awaited[ahead_of[0]] = true
	window.warmer.keep_fronts(awaited)

func next_space() -> StringName:
	if spaces_waiting.is_empty() or window.catalogue == null or _spaces_waiting_frame != window.active_frame \
			or _none_ready_frame == Engine.get_process_frames():
		return &""
	for space: StringName in spaces_waiting:
		if not space_roots.has(space) and window.warmer.space_read(space):
			return space
	_none_ready_frame = Engine.get_process_frames()
	return &""

func build_next(space: StringName) -> void:
	spaces_waiting.erase(space)
	_build_waiting(space)
	settle_spaces()

func _build_waiting(space: StringName) -> void:
	var miniature: bool = window.catalogue.layout.miniature_space(space)
	var root: LocalSpaceRoot = build_space(space, space_signature(space, miniature, DiscoveryPolicy.of(window.catalogue)))
	root.follow(window.current)

var _none_ready_frame: int = -1

func nearest_first_spaces() -> void:
	var rings: Dictionary[StringName, float] = {}
	for space: StringName in spaces_waiting:
		rings[space] = ring_of(space)
	spaces_waiting.sort_custom(func(a: StringName, b: StringName) -> bool: return rings[a] < rings[b])

func ring_of(space: StringName) -> float:
	var layout: MapLayout = window.catalogue.layout
	if not window.catalogue.room_table.has(window.current):
		return 0.0
	var rooms: Array[String] = [str(layout.front_way(space).get("room", ""))]
	if layout.miniature_space(space):
		for room: String in SpaceRead.members_of(layout, space):
			rooms.append(room)
	var body: Vector2 = layout.centre_of(window.current)
	var best: float = INF
	for room: String in rooms:
		if window.catalogue.room_table.has(room):
			var apart: Vector2 = (layout.centre_of(room) - body).abs()
			best = minf(best, maxf(apart.x, apart.y))
	return best

func settle_inside(id: String) -> void:
	for root: LocalSpaceRoot in space_roots.values():
		if bool(root.record.get("inside", false)) and root.outside_room() == id:
			settle_spaces()
			return

func settle_spaces() -> void:
	for space: StringName in space_roots:
		var root: LocalSpaceRoot = space_roots[space]
		var around: LocalSpaceRoot = space_roots.get(root.record.get("parent", MapLayout.WORLD))
		if around != null:
			around.open_ground(root.record, root.cellar_only())
		if bool(root.record.get("inside", false)):
			var yard: MapRoomView = window.view_of(root.outside_room())
			if yard != null:
				yard.visible = window.details_shown and not root.cellar_only()
	window.horizon.sync_spaces(window.shown_spaces())

func lidded_roots() -> Dictionary:
	var whole: Dictionary[StringName, LocalSpaceRoot] = {}
	for space: StringName in space_roots:
		if not space_roots[space].lacks_lid():
			whole[space] = space_roots[space]
	return whole

static func homes_over(layout: MapLayout, index: Dictionary) -> Dictionary:
	if not index.has("homes_over"):
		var found: Dictionary[String, Array] = {}
		for space: StringName in TypedRead.dict(index, "order"):
			var record: Dictionary = layout.space(space)
			if not SpaceSchema.legend_house(record):
				continue
			for room: String in HouseKitRoofs.stood_over(SpaceSchema.front_into(record)):
				if not found.has(room):
					found[room] = []
				found[room].append(space)
		index["homes_over"] = found
	return TypedRead.dict(index, "homes_over")

func spaces_held_with(room: String, index: Dictionary) -> Array[StringName]:
	var held: Array[StringName] = []
	held.assign(TypedRead.arr(TypedRead.dict(index, "by_room"), room))
	var standing: Array[StringName] = []
	standing.assign(TypedRead.arr(homes_over(window.catalogue.layout, index), room))
	held.append_array(standing)
	if window.catalogue.discovering():
		for space: StringName in HouseReach.places_beside(window.catalogue, room):
			if TypedRead.dict(index, "order").has(space):
				held.append(space)
	return held

func held_spaces(holding: Dictionary[String, bool], frame: StringName = window.active_frame) -> Array[StringName]:
	var index: Dictionary = SpaceRead.spaces_held_by(window.catalogue.layout, frame)
	var order: Dictionary = index["order"]
	var found: Dictionary[StringName, bool] = {}
	for room: String in holding:
		for space: StringName in spaces_held_with(room, index):
			found[space] = true
	var held: Array[StringName] = []
	for space: StringName in found:
		if DiscoveryPolicy.of(window.catalogue).space_streamed(window.catalogue, space):
			held.append(space)
	held.sort_custom(func(a: StringName, b: StringName) -> bool: return int(order[a]) < int(order[b]))
	return held

func space_signature(space: StringName, miniature: bool, policy: DiscoveryPolicy) -> int:
	var legend: bool = SpaceSchema.legend_house(window.catalogue.layout.space(space))
	var shut := not HouseKitCrown.shut_seen(window.catalogue, str(space)).is_empty()
	return drawn_signature(space) if policy.enabled and (miniature or legend or shut) else 0


func drawn_signature(space: StringName) -> int:
	var layout: MapLayout = window.catalogue.layout
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(window.catalogue)
	var parts: PackedStringArray = ["1" if policy.space_drawn(window.catalogue, space) else "0"]
	for nested: StringName in RectIndex.spaces_in(layout, space):
		parts.append("%s=%d" % [nested, int(policy.space_drawn(window.catalogue, nested))])
	var houses := BuildingIndex.standing(window.catalogue)
	for room: String in SpaceRead.members_of(layout, space):
		if window.catalogue.drawn(room):
			parts.append(room)
		elif houses.has(room):
			parts.append("outside " + room)
	parts.append("bays=%s" % str(HouseKitCrown.shut_seen(window.catalogue, str(space))))
	var record: Dictionary = layout.space(space)
	if SpaceSchema.legend_house(record):
		var entrance: String = SpaceSchema.front_into(record)
		for side: String in Grid.SIDES:
			parts.append("%s=%d" % [side, int(HouseDoor.kept_from_outside(window.catalogue, entrance, side))])
		parts.append("roof=%d" % HouseKitRoofs.left_by(window.catalogue, entrance))
		parts.append("shut=%d" % int(HouseDoor.house_shut(window.catalogue, SpaceRead.members_of(layout, space))))
	return hash("|".join(parts))

func resync_spaces() -> void:
	var holding: Dictionary[String, bool] = {}
	for id: String in window.desired:
		holding[id] = true
	sync_spaces(holding)

func under_shell(id: String) -> bool:
	for root: LocalSpaceRoot in _shelled:
		if is_instance_valid(root) and root.hides(id, window.current):
			return true
	return false

func shelled_roots() -> Array[LocalSpaceRoot]:
	var standing: Array[LocalSpaceRoot] = []
	for root: LocalSpaceRoot in _shelled:
		if is_instance_valid(root) and root.shell != null:
			standing.append(root)
	return standing

var _shelled: Array[LocalSpaceRoot] = []
var _shells_for: String = ""

func apply_shells() -> void:
	_shelled.clear()
	for root: LocalSpaceRoot in space_roots.values():
		if root.shell != null:
			_shelled.append(root)
	if _shelled.is_empty():
		_shells_for = ""
		return
	if shells_key() == _shells_for:
		return
	for root: LocalSpaceRoot in _shelled:
		root.apply_shell(window.current)
	_shells_for = shells_key()

func shells_key() -> String:
	var key: String = "%s|%d" % [window.current, window.views.size()]
	for root: LocalSpaceRoot in _shelled:
		key += "|%d:" % root.get_instance_id()
		for id: String in root.wanted:
			key += "%d" % int(window.views.has(id) and (window.views[id] as MapRoomView).visible)
	return key

func stash(state: FrameState) -> void:
	state.space_roots = space_roots

func restore(state: FrameState) -> void:
	space_roots = state.space_roots
