class_name KeyCombos
extends RefCounted

# Two-key combos (FEAT.45; the user, 2026-10-15: "pressed w + pressed e, then released both"), the Bindings written
# "Shift+W+E" (InputBindings). Pure: given the combos in effect, it says what a key press and a key release are.
#
# Decided 2026-10-15 (the coordinator's recommendation, the user: "continue building"; FEAT.45 keeps it open to
# revisit): a combo needs Shift held, so that the plain walking letters stay instant. Only a Shift+key that starts a
# combo waits: it is taken on press and acts on release, when it is known which it was:
#
#   Shift+W down, Shift+E down, both up (in any order)   the combo's Command, once
#   Shift+W down, up, with no second key of a combo      Shift+W's own binding (the single Shift+letter alias)
#   W, or Shift+X that starts no combo                   acts on press, as ever (press() leaves it alone)
#
# A key pressed while one waits that makes no combo with it acts as usual, and the one waiting still acts when let go.
# A key's repeats while it waits are swallowed. The modifiers are the first key's.

## {keys: [Key, Key], ctrl, alt, shift, meta, command}.
var combos: Array[Dictionary] = []
## The first key of the press under way, kept for its own binding; null while nothing waits.
var _first: InputEventKey = null
## The combo the second key made, or empty.
var _combo: Dictionary = {}
## The keys of the press under way that are still down.
var _down: Dictionary = {}

## The combos from the bindings in effect: InputBindings key ("play|Shift+W+E") -> Command. Unbound and other
## contexts' entries are left out.
func set_bindings(bindings: Dictionary) -> void:
	combos.clear()
	reset()
	for key: Variant in bindings:
		var text := str(key)
		if not text.begins_with(InputBindings.PLAY + "|") or str(bindings[key]).is_empty():
			continue
		var spec: InputBindings.Spec = InputBindings.parse(text.substr(text.find("|") + 1))
		if not InputBindings.is_combo(spec):
			continue
		combos.append({"keys": spec.combo.duplicate(), "ctrl": spec.ctrl, "alt": spec.alt, "shift": spec.shift,
			"meta": spec.meta, "command": str(bindings[key]), "text": spec.text})

func reset() -> void:
	_first = null
	_combo = {}
	_down.clear()

## Whether a press is held back as a combo's first key; and nothing waits.
func waiting() -> bool:
	return _first != null

## Whether a key press is the first key of some combo: its modifiers exactly, its key one of the two.
func starts_combo(event: InputEventKey) -> bool:
	for combo: Dictionary in combos:
		if same_mods(combo, event) and event.keycode in (combo["keys"] as Array):
			return true
	return false

static func same_mods(combo: Dictionary, event: InputEventKey) -> bool:
	return bool(combo["ctrl"]) == event.ctrl_pressed and bool(combo["alt"]) == event.alt_pressed \
		and bool(combo["shift"]) == event.shift_pressed and bool(combo["meta"]) == event.meta_pressed

## The combo of two keys under the first key's modifiers, or empty.
func combo_of(first: InputEventKey, second: Key) -> Dictionary:
	for combo: Dictionary in combos:
		var keys: Array = combo["keys"]
		if same_mods(combo, first) and first.keycode in keys and second in keys and first.keycode != second:
			return combo
	return {}

## A key press: true when it is taken here (it waits for its release, or is the second key of a combo); false when it
## goes on as any key does.
func press(event: InputEventKey) -> bool:
	if event == null or not event.pressed:
		return false
	if event.is_echo():
		return _first != null and _down.has(event.keycode)
	if _first == null:
		if not starts_combo(event):
			return false
		_first = event.duplicate()
		_down = {event.keycode: true}
		return true
	if _down.has(event.keycode):
		# Its release was lost (the window lost the keyboard): start again from this press.
		reset()
		return press(event)
	if _combo.is_empty():
		var found: Dictionary = combo_of(_first, event.keycode)
		if not found.is_empty():
			_combo = found
			_down[event.keycode] = true
			return true
	return false

## A key release: once every key of the press under way is up, {"command": ...} for a combo, {"single": the first
## key's press} for a key that made none; else empty.
func release(event: InputEventKey) -> Dictionary:
	if event == null or event.pressed or _first == null or not _down.has(event.keycode):
		return {}
	_down.erase(event.keycode)
	if not _down.is_empty():
		return {}
	var out: Dictionary = {"command": str(_combo["command"]), "text": str(_combo["text"])} if not _combo.is_empty() \
		else {"single": _first}
	reset()
	return out
