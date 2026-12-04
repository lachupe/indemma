# tier: fast
extends "res://tests/test_support.gd"

# FrameCache (src/runtime/world/frame_cache.gd) and MemoryBudget (src/runtime/world/memory_budget.gd) without a map
# (docs/current/world-streaming.md, "The frame cache"): made-up frames of plain Node3Ds under one parent, shaped as
# MapWindow.hide_frame() hands a frame back.
#
#   - a frame put away is handed back the same (the same dictionaries, the same nodes, nothing freed), a second
#     take is a miss, and the counters say so;
#   - the budget in entries and in rooms evicts the least recently put away first, the rooms reserved outside the
#     cache counted in; an entry no budget has room for is itself evicted;
#   - the low mark: within the budget nothing goes; over it the cache evicts down to 85 % of it, so that a window
#     sliding along the edge does not evict at every step; a small budget mostly reserved and pinned keeps the frame
#     last left; a frame held (the one about to be shown) is not evicted by the frame put away after it;
#   - a pinned frame is never evicted, at every storey or at the one named, and goes once unpinned; the pinned
#     alone may hold the cache over its budget;
#   - drop(frames) takes every storey of those frames, pinned too, and no other; drop_all() everything;
#   - the stale mark and the dirty rooms travel with the entry; view_of() finds a hidden room's view;
#   - the rooms at rest beside a frame's own (the reach preload, TODO P.13) are its rooms too: counted, found by
#     view_of(), freed with it; a room built ahead is added to an entry held (add_room()); an entry made for rooms
#     built ahead and never entered (speculative) is the first evicted, and gives way by hand (evict());
#   - eviction is spread: step(n) frees at most n nodes, oldest first, at once (not queued) and no more once its
#     time has come, nothing is freed before it, and a node freed behind the cache's back costs nothing;
#   - no node leaks: after everything is dropped and stepped, the node count is what it was and no orphan is left;
#   - the budget by machine: the least of the ceiling (8 GB, INDEMMA_ROOM_BUDGET_GB, which the setting can only
#     lower), the share set (half the RAM by default; megabytes or a share) and half of what is available with what
#     is held; never over the ceiling whatever the RAM; unknown hardware cautious; /proc/meminfo's MemAvailable is
#     read; the line names the limit that applied; this machine's line is printed; the share covers the whole game
#     (ADR 0244): what the game holds beside its rooms comes off it, down to a floor, and its own swap is low water;
#   - the budget followed, with faked memory: it shrinks and evicts, spread; under the low-water mark everything not
#     pinned is dropped at once; it grows again.
#
#   ./run.sh --headless --script tests/frame_cache_smoke.gd

var failed: bool = false
var parent: Node3D
var released: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	await process_frame
	var nodes_before: int = node_count()
	var orphans_before: int = orphan_count()
	parent = Node3D.new()
	parent.name = "Window"
	root.add_child(parent)
	check_round_trip()
	check_entry_budget()
	check_room_budget()
	check_pins()
	check_hysteresis()
	check_drop()
	check_marks()
	check_rooms_at_rest()
	await check_spread()
	await check_freed_behind()
	await check_budget_by_machine()
	root.remove_child(parent)
	parent.queue_free()
	await process_frame
	await process_frame
	check(node_count() == nodes_before, "no node is left behind: %d nodes as before (%d)" % [node_count(), nodes_before])
	check(orphan_count() == orphans_before, "no orphan is left behind (%d, %d before)" % [orphan_count(), orphans_before])
	print("frame_cache_smoke: ", "FAILED" if failed else "passed")
	end_test(1 if failed else 0)

func node_count() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))

func orphan_count() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

## A frame as MapWindow.hide_frame() hands it back: `rooms` views, a lid, a space root and a mass, hidden children of
## the parent. `rooms` + 3 nodes.
func frame(name: StringName, rooms: int, storey: int = 0) -> FrameState:
	var state := FrameState.new(name)
	for index: int in range(rooms):
		state.views["%s.%d.%d" % [name, storey, index]] = room("Room_%s_%d_%d" % [name, storey, index])
	state.roofs["lid"] = hidden(MapRoof.new(), "Roof_%s_%d" % [name, storey])
	state.space_roots[&"space"] = hidden(LocalSpaceRoot.new(), "Space_%s_%d" % [name, storey])
	state.masses[Vector3i(1, 2, 3)] = hidden(Node3D.new(), "Mass_%s_%d" % [name, storey])
	return state

func room(name: String) -> MapRoomView:
	return hidden(MapRoomView.new(), name)

func hidden(node: Node3D, name: String) -> Variant:
	node.name = name
	node.visible = false
	parent.add_child(node)
	return node

func fresh(entries: int, rooms: int) -> FrameCache:
	var cache := FrameCache.new()
	cache.set_budget(entries, rooms)
	return cache

## Everything a cache still holds or is freeing, freed now.
func finish(cache: FrameCache) -> void:
	cache.drop_all()
	cache.step(-1)

func check_round_trip() -> void:
	print("A frame put away and taken")
	var cache: FrameCache = fresh(4, 100)
	var put_away: FrameState = frame(&"bree", 5)
	var views: Dictionary = put_away.views
	var children: int = parent.get_child_count()
	var entry: FrameCache.Entry = cache.put(&"bree", 0, put_away, {"version": 7})
	check(cache.has(&"bree", 0) and not cache.has(&"bree", 1) and not cache.has(&"moria", 0), "held under its frame and storey only")
	check(entry.rooms == 5 and cache.rooms_held == 5 and cache.kept == 1, "5 rooms held, 1 kept")
	check(cache.peek(&"bree", 0) == entry and cache.hits == 0, "peek() finds it and is no hit")
	check(cache.view_of("bree.0.3") == views["bree.0.3"] and cache.view_of("nowhere") == null, "view_of() gives a hidden room's view")
	var taken: FrameCache.Entry = cache.take(&"bree", 0)
	check(taken == entry and is_same(taken.state, put_away) and is_same(taken.state.views, views),
		"take() hands back the same state, with the same dictionaries")
	check(int(taken.stamp["version"]) == 7, "with its stamp")
	check(parent.get_child_count() == children and cache.evicting_count() == 0, "nothing freed or queued by a put and a take")
	check(cache.take(&"bree", 0) == null and cache.hits == 1 and cache.misses == 1, "a second take is a miss: 1 hit, 1 miss")
	check(cache.rooms_held == 0 and cache.entries.is_empty() and cache.view_of("bree.0.3") == null, "the cache holds nothing of it")
	# What was taken and is not shown is given back to be freed.
	cache.discard(taken)
	check(cache.evicting_count() == 8 and cache.dropped == 1, "discard() queues its 8 nodes")
	check(str((views["bree.0.0"] as Node).name).begins_with(FrameCache.EVICTED_PREFIX), "renamed, as a retired room is")
	# A put over a key held drops the one held.
	var first: FrameState = frame(&"inn", 2)
	cache.put(&"inn", 0, first)
	cache.put(&"inn", 0, frame(&"inn", 3))
	check(cache.entries.size() == 1 and cache.rooms_held == 3 and cache.dropped == 2, "a put over a held key drops the older")
	finish(cache)

func check_entry_budget() -> void:
	print("The budget in entries")
	var cache: FrameCache = fresh(3, 1000)
	cache.released.connect(func(name: StringName, storey: int) -> void: released.append(FrameCache.key(name, storey)))
	released.clear()
	for name: StringName in [&"a", &"b", &"c"]:
		cache.put(name, 0, frame(name, 2))
	check(cache.order() == ["a@0", "b@0", "c@0"] and cache.evicted == 0, "three of three held, in the order put away")
	cache.put(&"d", 0, frame(&"d", 2))
	check(cache.order() == ["b@0", "c@0", "d@0"] and cache.evicted == 1, "a fourth evicts the least recently put away")
	check(released == ["a@0"], "and says which (released)")
	# b is taken and put away again: now the most recent.
	var b: FrameCache.Entry = cache.take(&"b", 0)
	cache.put(&"b", 0, b.state)
	cache.put(&"e", 0, frame(&"e", 2))
	check(cache.order() == ["d@0", "b@0", "e@0"], "one used again is the last to go: c went, not b")
	cache.set_budget(1, 1000)
	check(cache.order() == ["e@0"] and cache.evicted == 4, "a smaller budget evicts down to it")
	check(cache.rooms_held == 2 and cache.counters()["rooms_held"] == 2, "the rooms held follow")
	finish(cache)

func check_room_budget() -> void:
	print("The budget in rooms")
	var cache: FrameCache = fresh(10, 100)
	cache.put(&"world", 0, frame(&"world", 60))
	cache.put(&"town", 0, frame(&"town", 30))
	check(cache.rooms_held == 90 and cache.evicted == 0, "90 of 100 rooms held")
	cache.put(&"cave", 0, frame(&"cave", 20))
	check(cache.order() == ["town@0", "cave@0"] and cache.rooms_held == 50, "20 more evict the oldest, 60 rooms")
	# The rooms drawn, and those the reach preload holds, count against the same budget.
	cache.reserve(60)
	check(cache.order() == ["cave@0"] and cache.rooms_held == 20, "60 rooms reserved outside leave room for 40: the town goes")
	cache.reserve(0)
	cache.put(&"huge", 0, frame(&"huge", 150))
	check(cache.entries.is_empty() and not cache.has(&"huge", 0), "an entry over the whole budget is itself evicted, after the rest")
	check(cache.evicted == 4 and cache.kept == 4, "4 kept, 4 evicted")
	finish(cache)

func check_pins() -> void:
	print("Pinning")
	var cache: FrameCache = fresh(2, 100)
	cache.pin([&"world"])
	cache.put(&"world", 0, frame(&"world", 60))
	cache.put(&"town", 0, frame(&"town", 30))
	cache.put(&"house", 0, frame(&"house", 5))
	check(cache.order() == ["world@0", "house@0"], "the pinned world stays, the town after it goes")
	cache.put(&"cave", 0, frame(&"cave", 50))
	check(cache.order() == ["world@0"] and cache.rooms_held == 60, "110 rooms: everything but the pinned goes, the newest too")
	cache.set_budget(2, 10)
	check(cache.has(&"world", 0) and cache.over_budget(), "the pinned alone holds the cache over its budget")
	# A storey named: only that storey of the frame is pinned.
	cache.set_budget(5, 1000)
	cache.put(&"world", 1, frame(&"world", 4, 1))
	cache.put(&"tower", 0, frame(&"tower", 4))
	var storeys: Dictionary[StringName, int] = {&"world": 0}
	cache.pin([&"world", &"tower"], storeys)
	check(cache.is_pinned(cache.peek(&"world", 0)) and not cache.is_pinned(cache.peek(&"world", 1))
		and cache.is_pinned(cache.peek(&"tower", 0)), "a pin with a storey holds that storey; one without, every storey")
	cache.set_budget(2, 1000)
	check(cache.order() == ["world@0", "tower@0"], "the storey not pinned goes first")
	var evicted: int = cache.evicted
	cache.pin([])
	check(cache.entries.size() == 2 and cache.evicted == evicted, "unpinned and within the budget: kept")
	cache.set_budget(0, 1000)
	check(cache.entries.is_empty(), "unpinned and over it: gone")
	finish(cache)

## The low mark: nothing goes within the budget; over it, the cache evicts down to 85 % of it, so that a window
## sliding along the budget's edge does not evict at every step.
func check_hysteresis() -> void:
	print("Hysteresis")
	var cache: FrameCache = fresh(40, 1000)
	check(cache.low_rooms() == 850, "the low mark of 1,000 rooms is 850")
	for index: int in range(10):
		cache.put(StringName("f%d" % index), 0, frame(StringName("f%d" % index), 95))
	check(cache.rooms_held == 950 and cache.evicted == 0 and cache.waves == 0, "950 of 1,000 rooms: nothing goes within the budget")
	cache.put(&"f10", 0, frame(&"f10", 95))
	check(cache.evicted == 3 and cache.rooms_held == 760 and cache.waves == 1 and cache.wave_rooms_most == 285,
		"1,045 rooms: one eviction, down past the low mark to 760 (%d evicted, %d held)" % [cache.evicted, cache.rooms_held])
	check(cache.order()[0] == "f3@0" and cache.has(&"f10", 0), "the three least lately left went, the newest stays")
	cache.put(&"f11", 0, frame(&"f11", 95))
	cache.put(&"f12", 0, frame(&"f12", 95))
	check(cache.evicted == 3 and cache.rooms_held == 950, "two more frames fit between the low mark and the budget: no eviction")
	# The rooms the window draws change by a few at every step: within the budget they evict nothing either.
	for rooms: int in [10, 40, 25, 50, 30]:
		cache.reserve(rooms)
	check(cache.evicted == 3 and cache.waves == 1, "the window's rooms going up and down under the budget evict nothing")
	cache.reserve(60)
	check(cache.evicted == 5 and cache.rooms_held + cache.reserved_rooms == 820 and cache.waves == 2,
		"over it again: once more down past the low mark (%d held and reserved)" % (cache.rooms_held + cache.reserved_rooms))
	# With no low mark (low_share 1) it stops at the budget's edge, as before.
	var edge: FrameCache = fresh(40, 1000)
	edge.low_share = 1.0
	for index: int in range(11):
		edge.put(StringName("e%d" % index), 0, frame(StringName("e%d" % index), 95))
	check(edge.evicted == 1 and edge.rooms_held == 950, "low_share 1: down to the budget and no further")
	finish(edge)
	finish(cache)
	# A small budget, most of it reserved and pinned: the low mark gives way, so that the frame last left stays.
	var small: FrameCache = fresh(10, 450)
	small.reserve(289)
	small.pin([&"world"])
	small.put(&"world", 0, frame(&"world", 100))
	small.put(&"town", 0, frame(&"town", 50))
	check(small.evicted == 0 and small.rooms_held + small.reserved_rooms == 439, "439 of 450 with the window's rooms and the way out")
	small.put(&"house", 0, frame(&"house", 20))
	check(small.has(&"house", 0) and not small.has(&"town", 0) and small.has(&"world", 0) and small.evicted == 1,
		"459: the town goes and the house just left stays, though the low mark (382) is under what is pinned and reserved")
	finish(small)
	# The frame about to be shown is held while the frame left is put away.
	var held: FrameCache = fresh(10, 100)
	held.put(&"target", 0, frame(&"target", 60))
	held.hold(&"target", 0)
	held.put(&"left", 0, frame(&"left", 60))
	check(held.has(&"target", 0) and not held.has(&"left", 0), "a frame held is not evicted by the frame put away after it")
	held.pin([])
	held.put(&"other", 0, frame(&"other", 60))
	check(not held.has(&"target", 0) and held.has(&"other", 0), "the hold ends when the pins are next set")
	finish(held)

func check_drop() -> void:
	print("Invalidation")
	var cache: FrameCache = fresh(10, 1000)
	cache.released.connect(func(name: StringName, storey: int) -> void: released.append(FrameCache.key(name, storey)))
	released.clear()
	cache.pin([&"world"])
	cache.put(&"world", 0, frame(&"world", 6))
	cache.put(&"world", 1, frame(&"world", 3, 1))
	cache.put(&"town", 0, frame(&"town", 4))
	cache.put(&"cave", 0, frame(&"cave", 2))
	var changed: Array[StringName] = [&"world", &"nothing"]
	check(cache.drop(changed) == 2 and cache.order() == ["town@0", "cave@0"], "drop() takes every storey of the frames named, pinned too")
	check(cache.rooms_held == 6 and cache.dropped == 2 and cache.evicted == 0, "counted as dropped, not evicted")
	check(cache.evicting_count() == 9 + 6 and cache.view_of("world.0.0") == null, "their nodes queued, their rooms forgotten")
	check(cache.drop_all() == 2 and cache.entries.is_empty() and cache.rooms_held == 0, "drop_all() takes the rest")
	check(released.size() == 4, "each told (released)")
	check(cache.drop_all() == 0 and cache.drop(changed) == 0, "nothing held, nothing dropped")
	finish(cache)

func check_marks() -> void:
	print("Stale and dirty")
	var cache: FrameCache = fresh(10, 1000)
	var town: FrameCache.Entry = cache.put(&"town", 0, frame(&"town", 4))
	var cave: FrameCache.Entry = cache.put(&"cave", 0, frame(&"cave", 2))
	check(not town.stale and town.dirty.is_empty(), "an entry starts clean")
	var only: Array[StringName] = [&"cave"]
	check(cache.mark_stale(only) == 1 and cave.stale and not town.stale, "mark_stale(frames) marks those frames")
	check(cache.mark_stale() == 2 and town.stale, "mark_stale() marks all")
	var ids: Array[String] = ["town.0.1", "cave.0.0", "elsewhere"]
	check(cache.mark_rooms(ids) == 2 and town.dirty.has("town.0.1") and cave.dirty.has("cave.0.0")
		and not town.dirty.has("elsewhere"), "mark_rooms() marks a room in the entry that holds it")
	check(cache.entry_of("town.0.1") == town and cache.entry_of("elsewhere") == null, "entry_of() finds the entry of a room")
	var taken: FrameCache.Entry = cache.take(&"town", 0)
	check(taken.stale and taken.dirty.size() == 1, "the marks come back with the entry taken")
	check(cache.mark_rooms(ids) == 1, "a room of an entry taken is no longer the cache's")
	cache.discard(taken)
	finish(cache)

func check_rooms_at_rest() -> void:
	print("Rooms at rest and rooms built ahead")
	var cache: FrameCache = fresh(4, 100)
	var put_away: FrameState = frame(&"bree", 3)
	var resting: Dictionary[String, MapRoomView] = put_away.resting
	resting["bree.rest.0"] = room("Room_bree_rest_0")
	resting["bree.rest.1"] = room("Room_bree_rest_1")
	var entry: FrameCache.Entry = cache.put(&"bree", 0, put_away)
	check(entry.rooms == 5 and cache.rooms_held == 5, "the rooms at rest beside a frame's own count with them: 5 rooms")
	check(cache.view_of("bree.rest.1") == resting["bree.rest.1"] and cache.entry_of("bree.rest.0") == entry and FrameCache.holds(entry, "bree.rest.0")
		and FrameCache.holds(entry, "bree.0.2") and not FrameCache.holds(entry, "nowhere"), "and are found as the frame's own are")
	var ahead: MapRoomView = room("Room_bree_ahead")
	check(cache.add_room(entry, "bree.ahead", ahead) and entry.rooms == 6 and cache.rooms_held == 6 and cache.view_of("bree.ahead") == ahead
		and resting["bree.ahead"] == ahead, "a room built ahead is added to the entry's rooms at rest: 6 rooms")
	check(not cache.add_room(entry, "bree.ahead", ahead) and not cache.add_room(entry, "bree.0.1", ahead) and entry.rooms == 6,
		"not twice, and not a room it holds already")
	var taken: FrameCache.Entry = cache.take(&"bree", 0)
	check(is_same(taken.state.resting, resting) and cache.rooms_held == 0 and cache.view_of("bree.rest.0") == null
		and not cache.add_room(taken, "bree.late", ahead), "taken, they go with it, and nothing is added to an entry not held")
	cache.discard(taken)
	check(cache.evicting_count() == 9, "and are freed with it: 9 nodes queued (6 rooms, a lid, a space, a mass)")
	# A frame made for rooms built ahead, never entered: the first to go, before any frame the body has been in.
	cache.put(&"old", 0, frame(&"old", 30))
	var guess: FrameCache.Entry = cache.put(&"guess", 0, frame(&"guess", 30))
	guess.speculative = true
	cache.put(&"new", 0, frame(&"new", 30))
	check(cache.entries.size() == 3 and cache.evicted == 0, "three frames of 30 rooms within a budget of 100")
	cache.reserve(20)
	check(not cache.has(&"guess", 0) and cache.has(&"old", 0) and cache.has(&"new", 0) and cache.evicted == 1,
		"over the budget the frame built ahead and never entered goes first, though an older one is held: %s" % [cache.order()])
	var other: FrameCache.Entry = cache.put(&"guess2", 0, frame(&"guess2", 2))
	other.speculative = true
	cache.pin([&"old"])
	check(not cache.evict(cache.peek(&"old", 0)) and cache.evict(other) and not cache.has(&"guess2", 0) and not cache.evict(other),
		"evict() lets go of one entry by hand, never a pinned one, and once")
	finish(cache)

func check_spread() -> void:
	print("Eviction is spread")
	await process_frame
	var before: int = node_count()
	var cache: FrameCache = fresh(1, 1000)
	var first: FrameState = frame(&"first", 7) # 10 nodes
	var oldest: Node = first.views["first.0.0"]
	var lid: Node = first.roofs["lid"]
	cache.put(&"first", 0, first)
	cache.put(&"second", 0, frame(&"second", 2)) # 5 nodes
	check(node_count() == before + 15, "15 nodes made")
	check(cache.evicting_count() == 10 and cache.evicted == 1, "the evicted frame's 10 nodes wait")
	await process_frame
	check(node_count() == before + 15 and is_instance_valid(oldest) and oldest.get_parent() == parent
		and not (oldest as Node3D).visible, "nothing is freed until step(): hidden, in the tree")
	check(cache.step() == FrameCache.PER_STEP and cache.evicting_count() == 7, "a step frees %d" % FrameCache.PER_STEP)
	check(not is_instance_valid(oldest) and is_instance_valid(lid) and not lid.is_queued_for_deletion(),
		"the views first, oldest first; the lid later")
	check(node_count() == before + 12, "3 nodes fewer at once: freed in the step, not queued behind the frame")
	await process_frame
	check(node_count() == before + 12, "and no more a frame later")
	check(cache.step(5) == 5 and cache.evicting_count() == 2, "step(5) frees 5")
	check(cache.step(0) == 0 and cache.evicting_count() == 2, "step(0) frees none")
	check(cache.step(10) == 2 and cache.evicting_count() == 0 and cache.step() == 0, "the last 2, then nothing")
	check(cache.freed == 10 and cache.counters()["freed"] == 10, "10 freed in all")
	check(cache.drop_all() == 1 and cache.step(-1) == 5, "step(-1) frees everything waiting")
	await process_frame
	check(node_count() == before, "every node made is gone: %d as before" % before)
	# By the clock too: a step whose time has come frees one node and stops.
	cache.put(&"timed", 0, frame(&"timed", 9)) # 12 nodes
	cache.drop_all()
	check(cache.step(100, Time.get_ticks_usec()) == 1 and cache.evicting_count() == 11, "a step out of time frees one node and no more")
	check(cache.step(100, Time.get_ticks_usec() + 1000000) == 11, "one with time frees what it may")

func check_freed_behind() -> void:
	print("A node freed behind the cache")
	var cache: FrameCache = fresh(4, 1000)
	var put_away: FrameState = frame(&"gone", 3) # 6 nodes
	var view: Node = put_away.views["gone.0.1"]
	cache.put(&"gone", 0, put_away)
	parent.remove_child(view)
	view.free()
	check(cache.view_of("gone.0.1") == null and cache.view_of("gone.0.0") != null, "view_of() gives none for a freed view")
	check(cache.drop_all() == 1 and cache.evicting_count() == 5, "the freed one is not queued")
	var mass: Node = parent.get_child(parent.get_child_count() - 1)
	parent.remove_child(mass)
	mass.free()
	check(cache.step(2) == 2 and cache.step(-1) == 2 and cache.evicting_count() == 0, "one freed while queued is passed over")
	await process_frame
	check(parent.get_child_count() == 0, "the parent is empty: every frame of the test was freed through the cache")

func check_budget_by_machine() -> void:
	print("The budget by machine")
	var gb: int = 1 << 30
	var integrated: int = RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU
	var discrete: int = RenderingDevice.DEVICE_TYPE_DISCRETE_GPU
	var mb: int = 1 << 20
	var room: int = MemoryBudget.ROOM_BYTES
	var no_ceiling: int = 1 << 50
	# The three amounts, each in its turn the least.
	var roomy: Dictionary = MemoryBudget.plan(32 * gb, 28 * gb)
	@warning_ignore("integer_division")
	check(int(roomy["bytes"]) == 8 * gb and roomy["limit"] == MemoryBudget.BY_CEILING and int(roomy["rooms"]) == 8 * gb / room,
		"32 GB, plenty available: the ceiling, 8 GB, %d rooms" % int(roomy["rooms"]))
	check(int(MemoryBudget.plan(128 * gb, 100 * gb)["bytes"]) == 8 * gb and int(MemoryBudget.plan(128 * gb, 100 * gb, "100%")["bytes"]) == 8 * gb
		and int(MemoryBudget.plan(128 * gb, 100 * gb, "65536")["bytes"]) == 8 * gb, "128 GB with 100 available: 8 GB, whatever the setting asks")
	# The ThinkPad of 2026-10-01: an integrated GPU, 30.3 GB of RAM, 18.8 available. The adapter's type is no part of
	# the plan (it was capped at 1,000 rooms before): the same as any machine.
	var thinkpad: Dictionary = MemoryBudget.plan(int(30.3 * gb), int(18.8 * gb))
	check(int(thinkpad["rooms"]) > 5000 and int(thinkpad["bytes"]) == 8 * gb and thinkpad["limit"] == MemoryBudget.BY_CEILING,
		"30.3 GB with 18.8 available on an integrated GPU: %d rooms, far more than 1,000, at the 8 GB ceiling" % int(thinkpad["rooms"]))
	var small: Dictionary = MemoryBudget.plan(8 * gb, 7 * gb)
	check(int(small["bytes"]) == 7 * gb / 2 and small["limit"] == MemoryBudget.BY_AVAILABLE, "8 GB with 7 available: half of what is available, 3.5 GB")
	var share: Dictionary = MemoryBudget.plan(8 * gb, 100 * gb, "", no_ceiling)
	check(int(share["bytes"]) == 4 * gb and share["limit"] == MemoryBudget.BY_SHARE and not bool(share["by_hand"]), "by the share alone: half the RAM")
	var tight: Dictionary = MemoryBudget.plan(32 * gb, 4 * gb)
	check(int(tight["bytes"]) == 2 * gb and tight["limit"] == MemoryBudget.BY_AVAILABLE and not bool(tight["low"]),
		"32 GB with 4 available: half of that, 2 GB")
	check(int(MemoryBudget.plan(32 * gb, 4 * gb, "", -1, 2 * gb)["bytes"]) == 3 * gb,
		"what the kept rooms hold counts as available to them: 4 GB free and 2 held is 3 GB, not a budget that falls as it fills")
	check(int(MemoryBudget.plan(32 * gb, 28 * gb, "25%", no_ceiling)["bytes"]) == 8 * gb and int(MemoryBudget.plan(32 * gb, 28 * gb, "25 %", no_ceiling)["bytes"]) == 8 * gb
		and int(MemoryBudget.plan(32 * gb, 28 * gb, "10%")["bytes"]) == int(32 * gb * 0.1), "a share set: 25 % of 32 GB is 8 GB, 10 % 3.2 GB")
	check(int(MemoryBudget.plan(32 * gb, 28 * gb, "4096")["bytes"]) == 4 * gb and int(MemoryBudget.plan(32 * gb, 28 * gb, 4096)["bytes"]) == 4 * gb
		and int(MemoryBudget.plan(32 * gb, 28 * gb, "4096MB")["bytes"]) == 4 * gb and bool(MemoryBudget.plan(32 * gb, 28 * gb, "4096")["by_hand"]),
		"megabytes set: 4096 MB is 4 GB")
	check(int(MemoryBudget.plan(8 * gb, 3 * gb, "4096")["bytes"]) == 3 * gb / 2, "megabytes set past half of what is available: half of what is available")
	for unread: Variant in ["", "lots", "0", "150%", 0]:
		check(int(MemoryBudget.plan(8 * gb, 100 * gb, unread, no_ceiling)["bytes"]) == 4 * gb, "an amount that cannot be read (%s) is the default" % [unread])
	var nothing: Dictionary = MemoryBudget.plan(-1, -1)
	check(int(nothing["rooms"]) == MemoryBudget.ROOMS_UNKNOWN and nothing["limit"] == MemoryBudget.BY_NOTHING, "nothing known: %d rooms" % MemoryBudget.ROOMS_UNKNOWN)
	check(int(MemoryBudget.plan(8 * gb, -1)["bytes"]) == 4 * gb, "the available RAM unknown: by the share")
	check(int(MemoryBudget.plan(-1, 6 * gb)["bytes"]) == 3 * gb and int(MemoryBudget.plan(-1, 9 * gb, "2048")["bytes"]) == 2 * gb,
		"the physical RAM unknown: half of what is available, or the megabytes set")
	# The ceiling: the environment's word, which the setting can only lower.
	check(MemoryBudget.ceiling_bytes() == 8 * gb and MemoryBudget.ceiling_bytes("") == 8 * gb and MemoryBudget.ceiling_bytes("nonsense") == 8 * gb
		and MemoryBudget.ceiling_bytes("-2") == 8 * gb, "the ceiling is 8 GB where the environment says nothing it can read")
	check(MemoryBudget.ceiling_bytes("2.5") == int(2.5 * gb) and MemoryBudget.ceiling_bytes("16") == 16 * gb, "INDEMMA_ROOM_BUDGET_GB sets it: 2.5 and 16 GB")
	check(MemoryBudget.ceiling_bytes("16", 4096) == 4 * gb and MemoryBudget.ceiling_bytes("", "2048") == 2 * gb, "the setting lowers it: 4096 MB under 16 GB, 2048 under 8")
	check(MemoryBudget.ceiling_bytes("2", 4096) == 2 * gb and MemoryBudget.ceiling_bytes("", 65536) == 8 * gb, "and can never raise it")
	for faked: Array in [[128 * gb, 100 * gb, ""], [64 * gb, 60 * gb, "100%"], [16 * gb, 15 * gb, "999999"], [512 * gb, 500 * gb, "90%"], [-1, -1, ""]]:
		check(int(MemoryBudget.plan(faked[0], faked[1], faked[2])["bytes"]) <= 8 * gb, "never over the ceiling: %s" % [faked])
	var from_env: Dictionary = MemoryBudget.read(0, {MemoryBudget.CEILING_ENV: "0.5"})
	check(int(from_env["ceiling"]) == gb / 2 and int(from_env["bytes"]) <= gb / 2, "read() takes the ceiling from the environment: 0.5 GB")
	# The low-water mark.
	check(MemoryBudget.low_water(8 * gb) == 3 * gb / 2 and MemoryBudget.low_water(64 * gb) == int(64 * gb * 0.05), "the low-water mark: 1.5 GB, or 5 % of a big machine's RAM")
	check(bool(MemoryBudget.plan(32 * gb, gb)["low"]) and not bool(MemoryBudget.plan(32 * gb, 2 * gb)["low"]) and not bool(MemoryBudget.plan(32 * gb, -1)["low"]),
		"1 GB available of 32 is under it, 2 GB not, unknown not")
	# FEAT.149 (PERF M2): the plan never puts the machine under its own mark once filled, and says so when that is the least.
	var gb_f: float = float(gb)
	var swept: int = 0
	var swept_bad: PackedStringArray = []
	var by_mark: bool = false
	for physical_gb: int in [8, 16, 32]:
		for available_gb: float in [1.0, 1.5, 2.0, 2.5, 3.0, 4.0, 7.0]:
			for held_gb: float in [0.0, 0.5, 2.0]:
				var phys: int = physical_gb * gb
				var avail: int = int(available_gb * gb_f)
				var held: int = int(held_gb * gb_f)
				var swept_plan: Dictionary = MemoryBudget.plan(phys, avail, "", -1, held)
				swept += 1
				if int(swept_plan["bytes"]) < 0:
					swept_bad.append("negative at %d/%s/%s" % [physical_gb, available_gb, held_gb])
				if not bool(swept_plan["low"]) and int(swept_plan["bytes"]) - held > avail - MemoryBudget.low_water(phys):
					swept_bad.append("%d GB, %s available, %s held: plans %d" % [physical_gb, available_gb, held_gb, int(swept_plan["bytes"])])
				by_mark = by_mark or swept_plan["limit"] == MemoryBudget.BY_LOW_WATER
	check(swept == 63 and swept_bad.is_empty(), "the plan never puts the machine under the low-water mark: %s" % [swept_bad])
	check(by_mark, "the low-water bound is named where it is the least")
	var marked: Dictionary = MemoryBudget.plan(8 * gb, int(2.5 * gb_f))
	check(int(marked["bytes"]) == gb and marked["limit"] == MemoryBudget.BY_LOW_WATER and "low water" in MemoryBudget.words(marked.merged({"physical": 8 * gb})),
		"8 GB with 2.5 available: 1 GB (the bound), not half of it, 1.25 GB; the line names it")
	# ADR 0244 (PERF.2): the share covers the whole game. 30.5 GB with the game at 11 GB and no rooms kept: the rooms may
	# take 15.25 - 11 GB; never under the floor; a share in megabytes stays the cache's own; the game's swap is low water.
	var whole: Dictionary = MemoryBudget.plan(int(30.5 * gb_f), 20 * gb, "", -1, 0, 11 * gb)
	check(whole["limit"] == MemoryBudget.BY_GAME and int(whole["bytes"]) == int(30.5 * gb_f * 0.5) - 11 * gb,
		"the game's share: half the RAM less what the game holds: %s" % [whole])
	var kept: Dictionary = MemoryBudget.plan(int(30.5 * gb_f), 20 * gb, "", -1, 2 * gb, 13 * gb)
	check(int(kept["bytes"]) == int(30.5 * gb_f * 0.5) - 11 * gb, "the kept rooms are not counted against themselves")
	var floor_plan: Dictionary = MemoryBudget.plan(16 * gb, 10 * gb, "", -1, 0, 12 * gb)
	check(int(floor_plan["rooms"]) == MemoryBudget.FLOOR_ROOMS, "a game over its share alone keeps the floor of rooms: %d" % int(floor_plan["rooms"]))
	check(MemoryBudget.plan(32 * gb, 28 * gb, "4096", -1, 0, 20 * gb)["limit"] != MemoryBudget.BY_GAME,
		"a share in megabytes is the cache's own")
	var swept_game: PackedStringArray = []
	for own_gb: int in [0, 4, 8, 12, 16, 24]:
		for held_gb: int in [0, 1, 4]:
			var phys_g: int = 30 * gb
			var plan_g: Dictionary = MemoryBudget.plan(phys_g, 25 * gb, "", no_ceiling, held_gb * gb, own_gb * gb + held_gb * gb)
			var over: bool = own_gb * gb + int(plan_g["bytes"]) > phys_g / 2
			if over and int(plan_g["rooms"]) > MemoryBudget.FLOOR_ROOMS:
				swept_game.append("own %d held %d: %d" % [own_gb, held_gb, int(plan_g["bytes"])])
	check(swept_game.is_empty(), "the game and its rooms never plan past the share except at the floor: %s" % [swept_game])
	# The game's own swap counts only while the RAM available is short too: swap is not given back when RAM comes
	# free, so alone it would drop every room every reading for the rest of the session (FIX.821 review A).
	var mark_30: int = MemoryBudget.low_water(30 * gb)
	check(bool(MemoryBudget.plan(30 * gb, mark_30 + (gb >> 1), "", -1, 0, 8 * gb, 6 * gb)["low"])
		and not bool(MemoryBudget.plan(30 * gb, mark_30 + (gb >> 1), "", -1, 0, 8 * gb, gb)["low"]),
		"the game's own swap over the mark is low water while the RAM available is near the mark")
	check(not bool(MemoryBudget.plan(30 * gb, 20 * gb, "", -1, 0, 8 * gb, 6 * gb)["low"]),
		"the swap left over after a squeeze does not hold the plan low once the RAM is free again")
	# The rest of the game is the game less the most its rooms held: evicting rooms does not lower the resident size,
	# and the budget grows back to where it was, not down to what is held now (FIX.821 review B).
	var before_shrink: Dictionary = MemoryBudget.plan(int(30.5 * gb_f), 20 * gb, "", no_ceiling, 4 * gb, 13 * gb, -1, 4 * gb)
	var after_shrink: Dictionary = MemoryBudget.plan(int(30.5 * gb_f), 20 * gb, "", no_ceiling, 0, 13 * gb, -1, 4 * gb)
	check(int(after_shrink["bytes"]) == int(before_shrink["bytes"]) and int(after_shrink["bytes"]) == int(30.5 * gb_f * 0.5) - 9 * gb,
		"rooms evicted, the game's size unchanged: the budget stays %d, not the floor (%d)" % [int(before_shrink["bytes"]), int(after_shrink["bytes"])])
	var game_line: String = MemoryBudget.words(whole.merged({"physical": int(30.5 * gb_f)}))
	check(game_line.contains("the game's share") and game_line.contains("the game holds 11.0 GB"), "the line says what the game holds: " + game_line)
	check(MemoryBudget.entries_for(0) == 12 and MemoryBudget.entries_for(700) == 12 and MemoryBudget.entries_for(2048) == 35
		and MemoryBudget.entries_for(16384) == 48, "the entries follow the rooms: 12, 12, 35, 48")
	check(MemoryBudget.meminfo_available("MemTotal:       31977132 kB\nMemFree:         7757524 kB\nMemAvailable:   15189840 kB\n")
		== 15189840 * 1024 and MemoryBudget.meminfo_available("MemTotal: 1 kB\n") == -1, "MemAvailable read from /proc/meminfo's text")
	check(not MemoryBudget.shares_memory(discrete) and MemoryBudget.shares_memory(integrated)
		and MemoryBudget.shares_memory(RenderingDevice.DEVICE_TYPE_CPU), "only a discrete card has memory of its own")
	# The line, naming the limit that applied.
	var line: String = MemoryBudget.words(MemoryBudget.plan(int(30.5 * gb), int(4.4 * gb)).merged({"physical": int(30.5 * gb)}))
	check(line.begins_with("cache: 2.2 GB (half of the 4.4 GB available; setting 50 % of 30.5 GB RAM, ceiling 8.0 GB), about "), "the line names the limit: " + line)
	line = MemoryBudget.words(MemoryBudget.plan(int(30.5 * gb), 28 * gb).merged({"physical": int(30.5 * gb)}))
	check(line.begins_with("cache: 8.0 GB (the ceiling, INDEMMA_ROOM_BUDGET_GB or cache_max_mb; setting 50 % of 30.5 GB RAM, half of what is available is 14.0 GB), about "), "the ceiling: " + line)
	line = MemoryBudget.words(MemoryBudget.plan(32 * gb, 28 * gb, "4096").merged({"physical": 32 * gb}))
	check(line.begins_with("cache: 4.0 GB (4096 MB set by hand; ceiling 8.0 GB, half of what is available is 14.0 GB), about "), "an amount set by hand: " + line)
	check("low-water" in MemoryBudget.words(MemoryBudget.plan(32 * gb, gb).merged({"physical": 32 * gb})), "under the low-water mark the line says so")
	var facts: Dictionary = MemoryBudget.read()
	print("  this machine: ", MemoryBudget.words(facts))
	check(int(facts["rooms"]) >= 0 and int(facts["bytes"]) <= int(facts["ceiling"]) and int(facts["entries"]) >= MemoryBudget.ENTRIES_LEAST
		and int(facts["physical"]) != 0, "this machine reads to a budget of %d rooms, %d entries" % [facts["rooms"], facts["entries"]])
	await check_budget_followed()
	var cache := FrameCache.new()
	cache.set_budget(int(facts["entries"]), int(facts["rooms"]))
	check(cache.rooms_most == int(facts["rooms"]) and cache.entries_most == int(facts["entries"]), "and sizes a cache")

## The budget followed while playing, with faked memory: it shrinks, drops everything not pinned under the low-water
## mark, and grows again (MemoryBudget.apply()).
func check_budget_followed() -> void:
	print("The budget followed")
	var gb: int = 1 << 30
	var mb: int = 1 << 20
	var room: int = MemoryBudget.ROOM_BYTES
	var cache := FrameCache.new()
	var done: Dictionary = MemoryBudget.apply(cache, MemoryBudget.plan(32 * gb, 28 * gb))
	@warning_ignore("integer_division")
	check(cache.rooms_most == 8 * gb / room and cache.entries_most == 48 and not bool(done["low"]), "plenty of memory: %d rooms, 48 entries" % cache.rooms_most)
	for index: int in range(4):
		cache.put(StringName("frame%d" % index), 0, frame(StringName("frame%d" % index), 100))
	var way_out: Array[StringName] = [&"frame0"]
	cache.pin(way_out)
	check(cache.entries.size() == 4 and cache.rooms_held == 400, "four frames of 100 rooms are kept, one of them on the way out")
	# 2 GB available and 400 rooms held: half of both is about 1.2 GB, some 1,100 rooms -- still room for all four.
	done = MemoryBudget.apply(cache, MemoryBudget.plan(32 * gb, 2 * gb, "", -1, 400 * room))
	check(cache.entries.size() == 4 and bool(done["shrunk"]) and int(done["evicted"]) == 0, "the budget shrinks with the memory: %d rooms, nothing evicted yet" % cache.rooms_most)
	# A budget of 250 rooms (by the ceiling here): the oldest that are not pinned go, their nodes freed a few a call.
	done = MemoryBudget.apply(cache, MemoryBudget.plan(32 * gb, 600 * mb + 3 * gb / 2, "", 250 * room))
	check(int(done["evicted"]) == 2 and cache.entries.size() == 2 and cache.has(&"frame0", 0) and cache.has(&"frame3", 0) and bool(done["shrunk"]),
		"a budget of 250 rooms evicts the two least lately left, not the way out: %s" % [cache.order()])
	var waiting: int = cache.evicting_count()
	check(waiting > 200 and cache.step() == FrameCache.PER_STEP and cache.evicting_count() == waiting - FrameCache.PER_STEP,
		"what was evicted is freed a few nodes a call (%d waiting)" % waiting)
	# Under the low-water mark: everything not pinned goes at once.
	var short: Dictionary = MemoryBudget.plan(32 * gb, gb)
	done = MemoryBudget.apply(cache, short)
	check(bool(short["low"]) and bool(done["low"]) and cache.entries.size() == 1 and cache.has(&"frame0", 0), "1 GB available: everything but the way out is dropped")
	cache.step(-1)
	check(cache.evicting_count() == 0, "and freed by step(-1) where the caller asks (the window frees them over its frames)")
	# And it grows again.
	done = MemoryBudget.apply(cache, MemoryBudget.plan(32 * gb, 20 * gb))
	@warning_ignore("integer_division")
	check(cache.rooms_most == 8 * gb / room and not bool(done["shrunk"]) and not bool(done["low"]), "memory free again: the budget is %d rooms again" % cache.rooms_most)
	cache.put(&"frame9", 0, frame(&"frame9", 100))
	check(cache.has(&"frame9", 0) and cache.entries.size() == 2, "and frames are kept again")
	cache.drop_all()
	cache.step(-1)
	await process_frame
