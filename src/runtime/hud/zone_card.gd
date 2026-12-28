class_name ZoneCard
extends PanelContainer

# The Zone card (FEAT.6 c, decision 5; CONTEXT.md "Zone card"): one Zone, opened by a click on it on the zoomed-out map
# or on its Zone found notice. Freyja's painting on the left with its credit under it, the description on the right,
# the two tops level and the text as tall as the painting, scrolling where it is longer (the user, 2026-10-16: "Place
# the picture to the left, text to the right. Align well."; the paintings are portraits, which stacked over the text
# pushed it off the screen). The text alone where there is no painting (ZoneBook.painting()). It stands beside the
# room info panel, never over it (place_beside()), closes on Escape (Close dialog: DialogStack) or its x, and a click
# on another Zone shows that one in it.
#
#   The Shire                                            ×
#   +-----------+  Gentle green hills roll away ...
#   | painting  |
#   |           |  The Shire was granted ...
#   |           |
#   +-----------+  The folk are slow to speak ...
#   Painting: Freyja
#
# FEAT.437 slice 8: where the room beside the panel cannot hold the painting at its least height beside the text, the
# card stacks (stacked): the painting, its credit under it, over the text, both a column wide; the Zone's name stays
# first in both.

signal closed

## The text column's width, and the gap between it and the painting.
const TEXT_WIDTH: float = 380.0
const COLUMN_GAP: float = 16.0
## The painting's height at the most and at the least: the card is fitted to the screen and to the room beside the
## room panel between the two.
const PAINTING_MOST: float = 620.0
const PAINTING_LEAST: float = 220.0
## The text's height without a painting.
const TEXT_ONLY_HEIGHT: float = 420.0
## The card's own frame round its columns (panel margins, the header, the credit), for the fit.
const FRAME := Vector2(20.0, 64.0)
const GAP: float = 8.0
## Where it stands when there is no room panel to stand beside.
const MARGIN := Vector2(12.0, 56.0)

## The Zone shown, "" for none.
var zone: String = ""
var title := HudStyle.label("", HudStyle.TITLE_SIZE, &"title")
var close_button := Button.new()
var body := BoxContainer.new()
## Whether the painting stands over the text (a narrow room beside the panel) rather than at its left.
var stacked: bool = false
var painting_column := VBoxContainer.new()
var picture := TextureRect.new()
var credit := HudStyle.label("", HudStyle.TINY_SIZE, &"text_dim")
var scroll := ScrollContainer.new()
var paragraphs := VBoxContainer.new()
## The painting's width over its height (the paintings are 768 x 1152).
var aspect: float = 768.0 / 1152.0
var _last_panel := Rect2()
var _last_screen := Vector2.ZERO

func _init() -> void:
	name = "ZoneCard"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_theme_stylebox_override("panel", HudStyle.panel(&"surface_dense", 10.0, true, 0.94))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	add_child(column)
	var header := HBoxContainer.new()
	column.add_child(header)
	title.name = "Title"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.clip_text = true
	header.add_child(title)
	close_button.name = "Close"
	# The one "×", a HIT x HIT target round a small glyph (FIX.452; a card keeps its TITLE head, decided by Fable 2026-11-12).
	HudStyle.close_button(close_button)
	close_button.add_theme_color_override("font_color", HudStyle.ink(null, &"text_dim"))
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.pressed.connect(dismiss)
	header.add_child(close_button)
	body.name = "Body"
	body.add_theme_constant_override("separation", int(COLUMN_GAP))
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(body)
	painting_column.name = "PaintingColumn"
	painting_column.add_theme_constant_override("separation", 4)
	painting_column.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	body.add_child(painting_column)
	picture.name = "Painting"
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	painting_column.add_child(picture)
	credit.name = "Credit"
	painting_column.add_child(credit)
	scroll.name = "Text"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.x = TEXT_WIDTH
	scroll.size_flags_vertical = Control.SIZE_FILL
	body.add_child(scroll)
	paragraphs.add_theme_constant_override("separation", 10)
	paragraphs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(paragraphs)
	DialogStack.join(self, dismiss)

func show_zone(book: ZoneBook, key: String) -> void:
	show_entry(key, book.title_of(key), book.painting(key), book.credit, book.text_of(key))

func show_place(book: PlaceBook, slug: String) -> void:
	show_entry(slug, book.title_of(slug), null, book.credit_of(slug), book.text_of(slug),
		"Nothing is written of this place yet.")
	book.load_image(slug, func(tex: Texture2D) -> void:
		if zone == slug:
			set_painting(slug, tex))

func show_entry(key: String, heading: String, painting: Texture2D, credit_text: String, words: PackedStringArray,
		empty_text: String = "Nothing is written of this land yet.") -> void:
	zone = key
	title.text = heading
	picture.texture = painting
	painting_column.visible = painting != null
	credit.text = credit_text
	if painting != null:
		aspect = float(painting.get_width()) / maxf(float(painting.get_height()), 1.0)
	fit_painting(PAINTING_MOST)
	for old: Node in paragraphs.get_children():
		paragraphs.remove_child(old)
		old.queue_free()
	var shown_words: PackedStringArray = words
	if shown_words.is_empty():
		shown_words = PackedStringArray([empty_text])
	for paragraph: String in shown_words:
		var line := HudStyle.label(paragraph, HudStyle.BODY_SIZE, &"text")
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.custom_minimum_size.x = TEXT_WIDTH - 14.0
		paragraphs.add_child(line)
	visible = true

func set_painting(key: String, painting: Texture2D) -> void:
	if zone != key:
		return
	picture.texture = painting
	painting_column.visible = painting != null
	if painting != null:
		aspect = float(painting.get_width()) / maxf(float(painting.get_height()), 1.0)
	if _last_screen != Vector2.ZERO:
		place_beside(_last_panel, _last_screen)
	else:
		fit_painting(PAINTING_MOST)

## Side by side or the painting over the text.
func stack(on: bool) -> void:
	stacked = on
	body.vertical = on
	painting_column.size_flags_horizontal = Control.SIZE_SHRINK_CENTER if on else Control.SIZE_FILL

## Stacked: the painting at most a column wide and half the `height` there is, the text taking the rest.
func fit_stacked(height: float) -> void:
	var tall: float = minf(TEXT_WIDTH / maxf(aspect, 0.1), height * 0.5)
	picture.custom_minimum_size = Vector2(tall * aspect, tall)
	scroll.custom_minimum_size.y = maxf(height - tall - credit_height() - COLUMN_GAP, 120.0)

## The painting `height` tall at its own shape, and the text column as tall as the painting with its credit, so the
## two columns start and end level.
func fit_painting(height: float) -> void:
	stack(false)
	var tall: float = clampf(height, PAINTING_LEAST, PAINTING_MOST)
	picture.custom_minimum_size = Vector2(tall * aspect, tall)
	scroll.custom_minimum_size.y = tall + credit_height() if painting_column.visible else TEXT_ONLY_HEIGHT

func credit_height() -> float:
	return credit.get_combined_minimum_size().y + 4.0

## The card's size as fitted now.
func extent() -> Vector2:
	if stacked:
		return Vector2(TEXT_WIDTH, picture.custom_minimum_size.y + credit_height() + COLUMN_GAP
			+ scroll.custom_minimum_size.y) + FRAME
	var columns: float = TEXT_WIDTH + (picture.custom_minimum_size.x + COLUMN_GAP if painting_column.visible else 0.0)
	return Vector2(columns, scroll.custom_minimum_size.y) + FRAME

## The words the card shows, for the tests and Copy: the title, the credit where there is a painting, the paragraphs.
func text() -> String:
	var lines: PackedStringArray = [title.text]
	if painting_column.visible:
		lines.append(credit.text)
	for line: Node in paragraphs.get_children():
		if line is Label and not line.is_queued_for_deletion():
			lines.append((line as Label).text)
	return "\n".join(lines)

## Beside `panel` (the room info panel's global rectangle; empty where it is not up): at its right, else its left,
## never over it; the painting made smaller where the screen (`screen` in size) or the room beside the panel is short.
func place_beside(panel: Rect2, screen: Vector2) -> void:
	_last_panel = panel
	_last_screen = screen
	var room_right: float = screen.x - (panel.end.x if panel.has_area() else MARGIN.x) - GAP * 2.0
	var room_left: float = panel.position.x - GAP * 2.0 if panel.has_area() else 0.0
	var room_wide: float = maxf(room_right, room_left)
	var height: float = screen.y - MARGIN.y - GAP - FRAME.y - credit_height()
	if painting_column.visible:
		# As wide as the room beside the panel lets: the painting's width is what gives way.
		var widest: float = (room_wide - FRAME.x - TEXT_WIDTH - COLUMN_GAP) / maxf(aspect, 0.1)
		if widest < PAINTING_LEAST:
			fit_painting(height)
			stack(true)
			fit_stacked(height + credit_height())
		else:
			fit_painting(minf(height, widest))
	else:
		fit_painting(height)
	var wanted: Vector2 = extent()
	var at: Vector2 = MARGIN
	if panel.has_area():
		at = WindowPlace.beside_rect(panel, screen, wanted, GAP, wanted).position
	else:
		at.x = clampf(at.x, 0.0, maxf(screen.x - wanted.x, 0.0))
		at.y = clampf(at.y, 0.0, maxf(screen.y - wanted.y, 0.0))
	position = at
	size = wanted
	reset_size()

func dismiss() -> bool:
	if not visible:
		return false
	visible = false
	zone = ""
	closed.emit()
	return true
