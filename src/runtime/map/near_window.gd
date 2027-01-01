class_name NearWindow
extends RefCounted


const NEAR_CELLS: int = 96
const NEAR_RECENTRE: float = 24.0
const NEAR_HEIGHT_LAYER: int = 0
const NEAR_CUTS_LAYER: int = 1

var image: Image = null
var texture: Texture2DArray = null
var edge := Vector2.ZERO
var middle := Vector2.INF
var _point := Vector2i(-1, -1)
var version: int = 0
var cuts_image: Image = null
var _cuts_half: Image = null

const HELD: StringName = &"near_window"
const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")

var _from: WorldSurfaceScript = null
var _fine: Image = null
var _cuts: Image = null
var _per: int = 1
var _west: int = 0
var _north: int = 0
var _wide: int = 0
var _deep: int = 0

static func of(ground: GroundHeight) -> NearWindow:
	var meta: Object = ground.get_meta(HELD) if ground.has_meta(HELD) else null
	var held: NearWindow = meta as NearWindow
	if held == null:
		held = NearWindow.new()
		ground.set_meta(HELD, held)
	var loaded: WorldSurfaceScript = ground.land.surface
	if held.rebase(loaded):
		if loaded != null and loaded.loaded and loaded.fine != null:
			held.feed(loaded.fine, loaded.cuts, WorldSurfaceScript.FINE_PER_CELL, loaded.west, loaded.north, loaded.width, loaded.height)
	return held

func rebase(loaded: WorldSurfaceScript) -> bool:
	if _from == loaded:
		return false
	reset()
	_from = loaded
	return true

func feed(fine: Image, cuts: Image, per: int, west: int, north: int, wide: int, deep: int) -> void:
	_fine = fine
	_cuts = cuts
	_per = per
	_west = west
	_north = north
	_wide = wide
	_deep = deep

func renew(fine: Image, cuts: Image) -> void:
	if _fine == null:
		return
	_fine = fine
	_cuts = cuts
	_point = Vector2i(-1, -1)
	middle = Vector2.INF

func reset() -> void:
	_fine = null
	_cuts = null
	image = null
	texture = null
	cuts_image = null
	_cuts_half = null
	middle = Vector2.INF
	_point = Vector2i(-1, -1)

func follow(cell: Vector2) -> bool:
	if _fine == null:
		return false
	if texture != null and maxf(absf(cell.x - middle.x), absf(cell.y - middle.y)) <= NEAR_RECENTRE:
		return false
	var per: int = _per
	var points: int = NEAR_CELLS * per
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
		_cuts_half = cuts_image.duplicate()
		_cuts_half.convert(image.get_format())
	elif _cuts_half == null:
		_cuts_half = Image.create(points, points, false, image.get_format())
	if texture == null:
		texture = Texture2DArray.new()
		texture.create_from_images([image, _cuts_half])
	else:
		texture.update_layer(image, NEAR_HEIGHT_LAYER)
		texture.update_layer(_cuts_half, NEAR_CUTS_LAYER)
	edge = Vector2(_west - 0.5 + float(gi) / per, _north + 0.5 - float(gj) / per)
	middle = edge + Vector2(NEAR_CELLS * 0.5, -NEAR_CELLS * 0.5)
	version += 1
	return true

func rect() -> Vector4:
	return Vector4(edge.x, edge.y, float(NEAR_CELLS), 1.0 if texture != null else 0.0)

func bind(material: ShaderMaterial) -> void:
	material.set_shader_parameter("world_near", texture)
	material.set_shader_parameter("near_rect", rect())
	material.set_shader_parameter("near_cuts_on", _cuts != null)
