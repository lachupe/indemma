class_name BakeFolder
extends RefCounted
const LapSpy_bake_folder = preload("res://tools/lap_spy.gd")

# The environment overrides, registered here alone (ENVIRONMENT says what each does):
#   MUME_WORLD_FINE=DIR   a trial bake's folder: every bake file is read from DIR instead of data/world (DIR without a world.json
#                         is no bake: the surface does not load). the quick gate's trial sets it.
#   INDEMMA_HEIGHTS=off    the story off: HeightStory reads no heights.json (the bake's Godot inputs are made on the unlifted
#                         layout). The floors the land carries are still the folder's heights.json (WorldSurface.load_fine()).
#   MUME_CUTS=off         reads no cuts.bin (the before of a look at the faces on the same bake).
#   MUME_WATER=off|sheets draws no water, or the sheets without the steps' falls (WaterReaches; the before of a capture).
#
# Every JSON file of the bake the game reads is read from its binary twin (WorldPack, FEAT.519: NAME.var beside NAME.json).
# The parsed world.json is the caller's own copy (WorldSurface writes into it); the parsed heights.json is SHARED, kept by
# WorldPack.cached() so the loader's two readers (HeightStory.read(), WorldSurface.load_fine()) parse it once: read it, never
# write into it. Any thread.

const DATA: String = "res://data/world"
const WORLD: String = "world.json"
const HEIGHTS: String = "heights.json"
const MASSIFS: String = "massifs.json"
const SEA_MASK: String = "sea_mask.json"
const SIDE_BANKS: String = "side_banks.json"
## The bake's files the loader names itself, not through world.json's `file`s (the lint's names besides world.json's own).
const NAMED: Array[String] = [WORLD, HEIGHTS, MASSIFS, SEA_MASK]

const CAVE_SHELL: String = "cave_shell.bin"
const ROOM_TILES: String = "room_tiles.bin"
const FLOOR_PICTURES: String = "floor_pictures.bin"
const WAYS: String = "ways.json.gz"
const FRONT_STAIRS: String = "front_stairs.json"
const MOUTH_SEATS: String = "mouth_seats.json"
const ROOM_FLOORS: String = "room_floors.json"
const FRAME_LAND: String = "frame_land.bin"
const PEOPLE: String = "people.json"
const EDGES: String = "edges.json.gz"
const SIDE_PIECES: String = "side_pieces.bin"
const SIDE_WAYS: String = "side_ways.json.gz"
const ROOMS: String = "rooms.json.gz"
const PLAY_ZONES: String = "play_zones.json"
const PEOPLE_FLOORS: String = "people_floors.json"
const FEATURES: String = "features.json.gz"
const ROOM_NOTES: String = "room_notes.json.gz"
const LAYOUT: String = "layout.var"
const OVERLAY: String = "overlay.var"
const MAP_TABLE: String = "map.var"
const MAP_FILES: Array[String] = [CAVE_SHELL, WAYS, FRONT_STAIRS, MOUTH_SEATS, ROOM_FLOORS, FRAME_LAND, PEOPLE, EDGES, SIDE_PIECES, SIDE_WAYS,
	ROOMS, PLAY_ZONES, PEOPLE_FLOORS, FEATURES, ROOM_NOTES, LAYOUT, OVERLAY]

const WORLD_FINE_ENV: String = "MUME_WORLD_FINE"
const HEIGHTS_ENV: String = "INDEMMA_HEIGHTS"
const CUTS_ENV: String = "MUME_CUTS"
const GROUND_SURFACE_ENV: String = "MUME_GROUND_SURFACE"
const WATER_ENV: String = "MUME_WATER"
## Every environment variable that changes which bake files are read or drawn, and what it does.
const ENVIRONMENT: Dictionary[String, String] = {
	WORLD_FINE_ENV: "a trial bake's folder: every bake file is read from it instead of data/world",
	HEIGHTS_ENV: "off: the story off (HeightStory reads no heights.json)",
	CUTS_ENV: "off: read no cuts.bin",
	GROUND_SURFACE_ENV: "off: the land without the ground pictures (LandBind.ground_maps())",
	WATER_ENV: "off: draw no water; sheets: the sheets without the falls (WaterReaches)",
}

## The trial bake's folder, MUME_WORLD_FINE as given; "" when unset.
static func trial() -> String:
	LapSpy_bake_folder.lap("bake_folder:65")
	return OS.get_environment(WORLD_FINE_ENV)

## The one folder the bake's files are read from: the trial bake's (trial()), else data/world.
static func folder() -> String:
	LapSpy_bake_folder.lap("bake_folder:69")
	var named: String = trial()
	LapSpy_bake_folder.lap("bake_folder:70")
	return named if not named.is_empty() else DATA

static func baking(file: String) -> String:
	LapSpy_bake_folder.lap("bake_folder:73")
	return folder().path_join(file)

## world.json in `in_folder` (folder() when "").
static func world_path(in_folder: String = "") -> String:
	LapSpy_bake_folder.lap("bake_folder:77")
	return (in_folder if not in_folder.is_empty() else folder()).path_join(WORLD)

## The world.json at `path` (folder()'s when "") as parsed (the caller's own copy), null where there is none or it does not parse.
static func read_world(path: String = "") -> Variant:
	LapSpy_bake_folder.lap("bake_folder:81")
	var parsed: Variant = WorldPack.cached(path if not path.is_empty() else world_path())
	LapSpy_bake_folder.lap("bake_folder:82")
	return (parsed as Dictionary).duplicate(true) if parsed is Dictionary else parsed

## heights.json in `in_folder` (folder() when "").
static func heights_path(in_folder: String = "") -> String:
	LapSpy_bake_folder.lap("bake_folder:86")
	return (in_folder if not in_folder.is_empty() else folder()).path_join(HEIGHTS)

## The heights.json at `path` as parsed, SHARED (read only), null where there is none or it does not parse.
static func read_heights(path: String) -> Variant:
	LapSpy_bake_folder.lap("bake_folder:90")
	return WorldPack.cached(path)

## heights.json of `in_folder` (folder() when "") as parsed: read_heights(heights_path(in_folder)).
static func heights_of(in_folder: String = "") -> Variant:
	LapSpy_bake_folder.lap("bake_folder:94")
	return read_heights(heights_path(in_folder))

## Whether the bake's story is read (INDEMMA_HEIGHTS is not off). Any other value is no longer read (BAKE.1: the story is the
## folder's heights.json) and is said once.
static func story_on() -> bool:
	LapSpy_bake_folder.lap("bake_folder:99")
	var given: String = OS.get_environment(HEIGHTS_ENV)
	LapSpy_bake_folder.lap("bake_folder:100")
	if given.to_lower() == "off":
		LapSpy_bake_folder.lap("bake_folder:101")
		return false
	LapSpy_bake_folder.lap("bake_folder:102")
	if not given.is_empty():
		LapSpy_bake_folder.lap("bake_folder:103")
		push_warning("%s=%s is not read: the story is the bake folder's heights.json (MUME_WORLD_FINE for a trial; off for none)" % [HEIGHTS_ENV, given])
	LapSpy_bake_folder.lap("bake_folder:104")
	return true

## Whether cuts.bin is read (MUME_CUTS is not off).
static func cuts_on() -> bool:
	LapSpy_bake_folder.lap("bake_folder:108")
	return OS.get_environment(CUTS_ENV).to_lower() != "off"

static func ground_surface_on() -> bool:
	LapSpy_bake_folder.lap("bake_folder:111")
	return OS.get_environment(GROUND_SURFACE_ENV).to_lower() != "off"

## MUME_WATER as given, lower case ("" when unset; "off", "sheets").
static func water_mode() -> String:
	LapSpy_bake_folder.lap("bake_folder:115")
	return OS.get_environment(WATER_ENV).to_lower()

## Every file name a world.json names (its `file`, `runs` and `document` values, at any depth) with NAMED: what the bake folder
## holds for the loader, which the lint holds to this file.
static func baked_names(world: Variant) -> PackedStringArray:
	LapSpy_bake_folder.lap("bake_folder:120")
	var names: PackedStringArray = PackedStringArray(NAMED)
	LapSpy_bake_folder.lap("bake_folder:121")
	var stack: Array = [world]
	LapSpy_bake_folder.lap("bake_folder:122")
	while not stack.is_empty():
		LapSpy_bake_folder.lap("bake_folder:123")
		var at: Variant = stack.pop_back()
		LapSpy_bake_folder.lap("bake_folder:124")
		if at is Dictionary:
			LapSpy_bake_folder.lap("bake_folder:125")
			for key: Variant in at:
				LapSpy_bake_folder.lap("bake_folder:126")
				var value: Variant = (at as Dictionary)[key]
				LapSpy_bake_folder.lap("bake_folder:127")
				if str(key) in ["file", "runs", "document"] and value is String and not (value as String).is_empty() and not names.has(value):
					LapSpy_bake_folder.lap("bake_folder:128")
					names.append(value)
				elif value is Dictionary or value is Array:
					LapSpy_bake_folder.lap("bake_folder:130")
					stack.append(value)
		elif at is Array:
			LapSpy_bake_folder.lap("bake_folder:132")
			stack.append_array(at)
	LapSpy_bake_folder.lap("bake_folder:133")
	return names

## A baked file's bytes, deflated by the tool, inflated to `size`; empty where it is missing or does not inflate to that size.
static func inflate(path: String, size: int) -> PackedByteArray:
	LapSpy_bake_folder.lap("bake_folder:137")
	var packed: PackedByteArray = FileAccess.get_file_as_bytes(path)
	LapSpy_bake_folder.lap("bake_folder:138")
	if packed.is_empty():
		LapSpy_bake_folder.lap("bake_folder:139")
		return PackedByteArray()
	LapSpy_bake_folder.lap("bake_folder:140")
	var bytes: PackedByteArray = packed.decompress(size, FileAccess.COMPRESSION_DEFLATE)
	LapSpy_bake_folder.lap("bake_folder:141")
	return bytes if bytes.size() == size else PackedByteArray()
