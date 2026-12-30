class_name LogOffDialog
extends PanelContainer

# Log off (TODO 11.10 and 11.8, docs/current/hud-and-input.md, "Start screen, login and characters"), from Character > Log off…: at an inn, the
# innkeeper's offer first -- the price a day and how long the money lasts, in MUME's words -- and Rent on confirm;
# elsewhere, Disconnect from MUME (MMapper closes the connection to MUME) or Quit and drop equipment, confirmed twice, with
# that warning (players quit when they have nothing left after dying). Each button is named for its outcome (FEAT.436,
# the dialogs review page 3: Rent and log off, Disconnect from MUME, Quit and drop equipment; Exit client in the Game menu).
#
# It only shows and asks; LogOffController (src/runtime/app/log_off_controller.gd) does what is chosen. Small, restrained
# text, no tooltips; Escape is Cancel.

signal rent_pressed
signal drop_pressed
signal quit_confirmed
signal cancelled

const WIDTH: float = 400.0
const QUIT_WARNING: String = "Quitting drops all your equipment where you stand: nothing is kept. Players quit when they have nothing left after dying."
## Quit's button at each of its steps: the choice, the warning's, and the last.
const QUIT_FIRST: String = "Quit and drop equipment…"
const QUIT_SECOND: String = "Quit and drop equipment"
const QUIT_LAST: String = "Quit, leaving everything"
const QUIT_AGAIN: String = "Really quit? Everything you carry and wear stays behind."
## FIX.772 LO1: Disconnect's consequence said plainly -- the character stays in the game, where it can be attacked.
const ELSEWHERE: String = ("No inn here: only renting at an inn keeps your equipment. Disconnect from MUME closes MMapper's connection,"
	+ " but the character stays in the game where it stands, and can still be attacked; Quit and drop equipment leaves the game"
	+ " without your things.")
const STILL_IN_GAME: String = "Your character is still in the game."
const NOT_RENTED_WAYS: String = ("Disconnect from MUME leaves it there, where it can be attacked."
	+ " Quit and drop equipment leaves the game without your things.")
const MAYBE_RENTED_WAYS: String = "If your character is still in the game: " + NOT_RENTED_WAYS

## "asking" (the innkeeper's offer on its way), "offer", "renting", "elsewhere", "quit1", "quit2".
var step: String = ""

var title := HudStyle.label("Log off", HudStyle.WINDOW_SIZE, &"title")
var text := HudStyle.label("", HudStyle.SMALL_SIZE, &"text")
var detail := HudStyle.label("", HudStyle.SMALL_SIZE, &"text_dim")
var rent_button := Button.new()
var drop_button := Button.new()
var quit_button := Button.new()
var cancel_button := Button.new()
var close_button := Button.new()

func _init() -> void:
	name = "LogOffDialog"
	visible = false
	custom_minimum_size.x = WIDTH
	HudStyle.window_ground(self, HudStyle.WINDOW_MARGIN)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	add_child(column)
	column.add_child(HudStyle.window_head(title, cancel, [], close_button))
	for label: Label in [text, detail]:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		column.add_child(label)
	# [Quit and drop equipment…] apart at the left in danger; [Cancel] [Disconnect from MUME] [Rent and log off], Rent the primary (FEAT.239, decided by
	# Fable 2026-11-12).
	# The primary named for its outcome (FEAT.431, the dialogs review page 2).
	HudStyle.window_button(rent_button, "Rent and log off", &"primary", func() -> void: rent_pressed.emit())
	HudStyle.window_button(drop_button, "Disconnect from MUME", &"", func() -> void: drop_pressed.emit())
	HudStyle.window_button(quit_button, QUIT_FIRST, &"danger", press_quit)
	HudStyle.window_button(cancel_button, "Cancel", &"", cancel)
	# Disconnect stands left of Cancel, never where a primary does; Cancel is the default where there is no inn (LO1).
	column.add_child(HudStyle.window_foot([drop_button, cancel_button, rent_button] as Array[Button], [quit_button] as Array[Button]))

## The innkeeper is asked: Rent waits for the answer.
func show_asking() -> void:
	step = "asking"
	text.text = "Asking the innkeeper what a day's rent costs…"
	detail.text = ""
	show_buttons([cancel_button])
	rent_button.disabled = true
	visible = true

## The innkeeper's answer: `price` (MUME's words for a day's rent), `lasts` (MUME's line on how long the money
## lasts), `kept` (what the inn holds back, "" for nothing).
func show_offer(price: String, lasts: String, kept: String = "") -> void:
	step = "offer"
	text.text = price
	detail.text = lasts + ("\nKept back: %s" % kept if not kept.is_empty() else "")
	show_buttons([rent_button, cancel_button])
	rent_button.disabled = false
	visible = true

func show_renting() -> void:
	step = "renting"
	text.text = "Renting…"
	detail.text = ""
	show_buttons([cancel_button])
	visible = true

func show_not_rented(why: String, surely_in_game: bool) -> void:
	show_elsewhere(why, "%s %s" % [STILL_IN_GAME, NOT_RENTED_WAYS] if surely_in_game else MAYBE_RENTED_WAYS)

func show_elsewhere(why: String = "", ways: String = ELSEWHERE) -> void:
	step = "elsewhere"
	text.text = why if not why.is_empty() else ELSEWHERE
	detail.text = ways if not why.is_empty() else ""
	quit_button.text = QUIT_FIRST
	show_buttons([drop_button, quit_button, cancel_button])
	visible = true
	cancel_button.focus_mode = Control.FOCUS_ALL
	if cancel_button.is_inside_tree():
		cancel_button.grab_focus()

## How long after a quit step the quit button does nothing (FIX.776 LO2: the button keeps its place, so a double click
## went through both confirmations), in milliseconds; and the clock it is read on (a test sets its own).
const QUIT_GUARD_MS: int = 400
var clock_ms: Callable = func() -> int: return Time.get_ticks_msec()
var _quit_step_at: int = -QUIT_GUARD_MS

## Quit, asked twice: the warning, then once more. A press within QUIT_GUARD_MS of the last step is ignored, and each
## step gives the keyboard to Cancel.
func press_quit() -> void:
	var now: int = int(clock_ms.call())
	if now - _quit_step_at < QUIT_GUARD_MS:
		return
	_quit_step_at = now
	match step:
		"elsewhere":
			ask_quit()
		"quit1":
			step = "quit2"
			text.text = QUIT_AGAIN
			quit_button.text = QUIT_LAST
			show_buttons([quit_button, cancel_button])
			focus_cancel()
		"quit2":
			step = ""
			visible = false
			quit_confirmed.emit()

func ask_quit() -> void:
	_quit_step_at = int(clock_ms.call())
	step = "quit1"
	text.text = QUIT_WARNING
	text.add_theme_color_override("font_color", HudStyle.ink(null, &"warning"))
	detail.text = ""
	quit_button.text = QUIT_SECOND
	show_buttons([quit_button, cancel_button])
	visible = true
	focus_cancel()

func focus_cancel() -> void:
	cancel_button.focus_mode = Control.FOCUS_ALL
	if cancel_button.is_inside_tree():
		cancel_button.grab_focus()

func show_buttons(shown: Array[Button]) -> void:
	for button: Button in [rent_button, drop_button, quit_button, cancel_button]:
		button.visible = button in shown
	if step != "quit1" and step != "quit2":
		text.add_theme_color_override("font_color", HudStyle.ink(null, &"text"))

func cancel() -> void:
	step = ""
	visible = false
	cancelled.emit()

# Escape is Close dialog (TODO 9.7): DialogStack, joined with cancel() by CommandRunner.join_known().
