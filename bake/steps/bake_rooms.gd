extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var map_path: String = BakeLoad.map_argument()
	if map_path.is_empty():
		quit(2)
		return
	var out: String = BakeLoad.argument("emit")
	if out.is_empty():
		push_error("bake_rooms: --emit=FILE is required (bake/transform_rooms.py)")
		quit(2)
		return
	if BakeFolder.story_on() or FileAccess.file_exists(BakeFolder.named(BakeFolder.WORLD)) or BakeFolder.trial().is_empty():
		push_error("bake_rooms: reads no land: run it with MUME_WORLD_FINE=<an empty folder> INDEMMA_HEIGHTS=off (bake/transform_rooms.py)")
		quit(2)
		return
	LandAsk.asking({})
	var laid: LayoutPipeline.LayoutResult = BakeLoad.load(map_path, false, false, BakeLoad.argument("overlay"))
	if not laid.error.is_empty():
		push_error(laid.error)
		quit(1)
		return
	var facts: Dictionary = RoomFactRules.all_of(laid.catalogue, laid.overlay)
	var file := FileAccess.open(out, FileAccess.WRITE)
	if file == null:
		push_error("bake_rooms: cannot write " + out)
		quit(1)
		return
	file.store_string(JSON.stringify(facts))
	file.close()
	print("bake_rooms: %d rooms -> %s" % [(facts["rooms"] as Dictionary).size(), out])
	quit(0)
