class_name DoorRow
extends PanelContainer

# The door row (TODO 8.13 step 6; the user, 2026-10-01, answer 9: "door buttons": open, close, unlock and lock a
# direction, and the door skills and spells on a direction; in powwow he kept the current door in a variable, with
# bindings and aliases that apply a skill to it). On the band's upper row, right of the smart panel, while the
# body's room has a door the client may name:
#
#   ( east · gate ▸ ) ( Open ) ( Close ) ( Unlock ) ( Lock ) ( Bash ) ( Pick ) ( Knock ) ( Call ) ( Say open ) ( Melt the ice )
#
#   - the current door: its direction and its name, "exit" where no name is known. A click, or the `door.next` key,
#     goes to the room's next door (the "▸" stands only where there are several);
#   - Open, Close, Unlock, Lock: `open gate east`, the door's word by the Discovery setting (MapDoorWord, as the
#     Ctrl+keypad keys' `open $map.door.north north` reads it; data/config/system/keys.txt), as his powwow sent
#     `open ${door}` with the door kept as a name and a direction;
#   - the door skills: Bash (`bash exit south`), Break (`cast 'break door' ..`), Pick, Block (`cast 'block door' ..`)
#     stand only where the character knows the skill (the quiet `prac`, MMapper.Char.Skills), dim with "?" while
#     that is not known; Knock is anybody's;
#   - Call (`call`) outside, where no guard is in the room, and Say open (`say open`) inside, where guards are: the
#     user's rule for the keepers who open a gate (G.17); rarely both, so one of them stands at a time;
#   - a place action that applies here (PlaceActions, data/place_actions.json) as a lit button at the end.
#
# The doors, their names and their states are the action model's facts (ActionFacts.doors: the session puts them
# together from the map's doors as the Discovery setting offers them (MapDoorWord), the names the player typed or
# MUME printed this session, and DoorState's word on each). So this row never reads the map
# (docs/current/session-and-protocol.md, "Place actions and doors").
#
# A door's state colours the buttons: Open is dim at an open door, Close at a shut one, Unlock is lit at a locked
# one. MUME's own refusal of an Open is a state too, for as long as the model keeps it ("It seems to be locked."
# lights Unlock; "The ice layer is too thick ..." makes the door iced, and "Melt the ice" lights). Since step 3
# MMapper.Room.Door says the same and keeps it (locked, iced, blocked, broken, molten stay until the package says
# otherwise or the room is left), after a command the player typed as much as after a button of this row; and a
# refusal that comes as MMapper.Char.Refused is known by its reason code (REFUSED_STATES).
#
# Every button asks ActionModel.press() and then sends its one command; the keys (FightKeys: door.next,
# door.open.current, door.close.current, door.unlock, door.lock, door.bash, door.break, door.pick, door.block,
# door.knock, door.place, all unbound as shipped) call press(), which the clicks call. **Nothing is sent without a
# press.**
#
# Where the upper row has no room for it beside the followers' orders it folds into one pill, "Door ▸", which opens
# the row over itself (set_folded(), as the order row folds).

signal shown_changed(on: bool)

## The buttons, in the row's order: the command ($door the current door's word, $dir its direction: filled here, not
## the player's variables), the action the model is asked about, and what the character must know for it to stand.
## MUME's syntax is `<verb> <door name> [direction]`
## (https://mume.org/help/open, /help/pick, /help/knock; the logs: `open exit s` log-2005.09.05-19.23.16.txt:463,
## `bash exit n` log-2005.12.14-01.29.22.txt:11208, `pick exit n` log-2005.09.08-04.32.26.txt:12114, `cast normal
## 'break door' door n` log-2005.09.03-02.28.34.txt:2035, `cast normal 'block door' exit e`
## log-2005.09.08-04.32.26.txt:6926, `knock exit e` log-2006.08.02-17.30.57.txt:59191).
const ACTIONS: Array[Dictionary] = [
	{"key": "open", "text": "Open", "send": "open $door $dir", "action": "door.open"},
	{"key": "close", "text": "Close", "send": "close $door $dir", "action": "door.close"},
	{"key": "unlock", "text": "Unlock", "send": "unlock $door $dir", "action": "door.unlock"},
	{"key": "lock", "text": "Lock", "send": "lock $door $dir", "action": "door.lock"},
	{"key": "bash", "text": "Bash", "send": "bash $door $dir", "action": "door.bash", "requires": [{"skill": "bash"}]},
	{"key": "break", "text": "Break", "send": "cast 'break door' $door $dir", "action": "door.break", "requires": [{"spell": "break door"}]},
	{"key": "pick", "text": "Pick", "send": "pick $door $dir", "action": "door.pick", "requires": [{"skill": ["pick", "pick lock"]}]},
	{"key": "block", "text": "Block", "send": "cast 'block door' $door $dir", "action": "door.block", "requires": [{"spell": "block door"}]},
	{"key": "knock", "text": "Knock", "send": "knock $door $dir", "action": "door.knock"},
	# For a keeper to open it (TODO G.17). MUME: "You call for the gate to be opened."; the user's logs call at every
	# kind of door (rockface 394, gate 385, door 246, towerdoor 196, ironbars, irondoor...: 1,532 calls). The user,
	# 2026-10-04: "Knock, call and say open, though call and say open are usually munually exclusive. Either its inside
	# and there are guards or its outside and you call": Say open stands where guards are in the room (inside), Call
	# where none is (outside); their keys send either anywhere.
	{"key": "call", "text": "Call", "send": "call", "action": "door.call", "side": "outside"},
	{"key": "say_open", "text": "Say open", "send": "say open", "action": "door.say_open", "side": "inside"},
]
## The key table's action of each button (FightKeys).
const KEY_ACTIONS: Dictionary[String, StringName] = {"open": &"door.open.current", "close": &"door.close.current",
	"unlock": &"door.unlock", "lock": &"door.lock", "bash": &"door.bash", "break": &"door.break", "pick": &"door.pick",
	"block": &"door.block", "knock": &"door.knock", "call": &"door.call", "say_open": &"door.say_open"}
## The words of a creature's name that make it a guard, by whom a gate is opened from inside on `say open` (G.17).
const GUARD_WORDS: PackedStringArray = ["guard", "gatekeeper", "gatekeep", "doorwarden", "warden", "sentry", "sentinel",
	"watchman", "porter", "doorman"]
## The words of a door's name that make it a gate a keeper may open on a call (G.17): the portcullises, gates and
## drawbridges of towns and keeps.
const GATE_WORDS: PackedStringArray = ["portcullis", "gate", "gates", "drawbridge", "bars", "grate", "grating"]
const ANY_DOOR: String = "exit"
const SEVERAL: String = " ▸"
const UNSURE: String = " ?"
const PILL_TEXT: String = "Door ▸"
const NEXT_NOTE: String = "the next door"
## The rule of a refusal MUME gave an Open -> the state the door is then in.
const LEARNT_STATES: Dictionary[String, String] = {"door.locked": "locked", "door.iced": "iced", "door.blocked": "blocked"}
## The same by MMapper's reason code, where the refusal came as MMapper.Char.Refused (step 3).
const REFUSED_STATES: Dictionary[String, String] = {"door-locked": "locked", "door-iced": "iced", "door-blocked": "blocked"}
## The states in which a door is not open, as far as MUME said.
const SHUT: PackedStringArray = ["closed", "locked", "iced", "blocked", "molten"]
## The states the current door's pill says in words.
const NOTED: PackedStringArray = ["locked", "iced", "blocked", "molten", "broken"]
const DIM_ALPHA: float = 0.5
const UNSURE_ALPHA: float = 0.62
const PLACE_MOST: int = 2
const WARM := Color(0.93, 0.66, 0.36)

## The body's room's people, for the guards (G.17); set by the HUD (Hud.bind_bars()).
var chars: RoomChars = null
var model: ActionModel
var places: PlaceActions
var send: Callable
var gate: SessionGate

var row := HBoxContainer.new()
## Everything but the place actions: on the row, or in the strip over the pill while folded.
var inner := HBoxContainer.new()
var which := Button.new()
var buttons: Dictionary[String, Button] = {}
var place_buttons: Array[Button] = []
var pill := Button.new()
var strip := PanelContainer.new()
var folded: bool = false
var strip_open: bool = false

## The direction of the current door, "" for none; and the room it was picked in.
var current: String = ""
## The place actions that apply now (PlaceActions.offers()), the ones shown first.
var offers: Array[Dictionary] = []
## How many commands the row's presses have sent (a press sends one or none).
var sends: int = 0
var _room: String = ""
var _picked: bool = false
var _shown: String = ""
var _styles: Dictionary = {}

func _init() -> void:
	name = "DoorRow"
	add_theme_stylebox_override("panel", HudStyle.soft_panel(&"surface_soft", HudStyle.ROUND, 4.0, 2.0))
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_SHRINK_END
	for box: HBoxContainer in [row, inner]:
		box.add_theme_constant_override("separation", 5)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	HudStyle.soft_button(pill, PILL_TEXT, HudStyle.TINY_SIZE)
	pill.name = "Pill"
	pill.visible = false
	pill.pressed.connect(func() -> void:
		strip_open = not strip_open
		place_strip())
	row.add_child(pill)
	strip.name = "Folded"
	strip.add_theme_stylebox_override("panel", HudStyle.soft_panel(&"surface_dense", HudStyle.ROUND, 4.0, 2.0))
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.visible = false
	pill.add_child(strip)
	inner.name = "Door"
	row.add_child(inner)
	HudStyle.soft_button(which, "", HudStyle.TINY_SIZE)
	which.name = "Which"
	which.tooltip_text = NEXT_NOTE
	HudStyle.tint(which, &"title")
	which.pressed.connect(next_door)
	inner.add_child(which)
	for action: Dictionary in ACTIONS:
		var button := Button.new()
		HudStyle.soft_button(button, str(action["text"]), HudStyle.TINY_SIZE)
		button.name = str(action["key"]).capitalize()
		button.pressed.connect(press.bind(str(action["key"])))
		inner.add_child(button)
		buttons[str(action["key"])] = button
	var normal: StyleBoxFlat = (HudStyle.theme_box(which, &"normal") as StyleBoxFlat).duplicate()
	var lit: StyleBoxFlat = normal.duplicate()
	lit.bg_color = Color(0.42, 0.27, 0.12, 0.8)
	lit.border_color = WARM
	lit.set_border_width_all(1)
	_styles = {"normal": normal, "lit": lit}
	for index: int in range(PLACE_MOST):
		var button := Button.new()
		HudStyle.soft_button(button, "", HudStyle.TINY_SIZE)
		button.name = "Place%d" % (index + 1)
		button.visible = false
		button.pressed.connect(press_place.bind(index))
		row.add_child(button)
		place_buttons.append(button)
	visible = false

## The way a command goes to MUME (returning whether it went), whether a character is in the game, and the place
## actions' data (read here where none is given).
func bind(sender: Callable, session_gate: SessionGate, actions: PlaceActions = null) -> void:
	send = sender
	gate = session_gate
	places = actions
	if places == null:
		places = PlaceActions.new()
		places.load_all()
	_shown = ""
	refresh()

## The action model: its facts carry the room's doors, and every press is asked of it.
func bind_actions(source: ActionModel) -> void:
	model = source
	_shown = ""

func playing() -> bool:
	return gate != null and gate.playing()

func facts() -> ActionFacts:
	return model.current_facts() if model != null else null

# -- The doors ----------------------------------------------------------------------------------------------------

## The doors of the body's room the client may name ({dir, name, state, named_by}).
func doors() -> Array[Dictionary]:
	var given: ActionFacts = facts()
	var none: Array[Dictionary] = []
	return given.doors if given != null else none

## The current door, {} in a room with none. A room entered begins at its first door; a door picked stays the
## current one while the room has it.
func door() -> Dictionary:
	var all: Array[Dictionary] = doors()
	var room: String = facts().room if facts() != null else ""
	if room != _room:
		_room = room
		_picked = false
		current = ""
	for one: Dictionary in all:
		if str(one["dir"]) == current:
			return one
	current = str(all[0]["dir"]) if not all.is_empty() else ""
	return all[0] if not all.is_empty() else {}

## The click on the current door, and the `door.next` key: the room's next door. Nothing is sent.
func next_door() -> bool:
	var all: Array[Dictionary] = doors()
	if all.size() < 2:
		return false
	var at: int = 0
	for index: int in range(all.size()):
		if str(all[index]["dir"]) == current:
			at = index
	current = str(all[(at + 1) % all.size()]["dir"])
	_picked = true
	_shown = ""
	refresh()
	return true

## What `$door` is for a door: its name, or MUME's own word for any door that is not hidden.
## Whether a button stands on the row: Call outside (no guard in the room), Say open inside (a guard here), the rest
## always (G.17).
func stands_at(action: Dictionary, _one: Dictionary) -> bool:
	match str(action.get("side", "")):
		"outside":
			return not guards_here()
		"inside":
			return guards_here()
	return true

## Whether a press of the button may go: every one, by its button or its key.
static func pressable_at(_action: Dictionary, _one: Dictionary) -> bool:
	return true

## Whether a guard stands in the body's room (RoomChars, by the words of its name): the inside of a gate (G.17).
func guards_here() -> bool:
	if chars == null:
		return false
	for mob: Dictionary in chars.occupants.values():
		if RoomChars.is_player(mob):
			continue
		var named: String = str(mob.get("name", "")).to_lower()
		for word: String in GUARD_WORDS:
			if named.contains(word):
				return true
	return false

## Whether the door reads as a gate a keeper opens: its name is one of GATE_WORDS or ends in one ("wolfgate",
## "irongate"); an unnamed door is not.
static func is_gate(one: Dictionary) -> bool:
	var named: String = str(one.get("name", "")).to_lower()
	if named.is_empty():
		return false
	for word: String in GATE_WORDS:
		if named == word or named.ends_with(word):
			return true
	return false

static func word_of(one: Dictionary) -> String:
	var named: String = str(one.get("name", ""))
	return named if not named.is_empty() else ANY_DOOR

## The line a button sends for the current door, "" with no door: `open gate east`.
func command_of(key: String) -> String:
	var one: Dictionary = door()
	if one.is_empty():
		return ""
	for action: Dictionary in ACTIONS:
		if str(action["key"]) == key:
			return str(action["send"]).replace("$door", word_of(one)).replace("$dir", str(one["dir"]))
	return ""

## What a door action is about, for the model: the rules' action, the door's direction (its exit's flags are the
## rule's `ahead`), and which door of which room (a refusal learnt of one door says nothing of the next).
func about(action: String, direction: String) -> Dictionary:
	return {"action": action, "dir": direction, "id": "%s:%s" % [_room, direction]}

## The state of a door: MUME's word on it, and over a door merely shut, what MUME's refusal of an Open just said.
func state_of(one: Dictionary) -> String:
	var state: String = str(one.get("state", "unknown"))
	if model == null or one.is_empty() or not state in ["closed", "unknown"]:
		return state
	var found: Dictionary = model.state_of(&"door.open", null, about("door.open", str(one["dir"])))
	if not bool(found.get("learnt", false)):
		return state
	return str(REFUSED_STATES.get(str(found.get("refused", "")), LEARNT_STATES.get(str(found.get("rule", "")), state)))

## The states the refusals say, by direction, for the place actions.
func learnt_states() -> Dictionary:
	var found: Dictionary = {}
	for one: Dictionary in doors():
		found[str(one["dir"])] = state_of(one)
	return found

## Whether a button stands for this character: ActionFacts.YES, NO (the skill is not known), or UNSAID.
func needed(action: Dictionary) -> int:
	if not action.has("requires") or facts() == null:
		return ActionFacts.YES
	return int(facts().requires(action["requires"] as Array)["answer"])

# -- Pressing -----------------------------------------------------------------------------------------------------

## A click on a button of the row, and its key: the model is asked, then the one command goes. True when it went.
func press(key: String) -> bool:
	var one: Dictionary = door()
	var line: String = command_of(key)
	if not playing() or line.is_empty() or not send.is_valid():
		return false
	for action: Dictionary in ACTIONS:
		if str(action["key"]) != key:
			continue
		if needed(action) == ActionFacts.NO or not pressable_at(action, one):
			return false
		if model != null and not model.press(StringName(str(action["action"])), about(str(action["action"]), str(one["dir"]))):
			ActionNotice.flash(buttons[key])
			return false
	var went: Variant = send.call(line)
	if went != null and not bool(went):
		return false
	sends += 1
	# The lock answered for: the refusal of the Open is no longer the door's state.
	if key in ["unlock", "pick", "break", "bash"] and model != null:
		model.forget_refusal("door.open")
	_shown = ""
	return true

## The place action shown at `index`, {} for none.
func place_offer(index: int = 0) -> Dictionary:
	return offers[index] if index >= 0 and index < offers.size() else {}

## A click on a place action, the `door.place` key, and the smart panel's press of its row 11: one command.
func press_place(index: int = 0) -> bool:
	var offer: Dictionary = place_offer(index)
	if not playing() or offer.is_empty() or not send.is_valid():
		return false
	var asked: String = "cast" if str(offer["command"]).begins_with("cast ") else "place"
	if model != null and not model.press(StringName("place." + str(offer["id"])), {"action": asked, "id": "%s:%s" % [_room, offer["id"]]}):
		if index < place_buttons.size():
			ActionNotice.flash(place_buttons[index])
		return false
	var went: Variant = send.call(str(offer["command"]))
	if went != null and not bool(went):
		return false
	sends += 1
	return true

# -- Folding ------------------------------------------------------------------------------------------------------

## Folds the row into the "Door ▸" pill, or puts it back.
func set_folded(on: bool) -> void:
	if on == folded:
		return
	folded = on
	strip_open = false
	var wanted: Node = strip if folded else row
	if inner.get_parent() != wanted:
		inner.get_parent().remove_child(inner)
		wanted.add_child(inner)
		if wanted == row:
			row.move_child(inner, 1)
	pill.visible = folded
	place_strip()

func place_strip() -> void:
	strip.visible = folded and strip_open
	if strip.visible:
		strip.reset_size()
		var room: Vector2 = strip.get_combined_minimum_size()
		strip.size = room
		strip.position = Vector2(0.0, -room.y - 3.0)

## How wide the row is with nothing folded: what the HUD asks before it folds it.
func full_width() -> float:
	var width: float = get_combined_minimum_size().x
	if folded:
		width += inner.get_combined_minimum_size().x - pill.get_combined_minimum_size().x
	return width

# -- What it shows ------------------------------------------------------------------------------------------------

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(_delta: float) -> void:
	FrameBudget.begin(&"hud.door_row")
	process_frame_work(_delta)
	FrameBudget.end(&"hud.door_row")

func process_frame_work(_delta: float) -> void:
	refresh()

func refresh() -> void:
	var one: Dictionary = door() if playing() and model != null else {}
	var show: bool = not one.is_empty()
	if show != visible:
		visible = show
		shown_changed.emit(show)
	if not show:
		if not _shown.is_empty() or not offers.is_empty():
			_shown = ""
			offers = []
		return
	# Everything shown follows the model's answers (its revision counts the facts, the refusals and their growing
	# old), the door picked, and the keys: taken again only when one of them changed.
	var parts: PackedStringArray = [str(model.revision), current, str(folded), hint_of(&"door.next"), hint_of(&"door.place"),
		str(guards_here())]
	for action: Dictionary in ACTIONS:
		parts.append(hint_of(KEY_ACTIONS[str(action["key"])]))
	var seen: String = "|".join(parts)
	if seen == _shown:
		return
	_shown = seen
	var state: String = state_of(one)
	offers = []
	if places != null:
		offers = places.offers(facts(), current, learnt_states())
	var several: bool = doors().size() > 1
	which.text = "%s · %s%s%s" % [one["dir"], word_of(one), " · " + state if state in NOTED else "", SEVERAL if several else ""]
	var learnt: bool = state in LEARNT_STATES.values()
	HudStyle.follow(which, [&"font_color"], func(c: Control) -> Color: return WARM if learnt else HudStyle.ink(c, &"title"))
	KeyHints.set_hint(which, KeyHints.worded(hint_of(&"door.next"), "%s · %s" % [state, NEXT_NOTE] if several else state))
	for action: Dictionary in ACTIONS:
		var key: String = action["key"]
		var button: Button = buttons[key]
		var need: int = needed(action)
		button.visible = need != ActionFacts.NO and stands_at(action, one)
		button.text = str(action["text"]) + (UNSURE if need == ActionFacts.UNSAID else "")
		var answer: Dictionary = model.state_of(StringName(str(action["action"])), null, about(str(action["action"]), str(one["dir"])))
		var lit: bool = key == "unlock" and state == "locked"
		var alpha: float = minf(tone_of(key, state), ActionNotice.alpha_of(answer))
		button.modulate.a = 1.0 if lit else (minf(alpha, UNSURE_ALPHA) if need == ActionFacts.UNSAID else alpha)
		for style: String in ["normal", "disabled"]:
			button.add_theme_stylebox_override(style, _styles["lit" if lit else "normal"])
		HudStyle.follow(button, [&"font_color"], func(c: Control) -> Color: return WARM if lit else HudStyle.ink(c, &"text"))
		KeyHints.set_hint(button, KeyHints.worded(hint_of(KEY_ACTIONS[key]), command_of(key)))
	for index: int in range(place_buttons.size()):
		var button: Button = place_buttons[index]
		var offer: Dictionary = place_offer(index)
		button.visible = not offer.is_empty()
		if offer.is_empty():
			continue
		var sure: bool = bool(offer["sure"])
		button.text = str(offer["label"]) + ("" if sure else UNSURE)
		button.modulate.a = 1.0 if sure else UNSURE_ALPHA
		for style: String in ["normal", "disabled"]:
			button.add_theme_stylebox_override(style, _styles["lit" if sure else "normal"])
		HudStyle.follow(button, [&"font_color"], func(c: Control) -> Color: return WARM if sure else HudStyle.ink(c, &"text"))
		var also: PackedStringArray = offer["also"]
		KeyHints.set_hint(button, KeyHints.worded(hint_of(&"door.place") if index == 0 else "",
			str(offer["command"]) + (" · or: " + ", ".join(also) if not also.is_empty() else "")))
	place_strip()

## How lit a button is for the door's state: dim where the state makes it pointless, and still a button.
static func tone_of(key: String, state: String) -> float:
	match key:
		"open", "unlock", "bash", "break", "pick":
			return DIM_ALPHA if state == "open" or (key == "open" and state == "broken") else 1.0
		"close":
			return DIM_ALPHA if state in SHUT or state == "broken" else 1.0
		"lock":
			return DIM_ALPHA if state in ["open", "locked", "broken"] else 1.0
	return 1.0

## A button's key: none (the door keys are bindings over $map.door.<dir> and $door, FEAT.400); the buttons stay clickable.
func hint_of(_action: StringName) -> String:
	return ""
