class_name BodyFade
extends RefCounted

const VEIL: float = 0.3
const VEIL_SECONDS: float = 0.5
## How long a fall onto the side takes, and how far over it rolls (radians): a little short of flat, so that a
## figure lying on uneven ground does not sink into it.
const TOPPLE_SECONDS: float = 0.45
const TOPPLE_ANGLE: float = 1.4
## The poses a body with no clip for them falls over in (EntityView.LYING_POSES, less sleep: a creature asleep on
## its side reads as dead).
const FALLEN_POSES: PackedStringArray = ["die", "down", "bashed"]

## The figure this fades and fells.
var view: EntityView
var _fading: Tween
var veil: float = 0.0
var _veil_goal: float = 0.0
var _veiling: Tween
## The body's roll onto its side where it has no clip to lie down by, in radians, the roll it is going to, and the
## fall under way (topple()).
var _toppled: float = 0.0
var _topple_goal: float = 0.0
var _toppling: Tween

func _init(figure: EntityView) -> void:
	view = figure

## Fades the figure to `gone` (0 drawn whole, 1 not drawn at all) over `seconds`, after `delay`; at once where both
## are nothing. A fade under way gives way to the new one, which starts from where it had got to.
func fade_to(gone: float, seconds: float, delay: float = 0.0) -> void:
	gone = clampf(gone, 0.0, 1.0)
	if _fading != null and _fading.is_valid():
		_fading.kill()
	_fading = null
	if (seconds <= 0.0 and delay <= 0.0) or not view.is_inside_tree():
		apply(gone)
		return
	_fading = view.create_tween()
	if delay > 0.0:
		_fading.tween_interval(delay)
	_fading.tween_method(apply, view.fade, gone, maxf(seconds, 0.001))

func apply(gone: float) -> void:
	view.fade = clampf(gone, 0.0, 1.0)
	_draw()

func veil_to(share: float) -> void:
	if is_equal_approx(_veil_goal, share):
		return
	_veil_goal = share
	if _veiling != null and _veiling.is_valid():
		_veiling.kill()
	_veiling = null
	if not view.is_inside_tree():
		_set_veil(share)
		return
	_veiling = view.create_tween()
	_veiling.tween_method(_set_veil, veil, share, VEIL_SECONDS)

func _set_veil(share: float) -> void:
	veil = share
	_draw()

func see_through() -> float:
	return 1.0 - (1.0 - view.fade) * (1.0 - veil)

func _draw() -> void:
	dress(view)
	view.plate.shown = 1.0 - view.fade

func dress(under: Node) -> void:
	for node: Node in under.find_children("*", "GeometryInstance3D", true, false):
		if not node is Label3D:
			(node as GeometryInstance3D).transparency = see_through()

## Whether the body has a clip that shows `pose` lying on the floor: a death clip for "die", any clip at all the
## pose resolves to for the others (bind_clips() has followed POSE_FALLBACK already).
func can_lie(pose: String) -> bool:
	if view.animator == null:
		return false
	if pose == "die":
		return view.action_clips.has("die") or not str(view.clips.get("die", "")).is_empty()
	return not str(view.clips.get(pose, "")).is_empty() or view.animator.has_animation(pose)

## Falls the figure over where its body cannot lie down by a clip, or stands it up again: what BodyActions._resume()
## asks first. Returns whether the figure lies fallen so.
func settle() -> bool:
	var goal: String = view.target()
	var fallen: bool = goal in FALLEN_POSES and not can_lie(goal)
	var was_fallen: bool = not is_zero_approx(_topple_goal)
	topple(fallen)
	if view.animator != null and fallen != was_fallen:
		# Lying fallen it holds still, rather than walking or breathing its idle on its side; up again, it goes on.
		if fallen:
			view.animator.pause()
		elif not view.animator.is_playing() and not view.animator.current_animation.is_empty():
			view.animator.play()
	if fallen and goal == "die":
		view.dead = true
		view.shown = "die"
	return fallen

## Rolls the body onto its side (`over`) or back onto its feet, over TOPPLE_SECONDS; a body that is already
## there is left alone. The side is the figure's own, the same every time.
func topple(over: bool) -> void:
	var wanted: float = (TOPPLE_ANGLE if absi(hash(view.get_instance_id())) % 2 == 0 else -TOPPLE_ANGLE) if over else 0.0
	if is_equal_approx(_toppled, wanted) and (_toppling == null or not _toppling.is_valid()):
		place()
		return
	if _toppling != null and _toppling.is_valid():
		if is_equal_approx(_topple_goal, wanted):
			return
		_toppling.kill()
	_topple_goal = wanted
	if not view.is_inside_tree():
		_set_toppled(wanted)
		return
	_toppling = view.create_tween()
	_toppling.set_ease(Tween.EASE_IN if over else Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_toppling.tween_method(_set_toppled, _toppled, wanted, TOPPLE_SECONDS)

func _set_toppled(roll: float) -> void:
	_toppled = roll
	place()

## Sets the body's roll from the figure's: after a step of the fall, and on a body newly given (rebody()).
func place() -> void:
	if view.model != null and is_instance_valid(view.model):
		view.model.rotation.z = _toppled

## A new body for the figure (EntityView.rebody()): it is drawn as faded and as fallen as the old one was.
func refresh() -> void:
	apply(view.fade)
	place()
