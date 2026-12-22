class_name BakeFolder
extends RefCounted

# A bake is one folder (BAKE.1 of the 2026-10-28 review; docs/tasks/optimize/PLAN.md, R1): every file of the world bake --
# world.json, the images and documents it names, heights.json, ledges.json, massifs.json, sea_mask.json -- is read from
# folder(), the trial bake's (MUME_WORLD_FINE) or data/world, never some from one and some from the other. A trial folder is
# a complete bake (tools/world_bake.py --out writes every file; tools/height_quick_world.sh and bake/release.sh --out
# make one); one that lacks a file loads without it, it never borrows data/world's. This is the one resolver of the folder,
# the one reader of world.json and heights.json, and the one reader of the bake's environment overrides
# (tests/architecture_smoke.gd, kind `bake_read`; tests/bake_folder_smoke.gd holds the readers to the folder).
#
# The environment overrides, registered here alone (ENVIRONMENT says what each does):
#   MUME_WORLD_FINE=DIR   a trial bake's folder: every bake file is read from DIR instead of data/world (DIR without a world.json
#                         is no bake: the surface does not load). tests/run_all.sh --bake=quick and the quick gate's trial set it.
#   INDEMMA_HEIGHTS=off    the story off: HeightStory reads no heights.json (the bake's Godot inputs are made on the unlifted
#                         layout). The floors the land carries are still the folder's heights.json (WorldSurface.load_fine()).
#   MUME_CUTS=off         reads no cuts.bin (the before of a look at the faces on the same bake).
#   MUME_LAND_PAINT=off   reads no paint (the land as before R6, LandPaint).
#   MUME_WATER=off|sheets draws no water, or the sheets without the steps' falls (WaterReaches; the before of a capture).
#
# Every JSON file of the bake the game reads is read from its binary twin (WorldPack, FEAT.519: NAME.var beside NAME.json).
# The parsed world.json is the caller's own copy (WorldSurface writes into it); the parsed heights.json is SHARED, kept by
# WorldPack.cached() so the loader's two readers (HeightStory.read(), WorldSurface.load_fine()) parse it once: read it, never
# write into it. Any thread.

const DATA: String = "res://data/world"
const WORLD: String = "world.json"
const HEIGHTS: String = "heights.json"
const LEDGES: String = "ledges.json"
const MASSIFS: String = "massifs.json"
const SEA_MASK: String = "sea_mask.json"
## The bake's files the loader names itself, not through world.json's `file`s (the lint's names besides world.json's own).
const NAMED: Array[String] = [WORLD, HEIGHTS, LEDGES, MASSIFS, SEA_MASK]

const CAVE_SHELL: String = "cave_shell.bin"
const ROOM_TILES: String = "room_tiles.bin"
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
const FEATURES: String = "features.json.gz"
const ROOM_NOTES: String = "room_notes.json.gz"
const LAYOUT: String = "layout.var"
const OVERLAY: String = "overlay.var"
const MAP_TABLE: String = "map.var"
const MAP_FILES: Array[String] = [CAVE_SHELL, WAYS, FRONT_STAIRS, MOUTH_SEATS, ROOM_FLOORS, FRAME_LAND, PEOPLE, EDGES, SIDE_PIECES, SIDE_WAYS,
	ROOMS, PLAY_ZONES, FEATURES, ROOM_NOTES, LAYOUT, OVERLAY]

const WORLD_FINE_ENV: String = "MUME_WORLD_FINE"
const HEIGHTS_ENV: String = "INDEMMA_HEIGHTS"
const CUTS_ENV: String = "MUME_CUTS"
const PAINT_ENV: String = "MUME_LAND_PAINT"
const GROUND_SURFACE_ENV: String = "MUME_GROUND_SURFACE"
const WATER_ENV: String = "MUME_WATER"
const UNBAKED_ENV: String = "INDEMMA_UNBAKED"
const UNBAKED_READ: String = "BakeFolder: a map that never went through the bake was read"
const UNBAKED_TOLD: StringName = &"bake_folder_unbaked_told"
## Every environment variable that changes which bake files are read or drawn, and what it does.
const ENVIRONMENT: Dictionary[String, String] = {
	WORLD_FINE_ENV: "a trial bake's folder: every bake file is read from it instead of data/world",
	HEIGHTS_ENV: "off: the story off (HeightStory reads no heights.json)",
	CUTS_ENV: "off: read no cuts.bin",
	PAINT_ENV: "off: read no paint (LandPaint)",
	GROUND_SURFACE_ENV: "off: the land without the ground pictures (LandBind.ground_maps())",
	WATER_ENV: "off: draw no water; sheets: the sheets without the falls (WaterReaches)",
	UNBAKED_ENV: "the empty bake folder a test's map with none reads (tests/test_support.gd): each such read is an error naming the two ways to bake the map, and fails the test",
}

## The trial bake's folder, MUME_WORLD_FINE as given; "" when unset.
static func trial() -> String:
	return OS.get_environment(WORLD_FINE_ENV)

## The one folder the bake's files are read from: the trial bake's (trial()), else data/world.
static func folder() -> String:
	var named: String = trial()
	return named if not named.is_empty() else DATA

static func of_map(catalogue: Object) -> String:
	var map: MapCatalogue = catalogue as MapCatalogue
	if map == null:
		return ""
	if not map.bake_folder.is_empty():
		return map.bake_folder
	var unbaked: String = OS.get_environment(UNBAKED_ENV)
	if not unbaked.is_empty():
		_tell_unbaked(map)
	return unbaked

static func _tell_unbaked(map: MapCatalogue) -> void:
	if map.has_meta(UNBAKED_TOLD):
		return
	map.set_meta(UNBAKED_TOLD, true)
	push_error(UNBAKED_READ + ": bake a made-up map with bake_made_up() (BakedFixture), open the real map with open_baked_map() (BakedMapLoad.open_map)")

static func baking(file: String) -> String:
	return folder().path_join(file)

static func in_map(catalogue: Object, file: String) -> String:
	var bake: String = of_map(catalogue)
	return "" if bake.is_empty() else bake.path_join(file)

## world.json in `in_folder` (folder() when "").
static func world_path(in_folder: String = "") -> String:
	return (in_folder if not in_folder.is_empty() else folder()).path_join(WORLD)

## The world.json at `path` (folder()'s when "") as parsed (the caller's own copy), null where there is none or it does not parse.
static func read_world(path: String = "") -> Variant:
	var parsed: Variant = WorldPack.cached(path if not path.is_empty() else world_path())
	return (parsed as Dictionary).duplicate(true) if parsed is Dictionary else parsed

## heights.json in `in_folder` (folder() when "").
static func heights_path(in_folder: String = "") -> String:
	return (in_folder if not in_folder.is_empty() else folder()).path_join(HEIGHTS)

## The heights.json at `path` as parsed, SHARED (read only), null where there is none or it does not parse.
static func read_heights(path: String) -> Variant:
	return WorldPack.cached(path)

## heights.json of `in_folder` (folder() when "") as parsed: read_heights(heights_path(in_folder)).
static func heights_of(in_folder: String = "") -> Variant:
	return read_heights(heights_path(in_folder))

## Whether the bake's story is read (INDEMMA_HEIGHTS is not off). Any other value is no longer read (BAKE.1: the story is the
## folder's heights.json) and is said once.
static func story_on() -> bool:
	var given: String = OS.get_environment(HEIGHTS_ENV)
	if given.to_lower() == "off":
		return false
	if not given.is_empty():
		push_warning("%s=%s is not read: the story is the bake folder's heights.json (MUME_WORLD_FINE for a trial; off for none)" % [HEIGHTS_ENV, given])
	return true

## Whether cuts.bin is read (MUME_CUTS is not off).
static func cuts_on() -> bool:
	return OS.get_environment(CUTS_ENV).to_lower() != "off"

## Whether the surface's paint is read (MUME_LAND_PAINT is not off).
static func paint_on() -> bool:
	return OS.get_environment(PAINT_ENV).to_lower() != "off"

static func ground_surface_on() -> bool:
	return OS.get_environment(GROUND_SURFACE_ENV).to_lower() != "off"

## MUME_WATER as given, lower case ("" when unset; "off", "sheets").
static func water_mode() -> String:
	return OS.get_environment(WATER_ENV).to_lower()

## Every file name a world.json names (its `file`, `runs` and `document` values, at any depth) with NAMED: what the bake folder
## holds for the loader, which the lint holds to this file.
static func baked_names(world: Variant) -> PackedStringArray:
	var names: PackedStringArray = PackedStringArray(NAMED)
	var stack: Array = [world]
	while not stack.is_empty():
		var at: Variant = stack.pop_back()
		if at is Dictionary:
			for key: Variant in at:
				var value: Variant = (at as Dictionary)[key]
				if str(key) in ["file", "runs", "document"] and value is String and not (value as String).is_empty() and not names.has(value):
					names.append(value)
				elif value is Dictionary or value is Array:
					stack.append(value)
		elif at is Array:
			stack.append_array(at)
	return names

## A baked file's bytes, deflated by the tool, inflated to `size`; empty where it is missing or does not inflate to that size.
static func inflate(path: String, size: int) -> PackedByteArray:
	var packed: PackedByteArray = FileAccess.get_file_as_bytes(path)
	if packed.is_empty():
		return PackedByteArray()
	var bytes: PackedByteArray = packed.decompress(size, FileAccess.COMPRESSION_DEFLATE)
	return bytes if bytes.size() == size else PackedByteArray()
