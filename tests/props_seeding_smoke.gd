# tier: map
extends "res://tests/test_support.gd"

# The props MapOverlay works out for every room of a real map, under the layers that ship with the project
# (OverlayMerge.stack("")): room_props(), room_items() and seeded_items() are asked of every room, and the rules that any
# correct map keeps are checked: the map has its rooms, some rooms hold seeded accents (the random draws run), and
# room_items() holds them too (the overlay has its seeding).
#
#   ./run.sh --headless --script tests/props_seeding_smoke.gd -- --map=$(tools/store_paths.py map)
#   ./run.sh --headless --script tests/props_seeding_smoke.gd -- --map=... --dump   (the full dump, one room to a line, for
#       tools/props_census.py or to diff two runs by hand)
#
# It was props_golden_smoke until 2026-10-24: a record of every room's props, red on every intended change and accepted
# by hand again and again; snapshot checks are removed, not re-recorded (the user, 2026-10-21). An identity proof for a
# refactor is tools/room_fingerprint.gd --against.

const DUMP_FILE: String = "user://props_dump.txt"

var failed: bool = false

func run() -> void:
	var map_path: String = ""
	var always_dump: bool = false
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="):
			map_path = argument.trim_prefix("--map=")
		elif argument == "--dump":
			always_dump = true
	if map_path.is_empty():
		skip("no --map= given: the props are asked of a real map")
		return
	var catalogue := MapCatalogue.new()
	check(catalogue.load_map(map_path), "The map loads: " + catalogue.error)
	check(RoomProps.load_rules(), "The prop rules load: " + RoomProps.error)
	var overlay := MapOverlay.new()
	# Given its seeding as the game's overlays are (MapOverlay.seeding); room_items() holding none fails below by name.
	overlay.seeding = RoomSeeding.seeded_items
	check(OverlayMerge.load_files(overlay, OverlayMerge.stack(""), catalogue), "The shipped layers load: " + overlay.error)
	var ids: Array = catalogue.rooms.keys()
	ids.sort_custom(func(a: Variant, b: Variant) -> bool: return str(a).naturalnocasecmp_to(str(b)) < 0)
	var started: int = Time.get_ticks_msec()
	var lines: PackedStringArray = []
	var seeded_rooms: int = 0
	var item_count: int = 0
	var seeded_in_items: int = 0
	for key: Variant in ids:
		var id: String = str(key)
		var props: Array[String] = overlay.room_props(catalogue, id)
		var items: Array[Dictionary] = overlay.room_items(catalogue, id)
		# Asked of RoomSeeding itself, where the draw lives since phase 3D, rather than through the overlay.
		var seeded: Array[Dictionary] = RoomSeeding.seeded_items(overlay, catalogue, id, overlay.resolve(catalogue, id))
		item_count += items.size()
		for item: Dictionary in items:
			if item.get("origin") == "seeded":
				seeded_in_items += 1
		lines.append("%s\t%s\t%s\t%s" % [id, JSON.stringify(props, "", true), JSON.stringify(items, "", true),
			JSON.stringify(seeded, "", true)])
		if not seeded.is_empty():
			seeded_rooms += 1
	var dump: String = "\n".join(lines) + "\n"
	var digest: String = dump.sha256_text()
	print("props_seeding: %d rooms, %d items, %d rooms with seeded accents, %d ms; sha256 %s"
		% [ids.size(), item_count, seeded_rooms, Time.get_ticks_msec() - started, digest])
	check(ids.size() > 1000, "The map has its rooms")
	check(seeded_rooms > 0, "Some rooms hold seeded accents, so the random draws are covered")
	# An overlay that has lost its seeding (a build site that does not give it one, once the overlay is handed
	# its seeding rather than naming RoomSeeding: package 3D2) still draws the accents above, asked directly, but
	# its room_items() hold none. Said here on its own, so that loss is named rather than only a hash differing.
	check(seeded_in_items > 0, "room_items() holds the seeded accents too (%d of them): the overlay has its seeding" % seeded_in_items)
	if always_dump:
		var out := FileAccess.open(DUMP_FILE, FileAccess.WRITE)
		if out != null:
			out.store_string(dump)
			out.close()
			print("props_seeding: the full dump is in " + ProjectSettings.globalize_path(DUMP_FILE))
	print("PASS: every room's props asked; seeded accents drawn and held" if not failed else "FAIL: props seeding")
	end_test(1 if failed else 0)
