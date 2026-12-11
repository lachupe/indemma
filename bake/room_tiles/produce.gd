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
	var world: BakedWorld = BakedWorld.open(map_path)
	if not world.error.is_empty():
		push_error(world.error)
		done(1)
		return
	var loaded: int = Time.get_ticks_msec()
	var catalogue: MapCatalogue = world.catalogue
	var ids: Array = catalogue.rooms.keys().filter(func(id: Variant) -> bool: return catalogue.drawn(str(id)))
	ids.sort_custom(func(a: Variant, b: Variant) -> bool: return str(a) < str(b))
	var file := FileAccess.open(out, FileAccess.WRITE)
	if file == null:
		push_error("room_tiles: cannot write %s" % out)
		done(1)
		return
	var knowledge := WayKnowledge.new()
	var count: int = 0
	var dressed: int = 0
	for k: int in range(int(shard[0]), ids.size(), int(shard[1])):
		var id: String = str(ids[k])
		var ground: RoomFloor = RoomFloor.of(catalogue, world.overlay, id, knowledge)
		var dress: Dictionary = {}
		if DressingStore.dressed(catalogue, id, ground.dressed):
			for kit: String in DressingStore.TREE_KITS:
				ProjectSettings.set_setting(GraphicsWords.KIT_SETTING, kit)
				var site: DressingSite = DressingSite.of(catalogue, world.overlay, id, knowledge, ground.facts, ground.sides_known, kit == "light")
				dress[kit] = DressingStore.dump(site, site.place())
			dressed += 1
		if not ground.laid and dress.is_empty():
			continue
		var sink: RoomSink = ground.produce()
		sink.stamp = ground.stamp()
		var line: Dictionary = sink.to_dump()
		if not dress.is_empty():
			line["dress"] = dress
		file.store_line(JSON.stringify(line, "", true, true))
		count += 1
	file.close()
	print("room_tiles: %d rooms (%d dressed) in %.1f s (the map read in %.1f s), shard %s" % [count, dressed,
		float(Time.get_ticks_msec() - loaded) / 1000.0, float(loaded - began) / 1000.0, "/".join(shard)])
	done(0)
