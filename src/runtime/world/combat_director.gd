class_name CombatDirector
extends Node3D

# Turns the events of a fight into what the figures do.
#
# Each blow MMapper reports becomes one exchange: the attacker swings, the defender reacts --
# hit in the head or the body, parries, dodges -- and a few words float beside the defender for
# half a second. Blows are driven one at a time, not in rounds, because MUME has none: each
# combatant swings on its own clock, and in the logs a player's own blows come about four
# seconds apart while incoming ones bunch, several in the same packet. EntityView queues the
# reactions so bunched hits play one after another instead of on top of each other.
#
# "Engaged" is shown as a tether on the floor from the player to their opponent, with the
# player's figure on guard. Only the target and the selection wear a full ring. Fleeing,
# failing to flee, and moves MUME refused because of the fight each get their own reaction.
#
# The fight's state comes from GMCP -- Char.Vitals for the player's opponent, Room.Chars for
# who is fighting whom -- because the prompt's fields are the player's to switch off. Only its
# events come from the text, through MMapper.
#
# MUME's basic states are shown on the figures as EntityView's poses: sleeping lying down, resting
# sitting on the ground, stunned, incapacitated and mortally wounded down on the ground (not a
# stagger), bashed knocked over and held on the ground until MUME gets the figure up, riding in the
# saddle, casting held until the spell goes off, is broken or refused, and running away sprinting.
# The player's own come from Char.Vitals -- its position and, where MUME sends them, its bashed,
# waiting and ride flags -- and from the text's events about "you"; everyone else's from Room.Chars.

## Something the player should be told about, in a sentence -- for the transcript.
signal notice(text: String, kind: String)
## A step MUME refused, in a few words for the room panel's line under the exits: "Too tired",
## "Closed", "Engaged!". The explorer's fight hooks show it there (fight_hooks.gd).
signal step_refused(words: String)
## The ground shakes: an earthquake here (`strength` QUAKE), or felt from nearby (QUAKE_FAR). The
## combat camera shakes the view by it (CombatCamera.shake()).
signal quake(strength: float)
## A hard blow landed on the player's character or was dealt by it (hard_blow()), a bash knocked the
## player down (on_bash()), or the player died (on_death()): the combat camera gives the view a slight,
## short jolt (CombatCamera.jolt()), well under an earthquake's shake.
signal jolt(strength: float)
signal slain(event: Dictionary, fallen: EntityView)
signal blow_swung(event: Dictionary, attacker: EntityView, defender: EntityView, lands: float, catching_up: bool)
signal blow_timed(event: Dictionary, attacker: EntityView, defender: EntityView, wait: float, catching_up: bool)
signal blow_contact(event: Dictionary, attacker: EntityView, defender: EntityView, catching_up: bool)

const INCOMING := Color(0.97, 0.47, 0.41)
const OUTGOING := Color(0.98, 0.86, 0.55)
const BYSTANDER := Color(0.82, 0.82, 0.78)
const DEFENCE := Color(0.72, 0.87, 0.98)
## A blow by one of the player's group, a follower included, and a blow on one (TODO 12.3; blow_colour()): the
## green of the ring their figures stand in (EntityView.BOND_COLOURS), and the red of a blow on the player gone
## two fifths of the way to the bystanders' grey -- the red family is "one of ours is hurt", gold and green "one of
## ours hurts". The player's own keep INCOMING and OUTGOING.
const FRIEND_DEALS := Color(0.56, 0.84, 0.62)
const FRIEND_TAKES := Color(0.91, 0.61, 0.56)
## How often who of the room is the group's, and who of them is close to death, is read again (mark_group()).
const MARK_EVERY: float = 0.2
const TETHER_COLOUR := Color(0.88, 0.36, 0.30, 0.85)
## Who fights whom, drawn (TODO 12.8, 8.6; sync_pairs()): the kinds of a pair's tether, with the colour and the
## width of each. One fighting the player has the warm tether of the player's own opponent; the player's target to
## its own opponent, where that is not the player, a thinner amber one; every other pair in the room a faint pale
## one. They come and go in PAIR_FADE seconds.
const PAIR_YOU: String = "you"
const PAIR_TARGET: String = "target"
const PAIR_OTHER: String = "other"
const PAIR_COLOURS: Dictionary[String, Color] = {
	PAIR_YOU: TETHER_COLOUR,
	PAIR_TARGET: Color(0.98, 0.66, 0.30, 0.78),
	PAIR_OTHER: Color(0.90, 0.74, 0.50, 0.48),
}
## A pale tether at 0.03 was lost on pale stone (the off-screen stills of 2026-10-01): ochre, and a little wider.
const PAIR_WIDTHS: Dictionary[String, float] = {PAIR_YOU: 0.06, PAIR_TARGET: 0.05, PAIR_OTHER: 0.04}
const PAIR_FADE: float = 0.25
const PAIR_LIFT: float = 0.05

## One pair's tether: `a` a Room.Chars id, `b` another or RoomChars.PLAYER; how far it has faded in (0 to 1), and
## whether it is on its way out.
class PairTether extends RefCounted:
	var key: String = ""
	var a: int = -1
	var b: int = -1
	var kind: String = ""
	var width: float = 0.03
	var shown: float = 0.0
	var leaving: bool = false
	var mesh: MeshInstance3D
## How long the player's figure stays down after the text knocked it over, before a Char.Vitals
## message still calling it standing or fighting gets it up. MUME's position word can lag the bash
## line or never change at all, and "Your head stops stinging." does not always come; without this
## the figure could lie there until the player next sat or slept.
const BASH_HOLD_SECONDS: float = 4.0
## The escape run: after a flight gets the player out, their steps sprint for this long, or until
## the first step has been walked, whichever is first.
const HURRY_SECONDS: float = 3.0
## How long the player lies dazed after "You are stunned..." before getting up on their own, when
## Char.Vitals does not say stunned itself: MUME says nothing more about it.
const STUN_SECONDS: float = 2.5
## After the player's death, the figure lies dead until the relocation to the death hall; if that
## never comes (a death hall missing from the map), Char.Vitals takes over again after this.
const DEATH_HOLD_SECONDS: float = 30.0
## Where the words about the player go while the camera looks out of the player's own eyes: this
## far ahead of the eyes and this far above where they look, in room units, which puts them just
## over the crosshair and clear of it. Over the figure's head they would be above the camera, out of
## sight; below where the player looks, as they were, the bottom window hid them once it was
## dragged up or opened.
const EYE_WORDS_AHEAD: float = 4.0
const EYE_WORDS_ABOVE: float = 0.35
## The attack spells a blow's `detail` can name. A blow that is one of these is a spell released
## (`cast_release` on the caster), not a swing. MMapper names every one of these but "color spray"
## and "dark powers" since 2026-09-29 (spec, MMapper.Combat.Event); a spell line with no caster --
## "Some debris falls on you from above." -- makes only its target react, and the earthquake's lines
## with no target shake the room (on_earthquake()).
const SPELLS: PackedStringArray = ["magic missile", "fireball", "burning hands", "lightning bolt",
	"chill touch", "shocking grasp", "colour spray", "color spray", "earthquake", "harm",
	"dispel evil", "smother", "dark powers", "call lightning", "black breath"]
## How hard the view shakes for an earthquake in the room, and for one only felt from nearby ("The
## earth trembles and shivers."): see the quake signal.
const QUAKE: float = 1.0
const QUAKE_FAR: float = 0.3
## How hard a hard blow on or by the player, a bash landing on the player or the player's death jolts
## the view: slight, and CombatCamera makes it short. The three are one strength: the user asked for
## slight, and a death is told by the figure falling and the words, not by a harder shake.
const JOLT: float = 0.3
const AFFECT_FADE_SECONDS: float = 0.9
const BACKFIRE_WASH := Color(0.36, 0.22, 0.48, 0.35)
const LUNGE_STAGGER_SECONDS: float = 0.4
## How long the player lies after falling off a climb, before getting up again on their own: MUME
## says nothing more about it, and the position word does not change.
const CLIMB_FALL_SECONDS: float = 1.6

## The player's target (TargetState): the pick (`selected`, `own_pick`, `lost`, `pick_clock` are its fields only), the opponent, and
## what the target is read from: the fields below of the same names are copied to it by their setters (the HUD takes this and not
## the director).
var targets: TargetState = TargetState.new()
var feed: CombatFeed:
	set(value):
		feed = value
		targets.feed = value
var vitals: CharVitals:
	set(value):
		vitals = value
		targets.vitals = value
var chars: RoomChars:
	set(value):
		chars = value
		targets.chars = value
var occupants: RoomOccupants:
	set(value):
		occupants = value
		targets.occupants = value
		if value != null:
			value.targets = targets
			value.line.sides = whose_side
var actor: EntityView:
	set(value):
		actor = value
		targets.actor = value
## The sky's light, whose lightning flash a call lightning uses (call_lightning()). Looked for among this node's
## siblings when not given: the explorer adds both under itself.
var lighting: MapLighting = null
## Who is a friend and whom not to anger (FriendRules); null for nobody. Tab lands on both (2026-10-03).
var friends: FriendRules:
	set(value):
		if friends != null and friends.changed.is_connected(forget_sides):
			friends.changed.disconnect(forget_sides)
		friends = value
		targets.friends = value
		if friends != null:
			friends.changed.connect(forget_sides)
		forget_sides()
## Room.Chars id -> the label last written on its figure's nameplate.
var _plates: Dictionary[int, String] = {}
var _plates_stale: bool = true
## What the crowd and Room.Chars call back about who left or went (CombatGroup.bind_group()); each kept as one callable, so
## that binding the group again does not connect it twice.
var departed_link: Callable = func(named: String, direction: String, ran: bool) -> void: CombatGroup.on_departed(self, named, direction, ran)
var removed_link: Callable = func(id: int, mob: Dictionary) -> void: CombatGroup.on_occupant_removed(self, id, mob)
## The player's group (bind_group(); TODO 12.3): whose blow a blow is, who of the room is close to death, where a
## member went. Null for none: every blow between others is then a bystander's.
var group: GroupState:
	set(value):
		group = value
		targets.group = value
		forget_sides()
## Room.Chars id -> the group's id (GroupState.figures()) of each figure known to be the player's own, as of the
## last mark_group(): a figure taken out of the room is looked up here.
var _own: Dictionary[int, int] = {}
var _marked_at: float = -1.0
var _shelled_at: float = -1.0
## The group's id -> {"at": seconds, "fought": whether it was in a fight, "name": as lines call it} of those whose
## figure has just left the room.
var _gone: Dictionary[int, Dictionary] = {}
## A figure's instance id -> when it was last washed in a friend's tint.
var _washed: Dictionary[int, float] = {}
## The way out -> the arrow lying at it, and until when (the group's clock).
var _ways: Dictionary[String, MeshInstance3D] = {}
var _way_until: Dictionary[String, float] = {}

var _tether := MeshInstance3D.new()
## The pairs' tethers (sync_pairs()), those fading out among them; the strip they share; and whether Room.Chars,
## the pick or the opponent changed since they were last read.
var _pairs: Array[PairTether] = []
var _pair_strip := BoxMesh.new()
var _pairs_stale: bool = true
var _stacks: Dictionary = {}
var _casts: Dictionary = {}
## The delayed-action ring over each caster (CastRing), by the figure's instance id: one per caster,
## from the start of the action until it goes off, is broken or is given up on. A ring whose ending
## is playing is out of here already and frees itself.
var _rings: Dictionary = {}
var _released: Dictionary = {}
var landings := SpellLandings.new()
## MUME's word for the player's position as last applied to their figure: see on_vitals().
var _actor_position: String = ""
var _faced_opponent: int = -1
## When the text last knocked the player's figure down, in seconds on the ticks clock, or -1.
var _knocked_at: float = -1.0
## Char.Vitals' yes-or-no flags as last seen (CharVitals.flag): 1, 0, or -1 for not said.
var _vitals_bashed: int = -1
var _vitals_waiting: int = -1
## True from the player's death until the relocation that follows it: see body_moved().
var _own_dead: bool = false
var _own_dead_at: float = 0.0
## Figures sprinting away, and until when; see HURRY_SECONDS. `_hurry_stepped` is set once a step
## has been walked since.
var _hurried: Array[EntityView] = []
var _hurry_until: float = 0.0
var _hurry_stepped: bool = false
## What of the blows waits for its moment (later()): {"at", "views", "run"}, soonest first.
var _pending: Array[Dictionary] = []
var catching_up: bool = false
## Until when each figure (by instance id) is held by a blow it is in, either side of it; by one it swings;
## and when its last answer to a blow plays (blow_start(), strike()).
var _busy: Dictionary = {}
var _striking: Dictionary = {}
var _answered: Dictionary = {}
var fx := FxPlayer.new()
var acts := SkillActs.new(self)
var voices := CasterVoice.new()
var _strained: bool = false
var clock: Callable = func() -> float: return Time.get_ticks_msec() / 1000.0

func _init() -> void:
	targets.picked.connect(func(old: int, id: int) -> void: draw_later(on_picked.bind(old, id)))
	targets.shown_changed.connect(func(old: int, id: int) -> void: draw_later(on_shown.bind(old, id)))
	targets.player_words = state_words
	var strip := ShapeLibrary.make_box(Vector3(0.06, 0.012, 1.0))
	_tether.mesh = strip
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = TETHER_COLOUR
	_tether.material_override = material
	DrawReach.none(_tether)
	_tether.visible = false
	add_child(_tether)
	_pair_strip.size = Vector3(1.0, 0.012, 1.0)
	add_child(fx)

func bind(source: CombatFeed, state: CharVitals, room: RoomChars, crowd: RoomOccupants,
		player: EntityView) -> void:
	feed = source
	vitals = state
	chars = room
	occupants = crowd
	actor = player
	fx.player = actor
	voices.player = actor
	voices.vitals = state
	voices.chars = room
	voices.occupants = crowd
	feed.blow.connect(func(event: Dictionary) -> void: CombatBlows.on_blow(self, event))
	feed.flee.connect(func(event: Dictionary) -> void: CombatStates.on_flee(self, event))
	feed.refused.connect(func(_event: Dictionary) -> void: CombatStates.on_refused(self, _event))
	feed.bash.connect(func(event: Dictionary) -> void: CombatStates.on_bash(self, event))
	feed.backstab.connect(func(event: Dictionary) -> void: CombatStates.on_backstab(self, event))
	feed.condition.connect(func(event: Dictionary) -> void: CombatStates.on_condition(self, event))
	feed.death.connect(func(event: Dictionary) -> void: CombatStates.on_death(self, event))
	feed.cast.connect(on_cast)
	feed.self_changed.connect(func(event: Dictionary) -> void: CombatStates.on_self(self, event))
	feed.move_refused.connect(func(reason: String, obstacle: String, _event: Dictionary) -> void: CombatStates.on_move_refused(self, reason, obstacle, _event))
	feed.bash_dodged.connect(func(attacker: String, target: String, _event: Dictionary) -> void: CombatStates.on_bash_dodged(self, attacker, target, _event))
	feed.bash_recovered.connect(func(who: String, _event: Dictionary) -> void: CombatStates.on_bash_recovered(self, who, _event))
	feed.cast_refused.connect(on_cast_refused)
	feed.afflicted.connect(func(who: String, afflicted: String, _event: Dictionary) -> void: CombatStates.on_afflicted(self, who, afflicted, _event))
	feed.affect.connect(func(who: String, effect: String, phase: String, _event: Dictionary) -> void: CombatStates.on_affect(self, who, effect, phase, _event))
	feed.attack_refused.connect(func(reason: String, _wanted: String, _event: Dictionary) -> void: CombatStates.on_attack_refused(self, reason, _wanted, _event))
	feed.disengaged.connect(func(who: String, _event: Dictionary) -> void: CombatStates.on_disengaged(self, who, _event))
	feed.backstab_setup.connect(func(phase: String, attacker: String, target: String, event: Dictionary) -> void: CombatStates.on_backstab_setup(self, phase, attacker, target, event))
	feed.skill.connect(func(phase: String, who: String, skill_name: String, event: Dictionary) -> void: acts.on_skill(phase, who, skill_name, event))
	feed.rescue.connect(func(phase: String, rescuer: String, rescued: String, _event: Dictionary) -> void: CombatStates.on_rescue(self, phase, rescuer, rescued, _event))
	feed.assist.connect(func(phase: String, helper: String, ally: String, _event: Dictionary) -> void: CombatStates.on_assist(self, phase, helper, ally, _event))
	feed.disengage_refused.connect(func(reason: String, _event: Dictionary) -> void: CombatStates.on_disengage_refused(self, reason, _event))
	feed.ranged_ready.connect(func(how: String, shooter: String, target: String, _weapon: String, _event: Dictionary) -> void: CombatStates.on_ranged_ready(self, how, shooter, target, _weapon, _event))
	if occupants != null:
		occupants.player = actor
		feed.flee.connect(func(event: Dictionary) -> void: RoomOccupantsHints.flee_seen(occupants, event))
	if vitals != null:
		vitals.vitals_changed.connect(on_vitals)
		vitals.vitals_changed.connect(func() -> void: _pairs_stale = true)
	watch_pick()
	if chars != null:
		chars.late_added.connect(func(_id: int, _mob: Dictionary) -> void: _pairs_stale = true)
		chars.late_updated.connect(func(_id: int, _mob: Dictionary, changed: PackedStringArray) -> void:
			if "fighting" in changed or "name" in changed:
				_pairs_stale = true)

func watch_pick() -> void:
	if vitals != null and not vitals.vitals_changed.is_connected(pick_opponent):
		vitals.vitals_changed.connect(pick_opponent)
	if chars == null or chars.occupants_reset.is_connected(on_room_reset):
		return
	chars.occupants_reset.connect(on_room_reset)
	chars.late_reset.connect(on_room_drawn)
	if occupants != null:
		occupants.figure_drawn.connect(on_figure_drawn)
	chars.late_removed.connect(func(_id: int, _mob: Dictionary) -> void: _pairs_stale = true)
	chars.occupant_removed.connect(func(id: int, _mob: Dictionary) -> void:
		if id == targets.selected:
			targets.drop_pick()
		targets.track_aim())
	chars.late_added.connect(func(_id: int, _mob: Dictionary) -> void: _plates_stale = true)
	chars.occupant_added.connect(func(_id: int, _mob: Dictionary) -> void: targets.track_aim())
	chars.late_updated.connect(func(id: int, _mob: Dictionary, changed: PackedStringArray) -> void:
		if "name" in changed:
			_plates.erase(id)
		if "labels" in changed or "name" in changed:
			_plates_stale = true)
	chars.occupant_updated.connect(func(_id: int, _mob: Dictionary, changed: PackedStringArray) -> void:
		if "labels" in changed or "name" in changed:
			targets.track_aim())

func whose_side(id: int) -> FriendRules.Whose:
	return friends.whose(chars, group, id) if friends != null and chars != null else FriendRules.Whose.NOBODYS

func forget_sides() -> void:
	if occupants != null:
		occupants.line.forget_sides()

func draw_later(work: Callable) -> void:
	if occupants != null:
		occupants.later(LateWork.PICKED, work)
	else:
		work.call()

func on_picked(old: int, id: int) -> void:
	var was: EntityView = occupants.view_of(old) if occupants != null else null
	if was != null:
		was.marks.set_targeted(false)
	_pairs_stale = true
	if occupants != null:
		RoomOccupantsDrawn.settle(occupants)
	var fresh: EntityView = living_view(id)
	if fresh != null:
		fresh.marks.set_targeted(true)

func on_shown(old: int, id: int) -> void:
	var was: EntityView = occupants.view_of(old) if occupants != null else null
	if was != null:
		was.marks.set_chosen(false)
	var fresh: EntityView = living_view(id)
	if fresh != null:
		fresh.marks.set_chosen(true)

func living_view(id: int) -> EntityView:
	return occupants.view_of(id) if occupants != null and not occupants.is_dead(id) else null

func on_figure_drawn(id: int) -> void:
	_pairs_stale = true
	_plates.erase(id)
	_plates_stale = true
	if id == targets.selected and living_view(id) != null:
		living_view(id).marks.set_targeted(true)
	if id == targets.shown and living_view(id) != null:
		living_view(id).marks.set_chosen(true)
	face_engaged()

func on_room_reset() -> void:
	if targets.selected >= 0 and not chars.occupants.has(targets.selected):
		targets.drop_pick()
		if vitals == null or not vitals.engaged():
			targets.lost = false
	targets.track_aim()

func on_room_drawn() -> void:
	_pairs_stale = true
	_plates.clear()
	_plates_stale = true
	_faced_opponent = -1
	var view: EntityView = living_view(targets.selected) if targets.selected >= 0 else null
	if view != null:
		view.marks.set_targeted(true)
	if occupants != null:
		on_shown(-1, targets.shown_id())

func pick_opponent() -> void:
	if occupants != null:
		occupants.later(LateWork.DRAWN, RoomOccupantsDrawn.settle.bind(occupants), true)
	if targets.selected < 0 and vitals != null and vitals.engaged() and not targets.lost:
		var id: int = targets.opponent_id()
		if id >= 0:
			targets.select(id, false)
	draw_later(face_engaged)

func face_engaged() -> void:
	if vitals == null or not vitals.engaged():
		_faced_opponent = -1
		return
	var id: int = targets.opponent_id()
	if id < 0 or id == _faced_opponent:
		return
	var foe: EntityView = occupants.view_of(id) if occupants != null else null
	if foe == null or actor == null or not actor.is_inside_tree() or not foe.is_inside_tree():
		return
	_faced_opponent = id
	CombatBlows.face_off(self, actor, foe, true)

# -- The group in the fight (moved) ----------

# -- Who is who ------------------------------------------------------------------------

## The figure a name in MUME's text means. Where several creatures share a name, the one
## fighting the player is meant when the other party is the player, and one in a fight
## otherwise.
func figure(name: String, other: String = "") -> EntityView:
	if name.is_empty():
		return null
	if CombatFeed.is_you(name):
		return actor
	if occupants == null:
		return null
	var prefer: Callable = func(mob: Dictionary) -> bool: return RoomChars.fights_you(mob)
	if not CombatFeed.is_you(other):
		prefer = func(mob: Dictionary) -> bool: return RoomChars.in_combat(mob)
	return occupants.view_of(occupants.id_named(name, prefer))

func figure_id(name: String) -> int:
	if occupants == null or CombatFeed.is_you(name):
		return -1
	return occupants.id_named(name, func(mob: Dictionary) -> bool: return RoomChars.in_combat(mob))

## The room's id of the figure figure() picks for the same names, or -1 (the player included).
func figure_id_of(name: String, other: String = "") -> int:
	if name.is_empty() or occupants == null or CombatFeed.is_you(name):
		return -1
	var prefer: Callable = func(mob: Dictionary) -> bool: return RoomChars.fights_you(mob)
	if not CombatFeed.is_you(other):
		prefer = func(mob: Dictionary) -> bool: return RoomChars.in_combat(mob)
	return occupants.id_named(name, prefer)

## The ids of the room's figures `name` means, in MUME's order.
func ids_named(name: String) -> Array[int]:
	var found: Array[int] = []
	if occupants == null or chars == null:
		return found
	var wanted: String = RoomOccupants.match_name(name)
	if wanted.is_empty():
		return found
	for id: int in chars.order:
		if occupants.views.has(id) and RoomOccupants.who(occupants.mob_of(id)) == wanted:
			found.append(id)
	return found

## The attacker and the defender a blow's two names mean, resolved as a pair: [attacker, defender, the
## attacker's room id or -1]. Where look-alikes share a name, the pair Room.Chars' `fighting` links -- the
## attacker fighting the defender, by id or by name, else the defender fighting the attacker -- is meant;
## the player's own blow goes to the player's opponent among them. Failing that, figure() for each name,
## and a line whose two names find one figure is sorted out by on_blow() (lookalike_besides()).
func blow_pair(attacker_name: String, target_name: String) -> Array:
	var attacker: EntityView = figure(attacker_name, target_name)
	var defender: EntityView = figure(target_name, attacker_name)
	var attacker_id: int = figure_id_of(attacker_name, target_name)
	if occupants == null or attacker_name.is_empty() or target_name.is_empty():
		return [attacker, defender, attacker_id]
	if CombatFeed.is_you(attacker_name):
		var opponent: int = targets.opponent_id()
		if opponent >= 0 and opponent in ids_named(target_name):
			defender = occupants.view_of(opponent)
		return [attacker, defender, attacker_id]
	if CombatFeed.is_you(target_name):
		return [attacker, defender, attacker_id]
	var best: Array[int] = []
	var best_score: int = 0
	for striker: int in ids_named(attacker_name):
		for struck: int in ids_named(target_name):
			if striker == struck:
				continue
			var score: int = 2 if occupants.foe_of_is(striker, struck) else (1 if occupants.foe_of_is(struck, striker) else 0)
			if score > best_score:
				best_score = score
				best = [striker, struck]
	if best_score > 0:
		return [occupants.view_of(best[0]), occupants.view_of(best[1]), best[0]]
	return [attacker, defender, attacker_id]

func engage_hint(attacker: EntityView, defender: EntityView, attacker_id: int) -> void:
	if occupants == null or attacker == null or defender == null or attacker == defender:
		return
	if attacker == actor:
		var struck: int = occupants.id_of(defender)
		if struck >= 0:
			occupants.line.struck(occupants, struck, RoomChars.PLAYER)
			RoomOccupantsFight.hint_engaged(occupants, struck, RoomChars.PLAYER)
		return
	var striker: int = attacker_id if attacker_id >= 0 and occupants.view_of(attacker_id) == attacker \
		else occupants.id_of(attacker)
	var foe: int = RoomChars.PLAYER if defender == actor else occupants.id_of(defender)
	if striker >= 0 and foe != -1:
		occupants.line.struck(occupants, foe, striker)
		RoomOccupantsFight.hint_engaged(occupants, striker, foe)

## A swing: with a weapon where the figure holds one, with fists, claws or teeth where Room.Chars
## says it holds none (`"weapon": false`), and whichever the body has a clip for otherwise. Weapons:
## the blow's `verb` names the weapon's damage class, which picks the swing (EntityView.act_armed())
## and, for a figure whose weapon MUME never named, the weapon it is shown with (learn_class()); a
## figure whose stance nothing has said (the player before a Char.Equipment, a figure outside the
## room's list) swings as before.
## Returns whether anything plays (EntityView.act()).
func swung(event: Dictionary, attacker: EntityView, defender: EntityView, lands: float) -> void:
	blow_swung.emit(event, attacker, defender, lands, catching_up)

func timed(event: Dictionary, attacker: EntityView, defender: EntityView, wait: float) -> void:
	blow_timed.emit(event, attacker, defender, wait, catching_up)

func contacted(event: Dictionary, attacker: EntityView, defender: EntityView) -> void:
	blow_contact.emit(event, attacker, defender, catching_up)

func swing(view: EntityView, id: int, verb: String = "") -> bool:
	if view == null:
		return false
	view.weapons.learn_class(verb)
	if view.weapons.stance() != "unknown":
		return view.weapons.act_armed("swing", verb)
	var bare: bool = id >= 0 and chars != null and chars.occupants.has(id) and RoomChars.unarmed(chars.occupants[id])
	if bare:
		return view.actions.act("attack_unarmed") or view.actions.act("attack")
	return view.actions.act("attack") or view.actions.act("attack_unarmed")

# -- Blows (moved) ----------

# -- Engaged ---------------------------------------------------------------------------

func on_vitals() -> void:
	if actor == null or vitals == null:
		return
	actor.set_engaged(vitals.engaged() and not _own_dead)
	var now: float = clock.call()
	# Char.Vitals' own flags, where MUME sends them, as a second word beside the text's events:
	# `bashed` puts the figure down and, going back to no, gets it up; `waiting` going back to no
	# ends a spell the player was concentrating on.
	var bashed: int = vitals.bashed()
	if bashed != _vitals_bashed:
		var was_bashed: int = _vitals_bashed
		_vitals_bashed = bashed
		if bashed == 1 and not _own_dead and actor.target() != "bashed":
			knock_down_actor()
		elif bashed == 0 and was_bashed == 1:
			get_actor_up()
	var waiting: int = vitals.waiting()
	if waiting != _vitals_waiting:
		var was_waiting: int = _vitals_waiting
		_vitals_waiting = waiting
		var key: int = actor.get_instance_id()
		if waiting == 0 and was_waiting == 1 and _casts.has(key):
			CombatBlows.release(self, actor)
	if waiting == 1 and _casts.has(actor.get_instance_id()):
		# Still concentrating, by MUME's own word: the timeout is only for when nobody says.
		_casts[actor.get_instance_id()][1] = maxf(float(_casts[actor.get_instance_id()][1]), now + CastRing.CAST_TIMEOUT)
	# Char.Vitals says how the player stands -- sitting, resting, asleep, on the floor -- and is
	# what the figure's pose follows. It is applied when MUME's word changes, not on every message:
	# MUME sends only what changed, so the stored word can lag a line of text that already moved the
	# figure -- a bash, "You stand up." -- and re-applying it with every blow would undo that. A dead
	# player lies dead until the relocation that follows (body_moved()).
	var said: String = pose_word()
	if _own_dead:
		pass
	elif said != _actor_position:
		_actor_position = said
		_knocked_at = -1.0
		# With the link gone MUME says nothing any more, and the figure is not left down on its last word.
		actor.set_pose(said if not said.is_empty() else "standing")
	elif _knocked_at >= 0.0 and now - _knocked_at > BASH_HOLD_SECONDS and said in ["standing", "fighting", "riding"]:
		# Knocked down a while ago and MUME still calls the player up: up, then.
		_knocked_at = -1.0
		actor.set_pose(said)

## MUME's word for how the player stands, as the figure takes it: Char.Vitals' position, and
## `riding` where MUME says the player rides and the position is only standing or fighting.
func pose_word() -> String:
	if vitals == null:
		return ""
	var said: String = vitals.position().to_lower()
	if vitals.riding() == 1 and said in ["", "standing", "fighting"]:
		return "riding"
	return said

## The text says the player was knocked over: down on the ground, and held there until MUME gets
## them up (on_vitals(), on_bash_recovered(), on_self()).
## The text knocked the player down (a bash, a throw, a fall). After `hold` seconds the figure gets up on its own unless
## Char.Vitals itself says bashed, whether or not another Char.Vitals message came: MUME sends one only when something
## changes, so waiting for the next left the figure down for 15 s while the player could already walk (the user,
## 2026-12-04: "Char does not stand up after zblam. Stands up after some 15 seconds probably, while you can move much
## much earlier"). get_actor_up() takes MUME's word, so a player MUME calls sitting stays down.
func knock_down_actor(hold: float = BASH_HOLD_SECONDS) -> void:
	if actor == null:
		return
	actor.actions.act("knockdown")
	actor.set_pose("bashed")
	_knocked_at = clock.call()
	var at: float = _knocked_at
	if is_inside_tree():
		get_tree().create_timer(hold).timeout.connect(func() -> void:
			if _knocked_at == at and actor != null and is_instance_valid(actor) and actor.target() == "bashed" and _vitals_bashed != 1:
				get_actor_up())

## The player fell -- off a climb, "You fall down, hurting yourself", or thrown by the mount ("ZBLAM!") -- and gets up
## again after CLIMB_FALL_SECONDS, since MUME says nothing more about it and lets them walk at once; a word from
## Char.Vitals or a bash in between takes over as usual.
func fall_actor() -> void:
	if actor == null or _own_dead:
		return
	knock_down_actor(CLIMB_FALL_SECONDS)

## The player is stunned ("You are stunned...", a flash of light): down on the ground, dazed, and up
## again after STUN_SECONDS unless Char.Vitals itself says stunned, since MUME says nothing more; a
## word from Char.Vitals in between takes over as usual.
func daze_actor() -> void:
	if actor == null or _own_dead:
		return
	actor.set_pose("stunned")
	_knocked_at = clock.call()
	var at: float = _knocked_at
	if is_inside_tree():
		get_tree().create_timer(STUN_SECONDS).timeout.connect(func() -> void:
			if _knocked_at == at and actor != null and is_instance_valid(actor) and actor.target() == "down":
				get_actor_up())

## The bash is over: the figure takes Char.Vitals' word again, and with none, stands. A word that
## is not a rising one -- MUME still saying sitting -- leaves it on the floor (EntityView.RISING_WORDS).
## The place table (MessagePlaces.PATH), read once for this director: which moments are critical, so that words
## float beside a figure only for those (CombatStates.on_affect()).
var _places: MessagePlaces = null

func places() -> MessagePlaces:
	if _places == null:
		_places = MessagePlaces.new()
		_places.load_file(MessagePlaces.PATH)
	return _places

## The player found their mount again after a throw ("You find and remount a pony, and begin to ride again."): up
## and riding, and back in the saddle of the mount Room.Chars pairs them with (EntityView.saddle_wanted,
## RoomOccupants.seat_own(); FIX.868).
func remount_actor() -> void:
	if actor == null or _own_dead:
		return
	_knocked_at = -1.0
	actor.set_pose("riding")

func get_actor_up() -> void:
	if actor == null or _own_dead:
		return
	_knocked_at = -1.0
	var said: String = pose_word()
	_actor_position = said
	actor.set_pose(said if not said.is_empty() else "standing")

## The fight in a line, for the HUD: who the player is fighting and how it is doing, and
## whether they can walk away.
func summary() -> String:
	if vitals == null or not vitals.engaged():
		return ""
	var line: String = "Fighting %s" % vitals.opponent()
	if not vitals.opponent_condition().is_empty():
		line += " — %s" % vitals.opponent_condition()
	var on_you: int = targets.attackers()
	if on_you == 0:
		line += " · not targeted, free to leave"
	elif on_you > 1:
		line += " · %d on you" % on_you
	return line

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(delta: float) -> void:
	FrameBudget.begin(&"combat")
	process_frame_work(delta)
	FrameBudget.end()

func process_frame_work(delta: float) -> void:
	CombatBlows.run_due(self)
	targets.settle_pick()
	if _plates_stale:
		CombatTargets.sync_plates(self)
	update_tether()
	CombatTethers.update_pairs(self, delta)
	var now: float = clock.call()
	acts.step(now)
	if group != null and now - _marked_at >= MARK_EVERY:
		CombatGroup.mark_group(self)
		CombatGroup.clear_ways(self, true)
	if now - _shelled_at >= MARK_EVERY:
		_shelled_at = now
		fx.fit_shells(CombatBlows.room_figures(self), occupants.view_of(targets.selected) if occupants != null and targets.selected >= 0 else null)
	if _own_dead and now - _own_dead_at > DEATH_HOLD_SECONDS:
		revive()
	if not _hurried.is_empty() and (now > _hurry_until or _hurry_stepped):
		var still: bool = false
		for view: EntityView in _hurried:
			if is_instance_valid(view) and view.moving():
				still = true
		if not still or now > _hurry_until + HURRY_SECONDS:
			for view: EntityView in _hurried:
				if is_instance_valid(view):
					view.set_hurry(false)
			_hurried.clear()
			_hurry_stepped = false
	for key: Variant in _casts.keys():
		if now > float(_casts[key][1]):
			var gone: Variant = _casts[key][0]
			_casts.erase(key)
			if is_instance_valid(gone):
				(gone as EntityView).set_casting(false)
				end_ring(gone as EntityView, "fading")
			elif key is String:
				fx.let_go(null, false, key)
	prune_rings()

func update_tether() -> void:
	var opponent: EntityView = occupants.view_of(targets.opponent_id()) if occupants != null else null
	if opponent == null or actor == null or not actor.is_visible_in_tree():
		_tether.visible = false
		return
	var from: Vector3 = actor.global_position + Vector3(0.0, 0.05, 0.0)
	var to: Vector3 = opponent.global_position + Vector3(0.0, 0.05, 0.0)
	var length: float = from.distance_to(to)
	if length < 0.1:
		_tether.visible = false
		return
	var along: Vector3 = (to - from) / length
	var side: Vector3 = Vector3.UP.cross(along).normalized()
	if side.length() < 0.01:
		_tether.visible = false
		return
	# The strip's own axes are stretched, not the world's (Basis.scaled() scales along the world's, which made a
	# tether that ran east to west one unit long and as wide as it should have been long).
	_tether.global_transform = Transform3D(Basis(side, Vector3.UP, along * length), (from + to) * 0.5)
	_tether.visible = true

# -- Getting away (moved) ----------

# -- Delayed actions -------------------------------------------------------------------

func foe_view(view: EntityView) -> EntityView:
	if occupants == null or view == null:
		return null
	if view == actor:
		return occupants.view_of(targets.opponent_id())
	var id: int = occupants.id_of(view)
	if id < 0:
		return null
	var foe: int = occupants.foe_of(id)
	if foe == RoomChars.PLAYER:
		return actor
	return occupants.view_of(foe) if foe >= 0 else null

func play_fx(cue: String, facts: Dictionary = {}) -> FxCue:
	var caster: EntityView = FxPlayer.figure_of(facts.get("caster"))
	var target: EntityView = FxPlayer.figure_of(facts.get("target"))
	var who: String = TypedRead.text(facts, "who")
	var target_name: String = TypedRead.text(facts, "target_name")
	var said: Dictionary = facts.duplicate()
	if caster != null or not who.is_empty():
		said["caster_is_player"] = is_player(caster, who)
	if target != null or not target_name.is_empty():
		said["target_is_player"] = is_player(target, target_name)
	said["voice"] = voices.of(caster, who)
	said["strained"] = _strained and TypedRead.flag(said, "caster_is_player")
	return fx.play(cue, said)

func is_player(view: EntityView, who: String) -> bool:
	return (view != null and view == actor) or CombatFeed.is_you(who)

func on_element(element: Dictionary) -> void:
	if XmlStream.tag(element) == "prompt":
		play_landings(landings.take())

func play_landings(landing: Array[Dictionary]) -> void:
	for facts: Dictionary in landing:
		play_fx(SpellLandings.CUE, facts)

func on_cast(event: Dictionary) -> void:
	var name: String = str(event.get("actor", ""))
	var view: EntityView = figure(name)
	if view == null:
		on_unseen_cast(name, event)
		return
	var key: int = view.get_instance_id()
	var own: bool = is_player(view, name)
	match str(event.get("phase", "")):
		"started":
			if own:
				_strained = CombatFeed.strained(event)
			acts.give_way(view)
			view.set_casting(true)
			_casts[key] = [view, clock.call() + CastRing.CAST_TIMEOUT]
			start_ring(view)
			CombatBlows.face_off(self, view, foe_view(view))
			play_fx("cast/gather", {"caster": view, "who": name})
		"step":
			if _casts.has(key):
				_casts[key][1] = maxf(float(_casts[key][1]), clock.call() + CastRing.CAST_TIMEOUT)
			step_ring(view)
		"done":
			var words: String = str(event.get("detail", ""))
			CombatBlows.release(self, view, words.to_lower(), name)
			play_landings(landings.owe(view, words.to_lower(), name, own))
			if not words.is_empty():
				CombatBlows.say(self, view, "'%s'" % words, BYSTANDER)
			if own:
				_strained = false
		"broken":
			if own:
				_strained = CombatFeed.strained(event)
			_casts.erase(key)
			view.set_casting(false)
			var backfired: bool = str(event.get("detail", "")) == "backfire"
			play_fx("cast/backfire" if backfired else "cast/fizzle", {"caster": view, "who": name})
			if own:
				_strained = false
			end_ring(view, "broken")
			if backfired:
				view.marks.pulse(BACKFIRE_WASH)
			view.actions.break_cast(backfired)
			CombatBlows.say(self, view, "Interrupted", INCOMING)

func on_unseen_cast(name: String, event: Dictionary) -> void:
	if name.is_empty():
		return
	var now: float = clock.call()
	var yours: bool = CombatFeed.is_you(name)
	match str(event.get("phase", "")):
		"started":
			if yours:
				_strained = CombatFeed.strained(event)
			_casts[name] = [null, now + CastRing.CAST_TIMEOUT]
			play_fx("cast/gather", {"who": name})
		"step":
			if _casts.has(name):
				_casts[name][1] = maxf(float(_casts[name][1]), now + CastRing.CAST_TIMEOUT)
		"done":
			_casts.erase(name)
			CombatBlows.release(self, null, str(event.get("detail", "")).to_lower(), name)
			play_landings(landings.owe(null, str(event.get("detail", "")).to_lower(), name, yours))
			if yours:
				_strained = false
		"broken":
			if yours:
				_strained = CombatFeed.strained(event)
			_casts.erase(name)
			play_fx("cast/backfire" if str(event.get("detail", "")) == "backfire" else "cast/fizzle", {"who": name})
			if yours:
				_strained = false

## The player's cast refused before it began: "You can't concentrate enough while resting." Nothing
## was being held, so nothing is let go; any cast still held is over, and a few words say why.
func on_cast_refused(reason: String, _event: Dictionary) -> void:
	if actor == null:
		return
	if _casts.has(actor.get_instance_id()):
		_casts.erase(actor.get_instance_id())
		actor.set_casting(false)
	end_ring(actor, "fading")
	fx.let_go(actor, true)
	actor.actions.act("cast_break")
	var words: String = "Cannot concentrate"
	match reason:
		"resting": words = CombatFeed.refusal_words("resting")
		"no-target": words = "Cast at whom?"
		"no-spells": words = "No spells"
	CombatBlows.say(self, actor, words, BYSTANDER)

# -- The delayed-action ring (TODO 8.3) ----------------------------------------------------
# A ring beside the caster's name while a delayed action runs (CastRing): it starts with the cast,
# fills, flashes as the spell goes off -- MMapper's `done`, the spell's hit line, the words uttered
# or Char.Vitals' waiting going back to no, whichever comes first (release()) -- and shatters red
# when the cast is broken. One that nobody reported the end of, or that the caster's death, a
# refusal or the victim leaving ended, fades. A figure leaving the room takes its ring with it.

## The ring over `view` while its action runs, or null.
func ring_of(view: EntityView) -> CastRing:
	if view == null:
		return null
	var ring: Variant = _rings.get(view.get_instance_id())
	return ring if is_instance_valid(ring) else null

## A new ring over `view`; one still running there is cleared first, since a cast started again means
## the last one is over.
func start_ring(view: EntityView) -> void:
	if view == null or not is_inside_tree():
		return
	var old: CastRing = ring_of(view)
	if old != null:
		old.clear()
	_rings[view.get_instance_id()] = CastRing.raise(self, view)

## One spinner step on `view`'s ring.
func step_ring(view: EntityView) -> void:
	var ring: CastRing = ring_of(view)
	if ring != null:
		ring.step()

func end_ring(view: EntityView, how: String) -> void:
	fx.let_go(view)
	var ring: CastRing = ring_of(view)
	if view != null:
		_rings.erase(view.get_instance_id())
	if ring == null:
		return
	match how:
		"done": ring.complete()
		"broken": ring.shatter()
		_: ring.dismiss()

## Drops the rings of figures that are gone or have left the room: the player's figure stays, anyone
## else must still be one of the room's figures (RoomOccupants.id_of). Whoever walks out is off the
## room's list at once, even while still seen walking to the door, and their ring goes then.
func prune_rings() -> void:
	for key: Variant in _rings.keys():
		var ring: CastRing = _rings[key] if is_instance_valid(_rings[key]) else null
		var view: EntityView = ring.view if ring != null else null
		var gone: bool = ring == null or not is_instance_valid(view) or not view.is_inside_tree()
		if not gone and view != actor and occupants != null and occupants.id_of(view) < 0:
			gone = true
		if gone:
			_rings.erase(key)
			if ring != null:
				if is_instance_valid(view):
					fx.let_go(view)
				ring.clear()

# -- The player's body ------------------------------------------------------------------

## The player's body has moved to another room, walked or not (MapExplorer.confirm_room). A step
## ends the escape run's sprint once it is walked, and the first move after the player's death --
## the relocation to the death hall -- gives the figure its pose from Char.Vitals again.
func body_moved(walked: bool) -> void:
	# Another room: what was lost was lost there.
	targets.lost = false
	acts.left_room()
	# Where anyone went from the last room is said no longer (TODO 12.3).
	CombatGroup.clear_ways(self)
	_gone.clear()
	if group != null:
		group.player_moved()
	if not _hurried.is_empty():
		_hurry_stepped = true
	if _own_dead and not walked:
		revive()

## After the player's death: the figure stops lying dead and takes Char.Vitals' word again.
func revive() -> void:
	if not _own_dead:
		return
	_own_dead = false
	# Whatever MUME's word is now, it is applied, even if it has not changed since the death.
	_actor_position = "\n"
	on_vitals()

## Whether the player's figure lies dead, from the death line until the relocation after it.
func own_dead() -> bool:
	return _own_dead

## Nothing is observed any more once the link is gone: the flags and holds are dropped with it.
func forget() -> void:
	_pending.clear()
	_busy.clear()
	_striking.clear()
	_answered.clear()
	_own_dead = false
	_knocked_at = -1.0
	_vitals_bashed = -1
	_vitals_waiting = -1
	for view: EntityView in _hurried:
		if is_instance_valid(view):
			view.set_hurry(false)
	_hurried.clear()
	_hurry_stepped = false
	for key: Variant in _casts.keys():
		var caster: Variant = _casts[key][0]
		if is_instance_valid(caster):
			(caster as EntityView).set_casting(false)
	_casts.clear()
	_strained = false
	for child: Node in get_children():
		if child is CastRing:
			(child as CastRing).clear()
	_rings.clear()
	fx.forget()
	acts.forget()
	_released.clear()
	landings.forget()
	_own.clear()
	_gone.clear()
	_washed.clear()
	CombatGroup.clear_ways(self)
	CombatTethers.clear_pairs(self)
	if actor != null and is_instance_valid(actor):
		actor.marks.clear_affects()

## The player's state in a few words for the target's line (TargetBar): "Resting", "Bashed",
## "Riding · Casting". Nothing while they simply stand, which is the ordinary case and needs no word.
func state_words() -> String:
	if actor == null:
		return ""
	if _own_dead:
		return "Dead"
	var parts: PackedStringArray = []
	match actor.target():
		"bashed": parts.append("Bashed")
		"sleep": parts.append("Asleep")
		"rest": parts.append("Resting")
		"sit", "chair": parts.append("Sitting")
		"ride": parts.append("Riding")
		"die": parts.append("Dead")
		"down":
			var said: String = vitals.position() if vitals != null else ""
			parts.append(said.substr(0, 1).to_upper() + said.substr(1) if not said.is_empty() else "Down")
	if parts.is_empty() and vitals != null and vitals.riding() == 1:
		parts.append("Riding")
	if actor.casting:
		parts.append("Casting")
	if CombatStates.fleeing(self):
		parts.append("Fleeing")
	return " · ".join(parts)

