class_name StatField
extends Control

const LINE: float = HudStyle.HIT * 0.5
const PAD: float = 1.0
const OUTLINE: int = 2
const DIGITS: int = 10
const CARD_LAYER: int = 4

var rows: PackedStringArray = ["", ""]
var inks: Array[StringName] = [&"text", &"text"]
var card_layer := CanvasLayer.new()
var card := PanelContainer.new()
var card_words := Label.new()

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	set_meta(HudStyle.GAME_INFO, true)
	card_layer.name = "ExplanationLayer"
	card_layer.layer = CARD_LAYER
	card.name = "Explanation"
	card.visible = false
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	HudStyle.window_ground(card, 10.0)
	card_words.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	card_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card_words.custom_minimum_size.x = HudStyle.HELP_WIDTH
	HudStyle.tint(card_words, &"text")
	card.add_child(card_words)
	card.minimum_size_changed.connect(place_card)
	card_layer.add_child(card)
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

func toggle_card() -> void:
	card.visible = not card.visible
	if card.visible:
		explain()
		place_card()

func place_card() -> void:
	if not card.visible or not is_inside_tree():
		return
	card.size = card.get_combined_minimum_size()
	var field: Rect2 = get_global_rect()
	var across: float = get_viewport_rect().size.x - card.size.x
	card.position = Vector2(clampf(field.end.x - card.size.x, 0.0, maxf(across, 0.0)), field.end.y + HudStyle.GAP_ROW)

func _make_custom_tooltip(for_text: String) -> Object:
	return HudStyle.help_card(for_text)

func _get_tooltip(_at: Vector2) -> String:
	return "" if card.visible else tooltip_text

func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		toggle_card()

func _input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or not card.visible or click.button_index > MOUSE_BUTTON_MIDDLE:
		return
	if not card.get_global_rect().has_point(click.position) and not get_global_rect().has_point(click.position):
		card.hide()

func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		card.hide()

func _draw() -> void:
	FrameBudget.begin(&"draw.stat_field")
	draw_timed()
	FrameBudget.end(&"draw.stat_field")

func draw_timed() -> void:
	var font: Font = get_theme_font(&"font", &"Label")
	var ascent: float = font.get_ascent(HudStyle.TINY_SIZE)
	var lead: float = (LINE - ascent - font.get_descent(HudStyle.TINY_SIZE)) * 0.5
	var rim: Color = HudStyle.ink(self, &"surface_corner")
	for row: int in rows.size():
		var at := Vector2(0.0, roundf(row * LINE + lead + ascent))
		draw_string_outline(font, at, rows[row], HORIZONTAL_ALIGNMENT_CENTER, size.x, HudStyle.TINY_SIZE, OUTLINE, rim)
		draw_string(font, at, rows[row], HORIZONTAL_ALIGNMENT_CENTER, size.x, HudStyle.TINY_SIZE, HudStyle.ink(self, inks[row]))
