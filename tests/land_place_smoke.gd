# tier: fast
extends "res://tests/test_support.gd"

const Made = preload("res://tests/land_place_made.gd")

var failed: bool = false

func run() -> void:
	var folder: String = ProjectSettings.globalize_path(test_path("land_place"))
	DirAccess.make_dir_recursive_absolute(folder)
	var words: Dictionary = {"miniatures": [], "pairs": [{"a": "2", "b": "3", "exits": [["2", "east", 1], ["3", "west", 1]]}]}
	var tiles: Dictionary = {
		Vector2i(0, 0): [Made.pair_patch(0, Rect2i(10, 12, 3, 2), [200, 100, 50, 77], [131, 120, 64, 255], 1)],
		Vector2i(1, 0): [],
	}
	check_eq(Made.write(folder.path_join(LandPlaceFile.NAME), words, tiles), OK, "the made-up file is written")
	check_file(folder)
	await check_states(folder)
	print("Land place smoke: %s" % ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func check_file(folder: String) -> void:
	var file: LandPlaceFile = LandPlaceFile.open(folder)
	check(file != null, "the made-up file opens")
	if file == null:
		return
	check_eq(file.layers, Made.LAYERS, "the layers a tile come from the head")
	check(file.has_at(Vector2i(0, 0)) and not file.has_at(Vector2i(5, 5)), "a tile without a row is not held")
	check_eq(file.palette_of(Vector2i(0, 0)).size(), LandPlaceFile.PALETTE_BYTES, "a tile's palette is twelve bytes")
	var base: Array[Image] = file.composed(Vector2i(0, 0), PackedInt32Array())
	check_eq(base.size(), Made.LAYERS, "a tile composes to all its layers")
	check(base[0].get_width() == Made.SIDE and base[0].get_format() == Image.FORMAT_RGBA8 and not base[0].has_mipmaps(), "a layer is 264 square RGBA8 without mips")
	var broad: Image = base[Made.SHARES + 1]
	var base_byte: int = Made.layer_byte(Vector2i(0, 0), 3)
	check_eq(broad.get_pixel(LandPlaceFile.POINTS + 10, 12).to_rgba32(), Color8(base_byte, base_byte, base_byte, base_byte).to_rgba32(),
		"nothing laid leaves the base")
	var laid: Array[Image] = file.composed(Vector2i(0, 0), PackedInt32Array([0]))
	check_eq(laid[Made.SHARES + 1].get_pixel(LandPlaceFile.POINTS + 10, 12).to_rgba32(), Color8(200, 100, 50, 77).to_rgba32(), "a laid pair writes its way a")
	check_eq(laid[Made.SHARES + 1].get_pixel(10, LandPlaceFile.POINTS + 12).to_rgba32(), Color8(131, 120, 64, 255).to_rgba32(), "a laid pair writes its way b")
	check_eq(laid[Made.SHARES + 1].get_pixel(LandPlaceFile.POINTS + 13, 12).to_rgba32(), broad.get_pixel(LandPlaceFile.POINTS + 13, 12).to_rgba32(), "a point outside the patch is the base")
	check_eq(laid[0].get_pixel(10, 12).to_rgba32(), base[0].get_pixel(10, 12).to_rgba32(), "a pair changes no share layer")

func check_states(folder: String) -> void:
	var place: LandPlace = LandPlace.open(folder)
	check(place != null, "the place opens")
	if place == null:
		return
	place.follow(Vector2(128.0, 128.0), Vector2.ZERO)
	check(place.tiles.first == Vector2i(-1, -1) and not place.settled(), "the ring is three tiles square round the player's and nothing is settled before it is read")
	var slot: int = place.tiles.slot_index(Vector2i(0, 0))
	var seen_upload: bool = false
	var held_early: bool = false
	var worst: int = 0
	for n: int in range(400):
		place.step()
		worst = maxi(worst, place.tiles.last_pushed)
		if place.tiles.uploading():
			seen_upload = true
			held_early = held_early or (place.tiles.held & (1 << slot)) != 0
		if place.settled():
			break
		await process_frame
	check(place.settled(), "every tile in the ring is shown or has no row")
	check(seen_upload, "a tile's layers go up over more than one frame")
	check(worst <= LandPlace.LAYERS_A_FRAME and worst > 0, "at most %d layers go up in a frame" % LandPlace.LAYERS_A_FRAME)
	check(not held_early, "a tile is drawn from the far levels until all its layers are up")
	check((place.tiles.held & (1 << slot)) != 0 and (place.tiles.held & (1 << place.tiles.slot_index(Vector2i(1, 0)))) != 0, "both tiles of the file are held when read")
	check_eq(place.tiles.held, (1 << slot) | (1 << place.tiles.slot_index(Vector2i(1, 0))), "a tile without a row is never held")
	check_eq(place.tiles.pushed_total, 2 * Made.LAYERS, "every layer of each tile went up once")
	var key: String = place.key()
	place.tiles.renew(Vector2i(0, 0))
	check((place.tiles.held & (1 << slot)) != 0 and not place.settled(), "a stale tile keeps its picture while it is read again")
	var kept: bool = true
	for n: int in range(400):
		place.step()
		kept = kept and (place.tiles.held & (1 << slot)) != 0
		if place.settled():
			break
		await process_frame
	check(kept and place.settled(), "a stale tile is never drawn from the far levels in between and settles again")
	check_eq(place.key(), key, "the same tiles held make the same key")
	place.follow(Vector2(128.0 + 256.0 * 4.0, 128.0), Vector2.ZERO)
	check_eq(place.tiles.held, 0, "a tile that leaves the ring is not held")
	check_eq(place.compose(Vector2i(0, 0), PackedInt32Array()).size(), Made.LAYERS, "the worker's read needs no node")
	check(place.key() != key, "the key moves with the ring")
	place.release()
