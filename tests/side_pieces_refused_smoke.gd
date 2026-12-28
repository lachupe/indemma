# tier: fast
extends "res://tests/test_support.gd"

#   ./run.sh --headless --script tests/side_pieces_refused_smoke.gd

const LOOKUPS: int = 6

class Refusals extends Logger:
	var said: int = 0

	func _log_error(_function: String, _file: String, _line: int, code: String, rationale: String,
			_editor_notify: bool, _error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if "SidePieces: " in code or "SidePieces: " in rationale:
			said += 1

var failed: bool = false
var refusals := Refusals.new()

func _initialize() -> void:
	call_deferred("run")

func write_pieces(folder: String, header: Dictionary) -> void:
	var head: PackedByteArray = JSON.stringify(header).to_utf8_buffer()
	var raw: PackedByteArray = "SIDP".to_ascii_buffer()
	raw.resize(8)
	raw.encode_u32(4, head.size())
	raw.append_array(head)
	var packed: PackedByteArray = "D".to_ascii_buffer()
	packed.append_array(raw.compress(FileAccess.COMPRESSION_DEFLATE))
	var file := FileAccess.open(folder.path_join(SidePieces.FILE), FileAccess.WRITE)
	file.store_buffer(packed)
	file.close()

func expect(ways: BakedEdges, found: int, reads: int, said: int, when: String) -> void:
	var said_before: int = refusals.said
	var before: Object = ways.bake_pieces
	var made: Dictionary = {}
	var got: int = 0
	for i: int in range(LOOKUPS):
		if SidePieces.of(ways) != null:
			got += 1
		if ways.bake_pieces != null and ways.bake_pieces != before:
			made[ways.bake_pieces.get_instance_id()] = true
	check_eq(got, found, "%s: lookups that find a table" % when)
	check_eq(made.size(), reads, "%s: tables made by reading the file" % when)
	check_eq(refusals.said - said_before, said, "%s: times the refusal is said" % when)

func run() -> void:
	var folder: String = ProjectSettings.globalize_path(test_path("side_pieces_refused_smoke"))
	DirAccess.make_dir_recursive_absolute(folder)
	var good: Dictionary = {"schema": SidePieces.SCHEMA, "inside_only": {}, "wall_cover": {}, "count": 0, "tiles": [],
		"side_index": {"flags": [], "shell": [], "role_flags": [], "walls": [], "tile_edges": []}}
	var old: Dictionary = good.duplicate()
	old["schema"] = SidePieces.SCHEMA - 1
	write_pieces(folder, old)
	var map := made_up_catalogue({})
	map.bake_folder = folder
	var ways := BakedEdges.new()
	ways.attach(map)
	OS.add_logger(refusals)
	expect(ways, 0, 1, 1, "a refused file")
	ways.take(null)
	expect(ways, 0, 1, 1, "the same file after the world changed")
	old["padding"] = "a file of another length"
	write_pieces(folder, old)
	expect(ways, 0, 1, 1, "another refused file in its place")
	var untabled: Dictionary = good.duplicate()
	untabled.erase("wall_cover")
	write_pieces(folder, untabled)
	expect(ways, 0, 1, 1, "a file without the wall table")
	write_pieces(folder, good)
	expect(ways, LOOKUPS, 1, 0, "a good file in its place")
	OS.remove_logger(refusals)
	end_test(1 if failed else 0)
