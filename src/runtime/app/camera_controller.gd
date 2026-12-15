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
var editor: OverlayEditor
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
const THIRD_MOUSE_KEY: String = "third_person_mouse"
var look := MouseLook.new()

func _init(explorer_ports: Contexts) -> void:
	ports = explorer_ports
	third_keys = ThirdPersonKeys.new(explorer_ports)
	look.allowed = func() -> bool: return ports.body.first_person() or mouse_looks()

## Lets go of the peers and the ports, which hold the lifecycle that holds this (a cycle otherwise).
func release() -> void:
	# The pointer's question asks this controller back (a cycle otherwise).
	look.allowed = Callable()
	walker = null
	third_keys.walker = null
	editor = null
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

## Where the land's cut along the line of sight starts for a body with its feet at `feet`: the feet, and in third person
## the figure's middle (SightCone.MIDDLE), its low line's own start (ThirdPersonCamera.CUT_UNDER).
func cut_from(feet: Vector3) -> Vector3:
	return SightCone.figure(feet, view_scale()) if ports.body.rig.third else feet

var _zoom_shown: float = -1.0
## The player's own zoom when the combat camera took the camera for a fight, which is what it
## eases back to afterwards unless the player zoomed or panned during it, or -1 outside a fight;
## and until when the pace keeps its hands off.
var _fight_size: float = -1.0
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

## Where the first-person camera looks, flat on the floor.
func fps_forward() -> Vector3:
	return Vector3(-sin(ports.body.fps.yaw), 0.0, -cos(ports.body.fps.yaw))

## The compass word a movement letter sends in the first-person view: up or down where the view is
## on the room's way up or down (FirstPersonView.vertical), and otherwise the compass direction the
## letter means with the view facing as it does. It is always a word MUME knows.
func fps_direction(letter: String) -> String:
	var ways: Dictionary = {}
	if ports.map.catalogue() != null and ports.map.catalogue().rooms.has(ports.body_view.current):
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
## What the player is told and the menus say.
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
## What stands between the map camera and the figure, left out (the palette shaders' globals; the explorer sends them
## each frame, SightClear.send()).
var sight := SightClear.new()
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
	ports.ui.tell(NAMES[mode()] + ("; under a roof the camera looks down as in the high view." if mode() == THIRD_PERSON and _covered else "."))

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
		"high_framing": String(high_framing),
		"mouse_sensitivity": mouse_sensitivity,
		"mouse_invert_x": mouse_invert_x,
		"mouse_invert_y": mouse_invert_y,
		"wheel_zoom_speed": wheel_zoom_speed,
		"touchpad_gestures": touchpad_gestures,
		"alt_left_orbit": alt_left_orbit,
	}
	if third_mouse_chosen:
		saved[THIRD_MOUSE_KEY] = third_mouse_look
	return saved.merged(LabelKinds.saved())

func load_settings(settings: Dictionary) -> void:
	third_keys.on = TypedRead.flag(settings, "relative_keys", true)
	walk_camera = walk_camera_in(settings.get("walking_camera", ""))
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
	set_view_mode(orbit_mode(), true)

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
	ports.body.rig.camera.size = ports.body.zoom_base() * view_scale()
	_zoom_shown = ports.body.rig.camera.size
	ports.body.rig.camera.h_offset = 0.0
	if mode() == HIGH_VIEW and not keep_turn:
		ports.body.rig.align_yaw(high_yaw())
	if not ports.body_view.current.is_empty(): ports.body.rig.follow(ports.body.ghost if ports.body_view.peeking else ports.body.actor, true)
	ports.body.rig.update_camera()
	_pose_saved = shown_pose()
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
	return preset_for(orbit_mode()).y

## Whether the body's room is under a roof or the ground, or in an instance: where third person stands at the high
## view's tilt (FEAT.291; FEAT.293 decides more).
func under_cover() -> bool:
	var window: MapWindow = ports.map.window()
	var here: String = ports.body_view.current
	if window == null or ports.map.catalogue() == null or not ports.map.catalogue().rooms.has(here):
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
	if pose.is_equal_approx(_pose_saved) or ports.body.combat_camera.framing:
		_pose_unsaved = 0.0
		return
	_pose_unsaved += delta
	if _pose_unsaved >= POSE_SAVE_AFTER:
		_pose_unsaved = 0.0
		_poses[mode()] = pose
		_pose_saved = pose
		ports.ui.remember_settings()

## The orbit modes' tilts and zooms as the profile keeps them (Settings, the character section "profile_view": "camera"); the
## mode itself is "view_mode".
func saved_view() -> Dictionary:
	var poses: Dictionary = {}
	for which: StringName in _poses:
		poses[String(which)] = [snappedf(_poses[which].x, 0.001), snappedf(_poses[which].y, 0.01)]
	return poses

## Takes the tilts and zooms a profile kept (saved_view()); what is missing or unreadable is left as made.
func restore_view(saved: Variant) -> void:
	_poses = PRESETS.duplicate()
	if not saved is Dictionary:
		return
	var kept_poses: Dictionary = saved
	for which: StringName in PRESETS:
		var pose: Array = TypedRead.arr_of(kept_poses.get(String(which)))
		if pose.size() == 2:
			var tilt: float = clampf(TypedRead.num_of(pose[0]), least_tilt(which, false), OrbitRig.PITCH_MOST)
			var size: float = clampf(TypedRead.num_of(pose[1]), closest_zoom(which), 400.0)
			_poses[which] = Vector2(tilt, size)

func nearby_view() -> void:
	if ports.body_view.current.is_empty(): return
	set_first_person(false)
	ports.body.rig.follow_enabled = false
	ports.body.rig.focus = ports.map.window().center(ports.body_view.current) + Vector3.UP * 0.7
	ports.body.rig.camera.size = 340
	ports.body.rig.camera.h_offset = 0.0
	ports.body.rig.align_north()

func overview() -> void:
	if ports.body_view.current.is_empty() or not ports.map.window().horizon.built: return
	set_first_person(false)
	ports.body.rig.follow_enabled = false
	ports.body.rig.focus = (ports.map.window().horizon.minimum + ports.map.window().horizon.maximum) / 2 + Vector3.UP * 0.7
	var span: Vector3 = ports.map.window().horizon.maximum - ports.map.window().horizon.minimum
	ports.body.rig.camera.size = maxf(span.x, span.z) * 0.55 + 40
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
		ports.body.rig.camera.size *= 1.1
		frame_view()
		ports.body.rig.update_camera()
	# At this size every room is a few pixels across, and the distant map draws each one.
	_overview_size = ports.body.rig.camera.size
	ports.map.window().set_details_shown(false)
	# No room is drawn in detail, so the land may stand at its height right up to the character.
	ports.map.terrain.set_overview(true)

## The map's areas (world_terrain.gdshader's area_amount; the user, 2026-10-11: "up from 1/3 of full map distance"): 0
## below AREA_START_SHARE of the whole-map view's camera size, rising to 1 at AREA_FULL_SHARE of it; 0 looking out of the
## eyes. The whole-map size is the overview's as framed (_overview_size), else worked out as overview() starts it.
const AREA_START_SHARE: float = 1.0 / 3.0
const AREA_FULL_SHARE: float = 1.0

func whole_map_size() -> float:
	if _overview_size > 0.0:
		return _overview_size
	var horizon: MapHorizon = ports.map.window().horizon if ports.map.window() != null else null
	if horizon == null or not horizon.built:
		return -1.0
	var span: Vector3 = horizon.maximum - horizon.minimum
	return maxf(span.x, span.z) * 0.55 + 40.0

const ATLAS_BEGIN: float = 460.0
const ATLAS_FULL: float = 1500.0

static func atlas_amount(window: MapWindow, current: String, rig: OrbitRig, first_person: bool, enabled: bool) -> float:
	if not enabled or first_person or window == null or current.is_empty() or current != window.current:
		return 0.0
	var size: float = rig.seen_size()
	if size <= ATLAS_BEGIN or window.active_frame != MapLayout.WORLD or not window.horizon.built or window.horizon.frame != MapLayout.WORLD:
		return 0.0
	var map: MapCatalogue = window.catalogue
	if map == null or map.layout == null or not map.rooms.has(current) or map.layout.frame_of(current) != MapLayout.WORLD:
		return 0.0
	return smoothstep(log(ATLAS_BEGIN), log(ATLAS_FULL), log(size))

func area_amount() -> float:
	var whole: float = whole_map_size()
	if ports.body.first_person() or whole <= 0.0:
		return 0.0
	return amount_at(ports.body.rig.camera.size, whole)

## How far out the map camera is, as its size over the whole-map view's (1 at the whole map, less nearer in); INF looking out of
## the eyes or without a whole-map size. What the far map's place names (PlaceLabels.visible_tiers(&"far", ...)) are chosen by.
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

## Takes the map camera out while the character is on the move and back in when it stops, while
## the camera follows it. A zoom somebody else set -- the wheel, a view -- is the player's own and
## becomes the base the pace works from.
##
## A fight is the exception. The combat camera eases in when one starts and back out when it is
## over, and none of the sizes it shows is the player's choice: taken for one, each frame of its
## ease would become the base, divided by however far out the pace had the camera, and a fight
## begun on the move would leave the camera closed in on the character afterwards. So the pace
## leaves the camera alone from the fight's start until its ease back has had time to finish.
## Both work from the player's own zoom, the base: the combat camera frames the fight no wider
## than it and eases back to it, and the pace there was before the fight is dropped at its start.
## Both used to keep the size the pace had the camera at instead, and a fight begun on the move
## ended with the camera easing out to that size, and only then, as the pace let go, back in. A
## camera back at the base afterwards is where the pace takes up again. A camera anywhere else
## was zoomed or panned by the player during the fight, and the combat camera left it where they
## put it: that size is theirs, and the pace starts over from it. The base is shown closer in a
## smaller room (view_scale()), and so is the size a fight is framed within and eased back to
## (player_zoom()): it was the base itself, and in a miniature at half size a fight zoomed out to
## the combat camera's closest, eased out to the base afterwards and then snapped back in.
func pace_zoom(delta: float) -> void:
	keep_view(delta)
	follow_regime()
	third_keys.walker = walker
	third_keys.frame(delta)
	keep_overview()
	if ports.body.combat_camera.framing:
		if _fight_size < 0.0:
			# The fight's middle is followed from where the view looks now, not from the character.
			ports.body.rig.fold_look()
			ports.body.travel_zoom.reset()
			_fight_size = ports.body.zoom_base() * view_scale()
		fight_over_ms = Time.get_ticks_msec() + FIGHT_EASE_MS
		return
	if Time.get_ticks_msec() < fight_over_ms:
		return
	if _fight_size >= 0.0:
		if not is_equal_approx(ports.body.rig.camera.size, _fight_size):
			ports.body.travel_zoom.reset()
			ports.body.set_zoom_base(ports.body.rig.camera.size / maxf(view_scale(), 0.001))
		_zoom_shown = ports.body.rig.camera.size
		_fight_size = -1.0
	if not ports.body.rig.follow_enabled or ports.body_view.current.is_empty():
		_zoom_shown = ports.body.rig.camera.size
		# A view that does not follow looks where it was put; the pace starts afresh once it does.
		ports.body.travel_zoom.weight = 0.0
		ports.body.rig.pace_weight = 0.0
		return
	if _zoom_shown < 0.0 or not is_equal_approx(ports.body.rig.camera.size, _zoom_shown):
		ports.body.set_zoom_base(ports.body.rig.camera.size / maxf(ports.body.travel_zoom.scale * view_scale(), 0.001))
	var screen: Vector2 = ports.ui.hud.screen if ports.ui.hud.screen.x > 0.0 else ports.ui.viewport().get_visible_rect().size
	ports.body.travel_zoom.set_view(screen, ports.ui.hud.free_rect, ports.body.rig.yaw, ports.body.rig.pitch)
	ports.body.travel_zoom.room_scale = view_scale()
	# In a place drawn apart -- an instance, a miniature drawn smaller -- the pace frames no more than the place.
	var place_key: String = "%s|%s" % [ports.body_view.current, ports.map.window().active_frame]
	if place_key != _bounds_for:
		_bounds_for = place_key
		ports.body.travel_zoom.bounds = TravelZoom.place_extent(ports.map.window(), ports.body_view.current)
		# Under rock (Moria, a cave) the pace goes out less far (TravelZoom.ROCK_MAX_SIZE).
		ports.body.travel_zoom.under_rock = TravelZoom.rock_place(ports.map.window(), ports.body_view.current)
	# Third person walks far less than the high view: out to twice the closest zoom at the most, and not at all from there on;
	# less again, or not at all, as the Walking camera setting says.
	ports.body.travel_zoom.most_size = third_walk_most(ports.body.zoom_base(), walk_camera) if mode() == THIRD_PERSON else INF
	# In a smaller room -- a miniature's -- the camera closes in as far as the room is smaller (its scale).
	var size: float = minf(ports.body.travel_zoom.advance(delta, ports.body.zoom_base() * view_scale(), Time.get_ticks_msec()), ports.body.rig.max_zoom)
	# The view settles on the ground the steps covered while the pace has the camera out.
	ports.body.rig.pace_look = ports.body.travel_zoom.look
	ports.body.rig.pace_weight = ports.body.travel_zoom.weight
	if not is_equal_approx(size, ports.body.rig.camera.size):
		ports.body.rig.camera.size = size
		ports.body.rig.update_camera()
	_zoom_shown = ports.body.rig.camera.size

## The zoom the player chose, which a fight is framed within and eased back to: the base, as it is
## shown in the room the camera is on (view_scale()), except just after a fight, before the pace has
## taken up a zoom the player set during it. A camera the combat camera is not easing, and that is
## not back at the base, is where the player put it -- and a second fight begun within that moment
## would otherwise ease back to the base the player had already left.
func player_zoom() -> float:
	if _fight_size >= 0.0 and not ports.body.combat_camera.easing() and not is_equal_approx(ports.body.rig.camera.size, _fight_size):
		return ports.body.rig.camera.size
	return ports.body.zoom_base() * view_scale()

## Lifts the view so that what the camera follows sits in the middle of the part of the window
## the panels leave free, rather than in the middle of the window, where the transcript is.
func frame_view() -> void:
	var viewport_size: Vector2 = ports.ui.viewport().get_visible_rect().size
	var aspect: float = viewport_size.x / maxf(viewport_size.y, 1.0)
	var height: float = ports.body.rig.camera.size
	if ports.body.rig.camera.projection == Camera3D.PROJECTION_PERSPECTIVE:
		height *= maxf(1.0, 1.6 / aspect)
	ports.body.rig.camera.v_offset = -ports.ui.hud.view_lift() * height

## Plays from the character's own eyes, or goes back to the map camera above, in the orbit mode `to` (the one the eyes
## were taken from where it is left out). Inside a room there is nothing to cut away, so walls stay solid and roofed and
## underground rooms get their ceilings; the figure the camera rides in is hidden, and the mouse is taken to look around.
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
	# What the eyes see of rooms not discovered is there only while looking out of them: gone before the
	# map's first frame, and back as they open.
	discovery.refresh_sight()
	keep_overview()
	# The pace belongs to the view it was taken in: the map camera is left at the zoom the player
	# chose, and steps taken looking out of the character's eyes do not zoom the map afterwards. That
	# zoom as the room shows it (view_scale()): the base itself stood the camera at the full-size zoom in
	# a miniature, which it jumped in from on the first frame back on the map.
	if on and ports.body.rig.follow_enabled and ports.body.travel_zoom.scale > 1.0:
		ports.body.rig.camera.size = ports.body.zoom_base() * view_scale()
	ports.body.travel_zoom.reset()
	ports.body.rig.pace_weight = 0.0
	if on:
		# Kept to go back to: the map camera as the player had it, at their own zoom, and the size of the
		# room it was on, which the eyes may leave for a room of another size.
		fps_map_angle = {"yaw": ports.body.rig.yaw, "pitch": ports.body.rig.pitch, "size": ports.body.rig.camera.size, "scale": view_scale(),
			"mode": left}
	_zoom_shown = ports.body.rig.camera.size
	if on:
		if editor.enabled:
			editor.set_enabled(false)
		_walls_before_fps = ports.map.window().transparent_walls
		ports.map.window().transparent_walls = false
		# As far as the eyes see, the distant map beyond (MapWindow.EYES_REACH); and then the ceilings, over the
		# rooms that are left: set first, they were built over the whole window only for most of it to go (75-85 ms
		# against 23-37, the review of 2026-09-30). MapWindow.set_view_regime() keeps that order.
		follow_regime()
		ports.body.rig.set_process_unhandled_input(false)
		ports.body.fps.enable(ports.body.ghost if ports.body_view.peeking else ports.body.actor, ports.body.rig.yaw)
		ride_in(ports.body.ghost if ports.body_view.peeking else ports.body.actor)
		# With the large map up the pointer stays the map's until it closes (set_large_map()).
		if ports.ui.hud.map_large:
			_map_took_pointer = true
		else:
			ports.body.look.set_looking(true)
		ports.ui.hud.crosshair.visible = true
		ports.ui.tell("First-person view. Esc frees the pointer, and Esc again takes it back; V goes back to the map.")
	else:
		# The map camera comes back as it was before the eyes were taken: turned, tilted and zoomed
		# as the player left it. It used to take the way the eyes last looked, which left the map
		# turned at whatever angle the mouse had ended on. With nothing kept it faces north. Its zoom is
		# the one kept, in the measure of the room the camera is on now (view_scale()), which the pace
		# holds it at from the next frame on (pace_zoom()): kept as it was, it stood a frame at the size
		# of the room left, the full-size zoom in a miniature walked into looking out of the eyes.
		if fps_map_angle.is_empty():
			ports.body.rig.yaw = 0.0
			if ports.body.rig.follow_enabled:
				ports.body.rig.camera.size = ports.body.zoom_base() * view_scale()
		elif StringName(str(fps_map_angle.get("mode", HIGH_VIEW))) != to:
			# Back to another orbit mode than the one the eyes were taken from (V's round, a direct action): that mode as
			# it was left, turned as the map camera was.
			ports.body.rig.yaw = TypedRead.num(fps_map_angle, "yaw")
			put_view(_poses[to], true)
		else:
			ports.body.rig.yaw = TypedRead.num(fps_map_angle, "yaw")
			ports.body.rig.pitch = TypedRead.num(fps_map_angle, "pitch")
			fit_rig()
			ports.body.rig.camera.size = TypedRead.num(fps_map_angle, "size") * view_scale() / maxf(TypedRead.num(fps_map_angle, "scale", 1.0), 0.001)
		fps_map_angle = {}
		_zoom_shown = ports.body.rig.camera.size
		ports.body.fps.disable()
		ports.body.rig.camera.current = true
		ports.body.rig.set_process_unhandled_input(true)
		ports.body.rig.update_camera()
		ports.map.window().transparent_walls = _walls_before_fps
		follow_regime()
		ports.body.actor.set_first_person(false)
		ports.body.ghost.set_first_person(false)
		ports.ui.hud.crosshair.visible = false
		ports.ui.tell("Map view.")
	# The crowd was laid out for what the other view saw: from the eyes, a crowd spread for the map camera can
	# stand beside or behind them. Everyone walks to where this view sees them (RoomOccupants.relay_view()).
	if not ports.body_view.peeking and not ports.body_view.body_room.is_empty() and ports.map.catalogue().rooms.has(ports.body_view.body_room):
		if on:
			ports.body.set_facing(fps_forward())
		ports.session.occupants.relay_view(ports.body.facing(), walker.crowd_look(), on)
	ports.ui.remember_settings()

## Opens the minimap up large over the world, or puts it back in its corner (M, Map > Large map).
## The keys still play while it is open: the map follows each step.
func toggle_large_map() -> void:
	set_large_map(not ports.ui.hud.map_large)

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
	return tree != null and DialogStack.needs_pointer(tree)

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
