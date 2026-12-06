class_name LandPaint
extends RefCounted

# The surface bake's paint for the land's shader (R6, docs/tasks/archive/height-field/r6.md; design/render.md section 6), from
# world.json's "surface" "paint" (tools/surface_bake.py paint_layers(); docs/current/ground-and-ways.md, "The land on screen"):
#   paint.bin          RGBA8 a fine point (8 a cell) over the cells `cells` [west, south, east, north]: r the plate (the
#                      room's floor share), g the walked path's distance from its centre line over its half width / 4 (0.25
#                      its edge), b the path's kind and wear (a trail 0..0.5, a road 0.65, cobbles 0.9), a wet ground. Cut
#                      into a near window the way GroundHeight cuts height_fine: the same window, point for point, so the
#                      shader reads it at world_near's coordinates (land_paint.gdshaderinc).
#   paint_ways.bin     RGBA8 at the same points (optional; the near window holds it beside the paint's): rg the offset to
#                      the nearest path's centre line (128 + 16 a unit, east and south), b its half width (32 a unit), a 255
#                      where a path is that near; read bilinear it is the exact distance to a path narrower than the points
#                      are apart (land_paint.gdshaderinc).
# Which ground lies where is the cover map's (cover.bin, WorldSurface.cover_texture, FEAT.290), not the paint's.
# Read once a surface, on the loader thread with the land's pictures (LandPaint.read()), from the surface's own folder (WorldSurface.bake_dir: a bake is one
# folder, BakeFolder). MUME_LAND_PAINT=off leaves it out (the land as before R6; BakeFolder.paint_on()).

const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")

var paint: Image = null
## paint_ways.bin over the same points as `paint`; set with it (a paint without its ways is refused, take()).
var ways: Image = null
## The paint's first point in the fine grid of the box (x east, y south).
var paint_origin := Vector2i.ZERO
var near_image: Image = null
var near_texture: ImageTexture = null
var _near_point := Vector2i(-1, -1)
var _surface_id: int = 0
var load_ms: int = 0
## Why a paint file world.json names could not be used (BakedFile's reasons); the land is then drawn without it.
var notes: Array[String] = []

func note(reason: String) -> void:
	notes.append(reason)
	push_warning("LandPaint: %s" % reason)

## Reads `surface`'s paint, once for each surface. Missing or mismatched files leave everything null (paint_on false: the
## shader draws the land as before).
func take(surface: WorldSurfaceScript) -> void:
	if surface == null or not surface.loaded or not BakeFolder.paint_on():
		forget()
		return
	if surface.get_instance_id() == _surface_id:
		return
	forget()
	notes = []
	_surface_id = surface.get_instance_id()
	var started: int = Time.get_ticks_msec()
	var spec_raw: Variant = surface.surface_info.get("paint")
	if not spec_raw is Dictionary:
		return
	var spec: Dictionary = spec_raw
	if not TypedRead.flag(spec, "written"):
		return
	var folder: String = surface.bake_dir
	var cells: Array = TypedRead.arr(spec, "cells")
	if cells.size() != 4:
		return
	var west: int = TypedRead.int_val(cells[0])
	var south: int = TypedRead.int_val(cells[1])
	var east: int = TypedRead.int_val(cells[2])
	var north: int = TypedRead.int_val(cells[3])
	var per: int = WorldSurfaceScript.FINE_PER_CELL
	var points_raw: Variant = spec.get("points")
	if points_raw is Dictionary and surface.fine != null:
		var points: Dictionary = points_raw
		var wide: int = TypedRead.int_of(points, "width")
		var deep: int = TypedRead.int_of(points, "height")
		if wide == (east - west + 1) * per and deep == (north - south + 1) * per:
			var read: Dictionary = BakedFile.read(folder, points, BakedFile.RGBA8, "paint.bin")
			if read["image"] == null:
				note(str(read["reason"]))
			else:
				paint = read["image"]
				paint_origin = Vector2i((west - surface.west) * per, (surface.north - north) * per)
				var ways_raw: Variant = spec.get("ways")
				var spec_ways: Dictionary = TypedRead.dict_of(ways_raw)
				if ways_raw is Dictionary and TypedRead.int_of(spec_ways, "width") == wide and TypedRead.int_of(spec_ways, "height") == deep:
					var read_ways: Dictionary = BakedFile.read(folder, spec_ways, BakedFile.RGBA8, "paint_ways.bin")
					if read_ways["image"] == null:
						note(str(read_ways["reason"]))
					else:
						ways = read_ways["image"]
				if ways == null:
					paint = null
					push_error("LandPaint: %s has no usable paint_ways.bin (the bake that wrote the paint did not write its ways): rebake it; the land is drawn without paint" % folder)
	load_ms = Time.get_ticks_msec() - started

static func read(surface: WorldSurfaceScript) -> LandPaint:
	var made := LandPaint.new()
	made.take(surface)
	return made

func read_for(surface: WorldSurfaceScript) -> bool:
	return surface != null and _surface_id == surface.get_instance_id()

func forget() -> void:
	paint = null
	ways = null
	near_image = null
	near_texture = null
	_near_point = Vector2i(-1, -1)
	_surface_id = 0

## Puts the near window of the paint where `ground`'s near texture is (NearWindow.follow()): the same points; out of
## the paint the window holds a far path (g 1) and nothing else. True where it moved or was made.
func follow(ground: GroundHeight, surface: WorldSurfaceScript) -> bool:
	if paint == null or ground == null or ground.near.texture == null or not ground.has_fine():
		return false
	var per: int = WorldSurfaceScript.FINE_PER_CELL
	var first := Vector2i(roundi((ground.near.edge.x - (surface.west - 0.5)) * per), roundi(((surface.north + 0.5) - ground.near.edge.y) * per))
	if near_texture != null and first == _near_point:
		return false
	_near_point = first
	var points: int = NearWindow.NEAR_CELLS * per
	# With the ways' offsets the window is two side by side, the paint's and the ways' (land_paint.gdshaderinc, paint_ways_on).
	var wide: int = points * 2
	if near_image == null:
		near_image = Image.create(wide, points, false, Image.FORMAT_RGBA8)
	near_image.fill(Color(0, 1, 0, 0))
	near_image.fill_rect(Rect2i(points, 0, points, points), Color(1, 1, 0, 0))
	var window := Rect2i(first, Vector2i(points, points))
	var held := Rect2i(paint_origin, paint.get_size())
	var both: Rect2i = window.intersection(held)
	if both.size.x > 0 and both.size.y > 0:
		near_image.blit_rect(paint, Rect2i(both.position - paint_origin, both.size), both.position - first)
		near_image.blit_rect(ways, Rect2i(both.position - paint_origin, both.size), both.position - first + Vector2i(points, 0))
	if near_texture == null:
		near_texture = ImageTexture.create_from_image(near_image)
	else:
		near_texture.update(near_image)
	return true

## Hands a land material what it reads of these (land_paint.gdshaderinc): world_paint, paint_on and paint_ways_on (the window
## holds the ways' offsets beside the paint).
func bind(material: ShaderMaterial) -> void:
	material.set_shader_parameter("world_paint", near_texture)
	material.set_shader_parameter("paint_on", near_texture != null)
	material.set_shader_parameter("paint_ways_on", near_texture != null)
