# tier: map
extends "res://tests/test_support.gd"


const MapSource = preload("res://tests/map_source.gd")
const ExitLines = preload("res://src/runtime/world/exit_lines.gd")

const LEVEL_ROOMS: Array = [
	["37958", "37959", "37960"],
	["37894", "37895", "37896", "94997"],
	["37835"],
	["34314", "34315", "34316"],
	["37452", "37453"],
	["37520", "37521"],
	["37813"],
	["37770", "37771"],
	["37216", "37217"],
]
const STAIR_ENDS: Array[String] = ["38236", "38003", "38942"]
const AT_THE_TOWER: Array[String] = ["37520", "37521", "37813", "37770", "37771"]

var failed: bool = false
var app: MapExplorer
var layout: MapLayout

class CountingTable extends RoomTable:
	var asked: int = 0

	func by_server(server: String) -> String:
		asked += 1
		return super(server)

func _initialize() -> void:
	call_deferred("run")

func settle_scene() -> void:
	await await_frames_until(func() -> bool: return app.window.drawn_whole())
	await create_timer(1.5).timeout
	for i: int in range(6):
		await process_frame

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	while app.loading:
		await process_frame
	layout = app.catalogue.layout
	check_layout()
	check_levels()
	check_readings()
	await check_drawn("37771")
	await check_drawn("37216")
	await check_core()
	await check_drawn("37958")
	check_asks("37959")
	await check_stair()
	app.navigator.confirm_room("38942", true)
	await settle_scene()
	var shaft: Node3D = app.window.chimney_shaft
	check(not shaft.visible, "Beneath the Tower (38942, storey 15), where the stair ends: no shaft")
	end_test(1 if failed else 0)

func check_layout() -> void:
	var frame: StringName = layout.frame_of("37771")
	var wrong: Array[String] = []
	var ids: Array[String] = []
	for group: Array in LEVEL_ROOMS:
		var first: String = str(group[0])
		for id: Variant in group:
			ids.append(str(id))
			if layout.frame_of(str(id)) != frame or layout.storey_of(str(id)) != layout.storey_of(first):
				wrong.append("%s on %d in %s" % [id, layout.storey_of(str(id)), layout.frame_of(str(id))])
	for id: String in STAIR_ENDS:
		ids.append(id)
		if layout.frame_of(id) != frame:
			wrong.append("%s in %s" % [id, layout.frame_of(id)])
	check(wrong.is_empty(), "The Chimney's rooms stand each level on one storey of Moria's frame, the stair's doors in it too: %s" % [wrong])
	var low: int = layout.storey_of(STAIR_ENDS[0])
	var high: int = layout.storey_of(STAIR_ENDS[2])
	var outside: Array[String] = []
	for group: Array in LEVEL_ROOMS:
		var storey: int = layout.storey_of(str(group[0]))
		if storey < low or storey >= high:
			outside.append("%s on %d" % [group[0], storey])
	check(outside.is_empty(), "Every level of the shaft stands from the stair's foot (%d) up to under its top (%d): %s" % [low, high, outside])
	check(layout.storey_of(STAIR_ENDS[0]) < layout.storey_of(STAIR_ENDS[1]) and layout.storey_of(STAIR_ENDS[1]) < layout.storey_of(STAIR_ENDS[2]),
		"The stair's foot, landing and top climb: %d, %d, %d" % [layout.storey_of(STAIR_ENDS[0]), layout.storey_of(STAIR_ENDS[1]), layout.storey_of(STAIR_ENDS[2])])
	var stair: Array[String] = []
	for id: int in range(38922, 38941):
		stair.append(str(id))
	var column: Array[String] = []
	for k: int in range(stair.size()):
		var cell: Vector3i = layout.cell_of(stair[k])
		if cell.z != -5 + k or Vector2i(cell.x, cell.y) != Vector2i(layout.cell_of(stair[0]).x, layout.cell_of(stair[0]).y):
			column.append("%s %s" % [stair[k], cell])
	check(column.is_empty(), "The Endless Stair's flights stand one a storey in one column from storey -5: %s" % [column])
	var apart: Array[String] = []
	for id: String in ids:
		for direction: String in ["north", "east", "south", "west"]:
			for to: String in app.catalogue.room_table.leads(id, direction):
				if to in ids and ExitLines.jump(layout, id, direction, to):
					apart.append("%s %s %s" % [id, direction, to])
	check(apart.is_empty(), "Every compass exit among the Chimney's rooms and the stair's doors meets: %s" % [apart])

func check_levels() -> void:
	var levels: Array[Dictionary] = ChimneyLevels.levels(app.catalogue)
	check(levels.size() == ChimneyLevels.LEVELS.size(), "Every level of the Chimney is found: %d of %d" % [levels.size(), ChimneyLevels.LEVELS.size()])
	var towers: Dictionary = {}
	for level: Dictionary in levels:
		var storey: int = int(level["storey"])
		if bool(level["tower"]):
			check(not towers.has(storey), "%s is the only level standing the tower on storey %d" % [level["name"], storey])
			towers[storey] = true
		var at: Vector2 = level["middle"]
		var clash: Array[String] = []
		for dy: int in range(-1, 2):
			for dx: int in range(-1, 2):
				for other: Variant in layout.rooms_at(level["frame"], Vector3i(roundi(at.x) + dx, roundi(at.y) + dy, storey)):
					var id: String = str(other)
					if id in AT_THE_TOWER:
						continue
					if layout.rect_of(id).grow(0.12).has_point(at):
						clash.append(id)
		check(clash.is_empty(), "%s (storey %d): the shaft's middle %s stands clear of every room but those its words put the tower at: %s"
			% [level["name"], storey, at, clash])
		var pocket: Array[Vector2i] = ChimneyLevels.pocket(app.catalogue, level)
		var taken: Array[Vector2i] = []
		for cell: Vector2i in pocket:
			if not layout.rooms_at(level["frame"], Vector3i(cell.x, cell.y, storey)).is_empty():
				taken.append(cell)
		check(pocket.size() >= 3 and taken.is_empty(), "%s: a pocket of %d free cells round the middle: taken %s" % [level["name"], pocket.size(), taken])
	var points: Dictionary = {}
	for level: Dictionary in levels:
		if bool(level["tower"]) and not level.has("core"):
			points[level["middle"]] = true
	check(points.size() == 1, "The tower stands at one point on every level, one column through them all: %s" % [points.keys()])
	for storey: int in towers.keys():
		var frame: StringName = layout.frame_of("37771")
		var cells: Dictionary[Rect2, bool] = {}
		for level: Dictionary in ChimneyLevels.on_storey(app.catalogue, frame, storey):
			for open: Rect2 in ChimneyLevels.openings(app.catalogue, level):
				cells[open] = true
		var holes: Array[Dictionary] = ChimneyLevels.holes_for(app.catalogue, frame, storey, Vector3i.ZERO)
		check(not cells.is_empty() and holes.size() == cells.size() and holes.all(func(hole: Dictionary) -> bool: return bool(hole.get("void", false))),
			"Storey %d: the rock is cut a void hole for each opening of the shaft: %d of %d" % [storey, holes.size(), cells.size()])
		check(towers.has(storey), "Storey %d of the Chimney stands the tower" % storey)
	check(ChimneyLevels.holes_for(app.catalogue, layout.frame_of("37771"), 3, Vector3i.ZERO).is_empty()
		and ChimneyLevels.holes_for(app.catalogue, MapLayout.WORLD, 8, Vector3i.ZERO).is_empty(),
		"No holes on a storey of no level, nor in the world")

func check_core() -> void:
	var middles: Dictionary[Vector2, bool] = {}
	for level: Dictionary in ChimneyLevels.levels(app.catalogue):
		if level.has("core"):
			var middle: Vector2 = level["middle"]
			middles[middle] = true
	if not ordered("6868746"):
		check(middles.is_empty(), "No model is ordered on the pillar's room, so every level keeps the one tower: %s" % [middles.keys()])
		return
	check(middles.size() == 1, "The stair's pillar is one column on its levels: %s" % [middles.keys()])
	for level: Dictionary in ChimneyLevels.levels(app.catalogue):
		if not level.has("core"):
			check(not ordered("4419893") or level["name"] != "the arch", "the arch's model is ordered, so its road splits round the pillar")
			continue
		var id: String = level["room"]
		app.navigator.confirm_room(id, true)
		await settle_scene()
		var shaft := app.window.chimney_shaft as ChimneyShaft
		check(shaft.visible and shaft.level.has("core") and shaft.tower != null, "%s: the stair's own pillar is the shaft's tower" % id)
		if shaft.tower == null:
			continue
		var spans: Array[Vector2] = []
		for child: Node in shaft.tower.get_children():
			var part := child as MeshInstance3D
			var box: AABB = shaft.tower.transform * part.transform * part.mesh.get_aabb()
			spans.append(Vector2(box.position.y, box.end.y))
		spans.sort()
		var gaps: Array[float] = []
		for k: int in range(1, spans.size()):
			if absf(spans[k].x - spans[k - 1].y) > 0.001:
				gaps.append(spans[k].x)
		var floor_y: float = TypedRead.num(shaft.level, "floor") - RectIndex.units(app.window.origin).y
		check(gaps.is_empty(), "%s: no gap in the pillar: %s" % [id, gaps])
		var chasm := shaft.get_node_or_null("Chasm") as MeshInstance3D
		check(chasm != null and not shaft.depths.has_node("Mouths") and not shaft.depths.has_node("GlowBelow"), "%s: under the floor the chasm stands alone, with no door, no light" % id)
		if chasm != null:
			var reach: AABB = chasm.transform * chasm.mesh.get_aabb()
			check(reach.end.y <= floor_y + ChimneyShaft.LIP_RISE + ChimneyShaft.LIP_RISE_NOISE and absf(reach.position.y - floor_y + ChimneyChasm.DEPTH) < 0.01, "%s: it goes from the rim to the black: %s" % [id, reach])
		check(spans[0].x <= floor_y - ChimneyShaft.TOWER_UNDER and spans[-1].y >= floor_y + ChimneyShaft.TOWER_OVER, "%s: from the dark to the dark: %s %s" % [id, spans[0], spans[-1]])

func ordered(server: String) -> bool:
	var layer: Variant = JSON.parse_string(FileAccess.get_file_as_string(GemSchema.GEMS_LAYER))
	for row: Variant in TypedRead.arr(TypedRead.dict_of(layer), "gems"):
		var rooms: Dictionary = TypedRead.dict(TypedRead.dict_of(row), "rooms")
		if rooms.has("mume:" + server):
			return true
	return false

func check_asks(neighbour: String) -> void:
	var window: MapWindow = app.window
	var shaft: ChimneyShaft = window.chimney_shaft as ChimneyShaft
	var real: MapCatalogue = window.catalogue
	var table: RoomTable = real.room_table
	var counting: CountingTable = copy_into(table, CountingTable.new()) as CountingTable
	real.room_table = counting
	shaft.follow(window)
	counting.asked = 0
	for i: int in range(50):
		shaft.follow(window)
	check(counting.asked == 0 and shaft.visible, "A settled frame does not ask for the storey's levels: %d lookups in 50" % counting.asked)
	window.details_shown = false
	shaft.follow(window)
	var hidden: bool = not shaft.visible
	window.details_shown = true
	shaft.follow(window)
	check(hidden and shaft.visible and counting.asked == 0, "The details toggle hides and shows the shaft with nothing asked: %d" % counting.asked)
	var asks := func(change: String) -> void:
		counting.asked = 0
		shaft.follow(window)
		var first: int = counting.asked
		shaft.follow(window)
		check(first > 0 and counting.asked == first and shaft.visible, "%s asks once again: %d then %d" % [change, first, counting.asked - first])
	var origin: Vector3i = window.origin
	window.origin = origin + Vector3i(1, 0, 0)
	asks.call("A moved origin")
	window.origin = origin
	layout.version += 1
	asks.call("A new layout version")
	layout.places.version += 1
	asks.call("A new places version")
	var room: String = window.current
	window.current = neighbour
	asks.call("Another current room")
	window.current = room
	window.catalogue = copy_into(real, MapCatalogue.new()) as MapCatalogue
	asks.call("Another catalogue")
	window.catalogue = real
	var frame: StringName = window.active_frame
	window.active_frame = MapLayout.WORLD
	shaft.follow(window)
	check(not shaft.visible, "Another active frame: no shaft")
	window.active_frame = frame
	asks.call("The frame back")
	real.room_table = table
	shaft.follow(window)

func copy_into(from: Object, to: Object) -> Object:
	for property: Dictionary in from.get_property_list():
		if int(property["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			to.set(str(property["name"]), from.get(str(property["name"])))
	return to

func check_stair() -> void:
	var shares: Array[String] = []
	for id: int in [38235] + range(38922, 38942):
		if not SpiralStair.applies(app.catalogue, str(id)):
			shares.append(str(id))
	check(shares.is_empty(), "Every flight of the Endless Stair is a share of the spiral (38235, 38922-38941): not %s" % [shares])
	check(not SpiralStair.applies(app.catalogue, "38236") and not SpiralStair.applies(app.catalogue, "38003")
		and not SpiralStair.applies(app.catalogue, "38942") and not SpiralStair.applies(app.catalogue, "37771"),
		"The foot, the landing, Beneath the Tower and the Chimney's arch stay rooms")
	var turned: Array[String] = []
	for id: int in range(38923, 38941):
		var here: Dictionary = SpiralStair.share_of(app.catalogue, str(id))
		var under: Dictionary = SpiralStair.share_of(app.catalogue, str(id - 1))
		if not is_equal_approx(fposmod(float(here["begin"]), TAU), fposmod(float(under["end"]), TAU)) or float(here["end"]) - float(here["begin"]) <= 0.0 \
				or int(here["quarter"]) != posmod(int(under["quarter"]) + 1, 4):
			turned.append(str(id))
	check(turned.is_empty(), "Each flight is a quarter turn begun where the one under it ends, the next of the four rotations, counterclockwise going up: %s" % [turned])
	app.navigator.confirm_room("38930", true)
	await settle_scene()
	var view: MapRoomView = app.window.view_of("38930")
	check(view != null and not view.spiral_share.is_empty(), "On a flight (38930) its view is its share of the spiral")
	if view == null:
		return
	var stair: Array[Node] = view.find_children("SpiralStair", "Node3D", true, false)
	check(stair.size() == 1 and int(stair[0].get_meta("steps", 0)) == SpiralShape.STEPS, "38930: its steps are built once: %d" % stair.size())
	check(view.find_children("Ascent", "Node3D", true, false).is_empty() and view.find_children("Descent", "Node3D", true, false).is_empty(),
		"38930: no piece stands for its ways up and down: the steps are the way")
	check(view.boundary_styles.all(func(style: String) -> bool: return style == "none"), "38930: no walls of its own: %s" % [view.boundary_styles])
	var spot: Vector3 = WayShape.point(view.anchors.get("spot:player", {}))
	check(absf(spot.x) < SpiralShape.HALF and absf(spot.z) < SpiralShape.HALF and absf(spot.y) <= SpiralShape.RISE * 0.5,
		"38930: the body stands on the steps in its cell, half way up its quarter: %s" % spot)
	check(stair.size() == 1 and (stair[0] as Node).has_node("Corner") and (stair[0] as Node).has_node("Newel"),
		"38930: the corner past the steps' arc is rock and the newel stands in its corner: no dead space")
	var arrows: Array[Node] = view.find_children(RoomExits.WAY_ARROW + "*", "Label3D", true, false)
	check(arrows.size() == 2, "38930: the usual way arrows, one for the way up and one for the way down: %d" % arrows.size())
	var down: Vector3 = WayShape.point(view.anchors.get("exit:down", {}))
	var up: Vector3 = WayShape.point(view.anchors.get("exit:up", {}))
	check(up.y > down.y and up.y - down.y <= SpiralShape.RISE and absf(down.x) < SpiralShape.HALF - 0.5 and absf(down.z) < SpiralShape.HALF - 0.5
		and absf(up.x) < SpiralShape.HALF - 0.5 and absf(up.z) < SpiralShape.HALF - 0.5, "38930: its way down at its foot, its way up at its head, a small rise: %s %s" % [down, up])
	check(not app.window.chimney_shaft.visible, "38930: inside the stair's shaft the Chimney is not drawn")

func check_readings() -> void:
	var left: Array[String] = []
	var rooms: Dictionary = app.overlay.data.get("rooms", {})
	for key: String in rooms:
		for hand: Variant in (rooms[key] as Dictionary).get("hand", []):
			if hand is Dictionary and str((hand as Dictionary).get("prop", "")) == "chimney_tower":
				left.append(key)
	check(left.is_empty(), "No room stands the Chimney's tower by hand any more: %s" % [left])

func check_drawn(id: String) -> void:
	app.navigator.confirm_room(id, true)
	await settle_scene()
	var shaft: Node3D = app.window.chimney_shaft
	var level: Dictionary = (shaft as ChimneyShaft).level
	check(shaft.visible and int(level.get("storey", 999)) == layout.storey_of(id), "%s: the shaft is shown for its level (%s)" % [id, level.get("name", "")])
	var depths: Node3D = (shaft as ChimneyShaft).depths
	var deep: bool = level.has("core")
	check(depths != null and depths.has_node("FaceWest") and depths.has_node("FaceEast") and (deep or int(depths.get_meta("layers", 0)) >= 4)
		and depths.find_children("*", "OmniLight3D", true, false).size() == (0 if deep else 1) and depths.has_node("Mouths") != deep,
		"%s: the shaft's two cliffs with their layers, and under the floor one warm light, or round the stair's pillar the chasm alone (ChimneyDepths)" % id)
	check(shaft.has_node("Chasm") == deep, "%s: the chasm goes down round the stair's own pillar and nowhere else" % id)
	var towers: Array[Node] = app.window.find_children("Tower", "Node3D", true, false)
	check(towers.size() == 1, "%s: the tower is drawn once: %d" % [id, towers.size()])
	var props: Array[String] = []
	for view_id: String in app.window.views:
		var view: Node = app.window.views[view_id]
		if view != null and view.has_node("Props"):
			for child: Node in view.get_node("Props").get_children():
				if str(child.get_meta("kind", "")) == "chimney_tower":
					props.append(view_id)
	check(props.is_empty(), "%s: no room's props hold a tower: %s" % [id, props])
	if towers.size() == 1:
		var tower: Node3D = towers[0]
		var low: float = INF
		var high: float = -INF
		var wide: float = 0.0
		for part: Node in tower.get_children():
			var mesh: MeshInstance3D = part as MeshInstance3D
			var box: AABB = mesh.global_transform * mesh.mesh.get_aabb()
			low = minf(low, box.position.y)
			high = maxf(high, box.end.y)
			wide = maxf(wide, maxf(box.size.x, box.size.z))
		var floor_y: float = (app.window.views[id] as Node3D).global_position.y
		var core: Dictionary = TypedRead.dict(level, "core")
		var widest: float = 4.6 if core.is_empty() else 2.0 * TypedRead.num(TypedRead.dict(core, "pillar"), "radius") * TypedRead.num(core, "scale", 1.0) + 0.01
		check(low < floor_y - ChimneyShaft.WALL_DEPTH and high > floor_y + 50.0 and wide < widest,
			"%s: the tower runs from under the shaft's dark bottom to far over the floor, no wider than its own: %.1f to %.1f about %.1f, %.1f across of %.1f" % [id, low, high, floor_y, wide, widest])
	var openings: Array[Rect2] = ChimneyLevels.openings(app.catalogue, level)
	var over: int = 0
	var surround: InstanceSurround = app.window.surround
	await await_until(func() -> bool: return surround.body != null and not surround.preparing(), 60.0, "the surround")
	check(surround.body != null and surround.visible, "%s: the instance's rock stands round the level" % id)
	var where: Dictionary = {}
	for node: Node in surround.find_children("*", "MeshInstance3D", true, false):
		var drawn := node as MeshInstance3D
		if drawn.mesh == null or not drawn.is_visible_in_tree():
			continue
		var faces: PackedVector3Array = drawn.mesh.get_faces()
		for i: int in range(0, faces.size(), 3):
			var centre: Vector3 = drawn.global_transform * ((faces[i] + faces[i + 1] + faces[i + 2]) / 3.0)
			var local: Vector3 = centre - app.window.global_position + RectIndex.units(app.window.origin)
			var spot := Vector2(local.x / Grid.SIZE, -local.z / Grid.SIZE)
			if openings.any(func(open: Rect2) -> bool: return open.grow(-0.1 * minf(open.size.x, open.size.y)).has_point(spot)):
				over += 1
				where[str(drawn.get_path()).get_file()] = true
	check(over == 0, "%s: the instance's rock draws nothing over the shaft's openings: %d faces (%s)" % [id, over, where.keys()])
