# tier: fast
extends "res://tests/test_support.gd"

const SeedMaps = preload("res://tests/seed_maps.gd")

const SpaceFixture = preload("res://tests/space_fixture.gd")
const LocalSpaces = preload("res://tests/local_spaces_maps.gd")
const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")
const REACH: float = 40.0
const CAVERN: Array[String] = ["10", "11", "12", "13"]
## The tunnel's room north of the cavern's north-west room, as the builder's checks have it.
const TUNNEL := Rect2(-16.0, -32.0, 16.0, 16.0)

var failed: bool = false
var app: Node3D
var scratch: Array[String] = []

func _initialize() -> void: call_deferred("run")

## The field (1, 2), the tunnel (21 west, 20 east) and the cavern: 10 north-west, 13 north-east, 11 south-west,
## 12 south-east, the tunnel's 20 north of 10; and the Back Cave (14) east of 13 behind a door, not of the place.
static func made_up_map() -> String:
	var rooms: PackedStringArray = []
	rooms.append(LocalSpaces.room_xml("1", "", "Field", Vector3i(0, 0, 0), "FIELD", {"east": "2"}))
	rooms.append(LocalSpaces.room_xml("2", "", "Field by a Cave", Vector3i(1, 0, 0), "FIELD", {"west": "1", "north": "21"}))
	rooms.append(LocalSpaces.room_xml("21", "", "Sloping Corridor", Vector3i(49, 52, 0), "TUNNEL", {"south": "2", "east": "20"}))
	rooms.append(LocalSpaces.room_xml("20", "", "Sloping Corridor", Vector3i(50, 52, 0), "TUNNEL", {"west": "21", "south": "10"}))
	rooms.append(LocalSpaces.room_xml("10", "", "Vast Cavern", Vector3i(50, 51, 0), "CAVERN", {"north": "20", "south": "11", "east": "13"}))
	rooms.append(LocalSpaces.room_xml("13", "", "Vast Cavern", Vector3i(51, 51, 0), "CAVERN", {"west": "10", "south": "12"}) \
		+ "exit east\n  to 14\n  exitflag DOOR\n")
	rooms.append(LocalSpaces.room_xml("11", "", "Vast Cavern", Vector3i(50, 50, 0), "CAVERN", {"north": "10", "east": "12"}))
	rooms.append(LocalSpaces.room_xml("12", "", "Vast Cavern", Vector3i(51, 50, 0), "CAVERN", {"west": "11", "north": "13"}))
	rooms.append(LocalSpaces.room_xml("14", "", "Back Cave", Vector3i(52, 51, 0), "CAVERN", {}) \
		+ "exit west\n  to 13\n  exitflag DOOR\n")
	return SeedMaps.join(rooms)

## Each cavern room's sides as the real cavern's (tools/place_envelopes.py): near walls west and north, the north-east
## room's north with three blocked mouths and its east door a boulder, the south-east room's south and east a rim.
static func sides_of(id: String) -> Dictionary:
	match id:
		"10":
			return {"west": {"edge": "wall", "recesses": 2, "origin": "hand", "evidence": "made up"},
				"north": {"edge": "wall", "origin": "hand", "evidence": "made up"}}
		"13":
			return {"north": {"edge": "wall", "recesses": 3, "origin": "hand", "evidence": "made up"},
				"east": {"edge": "wall", "door": "boulder", "origin": "hand", "evidence": "made up"}}
		"11":
			return {"west": {"edge": "wall", "origin": "reading", "evidence": "made up"},
				"south": {"edge": "wall", "origin": "hand", "evidence": "made up"}}
		"12":
			return {"south": {"edge": "rim", "origin": "hand", "evidence": "made up"},
				"east": {"edge": "rim", "origin": "hand", "evidence": "made up"}}
	return {}

static func envelope(id: String, dressing: Array, glow: Dictionary = {}) -> Dictionary:
	var made: Dictionary = {"place": "test-cavern", "preset": "cavern", "reach": REACH, "edge": "dark", "dressing": dressing,
		"sides": sides_of(id), "mist": true, "origin": "hand", "evidence": "made up"}
	if not glow.is_empty():
		made["glow"] = glow
	return made

static func made_up_overlay() -> Dictionary:
	var spaces: Dictionary = {
		"inst:cave": {"rooms": ["21", "20", "10", "11", "12", "13", "14"], "front": "2 north",
			"origin": "hand", "display": "instance", "evidence": "a cavern under rock down a tunnel"},
		# The rules' own spaces of these rooms give way to the hand's: their cave of the cavern and the tunnel, and the
		# field they take for a place entered from the tunnel. By the ids the rules mint from the names, with the rooms
		# each turns down (FEAT.83 step 5a).
		"space:vast-cavern": {"state": "rejected", "members": ["10", "11", "12", "13", "14", "20", "21"], "evidence": "the made-up instance holds these rooms"},
		"space:field-by-a-cave": {"state": "rejected", "members": ["1", "2"], "evidence": "the made-up instance holds these rooms"},
	}
	var rooms: Dictionary = {
		"10": {"envelope": envelope("10", []), "ceiling_unseen": true},
		"13": {"envelope": envelope("13", []), "ceiling_unseen": true, "door_leaves": {"east": "boulder"}},
		"11": {"envelope": envelope("11", []), "ceiling_unseen": true},
		"12": {"envelope": envelope("12", ["rubble", "stalagmite"], {"color": "b8381c", "strength": 1.0, "at": "middle"}), "ceiling_unseen": true},
	}
	return SpaceFixture.file(spaces, rooms)

func run() -> void:
	fast_rooms_off() # a whole explorer load with the band body off.
	check_builder()
	check_surround()
	check_schema()
	await check_explorer()
	await check_gathered_roofs()
	for path: String in scratch:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Place envelope smoke: %s (%d checks)" % ["FAIL" if failed else "ok", checks_run])
	end_test(1 if failed else 0)

## The cavern's rectangles as the window has them (SurroundMesh.window_rect()), a room at Grid.SIZE (window z runs
## south): ORDER's rooms.
const ORDER: Array[String] = ["10", "13", "11", "12"]
static func group_rects() -> Array[Rect2]:
	return [Rect2(-16.0, -16.0, 16.0, 16.0), Rect2(0.0, -16.0, 16.0, 16.0), Rect2(-16.0, 0.0, 16.0, 16.0), Rect2(0.0, 0.0, 16.0, 16.0)]

static func plan_of(far_wall: bool) -> Dictionary:
	var group: Array[Dictionary] = []
	var rects: Array[Rect2] = group_rects()
	for index: int in range(4):
		var id: String = ORDER[index]
		var made: Dictionary = envelope(id, ["rubble", "stalagmite"] if id == "12" else [])
		var edges := PackedStringArray(["", "", "", ""])
		for side: int in range(4):
			edges[side] = str((made["sides"] as Dictionary).get(Grid.SIDES[side], {}).get("edge", ""))
		group.append({"id": id, "rect": rects[index], "floor": 0.0, "colour": Color(0.45, 0.42, 0.38),
			"dressing": made["dressing"], "pitch": 8.0, "reaches": PlaceEnvelope.side_reaches(made, REACH), "edges": edges,
			"recesses": PlaceEnvelope.recesses_of(rects[index], made), "ways": PackedInt32Array([0, 1, 2, 3])})
	var holes: Array[Rect2] = rects.duplicate()
	holes.append(TUNNEL)
	var others: Array[Rect2] = [TUNNEL]
	return {"place": "test-cavern", "preset": "cavern", "edge": "dark", "reach": REACH, "group": group, "holes": holes, "others": others,
		"under": true, "glow": {}, "unseen": true, "mist": true, "far_wall": far_wall, "seed": 7}

## The surround's holes for the cavern and the tunnel, as gather_some() makes them.
static func surround_holes() -> Array[Dictionary]:
	var holes: Array[Dictionary] = []
	var rects: Array[Rect2] = group_rects()
	for index: int in range(4):
		var made: Dictionary = envelope(ORDER[index], [])
		holes.append({"rect": rects[index], "floor": 0.0, "sky": SkyRule.UNDERGROUND, "reach": REACH, "dark": true,
			"side_reach": PlaceEnvelope.side_reaches(made, REACH), "recesses": PlaceEnvelope.recesses_of(rects[index], made)})
	holes.append({"rect": TUNNEL, "floor": 0.0, "sky": SkyRule.UNDERGROUND})
	return holes

func check_builder() -> void:
	var started: int = Time.get_ticks_usec()
	var plan: Dictionary = plan_of(true)
	var made: Dictionary = PlaceEnvelope.make(plan)
	var points: PackedVector3Array = made["points"]
	var colours: PackedColorArray = made["colours"]
	print("Envelope made in %.1f ms: %d apron triangles" % [(Time.get_ticks_usec() - started) / 1000.0, points.size() / 3])
	check(points.size() > 300, "The apron has faces: %d" % (points.size() / 3))
	var holes: Array[Rect2] = []
	holes.assign(plan["holes"])
	var group: Array[Dictionary] = []
	group.assign(plan["group"])
	var noise: FastNoiseLite = PlaceEnvelope.noise_of(plan)
	var over: int = 0
	var up: bool = true
	for i: int in range(0, points.size(), 3):
		var middle: Vector3 = (points[i] + points[i + 1] + points[i + 2]) / 3.0
		for hole: Rect2 in holes:
			if SurroundMesh.signed_distance(Vector2(middle.x, middle.z), hole) < -0.01:
				over += 1
		up = up and (points[i + 1] - points[i]).cross(points[i + 2] - points[i]).y <= 0.0
	check(over == 0, "No face of the apron lies over a room's rectangle, the tunnel's or the cavern's: %d do" % over)
	check(up, "Every face of the apron faces up")
	check(near_rooms_not_of_it(points, [TUNNEL], group) == 0, "The apron lies round the cavern's own rooms, stopping short of the tunnel's: %d points do not" % near_rooms_not_of_it(points, [TUNNEL], group))
	var brighter: int = 0
	var at_reach: int = 0
	var farthest_rim: float = 0.0
	var near_bright: bool = false
	for i: int in range(points.size()):
		var spot := Vector2(points[i].x, points[i].z)
		var where: Vector4 = PlaceEnvelope.reach_toward(plan, group, noise, spot)
		if ORDER[int(where.z)] == "12" and where.w > 0.0:
			farthest_rim = maxf(farthest_rim, where.x)
		if where.y > 0.0 and where.x >= where.y:
			at_reach += 1
			var colour: Color = colours[i]
			if colour.r > CaveLight.FADE.r + 0.001 or colour.g > CaveLight.FADE.g + 0.001 or colour.b > CaveLight.FADE.b + 0.001:
				brighter += 1
		if where.x < 1.0 and colours[i].r > 0.3:
			near_bright = true
	check(farthest_rim >= REACH * 0.8, "Past the rim the apron reaches out about its reach: %.1f" % farthest_rim)
	check(at_reach > 0 and brighter == 0, "At its reach the apron is no brighter than the unseen dark: %d of %d points are" % [brighter, at_reach])
	check(near_bright, "By the rooms the apron is the floor's colour")
	# Toward a near wall the apron runs only under the rock standing at the room's edge.
	var past_wall: int = 0
	for point: Vector3 in points:
		if point.x < -16.0 - PlaceEnvelope.WALL_WANDER - PlaceEnvelope.STEP * 3.0 and point.z > -14.0 and point.z < 14.0:
			past_wall += 1
	check(past_wall == 0, "West of the near walls no apron reaches out: %d points" % past_wall)
	# The dressing: past the rim in clumps, in the blocked mouths in heaps, never on a room, under its cap.
	var pieces: Dictionary = made["pieces"]
	var count: int = 0
	var clumps: int = 0
	var recess: int = 0
	var bad_clumps: int = 0
	var in_room: int = 0
	for batch: String in pieces:
		for piece: Array in pieces[batch]:
			count += 1
			var at: Vector3 = (piece[0] as Transform3D).origin
			var spot := Vector2(at.x, at.z)
			for hole: Rect2 in holes:
				if hole.has_point(spot):
					in_room += 1
			match str(piece[2]):
				"clump":
					clumps += 1
					var where: Vector4 = PlaceEnvelope.reach_toward(plan, group, noise, spot)
					if where.x < PlaceEnvelope.RIM - PlaceEnvelope.RIM_WANDER - 2.5 or ORDER[int(where.z)] != "12":
						bad_clumps += 1
				"recess":
					recess += 1
	check(count > 0 and count <= PlaceEnvelope.DRESSING_MOST, "The dressing is there and under its cap: %d of %d" % [count, PlaceEnvelope.DRESSING_MOST])
	check(clumps > 0 and bad_clumps == 0, "Past the rim the broken ground's clumps, none on the walkable floor nor off the rim's room: %d, %d astray" % [clumps, bad_clumps])
	check(recess > 0 and not (made["backs"] as PackedVector3Array).is_empty(), "Heaps in the blocked passage mouths, before their dark backs: %d" % recess)
	check(in_room == 0, "No piece of the dressing stands in a room: %d do" % in_room)
	# A crowded place keeps to the cap.
	var crowded: Dictionary = plan_of(true)
	for member: Dictionary in crowded["group"]:
		member["dressing"] = ["rubble", "boulder", "stalagmite"]
		member["edges"] = PackedStringArray(["rim", "rim", "rim", "rim"])
	var many: Dictionary = PlaceEnvelope.make(crowded)["pieces"]
	check((many["rock"] as Array).size() + (many["rubble"] as Array).size() + (many["pillar"] as Array).size() <= PlaceEnvelope.DRESSING_MOST,
		"A crowded place keeps to the cap")
	var node: MultiMeshInstance3D = PlaceEnvelope.batch_of("rubble", pieces["rubble"], true)
	check(node.multimesh.use_colors and node.multimesh.instance_count == (pieces["rubble"] as Array).size() and node.visibility_range_end > 0.0,
		"One batch a mesh, coloured by instance, left out far from the camera")
	node.free()
	# The mist only along the rims, the south-east room's south and east.
	var mist_sides: Array = (made["mist"] as Dictionary).get("sides", [])
	check(str(mist_sides) == str([["12", "east"], ["12", "south"]]) or str(mist_sides) == str([["12", "south"], ["12", "east"]]),
		"Mist veils only along the rims: %s" % [mist_sides])
	# The one dark overhead, high over the rooms, down into the rock past the reach.
	var canopy: PackedVector3Array = (made["canopy"] as Dictionary).get("points", PackedVector3Array())
	var highest: float = -INF
	var lowest: float = INF
	for point: Vector3 in canopy:
		highest = maxf(highest, point.y)
		lowest = minf(lowest, point.y)
	check(not canopy.is_empty() and highest >= PlaceEnvelope.CANOPY_TOP and highest <= PlaceEnvelope.CANOPY_TOP + PlaceEnvelope.CANOPY_HEAVE + 0.01
		and lowest < 0.0, "One dark over the place, %.1f over its floor, down to %.1f past the reach" % [highest, lowest])
	check_tall_canopy(plan)
	check_straight_lines(plan, made)
	check_brows()
	check(not ((made["track"] as Dictionary)["points"] as PackedVector3Array).is_empty(), "A trodden track across the floor")

func check_tall_canopy(plan: Dictionary) -> void:
	var spec := {"hand": [{"prop": "statue:dwarven_stalagmite"}]}
	var clearance_needed := RoomCeiling.monument_clearance(spec)
	spec["hand"][0]["scale"] = 2.0
	check(clearance_needed > Grid.LEVEL_HEIGHT and is_equal_approx(RoomCeiling.monument_clearance(spec),
		2.0 * clearance_needed - Grid.LEVEL_HEIGHT), "Leave headroom above the tallest scaled carving")
	var tall := plan.duplicate(true)
	var hall := Rect2(48.5, -12.5, 16.0, 24.0)
	tall["canopy_top"] = 20.0
	tall["sheltered"] = [hall]
	var made := PlaceEnvelope.make(tall)
	var clearance := INF
	var outer := INF
	var centre := -INF
	for point: Vector3 in made["canopy"]["points"]:
		var at := Vector2(point.x, point.z)
		if hall.grow(PlaceEnvelope.CANOPY_STEP).has_point(at):
			clearance = minf(clearance, point.y)
		if at == Vector2.ZERO:
			centre = point.y
		outer = minf(outer, point.y)
	check(centre == 20.0 and clearance == 20.0 and outer < 0.0,
		"The authored canopy clears the far hall and still drops into the surrounding rock")

## The user's second look (2026-10-16): "some straight line artefacts remain in the dark". What drew them, each given a
## natural edge: the canopy's fall, reckoned from the rectangles alone, met the flat top of the rock in lines parallel
## to the rooms; the apron's quads all split on one diagonal, rows of parallel diagonals in its fade; a mouth's dark
## back was a rectangle in the rock. (The walls a room keeps, raised and lit to a straight top under the black, are the
## explorer's check: check_explorer().)
func check_straight_lines(plan: Dictionary, made: Dictionary) -> void:
	var group: Array[Dictionary] = []
	group.assign(plan["group"])
	var noise: FastNoiseLite = PlaceEnvelope.noise_of(plan)
	var fall_from: float = REACH * 0.5
	var fall_to: float = REACH * (1.0 + PlaceEnvelope.WANDER) + InstanceSurround.FACE + 14.0
	# Where the canopy comes down through 6 over the floor, out of each side of the cavern: no straight line along it.
	for side: int in range(4):
		var normal: Vector2 = PlaceEnvelope.SIDE_NORMALS[side]
		var tangent := Vector2(-normal.y, normal.x)
		var crossings: Array[float] = []
		for along: float in range(-14, 15, 2):
			var out: float = 0.0
			while out < 120.0 and PlaceEnvelope.canopy_height(group, noise, tangent * float(along) + normal * (16.0 + out), 0.0, fall_from, fall_to) > 6.0:
				out += 0.5
			crossings.append(out)
		var least: float = crossings.min()
		var most: float = crossings.max()
		check(most - least >= 3.0, "The canopy comes down through 6 over the floor along no straight line past the %s side: %.1f to %.1f out" % [Grid.SIDES[side], least, most])
	check(is_equal_approx(PlaceEnvelope.canopy_height(group, noise, Vector2(-3.0, 5.0), 0.0, fall_from, fall_to), PlaceEnvelope.CANOPY_TOP),
		"and stands level over the rooms")
	# The apron's quads split on either diagonal.
	var points: PackedVector3Array = made["points"]
	var one_way: int = 0
	var other_way: int = 0
	for i: int in range(0, points.size(), 3):
		# The long side of a quad's half is its diagonal.
		var longest := Vector3.ZERO
		for k: int in range(3):
			var edge: Vector3 = points[i + (k + 1) % 3] - points[i + k]
			if Vector2(edge.x, edge.z).length() > Vector2(longest.x, longest.z).length():
				longest = edge
		if longest.x * longest.z > 0.0:
			one_way += 1
		else:
			other_way += 1
	var share: float = float(mini(one_way, other_way)) / maxf(float(one_way + other_way), 1.0)
	check(share > 0.3, "The apron's quads split on either diagonal, no rows of one: %d and %d" % [one_way, other_way])
	# A mouth's dark back: a ragged arch, its outline at many heights, none of it a straight top.
	var backs: PackedVector3Array = made["backs"]
	var tops: Dictionary[int, bool] = {}
	var highest_back: float = -INF
	for point: Vector3 in backs:
		if point.y > 1.0:
			tops[roundi(point.y * 100.0)] = true
		highest_back = maxf(highest_back, point.y)
	check(tops.size() >= PlaceEnvelope.BACK_POINTS, "The mouths' dark backs are ragged arches, not rectangles: %d heights over a unit" % tops.size())
	check(highest_back > 2.4 and highest_back < 4.2, "about a mouth's height: %.2f" % highest_back)

func check_brows() -> void:
	var plan: Dictionary = plan_of(true)
	var group: Array[Dictionary] = []
	group.assign(plan["group"])
	group[1]["kept"] = PackedInt32Array([Grid.SIDES.find("east")])
	var made: Dictionary = PlaceEnvelope.brows_of(plan, group, PlaceEnvelope.noise_of(plan))
	var points: PackedVector3Array = made["points"]
	var colours: PackedColorArray = made["colours"]
	check(str(made["sides"]) == str([["13", "east"]]), "The rock stands over the kept side alone: %s" % [made["sides"]])
	var feet: Dictionary[int, float] = {}
	var top: float = -INF
	var top_dark: bool = true
	var bright: float = 0.0
	for i: int in range(points.size()):
		var point: Vector3 = points[i]
		top = maxf(top, point.y)
		bright = maxf(bright, colours[i].r)
		if point.y > PlaceEnvelope.CANOPY_TOP:
			top_dark = top_dark and colours[i].r <= CaveLight.FADE.r + 0.01
		if point.z > -15.0 and point.z < -1.0:
			var lane: int = roundi(point.z)
			feet[lane] = minf(feet.get(lane, INF), point.y)
	var lowest: float = INF
	var highest: float = -INF
	for lane: int in feet:
		lowest = minf(lowest, feet[lane])
		highest = maxf(highest, feet[lane])
	check(lowest > 3.3 and highest < 4.5 and highest - lowest > 0.25,
		"Guard, the kept side of an unraised place stays as it was: its foot ragged over the wall's top, %.2f to %.2f" % [lowest, highest])
	check(top > PlaceEnvelope.CANOPY_TOP and top_dark and bright > CaveLight.FADE.r + 0.05,
		"Guard, the rock reaches past the canopy and ends in the fade: to %.1f, brightest %.2f" % [top, bright])
	var ends: float = INF
	for point: Vector3 in points:
		if point.z < -16.0 - 1.5 or point.z > 1.5:
			ends = minf(ends, point.y)
	check(ends < 1.0, "Guard, the kept side of an unraised place stays as it was: down past the side's ends, %.2f" % ends)

	plan["canopy_top"] = PlaceEnvelope.CANOPY_TOP + Grid.LEVEL_HEIGHT
	var high := PlaceEnvelope.brows_of(plan, group, PlaceEnvelope.noise_of(plan))
	var sides: Array = high["sides"]
	check(["10", "west"] in sides and ["11", "west"] in sides, "The raised roof continues over declared exterior walls")
	check(["10", "east"] not in sides and ["12", "east"] not in sides, "Leave the joined floor and the rim open")
	var joint_min := INF
	for point: Vector3 in high["points"]:
		if point.x < -13.0 and absf(point.z) < 0.01:
			joint_min = minf(joint_min, point.y)
	check(joint_min > 3.5 and joint_min < 4.05, "Both spans reach the joint without dropping to the floor")
	check_wall_rock()

static func raised_plan(roofs: Dictionary = {}) -> Dictionary:
	var plan: Dictionary = plan_of(true)
	plan["canopy_top"] = 20.0
	for member: Dictionary in plan["group"]:
		member["roofs"] = roofs.get(member["id"], {})
	return plan

static func rock_of(plan: Dictionary, id: String, side: String) -> Dictionary:
	var group: Array[Dictionary] = []
	group.assign(plan["group"])
	return PlaceEnvelopeShell.wall_rock(plan, group, group[ORDER.find(id)], Grid.SIDES.find(side), PlaceEnvelope.noise_of(plan))

static func along_side(point: Vector3, id: String, side: String) -> Vector2:
	var rect: Rect2 = group_rects()[ORDER.find(id)]
	var normal: Vector2 = PlaceEnvelope.SIDE_NORMALS[Grid.SIDES.find(side)]
	var off: Vector2 = Vector2(point.x, point.z) - rect.get_center() - normal * rect.size * 0.5
	return Vector2(off.dot(Vector2(-normal.y, normal.x)), off.dot(normal))

func check_wall_rock() -> void:
	var plan: Dictionary = raised_plan()
	var group: Array[Dictionary] = []
	group.assign(plan["group"])
	var mesh: Dictionary = PlaceEnvelope.brows_of(plan, group, PlaceEnvelope.noise_of(plan))
	var points: PackedVector3Array = mesh["points"]
	var colours: PackedColorArray = mesh["colours"]
	var in_front: int = 0
	var top: float = -INF
	var top_dark: bool = true
	for i: int in range(points.size()):
		var point: Vector3 = points[i]
		top = maxf(top, point.y)
		if point.y > 20.0:
			top_dark = top_dark and colours[i].r <= CaveLight.FADE.r + 0.01
		for rect: Rect2 in group_rects():
			if point.y < 4.0 and rect.grow(-0.001).has_point(Vector2(point.x, point.z)):
				in_front += 1
	check(in_front == 0, "Wall rock hides no wall: nothing below 4.0 stands in front of a wall line: %d points" % in_front)
	check(top > 20.0 and top_dark, "Guard, the wall rock reaches past the canopy and ends in the fade: %.1f" % top)
	for wall: Array in [["10", "west"], ["10", "north"], ["13", "north"], ["13", "east"], ["11", "west"], ["11", "south"]]:
		check_wall_side(plan, str(wall[0]), str(wall[1]))
	for corner: Array in [["10", "west", "north", Vector2(-16.0, -16.0)], ["13", "north", "east", Vector2(16.0, -16.0)], ["11", "west", "south", Vector2(-16.0, 16.0)]]:
		var joint: Vector2 = corner[3]
		var first: PackedVector3Array = corner_edge(plan, str(corner[0]), str(corner[1]), str(corner[2]), joint)
		var second: PackedVector3Array = corner_edge(plan, str(corner[0]), str(corner[2]), str(corner[1]), joint)
		var gap: float = maxf(widest_gap(first, second), widest_gap(second, first))
		check(first.size() >= 6 and gap <= 0.05, "Perpendicular walls share their corner edge, no notch: %s of %s, gap %.3f" % [corner[1], corner[0], gap])
	for end: Array in [["13", "east", 1.0], ["11", "south", -1.0]]:
		var way: float = end[2]
		check_free_end(plan, str(end[0]), str(end[1]), way)
	check_open_span()

func check_wall_side(plan: Dictionary, id: String, side: String) -> void:
	var rock: Dictionary = rock_of(plan, id, side)
	var points: PackedVector3Array = rock["points"]
	var normals: PackedVector3Array = rock["normals"]
	var feet: Dictionary[int, float] = {}
	var lowest_y: float = INF
	var highest_y: float = -INF
	var astray: int = 0
	for i: int in range(0, points.size(), 3):
		var cross: Vector3 = (points[i + 1] - points[i]).cross(points[i + 2] - points[i])
		for k: int in range(3):
			var at: Vector2 = along_side(points[i + k], id, side)
			if absf(at.x) < 5.5:
				var lane: int = roundi(at.x)
				feet[lane] = minf(TypedRead.num(feet, lane, INF), points[i + k].y)
			lowest_y = minf(lowest_y, normals[i + k].y)
			highest_y = maxf(highest_y, normals[i + k].y)
			if (-cross.normalized()).dot(normals[i + k]) <= 0.3:
				astray += 1
	var highest_foot: float = -INF
	for lane: int in feet:
		highest_foot = maxf(highest_foot, feet[lane])
	check(highest_foot < 4.05, "The wall rock's foot stays under the lowest wall top: %s %s, %.2f" % [id, side, highest_foot])
	check(astray == 0 and highest_y - lowest_y > 0.08,
		"Its normals follow its face, for the lamps: %s %s, %d astray, pitch %.2f to %.2f" % [id, side, astray, lowest_y, highest_y])

static func corner_edge(plan: Dictionary, id: String, side: String, other: String, joint: Vector2) -> PackedVector3Array:
	var normal: Vector2 = PlaceEnvelope.SIDE_NORMALS[Grid.SIDES.find(side)]
	var beside: Vector2 = PlaceEnvelope.SIDE_NORMALS[Grid.SIDES.find(other)]
	var found := PackedVector3Array()
	for point: Vector3 in rock_of(plan, id, side)["points"]:
		var off: Vector2 = Vector2(point.x, point.z) - joint
		if absf(off.dot(normal) - off.dot(beside)) < 0.02 and off.dot(normal) > -2.0 and off.dot(normal) < 3.0:
			found.append(point)
	return found

static func widest_gap(from: PackedVector3Array, to: PackedVector3Array) -> float:
	var widest: float = 0.0 if not to.is_empty() else INF
	for point: Vector3 in from:
		var least: float = INF
		for other: Vector3 in to:
			least = minf(least, point.distance_to(other))
		widest = maxf(widest, least)
	return widest

func check_free_end(plan: Dictionary, id: String, side: String, way: float) -> void:
	var hung: int = 0
	var back: float = 0.0
	for point: Vector3 in rock_of(plan, id, side)["points"]:
		var at: Vector2 = along_side(point, id, side)
		if at.x * way > 8.01:
			back = maxf(back, at.y)
			if point.y < 4.05:
				hung += 1
	check(hung == 0 and back >= 2.0, "Past a free end the rock turns back, never down before the opening: %s %s, %d low, %.1f back" % [id, side, hung, back])

func check_open_span() -> void:
	var plan: Dictionary = raised_plan({"10": {Grid.SIDES.find("north"): 10.4}})
	var group: Array[Dictionary] = []
	group.assign(plan["group"])
	var low: int = 0
	var head: int = 0
	for point: Vector3 in PlaceEnvelope.brows_of(plan, group, PlaceEnvelope.noise_of(plan))["points"]:
		if point.x > -15.9 and point.x < -0.1 and point.z < -15.9:
			head += 1
			if point.y < 10.399:
				low += 1
	check(head > 0 and low == 0, "Over an open way out of the place the rock starts above that room's roof: %d of %d points under it" % [low, head])
	var jamb: int = 0
	for point: Vector3 in rock_of(plan, "13", "north")["points"]:
		if absf(point.x) < 0.01 and point.y < 10.0 and point.z < -17.5:
			jamb += 1
	check(jamb > 0, "and the wall beside it has a jamb of some depth")
	var head_rock: PackedVector3Array = rock_of(plan, "10", "north")["points"]
	var closed: Dictionary[int, bool] = {}
	for point: Vector3 in head_rock:
		if point.z < -17.5 and absf(point.y - 10.4) < 0.001:
			closed[roundi(point.x)] = true
	check(closed.size() >= 15, "The rock over an open way reaches back down to the roof, no slit between them: %d places" % closed.size())

## The surround round the cavern: its near walls' rock at the rooms' edge, curved and broken, its rim's sunk under
## the apron to the reach, rock past it; none over a room.
func check_surround() -> void:
	var holes: Array[Dictionary] = surround_holes()
	var look: Dictionary = {"rock": InstanceSurround.ROCK_EARTH, "grounds": [Color.GRAY]}
	var field := SurroundField.new(holes, look, 5)
	# The west wall of the north-west and south-west rooms (x = -16): rock a unit out, its face wandering.
	var low_near: int = 0
	var faces := PackedFloat32Array()
	var mouths: Array[PackedVector2Array] = []
	mouths.assign(holes[0]["recesses"])
	for step: int in range(-28, 29):
		var y: float = float(step) * 0.5
		var in_mouth: bool = false
		for mouth: PackedVector2Array in mouths:
			in_mouth = in_mouth or absf(y - mouth[0].y) < PlaceEnvelope.RECESS_HALF + 0.5
		field.sample(Vector2(-17.0, y))
		# Beside the tunnel's room (a room of no place) the rock is that room's, as ever (InstanceSurround.BLEND).
		if not in_mouth and y > -16.0 + 2.5 and field.s_height < 1.0:
			low_near += 1
		# Where the face crosses the walls' height, scanning out from the room.
		var crossing: float = 8.0
		for k: int in range(0, 80):
			var out: float = -2.0 + k * 0.1
			field.sample(Vector2(-16.0 - out, y))
			if field.s_height >= 2.0:
				crossing = out
				break
		faces.append(crossing)
	check(low_near == 0, "Along the near west wall the rock stands a unit from the room's edge: %d low points" % low_near)
	var straight: int = 0
	for start: int in range(0, faces.size() - 12):
		var least: float = INF
		var most: float = -INF
		for k: int in range(start, start + 13):
			least = minf(least, faces[k])
			most = maxf(most, faces[k])
		if most - least < 0.1:
			straight += 1
	check(straight == 0, "and it never runs straight for six units: %d straight runs; face %s" % [straight, faces])
	# The blocked passage mouths: the face set back in them.
	var mouth: PackedVector2Array = mouths[0] if not mouths.is_empty() else PackedVector2Array([Vector2(-16, 0), Vector2(-1, 0)])
	field.sample(mouth[0] + mouth[1] * 1.0)
	check(field.s_height < 1.0, "In a blocked passage mouth the rock stands back: %.2f a unit in" % field.s_height)
	# South of the south-east room's rim: sunk under the apron; past the reach, rock.
	field.sample(Vector2(8.0, 16.0 + 12.0))
	check(field.s_height < 0.0, "Past the south-east rim the rock lies under the floor: %.2f" % field.s_height)
	field.sample(Vector2(8.0, 16.0 + REACH * (1.0 + InstanceSurround.ENVELOPE_WANDER) + InstanceSurround.FACE + 10.0))
	check(field.s_height >= InstanceSurround.ROCK_EDGE - InstanceSurround.ROCK_ROUGH, "and past its reach it stands: %.2f" % field.s_height)
	var made: Dictionary = SurroundMesh.make(holes, look, 5)
	var rock: ArrayMesh = SurroundMesh.mesh_of(made["rock_arrays"])
	var rects: Array = group_rects()
	rects.append(TUNNEL)
	check(rock != null and faces_over(rock.get_faces(), rects) == 0, "and no rock over a room")
	# A room not of a place: the surround as ever (a plain hole's face a step out).
	var plain := SurroundField.new([{"rect": TUNNEL, "floor": 0.0, "sky": SkyRule.UNDERGROUND}] as Array[Dictionary], look, 5)
	plain.sample(Vector2(-8.0, -32.0 - InstanceSurround.FACE - 6.0))
	check(plain.s_height >= InstanceSurround.ROCK_EDGE - InstanceSurround.ROCK_ROUGH, "A room of no place keeps its rock: %.2f" % plain.s_height)

## How many apron points lie within the blend of a room not of the place (less a lattice step), or nearer it than the
## place's rooms.
static func near_rooms_not_of_it(points: PackedVector3Array, others: Array, group: Array[Dictionary]) -> int:
	var near: int = 0
	for point: Vector3 in points:
		var at := Vector2(point.x, point.z)
		for rect: Rect2 in others:
			var out: float = SurroundMesh.signed_distance(at, rect)
			if out < PlaceEnvelope.BLEND - PlaceEnvelope.STEP or out < PlaceEnvelope.nearest(group, at).x - PlaceEnvelope.STEP * 1.5:
				near += 1
				break
	return near

## How many drawn pieces (meshes, batches) stand in a wall group of a room's side.
static func wall_pieces(view: MapRoomView, side: int) -> int:
	if side >= view.wall_groups.size():
		return -1
	return view.wall_groups[side].find_children("*", "GeometryInstance3D", true, false).size()

static func faces_over(faces: PackedVector3Array, rects: Array) -> int:
	var over: int = 0
	for i: int in range(0, faces.size(), 3):
		var middle: Vector3 = (faces[i] + faces[i + 1] + faces[i + 2]) / 3.0
		for rect: Rect2 in rects:
			if SurroundMesh.signed_distance(Vector2(middle.x, middle.z), rect) < -0.01:
				over += 1
	return over

func check_schema() -> void:
	var good: Dictionary = envelope("12", ["rubble"], {"color": "b8381c", "strength": 1.0, "at": "southeast"})
	check(OverlaySchema.valid_value("envelope", good), "A cavern's envelope with rubble and a glow is valid")
	check(OverlaySchema.patch_error({"envelope": good}).is_empty(), "The field is in the room schema: %s" % OverlaySchema.patch_error({"envelope": good}))
	for part: String in ["place", "preset", "reach", "edge", "dressing", "glow", "origin", "evidence", "far"]:
		var bad: Dictionary = good.duplicate(true)
		match part:
			"place": bad["place"] = ""
			"preset": bad["preset"] = "custom"
			"reach": bad["reach"] = 500.0
			"edge": bad["edge"] = "sky"
			"dressing": bad["dressing"] = ["dragon"]
			"glow": bad["glow"] = {"color": "red"}
			"origin": bad["origin"] = "seeded"
			"evidence": bad.erase("evidence")
			"far": bad["far"] = 1
		check(not OverlaySchema.valid_value("envelope", bad), "An envelope with a bad %s is refused" % part)
	var sided: Dictionary = envelope("13", [])
	check(OverlaySchema.valid_value("envelope", sided), "An envelope with its sides (a wall with recesses, a boulder door) is valid")
	for bad_side: Dictionary in [{"edge": "cliff"}, {"edge": "wall", "recesses": 9.0}, {"edge": "wall", "recesses": 1.5},
			{"edge": "wall", "door": "gate"}, {"edge": "rim", "far": 1}]:
		var broken: Dictionary = sided.duplicate(true)
		broken["sides"]["north"] = bad_side
		check(not OverlaySchema.valid_value("envelope", broken), "A side %s is refused" % [bad_side])
	var wrong_side: Dictionary = sided.duplicate(true)
	wrong_side["sides"]["up"] = {"edge": "wall"}
	check(not OverlaySchema.valid_value("envelope", wrong_side), "and a side that is no compass side")
	check(MapOverlay.DEFAULTS.find(OverlaySchema.PLACES_ENVELOPES_LAYER) > MapOverlay.DEFAULTS.find(OverlaySchema.READINGS_CEILINGS_LAYER)
		and MapOverlay.DEFAULTS.find(OverlaySchema.PLACES_ENVELOPES_LAYER) < MapOverlay.DEFAULTS.find(MapOverlay.READINGS),
		"The envelopes' layer is shipped over the ceilings and under the hand's readings")
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(OverlaySchema.PLACES_ENVELOPES_LAYER))
	var bad_rooms: int = 0
	var rooms: Dictionary = (raw as Dictionary).get("rooms", {}) if raw is Dictionary else {}
	for key: Variant in rooms:
		if not OverlaySchema.valid_value("envelope", rooms[key].get("envelope")) or str(rooms[key].get("note", "")).is_empty():
			bad_rooms += 1
	# The chosen places: the prototype's four rooms and Gabil Felak's nine (FEAT.285, 2026-12-01).
	check(rooms.size() == 13 and bad_rooms == 0, "The shipped layer holds the chosen places' 13 rooms, valid, each with its note: %d, %d bad" % [rooms.size(), bad_rooms])

func settle_scene() -> void:
	await await_frames_until(func() -> bool: return app.window.drawn_whole() and not app.window.surround.building)
	for frame: int in range(5):
		await process_frame
	app.window.place_envelope.finish()
	app.window.surround.finish()

func lights_in(node: Node) -> int:
	var count: int = 0
	for child: Node in node.find_children("*", "Light3D", true, false):
		count += 1
	return count

func open_app() -> void:
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app

func check_explorer() -> void:
	var xml_path: String = "user://place-envelope-test-%d.xml" % OS.get_process_id()
	var overlay_path: String = "user://place-envelope-test-%d.json" % OS.get_process_id()
	scratch.append_array([xml_path, overlay_path])
	SeedMaps.write(xml_path, made_up_map())
	check(AtomicFile.write_text(overlay_path, OverlayIO.layout(made_up_overlay())) == OK, "The made-up overlay is written")
	open_app()
	var baked_folder: String = BakedFixture.folder_for("place_envelope")
	check_eq(BakedFixture.bake(xml_path, overlay_path, baked_folder), "", "the made-up map is baked for the game to load")
	await BakedFixture.within(baked_folder, explore.bind(xml_path, overlay_path))

static func hall_map() -> String:
	var rooms: PackedStringArray = []
	rooms.append(LocalSpaces.room_xml("10", "", "Great Hall", Vector3i(50, 51, 0), "CITY", {"north": "20"}) \
		+ "exit east\n  to 14\n  exitflag DOOR\n")
	rooms.append(LocalSpaces.room_xml("20", "", "Stair Foot", Vector3i(50, 52, 0), "CITY", {"south": "10", "up": "22"}))
	rooms.append(LocalSpaces.room_xml("22", "", "Stair Head", Vector3i(50, 52, 1), "CITY", {"down": "20"}))
	rooms.append(LocalSpaces.room_xml("14", "", "Gate Room", Vector3i(51, 51, 0), "CITY", {}) \
		+ "exit west\n  to 10\n  exitflag DOOR\n")
	return SeedMaps.join(rooms)

func check_gathered_roofs() -> void:
	var xml_path: String = "user://place-roofs-test-%d.xml" % OS.get_process_id()
	var overlay_path: String = "user://place-roofs-test-%d.json" % OS.get_process_id()
	scratch.append_array([xml_path, overlay_path])
	SeedMaps.write(xml_path, hall_map())
	var wall: Dictionary = {"edge": "wall", "origin": "hand", "evidence": "made up"}
	var rooms: Dictionary = {
		"10": {"envelope": {"place": "test-hall", "preset": "cavern", "reach": REACH, "edge": "dark", "dressing": [],
			"sides": {"north": wall, "east": wall}, "origin": "hand", "evidence": "made up"}, "ceiling_unseen": true, "ceiling_rise": 20.0},
	}
	check(AtomicFile.write_text(overlay_path, OverlayIO.layout(SpaceFixture.file({}, rooms))) == OK, "The hall's overlay is written")
	var baked_folder: String = BakedFixture.folder_for("place_roofs")
	check_eq(BakedFixture.bake(xml_path, overlay_path, baked_folder), "", "the hall is baked")
	await BakedFixture.within(baked_folder, gathered_roofs.bind(xml_path, overlay_path))

func gathered_roofs(xml_path: String, overlay_path: String) -> void:
	open_app()
	app.startup_watch.begin_load(xml_path, overlay_path)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the hall's load"):
		return
	var catalogue: MapCatalogue = app.catalogue
	var window: MapWindow = app.window
	var overlay: MapOverlay = window.overlay
	var plans: Dictionary[String, Dictionary] = PlaceEnvelope.gather(catalogue, overlay, PlaceEnvelope.entries_of(catalogue, overlay),
		catalogue.layout.frame_of("10"), Vector3i.ZERO, -1, 1)
	for probe: String in ["10", "20", "22", "14"]:
		print("PROBE room %s frame %s drawn %s rect %s storey %s" % [probe, catalogue.layout.frame_of(probe), catalogue.drawn(probe), catalogue.layout.rect_of(probe), catalogue.layout.storey_of(probe)])
		for side: int in range(4):
			var edge: EdgeWay = BakedEdges.of(catalogue).record_at(probe, side) if BakedEdges.of(catalogue) != null else null
			print("PROBE   %s shown %s closure %s edge %s beside %s" % [Grid.SIDES[side], KnownWays.shown(catalogue, probe, Grid.SIDES[side], DiscoveryPolicy.of(catalogue)),
				KnownExits.closure_on(catalogue, probe, side), "null" if edge == null else str(edge.kind), catalogue.layout.beside(probe, side)])
	for place: String in plans:
		for member: Dictionary in plans[place]["group"]:
			print("PROBE plan %s %s edges %s ways %s kept %s roofs %s" % [place, member["id"], member["edges"], member["ways"], member["kept"], member["roofs"]])
	var roofs: Dictionary = {}
	for place: String in plans:
		for member: Dictionary in plans[place]["group"]:
			if str(member["id"]) == "10":
				roofs = member["roofs"]
	var north: int = Grid.SIDES.find("north")
	check(TypedRead.num(roofs, north) > Grid.LEVEL_HEIGHT + 3.5,
		"An open way's rock starts above the whole stair over it, not the room beside alone: %s" % [roofs])
	check(not roofs.has(Grid.SIDES.find("east")), "and a way with a door keeps its rock over the door: %s" % [roofs])
	app.queue_free()
	await process_frame

func check_queued_work(window: MapWindow) -> void:
	var envelope_node: PlaceEnvelope = window.place_envelope
	await await_frames_until(func() -> bool: return not window.hooks_building())
	check(not window.hooks_building(), "With every envelope taken up the window's hooks build nothing")
	envelope_node.threaded = true
	envelope_node.rebuild()
	check(envelope_node.made.is_empty() and envelope_node.building(), "An envelope being made is work not done")
	check(window.hooks_building() and window.building(), "and the window counts it")
	envelope_node.finish()
	check(envelope_node.made.size() == 1 and not envelope_node.building(), "Taken up, it is done")
	var frame: StringName = window.active_frame
	envelope_node.rebuild()
	window.active_frame = MapLayout.WORLD
	envelope_node.rebuild()
	check(envelope_node.plans.is_empty() and not envelope_node.building(), "Work for a window left behind does not count")
	window.active_frame = frame
	envelope_node.threaded = false
	envelope_node.rebuild()
	check(envelope_node.made.size() == 1 and not envelope_node.building(), "Made at once, it leaves no work")

func explore(xml_path: String, overlay_path: String) -> void:
	app.startup_watch.begin_load(xml_path, overlay_path)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	if app.catalogue == null:
		check(false, "The explorer loads the made-up map")
		return
	var window: MapWindow = app.window
	var envelope_node: PlaceEnvelope = window.place_envelope
	envelope_node.threaded = false
	check(envelope_node.get_parent() == window, "The envelope is the window's, beside the surround")
	var lights_before: int = app.get_tree().get_node_count_in_group(RenderLayers.LAMP_GROUP)
	app.navigator.request_room("10", true)
	await settle_scene()
	check(window.active_frame == &"inst:cave", "In the cavern the window draws the instance: %s" % window.active_frame)
	var view: MapRoomView = window.views.get("10", null)
	check(view != null and view.wide_sides.size() == 4, "The north-west room is built")
	if view != null and view.wide_sides.size() == 4:
		check(view.wide_sides[Grid.SIDES.find("east")] and view.wide_sides[Grid.SIDES.find("south")],
			"Its sides to the rooms of the cavern open wide: %s" % [view.wide_sides])
		check(not view.wide_sides[Grid.SIDES.find("north")], "and the side toward the tunnel stays walled: %s" % [view.wide_sides])
	var tunnel: MapRoomView = window.views.get("20", null)
	check(tunnel != null and not tunnel.wide_sides[Grid.SIDES.find("south")], "The tunnel's side toward the cavern stays as it was")
	for id: String in CAVERN:
		var room: MapRoomView = window.views.get(id, null)
		check(room != null, "The cavern's room %s is built" % id)
		if room == null:
			continue
		for side: int in range(4):
			var pieces: int = wall_pieces(room, side)
			if id == "10" and Grid.SIDES[side] == "north":
				var today: Dictionary = MapPresentation.boundary(app.catalogue, app.overlay, id, side)
				check(room.open_sides[side] and room.boundary_styles[side] == str(today["kind"]),
					"%s's side to the tunnel is as it was: %s, today's %s" % [id, room.boundary_styles[side], today["kind"]])
			elif id == "13" and Grid.SIDES[side] == "east":
				check(room.boundary_styles[side] == "rock" and room.mouth_sides[side] and "east" in room.doors,
					"13's east door is a mouth in the rock (its boulder is WayObject's, from the bake's row): %s, mouth %s, doors %s" % [room.boundary_styles[side], room.mouth_sides[side], room.doors])
				check(MapPresentation.visible_exit(app.catalogue.exits_of("13").get("east", {})), "and the way east is still an exit")
				var wall_top: float = -INF
				for piece: Node in room.wall_groups[side].find_children("*", "MeshInstance3D", true, false):
					var shape := piece as MeshInstance3D
					if shape.mesh != null and shape.name != "DoorLeaf" and not shape.name.begins_with("DoorShoulder"):
						wall_top = maxf(wall_top, (room.global_transform.affine_inverse() * shape.global_transform * shape.mesh.get_aabb()).end.y)
				check(wall_top < 5.0, "13's kept walls stand at their own height, not raised to the unseen top: %.2f" % wall_top)
			else:
				check(pieces == 0 and room.boundary_styles[side] == "none", "%s's %s side stands open, no wall: %d pieces, %s" % [id, Grid.SIDES[side], pieces, room.boundary_styles[side]])
	var back_cave: MapRoomView = window.views.get("14", null)
	if back_cave != null:
		var west: int = Grid.SIDES.find("west")
		check(back_cave.mouth_sides[west] and back_cave.boundary_styles[west] == "rock", "The Back Cave's copy of the side agrees: %s" % back_cave.boundary_styles[west])
		check(not KitFace.of(app.catalogue, app.overlay, "14", Grid.SIDES.find("north")).is_empty(), "and a room of no place keeps its walls")
	var corner: MapRoomView = window.views.get("11", null)
	if corner != null:
		var outline: Dictionary = RoomCeiling.outline_of(app.catalogue, app.overlay, "11", corner.boundary_styles)
		check(not (outline.get("sides", []) as Array).has(RoomCeiling.MOUTH) and bool(outline.get("unseen", false)),
			"The south-west room's ceiling is unseen and has no mouth on its open sides: %s" % [outline.get("sides", [])])
	window.roofing.set_ceilings(true)
	envelope_node.process_frame_work()
	for id: String in CAVERN:
		var room: MapRoomView = window.views.get(id, null)
		if room == null or room.ceiling == null:
			check(false, "The cavern's room %s has its ceiling node" % id)
			continue
		check(room.ceiling.mesh == null and room.ceiling.get_node_or_null(RoomCeiling.VEIL) == null,
			"No unseen sheet nor veil over %s: the place's dark stands there" % id)
	var tunnel_view: MapRoomView = window.views.get("20", null)
	check(tunnel_view != null and tunnel_view.ceiling != null and tunnel_view.ceiling.mesh != null, "The tunnel keeps its own ceiling")
	check(envelope_node.canopies.size() == 1 and envelope_node.canopies.values()[0].visible, "The place's one dark stands with the ceilings")
	check(envelope_node.brows.size() == 1 and envelope_node.brows.values()[0].visible
		and str(envelope_node.brows.values()[0].get_meta("sides", [])) == str([["13", "east"]]),
		"Rock over the wall 13 keeps east (its door), with the ceilings: %s" % [envelope_node.brows.values()[0].get_meta("sides", []) if envelope_node.brows.size() == 1 else []])
	window.roofing.set_ceilings(false)
	envelope_node.process_frame_work()
	check(envelope_node.canopies.size() == 1 and not envelope_node.canopies.values()[0].visible, "and goes with them (the orbit camera's view)")
	check(envelope_node.brows.size() == 1 and not envelope_node.brows.values()[0].visible, "the rock over the kept wall too")
	check(envelope_node.mists.size() == 1, "The place's mist veils stand")
	if envelope_node.mists.size() == 1:
		var veils: MeshInstance3D = envelope_node.mists.values()[0]
		var drawn: Array = veils.get_meta("sides", [])
		var rims: int = 0
		for entry: Array in drawn:
			if str(entry[0]) == "12" and str(entry[1]) in ["south", "east"]:
				rims += 1
		check(drawn.size() == 2 and rims == 2, "along the south-east room's rims alone: %s" % [drawn])
	check(envelope_node.tracks.size() == 1, "A trodden track across the cavern's floor")
	if tunnel != null:
		var south: int = Grid.SIDES.find("south")
		check(tunnel.open_sides[south] and tunnel.boundary_styles[south] == str(MapPresentation.boundary(app.catalogue, app.overlay, "20", south)["kind"]),
			"The tunnel's side toward the cavern is as it was: %s" % tunnel.boundary_styles[south])
		check(not KitFace.of(app.catalogue, app.overlay, "20", Grid.SIDES.find("north")).is_empty()
			and not KitFace.of(app.catalogue, app.overlay, "20", Grid.SIDES.find("east")).is_empty(),
			"and its sides with no way out stand walled (the bake's decision)")
	check(envelope_node.plans.size() == 1, "One place drawn: %s" % [envelope_node.plans.keys()])
	var plan: Dictionary = envelope_node.plans.values()[0] if envelope_node.plans.size() == 1 else {}
	var ids: Array = (plan.get("group", []) as Array).map(func(member: Dictionary) -> String: return str(member["id"]))
	ids.sort()
	check(str(ids) == str(CAVERN), "with the four rooms of the cavern: %s" % [ids])
	check(envelope_node.aprons.size() == 1 and envelope_node.aprons.values()[0].mesh != null, "Its apron stands")
	var apron: MeshInstance3D = envelope_node.aprons.values()[0] if envelope_node.aprons.size() == 1 else null
	if apron != null:
		var material := apron.material_override as StandardMaterial3D
		check(material != null and material.vertex_color_use_as_albedo and material.vertex_color_is_srgb,
			"in its vertices' colour, sRGB")
		check(apron.layers == RenderLayers.ROCK_LAYER, "on the rock's layer, as the rooms under rock")
		var faces: PackedVector3Array = apron.mesh.get_faces()
		var rects: Array = []
		for id: String in ["21", "20", "10", "11", "12", "13"]:
			rects.append(SurroundMesh.window_rect(app.layout.rect_of(id), window.origin))
		check(faces_over(faces, rects) == 0, "No face of it over a room: %d" % faces_over(faces, rects))
		var tunnel_rects: Array = [SurroundMesh.window_rect(app.layout.rect_of("20"), window.origin),
			SurroundMesh.window_rect(app.layout.rect_of("21"), window.origin)]
		var own_group: Array[Dictionary] = []
		own_group.assign(plan.get("group", []))
		var near: int = near_rooms_not_of_it(faces, tunnel_rects, own_group)
		check(near == 0, "and none round the tunnel's rooms past the blend: %d points" % near)
	check(lights_in(envelope_node) <= 1 and envelope_node.glows.size() == 1, "At most one light, the glow: %d" % lights_in(envelope_node))
	var lights_after: int = app.get_tree().get_node_count_in_group(RenderLayers.LAMP_GROUP)
	print("Lamps before the cavern %d, in it %d; dressing %d pieces" % [lights_before, lights_after, envelope_node.piece_count()])
	check(envelope_node.piece_count() > 0 and envelope_node.piece_count() <= PlaceEnvelope.DRESSING_MOST,
		"The dressing under its cap: %d" % envelope_node.piece_count())
	var surround: InstanceSurround = window.surround
	var south_east: Vector3 = window.center("12")
	var sunk: float = surround.height_at(Vector2(south_east.x + 12.0, south_east.z + 8.0 + 14.0)) - south_east.y
	check(sunk < 0.0, "The surround's rock lies sunk within the reach south-east of the cavern, past its rim: %.2f" % sunk)
	check(surround.height_at(Vector2(south_east.x + 8.0 + REACH * 1.3 + 16.0, south_east.z)) - south_east.y
		>= InstanceSurround.ROCK_EDGE - InstanceSurround.ROCK_ROUGH, "and stands past it")
	var hall_floor: float = window.center("10").y
	check(surround.height_at(Vector2(window.center("20").x - 40.0, window.center("20").z - 40.0)) - hall_floor > -100.0,
		"The surround stands round the tunnel too")
	await check_queued_work(window)
	DiscoveryPolicy.of(app.catalogue).configure(app.catalogue, {}, true)
	for id: String in ["2", "21", "20", "10"]:
		DiscoveryPolicy.of(app.catalogue).visit(id)
	check(not app.catalogue.drawn("11") and not app.catalogue.drawn("13"), "The other rooms of the cavern are not drawn")
	envelope_node.process_frame_work()
	envelope_node.finish()
	plan = envelope_node.plans.values()[0] if envelope_node.plans.size() == 1 else {}
	ids = (plan.get("group", []) as Array).map(func(member: Dictionary) -> String: return str(member["id"]))
	check(str(ids) == str(["10"]), "With Discovery mode on the envelope is the entered room's alone: %s" % [ids])
	var hole_count: int = (plan.get("holes", []) as Array).size()
	check(hole_count == 3, "with holes for the drawn rooms only (the cavern's room and the tunnel's two): %d" % hole_count)
	if view != null and is_instance_valid(view):
		var facts := ShellFacts.new()
		facts.id = view.id
		facts.indoor = view.indoor
		facts.sky = view.sky
		var toward: Dictionary = {"opening": true, "kind": "rock"}
		facts.open_to_envelope(app.catalogue, app.overlay, ["13"], toward)
		check(str(toward["kind"]) == "rock" and not toward.has("envelope"), "The side toward a room not entered keeps its wall: %s" % [toward])
		check(not facts.open_wide(app.catalogue, app.overlay, {"opening": true}, ["11"])
			and not facts.open_wide(app.catalogue, app.overlay, {"opening": true}, ["13"]),
			"Its sides toward the rooms not entered stay walled")
	DiscoveryPolicy.of(app.catalogue).visit("13")
	envelope_node.process_frame_work()
	envelope_node.finish()
	plan = envelope_node.plans.values()[0] if envelope_node.plans.size() == 1 else {}
	ids = (plan.get("group", []) as Array).map(func(member: Dictionary) -> String: return str(member["id"]))
	ids.sort()
	check(str(ids) == str(["10", "13"]), "Entering the next room builds the envelope again with it: %s" % [ids])
	if view != null and is_instance_valid(view):
		var facts := ShellFacts.new()
		facts.id = view.id
		facts.indoor = view.indoor
		facts.sky = view.sky
		check(facts.open_wide(app.catalogue, app.overlay, {"opening": true}, ["13"]), "and opens the side to it")
		var joined: Dictionary = {"opening": true, "kind": "rock"}
		facts.open_to_envelope(app.catalogue, app.overlay, ["13"], joined)
		check(str(joined["kind"]) == "none" and str(joined.get("envelope", "")) == "joined", "as one floor: %s" % [joined])
	DiscoveryPolicy.of(app.catalogue).configure(app.catalogue, {}, false)
	app.navigator.request_room("2", true)
	await settle_scene()
	check(window.active_frame == MapLayout.WORLD and envelope_node.plans.is_empty(), "Back in the field no envelope stands")
	app.queue_free()
	await process_frame
