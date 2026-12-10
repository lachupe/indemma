class_name CoverCells
extends RefCounted

const BASE: int = 0
const ACCENT: int = 1
const REGION: int = 2

static func of(cover: Image, width: int, height: int) -> Array[Image]:
	if cover != null and (cover.get_width() != width * CoverCodecs.TEXELS_PER_CELL or cover.get_height() != height or cover.get_format() != Image.FORMAT_RGBA8):
		print("CoverCells: cover.bin is %d x %d texels, not three a cell of the land's %d x %d cells; no road surfaces nor crop rows" % [
			cover.get_width(), cover.get_height(), width, height])
		cover = null
	if cover == null:
		return [Image.create_empty(width, height, false, Image.FORMAT_RGBA8), Image.create_empty(width, height, false, Image.FORMAT_RGBA8),
			Image.create_empty(width, height, false, Image.FORMAT_RGBA8)]
	return [texel_of_each_cell(cover, BASE, width, height), texel_of_each_cell(cover, ACCENT, width, height),
		texel_of_each_cell(cover, CoverCodecs.REGION_TEXEL, width, height)]

static func texel_of_each_cell(cover: Image, texel: int, width: int, height: int) -> Image:
	var middle: int = CoverCodecs.TEXELS_PER_CELL / 2
	var shifted := Image.create_empty(cover.get_width(), height, false, Image.FORMAT_RGBA8)
	shifted.blit_rect(cover, Rect2i(maxi(texel - middle, 0), 0, cover.get_width(), height), Vector2i(maxi(middle - texel, 0), 0))
	shifted.resize(width, height, Image.INTERPOLATE_NEAREST)
	return shifted
