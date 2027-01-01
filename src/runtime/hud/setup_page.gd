class_name SetupPage
extends VBoxContainer

signal use_asked(class_id: String)
signal own_asked
signal empty_asked
signal own_done
signal back_asked

const INTRO: String = "The game's own keys work as they are. On top of them go your files: core.txt, shared by all your characters, and one file a character. " \
	+ "This is what the proposed ones hold; both are yours to change afterwards."
const NONE: String = "None"
const USE: String = "Use starter setup"
const GO_ON: String = "Go on with your files"

var intro := HudStyle.text(INTRO, HudStyle.SMALL_SIZE, &"text_dim")
var starter_row := HBoxContainer.new()
var starter := OptionButton.new()
var well := VBoxContainer.new()
var status := HudStyle.text("", HudStyle.SMALL_SIZE, &"good")
var use_button := Button.new()
var own_button := Button.new()
var empty_button := Button.new()
var back_button := Button.new()
var own_files: bool = false
var _ids: Array[String] = []

func _init() -> void:
	name = "SetupPage"
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", HudStyle.GAP)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(intro)
	starter_row.add_theme_constant_override("separation", HudStyle.GAP)
	starter_row.add_child(HudStyle.text("Starter for this character", HudStyle.SMALL_SIZE, &"text_dim"))
	starter.name = "Starter"
	starter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	starter.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(starter)
	starter.add_item(NONE)
	_ids.append("")
	for id: String in ConfigTree.template_classes():
		starter.add_item(id.capitalize())
		_ids.append(id)
	starter.item_selected.connect(func(_index: int) -> void: explain())
	starter_row.add_child(starter)
	add_child(starter_row)
	well.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	add_child(HudStyle.scroll_body(well))
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.visible = false
	add_child(status)
	HudStyle.window_button(back_button, "Back", &"", func() -> void: back_asked.emit())
	HudStyle.window_button(empty_button, "Start empty", &"", func() -> void: empty_asked.emit())
	HudStyle.window_button(own_button, "Bring my own…", &"", func() -> void: own_asked.emit())
	HudStyle.window_button(use_button, USE, &"primary", use)
	empty_button.tooltip_text = "The shipped keys alone, and empty files of your own"
	own_button.tooltip_text = "Convert the settings of another client, or read files you have"
	add_child(HudStyle.window_foot([back_button, empty_button, own_button, use_button] as Array[Button]))
	explain()

func open(class_id: String, race_id: String, for_character: bool, back: bool) -> void:
	own_files = false
	use_button.text = USE
	status.visible = false
	starter_row.visible = for_character
	back_button.visible = back
	starter.select(maxi(_ids.find(ConfigTree.template_for(class_id, race_id)), 0) if for_character else 0)
	explain()

func class_chosen() -> String:
	return _ids[starter.selected] if starter.selected >= 0 and starter.selected < _ids.size() else ""

func use() -> void:
	if own_files:
		own_done.emit()
	else:
		use_asked.emit(class_chosen())

func wait(busy: bool) -> void:
	for button: Button in [use_button, own_button, empty_button, back_button, starter]:
		button.disabled = busy

func imported(files: PackedStringArray) -> void:
	own_files = true
	use_button.text = GO_ON
	say("Your files are in: %s." % ", ".join(files))

func say(words: String) -> void:
	status.text = words
	status.visible = not words.is_empty()

func explain() -> void:
	for child: Node in well.get_children():
		well.remove_child(child)
		child.queue_free()
	explain_file("For all your characters (core.txt)", ConfigTree.TEMPLATES.path_join(ConfigTree.CORE + ".txt"))
	if not class_chosen().is_empty():
		explain_file("For this character", ConfigTree.template_path(class_chosen()))

func explain_file(words: String, path: String) -> void:
	HudStyle.group_heading(well, words)
	for section: Dictionary in ConfigText.sections(ConfigTree.text_at(path)):
		var title: Label = HudStyle.text(str(section["title"]), HudStyle.SMALL_SIZE, &"text")
		HudStyle.embolden(title)
		well.add_child(title)
		var says: Label = HudStyle.text(str(section["words"]).replace("`", ""), HudStyle.SMALL_SIZE, &"text_dim")
		says.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		well.add_child(says)
