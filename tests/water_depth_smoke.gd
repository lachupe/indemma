# tier: map
extends "res://tests/test_support.gd"

# The player's figure is never sunk in water to the head (FIX.45, the user's live test 2026-10-03: in A Gravel-bedded
# Creek, #5939, the figure "stands sunk in water up to the head"). On the real map through the explorer
# (tools/water_depth_probe.gd's survey): the body put in each room, measured once it stands still, and in deep water
# once more swimming along.
#
#   - A room of open water alone among the land, drawn as a creek's run or a pool painted on the floor of a cell of bank
#     (WaterRooms.pool_shape()), is waded: its people stand on the floor. Every such room of the map, by the rule
#     (walker.room_water()), and A Gravel-bedded Creek (5939) and a pool (12192) as built. The bake carves their bed shallow by the
#     same rule (WaterRooms.waded(), water.json `waded`: check_bake_waded()).
#   - In the open river (4989) the figure treading water keeps its head and its shoulders over the surface, and swimming
#     along its head; under the Nen-i-Sul bridge (5375), lowered half as far, the same.
#   - In the shallows (A Small Pond, 708) it wades, on the floor.
#   - At the Gulf of Lhun (Shallow Gulf 110683, River Mouth 110714) it treads water and swims along with its head and
#     shoulders out, and so in the user's own body (a Meshy one, 1.85 tall) and for a mob standing in the room with it
#     (FIX.228, the user 2026-10-16: "character is still 'drowning' in the waters here, its not visible at all").
# The bones are read as drawn, after the skeleton's modifiers (Probe.drawn_bones()): a retargeted body's bones read at
# another time are the hips at rest, which put the head 1.4 over where it was drawn and let this smoke pass while every
# swimmer was drawn under the water (FIX.228).
# The surface is the drawn ground under the feet (the room's TerrainSurface triangles, on which a room of water paints
# its water). Before the fix, in 5939 the figure was lowered 0.75 into the floor, its neck 0.24 over it; in the river the
# head's bone was 0.24 over the water treading it and 0.02 under it swimming along.
#
#   ./run.sh --headless --script tests/water_depth_smoke.gd -- --map=/path/to/adra.xml

const MapSource = preload("res://tests/map_source.gd")
const Probe = preload("res://tools/water_depth_probe.gd")
const FiguresProbe = preload("res://tools/figures_ground_probe.gd")

## The rooms, and how the figure is in each one's water.
const ROOMS: Dictionary = {"5939": "", "12192": "", "4989": "swim", "5375": "float", "708": "", "110683": "swim",
	"110714": "swim"}
## The user's body (FIX.228), measured again in the Gulf's rooms, and the race whose height it is built at.
const MESHY_BODY: String = "res://assets/creatures/meshy/players/Black_Numenorean_Caster_Male_Meshy.glb"
const MESHY_RACE: String = "numenorean"
const GULF: Array[String] = ["110683", "110714"]
## How far the head's bone (the neck) stands over the surface at least: treading water, swimming along; and the shoulders
## treading water. A wader's feet are within FLOOR of the drawn ground.
const HEAD_OVER: float = 0.3
const HEAD_OVER_SWIMMING: float = 0.05
const SHOULDERS_OVER: float = 0.2
const FLOOR: float = 0.05

var failed: bool = false
var app: Node3D

func _initialize() -> void: call_deferred("run")

## The checks of one survey row: the figure in the water as ROOMS says, and its head, shoulders or feet against the
## water's surface.
func check_row(row: Dictionary, who: String) -> void:
	print(Probe.describe(row))
	var id: String = row["room"]
	var along: bool = str(row["name"]).ends_with("[swimming along]")
	var surface: float = float(row["drawn"])
	check(not is_nan(surface), "%s%s: the drawn ground under the figure is found" % [who, id])
	check(str(row["figure_water"]) == ROOMS[id], "%s%s: the figure is in the water as '%s': '%s'" % [who, id, ROOMS[id], row["figure_water"]])
	var head: float = float(row["head"]) - surface
	var shoulders: float = float(row["shoulders"]) - surface
	if str(ROOMS[id]).is_empty():
		check(absf(float(row["feet"]) - surface) <= FLOOR, "%s%s: the wader stands on the floor: feet %+.3f" % [who, id, float(row["feet"]) - surface])
		check(absf(float(row["float"])) < 0.01, "%s%s: and is not lowered: %.3f" % [who, id, float(row["float"])])
	elif along:
		check(head >= HEAD_OVER_SWIMMING, "%s%s: swimming along, the head is over the water: %+.3f" % [who, id, head])
	else:
		check(bool(row["swims"]), "%s%s: the figure treads water" % [who, id])
		check(head >= HEAD_OVER, "%s%s: treading water, the head is over the water: %+.3f" % [who, id, head])
		check(shoulders >= SHOULDERS_OVER, "%s%s: and the shoulders: %+.3f" % [who, id, shoulders])

## The bake and the game agree on "waded" (the user, 2026-10-21: "bake waded rooms shallow"): WaterRooms.waded() is the one rule;
## bake/steps/bake_facts.gd hands its rooms to the bake, which carves their bed WADE_DEPTH (bake/planes/planes_faces.py) under their water and
## lists them in water.json `waded` (GroundHeight.waded(), read by swum_level() and walker.room_water(): their figures stand on the
## bed). Every room of the world's land with a reach of the bake's water that the rule wades is listed, and its bed at its middle lies
## no deeper than WADE_DEPTH under its water (a swum room's channel is 1.6 deep): a rule changed without a bake, or a bake that
## carved a waded room swimming-deep, fails here.
const WADE_DEPTH: float = 0.7
func check_bake_waded() -> void:
	var layout: MapLayout = app.catalogue.layout
	var ground: GroundHeight = layout.ground
	var rule: int = 0
	var listed: int = 0
	var unlisted: Array[String] = []
	var not_rule: Array[String] = []
	var deep: Array[String] = []
	for id: String in app.catalogue.rooms:
		if layout.frame_of(id) != MapLayout.WORLD or layout.realised(id) or layout.storey_of(id) != 0 or is_nan(ground.reach_level(id)):
			continue
		var waded: bool = WaterRooms.waded(app.catalogue, app.overlay, id)
		rule += 1 if waded else 0
		listed += 1 if ground.waded(id) else 0
		if waded and not ground.waded(id):
			unlisted.append(id)
		elif ground.waded(id) and not waded:
			not_rule.append(id)
		if ground.waded(id) and waded:
			var middle: Vector3 = RectIndex.room_transform(layout, id).origin
			var depth: float = ground.reach_level(id) - ground.at(middle.x, middle.z)
			if depth > WADE_DEPTH + 0.05:
				deep.append("%s %.2f" % [id, depth])
	print("waded: the rule %d rooms with the bake's water, the bake lists %d" % [rule, listed])
	check(rule >= 5, "The bake's water holds the map's lone rooms of open water on the land: %d" % rule)
	# The bake applies the rule on the layout it lays (the story's, story off: bake_facts.gd), the game on the one it shows: a room the
	# two lay differently (a room squeezed by the story, a sea edge of readings_sides.json built after the bake's inputs) may be listed
	# where the rule here says no. The game wades it as listed (walker.room_water()), so the figure stands on the bed carved for it;
	# such rooms are printed. A room the rule wades here that the bake carved swimming-deep is a failure.
	print("waded: listed by the bake, not by the rule on this layout: %s" % [not_rule])
	check(unlisted.is_empty(), "Every room the rule wades (WaterRooms.waded()) is in the bake's waded list (water.json), its bed carved for it: not listed %s" % [unlisted])
	for id: String in not_rule:
		check(app.walker.room_water(id) == "", "A room the bake lists as waded is waded in the game: %s '%s'" % [id, app.walker.room_water(id)])
	check(deep.is_empty(), "A waded room's bed lies at most %.1f under its water at its middle: %s" % [WADE_DEPTH, deep])

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.link.free()
	app.link = OfflineLink.new()
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	await process_frame
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		end_test(1)
		return
	# The rule over the whole map: every room of open water alone among the land is waded.
	var lone: int = 0
	for id: String in app.catalogue.rooms:
		if app.catalogue.field(id, "terrain", "") in ["WATER", "RAPIDS"] and WaterRooms.pool_shape(app.catalogue, app.overlay, id) != Vector4.ZERO:
			lone += 1
			check(app.walker.room_water(id) == "", "A lone room of open water, %s %s, is waded: '%s'" % [id, app.catalogue.field(id, "name", ""), app.walker.room_water(id)])
	check(lone >= 10, "The map has its lone rooms of open water: %d" % lone)
	check_bake_waded()
	var ids: Array[String] = []
	for id: String in ROOMS:
		ids.append(id)
	var rows: Array[Dictionary] = await Probe.survey(self, app, ids)
	var seen: Dictionary = {}
	for row: Dictionary in rows:
		seen[row["room"]] = true
		check_row(row, "")
	check(seen.size() == ROOMS.size(), "Every room was measured: %s" % [seen.keys()])
	# The user's own body in the Gulf.
	if ResourceLoader.exists(MESHY_BODY):
		app.actor.rebody({"model": MESHY_BODY, "height": app.race_table.height(MESHY_RACE), "tint": Color.WHITE}, "")
		await process_frame
		var gulf: Array[String] = []
		gulf.assign(GULF)
		for row: Dictionary in await Probe.survey(self, app, gulf):
			check_row(row, "the Meshy body: ")
	else:
		check(false, "The user's body is installed: %s" % MESHY_BODY)
	# Someone else in the room: a mob in the Shallow Gulf's water treads it as the player does.
	app.navigator.request_room("110683", true)
	await FiguresProbe.settle(self, app)
	app.link.feed([[Protocol.ROOM_CHARS_SET, [{"id": 41, "name": "a guard", "type": "npc"}]]])
	await FiguresProbe.still(self, app)
	# Its body is built over some frames (RigPool), and it is put in the room's water once it stands.
	await await_until(func() -> bool:
		return app.occupants.views.values().any(func(view: EntityView) -> bool: return is_instance_valid(view) and view.swims()),
		15.0, "a mob swimming in 110683")
	await create_timer(EntityView.FLOAT_SECONDS + 0.5).timeout
	var surface: float = float(Probe.measure(app, "110683")["drawn"])
	var others: int = 0
	for key: int in app.occupants.views:
		var view: EntityView = app.occupants.views[key]
		if is_instance_valid(view):
			print("110683: in the room %s water '%s' swim clips %s, %s, mount %s, feet %+.3f" % [view.name, view.water, view.clips.has("swim_idle"),
				view.clips.has("swim"), view.saddle.mount, view.global_position.y - surface])
		if not is_instance_valid(view) or not view.swims():
			continue
		others += 1
		var bones: Dictionary = await Probe.drawn_bones(self, view)
		check(view.is_visible_in_tree(), "110683: %s in the room is drawn" % view.name)
		check(float(bones["head"]) - surface >= HEAD_OVER and float(bones["shoulders"]) - surface >= SHOULDERS_OVER,
			"110683: %s treading water keeps its head (%+.3f) and shoulders (%+.3f) over the water"
			% [view.name, float(bones["head"]) - surface, float(bones["shoulders"]) - surface])
	check(others > 0, "110683: a mob in the room swims there: %d of %d" % [others, app.occupants.views.size()])
	app.link.feed([[Protocol.ROOM_CHARS_SET, []]])
	print("water depth smoke: %d rows in %d rooms, %d lone rooms of open water %s" % [rows.size(), seen.size(), lone, "FAILED" if failed else "OK"])
	end_test(1 if failed else 0)
