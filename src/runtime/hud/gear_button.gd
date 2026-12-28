class_name GearButton
extends Button

const SIDE: float = 14.0
const TEETH: int = 8
const HOLE: float = 0.42

func _init() -> void:
	flat = true
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = Vector2(HudStyle.HIT, HudStyle.HIT)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)

func _draw() -> void:
	var colour: Color = HudStyle.ink(null, &"accent") if is_hovered() else Color(HudStyle.ink(null, &"text_dim"), 0.8)
	var centre: Vector2 = size * 0.5
	var outer: float = SIDE * 0.5
	var ring: float = outer * 0.68
	for tooth: int in TEETH:
		var angle: float = TAU * float(tooth) / float(TEETH)
		var along := Vector2.from_angle(angle)
		var across := Vector2(-along.y, along.x) * outer * 0.2
		var inner_point: Vector2 = centre + along * ring * 0.8
		var outer_point: Vector2 = centre + along * outer
		draw_colored_polygon(PackedVector2Array([inner_point - across, outer_point - across, outer_point + across,
			inner_point + across]), colour)
	var hole: float = ring * HOLE
	draw_arc(centre, (ring + hole) * 0.5, 0.0, TAU, 24, colour, ring - hole, true)
