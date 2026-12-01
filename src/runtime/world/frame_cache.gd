class_name FrameCache
extends RefCounted

# The frames the window has put away, kept built and hidden as level 0 is kept (docs/current/world-streaming.md, "The frame cache"): "If
# you were in them, they are cached. Sometimes you flee in/out/in/out. This must NOT take ages." (the user).
#
# An entry is what MapWindow.hide_frame() hands back -- a FrameState, whose dictionaries of nodes stay children of the
# window, hidden -- keyed by the frame and the storey, with what the window needs to take it up again: its stamp, the
# rooms a change named while it was hidden (`dirty`), and whether Discovery, or anything else it must look at again,
# changed meanwhile (`stale`).
#
# The cache owns the nodes of the entries it holds, and of nothing else:
#   - put() takes a frame over; take() hands it back, and it is the window's again (to show, or to discard());
#   - what the budget evicts, what drop() and drop_all() invalidate and what discard() is given goes to one list
#     (`evicting`), hidden and renamed, and is freed by step(), a few nodes a call: the window calls it once a frame,
#     after its rooms. Freeing a window of 286 rooms in the frame that evicted it was the cost the window's own
#     `retiring` list was made for.
#
# The budget is in entries and in rooms, least recently put away first, with a low mark under it (LOW_SHARE): nothing
# goes while the rooms are within the budget, and once they are over it the cache evicts down to the low mark, not
# back to the budget's edge, so that a window sliding a room at a time along the edge does not evict a frame at every
# step (the user's long frames of 2026-10-01, archive: tasks/igpu-rerun/TASK.md (git tag docs-archive-2026-10-21): "evict down to a low mark only when
# above a high mark"). What is evicted is only let go of: its nodes are freed by step(), a few a frame, and a frame
# evicted and wanted again is built again by the window's fill, a room at a time, never at once. The rooms held elsewhere against the same
# budget (the frame drawn and the rooms at rest beside it, the reach preload's among them: reserve()) are counted in,
# and so are the rooms built ahead into frames not drawn (add_room()): the budget is one total (MemoryBudget). The
# pinned are never evicted: the frames on the way out of the frame drawn and of the frame the body is in (pin()). They
# count, so the pinned alone may hold the cache over its budget; nothing else is kept then. drop() and drop_all() are
# invalidation, not eviction: they take the pinned too.
#
# Main thread only: node references. No static state. The nodes are those of the entry's FrameState: its `views` and
# `resting` are the entry's rooms, whose keys are room ids (view_of(), mark_rooms()): the rooms the frame drew when it
# was put away, and the rooms kept built beside them and never drawn there -- at rest when it was put away, or built
# ahead of the body into a frame it has not entered (the reach preload, add_room()).

## How many nodes step() frees unless told otherwise: MapWindow.RETIRE_PER_FRAME.
const PER_STEP: int = 3
## The budget until set_budget() says otherwise: the design's, before the machine is asked (MemoryBudget).
const ENTRIES_MOST: int = 12
const ROOMS_MOST: int = 700
## Where an eviction stops, as a share of the room budget: it starts above the budget and goes on down to this.
const LOW_SHARE: float = 0.85
## What an evicted node's name begins with, so that a room built again in its place has its own (MapWindow.retire()).
const EVICTED_PREFIX: String = "Evicted_"

## A frame put away.
class Entry extends RefCounted:
	var frame: StringName
	var storey: int = 0
	## What MapWindow.hide_frame() returned, as it was given; empty once the entry's nodes were let go of.
	var state := FrameState.new()
	## What it was built for (the catalogue, the layout's version, the origin, the Discovery policy's revision, the
	## grid ...): the window's to write and to compare when it takes the entry.
	var stamp: Dictionary = {}
	## The rooms a change named while it was hidden (mark_rooms()): built again when it is shown.
	var dirty: Dictionary[String, bool] = {}
	## Whether something it shows may have changed since it was hidden (mark_stale()): the window then pulls
	## Discovery's changes since the stamp's revision, when it shows it.
	var stale: bool = false
	## The rooms it holds: what it counts against the budget.
	var rooms: int = 0
	## The cache's clock when it was put away: the least is the first evicted.
	var used: int = 0
	## A frame the window has not drawn, made for rooms built ahead of the body (the reach preload): the first to go
	## when the budget evicts, before any frame the body has been in.
	var speculative: bool = false

## An entry left the cache without being taken: evicted, dropped or replaced. For what keeps things by frame beside
## the cache (InstanceSurround.forget()).
signal released(frame: StringName, storey: int)

var entries: Dictionary[String, Entry] = {}
var entries_most: int = ENTRIES_MOST
var rooms_most: int = ROOMS_MOST
## The low mark's share of the room budget (LOW_SHARE); 1.0 evicts down to the budget's edge and no further.
var low_share: float = LOW_SHARE
## The rooms held outside the cache against the same budget (reserve()).
var reserved_rooms: int = 0
## The frames never evicted (pin()); a frame in `pinned_storeys` only at that storey, any other at every storey.
var pinned: Dictionary[StringName, bool] = {}
var pinned_storeys: Dictionary[StringName, int] = {}
## The nodes waiting to be freed, oldest first from `_evict_head` on. Untyped: one may have been freed with its
## parent meanwhile, and a freed object cannot be read into a typed variable.
var evicting: Array = []
var _evict_head: int = 0
## The entry that holds a room, by room id.
var _room_entry: Dictionary[String, String] = {}
var _clock: int = 0

# --- The counters, for the tests and the probes (counters()).
## Entries put away since the start.
var kept: int = 0
## Entries the budget evicted.
var evicted: int = 0
## Entries invalidation took (drop(), drop_all(), discard(), a put() over a held key).
var dropped: int = 0
## take() that found its entry, and that did not.
var hits: int = 0
var misses: int = 0
## The rooms in the entries held now.
var rooms_held: int = 0
## Nodes step() has freed.
var freed: int = 0
## Evictions by the budget that let go of at least one entry, and the most rooms one of them let go of.
var waves: int = 0
var wave_rooms_most: int = 0

static func key(frame: StringName, storey: int) -> String:
	return "%s@%d" % [frame, storey]

## The budget: at most `most_entries` entries and `most_rooms` rooms, the reserved counted in. Evicts down to it.
func set_budget(most_entries: int, most_rooms: int) -> void:
	entries_most = maxi(most_entries, 0)
	rooms_most = maxi(most_rooms, 0)
	trim()

## The rooms held elsewhere against the room budget: the frame the window draws, and what the reach preload keeps
## built. Evicts down to what is left.
func reserve(rooms: int) -> void:
	reserved_rooms = maxi(rooms, 0)
	trim()

## The frames never evicted from now on, in place of those pinned before: the chain of frames on the way out of the
## frame drawn, and of the frame the body is in. `storeys` names the one storey of a frame that is pinned (the one
## the way out comes to); a frame not in it is pinned at every storey. What is no longer pinned may go at once.
func pin(frames: Array[StringName], storeys: Dictionary[StringName, int] = {}) -> void:
	pinned.clear()
	for frame: StringName in frames:
		pinned[frame] = true
	pinned_storeys = storeys.duplicate()
	trim()

## Holds one more frame and storey against eviction until the pins are next set (pin()): the frame the window is
## about to take up, while what it leaves is put away (MapWindow.switch_frame()) -- put away first, the frame left
## could push the very frame wanted out of the budget.
func hold(frame: StringName, storey: int) -> void:
	if pinned.has(frame) and pinned_storeys.get(frame, storey) != storey:
		pinned_storeys.erase(frame)
	elif not pinned.has(frame):
		pinned[frame] = true
		pinned_storeys[frame] = storey

func is_pinned(entry: Entry) -> bool:
	if not pinned.has(entry.frame):
		return false
	return not pinned_storeys.has(entry.frame) or pinned_storeys[entry.frame] == entry.storey

## Puts a frame away: `put_away` is what MapWindow.hide_frame() returned, its nodes hidden and in the tree; `stamp`
## what it was built for. An entry already held under the key is dropped. Then the budget is applied, and where the
## pinned and the reserved leave no room for it, this entry is itself evicted: has() tells.
func put(frame: StringName, storey: int, put_away: FrameState, stamp: Dictionary = {}) -> Entry:
	var id: String = key(frame, storey)
	if entries.has(id):
		_release(entries[id])
		dropped += 1
	var entry := Entry.new()
	entry.frame = frame
	entry.storey = storey
	entry.state = put_away
	entry.stamp = stamp
	_clock += 1
	entry.used = _clock
	entries[id] = entry
	entry.rooms = put_away.room_count()
	for room: String in put_away.views:
		_room_entry[room] = id
	for room: String in put_away.resting:
		_room_entry[room] = id
	rooms_held += entry.rooms
	kept += 1
	trim()
	return entry

func has(frame: StringName, storey: int) -> bool:
	return entries.has(key(frame, storey))

## The entry held for a frame and storey without taking it, or null. Not a use: its place in the order stays.
func peek(frame: StringName, storey: int) -> Entry:
	return entries.get(key(frame, storey))

## Hands a frame back, or null where it is not held (a miss): the entry leaves the cache and its nodes are the
## caller's again, to show (MapWindow.show_frame(entry)) or, where it will not show them, to discard().
func take(frame: StringName, storey: int) -> Entry:
	var entry: Entry = entries.get(key(frame, storey))
	if entry == null:
		misses += 1
		return null
	hits += 1
	_remove(entry)
	return entry

## Adds a room built out of sight to an entry held, among its rooms at rest: a room within the body's reach in a frame
## or storey the window does not draw, built ahead (ReachPreload.build_ahead()). It counts against the budget as any
## room held; the budget is applied by the caller's next reserve() or pin(), not here, so that the frame being filled
## is not evicted room by room. False where the entry is not held or holds the room already.
func add_room(entry: Entry, room: String, node: MapRoomView) -> bool:
	var id: String = key(entry.frame, entry.storey)
	if entries.get(id) != entry or holds(entry, room):
		return false
	entry.state.resting[room] = node
	entry.rooms += 1
	rooms_held += 1
	_room_entry[room] = id
	return true

## Whether an entry holds a room, drawn when it was put away or at rest.
static func holds(entry: Entry, room: String) -> bool:
	return entry.state.has_room(room)

## Gives the nodes of an entry taken, and not shown, to the list step() frees: a kept window that shares no room
## with the rooms wanted (the design's "no overlap, no show").
func discard(entry: Entry) -> void:
	if entry == null:
		return
	if entries.get(key(entry.frame, entry.storey)) == entry:
		_remove(entry)
	_retire(entry)
	dropped += 1

## Invalidation by frame: every storey held of each of `frames` goes, pinned or not (a relayout's changed frames).
## Returns how many entries went.
func drop(frames: Array[StringName]) -> int:
	var count: int = 0
	for entry: Entry in entries.values():
		if entry.frame in frames:
			_release(entry)
			count += 1
	dropped += count
	return count

## Invalidation of everything held (SPACES, WHOLE, no diff at hand, another catalogue or origin).
func drop_all() -> int:
	var count: int = entries.size()
	for entry: Entry in entries.values():
		_release(entry)
	dropped += count
	return count

## Marks the entries of `frames`, or every entry where none is given, as to be looked at again when shown.
func mark_stale(frames: Array[StringName] = []) -> int:
	var count: int = 0
	for entry: Entry in entries.values():
		if frames.is_empty() or entry.frame in frames:
			entry.stale = true
			count += 1
	return count

## Marks these rooms dirty in the entries that hold them (MapWindow.rebuild_rooms() for a room it does not draw).
## Returns how many are held.
func mark_rooms(ids: Array[String]) -> int:
	var count: int = 0
	for id: String in ids:
		if _room_entry.has(id):
			entries[_room_entry[id]].dirty[id] = true
			count += 1
	return count

## The hidden view of a room held, or null (RestingPool.kept_view(): DoorState, the storey beyond a way up or down).
func view_of(room: String) -> MapRoomView:
	var entry: Entry = entry_of(room)
	if entry == null:
		return null
	var node: Variant = entry.state.views.get(room)
	if node == null:
		node = entry.state.resting.get(room)
	return node as MapRoomView if is_instance_valid(node) else null

## The entry holding a room, or null.
func entry_of(room: String) -> Entry:
	return entries.get(_room_entry[room]) if _room_entry.has(room) else null

## Evicts where the cache is over its budget, least recently put away first and never a pinned one: until the
## entries are within theirs and the rooms (the reserved counted in) are down to the low mark (low_rooms()), or only
## pinned ones are left. Within the budget nothing goes, whatever stands between the low mark and the budget.
func trim() -> void:
	if not over_budget():
		return
	# Where the rooms reserved and pinned leave no room under the low mark for even the frame put away last, the
	# low mark would take everything not pinned at every eviction (a small budget: the window's 289 rooms and the
	# world pinned are most of 450). Then it stops at the budget itself, as long as that frame fits under it.
	var held_fast: int = reserved_rooms
	var newest: Entry = null
	for entry: Entry in entries.values():
		if is_pinned(entry):
			held_fast += entry.rooms
		elif newest == null or entry.used > newest.used:
			newest = entry
	var low: int = low_rooms()
	if newest != null and held_fast + newest.rooms > low:
		low = mini(rooms_most, held_fast + newest.rooms)
	var wave: int = 0
	while entries.size() > entries_most or (rooms_held + reserved_rooms > low and not entries.is_empty()):
		var victim: Entry = null
		for entry: Entry in entries.values():
			if is_pinned(entry):
				continue
			# A frame built ahead and never entered goes before any frame the body has been in.
			if victim == null or (entry.speculative and not victim.speculative) \
					or (entry.speculative == victim.speculative and entry.used < victim.used):
				victim = entry
		if victim == null:
			break
		wave += victim.rooms
		_release(victim)
		evicted += 1
	if wave > 0:
		waves += 1
		wave_rooms_most = maxi(wave_rooms_most, wave)

## The rooms an eviction goes down to: the budget's low mark.
func low_rooms() -> int:
	return int(rooms_most * clampf(low_share, 0.0, 1.0))

## Evicts one entry held, whatever the budget: a frame built ahead and never entered that the body can no longer
## reach, giving its place to one it can (ReachPreload.build_ahead()). Not a pinned one. Whether it went.
func evict(entry: Entry) -> bool:
	if entry == null or entries.get(key(entry.frame, entry.storey)) != entry or is_pinned(entry):
		return false
	_release(entry)
	evicted += 1
	return true

## Evicts every entry that is not pinned, whatever the budget: the machine is short of memory (MemoryBudget.apply()).
## Returns how many went.
func evict_unpinned() -> int:
	var count: int = 0
	for entry: Entry in entries.values():
		if not is_pinned(entry):
			_release(entry)
			count += 1
	evicted += count
	return count

func over_budget() -> bool:
	return entries.size() > entries_most or (rooms_held + reserved_rooms > rooms_most and not entries.is_empty())

## Frees up to `budget` of the nodes evicted, oldest first; all of them where it is negative (the tests, and a
## window leaving the tree). Returns how many it freed. The window drives it once a frame. With `until_usec`
## (Time.get_ticks_usec()) it also stops once that time has come, after one node at least: for a frame that may free
## more than the usual few while it has the time (the machine short of memory, MapWindow.stream()).
func step(budget: int = PER_STEP, until_usec: int = -1) -> int:
	var done: int = 0
	while _evict_head < evicting.size() and (budget < 0 or done < budget):
		if until_usec >= 0 and done > 0 and Time.get_ticks_usec() >= until_usec:
			break
		var item: Variant = evicting[_evict_head]
		_evict_head += 1
		# One freed with its parent meanwhile (the window gone) is nothing to do, and costs nothing.
		if not is_instance_valid(item):
			continue
		var node: Node = item
		if node.get_parent() != null:
			node.get_parent().remove_child(node)
		# At once, not queued: what freeing it costs is then paid here, where the caller counts it and bounds it by
		# the clock, and not in the frame's delete queue behind every owner's back.
		node.free()
		done += 1
	if _evict_head >= evicting.size():
		evicting.clear()
		_evict_head = 0
	freed += done
	return done

## How many nodes wait for step(). Not part of the window's settled(): eviction goes on behind it.
func evicting_count() -> int:
	return evicting.size() - _evict_head

## The frames held, least recently put away first: for the probes and the tests.
func order() -> Array[String]:
	var held: Array[Entry] = []
	held.assign(entries.values())
	held.sort_custom(func(a: Entry, b: Entry) -> bool: return a.used < b.used)
	var keys: Array[String] = []
	for entry: Entry in held:
		keys.append(key(entry.frame, entry.storey))
	return keys

func counters() -> Dictionary:
	return {"entries": entries.size(), "rooms_held": rooms_held, "reserved": reserved_rooms, "kept": kept,
		"evicted": evicted, "dropped": dropped, "hits": hits, "misses": misses, "freed": freed,
		"evicting": evicting_count(), "entries_most": entries_most, "rooms_most": rooms_most, "waves": waves,
		"wave_rooms_most": wave_rooms_most, "low_rooms": low_rooms()}

## Takes an entry out of the cache and gives its nodes to the list step() frees.
func _release(entry: Entry) -> void:
	_remove(entry)
	_retire(entry)
	released.emit(entry.frame, entry.storey)

func _remove(entry: Entry) -> void:
	var id: String = key(entry.frame, entry.storey)
	entries.erase(id)
	for room: String in entry.state.views:
		if _room_entry.get(room, "") == id:
			_room_entry.erase(room)
	for room: String in entry.state.resting:
		if _room_entry.get(room, "") == id:
			_room_entry.erase(room)
	rooms_held -= entry.rooms

## The nodes of an entry out of sight, renamed, onto the list; the entry keeps none of them.
func _retire(entry: Entry) -> void:
	for node: Node in entry.state.nodes():
		if node is Node3D:
			(node as Node3D).visible = false
		node.name = EVICTED_PREFIX + node.name
		evicting.append(node)
	entry.state = FrameState.new(entry.frame)
	entry.dirty.clear()
