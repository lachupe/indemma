class_name CameraController
extends RefCounted

# The explorer's (src/runtime/app/map_explorer.gd) cameras: the map camera's views (the room, nearby, the whole map), its
# pace -- out while the character is on the move, in at rest, hands off during a fight --, the first-person view taken
# and left, the large map, and the way the views face. Moved out of the explorer as it was (docs/current/architecture.md,
# "Split files"), with the state only it keeps (the zoom last shown, the fight's size, the map camera's angle kept for the
# eyes). The rig, the eyes, the base zoom and whether the eyes are taken stay the explorer's, which the rest reads.

## The explorer's ports (Contexts, ARCH.17): the map, the body's figures and eyes, the HUD.
var ports: Contexts
## The peers it calls, set once by ExplorerRoot.wire_controllers().
var walker: Walker
var discovery: DiscoveryController

## The walking letters in third person, and the quarter turns of the orbit camera (FEAT.292).
var third_keys: ThirdPersonKeys
var third_mouse_look: bool = true
var third_mouse_chosen: bool = false
var mouse_sensitivity: float = 1.0
var mouse_invert_x: bool = false
var mouse_invert_y: bool = false
var wheel_zoom_speed: float = 1.0
var touchpad_gestures: bool = true
var alt_left_orbit: bool = true
var reduce_camera_motion: bool = false
const THIRD_MOUSE_KEY: String = "third_person_mouse"
var look := MouseLook.new()

func _init(explorer_ports: Contexts) -> void:
	ports = explorer_ports
	third_keys = ThirdPersonKeys.new(explorer_ports)
	look.allowed = func() -> bool: return ports.body.first_person() or mouse_looks()

func bind_rig() -> void:
	if ports != null and ports.body != null and ports.body.rig != null \
			and not ports.body.rig.zoom_requested.is_connected(on_zoom_requested):
		ports.body.rig.zoom_requested.connect(on_zoom_requested)
	apply_motion_settings()

## Lets go of the peers and the ports, which hold the lifecycle that holds this (a cycle otherwise).
func release() -> void:
	if ports != null and ports.body != null and ports.body.rig != null \
			and ports.body.rig.zoom_requested.is_connected(on_zoom_requested):
		ports.body.rig.zoom_requested.disconnect(on_zoom_requested)
	# The pointer's question asks this controller back (a cycle otherwise).
	look.allowed = Callable()
	walker = null
	third_keys.walker = null
	discovery = null

## The drawn ground at the world's (x, z) for the map camera to keep out of (OrbitRig.land; MAPEDIT.12, FIX.80), for a
## body whose feet are at the height `feet`: the higher of
##   - what the body would stand on there (GroundField.surface() from its feet: its storey's floors, the land as drawn
##     outside the rooms, the instance sea's level), and
##   - the shaped floor of an open-air room there at any height (ports.map.window().shaped.shaped_top_on()): a room up the slope
##     stands over the land drawn under it. Level floors -- the storeys of a town, a loft -- are not looked for over
##     the body's own: a floor over its head is no land.
## NAN where the camera is not kept out: looking out of the eyes, with no map. A bridge's deck does not count (it is
## looked through from under, and its banks answer beside it).
func land_under(x: float, z: float, feet: float) -> float:
	if ports.body.first_person() or ports.map.catalogue() == null or ports.map.window() == null:
		return NAN
	# The land as drawn, once a frame (Walker.drawn_field(); the click reads the same field); the walker's own land, the one
	# its walk stands on, is left as it is.
	var field: GroundField = walker.drawn_field()
	# The shaped floors first: where the body's own height is on one of them, what it would stand on there is that
	# floor or a lower one (or its deck, which does not count), and is not asked: the reading of a line is some eighty
	# of these, and asked both ways each floor's height was worked out twice.
	var shaped: Vector2 = ports.map.window().shaped.shaped_top_on(Vector3(x, feet, z))
	if shaped.y > 0.0:
		return shaped.x
	var found: Dictionary = field.surface(x, z, feet, false)
	var y: float = NAN
	if str(found["kind"]) != GroundField.DECK:
		var water: float = TypedRead.num(found, "water_y")
		y = water if not is_nan(water) and str(found["room"]).is_empty() else TypedRead.num(found, "ground_y")
	if not is_nan(shaped.x):
		y = shaped.x if is_nan(y) else maxf(y, shaped.x)
	return y

## The rock that stands as land and is in no height (SightLand: cliff faces, the rock over a cave, a footprint's
## ground), on the line from `from` to `to` for the map camera looking at `body` (OrbitRig.rock): how far along the
## line it first stands, -1.0 for none, and looking out of the eyes or with no map.
var _sight := SightLand.new()

func rock_between(body: Vector3, from: Vector3, to: Vector3) -> float:
	if ports.body.first_person() or ports.map.catalogue() == null or ports.map.window() == null or ports.ui.viewport() == null:
		return -1.0
	# Third person moves only for the land itself; a side's rock pieces it clears from sight (ThirdPersonCamera).
	return _sight.first(ports.ui.viewport().get_tree(), body, from, to, not ports.body.rig.third)

## How much of the land's cut along the line of sight is on (WorldTerrain.look(), 0 to 1), and for how long yet it
## stays on after the camera took the line over.
var _cut: float = 0.0
var _cut_hold: float = 0.0
var _cut_at: Vector3 = Vector3.ZERO
## How long the cut stays after the camera keeps the line itself, and how fast it opens and closes, a second.
## The cut held on whatever the camera keeps: for a picture of it (the capture console's #cam cut on).
var cut_forced: bool = false
const CUT_HOLD: float = 0.25
const CUT_RATE: float = 5.0

## How much of the land's cut along the line of sight to `body` (its feet) is wanted this frame: none while the map
## camera keeps that line clear of the land itself (OrbitRig.keeps()), which it does at rest and turning; all of it
## while it does not -- panned or drawn off the body, the body under the land, the lift still on its way. Opened and
## closed over a fifth of a second, and held a quarter of one after the camera took over, so a crest does not blink.
func land_cut(body: Vector3, delta: float) -> float:
	_cut_at = body
	if ports.body.first_person():
		_cut = 0.0
		_cut_hold = 0.0
		return 0.0
	if ports.body.rig.keeps(body) and not cut_forced:
		_cut_hold = maxf(0.0, _cut_hold - delta)
	else:
		_cut_hold = CUT_HOLD
	_cut = move_toward(_cut, 1.0 if _cut_hold > 0.0 else 0.0, CUT_RATE * delta)
	return _cut

func land_cut_at_rest() -> bool:
	if ports.body.first_person():
		return _cut == 0.0
	if ports.body.rig.keeps(_cut_at) and not cut_forced:
		return _cut_hold == 0.0 and _cut == 0.0
	return _cut == 1.0

func cut_from(feet: Vector3) -> Vector3:
	return SightCone.figure(feet, view_scale()) if ports.body.rig.third else feet

var _zoom_shown: float = -1.0
var _was_zoom_easing: bool = false
var _fight_framed: bool = false
var fight_over_ms: int = 0
## The camera size the whole-map view was framed at, while the rooms are left to the distant map
## there, or -1 outside it. See keep_overview().
var _overview_size: float = -1.0
## The map camera's turn, tilt and zoom as the first-person view was taken, which leaving it goes
## back to; empty when there is none to go back to, and leaving then faces north.
var fps_map_angle: Dictionary = {}

## Whether walls were see-through before the first-person view turned that off; it needs no
## cut-away, being inside the room already.
var _walls_before_fps: bool = true

## Whether the large map took the pointer from the eyes, or kept it from eyes opened while it was up,
## and so owes it back when it closes.
var _map_took_pointer: bool = false
## Set while an open dialog or the held free key took the pointer from looking (FIX.677); it goes back when both are gone.
var _free_took_pointer: bool = false
## The key held that frees the pointer while the view looks (FIX.677; shipped `hold:Ctrl=#pointer`, Ctrl since Alt is the
## ghost's peek, decided by Fable 2026-11-28): its Hold (HeldKeys, FEAT.478), null for none.
var _free_hold: HeldKeys.Hold = null

## #pointer, from a held key: the pointer is free until the key is let go.
func hold_pointer_free(hold: HeldKeys.Hold) -> void:
	_free_hold = hold

## What the lighting and the distant map are told the zoom is while looking out of the character's
## eyes: room framing, where a room's own sky applies in full.
const FPS_FRAMING: float = 12.0
## How long after a fight the map camera's pace waits for the combat camera to ease back: its
## ease, and a little over for the frames it lands on.
const FIGHT_EASE_MS: int = int(CombatCamera.EASE_SECONDS * 1000.0) + 150

func eyes_yaw(from: StringName) -> float:
	var facing: Vector3 = ports.body.facing()
	if from != HIGH_VIEW or Vector2(facing.x, facing.z).length() < 0.01:
		return ports.body.rig.yaw
	return atan2(-facing.x, -facing.z)

## Where the first-person camera looks, flat on the floor.
func fps_forward() -> Vector3:
	return Vector3(-sin(ports.body.fps.yaw), 0.0, -cos(ports.body.fps.yaw))

func fps_direction(letter: String) -> String:
	var ways: Dictionary = {}
	if ports.map.catalogue() != null and ports.map.catalogue().room_table.has(ports.body_view.current):
		for way: String in ["up", "down"]:
			var entry: Dictionary = ports.map.catalogue().exits_of(ports.body_view.current).get(way, {})
			if TypedRead.arr(entry, "flags").has("EXIT"):
				ways[way] = walker.stairwell_box(ports.body_view.current, way)
	return RelativeKeys.word(letter, ports.body.fps.facing_index(), ports.body.fps.vertical(letter, ways))

# --- The view modes (FEAT.291) ---
# Three, one value (the explorer's `view_mode`, read through ports.body.view_mode(); first_person() is derived from it):
#   - the high view (HIGH_VIEW), the map camera looking down on the room from the north, as it always was (the menu
#     called it "Room view" until FEAT.291);
#   - third person (THIRD_PERSON), the same orbit camera low behind the figure, looking across the land with the horizon
#     in the frame (the user, 2026-11-16, on the pictures at 13-20 degrees: "this angle view made the image so
#     refreshing");
#   - first person (FIRST_PERSON), the figure's eyes (set_first_person()).
# V goes to the next in ORDER and Shift+V to the one before (the user, 2026-11-16: "toggle view mode rotation ... over
# fps, third person and high view"); each has its own action and View menu entry too. The two orbit modes keep the
# tilt and the zoom the player last left them at (`_poses`); Escape puts the one shown back as made (reset_view()).
# The mode and both poses are the profile's and the settings file's (saved_view(), restore_view(), mode_in()). Under a
# roof or in an instance third person stands at the high view's tilt and zoom and is itself again on leaving
# (keep_view()): the lids, walls and rock there were made for a camera looking down (FEAT.293 decides more). Travel
# zoom and the combat camera work over either orbit mode: they take the size and the look point, not the tilt.
const HIGH_VIEW: StringName = &"high"
const THIRD_PERSON: StringName = &"third"
const FIRST_PERSON: StringName = &"first"
## The order V goes through them.
const ORDER: Array[StringName] = [HIGH_VIEW, THIRD_PERSON, FIRST_PERSON]
const NAMES: Dictionary[StringName, String] = {HIGH_VIEW: "High view", THIRD_PERSON: "Third person", FIRST_PERSON: "First person"}
## Each orbit mode as made: the tilt (radians down from level) and the zoom (the base, at full size). The high view's
## tilt is the rig's own default; third person's was tuned on the four test places of docs/tasks/distance-dial/poc.
## How far out the pace takes third person at the most, as a multiple of the player's zoom: at the closest zoom, and at
## third person as made (PRESETS; the user, 2026-11-17: "for the default V for tps camera -> max distance you get with
## motion camera would be some 1.5 total"). Between them and further out it goes in a line, never under 1.
const THIRD_WALK_NEAR: float = 2.0
const THIRD_WALK_MADE: float = 1.5
## Settings > Interface > Walking camera in third person (FEAT.309 point 1): off (the camera keeps the zoom the player set),
## gentle (half of normal's way out) or normal (THIRD_WALK_NEAR / THIRD_WALK_MADE); each its share of normal's way out.
## The high view keeps its own pace whatever is chosen.
const WALK_CAMERA: Dictionary[StringName, float] = {&"off": 0.0, &"gentle": 0.5, &"normal": 1.0}
const WALK_CAMERA_NAMES: Dictionary[StringName, String] = {&"off": "Off", &"gentle": "Gentle", &"normal": "Normal"}
const WALK_CAMERA_DEFAULT: StringName = &"normal"
## The walking camera chosen (WALK_CAMERA's keys); the settings file's "walking_camera".
var walk_camera: StringName = WALK_CAMERA_DEFAULT
const HIGH_MOVING: Array[StringName] = [TravelZoom.HIGH_HEIGHTS, TravelZoom.HIGH_ONE, TravelZoom.HIGH_LITTLE, TravelZoom.HIGH_ROUTE]
const HIGH_MOVING_NAMES: Dictionary[StringName, String] = {
	&"heights": "Two heights",
	&"one": "One height",
	&"little": "Out a little",
	&"route": "Frame the route",
}
const HIGH_MOVING_DEFAULT: StringName = TravelZoom.HIGH_HEIGHTS
var high_moving_camera: StringName = HIGH_MOVING_DEFAULT
var _global_high_moving: StringName = HIGH_MOVING_DEFAULT
const HIGH_FRAMINGS: Dictionary[StringName, Dictionary] = {
	&"classic": {"pitch": 0.8, "zoom": 21.0, "yaw": 0.0},
	&"oblique": {"pitch": 0.60, "zoom": 22.0, "yaw": 0.49},
}
const HIGH_FRAMING_NAMES: Dictionary[StringName, String] = {
	&"classic": "Classic north",
	&"oblique": "Oblique 3/4",
}
const HIGH_FRAMING_DEFAULT: StringName = &"classic"
var high_framing: StringName = HIGH_FRAMING_DEFAULT
const PRESETS: Dictionary[StringName, Vector2] = {HIGH_VIEW: Vector2(0.8, 21.0), THIRD_PERSON: Vector2(0.27, 36.0)}
var sight := SightCone.new()
## Each orbit mode's tilt and zoom as the player last left it.
var _poses: Dictionary[StringName, Vector2] = PRESETS.duplicate()
var _reset_offer: QuickButtons.Entry

## Whether the body's room is under a roof or in an instance (under_cover()), as keep_view() last found it, and for
## which room and frame.
var _covered: bool = false
var _covered_for: String = ""
## Whether the map camera stands at a pose a mode put it at (put_view()), and so is the player's to keep: not before.
var _pose_shown: bool = false
## The pose last saved, and how long the one shown has stood unsaved (keep_view()).
var _pose_saved := Vector2.ZERO
var _moving_saved: float = INF
var _pose_unsaved: float = 0.0
## How long a tilt or a zoom stands before it is saved: a drag writes once, when it is over.
const POSE_SAVE_AFTER: float = 1.5

## What the camera is, for what is drawn (ViewRegime), told to the window: the one place it is decided. The eyes in first person;
## otherwise the map camera's tilt and its distance from what it looks at say whether it looks down on the rooms or across them.
func follow_regime() -> void:
	var window: MapWindow = ports.map.window()
	if window == null:
		return
	var rig: OrbitRig = ports.body.rig
	var distance: float = rig.camera.global_position.distance_to(rig.look_point()) if rig.camera.is_inside_tree() else INF
	window.set_view_regime(ViewRegime.of(ports.body.first_person(), rig.pitch, distance))

## The mode shown.
func mode() -> StringName:
	return ports.body.view_mode()

## The orbit mode the map camera is in, or goes back to from the eyes.
func orbit_mode() -> StringName:
	if mode() != FIRST_PERSON:
		return mode()
	return StringName(str(fps_map_angle.get("mode", HIGH_VIEW)))

## The mode `steps` on from `from` in ORDER (-1: the one before).
static func next_mode(from: StringName, steps: int = 1) -> StringName:
	var at: int = maxi(0, ORDER.find(from))
	return ORDER[posmod(at + steps, ORDER.size())]

static func mode_in(saved: Variant, otherwise: StringName = HIGH_VIEW) -> StringName:
	if not saved is Dictionary:
		return otherwise
	var kept: Dictionary = saved
	var named := StringName(str(kept.get("view_mode", "")))
	if named in ORDER:
		return named
	if not kept.has("first_person"):
		return otherwise
	return FIRST_PERSON if TypedRead.flag(kept, "first_person") else HIGH_VIEW

## V and Shift+V: the next mode, or the one before.
func cycle_view(steps: int = 1) -> void:
	set_view_mode(next_mode(mode(), steps))

## The furthest out the pace takes third person from the player's zoom `base`, as a camera size at full size
## (TravelZoom.most_size): at `walking` normal twice the closest zoom, one and a half times third person as made, less the
## further out; gentle half as far beyond the zoom, off the zoom itself (WALK_CAMERA).
static func third_walk_most(base: float, walking: StringName = WALK_CAMERA_DEFAULT) -> float:
	var made: float = PRESETS[THIRD_PERSON].y
	var normal: float = clampf(remap(base, OrbitRig.CLOSEST, made, THIRD_WALK_NEAR, THIRD_WALK_MADE), 1.0, THIRD_WALK_NEAR)
	return base * (1.0 + (normal - 1.0) * TypedRead.num_of(WALK_CAMERA.get(walking, 1.0)))

func saved_settings() -> Dictionary:
	var saved: Dictionary = {
		"relative_keys": third_keys.on,
		"walking_camera": String(walk_camera),
		"high_moving_camera": String(high_moving_camera),
		"high_framing": String(high_framing),
		"mouse_sensitivity": mouse_sensitivity,
		"mouse_invert_x": mouse_invert_x,
		"mouse_invert_y": mouse_invert_y,
		"wheel_zoom_speed": wheel_zoom_speed,
		"touchpad_gestures": touchpad_gestures,
		"alt_left_orbit": alt_left_orbit,
		"reduce_camera_motion": reduce_camera_motion,
	}
	if third_mouse_chosen:
		saved[THIRD_MOUSE_KEY] = third_mouse_look
	return saved.merged(LabelKinds.saved())

func load_settings(settings: Dictionary) -> void:
	third_keys.on = TypedRead.flag(settings, "relative_keys", true)
	walk_camera = walk_camera_in(settings.get("walking_camera", ""))
	_global_high_moving = high_moving_camera_in(settings.get("high_moving_camera", ""))
	high_moving_camera = _global_high_moving
	reduce_camera_motion = TypedRead.flag(settings, "reduce_camera_motion", false)
	if ports != null and ports.body != null and ports.body.travel_zoom != null:
		ports.body.travel_zoom.high_mode = effective_high_moving()
	high_framing = high_framing_in(settings.get("high_framing", ""))
	_poses[HIGH_VIEW] = high_preset()
	third_mouse_chosen = settings.has(THIRD_MOUSE_KEY)
	third_mouse_look = TypedRead.flag(settings, THIRD_MOUSE_KEY, true)
	mouse_sensitivity = clampf(TypedRead.num(settings, "mouse_sensitivity", 1.0), 0.25, 2.5)
	mouse_invert_x = TypedRead.flag(settings, "mouse_invert_x", false)
	mouse_invert_y = TypedRead.flag(settings, "mouse_invert_y", false)
	wheel_zoom_speed = clampf(TypedRead.num(settings, "wheel_zoom_speed", 1.0), 0.5, 2.0)
	touchpad_gestures = TypedRead.flag(settings, "touchpad_gestures", true)
	alt_left_orbit = TypedRead.flag(settings, "alt_left_orbit", true)
	LabelKinds.load_settings(settings)
	apply_input_settings()
	apply_motion_settings()

func set_reduce_camera_motion(on: bool) -> void:
	reduce_camera_motion = on
	apply_motion_settings()
	if ports != null and ports.ui != null:
		ports.ui.remember_settings()

func apply_motion_settings() -> void:
	if ports == null or ports.body == null:
		return
	if ports.body.combat_camera != null:
		ports.body.combat_camera.framing_enabled = not reduce_camera_motion
		ports.body.combat_camera.set_shake_enabled(not reduce_camera_motion)
	if ports.body.rig != null:
		ports.body.rig.pace_smooth_enabled = not reduce_camera_motion
	if ports.body.travel_zoom != null:
		ports.body.travel_zoom.high_mode = effective_high_moving()
		if reduce_camera_motion:
			ports.body.travel_zoom.pace_velocity = Vector3.ZERO

func effective_high_moving() -> StringName:
	return TravelZoom.HIGH_ONE if reduce_camera_motion else high_moving_camera

func effective_walk_camera() -> StringName:
	return &"off" if reduce_camera_motion else walk_camera

func apply_input_settings() -> void:
	if ports == null or ports.body == null:
		return
	if ports.body.fps != null:
		ports.body.fps.mouse_sensitivity = mouse_sensitivity
		ports.body.fps.invert_x = mouse_invert_x
		ports.body.fps.invert_y = mouse_invert_y
	if ports.body.rig != null:
		ports.body.rig.mouse_sensitivity = mouse_sensitivity
		ports.body.rig.invert_x = mouse_invert_x
		ports.body.rig.invert_y = mouse_invert_y
		ports.body.rig.wheel_zoom_speed = wheel_zoom_speed
		ports.body.rig.touchpad_gestures = touchpad_gestures
		ports.body.rig.alt_left_orbit = alt_left_orbit
	if ports.ui != null and ports.ui.hud != null and ports.ui.hud.minimap != null:
		ports.ui.hud.minimap.touchpad_gestures = touchpad_gestures

func set_touchpad_gestures(on: bool) -> void:
	touchpad_gestures = on
	apply_input_settings()

func set_alt_left_orbit(on: bool) -> void:
	alt_left_orbit = on
	apply_input_settings()

func set_mouse_sensitivity(value: float) -> void:
	mouse_sensitivity = clampf(value, 0.25, 2.5)
	apply_input_settings()

func set_mouse_invert_x(on: bool) -> void:
	mouse_invert_x = on
	apply_input_settings()

func set_mouse_invert_y(on: bool) -> void:
	mouse_invert_y = on
	apply_input_settings()

func set_wheel_zoom_speed(value: float) -> void:
	wheel_zoom_speed = clampf(value, 0.5, 2.0)
	apply_input_settings()

## The walking camera a settings file keeps ("walking_camera"), normal where it names none of WALK_CAMERA's.
static func walk_camera_in(saved: Variant) -> StringName:
	var named := StringName(str(saved))
	return named if WALK_CAMERA.has(named) else WALK_CAMERA_DEFAULT

static func high_moving_camera_in(saved: Variant) -> StringName:
	var named := StringName(str(saved))
	return named if named in HIGH_MOVING else HIGH_MOVING_DEFAULT

func set_high_moving_camera(which: StringName) -> void:
	high_moving_camera = high_moving_camera_in(which)
	if ports != null and ports.body != null and ports.body.travel_zoom != null:
		ports.body.travel_zoom.high_mode = effective_high_moving()
		if high_moving_camera == TravelZoom.HIGH_ROUTE:
			ports.body.travel_zoom.forget_choice()
			_moving_saved = INF
	if ports != null and ports.ui != null:
		ports.ui.remember_settings()

func reset_high_heights() -> void:
	_poses[HIGH_VIEW] = high_preset()
	if ports != null and ports.body != null:
		ports.body.travel_zoom.forget_choice()
	_moving_saved = INF
	if mode() == HIGH_VIEW or (mode() == THIRD_PERSON and _covered):
		put_view(_poses[HIGH_VIEW])
	if ports != null and ports.ui != null:
		ports.ui.remember_settings()
		ports.ui.tell("High view heights reset (%d)." % int(roundf(high_preset().y)))

static func high_framing_in(saved: Variant) -> StringName:
	var named := StringName(str(saved))
	return named if HIGH_FRAMINGS.has(named) else HIGH_FRAMING_DEFAULT

func high_preset() -> Vector2:
	var spec: Dictionary = HIGH_FRAMINGS.get(high_framing, HIGH_FRAMINGS[HIGH_FRAMING_DEFAULT])
	return Vector2(TypedRead.num(spec, "pitch"), TypedRead.num(spec, "zoom"))

func high_yaw() -> float:
	var spec: Dictionary = HIGH_FRAMINGS.get(high_framing, HIGH_FRAMINGS[HIGH_FRAMING_DEFAULT])
	return TypedRead.num(spec, "yaw")

func preset_for(which: StringName) -> Vector2:
	return high_preset() if which == HIGH_VIEW else PRESETS[which]

func set_high_framing(which: StringName) -> void:
	var chosen: StringName = high_framing_in(which)
	high_framing = chosen
	_poses[HIGH_VIEW] = high_preset()
	ports.body.travel_zoom.forget_choice()
	if mode() == HIGH_VIEW or (mode() == THIRD_PERSON and _covered):
		put_view(_poses[HIGH_VIEW])
	ports.ui.remember_settings()

func oblique_view() -> void:
	high_framing = &"oblique"
	set_view_mode(HIGH_VIEW, true)
	ports.ui.remember_settings()

## The high view (View > High view; Escape's view in it): chosen, and put back as made.
func focus_room() -> void:
	set_view_mode(HIGH_VIEW, true)

## Third person (View > Third person): chosen, and put back as made.
func third_person() -> void:
	set_view_mode(THIRD_PERSON, true)

## First person (View > First person).
func first_person_view() -> void:
	set_view_mode(FIRST_PERSON)

## Goes to `which`: an orbit mode at the tilt and zoom it was left at, or with `as_made` as made (PRESETS); the eyes.
func set_view_mode(which: StringName, as_made: bool = false) -> void:
	if not which in ORDER:
		return
	if as_made and which == HIGH_VIEW:
		ports.body.travel_zoom.forget_choice()
	var from: StringName = mode()
	if from != which and from != FIRST_PERSON and _pose_shown and not (_covered and from == THIRD_PERSON):
		_poses[from] = shown_pose()
	if which == FIRST_PERSON:
		set_first_person(true)
	elif from == FIRST_PERSON:
		if as_made:
			_poses[which] = preset_for(which)
		set_first_person(false, which)
	else:
		ports.body.set_view_mode(which)
		if as_made:
			_poses[which] = preset_for(which)
		put_view(_poses[which])
	if from != mode():
		ports.ui.remember_settings()
	# The letters at the exits follow the mode: shown in third person only.
	third_keys.show()
	keep_looking()

## Whether the mouse turns the camera in the view shown without a button: third person with the setting ticked (first
## person's eyes always do, FirstPersonView).
func mouse_looks() -> bool:
	return third_mouse_look and mode() == THIRD_PERSON

func set_third_mouse_look(on: bool) -> void:
	third_mouse_look = on
	third_mouse_chosen = true
	keep_looking()

## The pointer held where the view shown looks with the mouse and nothing else has it (the large map), freed in an
## orbit view that does not; first person's eyes take and free it themselves (set_first_person(), Escape).
func keep_looking() -> void:
	if ports.body.first_person():
		return
	# The mark in the middle that a click acts on while the mouse looks (CommandRunner.mouse()).
	ports.ui.hud.crosshair.visible = mouse_looks()
	if mouse_looks() and not ports.ui.hud.map_large:
		if not ports.body.look.looking:
			ports.body.look.set_looking(true)
	elif ports.body.look.looking:
		ports.body.look.set_looking(false)

## Escape, the start and a jump to a room: the camera back on the character in the orbit mode shown, as made.
func reset_view() -> void:
	var target: StringName = orbit_mode()
	if target == HIGH_VIEW:
		var was_first: bool = mode() == FIRST_PERSON
		var resting: float = ports.body.zoom_base() if mode() == HIGH_VIEW and _pose_shown else _poses[HIGH_VIEW].y
		_poses[HIGH_VIEW] = Vector2(high_preset().x, resting)
		set_view_mode(HIGH_VIEW, false)
		if was_first:
			put_view(_poses[HIGH_VIEW])
		if ports != null and ports.ui != null:
			ports.ui.remember_settings()
		return
	set_view_mode(target, true)
	if ports != null and ports.ui != null:
		ports.ui.remember_settings()

## The camera at `pose` (tilt, zoom) for the mode shown, following the character: the high view faces north unless
## `keep_turn`, third person keeps the way it faces. Under a roof or in an instance the high view's pose stands in for
## third person's (keep_view()).
func put_view(pose: Vector2, keep_turn: bool = false) -> void:
	if mode() == THIRD_PERSON and _covered:
		pose = _poses[HIGH_VIEW]
	fit_rig()
	ports.body.travel_zoom.reset()
	ports.body.set_zoom_base(pose.y)
	ports.body.rig.pitch = clampf(pose.x, ports.body.rig.least_pitch, OrbitRig.PITCH_MOST)
	# The base as the room the camera is on shows it (view_scale()), which is what the pace keeps it at from the next
	# frame on (pace_zoom()): at 21 in a miniature at half size the camera stood at the full-size zoom for a frame and
	# then jumped in to 10.5.
	ports.body.rig.snap_zoom(ports.body.zoom_base() * view_scale())
	_zoom_shown = ports.body.rig.camera.size
	_was_zoom_easing = false
	ports.body.rig.camera.h_offset = 0.0
	if mode() == HIGH_VIEW and not keep_turn:
		ports.body.rig.align_yaw(high_yaw())
	if not ports.body_view.current.is_empty(): ports.body.rig.follow(ports.body.ghost if ports.body_view.peeking else ports.body.actor, true)
	ports.body.rig.update_camera()
	_pose_saved = shown_pose()
	_moving_saved = ports.body.travel_zoom.chosen
	_pose_shown = true

## Whether the map camera is third person's (OrbitRig.third, ThirdPersonCamera's rules): third person shown, not under a
## roof or in an instance (there it stands as the high view, keep_view()).
func third_rules() -> bool:
	return mode() == THIRD_PERSON and not _covered

## The rig set for the mode shown: third person's rules or the high view's, and the lowest tilt the player has there
## (third person's under the figure's level, the high view's PITCH_LEAST, under cover PITCH_LEAST_COVERED). The tilt is
## brought up to it where it stood lower.
func fit_rig() -> void:
	ports.body.rig.third = third_rules()
	ports.body.rig.least_pitch = least_tilt(mode(), _covered)
	ports.body.rig.pitch = maxf(ports.body.rig.pitch, ports.body.rig.least_pitch)

## The lowest tilt the player has in `which` mode, `covered` or not.
static func least_tilt(which: StringName, covered: bool) -> float:
	if covered:
		return OrbitRig.PITCH_LEAST_COVERED
	return ThirdPersonCamera.PITCH_LEAST if which == THIRD_PERSON else OrbitRig.PITCH_LEAST

## The closest zoom (a base, at full size) the player has in `which` mode.
static func closest_zoom(which: StringName) -> float:
	return ThirdPersonCamera.CLOSEST if which == THIRD_PERSON else OrbitRig.CLOSEST

## The tilt and the zoom the player has the map camera at: the rig's tilt and the base.
func shown_pose() -> Vector2:
	return Vector2(ports.body.rig.pitch, ports.body.zoom_base())

## The zoom Escape puts back (InputController.view_at_rest()).
func chosen_base() -> float:
	if orbit_mode() == HIGH_VIEW:
		return _poses[HIGH_VIEW].y
	return preset_for(orbit_mode()).y

func under_cover() -> bool:
	var window: MapWindow = ports.map.window()
	var here: String = ports.body_view.current
	if window == null or ports.map.catalogue() == null or not ports.map.catalogue().room_table.has(here):
		return false
	return TravelZoom.instance_place(window, here) or BakedRooms.indoor(ports.map.catalogue(), here)

func update_reset_offer() -> void:
	const LABEL := "Reset view"
	var detached: bool = not ports.body.first_person() and not ports.body_view.current.is_empty() and not ports.body.rig.follow_enabled
	if not detached and _reset_offer == null:
		return
	var quick: QuickButtons = ports.ui.hud.quick
	if detached:
		if quick.entries.size() < QuickButtons.MOST and quick.entry_of(LABEL) == null:
			quick.put(LABEL, "#view reset", QuickButtons.PRIORITY_LEAST)
			_reset_offer = quick.entry_of(LABEL)
	else:
		if quick.entry_of(LABEL) == _reset_offer:
			quick.take(LABEL)
		_reset_offer = null

## Each frame the map camera is shown: under a roof or in an instance third person stands at the high view's pose and
## the player's tilt keeps the old floor (OrbitRig.PITCH_LEAST_COVERED); out again it is itself, as it was left. A tilt
## or a zoom the player set and left for POSE_SAVE_AFTER is the mode's own, and saved.
static func same_height(a: float, b: float) -> bool:
	if is_inf(a) and is_inf(b):
		return true
	return is_finite(a) and is_finite(b) and is_equal_approx(a, b)

func keep_view(delta: float) -> void:
	update_reset_offer()
	if ports.body.first_person() or ports.body_view.current.is_empty():
		return
	var key: String = "%s|%s" % [ports.body_view.current, ports.map.window().active_frame if ports.map.window() != null else ""]
	if key != _covered_for:
		_covered_for = key
		var covered: bool = under_cover()
		if covered != _covered:
			if mode() == THIRD_PERSON and covered:
				# Kept to come back to: third person as the player left it outdoors.
				_poses[THIRD_PERSON] = shown_pose()
			_covered = covered
			if mode() == THIRD_PERSON:
				put_view(_poses[THIRD_PERSON])
				ports.body.rig.settle_keep()
			else:
				fit_rig()
			return
	if _covered and mode() == THIRD_PERSON:
		return
	var pose: Vector2 = shown_pose()
	var moving_height: float = ports.body.travel_zoom.chosen
	if (pose.is_equal_approx(_pose_saved) and same_height(moving_height, _moving_saved)) or ports.body.combat_camera.framing:
		_pose_unsaved = 0.0
		return
	_pose_unsaved += delta
	if _pose_unsaved >= POSE_SAVE_AFTER:
		_pose_unsaved = 0.0
		_poses[mode()] = pose
		_pose_saved = pose
		_moving_saved = moving_height
		ports.ui.remember_settings()

## The orbit modes' tilts and zooms as the profile keeps them (Settings, the character section "profile_view": "camera"); the
## mode itself is "view_mode".
func saved_view() -> Dictionary:
	var poses: Dictionary = {}
	for which: StringName in _poses:
		poses[String(which)] = [snappedf(_poses[which].x, 0.001), snappedf(_poses[which].y, 0.01)]
	poses["high_moving_camera"] = String(high_moving_camera)
	if high_moving_camera == TravelZoom.HIGH_HEIGHTS and ports != null and ports.body != null and is_finite(ports.body.travel_zoom.chosen):
		poses["high_moving"] = snappedf(ports.body.travel_zoom.chosen, 0.01)
	return poses

func restore_view(saved: Variant) -> void:
	_poses = PRESETS.duplicate()
	if ports != null and ports.body != null:
		ports.body.travel_zoom.forget_choice()
	if not saved is Dictionary:
		high_moving_camera = _global_high_moving
		if ports != null and ports.body != null and ports.body.travel_zoom != null:
			ports.body.travel_zoom.high_mode = effective_high_moving()
		_moving_saved = INF
		return
	var kept_poses: Dictionary = saved
	for which: StringName in PRESETS:
		var pose: Array = TypedRead.arr_of(kept_poses.get(String(which)))
		if pose.size() == 2 and is_finite(TypedRead.num_of(pose[1])):
			var tilt: float = clampf(TypedRead.num_of(pose[0]), least_tilt(which, false), OrbitRig.PITCH_MOST)
			var size: float = maxf(TypedRead.num_of(pose[1]), closest_zoom(which))
			_poses[which] = Vector2(tilt, size)
	high_moving_camera = high_moving_camera_in(kept_poses["high_moving_camera"]) if kept_poses.has("high_moving_camera") else _global_high_moving
	if ports != null and ports.body != null and ports.body.travel_zoom != null:
		ports.body.travel_zoom.high_mode = effective_high_moving()
		var moving_height: float = TypedRead.num(kept_poses, "high_moving", INF)
		if high_moving_camera == TravelZoom.HIGH_HEIGHTS and kept_poses.has("high_moving") and is_finite(moving_height):
			ports.body.travel_zoom.choose(maxf(moving_height, OrbitRig.CLOSEST) * maxf(ports.body.travel_zoom.room_scale, 0.001), INF)
		else:
			ports.body.travel_zoom.forget_choice()
		_moving_saved = ports.body.travel_zoom.chosen

func nearby_view() -> void:
	if ports.body_view.current.is_empty(): return
	set_first_person(false)
	ports.body.rig.follow_enabled = false
	ports.body.rig.focus = ports.map.window().center(ports.body_view.current) + Vector3.UP * 0.7
	ports.body.rig.snap_zoom(340.0)
	ports.body.rig.camera.h_offset = 0.0
	ports.body.rig.align_north()

func overview() -> void:
	if ports.body_view.current.is_empty() or not ports.map.window().horizon.built: return
	set_first_person(false)
	ports.body.rig.follow_enabled = false
	ports.body.rig.focus = (ports.map.window().horizon.minimum + ports.map.window().horizon.maximum) / 2 + Vector3.UP * 0.7
	var span: Vector3 = ports.map.window().horizon.maximum - ports.map.window().horizon.minimum
	ports.body.rig.snap_zoom(maxf(span.x, span.z) * 0.55 + 40.0)
	ports.body.rig.camera.h_offset = 0.0
	ports.body.rig.align_north()
	frame_view()
	# Fitted into the part of the window the panels leave free, not the whole of it.
	var available: Rect2 = ports.ui.hud.free_rect
	for attempt: int in range(24):
		var fits: bool = true
		for x: float in [ports.map.window().horizon.minimum.x, ports.map.window().horizon.maximum.x]:
			for z: float in [ports.map.window().horizon.minimum.z, ports.map.window().horizon.maximum.z]:
				if not available.has_point(ports.body.rig.camera.unproject_position(Vector3(x, ports.body.rig.focus.y, z))): fits = false
		if fits: break
		ports.body.rig.snap_zoom(ports.body.rig.camera.size * 1.1)
		frame_view()
		ports.body.rig.update_camera()
	# At this size every room is a few pixels across, and the distant map draws each one.
	_overview_size = ports.body.rig.camera.size
	ports.map.window().set_details_shown(false)
	# No room is drawn in detail, so the land may stand at its height right up to the character.
	ports.map.terrain.set_overview(true)

const AREA_START_SHARE: float = 1.0 / 3.0
const AREA_FULL_SHARE: float = 1.0

func whole_map_size() -> float:
	var window: MapWindow = ports.map.window()
	if window == null or window.horizon == null:
		return -1.0
	return outside_map_size(window.active_frame, window.horizon.ground_span())

static func outside_map_size(frame: StringName, ground_span: float) -> float:
	if frame != MapLayout.WORLD or ground_span < 0.0:
		return -1.0
	return ground_span * 0.55 + 40.0

const ATLAS_BEGIN: float = 250.0
const ATLAS_FULL: float = 800.0

static func atlas_amount(window: MapWindow, current: String, rig: OrbitRig, first_person: bool, enabled: bool) -> float:
	if not enabled or first_person or window == null or current.is_empty() or current != window.current:
		return 0.0
	var size: float = rig.seen_size()
	if size <= ATLAS_BEGIN or window.active_frame != MapLayout.WORLD or not window.horizon.built or window.horizon.frame != MapLayout.WORLD:
		return 0.0
	var map: MapCatalogue = window.catalogue
	if map == null or map.layout == null or not map.room_table.has(current) or map.layout.frame_of(current) != MapLayout.WORLD:
		return 0.0
	return smoothstep(log(ATLAS_BEGIN), log(ATLAS_FULL), log(size))

func area_amount() -> float:
	var whole: float = whole_map_size()
	if ports.body.first_person() or whole <= 0.0:
		return 0.0
	return amount_at(ports.body.rig.camera.size, whole)

func far_share() -> float:
	var whole: float = whole_map_size()
	if ports.body.first_person() or whole <= 0.0:
		return INF
	return ports.body.rig.camera.size / whole

## The areas' strength for a camera `size` where the whole map is framed at `whole`.
static func amount_at(size: float, whole: float) -> float:
	if whole <= 0.0:
		return 0.0
	return smoothstep(AREA_START_SHARE, AREA_FULL_SHARE, size / whole)

## Brings the detailed rooms back once the view is no longer the whole map: the camera zoomed,
## following the character again, or looking out of its eyes. At every ordinary zoom the floors
## and walls are drawn, however far out.
func keep_overview() -> void:
	if _overview_size < 0.0:
		return
	if ports.body.first_person() or ports.body.rig.follow_enabled or not is_equal_approx(ports.body.rig.camera.size, _overview_size):
		_overview_size = -1.0
		ports.map.window().set_details_shown(true)
		ports.map.terrain.set_overview(false)

## How far in the camera is for the figure it follows: the ghost while one is out, else the body (room_scale).
func view_scale() -> float:
	return walker.room_scale

## The room and frame the pace's bounds were last worked out for (TravelZoom.place_extent()).
var _bounds_for: String = ""

func set_resting_zoom(shown: float) -> void:
	var nearest: float = closest_zoom(THIRD_PERSON if ports.body.rig.third else HIGH_VIEW)
	ports.body.set_zoom_base(maxf(shown / maxf(view_scale(), 0.001), nearest))

func on_zoom_requested(wanted: float, was: float) -> void:
	if ports == null or ports.body == null or ports.body.rig == null:
		return
	if (ports.body.combat_camera != null and ports.body.combat_camera.framing) or _fight_framed:
		ports.body.rig.ease_zoom_to(wanted)
		_was_zoom_easing = true
		return
	if not ports.body.rig.follow_enabled or ports.body_view.current.is_empty():
		ports.body.rig.ease_zoom_to(wanted)
		_was_zoom_easing = true
		return
	ports.body.travel_zoom.high_mode = effective_high_moving()
	ports.body.travel_zoom.most_size = third_walk_most(ports.body.zoom_base(), effective_walk_camera()) if mode() == THIRD_PERSON else INF
	take_wheel(wanted, was)
	ports.body.rig.ease_zoom_to(wanted)
	_was_zoom_easing = true

func take_wheel(shown: float, was: float = -1.0) -> void:
	var prior: float = was if was > 0.0 else _zoom_shown
	var zoom: TravelZoom = ports.body.travel_zoom
	if mode() != THIRD_PERSON:
		var was_unset: bool = effective_high_moving() == TravelZoom.HIGH_HEIGHTS and not is_finite(zoom.chosen)
		if zoom.turned(shown, prior, ports.body.zoom_base() * view_scale(), Time.get_ticks_msec()):
			if was_unset and is_finite(zoom.chosen) and ports != null and ports.ui != null:
				ports.ui.tell("Moving height set to %d (resting %d)." % [int(roundf(zoom.chosen)), int(roundf(ports.body.zoom_base()))])
			return
	set_resting_zoom(shown / maxf(zoom.scale, 0.001))
	zoom.scale = shown / maxf(ports.body.zoom_base() * view_scale(), 0.001)

func pace_zoom(delta: float) -> void:
	keep_view(delta)
	follow_regime()
	third_keys.walker = walker
	third_keys.frame(delta)
	keep_overview()
	var followed: EntityView = ports.body.rig.follow_target as EntityView
	ports.body.rig.body_step = followed.step_ahead(delta) if followed != null else Vector3.ZERO
	ports.body.rig.follow_tighten = mode() == HIGH_VIEW and not ports.body.combat_camera.framing
	ports.body.rig.pace_smooth_enabled = not reduce_camera_motion and mode() == HIGH_VIEW and not ports.body.combat_camera.framing
	if ports.body.combat_camera.framing:
		if not _fight_framed:
			ports.body.rig.fold_look()
			ports.body.travel_zoom.reset()
			_fight_framed = true
		ports.body.rig.pace_velocity = Vector3.ZERO
		ports.body.rig.zoom_settled = true
		fight_over_ms = Time.get_ticks_msec() + FIGHT_EASE_MS
		return
	if Time.get_ticks_msec() < fight_over_ms or (_fight_framed and ports.body.combat_camera.easing()):
		ports.body.rig.pace_velocity = Vector3.ZERO
		return
	if _fight_framed:
		var chosen: float = player_zoom()
		if not is_equal_approx(chosen, ports.body.zoom_base() * view_scale()):
			ports.body.travel_zoom.reset()
			set_resting_zoom(chosen)
		ports.body.combat_camera.release()
		_zoom_shown = ports.body.rig.camera.size
		_was_zoom_easing = false
		_fight_framed = false
	if not ports.body.rig.follow_enabled or ports.body_view.current.is_empty():
		_zoom_shown = ports.body.rig.camera.size
		_was_zoom_easing = false
		ports.body.travel_zoom.weight = 0.0
		ports.body.rig.pace_weight = 0.0
		ports.body.rig.pace_velocity = Vector3.ZERO
		ports.body.rig.zoom_settled = true
		return
	var screen: Vector2 = ports.ui.hud.screen if ports.ui.hud.screen.x > 0.0 else ports.ui.viewport().get_visible_rect().size
	ports.body.travel_zoom.set_view(screen, ports.ui.hud.free_rect, ports.body.rig.yaw, ports.body.rig.pitch)
	ports.body.travel_zoom.room_scale = view_scale()
	var place_key: String = "%s|%s" % [ports.body_view.current, ports.map.window().active_frame]
	if place_key != _bounds_for:
		_bounds_for = place_key
		ports.body.travel_zoom.bounds = TravelZoom.place_extent(ports.map.window(), ports.body_view.current)
		ports.body.travel_zoom.under_rock = TravelZoom.rock_place(ports.map.window(), ports.body_view.current)
	ports.body.travel_zoom.high_mode = effective_high_moving()
	ports.body.travel_zoom.most_size = third_walk_most(ports.body.zoom_base(), effective_walk_camera()) if mode() == THIRD_PERSON else INF
	var wheel_easing: bool = ports.body.rig.zoom_easing()
	if wheel_easing:
		_was_zoom_easing = true
	elif _was_zoom_easing:
		_was_zoom_easing = false
		_zoom_shown = ports.body.rig.camera.size
	if not wheel_easing and (_zoom_shown < 0.0 or not is_equal_approx(ports.body.rig.camera.size, _zoom_shown)):
		take_wheel(ports.body.rig.camera.size)
	var base: float = ports.body.zoom_base() * view_scale()
	var size: float = minf(ports.body.travel_zoom.advance(delta, base, Time.get_ticks_msec()), ports.body.rig.max_zoom)
	if wheel_easing:
		ports.body.travel_zoom.scale = ports.body.rig.zoom_target() / maxf(base, 0.001)
	elif not is_equal_approx(size, ports.body.rig.camera.size):
		ports.body.rig.camera.size = size
		ports.body.rig.update_camera()
	ports.body.rig.pace_look = ports.body.travel_zoom.look
	ports.body.rig.pace_weight = ports.body.travel_zoom.weight
	ports.body.rig.pace_velocity = ports.body.travel_zoom.pace_velocity
	ports.body.rig.zoom_settled = ports.body.travel_zoom.at_rest()
	_zoom_shown = ports.body.rig.camera.size

func player_zoom() -> float:
	if _fight_framed and ports.body.combat_camera.at_rest():
		return ports.body.combat_camera.resting()
	if _fight_framed and not ports.body.combat_camera.easing():
		return ports.body.rig.zoom_target()
	return ports.body.zoom_base() * view_scale()

## Lifts the view so that what the camera follows sits in the middle of the part of the window
## the panels leave free, rather than in the middle of the window, where the transcript is.
func frame_view() -> void:
	var viewport_size: Vector2 = ports.ui.viewport().get_visible_rect().size
	var aspect: float = viewport_size.x / maxf(viewport_size.y, 1.0)
	var height: float = ports.body.rig.camera.size
	if ports.body.rig.camera.projection == Camera3D.PROJECTION_PERSPECTIVE:
		height *= maxf(1.0, 1.6 / aspect)
	var lift: float = 0.0 if mouse_looks() else ports.ui.hud.view_lift()
	ports.body.rig.camera.v_offset = -lift * height

func set_first_person(on: bool, to: StringName = &"") -> void:
	if on == ports.body.first_person():
		return
	if on and (ports.map.catalogue() == null or ports.body_view.current.is_empty()):
		return
	var left: StringName = mode()
	if not on and not to in PRESETS:
		to = orbit_mode()
	ports.body.set_view_mode(FIRST_PERSON if on else to)
	if not on:
		fit_rig()
	discovery.refresh_sight()
	keep_overview()
	if on and ports.body.rig.follow_enabled and not is_equal_approx(ports.body.travel_zoom.scale, 1.0):
		ports.body.rig.snap_zoom(ports.body.zoom_base() * view_scale())
	ports.body.travel_zoom.reset()
	ports.body.rig.pace_weight = 0.0
	ports.body.rig.pace_velocity = Vector3.ZERO
	ports.body.rig.zoom_settled = true
	if on:
		fps_map_angle = {"yaw": ports.body.rig.yaw, "pitch": ports.body.rig.pitch, "size": ports.body.rig.camera.size, "scale": view_scale(),
			"mode": left}
	_zoom_shown = ports.body.rig.camera.size
	_was_zoom_easing = false
	if on:
		_walls_before_fps = ports.map.window().transparent_walls
		ports.map.window().transparent_walls = false
		follow_regime()
		ports.body.rig.set_map_input(false)
		ports.body.fps.enable(ports.body.ghost if ports.body_view.peeking else ports.body.actor, eyes_yaw(left))
		ride_in(ports.body.ghost if ports.body_view.peeking else ports.body.actor)
		if ports.ui.hud.map_large:
			_map_took_pointer = true
		else:
			ports.body.look.set_looking(true)
		ports.ui.hud.crosshair.visible = true
	else:
		if fps_map_angle.is_empty():
			ports.body.rig.yaw = 0.0
			if ports.body.rig.follow_enabled:
				ports.body.rig.snap_zoom(ports.body.zoom_base() * view_scale())
		elif StringName(str(fps_map_angle.get("mode", HIGH_VIEW))) != to:
			ports.body.rig.yaw = TypedRead.num(fps_map_angle, "yaw")
			put_view(_poses[to], true)
		else:
			ports.body.rig.yaw = TypedRead.num(fps_map_angle, "yaw")
			ports.body.rig.pitch = TypedRead.num(fps_map_angle, "pitch")
			fit_rig()
			ports.body.rig.snap_zoom(TypedRead.num(fps_map_angle, "size") * view_scale() / maxf(TypedRead.num(fps_map_angle, "scale", 1.0), 0.001))
		fps_map_angle = {}
		_zoom_shown = ports.body.rig.camera.size
		_was_zoom_easing = false
		ports.body.fps.disable()
		ports.body.rig.camera.current = true
		ports.body.rig.set_map_input(true)
		ports.body.rig.update_camera()
		ports.map.window().transparent_walls = _walls_before_fps
		follow_regime()
		ports.body.actor.set_first_person(false)
		ports.body.ghost.set_first_person(false)
		ports.ui.hud.crosshair.visible = false
	if not ports.body_view.peeking and not ports.body_view.body_room.is_empty() and ports.map.catalogue().room_table.has(ports.body_view.body_room):
		if on:
			ports.body.set_facing(fps_forward())
		ports.session.occupants.change_view(ports.body.facing(), walker.crowd_look(), on)
	ports.ui.remember_settings()

## Opens or closes the large map. It is dragged and clicked, so it needs the pointer, which looking
## (out of the character's eyes, or third person turned by the mouse) has taken: opening it lets the pointer go, and
## closing it gives the pointer back to the view that had it, or that was opened while it was up.
func set_large_map(on: bool) -> void:
	if on == ports.ui.hud.map_large:
		return
	if on:
		_map_took_pointer = ports.body.look.looking
		if ports.body.look.looking:
			ports.body.look.set_looking(false)
	ports.ui.hud.set_map_large(on)
	if not on:
		if _map_took_pointer:
			ports.body.look.set_looking(true)
		_map_took_pointer = false

## Each frame: while the large map is up the pointer is its own, whatever took it for looking since; it goes back to the
## view that took it when the map closes (set_large_map()). The same rule for an open dialog and for the held free key
## (FIX.677): while any dialog of the DialogStack is open, or the free key is held (#pointer), the pointer is free and the view
## does not turn; when the last one closes and the key is up, looking resumes, but only if it was looking before.
func keep_map_pointer(tree: SceneTree = null) -> void:
	if ports.ui.hud.map_large:
		if look.looking:
			_map_took_pointer = true
			look.set_looking(false)
		return
	var wanted: bool = pointer_wanted(tree)
	if wanted and look.looking:
		_free_took_pointer = true
		look.set_looking(false)
	elif not wanted and _free_took_pointer:
		_free_took_pointer = false
		look.set_looking(true)

## Whether something needs the pointer free while the view would look (FIX.677): an open dialog (DialogStack), or the
## free key held.
func pointer_wanted(tree: SceneTree) -> bool:
	if _free_hold != null and not _free_hold.ended:
		return true
	return tree != null and (DialogStack.needs_pointer(tree) or ports.ui.viewport().get_embedded_subwindows().any(
		func(window: Window) -> bool: return window is PopupMenu and window.visible))

## Puts the first-person camera in this figure's eyes, and hides that figure and only that one:
## during a peek the body stays in sight where it was left.
func ride_in(figure: EntityView) -> void:
	if not ports.body.first_person():
		return
	ports.body.fps.target = figure
	ports.body.actor.set_first_person(figure == ports.body.actor)
	ports.body.ghost.set_first_person(figure == ports.body.ghost)

## Turns the view to face north without changing the zoom: the map camera, or the character's eyes.
func face_north() -> void:
	if ports.body.first_person():
		ports.body.fps.face_north()
	else:
		ports.body.rig.align_north()

func toggle_walls() -> void:
	ports.map.window().transparent_walls = not ports.map.window().transparent_walls
