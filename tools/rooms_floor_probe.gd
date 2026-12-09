extends "res://tools/lib/tool_base.gd"

# Where a few rooms stand in the loaded world, with the land (the game's own load, world.tscn): frame, cell, storey,
# room_floor(), stand_height(), the land at the middle, built_floor(), land_holds(), the bake's fixed floor. Headless.
#
#   ./run.sh --headless --script tools/rooms_floor_probe.gd -- --map=$(tools/store_paths.py map) --rooms=761,610

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

func run() -> void:
	var ids: PackedStringArray = []
	ids = HeadlessWorld.list("rooms", ids)
	var world: Node = load("res://scenes/world.tscn").instantiate()
	world.auto_load = false
	world.persist_settings = false
	root.add_child(world)
	world.startup_watch.begin_load(HeadlessWorld.require(), HeadlessWorld.OVERLAY)
	if not await await_until(func() -> bool: return not world.loading, 300.0, "the map load"):
		end_test(1)
		return
	var layout: MapLayout = (world.catalogue as MapCatalogue).layout
	var ground: GroundHeight = layout.ground
	for id: String in ids:
		checks_run += 1
		var middle: Vector2 = layout.rect_of(id).get_center()
		var fixed: Variant = ground.land.surface.room_fixed.get(id) if ground.land.surface != null else null
		print("%s %s frame=%s cell=%s storey=%d floor=%.2f stand=%.2f land=%.2f built=%s holds=%s raise=%.2f fixed=%s moved=%s" % [id,
			str((world.catalogue as MapCatalogue).rooms[id].get("name", "")), layout.frame_of(id), layout.cell_of(id), layout.storey_of(id), ground.room_floor(id),
			ground.stand_height(id), ground.at(middle.x * Grid.SIZE, -middle.y * Grid.SIZE), GroundHeight.built_floor(layout, id),
			ground.land_holds(id), ground.raise_of(id), fixed, layout.places.moved.get(id, {})])
		for direction: String in ["up", "down"]:
			var way: Dictionary = RoomLayout.placed_ways(world.catalogue, world.overlay, id).get(direction, {})
			if not way.is_empty():
				var shown: Dictionary = way.duplicate()
				shown.erase("ground_route")
				if shown.has("ground_way"):
					var plan: Dictionary = (shown["ground_way"] as Dictionary).duplicate()
					var heights: PackedStringArray = []
					for p: Vector3 in plan["profile"]:
						heights.append("%.1f" % p.y)
					plan["profile"] = " ".join(heights)
					shown["ground_way"] = plan
				print("  %s %s: %s" % [id, direction, shown])
	end_test(0)
