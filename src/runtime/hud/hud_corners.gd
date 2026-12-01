class_name HudCorners
extends Control

# The HUD's corner grounds, one layer under every block of the HUD (FEAT.266 "HUD corner grounds"; the user,
# 2026-11-12: "We can make the HUD elements background darker. Gradually more dark and place most important things
# closer to the corners"). Each block over the world stands on a ground of the palette's `surface_corner`
# (HudStyle.corner_ground()) that is darkest in the block's own screen corner, runs on to the screen's edges there
# (bleed) and eases out toward the scene over a tail past the block:
#
# | Block                        | Corner | Alpha                  | Joins                                   |
# |------------------------------|--------|------------------------|-----------------------------------------|
# | Player frame and room card   | (0, 0) | 0.78 (ROOM_ALPHA)      | one ground for both, eases out below    |
# | Log lines (Log mode)         | (0, 1) | 0.55 (the Log setting) | only behind the written lines + 8       |
# | Command row, mode letters    | (0, 1) | 0.85                   | rises to the log's strength at its top  |
# | Lower right (effects, OB/DB/PB, mood, aliases, system) | (1, 1) | 0.85 | 80 px past its leftmost word  |
# | Clock strip (clock, glyphs)  | (1, 0) | 0.85                   | eases out below and left                |
#
# Each ground holds near its full strength across its block, at least KEPT_ACROSS of it at the farthest words, and
# eases out over its tail (decided by Fable, 2026-11-12: the farthest words keep `text` at 4.5:1 over daylight sand).
# Grounds that meet share their profile across, so a seam differs by no more than their alphas do (0.07). Inside the
# scene's centre (CENTRE, CENTRE_AXES) no ground passes HudFade.CENTRE_MOST: the view stays clear (FIX.300); words
# there rely on their glance outline (decided by Fable, 2026-11-12). The room card's ground is drawn here, not by
# the card, so that any shape of the card stands on the same ground. One ground per corner (the log over the command
# row is the one pair), and no two grounds overlap (FIX.489; the user, 2026-11-13: the player frame's ground and the
# room card's, each darkest at its own top, read as the corner "double-blackened"; one shared ground at the room's 0.78
# decided by Fable, 2026-11-14, until FIX.457 lets bare words stand without it). tests/hud_corners_smoke.gd holds the
# rules.

## The scene's centre, as shares of the screen: an ellipse no ground darkens.
const CENTRE := Vector2(0.5, 0.47)
const CENTRE_AXES := Vector2(0.26, 0.28)
## How far past the ellipse (in its radii) the cap eases back to none.
const CENTRE_SOFT: float = 0.15
## The tail past a block across, and down (or up), that a ground eases out in.
const TAIL: float = 48.0
const TAIL_DOWN: float = 24.0
## The lower right's tail past its leftmost word.
const CORNER_TAIL: float = 80.0
## The share of the anchor's strength left at a block's farthest words, across and down.
const KEPT_ACROSS: float = 0.7
const KEPT_DOWN: float = 0.9
## The player frame's ground past the frame's right edge, and the log's above its first written line.
const FRAME_PAD: float = 24.0
const LOG_TOP: float = 8.0
## Where a ground meets another at its far side (the command row under the log), it holds its full strength this share of
## the way and only then eases to the other's strength, so the words in it keep all of it.
const SEAM_HOLD: float = 0.6
const CLOCK_TAIL: Vector2 = Vector2(40.0, 12.0)
## Quads along each axis of a drawn ground.
const STEPS: int = 16

var hud: Hud
## The grounds as last drawn: {"name", "corner", "block", "rect", "box"} each.
var shown: Array[Dictionary] = []
var _said: String = ""
var _seen: Array = []

func _init() -> void:
	name = "CornerGrounds"
	mouse_filter = Control.MOUSE_FILTER_IGNORE

## Each frame only where something the grounds follow moved (blocks, written lines, the Log's setting, the palette).
func _process(_delta: float) -> void:
	if hud == null:
		return
	var console: ConsolePanel = hud.console
	var lines: Rect2 = log_lines(console) if console != null else Rect2()
	var now: Array = [screen(), HudStyle.ink(self, &"surface_corner"), lines, console.log_alpha if console != null else 0.0,
		console.get_global_rect() if console != null and console.is_visible_in_tree() and not console.expanded else Rect2()]
	for block: Control in [hud.frame, hud.info, hud.effects, hud.stats, hud.mode_row, hud.system, hud.modes, hud.game_clock, hud.menu]:
		now.append(block.get_global_rect() if block.is_visible_in_tree() else Rect2())
	if now != _seen:
		_seen = now
		refresh()

## Works the grounds out again from where the blocks stand and redraws them if anything changed.
func refresh() -> void:
	var now: Array[Dictionary] = grounds()
	var said: String = ""
	for ground: Dictionary in now:
		var box: HudFade = ground["box"]
		said += "%s%s%s%s%s;" % [ground["name"], ground["rect"], box.colour, box.hold, box.reach]
	if said != _said:
		_said = said
		shown = now
		queue_redraw()

func screen() -> Rect2:
	return Rect2(Vector2.ZERO, hud.screen if hud != null and hud.screen != Vector2.ZERO else get_viewport_rect().size)

## Every ground that shows now, worked out from the blocks' rects.
func grounds() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	if hud == null:
		return list
	var area: Rect2 = screen()
	# Top left: one ground under the player's frame and the room card below it (FIX.489: two read as a double).
	var frame_on: bool = hud.frame.visible
	var room_on: bool = hud.info.visible
	if frame_on or room_on:
		var frame: Rect2 = hud.frame.get_global_rect()
		var room: Rect2 = hud.info.get_global_rect()
		var reach: float = maxf(frame.end.x + FRAME_PAD if frame_on else 0.0, room.end.x if room_on else 0.0)
		var across: float = HudFade.hold_keeping(reach / (reach + TAIL), KEPT_ACROSS)
		var foot: float = room.end.y if room_on else frame.end.y + UnitFrame.PAD
		add(list, &"top_left", Rect2(0.0, 0.0, reach, foot), Vector2.ZERO, HudFade.ROOM_ALPHA, across, -1.0, true)
	# Bottom left: the command row and its letters, the written lines over it.
	var console: ConsolePanel = hud.console
	if console != null and console.visible and not console.expanded:
		var reach: float = console.get_global_rect().end.x
		var across: float = HudFade.hold_keeping(reach / (reach + TAIL), KEPT_ACROSS)
		var row_top: float = console.input_row.get_global_rect().position.y - 2.0
		var lines: Rect2 = log_lines(console)
		var log_on: bool = lines.has_area() and console.log_alpha > 0.0
		if log_on:
			add(list, &"log", Rect2(0.0, lines.position.y, reach, row_top - lines.position.y), Vector2(0.0, 1.0), console.log_alpha,
				across, -1.0, false, LOG_TOP)
		add(list, &"command", Rect2(0.0, row_top, reach, area.end.y - row_top), Vector2(0.0, 1.0), HudFade.CORNER_GROUND_ALPHA,
			across, console.log_alpha / HudFade.CORNER_GROUND_ALPHA if log_on else -1.0, true)
	# Bottom right: the status line's block, effects included, out to the corner.
	var words := Rect2()
	for block: Control in [hud.effects, hud.stats, hud.mode_row, hud.system, hud.modes]:
		if block != null and block.is_visible_in_tree() and block.get_parent() == hud.base:
			words = block.get_global_rect() if not words.has_area() else words.merge(block.get_global_rect())
	if words.has_area():
		var block := Rect2(words.position.x, words.position.y - 8.0, area.end.x - words.position.x, area.end.y - words.position.y + 8.0)
		var across: float = HudFade.hold_keeping(block.size.x / (block.size.x + CORNER_TAIL), KEPT_ACROSS)
		var box: HudFade = HudStyle.corner_ground(self, Vector2.ONE, 0.0, HudFade.CORNER_GROUND_ALPHA,
			Vector2(across, HudFade.hold_keeping(block.size.y / (block.size.y + TAIL_DOWN), KEPT_DOWN)), Vector2(CORNER_TAIL, TAIL_DOWN))
		list.append({"name": &"lower_right", "corner": Vector2.ONE, "block": block, "rect": box.ground_rect(block, area), "box": box})
	# Top right: the clock in the very corner and the menu's glyphs left of it.
	if hud.game_clock.is_visible_in_tree():
		var strip: Rect2 = hud.game_clock.get_global_rect().merge(hud.menu.get_global_rect())
		strip = Rect2(strip.position.x, 0.0, area.end.x - strip.position.x, strip.end.y)
		var box: HudFade = HudStyle.corner_ground(self, Vector2(1.0, 0.0), 0.0, HudFade.CORNER_GROUND_ALPHA,
			Vector2(HudFade.hold_keeping(strip.size.x / (strip.size.x + CLOCK_TAIL.x), KEPT_ACROSS),
			HudFade.hold_keeping(strip.size.y / (strip.size.y + CLOCK_TAIL.y), KEPT_DOWN)), CLOCK_TAIL)
		list.append({"name": &"clock", "corner": Vector2(1.0, 0.0), "block": strip, "rect": box.ground_rect(strip, area), "box": box})
	return list

## Adds a left-hand ground for `block`: its profile across held at `across` with the TAIL past it; down, kept at
## `reach_down` of its strength at the far side where it meets another ground there (a seam), or eased out over
## `tail` past the block where nothing meets it (`reach_down` < 0).
func add(list: Array[Dictionary], named: StringName, block: Rect2, corner: Vector2, alpha: float, across: float,
		reach_down: float, bleed: bool, tail: float = TAIL_DOWN) -> void:
	var open: bool = reach_down < 0.0
	var down: float = HudFade.hold_keeping(block.size.y / (block.size.y + tail), KEPT_DOWN) if open else SEAM_HOLD
	var box: HudFade = HudStyle.corner_ground(self, corner, 0.0 if open else minf(reach_down, 1.0), alpha, Vector2(across, down),
		Vector2(TAIL, tail if open else 0.0), bleed)
	list.append({"name": named, "corner": corner, "block": block, "rect": box.ground_rect(block, screen()), "box": box})

## Where the log's written lines stand, in the screen: they stand on the command row in Log mode (decided by Fable,
## 2026-11-12), so from the first line shown down to the row; nothing while nothing is written.
static func log_lines(console: ConsolePanel) -> Rect2:
	var shown_label: RichTextLabel = console.transcript
	var area: Rect2 = shown_label.get_global_rect()
	if console.live.visible:
		return area.merge(console.live.get_global_rect())
	var written: float = minf(float(shown_label.get_content_height()), area.size.y)
	if written <= 0.0 or shown_label.get_total_character_count() == 0:
		return Rect2()
	return Rect2(area.position.x, area.end.y - written, area.size.x, written)

## The most ground allowed at `point`: CENTRE_MOST inside the scene's centre, easing back to no cap past it.
func centre_cap(point: Vector2) -> float:
	var area: Rect2 = screen()
	var away: Vector2 = (point - area.size * CENTRE) / (area.size * CENTRE_AXES)
	return HudFade.CENTRE_MOST + smoothstep(1.0, 1.0 + CENTRE_SOFT, away.length())

## The strength of `ground` at `point` in the screen, capped by the centre.
func ground_alpha(ground: Dictionary, point: Vector2) -> float:
	var rect: Rect2 = ground["rect"]
	if not rect.grow(0.001).has_point(point):
		return 0.0
	var box: HudFade = ground["box"]
	return minf(box.colour_at((point - rect.position) / rect.size).a, centre_cap(point))

## All the grounds together at `point`, as one alpha (each laid over the others).
func alpha_at(point: Vector2) -> float:
	var clear: float = 1.0
	for ground: Dictionary in shown:
		clear *= 1.0 - ground_alpha(ground, point)
	return 1.0 - clear

func _draw() -> void:
	for ground: Dictionary in shown:
		var rect: Rect2 = ground["rect"]
		var box: HudFade = ground["box"]
		if not rect.has_area():
			continue
		# One draw call a ground: the grid's points once each, the squares with anything to show as triangles.
		var step: Vector2 = rect.size / float(STEPS)
		var points := PackedVector2Array()
		var colours := PackedColorArray()
		for row: int in range(STEPS + 1):
			for column: int in range(STEPS + 1):
				var corner := Vector2(column, row)
				var at: Vector2 = rect.position + corner * step
				var shade: Color = box.colour_at(corner / float(STEPS))
				shade.a = minf(shade.a, centre_cap(at))
				points.append(at - global_position)
				colours.append(shade)
		var indices := PackedInt32Array()
		for row: int in range(STEPS):
			for column: int in range(STEPS):
				var a: int = row * (STEPS + 1) + column
				var b: int = a + 1
				var d: int = a + STEPS + 1
				var c: int = d + 1
				if colours[a].a > 0.002 or colours[b].a > 0.002 or colours[c].a > 0.002 or colours[d].a > 0.002:
					indices.append_array([a, b, d, b, c, d])
		if not indices.is_empty():
			RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), indices, points, colours)
