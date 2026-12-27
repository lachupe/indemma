class_name AvatarState
extends Node

# The one owner of an avatar's state (FEAT.477; facts.json `avatar.state`): the word that stands first in the player's
# status row and in each group member's (UnitFrame, GroupFrames). The user, 2026-12-03: "Lets add a state as the very
# first status in each avatars notification standring, fighting, resting, sleeping, incap, dead (just died, up to at
# least a 1-2 minutes ago)"; on riding, 2026-12-03: "Riding may be riding". Seven states, from MUME's own position word
# (WORDS), the fight (engaged), the mount (mounted) and a death seen (held DEAD_HOLD_SECONDS):
#
#   dead       a death seen in the last DEAD_HOLD_SECONDS (the death line, or the word "dead"), or MUME still says dead
#   incap      stunned, incapacitated, mortally wounded ("dying"): on the floor and helpless
#   fighting   MUME says fighting, or the avatar is in a fight by the client's other signals (engaged)
#   riding     on a mount (mounted): the player's Char.Vitals `ride`, a member's Room.Chars mount link
#   sleeping   asleep
#   resting    resting, or sitting
#   standing   standing
#
# in that order of precedence: a death beats everything, the floor beats a fight (a helpless one being hit is still
# helpless), a fight beats the mount (mounted fighting is fighting) and sleep and rest (the user: the red "fighting" is how one sees being attacked). Nothing
# MUME has not said shows nothing: "" until a word arrives.
#
# The player is keyed YOU and read from Char.Vitals (`position`; engaged = an opponent, CharVitals.engaged(); mounted =
# `ride`, CharVitals.riding(), seen live as {"ride":true} on 2026-12-03, MAPEDIT.1356); a member by their Group id from
# Group.* `position`, engaged when their figure in the room (GroupState.figure_of()) fights or is fought (Room.Chars
# `fighting`, GroupState.being_fought()), mounted when that figure rides (RoomChars.mount_of(), the one owner of who
# rides what, FIX.831). MMapper's position list has no riding, so a member out of the player's room shows MUME's word. A death is stamped when it is seen, on the
# packet, not when a frame is drawn, and `changed` fires again when its hold runs out.

## Something an avatar's state depends on changed: Char.Vitals, a death seen, a hold run out. The group's frames also
## refresh on Group.* and Room.Chars themselves.
signal changed

const YOU: int = -1
const STANDING: String = "standing"
const FIGHTING: String = "fighting"
const RESTING: String = "resting"
const SLEEPING: String = "sleeping"
const INCAP: String = "incap"
const RIDING: String = "riding"
const DEAD: String = "dead"
const STATES: PackedStringArray = [STANDING, FIGHTING, RIDING, RESTING, SLEEPING, INCAP, DEAD]

## How long "dead" stands after the death is seen, whatever MUME says meanwhile: the user's "just died, up to at least
## a 1-2 minutes ago"; the brief's floor is 90 s.
const DEAD_HOLD_SECONDS: float = 90.0

## MUME's position words and the state each is. The sources:
## - MMapper's own list of a character's positions, src/group/mmapper2character.h XFOREACH_CHARACTER_POSITION
##   (dead, incapacitated, sleeping, resting, sitting, standing, fighting), what Group.* and Char.Vitals carry;
## - recorded Room.Chars frames: "A rooster is lying here, incapacitated." -> `incapacitated`, "... mortally wounded."
##   -> `dying` (tests/rooster_death_smoke.gd), "A badger is lying here, stunned." -> `stunned`
##   (tests/containers_smoke.gd); Char.Vitals `stunned` (tests/combat_smoke.gd); Room.Chars `position`
##   `riding` (tests/riding_smoke.gd, RoomChars.rides_other_way()), which MMapper's list does not have;
## - MUME's own lines for the floor states, data/ui/action_rules.json helpless.*: "You are stunned and cannot realize
##   what is going on!", "You are incapacitated and will slowly die, if not aided.", "You are mortally wounded and will
##   die soon if not aided.", "You are dead! Sorry...";
## - the protocol spec's `helpless` refusal (stunned, incapacitated, mortally wounded), docs/specs/
##   mmapper_frontend_protocol_spec.md, which is why all three are one state.
## Sitting is rest (MUME lets one rest or sit to recover, and neither can walk off). Riding is its own state (the
## user, 2026-12-03, "Riding may be riding"); beside this word it comes from the mount (`mounted`).
const WORDS: Dictionary[String, String] = {
	"standing": STANDING,
	"riding": RIDING,
	"fighting": FIGHTING,
	"sitting": RESTING,
	"resting": RESTING,
	"sleeping": SLEEPING,
	"stunned": INCAP,
	"incapacitated": INCAP,
	"dying": INCAP,
	"mortally wounded": INCAP,
	"dead": DEAD,
}

## The words of what the player can do about how it stands, and the commands each sends, in order: the one list the
## avatar's menu (UnitFrame) and the own card (OwnCard) both read. Stand from sleep is two: waking leaves one sitting.
const DISMOUNT: String = "dismount"
const POSTURE_COMMANDS: Dictionary[String, PackedStringArray] = {
	"Stand": ["stand"], "Rest": ["rest"], "Sit": ["sit"], "Sleep": ["sleep"], "Wake": ["wake"], "Dismount": [DISMOUNT]}
const WAKE_THEN_STAND: PackedStringArray = ["wake", "stand"]

## The menu at the state word: all four postures, and from sleep waking and standing.
static func frame_choices(at: String) -> PackedStringArray:
	if at == SLEEPING:
		return ["Wake", "Stand"]
	return ["Stand", "Rest", "Sit", "Sleep"]

## The own card's two buttons by how the player stands: none while it cannot act on its own (incap, dead, not said).
static func card_choices(at: String) -> PackedStringArray:
	match at:
		STANDING, FIGHTING:
			return ["Sleep", "Rest"]
		RESTING:
			return ["Sleep", "Stand"]
		SLEEPING:
			return ["Wake", "Stand"]
		RIDING:
			return ["Dismount"]
	return []

## What a button of `label` sends when the player stands as `at`.
static func posture_commands(label: String, at: String) -> PackedStringArray:
	if label == "Stand" and at == SLEEPING:
		return WAKE_THEN_STAND
	return POSTURE_COMMANDS.get(label, PackedStringArray())

var vitals: CharVitals
var group: GroupState
var chars: RoomChars
## When each avatar's death was seen, in seconds on `clock`: YOU or a member's id.
var _dead_at: Dictionary[int, float] = {}
## The session's clock (SessionClock), which a test freezes and moves.
var clock := SessionClock.new()

## The state for MUME's `word`, whether the avatar is in a fight and whether it is on a mount, without a death's
## hold: "" while nothing is said. dead > incap > fighting > riding > sleeping > resting > standing.
static func of_word(word: String, engaged: bool, mounted: bool = false) -> String:
	var said: String = WORDS.get(word.strip_edges().to_lower(), "")
	if said in [DEAD, INCAP]:
		return said
	if engaged or said == FIGHTING:
		return FIGHTING
	if mounted:
		return RIDING
	return said

## Follows the sources: the player's Char.Vitals, the group, and the room's characters for a member's fight. Any may be
## null.
func watch(source_vitals: CharVitals, source_group: GroupState, source_chars: RoomChars = null) -> void:
	vitals = source_vitals
	group = source_group
	chars = source_chars
	if vitals != null:
		vitals.vitals_changed.connect(func() -> void:
			seen(YOU, vitals.position())
			changed.emit())
	if group != null:
		group.member_joined.connect(func(id: int, member: Dictionary) -> void: seen(id, str(member.get("position", ""))))
		group.member_updated.connect(func(id: int, member: Dictionary, _changed: PackedStringArray) -> void:
			seen(id, str(member.get("position", ""))))
		group.member_left.connect(func(id: int, _member: Dictionary) -> void: _dead_at.erase(id))
		group.group_reset.connect(func() -> void:
			for id: int in _dead_at.keys():
				if id != YOU and not group.members.has(id):
					_dead_at.erase(id))

## Takes MMapper.Combat.Event: a `death` names who died (`you` for the player, a member by name).
func listen(link: MumeLink) -> void:
	PackageRouter.of(link).on(Protocol.MMAPPER_COMBAT_EVENT, receive)

func receive(_package: String, payload: Variant) -> void:
	if not payload is Dictionary or str(payload.get("kind", "")) != "death":
		return
	var actor: String = str(payload.get("actor", ""))
	if actor.to_lower() == "you":
		died(YOU)
	elif group != null:
		var id: int = group.member_called(actor)
		if id > 0:
			died(id)

## A word arrived for `key`: "dead" is a death seen.
func seen(key: int, word: String) -> void:
	if of_word(word, false) == DEAD:
		died(key)

## A death seen for `key` now. A second sighting inside the hold does not lengthen it.
func died(key: int) -> void:
	var now: float = _now()
	if _dead_at.has(key) and now - _dead_at[key] < DEAD_HOLD_SECONDS:
		return
	_dead_at[key] = now
	set_process(true)
	changed.emit()

## The player's state now.
func player() -> String:
	var word: String = vitals.position() if vitals != null else ""
	return state(YOU, word, vitals != null and vitals.engaged(), vitals != null and vitals.riding() == 1)

## Member `id`'s state now.
func member(id: int) -> String:
	if group == null or not group.members.has(id):
		return state(id, "", false)
	return state(id, str(group.members[id].get("position", "")), member_engaged(id), member_mounted(id))

## Whether member `id`'s figure in the room fights or is fought (Room.Chars), which MUME's Group word may not say.
func member_engaged(id: int) -> bool:
	if chars == null or group == null:
		return false
	var occupant: int = int(group.figure_of(chars, id)["occupant"])
	if occupant < 0 or not chars.occupants.has(occupant):
		return false
	var mob: Dictionary = chars.occupants[occupant]
	return RoomChars.in_combat(mob) or str(mob.get("position", "")).to_lower() == "fighting" \
		or GroupState.being_fought(chars, occupant)

## Whether member `id`'s figure in the player's room rides a mount (RoomChars.mount_of()); false where it cannot be
## told (not in the room, no figure matched).
func member_mounted(id: int) -> bool:
	if chars == null or group == null:
		return false
	var occupant: int = int(group.figure_of(chars, id)["occupant"])
	return occupant >= 0 and chars.occupants.has(occupant) and chars.mount_of(occupant) >= 0

## The state of `key` given MUME's `word`, the fight and the mount: "dead" while a death seen is held, else of_word().
func state(key: int, word: String, engaged: bool, mounted: bool = false) -> String:
	if holds_dead(key):
		return DEAD
	return of_word(word, engaged, mounted)

## Whether a death seen for `key` is still held.
func holds_dead(key: int) -> bool:
	return _dead_at.has(key) and _now() - _dead_at[key] < DEAD_HOLD_SECONDS

## The link is gone: nothing is held.
func forget() -> void:
	_dead_at.clear()
	changed.emit()

func _ready() -> void:
	set_process(not _dead_at.is_empty())

## A hold run out: the views read again.
## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(_delta: float) -> void:
	FrameBudget.begin(&"session.avatar_state")
	process_frame_work(_delta)
	FrameBudget.end(&"session.avatar_state")

func process_frame_work(_delta: float) -> void:
	expire()

## Drops the holds that ran out, and says so.
func expire() -> void:
	var now: float = _now()
	var dropped: bool = false
	for key: int in _dead_at.keys():
		if now - _dead_at[key] >= DEAD_HOLD_SECONDS:
			_dead_at.erase(key)
			dropped = true
	set_process(not _dead_at.is_empty())
	if dropped:
		changed.emit()

func _now() -> float:
	return clock.seconds()
