class_name ClosingPanel
extends Control

const WIDTH: float = 420.0
const TITLE: String = "Closing Indemma"
const SHADERS: String = "Keeping the compiled shaders"
const MODELS: String = "Finishing the model being read"
const ENDING: String = "Saving and ending the game"
const STEPS: PackedStringArray = [MODELS, SHADERS, ENDING]
const DRAWN_FRAMES: int = 2
const DRAWN_MOST_MS: int = 400

var region := Callable()
var _visible_draws: int = 0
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
	card.name = "Card"
	card.custom_minimum_size.x = WIDTH
	card.add_theme_stylebox_override("panel", HudStyle.panel(HudStyle.ink(null, &"surface_window"), 16.0, true))
	add_child(card)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", HudStyle.GAP_GROUP)
	card.add_child(rows)
	rows.add_child(HudStyle.text(TITLE, HudStyle.TITLE_SIZE, &"title"))
	bar.figures.visible = false
	rows.add_child(bar)
	rows.add_child(line)
	resized.connect(place)

func place() -> void:
	card.reset_size()
	var area: Rect2 = region.call(card.get_combined_minimum_size()) if region.is_valid() else Rect2(Vector2.ZERO, size)
	if not area.has_area():
		area = Rect2(Vector2.ZERO, size)
	card.position = (area.position + (area.size - card.size) * 0.5).round()

func show_step(step: String) -> void:
	bar.set_value(STEPS.find(step) + 1, STEPS.size())
	line.text = step
	visible = true
	place()

func _count_visible_draw() -> void:
	if RenderingServer.render_loop_enabled and DisplayServer.window_can_draw() and is_visible_in_tree():
		_visible_draws += 1

func drawn(step: String) -> bool:
	show_step(step)
	if DisplayServer.get_name() == "headless":
		return false
	var until: int = Time.get_ticks_msec() + DRAWN_MOST_MS
	_visible_draws = 0
	RenderingServer.frame_post_draw.connect(_count_visible_draw)
	while _visible_draws < DRAWN_FRAMES and Time.get_ticks_msec() < until:
		await get_tree().process_frame
	RenderingServer.frame_post_draw.disconnect(_count_visible_draw)
	return _visible_draws >= DRAWN_FRAMES
