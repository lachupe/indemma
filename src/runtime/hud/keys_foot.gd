class_name KeysFoot
extends VBoxContainer

# The foot of Settings › Keys and aliases › Bindings (FEAT.367): the inputs no binding can change (InputBindings.NATIVE,
# spec rule 4: camera drag and wheel, Space held with a click, Tab completing, the text fields' editing keys), read
# only, and the help the old "Mouse and more" tab held (FIX.469): what Escape, Space, the clicks, the views and the
# ghost do. One fold: its head opens and closes it; open as shipped, so that a first look finds it.

## The help under the fixed inputs, a paragraph each: what the binding list cannot show.
const HELP: PackedStringArray = [
	"The ghost: Alt with W A S D Q E, or Alt with the keypad, sends the eyes one room ahead to look; they come back when Alt is let go.",
	"Esc closes the top-most window; in a text field it leaves the field (the command line keeps its text); in play it closes the"
		+ " large map, frees the pointer in first person, or brings the camera back to the character. Ctrl+Shift+Esc always opens this window.",
	"Space: a tap flees (sent when the key is let go). Held, a left click on a neighbouring room escapes that way; on the character's own room it just escapes.",
	"A left click on a figure, or on its row of the room card, selects it and opens its card; a double click makes it the target. Tab goes to the next target, Shift+Tab back, Ctrl+Tab to the next ally.",
	"First person: the mouse looks around, W and S go ahead and back, A and D to the sides, Q and E down and up, the keypad keeps"
		+ " its compass; a click picks whoever is under the crosshair. Esc frees the pointer, Esc again takes it back.",
	"Map and minimap: right click opens the room menu, right drag orbits, middle or Shift+left drag pans, the wheel zooms; a double click on the minimap brings it back.",
	"Typed lines: `;` between commands; # commands are the client's (#help lists them). A word without # goes to MUME.",
]
## The contexts' words in the fixed list.
const CONTEXT_WORDS: Dictionary[String, String] = {"play": "play", "text": "typing"}

var head := Button.new()
var well := PanelContainer.new()
var body := ScrollContainer.new()
var grid := GridContainer.new()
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
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 2)
	column.add_child(grid)
	for written: String in InputBindings.NATIVE:
		var split: Array[String] = InputBindings.split_context(written)
		var input: Label = HudStyle.text("%s (%s)" % [split[1], CONTEXT_WORDS.get(split[0], split[0])], HudStyle.SMALL_SIZE, &"text_dim")
		grid.add_child(input)
		var meaning: Label = HudStyle.text(InputBindings.NATIVE[written], HudStyle.SMALL_SIZE, &"text")
		meaning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		meaning.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(meaning)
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
	head.text = ("▾ " if on else "▸ ") + "Fixed inputs and the mouse (cannot be rebound)"
