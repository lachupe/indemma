class_name MapClock
extends PanelContainer

var label: GameClockLabel
var moon := MoonFace.new()

func _init(shown: GameClockLabel = null) -> void:
	name = "MapClock"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	label = shown if shown != null else GameClockLabel.new()
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	row.add_child(label)
	row.add_child(moon)
	add_child(row)

func bind(clock: WorldClock) -> void:
	label.bind(clock)
	moon.bind(clock)

class MoonFace extends Control:
	const RADIUS: float = 5.0
	const STEPS: int = 16
	const THINNEST: float = 0.04
	const SET_ALPHA: float = 0.45

	var clock: WorldClock = null

	func _init() -> void:
		name = "Moon"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		visible = false

	func _get_minimum_size() -> Vector2:
		return Vector2.ONE * (RADIUS * 2.0 + 2.0)

	func bind(bound: WorldClock) -> void:
		clock = bound
		clock.changed.connect(refresh)
		refresh()

	func refresh() -> void:
		visible = clock != null and (clock.moon_level >= 0.0 or not clock.moon_phase.is_empty() or clock.moon_light > 0.0)
		modulate.a = 1.0 if clock != null and clock.moon_up else SET_ALPHA
		queue_redraw()

	func _draw() -> void:
		var centre: Vector2 = size * 0.5
		var full: float = clampf(clock.moon_fullness(), 0.0, 1.0)
		draw_arc(centre, RADIUS, 0.0, TAU, STEPS * 2, HudStyle.ink(self, &"text_dim"), 1.0, true)
		if full >= THINNEST:
			draw_colored_polygon(lit_outline(centre, full, clock.moon_waxing), HudStyle.ink(self, &"text"))

	static func lit_outline(centre: Vector2, full: float, waxing: bool) -> PackedVector2Array:
		var side: float = 1.0 if waxing else -1.0
		var points := PackedVector2Array()
		for step: int in range(STEPS + 1):
			var angle: float = PI * step / STEPS - PI * 0.5
			points.append(centre + Vector2(side * cos(angle), sin(angle)) * RADIUS)
		for step: int in range(STEPS - 1, 0, -1):
			var angle: float = PI * step / STEPS - PI * 0.5
			points.append(centre + Vector2(side * cos(angle) * (1.0 - 2.0 * full), sin(angle)) * RADIUS)
		return points
