class_name ShareTable
extends GridContainer

const SEND: String = "Send"
const EXAMINE: String = "Examine"

var sends: Dictionary[String, CheckBox] = {}
var looks: Dictionary[String, CheckBox] = {}

func _init() -> void:
	name = "ShareTable"
	columns = 3
	add_theme_constant_override("h_separation", 24)
	for heading: String in ["", SEND, EXAMINE]:
		add_child(HudStyle.text(heading, HudStyle.BODY_SIZE, &"accent"))
	for part: String in FindsShare.FINDS:
		var words: Label = HudStyle.text(FindsShare.FIND_WORDS[part], HudStyle.BODY_SIZE)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		add_child(words)
		var send: CheckBox = box("Send" + part.capitalize())
		sends[part] = send
		if not part in Collector.KINDS:
			add_child(Control.new())
			continue
		var examine: CheckBox = box("Examine" + part.capitalize())
		looks[part] = examine
		examine.disabled = true
		examine.tooltip_text = "Needs %s" % SEND
		send.toggled.connect(func(on: bool) -> void:
			examine.disabled = not on
			if not on:
				examine.button_pressed = false)

func box(called: String) -> CheckBox:
	var made := CheckBox.new()
	made.name = called
	made.focus_mode = Control.FOCUS_NONE
	add_child(made)
	return made

func show_examined(examined: Dictionary[String, bool]) -> void:
	for kind: String in looks:
		looks[kind].button_pressed = sends[kind].button_pressed and examined.get(kind, false)

func examined() -> Dictionary[String, bool]:
	var out: Dictionary[String, bool] = {}
	for kind: String in looks:
		out[kind] = looks[kind].button_pressed
	return out

func set_words(size_now: int, colour: Color) -> void:
	for child: Node in get_children():
		if child is Label:
			(child as Label).add_theme_font_size_override("font_size", size_now)
			(child as Label).add_theme_color_override("font_color", colour)
