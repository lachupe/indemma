# tier: fast own
extends "res://tests/test_support.gd"

#   ./run.sh --headless --script tests/bake_folder_smoke.gd

const Step = preload("res://bake/steps/bake_step.gd")
const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const LayoutOrder = preload("res://tests/layout_order_smoke.gd")

const WIDE: int = 4
const DEEP: int = 3
const TEXELS: int = 2
const PER: int = 8
const HEIGHT: float = 7.0
const FINE: float = 7.25
const FLOOR: float = 123.25
const LEVEL: float = 5.5
const STYLE: String = "spires"
const SEA_CELL := Vector2i(1, 2)
const LAND_CELL := Vector2i(2, 0)
const BANK: String = "cut"

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var root: String = ProjectSettings.globalize_path(test_path("bake_folder_smoke"))
	var trial: String = root.path_join("trial")
	write_bake(trial)
	check_people_floors(trial)
	check_step_output(root)
	var before: String = OS.get_environment(BakeFolder.WORLD_FINE_ENV)
	var story_before: String = OS.get_environment(BakeFolder.HEIGHTS_ENV)
	OS.set_environment(BakeFolder.HEIGHTS_ENV, "")
	OS.set_environment(BakeFolder.WORLD_FINE_ENV, trial)
	check(BakeFolder.folder() == trial and BakeFolder.world_path() == trial.path_join("world.json")
		and BakeFolder.heights_path() == trial.path_join("heights.json"), "MUME_WORLD_FINE is the one folder: %s" % BakeFolder.folder())

	var surface := WorldSurfaceScript.new()
	surface.preview_ground = true
	check(surface.load_file(), "the trial bake loads: %s" % surface.error)
	check(surface.bake_dir == trial, "from the trial's folder: %s" % surface.bake_dir)
	check(surface.width == WIDE and surface.height == DEEP, "the trial's box: %d x %d" % [surface.width, surface.height])
	check(surface.baked != null and is_equal_approx(surface.baked.get_pixel(1, 1).r, HEIGHT), "height.bin is the trial's")
	check(surface.ground != null and surface.ground.get_pixel(0, 0).r8 == 11, "ground.bin is the trial's")
	check(surface.classes != null and surface.classes.get_pixel(0, 0).r8 == 22, "classes.bin is the trial's")
	check(surface.sea_mask != null and surface.sea_mask_current, "sea_mask.json and its image are the trial's, made from its classes.bin")
	check(surface.fine != null and is_equal_approx(surface.fine.get_pixel(3, 3).r, FINE), "height_fine.bin is the trial's: %s" % surface.fine_error)
	check(surface.heights_path == trial.path_join("heights.json")
		and is_equal_approx(float((surface.room_heights.get("1", {}) as Dictionary).get("floor", 0.0)), FLOOR), "heights.json's floors are the trial's")
	check(surface.owned_source == "data" and surface.owned_cells == WIDE * DEEP, "the surface's mask is the trial's: %d cells" % surface.owned_cells)
	check(surface.cuts != null, "cuts.bin is the trial's")
	check_land_facts(surface)
	surface.textures()
	check(surface.faces_texture != null, "faces.bin is the trial's")
	check(not surface.cover_cells.is_empty(), "cover.bin is the trial's")
	check(surface.massif_rooms.get("1", "") == STYLE, "massifs.json is the trial's")
	check(surface.plates.has("1"), "surface.json's plates are the trial's")
	check(surface.water_levels.size() == 2 and is_equal_approx(surface.water_levels[1], LEVEL) and surface.water_rooms.get("1", 0) == 1
		and not surface.water_chunks.is_empty(), "water.json and water.bin are the trial's")

	var story: HeightStory = HeightStory.read()
	check(story.loaded and story.path == surface.heights_path, "the story is the surface's heights.json: %s" % story.path)

	OS.set_environment(BakeFolder.HEIGHTS_ENV, "off")
	check(not HeightStory.read().loaded, "INDEMMA_HEIGHTS=off: no story")
	OS.set_environment(BakeFolder.HEIGHTS_ENV, "")

	check_refused(trial, "land_cells.bin", "land cells")
	check_refused(trial, "side_banks.var", "side banks")

	# A trial without a file loads without it: nothing is borrowed from data/world.
	DirAccess.remove_absolute(trial.path_join("massifs.json"))
	DirAccess.remove_absolute(WorldPack.twin_of(trial.path_join("massifs.json")))
	DirAccess.remove_absolute(trial.path_join("ground.bin"))
	var short := WorldSurfaceScript.new()
	check(short.load_file(), "a trial without massifs.json and ground.bin loads: %s" % short.error)
	check(short.ground == null and short.ground_texture == null, "ground.bin is a preview: not read unless preview_ground is set")
	check(short.massif_rooms.is_empty(), "with no massifs, none of data/world's")

	# A trial folder that holds no bake is no bake: the land does not load (it does not fall back on data/world).
	OS.set_environment(BakeFolder.WORLD_FINE_ENV, root.path_join("empty"))
	var none := WorldSurfaceScript.new()
	check(not none.load_file(), "MUME_WORLD_FINE without a world.json loads no land")

	OS.set_environment(BakeFolder.WORLD_FINE_ENV, before)
	OS.set_environment(BakeFolder.HEIGHTS_ENV, story_before)
	print("Bake folder smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func check_people_floors(folder: String) -> void:
	var map := MapCatalogue.new()
	map.bake_folder = folder
	var path: String = folder.path_join(BakeFolder.PEOPLE_FLOORS)
	store_json(path, {"rooms": {"1": {"zone": [[1, 2]]}}})
	PeopleFloor.read_ahead(map)
	store_json(path, {"rooms": {"2": {"zone": [[3, 4]]}}})
	check(PeopleFloor.of(map, "1") == {"zone": [[1.0, 2.0]]} and PeopleFloor.of(map, "2").is_empty(), "the loaded map keeps its people floors across a pack replacement")
	var fresh := MapCatalogue.new()
	fresh.bake_folder = folder
	check(PeopleFloor.of(fresh, "2") == {"zone": [[3.0, 4.0]]}, "a map opened without preparation reads the current floor")
	PeopleFloor.read_ahead(fresh)
	check(PeopleFloor.of(fresh, "1").is_empty() and PeopleFloor.of(fresh, "2") == {"zone": [[3.0, 4.0]]}, "a new load uses the new pack")
	fresh.bake_folder = folder.path_join("empty")
	check(PeopleFloor.of(fresh, "2").is_empty(), "a different folder cannot borrow the prepared floors")
	PeopleFloor.read_ahead(fresh)
	check(PeopleFloor.of(fresh, "2").is_empty(), "a pack without people floors supplies no measured zone")

func check_step_output(folder: String) -> void:
	var target: String = folder.path_join("drawn.bin")
	var bytes: PackedByteArray = "old".to_utf8_buffer()
	check(Step.write_output(target, bytes), "the first tile publishes")
	check(DirAccess.make_dir_absolute(target + ".part") == OK, "block opening the pending tile")
	var blocked := Step.StepOutput.new(target)
	blocked.put(bytes)
	check(blocked.publish() != OK and FileAccess.get_file_as_bytes(target) == bytes, "a failed open leaves the old tile")
	DirAccess.remove_absolute(target + ".part")
	var short := Step.StepOutput.new(target)
	short.put(bytes)
	short.file.flush()
	check(short.file.resize(1) == OK, "truncate the pending tile")
	check(short.publish() != OK and FileAccess.get_file_as_bytes(target) == bytes, "a short write leaves the old tile")
	var refused := Step.StepOutput.new(folder.path_join("trial"))
	refused.put(bytes)
	check(refused.publish() != OK and not FileAccess.file_exists(folder.path_join("trial.part")), "failed rename drops only the part")
	var whole := Step.StepOutput.new(target)
	whole.put(bytes)
	whole.put(bytes)
	check(FileAccess.get_file_as_bytes(target) == bytes, "the reader sees the old tile until publish")
	check(whole.publish() == OK and FileAccess.get_file_as_string(target) == "oldold", "all passes publish together")

## The land's facts the trial holds, read through WorldSurface and LandRead (the only doors the game has to them).
func check_land_facts(surface: WorldSurfaceScript) -> void:
	var map := MapCatalogue.new()
	LayoutOrder.add_room(map, "300", Vector3i(0, 0, 0), "FIELD", {})
	LayoutLand.set_land(map.layout, surface.height_at)
	var sea := Vector3i(SEA_CELL.x, SEA_CELL.y, 0)
	var land := Vector3i(LAND_CELL.x, LAND_CELL.y, 0)
	check(LandRead.cell_sea(map.layout, sea) and not LandRead.cell_land(map.layout, sea), "land_cells.bin: the sea cell is sea and no land")
	check(LandRead.cell_land(map.layout, land) and not LandRead.cell_sea(map.layout, land), "land_cells.bin: the land cell is land and no sea")
	check(not LandRead.cell_sea(map.layout, Vector3i(0, 0, 0)) and not LandRead.cell_land(map.layout, Vector3i(WIDE, 0, 0)),
		"a cell the file marks neither, and one outside the box, are neither")
	check(LandRead.side_bank(map.layout, "1", 2) == BANK and LandRead.side_bank(map.layout, "1", 0).is_empty() and LandRead.side_bank(map.layout, "2", 2).is_empty(),
		"side_banks.var: the room's bank on its side, none elsewhere, none for a room with no row")

## A world without `gone` is refused whole, once, naming `why`; the file is put back.
func check_refused(dir: String, gone: String, why: String) -> void:
	var kept: String = dir.path_join(gone + ".kept")
	DirAccess.rename_absolute(dir.path_join(gone), kept)
	WorldPack.forget()
	var refused := WorldSurfaceScript.new()
	check(not refused.load_file() and not refused.loaded and refused.error.contains(why), "a world without %s is refused: %s" % [gone, refused.error])
	DirAccess.rename_absolute(kept, dir.path_join(gone))
	WorldPack.forget()

## land_cells.bin: one byte a cell, rows north to south, bit 0 sea, bit 1 land.
static func cell_bytes() -> PackedByteArray:
	var bytes := PackedByteArray()
	bytes.resize(WIDE * DEEP)
	bytes[(DEEP - 1 - SEA_CELL.y) * WIDE + SEA_CELL.x] = LandCellFacts.SEA
	bytes[(DEEP - 1 - LAND_CELL.y) * WIDE + LAND_CELL.x] = LandCellFacts.LAND
	return bytes

## An image of `format` and size filled with `colour`, its bytes.
static func filled(wide: int, deep: int, format: Image.Format, colour: Color) -> PackedByteArray:
	var image: Image = Image.create(wide, deep, false, format)
	image.fill(colour)
	return image.get_data()

static func store(path: String, bytes: PackedByteArray, codec: int = FileAccess.COMPRESSION_DEFLATE) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_buffer(bytes.compress(codec))
	file.close()

## The JSON file and its binary twin (WorldPack, which the loader reads).
static func store_json(path: String, data: Dictionary) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	BakedFixture.twin(path)

## A complete bake of a 4 x 3 box in `dir`, every file the loader reads.
static func write_bake(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var hw: int = WIDE * TEXELS
	var hd: int = DEEP * TEXELS
	var fw: int = WIDE * PER
	var fd: int = DEEP * PER
	store(dir.path_join("height.bin"), filled(hw, hd, Image.FORMAT_RH, Color(HEIGHT, 0, 0)))
	store(dir.path_join("ground.bin"), filled(hw, hd, Image.FORMAT_RGB8, Color8(11, 0, 0)))
	store(dir.path_join("classes.bin"), filled(hw, hd, Image.FORMAT_RGBA8, Color8(22, 0, 0, 0)))
	store(dir.path_join("sea_mask.bin"), filled(hw, hd, Image.FORMAT_R8, Color8(255, 0, 0)))
	store_json(dir.path_join("sea_mask.json"), {"width": hw, "height": hd, "file": "sea_mask.bin",
		"classes_sha256": FileAccess.get_sha256(dir.path_join("classes.bin"))})
	store(dir.path_join("height_fine.bin"), filled(fw, fd, Image.FORMAT_RH, Color(FINE, 0, 0)), FileAccess.COMPRESSION_ZSTD)
	store(dir.path_join("surface_mask.bin"), PackedByteArray([0xFF, 0x0F]))
	store(dir.path_join("cuts.bin"), filled(fw, fd, Image.FORMAT_R8, Color8(1, 0, 0)))
	store(dir.path_join("faces.bin"), filled(hw, hd, Image.FORMAT_RG8, Color8(4, 36, 0)))
	store(dir.path_join("cover.bin"), filled(WIDE * CoverCodecs.TEXELS_PER_CELL, DEEP, Image.FORMAT_RGBA8, Color8(1, 1, 255, 0)))
	store(dir.path_join("paint.bin"), filled(fw, fd, Image.FORMAT_RGBA8, Color8(33, 0, 0, 0)))
	store(dir.path_join("paint_ways.bin"), filled(fw, fd, Image.FORMAT_RGBA8, Color8(128, 128, 0, 0)))
	store(dir.path_join("paint_classes.bin"), filled(hw, hd, Image.FORMAT_RGBA8, Color8(44, 0, 0, 0)))
	store(dir.path_join("water.bin"), PackedInt32Array([0, 0, fw, 1]).to_byte_array())
	store_json(dir.path_join("water.json"), {"reaches": [{"id": 1, "level": LEVEL, "flow": [0.0, 0.0]}], "rooms": {"1": 1}, "steps": []})
	store_json(dir.path_join("surface.json"), {"plates": {"1": {"f": FLOOR}}, "borders": {"banks": {}}})
	store(dir.path_join("land_cells.bin"), cell_bytes())
	DirAccess.copy_absolute(BakedFixture.rows_file(BakeFolder.SIDE_BANKS, {"schema": 1, LandRead.BANKS: {"1": ["", "", BANK, ""]}}),
		dir.path_join("side_banks.var"))
	store_json(dir.path_join("massifs.json"), {"rooms": {"1": {"massif": "m1", "style": STYLE}}})
	store_json(dir.path_join("heights.json"), {"schema": 1, "rooms": {"1": {"floor": FLOOR}}})
	var box: Dictionary = {"west": 0, "east": WIDE - 1, "south": 0, "north": DEEP - 1}
	store_json(dir.path_join("world.json"), {
		"schema": 1, "box": box,
		"height": {"file": "height.bin", "width": hw, "height": hd, "texels_per_room": TEXELS, "detail_baked": true},
		"ground": {"file": "ground.bin", "width": hw, "height": hd},
		"classes": {"file": "classes.bin", "width": hw, "height": hd},
		"height_fine": {"file": "height_fine.bin", "width": fw, "height": fd, "points_per_cell": PER, "codec": "zstd"},
		"land_cells": {"file": "land_cells.bin", "width": WIDE, "height": DEEP},
		"surface": {"mode": "release", "document": "surface.json",
			"mask": {"file": "surface_mask.bin", "width": WIDE, "height": DEEP},
			"cuts": {"file": "cuts.bin", "width": fw, "height": fd},
			"faces": {"file": "faces.bin", "width": hw, "height": hd},
			"cover": {"file": "cover.bin", "width": WIDE * CoverCodecs.TEXELS_PER_CELL, "height": DEEP},
			"water": {"file": "water.json", "runs": "water.bin", "runs_count": 1},
			"paint": {"written": true, "cells": [0, 0, WIDE - 1, DEEP - 1],
				"points": {"file": "paint.bin", "width": fw, "height": fd},
				"ways": {"file": "paint_ways.bin", "width": fw, "height": fd},
				"classes": {"file": "paint_classes.bin", "width": hw, "height": hd}}}})
