class_name OrbitRig
extends Node3D

signal room_context_requested(screen_position: Vector2)
signal middle_clicked(point: Vector2)
signal zoom_requested(wanted_size: float, was_size: float)
var pointer: CameraPointer
var room_context_enabled: bool = false
var look: MouseLook = null
var touchpad_gestures: bool = true
var alt_left_orbit: bool = true
var touchpad_pan_speed: float = 1.0
var _drag: MouseButton = MOUSE_BUTTON_NONE
var _drag_alt: bool = false
var _drag_ended: bool = false
var _drag_dragged: bool = false
var _drag_at := Vector2.ZERO
var _drag_motion := Vector2.ZERO
var _drag_path: float = 0.0
const CONTEXT_DRAG_THRESHOLD: float = 6.0

var camera := Camera3D.new()
var follow_target: Node3D
var follow_enabled: bool = false
## How far over the feet of what it follows the camera looks, at full size (follow_offset()).
const FOLLOW_OFFSET := Vector3(0, 0.7, 0)
const FOLLOW_RESPONSE: float = 12.0
const FOLLOW_RESPONSE_NEAR: float = 22.0
const FOLLOW_NEAR_SIZE: float = 21.0
const FOLLOW_FAR_SIZE: float = 36.0
const ZOOM_RATE: float = 23.0
const ZOOM_THERE: float = 0.005
const PACE_LEAD_MAX_ROOMS: float = 0.4
const PACE_LEAD_SECONDS: float = 0.12
const PACE_LEAD_RATE: float = 8.0
const PACE_FOLLOW_RATE: float = 8.0
const PACE_TETHER_ROOMS: float = 0.45
const VIEW_SHARE_MOST: float = 0.3
const VIEW_HOLD_RATE: float = 6.0
var follow_tighten: bool = true
var zoom_settled: bool = true
var _zoom_goal: float = -1.0
var pace_velocity := Vector3.ZERO
var pace_smooth_enabled: bool = true
var _pace_lead := Vector3.ZERO
var _view_hold: float = 0.0
var body_step := Vector3.ZERO
## The closest the wheel takes the high view, at full size (room_scale); third person's is ThirdPersonCamera.CLOSEST
## (closest()).
const CLOSEST: float = 8.0
var focus := Vector3(0, 0.4, 0)
## How large the rooms the camera is on are drawn, as the explorer eases it (MapExplorer.view_scale()): 1,
## but in a smaller room -- a miniature's -- where the point it looks at over the figure it follows and the
## closest the wheel goes are as much smaller. At 8 the wheel's floor stood above a miniature's framing, and
## a turn in zoomed the camera out.
var room_scale: float = 1.0
## A glide under way (glide()): where the focus started, how long it takes, and how long it has run.
var _glide_from := Vector3.ZERO
var _glide_seconds: float = 0.0
var _glide_time: float = 0.0
var yaw: float = 0.0
var pitch: float = 0.8
var pan_bounds := Rect2(-40, -40, 80, 80)
var max_zoom: float = 52.0
var mouse_sensitivity: float = 1.0
var invert_x: bool = false
var invert_y: bool = false
var wheel_zoom_speed: float = 1.0
## Where the map camera's pace would have the view look instead of at what it follows, on the
## ground, and how much of the view it has: 0 looks at the focus, as the camera always did, and 1 at
## `pace_look`. It applies only while following; TravelZoom works both out.
var pace_look := Vector3.ZERO
var pace_weight: float = 0.0
## How far the camera sees: the land made from the world surface reaches the horizon and its
## mountains stand far off, as for the first-person camera (FirstPersonView). It was the width of the
## view when the map was only the rooms round the character.
const FAR: float = 12000.0

# --- Kept out of the land (MAPEDIT.12, FIX.80; the user, 2026-10-05: "Keep camera out") ---
# Turned towards a slope the camera stood inside the mountain, where the land is an empty shell, and a mountain
# between the camera and the character hid the character. (Third person: moved in only, never lifted -- kept()'s `low`, ThirdPersonCamera.) Where the land stands in the line from what the camera
# looks at to where the angle and the zoom would put it, the camera is lifted over it (a steeper angle about the same
# point, the turn left as the player set it), and where the steepest angle is not enough it is moved in towards the
# character, in front of the land. Neither changes `pitch` or `camera.size`, which are the player's: they are what
# the camera returns to as the land gets out of the way.
#
# What is in the way (kept()): the drawn ground (`land`) higher than the line less a clearance, anywhere from KEEP_FROM
# off what the camera looks at to the eye; and the rock that stands as land and is in no height (`rock`: cliff faces,
# the rock over a cave, a footprint's ground; SightLand) crossing that lowered line. The ground is read once a reading
# along the line's track, at points close enough that a crest of the land does not stand between two (kept_points());
# the rock is asked by its own triangles.
#
# How it moves: what the land asks for is eased in quickly (KEEP_TAKE) and given back slowly (KEEP_RELEASE), so a crest
# swinging into the line swings the camera up rather than throwing it; a cut (a relocation, follow() with `snap`,
# settle_keep()) takes it at once. While it is on the way the eye itself is held out: where the eye as it stands is
# under the ground, or rock stands between it and where it is going, what is asked is taken at once.
## The drawn ground at the world's (x, z): (x, z, feet) -> y, for what stands on the ground at the height `feet`; NAN
## where there is none to keep out of. Unset, the camera is put where the angle and the zoom say, as it always was.
var land: Callable = Callable()
## The rock that stands as land on a line, for a camera looking at `body`: (body, from, to) -> how far along the line
## from `from` to `to` it first stands (0 to 1), negative for none (SightLand.first()). Unset, only the ground is read.
var rock: Callable = Callable()
## How far over the land the line of sight is kept, at full size, and how far from what the camera looks at the land
## is looked at from (what it stands on is not in the way).
const KEEP_CLEAR: float = 0.7
const KEEP_FROM: float = 1.5
## How far to either side of the line the ground is read too, at full size, so that a corner of land clipped by the line
## between two points is found (widen()). They are read only where the ground on the line stands within KEEP_LIP (12)
## of it or higher: a corner beside it clips the line only if it rises over the line from there, and ground further under
## the line than the lip of a cliff (KEEP_LIP, as for the in-between points of kept()) is not taken to (8223's plateau
## stands 10 over the ground beside it; 6, KEEP_NEAR, let it through). Read against the line the centre's reading lifted
## the camera to, not the player's: under the player's line in the mountains every point stood within the lip, and a
## reading read the ground 2.4 times as often (FIX.357).
const KEEP_SIDE: float = 1.0
## How much of the clearance is asked for per unit off what the camera looks at: none at its feet, all of it soon.
const KEEP_CLEAR_RISE: float = 0.25
## The points of the ground under the line: each KEEP_STEP_SHARE of its distance past the one before, KEEP_STEP at the
## most (at full size), and KEEP_SAMPLES of them at the most: past what those reach (100 out; the game's zoom is 46)
## the points stand further apart by as much. 3ccd6f69's 25 points, each a fifth further out, stood 9 apart 47 out,
## and a crest between two of them hid the body (15258 zoomed out twice, tests/camera_keep_out_smoke.gd). By a share
## of the distance near the target whatever the zoom, since a point takes the next one's height (kept()): spaced
## evenly, zoomed out to 400 they stood 29 apart, the point 1.5 out took the height of the ground 31 out, and a rise
## of a few units behind the character -- a street of the Grey Havens -- lifted the camera to its steepest
## (tests/local_spaces_smoke.gd's picks at 1191 saw it).
## 1.1 apart, not 1.6, since the ed9eac7a bake (2026-10-21): the fine land's steep crests stood up to 1.5 over the two
## points either side of them, and the line to the body passed 0.8 under one at 15260 (tests/camera_keep_out_smoke.gd);
## KEEP_SAMPLES rose with it so a line zoomed out twice (92) is still read at that spacing.
const KEEP_STEP_SHARE: float = 0.15
const KEEP_STEP: float = 1.1
const KEEP_SAMPLES: int = 96
## Of those, every KEEP_COARSE-th is always read; the ones between two of them only where the ground at either stands
## within KEEP_NEAR (at full size) of the line. So a crest is found where it is wider than a step, and, where the line
## passes more than KEEP_NEAR over the ground either side of it, where it is wider than KEEP_COARSE steps (3.3). Where the
## land rises fast (KEEP_FAST) between two of them, or between either and the next one out, a cliff stands there, whose
## top edge can stand higher than KEEP_NEAR over both: those between are read where the line passes within KEEP_LIP of
## them. At 7645 (zoomed out twice, pitch 0.25, yaw 0.52) the line passed 0.78 under the lip of 7828's plateau at its
## 13-unit cut, 82 out, between two points 94.2 and 95.2 high, 6.2 under the line (FIX.255). What can stand unseen is a
## blade narrower than KEEP_COARSE steps, higher than KEEP_NEAR over the ground on both its sides, and with no fast rise
## from one of them to the next or higher than KEEP_LIP. Every
## point read (measured 2026-10-08) a reading was 2.6 to 3.3 ms, over the 1.0 to 2.7 of the 25 points before; so, 1.2
## to 2.5.
const KEEP_COARSE: int = 3
const KEEP_NEAR: float = 6.0
## The rise per unit along between two of the points always read over which the land rises fast: a face, not a slope
## (GroundWays.FACE_GRADE's 1.6, a little less).
const KEEP_FAST: float = 1.5
## How far over a cliff's top edge stands at the most, over the points read either side of it (at full size).
const KEEP_LIP: float = 12.0
## How many times the line is tried as the camera is lifted, and the angle to spare a lift is given so that the next
## finds it clear; and how many times the lift is halved towards the least that clears the rock.
const KEEP_PASSES: int = 4
## How many times the line is lifted and tried again after the ground beside it is read; past that, the higher lift is
## taken and the line is not tried again (FIX.357).
const KEEP_RESOLVES: int = 2
const KEEP_SPARE: float = 0.01
const KEEP_HALVINGS: int = 5
## The steepest the high view is lifted to: the steepest the player can set. At every tilt the land lifts it first and
## moves it in only past this. Third person is never lifted (`third`, kept()'s `low`; FIX.558 replaced the "stop + rise"
## of 2026-11-18 there: lifted, the camera could not be lowered to look up a slope).
const KEEP_STEEPEST: float = 1.35
## Whether the camera is third person's (CameraController.THIRD_PERSON outdoors, FEAT.291; CameraController sets it with
## the view mode, not the tilt): it follows the low camera's rules (ThirdPersonCamera) at every tilt -- the land moves it
## in along its line and never lifts it, it may stand anywhere its own spot is clear, below the figure's level too, a
## side's rock pieces are faded rather than avoided, and what the land asks while walking is eased calmly.
var third: bool = false
## The nearest the high view is moved in to, at full size (third person's: ThirdPersonCamera.FROM).
const KEEP_NEAREST: float = 4.0
## Under how much of a whole share the land is taken to hold the eye in (held(): the wheel stops there).
const HELD: float = 0.005
## How fast what the land asks for is taken (the share of what is left, a second: nine tenths in 0.2 s), and within
## what of it the camera is there.
const KEEP_TAKE: float = 12.0
const KEEP_THERE: float = 0.002
## How fast the lift and the move in are given back, a second: radians, and the share of the distance.
const KEEP_RELEASE: float = 1.2
const KEEP_RELEASE_SHARE: float = 0.8
## How far what the camera looks at may move, at full size, before the land is read again while the angle and the zoom
## stand, and after how many frames it is read again anyway (rooms are built and the land moves under a camera that
## stands): the reading is the dear part, 1 to 2 ms on the Redhorn (keep_reads, keep_usec).
const KEEP_STALE_MOVE: float = 0.35
const KEEP_STALE_FRAMES: int = 30
## The flattest and the steepest the player tilts the camera to (right-drag): the high view's PITCH_LEAST outdoors
## (FEAT.291; the "shoulder" pictures stood at 0.16), and the old 0.25 under a roof or in an instance, which
## CameraController sets (`least_pitch`); third person's is ThirdPersonCamera.PITCH_LEAST, under the figure's level.
const PITCH_LEAST: float = 0.14
const PITCH_LEAST_COVERED: float = 0.25
const PITCH_MOST: float = 1.35
var least_pitch: float = PITCH_LEAST
## The lift (radians over `pitch`) and the share of the distance as applied, and as the land last asked for.
var keep_lift: float = 0.0
var keep_share: float = 1.0
var _keep_want := Vector2(0.0, 1.0)
var _keep_for: Array = []
var _keep_at := Vector3.ZERO
var _keep_frame: int = -1000
## Whether what the camera looked at stood under the land at the last reading (kept() asks nothing there).
var _keep_buried: bool = false
## How far from a body the camera may look and still be keeping the line to it (keeps()), at full size.
const KEEP_ON: float = 2.0
## Whether what the land asks for is taken at once at the next reading: a cut.
var _keep_cut: bool = true
## The low camera's (ThirdPersonCamera, FEAT.309): what the land asked for that it took, once asked a while, and how long
## the land has asked for more (`_keep_asking_in`) or for less than that.
var _keep_goal := Vector2(0.0, 1.0)
var _keep_asking: float = 0.0
var _keep_asking_in: bool = false
## Whether the land, at the last reading, stood in the line even with the camera at the nearest it comes in to.
var _keep_blocked: bool = false
## Whether the player turned, tilted or zoomed since the last reading (turn_by(), wheel()): third person then takes what
## the land asks without the hold that keeps a walk past hillocks calm.
var _keep_player: bool = false
## How many times the land was read (a reading is KEEP_SAMPLES points at most and a few lines through the rock), the
## microseconds that took, and how many times the eye on its way was found in the land and what was asked taken at once.
var keep_reads: int = 0
var keep_usec: int = 0
var keep_snaps: int = 0

func _init() -> void:
	HeldNodes.own(self)

func _ready() -> void:
	add_child(camera)
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.fov = 40.0
	camera.size = 20.0
	camera.h_offset = -3.0
	camera.far = FAR
	camera.current = true
	get_viewport().size_changed.connect(update_camera)
	update_camera()

func reset() -> void:
	follow_enabled = false
	pace_weight = 0.0
	pace_velocity = Vector3.ZERO
	body_step = Vector3.ZERO
	_view_hold = 0.0
	_pace_lead = Vector3.ZERO
	_zoom_goal = -1.0
	_glide_seconds = 0.0
	focus = Vector3(0, 0.4, 0)
	yaw = 0.0
	pitch = 0.8
	camera.size = 20.0
	camera.h_offset = -3.0
	_keep_cut = true
	update_camera()

## Follows `target`, easing onto it (FOLLOW_RESPONSE), or with `snap` there at once: a cut. Either takes over
## from a glide under way.
func follow(target: Node3D, snap: bool = false) -> void:
	if not snap and target != follow_target:
		focus = kept_in_view(focus)
		_view_hold = 0.0
	follow_target = target
	follow_enabled = true
	_glide_seconds = 0.0
	if snap:
		focus = target.global_position + follow_offset()
		_view_hold = 1.0
		pace_weight = 0.0
		_pace_lead = Vector3.ZERO
		_zoom_goal = -1.0
		_keep_cut = true
		update_camera()

## Follows `target` from where the camera looks now, and is on it after `seconds` whatever the distance,
## starting and ending gently (smoothstep): the camera's way to a room jumped to by a way of the map drawn as
## an arrow, which cut there at once as a relocation does ("Following an arrow-connected exit is instant, no
## camera delay", the user, 2026-09-30). A target that moves meanwhile is followed where it goes.
func glide(target: Node3D, seconds: float) -> void:
	_glide_from = kept_in_view(focus)
	_view_hold = 0.0
	follow(target)
	_pace_lead = Vector3.ZERO
	_glide_seconds = maxf(seconds, 0.001)
	_glide_time = 0.0

## Whether a glide is under way.
func gliding() -> bool:
	return _glide_seconds > 0.0

func zoom_easing() -> bool:
	return _zoom_goal > 0.0 and absf(camera.size - _zoom_goal) > ZOOM_THERE

func zoom_target() -> float:
	return _zoom_goal if _zoom_goal > 0.0 else camera.size

func pace_lead() -> Vector3:
	return _pace_lead

func ease_zoom_to(size: float) -> void:
	_zoom_goal = clampf(size, closest(), max_zoom)

func snap_zoom(size: float) -> void:
	_zoom_goal = -1.0
	camera.size = size
	update_camera()

## How near the focus must be to the point over what the camera follows for the camera to be at rest (at_rest()).
const REST_DISTANCE: float = 0.01

## Whether the camera stands where it is going (the capture console's camera_settled, FEAT.355): no glide under way, the
## land's keep eased in, and the focus on the point over what it follows.
func at_rest() -> bool:
	if gliding() or zoom_easing() or not zoom_settled or _pace_lead.length() > REST_DISTANCE \
			or keep_lift != _keep_want.x or keep_share != _keep_want.y:
		return false
	if follow_enabled and is_instance_valid(follow_target):
		return focus.distance_to(follow_target.global_position + follow_offset()) < REST_DISTANCE
	return true

## The point over what the camera follows that it looks at: FOLLOW_OFFSET, lower in a smaller room.
func follow_offset() -> Vector3:
	return FOLLOW_OFFSET * room_scale

func follow_response() -> float:
	if third or not follow_tighten:
		return FOLLOW_RESPONSE
	return clampf(remap(camera.size / maxf(room_scale, 0.001), FOLLOW_NEAR_SIZE, FOLLOW_FAR_SIZE, FOLLOW_RESPONSE_NEAR, FOLLOW_RESPONSE), FOLLOW_RESPONSE, FOLLOW_RESPONSE_NEAR)

func resume_follow() -> void:
	follow_enabled = is_instance_valid(follow_target)

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(delta: float) -> void:
	FrameBudget.begin(&"world.camera_rig")
	process_frame_work(delta)
	FrameBudget.end(&"world.camera_rig")

func process_frame_work(delta: float) -> void:
	var changed: bool = keep_lift != _keep_want.x or keep_share != _keep_want.y
	keep_ease(delta)
	if _zoom_goal > 0.0:
		camera.size = lerpf(camera.size, _zoom_goal, 1.0 - exp(-ZOOM_RATE * delta))
		if absf(camera.size - _zoom_goal) <= ZOOM_THERE:
			camera.size = _zoom_goal
			_zoom_goal = -1.0
		changed = true
	if follow_enabled and is_instance_valid(follow_target):
		var desired: Vector3 = follow_target.global_position + follow_offset() + (body_step if holds_view() else Vector3.ZERO)
		_view_hold = lerpf(_view_hold, 1.0, 1.0 - exp(-VIEW_HOLD_RATE * delta)) if holds_view() else 0.0
		if _glide_seconds > 0.0:
			_glide_time += delta
			var through: float = clampf(_glide_time / _glide_seconds, 0.0, 1.0)
			focus = _glide_from.lerp(desired, smoothstep(0.0, 1.0, through))
			if through >= 1.0:
				_glide_seconds = 0.0
		elif not third and follow_tighten and pace_smooth_enabled and pace_velocity.length() > 0.5:
			var flat_vel := Vector3(pace_velocity.x, 0.0, pace_velocity.z)
			var max_lead: float = PACE_LEAD_MAX_ROOMS * Grid.SIZE * room_scale
			var want_lead: Vector3 = (flat_vel * PACE_LEAD_SECONDS).limit_length(max_lead)
			_pace_lead = _pace_lead.lerp(want_lead, 1.0 - exp(-PACE_LEAD_RATE * delta))
			var goal: Vector3 = desired + _pace_lead
			focus += flat_vel * delta
			focus = focus.lerp(goal, 1.0 - exp(-PACE_FOLLOW_RATE * delta))
			var off := Vector2(focus.x - goal.x, focus.z - goal.z)
			var tether: float = PACE_TETHER_ROOMS * Grid.SIZE * room_scale
			if off.length() > tether:
				off = off.normalized() * tether
				focus.x = goal.x + off.x
				focus.z = goal.z + off.y
		else:
			if _pace_lead.length() > 0.0:
				_pace_lead = _pace_lead.lerp(Vector3.ZERO, 1.0 - exp(-PACE_LEAD_RATE * delta))
				if _pace_lead.length() < 0.005:
					_pace_lead = Vector3.ZERO
			focus = focus.lerp(desired + _pace_lead, 1.0 - exp(-follow_response() * delta))
		update_camera()
	else:
		_pace_lead = Vector3.ZERO
		_view_hold = 0.0
		if changed:
			update_camera()

## Moves the lift and the share towards what the land last asked for: quickly where it asks for more (KEEP_TAKE),
## slowly where it asks for less (KEEP_RELEASE).
func keep_ease(delta: float) -> void:
	if third:
		keep_calm(delta)
		return
	_keep_goal = _keep_want
	_keep_asking = 0.0
	var take: float = 1.0 - exp(-KEEP_TAKE * delta)
	if keep_lift < _keep_want.x:
		keep_lift = lerpf(keep_lift, _keep_want.x, take)
		if _keep_want.x - keep_lift < KEEP_THERE:
			keep_lift = _keep_want.x
	else:
		keep_lift = maxf(_keep_want.x, keep_lift - KEEP_RELEASE * delta)
	if keep_share > _keep_want.y:
		keep_share = lerpf(keep_share, _keep_want.y, take)
		if keep_share - _keep_want.y < KEEP_THERE:
			keep_share = _keep_want.y
	else:
		keep_share = minf(_keep_want.y, keep_share + KEEP_RELEASE_SHARE * delta)

## The low camera's easing (ThirdPersonCamera): what the land asks for is taken only once it has asked for more for
## IN_HOLD, or for less for OUT_HOLD (a row of hillocks walked past does not pump the camera), and the lift and the share
## ease to what was taken, no faster than the speeds there, so the camera never jumps in or out. It rises first: it
## comes in only once it is lifted as far as was taken, and on the way back it goes out before it comes down.
func keep_calm(delta: float) -> void:
	var same: float = ThirdPersonCamera.SAME
	var more: bool = _keep_want.x > _keep_goal.x + same or _keep_want.y < _keep_goal.y - same
	var less: bool = not more and (_keep_want.x < _keep_goal.x - same or _keep_want.y > _keep_goal.y + same)
	if more or less:
		if more != _keep_asking_in:
			_keep_asking = 0.0
			_keep_asking_in = more
		_keep_asking += delta
		if _keep_asking >= (ThirdPersonCamera.IN_HOLD if more else ThirdPersonCamera.OUT_HOLD):
			_keep_goal = _keep_want
			_keep_asking = 0.0
	else:
		_keep_goal = _keep_want
		_keep_asking = 0.0
	if _keep_goal.x > keep_lift or keep_share >= _keep_goal.y - same:
		keep_lift = calm_step(keep_lift, _keep_goal.x, delta, _keep_goal.x > keep_lift, ThirdPersonCamera.LIFT_IN_SPEED,
			ThirdPersonCamera.LIFT_OUT_SPEED)
	if _keep_goal.y > keep_share or keep_lift >= _keep_goal.x - same:
		keep_share = calm_step(keep_share, _keep_goal.y, delta, _keep_goal.y < keep_share, ThirdPersonCamera.IN_SPEED,
			ThirdPersonCamera.OUT_SPEED)

## `now` eased towards `goal` over `delta` seconds: going `inwards` (more lift, a nearer share) at the low camera's
## IN_RATE and no faster than `in_speed` a second, else at OUT_RATE and `out_speed`; there within KEEP_THERE.
static func calm_step(now: float, goal: float, delta: float, inwards: bool, in_speed: float, out_speed: float) -> float:
	var rate: float = ThirdPersonCamera.IN_RATE if inwards else ThirdPersonCamera.OUT_RATE
	var most: float = (in_speed if inwards else out_speed) * delta
	var moved: float = now + clampf((goal - now) * (1.0 - exp(-rate * delta)), -most, most)
	return goal if absf(goal - moved) < KEEP_THERE else moved

## Puts the camera where the land asks at once, with no easing: after a cut, and for whoever reads the pose now.
## What the last reading of the land was for: the target and the distance; [] before any (camera_keep_out_smoke's measure).
func keep_asked() -> Array:
	return [] if _keep_for.size() < 3 else [_keep_at, float(_keep_for[2])]

func settle_keep() -> void:
	_zoom_goal = -1.0
	_keep_cut = true
	_keep_for = []
	update_camera()

func look_point() -> Vector3:
	if not follow_enabled or pace_weight <= 0.0:
		return kept_in_view(focus)
	return kept_in_view(focus.lerp(Vector3(pace_look.x, focus.y, pace_look.z), clampf(pace_weight, 0.0, 1.0)))

func holds_view() -> bool:
	return follow_enabled and follow_tighten and not third and _glide_seconds <= 0.0 and is_instance_valid(follow_target)

func kept_in_view(point: Vector3) -> Vector3:
	if _view_hold <= 0.0 or not holds_view() or not is_inside_tree():
		return point
	var body: Vector3 = follow_target.global_position + body_step + follow_offset()
	var right := Vector3(cos(yaw), 0.0, -sin(yaw))
	var back := Vector3(sin(yaw), 0.0, cos(yaw))
	var window: Vector2 = get_viewport().get_visible_rect().size
	var half_high: float = distance_for(camera.size) * keep_share * tan(deg_to_rad(camera.fov) * 0.5)
	var half_wide: float = half_high * window.x / maxf(window.y, 1.0)
	var half_deep: float = half_high / maxf(sin(pitch), 0.1)
	var off: Vector3 = body - point
	var across: float = off.dot(right)
	var deep: float = off.dot(back)
	var pull: Vector3 = right * (across - eased_within(across, half_wide * VIEW_SHARE_MOST)) \
		+ back * (deep - eased_within(deep, half_deep * VIEW_SHARE_MOST))
	return point + pull * _view_hold

static func eased_within(value: float, most: float) -> float:
	var share: float = value / maxf(most, 0.001)
	return value / sqrt(sqrt(1.0 + share * share * share * share))

## Makes where the camera looks now the focus, and gives the pace no more of the view, so that
## whatever takes the camera next -- a pan, a fight's middle -- starts from what is on the screen
## rather than jumping to the character.
func fold_look() -> void:
	focus = look_point()
	_view_hold = 0.0
	pace_weight = 0.0
	_pace_lead = Vector3.ZERO

func align_north() -> void:
	align_yaw(0.0)

func align_yaw(angle: float) -> void:
	yaw = angle
	update_camera()

func toggle_projection() -> void:
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL if camera.projection == Camera3D.PROJECTION_PERSPECTIVE else Camera3D.PROJECTION_PERSPECTIVE
	update_camera()

## The size the picture is really seen at: the player's zoom (camera.size), less where the land has moved the eye in
## (keep_share). What follows how far the eye is (the distance dial) reads this, not camera.size: with a cliff behind the
## figure the wheel grew the size while the eye stood still, and the trees ahead shrank (the user at 118008, 2026-11-17).
func seen_size() -> float:
	return camera.size * keep_share

func update_camera() -> void:
	# Match vertical framing at the orbit target in either projection. A modest
	# field of view provides depth without wide-angle stretching; zoom dollies.
	var distance: float = distance_for(camera.size)
	camera.far = maxf(FAR, distance + camera.size * 2.0 + 80.0)
	var target: Vector3 = look_point()
	keep_out(target, distance)
	var angle: float = pitch + keep_lift
	camera.position = target + Vector3(sin(yaw) * cos(angle), sin(angle), cos(yaw) * cos(angle)) * distance
	camera.look_at(target)
	if keep_share < 1.0:
		# Moved in: the eye as drawn (the node and its h_offset and v_offset) comes in along its own line to the
		# target, the view turned no way, so what it looks at stays where it was on the screen.
		var eye: Vector3 = camera.position + camera.basis.x * camera.h_offset + camera.basis.y * camera.v_offset
		camera.position += (target - eye) * (1.0 - keep_share)

## How far the eye stands from what it looks at for a camera.size of `size` in this window.
func distance_for(size: float) -> float:
	var viewport_size: Vector2 = get_viewport().get_visible_rect().size
	var aspect: float = viewport_size.x / maxf(viewport_size.y, 1.0)
	# Preserve horizontal room coverage when a tall window expands vertically.
	return size / (2.0 * tan(deg_to_rad(camera.fov) / 2.0)) * maxf(1.0, 1.6 / aspect)

## A notch of the wheel, out or in. The wheel stops at the wall (the user at 118008, 2026-11-18, a cliff behind:
## "stop + rise"): while the land holds the eye short of the player's zoom (held()), a notch out changes nothing, and
## a notch out that the land would hold short goes only as far as the land lets the eye go (kept() at the new zoom: a
## lift is the land's answer and is seen; a move in is not, and is not taken). A notch in starts from where the eye
## stands, what the land took off the zoom dropped first (drop_held()). So no notch is spent where nothing is seen.
func _zoom_out_to(wanted_size: float, base_size: float) -> float:
	if held():
		return base_size
	var size: float = minf(max_zoom, wanted_size)
	if land.is_valid() and size > base_size:
		var target: Vector3 = look_point()
		var distance: float = distance_for(size)
		var asked: Vector2 = kept(target, target.y - follow_offset().y, yaw, pitch, distance, room_scale,
			Vector2(camera.h_offset, camera.v_offset), land, rock, true, keep_nearest_for(third, distance, room_scale), third)
		size = maxf(base_size, size * asked.y)
	return size

func _apply_wheel_target(wanted: float, was: float) -> void:
	if zoom_requested.get_connections().size() > 0:
		if not is_equal_approx(wanted, was):
			zoom_requested.emit(wanted, was)
		return
	camera.size = wanted

func wheel(out: bool) -> void:
	_keep_player = true
	var step: float = pow(0.9, clampf(wheel_zoom_speed, 0.5, 2.0))
	var was: float = zoom_target()
	var wanted: float = was
	if not out:
		drop_held()
		was = zoom_target()
		wanted = minf(was, maxf(closest(), was * step))
	else:
		wanted = _zoom_out_to(was / step, was)
	_apply_wheel_target(wanted, was)

func scale_zoom(factor: float) -> void:
	var clamped_factor: float = clampf(factor, 0.5, 2.0)
	if is_equal_approx(clamped_factor, 1.0):
		return
	_keep_player = true
	var was: float = zoom_target()
	var wanted: float = was
	if clamped_factor > 1.0:
		drop_held()
		was = zoom_target()
		wanted = minf(was, maxf(closest(), was / clamped_factor))
	else:
		wanted = _zoom_out_to(was / clamped_factor, was)
	_apply_wheel_target(wanted, was)

## The closest the wheel takes the camera in the room it is on: third person's about a body length off the figure
## (ThirdPersonCamera.CLOSEST), the high view's CLOSEST.
func closest() -> float:
	return (ThirdPersonCamera.CLOSEST if third else CLOSEST) * room_scale

## How far over the land the eye and its line are kept, at full size: third person's ThirdPersonCamera.CLEAR, the high
## view's KEEP_CLEAR.
static func clear_for(low: bool) -> float:
	return ThirdPersonCamera.CLEAR if low else KEEP_CLEAR

## Whether the land holds the eye in, short of the player's zoom, or is about to (HELD: a share off whole).
func held() -> bool:
	return minf(keep_share, _keep_want.y) < 1.0 - HELD

func drop_held() -> void:
	if keep_share >= 1.0 or keep_share <= 0.0:
		return
	_zoom_goal = -1.0
	var share: float = clampf(closest() / maxf(camera.size, 0.001), keep_share, 1.0)
	camera.size *= share
	keep_share = minf(1.0, keep_share / share)
	_keep_want.y = minf(1.0, _keep_want.y / share)
	_keep_goal.y = minf(1.0, _keep_goal.y / share)
	_keep_asking = 0.0
	_keep_for = []

## Works out what keeps the camera out of the land, looking at `target` from `distance` at the player's angle
## (`_keep_want`); _process() eases the lift and the share towards it (keep_ease()), a cut takes it at once. The land is
## read again only when the angle, the turn or the zoom changed, the target moved or the reading aged.
func keep_out(target: Vector3, distance: float) -> void:
	if not land.is_valid():
		_keep_want = Vector2(0.0, 1.0)
		keep_lift = 0.0
		keep_share = 1.0
		return
	var key: Array = [yaw, pitch, distance, room_scale, snappedf(camera.v_offset, 0.25)]
	var frame: int = Engine.get_process_frames()
	var feet: float = target.y - follow_offset().y
	var offset := Vector2(camera.h_offset, camera.v_offset)
	if key != _keep_for or frame - _keep_frame >= KEEP_STALE_FRAMES or frame < _keep_frame \
			or _keep_at.distance_to(target) > KEEP_STALE_MOVE * room_scale:
		_keep_for = key
		_keep_frame = frame
		_keep_at = target
		keep_reads += 1
		var began: int = Time.get_ticks_usec()
		var over_target: float = float(land.call(target.x, target.z, feet))
		_keep_buried = not is_nan(over_target) and over_target > target.y + clear_for(third) * room_scale
		var nearest: float = keep_nearest_for(third, distance, room_scale)
		_keep_want = kept(target, feet, yaw, pitch, distance, room_scale, offset, land, rock, true, nearest, third)
		# Stopped at the nearest, the land still stands in the line: the land's cut clears it (keeps()).
		_keep_blocked = _keep_want.y < 1.0 and _keep_want.y * distance <= nearest + KEEP_SPARE
		keep_usec += Time.get_ticks_usec() - began
	if _keep_cut:
		_keep_cut = false
		keep_lift = _keep_want.x
		keep_share = _keep_want.y
		_keep_goal = _keep_want
		return
	if third and _keep_player:
		# Third person turned, tilted or zoomed by the player: what the land asks is the goal at once (no hold), and the
		# camera eases there (keep_calm()); into the ground it is pushed in at once, below.
		_keep_goal = _keep_want
		_keep_asking = 0.0
	_keep_player = false
	if keep_lift != _keep_want.x or keep_share != _keep_want.y:
		# On its way, in either view: the eye itself is never in the land. Under the ground where it stands now, or with
		# rock between it and where it is going, it is there at once. Third person's calm easing (keep_calm()) holds only
		# what the land asks of the line, which the land's cut clears meanwhile (WorldTerrain.look()).
		var now: Vector3 = eye_of(target, yaw, pitch + keep_lift, distance, offset, keep_share)
		var under: float = float(land.call(now.x, now.z, feet))
		var inside: bool = not is_nan(under) and now.y < under + clear_for(third) * room_scale * 0.5
		if not inside and rock.is_valid():
			var going: Vector3 = eye_of(target, yaw, pitch + _keep_want.x, distance, offset, _keep_want.y)
			inside = float(rock.call(target, going, now)) >= 0.0
		if inside:
			keep_snaps += 1
			keep_lift = _keep_want.x
			keep_share = _keep_want.y
			_keep_goal = _keep_want

## Whether the camera keeps its line to what stands at `feet` clear of the land itself: it has the land to read, looks
## at that body (within KEEP_ON of it, at full size: a follow eases onto it), the body is not under the land (kept()
## asks nothing there), the land does not still stand in the line at the nearest the camera comes in to, and what the
## land asks for is applied. Where it does not, the land's own cut along the line of
## sight is the last resort (WorldTerrain.look()).
func keeps(feet: Vector3) -> bool:
	if not land.is_valid() or _keep_buried or _keep_blocked or _keep_frame < 0:
		return false
	if keep_lift < _keep_want.x or keep_share > _keep_want.y:
		return false
	return look_point().distance_to(feet + follow_offset()) <= KEEP_ON * room_scale

## The nearest the land moves a camera `distance` out in a room drawn at `scale` in to (kept()'s `nearest`): third
## person (`low`) as near as its spot needs, down to ThirdPersonCamera.FROM off what it looks at; the high view KEEP_NEAREST.
static func keep_nearest_for(low: bool, distance: float, scale: float) -> float:
	return minf(distance, (ThirdPersonCamera.FROM if low else KEEP_NEAREST) * scale)

## Where the eye as drawn stands, looking at `target` turned `turn` at `angle` from `distance`, with the camera's
## `offset` (h_offset, v_offset) and at `share` of its line to the target: update_camera()'s, worked out.
static func eye_of(target: Vector3, turn: float, angle: float, distance: float, offset: Vector2, share: float = 1.0) -> Vector3:
	var sight: float = angle + atan2(offset.y, distance)
	var length: float = Vector2(distance, offset.y).length()
	var out := Vector3(sin(turn), 0.0, cos(turn))
	var right := Vector3(cos(turn), 0.0, -sin(turn))
	return target + (out * (length * cos(sight)) + right * offset.x + Vector3.UP * (length * sin(sight))) * share

## How far out from the target the ground is read under a line that reaches `reach` out, from `from`: each
## KEEP_STEP_SHARE of its distance past the one before and `most` at the most, the last one past the reach; `most` is
## what keeps them to KEEP_SAMPLES (KEEP_STEP at full size, more for a line longer than those reach).
static func kept_points(from: float, reach: float, scale: float) -> PackedFloat32Array:
	var most: float = KEEP_STEP * scale
	var ratio: float = 1.0 + KEEP_STEP_SHARE
	for _fit: int in range(60):
		# How many that makes: those up to where the step is `most`, and evenly from there on; one past the reach.
		var even_from: float = maxf(from, most / KEEP_STEP_SHARE)
		var count: float = 2.0 + log(maxf(1.0, minf(reach, even_from) / from)) / log(ratio) + maxf(0.0, reach - even_from) / most
		if count <= float(KEEP_SAMPLES):
			break
		most *= 1.15
	var points := PackedFloat32Array()
	var along: float = from
	while points.size() < KEEP_SAMPLES + 4:
		points.append(along)
		if along > reach:
			break
		along += minf(along * KEEP_STEP_SHARE, most)
	return points

## `centre`, the ground at `at`, or higher where it stands within `side` to either side of the line (`right` is across
## it): the line is a path with a width, and a point read on it alone lets through a cliff's corner or a thin wall that
## the line clips between two points (8223, FIX.344: a plateau's corner 0.4 wide along the line, 10 over it, between
## points 1.1 and 3.3 apart). NAN where there is no ground at `at`. The sides are read only where `centre` is higher
## than `least`, the lowest it may stand for a corner beside it to matter (the line's height there less KEEP_LIP).
static func widen(ground: Callable, at: Vector3, right: Vector3, feet: float, side: float, centre: float, least: float) -> float:
	if is_nan(centre) or centre <= least:
		return centre
	for sign: float in [-1.0, 1.0]:
		var other: float = float(ground.call(at.x + right.x * side * sign, at.z + right.z * side * sign, feet))
		if not is_nan(other):
			centre = maxf(centre, other)
	return centre

## The ground under the line rising `rise` a unit from `target` at `points` (kept()), `slant` to the side a unit out, over
## `heights` as read before. Not `sided`: the ground on the line, every KEEP_COARSE-th point and the last two, then those
## between two of them wherever the ground at either is within KEEP_NEAR of the line or unknown; the rest are not read
## (INF): ground that far under the line at both ends of a few units has no crest in the line between them. `sided`: the
## ground beside the line too (widen()), against this line, and the points between read where the widened ones no
## longer let them be passed over.
static func read_line(ground: Callable, target: Vector3, out: Vector3, right: Vector3, slant: float, feet: float, scale: float,
		points: PackedFloat32Array, rise: float, heights: PackedFloat32Array, sided: bool) -> PackedFloat32Array:
	var count: int = points.size()
	var side: float = KEEP_SIDE * scale
	# Within twice KEEP_FROM of the target (third person reads from nearer, ThirdPersonCamera.FROM) the line is read on its
	# centre only: a corner beside it that near is the figure's own ground, and third person's low line, read there and
	# beside everywhere, cost a reading half as much again (tests/camera_keep_out_smoke.gd's READS_BESIDE).
	var near: float = 2.0 * KEEP_FROM * scale
	if not sided:
		heights = PackedFloat32Array()
		heights.resize(count)
	for index: int in range(count):
		if index % KEEP_COARSE == 0 or index >= count - 2:
			var at: Vector3 = target + out * points[index] + right * (slant * points[index])
			var centre: float = heights[index] if sided else float(ground.call(at.x, at.z, feet))
			heights[index] = widen(ground, at, right, feet, side, centre, target.y + points[index] * rise - KEEP_LIP * scale) \
				if sided and points[index] >= near else centre
	for index: int in range(count - 2):
		if index % KEEP_COARSE == 0:
			continue
		var base: int = index - index % KEEP_COARSE
		var before: float = heights[base]
		var after: float = heights[mini(base + KEEP_COARSE, count - 2)]
		var line_here: float = target.y + points[index] * rise
		if not is_nan(before) and not is_nan(after) and maxf(before, after) + KEEP_NEAR * scale < line_here \
				and (maxf(before, after) + KEEP_LIP * scale < line_here
					or not (rises_fast(points, heights, base - KEEP_COARSE, count) or rises_fast(points, heights, base, count)
						or rises_fast(points, heights, base + KEEP_COARSE, count))):
			if not sided:
				heights[index] = INF
			continue
		var at: Vector3 = target + out * points[index] + right * (slant * points[index])
		var centre: float = heights[index]
		if not sided or is_inf(centre):
			centre = float(ground.call(at.x, at.z, feet))
		heights[index] = widen(ground, at, right, feet, side, centre, line_here - KEEP_LIP * scale) if sided and points[index] >= near else centre
	return heights

## What the ground at `heights` under `points` asks of a line `reach` out rising `rise` from `base` high (kept()): x the
## steepest it asks for, y where the camera stops short of the first point that asks for more than `rise`. A face
## between two points stands anywhere between them, so each is taken as high as the higher of it and the next; a point
## not read (INF) or with no ground (NAN) asks nothing of itself.
static func line_asks(points: PackedFloat32Array, heights: PackedFloat32Array, reach: float, rise: float, base: float,
		clear: float, from: float) -> Vector2:
	var steepest: float = -INF
	var stop: float = INF
	for index: int in range(points.size() - 1):
		var along: float = points[index]
		if along > reach:
			break
		var y: float = heights[index] if is_finite(heights[index]) else NAN
		var next: float = heights[index + 1] if is_finite(heights[index + 1]) else NAN
		if is_nan(y) or (not is_nan(next) and next > y):
			y = next
		if is_nan(y):
			continue
		var asks: float = (y + minf(clear, KEEP_CLEAR_RISE * along) - base) / along
		steepest = maxf(steepest, asks)
		if asks > rise:
			stop = minf(stop, points[index - 1] if index > 0 else from)
	return Vector2(steepest, stop)

## Whether the land rises fast (KEEP_FAST) from the point always read at `index` of `points` to the next one out (kept()):
## false where either is unknown or past the last two.
static func rises_fast(points: PackedFloat32Array, heights: PackedFloat32Array, index: int, count: int) -> bool:
	var next: int = mini(index + KEEP_COARSE, count - 2)
	if index < 0 or next <= index:
		return false
	var rise: float = absf(heights[next] - heights[index])
	return not is_nan(rise) and rise > KEEP_FAST * (points[next] - points[index])

## What keeps a camera out of the land: x the lift, radians over `angle`, and y the share of `distance` it stands at,
## so that no point of the line from `target` (which stands `feet` high on the ground) to the eye is less than the
## clearance over `ground` ((x, z, feet) -> y, NAN for none), and no `solid` rock ((target, from, to) -> how far along
## from `from` to `to` it first stands, negative for none; left out, only the ground) crosses the line lowered by it.
## The eye is the camera as drawn: `offset` (h_offset, v_offset) off the point the angle and the distance give, to its
## right and up its own tilt, so its line to the target is atan(v / distance) off the angle and a little to the side;
## the share is of that line (the eye comes in along it).
## (0, 1) where nothing is in the way, and where the target itself is under the land (a room under the ground: the
## land is not what the camera is in).
##
## The ground under the eye's line is read from KEEP_FROM out to the eye (kept_points()), once: a lifted camera looks
## along a shorter line over the same ground (read again only where the eye's offset to the side turns the line). A
## point `along` off the target and `high` over it asks for a line at least atan(high / along) steep; a face between
## two points (a room's edge up the slope is a cliff) stands anywhere between them, so each is taken as high as the
## higher of it and the next. The steepest asked for is the lift; over KEEP_STEEPEST the camera stops short of the
## first point that asks for more.
## The lift is found on the ground on the line first; then the ground beside it (widen()) is read once, against the
## line so lifted, and the line tried again: lifted again at most KEEP_RESOLVES times, then the higher lift is taken.
## Every corner within KEEP_LIP under the line is read beside it, wherever the land stands (no gate that could miss
## one: FIX.357, decided by Fable 2026-11-12).
## Then the rock: where it crosses the line so found, the least lift between that and the steepest that clears it is
## looked for by halving; where the steepest does not clear it, the camera stops short of the rock at the steepest.
##
## `beside` false: the ground on the line only, never beside it (what the reading costs without the sides, for
## tests/camera_keep_out_smoke.gd's measure; the game always reads them). `nearest`: the nearest it is moved in to
## (keep_nearest_for()); left out, KEEP_NEAREST.
## `low`: third person's rule (FIX.558; the user, 2026-11-18: "I would expect I can lower the camera to have a view upwards
## the slope"): never lifted -- the land moves the camera in along its own line only, so the tilt is the player's at
## every spot, under the figure's level too --, the line and the eye kept ThirdPersonCamera.CLEAR over the land, read
## from ThirdPersonCamera.FROM off the target (a camera tilted up from near the ground is read where it stands).
static func kept(target: Vector3, feet: float, turn: float, angle: float, distance: float, scale: float, offset: Vector2,
		ground: Callable, solid: Callable = Callable(), beside: bool = true, nearest: float = -1.0, low: bool = false) -> Vector2:
	var none := Vector2(0.0, 1.0)
	var clear: float = clear_for(low) * scale
	var under: float = float(ground.call(target.x, target.z, feet))
	if not is_nan(under) and under > target.y + clear:
		return none
	var out := Vector3(sin(turn), 0.0, cos(turn))
	var right := Vector3(cos(turn), 0.0, -sin(turn))
	var from: float = (ThirdPersonCamera.FROM if low else KEEP_FROM) * scale
	if nearest < 0.0:
		nearest = minf(distance, KEEP_NEAREST * scale)
	nearest = minf(nearest, distance)
	var lift: float = 0.0
	var share: float = 1.0
	# The eye's line: `tilt` off the camera's angle and `reach` out, whatever share of the distance the camera stands
	# at (moved in, the eye comes in along this line: update_camera()).
	var tilt: float = atan2(offset.y, distance)
	var length: float = Vector2(distance, offset.y).length()
	var most: float = 0.0 if low else maxf(0.0, KEEP_STEEPEST - angle)
	var points := PackedFloat32Array()
	var heights := PackedFloat32Array()
	var passes: int = 0
	var sided: bool = false
	var read_lift: float = 0.0
	var resolves: int = 0
	var settled: bool = false
	while true:
		var sight: float = angle + lift + tilt
		var reach: float = length * cos(sight)
		if reach <= from:
			break
		var rise: float = tan(sight)
		if points.is_empty() or (offset.x != 0.0 and lift != read_lift):
			# Read again only where the eye's offset to the side turns the line, and only once it is lifted (not after the
			# side pass); a lifted line is shorter over the same ground.
			read_lift = lift
			points = kept_points(from, reach, scale)
			heights = read_line(ground, target, out, right, offset.x / reach, feet, scale, points, rise, heights, false)
			if sided:
				heights = read_line(ground, target, out, right, offset.x / reach, feet, scale, points, rise, heights, true)
		var asked: Vector2 = line_asks(points, heights, reach, rise, target.y, clear, from)
		if asked.x > rise and lift < most and not settled:
			var wanted: float = minf(atan(asked.x) - tilt - angle + KEEP_SPARE, most)
			if not sided and passes < KEEP_PASSES:
				# Lifted, as far as the steepest angle; the line it then looks along is tried next.
				passes += 1
				lift = wanted
				continue
			if sided:
				# The sides still ask: lifted again, tried again KEEP_RESOLVES times; then the higher lift is taken and
				# tried no more (once more only for the move in, should it stand as steep as it goes).
				if resolves >= KEEP_RESOLVES:
					settled = true
				resolves += 1
				lift = maxf(lift, wanted)
				continue
		if not sided and beside:
			# The line holds on the ground under it: now the ground beside it, once, against this line, and tried again.
			sided = true
			heights = read_line(ground, target, out, right, offset.x / reach, feet, scale, points, rise, heights, true)
			continue
		if asked.x > rise and lift >= most:
			# As steep as it goes and the land still stands in the line: in front of the first point in it.
			share = clampf(asked.y / reach, nearest / distance, 1.0)
		break
	lift = maxf(0.0, lift)
	if not solid.is_valid():
		return Vector2(lift, share)
	var met: float = rock_met(target, turn, angle + lift, distance, from, clear, offset, share, solid)
	if met < 0.0:
		return Vector2(lift, share)
	if share >= 1.0 and lift < most:
		if rock_met(target, turn, angle + most, distance, from, clear, offset, 1.0, solid) < 0.0:
			# Clear at the steepest: the least lift that clears it, by halving (the higher end is always a clear one).
			var under_by: float = lift
			var high: float = most
			for _halving: int in range(KEEP_HALVINGS):
				var middle: float = (under_by + high) * 0.5
				if rock_met(target, turn, angle + middle, distance, from, clear, offset, 1.0, solid) < 0.0:
					high = middle
				else:
					under_by = middle
			return Vector2(high, 1.0)
		lift = most
		met = rock_met(target, turn, angle + lift, distance, from, clear, offset, 1.0, solid)
		if met < 0.0:
			return Vector2(lift, 1.0)
	# As steep as it goes and rock still stands in the line: in front of it, by the clearance.
	var whole: float = length * cos(angle + lift + tilt)
	share = minf(share, clampf((met - clear) / maxf(whole, 0.001), nearest / distance, 1.0))
	return Vector2(lift, share)

## How far out from `target` (flat) `solid` rock first stands in the line to the eye at `angle` and `share` of its
## line, lowered by the clearance the ground is given (none at the target, all of `clear` clear / KEEP_CLEAR_RISE
## out), from `from` out; negative for none.
static func rock_met(target: Vector3, turn: float, angle: float, distance: float, from: float, clear: float, offset: Vector2,
		share: float, solid: Callable) -> float:
	var eye: Vector3 = eye_of(target, turn, angle, distance, offset, share)
	var flat: float = Vector2(eye.x - target.x, eye.z - target.z).length()
	if flat <= from:
		return -1.0
	var full: float = minf(clear / KEEP_CLEAR_RISE, flat)
	var a: Vector3 = target.lerp(eye, from / flat) + Vector3.DOWN * minf(clear, KEEP_CLEAR_RISE * from)
	var b: Vector3 = target.lerp(eye, full / flat) + Vector3.DOWN * minf(clear, KEEP_CLEAR_RISE * full)
	var c: Vector3 = eye + Vector3.DOWN * clear
	var hit: float = float(solid.call(target, a, b))
	if hit >= 0.0:
		return from + (full - from) * hit
	if full >= flat:
		return -1.0
	hit = float(solid.call(target, b, c))
	return full + (flat - full) * hit if hit >= 0.0 else -1.0

## Slides the view across the map, in whichever direction the pointer moved.
func pan(motion: Vector2) -> void:
	fold_look()
	follow_enabled = false
	_glide_seconds = 0.0
	_zoom_goal = -1.0
	focus += (-camera.basis.x * motion.x + camera.basis.y * motion.y) * camera.size / float(get_viewport().get_visible_rect().size.y)
	focus.x = clampf(focus.x, pan_bounds.position.x, pan_bounds.end.x)
	focus.z = clampf(focus.z, pan_bounds.position.y, pan_bounds.end.y)

## Turns and tilts the camera by a mouse movement of `relative` pixels: a right drag, or the mouse held for looking.
func turn_by(relative: Vector2) -> void:
	_keep_player = true
	var sx: float = -1.0 if invert_x else 1.0
	var sy: float = -1.0 if invert_y else 1.0
	yaw -= relative.x * 0.008 * mouse_sensitivity * sx
	pitch = clampf(pitch + relative.y * 0.006 * mouse_sensitivity * sy, least_pitch, PITCH_MOST)

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if pointer != null:
			button = pointer.mapped(event, true) as InputEventMouseButton
		if _drag == MOUSE_BUTTON_NONE or button.button_index != _drag:
			return
		if button.pressed:
			drop_drag()
		else:
			_drag_ended = true
	elif event is InputEventMouseMotion and pointer != null:
		pointer.prune((event as InputEventMouseMotion).button_mask, _drag)

func drop_drag() -> void:
	_drag = MOUSE_BUTTON_NONE
	_drag_alt = false
	_drag_ended = false
	_drag_dragged = false
	_drag_motion = Vector2.ZERO
	_drag_path = 0.0

func drags(role: MouseButton) -> bool:
	return _drag == role and not _drag_ended

func lose_pointer() -> void:
	drop_drag()
	if pointer != null:
		pointer.clear()

func set_map_input(on: bool) -> void:
	set_process_unhandled_input(on)
	if not on:
		lose_pointer()

func begin_drag(role: MouseButton, at: Vector2, alt: bool = false) -> void:
	if _drag != MOUSE_BUTTON_NONE and _drag != role and not _drag_ended:
		return
	_drag = role
	_drag_alt = alt
	_drag_ended = false
	_drag_dragged = false
	_drag_at = at
	_drag_motion = Vector2.ZERO
	_drag_path = 0.0

func handle_event(event: InputEvent) -> void:
	_unhandled_input(event)

func _unhandled_input(event: InputEvent) -> void:
	if pointer != null:
		event = pointer.mapped(event, false)
	if event is InputEventPanGesture:
		var gesture := event as InputEventPanGesture
		if touchpad_gestures and (look == null or not look.looking) and not (is_inside_tree() and WorldPointer.covered(get_viewport())):
			pan(-gesture.delta * 28.0 * touchpad_pan_speed)
			update_camera()
			if is_inside_tree():
				get_viewport().set_input_as_handled()
		return
	if event is InputEventMagnifyGesture:
		var magnify := event as InputEventMagnifyGesture
		if touchpad_gestures and not (is_inside_tree() and WorldPointer.covered(get_viewport())):
			scale_zoom(magnify.factor)
			update_camera()
			if is_inside_tree():
				get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseMotion:
		var mouse := event as InputEventMouseMotion
		if look != null and look.looking:
			turn_by(mouse.relative)
			update_camera()
			if is_inside_tree():
				get_viewport().set_input_as_handled()
			return
		if _drag != MOUSE_BUTTON_NONE and (mouse.button_mask & (1 << (_drag - 1))) == 0:
			_drag_ended = true
		var left: bool = (mouse.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0
		if alt_left_orbit and left and drags(MOUSE_BUTTON_LEFT) and _drag_alt:
			turn_by(mouse.relative)
			update_camera()
			if is_inside_tree():
				get_viewport().set_input_as_handled()
			return
		if pointer == null and mouse.shift_pressed and left:
			pan(mouse.relative)
			update_camera()
			return
		if drags(MOUSE_BUTTON_LEFT) and not _drag_alt and left:
			_drag_motion += mouse.relative
			if not _drag_dragged and _drag_motion.length() < CONTEXT_DRAG_THRESHOLD:
				return
			_drag_dragged = true
			pan(_drag_motion)
			_drag_motion = Vector2.ZERO
			if is_inside_tree():
				get_viewport().set_input_as_handled()
			update_camera()
			return
		if drags(MOUSE_BUTTON_MIDDLE) and (mouse.button_mask & MOUSE_BUTTON_MASK_MIDDLE) != 0:
			if mouse.position.distance_to(_drag_at) > CONTEXT_DRAG_THRESHOLD:
				_drag_dragged = true
			pan(mouse.relative)
			update_camera()
			if is_inside_tree():
				get_viewport().set_input_as_handled()
			return
		if (mouse.button_mask & MOUSE_BUTTON_MASK_RIGHT) != 0:
			if room_context_enabled:
				if not drags(MOUSE_BUTTON_RIGHT): return
				_drag_path += mouse.relative.length()
				if not _drag_dragged and _drag_path < CONTEXT_DRAG_THRESHOLD: return
				_drag_dragged = true
			turn_by(mouse.relative)
		update_camera()
	elif event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.button_index == MOUSE_BUTTON_MIDDLE:
			if button.pressed:
				begin_drag(MOUSE_BUTTON_MIDDLE, button.position)
			elif _drag == MOUSE_BUTTON_MIDDLE:
				var bare_click: bool = not _drag_dragged
				drop_drag()
				if bare_click:
					middle_clicked.emit(button.position)
			if is_inside_tree():
				get_viewport().set_input_as_handled()
			return
		if button.button_index == MOUSE_BUTTON_LEFT:
			var orbit: bool = alt_left_orbit and button.pressed and button.alt_pressed
			if button.pressed and (orbit or pointer != null):
				begin_drag(MOUSE_BUTTON_LEFT, button.position, orbit)
			elif _drag == MOUSE_BUTTON_LEFT:
				var was_orbit: bool = _drag_alt
				drop_drag()
				if was_orbit and alt_left_orbit:
					if is_inside_tree():
						get_viewport().set_input_as_handled()
					return
			if orbit:
				if is_inside_tree():
					get_viewport().set_input_as_handled()
				return
		if room_context_enabled and button.button_index == MOUSE_BUTTON_RIGHT:
			if button.pressed:
				begin_drag(MOUSE_BUTTON_RIGHT, button.position)
			else:
				var clicked: bool = _drag == MOUSE_BUTTON_RIGHT and not _drag_dragged
				if _drag == MOUSE_BUTTON_RIGHT:
					drop_drag()
				if clicked:
					if is_inside_tree():
						get_viewport().set_input_as_handled()
					room_context_requested.emit(button.position)
			return
		if (button.button_index == MOUSE_BUTTON_WHEEL_UP or button.button_index == MOUSE_BUTTON_WHEEL_DOWN) \
				and is_inside_tree() and WorldPointer.covered(get_viewport()):
			get_viewport().set_input_as_handled()
			return
		if button.pressed and (button.button_index == MOUSE_BUTTON_WHEEL_UP or button.button_index == MOUSE_BUTTON_WHEEL_DOWN):
			wheel(button.button_index == MOUSE_BUTTON_WHEEL_DOWN)

		update_camera()
