class_name HudFade
extends StyleBox

# A HUD region's ground that fades out (docs/specs/hud-v1.md §3: "Room/output backgrounds are strongest at their
# upper-left text anchors and fade outward to the right and bottom. No box borders or uniform opaque rectangles in
# compact play"; §8: the effects' ground "strongest at the right text anchor and fades left/down"). The user,
# 2026-10-10: "There is no gradual window drawing", "lower right corner ... almost fully transparent, though text
# should appear", "Log window should also be almost transparent in Log mode", "All windows and bars should be
# attached to the window edges".
#
# A StyleBox, so a PanelContainer takes it as its "panel" and keeps its content margins: the colour at full
# strength in the `anchor` corner (0 or 1 on each axis: (0, 0) the upper left, (0, 1) the lower left, (1, 1) the
# lower right), held for `hold` of the way across and down, then easing to nothing at the far edges. Drawn as a
# grid of STEPS × STEPS quads with a colour at every corner, so the fade is smooth and nothing draws a straight edge.
#
# How strong each region's ground is lives here (the *_ALPHA constants), one place to tune "almost transparent":
# the user has not said how transparent "almost" is (TODO, HUD v1 second round, open question).

## The anchor's strength of each region's ground, over the palette's surface colour.
## The room card's ground at its left edge (FEAT HUD corner grounds: the user, 2026-11-12, "0.55 -> 0.78").
const ROOM_ALPHA: float = 0.78
## The log's ground in Log mode, only behind the written lines (the user, 2026-11-12: yes to 0.55).
const LOG_ALPHA: float = 0.55
const CORNER_ALPHA: float = 0.16
## A corner ground's strength in its screen corner (HudStyle.corner_ground()): the status line's block, the mode
## letters, the hero's name. The user, 2026-11-12: "We can make the HUD elements background darker. Gradually more
## dark and place most important things closer to the corners" (and FIX.453: "Yes, make them stand out").
const CORNER_GROUND_ALPHA: float = 0.85
const READER_ALPHA: float = 0.86
## A group member's flat ground, and the pills under the fight line and the Target/Door line (HUD corner grounds).
const GROUP_ALPHA: float = 0.75
const FIGHT_PILL_ALPHA: float = 0.62
const TARGET_PILL_ALPHA: float = 0.75
## The most ground, summed, anywhere inside the scene's centre (HudCorners.CENTRE): the view stays clear (FIX.300).
const CENTRE_MOST: float = 0.08
## Quads along each axis.
const STEPS: int = 8

## The colour at the anchor, alpha included.
var colour: Color = Color(0.06, 0.05, 0.045, 0.5)
## The corner the ground is strongest in, each axis 0 or 1.
var anchor: Vector2 = Vector2.ZERO
## How much of the way across (x) and down (y) the full strength holds before it eases out.
var hold: Vector2 = Vector2(0.35, 0.45)
## The share of the strength left at the far edge on each axis: 0 eases out to nothing (the default), 0.6 keeps
## 60% there, so a ground can grow darker toward its corner without leaving its far side bare.
var reach: Vector2 = Vector2.ZERO
## How far the ground reaches past its block on the sides away from its corner, in pixels: the tail it eases out in.
var pad: Vector2 = Vector2.ZERO
## Whether the ground runs on to the screen's edges on its corner's sides, so that no edge of it starts inside the
## screen (the hero's name had one, x≈110).
var bleed: bool = false

static func make(ground: Color, alpha: float, corner: Vector2, kept: Vector2 = Vector2(0.35, 0.45), margin: float = 8.0) -> HudFade:
	var box := HudFade.new()
	box.colour = Color(ground, alpha)
	box.anchor = corner
	box.hold = kept
	box.set_content_margin_all(margin)
	return box

## The rect the ground covers for a block at `block` on a screen of `screen`: grown by `pad` away from the anchor and,
## bleeding, out to the screen's edges toward it.
func ground_rect(block: Rect2, screen: Rect2) -> Rect2:
	var left: float = block.position.x - (pad.x if anchor.x > 0.5 else 0.0)
	var right: float = block.end.x + (pad.x if anchor.x < 0.5 else 0.0)
	var top: float = block.position.y - (pad.y if anchor.y > 0.5 else 0.0)
	var bottom: float = block.end.y + (pad.y if anchor.y < 0.5 else 0.0)
	if bleed:
		left = screen.position.x if anchor.x < 0.5 else left
		right = screen.end.x if anchor.x > 0.5 else right
		top = screen.position.y if anchor.y < 0.5 else top
		bottom = screen.end.y if anchor.y > 0.5 else bottom
	return Rect2(left, top, right - left, bottom - top)

## The hold that keeps `kept` of the strength at `share` of the way from the anchor (0..1): what a ground needs so
## that its block's farthest words still stand on enough of it.
static func hold_keeping(share: float, kept: float) -> float:
	# smoothstep(u) = 1 - kept, solved by bisection (u in 0..1).
	var low: float = 0.0
	var high: float = 1.0
	for step: int in range(24):
		var middle: float = (low + high) * 0.5
		if smoothstep(0.0, 1.0, middle) < 1.0 - kept:
			low = middle
		else:
			high = middle
	var u: float = (low + high) * 0.5
	return clampf((share - u) / maxf(1.0 - u, 0.001), 0.0, 0.99)

## The strength at `t` of the way from the anchor (0) to the far edge (1) on an axis held for `kept` of it.
static func falloff(t: float, kept: float) -> float:
	return 1.0 - smoothstep(kept, 1.0, clampf(t, 0.0, 1.0))

## The colour at the point `uv` of the box (0..1 each way from its upper left).
func colour_at(uv: Vector2) -> Color:
	var away := Vector2(absf(uv.x - anchor.x), absf(uv.y - anchor.y))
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
