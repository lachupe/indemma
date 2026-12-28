class_name KeyPresses
extends RefCounted

# When a key's command runs (FEAT.478; facts row input.binding, with InputBindings, which says what it is). The
# user's rule, 2026-12-03:
#
#   "We can binds keys on press, or on release. [...] Combo looks for a combination of keys. When all are released and
#   no key is pressed, then collected combo fires. W alone - movement. Shift+w or alt+w different combos."
#   Decided (FEAT.478, the answer to Fable's plan): a key fires on press, unless it belongs to a bound combo; then it
#   fires on release, and the combo fires once all its keys are up. With W+E bound, W moves on release.
#
# So, for a key press in a context:
#   1. a key that no bound combo names (with exactly its modifiers) runs its binding on press;
#   2. a key a bound combo names is collected; once every collected key is up, the set runs as one binding: the combo's
#      command when the set is a bound combo (the first key's modifiers), else each key's own binding in the order
#      pressed ("an unbound collected set runs each key's own binding");
#   3. an event word overrides the rule: `press:KEY` runs on press always, `release:KEY` on its release, `hold:KEY` on
#      press with its command told the release (the Hold's end: HeldKeys);
#   4. every press taken gets exactly one release (HeldKeys): its key up, a modifier of its chord up, or cancel();
#      a cancelled release runs `release:` bindings and the Holds' ends (told it was cancelled), never a collected
#      key's deferred binding;
#   5. a repeat never runs: it is swallowed while its key is held here, and left alone otherwise.
#
# Pure: it is told the events and returns what to run, [{"command", "context", "hold"}], in order; InputController
# runs them (CommandRunner.run_bound(), with the Hold as the running binding's).

var bindings: InputBindings = null
var held := HeldKeys.new()
## The collected keys still down, and those pressed in this set, in the order pressed: [Hold].
var _collected: Array[HeldKeys.Hold] = []
## The keyboard's owner when the first key of what is held now was pressed (InputController.keyboard_owner()).
var owner: String = ""

func _init(resolver: InputBindings = null) -> void:
	bindings = resolver

## A key press in a context: {"taken": whether it is this context's (the GUI must not see it), "run": [...]}.
func press(event: InputEventKey, context: String, keyboard_owner: String = "") -> Dictionary:
	var out: Dictionary = {"taken": false, "run": []}
	if event == null or not event.pressed or bindings == null:
		return out
	if event.is_echo():
		# A repeat never runs; while its key is held here it is ours to swallow.
		out["taken"] = held.of_key(event) != null
		return out
	# Escape while a cycle's strip shows: the cycle ends, nothing chosen (KeyCycles).
	if event.keycode == KEY_ESCAPE and bindings.cycles.escape():
		held.spoil()
		out["taken"] = true
		return out
	# Its release was lost (the window lost the keyboard unseen): that hold ends now, as cancelled.
	var stale: HeldKeys.Hold = held.of_key(event)
	if stale != null:
		held.holds.erase(stale)
		out["run"].append_array(_finish(stale, true))
	var binding: Dictionary = bindings.press_binding(context, event)
	var on_release: String = bindings.release_command(context, event)
	var member: bool = context == InputBindings.PLAY and is_member(event)
	if binding.is_empty() and on_release.is_empty() and not member:
		held.spoil()
		return out
	if held.is_empty():
		owner = keyboard_owner
	var hold: HeldKeys.Hold = held.down(event, context)
	hold.release_command = on_release
	var when: String = str(binding.get("when", ""))
	var command: String = str(binding.get("command", ""))
	hold.collected = member
	if not member or when in ["press", "hold"]:
		hold.ran = true
		# `#cycle NAME` is the bindings owner's own (KeyCycles): a tap toggles, a held modifier steps, its release
		# commits. Only a refusal goes on to the runner, which says why.
		var cycled: String = cycle_of(command)
		if not cycled.is_empty() and bindings.cycles.press(cycled, hold.modifiers, event.keycode).is_empty():
			command = ""
		if not command.is_empty():
			out["run"].append({"command": command, "context": context, "hold": hold})
	if member:
		_collected.append(hold)
	out["taken"] = true
	return out

## A key let go: what runs, in order.
func release(event: InputEventKey) -> Array[Dictionary]:
	var run: Array[Dictionary] = []
	if event == null or event.pressed:
		return run
	for hold: HeldKeys.Hold in held.up(event):
		run.append_array(_finish(hold, false))
	run.append_array(_collected_end(false))
	if bindings == null:
		return run
	for line: String in bindings.cycles.release(event.keycode):
		run.append({"command": line, "context": InputBindings.PLAY, "hold": null})
	return run

static func ctrl_held() -> bool:
	return Input.is_key_pressed(KEY_CTRL)

## The list a `#cycle NAME` command names, "" for any other command.
static func cycle_of(command: String) -> String:
	var words: PackedStringArray = command.strip_edges().split(" ", false)
	return words[1].to_lower() if words.size() == 2 and words[0].to_lower() == "#cycle" else ""

## Everything held let go at once, as cancelled (focus lost, the keyboard taken, the link down).
func cancel() -> Array[Dictionary]:
	var run: Array[Dictionary] = []
	if bindings != null:
		bindings.cycles.cancel()
	for hold: HeldKeys.Hold in held.take_all():
		run.append_array(_finish(hold, true))
	run.append_array(_collected_end(true))
	return run

## Whether a key press is a member of a bound combo: its modifiers exactly, its key one of the two.
func is_member(event: InputEventKey) -> bool:
	for combo: Dictionary in bindings.combos():
		if same_mods(combo, event) and event.keycode in (combo["keys"] as Array):
			return true
	return false

static func same_mods(combo: Dictionary, event: InputEventKey) -> bool:
	return (combo["ctrl"] == true) == event.ctrl_pressed and (combo["alt"] == true) == event.alt_pressed \
		and (combo["shift"] == true) == event.shift_pressed and (combo["meta"] == true) == event.meta_pressed

## The combo a collected set is, under its first key's modifiers: its command, "" for none.
func combo_of(group: Array[HeldKeys.Hold]) -> String:
	if group.size() != 2:
		return ""
	var first: InputEventKey = group[0].press
	var keys: Array = [group[0].press.keycode, group[1].press.keycode]
	for combo: Dictionary in bindings.combos():
		var wanted: Array = combo["keys"]
		if same_mods(combo, first) and keys[0] != keys[1] and keys[0] in wanted and keys[1] in wanted:
			return str(combo["command"])
	return ""

## A hold ended: its end handlers told, and its release command.
func _finish(hold: HeldKeys.Hold, cancelled: bool) -> Array[Dictionary]:
	var run: Array[Dictionary] = []
	hold.finish(cancelled)
	if not hold.release_command.is_empty():
		run.append({"command": hold.release_command, "context": hold.context, "hold": hold})
	return run

## Once no collected key is down: the set's binding (none when cancelled), and the set cleared.
func _collected_end(cancelled: bool) -> Array[Dictionary]:
	var run: Array[Dictionary] = []
	if _collected.is_empty() or _collected.any(func(hold: HeldKeys.Hold) -> bool: return not hold.ended):
		return run
	var group: Array[HeldKeys.Hold] = _collected.duplicate()
	_collected.clear()
	if cancelled or group.any(func(hold: HeldKeys.Hold) -> bool: return hold.cancelled):
		return run
	var combo: String = combo_of(group)
	if not combo.is_empty():
		run.append({"command": combo, "context": InputBindings.PLAY, "hold": null})
		return run
	for hold: HeldKeys.Hold in group:
		if hold.ran:
			continue
		var command: String = str(bindings.press_binding(hold.context, hold.press).get("command", ""))
		if not command.is_empty():
			run.append({"command": command, "context": hold.context, "hold": null})
	return run
