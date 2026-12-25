# tier: map
extends "res://tests/test_support.gd"

const BATCH: int = 128
var map: MapCatalogue = null
var overlay: MapOverlay = null
var buildings := BuildingIndex.new()
var ids: Array[String] = []

func run() -> void:
	var loaded: BakedMapLoad.Loaded = open_baked_map(real_map_path())
	map = loaded.catalogue
	overlay = loaded.overlay
	buildings.configure(map, HouseKitCrown.wall_plans(map), SideKitDraw.site_facts)
	for id: String in map.room_table.ids():
		if map.drawn(id):
			ids.append(id)
	print("PROBE rooms %d, processors %d, load %.1f" % [ids.size(), OS.get_processor_count(), machine_load()])
	var walls := WallColumns.new()
	walls.lay_out(ids)
	var made: Array[RoomWalls] = []
	turn(300)
	var one_frame: int = Time.get_ticks_usec()
	turn(300)
	print("PROBE frame work alone: %d ms" % [(Time.get_ticks_usec() - one_frame) / 1000])
	var began: int = Time.get_ticks_usec()
	for id: String in ids:
		made.append(ShellFacts.of(map, overlay, id, buildings))
	print("PROBE serial: %d ms" % [(Time.get_ticks_usec() - began) / 1000])
	var keeping: int = Time.get_ticks_usec()
	for k: int in ids.size():
		walls.keep(ids[k], made[k])
	print("PROBE WallColumns.keep of all: %d ms, %d sides, %d floors, %d owns" % [(Time.get_ticks_usec() - keeping) / 1000,
		walls._sides.held.size(), walls._floors.held.size(), walls._owns.held.size()])
	var form: Dictionary = {"ids": walls._ids, "side_at": walls._side_at, "toward": walls._toward, "deck_ways": walls._deck_ways,
		"floor_at": walls._floor_at, "own_at": walls._own_at, "sides": walls._sides.held, "floors": walls._floors.held, "owns": walls._owns.held}
	var raw: PackedByteArray = var_to_bytes(form)
	var squeezed: PackedByteArray = raw.compress(FileAccess.COMPRESSION_ZSTD)
	var reading: int = Time.get_ticks_usec()
	var back: Dictionary = bytes_to_var(squeezed.decompress(raw.size(), FileAccess.COMPRESSION_ZSTD))
	print("PROBE finished table: %d bytes, %d packed, read back in %.1f ms, %d sides" % [raw.size(), squeezed.size(),
		(Time.get_ticks_usec() - reading) / 1000.0, (back["sides"] as Array).size()])
	for again: int in 2:
		for tasks: int in [2, 4, 6, 8, 11, -1]:
			for size: int in [128, 1024]:
				framed(tasks, size)
	end_test(0)

func framed(tasks: int, size: int) -> void:
	var began: int = Time.get_ticks_usec()
	var frames: int = 0
	var longest: int = 0
	var next: int = 0
	var groups: Array[int] = []
	while next < ids.size() or not groups.is_empty():
		var at: int = Time.get_ticks_usec()
		if not groups.is_empty() and WorkerThreadPool.is_group_task_completed(groups[0]):
			WorkerThreadPool.wait_for_group_task_completion(groups.pop_front())
		while groups.size() < 2 and next < ids.size():
			var from: int = next
			next += size
			groups.append(WorkerThreadPool.add_group_task(func(k: int) -> void: one(from + k), mini(size, ids.size() - from), tasks, true, "probe"))
		turn(300)
		longest = maxi(longest, Time.get_ticks_usec() - at)
		frames += 1
	print("PROBE framed, %d workers, batches of %d: %d ms, %d frames of %d ms, longest %d ms, load %.0f" % [tasks, size,
		(Time.get_ticks_usec() - began) / 1000, frames, (Time.get_ticks_usec() - began) / 1000 / frames, longest / 1000, machine_load()])

func turn(times_over: int) -> void:
	var sample: Dictionary = {"a": [1, 2, 3], "b": "word"}
	for k: int in times_over * 100:
		var got: Array = sample["a"]
		sample["c"] = str(got[k % 3])

func parts() -> void:
	var began: int = Time.get_ticks_usec()
	for id: String in ids:
		overlay.resolve(map, id)
	print("PROBE looks copied (resolve) of all: %d ms" % [(Time.get_ticks_usec() - began) / 1000])
	began = Time.get_ticks_usec()
	for id: String in ids:
		overlay.looks.call(id)
	print("PROBE looks read, not copied, of all: %d ms" % [(Time.get_ticks_usec() - began) / 1000])
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(map)
	began = Time.get_ticks_usec()
	for id: String in ids:
		KnownWays.side_facts(map, id, policy)
	print("PROBE known ways of all: %d ms" % [(Time.get_ticks_usec() - began) / 1000])
	began = Time.get_ticks_usec()
	for id: String in ids:
		RoomMaterials.floor_look(map, overlay, id)
		RoomMaterials.own_wear(map, overlay, id, "", false)
	print("PROBE floor and own wear of all: %d ms" % [(Time.get_ticks_usec() - began) / 1000])

func times(name: String) -> void:
	for tasks: int in [1, 2, 4, 8, 16, -1]:
		if tasks > OS.get_processor_count():
			continue
		var began: int = Time.get_ticks_usec()
		var group: int = WorkerThreadPool.add_group_task(one, ids.size(), tasks, true, "probe")
		var turns: int = pace(group)
		WorkerThreadPool.wait_for_group_task_completion(group)
		print("PROBE %s, %d workers: %d ms, main thread %d turns a ms" % [name, tasks, (Time.get_ticks_usec() - began) / 1000, turns])
	var begun: int = Time.get_ticks_usec()
	var worst: int = 0
	for from: int in range(0, ids.size(), BATCH):
		var at: int = Time.get_ticks_usec()
		var group: int = WorkerThreadPool.add_group_task(func(k: int) -> void: one(from + k), mini(BATCH, ids.size() - from), -1, true, "probe")
		WorkerThreadPool.wait_for_group_task_completion(group)
		worst = maxi(worst, Time.get_ticks_usec() - at)
	print("PROBE %s, batches of %d, all workers: %d ms, %d batches, longest %d ms" % [name, BATCH, (Time.get_ticks_usec() - begun) / 1000,
		ceili(ids.size() / float(BATCH)), worst / 1000])

func one(k: int) -> void:
	ShellFacts.of(map, overlay, ids[k], buildings)

func pace(group: int) -> int:
	var began: int = Time.get_ticks_usec()
	var turns: int = 0
	var sample: Dictionary = {"a": [1, 2, 3], "b": "word"}
	while Time.get_ticks_usec() - began < 300000 if group < 0 else not WorkerThreadPool.is_group_task_completed(group):
		for k: int in 100:
			var got: Array = sample["a"]
			sample["c"] = str(got[k % 3])
		turns += 1
	return int(turns * 100000.0 / maxi(1, Time.get_ticks_usec() - began))

func zero() -> void:
	for rows: WorldRows in WorldRows.opened:
		for table: WorldRows.Table in rows._tables.values():
			table.asks = 0
			table.decodes = 0
			table.decode_usec = 0
			table.seen = {}

func tell() -> void:
	for rows: WorldRows in WorldRows.opened:
		for name: String in rows._tables:
			var table: WorldRows.Table = rows._tables[name]
			if table.asks > 0:
				print("PROBE   %s %s: %d asks, %d decodes of %d different rows (table %d), kept %d, %d ms decoding, packed %s" % [rows.path.get_file(), name,
					table.asks, table.decodes, table.seen.size(), rows.count(name), table.bound, table.decode_usec / 1000, table.deflated])
