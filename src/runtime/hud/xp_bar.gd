class_name XpBar
extends Control


const FILL := Color(0.80, 0.66, 0.26)
const LACKING_TP := Color(0.78, 0.36, 0.28)

var progress: float = -1.0
var base_fill := FILL
var full_fill := FILL
var fill := FILL
var full: bool = false
var lacking_tp: bool = false
var ticks: int = 10

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func set_base_fill(colour: Color) -> void:
	if base_fill != colour:
		base_fill = colour
		_sync_fill()

func set_full_fill(colour: Color) -> void:
	if full_fill != colour:
		full_fill = colour
		_sync_fill()

func set_full(value: bool) -> void:
	if full != value:
		full = value
		_sync_fill()

func set_progress(value: float) -> void:
	if not is_equal_approx(value, progress):
		progress = value
		queue_redraw()

func set_lacking_tp(lacking: bool) -> void:
	if lacking != lacking_tp:
		lacking_tp = lacking
		_sync_fill()

func _sync_fill() -> void:
	var next_fill: Color = LACKING_TP if lacking_tp else (full_fill if full else base_fill)
	if fill != next_fill:
		fill = next_fill
		queue_redraw()

func _draw() -> void:
	var area := Rect2(Vector2.ZERO, size)
	draw_rect(area, Color(0.0, 0.0, 0.0, 0.6))
	if progress >= 0.0:
		draw_rect(Rect2(area.position, Vector2(area.size.x * clampf(progress, 0.0, 1.0), area.size.y)), fill)
	for tick: int in range(1, ticks):
		var x: float = roundf(area.size.x * tick / float(ticks))
		draw_line(Vector2(x, 0.0), Vector2(x, area.size.y), Color(0, 0, 0, 0.6), 1.0)
