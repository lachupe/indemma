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
	var origin := Vector3i(4, -4, 0)
	var bend := Vector3(-8.0, 0.0, -8.0)
	var made := FrameLand.make(river(FrameLand.OPEN), &"river", origin, [Color.GRAY], 0)
	var moving := {"bodies": [{"id": 1, "kind": "river", "current": [-1, 0]}]}
	var params := FrameLand.body_look(moving, 1, made["map_origin"])
	check_eq(params["map_origin"], Vector2(64, 64), "Ripple phase is fixed in frame coordinates")
	check_eq(params["flow_north"], Vector4(-1, 0, -1, 0), "The stated current applies along the river")
	check_eq(params["flow_south"], params["flow_north"], "The same current runs along both edges")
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
	end_test()
