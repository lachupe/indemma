# tier: fast
extends "res://tests/test_support.gd"

const Shore = preload("res://src/runtime/world/frame_shore.gd")

func _initialize() -> void: call_deferred("run")

func river(kind: int, rise: int = 20) -> FrameLandFile:
	var file := FrameLandFile.new()
	var body := {"id": 1, "level": 0.0, "storey": 0, "kind": "river"}
	var entry := {"west": 0, "north": 0, "wide": 8, "deep": 8, "offset": 0, "count": 256, "bodies": [body]}
	file.header = {"per": 2, "frames": {"river": entry}}
	file.body.resize(6 * 256)
	for k: int in 256:
		var wet := k % 16 < (8 if k < 128 else 9)
		file.body.encode_s16(k * 2, -150 if wet else rise)
		file.body[2 * 256 + k] = FrameLand.WATER if wet else kind
		file.body[4 * 256 + k] = 1 if wet else 0
	return file

func run() -> void:
	var land := river(FrameLand.OPEN)
	check(is_equal_approx(land.bed_at(&"river", Vector2(3.2, -0.5)), -1.5), "The footing samples the same cell as the river")
	check(is_nan(land.bed_at(&"river", Vector2(-4, 0))), "Missing ground has no height")
	var piers := RoomPlinths.river_piers(6.1)
	var solid := GpuReadback.triangles(piers.mesh)
	check(piers.mesh.get_aabb().position.y < -6.1, "The occupied plot stands on submerged piers")
	for dir: Vector3 in [Vector3.RIGHT, Vector3.BACK]:
		var start := Vector3.DOWN * 3.2
		check(solid.intersect_segment(start - dir * 9, start + dir * 9).is_empty(), "The river stays open under the building")
	piers.free()
	var origin := Vector3i(4, -4, 0)
	var bend := Vector3(-8.0, 0.0, -8.0)
	var made := FrameLand.make(river(FrameLand.OPEN), &"river", origin, [Color.GRAY], 0)
	var moving := {"bodies": [{"id": 1, "kind": "river", "current": [-1, 0]}]}
	var params := FrameLand.body_look(moving, 1, made["map_origin"])
	check_eq(params["map_origin"], Vector2(64, 64), "Ripple phase is fixed in frame coordinates")
	check_eq(params["flow_north"], Vector4(-1, 0, -1, 0), "The stated current applies along the river")
	check_eq(params["flow_south"], params["flow_north"], "The same current runs along both edges")
	check(TypedRead.num(params, "foam_gain") > 0.0, "A stated river current enables surface foam")
	var reaches: Dictionary[Rect2, Vector2] = {Rect2(-16, 0, 16, 16): Vector2(1.8, 1.0), Rect2(0, 0, 32, 16): Vector2(0.7, 0.0)}
	check_eq(FrameLand.current_at(Vector2(-8, 8), reaches), Vector2(1.8, 1.0), "Rapid vertices carry speed and whitewater")
	check_eq(FrameLand.current_at(Vector2(24, 8), reaches), Vector2(0.7, 0.0), "A long quiet reach keeps its own speed")
	check_eq(FrameLand.current_at(Vector2(-24, 8), reaches), Vector2(1.8, 1.0), "Current continues past the channel end")
	moving["bodies"][0]["kind"] = "lake"
	check(not FrameLand.body_look(moving, 1, Vector2.ZERO).has("flow_north"), "Still bodies never inherit river flow")
	var bed: PackedVector3Array = made["ground"][0]
	var surface: PackedVector3Array = made["water"][1][0]
	var shared := false
	for point: Vector3 in surface:
		if point.x > bend.x and point.z < bend.z and point.distance_to(bend) < 4.0:
			shared = bed.has(point)
	check(shared, "The river and bank meet along the same rounded diagonal bend")
	check(not surface.has(bend), "Water does not double back to the original square corner")
	check(bed.has(Vector3(-12, -1.5, -12)), "The wet sample keeps its depth")
	for fixture: FrameLandFile in [river(FrameLand.ROOM), river(FrameLand.ROCK), river(FrameLand.OPEN, 550)]:
		var hard := FrameLand.make(fixture, &"river", origin, [Color.GRAY], 0)
		var water: PackedVector3Array = hard["water"][1][0]
		check(water.has(bend), "A quay, rock or bluff retains its straight edge")
	var lifted := FrameLand.make(river(FrameLand.OPEN), &"river", Vector3i(4, -4, 1), [Color.GRAY], 1)
	for point: Vector3 in lifted["water"][1][0]:
		check(is_equal_approx(point.y, -4.6), "A storey change keeps the water at the same physical height")
	check_swift_channel()
	check_quay()
	check_land_taken_away()
	check_falls()
	check_treads()
	check_still_shore()
	check_beach_treads()
	check_meeting_waters()
	check_smooth_bank()
	check_shallow_bend()
	check_bank_heights()
	check_own_ground()
	end_test()

func check_falls() -> void:
	var waters := PackedByteArray([1, 1, 2, 2, 1, 1, 2, 2])
	var kinds := PackedByteArray()
	kinds.resize(8)
	kinds.fill(FrameLand.WATER)
	var found := Shore.falls(waters, kinds, 4, 2, {1: 0.0, 2: -3.0})
	check_eq(found.size(), 2, "Every point along the lip between two levels falls")
	for drop: Dictionary in found:
		check(drop["body"] == 1 and drop["from"] == 0.0 and drop["to"] == -3.0 and drop["down"] == false, "The higher water falls to the lower: %s" % drop)
	var climbing := Shore.falls(waters, kinds, 4, 2, {1: -3.0, 2: 0.0})
	check(climbing.size() == 2 and climbing[0]["body"] == 2, "The higher body falls whichever side it lies on")
	check(Shore.falls(waters, kinds, 4, 2, {1: 0.0, 2: 0.0}).is_empty(), "Two bodies at one level have no fall")
	check(Shore.falls(waters, kinds, 4, 2, {1: 0.0}).is_empty(), "Water beside a body that is not shown does not fall")
	kinds.fill(FrameLand.ROCK)
	check(Shore.falls(waters, kinds, 4, 2, {1: 0.0, 2: -3.0}).is_empty(), "Water inside the rock draws no fall")
	var made := FrameLand.make(stepped_course(), &"river", Vector3i(4, -4, 0), [Color.GRAY], 0)
	var seam: float = -8.0
	var lip := 0
	var foot := 0
	for point: Vector3 in made["water"][1][0]:
		if is_equal_approx(point.z, seam):
			lip += 1 if is_zero_approx(point.y) else 0
			foot += 1 if is_equal_approx(point.y, -3.0) else 0
	check(lip > 0 and foot > 0, "The sheet of the upper reach comes down to the lower one")
	for point: Vector3 in made["water"][2][0]:
		check(is_equal_approx(point.y, -3.0), "The lower reach stays at its own level")

func check_meeting_waters() -> void:
	var made := FrameLand.make(stepped_course(), &"river", Vector3i(4, -4, 0), [Color.GRAY], 0)
	var turned := Vector2(-8.0, -8.0)
	for id: int in [1, 2]:
		for point: Vector3 in made["water"][id][0]:
			check(not Vector2(point.x, point.z).is_equal_approx(turned), "The bank stays round where two waters of one stream meet: %d %s" % [id, point])

func check_smooth_bank() -> void:
	var made := FrameLand.make(river(FrameLand.OPEN), &"river", Vector3i(4, -4, 0), [Color.GRAY], 0)
	var points: PackedVector3Array = made["ground"][0]
	var normals: PackedVector3Array = made["ground"][1]
	var met: Dictionary[Vector3, Vector3] = {}
	for i: int in points.size():
		if not is_zero_approx(points[i].y) or absf(points[i].z + 8.0) > 12.0 or absf(points[i].x + 8.0) > 12.0:
			continue
		var at := points[i].snapped(Vector3.ONE * 0.01)
		var known: Vector3 = met.get(at, normals[i])
		check(known.is_equal_approx(normals[i]), "The faces of the bank share one normal at %s" % at)
		check(normals[i].x < -0.05, "The bank leans to the water at %s: %s" % [at, normals[i]])
		met[at] = normals[i]
	check_eq(met.size(), 4, "The four bank points round the bend are compared")

func slanting_shore(rise: float, spacing: float) -> Dictionary:
	var wide := 14
	var deep := 12
	var waters := PackedByteArray()
	var kinds := PackedByteArray()
	var heights := PackedFloat32Array()
	var corners := PackedFloat32Array()
	var gradients := PackedVector3Array()
	corners.resize((wide + 1) * (deep + 1))
	corners.fill(NAN)
	gradients.resize(corners.size())
	for j: int in deep:
		for i: int in wide:
			var wet := i < 4 + (j >> 1)
			waters.append(1 if wet else 0)
			kinds.append(FrameLand.WATER if wet else FrameLand.OPEN)
			heights.append(-1.0 if wet else rise)
	return Shore.contour(corners, heights, kinds, waters, wide, deep, spacing, {1: 0.0}, gradients)

func check_shallow_bend() -> void:
	var offsets := slanting_shore(0.2, 1.0)
	var wide := 14
	var line: Array[Vector2] = []
	for j: int in range(4, 9):
		for i: int in range(1, wide):
			var at := j * (wide + 1) + i
			if offsets.has(at):
				var shift: Vector3 = offsets[at]
				line.append(Vector2(i + shift.x, j + shift.z))
	check(line.size() > 5, "The shore is followed")
	for n: int in range(1, line.size() - 1):
		var turn := absf((line[n] - line[n - 1]).angle_to(line[n + 1] - line[n]))
		check(turn < deg_to_rad(25.0), "A slanting bank has no steps at %s: %.0f degrees" % [line[n], rad_to_deg(turn)])

func check_bank_heights() -> void:
	for spacing: float in [1.0, 2.0] as Array[float]:
		var followed := slanting_shore(0.2, spacing).size()
		for share: float in [0.3, 0.6, 1.0] as Array[float]:
			var rise := FrameLand.slope_most(spacing) * share
			check_eq(slanting_shore(rise, spacing).size(), followed, "A bank the land would slope to has a round shore, %.2f over the water" % rise)
		check(slanting_shore(FrameLand.slope_most(spacing) + 0.1, spacing).is_empty(), "A cliff over the water keeps its face")

func check_own_ground() -> void:
	var own := [[Rect2(8.0, -32.0, 16.0, 64.0), Color(0.4, 0.4, 0.3)]]
	var made := FrameLand.make(river(FrameLand.OPEN), &"river", Vector3i(4, -4, 0), [Color.RED], 0, [], [], own)
	var plain := FrameLand.make(river(FrameLand.OPEN), &"river", Vector3i(4, -4, 0), [Color.RED], 0)
	var laid := Color(0.4, 0.4, 0.3)
	var marks: Dictionary[int, Vector2] = made["masonry"]
	var land: ArrayMesh = FrameLand.meshes_of(made)["ground"]
	var sent: PackedVector2Array = land.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
	var points: PackedVector3Array = made["ground"][0]
	var near := 0
	for i: int in points.size():
		var shade: Color = made["ground"][2][i]
		var before: Color = plain["ground"][2][i]
		if before.a < 1.0:
			check(shade == before and not marks.has(i), "The bed keeps its colour at %s" % points[i])
		elif points[i].x > 2.0 and points[i].x < 24.0 and absf(points[i].z) < 30.0:
			near += 1
			check(shade.is_equal_approx(laid), "The bank has the ground of the room beside it at %s: %s" % [points[i], shade])
			check_eq(sent[i], Vector2(0.0, 1.0), "The shader is told not to tint it again at %s" % points[i])
		elif not marks.has(i):
			check_eq(shade, before, "Ground away from the rooms keeps its colour at %s" % points[i])
	check(near > 0, "The bank beside the room is compared")

func stepped_course() -> FrameLandFile:
	var file := river(FrameLand.OPEN)
	var upper := {"id": 1, "level": 0.0, "storey": 0, "kind": "river", "course": 1}
	var lower := {"id": 2, "level": -3.0, "storey": 0, "kind": "river", "course": 1}
	file.header["frames"]["river"]["bodies"] = [upper, lower]
	for k: int in range(128, 256):
		if file.body[4 * 256 + k] == 1:
			file.body[4 * 256 + k] = 2
			file.body.encode_s16(k * 2, -450)
	return file

func still_water(kind: String, course: bool, beach: bool) -> FrameLandFile:
	var file := river(FrameLand.OPEN)
	var entry: Dictionary = file.header["frames"]["river"]
	entry["bodies"][0]["kind"] = kind
	if course:
		entry["bodies"][0]["course"] = 1
	if beach:
		entry["beaches"] = ["7"]
		entry["cover_offset"] = file.body.size()
		var cover := PackedByteArray()
		cover.resize(256)
		for row: int in range(3, 6):
			cover[row * 16 + 10] = CoverCodecs.LAYER_SAND
		file.body.append_array(cover)
	return file

func check_still_shore() -> void:
	var bend := Vector3(-8.0, 0.0, -8.0)
	for case: Array in [["lake", false, false, false], ["lake", true, false, true], ["sea", false, false, false], ["sea", false, true, true]]:
		var made := FrameLand.make(still_water(str(case[0]), case[1] == true, case[2] == true), &"river", Vector3i(4, -4, 0), [Color.GRAY], 0)
		var water: PackedVector3Array = made["water"][1][0]
		check_eq(not water.has(bend), case[3], "A pond in a bed and a sea by a beach round their shore, others keep it: %s" % [case])

func check_beach_treads() -> void:
	var made := FrameLand.make(still_water("sea", false, true), &"river", Vector3i(4, -4, 0), [Color.GRAY], 0)
	var laid := TypedRead.dict(made, "treads")
	var sand := Shore.tread_at(laid, Vector2(12.0, -36.0))
	check(sand.get("wet") == false and is_equal_approx(TypedRead.num(sand, "y", NAN), 0.2), "The foot is on the sand as it is drawn: %s" % sand)
	check(Shore.tread_at(laid, Vector2(12.0, 40.0)).is_empty(), "Land away from the sand is left to the rooms")

func check_treads() -> void:
	var origin := Vector3i(4, -4, 0)
	var still := FrameLand.make(river(FrameLand.OPEN), &"river", origin, [Color.GRAY], 0)
	check(TypedRead.dict(still, "treads").is_empty(), "Water that is no course keeps no treads")
	var file := river(FrameLand.OPEN)
	file.header["frames"]["river"]["bodies"] = [{"id": 1, "level": -0.5, "storey": 0, "kind": "river", "course": 1}]
	var made := FrameLand.make(file, &"river", origin, [Color.GRAY], 0)
	var laid := TypedRead.dict(made, "treads")
	var ground: ArrayMesh = FrameLand.meshes_of(made)["ground"]
	var solid := GpuReadback.triangles(ground)
	var sloped := 0
	for i: int in 24:
		for j: int in 9:
			var at := Vector2(-24.3 + 1.7 * i, -31.1 + 7.3 * j)
			var found := Shore.tread_at(laid, at)
			check(not found.is_empty(), "The bank is known at %s" % at)
			if found.is_empty():
				continue
			if at.x < -10.0 or at.x > 2.0:
				check_eq(found["wet"], at.x < 0.0, "Water and bank are told apart at %s" % at)
			var y: float = found["y"]
			if found["wet"]:
				check(is_equal_approx(y, -0.5), "In the water the sheet is the level at %s: %.3f" % [at, y])
				continue
			var hit := solid.intersect_segment(Vector3(at.x, 50.0, at.y), Vector3(at.x, -50.0, at.y))
			check(not hit.is_empty() and absf((hit["position"] as Vector3).y - y) < 0.005, "The foot is on the drawn bank at %s: %.3f, drawn %s" % [at, y, hit])
			sloped += 1 if absf(y - 0.2) > 0.02 else 0
	check(sloped > 0, "Points on the slope itself are compared")
	check(Shore.tread_at(laid, Vector2(60.0, 0.0)).is_empty(), "Land away from the course is left to the rooms")

func check_swift_channel() -> void:
	var channel: Dictionary[Rect2, Vector2] = {}
	var fall := {"side": "east", "partner": "wall", "drop": 6.0}
	SurroundMesh.river_reach(channel, Rect2(0, 0, 80, 16), 1.2, false, true, fall)
	SurroundMesh.river_reach(channel, Rect2(-96, 0, 96, 16), 0.8, false, true, {})
	SurroundMesh.river_reach(channel, Rect2(-112, 0, 16, 16), 1.2, false, true, {})
	SurroundMesh.river_reach(channel, Rect2(-128, 0, 16, 16), 1.8, true, true, {})
	var plunge := FrameLand.current_at(Vector2(78, 8), channel)
	var wake := FrameLand.current_at(Vector2(60, 8), channel)
	var downstream := FrameLand.current_at(Vector2(10, 8), channel)
	var bridge := FrameLand.current_at(Vector2(-104, 8), channel)
	var rapids := FrameLand.current_at(Vector2(-120, 8), channel)
	check(plunge.x > wake.x and wake.x > downstream.x, "The plunge accelerates the reach nearest the lip")
	check(plunge.y > wake.y and wake.y > downstream.y, "Whitewater disperses away from the foot of the waterfall")
	check_eq(FrameLand.current_at(Vector2(-48, 8), channel), Vector2(0.8, 0), "The calm reach keeps its pace and stays free of whitewater")
	check(rapids.x > bridge.x and rapids.y > bridge.y and bridge.y > 0.0, "Foam builds where the channel accelerates into rapids")
	check_eq(FrameLand.current_at(Vector2(-152, 8), channel), rapids, "The torrent carries on through the mouth of the gorge")
	channel.clear()
	SurroundMesh.river_reach(channel, Rect2(0, 0, 16, 80), 1.2, false, true, {"side": "north", "partner": "wall", "drop": 6.0})
	check_eq(FrameLand.current_at(Vector2(8, 2), channel), plunge, "North is the low Z end of a river")
	check_eq(FrameLand.current_at(Vector2(8, 70), channel), downstream, "North bank turbulence dissipates to the south")
	channel.clear()
	SurroundMesh.river_reach(channel, Rect2(0, 0, 16, 16), 1.2, false, false, {})
	check_eq(FrameLand.current_at(Vector2(8, 8), channel), Vector2(1.2, 0), "Unbroken rivers keep their flow without rapids")
	channel.clear()
	SurroundMesh.river_reach(channel, Rect2(0, 0, 16, 16), 0.0, false, true, fall)
	check_eq(FrameLand.current_at(Vector2(8, 8), channel), Vector2.ZERO, "A still reach does not gain a current")

func check_land_taken_away() -> void:
	for turned: bool in [false, true]:
		var file := river(FrameLand.OPEN, 0)
		for k: int in 256:
			file.body.encode_s16(k * 2, 460 if (floori(k / 16.0) if turned else k % 16) >= 8 else 0)
			file.body[2 * 256 + k] = FrameLand.OPEN
			file.body[4 * 256 + k] = 0
		var high: Array[Rect2] = [Rect2(-200.0, -8.0, 400.0, 400.0) if turned else Rect2(-8.0, -200.0, 400.0, 400.0)]
		var low: Array[Rect2] = [Rect2(-200.0, -408.0, 400.0, 400.0) if turned else Rect2(-408.0, -200.0, 400.0, 400.0)]
		check(rises(FrameLand.make(file, &"river", Vector3i(4, -4, 0), [Color.GRAY], 0)) > 0, "A terrace shows its face")
		check(rises(FrameLand.make(file, &"river", Vector3i(4, -4, 0), [Color.GRAY], 0, [], low)) > 0, "Ground that stands keeps its face where the ground below it is taken away")
		check_eq(rises(FrameLand.make(file, &"river", Vector3i(4, -4, 0), [Color.GRAY], 0, [], high)), 0, "Ground that is taken away leaves no face standing over what is left")

func rises(made: Dictionary) -> int:
	var count := 0
	var points: PackedVector3Array = made["ground"][0]
	for i: int in points.size():
		if points[i].y > 2.0 and absf((made["ground"][1][i] as Vector3).y) < 0.5 and absf(points[i].x) < 40.0 and absf(points[i].z) < 40.0:
			count += 1
	return count

func check_quay() -> void:
	var file := river(FrameLand.ROOM, 460)
	var origin := Vector3i(4, -4, 1)
	var before := FrameLand.make(file, &"river", origin, [Color.GRAY], 1)
	check(before["masonry"].is_empty(), "A hard bank without paving keeps its natural cliff material")
	var cover := PackedByteArray()
	cover.resize(256)
	cover.fill(CoverCodecs.LAYER_GRAVEL)
	file.header["frames"]["river"]["cover_offset"] = file.body.size()
	file.body.append_array(cover)
	var paved := FrameLand.make(file, &"river", origin, [Color.GRAY], 1)
	check_eq(paved["ground"][0], before["ground"][0], "Dressing the retaining wall leaves the bank in place")
	check_eq(paved["water"][1][0], before["water"][1][0], "Finishing a quay keeps the river surface fixed")
	var ground: ArrayMesh = FrameLand.meshes_of(paved)["ground"]
	check(ground.get_surface_count() == 1, "The quay shares one surface with the ground")
	var uvs: Dictionary = paved["masonry"]
	var sides := Vector3.ZERO
	for index: int in uvs:
		var point: Vector3 = paved["ground"][0][index]
		var normal: Vector3 = paved["ground"][1][index]
		sides += normal.abs()
		check((uvs[index] as Vector2).is_equal_approx(Vector2(1.0, point.y + 4.6)), "Masonry weathering stays anchored to the waterline")
	check(sides.x > 0 and sides.z > 0 and sides.y == 0, "Both axes of the quay get masonry, leaving horizontal ground untouched")
	for k: int in 256:
		if k % 16 > 11:
			file.body.encode_s16(k * 2, 0)
	var terrace := FrameLand.make(file, &"river", origin, [Color.GRAY], 1)
	var dry := false
	for index: int in terrace["masonry"]:
		var uv: Vector2 = terrace["masonry"][index]
		if uv.x == 2.0:
			dry = true
			var point: Vector3 = terrace["ground"][0][index]
			check(is_equal_approx(uv.y, point.y + 4.6 - SurfaceRank.offset(SurfaceRank.Layer.FRAME_LAND)), "Dry masonry starts at the lower terrace")
	check(dry, "A paved drop between occupied terraces gets a dry retaining wall")
	cover.fill(CoverCodecs.LAYER_GRASS_SHORT)
	file.body.resize(6 * 256)
	file.body.append_array(cover)
	var grassy := FrameLand.make(file, &"river", origin, [Color.GRAY], 1)
	check(grassy["masonry"].is_empty(), "Grass-covered slopes and banks retain their own face family")
	var floors := [{"rect": Rect2(16.0, -32.0, 16.0, 32.0), "floor": -4.6, "socket": true}]
	var supported := FrameLand.make(file, &"river", origin, [Color.GRAY], 1, floors)
	check(not supported["masonry"].is_empty(), "A house socket retains the higher occupied grass plot next door")
	for index: int in supported["masonry"]:
		var uv: Vector2 = supported["masonry"][index]
		check(uv.x == 2.0, "A dry socket never adds a waterline to the hillside")
