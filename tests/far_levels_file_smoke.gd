# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

func run() -> void:
	var folder: String = ProjectSettings.globalize_path(test_path("far_levels"))
	DirAccess.make_dir_recursive_absolute(folder)
	var printed: Array = []
	var code: int = OS.execute("python3", [ProjectSettings.globalize_path("res://tests/far_levels_sample.py"), folder], printed, true)
	check(code == 0, "tests/far_levels_sample.py wrote the sample (exit %d) %s" % [code, printed])
	var expected: Variant = JSON.parse_string(FileAccess.get_file_as_string(folder.path_join("expected.json")))
	if code != 0 or not expected is Dictionary:
		end_test(1)
		return
	var made: Dictionary = expected
	var file: FarLevelsFile = FarLevelsFile.open(folder)
	check(file != null, "the sample opens")
	if file == null:
		end_test(1)
		return
	check_levels(file, made["levels"] as Array)
	check_tiles(file, made)
	check_window_frees(folder)
	check_refusals(folder)
	print("Far levels file smoke: %s" % ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func check_levels(file: FarLevelsFile, rows: Array) -> void:
	check_eq(file.levels().size(), rows.size(), "every level of the spec is read")
	for index: int in range(rows.size()):
		var level: FarLevelsFile.Level = file.levels()[index]
		var row: Dictionary = rows[index]
		check(is_equal_approx(level.texel, float(row["texel"])) and level.tile == int(row["tile"]) and level.passes == int(row["passes"]) and level.apron == int(row["apron"]),
			"level %d reads as written %s" % [index, row])
	var span: float = file.levels()[0].span()
	check_eq(file.tile_of(0, Vector2(-0.1, span)), Vector2i(-1, 1), "tiles are keyed by floor of world units over the tile's span")

func check_tiles(file: FarLevelsFile, made: Dictionary) -> void:
	var samples: Array = made["samples"]
	for row: Variant in made["tiles"]:
		var level: int = int(row["level"])
		var at := Vector2i(int(row["tile"][0]), int(row["tile"][1]))
		check(file.has(level, at), "tile %s of level %d is held" % [at, level])
		var images: Array[Image] = file.tile(level, at)
		check_eq(images.size(), (row["sha256"] as Array).size(), "tile %s of level %d has every pass" % [at, level])
		for index: int in range(images.size()):
			var image: Image = images[index]
			check(image.get_format() == FarLevelsFile.PIXELS and image.get_width() == file.levels()[level].side() and image.has_mipmaps(),
				"pass %d of tile %s is block compressed at the level's size with its apron and a mip chain" % [index, at])
			check_eq(file.levels()[level].mips, int(row["mips"]), "level %d holds the mips its apron allows" % level)
			check_eq(_sha(image.get_data().slice(0, int(row["bytes"]))), str(row["sha256"][index]),
				"pass %d of tile %s holds the bytes written" % [index, at])
			image.decompress()
			image.convert(Image.FORMAT_RGBA8)
			var data: PackedByteArray = image.get_data()
			for mip: int in range(int(row["mips"])):
				var side: int = image.get_width() >> mip
				var base: int = image.get_mipmap_offset(mip)
				for n: int in range(samples.size()):
					var e: int = int(samples[n][0]) % side
					var s: int = int(samples[n][1]) % side
					var at_byte: int = base + (s * side + e) * 4
					var want: Array = row["samples"][index][mip][n]
					var off: int = 0
					for c: int in range(4):
						off = maxi(off, absi(data[at_byte + c] - int(want[c])))
					check(off <= 2, "pass %d mip %d of tile %s decodes at %d,%d as the writer's decode: %s" % [index, mip, at, e, s, want])
	for absent: Variant in made["absent"]:
		var level: int = int(absent[0])
		var at := Vector2i(int(absent[1]), int(absent[2]))
		check(not file.has(level, at) and file.tile(level, at).is_empty(), "tile %s of level %d is absent" % [at, level])

func check_window_frees(sample: String) -> void:
	var folder: String = sample + "-window"
	DirAccess.make_dir_recursive_absolute(folder)
	var printed: Array = []
	var code: int = OS.execute("python3", [ProjectSettings.globalize_path("res://tests/far_levels_sample.py"), folder, "window"], printed, true)
	check(code == 0, "tests/far_levels_sample.py wrote the window sample (exit %d) %s" % [code, printed])
	var window: FarLevelsWindow = FarLevelsWindow.open(folder)
	check(window != null, "the sample opens as a far levels window")
	if window == null:
		return
	window.follow(Vector2.ZERO, Vector2.ZERO)
	var reading: bool = false
	for each: TileRing in window.rings:
		reading = reading or each.busy()
	var left: WeakRef = weakref(window)
	window = null
	check(left.get_ref() == null, "a far levels window dropped %s is freed at once: no tile read holds it" % ("while a tile is read" if reading else "between reads"))

func check_refusals(folder: String) -> void:
	var first: String = folder.path_join(FarLevelsFile.PART_NAME % 0)
	var second: String = folder.path_join(FarLevelsFile.PART_NAME % 1)
	DirAccess.rename_absolute(first, first + ".x")
	DirAccess.rename_absolute(second, first)
	DirAccess.rename_absolute(first + ".x", second)
	check(FarLevelsFile.open(folder) == null, "parts out of their places are refused")
	DirAccess.rename_absolute(first, first + ".x")
	DirAccess.rename_absolute(second, first)
	DirAccess.rename_absolute(first + ".x", second)
	DirAccess.remove_absolute(first)
	check(FarLevelsFile.open(folder) == null and not FarLevelsFile.exists(folder), "a folder without part 0 holds no far levels")

static func _sha(bytes: PackedByteArray) -> String:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(bytes)
	return context.finish().hex_encode()
