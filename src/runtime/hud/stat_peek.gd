class_name StatPeek
extends VBoxContainer

# The stat peek (FEAT.479; the user, 2026-12-03: "we need a button to press (stat button), which sends stat command,
# receives, parses and then converts the right lower corner panel into almost mume output text panel / it prints the
# stat output, but augments it with our icons for the effects on the left side of each effect"). Peeks' row `stat`:
# Keypad Enter held (also while typing) or the figures (OB · DB · PB) held is the press; the release ends it, though it
# stays at least MIN_SHOW ("at least X seconds (i think 3 is good)"), and at most TIMEOUT_SHOW while still held or
# never let go (a typed `#peek stat`).
#
# On the press `stat` is asked once, through the figures' one sender (StatsBar.press_stat(): quietly where MMapper has
# the quiet command, so the answer stays out of the Transcript, as the character sheet's own reads). The lower right
# (StatusCorner, which hosts this panel in its region) then shows MUME's stat text instead of its rows, like the room
# panel's MUME-like flow: each line of the reply as MUME wrote it, in the transcript's monospace, an effect's line with
# the effects column's icon at its left (EffectsStrip.icon_cell()). The text is the character sheet's: MMapper reads
# the reply into MMapper.Char.Stat (`text`, `affects`), CharSheet keeps it; nothing here parses MUME. An answer younger
# than FRESH_SECONDS is shown at the press, and the new one replaces it when it comes.

## Emitted when the panel shows or goes: the corner swaps its rows for it.
signal shown_changed(on: bool)

const MIN_SHOW: float = 3.0
## How long it stays at most: held that long, or asked with no key to let go of.
const TIMEOUT_SHOW: float = 8.0
## An answer younger than this is shown at the press.
const FRESH_SECONDS: float = 5.0
const WAITING_WORDS: String = "stat …"
## The colour a timer beside an effect wears now.
const TIMER_TOKEN: StringName = &"hud_timer_token"

var sheet: CharSheet = null
## () -> void: asks MUME for `stat` (StatsBar.press_stat()).
var ask: Callable = Callable()
## The effects column, whose icons the effect lines carry.
var icons_of: EffectsStrip = null
var showing: bool = false
var timer_labels: Dictionary[Label, String] = {}
var extra: Label
var scroll: ScrollContainer
var elapsed: float = 0.0
var timers_only: bool = false
var stat_held: bool = false
## The lines shown now, as MUME wrote them; the effects among them, by line.
var lines: PackedStringArray = []
var effect_lines: Dictionary[int, String] = {}

func _init() -> void:
	name = "StatPeek"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 0)
	visible = false

func bind(character_sheet: CharSheet, asker: Callable, effects: EffectsStrip) -> void:
	if sheet != null and sheet.changed.is_connected(on_sheet):
		sheet.changed.disconnect(on_sheet)
	sheet = character_sheet
	ask = asker
	icons_of = effects
	if sheet != null:
		sheet.changed.connect(on_sheet)

## The row Peeks keeps (`#peek stat`).
func peek() -> Peeks.Peek:
	var row := Peeks.Peek.new()
	row.name = "stat"
	row.show_after = 0.0
	row.min_show = MIN_SHOW
	row.max_show = TIMEOUT_SHOW
	# The player may read it while typing: another key does not end it.
	row.spoiled_by_other_key = false
	row.show = open
	row.hide = close
	return row

## The press: `stat` asked, the last answer shown at once where it is fresh, else a waiting line until it comes.
func timer_peek() -> Peeks.Peek:
	var row := peek()
	row.name = "timers"
	row.show = show_timers
	row.hide = hide_timers
	return row

func show_timers() -> void:
	timers_only = true
	fill({})
	showing = true
	visible = true
	shown_changed.emit(true)

func hide_timers() -> void:
	timers_only = false
	if stat_held:
		fill(sheet.section("stat") if sheet != null else {})
	else:
		close()

func open() -> void:
	stat_held = true
	var fresh: bool = sheet != null and sheet.age("stat") >= 0.0 and sheet.age("stat") < FRESH_SECONDS
	if fresh:
		fill(sheet.section("stat"))
	elif not showing:
		fill({})
	if ask.is_valid():
		ask.call()
	if not showing:
		showing = true
		visible = true
		shown_changed.emit(true)

func close() -> void:
	stat_held = false
	if timers_only:
		return
	if not showing:
		return
	showing = false
	visible = false
	shown_changed.emit(false)

func on_sheet(section: String) -> void:
	if section == "stat" and showing:
		fill(sheet.section("stat"))

## The reply's lines, the effects' with their icons; {} for the waiting line.
func fill(stat: Dictionary) -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	lines = PackedStringArray()
	effect_lines.clear()
	timer_labels.clear()
	if timers_only:
		scroll = ScrollContainer.new()
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.follow_focus = false
		scroll.focus_mode = Control.FOCUS_NONE
		add_child(scroll)
		extra = timer_label()
		extra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(extra)
		update_timers()
		return
	var text: String = str(stat.get("text", ""))
	if text.is_empty():
		lines.append(WAITING_WORDS)
	else:
		lines = text.split("\n")
	var affects: Array = stat.get("affects", []) if stat.get("affects") is Array else []
	for index: int in range(lines.size()):
		var effect: String = effect_of(lines[index], affects)
		if not effect.is_empty():
			effect_lines[index] = effect
		add_child(line_row(lines[index], effect, text.is_empty()))
	extra = timer_label()
	add_child(extra)
	update_timers()

func timer_label() -> Label:
	var label: Label = HudStyle.text("", HudStyle.SMALL_SIZE, &"effect_gained")
	label.add_theme_font_override("font", HudStyle.monospace())
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	HudStyle.shadowed(label)
	return label

func process_frame_work(delta: float) -> void:
	if not showing:
		return
	elapsed += delta
	if elapsed >= 0.25:
		elapsed = 0.0
		update_timers()

func update_timers() -> void:
	if sheet == null or extra == null:
		return
	var rows: PackedStringArray = []
	if timers_only:
		for entry: Dictionary in sheet.affects.list():
			var name: String = entry.name
			var timer: Dictionary = icons_of.countdown(name) if icons_of != null else {}
			rows.append(name.capitalize() + "  " + (SpellTimers.estimate(timer.seconds_left) if not timer.is_empty() else "active"))
	else:
		for label: Label in timer_labels:
			var timer: Dictionary = icons_of.countdown(timer_labels[label])
			label.visible = not timer.is_empty()
			if label.visible:
				label.text = SpellTimers.estimate(timer.seconds_left)
				var token: StringName = &"warning" if timer.seconds_left <= 30.0 else &"effect_gained"
				if label.get_meta(TIMER_TOKEN, &"effect_gained") != token:
					label.set_meta(TIMER_TOKEN, token)
					HudStyle.tint(label, token)
	rows.append_array(sheet.timers.others(sheet.affects.places.seconds_of("sanctuary")))
	if rows.is_empty() and timers_only:
		rows.append("No effects tracked")
	extra.visible = not rows.is_empty()
	extra.clip_text = true
	extra.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if timers_only:
		scroll.custom_minimum_size.y = minf(10, rows.size()) * (extra.get_line_height() + 4.0)
	elif rows.size() > 10:
		var hidden: int = rows.size() - 9
		rows.resize(9)
		rows.append("+%d more · #peek timers" % hidden)
	extra.text = "\n".join(rows)

## The effect a line of the reply names: `- NAME` where NAME is one of the reply's `affects` (MMapper's reading of it),
## "" for any other line.
static func effect_of(line: String, affects: Array) -> String:
	var said: String = line.strip_edges()
	if not said.begins_with("-"):
		return ""
	said = said.trim_prefix("-").strip_edges().trim_suffix(".").strip_edges()
	for effect: Variant in affects:
		if str(effect).to_lower() == said.to_lower():
			return str(effect)
	return ""

func line_row(line: String, effect: String, waiting: bool) -> Control:
	var words: Label = HudStyle.text(line, HudStyle.SMALL_SIZE, &"text_dim" if waiting else &"text")
	words.add_theme_font_override("font", HudStyle.monospace())
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	HudStyle.shadowed(words)
	if effect.is_empty() or icons_of == null:
		return words
	var row := HBoxContainer.new()
	row.name = "Effect"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	row.add_child(icons_of.icon_cell(effect))
	row.add_child(words)
	var timer := timer_label()
	row.add_child(timer)
	timer_labels[timer] = CharAffects.normalise(effect)
	return row

## The rows' icons now, by line (for the checks): each effect line's icon cell.
func icon_rows() -> Dictionary[int, Control]:
	var out: Dictionary[int, Control] = {}
	for index: int in effect_lines:
		if index < get_child_count() and get_child(index) is HBoxContainer:
			out[index] = get_child(index).get_child(0)
	return out
