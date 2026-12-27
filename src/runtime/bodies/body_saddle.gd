class_name BodySaddle
extends RefCounted
# A figure on a mount, moved out of EntityView (the architecture plan's phase 3): getting on and off, the seat on
# the mount's back that the rider follows, the hold on its legs (SaddleLock), and fighting from the saddle -- the
# mount's stance and the rider's turn and stoop towards the one it fights. One per figure (EntityView.saddle), holding
# what it rides and who rides it, the hold on its legs and whom it turns to.

const SaddleLock = preload("res://src/runtime/bodies/saddle_lock.gd")

## The figure this seats.
var view: EntityView
## The figure this one rides, or null: see set_mounted().
var mount: EntityView
const PILLION_BACK: float = 0.2
var seat: int = 0
## Those riding this figure, re-seated each time it steps or turns (EntityView._travel(), _turn()). Untyped:
## a rider may be freed while listed.
var riders: Array = []
var steed: EntityView
## The hold on a rider's legs (saddle_lock.gd) while it is mounted, on the library's skeleton, and
## its fade in or out.
var lock: SaddleLock
var _saddling: Tween
var _releasing: SaddleLock
## Where the saddle sits on this figure's back, in the saddle bone's own space: see saddle_point(); and its place
## in the figure's own space with the body at rest (saddle_offset()).
var _bone: int = -2
var _local: Vector3
var _rest := Vector3.ZERO
## Whom a rider turns to in the saddle (face_foe()): the figure, or failing it the point, until _aim_until.
var _aim_foe: EntityView
var _aim_point := Vector3.ZERO
var _aim_until: float = 0.0
var _aim_set: bool = false

func _init(figure: EntityView) -> void:
	view = figure

func _release_hold() -> void:
	if is_instance_valid(_releasing):
		_releasing.influence = 0.0
		_releasing.queue_free()
	_releasing = null

func _stop_fade() -> void:
	if _saddling != null and _saddling.is_valid():
		_saddling.kill()
	_release_hold()

## The old body is gone (EntityView.rebody(), BodyModel.surrender()): its hold on the legs and its saddle bone with it.
func forget_body() -> void:
	_stop_fade()
	lock = null
	_bone = -2

## Seats this figure on `mount`'s back, or with null gets it down again, beside the mount on its
## left. While mounted the rider sits the saddle (the ride pose) and goes wherever the mount goes:
## its moves and turns are handed to the mount, and each frame it is set on the mount's saddle
## point, which rises and falls with the mount's gait (saddle_point()). Lying down -- asleep, hurt,
## dead -- takes it out of the saddle.
func set_mounted(ridden: EntityView) -> void:
	if ridden == view or ridden == mount:
		return
	var was: EntityView = mount
	mount = ridden
	if was != null and is_instance_valid(was):
		was.saddle.riders.erase(view)
	if ridden != null:
		ridden.saddle.riders = ridden.saddle.riders.filter(func(rider: Variant) -> bool: return is_instance_valid(rider))
		ridden.saddle.riders.append(view)
		# Seated is up: whoever seats a figure has MUME's word that it rides (Room.Chars' pair), whatever lines came
		# before, so a figure still down from a throw ("ZBLAM!") or a fall gets up into the saddle rather than lying
		# where it fell while its mount walks on (FIX.868).
		if view.floored or view.is_down() or view.actions.acting == "knockdown":
			if view.actions.acting == "knockdown":
				view.actions.cut()
			view.apply_pose("riding")
		# The rider's own walk ends here (its pose is shown below): from now on its mount walks for it.
		view.stop_moving(false)
		follow_mount()
		hold_saddle(true)
	elif was != null and is_instance_valid(was):
		var left: Vector3 = was.transform.basis.x.normalized()
		view.position = was.position + left * (0.45 * view.figure_height())
		view.position.y = was.position.y
		view.target_position = view.position
	if ridden == null:
		seat = 0
		hold_saddle(false)
		face_nobody()
		view.moves.settle_throw()
	if view.actions.acting.is_empty():
		view.actions.resume()

func follow_mount() -> void:
	if not is_instance_valid(mount) or mount.is_queued_for_deletion():
		mount = null
		hold_saddle(false)
		if view.actions.acting.is_empty():
			view.actions.resume()
		return
	if view.target() != "ride":
		return
	var seat_point: Vector3 = mount.saddle.saddle_point()
	if view.is_inside_tree() and mount.is_inside_tree():
		view.global_position = seat_point - Vector3(0.0, seat_height(), 0.0) - pillion_offset(mount.global_basis)
		view.global_rotation.y = mount.global_rotation.y
	else:
		view.position = seat_point - Vector3(0.0, seat_height(), 0.0) - pillion_offset(mount.basis)
		view.rotation.y = mount.rotation.y
	view.target_position = view.position
	view.placed.emit()

func pillion_offset(heading: Basis) -> Vector3:
	var size: float = view.global_transform.basis.get_scale().y if view.is_inside_tree() else view.transform.basis.get_scale().y
	return heading.z.normalized() * (seat * PILLION_BACK * view.figure_height() * size)

func take_seat(at: int) -> void:
	if at == seat:
		return
	seat = at
	if mount != null and is_instance_valid(mount):
		follow_mount()

## How far below the saddle the rider's feet hang, in the space the saddle point is given in (the world's,
## or the parent's outside the tree): its hips' height above them in the ride pose, which keeps the hips
## where they stand, less the seat beneath the hip joints (SEAT_DEPTH), at the size the figure is drawn --
## smaller in a small room, a miniature's. It was the figure's own units, and at 0.4 a rider sat 0.19 into
## its mount.
func seat_height() -> float:
	var hips_y: float = view.figure_height() * 0.53
	if view.skeleton != null:
		var hips: int = view.skeleton.find_bone("Hips")
		if hips >= 0:
			hips_y = (EntityView.BodyProps.view_transform(view.skeleton, view) * view.skeleton.get_bone_global_rest(hips)).origin.y
	var size: float = view.global_transform.basis.get_scale().y if view.is_inside_tree() else view.transform.basis.get_scale().y
	return (hips_y - view.figure_height() * EntityView.SEAT_DEPTH) * size

## Where a rider sits on this figure, in world space (or its parent's, outside the tree): the top of
## the back over its saddle bone -- the middle of the back on Quaternius's animals -- as its gait
## moves that bone.
func saddle_point() -> Vector3:
	if _bone == -2:
		find_saddle()
	var local := Vector3(0.0, view.figure_height() * 0.62, 0.0)
	if _bone >= 0 and view.skeleton != null:
		local = EntityView.BodyProps.view_transform(view.skeleton, view) \
			* (EntityView.PoseLibrary.global_pose(view.skeleton, _bone) * _local)
	return view.global_transform * local if view.is_inside_tree() else view.transform * local

## Finds the saddle bone and the top of the back above it, from the skin at rest. Quaternius's animals name their
## trunk (Torso, Back, Body); any other rig gets the bone of the back nearest the middle of the body's length
## (trunk_bones()), never its chest by name: on the Tripo steeds "Chest" is the withers, 0.35-0.45 m ahead of the
## middle, and a rider sat on the neck (FIX.608).
func find_saddle() -> void:
	_bone = -1
	if view.skeleton == null:
		return
	var named: Array[int] = []
	for name: String in ["Torso", "Back", "Body"]:
		named.append(view.skeleton.find_bone(name))
	if seat_on(named, false) or seat_on(trunk_bones(), true):
		return
	seat_on([view.skeleton.find_bone("Hips")], false)

## Seats the saddle on the first of `bones` that carries skin: the top of the back over the middle of that skin, or
## with `at_joint` over the bone's own joint (a back bone picked for being nearest the body's middle, whose skin may
## reach far ahead of it). False if none carries skin.
func seat_on(bones: Array[int], at_joint: bool) -> bool:
	for bone: int in bones:
		if bone < 0:
			continue
		var back: AABB = EntityView.BodyProps.skin_bounds(view.skeleton, Transform3D.IDENTITY,
			func(carrier: int) -> bool: return carrier == bone)
		if back.size == Vector3.ZERO:
			continue
		_bone = bone
		var joint: Vector3 = view.skeleton.get_bone_global_rest(bone).origin
		var top := Vector3(back.get_center().x, back.end.y, joint.z if at_joint else back.get_center().z)
		_local = view.skeleton.get_bone_global_rest(bone).affine_inverse() * top
		_rest = EntityView.BodyProps.view_transform(view.skeleton, view) * top
		return true
	return false

## The bones that may carry the back, by name or not: those resting above half the body's height (no leg's lower
## part), nearest first to the middle of the body's length, flat, in the figure's own space at rest.
func trunk_bones() -> Array[int]:
	var place: Transform3D = EntityView.BodyProps.view_transform(view.skeleton, view)
	var body: AABB = EntityView.BodyProps.skin_bounds(view.skeleton, place, func(_carrier: int) -> bool: return true)
	if body.size == Vector3.ZERO:
		return []
	var middle: float = body.get_center().z
	var found: Array[int] = []
	for bone: int in range(view.skeleton.get_bone_count()):
		if (place * view.skeleton.get_bone_global_rest(bone).origin).y > body.position.y + body.size.y * 0.5:
			found.append(bone)
	var away: Callable = func(bone: int) -> float: return absf((place * view.skeleton.get_bone_global_rest(bone).origin).z - middle)
	found.sort_custom(func(a: int, b: int) -> bool: return away.call(a) < away.call(b))
	return found

## Holds the legs on the mount while the figure rides, or lets them go (`on` false), fading over the
## pose's own crossfade: SaddleLock, on the library's skeleton ahead of the retarget. A body not
## animated through the library (a creature pack's own clips) or without the ride pose gets none.
func hold_saddle(on: bool) -> void:
	_stop_fade()
	var have: bool = lock != null and is_instance_valid(lock)
	if not on:
		if have and view.is_inside_tree():
			_saddling = view.create_tween()
			_saddling.tween_property(lock, "influence", 0.0, EntityView.SADDLE_RELEASE_SECONDS)
			_releasing = lock
			_saddling.tween_callback(_release_hold)
		elif have:
			lock.queue_free()
		lock = null
		return
	if have:
		lock.influence = 1.0
		return
	var rig := view.model as RetargetedBody
	var clip: String = str(view.clips.get("ride", ""))
	if rig == null or rig.source_skeleton == null or clip.is_empty() or not view.animator.has_animation(clip):
		return
	var held := SaddleLock.new()
	held.name = "SaddleLock"
	if not held.take(rig.source_skeleton, view.animator.get_animation(clip)):
		held.free()
		return
	held.influence = 0.0
	rig.source_skeleton.add_child(held)
	# Ahead of the retarget, which carries what the lock leaves onto the body.
	for child: Node in rig.source_skeleton.get_children():
		if child is SkeletonModifier3D and child != held:
			rig.source_skeleton.move_child(held, child.get_index())
			break
	lock = held
	if rig.hip_motion != null:
		rig.hip_motion.saddle = held
	if view.is_inside_tree():
		_saddling = view.create_tween()
		_saddling.tween_property(held, "influence", 1.0, EntityView.BLEND_SECONDS)
	else:
		held.influence = 1.0

## True while the figure is in the saddle with its legs held there (SaddleLock).
func riding_fights() -> bool:
	return view.target() == "ride" and lock != null and is_instance_valid(lock)

## Whether `action` is played over the ride pose: one a rider fights with (SADDLE_ACTIONS), on a body
## whose legs the saddle holds.
func fights_from_saddle(action: String) -> bool:
	if not riding_fights():
		return false
	if not view.action_clips.has(action):
		# A body that has no clip for it would show it only by moving the whole model.
		return false
	return action in EntityView.SADDLE_ACTIONS or action.begins_with("attack") or action.begins_with("hit_")

## Turns the figure to fight someone standing at `point`, in the world; `foe`, where that is a figure, is followed
## as it moves. On its feet the figure faces the point (face_towards()). A rider turns in the saddle to it
## (SaddleLock.aim, _turn_in_saddle()) and its mount takes the fighting stance, the other MOUNT_BEARING to its
## right, unless it walks or already stands within MOUNT_TURN_SLACK of that. A mount carrying a rider that fights
## keeps the rider's stance whoever strikes the mount.
func face_foe(point: Vector3, foe: EntityView = null, seconds: float = EntityView.TURN_SECONDS) -> void:
	if not carried():
		for rider: Variant in riders:
			if not is_instance_valid(rider):
				continue
			var rider_view: EntityView = rider
			if rider_view.saddle.mount == view and rider_view.saddle.aiming():
				return
		view.face_towards(point - view.global_position, seconds)
		return
	_aim_foe = foe
	_aim_point = point
	_aim_set = true
	_aim_until = Time.get_ticks_msec() / 1000.0 + EntityView.AIM_HOLD
	var to: Vector3 = point - view.global_position
	to.y = 0.0
	if to.length() < 0.05 or mount.moving():
		return
	var heading: Vector3 = BodySaddle.mount_heading(to)
	if absf(wrapf(atan2(heading.x, heading.z) - mount.global_rotation.y, -PI, PI)) > EntityView.MOUNT_TURN_SLACK:
		mount.face_towards(heading, seconds if seconds <= 0.0 else maxf(seconds, EntityView.MOUNT_TURN_SECONDS))

## A rider no longer turns to anyone (the fight is over): the trunk eases back to the mount's line.
func face_nobody() -> void:
	_aim_set = false
	_aim_foe = null

## The rider's trunk towards the one it fights, every frame: SaddleLock.aim eased to the other's bearing from
## the mount's heading, within AIM_MOST; someone right behind is looked for over the weapon's shoulder.
func turn_in_saddle(delta: float) -> void:
	if lock == null or not is_instance_valid(lock):
		return
	var want: float = 0.0
	if aiming() and view.is_inside_tree():
		var point: Vector3 = _aim_point
		if _aim_foe != null and is_instance_valid(_aim_foe) and _aim_foe.is_inside_tree():
			point = _aim_foe.global_position
		var to: Vector3 = point - view.global_position
		if Vector2(to.x, to.z).length() > 0.05:
			var bearing: float = wrapf(atan2(to.x, to.z) - view.global_rotation.y, -PI, PI)
			want = -EntityView.AIM_MOST if absf(bearing) > 2.6 else clampf(bearing, -EntityView.AIM_MOST, EntityView.AIM_MOST)
	lock.aim = move_toward(float(lock.aim), want, EntityView.AIM_SPEED * delta)

## The saddle's place in the figure's own space with the body at rest, flat: where a rider's weight sits, behind
## the middle on a horse. RoomOccupants stands a fighting rider's mount by it.
func saddle_offset() -> Vector3:
	if _bone == -2:
		find_saddle()
	return Vector3(_rest.x, 0.0, _rest.z)

## True while a rider turns in the saddle to someone (face_foe()): while it fights, or AIM_HOLD after the last blow.
func aiming() -> bool:
	return _aim_set and mount != null and not view.dead and (view.engaged or Time.get_ticks_msec() / 1000.0 < _aim_until)

## The heading a mount takes to fight someone `to_foe` away from its saddle: the other MOUNT_BEARING to its right.
static func mount_heading(to_foe: Vector3) -> Vector3:
	return Vector3(to_foe.x, 0.0, to_foe.z).rotated(Vector3.UP, EntityView.MOUNT_BEARING)

## Whether the figure sits a mount that is there to carry it.
func carried() -> bool:
	return mount != null and is_instance_valid(mount) and not mount.is_queued_for_deletion() and view.target() == "ride"

## How far a rider bends down to the one it turns to (face_foe()), in radians of the trunk: STOOP for each metre
## its chest is above the other's shoulders, none for one as high as itself (another rider) or with nobody to
## turn to.
func stoop() -> float:
	if not aiming() or _aim_foe == null or not is_instance_valid(_aim_foe) or not view.is_inside_tree() or not _aim_foe.is_inside_tree():
		return 0.0
	var chest: float = view.global_position.y + EntityView.CHEST_HEIGHT * view.figure_height() * view.global_transform.basis.get_scale().y
	var shoulders: float = _aim_foe.global_position.y + EntityView.SHOULDER_HEIGHT * _aim_foe.figure_height() * _aim_foe.global_transform.basis.get_scale().y
	return clampf((chest - shoulders) * EntityView.STOOP / maxf(0.01, view.global_transform.basis.get_scale().y), 0.0, EntityView.STOOP_MOST)
