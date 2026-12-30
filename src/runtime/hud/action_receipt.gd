class_name ActionReceipt
extends Label

signal settled

const IDLE: StringName = &"idle"
const PENDING: StringName = &"pending"
const DONE: StringName = &"done"
const QUOTE: StringName = &"quote"
const PARTIAL: StringName = &"partial"
const REFUSED: StringName = &"refused"
const SENT: StringName = &"sent"
const UNCLEAR: StringName = &"unclear"
const DROPPED: StringName = &"dropped"

const TOKENS: Dictionary[StringName, StringName] = {
	IDLE: &"text_dim", PENDING: &"text_dim", DONE: &"good", QUOTE: &"accent", PARTIAL: &"partial", REFUSED: &"danger",
	SENT: &"text_dim", UNCLEAR: &"partial", DROPPED: &"text_dim",
}
const MARKS: Dictionary[StringName, CommandPress.Outcome] = {
	DONE: CommandPress.Outcome.DONE, REFUSED: CommandPress.Outcome.REFUSED,
	DROPPED: CommandPress.Outcome.DROPPED, UNCLEAR: CommandPress.Outcome.UNCLEAR,
}
const MARK_GAP: float = 5.0

var state: StringName = IDLE
var guarded: Array[Control] = []
var _held: Dictionary[Control, bool] = {}
var mark := CommandMark.new()
var press: CommandPress = null
var _done_words: String = ""
var _plain := StyleBoxEmpty.new()

func _init(size: int = HudStyle.SMALL_SIZE) -> void:
	name = "Receipt"
	add_theme_font_size_override("font_size", size)
	autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	add_theme_stylebox_override("normal", _plain)
	add_child(mark, false, Node.INTERNAL_MODE_BACK)
	HudStyle.tint(self, TOKENS[IDLE])

func guard(controls: Array[Control]) -> void:
	for control: Control in controls:
		if control != null and not control in guarded:
			guarded.append(control)

func is_pending() -> bool:
	return state == PENDING

func follow(made: CommandPress, waiting_words: String, done_words: String = "") -> void:
	leave_press()
	press = made
	press.window_open = is_visible_in_tree
	_done_words = done_words
	press.changed.connect(show_press)
	pending(waiting_words)
	show_press()

func leave_press() -> void:
	if press != null:
		press.changed.disconnect(show_press)
	press = null

func show_press() -> void:
	var made: CommandPress = press
	if made.waits():
		return
	match made.outcome():
		CommandPress.Outcome.DONE:
			done(_done_words if not _done_words.is_empty() else made.words())
		CommandPress.Outcome.REFUSED:
			refused(made.words())
		CommandPress.Outcome.DROPPED:
			dropped(made.words())
		CommandPress.Outcome.UNCLEAR:
			unclear(made.words())
		_:
			_show(IDLE, "")

func pending(words: String) -> void:
	_show(PENDING, words)

func done(words: String) -> void:
	_show(DONE, words)

func quote(words: String) -> void:
	_show(QUOTE, words)

func partial(words: String) -> void:
	_show(PARTIAL, words)

func refused(words: String) -> void:
	_show(REFUSED, words)

func dropped(words: String) -> void:
	_show(DROPPED, words)

func unclear(words: String) -> void:
	_show(UNCLEAR, words)

func sent(words: String) -> void:
	_show(SENT, words)

func note(words: String) -> void:
	_show(IDLE, words)

func clear() -> void:
	leave_press()
	_show(IDLE, "")

func _show_mark(outcome: CommandPress.Outcome) -> void:
	mark.show_outcome(outcome if visible else CommandPress.Outcome.FREE)
	_plain.content_margin_left = CommandMark.SIDE + MARK_GAP if mark.visible else 0.0
	var line: float = get_theme_font("font").get_height(get_theme_font_size("font_size"))
	mark.position = Vector2(0.0, maxf(0.0, (line - CommandMark.SIDE) * 0.5))

func _show(to: StringName, words: String) -> void:
	var was_pending: bool = is_pending()
	state = to
	text = words
	visible = not words.is_empty()
	HudStyle.tint(self, TOKENS[to])
	_show_mark(MARKS.get(to, CommandPress.Outcome.FREE))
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
			HudStyle.foot_line(control, true)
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
			HudStyle.foot_line(control, false)
		elif control is LineEdit:
			(control as LineEdit).editable = _held[control]
		elif control is SpinBox:
			(control as SpinBox).editable = _held[control]
	_held.clear()

func hold_again() -> void:
	if not is_pending():
		return
	for control: Control in guarded:
		if control is BaseButton and is_instance_valid(control):
			(control as BaseButton).disabled = true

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
