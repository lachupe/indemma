class_name MarkButton
extends Button

const RING: float = 6.0
const DOT: float = 2.8
const EYE_WIDE: float = 7.5
const EYE_HIGH: float = 4.2
const STROKE: float = 1.4
const STEPS: int = 12

var glyph: StringName = &""
var ink_token: StringName = &"text_dim"
var lit: bool = false
var struck: bool = false

func _init(drawn: StringName = &"") -> void:
	glyph = drawn
	HudStyle.bare_button(self, "", HudStyle.SMALL_SIZE)
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = Vector2(HudStyle.HIT, HudStyle.HIT)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER

func look(token: StringName, filled: bool, crossed: bool = false) -> void:
	ink_token = token
	lit = filled
	struck = crossed
	queue_redraw()

func _draw() -> void:
	var ink: Color = HudStyle.ink(self, ink_token)
	var centre: Vector2 = size * 0.5
	if glyph == &"record":
		draw_arc(centre, RING, 0.0, TAU, STEPS * 2, ink, STROKE, true)
		if lit:
			draw_circle(centre, DOT, ink)
		else:
			draw_arc(centre, DOT, 0.0, TAU, STEPS, ink, 1.0, true)
	elif glyph == &"eye":
		draw_polyline(eye_outline(centre), ink, STROKE, true)
		draw_circle(centre, DOT * 0.8, ink)
		if struck:
			draw_line(centre + Vector2(-EYE_HIGH, EYE_HIGH + 1.0), centre + Vector2(EYE_HIGH, -EYE_HIGH - 1.0), ink, STROKE, true)

func open_under(menu: PopupMenu) -> void:
	var rect: Rect2 = get_global_rect()
	WindowPlace.menu_at(menu, Vector2(rect.position.x, rect.end.y + 4.0))

static func eye_outline(centre: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()
	for side: float in [-1.0, 1.0]:
		for step: int in range(STEPS + 1):
			var along: float = float(step) / STEPS * 2.0 - 1.0
			points.append(centre + Vector2(-along * side * EYE_WIDE, side * EYE_HIGH * (1.0 - along * along)))
	return points
