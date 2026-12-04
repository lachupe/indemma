# tier: map
extends "res://tests/test_support.gd"

# LayoutPipeline (src/shared/map/layout_pipeline.gd, docs/current/architecture.md, "Core services") lays a map out as the game's
# loader does. With --map:
#
# - the map is laid out once by LayoutPipeline.load() on a thread of its own and commit() on this one, reporting to a
#   StartupMonitor, and once by MapExplorer.begin_load()'s loader order written out below (reference()) with
#   finish_load()'s seat_vertical() after it;
# - the two have the same layout version, the same spaces (their parents, how they are drawn, their transforms), the
#   same hand checks, and for 50 rooms picked by a fixed seed -- spread over the levels, with bridges set at their
#   banks, raised rooms and the rooms of a space entered up or down among them -- the same transforms, floors,
#   raisings and decks; the fingerprints of the two are equal, which covers every room;
# - a second load() (the land kept this time) has the same fingerprint as the first;
# - a load with Options.prepare_vertical (package 1.12b) works the ways into the spaces entered up or down out on its
#   thread, commit() takes them (`used`), and the fingerprint is the first's;
# - relayout() of the loaded map and its overlay, on a thread with commit() here, as the explorer's editor lays the map
#   out again after a step (package 1.4c), has the load's fingerprint too (and so with Options.prepare_vertical, whose
#   ways commit() takes, package 1.12c): its bridges stand at their banks as after a
#   load, and it takes the land from the layout it starts from;
# - a load with Options.parallel off (everything on the loader's thread, package 1.11) is the parallel load's
#   twin, byte for byte: the fingerprint, and the catalogue's rooms, cells, ids, markers, warnings and keys in their
#   order, the raised groups with their words, the water's way and the ground's input, as var_to_bytes() writes them;
#   and SpaceElevation.solve() of one layout gives the same with its words read on the pool as without;
# - the timings and the monitor's numbers are printed, to compare with a normal load's (no assert: speed is the probe's).
#
# Without --map only the failures are checked: a map that is not there fails in the "map" stage, the monitor is told,
# and commit() and fingerprint() leave such a result alone.
#
#   ./run.sh --headless --script tests/layout_pipeline_smoke.gd -- --map=/path/to/arda.xml

const MapElevationScript = preload("res://src/shared/map/height/map_elevation.gd")
const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const SAMPLE: int = 50
const SEED: int = 1404

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	check_failure()
	check_chunks()
	var map_path: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="):
			map_path = argument.trim_prefix("--map=")
	if map_path.is_empty():
		print("  no --map: the parity with the loader is not checked")
	else:
		check_parity(map_path)
	print("Layout pipeline smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

## A map that is not there: the error is the catalogue's, the monitor's "map" stage failed, and the result is left
## alone by commit() and fingerprint().
func check_failure() -> void:
	var monitor := StartupMonitor.new()
	monitor.log_path = ""
	monitor.start_run("missing")
	var opts := LayoutPipeline.Options.new()
	opts.progress = monitor
	var result: LayoutPipeline.LayoutResult = LayoutPipeline.load("res://tests/no_such_map.xml", [], opts)
	check(not result.error.is_empty(), "a missing map fails: %s" % result.error)
	check(monitor.state_of("map") == "failed" and monitor.state_of("overlay") == "skipped",
		"the monitor hears of it in the map stage (%s, %s)" % [monitor.state_of("map"), monitor.state_of("overlay")])
	LayoutPipeline.commit(result)
	check(LayoutPipeline.fingerprint(result).is_empty(), "a failed load has no fingerprint")

## MapCatalogue's parallel reading (read_chunks()) against the whole reading, on synthetic exports past CHUNKED_FROM:
## a plain one, one with CRLF and no indent, and the irregular ones a chunk cannot judge alone (a comment, a CDATA, a
## NUL, a duplicate id, an exit outside a room, a marker in a room, a cut tag), each giving the whole reading's rooms
## and markers byte for byte, or its error word for word.
func check_chunks() -> void:
	var plain: String = synthetic_map("\n", "    ")
	var cases: Dictionary[String, String] = {
		"plain": plain,
		"crlf": synthetic_map("\r\n", "  "),
		# Its gaps between the room elements are CRLF alone, 2 bytes, which a chunk must not end on (chunk_cuts()).
		"crlf without indent": synthetic_map("\r\n", ""),
		"a comment": plain.replace("<room id=\"700\"", "<!-- <room id=\"9\" name=\"x\"> --><room id=\"700\""),
		"a cdata": plain.replace("<description>Room 900", "<description><![CDATA[Room <room id=\"5\"> 900]]>"),
		"a nul": plain.replace("Room 1200", "Room @ 1200"),
		"a duplicate id": plain.replace("<room id=\"1500\"", "<room id=\"20\""),
		"an exit outside a room": plain.replace("<room id=\"1100\"", "<exit dir=\"up\"><to>3</to></exit><room id=\"1100\""),
		"a marker in a room": plain.replace("    </room>\n    <room id=\"1300\"",
			"    <marker type=\"TEXT\" class=\"MOB\"><pos1 x=\"1\" y=\"1\" z=\"0\"/><text>Troll</text></marker>\n    </room>\n    <room id=\"1300\""),
		"a cut tag": plain.replace("</room>\n    <room id=\"800\"", "</room\n    <room id=\"800\""),
	}
	for name: String in cases:
		var path: String = test_path("chunks_%s.xml" % name.replace(" ", "_"))
		var bytes: PackedByteArray = cases[name].to_utf8_buffer()
		if name == "a nul":
			bytes[cases[name].find("@")] = 0
		var file := FileAccess.open(path, FileAccess.WRITE)
		file.store_buffer(bytes)
		file.close()
		var whole := MapCatalogue.new()
		var read_whole: bool = whole.load_xml(path, Callable(), false)
		var chunked := MapCatalogue.new()
		var read_chunked: bool = chunked.load_xml(path, Callable(), true)
		var same: bool = read_whole == read_chunked and whole.error == chunked.error \
			and var_to_bytes([whole.rooms, whole.cells, whole.markers, whole.mob_marks, whole.warnings, whole.xml_version,
				whole.source_hash, whole.fingerprint_census]) == var_to_bytes([chunked.rooms, chunked.cells, chunked.markers,
				chunked.mob_marks, chunked.warnings, chunked.xml_version, chunked.source_hash, chunked.fingerprint_census])
		check(same, "the parallel reading of %s (%d bytes) is the whole reading's: %s %s" % [name, cases[name].length(),
			"read" if read_whole else "fails", whole.error])
		DirAccess.remove_absolute(path)
	var cuts: PackedInt64Array = MapCatalogue.chunk_cuts(plain.to_utf8_buffer(), 8)
	check(cuts.size() >= 8, "a plain export of %d bytes is cut into %d chunks" % [plain.length(), cuts.size() >> 1])

## An export of 2,000 rooms in a row with a way east and west each, a marker per hundred (every other one turned) and an
## arrow with its far end per three hundred, past CHUNKED_FROM.
static func synthetic_map(line: String, indent: String) -> String:
	var parts: PackedStringArray = ["<?xml version=\"1.0\" encoding=\"UTF-8\"?>", "<map type=\"mmapper2xml\" version=\"1.0.0\">"]
	for n: int in range(2000):
		parts.append("%s<room id=\"%d\" name=\"Room &amp; %d\">" % [indent, n, n])
		parts.append("%s%s<terrain>FIELD</terrain>" % [indent, indent])
		parts.append("%s%s<coord x=\"%d\" y=\"%d\" z=\"0\"/>" % [indent, indent, n % 50, floori(n / 50.0)])
		for way: Array in [["east", n + 1], ["west", n - 1]]:
			if int(way[1]) >= 0 and int(way[1]) < 2000:
				parts.append("%s%s<exit dir=\"%s\">%s%s<to>%d</to>%s%s</exit>" % [indent, indent, way[0], line, indent.repeat(3), way[1], line, indent.repeat(2)])
		parts.append("%s%s<description>Room %d lies %s.</description>" % [indent, indent, n, "far and wide ".repeat(40)])
		parts.append("%s</room>" % indent)
		if n % 100 == 0:
			parts.append("%s<marker type=\"TEXT\" class=\"MOB\"%s>%s<pos1 x=\"%d\" y=\"%d\" z=\"0\"/><text>Mob %d</text></marker>" %
				[indent, " angle=\"30\"" if n % 200 == 0 else "", line, (n % 50) * 100, floori(n / 50.0) * 100, n])
		if n % 300 == 0:
			parts.append("%s<marker type=\"ARROW\" class=\"GENERIC\">%s<pos1 x=\"%d\" y=\"%d\" z=\"0\"/>%s<pos2 x=\"%d\" y=\"%d\" z=\"0\"/></marker>" %
				[indent, line, (n % 50) * 100, floori(n / 50.0) * 100, line, (n % 50) * 100 + 250, floori(n / 50.0) * 100 + 50])
	parts.append("</map>")
	# One line break after the map: a CRLF there is a gap of 2 bytes, which XMLParser reads as </map> again.
	return line.join(parts) + "\n"

## begin_load()'s loader thread as it stands (map_explorer.gd, begin_load()), without the monitor, and
## finish_load()'s seat_vertical(): the order LayoutPipeline copies, written out as this test's reference.
static func reference(path: String, visual_path: String, known_surface: WorldSurfaceScript) -> Dictionary:
	var map_data := MapCatalogue.new()
	var visuals := MapOverlay.new()
	visuals.seeding = RoomSeeding.seeded_items
	if not map_data.load_xml(path):
		return {"error": map_data.error}
	WayRecords.mark_laid(map_data)      # as LayoutPipeline.load() does once the map is read: the ways are the bake's records (one list, WayRecords.LAID_METAS)
	if not OverlayIO.load_files(visuals, OverlayIO.stack(visual_path), map_data, not visual_path.is_empty()):
		return {"error": visuals.error}
	map_data.open_skies = visuals.open_skies()      # as LayoutPipeline.load() does once the overlay is read (FIX.266)
	var surface: WorldSurfaceScript = known_surface
	if surface == null:
		surface = WorldSurfaceScript.new()
		if not surface.load_file(): push_warning(surface.error)
	map_data.layout.set_bridges(LayoutLand.bridges_among(map_data, visuals))
	map_data.layout.set_decks(LayoutLand.find_decks(map_data.layout, map_data, visuals))
	var on_land: bool = surface.loaded and surface.fits(map_data)
	if on_land:
		LayoutLand.set_land(map_data.layout, surface.height_at)
	# The load takes the rules' spaces from found.json where it holds (SpaceRulesLoad.for_load(), R.4's landing 4), as
	# LayoutPipeline does by default; derive() named a split or merged space afresh where found.json keeps its id.
	var rules: SpaceRules = SpaceRulesLoad.for_load(map_data, visuals)
	map_data.layout.story = HeightStory.read()      # as LayoutPipeline._lay_out() reads the bake's storeys (height-field step 3)
	map_data.layout.apply_spaces(visuals.spaces(), rules, visuals.room_positions())
	# The pipeline's step after the spaces since R.2 L4-B (LayoutPipeline._lay_out()): the rooms a layer draws as mild
	# miniatures. Left out here until the Misty block's ship candidate (2026-10-02), and unseen, since no shipped layer
	# gave a room a `relief_scale`; data/overlays/relief_scale.json does, and the fingerprints differed.
	ReliefScale.apply(map_data.layout, visuals)
	LayoutLand.apply_elevation(map_data.layout, SpaceElevation.solve(map_data, visuals))
	WaterFlow.field(map_data)
	var stale: Dictionary = visuals.check_edits(map_data)
	var dead: Array[Dictionary] = visuals.dead_positions(map_data.layout)
	# finish_load(), on the main thread.
	map_data.layout.seat_vertical(map_data, visuals)
	return {"catalogue": map_data, "overlay": visuals, "stale": stale, "dead_positions": dead, "surface": surface,
		"on_land": on_land}

## load() on a thread, as the loader runs it, then commit() here.
## With `prepare`, the ways into the spaces entered up or down are worked out on that thread (Options.prepare_vertical),
## the rules warmed here first as begin_load() warms them.
## Where two loads' fingerprints part (LayoutPipeline.fingerprint()'s lines): the first few rooms or spaces that differ, for the message.
func differing(a: LayoutPipeline.LayoutResult, b: LayoutPipeline.LayoutResult) -> String:
	var found: PackedStringArray = []
	for id: StringName in SpaceNesting.space_ids(a.layout):
		if found.size() < 6 and str(a.layout.frame_transform(id)) != str(b.layout.frame_transform(id)):
			found.append("space %s %s / %s" % [id, a.layout.frame_transform(id).origin, b.layout.frame_transform(id).origin])
	for key: Variant in a.catalogue.rooms:
		var id: String = str(key)
		if found.size() >= 6:
			break
		var one: String = "%s %s %.3f %.3f %s" % [a.layout.frame_of(id), a.layout.cell_of(id), a.layout.ground.room_floor(id), a.layout.ground.raise_of(id), RectIndex.room_transform(a.layout, id).origin]
		var two: String = "%s %s %.3f %.3f %s" % [b.layout.frame_of(id), b.layout.cell_of(id), b.layout.ground.room_floor(id), b.layout.ground.raise_of(id), RectIndex.room_transform(b.layout, id).origin]
		if one != two:
			found.append("%s: %s / %s" % [id, one, two])
	return "" if found.is_empty() else ": " + "; ".join(found)

func pipeline_load(map_path: String, surface: WorldSurfaceScript, monitor: StartupMonitor, parallel: bool = true,
		prepare: bool = false) -> LayoutPipeline.LayoutResult:
	var opts := LayoutPipeline.Options.new()
	opts.surface = surface
	opts.progress = monitor
	opts.parallel = parallel
	opts.prepare_vertical = prepare
	# Seeded as the game's load is (startup_watch.gd), so the check of the hand's changes reads the accents too.
	opts.seeding = RoomSeeding.seeded_items
	# And the ground's input made as the game's load makes it (LayoutPipeline.Options.ground_prep).
	opts.ground_prep = GroundModel.prepare
	opts.ground_warm = GroundModel.warm_stage
	if prepare:
		LayoutPipeline.warm()
	var worker := Thread.new()
	worker.start(func() -> LayoutPipeline.LayoutResult: return LayoutPipeline.load(map_path, [], opts))
	var result: LayoutPipeline.LayoutResult = worker.wait_to_finish()
	LayoutPipeline.commit(result)
	return result

func check_parity(map_path: String) -> void:
	var monitor := StartupMonitor.new()
	monitor.log_path = ""
	monitor.start_run(map_path)
	var first: LayoutPipeline.LayoutResult = pipeline_load(map_path, null, monitor)
	check(first.error.is_empty(), "LayoutPipeline.load() reads %s %s" % [map_path, first.error])
	if not first.error.is_empty():
		return
	print("  pipeline timings (land read): %s" % first.timings)
	var shot: Dictionary = monitor.snapshot()
	var stages: PackedStringArray = []
	for row: Dictionary in shot["stages"]:
		if str(row["state"]) in ["done", "skipped", "failed"] and str(row["thread"]) != "main":
			stages.append("%s %s %d ms%s" % [row["id"], row["state"], int(row["ms"]),
				(" (" + str(row["source"]) + ")") if not str(row["source"]).is_empty() else ""])
			check(str(row["thread"]) == "loader" or str(row["state"]) == "skipped",
				"the %s stage ran on the loader's thread" % row["id"])
	print("  monitor: " + ", ".join(stages))
	for id: String in ["map", "overlay", "land", "place", "spaces", "elevation", "water", "edits", "ground"]:
		check(monitor.state_of(id) == "done", "the monitor saw the %s stage done" % id)
	var started: int = Time.get_ticks_msec()
	var ref: Dictionary = reference(map_path, "", first.surface)
	print("  reference laid out in %d ms" % (Time.get_ticks_msec() - started))
	check(not ref.has("error"), "the reference reads the map %s" % ref.get("error", ""))
	if ref.has("error"):
		return
	var expected: MapCatalogue = ref["catalogue"]
	var got: MapCatalogue = first.catalogue
	check(got.layout == first.layout, "commit() leaves the layout the catalogue's")
	# The reference copy of the loader's order must set every catalogue meta the loader sets (2026-12-04: it did not, after
	# way-records-795, and the ways came from the rules in one path and from the records in the other).
	var got_metas: Array = got.get_meta_list()
	var expected_metas: Array = expected.get_meta_list()
	got_metas.sort()
	expected_metas.sort()
	check(got_metas == expected_metas, "the loader and the reference copy set the same catalogue metas: %s vs %s" % [got_metas, expected_metas])
	check(got.rooms.size() == expected.rooms.size(), "the same rooms (%d)" % got.rooms.size())
	check(got.layout.version == expected.layout.version,
		"the same layout version (%d, %d)" % [got.layout.version, expected.layout.version])
	check(got.layout.elevation_version == expected.layout.elevation_version and
		got.layout.surface_version == expected.layout.surface_version,
		"the same elevation and surface versions")
	check(got.layout.has_land() == bool(ref["on_land"]), "on the land as the reference is: %s" % ref["on_land"])
	check(first.stale == ref["stale"], "the same stale edits (%s)" % str(first.stale.get("checked", 0)))
	check(first.dead.size() == (ref["dead_positions"] as Array).size(), "the same dead positions (%d)" % first.dead.size())
	check_spaces(expected.layout, got.layout)
	check_rooms(expected, got)
	var reference_result := LayoutPipeline.LayoutResult.new()
	reference_result.catalogue = expected
	reference_result.overlay = ref["overlay"]
	reference_result.layout = expected.layout
	var print_first: String = LayoutPipeline.fingerprint(first)
	check(print_first == LayoutPipeline.fingerprint(reference_result), "the fingerprints of the two are equal: %s" % print_first.left(16))
	var held_lines: PackedStringArray = LayoutPipeline.fingerprint_lines(first)
	check(not held_lines.is_empty() and ("\n".join(held_lines) + "\n").sha256_text() == print_first,
		"the fingerprint is the SHA-256 of fingerprint_lines(), one newline after each line")
	check(LayoutPipeline.fingerprint_lines(first, func(id: String) -> String: return id) == held_lines,
		"fingerprint_lines() through an identity `rename` is the lines of none")
	# Again, with the land the first load read: the same layout.
	var again := StartupMonitor.new()
	again.log_path = ""
	again.start_run(map_path)
	# And with the ways worked out on the loader's thread (package 1.12b): commit() takes them, and the layout is the
	# same. One load for both since 2026-10-08, the game's own second load of a run (startup_watch.gd keeps the land and
	# asks for the ways); they were two loads of the whole map, the first with neither the land read nor the ways asked
	# for, which the first load above (the land read, no ways) and this one hold between them.
	var second: LayoutPipeline.LayoutResult = pipeline_load(map_path, first.surface, again, true, true)
	check(second.error.is_empty(), "the second load reads the map")
	print("  pipeline timings (land kept, the ways worked out): %s" % second.timings)
	check(again.state_of("land") == "skipped", "the land is kept the second time")
	check(is_same(second.surface, first.surface), "the result carries the kept land on")
	check(LayoutPipeline.fingerprint(second) == print_first, "the fingerprint is stable across two loads%s" % differing(first, second))
	var ahead: LayoutPipeline.LayoutResult = second
	check(ahead.error.is_empty() and not ahead.vertical.is_empty(), "load() works the ways out when asked")
	check(bool(ahead.vertical.get("used", false)), "commit() takes the ways load() worked out")
	check(LayoutPipeline.fingerprint(ahead) == print_first, "the ways worked out ahead give the same fingerprint")
	print("  ways worked out on the loader's thread in %d ms, seated in %.1f ms" % [int(ahead.timings.get("seat_ms", -1)),
		ahead.layout.seat_ms])
	check_serial(map_path, first)
	# Laid out again from the first load, as the editor does after a step (the editor's relayout).
	var opts := LayoutPipeline.Options.new()
	opts.share_from = first.layout
	opts.check_edits = false
	var worker := Thread.new()
	started = Time.get_ticks_msec()
	worker.start(func() -> LayoutPipeline.LayoutResult: return LayoutPipeline.relayout(first.catalogue, first.overlay, opts))
	var relaid: LayoutPipeline.LayoutResult = worker.wait_to_finish()
	LayoutPipeline.commit(relaid)
	print("  relayout() in %d ms: %s" % [Time.get_ticks_msec() - started, relaid.timings])
	check(relaid.error.is_empty() and first.catalogue.layout == relaid.layout, "relayout() and commit() make the new layout the catalogue's")
	check(relaid.layout.has_land() == first.layout.has_land(), "relayout() stands the rooms on the land the loaded layout had")
	check(relaid.layout.version >= first.layout.version, "relayout() carries the layout's version on (%d, %d)" %
		[relaid.layout.version, first.layout.version])
	check(LayoutPipeline.fingerprint(relaid) == print_first, "relayout() has the load's fingerprint: the bridges stand as after a load")
	# Again with the ways worked out on its thread for its new layout (package 1.12c), as the overlay reloaded from disk
	# asks: commit() takes them, and the layout is the same.
	var ahead_opts := LayoutPipeline.Options.new()
	ahead_opts.share_from = first.catalogue.layout
	ahead_opts.check_edits = false
	ahead_opts.prepare_vertical = true
	LayoutPipeline.warm()
	worker = Thread.new()
	worker.start(func() -> LayoutPipeline.LayoutResult: return LayoutPipeline.relayout(first.catalogue, first.overlay, ahead_opts))
	var relaid_ahead: LayoutPipeline.LayoutResult = worker.wait_to_finish()
	check(relaid_ahead.error.is_empty() and not relaid_ahead.vertical.is_empty() and first.catalogue.layout == relaid.layout,
		"relayout() works the ways out when asked, the catalogue's layout left alone (%d ms)" % int(relaid_ahead.timings.get("seat_ms", -1)))
	LayoutPipeline.commit(relaid_ahead)
	check(bool(relaid_ahead.vertical.get("used", false)), "commit() takes the ways relayout() worked out (seated in %.1f ms)" %
		relaid_ahead.layout.seat_ms)
	check(LayoutPipeline.fingerprint(relaid_ahead) == print_first, "the ways relayout() worked out give the same fingerprint")

## A load with Options.parallel off against the parallel `first`: the same bytes wherever the pool's work lands.
func check_serial(map_path: String, first: LayoutPipeline.LayoutResult) -> void:
	var quiet := StartupMonitor.new()
	quiet.log_path = ""
	quiet.start_run(map_path)
	var serial: LayoutPipeline.LayoutResult = pipeline_load(map_path, null, quiet, false)
	check(serial.error.is_empty(), "a serial load reads the map")
	if not serial.error.is_empty():
		return
	print("  pipeline timings (serial, land read): %s" % serial.timings)
	print("  parallel against serial: %s" % stage_ratios(first.timings, serial.timings))
	check(LayoutPipeline.fingerprint(serial) == LayoutPipeline.fingerprint(first), "a serial load has the parallel load's fingerprint")
	var differ: PackedStringArray = []
	var a: Dictionary = loaded_bytes(serial)
	var b: Dictionary = loaded_bytes(first)
	for key: String in a:
		if a[key] != b[key]:
			differ.append(key)
	check(differ.is_empty(), "a serial load and a parallel one write the same %d tables byte for byte%s" % [a.size(),
		"" if differ.is_empty() else ": these differ: " + ", ".join(differ)])
	# The solve itself, on the pool and off it, over one layout.
	var on_pool: Dictionary = SpaceElevation.solve(first.catalogue, first.overlay, first.layout, true)
	var alone: Dictionary = SpaceElevation.solve(first.catalogue, first.overlay, first.layout, false)
	check(solve_bytes(on_pool) == solve_bytes(alone), "SpaceElevation.solve() gives the same heights, records, groups and ways with its words read on the pool")
	check_memo_owner(first.catalogue, first.overlay)

## ARCH.27 S2: a snapshot's memo is its claiming thread's. A worker that claim()s the copy keeps the answer of its first
## resolve() and serves the second from it; an unclaimed copy and the live overlay (owned by the main thread) asked from a
## worker keep nothing; commit()'s claim gives the main thread the live overlay's memo back.
func check_memo_owner(map: MapCatalogue, overlay: MapOverlay) -> void:
	var id: String = ""
	for key: Variant in map.rooms:
		id = str(key)
		break
	if id.is_empty():
		return
	var copy: MapOverlay = overlay.snapshot()
	var seen: Dictionary = {}
	Workers.thread(func() -> void:
		copy.claim()
		var one: Dictionary = copy.resolve(map, id)
		seen["after_first"] = copy.memo_size()
		var two: Dictionary = copy.resolve(map, id)
		seen["after_second"] = copy.memo_size()
		seen["same"] = var_to_bytes(one) == var_to_bytes(two)).wait_to_finish()
	check(int(seen["after_first"]) > 0 and int(seen["after_second"]) == int(seen["after_first"]) and bool(seen["same"]),
		"a snapshot claimed by a worker keeps its memo and answers the second resolve() from it")
	var bare: MapOverlay = overlay.snapshot()
	Workers.thread(func() -> void:
		bare.resolve(map, id)
		seen["bare"] = bare.memo_size()).wait_to_finish()
	check(int(seen["bare"]) == 0, "a snapshot nobody claimed keeps no memo")
	overlay.claim()
	overlay.resolve(map, id)
	check(overlay.memo_size() > 0, "the main thread's memo of the live overlay is used")

## What a load made, table by table, as bytes (key order included); the timings left out.
func loaded_bytes(result: LayoutPipeline.LayoutResult) -> Dictionary:
	var map: MapCatalogue = result.catalogue
	var layout: MapLayout = result.layout
	var ground: GroundModel.GroundInput = result.ground
	var water: Dictionary = layout.get_meta("water_flow", {}) if layout.has_meta("water_flow") else {}
	return {
		"rooms": var_to_bytes(map.rooms), "cells": var_to_bytes(map.cells), "server_ids": var_to_bytes(map.server_ids),
		"markers": var_to_bytes(map.markers), "mob_marks": var_to_bytes(map.mob_marks), "warnings": var_to_bytes(map.warnings),
		"xml_version": var_to_bytes(map.xml_version), "source_hash": var_to_bytes(map.source_hash),
		"fingerprints_carried": var_to_bytes(map.fingerprints_carried), "census": var_to_bytes(map.fingerprint_census),
		"keys": var_to_bytes(keys_of(map)),
		"elevation_groups": var_to_bytes(layout.elevation_groups), "water": var_to_bytes(water.get("flows", {})),
		"ground_offsets": var_to_bytes(ground.offsets if ground != null else {}),
		"ground_cells": var_to_bytes(ground.cells if ground != null else {}),
		"ground_sensitive": var_to_bytes(ground.sensitive if ground != null else {}),
		"ground_table": var_to_bytes(table_bytes(ground.table if ground != null else null)),
		"stale": var_to_bytes(result.stale), "dead": var_to_bytes(result.dead),
	}

## The level-0 table's contents (GroundModel.GroundTable), without its references and its clock.
func table_bytes(table: GroundModel.GroundTable) -> Array:
	if table == null:
		return []
	return [table.version, table.ids, table.rows, table.rects, table.colours, table.kinds, table.roads, table.secret,
		table.secret_sides, table.ranks, table.rank_count, table.level_rooms, table.rank_of, table.realised,
		table.realised_storey, table.ground_overlay.data if table.ground_overlay != null else {}]

## Every room's key where it has no MUME id (MapCatalogue.fingerprint_key()), in the map's order.
func keys_of(map: MapCatalogue) -> PackedStringArray:
	var keys: PackedStringArray = []
	for id: String in map.rooms:
		keys.append(map.fingerprint_key(id))
	return keys

## A solve's result as bytes, without its lambda and its clocks.
func solve_bytes(solved: Dictionary) -> PackedByteArray:
	var counts: Dictionary = (solved["counts"] as Dictionary).duplicate()
	for key: String in counts.keys():
		if key.begins_with("ms"):
			counts.erase(key)
	return var_to_bytes([solved["heights"], solved["records"], solved["groups"], solved["ways"], counts])

## Each stage's time parallel over serial, for the log.
func stage_ratios(parallel: Dictionary, serial: Dictionary) -> String:
	var parts: PackedStringArray = []
	for key: String in serial:
		parts.append("%s %d/%d" % [key, int(parallel.get(key, 0)), int(serial[key])])
	return ", ".join(parts)

func check_spaces(expected: MapLayout, got: MapLayout) -> void:
	var ids: Array[StringName] = SpaceNesting.space_ids(got)
	check(ids == SpaceNesting.space_ids(expected), "the same %d spaces" % ids.size())
	var differ: PackedStringArray = []
	for id: StringName in ids:
		var a: Dictionary = expected.space(id)
		var b: Dictionary = got.space(id)
		if str(a.get("parent", "")) != str(b.get("parent", "")) or str(a.get("display", "")) != str(b.get("display", "")) \
				or not same_transform(expected.frame_transform(id), got.frame_transform(id)):
			differ.append(str(id))
	check(differ.is_empty(), "every space has the same parent, display and transform%s" %
		("" if differ.is_empty() else ": " + ", ".join(differ.slice(0, 10))))

## The rooms compared: SAMPLE picked by SEED, a level at a time round the levels so that every level gives some,
## with a few bridges set at their banks, raised rooms and rooms of a space entered up or down put in first.
func check_rooms(expected: MapCatalogue, got: MapCatalogue) -> void:
	var layout: MapLayout = expected.layout
	var ids: Array = expected.rooms.keys()
	ids.sort()
	var decks: Array[String] = []
	var raised: Array[String] = []
	var vertical: Array[String] = []
	var by_level: Dictionary[int, Array] = {}
	for room: Variant in ids:
		var id: String = str(room)
		if layout.is_deck(id):
			decks.append(id)
		if absf(layout.ground.raise_of(id)) > 0.01:
			raised.append(id)
		var space: StringName = layout.space_of(id)
		if space != MapLayout.WORLD and SpaceEntries.front_stair(layout.space(space)) in MapLayout.VERTICAL:
			vertical.append(id)
		var level: int = layout.cell_of(id).z
		if not by_level.has(level):
			by_level[level] = []
		by_level[level].append(id)
	print("  the map has %d decks, %d raised rooms, %d rooms in vertical spaces, %d levels" % [decks.size(), raised.size(),
		vertical.size(), by_level.size()])
	check(not decks.is_empty(), "the map has bridges set at their banks")
	check(not vertical.is_empty(), "the map has a space entered up or down")
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var picked: Array[String] = []
	for pool: Array[String] in [decks, raised, vertical]:
		for n: int in mini(4, pool.size()):
			var id: String = pool[rng.randi_range(0, pool.size() - 1)]
			if not id in picked:
				picked.append(id)
	var levels: Array[int] = []
	levels.assign(by_level.keys())
	levels.sort()
	while picked.size() < SAMPLE:
		for level: int in levels:
			if picked.size() >= SAMPLE:
				break
			var pool: Array = by_level[level]
			var id: String = str(pool[rng.randi_range(0, pool.size() - 1)])
			if not id in picked:
				picked.append(id)
	var differ: PackedStringArray = []
	for id: String in picked:
		var a: MapLayout = expected.layout
		var b: MapLayout = got.layout
		var same: bool = a.frame_of(id) == b.frame_of(id) and a.cell_of(id) == b.cell_of(id) \
			and same_transform(RectIndex.room_transform(a, id), RectIndex.room_transform(b, id)) \
			and is_equal_approx(a.ground.room_floor(id), b.ground.room_floor(id)) and is_equal_approx(a.ground.raise_of(id), b.ground.raise_of(id)) \
			and is_equal_approx(a.ground.ground_under(id), b.ground.ground_under(id)) \
			and a.is_deck(id) == b.is_deck(id) and LayoutLand.deck_banks(a, id) == LayoutLand.deck_banks(b, id) \
			and (not a.is_deck(id) or is_equal_approx(a.deck_water(id), b.deck_water(id)))
		if not same:
			differ.append("%s (%s %s floor %.2f / %s %s floor %.2f)" % [id, a.frame_of(id), a.cell_of(id), a.ground.room_floor(id),
				b.frame_of(id), b.cell_of(id), b.ground.room_floor(id)])
	# (A check that SAMPLE rooms were picked stood here until 2026-10-08: the loop above ends on nothing else.)
	print("  %d rooms picked over %d levels" % [picked.size(), levels.size()])
	check(differ.is_empty(), "the %d rooms stand, rise and deck the same%s" % [picked.size(),
		"" if differ.is_empty() else ": " + ", ".join(differ.slice(0, 10))])

static func same_transform(a: Transform3D, b: Transform3D, tolerance: float = 0.001) -> bool:
	return a.origin.distance_to(b.origin) <= tolerance and a.basis.x.distance_to(b.basis.x) <= tolerance \
		and a.basis.y.distance_to(b.basis.y) <= tolerance and a.basis.z.distance_to(b.basis.z) <= tolerance
