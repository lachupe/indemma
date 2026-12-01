# tier: map
extends "res://tests/test_support.gd"

# The height field's invariants on a bake (docs/tasks/archive/height-field/tests.md): what the solved surface promises whatever
# draws it, in place of the land tests that pinned the retired pieces (band bodies, rock faces, skirts, plinths, the
# rooms' floor plates; design/render.md section 1).
#
#   ./run.sh --headless --script tests/height_invariants_smoke.gd -- --map=$(tools/store_paths.py map) [--bake=quick]
#
# The map is laid out headless on the shipped layers with the bake's floors (release: data/world; --bake=quick: the quick
# bake tools/height_quick_world.sh keeps, test_support.gd), its census made in this process (tools/arrow_census.gd's
# make()), and tools/height_invariants.py measures (it says what each measure is):
#   - held always (a plain check): every plate's floor exact at its centre; every room the client stands on the world's
#     land reads its drawn floor on the grid under its middle; the two bakes agree (placement contract: plates exact in
#     both, corridors within 0.1), when the other bake is at hand;
#   - printed, not held (their golden, tests/golden/height_invariants_<mode>.json, went 2026-10-21: it pinned the map of
#     the day): the shape counts (shape_checks.py), the plain ways over a storey of the Misty block and the Redhorn Pass
#     (the height audit), and the plates whose stand ring is off their plane by more than 0.3.

const MapSource = preload("res://tests/map_source.gd")
const MapReportTool = preload("res://tools/map_report.gd")
const ArrowCensus = preload("res://tools/arrow_census.gd")

var failed: bool = false

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	# the bake measured is the one folder every bake file is read from (BakeFolder.folder(): a trial bake under MUME_WORLD_FINE,
	# the quick one under --bake=quick, else data/world), its floors the layout's story too (BAKE.1; FIX.268 was one mix of two)
	var world: String = ProjectSettings.globalize_path(BakeFolder.folder())
	var release: String = world if bake_mode == "release" else ProjectSettings.globalize_path(BakeFolder.DATA)
	check(FileAccess.file_exists(world.path_join("world.json")), "the %s bake is at hand: %s" % [bake_mode, world])
	if failed:
		end_test(1)
		return
	# The other bake, for the placement contract between the two (the quick one only when it is current).
	var other: String = release
	if bake_mode == "release":
		var output: Array = []
		var code: int = OS.execute("bash", [ProjectSettings.globalize_path("res://tools/height_quick_world.sh"), "--check"], output)
		var quick: String = OS.get_environment("MUME_QUICK_WORLD")
		if quick.is_empty():
			var git: Array = []
			OS.execute("git", ["rev-parse", "--path-format=absolute", "--git-common-dir"], git)
			quick = (str(git[0]) if not git.is_empty() else "").strip_edges().path_join("height-quick-world")
		other = quick if code == 0 else ""
		if other.is_empty():
			print("  (no current quick bake: the two bakes are not compared; tools/height_quick_world.sh makes it)")

	var loaded: Dictionary = MapReportTool.load_map(map_path, MapSource.stack(MapSource.overlays(OS.get_cmdline_user_args())))
	check(not loaded.has("error"), "the map is laid out: %s" % loaded.get("error", "ok"))
	if failed:
		end_test(1)
		return
	var census: Dictionary = ArrowCensus.make(loaded["catalogue"], loaded["overlay"], map_path)
	var census_path: String = ProjectSettings.globalize_path(test_path("height_census.json"))
	var report_path: String = ProjectSettings.globalize_path(test_path("height_invariants.json"))
	var file := FileAccess.open(census_path, FileAccess.WRITE)
	file.store_string(JSON.stringify(census))
	file.close()
	var arguments: PackedStringArray = [ProjectSettings.globalize_path("res://tools/height_invariants.py"), census_path, "--world=" + world,
		"--map=" + map_path, "--json=" + report_path]
	if not other.is_empty():
		arguments.append("--compare=" + other)
	var printed: Array = []
	var code: int = OS.execute("python3", arguments, printed, true)
	print(str(printed[0]) if not printed.is_empty() else "")
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(report_path))
	check(code == 0 and parsed is Dictionary, "tools/height_invariants.py ran (exit %d)" % code)
	if not parsed is Dictionary:
		end_test(1)
		return
	var report: Dictionary = parsed
	var contract: Dictionary = report["contract"]
	check(str(report["mode"]) == bake_mode, "the bake measured is the %s one: %s" % [bake_mode, report["mode"]])
	check(int(contract["plates"]["off"]) == 0 and int(contract["plates"]["checked"]) > 0,
		"every plate's floor reads exactly at its centre: %d off of %d %s" % [contract["plates"]["off"], contract["plates"]["checked"], (contract["plates"]["rows"] as Array).slice(0, 6)])
	check(int(contract["floors"]["off"]) == 0 and int(contract["floors"]["checked"]) > 0,
		"every room stood on the world's land reads its drawn floor on the grid: %d off of %d %s" % [contract["floors"]["off"], contract["floors"]["checked"], (contract["floors"]["rows"] as Array).slice(0, 6)])
	if contract.has("compare"):
		check(int(contract["compare"]["count"]) == 0, "quick and release agree (plates exact in both, corridors within 0.1): %s" % contract["compare"])

	# The shape's counts, the audit's pairs and the stand rings off are printed by the tool above, not held: their golden
	# (tests/golden/height_invariants_<mode>.json) pinned today's map, and the user, 2026-10-21: "If its about invariants on
	# the map, or locked down states - better remove" ("We gonna edit geometry a lot").
	print("Height invariants smoke (%s): %s" % [bake_mode, "FAILED" if failed else "ok"])
	end_test(1 if failed else 0)
