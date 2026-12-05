class_name StatsBar
extends HBoxContainer

# The character's fighting figures and settings as the right group of the status line, the one line
# across the very bottom of the screen, flush right at the room panel's right edge (docs/current/hud-and-input.md,
# "Lower right: effects, modes and figures"; the user, 2026-10-02: "OB: XX DB: XX PB: XX mood spellcasting alertness", "All clickable",
# and then "align it to the right as well. Leave space for numbers like, ob can go up to 200+").
# One row, in the user's order, shown whenever a character is in the game:
#
#     OB 60 · DB 42 · PB 55 · Mood normal · Cast normal · Alert normal
#
# It was a three-line block in the band's right corner (TODO 11.7, 8.10). No frame, no pills: words
# parted by a thin "·", and every cell as wide as its longest value, so that a mood that changes moves
# nothing beside it: a figure's cell has room for three digits or a minus and two, its name at the cell's
# left and its number at the cell's right, so the digits do not jump. The names "Mood", "Cast" and
# "Alert" are written (the user: "do write mood, cast, alert, this helps") wherever the whole row, every
# cell at its widest, fits the room the line has free (fit(), measured with the font), and dropped only
# where it does not: three of the cells can read "normal" at once, so the names are worth their room.
#
# Every cell is a click, and only the cells take one:
#   OB, DB, PB   `stat`, to read them again. They come from the last `stat`, `info` or `score` (CharSheet)
#                and from nothing else: MUME says them only in answer. How fresh each is shows only in how
#                strongly it is drawn -- full up to two minutes, fainter up to ten, faint after, and faint
#                at once when in doubt (gear worn or removed, the mood changed since: CharSheet.doubtful());
#                "—" while never said. The client sends no `stat` by itself (mume.org/rules/robots): the
#                click is the player's press, asked of the action model like any other.
#   Mood         one click swaps wimpy and aggressive, two (or a right click) open every mood (ModeBadges).
#   Cast         the spellcasting effort, GMCP Char.Vitals' (CharModes): one click swaps quick and normal,
#                two (or a right click) open every effort. A choice sends `change spellcasting <effort>`.
#   Alert        goes between normal and paranoid (ModeBadges).
# No click changes a cell: the command goes out once, the cell fades and takes no further click until MUME
# answers (the sheet's figures arrive anew, a Char.Vitals carries the key) or AWAIT_SECONDS have passed.
# What a click does is said nowhere on the line: it is each cell's hint, shown while Alt is held (KeyHints).
# The menus open upward. Mouse only. Ride, climb, swim and sneak are the left group's (ModeLetters); the
# wimpy is the line on the player's hit-point bar, dragged there to change it (UnitFrame).

## The group came into view or went out of it: the HUD lays the bottom out again.
signal shown_changed(on: bool)

const AWAIT_SECONDS: float = 5.0
const REFRESH_SECONDS: float = 0.25
## Freshness: drawn fully up to FRESH seconds, fainter up to STALE, faint after.
const FRESH: float = 120.0
const STALE: float = 600.0
## Strong enough to read at a glance over a bright daylight scene, while fresh, aging and old still differ (the user,
## 2026-11-12, FIX.453: "Yes, make them stand out"; were 0.85, 0.6, 0.38).
const ALPHA_FRESH: float = 1.0
const ALPHA_AGING: float = 0.85
const ALPHA_OLD: float = 0.72
## The three figures while they wait for the answer to a click.
const ALPHA_WAITING: float = 0.2
const FIGURES: PackedStringArray = ["ob", "db", "pb"]
## The figures' long names, for their tooltips.
const LONG_NAMES: Dictionary = {"ob": "Offensive bonus", "db": "Defensive bonus", "pb": "Parry bonus"}
## Reserve every three-digit value, signed or unsigned, measured with the actual font.
## Larger live values extend the reserve rather than clipping.
const FIGURE_WIDEST: PackedStringArray = ["—"]
## What a click on a figure sends, the name the action model is asked by, and the wait's key.
const STAT_COMMAND: String = "stat"
const STAT_ACTION: StringName = &"stat"
const STAT: String = "stat"
## What stands before the effort where the names are written, and for a value MUME has not said.
const EFFORT_NAME: String = "Cast "
const UNKNOWN_WORD: String = "—"
## The popup's ids: spellcasting efforts from EFFORT_ID.
const EFFORT_ID: int = 100

var sheet: CharSheet
var vitals: CharVitals
var modes: CharModes
## Sends a command to MUME and says whether it went (the explorer's send_to_mume).
var send: Callable
## Whether a character is in the game now.
var gate: SessionGate
## MMapper's quiet command (QuietRead): `stat` goes through it where MMapper has it, so its answer stays out of the
## Transcript (the stat peek's ask, FEAT.479; as the character sheet's reads); typed otherwise.
var quiet: QuietRead = null
## Whether the figures stand out of the game too (the HUD sets it).
var always_shown: bool = false
## Hidden by View › HUD panels (Hud.set_panels_shown()).
var held_back: bool = false

## Figure -> its cell: a button reading "OB" at its left, with the number at its right (figure_values).
var figure_cells: Dictionary = {}
## Figure -> the label with its number, "60", at the cell's right edge.
var figure_values: Dictionary = {}
## The mood and the alertness, each a cell that sends its own command; the effort stands between them.
var badges := ModeBadges.new()
## The spellcasting effort, "Cast quick"; one click swaps, two open the menu.
var effort := Button.new()
var menu := PopupMenu.new()
## Whether "Mood", "Cast" and "Alert" stand before the values (fit()).
var named: bool = true
## What waits for MUME's answer: key -> {"at": seconds, "serial": the key's serial when sent}.
var pending: Dictionary = {}
var _since: float = 0.0
## The row's width with the names written, every cell at its widest; -1 until measured.
var _named_width: float = -1.0

func _init() -> void:
	name = "StatsBar"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 0)
	for figure: String in FIGURES:
		var cell := Button.new()
		HudStyle.status_cell(cell, figure.to_upper())
		cell.name = figure.to_upper()
		# Faded by its age, not recoloured, while it waits or the pointer is on it: the number beside the name is
		# a label of the same colour.
		HudStyle.follow(cell, [&"font_disabled_color", &"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color"],
			func(c: Control) -> Color: return HudStyle.ink(c, &"text"))
		cell.modulate.a = ALPHA_OLD
		var value := HudStyle.label(UNKNOWN_WORD, HudStyle.SMALL_SIZE, &"text")
		value.mouse_filter = Control.MOUSE_FILTER_IGNORE
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		value.add_theme_constant_override("outline_size", 3)
		value.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.55))
		value.set_anchors_preset(Control.PRESET_FULL_RECT)
		value.offset_right = -HudStyle.STATUS_PAD
		cell.add_child(value)
		figure_values[figure] = value
		cell.pressed.connect(func() -> void: press_figures(cell))
		KeyHints.set_hint(cell, STAT_COMMAND)
		add_child(cell)
		figure_cells[figure] = cell
		add_child(HudStyle.status_dot())
	add_child(badges)
	badges.line()
	# The effort between the mood and the alertness, a cell like them (HUD v1 stands it last: split_modes()).
	HudStyle.status_cell(effort, effort_text())
	effort.name = "Effort"
	# One click swaps quick and normal, two (or a right click) open every effort (the user, 2026-10-01).
	HudStyle.one_or_two_clicks(effort, swap_effort, open_menu)
	badges.place_between(effort)
	menu.name = "StatsMenu"
	menu.add_separator("Spellcasting")
	for index: int in range(CharModes.SPELL_EFFORTS.size()):
		menu.add_item(CharModes.SPELL_EFFORTS[index].capitalize(), EFFORT_ID + index)
	menu.id_pressed.connect(choose)
	add_child(menu)
	measure()
	visible = false

func bind(character_sheet: CharSheet, character_vitals: CharVitals, character_modes: CharModes,
		sender: Callable, session_gate: SessionGate, quiet_read: QuietRead = null) -> void:
	quiet = quiet_read
	sheet = character_sheet
	vitals = character_vitals
	modes = character_modes
	send = sender
	gate = session_gate
	badges.bind(vitals, modes, sheet, send)
	refresh()

# -- The cells' widths -------------------------------------------------------------------------

## Gives the figures and the effort the width of their longest text, measured with the font.
## HUD v1 (docs/specs/hud-v1.md §9, lower right): takes the modes (mood, spellcasting, alertness: `badges`) out of
## this row, with the dot before them, so that the HUD stands them on a row of their own over OB, DB and PB. The
## badges keep their binding and their clicks; this row keeps the figures. Returns the badges.
func split_modes() -> ModeBadges:
	if badges.get_parent() == self:
		var at: int = badges.get_index()
		if at > 0 and get_child(at - 1) is Label:
			var dot: Node = get_child(at - 1)
			remove_child(dot)
			dot.queue_free()
		remove_child(badges)
		# The effort is a cell of the settings' row now: last, after the alertness, and named as that row is.
		badges.place_last(effort)
		if not badges.named_changed.is_connected(on_modes_named):
			badges.named_changed.connect(on_modes_named)
		# HUD v1 round 3 (the user, 2026-10-10): bare words, a click picks from every value, an aggressive one
		# highlighted (ModeBadges.use_bare()); the figures read as the mockup's "OB 60 · DB 42 · PB 55" (compact).
		badges.use_bare()
		effort.set_meta(&"one_click_menu", true)
		use_compact()
		on_modes_named(badges.labelled)
	_named_width = -1.0
	return badges

## The mockup's figures (HUD v1 round 3; the user: "stats panel is not quite as expected"): each cell its name and its
## number side by side, "OB 60", at the body size, parted by "·", right-aligned by the HUD. Each cell keeps the width of
## its widest value (stable widths, spec §9), so a number that changes moves no neighbour. Set by split_modes().
## The user, 2026-10-15: the names stand in a column at each cell's left, every name in a muted hue of its own
## (NAME_HUES), the numbers right-aligned at the cell's right, the last ending where the modes' words below end; a
## number that rises or falls is tinted muted green or red for a moment (TINT_SECONDS). The wimpy is no longer on
## this row: it is the line on the hero's hit-point bar, dragged there to change it (VitalBar, UnitFrame).
var compact: bool = false

## Each figure's name in its own fixed, muted hue: OB a dull rust, DB a slate blue, PB a pale ochre (muted Tolkien
## palette, no bright colours); the palette's tokens (name_hue()).
const NAME_HUES: Dictionary = {
	"ob": &"figure_ob",
	"db": &"figure_db",
	"pb": &"figure_pb",
}
## A number that rose or fell is drawn in these tokens for TINT_SECONDS, fading back to the text colour.
const RISE_TINT: StringName = &"figure_rose"
const FALL_TINT: StringName = &"figure_fell"

## A figure's name hue, from the palette.
static func name_hue(control: Control, figure: String) -> Color:
	return HudStyle.ink(control, NAME_HUES[figure])
const TINT_SECONDS: float = 2.0
## Figure -> {"value": the number last shown (float), "tint": the tint's colour, "at": when it began; -1 for none}.
var _tints: Dictionary = {}
## The room left clear either side of the "·" between two figures.
const PAIR_GAP: float = 8.0
## The figures that have read below zero this session: their cells keep room for the minus sign.
var _negative: Dictionary = {}

func use_compact() -> void:
	compact = true
	for figure: String in FIGURES:
		var cell: Button = figure_cells[figure]
		var value: Label = figure_values[figure]
		value.visible = true
		value.add_theme_font_size_override("font_size", HudStyle.BODY_SIZE)
		HudStyle.shadowed(value)
		HudStyle.glance(value)
		cell.add_theme_font_size_override("font_size", HudStyle.BODY_SIZE)
		cell.alignment = HORIZONTAL_ALIGNMENT_LEFT
		cell.text = figure.to_upper()
		var hue: Color = name_hue(self, figure)
		for which: String in ["font_color", "font_disabled_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
			cell.add_theme_color_override(which, hue)
		_tints[figure] = {"value": NAN, "tint": HudStyle.ink(self, &"text"), "at": -1.0}
	# The "·" between two pairs stands PAIR_GAP clear on each side, more than a name stands from its number, so that
	# "OB 23 · DB 25" reads as pairs (FIX.455, decided by Fable 2026-11-12, user asleep).
	for child: Node in get_children():
		if child is Label:
			var dot := child as Label
			dot.add_theme_font_size_override("font_size", HudStyle.BODY_SIZE)
			dot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			dot.custom_minimum_size.x = ceilf(dot.get_theme_font("font").get_string_size(dot.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
				HudStyle.BODY_SIZE).x) + PAIR_GAP * 2.0
	for cell: Button in [effort, badges.mood, badges.alertness]:
		cell.alignment = HORIZONTAL_ALIGNMENT_RIGHT
		cell.add_theme_font_size_override("font_size", HudStyle.BODY_SIZE)
	for child: Node in badges.get_children():
		if child is Label:
			(child as Label).add_theme_font_size_override("font_size", HudStyle.BODY_SIZE)
	# No dot after PB: the row ends with the last number.
	var last: Node = get_child(get_child_count() - 1)
	if last is Label and last != figure_values["pb"]:
		remove_child(last)
		last.queue_free()
	badges.fit()
	measure()
	refresh()

## A figure's number colour now: the text colour, or the rise/fall tint fading back to it.
func value_colour(figure: String) -> Color:
	var entry: Dictionary = _tints.get(figure, {})
	var at: float = float(entry.get("at", -1.0))
	if at < 0.0:
		return HudStyle.ink(self, &"text")
	var left: float = 1.0 - (now() - at) / TINT_SECONDS
	if left <= 0.0:
		entry["at"] = -1.0
		return HudStyle.ink(self, &"text")
	return HudStyle.ink(self, &"text").lerp(entry["tint"] as Color, clampf(left * 1.5, 0.0, 1.0))

## Notes a figure's number as shown: a rise or a fall from a number shown before starts its tint.
func note_value(figure: String) -> void:
	if not _tints.has(figure):
		return
	var entry: Dictionary = _tints[figure]
	var said: Variant = sheet.value(figure) if sheet != null else null
	if not (said is float or said is int):
		entry["value"] = NAN
		return
	var number: float = float(said)
	var before: float = float(entry["value"])
	if not is_nan(before) and number != before:
		entry["tint"] = HudStyle.ink(self, RISE_TINT if number > before else FALL_TINT)
		entry["at"] = now()
	entry["value"] = number

## Whether any number is tinted now (drawn again every frame until its tint is gone).
func tinting() -> bool:
	for figure: String in _tints:
		if float((_tints[figure] as Dictionary).get("at", -1.0)) >= 0.0:
			return true
	return false

## The settings' row wrote or dropped its names: the effort's cell, one of that row's since split_modes(), does the
## same, measured again.
func on_modes_named(_on: bool) -> void:
	measure()
	refresh()

## Whether the effort's cell writes "Cast": the settings' row's naming once the modes stand apart, else this row's.
func effort_named() -> bool:
	return badges.labelled if badges.get_parent() != self else named

func measure() -> void:
	for figure: String in FIGURES:
		var texts: PackedStringArray = [figure_text(figure)]
		# Three digits always, a minus sign only once one was seen for the figure, kept for the session so the widths
		# never jitter (FIX.455). Each digit: a proportional font need not make 8 the widest.
		var said: Variant = sheet.value(figure) if sheet != null else null
		if (said is float or said is int) and float(said) < 0.0:
			_negative[figure] = true
		for digit: int in range(10):
			var digits: String = str(digit).repeat(3)
			texts.append("%s %s" % [figure.to_upper(), digits])
			if _negative.has(figure):
				texts.append("%s -%s" % [figure.to_upper(), digits])
		for value: String in FIGURE_WIDEST:
			texts.append("%s %s" % [figure.to_upper(), value])
		HudStyle.status_width(figure_cells[figure], texts)
	# On the bare settings' row the effort's cell is as wide as its word, as the mood's is (ModeBadges.fit()).
	if badges.bare:
		effort.custom_minimum_size.x = 0.0
		return
	var efforts: PackedStringArray = [worded(UNKNOWN_WORD)]
	for word: String in CharModes.SPELL_EFFORTS:
		efforts.append(worded(word))
	HudStyle.status_width(effort, efforts)

## Writes the names where the whole row, every cell at its widest, is no wider than `room` (what the line has
## free right of the switches), and the bare values where it is. Decided by the font's measure, once per layout.
func fit(room: float) -> void:
	if _named_width < 0.0:
		set_named(true)
		_named_width = get_combined_minimum_size().x
	set_named(_named_width <= room)

func set_named(on: bool) -> void:
	if on == named:
		return
	named = on
	if badges.get_parent() == self:
		badges.set_named(on)
	measure()
	refresh()

func _notification(what: int) -> void:
	# The font is the theme's: measured again where that changes.
	if what == NOTIFICATION_THEME_CHANGED and not figure_cells.is_empty():
		_named_width = -1.0
		measure()
		# The effort's colour and ground are the palette's (FIX.453).
		if effort != null and effort.has_meta(&"hasty"):
			effort.remove_meta(&"hasty")
		if is_inside_tree():
			refresh()

# -- Sending ---------------------------------------------------------------------------------

## A click on OB, DB or PB: `stat`, sent once, to read all three again. The action model is asked first, as
## for every other press; the three then wait for the sheet's answer.
func press_figures(cell: Button) -> void:
	if waiting(STAT) or not send.is_valid():
		return
	if badges.model != null and not badges.model.press(STAT_ACTION):
		ActionNotice.flash(cell)
		return
	if ask_stat():
		expect(STAT)

## The one sender of `stat` (the figures, `#stat`, the stat peek): quietly, by the player's own press (no Log line, not
## held for the session's gate), where MMapper has the quiet command; typed where it has none.
func ask_stat() -> bool:
	if quiet != null and quiet.quiet >= 1:
		return quiet.ask(STAT_COMMAND, Callable(), "", "", true) != QuietRead.Way.NONE or quiet.waiting_for(STAT_COMMAND)
	return dispatch(STAT_COMMAND)

## `#stat` (a key or a button, FEAT.409): the same as a click on the figures.
func press_stat() -> void:
	press_figures(figure_cells[FIGURES[0]])

## Every effort, in a menu that opens upward from the effort's cell.
func open_menu() -> void:
	var said: String = effort_now()
	for index: int in range(CharModes.SPELL_EFFORTS.size()):
		var at: int = menu.get_item_index(EFFORT_ID + index)
		menu.set_item_disabled(at, CharModes.SPELL_EFFORTS[index] == said or waiting("spell-effort"))
	menu.reset_size()
	var where: Vector2 = effort.get_global_rect().position - Vector2(0.0, menu.get_contents_minimum_size().y + 4.0)
	menu.popup(Rect2i(Vector2i(get_viewport().get_final_transform() * where), Vector2i.ZERO))

## One click on the effort: normal from quick, quick from anything else.
func swap_effort() -> void:
	var said: String = effort_now()
	if not said.is_empty():
		choose_spellcasting("normal" if said == "quick" else "quick")

func choose(id: int) -> void:
	if id >= EFFORT_ID and id < EFFORT_ID + CharModes.SPELL_EFFORTS.size():
		choose_spellcasting(CharModes.SPELL_EFFORTS[id - EFFORT_ID])

func choose_spellcasting(word: String) -> void:
	if waiting("spell-effort") or effort_now() == word:
		return
	if dispatch("change spellcasting " + word):
		expect("spell-effort")

## A step along MUME's spellcasting efforts (`#change cast next|prev`), not wrapping round; nothing while unknown.
func step_spellcasting(step: int) -> void:
	var at: int = CharModes.SPELL_EFFORTS.find(effort_now())
	var to: int = at + step
	if at >= 0 and to >= 0 and to < CharModes.SPELL_EFFORTS.size():
		choose_spellcasting(CharModes.SPELL_EFFORTS[to])

func dispatch(command: String) -> bool:
	if not send.is_valid():
		return false
	var went: Variant = send.call(command)
	return went == null or bool(went)

## How many answers `key` has had: the replies that state the figures for the three of them (`stat`, and
## `info` and `score`, which state them too), else the Char.Vitals that carried the key.
func serial(key: String) -> int:
	if key == STAT:
		return int(sheet.received.get("stat", 0)) + int(sheet.received.get("score", 0)) if sheet != null else 0
	return modes.serial(key) if modes != null else 0

func expect(key: String) -> void:
	pending[key] = {"at": now(), "serial": serial(key)}
	refresh()

func waiting(key: String) -> bool:
	return pending.has(key)

func settle_pending() -> void:
	for key: String in pending.keys():
		var entry: Dictionary = pending[key]
		if serial(key) > int(entry["serial"]) or now() - float(entry["at"]) > AWAIT_SECONDS:
			pending.erase(key)

# -- Showing ---------------------------------------------------------------------------------

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(delta: float) -> void:
	FrameBudget.begin(&"hud.stats_bar")
	process_frame_work(delta)
	FrameBudget.end(&"hud.stats_bar")

func process_frame_work(delta: float) -> void:
	# In the game, or out of it too where the HUD says so (the user, 2026-10-10: "default is as in the game"; the
	# figures then say "—"); never while View › HUD panels hides them (held_back).
	var show: bool = not held_back and (always_shown or (gate != null and gate.playing()))
	if show != visible:
		visible = show
		shown_changed.emit(show)
		if show:
			refresh()
	if not show:
		return
	_since += delta
	if _since >= REFRESH_SECONDS:
		refresh()
	elif compact and tinting():
		for figure: String in FIGURES:
			(figure_values[figure] as Label).add_theme_color_override("font_color", value_colour(figure))

func refresh() -> void:
	measure()
	_since = 0.0
	settle_pending()
	var reading: bool = waiting(STAT)
	for figure: String in FIGURES:
		var cell: Button = figure_cells[figure]
		var value: Label = figure_values[figure]
		var text: String = figure_value(figure)
		if value.text != text:
			value.text = text
		if compact:
			note_value(figure)
			var tint: Color = value_colour(figure)
			if value.get_theme_color("font_color") != tint:
				value.add_theme_color_override("font_color", tint)
		HudStyle.pending(cell, reading)
		cell.disabled = reading
		var tip: String = figure_tooltip(figure)
		if cell.tooltip_text != tip:
			HudStyle.game_info(cell, tip)
		cell.modulate.a = ALPHA_WAITING if reading else figure_alpha(figure_age(figure), sheet != null and sheet.doubtful(figure))
	badges.refresh()
	var words: String = effort_text()
	if effort.text != words:
		effort.text = words
	var colour: Color = HudStyle.ink(self, &"text" if not effort_now().is_empty() else ModeBadges.UNSAID)
	if badges.bare:
		colour = HudStyle.ink(self, ModeBadges.mode_token(effort_now() if not effort_now().is_empty() else "normal"))
	# The bare row (round 3): a hasty effort, quick or fast, is highlighted warm as a bold mood is.
	if badges.bare:
		var hasty: bool = effort_now() in ["quick", "fast"]
		if bool(effort.get_meta(&"hasty", false)) != hasty:
			effort.set_meta(&"hasty", hasty)
			ModeBadges.highlight(effort, HudStyle.ink(self, &"danger"), hasty)
	for which: String in ["font_color", "font_disabled_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		if effort.get_theme_color(which) != colour:
			effort.add_theme_color_override(which, colour)
	HudStyle.pending(effort, waiting("spell-effort"))
	effort.disabled = waiting("spell-effort")
	effort.tooltip_text = "Spellcasting"
	effort.modulate.a = ModeBadges.WAITING_ALPHA if waiting("spell-effort") else 1.0
	# What a click does is the cell's hint; it names the cell where the line does not.
	KeyHints.set_hint(effort, ModeBadges.PICK_EFFORT if badges.bare else ModeBadges.SWAP_HINT if effort_named() else "cast: " + ModeBadges.SWAP_HINT)

## A figure's number as its cell writes it: "60"; "—" while no reply has stated it.
func figure_value(figure: String) -> String:
	var value: Variant = sheet.value(figure) if sheet != null else null
	return str(roundi(float(value))) if value is float or value is int else UNKNOWN_WORD

## A figure's cell as it reads, name and number: "OB 60".
func figure_text(figure: String) -> String:
	return "%s %s" % [figure.to_upper(), figure_value(figure)]

## An effort as the cell writes it: "Cast quick" with the names, "quick" without.
func worded(word: String) -> String:
	return (EFFORT_NAME if effort_named() else "") + word

## "Cast quick": the spellcasting effort as MUME says it, "normal" too; "Cast —" until it has.
func effort_text() -> String:
	var said: String = effort_now()
	return worded(said if not said.is_empty() else "normal" if badges.bare else UNKNOWN_WORD)

## What the group knows, in words: each figure's age and the effort. For a test or a debugger; the line
## itself explains nothing.
func describe() -> String:
	var lines: PackedStringArray = []
	for figure: String in FIGURES:
		var age: float = figure_age(figure)
		lines.append("%s: %s" % [figure.to_upper(), "not said yet (stat)" if age < 0.0 else "from stat/info %s ago" % span(age)])
	var said: String = effort_now()
	lines.append("Spellcasting: %s" % (said if not said.is_empty() else "?"))
	return "\n".join(lines)

## A figure's tooltip (guide 7.2 e): its long name and its age, "Offensive bonus · from stat, 2 min ago".
func figure_tooltip(figure: String) -> String:
	var age: float = figure_age(figure)
	return "%s · %s" % [str(LONG_NAMES.get(figure, figure.to_upper())), "not said yet" if age < 0.0 else "from stat, %s ago" % span(age)]

func effort_now() -> String:
	return modes.word("spell-effort") if modes != null else ""

## The lists `#cycle` steps through that the stats own (FEAT.478 slice 2, KeyCycles): `cast`, applied through
## `#change cast` as a click on the effort is (MUME's `change spellcasting X`), and the mode row's mood and alert; the
## strip beside the row the effort cell stands in.
func own_cycles(cycles: KeyCycles) -> void:
	badges.own_cycles(cycles)
	cycles.own("cast", effort_now, func(word: String) -> String: return "#change cast " + word, badges.row_rect)

## Seconds since the figure's newest report, or -1 while none has stated it.
func figure_age(figure: String) -> float:
	if sheet == null:
		return -1.0
	var best: float = -1.0
	for part: String in sheet.sections:
		if not (sheet.sections[part] as Dictionary).has(figure):
			continue
		var age: float = sheet.age(part)
		if age >= 0.0 and (best < 0.0 or age < best):
			best = age
	return best

## How strongly a figure of `age` seconds is drawn: the only sign of how fresh it is. One in doubt is drawn as
## the oldest at once.
static func figure_alpha(age: float, doubtful: bool = false) -> float:
	if age < 0.0 or doubtful:
		return ALPHA_OLD
	if age <= FRESH:
		return ALPHA_FRESH
	if age <= STALE:
		return ALPHA_AGING
	return ALPHA_OLD

static func span(seconds: float) -> String:
	if seconds < 60.0:
		return "%d s" % int(seconds)
	if seconds < 3600.0:
		return "%d min" % int(seconds / 60.0)
	return "%d h" % int(seconds / 3600.0)

func now() -> float:
	return Time.get_ticks_msec() / 1000.0
