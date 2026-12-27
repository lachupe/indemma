class_name HudCorners
extends Control


const CENTRE := Vector2(0.5, 0.47)
const CENTRE_AXES := Vector2(0.26, 0.28)
const CENTRE_SOFT: float = 0.15
const TAIL: float = 20.0
const TAIL_DOWN: float = 12.0
const CORNER_TAIL: float = 24.0
const KEPT_ACROSS: float = 0.7
const KEPT_DOWN: float = 0.9
const FRAME_PAD: float = 6.0
const FIGURES_HEAD: float = 8.0
const RIGHT_SIDE := Vector2(1.0, 0.5)
const LOG_TOP: float = 6.0
const SEAM_HOLD: float = 0.6
const CLOCK_TAIL: Vector2 = Vector2(18.0, 8.0)
const MAP_TAIL: Vector2 = Vector2(48.0, 40.0)
const STEPS: int = 24
const FINEST_STEP: float = 4.0

var hud: Hud
var shown: Array[Dictionary] = []
var _said: String = ""
var _seen: Array = []

func _init() -> void:
	name = "CornerGrounds"
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(_delta: float) -> void:
	FrameBudget.begin(&"hud.hud_corners")
	process_frame_work(_delta)
	FrameBudget.end(&"hud.hud_corners")

func process_frame_work(_delta: float) -> void:
	if hud == null:
		return
	var console: ConsolePanel = hud.console
	var lines: Rect2 = log_lines(console) if console != null else Rect2()
	var now: Array = [screen(), HudStyle.ink(self, &"surface_corner"), lines, console.log_alpha if console != null else 0.0,
		console.get_global_rect() if console != null and console.is_visible_in_tree() and not console.expanded else Rect2()]
	for block: Control in [hud.frame, hud.modes, hud.top_strip, hud.map_row]:
		now.append(block.get_global_rect() if block.is_visible_in_tree() else Rect2())
	now.append(hud.minimap.get_global_rect() if hud.minimap.is_visible_in_tree() and not hud.map_large else Rect2())
	now.append(hud.info.words_rect())
	now.append(hud.status_corner.figures_rect())
	if now != _seen:
		_seen = now
		refresh()

func refresh() -> void:
	var now: Array[Dictionary] = grounds()
	var said: String = ""
	for ground: Dictionary in now:
		said += str(ground["name"])
		for part: Dictionary in parts_of(ground):
			var box: HudFade = part["box"]
			said += "%s%s%s%s;" % [part["rect"], box.colour, box.hold, box.reach]
	if said != _said:
		_said = said
		shown = now
		queue_redraw()

func screen() -> Rect2:
	return Rect2(Vector2.ZERO, hud.screen if hud != null and hud.screen != Vector2.ZERO else get_viewport_rect().size)

func grounds() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	if hud == null:
		return list
	var area: Rect2 = screen()
	var frame_on: bool = hud.frame.is_visible_in_tree()
	var room: Rect2 = hud.info.words_rect()
	var room_on: bool = room.has_area()
	if frame_on or room_on:
		var frame: Rect2 = hud.frame.get_global_rect()
		var reach: float = maxf(frame.end.x + FRAME_PAD if frame_on else 0.0, room.end.x if room_on else 0.0)
		var across: float = HudFade.hold_keeping(reach / (reach + TAIL), KEPT_ACROSS)
		var foot: float = maxf(frame.end.y + UnitFrame.PAD if frame_on else 0.0, room.end.y if room_on else 0.0)
		add(list, &"top_left", Rect2(0.0, 0.0, reach, foot), Vector2.ZERO, HudFade.ROOM_ALPHA, across, -1.0, true)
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
	var figures: Rect2 = hud.status_corner.figures_rect()
	if figures.has_area():
		var block := Rect2(figures.position.x, figures.position.y - FIGURES_HEAD, area.end.x - figures.position.x, figures.size.y + FIGURES_HEAD)
		var across: float = HudFade.hold_keeping(block.size.x / (block.size.x + CORNER_TAIL), KEPT_ACROSS)
		var box: HudFade = HudStyle.corner_ground(self, RIGHT_SIDE, 0.0, HudFade.CORNER_GROUND_ALPHA,
			Vector2(across, HudFade.hold_keeping(block.size.y / (block.size.y + TAIL_DOWN * 2.0), KEPT_DOWN)), Vector2(CORNER_TAIL, TAIL_DOWN))
		list.append({"name": &"figures", "corner": RIGHT_SIDE, "block": block, "rect": box.ground_rect(block, area), "box": box})
	if hud.top_strip.status.is_visible_in_tree():
		var strip: Rect2 = hud.top_strip.get_global_rect()
		var parts: Array[Dictionary] = [top_right_part(strip.position.x, strip.end.y, CLOCK_TAIL)]
		if hud.minimap.is_visible_in_tree() and not hud.map_large and hud.map_corner.has_area():
			parts.append(top_right_part(hud.map_corner.position.x, hud.under_map(), MAP_TAIL))
		var whole: Rect2 = parts[0]["rect"]
		for part: Dictionary in parts:
			whole = whole.merge(part["rect"])
		list.append({"name": &"clock", "corner": Vector2(1.0, 0.0), "block": parts[0]["block"], "rect": whole, "box": parts[0]["box"],
			"parts": parts})
	return list

func top_right_part(left: float, foot: float, tail: Vector2) -> Dictionary:
	var area: Rect2 = screen()
	var block := Rect2(left, 0.0, area.end.x - left, foot)
	var box: HudFade = HudStyle.corner_ground(self, Vector2(1.0, 0.0), 0.0, HudFade.CORNER_GROUND_ALPHA,
		Vector2(HudFade.hold_keeping(block.size.x / (block.size.x + tail.x), KEPT_ACROSS),
		HudFade.hold_keeping(block.size.y / (block.size.y + tail.y), KEPT_DOWN)), tail)
	return {"block": block, "rect": box.ground_rect(block, area), "box": box}

static func parts_of(ground: Dictionary) -> Array[Dictionary]:
	if not ground.has("parts"):
		return [ground]
	return ground["parts"]

func add(list: Array[Dictionary], named: StringName, block: Rect2, corner: Vector2, alpha: float, across: float,
		reach_down: float, bleed: bool, tail: float = TAIL_DOWN) -> void:
	var open: bool = reach_down < 0.0
	var down: float = HudFade.hold_keeping(block.size.y / (block.size.y + tail), KEPT_DOWN) if open else SEAM_HOLD
	var box: HudFade = HudStyle.corner_ground(self, corner, 0.0 if open else minf(reach_down, 1.0), alpha, Vector2(across, down),
		Vector2(TAIL, tail if open else 0.0), bleed)
	list.append({"name": named, "corner": corner, "block": block, "rect": box.ground_rect(block, screen()), "box": box})

static func log_lines(console: ConsolePanel) -> Rect2:
	var shown_label: RichTextLabel = console.transcript
	var area: Rect2 = shown_label.get_global_rect()
	if console.live.visible:
		return area.merge(console.live.get_global_rect())
	var written: float = minf(float(shown_label.get_content_height()), area.size.y)
	if written <= 0.0 or shown_label.get_total_character_count() == 0:
		return Rect2()
	return Rect2(area.position.x, area.end.y - written, area.size.x, written)

func centre_cap(point: Vector2) -> float:
	var area: Rect2 = screen()
	var away: Vector2 = (point - area.size * CENTRE) / (area.size * CENTRE_AXES)
	return HudFade.CENTRE_MOST + smoothstep(1.0, 1.0 + CENTRE_SOFT, away.length())

func ground_alpha(ground: Dictionary, point: Vector2) -> float:
	return minf(shade_at(ground, point).a, centre_cap(point))

static func shade_at(ground: Dictionary, point: Vector2) -> Color:
	var parts: Array[Dictionary] = parts_of(ground)
	var first: HudFade = parts[0]["box"]
	var deepest := Color(first.colour, 0.0)
	for part: Dictionary in parts:
		var rect: Rect2 = part["rect"]
		if rect.has_area() and rect.grow(0.001).has_point(point):
			var box: HudFade = part["box"]
			var shade: Color = box.colour_at((point - rect.position) / rect.size)
			deepest = shade if shade.a >= deepest.a else deepest
	return deepest

static func grid_lines(ground: Dictionary, axis: int) -> PackedFloat32Array:
	var lines := PackedFloat32Array()
	for part: Dictionary in parts_of(ground):
		var rect: Rect2 = part["rect"]
		var steps: int = clampi(ceili(rect.size[axis] / FINEST_STEP), 1, STEPS)
		for step: int in range(steps + 1):
			lines.append(lerpf(rect.position[axis], rect.end[axis], float(step) / float(steps)))
	lines.sort()
	return lines

func alpha_at(point: Vector2) -> float:
	var clear: float = 1.0
	for ground: Dictionary in shown:
		clear *= 1.0 - ground_alpha(ground, point)
	return 1.0 - clear

func kept_clear() -> Array[Rect2]:
	return []

func _draw() -> void:
	FrameBudget.begin(&"draw.hud_corners")
	draw_timed()
	FrameBudget.end(&"draw.hud_corners")

func draw_timed() -> void:
	var kept: Dictionary[StringName, Geometry] = {}
	for ground: Dictionary in shown:
		if not (ground["rect"] as Rect2).has_area():
			continue
		var made: Geometry = geometry_of(ground)
		kept[ground["name"]] = made
		if not made.indices.is_empty():
			RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), made.indices, made.points, made.colours)
	geometries = kept

## One ground's triangles, kept until something they are made from changes (PERF.249): most steps change one ground, the room's
## words, and all of them were shaded again, 18 ms of every step on the laptop.
class Geometry:
	var made_for: Array = []
	var indices := PackedInt32Array()
	var points := PackedVector2Array()
	var colours := PackedColorArray()

## Ground name -> its triangles as last drawn; a ground no longer shown is let go.
var geometries: Dictionary[StringName, Geometry] = {}
## How many grounds were shaded anew since the start, for the test.
var shaded: int = 0

func geometry_of(ground: Dictionary) -> Geometry:
	var made_for: Array = [screen(), global_position]
	for part: Dictionary in parts_of(ground):
		var box: HudFade = part["box"]
		made_for.append_array([part["rect"], box.colour, box.anchor, box.hold, box.reach])
	var held: Geometry = geometries.get(ground["name"])
	if held != null and held.made_for == made_for:
		return held
	shaded += 1
	var made: Geometry = shade(ground)
	made.made_for = made_for
	return made

## The grid of a ground, each point shaded as shade_at() under centre_cap(). HudFade.colour_at() is one share across times one
## share down, so each is worked out once for a line of the grid and not for every point.
func shade(ground: Dictionary) -> Geometry:
	var made := Geometry.new()
	var across: PackedFloat32Array = grid_lines(ground, Vector2.AXIS_X)
	var down: PackedFloat32Array = grid_lines(ground, Vector2.AXIS_Y)
	var parts: Array[Dictionary] = parts_of(ground)
	var wide: int = across.size()
	var clear := Color((parts[0]["box"] as HudFade).colour, 0.0)
	var alphas := PackedFloat32Array()
	var points := PackedVector2Array()
	var colours := PackedColorArray()
	var indices := PackedInt32Array()
	alphas.resize(wide * down.size())
	points.resize(alphas.size())
	colours.resize(alphas.size())
	colours.fill(clear)
	for part: Dictionary in parts:
		var box: HudFade = part["box"]
		var over_x: PackedFloat32Array = shares(part, across, Vector2.AXIS_X)
		var over_y: PackedFloat32Array = shares(part, down, Vector2.AXIS_Y)
		for row: int in down.size():
			if over_y[row] < 0.0:
				continue
			var deep: float = box.colour.a * over_y[row]
			for column: int in wide:
				var alpha: float = deep * over_x[column]
				var index: int = row * wide + column
				if over_x[column] >= 0.0 and alpha >= alphas[index]:
					alphas[index] = alpha
					colours[index] = Color(box.colour, alpha)
	# The cap is above every alpha outside the middle's own oval.
	var area: Rect2 = screen()
	var oval: Vector2 = area.size * CENTRE_AXES * (1.0 + CENTRE_SOFT)
	var capped: bool = Rect2(area.size * CENTRE - oval, oval * 2.0).intersects(ground["rect"], true)
	for row: int in down.size():
		for column: int in wide:
			var index: int = row * wide + column
			var at := Vector2(across[column], down[row])
			points[index] = at - global_position
			if capped and alphas[index] > HudFade.CENTRE_MOST:
				alphas[index] = minf(alphas[index], centre_cap(at))
				colours[index] = Color(colours[index], alphas[index])
	for row: int in range(down.size() - 1):
		for column: int in range(wide - 1):
			var a: int = row * wide + column
			var d: int = a + wide
			if alphas[a] > 0.002 or alphas[a + 1] > 0.002 or alphas[d] > 0.002 or alphas[d + 1] > 0.002:
				indices.append(a)
				indices.append(a + 1)
				indices.append(d)
				indices.append(a + 1)
				indices.append(d + 1)
				indices.append(d)
	made.points = points
	made.colours = colours
	made.indices = indices
	return made

## A part's share of its shade at each of `lines` along `axis` (HudFade.colour_at()), or -1 for a line outside the part.
static func shares(part: Dictionary, lines: PackedFloat32Array, axis: int) -> PackedFloat32Array:
	var rect: Rect2 = part["rect"]
	var box: HudFade = part["box"]
	var held := PackedFloat32Array()
	held.resize(lines.size())
	held.fill(-1.0)
	if not rect.has_area():
		return held
	var within: Rect2 = rect.grow(0.001)
	var most: float = maxf(box.anchor[axis], 1.0 - box.anchor[axis])
	for index: int in lines.size():
		var line: float = lines[index]
		if line >= within.position[axis] and line < within.end[axis]:
			var away: float = absf((line - rect.position[axis]) / rect.size[axis] - box.anchor[axis]) / most
			held[index] = lerpf(box.reach[axis], 1.0, HudFade.falloff(away, box.hold[axis]))
	return held
