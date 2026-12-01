# tier: fast
extends "res://tests/test_support.gd"

# A rock side's rules (FEAT.91 packages 10 and 19; the user, 2026-10-23: "Rocks between rooms bigger and bulky"), read off
# BarrierRocks.plan() for many seeds, no map:
#   clusters   every cluster is 3 to 5 rocks (3 at the light detail) round a big one at least CLEAR_TALL (2.4) high;
#   clear      along the side the rocks leave no gap over GAP_MOST (0.8); with an exit, its middle stays clear (EXIT_CLEAR either
#              way) and is the one hole;
#   no row     no rock stands on the cell line (every middle in past IN_LEAST), and the big rocks' depths wander (WANDER);
#   slope      a boulder slope (the words' scree, 15161 south) is rows of rock rising in size toward the side, no gap either;
#   meshes     VARIANTS different generated rocks, each a unit high standing on y 0, ROCK_TRIANGLES at most;
#   groups     a hill or mountain room's groups of rock (TerrainDressing.group_spots(), package 19) spread apart, the first by a
#              boulder slope's side where the room has one.
#
#   ./run.sh --headless --script tests/barrier_rocks_smoke.gd

var failed: bool = false
const EXIT_CLEAR: float = BarrierRocks.EXIT_KEEP
const IN_LEAST: float = BarrierRocks.MIDDLE_LEAST - 0.001
const WANDER: float = 0.15
const ROCK_TRIANGLES: int = 320
const ALONG_CHECKED: float = 6.0

## The widest hole along [-ALONG_CHECKED, ALONG_CHECKED] between the rocks' spans (foot stones left out), outside `clear` either way
## of the middle.
func widest_gap(rocks: Array[Dictionary], clear: float) -> float:
	var spans: Array[Vector2] = []
	for rock: Dictionary in rocks:
		if str(rock["role"]) == "foot":
			continue
		var half: float = float(rock["width"]) * 0.5
		spans.append(Vector2(float(rock["along"]) - half, float(rock["along"]) + half))
	spans.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var widest: float = 0.0
	var reached: float = -ALONG_CHECKED
	for span: Vector2 in spans:
		if span.x > reached:
			var hole := Vector2(reached, minf(span.x, ALONG_CHECKED))
			# the exit's own hole is not counted
			if clear <= 0.0 or hole.y < -clear or hole.x > clear:
				widest = maxf(widest, hole.y - hole.x)
		reached = maxf(reached, span.y)
	if reached < ALONG_CHECKED:
		widest = maxf(widest, ALONG_CHECKED - reached)
	return widest

func mean(values: Array[float]) -> float:
	var sum: float = 0.0
	for v: float in values:
		sum += v
	return sum / maxf(values.size(), 1)

func stddev(values: Array[float]) -> float:
	if values.size() < 2:
		return 0.0
	var mean: float = 0.0
	for v: float in values:
		mean += v
	mean /= values.size()
	var sum: float = 0.0
	for v: float in values:
		sum += (v - mean) * (v - mean)
	return sqrt(sum / values.size())

func judge(key: String, rocks: Array[Dictionary], opening: bool, light: bool, lip: bool = false) -> void:
	var mains: Array[float] = []
	var members: Array[int] = []
	for rock: Dictionary in rocks:
		if str(rock["role"]) == "main":
			mains.append(float(rock["in"]))
			members.append(1)
			check(lip or float(rock["tall"]) >= BarrierRocks.CLEAR_TALL - 0.001, "%s: a big rock %.2f high" % [key, float(rock["tall"])])
		elif not members.is_empty():
			members[members.size() - 1] += 1
		check(float(rock["in"]) >= IN_LEAST, "%s: a %s rock %.2f in from the cell line" % [key, rock["role"], float(rock["in"])])
		if opening:
			var half: float = float(rock["width"]) * 0.5
			check(absf(float(rock["along"])) - half >= EXIT_CLEAR, "%s: a rock in the exit's gap at %.2f" % [key, float(rock["along"])])
	for n: int in (members if not opening else []):
		check(n >= 3 and n <= (3 if light else 5), "%s: a cluster of %d rocks" % [key, n])
	check(not mains.is_empty(), "%s: no cluster" % key)
	var kinds: Dictionary = {}
	for rock: Dictionary in rocks:
		kinds[int(rock["variant"])] = true
	check(kinds.size() <= BarrierRocks.SIDE_VARIANTS, "%s: %d rock meshes on one side" % [key, kinds.size()])
	check(mains.size() < 3 or stddev(mains) >= WANDER, "%s: the big rocks stand in a row (%.2f)" % [key, stddev(mains)])
	var gap: float = widest_gap(rocks, EXIT_CLEAR + 4.5 if opening else 0.0)
	check(gap <= BarrierRocks.GAP_MOST, "%s: a gap of %.2f along the side" % [key, gap])

func run() -> void:
	var shapes: Dictionary = {}
	for v: int in range(BarrierRocks.VARIANTS):
		var mesh: Mesh = BarrierRocks.mesh(v)
		var box: AABB = mesh.get_aabb()
		check(absf(box.size.y - 1.0) < 0.01 and absf(box.position.y) < 0.01, "variant %d: a unit high on y 0 (%s)" % [v, box])
		var triangles: int = (mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
		check(triangles <= ROCK_TRIANGLES, "variant %d: %d triangles" % [v, triangles])
		check(BarrierRocks.mesh(v) == mesh, "variant %d: made once and shared" % v)
		var low: Mesh = BarrierRocks.mesh(v, true)
		check((low.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3 <= ROCK_TRIANGLES / 4,
			"variant %d light: a quarter of the triangles" % v)
		shapes["%.3f:%.3f" % [box.size.x, box.size.z]] = true
	check(shapes.size() == BarrierRocks.VARIANTS, "%d different rocks of %d" % [shapes.size(), BarrierRocks.VARIANTS])
	var full_count: int = 0
	var light_count: int = 0
	for n: int in range(120):
		var key: String = "r%d" % n
		var opening: bool = n % 4 == 0
		judge(key, BarrierRocks.plan(key.hash(), opening, n % 5 == 0), opening, false, n % 5 == 0)
		judge(key + " light", BarrierRocks.plan(key.hash(), opening, false, false, true), opening, true)
		full_count += BarrierRocks.plan(key.hash(), opening).size()
		light_count += BarrierRocks.plan(key.hash(), opening, false, false, true).size()
		# a boulder slope: rows rising toward the side, no gap
		var slope: Array[Dictionary] = BarrierRocks.plan(key.hash(), false, false, true)
		var near: Array[float] = []
		var far: Array[float] = []
		for rock: Dictionary in slope:
			(near if float(rock["in"]) > 3.8 else far if float(rock["in"]) < 2.4 else []).append(float(rock["tall"]))
		check(not near.is_empty() and not far.is_empty() and mean(near) < mean(far), "%s slope: rows rising toward the side" % key)
		check(widest_gap(slope, 0.0) <= BarrierRocks.GAP_MOST, "%s slope: a gap of %.2f" % [key, widest_gap(slope, 0.0)])
	# a hidden door is part of the rock barrier: the rocks run up to it on both sides (the user at 15257: "none left and right of it")
	for n: int in range(60):
		var hidden: Array[Dictionary] = BarrierRocks.plan(("h%d" % n).hash(), true, false, false, false, BarrierRocks.HIDDEN_HALF)
		var nearest := Vector2(INF, INF)
		for rock: Dictionary in hidden:
			var along: float = float(rock["along"])
			check(absf(along) >= BarrierRocks.HIDDEN_HALF - 0.001, "h%d: a rock in the hidden door's slot at %.2f" % [n, along])
			if along < 0.0:
				nearest.x = minf(nearest.x, -along)
			else:
				nearest.y = minf(nearest.y, along)
		check(nearest.x < BarrierRocks.HIDDEN_HALF + 3.0 and nearest.y < BarrierRocks.HIDDEN_HALF + 3.0,
			"h%d: the rocks reach the hidden door on both sides (%.2f, %.2f)" % [n, nearest.x, nearest.y])
	check(light_count * 4 < full_count * 3, "the light detail: %d rocks against %d" % [light_count, full_count])
	# package 19: the groups of a room spread apart; the first by a boulder slope's side
	var positions: Array[Vector3] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 91
	for i: int in range(64):
		positions.append(TerrainDressing.lean_point([], rng, 6.7))
	var two: Array[Vector3] = TerrainDressing.group_spots(positions, 2)
	check(two.size() == 2 and two[0].distance_to(two[1]) >= 6.0, "two groups %.1f apart" % (two[0].distance_to(two[1]) if two.size() == 2 else 0.0))
	for side: int in range(4):
		var by: Array[Vector3] = TerrainDressing.group_spots(positions, 1, [side] as Array[int])
		check(by[0].dot(TerrainDressing.SIDE_NORMALS[side]) >= 4.0, "side %d: the group stands by its boulder slope (%s)" % [side, by[0]])
	# The top of a single boulder and the room climbing up to it draw no rock of their words (TerrainDressing.words_rock_is_a_top(),
	# MapProps.rock_item()): 101929 Top of a Huge Boulder, 101918 Sharply Rising Plain under it; a room beside neither does.
	var map := MapCatalogue.new()
	for room: Array in [["1", "Top of a Huge Boulder"], ["2", "Sharply Rising Plain"], ["3", "Rolling Plains"]]:
		map.index_room({"room_id": room[0], "server_id": "100" + str(room[0]), "name": room[1], "map_position_enu": [int(room[0]), 0, 0],
			"fields": {"terrain": ["FIELD"]}, "exits": {}})
	map.rooms["2"]["exits"]["up"] = {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": ["1"]}
	map.rooms["2"]["exits"]["east"] = {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": ["3"]}
	check(TerrainDressing.words_rock_is_a_top(map, "1") and TerrainDressing.words_rock_is_a_top(map, "2")
		and not TerrainDressing.words_rock_is_a_top(map, "3"), "the boulder's top and the room below it draw no rock of their words")
	check(MapProps.rock_item({"prop": "boulder", "origin": "words"}) and MapProps.rock_item({"prop": "rock_small", "origin": "seeded"})
		and not MapProps.rock_item({"prop": "campfire", "origin": "words"}), "a boulder prop and a rock accent are loose rock, a campfire not")
	if not failed:
		print("PASS: barrier rocks: clusters of 3-5, clear but at the exit, off the line, wandering; boulder slopes; groups apart")
	end_test(1 if failed else 0)
