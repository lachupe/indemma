extends SceneTree
const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const Packed = preload("res://tools/poc_world/packed_world.gd")
const REPS: int = 15

var store: WorldStorePoc
var sums: Dictionary = {}

func say(text: String) -> void:
	print("STORE " + text)

func timed(what: String, ops: int, reps: int, job: Callable) -> float:
	var took: Array[float] = []
	var answer: Variant
	for k: int in reps:
		var at: int = Time.get_ticks_usec()
		answer = job.call()
		took.append(Time.get_ticks_usec() - at)
	took.sort()
	var group: String = what.get_slice("|", 0)
	var same: String = "" if not sums.has(group) or sums[group] == answer else "  DIFFERENT ANSWER %s, not %s" % [answer, sums[group]]
	if not sums.has(group): sums[group] = answer
	say("%-34s %9.1f ns an op   best %8.2f ms  median %8.2f ms%s" % [what, took[0] * 1000.0 / ops, took[0] / 1000.0, took[reps / 2] / 1000.0, same])
	return took[0]

func held(what: String, before: Array) -> Array:
	var now: Array = [Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, store.heap_in_use() / 1048576.0]
	if not before.is_empty():
		say("%-46s Godot counts %+8.1f MB, heap %+8.1f MB" % [what, now[0] - before[0], now[1] - before[1]])
	return now

func dict_field(map: MapCatalogue, ids: Array[String]) -> int:
	var c: int = 0
	for id: String in ids:
		if map.field(id, "terrain", "") == "CITY": c += 1
	return c

func packed_field_id(w: Packed, ids: Array[String], kind: int) -> int:
	var c: int = 0
	var number: PackedInt32Array = w.number_of
	var terrain: PackedByteArray = w.terrain
	for id: String in ids:
		if terrain[number[int(id)]] == kind: c += 1
	return c

func packed_field_call(w: Packed, ids: Array[String], kind: int) -> int:
	var c: int = 0
	for id: String in ids:
		if terrain_by_id(w, id) == kind: c += 1
	return c

static func terrain_by_id(w: Packed, id: String) -> int:
	return w.terrain[w.number_of[int(id)]]

func packed_field_n(w: Packed, ns: PackedInt32Array, kind: int) -> int:
	var c: int = 0
	var terrain: PackedByteArray = w.terrain
	for n: int in ns:
		if terrain[n] == kind: c += 1
	return c

func native_field_id(ids: Array[String], kind: int) -> int:
	var c: int = 0
	for id: String in ids:
		if store.terrain_of(id) == kind: c += 1
	return c

func native_field_n(ns: PackedInt32Array, kind: int) -> int:
	var c: int = 0
	for n: int in ns:
		if store.terrain_at(n) == kind: c += 1
	return c

func patched_field(w: Packed, ns: PackedInt32Array, kind: int, marks: PackedByteArray, patch: Dictionary) -> int:
	var c: int = 0
	var terrain: PackedByteArray = w.terrain
	for n: int in ns:
		if (int(patch[n]) if marks[n] else terrain[n]) == kind: c += 1
	return c

static func dict_gather(map: MapCatalogue, ids: Array[String]) -> int:
	var s: int = 0
	for id: String in ids:
		var at: Vector3i = map.coordinate(id)
		var own: String = map.field(id, "terrain", "")
		s += at.x + 3 * at.y + 7 * at.z
		var exits: Dictionary = map.exits_of(id)
		for way: String in exits:
			s += Packed.DIRS.find(way) + (1 if ExitRule.map_door(exits[way]) else 0)
			for to: String in map.known_targets(id, way):
				if map.field(to, "terrain", "") == own: s += 1
	return s

static func packed_gather(w: Packed, ns: PackedInt32Array) -> int:
	var s: int = 0
	var terrain: PackedByteArray = w.terrain
	var exit_from: PackedInt32Array = w.exit_from
	var target_from: PackedInt32Array = w.target_from
	var target: PackedInt32Array = w.target
	for n: int in ns:
		s += w.x[n] + 3 * w.y[n] + 7 * w.z[n]
		var own: int = terrain[n]
		for k: int in range(exit_from[n], exit_from[n + 1]):
			s += w.exit_dir[k] + (w.exit_bits[k] & 1)
			for t: int in range(target_from[k], target_from[k + 1]):
				var to: int = target[t]
				if to >= 0 and terrain[to] == own: s += 1
	return s

func native_gather(ns: PackedInt32Array) -> int:
	var s: int = 0
	for n: int in ns: s += store.gather(n)
	return s

static func dict_flood(map: MapCatalogue, start: String, most: int) -> int:
	var seen: Dictionary[String, bool] = {start: true}
	var queue: Array[String] = [start]
	var at: int = 0
	while at < queue.size() and queue.size() < most:
		for way: String in map.exits_of(queue[at]):
			for to: String in map.known_targets(queue[at], way):
				if not seen.has(to) and queue.size() < most:
					seen[to] = true
					queue.append(to)
		at += 1
	return queue.size()

static func packed_flood(w: Packed, start: int, most: int) -> int:
	var seen := PackedByteArray()
	seen.resize(w.count)
	seen[start] = 1
	var queue := PackedInt32Array([start])
	var exit_from: PackedInt32Array = w.exit_from
	var target_from: PackedInt32Array = w.target_from
	var target: PackedInt32Array = w.target
	var at: int = 0
	while at < queue.size() and queue.size() < most:
		var n: int = queue[at]
		for t: int in range(target_from[exit_from[n]], target_from[exit_from[n + 1]]):
			var to: int = target[t]
			if to >= 0 and not seen[to] and queue.size() < most:
				seen[to] = 1
				queue.append(to)
		at += 1
	return queue.size()

func dict_scan(map: MapCatalogue) -> int:
	var c: int = 0
	for id: String in map.rooms:
		if map.field(id, "terrain", "") == "CITY" and map.coordinate(id).z == 0: c += 1
	return c

func packed_scan(w: Packed, kind: int) -> int:
	var c: int = 0
	var terrain: PackedByteArray = w.terrain
	var z: PackedInt32Array = w.z
	for n: int in w.count:
		if terrain[n] == kind and z[n] == 0: c += 1
	return c

func dict_window(map: MapCatalogue, centres: Array[Vector3i]) -> int:
	var c: int = 0
	for at: Vector3i in centres:
		for dy: int in range(-8, 9):
			for dx: int in range(-8, 9):
				c += (map.cells.get(at + Vector3i(dx, dy, 0), []) as Array).size()
	return c

func packed_window(w: Packed, centres: Array[Vector3i]) -> int:
	var c: int = 0
	var cells: PackedInt64Array = w.cell_key
	for at: Vector3i in centres:
		for dy: int in range(-8, 9):
			var low: int = Packed.key_at(at.x - 8, at.y + dy, at.z)
			c += cells.bsearch(low + 16, false) - cells.bsearch(low)
	return c

func threads(jobs: int, job: Callable) -> int:
	var task: int = WorkerThreadPool.add_group_task(func(_k: int) -> void: job.call(), jobs, jobs, true)
	WorkerThreadPool.wait_for_group_task_completion(task)
	return jobs

func _initialize() -> void:
	store = WorldStorePoc.new()
	var before: Array = held("", [])
	var map := MapCatalogue.new()
	var at: int = Time.get_ticks_msec()
	if not map.load_map(HeadlessWorld.require(), Callable(), false):
		print(map.error); quit(1); return
	say("rooms %d, today's parse on one thread %d ms" % [map.rooms.size(), Time.get_ticks_msec() - at])
	before = held("today: rooms, cells and indexes as dictionaries", before)
	at = Time.get_ticks_msec()
	var w: Packed = Packed.pack(map.rooms)
	say("packing in GDScript %d ms (the bake would do it)" % (Time.get_ticks_msec() - at))
	before = held("packed: every room, exit and text", before)
	say("packed bytes %.1f MB, of it texts %.1f MB; %d exits, %d exit shapes, %d texts" % [w.bytes() / 1048576.0, w.text.size() / 1048576.0,
		w.exit_dir.size(), w.shapes.size(), w.text_from.size() - 1])
	store.take(w.columns())
	before = held("C++ copy of the hot columns", before)
	var wrong: int = 0
	var first: String = ""
	for n: int in w.count:
		var made: Dictionary = w.room(n)
		if made != map.rooms[made["room_id"]]:
			wrong += 1
			if first.is_empty(): first = "%s\n%s" % [made, map.rooms[made["room_id"]]]
	say("rooms rebuilt unequal: %d of %d %s" % [wrong, w.count, first.left(1500)])

	var file: String = OS.get_environment("STORE_OUT").path_join("world_columns.bin")
	var out := FileAccess.open_compressed(file, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	out.store_var(w.columns())
	out.close()
	say("on disk %.1f MB (zstd)" % (FileAccess.get_file_as_bytes(file).size() / 1048576.0))
	timed("load|packed file", 1, 5, func() -> int:
		var got := Packed.new()
		got.take(FileAccess.open_compressed(file, FileAccess.READ, FileAccess.COMPRESSION_ZSTD).get_var())
		return got.count)

	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var ids: Array[String] = []
	var ns := PackedInt32Array()
	for k: int in 30000:
		var n: int = rng.randi_range(0, w.count - 1)
		ns.append(n)
		ids.append(str(w.id_of[n]))
	var kind: int = w.terrains.find("CITY")
	var some: Array[String] = ids.slice(0, 5000)
	var some_n: PackedInt32Array = ns.slice(0, 5000)
	timed("fact|dictionaries", 30000, REPS, dict_field.bind(map, ids))
	timed("fact|packed, by text id", 30000, REPS, packed_field_id.bind(w, ids, kind))
	timed("fact|packed, text id, function", 30000, REPS, packed_field_call.bind(w, ids, kind))
	timed("fact|packed, by number", 30000, REPS, packed_field_n.bind(w, ns, kind))
	timed("fact|C++, by text id", 30000, REPS, native_field_id.bind(ids, kind))
	timed("fact|C++, by number", 30000, REPS, native_field_n.bind(ns, kind))
	timed("fact|C++, one call for all", 30000, REPS, func() -> int: return store.count_terrain(ns, kind))
	var marks := PackedByteArray()
	marks.resize(w.count)
	var patch: Dictionary = {}
	for k: int in 500:
		marks[ns[k]] = 1
		patch[ns[k]] = w.terrain[ns[k]]
	timed("fact|packed under 500 edits", 30000, REPS, patched_field.bind(w, ns, kind, marks, patch))
	timed("room|dictionaries", 5000, REPS, dict_gather.bind(map, some))
	timed("room|packed", 5000, REPS, packed_gather.bind(w, some_n))
	timed("room|C++, a call a room", 5000, REPS, native_gather.bind(some_n))
	timed("room|C++, one call for all", 5000, REPS, func() -> int: return store.gather_all(some_n))
	timed("flood 3000|dictionaries", 3000, REPS, dict_flood.bind(map, ids[0], 3000))
	timed("flood 3000|packed", 3000, REPS, packed_flood.bind(w, ns[0], 3000))
	timed("flood 3000|C++", 3000, REPS, func() -> int: return store.flood(ns[0], 3000).size())
	timed("scan all|dictionaries", w.count, REPS, dict_scan.bind(map))
	timed("scan all|packed", w.count, REPS, packed_scan.bind(w, kind))
	timed("scan all|C++", w.count, REPS, func() -> int: return store.scan(kind, 0))
	var centres: Array[Vector3i] = []
	for k: int in 200: centres.append(Vector3i(w.x[ns[k]], w.y[ns[k]], w.z[ns[k]]))
	timed("window 17x17|dictionaries", 200, REPS, dict_window.bind(map, centres))
	timed("window 17x17|packed", 200, REPS, packed_window.bind(w, centres))
	timed("window 17x17|C++", 200, REPS, func() -> int:
		var c: int = 0
		for each: Vector3i in centres: c += store.window(each.x, each.y, each.z, 8).size()
		return c)
	timed("description|dictionaries", 5000, REPS, func() -> int:
		var c: int = 0
		for id: String in some: c += map.field(id, "description", "").length()
		return c)
	var described: int = w.keys.find("description")
	timed("description|packed", 5000, REPS, func() -> int:
		var c: int = 0
		for n: int in some_n: c += w.field_at(n, described).length()
		return c)
	timed("whole old record|rebuilt", 5000, 5, func() -> int:
		for n: int in some_n: w.room(n)
		return 0)
	for jobs: int in [1, 4, 8]:
		timed("%d threads|dictionaries" % jobs, 5000 * jobs, REPS, threads.bind(jobs, dict_gather.bind(map, some)))
		timed("%d threads|packed" % jobs, 5000 * jobs, REPS, threads.bind(jobs, packed_gather.bind(w, some_n)))
	var seed_order: Packed = Packed.pack(map.rooms, false)
	var seed_n := PackedInt32Array()
	for id: String in some: seed_n.append(seed_order.number_of[int(id)])
	timed("order: room|by place", 5000, REPS, packed_gather.bind(w, some_n))
	timed("order: room|as in the seed", 5000, REPS, packed_gather.bind(seed_order, seed_n))
	var other := WorldStorePoc.new()
	other.take(seed_order.columns())
	timed("order: C++ room|by place", 5000, 101, func() -> int: return store.gather_all(some_n))
	timed("order: C++ room|as in the seed", 5000, 101, func() -> int: return other.gather_all(seed_n))
	var raw := FileAccess.open(OS.get_environment("STORE_OUT").path_join("raw.bin"), FileAccess.WRITE)
	for part: PackedByteArray in [w.x.to_byte_array(), w.y.to_byte_array(), w.z.to_byte_array(), w.terrain, w.exit_from.to_byte_array(), w.exit_dir,
			w.exit_bits, w.target_from.to_byte_array(), w.target.to_byte_array(), ns.to_byte_array()]:
		raw.store_32(part.size())
		raw.store_buffer(part)
	raw.close()
	say("done")
	quit(0)
