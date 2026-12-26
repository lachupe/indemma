# tier: fast
extends "res://tests/test_support.gd"

const PassProbe = preload("res://tools/pass_ground_probe.gd")

var failed: bool = false

func _initialize() -> void: call_deferred("run")

## A made-up land of 8 x 8 cells, one texel a cell: rising 1.3 a unit to the east, every other texel 9 higher (a checkerboard of
## bumps, so the triangles of one lattice are not those of another), no near texture, no fine ground.
static func made_up_land() -> LandHeight:
	var land := LandHeight.new()
	var image := Image.create_empty(8, 8, false, Image.FORMAT_RF)
	for y: int in range(8):
		for x: int in range(8):
			image.set_pixel(x, y, Color(1.3 * Grid.SIZE * x + 9.0 * ((x + y) % 2), 0, 0))
	land.heights = image
	land.box = Vector4(0.0, 7.0, 8.0, 8.0)
	land.origin = Vector2.ZERO
	land.on = true
	land.ramp_near = 0.0
	land.ramp_far = 0.0
	return land

func run() -> void:
	var land: LandHeight = made_up_land()
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261103
	# The measure is the land as drawn.
	var worst: float = 0.0
	var tried: int = 0
	for i: int in range(200):
		var p := Vector2(rng.randf_range(20.0, 100.0), rng.randf_range(-100.0, -20.0))
		var d: float = rng.randf_range(-0.2, 0.6)
		var box := AABB(Vector3(p.x - 0.5, land.drawn_at(p) + d, p.y - 0.5), Vector3.ONE)
		worst = maxf(worst, absf(PassProbe.air_under({}, land, p, box) - d))
		tried += 1
	check(worst < 0.0001, "A piece's foot over the bare land hangs by what it stands over the land as drawn (LandHeight.drawn_at()): %d points, worst %.5f off" % [tried, worst])

	# Rocks the scatter seats on that land hang by no more than the checks allow.
	var ground: Callable = func(local: Vector3) -> float: return land.drawn_at(Vector2(local.x, local.z))
	var kinds: Array[String] = []
	for kind: String in ["boulder", "rock", "rock_small"]:
		if NatureKit.has(kind) and NatureKit.is_rock(kind):
			kinds.append(kind)
	check(not kinds.is_empty(), "The kit has rocks to seat (boulder, rock, rock_small)")
	var seated: int = 0
	var hanging: PackedStringArray = []
	for kind: String in kinds:
		var mesh: Mesh = TerrainDressing.mesh_for(kind)
		var placements: Array = []
		for i: int in range(120):
			var at := Vector3(rng.randf_range(20.0, 100.0), 0.0, rng.randf_range(-100.0, -20.0))
			placements.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * rng.randf_range(0.6, 2.7)), at))
		placements = DressingPlan.settle(placements, PackedFloat32Array(), kind, PackedFloat32Array(), 1.0, LandPoints.each_point(ground))
		for pose: Transform3D in placements:
			var box: AABB = pose * mesh.get_aabb()
			if box.size.y < 0.3:
				continue
			seated += 1
			var centre: Vector3 = box.get_center()
			var least: float = INF
			for k: Vector2 in [Vector2.ZERO, Vector2(-0.3, -0.3), Vector2(0.3, -0.3), Vector2(-0.3, 0.3), Vector2(0.3, 0.3)]:
				least = minf(least, PassProbe.air_under({}, land, Vector2(centre.x + box.size.x * k.x, centre.z + box.size.z * k.y), box))
			if least > PassProbe.HANGING:
				hanging.append("%s at (%.1f, %.1f) %.2f" % [kind, pose.origin.x, pose.origin.z, least])
	check(seated > 0 and hanging.is_empty(), "Every rock seated on the steep land stands within %.1f of the land drawn under it (%d rocks): %s" % [
		PassProbe.HANGING, seated, hanging])
	check_batched()
	end_test(1 if failed else 0)

func check_batched() -> void:
	var sampled := GroundHeight.new()
	sampled.attach_sampler(func(i: int, j: int) -> float: return 3.0 * sin(i * 0.7) + 2.0 * cos(j * 1.3) + 0.5 * i)
	check_batch_of(sampled, "sampled")
	check_batch_of(GroundHeight.new().hold(fine_land(false)), "fine")
	check_batch_of(GroundHeight.new().hold(fine_land(true)), "fine and cut")

func fine_land(with_cuts: bool) -> GroundLand:
	var land := GroundLand.new()
	land.source = GroundHeight.Source.FINE
	land.per = GroundHeight.WorldSurfaceScript.FINE_PER_CELL
	land.west = 1
	land.north = 5
	land.wide = 5
	land.deep = 5
	var size: int = land.wide * land.per
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	land.image = Image.create_empty(size, size, false, Image.FORMAT_RH)
	land.cuts = Image.create_empty(size, size, false, Image.FORMAT_R8) if with_cuts else null
	for y: int in range(size):
		for x: int in range(size):
			land.image.set_pixel(x, y, Color(rng.randf_range(-6.0, 40.0), 0.0, 0.0))
			if with_cuts and rng.randf() < 0.4:
				land.cuts.set_pixel(x, y, Color8(rng.randi() % 256, 0, 0))
	return land

func check_batch_of(ground: GroundHeight, kind: String) -> void:
	var placed := Transform3D(Basis(Vector3.UP, 0.6), Vector3(37.0, 4.0, -21.0))
	var origin := Vector3i(2, -3, 0)
	var single: Callable = LandPoints.land_through(ground, origin, placed)
	var batched: Callable = LandPoints.land_heights(ground, origin, placed)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var points := PackedVector3Array()
	for i: int in range(2000):
		points.append(Vector3(rng.randf_range(-40.0, 40.0), rng.randf_range(-5.0, 5.0), rng.randf_range(-40.0, 40.0)))
	var got: PackedFloat64Array = batched.call(points)
	var on_lines := PackedVector3Array()
	for x: int in range(-4, 100):
		for z: int in range(-100, 4):
			on_lines.append(Vector3(x, 0.0, z))
	var one_by_one: Callable = LandPoints.land_through(ground, Vector3i.ZERO, Transform3D.IDENTITY)
	var straight: PackedFloat64Array = LandPoints.land_heights(ground, Vector3i.ZERO, Transform3D.IDENTITY).call(on_lines)
	var alike: int = 0
	for i: int in range(on_lines.size()):
		if straight[i] == float(one_by_one.call(on_lines[i])):
			alike += 1
	check(alike == on_lines.size(), "the %s land read in one batch is the same on every grid line and past the land's edge (%d of %d equal)" % [kind, alike, on_lines.size()])
	var same: int = 0
	for i: int in range(points.size()):
		if got[i] == float(single.call(points[i])):
			same += 1
	check(same == points.size(), "the %s land read in one batch is the land read point by point (%d of %d equal)" % [kind, same, points.size()])
