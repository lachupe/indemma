class_name InputBindings
extends RefCounted

signal laid_changed

const DIALOG: String = "dialog"
const TEXT: String = "text"
const LINE: String = "line"
const PLAY: String = "play"
const GLOBAL: String = "global"
## Top-most first.
const CONTEXTS: Array[String] = [DIALOG, LINE, TEXT, PLAY, GLOBAL]

const BUTTONS: Dictionary[String, MouseButton] = {
	"left": MOUSE_BUTTON_LEFT, "right": MOUSE_BUTTON_RIGHT,
	"mouse left": MOUSE_BUTTON_LEFT, "mouse right": MOUSE_BUTTON_RIGHT, "middle": MOUSE_BUTTON_MIDDLE,
	"wheel up": MOUSE_BUTTON_WHEEL_UP, "wheel down": MOUSE_BUTTON_WHEEL_DOWN,
	"wheel left": MOUSE_BUTTON_WHEEL_LEFT, "wheel right": MOUSE_BUTTON_WHEEL_RIGHT,
	"mouse 4": MOUSE_BUTTON_XBUTTON1, "mouse 5": MOUSE_BUTTON_XBUTTON2,
}
const BUTTON_NAMES: Dictionary[MouseButton, String] = {
	MOUSE_BUTTON_LEFT: "Left", MOUSE_BUTTON_RIGHT: "Right", MOUSE_BUTTON_MIDDLE: "Middle",
	MOUSE_BUTTON_WHEEL_UP: "Wheel Up", MOUSE_BUTTON_WHEEL_DOWN: "Wheel Down",
	MOUSE_BUTTON_WHEEL_LEFT: "Wheel Left", MOUSE_BUTTON_WHEEL_RIGHT: "Wheel Right",
	MOUSE_BUTTON_XBUTTON1: "Mouse 4", MOUSE_BUTTON_XBUTTON2: "Mouse 5",
}
## What a click can be on, each carried to the command as the variable of the same name.
const THINGS: Array[String] = ["mob", "player", "item", "door", "room"]

## One key with its modifiers.
class Chord extends RefCounted:
	var text: String = ""
	var keycode: Key = KEY_NONE
	var physical: bool = false
	var pad: bool = false
	var ctrl: bool = false
	var shift: bool = false
	var alt: bool = false
	var meta: bool = false

	func matches(event: InputEventKey) -> bool:
		# A modifier key's own press carries its own flag (Alt down: alt_pressed), its release not: a bare "Alt" chord
		# matches either way.
		var own: Key = Chord.modifier_of(keycode)
		if (event.ctrl_pressed != ctrl and own != KEY_CTRL) or (event.shift_pressed != shift and own != KEY_SHIFT) \
				or (event.alt_pressed != alt and own != KEY_ALT) or (event.meta_pressed != meta and own != KEY_META):
			return false
		if physical:
			return event.physical_keycode == keycode
		# A key off the pad never answers a press on the pad: with Num Lock off Keypad 9 means PageUp (its keycode), and a
		# PageUp binding must not fire from it; the pad's own keys are bound by position (physical) whatever Num Lock says.
		if Chord.on_keypad(event.physical_keycode) and not Chord.on_keypad(keycode):
			return false
		return event.keycode == keycode

	## The modifier a key is (KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META), KEY_NONE for any other key.
	static func modifier_of(code: Key) -> Key:
		return code if code in [KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META] else KEY_NONE

	## Whether a key is one of the number pad's (Godot's KEY_KP_* run, Enter included).
	static func on_keypad(code: Key) -> bool:
		return code >= KEY_KP_MULTIPLY and code <= KEY_KP_9

	func types_a_character() -> bool:
		return not (ctrl or alt or meta) and keycode >= KEY_SPACE and keycode <= KEY_ASCIITILDE

	func shown() -> String:
		return text.replace("Physical QuoteLeft", "key left of 1").replace("Keypad ", "keypad ").replace("Escape", "Esc").replace("BracketLeft", "[") \
			.replace("BracketRight", "]").replace("Comma", ",").replace("Period", ".").replace("Delete", "Del")

	## An event that is this chord, for the tests and the keys window's preview.
	func event() -> InputEventKey:
		var made := InputEventKey.new()
		made.pressed = true
		made.keycode = keycode
		made.physical_keycode = keycode
		made.ctrl_pressed = ctrl
		made.shift_pressed = shift
		made.alt_pressed = alt
		made.meta_pressed = meta
		return made

## The modifier keys under the names the binding files use, whatever the system calls them: Godot names them per
## platform (on macOS Alt is "Option" and Meta "Command", on Windows Meta is "Windows"), so a bare `Alt` in the shipped
## bindings was no key there (FIX.912, the FEAT.478 peeks' `Alt=#peek reveal` and `release:Alt=#ghost home`). The files'
## word for each first; the other spellings are read as it too.
const MODIFIER_WORDS: Dictionary = {
	"ctrl": KEY_CTRL, "control": KEY_CTRL,
	"shift": KEY_SHIFT,
	"alt": KEY_ALT, "option": KEY_ALT,
	"meta": KEY_META, "command": KEY_META, "cmd": KEY_META, "windows": KEY_META, "super": KEY_META,
}
const MODIFIER_NAMES: Dictionary = {KEY_CTRL: "Ctrl", KEY_SHIFT: "Shift", KEY_ALT: "Alt", KEY_META: "Meta"}
## Every key the system holds as a modifier, those the files have no word for among them (Godot's "Hyper"): a combo's two
## keys are never one of these, so "Hyper+X" is no combo of Hyper and X but refused (a modifier the client cannot read).
const MODIFIER_KEYS: Array[Key] = [KEY_CTRL, KEY_SHIFT, KEY_ALT, KEY_META, KEY_HYPER]

## A key's name as the binding files write it: the modifiers in the files' words on every system, any other key under
## Godot's name. The one way the client names a key (OS.get_keycode_string() elsewhere is refused by
## tests/test_key_names.py).
static func key_name(code: Key) -> String:
	if MODIFIER_NAMES.has(code):
		return str(MODIFIER_NAMES[code])
	return OS.get_keycode_string(code)

## The key a written name is (KEY_NONE for none): a modifier in any of its spellings (MODIFIER_WORDS), any other key by
## Godot's name. The one way the client reads a key's name.
static func keycode_named(written: String) -> Key:
	var word: String = written.strip_edges().to_lower()
	if MODIFIER_WORDS.has(word):
		return MODIFIER_WORDS[word] as Key
	return OS.find_keycode_from_string(written)

## The modifier a written word names, KEY_NONE where it is no modifier (the parts before a key: "Ctrl" of "Ctrl+T").
static func modifier_word(written: String) -> Key:
	return MODIFIER_WORDS.get(written.strip_edges().to_lower(), KEY_NONE) as Key

const POSITION_WORD: String = "physical "

## "Ctrl+Shift+Keypad 8" as a Chord, or null when the key's name is not one.
static func parse_chord(text: String) -> Chord:
	var chord := Chord.new()
	var parts: PackedStringArray = text.strip_edges().split("+")
	var key_name: String = parts[parts.size() - 1].strip_edges()
	for i: int in range(parts.size() - 1):
		match modifier_word(parts[i]):
			KEY_CTRL: chord.ctrl = true
			KEY_SHIFT: chord.shift = true
			KEY_ALT: chord.alt = true
			KEY_META: chord.meta = true
			_: return null
	# The pad's keys under any spelling a player types (FIX.699): "Keypad 5", "Keypad5", "Keypad_5", "kp5", "KP 5".
	var lowered: String = key_name.to_lower().replace("_", " ")
	var rest: String = ""
	for prefix: String in ["keypad", "kp"]:
		if lowered.begins_with(prefix) and lowered.length() > prefix.length():
			rest = lowered.substr(prefix.length()).strip_edges()
			break
	if not rest.is_empty():
		if rest.is_valid_int() and rest.length() == 1:
			chord.keycode = (KEY_KP_0 + int(rest)) as Key
			chord.physical = true
			chord.pad = true
		else:
			chord.keycode = keycode_named("Kp " + rest.capitalize())
			# The pad's other keys by position too (its dot is Delete with Num Lock off), its Enter among them: a pad key acts
			# while the command line is typed into (Keypad Enter held is the stat peek, FEAT.479).
			chord.physical = true
			chord.pad = true
	else:
		chord.physical = lowered.begins_with(POSITION_WORD)
		var plain: String = key_name.substr(POSITION_WORD.length()).strip_edges() if chord.physical else key_name
		chord.keycode = keycode_named(plain)
		# Godot's names are joined ("PageUp", "NumLock"): "Page Up" and "Page_Up" are read as them too.
		if chord.keycode == KEY_NONE:
			chord.keycode = keycode_named(plain.replace("_", "").replace(" ", ""))
	if chord.keycode == KEY_NONE:
		return null
	var mods: Array[String] = []
	if chord.ctrl: mods.append("Ctrl")
	if chord.alt: mods.append("Alt")
	if chord.shift: mods.append("Shift")
	if chord.meta: mods.append("Meta")
	mods.append(key_name)
	chord.text = "+".join(mods)
	return chord

## A command as menus and cells compare it with a binding's: trimmed, whitespace runs made one space.
static func normal(command: String) -> String:
	var out: PackedStringArray = []
	for word: String in command.strip_edges().split(" ", false):
		var trimmed: String = word.strip_edges()
		if not trimmed.is_empty():
			out.append(trimmed)
	return " ".join(out)

# -- The layers ------------------------------------------------------------------------------------------------------

## Says which group a command is in, from its first word: Callable(command: String) -> String ("" for a plain one).
var group_of: Callable = Callable()
## Whether developer commands answer: only while the developer options are on.
var developer: bool = true
var laid: int = 0:
	set(value):
		laid = value
		laid_changed.emit()
## key ("context|Input") -> {"command", "source", "spec"}, in the order the layers gave them.
var _bound: Dictionary[String, Dictionary] = {}
var _chords: Dictionary[String, Array] = {}
var _own_chords: Dictionary[String, Array] = {}
var _chords_laid: int = -1
var _aim_hint: String = ""
## slot_of(key) -> the key that holds the slot now.
var _slots: Dictionary[String, String] = {}
var _refused: PackedStringArray = []
var _taken: Array[Dictionary] = []
## The lists `#cycle` steps through and the cycle being held (FEAT.478 slice 2): their options are laid here from the
## `#list` lines, a later layer's list taking the name; their owners register on it (KeyCycles.own()).
var cycles := KeyCycles.new()
var shipped: Array[InputProfile] = []
static func as_shipped() -> InputBindings:
	var made := InputBindings.new()
	made.lay([])
	return made

func lay(own: Array) -> PackedStringArray:
	laid += 1
	_bound.clear()
	_slots.clear()
	_refused = []
	_taken.clear()
	cycles.lists.clear()
	if shipped.is_empty():
		shipped = ConfigTree.read_system()
	for layer: InputProfile in shipped:
		lay_one(layer)
	for layer: Variant in own:
		if layer is InputProfile:
			lay_one(layer)
	return _refused

func lay_one(layer: InputProfile) -> void:
	laid += 1
	for named: String in layer.lists:
		var options: PackedStringArray = list_options(layer.lists[named])
		if options.size() < 2:
			_refused.append("%s: #list %s wants two options or more" % [layer.name, named])
		else:
			cycles.lists[named] = options
	for key: String in layer.bindings:
		var command: String = layer.bindings[key]
		var input: String = key.substr(key.find("|") + 1)
		var spec: Spec = parse(input)
		if spec == null:
			_refused.append("%s: '%s' is not a key, a mouse button or a click" % [layer.name, input])
			continue
		var why: String = refusal(key, command)
		if not why.is_empty():
			_refused.append("%s: %s" % [layer.name, why])
			continue
		# One slot, one binding: `press:W` over a lower layer's `W` takes it (slot_of()).
		var slot: String = slot_of(key)
		var holding: String = str(_slots.get(slot, key))
		if _bound.has(holding) and not str(_bound[holding]["command"]).is_empty() and str(_bound[holding]["command"]) != command:
			_taken.append({"input": shown_key(key), "from": _bound[holding]["command"], "by": command, "layer": layer.name})
		_bound.erase(holding)
		_bound.erase(key)
		_slots[slot] = key
		_bound[key] = {"command": command, "source": layer.name, "spec": spec, "rank": laid}

## A `#list` line's options, "world, log" as ["world", "log"]: trimmed, lower case, none twice.
static func list_options(written: String) -> PackedStringArray:
	var options: PackedStringArray = []
	for part: String in written.split(",", false):
		var option: String = part.strip_edges().to_lower()
		if not option.is_empty() and option not in options:
			options.append(option)
	return options

## The keys a bound combo turns to on-release (FEAT.478, the user: "warn in case of switch to on-release"): every play
## binding of a key with the default rule (no event word) whose key, under exactly its modifiers, a combo names. One
## {key ("play|W"), input ("W"), combo ("W+E")} each, in the order bound.
func on_release_keys() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var combos: Array[Dictionary] = combos()
	for key: String in _bound:
		var spec: Spec = _bound[key]["spec"]
		if not key.begins_with(PLAY + "|") or spec.mouse or is_combo(spec) or not spec.event.is_empty() \
				or str(_bound[key]["command"]).is_empty():
			continue
		for combo: Dictionary in combos:
			if KeyPresses.same_mods(combo, spec.chord.event()) and spec.chord.keycode in (combo["keys"] as Array):
				out.append({"key": key, "input": spec.text, "combo": str(combo["text"])})
				break
	return out

static func may_be_global_mouse(spec: Spec) -> bool:
	if spec == null or not spec.mouse or not spec.on.is_empty():
		return false
	if spec.button in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		return false
	if spec.button in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		return spec.ctrl or spec.alt or spec.shift or spec.meta
	return spec.button in [MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_XBUTTON1, MOUSE_BUTTON_XBUTTON2, MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT]

func refusal(key: String, command: String) -> String:
	var context: String = key.get_slice("|", 0)
	var input: String = key.substr(key.find("|") + 1)
	var spec: Spec = parse(input)
	if spec == null or command.is_empty():
		return ""
	if spec.mouse and context != PLAY and not (context == GLOBAL and may_be_global_mouse(spec)):
		return "Plain Left, Right, Wheel Up/Down and target clicks use the Play context"
	if command in ["#camera primary", "#camera orbit", "#camera pan"] and (not spec.mouse or CameraPointer.is_wheel(spec.button) or not spec.on.is_empty()):
		return "Bind a drag to a mouse button without a target"
	if spec.mouse or is_combo(spec):
		return ""
	if context in [LINE, TEXT, GLOBAL] and spec.chord.types_a_character():
		return "%s types a character while typing" % spec.chord.text
	return ""

## Whom a key's binding would take the input from in the layers laid: the command there now, "" for none.
func holder(key: String) -> String:
	return str(_bound[key]["command"]) if _bound.has(key) else ""

static func first_word(command: String) -> String:
	var text: String = command.strip_edges()
	var space: int = text.find(" ")
	return text if space < 0 else text.substr(0, space)

func group(command: String) -> String:
	return str(group_of.call(command)) if group_of.is_valid() else ""

## Whether a command answers now: a developer command does not while the developer switch is off.
func live(command: String) -> bool:
	return not command.is_empty() and (developer or group(command) != "Developer")

## What the last lay refused, one line each, with the layer's name.
func refused() -> PackedStringArray:
	return _refused

## What a later layer took from an earlier one: {input, from, by, layer}.
func taken() -> Array[Dictionary]:
	return _taken

# -- Answers ---------------------------------------------------------------------------------------------------------

func answering(context: String, event: InputEventKey, released: bool = false) -> Dictionary:
	var best: Dictionary = {}
	var best_rank: int = -1
	for key: String in _bound:
		if not key.begins_with(context + "|"):
			continue
		var spec: Spec = _bound[key]["spec"]
		if not (release_matches(spec, event) if released else key_matches(spec, event)):
			continue
		var rank: int = int(_bound[key]["rank"]) * 2 + (0 if spec.chord.physical and not spec.chord.pad else 1)
		if rank > best_rank:
			best = _bound[key]
			best_rank = rank
	return best

func command_for(context: String, event: InputEventKey) -> String:
	var command: String = str(answering(context, event).get("command", ""))
	return command if live(command) else ""

## Whether a play key press is bound exactly to `command`.
func is_bound_to(event: InputEventKey, command: String) -> bool:
	return normal(command_for(PLAY, event)) == normal(command)

func opens_a_window(event: InputEventKey) -> bool:
	return first_word(normal(command_for(PLAY, event))) == WindowRegistry.COMMAND

func binds(context: String, event: InputEventKey) -> bool:
	return not answering(context, event).is_empty()

func pad_command(event: InputEventKey) -> String:
	return command_for(PLAY, event) if on_pad(event) else ""

func on_pad(event: InputEventKey) -> bool:
	var entry: Dictionary = answering(PLAY, event)
	return not entry.is_empty() and (entry["spec"] as Spec).chord.pad and not str(entry["command"]).is_empty()

func by_position(event: InputEventKey) -> bool:
	var entry: Dictionary = answering(PLAY, event)
	if entry.is_empty():
		return false
	var chord: Chord = (entry["spec"] as Spec).chord
	return chord.physical and not chord.pad and not (chord.ctrl or chord.alt or chord.meta)

func global_command(event: InputEventKey) -> String:
	return command_for(GLOBAL, event)

func press_binding(context: String, event: InputEventKey) -> Dictionary:
	var entry: Dictionary = answering(context, event)
	if entry.is_empty():
		return {}
	var command: String = entry["command"]
	return {"command": command if live(command) else "", "when": (entry["spec"] as Spec).event}

func release_command(context: String, event: InputEventKey) -> String:
	var command: String = str(answering(context, event, true).get("command", ""))
	return command if live(command) else ""

## The play context's bound combos (FEAT.45, FEAT.478): {keys: [Key, Key], ctrl, alt, shift, meta, command, text}.
func combos() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for key: String in _bound:
		var spec: Spec = _bound[key]["spec"]
		var command: String = _bound[key]["command"]
		if key.begins_with(PLAY + "|") and is_combo(spec) and not command.is_empty():
			out.append({"keys": spec.combo.duplicate(), "ctrl": spec.ctrl, "alt": spec.alt, "shift": spec.shift,
				"meta": spec.meta, "command": command if live(command) else "", "text": spec.text})
	return out

func mouse_binding_in(context: String, input: String, released: bool = false) -> Array:
	var spec: Spec = parse(input)
	if spec == null or not spec.mouse:
		return [false, "", ""]
	if released:
		var rel_key: String = context + "|release:" + input
		if not _bound.has(rel_key):
			return [false, "", ""]
		var rel_cmd: String = _bound[rel_key]["command"]
		return [true, rel_cmd if live(rel_cmd) else "", "release"]
	for prefix: String in ["", "press:", "hold:"]:
		var key: String = context + "|" + prefix + input
		if _bound.has(key):
			var command: String = _bound[key]["command"]
			return [true, command if live(command) else "", prefix.trim_suffix(":")]
	return [false, "", ""]

func mouse_binding(input: String) -> Array:
	var found: Array = mouse_binding_in(PLAY, input, false)
	return [found[0], found[1]]

func slot_owner(key: String) -> Dictionary:
	var slot: String = slot_of(key)
	var holding: String = str(_slots.get(slot, ""))
	if holding.is_empty() or not _bound.has(holding):
		return {}
	var entry: Dictionary = _bound[holding]
	return {"key": holding, "command": str(entry["command"]), "source": str(entry["source"])}

const CAMERA_BUTTONS: Dictionary[String, MouseButton] = {
	"#camera primary": MOUSE_BUTTON_LEFT, "#camera orbit": MOUSE_BUTTON_RIGHT, "#camera pan": MOUSE_BUTTON_MIDDLE,
	"#camera zoom-in": MOUSE_BUTTON_WHEEL_UP, "#camera zoom-out": MOUSE_BUTTON_WHEEL_DOWN,
}

func camera_button(button: InputEventMouseButton) -> MouseButton:
	var input: String = of_mouse(button)
	var bound: Array = mouse_binding(input)
	if not bound[0] and BUTTON_NAMES.has(button.button_index):
		var plain := InputEventMouseButton.new()
		plain.button_index = button.button_index
		bound = mouse_binding(of_mouse(plain))
	return CAMERA_BUTTONS.get(bound[1], MOUSE_BUTTON_NONE)

## Who laid a key's binding: "system", "include:NAME", "core", "character:NAME"; "" for none.
func source_of(key: String) -> String:
	return str(_bound[key]["source"]) if _bound.has(key) else ""

## The chords of the play and global keys whose binding is exactly `command` (spec rule 5), in the layers' order.
func chords_of(command: String) -> Array[Chord]:
	var found: Array[Chord] = []
	var wanted: String = normal(command)
	if wanted.is_empty():
		return found
	if _chords_laid != laid:
		index_chords()
	if _chords.has(wanted):
		found.assign(_chords[wanted])
	return found

func index_chords() -> void:
	_chords.clear()
	_own_chords.clear()
	_chords_laid = laid
	_aim_hint = ""
	for key: String in _bound:
		var spec: Spec = _bound[key]["spec"]
		if _aim_hint.is_empty() and key.begins_with(PLAY + "|") and spec.chord != null and spec.event != "release":
			if first_word(str(_bound[key]["command"])) == "#aim":
				_aim_hint = spec.chord.shown()
		if (key.begins_with(PLAY + "|") or key.begins_with(GLOBAL + "|")) and not spec.mouse and spec.combo.is_empty() \
				and spec.event != "release":
			var bound: String = normal(str(_bound[key]["command"]))
			if not bound.is_empty():
				if not _chords.has(bound):
					_chords[bound] = []
				_chords[bound].append(spec.chord)
				if str(_bound[key]["source"]) != "system":
					if not _own_chords.has(bound):
						_own_chords[bound] = []
					_own_chords[bound].append(spec.chord)

func aim_hint() -> String:
	if _chords_laid != laid:
		index_chords()
	return _aim_hint

func own_hint(command: String) -> String:
	var wanted: String = normal(command)
	if wanted.is_empty():
		return ""
	if _chords_laid != laid:
		index_chords()
	var found: Array = _own_chords.get(wanted, [])
	return (found[0] as Chord).shown() if not found.is_empty() else ""

func hint(command: String) -> String:
	var found: Array[Chord] = chords_of(command)
	return found[0].shown() if not found.is_empty() else ""

## Every key bound exactly to a command, as shown.
func hints(command: String) -> PackedStringArray:
	var shown: PackedStringArray = []
	for chord: Chord in chords_of(command):
		shown.append(chord.shown())
	return shown

## The keys window's list: {key, input, context, command, source}, an unbound entry with "" as its command.
func entries() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for key: String in _bound:
		out.append({"key": key, "input": key.substr(key.find("|") + 1), "context": key.get_slice("|", 0),
			"command": _bound[key]["command"], "source": _bound[key]["source"]})
	return out

## The help's lines about keys: per group of commands, "key: command" pairs.
func help_lines(groups: Array[String]) -> PackedStringArray:
	var lines: PackedStringArray = []
	var by_group: Dictionary[String, PackedStringArray] = {}
	for key: String in _bound:
		var command: String = _bound[key]["command"]
		var spec: Spec = _bound[key]["spec"]
		if command.is_empty() or spec.mouse or not key.begins_with(PLAY + "|"):
			continue
		var named: String = group(command)
		var shown_group: String = named if not named.is_empty() else "Game"
		if not by_group.has(shown_group):
			by_group[shown_group] = PackedStringArray()
		by_group[shown_group].append("%s: %s" % [spec.chord.shown() if spec.chord != null else spec.text, command])
	for name: String in ["Game"] + groups:
		if by_group.has(name):
			lines.append("%s · %s" % [name, " · ".join(by_group[name])])
	return lines

## One parsed input.
class Spec extends RefCounted:
	var mouse: bool = false
	var chord: Chord = null
	var button: MouseButton = MOUSE_BUTTON_NONE
	var double: bool = false
	var ctrl: bool = false
	var shift: bool = false
	var alt: bool = false
	var meta: bool = false
	## "" or one of THINGS.
	var on: String = ""
	## A two-key combo's keys (FEAT.45), in the order written; empty for any other input. `chord` is null then.
	var combo: Array[Key] = []
	## The event word written before the input (FEAT.478): "" (the default rule), "press", "release" or "hold".
	var event: String = ""
	## As written canonically: "Ctrl+Shift+Double Left on mob", "Ctrl+Keypad 8".
	var text: String = ""

## `[context:]input` split: [context, input]; the context "play" when none is given, "" when it names none of
## CONTEXTS.
static func split_context(written: String) -> Array[String]:
	var text: String = written.strip_edges()
	var colon: int = text.find(":")
	if colon > 0:
		var head: String = text.substr(0, colon).strip_edges().to_lower()
		if head in CONTEXTS:
			return [head, text.substr(colon + 1).strip_edges()]
	return [PLAY, text]

## The event words (FEAT.478) a binding's input may start with.
const EVENTS: Array[String] = ["press", "release", "hold"]

static func parse(text: String) -> Spec:
	var written: String = text.strip_edges()
	var event: String = ""
	var colon: int = written.find(":")
	if colon > 0 and written.substr(0, colon).strip_edges().to_lower() in EVENTS:
		event = written.substr(0, colon).strip_edges().to_lower()
		written = written.substr(colon + 1).strip_edges()
	var spec: Spec = _parse_input(written)
	if spec == null or event.is_empty():
		return spec
	if is_combo(spec):
		return null
	if spec.mouse and (spec.double or not spec.on.is_empty() or CameraPointer.is_wheel(spec.button)):
		return null
	spec.event = event
	spec.text = event + ":" + spec.text
	return spec

static func _parse_input(written: String) -> Spec:
	if written.is_empty():
		return null
	var spec := Spec.new()
	var lowered: String = written.to_lower()
	var on_at: int = lowered.rfind(" on ")
	if on_at > 0:
		spec.on = lowered.substr(on_at + 4).strip_edges()
		if spec.on not in THINGS:
			return null
		written = written.substr(0, on_at).strip_edges()
	var parts: PackedStringArray = written.split("+")
	var last: String = parts[parts.size() - 1].strip_edges()
	var base: String = last.to_lower()
	if base.begins_with("double "):
		spec.double = true
		base = base.trim_prefix("double ").strip_edges()
	if keys_named(parts) >= 2:
		return parse_combo(parts, spec) if not spec.double and spec.on.is_empty() else null
	if BUTTONS.has(base) and not (base in ["left", "right"] and not spec.double and spec.on.is_empty()):
		spec.mouse = true
		spec.button = BUTTONS[base]
		for i: int in range(parts.size() - 1):
			match modifier_word(parts[i]):
				KEY_CTRL: spec.ctrl = true
				KEY_SHIFT: spec.shift = true
				KEY_ALT: spec.alt = true
				KEY_META: spec.meta = true
				_: return null
		if spec.double and spec.button not in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_XBUTTON1, MOUSE_BUTTON_XBUTTON2]:
			return null
	else:
		if spec.double or not spec.on.is_empty():
			return null
		spec.chord = parse_chord(written)
		if spec.chord == null:
			return null
		var named: String = key_name(spec.chord.keycode)
		if named.begins_with("Kp "):
			named = "Keypad " + named.trim_prefix("Kp ")
		elif spec.chord.physical:
			named = "Physical " + named
		var mods: String = spec.chord.text.substr(0, spec.chord.text.length() - last.length())
		var again: Chord = parse_chord(mods + named)
		if again != null and again.keycode == spec.chord.keycode:
			spec.chord = again
		spec.ctrl = spec.chord.ctrl
		spec.shift = spec.chord.shift
		spec.alt = spec.chord.alt
		spec.meta = spec.chord.meta
	spec.text = canonical_of(spec)
	return spec

## How many of the parts are no modifier.
static func keys_named(parts: PackedStringArray) -> int:
	var count: int = 0
	for part: String in parts:
		if modifier_word(part) == KEY_NONE:
			count += 1
	return count

## A two-key combo (FEAT.45, FEAT.478): any modifiers, then exactly two different keys off the pad, neither a modifier
## key (MODIFIER_KEYS); null when it is not one.
static func parse_combo(parts: PackedStringArray, spec: Spec) -> Spec:
	var names: Array[String] = []
	for part: String in parts:
		var word: String = part.strip_edges()
		match modifier_word(word):
			KEY_CTRL: spec.ctrl = true
			KEY_SHIFT: spec.shift = true
			KEY_ALT: spec.alt = true
			KEY_META: spec.meta = true
			_:
				var chord: Chord = parse_chord(word)
				if chord == null or chord.ctrl or chord.shift or chord.alt or chord.meta or chord.physical \
						or chord.keycode in spec.combo or chord.keycode in MODIFIER_KEYS:
					return null
				spec.combo.append(chord.keycode)
				names.append(key_name(chord.keycode))
	if spec.combo.size() != 2:
		return null
	var mods: Array[String] = []
	if spec.ctrl: mods.append("Ctrl")
	if spec.alt: mods.append("Alt")
	if spec.shift: mods.append("Shift")
	if spec.meta: mods.append("Meta")
	spec.text = "+".join(mods + names)
	return spec

static func canonical_of(spec: Spec) -> String:
	if not spec.combo.is_empty():
		return spec.text
	if not spec.mouse:
		return spec.chord.text
	var mods: Array[String] = []
	if spec.ctrl: mods.append("Ctrl")
	if spec.alt: mods.append("Alt")
	if spec.shift: mods.append("Shift")
	if spec.meta: mods.append("Meta")
	var prefix: String = "Double " if spec.double else ""
	if not spec.double and spec.on.is_empty() and spec.button in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		prefix = "Mouse "
	mods.append(prefix + BUTTON_NAMES[spec.button])
	return "+".join(mods) + (" on " + spec.on if not spec.on.is_empty() else "")

## "context|Canonical input", the key a profile keeps a binding under; "" when the input is none.
static func key_of(written: String) -> String:
	var split: Array[String] = split_context(written)
	var spec: Spec = parse(split[1])
	return "" if spec == null else split[0] + "|" + spec.text

## As a player writes it again: "play:F5" is shown "F5", others with their context.
static func shown_key(key: String) -> String:
	var context: String = key.get_slice("|", 0)
	var input: String = key.substr(key.find("|") + 1)
	return input if context == PLAY else context + ":" + input

## A mouse press as the canonical input, with what it was on ("" for nothing).
static func of_mouse(event: InputEventMouseButton, on: String = "") -> String:
	var spec := Spec.new()
	spec.mouse = true
	spec.button = event.button_index
	if not BUTTON_NAMES.has(spec.button):
		return ""
	spec.double = event.double_click and spec.button in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_XBUTTON1, MOUSE_BUTTON_XBUTTON2]
	spec.ctrl = event.ctrl_pressed
	spec.shift = event.shift_pressed
	spec.alt = event.alt_pressed
	spec.meta = event.meta_pressed
	spec.on = on
	return canonical_of(spec)

## Whether a key press is the input `spec` (a key's, on its press side: a `release:` binding is not).
static func key_matches(spec: Spec, event: InputEventKey) -> bool:
	return spec != null and not spec.mouse and spec.combo.is_empty() and spec.event != "release" and spec.chord.matches(event)

## Whether a key's release is the input `spec` (a `release:` binding).
static func release_matches(spec: Spec, event: InputEventKey) -> bool:
	return spec != null and not spec.mouse and spec.combo.is_empty() and spec.event == "release" and spec.chord.matches(event)

static func slot_of(key: String) -> String:
	var spec: Spec = parse(key.substr(key.find("|") + 1))
	if spec == null:
		return key
	var input: String = spec.chord.text if spec.chord != null else canonical_of(spec)
	return "%s|%s|%s" % [key.get_slice("|", 0), "release" if spec.event == "release" else "press", input]

## Whether an input is a two-key combo (FEAT.45).
static func is_combo(spec: Spec) -> bool:
	return spec != null and not spec.combo.is_empty()
