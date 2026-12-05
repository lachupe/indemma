class_name TargetBar
extends PanelContainer

# The line for the player's current target, centred at the bottom over the transcript and the room
# panel, between the skill and the spell buttons (TODO 11.7, 8.4). The user, 2026-09-30: "a line or
# bar for 'your current target' with a possibly flee button: current target's name, health points and
# maybe state (bashed, fighting, casting)"; then, on the second pass: "The UI is a bit bulky, edgy.
# For the hotkeys highlight we can just add 'F1: Hit', 'KP_0: Flee'. No need to add the long bulky
# text at the right ... Place the fight bar in the middle of the screen (the bottom line, on top of the
# widgets)." Thin, rounded and see-through:
#
#       Space + click: escape
#     ( Space: Flee )( F1: Hit )( F4: Assist Gandalf )  [ 66/66 ]  Renegade uruk  2.uruk  [ hurt ░░░ ]  ( → Gandalf wounded · F9 )  Fighting · Bashed   Pinned   Resting
#
# In a fight the reading reads like MUME's classic prompt, left to right (FEAT.480; the user, 2026-12-03: "The classic
# mume prompt your hp, target and his hp, tanking guy and his hp"): the player's own hit points, a small bar in the hit
# points' red and "66/66" (CharVitals.fraction() and figures(), MUME's word where it gave no figures); the target and
# its condition; the tank, "→ Gandalf wounded", or "→ you" in the danger colour. MUME gives the opponent's and the
# tank's health as words only, and the line shows only those words: no figure is made up for them. Each is read from
# its one owner (CharVitals; the target from TargetState), never kept here. In a fight the line's ground has a thin
# edge in the palette's `danger` (as the avatar's fighting state, FEAT.477); out of a fight it is as it was.
#
# Where the line is wider than the HUD gives it (at 1280 the band is narrow), it folds rather than wraps, the least
# needed first (FOLD_ORDER: the player's own pose, whether he is pinned, the target's own state); the buttons and the
# prompt's pieces never fold. A fold holds for the fight: the line unfolds when the fight is over or the window is
# resized, and folds again as needed (fold_to_fit()).
#
# The keys on the buttons are the keys bound exactly to each button's command (InputBindings.hint(), FEAT.365; the
# command of each in COMMANDS), read every frame, so that a rebinding
# shows at once: "Space: Flee" from `flee.hold` (else `flee`'s key, keypad 0), "F1: Hit" from `attack`, "F4:
# Assist Gandalf" from `assist` (plain "Assist" with nobody to name), and "· F9" after the buffer while the `rescue` key would rescue the one it
# names. An action with no key is only its word, as is every button of a line that was given no key table.
# Over Flee, small and dim, "Space + click: escape" says what Space held does (a click on a neighbouring room
# escapes that way) while the player is in a fight and `flee.hold` has a key. It floats over the line, where
# there is always room: on the line it would push the row off the middle of the screen. It takes no click.
#
# The target is the figure picked with a click (or F3), else whoever the player is fighting
# (TargetState.target_word()). Its health is MUME's word for the opponent's condition
# (Char.Vitals' `opponent-hits`), drawn as the opponent marker draws it (FIX.137): a red bar in six
# segments filled to the word's step, Dying a one-pixel sliver (TargetMarker.fill_of()); a picked figure that is
# not the opponent has none ("—"). Its
# state comes from Room.Chars (position, whom it fights) and from its figure (bashed, casting).
# After it: whether the player is pinned or free to leave, and the player's own state words when
# they are anything but standing ("Resting", "Bashed", "Casting"; TargetState.state_words(), less
# "Riding", which the mode letters show).
#
# Flee sends `flee`; Hit sends `kill <target>` ("kill 2.orc", TargetState.command()) and is
# disabled without a target. The line takes
# no room while there is no fight, no target, nobody to assist who is fighting and nothing to say of the
# player, or while no character is in the game. This replaced CombatBar.
#
# The exact target and the friends (TODO 8.13 step 2b; the user, 2026-10-01: "It is easy to hit your friends or
# same-side mobs with Tab and spamming hit"). Beside Hit stand the very words a press sends, "kill 2.man": the
# target's label, the keyword nobody else in the room answers to, or its place among those who do
# (TargetState.target_word()), in the warning colour while a friend or one not to be angered answers to the
# same keyword (one off would hit them: label it). On a friend the button reads "Friend: Gandalf", on one not to
# be angered "Do not anger: Fortress guard", in the warning colour, and a press is the action model's to stop:
# only a deliberate second press, after a pause, attacks (ActionModel's pause). With the player's own pick dead or
# gone the words are "No target: Tab or click" and Hit sends nothing until he picks again; for half a second
# after the room changed under the target a press sends nothing either (TargetState.aim_held()).
#
# "Label it" gives the target the next free of the labels a, b, c with MUME's `label` (`label 2.orc a`), once,
# and waits for Room.Chars to show it; from then on the words are "kill a", whoever comes or goes. "Target a",
# small, at the end of the line while a figure in the room carries that label, picks it. Nothing is labelled by
# itself.
#
# Assist (the user, 2026-10-01: "We need assist button too btw.") names whom it would help, "Assist
# Gandalf", and sends `assist <name>`: the figure picked when that is a player who is no enemy or a member
# of the group, else the group's leader when that is not the player and is not known to be in another room
# (assist_ally()). With nobody to name it is plain "Assist", disabled: a bare `assist` is never sent, MUME
# only asks "Who do you want to assist?". Which member leads is not in GMCP's Group as far as it has been
# seen: a member carrying a true `leader` is taken, else the first of the group's list (not verified live).
#
# After the opponent's health comes whom the opponent is fighting -- MUME's buffer (Char.Vitals `buffer`,
# `buffer-hits`): "→ Gandalf wounded", or "→ you" in the warning colour. Where that is an ally and not the
# player it is a pill, and a click sends `rescue <name>` (rescue_word()); otherwise it is only words.
#
# Neither click changes anything by itself: the pill fades and takes no further click until MUME answers --
# for Assist a Combat.Event `assist` (the player's own, or refused) or the player getting an opponent, for
# the rescue a Combat.Event `rescue` or the buffer changing -- or AWAIT_SECONDS. No tooltips.
#
# Save (TODO 12.3) stands beside Assist only while a member of the group is close to death and being fought: "Rescue
# Sam", with the `save` key before it ("Shift+F9: Rescue Sam"). Who that is, is GroupState.endangered()'s to say -- in
# the room, their figure certain, hit points at "bad" or worse, someone fighting them, the worst off first --, and
# the one named is kept SAVE_HOLD so that the name does not change under the finger, unless someone worse off
# appears. A click, or the key, sends `rescue <word>` for exactly the one named, once, and shares the rescue's wait
# (request_rescue()). With nobody to save there is no button and the key does nothing. Nothing is sent by itself.
#
# Calls (TODO 12.3) is the last button: it opens the list of the group's calls over itself (GroupCalls,
# src/runtime/hud/group_calls.gd) while the group has anyone but the player in it. One button for the six calls: the line
# is nearly as wide as the band lets it be.
#
# The keys do what the clicks do (FightKeys, src/runtime/hud/fight_keys.gd): `assist` is press_assist(), the very function
# the button calls. `rescue` is key_rescue(): the figure picked when that is an ally, else the buffer as the pill
# has it; both go through request_rescue(), which the pill's click uses too, so the two share one wait.
#
# What the character can do now (TODO 8.13 step 2, docs/current/session-and-protocol.md, "Action rules"): given the action model (bind_actions()),
# Flee, Hit, Assist, the buffer's pill and Save each ask it before they send (allowed(), ActionModel.press()) and
# are drawn by its answer (ActionNotice.alpha_of()): dimmed while a checked rule blocks the action now, lighter
# while it would be useless or the rule is unchecked, and still taking the click, since a second press within a
# second sends anyway. A press that was stopped flashes its button, and the reason stands on the line over the
# band (ActionNotice). Flee is always sent. The guards that are not the character's state stay hard, as before:
# no Hit without a target or at a member of the group, no bare assist, and the waits. Without a model nothing is
# asked.

## The line came into view or went out of it: the HUD lays the bottom out again.
signal shown_changed(on: bool)

## The buttons' words; the key that does the same stands before each, from the key table (with_key()).
const FLEE_TEXT: String = "Flee"
const HIT_TEXT: String = "Hit"
const ASSIST_TEXT: String = "Assist"
const SAVE_TEXT: String = "Rescue"
const CALLS_TEXT: String = "Calls"
const LABEL_TEXT: String = "Label it"
const TARGET_TEXT: String = "Target %s"
## How long the one Save names is kept while they still qualify and nobody is worse off.
const SAVE_HOLD: float = 1.0
## What the flee key held does, over Flee: the key's name goes before it.
const ESCAPE_TEXT: String = "%s + click: escape"
const HEALTH_SIZE := Vector2(84, 13)
## The player's own hit points on the line in a fight: "66/66" fits, and "1234/1234".
const OWN_HEALTH_SIZE := Vector2(64, 13)
const AWAIT_SECONDS: float = 5.0
## What folds first where the line is too wide for the HUD (fold_to_fit()), by name: the player's own pose, whether
## he is pinned, the target's own state. The buttons and the prompt's pieces are not among them.
const FOLD_ORDER: PackedStringArray = ["Pose", "Fight", "State"]
const WAITING_ALPHA: float = 0.45

var targets: TargetState
## Sends a command to MUME (the explorer's send_to_mume).
var send: Callable
## Whether a character is in the game now.
## The character's fight, asked of the targets's vitals (the session's gate over them).
var gate: SessionGate
## The player's group, for who is an ally and who leads; null for none.
var group: GroupState
## The resolver the buttons' keys are read from; null for none, and then the buttons carry no key.
var bindings: InputBindings
## The command each button's key is bound to (spec rule 5: a button shows the key whose binding is exactly its
## command). `flee.hold` is Space's flee, read by its key (Space flees on release).
const COMMANDS: Dictionary[StringName, String] = {
	&"flee": "flee", &"attack": "kill $target", &"assist": "#assist", &"save": "#rescue worst", &"rescue": "#rescue",
	&"label.target": "#target label", &"target.label.a": "#target a", &"target.label.b": "#target b",
	&"target.label.c": "#target c", &"mood.aggressive": "#change mood aggressive", &"mood.wimpy": "#change mood wimpy",
}
## What the character can do now (bind_actions()); null for a line that asks nobody.
var model: ActionModel

## The line's parts, wrapping onto a second line where the HUD gives the line less than full_width() (HUD v1,
## docs/specs/hud-v1.md §11: at 1280 the band between the log and the lower right is narrower than a full fight).
var row := HFlowContainer.new()
var flee := Button.new()
## "Space + click: escape", floating over Flee.
var escape := HudStyle.label("", HudStyle.TINY_SIZE, &"text_dim")
var hit := Button.new()
## "Label it": MUME's `label` for the exact target, by the next free of TargetState.TARGET_LABELS.
var label_it := Button.new()
## "Target a", "Target b", "Target c": each while a figure in the room carries that label.
var label_buttons: Dictionary[String, Button] = {}
## What the line last said of a send that was held back ("No target: Tab or click"), for a line with no HUD.
var held_words: String = ""
## "Assist Gandalf"; plain "Assist", disabled, with nobody to name.
var assist := Button.new()
## "Rescue Sam" (the user, 2026-10-01: "Rescue", not "Save"; the action keeps its id `save`): `rescue` for the member of the group worst off, while there is one (save_candidate()).
var save := Button.new()
## In a fight, the two moods a fight is switched between (FEAT.413; the user, 2026-11-29: "quick actions in-fight to go
## aggressive or wimpy"): each a pill while MUME's mood is not it, sent through the mood row (moods), so it fades until
## MUME says the new mood and the action rules are asked as for a click on the mood.
var mood_buttons: Dictionary[String, Button] = {}
## The mood row (FightKeys.bind()); null for none, and then no mood pills.
var moods: ModeBadges
## Opens the list of the group's calls (GroupCalls).
var calls := Button.new()
## The one Save names now ({} for nobody), and since when.
var saving: Dictionary = {}
var _saving_since: float = 0.0
## The HUD the line stands on, or null: the calls' list is its.
var _hud: Hud
## Whom the opponent is fighting: "→ Gandalf wounded", a pill where a click rescues; "→ you".
var buffer := Button.new()
## What waits for MUME's answer: "assist" -> {"at", "engaged"}, "rescue" -> {"at", "buffer"}.
var pending: Dictionary = {}
var _buffer_pill: StyleBox
var _buffer_hover: StyleBox
var _buffer_pressed: StyleBox
var _buffer_plain := StyleBoxEmpty.new()
var target := HudStyle.label("", HudStyle.SMALL_SIZE, &"title")
## The very words Hit sends, "kill 2.man", small beside the button; "No target: Tab or click" while the player's
## own pick is gone.
var word := HudStyle.label("", HudStyle.TINY_SIZE, &"text_dim")
var health := VitalBar.new()
## The target's own state: "Fighting you · Bashed".
var state := HudStyle.label("", HudStyle.SMALL_SIZE, &"text")
## "Pinned", "2 on you", "Free to leave".
var fight := HudStyle.label("", HudStyle.SMALL_SIZE, &"text")
## The player's own state, "Resting · Casting", or nothing while they stand.
var pose := HudStyle.label("", HudStyle.SMALL_SIZE, &"text_dim")
## The player's own hit points, first of the prompt's pieces, in a fight only (CharVitals).
var own_health := VitalBar.new()
## How many of FOLD_ORDER are folded now (fold_to_fit()).
var folded: int = 0
var _shown: String = ""
var _ground: StyleBox
var _fight_ground: StyleBoxFlat

## A palette switch repaints the two grounds in place (they are built once). Written only where a colour differs: a
## StyleBox's change is a theme change once more, and writing it unconditionally recursed without end (a 24.8 GB gate
## log, 2026-12-04).
func _notification(what: int) -> void:
	if what != NOTIFICATION_THEME_CHANGED or not _ground is StyleBoxFlat or _fight_ground == null:
		return
	var ground := Color(HudStyle.ink(self, &"surface_corner"), HudFade.FIGHT_PILL_ALPHA)
	var edge := Color(HudStyle.ink(self, &"danger"), 0.7)
	var flat := _ground as StyleBoxFlat
	if flat.bg_color != ground:
		flat.bg_color = ground
	if _fight_ground.bg_color != ground:
		_fight_ground.bg_color = ground
	if _fight_ground.border_color != edge:
		_fight_ground.border_color = edge

func _init() -> void:
	name = "TargetBar"
	_ground = HudStyle.soft_panel(Color(HudStyle.ink(self, &"surface_corner"), HudFade.FIGHT_PILL_ALPHA), HudStyle.ROUND, 4.0, 2.0)
	# The same ground with a thin edge in the danger colour, in a fight: the margins are the ground's, so nothing moves.
	_fight_ground = _ground.duplicate() as StyleBoxFlat
	_fight_ground.set_border_width_all(1)
	_fight_ground.border_color = Color(HudStyle.ink(self, &"danger"), 0.7)
	add_theme_stylebox_override("panel", _ground)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 2)
	row.alignment = FlowContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	HudStyle.soft_button(flee, FLEE_TEXT)
	flee.name = "Flee"
	flee.pressed.connect(press_flee)
	HudStyle.soft_button(hit, HIT_TEXT)
	hit.name = "Hit"
	hit.pressed.connect(press_hit)
	HudStyle.soft_button(label_it, LABEL_TEXT, HudStyle.TINY_SIZE)
	label_it.name = "LabelIt"
	label_it.visible = false
	label_it.pressed.connect(press_label)
	for label: String in TargetState.TARGET_LABELS:
		var pick := Button.new()
		HudStyle.soft_button(pick, TARGET_TEXT % label, HudStyle.TINY_SIZE)
		pick.name = "Target_" + label
		pick.visible = false
		pick.pressed.connect(press_target.bind(label))
		label_buttons[label] = pick
	HudStyle.soft_button(assist, ASSIST_TEXT)
	assist.name = "Assist"
	assist.disabled = true
	assist.pressed.connect(press_assist)
	HudStyle.soft_button(save, SAVE_TEXT)
	save.name = "Save"
	save.visible = false
	HudStyle.tint(save, &"danger")
	save.pressed.connect(press_save)
	for word: String in [ModeBadges.BOLD_MOOD, ModeBadges.CAREFUL_MOOD]:
		var pill := Button.new()
		HudStyle.soft_button(pill, word.capitalize(), HudStyle.TINY_SIZE)
		pill.name = "Mood_" + word
		pill.visible = false
		pill.pressed.connect(press_mood.bind(word))
		mood_buttons[word] = pill
	HudStyle.soft_button(calls, CALLS_TEXT)
	calls.name = "Calls"
	calls.visible = false
	calls.pressed.connect(press_calls)
	HudStyle.soft_button(buffer, "")
	buffer.name = "Buffer"
	buffer.visible = false
	buffer.pressed.connect(press_rescue)
	_buffer_pill = HudStyle.theme_box(buffer, &"normal")
	_buffer_hover = HudStyle.theme_box(buffer, &"hover")
	_buffer_pressed = HudStyle.theme_box(buffer, &"pressed")
	# The same margins as the pill, so that the words do not move when it becomes one.
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		_buffer_plain.set_content_margin(side, _buffer_pill.get_content_margin(side))
	health.name = "TargetHealth"
	health.configure_token(&"hp", "")
	health.segments = TargetMarker.SEGMENTS
	health.custom_minimum_size = HEALTH_SIZE
	health.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	health.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# FOLD_ORDER names these.
	state.name = "State"
	fight.name = "Fight"
	pose.name = "Pose"
	own_health.name = "OwnHealth"
	own_health.configure_token(&"hp", "")
	own_health.custom_minimum_size = OWN_HEALTH_SIZE
	own_health.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	own_health.mouse_filter = Control.MOUSE_FILTER_IGNORE
	own_health.visible = false
	# Over the button and not on the line: a child of Flee, placed above it, outlined to be read over the world.
	escape.name = "EscapeHint"
	escape.visible = false
	escape.mouse_filter = Control.MOUSE_FILTER_IGNORE
	escape.add_theme_constant_override("outline_size", 2)
	escape.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.8))
	flee.add_child(escape)
	var parts: Array[Control] = [flee, hit, word, label_it, assist, save, own_health, target, health, buffer, state, fight, pose]
	for label: String in label_buttons:
		parts.append(label_buttons[label])
	for word: String in mood_buttons:
		parts.append(mood_buttons[word])
	parts.append(calls)
	for part: Control in parts:
		if part is Label:
			part.mouse_filter = Control.MOUSE_FILTER_IGNORE
			(part as Label).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(part)
	visible = false

## How wide the line stands on one line: every part that shows, the gaps between them and the ground's margins.
func full_width() -> float:
	var width: float = 0.0
	var parts: int = 0
	for child: Node in row.get_children():
		var part := child as Control
		if part != null and part.visible:
			width += part.get_combined_minimum_size().x
			parts += 1
	width += float(row.get_theme_constant("h_separation")) * maxf(float(parts - 1), 0.0)
	var ground: StyleBox = get_theme_stylebox("panel")
	return width + (ground.get_margin(SIDE_LEFT) + ground.get_margin(SIDE_RIGHT) if ground != null else 0.0)

func bind(source: TargetState, sender: Callable, session_gate: SessionGate, group_state: GroupState = null) -> void:
	targets = source
	send = sender
	gate = session_gate
	if gate != null and not gate.vitals_source.is_valid():
		gate.vitals_source = func() -> CharVitals: return targets.vitals if targets != null else null
	group = group_state
	if targets != null and not targets.aim_refused.is_connected(on_aim_refused):
		targets.aim_refused.connect(on_aim_refused)
	var feed: CombatFeed = targets.feed if targets != null else null
	if feed != null and not feed.assist.is_connected(on_assist):
		feed.assist.connect(on_assist)
		feed.rescue.connect(on_rescue)

## The action model the buttons ask before they send, and are dimmed by (see the head of the file).
func bind_actions(source: ActionModel) -> void:
	if model != null and model.noticed.is_connected(on_noticed):
		model.noticed.disconnect(on_noticed)
	model = source
	if model != null:
		model.noticed.connect(on_noticed)
	_shown = ""

## Whether a press of `action` about `facts` (ActionFacts.about()) sends now: the model's word, or yes without one.
func allowed(action: StringName, facts: Dictionary = {}) -> bool:
	return model == null or model.press(action, facts)

## The model's answer for `action` about `facts`, or {} without a model.
func answer_of(action: StringName, facts: Dictionary = {}) -> Dictionary:
	return model.state_of(action, null, facts) if model != null else {}

## What is known of the figure `id` of the room as an action's target.
func about(id: int) -> Dictionary:
	if targets == null:
		return {"kind": "none"}
	var opponent: int = -1
	if in_fight():
		opponent = targets.opponent_id()
		if opponent < 0:
			opponent = -2
	return ActionFacts.about(targets.chars, group, id, opponent, targets.friends)

## What Hit would be aimed at, for the model: the figure picked, else the opponent.
func hit_about() -> Dictionary:
	return about(targets.target_id()) if targets != null else {"kind": "none"}

## Whom a rescue of the buffer, or of the member Save names, is about: an ally someone is fighting.
static func rescue_about(id: int = -1) -> Dictionary:
	var facts: Dictionary = {"kind": "ally", "attacked": true}
	if id >= 0:
		facts["id"] = id
	return facts

## A press the model stopped: the button of that action flashes.
func on_noticed(action: StringName, answer: Dictionary) -> void:
	if bool(answer.get("sent", false)):
		return
	match String(action):
		"attack", "kill", "hit": ActionNotice.flash(hit)
		"assist": ActionNotice.flash(assist)
		"flee": ActionNotice.flash(flee)
		"rescue", "save": ActionNotice.flash(save if save.visible and not buffer.visible else buffer)

## A click on Aggressive or Wimpy: `change mood WORD` by the mood row, which waits for MUME's answer.
func press_mood(word: String) -> void:
	if moods != null:
		moods.choose_mood(word)

## Each mood pill: [shown, waiting]. Shown in a fight while MUME's mood is not that one; waiting while a mood
## change is out.
func mood_state(engaged: bool) -> Dictionary[String, Array]:
	var state: Dictionary[String, Array] = {}
	var said: String = moods.mood_now() if moods != null else ""
	var out: bool = moods != null and moods.waiting("mood")
	for word: String in mood_buttons:
		state[word] = [engaged and moods != null and not said.is_empty() and said != word, out]
	return state

## A click on Flee: `flee`, always (the model sends a flee whatever the rules say).
func press_flee() -> void:
	if allowed(&"flee"):
		dispatch("flee")

## A click on Hit: `kill <target>`, the target named exactly. Never without a target; nothing while the player's
## own pick is gone or the room has just changed under the target (TargetState.aim_held(), which says why); at
## a friend or one not to be angered only by the model's deliberate second press.
func press_hit() -> void:
	if targets == null or targets.aim_held() or targets.target_word().is_empty():
		return
	var whom: Dictionary = hit_about()
	# A line with no model has nobody to ask for the deliberate second press: a friend is simply not hit.
	if model == null and (bool(whom.get("friend", false)) or bool(whom.get("anger", false))):
		return
	if allowed(&"attack", whom):
		dispatch(targets.command(TargetState.ATTACK_VERB))

## A send the fight held back: its words stand on the line over the band, and Hit flashes.
func on_aim_refused(words: String) -> void:
	held_words = words
	if _hud != null:
		_hud.notice().say(words)
	ActionNotice.flash(hit)

## A click on Label it, and the `label.target` key: `label <the exact target> <the next free label>`, once; the
## button waits for Room.Chars to show the label. Nothing while the count may be off.
func press_label() -> void:
	var playing: bool = gate != null and gate.playing()
	if targets == null or not playing or targets.label_waiting():
		return
	var command: String = targets.label_command()
	if command.is_empty() or targets.aim_held():
		return
	if dispatch(command):
		targets.label_asked(command)
		refresh()

## A click on Target a, and the `target.label.a` key: the figure carrying that label is picked.
func press_target(label: String) -> void:
	if targets != null:
		targets.select_label(label)
		refresh()

## What FriendRules says of the figure `id`: {verdict, reason, title}, or {} with no rules or no figure.
func verdict_of(id: int) -> Dictionary:
	if targets == null or targets.friends == null or id < 0:
		return {}
	return targets.friends.verdict_of(targets.chars, group, id, targets.opponent_id())

## The resolver the buttons' keys are read from (FightKeys.bind()).
func bind_keys(table: InputBindings) -> void:
	bindings = table
	_shown = ""

## On a HUD the buttons show the HUD's keys from the moment the line stands on it.
func _enter_tree() -> void:
	var above: Node = get_parent()
	while above != null and not above is Hud:
		above = above.get_parent()
	_hud = above as Hud
	if _hud != null and not get_viewport().size_changed.is_connected(unfold):
		get_viewport().size_changed.connect(unfold)
	if above != null and bindings == null:
		bind_keys((above as Hud).bindings)

## The key bound exactly to a button's command (COMMANDS), or "" with no resolver or no key. `flee.hold`: "Space"
## while Space is bound to flee.
func key_of(action: StringName) -> String:
	if bindings == null:
		return ""
	if action == &"flee.hold":
		# The key held to aim an escape (shipped `hold:Space=#aim flee`; FEAT.478), whichever it is.
		for entry: Dictionary in bindings.entries():
			if entry["context"] == InputBindings.PLAY and InputBindings.first_word(str(entry["command"])) == "#aim":
				var spec: InputBindings.Spec = InputBindings.parse(str(entry["input"]))
				if spec != null and spec.chord != null and spec.event != "release":
					return spec.chord.shown()
		return ""
	return bindings.hint(COMMANDS.get(action, ""))

## A button's words. Its key is not among them (the user, 2026-10-01: hotkey hints off by default): the key
## is the button's hint, shown while Alt is held (KeyHints; refresh() sets it).
func with_key(_action: StringName, words: String) -> String:
	return words

## The key that flees: Space's (`flee.hold`) where it is bound, else `flee`'s.
func flee_action() -> StringName:
	return &"flee.hold" if not key_of(&"flee.hold").is_empty() else &"flee"

## Shows or hides the words over Flee, and stands them just above the button, from its left edge.
func place_escape(text: String) -> void:
	escape.text = text
	escape.visible = not text.is_empty()
	if escape.visible:
		escape.reset_size()
		escape.position = Vector2(2.0, -escape.get_combined_minimum_size().y - 1.0)

## Sends `command`, and says whether it went.
func dispatch(command: String) -> bool:
	if not send.is_valid():
		return false
	var went: Variant = send.call(command)
	return went == null or bool(went)

# -- Assist and rescue -------------------------------------------------------------------------

## A click on Assist: `assist <name>` for whoever the button names; nothing with nobody to name.
func press_assist() -> void:
	request_assist(str(assist_ally().get("word", "")))

## `assist <word>`, sent once: the button waits for MUME's answer. The group's frames ask through this too (a
## double click on a member), so that the two share one wait.
func request_assist(word: String) -> void:
	var playing: bool = gate != null and gate.playing()
	if word.is_empty() or waiting("assist") or not playing:
		return
	var ally: Dictionary = assist_ally()
	var facts: Dictionary = about(int(ally.get("id", -1))) if str(ally.get("word", "")) == word else {}
	if not allowed(&"assist", facts if facts.has("id") else {"kind": "ally"}):
		return
	if dispatch("assist " + word):
		pending["assist"] = {"at": now(), "engaged": in_fight()}
		refresh()

## A click on the buffer: `rescue <name>` while it is an ally the opponent is on.
func press_rescue() -> void:
	request_rescue(rescue_word(), -1, rescue_about())

## The `rescue` key: the figure picked when that is an ally, else the buffer as the pill has it; nothing with
## neither.
func key_rescue() -> void:
	var word: String = key_rescue_word()
	var picked: bool = targets != null and not word.is_empty() and word != rescue_word()
	request_rescue(word, -1, about(targets.selected) if picked else rescue_about())

## `rescue <word>`, sent once: the pill waits for MUME's answer, whichever of the click and the key asked.
## `member` is the group's id of the one rescued where the button named a member (press_save()): the wait is over
## when the group no longer has them (a snapshot dropped them, TODO 12.6), not only after AWAIT_SECONDS.
func request_rescue(word: String, member: int = -1, facts: Dictionary = {}) -> void:
	var playing: bool = gate != null and gate.playing()
	if word.is_empty() or waiting("rescue") or not playing:
		return
	if not allowed(&"rescue", facts if not facts.is_empty() else {"kind": "ally"}):
		return
	if dispatch("rescue " + word):
		pending["rescue"] = {"at": now(), "buffer": buffer_name(), "member": member}
		refresh()

# -- Save, and the calls (TODO 12.3) -----------------------------------------------------------

## Whom Save would rescue now (GroupState.endangered(): {"id", "occupant", "rank", "title", "word"}), or {}: the one
## it named last while they still qualify and it is no longer than SAVE_HOLD since, unless someone is worse off.
func save_candidate() -> Dictionary:
	if group == null or targets == null or targets.chars == null:
		saving = {}
		return saving
	var all: Array[Dictionary] = group.endangered(targets.chars, buffer_name())
	if all.is_empty():
		saving = {}
		return saving
	var first: Dictionary = all[0]
	if not saving.is_empty() and int(saving["id"]) != int(first["id"]) and now() - _saving_since < SAVE_HOLD:
		for other: Dictionary in all:
			if int(other["id"]) == int(saving["id"]) and int(first["rank"]) <= int(other["rank"]):
				saving = other
				return saving
	if saving.is_empty() or int(saving["id"]) != int(first["id"]):
		_saving_since = now()
	saving = first
	return saving

## A click on Save, and the `save` key: `rescue <word>` for the one the button names, once; nothing with nobody.
func press_save() -> void:
	var playing: bool = gate != null and gate.playing()
	var one: Dictionary = save_candidate() if playing else {}
	request_rescue(str(one.get("word", "")), int(one.get("id", -1)), rescue_about(int(one.get("occupant", -1))))

## Whether the group has anyone but the player to call to.
func has_company() -> bool:
	return group != null and group.has_company()

## A click on Calls: the list of the group's calls opens over the button, or closes.
func press_calls() -> void:
	if _hud != null:
		_hud.group_calls().toggle(calls)

## What the `rescue` key would type: the picked ally's word, else the buffer's (rescue_word()), else "".
func key_rescue_word() -> String:
	var chars: RoomChars = targets.chars if targets != null else null
	if chars != null and targets.selected >= 0 and chars.occupants.has(targets.selected) \
			and is_ally(chars.occupants[targets.selected]):
		return chars.target_for(targets.selected)
	return rescue_word() if targets != null else ""

func waiting(key: String) -> bool:
	return pending.has(key)

## MMapper.Combat.Event `assist`: the player's own, or a refusal, is MUME's answer to the click.
func on_assist(phase: String, helper: String, _ally: String, _event: Dictionary) -> void:
	if phase == "refused" or CombatFeed.is_you(helper):
		pending.erase("assist")

## MMapper.Combat.Event `rescue`: the player's own (done, failed or refused) answers the click.
func on_rescue(phase: String, rescuer: String, _rescued: String, _event: Dictionary) -> void:
	if not phase.is_empty() or CombatFeed.is_you(rescuer):
		pending.erase("rescue")

func settle_pending() -> void:
	for key: String in pending.keys():
		var entry: Dictionary = pending[key]
		var answered: bool = false
		match key:
			"assist": answered = in_fight() and not bool(entry["engaged"])
			"rescue":
				var member: int = int(entry.get("member", -1))
				answered = buffer_name() != str(entry["buffer"]) \
					or (member >= 0 and group != null and group.member_of(member).is_empty())
		if answered or now() - float(entry["at"]) > AWAIT_SECONDS:
			pending.erase(key)

func in_fight() -> bool:
	return gate != null and gate.in_fight_self()

## Whom the opponent is fighting, as Char.Vitals names it, or "".
func buffer_name() -> String:
	return targets.vitals.buffer() if in_fight() else ""

## Whether `name` is the player: MUME's "you", or the character's own name.
func is_self(name: String) -> bool:
	var said: String = RoomChars.bare_name({"name": name}).to_lower()
	if said.is_empty():
		return false
	if GroupState.names_you(said):
		return true
	var own: String = targets.vitals.character.to_lower() if targets != null and targets.vitals != null else ""
	if own.is_empty() and targets != null and targets.chars != null:
		own = targets.chars.own_name.to_lower()
	return not own.is_empty() and said == own

## The id in Room.Chars of whoever is called `name` (asterisks and articles aside), or -1.
static func occupant_named(chars: RoomChars, name: String) -> int:
	var wanted: String = RoomChars.bare_name({"name": name}).to_lower()
	if chars == null or wanted.is_empty():
		return -1
	for id: int in chars.order:
		if chars.occupants.has(id) and RoomChars.bare_name(chars.occupants[id]).to_lower() == wanted:
			return id
	return -1

## Whether a member is known to be in another room than the player: both `mapid`s said, and different.
func elsewhere(member: Dictionary) -> bool:
	var there: int = int(CharVitals.number(member.get("mapid"), 0.0))
	if group == null or there <= 0:
		return false
	var own: Dictionary = group.own_member()
	var here: int = int(CharVitals.number(own.get("mapid"), 0.0))
	return not own.is_empty() and here > 0 and here != there

## What to type for whoever is called `name`: as Room.Chars counts it ("gandalf", "2.wolf") while in the room,
## else the name's keyword.
func word_for(name: String) -> String:
	var chars: RoomChars = targets.chars if targets != null else null
	var id: int = occupant_named(chars, name)
	if id >= 0:
		return chars.target_for(id)
	return RoomChars.keyword({"name": name})

## Whether a figure in the room is one to assist or rescue: a member of the group, or a player who is no enemy.
func is_ally(mob: Dictionary) -> bool:
	if is_self(str(mob.get("name", ""))):
		return false
	if group != null and group.member_called(str(mob.get("name", ""))) != 0:
		return true
	return RoomChars.is_player(mob) and RoomChars.kind(mob) != RoomChars.TYPE_ENEMY

## Whom Assist would help: {"word": what to type, "title": the name on the button, "id": its Room.Chars id or
## -1}; empty with nobody to name.
func assist_ally() -> Dictionary:
	if targets == null:
		return {}
	var chars: RoomChars = targets.chars
	if chars != null and targets.selected >= 0 and chars.occupants.has(targets.selected):
		var mob: Dictionary = chars.occupants[targets.selected]
		if is_ally(mob):
			return {"word": chars.target_for(targets.selected), "title": RoomChars.title(mob), "id": targets.selected}
	var head: Dictionary = group.leader_member() if group != null else {}
	if head.is_empty() or elsewhere(head):
		return {}
	var name: String = str(head.get("name", ""))
	var word: String = word_for(name)
	if word.is_empty():
		return {}
	return {"word": word, "title": RoomChars.title(head), "id": occupant_named(chars, name)}

## Whether the one Assist names is in a fight, by Room.Chars: the line comes up for it.
func ally_fighting(ally: Dictionary) -> bool:
	var id: int = int(ally.get("id", -1))
	return id >= 0 and targets.chars != null and targets.chars.occupants.has(id) \
		and RoomChars.in_combat(targets.chars.occupants[id])

## What to type to rescue the buffer, or "" where it is nobody to rescue: the player, or no ally.
func rescue_word() -> String:
	var name: String = buffer_name()
	if name.is_empty() or is_self(name):
		return ""
	var chars: RoomChars = targets.chars
	var id: int = occupant_named(chars, name)
	var ally: bool = (group != null and group.member_called(name) != 0) or (id >= 0 and is_ally(chars.occupants[id]))
	return word_for(name) if ally else ""

func now() -> float:
	return Time.get_ticks_msec() / 1000.0

## Read afresh every frame rather than on a signal: the target's word changes whenever anyone
## before it in the room comes or goes, since MUME renumbers them, not only when the target does.
## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(_delta: float) -> void:
	FrameBudget.begin(&"hud.target_bar")
	process_frame_work(_delta)
	FrameBudget.end(&"hud.target_bar")

func process_frame_work(_delta: float) -> void:
	refresh()
	fold_to_fit()

func refresh() -> void:
	if targets == null:
		return
	var playing: bool = gate != null and gate.playing()
	var vitals: CharVitals = targets.vitals
	var engaged: bool = in_fight()
	var aim: String = targets.target_word() if playing else ""
	var id: int = targets.target_id() if playing else -1
	var opponent: int = targets.opponent_id() if playing and engaged else -1
	var name_text: String = target_name(id)
	var condition: String = ""
	if engaged and (id < 0 or id == opponent):
		condition = vitals.opponent_condition()
		if name_text.is_empty():
			name_text = RoomChars.title({"name": vitals.opponent()})
	var own: String = without_riding(targets.state_words()) if playing else ""
	var on_you: int = targets.attackers() if playing else 0
	var pinned: String = ""
	if on_you > 1:
		pinned = "%d on you" % on_you
	elif on_you == 1:
		pinned = "Pinned"
	elif engaged:
		pinned = "Free to leave"
	var doing: String = target_state(id)
	settle_pending()
	# Whom the opponent is on, shown beside the opponent's health only.
	var held: String = buffer_name() if playing and engaged and (id < 0 or id == opponent) else ""
	var held_self: bool = is_self(held)
	var held_text: String = ""
	# The player's own hit points, first of the prompt's pieces: the figures where MUME gave them, else its word.
	var own_shown: bool = playing and engaged and vitals != null and vitals.fraction("hp") >= 0.0
	var own_figures: String = vitals.figures("hp") if own_shown else ""
	var own_word: String = vitals.word("hp") if own_shown and own_figures.is_empty() else ""
	var own_share: float = vitals.fraction("hp") if own_shown else -1.0
	if held_self:
		held_text = "→ you"
	elif not held.is_empty():
		held_text = ("→ %s %s" % [RoomChars.title({"name": held}), vitals.buffer_condition().to_lower()]).strip_edges()
	var rescuable: bool = not held.is_empty() and not rescue_word().is_empty()
	# The rescue key beside the buffer only while the key would rescue the one the pill names.
	var rescue_key: String = key_of(&"rescue") if rescuable and key_rescue_word() == rescue_word() else ""
	var ally: Dictionary = assist_ally() if playing else {}
	var helping: bool = not ally.is_empty() and ally_fighting(ally)
	# A friend, or one not to be angered: the button says so, and a press is the model's to stop.
	var spared: String = FriendRules.words_of(verdict_of(id)) if playing else ""
	var friendly: bool = not spared.is_empty()
	var lost: bool = playing and targets.lost and id < 0
	var flee_text: String = with_key(flee_action(), FLEE_TEXT)
	var hit_text: String = spared if friendly else with_key(&"attack", HIT_TEXT)
	# The very words a press sends.
	var sends: String = TargetState.NO_TARGET_WORDS if lost else ("%s %s" % [TargetState.ATTACK_VERB, aim] if not aim.is_empty() else "")
	var beside: bool = playing and not aim.is_empty() and targets.aim_beside_friend()
	var labels: Dictionary[String, int] = {}
	if playing:
		labels = targets.room_labels()
	# A friend wants no label: nobody means to hit him by it.
	var can_label: bool = playing and not targets.label_command().is_empty() and not spared.begins_with(FriendRules.WORDS[FriendRules.FRIEND])
	var labelling: bool = playing and targets.label_waiting()
	var assist_words: String = "%s %s" % [ASSIST_TEXT, ally["title"]] if not ally.is_empty() else ASSIST_TEXT
	# The key only where it would do something: with nobody to assist the button is plain, and shorter.
	var assist_text: String = with_key(&"assist", assist_words) if not ally.is_empty() else assist_words
	# What Space held does, in a fight, where Space is the key and the window has the room.
	# The words over Flee were a hint, and are one now: the flee key's bubble says them.
	var gesture: String = ""
	var escape_note: String = ESCAPE_TEXT % key_of(&"flee.hold") if playing and engaged and not key_of(&"flee.hold").is_empty() else ""
	var dying: Dictionary = save_candidate() if playing else {}
	var save_text: String = with_key(&"save", "%s %s" % [SAVE_TEXT, dying["title"]]) if not dying.is_empty() else ""
	var company: bool = playing and _hud != null and has_company()
	var mood_pills: Dictionary[String, Array] = mood_state(playing and engaged)
	# What the model says of each button's action now: how lit it is.
	var flee_answer: Dictionary = answer_of(&"flee") if playing else {}
	var flee_alpha: float = 1.0 if bool(flee_answer.get("held", false)) else minf(1.0, maxf(ActionNotice.alpha_of(flee_answer), ActionNotice.USELESS_ALPHA))
	var hit_alpha: float = ActionNotice.alpha_of(answer_of(&"attack", about(id))) if playing and not aim.is_empty() and not friendly else 1.0
	var label_keys: PackedStringArray = [key_of(&"label.target")]
	for label: String in label_buttons:
		label_keys.append(key_of(StringName("target.label." + label)))
	var assist_alpha: float = ActionNotice.alpha_of(answer_of(&"assist", about(int(ally.get("id", -1))) if int(ally.get("id", -1)) >= 0 else {"kind": "ally"})) \
		if not ally.is_empty() else 1.0
	var rescue_alpha: float = ActionNotice.alpha_of(answer_of(&"rescue", rescue_about())) if rescuable else 1.0
	var save_alpha: float = ActionNotice.alpha_of(answer_of(&"rescue", rescue_about(int(dying.get("occupant", -1))))) if not dying.is_empty() else 1.0
	var seen: String = "|".join(PackedStringArray([str(playing), aim, name_text, condition, doing, pinned, own, str(engaged),
		held_text, str(rescuable), str(ally.get("title", "")), str(ally.get("word", "")), str(helping), str(friendly),
		str(waiting("assist")), str(waiting("rescue")), flee_text, hit_text, assist_text, gesture, save_text, str(company),
		key_of(flee_action()), key_of(&"attack"), key_of(&"assist"), key_of(&"save"), rescue_key, escape_note,
		str(flee_alpha), str(hit_alpha), str(assist_alpha), str(rescue_alpha), str(save_alpha),
		sends, str(lost), str(beside), ",".join(PackedStringArray(labels.keys())), str(can_label), str(labelling),
		",".join(label_keys), str(mood_pills), key_of(&"mood.aggressive"), key_of(&"mood.wimpy"),
		str(own_shown), own_figures, own_word, str(own_share), str(vitals.estimated("hp") if own_shown else false), str(folded)]))
	if seen == _shown:
		return
	_shown = seen
	KeyHints.set_hint(label_it, label_keys[0])
	label_it.visible = can_label or labelling
	label_it.disabled = labelling
	label_it.modulate.a = WAITING_ALPHA if labelling else 1.0
	# Beside a friend of the same keyword the label is the safe way: the button is lit.
	HudStyle.tint(label_it, &"warning" if beside else &"text")
	var number: int = 0
	for label: String in label_buttons:
		number += 1
		label_buttons[label].visible = labels.has(label)
		KeyHints.set_hint(label_buttons[label], label_keys[number])
	for which: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		if friendly:
			hit.add_theme_color_override(which, HudStyle.ink(hit, &"warning"))
		else:
			hit.remove_theme_color_override(which)
	# The keys, as hints (KeyHints): each only where the key would do something.
	KeyHints.set_hint(flee, escape_note if not escape_note.is_empty() else key_of(flee_action()))
	KeyHints.set_hint(hit, key_of(&"attack"))
	KeyHints.set_hint(assist, key_of(&"assist") if not ally.is_empty() else "")
	KeyHints.set_hint(save, key_of(&"save"))
	KeyHints.set_hint(buffer, KeyHints.worded(rescue_key, "rescue") if not rescue_key.is_empty() else "")
	flee.text = flee_text
	hit.text = hit_text
	place_escape(gesture)
	assist.text = assist_text
	assist.disabled = ally.is_empty() or waiting("assist")
	assist.modulate.a = WAITING_ALPHA if waiting("assist") else assist_alpha
	flee.modulate.a = flee_alpha
	hit.modulate.a = hit_alpha
	save.text = save_text
	save.visible = not save_text.is_empty()
	save.disabled = waiting("rescue")
	save.modulate.a = WAITING_ALPHA if waiting("rescue") else save_alpha
	calls.visible = company
	for word: String in mood_buttons:
		var pill: Button = mood_buttons[word]
		pill.visible = bool(mood_pills[word][0])
		pill.disabled = bool(mood_pills[word][1])
		pill.modulate.a = WAITING_ALPHA if pill.disabled else 1.0
		KeyHints.set_hint(pill, key_of(StringName("mood." + word)))
	buffer.text = held_text
	buffer.visible = not held_text.is_empty()
	buffer.disabled = not rescuable or waiting("rescue")
	buffer.modulate.a = WAITING_ALPHA if waiting("rescue") else rescue_alpha
	# A pill only where a click does something; otherwise the words alone, taking no click.
	buffer.mouse_filter = Control.MOUSE_FILTER_STOP if rescuable else Control.MOUSE_FILTER_IGNORE
	buffer.add_theme_stylebox_override("normal", _buffer_pill if rescuable else _buffer_plain)
	buffer.add_theme_stylebox_override("disabled", _buffer_pill if rescuable else _buffer_plain)
	buffer.add_theme_stylebox_override("hover", _buffer_hover if rescuable else _buffer_plain)
	buffer.add_theme_stylebox_override("pressed", _buffer_pressed if rescuable else _buffer_plain)
	var held_colour: Color = HudStyle.ink(buffer, &"danger") if held_self else HudStyle.ink(buffer, &"text")
	for which: String in ["font_color", "font_disabled_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		buffer.add_theme_color_override(which, held_colour)
	target.text = name_text
	target.visible = not name_text.is_empty()
	word.text = sends
	word.visible = not sends.is_empty()
	HudStyle.tint(word, &"warning" if lost or beside else &"text_dim")
	health.visible = not name_text.is_empty()
	# In steps, one segment for each of MUME's words from Awful to Healthy, always in the hit points' red (FIX.137).
	var share: float = TargetMarker.fill_of(condition, maxf(health.size.x, HEALTH_SIZE.x) - 2.0) if not condition.is_empty() else -1.0
	health.set_state(share, condition.capitalize(), "", false, "")
	health.set_danger(false)
	own_health.visible = own_shown
	own_health.set_state(own_share, own_word, own_figures, own_shown and vitals.estimated("hp"), "")
	add_theme_stylebox_override("panel", _fight_ground if playing and engaged else _ground)
	state.text = doing
	state.visible = not doing.is_empty() and not is_folded(state)
	fight.text = pinned
	fight.visible = not pinned.is_empty() and not is_folded(fight)
	# Warm while the player is pinned: that is the state in which moving does not work.
	HudStyle.tint(fight, &"warning" if on_you > 0 else &"text_dim")
	pose.text = own
	pose.visible = not own.is_empty() and not is_folded(pose)
	# Lit while the player's own pick is gone, so that a click says "No target: Tab or click".
	hit.disabled = aim.is_empty() and not lost
	var show: bool = playing and (engaged or not aim.is_empty() or not own.is_empty() or helping or not dying.is_empty()
		or lost or not labels.is_empty())
	if show != visible:
		visible = show
		shown_changed.emit(show)
	# A fold holds for one fight.
	if not (show and engaged) and folded > 0:
		folded = 0
		_shown = ""

## Whether `part` is folded away now (FOLD_ORDER, fold_to_fit()).
func is_folded(part: Control) -> bool:
	var at: int = FOLD_ORDER.find(String(part.name))
	return at >= 0 and at < folded

## One more of FOLD_ORDER folds while the line on one line is wider than the HUD gives it (it would wrap), each a
## frame after the last, until it fits or all have folded. Only on a HUD: a line alone is as wide as it likes. Only in a
## fight: refresh() drops a fold out of one ("a fold holds for one fight"), so a fold there would come and go every
## frame (the review of 2026-12-03, A5); out of a fight the line wraps instead.
func fold_to_fit() -> void:
	if _hud == null or not visible or size.x <= 0.0 or folded >= FOLD_ORDER.size() or not in_fight():
		return
	if full_width() > size.x + 0.5:
		folded += 1
		_shown = ""
		refresh()

## The window resized: the line unfolds, and folds again as the new width needs.
func unfold() -> void:
	if folded > 0:
		folded = 0
		_shown = ""

## The player's state words less "Riding", which the mode letters show all the time: a
## rider with no fight and no target has nothing for this line to say.
static func without_riding(words: String) -> String:
	var parts: PackedStringArray = []
	for part: String in words.split(" · ", false):
		if part != "Riding":
			parts.append(part)
	return " · ".join(parts)

## The target's name as its nameplate has it, or "".
func target_name(id: int) -> String:
	if id < 0 or targets.chars == null or not targets.chars.occupants.has(id):
		return ""
	return RoomChars.title(targets.chars.occupants[id])

## "Fighting you · Bashed · Casting": what Room.Chars and the figure say the target is doing.
func target_state(id: int) -> String:
	if id < 0 or targets.chars == null or not targets.chars.occupants.has(id):
		return ""
	var mob: Dictionary = targets.chars.occupants[id]
	var parts: PackedStringArray = []
	var view: EntityView = targets.occupants.view_of(id) if targets.occupants != null else null
	if view != null and view.target() == "bashed":
		parts.append("Bashed")
	var position: Variant = mob.get("position")
	if position is String and not (position as String).is_empty() \
			and not (position as String).to_lower() in ["standing", "fighting"]:
		parts.append((position as String).capitalize())
	if RoomChars.fights_you(mob):
		parts.append("Fighting you")
	elif RoomChars.in_combat(mob):
		parts.append("Fighting")
	if view != null and view.casting:
		parts.append("Casting")
	return " · ".join(parts)
