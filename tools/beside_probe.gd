extends "res://tools/lib/tool_base.gd"

const PASSES: int = 3
const BATCH: int = 1024


func compare(layout: MapLayout, ids: Array[String], sides: MapLayout.Neighbours) -> int:
	var empty: int = 0
	var multi: int = 0
	var hills: int = 0
	var different: int = 0
	for id: String in ids:
		if layout.frame_of(id) != MapLayout.WORLD and TypedRead.arr(layout.ground_record(id), "hb").size() == 4:
			hills += 1
		for side: int in range(4):
			layout.neighbours = null
			var want := layout.beside(id, side)
			layout.neighbours = sides
			var got := layout.beside(id, side)
			if want.is_empty():
				empty += 1
			elif want.size() > 1:
				multi += 1
			if got != want:
				if different < 5:
					print("BESIDE mismatch room=%s side=%d geometry=%s packed=%s" % [id, side, want, got])
				different += 1
	print("BESIDE sides=%d empty=%d multi=%d hill_rooms=%d lifts=%d different=%d" % [ids.size() * 4, empty, multi, hills, layout.lifted.lifts.size(), different])
	print("BESIDE side_strip_arrays_per_sweep geometry=%d packed=0" % [(ids.size() - hills) * 4])
	return different


func sweep(layout: MapLayout, ids: Array[String], exits: bool) -> int:
	var count: int = 0
	if exits:
		for id: String in ids:
			for side: int in range(4):
				if not RectIndex.across(layout, id, side).is_empty():
					count += 1
	else:
		for id: String in ids:
			for side: int in range(4):
				count += layout.beside(id, side).size()
	return count


func batch_bytes(layout: MapLayout, batch: Array[String]) -> int:
	var held: Array[Array] = []
	held.resize(batch.size() * 4)
	held.fill(MapLayout.NOBODY)
	var before: int = OS.get_static_memory_usage()
	var at: int = 0
	for id: String in batch:
		for side: int in range(4):
			held[at] = layout.beside(id, side)
			at += 1
	return OS.get_static_memory_usage() - before


func time_sweeps(layout: MapLayout, ids: Array[String], sides: MapLayout.Neighbours, exits: bool) -> void:
	var label: String = "across" if exits else "all_sides"
	var baseline: Array[int] = []
	var packed: Array[int] = []
	var expected: int = -1
	for pass_no: int in range(PASSES):
		for step: int in range(2):
			var indexed: bool = (pass_no + step) % 2 == 1
			layout.neighbours = sides if indexed else null
			var start: int = Time.get_ticks_usec()
			var count: int = sweep(layout, ids, exits)
			var elapsed: int = Time.get_ticks_usec() - start
			if expected < 0:
				expected = count
			check(count == expected, "geometry and packed sweep counts agree")
			if indexed:
				packed.append(elapsed)
			else:
				baseline.append(elapsed)
	print("BESIDE %s geometry_us=%s packed_us=%s count=%d" % [label, baseline, packed, expected])
	for indexed: bool in [false, true]:
		layout.neighbours = sides if indexed else null
		BuildClock.clear()
		BuildClock.on = true
		sweep(layout, ids, exits)
		BuildClock.on = false
		var calls: int = BuildClock.calls.get(&"layout.beside", 0)
		var total: int = BuildClock.usec.get(&"layout.beside", 0)
		print("BESIDE %s packed=%s layout.beside_calls=%d layout.beside_us=%d" % [label, indexed, calls, total])


func room_facts(map: MapCatalogue, batch: Array[String]) -> Array[Array]:
	var made: Array[Array] = []
	for id: String in batch:
		made.append(BakedRooms.all_side_facts(map, id))
		made.append(BakedRooms.side_facts(map, id, [false, false, false, false]))
	return made


func time_facts(map: MapCatalogue, layout: MapLayout, batch: Array[String], sides: MapLayout.Neighbours) -> void:
	if not BakedRooms.of(map).baked(map):
		check(false, "a room-preparation replay needs the room table")
		return
	layout.neighbours = null
	room_facts(map, batch)
	var start: int = Time.get_ticks_usec()
	var original: Array[Array] = room_facts(map, batch)
	var elapsed: int = Time.get_ticks_usec() - start
	layout.neighbours = sides
	start = Time.get_ticks_usec()
	var packed: Array[Array] = room_facts(map, batch)
	var packed_time: int = Time.get_ticks_usec() - start
	check(original == packed, "the prepared side facts agree for both known and hidden ways")
	print("BESIDE side_facts rooms=%d policies=2 geometry_us=%d packed_us=%d" % [batch.size(), elapsed, packed_time])


func run() -> void:
	var path: String = real_map_path()
	if path.is_empty():
		return
	var map := MapCatalogue.new()
	var why: String = BakedWorld.parse(map, path)
	var folder: String = _World.argument("layout", map.bake_folder)
	var at: int = Time.get_ticks_usec()
	if why.is_empty():
		why = BakedLayout.fill(map, BakedLayout.open(folder), true)
	if not why.is_empty():
		check(false, why)
		end_test()
		return
	var layout: MapLayout = map.layout
	var sides: MapLayout.Neighbours = layout.neighbours
	check(layout.has_neighbours(), "the packed room order matches the loaded table")
	print("BESIDE load_layout_us=%d columns_bytes=%d" % [Time.get_ticks_usec() - at, (sides.starts.size() + sides.rooms.size()) * 4])
	var ids: Array[String] = map.room_table.ids()
	check(compare(layout, ids, sides) == 0, "every packed side agrees with final geometry in order")
	var batch: Array[String] = ids.slice(0, BATCH)
	for indexed: bool in [false, true]:
		layout.neighbours = sides if indexed else null
		batch_bytes(layout, batch)
		print("BESIDE packed=%s held_results=%d held_result_bytes=%d" % [indexed, batch.size() * 4, batch_bytes(layout, batch)])
	time_sweeps(layout, ids, sides, false)
	time_sweeps(layout, ids, sides, true)
	time_facts(map, layout, batch, sides)
	print("BESIDE checks=%d failures=%d" % [checks_run, _failures.size()])
	end_test()
