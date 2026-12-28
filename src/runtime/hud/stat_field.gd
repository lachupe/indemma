class_name StatField
extends Control

const LINE: float = HudStyle.HIT * 0.5
const PAD: float = 1.0
const OUTLINE: int = 2
const DIGITS: int = 10

var rows: PackedStringArray = ["", ""]
var inks: Array[StringName] = [&"text", &"text"]
var card_words := Label.new()
var card_layer := PinnedCard.new(self, "Explanation", card_words)
var card: PanelContainer = card_layer.panel

func _init() -> void:
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	set_meta(HudStyle.GAME_INFO, true)
	card_words.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	card_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card_words.custom_minimum_size.x = HudStyle.HELP_WIDTH
	HudStyle.tint(card_words, &"text")
	card_layer.opened.connect(explain)
	add_child(card_layer)
	HudStyle.on_theme(self, fit)

func _ready() -> void:
	fit()

func widest_texts() -> PackedStringArray:
	return PackedStringArray()

func words() -> String:
	return ""

static func widest(font: Font, size_px: int, texts: PackedStringArray) -> float:
	var most: float = 0.0
	for pattern: String in texts:
		for digit: int in DIGITS:
			var text: String = pattern.replace("9", str(digit))
			most = maxf(most, font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x)
	return most

func fit() -> void:
	var font: Font = get_theme_font(&"font", &"Label")
	custom_minimum_size = Vector2(ceilf(widest(font, HudStyle.TINY_SIZE, widest_texts())) + PAD, HudStyle.HIT)
	queue_redraw()

func show_reading(upper: String, lower: String, upper_ink: StringName, lower_ink: StringName) -> void:
	rows = PackedStringArray([upper, lower])
	inks = [upper_ink, lower_ink]
	explain()
	queue_redraw()

func explain() -> void:
	tooltip_text = words()
	if card.visible:
		card_words.text = tooltip_text

func _make_custom_tooltip(for_text: String) -> Object:
	return HudStyle.help_card(for_text)

func _get_tooltip(_at: Vector2) -> String:
	return "" if card.visible else tooltip_text

func _draw() -> void:
	var font: Font = get_theme_font(&"font", &"Label")
	var ascent: float = font.get_ascent(HudStyle.TINY_SIZE)
	var lead: float = (LINE - ascent - font.get_descent(HudStyle.TINY_SIZE)) * 0.5
	var rim: Color = HudStyle.ink(self, &"surface_corner")
	for row: int in rows.size():
		var at := Vector2(0.0, roundf(row * LINE + lead + ascent))
		draw_string_outline(font, at, rows[row], HORIZONTAL_ALIGNMENT_CENTER, size.x, HudStyle.TINY_SIZE, OUTLINE, rim)
		draw_string(font, at, rows[row], HORIZONTAL_ALIGNMENT_CENTER, size.x, HudStyle.TINY_SIZE, HudStyle.ink(self, inks[row]))
