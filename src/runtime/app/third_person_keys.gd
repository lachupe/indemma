class_name ThirdPersonKeys
extends RefCounted

# The walking letters in third person (FEAT.292; the user, 2026-11-16, trying FEAT.291's view: "Without wasd switching as
# well does not feel proper yet"): W/A/S/D go away from the camera, left, towards it and right, by the one mapping first
# person uses (RelativeKeys), with the bearing the orbit camera looks along (its yaw). Defaults chosen 2026-11-16, the
# user may change them:
#   - on by default in third person; Settings > Interface > "Letters follow the camera" (`on`, the user settings
#     "relative_keys") turns it off, absolute everywhere. The high view stays absolute even when turned by right-drag;
#     first person is its own (CameraController.fps_direction()); the keypad keeps its compass in every view;
#   - a slow turn across a diagonal changes the mapping once (RelativeKeys.HOLD_DEGREES, the quadrant held here);
#   - a stair: W or S goes up or down where its compass way is no exit of the room and the room's way up or down has its
#     stairwell on that side of the figure (stair_for()): first person's "the way ahead is a stair" without its pitch,
#     which means nothing for an orbit camera that always looks down at the figure;
#   - the letters stand at the exits of the body's room while they mean something else than the compass (show()), the
#     same SteadyLabel as the exits' own words (RoomExits.marker_label()) at the place the room keeps for each exit's
#     marker (RoomExits.EXIT_POINTS);
#   - two actions turn the orbit camera a quarter (turn(), `view.turn_left` / `view.turn_right`: comma and period, and
#     the Left and Right arrows), eased over TURN_SECONDS, in the high view and third person; the turn ends facing a
#     compass way exactly, the mapping on it.
# Only the four letters come here (InputController.play_action() with `compass` false): typed words, aliases, speedwalk,
# clicks and the keypad send their compass words as they are.

const TURN_SECONDS: float = 0.3
## The letters' look: warm, clear of the exits' warning colours, a little larger than their words.
const LETTER_COLOR := Color(1.0, 0.88, 0.4)
const LETTER_PIXELS: float = 22.0
## The node under the body's room view that holds the letters.
const NODE_NAME: String = "KeyLetters"
## The movement letters by their map meaning, in the order they are shown at a shared exit.
const LETTERS: Array[String] = ["north", "west", "south", "east", "up", "down"]

var ports: Contexts
var walker: Walker
## Whether the letters follow the camera in third person (the setting).
var on: bool = true
## The quadrant the mapping stands on (RelativeKeys.quadrant()); -1 before any.
var _held: int = -1
## A quarter turn under way: the yaw it set out from, how far it turns, how long it has run, the yaw last written.
var _turning: bool = false
var _turn_from: float = 0.0
var _turn_by: float = 0.0
var _turn_time: float = 0.0
var _turn_wrote: float = 0.0
## What the letters shown were made for (show()), and their node.
var _shown_for: String = ""
var _asked_for: String = ""
var _shown: Node3D

func _init(explorer_ports: Contexts) -> void:
	ports = explorer_ports

## Whether the letters follow the camera now: third person with the setting on.
func active() -> bool:
	return on and ports.body.view_mode() == CameraController.THIRD_PERSON

## Where the orbit camera looks, clockwise from north (its yaw: the rig stands at +sin, +cos of it from what it looks at).
func bearing() -> float:
	return fposmod(-ports.body.rig.yaw, TAU)

## The quadrant the mapping stands on, held across the diagonals; during a quarter turn the one it turns to.
func ahead() -> int:
	if not _turning:
		_held = RelativeKeys.quadrant(bearing(), _held)
	return _held

## The compass word a movement letter (by its map meaning) sends in third person.
func direction(letter: String) -> String:
	var ahead_now: int = ahead()
	return RelativeKeys.word(letter, ahead_now, stair_for(letter, ahead_now))

## The way up or down W or S goes instead of its compass way: where that compass way is no exit of the body's room and
## the room's way up or down (an exit MUME lists) has its stairwell on that side of the figure; else "".
func stair_for(letter: String, ahead_now: int) -> String:
	if letter != "north" and letter != "south":
		return ""
	var here: String = ports.body_view.current
	var catalogue: MapCatalogue = ports.map.catalogue()
	if catalogue == null or walker == null or not catalogue.rooms.has(here):
		return ""
	var compass: String = RelativeKeys.word(letter, ahead_now)
	if not catalogue.known_targets(here, compass).is_empty():
		return ""
	var feet: Vector3 = ports.body.actor.global_position
	for way: String in ["up", "down"]:
		var way_exit: Dictionary = TypedRead.dict(catalogue.exits_of(here), way)
		if not TypedRead.arr(way_exit, "flags").has("EXIT"):
			continue
		var box: AABB = walker.stairwell_box(here, way)
		var off := Vector2(box.get_center().x - feet.x, box.get_center().z - feet.z)
		if not box.has_volume() or off.length() < 0.5:
			continue
		# Clockwise from north (-z), as the bearing.
		if RelativeKeys.quadrant(atan2(off.x, -off.y)) == RelativeKeys.COMPASS.find(compass):
			return way
	return ""

## Turns the orbit camera a quarter, `steps` +1 to the right and -1 to the left, to face the next compass way exactly.
func turn(steps: int) -> void:
	if ports.body.first_person():
		return
	var to: int = posmod(ahead() + steps, 4)
	var rig: OrbitRig = ports.body.rig
	_turn_from = rig.yaw
	_turn_by = wrapf(-float(to) * PI * 0.5 - rig.yaw, -PI, PI)
	# The short way round, but always the way asked: from a bearing held past a diagonal the quarter can be more.
	if steps > 0 and _turn_by > 0.0:
		_turn_by -= TAU
	elif steps < 0 and _turn_by < 0.0:
		_turn_by += TAU
	_turn_time = 0.0
	_turn_wrote = rig.yaw
	_turning = true
	_held = to

## Whether a quarter turn is under way.
func turning() -> bool:
	return _turning

## Each frame the map camera is shown (CameraController.pace_zoom()): the quarter turn eased on, the letters kept.
func frame(delta: float) -> void:
	if _turning:
		var rig: OrbitRig = ports.body.rig
		if not is_equal_approx(rig.yaw, _turn_wrote):
			# The player took the camera by hand.
			_turning = false
		else:
			_turn_time += delta
			var through: float = clampf(_turn_time / TURN_SECONDS, 0.0, 1.0)
			rig.yaw = _turn_from + _turn_by * smoothstep(0.0, 1.0, through)
			if through >= 1.0:
				rig.yaw = wrapf(_turn_from + _turn_by, -PI, PI)
				_turning = false
			_turn_wrote = rig.yaw
			rig.update_camera()
	show()

## The letters each exit of the body's room is reached by now, {direction: "W"}, or {} where they do not follow the
## camera. Up and down carry their own letters too, and W or S where a stair takes it.
func letters() -> Dictionary:
	var found: Dictionary = {}
	var here: String = ports.body_view.current
	var catalogue: MapCatalogue = ports.map.catalogue()
	if not active() or catalogue == null or not catalogue.rooms.has(here):
		return found
	for letter: String in LETTERS:
		var key: String = letter_key(letter)
		var way: String = direction(letter)
		if key.is_empty() or catalogue.known_targets(here, way).is_empty():
			continue
		found[way] = key if not found.has(way) else "%s %s" % [found[way], key]
	return found

## The key a movement letter is on: the first plain chord bound to its walk (W for `#walk forward`), "" where none.
func letter_key(letter: String) -> String:
	var walk: String = "#walk " + str({"north": "forward", "south": "back", "west": "left", "east": "right"}.get(letter, letter))
	for chord: InputBindings.Chord in ports.ui.hud.bindings.chords_of(walk):
		if not (chord.physical or chord.ctrl or chord.shift or chord.alt or chord.meta):
			return chord.text
	return ""

## The letters at the exits of the body's room, made again when the room, its view or the mapping changed, and taken
## away outside third person or with the setting off.
func show() -> void:
	var here: String = ports.body_view.current
	var view: MapRoomView = ports.map.window().view_of(here) if ports.map.window() != null and active() else null
	# Asked again only when what they hang on moved: the room, its view, the quadrant, the figure (a stair's side).
	var feet: Vector3 = ports.body.actor.global_position.snapped(Vector3.ONE * 0.5)
	var asked: String = "%s|%d|%d|%s|%s" % [here, view.get_instance_id() if view != null else 0, ahead() if view != null else -1, feet, on]
	if asked == _asked_for and (_shown_for.ends_with("|{}") or is_instance_valid(_shown)):
		return
	_asked_for = asked
	var shown: Dictionary = letters() if view != null else {}
	var key: String = "%s|%d|%s" % [here, view.get_instance_id() if view != null else 0, str(shown)]
	if key == _shown_for and (shown.is_empty() or is_instance_valid(_shown)):
		return
	_shown_for = key
	if is_instance_valid(_shown):
		# Out of the tree at once, so that the next keeps the name.
		if _shown.get_parent() != null:
			_shown.get_parent().remove_child(_shown)
		_shown.queue_free()
	_shown = null
	if shown.is_empty():
		return
	_shown = Node3D.new()
	_shown.name = NODE_NAME
	view.add_child(_shown)
	var points: Dictionary = view.get_meta(RoomExits.EXIT_POINTS, {})
	for way: String in shown:
		if not points.has(way):
			continue
		var point: Vector3 = points[way]
		# Over the exit's own words where it has some, else low over the floor at the exit.
		var lift: float = 1.15 if worded(view, way) else (0.35 if Grid.SIDES.has(way) else 0.6)
		var label: Label3D = RoomExits.marker_label(view, str(shown[way]), point + Vector3.UP * lift, LETTER_COLOR, _shown)
		(label as SteadyLabel).target_pixels = LETTER_PIXELS
		(label as SteadyLabel).kind = LabelKinds.LETTERS
		label.visibility_range_end = 0.0
		label.no_depth_test = true
		label.render_priority = 2

## Whether the exit `way` of `view` carries a label of its own (RoomExits.build_exit_marker()).
static func worded(view: MapRoomView, way: String) -> bool:
	for label: Label3D in view.exit_labels:
		if is_instance_valid(label) and label.get_parent() != null and String(label.get_parent().name).ends_with("_" + way):
			return true
	return false
