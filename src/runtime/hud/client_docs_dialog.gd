class_name ClientDocsDialog
extends PanelContainer

signal imported(files: PackedStringArray)

const SAVE_NAME: String = "indemma-ai-guide.md"

var config_root: Callable = Callable()
var title := HudStyle.label("AI Setup & Convert", HudStyle.WINDOW_SIZE, &"title")
var tabs := TabContainer.new()
var intro := HudStyle.label(
	"Copy or save Indemma's AI prompt and built-in client manual. Paste it into your AI assistant alongside your powwow, TinTin++, Mudlet, or JMC config to convert your rules step by step.",
	HudStyle.SMALL_SIZE, &"text_dim")
var preview := TextEdit.new()
var copy_button := Button.new()
var save_button := Button.new()
var close_button := Button.new()
var note := HudStyle.label("", HudStyle.SMALL_SIZE, &"good")
var saver: FileDialog = null

var import_intro := HudStyle.label(
	"Paste your AI assistant's full reply (with core.txt or characters/NAME.txt blocks) or load a saved file. Indemma validates every rule first and keeps .bak backups of overwritten files.",
	HudStyle.SMALL_SIZE, &"text_dim")
var import_input := TextEdit.new()
var paste_button := Button.new()
var load_button := Button.new()
var clear_button := Button.new()
var import_apply := Button.new()
var import_summary := HudStyle.label("", HudStyle.SMALL_SIZE, &"text_dim")
var import_status := HudStyle.label("", HudStyle.SMALL_SIZE, &"good")
var loader: FileDialog = null
var parsed_files: Array[Dictionary] = []

func _init() -> void:
	name = "ClientDocsDialog"
	visible = false
	WindowPlace.fit(self, &"list")
	HudStyle.window_ground(self, HudStyle.WINDOW_MARGIN)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", HudStyle.GAP)
	add_child(column)
	close_button.name = "CloseButton"
	column.add_child(HudStyle.window_head(title, close, [], close_button))
	tabs.name = "GuideTabs"
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(tabs)
	column.add_child(tabs)

	var guide_tab := VBoxContainer.new()
	guide_tab.name = "Get Guide & Prompt"
	guide_tab.add_theme_constant_override("separation", HudStyle.GAP)
	guide_tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	guide_tab.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.add_child(guide_tab)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	guide_tab.add_child(intro)
	preview.name = "Preview"
	preview.editable = false
	preview.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	preview.custom_minimum_size.y = 220.0
	preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	preview.add_theme_font_override(&"font", HudStyle.monospace())
	preview.add_theme_font_size_override("font_size", HudStyle.TINY_SIZE)
	guide_tab.add_child(preview)
	note.name = "Note"
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	guide_tab.add_child(note)
	copy_button.name = "CopyBundle"
	save_button.name = "SaveBundle"
	HudStyle.window_button(copy_button, "Copy AI Prompt & Docs", &"primary", copy_bundle)
	HudStyle.window_button(save_button, "Save indemma-ai-guide.md…", &"", ask_save)
	guide_tab.add_child(HudStyle.window_foot([save_button, copy_button] as Array[Button]))

	var import_tab := VBoxContainer.new()
	import_tab.name = "Import AI Reply"
	import_tab.add_theme_constant_override("separation", HudStyle.GAP)
	import_tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	import_tab.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.add_child(import_tab)
	import_intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	import_tab.add_child(import_intro)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", HudStyle.GAP)
	HudStyle.window_button(paste_button, "Paste from clipboard", &"", paste_import)
	paste_button.name = "PasteImport"
	HudStyle.window_button(load_button, "Load file…", &"", ask_load)
	load_button.name = "LoadImport"
	HudStyle.window_button(clear_button, "Clear", &"", clear_import)
	clear_button.name = "ClearImport"
	actions.add_child(paste_button)
	actions.add_child(load_button)
	actions.add_child(clear_button)
	import_tab.add_child(actions)
	import_input.name = "ImportInput"
	import_input.placeholder_text = "Paste your AI assistant's reply with core.txt / characters/NAME.txt blocks here..."
	import_input.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	import_input.custom_minimum_size.y = 180.0
	import_input.size_flags_vertical = Control.SIZE_EXPAND_FILL
	import_input.add_theme_font_override(&"font", HudStyle.monospace())
	import_input.add_theme_font_size_override("font_size", HudStyle.TINY_SIZE)
	import_input.text_changed.connect(update_import_preview)
	import_tab.add_child(import_input)
	var summary_card := PanelContainer.new()
	summary_card.name = "ImportPreviewCard"
	summary_card.add_theme_stylebox_override("panel", HudStyle.panel(&"surface_well", 8.0, true))
	import_summary.name = "ImportSummary"
	import_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary_card.add_child(import_summary)
	import_tab.add_child(summary_card)
	import_status.name = "ImportStatus"
	import_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	import_tab.add_child(import_status)
	import_apply.name = "ImportApply"
	HudStyle.window_button(import_apply, "Apply & Reload", &"primary", apply_import)
	import_tab.add_child(HudStyle.window_foot([import_apply] as Array[Button]))
	update_import_preview()

func open(tab_index: int = 0) -> void:
	preview.text = ClientDocs.prompt()
	note.text = "Bundle includes conversion prompt, language manual, and shipped defaults (%d characters)." % ClientDocs.bundle().length()
	HudStyle.tint(note, &"text_dim")
	if tab_index >= 0 and tab_index < tabs.get_tab_count():
		tabs.current_tab = tab_index
	update_import_preview()
	DialogStack.present(self)

func copy_bundle() -> void:
	var text: String = ClientDocs.bundle()
	DisplayServer.clipboard_set(text)
	note.text = "Copied full AI prompt and language guide to clipboard (%d characters)." % text.length()
	HudStyle.tint(note, &"good")

func ask_save() -> void:
	if saver == null:
		saver = FileDialog.new()
		saver.file_mode = FileDialog.FILE_MODE_SAVE_FILE
		saver.access = FileDialog.ACCESS_FILESYSTEM
		saver.current_file = SAVE_NAME
		saver.add_filter("*.md", "Markdown guide")
		saver.file_selected.connect(save_bundle)
		add_child(saver)
	WindowPlace.popup(saver, Vector2i(720, 520))

func save_bundle(path: String) -> void:
	var text: String = ClientDocs.bundle()
	IoQueue.replace(path, text)
	note.text = "Saved %s (%d characters)." % [path.get_file(), text.length()]
	HudStyle.tint(note, &"good")

func paste_import() -> void:
	import_input.text = DisplayServer.clipboard_get()
	update_import_preview()

func ask_load() -> void:
	if loader == null:
		loader = FileDialog.new()
		loader.file_mode = FileDialog.FILE_MODE_OPEN_FILE
		loader.access = FileDialog.ACCESS_FILESYSTEM
		loader.add_filter("*.md, *.txt", "AI reply or rule files")
		loader.file_selected.connect(load_import_file)
		add_child(loader)
	WindowPlace.popup(loader, Vector2i(720, 520))

func load_import_file(path: String) -> void:
	var loaded: String = FileAccess.get_file_as_string(path)
	var hinted: String = ClientDocs.import_path_of(path.get_file())
	if not hinted.is_empty() and not "```" in loaded:
		loaded = "```" + hinted + "\n" + loaded + ("\n" if not loaded.ends_with("\n") else "") + "```\n"
	import_input.text = loaded
	import_status.text = "Loaded %s." % path.get_file()
	HudStyle.tint(import_status, &"text_dim")
	update_import_preview()

func clear_import() -> void:
	import_input.text = ""
	import_status.text = ""
	update_import_preview()

func update_import_preview() -> void:
	var raw: String = import_input.text
	if raw.strip_edges().is_empty():
		parsed_files = []
	else:
		parsed_files = ClientDocs.extract_import_files(raw)
	if parsed_files.is_empty():
		import_summary.text = "No rule files detected yet. Paste fenced core.txt or characters/NAME.txt blocks (or raw #alias/#bind lines)."
		HudStyle.tint(import_summary, &"text_dim")
		import_apply.disabled = true
		import_apply.tooltip_text = "Paste valid rule blocks first"
		return
	var lines: PackedStringArray = []
	var has_errors: bool = false
	for item: Dictionary in parsed_files:
		var errs: PackedStringArray = item["errors"]
		var count: int = TypedRead.int_of(item, "rules", 0)
		if errs.is_empty():
			lines.append("%s — %d %s · Syntax OK" % [item["path"], count, "rule" if count == 1 else "rules"])
		else:
			has_errors = true
			lines.append("%s — %d %s · %s" % [item["path"], errs.size(), "error" if errs.size() == 1 else "errors", "; ".join(errs.slice(0, 3))])
	import_summary.text = "\n".join(lines)
	HudStyle.tint(import_summary, &"warning" if has_errors else &"good")
	import_apply.disabled = has_errors
	import_apply.tooltip_text = "Fix syntax errors before importing" if has_errors else ""

func apply_import() -> void:
	update_import_preview()
	if import_apply.disabled or parsed_files.is_empty():
		return
	var base: String = str(config_root.call()) if config_root.is_valid() else InputProfile.ROOT
	if ScriptRun.refuses(base, "ClientDocsDialog"):
		return
	var folder: String = ConfigTree.folder(base)
	var written: PackedStringArray = []
	for item: Dictionary in parsed_files:
		var rel: String = str(item["path"])
		var dest: String = folder.path_join(rel)
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dest.get_base_dir()))
		if IoQueue.has_file(dest):
			IoQueue.replace(dest + ".bak", IoQueue.read_text(dest))
		IoQueue.replace(dest, str(item["body"]))
		written.append(rel)
	import_status.text = "Imported %s and reloaded rules." % ", ".join(written)
	HudStyle.tint(import_status, &"good")
	imported.emit(written)

func close() -> void:
	visible = false
