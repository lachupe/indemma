extends PanelContainer

signal closed
signal command_requested(text: String)

const NONE: String = "—"
const DOT_KEYS: Dictionary = {
	"fight": ["ob", "db", "pb", "armour", "wimpy", "affects", "condition"],
	"abilities": ["abilities"],
	"progress": ["xp", "neededXp", "tp", "neededTp", "playedHours"],
	"purse": ["gold", "silver", "copper"],
	"person": ["sex", "race", "age", "height", "weight", "perception", "alignment", "welcome", "war", "citizen", "warFame"],
	"skills": ["language", "languages", "swim", "climb"],
	"effects": ["effects"],
	"wounds": ["wounds"],
	"burden": ["pounds", "word"],
}
const ABILITIES: PackedStringArray = ["str", "int", "wis", "dex", "con", "wil", "per"]
const REFRESH: String = "info"
const SET_BUTTONS: Dictionary = {"unmodified": "Unmodified", "unaffected": "Unaffected", "reference": "Reference"}
const SET_REQUESTS: Dictionary = {
	"unmodified": "info MMAB unmodified %b",
	"unaffected": "info MMAB unaffected %G",
	"reference": "info MMAB reference %B",
}
const DETAIL_REQUESTS: PackedStringArray = ["train status", "info MMAB unmodified %b", "info MMAB unaffected %G",
	"info MMAB reference %B"]
const COLUMN_LEAST: float = 240.0
const CARD_MARGIN: float = 8.0
const ROOMY_HEIGHT: float = 660.0
const WEIGHT_WIDTH: float = 96.0
const PORTRAIT_SIDE: float = 52.0
const SET_BUTTON_W: float = 84.0
const POOLS: Dictionary = {"hp": ["Hit points", &"hp"], "mana": ["Mana", &"mana"], "mp": ["Moves", &"moves"]}
const TILES: Array = [["ob", "OB", &"figure_ob"], ["db", "DB", &"figure_db"], ["pb", "PB", &"figure_pb"],
	["armour", "Armour", &"text_dim"]]
const PortraitScript = preload("res://src/runtime/hud/avatar_portrait.gd")
const COPY_ICON: Texture2D = preload("res://assets/ui/icons/copy.svg")
const DETAILS_ICON: Texture2D = preload("res://assets/ui/icons/room_details.svg")

class Dot extends Control:
	const TOKENS: Dictionary[String, StringName] = {"fresh": &"good", "aging": &"partial", "stale": &"danger"}
	var state: String = "never"

	func _init() -> void:
		visible = false
		custom_minimum_size = Vector2(10, 10)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		HudStyle.on_theme(self, queue_redraw)

	func set_state(to: String) -> void:
		if to != state:
			state = to
			queue_redraw()

	func _draw() -> void:
		var centre: Vector2 = size * 0.5
		if not TOKENS.has(state):
			draw_arc(centre, 3.5, 0.0, TAU, 20, HudStyle.ink(self, &"text_dim"), 1.2, true)
			return
		var colour: Color = HudStyle.ink(self, TOKENS[state])
		if state == "aging":
			draw_arc(centre, 3.5, 0.0, TAU, 20, colour, 1.2, true)
			var half: PackedVector2Array = []
			for step: int in range(11):
				half.append(centre + Vector2.from_angle(PI - PI * step / 10.0) * 4.0)
			draw_colored_polygon(half, colour)
			return
		draw_circle(centre, 4.0, colour, true, -1.0, true)

class AgeGauge extends HBoxContainer:
	const BAR: Vector2 = Vector2(6, 8)
	const SEAM: float = 2.0
	var words := HudStyle.text("", HudStyle.TINY_SIZE, &"text_dim")
	var bars := Control.new()
	var stage: int = 0
	var share: float = 0.0

	func _init() -> void:
		name = "AgeGauge"
		visible = false
		add_theme_constant_override("separation", HudStyle.GAP_ROW)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_STOP
		words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		add_child(words)
		var count: int = CharSheet.AGE_STARTS.size()
		bars.custom_minimum_size = Vector2(count * BAR.x + (count - 1) * SEAM, BAR.y)
		bars.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bars.draw.connect(draw_bars)
		add_child(bars)
		HudStyle.on_theme(self, bars.queue_redraw)

	func show_age(age: Dictionary, people: String) -> void:
		visible = not age.is_empty()
		if age.is_empty():
			return
		stage = int(age["stage"])
		share = float(age["share"])
		var ancient: bool = stage > CharSheet.AGE_STARTS.size()
		words.text = "ancient" if ancient else "%s age" % ordinal(stage)
		tooltip_text = ("Ancient: past %d years for %s." % [int(age["from"]), people] if ancient
			else "%s of %d ages for %s: %d to %d years, %d%% through it." % [ordinal(stage), CharSheet.AGE_STARTS.size(),
				people, int(age["from"]), int(age["to"]), int(share * 100.0)])
		bars.queue_redraw()

	func draw_bars() -> void:
		var full: Color = HudStyle.ink(self, &"accent")
		var empty: Color = HudStyle.ink(self, &"text_dim")
		empty.a = 0.3
		for index: int in range(CharSheet.AGE_STARTS.size()):
			var at := Vector2(index * (BAR.x + SEAM), 0.0)
			bars.draw_rect(Rect2(at, BAR), empty)
			var filled: float = 1.0 if index < stage - 1 else (share if index == stage - 1 else 0.0)
			if filled > 0.0:
				bars.draw_rect(Rect2(at + Vector2(0.0, BAR.y * (1.0 - filled)), Vector2(BAR.x, BAR.y * filled)), full)

	static func ordinal(number: int) -> String:
		var endings: Array[String] = ["st", "nd", "rd"]
		return "%d%s" % [number, endings[number - 1] if number <= endings.size() else "th"]

var head: HBoxContainer
var age_gauge := AgeGauge.new()
var foot: HBoxContainer
var close_button := Button.new()
var window_title := HudStyle.text("Character", HudStyle.WINDOW_SIZE, &"title")
var refresh_button := Button.new()
var status := HudStyle.text("", HudStyle.TINY_SIZE, &"text_dim")
var lead := HudStyle.text(NONE, HudStyle.WINDOW_SIZE, &"title")
var lead_line := HudStyle.text("", HudStyle.SMALL_SIZE, &"text_dim")
var title_line := HudStyle.text("", HudStyle.SMALL_SIZE, &"accent")
var bio_line := HudStyle.text("", HudStyle.TINY_SIZE, &"text_dim")
var renown_label := HudStyle.text(NONE, HudStyle.SMALL_SIZE, &"accent")
var level_figure := HudStyle.text(NONE, HudStyle.HERO_SIZE, &"title")
var portrait: Control = PortraitScript.new()
var freshness_line := HudStyle.text("", HudStyle.TINY_SIZE, &"warning")
var copy_base_button := Button.new()
var copy_all_button := Button.new()
var compare_button := Button.new()
var abilities_details := VBoxContainer.new()
var progress_split := BoxContainer.new()
var effects_card: PanelContainer
var scroll_body: ScrollContainer
var _compare_nodes: Array[Control] = []
var card_grounds: Array[StyleBoxFlat] = []
var headings: Dictionary = {}
var dots: Dictionary = {}
var bodies: Dictionary = {}
var values: Dictionary = {}
var meters: Dictionary = {}
var tile_figures: Dictionary = {}
var purse_money := MoneyView.new()
var burden_pounds := HudStyle.text(NONE, HudStyle.HERO_SIZE, &"title")
var burden_comfort := HudStyle.text("", HudStyle.SMALL_SIZE, &"text")
var alignment_label := HudStyle.text(NONE, HudStyle.SMALL_SIZE, &"text")
var citizenship_label := HudStyle.text(NONE, HudStyle.SMALL_SIZE, &"text")
var texts: Dictionary = {}
var buttons: Dictionary = {}
var ability_grid := GridContainer.new()
var set_dots: Dictionary = {}
var cells: Dictionary = {}
var mod_cells: Dictionary = {}
var mid_columns := BoxContainer.new()
var columns := BoxContainer.new()
var _portrait_key: String = "?"
var _last_abilities: Dictionary = {}
var _last_sets: Dictionary = {}

func _init() -> void:
	name = "CharacterSheetWindow"
	visible = false
	HudStyle.window_ground(self, HudStyle.WINDOW_MARGIN)
	WindowPlace.set_fill(self)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", HudStyle.GAP)
	add_child(page)
	refresh_button.name = "RefreshButton"
	refresh_button.custom_minimum_size = Vector2(HudStyle.WINDOW_HIT, HudStyle.WINDOW_HIT)
	refresh_button.tooltip_text = "Refresh character sheet"
	refresh_button.text = "↻"
	refresh_button.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	refresh_button.mouse_filter = Control.MOUSE_FILTER_STOP
	HudStyle.keep_keys_away(refresh_button)
	refresh_button.pressed.connect(func() -> void: command_requested.emit(REFRESH))
	buttons[REFRESH] = [refresh_button]
	close_button.name = "CloseButton"
	head = HudStyle.window_head(window_title, func() -> void: closed.emit(), [refresh_button] as Array[Control], close_button)
	page.add_child(head)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	scroll_body = HudStyle.scroll_body(column)
	scroll_body.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	page.add_child(scroll_body)
	column.add_child(build_lead())
	column.add_child(build_progress_card())
	mid_columns.name = "MidColumns"
	mid_columns.add_theme_constant_override("separation", HudStyle.GAP)
	column.add_child(mid_columns)
	mid_columns.add_child(build_identity_card())
	mid_columns.add_child(build_burden_card())
	columns.name = "Columns"
	columns.add_theme_constant_override("separation", HudStyle.GAP)
	column.add_child(columns)
	var left := add_column()
	var right := add_column()
	build_combat_and_vitals(left)
	build_right_cards(right)

	foot = HudStyle.window_foot([])
	foot.custom_minimum_size.y = WindowShell.FOOT_HEIGHT
	foot.visible = false
	status.name = "Status"
	status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	status.clip_text = true
	status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	status.visible = false
	freshness_line.name = "Freshness"
	freshness_line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	freshness_line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	freshness_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	freshness_line.clip_text = true
	freshness_line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	freshness_line.mouse_filter = Control.MOUSE_FILTER_STOP
	freshness_line.visible = false
	freshness_line.visibility_changed.connect(_sync_foot_visibility)
	var gap_idx: int = foot.get_node("Gap").get_index()
	foot.add_child(status)
	foot.move_child(status, gap_idx)
	foot.add_child(freshness_line)
	foot.move_child(freshness_line, gap_idx + 1)
	page.add_child(foot)

func build_lead() -> Control:
	var card := PanelContainer.new()
	card.name = "LeadCard"
	ground_card(card)
	var stack := VBoxContainer.new()
	stack.name = "LeadStack"
	stack.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	card.add_child(stack)
	var block := HBoxContainer.new()
	block.name = "LeadBlock"
	block.add_theme_constant_override("separation", HudStyle.GAP_GROUP)
	stack.add_child(block)
	portrait.custom_minimum_size = Vector2(PORTRAIT_SIDE, PORTRAIT_SIDE)
	portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	block.add_child(portrait)
	var identity := VBoxContainer.new()
	identity.name = "Who"
	identity.add_theme_constant_override("separation", 2)
	identity.custom_minimum_size.x = 180.0
	identity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	identity.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var name_line := HBoxContainer.new()
	name_line.add_theme_constant_override("separation", HudStyle.GAP)
	name_line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_dot(name_line, "who", "Who")
	lead.name = "Lead"
	HudStyle.embolden(lead)
	name_line.add_child(lead)
	title_line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title_line.clip_text = true
	title_line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title_line.visible = false
	name_line.add_child(title_line)
	identity.add_child(name_line)
	var rank_line := HBoxContainer.new()
	rank_line.name = "RankLine"
	rank_line.add_theme_constant_override("separation", HudStyle.GAP_GROUP)
	rank_line.add_child(lead_line)
	rank_line.add_child(age_gauge)
	identity.add_child(rank_line)
	bio_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	identity.add_child(bio_line)
	bio_line.visible = false
	var renown_row := HBoxContainer.new()
	renown_row.name = "RenownFront"
	renown_row.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	renown_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var renown_cap := HudStyle.text("Renown", HudStyle.TINY_SIZE, &"text_dim")
	renown_cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	renown_row.add_child(renown_cap)
	renown_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	renown_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	renown_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	renown_label.custom_minimum_size.x = 120.0
	renown_label.mouse_filter = Control.MOUSE_FILTER_STOP
	renown_row.add_child(renown_label)
	block.add_child(identity)
	bodies["who"] = identity
	var top_right := HBoxContainer.new()
	top_right.name = "LeadRight"
	top_right.alignment = BoxContainer.ALIGNMENT_END
	top_right.add_theme_constant_override("separation", HudStyle.GAP_GROUP)
	top_right.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var purse := HBoxContainer.new()
	purse.name = "Purse"
	purse.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	purse.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_dot(purse, "purse", "Purse")
	purse.add_child(purse_money)
	top_right.add_child(purse)
	bodies["purse"] = purse
	var level_card := PanelContainer.new()
	level_card.name = "LevelBadge"
	level_card.add_theme_stylebox_override("panel", HudStyle.panel(&"surface_dense", 8.0, true))
	var level_box := VBoxContainer.new()
	level_box.add_theme_constant_override("separation", 0)
	var level_cap := HudStyle.text("LEVEL", HudStyle.TINY_SIZE, &"text_dim")
	level_cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	HudStyle.embolden(level_figure)
	level_figure.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	level_box.add_child(level_cap)
	level_box.add_child(level_figure)
	level_card.add_child(level_box)
	top_right.add_child(level_card)
	block.add_child(top_right)
	stack.add_child(renown_row)
	stack.add_child(HudStyle.rule())
	build_abilities_section(stack)
	return card

func set_compare_open(open: bool) -> void:
	if compare_button.button_pressed != open:
		compare_button.set_pressed_no_signal(open)
	compare_button.tooltip_text = "Hide stat details" if open else "Show stat details"
	abilities_details.visible = open
	for node: Control in _compare_nodes:
		node.visible = open

func build_abilities_section(side: VBoxContainer) -> void:
	_compare_nodes.clear()
	var strip := HFlowContainer.new()
	strip.name = "AbilitiesStrip"
	strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	strip.add_theme_constant_override("h_separation", HudStyle.GAP)
	strip.add_theme_constant_override("v_separation", HudStyle.GAP_ROW)
	var dot_wrap := HBoxContainer.new()
	dot_wrap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_dot(dot_wrap, "abilities", "Abilities")
	strip.add_child(dot_wrap)
	for ability: String in ABILITIES:
		var item := HBoxContainer.new()
		item.name = "Ability%s" % ability.to_upper()
		item.alignment = BoxContainer.ALIGNMENT_CENTER
		item.add_theme_constant_override("separation", HudStyle.GAP_ROW)
		item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var cap := HudStyle.text(ability.to_upper(), HudStyle.TINY_SIZE, &"text_dim")
		cap.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var cell := HudStyle.text(NONE, HudStyle.TITLE_SIZE, &"title")
		HudStyle.embolden(cell)
		cell.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var mod := HudStyle.text("", HudStyle.TINY_SIZE, &"danger")
		mod.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		mod.visible = false
		item.add_child(cap)
		item.add_child(cell)
		item.add_child(mod)
		strip.add_child(item)
		cells["%s:now" % ability] = cell
		mod_cells[ability] = mod
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	HudStyle.icon_button(copy_base_button, COPY_ICON, "Copy base stats")
	copy_base_button.name = "CopyBaseStats"
	copy_base_button.pressed.connect(copy_base_stats)
	actions.add_child(copy_base_button)
	compare_button.toggle_mode = true
	HudStyle.icon_button(compare_button, DETAILS_ICON, "Show stat details")
	compare_button.name = "CompareStats"
	compare_button.pressed.connect(func() -> void:
		set_compare_open(compare_button.button_pressed)
		if compare_button.button_pressed:
			for command: String in DETAIL_REQUESTS:
				command_requested.emit(command))
	actions.add_child(compare_button)
	strip.add_child(actions)
	side.add_child(strip)
	bodies["abilities"] = strip

	abilities_details.name = "AbilitiesDetails"
	abilities_details.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	abilities_details.add_child(HudStyle.rule())
	var detail_head := HBoxContainer.new()
	detail_head.add_theme_constant_override("separation", HudStyle.GAP)
	var detail_cap := HudStyle.text("STAT DETAILS · UNMODIFIED / UNAFFECTED / REFERENCE", HudStyle.TINY_SIZE, &"text_dim")
	detail_cap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	detail_head.add_child(detail_cap)
	HudStyle.icon_button(copy_all_button, COPY_ICON, "Copy all stats")
	copy_all_button.name = "CopyAllStats"
	copy_all_button.pressed.connect(copy_all_stats)
	detail_head.add_child(copy_all_button)
	abilities_details.add_child(detail_head)

	ability_grid.name = "AbilityGrid"
	ability_grid.columns = 1 + ABILITIES.size()
	ability_grid.add_theme_constant_override("h_separation", HudStyle.GAP_GROUP)
	ability_grid.add_theme_constant_override("v_separation", HudStyle.GAP_ROW)
	ability_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	abilities_details.add_child(ability_grid)
	ability_grid.add_child(HudStyle.text("", HudStyle.TINY_SIZE, &"text_dim"))
	for ability: String in ABILITIES:
		var col_head := HudStyle.text(ability.to_upper(), HudStyle.TINY_SIZE, &"text_dim")
		col_head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col_head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ability_grid.add_child(col_head)
	for which: String in CharSheet.ABILITY_SETS:
		var row_head := HBoxContainer.new()
		row_head.add_theme_constant_override("separation", HudStyle.GAP_ROW)
		var dot := Dot.new()
		row_head.add_child(dot)
		set_dots[which] = dot
		var button := Button.new()
		button.custom_minimum_size.x = SET_BUTTON_W
		add_button(row_head, button, str(SET_BUTTONS[which]), str(SET_REQUESTS[which]))
		ability_grid.add_child(row_head)
		_compare_nodes.append(row_head)
		for ability: String in ABILITIES:
			var cell := HudStyle.text(NONE, HudStyle.SMALL_SIZE, &"text_dim")
			cell.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			cell.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			ability_grid.add_child(cell)
			cells["%s:%s" % [ability, which]] = cell
			_compare_nodes.append(cell)
	side.add_child(abilities_details)
	set_compare_open(false)

func build_progress_card() -> Control:
	var card := PanelContainer.new()
	card.name = "ProgressCard"
	ground_card(card)
	progress_split.name = "ProgressSplit"
	progress_split.add_theme_constant_override("separation", HudStyle.GAP_GROUP)
	card.add_child(progress_split)

	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.custom_minimum_size.x = COLUMN_LEAST
	progress_split.add_child(left)
	add_section(left, "progress", "Progress")
	var grid := GridContainer.new()
	grid.name = "ProgressMeters"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", HudStyle.GAP)
	grid.add_theme_constant_override("v_separation", HudStyle.GAP_ROW)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for pair: Array in [["xp", "Experience", &"xp"], ["tp", "Travel points", &"accent"]]:
		grid.add_child(HudStyle.text(str(pair[1]), HudStyle.SMALL_SIZE, &"text_dim"))
		var meter := Meter.new(pair[2])
		meter.name = "Meter%s" % str(pair[0]).capitalize()
		meter.bar.custom_minimum_size.x = 64.0
		meter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(meter)
		meters[str(pair[0])] = meter
	left.add_child(grid)
	bodies["progress"] = grid

	progress_split.add_child(HudStyle.rule(true))

	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.custom_minimum_size.x = COLUMN_LEAST
	progress_split.add_child(right)
	add_section(right, "", "Time")
	add_rows(right, "progress", ["Played", "Session"])
	values["progress"]["Renown"] = renown_label
	return card

func build_identity_card() -> Control:
	var card := PanelContainer.new()
	card.name = "AlignmentCitizenshipCard"
	ground_card(card)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size.x = COLUMN_LEAST
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	card.add_child(side)
	add_section(side, "", "Alignment & Citizenship")
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", HudStyle.GAP_GROUP)
	grid.add_theme_constant_override("v_separation", HudStyle.GAP_ROW)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var align_cap := HudStyle.text("Alignment", HudStyle.SMALL_SIZE, &"text_dim")
	alignment_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	alignment_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(align_cap)
	grid.add_child(alignment_label)
	var city_cap := HudStyle.text("Welcome in", HudStyle.SMALL_SIZE, &"text_dim")
	citizenship_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	citizenship_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(city_cap)
	grid.add_child(citizenship_label)
	side.add_child(grid)
	return card

func build_burden_card() -> Control:
	var card := PanelContainer.new()
	card.name = "BurdenCard"
	ground_card(card)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size.x = COLUMN_LEAST
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	card.add_child(side)
	add_section(side, "burden", "Carried Weight")
	HudStyle.embolden(burden_pounds)
	var weight_line := HBoxContainer.new()
	weight_line.name = "WeightLine"
	weight_line.add_theme_constant_override("separation", HudStyle.GAP_GROUP)
	side.add_child(weight_line)
	burden_pounds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	burden_pounds.custom_minimum_size.x = WEIGHT_WIDTH
	weight_line.add_child(burden_pounds)
	burden_comfort.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	burden_comfort.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	burden_comfort.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	burden_comfort.visible = false
	weight_line.add_child(burden_comfort)
	values["burden"] = {"Burden": burden_pounds}
	bodies["burden"] = burden_pounds
	return card

func build_combat_and_vitals(side: VBoxContainer) -> void:
	var card := PanelContainer.new()
	card.name = "CombatVitalsCard"
	ground_card(card)
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	card.add_child(inner)
	add_section(inner, "fight", "Combat & Vitals")
	headings["fight"] = "Fight"
	var tiles := HBoxContainer.new()
	tiles.name = "Tiles"
	tiles.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	tiles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for tile: Array in TILES:
		tile_figures[str(tile[0])] = add_tile(tiles, str(tile[1]), tile[2], false)
	inner.add_child(tiles)

	var pair_grid := GridContainer.new()
	pair_grid.name = "FightPairs"
	pair_grid.columns = 4
	pair_grid.add_theme_constant_override("h_separation", HudStyle.GAP)
	pair_grid.add_theme_constant_override("v_separation", HudStyle.GAP_ROW)
	pair_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var fight_vals: Dictionary = values.get("fight", {})
	var pool_vals: Dictionary = values.get("pools", {})
	for item: Array in [["fight", "Wimpy"], ["fight", "Mood"], ["fight", "Alertness"], ["pools", "Position"]]:
		var group_id: String = str(item[0])
		var key_name: String = str(item[1])
		pair_grid.add_child(HudStyle.text(key_name, HudStyle.SMALL_SIZE, &"text_dim"))
		var val_label := HudStyle.text(NONE, HudStyle.SMALL_SIZE, &"text")
		val_label.clip_text = true
		val_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		val_label.custom_minimum_size.x = 36.0
		val_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pair_grid.add_child(val_label)
		if group_id == "fight":
			fight_vals[key_name] = val_label
		else:
			pool_vals[key_name] = val_label
	values["fight"] = fight_vals
	values["pools"] = pool_vals
	inner.add_child(pair_grid)
	var grid := add_rows(inner, "fight", ["Affected by", "Condition"])
	bodies["fight"] = grid

	inner.add_child(HudStyle.rule())
	var vitals_head := HBoxContainer.new()
	vitals_head.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	add_dot(vitals_head, "pools", "Vitals")
	vitals_head.add_child(HudStyle.text("VITALS", HudStyle.TINY_SIZE, &"text_dim"))
	inner.add_child(vitals_head)
	var pools := GridContainer.new()
	pools.name = "Pools"
	pools.columns = 2
	pools.add_theme_constant_override("h_separation", HudStyle.GAP)
	pools.add_theme_constant_override("v_separation", HudStyle.GAP_ROW)
	pools.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for pool: String in POOLS:
		pools.add_child(HudStyle.text(str(POOLS[pool][0]), HudStyle.SMALL_SIZE, &"text_dim"))
		var meter := Meter.new(POOLS[pool][1])
		meter.name = "Meter%s" % pool.capitalize()
		meter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		meter.bar.custom_minimum_size.x = 72.0
		pools.add_child(meter)
		meters[pool] = meter
	inner.add_child(pools)
	bodies["pools"] = pools

	var needs_row := GridContainer.new()
	needs_row.name = "NeedsRows"
	needs_row.columns = 4
	needs_row.add_theme_constant_override("h_separation", HudStyle.GAP)
	needs_row.add_theme_constant_override("v_separation", HudStyle.GAP_ROW)
	needs_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var need_vals: Dictionary = {}
	for key_name: String in ["Hunger", "Thirst"]:
		needs_row.add_child(HudStyle.text(key_name, HudStyle.SMALL_SIZE, &"text_dim"))
		var val_label := HudStyle.text(NONE, HudStyle.SMALL_SIZE, &"text")
		val_label.clip_text = true
		val_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		val_label.custom_minimum_size.x = 36.0
		val_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		needs_row.add_child(val_label)
		need_vals[key_name] = val_label
	values["needs"] = need_vals
	inner.add_child(needs_row)
	side.add_child(card)

func build_right_cards(side: VBoxContainer) -> void:
	var lang_card := PanelContainer.new()
	lang_card.name = "LanguagesCard"
	ground_card(lang_card)
	var lang_box := VBoxContainer.new()
	lang_box.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	lang_card.add_child(lang_box)
	add_section(lang_box, "skills", "Languages & movement", [["Change language", "change language"]])
	add_rows(lang_box, "skills", ["Speaking", "Languages", "Swim"])
	var move_row := GridContainer.new()
	move_row.columns = 4
	move_row.add_theme_constant_override("h_separation", HudStyle.GAP)
	move_row.add_theme_constant_override("v_separation", HudStyle.GAP_ROW)
	move_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var skill_vals: Dictionary = values.get("skills", {})
	for key_name: String in ["Climb", "Sneak"]:
		move_row.add_child(HudStyle.text(key_name, HudStyle.SMALL_SIZE, &"text_dim"))
		var val_label := HudStyle.text(NONE, HudStyle.SMALL_SIZE, &"text")
		val_label.clip_text = true
		val_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		val_label.custom_minimum_size.x = 36.0
		val_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		move_row.add_child(val_label)
		skill_vals[key_name] = val_label
	values["skills"] = skill_vals
	lang_box.add_child(move_row)
	side.add_child(lang_card)

	var detail_card := PanelContainer.new()
	effects_card = detail_card
	detail_card.name = "DetailsCard"
	ground_card(detail_card)
	detail_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var detail_box := VBoxContainer.new()
	detail_box.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	detail_card.add_child(detail_box)
	add_section(detail_box, "person", "Effects, wounds & senses")
	var status_grid := GridContainer.new()
	status_grid.name = "EffectsWoundsGrid"
	status_grid.columns = 2
	status_grid.add_theme_constant_override("h_separation", HudStyle.GAP)
	status_grid.add_theme_constant_override("v_separation", HudStyle.GAP_ROW)
	status_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for part: Array in [["effects", "Effects"], ["wounds", "Wounds"]]:
		var id: String = part[0]
		var key_wrap := HBoxContainer.new()
		key_wrap.add_theme_constant_override("separation", HudStyle.GAP_ROW)
		var dot := Dot.new()
		dots[id] = dot
		headings[id] = str(part[1])
		key_wrap.add_child(dot)
		var key := HudStyle.text(str(part[1]), HudStyle.SMALL_SIZE, &"text_dim")
		key.name = "Key"
		key_wrap.add_child(key)
		var value := HudStyle.text(NONE, HudStyle.SMALL_SIZE, &"text")
		value.name = "Value"
		value.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		value.custom_minimum_size.x = 80.0
		value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		status_grid.add_child(key_wrap)
		status_grid.add_child(value)
		values[id] = {str(part[1]): value}
		bodies[id] = value
	detail_box.add_child(status_grid)

	var senses_grid := GridContainer.new()
	senses_grid.name = "SensesGrid"
	senses_grid.columns = 6
	senses_grid.add_theme_constant_override("h_separation", HudStyle.GAP)
	senses_grid.add_theme_constant_override("v_separation", HudStyle.GAP_ROW)
	senses_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var person_vals: Dictionary = values.get("person", {})
	for sense_key: String in ["Vision", "Hearing", "Smell"]:
		senses_grid.add_child(HudStyle.text(sense_key, HudStyle.SMALL_SIZE, &"text_dim"))
		var sense_val := HudStyle.text(NONE, HudStyle.SMALL_SIZE, &"text")
		sense_val.clip_text = true
		sense_val.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		sense_val.custom_minimum_size.x = 36.0
		sense_val.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		senses_grid.add_child(sense_val)
		person_vals[sense_key] = sense_val
	values["person"] = person_vals
	detail_box.add_child(senses_grid)
	add_rows(detail_box, "person", ["War"])
	side.add_child(detail_card)

func add_column() -> VBoxContainer:
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", HudStyle.GAP)
	side.custom_minimum_size.x = COLUMN_LEAST
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(side)
	return side

func add_section(side: VBoxContainer, id: String, heading: String, commands: Array = []) -> void:
	var line := HBoxContainer.new()
	line.name = (id.capitalize() if not id.is_empty() else heading.replace(" ", "")) + "Heading"
	line.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	if not id.is_empty():
		add_dot(line, id, heading)
	var caption := HudStyle.text(heading.to_upper(), HudStyle.TINY_SIZE, &"text_dim")
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caption.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(caption)
	for pair: Array in commands:
		add_button(line, Button.new(), str(pair[0]), str(pair[1]))
	side.add_child(line)
	side.add_child(HudStyle.rule())

func add_dot(line: Container, id: String, heading: String) -> void:
	var dot := Dot.new()
	line.add_child(dot)
	dots[id] = dot
	headings[id] = heading

func add_rows(side: VBoxContainer, id: String, keys: Array) -> GridContainer:
	var pairs: Array = []
	for key: Variant in keys:
		pairs.append([str(key), NONE])
	var grid: GridContainer = HudStyle.fact_rows(pairs)
	grid.name = id.capitalize() + "Rows"
	var held: Dictionary = values.get(id, {})
	for row: int in range(keys.size()):
		var value := grid.get_child(row * 2 + 1) as Label
		value.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		value.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		value.custom_minimum_size.x = 80.0
		held[str(keys[row])] = value
	values[id] = held
	side.add_child(grid)
	if not bodies.has(id):
		bodies[id] = grid
	return grid

func add_tile(tiles: Container, name_of: String, token: StringName, words: bool) -> Label:
	var card := PanelContainer.new()
	card.name = "Tile%sCard" % name_of
	card.add_theme_stylebox_override("panel", HudStyle.panel(&"surface_dense", 4.0, true))
	card.custom_minimum_size.x = 64.0
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box: Control = HudStyle.tile(name_of, NONE)
	box.name = "Tile%s" % name_of
	HudStyle.follow(box.get_node(^"Name") as Label, [&"font_color"], func(c: Control) -> Color: return HudStyle.ink(c, token))
	var figure := box.get_node(^"Figure") as Label
	if words:
		figure.add_theme_font_size_override("font_size", HudStyle.BODY_SIZE)
	card.add_child(box)
	tiles.add_child(card)
	return figure

func add_button(line: HBoxContainer, button: Button, label: String, command: String) -> void:
	if button.name.is_empty() or button.name.begins_with("@"):
		button.name = label.replace(" ", "") + "Button"
	button.text = label
	button.add_theme_font_size_override("font_size", HudStyle.TINY_SIZE)
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	HudStyle.keep_keys_away(button)
	button.pressed.connect(func() -> void: command_requested.emit(command))
	line.add_child(button)
	if not buttons.has(command):
		buttons[command] = []
	(buttons[command] as Array).append(button)

func copy_base_stats() -> void:
	var source: Dictionary = _last_sets.get("unmodified", {})
	if source.is_empty():
		source = _last_abilities
	var parts: PackedStringArray = []
	for ability: String in ABILITIES:
		parts.append("%s %s" % [ability.capitalize(), number(source.get(ability))])
	DisplayServer.clipboard_set(" ".join(parts))
	say("Copied base stats to clipboard.")

func copy_all_stats() -> void:
	var lines: PackedStringArray = []
	var now_parts: PackedStringArray = ["Current:"]
	for ability: String in ABILITIES:
		now_parts.append("%s %s" % [ability.capitalize(), number(_last_abilities.get(ability))])
	lines.append(" ".join(now_parts))
	for which: String in CharSheet.ABILITY_SETS:
		var source: Dictionary = _last_sets.get(which, {})
		if source.is_empty():
			continue
		var parts: PackedStringArray = ["%s:" % SET_BUTTONS[which]]
		for ability: String in ABILITIES:
			parts.append("%s %s" % [ability.capitalize(), number(source.get(ability))])
		lines.append(" ".join(parts))
	DisplayServer.clipboard_set("\n".join(lines))
	say("Copied all stats to clipboard.")

func fit_width(width: float) -> void:
	var wide: float = minf(WindowPlace.class_width(&"workspace", Vector2(width, 0.0)), width)
	custom_minimum_size.x = wide
	fit_room(Vector2(wide, 0.0))

func side_by_side_need(box: BoxContainer) -> float:
	var need: float = 0.0
	var count: int = 0
	for child: Node in box.get_children():
		var control := child as Control
		if control == null or not control.visible:
			continue
		need += control.get_combined_minimum_size().x
		count += 1
	if count > 1:
		need += float(box.get_theme_constant("separation")) * float(count - 1)
	return need

func ground_card(card: PanelContainer) -> void:
	var ground: StyleBoxFlat = HudStyle.panel(&"surface_well", CARD_MARGIN, true)
	card.add_theme_stylebox_override("panel", ground)
	card_grounds.append(ground)

func fit_cards(height: float) -> void:
	var margin: float = CARD_MARGIN if height >= ROOMY_HEIGHT else CARD_MARGIN * 0.5
	for ground: StyleBoxFlat in card_grounds:
		ground.content_margin_top = margin
		ground.content_margin_bottom = margin

func fit_room(room_now: Vector2) -> void:
	if room_now.y > 0.0:
		fit_cards(room_now.y)
	var pair_need: float = 2.0 * COLUMN_LEAST + 64.0
	for box: BoxContainer in [columns, mid_columns, progress_split]:
		pair_need = maxf(pair_need, side_by_side_need(box) + HudStyle.WINDOW_MARGIN * 2.0 + 16.0)
	var folded: bool = room_now.x > 0.0 and room_now.x < pair_need
	columns.vertical = folded
	mid_columns.vertical = folded
	progress_split.vertical = folded

func follow(command: String, press: CommandPress) -> void:
	press.window_open = is_visible_in_tree
	for button: Button in buttons.get(command, []):
		CommandButton.follow(button, press)

func unfollow(command: String, press: CommandPress) -> void:
	for button: Button in buttons.get(command, []):
		CommandButton.leave(button, press)

func button_for(command: String) -> Button:
	var found: Array = buttons.get(command, [])
	return found[0] if not found.is_empty() else null

func _sync_foot_visibility() -> void:
	if foot != null:
		foot.visible = status.visible or freshness_line.visible

func say(text: String, colour: Color = HudStyle.ink(null, &"text_dim")) -> void:
	status.text = text
	status.visible = not text.is_empty()
	status.add_theme_color_override("font_color", colour)
	_sync_foot_visibility()

func show_sheet(sheet: CharSheet, vitals: CharVitals, profile: Dictionary, modes: CharModes = null) -> void:
	var said := func(key: String) -> Variant: return sheet.value(key) if sheet != null else null
	var status_vars: Dictionary = vitals.status if vitals != null else {}
	var pools: Dictionary = vitals.vitals if vitals != null else {}

	var who_name: String = str(status_vars.get("name", vitals.character if vitals != null else ""))
	var level: int = vitals.level() if vitals != null else -1
	if level < 0 and said.call("level") != null:
		level = int(said.call("level"))
	var race: String = str(status_vars.get("race", ""))
	var subrace: String = str(status_vars.get("subrace", ""))
	var klass: String = str(profile.get("class", ""))
	var about: Dictionary = sheet.who() if sheet != null else {}
	if race.is_empty() and not str(about.get("race", "")).is_empty():
		race = str(about["race"])
	var who: PackedStringArray = [
		text(who_name),
		"Race %s%s · Level %s" % [text(race), (" (%s)" % subrace) if not subrace.is_empty() else "",
			str(level) if level >= 0 else NONE],
		"Class %s (profile)" % text(klass),
		"Title %s" % text(about.get("title")),
	]
	set_part("who", who, "fresh" if not status_vars.is_empty() or not who_name.is_empty() else "never")
	var profile_name: String = str(profile.get("name", "")).strip_edges()
	lead.text = who_name if not who_name.is_empty() else (profile_name if not profile_name.is_empty() else NONE)
	level_figure.text = str(level) if level >= 0 else NONE
	lead_line.text = lead_words(level, klass, race, subrace)
	lead_line.visible = not lead_line.text.is_empty()
	title_line.text = str(about.get("title", "")) if about.get("title") != null else ""
	title_line.visible = not title_line.text.is_empty()
	var bio_parts: PackedStringArray = []
	for bit: String in [str(about.get("sex", "")), CharSheet.age_words(about.get("age")),
			str(about.get("height", "")), str(about.get("weight", ""))]:
		if not bit.strip_edges().is_empty():
			bio_parts.append(bit.strip_edges())
	bio_line.text = " · ".join(bio_parts)
	bio_line.visible = not bio_line.text.is_empty()
	show_portrait(profile, race)
	age_gauge.show_age(CharSheet.age_stage(about.get("age"), race, subrace),
		race + ((" (%s)" % subrace) if not subrace.is_empty() else ""))

	var pool_lines: PackedStringArray = []
	var any_pool: bool = false
	for pool: String in POOLS:
		var figures: String = vitals.figures(pool) if vitals != null else ""
		var word: String = vitals.word(pool) if vitals != null else ""
		any_pool = any_pool or not figures.is_empty() or not word.is_empty()
		pool_lines.append("%s %s%s" % [POOLS[pool][0], figures if not figures.is_empty() else NONE,
			(" · " + word) if not word.is_empty() else ""])
		var meter: Meter = meters[pool]
		if not figures.is_empty():
			meter.set_value(CharVitals.number(pools.get(pool), 0.0), CharVitals.number(pools.get("max" + pool), 0.0), word)
		else:
			var share: float = vitals.fraction(pool) if vitals != null else -1.0
			meter.set_value(maxf(share, 0.0) * 100.0, 100.0, word)
			meter.figures.text = NONE
	var position: String = vitals.position() if vitals != null else ""
	pool_lines.append("Position %s" % text(position))
	put("pools", "Position", text(position))
	set_part("pools", pool_lines, "fresh" if any_pool else "never")

	var wimpy: Variant = said.call("wimpy")
	var mood: String = vitals.mood() if vitals != null else ""
	var alert: String = vitals.alertness() if vitals != null else ""
	var wimpy_words: String = NONE if wimpy == null else ("fights to the death" if float(wimpy) <= 0.0
		else "flees below %s hp" % number(wimpy))
	var mood_words: String = mood if not mood.is_empty() else text(said.call("mood"))
	var alert_words: String = alert if not alert.is_empty() else text(said.call("alert"))
	var fight: PackedStringArray = [
		"OB %s  DB %s  PB %s  Armour %s" % [percent(said.call("ob")), percent(said.call("db")),
			percent(said.call("pb")), percent(said.call("armour"))],
		"Wimpy %s" % wimpy_words,
		"Mood %s · Alertness %s" % [mood_words, alert_words],
		"Affected by %s" % listed(said.call("affects")),
		"Condition %s" % listed(said.call("condition")),
	]
	for tile: Array in TILES:
		(tile_figures[str(tile[0])] as Label).text = percent(said.call(str(tile[0])))
	put("fight", "Wimpy", NONE if wimpy == null else ("to death" if float(wimpy) <= 0.0 else "%s hp" % number(wimpy)))
	put("fight", "Mood", mood_words)
	put("fight", "Alertness", alert_words)
	put("fight", "Affected by", listed(said.call("affects")))
	put("fight", "Condition", listed(said.call("condition")))
	set_part("fight", fight, dot_of(sheet, "fight"))

	var abilities: Variant = said.call("abilities")
	_last_abilities = abilities.duplicate() if abilities is Dictionary else {}
	_last_sets = {}
	for which: String in CharSheet.ABILITY_SETS:
		_last_sets[which] = sheet.ability_set(which).duplicate() if sheet != null else {}
	var base_compare: Dictionary = _last_sets.get("unaffected", {})
	if base_compare.is_empty():
		base_compare = _last_sets.get("unmodified", {})
	var rows: PackedStringArray = []
	for ability: String in ABILITIES:
		var figure: Variant = _last_abilities.get(ability)
		var row: PackedStringArray = [ability.capitalize(), number(figure)]
		(cells["%s:now" % ability] as Label).text = number(figure)
		var mod_label: Label = mod_cells[ability]
		var baseline: Variant = base_compare.get(ability)
		if (figure is float or figure is int) and (baseline is float or baseline is int) and int(figure) != int(baseline):
			var delta: int = int(figure) - int(baseline)
			mod_label.text = "(%+d)" % delta
			HudStyle.tint(mod_label, &"good" if delta > 0 else &"danger")
			mod_label.visible = true
		else:
			mod_label.visible = false
		for which: String in CharSheet.ABILITY_SETS:
			var given: Variant = (_last_sets.get(which, {}) as Dictionary).get(ability)
			var cell: Label = cells["%s:%s" % [ability, which]]
			cell.text = number(given)
			HudStyle.tint(cell, compared(given, figure) if given != null else &"text_dim")
			row.append(number(given))
		rows.append(" ".join(row))
	for which: String in CharSheet.ABILITY_SETS:
		(set_dots[which] as Dot).set_state(CharSheet.dot(sheet.ability_set_age(which)) if sheet != null else "never")
		(set_dots[which] as Dot).visible = (set_dots[which] as Dot).state in ["aging", "stale"]
	set_part("abilities", rows, dot_of(sheet, "abilities"))

	var xp: float = CharVitals.number(pools.get("xp"), -1.0)
	var xp_needed: float = vitals.xp_to_level() if vitals != null else -1.0
	var tp: float = vitals.travel_points() if vitals != null else -1.0
	var tp_needed: float = vitals.tp_to_level() if vitals != null else -1.0
	var renown: Variant = said.call("renown")
	var xp_now: Variant = live_or(xp, said.call("xp"))
	var xp_to: Variant = live_or(xp_needed, said.call("neededXp"))
	var tp_now: Variant = live_or(tp, said.call("tp"))
	var tp_to: Variant = live_or(tp_needed, said.call("neededTp"))
	var renown_words: String = "%s%s" % [text(renown), (" (%s wp)" % number(said.call("wp"))) if said.call("wp") != null else ""]
	var progress: PackedStringArray = [
		"Level %s" % (str(level) if level >= 0 else NONE),
		"XP %s · %s to level" % [number(xp_now), number(xp_to)],
		"TP %s · %s to level" % [number(tp_now), number(tp_to)],
		"Renown " + renown_words,
	]
	var xp_share: float = vitals.xp_progress() if vitals != null else -1.0
	show_progress("xp", xp_now, xp_to, xp_share, level)
	var tp_share: float = -1.0
	if tp_now is float or tp_now is int:
		if tp_to is float or tp_to is int:
			tp_share = float(tp_now) / maxf(float(tp_now) + float(tp_to), 1.0)
	show_progress("tp", tp_now, tp_to, tp_share, level)
	var gone: Dictionary = sheet.progress() if sheet != null else {}
	progress.append("Played %s · Session %s" % [text(gone.get("played")), text(gone.get("session"))])
	var hours: String = number(said.call("playedHours"))
	if hours != NONE:
		progress.append("Hours played " + hours)
	renown_label.text = renown_words
	renown_label.tooltip_text = renown_words if renown_words != NONE else ""
	HudStyle.tint(renown_label, &"text_dim" if renown_words == NONE else &"accent")
	put("progress", "Played", text(gone.get("played")) if hours == NONE else hours + " h")
	(values["progress"]["Played"] as Label).tooltip_text = text(gone.get("played")) if hours != NONE else ""
	put("progress", "Session", text(gone.get("session")))
	set_part("progress", progress, dot_of(sheet, "progress"))

	set_part("purse", ["Gold %s · Silver %s · Copper %s" % [number(said.call("gold")),
		number(said.call("silver")), number(said.call("copper"))]], dot_of(sheet, "purse"))
	purse_money.set_coins(said.call("gold"), said.call("silver"), said.call("copper"))

	var about_person: Dictionary = sheet.who() if sheet != null else {}
	var sensed: Dictionary = sheet.senses(modes) if sheet != null else {}
	var senses: Dictionary = sensed.get("perception", {})
	var war: Variant = (sheet.progress() if sheet != null else {}).get("war")
	var welcome: PackedStringArray = sheet.welcome() if sheet != null else PackedStringArray()
	var alert_from: String = str(sensed.get("alertness_from", ""))
	var alignment: String = text(sheet.alignment() if sheet != null else "")
	var citizen: String = text(said.call("citizen"))
	var fame: String = text(said.call("warFame"))
	var welcome_words: String = ", ".join(welcome) if not welcome.is_empty() else NONE
	alignment_label.text = alignment
	HudStyle.tint(alignment_label, &"text_dim" if alignment == NONE else &"text")
	citizenship_label.text = welcome_words if citizen == NONE else welcome_words + " · Citizenship " + citizen
	HudStyle.tint(citizenship_label, &"text_dim" if welcome_words == NONE and citizen == NONE else &"text")
	var person: PackedStringArray = [
		"Sex %s · Race %s" % [text(about_person.get("sex")), text(about_person.get("race"))],
		"Age %s" % text(CharSheet.age_words(about_person.get("age"))),
		"Height %s · Weight %s" % [text(about_person.get("height")), text(about_person.get("weight"))],
		"Vision %s · Hearing %s · Smell %s" % [signed(senses.get("vision")), signed(senses.get("hearing")),
			signed(senses.get("smell"))],
		"Alertness %s%s" % [text(sensed.get("alertness")), (" (from %s)" % alert_from) if not alert_from.is_empty() else ""],
		"Alignment %s" % alignment,
		"Welcome in %s" % welcome_words,
		"War %s" % text(war),
	]
	if citizen != NONE:
		person.append("Citizenship " + citizen)
	if fame != NONE:
		person.append("War fame " + fame)
	set_part("person", person, dot_of(sheet, "person"))
	put("person", "Vision", signed(senses.get("vision")))
	put("person", "Hearing", signed(senses.get("hearing")))
	put("person", "Smell", signed(senses.get("smell")))
	put("person", "War", text(war) if fame == NONE else "Fame " + fame)
	(values["person"]["War"] as Label).tooltip_text = text(war) if fame != NONE else ""
	if alert_words == NONE and sensed.get("alertness") != null:
		put("fight", "Alertness", text(sensed.get("alertness")))

	var sneak: String = modes.sneak_state() if modes != null else ""
	var climb: String = modes.climb_state() if modes != null else ""
	var known: Array[Dictionary] = []
	if sheet != null:
		known = sheet.languages()
	var tongues: PackedStringArray = []
	for language: Dictionary in known:
		tongues.append("%s%s %d" % ["▸" if bool(language["speaking"]) else "", language["name"], int(language["knowledge"])])
	var skill_values: Array = [["Speaking", text(said.call("language"))],
		["Languages", ", ".join(tongues) if not tongues.is_empty() else NONE], ["Swim", text(said.call("swim"))],
		["Climb", climb if not climb.is_empty() else NONE], ["Sneak", sneak if not sneak.is_empty() else NONE]]
	var skill_lines: PackedStringArray = []
	for pair: Array in skill_values:
		put("skills", str(pair[0]), str(pair[1]))
		skill_lines.append("%s %s" % pair)
	set_part("skills", skill_lines, dot_of(sheet, "skills"))

	set_part("effects", [listed(said.call("effects"))], dot_of(sheet, "effects"))
	put("effects", "Effects", listed(said.call("effects")))
	set_part("wounds", [listed(said.call("wounds"))], dot_of(sheet, "wounds"))
	put("wounds", "Wounds", listed(said.call("wounds")))

	var pounds: Variant = said.call("pounds")
	var comment: Variant = said.call("word")
	var comment_str: String = str(comment).strip_edges() if comment != null else ""
	var burden: String = "%s%s" % ["%s lb" % number(pounds) if pounds != null else NONE,
		(" · " + comment_str) if not comment_str.is_empty() else ""]
	set_part("burden", [burden], dot_of(sheet, "burden"))
	burden_pounds.text = "%s lb" % number(pounds) if pounds != null else NONE
	HudStyle.tint(burden_pounds, &"text_dim" if pounds == null else &"title")
	burden_comfort.text = comment_str
	burden_comfort.visible = not comment_str.is_empty()

	var needs: CharNeeds = sheet.needs if sheet != null else null
	for pair: Array in [["Hunger", "hungry", "Hungry"], ["Thirst", "thirsty", "Thirsty"]]:
		var told: int = needs.state(str(pair[1])) if needs != null else -1
		put("needs", str(pair[0]), NONE if told < 0 else str(pair[2]) if told == 1 else "Fine")
	say_freshness()

func show_progress(pool: String, now: Variant, to: Variant, share: float, level: int) -> void:
	var meter: Meter = meters[pool]
	meter.set_value(maxf(share, 0.0) * 100.0, 100.0)
	var words: String = number(now)
	if to is float or to is int:
		words += " · %s to %s" % [number(to), str(level + 1) if level >= 0 else "next"]
	var font: Font = meter.figures.get_theme_font(&"font")
	var font_size: int = meter.figures.get_theme_font_size(&"font_size")
	var wanted_x: float = ceilf(font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x) + 4.0
	meter.figures.clip_text = true
	meter.figures.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	meter.figures.custom_minimum_size.x = minf(wanted_x, 190.0)
	meter.tooltip_text = words
	meter.figures.tooltip_text = words if wanted_x > 190.0 else ""
	meter.figures.text = words

static func compared(given: Variant, now: Variant) -> StringName:
	if not (given is float or given is int) or not (now is float or now is int) or float(given) == float(now):
		return &"text"
	return &"good" if float(given) > float(now) else &"warning"

func put(id: String, key: String, words: String) -> void:
	var value: Label = (values.get(id, {}) as Dictionary).get(key)
	if value == null:
		return
	if value.text != words:
		value.text = words
	HudStyle.tint(value, &"text_dim" if words == "none" or words == NONE else &"text")

func show_portrait(profile: Dictionary, race: String) -> void:
	var chosen: Dictionary = profile.duplicate()
	if str(chosen.get("race", "")).is_empty():
		chosen["race"] = race
	var key: String = "%s|%s|%s|%s" % [chosen.get("race", ""), chosen.get("avatar_id", ""), chosen.get("sex", ""),
		chosen.get("class", "")]
	if key == _portrait_key:
		return
	_portrait_key = key
	portrait.call(&"set_profile", chosen)

static func lead_words(level: int, klass: String, race: String = "", subrace: String = "") -> String:
	var rank: PackedStringArray = []
	if level >= 0:
		rank.append("Level %d" % level)
	if not klass.is_empty():
		rank.append(klass.capitalize())
	var words: PackedStringArray = []
	if not rank.is_empty():
		words.append(" ".join(rank))
	if not race.is_empty():
		words.append(race + ((" (%s)" % subrace) if not subrace.is_empty() else ""))
	return " · ".join(words)

func stale_parts() -> PackedStringArray:
	var named: PackedStringArray = []
	for id: String in headings:
		if dot_state(id) in ["aging", "stale"]:
			named.append(str(headings[id]))
	return named

func say_freshness() -> void:
	var old: PackedStringArray = stale_parts()
	freshness_line.text = ("Out of date: %s" % ", ".join(old)) if not old.is_empty() else ""
	freshness_line.tooltip_text = freshness_line.text
	freshness_line.visible = not old.is_empty()
	_sync_foot_visibility()

func set_part(id: String, lines: PackedStringArray, freshness: String) -> void:
	texts[id] = "\n".join(lines)
	(dots[id] as Dot).set_state(freshness)
	(dots[id] as Dot).visible = freshness in ["aging", "stale"]

func part_text(id: String) -> String:
	return str(texts.get(id, ""))

func dot_state(id: String) -> String:
	return (dots[id] as Dot).state if dots.has(id) else "never"

static func dot_of(sheet: CharSheet, id: String) -> String:
	if sheet == null or not DOT_KEYS.has(id):
		return "never"
	return CharSheet.dot(sheet.age_of(PackedStringArray(DOT_KEYS[id])))

static func live_or(live: float, fallback: Variant) -> Variant:
	return live if live >= 0.0 else fallback

static func text(value: Variant) -> String:
	return str(value) if value != null and not str(value).is_empty() else NONE

static func signed(value: Variant) -> String:
	if value is float or value is int:
		var whole: int = int(value)
		return "+%d" % whole if whole > 0 else str(whole)
	return NONE

static func number(value: Variant) -> String:
	if not (value is float or value is int):
		return NONE
	var raw: String = str(int(round(float(value))))
	var neg: bool = raw.begins_with("-")
	if neg:
		raw = raw.substr(1)
	var out: String = ""
	for i: int in range(raw.length()):
		if i > 0 and (raw.length() - i) % 3 == 0:
			out += ","
		out += raw[i]
	return ("-" if neg else "") + out

static func percent(value: Variant) -> String:
	return "%s%%" % number(value) if (value is float or value is int) else NONE

static func listed(value: Variant) -> String:
	if not value is Array:
		return NONE
	var items: PackedStringArray = []
	for entry: Variant in value:
		var words: String = str(entry).strip_edges()
		if not words.is_empty():
			items.append(words)
	return ", ".join(items) if not items.is_empty() else "none"
