class_name StatusCorner
extends Control

# The lower right (docs/current/ui-style.md 13.1-13.2; docs/current/hud-and-input.md, "Lower right: effects, modes and
# figures"): one container that owns its rows and their order, right-aligned and bottom-anchored. Hud.layout() gives it
# one region (place()) and reads back where it begins (top(), left()) for the action block, the side panels and the
# windows; it never places the rows itself. Bottom up:
#
#   system     the system buttons (SystemButtons)
#              GAP_GROUP
#   modes      mood, spellcasting, alertness as bare words (ModeBadges.use_bare())
#              a rule (HudStyle.rule()), GAP_ROW either side
#   figures    OB · DB · PB (StatsBar)
#              GAP_GROUP
#   troubles   the troubles' column (EffectsStrip, ADR 0191), growing upward to the region's top, then folding into "+N"
#   letters    the mode letters, only until a command row takes them (ConsolePanel.set_prompt_flags())
#   notices    the change notices (EffectNotices), over the top of what stands; where the column is full they lie
#              over its top rows (they fade within seconds), so the column never gives up rows for them
#
# The stat peek (StatPeek, FEAT.479) is a panel this corner hosts in its region: while it shows, MUME's stat text stands
# on the region's right edge and bottom in place of the rows, which are hidden together (their holder, `rows`) and laid
# out as ever, so that they come back exactly where they stood, and nothing else of the HUD moves (top(), left() and
# rest_top() are the rows'). The ground follows the panel (words_rect()).
#
# A row that is hidden leaves no gap. Every row stands on the region's right edge. The container spans the HUD layer
# (its rows' rects are screen rects, as every other block of the HUD), takes no pointer and draws nothing itself; the
# corner's ground is HudCorners', drawn under words_rect().

const ROW: float = HudStyle.HIT
const ROW_GAP: float = HudStyle.GAP_ROW
const GROUP_GAP: float = HudStyle.GAP_GROUP
## The troubles' column and the notices are at least this wide, and at most the region's width.
const LEAST_WIDTH: float = 240.0

var system: SystemButtons
var modes: ModeBadges
var figures: StatsBar
var troubles: EffectsStrip
var letters: Control
var notices: EffectNotices
## The rows' one holder: hidden as a whole while the stat peek shows, each row's own `visible` untouched.
var rows := Control.new()
## MUME's `stat` in the corner (Peeks' row `stat`).
var stat := StatPeek.new()
## The one rule of the in-play HUD (guide 4.5): between the figures and the modes, while both show.
var rule: Control = HudStyle.rule()
var _top: float = 0.0
var _rest_top: float = INF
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

## Takes in the rows, in their drawing order: the column first, the notices and the buttons over it.
func hold(system_row: SystemButtons, mode_words: ModeBadges, figure_row: StatsBar, trouble_column: EffectsStrip,
		mode_letters: Control, change_notices: EffectNotices) -> void:
	system = system_row
	modes = mode_words
	figures = figure_row
	troubles = trouble_column
	letters = mode_letters
	notices = change_notices
	for row: Control in [troubles, letters, figures, rule, modes, notices, system]:
		# The letters stay where a command row already took them.
		if row == letters and row.get_parent() != null:
			continue
		if row.get_parent() != null:
			row.get_parent().remove_child(row)
		rows.add_child(row)

## Lays the rows out in `area`: its right edge and bottom are where the rows stand, its top the highest the troubles'
## column may reach, its width the most the column and the figures may take.
func place(area: Rect2) -> void:
	_area = area
	rows.size = size
	var right: float = area.end.x
	var width: float = clampf(area.size.x, minf(LEAST_WIDTH, area.size.x), area.size.x)
	var foot: float = area.end.y
	var widest: float = width
	# The system buttons, on the bottom.
	var system_size: Vector2 = system.get_combined_minimum_size()
	var system_height: float = maxf(ROW, system_size.y)
	set_row(system, right, foot - system_height, system_size.x, system_height)
	if system.visible:
		foot = system.position.y - GROUP_GAP
		widest = maxf(widest, system_size.x)
	# The modes over them.
	var modes_width: float = modes.get_combined_minimum_size().x
	set_row(modes, right, foot - ROW, modes_width, ROW)
	if modes.visible:
		foot = modes.position.y
		widest = maxf(widest, modes_width)
	# The figures, a rule between them and the modes.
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
	# The corner at rest ends here: the rows over it (troubles, letters, notices) come and go with the play.
	_rest_top = INF
	for row: Control in [system, modes, rule, figures]:
		if row.visible:
			_rest_top = minf(_rest_top, row.position.y)
	# The troubles' column: its foot here, the newest trouble there, reaching up to the region's top.
	var column_top: float = area.position.y
	troubles.size = Vector2(width, maxf(foot - column_top, ROW))
	troubles.position = Vector2(right - width, foot - troubles.size.y)
	troubles.max_rows = maxi(1, int((troubles.size.y + EffectsStrip.ROW_GAP) / (ROW + EffectsStrip.ROW_GAP)))
	if troubles.visible and troubles.rows_used > 0:
		foot -= troubles.column_height() + ROW_GAP
	# The mode letters, until the command row takes them.
	if letters != null and letters.get_parent() == rows:
		var letters_width: float = letters.get_combined_minimum_size().x
		set_row(letters, right, foot - ROW, letters_width, ROW)
		if letters.visible:
			foot = letters.position.y - ROW_GAP
			widest = maxf(widest, letters_width)
	# The change notices over what stands, lying over the column's top rows where it is full.
	var notice_height: float = EffectNotices.MOST * EffectNotices.CRITICAL_ROW
	var notice_top: float = maxf(foot - notice_height, column_top)
	notices.position = Vector2(right - width, notice_top)
	notices.size = Vector2(width, maxf(foot - notice_top, ROW))
	_top = notices.position.y
	_left = right - widest
	place_stat()

## The stat peek on the region's right edge and bottom, as wide as the rows' corner, as tall as its lines (the region at
## most: past that its first lines are cut, the newest at the foot).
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

## Where the corner begins from the top: the action block's, the side panels' and the windows' floor.
func top() -> float:
	return _top

## Where the corner's fixed rows begin from the top (the figures, the modes, the system buttons; not the troubles'
## column, the letters or the notices, which come and go with the play): the windows' floor (Hud.window_floor()), so
## that no open window moves when a trouble, a fight or a peek changes the corner (the review of 2026-12-03, A3). INF
## while none of them shows.
func rest_top() -> float:
	return _rest_top

## Where the corner begins from the left: the action block keeps clear of it.
func left() -> float:
	return _left

## What the corner's rows cover now, in the screen, for the corner's ground (HudCorners): the rows that show, and of
## the troubles' column only its used rows.
func words_rect() -> Rect2:
	if stat.is_visible_in_tree():
		return stat.get_global_rect()
	var words := Rect2()
	var drawn: Array[Control] = [system, modes, figures]
	if letters != null and letters.get_parent() == rows:
		drawn.append(letters)
	for row: Control in drawn:
		if row != null and row.is_visible_in_tree():
			words = row.get_global_rect() if not words.has_area() else words.merge(row.get_global_rect())
	if troubles != null and troubles.is_visible_in_tree() and troubles.rows_used > 0:
		var column: Rect2 = troubles.get_global_rect()
		var used := Rect2(column.position.x, column.end.y - troubles.column_height(), column.size.x, troubles.column_height())
		words = used if not words.has_area() else words.merge(used)
	return words
