class_name HeldKeys
extends RefCounted

# What is down now, and the one release each press gets (FEAT.478; facts row input.held). KeyPresses adds a Hold for
# every key press it takes; the Hold ends exactly once, at the first of:
#   - its key let go;
#   - a modifier of its chord let go (Alt+W ends when Alt goes up, though W is still down);
#   - cancel(): the window lost the keyboard, a dialog or a text field took it, the link went down.
# A Hold ended by cancel() is `cancelled`: its end handlers are told so (a held Space aims, and flees on a real
# release only). A press of any other key while a Hold is down spoils it (`spoiled`: the key hints show only for Alt
# held alone). Nothing here reads the keyboard: it is told the events, so a test drives it with made-up ones.

## One key held, from its press to its one end.
class Hold extends RefCounted:
	## The context its binding was found in (InputBindings.CONTEXTS).
	var context: String = ""
	## The press, as it came (its keycode, physical keycode and modifiers).
	var press: InputEventKey = null
	## The modifiers of its chord that end it when let go (Shift, Ctrl, Alt, Meta), its own key not among them.
	var modifiers: Array[Key] = []
	## Time.get_ticks_msec() at the press.
	var since: int = 0
	## Another key was pressed while it was down.
	var spoiled: bool = false
	var ended: bool = false
	## Ended by cancel(), not by a key let go.
	var cancelled: bool = false
	## What runs when it ends: Callable(hold: Hold) each, in the order given (a `hold:` binding's command adds one).
	var _ends: Array[Callable] = []
	## Its `release:` command, run once at its end ("" for none).
	var release_command: String = ""
	## A combo's member (KeyPresses): its own binding waits for its release.
	var collected: bool = false
	## Its press binding has already run (a member written `press:` or `hold:`).
	var ran: bool = false

	## Runs `handler` at the end (at once when it has ended already: a handler is never lost).
	func on_end(handler: Callable) -> void:
		if ended:
			handler.call(self)
		else:
			_ends.append(handler)

	## How long it is held, in seconds.
	func seconds(now_msec: int = Time.get_ticks_msec()) -> float:
		return maxf(0.0, float(now_msec - since) / 1000.0)

	## Whether this key's release (or this modifier's) ends it.
	func ended_by(release: InputEventKey) -> bool:
		if release.physical_keycode != KEY_NONE and release.physical_keycode == press.physical_keycode:
			return true
		if release.keycode != KEY_NONE and release.keycode == press.keycode:
			return true
		return InputBindings.Chord.modifier_of(release.keycode) in modifiers \
			or InputBindings.Chord.modifier_of(release.physical_keycode) in modifiers

	func finish(by_cancel: bool) -> void:
		if ended:
			return
		ended = true
		cancelled = by_cancel
		var handlers: Array[Callable] = _ends.duplicate()
		_ends.clear()
		for handler: Callable in handlers:
			if handler.is_valid():
				handler.call(self)

## The holds down now, in the order pressed.
var holds: Array[Hold] = []

## A press taken: its Hold, spoiling the others.
func down(press: InputEventKey, context: String) -> Hold:
	for other: Hold in holds:
		other.spoiled = true
	var hold := Hold.new()
	hold.context = context
	hold.press = press.duplicate()
	hold.since = Time.get_ticks_msec()
	var own: Key = InputBindings.Chord.modifier_of(press.keycode)
	if press.shift_pressed and own != KEY_SHIFT: hold.modifiers.append(KEY_SHIFT)
	if press.ctrl_pressed and own != KEY_CTRL: hold.modifiers.append(KEY_CTRL)
	if press.alt_pressed and own != KEY_ALT: hold.modifiers.append(KEY_ALT)
	if press.meta_pressed and own != KEY_META: hold.modifiers.append(KEY_META)
	holds.append(hold)
	return hold

## A press of a key nobody takes: it only spoils what is held.
func spoil() -> void:
	for hold: Hold in holds:
		hold.spoiled = true

## The Hold of a key down now (by its press), or null.
func of_key(press: InputEventKey) -> Hold:
	for hold: Hold in holds:
		if (press.physical_keycode != KEY_NONE and hold.press.physical_keycode == press.physical_keycode) \
				or (press.keycode != KEY_NONE and hold.press.keycode == press.keycode):
			return hold
	return null

## A key let go: the holds it ends, each taken off the list (the caller finishes them, in this order).
func up(release: InputEventKey) -> Array[Hold]:
	var ended: Array[Hold] = []
	for hold: Hold in holds.duplicate():
		if hold.ended_by(release):
			holds.erase(hold)
			ended.append(hold)
	return ended

## Every hold, taken off the list: the caller finishes each as cancelled.
func take_all() -> Array[Hold]:
	var all: Array[Hold] = holds.duplicate()
	holds.clear()
	return all

func is_empty() -> bool:
	return holds.is_empty()

static func keyboard_turns(chord: InputBindings.Chord) -> Array[InputEventKey]:
	var wanted: Dictionary[Key, bool] = {KEY_CTRL: chord.ctrl, KEY_SHIFT: chord.shift, KEY_ALT: chord.alt, KEY_META: chord.meta}
	var modifiers: Array[Key] = []
	for code: Key in wanted:
		if wanted[code] and code != chord.keycode:
			modifiers.append(code)
	var turns: Array[InputEventKey] = []
	var down: Array[Key] = []
	for code: Key in modifiers:
		down.append(code)
		turns.append(modifier_turn(code, down))
	for pressed: bool in [true, false]:
		var turn: InputEventKey = chord.event()
		turn.pressed = pressed
		turns.append(turn)
	modifiers.reverse()
	for code: Key in modifiers:
		down.erase(code)
		turns.append(modifier_turn(code, down))
	return turns

static func modifier_turn(code: Key, down: Array[Key]) -> InputEventKey:
	var turn := InputEventKey.new()
	turn.keycode = code
	turn.physical_keycode = code
	turn.pressed = code in down
	turn.ctrl_pressed = KEY_CTRL in down
	turn.shift_pressed = KEY_SHIFT in down
	turn.alt_pressed = KEY_ALT in down
	turn.meta_pressed = KEY_META in down
	return turn
