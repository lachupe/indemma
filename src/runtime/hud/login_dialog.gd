class_name LoginDialog
extends PanelContainer

signal closed
signal back_pressed

const KIND_NAME: String = "name"
const KIND_PASSWORD: String = "password"

var send: Callable
var may_send: Callable = func() -> bool: return true
var entry_refusal: Callable
var _wait_shown: String = ""

var kind: String = ""
var serial: int = -1
var waiting: bool = false
const WAIT_GIVE_UP_MS: int = 10000
const NO_ANSWER_WORDS: String = "No answer from MUME yet. Press again, or use the terminal."
var clock_ms: Callable = func() -> int: return Time.get_ticks_msec()
var _waiting_since: int = 0
var dismissed: bool = false
var held: bool = false
var echo: bool = true

var title := HudStyle.text("Log in to MUME", HudStyle.WINDOW_SIZE, &"title")
var field_label := HudStyle.text("", HudStyle.SMALL_SIZE, &"text")
const HINT_NOT_KEPT: String = "The pass phrase goes straight to MUME: it is not shown, kept or logged."
const CONTINUE_WORD: String = "Continue"
const LOG_IN_WORD: String = "Log in"
var prompt_label := HudStyle.text("", HudStyle.SMALL_SIZE, &"text_dim")
var name_field := LineEdit.new()
var password_field := LineEdit.new()
var notice := HudStyle.text("", HudStyle.SMALL_SIZE, &"warning")
var login_button := Button.new()
var terminal_button := Button.new()
var back_button := Button.new()
var account_badge := PanelContainer.new()
var account_words := HudStyle.text("", HudStyle.SMALL_SIZE, &"text")
var hint := HudStyle.text(HINT_NOT_KEPT, HudStyle.SMALL_SIZE, &"text_dim")

func _init() -> void:
	name = "LoginDialog"
	visible = false
	HudStyle.window_ground(self, HudStyle.WINDOW_MARGIN)
	WindowPlace.fit(self, &"compact")
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", HudStyle.GAP)
	add_child(column)
	column.add_child(HudStyle.window_head(title, Callable()))
	prompt_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(prompt_label)
	account_badge.name = "AccountBadge"
	account_badge.add_theme_stylebox_override("panel", HudStyle.soft_panel())
	account_badge.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	account_words.name = "AccountWords"
	account_badge.add_child(account_words)
	account_badge.visible = false
	column.add_child(account_badge)
	field_label.name = "FieldLabel"
	column.add_child(field_label)
	setup_field(name_field, "The account's name")
	column.add_child(name_field)
	setup_field(password_field, "")
	password_field.secret = true
	password_field.context_menu_enabled = false
	password_field.drag_and_drop_selection_enabled = false
	column.add_child(password_field)
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notice.visible = false
	column.add_child(notice)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(hint)
	HudStyle.window_button(login_button, CONTINUE_WORD, &"primary", press)
	HudStyle.window_button(terminal_button, "Use the terminal", &"", dismiss)
	terminal_button.tooltip_text = "Put this window away and answer MUME on the command line [Esc]"
	HudStyle.window_button(back_button, "Back", &"", func() -> void: back_pressed.emit())
	back_button.name = "Back"
	back_button.tooltip_text = "Leave this login and go back to the start window"
	column.add_child(HudStyle.window_foot([back_button, terminal_button, login_button] as Array[Button]))
	visibility_changed.connect(on_visibility)
	refresh()

func setup_field(field: LineEdit, placeholder: String) -> void:
	field.placeholder_text = placeholder
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.add_theme_font_size_override("font_size", HudStyle.BODY_SIZE)
	field.text_submitted.connect(func(_text: String) -> void: press())

func show_prompt(login: Dictionary, echo_on: bool) -> void:
	echo = echo_on
	var next: String = str(login.get("kind", ""))
	if not next in [KIND_NAME, KIND_PASSWORD]:
		end()
		return
	var number: int = int(login["serial"]) if login.get("serial") is float or login.get("serial") is int else serial
	var fresh: bool = next != kind or number != serial
	kind = next
	serial = number
	prompt_label.text = "MUME asks: %s" % str(login.get("text", "")).strip_edges()
	var refused: Dictionary = login.get("refused", {}) if login.get("refused") is Dictionary else {}
	var said: String = str(refused.get("text", "")).strip_edges()
	if fresh:
		waiting = false
		wipe_password()
		if kind == KIND_NAME and not said.is_empty():
			name_field.select_all()
	var was_editable: bool = visible and (name_field.editable if next == KIND_NAME else password_field.editable)
	notice.text = said
	refresh()
	var now_editable: bool = visible and (name_field.editable if kind == KIND_NAME else password_field.editable)
	if fresh or (now_editable and not was_editable):
		focus_field()

static func password_label(said: String) -> String:
	var words: String = said.to_lower()
	if words.contains("character"):
		return "Character password"
	if words.contains("account"):
		return "Account pass phrase"
	return "Pass phrase"

func end() -> void:
	kind = ""
	serial = -1
	waiting = false
	dismissed = false
	notice.text = ""
	prompt_label.text = ""
	wipe_password()
	name_field.text = ""
	refresh()

func active() -> bool:
	return not kind.is_empty()

func set_held(holding: bool) -> void:
	var was_visible: bool = visible
	held = holding
	refresh()
	if visible and not was_visible:
		focus_field()

func dismiss() -> void:
	dismissed = true
	refresh()
	closed.emit()

func reopen() -> void:
	dismissed = false
	refresh()
	focus_field()

func typing() -> bool:
	return visible and (name_field.is_editing() or password_field.is_editing())

func press() -> void:
	if waiting or kind.is_empty() or not send.is_valid():
		return
	if not bool(may_send.call()):
		say("Another client owns the session: this one only watches it.")
		return
	if kind == KIND_NAME:
		var typed: String = name_field.text.strip_edges()
		if typed.is_empty():
			return
		if not bool(send.call(typed, false)):
			say("That did not reach MUME.")
			return
	else:
		if echo:
			say(ECHO_ON_WORDS)
			return
		if not world_wait_words().is_empty():
			return
		var phrase: String = password_field.text
		wipe_password()
		if phrase.is_empty():
			return
		if not bool(send.call(phrase, true)):
			say("That did not reach MUME.")
			return
	waiting = true
	_waiting_since = int(clock_ms.call())
	notice.text = ""
	refresh()

func _process(_delta: float) -> void:
	FrameBudget.begin(&"hud.login_dialog")
	process_frame_work(_delta)
	FrameBudget.end(&"hud.login_dialog")

func process_frame_work(_delta: float) -> void:
	check_wait()
	if visible and kind == KIND_PASSWORD and world_wait_words() != _wait_shown:
		refresh()

func world_wait_words() -> String:
	return str(entry_refusal.call()) if entry_refusal.is_valid() else ""

func check_wait() -> void:
	if waiting and int(clock_ms.call()) - _waiting_since >= WAIT_GIVE_UP_MS:
		waiting = false
		say(NO_ANSWER_WORDS)

const ECHO_ON_WORDS: String = "MUME has not hidden what is typed, so the pass phrase is not asked for here."

func wipe_password() -> void:
	password_field.text = ""

func say(text: String) -> void:
	notice.text = text
	refresh()

func on_visibility() -> void:
	if not visible:
		wipe_password()
		name_field.release_focus()
		password_field.release_focus()

func block_reason(asks_password: bool) -> String:
	if not _wait_shown.is_empty():
		return "Waiting for the world and its shaders"
	if waiting:
		return "MUME has not answered yet"
	if not active():
		return "MUME asks for no login now"
	return "MUME has not hidden what is typed" if asks_password and echo else ""

func refresh() -> void:
	var show: bool = active() and not dismissed and not held
	var asks_name: bool = kind == KIND_NAME
	var asks_password: bool = kind == KIND_PASSWORD
	name_field.visible = not asks_password
	password_field.visible = asks_password
	hint.visible = asks_password
	field_label.text = password_label(prompt_label.text) if asks_password else "Account or character name"
	var account: String = name_field.text.strip_edges()
	account_badge.visible = asks_password and not account.is_empty()
	account_words.text = "Account  %s" % account
	back_button.visible = asks_password
	name_field.editable = asks_name and not waiting
	password_field.editable = asks_password and not waiting and not echo
	password_field.placeholder_text = "" if asks_password else "asked for after the name"
	if asks_password and echo and not waiting and notice.text.is_empty():
		notice.text = ECHO_ON_WORDS
	elif notice.text == ECHO_ON_WORDS and not (asks_password and echo):
		notice.text = ""
	notice.visible = not notice.text.is_empty()
	_wait_shown = world_wait_words() if asks_password else ""
	HudStyle.block(login_button, block_reason(asks_password))
	login_button.text = "Waiting for MUME…" if waiting else (_wait_shown if not _wait_shown.is_empty() \
		else (LOG_IN_WORD if asks_password else CONTINUE_WORD))
	if visible != show:
		visible = show

func focus_field() -> void:
	if not visible or not is_inside_tree():
		return
	var field: LineEdit = name_field if kind == KIND_NAME else password_field
	if not field.editable or not field.is_visible_in_tree():
		return
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused != null and focused.is_visible_in_tree() and focused != name_field and focused != password_field \
			and ((focused is LineEdit and (focused as LineEdit).is_editing()) or focused is TextEdit):
		return
	field.grab_focus()
	field.edit()
