# tier: fast
extends "res://tests/test_support.gd"

const Made = preload("res://tests/land_place_made.gd")
const LOSSY_MEAN_MOST: float = 1.0

var failed: bool = false

func run() -> void:
	var folder: String = ProjectSettings.globalize_path(test_path("land_place_agree"))
	var why: String = Made.make(folder, true)
	check(why.is_empty(), "the Python writer made the sample: %s" % why)
	if not why.is_empty():
		end_test(1)
		return
	var lossless: LandPlaceFile = LandPlaceFile.open(folder.path_join(Made.LOSSLESS))
	var lossy: LandPlaceFile = LandPlaceFile.open(folder.path_join(Made.LOSSY))
	check(lossless != null and lossy != null, "both made-up files open")
	if lossless == null or lossy == null:
		end_test(1)
		return
	for tile: Vector2i in Made.TILES:
		check_every_layer(folder.path_join(Made.LOSSLESS), lossless, tile)
		check_cut_squares(folder.path_join(Made.LOSSLESS), lossless, tile)
		check_strip(lossless, tile)
		check_lossy(folder.path_join(Made.LOSSY), lossy, tile)
	print("Land place agree smoke: %s" % ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func check_every_layer(folder: String, file: LandPlaceFile, tile: Vector2i) -> void:
	var cases: Dictionary = {
		"base": [PackedInt32Array(), Made.lit_all(true)],
		"all": [Made.all_laid(file, tile), Made.lit_all(true)],
		"dark": [Made.all_laid(file, tile), Made.lit_all(false)],
	}
	for label: String in cases:
		var given: Array = cases[label]
		var laid: PackedInt32Array = given[0]
		var lit: PackedByteArray = given[1]
		var images: Array[Image] = file.composed(tile, laid, lit)
		check_eq(images.size(), Made.LAYERS, "tile %s %s: twelve layers" % [tile, label])
		if images.size() != Made.LAYERS:
			continue
		var expected: PackedByteArray = Made.dump(folder, label, tile)
		for n: int in range(Made.LAYERS):
			check(images[n].get_data() == Made.layer_of(expected, n), "tile %s %s: layer %d is the Python writer's, byte for byte" % [tile, label, n])

func check_cut_squares(folder: String, file: LandPlaceFile, tile: Vector2i) -> void:
	var images: Array[Image] = file.composed(tile, PackedInt32Array(), Made.lit_all(true))
	var expected: PackedByteArray = Made.dump(folder, "base", tile)
	for k: int in range(LandPlaceTile.SQUARES):
		var layer: int = LandPlaceTile.NEAR + k
		check(images.size() == Made.LAYERS and images[layer].get_data() == Made.layer_of(expected, layer), "tile %s: near square %d is the Python cut" % [tile, k])
		if images.size() == Made.LAYERS:
			check(images[layer].get_width() == Made.SIDE and images[layer].get_height() == Made.SIDE and not images[layer].has_mipmaps(), "tile %s: square %d is 264 square without mips" % [tile, k])

func check_lossy(folder: String, file: LandPlaceFile, tile: Vector2i) -> void:
	var images: Array[Image] = file.composed(tile, PackedInt32Array(), Made.lit_all(true))
	if images.size() != Made.LAYERS:
		check(false, "tile %s: the lossy file composes twelve layers" % tile)
		return
	var expected: PackedByteArray = Made.dump(folder, "base", tile)
	var worst := Vector2.ZERO
	for n: int in range(Made.LAYERS):
		var gap: Vector2 = Made.differ(images[n].get_data(), Made.layer_of(expected, n))
		worst = Vector2(maxf(worst.x, gap.x), maxf(worst.y, gap.y))
	print("land place agree: tile %s lossy decode differs from the Python decode by at most %d, mean %.4f" % [tile, int(worst.x), worst.y])
	check(worst.y <= LOSSY_MEAN_MOST, "tile %s: the lossy layers agree with the Python decode on average" % tile)

func check_strip(file: LandPlaceFile, tile: Vector2i) -> void:
	var laid: PackedInt32Array = Made.all_laid(file, tile)
	var half: PackedByteArray = Made.lit_all(false)
	for n: int in range(half.size()):
		half[n] = 1 if (n % LandPlaceRooms.LIT_SIDE) % 2 == 0 else 0
	var lit: Array[Image] = file.composed(tile, laid, Made.lit_all(true))
	var dark: Array[Image] = file.composed(tile, laid, Made.lit_all(false))
	var mixed: Array[Image] = file.composed(tile, laid, half)
	for layer: int in [LandPlaceTile.FAR, LandPlaceTile.NEAR]:
		var a: PackedByteArray = lit[layer].get_data()
		var d: PackedByteArray = dark[layer].get_data()
		var m: PackedByteArray = mixed[layer].get_data()
		var outside: int = 0
		var between: int = 0
		for n: int in range(a.size()):
			if n % 4 == 3:
				continue
			if m[n] < mini(a[n], d[n]) or m[n] > maxi(a[n], d[n]):
				outside += 1
			elif m[n] != a[n] and m[n] != d[n]:
				between += 1
		check_eq(outside, 0, "tile %s layer %d: a half-lit tile never leaves the range between all lit and none lit" % [tile, layer])
		check(between > 0, "tile %s layer %d: the strip along a border keeps part of the unmet room's tint" % [tile, layer])
