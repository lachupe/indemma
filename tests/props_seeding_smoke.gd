# tier: map
# world: readonly
extends "res://tests/test_support.gd"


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
	check(RoomProps.load_rules(), "The prop rules load: " + RoomProps.error)
	var laid: BakedMapLoad.Loaded = open_baked_map(map_path)
	if not laid.error.is_empty():
		end_test(1)
		return
	var catalogue: MapCatalogue = laid.catalogue
	var overlay: MapOverlay = laid.overlay
	var ids: Array = catalogue.room_table.ids()
	if always_dump:
		ids.sort_custom(func(a: Variant, b: Variant) -> bool: return str(a).naturalnocasecmp_to(str(b)) < 0)
	var started: int = Time.get_ticks_msec()
	var lines: PackedStringArray = []
	var seeded_rooms: int = 0
	var item_count: int = 0
	var seeded_in_items: int = 0
	var strewn_inside: Array[String] = []
	var inside_kept: int = 0
	var cave_strewn: int = 0
	for key: Variant in ids:
		var id: String = str(key)
		var props: Array[String] = overlay.room_props(catalogue, id)
		var items: Array[Dictionary] = overlay.room_items(catalogue, id)
		var seeded: Array[Dictionary] = RoomSeeding.seeded_items(overlay, catalogue, id, overlay.resolve(catalogue, id))
		item_count += items.size()
		for item: Dictionary in seeded:
			if not BakedRooms.indoor(catalogue, id):
				continue
			if BakedRooms.flag(catalogue, id, "cave"):
				cave_strewn += 1
			elif NatureKit.is_open_air(str(item["prop"])):
				strewn_inside.append("%s %s" % [id, item["prop"]])
			else:
				inside_kept += 1
		for item: Dictionary in items:
			if item.get("origin") == "seeded":
				seeded_in_items += 1
		if always_dump:
			lines.append("%s\t%s\t%s\t%s" % [id, JSON.stringify(props, "", true), JSON.stringify(items, "", true),
			JSON.stringify(seeded, "", true)])
		if not seeded.is_empty():
			seeded_rooms += 1
	print("props_seeding: %d rooms, %d items, %d rooms with seeded accents, %d ms"
		% [ids.size(), item_count, seeded_rooms, Time.get_ticks_msec() - started])
	check(strewn_inside.is_empty(), "No log, stump, stone, plant or fence of the region lies in a built room: %d do, %s" % [strewn_inside.size(), strewn_inside.slice(0, 6)])
	check(inside_kept > 0, "Built rooms keep the crates and pots of their region")
	print("accents kept in built rooms: %d, in caves: %d" % [inside_kept, cave_strewn])
	check(seeded_rooms > 0, "Some rooms hold seeded accents, so the random draws are covered")
	check(seeded_in_items > 0, "room_items() holds the seeded accents too (%d of them): the overlay has its seeding" % seeded_in_items)
	if always_dump:
		var out := FileAccess.open(DUMP_FILE, FileAccess.WRITE)
		if out != null:
			out.store_string("\n".join(lines) + "\n")
			out.close()
			print("props_seeding: the full dump is in " + ProjectSettings.globalize_path(DUMP_FILE))
	print("PASS: every room's props asked; seeded accents drawn and held" if not failed else "FAIL: props seeding")
	end_test(1 if failed else 0)
