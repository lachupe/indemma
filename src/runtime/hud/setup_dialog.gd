class_name SetupDialog
extends PanelContainer

signal done(words: String)
signal own_asked

var root: String = ""
var character: String = ""
var title := HudStyle.text("Set up keys, aliases and actions", HudStyle.WINDOW_SIZE, &"title")
var close_button := Button.new()
var page := SetupPage.new()
var question := VBoxContainer.new()
var question_label := HudStyle.text("", HudStyle.SMALL_SIZE, &"warning")
var keep_button := Button.new()
var replace_button := Button.new()
var _class: String = ""
var _empty: bool = false

func _init() -> void:
	name = "SetupDialog"
	visible = false
	WindowPlace.fit(self, &"list")
	HudStyle.window_ground(self, HudStyle.WINDOW_MARGIN)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", HudStyle.GAP)
	add_child(column)
	close_button.name = "CloseButton"
	column.add_child(HudStyle.window_head(title, close, [], close_button))
	question.name = "Question"
	question.visible = false
	question.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	question_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	question.add_child(question_label)
	var answers := HBoxContainer.new()
	answers.add_theme_constant_override("separation", HudStyle.GAP)
	HudStyle.window_button(keep_button, "Keep them", &"", func() -> void: question.visible = false)
	HudStyle.window_button(replace_button, "Replace them", &"danger", write)
	answers.add_child(keep_button)
	answers.add_child(replace_button)
	question.add_child(answers)
	column.add_child(question)
	column.add_child(page)
	page.back_button.visible = false
	page.starter.item_selected.connect(func(_index: int) -> void: question.visible = false)
	page.use_asked.connect(func(class_id: String) -> void: ask(class_id, false))
	page.empty_asked.connect(func() -> void: ask("", true))
	page.own_asked.connect(func() -> void: own_asked.emit())
	page.own_done.connect(close)

func open(user_root: String, played: String, class_id: String, race_id: String) -> void:
	root = user_root
	character = played
	question.visible = false
	page.open(class_id, race_id, not played.is_empty(), false)
	DialogStack.present(self)

func ask(class_id: String, empty: bool) -> void:
	_class = class_id
	_empty = empty
	page.wait(true)
	IoQueue.ask(CharConfigCopy.players_files.bind(root, character), ConfigTree.folder(root), take_files)

func take_files(files: PackedStringArray) -> void:
	page.wait(false)
	if files.is_empty():
		write()
		return
	question_label.text = "%s %s lines of your own. Replace them with %s? Each file is kept beside itself as .bak." % [
		" and ".join(files), "holds" if files.size() == 1 else "hold", "empty files" if _empty else "the proposed setup"]
	question.visible = true

func write() -> void:
	question.visible = false
	page.wait(true)
	IoQueue.ask(CharConfigCopy.set_up.bind(root, character, _class, _empty), ConfigTree.folder(root), written)

func written(made: CharConfigCopy.Outcome) -> void:
	page.wait(false)
	if not made.why.is_empty():
		page.say(made.refused("Nothing changed"))
		return
	var names: PackedStringArray = []
	for path: String in made.files:
		names.append(path.get_file())
	page.say("Written: %s." % ", ".join(names))
	done.emit(page.status.text)

func close() -> void:
	visible = false
