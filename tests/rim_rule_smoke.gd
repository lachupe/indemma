# tier: fast
extends "res://tests/test_support.gd"

# The rim rule (FIX record of 2026-10-25; the user: "I am still seeing a lot of rock-lines and they do not look very much different.
# There are still lots of them on the edge of a cliff or high hill"; standing: no straight lines in nature, the land itself is the
# cliff), on made-up ground and made-up sides, no map:
#   closed     where the land steps by more than ACCENT_DROP across a side at most of its points (RoomBorders.rim_rule()), even with
#              its face wandering a few units off the cell line, the side is closed by the land: no run of rock, cairns or wall;
#   stones     such a rim keeps at most a few low stones off the line, apart (BarrierRocks.rim_stones()), never a row;
#   open       where the land steps along part of the side only, the run stands on the stretches it leaves level and nowhere else
#              (BorderSite.open_at(), read by the natural, the built and the rock runs);
#   level      where the land does not step, the whole side keeps its barrier (open stretches empty);
#   steep      only a steep face closes a side (CliffSide.steep_part()): a 2.7 step on a walkable slope keeps its barrier
#              (MAPEDIT.111-117, 7649 east), the same step as a face closes it;
#   reach      with no room across, the land is read the whole cell across (RoomBorders.RIM_ACROSS_FREE): a storey's fall begun 4 out
#              and going on to 11 closes the side; with a room across it does not (its floor stands at its middle); a fall begun
#              past RoomBorders.FREE_BEGIN (a face 11 out behind a shelf) is not seen from the room and keeps the barrier;
#   tall       a storey or more falling down a long slope (RoomBorders.TALL_SLOPE; 8175 A Steep Slope west, 2026-10-26) closes the side;
#   obvious    either reading closes only by a storey at least (the user, 2026-10-26: "the drop must be obvious"): an ACCENT_DROP face
#              11 out, or a slope under a storey, keeps its barrier;
#   water      a water room's closed side is the bake's verdict (heights.json `closed`, CliffSide.of()'s bake_closed), not a land measure;
#              a water room's border is rock masses;
#   one-way    a way off the land into water with no way back does not open the water's side (MapPresentation.water_one_way(),
#              MAPEDIT.112-113: 7063 -> 6983, 6819 Cliff over the Bruinen -> 6982); the land's own side keeps its way, two ways stay open;
#              the water's closed copy of the side is the one shown (MapPresentation.water_bank_shown()).
# Every side, west, north, east and south, read the same way along (BorderSite.along()).
#
#   ./run.sh --headless --script tests/rim_rule_smoke.gd

const NORMALS: Array[Vector3] = [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK]
const BINS: int = 8
const LINE_BINS: int = 5

var failed: bool = false

## A made-up side `side`'s frame: [line, normal, axis] (axis: along the side as BorderSite.along() counts it).
static func frame(side: int) -> Array:
	var normal: Vector3 = NORMALS[side]
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	return [normal * Grid.SIZE * 0.5, normal, tangent * (tangent.x + tangent.z)]

## Ground for side `side`: `inside_h` up to the face, `across_h` past it; the face stands `off` past the cell line (negative: inside
## the room), wandering by `wander` along the side, and only where along the side is past `from`.
static func ground_of(side: int, inside_h: float, across_h: float, off: float, wander: float, from: float = -INF) -> Callable:
	var f: Array = frame(side)
	var line: Vector3 = f[0]
	var normal: Vector3 = f[1]
	var axis: Vector3 = f[2]
	return func(at: Vector3) -> float:
		var along: float = (at - line).dot(axis)
		var out: float = (at - line).dot(normal)
		if along < from:
			return inside_h
		return inside_h if out < off + wander * sin(along * 0.7) else across_h

## Ground for side `side` rising from `inside_h` to `across_h` evenly over `width` centred on the cell line: a walkable slope.
static func slope_of(side: int, inside_h: float, across_h: float, width: float) -> Callable:
	var f: Array = frame(side)
	var line: Vector3 = f[0]
	var normal: Vector3 = f[1]
	return func(at: Vector3) -> float:
		var out: float = (at - line).dot(normal)
		return lerpf(inside_h, across_h, clampf(out / width + 0.5, 0.0, 1.0))

## Ground for side `side` falling by each [out, drop] of `steps` as a face that far past the cell line (a fall in stages).
static func steps_of(side: int, steps: Array) -> Callable:
	var f: Array = frame(side)
	var line: Vector3 = f[0]
	var normal: Vector3 = f[1]
	return func(at: Vector3) -> float:
		var out: float = (at - line).dot(normal)
		var h: float = 10.0
		for step: Array in steps:
			if out >= float(step[0]):
				h -= float(step[1])
		return h

func site_of(side: int) -> BorderSite:
	var f: Array = frame(side)
	var site := BorderSite.new()
	site.side = side
	site.normal = f[1]
	site.line = f[0]
	site.linked = true
	site.to_view = Transform3D.IDENTITY
	return site

func run() -> void:
	for side: int in range(4):
		var f: Array = frame(side)
		var line: Vector3 = f[0]
		var normal: Vector3 = f[1]
		var axis: Vector3 = f[2]
		var name: String = Grid.SIDES[side]
		# along as the site reads it
		var site: BorderSite = site_of(side)
		check(absf(site.along(line - normal * 2.0 + axis * 4.0) - 4.0) < 0.001, "%s: along counted the site's way" % name)
		# level: the whole side keeps its barrier
		var level: Dictionary = RoomBorders.rim_rule(func(_at: Vector3) -> float: return 0.0, line, normal)
		check(not bool(level["closed"]) and (level["open"] as Array).is_empty(), "%s: level land leaves the whole side to its barrier" % name)
		# a cliff whose face wanders 3 to 4.5 past the line: the land closes the side (a reading just either side of the line misses it)
		for case: Array in [["a drop across", 6.0, 0.0, 3.6, 0.8], ["a rise across", 0.0, 6.0, 3.6, 0.8],
				["a fall inside the room", 3.2, 0.0, -3.4, 0.6], ["a storey off the line", 5.0, 0.0, 5.5, 1.0]]:
			var ground: Callable = ground_of(side, case[1], case[2], case[3], case[4])
			var rule: Dictionary = RoomBorders.rim_rule(ground, line, normal)
			check(bool(rule["closed"]), "%s, %s: the land closes the side (steps %s)" % [name, case[0], rule["steps"]])
		var narrow: float = absf(float(ground_of(side, 6.0, 0.0, 3.6, 0.8).call(line - normal * 1.5)) - float(ground_of(side, 6.0, 0.0, 3.6,
			0.8).call(line + normal * 2.5)))
		check(narrow < CliffSide.LAND_STEP, "%s: the face off the line is missed just either side of it (%.1f)" % [name, narrow])
		# a gentle step: no closure
		var gentle: Dictionary = RoomBorders.rim_rule(ground_of(side, 1.8, 0.0, 3.0, 0.5), line, normal)
		check(not bool(gentle["closed"]) and (gentle["open"] as Array).is_empty(), "%s: a step under ACCENT_DROP closes nothing" % name)
		# steep: a 2.7 fall spread over 6 units of slope is no face; the same fall as a face is
		var slope: Dictionary = RoomBorders.rim_rule(slope_of(side, 2.7, 0.0, 6.0), line, normal)
		check(not bool(slope["closed"]) and (slope["open"] as Array).is_empty(), "%s: a 2.7 walkable slope closes nothing (steps %s)" % [name,
			slope["steps"]])
		check(CliffSide.steep_part(slope_of(side, 2.7, 0.0, 6.0), line - normal * 5.0, line + normal * 8.0) < 0.01,
			"%s: a walkable slope has no steep part" % name)
		var face: Dictionary = RoomBorders.rim_rule(ground_of(side, 2.7, 0.0, 1.0, 0.5), line, normal)
		check(bool(face["closed"]), "%s: a 2.7 face closes the side (steps %s)" % [name, face["steps"]])
		check(absf(CliffSide.steep_part(slope_of(side, 0.0, 6.0, 2.0), line - normal * 5.0, line + normal * 8.0) - 6.0) < 0.01,
			"%s: a steep rise of 6 is a face of 6" % name)
		# reach: a fall begun 4 out going on past the room across's middle closes a side with no room across, by a storey at least
		var stepped: Callable = steps_of(side, [[4.0, 2.0], [11.0, 6.0]])
		check(not bool(RoomBorders.rim_rule(stepped, line, normal)["closed"]), "%s: a fall mostly past the room across's middle leaves it" % name)
		check(bool(RoomBorders.rim_rule(stepped, line, normal, CliffSide.LAND_STEP, true)["closed"]),
			"%s: a storey's fall begun 4 out closes a side with no room across" % name)
		check(not bool(RoomBorders.rim_rule(steps_of(side, [[4.0, 1.0], [11.0, 2.0]]), line, normal, CliffSide.LAND_STEP, true)["closed"]),
			"%s: a fall of 3.0 is no obvious drop" % name)
		check(not bool(RoomBorders.rim_rule(ground_of(side, 8.0, 0.0, 11.0, 0.8), line, normal, CliffSide.LAND_STEP, true)["closed"]),
			"%s: a face 11 out behind a shelf is not seen from the room" % name)
		# tall: a long slope a storey and more high closes the side; under a storey it does not
		var long_fall: Dictionary = RoomBorders.rim_rule(slope_of(side, 10.0, 0.0, 15.0), line, normal)
		check(bool(long_fall["closed"]), "%s: 10 down a 0.66 slope closes the side (steps %s)" % [name, long_fall["steps"]])
		var short_fall: Dictionary = RoomBorders.rim_rule(slope_of(side, 4.0, 0.0, 6.0), line, normal)
		check(not bool(short_fall["closed"]) and (short_fall["open"] as Array).is_empty(),
			"%s: 4.0 down a 0.66 slope is no obvious drop (steps %s)" % [name, short_fall["steps"]])
		# a face along half the side: the run only on the level half
		var half: Dictionary = RoomBorders.rim_rule(ground_of(side, 6.0, 0.0, 3.0, 0.5, 1.0), line, normal)
		check(not bool(half["closed"]) and not (half["open"] as Array).is_empty(), "%s: a face along half the side leaves the rest open" % name)
		site.open.assign(half["open"])
		check(site.open_at(-6.0) and site.open_at(-2.0) and not site.open_at(4.0) and not site.open_at(7.0),
			"%s: open on the level half, closed under the face (%s)" % [name, half["open"]])
		# the runs keep to the open stretches: a natural run of cairns and a rock run's plan
		var natural: BorderSite = natural_site(side, half["open"])
		RoomBorders.plan_border(natural)
		var outside: int = 0
		for piece: Array in natural.out:
			if not natural.open_at(natural.along((piece[1] as Transform3D).origin)):
				outside += 1
		check(not natural.out.is_empty() and outside == 0, "%s: the cairns stand on the open stretch only (%d of %d outside)" % [name, outside,
			natural.out.size()])
	# the water rule's step and border
	check(EdgeRules.border_place_of("WATER") == "water" and EdgeRules.border_place_of("RAPIDS") == "water", "open water is bordered")
	check(EdgeRules.accent_at(null, null, "1", 2, "hedge", "water", false, "1:2", []) == "rocks", "a water room's border is rock masses")
	check_water_one_way()
	# the few stones of a closed rim: low, off the line, apart, never a row
	var most: int = 0
	var none: int = 0
	for n: int in range(300):
		var stones: Array[Dictionary] = BarrierRocks.rim_stones(("rim%d" % n).hash())
		most = maxi(most, stones.size())
		none += 1 if stones.is_empty() else 0
		var bins: Dictionary = {}
		for i: int in range(stones.size()):
			var stone: Dictionary = stones[i]
			check(float(stone["in"]) >= BarrierRocks.RIM_IN.x and float(stone["tall"]) <= BarrierRocks.RIM_TALL.y
				and float(stone["tall"]) < BarrierRocks.CLEAR_TALL, "rim%d: a stone %.2f in, %.2f high" % [n, float(stone["in"]), float(stone["tall"])])
			for j: int in range(i):
				check(absf(float(stone["along"]) - float(stones[j]["along"])) >= BarrierRocks.RIM_APART, "rim%d: two stones together" % n)
			bins[clampi(int((float(stone["along"]) + Grid.SIZE * 0.5) / Grid.SIZE * BINS), 0, BINS - 1)] = true
		check(bins.size() < LINE_BINS, "rim%d: the stones make a row" % n)
		check(BarrierRocks.rim_stones(("rim%d" % n).hash(), true).size() <= 1, "rim%d light: one stone at most" % n)
	check(most <= BarrierRocks.RIM_MOST and most > 0 and none > 0, "a rim keeps none to %d stones (most %d, bare %d of 300)" % [BarrierRocks.RIM_MOST,
		most, none])
	print("rim_rule_smoke: %d checks" % checks_run)
	end_test(1 if failed else 0)

## The one-way rule on a made-up map: a river room with a cliff west of it (a way into the river only) and a field east (ways both ways).
func check_water_one_way() -> void:
	var map := MapCatalogue.new()
	var overlay := MapOverlay.new()
	for room: Array in [["1", 0, "HILLS"], ["2", 1, "WATER"], ["3", 2, "FIELD"]]:
		map.index_room({"room_id": room[0], "server_id": str(900 + int(room[0])), "name": "Room " + str(room[0]),
			"map_position_enu": [room[1], 0, 0], "fields": {"terrain": [room[2]]}, "exits": {}})
	var way: Callable = func(from: String, direction: String, to: String) -> void:
		map.rooms[from]["exits"][direction] = {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": [to]}
	way.call("1", "east", "2")
	way.call("2", "east", "3")
	way.call("3", "west", "2")
	bake_made_up(map, overlay)
	var water_west: Dictionary = MapPresentation.boundary(map, overlay, "2", 0)
	check(not bool(water_west["opening"]) and str(water_west["kind"]) != "none", "a way off the cliff into the river leaves the river's side closed (%s)"
		% str(water_west))
	check(bool(MapPresentation.boundary(map, overlay, "1", 2)["opening"]), "and the cliff's side keeps its way")
	check(MapPresentation.water_bank_shown(map, "2", false, "1", true) and not MapPresentation.water_bank_shown(map, "1", true, "2", false),
		"the river's closed copy of the side is the one shown, not the cliff's open one (MapWindow.update_owners())")
	check(not MapPresentation.water_bank_shown(map, "2", true, "3", true), "a way both ways shows either copy")
	check(bool(MapPresentation.boundary(map, overlay, "2", 2)["opening"]), "ways both ways between the river and a field stay open")
	map.rooms["3"]["exits"].erase("west")
	check(bool(MapPresentation.boundary(map, overlay, "3", 0)["opening"]), "a one-way out of the water onto the land is still shared")

## A natural run of cairns on side `side` over level ground, its stretches `open` (RoomBorders.warm_sites()' made-up site).
func natural_site(side: int, open: Array) -> BorderSite:
	var site: BorderSite = site_of(side)
	var box := BoxMesh.new()
	site.kind = "natural"
	site.accent = "cairns"
	site.key = "rim:" + str(side)
	site.cover = Vector2(-INF, INF)
	site.ground = func(_at: Vector3) -> float: return 0.0
	site.threaded = true
	site.shades = 3
	site.spec = RoomBorders.ACCENTS["cairns"]
	site.pool.assign(["a", "b"])
	for name: String in ["a", "b"]:
		site.meshes[name] = box
		site.sizes[name] = [1.0, 0.5]
	site.open.assign(open)
	return site
