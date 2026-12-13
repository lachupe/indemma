class_name ReaderPane
extends VBoxContainer

signal command_requested(command: String)
signal topic_clicked(topic: String)

const BODY_FULL_HEIGHT: float = 340.0

var doc_title := HudStyle.label("Select an entry", HudStyle.TITLE_SIZE, &"title")
var doc_meta := HudStyle.text("", HudStyle.TINY_SIZE, &"text_dim")
var mono_button := Button.new()
var copy_button := Button.new()
var up_button := Button.new()
var down_button := Button.new()
var body_label := RichTextLabel.new()
var see_also_box := PanelContainer.new()
var see_also_flow := HFlowContainer.new()
var pager_bar := PanelContainer.new()
var pager_label := HudStyle.text("", HudStyle.SMALL_SIZE, &"warning")
var continue_button := Button.new()
var back_button := Button.new()
var stop_button := Button.new()

var current_doc: Dictionary = {}
var mono_on: bool = false

func _init() -> void:
	name = "ReaderPane"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", HudStyle.GAP)
	HudStyle.on_theme(self, repaint)

	var head := HBoxContainer.new()
	head.name = "ArticleHead"
	head.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	add_child(head)

	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_theme_constant_override("separation", HudStyle.GAP_LIST_ROW)
	head.add_child(titles)

	doc_title.add_theme_font_override("font", ShippedFonts.TITLE)
	doc_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	doc_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_child(doc_title)
	doc_meta.visible = false
	titles.add_child(doc_meta)

	HudStyle.window_button(mono_button, "Mono")
	mono_button.toggle_mode = true
	mono_button.tooltip_text = "Toggle fixed-width font for ASCII art and tables"
	mono_button.toggled.connect(set_mono)
	head.add_child(mono_button)

	HudStyle.window_button(copy_button, "Copy")
	copy_button.tooltip_text = "Copy article text to clipboard"
	copy_button.pressed.connect(copy_current)
	head.add_child(copy_button)

	HudStyle.window_button(up_button, "▲")
	up_button.tooltip_text = "Scroll article up"
	up_button.custom_minimum_size.x = HudStyle.HIT
	up_button.pressed.connect(func() -> void: scroll_page(-1))
	head.add_child(up_button)

	HudStyle.window_button(down_button, "▼")
	down_button.tooltip_text = "Scroll article down"
	down_button.custom_minimum_size.x = HudStyle.HIT
	down_button.pressed.connect(func() -> void: scroll_page(1))
	head.add_child(down_button)

	add_child(HudStyle.rule())

	body_label.name = "Body"
	body_label.bbcode_enabled = true
	body_label.selection_enabled = true
	body_label.scroll_active = true
	body_label.fit_content = false
	body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_label.custom_minimum_size = Vector2(220.0, 140.0)
	HudStyle.shrinkable(body_label, BODY_FULL_HEIGHT)
	body_label.add_theme_font_size_override("normal_font_size", HudStyle.BODY_SIZE)
	body_label.add_theme_font_size_override("bold_font_size", HudStyle.BODY_SIZE)
	body_label.meta_clicked.connect(_on_meta_clicked)
	add_child(body_label)

	see_also_box.name = "SeeAlso"
	see_also_box.visible = false
	see_also_box.add_theme_stylebox_override("panel", HudStyle.panel(&"surface_soft", 4.0, true))
	add_child(see_also_box)

	var see_row := HBoxContainer.new()
	see_row.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	see_also_box.add_child(see_row)
	var see_lbl := HudStyle.text("See also:", HudStyle.TINY_SIZE, &"text_dim")
	see_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	see_row.add_child(see_lbl)
	see_also_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	see_also_flow.add_theme_constant_override("h_separation", HudStyle.GAP_ROW)
	see_also_flow.add_theme_constant_override("v_separation", HudStyle.GAP_ROW)
	see_row.add_child(see_also_flow)

	pager_bar.name = "PagerBar"
	pager_bar.visible = false
	pager_bar.add_theme_stylebox_override("panel", HudStyle.panel(&"surface_soft", 6.0, true))
	add_child(pager_bar)

	var pager_row := HBoxContainer.new()
	pager_row.add_theme_constant_override("separation", HudStyle.GAP)
	pager_bar.add_child(pager_row)
	pager_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pager_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pager_label.clip_text = true
	pager_row.add_child(pager_label)

	HudStyle.window_button(continue_button, "Continue", &"primary")
	continue_button.tooltip_text = "Send Return for the next page"
	continue_button.pressed.connect(func() -> void: command_requested.emit(""))
	pager_row.add_child(continue_button)

	HudStyle.window_button(back_button, "Back")
	back_button.tooltip_text = "Step back one page in MUME pager"
	back_button.pressed.connect(func() -> void: command_requested.emit("b"))
	pager_row.add_child(back_button)

	HudStyle.window_button(stop_button, "Stop (q)", &"danger")
	stop_button.tooltip_text = "Quit the MUME pager"
	stop_button.pressed.connect(func() -> void: command_requested.emit("q"))
	pager_row.add_child(stop_button)

	repaint()

func show_document(doc: Dictionary) -> void:
	current_doc = doc.duplicate(true)
	doc_title.text = str(doc.get("title", "Document"))
	var meta_parts: PackedStringArray = []
	var section: String = str(doc.get("section", ""))
	if not section.is_empty():
		meta_parts.append(section.capitalize())
	var src: String = str(doc.get("source", ""))
	if not src.is_empty():
		meta_parts.append(src)
	if bool(doc.get("paged", false)):
		meta_parts.append("more pages waiting")
	doc_meta.text = " · ".join(meta_parts)
	doc_meta.visible = not doc_meta.text.is_empty()
	set_mono(bool(doc.get("mono", false)))
	body_label.text = AnsiText.escape(str(doc.get("body", "")))
	_rebuild_see_also(doc.get("see_also", PackedStringArray()))
	copy_button.disabled = str(doc.get("body", "")).is_empty()
	copy_button.tooltip_text = "Nothing to copy" if copy_button.disabled else "Copy article text to clipboard"

func show_empty(message: String) -> void:
	current_doc = {}
	doc_title.text = message
	doc_meta.visible = false
	body_label.text = ""
	see_also_box.visible = false
	copy_button.disabled = true
	copy_button.tooltip_text = "No article loaded"

func set_mono(on: bool) -> void:
	mono_on = on
	if mono_button.button_pressed != on:
		mono_button.set_pressed_no_signal(on)
	var face: Font = ShippedFonts.BOOK if on else ShippedFonts.UI
	var bold_face: Font = ShippedFonts.BOLD if on else ShippedFonts.UI_BOLD
	body_label.add_theme_font_override("normal_font", face)
	body_label.add_theme_font_override("bold_font", bold_face)

func set_pager(active: bool, prompt: String, pct: int, narrow: bool) -> void:
	pager_bar.visible = active
	if not active:
		return
	var details: PackedStringArray = ["MUME pager"]
	if pct >= 0:
		details.append("%d%%" % pct)
	if narrow:
		details.append("narrow prompt")
	elif not prompt.is_empty():
		details.append("ready")
	pager_label.text = " · ".join(details)

func scroll_page(direction: int) -> void:
	var bar: VScrollBar = body_label.get_v_scroll_bar()
	if bar == null:
		return
	var step: float = maxf(bar.page * 0.75, 48.0) * float(direction)
	bar.value = clampf(bar.value + step, bar.min_value, maxf(bar.min_value, bar.max_value - bar.page))

func copy_current() -> void:
	var raw: String = str(current_doc.get("body", ""))
	if raw.is_empty():
		return
	if ConsolePanel.has_clipboard():
		DisplayServer.clipboard_set(raw)

func _rebuild_see_also(topics_val: Variant) -> void:
	for child: Node in see_also_flow.get_children():
		see_also_flow.remove_child(child)
		child.queue_free()
	var list: PackedStringArray = PackedStringArray()
	if topics_val is PackedStringArray:
		list = topics_val
	elif topics_val is Array:
		for t: Variant in (topics_val as Array):
			list.append(str(t))
	see_also_box.visible = not list.is_empty()
	for topic: String in list:
		var chip := Button.new()
		HudStyle.bare_button(chip, topic, HudStyle.TINY_SIZE)
		HudStyle.tint(chip, &"accent")
		chip.tooltip_text = "Look up help on %s" % topic
		chip.pressed.connect(_emit_topic.bind(topic))
		see_also_flow.add_child(chip)

func _emit_topic(topic: String) -> void:
	topic_clicked.emit(topic)

func _on_meta_clicked(meta: Variant) -> void:
	var word: String = str(meta)
	if word.begins_with("help:"):
		topic_clicked.emit(word.substr(5))

func repaint() -> void:
	HudStyle.tint(doc_title, &"title")
	HudStyle.tint(doc_meta, &"text_dim")
	body_label.add_theme_color_override("default_color", HudStyle.ink(body_label, &"text"))
	HudStyle.tint(pager_label, &"warning")
