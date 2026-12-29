class_name GuidePageView
extends Control

signal next_pressed
signal back_pressed
signal close_pressed
signal dot_pressed(index: int)
signal choice_pressed(group: int, index: int)
signal answered(shares: Dictionary[String, bool], examined: Dictionary[String, bool])

const FULL := Vector2(1920.0, 1080.0)
const COMPACT := Vector2(720.0, 1080.0)
const WORDMARK_SIZE: float = 28.0
const CHAPTER_SIZE: float = 20.0
const HEADLINE_SIZE: float = 54.0
const HEADLINE_COMPACT: float = 40.0
const FOOTER_SIZE: float = 30.0
const FOOTER_COMPACT: float = 26.0
const BODY_SIZE: float = 28.0
const WORDS_SIZE: float = 19.0
const WORDS_HEADING: float = 15.0
const SIDE: float = 120.0
const PICTURE_ASPECT: float = 1.96
const PICTURE_SHARE: float = 0.6
const PICTURE_GAP: float = 32.0
const FADE_SECONDS: float = 0.6
const DOT: float = 5.0
const DOT_STEP: float = 18.0
const CHAPTER_GAP: float = 14.0
const PREVIEW_GAP: float = 40.0
const PREVIEW_WIDTH: float = 260.0
const FRAME_EDGE := Color(LogoScreen.ACCENT, 0.35)
const WORDS_FONT: FontFile = preload("res://assets/fonts/CormorantGaramond-Italic.ttf")

class Dots extends Control:
	signal picked(index: int)
	var marks: Array[Dictionary] = []
	var clickable: bool = false
	var unit: float = 1.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP

	func centres() -> Array[Vector2]:
		var out: Array[Vector2] = []
		var x: float = 0.0
		var last: int = -1
		for mark: Dictionary in marks:
			var chapter: int = int(mark.get("chapter", 0))
			if last >= 0 and chapter != last:
				x += CHAPTER_GAP * unit
			last = chapter
			out.append(Vector2(x, size.y / 2.0))
			x += DOT_STEP * unit
		var width: float = x - DOT_STEP * unit
		for at: int in range(out.size()):
			out[at].x += (size.x - width) / 2.0
		return out

	func _draw() -> void:
		var at: int = 0
		for centre: Vector2 in centres():
			var current: bool = bool(marks[at].get("current", false))
			draw_circle(centre, DOT * unit * (1.3 if current else 1.0),
				LogoScreen.TITLE_COLOUR if current else Color(LogoScreen.ACCENT, 0.55))
			at += 1

	func _gui_input(event: InputEvent) -> void:
		if not clickable or not event is InputEventMouseButton:
			return
		var click: InputEventMouseButton = event
		if not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
			return
		var at: int = 0
		for centre: Vector2 in centres():
			if absf(click.position.x - centre.x) <= DOT_STEP * unit / 2.0:
				picked.emit(at)
				accept_event()
				return
			at += 1

var compact: bool = false
var page_id: String = ""
var content := Control.new()
var wordmark: Label
var chapter: Label
var headline: Label
var picture := TextureRect.new()
var frame := Panel.new()
var body := Control.new()
var words := VBoxContainer.new()
var words_scroll := ScrollContainer.new()
var footer: Label
var row := HBoxContainer.new()
var setting_box := HBoxContainer.new()
var where_line: Label = HudStyle.text("", HudStyle.SMALL_SIZE, &"text_dim")
var back_button := Button.new()
var next_button := Button.new()
var close_button := Button.new()
var nothing_button := Button.new()
var everything_button := Button.new()
var chosen_button := Button.new()
var ticks: Dictionary[String, CheckBox] = {}
var table: ShareTable = null
var dots := Dots.new()
var settings: Array[GuideSetting] = []
var previews := HBoxContainer.new()
var preview_setting: GuideSetting = null
var _title_font := FontVariation.new()
var _commands: bool = false
var _question: bool = false
var _fade: Tween = null


func _init() -> void:
	HeldNodes.own(self)
	name = "GuidePageView"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_font.base_font = LogoScreen.TITLE_FONT
	content.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(content)
	wordmark = _label(LogoScreen.TITLE_TEXT, _title_font, LogoScreen.TEXT_COLOUR)
	chapter = _label("", _title_font, Color(LogoScreen.ACCENT, 0.95))
	headline = _label("", _title_font, LogoScreen.TITLE_COLOUR)
	headline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	headline.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(picture)
	var edge := StyleBoxFlat.new()
	edge.bg_color = Color(LogoScreen.INNER, 0.55)
	edge.border_color = FRAME_EDGE
	edge.set_border_width_all(1)
	edge.set_corner_radius_all(6)
	frame.add_theme_stylebox_override("panel", edge)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(frame)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(body)
	previews.name = "Previews"
	previews.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_child(previews)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	words_scroll.add_child(words)
	content.add_child(words_scroll)
	footer = _label("", WORDS_FONT, LogoScreen.TEXT_COLOUR)
	footer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	footer.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	row.add_theme_constant_override("separation", 8)
	content.add_child(row)
	setting_box.add_theme_constant_override("separation", 8)
	setting_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(setting_box)
	HudStyle.close_button(close_button)
	close_button.pressed.connect(func() -> void: close_pressed.emit())
	HudStyle.window_button(back_button, "‹ Back", &"", func() -> void: back_pressed.emit())
	HudStyle.window_button(next_button, "Next ›", &"primary", func() -> void: next_pressed.emit())
	HudStyle.window_button(nothing_button, DataProgramDialog.NOTHING, &"", func() -> void: answered.emit(DataProgramDialog.all_of(false), {} as Dictionary[String, bool]))
	HudStyle.window_button(everything_button, DataProgramDialog.EVERYTHING, &"", func() -> void: answered.emit(DataProgramDialog.all_of(true), table.examined()))
	HudStyle.window_button(chosen_button, DataProgramDialog.CHOSEN, &"", func() -> void: answered.emit(ticked(), table.examined()))
	var widest: float = 0.0
	for button: Button in answer_buttons():
		widest = maxf(widest, button.get_combined_minimum_size().x)
	for button: Button in answer_buttons():
		button.custom_minimum_size.x = widest
	for button: Button in [close_button, back_button, nothing_button, everything_button, chosen_button, next_button]:
		row.add_child(button)
	dots.picked.connect(func(index: int) -> void: dot_pressed.emit(index))
	content.add_child(dots)
	resized.connect(_layout)


func show_page(model: Dictionary, fade: bool = false) -> void:
	page_id = str(model.get("id", ""))
	_question = bool(model.get("question", false))
	_commands = bool(model.get("commands", false))
	chapter.text = str(model.get("chapter_line", ""))
	headline.text = str(model.get("headline", ""))
	footer.text = str(model.get("footer", ""))
	var texture: Texture2D = model.get("picture") as Texture2D
	preview_setting = model.get("previews") as GuideSetting
	picture.texture = texture
	picture.visible = texture != null and preview_setting == null
	_fill_body(PackedStringArray() if compact and texture != null else model.get("body", PackedStringArray()))
	frame.visible = (texture == null and preview_setting == null) or body.get_child_count() > 0
	footer.add_theme_color_override("font_color", LogoScreen.TITLE_COLOUR if compact else LogoScreen.TEXT_COLOUR)
	_fill_words(model.get("words", []))
	settings.assign(model.get("settings", []))
	_fill_previews(bool(model.get("previews_live", false)))
	_fill_setting(str(model.get("where", "")))
	close_button.visible = bool(model.get("close", false))
	back_button.visible = bool(model.get("back", false)) and not _question
	next_button.visible = bool(model.get("next", false)) and not _question
	next_button.text = str(model.get("next_words", "Next ›"))
	for button: Button in answer_buttons():
		button.visible = _question
	row.visible = _question or close_button.visible or back_button.visible or next_button.visible or setting_box.get_child_count() > 0
	dots.marks.assign(model.get("dots", []))
	dots.clickable = bool(model.get("dots_click", false))
	dots.mouse_filter = Control.MOUSE_FILTER_STOP if dots.clickable else Control.MOUSE_FILTER_IGNORE
	_layout()
	dots.queue_redraw()
	if fade:
		if _fade != null:
			_fade.kill()
		content.modulate.a = 0.0
		_fade = create_tween()
		_fade.tween_property(content, "modulate:a", 1.0, FADE_SECONDS)
	else:
		content.modulate.a = 1.0


func answer_buttons() -> Array[Button]:
	return [nothing_button, everything_button, chosen_button]


func ticked() -> Dictionary[String, bool]:
	var out: Dictionary[String, bool] = {}
	for part: String in ticks:
		out[part] = ticks[part].button_pressed
	return out


func refresh_setting() -> void:
	for setting: GuideSetting in settings:
		setting.refresh()
	for control: Node in setting_box.get_children() + previews.get_children():
		if not control is BaseButton or not control.has_meta(&"choice"):
			continue
		var group: int = int(control.get_meta(&"group"))
		var at: int = int(control.get_meta(&"choice"))
		if group >= 0 and group < settings.size() and at < settings[group].choices.size():
			var button: BaseButton = control
			button.set_pressed_no_signal(settings[group].choices[at].chosen)
			button.disabled = not settings[group].choices[at].enabled
			button.queue_redraw()


func design() -> Vector2:
	return COMPACT if compact else FULL


func scale_now() -> float:
	var room: Vector2 = design()
	return minf(size.x / room.x, size.y / room.y)


func _fill_body(lines: Variant) -> void:
	for old: Node in body.get_children():
		old.queue_free()
		body.remove_child(old)
	for line: Variant in lines:
		var label := Label.new()
		label.text = str(line) if _commands else "·  " + str(line)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.add_theme_color_override("font_color", LogoScreen.TEXT_COLOUR)
		if _commands:
			label.add_theme_font_override("font", HudStyle.monospace())
		elif not compact:
			label.add_theme_font_override("font", WORDS_FONT)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		body.add_child(label)


func _fill_words(parts: Variant) -> void:
	for old: Node in words.get_children():
		old.queue_free()
		words.remove_child(old)
	ticks.clear()
	table = null
	for part: Variant in parts:
		var pair: Array = part
		if pair.size() > 2 and str(pair[2]) == DataProgramDialog.FINDS_ID:
			words.add_child(_heading(str(pair[0])))
			table = ShareTable.new()
			words.add_child(table)
			ticks.merge(table.sends)
		elif pair.size() > 2:
			var tick := CheckBox.new()
			tick.text = str(pair[0])
			tick.focus_mode = Control.FOCUS_NONE
			words.add_child(tick)
			ticks[str(pair[2])] = tick
		elif not str(pair[0]).is_empty():
			words.add_child(_heading(str(pair[0])))
		var said := Label.new()
		said.text = str(pair[1])
		said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		said.add_theme_color_override("font_color", LogoScreen.TEXT_COLOUR)
		said.mouse_filter = Control.MOUSE_FILTER_IGNORE
		words.add_child(said)
	words_scroll.visible = words.get_child_count() > 0


func _heading(text: String) -> Label:
	var heading := Label.new()
	heading.text = text.to_upper()
	heading.add_theme_color_override("font_color", LogoScreen.ACCENT)
	heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	heading.set_meta(&"heading", true)
	return heading


func _fill_previews(live: bool) -> void:
	for old: Node in previews.get_children():
		previews.remove_child(old)
		old.queue_free()
	previews.visible = preview_setting != null
	if preview_setting == null:
		return
	var group: int = settings.find(preview_setting)
	for at: int in range(preview_setting.choices.size()):
		var choice: GuideSetting.Choice = preview_setting.choices[at]
		var card: BaseButton = choice.preview.call(PREVIEW_WIDTH)
		card.set_meta(&"group", group)
		card.set_meta(&"choice", at)
		card.set_meta(&"shape", card.custom_minimum_size)
		card.set_pressed_no_signal(choice.chosen)
		card.disabled = not live or not choice.enabled
		card.pressed.connect(func() -> void: choice_pressed.emit(group, at))
		previews.add_child(card)


func _layout_previews(area: Rect2, place: Callable, k: float) -> void:
	var count: int = previews.get_child_count()
	if count == 0:
		return
	previews.add_theme_constant_override("separation", roundi(PREVIEW_GAP * k))
	for card: Node in previews.get_children():
		var shape: Vector2 = card.get_meta(&"shape")
		var wide: float = minf((area.size.x - PREVIEW_GAP * (count - 1)) / count, area.size.y * shape.x / shape.y)
		(card as Control).custom_minimum_size = (Vector2(wide, wide * shape.y / shape.x) * k).round()
		(card as Control).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	place.call(previews, area)


func _fill_setting(where: String) -> void:
	for old: Node in setting_box.get_children():
		setting_box.remove_child(old)
		if old != where_line:
			old.queue_free()
	if not where.is_empty():
		where_line.text = where
		setting_box.add_child(where_line)
		return
	for group: int in range(settings.size()):
		var setting: GuideSetting = settings[group]
		if group > 0:
			var gap := Control.new()
			gap.custom_minimum_size.x = 24.0
			setting_box.add_child(gap)
		if setting.form != GuideSetting.TICK:
			setting_box.add_child(HudStyle.text(setting.name_words(), HudStyle.SMALL_SIZE, &"text_dim"))
		for at: int in range(setting.choices.size()):
			var choice: GuideSetting.Choice = setting.choices[at]
			var control: BaseButton
			if setting.form == GuideSetting.TICK:
				var tick := CheckBox.new()
				tick.text = choice.words
				tick.focus_mode = Control.FOCUS_NONE
				control = tick
			else:
				var button := Button.new()
				HudStyle.window_button(button, choice.words)
				button.toggle_mode = true
				control = button
			control.set_meta(&"group", group)
			control.set_meta(&"choice", at)
			control.set_pressed_no_signal(choice.chosen)
			control.disabled = not choice.enabled
			control.pressed.connect(func() -> void: choice_pressed.emit(group, at))
			setting_box.add_child(control)


func _label(text: String, font: Font, colour: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", font)
	label.add_theme_color_override("font_color", colour)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(label)
	return label


func _layout() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	content.size = size
	var room: Vector2 = design()
	var k: float = scale_now()
	var origin := Vector2((size.x - room.x * k) / 2.0, (size.y - room.y * k) / 2.0)
	var place := func(control: Control, rect: Rect2) -> void:
		control.position = (origin + rect.position * k).round()
		control.size = (rect.size * k).round()
	wordmark.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	wordmark.add_theme_font_size_override("font_size", maxi(1, roundi(WORDMARK_SIZE * k)))
	place.call(wordmark, Rect2(56.0, 26.0, 400.0, 40.0))
	chapter.add_theme_font_size_override("font_size", maxi(1, roundi(CHAPTER_SIZE * k)))
	place.call(chapter, Rect2(0.0, 30.0, room.x, 30.0))
	var head_size: float = HEADLINE_COMPACT if compact else HEADLINE_SIZE
	var head_lines: float = 2.0 if compact else 1.0
	headline.add_theme_font_size_override("font_size", maxi(1, roundi(head_size * k)))
	var head_h: float = head_size * 1.35 * head_lines
	place.call(headline, Rect2(40.0, 64.0, room.x - 80.0, head_h))
	var bottom: float = room.y - 60.0
	var dots_rect := Rect2(0.0, bottom - 16.0, room.x, 16.0)
	var row_h: float = maxf(44.0, (row.get_combined_minimum_size().y + 8.0) / k)
	var row_rect := Rect2(SIDE * (0.4 if compact else 1.0), dots_rect.position.y - 22.0 - row_h, room.x - SIDE * (0.8 if compact else 2.0), row_h)
	var foot_size: float = FOOTER_COMPACT if compact else FOOTER_SIZE
	var foot_h: float = foot_size * 1.3 * (3.0 if compact else 2.0)
	var foot_w: float = minf(room.x - (60.0 if compact else 260.0), 1400.0)
	var foot_rect := Rect2((room.x - foot_w) / 2.0, row_rect.position.y - 14.0 - foot_h, foot_w, foot_h)
	footer.add_theme_font_size_override("font_size", maxi(1, roundi(foot_size * k)))
	if compact:
		footer.remove_theme_font_override("font")
	else:
		footer.add_theme_font_override("font", WORDS_FONT)
	place.call(footer, foot_rect)
	var top: float = 64.0 + head_h + 20.0
	var area := Rect2(SIDE * (0.3 if compact else 1.0), top, room.x - SIDE * (0.6 if compact else 2.0), foot_rect.position.y - 18.0 - top)
	if _question:
		_layout_question(area, place, k)
	elif preview_setting != null:
		words_scroll.visible = false
		_layout_previews(area, place, k)
	elif picture.visible and body.get_child_count() > 0:
		words_scroll.visible = false
		_layout_picture_and_body(area, place)
	else:
		words_scroll.visible = false
		var wide: float = minf(area.size.x, area.size.y * PICTURE_ASPECT)
		var sheet := Rect2(area.position.x + (area.size.x - wide) / 2.0, area.position.y, wide, area.size.y)
		place.call(picture, sheet)
		var tight: float = area.size.y if body.get_child_count() > 0 else wide / PICTURE_ASPECT
		place.call(frame, Rect2(sheet.position.x, sheet.position.y + (sheet.size.y - tight) / 2.0, wide, tight))
	_layout_body(k)
	place.call(row, row_rect)
	place.call(dots, dots_rect)
	dots.unit = k


func _layout_picture_and_body(area: Rect2, place: Callable) -> void:
	var aspect: float = float(picture.texture.get_width()) / maxf(1.0, float(picture.texture.get_height()))
	var wide: float = minf(area.size.x * PICTURE_SHARE, area.size.y * aspect)
	var high_pic: float = wide / aspect
	place.call(picture, Rect2(area.position.x, area.position.y + (area.size.y - high_pic) / 2.0, wide, high_pic))
	var left: float = area.position.x + wide + PICTURE_GAP
	place.call(frame, Rect2(left, area.position.y, area.position.x + area.size.x - left, area.size.y))


func _layout_question(area: Rect2, place: Callable, k: float) -> void:
	var aspect: float = 0.945
	if picture.texture != null:
		aspect = float(picture.texture.get_width()) / maxf(1.0, float(picture.texture.get_height()))
	var pic_w: float = minf(area.size.x * 0.42, area.size.y * aspect)
	place.call(picture, Rect2(area.position.x, area.position.y, pic_w, area.size.y))
	var left: float = area.position.x + pic_w + 48.0
	var words_w: float = area.position.x + area.size.x - left
	words.add_theme_constant_override("separation", roundi(8.0 * k))
	for said: Node in words.get_children():
		var control: Control = said
		var size_now: float = WORDS_HEADING if control.has_meta(&"heading") else WORDS_SIZE
		if control is ShareTable:
			(control as ShareTable).set_words(maxi(1, roundi(size_now * k)), LogoScreen.TEXT_COLOUR)
			continue
		control.add_theme_font_size_override("font_size", maxi(1, roundi(size_now * k)))
		if control is Label:
			control.custom_minimum_size.x = roundf((words_w - 16.0) * k)
	place.call(words_scroll, Rect2(left, area.position.y, words_w, area.size.y))
	words_scroll.visible = words.get_child_count() > 0


func _layout_body(k: float) -> void:
	var inset: float = 48.0 * k
	var inner := Vector2(maxf(1.0, frame.size.x - 2.0 * inset), maxf(1.0, frame.size.y - 2.0 * inset))
	var gap: float = roundf(10.0 * k)
	var font_size: int = maxi(1, roundi((BODY_SIZE * (0.8 if _commands else 1.0)) * k))
	var tall: float = 0.0
	while true:
		tall = 0.0
		for label: Node in body.get_children():
			tall += _text_height(label as Label, inner.x, font_size) + gap
		if tall <= inner.y or font_size <= HudStyle.SMALL_SIZE:
			break
		font_size -= 1
	body.position = Vector2(inset, inset)
	body.size = inner
	var y: float = roundf(maxf(0.0, (inner.y - tall + gap) / 2.0))
	for label: Node in body.get_children():
		var line: Label = label
		var high: float = _text_height(line, inner.x, font_size)
		line.add_theme_font_size_override("font_size", font_size)
		line.custom_minimum_size.x = inner.x
		line.position = Vector2(0.0, y)
		line.size = Vector2(inner.x, high)
		y += high + gap


static func _text_height(line: Label, width: float, font_size: int) -> float:
	var font: Font = line.get_theme_font("font")
	return ceilf(font.get_multiline_string_size(line.text, HORIZONTAL_ALIGNMENT_LEFT, width, font_size).y)
