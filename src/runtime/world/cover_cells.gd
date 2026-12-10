class_name CoverCells
extends RefCounted

static func of(cover: Image, width: int, height: int) -> Image:
	if cover != null and (cover.get_width() != width * CoverCodecs.TEXELS_PER_CELL or cover.get_height() != height):
		print("CoverCells: cover.bin is %d x %d texels, not three a cell of the land's %d x %d cells; no road surfaces nor crop rows" % [
			cover.get_width(), cover.get_height(), width, height])
		cover = null
	if cover == null:
		return Image.create_empty(width, height, false, Image.FORMAT_RGBA8)
	var texels: PackedByteArray = cover.get_data()
	var cells := PackedByteArray()
	cells.resize(width * height * 4)
	var step: int = CoverCodecs.TEXELS_PER_CELL * 4
	var region: int = CoverCodecs.REGION_TEXEL * 4
	var out: int = 0
	for y: int in range(height):
		var base: int = y * width * step
		for x: int in range(width):
			cells[out] = texels[base + region + 3]
			cells[out + 1] = texels[base + region]
			cells[out + 2] = texels[base]
			cells[out + 3] = texels[base + 1]
			out += 4
			base += step
	return Image.create_from_data(width, height, false, Image.FORMAT_RGBA8, cells)
