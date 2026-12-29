class_name StatusCorner
extends Control


const ROW: float = HudStyle.HIT
const ROW_GAP: float = HudStyle.GAP_ROW
const GROUP_GAP: float = HudStyle.GAP_GROUP
const LEAST_WIDTH: float = 240.0
const PROGRESS_HEIGHT: float = 4.0
const PROGRESS_GAP: float = 2.0
const PROGRESS_ROW: float = PROGRESS_HEIGHT * 2.0 + PROGRESS_GAP
const GAIN_GROUP: float = 0.5
const GAIN_HOLD: float = 2.0
const GAIN_FADE: float = 3.0
const PURSE_COIN_PX: int = 10

var system: SystemButtons
var modes: ModeBadges
var figures: StatsBar
var selection: VariablesLine
var gauges: GaugesRow = null
var troubles: EffectsStrip
var letters: Control
var notices: EffectNotices
var rows := Control.new()
var stat := StatPeek.new()
var progress_row := Control.new()
var xp_bar := XpBar.new()
var tp_bar := XpBar.new()
var xp_gain := HudStyle.text("", HudStyle.SMALL_SIZE)
var moments: CharMoments
var _gain: int = 0
var _gain_at: float = -INF
var purse_money := MoneyView.new()
var vitals: CharVitals
var sheet: CharSheet
var _top: float = 0.0
var _rest_top: float = INF
var _window_top: float = INF
var _left: float = 0.0
var _area := Rect2()
var _system_right: float = INF

func _init() -> void:
	HeldNodes.own(self)
	name = "StatusCorner"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	progress_row.name = "ProgressRow"
	progress_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	xp_bar.name = "XpBar"
	xp_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	tp_bar.name = "TpBar"
	tp_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	progress_row.add_child(xp_bar)
	progress_row.add_child(tp_bar)
	xp_gain.name = "XpGain"
	xp_gain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	xp_gain.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	xp_gain.clip_text = true
	xp_gain.visible = false
	HudStyle.follow(xp_gain, [&"font_color"], func(c: Control) -> Color: return HudStyle.ink(c, &"xp"))
	HudStyle.shadowed(xp_gain)
	purse_money.name = "PurseMoney"
	purse_money.font_px = HudStyle.TINY_SIZE
	purse_money.coin_px = PURSE_COIN_PX
	purse_money.alignment = BoxContainer.ALIGNMENT_END
	purse_money.add_theme_constant_override("separation", 2)
	HudStyle.on_theme(self, repaint)
	repaint()
	refresh_progress()
	refresh_purse()
	rows.name = "Rows"
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rows)
	add_child(stat)
	stat.shown_changed.connect(func(on: bool) -> void:
		rows.visible = not on
		place_stat())
	stat.minimum_size_changed.connect(place_stat)

func hold(system_row: SystemButtons, mode_words: ModeBadges, figure_row: StatsBar, picked: VariablesLine, trouble_column: EffectsStrip,
		mode_letters: Control, change_notices: EffectNotices, gauges_row: GaugesRow = null) -> void:
	system = system_row
	modes = mode_words
	figures = figure_row
	selection = picked
	gauges = gauges_row
	troubles = trouble_column
	letters = mode_letters
	notices = change_notices
	for row: Control in [troubles, letters, gauges, selection, modes, figures, progress_row, xp_gain, purse_money, notices, system]:
		if row == null:
			continue
		if row == letters and row.get_parent() != null:
			continue
		if row.get_parent() != null:
			row.get_parent().remove_child(row)
		rows.add_child(row)
	if selection != null and not selection.refreshed.is_connected(place_selection):
		selection.refreshed.connect(place_selection)

func bind(character_vitals: CharVitals, character_sheet: CharSheet) -> void:
	if vitals != null:
		if vitals.vitals_changed.is_connected(refresh_progress):
			vitals.vitals_changed.disconnect(refresh_progress)
		if vitals.status_changed.is_connected(refresh_progress):
			vitals.status_changed.disconnect(refresh_progress)
	if sheet != null and sheet.changed.is_connected(_on_sheet_changed):
		sheet.changed.disconnect(_on_sheet_changed)
	vitals = character_vitals
	sheet = character_sheet
	if vitals != null:
		vitals.vitals_changed.connect(refresh_progress)
		vitals.status_changed.connect(refresh_progress)
	if sheet != null:
		sheet.changed.connect(_on_sheet_changed)
	refresh_progress()
	refresh_purse()

func follow_moments(source: CharMoments) -> void:
	if moments != null and moments.experience_changed.is_connected(on_experience):
		moments.experience_changed.disconnect(on_experience)
	moments = source
	on_experience(0)
	if moments != null:
		moments.experience_changed.connect(on_experience)

func on_experience(change: int) -> void:
	if change <= 0 or moments == null or not is_instance_valid(moments.vitals):
		xp_gain.visible = false
		_gain = 0
		_gain_at = -INF
		return
	var now: float = moments.vitals.now()
	_gain = _gain + change if now >= _gain_at and now - _gain_at <= GAIN_GROUP else change
	_gain_at = now
	xp_gain.text = "+%s xp" % CharVitals.grouped(_gain)
	xp_gain.modulate.a = 1.0
	xp_gain.visible = progress_row.visible

func process_frame_work(delta: float) -> void:
	stat.process_frame_work(delta)
	if _gain <= 0:
		return
	if not is_instance_valid(moments.vitals):
		on_experience(0)
		return
	var age: float = moments.vitals.now() - _gain_at
	if age >= GAIN_HOLD + GAIN_FADE or age < 0.0:
		on_experience(0)
	elif age > GAIN_HOLD:
		xp_gain.modulate.a = 1.0 - (age - GAIN_HOLD) / GAIN_FADE

func repaint() -> void:
	var good: Color = HudStyle.ink(self, &"good")
	xp_bar.set_base_fill(HudStyle.ink(self, &"xp"))
	xp_bar.set_full_fill(good)
	tp_bar.set_base_fill(HudStyle.ink(self, &"mana").lerp(good, 0.35))
	tp_bar.set_full_fill(good)
	purse_money.tone = HudStyle.ink(self, &"text")
	refresh_purse()

func _on_sheet_changed(_section: String) -> void:
	refresh_purse()

func refresh_progress() -> void:
	if vitals == null:
		xp_bar.set_progress(-1.0)
		xp_bar.set_full(false)
		xp_bar.set_lacking_tp(false)
		HudStyle.game_info(xp_bar, "Experience not reported yet")
		tp_bar.set_progress(-1.0)
		tp_bar.set_full(false)
		HudStyle.game_info(tp_bar, "Travel points not reported yet")
		return
	xp_bar.set_progress(vitals.xp_progress())
	xp_bar.set_full(vitals.xp_to_level() == 0.0)
	xp_bar.set_lacking_tp(false)
	HudStyle.game_info(xp_bar, vitals.describe_xp())
	tp_bar.set_progress(vitals.tp_progress())
	tp_bar.set_full(vitals.tp_to_level() == 0.0)
	HudStyle.game_info(tp_bar, vitals.describe_tp())

func refresh_purse() -> void:
	if sheet != null:
		purse_money.set_coins(sheet.value("gold"), sheet.value("silver"), sheet.value("copper"))
	else:
		purse_money.set_coins(null, null, null)
	if _area.has_area() and modes != null and figures != null and system != null and selection != null:
		place_rows(_area, _system_right)

func place_selection() -> void:
	if selection == null or not selection.visible or not _area.has_area():
		return
	var width: float = clampf(_area.size.x, minf(LEAST_WIDTH, _area.size.x), _area.size.x)
	set_row(selection, _area.end.x, selection.position.y, selection.wanted_width(width), selection.size.y)

func place_rows(area: Rect2, system_right: float = INF) -> void:
	_area = area
	_system_right = system_right
	rows.size = size
	var right: float = area.end.x
	var width: float = clampf(area.size.x, minf(LEAST_WIDTH, area.size.x), area.size.x)
	var foot: float = area.end.y
	var widest: float = width
	var system_size: Vector2 = system.get_combined_minimum_size()
	var system_height: float = maxf(ROW, system_size.y)
	var row_right: float = right if is_inf(system_right) else system_right
	set_row(system, row_right, foot - system_height, system_size.x, system_height)
	if system.visible:
		foot = system.position.y - GROUP_GAP
		widest = maxf(widest, system_size.x - (row_right - right))
	var modes_width: float = modes.get_combined_minimum_size().x
	var purse_width: float = purse_money.get_combined_minimum_size().x
	figures.fit(width)
	var figures_width: float = figures.get_combined_minimum_size().x
	purse_money.visible = modes.visible
	set_row(purse_money, right, foot - ROW, purse_width, ROW)
	if purse_money.visible:
		foot = purse_money.position.y - ROW_GAP
		widest = maxf(widest, purse_width)
	progress_row.visible = modes.visible and figures.visible
	xp_gain.visible = progress_row.visible and _gain > 0
	if progress_row.visible:
		var progress_width: float = maxf(width, maxf(figures_width, modes_width))
		set_row(progress_row, right, foot - PROGRESS_ROW, progress_width, PROGRESS_ROW)
		xp_bar.position = Vector2.ZERO
		xp_bar.size = Vector2(progress_width, PROGRESS_HEIGHT)
		tp_bar.position = Vector2(0.0, PROGRESS_HEIGHT + PROGRESS_GAP)
		tp_bar.size = Vector2(progress_width, PROGRESS_HEIGHT)
		xp_gain.position = Vector2(progress_row.position.x, purse_money.position.y)
		xp_gain.size = Vector2(maxf(0.0, purse_money.position.x - GROUP_GAP - progress_row.position.x), ROW)
		foot = progress_row.position.y - ROW_GAP
	set_row(figures, right, foot - ROW, figures_width, ROW)
	if figures.visible:
		foot = figures.position.y - ROW_GAP
		widest = maxf(widest, figures_width)
	set_row(modes, right, foot - ROW, modes_width, ROW)
	if modes.visible:
		foot = modes.position.y - GROUP_GAP
		widest = maxf(widest, modes_width)
	var selection_height: float = maxf(ROW, selection.get_combined_minimum_size().y)
	if selection.visible:
		var selection_width: float = selection.wanted_width(width)
		set_row(selection, right, foot - selection_height, selection_width, selection_height)
	if gauges != null and gauges.visible:
		var gauges_foot: float = selection.position.y - ROW_GAP if selection.visible else foot
		var gauges_size: Vector2 = gauges.fit_size(width)
		set_row(gauges, right, gauges_foot - gauges_size.y, gauges_size.x, gauges_size.y)
	_rest_top = INF
	for row: Control in [system, modes, purse_money, progress_row, figures, selection, gauges]:
		if row != null and row.visible:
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
	var drawn: Array[Control] = [modes, purse_money, progress_row, figures]
	if letters != null and letters.get_parent() == rows:
		drawn.append(letters)
	for row: Control in drawn:
		if row != null and row.is_visible_in_tree():
			words = row.get_global_rect() if not words.has_area() else words.merge(row.get_global_rect())
	return words
