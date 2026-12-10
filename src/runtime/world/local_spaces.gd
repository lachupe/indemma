class_name LocalSpaces
extends RefCounted
## The local spaces' roots of a MapWindow, moved out of MapWindow (R3 of docs/tasks/optimize/PLAN.md): one
## LocalSpaceRoot for each space standing in the frame drawn whose rooms the window holds (sync_spaces()), the
## models at portals' other ways in, the roots kept at rest beside the rooms at rest, those built ahead of the body,
## those a step left to the frames (spaces_waiting), and the places' standing models over the rooms they hide
## (apply_shells(), under_shell()). It owns the roots (`space_roots`, which goes into the cache with its frame:
## MapWindow.hide_frame(), show_frame()), the roots at rest and waiting, the shells and its counters.

## The window this belongs to: what it draws (`views`, `desired`, `pending`, `current`, the frame and storey), the
## cache, the budget, the plans and the other subsystems are the window's, reached through it.
var window: MapWindow

## The window's other subsystems this one works with, set once by MapWindow._init() (link_subsystems()) and let go of when
## the window is freed; the window is no longer the way to them (ARCH.14).
var resting_pool: RestingPool

func _init(owner_window: MapWindow) -> void:
	window = owner_window

## Lets go of the links so the subsystems do not hold each other alive.
func unlink() -> void:
	resting_pool = null

## The spaces standing in the frame drawn whose anchor room the window holds, by id: each a model
## or a miniature of its own rooms (LocalSpaceRoot).
var space_roots: Dictionary[StringName, LocalSpaceRoot] = {}
## The roots of the spaces the window does not stand for now, kept built and hidden with the rooms at rest that hold
## them (TODO P.13 stage 2, C): those whose rooms left the window, and those built ahead of the body with the rooms of
## its reach (spaces_ahead). Taken back as they are when the window holds their rooms again (sync_spaces()), instead
## of built: a room woken from rest built its space's root in the step's own frame, 3-5 ms at the median and 15 at the
## worst. They go when no room that holds them is drawn or at rest (sweep_resting_spaces()), with the rooms at rest
## when what those were built from changes (flush_resting()), and with their frame into the cache (hide_frame()).
var resting_spaces: Dictionary[StringName, LocalSpaceRoot] = {}
## The spaces whose roots are to be built ahead, each [space or side door's key, frame, storey], nearest first: those
## the rooms built out of sight hold (build_ahead(), note_spaces_ahead()). One a frame, outside the steps' frames.
var spaces_ahead: Array[Array] = []
## How many roots were taken back from rest instead of built, how many were built ahead, and how many were built in
## a step's own frame: for the tests and the probes.
var spaces_rested: int = 0
var spaces_ahead_built: int = 0
var spaces_in_steps: int = 0
var _spaces_sweep: bool = false

## One LocalSpaceRoot for each space standing in the frame drawn -- or nested in one of its miniatures,
## which stand in it too -- whose anchor room or any of whose rooms the window holds, and none for any other:
## a portal's model, or what a miniature has besides its rooms, which are the window's own
## (MapLayout.realise()): its lids, its rock, its ground and its closed masses (LocalSpaceRoot).
##
## With `defer` (a step, refresh()) a space coming into the window is left to the window's frames
## (spaces_waiting, build_waiting_spaces()), but one the body is at -- the room its main way is entered from
## (MapLayout.front_way()), or one of its rooms -- and
## one built again for Discovery mode: its model cost 13-19 ms the first time for a cave under its rock or a
## cave's or village's model (RockMass.make()), in the step's own frame. It comes in at the window's edge,
## where its rooms too are built in the frames after the step, and the distant map keeps its tile until it
## stands (MapHorizon.sync_spaces() hides the tiles of the spaces built only).
func sync_spaces(holding: Dictionary[String, bool], defer: bool = false) -> void:
	var layout: MapLayout = window.catalogue.layout
	var wanted: Dictionary[StringName, bool] = {}
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(window.catalogue)
	spaces_waiting.clear()
	var at_body: StringName = layout.space_of(window.current) if window.catalogue.rooms.has(window.current) else MapLayout.WORLD
	for space: StringName in held_spaces(holding):
		var miniature: bool = layout.miniature_space(space)
		wanted[space] = true
		var root: LocalSpaceRoot = space_roots.get(space)
		# At rest: taken back as it is.
		if root == null and resting_spaces.has(space):
			root = wake_space(space)
		# What a miniature's root builds follows which of its rooms are drawn and whether it and the spaces nested
		# in it are (LocalSpaceRoot.configure(), follow()): the ground cut round its rooms, their lids, its rock and
		# masses. With Discovery mode on that changes a room at a time, so the root is built again when it does --
		# not only on a full refresh -- or a room seen then unseen left its hole and lid, and one entered later had
		# none (FIX.12).
		var signature: int = drawn_signature(space) if miniature and policy.enabled else 0
		var rebuilt: bool = false
		if root != null and root.drawn_signature != signature:
			window.remove_child(root)
			root.queue_free()
			space_roots.erase(space)
			root = null
			rebuilt = true
		if root == null:
			# Nor one whose room stands already -- taken back from rest (wake()), or of a frame shown again: it stood
			# with that room before, and left waiting it stood a frame without its lids and ground
			# (tests/spaces_index_smoke.gd).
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
	_far_held = far_spaces()
	for space: StringName in _far_held:
		if not wanted.has(space):
			wanted[space] = true
			want_far(space)
	# The models at portals' other ways in, by the rooms of the frame the window holds
	# (MapLayout.place_side_doors()): keyed apart from the spaces, by the space, the room and the side.
	for id: String in holding:
		var doors: Dictionary = layout.side_models_of(id)
		if doors.is_empty() or layout.frame_of(id) != window.active_frame:
			continue
		for side: int in doors:
			# Its way in is this room's side: known once the room is, unless the way is a secret not found.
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
		# Nearest first, as the rooms are built: by where the first room holding each comes in the window.
		var nearest: Dictionary[String, int] = {}
		for index: int in range(window.desired.size()):
			nearest[window.desired[index]] = index
		var rank: Dictionary[StringName, int] = {}
		for space: StringName in spaces_waiting:
			var best: int = int(nearest.get(str(layout.front_way(space).get("room", "")), 1 << 30))
			if layout.miniature_space(space):
				for room: String in SpaceRead.members_of(layout, space):
					best = mini(best, int(nearest.get(room, 1 << 30)))
			rank[space] = best
		spaces_waiting.sort_custom(func(a: StringName, b: StringName) -> bool: return rank[a] < rank[b])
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
	for space: StringName in held_spaces(window.far_rooms):
		if not layout.miniature_space(space):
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
	if gone:
		settle_spaces()

## Whether a room holding a space is built: the room its main way is entered from (MapLayout.front_way()), or for a
## miniature any of its rooms (build_waiting_spaces()).
func space_stands(space: StringName) -> bool:
	var layout: MapLayout = window.catalogue.layout
	if window.views.has(str(layout.front_way(space).get("room", ""))):
		return true
	if layout.miniature_space(space):
		for room: String in SpaceRead.members_of(layout, space):
			if window.views.has(room):
				return true
	return false

## The spaces coming into the window a step left to its frames (sync_spaces()), nearest first, all of the frame
## `_spaces_waiting_frame`; each built by build_waiting_spaces() once a room of the window that holds it is.
var spaces_waiting: Array[StringName] = []
var _spaces_waiting_frame: StringName = MapLayout.WORLD

## How many spaces' roots were built (build_space()): for the tests and the probes.
var spaces_built: int = 0

## Builds the root of a space held (sync_spaces()) and keeps it in space_roots.
func build_space(space: StringName, signature: int) -> LocalSpaceRoot:
	spaces_built += 1
	var root := LocalSpaceRoot.new()
	root.window = window
	root.drawn_signature = signature
	root.visible = window.details_shown
	window.add_child(root)
	_shells_for = ""
	root.configure(window.catalogue, window.overlay, space, window.buildings, window.origin, window.active_frame)
	MaterialLibrary.keep_under(root)
	space_roots[space] = root
	return root

func renew_root(root: LocalSpaceRoot) -> void:
	var key: Variant = space_roots.find_key(root)
	if key == null:
		key = resting_spaces.find_key(root)
		if key != null:
			resting_spaces.erase(key)
			window.remove_child(root)
			root.queue_free()
		return
	space_roots.erase(key)
	var door: String = side_door_room(key)
	if door.is_empty():
		build_space(key, root.drawn_signature).follow(window.current)
	else:
		build_side_door(key, door, int(str(key).get_slice("|", 2)), window.active_frame, true)
	window.remove_child(root)
	root.queue_free()
	_shells_for = ""

## Takes a space's root back from rest (resting_spaces) into the roots the window stands for, as it was built.
func wake_space(space: StringName) -> LocalSpaceRoot:
	var root: LocalSpaceRoot = resting_spaces[space]
	resting_spaces.erase(space)
	space_roots[space] = root
	root.visible = window.details_shown
	_shells_for = ""
	spaces_rested += 1
	return root

## The model at a portal's other way in on `side` of room `id` (MapLayout.place_side_doors()), as a root of `frame`,
## kept under its key: among the roots the window stands for where `shown`, at rest otherwise.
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

## The room a side door's key names ("space|room|side"), or "" for a space's own id.
static func side_door_room(key: StringName) -> String:
	var text: String = str(key)
	return text.get_slice("|", 1) if text.count("|") == 2 else ""

## Whether a room holding `space` (a space's id, or a side door's key) is at rest: its main way's room, for a miniature any of
## its rooms, and for a side door its room.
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

## A room was retired (MapWindow.retire()): the roots at rest are looked at again, and one whose rooms have all
## gone goes (sweep_resting_spaces()).
func room_retired() -> void:
	_spaces_sweep = _spaces_sweep or not resting_spaces.is_empty()

## Sweeps the roots at rest if a room was retired since the last sweep (MapWindow.stream()).
func sweep_if_due() -> void:
	if _spaces_sweep:
		sweep_resting_spaces()

## Frees the roots at rest that no room at rest holds any more (the rooms at rest were trimmed or retired).
func sweep_resting_spaces() -> void:
	_spaces_sweep = false
	for space: StringName in resting_spaces.keys():
		if space_held_at_rest(space):
			continue
		var old: LocalSpaceRoot = resting_spaces[space]
		resting_spaces.erase(space)
		window.remove_child(old)
		old.queue_free()

## Frees every root at rest, and forgets those to be built ahead.
func flush_resting_spaces() -> void:
	for root: LocalSpaceRoot in resting_spaces.values():
		window.remove_child(root)
		root.queue_free()
	resting_spaces.clear()
	spaces_ahead.clear()

## Notes the spaces a room built out of sight holds, of the frame and storey it was built into, whose roots stand
## nowhere yet: built ahead over the frames after (build_space_ahead()).
func note_spaces_ahead(id: String, frame: StringName, storey: int) -> void:
	var layout: MapLayout = window.catalogue.layout
	var by_room: Dictionary = SpaceRead.spaces_held_by(layout, frame)["by_room"]
	var here: bool = frame == window.active_frame and storey == window.drawn_storey
	var kept: Dictionary = {}
	if not here:
		var entry: FrameCache.Entry = window.cache.peek(frame, storey)
		if entry == null:
			return
		kept = entry.state.space_roots
	var keys: Array[StringName] = []
	for space: StringName in by_room.get(id, []):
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

## Builds the next root waiting to be built ahead (spaces_ahead), hidden: of the frame and storey drawn into the roots
## at rest, of another into the cache's entry for it. Whether one was built.
func build_space_ahead() -> bool:
	while not spaces_ahead.is_empty():
		var next: Array = spaces_ahead.pop_front()
		var key: StringName = next[0]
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
			# Still worth it only while its room stands out of sight.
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
			root.drawn_signature = drawn_signature(key) if miniature and DiscoveryPolicy.of(window.catalogue).enabled else 0
			root.visible = false
			window.add_child(root)
			root.configure(window.catalogue, window.overlay, key, window.buildings, window.origin, frame)
			MaterialLibrary.keep_under(root)
			# Its lids as they stand with the body outside it (LocalSpaceRoot.follow()): built here, not in the step.
			root.follow(window.current)
			spaces_built += 1
			if here:
				resting_spaces[key] = root
		if not here:
			kept[key] = root
		spaces_ahead_built += 1
		return true
	return false

## Builds the spaces waiting (spaces_waiting) while `fits` says one more may be, called with how many were built,
## each once a room holding it stands (its main way's room, or one of a miniature's rooms), or all of them with `all`; and
## settles the spaces again if any was. How many were built.
func build_waiting_spaces(fits: Callable, all: bool = false) -> int:
	if spaces_waiting.is_empty():
		return 0
	if _spaces_waiting_frame != window.active_frame or window.catalogue == null:
		spaces_waiting.clear()
		return 0
	var layout: MapLayout = window.catalogue.layout
	var built: int = 0
	var index: int = 0
	while index < spaces_waiting.size() and bool(fits.call(built)):
		var space: StringName = spaces_waiting[index]
		if space_roots.has(space):
			spaces_waiting.remove_at(index)
			continue
		var standing: bool = all or window.views.has(str(layout.front_way(space).get("room", "")))
		if not standing and layout.miniature_space(space):
			for room: String in SpaceRead.members_of(layout, space):
				if window.views.has(room):
					standing = true
					break
		if not standing:
			index += 1
			continue
		spaces_waiting.remove_at(index)
		var miniature: bool = layout.miniature_space(space)
		var root: LocalSpaceRoot = build_space(space, drawn_signature(space) if miniature and DiscoveryPolicy.of(window.catalogue).enabled else 0)
		root.follow(window.current)
		built += 1
	if built > 0:
		settle_spaces()
	return built

## With the body in the cellar of a miniature, what would cover it is taken off: the ground of the
## miniature it is nested in, over it, and the room it stands inside, if it stands inside its
## anchor room -- a hut in a yard. And the distant map hides the tiles of the spaces built in detail.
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
	window.horizon.sync_spaces(space_roots if window.details_shown else {})

## The spaces the window stands for the rooms it holds in `frame`, in the order it builds them: of the frame's spaces
## and those nested in its miniatures, each drawn (DiscoveryPolicy.space_streamed()) whose main way's room, any of whose
## Portals' rooms outside it (FEAT.105, A11) or, for a miniature, any of whose rooms the window holds -- a miniature's
## rooms may stand in the window while that room does not. Read from MapLayout.spaces_held_by() by the rooms held, not by a
## walk of every space of the frame, which was 946 in the world's and about 2-4 ms a step (TODO P.8);
## tests/spaces_index_smoke.gd checks the two agree.
func held_spaces(holding: Dictionary[String, bool], frame: StringName = window.active_frame) -> Array[StringName]:
	var index: Dictionary = SpaceRead.spaces_held_by(window.catalogue.layout, frame)
	var by_room: Dictionary = index["by_room"]
	var order: Dictionary = index["order"]
	var found: Dictionary[StringName, bool] = {}
	for room: String in holding:
		for space: StringName in by_room.get(room, []):
			found[space] = true
	var held: Array[StringName] = []
	for space: StringName in found:
		if DiscoveryPolicy.of(window.catalogue).space_streamed(window.catalogue, space):
			held.append(space)
	held.sort_custom(func(a: StringName, b: StringName) -> bool: return int(order[a]) < int(order[b]))
	return held

## What a miniature's root is built from that Discovery mode changes (sync_spaces()): which of its rooms are drawn,
## and whether it and each space nested in it are.
func drawn_signature(space: StringName) -> int:
	var layout: MapLayout = window.catalogue.layout
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(window.catalogue)
	var parts: PackedStringArray = ["1" if policy.space_drawn(window.catalogue, space) else "0"]
	for nested: StringName in RectIndex.spaces_in(layout, space):
		parts.append("%s=%d" % [nested, int(policy.space_drawn(window.catalogue, nested))])
	for room: String in SpaceRead.members_of(layout, space):
		if window.catalogue.drawn(room):
			parts.append(room)
	return hash("|".join(parts))

## Takes a Discovery change into the spaces of the rooms the window holds now (sync_spaces()), where the
## window itself need not be refreshed.
func resync_spaces() -> void:
	var holding: Dictionary[String, bool] = {}
	for id: String in window.desired:
		holding[id] = true
	sync_spaces(holding)

## Whether a room is one a place's standing model hides (LocalSpaceRoot.hides()): asked wherever a room is shown.
## Of the roots with a model only (`_shelled`): a step into a town shows 170 rooms, and asking every root of each cost
## 4 ms of it (tests/instance_cache_smoke.gd's step).
func under_shell(id: String) -> bool:
	for root: LocalSpaceRoot in _shelled:
		if is_instance_valid(root) and root.hides(id, window.current):
			return true
	return false

## The roots that have a model (apply_shells() lists them when a root is built, woken or gone), and for what the
## shells were last applied: the body's room, how many rooms and roots, and which rooms under a shell are shown.
var _shelled: Array[LocalSpaceRoot] = []
var _shells_for: String = "?"
var _shells_roots: int = -1

## Stands every place's model or takes it off, and hides or shows the rooms under it, by where the body is
## (LocalSpaceRoot.apply_shell()): once the roots and the rooms are built, and when either or the body's room changes.
## Not the lids' pass: that needs a camera, and what a window draws must not hang on whether it was looked at.
func apply_shells() -> void:
	if _shells_for.is_empty() or _shells_roots != space_roots.size():
		_shells_roots = space_roots.size()
		_shelled.clear()
		for root: LocalSpaceRoot in space_roots.values():
			if root.shell != null:
				_shelled.append(root)
		_shells_for = "?"
	if _shelled.is_empty():
		return
	var key: String = shells_key()
	if key == _shells_for:
		return
	for root: LocalSpaceRoot in _shelled:
		root.apply_shell(window.current)
	_shells_for = shells_key()

func shells_key() -> String:
	var key: String = "%s|%d" % [window.current, window.views.size()]
	for root: LocalSpaceRoot in _shelled:
		for id: String in root.wanted:
			key += "%d" % int(window.views.has(id) and (window.views[id] as MapRoomView).visible)
	return key

## The frame is being put away (MapWindow.hide_frame()): the roots of its spaces go into `state`.
func stash(state: FrameState) -> void:
	state.space_roots = space_roots

## The frame is shown again (MapWindow.show_frame()): its spaces' roots are the window's.
func restore(state: FrameState) -> void:
	space_roots = state.space_roots
