# tier: fast
extends "res://tests/test_support.gd"

# Steep paths and sideways climbs (docs/current/ground-and-ways.md, "Trodden paths"; package P8): a course the path rules allow by position
# but too steep for a level path (PathRecord.steep), and an up or down exit to a room a free cell or three aside on the
# same storey (a sideways climb, a steep W keyed by the exit's own up or down), are drawn as paths that climb: the
# floors' arms (MapPresentation.path_arms()), the land's cells (GroundPath.rows()), the walk (Walker), and one
# piece (PathClimbs) at the steepest side crossing that touches a room, a way over the ground (GroundWays since part E,
# 2026-10-17): the piece follows from the ground's profile (a path, steps, a ladder), no longer from the rooms' words. On a made-up map in the game itself; needs no map file, the fast tier.
#
#   ./run.sh --headless --script tests/path_climbs_smoke.gd
#
#   - a steep W (20 up over one free cell) is a record with its climb in the lower room on its named side, the ground's to
#     choose ("kind" "ground"); another with steps in its words is a record too;
#     (the made-up land is no bake's, so off the land a rise over a stair's is the arrow; the piece is only checked to be one and built);
#   - a sideways down-climb is a steep W keyed "down", both ends, with its climb in the upper room; within GroundWays' reach (two
#     cells, diagonal neighbours) the pair is a way over the ground instead, one way (review 2026-10-18 E15);
#   - a pair with a third room on the run between them is no way over the ground (MAPEDIT.1381);
#   - off (MapLayout.paths_drawn): no arm, no piece, no path walked, and ExitLines keeps the steep record's line;
#   - on: the arms, the land's cells, the pieces built in the rooms' views, the walk's step over the course, and
#     ExitLines with use_paths draws no line for the steep record.

const ExitLines = preload("res://src/runtime/world/exit_lines.gd")

var failed: bool = false
var app: MapExplorer

func _initialize() -> void:
	call_deferred("run")

func add(map: MapCatalogue, id: String, cell: Vector3i, exits: Dictionary = {}, words: String = "") -> void:
	var built: Dictionary = {}
	for direction: String in exits:
		built[direction] = {"flags": ["EXIT"], "outgoing": [str(exits[direction])], "door_name": "", "door_flags": [], "fields": {}}
	var fields: Dictionary = {"terrain": ["FIELD"]}
	if not words.is_empty():
		fields["description"] = [words]
	map.index_room({"room_id": id, "server_id": "", "name": "Room " + id, "attributes": {},
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": fields, "exits": built})

func made_up_map() -> MapCatalogue:
	var map := MapCatalogue.new()
	BakedFixture.bake_input(map)
	# A steep W: east over one free cell to a room 20 up.
	add(map, "500", Vector3i(0, 0, 0), {"east": "501"})
	add(map, "501", Vector3i(2, 0, 0), {"west": "500"})
	# The same with steps in its words.
	add(map, "510", Vector3i(0, 4, 0), {"east": "511"}, "Rough steps climb the hillside here.")
	add(map, "511", Vector3i(2, 4, 0), {"west": "510"})
	# A sideways climb: down from a room 10 up to the room three cells east of it, beyond GroundWays' reach, and back up.
	add(map, "520", Vector3i(40, 0, 0), {"down": "521"})
	add(map, "521", Vector3i(43, 0, 0), {"up": "520"})
	# Within GroundWays' reach (two cells east, or diagonal neighbours) the pair is a way over the ground: no sideways climb.
	add(map, "530", Vector3i(60, 0, 0), {"down": "531"})
	add(map, "531", Vector3i(62, 0, 0), {"up": "530"})
	add(map, "540", Vector3i(70, 0, 0), {"down": "541"})
	add(map, "541", Vector3i(71, -1, 0), {"up": "540"})
	add(map, "550", Vector3i(80, 0, 0), {"down": "551"})
	add(map, "551", Vector3i(82, 0, 0), {"up": "550"})
	add(map, "552", Vector3i(81, 0, 0))
	add(map, "560", Vector3i(90, 0, 0), {"down": "561"})
	add(map, "561", Vector3i(91, -1, 0), {"up": "560"})
	add(map, "562", Vector3i(91, 0, 0))
	add(map, "563", Vector3i(90, -1, 0))
	return map

func settle_scene() -> void:
	await await_frames_until(func() -> bool: return app.window.drawn_whole())
	for frame: int in range(3):
		await process_frame

## The pieces built in a room's view (PathClimbs.build()): each holder's kind.
func built_pieces(id: String) -> Array[String]:
	var found: Array[String] = []
	var view: MapRoomView = app.window.view_of(id)
	if view == null:
		return found
	for child: Node in view.find_children("PathClimb*", "", true, false):
		if child.has_meta("path_climb"):
			found.append(str(child.get_meta("path_climb")))
	return found

func run() -> void:
	var map: MapCatalogue = made_up_map()
	var overlay := MapOverlay.new()
	var layout: MapLayout = map.layout
	BakedFixture.land(layout, func(x: int, y: int) -> float: return 20.0 if x == 2 and (y == 0 or y == 4) else 10.0 if (x == 40 or x == 60 or x == 70) and y == 0 else 0.0)
	PathRules.find_all(layout, map, BakedFixture.baking(overlay), null)
	check_eq(BakedFixture.layout(map, overlay), "", "the made-up map's layout is baked")
	var steep: PathRecord = layout.path_of("500", "east")
	var stairs: PathRecord = layout.path_of("510", "east")
	var sideways: PathRecord = layout.path_of("520", "down")
	check(steep != null and steep.steep and steep.kind == PathRecord.W and steep.cells == [Vector2i(1, 0)] and layout.path_of("501", "west") == steep,
		"a steep W, one record for the pair: %s" % steep)
	check(steep != null and str(steep.climb.get("kind", "")) == "ground" and str(steep.climb.get("room", "")) == "500"
		and int(steep.climb.get("side", -1)) == 2 and int(steep.climb.get("crossing", -1)) == 0 and float(steep.climb.get("rise", 0.0)) > 0.0,
		"its climb: in the lower room on its named side: %s" % [steep.climb if steep != null else {}])
	check(stairs != null and stairs.steep and str(stairs.climb.get("kind", "")) == "ground", "steps in the words: a steep record too, its piece the ground's: %s" % [stairs.climb if stairs != null else {}])
	check(sideways != null and sideways.steep and sideways.kind == PathRecord.W and sideways.dir == "down" and sideways.cells == [Vector2i(41, 0), Vector2i(42, 0)]
		and layout.path_of("521", "up") == sideways, "a sideways down-climb: a steep W keyed down, both ends: %s" % sideways)
	check(sideways != null and str(sideways.climb.get("room", "")) == "520" and int(sideways.climb.get("side", -1)) == 2
		and float(sideways.climb.get("rise", 0.0)) < 0.0 and str(sideways.climb.get("kind", "")) == "ground",
		"its climb stands in the upper room, down: %s" % [sideways.climb if sideways != null else {}])
	check(layout.path_of("530", "down") == null and layout.path_of("540", "down") == null and GroundWays.applies(layout, "530", "531")
		and GroundWays.applies(layout, "540", "541"), "within GroundWays' reach a pair is a way over the ground, no sideways climb (E15)")
	check(not GroundWays.applies(layout, "550", "551") and not GroundWays.applies(layout, "551", "550"),
		"a pair whose run passes through a third room of their frame is no way over the ground (MAPEDIT.1381)")
	check(GroundWays.applies(layout, "560", "561") and GroundWays.applies(layout, "561", "560"),
		"a pair whose run only touches the corner of the rooms beside it is a way over the ground")
	if failed:
		end_test(1)
		return

	check(layout.paths_drawn, "paths are drawn by default")
	layout.paths_drawn = false
	for room: String in ["500", "501", "520", "521"]:
		check(MapPresentation.roads(map, overlay, room).is_empty() and PathClimbPieces.pieces(map, overlay, room).is_empty(),
			"off: no arm and no piece on %s" % room)
	var lines: Node = ExitLines.new()
	lines._catalogue = map
	lines._overlay = overlay
	lines.set_use_paths(false)
	check(lines.jumps_of("500").size() == 1, "off: the steep record's line is drawn: %s" % [lines.jumps_of("500")])
	lines.free()
	lines = ExitLines.new()
	lines._catalogue = map
	lines._overlay = overlay
	lines.set_use_paths(true)
	check(lines.jumps_of("500").is_empty() and lines.jumps_of("501").is_empty(), "use_paths: no line for the steep record: %s" % [lines.jumps_of("500")])
	check(lines.jumps_of("520").is_empty(), "a sideways climb draws no line either way")
	lines.free()

	check_eq(BakedFixture.layout(map, overlay), "", "the made-up map's layout is baked with the paths off")
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.catalogue = map
	app.overlay = overlay
	app.window.configure(map, overlay, "500")
	app.navigator.confirm_room("500", true)
	await settle_scene()
	var walker: Walker = app.walker
	check(walker.path_way("500", "501").is_empty() and walker.step_way("520", "521") == "down" and built_pieces("500").is_empty(),
		"off: no path walked, the climb is a way down as before, no piece built")

	layout.paths_drawn = true
	check_eq(BakedFixture.layout(map, overlay), "", "the made-up map's layout is baked with the paths on")
	steep = layout.path_of("500", "east")
	sideways = layout.path_of("520", "down")
	check(MapPresentation.roads(map, overlay, "500").has("east") and MapPresentation.roads(map, overlay, "501").has("west"),
		"on: the steep W's arms: %s %s" % [MapPresentation.roads(map, overlay, "500"), MapPresentation.roads(map, overlay, "501")])
	check(MapPresentation.roads(map, overlay, "520").has("east") and MapPresentation.roads(map, overlay, "521").has("west"),
		"on: the sideways climb's arms on the sides its course crosses: %s %s" % [MapPresentation.roads(map, overlay, "520"), MapPresentation.roads(map, overlay, "521")])
	var cells: Array[Vector2i] = []
	for row: GroundPath in GroundPath.rows(layout.room_rows):
		cells.append_array(row.cells)
	check(Vector2i(1, 0) in cells and Vector2i(1, 4) in cells and Vector2i(41, 0) in cells, "on: the land paints their free cells: %s" % [cells])
	var pieces: Array[Dictionary] = PathClimbPieces.pieces(map, overlay, "500")
	check(pieces.size() == 1 and int(pieces[0]["side"]) == 2 and str((pieces[0]["way"] as Dictionary)["piece"]) in ["path", "steps", "ladder", "ledge", "arrow"]
		and str(pieces[0]["direction"]) == "up", "on: one piece in 500, up on its east side, of the ground's choosing: %s" % [pieces])
	check(PathClimbPieces.pieces(map, overlay, "501").is_empty(), "and none in the upper room")
	var down: Array[Dictionary] = PathClimbPieces.pieces(map, overlay, "520")
	check(down.size() == 1 and str(down[0]["direction"]) == "down", "the sideways climb's piece in 520, down: %s" % [down])
	app.window.rebuild_rooms(["500", "501", "510", "511"] as Array[String])
	await settle_scene()
	check(built_pieces("500") == [str((pieces[0]["way"] as Dictionary)["piece"])], "the window builds 500's piece: %s" % [built_pieces("500")])
	var words: Array[Dictionary] = PathClimbPieces.pieces(map, overlay, "510")
	check(words.size() == 1 and built_pieces("510") == [str((words[0]["way"] as Dictionary)["piece"])], "and 510's: %s" % [built_pieces("510")])
	check(walker.step_way("500", "501") == "east" and walker.path_record("500", "501") == steep, "on: the steep W's step walks its course")
	var walk: Dictionary = walker.path_points(steep, "500", app.window.center("500"))
	var points: PackedVector3Array = walk.get("points", PackedVector3Array())
	check(points.size() > 4 and points[points.size() - 1].y - points[0].y > 10.0,
		"the walk climbs over the course: %d points, from %.1f to %.1f" % [points.size(), points[0].y if not points.is_empty() else 0.0,
		points[points.size() - 1].y if not points.is_empty() else 0.0])
	var rows: WorldRows = layout.ground_rows
	var records: Dictionary = {}
	for id: String in layout.room_table.ids():
		records[id] = layout.ground_record(id)
	records["500"] = (records["500"] as Dictionary).duplicate(true)
	layout.take_grounds(records)
	var held: Dictionary = layout.ground.path_climbs("500")[0]["way"]
	held["piece"] = "ladder"
	var drawn: Array = []
	for local: Vector3 in WayShape.local_points(layout, "500", WayShape.walked(held)):
		drawn.append(app.window.center("500") + local)
	for from: String in ["500", "501"]:
		var climbing: PackedVector3Array = walker.path_points(steep, from, app.window.center(from))["points"]
		var at: int = climbing.find(drawn[0] if from == "500" else drawn[drawn.size() - 1])
		var along: bool = at >= 0
		for n: int in range(drawn.size()):
			var want: int = at + n
			var k: int = n if from == "500" else drawn.size() - 1 - n
			along = along and want < climbing.size() and climbing[want].is_equal_approx(drawn[k])
		check(along, "a drawn climb is walked over its own line from %s: %s" % [from, climbing])
	var crossings: Array[PathRecord.Crossing] = Walker.walk_crossings(steep, "500")
	var axis: Vector3 = RectIndex.side_normal(crossings[0].side)
	var start: Vector3 = drawn[0]
	var finish: Vector3 = drawn[drawn.size() - 1]
	check((finish - start).dot(axis) > 3.0, "the drawn climb runs more than 3 units along its crossing's axis: %s" % [finish - start])
	var sideways_unit: Vector3 = axis.cross(Vector3.UP)
	var course := PackedVector3Array([start - axis * 5.0, start + axis, finish - axis * 2.0 + sideways_unit * 2.0,
		finish - axis + sideways_unit * 3.0, finish + axis * 3.0, finish + axis * 6.0])
	var turning: Dictionary = {"points": course.duplicate(), "rooms": ["500", "500", "", "", "", "501"] as Array[String], "entry": 2,
		"goal": course[5], "to": "501", "climbs": [] as Array[Dictionary]}
	walker.walk_climb(turning, steep, "500", crossings, [1, 3] as Array[int])
	var turned: PackedVector3Array = turning["points"]
	var turned_rooms: Array[String] = turning["rooms"]
	check(turned.size() == turned_rooms.size(), "a turning course: a room for every point")
	check(turned.find(course[3]) >= 0 and turned.find(course[4]) >= 0 and turned.find(course[0]) >= 0,
		"a course turning short of the piece's end keeps its points up to the next crossing and beyond: %s" % [turned])
	var held_climb: int = turned.find(drawn[0])
	var along_turn: bool = held_climb >= 0
	for n: int in range(drawn.size()):
		along_turn = along_turn and held_climb + n < turned.size() and turned[held_climb + n].is_equal_approx(drawn[n])
	check(along_turn, "a turning course: the drawn climb is walked whole")
	var gaps: float = 0.0
	for k: int in range(1, turned.size()):
		if k <= held_climb or (k >= held_climb + drawn.size() and k <= turned.find(course[3])):
			gaps = maxf(gaps, (turned[k] - turned[k - 1]).length())
	check(gaps < 1.5 and gaps > 0.0, "a turning course: the joins are laid in small steps, longest %.2f" % gaps)
	var floor_at: LandHeight = walker.land_height()
	var space: Transform3D = app.window.global_transform
	var off_land: float = 0.0
	for k: int in range(1, turned.size() - 1):
		if (k < held_climb or k >= held_climb + drawn.size()) and turned_rooms[k].is_empty() and floor_at != null:
			var global: Vector3 = space * turned[k]
			var y: float = floor_at.drawn_at(Vector2(global.x, global.z))
			if not is_nan(y):
				off_land = maxf(off_land, absf((space * turned[k]).y - y))
	check(off_land < 0.05, "a turning course: its joins stand on the land, at most %.2f off" % off_land)
	check(int(turning["entry"]) >= held_climb + drawn.size() - 1, "a turning course: the entry is not before the drawn climb's end: %d" % int(turning["entry"]))
	layout.read_grounds_from(rows)
	check(walker.step_way("520", "521") == "down" and walker.path_record("520", "521") == sideways and walker.path_record("521", "520") == sideways,
		"the sideways climb's step walks its course both ways")

	var policy: DiscoveryPolicy = DiscoveryPolicy.of(map)
	policy.enabled = true
	policy.visited = {"500": true}
	app.window.rebuild_rooms(["500", "501"] as Array[String])
	await settle_scene()
	check(built_pieces("500").is_empty(), "Discovery: a climb between an entered and an unentered room is not drawn: %s" % [built_pieces("500")])
	policy.visited["501"] = true
	app.window.rebuild_rooms(["500", "501"] as Array[String])
	await settle_scene()
	check(built_pieces("500") == [str((pieces[0]["way"] as Dictionary)["piece"])], "Discovery: drawn once both rooms are entered: %s" % [built_pieces("500")])

	print("Path climbs smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
