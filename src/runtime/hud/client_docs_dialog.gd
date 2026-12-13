class_name ClientDocsDialog
extends PanelContainer

const SAVE_NAME: String = "indemma-ai-guide.md"

var title := HudStyle.label("AI Setup & Convert", HudStyle.WINDOW_SIZE, &"title")
var intro := HudStyle.label("Copy or save Indemma's AI prompt and built-in client manual. Paste it into your AI assistant alongside your powwow, TinTin++, Mudlet, or JMC config to convert your rules step by step.", HudStyle.SMALL_SIZE, &"text_dim")
var preview := TextEdit.new()
var copy_button := Button.new()
var save_button := Button.new()
var close_button := Button.new()
var note := HudStyle.label("", HudStyle.SMALL_SIZE, &"good")
var saver := FileDialog.new()

func _init() -> void:
	name = "ClientDocsDialog"
	visible = false
	WindowPlace.fit(self, &"list")
	HudStyle.window_ground(self, HudStyle.WINDOW_MARGIN)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", HudStyle.GAP)
	add_child(column)
	close_button.name = "Close"
	column.add_child(HudStyle.window_head(title, close, [], close_button))
	var head_gap := Control.new()
	head_gap.custom_minimum_size.y = 4.0
	column.add_child(head_gap)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(intro)
	preview.name = "Preview"
	preview.editable = false
	preview.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	preview.custom_minimum_size.y = 220.0
	preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	preview.add_theme_font_override(&"font", HudStyle.monospace())
	preview.add_theme_font_size_override("font_size", HudStyle.TINY_SIZE)
	column.add_child(preview)
	note.name = "Note"
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(note)
	copy_button.name = "CopyBundle"
	save_button.name = "SaveBundle"
	HudStyle.window_button(copy_button, "Copy AI Prompt & Docs", &"primary", copy_bundle)
	HudStyle.window_button(save_button, "Save indemma-ai-guide.md…", &"", ask_save)
	column.add_child(HudStyle.window_foot([save_button, copy_button] as Array[Button]))
	saver.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	saver.access = FileDialog.ACCESS_FILESYSTEM
	saver.current_file = SAVE_NAME
	saver.add_filter("*.md", "Markdown guide")
	saver.file_selected.connect(save_bundle)
	add_child(saver)

func open() -> void:
	preview.text = ClientDocs.prompt()
	note.text = "Bundle includes conversion prompt, language manual, and shipped defaults (%d characters)." % ClientDocs.bundle().length()
	HudStyle.tint(note, &"text_dim")
	visible = true

func copy_bundle() -> void:
	var text: String = ClientDocs.bundle()
	DisplayServer.clipboard_set(text)
	note.text = "Copied full AI prompt and language guide to clipboard (%d characters)." % text.length()
	HudStyle.tint(note, &"good")

func ask_save() -> void:
	saver.popup_centered_ratio(0.6)

func save_bundle(path: String) -> void:
	var text: String = ClientDocs.bundle()
	var err: Error = AtomicFile.write_text(path, text)
	if err == OK:
		note.text = "Saved %s (%d characters)." % [path.get_file(), text.length()]
		HudStyle.tint(note, &"good")
	else:
		note.text = "Could not save %s (%s)." % [path.get_file(), error_string(err)]
		HudStyle.tint(note, &"warning")

func close() -> void:
	visible = false
