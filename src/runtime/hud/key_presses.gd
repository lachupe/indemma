class_name KeyPresses
extends RefCounted

# When a key's command runs (FEAT.478, FEAT.901; facts row input.binding, with InputBindings, which says what it is).
# The user's rule, 2026-12-29 (over 2026-12-03's "when all are released ... then collected combo fires"):
#
#   "I want to bind W to fire on release and clean only, with no other keys pressed. I want to bind W+E (W holding) to
#   fire on release or E, and not trigger W on further release of W, because WE already fired. [...] At the same time
#   Alt+1 should fire on holding alt and pressing repeatedly 1 - on every press"
#
# So, for a key press in a context:
#   1. a key that no bound combo names (with exactly its modifiers) runs its binding on press;
#   2. a key a bound combo names waits: let go while the combo's other key is down it runs the combo, and the other key
#      gives nothing more of its own (pressed again beside the key still held, the combo runs again); let go otherwise
#      it runs its own binding; a key that is not its combo's other key pressed over it sends it at once, before
#      that key's own command (the user, 2027-01-02, ADR 0625), so rolled keys lose no step;
#   3. an event word overrides the rule: `press:KEY` runs on press always, `release:KEY` on its release, `hold:KEY` on
#      press with its command told the release (the Hold's end: HeldKeys);
#   4. every press taken gets exactly one release (HeldKeys): its key up, a modifier of its chord up, or cancel();
#      a cancelled release runs `release:` bindings and the Holds' ends (told it was cancelled), never a combo
#      nor a waiting key's own binding;
#   5. a repeat never runs: it is swallowed while its key is held here, and left alone otherwise.
#
# Pure: it is told the events and returns what to run, [{"command", "context", "hold"}], in order; InputController
# runs them (CommandRunner.run_bound(), with the Hold as the running binding's).

var bindings: InputBindings = null
var held := HeldKeys.new()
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
	out["run"].append_array(_overtaken(event))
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
	out["taken"] = true
	return out

## A key let go: what runs, in order.
func release(event: InputEventKey) -> Array[Dictionary]:
	var run: Array[Dictionary] = []
	if event == null or event.pressed:
		return run
	var ended: Array[HeldKeys.Hold] = held.up(event)
	while not ended.is_empty():
		var hold: HeldKeys.Hold = ended.pop_front()
		run.append_array(_finish(hold, false))
		run.append_array(_waited(hold, ended + held.holds))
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

## The command of the combo two held keys make, under the modifiers of both: "" for none.
func combo_of(one: InputEventKey, other: InputEventKey) -> String:
	for combo: Dictionary in bindings.combos():
		var wanted: Array = combo["keys"]
		if one.keycode != other.keycode and one.keycode in wanted and other.keycode in wanted \
				and same_mods(combo, one) and same_mods(combo, other):
			return str(combo["command"])
	return ""

## A hold ended: its end handlers told, and its release command.
func _overtaken(event: InputEventKey) -> Array[Dictionary]:
	var run: Array[Dictionary] = []
	if InputBindings.Chord.modifier_of(event.keycode) != KEY_NONE:
		return run
	for hold: HeldKeys.Hold in held.holds:
		if not hold.collected or hold.ran or hold.spoiled or not combo_of(hold.press, event).is_empty() or _joined(hold):
			continue
		hold.ran = true
		var command: String = str(bindings.press_binding(hold.context, hold.press).get("command", ""))
		if not command.is_empty():
			run.append({"command": command, "context": hold.context, "hold": null})
	return run

func _joined(hold: HeldKeys.Hold) -> bool:
	for other: HeldKeys.Hold in held.holds:
		if other != hold and other.collected and not combo_of(hold.press, other.press).is_empty():
			return true
	return false

func _finish(hold: HeldKeys.Hold, cancelled: bool) -> Array[Dictionary]:
	var run: Array[Dictionary] = []
	hold.finish(cancelled)
	if not hold.release_command.is_empty():
		run.append({"command": hold.release_command, "context": hold.context, "hold": hold})
	return run

## What a combo's key runs when let go: the combo with the key pressed last among those still down, else its own binding
## when it was held alone.
func _waited(hold: HeldKeys.Hold, still_down: Array[HeldKeys.Hold]) -> Array[Dictionary]:
	if not hold.collected:
		return []
	for at: int in range(still_down.size() - 1, -1, -1):
		var other: HeldKeys.Hold = still_down[at]
		var combo: String = combo_of(hold.press, other.press) if other.collected else ""
		if not combo.is_empty():
			other.spoiled = true
			return [{"command": combo, "context": InputBindings.PLAY, "hold": null}]
	if hold.ran or hold.spoiled:
		return []
	var command: String = str(bindings.press_binding(hold.context, hold.press).get("command", ""))
	return [] if command.is_empty() else [{"command": command, "context": hold.context, "hold": null}]
