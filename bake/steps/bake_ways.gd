extends "res://bake/steps/bake_step.gd"

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var map_path: String = BakeLoad.map_argument()
	var emit: String = BakeLoad.argument("emit")
	if map_path.is_empty() or emit.is_empty():
		push_error("bake_ways: --map= and --emit= are needed")
		done(2)
		return
	var started: int = Time.get_ticks_msec()
	if not FileAccess.file_exists(BakeFolder.baking(FrontStairsRead.NAME)):
		push_error("bake_ways: %s has no %s (the layout step's, copied in by the land bake)" % [BakeFolder.folder(), FrontStairsRead.NAME])
		done(1)
		return
	var table: Dictionary = BakeLoad.edge_table()
	if table.is_empty():
		done(1)
		return
	var laid: LayoutPipeline.LayoutResult = BakeLoad.load(map_path, true, false, "", true, [], table)
	if not laid.error.is_empty():
		push_error(laid.error)
		done(1)
		return
	var refused: String = LayoutEmit.write(laid.catalogue, emit)
	if not refused.is_empty():
		push_error("bake_ways: %s" % refused)
		done(1)
		return
	print("bake_ways: the layout of %d rooms on %s -> %s (%.1f s)" % [laid.catalogue.rooms.size(), BakeFolder.folder(), emit, (Time.get_ticks_msec() - started) / 1000.0])
	done(0)
