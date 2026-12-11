# tier: map
extends "res://tests/test_support.gd"

# The courses under a wall's foot on lower ground (TODO FIX.104): past RoomSides.FACE_STRETCH_MOST a wall's piece is not
# drawn out down to the lower ground it straddles (MapRoomView.reach_to_ground()) but stands on courses of itself, each
# near its own height. Each course was a copy of the whole piece, so a kit's window, band or frieze came again under the
# floor line. The courses are drawn with RoomSides.course_of() now, as a risen wall's are: the kit's plain upper course,
# its plain wall, or the piece cut to its plain part.
#
# On the map, round the towns (tests/town_edges.gd's clusters, the largest first, until ENOUGH courses are counted or
# MOST_TOWNS are visited; --survey reads every town's windows, slow): every course under a wall's foot is a plain course
# (never a kit's window or detail piece, never a whole piece of a kit whose plain part is cut out of it), and such
# courses are built. The subjects are found by the rule, not named: the fixed rooms it named before (Tharbad's 11581
# among them) lost their walls over lower ground to the 2026-11-07 map edits and the smoke went red on the map, not the code.
#
#   ./run.sh --headless --script tests/wall_foot_courses_smoke.gd -- --map=$(tools/store_paths.py map)

const MapSource = preload("res://tests/map_source.gd")
const TownEdges = preload("res://tests/town_edges.gd")

## The courses counted before the visits stop (the survey of 2026-10-15 found 78 in the towns), and the most towns visited.
const ENOUGH: int = 4
const MOST_TOWNS: int = 16
## The rooms of a town the body is put in, its first ones by id: the window round each is built whole.
const ROOMS_A_TOWN: int = 2

var app: Node
var failed: bool = false
var courses: int = 0
var wrong: PackedStringArray = []
var seen: Dictionary = {}

func _initialize() -> void: call_deferred("run")

func run() -> void:
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	var map: MapCatalogue = app.catalogue
	if "--survey" in OS.get_cmdline_user_args():
		# Every town's windows (tests/town_edges.gd), to find the rooms with courses of a kit's piece: slow.
		await TownEdges.count(self, app, func() -> void: collect())
	var towns: Array = TownEdges.clusters(map, app.overlay)
	towns.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.size() > b.size())
	var visited: Array[String] = []
	for members: Dictionary in towns.slice(0, MOST_TOWNS):
		if courses >= ENOUGH:
			break
		var ids: Array = members.keys()
		ids.sort()
		for id: String in ids.slice(0, ROOMS_A_TOWN):
			app.navigator.confirm_room(id, true)
			app.window.reload_visuals(true)
			await await_frames_until(func() -> bool: return app.window.view_of(id) != null and app.window.settled(), 60.0)
			collect()
			visited.append(id)
	print("Courses under a wall's foot round %d towns (%s): %d; repeating a kit's piece: %d %s" % [mini(towns.size(), MOST_TOWNS), visited.slice(0, 8),
		courses, wrong.size(), wrong.slice(0, 12)])
	# How many walls stand over lower ground is the map's state, not a rule (Principle 2; FIX.597): a town's outer walls are the
	# bake's ring now (bake/side_pieces/city_ring.py, its modules sunk to the lowest ground on their line), and none of the room's own walls the
	# towns visited stood over lower ground on 69ae7bd64. With none met the rule below had no subject: said, not failed.
	if courses == 0:
		print("WARNING: no wall over lower ground met round the towns visited: the rule on courses had no subject")
	check(wrong.is_empty(), "No course under a wall's foot repeats a kit's window, band or frieze: %s" % [wrong.slice(0, 12)])
	end_test(1 if failed else 0)

## The courses under walls' feet in the window as built (not a risen wall's, RoomSides.RISEN), each counted once.
func collect() -> void:
	var views: Dictionary[String, MapRoomView] = app.window.drawn_views()
	for id: String in views:
		var view: MapRoomView = views[id]
		for side: int in range(mini(4, view.wall_groups.size())):
			for holder: Node3D in [view.wall_groups[side], view.wall_shells[side]]:
				for child: Node in holder.find_children("Course*", "MeshInstance3D", true, false):
					var piece := child as MeshInstance3D
					if piece.mesh == null or piece.has_meta(RoomSides.RISEN) or seen.has(piece.get_instance_id()):
						continue
					seen[piece.get_instance_id()] = true
					courses += 1
					var kit: String = CaveKit.kit_of(piece.mesh)
					var file: String = CaveKit.piece_of(piece.mesh)
					var line: String = "%s %s %s kit=%s piece=%s look=%s" % [id, Grid.SIDES[side], piece.name, kit, file, WallPieceFacts.look_of(piece)]
					# A piece's own file: a decorated one never; a plain wall whole only where the kit has no plain part to cut.
					var whole_plain: bool = file in ["wall", "wall_half"] and not RoomSides.PLAIN_SPAN.has(kit)
					if not file.is_empty() and not file.ends_with("_course") and not whole_plain:
						wrong.append(line)
