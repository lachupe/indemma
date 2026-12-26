class_name ClosingPanel
extends Control

const WIDTH: float = 420.0
const TITLE: String = "Closing Indemma"
const SHADERS: String = "Keeping the compiled shaders"
const MODELS: String = "Finishing the model being read"
const SAVING: String = "Saving what you learned"
const ENDING: String = "Ending the game"
const STEPS: PackedStringArray = [MODELS, SHADERS, SAVING, ENDING]

var card := PanelContainer.new()
var bar := Meter.new(&"accent")
var line := HudStyle.text("", HudStyle.SMALL_SIZE, &"text_dim")

func _init() -> void:
	name = "ClosingPanel"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 100
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.name = "Shade"
	shade.color = HudStyle.ink(null, &"surface_window")
	shade.color.a = 1.0
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var middle := CenterContainer.new()
	middle.name = "Middle"
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	middle.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(middle)
	card.name = "Card"
	card.custom_minimum_size.x = WIDTH
	card.add_theme_stylebox_override("panel", HudStyle.panel(HudStyle.ink(null, &"surface_window"), 16.0, true))
	middle.add_child(card)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", HudStyle.GAP_GROUP)
	card.add_child(rows)
	rows.add_child(HudStyle.text(TITLE, HudStyle.TITLE_SIZE, &"title"))
	bar.figures.visible = false
	rows.add_child(bar)
	rows.add_child(line)

func show_step(step: String) -> void:
	bar.set_value(STEPS.find(step) + 1, STEPS.size())
	line.text = step
	visible = true

func drawn(step: String) -> void:
	show_step(step)
	if DisplayServer.get_name() == "headless":
		return
	for frame: int in 2:
		await get_tree().process_frame
