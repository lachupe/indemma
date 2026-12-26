class_name HighlightNotice
extends Control

signal told(words: String, colour: String)

# The notice of a level-3 Highlight (FEAT.43; a mark of attention 3, ImportantLog.noticed): the line said for a few seconds beside the
# player's frame, top left, so a tell, a PANIC, a bash or a poison is not missed while the eyes are on the world. A
# short row each, newest on top, in the Highlight's colour after a thin bar of it, with the HUD's soft shadow; each
# fades after LIFETIME seconds. The same line again counts up ("×2") rather than adding a row. At most MOST rows. No
# tooltip, and the pointer passes through to the world.

const LIFETIME: float = 4.0
const FADE: float = 0.6
## Brighter for this long at first.
const FLASH: float = 0.35
const MOST: int = 3
const ROW: float = 22.0
const BAR: float = 3.0
const BAR_GAP: float = 7.0
## How many characters of a line are said; a longer one ends in "…".
const LONGEST: int = 90

var lines: Array[Dictionary] = []
var _clock: float = 0.0
var _bold_font: FontVariation = null

func _init() -> void:
	name = "HighlightNotice"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)

func bold_face(base: Font) -> Font:
	if _bold_font == null or _bold_font.base_font != base:
		_bold_font = FontVariation.new()
		_bold_font.base_font = base
		_bold_font.variation_embolden = 0.55
	return _bold_font

func add(text: String, colour: String = "", duration: float = LIFETIME, bold: bool = false) -> void:
	var words: String = text.strip_edges()
	if words.is_empty():
		return
	told.emit(words, colour)
	if words.length() > LONGEST:
		words = words.substr(0, LONGEST - 1).strip_edges() + "…"
	var shade: Color = Color.from_string(colour, HudStyle.ink(null, &"text")) if not colour.is_empty() else HudStyle.ink(null, &"text")
	for line: Dictionary in lines:
		if line["text"] == words:
			line["count"] = int(line["count"]) + 1
			line["born"] = _clock
			line["colour"] = shade
			line["lifetime"] = duration
			line["bold"] = bold
			lines.erase(line)
			lines.append(line)
			queue_redraw()
			set_process(true)
			return
	lines.append({"text": words, "colour": shade, "born": _clock, "count": 1, "lifetime": duration, "bold": bold})
	while lines.size() > MOST:
		lines.pop_front()
	queue_redraw()
	set_process(true)

func clear() -> void:
	lines.clear()
	queue_redraw()
	set_process(false)

## The words of a row: the line, "×N" after it when it came again.
static func words_of(line: Dictionary) -> String:
	var text: String = str(line["text"])
	return text if int(line.get("count", 1)) <= 1 else "%s ×%d" % [text, int(line["count"])]

## Steps the rows' clock by `delta` seconds, letting the old ones go.
func advance(delta: float) -> void:
	_clock += delta
	var kept: Array[Dictionary] = []
	var animating: bool = false
	for line: Dictionary in lines:
		var lifetime: float = float(line.get("lifetime", LIFETIME))
		var age: float = _clock - float(line["born"])
		if lifetime <= 0.0 or age < lifetime:
			kept.append(line)
			if lifetime > 0.0 or age < FLASH:
				animating = true
	lines = kept
	queue_redraw()
	if not animating:
		set_process(false)

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(delta: float) -> void:
	FrameBudget.begin(&"hud.highlight_notice")
	process_frame_work(delta)
	FrameBudget.end(&"hud.highlight_notice")

func process_frame_work(delta: float) -> void:
	advance(delta)

## How tall the rows stand.
static func height_for(rows: int = MOST) -> float:
	return ROW * rows

func kept_clear() -> Array[Rect2]:
	var rows: Array[Rect2] = []
	if not lines.is_empty():
		rows.append(get_global_transform() * Rect2(0.0, 0.0, size.x, height_for(lines.size())))
	return rows

func _draw() -> void:
	FrameBudget.begin(&"draw.highlight_notice")
	draw_timed()
	FrameBudget.end(&"draw.highlight_notice")

func draw_timed() -> void:
	var base_font: Font = get_theme_default_font()
	var type: int = HudStyle.TITLE_SIZE
	var y: float = 0.0
	for index: int in range(lines.size() - 1, -1, -1):
		var line: Dictionary = lines[index]
		var font: Font = bold_face(base_font) if bool(line.get("bold", false)) else base_font
		var age: float = _clock - float(line["born"])
		var lifetime: float = float(line.get("lifetime", LIFETIME))
		var alpha: float = 1.0 if lifetime <= 0.0 else clampf((lifetime - age) / FADE, 0.0, 1.0)
		var colour: Color = line["colour"]
		if age < FLASH:
			colour = colour.lightened(0.35 * (1.0 - age / FLASH))
		colour.a *= alpha
		draw_rect(Rect2(0.0, y + 4.0, BAR, ROW - 8.0), colour)
		var baseline: float = y + (ROW + font.get_ascent(type) - font.get_descent(type)) * 0.5
		var left: float = BAR + BAR_GAP
		var text: String = words_of(line)
		draw_string_outline(font, Vector2(left, baseline), text, HORIZONTAL_ALIGNMENT_LEFT, size.x - left, type, 4,
			Color(HudStyle.SHADOW, 0.6 * alpha))
		draw_string(font, Vector2(left, baseline), text, HORIZONTAL_ALIGNMENT_LEFT, size.x - left, type, colour)
		y += ROW
