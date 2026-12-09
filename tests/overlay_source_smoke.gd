# tier: fast
extends "res://tests/test_support.gd"

# No test reads the user's live overlay (data/world_overlay.json). The user's decision of 2026-10-01: the map tests
# run against the layers that ship with the project (data/overlays/*.json), with a committed fixture under
# tests/fixtures/ over them where a test needs a hand's entries. The live file changes as the user edits the map, so
# a number frozen against it drifts and a test fails with no change in the code.
#
# Three things keep it so:
#   - MapSource.OVERLAY is "" (the shipped layers alone) and MapSource.layers() refuses the live file (checked here);
#   - test_support fails a test whose explorer holds an overlay read from the live file (checked here, on a made-up
#     holder: _live_overlay_held());
#   - this test reads every file under tests/ and every tool a test loads, and fails where a line of code names the
#     live file, by its path or by a constant that holds it (GAME_OVERLAY), beyond ALLOWED below. A comment may name
#     it. A test that has to name it for a reason of its own gets a line in ALLOWED with the reason, never a silent
#     exception.
# It also fails a line of a test that writes an overlay under res://: a test writes to user://.
#
#   ./run.sh --headless --script tests/overlay_source_smoke.gd      (no map)

const MapSource = preload("res://tests/map_source.gd")

## What names the live overlay in code: its file name (every spelling of its path ends in it) and the constants that
## hold it (OverlaySchema.GAME_OVERLAY, GeoTool.DEFAULT_OVERLAY).
const NAMES: Array[String] = ["world_overlay.json", "GAME_OVERLAY", "DEFAULT_OVERLAY", "user_overlay("]

## The files that may name it, each with how many code lines do and why. The count is exact: one more fails, one
## fewer fails too, so that the line here is lowered with it.
const ALLOWED: Dictionary[String, int] = {
	# What is_live() compares with (OverlaySchema.GAME_OVERLAY, the one definition).
	"res://tests/map_source.gd": 1,
	# The guard's own copy of the path (LIVE_OVERLAY), so that the base of every test loads no other script.
	"res://tests/test_support.gd": 1,
	# NAMES above, and guard()'s spellings of the path, which is_live() is asked about and nothing opens.
	"res://tests/overlay_source_smoke.gd": 4,
	# The studio must never write the game's overlay: the test takes the file's md5 before and after (its bytes,
	# whatever they are, never read as an overlay) and sets the path to see the studio turn it back.
	"res://tests/demo_studio_smoke.gd": 3,
	# The tool's own default for a user at the command line: the overlay the explorer last opened, else the game's.
	# The tests give it their layers (load_world(), --overlay=tests/fixtures/...).
	"res://tools/geo_tool.gd": 5,
	# The probe's own run() measures the land as the user has it (begin_load with the game's overlay);
	# ground_audit_smoke preloads it for its measuring functions only and never calls run().
	"res://tools/terrain_faults_probe.gd": 1,
}

## A call that writes an overlay, on a line that also names a res:// path.
const WRITES: Array[String] = ["write_text(", "save_file(", "save_overlay("]

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	source()
	guard()
	scan()
	fixtures()
	print("overlay_source_smoke: %s" % ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

## What the tests load.
func source() -> void:
	var shipped: Array[String] = []
	shipped.assign(MapOverlay.DEFAULTS)
	check(MapSource.OVERLAY == "", "The tests' overlay is none: the shipped layers alone (%s)" % MapSource.OVERLAY)
	check(OverlayMerge.stack(MapSource.OVERLAY) == shipped, "which the game's own stack lays as the shipped layers")
	check(MapSource.stack([MapSource.OVERLAY]) == shipped, "and so does the tools' stack, which leaves an empty path out")
	check(MapSource.layers() == shipped, "layers() is the shipped layers")
	var fixture: String = MapSource.fixture("hobbiton_hand")
	check(fixture == "res://data/fixtures/hobbiton_hand.json" and FileAccess.file_exists(fixture), "A fixture is a file under tests/fixtures or data/fixtures: " + fixture)
	check(MapSource.layers(fixture) == shipped + [fixture], "layers(fixture) lays it over the shipped layers, last")
	for layer: String in shipped:
		check(not MapSource.is_live(layer), "A shipped layer is not the live overlay: " + layer)

## What is refused. is_live() knows the file by every spelling of its path.
func guard() -> void:
	var live: String = OverlaySchema.GAME_OVERLAY
	for spelling: String in [live, live.trim_prefix("res://"), "./" + live.trim_prefix("res://"), ProjectSettings.globalize_path(live),
			"res://data/../data/" + live.get_file()]:
		check(MapSource.is_live(spelling), "is_live() knows the live overlay as " + spelling)
	for other: String in ["", "user://overlay.json", "res://data/fixtures/hobbiton_hand.json", "/tmp/world_overlay.json",
			"user://world_overlay.json"]:
		check(not MapSource.is_live(other), "and not '%s'" % other)
	check(LIVE_OVERLAY == live, "test_support's copy of the path is MapSource's")
	# test_support's own check, on a holder as the explorer is one: a node whose `overlay` has `sources`.
	var holder := Holder.new()
	holder.overlay = MapOverlay.new()
	root.add_child(holder)
	check(_live_overlay_held().is_empty(), "An overlay read from nothing is not the live one")
	holder.overlay.sources = MapSource.layers(MapSource.fixture("hobbiton_hand"))
	check(_live_overlay_held().is_empty(), "nor the shipped layers under a fixture")
	holder.overlay.sources = OverlayMerge.stack(live)
	check(not _live_overlay_held().is_empty(), "An explorer whose overlay was read from the live file is found: " + _live_overlay_held())
	holder.overlay.sources = [ProjectSettings.globalize_path(live)]
	check(not _live_overlay_held().is_empty(), "by its absolute path too")
	root.remove_child(holder)
	holder.free()
	check(_live_overlay_held().is_empty(), "and nothing is found once it is gone")

class Holder extends Node:
	var overlay: MapOverlay

## Every script under tests/, and every tool a test names, line by line.
func scan() -> void:
	var files: Array[String] = []
	var tools: Array[String] = []
	var named := RegEx.create_from_string("res://tools/\\w+\\.gd")
	for file: String in DirAccess.get_files_at("res://tests"):
		if file.get_extension() in ["gd", "sh", "py"]:
			files.append("res://tests/" + file)
	check(files.size() > 100, "The tests are read: %d files" % files.size())
	for path: String in files:
		for found: RegExMatch in named.search_all(FileAccess.get_file_as_string(path)):
			if not tools.has(found.get_string()) and FileAccess.file_exists(found.get_string()):
				tools.append(found.get_string())
	check(tools.has("res://tools/map_report.gd") and tools.has("res://tools/geo_tool.gd"), "and the tools they load: %s" % [tools])
	var seen: Dictionary[String, int] = {}
	for path: String in files + tools:
		var lines: PackedStringArray = code_lines(path)
		var naming: PackedStringArray = []
		for line: String in lines:
			if NAMES.any(func(name: String) -> bool: return name in line):
				naming.append(line.strip_edges())
			if path.begins_with("res://tests/") and "\"res://" in line and WRITES.any(func(call: String) -> bool: return call in line):
				check(false, "%s writes under res://; a test writes its overlay to user://: %s" % [path, line.strip_edges()])
		seen[path] = naming.size()
		var allowed: int = ALLOWED.get(path, 0)
		check(naming.size() <= allowed, "%s names the user's live overlay in %d line(s) of code, %d allowed. The tests read the shipped layers (MapSource.OVERLAY, MapSource.layers()) or a fixture (MapSource.fixture()):\n    %s" % [
			path, naming.size(), allowed, "\n    ".join(naming)])
		check(naming.size() >= allowed, "%s names the live overlay in %d line(s), fewer than the %d ALLOWED gives it: lower the count" % [path, naming.size(), allowed])
	for path: String in ALLOWED:
		check(seen.has(path), "ALLOWED names a file that was read: " + path)

## The lines of a file that are code: not blank, not a comment from their first character on.
func code_lines(path: String) -> PackedStringArray:
	var lines: PackedStringArray = []
	for line: String in FileAccess.get_file_as_string(path).split("\n"):
		var text: String = line.strip_edges()
		if not text.is_empty() and not text.begins_with("#"):
			lines.append(line)
	return lines

## Every overlay among the fixtures (a JSON object with a `schema` and `rooms` or `spaces`; tests/fixtures holds
## other tests' files too) is one the game reads.
func fixtures() -> void:
	var read: int = 0
	var paths: Array[String] = []
	for dir: String in ["res://tests/fixtures/", "res://data/fixtures/"]:
		for file: String in DirAccess.get_files_at(dir):
			if file.get_extension() == "json":
				paths.append(dir + file)
	for path: String in paths:
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not parsed is Dictionary or not (parsed as Dictionary).has("schema") \
				or not ((parsed as Dictionary).has("rooms") or (parsed as Dictionary).has("spaces")):
			continue
		var overlay := MapOverlay.new()
		var data: Dictionary = OverlayIO.read_file(overlay, path)
		check(not data.is_empty(), "The fixture %s reads as an overlay: %s" % [path, overlay.error])
		read += 1
	check(read > 0, "There are overlays among the fixtures")
