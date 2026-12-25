class_name LandPaint
extends RefCounted

const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")

var paint: Image = null
var ways: Image = null
var paint_origin := Vector2i.ZERO
var _surface_id: int = 0
var load_ms: int = 0
var notes: Array[String] = []

func note(reason: String) -> void:
	notes.append(reason)
	push_warning("LandPaint: %s" % reason)

func take(surface: WorldSurfaceScript) -> void:
	if surface == null or not surface.loaded:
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
					push_error("LandPaint: %s has no usable paint_ways.bin (the bake that wrote the paint did not write its ways): rebake it; cover grows on the painted paths" % folder)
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
	_surface_id = 0
