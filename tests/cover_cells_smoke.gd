# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

func run() -> void:
	for shape: Vector2i in [Vector2i(1, 1), Vector2i(37, 5), Vector2i(1024, 3)]:
		var noise := RandomNumberGenerator.new()
		noise.seed = shape.x * 131 + shape.y
		var bytes := PackedByteArray()
		bytes.resize(shape.x * CoverCodecs.TEXELS_PER_CELL * shape.y * 4)
		for n: int in range(bytes.size()):
			bytes[n] = noise.randi() & 255
		var cover := Image.create_from_data(shape.x * CoverCodecs.TEXELS_PER_CELL, shape.y, false, Image.FORMAT_RGBA8, bytes)
		var cells: Array[Image] = CoverCells.of(cover, shape.x, shape.y)
		check(cells.size() == 3, "three layers: base, accent and region texel")
		for which: int in [CoverCells.BASE, CoverCells.ACCENT, CoverCells.REGION]:
			var texel: int = [0, 1, CoverCodecs.REGION_TEXEL][which]
			var image: Image = cells[which]
			var same: bool = image.get_width() == shape.x and image.get_height() == shape.y
			for y: int in range(shape.y):
				for x: int in range(shape.x):
					same = same and image.get_pixel(x, y) == cover.get_pixel(x * CoverCodecs.TEXELS_PER_CELL + texel, y)
			check(same, "cell layer %d of %s holds each cell's texel %d exactly" % [which, shape, texel])
	var narrow := Image.create_empty(5 * CoverCodecs.TEXELS_PER_CELL - 1, 4, false, Image.FORMAT_RGBA8)
	check(CoverCells.of(narrow, 5, 4).is_empty(), "a cover of the wrong size decodes to no layers, never to blank ones")
	var flat := Image.create_empty(5 * CoverCodecs.TEXELS_PER_CELL, 4, false, Image.FORMAT_RG8)
	check(CoverCells.of(flat, 5, 4).is_empty(), "a cover of the wrong format decodes to no layers")
	end_test(1 if failed else 0)

