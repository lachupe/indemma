class_name GearButton
extends Button

# The small muted gear at the far left of the prompt line that opens the Log & Transcript settings (FEAT.57, decision
# 1). Drawn rather than a glyph, which the monospace font may not have: eight teeth round a ring, in the dim text
# colour, the accent while the pointer is on it. A click only; no key.

const SIDE: float = 14.0
const TEETH: int = 8

func _init() -> void:
	flat = true
	focus_mode = Control.FOCUS_NONE
	# Drawn SIDE large in the middle of a HudStyle.HIT target (FIX.452).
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
	draw_circle(centre, ring, colour)
	draw_circle(centre, ring * 0.42, Color(HudStyle.ink(null, &"surface_dense"), 0.9))
