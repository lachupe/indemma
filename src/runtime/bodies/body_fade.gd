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
const FLESH: float = 0.07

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
var side: float = 1.0

func _init(figure: EntityView) -> void:
	view = figure
	side = 1.0 if absi(hash(figure.get_instance_id())) % 2 == 0 else -1.0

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
	MaterialLibrary.keep_under(view)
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
	return MaterialLibrary.see_through(plain, opacity,
		SeeThroughOrder.FIGURE_COLOUR if veiled and plain.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED else 0)

static func veiled_look(look: Material) -> Material:
	var plain := look as BaseMaterial3D
	if plain != null and plain.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA:
		return look
	return look_at_opacity(look, 1.0 - VEIL, true)

static func warm_drawn() -> Array[Dictionary]:
	return [{"look": veiled_look, "on": [ShaderWarmup.ON_FIGURES]}]

## Whether the body has a clip that shows `pose` lying on the floor: a death clip for "die", any clip at all the
## pose resolves to for the others (bind_clips() has followed POSE_FALLBACK already).
func can_lie(pose: String) -> bool:
	if view.animator == null:
		return false
	if pose == "die":
		return view.action_clips.has("die") or not str(view.clips.get("die", "")).is_empty()
	return not str(view.clips.get(pose, "")).is_empty() or view.animator.has_animation(pose) or not view.fall_clip.is_empty()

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

func topple(over: bool) -> void:
	var wanted: float = TOPPLE_ANGLE * side if over else 0.0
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

func toppled() -> bool:
	return not is_zero_approx(_toppled)

func busy() -> bool:
	return (_toppling != null and _toppling.is_valid()) or (_fading != null and _fading.is_valid())

func lie_still() -> void:
	if _toppling != null and _toppling.is_valid():
		_toppling.kill()
	view.dead = true
	view.shown = "die"
	var clip: String = str(view.action_clips.get("die", view.clips.get("die", ""))) if view.animator != null else ""
	_topple_goal = TOPPLE_ANGLE * side if clip.is_empty() else 0.0
	_set_toppled(_topple_goal)
	if not clip.is_empty():
		view.actions.hold(clip, view.animator.get_animation(clip).length)
	elif view.animator != null:
		view.animator.advance(0.0)
		view.animator.pause()

func lying_box() -> AABB:
	var box := AABB()
	if view.model == null or not is_instance_valid(view.model):
		return box
	if toppled() or not is_instance_valid(view.skeleton) or view.skeleton.get_bone_count() == 0:
		box = view.model.transform * BodyModel.measure(view.model)
	else:
		var into: Transform3D = EntityView.BodyProps.view_transform(view.skeleton, view)
		for bone: int in range(view.skeleton.get_bone_count()):
			var at: Vector3 = into * view.skeleton.get_bone_global_pose(bone).origin
			box = AABB(at, Vector3.ZERO) if bone == 0 else box.expand(at)
		box = box.grow(view.figure_height() * view.sizing.held * FLESH)
	var top: float = maxf(box.end.y, 0.05)
	return AABB(Vector3(box.position.x, 0.0, box.position.z) / view.sizing.held,
		Vector3(box.size.x, top, box.size.z) / view.sizing.held)

func place() -> void:
	if view.model != null and is_instance_valid(view.model):
		view.model.rotation.z = _toppled

## A new body for the figure (EntityView.rebody()): it is drawn as faded and as fallen as the old one was.
func refresh() -> void:
	apply(view.fade)
	lay_veil()
	place()
