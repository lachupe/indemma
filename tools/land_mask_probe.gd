extends SceneTree

# What the land gives way to round a place (the see-through hunt, height/mesh): loads the map at --room=, lets the window build,
# then prints for each cell of a box round it (--reach=, default 6) the land's mask there (WorldTerrain's base mask, 2 x 2 texels
# a cell: 255 a room's plate, FOOTPRINT_MARK a portal's footprint), the detail mask (the rooms built in detail round the
# character), the rooms of the ground storey there (retired: the land draws them), the space whose footprint claims the cell
# and the land's height at the cell's middle. Headless.
#
#   ./run.sh --headless --script res://tools/land_mask_probe.gd -- --map=$(tools/store_paths.py map) --room=8604 [--reach=6]

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var room: String = HeadlessWorld.argument("room", "8604")
	var reach: int = int(HeadlessWorld.argument("reach", "6"))
	var world: Node = HeadlessWorld.open_world(self, "land_mask_probe")
	if world == null:
		return
	world.auto_load = false
	world.persist_settings = false
	root.add_child(world)
	world.initial_reference = "local:" + room
	world.startup_watch.begin_load(HeadlessWorld.require(), OverlaySchema.GAME_OVERLAY)
	while world.loading:
		await process_frame
	for _i: int in range(240):
		await process_frame
	var catalogue: MapCatalogue = world.catalogue
	var layout: MapLayout = catalogue.layout
	var terrain: Node = world.world_terrain
	var base: GroundRaster.Base = terrain.takeup.base
	var textures: Variant = terrain.textures
	var detail: PackedByteArray = textures.detail_bytes
	var cell: Vector3i = layout.cell_of(room)
	var claims: Dictionary = SpaceRead.footprints(layout, MapLayout.WORLD)
	print("LM room=%s cell=%s detail_bytes=%d" % [room, str(cell), detail.size()])
	var per: int = GroundRaster.MASK_TEXELS
	var stride: int = base.width * per
	var dcells: int = textures.DETAIL_CELLS
	var centre := Vector2i(roundi(terrain.focus_xz.x / Grid.SIZE) + terrain.origin.x, roundi(-terrain.focus_xz.y / Grid.SIZE) + terrain.origin.y)
	var dwest: int = centre.x - dcells / 2
	var dnorth: int = centre.y + dcells / 2 - 1
	for y: int in range(cell.y + reach, cell.y - reach - 1, -1):
		for x: int in range(cell.x - reach, cell.x + reach + 1):
			var marks: Array[int] = []
			var details: Array[int] = []
			for b: int in range(per):
				for a: int in range(per):
					var i: int = (x - base.west) * per + a
					var j: int = (base.north - y) * per + b
					marks.append(base.mask[j * stride + i] if i >= 0 and j >= 0 and j * stride + i < base.mask.size() else -1)
					var di: int = (x - dwest) * per + a
					var dj: int = (dnorth - y) * per + b
					var side: int = dcells * per
					details.append(detail[dj * side + di] if di >= 0 and dj >= 0 and di < side and dj < side else -1)
			var rooms: PackedStringArray = []
			for id: Variant in layout.rooms_at(MapLayout.WORLD, Vector3i(x, y, 0)):
				rooms.append("%s(s%d%s%s)" % [str(id), layout.storey_of(str(id)), "",
					" draws" if layout.ground.land_draws(str(id)) else ""])
			var claim: Variant = claims.get(Vector3i(x, y, 0))
			var height: float = layout.ground.land_at_point(x * Grid.SIZE, -y * Grid.SIZE)
			if rooms.is_empty() and claim == null and marks.max() <= 0 and details.max() <= 0:
				continue
			print("LM %d,%d owned=%s mask=%s detail=%s land=%.1f rooms=%s claim=%s" % [x, y, str(layout.ground.owns(Vector2i(x, y))), str(marks), str(details), height, ",".join(rooms),
				str(claim) + ("(%s)" % str(layout.space(StringName(str(claim))).get("display", "")) if claim != null else "")])
	for space: StringName in terrain._horizon.hidden_tiles:
		print("LM tile %s %s cells=%s" % [str(space), str(layout.space(space).get("display", "")), str(terrain.takeup.base.space_cells.get(space, []))])
	print("LM done")
	quit(0)
