# tier: map
extends "res://tests/test_support.gd"

# The cliff under a mild miniature's edge (TODO FIX.46; the user's live test of 2026-10-03): A Road up a Mountain (map
# 7637, mume 6136932, Mountains, the Ettenmoors) is drawn at 0.75 (data/overlays/relief_scale.json, ReliefScale), as
# is End of the Cliff (7636) 11.6 below it to the west, the way down a ledge up the face; the river (105092) lies 23.5
# below it to the south. Seen from above, a flat dark gap stood between 7637's ground and the cliff under it: the cliff
# ended 2.3 under the ground's edge.
#
# Why: a room drawn at a scale under 1 has its sides built a piece at a time (RoomSides.build_segments()), each piece
# drawn at the room's scale up as well; a face in a piece is built from the two grounds' heights as the view measures
# them, so it was drawn 0.75 as tall as the step. LocalSpaceRoot.unstretch_by() turned a face back to the land's scale
# east and north only. It now turns it back up too (and a lip, "FaceLip", is the ground's as a face is).
#
# Checks, on the window built round 7637 from the shipped layers (since the height tests of 2026-10-17: the faces on
# the cell lines are retired, the land is the cliff; see land_step()):
#
# - 7637 and 7636 are mild miniatures;
# - the land from 7637's middle to 7636's (west) and to the river's (south) is each floor at its middle (the river's its bed,
#   carved under its water), never climbs
#   on the way down, and is a cliff somewhere on the line.
#
# It prints the land along each line.
#
#   ./run.sh --headless --script tests/road_up_mountain_cliff_smoke.gd -- --map=$(tools/store_paths.py map)

const MapSource = preload("res://tests/map_source.gd")

const ROAD: String = "7637"
const BELOW: String = "7636"
const RIVER: String = "105092"

var app: Node
var failed: bool = false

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
	if map == null or not map.room_table.has(ROAD) or not map.room_table.has(BELOW) or not map.room_table.has(RIVER):
		skip("the map has no A Road up a Mountain (7637), End of the Cliff (7636) or the river south of it")
		return
	var layout: MapLayout = map.layout
	app.navigator.confirm_room(ROAD, true)
	app.window.reload_visuals(true)
	# The window builds what lies round the body over the next frames (the river south of the road came on frame 56 of
	# the night of 2026-10-04's main, not within the 30 this waited before): wait for the three rooms, not a count.
	if not await await_until(func() -> bool: return app.window.view_of(ROAD) != null and app.window.view_of(BELOW) != null \
			and app.window.view_of(RIVER) != null, 60.0, "7637, 7636 and 105092 built"):
		return
	var road: MapRoomView = app.window.view_of(ROAD)
	var below: MapRoomView = app.window.view_of(BELOW)
	var river: MapRoomView = app.window.view_of(RIVER)
	if road == null or below == null or river == null:
		check(false, "7637, 7636 and 105092 are built")
		end_test(1)
		return
	check(ReliefScale.of(layout, ROAD) < 1.0 and ReliefScale.of(layout, BELOW) < 1.0,
		"7637 and 7636 are mild miniatures: %.2f, %.2f" % [ReliefScale.of(layout, ROAD), ReliefScale.of(layout, BELOW)])
	# RETIRED PIECE (height tests, 2026-10-17; docs/tasks/archive/height-field/tests.md): the face slabs on the cell lines (Face,
	# FaceLip, side_steps "face") are no longer built for world rooms (step 2b; design/render.md section 1: "the cliff is
	# the land's cut plus the rock shader"), so the old checks of their boxes read nothing. What the user saw, a flat dark
	# gap between the road's ground and the cliff under it, cannot open in one continuous land; what is held instead is
	# that the LAND carries the step, read through GroundHeight.at() on the line from room middle to room middle:
	#   - at each middle the land is that room's floor (within ENDS);
	#   - going down it never climbs by more than CLIMB (a cliff, not a trench and a ridge between the two);
	#   - somewhere it is a cliff: a slope of STEEP or more (the words: the end of the cliff, the river far below).
	for pair: Array in [[BELOW, "7637 down to 7636 (west)"], [RIVER, "7637 down to the river (south)"]]:
		land_step(layout, ROAD, str(pair[0]), str(pair[1]))
	end_test(1 if failed else 0)

const ENDS: float = 0.3
## How far a river's bed lies under its water's level at the most (bake/planes/planes_faces.py CHANNEL["WATER"]).
const BED: float = 1.6
const CLIMB: float = 1.0
const STEEP: float = 1.0

func land_step(layout: MapLayout, upper: String, lower: String, what: String) -> void:
	var a: Vector2 = layout.rect_of(upper).get_center() * Grid.SIZE
	var b: Vector2 = layout.rect_of(lower).get_center() * Grid.SIZE
	var samples: PackedFloat32Array = []
	var count: int = 64
	for k: int in range(count + 1):
		var at: Vector2 = a.lerp(b, float(k) / count)
		samples.append(layout.ground.at(at.x, -at.y))
	var spacing: float = a.distance_to(b) / count
	var steepest: float = 0.0
	var lowest: float = samples[0]
	var climbed: float = 0.0
	for k: int in range(count):
		steepest = maxf(steepest, absf(samples[k + 1] - samples[k]) / spacing)
		lowest = minf(lowest, samples[k])
		climbed = maxf(climbed, samples[k + 1] - lowest)
	var line: PackedStringArray = []
	for k: int in range(0, count + 1, 4):
		line.append("%.1f" % samples[k])
	print("  %s: the land along the line %s" % [what, " ".join(line)])
	# A room of water's floor is its water's level, and the land at its middle the bed the bake carved under it (the planes-and-faces
	# stage since the release bake c0fc14bf, e9f1b888b: bake/planes/planes_faces.py CHANNEL, WATER 1.6 deep): under the floor by up to BED.
	var bed: float = BED if layout.terrain_of(lower) in DrawnGround.SWUM_TERRAINS else 0.0
	var under: float = layout.ground.room_floor(lower) - samples[count]
	check(absf(samples[0] - layout.ground.room_floor(upper)) <= ENDS and under >= -ENDS and under <= bed + ENDS,
		"%s: the land is each room's floor at its middle, a river's bed up to %.1f under its water (%.2f against %.2f, %.2f against %.2f)" % [
			what, bed, samples[0], layout.ground.room_floor(upper), samples[count], layout.ground.room_floor(lower)])
	check(climbed <= CLIMB, "%s: going down the land never climbs more than %.1f (it climbs %.2f)" % [what, CLIMB, climbed])
	check(steepest >= STEEP, "%s: the land is a cliff somewhere on the line (steepest %.2f, %.0f degrees)" % [what, steepest, rad_to_deg(atan(steepest))])
