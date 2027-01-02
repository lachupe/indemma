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
const FALL_LOWS: StringName = &"fall_lows"
const FALL_STEPS: int = 8
const FALL_POINTS: int = 600
const SETTLE_SPEED: float = 2.0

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
var lift: float = 0.0
var _lows := PackedFloat32Array()
var _fall_learnt: bool = false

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

func ride_fall(delta: float) -> void:
	if view.animator == null or view.model == null or (view.fall_clip.is_empty() and is_zero_approx(lift)):
		return
	if not _fall_learnt and not view.fall_clip.is_empty() and view.actions.acting.is_empty() and view.is_inside_tree():
		_fall_learnt = true
		learn_fall()
	var wanted: float = move_toward(lift, 0.0, delta * SETTLE_SPEED)
	if not _lows.is_empty() and view.animator.assigned_animation == view.fall_clip:
		var at: float = view.animator.current_animation_position / view.animator.get_animation(view.fall_clip).length * FALL_STEPS
		var step: int = clampi(floori(at), 0, FALL_STEPS - 1)
		var low: float = lerpf(_lows[step], _lows[step + 1], clampf(at - step, 0.0, 1.0))
		wanted = maxf(0.0, -(view.model_y + low * view.model.scale.y))
	if not is_equal_approx(wanted, lift):
		lift = wanted
		view.place_height()

func forget_fall() -> void:
	lift = 0.0
	_lows = PackedFloat32Array()
	_fall_learnt = false

func learn_fall() -> void:
	if view.clips.has("fly") or not is_instance_valid(view.skeleton):
		return
	var parts: Array[MeshInstance3D] = []
	for node: Node in view.skeleton.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh != null and mesh.skin != null:
			parts.append(mesh)
	if parts.is_empty():
		return
	var kept: Dictionary = parts[0].mesh.get_meta(FALL_LOWS, {})
	if not kept.has(view.fall_clip):
		kept[view.fall_clip] = measured_lows(parts)
		parts[0].mesh.set_meta(FALL_LOWS, kept)
	_lows = kept[view.fall_clip]

func measured_lows(parts: Array[MeshInstance3D]) -> PackedFloat32Array:
	var points: Dictionary[int, PackedVector3Array] = {}
	for mesh: MeshInstance3D in parts:
		var part := RetargetedBody.SkinPart.new(mesh, view.skeleton)
		for arrays: Array in part.surfaces:
			sample_skin(part, arrays, points)
	var animator: AnimationPlayer = view.animator
	var was: String = animator.assigned_animation
	var at: float = animator.current_animation_position if not was.is_empty() else 0.0
	var going: bool = animator.is_playing()
	var into: Transform3D = view.model.transform.affine_inverse() * EntityView.BodyProps.view_transform(view.skeleton, view)
	var length: float = animator.get_animation(view.fall_clip).length
	var lows := PackedFloat32Array()
	animator.stop(true)
	animator.play(view.fall_clip, 0.0)
	for step: int in range(FALL_STEPS + 1):
		animator.seek(length * step / FALL_STEPS, true)
		var low: float = INF
		for bone: int in points:
			var pose: Transform3D = into * view.skeleton.get_bone_global_pose(bone)
			for point: Vector3 in points[bone]:
				low = minf(low, (pose * point).y)
		lows.append(low if low != INF else 0.0)
	animator.stop(true)
	if not was.is_empty():
		animator.play(was, 0.0)
		animator.seek(at, true)
		if not going:
			animator.pause()
	return lows

static func sample_skin(part: RetargetedBody.SkinPart, arrays: Array, points: Dictionary[int, PackedVector3Array]) -> void:
	if arrays[Mesh.ARRAY_BONES] == null or arrays[Mesh.ARRAY_WEIGHTS] == null:
		return
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var weighted: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	if vertices.is_empty() or weighted.size() != weights.size():
		return
	var per: int = floori(float(weighted.size()) / vertices.size())
	for vertex: int in range(0, vertices.size(), maxi(1, floori(float(vertices.size()) / FALL_POINTS))):
		var heaviest: int = vertex * per
		for slot: int in range(vertex * per, vertex * per + per):
			if weights[slot] > weights[heaviest]:
				heaviest = slot
		var bind: int = weighted[heaviest]
		if bind < part.bones.size() and part.bones[bind] >= 0:
			var bone: int = part.bones[bind]
			var found: PackedVector3Array = points.get(bone, PackedVector3Array())
			found.append(part.binds[bind] * vertices[vertex])
			points[bone] = found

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
