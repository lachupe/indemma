class_name LandWindow
extends RefCounted

const SIDE: int = GroundTextures.DETAIL_CELLS * GroundRaster.MASK_TEXELS

var detail: Image = null
var cuts := LandCutGrid.new()
var image: Image = null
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

func detail_at(texel: Vector2i) -> float:
	return image.get_pixelv(texel).r if image != null else 0.0

func compose() -> void:
	var rows: int = cuts.rows_at(SIDE)
	var made := Image.create_empty(SIDE, SIDE + rows, false, Image.FORMAT_RF)
	if detail != null:
		var mask: Image = detail.duplicate()
		mask.convert(Image.FORMAT_RF)
		made.blit_rect(mask, Rect2i(Vector2i.ZERO, mask.get_size().min(Vector2i(SIDE, SIDE))), Vector2i.ZERO)
	if rows > 0:
		made.blit_rect(cuts.image_at(SIDE), Rect2i(0, 0, SIDE, rows), Vector2i(0, SIDE))
	image = made
	if _materials.is_empty():
		return
	if texture == null or texture.get_size() != Vector2(made.get_size()):
		texture = ImageTexture.create_from_image(made)
		LandBind.land_window(_materials, texture)
	else:
		texture.update(made)
	LandBind.land_cuts(_materials, Vector4i(cuts.wide, cuts.deep, SIDE, cuts.count), cuts.box)
