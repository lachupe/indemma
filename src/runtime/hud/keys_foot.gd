class_name KeysFoot
extends VBoxContainer

const HELP: PackedStringArray = [
	"Select a binding above, press a new key or mouse button, then Save. Reset restores the default. Mouse Left and Mouse Right are separate from the arrow keys.",
	"Command line shortcuts only apply in the game input. Other text fields keep their editing keys.",
	"The ghost: Alt with W A S D Q E sends the eyes one room ahead to look; they come back when Alt is let go.",
	"Esc closes the top-most window; in a text field it leaves the field (the command line keeps its text); in play it closes the"
		+ " large map, frees the pointer in first person, or brings the camera back to the character. Ctrl+Shift+Esc opens this window by default.",
	"Space: a tap flees (sent when the key is let go). Held, a left click on a neighbouring room escapes that way; on the character's own room it just escapes.",
	"A left click on a figure, or on its row of the room card, examines it and opens its actions; a right click makes it the target; a double click gives it a new label. Tab goes to the next target, Shift+Tab back, Ctrl+Tab to the next ally.",
	"First person: the mouse looks around, W and S go ahead and back, A and D to the sides, Q and E down and up, the keypad keeps"
		+ " its compass; a click picks whoever is under the crosshair. Esc frees the pointer, Esc again takes it back.",
	"Map and minimap: right drag orbits, middle or Shift+left drag pans, the wheel zooms. A right click on the map targets what it points at; on the minimap it opens the room menu, and a double click brings it back.",
	"Typed lines: `;` between commands; # commands are the client's (#help lists them). A word without # goes to MUME.",
]
var head := Button.new()
var well := PanelContainer.new()
var body := ScrollContainer.new()
var help := HudStyle.text("", HudStyle.SMALL_SIZE, &"text")
var open: bool = false

func _init() -> void:
	name = "KeysFoot"
	add_theme_constant_override("separation", 4)
	HudStyle.bare_button(head, "", HudStyle.SMALL_SIZE)
	head.alignment = HORIZONTAL_ALIGNMENT_LEFT
	head.pressed.connect(func() -> void: set_open(not open))
	add_child(head)
	well.name = "Well"
	well.add_theme_stylebox_override("panel", HudStyle.panel(&"surface_well", 6.0, false))
	add_child(well)
	body.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.clip_contents = true
	body.custom_minimum_size.y = 104.0
	well.add_child(body)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 8)
	body.add_child(column)
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	help.add_theme_constant_override("line_spacing", 2)
	help.text = "\n\n".join(HELP)
	column.add_child(help)
	set_open(false)

func set_open(on: bool) -> void:
	open = on
	well.visible = on
	body.visible = on
	head.text = ("▾ " if on else "▸ ") + "Default controls and how to change them"
