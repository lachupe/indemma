class_name BodyMoves
extends RefCounted
# The body moved by hand rather than by a clip, moved out of EntityView (the architecture plan's phase 3): the step
# in and drive of a swing, a mount's surge, the overreach of a miss, the recoil from a blow and the lean into one,
# a rider thrown in the saddle, the lunge, the glance and the dodge's sway. Each tweens one of the model's offsets,
# kept here and added up by EntityView.place_model(). One per figure (EntityView.moves).

## The figure this moves.
var view: EntityView
## The dodge's sway, and the side the next one goes to, so two in a row do not look the same.
var _swaying: Tween
var _sway_side: float = 1.0
## The lunge, the shove and the balk, forward or back; and the glance aside.
var _nudging: Tween
var _glancing: Tween
## The model's offsets, added up by EntityView.place_model() so that a step in, a recoil, a sway and a lean
## never undo each other: along the facing (the lunge, the shove, the balk, the step in, the overreach), across
## it (the sway), the recoil (x across, y along), and the lean forward in radians.
var nudge_z: float = 0.0
var sway_x: float = 0.0
var recoil_by := Vector2.ZERO
var lean_by: float = 0.0
var _recoiling: Tween
var _leaning: Tween
## When the recoil last began, on the ticks clock: a stagger's own shove is left out right after one.
var recoiled_at: float = -10.0
## A rider thrown about in the saddle by a blow: the trunk's lean (SaddleLock.bend), x to the right and y forward.
var thrown := Vector2.ZERO
var _throwing: Tween

func _init(figure: EntityView) -> void:
	view = figure

## The old body is going (BodyModel.surrender()): the glance, which turns the body itself, stops.
func forget_body() -> void:
	if _glancing != null and _glancing.is_valid():
		_glancing.kill()

## Back in the saddle's line after a dismount (BodySaddle.set_mounted()): nothing thrown.
func settle_throw() -> void:
	thrown = Vector2.ZERO
	view.place_model()

func _set_nudge(value: float) -> void:
	nudge_z = value
	view.place_model()

func _set_sway(value: float) -> void:
	sway_x = value
	view.place_model()

func _set_recoil(value: Vector2) -> void:
	recoil_by = value
	view.place_model()

func _set_lean(value: float) -> void:
	lean_by = value
	view.place_model()

func _set_thrown(value: Vector2) -> void:
	thrown = value
	view.place_model()

## The step in of a swing at someone `distance` away: where that is farther than REACH, the body goes up to
## STEP_IN towards them by the blow's landing, `lands` seconds from now, and back over `back` seconds, so that
## the blow reads as aimed at them. A swing braced with a `weight` (0 to 1) also drives into the blow by DRIVE
## at its power. Neither takes the upper body nearer the other's middle than BODY_GAP of the height, counting the swing
## clip's own lunge (STRIKE_TRAVEL) and the lean (LEAN_IN): at close range the body is held back instead, as far
## as the clip's lunge, so that the attacker does not end up inside the one it strikes. Only the model moves;
## the figure keeps its place.
##
## A rider's step is its mount's (2026-10-01): a short surge forward along the mount's own heading with the rider
## on it, the drive and what the other stands beyond SADDLE_REACH, as far as keeps the other -- at `towards`, in
## the world -- no more than SURGE_BEARING abeam and no nearer the saddle than BODY_GAP allows. The player's own
## mount stays put while the camera looks out through the player's eyes.
func step_in(distance: float, lands: float, back: float = 0.35, weight: float = -1.0, towards: Vector3 = Vector3.INF) -> void:
	var plan: Dictionary = view.actions.asked_plan
	var power: float = TypedRead.num(plan, "power")
	if weight >= 0.0:
		power = clampf(EntityView.HEFT_SHARE * view.weapons.heft() + (1.0 - EntityView.HEFT_SHARE) * weight, 0.0, 1.0)
	if view.saddle.mount != null:
		if weight >= 0.0 and view.saddle.carried() and not view.first_person:
			view.saddle.mount.moves.surge(view, distance, lerpf(EntityView.DRIVE.x, EntityView.DRIVE.y, power), lands, back, towards)
		return
	var step: float = maxf(0.0, minf(EntityView.STEP_IN, distance - EntityView.REACH))
	if weight >= 0.0:
		step += lerpf(EntityView.DRIVE.x, EntityView.DRIVE.y, power)
	var tall: float = view.figure_height()
	var clip: String = str(plan.get("clip", "")).get_file().split("|")[-1].to_lower()
	var travel: float = TypedRead.num_of(EntityView.STRIKE_TRAVEL.get(clip, EntityView.TRAVEL_DEFAULT)) * tall
	var lean: float = sin(EntityView.LEAN_IN * power) * EntityView.LEAN_HEIGHT * tall
	step = maxf(minf(step, distance - EntityView.BODY_GAP * tall - travel - lean), -(travel + lean))
	if absf(step) <= 0.02 or view.model == null or not is_instance_valid(view.model):
		return
	_step(step, lands, back)

## The body `step` forward by `lands` seconds from now, held a moment, and back over `back` seconds.
func _step(step: float, lands: float, back: float) -> void:
	if _nudging != null and _nudging.is_valid():
		_nudging.kill()
	_nudging = view.create_tween()
	_nudging.tween_method(_set_nudge, nudge_z, step, maxf(0.08, lands)) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_nudging.tween_interval(0.08)
	_nudging.tween_method(_set_nudge, step, 0.0, back) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

## A mount's surge under `rider`'s blow (step_in()): forward by `drive` and by what the other, `distance` from
## the saddle, stands beyond SADDLE_REACH (at most STEP_IN), capped where the other would come more than
## SURGE_BEARING abeam of the mount or nearer the saddle than BODY_GAP of the rider's height. With no `towards`
## the other is taken to stand where the stance puts it, MOUNT_BEARING to the right.
func surge(rider: EntityView, distance: float, drive: float, lands: float, back: float, towards: Vector3) -> void:
	if view.model == null or not is_instance_valid(view.model) or view.dead or view.moving():
		return
	var other := Vector2(-sin(EntityView.MOUNT_BEARING), cos(EntityView.MOUNT_BEARING)) * distance
	if towards != Vector3.INF and view.is_inside_tree() and rider.is_inside_tree():
		var local: Vector3 = view.global_transform.basis.inverse() * (towards - rider.global_position)
		other = Vector2(local.x, local.z)
		distance = other.length()
	var step: float = drive + clampf(distance - EntityView.SADDLE_REACH, 0.0, EntityView.STEP_IN)
	# Forward only as far as the other stays ahead of SURGE_BEARING abeam...
	step = minf(step, other.y - absf(other.x) / tan(EntityView.SURGE_BEARING))
	# ...and off the saddle.
	var gap: float = EntityView.BODY_GAP * rider.figure_height()
	if absf(other.x) < gap:
		step = minf(step, other.y - sqrt(gap * gap - other.x * other.x))
	if step <= 0.02:
		return
	_step(step, lands, back)

## A missed blow carried through: the body goes on a little past where it swung (OVERREACH) and comes
## back, from wherever a step in has it. No clip of the library is an over-swing, so this is the body alone.
func overreach() -> void:
	if view.model == null or not is_instance_valid(view.model) or view.dead:
		return
	if view.saddle.mount != null:
		# From the saddle the miss carries the trunk on, not the mount.
		if view.saddle.riding_fights():
			throw(Vector2(0.0, EntityView.OVERREACH), 0.12, 0.4)
		return
	if _nudging != null and _nudging.is_valid():
		_nudging.kill()
	_nudging = view.create_tween()
	_nudging.tween_method(_set_nudge, nudge_z, nudge_z + EntityView.OVERREACH, 0.12) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_nudging.tween_method(_set_nudge, nudge_z + EntityView.OVERREACH, 0.0, 0.4) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

## Struck by someone standing at `from`: the body recoils along the blow, RECOIL by the blow's `weight` (0 to 1),
## out fast after `delay` (the hit-stop) and eased back, leaning back with it (`lean`) unless the figure is swinging. Only
## the model moves; `share` scales the way.
##
## A rider struck gives ground with its mount (2026-10-01): the mount recoils RIDER_RECOIL of the way with the
## rider on it, shying with its own flinch from SHY_FROM of weight, and the rider is thrown back in the saddle,
## away from the blow (SaddleLock.bend), its legs where they were. The player's own mount stays put while the
## camera looks out through the player's eyes.
func recoil(from: Vector3, weight: float, delay: float = 0.0, lean: bool = true, share: float = 1.0) -> void:
	if view.model == null or not is_instance_valid(view.model) or view.dead:
		return
	weight = clampf(weight, 0.0, 1.0)
	var away: Vector3 = view.global_position - from
	away.y = 0.0
	if away.length() < 0.001:
		away = -view.global_transform.basis.z
	var out: float = 0.07 + 0.05 * weight
	var back: float = 0.35 + 0.3 * weight
	if view.saddle.mount != null:
		recoiled_at = Time.get_ticks_msec() / 1000.0
		if view.saddle.carried() and not view.first_person:
			view.saddle.mount.moves.recoil(view.saddle.mount.global_position - away, weight, delay, false, EntityView.RIDER_RECOIL)
			if weight >= EntityView.SHY_FROM and view.saddle.mount.actions.acting.is_empty():
				view.saddle.mount.actions.act("flinch")
		if view.saddle.riding_fights() and lean and not view.actions.swinging():
			# Away from the blow, in the frame the trunk is turned to.
			var turned: Vector3 = Basis(Vector3.UP, view.global_rotation.y + view.saddle.lock.aim).inverse() * away.normalized()
			throw(Vector2(-turned.x, turned.z) * EntityView.LEAN_IN * weight, out, back, delay)
		return
	var local: Vector3 = view.global_transform.basis.inverse() * away
	var along := Vector2(local.x, local.z)
	if along.length() < 0.0001:
		along = Vector2(0.0, -1.0)
	var reach: Vector2 = along.normalized() * lerpf(EntityView.RECOIL.x, EntityView.RECOIL.y, weight) * share
	recoiled_at = Time.get_ticks_msec() / 1000.0
	if _recoiling != null and _recoiling.is_valid():
		_recoiling.kill()
	_recoiling = view.create_tween()
	if delay > 0.0:
		_recoiling.tween_interval(delay)
	_recoiling.tween_method(_set_recoil, recoil_by, reach, out).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_recoiling.tween_method(_set_recoil, reach, Vector2.ZERO, back).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if view.actions.swinging() or not lean:
		return
	# Thrown back from the blow: the lean is the body's own recoil.
	if _leaning != null and _leaning.is_valid():
		_leaning.kill()
	_leaning = view.create_tween()
	if delay > 0.0:
		_leaning.tween_interval(delay)
	_leaning.tween_method(_set_lean, lean_by, -EntityView.LEAN_IN * weight, out).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_leaning.tween_method(_set_lean, -EntityView.LEAN_IN * weight, 0.0, back).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

## The body into a shaped swing (`plan`, _swing_plan()): leaned back through the wind-up, forward into contact,
## held through the stop, and eased back over the follow-through; a parried blow is thrown back instead.
func lean_into(plan: Dictionary) -> void:
	var power: float = TypedRead.num(plan, "power")
	if power <= 0.0 or view.model == null or not is_instance_valid(view.model):
		return
	var windup: float = maxf(0.05, TypedRead.num(plan, "windup", 0.1))
	var strike: float = maxf(0.03, TypedRead.num(plan, "impact") - windup)
	var stop: float = TypedRead.num(plan, "stop")
	var after: float = maxf(0.2, TypedRead.num(plan, "seconds") - TypedRead.num(plan, "impact") - stop)
	# In the saddle the lean is the trunk's (_place_model()), down to one who stands lower (stoop()).
	var into: float = EntityView.LEAN_IN * power + (view.saddle.stoop() / EntityView.SADDLE_LEAN if view.saddle.riding_fights() else 0.0)
	if _leaning != null and _leaning.is_valid():
		_leaning.kill()
	_leaning = view.create_tween()
	_leaning.tween_method(_set_lean, lean_by, -EntityView.LEAN_BACK * power, windup).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_leaning.tween_method(_set_lean, -EntityView.LEAN_BACK * power, into, strike).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if stop > 0.0:
		_leaning.tween_interval(stop)
	if str(plan.get("parried", "")) == "yes":
		_leaning.tween_method(_set_lean, into, -EntityView.LEAN_BACK * 1.5, EntityView.REBOUND_SECONDS + 0.05) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_leaning.tween_method(_set_lean, -EntityView.LEAN_BACK * 1.5, 0.0, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		return
	_leaning.tween_method(_set_lean, into, 0.0, after + 0.15).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

## A rider's trunk thrown `reach` (x to its right, y forward, radians before SADDLE_LEAN) over `out` seconds after
## `delay`, and eased back over `back`.
func throw(reach: Vector2, out: float, back: float, delay: float = 0.0) -> void:
	if _throwing != null and _throwing.is_valid():
		_throwing.kill()
	_throwing = view.create_tween()
	if delay > 0.0:
		_throwing.tween_interval(delay)
	_throwing.tween_method(_set_thrown, thrown, reach, out).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_throwing.tween_method(_set_thrown, reach, Vector2.ZERO, back).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

## Moves the body along the way the figure faces, `distance` forward (back where negative) and home
## again within `seconds`: the lunge, the shove, the balk. Only the model moves, as for the sway.
func nudge(distance: float, seconds: float) -> void:
	if view.model == null or not is_instance_valid(view.model):
		return
	if _nudging != null and _nudging.is_valid():
		_nudging.kill()
	_nudging = view.create_tween()
	_nudging.tween_method(_set_nudge, nudge_z, distance, seconds * 0.35) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_nudging.tween_method(_set_nudge, distance, 0.0, seconds * 0.65) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

## Turns the body aside and back, a glance for a way out, to either side in turn like the sway.
func glance(seconds: float) -> void:
	if view.model == null or not is_instance_valid(view.model):
		return
	if _glancing != null and _glancing.is_valid():
		_glancing.kill()
	_glancing = view.create_tween()
	_glancing.tween_property(view.model, "rotation:y", view.model_yaw + EntityView.GLANCE * _sway_side, seconds * 0.4) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_glancing.tween_property(view.model, "rotation:y", view.model_yaw, seconds * 0.6) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_sway_side = -_sway_side

## A dodge's step aside, out and back, across the way the figure faces, `reach` metres over `seconds`
## (the earthquake's totter is a smaller one). Only the model moves, so the room's layout keeps the
## figure where it stands.
func sway(reach: float = EntityView.DODGE_SWAY, seconds: float = EntityView.DODGE_SWAY_SECONDS) -> void:
	if view.model == null or not is_instance_valid(view.model):
		return
	if _swaying != null and _swaying.is_valid():
		_swaying.kill()
	var half: float = seconds / 2.0
	_swaying = view.create_tween()
	_swaying.tween_method(_set_sway, sway_x, reach * _sway_side, half) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_swaying.tween_method(_set_sway, reach * _sway_side, 0.0, half) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_sway_side = -_sway_side
