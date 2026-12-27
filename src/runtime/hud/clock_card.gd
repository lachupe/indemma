class_name ClockCard
extends VBoxContainer

const CALENDAR: String = "res://data/ui/calendar.json"
const UNKNOWN: String = "Not known yet"
const HOW_TO_KNOW: String = "MUME's own \"time\" command tells the date."
const FACTS: PackedStringArray = ["Date", "Time", "Dawn", "Dusk", "Moon", "Moon rises", "Moon sets"]
const REFRESH_SECONDS: float = 1.0

var clock: WorldClock = null
var _values: Dictionary[String, Label] = {}
var _month_rows: Dictionary[String, Array] = {}
var _marked: String = ""
var _hint := HudStyle.text(HOW_TO_KNOW, HudStyle.TINY_SIZE, &"text_dim")

func _init() -> void:
	name = "Calendar"
	add_theme_constant_override("separation", HudStyle.GAP)
	var pairs: Array = []
	for named: String in FACTS:
		pairs.append([named, UNKNOWN])
	var grid: GridContainer = HudStyle.fact_rows(pairs)
	for index: int in FACTS.size():
		var value := grid.get_child(index * 2 + 1) as Label
		value.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		_values[FACTS[index]] = value
	add_child(grid)
	add_child(_hint)
	HudStyle.group_heading(self, "Months")
	add_child(_months())
	var beat := Timer.new()
	beat.wait_time = REFRESH_SECONDS
	beat.autostart = true
	beat.timeout.connect(_on_beat)
	add_child(beat)

func bind(source: WorldClock) -> void:
	if clock != null:
		clock.changed.disconnect(refresh)
	clock = source
	clock.changed.connect(refresh)
	refresh()

func refresh() -> void:
	if clock == null:
		return
	var dated: bool = clock.date_known()
	_say("Date", "%d %s %d, %s" % [clock.day, clock.month_name, clock.year, clock.season] if dated else UNKNOWN)
	_say("Time", GameClockLabel.words_of(clock) + (" (preview)" if clock.previewing() else ""))
	_say("Dawn", "%s, light from %s" % [GameClockLabel.spoken(clock.dawn_hour), GameClockLabel.spoken(clock.dawn_hour + 1)] if dated else UNKNOWN)
	_say("Dusk", "%s, dark from %s" % [GameClockLabel.spoken(clock.dusk_hour), GameClockLabel.spoken(clock.dusk_hour + 1)] if dated else UNKNOWN)
	_say("Moon", _moon())
	_say("Moon rises", _moon_turn(clock.next_moonrise()))
	_say("Moon sets", _moon_turn(clock.next_moonset()))
	_hint.visible = not dated
	_mark(clock.month_name if dated else "")

func _on_beat() -> void:
	if is_visible_in_tree():
		refresh()

func _say(named: String, words: String) -> void:
	_values[named].text = words

func _moon() -> String:
	if clock.moon_known():
		var phase: String = clock.moon_phase.replace("-", " ")
		return "%s, light %d of 12, %s" % [phase.left(1).to_upper() + phase.substr(1), roundi(clock.moon_level),
			"up now" if clock.moon_up else "below the horizon"]
	return "Up now, phase not known yet" if clock.moon_up and not clock.previewing() else UNKNOWN

func _moon_turn(at: float) -> String:
	return "About " + GameClockLabel.spoken(int(at)) if at >= 0.0 else UNKNOWN

func _months() -> GridContainer:
	var grid := GridContainer.new()
	grid.name = "MonthTable"
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", HudStyle.GAP_COLUMN)
	grid.add_theme_constant_override("v_separation", HudStyle.GAP_LIST_ROW)
	for head: String in ["Month", "Season", "Dawn", "Dusk"]:
		grid.add_child(HudStyle.text(head, HudStyle.TINY_SIZE, &"text_dim"))
	var table: Dictionary = TypedRead.dict_of(JsonFile.cached(CALENDAR))
	for entry: Variant in TypedRead.arr(table, "months"):
		var month: Dictionary = TypedRead.dict_of(entry)
		var row: Array[Label] = []
		for words: String in [TypedRead.text(month, "name"), TypedRead.text(month, "season"),
				GameClockLabel.spoken(TypedRead.int_of(month, "dawn")), GameClockLabel.spoken(TypedRead.int_of(month, "dusk"))]:
			row.append(HudStyle.text(words, HudStyle.SMALL_SIZE))
			grid.add_child(row.back() as Label)
		_month_rows[TypedRead.text(month, "name")] = row
	return grid

func _mark(month: String) -> void:
	if month == _marked:
		return
	_ink_row(_marked, &"text")
	_ink_row(month, &"title")
	_marked = month

func _ink_row(month: String, token: StringName) -> void:
	if not _month_rows.has(month):
		return
	for part: Label in _month_rows[month]:
		HudStyle.tint(part, token)
