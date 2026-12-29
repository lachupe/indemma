class_name CombatStates
extends RefCounted

# Getting away, going down and the affects: fleeing and refused moves, knockdowns, death and the basic states, and the affects and
# conditions that wash the figures. Moved out of combat_director.gd as a group; the state (_hurried, _knocked_at, _own_dead, ...) stays on the
# CombatDirector it is handed.

## The colour an affect washes its figure in as it takes hold or is renewed, by MMapper's word, and
## how strongly at its height: restrained, a glow and not a lamp. One not listed washes a faint white.
const AFFECT_COLOURS: Dictionary[String, Color] = {
	"armour": Color(0.78, 0.88, 1.0, 0.3),
	"shield": Color(0.78, 0.88, 1.0, 0.3),
	"sanctuary": Color(0.85, 0.92, 1.0, 0.34),
	"bless": Color(1.0, 0.84, 0.42, 0.3),
	"strength": Color(0.88, 0.3, 0.26, 0.28),
	"heal": Color(0.45, 0.88, 0.45, 0.3),
	"breath of briskness": Color(0.74, 0.95, 0.68, 0.26),
	"shroud": Color(0.1, 0.1, 0.14, 0.34),
	"sense life": Color(0.9, 0.86, 0.96, 0.16),
}
const AFFECT_OTHER := Color(0.95, 0.95, 0.92, 0.18)
## An affect wearing off: a dim wash that fades away slowly.
const AFFECT_FADE := Color(0.2, 0.2, 0.24, 0.22)
## What floats over a figure as a harmful state lands on it, and as MUME says it ended.
const HARM_WORDS: Dictionary[String, String] = {"blind": "Blinded", "poisoned": "Poisoned",
	"bleeding": "Bleeding", "entangled": "Entangled"}

static func on_flee(dir: CombatDirector, event: Dictionary) -> void:
	var name: String = str(event.get("actor", ""))
	var view: EntityView = dir.figure(name)
	var yours: bool = CombatFeed.is_you(name)
	match str(event.get("phase", "")):
		"attempt":
			# A panic, looking for the way out: never a hit clip, which read as being struck.
			if view != null:
				view.actions.act("panic")
			CombatBlows.say(dir, view, "Flees!" if not yours else "Fleeing!", CombatDirector.BYSTANDER if not yours else CombatDirector.OUTGOING)
		"failed":
			# Anybody's: the player's own, or "X panics, but can't stop fighting to flee."
			if view != null:
				view.actions.act("panic")
			if yours:
				CombatBlows.say(dir, view, "PANIC!", CombatDirector.INCOMING)
				dir.notice.emit("Could not get away — still engaged.", "fight.flee.failed")
			else:
				CombatBlows.say(dir, view, "Cannot flee", CombatDirector.BYSTANDER)
		"escaped":
			# The escape run sprints (set_hurry): the player's own steps out of the room, or the
			# other one's walk out through the door when their Remove comes.
			hurry(dir, view)
			if yours:
				var direction: String = str(event.get("detail", ""))
				if view != null and dir.occupants != null and dir.occupants.doors.has(direction):
					# Turned to the door; the sprint itself is the step's walk (hurry() above), which ends it: a gait
					# played here, with no walk to end it, ran on the spot (FIX.867).
					view.face_towards(dir.occupants.way_point(direction) - view.global_position)
				CombatBlows.say(dir, view, "Fled %s" % direction if not direction.is_empty() else "Fled", CombatDirector.DEFENCE)
			else:
				CombatBlows.say(dir, view, "Escaped", CombatDirector.BYSTANDER)

## Puts a figure, and the mount carrying it, on the sprint for the escape run: see HURRY_SECONDS.
static func hurry(dir: CombatDirector, view: EntityView) -> void:
	if view == null:
		return
	dir._hurry_until = CombatBlows.now_seconds(dir) + CombatDirector.HURRY_SECONDS
	dir._hurry_stepped = false
	for runner: EntityView in [view, RoomOccupants.mover(view)]:
		runner.set_hurry(true)
		if not runner in dir._hurried:
			dir._hurried.append(runner)

## Whether the player's figure is on the escape run.
static func fleeing(dir: CombatDirector) -> bool:
	return dir.actor != null and dir.actor in dir._hurried

## A move MUME would not allow, because somebody is fighting the player.
static func on_refused(dir: CombatDirector, _event: Dictionary) -> void:
	if dir.actor != null:
		dir.actor.actions.act("stumble")
	CombatBlows.say(dir, dir.actor, "Engaged!", CombatDirector.INCOMING)
	dir.step_refused.emit(CombatFeed.refusal_notice("fighting"))
	dir.notice.emit("Engaged: only flee or escape will get you out.", "fight.engaged")

## Any other move MUME refused, with MMapper's reason: too tired, get up first, asleep, the door
## closed, no way there, the mount refusing. The player's figure balks (EntityView's `stumble`: a
## check, not a hit and not the knockback) unless it is on the floor or in the saddle, where it does
## not jump up to stagger; a refusal that is the mount's makes the mount balk. A failed climb ("you
## fall down, hurting yourself") is a fall, and the figure gets up again after CLIMB_FALL_SECONDS;
## being thrown ("ZBLAM!") is such a fall too, out of the saddle (MUME lets the player walk at once). A few
## words float beside the player and go on the room panel's line. The engaged refusal is
## on_refused()'s.
static func on_move_refused(dir: CombatDirector, reason: String, obstacle: String, _event: Dictionary) -> void:
	if reason.is_empty() or reason == "fighting" or dir.actor == null:
		return
	var words: String = CombatFeed.refusal_words(reason)
	if reason in ["mount-refuses", "mount-exhausted", "thrown"]:
		var mount: EntityView = dir.actor.saddle.mount
		if mount == null and not obstacle.is_empty():
			mount = dir.figure(obstacle)
		if mount != null and mount != dir.actor:
			mount.actions.act("stumble")
	match reason:
		"thrown":
			# The knockdown takes the rider out of the saddle (EntityView.act()); Room.Chars and
			# Char.Vitals have the last word on whether they are back on (RoomOccupants).
			dir.fall_actor()
		"climb-failed":
			dir.fall_actor()
		_:
			dir.actor.actions.act("stumble")
	if words.is_empty():
		return
	var notice_words: String = CombatFeed.refusal_notice(reason, obstacle)
	CombatBlows.say(dir, dir.actor, words, CombatDirector.BYSTANDER)
	dir.step_refused.emit(notice_words if not notice_words.is_empty() else words)

## An attack MUME refused (CombatFeed.ATTACK_REFUSALS): not a move, so no stumble and nothing on the
## room panel's line; a few words beside the player, none for a second kill typed in a fight. The
## victim gone ends a cast still held at them: it did not go off.
static func on_attack_refused(dir: CombatDirector, reason: String, _wanted: String, _event: Dictionary) -> void:
	if dir.actor == null:
		return
	if reason == "victim-gone" and dir._casts.has(dir.actor.get_instance_id()):
		dir._casts.erase(dir.actor.get_instance_id())
		dir.actor.set_casting(false)
		dir.end_ring(dir.actor, "fading")
	CombatBlows.say(dir, dir.actor, CombatFeed.attack_refusal_words(reason), CombatDirector.BYSTANDER)

## Disengage refused (CombatFeed.DISENGAGE_REFUSALS): "Not fighting" beside the player when there is no
## fight to leave. "Nobody was fighting you." shows nothing: a stub until a live stream says whether it
## refuses disengage or tells that it is done (then the player's guard would lower, as on_disengaged()).
static func on_disengage_refused(dir: CombatDirector, reason: String, _event: Dictionary) -> void:
	if dir.actor != null and reason == "not-fighting":
		CombatBlows.say(dir, dir.actor, "Not fighting", CombatDirector.BYSTANDER)

## Somebody left the fight without leaving the room (disengage): the figure lowers its guard, until
## the next word from Room.Chars about it says otherwise. Nothing is said: nobody ran.
static func on_disengaged(dir: CombatDirector, who: String, _event: Dictionary) -> void:
	var view: EntityView = dir.figure(who)
	if view != null and view != dir.actor:
		view.set_engaged(false)
		# Out of the fight, back to its own place unless Room.Chars still says it fights.
		RoomOccupantsFight.clear_engaged(dir.occupants, dir.occupants.id_of(view))

## A bash that landed: the two turn to face each other, the basher lunges (the shield charge where
## the body has it, else its swing) and the one bashed goes down. The player's own bash at a name
## that finds nobody is taken to be at the opponent, as their blows are (on_blow()).
static func on_bash(dir: CombatDirector, event: Dictionary) -> void:
	var attacker_name: String = str(event.get("actor", ""))
	var target_name: String = str(event.get("target", ""))
	var attacker: EntityView = dir.figure(attacker_name, target_name)
	var target: EntityView = dir.figure(target_name, attacker_name)
	var target_id: int = dir.figure_id_of(target_name, attacker_name)
	if attacker != null and attacker == dir.actor and (target == null or target == dir.actor) and dir.occupants != null:
		target_id = dir.targets.opponent_id()
		target = dir.occupants.view_of(target_id)
	dir.engage_hint(attacker, target, dir.figure_id_of(attacker_name, target_name))
	CombatBlows.face_off(dir, attacker, target)
	lunge(dir, attacker, "lunge", dir.figure_id_of(attacker_name, target_name))
	# A bash landing on the player jolts the view, as a hard blow does (FIX.16.4); the player's own bash
	# does not, nor one between two others.
	if (target != null and target == dir.actor) or (CombatFeed.is_you(target_name) and not CombatFeed.is_you(attacker_name)):
		dir.jolt.emit(CombatDirector.JOLT)
	floor_figure(dir, target, target_id)
	CombatBlows.say(dir, target, "Bashed!", CombatDirector.INCOMING if target == dir.actor else CombatDirector.BYSTANDER,
		FloatingText.LARGE if attacker != null and attacker == dir.actor else 1.0)

## A lunge -- the bash's charge, the backstab's thrust -- or, for a body with no clip for it, the
## figure's ordinary swing. Returns whether anything played.
static func lunge(dir: CombatDirector, view: EntityView, action: String, id: int) -> bool:
	if view == null:
		return false
	if view.actions.act(action):
		return true
	dir.swing(view, id)
	return false

## Knocks a figure over and leaves it down on the ground (the `bashed` pose), until MUME says
## otherwise: for the player, Char.Vitals -- its position changing, `bashed` going back to no, or a
## standing word once BASH_HOLD_SECONDS have gone -- "Your head stops stinging." or "You stand up.";
## for anyone else, the next word from Room.Chars about it (RoomOccupants.repose()). `id` is the
## figure's in the room, or -1.
static func floor_figure(dir: CombatDirector, view: EntityView, id: int) -> void:
	if view == null:
		return
	if view == dir.actor:
		dir.knock_down_actor()
		return
	view.actions.act("knockdown")
	view.set_pose("bashed")
	if id >= 0:
		dir.occupants.knocked_down(id)

## A bash that missed: whoever tried it lunges, loses their balance and is on the ground a moment
## later (LUNGE_FALL_SECONDS) -- the player too, "As X avoids your bash, you topple over" -- and the
## one it was aimed at dodged it.
static func on_bash_dodged(dir: CombatDirector, attacker: String, target: String, _event: Dictionary) -> void:
	var fallen: EntityView = dir.figure(attacker, target)
	var dodger: EntityView = dir.figure(target, attacker)
	var fallen_id: int = dir.figure_id_of(attacker, target)
	dir.engage_hint(fallen, dodger, fallen_id)
	CombatBlows.face_off(dir, fallen, dodger)
	if fallen != null and fallen.actions.act("lunge") and dir.is_inside_tree():
		Later.after(fallen, CombatDirector.LUNGE_FALL_SECONDS, func() -> void:
			# Unless it died, or the player did, in the meantime: the dead are not stood up to fall.
			if fallen.target() != "die" and not (fallen == dir.actor and dir._own_dead):
				floor_figure(dir, fallen, fallen_id))
	else:
		floor_figure(dir, fallen, fallen_id)
	if dodger != null and dodger != fallen:
		dodger.actions.act("dodge")
		CombatBlows.say(dir, dodger, "Dodge", CombatDirector.DEFENCE)
	CombatBlows.say(dir, fallen, "Toppled", CombatDirector.INCOMING if fallen == dir.actor else CombatDirector.BYSTANDER)

## Somebody got over a bash and takes MUME's word for how they stand again: the player, "Your head
## stops stinging.", or somebody else, "X seems to have recovered his senses." -- whom Room.Chars'
## word gets up where it is a standing one, and who otherwise stands anyway, since the line says they
## are over it (Room.Chars' own word for somebody bashed is sitting until it changes).
static func on_bash_recovered(dir: CombatDirector, who: String, _event: Dictionary) -> void:
	if CombatFeed.is_you(who) or who.is_empty():
		if dir.actor != null and dir.actor.target() == "bashed":
			dir.get_actor_up()
		return
	var id: int = dir.figure_id_of(who)
	if id < 0:
		return
	dir.occupants.repose(id)
	var view: EntityView = dir.occupants.view_of(id)
	if view != null and view.target() == "bashed":
		view.set_pose("standing")

static func on_backstab(dir: CombatDirector, event: Dictionary) -> void:
	var attacker_name: String = str(event.get("actor", ""))
	var target_name: String = str(event.get("target", ""))
	if target_name.is_empty():
		target_name = "you"
	var attacker: EntityView = dir.figure(attacker_name, target_name)
	var victim: EntityView = dir.acts.stabbed_by(attacker, target_name, dir.figure(target_name, attacker_name))
	var attacker_id: int = dir.figure_id_of(attacker_name, target_name)
	dir.acts.hold_victim(attacker, victim)
	dir.engage_hint(attacker, victim, attacker_id)
	dir.acts.on_stab(attacker, victim, attacker_id)

static func on_backstab_setup(dir: CombatDirector, phase: String, attacker: String, target: String, event: Dictionary) -> void:
	match phase:
		"attempt":
			dir.acts.on_stalk(attacker, target)
			if CombatFeed.is_you(attacker):
				return
			var view: EntityView = dir.figure(attacker, target)
			if view != null and view != dir.actor:
				CombatBlows.say(dir, view, "Sneaks", CombatDirector.INCOMING if CombatFeed.is_you(target) else CombatDirector.BYSTANDER)
		"failed":
			var detail: String = str(event.get("detail", ""))
			if detail in SkillActs.UNHURT:
				var stabber: EntityView = dir.figure(attacker, target)
				dir.acts.on_stab(stabber, dir.acts.stabbed_by(stabber, target, dir.figure(target, attacker)),
					dir.figure_id_of(attacker, target), detail)
				return
			dir.acts.on_noticed(detail)
			CombatBlows.say(dir, dir.actor, "Caught" if detail == "caught" else "Noticed", CombatDirector.INCOMING)

## A missile weapon made ready (CombatFeed.ranged_ready). A labelled stub: no body in the library has a
## clip for drawing a bow or loading a crossbow (ACTION_CLIPS; the pistol aims would read as a pistol),
## so for now the one aiming at the player turns to face them with "Aims" over them, one nocking gets
## "Nocks", the player's own load "Loaded"; the shot that follows is a blow of its own and swings.
## Weapons: a body with a bow's draw among its clips (the KayKit set) now draws it as well.
static func on_ranged_ready(dir: CombatDirector, how: String, shooter: String, target: String, _weapon: String, _event: Dictionary) -> void:
	if how == "load" or CombatFeed.is_you(shooter):
		if how == "load":
			CombatBlows.say(dir, dir.actor, "Loaded", CombatDirector.BYSTANDER)
			if dir.actor != null:
				dir.actor.weapons.act_armed("reload")
		elif dir.actor != null:
			# The player's own draw, where the body has a bow's (weapons).
			dir.actor.weapons.act_armed("aim")
		return
	var view: EntityView = dir.figure(shooter, target)
	if view == null or view == dir.actor:
		return
	# Drawn where the body has a bow's draw (weapons: EntityView.act_armed()); the words stay.
	view.weapons.act_armed("aim")
	if how == "aim":
		CombatBlows.face_off(dir, view, dir.actor)
		CombatBlows.say(dir, view, "Aims", CombatDirector.INCOMING)
	else:
		CombatBlows.say(dir, view, "Nocks", CombatDirector.BYSTANDER)

static func on_rescue(dir: CombatDirector, phase: String, rescuer: String, rescued: String, _event: Dictionary) -> void:
	match phase:
		"":
			var saver: EntityView = dir.figure(rescuer, rescued)
			var saved: EntityView = dir.figure(rescued, rescuer)
			if saved != null and saved != saver:
				saved.actions.act("dodge")
			CombatBlows.say(dir, saver, "Rescue", CombatDirector.DEFENCE)
			if dir.occupants != null:
				dir.occupants.line.rescued(dir.occupants, unit_id(dir, rescuer, rescued), unit_id(dir, rescued, rescuer))
		"failed":
			CombatBlows.say(dir, dir.actor, "Rescue failed", CombatDirector.BYSTANDER)

static func unit_id(dir: CombatDirector, name: String, other: String) -> int:
	return RoomChars.PLAYER if CombatFeed.is_you(name) else dir.figure_id_of(name, other)

## Somebody joined a fight on somebody's side. Room.Chars' tether shows whom they fight; only one who
## joins the player's own fight is named, "Assists", since `order 'assist'` makes these frequent. The
## player's own assist and a refused one show nothing.
static func on_assist(dir: CombatDirector, phase: String, helper: String, ally: String, _event: Dictionary) -> void:
	if phase != "" or CombatFeed.is_you(helper) or not CombatFeed.is_you(ally):
		return
	var view: EntityView = dir.figure(helper)
	if view != null and view != dir.actor:
		CombatBlows.say(dir, view, "Assists", CombatDirector.DEFENCE)

static func on_condition(dir: CombatDirector, event: Dictionary) -> void:
	var name: String = str(event.get("actor", ""))
	var view: EntityView = dir.figure(name)
	var state: String = str(event.get("detail", ""))
	if view == null or state.is_empty():
		return
	# Stunned, incapacitated and mortally wounded are all down on the ground, lying hurt and dazed --
	# not a stagger, and not dead.
	view.set_pose(state)
	CombatBlows.say(dir, view, state.substr(0, 1).to_upper() + state.substr(1), CombatDirector.INCOMING if view == dir.actor else CombatDirector.BYSTANDER)

## A name as MUME wrote it, for a sentence: without the stars round a player's name, capitalised.
static func spoken_name(name: String) -> String:
	var bare: String = name.strip_edges()
	while bare.begins_with("*") and bare.ends_with("*") and bare.length() > 2:
		bare = bare.substr(1, bare.length() - 2).strip_edges()
	return bare.substr(0, 1).to_upper() + bare.substr(1)

static func on_death(dir: CombatDirector, event: Dictionary) -> void:
	var name: String = str(event.get("actor", ""))
	if name.is_empty():
		var way: String = str(event.get("detail", ""))
		if not way.is_empty():
			dir.notice.emit("A death cry from the %s." % ("above" if way == "up" else "below" if way == "down" else way), "fight.death.cry")
		return
	var departed: EntityView = null
	if dir.occupants != null and not CombatFeed.is_you(name):
		departed = dir.occupants.dying_departure(name)
	var view: EntityView = departed if departed != null else dir.figure(name)
	var falls_at: float = dir.acts.falls_at(view) if view != dir.actor else 0.0
	var stabbed: bool = falls_at > CombatBlows.now_seconds(dir)
	if view != null and not stabbed:
		CombatBlows.flush(dir, [view])
		dir.fx.slain(view, CombatBlows.now_seconds(dir))
	if not stabbed:
		dir.slain.emit(event, view)
	if (CombatFeed.is_you(name) or (view != null and view == dir.actor)) and not dir._own_dead:
		dir.jolt.emit(CombatDirector.JOLT)
	if CombatFeed.is_you(name):
		dir.notice.emit("You are dead.", "fight.death.you")
	elif not stabbed:
		dir.notice.emit("%s is dead." % spoken_name(name), "fight.death.other")
	if view == null:
		return
	if not stabbed:
		CombatBlows.say(dir, view, "Dead", CombatDirector.INCOMING if view == dir.actor else CombatDirector.BYSTANDER, FloatingText.LARGE)
	if view == dir.actor:
		dir._own_dead = true
		dir._own_dead_at = CombatBlows.now_seconds(dir)
		dir._knocked_at = -1.0
		dir._casts.erase(dir.actor.get_instance_id())
		dir.actor.set_casting(false)
		dir.actor.set_hurry(false)
		dir._hurried.erase(dir.actor)
		if dir.occupants != null:
			dir.occupants.note_own_corpse()
	var id: int = dir.figure_id(name) if departed == null else -1
	if id >= 0:
		dir.occupants.mark_dead(id)
	dir.acts.end(view)
	dir.end_ring(view, "fading")
	view.marks.clear_affects()
	view.set_engaged(false)
	if stabbed:
		var falling: WeakRef = weakref(view)
		CombatBlows.later(dir, falls_at, [view], func() -> void: _fall_stabbed(dir, event, falling.get_ref()))
		return
	view.set_pose("dead")

static func _fall_stabbed(dir: CombatDirector, event: Dictionary, view: EntityView) -> void:
	if view == null:
		return
	dir.fx.slain(view, CombatBlows.now_seconds(dir))
	dir.slain.emit(event, view)
	dir.notice.emit("%s is dead." % spoken_name(str(event.get("actor", ""))), "fight.death.other")
	CombatBlows.say(dir, view, "Dead", CombatDirector.BYSTANDER, FloatingText.LARGE)
	view.set_pose("dead")

## A harmful state landed on somebody: blind, poisoned, bleeding, entangled. The figure keeps its look
## (EntityView.CONDITION_TINTS, the drips, the hold) until an affect down with the same word says it
## ended, or the figure leaves; a few words say what it was.
static func on_afflicted(dir: CombatDirector, who: String, state: String, _event: Dictionary) -> void:
	var view: EntityView = dir.figure(who)
	if view == null:
		return
	view.marks.set_affect(state, true)
	CombatBlows.say(dir, view, str(HARM_WORDS.get(state, state.capitalize())), CombatDirector.INCOMING if view == dir.actor else CombatDirector.BYSTANDER)

static func on_affect(dir: CombatDirector, who: String, effect: String, phase: String, event: Dictionary) -> void:
	var view: EntityView = dir.figure(who)
	if effect.is_empty():
		return
	if not effect in CombatFeed.HARMS and phase in ["up", "refresh", "resisted"]:
		dir.landings.tell(effect)
	var renewed: bool = phase == "refresh" and (effect == "heal" or dir.places().side_of(effect) == "good")
	if not effect in CombatFeed.HARMS and (phase == "up" or renewed):
		var strength: String = Spells.named(str(event.get("effect", ""))) if effect == "heal" else ""
		dir.play_fx(FxPlayer.affect_cue(effect), {"target": view, "target_name": who, "spell": strength})
	if view == null:
		return
	if phase != "down" and dir._casts.has(view.get_instance_id()) and Spells.aim_of(effect) == Spells.SELF:
		CombatBlows.release(dir, view, effect, who)
	var spoken: String = effect.substr(0, 1).to_upper() + effect.substr(1)
	if effect in CombatFeed.HARMS:
		view.marks.set_affect(effect, phase != "down")
		return
	match phase:
		"up", "refresh":
			if effect != "heal":
				view.marks.set_affect(effect, true)
			view.marks.pulse(affect_colour(effect))
		"down":
			view.marks.set_affect(effect, false)
			view.marks.pulse(AFFECT_FADE, EntityView.PULSE_RISE, CombatDirector.AFFECT_FADE_SECONDS)
			if dir.places().critical(effect, MessagePlaces.LOST):
				CombatBlows.say(dir, view, "%s fades" % spoken, CombatDirector.INCOMING if view == dir.actor else CombatDirector.BYSTANDER)

static func affect_colour(effect: String) -> Color:
	return AFFECT_COLOURS.get(effect, AFFECT_OTHER)

static func on_self(dir: CombatDirector, event: Dictionary) -> void:
	if dir.actor == null:
		return
	match str(event.get("phase", "")):
		"stunned":
			dir.daze_actor()
			CombatBlows.say(dir, dir.actor, "Stunned", CombatDirector.INCOMING)
		"fell":
			dir.fall_actor()
			if str(event.get("detail", "")) == "earthquake":
				dir.play_fx("self/fell", {"target": dir.actor})
			CombatBlows.say(dir, dir.actor, "Fell", CombatDirector.INCOMING)
		"sleepy":
			CombatBlows.say(dir, dir.actor, "Sleepy…", CombatDirector.BYSTANDER)
		"stood":
			dir._knocked_at = -1.0
			dir.actor.set_pose("standing")
		"remounted":
			dir.remount_actor()
