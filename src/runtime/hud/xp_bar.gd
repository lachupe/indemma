class_name XpBar
extends Control

# How far the character is through the current level, as a hairline under the player's frame
# (UnitFrame), a few pixels high. Tenths of the level are notched so that progress reads at a
# glance. It takes no pointer: the frame around it carries the figures in its tooltip
# (CharVitals.describe_xp()), which says honestly where the count starts -- the level's own start
# where MUME's figures gave it (MMapper.Char.Level) or a level-up was watched, otherwise the lowest
# figure seen at this level, remembered per character across sessions (FIX.14,
# profile_xp_floors.gd) -- and the travel points. The fill turns reddish while the experience for
# the next level is there and the travel points are not (CharVitals.lacks_tp()): the user, "TPs are
# also needed and may change the colour of the xp bar if the char lacks TPs, to reddish or so".

const FILL := Color(0.80, 0.66, 0.26)
const LACKING_TP := Color(0.78, 0.36, 0.28)

var progress: float = -1.0
var fill := FILL
## True while the character lacks only travel points for the next level.
var lacking_tp: bool = false

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

## `value` is 0..1 through the level, or negative when it is not known.
func set_progress(value: float) -> void:
	if not is_equal_approx(value, progress):
		progress = value
		queue_redraw()

## Reddish while the character lacks only travel points for the next level.
func set_lacking_tp(lacking: bool) -> void:
	if lacking != lacking_tp:
		lacking_tp = lacking
		fill = LACKING_TP if lacking else FILL
		queue_redraw()

func _draw() -> void:
	var area := Rect2(Vector2.ZERO, size)
	draw_rect(area, Color(0.0, 0.0, 0.0, 0.6))
	if progress >= 0.0:
		draw_rect(Rect2(area.position, Vector2(area.size.x * clampf(progress, 0.0, 1.0), area.size.y)), fill)
	for tick: int in range(1, 10):
		var x: float = roundf(area.size.x * tick / 10.0)
		draw_line(Vector2(x, 0.0), Vector2(x, area.size.y), Color(0, 0, 0, 0.6), 1.0)
