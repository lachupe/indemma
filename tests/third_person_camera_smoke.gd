# tier: fast
extends "res://tests/test_support.gd"

# The third-person camera's rules against the land (FIX.558; the user, 2026-11-18: "I would expect I can lower the camera
# to have a view upwards the slope", "It should be possible to zoom in almost to the char and rotate around"; FEAT.309
# job A, 2026-11-17: "aggressively zooms in as soon as there is some object pushing it inside"), on made-up land and
# pieces, no map:
#   - A thin thing in the line (a tree, a side's rock pieces) moves the camera no way: its distance and tilt stay as the
#     player set them over a walk past it (they are cleared from sight, SightClear).
#   - The land in the line (a hill, a cliff close behind) moves it in along its own line, never lifts it: the tilt stays
#     the player's; it waits for the land to stay (no pumping past a row of hillocks), its eye never inside the land on
#     the way in (where the way passes through it the eye is put in front at once), and stands in front of the land with
#     its line to the figure clear; the land gone, it goes back out no faster than its speed.
#   - No fixed least tilt over the local ground: walking up a slope the player tilts the camera below the figure's level
#     and it stands there at its distance, looking up the slope; over any land, at any tilt and zoom the player has, the
#     eye is never in the ground and the line to the figure is clear or the land's cut is on.
#   - The wheel comes in to about a body length off the figure, where it still turns freely; and it stops at the wall:
#     held in by a cliff, a notch out grows no zoom, and a notch in comes in at once.
#
#   ./run.sh --headless --script tests/third_person_camera_smoke.gd

const DT: float = 1.0 / 60.0
const TILT: float = 0.27
const SIZE: float = 36.0

var failed: bool = false

func run() -> void:
	thin_rule()
	hill_rule()
	cliff_rule()
	slope_rule()
	clear_rule()
	wheel_rule()
	wheel_floor_rule()
	close_rule()
	look_sign_rule()
	print("Third person camera smoke: %d checks" % checks_run)
	end_test(1 if failed else 0)

## A rig of its own, low behind the figure at the origin looking north (the camera south, +z), over level ground.
func low_rig(ground: Callable, solid: Callable = Callable()) -> OrbitRig:
	var rig := OrbitRig.new()
	root.add_child(rig)
	rig.third = true
	rig.least_pitch = CameraController.least_tilt(CameraController.THIRD_PERSON, false)
	rig.camera.h_offset = 0.0
	rig.land = ground
	rig.rock = solid
	rig.focus = Vector3(0.0, 0.7, 0.0)
	rig.pitch = TILT
	rig.camera.size = SIZE
	rig.yaw = 0.0
	rig.settle_keep()
	return rig

## Walks the rig's focus east `frames` frames (a reading of the land every frame), calling `each` with the frame first.
static func walk_rig(rig: OrbitRig, frames: int, each: Callable) -> void:
	for frame: int in range(frames):
		rig.focus.x += 0.4
		each.call(frame)
		rig.keep_ease(DT)
		rig.update_camera()

func thin_rule() -> void:
	var level: Callable = func(_x: float, _z: float, _feet: float) -> float: return 0.0
	var holder := Node3D.new()
	root.add_child(holder)
	# A tree on the line (a built or grown thing: not marked as land), and a side's rock pieces across it (a batch
	# marked as land, SightLand), both 6 out, standing well over the line.
	var box := BoxMesh.new()
	box.size = Vector3(2.0, 12.0, 2.0)
	var tree := MeshInstance3D.new()
	tree.mesh = box
	tree.position = Vector3(0.0, 6.0, 6.0)
	holder.add_child(tree)
	var rocks := MultiMeshInstance3D.new()
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = box
	var places: Array[Transform3D] = []
	for i: int in range(80):
		places.append(Transform3D(Basis.IDENTITY, Vector3(-40.0 + i * 1.5, 6.0, 7.0)))
	many.instance_count = places.size()
	var whole := AABB()
	for i: int in range(places.size()):
		many.set_instance_transform(i, places[i])
		whole = (places[i] * box.get_aabb()) if i == 0 else whole.merge(places[i] * box.get_aabb())
	rocks.multimesh = many
	BatchPoses.keep(rocks, places)
	rocks.set_meta("box", whole)
	SightLand.mark(rocks)
	holder.add_child(rocks)
	var sight := SightLand.new()
	var rig_box: Array = []
	# As the explorer asks (CameraController.rock_between()): the low camera leaves a side's pieces out.
	var solid: Callable = func(body: Vector3, from: Vector3, to: Vector3) -> float:
		var third: bool = (rig_box[0] as OrbitRig).third if not rig_box.is_empty() else true
		return sight.first(self, body, from, to, not third)
	var rig: OrbitRig = low_rig(level, solid)
	rig_box.append(rig)
	var eye: Vector3 = rig.camera.get_camera_transform().origin
	check(sight.first(self, rig.focus, rig.focus.lerp(eye, 0.05), eye) >= 0.0, "The rock pieces stand in the line from the camera to the figure")
	var moved: Dictionary = {"most": 0.0}
	walk_rig(rig, 120, func(_frame: int) -> void:
		tree.position.x = rig.focus.x
		moved["most"] = maxf(float(moved["most"]), maxf(1.0 - rig.keep_share, rig.keep_lift)))
	var still: bool = float(moved["most"]) == 0.0 and rig.keep_share == 1.0 and rig.keep_lift == 0.0
	check(still and rig.camera.size == SIZE and rig.pitch == TILT,
		"Low behind the figure, a tree and a side's rock pieces in the line move the camera no way (share %.2f, lift %.3f)" % [rig.keep_share, rig.keep_lift])
	# Looked down on from the high view the same pieces are land the camera keeps out of, as they always were.
	rig.third = false
	rig.pitch = 0.8
	rig.settle_keep()
	check(rig.keep_lift > 0.0 or rig.keep_share < 1.0, "From the high view the rock pieces still keep the camera out (lift %.3f, share %.2f)" % [
		rig.keep_lift, rig.keep_share])
	root.remove_child(rig)
	rig.free()
	root.remove_child(holder)
	holder.free()

## Measures the rig each frame (measure()): the nearest it stood, and how fast it came in, went out and tilted.
class Measure:
	var rig: OrbitRig
	var distance: float
	var least: float = INF
	var inwards: float = 0.0
	var outwards: float = 0.0
	var lift_speed: float = 0.0
	var share: float
	var lift: float
	## The frame the share first moved in, and the lift then.
	var came_in: int = -1
	var lift_came_in: float = 0.0
	var frame: int = 0

	func _init(of: OrbitRig, at: float) -> void:
		rig = of
		distance = at
		share = rig.keep_share
		lift = rig.keep_lift

	func measure() -> void:
		var moved: float = (rig.keep_share - share) * distance / DT
		inwards = maxf(inwards, -moved)
		outwards = maxf(outwards, moved)
		lift_speed = maxf(lift_speed, absf(rig.keep_lift - lift) / DT)
		least = minf(least, rig.keep_share * distance)
		if came_in < 0 and rig.keep_share < 1.0:
			came_in = frame
			lift_came_in = rig.keep_lift
		share = rig.keep_share
		lift = rig.keep_lift
		frame += 1

## Whether the line from the rig's eye to what it looks at stands clear of `ground` (sampled every 0.1 from the target's
## ThirdPersonCamera.FROM out), and how far over the ground the eye stands.
static func line_clear(rig: OrbitRig, ground: Callable) -> bool:
	var target: Vector3 = rig.look_point()
	var eye: Vector3 = rig.camera.get_camera_transform().origin
	var length: float = target.distance_to(eye)
	var along: float = ThirdPersonCamera.FROM
	while along <= length:
		var at: Vector3 = target.lerp(eye, along / length)
		if at.y < float(ground.call(at.x, at.z, 0.0)) - 0.01:
			return false
		along += 0.1
	return true

func hill_rule() -> void:
	# A hill across the line, 10 out and 30 high, on or off.
	var hill: Dictionary = {"on": false}
	var ground: Callable = func(_x: float, z: float, _feet: float) -> float:
		return 30.0 if bool(hill["on"]) and z >= 10.0 and z <= 16.0 else 0.0
	var rig: OrbitRig = low_rig(ground)
	var distance: float = float(rig.keep_asked()[1])
	var m := Measure.new(rig, distance)
	hill["on"] = true
	var first_moved: Array = [-1]
	var buried: Array = [0]
	walk_rig(rig, 240, func(frame: int) -> void:
		m.measure()
		var eye: Vector3 = rig.camera.get_camera_transform().origin
		if eye.y < float(ground.call(eye.x, eye.z, 0.0)):
			buried[0] += 1
		if first_moved[0] < 0 and (rig.keep_share < 1.0 or rig.keep_lift > 0.0):
			first_moved[0] = frame)
	check(rig.keep_lift == 0.0 and m.lift_speed == 0.0 and rig.pitch == TILT and rig.keep_share < 1.0,
		"A hill in the line moves the camera in (share %.2f) and never lifts it (lift %.3f, tilt %.2f)" % [rig.keep_share,
			rig.keep_lift, rig.pitch])
	check(line_clear(rig, ground) and rig.keeps(Vector3(rig.focus.x, 0.0, 0.0)), "In front of the hill its line to the figure is clear")
	check(float(first_moved[0]) * DT >= ThirdPersonCamera.IN_HOLD - DT * 2.0,
		"It waits for the hill to stay before it moves (%.2f s)" % (float(first_moved[0]) * DT))
	check(int(buried[0]) == 0, "On its way in the eye is never inside the hill (%d frames it was)" % int(buried[0]))
	# Gone: back, gently, to the distance the player set.
	hill["on"] = false
	walk_rig(rig, 400, func(_frame: int) -> void: m.measure())
	check(rig.keep_share == 1.0 and rig.keep_lift == 0.0 and rig.camera.size == SIZE and rig.pitch == TILT,
		"The hill gone, the camera is back at the distance and tilt the player set (share %.2f, lift %.3f)" % [rig.keep_share, rig.keep_lift])
	check(m.outwards <= ThirdPersonCamera.OUT_SPEED * distance + 0.01,
		"going back no faster than %.1f a second (%.2f)" % [ThirdPersonCamera.OUT_SPEED * distance, m.outwards])
	# A row of hillocks: in the line and out of it every 0.15 s, quicker than the hold; the camera does not pump.
	var pumped: Dictionary = {"most": 0.0}
	walk_rig(rig, 240, func(frame: int) -> void:
		hill["on"] = (frame / 9) % 2 == 0
		pumped["most"] = maxf(float(pumped["most"]), maxf(rig.keep_lift, 1.0 - rig.keep_share)))
	check(float(pumped["most"]) == 0.0, "A hill in and out of the line every 0.15 s does not move the camera (%.3f at the most)" % float(pumped["most"]))
	root.remove_child(rig)
	rig.free()

## A cliff close behind the figure, 5 out and far higher than any look clears: `on` puts it there.
static func cliff_of(state: Dictionary) -> Callable:
	return func(_x: float, z: float, _feet: float) -> float:
		return 400.0 if bool(state["on"]) and z >= 5.0 and z <= 40.0 else 0.0

func cliff_rule() -> void:
	var cliff: Dictionary = {"on": false}
	var ground: Callable = cliff_of(cliff)
	var rig: OrbitRig = low_rig(ground)
	var distance: float = float(rig.keep_asked()[1])
	cliff["on"] = true
	walk_rig(rig, 300, func(_frame: int) -> void: pass)
	var eye: Vector3 = rig.camera.get_camera_transform().origin
	check(rig.keep_lift == 0.0 and rig.pitch == TILT and eye.z < 5.0 and line_clear(rig, ground),
		"A cliff close behind: the camera comes in in front of it (eye %.2f out, the cliff 5), its tilt the player's (lift %.3f)" % [
			eye.z, rig.keep_lift])
	cliff["on"] = false
	walk_rig(rig, 400, func(_frame: int) -> void: pass)
	check(rig.keep_share == 1.0 and is_equal_approx(rig.camera.get_camera_transform().origin.distance_to(rig.look_point()), distance),
		"The cliff gone, the camera is back at its distance (share %.2f)" % rig.keep_share)
	root.remove_child(rig)
	rig.free()

## Walking up a slope (the land rising ahead, north, and falling behind, where the camera stands): the player tilts the
## camera under the figure's level, half as steep as the slope, and it stands there at its distance, looking up it.
func slope_rule() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 558
	var missed: int = 0
	var cases: int = 0
	for case: int in range(30):
		var grade: float = rng.randf_range(0.15, 0.7)
		var slope: Callable = func(_x: float, z: float, _feet: float) -> float: return -grade * z
		var rig: OrbitRig = low_rig(slope)
		var up: float = -atan(grade) * 0.5
		rig.pitch = clampf(up, rig.least_pitch, OrbitRig.PITCH_MOST)
		rig.camera.size = rng.randf_range(ThirdPersonCamera.CLOSEST, SIZE)
		rig.settle_keep()
		var eye: Vector3 = rig.camera.get_camera_transform().origin
		cases += 1
		if not (is_equal_approx(rig.pitch, up) and rig.keep_share == 1.0 and rig.keep_lift == 0.0 and eye.y < rig.look_point().y
				and eye.y > float(slope.call(eye.x, eye.z, 0.0))):
			missed += 1
		root.remove_child(rig)
		rig.free()
	check(missed == 0, "Up a slope the camera tilts under the figure's level and stands at its distance, looking up it (%d of %d did not)" % [
		missed, cases])

## Over rolling land and steep rises, at any turn, tilt and zoom third person has: the eye is never in the ground, and its
## line to the figure is clear or the rig says it does not keep it (the land's cut is then on).
func clear_rule() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5581
	var rolling: Callable = func(x: float, z: float, _feet: float) -> float:
		return 2.5 * sin(x * 0.21) + 2.0 * sin(z * 0.17 + 1.0) + 1.2 * sin((x + z) * 0.43)
	var inside: int = 0
	var hidden: int = 0
	var cases: int = 0
	for case: int in range(300):
		var rig: OrbitRig = low_rig(rolling)
		var x: float = rng.randf_range(-60.0, 60.0)
		var z: float = rng.randf_range(-60.0, 60.0)
		rig.focus = Vector3(x, float(rolling.call(x, z, 0.0)) + 0.7, z)
		rig.yaw = rng.randf_range(0.0, TAU)
		rig.pitch = rng.randf_range(rig.least_pitch, OrbitRig.PITCH_MOST)
		rig.camera.size = rng.randf_range(ThirdPersonCamera.CLOSEST, SIZE * 1.5)
		rig.settle_keep()
		var eye: Vector3 = rig.camera.get_camera_transform().origin
		cases += 1
		if eye.y < float(rolling.call(eye.x, eye.z, 0.0)):
			inside += 1
		elif not line_clear(rig, rolling) and rig.keeps(rig.focus - rig.follow_offset()):
			hidden += 1
		root.remove_child(rig)
		rig.free()
	check(inside == 0, "Over rolling land the eye never stands in the ground (%d of %d poses did)" % [inside, cases])
	check(hidden == 0, "and its line to the figure is clear, or the land's cut is on (%d of %d were neither)" % [hidden, cases])

func wheel_rule() -> void:
	var cliff: Dictionary = {"on": true}
	var rig: OrbitRig = low_rig(cliff_of(cliff))
	walk_rig(rig, 300, func(_frame: int) -> void: pass)
	var seen: float = rig.seen_size()
	check(rig.keep_share < 1.0, "Held in by the cliff (share %.2f)" % rig.keep_share)
	for _notch: int in range(5):
		rig.wheel(true)
		rig.update_camera()
		walk_rig(rig, 30, func(_frame: int) -> void: pass)
	check(rig.camera.size == SIZE and absf(rig.seen_size() - seen) < 0.05,
		"Five notches out against the cliff grow no zoom: %.2f, seen %.2f (was %.2f seen, %.1f set)" % [rig.camera.size,
			rig.seen_size(), seen, SIZE])
	rig.wheel(false)
	rig.update_camera()
	check(rig.seen_size() < seen - 0.01 and rig.keep_share == 1.0,
		"and one notch in comes in at once (seen %.2f, was %.2f)" % [rig.seen_size(), seen])
	# Over open land the wheel goes out as it always did.
	cliff["on"] = false
	walk_rig(rig, 400, func(_frame: int) -> void: pass)
	var before: float = rig.camera.size
	rig.wheel(true)
	check(is_equal_approx(rig.camera.size, before / 0.9), "Over open land a notch out goes out (%.2f to %.2f)" % [before, rig.camera.size])
	root.remove_child(rig)
	rig.free()

func wheel_floor_rule() -> void:
	for low: bool in [false, true]:
		var rig: OrbitRig = low_rig(cliff_of({"on": true}))
		rig.third = low
		rig.camera.size = rig.closest() * 1.25
		rig.keep_share = 0.5
		var seen: float = rig.seen_size()
		rig.drop_held()
		check(rig.camera.size >= rig.closest() - 0.001 and is_equal_approx(rig.seen_size(), seen),
			"Held near by the land, the zoom taken from the eye is no nearer than the wheel's limit, and the eye stays (third %s: %.2f of %.2f, seen %.2f, was %.2f)" % [
				low, rig.camera.size, rig.closest(), rig.seen_size(), seen])
		rig.wheel(false)
		check(rig.camera.size >= rig.closest() - 0.001, "and a notch in from there keeps the limit (third %s: %.2f)" % [low, rig.camera.size])
		root.remove_child(rig)
		rig.free()

func look_sign_rule() -> void:
	var level: Callable = func(_x: float, _z: float, _feet: float) -> float: return 0.0
	var rig: OrbitRig = low_rig(level)
	var eyes := FirstPersonView.new()
	root.add_child(eyes)
	for inverted: bool in [false, true]:
		rig.invert_y = inverted
		eyes.invert_y = inverted
		rig.invert_x = inverted
		eyes.invert_x = inverted
		rig.pitch = 0.5
		eyes.pitch = 0.0
		rig.yaw = 0.0
		eyes.yaw = 0.0
		rig.turn_by(Vector2(10.0, -10.0))
		eyes.turn(Vector2(10.0, -10.0))
		check((eyes.pitch < 0.0) == inverted and (rig.pitch > 0.5) == inverted,
			"Mouse forward looks up, and down with Y inverted, by the eyes and by the orbit camera (inverted %s: %.3f, %.3f)" % [inverted, eyes.pitch, rig.pitch])
		check((eyes.yaw > 0.0) == inverted and (rig.yaw > 0.0) == inverted,
			"Mouse right turns right, and left with X inverted, in both (inverted %s: %.3f, %.3f)" % [inverted, eyes.yaw, rig.yaw])
	for made: Node3D in [rig, eyes]:
		root.remove_child(made)
		made.free()

## The wheel comes in to about a body length off the figure (SightCone.MIDDLE's figure is 1.8 high), and there the player
## turns it round and tilts it from under the figure's level to the steepest over level ground, the eye always out of it.
func close_rule() -> void:
	var level: Callable = func(_x: float, _z: float, _feet: float) -> float: return 0.0
	var rig: OrbitRig = low_rig(level)
	for _notch: int in range(80):
		rig.wheel(false)
	rig.settle_keep()
	# camera.size is the height seen at the figure: the figure (1.8 high) fills half of it or more.
	check(rig.camera.size <= 2.0 * 1.8, "Zoomed all the way in the figure fills half the picture or more (%.2f seen)" % rig.camera.size)
	var stuck: int = 0
	for step: int in range(48):
		rig.yaw = TAU * float(step) / 48.0
		rig.pitch = lerpf(rig.least_pitch, OrbitRig.PITCH_MOST, float(step % 8) / 7.0)
		rig.settle_keep()
		var eye: Vector3 = rig.camera.get_camera_transform().origin
		if eye.y < 0.0 or rig.keep_lift != 0.0:
			stuck += 1
	check(stuck == 0 and rig.least_pitch < 0.0,
		"and turns all the way round at every tilt from %.2f (under level) to the steepest, never in the ground (%d were)" % [
			rig.least_pitch, stuck])
	root.remove_child(rig)
	rig.free()
