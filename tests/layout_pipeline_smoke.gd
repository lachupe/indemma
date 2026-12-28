# tier: map own
extends "res://tests/test_support.gd"

const SeedMaps = preload("res://tests/seed_maps.gd")
const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")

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
		print("  layout and baked deck checks need --map")
	else:
		check_pipeline(map_path)
		check_baked_decks(map_path)
	print("Layout pipeline smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func check_failure() -> void:
	var opts := LayoutPipeline.Options.new()
	var result: LayoutPipeline.LayoutResult = LayoutPipeline.load("res://tests/no_such_map", [], opts)
	check(not result.error.is_empty(), "a missing map fails: %s" % result.error)
	LayoutPipeline.commit(result)
	check(LayoutPipeline.fingerprint(result).is_empty(), "a failed load has no fingerprint")

func check_chunks() -> void:
	var cases: Dictionary[String, String] = {"plain": synthetic_map(),
		"a room without coordinates": synthetic_map().replace("coord 10 1 0\n", ""),
		"a duplicate id": synthetic_map().replace("id 1500\n", "id 1499\n")}
	for name: String in cases:
		var path: String = test_path("chunks_%s" % name.replace(" ", "_"))
		SeedMaps.write(path, cases[name], synthetic_markers())
		var whole := MapCatalogue.new()
		var read_whole: bool = whole.load_map(path, Callable(), false)
		var chunked := MapCatalogue.new()
		var read_chunked: bool = chunked.load_map(path, Callable(), true)
		var same: bool = read_whole == read_chunked and whole.error == chunked.error \
			and var_to_bytes([whole.room_table.records(), whole.markers, whole.mob_marks, whole.warnings, whole.xml_version,
				whole.source_hash, whole.fingerprint_census]) == var_to_bytes([chunked.room_table.records(), chunked.markers,
				chunked.mob_marks, chunked.warnings, chunked.xml_version, chunked.source_hash, chunked.fingerprint_census])
		check(same and read_whole == (name == "plain"), "the parallel reading of %s is the serial one's: %s %s" % [name,
			"read" if read_whole else "fails", whole.error])
		SeedMaps.remove(path)

static func synthetic_map() -> String:
	var rooms: PackedStringArray = []
	for n: int in range(2500):
		var exits: Dictionary = {}
		if n + 1 < 2500: exits["east"] = str(n + 1)
		if n > 0: exits["west"] = str(n - 1)
		rooms.append(SeedMaps.room(str(n), "", "Room & %d" % n, Vector3i(n % 50, floori(n / 50.0), 0), "FIELD", exits,
			[["description", "Room %d lies %s.\n" % [n, "far and wide ".repeat(40)]]]))
	return SeedMaps.join(rooms)

static func synthetic_markers() -> String:
	var marks: PackedStringArray = []
	for n: int in range(0, 2500, 100):
		marks.append("marker\n  type TEXT\n  class MOB\n%s  pos1 %d %d 0\n  text Mob %d\n" % ["  angle 30\n" if n % 200 == 0 else "",
			(n % 50) * 100, floori(n / 50.0) * 100, n])
		if n % 300 == 0:
			marks.append("marker\n  type ARROW\n  class GENERIC\n  pos1 %d %d 0\n  pos2 %d %d 0\n" % [(n % 50) * 100,
				floori(n / 50.0) * 100, (n % 50) * 100 + 250, floori(n / 50.0) * 100 + 50])
	return "\n".join(marks)

func differing(a: LayoutPipeline.LayoutResult, b: LayoutPipeline.LayoutResult) -> String:
	var found: PackedStringArray = []
	for id: StringName in SpaceRead.space_ids(a.layout):
		if found.size() < 6 and str(a.layout.frame_transform(id)) != str(b.layout.frame_transform(id)):
			found.append("space %s %s / %s" % [id, a.layout.frame_transform(id).origin, b.layout.frame_transform(id).origin])
	for key: Variant in a.catalogue.room_table.ids():
		var id: String = str(key)
		if found.size() >= 6:
			break
		var one: String = "%s %s %.3f %.3f %s" % [a.layout.frame_of(id), a.layout.cell_of(id), a.layout.ground.room_floor(id), a.layout.ground.raise_of(id), RectIndex.room_transform(a.layout, id).origin]
		var two: String = "%s %s %.3f %.3f %s" % [b.layout.frame_of(id), b.layout.cell_of(id), b.layout.ground.room_floor(id), b.layout.ground.raise_of(id), RectIndex.room_transform(b.layout, id).origin]
		if one != two:
			found.append("%s: %s / %s" % [id, one, two])
	return "" if found.is_empty() else ": " + "; ".join(found)

func pipeline_load(map_path: String, surface: WorldSurfaceScript, parallel: bool = true,
		prepare: bool = false) -> LayoutPipeline.LayoutResult:
	var opts := LayoutPipeline.Options.new()
	opts.surface = surface
	opts.parallel = parallel
	opts.prepare_vertical = prepare
	opts.seeding = RoomSeeding.seeded_items
	if prepare:
		LayoutPipeline.warm()
	var worker := Thread.new()
	worker.start(func() -> LayoutPipeline.LayoutResult: return LayoutPipeline.load(map_path, [], opts))
	var result: LayoutPipeline.LayoutResult = worker.wait_to_finish()
	LayoutPipeline.commit(result)
	return result

func check_pipeline(map_path: String) -> void:
	var first: LayoutPipeline.LayoutResult = pipeline_load(map_path, null)
	check(first.error.is_empty(), "LayoutPipeline.load() reads %s %s" % [map_path, first.error])
	if not first.error.is_empty():
		return
	print("  pipeline timings (land read): %s" % first.timings)
	var print_first: String = LayoutPipeline.fingerprint(first)
	check(first.catalogue.layout == first.layout, "commit() leaves the layout the catalogue's")
	check(first.catalogue.has_meta(WayRecords.LAID_MAP), "load() marks the catalogue for baked way records")
	check(first.layout.has_land() == MapBake.fits(first.surface, first.catalogue), "the layout uses the land when it fits the map")
	check_fingerprint(first, print_first)
	check_second(map_path, first, print_first)
	check_serial(map_path, first)
	check_relayout(first, print_first)

func check_fingerprint(first: LayoutPipeline.LayoutResult, print_first: String) -> void:
	var held_lines: PackedStringArray = LayoutPipeline.fingerprint_lines(first)
	check(not held_lines.is_empty() and ("\n".join(held_lines) + "\n").sha256_text() == print_first,
		"the fingerprint is the SHA-256 of fingerprint_lines(), one newline after each line")
	check(LayoutPipeline.fingerprint_lines(first, func(id: String) -> String: return id) == held_lines,
		"fingerprint_lines() through an identity `rename` is the lines of none")

func check_second(map_path: String, first: LayoutPipeline.LayoutResult, print_first: String) -> void:
	var second: LayoutPipeline.LayoutResult = pipeline_load(map_path, first.surface, true, true)
	check(second.error.is_empty(), "the second load reads the map %s" % second.error)
	if not second.error.is_empty():
		return
	print("  pipeline timings (land kept, the ways worked out): %s" % second.timings)
	check(is_same(second.surface, first.surface), "the result carries the kept land on")
	check(not (second.vertical.get("seating", []) as Array).is_empty(), "load() prepares seating for spaces entered up or down")
	check(bool(second.vertical.get("used", false)), "commit() takes the ways load() worked out")
	var stable: bool = LayoutPipeline.fingerprint(second) == print_first
	check(stable, "the fingerprint is stable across two loads with the vertical ways prepared on the second%s"
		% ("" if stable else differing(first, second)))
	print("  ways worked out on the loader's thread in %d ms, seated in %.1f ms" % [int(second.timings.get("seat_ms", -1)),
		second.layout.seat_ms])

func check_relayout(first: LayoutPipeline.LayoutResult, print_first: String) -> void:
	var opts := LayoutPipeline.Options.new()
	opts.share_from = first.layout
	opts.check_edits = false
	var worker := Thread.new()
	var started: int = Time.get_ticks_msec()
	worker.start(func() -> LayoutPipeline.LayoutResult: return LayoutPipeline.relayout(first.catalogue, first.overlay, opts))
	var relaid: LayoutPipeline.LayoutResult = worker.wait_to_finish()
	LayoutPipeline.commit(relaid)
	print("  relayout() in %d ms: %s" % [Time.get_ticks_msec() - started, relaid.timings])
	check(relaid.error.is_empty() and first.catalogue.layout == relaid.layout, "relayout() and commit() make the new layout the catalogue's")
	check(relaid.layout.has_land() == first.layout.has_land(), "relayout() stands the rooms on the land the loaded layout had")
	check(relaid.layout.version >= first.layout.version, "relayout() carries the layout's version on (%d, %d)" %
		[relaid.layout.version, first.layout.version])
	check(LayoutPipeline.fingerprint(relaid) == print_first, "relayout() has the load's fingerprint")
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

func check_serial(map_path: String, first: LayoutPipeline.LayoutResult) -> void:
	var serial: LayoutPipeline.LayoutResult = pipeline_load(map_path, null, false)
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
	var on_pool: Dictionary = SpaceElevation.solve(first.catalogue, first.overlay, first.layout, true)
	var alone: Dictionary = SpaceElevation.solve(first.catalogue, first.overlay, first.layout, false)
	check(solve_bytes(on_pool) == solve_bytes(alone), "SpaceElevation.solve() gives the same heights, records, groups and ways with its words read on the pool")
	check_memo_owner(first.catalogue, first.overlay)

func check_memo_owner(map: MapCatalogue, overlay: MapOverlay) -> void:
	var id: String = ""
	for key: Variant in map.room_table.ids():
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

func loaded_bytes(result: LayoutPipeline.LayoutResult) -> Dictionary:
	var map: MapCatalogue = result.catalogue
	var layout: MapLayout = result.layout
	var ground: GroundInput = GroundInput.of(result.catalogue, result.layout, result.overlay)
	var water: Dictionary = layout.get_meta("water_flow", {}) if layout.has_meta("water_flow") else {}
	var ground_under: PackedFloat64Array = []
	for id: String in map.room_table.ids():
		ground_under.append(layout.ground.ground_under(id))
	return {
		"rooms": var_to_bytes(map.room_table.records()),
		"markers": var_to_bytes(map.markers), "mob_marks": var_to_bytes(map.mob_marks), "warnings": var_to_bytes(map.warnings),
		"xml_version": var_to_bytes(map.xml_version), "source_hash": var_to_bytes(map.source_hash),
		"fingerprints_carried": var_to_bytes(map.fingerprints_carried()), "census": var_to_bytes(map.fingerprint_census),
		"keys": var_to_bytes(keys_of(map)),
		"layout_versions": var_to_bytes([layout.version, layout.elevation_version, layout.surface_version]),
		"elevation_groups": var_to_bytes(layout.elevation_groups), "water": var_to_bytes(water.get("flows", {})),
		"ground_under": var_to_bytes(ground_under),
		"ground_offsets": var_to_bytes(ground.offsets if ground != null else {}),
		"ground_cells": var_to_bytes(ground.cells if ground != null else {}),
		"ground_sensitive": var_to_bytes(ground.sensitive if ground != null else {}),
		"ground_table": var_to_bytes(table_bytes(ground.table if ground != null else null)),
		"stale": var_to_bytes(result.stale), "dead": var_to_bytes(result.dead),
	}

func table_bytes(table: GroundTable) -> Array:
	if table == null:
		return []
	return [table.version, table.ids, table.rows, table.rects, table.colours, table.kinds, table.roads, table.secret,
		table.secret_sides, table.ranks, table.rank_count, table.level_rooms, table.rank_of]

func keys_of(map: MapCatalogue) -> PackedStringArray:
	var keys: PackedStringArray = []
	for id: String in map.room_table.ids():
		keys.append(map.stable_key(id))
	return keys

func solve_bytes(solved: Dictionary) -> PackedByteArray:
	var counts: Dictionary = (solved["counts"] as Dictionary).duplicate()
	for key: String in counts.keys():
		if key.begins_with("ms"):
			counts.erase(key)
	return var_to_bytes([solved["heights"], solved["records"], solved["groups"], solved["ways"], counts])

func stage_ratios(parallel: Dictionary, serial: Dictionary) -> String:
	var parts: PackedStringArray = []
	for key: String in serial:
		parts.append("%s %d/%d" % [key, int(parallel.get(key, 0)), int(serial[key])])
	return ", ".join(parts)

func check_baked_decks(map_path: String) -> void:
	var baked: BakedMapLoad.Loaded = open_baked_map(map_path)
	if not baked.error.is_empty():
		return
	var layout: MapLayout = baked.layout
	var decks: Dictionary[String, bool] = {}
	for id: String in baked.catalogue.room_table.ids():
		var deck: String = layout.ground.deck_over(id)
		if deck.is_empty():
			continue
		var valid: bool = deck != id and layout.room_table.has(deck) and layout.has_ground_record(deck)
		check(valid, "room %s names a distinct baked deck room (%s)" % [id, deck])
		if valid:
			decks[deck] = true
	check(not decks.is_empty(), "the baked map exercises deck rows")
	var banks: int = 0
	for deck: String in decks:
		for side: int in Grid.SIDES.size():
			var abutting: Array = layout.ground.abutting(deck, side)
			if abutting.is_empty():
				continue
			var neighbours: Array = layout.beside(deck, side)
			for bank: String in abutting:
				check(bank in neighbours and layout.has_ground_record(bank),
					"deck %s has its baked bank %s across its %s side" % [deck, bank, Grid.SIDES[side]])
				banks += 1
	check(banks > 0, "the baked decks exercise bank rows")
