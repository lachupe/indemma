class_name BodyActions
extends RefCounted
# What a figure's animation plays and when, moved out of EntityView (the architecture plan's phase 3): the one-shots
# and their queue (act()), a swing's shape and pace (swing_plan(), drive_speed()), the transitions between held
# poses, and the way back to the pose MUME gave (resume(), play()). One per figure (EntityView.actions), holding the
# one-shot under way, its queue and the pace. The timers that end a one-shot call a method of this, which goes with
# the figure, or a lambda held by Later.after(), so that a figure freed meanwhile is not called.

## The figure this animates.
var view: EntityView
## The one-shot playing now, or "". A one-shot ends on a timer rather than on the player's
## finished signal, because some packs use one clip as both a loop and a one-shot, and a looping
## clip never finishes.
var acting: String = ""
var _acting_token: int = 0
## The one-shots waiting their turn: {"action", "at", "brace"}.
var queue: Array[Dictionary] = []
## When the one-shot or transition under way ends, in seconds on the ticks clock.
var acting_until: float = 0.0
## When the latest swing asked of the figure lands, in seconds of Time.get_ticks_msec(): see impact_in().
var _impact_at: float = 0.0
## The pace of what plays: the speed wanted (set_speed()), the swing's phases under way (swing_plan()) on
## `_phase_clip`, and the end of a time phase; a hit-stop from outside (hit_stop()) holds everything until
## `_stop_until`.
var _speed: float = 1.0
var _phases: Array[Dictionary] = []
var _phase_clip: String = ""
var _phase_end: float = 0.0
var _stop_until: float = 0.0
## How the next swing asked for is braced (brace()).
var _brace: Dictionary = {}
## The swing playing now: its clip and how it was braced, for the recovery after it.
var _swing_clip: String = ""
var _swing_brace: Dictionary = {}
## The plan of the swing last asked for (act(), swing_plan()): its clip and power, for BodyMoves.step_in().
var asked_plan: Dictionary = {}
## How many times each of a ROTATING action's clips has played (EntityView.variants).
var _turns: Dictionary[String, int] = {}

func _init(figure: EntityView) -> void:
	view = figure

## Stops the one-shot under way and drops those waiting, without showing anything else: a new body, a fall, the webs.
func cut() -> void:
	acting = ""
	_acting_token += 1
	queue.clear()

## A walk starts (EntityView.move_path()): its gait plays over the body at once, so the one-shot under way is over, and
## it is cut here, else `acting` outlives its clip and the walk's end (stop_moving() -> resume()) finds it "acting" and
## leaves the gait looping on the spot until the one-shot's timer ends (FIX.889). The rule, by BodyActions' classes:
## the walk cuts everything but what it must not end -- a transition (move_path() waits for it, getting up to walk),
## a fall or death ("knockdown", "die": the figure is down and is not walked), and a blow (SWINGS and REACTIONS:
## the fight's own timing, its impact and the swings queued behind it). So it cuts a fidget, a swing's recovery,
## a social, a spell's wind-up, handling a container, sitting down or standing up -- and what waited behind them.
func yield_to_walk() -> void:
	if acting.is_empty() or acting in ["transition", "knockdown", "die"] or acting in EntityView.SWINGS \
			or acting in EntityView.REACTIONS:
		return
	cut()

## True while the figure plays a blow of its own.
func swinging() -> bool:
	return acting in EntityView.SWINGS

## True while a one-shot other than an idle fidget plays -- a swing, a parry, a stagger: a social's
## stamp waits for it rather than popping over a blow (SocialDirector).
func mid_blow() -> bool:
	return not acting.is_empty() and acting != "fidget"

## Seconds from now until the latest swing asked of the figure lands (impact_seconds()), counting the wait of
## a swing queued behind something; 0 once it has.
func impact_in() -> float:
	return maxf(0.0, _impact_at - Time.get_ticks_msec() / 1000.0)

## Plays a one-shot over whatever the figure is doing, and goes back to it afterwards. Returns
## false when the model has no clip for it, unless the body alone can show it (PROCEDURAL). A one-shot arriving while another plays waits its
## turn rather than cutting it off, and a reaction is dropped if it waits too long: incoming blows bunch,
## and a reaction to a blow that is long past only looks like lag. The figure's own swing is never
## dropped, and cuts short a reaction it finds playing (SWINGS, REACTIONS).
##
## A figure on the floor does not jump up to parry, swing or stagger: over those poses only a death or
## a knockdown is shown, and anything else returns false. A rider fights from the saddle: its swings,
## hits, parries, dodges and reactions (SADDLE_ACTIONS) play from the waist up while its legs stay on
## the mount (fights_from_saddle()); on a body the saddle cannot hold, it too only dies or falls. A knockdown leaves
## the figure on the floor (target()) until MUME's word gets it up.
func act(action: String) -> bool:
	if view.animator == null or view.dead or not (view.action_clips.has(action) or EntityView.PROCEDURAL.has(action)):
		return false
	# How a swing is braced (brace()) goes with the first action the body has, played or not.
	var braced: Dictionary = _brace
	_brace = {}
	if view.target() in EntityView.FLOOR_POSES and action != "die" and action != "knockdown" and not view.saddle.fights_from_saddle(action):
		return false
	if action in EntityView.HELD_STILL and view.affects.has("entangled"):
		return false
	if action == "knockdown":
		var lying: bool = EntityView.base(view.shown) in EntityView.LYING_POSES and acting.is_empty()
		if view.saddle.mount != null:
			# Knocked out of the saddle.
			view.saddle.set_mounted(null)
		view.floored = true
		if lying:
			# Already down: there is no falling again.
			resume()
			return true
	if acting == "fidget" or acting == "recover":
		# Idling, and a swing's recovery (RECOVER_SPEED), give way to anything that happens.
		acting = ""
		_acting_token += 1
	var now: float = Time.get_ticks_msec() / 1000.0
	if not acting.is_empty() and action in EntityView.SWINGS and acting in EntityView.REACTIONS:
		# The figure's own blow cuts its reaction short (SWINGS).
		start(action, braced)
		return true
	if not acting.is_empty() and action in EntityView.REACTIONS and acting in EntityView.SWINGS and queue.is_empty() \
			and now >= _impact_at + 0.02:
		# A swing past its contact with nothing behind it: its follow-through gives way to being struck.
		start(action)
		return true
	if action in EntityView.SWINGS:
		# What this swing will play, for the step in (step_in()).
		var ahead_turns: int = 0
		if not acting.is_empty():
			for waiting: Dictionary in queue:
				if str(waiting["action"]) == action:
					ahead_turns += 1
		asked_plan = swing_plan(action, braced, ahead_turns)
	if not acting.is_empty():
		if action in EntityView.SWINGS:
			# It lands once what plays now and the swings already waiting are over, each at its own pace and
			# with the clip its turn will take (ROTATING).
			var lands: float = maxf(now, acting_until)
			var ahead: Dictionary = {}
			for waiting: Dictionary in queue:
				var queued: String = str(waiting["action"])
				if queued in EntityView.SWINGS:
					var turn: int = TypedRead.int_of(ahead, queued)
					lands += TypedRead.num(swing_plan(queued, TypedRead.dict(waiting, "brace"), turn), "seconds")
					ahead[queued] = turn + 1
			_impact_at = lands + TypedRead.num(swing_plan(action, braced, TypedRead.int_of(ahead, action)), "impact")
		queue.append({"action": action, "at": now, "brace": braced})
		# Two reactions waiting are plenty; beyond that the oldest is already stale in spirit. Swings are kept.
		while queue.filter(func(next: Dictionary) -> bool: return not str(next["action"]) in EntityView.SWINGS).size() > 2:
			for index: int in queue.size():
				if not str(queue[index]["action"]) in EntityView.SWINGS:
					queue.remove_at(index)
					break
		return true
	start(action, braced)
	return true

## Says how the next swing asked for (act()) lands: `weight` 0 to 1 (CombatBlows.blow_weight()) and `outcome`
## "hit" (a hit-stop at contact), "parry" (the stop and the blade springing back) or "" (neither: a miss, or
## nobody said). Weighs the swing's shape with the weapon's heft (_swing_plan()).
func brace(weight: float, outcome: String = "") -> void:
	_brace = {"weight": clampf(weight, 0.0, 1.0), "outcome": outcome}

## The clip `action` plays next on this body, a ROTATING action's next turn included -- `ahead` turns later for a
## swing waiting behind others of its kind -- or "".
func _clip_of(action: String, ahead: int = 0) -> String:
	if view.variants.has(action):
		var found: Array = view.variants[action]
		return str(found[(TypedRead.int_val(_turns.get(action, 0)) + ahead) % found.size()])
	return str(view.action_clips.get(action, ""))

func break_cast(backfired: bool) -> void:
	act("cast_struck" if backfired or acting in EntityView.REACTIONS else "cast_lost")

## How `action` plays, braced as `braced` (brace()), `ahead` turns of its kind from now (_clip_of()): its clip;
## `impact`, the seconds from its start to contact; `seconds`, how long it plays; `power`; and for a SHAPED swing
## its `phases`, played by _drive_speed(): each {"until": clip time, "speed"} or {"seconds", "speed"}. A shaped
## swing winds up to STRIKES' first share at WINDUP_SPEED, strikes to contact at STRIKE_SPEED, stops there on a
## hit (HIT_STOP by the weight) or a parry (PARRY_STOP, then REBOUND_SECONDS backwards, and ends), and follows
## through to the clip's end at FOLLOW_SPEED -- all by its power, HEFT_SHARE of heft() and the rest the weight.
func swing_plan(action: String, braced: Dictionary, ahead: int = 0) -> Dictionary:
	var clip: String = _clip_of(action, ahead)
	var speed: float = EntityView.ACTION_SPEED.get(action, 1.0)
	if view.animator == null or clip.is_empty() or not view.animator.has_animation(clip):
		return {"clip": "", "phases": [], "impact": EntityView.IMPACT_FALLBACK, "power": 0.0,
			"seconds": TypedRead.num_of(EntityView.PROCEDURAL.get(action, EntityView.IMPACT_FALLBACK / EntityView.IMPACT_SHARE))}
	var length: float = view.animator.get_animation(clip).length
	if action == "reel" and clip.to_lower().ends_with("hit_knockback"):
		var span: float = length * (EntityView.REEL_SHARE - EntityView.REEL_START)
		return {"clip": clip, "impact": 0.0, "power": 0.0, "from": length * EntityView.REEL_START,
			"seconds": span / EntityView.REEL_SPEED + EntityView.REEL_HOLD + span / EntityView.REEL_BACK_SPEED,
			"phases": [{"until": length * EntityView.REEL_SHARE, "speed": EntityView.REEL_SPEED}, {"seconds": EntityView.REEL_HOLD, "speed": 0.0},
				{"seconds": span / EntityView.REEL_BACK_SPEED, "speed": -EntityView.REEL_BACK_SPEED}]}
	var bare: String = clip.get_file().split("|")[-1].to_lower()
	if not action in EntityView.SHAPED:
		var contact_share: float = EntityView.STRIKES[bare].y if EntityView.STRIKES.has(bare) else EntityView.IMPACT_SHARE
		return {"clip": clip, "phases": [], "impact": length * contact_share / speed, "power": 0.0,
			"seconds": maxf(0.2, length * TypedRead.num_of(EntityView.ACTION_SHARE.get(action, 1.0)) / speed)}
	var weight: float = TypedRead.num(braced, "weight", EntityView.DEFAULT_WEIGHT)
	var outcome: String = str(braced.get("outcome", ""))
	var power: float = clampf(EntityView.HEFT_SHARE * view.weapons.heft() + (1.0 - EntityView.HEFT_SHARE) * weight, 0.0, 1.0)
	var shape: Vector2 = EntityView.STRIKES.get(bare, EntityView.STRIKE_DEFAULT)
	var windup: float = length * shape.x
	var contact: float = length * shape.y
	var windup_speed: float = lerpf(EntityView.WINDUP_SPEED.x, EntityView.WINDUP_SPEED.y, power) * speed
	var strike_speed: float = lerpf(EntityView.STRIKE_SPEED.x, EntityView.STRIKE_SPEED.y, power) * speed
	var follow_speed: float = lerpf(EntityView.FOLLOW_SPEED.x, EntityView.FOLLOW_SPEED.y, power) * speed
	var phases: Array[Dictionary] = [{"until": windup, "speed": windup_speed}, {"until": contact, "speed": strike_speed}]
	var impact: float = windup / windup_speed + (contact - windup) / strike_speed
	var seconds: float = impact
	var stop: float = 0.0
	if outcome == "parry":
		phases.append({"seconds": EntityView.PARRY_STOP, "speed": 0.0})
		phases.append({"seconds": EntityView.REBOUND_SECONDS, "speed": -EntityView.REBOUND_SPEED * speed})
		return {"clip": clip, "phases": phases, "impact": impact, "power": power, "stop": EntityView.PARRY_STOP,
			"seconds": impact + EntityView.PARRY_STOP + EntityView.REBOUND_SECONDS, "windup": windup / windup_speed}
	if outcome == "hit":
		stop = lerpf(EntityView.HIT_STOP.x, EntityView.HIT_STOP.y, weight)
		phases.append({"seconds": stop, "speed": 0.0})
	phases.append({"until": length, "speed": follow_speed})
	seconds += stop + (length - contact) / follow_speed
	return {"clip": clip, "phases": phases, "impact": impact, "power": power, "stop": stop, "seconds": seconds,
		"windup": windup / windup_speed}

## How long after `action` starts its blow lands, braced as the next swing is (brace()): the swing's wind-up and
## strike at their pace (_swing_plan()), IMPACT_SHARE of the clip for an unshaped one, or IMPACT_FALLBACK for a body
## with no clip for it. CombatDirector holds the other's reaction until then.
func impact_seconds(action: String) -> float:
	return TypedRead.num(swing_plan(action, _brace), "impact")

## Holds the figure's animation still for `seconds` from now: the hit-stop of the one struck (CombatDirector). A
## swing's own stop is in its phases (_swing_plan()).
func hit_stop(seconds: float) -> void:
	_stop_until = maxf(_stop_until, Time.get_ticks_msec() / 1000.0 + seconds)
	drive_speed(Time.get_ticks_msec() / 1000.0)

## The speed the animation plays at once nothing holds or shapes it (_drive_speed()).
func set_speed(speed: float) -> void:
	_speed = speed
	if view.animator != null:
		drive_speed(Time.get_ticks_msec() / 1000.0)

## Sets the animation's pace, every frame (_process()) and on each change: a swing's phase (_swing_plan()) while
## its clip plays, nothing during a hit-stop, and otherwise the speed wanted (_set_speed()). A phase ends on the
## clip's own time, so a late frame does not move the contact; a stop starts exactly there.
func drive_speed(now: float) -> void:
	if view.animator == null:
		return
	var want: float = _speed
	var reached: float = -1.0
	while not _phases.is_empty():
		if view.animator.current_animation != _phase_clip:
			_phases.clear()
			break
		var phase: Dictionary = _phases[0]
		if phase.has("until"):
			if view.animator.current_animation_position < TypedRead.num(phase, "until") - 0.001:
				want = TypedRead.num(phase, "speed")
				break
			reached = TypedRead.num(phase, "until")
			_phases.pop_front()
			_phase_end = 0.0
			continue
		if _phase_end <= 0.0:
			_phase_end = now + TypedRead.num(phase, "seconds")
			if reached >= 0.0 and TypedRead.num(phase, "speed") <= 0.0:
				view.animator.seek(reached, true)
		if now < _phase_end:
			want = TypedRead.num(phase, "speed")
			break
		_phases.pop_front()
		_phase_end = 0.0
	if now < _stop_until:
		want = 0.0
	if view.animator.speed_scale != want:
		view.animator.speed_scale = want

func start(action: String, braced: Dictionary = {}) -> void:
	var now: float = Time.get_ticks_msec() / 1000.0
	# The plan takes the clip this turn will play, before _variant() moves the turn on.
	var plan: Dictionary = swing_plan(action, braced)
	# Weapons: a slash or a heavy blow takes its clips in turn (ROTATING).
	var clip: String = _variant(action) if view.variants.has(action) else str(view.action_clips.get(action, ""))
	acting = action
	_acting_token += 1
	var token: int = _acting_token
	_phases.clear()
	_swing_clip = ""
	# With no clip, only the body moves (PROCEDURAL).
	var seconds: float = TypedRead.num_of(EntityView.PROCEDURAL.get(action, 0.4))
	if not clip.is_empty():
		set_speed(TypedRead.num_of(EntityView.ACTION_SPEED.get(action, 1.0)))
		var again: bool = view.animator.current_animation == clip and view.animator.is_playing()
		view.animator.play(clip, EntityView.BLEND_SECONDS)
		if again or plan.has("from"):
			# The same clip twice running: from its start again, not on from where the last one is; a reel from
			# where the body is still upright (REEL_START).
			view.animator.seek(TypedRead.num(plan, "from"), true)
		enliven("", clip)
		seconds = TypedRead.num(plan, "seconds")
		if action in EntityView.SWINGS:
			_impact_at = now + TypedRead.num(plan, "impact")
			_swing_clip = clip
			_swing_brace = braced
		var plan_phases: Array = TypedRead.arr(plan, "phases")
		if not plan_phases.is_empty():
			_phases.assign(plan_phases)
			_phase_clip = clip
			_phase_end = 0.0
			drive_speed(now)
			if action in EntityView.SWINGS:
				if str(braced.get("outcome", "")) == "parry":
					plan["parried"] = "yes"
				view.moves.lean_into(plan)
	elif action in EntityView.SWINGS:
		_impact_at = now + EntityView.IMPACT_FALLBACK
	# A rider's body stays on the saddle: its trunk leans aside in a dodge (_place_model()), and the moves that
	# carry the whole model along the floor are its mount's -- the lunge of a bash a surge, a stagger a step back.
	if view.saddle.riding_fights():
		match action:
			"dodge": view.moves.sway()
			"totter": view.moves.sway(EntityView.TOTTER_SWAY, seconds)
			"stagger": if now - view.moves.recoiled_at > 0.1 and view.saddle.carried() and not view.first_person: view.saddle.mount.moves.nudge(-EntityView.SHOVE * EntityView.RIDER_RECOIL, seconds)
			"lunge", "stab": if view.saddle.carried() and not view.first_person: view.saddle.mount.moves.nudge(EntityView.LUNGE * EntityView.RIDER_RECOIL, seconds)
	else:
		match action:
			"dodge": view.moves.sway()
			"totter": view.moves.sway(EntityView.TOTTER_SWAY, seconds)
			# A stagger thrown back by a blow already recoils (recoil()); played alone, it shoves itself.
			"stagger": if now - view.moves.recoiled_at > 0.1: view.moves.nudge(-EntityView.SHOVE, seconds)
			"lunge", "stab": view.moves.nudge(EntityView.LUNGE, seconds)
			"stumble": view.moves.nudge(EntityView.BALK, seconds)
			"panic": view.moves.glance(seconds)
	acting_until = now + seconds
	Later.after(view, seconds, _finished.bind(token, action))

## A swing's follow-through finished standing: its clip's `_Rec` half, where the library has one (RECOVER_SPEED,
## RECOVER_SHARE), played as a "recover" one-shot that anything cuts short (act()). Not after a parried blow,
## which takes its guard again. Returns whether it plays.
func _recover() -> bool:
	var clip: String = str(view.recoveries.get(_swing_clip, ""))
	if clip.is_empty() or str(_swing_brace.get("outcome", "")) == "parry" or not view.animator.has_animation(clip):
		return false
	acting = "recover"
	_acting_token += 1
	var token: int = _acting_token
	_phases.clear()
	set_speed(EntityView.RECOVER_SPEED)
	view.animator.play(clip, 0.05)
	enliven("", clip)
	var seconds: float = maxf(0.1, view.animator.get_animation(clip).length * EntityView.RECOVER_SHARE / EntityView.RECOVER_SPEED)
	acting_until = Time.get_ticks_msec() / 1000.0 + seconds
	Later.after(view, seconds, _finished.bind(token, "recover"))
	return true

func _finished(token: int, action: String) -> void:
	if token != _acting_token:
		return
	acting = ""
	_phases.clear()
	if action == "die":
		# Held on its last frame.
		var clip: String = str(view.action_clips[action])
		hold(clip, view.animator.get_animation(clip).length)
		view.dead = true
		view.shown = "die"
		return
	if action == "knockdown" and (str(view.action_clips[action]).to_lower().ends_with("hit_knockback") or not view.fall_clip.is_empty()):
		# The knockback ends flat on the back, which is where the lying pose begins.
		view.shown = "bashed"
	var then: String = EntityView.FOLLOWED_BY.get(action, "")
	if not then.is_empty() and view.action_clips.has(then) and not view.dead:
		start(then)
		return
	if action in EntityView.SWINGS and queue.is_empty() and not view.dead and _recover():
		return
	var parried: bool = action in EntityView.SWINGS and str(_swing_brace.get("outcome", "")) == "parry"
	_next(EntityView.PARRIED_BLEND if parried else EntityView.REEL_BLEND if action == "reel" else EntityView.BLEND_SECONDS)
	if action == "reel" and acting.is_empty() and not view.moving():
		# The knockback fading out runs on while the crossfade lasts, and further on it falls: slowed to
		# REEL_FADE_SPEED until the guard has taken over.
		set_speed(EntityView.REEL_FADE_SPEED)
		var token_now: int = _acting_token
		# Not a bound method: the lambda checks the figure is still there, as its own lambda was let go with it.
		Later.after(view, EntityView.REEL_BLEND, func() -> void:
			if token_now == _acting_token and acting.is_empty() and not view.moving():
				set_speed(1.0))

## After a one-shot or a transition: the next reaction still worth playing, if the figure can play
## it now, or else back to what it should be showing.
func _next(blend: float = EntityView.BLEND_SECONDS) -> void:
	var now: float = Time.get_ticks_msec() / 1000.0
	while not queue.is_empty():
		var next: Dictionary = queue.pop_front()
		var action: String = str(next["action"])
		# A swing is never stale (SWINGS); a reaction is, STALE_SECONDS after it was asked for.
		var fresh: bool = action in EntityView.SWINGS or now - TypedRead.num(next, "at") <= EntityView.STALE_SECONDS
		if fresh and (not view.target() in EntityView.FLOOR_POSES or action == "die"
				or view.saddle.fights_from_saddle(action)):
			start(action, TypedRead.dict(next, "brace"))
			return
	resume(blend)

## Plays the stretch of a clip that carries the figure from the pose it shows to `to`: see
## TRANSITIONS. Counted as a one-shot while it plays, so that reactions wait for it.
func _transit(to: String, route: Array) -> void:
	var clip: String = str(route[0])
	var from: float = TypedRead.num_of(route[1])
	var end: float = TypedRead.num_of(route[2])
	acting = "transition"
	_acting_token += 1
	var token: int = _acting_token
	set_speed(1.0)
	# Backwards, the clip must be started from its end before it is sought: sought straight after
	# a plain start, a reversed clip stops where it stands.
	if end < from:
		view.animator.play(clip, EntityView.BLEND_SECONDS, -EntityView.TRANSITION_SPEED, true)
	else:
		view.animator.play(clip, EntityView.BLEND_SECONDS, EntityView.TRANSITION_SPEED)
	view.animator.seek(from, true)
	enliven("", clip)
	var seconds: float = maxf(0.05, absf(end - from) / EntityView.TRANSITION_SPEED)
	acting_until = Time.get_ticks_msec() / 1000.0 + seconds
	Later.after(view, seconds, _arrived.bind(token, to))

func _arrived(token: int, to: String) -> void:
	if token != _acting_token:
		return
	acting = ""
	view.shown = to
	_next(0.0 if to in ["sleep", "bashed", "down"] else EntityView.SETTLE_SECONDS)

func mid_fall() -> bool:
	return not view.fall_clip.is_empty() and view.animator.is_playing() and view.animator.current_animation == view.fall_clip \
		and view.animator.current_animation_position < view.animator.get_animation(view.fall_clip).length - 0.1

## Back to whatever the figure should be doing now: walking if it is on its way somewhere,
## otherwise its pose, reached through a transition where the body has one.
func resume(blend: float = EntityView.BLEND_SECONDS) -> void:
	# A body with no clip to lie down or die by falls over instead, the silhouettes with no clips at all among them
	# (BodyFade.settle(); TODO FIX.28).
	if view.fader.settle() or view.animator == null:
		return
	if view.dead or not acting.is_empty():
		return
	if view.moving():
		return
	var goal: String = view.target()
	if goal in ["die", "down", "bashed"] and mid_fall():
		_transit(goal, [view.fall_clip, view.animator.current_animation_position, view.animator.get_animation(view.fall_clip).length])
		return
	if goal == "die":
		var clip: String = str(view.action_clips.get("die", view.clips.get("die", "")))
		if EntityView.base(view.shown) in EntityView.LYING_POSES or not view.action_clips.has("die"):
			# Already on the floor, it dies where it lies rather than standing up to fall.
			if not clip.is_empty():
				hold(clip, view.animator.get_animation(clip).length)
			view.dead = true
			view.shown = "die"
			return
		start("die")
		return
	var from: String = EntityView.base(view.shown)
	if not from.is_empty() and from != goal:
		var route: Array = view.transitions.get("%s>%s" % [from, goal], [])
		if not route.is_empty():
			_transit(goal, route)
			return
		if from in EntityView.FLOOR_POSES or goal in EntityView.FLOOR_POSES:
			# Between poses no clip joins, a slower crossfade reads as a movement, not a cut.
			blend = maxf(blend, 0.35)
	play(goal, blend)

## Shows a pose, or a gait, on the body now, without a transition. `blend` is the crossfade in.
func play(pose: String, blend: float = EntityView.BLEND_SECONDS) -> void:
	if view.animator == null:
		return
	var gait: bool = pose in EntityView.GAITS
	# Nothing gets a figure that is down back on its feet to walk: it would slide along the floor
	# walking in place, and a looping walk would outlast the move. A rider's mount does the walking.
	if gait and (view.is_down() or view.target() == "ride"):
		return
	var shown: String = pose
	# Concentrating on a spell outranks the guard; standing in a fight is standing on guard,
	# where the model has either.
	if pose == "idle" and not view.held.is_empty() and view.clips.has(view.held):
		pose = view.held
	elif pose == "idle" and view.casting and view.clips.has("cast"):
		pose = "cast"
	elif pose == "idle" and view.engaged and not view.weapons.guard().is_empty():
		# The guard follows the weapon in hand (weapons: see guard()).
		pose = view.weapons.guard()
	elif pose == "idle" and view.hiding and view.clips.has("crouch"):
		pose = "crouch"
	var swimming: bool = view.swims() and (gait or pose in ["idle", "cast", view.held, "crouch"] or pose.begins_with("combat"))
	if swimming:
		pose = "swim" if gait else "swim_idle"
	elif pose == "idle" and view.holds_torch_up() and view.clips.has("idle_torch"):
		pose = "idle_torch"
	var clip: String = str(view.clips.get(pose, pose if view.animator.has_animation(pose) else ""))
	if pose in ["down", "bashed"] and clip.is_empty() and not view.fall_clip.is_empty():
		hold(view.fall_clip, view.animator.get_animation(view.fall_clip).length)
		view.shown = pose
		return
	set_speed(view.gait_scale if gait and view.moving() and not swimming else 1.0)
	if not clip.is_empty() and view.animator.current_animation != clip:
		var span: Vector2 = EntityView.LOOPED_SPANS.get(clip.get_file().split("|")[-1].to_lower(), Vector2.ZERO)
		if span.y > 0.0:
			view.animator.play_section(clip, span.x, span.y, blend)
		else:
			view.animator.play(clip, blend)
	view.shown = shown
	enliven(shown, clip)
	view.settle_in_water(pose if swimming else "")

## Breathing on a held pose, and the daze on a figure that is down; nothing while it moves or
## plays a clip that moves on its own.
func enliven(pose: String, clip: String) -> void:
	if view.life == null:
		return
	var held: bool = clip.begins_with("Pose_") and pose in EntityView.FLOOR_POSES
	view.life.set("breathe", 2.5 if held else 0.0)
	view.life.set("daze", 9.0 if held and pose == "down" else 0.0)

## Freezes the figure at one moment of a clip, for a pose that only exists as a single frame.
## Straight there, without a crossfade: a blend only advances while the player runs, so a
## paused one stays at its first instant, where the new clip weighs nothing -- a sleeping figure
## used to stand frozen in its idle. Stopping first drops any blend already under way.
func hold(clip: String, at: float) -> void:
	view.animator.stop(true)
	view.animator.play(clip, 0.0)
	view.animator.seek(at, true)
	view.animator.pause()
	enliven("", clip)

## The next of a ROTATING action's clips.
func _variant(action: String) -> String:
	var found: Array = view.variants[action]
	var turn: int = TypedRead.int_val(_turns.get(action, 0))
	_turns[action] = turn + 1
	return str(found[turn % found.size()])
