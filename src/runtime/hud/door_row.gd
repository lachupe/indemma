class_name DoorRow
extends PanelContainer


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
	{"key": "call", "text": "Call", "send": "call", "action": "door.call", "side": "outside"},
	{"key": "say_open", "text": "Say open", "send": "say open", "action": "door.say_open", "side": "inside"},
]
const KEY_ACTIONS: Dictionary[String, StringName] = {"open": &"door.open.current", "close": &"door.close.current",
	"unlock": &"door.unlock", "lock": &"door.lock", "bash": &"door.bash", "break": &"door.break", "pick": &"door.pick",
	"block": &"door.block", "knock": &"door.knock", "call": &"door.call", "say_open": &"door.say_open"}
const GUARD_WORDS: PackedStringArray = ["guard", "gatekeeper", "gatekeep", "doorwarden", "warden", "sentry", "sentinel",
	"watchman", "porter", "doorman"]
const GATE_WORDS: PackedStringArray = ["portcullis", "gate", "gates", "drawbridge", "bars", "grate", "grating"]
const ANY_DOOR: String = "exit"
const SEVERAL: String = " ▸"
const UNSURE: String = " ?"
const NEXT_NOTE: String = "the next door"
const LEARNT_STATES: Dictionary[String, String] = {"door.locked": "locked", "door.iced": "iced", "door.blocked": "blocked"}
const REFUSED_STATES: Dictionary[String, String] = {"door-locked": "locked", "door-iced": "iced", "door-blocked": "blocked"}
const SHUT: PackedStringArray = ["closed", "locked", "iced", "blocked", "molten"]
const NOTED: PackedStringArray = ["locked", "iced", "blocked", "molten", "broken"]
const DIM_ALPHA: float = 0.5
const UNSURE_ALPHA: float = 0.62
const PLACE_MOST: int = 2
const WARM := Color(0.93, 0.66, 0.36)
const DoorStateScript = preload("res://src/runtime/features/door_state.gd")

var chars: RoomChars = null
var model: ActionModel
var places: PlaceActions
var send: Callable
var gate: SessionGate
var read_explicit: Callable
var write_explicit: Callable
var quick: QuickButtons = null

var row := HFlowContainer.new()
var which := Button.new()
var buttons: Dictionary[String, Button] = {}
var place_buttons: Array[Button] = []

var current: String = ""
var offers: Array[Dictionary] = []
var sends: int = 0
var _room: String = ""
var _shown: String = ""
var _wanted: Dictionary[String, Dictionary] = {}
var _offered: Dictionary[String, QuickButtons.Entry] = {}
var _styles: Dictionary = {}
var _direction_letters: Dictionary[String, String] = Vocab.letters()

func _init() -> void:
	name = "DoorActions"
	add_theme_stylebox_override("panel", HudStyle.soft_panel(&"surface_dense", HudStyle.ROUND, 4.0, 2.0))
	mouse_filter = Control.MOUSE_FILTER_STOP
	size_flags_vertical = Control.SIZE_SHRINK_END
	row.add_theme_constant_override("h_separation", 5)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	HudStyle.soft_button(which, "", HudStyle.TINY_SIZE)
	which.name = "Which"
	which.tooltip_text = NEXT_NOTE
	HudStyle.tint(which, &"title")
	which.pressed.connect(next_door)
	row.add_child(which)
	for action: Dictionary in ACTIONS:
		var button := Button.new()
		HudStyle.soft_button(button, str(action["text"]), HudStyle.TINY_SIZE)
		button.name = str(action["key"]).capitalize()
		button.pressed.connect(press.bind(str(action["key"])))
		row.add_child(button)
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

func bind(sender: Callable, session_gate: SessionGate, actions: PlaceActions = null, bar: QuickButtons = null) -> void:
	send = sender
	gate = session_gate
	quick = bar
	places = actions
	if places == null:
		places = PlaceActions.new()
		places.load_all()
	_shown = ""
	refresh()

func bind_actions(source: ActionModel) -> void:
	model = source
	_shown = ""

func playing() -> bool:
	return gate != null and gate.playing()

func facts() -> ActionFacts:
	return model.current_facts() if model != null else null


func doors() -> Array[Dictionary]:
	var given: ActionFacts = facts()
	var none: Array[Dictionary] = []
	return given.doors if given != null else none

func door() -> Dictionary:
	var all: Array[Dictionary] = doors()
	var room: String = facts().room if facts() != null else ""
	if room != _room:
		_room = room
		hide()
		current = ""
	var specified: Dictionary = explicit_selection()
	if not specified.is_empty():
		var direction: String = str(specified["dir"])
		for one: Dictionary in all:
			if one["dir"] == direction or (direction.is_empty() and word_of(one) == specified["name"]):
				current = str(one["dir"])
				return one
		current = str(specified["dir"])
		return specified
	for one: Dictionary in all:
		if str(one["dir"]) == current:
			return one
	current = str(all[0]["dir"]) if not all.is_empty() else ""
	return all[0] if not all.is_empty() else {}

func explicit_word() -> String:
	return str(read_explicit.call()).strip_edges() if read_explicit.is_valid() else ""

func explicit_selection() -> Dictionary:
	var words: String = explicit_word()
	if words.is_empty():
		return {}
	var split: int = words.rfind(" ")
	var direction: String = DoorStateScript.direction_of(words.substr(split + 1)) if split >= 0 else ""
	return {"dir": direction, "name": words if direction.is_empty() else words.left(split).strip_edges()}

func selection_text() -> String:
	var one: Dictionary = door()
	if one.is_empty():
		return ""
	var direction: String = str(one["dir"])
	var named: String = word_of(one)
	return "%s · %s" % [_direction_letters.get(direction, direction), named] if not direction.is_empty() else named

func command_word() -> String:
	var one: Dictionary = door()
	if one.is_empty():
		return ""
	var direction: String = str(one["dir"])
	var named: String = word_of(one)
	return ("%s %s" % [named, direction]).strip_edges()

func next_door() -> bool:
	door()
	var all: Array[Dictionary] = doors()
	if all.size() < 2:
		return false
	var at: int = 0
	for index: int in range(all.size()):
		if str(all[index]["dir"]) == current:
			at = index
	var next: Dictionary = all[(at + 1) % all.size()]
	current = str(next["dir"])
	if not explicit_word().is_empty() and write_explicit.is_valid():
		write_explicit.call("%s %s" % [word_of(next), current])
	_shown = ""
	refresh()
	return true

func stands_at(action: Dictionary, _one: Dictionary) -> bool:
	match str(action.get("side", "")):
		"outside":
			return not guards_here()
		"inside":
			return guards_here()
	return true

static func pressable_at(_action: Dictionary, _one: Dictionary) -> bool:
	return true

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

func command_of(key: String) -> String:
	var one: Dictionary = door()
	if one.is_empty():
		return ""
	for action: Dictionary in ACTIONS:
		if str(action["key"]) == key:
			return str(action["send"]).replace("$door", word_of(one)).replace("$dir", str(one["dir"]))
	return ""

func about(action: String, direction: String) -> Dictionary:
	return {"action": action, "dir": direction, "id": "%s:%s" % [_room, direction]}

func state_of(one: Dictionary) -> String:
	var state: String = str(one.get("state", "unknown"))
	if model == null or one.is_empty() or not state in ["closed", "unknown"]:
		return state
	var found: Dictionary = model.state_of(&"door.open", null, about("door.open", str(one["dir"])))
	if not bool(found.get("learnt", false)):
		return state
	return str(REFUSED_STATES.get(str(found.get("refused", "")), LEARNT_STATES.get(str(found.get("rule", "")), state)))

func learnt_states() -> Dictionary:
	var found: Dictionary = {}
	for one: Dictionary in doors():
		found[str(one["dir"])] = state_of(one)
	return found

func needed(action: Dictionary) -> int:
	if not action.has("requires") or facts() == null:
		return ActionFacts.YES
	return int(facts().requires(action["requires"] as Array)["answer"])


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
	if not CommandButton.send(buttons[key], send.bind(line), CommandButton.Look.LIGHT):
		return false
	sends += 1
	if model != null:
		model.note_door_dealt_with(line)
	_shown = ""
	return true

func place_offer(index: int = 0) -> Dictionary:
	return offers[index] if index >= 0 and index < offers.size() else {}

func press_place(index: int = 0) -> bool:
	var offer: Dictionary = place_offer(index)
	if not playing() or offer.is_empty() or not send.is_valid():
		return false
	var asked: String = "cast" if str(offer["command"]).begins_with("cast ") else "place"
	if model != null and not model.press(StringName("place." + str(offer["id"])), {"action": asked, "id": "%s:%s" % [_room, offer["id"]]}):
		if index < place_buttons.size():
			ActionNotice.flash(place_buttons[index])
		return false
	var press: CommandPress = CommandPress.during(send.bind(str(offer["command"])), "place")
	if not press.went:
		return false
	if index < place_buttons.size():
		CommandButton.follow(place_buttons[index], press, CommandButton.Look.LIGHT)
	sends += 1
	return true


func toggle_actions() -> void:
	refresh()
	visible = has_door() and not visible

func has_door() -> bool:
	return playing() and not door().is_empty()


func _process(_delta: float) -> void:
	FrameBudget.begin(&"hud.door_row")
	process_frame_work(_delta)
	FrameBudget.end(&"hud.door_row")

func process_frame_work(_delta: float) -> void:
	refresh()

func refresh() -> void:
	var one: Dictionary = door() if playing() and model != null else {}
	if one.is_empty():
		hide()
		if not _shown.is_empty() or not offers.is_empty():
			_shown = ""
			offers = []
		_wanted.clear()
		offer_quick()
		return
	var parts: PackedStringArray = [str(model.revision), current, hint_of(&"door.next"), hint_of(&"door.place"),
		str(guards_here())]
	for action: Dictionary in ACTIONS:
		parts.append(hint_of(KEY_ACTIONS[str(action["key"])]))
	var seen: String = "|".join(parts)
	if seen == _shown:
		offer_quick()
		return
	_shown = seen
	var state: String = state_of(one)
	want_quick(one, state)
	offer_quick()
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

func want_quick(one: Dictionary, state: String) -> void:
	_wanted.clear()
	if not state in SHUT:
		return
	for action: Dictionary in ACTIONS:
		var key: String = action["key"]
		var label: String = ""
		if (key == "open" and state == "closed") or (key == "unlock" and state == "locked") \
				or (key == "pick" and state == "locked" and needed(action) == ActionFacts.YES):
			label = "%s %s · %s" % [action["text"], word_of(one), _direction_letters.get(str(one["dir"]), str(one["dir"]))]
		elif action.has("side") and stands_at(action, one) and (is_gate(one) or guards_here()):
			label = str(action["text"])
		if not label.is_empty() and needed(action) != ActionFacts.NO:
			_wanted[label] = {"key": key, "line": command_of(key)}

func offer_quick() -> void:
	if quick == null:
		return
	for label: String in _offered.keys():
		if not _wanted.has(label):
			if quick.entry_of(label) == _offered[label]:
				quick.take(label)
			_offered.erase(label)
	for label: String in _wanted:
		var line: String = _wanted[label]["line"]
		var old: QuickButtons.Entry = quick.entry_of(label)
		var mine: bool = old != null and old == _offered.get(label)
		if mine and old.command == line:
			continue
		if not mine and (old != null or quick.entries.size() >= QuickButtons.MOST):
			continue
		quick.put(label, line, QuickButtons.PRIORITY_SPARE)
		var entry: QuickButtons.Entry = quick.entry_of(label)
		entry.act = press.bind(str(_wanted[label]["key"]))
		_offered[label] = entry

static func tone_of(key: String, state: String) -> float:
	match key:
		"open", "unlock", "bash", "break", "pick":
			return DIM_ALPHA if state == "open" or (key == "open" and state == "broken") else 1.0
		"close":
			return DIM_ALPHA if state in SHUT or state == "broken" else 1.0
		"lock":
			return DIM_ALPHA if state in ["open", "locked", "broken"] else 1.0
	return 1.0

func hint_of(_action: StringName) -> String:
	return ""
