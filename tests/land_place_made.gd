extends RefCounted

const LAYERS: int = 12
const SIDE: int = 264
const LAYER_BYTES: int = SIDE * SIDE * 4
const LOSSY: String = "lossy"
const LOSSLESS: String = "lossless"
const SPLIT: String = "split"
const TILES: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]

static func make(folder: String, full: bool) -> String:
	DirAccess.make_dir_recursive_absolute(folder)
	var printed: Array = []
	var arguments: Array[String] = [ProjectSettings.globalize_path("res://tests/land_place_fixture.py"), folder]
	if not full:
		arguments.append("file")
	var code: int = OS.execute("python3", arguments, printed, true)
	return "" if code == 0 else "tests/land_place_fixture.py exited %d: %s" % [code, printed]

static func dump(folder: String, label: String, tile: Vector2i) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(folder.path_join("%s_%d_%d.bin" % [label, tile.x, tile.y]))

static func layer_of(bytes: PackedByteArray, n: int) -> PackedByteArray:
	return bytes.slice(n * LAYER_BYTES, (n + 1) * LAYER_BYTES)

static func differ(a: PackedByteArray, b: PackedByteArray) -> Vector2:
	if a == b:
		return Vector2.ZERO
	var most: int = 0
	var total: int = 0
	for n: int in range(mini(a.size(), b.size())):
		var gap: int = absi(a[n] - b[n])
		most = maxi(most, gap)
		total += gap
	return Vector2(most, float(total) / float(a.size()))

static func home_of(file: LandPlaceFile) -> Vector2i:
	for tile: Vector2i in TILES:
		var kinds := PackedInt32Array()
		for patch: LandPlaceFile.Patch in file.patches_of(tile):
			kinds.append(patch.kind)
		if kinds.has(LandPlaceFile.KIND_PAIR) and kinds.has(LandPlaceFile.KIND_MINIATURE) and kinds.has(LandPlaceFile.KIND_ROOMS):
			return tile
	return Vector2i(-1, -1)

static func lit_all(on: bool) -> PackedByteArray:
	var lit := PackedByteArray()
	lit.resize(LandPlaceRooms.LIT_SIDE * LandPlaceRooms.LIT_SIDE)
	if on:
		lit.fill(1)
	return lit

static func all_laid(file: LandPlaceFile, tile: Vector2i) -> PackedInt32Array:
	var laid := PackedInt32Array()
	var rows: Array[LandPlaceFile.Patch] = file.patches_of(tile)
	for n: int in range(rows.size()):
		if rows[n].kind != LandPlaceFile.KIND_ROOMS:
			laid.append(n)
	return laid

static func bytes_of(images: Array[Image]) -> PackedByteArray:
	var out := PackedByteArray()
	for image: Image in images:
		out.append_array(image.get_data())
	return out

static func tiles_with(file: LandPlaceFile, kind: int) -> int:
	var found: int = 0
	for tile: Vector2i in TILES:
		for patch: LandPlaceFile.Patch in file.patches_of(tile):
			if patch.kind == kind:
				found += 1
				break
	return found
