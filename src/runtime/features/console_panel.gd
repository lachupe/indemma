class_name ConsolePanel
extends PanelContainer

# The MUD terminal: a transcript with scrollback, an input line, and tabs along the bottom.
#
# The structured protocol does not replace the terminal. A player must still be able to
# read everything MUME says, including the large majority of output for which no
# structured package exists, so Main shows the stream verbatim rather than a digest of it.
# The other tabs are sorted copies: Comms holds what MUME's markup marks as speech, Combat
# the blows, Group what MUME's GMCP says about the player's group -- who joins and leaves, and
# how each of them is doing -- and Info the client's own notes and MMapper's messages, so a
# tell is not lost in a fight. A tab that gains lines while another is showing is marked until it is read.
# The sorted copies keep MUME's colours, as Main does.
#
# Text selected with the mouse stays selected while output arrives, and in each tab while another
# is read; Ctrl+C copies it. Ctrl+V pastes into the command line from anywhere in the play view.
#
# It is the left-hand part of the window along the bottom, beside the room panel, and fills
# whatever height that window is given: dragging the window's top border makes it taller or
# shorter, and the button in its corner opens it up as far as the minimap, for reading back, and
# closes it again.
#
# Each tab keeps the last HISTORY_LINES lines sent from it, and Up and Down go back through the
# history of the tab being read, so that what was said on Comms is not in the way of the steps and
# blows typed on Main. A line brought back is selected whole: Backspace clears it, Enter sends it
# again, and Left lets go of the selection to change it.
#
# FEAT.57: the gear at the far left of the prompt line opens the Log & Transcript settings (settings_requested; the
# values here, view_settings()); reading back splits the view (split scrollback: the history above, the newest lines
# live below a thin divider), Shift+PageUp / Shift+PageDown and the wheel move it, Escape joins it again.
#
# FEAT.485: every tab's lines are kept in a ConsoleLines (the line store, facts row console.line), each line with its
# arrival time and kind beside it. The labels carry the text only; the time gutter (TimeGutter) at their left draws the
# times of the lines in view while Alt is held (the peek `times`) or always (the setting `always_times`).

signal command_submitted(text: String)
## The transcript was opened up to fill most of the window, or closed back down.
signal expand_toggled(expanded: bool)
## The command line is about to be typed into (Enter, or a command put on it): whoever hides the
## panel shows it first, since a hidden field cannot take the caret.
signal summoned
## A line of this client's own was written (write_notice()).
signal notice_written
## The gear on the prompt line was pressed: whoever has the Log & Transcript settings opens them (FEAT.57).
signal settings_requested
## A Log & Transcript setting changed (set_view_setting()); whoever keeps the settings writes them.
signal settings_changed

## The fewest lines of transcript that stay on screen however short the window along the bottom
## is dragged. The window's height, not this, decides how much of the view the terminal covers.
const VISIBLE_LINES: int = 3
## Transcript lines retained for scrollback, as shipped; the settings' `scrollback_lines` is what holds. Older lines
## are dropped.
const SCROLLBACK_LINES: int = 1000
## Lines each tab keeps for Up and Down. Older ones are dropped.
const HISTORY_LINES: int = 100
## Where a run that keeps state of its own keeps the history between runs.
const HISTORY_FILE: String = "user://command-history.json"
const FONT_SIZE: int = 12
## The transcripts' type, a size under the input's (FEAT.26; the user, 2026-10-13: the log too gets "smaller font,
## resizable, word wrap"); the line you type keeps FONT_SIZE.
const TEXT_SIZE: int = 11
## Split scrollback (FEAT.57): the history's share of the height while the split is open, as shipped.
const SPLIT_SHARE: float = 2.0 / 3.0
## The tabs, in order. Main is the whole stream; the rest are what their names say.
const CHANNELS: PackedStringArray = ["main", "comms", "combat", "group", "info", "log"]
const TITLES: Dictionary[String, String] = {"main": "Main", "comms": "Comms", "combat": "Combat", "group": "Group", "info": "Info", "log": "Log"}

## One tab's label, and what it shows now: the numbers of its first whole line and of the line
## after its last, and the start of the line in progress below them. New output is added to the
## label and old lines taken off its top, because writing the whole scrollback into it again on
## every chunk of output makes it parse and lay out up to a thousand lines each time, which cost
## over 100 ms a chunk once the scrollback was full.
class TabView:
	var label: RichTextLabel
	## False until the tab has been written into the label whole.
	var written: bool = false
	var from: int = 0
	var to: int = 0
	var pending: String = ""
	## How many paragraphs each whole line shown takes in the label, first line first: one, and one
	## more for every newline inside it, which a copy in a sorted tab or a notice can carry.
	var paragraphs: PackedInt32Array = []
	## The sum of `paragraphs`, kept beside it so that a chunk of output does not add up the whole scrollback again:
	## under a flood (FEAT.481) that sum, a thousand lines on every chunk, was most of the chunk's cost.
	var total: int = 0
	## True once lines have been added to or taken from the label since its text was last set. The
	## label's text then no longer says what it shows, and setting the same text again would not
	## bring it back.
	var edited: bool = false

	func _init(shown_in: RichTextLabel = null) -> void:
		if shown_in != null:
			label = shown_in
			return
		label = PassingText.new()
		HeldNodes.own(self)

## The label of the tab being read. Each tab has a label of its own, shown while it is read, so
## that what the player selected in a tab, and how far back it was scrolled, is still there when
## the player comes back to it; this is Main's until another tab is read.
var transcript: RichTextLabel = PassingText.new()
var input := LineEdit.new()
var status := Label.new()
## A second small line in the header, right of the link's: the collector's "collecting: 4 waiting".
var side_status := Label.new()
## Words of somebody else's after the collector's on that line: the capture's "capturing: all".
var side_note: String = ""
var _side_text: String = ""
var tabs := TabBar.new()
## The command row (HUD v1): the prompt's flags, ">", the input.
var input_row := HBoxContainer.new()
var flags_slot := HBoxContainer.new()
var prompt_mark := Label.new()
## The Log & Transcript settings' gear, at the far left of the prompt line (FEAT.57): no key of its own.
var gear := GearButton.new()
## The split scrollback's live part, under a thin divider, while the shown label is read back (FEAT.57).
var live: RichTextLabel = PassingText.new()
var divider := ColorRect.new()
## Whether the split is open; the first line of the shown tab the live part shows (log_entry_at()).
var split: bool = false
## When the split opened, on the dialogs' opening count (DialogStack.next()): Escape closes whichever of the split and
## the open dialogs came last (FIX.240).
var split_opened: int = 0
var _live_first: int = 0

# -- The Log & Transcript settings (FEAT.57; CONTEXT.md "Log & Transcript settings") ---------------------------------
## The lines' type size (TEXT_SIZE as shipped).
var text_size: int = TEXT_SIZE
## The ground's opacity in Log mode and in the reader (HudFade's as shipped).
var log_alpha: float = HudFade.LOG_ALPHA
var reader_alpha: float = HudFade.READER_ALPHA
## Lines each tab keeps (SCROLLBACK_LINES as shipped).
var scrollback_lines: int = SCROLLBACK_LINES
## Whether the times stand at the lines' left always, not only while Alt is held (FEAT.485; Log and Transcript ›
## Always show times, kept as log_view.always_times; off as shipped).
var always_times: bool = false
## The times at the left of the shown label's lines (FEAT.485).
var gutter := TimeGutter.new()
## The history's share while the split is open.
var split_share: float = SPLIT_SHARE
## Whether the player's own commands are echoed in the Log too (off as shipped; the Transcript always has them).
var echo_in_log: bool = false
## () -> float: now, in unix seconds; a test sets another.
var clock: Callable = func() -> float: return Time.get_unix_time_from_system()
## The line in progress's arrival (Main's), from its first text.
var _pending_time: float = 0.0
## The local zone's offset from UTC, in seconds, read once.
var _zone_bias: int = int(Time.get_time_zone_from_system().get("bias", 0)) * 60
const PLACEHOLDER: String = "Enter to type command"
var expand_button := Button.new()
## The tab being shown.
var channel: String = "main"
var expanded: bool = false
var inputs: HudInputs
## The file the history is kept in, or "" to keep it for this run only, as a test run does.
var history_path: String = ""
## Words to complete from, besides the history: the explorer gives who is in the room and the doors.
var completion_words: Callable
## What Escape does first, true when it took the key: the HUD gives Details' dismissal (FIX.149), the game the Input
## contexts (CommandRunner.escape_contexts(), TODO 9.7). No HUD dependency in the session.
var dismiss_foreground: Callable = Callable()
var _completing: bool = false
var _completed_text: String = ""
var _completed_caret: int = 0
var _completion_start: int = 0
var _completion_tail: String = ""
var _completion_fits: PackedStringArray = []
var _completion_at: int = -1

## Main's colours, which carry on from one chunk of output to the next.
var _ansi := AnsiText.new()
## The sorted tabs' colours, by the same conversion as Main's. Each of their lines is a whole
## element of MUME's markup, and starts again without colour: one left open at the end of a tell
## must not run on into the next line of the tab, which is someone else's.
var _sorted_ansi := AnsiText.new()
## Every tab's lines, each with its arrival and kind (ConsoleLines; facts row console.line): Main's from the start, the
## sorted tabs' once the panel is ready. A line is numbered from its tab's start: `dropped` fell off the top.
var _store: Dictionary[String, ConsoleLines] = {"main": ConsoleLines.new()}
## Main's lines, kept as they were: read them through all_lines().
var _main: ConsoleLines = _store["main"]
func all_lines() -> PackedStringArray: return _main.lines
## The line currently being written. Terminal output does not arrive in whole lines: a
## prompt in particular ends without a newline, and is shown here until more text arrives.
var _pending: String = ""
## The last chunk of MUME's ended its line at a go-ahead (write()), and nothing has been written since.
var _ended_at_ga: bool = false
var _unread: Dictionary[String, bool] = {}
## Each tab's label and what it shows.
var _views: Dictionary[String, TabView] = {}
## The lines sent from each tab, oldest first.
var _history: Dictionary[String, PackedStringArray] = {}
## Where Up and Down have got to: the tab whose history is being gone through, the line brought
## back, where the history's size stands for the line being typed, and that line as it was typed.
var _recall_tab: String = ""
var _recall_at: int = 0
var _typed: String = ""

func _init() -> void:
	HeldNodes.own(self)
	for tab: String in CHANNELS:
		_views[tab] = TabView.new(transcript) if tab == channel else TabView.new()
	# The glow of a highlighted line (FEAT.43), before any line is written: on every label a highlighted line reaches,
	# each tab's and the split's live part (FIX.700: without it the label showed the raw [hlpulse ...] tags).
	for tab: String in CHANNELS:
		_views[tab].label.install_effect(HighlightPulse.new())
	live.install_effect(HighlightPulse.new())
	inputs = HudInputs.on(self, &"features.console_panel", sync_bars)
	inputs.follow(func() -> Object: return transcript.get_v_scroll_bar() if is_instance_valid(transcript) else null,
		["changed", "value_changed"])
	inputs.fact(func() -> Variant: return [visible, expanded, split, channel])

func _ready() -> void:
	var monospace: Font = HudStyle.monospace()
	# In Log mode the lines stand on the HUD's corner ground behind them (HudCorners), opened up (the reader) on a dense
	# one (ground_style()); the command row darker under a thin line (input_style()).
	ground_style()

	# The ground, its margins and the containers take no pointer: a press beside or under the lines (PassingText) goes
	# on to the world behind, the camera's and the picks' (the user, 2026-10-16). The lines, the scroll bar while it is
	# needed and the command line keep theirs.
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 3)
	add_child(column)

	var header := HBoxContainer.new()
	column.add_child(header)
	status.text = "MMapper: disconnected"
	status.add_theme_font_size_override("font_size", HudStyle.TINY_SIZE)
	HudStyle.tint(status, &"text_dim")
	status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status.clip_text = true
	header.add_child(status)
	side_status.add_theme_font_size_override("font_size", HudStyle.TINY_SIZE)
	HudStyle.tint(side_status, &"text_dim")
	# The collector's and the capture's words are a developer's (Hud: shown with the Developer menu only).
	side_status.visible = false
	header.add_child(side_status)
	expand_button.flat = true
	expand_button.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	expand_button.pressed.connect(func() -> void: set_expanded(not expanded))
	HudStyle.keep_keys_away(expand_button)
	header.add_child(expand_button)
	update_expand_button()
	# HUD v1 round 3 (the user, 2026-10-10: "Remove 'collecting' from the log window, and remove the expand button
	# there"): the header line is not drawn. The link's words moved to the upper right corner (LinkStatus), the
	# collector's and the capture's stay in `side_status` for whoever reads them, the expand button stands in the hidden
	# header, so it is never seen: opening up is Ctrl+T (and F2) only.
	header.visible = false

	# FEAT.437 slice 6: the reading bar over the lines, only while the transcript is opened up or read back (the three
	# lines of play keep no header): which tab, how far behind the newest line the reading stands, Return to live.
	reading_bar.name = "ReadingBar"
	reading_bar.add_theme_constant_override("separation", 8)
	reading_bar.visible = false
	reading_title.name = "ReadingTitle"
	reading_title.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.tint(reading_title, &"title")
	reading_bar.add_child(reading_title)
	reading_state.name = "ReadingState"
	reading_state.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	reading_state.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	HudStyle.tint(reading_state, &"text_dim")
	reading_bar.add_child(reading_state)
	return_live.name = "ReturnToLive"
	HudStyle.window_button(return_live, "Return to live", &"primary", func() -> void: return_to_live())
	reading_bar.add_child(return_live)
	column.add_child(reading_bar)

	# The lines and, at their left, the scroll bar (HUD v1 round 4; the user, 2026-10-11: "put the scroll bar on the
	# left side of the room info and log windows"): each label's own bar on the right is kept but drawn as nothing and
	# takes no room or pointer; left_bar mirrors the shown label's bar and moves it (sync_left_bar()).
	var body := HBoxContainer.new()
	body.name = "LogBody"
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_theme_constant_override("separation", 2)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(body)
	left_bar.name = "LeftScroll"
	left_bar.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_bar.custom_minimum_size.x = LEFT_BAR_WIDTH
	HudStyle.keep_keys_away(left_bar)
	left_bar.value_changed.connect(on_left_bar)
	# The palette's metal: a thin grabber on nothing, as the room list's mark.
	var track := StyleBoxEmpty.new()
	var grab := StyleBoxFlat.new()
	grab.bg_color = Color(HudStyle.ink(null, &"outline"), 0.7)
	grab.set_corner_radius_all(2)
	var grab_lit: StyleBoxFlat = grab.duplicate()
	grab_lit.bg_color = HudStyle.ink(null, &"accent")
	for pair: Array in [["scroll", track], ["scroll_focus", track], ["grabber", grab], ["grabber_highlight", grab_lit], ["grabber_pressed", grab_lit]]:
		left_bar.add_theme_stylebox_override(pair[0], pair[1])
	body.add_child(left_bar)
	# The times, between the scroll bar and the lines (FEAT.485): 0 wide and hidden until Alt or the setting asks.
	body.add_child(gutter)
	gutter.clock_text = clock_text
	gutter.times = paragraph_times
	# The shown label over the split's live part (FEAT.57): the divider and the live part show while the split is open.
	var stack := VBoxContainer.new()
	stack.name = "LogStack"
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_theme_constant_override("separation", 2)
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(stack)
	var all_labels: Array[RichTextLabel] = []
	for tab: String in CHANNELS:
		all_labels.append(_views[tab].label)
	all_labels.append(live)
	for at: int in all_labels.size():
		var label: RichTextLabel = all_labels[at]
		label.name = "Transcript" + TITLES[CHANNELS[at]] if at < CHANNELS.size() else "TranscriptLive"
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hide_own_bar(label)
		label.bbcode_enabled = true
		label.scroll_active = true
		label.scroll_following = true
		label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM # the lines stand on the command row (HudCorners.log_lines())
		label.selection_enabled = true
		label.focus_mode = Control.FOCUS_NONE
		label.add_theme_font_override("normal_font", monospace)
		label.add_theme_font_override("bold_font", HudStyle.monospace(true))
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		HudStyle.shadowed(label)
		label.size_flags_vertical = Control.SIZE_EXPAND_FILL
		label.visible = label == transcript
		label.gui_input.connect(on_label_input.bind(label))
		if label == live:
			divider.name = "SplitDivider"
			divider.color = Color(HudStyle.ink(null, &"outline"), 0.55)
			divider.custom_minimum_size.y = 1.0
			divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
			divider.visible = false
			stack.add_child(divider)
		stack.add_child(label)
		gutter.watch(label)
	apply_text_size()

	input.placeholder_text = PLACEHOLDER
	input.add_theme_font_override("font", monospace)
	input.add_theme_font_size_override("font_size", FONT_SIZE)
	input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	input_style()
	# A MUD is typed into continuously. Left to itself the field leaves edit mode on Enter
	# while keeping focus -- a state in which it takes no keys at all -- so every keystroke
	# after a command would fall through to the movement and view hotkeys.
	input.keep_editing_on_text_submit = true
	input.text_submitted.connect(submit)
	input.gui_input.connect(edit_shortcut)
	# The command row: the prompt's flags (set_prompt_flags(), the HUD's ModeLetters) and ">" at the input's left.
	input_row.name = "CommandRow"
	input_row.add_theme_constant_override("separation", 4)
	prompt_mark.text = ">"
	prompt_mark.add_theme_font_override("font", monospace)
	prompt_mark.add_theme_font_size_override("font_size", FONT_SIZE)
	HudStyle.tint(prompt_mark, &"text_dim")
	prompt_mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# The settings' gear first, small and muted (FEAT.57, decision 1); a click only, no key.
	gear.name = "SettingsGear"
	HudStyle.keep_keys_away(gear)
	gear.pressed.connect(func() -> void: settings_requested.emit())
	input_row.add_child(gear)
	input_row.add_child(flags_slot)
	input_row.add_child(prompt_mark)
	input_row.add_child(input)
	column.add_child(input_row)

	for name_of: String in CHANNELS:
		tabs.add_tab(TITLES[name_of])
		if name_of != "main":
			_store[name_of] = ConsoleLines.new()
	tabs.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	tabs.clip_tabs = false
	HudStyle.keep_keys_away(tabs)
	tabs.tab_changed.connect(func(index: int) -> void: show_channel(CHANNELS[index]))
	# No tab strip and nothing under the input (HUD v1, §7): the channels are kept, with their lines and their
	# histories, for the reader and for later search; the strip itself is hidden.
	tabs.visible = false
	column.add_child(tabs)

## The ground: in Log mode the HUD's corner ground behind the written lines (HudCorners, at log_alpha), dense while
## opened up to read (HUD v1 §7, "Full transcript can have a substantially darker reading surface").
func ground_style() -> void:
	if expanded:
		add_theme_stylebox_override("panel", HudStyle.panel(&"surface_dense", 8.0, false, reader_alpha))
	else:
		add_theme_stylebox_override("panel", HudStyle.margins(8.0))

## The input darker than the log over it, a thin line along its top (HUD v1, §7). The box follows a palette change:
## on the input's theme_changed its colours are written again where they differ (as HudStyle.window_ground()).
func input_style() -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(HudStyle.ink(input, &"surface_dense"), 0.62)
	box.border_color = Color(HudStyle.ink(input, &"outline"), 0.6)
	HudStyle.on_theme(input, func() -> void:
		var ground := Color(HudStyle.ink(input, &"surface_dense"), 0.62)
		var edge := Color(HudStyle.ink(input, &"outline"), 0.6)
		if box.bg_color != ground:
			box.bg_color = ground
		if box.border_color != edge:
			box.border_color = edge)
	box.border_width_top = 1
	box.content_margin_left = 4.0
	box.content_margin_right = 4.0
	box.content_margin_top = 3.0
	box.content_margin_bottom = 3.0
	for which: String in ["normal", "focus", "read_only"]:
		input.add_theme_stylebox_override(which, box)

## Puts the prompt's flags (the HUD's ModeLetters: R C W S H) at the input's left, as the prompt shows them.
func set_prompt_flags(flags: Control) -> void:
	if flags.get_parent() != null:
		flags.get_parent().remove_child(flags)
	for old: Node in flags_slot.get_children():
		flags_slot.remove_child(old)
	flags_slot.add_child(flags)

func line_height() -> int:
	var font: Font = transcript.get_theme_font("normal_font")
	var size: int = transcript.get_theme_font_size("normal_font_size")
	return int(font.get_height(size)) + 2

func submit(text: String) -> void:
	# A pass phrase (the field is secret while MUME has echo off) is wiped with the field's undo history, which
	# clear() keeps: Ctrl+Z would bring it back, readable once MUME echoes again.
	if input.secret:
		input.text = ""
	else:
		input.clear()
	remember(text)
	# An empty line is meaningful to a MUD: it repeats the prompt.
	command_submitted.emit(text)

## True while the command line holds text not yet sent: the player is in the middle of a command (FIX.43: the
## collector's looks wait for it).
func has_unsent_text() -> bool:
	return not input.text.strip_edges().is_empty()

## True while the player is typing, so that movement and view keys stay out of the way.
## Edit mode, not focus: a focused field that has left edit mode takes no keys.
func is_typing() -> bool:
	return input.is_editing()

func focus_input() -> void:
	# edit() rather than grab_focus(): grabbing is a no-op on a field that already has focus,
	# so it cannot bring back a field that has only left edit mode.
	summoned.emit()
	input.edit()

## Puts a command on the line, ready to be sent with Enter or changed first.
func propose(text: String) -> void:
	input.text = text
	focus_input()
	input.caret_column = text.length()

## MMapper's terminal shortcuts, as its own client has them: Ctrl+U clears the line, Ctrl+W
## deletes the word before the caret and Ctrl+H is Backspace. Up and Down go through the tab's
## history, where the field alone would take them for Home and End. Claimed on the field's own
## gui_input signal, which the engine emits ahead of the field's built-in handling.
func edit_shortcut(event: InputEvent) -> void:
	if not event is InputEventKey or not event.is_pressed() or not input.is_editing():
		return
	var key: InputEventKey = event
	if key.alt_pressed or key.meta_pressed or key.shift_pressed:
		return
	if not key.ctrl_pressed:
		match key.keycode:
			KEY_UP:
				recall(-1)
			KEY_DOWN:
				recall(1)
			KEY_LEFT:
				if not release_recalled():
					return
			_:
				return
		input.accept_event()
		return
	match key.keycode:
		KEY_U:
			input.clear()
		KEY_W:
			delete_word_before_caret()
		KEY_H:
			backspace()
		_:
			return
	input.accept_event()

func backspace() -> void:
	if input.has_selection():
		input.delete_text(input.get_selection_from_column(), input.get_selection_to_column())
	elif input.caret_column > 0:
		input.delete_text(input.caret_column - 1, input.caret_column)

## Removes the word before the caret together with the blanks after it, whitespace-delimited.
func delete_word_before_caret() -> void:
	# A line brought back from the history is selected, and the engine's delete_text() leaves a
	# selection standing over text that is no longer there.
	input.deselect()
	var end: int = input.caret_column
	var start: int = end
	while start > 0 and input.text[start - 1] in [" ", "\t"]:
		start -= 1
	while start > 0 and not input.text[start - 1] in [" ", "\t"]:
		start -= 1
	if start < end:
		input.delete_text(start, end)

## Tab in the command line: completes the word before the caret, from the words `completion_words`
## gives (who is in the room, the doors: the explorer's) and then the words typed before on this tab,
## newest first. Tab again steps to the next word that fits, and back to what was typed after the last.
## False, and nothing changed, with no word to complete or nothing that fits.
func complete() -> bool:
	var text: String = input.text
	var caret: int = input.caret_column
	# Going on from the last completion, or starting one at the caret.
	if not (_completing and text == _completed_text and caret == _completed_caret):
		var start: int = caret
		while start > 0 and not text[start - 1] in [" ", "\t"]:
			start -= 1
		var prefix: String = text.substr(start, caret - start)
		if prefix.is_empty() or input.secret:
			_completing = false
			return false
		_completion_start = start
		_completion_tail = text.substr(caret)
		_completion_fits = fitting(prefix)
		_completion_fits.append(prefix)
		_completion_at = -1
		if _completion_fits.size() == 1:
			_completing = false
			return false
	_completion_at = (_completion_at + 1) % _completion_fits.size()
	var word: String = _completion_fits[_completion_at]
	input.text = text.substr(0, _completion_start) + word + _completion_tail
	input.caret_column = _completion_start + word.length()
	_completing = true
	_completed_text = input.text
	_completed_caret = input.caret_column
	return true

## The words that begin with `prefix`, whatever the case, each once: the explorer's first, then the
## history's, newest first.
func fitting(prefix: String) -> PackedStringArray:
	var found: PackedStringArray = []
	var wanted: String = prefix.to_lower()
	var words: PackedStringArray = completion_words.call() if completion_words.is_valid() else PackedStringArray()
	var lines: PackedStringArray = history_of(history_tab())
	for at: int in range(lines.size() - 1, -1, -1):
		words.append_array(lines[at].split(" ", false))
	for word: String in words:
		if word.length() > prefix.length() and word.to_lower().begins_with(wanted) and word not in found:
			found.append(word)
	return found

## Keeps a line sent from the tab being read as the newest of its history, and ends any going back
## through it. Not an empty line, nor a repeat of the newest, nor a password: while MUME has echo
## off the field hides what is typed, and its history must not show it again.
func remember(text: String) -> void:
	_recall_tab = ""
	if text.strip_edges().is_empty() or input.secret:
		return
	var lines: PackedStringArray = history_of(history_tab())
	if not lines.is_empty() and lines[-1] == text:
		return
	lines.append(text)
	_history[history_tab()] = lines.slice(maxi(0, lines.size() - HISTORY_LINES))
	save_history()

## Up (-1) and Down (1): the line one further back in the history of the tab being read, or one
## nearer the line being typed, which comes back as it was typed. A line from the history is put
## there selected whole, so that Backspace clears it, Enter sends it again and Left keeps it to be
## changed. Once changed it is the line being typed, and Up starts again from the newest.
func recall(step: int) -> void:
	# Not while a pass phrase is typed: what is in the field would be kept as the line being typed.
	if input.secret:
		return
	var lines: PackedStringArray = history_of(history_tab())
	if not recalling():
		_recall_tab = history_tab()
		_recall_at = lines.size()
		_typed = input.text
	var at: int = clampi(_recall_at + step, 0, lines.size())
	if at == _recall_at:
		return
	_recall_at = at
	var text: String = lines[at] if at < lines.size() else _typed
	input.text = text
	input.caret_column = text.length()
	if at < lines.size():
		input.select_all()

## True while the field holds a line brought back from the history of the tab being read, unchanged.
func recalling() -> bool:
	var lines: PackedStringArray = history_of(history_tab())
	return _recall_tab == history_tab() and _recall_at < lines.size() and input.text == lines[_recall_at]

## Left on a line brought back and still selected whole lets go of the selection, leaving the
## caret at the end of the line to change it there. Anywhere else Left moves as it always does,
## which on a selected line is to the start of the selection.
func release_recalled() -> bool:
	if not recalling() or not line_selected():
		return false
	input.deselect()
	input.caret_column = input.text.length()
	return true

## True while the whole line is selected, as a line brought back from the history is.
func line_selected() -> bool:
	return input.has_selection() and input.get_selection_from_column() == 0 \
		and input.get_selection_to_column() == input.text.length()

## The lines sent from a tab, oldest first: what Up and Down go back through there.
func history_of(tab: String) -> PackedStringArray:
	return _history.get(tab, PackedStringArray())

## Takes up the history kept in `path`, and keeps it there from now on. A file that is missing or
## cannot be read leaves the history empty.
func load_history(path: String) -> void:
	history_path = path
	_history.clear()
	_recall_tab = ""
	# A history still waiting for the writer is written before it is read.
	IoQueue.settle()
	var data: Variant = JsonFile.read_if_exists(path)
	var kept: Variant = (data as Dictionary).get("tabs") if data is Dictionary else null
	if not kept is Dictionary:
		return
	for tab: String in CHANNELS:
		var saved: Variant = (kept as Dictionary).get(tab)
		if not saved is Array:
			continue
		var lines := PackedStringArray()
		for line: Variant in saved:
			if line is String and not str(line).strip_edges().is_empty():
				lines.append(line)
		_history[tab] = lines.slice(maxi(0, lines.size() - HISTORY_LINES))

## Writes the history to its file, whole or not at all: by the writer (IoQueue.replace()), off the main thread, the
## writes of a batch's lines sent made one.
func save_history() -> void:
	if history_path.is_empty():
		return
	var kept: Dictionary = {}
	for tab: String in _history:
		kept[tab] = Array(_history[tab])
	IoQueue.replace(history_path, JsonFile.text({"schema": 1, "tabs": kept}, JsonFile.Style.TAB))

## Writes a chunk of terminal output to Main, continuing the line in progress. A chunk that ends at a go-ahead (a
## prompt, MUME's pager) ends its line there (FIX.215), so the next text starts a line of its own whether or not the
## newline MMapper inserts after a prompt arrives (MMapper's PromptNewlines); when it does arrive, it is that same
## line end and is not written as a blank line. A twiddler (a go-ahead chunk ending in a backspace) ends no line.
func write(text: String, go_ahead: bool = false) -> void:
	var body: String = text.replace("\r", "")
	if _ended_at_ga and not body.is_empty():
		_ended_at_ga = false
		if body.begins_with("\n"):
			body = body.substr(1)
	# Split on newlines before converting, so that each stored line carries balanced
	# BBCode. AnsiText keeps its colour state across calls, so a colour opened on one line
	# and closed on a later one still renders correctly.
	var parts: PackedStringArray = body.split("\n", true)
	for index: int in parts.size():
		if _pending.is_empty():
			_pending_time = now()
		_pending += _ansi.to_bbcode(parts[index])
		if index < parts.size() - 1:
			commit_line()
	if go_ahead and not _pending.is_empty() and not body.ends_with(char(8)):
		commit_line()
		_ended_at_ga = true
	# Once a chunk, not once a line: each trim copies the scrollback (FEAT.485 keeps the flood's cost where it was).
	_main.trim(scrollback_lines)
	if channel == "main":
		render()

## Writes a line produced by this client rather than by the game: to Main, where it belongs in
## the conversation, and to Info, where the client's own notes are kept together.
func write_notice(text: String, color: String = "") -> void:
	_ended_at_ga = false
	if not _pending.is_empty():
		commit_line()
	var line: String = "[color=%s]%s[/color]" % [color if not color.is_empty() else HudStyle.markup_colour(&"text_dim"), AnsiText.escape(text)]
	_main.add(line, now(), "notice")
	_main.trim(scrollback_lines)
	append_to("info", line, -1.0, "notice")
	if channel == "main":
		render()
	notice_written.emit()

## A text MUME sent to its viewer (ViewedTexts.viewed: `view <n>` at a board, `help -v`, a book, a mail; FIX.847), written
## into Main whole, in the order it came: a header line with its `title`, then every line of `text` as Main shows MUME's
## own (its colours, read afresh so none leaks into the stream around it), blank lines kept, nothing cut but the last
## line end. Main's scrollback trims it as it trims any line. In the Log a short line of the client's own says it came,
## as the compact view may be showing the Log rather than Main.
func write_viewed(title: String, text: String) -> void:
	_ended_at_ga = false
	if not _pending.is_empty():
		commit_line()
	var time: float = now()
	_main.add("── %s ──" % AnsiText.escape(title), time, "viewed")
	var colours := AnsiText.new()
	var body: String = text.replace("\r", "")
	while body.ends_with("\n"):
		body = body.left(-1)
	for line: String in body.split("\n", true):
		_main.add(colours.to_bbcode(line), time, "viewed")
	_main.trim(scrollback_lines)
	if channel == "main":
		render()
	var note: String = "· viewed: %s (whole in the Transcript)" % title
	write_log_note(note, "", {"plain": note, "text": note, "local": true, "route": "log", "source": "viewer", "tags": ["client"]})

## A Client command's reply (#alias, #bind, #help ...: CommandEngine.said): written as write_notice() writes it, and
## in the Log as a line of the client's own, so a player reading the Log sees it too; marked `local`, it opens no rule.
func write_reply(text: String, color: String = "") -> void:
	write_notice(text, color)
	write_log_note(text, color, {"plain": text, "text": text, "local": true, "route": "log", "source": "client command",
		"tags": ["client"]})

## Echoes a command the player sent. Main, and the Log while echo_in_log says so (FEAT.57: off as shipped; kept in the
## Log's lines either way, so that switching it on shows the earlier ones too): it is the player's half of the
## conversation, not one of the client's own notes, so Info is not marked for every command.
func echo(text: String, color: String = "") -> void:
	_ended_at_ga = false
	if not _pending.is_empty():
		commit_line()
	var line: String = "[color=%s]%s[/color]" % [color if not color.is_empty() else HudStyle.markup_colour(&"text_dim"), AnsiText.escape(text)]
	_main.add(line, now(), "echo")
	_main.trim(scrollback_lines)
	if channel == "main":
		render()
	write_log(line, {"plain": text, "text": text, "local": true, "route": "log", "source": "echo", "tags": [ECHO_TAG]})

## Writes one whole line to one of the sorted tabs, in MUME's colours as Main shows them: the text
## of an element of MUME's markup, which keeps the escape sequences that stood inside it. `color`
## is the colour of whatever MUME left uncoloured.
## The seam for the feed the compact Log takes its lines from (TODO 9.7b, ImportantLog.line_added): `feed`'s
## `signal_name` delivers one line -- its text first, a colour second where it gives one; or an ImportantLog entry, a
## Dictionary whose `text` (MUME's ANSI) is written and which is kept beside its line (log_entry_at()) for the rule
## editor -- and each goes to `tab` as write_to() writes it. Nothing filters here; whoever owns the feed decides what
## it delivers. A feed set on the "log" tab is what the compact view shows while use_log() says so.
func set_source(feed: Object, signal_name: StringName = &"line_added", tab: String = "main") -> void:
	if feed == null or not feed.has_signal(signal_name):
		return
	feed.connect(signal_name, func(text: Variant, color: Variant = "") -> void:
		if text is Dictionary:
			add_log_entry(tab, text as Dictionary)
		else:
			write_to(tab, str(text), str(color) if color is String else ""))

# -- The prioritised Log (TODO 9.7b, HUD v1 round 3 point 16) ---------------------------------------------------------
#
# While MMapper ranks the lines (ImportantLog.available(), Session.State `log` >= 1) the compact view is the "log" tab:
# the ranked lines set_source() brought, MMapper.Log.Line, in MUME's colours. Opened up (Ctrl+T) the reader shows the
# full transcript ("main"), as spec §7 has it ("selects the complete retained output"); with no Log (no session) the compact view keeps the full stream too, so nothing is lost. A right click on a Log line of MUME's opens
# its short menu (log_menu, which the session hands to LogMenu: the Gag editor, the Highlight editor and MMapper's rule
# editor for that line; FEAT.57). The command line's history is Main's whichever is shown.

## A right click on a Log line of MUME's: its ImportantLog entry, and the screen point.
signal log_menu(entry: Dictionary, at: Vector2)

## Whether the compact view is the Log (use_log()).
var log_wanted: bool = false
## The entries of the "log" tab's lines, in their order, as long as its scrollback.
var log_entries: Array[Dictionary] = []

## The tab whose history the command line uses: Main's, also while the Log is shown.
func history_tab() -> String:
	return "main" if channel == "log" else channel

## Says whether the Log is there to show (ImportantLog.available()); the view follows (show_wanted()).
func use_log(on: bool) -> void:
	log_wanted = on
	show_wanted()

## The tab the compact view or the reader should show now: the Log while it is wanted and the view is compact, Main
## otherwise; a sorted tab chosen by hand is left alone.
func show_wanted() -> void:
	if channel != "main" and channel != "log":
		return
	var wanted: String = "log" if log_wanted and not expanded else "main"
	if channel != wanted:
		show_channel(wanted)

func add_log_entry(tab: String, entry: Dictionary) -> void:
	if not _store.has(tab):
		return
	var text: String = str(entry.get("text", entry.get("plain", "")))
	var style: Dictionary = entry.get("highlight", {})
	if tab == "log":
		write_log(highlighted_line(text, style) if not style.is_empty() else sorted_line(text), entry)
	elif style.is_empty():
		write_to(tab, text)
	else:
		write_highlighted(tab, text, style)

## Writes one line of the client's own in the Log tab, in `color` (AutoCommands: "· examining the hardened ranger
## (auto: collector)", FIX.213). It stands among the ranked lines with `entry` as its own, {} or one marked `local`
## (AutoCommands.entry(): tagged "auto" for the filter, FEAT.36), so a right click on it opens no rule.
func write_log_note(text: String, color: String = "", entry: Dictionary = {}) -> void:
	write_log(sorted_line(text, color if not color.is_empty() else HudStyle.markup_colour(&"text_dim")), entry)

# -- The (auto) lines' filter (FEAT.36) -------------------------------------------------------------------------------
#
# The Log tab can leave out the lines of the client's own commands (AutoCommands), all of them or one source's. Only the
# Log tab's showing: AutoCommands still counts and writes them, Main never had them, and the collector's reply-swallowing
# (FIX.213) is AutoCommands' and untouched. Every Log line is kept in `_log_all`, shown or not, as long as the
# scrollback, so a line hidden and switched back on is there again in its place (refilter_log()).

## The filter changed (set_auto_shown()); whoever keeps the settings writes them.
signal auto_filter_changed
## Every line of the Log tab, shown or left out, in order: {line: the label's BBCode, entry}.
var _log_all: Array[Dictionary] = []
## Whether every (auto) line is left out of the Log tab.
var auto_hidden: bool = false
## The sources (AutoCommands.SOURCE_*) whose lines are left out, besides auto_hidden.
var auto_hidden_sources: Dictionary[String, bool] = {}

## The tag of the player's own commands echoed in the Log (echo()).
const ECHO_TAG: String = "echo"

## Whether the Log tab leaves out the line of `entry`: the player's own command while echo_in_log is off; an (auto)
## line (tagged AutoCommands.TAG) while all are hidden or its source is.
func log_hides(entry: Dictionary) -> bool:
	if ECHO_TAG in entry.get("tags", []):
		return not echo_in_log
	if not AutoCommands.TAG in entry.get("tags", []):
		return false
	return auto_hidden or bool(auto_hidden_sources.get(str(entry.get("source", "")), false))

## Whether `source`'s (auto) lines are shown; "" for the switch of them all.
func auto_shown(source: String = "") -> bool:
	return not auto_hidden if source.is_empty() else not bool(auto_hidden_sources.get(source, false))

## Shows or leaves out `source`'s (auto) lines in the Log tab, "" for all of them; the lines written meanwhile come back.
func set_auto_shown(source: String, shown: bool) -> void:
	if auto_shown(source) == shown:
		return
	if source.is_empty():
		auto_hidden = not shown
	elif shown:
		auto_hidden_sources.erase(source)
	else:
		auto_hidden_sources[source] = true
	refilter_log()
	auto_filter_changed.emit()

## The filter as the settings file keeps it: {all: bool (shown), hidden: [source, ...]}.
func auto_filter_settings() -> Dictionary:
	var hidden: Array[String] = []
	for source: String in auto_hidden_sources:
		hidden.append(source)
	hidden.sort()
	return {"all": not auto_hidden, "hidden": hidden}

## Takes the filter from the settings file (auto_filter_settings()); a missing key shows them all.
func restore_auto_filter(settings: Variant) -> void:
	var kept: Dictionary = settings if settings is Dictionary else {}
	auto_hidden = not bool(kept.get("all", true))
	auto_hidden_sources.clear()
	var hidden: Variant = kept.get("hidden", [])
	if hidden is Array:
		for source: Variant in hidden:
			auto_hidden_sources[str(source)] = true
	refilter_log()

## Writes `line` (BBCode, "" for none) to the Log tab with `entry`, or keeps it only, while the filter leaves it out.
func write_log(line: String, entry: Dictionary) -> void:
	if line.is_empty() or not _store.has("log"):
		return
	# The time it came (ImportantLog's `received`), or now for a line of the client's own.
	var time: float = float(entry.get("received", now()))
	_log_all.append({"line": line, "entry": entry, "time": time})
	if _log_all.size() > scrollback_lines:
		_log_all = _log_all.slice(_log_all.size() - scrollback_lines)
	if log_hides(entry):
		return
	append_to("log", line, time, str(entry.get("source", "")))
	log_entries.append(entry)
	var kept: int = lines_of("log").size()
	if log_entries.size() > kept:
		log_entries = log_entries.slice(log_entries.size() - kept)

## The Log tab again from every line kept, as the filter says now; its label is written whole.
func refilter_log() -> void:
	if not _store.has("log"):
		return
	var lines := PackedStringArray()
	var times := PackedFloat64Array()
	var kinds := PackedStringArray()
	log_entries.clear()
	for kept: Dictionary in _log_all:
		if not log_hides(kept["entry"]):
			lines.append(str(kept["line"]))
			times.append(float(kept.get("time", 0.0)))
			kinds.append(str((kept["entry"] as Dictionary).get("source", "")))
			log_entries.append(kept["entry"])
	_store["log"].replace(lines, times, kinds)
	_views["log"].written = false
	if channel == "log":
		render()

## The Log entry under a point of the Log's label (its own coordinates), or {} where there is none; `on` the split's
## live part, a point of it.
func log_entry_at(point: Vector2, on: RichTextLabel = null) -> Dictionary:
	var view: TabView = _views["log"]
	var label: RichTextLabel = on if on != null else view.label
	var y: float = point.y + float(label.get_v_scroll_bar().value)
	var paragraph: int = -1
	for at: int in range(label.get_paragraph_count()):
		if float(label.get_paragraph_offset(at)) <= y:
			paragraph = at
		else:
			break
	if paragraph < 0:
		return {}
	# Paragraphs to lines: a line with newlines inside takes several (TabView.paragraphs; the live part's from its first).
	var lines: int = lines_of("log").size()
	var counts: PackedInt32Array = view.paragraphs
	var first: int = 0
	if label == live:
		first = _live_first
		counts = PackedInt32Array()
		for index: int in range(first, lines):
			counts.append(lines_of("log")[index].count("\n") + 1)
	var line: int = 0
	var counted: int = 0
	for index: int in range(counts.size()):
		counted += counts[index]
		if counted > paragraph:
			line = index
			break
		line = index + 1
	line += first
	if line < 0 or line >= lines or log_entries.is_empty():
		return {}
	var at_entry: int = line - (lines - log_entries.size())
	return log_entries[at_entry] if at_entry >= 0 and at_entry < log_entries.size() else {}

## The mouse on a shown label (the tab's or the split's live part): a right click on a Log line of MUME's asks for the
## line's short menu (log_menu: Gag, Highlight, Rank), and on any other line is left alone. Past the text nothing
## reaches here (PassingText): it goes on to the world. The wheel is read ahead of this (wheel()).
func on_label_input(event: InputEvent, label: RichTextLabel) -> void:
	var press := event as InputEventMouseButton
	if press == null or not press.pressed:
		return
	if press.button_index != MOUSE_BUTTON_RIGHT or channel != "log":
		return
	var entry: Dictionary = log_entry_at(press.position, label)
	if entry.is_empty() or bool(entry.get("local", false)):
		return
	log_menu.emit(entry, press.global_position)
	label.accept_event()

## Writes one whole line to a sorted tab as write_to() does, drawn with a Highlight's style (HighlightStyle, FEAT.43).
func write_highlighted(tab: String, text: String, style: Dictionary) -> void:
	if not _store.has(tab):
		return
	var line: String = highlighted_line(text, style)
	if tab == "log":
		write_log(line, {})
	elif not line.is_empty():
		append_to(tab, line)

func write_to(tab: String, text: String, color: String = "") -> void:
	if not _store.has(tab):
		return
	var line: String = sorted_line(text, color)
	if tab == "log":
		write_log(line, {})
	elif not line.is_empty():
		append_to(tab, line)

## A sorted tab's line as its label shows it, in `color` where one is given; "" for a line with nothing in it.
func sorted_line(text: String, color: String = "") -> String:
	var trimmed: String = AnsiText.trim(text.replace("\r", ""))
	if trimmed.is_empty():
		return ""
	_sorted_ansi.reset()
	var line: String = _sorted_ansi.to_bbcode(trimmed)
	return "[color=%s]%s[/color]" % [color, line] if not color.is_empty() else line

## A line drawn with a Highlight's style, as the label shows it; "" for a line with nothing in it.
func highlighted_line(text: String, style: Dictionary) -> String:
	if AnsiText.trim(text.replace("\r", "")).is_empty():
		return ""
	return HighlightStyle.bbcode(text, style, Time.get_ticks_msec())

## Keeps one whole line in a sorted tab or the Log, with its arrival (now where none is given) and kind, and shows it.
func append_to(tab: String, line: String, time: float = -1.0, kind: String = "mud") -> void:
	var store: ConsoleLines = _store[tab]
	store.add(line, time if time >= 0.0 else now(), kind)
	store.trim(scrollback_lines)
	if channel == tab:
		render()
	else:
		mark_unread(tab, true)

## Main's line in progress, ended: kept with its arrival. The caller trims Main to the scrollback.
func commit_line() -> void:
	_main.add(_pending, _pending_time if _pending_time > 0.0 else now(), "mud")
	_pending = ""
	_pending_time = 0.0

## Now, in unix seconds (`clock`).
func now() -> float:
	return float(clock.call())

## The arrival times of a tab's lines, beside lines_of(); 0 for a line whose time is not known.
func times_of(tab: String) -> PackedFloat64Array:
	return _store[tab].times if _store.has(tab) else PackedFloat64Array()

## A tab's line store (ConsoleLines), null for a tab not ready.
func store_of(tab: String) -> ConsoleLines:
	return _store.get(tab)

## HH:MM:SS of a unix time, in the local zone: the one way a line's time is written (the gutter's).
func clock_text(time: float) -> String:
	return Time.get_time_string_from_unix_time(int(time) + _zone_bias)

## The line in progress (Main's) as shown.
func shown_pending() -> String:
	return _pending if channel == "main" else ""

# -- The times at the lines' left (FEAT.485) ---------------------------------------------------------------------------

## The peek `times` (Alt held; TimeGutter.peek()): the times blend in, and out again on release.
func peek_times(on: bool) -> void:
	gutter.peeked = on
	gutter.update_shown()

## Whether the times stand at the lines' left now (or are blending in).
func times_shown() -> bool:
	return gutter.wanted()

## The arrival of each of `count` paragraphs of `label` from `first` (TimeGutter's `times`): a line's time on its first
## paragraph, 0 on the others of a line with newlines inside, and on a line no longer kept (one kept in the label above
## the scrollback while a selection holds it).
func paragraph_times(label: RichTextLabel, first: int, count: int) -> PackedFloat64Array:
	var out := PackedFloat64Array()
	out.resize(maxi(count, 0))
	if count <= 0:
		return out
	var store: ConsoleLines = _store.get(channel)
	if store == null:
		return out
	# The label's first line by the tab's numbering, and the paragraphs of each line from there.
	var number: int
	var counts: PackedInt32Array
	var single: bool
	if label == live:
		number = store.dropped + _live_first
		single = false
		counts = PackedInt32Array()
		for index: int in range(_live_first, store.size()):
			counts.append(store.lines[index].count("\n") + 1)
	else:
		var view: TabView = _views[channel]
		if label != view.label:
			return out
		number = view.from
		counts = view.paragraphs
		single = view.total == view.paragraphs.size()
	var lines: int = counts.size()
	if single:
		for at: int in count:
			var line: int = first + at
			out[at] = store.time_of(number + line) if line < lines else (_pending_time if line == lines else 0.0)
		return out
	var paragraph: int = 0
	var line: int = 0
	while line < lines and paragraph + counts[line] <= first:
		paragraph += counts[line]
		line += 1
	while line < lines and paragraph < first + count:
		if paragraph >= first:
			out[paragraph - first] = store.time_of(number + line)
		paragraph += counts[line]
		line += 1
	if line == lines and paragraph >= first and paragraph < first + count:
		out[paragraph - first] = _pending_time
	return out

## Shows the tab being read as it is now: by adding to what its label already shows where it can,
## and otherwise by writing the whole tab into it again.
func render() -> void:
	var view: TabView = _views[channel]
	if not render_new(view):
		render_all(view)

## Writes the whole of the tab being read into its label. A selection in it is lost.
func render_all(view: TabView) -> void:
	var lines: PackedStringArray = lines_of(channel)
	var body: String = "\n".join(lines)
	var pending: String = shown_pending()
	if not pending.is_empty():
		body += ("\n" if not body.is_empty() else "") + pending
	if view.edited:
		view.label.text = ""
	view.label.text = body
	view.edited = false
	view.written = true
	view.from = _store[channel].dropped
	view.to = view.from + lines.size()
	view.pending = pending
	view.paragraphs.clear()
	view.total = 0
	for line: String in lines:
		view.paragraphs.append(line.count("\n") + 1)
		view.total += view.paragraphs[-1]
	refresh_live()
	gutter.redraw()

## Adds the lines that are new since the tab's label was last brought up to date, continuing the
## line that was in progress, and takes those that fell off the scrollback off its top. Each stored
## line carries balanced markup, so it is a paragraph of its own that can be dropped without
## touching the others. Returns false, having changed nothing, where the label has not been written
## yet or no longer matches what it is known to show, and the whole tab has to be written again.
##
## Output arriving keeps a selection: it is only added below. Taking lines off the top would end
## it, as the label lets go of a selection whenever a paragraph is removed, and it has no way to
## select text again from code. So while something is selected the old lines stay in the label,
## above the scrollback, and go once it is let go of -- or once they are a whole scrollback's worth,
## which a player selecting for that long no longer has in view.
func render_new(view: TabView) -> bool:
	var label: RichTextLabel = view.label
	var lines: PackedStringArray = lines_of(channel)
	var first: int = _store[channel].dropped
	var last: int = first + lines.size()
	var pending: String = shown_pending()
	var shown: int = view.to - view.from
	var drop: int = first - view.from
	var add: int = last - view.to
	var open: bool = not view.pending.is_empty()
	var keep: bool = drop < scrollback_lines and label.get_selection_from() >= 0
	# Nothing to add to, or a burst that is cheaper to write whole: both go the long way. Not with
	# a selection to keep, which writing it whole would end.
	if not view.written or shown <= 0 or shown != view.paragraphs.size() or drop < 0 or add < 0 \
			or drop >= shown or (not keep and drop + add > scrollback_lines / 2):
		return false
	var paragraphs: int = view.total + (1 if open else 0)
	var dropped_paragraphs: int = 0
	for index: int in drop:
		dropped_paragraphs += view.paragraphs[index]
	# A line with a newline inside it spans paragraphs, and its markup with them, so it cannot be
	# taken off the top one paragraph at a time.
	if label.get_paragraph_count() != paragraphs or (not keep and dropped_paragraphs != drop):
		return false
	# The line in progress only ever grows until it is committed, so whatever continues it must
	# begin with what is already shown of it.
	if open:
		var continued: String = lines[view.to - first] if add > 0 else pending
		if not continued.begins_with(view.pending):
			return false
	var text: String = ""
	for index: int in range(view.to - first, lines.size()):
		var line: String = lines[index]
		if open:
			text += line.substr(view.pending.length())
			open = false
		else:
			text += "\n" + line
		view.paragraphs.append(lines[index].count("\n") + 1)
		view.total += view.paragraphs[-1]
	if not pending.is_empty():
		text += pending.substr(view.pending.length()) if open else "\n" + pending
	if not text.is_empty():
		label.append_text(text)
		view.edited = true
	if drop > 0 and not keep:
		label.deselect()
		for _index: int in dropped_paragraphs:
			label.remove_paragraph(0, true)
		view.paragraphs = view.paragraphs.slice(drop)
		view.total -= dropped_paragraphs
		view.from = first
		view.edited = true
	view.to = last
	view.pending = pending
	refresh_live()
	gutter.redraw()
	return true

func show_channel(tab: String) -> void:
	if not tab in CHANNELS:
		return
	channel = tab
	if tabs.current_tab != CHANNELS.find(tab):
		tabs.current_tab = CHANNELS.find(tab)
	mark_unread(tab, false)
	# The tab's own label, as it was left: what was selected there and how far back it was read.
	transcript.visible = false
	transcript = _views[tab].label
	transcript.visible = true
	# The split is the shown label's: open where it was left read back.
	set_split(not transcript.scroll_following)
	render()

func mark_unread(tab: String, unread: bool) -> void:
	if bool(_unread.get(tab, false)) == unread:
		return
	_unread[tab] = unread
	tabs.set_tab_title(CHANNELS.find(tab), TITLES[tab] + (" •" if unread else ""))

## The lines a tab holds, for whoever wants to read them back.
func lines_of(tab: String) -> PackedStringArray:
	return _store[tab].lines if _store.has(tab) else PackedStringArray()

func set_expanded(on: bool) -> void:
	if expanded == on:
		return
	expanded = on
	ground_style()
	update_expand_button()
	show_wanted()
	expand_toggled.emit(expanded)

func update_expand_button() -> void:
	expand_button.text = "↧" if expanded else "↥"
	expand_button.tooltip_text = ("Back down to the height it had [F2]" if expanded
		else "Open the transcript up to read more [F2]")

func set_link_state(text: String) -> void:
	status.text = "MMapper: " + text

func set_side_status(text: String) -> void:
	_side_text = text
	side_status.text = text if side_note.is_empty() else side_note if text.is_empty() else "%s · %s" % [text, side_note]

func set_side_note(text: String) -> void:
	side_note = text
	set_side_status(_side_text)

## Hides what is typed while MUME has echo off (a pass phrase). When MUME echoes again, whatever was still in
## the field goes, with the field's undo history: shown again, it would be readable.
func set_secret(on: bool) -> void:
	if input.secret and not on:
		input.text = ""
	input.secret = on

## Reflects whether MMapper will accept input from this client. The field stays usable when
## read-only so that a typed line still produces an explanation rather than silence.
## `why` names the reason when no other client owns the session (FIX.353: after a rent the link is down, no observer's seat).
func set_read_only(read_only: bool, why: String = "") -> void:
	input.placeholder_text = (why if not why.is_empty() else "Observing — another client owns the session") if read_only else PLACEHOLDER

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		wheel(event as InputEventMouseButton)
		return
	# Claimed here rather than in _unhandled_key_input so that scrollback works while the
	# input line has focus, which is where the player's hands will normally be.
	if not event is InputEventKey or not event.is_pressed():
		return
	var key: InputEventKey = event
	# Escape is read here first, being this node's _input: the HUD's dismissal (in the game, the Input contexts of
	# TODO 9.7: Close dialog, then Leave field) takes it; a held repeat does nothing, so that one press does one thing.
	if key.keycode == KEY_ESCAPE and not key.ctrl_pressed:
		# With no game to ask (dismiss_foreground unset or taking nothing), Escape closes the split (FEAT.57); in the game
		# CommandRunner.escape_contexts() puts it after Close dialog and before Leave field.
		if key.echo or (dismiss_foreground.is_valid() and dismiss_foreground.call()) or close_split():
			get_viewport().set_input_as_handled()
			return
	if is_visible_in_tree() and (key.ctrl_pressed or key.meta_pressed) and not key.alt_pressed:
		if key.keycode == KEY_C and copy_selection():
			get_viewport().set_input_as_handled()
			return
		if key.keycode == KEY_V and paste_anywhere():
			get_viewport().set_input_as_handled()
			return

	# Escape is the deliberate way out of the input line, so that the movement and view hotkeys can be reached without
	# clicking away from it: Leave field, the text context's Escape (TODO 9.7, InputController._input()).

	if not key.shift_pressed:
		return
	var lines: int = 0
	match key.keycode:
		KEY_PAGEUP:
			lines = -page_lines()
		KEY_PAGEDOWN:
			lines = page_lines()
		_:
			return
	scroll_by(lines)
	get_viewport().set_input_as_handled()

## Ctrl+C: what is selected in the transcript goes to the clipboard, unless the command line has a
## selection of its own, which the field copies itself. False where there was nothing to copy, and
## the key is left to whoever else wants it.
func copy_selection() -> bool:
	if input.has_selection():
		return false
	var selected: String = transcript.get_selected_text()
	if selected.is_empty():
		return false
	if has_clipboard():
		DisplayServer.clipboard_set(selected)
	return true

## Ctrl+V anywhere in the play view pastes into the command line, which it first brings back into
## edit mode, as Enter does. The field pastes by itself while it is being typed into, and so does
## any other field that has the keys -- the search field, the editor's, the profile screen's --
## so those are left alone. Taken ahead of the map, where it is no hotkey anyway.
func paste_anywhere() -> bool:
	if input.is_editing():
		return false
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused != null and focused != input and (focused is LineEdit or focused is TextEdit):
		return false
	focus_input()
	if has_clipboard():
		input.menu_option(LineEdit.MENU_PASTE)
	return true

## False where the display has no clipboard, as a headless run has not, and asking it would only
## print an error.
static func has_clipboard() -> bool:
	return DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD)

## The wheel over the lines of a Log or Transcript that can scroll scrolls it, past a short line's end too and at its
## end, where no notch goes on to the camera (FIX.23); reading back opens the split, reaching the end closes it
## (scroll_by()). One that cannot scroll leaves the wheel to the world. Not where another window is over the lines.
func wheel(press: InputEventMouseButton) -> void:
	if not press.pressed or not press.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] or not is_visible_in_tree():
		return
	var lines: Control = transcript.get_parent() as Control
	var point: Vector2 = get_canvas_transform().affine_inverse() * press.position
	if lines == null or not lines.get_global_rect().has_point(point):
		return
	var over: Control = get_viewport().gui_get_hovered_control()
	if over != null and not is_ancestor_of(over):
		return
	var bar: VScrollBar = transcript.get_v_scroll_bar()
	if bar.max_value - bar.min_value <= bar.page + 0.5 and not split:
		return
	var factor: float = press.factor if press.factor > 0.0 else 1.0
	scroll_by(maxi(1, int(roundf(3.0 * factor))) * (-1 if press.button_index == MOUSE_BUTTON_WHEEL_UP else 1))
	get_viewport().set_input_as_handled()

## How far Shift+PageUp / Shift+PageDown moves, in lines: what the transcript shows at its present
## height, less a line of overlap.
func page_lines() -> int:
	return maxi(1, int(transcript.size.y / float(line_height())) - 1)

## The scroll bar at the log's left (round 4), its width, and whether it is being moved from the label.
var left_bar := VScrollBar.new()
const LEFT_BAR_WIDTH: float = 6.0
var _syncing: bool = false

## A label's own scroll bar, on its right, drawn as nothing and taking no room or pointer.
static func hide_own_bar(label: RichTextLabel) -> void:
	var bar: VScrollBar = label.get_v_scroll_bar()
	for style: StringName in [&"scroll", &"scroll_focus", &"grabber", &"grabber_highlight", &"grabber_pressed"]:
		bar.add_theme_stylebox_override(style, StyleBoxEmpty.new())
	bar.modulate.a = 0.0
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE

## The reading bar (FEAT.437 slice 6) and its words.
var reading_bar := HBoxContainer.new()
var reading_title := Label.new()
var reading_state := Label.new()
var return_live := Button.new()

## How many lines the reading stands behind the newest one: 0 at the end. Counted in line heights, so a long line
## wrapped in two counts as two.
func lines_behind() -> int:
	var bar: VScrollBar = transcript.get_v_scroll_bar()
	return maxi(0, ceili((bar.max_value - bar.page - bar.value - 1.0) / float(line_height())))

## Shown while opened up or read back: the tab's name, "Live" or how far behind, and Return to live while behind.
func update_reading_bar() -> void:
	var behind: int = 0 if at_end() else lines_behind()
	reading_bar.visible = expanded or split
	if not reading_bar.visible:
		return
	reading_title.text = "Transcript · %s" % TITLES.get(channel, "Main")
	reading_state.text = ("Live" if behind == 0
		else "%d line%s behind" % [behind, "" if behind == 1 else "s"])
	return_live.visible = behind > 0 or split

## Back to the newest line and following, the split joined (as Escape's close_split(), also with no split open).
func return_to_live() -> void:
	if not close_split():
		transcript.scroll_following = true
		var bar: VScrollBar = transcript.get_v_scroll_bar()
		bar.value = bar.max_value
	update_reading_bar()

## The left bar follows the shown label's: its range, its page, where it stands; hidden while all fits.
func sync_left_bar() -> void:
	var bar: VScrollBar = transcript.get_v_scroll_bar()
	_syncing = true
	left_bar.max_value = bar.max_value
	left_bar.min_value = bar.min_value
	left_bar.page = bar.page
	left_bar.value = bar.value
	_syncing = false
	var needed: bool = bar.max_value - bar.min_value > bar.page + 0.5
	left_bar.modulate.a = 1.0 if needed else 0.0
	left_bar.mouse_filter = Control.MOUSE_FILTER_STOP if needed else Control.MOUSE_FILTER_IGNORE

func on_left_bar(value: float) -> void:
	if _syncing:
		return
	var bar: VScrollBar = transcript.get_v_scroll_bar()
	bar.value = value
	follow_if_at_end()

func sync_bars() -> void:
	if is_instance_valid(transcript) and visible:
		sync_left_bar()
		update_reading_bar()

## Moves the shown tab `lines` lines back (negative) or on. Reading back opens the split; reaching the end closes it.
func scroll_by(lines: int) -> void:
	var bar: VScrollBar = transcript.get_v_scroll_bar()
	var target: float = bar.value + float(lines) * float(line_height())
	bar.value = clampf(target, bar.min_value, maxf(bar.max_value - bar.page, bar.min_value))
	follow_if_at_end()

## Whether the shown label stands at its newest line.
func at_end() -> bool:
	var bar: VScrollBar = transcript.get_v_scroll_bar()
	return bar.value >= bar.max_value - bar.page - 1.0

## Resumes following only once the view is back at the newest output, so that reading back is not interrupted by
## incoming text; the split follows (FEAT.57).
func follow_if_at_end() -> void:
	var end: bool = at_end()
	transcript.scroll_following = end
	set_split(not end)

# -- Split scrollback (FEAT.57, decision 7; CONTEXT.md "Split scrollback") -------------------------------------------
#
# Reading back splits the view: the shown label keeps the history being read, in the upper split_share of the height,
# and under a thin divider the live part shows the newest lines of the same tab as they come. Reaching the end, or
# Escape (close_split()), joins them again. The live part is one label for every tab, written from the shown tab's
# last lines whenever it changes (refresh_live()).

## Opens or closes the split, the shown label following again once it closes.
func set_split(on: bool) -> void:
	transcript.size_flags_stretch_ratio = split_share if on else 1.0
	live.size_flags_stretch_ratio = 1.0 - split_share
	if split == on:
		return
	split = on
	divider.visible = on
	live.visible = on
	if on:
		split_opened = DialogStack.next()
		refresh_live()
	else:
		live.text = ""

## Escape's part (FEAT.57, decision 8): closes the split and jumps back to the newest line. False with no split open.
func close_split() -> bool:
	if not split:
		return false
	transcript.scroll_following = true
	var bar: VScrollBar = transcript.get_v_scroll_bar()
	bar.value = bar.max_value
	set_split(false)
	return true

## The live part again from the shown tab's newest lines: as many as it has rows for, and a few more.
func refresh_live() -> void:
	if not split:
		return
	var lines: PackedStringArray = lines_of(channel)
	var wanted: int = clampi(int(live.size.y / float(line_height())) + 2, VISIBLE_LINES, 80)
	_live_first = maxi(0, lines.size() - wanted)
	var shown := PackedStringArray()
	for index: int in range(_live_first, lines.size()):
		shown.append(lines[index])
	var pending: String = shown_pending()
	if not pending.is_empty():
		shown.append(pending)
	live.text = "\n".join(shown)
	live.scroll_following = true
	gutter.redraw()

# -- Setting the Log & Transcript settings (FEAT.57) -----------------------------------------------------------------
#
# Each applies at once and says so (settings_changed); the dialog (LogSettingsDialog) and the View menu's shortcuts set
# them here, and the user settings keep them in the Log's section (settings(): "log_view" and "log_auto"; Settings).

const TEXT_SIZES: PackedInt32Array = [9, 10, 11, 12, 13, 14, 16]
const SCROLLBACKS: PackedInt32Array = [500, 1000, 2000, 5000, 10000]

## The Log's section of the user settings (Settings, section "log"): the (auto) lines' filter and the view settings.
func settings() -> Dictionary:
	return {"log_auto": auto_filter_settings(), "log_view": view_settings()}

## Takes the section back; a missing key gives what ships.
func restore_settings(kept: Dictionary) -> void:
	restore_auto_filter(kept.get("log_auto", {}))
	restore_view_settings(kept.get("log_view", {}))

## The view settings as the user settings keep them ("log_view").
func view_settings() -> Dictionary:
	return {"text_size": text_size, "log_ground": log_alpha, "reader_alpha": reader_alpha, "scrollback": scrollback_lines,
		"always_times": always_times, "split_share": split_share, "echo_in_log": echo_in_log}

## Takes the view settings back (view_settings()); a missing or unreadable key keeps what ships.
func restore_view_settings(settings: Variant) -> void:
	var kept: Dictionary = settings if settings is Dictionary else {}
	text_size = clampi(int(kept.get("text_size", TEXT_SIZE)), TEXT_SIZES[0], TEXT_SIZES[-1])
	# A new key since FEAT.266: the 0.30 saved before was the old default, not a choice (decided by Fable, 2026-11-12).
	log_alpha = clampf(float(kept.get("log_ground", HudFade.LOG_ALPHA)), 0.0, 1.0)
	reader_alpha = clampf(float(kept.get("reader_alpha", HudFade.READER_ALPHA)), 0.0, 1.0)
	scrollback_lines = clampi(int(kept.get("scrollback", SCROLLBACK_LINES)), SCROLLBACKS[0], SCROLLBACKS[-1])
	# FEAT.485: `timestamps` (FEAT.57) is the same choice under its old name, read once: the next save writes always_times.
	always_times = bool(kept.get("always_times", kept.get("timestamps", false)))
	gutter.always = always_times
	gutter.update_shown()
	split_share = clampf(float(kept.get("split_share", SPLIT_SHARE)), 0.25, 0.85)
	echo_in_log = bool(kept.get("echo_in_log", false))
	apply_text_size()
	ground_style()
	trim_all()
	refilter_log()
	rewrite_all()

## Sets one setting by its view_settings() key, applies it and says so.
func set_view_setting(key: String, value: Variant) -> void:
	var kept: Dictionary = view_settings()
	if not kept.has(key) or kept[key] == value:
		return
	kept[key] = value
	restore_view_settings(kept)
	set_split(split)
	settings_changed.emit()

## The lines' type size on every label, and the fewest lines kept on screen with it.
func apply_text_size() -> void:
	var labels: Array[RichTextLabel] = [live]
	for tab: String in _views:
		labels.append(_views[tab].label)
	for label: RichTextLabel in labels:
		label.add_theme_font_size_override("normal_font_size", text_size)
		label.add_theme_font_size_override("bold_font_size", text_size)
		var font: Font = label.get_theme_font("normal_font")
		label.custom_minimum_size.y = (int(font.get_height(text_size)) + 2) * VISIBLE_LINES

## Every tab cut to the scrollback's length.
func trim_all() -> void:
	for tab: String in _store:
		_store[tab].trim(scrollback_lines)
	if _log_all.size() > scrollback_lines:
		_log_all = _log_all.slice(_log_all.size() - scrollback_lines)

## Every tab's label written whole again when next shown, the shown one now.
func rewrite_all() -> void:
	for tab: String in _views:
		_views[tab].written = false
	if is_inside_tree() or not _views.is_empty():
		render()
