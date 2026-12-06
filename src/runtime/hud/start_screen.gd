class_name StartScreen
extends PanelContainer

# The start window (TODO 11.10, docs/current/hud-and-input.md, "Start screen, login and characters"): the first thing a run
# shows, over the map loading behind it. Two choices, each with its short outcome (FEAT.436, the dialogs review page 3):
# Play online, holding which MMapper, whether it is there, Try again and why a try failed; and Play offline. The default
# (Enter, the primary) is Play online, or Play offline while MMapper is not there, so that the route open stays the one
# at hand. Playing online is the only thing that connects to MMapper, which then connects to MUME; while that goes on
# the window says how far it has come, with Cancel.
#
# It only shows and asks: StartController (src/runtime/app/start_controller.gd) looks for MMapper, connects and decides
# when the window goes. Small, restrained text; no tooltips; Enter is the default choice, nothing else takes a key.
#
# The online part (the user, 2026-12-02: "remove the "A 3d view of the game" piece. Remove the through MMapper and play
# your character. Leave just selection of "mmapper" or "Integrated mmapper core". Like / Proxy: MMapper / Integrated /
# Button Play online / And below the rest"): the Proxy line first, Play online under it, then the status, Try again
# and the notice; Play offline below, as before. No subtitle and no outcome line for Play online.

signal log_in_pressed
signal offline_pressed
signal try_again_pressed
signal cancel_pressed
signal exit_pressed
## The link chosen in the picker (FEAT.415): "websocket" (a separate MMapper) or "embedded" (the built-in core).
signal link_chosen(kind: String)

## The picker's kinds, by item index.
const LINK_KINDS: Array[String] = ["websocket", "embedded"]

## Play offline's outcome, beside its button.
const OFFLINE_OUTCOME: String = "Walk the map with a stored profile. Nothing goes to MUME."

## What the window shows: "choose" (the two buttons) or "connecting" (how far logging in has come, Cancel).
var phase: String = "choose"

var title := HudStyle.text("MUME", HudStyle.HERO_SIZE, &"title")
## Whether MMapper is there, or how far logging in has come.
var status := HudStyle.text("", HudStyle.SMALL_SIZE, &"text_dim")
## Why the window came back (MUME or MMapper gone), or why logging in failed; hidden when there is nothing to say.
var notice := HudStyle.text("", HudStyle.SMALL_SIZE, &"warning")
var log_in_button := Button.new()
var offline_button := Button.new()
var try_again_button := Button.new()
var cancel_button := Button.new()
var exit_button := Button.new()
## Which MMapper to play through (FEAT.415): a separate patched MMapper, or the core built into the game.
var link_picker := OptionButton.new()
## Why the built-in core cannot be chosen here; hidden where it can.
var link_reason := HudStyle.text("", HudStyle.SMALL_SIZE, &"text_dim")
var link_row: HBoxContainer
## The foot: Cancel while connecting.
var choices: HBoxContainer
## The two choices, each a box with its name, its outcome and its button (FEAT.436).
var online_choice := VBoxContainer.new()
var offline_choice := VBoxContainer.new()
## Whether the probe found MMapper missing: Play offline is then the default.
var mmapper_absent: bool = false

func _init() -> void:
	name = "StartScreen"
	visible = false
	HudStyle.window_ground(self, HudStyle.WINDOW_MARGIN)
	# A Compact window (guide 8.2; the Fable review of 2026-12-03, A7): its width by the class, the rules its head's and foot's.
	WindowPlace.fit(self, &"compact")
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", HudStyle.GAP_GROUP)
	add_child(column)
	# A step screen: its dismiss is the word "Cancel" in the foot, no "×" (decided by Fable, 2026-11-12). The one HERO
	# title (docs/current/ui-style.md, "Type").
	column.add_child(HudStyle.window_head(title, Callable()))
	title.add_theme_font_size_override("font_size", HudStyle.HERO_SIZE)
	online_choice.name = "OnlineChoice"
	offline_choice.name = "OfflineChoice"
	for box: VBoxContainer in [online_choice, offline_choice]:
		box.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	column.add_child(online_choice)
	# The two choices are two groups: one rule between them (guide 4.4).
	column.add_child(HudStyle.rule())
	column.add_child(offline_choice)
	HudStyle.window_button(log_in_button, "Play online", &"primary", func() -> void: log_in_pressed.emit())
	HudStyle.window_button(offline_button, "Play offline", &"", func() -> void: offline_pressed.emit())
	offline_choice.add_child(choice_head(offline_button, OFFLINE_OUTCOME))
	link_row = HBoxContainer.new()
	link_row.name = "ProxyRow"
	link_row.add_theme_constant_override("separation", HudStyle.GAP)
	var proxy_words := HudStyle.text("Proxy", HudStyle.SMALL_SIZE, &"text_dim")
	link_row.add_child(proxy_words)
	link_picker.add_item("MMapper")
	link_picker.add_item("Integrated MMapper core")
	link_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	link_picker.item_selected.connect(func(index: int) -> void: link_chosen.emit(LINK_KINDS[index]))
	link_row.add_child(link_picker)
	online_choice.add_child(link_row)
	# Play online under the Proxy line, at the right.
	var play_row := HBoxContainer.new()
	play_row.name = "PlayOnlineRow"
	play_row.alignment = BoxContainer.ALIGNMENT_END
	play_row.add_child(log_in_button)
	online_choice.add_child(play_row)
	link_reason.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	link_reason.visible = false
	online_choice.add_child(link_reason)
	var status_row := HBoxContainer.new()
	status_row.add_theme_constant_override("separation", HudStyle.GAP)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_row.add_child(status)
	HudStyle.window_button(try_again_button, "Try again", &"", func() -> void: try_again_pressed.emit())
	try_again_button.visible = false
	try_again_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	status_row.add_child(try_again_button)
	online_choice.add_child(status_row)
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notice.visible = false
	online_choice.add_child(notice)
	# The default: Enter presses it.
	log_in_button.focus_mode = Control.FOCUS_ALL
	offline_button.focus_mode = Control.FOCUS_ALL
	HudStyle.window_button(cancel_button, "Cancel", &"", func() -> void: cancel_pressed.emit())
	cancel_button.visible = false
	HudStyle.window_button(exit_button, "Exit", &"", func() -> void: exit_pressed.emit())
	exit_button.name = "Exit"
	choices = HudStyle.window_foot([exit_button, cancel_button] as Array[Button])
	column.add_child(choices)

## A choice's head: its outcome in a dim line at the left, its button at the right.
static func choice_head(button: Button, outcome: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", HudStyle.GAP)
	var words := HudStyle.text(outcome, HudStyle.SMALL_SIZE, &"text_dim")
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(words)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(button)
	return row

## The default choice, Enter's and the primary: Play offline while MMapper is not there, else Play online.
func default_button() -> Button:
	return offline_button if mmapper_absent else log_in_button

## Shows the two choices, with `why` (the window came back after a disconnect, a login failed) under the status.
func open(why: String = "") -> void:
	phase = "choose"
	say_notice(why)
	refresh()
	visible = true
	if is_inside_tree():
		default_button().grab_focus()

func close() -> void:
	visible = false

## The connecting phase: `text` says how far it has come; Cancel stands in for the choices.
func show_connecting(text: String) -> void:
	phase = "connecting"
	status.text = text
	HudStyle.tint(status, &"text_dim")
	say_notice("")
	refresh()

## What the probe found, in the choose phase: "probing", "ready" or "absent", in the link status's words
## (LinkStatus.PROBE_WORDS: one reading of the link, FIX.471).
func show_mmapper(state: String) -> void:
	if phase != "choose":
		return
	var said: Array = LinkStatus.PROBE_WORDS.get(state, LinkStatus.PROBE_WORDS["probing"])
	status.text = str(said[0]) + {"absent": " (start it, or play offline)", "core-missing": " (play offline)"}.get(state, "")
	HudStyle.tint(status, StringName(said[1]))
	try_again_button.visible = state == "absent"
	try_again_button.disabled = false
	mmapper_absent = state in ["absent", "core-missing"]
	HudStyle.set_role(log_in_button, &"" if mmapper_absent else &"primary")
	HudStyle.set_role(offline_button, &"primary" if mmapper_absent else &"")
	if visible and is_inside_tree():
		default_button().grab_focus()

## The picker shows `kind` as chosen; the built-in core is disabled, with the reason, where `core_missing` says why.
## The web export has only the separate MMapper: no picker.
func show_link(kind: String, core_missing: String, web: bool = OS.has_feature("web")) -> void:
	link_row.visible = not web
	link_picker.set_item_disabled(1, not core_missing.is_empty())
	link_picker.select(maxi(0, LINK_KINDS.find(kind)))
	link_reason.text = "" if core_missing.is_empty() else "Integrated MMapper core: not available (%s)." % core_missing
	link_reason.visible = not web and not core_missing.is_empty()

func say_notice(text: String) -> void:
	notice.text = text
	notice.visible = not text.is_empty()

func refresh() -> void:
	var choosing: bool = phase == "choose"
	log_in_button.visible = choosing
	offline_button.visible = choosing
	offline_choice.visible = choosing
	cancel_button.visible = not choosing
	exit_button.visible = choosing
	link_picker.disabled = not choosing
	if not choosing:
		try_again_button.visible = false

## Enter is the default choice (default_button()) while the choices stand; nothing else is taken here.
func _unhandled_key_input(event: InputEvent) -> void:
	if not visible:
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.keycode in [KEY_ENTER, KEY_KP_ENTER] and phase == "choose":
		default_button().pressed.emit()
		get_viewport().set_input_as_handled()
