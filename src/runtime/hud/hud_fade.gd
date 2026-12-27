class_name HudFade
extends StyleBox


const ROOM_ALPHA: float = 0.78
const LOG_ALPHA: float = 0.55
const CORNER_ALPHA: float = 0.16
const CORNER_GROUND_ALPHA: float = 0.85
const READER_ALPHA: float = 0.86
const GROUP_ALPHA: float = 0.75
const FIGHT_PILL_ALPHA: float = 0.62
const CENTRE_MOST: float = 0.08
const STEPS: int = 8

var colour: Color = Color(0.06, 0.05, 0.045, 0.5)
var anchor: Vector2 = Vector2.ZERO
var hold: Vector2 = Vector2(0.35, 0.45)
var reach: Vector2 = Vector2.ZERO
var pad: Vector2 = Vector2.ZERO
var bleed: bool = false

static func make(ground: Color, alpha: float, corner: Vector2, kept: Vector2 = Vector2(0.35, 0.45), margin: float = 8.0) -> HudFade:
	var box := HudFade.new()
	box.colour = Color(ground, alpha)
	box.anchor = corner
	box.hold = kept
	box.set_content_margin_all(margin)
	return box

func ground_rect(block: Rect2, screen: Rect2) -> Rect2:
	var left: float = block.position.x - (pad.x if anchor.x > 0.5 else 0.0)
	var right: float = block.end.x + (pad.x if anchor.x < 0.5 else 0.0)
	var top: float = block.position.y - (pad.y if anchor.y >= 0.5 else 0.0)
	var bottom: float = block.end.y + (pad.y if anchor.y <= 0.5 else 0.0)
	if bleed:
		left = screen.position.x if anchor.x < 0.5 else left
		right = screen.end.x if anchor.x > 0.5 else right
		top = screen.position.y if anchor.y < 0.5 else top
		bottom = screen.end.y if anchor.y > 0.5 else bottom
	return Rect2(left, top, right - left, bottom - top)

## `kept` -> how far along the fade that much of it is left (hold_keeping()): the same two or three values, asked for at every step.
static var _fallen: Dictionary[float, float] = {}

static func hold_keeping(share: float, kept: float) -> float:
	var u: float = 0.0
	if _fallen.has(kept):
		u = _fallen[kept]
	else:
		var low: float = 0.0
		var high: float = 1.0
		for step: int in range(24):
			var middle: float = (low + high) * 0.5
			if smoothstep(0.0, 1.0, middle) < 1.0 - kept:
				low = middle
			else:
				high = middle
		u = (low + high) * 0.5
		_fallen[kept] = u
	return clampf((share - u) / maxf(1.0 - u, 0.001), 0.0, 0.99)

static func falloff(t: float, kept: float) -> float:
	return 1.0 - smoothstep(kept, 1.0, clampf(t, 0.0, 1.0))

func colour_at(uv: Vector2) -> Color:
	var away: Vector2 = (uv - anchor).abs() / anchor.max(Vector2.ONE - anchor)
	var across: float = lerpf(reach.x, 1.0, falloff(away.x, hold.x))
	var down: float = lerpf(reach.y, 1.0, falloff(away.y, hold.y))
	return Color(colour, colour.a * across * down)

func _draw(to_canvas_item: RID, rect: Rect2) -> void:
	if colour.a <= 0.0 or not rect.has_area():
		return
	var step: Vector2 = rect.size / float(STEPS)
	for row: int in range(STEPS):
		for column: int in range(STEPS):
			var corners: Array[Vector2] = [Vector2(column, row), Vector2(column + 1, row), Vector2(column + 1, row + 1),
				Vector2(column, row + 1)]
			var points := PackedVector2Array()
			var colours := PackedColorArray()
			var any: bool = false
			for corner: Vector2 in corners:
				points.append(rect.position + corner * step)
				var shade: Color = colour_at(corner / float(STEPS))
				any = any or shade.a > 0.002
				colours.append(shade)
			if any:
				RenderingServer.canvas_item_add_polygon(to_canvas_item, points, colours)
