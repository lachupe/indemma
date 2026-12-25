extends "res://bake/steps/bake_step.gd"

const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var jobs: String = argument("jobs")
	if jobs.is_empty():
		push_error("far_rasters: --jobs=DIR is required")
		done(2)
		return
	var started: int = Time.get_ticks_msec()
	var surface := WorldSurfaceScript.new()
	if not surface.load_file(jobs.path_join(BakeFolder.WORLD)):
		push_error("far_rasters: %s" % surface.error)
		done(1)
		return
	if surface.cover_cells.is_empty():
		push_error("far_rasters: no cover cells: cover.bin is missing or unreadable (%s)" % "; ".join(surface.notes))
		done(1)
		return
	var rows: RoomRowsFile = RoomRowsFile.open(jobs)
	if rows == null:
		push_error("far_rasters: no room rows in %s" % jobs)
		done(1)
		return
	var heights: Dictionary = TypedRead.dict_of(BakeFolder.heights_of(jobs))
	var marshes: Dictionary = TypedRead.dict(heights, "marshiness")
	if marshes.is_empty():
		push_error("far_rasters: no marshiness in %s" % BakeFolder.heights_path(jobs))
		done(1)
		return
	var table: GroundTable = GroundTable.of_rows(rows, func(id: String) -> float: return TypedRead.num(marshes, id))
	var input: GroundRaster.BaseInput = GroundRaster.input_of(table, GroundInput.of_rows(rows, table), rows, GroundSight.far(rows),
		Rect2i(surface.west, surface.north, surface.width, surface.height), rows.paths_drawn)
	var built: Dictionary = GroundRaster.build(input)
	var base: GroundRaster.Base = built["base"]
	var cells: Array[Image] = LandBind.cells_of(surface)
	var layers: Dictionary = {"grounds": base.grounds, "roads": base.roads, "offsets": base.offsets,
		"cover_base": cells[0].get_data(), "cover_region": cells[1].get_data(), "mask": built["chain"]}
	for name: String in layers:
		var out := FileAccess.open(jobs.path_join("%s.bin" % name), FileAccess.WRITE)
		out.store_buffer(layers[name])
		out.close()
	var meta := FileAccess.open(jobs.path_join("far_rasters.json"), FileAccess.WRITE)
	meta.store_string(JSON.stringify({"width": surface.width, "height": surface.height, "west": surface.west, "north": surface.north,
		"mask_texels": GroundRaster.MASK_TEXELS}))
	meta.close()
	print("far_rasters: %d x %d cells in %.1f s" % [surface.width, surface.height, float(Time.get_ticks_msec() - started) / 1000.0])
	done(0)
