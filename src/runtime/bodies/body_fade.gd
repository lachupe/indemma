class_name BodyFade
extends RefCounted

const VEIL: float = 0.3
const FADE_STEPS: int = 4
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
var _veiled: bool = false
var by_materials: bool = RenderPath.method() != "forward_plus"
var _laid: float = 1.0
var _solid: Dictionary[int, Array] = {}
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
	if by_materials:
		if not is_equal_approx(look_opacity(), _laid):
			lay_veil()
	else:
		for node: Node in view.find_children("*", "GeometryInstance3D", true, false):
			if not node is Label3D:
				(node as GeometryInstance3D).transparency = view.fade
	view.plate.shown = 1.0 - view.fade

func look_opacity() -> float:
	return (1.0 - VEIL if _veiled and not view.spirit else 1.0) * drawn_step()

func drawn_step() -> float:
	return roundf((1.0 - view.fade) * FADE_STEPS) / FADE_STEPS if by_materials else 1.0

func veil(on: bool) -> void:
	if _veiled != on:
		_veiled = on
		lay_veil()

func lay_veil() -> void:
	lift_veil()
	_laid = look_opacity()
	if _laid >= 1.0 or view.spirit or view.model == null or not is_instance_valid(view.model):
		return
	for node: Node in view.model.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.get_parent() is FireView or mesh.mesh == null:
			continue
		var surfaces: Array[Material] = []
		for surface: int in range(mesh.get_surface_override_material_count()):
			surfaces.append(mesh.get_surface_override_material(surface))
		_solid[mesh.get_instance_id()] = [mesh, mesh.material_override, surfaces]
		if mesh.material_override != null:
			mesh.material_override = looked(mesh.material_override)
			continue
		for surface: int in range(surfaces.size()):
			mesh.set_surface_override_material(surface, looked(mesh.get_active_material(surface)))

func lift_veil() -> void:
	_laid = 1.0
	for id: int in _solid:
		var kept: Array = _solid[id]
		if not is_instance_valid(kept[0]):
			continue
		var mesh: MeshInstance3D = kept[0]
		mesh.material_override = kept[1]
		var surfaces: Array = kept[2]
		for surface: int in range(mini(surfaces.size(), mesh.get_surface_override_material_count())):
			var look: Material = surfaces[surface]
			mesh.set_surface_override_material(surface, look)
	_solid.clear()

func looked(look: Material) -> Material:
	var plain := look as BaseMaterial3D
	if plain != null and plain.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA and drawn_step() >= 1.0:
		return look
	return look_at_opacity(look, _laid, _veiled)

static func look_at_opacity(look: Material, opacity: float, veiled: bool) -> Material:
	var plain := look as BaseMaterial3D
	if plain == null:
		return look
	return MaterialLibrary.see_through(plain, opacity, false, veiled and plain.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED)

static func veiled_look(look: Material) -> Material:
	var plain := look as BaseMaterial3D
	if plain != null and plain.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA:
		return look
	return look_at_opacity(look, 1.0 - VEIL, true)

static func faded_look(look: Material) -> Material:
	return look_at_opacity(look, 0.5, false)

static func warm_drawn() -> Array[Dictionary]:
	var looks: Array[Dictionary] = [{"look": veiled_look, "on": [ShaderWarmup.ON_FIGURES]}]
	if RenderPath.method() != "forward_plus":
		looks.append({"look": faded_look, "on": [ShaderWarmup.ON_FIGURES]})
	return looks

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
	lay_veil()
	place()
