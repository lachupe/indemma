class_name InputSettingsPage
extends VBoxContainer

const SLIDER_WIDTH: float = 176.0
const READOUT_WIDTH: float = 44.0

var controller: CameraController = null
var remember: Callable = Callable()
var sliders: Dictionary[StringName, HSlider] = {}
var readouts: Dictionary[StringName, Label] = {}
var ticks: Dictionary[StringName, CheckBox] = {}
var reset_button := Button.new()

func _init() -> void:
	name = "InputSettingsPage"
	add_theme_constant_override("separation", HudStyle.GAP_ROW)
	add_to_group(SettingsWindow.ROWS_PAGE)

func section(words: String) -> void:
	if get_child_count() > 0:
		var gap := Control.new()
		gap.custom_minimum_size.y = float(HudStyle.GAP_GROUP)
		add_child(gap)
	HudStyle.group_heading(self, words)

func bind(camera: CameraController, on_save: Callable) -> void:
	controller = camera
	remember = on_save
	section("Mouse")
	add_slider(&"sensitivity", "Mouse sensitivity", 0.25, 2.5, 0.05,
		"Applies to first-person look and third-person orbit",
		func(value: float) -> void:
			if controller != null:
				controller.set_mouse_sensitivity(value))
	add_tick(&"invert_y", "Invert vertical look (Y)", "Push mouse forward to look up",
		func(pressed: bool) -> void:
			if controller != null:
				controller.set_mouse_invert_y(pressed)
				save())
	add_tick(&"invert_x", "Invert horizontal look (X)", "",
		func(pressed: bool) -> void:
			if controller != null:
				controller.set_mouse_invert_x(pressed)
				save())
	add_slider(&"wheel_zoom", "Mouse wheel zoom speed", 0.5, 2.0, 0.1,
		"How quickly each scroll notch zooms the map camera",
		func(value: float) -> void:
			if controller != null:
				controller.set_wheel_zoom_speed(value))
	add_tick(&"third_mouse_look", "Mouse turns the camera in third person",
		"Hide the cursor while moving in third person (Esc frees it)",
		func(pressed: bool) -> void:
			if controller != null:
				controller.set_third_mouse_look(pressed)
				save())
	section("Keyboard & Movement")
	add_tick(&"relative_keys", "Letters follow the camera",
		"W/A/S/D walk relative to camera heading instead of compass north",
		func(pressed: bool) -> void:
			if controller != null:
				controller.third_keys.on = pressed
				save())
	var spacer := Control.new()
	spacer.custom_minimum_size.y = float(HudStyle.GAP)
	add_child(spacer)
	HudStyle.window_button(reset_button, "Reset input defaults", &"", reset_defaults)
	reset_button.name = "ResetInputDefaults"
	add_child(SettingsWindow.row("", reset_button))
	refresh()

func add_slider(key: StringName, words: String, least: float, most: float, step_by: float, note: String, on_change: Callable) -> void:
	var holder := HBoxContainer.new()
	holder.name = String(key) + "Holder"
	holder.add_theme_constant_override("separation", HudStyle.GAP)
	var bar := HSlider.new()
	bar.name = String(key)
	bar.min_value = least
	bar.max_value = most
	bar.step = step_by
	bar.custom_minimum_size = Vector2(SLIDER_WIDTH, HudStyle.HIT)
	HudStyle.keep_keys_away(bar)
	var readout := HudStyle.text("", HudStyle.SMALL_SIZE, &"text_dim")
	readout.name = String(key) + "Value"
	readout.custom_minimum_size.x = READOUT_WIDTH
	readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	readout.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bar.value_changed.connect(func(at: float) -> void:
		readout.text = "%d%%" % roundi(at * 100.0)
		on_change.call(at))
	bar.drag_ended.connect(func(_moved: bool) -> void: save())
	holder.add_child(bar)
	holder.add_child(readout)
	add_child(SettingsWindow.row(words, holder, note))
	sliders[key] = bar
	readouts[key] = readout

func add_tick(key: StringName, words: String, note: String, on_toggle: Callable) -> void:
	var box := CheckBox.new()
	box.name = String(key)
	box.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(box)
	box.toggled.connect(on_toggle)
	add_child(SettingsWindow.row(words, box, note))
	ticks[key] = box

func save() -> void:
	if remember.is_valid():
		remember.call()

func reset_defaults() -> void:
	if controller != null:
		controller.set_mouse_sensitivity(1.0)
		controller.set_mouse_invert_x(false)
		controller.set_mouse_invert_y(false)
		controller.set_wheel_zoom_speed(1.0)
		controller.set_third_mouse_look(true)
		controller.third_keys.on = true
	refresh()
	save()

func refresh() -> void:
	if controller == null:
		return
	var sens: float = controller.mouse_sensitivity
	if sliders.has(&"sensitivity"):
		sliders[&"sensitivity"].set_value_no_signal(sens)
		readouts[&"sensitivity"].text = "%d%%" % roundi(sens * 100.0)
	var zoom: float = controller.wheel_zoom_speed
	if sliders.has(&"wheel_zoom"):
		sliders[&"wheel_zoom"].set_value_no_signal(zoom)
		readouts[&"wheel_zoom"].text = "%d%%" % roundi(zoom * 100.0)
	if ticks.has(&"invert_y"):
		ticks[&"invert_y"].set_pressed_no_signal(controller.mouse_invert_y)
	if ticks.has(&"invert_x"):
		ticks[&"invert_x"].set_pressed_no_signal(controller.mouse_invert_x)
	if ticks.has(&"third_mouse_look"):
		ticks[&"third_mouse_look"].set_pressed_no_signal(controller.third_mouse_look)
	if ticks.has(&"relative_keys"):
		ticks[&"relative_keys"].set_pressed_no_signal(controller.third_keys.on)
