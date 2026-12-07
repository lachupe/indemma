# tier: fast
extends "res://tests/test_support.gd"

# The hang check (PassProbe.air_under(); redhorn_pass_smoke's "nothing hangs", tools/pass_ground_probe.gd) holds what stands on the
# bare land to the land AS DRAWN (LandHeight.drawn_at(): ring 0's mesh, its vertices on the lattice the shader raises, a cut's
# face vertical), the land the terrain's rocks are seated on. It read a mesh of its own (Audit.land_mesh(): LandHeight.at() on a
# 2-unit lattice of its own, no cuts), which beside the cut at 15161's south side (the landmarks release of 2026-11-03) stood
# 2 under the land drawn there and called a boulder buried in it "hanging 0.34".
# A rule on a made-up steep, bumpy land, not a map's numbers:
#
# - the hang measure is the land as drawn: a box's foot `d` over drawn_at() hangs `d`, wherever it stands;
# - every rock the terrain's scatter seats on that land (TerrainDressing.settle_on_ground(), the land's callable) stands within
#   PassProbe.HANGING of it by the very measure redhorn_pass_smoke takes (its box's centre and four points 0.3 of its size out).
#
#   ./run.sh --headless --script tests/land_hang_measure_smoke.gd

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
		TerrainDressing.settle_on_ground(placements, PackedFloat32Array(), kind, PackedFloat32Array(), 1.0, Placement.each_point(ground))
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
	var ground := GroundHeight.new()
	ground.attach_sampler(func(i: int, j: int) -> float: return 3.0 * sin(i * 0.7) + 2.0 * cos(j * 1.3) + 0.5 * i)
	var placed := Transform3D(Basis(Vector3.UP, 0.6), Vector3(37.0, 4.0, -21.0))
	var origin := Vector3i(2, -3, 0)
	var single: Callable = Placement.land_through(ground, origin, placed)
	var batched: Callable = Placement.land_heights(ground, origin, placed)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var points := PackedVector3Array()
	for i: int in range(200):
		points.append(Vector3(rng.randf_range(-40.0, 40.0), rng.randf_range(-5.0, 5.0), rng.randf_range(-40.0, 40.0)))
	var got: PackedFloat32Array = batched.call(points)
	var same: int = 0
	for i: int in range(points.size()):
		if got[i] == float(single.call(points[i])):
			same += 1
	check(same == points.size(), "the land read in one batch is the land read point by point (%d of %d equal)" % [same, points.size()])
