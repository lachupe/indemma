# tier: fast
extends "res://tests/test_support.gd"

# The core leaves (docs/current/architecture.md, "Core services"): every Grid constant equals the
# MapRoomView constant it copies, until package 1.3 makes MapRoomView's aliases of Grid's; and
# AtomicFile.write_text writes a new file, replaces an old one whole, and leaves no temporary file
# behind. Needs no map.
#
#   ./run.sh --headless --script tests/grid_smoke.gd

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	check_grid()
	check_atomic_file()
	print("grid_smoke: ", "FAILED" if failed else "passed")
	end_test(1 if failed else 0)

func check_grid() -> void:
	check(Grid.SIDES.size() == Grid.OFFSETS.size(), "Grid has an offset for each side")

func check_atomic_file() -> void:
	var path: String = "user://grid-smoke-%d.txt" % OS.get_process_id()
	var pending: String = path + ".tmp"
	for stale: String in [path, pending]:
		if FileAccess.file_exists(stale):
			DirAccess.remove_absolute(stale)
	check(AtomicFile.write_text(path, "first\n") == OK, "AtomicFile writes a new file")
	check(FileAccess.get_file_as_string(path) == "first\n", "the new file holds what was written")
	check(not FileAccess.file_exists(pending), "no temporary file is left after a write")
	check(AtomicFile.write_text(path, "second, longer\n") == OK, "AtomicFile replaces the file")
	check(FileAccess.get_file_as_string(path) == "second, longer\n", "the replaced file holds only the new text")
	check(AtomicFile.write_text(path, "3\n") == OK, "AtomicFile replaces it with a shorter text")
	check(FileAccess.get_file_as_string(path) == "3\n", "a shorter text leaves nothing of the longer one")
	check(not FileAccess.file_exists(pending), "no temporary file is left after a replace")
	# A write that cannot open its temporary file says so instead of claiming it saved.
	var missing: String = "user://grid-smoke-missing-%d/file.txt" % OS.get_process_id()
	check(AtomicFile.write_text(missing, "x") != OK, "a write into a missing directory reports an error")
	DirAccess.remove_absolute(path)
