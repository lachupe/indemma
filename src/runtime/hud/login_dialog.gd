class_name LoginDialog
extends PanelContainer

# MUME's login as a window (the user, 2026-10-02: "Asking for account name and password should happen outside
# of the telnet window."). While MMapper.Session.State carries `login` -- MUME waits at "By what name do you wish
# to be known?" or at "Account pass phrase:" (docs/current/hud-and-input.md, "Start screen, login and characters") -- it shows the field MUME asks for: the name,
# then the pass phrase, masked. A vertical form (FEAT.436, the dialogs review page 3): a stable heading, MUME's own words
# dim under it, then the one field MUME asks for now under its label, and MUME's refusal ("Wrong password.") inline
# under that field. The name step's button is Continue, the pass phrase step's Log in; either, or Enter in the field,
# sends that one answer to MUME; nothing is sent before the press, and nothing by itself.
#
# The pass phrase is held nowhere but in its field while it is typed. A press takes it out of the field, wipes
# the field together with its undo history (LineEdit.clear() keeps that, so Ctrl+Z would bring a pass phrase
# back; setting the text does not), and hands it to `send` with `secret` true: the session controller's
# send_login(), which goes round the transcript, the command history, the capture and everything else a typed
# line reaches. The field is wiped as well whenever the window goes away. It is asked for only while MUME has
# its echo off, which is what makes MMapper keep the line from its own log and readers.
#
# The terminal still works as before: the command line takes the name and the pass phrase as it always did
# (hidden, not echoed and not kept while MUME has echo off), and Escape or "Use the terminal" puts this window
# away until the next login. Without `login` in the state it is not shown.
#
# The name is not kept either: nothing here writes a file, and the field is emptied when the login is over.
#
# "Remember me" (TODO 11.10, the user's decision of 2026-10-04): the press that sends the name first tells MMapper
# whether to keep this login as its own auto-login (MMapper.Session.RememberLogin {"remember": bool}). MMapper keeps
# what it relays at MUME's own prompts, once MUME accepts it, in memory while it runs (ADR 0170: the core backend saves
# nothing, no keychain; the embedded core runs as long as the game, so a reconnect in the same run logs in by itself and
# the next start asks again); the request carries only the flag, and the client keeps nothing. Unticked, MMapper stops remembering. Shown at the name
# prompt (MMapper.Session.State's `rememberedAccount`, null or a name), and ticked at a login's start
# where MMapper already remembers one; where it says it cannot (`rememberUnavailable`), a dim line says so instead.

## Escape or "Use the terminal" put the window away.
signal closed

const KIND_NAME: String = "name"
const KIND_PASSWORD: String = "password"

## Sends one answer straight to MUME, (text: String, secret: bool) -> bool; false when it did not go.
var send: Callable
## Whether this client may speak now, () -> bool: a client that only observes shows the window and sends nothing.
var may_send: Callable = func() -> bool: return true
## Tells MMapper to remember the login, or to stop, (on: bool) -> void; the session controller sends the package.
var remember: Callable
## Whether the MMapper in use is the core built into the game, () -> bool (the session controller's; unset: separate).
var built_in: Callable
var world_ready: Callable
var world_progress: Callable
var _wait_shown: String = ""

## What MMapper said of remembering: the account it logs in to by itself ("" for none), and why it cannot ("" when it can).
var remembered_account: String = ""
var remember_unavailable: String = ""

## What MUME asks for now: "name", "password", or "" for nothing.
var kind: String = ""
## `login.serial` of the prompt shown: one more each time MUME prints a prompt, so the prompt printed again
## (after a refusal) is told from the state sent again. -1 while MMapper sends none.
var serial: int = -1
## An answer went out and MUME has not asked or refused since.
var waiting: bool = false
## FIX.776 L2: "Waiting for MUME…" gives up after WAIT_GIVE_UP_MS with no answer: the button comes back with a line.
const WAIT_GIVE_UP_MS: int = 10000
const NO_ANSWER_WORDS: String = "No answer from MUME yet. Press again, or use the terminal."
var clock_ms: Callable = func() -> int: return Time.get_ticks_msec()
var _waiting_since: int = 0
## Escape or "Use the terminal" put the window away; it stays away until this login is over.
var dismissed: bool = false
## Another window stands where this one would (the profile screen).
var held: bool = false
## Whether MUME echoes what is typed. The pass phrase is asked for here only while it does not.
var echo: bool = true

var title := HudStyle.text("Log in to MUME", HudStyle.WINDOW_SIZE, &"title")
## The field's label: what is asked at this step.
var field_label := HudStyle.text("", HudStyle.SMALL_SIZE, &"text")
## What the remember box does and for how long: MMapper's memory, until it closes (ADR 0170).
## What Remember me keeps, and for how long, by which MMapper is used (FEAT.436 slice 8, the user, 2026-12-01: the old line
## said "nothing is written to disk", wrong for a separate MMapper): the built-in core keeps nothing past this run (ADR
## 0170); a separate MMapper keeps an accepted login as its own auto-login (its settings and the system keychain).
const REMEMBER_BUILT_IN: String = "Kept only in memory while the game runs; nothing is written to disk."
const REMEMBER_SEPARATE: String = "MMapper keeps the login once MUME accepts it, as its own auto-login (its settings and the system keychain), until you untick this."
## The pass phrase step's line, by the state (FIX.772 L1: "not kept" was wrong while Remember me keeps the login in a
## separate MMapper, and the box is not on that step to say so).
const HINT_NOT_KEPT: String = "The pass phrase goes straight to MUME: it is not shown, kept or logged."
const HINT_KEPT_SEPARATE: String = "The pass phrase goes to MUME and is not shown or logged here. Remember me is on: MMapper keeps the login, with it, in its settings and the system keychain."
const HINT_KEPT_BUILT_IN: String = "The pass phrase goes to MUME and is not shown or logged. Remember me is on: it is kept only in memory while the game runs."
## The two steps' button words.
const CONTINUE_WORD: String = "Continue"
const LOG_IN_WORD: String = "Log in"
## MUME's own words for what it asks.
var prompt_label := HudStyle.text("", HudStyle.SMALL_SIZE, &"text_dim")
var name_field := LineEdit.new()
var password_field := LineEdit.new()
## MUME's refusal, or why nothing can be sent.
var notice := HudStyle.text("", HudStyle.SMALL_SIZE, &"warning")
var login_button := Button.new()
var terminal_button := Button.new()
## Under the pass phrase field at 11 px (FEAT.237; decided by Fable, 2026-11-12, user asleep).
var hint := HudStyle.text(HINT_NOT_KEPT, HudStyle.SMALL_SIZE, &"text_dim")
var remember_box := CheckBox.new()
var remember_note := HudStyle.text("", HudStyle.SMALL_SIZE, &"text_dim")
## How long a remembered login lasts, beside the box.
var remember_words := HudStyle.text(REMEMBER_SEPARATE, HudStyle.TINY_SIZE, &"text_dim")

func _init() -> void:
	name = "LoginDialog"
	visible = false
	HudStyle.window_ground(self, HudStyle.WINDOW_MARGIN)
	# A Compact window (guide 8.2; the Fable review of 2026-12-03, A7): its width by the class, the rules its head's and foot's.
	WindowPlace.fit(self, &"compact")
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", HudStyle.GAP)
	add_child(column)
	# No "×": the dismiss has a consequence its words name ("Use the terminal"), in the foot (decided by Fable,
	# 2026-11-12).
	column.add_child(HudStyle.window_head(title, Callable()))
	prompt_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(prompt_label)
	# One field at a time, under its label, the refusal inline under it (FEAT.436).
	field_label.name = "FieldLabel"
	column.add_child(field_label)
	setup_field(name_field, "The account's name")
	column.add_child(name_field)
	setup_field(password_field, "")
	# Masked, and with no way out of the field: no menu to copy from, no dragging the text elsewhere.
	password_field.secret = true
	password_field.context_menu_enabled = false
	password_field.drag_and_drop_selection_enabled = false
	column.add_child(password_field)
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notice.visible = false
	column.add_child(notice)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(hint)
	remember_box.name = "RememberMe"
	remember_box.text = "Remember me"
	remember_box.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(remember_box)
	remember_box.visible = false
	column.add_child(remember_box)
	remember_words.name = "RememberWords"
	remember_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	remember_words.visible = false
	column.add_child(remember_words)
	remember_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	remember_note.visible = false
	column.add_child(remember_note)
	# [Use the terminal] [Continue / Log in]: dismiss left of the primary; Enter in a field is the primary (FEAT.239).
	HudStyle.window_button(login_button, CONTINUE_WORD, &"primary", press)
	HudStyle.window_button(terminal_button, "Use the terminal", &"", dismiss)
	terminal_button.tooltip_text = "Put this window away and answer MUME on the command line [Esc]"
	column.add_child(HudStyle.window_foot([terminal_button, login_button] as Array[Button]))
	visibility_changed.connect(on_visibility)
	refresh()

func setup_field(field: LineEdit, placeholder: String) -> void:
	field.placeholder_text = placeholder
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.add_theme_font_size_override("font_size", HudStyle.BODY_SIZE)
	field.text_submitted.connect(func(_text: String) -> void: press())

# -- What MMapper says -----------------------------------------------------------------------------

## MMapper.Session.State's `login` ({} for none: no prompt, a character in the game, MUME gone) and its `echo`. Called at every state: the same prompt sent again changes nothing a player
## typed; a new prompt (another kind, or the next `serial`) is asked afresh, with MUME's refusal if it gave one.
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
			# MUME did not take the name: it is typed again.
			name_field.select_all()
	notice.text = said
	refresh()
	if fresh:
		focus_field()

## What MMapper.Session.State says of remembering the login, at every state (ahead of show_prompt()): the box shows
## where MMapper can remember, and is ticked at the start of each login where MMapper already remembers one.
func note_remember(state: Dictionary) -> void:
	remembered_account = str(state["rememberedAccount"]) if state.get("rememberedAccount") is String else ""
	remember_unavailable = str(state["rememberUnavailable"]) if state.get("rememberUnavailable") is String else ""
	if not active():
		remember_box.set_pressed_no_signal(not remembered_account.is_empty())
	refresh_remember()

## The pass phrase field's label from MUME's own prompt (the user, 2026-12-01: "mume sometimes gas passoerd for account
## and then additionally password for a char. They might be different"): MUME asks "Account pass phrase:" for the
## account and "Character password:" for a character that has its own.
static func password_label(said: String) -> String:
	var words: String = said.to_lower()
	if words.contains("character"):
		return "Character password"
	if words.contains("account"):
		return "Account pass phrase"
	return "Pass phrase"

## The pass phrase line for the state: whether Remember me was on when the name went, and which MMapper keeps it.
func hint_text() -> String:
	if not remember_box.button_pressed or not remember_unavailable.is_empty():
		return HINT_NOT_KEPT
	return HINT_KEPT_BUILT_IN if built_in.is_valid() and bool(built_in.call()) else HINT_KEPT_SEPARATE

func refresh_remember() -> void:
	remember_words.text = REMEMBER_BUILT_IN if built_in.is_valid() and bool(built_in.call()) else REMEMBER_SEPARATE
	var can: bool = remember_unavailable.is_empty()
	remember_box.visible = can and kind == KIND_NAME
	remember_box.disabled = waiting
	remember_words.visible = remember_box.visible
	remember_note.visible = not remember_unavailable.is_empty() and kind == KIND_NAME
	remember_note.text = "Logins are not remembered on this machine: %s." % remember_unavailable

## The box's word to MMapper, ahead of the name it is for.
func send_remember() -> void:
	if remember_box.visible and remember.is_valid():
		remember.call(remember_box.button_pressed)

## The login is over, or was never there: everything typed is dropped and the window goes.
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

## Whether MUME waits at a login prompt, the window shown or not.
func active() -> bool:
	return not kind.is_empty()

func set_held(holding: bool) -> void:
	held = holding
	refresh()

## Escape or "Use the terminal": away until this login is over, the pass phrase field wiped.
func dismiss() -> void:
	dismissed = true
	refresh()
	closed.emit()

## Brings the window back while MUME still waits at its login.
func reopen() -> void:
	dismissed = false
	refresh()
	focus_field()

## Whether one of its fields is being typed into, so that no hotkey acts on what is typed.
func typing() -> bool:
	return visible and (name_field.is_editing() or password_field.is_editing())

# -- Acting ----------------------------------------------------------------------------------------

## Continue or Log in, or Enter in a field: the one answer MUME asks for goes out, once. Nothing else sends.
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
		send_remember()
		if not bool(send.call(typed, false)):
			say("That did not reach MUME.")
			return
	else:
		if echo:
			say(ECHO_ON_WORDS)
			return
		if not world_wait_words().is_empty():
			return
		# Out of the field before anything else happens to it, and kept in this one variable until sent.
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

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(_delta: float) -> void:
	FrameBudget.begin(&"hud.login_dialog")
	process_frame_work(_delta)
	FrameBudget.end(&"hud.login_dialog")

func process_frame_work(_delta: float) -> void:
	check_wait()
	if visible and kind == KIND_PASSWORD and world_wait_words() != _wait_shown:
		refresh()

func world_wait_words() -> String:
	return Contexts.MapContext.wait_words(world_ready, world_progress)

## Gives the button back, with NO_ANSWER_WORDS, once MUME has not answered for WAIT_GIVE_UP_MS.
func check_wait() -> void:
	if waiting and int(clock_ms.call()) - _waiting_since >= WAIT_GIVE_UP_MS:
		waiting = false
		say(NO_ANSWER_WORDS)

const ECHO_ON_WORDS: String = "MUME has not hidden what is typed, so the pass phrase is not asked for here."

## Empties the pass phrase field and its undo history. Not clear(): that keeps the text for Ctrl+Z.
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

## What shows and what can be typed into, from the state.
func refresh() -> void:
	var show: bool = active() and not dismissed and not held
	var asks_name: bool = kind == KIND_NAME
	var asks_password: bool = kind == KIND_PASSWORD
	# One field at a time (FEAT.436): the one MUME asks for, under its label; the name before any prompt.
	name_field.visible = not asks_password
	password_field.visible = asks_password
	hint.visible = asks_password
	hint.text = hint_text()
	field_label.text = password_label(prompt_label.text) if asks_password else "Account or character name"
	# The name the pass phrase is for, above the field (FIX.776 L2).
	if asks_password and not name_field.text.strip_edges().is_empty():
		field_label.text += " for %s" % name_field.text.strip_edges()
	name_field.editable = asks_name and not waiting
	password_field.editable = asks_password and not waiting and not echo
	password_field.placeholder_text = "" if asks_password else "asked for after the name"
	if asks_password and echo and not waiting and notice.text.is_empty():
		notice.text = ECHO_ON_WORDS
	elif notice.text == ECHO_ON_WORDS and not (asks_password and echo):
		notice.text = ""
	notice.visible = not notice.text.is_empty()
	_wait_shown = world_wait_words() if asks_password else ""
	login_button.disabled = waiting or not active() or (asks_password and echo) or not _wait_shown.is_empty()
	login_button.text = "Waiting for MUME…" if waiting else (_wait_shown if not _wait_shown.is_empty() \
		else (LOG_IN_WORD if asks_password else CONTINUE_WORD))
	login_button.tooltip_text = "Waiting for the world and its shaders" if not _wait_shown.is_empty() else ""
	refresh_remember()
	if visible != show:
		visible = show

## The caret goes to the field MUME asks for, unless another field is being typed into: a player answering on
## the command line is left there.
func focus_field() -> void:
	if not visible or not is_inside_tree():
		return
	var field: LineEdit = name_field if kind == KIND_NAME else password_field
	if not field.editable:
		return
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused != null and focused != name_field and focused != password_field \
			and ((focused is LineEdit and (focused as LineEdit).is_editing()) or focused is TextEdit):
		return
	field.grab_focus()
	field.edit()

# Escape, in a field or not, puts the window away at once: Close dialog (TODO 9.7), which the dialog context reads
# ahead of the fields (DialogStack; CommandRunner.join_known() joins this window with dismiss()).
