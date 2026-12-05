class_name NearWindow
extends RefCounted

# The near texture (SPEC section 1): NEAR_CELLS cells square, NEAR_CELLS * FINE_PER_CELL points, copied from the CPU fine
# grid (fed by GroundHeight.attach()) and put in the middle again when the camera is more than NEAR_RECENTRE cells from its
# middle (along either axis). The land's shader reads it; LandHeight reads the same image on the CPU.

const NEAR_CELLS: int = 96
const NEAR_RECENTRE: float = 24.0

## The near texture's image and texture, and its place: the cell coordinates of its west and north edges (a cell spans
## +-0.5 round its integer), its middle, and its first point in the grid.
var image: Image = null
var texture: ImageTexture = null
var edge := Vector2.ZERO
var middle := Vector2.INF
var _point := Vector2i(-1, -1)
## Bumped whenever the near texture is put somewhere else.
var version: int = 0
## The cliffs' window (the bake's cuts.bin), null without cuts.
var cuts_image: Image = null
var cuts_texture: ImageTexture = null

## The fine grid read, its cuts, its points to a cell, and the cell coordinates of its west and north edges and size.
var _fine: Image = null
var _cuts: Image = null
var _per: int = 1
var _west: int = 0
var _north: int = 0
var _wide: int = 0
var _deep: int = 0

## Takes the fine grid the window is cut from (null: no grid, follow() does nothing).
func feed(fine: Image, cuts: Image, per: int, west: int, north: int, wide: int, deep: int) -> void:
	_fine = fine
	_cuts = cuts
	_per = per
	_west = west
	_north = north
	_wide = wide
	_deep = deep

## Forgets the grid and the window.
func reset() -> void:
	_fine = null
	_cuts = null
	image = null
	texture = null
	cuts_image = null
	cuts_texture = null
	middle = Vector2.INF
	_point = Vector2i(-1, -1)

## Puts the near texture round `cell` (cell coordinates, fractional) where the camera has left its middle by more than
## NEAR_RECENTRE cells, or makes it the first time. Main thread (the texture). True where it moved or was made.
func follow(cell: Vector2) -> bool:
	if _fine == null:
		return false
	if texture != null and maxf(absf(cell.x - middle.x), absf(cell.y - middle.y)) <= NEAR_RECENTRE:
		return false
	# The fine grid's points, 8 to a cell: the shader reads the window the same way (bilinear between the points' middles), so the
	# land drawn is at().
	var per: int = _per
	var points: int = NEAR_CELLS * per
	# The window's first point, a whole cell: its west edge at a cell's west edge, so a cell's points stay together.
	var gi: int = roundi((cell.x - (_west - 0.5)) - NEAR_CELLS * 0.5)
	var gj: int = roundi(((_north + 0.5) - cell.y) - NEAR_CELLS * 0.5)
	gi = clampi(gi, 0, maxi(_wide - NEAR_CELLS, 0)) * per
	gj = clampi(gj, 0, maxi(_deep - NEAR_CELLS, 0)) * per
	if texture != null and Vector2i(gi, gj) == _point:
		return false
	_point = Vector2i(gi, gj)
	if image == null:
		image = Image.create(points, points, false, _fine.get_format())
	image.blit_rect(_fine, Rect2i(gi, gj, mini(points, _fine.get_width() - gi), mini(points, _fine.get_height() - gj)), Vector2i.ZERO)
	if _cuts != null:
		if cuts_image == null:
			cuts_image = Image.create(points, points, false, Image.FORMAT_R8)
		cuts_image.blit_rect(_cuts, Rect2i(gi, gj, mini(points, _cuts.get_width() - gi), mini(points, _cuts.get_height() - gj)), Vector2i.ZERO)
		if cuts_texture == null:
			cuts_texture = ImageTexture.create_from_image(cuts_image)
		else:
			cuts_texture.update(cuts_image)
	if texture == null:
		texture = ImageTexture.create_from_image(image)
	else:
		texture.update(image)
	edge = Vector2(_west - 0.5 + float(gi) / per, _north + 0.5 - float(gj) / per)
	middle = edge + Vector2(NEAR_CELLS * 0.5, -NEAR_CELLS * 0.5)
	version += 1
	return true

## What the land's shader reads of the near texture: (west edge, north edge, size in cells, on) in cell coordinates.
func rect() -> Vector4:
	return Vector4(edge.x, edge.y, float(NEAR_CELLS), 1.0 if texture != null else 0.0)

## Hands a material the near texture and its place: world_terrain.gdshader's `world_near` and `near_rect`.
func bind(material: ShaderMaterial) -> void:
	material.set_shader_parameter("world_near", texture)
	material.set_shader_parameter("near_rect", rect())
	material.set_shader_parameter("world_near_cuts", cuts_texture)
	material.set_shader_parameter("near_cuts_on", cuts_texture != null)
