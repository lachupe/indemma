class_name FirstPersonView
extends Node3D

# Playing from the character's own eyes: a camera at eye height in whichever figure it rides --
# the body, or a ghost sent ahead with Alt -- turned with the mouse.
#
# It only looks. Moving is still the explorer's, and still goes to MUME the same way, but the
# letters are read from where the camera faces: W is the compass direction ahead, S the one behind,
# A and D the ones to either side, each snapped to the four MUME knows, and Q and E stay down and
# up. The keypad keeps its compass, because that is what a MUD player's hands know it as.
# Looking at a way up or down, or steeply up or down, W goes that way and S the other, where the
# room has them; what goes to MUME is still up or down.
#
# The mouse turns the view while it is captured. Escape lets the pointer go, to reach the menu or a
# panel, or to click in the world as on the map: a left click picks the figure under the pointer, a
# right click opens the room menu, and the props name themselves under it. Escape again takes the
# pointer back for looking (the map explorer does it, in `map_explorer.gd`: escape() and
# _unhandled_input()); a click no longer does.

## Eye height, in room units: a person stands 1.7.
const EYE: float = 1.55
## Where the eyes sit on a figure of any height, as a share of it: a hobbit looks out from low down
## and a troll from high up, each from where its own head is.
const EYE_SHARE: float = EYE / EntityView.HEIGHT
## Radians of turn per pixel of mouse movement.
const SENSITIVITY: float = 0.0035
const PITCH_LIMIT: float = 1.35
const COMPASS: Array[String] = RelativeKeys.COMPASS
## How steeply the view must look up or down, in radians, for W to mean the way up or down and S
## the other one: about 55 degrees, well past where anyone looks to see a room, short of the limit.
const STEEP_PITCH: float = 55.0 * PI / 180.0
## How far off the eye a way up or down can be and still be looked at: a room is sixteen across.
const LOOK_REACH: float = 16.0

var camera := Camera3D.new()
var target: Node3D:
	set(figure):
		var was := target as EntityView
		if was != null and is_instance_valid(was) and was.placed.is_connected(follow):
			was.placed.disconnect(follow)
		target = figure
		var body := target as EntityView
		if body != null and not body.placed.is_connected(follow):
			body.placed.connect(follow)
		follow()
## Which way the view faces: 0 is north, and turning right makes it smaller, as the orbit rig's does.
var yaw: float = 0.0
var pitch: float = -0.1
var enabled: bool = false
var look: MouseLook = null
var mouse_sensitivity: float = 1.0
var invert_x: bool = false
var invert_y: bool = false

func _init() -> void:
	HeldNodes.own(self)
	name = "FirstPersonView"
	camera.name = "FirstPersonCamera"
	camera.fov = 72.0
	camera.near = 0.05
	# Far enough for the whole level and the ranges just past its edges, which the horizon draws
	# (docs/current/water-sky-weather.md, "The horizon"). With the near plane at 0.05 the depth buffer still resolves 0.02 units
	# across the window, as it did at 900, and the distant map was already drawn whole.
	# 12,000 units is 750 rooms.
	camera.far = 12000.0

func _ready() -> void:
	add_child(camera)

func enable(figure: Node3D, facing: float) -> void:
	enabled = true
	target = figure
	yaw = facing
	pitch = -0.1
	orient()
	camera.current = true

func disable() -> void:
	enabled = false
	if look != null:
		look.set_looking(false)
	camera.current = false

func turn(relative: Vector2) -> void:
	var sx: float = -1.0 if invert_x else 1.0
	var sy: float = -1.0 if invert_y else 1.0
	yaw -= relative.x * SENSITIVITY * mouse_sensitivity * sx
	pitch = clampf(pitch - relative.y * SENSITIVITY * mouse_sensitivity * sy, -PITCH_LIMIT, PITCH_LIMIT)
	orient()

func face_north() -> void:
	yaw = 0.0
	orient()

func orient() -> void:
	camera.rotation = Vector3(pitch, yaw, 0.0)

func _unhandled_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null and enabled and look != null and look.looking:
		turn(motion.relative)
		get_viewport().set_input_as_handled()

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(delta: float) -> void:
	FrameBudget.begin(&"world.first_person_view")
	process_frame_work(delta)
	FrameBudget.end(&"world.first_person_view")

func process_frame_work(_delta: float) -> void:
	follow()

func follow() -> void:
	if not enabled or not is_instance_valid(target) or not target.is_inside_tree() or not is_inside_tree():
		return
	global_position = eye_of(target)

static func eye_of(figure: Node3D) -> Vector3:
	# At the figure's size: in a miniature walked in place the body, and its eyes, are drawn smaller.
	return figure.global_position + Vector3.UP * eye_height(figure) * figure.global_transform.basis.get_scale().y

## How high above its feet the figure's eyes are: EYE_SHARE of the height it was built at, which a
## profile's race decides (EntityView keeps it as `_height`), or EYE for anything that keeps none.
static func eye_height(figure: Node3D) -> float:
	var height: Variant = figure.get("_height") if figure != null else null
	var standing: float = float(height) * EYE_SHARE if height is float and float(height) > 0.0 else EYE
	# Swimming, the eyes are just over the water; at the bottom of it, where the body swims clear of
	# the silt (EntityView.SWIM_DEPTH).
	# R.3 P1, FIX.228: swimming the eyes are SWIM_EYE over the water, raised or lowered with the body
	# (EntityView.SWIM_DEPTH, `float_offset`), since the swim clips put the drawn head at the surface. They stood at the
	# standing eyes' height over the lowered feet, which the clips' own drop left a metre over the drawn head.
	if figure != null and figure.has_method("swims") and bool(figure.call("swims")):
		if str(figure.get("water")) in ["swim", "float"]:
			return float(figure.get("float_offset")) + SWIM_EYE
		return float(figure.get("float_offset")) + standing * 0.55
	return standing

## How high over the drawn head's place at the surface the eyes are, swimming, before the body's lift.
const SWIM_EYE: float = 0.32

## Which way the view faces, as a compass bearing in radians, clockwise from north: what the
## minimap's arrow points along.
func bearing() -> float:
	return fposmod(-yaw, TAU)

## Which of the four compass directions the view faces most nearly, as an index into COMPASS (RelativeKeys.quadrant(),
## with no quadrant held: first person turns by the nearest, as it always did).
func facing_index() -> int:
	return RelativeKeys.quadrant(bearing())

func facing() -> String:
	return COMPASS[facing_index()]

## The compass direction a movement letter means with the view facing as it does. `letter` is
## what the letter means on the map -- north for W, west for A, south for S, east for D -- and up
## and down are themselves. The one mapping third person shares (RelativeKeys.word()).
func relative(letter: String) -> String:
	return RelativeKeys.word(letter, facing_index())

## The way up or down a movement letter means instead, or "" when it keeps its compass meaning.
## `ways` holds the room's ways up and down, each as the box its stairwell fills in the world, or
## an empty box where the room has the exit but nothing is built for it. The view is on the way it
## looks at, or failing that on the way up when it looks steeply up and the way down when steeply
## down; W then goes that way and S the other, each only where the room has it. A and D, and a
## view on neither, keep their compass meaning.
func vertical(letter: String, ways: Dictionary) -> String:
	if letter != "north" and letter != "south":
		return ""
	var aim: String = looked_at(ways)
	if aim.is_empty():
		if pitch >= STEEP_PITCH:
			aim = "up"
		elif pitch <= -STEEP_PITCH:
			aim = "down"
		else:
			return ""
	var way: String = aim if letter == "north" else ("down" if aim == "up" else "up")
	return way if ways.has(way) else ""

## Which of `ways` the crosshair is on: the nearest stairwell box the camera's line of sight enters
## within LOOK_REACH, or "". A box the eye is already inside is not looked at, since from within
## every way is towards it; standing in a stairwell is left to the pitch.
func looked_at(ways: Dictionary) -> String:
	var origin: Vector3 = camera.global_position
	var ahead: Vector3 = -camera.global_transform.basis.z
	var nearest: float = LOOK_REACH
	var result: String = ""
	for way: String in ways:
		var box: AABB = ways[way]
		if not box.has_volume() or box.has_point(origin):
			continue
		var hit: Variant = box.intersects_ray(origin, ahead)
		if hit is Vector3:
			var distance: float = origin.distance_to(hit)
			if distance < nearest:
				nearest = distance
				result = way
	return result

## Where the camera looks, a few units ahead of the eye.
func focus() -> Vector3:
	return camera.global_position - camera.global_transform.basis.z * 4.0
