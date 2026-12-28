# tier: fast
extends "res://tests/test_support.gd"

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
	end_test()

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
