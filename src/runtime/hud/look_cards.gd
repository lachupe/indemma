class_name LookCards
extends HBoxContainer

# The palette picker (FEAT.493, slice 4): the palettes offered (UiTheme.names(): Westmarch, Imladris, Gondor) as cards
# side by side, as in Fable's wizard picture of 2026-12-04 (the user: "make westmarch default offer 3 for selection").
# Each card shows a small sample window drawn in its own palette -- a title, a picked row, the three bars, the state
# words, two buttons -- with the palette's name and its line ("The Red Book") under it. The chosen card is ringed and
# ticked in `focus`; a click (or Enter or Space on a card with the keys' focus) applies at once through HudPalette, so
# the window the cards stand in changes under the pointer, which is the preview. It stands in the first-start look
# step (LookWindow) and on Settings › Appearance (MainMenu): one picker, two places.
#
# The card's own frame and words follow the live palette (ink()); the sample inside reads its card's palette file
# (UiTheme.palette()), never the live one, so each card always shows what choosing it gives.

## A card was clicked and its palette applied: whoever holds the cards keeps the settings (ports.ui.remember_settings()).
signal chosen(name: StringName)

## The palette the cards apply to and show as chosen (the HUD's: Hud.palette).
var palette: HudPalette
## The cards by palette name, in the order offered.
var cards: Dictionary[StringName, Card] = {}

## One card: drawn whole in _draw(), in a design space of DESIGN scaled to fit its size.
class Card extends Control:
	## The card's design space; the drawing is scaled to the card's size, its proportions kept.
	const DESIGN := Vector2(260.0, 300.0)
	## The sample window inside the card, in design units.
	const SAMPLE := Rect2(14.0, 14.0, 232.0, 210.0)
	## The sample's rows: their words, the word at their right and its token; the second row is the picked one.
	const ROW_WORDS: PackedStringArray = ["a long sword", "a wooden shield", "a loaf of bread", "a cloak of fine wool"]
	const ROW_NOTES: PackedStringArray = ["wielded", "worn", "", "torn"]
	const ROW_TOKENS: Array[StringName] = [&"text_dim", &"text_dim", &"text_dim", &"warning"]
	## The state words and their tokens.
	const STATE_WORDS: PackedStringArray = ["standing", "fighting", "hasted", "hungry"]
	const STATE_TOKENS: Array[StringName] = [&"text", &"danger", &"good", &"warning"]
	## The bars' tokens and how full each is drawn.
	const BAR_TOKENS: Array[StringName] = [&"hp", &"mana", &"moves"]
	const BAR_FULL: PackedFloat32Array = [0.72, 0.45, 0.9]

	var which: StringName
	var picked: bool = false
	var _hover: bool = false
	signal clicked

	func _init(name_of: StringName) -> void:
		which = name_of
		name = "Card_" + String(name_of)
		custom_minimum_size = DESIGN * 0.6
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		focus_mode = Control.FOCUS_ALL
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		mouse_entered.connect(func() -> void:
			_hover = true
			queue_redraw())
		mouse_exited.connect(func() -> void:
			_hover = false
			queue_redraw())
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_THEME_CHANGED:
			queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		var button := event as InputEventMouseButton
		if button != null and button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
			clicked.emit()
			accept_event()
		elif event.is_action_pressed(&"ui_accept"):
			clicked.emit()
			accept_event()

	## The scale that fits DESIGN in the card's size.
	func _scale() -> float:
		return minf(size.x / DESIGN.x, size.y / DESIGN.y)

	## One token of the card's own palette.
	func _c(token: StringName) -> Color:
		return UiTheme.colour(which, token)

	func _draw() -> void:
		var k: float = _scale()
		draw_set_transform((size - DESIGN * k) * 0.5, 0.0, Vector2(k, k))
		var font: Font = get_theme_default_font()
		var whole := Rect2(Vector2.ZERO, DESIGN)
		# The card: the live palette's dense ground; its edge the ring in `focus` when chosen, else the outline
		# (`accent` while hovered or holding the keys' focus).
		draw_rect(whole, HudStyle.ink(self, &"surface_dense"))
		var edge: Color = HudStyle.ink(self, &"focus") if picked else \
			HudStyle.ink(self, &"accent" if _hover or has_focus() else &"outline")
		draw_rect(whole.grow(-1.0), edge, false, 3.0 if picked else 1.0)
		_draw_sample(font)
		draw_string(font, Vector2(0.0, 258.0), UiTheme.label(which), HORIZONTAL_ALIGNMENT_CENTER, DESIGN.x,
			HudStyle.HERO_SIZE, HudStyle.ink(self, &"title"))
		draw_string(font, Vector2(0.0, 282.0), UiTheme.line(which), HORIZONTAL_ALIGNMENT_CENTER, DESIGN.x,
			HudStyle.WINDOW_BODY_SIZE, HudStyle.ink(self, &"text_dim"))
		if picked:
			# The tick: a `focus` disc on the ring's corner, a check mark in the window's darkest ground.
			var at := Vector2(DESIGN.x - 14.0, 14.0)
			draw_circle(at, 11.0, HudStyle.ink(self, &"focus"))
			draw_polyline(PackedVector2Array([at + Vector2(-5.0, 0.0), at + Vector2(-1.5, 4.0), at + Vector2(5.5, -4.5)]),
				HudStyle.ink(self, &"surface_corner"), 2.0, true)
		draw_set_transform(Vector2.ZERO)

	## The sample window, every colour its card's palette's.
	func _draw_sample(font: Font) -> void:
		var box: Rect2 = SAMPLE
		draw_rect(box, _c(&"surface_window"))
		draw_rect(box, _c(&"outline"), false, 1.0)
		var left: float = box.position.x + 12.0
		var right: float = box.end.x - 12.0
		var width: float = right - left
		draw_string(font, Vector2(left, box.position.y + 24.0), "Inventory", HORIZONTAL_ALIGNMENT_LEFT, -1,
			HudStyle.WINDOW_TITLE_SIZE, _c(&"title"))
		var x_at := Vector2(right - 4.0, box.position.y + 18.0)
		for side: float in [-1.0, 1.0]:
			draw_line(x_at + Vector2(-3.5, -3.5 * side), x_at + Vector2(3.5, 3.5 * side), _c(&"text_dim"), 1.2, true)
		draw_line(Vector2(left, box.position.y + 34.0), Vector2(right, box.position.y + 34.0), _c(&"rule"), 1.0)
		draw_string(font, Vector2(left, box.position.y + 50.0), "CARRIED", HORIZONTAL_ALIGNMENT_LEFT, -1,
			HudStyle.TINY_SIZE - 2, _c(&"text_dim"))
		var y: float = box.position.y + 58.0
		for index: int in ROW_WORDS.size():
			if index == 1:
				draw_rect(Rect2(box.position.x + 6.0, y, box.size.x - 12.0, 16.0), _c(&"row_picked"))
			draw_string(font, Vector2(left, y + 12.0), ROW_WORDS[index], HORIZONTAL_ALIGNMENT_LEFT, -1, HudStyle.TINY_SIZE,
				_c(&"text"))
			if not ROW_NOTES[index].is_empty():
				draw_string(font, Vector2(left, y + 12.0), ROW_NOTES[index], HORIZONTAL_ALIGNMENT_RIGHT, width,
					HudStyle.TINY_SIZE - 2, _c(ROW_TOKENS[index]))
			y += 18.0
		y += 6.0
		for index: int in BAR_TOKENS.size():
			draw_rect(Rect2(left, y, width, 6.0), _c(&"bar_back"))
			draw_rect(Rect2(left, y, width * BAR_FULL[index], 6.0), _c(BAR_TOKENS[index]))
			y += 10.0
		y += 12.0
		var x: float = left
		for index: int in STATE_WORDS.size():
			draw_string(font, Vector2(x, y), STATE_WORDS[index], HORIZONTAL_ALIGNMENT_LEFT, -1, HudStyle.TINY_SIZE - 1,
				_c(STATE_TOKENS[index]))
			x += font.get_string_size(STATE_WORDS[index], HORIZONTAL_ALIGNMENT_LEFT, -1, HudStyle.TINY_SIZE - 1).x + 10.0
		# Two buttons, the window's primary rightmost with the `focus` edge (FEAT.239).
		var foot: float = box.end.y - 26.0
		var drop := Rect2(right - 56.0, foot, 56.0, 18.0)
		var wear := Rect2(drop.position.x - 64.0, foot, 56.0, 18.0)
		_draw_button(font, wear, "Wear", &"outline")
		_draw_button(font, drop, "Drop", &"focus")

	func _draw_button(font: Font, at: Rect2, words: String, edge: StringName) -> void:
		draw_rect(at, _c(&"button"))
		draw_rect(at, _c(edge), false, 1.0)
		draw_string(font, Vector2(at.position.x, at.position.y + 13.0), words, HORIZONTAL_ALIGNMENT_CENTER, at.size.x,
			HudStyle.TINY_SIZE, _c(&"text"))

func _init() -> void:
	name = "LookCards"
	add_theme_constant_override("separation", HudStyle.GAP_COLUMN)
	for which: StringName in UiTheme.names():
		var card := Card.new(which)
		card.clicked.connect(choose.bind(which))
		cards[which] = card
		add_child(card)

## Binds the cards to the HUD's palette: they show its choice, and follow it however it changes.
func bind(live: HudPalette) -> void:
	if palette != null and palette.changed.is_connected(refresh):
		palette.changed.disconnect(refresh)
	palette = live
	if palette != null:
		palette.changed.connect(refresh)
	refresh()

## The palette chosen now ("" with none bound).
func current() -> StringName:
	return palette.preset if palette != null else &""

## Applies palette `which` at once and says so; nothing for an unknown one.
func choose(which: StringName) -> void:
	if palette == null or not cards.has(which):
		return
	if palette.preset != which:
		palette.set_preset(which)
	refresh()
	chosen.emit(which)

## Rings the chosen card.
func refresh() -> void:
	for which: StringName in cards:
		var card: Card = cards[which]
		card.picked = which == current()
		card.queue_redraw()
