class_name CombatCamera
extends Node3D

const EASE_SECONDS: float = 0.6
const MIN_SIZE: float = 6.5
const FILL: float = 0.66
const FILL_LONG: float = 0.8
const FILL_FREE: float = 0.96
const NAME_RISE: float = 0.35
const BODY_HALF: float = 0.5
const FURTHER_BY: float = 1.05
const CLOSER_BY: float = 0.8
const GLIDE: float = 5.0
const DELAY_SECONDS: float = 0.6
const SHAKE_SECONDS: float = 0.55
const SHAKE_REACH: float = 0.01
const SHAKE_REACH_EYES: float = 0.03
const JOLT_SECONDS: float = 0.22

var rig: OrbitRig
var director: CombatDirector
var actor: EntityView
var first_person: Callable = func() -> bool: return false
var resting_size: Callable = Callable()
var free_rect: Callable = Callable()
var framing: bool = false
var framing_enabled: bool = true
var shake_enabled: bool = true
var delay: float = DELAY_SECONDS
var _waited: float = -1.0
var _anchor := Node3D.new()
var _saved_size: float = 0.0
var _saved_scale: float = 1.0
var _framed_scale: float = 1.0
var _saved_target: Node3D
var _tween: Tween
var _set_size: float = 0.0
var _eased_size: float = 0.0
var _ease_from: float = 0.0
var _ease_goal: float = 0.0
var _ease_to_rest: bool = false
var _hands_on: bool = false
var _shake_left: float = 0.0
var _shake_strength: float = 0.0
var _shake_length: float = SHAKE_SECONDS
var _shaken: Camera3D
var _shake_base := Vector2.ZERO
var _shake_written := Vector2.ZERO
var _shake_clock: float = 0.0

class Frame extends RefCounted:
	var middle := Vector3.ZERO
	var size: float = 0.0

func _init() -> void:
	_anchor.name = "FightMiddle"
	add_child(_anchor)

func bind(orbit: OrbitRig, fight: CombatDirector, player: EntityView, is_first_person: Callable,
		player_zoom: Callable = Callable(), free: Callable = Callable()) -> void:
	rig = orbit
	director = fight
	actor = player
	first_person = is_first_person
	resting_size = player_zoom
	free_rect = free
	if director != null and not director.quake.is_connected(shake):
		director.quake.connect(shake)
	if director != null and not director.jolt.is_connected(jolt):
		director.jolt.connect(jolt)

func _process(delta: float) -> void:
	FrameBudget.begin(&"world.combat_camera")
	process_frame_work(delta)
	FrameBudget.end(&"world.combat_camera")

func process_frame_work(delta: float) -> void:
	shake_step(delta)
	if rig == null or director == null or director.vitals == null:
		return
	follow_scale()
	var fighting: bool = framing_enabled and (director.vitals.engaged() or lines_fight()) and not bool(first_person.call())
	if not fighting:
		_waited = -1.0
	if fighting and not framing:
		_waited = 0.0 if _waited < 0.0 else _waited + delta
		if _waited >= delay:
			begin()
	elif not fighting and framing:
		end()
	elif framing:
		track(delta)
	elif _ease_to_rest and not easing():
		hold_rest()

func waiting() -> bool:
	return _waited >= 0.0 and not framing

func lines_stand() -> bool:
	var occupants: RoomOccupants = director.occupants
	return occupants != null and occupants.field != null and occupants.field.by_player

func lines_fight() -> bool:
	return lines_stand() and director.occupants.line.others_fight()

func extents() -> Array[Vector3]:
	var points: Array[Vector3] = []
	var occupants: RoomOccupants = director.occupants
	if actor != null:
		add_body(points, actor, actor.global_position)
	if occupants == null or director.chars == null:
		return points
	var opponent: int = director.targets.opponent_id()
	for id: int in occupants.views:
		var unit: int = RoomOccupantsFight.unit_of(occupants, id)
		if lines_stand() and occupants.line.camp_of(unit) != RoomOccupantsLine.Camp.NONE:
			var stands: Vector3 = occupants.to_global(occupants.stand_point(unit, occupants.mob_of(unit))) if occupants.views.has(unit) else occupants.views[id].global_position
			add_body(points, occupants.views[id], Vector3(stands.x, occupants.views[id].global_position.y, stands.z))
		elif id == opponent or RoomChars.fights_you(director.chars.occupants.get(id, {})):
			add_body(points, occupants.views[id], occupants.views[id].global_position)
	return points

func add_body(points: Array[Vector3], view: EntityView, at: Vector3) -> void:
	var tall: float = (view.figure_height() + NAME_RISE) * view.scale.y
	var half: Vector3 = Vector3(cos(rig.yaw), 0.0, -sin(rig.yaw)) * BODY_HALF * view.scale.x
	for foot: Vector3 in [at - half, at + half]:
		points.append(foot)
		points.append(foot + Vector3.UP * tall)

func fills() -> Vector2:
	var screen: Vector2 = get_viewport().get_visible_rect().size
	var most := Vector2(FILL_LONG, FILL) if screen.x >= screen.y else Vector2(FILL, FILL_LONG)
	var free: Rect2 = free_screen()
	return Vector2(clampf(free.size.x / screen.x * FILL_FREE, 0.2, most.x), clampf(free.size.y / screen.y * FILL_FREE, 0.2, most.y))

func free_screen() -> Rect2:
	var free: Rect2 = free_rect.call() if free_rect.is_valid() else Rect2()
	return free if free.has_area() else get_viewport().get_visible_rect()

func framed(points: Array[Vector3]) -> Frame:
	var frame := Frame.new()
	var back := Vector3(sin(rig.yaw) * cos(rig.pitch), sin(rig.pitch), cos(rig.yaw) * cos(rig.pitch))
	var right := Vector3(cos(rig.yaw), 0.0, -sin(rig.yaw))
	var up: Vector3 = back.cross(right)
	var seen: Array[Vector3] = []
	for point: Vector3 in points:
		seen.append(Vector3(point.dot(right), point.dot(up), point.dot(back)))
	var box := AABB(seen[0], Vector3.ZERO)
	for point: Vector3 in seen:
		box = box.expand(point)
	var middle: Vector3 = box.get_center()
	frame.middle = right * middle.x + up * middle.y + back * middle.z
	var screen: Vector2 = get_viewport().get_visible_rect().size
	var tall: float = tan(deg_to_rad(rig.camera.fov) * 0.5) * fills().y
	var wide: float = tan(deg_to_rad(rig.camera.fov) * 0.5) * fills().x * screen.x / maxf(screen.y, 1.0)
	var distance: float = 0.0
	for point: Vector3 in seen:
		var off: Vector3 = point - middle
		distance = maxf(distance, off.z + maxf(absf(off.x) / wide, absf(off.y) / tall))
	frame.size = minf(maxf(distance / rig.distance_for(1.0), MIN_SIZE * room_scale()), resting())
	var aside: float = (free_screen().get_center().x - screen.x * 0.5) / maxf(screen.y, 1.0)
	frame.middle -= right * aside * 2.0 * tan(deg_to_rad(rig.camera.fov) * 0.5) * rig.distance_for(frame.size)
	return frame

func room_scale() -> float:
	return rig.room_scale if rig != null else 1.0

func resting() -> float:
	return _saved_size * room_scale() / maxf(_saved_scale, 0.001)

func follow_scale() -> void:
	var before: float = _framed_scale
	if framing and not easing() and absf(rig.zoom_target() - _set_size) > 0.5 * before:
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
	_saved_size = float(resting_size.call()) if resting_size.is_valid() else rig.camera.size
	_saved_scale = room_scale()
	_framed_scale = _saved_scale
	_saved_target = rig.follow_target
	var frame: Frame = framed(extents())
	_anchor.global_position = frame.middle - rig.follow_offset()
	rig.follow(_anchor)
	ease_to(frame.size)

func track(delta: float) -> void:
	var frame: Frame = framed(extents())
	_anchor.global_position = _anchor.global_position.lerp(frame.middle - rig.follow_offset(), 1.0 - exp(-GLIDE * delta))
	if not _hands_on and not easing() and (frame.size > rig.camera.size * FURTHER_BY or frame.size < rig.camera.size * CLOSER_BY):
		ease_to(frame.size)
	if not rig.follow_enabled:
		_hands_on = true

func easing() -> bool:
	return _tween != null and _tween.is_running()

func end() -> void:
	framing = false
	var back: Node3D = following()
	if rig.follow_target == _anchor and back != null:
		if rig.follow_enabled:
			rig.follow(back)
		else:
			rig.follow_target = back
	if _hands_on:
		return
	ease_to(resting(), true)

func following() -> Node3D:
	if is_instance_valid(_saved_target) and _saved_target != _anchor and _saved_target.is_visible_in_tree():
		return _saved_target
	return actor

func ease_to(size: float, to_rest: bool = false) -> void:
	if _tween != null and _tween.is_running():
		_tween.kill()
	rig.snap_zoom(rig.camera.size)
	_set_size = size
	_ease_from = rig.camera.size
	_ease_goal = size
	_ease_to_rest = to_rest
	_tween = create_tween()
	_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_eased_size = rig.camera.size
	_tween.tween_method(ease_step, 0.0, 1.0, EASE_SECONDS)

func ease_step(share: float) -> void:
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

func set_shake_enabled(on: bool) -> void:
	shake_enabled = on
	if not on:
		_shake_left = 0.0
		unshake()

func shake(strength: float, seconds: float = SHAKE_SECONDS) -> void:
	if not shake_enabled:
		return
	_shake_strength = maxf(strength, _shake_strength) if _shake_left > 0.0 else strength
	if seconds >= _shake_left:
		_shake_left = seconds
		_shake_length = seconds

func jolt(strength: float) -> void:
	shake(strength, JOLT_SECONDS)

func shaking() -> bool:
	return _shake_left > 0.0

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

func unshake() -> void:
	if _shaken != null and is_instance_valid(_shaken):
		if _shaken.h_offset == _shake_written.x:
			_shaken.h_offset = _shake_base.x
		if _shaken.v_offset == _shake_written.y:
			_shaken.v_offset = _shake_base.y
	_shaken = null
	_shake_clock = 0.0
