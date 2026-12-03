class_name Meter
extends HBoxContainer

# A pool or a progress (docs/current/ui-style.md 10.2; the Fable review of 2026-12-03): a 6 px bar (radius 2, `bar_back`
# under the fill token) with its figures right of it ("94 / 120") and a state word after ("Hurt"). The one meter of the
# windows: the sheet's hit points, mana, moves, experience and travel points, a skill's and a trophy's knowledge.

## The bar's height and its least width.
const BAR_HEIGHT: float = 6.0
const BAR_LEAST: float = 48.0

var fill_token: StringName = &"accent"
var now: float = 0.0
var most: float = 0.0
var bar := Bar.new()
var figures := HudStyle.text("", HudStyle.SMALL_SIZE, &"text")
var word := HudStyle.text("", HudStyle.SMALL_SIZE, &"text_dim")

func _init(token: StringName = &"accent") -> void:
	name = "Meter"
	fill_token = token
	add_theme_constant_override("separation", HudStyle.GAP)
	bar.meter = self
	bar.custom_minimum_size = Vector2(BAR_LEAST, BAR_HEIGHT)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	figures.name = "Figures"
	figures.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	word.name = "Word"
	add_child(bar)
	add_child(figures)
	add_child(word)
	word.visible = false

## Shows `value` of `top` (an unknown `top` <= 0 shows the bar empty and the figure alone) and the state word.
func set_value(value: float, top: float, state_word: String = "") -> void:
	now = value
	most = top
	figures.text = ("%d / %d" % [roundi(value), roundi(top)]) if top > 0.0 else ("%d" % roundi(value))
	word.text = state_word
	word.visible = not state_word.is_empty()
	bar.queue_redraw()

## Shows a share given in percent (a skill's or a trophy's knowledge): the bar filled that far, "34 %" beside it.
func set_percent(percent: float, state_word: String = "") -> void:
	set_value(percent, 100.0, state_word)
	figures.text = "%d %%" % roundi(percent)

## The share filled, 0..1.
func share() -> float:
	return clampf(now / most, 0.0, 1.0) if most > 0.0 else 0.0

class Bar extends Control:
	var meter: Meter

	func _notification(what: int) -> void:
		if what == NOTIFICATION_THEME_CHANGED:
			queue_redraw()

	func _draw() -> void:
		var rect := Rect2(Vector2(0.0, roundf((size.y - Meter.BAR_HEIGHT) * 0.5)), Vector2(size.x, Meter.BAR_HEIGHT))
		draw_style(rect, HudStyle.ink(self, &"bar_back"))
		if meter != null and meter.share() > 0.0:
			draw_style(Rect2(rect.position, Vector2(roundf(rect.size.x * meter.share()), rect.size.y)),
				HudStyle.ink(self, meter.fill_token))

	func draw_style(rect: Rect2, colour: Color) -> void:
		var box := StyleBoxFlat.new()
		box.bg_color = colour
		box.set_corner_radius_all(2)
		draw_style_box(box, rect)
