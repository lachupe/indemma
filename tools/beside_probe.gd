extends "res://tools/lib/tool_base.gd"

const PASSES: int = 3
const BATCH: int = 1024


class Sides:
	var starts: PackedInt32Array = [0]
	var neighbours: PackedInt32Array = []

	func valid(count: int) -> bool:
		if starts.size() != count * 4 + 1 or starts[0] != 0 or starts[-1] != neighbours.size():
			return false
		for at: int in range(1, starts.size()):
			if starts[at] < starts[at - 1]:
				return false
		for row: int in neighbours:
			if row < 0 or row >= count:
				return false
		return true

	func get_side(table: RoomTable, row: int, side: int) -> Array[String]:
		var at: int = row * 4 + side
		var found: Array[String] = []
		for slot: int in range(starts[at], starts[at + 1]):
			found.append(table.id_at(neighbours[slot]))
		return found


class Trial extends MapLayout:
	var columns: Sides
	var frozen_table: RoomTable
	var table_revision: int
	var layout_version: int
	var places_version: int
	var hits: int = 0

	func thaw() -> void:
		columns = null
		frozen_table = null

	func freeze(sides: Sides) -> void:
		if frames.frame_of.is_empty() and places.local.is_empty() and rects.sizes.is_empty() and rects.centres.is_empty():
			thaw()
			return
		frozen_table = room_table
		table_revision = room_table.revision
		layout_version = version
		places_version = places.version
		columns = sides

	func geometry(id: String, side: int) -> Array:
		return super._beside_body(id, side)

	func _beside_body(id: String, side: int) -> Array:
		if columns != null and layout_version == version and places_version == places.version and frozen_table == room_table and table_revision == room_table.revision:
			var row: int = room_table.number_of(id)
			if row >= 0 and side >= 0 and side < 4:
				hits += 1
				return columns.get_side(room_table, row, side)
		return super._beside_body(id, side)


func from_geometry(layout: Trial) -> Sides:
	var sides := Sides.new()
	for id: String in layout.room_table.ids():
		for side: int in range(4):
			for other: String in layout.geometry(id, side):
				sides.neighbours.append(layout.room_table.number_of(other))
			sides.starts.append(sides.neighbours.size())
	return sides


func fixtures() -> void:
	var map := MapCatalogue.new()
	var table: RoomTable = map.room_table
	table.add({"room_id": "hall", "map_position_enu": [0, 0, 0]})
	for id: String in ["z", "a", "raised"]:
		table.add({"room_id": id, "map_position_enu": [1, 0, 0]})
	table.add({"room_id": "hill", "map_position_enu": [3, 0, 0]})
	var layout := Trial.new(map)
	layout.freeze(from_geometry(layout))
	check(is_same(layout.beside("hall", 2), table.rooms_at(Vector3i(1, 0, 0))), "seed cells keep their original array")
	layout.rects.sizes["z"] = Vector2(1.0, 0.5)
	layout.rects.sizes["a"] = Vector2(1.0, 0.5)
	layout.rects.centres["z"] = Vector2(1.0, -0.25)
	layout.rects.centres["a"] = Vector2(1.0, 0.25)
	layout.lifted.lifts["raised"] = Grid.LEVEL_HEIGHT
	layout.frames.frame_of["hill"] = &"local"
	layout.take_grounds({"hill": {"hb": [["a", "z"], [], [], []]}})
	var sides: Sides = from_geometry(layout)
	layout.freeze(sides)
	check(layout.beside("hall", 2) == ["z", "a"], "fractional neighbours keep encounter order and exclude the upper lift")
	check(layout.beside("hill", 0) == ["a", "z"] and layout.beside("a", 2).is_empty(), "a hill can override one side without a reverse")
	layout.beside("hill", 0).clear()
	layout.beside("hall", 0).append("a")
	check(layout.beside("hill", 0) == ["a", "z"] and layout.beside("hall", 0).is_empty(), "callers own both empty and populated results")
	check(layout.hits == 7, "the frozen fixture read the columns")
	layout.thaw()
	layout.take_grounds({"hill": {"hb": [[], [], [], []]}})
	check(layout.beside("hill", 0).is_empty(), "a mutable layout reads the new override before its version changes")
	layout.freeze(from_geometry(layout))
	layout.lifted.lifts.clear()
	layout.version += 1
	check(layout.beside("hall", 2) == ["z", "a", "raised"], "a layout revision reads changed lifts")
	layout.freeze(from_geometry(layout))
	layout.rects.centres["a"] = Vector2(5.0, 0.25)
	layout.places.version += 1
	check(layout.beside("hall", 2) == ["z", "raised"], "a placement revision reads changed rectangles")
	layout.freeze(from_geometry(layout))
	table.add({"room_id": "new", "map_position_enu": [-1, 0, 0]})
	check(layout.beside("hall", 0) == ["new"], "a room revision reads new cells")


func read_sides(path: String, table: RoomTable) -> Sides:
	var rows: WorldRows = WorldRows.read(path, "python3 -m tools.beside_rows")
	if not rows.error.is_empty():
		check(false, rows.error)
		return null
	var ids: PackedStringArray = rows.head("ids")
	if ids != PackedStringArray(table.ids()):
		check(false, "trial and RoomTable must use identical row order")
		return null
	var sides := Sides.new()
	sides.starts = rows.head("starts")
	sides.neighbours = rows.head("neighbours")
	if not sides.valid(table.size()):
		check(false, "invalid side ranges or room numbers")
		return null
	return sides


func compare(layout: Trial, ids: Array[String], source: String) -> int:
	var empty: int = 0
	var multi: int = 0
	var hills: int = 0
	var different: int = 0
	var hits: int = layout.hits
	for id: String in ids:
		if layout.frame_of(id) != MapLayout.WORLD and TypedRead.arr(layout.ground_record(id), "hb").size() == 4:
			hills += 1
		for side: int in range(4):
			var want := layout.geometry(id, side)
			var got := layout.beside(id, side)
			if want.is_empty():
				empty += 1
			elif want.size() > 1:
				multi += 1
			if got != want:
				if different < 5:
					print("BESIDE mismatch room=%s side=%d geometry=%s packed=%s" % [id, side, want, got])
				different += 1
	check(layout.hits - hits == ids.size() * 4, "every side used the packed path")
	print("BESIDE %s sides=%d empty=%d multi=%d hill_rooms=%d lifts=%d different=%d" % [source, ids.size() * 4, empty, multi, hills, layout.lifted.lifts.size(), different])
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


func time_sweeps(layout: Trial, ids: Array[String], sides: Sides, exits: bool) -> void:
	var label: String = "across" if exits else "all_sides"
	var baseline: Array[int] = []
	var packed: Array[int] = []
	var expected: int = -1
	for pass_no: int in range(PASSES):
		for step: int in range(2):
			var indexed: bool = (pass_no + step) % 2 == 1
			layout.columns = sides if indexed else null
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
		layout.columns = sides if indexed else null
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


func time_facts(map: MapCatalogue, layout: Trial, batch: Array[String], sides: Sides) -> void:
	if not BakedRooms.of(map).baked(map):
		check(false, "a room-preparation replay needs the room table")
		return
	layout.columns = null
	room_facts(map, batch)
	var start: int = Time.get_ticks_usec()
	var original: Array[Array] = room_facts(map, batch)
	var elapsed: int = Time.get_ticks_usec() - start
	layout.columns = sides
	start = Time.get_ticks_usec()
	var packed: Array[Array] = room_facts(map, batch)
	var packed_time: int = Time.get_ticks_usec() - start
	check(original == packed, "the prepared side facts agree for both known and hidden ways")
	print("BESIDE side_facts rooms=%d policies=2 geometry_us=%d packed_us=%d" % [batch.size(), elapsed, packed_time])


func run() -> void:
	fixtures()
	var path: String = real_map_path()
	if path.is_empty():
		return
	var map := MapCatalogue.new()
	var why: String = BakedWorld.parse(map, path)
	var layout := Trial.new(map)
	map.layout = layout
	if why.is_empty():
		why = BakedLayout.fill(map, BakedLayout.open(map.bake_folder))
	if not why.is_empty():
		check(false, why)
		end_test()
		return
	var ids: Array[String] = map.room_table.ids()
	var before: int = OS.get_static_memory_usage()
	var at: int = Time.get_ticks_usec()
	var sides: Sides = read_sides(_World.argument("rows"), map.room_table)
	if sides == null:
		end_test()
		return
	layout.freeze(sides)
	print("BESIDE trial_read_validate_us=%d retained_bytes=%d" % [Time.get_ticks_usec() - at, OS.get_static_memory_usage() - before])
	if compare(layout, ids, "layout_room") != 0:
		check(false, "layout_room differs from final geometry, measuring a fresh geometry index separately")
		at = Time.get_ticks_usec()
		sides = from_geometry(layout)
		print("BESIDE geometry_pack_us=%d columns_bytes=%d" % [Time.get_ticks_usec() - at, (sides.starts.size() + sides.neighbours.size()) * 4])
		layout.freeze(sides)
		check(compare(layout, ids, "geometry") == 0, "fresh index matches final geometry")
	var batch: Array[String] = ids.slice(0, BATCH)
	for indexed: bool in [false, true]:
		layout.columns = sides if indexed else null
		batch_bytes(layout, batch)
		print("BESIDE packed=%s held_results=%d held_result_bytes=%d" % [indexed, batch.size() * 4, batch_bytes(layout, batch)])
	time_sweeps(layout, ids, sides, false)
	time_sweeps(layout, ids, sides, true)
	time_facts(map, layout, batch, sides)
	print("BESIDE checks=%d failures=%d" % [checks_run, _failures.size()])
	end_test()
