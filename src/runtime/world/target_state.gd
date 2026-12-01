class_name TargetState
extends RefCounted

# The player's target (ARCH.20, part 3): who is picked out, whether the pick is the player's own, whether it was lost,
# and the opponent MUME says the player fights; the pick's actions (select, cycle, aim) and the words a command aimed
# at it carries. The HUD reads the fight through this and not through the CombatDirector, a Node3D of the world; the
# director owns one (`targets`), reads it for the figures' marks and tethers, and its `selected`, `own_pick`, `lost`,
# `chars`, `vitals`, ... are the properties of this one's, so that there is one copy of each.
# Moved out of CombatTargets (the pick, the aim and the labels' bookkeeping); the nameplates' labels stay there.

## "The target", where a figure's id is asked for.
const TARGET: int = -2
## How long out of every fight a lost pick is remembered.
const LOST_QUIET: float = 2.0
## How long "Label it" waits for Room.Chars to show the label.
const LABEL_WAIT: float = 5.0
## The verb of the plain attack: Hit and the `attack` key send `kill <target>`, as the user types it.
const ATTACK_VERB: String = "kill"
## The line's words while the player's own pick is gone.
const NO_TARGET_WORDS: String = "No target: Tab or click"
const CHANGED_WORDS: String = "The room just changed · press again"
## The short labels "Label it" gives, in the order they are offered (MUME's labels are letters only).
const TARGET_LABELS: PackedStringArray = ["a", "b", "c"]

## A send was held back (aim_held()): the words for the line over the fight band.
signal aim_refused(words: String)
## The pick moved from the figure `old` to `id` (-1 for nobody): the director marks the figures and reads the pairs.
signal picked(old: int, id: int)

## The figure the interface shows (its card, the highlight of its row), by Room.Chars id, or -1: the SELECTION, apart
## from the target (`selected`, whom fight commands hit). `#select` sets it, `#target` leaves it (FEAT.366).
var shown: int = -1
## The target: the character the player has picked out, by Room.Chars id, or -1. A figure, never a keyword: what to type for
## it is worked out when a command is sent (target_word()).
var selected: int = -1
## Whether the pick is the player's own (Tab, a click, a frame, a label's button) rather than the opponent taken
## while nothing was picked (CombatDirector.on_vitals()).
var own_pick: bool = false
## The player's own pick died or left, and nothing was picked since: no attack is aimed at anybody (no silent
## retarget, the user 2026-10-01), until a new pick, a move, or LOST_QUIET seconds out of any fight.
var lost: bool = false
## What the pick was last addressed by, and since when: {id, words, at}.
var aimed: Dictionary = {}
## The label asked for and not yet seen: {id, label, at}; empty for none.
var label_pending: Dictionary = {}
## Seconds from anywhere, for the pick's own waits; a test sets it.
var pick_clock: Callable = func() -> float: return Time.get_ticks_msec() / 1000.0
var _quiet_since: float = -1.0

## What the target is read from: Room.Chars, the vitals' opponent, the drawn crowd (null where none is drawn: a HUD
## alone), who is a friend and whom not to anger (null for nobody), the player's group, the fight's feed and the
## player's figure. The session wiring sets them; the director's own properties of the same names are these.
var chars: RoomChars
var vitals: CharVitals
var occupants: RoomOccupants
var friends: FriendRules
var group: GroupState
var feed: CombatFeed
var actor: EntityView
## The player's state in a few words for the target's line (CombatDirector.state_words()); "" where unset.
var player_words: Callable = Callable()

func pick_now() -> float:
	return float(pick_clock.call())

## The player's state in a few words ("Resting", "Riding · Casting"), "" for none.
func state_words() -> String:
	return str(player_words.call()) if player_words.is_valid() else ""

## The Room.Chars id of whoever fights the player, by the opponent the vitals name; -1 for nobody.
func opponent_id() -> int:
	if vitals == null or not vitals.engaged():
		return -1
	if occupants == null:
		# No crowd drawn (a HUD alone): the one of that name who fights the player, by Room.Chars.
		var wanted: String = RoomChars.bare_name({"name": vitals.opponent()}).to_lower()
		for id: int in (chars.order if chars != null else ([] as Array[int])):
			if RoomChars.fights_you(chars.occupants[id]) and RoomChars.bare_name(chars.occupants[id]).to_lower() == wanted:
				return id
		return -1
	return occupants.id_named(vitals.opponent(), func(mob: Dictionary) -> bool:
		return RoomChars.fights_you(mob))

## How many in the room are fighting the player. Anyone at all means the player is pinned:
## MUME refuses to let them simply walk away, and only fleeing or escaping gets them out.
func attackers() -> int:
	var count: int = 0
	if chars == null:
		return 0
	for id: int in chars.occupants:
		if RoomChars.fights_you(chars.occupants[id]):
			count += 1
	return count

## Picks the figure `id` (-1 for nobody). `by_user` false for the opponent taken while nothing was picked.
func select(id: int, by_user: bool = true) -> void:
	if by_user or id < 0:
		lost = false
	own_pick = by_user and id >= 0
	if id == selected:
		return
	var old: int = selected
	selected = id
	aimed = {}
	picked.emit(old, id)
	track_aim()

## Shows the figure `id` (-1 for nobody) as the selection; the target stays as it is.
func show(id: int) -> void:
	shown = id

## The selection, where its figure is still in the room; else -1.
func shown_id() -> int:
	return shown if shown >= 0 and chars != null and chars.occupants.has(shown) else -1

## The pick's figure is gone (it died, it left, the room was restated without it): nothing is picked, and where
## the pick was the player's own nothing is aimed at anybody until he picks again.
func drop_pick() -> void:
	var was_own: bool = own_pick
	select(-1, false)
	lost = was_own

## A lost pick is forgotten once the player has been out of every fight for LOST_QUIET.
func settle_pick() -> void:
	if not lost:
		_quiet_since = -1.0
		return
	if vitals != null and vitals.engaged():
		_quiet_since = -1.0
	elif _quiet_since < 0.0:
		_quiet_since = pick_now()
	elif pick_now() - _quiet_since >= LOST_QUIET:
		lost = false

## Whether Tab may land on the figure: anybody of the room who is drawn, friend, keeper, guard or foe (the user,
## 2026-10-03: "let tab iterate everyone, for now. I'll watch out and collect experience."). The player is no
## occupant of his own room, and the mount he sits on is under him, not in the crowd: a horse he leads is a figure
## like any other. Landing on a friend only picks it: an attack on it is the action model's to stop (the rows
## `friend` and `anger`, the deliberate second press), and a pick sends nothing and opens nothing.
func tab_target(id: int) -> bool:
	return chars != null and chars.occupants.has(id) and not chars.is_own_mount(id) and drawn(id)

## Whether the figure is drawn in the room (always, where no crowd is drawn at all).
func drawn(id: int) -> bool:
	return occupants == null or occupants.view_of(id) != null

## Whether the figure is of the kind `word` names: the keyword it is itself addressed by (RoomChars.keyword()), not
## any word of its name. "A man of the Tower guard" is a guard, though he answers to `man`: by the words he would be
## the wild man's namesake and the wild man none of his, and Tab would go back and forth between the two for ever.
func of_kind(id: int, word: String) -> bool:
	return RoomChars.keyword(chars.occupants[id]) == word

## The next figure of the pick's kind after the one picked, in MUME's order, wrapping round (1.orc, 2.orc, 3.orc
## and back); with `step` -1 the one before. Where the pick is the only one of its kind: the next kind
## (cycle_kind()). With nothing picked: whoever is fighting the player, where he is drawn (the player's own pick
## that died in a fight leaves nothing picked), else the first (or last) figure of the room. Everybody drawn is
## stepped through, friends and those not to be angered too (tab_target()).
## With `allies`, only those MUME marks as allies (Room.Chars' type): whom to rescue or assist.
func cycle(step: int = 1, allies: bool = false) -> void:
	if chars == null:
		return
	if allies:
		step_through(step, func(id: int) -> bool:
			return drawn(id) and not chars.is_own_mount(id) \
				and str((chars.occupants.get(id, {}) as Dictionary).get("type", "")) == RoomChars.TYPE_ALLY)
		return
	if selected < 0 or not chars.occupants.has(selected):
		var opponent: int = opponent_id()
		if opponent >= 0 and tab_target(opponent):
			select(opponent)
		elif not step_through(step, tab_target):
			select(-1)
		return
	var word: String = RoomChars.keyword(chars.occupants[selected])
	if not step_through(step, func(id: int) -> bool:
			return tab_target(id) and of_kind(id, word)):
		cycle_kind(step)

## The first figure of another kind than the pick's after it in MUME's order (of_kind()), wrapping; a friend is
## landed on like anybody. With nothing picked: the first figure of the room.
func cycle_kind(step: int = 1) -> void:
	if chars == null:
		return
	var word: String = RoomChars.keyword(chars.occupants[selected]) if chars.occupants.has(selected) else ""
	step_through(step, func(id: int) -> bool:
		return tab_target(id) and (word.is_empty() or not of_kind(id, word)))

## The next friend in MUME's order (FriendRules' friends, the player's own mount aside): from friend to friend past
## everybody else, where Tab steps through the whole room.
func cycle_friends(step: int = 1) -> void:
	if chars == null or friends == null:
		return
	step_through(step, func(id: int) -> bool:
		return drawn(id) and not chars.is_own_mount(id) \
			and str(friends.verdict_of(chars, group, id, opponent_id())["verdict"]) == FriendRules.FRIEND)

## Picks the next figure after the pick, in the room's order and wrapping, that `wanted` takes (the first or the
## last such with nothing picked); the pick itself is never taken again. False, and nothing changed, for nobody.
func step_through(step: int, wanted: Callable) -> bool:
	var order: Array[int] = chars.order
	var count: int = order.size()
	if count == 0:
		return false
	var at: int = order.find(selected)
	var way: int = 1 if step >= 0 else -1
	if at < 0:
		at = -1 if way > 0 else count
	for offset: int in range(1, count + 1):
		var id: int = order[posmod(at + way * offset, count)]
		if id != selected and bool(wanted.call(id)):
			select(id)
			return true
	return false

## Picks the figure carrying `label` ("a"); false for nobody.
func select_label(label: String) -> bool:
	var id: int = chars.labelled(label) if chars != null else -1
	if id < 0:
		return false
	select(id)
	return true

## The id of the figure a command is aimed at: the one picked, else, while the player lost no pick of his own,
## whoever he is fighting; -1 for nobody.
func target_id() -> int:
	if selected >= 0 and chars != null and chars.occupants.has(selected):
		return selected
	return -1 if lost else opponent_id()

## What to type to address the target, and nobody else: its label ("a"), the keyword nobody else in the room
## answers to ("man"), else its place among those who do ("2.man"). "" for no target.
func target_word() -> String:
	var id: int = target_id()
	return chars.exact_for(id) if chars != null and id >= 0 else ""

## Remembers what the target is addressed by, and when that changed under the same figure: the room's stores call
## it on every change, so that a press finds how long the words have stood.
func track_aim() -> void:
	var id: int = target_id()
	var words: String = chars.exact_for(id) if chars != null and id >= 0 else ""
	if id < 0:
		aimed = {}
		return
	if int(aimed.get("id", -1)) != id:
		aimed = {"id": id, "words": words, "at": -INF}
	elif str(aimed["words"]) != words:
		# The same figure by other words: someone before it came or went. Its label arriving is no such change.
		var labelled: bool = not chars.label_for(id).is_empty()
		aimed = {"id": id, "words": words, "at": -INF if labelled else pick_now()}

## Whether the words for the figure `id` (the target, by default) cannot be trusted just now: they changed under
## the same figure, or someone answering to its keyword came or went, less than RoomChars.SETTLE_SECONDS ago. A
## label is never unsure.
func aim_unsure(id: int = TARGET) -> bool:
	var at: int = target_id() if id == TARGET else id
	if at < 0 or chars == null or not chars.occupants.has(at) or not chars.label_for(at).is_empty():
		return false
	if at == target_id():
		track_aim()
		if pick_now() - float(aimed.get("at", -INF)) < RoomChars.SETTLE_SECONDS:
			return true
	return not chars.order_certain(RoomChars.keyword(chars.occupants[at]))

## The gate before a command that names a figure (the target, by default) is sent. True, with `aim_refused`
## saying why, where it must not go: the player's own pick is gone and nothing was picked since, or the room
## changed a moment ago and the count may be off. False where it may go, and where there is simply no target (the
## caller decides what a bare command means). The time decides, not the number of presses: mashing the key through
## the moment sends nothing.
func aim_held(id: int = TARGET) -> bool:
	var at: int = target_id() if id == TARGET else id
	if at < 0:
		if lost:
			aim_refused.emit(NO_TARGET_WORDS)
		return lost
	if aim_unsure(at):
		aim_refused.emit(CHANGED_WORDS)
		return true
	return false

## Whether the keyword the target is counted by is shared with a friend or one not to be angered: an `N.keyword`
## one off would land on them, and a label is the safe way.
func aim_beside_friend() -> bool:
	var id: int = target_id()
	if id < 0 or chars == null or friends == null or not chars.label_for(id).is_empty():
		return false
	for other: int in chars.answering(RoomChars.keyword(chars.occupants[id])):
		if other != id and friends.spared(chars, group, other, opponent_id()):
			return true
	return false

## The labels of TARGET_LABELS carried in the room, with whose they are: label -> Room.Chars id, in the labels'
## order.
func room_labels() -> Dictionary[String, int]:
	var found: Dictionary[String, int] = {}
	if chars == null:
		return found
	for label: String in TARGET_LABELS:
		var id: int = chars.labelled(label)
		if id >= 0:
			found[label] = id
	return found

## The first of TARGET_LABELS nobody in the room carries and none is waited for; "" when all are taken.
func free_label() -> String:
	for label: String in TARGET_LABELS:
		if chars != null and chars.labelled(label) < 0 and str(label_pending.get("label", "")) != label:
			return label
	return ""

## `label 2.orc a` for the target, by the next free label; "" with no target, one already labelled, or no label
## left. The count is MUME's own (target_for()): a label is what the count is for.
func label_command() -> String:
	var id: int = target_id()
	var label: String = free_label()
	if id < 0 or chars == null or label.is_empty() or not RoomChars.labels_of(chars.occupants[id]).is_empty():
		return ""
	var word: String = chars.target_for(id)
	return "label %s %s" % [word, label] if not word.is_empty() else ""

## "Label it" was sent: the label is waited for on that figure.
func label_asked(command: String) -> void:
	var words: PackedStringArray = command.split(" ", false)
	if words.size() == 3 and target_id() >= 0:
		label_pending = {"id": target_id(), "label": words[2], "at": pick_now()}

## Whether a label is waited for; the wait ends when Room.Chars shows it, on that figure or on another (which is
## said: the count was off), or after LABEL_WAIT.
func label_waiting() -> bool:
	if label_pending.is_empty():
		return false
	var label: String = str(label_pending["label"])
	var on: int = chars.labelled(label) if chars != null else -1
	if on >= 0 or pick_now() - float(label_pending["at"]) > LABEL_WAIT:
		if on >= 0 and on != int(label_pending["id"]):
			aim_refused.emit("Label %s went to %s" % [label, RoomChars.title(chars.occupants[on])])
		label_pending = {}
		return false
	return true

## A command aimed at the target: "kill 2.orc". Without a target, just the verb, which MUME
## answers by asking whom.
func command(verb: String) -> String:
	var word: String = target_word()
	return verb if word.is_empty() else "%s %s" % [verb, word]
