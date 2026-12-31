# tier: map own timeout=600 -- --quads=1000
extends "res://tests/test_support.gd"

# Nothing floats off its drawn land (2026-10-19, the height-field hand-over, deleted 2026-10-30 (git history), "Why things float: height vs drawn faces"):
#   A. DRAWN: every way over the ground (the ways up and down, GroundWays, and the steep paths' climbs, PathClimbs) is drawn where it
#      was planned: its builder room's view, placed at RectIndex.room_transform(), holds it in MapRoomView.land_frame(), whose frame is
#      the land's (no stretch of the room's rectangle), so each profile end and ladder stage end, carried through the holder's global
#      transform, equals its planned point within PLACE_TOLERANCE and stands on GroundHeight.at() within LAND_TOLERANCE. Views are
#      built for the builders whose rectangle is not a whole cell (where the stretch was); the rest are read through the same
#      transform without building. Until 2026-10-19 the ways of 47 such rooms were squeezed by the stretch: 11 ways, 27 ends off,
#      the ladder 101918-101929 foot 2.4 over the land.
#   B. FACES: ring 0's mesh (GroundHeight.drawn_ring0(), the CPU copy of world_terrain.gdshader's ring0_snap()) against at() at
#      SAMPLES points of every lattice quad a cut line with a step crosses, off the line itself: within LAND_TOLERANCE but for the
#      loose ends' share held (LOOSE_MOST), and far fewer off than the mesh with its vertices where they were made (the cliffs as
#      slopes half a unit wide: 12093 of 59022 points off, 20%).
#
#   GODOT_SLOTS=1 tools/godot_slot.sh ./run.sh --headless --script tests/float_smoke.gd -- --map=$(tools/store_paths.py map) [--quads=N]

const MapSource = preload("res://tests/map_source.gd")

const PLACE_TOLERANCE: float = 0.01
const LAND_TOLERANCE: float = 0.1
const SAMPLES: int = 6
## The share of the cut quads' points off by a cut's loose end (dangling()) the faces may keep.
const LOOSE_MOST: float = 0.023
## How near a cut line a sample point is the face itself, not land.
const ON_FACE: float = 0.02

var failed: bool = false
var app: MapExplorer

func _initialize() -> void:
	call_deferred("run")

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
	var ground: GroundHeight = app.catalogue.layout.ground
	check(ground.has_fine(), "the fine ground is loaded (data/world/height_fine.bin)")
	drawn_ways(app.catalogue, app.overlay)
	figures(app.catalogue, app.overlay, ground)
	faces(ground, int(argument("quads", "0")))
	# And ring 0 drawn as tiles (Graphics > Land mesh "Adaptive", Ring0Tiles): the cut quads' open edges folded.
	print("Ring 0 as tiles:")
	ground.ring0_tiled = true
	faces(ground, int(argument("quads", "0")))
	ground.ring0_tiled = false
	end_test(1 if failed else 0)

static func argument(name: String, fallback: String = "") -> String:
	for entry: String in OS.get_cmdline_user_args():
		if entry.begins_with("--%s=" % name):
			return entry.trim_prefix("--%s=" % name)
	return fallback

func drawn_ways(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var layout: MapLayout = catalogue.layout
	var ground: GroundHeight = layout.ground
	var cache: Dictionary = {}
	var seen: Dictionary = {}
	var holders: Dictionary = {}
	var ways: int = 0
	var built: int = 0
	var ends: int = 0
	var moved: Array[String] = []
	var off: Array[String] = []
	var unheld: Array[String] = []
	var ids: Array = layout.room_table.ids()
	ids.sort_custom(func(a: Variant, b: Variant) -> bool: return int(str(a)) < int(str(b)))
	for key_id: Variant in ids:
		var room: String = str(key_id)
		var todo: Array = []
		var placed: Dictionary = RoomLayout.placed_ways(catalogue, overlay, room, [], cache)
		for direction: String in ["up", "down"]:
			var planned: Dictionary = (placed.get(direction, {}) as Dictionary).get("ground_way", {})
			if not planned.is_empty() and not ModelTop.way_in_room(catalogue, room, direction).is_finite():
				todo.append([str(planned.get("builder", "")), planned, "exit|%s|%s" % [planned["lo"], planned["hi"]]])
		for piece: Dictionary in PathClimbPieces.pieces(catalogue, overlay, room):
			todo.append([room, piece["way"], "path|%s|%d" % [room, int(piece["side"])]])
		for job: Array in todo:
			var builder: String = job[0]
			var way: Dictionary = job[1]
			var piece: String = str(way.get("piece", ""))
			if seen.has(job[2]) or builder.is_empty() or not layout.room_table.has(builder) or not bool(way.get("land", false)) \
					or piece in ["arrow", "model", "rope", ""]:
				continue
			seen[job[2]] = true
			ways += 1
			var stretched: bool = not (layout.dims_of(builder) * ReliefScale.of(layout, builder)).is_equal_approx(Vector2.ONE)
			var holder: Transform3D
			if stretched:
				if not holders.has(builder):
					holders[builder] = built_holder(catalogue, overlay, builder)
					built += 1
				if holders[builder] == null:
					unheld.append(builder)
					continue
				holder = holders[builder]
			else:
				holder = RectIndex.room_transform(layout, builder) \
					* Transform3D(RoomGroundFrame.ground_basis(ReliefScale.of(layout, builder)), Vector3.ZERO)
			var points: Array[Vector3] = []
			var profile: PackedVector3Array = way.get("profile", PackedVector3Array())
			if profile.size() >= 2:
				points.append_array([profile[0], profile[profile.size() - 1]])
			var profile_ends: int = points.size()
			var stages: Array = way.get("stages", [])
			if not stages.is_empty():
				points.append_array([stages[0][0] as Vector3, stages[stages.size() - 1][1] as Vector3])
			var locals: PackedVector3Array = WayShape.local_points(layout, builder, PackedVector3Array(points))
			for k: int in range(points.size()):
				var drawn: Vector3 = holder * locals[k]
				ends += 1
				if drawn.distance_to(points[k]) > PLACE_TOLERANCE:
					moved.append("%s %s %.2f" % [job[2], builder, drawn.distance_to(points[k])])
				var dy: float = drawn.y - due_height(ground, way, points[k], drawn)
				if k >= profile_ends and absf(dy) > LAND_TOLERANCE:
					dy = drawn.y - ground.at(drawn.x, drawn.z)
				if absf(dy) > LAND_TOLERANCE:
					off.append("%s %s %.2f" % [job[2], builder, dy])
	print("Ways over the ground: %d, ends: %d, views built (stretched builders): %d" % [ways, ends, built])
	check(ways > 400 and built > 0, "the ways and the stretched builders are found (%d ways, %d built)" % [ways, built])
	check(unheld.is_empty(), "every stretched builder holds its ways in its land frame (%d not: %s)" % [unheld.size(), unheld.slice(0, 6)])
	check(moved.is_empty(), "every drawn end is its planned point within %.2f (%d not: %s)" % [PLACE_TOLERANCE, moved.size(), moved.slice(0, 6)])
	for end: String in off:
		print("  off the ground: %s" % end)
	check(off.is_empty(), "every drawn end stands on GroundHeight.at() within %.1f: drawn_off 0 (%d: %s)" % [LAND_TOLERANCE, off.size(), off.slice(0, 6)])

## The height an end of `way` is due at: the land's, and for a way between two waters, one over the other, the water's of the room the end is in
## wherever the land lies under it; a stage of it may start on the lip under that water (GroundWays.over_the_water(), MAPEDIT.772; bake/verification/way_rules.py ground_faults() asks the same).
func due_height(ground: GroundHeight, way: Dictionary, end: Vector3, drawn: Vector3) -> float:
	var land_there: float = ground.at(drawn.x, drawn.z)
	if not way.has("lo") or not way.has("hi"):
		return land_there
	var lo: String = str(way["lo"])
	var hi: String = str(way["hi"])
	if way.has("model") or ground.reach_of(lo) <= 0 or ground.reach_of(hi) <= 0 or ground.reach_of(lo) == ground.reach_of(hi) \
			or absf(ground.stand_height(lo) - ground.stand_height(hi)) < GroundWays.FACE_LEAST:
		return land_there
	var room: String = lo if end.distance_to(way["a"] as Vector3) <= end.distance_to(way["b"] as Vector3) else hi
	return maxf(land_there, ground.stand_height(room))

## The global transform of the land frame `builder`'s view holds its ways in, the view placed as the window places it; null where a
## way of it is built elsewhere or the frames disagree.
func built_holder(catalogue: MapCatalogue, overlay: MapOverlay, builder: String) -> Variant:
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(catalogue, overlay, builder)
	view.transform = RectIndex.room_transform(catalogue.layout, builder)
	var result: Variant = null
	for node: Node in view.find_children("GroundWay", "", true, false) + view.find_children("PathClimb*", "", true, false):
		var parent := node.get_parent() as Node3D
		if parent == null or parent.name != RoomGroundFrame.LAND_FRAME:
			result = null
			break
		var at: Transform3D = parent.global_transform
		if result != null and not (result as Transform3D).is_equal_approx(at):
			result = null
			break
		result = at
	view.queue_free()
	return result

## C: FIGURES (BUGHUNT-2026-10-19 1.1): a built surfaced view has let go of its catalogue, and what stands in it after (the
## walker, the room's mobs, containers) reads DrawnGround.in_room(): on the land it kept (Placement.LAND), within LAND_TOLERANCE of
## at() at the point. Before, in_room() fell back to the old relief and figures left the land (101929 / 101918 / 7860 / 101474).
const FIGURE_ROOMS: Array[String] = ["101929", "101918", "101908", "7860", "7854", "101474"]

func figures(catalogue: MapCatalogue, overlay: MapOverlay, ground: GroundHeight) -> void:
	var off: Array[String] = []
	var points: int = 0
	for id: String in FIGURE_ROOMS:
		if not catalogue.layout.room_table.has(id):
			continue
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(catalogue, overlay, id)
		var placed: Transform3D = RectIndex.room_transform(catalogue.layout, id)
		view.transform = placed
		if view.surfaced and view.get("_catalogue") == null:
			for spot: Vector2 in [Vector2.ZERO, Vector2(0.3, 0.2), Vector2(-0.35, 0.25), Vector2(0.25, -0.4), Vector2(-0.2, -0.3)]:
				var local := Vector3(spot.x * Grid.SIZE, 0.0, spot.y * Grid.SIZE)
				var stood: Vector3 = placed * Vector3(local.x, DrawnGround.in_room(view, local), local.z)
				var dy: float = stood.y - ground.at(stood.x, stood.z)
				points += 1
				if absf(dy) > LAND_TOLERANCE:
					off.append("%s %s %.2f" % [id, local, dy])
		view.queue_free()
	print("Figures in built rooms: %d points" % points)
	check(points > 0, "the figure rooms are built surfaced (%d points)" % points)
	check(off.is_empty(), "a figure in a built room stands on GroundHeight.at() within %.1f (%d off: %s)" % [LAND_TOLERANCE, off.size(), off.slice(0, 6)])

## Whether lattice quad i, j is one the faces check measures: a cut line with a step crosses it.
static func cut_quad(ground: GroundHeight, cuts: Image, i: int, j: int) -> bool:
	if (int(roundf(cuts.get_pixel(i, j).r * 255.0)) & 3) == 0 and (int(roundf(cuts.get_pixel(i + 1, j).r * 255.0)) & 2) == 0 \
			and (int(roundf(cuts.get_pixel(i, j + 1).r * 255.0)) & 1) == 0:
		return false
	return not ground.quad_cut_lines(i, j).is_empty()

## B: ring 0's mesh against at() in cut quads a cut line with a step crosses (`most`: about that many, spread evenly over the whole
## map from a start the --seed (default 19) picks, so a red is reproducible and the sample is not one corner; 0: every one).
func faces(ground: GroundHeight, most: int) -> void:
	var cuts: Image = ground.land.cuts
	check(cuts != null, "the cuts are loaded (data/world/cuts.bin)")
	if cuts == null:
		return
	var seed_value: int = int(argument("seed", "19"))
	seed(seed_value)
	var stride: int = 1
	var skip: int = 0
	if most > 0:
		var total: int = 0
		for j: int in range(cuts.get_height() - 1):
			for i: int in range(cuts.get_width() - 1):
				if cut_quad(ground, cuts, i, j):
					total += 1
		stride = maxi(1, total / most)
		skip = seed_value % stride
		print("Sampling about %d of %d cut quads: every %d-th from the %d-th (--seed=%d)" % [most, total, stride, skip, seed_value])
	var seen: int = 0
	var quads: int = 0
	var points: int = 0
	var off_before: int = 0
	var off_after: int = 0
	var worst: float = 0.0
	var worst_at := Vector2.ZERO
	var unseen: int = 0
	var ends_off: int = 0
	var tight_off: int = 0
	var started: int = Time.get_ticks_msec()
	for j: int in range(cuts.get_height() - 1):
		for i: int in range(cuts.get_width() - 1):
			if not cut_quad(ground, cuts, i, j):
				continue
			seen += 1
			if (seen - 1) % stride != skip:
				continue
			var lines: Array = ground.quad_cut_lines(i, j)
			quads += 1
			var corner: Vector2 = ground.texel_xz(i, j)
			var size: float = Grid.SIZE / float(ground.land.per)
			for k: int in range(SAMPLES):
				var p: Vector2 = corner + Vector2(randf(), randf()) * size
				var face: bool = false
				for line: Array in lines:
					face = face or p.distance_to(Geometry2D.get_closest_point_to_segment(p, line[0], line[1])) < ON_FACE
				if face:
					continue
				points += 1
				var land: float = ground.at(p.x, p.y)
				var after: float = ground.drawn_ring0(p.x, p.y)
				if is_nan(after):
					unseen += 1
					continue
				if absf(ground.drawn_ring0(p.x, p.y, false) - land) > LAND_TOLERANCE:
					off_before += 1
				if absf(after - land) > LAND_TOLERANCE and dangling(ground, i, j, lines, p):
					ends_off += 1
				elif absf(after - land) > LAND_TOLERANCE and lines.size() > 1:
					tight_off += 1
				elif absf(after - land) > LAND_TOLERANCE:
					off_after += 1
					if absf(after - land) > worst:
						worst = absf(after - land)
						worst_at = p
	print("Cut quads: %d, points: %d (%d s); ring 0 off at() by more than %.1f: before %d, after %d (worst %.2f at %s), by a cut's loose end %d, in a quad of more lines %d; no surface over: %d" % [
		quads, points, (Time.get_ticks_msec() - started) / 1000, LAND_TOLERANCE, off_before, off_after, worst, worst_at, ends_off, tight_off, unseen])
	# A cut that ends on a lattice edge with no line on in the next quad steps at() across that edge too (split_height()'s groups
	# differ there): one vertex there cannot stand on both sides. Counted, held under LOOSE_MOST of the points.
	check(ends_off <= int(points * LOOSE_MOST), "by a cut's loose end at most %.1f%% of the points (%d of %d)" % [LOOSE_MOST * 100.0, ends_off, points])
	if quads == 0:
		# The planes-and-faces stage (tools/planes_faces_stage.py) makes faces, not cuts: a world without cut bits has no cut quads to
		# measure, and ring 0 is drawn as the land is.
		print("No cut quads in this world (planes and faces): the cut quads' checks have nothing to measure")
		return
	check(points > 0, "cut quads are measured (%d)" % quads)
	check(off_after + ends_off + tight_off < off_before / 3, "ring 0's cliffs are at() at far more points than before (%d off, before %d)" % [
		off_after + ends_off + tight_off, off_before])

## Whether `p` (in lattice quad i, j with cut lines `lines`) is within a unit of a line's end on the quad's edge that the next quad's
## lines do not go on from: a cut's loose end.
static func dangling(ground: GroundHeight, i: int, j: int, lines: Array, p: Vector2) -> bool:
	var corner: Vector2 = ground.texel_xz(i, j)
	var size: float = Grid.SIZE / float(ground.land.per)
	for line: Array in lines:
		for e: Vector2 in [line[0], line[1]]:
			if p.distance_to(e) > 1.0:
				continue
			var across := Vector2i.ZERO
			if absf(e.x - corner.x) < 1e-3: across = Vector2i(-1, 0)
			elif absf(e.x - corner.x - size) < 1e-3: across = Vector2i(1, 0)
			elif absf(e.y - corner.y) < 1e-3: across = Vector2i(0, -1)
			elif absf(e.y - corner.y - size) < 1e-3: across = Vector2i(0, 1)
			var goes_on: bool = false
			for other: Array in ground.quad_cut_lines(i + across.x, j + across.y):
				goes_on = goes_on or (other[0] as Vector2).distance_to(e) < 1e-3 or (other[1] as Vector2).distance_to(e) < 1e-3
			if not goes_on:
				return true
	return false
