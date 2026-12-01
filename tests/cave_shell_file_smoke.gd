# tier: fast
extends "res://tests/test_support.gd"

# CaveShellFile (src/shared/map/cave_shell_file.gd), without a map (FIX.657): a section is read from the file its header came from, even
# after another file is renamed over the name (a landing or a store pull while the game runs), and a section or record that does not fit
# its bounds is left out with a reason, never read out of bounds (no engine or script error).
#
#   ./run.sh --headless --script tests/cave_shell_file_smoke.gd

var failed: bool = false

## Counts every error the engine logs (an out-of-bounds decode is an ERROR, not a SCRIPT ERROR) and the warnings that say why.
class Errors:
	extends Logger
	var lock := Mutex.new()
	var errors: int = 0
	var reasons: PackedStringArray = []

	func _log_error(_function: String, _file: String, _line: int, code: String, rationale: String, _editor_notify: bool, error_type: int,
			_backtraces: Array[ScriptBacktrace]) -> void:
		lock.lock()
		if error_type == ERROR_TYPE_WARNING:
			reasons.append(rationale if not rationale.is_empty() else code)
		else:
			errors += 1
		lock.unlock()

## One batch of a triangle (pack_tile()'s layout): `points` points, the indices given, steps from the one before.
static func batch(points: int, index: Array[int]) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(21)
	out[0] = 1
	out.encode_u32(1, points)
	out.encode_u32(5, index.size())
	var body := PackedByteArray()
	body.resize(points * 11)
	for k: int in range(points):
		body[k] = 1   # x steps
	out.append_array(body)
	var low := PackedByteArray()
	var high := PackedByteArray()
	var before: int = 0
	for i: int in index:
		var step: int = (i - before) & 0xFFFF
		low.append(step & 0xFF)
		high.append(step >> 8)
		before = i
	out.append_array(low)
	out.append_array(high)
	return out

## A shell file of one frame with one tile `raw` (packed whole) and one fields block `fields`.
static func shell_file(raw: PackedByteArray, fields: PackedByteArray) -> PackedByteArray:
	var tile: PackedByteArray = raw.compress(FileAccess.COMPRESSION_ZSTD)
	var block: PackedByteArray = fields.compress(FileAccess.COMPRESSION_ZSTD)
	var header: Dictionary = {"tile": 128.0, "formations": [], "frames": {"space:a": {"rock": "6a6058", "rooms": ["7"], "halls": {}, "doors": {},
		"ways": {"7": {"up": {"at": [2.4, 4.2], "facing": 270.0, "way": "stairs", "size": [1.8, 3.4], "opening": [2.4, 4.2], "hidden": false},
			"down": {"at": [-4.2, 4.2], "facing": 90.0, "way": "ladder", "size": [1.4, 1.3], "opening": [-4.2, 4.0], "hidden": true}}},
		"storeys": {"0": {"0,0": [0, tile.size(), raw.size()]}}, "formations": {}, "secrets": {}, "fields": [tile.size(), block.size(), fields.size()]}}}
	var text: PackedByteArray = JSON.stringify(header).to_utf8_buffer()
	var out: PackedByteArray = "CSH5".to_ascii_buffer()
	var length := PackedByteArray()
	length.resize(4)
	length.encode_u32(0, text.size())
	out.append_array(length)
	out.append_array(text)
	out.append_array(tile)
	out.append_array(block)
	return out

## A fields block of one room `id`, `columns` by `rows`.
static func fields_of(id: int, columns: int, rows: int) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(4 + 16)
	out.encode_u32(0, 1)
	out.encode_u32(4, id)
	out.encode_u16(8, columns)
	out.encode_u16(10, rows)
	var cells := PackedByteArray()
	cells.resize(columns * rows * 3 + 2)
	out.append_array(cells)
	return out

static func write(path: String, data: PackedByteArray) -> void:
	var handle: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	handle.store_buffer(data)
	handle.close()

func run() -> void:
	var errors := Errors.new()
	OS.add_logger(errors)
	var folder: String = ProjectSettings.globalize_path(test_path("cave_shell_file"))
	DirAccess.make_dir_recursive_absolute(folder)
	var path: String = folder.path_join("cave_shell.bin")
	write(path, shell_file(batch(3, [0, 1, 2]), fields_of(7, 3, 3)))
	var file: CaveShellFile = CaveShellFile.read(path)
	var row: Array = file.frames["space:a"]["storeys"]["0"]["0,0"]
	check(file.owns("7"), "the header names its room")
	check_eq((file.batches_of(row) as Array).size(), 1, "a whole tile reads as its one batch")
	check(file.field_of("7") != null, "a 3 by 3 room map reads")
	check_eq(file.look_of("space:a"), "6a6058", "a frame with no stone is drawn as the land's rock (B9)")
	file.frames["space:a"]["stone"] = "ice"
	check_eq(file.look_of("space:a"), "6a6058|ice", "a frame's stone rides on its look, the key its materials are made by")
	check_eq(CaveShellDraw.stone_of(file.look_of("space:a")), "ice", "and is read back off it")
	check_eq(CaveShellDraw.colour_of(file.look_of("space:a")), Color.html("6a6058"), "with its colour")
	check_eq(CaveShellDraw.stone_of("6a6058"), "", "a look with no stone has none")
	file.frames["space:a"].erase("stone")

	# The bake's spot of a way (B10c): read whole, {} where the header has none or a record is short.
	var spot: Dictionary = file.way_spot("7", "up")
	check(spot.get("way") == "stairs" and is_equal_approx(float(spot["facing"]), 270.0) and (spot["at"] as Array).size() == 2 and (spot["size"] as Array).size() == 2,
		"a way's record reads as the layout's anchor fields: %s" % [spot])
	check(file.way_spot("7", "down").get("way") == "ladder" and file.way_hidden("7", "down") and not file.way_hidden("7", "up"), "a hidden way says so")
	check(file.way_spot("8", "up").is_empty() and file.way_spot("7", "sideways").is_empty() and not file.way_hidden("8", "up"), "no record: nothing")
	check(RoomLayout.baked({"placed_by": "bake"}) and not RoomLayout.baked({"placed_by": "toward"}) and not RoomLayout.baked({}), "a baked anchor is told by placed_by")

	# Another bake renamed over the name, as store_check.put() and the cave step do: the open file is still the one its header names.
	var other: String = folder.path_join("cave_shell.bin.part")
	var newer := PackedByteArray()
	newer.resize(4096)
	write(other, newer)
	DirAccess.rename_absolute(other, path)
	check_eq((file.batches_of(row) as Array).size(), 1, "after a new file is renamed over the name, the tile still reads from the file its header came from")
	check(file.field_of("7") != null, "and so does a room's map")

	# What does not fit is left out with a reason: a section unpacking short, a batch past its end, an index past its points, a field too small.
	var broken: Array = [
		["a batch running past its end", batch(3, [0, 1, 2]).slice(0, 30), fields_of(7, 3, 3)],
		["an index past its points", batch(3, [0, 1, 5]), fields_of(7, 3, 3)],
		["a room map of one column", batch(3, [0, 1, 2]), fields_of(7, 1, 3)],
		["a fields block cut short", batch(3, [0, 1, 2]), fields_of(7, 3, 3).slice(0, 12)],
	]
	for case: Array in broken:
		var named: String = folder.path_join("broken.bin")
		write(named, shell_file(case[1], case[2]))
		var bad: CaveShellFile = CaveShellFile.read(named)
		var tile_row: Array = bad.frames["space:a"]["storeys"]["0"]["0,0"]
		var said: int = errors.reasons.size()
		bad.batches_of(tile_row)
		bad.field_of("7")
		check(errors.reasons.size() > said, "%s: a warning says why" % case[0])
	var wrong: Array = [row[0], row[1], int(row[2]) + 5]
	var said_before: int = errors.reasons.size()
	check((file.batches_of(wrong) as Array).is_empty() and errors.reasons.size() > said_before, "a section that unpacks to another size than its header says is left out, with a reason")
	check_eq((file.batches_of([1 << 30, 10, 10]) as Array).size(), 0, "a section past the file's end is left out")
	check_eq(errors.errors, 0, "no engine or script error on any of it (no read out of bounds): %s" % [errors.reasons])
	OS.remove_logger(errors)
	end_test(1 if failed else 0)
