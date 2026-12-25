class_name StatusCorner
extends Control


const ROW: float = HudStyle.HIT
const ROW_GAP: float = HudStyle.GAP_ROW
const GROUP_GAP: float = HudStyle.GAP_GROUP
const LEAST_WIDTH: float = 240.0

var system: SystemButtons
var modes: ModeBadges
var figures: StatsBar
var selection: VariablesLine
var troubles: EffectsStrip
var letters: Control
var notices: EffectNotices
var rows := Control.new()
var stat := StatPeek.new()
var rule: Control = HudStyle.rule()
var _top: float = 0.0
var _rest_top: float = INF
var _window_top: float = INF
var _left: float = 0.0
var _area := Rect2()

func _init() -> void:
	HeldNodes.own(self)
	name = "StatusCorner"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.name = "FiguresRule"
	rule.size_flags_horizontal = Control.SIZE_FILL
	rows.name = "Rows"
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rows)
	add_child(stat)
	stat.shown_changed.connect(func(on: bool) -> void:
		rows.visible = not on
		place_stat())
	stat.minimum_size_changed.connect(place_stat)

func hold(system_row: SystemButtons, mode_words: ModeBadges, figure_row: StatsBar, picked: VariablesLine, trouble_column: EffectsStrip,
		mode_letters: Control, change_notices: EffectNotices) -> void:
	system = system_row
	modes = mode_words
	figures = figure_row
	selection = picked
	troubles = trouble_column
	letters = mode_letters
	notices = change_notices
	for row: Control in [troubles, letters, selection, figures, rule, modes, notices, system]:
		if row == letters and row.get_parent() != null:
			continue
		if row.get_parent() != null:
			row.get_parent().remove_child(row)
		rows.add_child(row)
	if selection != null and not selection.refreshed.is_connected(place_selection):
		selection.refreshed.connect(place_selection)

func place_selection() -> void:
	if selection == null or not selection.visible or not _area.has_area():
		return
	var width: float = clampf(_area.size.x, minf(LEAST_WIDTH, _area.size.x), _area.size.x)
	set_row(selection, _area.end.x, selection.position.y, selection.wanted_width(width), selection.size.y)

func place_rows(area: Rect2) -> void:
	_area = area
	rows.size = size
	var right: float = area.end.x
	var width: float = clampf(area.size.x, minf(LEAST_WIDTH, area.size.x), area.size.x)
	var foot: float = area.end.y
	var widest: float = width
	var system_size: Vector2 = system.get_combined_minimum_size()
	var system_height: float = maxf(ROW, system_size.y)
	set_row(system, right, foot - system_height, system_size.x, system_height)
	if system.visible:
		foot = system.position.y - GROUP_GAP
		widest = maxf(widest, system_size.x)
	var modes_width: float = modes.get_combined_minimum_size().x
	set_row(modes, right, foot - ROW, modes_width, ROW)
	if modes.visible:
		foot = modes.position.y
		widest = maxf(widest, modes_width)
	figures.fit(width)
	var figures_width: float = figures.get_combined_minimum_size().x
	rule.visible = modes.visible and figures.visible
	if rule.visible:
		var rule_width: float = maxf(modes_width, figures_width)
		set_row(rule, right, foot - ROW_GAP - 1.0, rule_width, 1.0)
		foot = rule.position.y - ROW_GAP
	elif modes.visible:
		foot -= ROW_GAP
	set_row(figures, right, foot - ROW, figures_width, ROW)
	if figures.visible:
		foot = figures.position.y - GROUP_GAP
		widest = maxf(widest, figures_width)
	var selection_height: float = maxf(ROW, selection.get_combined_minimum_size().y)
	if selection.visible:
		var selection_width: float = selection.wanted_width(width)
		set_row(selection, right, foot - selection_height, selection_width, selection_height)
	_rest_top = INF
	for row: Control in [system, modes, rule, figures, selection]:
		if row.visible:
			_rest_top = minf(_rest_top, row.position.y)
	_window_top = _rest_top if selection.held_back or is_inf(_rest_top) else roundf(foot - selection_height)
	_left = right - widest

func place_upper(top_edge: float) -> void:
	var right: float = _area.end.x
	var width: float = _area.size.x
	var foot: float = trouble_foot()
	_area = Rect2(Vector2(_area.position.x, top_edge), Vector2(width, maxf(_area.end.y - top_edge, 0.0)))
	var column_top: float = _area.position.y
	var column_height: float = maxf(foot - column_top, ROW)
	troubles.max_rows = maxi(1, int((column_height + EffectsStrip.ROW_GAP) / (ROW + EffectsStrip.ROW_GAP)))
	troubles.position = Vector2(right - width, foot - column_height)
	troubles.size = Vector2(width, column_height)
	if troubles.visible and troubles.rows_used > 0:
		foot -= troubles.column_height() + ROW_GAP
	if letters != null and letters.get_parent() == rows:
		var letters_width: float = letters.get_combined_minimum_size().x
		set_row(letters, right, foot - ROW, letters_width, ROW)
		if letters.visible:
			foot = letters.position.y - ROW_GAP
			_left = minf(_left, right - letters_width)
	var notice_height: float = EffectNotices.MOST * EffectNotices.CRITICAL_ROW
	var notice_top: float = maxf(foot - notice_height, column_top)
	notices.position = Vector2(right - width, notice_top)
	notices.size = Vector2(width, maxf(foot - notice_top, ROW))
	_top = notices.position.y
	place_stat()

func place_stat() -> void:
	if not stat.visible:
		return
	var width: float = maxf(_area.end.x - _left, LEAST_WIDTH)
	stat.size = Vector2(width, 0.0)
	var height: float = minf(stat.get_combined_minimum_size().y, _area.size.y)
	stat.position = Vector2(roundf(_area.end.x - width), roundf(_area.end.y - height))
	stat.size = Vector2(width, height)

func set_row(row: Control, right: float, top: float, width: float, height: float) -> void:
	row.position = Vector2(roundf(right - width), roundf(top))
	row.size = Vector2(width, height)

func top() -> float:
	return _top

func window_top() -> float:
	return _window_top

func rest_top() -> float:
	return _rest_top

func trouble_foot() -> float:
	return minf(_area.end.y, _rest_top - GROUP_GAP)

func minimap_floor() -> float:
	var floor_y: float = trouble_foot() - ROW
	if stat.visible:
		floor_y = minf(floor_y, _area.end.y - stat.get_combined_minimum_size().y)
	return floor_y

func left() -> float:
	return _left

func words_rect() -> Rect2:
	var words: Rect2 = figures_rect()
	if stat.is_visible_in_tree() or system == null or not system.is_visible_in_tree():
		return words
	return words.merge(system.get_global_rect()) if words.has_area() else system.get_global_rect()

func figures_rect() -> Rect2:
	if stat.is_visible_in_tree():
		return stat.get_global_rect()
	var words := Rect2()
	var drawn: Array[Control] = [modes, figures]
	if letters != null and letters.get_parent() == rows:
		drawn.append(letters)
	for row: Control in drawn:
		if row != null and row.is_visible_in_tree():
			words = row.get_global_rect() if not words.has_area() else words.merge(row.get_global_rect())
	return words
