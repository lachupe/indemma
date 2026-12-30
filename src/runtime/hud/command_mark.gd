class_name CommandMark
extends Control

const SIDE: float = 14.0
const SHOW_SECONDS: float = 3.0
const VIEW: float = 20.0
const RADIUS: float = 8.6
const RING_WIDTH: float = 1.6
const STROKE_WIDTH: float = 2.2
const CURVE_STEPS: int = 8
const TICK: PackedVector2Array = [Vector2(5.5, 10.5), Vector2(8.7, 13.7), Vector2(14.5, 7.0)]
const FALLING: PackedVector2Array = [Vector2(6.5, 6.5), Vector2(13.5, 13.5)]
const RISING: PackedVector2Array = [Vector2(6.5, 13.5), Vector2(13.5, 6.5)]
const CORNER_OUT: float = 0.35
const TOKENS: Dictionary[CommandPress.Outcome, StringName] = {
	CommandPress.Outcome.DONE: &"good", CommandPress.Outcome.REFUSED: &"danger",
	CommandPress.Outcome.DROPPED: &"text_dim", CommandPress.Outcome.UNCLEAR: &"partial",
}
const ANSWERED: Array[CommandPress.Outcome] = [CommandPress.Outcome.DONE, CommandPress.Outcome.REFUSED]

var outcome: CommandPress.Outcome = CommandPress.Outcome.FREE
var _fade: Tween = null

func _init() -> void:
	name = "CommandMark"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(SIDE, SIDE)
	size = custom_minimum_size
	visible = false
	HudStyle.on_theme(self, queue_redraw)

func sit_on_corner() -> void:
	z_index = 1
	anchor_left = 1.0
	anchor_right = 1.0
	anchor_top = 0.0
	anchor_bottom = 0.0
	offset_left = SIDE * (CORNER_OUT - 1.0)
	offset_right = SIDE * CORNER_OUT
	offset_top = -SIDE * CORNER_OUT
	offset_bottom = SIDE * (1.0 - CORNER_OUT)

static func has_mark(of: CommandPress.Outcome) -> bool:
	return TOKENS.has(of)

func show_outcome(to: CommandPress.Outcome) -> void:
	if _fade != null:
		_fade.kill()
		_fade = null
	outcome = to
	visible = has_mark(to)
	queue_redraw()

func flash(to: CommandPress.Outcome) -> void:
	show_outcome(to)
	if visible and is_inside_tree():
		_fade = create_tween()
		_fade.tween_interval(SHOW_SECONDS)
		_fade.tween_callback(show_outcome.bind(CommandPress.Outcome.FREE))

func strokes() -> Array[PackedVector2Array]:
	match outcome:
		CommandPress.Outcome.DONE:
			return [TICK]
		CommandPress.Outcome.UNCLEAR:
			var hook: PackedVector2Array = [Vector2(7.3, 7.8)]
			_bend(hook, Vector2(7.3, 4.6), Vector2(12.7, 4.6), Vector2(12.7, 7.8))
			_bend(hook, Vector2(12.7, 9.7), Vector2(10.0, 9.7), Vector2(10.0, 11.9))
			return [hook, PackedVector2Array([Vector2(10.0, 14.3), Vector2(10.0, 14.6)])]
	return [FALLING, RISING]

static func _bend(into: PackedVector2Array, out_of: Vector2, towards: Vector2, end: Vector2) -> void:
	var start: Vector2 = into[-1]
	for step: int in range(1, CURVE_STEPS + 1):
		into.append(start.bezier_interpolate(out_of, towards, end, float(step) / CURVE_STEPS))

func _draw() -> void:
	if not has_mark(outcome):
		return
	var ink: Color = HudStyle.ink(self, TOKENS[outcome])
	var dark: Color = HudStyle.ink(self, &"surface_corner")
	var full: bool = outcome in ANSWERED
	var scaled: float = minf(size.x, size.y) / VIEW
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(scaled, scaled))
	var centre := Vector2(VIEW, VIEW) * 0.5
	draw_circle(centre, RADIUS, ink if full else Color(dark, 1.0), true, -1.0, true)
	draw_arc(centre, RADIUS, 0.0, TAU, 40, ink, RING_WIDTH, true)
	var line: Color = Color(dark, 1.0) if full else ink
	for stroke: PackedVector2Array in strokes():
		draw_polyline(stroke, line, STROKE_WIDTH, true)
		for end: Vector2 in [stroke[0], stroke[-1]] as Array[Vector2]:
			draw_circle(end, STROKE_WIDTH * 0.5, line, true, -1.0, true)
