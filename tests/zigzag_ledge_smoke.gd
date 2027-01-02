# tier: fast
extends "res://tests/test_support.gd"

# The zigzag ledge's planner (GroundLedges.zigzag(), FEAT.103, the user: "Zigzag was supposed to be walkable"; FIX.246's next step) on
# made-up land: a face straight across the way gives a whole zigzag (every stretch between two lane points no steeper than a lane:
# GroundLedges.ledge_whole()'s LEDGE_STRETCH_MOST), each tread at its planned height on a rock shelf
# LEDGE_OFF out from the face, neither buried nor off it (GroundLedges.against_face()), each lane rising evenly; a face turned across the way, and one with high ground
# beside it on one side (the lanes keep to the band where the face is, shifted off the high ground), the same; a face too narrow for
# a lane, or higher ground all along the line, none (a ladder's). No map is read.

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

## A face rising `rise` over `run` units from z = 0 northward (z falling), level below and above it: `turn` radians turns it about the
## foot's middle; `beside` raises the ground east of x = `beside_at` to the top's height (a spur beside the way).
static func face(rise: float, run: float, turn: float = 0.0, beside_at: float = INF, width: float = INF) -> Callable:
	return func(x: float, z: float) -> float:
		var u: float = -(z * cos(turn) - x * sin(turn))       # how far up the face (north of its foot line)
		var h: float = clampf(u / run, 0.0, 1.0) * rise
		if x >= beside_at or absf(x) > width:
			h = rise + 2.0
		return h

func whole(course: PackedVector3Array) -> bool:
	return GroundLedges.ledge_whole(course)

func on_land(course: PackedVector3Array, height_at: Callable) -> bool:
	return course.size() >= 4 and GroundLedges.against_face(height_at, course)

## A way over a sheer cut (`rise` up within one sample, level either side), as GroundWays.between() hands it to choose().
static func sheer_way(rise: float, land: bool) -> Dictionary:
	var profile := PackedVector3Array()
	for i: int in range(11):
		profile.append(Vector3(0.0, rise if i > 5 else 0.0, -i * GroundWays.SAMPLE))
	return {"a": profile[0], "b": profile[10], "profile": profile, "rise": rise, "run": 10 * GroundWays.SAMPLE, "face": [], "land": land}

## The hand's "ledge" way kind (FIX.246 step 6; the user, 2026-10-25, at 115322 Garbage-strewn Canyon, whose zigzag the planner left a
## ladder up a sheer cut: "let go with hand setting for now"): the overlay takes it, the way's own room draws a slope where the way is
## not over the ground, and on the land the hand's ledge is chosen up a sheer cut and through narrow rooms, which with no hand are a
## ladder's; the zigzag up such a cut is whole and held by the face. Off the land, or with no face, the
## profile chooses as with no hand.
func hand_ledge() -> void:
	check(WayShape.valid_ways({"down": "ledge"}) and RoomWays.OWN_KIND.get("ledge", "") == "slope" and not "ledge" in WayShape.climbed(),
		"the overlay takes a hand's ledge, walked, a slope in its own room")
	var way: Dictionary = sheer_way(7.0, true)
	check(GroundWays.choose(way, "") == "ladder", "a sheer cut with no hand: a ladder (%s)" % way["chosen_by"])
	way = sheer_way(WayShape.ladder_most() + 1.0, true)
	check(GroundWays.choose(way, "") == "ledge", "a sheer cut taller than a ladder climbs, no hand: a ledge (%s)" % way["chosen_by"])
	way = sheer_way(WayShape.ladder_most() + 1.0, true)
	check(GroundWays.choose(way, "", "", false) == "ledge", "a sheer cut taller than a ladder climbs between narrow rooms: a ledge (%s)" % way["chosen_by"])
	way = sheer_way(WayShape.ladder_most() + 1.0, true)
	check(GroundWays.choose(way, "", "a ladder of rungs") == "ladder", "a tall cut whose words name a ladder: a ladder (%s)" % way["chosen_by"])
	way = sheer_way(7.0, true)
	check(GroundWays.choose(way, "ledge", "", false) == "ledge" and way["chosen_by"] == "hand" and (way["face"] as Array).size() == 2,
		"a hand's ledge up a sheer cut between narrow rooms: a ledge, chosen by the hand, its face found: %s" % [way["face"]])
	way = sheer_way(7.0, true)
	check(GroundWays.choose(way, "ledge", "a ladder of rungs") == "ledge", "the hand wins over the words' ladder")
	way = sheer_way(0.1, true)
	check(GroundWays.choose(way, "ledge") == "path" and way["chosen_by"] == "profile", "no face: the profile's way (%s)" % way["chosen_by"])
	way = sheer_way(7.0, false)
	check(GroundWays.choose(way, "ledge") != "ledge", "off the land: no ledge, the profile's way")
	var cut: Callable = face(7.0, 0.5)
	var course: PackedVector3Array = GroundLedges.zigzag(cut, Vector3(0.0, 0.0, 0.5), Vector3(0.0, 7.0, -1.0), Vector2(0.0, -1.0), Vector2(1.0, 0.0))
	check(whole(course) and on_land(course, cut), "a zigzag up a sheer cut: whole, every tread held by the face (%d points)" % course.size())

## The course keeps its planned heights on a face as the height grid holds it, one height each 2 units, so that lanes one over the
## other all stand (FIX.1305); the same course on a face moved away or laid over it is refused.
func stacked_lanes() -> void:
	var sheer: Callable = face(14.0, 1.5)
	var course: PackedVector3Array = GroundLedges.zigzag(sheer, Vector3(0.0, 0.0, 0.5), Vector3(0.0, 14.0, -4.5), Vector2(0.0, -1.0), Vector2(1.0, 0.0))
	check(whole(course) and on_land(course, sheer), "stacked lanes up a sheer face 14 tall: whole, against the face (%d points)" % course.size())
	var stacked: bool = false
	for a: Vector3 in course.slice(1, -1):
		for b: Vector3 in course.slice(1, -1):
			stacked = stacked or (Vector2(a.x - b.x, a.z - b.z).length() < 1.0 and absf(a.y - b.y) > 2.0)
	check(stacked, "a lane stands over another")
	var away: Callable = func(x: float, z: float) -> float: return float(sheer.call(x, z + 4.0))
	var over: Callable = func(x: float, z: float) -> float: return float(sheer.call(x, z - 4.0))
	check(not on_land(course, away), "the face 4 back from the shelf: off it, refused")
	check(not on_land(course, over), "the face 4 over the shelf: buried, refused")

func run() -> void:
	var up := Vector2(0.0, -1.0)            # north: z falling
	var aside := Vector2(1.0, 0.0)
	# a face 7 up over 4 units across the way (a steep face, not sheer: a ledge's)
	var land: Callable = face(7.0, 4.0)
	var course: PackedVector3Array = GroundLedges.zigzag(land, Vector3(0.0, 0.0, 0.5), Vector3(0.0, 7.0, -4.5), up, aside)
	check(whole(course), "a face across the way: a whole zigzag, no stretch steeper than a lane (%d points)" % course.size())
	check(on_land(course, land), "every tread on the face, neither buried nor off it")
	var lows: int = 0
	var turns: int = 0
	for k: int in range(2, course.size() - 1):
		lows += int(course[k].y < course[k - 1].y - 0.001)
		turns += int(k + 1 < course.size() - 1 and signf(course[k].x - course[k - 1].x) != signf(course[k + 1].x - course[k].x))
	check(lows == 0 and turns >= 1, "the lanes only rise, and turn back at their ends (%d turns)" % turns)
	# turned 30 degrees across the way
	land = face(7.0, 4.0, deg_to_rad(30.0))
	course = GroundLedges.zigzag(land, Vector3(0.0, 0.0, 0.5), Vector3(0.0, 7.0, -4.5), up, aside)
	check(whole(course) and on_land(course, land), "a face turned across the way: whole, on the face")
	# a spur of high ground east of x = 2: the band keeps west of it
	land = face(7.0, 4.0, 0.0, 2.0)
	var band: Vector2 = GroundLedges.ledge_band(land, Vector3(0.0, 0.0, 0.5), Vector3(0.0, 7.0, -4.5), up, aside, 5.0)
	course = GroundLedges.zigzag(land, Vector3(0.0, 0.0, 0.5), Vector3(0.0, 7.0, -4.5), up, aside)
	var east: float = -INF
	for p: Vector3 in course:
		east = maxf(east, p.x)
	check(band.y < 2.0 and band.x <= -GroundLedges.LEDGE_BAND_MOST + 0.01, "the band stops short of the spur: %s" % band)
	check(whole(course) and on_land(course, land) and east < 2.0, "the lanes keep off the spur, whole: east edge %.2f" % east)
	# a face only 0.8 units either side of the line (high ground beyond): no lane fits, a ladder's
	land = face(7.0, 4.0, 0.0, INF, 0.8)
	check(GroundLedges.zigzag(land, Vector3(0.0, 0.0, 0.5), Vector3(0.0, 7.0, -4.5), up, aside).is_empty(), "a face too narrow for a lane: none")
	# higher ground all along the line: no face there
	land = func(_x: float, _z: float) -> float: return 9.0
	check(GroundLedges.zigzag(land, Vector3(0.0, 0.0, 0.5), Vector3(0.0, 7.0, -4.5), up, aside).is_empty(), "no face on the line: none")
	hand_ledge()
	stacked_lanes()
	print("zigzag_ledge_smoke: %d checks" % checks_run)
	end_test(1 if failed else 0)
