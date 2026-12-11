extends "res://bake/steps/bake_step.gd"

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var map_path: String = BakeLoad.map_argument()
	var out: String = BakeLoad.argument("out")
	var shard: PackedStringArray = BakeLoad.argument("shard").split("/")
	if map_path.is_empty() or out.is_empty() or shard.size() != 2 or int(shard[1]) < 1:
		push_error("room_tiles: --map, --out and --shard=K/N are required")
		done(2)
		return
	var began: int = Time.get_ticks_msec()
	var laid: LayoutPipeline.LayoutResult = BakeLoad.load(map_path, true, false, OverlaySchema.GAME_OVERLAY)
	if not laid.error.is_empty():
		push_error(laid.error)
		done(1)
		return
	var loaded: int = Time.get_ticks_msec()
	var catalogue: MapCatalogue = laid.catalogue
	var ids: Array = catalogue.rooms.keys().filter(func(id: Variant) -> bool: return catalogue.drawn(str(id)))
	ids.sort_custom(func(a: Variant, b: Variant) -> bool: return str(a) < str(b))
	var file := FileAccess.open(out, FileAccess.WRITE)
	if file == null:
		push_error("room_tiles: cannot write %s" % out)
		done(1)
		return
	var knowledge := WayKnowledge.new()
	var count: int = 0
	for k: int in range(int(shard[0]), ids.size(), int(shard[1])):
		var ground: RoomFloor = RoomFloor.of(catalogue, laid.overlay, str(ids[k]), knowledge)
		if not ground.laid:
			continue
		var sink: RoomSink = ground.produce()
		sink.stamp = ground.stamp()
		file.store_line(sink.dump_line())
		count += 1
	file.close()
	print("room_tiles: %d rooms in %.1f s (the map laid out in %.1f s), shard %s" % [count,
		float(Time.get_ticks_msec() - loaded) / 1000.0, float(loaded - began) / 1000.0, "/".join(shard)])
	done(0)
