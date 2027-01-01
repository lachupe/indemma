# tier: fast
extends "res://tests/test_support.gd"

const Made = preload("res://tests/land_place_made.gd")

var failed: bool = false

func run() -> void:
	var folder: String = ProjectSettings.globalize_path(test_path("land_place"))
	var why: String = Made.make(folder, false)
	check(why.is_empty(), "the Python writer made the sample: %s" % why)
	if not why.is_empty():
		end_test(1)
		return
	var good: String = folder.path_join(Made.LOSSY)
	check_file(good)
	await check_states(good)
	check_refusals(good)
	check_split(folder)
	print("Land place smoke: %s" % ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func check_file(folder: String) -> void:
	var file: LandPlaceFile = LandPlaceFile.open(folder)
	check(file != null, "the made-up file opens")
	if file == null:
		return
	check_eq(file.layers, Made.LAYERS, "twelve layers a tile")
	var home: Vector2i = Made.home_of(file)
	check(home != Vector2i(-1, -1), "a tile holds a pair, a miniature and a patch without rooms")
	check(file.has_at(Vector2i(0, 0)) and not file.has_at(Vector2i(5, 5)), "a tile without a row is not held")
	check_eq(file.palette_of(home).size(), LandPlaceFile.PALETTE_BYTES, "a tile's palette is twelve bytes")
	check_eq(file.spots_of(home).size(), LandPlaceFile.PALETTE_BYTES, "a tile's spot kinds are twelve bytes")
	var started: int = Time.get_ticks_usec()
	var decoded: LandPlaceTile = file.decode(home)
	var decode_usec: int = Time.get_ticks_usec() - started
	check(decoded != null, "a tile decodes")
	started = Time.get_ticks_usec()
	var base: Array[Image] = file.composed(home, PackedInt32Array(), Made.lit_all(true))
	var compose_usec: int = Time.get_ticks_usec() - started
	print("land place: a tile decodes in %.1f ms (zstd, WebP) and composes with the cut in %.1f ms" % [decode_usec / 1000.0, compose_usec / 1000.0])
	check_eq(base.size(), Made.LAYERS, "a tile composes to all its layers")
	if base.size() != Made.LAYERS:
		return
	for image: Image in base:
		check(image.get_width() == Made.SIDE and image.get_height() == Made.SIDE and image.get_format() == Image.FORMAT_RGBA8 and not image.has_mipmaps(),
			"a layer is 264 square RGBA8 without mips")
	var laid: Array[Image] = file.composed(home, Made.all_laid(file, home), Made.lit_all(true))
	check(laid[LandPlaceTile.WAYS].get_data() != base[LandPlaceTile.WAYS].get_data(), "laid patches change the ways and marks")
	check(laid[0].get_data() != base[0].get_data(), "a laid miniature changes the shares")
	var mouth := PackedInt32Array()
	var rows: Array[LandPlaceFile.Patch] = file.patches_of(home)
	for n: int in range(rows.size()):
		if rows[n].kind == LandPlaceFile.KIND_MOUTH:
			mouth.append(n)
	check_eq(mouth.size(), 1, "the home tile holds a hidden mouth's patch")
	check_eq(file.mouths.size(), 1, "the file names its one hidden mouth")
	var hill: Array[Image] = file.composed(home, mouth, Made.lit_all(true))
	check(hill[0].get_data() != base[0].get_data(), "a laid mouth changes the shares")
	var again: Array[Image] = file.composed(home, PackedInt32Array(), Made.lit_all(true))
	check(again[LandPlaceTile.WAYS].get_data() == base[LandPlaceTile.WAYS].get_data(), "nothing laid leaves the base the same each time")
	started = Time.get_ticks_usec()
	var dark: Array[Image] = file.composed(home, PackedInt32Array(), Made.lit_all(false))
	print("land place: a tile with no room lit composes in %.1f ms" % [(Time.get_ticks_usec() - started) / 1000.0])
	check(dark[LandPlaceTile.FAR].get_data() != base[LandPlaceTile.FAR].get_data(), "a tile with no room lit has another far tone")
	check(dark[0].get_data() == base[0].get_data() and dark[LandPlaceTile.WAYS].get_data() == base[LandPlaceTile.WAYS].get_data(), "lit cells touch only the tone")

func check_states(folder: String) -> void:
	var place: LandPlace = LandPlace.open(folder)
	check(place != null, "the place opens")
	if place == null:
		return
	place.follow(Vector2(128.0, 128.0), Vector2.ZERO)
	check(place.tiles.first == Vector2i(-1, -1) and not place.settled(), "the ring is three tiles square round the player's and nothing is settled before it is read")
	var seen_upload: bool = false
	var held_early: bool = false
	var worst: int = 0
	var slot: int = place.tiles.slot_index(Vector2i(0, 0))
	for n: int in range(800):
		var held_before: int = place.tiles.held
		place.step()
		worst = maxi(worst, place.tiles.last_pushed)
		if place.tiles.uploading():
			seen_upload = true
			held_early = held_early or place.tiles.held != held_before
		if place.settled():
			break
		await process_frame
	check(place.settled(), "every tile in the ring is shown or has no row")
	check(seen_upload, "a tile's layers go up over more than one frame")
	check(worst <= LandPlace.LAYERS_A_FRAME and worst > 0, "at most %d layers go up in a frame" % LandPlace.LAYERS_A_FRAME)
	check(not held_early, "a tile is drawn from the far levels until all its layers are up")
	var held: int = 0
	for tile: Vector2i in Made.TILES:
		held |= 1 << place.tiles.slot_index(tile)
	check_eq(place.tiles.held, held, "the four tiles of the file are held and no other")
	check_eq(place.tiles.pushed_total, 4 * Made.LAYERS, "every layer of each tile went up once")
	print("land place: %d layers went up in %.1f ms, %.2f ms a layer (%d bytes a layer, %d bytes in the ring)" % [place.tiles.pushed_total,
		place.tiles.pushed_usec / 1000.0, place.tiles.pushed_usec / 1000.0 / maxf(1.0, float(place.tiles.pushed_total)), Made.LAYER_BYTES, place.texture.get_layers() * Made.LAYER_BYTES])
	check_eq(place.texture.get_layers(), LandPlace.RING * LandPlace.RING * Made.LAYERS, "the ring holds nine tiles of twelve layers")
	var key: String = place.key()
	place.tiles.renew(Vector2i(0, 0))
	check((place.tiles.held & (1 << slot)) != 0 and not place.settled(), "a stale tile keeps its picture while it is read again")
	var kept: bool = true
	for n: int in range(800):
		place.step()
		kept = kept and (place.tiles.held & (1 << slot)) != 0
		if place.settled():
			break
		await process_frame
	check(kept and place.settled(), "a stale tile is never drawn from the far levels in between and settles again")
	check_eq(place.key(), key, "the same tiles held make the same key")
	var before: int = place.tiles.pushed_total
	place.tiles.span = func(_tile: Vector2i, _shown: LandPlace.Ask, _ask: LandPlace.Ask) -> Vector2i: return Vector2i(LandPlaceTile.WAYS, 1)
	place.tiles.renew(Vector2i(0, 0))
	for n: int in range(800):
		place.step()
		if place.settled():
			break
		await process_frame
	check_eq(place.tiles.pushed_total - before, 1, "a renewed range uploads only its layers")
	place.follow(Vector2(128.0 + 256.0 * 4.0, 128.0), Vector2.ZERO)
	check_eq(place.tiles.held, 0, "a tile that leaves the ring is not held")
	check(place.key() != key, "the key moves with the ring")
	place.release()

func check_refusals(folder: String) -> void:
	var good: PackedByteArray = FileAccess.get_file_as_bytes(folder.path_join(LandPlaceFile.PART_NAME % 0))
	var dir: String = folder.get_base_dir().path_join("damaged")
	DirAccess.make_dir_recursive_absolute(dir)
	check(LandPlace.open(dir) == null, "no file: no place and the far levels stay")
	for index: int in range(1, 4):
		_copy(folder.path_join(LandPlaceFile.PART_NAME % index), dir.path_join(LandPlaceFile.PART_NAME % index))
	var cases: Dictionary = {
		"short": good.slice(0, 40),
		"cut": good.slice(0, good.size() / 2),
		"version": _with(good, 4, 1),
		"magic": _with(good, 0, 0x58),
		"layers": _with(good, 18, 9),
		"shares": _with(good, 16, 2),
	}
	for name: String in cases:
		var bytes: PackedByteArray = cases[name]
		_write(dir, bytes)
		check(LandPlace.open(dir) == null, "a %s file gives no place" % name)
	var row: int = LandPlaceFile.HEAD
	var inside: int = good.decode_u32(row + 8) + good.decode_u32(row + 12) / 2
	var hurt: PackedByteArray = _with(good, inside, good[inside] ^ 0xFF)
	hurt = _with(hurt, inside + 1, hurt[inside + 1] ^ 0xFF)
	_write(dir, hurt)
	var file: LandPlaceFile = LandPlaceFile.open(dir)
	check(file != null, "a file with one damaged tile still opens")
	if file != null:
		var tile := Vector2i(good.decode_s32(row), good.decode_s32(row + 4))
		check(file.composed(tile, PackedInt32Array(), Made.lit_all(true)).is_empty(), "a damaged tile composes to nothing and stays with the far levels")

static func _with(bytes: PackedByteArray, at: int, value: int) -> PackedByteArray:
	var out: PackedByteArray = bytes.duplicate()
	out[at] = value
	return out

func check_split(folder: String) -> void:
	var whole: LandPlaceFile = LandPlaceFile.open(folder.path_join(Made.LOSSY))
	var split_dir: String = folder.path_join(Made.SPLIT)
	var file: LandPlaceFile = LandPlaceFile.open(split_dir)
	check(whole != null and file != null, "the split sample opens")
	if whole == null or file == null:
		return
	var sizes: Array[int] = []
	for index: int in range(4):
		sizes.append(FileAccess.get_file_as_bytes(split_dir.path_join(LandPlaceFile.PART_NAME % index)).size())
	check(sizes[1] > LandPlaceFile.HEAD and sizes[0] < FileAccess.get_file_as_bytes(folder.path_join(Made.LOSSY).path_join(LandPlaceFile.PART_NAME % 0)).size(), "the split sample holds tiles in more than one part")
	check_eq(file.tiles().size(), whole.tiles().size(), "a split file holds the tiles of the whole")
	for tile: Vector2i in Made.TILES:
		var a: Array[Image] = whole.composed(tile, Made.all_laid(whole, tile), Made.lit_all(true))
		var b: Array[Image] = file.composed(tile, Made.all_laid(file, tile), Made.lit_all(true))
		check_eq(b.size(), Made.LAYERS, "a tile of a split file composes to all its layers")
		if a.size() == b.size():
			for n: int in range(a.size()):
				check(a[n].get_data() == b[n].get_data(), "layer %d of tile %s is the same from parts" % [n, tile])
	var gone: String = folder.get_base_dir().path_join("gone")
	DirAccess.make_dir_recursive_absolute(gone)
	for index: int in range(4):
		if index != 1:
			_copy(split_dir.path_join(LandPlaceFile.PART_NAME % index), gone.path_join(LandPlaceFile.PART_NAME % index))
	check(LandPlace.open(gone) == null, "a missing part gives no place")
	var spoiled: PackedByteArray = FileAccess.get_file_as_bytes(split_dir.path_join(LandPlaceFile.PART_NAME % 1))
	_copy(split_dir.path_join(LandPlaceFile.PART_NAME % 0), gone.path_join(LandPlaceFile.PART_NAME % 0))
	var handle: FileAccess = FileAccess.open(gone.path_join(LandPlaceFile.PART_NAME % 1), FileAccess.WRITE)
	handle.store_buffer(_with(spoiled, 40, 3))
	handle.close()
	check(LandPlace.open(gone) == null, "a part that is not the part it stands for gives no place")

static func _copy(from: String, to: String) -> void:
	var handle: FileAccess = FileAccess.open(to, FileAccess.WRITE)
	handle.store_buffer(FileAccess.get_file_as_bytes(from))
	handle.close()

static func _write(dir: String, bytes: PackedByteArray) -> void:
	var handle: FileAccess = FileAccess.open(dir.path_join(LandPlaceFile.PART_NAME % 0), FileAccess.WRITE)
	handle.store_buffer(bytes)
	handle.close()
