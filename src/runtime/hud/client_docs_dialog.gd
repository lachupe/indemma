class_name ClientDocsDialog
extends PanelContainer

signal imported(files: PackedStringArray)

const IMPORT_TAB: int = 1
const FILES_NAMED: int = 4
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
	"Paste your AI assistant's full reply, load a saved file, or put core.txt and characters/NAME.txt into the import folder and read them. "
	+ "A line that cannot be read, or that runs a script, is listed and left out. A file replaced is kept as .bak.",
	HudStyle.SMALL_SIZE, &"text_dim")
var import_input := TextEdit.new()
var paste_button := Button.new()
var load_button := Button.new()
var clear_button := Button.new()
var folder_button := Button.new()
var read_button := Button.new()
var left_out := TextEdit.new()
var import_apply := Button.new()
var import_summary := HudStyle.label("", HudStyle.SMALL_SIZE, &"text_dim")
var import_status := HudStyle.label("", HudStyle.SMALL_SIZE, &"good")
var loader: FileDialog = null
var paths := PathTeller.new()
var parsed_files: Array[Dictionary] = []
var _importing: bool = false
var _rules_found: int = 0
var _from_folder: bool = false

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
	var actions := HFlowContainer.new()
	actions.add_theme_constant_override("h_separation", HudStyle.GAP)
	actions.add_theme_constant_override("v_separation", HudStyle.GAP_ROW)
	HudStyle.window_button(paste_button, "Paste from clipboard", &"", paste_import)
	paste_button.name = "PasteImport"
	HudStyle.window_button(load_button, "Load file…", &"", ask_load)
	load_button.name = "LoadImport"
	HudStyle.window_button(clear_button, "Clear", &"", clear_import)
	clear_button.name = "ClearImport"
	actions.add_child(paste_button)
	actions.add_child(load_button)
	actions.add_child(clear_button)
	actions.add_child(HudStyle.window_button(folder_button, "Copy import folder path", &"", copy_import_folder))
	folder_button.name = "CopyImportFolderPath"
	actions.add_child(HudStyle.window_button(read_button, "Read import folder", &"", read_import_folder))
	read_button.name = "ReadImportFolder"
	import_tab.add_child(actions)
	import_input.name = "ImportInput"
	import_input.placeholder_text = "Paste your AI assistant's reply with core.txt / characters/NAME.txt blocks here..."
	import_input.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	import_input.custom_minimum_size.y = 120.0
	import_input.size_flags_vertical = Control.SIZE_EXPAND_FILL
	import_input.add_theme_font_override(&"font", HudStyle.monospace())
	import_input.add_theme_font_size_override("font_size", HudStyle.TINY_SIZE)
	import_input.text_changed.connect(update_import_preview)
	import_tab.add_child(import_input)
	var found := VBoxContainer.new()
	found.add_theme_constant_override("separation", HudStyle.GAP)
	var found_body: ScrollContainer = HudStyle.scroll_body(found)
	found_body.custom_minimum_size.y = 120.0
	import_tab.add_child(found_body)
	var summary_card := PanelContainer.new()
	summary_card.name = "ImportPreviewCard"
	summary_card.add_theme_stylebox_override("panel", HudStyle.panel(&"surface_well", 8.0, true))
	import_summary.name = "ImportSummary"
	import_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary_card.add_child(import_summary)
	found.add_child(summary_card)
	left_out.name = "LeftOut"
	left_out.editable = false
	left_out.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	left_out.custom_minimum_size.y = 80.0
	left_out.add_theme_font_override(&"font", HudStyle.monospace())
	left_out.add_theme_font_size_override("font_size", HudStyle.TINY_SIZE)
	left_out.visible = false
	found.add_child(left_out)
	import_status.name = "ImportStatus"
	import_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	import_tab.add_child(import_status)
	import_apply.name = "ImportApply"
	HudStyle.window_button(import_apply, "Import", &"primary", apply_import)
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
	WindowPlace.popup(saver, Vector2i(720, 520), "SaveGuideDialog")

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
	WindowPlace.popup(loader, Vector2i(720, 520), "LoadGuideDialog")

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
	_from_folder = false
	import_input.text = ""
	import_status.text = ""
	update_import_preview()

func update_import_preview() -> void:
	if _from_folder and import_input.text.is_empty():
		return
	_from_folder = false
	var files: Array[Dictionary] = []
	if not import_input.text.strip_edges().is_empty():
		files = ClientDocs.extract_import_files(import_input.text)
	show_files(files)

func root_folder() -> String:
	return str(config_root.call()) if config_root.is_valid() else ScriptRun.players(InputProfile.ROOT)

func import_folder() -> String:
	return ConfigTree.folder(root_folder()).path_join(ConfigTree.IMPORTS)

func copy_import_folder() -> void:
	if ScriptRun.refuses(root_folder(), "ClientDocsDialog"):
		return
	DirAccess.make_dir_recursive_absolute(import_folder().path_join(ConfigTree.CHARACTERS))
	HudStyle.tint(import_status, &"text_dim")
	import_status.text = paths.tell("Import folder", import_folder())

func read_import_folder() -> void:
	_from_folder = true
	import_input.text = ""
	var found: Dictionary = ClientDocs.folder_files(import_folder())
	var files: Array[Dictionary] = found["files"]
	var skipped: PackedStringArray = found["skipped"]
	show_files(files)
	import_status.text = "No core.txt, characters/NAME.txt or include/NAME.txt in %s." % ProjectSettings.globalize_path(import_folder()) if files.is_empty() \
		else "Read from the import folder; press Import to use them."
	if not skipped.is_empty():
		import_status.text += " %d skipped, not a name the game knows." % skipped.size()
		left_out.text = ("Skipped: %s\n" % ", ".join(skipped) + left_out.text).strip_edges()
		left_out.visible = true
	HudStyle.tint(import_status, &"warning" if files.is_empty() or not skipped.is_empty() else &"text_dim")

func show_files(files: Array[Dictionary]) -> void:
	parsed_files = files
	var lines: PackedStringArray = []
	var problems: PackedStringArray = []
	var rules: int = 0
	for item: Dictionary in files:
		var errors: PackedStringArray = item["errors"]
		var count: int = TypedRead.int_of(item, "rules", 0)
		rules += count
		problems.append_array(errors)
		lines.append("%s — %d %s · %s" % [item["path"], count, "rule" if count == 1 else "rules",
			"Syntax OK" if errors.is_empty() else "%d left out" % errors.size()])
	left_out.text = "\n".join(problems)
	left_out.visible = not problems.is_empty()
	_rules_found = rules
	import_apply.disabled = rules == 0 or _importing
	import_apply.tooltip_text = "Nothing to import yet" if rules == 0 else ""
	import_summary.text = "\n".join(lines) if not files.is_empty() \
		else "No rule files detected yet. Paste fenced core.txt or characters/NAME.txt blocks (or raw #alias/#bind lines)."
	HudStyle.tint(import_summary, &"text_dim" if files.is_empty() else &"good" if problems.is_empty() else &"warning")

func apply_import() -> void:
	if import_apply.disabled or parsed_files.is_empty():
		return
	var base: String = root_folder()
	if ScriptRun.refuses(base, "ClientDocsDialog"):
		return
	var written: PackedStringArray = []
	var texts: Dictionary[String, String] = {}
	var dropped: int = 0
	for item: Dictionary in parsed_files:
		var rel: String = str(item["path"])
		var errors: PackedStringArray = item["errors"]
		texts[ConfigTree.folder(base).path_join(rel)] = str(item["body"])
		dropped += errors.size()
		written.append(rel)
	_importing = true
	import_apply.disabled = true
	IoQueue.ask(CharConfigCopy.import_all.bind(base, texts), ConfigTree.folder(base), import_answered.bind(written, dropped))

func import_answered(made: CharConfigCopy.Outcome, written: PackedStringArray, dropped: int) -> void:
	_importing = false
	import_apply.disabled = _rules_found == 0
	if not made.why.is_empty():
		import_status.text = made.refused("Nothing was imported")
		HudStyle.tint(import_status, &"warning")
		return
	import_status.text = "Imported %s and reloaded rules.%s" % [", ".join(written) if written.size() <= FILES_NAMED else "%d files" % written.size(),
		" %d %s left out; see the comments in the files." % [dropped, "line was" if dropped == 1 else "lines were"] if dropped > 0 else ""]
	HudStyle.tint(import_status, &"good" if dropped == 0 else &"warning")
	imported.emit(written)

func close() -> void:
	visible = false
