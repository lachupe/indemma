extends SceneTree

# The helper of tools/place_by_hand.py. Headless, read only, the shipped layers alone (no user overlay):
#
#   ./run.sh --headless --no-header --script tools/place_by_hand_probe.gd -- --map=$(tools/store_paths.py map) 1637 101440
#
# The layout as the game lays it out, and for each room asked its key,
# frame, space, rectangle in its frame (float cells: the middle's east and north, its width and depth), storey,
# elevation, storey in its miniature, the stale hand lines naming it, and every exit with the room it leads to and
# whether the two meet (across a side for north, east, south and west: MapLayout.beside(); over or under for up and
# down: RectIndex.above() and below(); between frames: a reciprocal drawn Portal on the edge table, agreeing with the
# current layout); with the spaces those rooms are in (display, scale, footprint, anchor) and
# the layout's warnings that name a space, and the hand space entries that bind no room (`unbound`,
# SpaceRulesLoad.unbound_entries()). As JSON on stdout.
#
# Each room's `base` is the cell its lines' `was` must name: RoomPositions.base_cell(), where it stands without a hand,
# in `base_frame`, the frame its lines are read in ("" the world; a miniature's own) -- the one base the editor writes
# (OpsRooms.write_centre()) and the layout checks a line against (MapLayout.base_moved), never the place a rule or a
# line draws it (FIX.501: a spec's own `was`, the drawn place or the line's old `at`, left the line lost at once).
# Its `lost` lines (OpsWhere.lost(): the hand's line not applied, or applied over a base that moved) and its
# `clashes` (OpsClashes.find(): a hand's line that leaves two rooms in one place), each in words; its `dead` lines
# (MapOverlay.dead_positions(): field, frame made in, reason).

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const DIRECTIONS: Array[String] = ["north", "east", "south", "west", "up", "down"]

func _initialize() -> void:
	var map_path: String = ""
	var ids: Array[String] = []
	map_path = HeadlessWorld.argument("map", map_path)
	ids.assign(HeadlessWorld.positional())
	var options := LayoutPipeline.Options.new()
	options.check_edits = false
	var result: LayoutPipeline.LayoutResult = LayoutPipeline.load(map_path, OverlayMerge.stack(MapOverlay.SPACES), options)
	if not result.error.is_empty():
		printerr(result.error)
		quit(2)
		return
	LayoutPipeline.commit(result)
	var catalogue: MapCatalogue = result.catalogue
	var layout: MapLayout = result.layout
	var ops := GeometryOps.new(catalogue, result.overlay, layout)
	var lost: Dictionary[String, PackedStringArray] = {}
	for item: Dictionary in OpsWhere.lost(ops):
		if not lost.has(str(item["room"])):
			lost[str(item["room"])] = PackedStringArray()
		lost[str(item["room"])].append(OpsWhere.lost_line(ops, item))
	var clashes: Dictionary[String, PackedStringArray] = {}
	for clash: Dictionary in OpsClashes.find(ops):
		for room: Variant in clash["rooms"]:
			if not clashes.has(str(room)):
				clashes[str(room)] = PackedStringArray()
			clashes[str(room)].append(OpsClashes.clash_line(ops, clash))
	var dead: Dictionary[String, Array] = {}
	for line: Dictionary in OverlayPositions.dead_positions(result.overlay, layout):
		if not dead.has(str(line["room"])):
			dead[str(line["room"])] = []
		dead[str(line["room"])].append({"field": str(line["field"]), "frame": str(line.get("frame", "")), "reason": str(line.get("reason", ""))})
	var rooms: Dictionary = {}
	var spaces: Dictionary = {}
	for id: String in ids:
		if not catalogue.room_table.has(id):
			rooms[id] = {"error": "no such room"}
			continue
		var rect: Rect2 = layout.rect_of(id)
		var exits: Array = []
		for direction: String in DIRECTIONS:
			for other: String in catalogue.room_table.leads(id, direction):
				var meets: bool = way_meets(catalogue, layout, id, direction, other)
				var there: Rect2 = layout.rect_of(other)
				exits.append({"dir": direction, "to": other, "name": catalogue.room_table.name_of(other), "frame": str(layout.frame_of(other)),
					"at": [there.get_center().x, there.get_center().y, layout.storey_of(other)], "meets": meets})
		var stale: Array = []
		for entry: Dictionary in layout.places.stale:
			if str(entry.get("room", "")) == id:
				stale.append(str(entry))
		var space: StringName = layout.space_of(id)
		if space != MapLayout.WORLD and not spaces.has(str(space)):
			var record: Dictionary = layout.space(space)
			spaces[str(space)] = {"display": str(record.get("display", "")), "scale": record.get("scale", 0.0), "anchor": SpaceSchema.front_room(record),
				"front_fit": str(record.get("front_fit", {})), "footprint_by": str(record.get("footprint_by", "")), "parent": str(record.get("parent", "")),
				"way": SpaceSchema.front_stair(record), "fallbacks": str(record.get("fallbacks", []))}
		var base: Vector3i = RoomPositions.base_cell(layout, id)
		rooms[id] = {"key": OverlayKeys.stable_key(catalogue, id), "name": catalogue.room_table.name_of(id), "frame": str(layout.frame_of(id)),
			"base": [base.x, base.y, base.z], "base_frame": "" if space == MapLayout.WORLD else str(space),
			"lost": Array(lost.get(id, PackedStringArray())), "clashes": Array(clashes.get(id, PackedStringArray())),
			"space": str(space), "at": [rect.get_center().x, rect.get_center().y, layout.storey_of(id)], "size": [rect.size.x, rect.size.y],
			"elevation": snappedf(layout.ground.raise_of(id), 0.01), "sub_storey": layout.lifted.subs.get(id, null), "stale": stale, "dead": dead.get(id, []), "exits": exits}
	var warnings: Array = []
	for line: String in layout.warnings:
		if line.begins_with("Space"):
			warnings.append(line)
	var stale_all: Array = []
	for entry: Dictionary in layout.places.stale:
		stale_all.append(str(entry))
	var unbound: Array[String] = []
	if str(FoundLayer.check(result.overlay.found)["state"]) != "missing":
		unbound = SpaceRulesLoad.unbound_entries(result.overlay, SpaceRulesLoad.from_found(result.overlay.found, catalogue), catalogue)
	printraw(JSON.stringify({"rooms": rooms, "spaces": spaces, "warnings": warnings, "stale": stale_all, "unbound": unbound}))
	quit(0)


static func way_meets(catalogue: MapCatalogue, layout: MapLayout, room: String, direction: String, other: String) -> bool:
	if layout.frame_of(other) == layout.frame_of(room):
		if direction in MapLayout.HORIZONTAL:
			var side: int = MapLayout.HORIZONTAL.find(direction)
			return other in layout.beside(room, side) or RectIndex.stair_across(layout, room, other, side)
		return other in (RectIndex.above(layout, room) if direction == "up" else RectIndex.below(layout, room))
	var back: String = BakedRooms.opposite(direction)
	if back.is_empty() or catalogue.room_table.leads(room, direction) != [other] or catalogue.room_table.leads(other, back) != [room]:
		return false
	if not BakedEdges.stands(catalogue):
		return false
	var ways: BakedEdges = BakedEdges.of(catalogue)
	if ways == null or not ways.loaded():
		return false
	var edge: EdgeWay = ways.record(room, direction)
	if edge == null or edge != ways.record(other, back) or edge.kind != EdgeWay.DRAWN or edge.passage != "into-space":
		return false
	if edge.bent or edge.one_way or not edge.exit_a or not edge.exit_b or edge.far_of(room) != other or edge.far_of(other) != room:
		return false
	var from_a: bool = edge.face_of(room) == "a"
	var forward: String = edge.dir_a if from_a else edge.dir_b
	var reverse: String = edge.dir_b if from_a else edge.dir_a
	if direction != forward or back != reverse:
		return false
	if _portal_meets(layout, edge, edge.portal, edge.portal):
		return true
	for entry: Dictionary in TypedRead.arr(edge.portal, "spaces"):
		var piece: Dictionary = TypedRead.dict(TypedRead.dict(edge.portal, "by_space"), TypedRead.text(entry, "space"))
		if _portal_meets(layout, edge, entry, piece):
			return true
	return false


static func _portal_meets(layout: MapLayout, edge: EdgeWay, entry: Dictionary, piece: Dictionary) -> bool:
	var face: String = TypedRead.text(entry, "face")
	var look: String = TypedRead.text(entry, "look")
	if face not in ["a", "b"] or look not in ["model", "door", "window", "stairwell"] or TypedRead.text(piece, "piece") in ["", "none"]:
		return false
	var source: String = edge.a if face == "a" else edge.b
	var direction: String = edge.dir_a if face == "a" else edge.dir_b
	var target: String = edge.far_of(source)
	var space := StringName(TypedRead.text(entry, "space"))
	if space == MapLayout.WORLD or space != layout.space_of(target) or layout.drawn_frame(space) != layout.frame_of(target):
		return false
	var portal: Dictionary = layout.portal(space, "%s %s" % [source, direction])
	return (TypedRead.text(portal, "room") == source and TypedRead.text(portal, "dir") == direction
		and TypedRead.text(portal, "to") == target and TypedRead.text(portal, "space") == str(space) and TypedRead.text(portal, "look") == look)
