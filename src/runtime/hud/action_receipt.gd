class_name ActionReceipt
extends Label

# The windows' one set of action states (FEAT.433, the dialogs review pages 4, 5 and 8: "Apply the same pending, error,
# empty and selected states across each flow"): a short line that stands beside the action it reports on -- Grab all,
# Give, Buy, Sell ticked, the inn's foot -- never at the far end of the window.
#
#   - pending: what was asked, dim ("Grab all: asked MUME…"); the controls it guards are disabled until an answer
#     comes, so that a bulk action is never sent twice. One with no answer after PENDING_SECONDS is given up, in
#     the warning colour, and nothing is resent.
#   - done: what happened, in `good`.
#   - quote: an offer or a value (the inn's rent, a keeper's price), in `accent`: a quote is never a completed action.
#   - partial: what went and what did not ("Took 2 of 3; 1 left"), in `partial`; the window marks the affected rows.
#   - unclear: the action may have gone through and its answer was not read, in `partial`; never a refusal.
#   - refused: MUME's words, or the client's reason, in `warning`.
#   - idle: nothing, or a plain note (note()).
#   - sent: a command that goes without the bridge's confirmation: no answer will come, so nothing waits.
#
# The empty state of a list is show_empty(): a short line, the list's frame hidden (no empty frame). The selected
# state is the window's own (a Tree's row, a chosen cell); while pending, nothing here clears it.
#
# Colours are palette tokens (HudStyle.tint()), never literals.

## Emitted when the receipt leaves the pending state (an answer came, or it was given up).
signal settled

const IDLE: StringName = &"idle"
const PENDING: StringName = &"pending"
const DONE: StringName = &"done"
const QUOTE: StringName = &"quote"
const PARTIAL: StringName = &"partial"
const REFUSED: StringName = &"refused"
const SENT: StringName = &"sent"
const UNCLEAR: StringName = &"unclear"

## The palette token each state shows in.
const TOKENS: Dictionary[StringName, StringName] = {
	IDLE: &"text_dim", PENDING: &"text_dim", DONE: &"good", QUOTE: &"accent", PARTIAL: &"partial", REFUSED: &"warning",
	SENT: &"text_dim", UNCLEAR: &"partial",
}
## How long a pending action waits for its answer before it is given up.
const PENDING_SECONDS: float = 20.0
const GIVEN_UP: String = "No answer seen from MUME; nothing was resent."

var state: StringName = IDLE
## The controls disabled while pending, with what they were before.
var guarded: Array[Control] = []
var _held: Dictionary[Control, bool] = {}
var _waited: float = 0.0
var _own_clock: bool = true

func _init(size: int = HudStyle.SMALL_SIZE) -> void:
	name = "Receipt"
	add_theme_font_size_override("font_size", size)
	autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	set_process(false)
	HudStyle.tint(self, TOKENS[IDLE])

## Disables `controls` whenever this receipt is pending.
func guard(controls: Array[Control]) -> void:
	for control: Control in controls:
		if control != null and not control in guarded:
			guarded.append(control)

func is_pending() -> bool:
	return state == PENDING

func pending(words: String, own_clock: bool = true) -> void:
	_own_clock = own_clock
	_show(PENDING, words)

func done(words: String) -> void:
	_show(DONE, words)

func quote(words: String) -> void:
	_show(QUOTE, words)

func partial(words: String) -> void:
	_show(PARTIAL, words)

func refused(words: String) -> void:
	_show(REFUSED, words)

func unclear(words: String) -> void:
	_show(UNCLEAR, words)

func sent(words: String) -> void:
	_show(SENT, words)

## A plain line of the window's own (a hint, a cancel): no state of an action.
func note(words: String) -> void:
	_show(IDLE, words)

## Back to nothing shown (a new keeper, a closed window).
func clear() -> void:
	_show(IDLE, "")

## A pending action with no answer: given up, nothing resent.
func give_up() -> void:
	if is_pending():
		refused(GIVEN_UP)

func _show(to: StringName, words: String) -> void:
	var was_pending: bool = is_pending()
	state = to
	text = words
	visible = not words.is_empty()
	HudStyle.tint(self, TOKENS[to])
	_waited = 0.0
	set_process(to == PENDING and _own_clock)
	if to == PENDING:
		_hold()
	elif was_pending:
		_release()
		settled.emit()

func _hold() -> void:
	for control: Control in guarded:
		if not is_instance_valid(control) or _held.has(control):
			continue
		if control is BaseButton:
			_held[control] = (control as BaseButton).disabled
			(control as BaseButton).disabled = true
		elif control is LineEdit:
			_held[control] = (control as LineEdit).editable
			(control as LineEdit).editable = false
		elif control is SpinBox:
			_held[control] = (control as SpinBox).editable
			(control as SpinBox).editable = false

func _release() -> void:
	for control: Control in _held:
		if not is_instance_valid(control):
			continue
		if control is BaseButton:
			(control as BaseButton).disabled = _held[control]
		elif control is LineEdit:
			(control as LineEdit).editable = _held[control]
		elif control is SpinBox:
			(control as SpinBox).editable = _held[control]
	_held.clear()

## Keeps a guarded button disabled while pending when its window sets it anew (a window's own update of its buttons).
func hold_again() -> void:
	if not is_pending():
		return
	for control: Control in guarded:
		if control is BaseButton and is_instance_valid(control):
			(control as BaseButton).disabled = true

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(delta: float) -> void:
	FrameBudget.begin(&"hud.action_receipt")
	process_frame_work(delta)
	FrameBudget.end(&"hud.action_receipt")

func process_frame_work(delta: float) -> void:
	wait(delta)

func wait(seconds: float) -> void:
	if not is_pending() or not _own_clock:
		return
	_waited += seconds
	if _waited >= PENDING_SECONDS:
		give_up()

## A list's empty state: `note` says `words` and the list's `frame` is hidden while `empty`; otherwise the note goes.
## The note takes the frame's place: where the frame fills a tall body (the shop's stock), the note fills it too and
## stands in its middle, not one line at the top of an empty body (the picture verdict of 2026-12-03, FIX.857 point 1).
static func show_empty(frame: Control, note: Label, empty: bool, words: String) -> void:
	note.text = words if empty else ""
	note.visible = empty
	if frame != null:
		frame.visible = not empty
		var fills: bool = (frame.size_flags_vertical & Control.SIZE_EXPAND) != 0
		note.size_flags_vertical = frame.size_flags_vertical if fills else note.size_flags_vertical
		if fills:
			note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
