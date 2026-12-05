# tier: map
extends "res://tests/test_support.gd"

# Durin's Chimney as one open shaft with its tower drawn once (MAPEDIT.22, src/runtime/world/chimney_shaft.gd; the user's
# answers of 2026-10-15), and the Endless Stair's rooms beside it (MAPEDIT.17). On the real map, the shipped layers:
#
#   ./run.sh --headless --script tests/chimney_shaft_smoke.gd -- --map=/path/to/adra.xml
#
#   - the Chimney's rooms stand on the storeys of their levels (read from the layout as built), the Endless Stair's foot west of the east road and its landing north of the east ledge, its column
#     straight up from storey -5 to 13;
#   - every compass exit between two rooms of the Chimney, and from them to the stair's doors, meets: the rooms touch;
#   - the tower stands at ONE point on every level (one column, not one a storey);
#   - each level has its tower's point clear of every room of its storey that is not of the Chimney, a pocket of free
#     cells round it, and its holes in the instance's rock exactly those cells;
#   - no room carries the old hand chimney_tower any more;
#   - drawn, with the body on the arch (37771), on Azaghal's Way (37216) and on the east road (37958): the shaft is
#     shown, ONE tower, from far under the floor to far over it, slender, and no room's props hold a tower; the
#     instance's rock draws nothing over the pocket; away from the Chimney (Beneath the Tower, 38942) it is hidden.

const MapSource = preload("res://tests/map_source.gd")
const ExitLines = preload("res://src/runtime/world/exit_lines.gd")

## The rooms of the Chimney by level (rooms of one level stand on one storey, read from the layout as built).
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
## The Endless Stair's two doors and its top.
const STAIR_ENDS: Array[String] = ["38236", "38003", "38942"]
## The rooms whose words put the tower in or at them: the planks, the remnant of its stair and the arch.
const AT_THE_TOWER: Array[String] = ["37520", "37521", "37813", "37770", "37771"]

var failed: bool = false
var app: MapExplorer
var layout: MapLayout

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
	await check_drawn("37958")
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
	# The shaft's own shape: every level stands between the stair's foot and its top.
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
			for to: String in ExitRule.of_room(app.catalogue.rooms, id, direction):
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
		if bool(level["tower"]):
			points[level["middle"]] = true
	check(points.size() == 1, "The tower stands at one point on every level, one column through them all: %s" % [points.keys()])
	for storey: int in towers.keys():
		var frame: StringName = layout.frame_of("37771")
		var cells: Dictionary = {}
		for level: Dictionary in ChimneyLevels.on_storey(app.catalogue, frame, storey):
			for cell: Vector2i in ChimneyLevels.pocket(app.catalogue, level):
				cells[cell] = true
		var holes: Array[Dictionary] = ChimneyLevels.holes_for(app.catalogue, frame, storey, Vector3i.ZERO)
		check(not cells.is_empty() and holes.size() == cells.size() and holes.all(func(hole: Dictionary) -> bool: return bool(hole.get("void", false))),
			"Storey %d: the rock is cut a void hole a pocket's cell: %d of %d" % [storey, holes.size(), cells.size()])
		check(towers.has(storey), "Storey %d of the Chimney stands the tower" % storey)
	check(ChimneyLevels.holes_for(app.catalogue, layout.frame_of("37771"), 3, Vector3i.ZERO).is_empty()
		and ChimneyLevels.holes_for(app.catalogue, MapLayout.WORLD, 8, Vector3i.ZERO).is_empty(),
		"No holes on a storey of no level, nor in the world")

## The Endless Stair (MAPEDIT.17, SpiralStair): each flight is a quarter turn round a newel in a corner of its cell, the four
## rotations in turn, counterclockwise going up; drawn as its steps, no floor, no walls, no way pieces, the body on the steps.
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
	check(stair.size() == 1 and int(stair[0].get_meta("steps", 0)) == SpiralStair.STEPS, "38930: its steps are built once: %d" % stair.size())
	check(view.find_children("Ascent", "Node3D", true, false).is_empty() and view.find_children("Descent", "Node3D", true, false).is_empty(),
		"38930: no piece stands for its ways up and down: the steps are the way")
	check(view.boundary_styles.all(func(style: String) -> bool: return style == "none"), "38930: no walls of its own: %s" % [view.boundary_styles])
	var spot: Vector3 = RoomLayout.point(view.anchors.get("spot:player", {}))
	check(absf(spot.x) < SpiralStair.HALF and absf(spot.z) < SpiralStair.HALF and absf(spot.y) <= SpiralStair.RISE * 0.5,
		"38930: the body stands on the steps in its cell, half way up its quarter: %s" % spot)
	check(stair.size() == 1 and (stair[0] as Node).has_node("Corner") and (stair[0] as Node).has_node("Newel"),
		"38930: the corner past the steps' arc is rock and the newel stands in its corner: no dead space")
	var arrows: Array[Node] = view.find_children(RoomExits.WAY_ARROW + "*", "Label3D", true, false)
	check(arrows.size() == 2, "38930: the usual way arrows, one for the way up and one for the way down: %d" % arrows.size())
	var down: Vector3 = RoomLayout.point(view.anchors.get("exit:down", {}))
	var up: Vector3 = RoomLayout.point(view.anchors.get("exit:up", {}))
	check(up.y > down.y and up.y - down.y <= SpiralStair.RISE and absf(down.x) < SpiralStair.HALF - 0.5 and absf(down.z) < SpiralStair.HALF - 0.5
		and absf(up.x) < SpiralStair.HALF - 0.5 and absf(up.z) < SpiralStair.HALF - 0.5, "38930: its way down at its foot, its way up at its head, a small rise: %s %s" % [down, up])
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
	check(depths != null and depths.has_node("FaceWest") and depths.has_node("FaceEast") and int(depths.get_meta("layers", 0)) >= 4
		and depths.find_children("*", "OmniLight3D", true, false).size() == 1,
		"%s: the shaft's two cliffs with their layers above and below, one warm light below (ChimneyDepths)" % id)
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
		check(low < floor_y - ChimneyShaft.WALL_DEPTH and high > floor_y + 50.0 and wide < 4.6,
			"%s: the tower runs from under the shaft's dark bottom to far over the floor, slender: %.1f to %.1f about %.1f, %.1f across" % [id, low, high, floor_y, wide])
	# The instance's rock draws nothing over the pocket (once it is made: on a worker, taken up frames later).
	var pocket: Array[Vector2i] = ChimneyLevels.pocket(app.catalogue, level)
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
			var cell := Vector2i(roundi(local.x / Grid.SIZE), roundi(-local.z / Grid.SIZE))
			if cell in pocket:
				# Inside the cell, not on its rim where the rock's own edge stands.
				var inner := Vector2(local.x / Grid.SIZE - cell.x, -local.z / Grid.SIZE - cell.y)
				if absf(inner.x) < 0.4 and absf(inner.y) < 0.4:
					over += 1
					where[str(drawn.get_path()).get_file()] = true
	check(over == 0, "%s: the instance's rock draws nothing over the pocket's cells: %d faces (%s)" % [id, over, where.keys()])
