# ticket: FEAT.118
extends "res://tools/lib/tool_base.gd"

# FEAT.118 P2: the land rooms of the bake, room by room, against the bake being probed (MUME_WORLD_FINE=DIR):
# the floor the client stands the room at (room_floor()), the floor the bake solved (heights.json `floor`), the land at the room's middle, whether the
# land holds the room, whether it is a built floor. One JSON line per room with --out=FILE, a summary printed. Headless, read only.
#
#   MUME_WORLD_FINE=DIR ./run.sh --headless --script res://tools/land_rooms_probe.gd -- --map=$(tools/store_paths.py map) [--out=FILE]

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

func run() -> void:
	var out: String = ""
	out = HeadlessWorld.argument("out", out)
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
	var lines: PackedStringArray = []
	var spaces: int = 0
	var rooms: int = 0
	var open_bad: int = 0
	var worst_open: float = 0.0
	var built: int = 0
	var built_bad: int = 0
	var worst_built: float = 0.0
	var not_baked: int = 0
	for id: StringName in SpaceRead.space_ids(layout):
		if not layout.miniature_space(id) or not LayoutLand.land_rooms(layout, id):
			continue
		spaces += 1
		for member: Variant in layout.space(id).get("members", []):
			var room: String = str(member)
			if not (world.catalogue as MapCatalogue).rooms.has(room) or not layout.realised(room):
				continue
			rooms += 1
			var middle: Vector2 = layout.rect_of(room).get_center()
			var land: float = ground.at(middle.x * Grid.SIZE, -middle.y * Grid.SIZE)
			var floor_h: float = ground.room_floor(room)
			# heights.json's own floor for the room: what the planes stage solved (baked_floor() reads the land at the middle, so it cannot disagree with it)
			var entry: Variant = ground.land.surface.room_heights.get(room) if ground.land.surface != null else null
			var solved: float = float((entry as Dictionary).get("floor", NAN)) if entry is Dictionary else NAN
			var baked: bool = ground.baked_land_room(room)
			var is_built: bool = GroundHeight.built_floor(layout, room)
			var held: bool = ground.land_holds(room)
			if not baked:
				not_baked += 1
			if is_built:
				built += 1
			elif absf(solved - land) > 0.05:
				open_bad += 1
			if is_built:
				worst_built = maxf(worst_built, absf(solved - land))
				if absf(solved - land) > 0.05:
					built_bad += 1
			else:
				worst_open = maxf(worst_open, absf(solved - land))
			lines.append(JSON.stringify({"space": str(id), "name": str(layout.space(id).get("name", "")), "room": room, "terrain": layout.terrain_of(room),
				"scale": float(layout.space(id).get("scale", 1.0)), "floor": floor_h, "solved": solved, "land": land, "off": solved - land,
				"held": held, "built": is_built, "baked_land_room": baked, "lift": float(layout.lifted.lifts.get(room, 0.0))}))
	print("land_rooms_probe: spaces %d rooms %d built %d open_off_over_0.05 %d worst_open %.3f built_off_over_0.05 %d worst_built %.3f not_baked %d" % [spaces, rooms, built, open_bad, worst_open, built_bad, worst_built, not_baked])
	checks_run += 1
	if not out.is_empty():
		var file := FileAccess.open(out, FileAccess.WRITE)
		file.store_string("\n".join(lines) + "\n")
		file.close()
	end_test(0)
