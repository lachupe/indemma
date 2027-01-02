class_name LandWindow
extends RefCounted

const SIDE: int = GroundTextures.DETAIL_CELLS * GroundRaster.MASK_TEXELS

var detail: Image = null
var cuts := LandCutGrid.new()
var image: Image = null
var sight_marks := PackedByteArray()
var sight_side: int = 0
var texture: ImageTexture = null
var _materials: Array[ShaderMaterial] = []

func bind_to(materials: Array[ShaderMaterial]) -> void:
	_materials = materials
	texture = null
	compose()

func forget_detail() -> void:
	detail = null
	compose()

func set_detail(mask: Image) -> void:
	detail = mask
	compose()

func set_cuts(grid: LandCutGrid) -> void:
	cuts = grid
	compose()

func set_sight(marks: PackedByteArray, side_texels: int) -> void:
	sight_marks = marks
	sight_side = side_texels
	compose()

func detail_at(texel: Vector2i) -> float:
	return image.get_pixelv(texel).r if image != null else 0.0

func compose() -> void:
	var width: int = maxi(SIDE, sight_side)
	var rows: int = cuts.rows_at(width)
	var made := Image.create_empty(width, SIDE + rows + sight_side, false, Image.FORMAT_RGBAF)
	if detail != null:
		var mask: Image = detail.duplicate()
		mask.convert(Image.FORMAT_RGBAF)
		made.blit_rect(mask, Rect2i(Vector2i.ZERO, mask.get_size().min(Vector2i(SIDE, SIDE))), Vector2i.ZERO)
	if rows > 0:
		made.blit_rect(cuts.image_at(width), Rect2i(0, 0, width, rows), Vector2i(0, SIDE))
	if sight_side > 0:
		var values := PackedFloat32Array()
		values.resize(sight_marks.size())
		for at: int in range(sight_marks.size()):
			values[at] = float(sight_marks[at]) / 255.0
		var seen := Image.create_from_data(sight_side, sight_side, false, Image.FORMAT_RF, values.to_byte_array())
		seen.convert(Image.FORMAT_RGBAF)
		made.blit_rect(seen, Rect2i(0, 0, sight_side, sight_side), Vector2i(0, SIDE + rows))
	image = made
	if _materials.is_empty():
		return
	if texture == null or texture.get_size() != Vector2(made.get_size()):
		texture = ImageTexture.create_from_image(made)
		LandBind.land_window(_materials, texture)
	else:
		texture.update(made)
	LandBind.sight_first(_materials, SIDE + rows)
	LandBind.land_cuts(_materials, Vector4i(cuts.wide, cuts.deep, SIDE, SIDE + cuts.bucket_rows()), cuts.box, cuts.count)
