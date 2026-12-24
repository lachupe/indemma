extends Node

# Whether the doors of the room the body stands in are open or shut, as MUME says, and the leaves
# in the world swung to match. Joined through the explorer's add_feature hook.
#
# MUME's GMCP Room.Info lists each exit of the room with its flags, and a door that is shut carries
# "closed"; Room.UpdateExits restates the exits that changed, and `false` for one that has gone,
# which is what a secret door does when it is shut again. Both are relayed by MMapper as MUME sent
# them, so they are read here, keyed by the room's MUME server id and the direction. Only the
# body's room is known: the rest of the map keeps its doors shut, which is how MapRoomView builds
# them, and what was known of a room is forgotten when the body leaves it or the link drops.
#
# A fight fills the air with open and close. A door swings at most once in SWING_GAP_MS; a change
# that comes sooner waits for the gap to pass and then swings the door to whatever MUME said last,
# or leaves it be if that is where it already stands. So a door opened and shut four times a second
# swings now and then and always comes to rest as MUME left it.
#
# A door opens away from the character, as a door pushed open (TODO 3.3): the body's room's copy of it swings into
# the room across, and the room across's copy into itself, so that whichever copy the window shows swings the same
# way. An exit MUME lists by a side the map has walled -- a way the map lacks -- is drawn as an open doorway in that
# wall while the body is in the room (MapRoomView.listed_openings); one the map has but MUME leaves out is drawn
# as the map has it, shut.
#
# Since TODO 8.13 step 6 it also keeps, as plain data for the door row (src/runtime/hud/door_row.gd) and the place actions:
#   - what MUME printed of a door beyond open and shut: MMapper.Room.Door {room, doors: [{dir, name, state,
#     since}]}, whole at each change (locked, iced, blocked, broken, molten), read as it comes and never guessed.
#     It stands until the package says otherwise or the body leaves the room (MMapper begins every room afresh), and
#     it follows a command the player typed as much as a button (step 3). A door the package gives no side is the
#     door of that name, or the room's only one (doors_for()). An MMapper older than 2026-10-01 does not send it;
#     without it state_of() answers from Room.Info alone (open, closed, unknown);
#   - the names of doors learnt: one MUME printed (the package's `name`, kept while the body is in the room) and
#     one the player typed himself (`open stonedoor d`: note_typed(), kept for the session). Not saved. They win over
#     the map's word, which is MapDoorWord's by the Discovery setting (FEAT.369, ADR 0162; docs/current/
#     session-and-protocol.md, "Place actions and doors"): SessionController.door_word().

## A door's state or a door's name changed: whoever shows the doors asks again.
signal changed
signal swung(direction: String, opened: bool)
signal lock_turned(direction: String)
## A door of the body's room was opened, closed or locked from the other side (MMapper.Room.Door's `by`, TODO G.3):
## the map's word for its side, its name ("" where none is known) and its new state.
signal far_side(direction: String, name: String, state: String)

var _ways: Dictionary[String, Dictionary] = {}

## MMapper.Room.Door's `by` for a change made beyond the door (G.3).
const FAR_SIDE: String = "other side"
## MMapper.Room.Door's words for a door's state.
const STATES: PackedStringArray = ["open", "closed", "locked", "iced", "blocked", "broken", "molten", "unknown"]
## The commands whose last two words are a door's name and its direction, when the player types them.
const PRINTED_OPEN: PackedStringArray = ["open", "broken"]
const PRINTED_SHUT: PackedStringArray = ["closed", "locked", "iced", "blocked", "molten"]
const DOOR_VERBS: PackedStringArray = ["open", "close", "unlock", "lock", "pick", "bash", "knock"]
const DOOR_SPELLS: PackedStringArray = ["'break door'", "'block door'"]
## MUME's own word for any door that is not hidden: never kept as a name.
const ANY_DOOR: String = "exit"

## Room (MUME's server id) -> direction -> {state, since}: what MUME printed, as MMapper.Room.Door gives it.
var said: Dictionary = {}
## Room -> the doors the package gave no side: [{name ("" where none), state, since}].
var sideless: Dictionary = {}
## Room -> direction -> the door's name as learnt this session; and from whom ("mume" or "typed").
var names: Dictionary = {}
var name_sources: Dictionary = {}

## The shortest time between the starts of two swings of one door.
const SWING_GAP_MS: int = 1000
## MUME's names for the directions of the exits in Room.Info, and the map's.
const DIRECTIONS: Dictionary[String, String] = {"n": "north", "e": "east", "s": "south", "w": "west",
	"u": "up", "d": "down"}
const OPPOSITE: Dictionary[String, String] = {"north": "south", "south": "north", "east": "west",
	"west": "east", "up": "down", "down": "up"}

## The typed contexts, bound by add_feature before this joins the tree (ARCH.17); null in a bare DoorState.
var ctx: Contexts = null
## The MUME server id of the room the body stands in, as the last Room.Info gave it; "" when none.
var room: String = ""
## Per direction of that room: whether MUME last said it is open.
var open: Dictionary[String, bool] = {}
## Per direction: whether its door is drawn open, or swinging open. Behind `open` while a swing
## waits out its gap.
var shown: Dictionary[String, bool] = {}
## Per direction: when its door's last swing began, in engine milliseconds.
var swung_at: Dictionary[String, int] = {}
## Directions whose door has a swing waiting for its gap to pass.
var waiting: Dictionary[String, bool] = {}
## How many swings have been drawn since this started. For the tests.
var swings: int = 0
## The directions of the body's room MUME lists, as the last Room.Info and the Room.UpdateExits since gave them.
var listed: Dictionary[String, bool] = {}
## The keys this put in MapRoomView.listed_openings, "room:side", for the sides it opened.
var openings: Dictionary[String, bool] = {}
## Per direction with a swing waiting: when its gap has passed, in now_ms()'s milliseconds.
var _due: Dictionary[String, int] = {}
## A time source in milliseconds in place of the engine's, for the tests: the gaps are then counted
## in it, and a test moves it on and calls advance() instead of waiting out a second by the clock
## (the wall-clock checks failed under load).
var clock: Callable = Callable()

func _init() -> void:
	name = "DoorState"
	set_process(false)

func bind_contexts(contexts: Contexts) -> void:
	ctx = contexts

func _enter_tree() -> void:
	WayObject.use_doors(self)

func _ready() -> void:
	if ctx == null:
		return
	var router: PackageRouter = ctx.session.router()
	router.on_each([Protocol.ROOM_INFO, Protocol.ROOM_UPDATE_EXITS, Protocol.MMAPPER_ROOM_DOOR], on_package)
	router.on_session_state(on_session_state)
	ctx.map.window().child_entered_tree.connect(func(node: Node) -> void:
		if node is MapRoomView and not room.is_empty():
			dress_view.call_deferred(node))

func on_package(package: String, payload: Variant) -> void:
	match package:
		Protocol.ROOM_INFO:
			read_room_info(payload)
		Protocol.ROOM_UPDATE_EXITS:
			update_exits(payload)
		Protocol.MMAPPER_ROOM_DOOR:
			read_doors(payload)

## MUME is not connected: what was known of every room is dropped.
func on_session_state(payload: Dictionary) -> void:
	if payload.is_empty():
		return # the link relays a payload that is no dictionary as an empty one
	if SessionState.of(payload).upstream != "connected":
		forget()
		forget_printed()

## MMapper.Room.Door {room, doors: [{dir, name, state, since}]}: what MUME printed of the doors of one room, whole.
## The room is the one the payload names (`room`, MUME's id, which MMapper leaves out where MUME gave none), else
## the body's: the package may come before the Map.Position of its room, and before this has read its Room.Info.
## `dir` is one letter and is left out where no line gave the side; `name` is left out unless MUME showed it. What
## the last package said of the room is replaced: a door, or a name of MUME's, that it no longer has is gone.
func read_doors(payload: Variant) -> void:
	if not payload is Dictionary:
		return
	var fields: Dictionary = payload
	var where: String = room
	var raw: Variant = fields.get("room")
	if raw is float or raw is int:
		where = str(int(raw))
	elif raw is String and not (raw as String).is_empty():
		where = raw
	if where.is_empty():
		return
	drop_names(where, "mume")
	var doors: Dictionary = {}
	var loose: Array[Dictionary] = []
	for one: Variant in fields.get("doors", []):
		if not one is Dictionary:
			continue
		var door: Dictionary = one
		var direction: String = direction_of(str(door.get("dir", "")))
		var state: String = str(door.get("state", "unknown")).to_lower()
		var printed: String = str(door.get("name", "")).strip_edges().to_lower()
		var entry: Dictionary = {"state": state if state in STATES else "unknown", "since": door.get("since"),
			"by": str(door.get("by", ""))}
		if direction.is_empty():
			entry["name"] = printed if printed != ANY_DOOR else ""
			loose.append(entry)
			continue
		doors[direction] = entry
		if not printed.is_empty() and printed != ANY_DOOR:
			learn_name(where, direction, printed, "mume")
	var before: Dictionary = said.get(where, {})
	said[where] = doors
	sideless[where] = loose
	if where == room:
		for direction: String in doors:
			var printed: Variant = printed_open(str((doors[direction] as Dictionary)["state"]))
			if printed is bool:
				listed[direction] = true
				want(direction, printed)
		update_openings()
	changed.emit()
	# Somebody beyond a door of the body's room moved it: said once per change (its `since`), not on a restatement.
	if where != room:
		return
	for direction: String in doors:
		var entry: Dictionary = doors[direction]
		if turned_lock(TypedRead.text(TypedRead.dict(before, direction), "state"), TypedRead.text(entry, "state"), TypedRead.text(entry, "by")):
			lock_turned.emit(direction)
		if str(entry["by"]) != FAR_SIDE:
			continue
		var was: Dictionary = before.get(direction, {})
		if was.get("since") == entry.get("since") and str(was.get("by", "")) == FAR_SIDE:
			continue
		far_side.emit(direction, str((names.get(where, {}) as Dictionary).get(direction, "")), str(entry["state"]))

## The names of one source learnt for a room are dropped (MUME's own, with each package and on leaving the room).
func drop_names(where: String, source: String) -> void:
	var sources: Dictionary = name_sources.get(where, {}) as Dictionary
	for direction: Variant in sources.keys():
		if str(sources[direction]) == source:
			sources.erase(direction)
			(names[where] as Dictionary).erase(direction)

## What the packages said of every room is dropped: MUME has gone.
func forget_printed() -> void:
	for where: Variant in said.keys():
		drop_names(str(where), "mume")
	said.clear()
	sideless.clear()

## The state the package gave a door it gave no side: the one of that name, or with one door in the room and one
## sideless entry, that one; "" for none.
func sideless_state(door: String, only: bool) -> String:
	var loose: Array = sideless.get(room, []) as Array
	for one: Dictionary in loose:
		if not door.is_empty() and str(one.get("name", "")) == door:
			return str(one["state"])
	return str((loose[0] as Dictionary)["state"]) if only and loose.size() == 1 else ""

## The state of the door this way out of the body's room: MUME's last word. Room.Info says open or shut; what
## MMapper.Room.Door printed says the rest (locked, iced, blocked, broken, molten), and stands while the door is
## not seen open. "unknown" where MUME has said nothing of that way.
static func printed_open(state: String) -> Variant:
	return true if state in PRINTED_OPEN else false if state in PRINTED_SHUT else null

static func turned_lock(was: String, now: String, by: String) -> bool:
	return (was in ["open", "closed"] and now == "locked" and not by.is_empty()) or (was == "locked" and now == "closed")

func state_of(direction: String) -> String:
	var printed: String = str(((said.get(room, {}) as Dictionary).get(direction, {}) as Dictionary).get("state", ""))
	if not room.is_empty() and open.has(direction):
		if open[direction]:
			return "broken" if printed == "broken" else "open"
		return printed if not printed.is_empty() and not printed in ["open", "unknown"] else "closed"
	return printed if not printed.is_empty() else "unknown"

## The name of the door this way out of the body's room as learnt this session, "" for none; and from whom.
func name_of(direction: String) -> String:
	return str((names.get(room, {}) as Dictionary).get(direction, ""))

func name_source(direction: String) -> String:
	return str((name_sources.get(room, {}) as Dictionary).get(direction, ""))

## The ways out of the body's room that have a door's name learnt this session.
func named_ways() -> PackedStringArray:
	return PackedStringArray((names.get(room, {}) as Dictionary).keys())

## The doors of the room MUME calls `server` that the client may name, for the door row (ActionFacts.doors): the
## ones the caller knows from the map (`known`: {dir, name, flags}, the hidden ones left out by the caller), and
## any way a name was learnt for this session, each {dir, name, named_by (map, mume, typed), state, flags}. While
## this speaks of another room, or of none, the map's doors alone, their state unknown.
func doors_for(known: Array, server: String) -> Array[Dictionary]:
	var ways: Dictionary = {}
	for one: Variant in known:
		if one is Dictionary:
			var way: Dictionary = (one as Dictionary).duplicate()
			way["named_by"] = "map"
			way["state"] = "unknown"
			ways[str(way.get("dir", ""))] = way
	if not room.is_empty() and room == server:
		for direction: String in named_ways():
			var way: Dictionary = ways.get(direction, {"dir": direction})
			way["name"] = name_of(direction)
			way["named_by"] = name_source(direction)
			ways[direction] = way
		for direction: Variant in ways:
			var way: Dictionary = ways[direction]
			way["state"] = state_of(str(direction))
			# A door the package gave no side: the door of that name, or the room's only door.
			var loose: String = sideless_state(str(way.get("name", "")), ways.size() == 1)
			if not loose.is_empty() and loose != "unknown" and str(way["state"]) in ["unknown", "closed"]:
				way["state"] = loose
	var found: Array[Dictionary] = []
	for direction: Variant in ways:
		found.append(ways[direction])
	return found

func learn_name(where: String, direction: String, door: String, source: String) -> void:
	if not names.has(where):
		names[where] = {}
		name_sources[where] = {}
	(names[where] as Dictionary)[direction] = door
	(name_sources[where] as Dictionary)[direction] = source

## A line the player typed himself: `open stonedoor d`, `pick oakdoor north`, `cast 'block door' hatch u`. The
## door's name and its way are kept for this room for the session. MUME's own word `exit` names nothing. True
## when a name was learnt.
func note_typed(text: String) -> bool:
	var line: String = text.strip_edges().to_lower()
	var words: PackedStringArray = line.split(" ", false)
	if words.size() < 3 or room.is_empty():
		return false
	var direction: String = direction_of(words[words.size() - 1])
	var door: String = words[words.size() - 2]
	var names_door: bool = words[0] in DOOR_VERBS and words.size() == 3
	if words[0] == "cast":
		for spell: String in DOOR_SPELLS:
			names_door = names_door or line.contains(spell + " " + door + " ")
	if direction.is_empty() or not names_door or door == ANY_DOOR or not door.is_valid_identifier():
		return false
	if name_of(direction) == door:
		return false
	learn_name(room, direction, door, "typed")
	changed.emit()
	return true

func watch(way: WayObject, keys: PackedStringArray) -> void:
	for key: String in keys:
		if not _ways.has(key):
			_ways[key] = {}
		(_ways[key] as Dictionary)[way.get_instance_id()] = way

func unwatch(way: WayObject, keys: PackedStringArray) -> void:
	for key: String in keys:
		var held: Dictionary = _ways.get(key, {})
		held.erase(way.get_instance_id())
		if held.is_empty():
			_ways.erase(key)

func refresh_ways(key: String) -> void:
	for way: Variant in (_ways.get(key, {}) as Dictionary).values():
		if is_instance_valid(way) and not (way as WayObject).is_queued_for_deletion():
			(way as WayObject).refresh()

func is_open(server_id: String, direction: String) -> bool:
	return not room.is_empty() and server_id == room and bool(open.get(direction, false))

func read_room_info(payload: Variant) -> void:
	var fields: Dictionary = payload if payload is Dictionary else {}
	var raw: Variant = fields.get("id")
	var said: String = str(int(raw)) if raw is float or raw is int else str(raw) if raw is String else ""
	var states: Dictionary[String, bool] = exit_states(fields.get("exits"))
	if said.is_empty():
		forget()
		return
	if said != room:
		var left: String = room
		var old_leaves: Array[Array] = []
		for direction: String in shown:
			old_leaves.append_array(leaves_of(direction))
		if not left.is_empty():
			drop_names(left, "mume")
			self.said.erase(left)
			sideless.erase(left)
		room = said
		open = states
		shown.clear()
		swung_at.clear()
		waiting.clear()
		_due.clear()
		listed.clear()
		var ahead: Dictionary = self.said.get(room, {})
		for direction: String in ahead:
			var printed: Variant = printed_open(str((ahead[direction] as Dictionary).get("state", "")))
			if printed is bool:
				open[direction] = printed
		var keep: Dictionary[String, bool] = {}
		for direction: String in open:
			listed[direction] = true
			shown[direction] = open[direction]
			if open[direction]:
				for pair: Array in leaves_of(direction):
					keep["%d:%s" % [(pair[0] as MapRoomView).get_instance_id(), str(pair[1])]] = true
		for pair: Array in old_leaves:
			var tag: String = "%d:%s" % [(pair[0] as MapRoomView).get_instance_id(), str(pair[1])]
			if not keep.has(tag):
				WayLid.set_door_open(pair[0] as MapRoomView, str(pair[1]), false, false, bool(pair[2]))
		for direction: String in open:
			if open[direction]:
				draw(direction, true, false)
		if not left.is_empty():
			refresh_ways(left)
		refresh_ways(room)
		if not left.is_empty():
			refresh_panel(left)
		refresh_panel()
		update_openings()
		changed.emit()
		return
	var directions: Dictionary[String, bool] = {}
	for direction: String in open:
		directions[direction] = true
	for direction: String in states:
		directions[direction] = true
	listed.clear()
	for direction: String in states:
		listed[direction] = true
	for direction: String in directions:
		want(direction, bool(states.get(direction, false)))
	update_openings()

## A Room.UpdateExits: the exits of the body's room that changed, each restated, or `false` where it
## has gone. It names no room; it is taken for the room of the last Room.Info.
func update_exits(payload: Variant) -> void:
	if room.is_empty() or not payload is Dictionary:
		return
	var fields: Dictionary = payload
	for key: Variant in fields:
		var direction: String = direction_of(str(key))
		if direction.is_empty():
			continue
		var exit: Variant = fields[key]
		if exit is Dictionary:
			listed[direction] = true
		else:
			listed.erase(direction)
		want(direction, exit is Dictionary and exit_open(exit))
	update_openings()

## Per exit of a Room.Info or Room.UpdateExits: open unless it carries "closed". MUME names a door's
## exit with the door's name, and an exit without a door is simply open.
static func exit_states(exits: Variant) -> Dictionary[String, bool]:
	var states: Dictionary[String, bool] = {}
	if not exits is Dictionary:
		return states
	for key: Variant in exits:
		var direction: String = direction_of(str(key))
		var exit: Variant = (exits as Dictionary)[key]
		if not direction.is_empty() and exit is Dictionary:
			states[direction] = exit_open(exit)
	return states

static func exit_open(exit: Dictionary) -> bool:
	var flags: Variant = exit.get("flags", [])
	return not (flags is Array and "closed" in (flags as Array))

## The map's name for a direction MUME gives as "n" or "north"; "" for anything else.
static func direction_of(key: String) -> String:
	var lower: String = key.to_lower()
	if DIRECTIONS.has(lower):
		return DIRECTIONS[lower]
	return lower if lower in DIRECTIONS.values() else ""

## MUME says a door is now open or shut. It swings now if its last swing began long enough ago,
## and otherwise once the gap has passed, to whatever MUME has said by then.
func want(direction: String, value: bool) -> void:
	if open.has(direction) and open[direction] == value:
		return
	open[direction] = value
	refresh_ways(room)
	refresh_panel()
	changed.emit()
	if waiting.has(direction):
		return
	var since: int = now_ms() - int(swung_at.get(direction, -SWING_GAP_MS))
	if since >= SWING_GAP_MS:
		swing(direction)
		return
	waiting[direction] = true
	_due[direction] = now_ms() + SWING_GAP_MS - since
	set_process(true)

## The time the gaps are counted in, in milliseconds: the engine's, or `clock`'s where a test set one.
func now_ms() -> int:
	return int(clock.call()) if clock.is_valid() else Time.get_ticks_msec()

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(_delta: float) -> void:
	FrameBudget.begin(&"doors")
	process_frame_work(_delta)
	FrameBudget.end()

func process_frame_work(_delta: float) -> void:
	advance()

## The swings whose gap has passed (by now_ms()) are drawn: each door swings if MUME has changed its mind
## since. Run every frame while a swing waits, and by a test after it moved its clock on. A room left
## (forget()) drops what was waiting, so a swing from a room left is not drawn in the next.
func advance() -> void:
	for direction: String in _due.keys():
		if now_ms() >= _due[direction]:
			_due.erase(direction)
			waiting.erase(direction)
			swing(direction)
	if _due.is_empty():
		set_process(false)

func swing(direction: String) -> void:
	var value: bool = bool(open.get(direction, false))
	if bool(shown.get(direction, false)) == value:
		return
	shown[direction] = value
	swung_at[direction] = now_ms()
	swings += 1
	draw(direction, value, true)
	swung.emit(direction, value)

## Draws the door this way out of the body's room open or shut: the room's own leaf, and the
## leaf of the same door as the room beyond it built it -- the neighbour on that side, which
## shares the wall, or for a hatch the room up or down the way leads to.
func draw(direction: String, value: bool, animate: bool) -> void:
	for pair: Array in leaves_of(direction):
		WayLid.set_door_open(pair[0] as MapRoomView, str(pair[1]), value, animate, bool(pair[2]))

## The key a room is known by here (`room`, is_open()): MUME's server id, else -- a room the map knows no MUME id for, which only
## the offline game (OfflineDoors) can stand in -- RoomKey.MAP_PREFIX and its map id. Without it such a room's doors were never
## spoken of, and `open` offline turned no leaf (FIX.392: 112237, of 2,600 rooms the map has no id for).
static func key_of(catalogue: MapCatalogue, id: String) -> String:
	if catalogue == null or not catalogue.rooms.has(id):
		return ""
	var server: String = str(catalogue.rooms[id].get("server_id", ""))
	return server if not server.is_empty() else RoomKey.MAP_PREFIX + id

## The map id of the room key_of() gave `key`, "" for none.
static func local_of(catalogue: MapCatalogue, key: String) -> String:
	if catalogue == null or key.is_empty():
		return ""
	if key.begins_with(RoomKey.MAP_PREFIX):
		return key.trim_prefix(RoomKey.MAP_PREFIX)
	return str(catalogue.server_ids.get(key, ""))

## The built rooms that hold the door this way out of the body's room, each with the direction the
## door is in from it and whether it is the body's room, whose copy swings away (MapRoomView.set_door_open()).
func leaves_of(direction: String) -> Array[Array]:
	var found: Array[Array] = []
	if ctx == null or ctx.map.catalogue() == null:
		return found
	var catalogue: MapCatalogue = ctx.map.catalogue()
	var local: String = local_of(catalogue, room)
	if local.is_empty() or not catalogue.rooms.has(local):
		return found
	if built(local) != null:
		found.append([built(local), direction, true])
	var side: int = Grid.SIDES.find(direction)
	if side >= 0:
		# The first built room in the cell beyond, as MapWindow.update_boundaries picks the room whose
		# copy of the wall competes with this one's to be shown.
		for candidate: String in catalogue.layout.beside(local, side):
			if built(candidate) != null:
				found.append([built(candidate), OPPOSITE[direction], false])
				break
	elif OPPOSITE.has(direction):
		for target: String in ExitRule.of_room(catalogue.rooms, local, direction):
			if built(target) != null and target != local:
				found.append([built(target), OPPOSITE[direction], false])
	return found

## A room's built view: in the frame the window draws, or one it keeps built and hidden -- in a frame put away, shown
## again as it was left without being built again, or at rest beside the frame drawn (RestingPool.kept_view()) -- so
## its doors are drawn and shut with the rest, and none stays open from a stay before. Null where it is not built.
func built(id: String) -> MapRoomView:
	var window: MapWindow = ctx.map.window()
	if window.views.has(id):
		return window.views[id]
	return window.hidden_view(id)

## A room has just been built: any door of the body's room it holds is drawn as it stands, at once.
func dress_view(view: MapRoomView) -> void:
	if not is_instance_valid(view) or room.is_empty():
		return
	FrameBudget.begin(&"world.door_dress")
	for direction: String in shown:
		if not shown[direction]:
			continue
		for pair: Array in leaves_of(direction):
			if pair[0] == view:
				WayLid.set_door_open(view, str(pair[1]), true, false, bool(pair[2]))
	FrameBudget.end(&"world.door_dress")

## The body has left the room, or the link has gone: its doors settle shut where they stand, with
## no swing, and nothing known of them is kept.
func forget() -> void:
	var left: String = room
	# Every door spoken of, not only those drawn open: one may be half way through swinging shut.
	for direction: String in shown:
		draw(direction, false, false)
	# What MMapper.Room.Door said of the room left goes with it, MUME's names too: MMapper begins a room afresh, and
	# a door locked an hour ago is not known to be locked now. The room entered keeps what came ahead of its Room.Info.
	if not left.is_empty():
		drop_names(left, "mume")
		said.erase(left)
		sideless.erase(left)
	room = ""
	open.clear()
	shown.clear()
	swung_at.clear()
	waiting.clear()
	_due.clear()
	listed.clear()
	update_openings()
	if not left.is_empty():
		refresh_ways(left)
		refresh_panel(left)
		changed.emit()

## The sides of the body's room MUME lists a way out by where the map has none and draws the side shut: each is
## an open doorway in the wall as it stands, with no leaf, in the body's room and in the room across, which are
## built again when that changes (MapRoomView.listed_openings, build_map_room()). A way the map has, a secret not
## found included, is left as the map draws it. Only the sides of a room of one cell are opened so: a long side
## is built by pieces that do not read it.
func update_openings() -> void:
	var wanted: Dictionary[String, bool] = {}
	var local: String = ""
	var catalogue: MapCatalogue = ctx.map.catalogue() if ctx != null else null
	if catalogue != null and not room.is_empty():
		local = local_of(catalogue, room)
	if not local.is_empty() and catalogue.rooms.has(local):
		for direction: String in listed:
			var side: int = Grid.SIDES.find(direction)
			if side < 0 or BakedRooms.visible(catalogue, local, direction):
				continue
			if bool(KnownExits.closure_on(catalogue, local, side)["opening"]):
				continue
			wanted[local + ":" + str(side)] = true
			for other: String in catalogue.layout.beside(local, side):
				wanted[other + ":" + str((side + 2) % 4)] = true
	if wanted == openings:
		return
	var rooms: Array[String] = []
	for key: String in openings.keys() + wanted.keys():
		var owner: String = key.get_slice(":", 0)
		if not owner in rooms:
			rooms.append(owner)
	RoomFill.halt_on(catalogue)
	for key: String in openings:
		MapRoomView.listed_openings.erase(key)
	for key: String in wanted:
		MapRoomView.listed_openings[key] = true
	openings = wanted
	var window: MapWindow = ctx.map.window() if ctx != null else null
	if window != null and not rooms.is_empty():
		window.rebuild_rooms(rooms)

## The room panel's exits follow the doors while it shows the room they are in: by default the
## body's, or the one just left.
func refresh_panel(server_id: String = "") -> void:
	var catalogue: MapCatalogue = ctx.map.catalogue() if ctx != null else null
	var current: String = ctx.map.current() if ctx != null else ""
	if catalogue == null or not catalogue.rooms.has(current):
		return
	var shown_server: String = key_of(catalogue, current)
	if not shown_server.is_empty() and shown_server == (room if server_id.is_empty() else server_id):
		ctx.ui.update_room_details()
