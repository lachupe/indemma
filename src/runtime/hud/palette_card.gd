class_name PaletteCard
extends BaseButton

const DESIGN := Vector2(260.0, 256.0)
const WINDOW := Rect2(12.0, 10.0, 236.0, 194.0)
const INSET: float = 10.0
const ROWS: PackedStringArray = ["a long sword", "a wooden shield", "a loaf of bread", "a cloak of fine wool"]
const ROW_NOTES: PackedStringArray = ["wielded", "worn", "", "torn"]
const ROW_NOTE_TOKENS: Array[StringName] = [&"text_dim", &"text_dim", &"text_dim", &"warning"]
const PICKED_ROW: int = 1
const BARS: Dictionary[StringName, float] = {&"hp": 0.72, &"mana": 0.45, &"moves": 0.9}
const WORDS: Dictionary[String, StringName] = {"standing": &"text", "fighting": &"danger", "hasted": &"good", "hungry": &"warning"}

var palette: StringName = &""
var _inks: Dictionary[StringName, Color] = {}


static func of(which: StringName, width: float = DESIGN.x) -> PaletteCard:
	var card := PaletteCard.new()
	card.show_palette(which)
	card.set_width(width)
	return card


func _init() -> void:
	toggle_mode = true
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	toggled.connect(func(_on: bool) -> void: queue_redraw())
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	resized.connect(queue_redraw)


func show_palette(which: StringName) -> void:
	palette = which
	name = "PaletteCard_" + String(which)
	_inks = UiTheme.palette(which)
	tooltip_text = UiTheme.label(which)
	queue_redraw()


func set_width(width: float) -> void:
	custom_minimum_size = Vector2(width, roundf(width * DESIGN.y / DESIGN.x))


func ink(token: StringName) -> Color:
	return _inks.get(token, Color.MAGENTA)


func unit() -> float:
	return minf(size.x / DESIGN.x, size.y / DESIGN.y)


func _draw() -> void:
	var k: float = unit()
	var origin := ((size - DESIGN * k) / 2.0).round()
	var font: Font = get_theme_default_font()
	var card := Rect2(origin, (DESIGN * k).round())
	draw_rect(card, Color(ink(&"surface_window"), 1.0))
	_draw_window(origin, k, font)
	_centred(font, origin + Vector2(0.0, 228.0) * k, DESIGN.x * k, UiTheme.label(palette), 15.0 * k, ink(&"title"))
	_centred(font, origin + Vector2(0.0, 244.0) * k, DESIGN.x * k, UiTheme.note(palette), 10.0 * k, ink(&"text_dim"))
	if button_pressed:
		draw_rect(card.grow(-1.0), ink(&"focus"), false, 2.0)
		var mark := card.position + Vector2(card.size.x - 14.0 * k, 14.0 * k)
		draw_circle(mark, 8.0 * k, ink(&"focus"))
		_centred(font, mark + Vector2(-8.0, 4.0) * k, 16.0 * k, "✓", 11.0 * k, Color(ink(&"surface_window"), 1.0))
	else:
		draw_rect(card, ink(&"focus") if is_hovered() and not disabled else ink(&"outline"), false, 1.0)


func _draw_window(origin: Vector2, k: float, font: Font) -> void:
	var window := Rect2(origin + WINDOW.position * k, WINDOW.size * k)
	draw_rect(window, ink(&"surface_window"))
	draw_rect(window, ink(&"outline"), false, 1.0)
	var left: float = window.position.x + INSET * k
	var right: float = window.end.x - INSET * k
	var wide: float = right - left
	var top: float = origin.y
	_words(font, Vector2(left, top + 32.0 * k), wide, "Inventory", 13.0 * k, ink(&"title"))
	_words(font, Vector2(left, top + 32.0 * k), wide, "×", 12.0 * k, ink(&"text_dim"), HORIZONTAL_ALIGNMENT_RIGHT)
	draw_rect(Rect2(left, top + 40.0 * k, wide, 1.0), ink(&"rule"))
	_words(font, Vector2(left, top + 54.0 * k), wide, "CARRIED", 8.0 * k, ink(&"text_dim"))
	for index: int in range(ROWS.size()):
		var baseline: float = top + (70.0 + 16.0 * index) * k
		if index == PICKED_ROW:
			draw_rect(Rect2(left - 6.0 * k, baseline - 11.0 * k, wide + 12.0 * k, 15.0 * k), ink(&"row_picked"))
		_words(font, Vector2(left, baseline), wide, ROWS[index], 10.0 * k, ink(&"text"))
		_words(font, Vector2(left, baseline), wide, ROW_NOTES[index], 8.0 * k, ink(ROW_NOTE_TOKENS[index]), HORIZONTAL_ALIGNMENT_RIGHT)
	var bar_top: float = top + 128.0 * k
	for token: StringName in BARS:
		var track := Rect2(left, bar_top, wide, 5.0 * k)
		draw_rect(track, ink(&"bar_back"))
		draw_rect(Rect2(track.position, Vector2(track.size.x * BARS[token], track.size.y)), ink(token))
		bar_top += 9.0 * k
	var x: float = left
	for word: String in WORDS:
		_words(font, Vector2(x, top + 166.0 * k), wide, word, 9.0 * k, ink(WORDS[word]))
		x += font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1.0, _size(9.0 * k)).x + 8.0 * k
	var drop := Rect2(right - 48.0 * k, top + 176.0 * k, 48.0 * k, 18.0 * k)
	var wear := Rect2(drop.position.x - 52.0 * k, drop.position.y, 46.0 * k, drop.size.y)
	_draw_button(font, wear, "Wear", &"outline", k)
	_draw_button(font, drop, "Drop", &"focus", k)


func _draw_button(font: Font, box: Rect2, words: String, edge: StringName, k: float) -> void:
	draw_rect(box, ink(&"button"))
	draw_rect(box, ink(edge), false, 1.0)
	_centred(font, box.position + Vector2(0.0, 12.5 * k), box.size.x, words, 9.0 * k, ink(&"text"))


func _size(points: float) -> int:
	return maxi(1, roundi(points))


func _words(font: Font, baseline: Vector2, width: float, words: String, points: float, colour: Color,
		align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(font, baseline.round(), words, align, width, _size(points), colour)


func _centred(font: Font, baseline: Vector2, width: float, words: String, points: float, colour: Color) -> void:
	_words(font, baseline, width, words, points, colour, HORIZONTAL_ALIGNMENT_CENTER)
