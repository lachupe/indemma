class_name LookWindow
extends PanelContainer

# The first start's look step (FEAT.493, slice 4; Fable's wizard picture of 2026-12-04, "Choose your look"): the
# palettes offered as three cards (LookCards), Westmarch chosen already, a click applying at once, and Continue. It
# stands once, before the start window, on a client whose settings keep no palette yet (Hud.look_chosen, read by
# StartController.open_start()); later the same cards stand on Settings › Appearance.

## Continue was pressed: the palette shown is the one chosen.
signal done

var title := HudStyle.label("Choose your look", HudStyle.WINDOW_SIZE, &"title")
var cards := LookCards.new()
var continue_button := Button.new()

func _init() -> void:
	name = "LookWindow"
	visible = false
	HudStyle.window_ground(self, HudStyle.WINDOW_MARGIN)
	WindowPlace.fit(self, &"workspace")
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", HudStyle.GAP_GROUP)
	add_child(column)
	# A step screen: its way on is the word in its foot, no "×" (as the start window).
	var head := VBoxContainer.new()
	head.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	head.add_child(HudStyle.text("First start", HudStyle.SMALL_SIZE, &"text_dim"))
	head.add_child(HudStyle.window_head(title, Callable()))
	column.add_child(head)
	var words := HudStyle.text("A palette for every window and the HUD. You can change it any time in Settings › Appearance.",
		HudStyle.SMALL_SIZE, &"text_dim")
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(words)
	column.add_child(cards)
	HudStyle.window_button(continue_button, "Continue", &"primary", func() -> void: finish())
	continue_button.focus_mode = Control.FOCUS_ALL
	column.add_child(HudStyle.window_foot([continue_button] as Array[Button]))

## Shows the cards with `palette`'s choice ringed.
func open(palette: HudPalette) -> void:
	cards.bind(palette)
	visible = true
	if is_inside_tree():
		continue_button.grab_focus()

func finish() -> void:
	visible = false
	done.emit()

## Enter is Continue while the window stands.
func _unhandled_key_input(event: InputEvent) -> void:
	if not visible:
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		finish()
		get_viewport().set_input_as_handled()
