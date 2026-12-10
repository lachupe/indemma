class_name GroundFieldWindow
extends RefCounted

const RING: int = 3
const CORNER: float = -7.5
const UNIT: float = 1.0
const REACH: float = 0.5

var file: GroundFieldFile
var tiles: TileRing

static func open(folder: String, spec: Variant) -> GroundFieldWindow:
	if not spec is Dictionary:
		return null
	var read: GroundFieldFile = GroundFieldFile.open(folder, spec as Dictionary)
	if read == null:
		return null
	var window := GroundFieldWindow.new()
	window.file = read
	var blank := Image.create_empty(read.side, read.side, false, GroundFieldFile.PIXELS)
	window.tiles = TileRing.new(RING, TileRing.blank_array(blank, RING * RING * read.pictures), 0, read.pictures, read.has, read.tile)
	return window

static func point_span(low: float, high: float, offset: float, reach: float) -> Vector2i:
	return Vector2i(floori((low + offset - reach - CORNER) / UNIT), floori((high + offset + reach - CORNER) / UNIT) + 1)

static func tile_span(low: float, high: float, offset: float, reach: float, side: int) -> Vector2i:
	var points: Vector2i = point_span(low, high, offset, reach)
	return Vector2i(floori(float(points.x) / float(side)), floori(float(points.y) / float(side)))

static func tiles_needed(origin: float, units: float, reach: float, offset: float, side: int) -> int:
	var span: Vector2i = tile_span(origin, origin + units, offset, reach, side)
	return span.y - span.x + 1

static func offset_of(world_origin: Vector2) -> Vector2:
	return Vector2(world_origin.x * 16.0, -world_origin.y * 16.0)

func follow(level_origin: Vector2, world_origin: Vector2) -> void:
	var offset: Vector2 = offset_of(world_origin)
	tiles.follow(Vector2i(tile_span(level_origin.x, level_origin.x, offset.x, REACH, file.side).x,
		tile_span(level_origin.y, level_origin.y, offset.y, REACH, file.side).x))

func holds(rect: Rect2, world_origin: Vector2) -> bool:
	var offset: Vector2 = offset_of(world_origin)
	var x: Vector2i = tile_span(rect.position.x, rect.end.x, offset.x, REACH, file.side)
	var y: Vector2i = tile_span(rect.position.y, rect.end.y, offset.y, REACH, file.side)
	return tiles.holds_tiles(Vector2i(x.x, y.x), Vector2i(x.y, y.y))

func near_tile(centre: Vector2, world_origin: Vector2) -> Vector2i:
	var offset: Vector2 = offset_of(world_origin)
	return Vector2i(tile_span(centre.x, centre.x, offset.x, 0.0, file.side).x, tile_span(centre.y, centre.y, offset.y, 0.0, file.side).x)

func bind(material: ShaderMaterial) -> void:
	material.set_shader_parameter("ground_field", tiles.texture)
	material.set_shader_parameter("field_first", tiles.first)
	material.set_shader_parameter("field_held", tiles.held)
	material.set_shader_parameter("field_unit", UNIT)
	material.set_shader_parameter("field_corner", Vector2(CORNER, CORNER))
