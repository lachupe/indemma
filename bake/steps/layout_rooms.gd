extends SceneTree

const SCHEMA: int = 1
const SIDES: Array[String] = ["west", "north", "east", "south"]
const DIRECTIONS: Array[String] = ["west", "north", "east", "south", "up", "down"]

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var map_path: String = BakeLoad.map_argument()
	var out: String = BakeLoad.argument("emit")
	if map_path.is_empty() or out.is_empty():
		push_error("layout_rooms: --map=SEED and --emit=FILE are required (bake/transform_layout_rooms.py)")
		quit(2)
		return
	if BakeFolder.story_on() or FileAccess.file_exists(BakeFolder.named(BakeFolder.WORLD)) or BakeFolder.trial().is_empty():
		push_error("layout_rooms: reads no land: run it with MUME_WORLD_FINE=<an empty folder> INDEMMA_HEIGHTS=off (bake/transform_layout_rooms.py)")
		quit(2)
		return
	LandAsk.asking({})
	var laid: LayoutPipeline.LayoutResult = BakeLoad.load(map_path, false, false, BakeLoad.argument("overlay"))
	if not laid.error.is_empty():
		push_error(laid.error)
		quit(1)
		return
	var layout: MapLayout = laid.catalogue.layout
	layout.build_incoming()
	var rooms: Dictionary = {}
	for key: Variant in laid.catalogue.rooms:
		rooms[str(key)] = room_of(laid.catalogue, layout, str(key))
	var file := FileAccess.open(out, FileAccess.WRITE)
	if file == null:
		push_error("layout_rooms: cannot write " + out)
		quit(1)
		return
	file.store_string(JSON.stringify({"schema": SCHEMA, "paths_drawn": layout.paths_drawn, "rooms": rooms}))
	file.close()
	print("layout_rooms: %d rooms -> %s" % [rooms.size(), out])
	quit(0)

static func room_of(catalogue: MapCatalogue, layout: MapLayout, id: String) -> Dictionary:
	var frame: StringName = layout.frame_of(id)
	var space: StringName = layout.space_of(id)
	var cell: Vector3i = layout.cell_of(id)
	var rect: Rect2 = layout.rect_of(id)
	var parents: Array = []
	var up: StringName = space
	for step: int in range(64):
		if up == MapLayout.WORLD:
			break
		up = layout.parent_of(up)
		parents.append(str(up))
	var beside: Array = []
	var side_doors: Array = []
	var door_only: Array = []
	var outer: Array = []
	var inner: Array = []
	for side: int in range(4):
		beside.append(layout.beside(id, side))
		side_doors.append(not layout.side_door(id, side).is_empty())
		door_only.append(str(layout.door_only(id, side)))
		outer.append(str(SpaceNesting.outer_portal(layout, id, side)))
		inner.append(not SpaceRead.inner_footprint(layout, id, side).is_empty())
	var around: Array = []
	for y: int in range(-1, 2):
		for x: int in range(-1, 2):
			if x != 0 or y != 0:
				around.append(layout.rooms_at(frame, cell + Vector3i(x, y, 0)))
	var steps: Dictionary = {}
	for direction: String in DIRECTIONS:
		var side: int = SIDES.find(direction)
		var each: Dictionary = {}
		for target: String in ExitRule.of_room(catalogue.rooms, id, direction):
			var adjacent: bool = RectIndex.adjacent(layout, id, target, side) if side >= 0 \
				else layout.frame_of(id) == layout.frame_of(target) and layout.cell_of(target) - cell == Vector3i(0, 0, 1 if direction == "up" else -1)
			var origin: Vector3i = layout.cell_of(id)
			var rise: float = RectIndex.room_transform(layout, target, frame, origin).origin.y - RectIndex.room_transform(layout, id, frame, origin).origin.y
			each[target] = {"adjacent": adjacent, "rise": rise}
		if not each.is_empty():
			steps[direction] = each
	var paths: Array = []
	for record: PathRecord in layout.paths_touching(id):
		var crossings: Array = []
		for crossing: PathRecord.Crossing in record.crossings:
			crossings.append([crossing.cell.x, crossing.cell.y, crossing.side, crossing.offset])
		paths.append({"from": record.from, "to": record.to, "pivot": record.pivot, "dir": record.dir, "kind": record.kind,
			"river": record.river, "enter_side": record.enter_side, "crossings": crossings})
	var in_space: Rect2 = layout.rect_in(id, space)
	var under: Array = []
	for other: String in layout.taken_by(in_space, space, cell.z - 1):
		under.append(other)
	var level: Array = []
	for other: String in layout.taken_by(in_space, space, cell.z, [id]):
		level.append([other, layout.ground.room_floor(other)])
	var settlement: Dictionary = {}
	var village: StringName = Settlements.settlement_of(layout, id)
	if village != MapLayout.WORLD:
		var record: Dictionary = layout.space(village)
		settlement = {"space": str(village), "members": (record.get("members", []) as Array).map(func(m: Variant) -> String: return str(m)),
			"front": str((record.get("front", {}) as Dictionary).get("room", "")),
			"claimed": (record.get("claimed", []) as Array).map(func(m: Variant) -> String: return str(m))}
	var flow: Vector2 = WaterFlow.flow(catalogue, id)
	var cell_rooms: Array = []
	for south: int in range(-1, 2):
		for east: int in range(-1, 2):
			cell_rooms.append(id if east == 0 and south == 0 else GroundEdges.cell_room(layout, id, east, south))
	return {"deck_over": LayoutLand.deck_over(layout, id), "under_bridge": LandRead.under_bridge(layout, id),
		"river_under": MapLayout.river_under(layout, id), "deck_banks": LandRead.deck_banks(layout, id), "flow": [flow.x, flow.y], "by_cell": ElevationRead.by_cell(layout, id), "cell_rooms": cell_rooms, "settlement": settlement,
		"frame": str(frame), "space": str(space), "family": layout.family_of(space), "walls": str((layout.space(space).get("entry", {}) as Dictionary).get("walls", "")), "parents": parents, "group": str(layout.group_of(id)),
		"cell": [cell.x, cell.y, cell.z], "centre": [rect.get_center().x, rect.get_center().y], "size": [rect.size.x, rect.size.y],
		"scale": layout.scale_of(id), "realised": layout.realised(id), "floor": layout.ground.room_floor(id), "beside": beside,
		"around": around, "side_door": side_doors, "door_only": door_only, "outer_portal": outer, "inner_footprint": inner,
		"side_models": (layout.side_models_of(id).keys() as Array), "incoming": layout.frames.incoming.get(id, []), "steps": steps,
		"paths": paths, "under": under, "level": level}
