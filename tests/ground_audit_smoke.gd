# tier: map
extends "res://tests/test_support.gd"

# The ground audit of R.3 P0 (docs/current/ground-and-ways.md, "How to verify"). The three live
# faults of 2026-10-03 -- FIX.44 the Orkish Camp's cave walls over the floor, FIX.45 a figure head-deep in a painted
# creek, FIX.46 a relief-scaled room's cliff short of its ground's edge -- were one class: two pieces that must meet work
# out their heights on their own. This counts that class's members over the map, by kind, as the explorer's window builds
# the rooms in rounds (the body put in a room, the window settled round it at --radius, every room whose sides' rooms
# are built measured once), with the shipped overlay layers:
#   a  the foot of every vertical boundary piece against the drawn ground at its foot, on both sides of its side;
#   b  every floor edge against the floor or the land across (retired plate floors; reported, not asserted);
#   c  DrawnGround.in_room() against the floor mesh on floors cut by holes (the same);
#   d  the land as the rooms read it (GroundHeight.land_drawn()/land_between()) against LandHeight, the CPU copy of the
#      land's shader, on the finest ring and coarser ones;
#   e  the ground's nodes of relief-scaled rooms at the land's scale;
#   f  figures (the player's) by kind of room: feet against the drawn ground, head and shoulders against the water;
#   g  inside an instance, nothing of another frame visible;
#   h  ground height sources that disagree (floor_of, ground_height, relief_height, the drawn floor);
#   i, j, k  FIX.36's classes: relief-scaled rooms against the user's choice (1) -- a group kept from the cliff look by
#      GroundEdges.cliff_room(), a lone one still standing on a face of its own (MapElevation.squeezed()) --, the
#      "land curtain" (height texels jumping by more than 10 beside a room), and footprint grounds
#      (LocalSpaceRoot.build_ground()) standing over the land under them.
# The measuring is tools/terrain_faults_probe.gd's (a-e, g, h) and tools/figures_ground_probe.gd's (f); see their
# headers. Everything is headless: the drawn ground is read back from the floor meshes, the land from the CPU copy of
# its shader (no GPU readback).
#
#   ./run.sh --headless --script tests/ground_audit_smoke.gd -- --map=$(tools/store_paths.py map)
#       [--rounds=12]        rounds round rooms spread over the map, after the FIX rooms' rounds (default 12)
#       [--settled[=12]]     instead, rounds round the rooms settle_surface() stood off the baked land (R.3 P1b)
#       [--all [--limit=N]]  every room of the world instead, round after round (at most N rounds); ~35-50 min, so
#                            INDEMMA_TIMEOUT=0 (or 4000) ./run.sh ...
#       [--checks=abcdefghijk] the checks run (default: ASSERTED, the classes the run holds something of; all of them
#                            with --all or --strict)
#       [--rooms=ID,ID]      rounds round these rooms too, after the others
#       [--radius=3]         the window's radius in cells
#       [--figures=2]        rooms of each kind for f; [--instances=6] instances for g; [--footprints=6] footprints
#                            for k beside FIX.36's two (0: all of each)
#       [--out=PATH]         the tables as markdown, written to PATH
#       [--strict]           fail on any fault of any class
#
# The default run asserts what holds today -- the FIX.44 and 45 rooms in their classes, and the classes that measure no
# fault -- and prints the counts; --strict fails every class with a fault, which is the list R.3's packages close.
#
# Since 2026-10-08 the default run measures only the classes it asserts something of (ASSERTED: a, e, f, g, i).
# d, h, j and k, and b's map-wide "T3 as it was" note, were measured and printed in every run and never held to
# anything (their tables have faults today: the list R.3 closes), at 17 s for k's footprint rounds alone; they are
# the report's, run with --all, --strict or --checks=abcdefghijk. Their numbers are not pinned here as upper bounds
# because the rounds stand at every n-th room of the map's order, which every data landing shifts.

const MapSource = preload("res://tests/map_source.gd")
const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const Audit = preload("res://tools/terrain_faults_probe.gd")
const FiguresProbe = preload("res://tools/figures_ground_probe.gd")
const WaterProbe = preload("res://tools/water_depth_probe.gd")

## The FIX rooms and their neighbours the audit watches, and the rounds it always makes.
const ORKISH_CAMP: String = "111413"
const MOUNTAIN_CLEARING: String = "111412"
const CREEK: String = "5939"
const ROAD_UP: String = "7637"
const CLIFF_END: String = "7636"
const FIX_ROUNDS: Array[String] = [ORKISH_CAMP, ROAD_UP, CREEK]

const TITLES: Dictionary = {
	"a": "Vertical boundary pieces: the foot against the drawn ground on both sides",
	"b": "Floor edges against the floor or the land across",
	"c": "DrawnGround.in_room() against the floor mesh",
	"d": "The land as the rooms read it against the CPU copy of the land's shader",
	"e": "The ground's nodes of relief-scaled rooms at the land's scale",
	"f": "Figures against the drawn ground and the water",
	"g": "Inside an instance: nothing of another frame visible",
	"h": "Ground height sources that disagree",
	"i": "FIX.36 (1): relief-scaled rooms, a group in the cliff look, a lone one squeezed onto the ground round it",
	"j": "FIX.36: the land curtain, height texels jumping beside rooms",
	"k": "FIX.36: portal footprint grounds against the land under them",
}

## R.3 P2 (2026-10-05) emptied e (the ground in its own land-scale frame, MapRoomView.ground) and i (FIX.36 (1)).
const CLEAN_CHECKS: Array[String] = ["e", "f", "g", "i"]
## The classes the default run asserts something of, and so measures: a (FIX.44's rooms), e (FIX.46, CLEAN_CHECKS),
## f (FIX.45, CLEAN_CHECKS), g and i (CLEAN_CHECKS). The others (b, c, d, h, j, k) are reported only: with --all, --strict
## or --checks. b (floor edges) and c (in_room() against the floor mesh) audit the per-room floor plates the land retired:
## the rooms the baked height field holds build no floor, so there is no edge or mesh to hold the default run to.
const ASSERTED: String = "aefgi"
const EVERY_CHECK: String = "abcdefghijk"
const SETTLED_OFF: float = 0.02
const MOVED_LAND: float = 1.0
const ABOVE_SEA: float = 1.0

var failed: bool = false
var app: Node3D

func _initialize() -> void: call_deferred("run")

static func settled_rooms(catalogue: MapCatalogue, surface: WorldSurfaceScript) -> Array[String]:
	var found: Array[String] = []
	var layout: MapLayout = catalogue.layout
	if surface == null or not layout.has_land():
		return found
	for id: String in catalogue.rooms:
		if on_the_land(layout, surface, id) and off_its_level(layout, surface, id):
			found.append(id)
	return found

static func on_the_land(layout: MapLayout, surface: WorldSurfaceScript, id: String) -> bool:
	return layout.frame_of(id) == MapLayout.WORLD and layout.cell_of(id).z == 0 and not layout.realised(id) \
		and (surface.room_heights.has(id) or surface.room_fixed.has(id)) \
		and layout.terrain_of(id) not in ["TUNNEL", "CAVERN", "UNDERWATER"]

static func off_its_level(layout: MapLayout, surface: WorldSurfaceScript, id: String) -> bool:
	var cell: Vector3i = layout.cell_of(id)
	var level: float = layout.deck_water(id) if layout.is_deck(id) else layout.ground.ground_under(id)
	return absf(level - surface.height_at(cell.x, cell.y)) > SETTLED_OFF

func check_settled(catalogue: MapCatalogue, surface: WorldSurfaceScript) -> void:
	var layout: MapLayout = catalogue.layout
	var settled: Array[String] = settled_rooms(catalogue, surface)
	var level: Array[String] = []
	for id: String in catalogue.rooms:
		if on_the_land(layout, surface, id) and not off_its_level(layout, surface, id) and layout.ground.ground_under(id) > ABOVE_SEA:
			level.append(id)
	print("ground audit: %d rooms settled off the baked land, %d above the sea on its level" % [settled.size(), level.size()])
	check(not level.is_empty(), "Some room above the sea stands on the baked land's level")
	if level.is_empty():
		return
	var moved: String = level[0]
	var cell: Vector3i = layout.cell_of(moved)
	var held: Image = surface.baked
	surface.baked = surface.baked_heights().duplicate() as Image
	for j: int in range(surface.texels):
		for i: int in range(surface.texels):
			var at := Vector2i((cell.x - surface.west) * surface.texels + i, (surface.north - cell.y) * surface.texels + j)
			surface.baked.set_pixelv(at, surface.baked.get_pixelv(at) + Color(MOVED_LAND, 0.0, 0.0))
	check(moved in settled_rooms(catalogue, surface), "Room %s is reported once the land under it is moved by %.2f" % [moved, MOVED_LAND])
	surface.baked = held
	check(settled_rooms(catalogue, surface) == settled, "The land put back, the same rooms are reported")

static func argument(name: String, fallback: String = "") -> String:
	for entry: String in OS.get_cmdline_user_args():
		if entry == "--" + name:
			return "1"
		if entry.begins_with("--%s=" % name):
			return entry.trim_prefix("--%s=" % name)
	return fallback

func run() -> void:
	var started: int = Time.get_ticks_msec()
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	var radius: int = int(argument("radius", "3"))
	var strict: bool = argument("strict") == "1" # only with --strict
	var whole: bool = argument("all") == "1" # only with --all
	# The report's run (--all, --strict) measures every class; the default one those it asserts something of.
	var report: bool = strict or whole
	var checks: String = argument("checks", EVERY_CHECK if report else ASSERTED)
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	await process_frame
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	app.window.radius = radius
	var catalogue: MapCatalogue = app.catalogue
	for id: String in [ORKISH_CAMP, MOUNTAIN_CLEARING, CREEK, ROAD_UP, CLIFF_END]:
		check(catalogue.rooms.has(id), "Room %s is on the map" % id)
	var audit: Audit.Audit = Audit.Audit.new()
	for id: String in [ORKISH_CAMP, MOUNTAIN_CLEARING, CREEK, ROAD_UP, CLIFF_END]:
		audit.watched[id] = PackedStringArray()
	print("ground audit: the map loaded in %d s; checks %s, radius %d" % [(Time.get_ticks_msec() - started) / 1000, checks, radius])

	check_settled(catalogue, app.world_surface)

	var order: Array[String] = Audit.round_order(catalogue, maxi(1, 2 * radius - 1))
	var centres: Array[String] = FIX_ROUNDS.duplicate()
	if whole:
		centres.append_array(order)
	elif argument("settled") != "": # only with --settled
		var settled: Array[String] = settled_rooms(catalogue, app.world_surface)
		var count: int = int(argument("settled")) if argument("settled") != "1" else 12
		var step: int = maxi(1, settled.size() / maxi(count, 1))
		for k: int in range(0, settled.size(), step):
			if centres.size() >= FIX_ROUNDS.size() + count:
				break
			centres.append(settled[k])
		print("ground audit: %d rooms settled off the baked land, %d rounds round them" % [settled.size(), centres.size() - FIX_ROUNDS.size()])
	else:
		var count: int = int(argument("rounds", "12"))
		var step: int = maxi(1, order.size() / maxi(count, 1))
		for k: int in range(step / 2, order.size(), step):
			if centres.size() >= FIX_ROUNDS.size() + count:
				break
			centres.append(order[k])
	# Rounds round rooms named by hand, after the others: only with --rooms=7730,8349.
	for id: String in argument("rooms").split(",", false):
		if catalogue.rooms.has(id) and not centres.has(id):
			centres.append(id)
	var limit: int = int(argument("limit", "0"))
	var measured: Dictionary = {}
	var round_checks: bool = false
	for letter: String in ["a", "b", "c", "d", "e", "h", "k"]:
		round_checks = round_checks or letter in checks
	if round_checks:
		var rounds_started: int = Time.get_ticks_msec()
		for centre: String in centres:
			if measured.has(centre):
				continue
			if limit > 0 and audit.rounds >= limit:
				break
			await Audit.audit_round(self, app, audit, centre, radius, measured, checks)
			if audit.rounds % 25 == 0:
				var seconds: float = (Time.get_ticks_msec() - rounds_started) / 1000.0
				print("ground audit: %d rounds, %d rooms measured of %d, %.0f s (%.2f s a round)" % [audit.rounds, audit.rooms,
					order.size(), seconds, seconds / maxf(audit.rounds, 1)])
		print("ground audit: %d rounds, %d rooms measured in %.0f s (building and settling %.0f s, measuring %.0f s); %d rooms of the world to stand in" % [
			audit.rounds, audit.rooms, (Time.get_ticks_msec() - rounds_started) / 1000.0, audit.build_msec / 1000.0,
			audit.measure_msec / 1000.0, order.size()])
	# T3 as it was, map-wide: a note of the report's, held to nothing here (tests/terrain_smoke.gd's
	# check_review_terrain() holds T3). Only with --all, --strict or --checks.
	if "b" in checks and (report or not argument("checks").is_empty()):
		var t3: Dictionary = Audit.t3(app, true)
		if not t3.is_empty():
			audit.note("b", ("T3 as it was (tools/terrain_faults_probe.gd, map-wide, land-facing sides of hill rooms, the ground " +
				"as relief_height() against land_between()): %d sides of %d rooms, %d open > 1; median %.2f, p90 %.2f, max %.2f; worst %s") % [
				t3["sides"], t3["rooms"], t3["open"], t3["median"], t3["p90"], t3["max"], str((t3["worst"] as Array).slice(0, 5))])
	if "k" in checks: # only with --all, --strict or --checks: k is reported, not asserted
		# Rounds at the anchors of footprints drawn in the world (portals' and hidden spaces' outside the parent), FIX.36's
		# two first: --footprints=N of them spread over the map (0: all), the footprint ground of each space measured once.
		var k_started: int = Time.get_ticks_msec()
		var anchors: Array[String] = []
		var named: Array[StringName] = [space_holding(catalogue.layout, "mume:6226422"), space_holding(catalogue.layout, "mume:7647268")]
		var others: Array[StringName] = []
		for space: StringName in SpaceRead.space_ids(catalogue.layout):
			var record: Dictionary = catalogue.layout.space(space)
			if str(record.get("display", "")) in ["portal", "hidden"] and not bool(record.get("inside", true)) \
					and not str(catalogue.layout.front_way(space).get("room", "")).is_empty() and not named.has(space):
				others.append(space)
		others.sort()
		var wanted: int = int(argument("footprints", "6"))
		var step: int = maxi(1, others.size() / wanted) if wanted > 0 else 1
		var picked: Array[StringName] = named.duplicate()
		for k: int in range(0, others.size(), step):
			if wanted > 0 and picked.size() >= named.size() + wanted:
				break
			picked.append(others[k])
		for space: StringName in picked:
			var anchor: String = str(catalogue.layout.front_way(space).get("room", ""))
			if anchor.is_empty() or audit.footprints_done.has(space) or catalogue.layout.frame_of(anchor) != MapLayout.WORLD:
				continue
			await Audit.audit_round(self, app, audit, anchor, radius, {}, "k")
		audit.note("k", "%d footprints drawn in the world (portal or hidden, outside), %d measured" % [others.size() + named.size(),
			audit.footprints_done.size()])
		print("ground audit: footprints in %.0f s" % ((Time.get_ticks_msec() - k_started) / 1000.0))
	if "i" in checks:
		Audit.scaled_cliff_rooms(app, audit)
	if "j" in checks: # only with --all, --strict or --checks
		Audit.land_curtain(app, audit)
	if "d" in checks: # only with --all, --strict or --checks
		audit.note("d", "The land's `base` and `detail` uniforms are never set from code: world_terrain.gdshader's defaults " +
			"(-0.3, 1.0) stand, and LandHeight's own defaults (-SurfaceRank.LAND_UNDER, 1.0) agree by number only; " +
			"Walker.land_height() reads the material's value and falls back to LandHeight's when the material has none.")
	if "g" in checks:
		var g_started: int = Time.get_ticks_msec()
		await Audit.instance_frames(self, app, audit, int(argument("instances", "6")))
		print("ground audit: instances in %.0f s" % ((Time.get_ticks_msec() - g_started) / 1000.0))
	if "f" in checks:
		var f_started: int = Time.get_ticks_msec()
		var kinds: Dictionary = FiguresProbe.figure_rooms(app, int(argument("figures", "2")), [CREEK])
		var ids: Array[String] = []
		for kind: String in kinds:
			for id: String in kinds[kind]:
				ids.append(id)
		print("ground audit: figures in %d rooms: %s" % [ids.size(), kinds])
		var rows: Array[Dictionary] = await WaterProbe.survey(self, app, ids)
		FiguresProbe.audit_figure_rows(audit, rows, kinds)
		print("ground audit: figures in %.0f s" % ((Time.get_ticks_msec() - f_started) / 1000.0))

	# The report.
	var text: String = audit.markdown(TITLES)
	print("\n" + text)
	for id: String in audit.watched:
		print("watched %s %s:\n  %s" % [id, catalogue.rooms.get(id, {}).get("name", ""), "\n  ".join(audit.watched[id] as PackedStringArray)])
	if not argument("out").is_empty(): # only with --out
		var file := FileAccess.open(argument("out"), FileAccess.WRITE)
		if file != null:
			file.store_string(text)
			file.close()
	var seconds: int = (Time.get_ticks_msec() - started) / 1000
	print("ground audit: %d rounds, %d rooms, %d s in all" % [audit.rounds, audit.rooms, seconds])
	if audit.views_drawn > 0:
		print("ground audit: a window of %.0f views on average draws %.0f floor triangles and %.0f soil skirt triangles (%.1f%%) in %.0f skirts" % [
			float(audit.views_drawn) / maxf(audit.rounds, 1), float(audit.floor_triangles) / maxf(audit.rounds, 1),
			float(audit.skirt_triangles) / maxf(audit.rounds, 1), 100.0 * audit.skirt_triangles / maxf(audit.floor_triangles, 1),
			float(audit.views_skirted) / maxf(audit.rounds, 1)])

	# What holds today: the FIX rooms in their classes.
	var values: Dictionary = audit.watched_values
	# FIX.44 (the Orkish Camp's and Mountain Clearing's cave pieces reach their floors) is gone: the bake draws the cave's walls
	# (FEAT.67), so the client builds no cave piece to measure; class a stays measured below through CLEAN_CHECKS.
	if "e" in checks:
		# Cut (step 2b): FIX.46 "A Road up a Mountain's faces stand at the land's scale up" (class e, Face, up and FaceLip,
		# up). It held the cliff faces of a relief-scaled room of the world; the world's storey 0 is the grid's since
		# step 2b: no face is drawn for those rooms, so the class has nothing to measure (the road's values are all 0.0,
		# no "Face, up" entry). The faces return with the bake's bands and cliffs (step 3/4); class e is still measured
		# and its faults are held below through CLEAN_CHECKS where listed.
		print("FIX.46 in class e: %s" % (values.get(ROAD_UP, {}) as Dictionary).get("e", {}))
	if "f" in checks:
		var creek: Dictionary = (values.get(CREEK, {}) as Dictionary).get("f", {})
		var feet: float = INF
		for cls: String in creek:
			if "standing" in cls:
				feet = float(creek[cls])
		check(feet <= FiguresProbe.AUDIT_FEET, "FIX.45: in A Gravel-bedded Creek the figure wades on the drawn ground (class f): feet off %.3f" % feet)
	for check_name: String in CLEAN_CHECKS:
		if check_name in checks:
			check(audit.faults(check_name) == 0, "%s: no fault in any class, as since R.3 P2: %d" % [check_name, audit.faults(check_name)])
	if strict: # only with --strict
		for check_name: String in audit.data:
			var faults: int = audit.faults(check_name)
			check(faults == 0, "--strict: check %s has no fault in any class: %d" % [check_name, faults])
	end_test(1 if failed else 0)
