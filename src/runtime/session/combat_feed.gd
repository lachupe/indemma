class_name CombatFeed
extends Node

# The events of a fight, as MMapper reads them off MUME's text.
#
# GMCP says what state a fight is in -- Char.Vitals names the opponent and how it is doing,
# Room.Chars says who is fighting whom -- but not what happens in it. Blows, parries, flights and
# bashes come as lines of text, and MMapper recognises those once and relays each as an
# MMapper.Combat.Event, which is what this reads, so this client never has to pattern-match
# MUME's prose itself. MUME's markup also brackets each blow in <hit> or <miss>, but without the
# body part, the severity or the effect, which stay in the prose; those elements are only copied
# to the transcript's Combat tab, and nothing here reads them.
#
# Every event names people as MUME wrote them -- "you", "the one-eyed orc", "*a Man*" -- and it
# is CombatDirector's business to work out which figure in the room that is.
#
# MUME only reports what the player's settings let it: a player can switch misses off, for
# one. A quiet feed is not a quiet fight.

signal blow(event: Dictionary)
signal flee(event: Dictionary)
signal refused(event: Dictionary)
signal bash(event: Dictionary)
signal backstab(event: Dictionary)
signal condition(event: Dictionary)
signal death(event: Dictionary)
signal cast(event: Dictionary)
signal stored(phase: String, spell: String)
signal self_changed(event: Dictionary)

# The signals above keep the meaning CombatDirector was written for: `refused` is only the
# refusal of a player who is fighting, `bash` only a bash that landed, and `cast` never a
# refusal. What MMapper added since arrives on the typed signals below as well or instead, so
# the director does not stagger at a closed door, or knock down whoever dodged a bash.

## Every move MUME refused, the engaged one included (not the refusals of an attack, ATTACK_REFUSALS,
## which go out on attack_refused). `reason` is MMapper's word for why
## (fighting, exhausted, mount-exhausted, mount-refuses, thrown, resting, sitting, sleeping,
## door-closed, no-exit, climb, climb-failed, swim, swim-failed, deep-water, cannot-ride, ice,
## boat, or one this client does not know yet); `obstacle` is the door or the mount in the way,
## or empty. CombatDirector.on_move_refused() stumbles the figure -- the mount, for a mount's
## refusal -- and says refusal_words() beside the player and on the room panel's line.
signal move_refused(reason: String, obstacle: String, event: Dictionary)
signal bash_dodged(attacker: String, target: String, event: Dictionary)
## Somebody got over being bashed: the player, "Your head stops stinging.", or with `who` naming
## them somebody else, "X seems to have recovered his senses." CombatDirector.on_bash_recovered()
## gets the figure up on it.
signal bash_recovered(who: String, event: Dictionary)
signal own_cast(phase: String, spell: String, event: Dictionary)
## A cast refused before it began; `reason` is "resting", "mana", "no-target" ("What should the spell
## be cast upon?"), "no-spells" ("Try learning some spells first!") or empty.
## CombatDirector.on_cast_refused() says why beside the player.
signal cast_refused(reason: String, event: Dictionary)
## The player died ("You are dead! Sorry..."). It goes out on `death` as well, which is what
## CombatDirector lays the figure dead on; the relocation to the death hall follows as a
## Map.Position, and the figure takes its pose from Char.Vitals again there.
signal you_died(event: Dictionary)
## Somebody's condition, `state` incapacitated, mortally wounded or stunned, the player's own
## included. It goes out on `condition` as well, which CombatDirector puts the figure down on:
## lying hurt and dazed, EntityView's `down` pose.
signal condition_changed(who: String, state: String, event: Dictionary)
## A harmful state landing on somebody, `state` one of HARMS (blind, poisoned, bleeding, entangled);
## `who` is "you" where the line names nobody. Its end, where MUME tells it, is an `affect` down with
## the same word. Not sent on `condition`, which puts a figure down on the ground.
## CombatDirector.on_afflicted() tints the figure (or drips, or holds it still) until then.
signal afflicted(who: String, state: String, event: Dictionary)
## An attack (kill, hit) MUME refused, `reason` one of ATTACK_REFUSALS: nobody by that name
## (no-target, with `wanted` the name typed where MUME repeats it), no line of sight, no fighting
## space, already fighting, cannot reach through the melee, or the victim gone (victim-gone, which
## also ends a spell aimed at them). Also what a fight rules out (while-fighting: "You can't do
## that while fighting."; already-standing: "stand" typed in a fight) and a loaded crossbow loaded
## again (already-loaded, `wanted` the weapon). None is a move, so none reaches move_refused or the
## stumble.
## CombatDirector.on_attack_refused() says a few words beside the player.
signal attack_refused(reason: String, wanted: String, event: Dictionary)
## Disengage refused, `reason` one of DISENGAGE_REFUSALS: not in a fight ("You are not fighting.",
## not-fighting) or nobody fighting the player ("Nobody was fighting you.", nobody-fighting-you,
## which may yet prove to be disengage done rather than refused: unverified). Not a move either.
## CombatDirector.on_disengage_refused().
signal disengage_refused(reason: String, event: Dictionary)
## A missile weapon made ready, MMapper's `blow` `attempt` with `verb` shoot and `how` its detail:
## aim ("A dark orkish archer is aiming a vicious bow at you.", `target` you), nock ("X nocks a
## missile in an orkish shortbow.", no target) or load ("You load a bolt into your crossbow.",
## `shooter` you); `weapon` is the bow or crossbow as MUME named it. Not sent on `blow`, which would
## swing at nobody; the shot itself is an ordinary blow. CombatDirector.on_ranged_ready().
signal ranged_ready(how: String, shooter: String, target: String, weapon: String, event: Dictionary)
## Somebody left the fight without leaving the room, disengage's "X seems to avoid the fight."
## (MMapper's `flee` phase `disengaged`). Not sent on `flee`: nobody ran. CombatDirector.on_disengaged()
## lowers the figure's guard until Room.Chars says otherwise.
signal disengaged(who: String, event: Dictionary)
## A backstab being set up (`phase` attempt: "You begin to move silently to the back of your
## victim...", "X tries to sneak behind you!", "X tries to sneak behind Y..."), noticed (failed,
## `event.detail` sensed or caught) or refused before it began (refused, `event.detail` fighting,
## no-target or weapon). A backstab that landed goes out on `backstab` as before.
signal backstab_setup(phase: String, attacker: String, target: String, event: Dictionary)
## A rescue: `rescuer` took the fight off `rescued` (`phase` empty), the player's rescue failed
## (failed), or the command was refused (refused, `event.detail` no-target or not-fighting).
## CombatDirector.on_rescue().
signal rescue(phase: String, rescuer: String, rescued: String, event: Dictionary)
## Somebody joined a fight on somebody's side, `ally` the one whose fight it is ("you" for "X joins
## your fight."), or the player's assist was refused (refused). CombatDirector.on_assist(); the tether
## from Room.Chars follows anyway.
signal assist(phase: String, helper: String, ally: String, event: Dictionary)
signal skill(phase: String, who: String, skill_name: String, event: Dictionary)
signal special(detail: String, actor: String, target: String, direction: String, event: Dictionary)
signal ride(detail: String, actor: String, mount: String, event: Dictionary)
## A lasting effect on somebody taking hold (`phase` up; a heal landing too), wearing off (down) or
## being renewed (refresh): `effect` is MMapper's word, one of AFFECTS, or one of HARMS ending.
## `who` is the one it is on, "you" where the line names nobody. MUME gives no durations and tells
## only changes, so what is up is a best guess (CombatDirector.on_affect() keeps it on the figure).
signal affect(who: String, effect: String, phase: String, event: Dictionary)

## The lasting effects MMapper names in an `affect` event's detail (spec, MMapper.Combat.Event).
const AFFECTS: PackedStringArray = ["armour", "shield", "sanctuary", "bless", "strength",
	"breath of briskness", "shroud", "sense life", "heal", "charm"]
## The harmful states a `condition` event can land, whose end comes as an `affect` down.
const HARMS: PackedStringArray = ["blind", "poisoned", "bleeding", "entangled"]
## The reasons of a `refused` event that refuse an attack, not a move (spec, MMapper.Combat.Event).
const ATTACK_REFUSALS: PackedStringArray = ["no-target", "no-line-of-sight", "no-space",
	"already-fighting", "melee", "victim-gone", "while-fighting", "already-standing", "already-loaded"]
## The reasons of a `refused` event that refuse disengage.
const DISENGAGE_REFUSALS: PackedStringArray = ["not-fighting", "nobody-fighting-you"]
const RIDES: PackedStringArray = ["mount", "dismount", "unseated"]
const SPECIALS: PackedStringArray = ["web-start", "web", "wind", "shriek", "roar", "howl", "far-howl", "whip", "tail"]
## The `detail` of a `blow` `attempt` that readies a missile weapon rather than swinging.
const RANGED_READY: PackedStringArray = ["aim", "nock", "load"]
const SUN: String = "sun"
const SUN_STUB_UNTIL: String = "FEAT.543"

## Events of a kind, phase, outcome or reason this client does not route, counted so that a newer
## MMapper's additions show up rather than vanish. Every `match` below counts its fall-through here.
## A blow with an outcome or phase not known here, and a refusal with a reason refusal_words() has no words
## for, are counted and still sent on, since the swing and the balk are right for any of them; an
## unknown phase of a flight, a cast or the player's own state, or an unknown condition, is counted
## and not sent, since what it would do to the figure is not known. An affect of an unknown phase is
## counted and not sent; one of an unknown effect is counted and still sent, since keeping it up or
## down is right for any.
var unrouted: int = 0

func listen(link: MumeLink) -> void:
	PackageRouter.of(link).on(Protocol.MMAPPER_COMBAT_EVENT, receive)

var thrown: bool = false

const DEATH_CRY: String = "death cry"

var _cried: String = ""

func receive(_package: String, payload: Variant) -> void:
	if not payload is Dictionary:
		return
	var event: Dictionary = payload
	var phase: String = str(event.get("phase", ""))
	var actor: String = str(event.get("actor", ""))
	var cried: String = _cried
	_cried = ""
	match str(event.get("kind", "")):
		Protocol.COMBAT_KIND_BLOW:
			if phase == "attempt" and str(event.get("detail", "")) in RANGED_READY:
				ranged_ready.emit(str(event.get("detail", "")), actor, str(event.get("target", "")),
					str(event.get("effect", "")), event)
				return
			match str(event.get("outcome", "")):
				"hit", "parry", "dodge", "miss":
					match phase:
						"", "attempt": pass
						_: unrouted += 1
				_: unrouted += 1
			blow.emit(event)
		Protocol.COMBAT_KIND_FLEE:
			match phase:
				"attempt", "failed", "escaped": flee.emit(event)
				"disengaged": disengaged.emit(actor, event)
				_: unrouted += 1
		Protocol.COMBAT_KIND_REFUSED:
			var reason: String = str(event.get("detail", ""))
			if reason in ATTACK_REFUSALS:
				attack_refused.emit(reason, str(event.get("target", "")), event)
				return
			if reason in DISENGAGE_REFUSALS:
				disengage_refused.emit(reason, event)
				return
			if not reason.is_empty() and refusal_words(reason).is_empty():
				unrouted += 1
			if reason == "thrown":
				thrown = true
			move_refused.emit(reason, str(event.get("target", "")), event)
			# Before MMapper gave reasons, every refusal was the engaged one.
			if reason.is_empty() or reason == "fighting":
				refused.emit(event)
		Protocol.COMBAT_KIND_BASH:
			match phase:
				"":
					bash.emit(event)
					if str(event.get("detail", "")) == "tail":
						special.emit("tail", actor, str(event.get("target", "")), "", event)
				"dodged": bash_dodged.emit(actor, str(event.get("target", "")), event)
				"recovered": bash_recovered.emit(str(event.get("target", "")), event)
				_: unrouted += 1
		Protocol.COMBAT_KIND_BACKSTAB:
			match phase:
				"": backstab.emit(event)
				"attempt", "failed", "refused":
					backstab_setup.emit(phase, actor, str(event.get("target", "")), event)
				_: unrouted += 1
		Protocol.COMBAT_KIND_RESCUE:
			match phase:
				"", "failed", "refused": rescue.emit(phase, actor, str(event.get("target", "")), event)
				_: unrouted += 1
		Protocol.COMBAT_KIND_ASSIST:
			match phase:
				"", "refused": assist.emit(phase, actor, str(event.get("target", "")), event)
				_: unrouted += 1
		Protocol.COMBAT_KIND_CONDITION:
			match str(event.get("detail", "")):
				"incapacitated", "mortally wounded", "stunned", "dying":
					condition.emit(event)
					condition_changed.emit(actor, str(event.get("detail", "")), event)
				"blind", "poisoned", "bleeding", "entangled":
					afflicted.emit(actor if not actor.is_empty() else "you", str(event.get("detail", "")), event)
				_: unrouted += 1
		Protocol.COMBAT_KIND_EXPERIENCE:
			return
		Protocol.COMBAT_KIND_DEATH:
			if TypedRead.text(event, "text").contains(DEATH_CRY):
				_cried = actor.to_lower()
			elif not cried.is_empty() and actor.to_lower() == cried:
				return
			death.emit(event)
			if is_you(actor):
				you_died.emit(event)
		Protocol.COMBAT_KIND_STORED:
			if is_you(actor) and phase in ["up", "down", "broken"]:
				stored.emit(phase, TypedRead.text(event, "detail"))
		Protocol.COMBAT_KIND_CAST:
			match phase:
				"refused":
					cast_refused.emit(str(event.get("detail", "")), event)
					return
				# `step` is one turn of MUME's spinner while the player's own action runs, about
				# every quarter second (MMapper f6f0415b on), which moves the delayed-action ring on
				# one notch (CombatDirector.step_ring(), CastRing.step()); it is never replayed.
				"started", "done", "broken", "step": pass
				_:
					unrouted += 1
					return
			cast.emit(event)
			if is_you(actor):
				own_cast.emit(phase, str(event.get("detail", "")) if phase in ["started", "done"] else "", event)
		Protocol.COMBAT_KIND_SELF:
			match phase:
				"stunned", "sleepy", "stood", "fell", "remounted": self_changed.emit(event)
				_: unrouted += 1
		Protocol.COMBAT_KIND_AFFECT:
			var effect: String = str(event.get("detail", ""))
			match phase:
				"up", "down", "refresh":
					if not effect in AFFECTS and not effect in HARMS:
						unrouted += 1
					affect.emit(actor if not actor.is_empty() else "you", effect, phase, event)
				_: unrouted += 1
		Protocol.COMBAT_KIND_SKILL:
			match phase:
				"started", "step", "done", "broken":
					if not actor.is_empty():
						skill.emit(phase, actor, str(event.get("detail", "")), event)
				_: unrouted += 1
		Protocol.COMBAT_KIND_RIDE:
			var how: String = str(event.get("detail", ""))
			if is_you(actor):
				if how == "dismount" and thrown:
					how = "unseated"
				thrown = false
			if how in RIDES:
				ride.emit(how, actor, str(event.get("target", "")), event)
			else:
				unrouted += 1
		Protocol.COMBAT_KIND_SPECIAL:
			var detail: String = str(event.get("detail", ""))
			if detail in SPECIALS:
				special.emit(detail, actor, str(event.get("target", "")), str(event.get("direction", "")), event)
			else:
				unrouted += 1
		_: unrouted += 1

## A few restrained words for a refused attack, by MMapper's reason; empty where nothing should
## show (a second kill, or "stand", typed in a fight) or the reason is not one of ATTACK_REFUSALS.
static func attack_refusal_words(reason: String) -> String:
	match reason:
		"no-target": return "No one there"
		"no-line-of-sight": return "No line of sight"
		"no-space": return "No room to reach"
		"melee": return "Cannot reach"
		"victim-gone": return "Target gone"
		"while-fighting": return "Not while fighting"
		"already-loaded": return "Already loaded"
	return ""

## A few restrained words for a refused move, by MMapper's reason, for whatever shows them
## (floating words beside the player, a transcript notice). Empty for a reason this client
## has no words for.
static func refusal_words(reason: String) -> String:
	match reason:
		"fighting": return "Engaged!"
		"exhausted": return "Too tired"
		"mount-exhausted": return "Mount too tired"
		"mount-refuses": return "Mount refuses"
		"thrown": return "Thrown"
		"resting": return "Resting"
		"sitting": return "Get up first"
		"sleeping": return "Asleep"
		"door-closed": return "Closed"
		"no-exit": return "No way there"
		"climb": return "Climb needed"
		"climb-failed": return "Fell"
		"swim": return "Swim needed"
		"swim-failed": return "Could not swim"
		"deep-water": return "Deep water"
		"cannot-ride": return "Cannot ride there"
		"ice": return "Ice holds"
		"boat": return "Boat cannot go"
	return ""

static func refusal_notice(reason: String, obstacle: String = "") -> String:
	match reason:
		"fighting": return "Engaged — flee to leave"
		"exhausted": return "Too tired to move"
		"mount-exhausted": return "Mount is too tired"
		"mount-refuses": return "Mount refuses to move"
		"thrown": return "Thrown from mount!"
		"resting": return "Stand up first (resting)"
		"sitting": return "Stand up first"
		"sleeping": return "Wake up first"
		"door-closed":
			var named: String = obstacle.strip_edges()
			return "The %s is closed" % named if not named.is_empty() else "The way is closed"
		"no-exit": return "No way there"
		"climb": return "You need to climb"
		"climb-failed": return "Failed to climb"
		"swim": return "You need to swim"
		"swim-failed": return "Failed to swim"
		"deep-water": return "Water is too deep"
		"cannot-ride": return "Can't ride there"
		"ice": return "Ice won't break"
		"boat": return "Boat can't enter"
	return ""

static func strained(event: Dictionary) -> bool:
	return str(event.get("quality", "")) == SUN

static func is_you(name: String) -> bool:
	return name.to_lower() == "you"
