class_name CombatCamera
extends Node3D

# Closes in on a fight when it starts, and goes back when it ends.
#
# The orbit camera follows a point kept at the middle of everyone in the fight -- the player,
# their opponent, and whoever else is fighting them -- and eases in until they fill the view.
# Disengaging eases back to the player's own zoom, following the player again: the size they
# chose, not however far out the pace of their moves had the camera when the fight began.
#
# It never zooms out to frame a fight: a player already closer than the fight's framing stays
# where they are. And it gives way to the player: zoom or pan during the fight, and it stops
# framing and leaves the zoom where they put it afterwards. Either way the camera goes back to
# following the character when the fight ends, because the fight's middle is not moved once the
# fight is over, and a camera left on it stays behind at that spot for good. It does nothing in
# the first-person view, where moving the camera would be taking the player's eyes away from them.
#
# It waits a moment before closing in: a blow that lands out of nowhere is already played on the
# figures, and the camera closing in the same instant felt like being thrown into the fight. A
# fight over before the moment is up is not closed in on at all.
#
# An earthquake shakes the view briefly (shake(), from CombatDirector's quake signal): a small
# offset in the camera's own plane that dies away, so what the view frames and where it looks are
# never moved, and the offsets anything else gave the camera are given back exactly. A hard blow on
# or by the player jolts it the same way, weaker and shorter (jolt(), from the director's jolt).

## How long easing in or out takes.
const EASE_SECONDS: float = 0.6
## The tightest framing a fight closes in to, and the widest it frames at, which is the room
## view's own (Map > Room view); both at full size, smaller in a smaller room (fit()).
const MIN_SIZE: float = 11.0
const MAX_SIZE: float = 21.0
## Room left around the fighters, in room units at full size.
const MARGIN: float = 6.0
## How much the framing has to change before it is eased to again as people join or fall, at full size.
const REFRAME_STEP: float = 2.0
## How long a fight has to have lasted before the camera closes in on it, in seconds.
const DELAY_SECONDS: float = 0.6
## How long a shake lasts, dying away, and how far it moves the view at its start at full strength:
## a share of the map camera's size, so that it looks the same at any zoom, or a fixed distance for a
## camera without one that matters (the first-person view's).
const SHAKE_SECONDS: float = 0.55
const SHAKE_REACH: float = 0.01
const SHAKE_REACH_EYES: float = 0.03
## How long a hard blow's jolt lasts: under half an earthquake's shake (FIX.16, "slight").
const JOLT_SECONDS: float = 0.22

var rig: OrbitRig
var director: CombatDirector
var actor: EntityView
## Returns true while the first-person view is showing.
var first_person: Callable = func() -> bool: return false
## Returns the zoom the player chose, which a fight is framed no wider than and eased back to once
## it is over. Unbound, that is the size the camera had when the fight began.
var resting_size: Callable = Callable()
var framing: bool = false
## How long this camera waits before closing in: DELAY_SECONDS, unless a test wants it at once.
var delay: float = DELAY_SECONDS
## How long the fight not yet framed has been going on, or -1 outside one.
var _waited: float = -1.0
var _anchor := Node3D.new()
var _saved_size: float = 0.0
## How large the room the camera was on was drawn when the fight began (room_scale()), which `_saved_size` was taken in.
var _saved_scale: float = 1.0
var _framed_scale: float = 1.0
var _saved_target: Node3D
var _tween: Tween
var _set_size: float = 0.0
## The size the ease last gave the camera.
var _eased_size: float = 0.0
## The ease under way (ease_to()): the size it started from, the size it goes to, and whether that is the player's zoom
## as the room the camera is on now shows it (resting()), which changes while the camera closes in on a smaller room.
var _ease_from: float = 0.0
var _ease_goal: float = 0.0
var _ease_to_rest: bool = false
var _hands_on: bool = false
## The shake under way: how long it has left, how strong it is, the camera it moves, the offsets that
## camera had of its own, and what this last added to them and wrote.
var _shake_left: float = 0.0
var _shake_strength: float = 0.0
## How long the shake under way was when it began, which it dies away over.
var _shake_length: float = SHAKE_SECONDS
var _shaken: Camera3D
var _shake_base := Vector2.ZERO
var _shake_written := Vector2.ZERO
var _shake_clock: float = 0.0

func _init() -> void:
	_anchor.name = "FightMiddle"
	add_child(_anchor)

func bind(orbit: OrbitRig, fight: CombatDirector, player: EntityView, is_first_person: Callable,
		player_zoom: Callable = Callable()) -> void:
	rig = orbit
	director = fight
	actor = player
	first_person = is_first_person
	resting_size = player_zoom
	if director != null and not director.quake.is_connected(shake):
		director.quake.connect(shake)
	if director != null and not director.jolt.is_connected(jolt):
		director.jolt.connect(jolt)

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(delta: float) -> void:
	FrameBudget.begin(&"world.combat_camera")
	process_frame_work(delta)
	FrameBudget.end(&"world.combat_camera")

func process_frame_work(delta: float) -> void:
	shake_step(delta)
	if rig == null or director == null or director.vitals == null:
		return
	follow_scale()
	var fighting: bool = director.vitals.engaged() and not bool(first_person.call())
	if not fighting:
		_waited = -1.0
	if fighting and not framing:
		# Counted from the frame the fight is first seen on.
		_waited = 0.0 if _waited < 0.0 else _waited + delta
		if _waited >= delay:
			begin()
	elif not fighting and framing:
		end()
	elif framing:
		track()
	elif _ease_to_rest and not easing():
		hold_rest()

## Whether a fight has begun that the camera is still waiting to close in on.
func waiting() -> bool:
	return _waited >= 0.0 and not framing

## Everyone in the player's fight, as points on the floor.
func party() -> Array[Vector3]:
	var points: Array[Vector3] = []
	if actor != null:
		points.append(actor.global_position)
	if director.occupants == null or director.chars == null:
		return points
	var opponent: EntityView = director.occupants.view_of(director.targets.opponent_id())
	if opponent != null:
		points.append(opponent.global_position)
	for id: int in director.chars.occupants:
		if RoomChars.fights_you(director.chars.occupants[id]):
			var view: EntityView = director.occupants.view_of(id)
			if view != null and not view.global_position in points:
				points.append(view.global_position)
	return points

func middle(points: Array[Vector3]) -> Vector3:
	var sum := Vector3.ZERO
	for point: Vector3 in points:
		sum += point
	return sum / float(maxi(points.size(), 1))

## The framing that fits the whole party, never wider than the player's own zoom (resting()). In a smaller room -- a
## miniature's, where everyone stands smaller and the camera is closer in (OrbitRig.room_scale) -- the margin
## and the closest and widest framings are as much smaller: at their full size a fight there zoomed out.
func fit(points: Array[Vector3]) -> float:
	var centre: Vector3 = middle(points)
	var reach: float = 0.0
	for point: Vector3 in points:
		reach = maxf(reach, Vector2(point.x - centre.x, point.z - centre.z).length())
	var size: float = room_scale()
	return minf(clampf(reach * 2.0 + MARGIN * size, MIN_SIZE * size, MAX_SIZE * size), resting())

## How large the room the camera is on is drawn: the orbit camera's (OrbitRig.room_scale), 1 without one.
func room_scale() -> float:
	return rig.room_scale if rig != null else 1.0

## The player's own zoom, which the fight is framed within and eased back to, as the room the camera is on now shows it:
## the zoom saved as the fight began, in the measure of the room it began in, times how much larger or smaller this one
## is drawn. A fight fled into a room of another size -- out of a miniature, or into one -- eased back to the first
## room's zoom, and the map camera's pace then took the new room's at once, a jump in one frame.
func resting() -> float:
	return _saved_size * room_scale() / maxf(_saved_scale, 0.001)

func follow_scale() -> void:
	var before: float = _framed_scale
	if framing and not easing() and absf(rig.camera.size - _set_size) > 0.5 * before:
		_hands_on = true
	if _ease_to_rest or not (framing or _hands_on):
		_framed_scale = room_scale()
		return
	if is_equal_approx(room_scale(), before):
		return
	var ratio: float = room_scale() / maxf(before, 0.001)
	_framed_scale = room_scale()
	_set_size *= ratio
	_eased_size *= ratio
	_ease_from *= ratio
	_ease_goal *= ratio
	rig.camera.size *= ratio
	rig.update_camera()

func at_rest() -> bool:
	return _ease_to_rest and not easing() and absf(rig.camera.size - _eased_size) <= 0.001

func release() -> void:
	_ease_to_rest = false
	_hands_on = false

func begin() -> void:
	framing = true
	_hands_on = false
	# The player's own zoom rather than the size the camera has: on the move that is however far
	# out the pace has it, and saved as that, a fight begun on the move eased back out to the pace's
	# size once it was over, and only then back in as the pace let go.
	_saved_size = float(resting_size.call()) if resting_size.is_valid() else rig.camera.size
	_saved_scale = room_scale()
	_framed_scale = _saved_scale
	_saved_target = rig.follow_target
	var points: Array[Vector3] = party()
	_anchor.global_position = middle(points)
	rig.follow(_anchor)
	ease_to(fit(points))

func track() -> void:
	var points: Array[Vector3] = party()
	_anchor.global_position = middle(points)
	if not _hands_on and not easing() and absf(fit(points) - rig.camera.size) > REFRAME_STEP * room_scale():
		ease_to(fit(points))
	# Panning stops the follow; that is the player taking the camera as well.
	if not rig.follow_enabled:
		_hands_on = true

## Whether the camera is easing in to a fight's framing or back out of it, rather than standing at a
## size somebody chose.
func easing() -> bool:
	return _tween != null and _tween.is_running()

## Hands the camera back to the character, whatever the player did with it during the fight; only
## the zoom is theirs to keep. Anything that took the follow for itself meanwhile -- a ghost sent
## ahead or brought back, Room view, a relocation -- is left to keep it.
func end() -> void:
	framing = false
	var back: Node3D = following()
	if rig.follow_target == _anchor and back != null:
		if rig.follow_enabled:
			rig.follow(back)
		else:
			# Panned away during the fight: the view stays where the player took it, as a pan does
			# outside a fight, and the next step picks the character up again.
			rig.follow_target = back
	if _hands_on:
		# The player took the camera during the fight; the zoom stays where they put it.
		return
	# Back to the player's zoom in the room the camera is on, which follows the room's size as the camera closes in or
	# goes out to it (resting()).
	ease_to(resting(), true)

## The figure the camera goes back to: the one it followed when the fight began -- the body, or a
## ghost sent ahead with Alt -- while that is still out to be seen, and the body otherwise.
func following() -> Node3D:
	if is_instance_valid(_saved_target) and _saved_target != _anchor and _saved_target.is_visible_in_tree():
		return _saved_target
	return actor

## Eases the camera to `size` over EASE_SECONDS, or with `to_rest` to the player's zoom as the room the camera is on
## shows it at each step (resting()), wherever that has gone meanwhile.
func ease_to(size: float, to_rest: bool = false) -> void:
	if _tween != null and _tween.is_running():
		_tween.kill()
	_set_size = size
	_ease_from = rig.camera.size
	_ease_goal = size
	_ease_to_rest = to_rest
	_tween = create_tween()
	_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_eased_size = rig.camera.size
	_tween.tween_method(ease_step, 0.0, 1.0, EASE_SECONDS)

## One frame of the ease, `share` of the way there. A size the ease did not give the camera is somebody's hand on the
## wheel, or a view chosen from the menu, and the ease stops there rather than taking the size back: it used to carry
## on over the wheel, which with the wait before closing in fell into the moment a player reaches for it.
func ease_step(share: float) -> void:
	# Only the ease writes the size while it runs, so any difference at all is someone else's.
	if absf(rig.camera.size - _eased_size) > 0.001:
		_hands_on = true
		_ease_to_rest = false
		_tween.kill()
		return
	if _ease_to_rest:
		_ease_goal = resting()
		_set_size = _ease_goal
	var value: float = lerpf(_ease_from, _ease_goal, share)
	_eased_size = value
	rig.camera.size = value
	rig.update_camera()

func hold_rest() -> void:
	if absf(rig.camera.size - _eased_size) > 0.001:
		_hands_on = true
		_ease_to_rest = false
		return
	var rest: float = resting()
	if is_equal_approx(rest, _eased_size):
		return
	_eased_size = rest
	_set_size = rest
	rig.camera.size = rest
	rig.update_camera()

# -- The earthquake's shake ------------------------------------------------------------------

## Shakes the view for SHAKE_SECONDS, `strength` 1 for an earthquake in the room and less for one
## felt from nearby, over `seconds`. A shake arriving during another is as strong as the stronger and
## lasts as long as the longer: a short jolt never cuts an earthquake's shake short.
func shake(strength: float, seconds: float = SHAKE_SECONDS) -> void:
	_shake_strength = maxf(strength, _shake_strength) if _shake_left > 0.0 else strength
	if seconds >= _shake_left:
		_shake_left = seconds
		_shake_length = seconds

## A hard blow's jolt: a shake of `strength` (CombatDirector.JOLT) over JOLT_SECONDS.
func jolt(strength: float) -> void:
	shake(strength, JOLT_SECONDS)

## Whether the view is shaking.
func shaking() -> bool:
	return _shake_left > 0.0

## One frame of the shake: the camera in use now is moved in its own plane by an offset that dies
## away, and once it is over, or the view changes to another camera, its own offsets are put back.
func shake_step(delta: float) -> void:
	if _shake_left <= 0.0 and _shaken == null:
		return
	var eyes: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	if eyes == null and rig != null:
		eyes = rig.camera
	if _shaken != null and _shaken != eyes:
		unshake()
	_shake_left -= delta
	if _shake_left <= 0.0 or eyes == null:
		_shake_left = 0.0
		unshake()
		return
	_shake_clock += delta
	var fade: float = _shake_left / _shake_length
	var reach: float = SHAKE_REACH_EYES
	if rig != null and eyes == rig.camera:
		reach = eyes.size * SHAKE_REACH
	reach *= _shake_strength * fade * fade
	offset_camera(eyes, Vector2(sin(_shake_clock * 53.0), sin(_shake_clock * 71.0 + 1.3)) * reach)

## Moves `eyes` by `offset` from its own offsets. What somebody else wrote since the last frame --
## the view lifted clear of the panels, a projection chosen -- becomes the camera's own offsets.
func offset_camera(eyes: Camera3D, offset: Vector2) -> void:
	if _shaken != eyes:
		_shaken = eyes
		_shake_base = Vector2(eyes.h_offset, eyes.v_offset)
		_shake_written = _shake_base
	if eyes.h_offset != _shake_written.x:
		_shake_base.x = eyes.h_offset
	if eyes.v_offset != _shake_written.y:
		_shake_base.y = eyes.v_offset
	eyes.h_offset = _shake_base.x + offset.x
	eyes.v_offset = _shake_base.y + offset.y
	_shake_written = Vector2(eyes.h_offset, eyes.v_offset)

## Gives the camera the shake moved its own offsets back, exactly, and lets it go.
func unshake() -> void:
	if _shaken != null and is_instance_valid(_shaken):
		if _shaken.h_offset == _shake_written.x:
			_shaken.h_offset = _shake_base.x
		if _shaken.v_offset == _shake_written.y:
			_shaken.v_offset = _shake_base.y
	_shaken = null
	_shake_clock = 0.0
