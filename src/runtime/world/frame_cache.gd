class_name FrameCache
extends RefCounted

const PER_STEP: int = 3
const ENTRIES_MOST: int = 12
const ROOMS_MOST: int = 700
const LOW_SHARE: float = 0.85
const EVICTED_PREFIX: String = "Evicted_"

class Entry extends RefCounted:
	var frame: StringName
	var storey: int = 0
	var state := FrameState.new()
	var stamp: Dictionary = {}
	var dirty: Dictionary[String, bool] = {}
	var stale: bool = false
	var rooms: int = 0
	var used: int = 0
	var speculative: bool = false

signal released(frame: StringName, storey: int)

var entries: Dictionary[String, Entry] = {}
var entries_most: int = ENTRIES_MOST
var rooms_most: int = ROOMS_MOST
var low_share: float = LOW_SHARE
var reserved_rooms: int = 0
var pinned: Dictionary[StringName, bool] = {}
var pinned_storeys: Dictionary[StringName, int] = {}
var evicting: Array = []
var _evict_head: int = 0
var _room_entry: Dictionary[String, String] = {}
var _clock: int = 0

var kept: int = 0
var evicted: int = 0
var dropped: int = 0
var hits: int = 0
var misses: int = 0
var rooms_held: int = 0
var freed: int = 0
var waves: int = 0
var wave_rooms_most: int = 0

static func key(frame: StringName, storey: int) -> String:
	return "%s@%d" % [frame, storey]

func set_budget(most_entries: int, most_rooms: int) -> void:
	entries_most = maxi(most_entries, 0)
	rooms_most = maxi(most_rooms, 0)
	trim()

func reserve(rooms: int) -> void:
	reserved_rooms = maxi(rooms, 0)
	trim()

func pin(frames: Array[StringName], storeys: Dictionary[StringName, int] = {}) -> void:
	pinned.clear()
	for frame: StringName in frames:
		pinned[frame] = true
	pinned_storeys = storeys.duplicate()
	trim()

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

func keeps_visited(frame: StringName) -> bool:
	for entry: Entry in entries.values():
		if entry.frame == frame and not entry.speculative:
			return true
	return false

func peek(frame: StringName, storey: int) -> Entry:
	return entries.get(key(frame, storey))

func take(frame: StringName, storey: int) -> Entry:
	var entry: Entry = entries.get(key(frame, storey))
	if entry == null:
		misses += 1
		return null
	hits += 1
	_remove(entry)
	return entry

func add_room(entry: Entry, room: String, node: MapRoomView) -> bool:
	var id: String = key(entry.frame, entry.storey)
	if entries.get(id) != entry or holds(entry, room):
		return false
	entry.state.resting[room] = node
	entry.rooms += 1
	rooms_held += 1
	_room_entry[room] = id
	return true

static func holds(entry: Entry, room: String) -> bool:
	return entry.state.has_room(room)

func discard(entry: Entry) -> void:
	if entry == null:
		return
	if entries.get(key(entry.frame, entry.storey)) == entry:
		_remove(entry)
	_retire(entry)
	dropped += 1

func drop(frames: Array[StringName]) -> int:
	var count: int = 0
	for entry: Entry in entries.values():
		if entry.frame in frames:
			_release(entry)
			count += 1
	dropped += count
	return count

func drop_all() -> int:
	var count: int = entries.size()
	for entry: Entry in entries.values():
		_release(entry)
	dropped += count
	return count

func mark_stale(frames: Array[StringName] = []) -> int:
	var count: int = 0
	for entry: Entry in entries.values():
		if frames.is_empty() or entry.frame in frames:
			entry.stale = true
			count += 1
	return count

func mark_rooms(ids: Array[String]) -> int:
	var count: int = 0
	for id: String in ids:
		if _room_entry.has(id):
			entries[_room_entry[id]].dirty[id] = true
			count += 1
	return count

func view_of(room: String) -> MapRoomView:
	var entry: Entry = entry_of(room)
	if entry == null:
		return null
	var node: Variant = entry.state.views.get(room)
	if node == null:
		node = entry.state.resting.get(room)
	return node as MapRoomView if is_instance_valid(node) else null

func entry_of(room: String) -> Entry:
	return entries.get(_room_entry[room]) if _room_entry.has(room) else null

func trim() -> void:
	if not over_budget():
		return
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

func low_rooms() -> int:
	return int(rooms_most * clampf(low_share, 0.0, 1.0))

func evict(entry: Entry) -> bool:
	if entry == null or entries.get(key(entry.frame, entry.storey)) != entry or is_pinned(entry):
		return false
	_release(entry)
	evicted += 1
	return true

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

func step(budget: int = PER_STEP, until_usec: int = -1) -> int:
	var done: int = 0
	while _evict_head < evicting.size() and (budget < 0 or done < budget):
		if until_usec >= 0 and done > 0 and Time.get_ticks_usec() >= until_usec:
			break
		var item: Variant = evicting[_evict_head]
		_evict_head += 1
		if not is_instance_valid(item):
			continue
		var node: Node = item
		if node.get_parent() != null:
			node.get_parent().remove_child(node)
		node.free()
		done += 1
	if _evict_head >= evicting.size():
		evicting.clear()
		_evict_head = 0
	freed += done
	return done

func evicting_count() -> int:
	return evicting.size() - _evict_head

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

func _retire(entry: Entry) -> void:
	for node: Node in entry.state.nodes():
		if node is Node3D:
			(node as Node3D).visible = false
		var place := node as LocalSpaceRoot
		if place != null and place.icon != null and place.icon.is_in_group(CaveMouth.KNOB_MOUTHS):
			place.icon.remove_from_group(CaveMouth.KNOB_MOUTHS)
		node.name = EVICTED_PREFIX + node.name
		evicting.append(node)
	entry.state = FrameState.new(entry.frame)
	entry.dirty.clear()
