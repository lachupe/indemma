# tier: fast
extends "res://tests/test_support.gd"

# The landscape view's rules (FEAT.291), on generated cases, no map:
#   - What stands between the camera and the figure is left out (SightClear, the palette shaders' rule): for any camera
#     the views put up -- any turn, the landscape view's tilts and zooms -- a tree or a bush standing on the line from
#     the eye to the figure, anywhere from the lens to just short of the figure, is left out where the line crosses
#     it; what stands behind the figure, behind the eye or well off the line is not; looking down (the room view) or out
#     of the eyes the rule is off.
#     In third person the rule is on at every tilt (the camera moves for nothing else but the land).
#   - The land keeps third person's camera out by moving it in along its own line, never by lifting it (FIX.558): a
#     ridge or a wall in the line puts the eye in front of it, the tilt the player's; walking over rolling land at any
#     tilt third person has, the eye stands over the ground and its line to the figure is clear of it; over level ground
#     it is the chosen tilt and zoom.
#
#   ./run.sh --headless --script tests/landscape_view_rules_smoke.gd

var failed: bool = false

func run() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 291
	sight_rule(rng)
	keep_rule(rng)
	print("Landscape view rules smoke: %d checks" % checks_run)
	end_test(1 if failed else 0)

func sight_rule(rng: RandomNumberGenerator) -> void:
	var landscape: Vector2 = CameraController.PRESETS[CameraController.THIRD_PERSON]
	var missed: int = 0
	var wrongly: int = 0
	var cases: int = 0
	for case: int in range(400):
		var scale: float = 1.0 if case % 4 != 0 else rng.randf_range(0.4, 1.0)
		var turn: float = rng.randf_range(0.0, TAU)
		var tilt: float = rng.randf_range(OrbitRig.PITCH_LEAST, SightClear.FULL_BELOW)
		var size: float = rng.randf_range(OrbitRig.CLOSEST, landscape.y * 1.6) * scale
		var distance: float = size / (2.0 * tan(deg_to_rad(40.0) / 2.0))
		var figure := Vector3(rng.randf_range(-500.0, 500.0), rng.randf_range(-20.0, 60.0), rng.randf_range(-500.0, 500.0))
		var eye: Vector3 = OrbitRig.eye_of(figure, turn, tilt, distance, Vector2.ZERO, rng.randf_range(0.3, 1.0))
		var radius: float = SightClear.radius_for(tilt, scale, false)
		check(radius >= SightClear.RADIUS * scale - 0.001, "At the landscape view's tilt %.2f the rule is on in full" % tilt)
		var line: Vector3 = figure - eye
		var spare: float = SightClear.SPARE * radius
		# A tree on the line: its trunk and crown sampled where they cross it, from the lens to just short of the figure.
		var share: float = rng.randf_range(0.02, 1.0 - (spare + 0.05) / line.length())
		var on_line: Vector3 = eye + line * share
		var crown: float = rng.randf_range(0.8, 3.0) * scale
		for sample: int in range(8):
			var along: float = clampf(share + rng.randf_range(-crown, crown) / line.length(), 0.001, 1.0 - (spare + 0.01) / line.length())
			var point: Vector3 = eye + line * along
			cases += 1
			if SightClear.amount(eye, figure, radius, point) < 1.0:
				missed += 1
		# Its parts that cover the figure's head and feet: off the line by up to the figure's half height, at the figure's
		# distance shrunk to where the tree stands (the cone).
		var across: Vector3 = line.cross(Vector3.UP).normalized() if absf(line.normalized().y) < 0.99 else Vector3.RIGHT
		var up: Vector3 = across.cross(line).normalized()
		for side: float in [-0.9, 0.9]:
			cases += 1
			if SightClear.amount(eye, figure, radius, on_line + up * side * scale * share) < 1.0:
				missed += 1
		# Not left out: behind the figure, behind the eye, well beside the line.
		for point: Vector3 in [figure + line.normalized() * rng.randf_range(0.5, 30.0), eye - line.normalized() * rng.randf_range(0.5, 10.0),
				on_line + across * (radius * (SightCone.AT_EYE + share) + rng.randf_range(0.05, 6.0))]:
			if SightClear.amount(eye, figure, radius, point) > 0.0:
				wrongly += 1
	check(missed == 0, "Every point of a tree on the line from the eye to the figure is left out (%d of %d points were not)" % [missed, cases])
	check(wrongly == 0, "Nothing behind the figure, behind the eye or well off the line is left out (%d were)" % wrongly)
	# Off where it is not wanted.
	var room_tilt: float = CameraController.PRESETS[CameraController.HIGH_VIEW].x
	check(SightClear.radius_for(room_tilt, 1.0, false) == 0.0, "At the room view's tilt nothing is left out")
	check(SightClear.radius_for(0.2, 1.0, true) == 0.0, "Out of the figure's eyes nothing is left out")
	var before: float = SightClear.radius_for(0.0, 1.0, false)
	var smooth: bool = true
	for step: int in range(1, 160):
		var now: float = SightClear.radius_for(step * 0.01, 1.0, false)
		smooth = smooth and now <= before + 0.0001 and before - now < 0.1
		before = now
	check(smooth, "The rule fades out smoothly as the camera tilts down")
	var whole: bool = true
	for step: int in range(-90, 136, 5):
		whole = whole and SightClear.radius_for(step * 0.01, 1.0, false, true) == SightClear.RADIUS
	check(whole, "In third person the rule is on in full at every tilt")

## The ground under the line from `target` to the eye `kept` puts at `turn`, `tilt`, `distance`: the least the line stands
## over it from ThirdPersonCamera.FROM out, and the eye's height over it (sampled every 0.1).
static func clearance(target: Vector3, turn: float, tilt: float, distance: float, kept: Vector2, ground: Callable) -> Vector2:
	var eye: Vector3 = OrbitRig.eye_of(target, turn, tilt + kept.x, distance, Vector2.ZERO, kept.y)
	var length: float = target.distance_to(eye)
	var least: float = INF
	var along: float = ThirdPersonCamera.FROM
	while along <= length:
		var at: Vector3 = target.lerp(eye, along / length)
		least = minf(least, at.y - float(ground.call(at.x, at.z, 0.0)))
		along += 0.1
	return Vector2(least, eye.y - float(ground.call(eye.x, eye.z, 0.0)))

func keep_rule(rng: RandomNumberGenerator) -> void:
	var landscape: Vector2 = CameraController.PRESETS[CameraController.THIRD_PERSON]
	var distance_of: Callable = func(size: float) -> float: return size / (2.0 * tan(deg_to_rad(40.0) / 2.0))
	var distance: float = distance_of.call(landscape.y)
	var target := Vector3(0.0, 0.7, 0.0)
	var nearest: float = OrbitRig.keep_nearest_for(true, distance, 1.0)
	for case: int in range(40):
		var turn: float = rng.randf_range(0.0, TAU)
		var out := Vector3(sin(turn), 0.0, cos(turn))
		var at: float = rng.randf_range(4.0, 30.0)
		# A ridge or a wall over the low line: the camera comes in in front of it, never lifted.
		var high: float = target.y + at * tan(landscape.x) + rng.randf_range(1.0, 400.0)
		var ridge: Callable = func(x: float, z: float, _feet: float) -> float:
			var along: float = Vector2(x, z).dot(Vector2(out.x, out.z))
			return high * exp(-pow((along - at) / 1.0, 2.0))
		var asked: Vector2 = OrbitRig.kept(target, 0.0, turn, landscape.x, distance, 1.0, Vector2.ZERO, ridge, Callable(), true, nearest, true)
		var clear: Vector2 = clearance(target, turn, landscape.x, distance, asked, ridge)
		check(asked.x == 0.0 and asked.y < 1.0 and clear.x >= 0.0,
			"A ridge %.1f high %.0f out: third person comes in in front of it (share %.2f, the line %.2f over the land), never lifted (%.3f)" % [
				high, at, asked.y, clear.x, asked.x])
	# Rolling land, any tilt third person has, any zoom: the eye over the ground and the line clear of it.
	var rolling: Callable = func(x: float, z: float, _feet: float) -> float:
		return 2.5 * sin(x * 0.11) + 2.0 * sin(z * 0.13 + 1.0) + 1.2 * sin((x + z) * 0.31)
	var bad: int = 0
	var cases: int = 0
	var worst := Vector2(INF, INF)
	for step: int in range(200):
		var x: float = rng.randf_range(-80.0, 80.0)
		var z: float = rng.randf_range(-80.0, 80.0)
		var feet: float = float(rolling.call(x, z, 0.0))
		var body := Vector3(x, feet + 0.7, z)
		var turn: float = rng.randf_range(0.0, TAU)
		var tilt: float = rng.randf_range(CameraController.least_tilt(CameraController.THIRD_PERSON, false), OrbitRig.PITCH_MOST)
		var far: float = distance_of.call(rng.randf_range(ThirdPersonCamera.CLOSEST, landscape.y * 1.6))
		var asked: Vector2 = OrbitRig.kept(body, feet, turn, tilt, far, 1.0, Vector2.ZERO, rolling, Callable(), true,
			OrbitRig.keep_nearest_for(true, far, 1.0), true)
		var clear: Vector2 = clearance(body, turn, tilt, far, asked, rolling)
		cases += 1
		worst = Vector2(minf(worst.x, clear.x), minf(worst.y, clear.y))
		if clear.x < 0.0 or clear.y < 0.0 or asked.x != 0.0:
			bad += 1
	check(bad == 0, "Over rolling land at any tilt and zoom of third person the eye and its line stand over the ground, never lifted (%d of %d did not; least %.2f, eye %.2f)" % [
		bad, cases, worst.x, worst.y])
	var level: Callable = func(_x: float, _z: float, _feet: float) -> float: return 0.0
	check(OrbitRig.kept(target, 0.0, 0.0, landscape.x, distance, 1.0, Vector2.ZERO, level, Callable(), true, nearest, true) == Vector2(0.0, 1.0),
		"Over level ground it is the chosen tilt and zoom")
	check(CameraController.high_framing_in("oblique") == &"oblique" and CameraController.high_framing_in("unknown") == &"classic",
		"High view framing resolves oblique and falls back to classic")
	var oblique: Dictionary = CameraController.HIGH_FRAMINGS[&"oblique"]
	var oblique_pitch: float = TypedRead.num(oblique, "pitch")
	var oblique_yaw: float = TypedRead.num(oblique, "yaw")
	var oblique_radius: float = SightClear.radius_for(oblique_pitch, 1.0, false)
	check(oblique_radius > 0.0 and oblique_radius <= SightClear.RADIUS and oblique_yaw > 0.3,
		"Oblique 3/4 framing enables smooth sight-line clearing and diagonal yaw: radius=%.2f yaw=%.2f" % [oblique_radius, oblique_yaw])
