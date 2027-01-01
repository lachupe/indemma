class_name KeyCaptureControl
extends VBoxContainer

signal input_changed(written: String)
signal capture_note(words: String)

const MODE_KEY: int = 0
const MODE_MOUSE: int = 1
const MOUSE_BUTTONS: Array[MouseButton] = [
	MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE,
	MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT,
	MOUSE_BUTTON_XBUTTON1, MOUSE_BUTTON_XBUTTON2,
]
const MOUSE_LABELS: PackedStringArray = [
	"Mouse Left", "Mouse Right", "Middle",
	"Wheel Up", "Wheel Down", "Wheel Left", "Wheel Right",
	"Mouse 4", "Mouse 5",
]
const TARGET_VALUES: PackedStringArray = ["", "mob", "player", "item", "door", "room"]
const TARGET_LABELS: PackedStringArray = ["Anywhere", "On mob ($mob)", "On player ($player)", "On item ($item)", "On door ($door, $dir)", "On room ($room)"]
const RECORD_IDLE: String = "Record Key…"
const RECORD_WAIT: String = "Press key… (Esc cancels)"
const PAD_IDLE: String = "Click, double-click, or scroll here to record mouse input"
const PAD_ACTIVE: String = "Listening — click or scroll inside this pad (Esc cancels)"

class MousePad extends Button:
	signal mouse_recorded(event: InputEventMouseButton)

	var armed: bool = false

	func _init() -> void:
		name = "MouseRecordPad"
		text = PAD_IDLE
		clip_text = true
		alignment = HORIZONTAL_ALIGNMENT_CENTER
		custom_minimum_size = Vector2(180.0, HudStyle.WINDOW_HIT + 6.0)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
		HudStyle.keep_keys_away(self)

	func capture_event(click: InputEventMouseButton) -> void:
		if not armed or not click.pressed:
			return
		set_armed(false)
		mouse_recorded.emit(click)

	func _gui_input(event: InputEvent) -> void:
		var click := event as InputEventMouseButton
		if click == null or not click.pressed:
			return
		if not armed:
			if click.button_index == MOUSE_BUTTON_LEFT and not (click.ctrl_pressed or click.alt_pressed or click.shift_pressed or click.meta_pressed or click.double_click):
				set_armed(true)
				accept_event()
				return
		mouse_recorded.emit(click)
		set_armed(false)
		accept_event()

	func set_armed(on: bool) -> void:
		armed = on
		text = PAD_ACTIVE if on else PAD_IDLE
		HudStyle.set_role(self, &"primary" if on else &"")

var mode: int = MODE_KEY
var capturing: bool = false
var _syncing: bool = false
var _combo_codes: Array[Key] = []
var _combo_phys: Array[Key] = []
var _cap_ctrl: bool = false
var _cap_alt: bool = false
var _cap_shift: bool = false
var _cap_meta: bool = false
var _lone_mod: Key = KEY_NONE
var _had_non_mod: bool = false

var mode_row := HBoxContainer.new()
var key_mode_button := Button.new()
var mouse_mode_button := Button.new()
var mode_group := ButtonGroup.new()
var key_pane := VBoxContainer.new()
var input_field := LineEdit.new()
var record_button := Button.new()
var bind_esc_button := Button.new()
var physical_box := CheckBox.new()
var mouse_pane := VBoxContainer.new()
var mouse_pad := MousePad.new()
var mod_ctrl := CheckBox.new()
var mod_alt := CheckBox.new()
var mod_shift := CheckBox.new()
var mod_meta := CheckBox.new()
var mouse_button_picker := OptionButton.new()
var double_box := CheckBox.new()
var target_picker := OptionButton.new()
var mouse_preview := HudStyle.text("", HudStyle.TINY_SIZE, &"text_dim")

func _init() -> void:
	name = "KeyCaptureControl"
	add_theme_constant_override("separation", HudStyle.GAP_ROW)
	mode_row.name = "InputModeRow"
	mode_row.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	add_child(mode_row)
	HudStyle.window_button(key_mode_button, "Key / Combo", &"", func() -> void: set_mode(MODE_KEY))
	key_mode_button.name = "ModeKey"
	key_mode_button.toggle_mode = true
	key_mode_button.button_group = mode_group
	HudStyle.window_button(mouse_mode_button, "Mouse / Click", &"", func() -> void: set_mode(MODE_MOUSE))
	mouse_mode_button.name = "ModeMouse"
	mouse_mode_button.toggle_mode = true
	mouse_mode_button.button_group = mode_group
	mode_row.add_child(key_mode_button)
	mode_row.add_child(mouse_mode_button)
	var mode_gap := Control.new()
	mode_gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mode_row.add_child(mode_gap)
	physical_box.name = "PhysicalToggle"
	physical_box.text = "By position"
	physical_box.tooltip_text = "Match physical US key position regardless of keyboard layout"
	physical_box.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(physical_box)
	physical_box.toggled.connect(_on_physical_toggled)
	mode_row.add_child(physical_box)

	key_pane.name = "KeyPane"
	key_pane.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	add_child(key_pane)
	var key_line := HBoxContainer.new()
	key_line.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	key_pane.add_child(key_line)
	input_field.name = "KeyInput"
	input_field.placeholder_text = "F5, Ctrl+K, W+E, Alt…"
	input_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	input_field.add_theme_font_override(&"font", HudStyle.monospace())
	input_field.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	input_field.text_changed.connect(_on_text_edited)
	key_line.add_child(input_field)
	HudStyle.window_button(record_button, RECORD_IDLE, &"", toggle_capture)
	record_button.name = "RecordKey"
	key_line.add_child(record_button)
	HudStyle.window_button(bind_esc_button, "Bind Esc", &"", _bind_escape)
	bind_esc_button.name = "BindEsc"
	bind_esc_button.visible = false
	key_line.add_child(bind_esc_button)

	mouse_pane.name = "MousePane"
	mouse_pane.visible = false
	mouse_pane.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	add_child(mouse_pane)
	mouse_pad.mouse_recorded.connect(_on_mouse_recorded)
	mouse_pane.add_child(mouse_pad)
	var mods_row := HFlowContainer.new()
	mods_row.add_theme_constant_override("h_separation", HudStyle.GAP)
	mods_row.add_theme_constant_override("v_separation", HudStyle.GAP_ROW)
	mouse_pane.add_child(mods_row)
	for pair: Array in [[mod_ctrl, "Ctrl"], [mod_alt, "Alt"], [mod_shift, "Shift"], [mod_meta, "Meta"]]:
		var box: CheckBox = pair[0]
		box.name = "Mod" + str(pair[1])
		box.text = str(pair[1])
		box.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
		HudStyle.keep_keys_away(box)
		box.toggled.connect(func(_on: bool) -> void: _sync_from_mouse_controls())
		mods_row.add_child(box)
	double_box.name = "MouseDouble"
	double_box.text = "Double"
	double_box.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(double_box)
	double_box.toggled.connect(func(_on: bool) -> void: _sync_from_mouse_controls())
	mods_row.add_child(double_box)
	var pick_row := HBoxContainer.new()
	pick_row.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	mouse_pane.add_child(pick_row)
	mouse_button_picker.name = "MouseButtonPicker"
	mouse_button_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_button_picker.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(mouse_button_picker)
	for label: String in MOUSE_LABELS:
		mouse_button_picker.add_item(label)
	mouse_button_picker.item_selected.connect(func(_idx: int) -> void: _sync_from_mouse_controls())
	pick_row.add_child(mouse_button_picker)
	target_picker.name = "MouseTargetPicker"
	target_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	target_picker.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(target_picker)
	for label: String in TARGET_LABELS:
		target_picker.add_item(label)
	target_picker.item_selected.connect(func(_idx: int) -> void: _sync_from_mouse_controls())
	pick_row.add_child(target_picker)
	mouse_preview.name = "MouseCanonical"
	mouse_preview.add_theme_font_override(&"font", HudStyle.monospace())
	mouse_pane.add_child(mouse_preview)

	set_mode(MODE_KEY)

func set_mode(wanted: int) -> void:
	end_capture()
	mode = wanted
	key_mode_button.set_pressed_no_signal(mode == MODE_KEY)
	mouse_mode_button.set_pressed_no_signal(mode == MODE_MOUSE)
	key_pane.visible = mode == MODE_KEY
	physical_box.visible = mode == MODE_KEY
	mouse_pane.visible = mode == MODE_MOUSE
	if mode == MODE_MOUSE:
		var parsed: InputBindings.Spec = InputBindings.parse(input_field.text.strip_edges())
		if parsed == null or not parsed.mouse:
			_sync_from_mouse_controls()

func current_text() -> String:
	return input_field.text.strip_edges()

func set_input_text(written: String) -> void:
	_syncing = true
	end_capture()
	input_field.text = written
	var spec: InputBindings.Spec = InputBindings.parse(written)
	if spec != null and spec.mouse:
		mode = MODE_MOUSE
		key_mode_button.set_pressed_no_signal(false)
		mouse_mode_button.set_pressed_no_signal(true)
		key_pane.visible = false
		physical_box.visible = false
		mouse_pane.visible = true
		mod_ctrl.set_pressed_no_signal(spec.ctrl)
		mod_alt.set_pressed_no_signal(spec.alt)
		mod_shift.set_pressed_no_signal(spec.shift)
		mod_meta.set_pressed_no_signal(spec.meta)
		var btn_idx: int = maxi(MOUSE_BUTTONS.find(spec.button), 0)
		mouse_button_picker.select(btn_idx)
		double_box.set_pressed_no_signal(spec.double)
		double_box.disabled = not _supports_double(spec.button)
		var target_idx: int = maxi(TARGET_VALUES.find(spec.on), 0)
		target_picker.select(target_idx)
		mouse_preview.text = written
	else:
		mode = MODE_KEY
		key_mode_button.set_pressed_no_signal(true)
		mouse_mode_button.set_pressed_no_signal(false)
		key_pane.visible = true
		physical_box.visible = true
		mouse_pane.visible = false
		var is_phys: bool = spec != null and spec.chord != null and spec.chord.physical and not spec.chord.pad
		physical_box.set_pressed_no_signal(is_phys)
		physical_box.disabled = spec != null and (InputBindings.is_combo(spec) or (spec.chord != null and spec.chord.pad))
	_syncing = false

func toggle_capture() -> void:
	if capturing:
		end_capture()
	else:
		start_capture()

func start_capture() -> void:
	if mode != MODE_KEY:
		set_mode(MODE_KEY)
	capturing = true
	_combo_codes.clear()
	_combo_phys.clear()
	_cap_ctrl = false
	_cap_alt = false
	_cap_shift = false
	_cap_meta = false
	_lone_mod = KEY_NONE
	_had_non_mod = false
	record_button.text = RECORD_WAIT
	HudStyle.set_role(record_button, &"primary")
	bind_esc_button.visible = true
	capture_note.emit("Press a key, tap a modifier, or hold one key and tap a second for a combo (Esc cancels).")

func end_capture() -> void:
	capturing = false
	_combo_codes.clear()
	_combo_phys.clear()
	_lone_mod = KEY_NONE
	_had_non_mod = false
	record_button.text = RECORD_IDLE
	HudStyle.set_role(record_button, &"")
	bind_esc_button.visible = false
	if mouse_pad.armed:
		mouse_pad.set_armed(false)

func _bind_escape() -> void:
	end_capture()
	_apply_captured("Escape")

func _apply_captured(written: String) -> void:
	set_input_text(written)
	input_changed.emit(written)

func _on_text_edited(new_text: String) -> void:
	if _syncing:
		return
	var spec: InputBindings.Spec = InputBindings.parse(new_text.strip_edges())
	_syncing = true
	var is_phys: bool = spec != null and spec.chord != null and spec.chord.physical and not spec.chord.pad
	physical_box.set_pressed_no_signal(is_phys)
	physical_box.disabled = spec != null and (InputBindings.is_combo(spec) or (spec.chord != null and spec.chord.pad))
	_syncing = false
	input_changed.emit(new_text.strip_edges())

func _on_physical_toggled(on: bool) -> void:
	if _syncing:
		return
	var raw: String = input_field.text.strip_edges()
	var spec: InputBindings.Spec = InputBindings.parse(raw)
	if spec == null or spec.mouse or InputBindings.is_combo(spec) or spec.chord == null or spec.chord.pad:
		return
	var mods: PackedStringArray = []
	if spec.ctrl:
		mods.append("Ctrl")
	if spec.alt:
		mods.append("Alt")
	if spec.shift:
		mods.append("Shift")
	if spec.meta:
		mods.append("Meta")
	var base: String = InputBindings.key_name(spec.chord.keycode)
	mods.append(("Physical " + base) if on else base)
	var written: String = "+".join(mods)
	_syncing = true
	input_field.text = written
	_syncing = false
	input_changed.emit(written)

func _on_mouse_recorded(event: InputEventMouseButton) -> void:
	var btn_idx: int = MOUSE_BUTTONS.find(event.button_index)
	if btn_idx < 0:
		capture_note.emit("That mouse button has no name a binding can use.")
		return
	_syncing = true
	mod_ctrl.set_pressed_no_signal(event.ctrl_pressed)
	mod_alt.set_pressed_no_signal(event.alt_pressed)
	mod_shift.set_pressed_no_signal(event.shift_pressed)
	mod_meta.set_pressed_no_signal(event.meta_pressed)
	mouse_button_picker.select(btn_idx)
	var can_double: bool = _supports_double(event.button_index)
	double_box.disabled = not can_double
	double_box.set_pressed_no_signal(can_double and event.double_click)
	_syncing = false
	_sync_from_mouse_controls()

func _sync_from_mouse_controls() -> void:
	if _syncing:
		return
	var btn: MouseButton = MOUSE_BUTTONS[maxi(mouse_button_picker.selected, 0)]
	var can_double: bool = _supports_double(btn)
	double_box.disabled = not can_double
	if not can_double and double_box.button_pressed:
		_syncing = true
		double_box.set_pressed_no_signal(false)
		_syncing = false
	var spec := InputBindings.Spec.new()
	spec.mouse = true
	spec.button = btn
	spec.ctrl = mod_ctrl.button_pressed
	spec.alt = mod_alt.button_pressed
	spec.shift = mod_shift.button_pressed
	spec.meta = mod_meta.button_pressed
	spec.double = can_double and double_box.button_pressed
	spec.on = TARGET_VALUES[maxi(target_picker.selected, 0)]
	var written: String = InputBindings.canonical_of(spec)
	_syncing = true
	input_field.text = written
	mouse_preview.text = written
	_syncing = false
	input_changed.emit(written)

static func _supports_double(btn: MouseButton) -> bool:
	return btn in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_XBUTTON1, MOUSE_BUTTON_XBUTTON2]

func _input(event: InputEvent) -> void:
	if mouse_pad.armed and is_visible_in_tree():
		var cancel_key := event as InputEventKey
		if cancel_key != null and cancel_key.pressed:
			var cancel_code: Key = cancel_key.keycode
			if cancel_code == KEY_ESCAPE:
				get_viewport().set_input_as_handled()
				mouse_pad.set_armed(false)
				return
		var mb := event as InputEventMouseButton
		if mb != null and mb.pressed:
			if mouse_pad.get_global_rect().has_point(mb.position):
				get_viewport().set_input_as_handled()
				mouse_pad.capture_event(mb)
				return
			mouse_pad.set_armed(false)
			return
	if not capturing or not is_visible_in_tree():
		capturing = capturing and is_visible_in_tree()
		return
	var click := event as InputEventMouseButton
	if click != null and click.pressed:
		if bind_esc_button.visible and bind_esc_button.get_global_rect().has_point(click.position):
			return
		if record_button.get_global_rect().has_point(click.position):
			get_viewport().set_input_as_handled()
		end_capture()
		return
	var key := event as InputEventKey
	if key == null or key.is_echo():
		return
	get_viewport().set_input_as_handled()
	if key.is_pressed():
		_on_key_down(key)
	else:
		_on_key_up(key)

func _on_key_down(key: InputEventKey) -> void:
	var code: Key = key.keycode if key.keycode != KEY_NONE else key.physical_keycode
	var mod: Key = InputBindings.Chord.modifier_of(code)
	if mod == KEY_NONE:
		mod = InputBindings.Chord.modifier_of(key.physical_keycode)
	if code == KEY_ESCAPE and not (key.ctrl_pressed or key.alt_pressed or key.shift_pressed or key.meta_pressed) and _combo_codes.is_empty():
		end_capture()
		capture_note.emit("Key capture cancelled.")
		return
	if mod != KEY_NONE:
		if not _had_non_mod:
			_lone_mod = mod
		return
	var effective: Key = key.physical_keycode if InputBindings.Chord.on_keypad(key.physical_keycode) else code
	if effective == KEY_NONE or InputBindings.key_name(effective).is_empty():
		capture_note.emit("That key has no name a binding can use (%s); press another." % key_label(key))
		return
	_had_non_mod = true
	_lone_mod = KEY_NONE
	if _combo_codes.is_empty():
		_cap_ctrl = key.ctrl_pressed
		_cap_alt = key.alt_pressed
		_cap_shift = key.shift_pressed
		_cap_meta = key.meta_pressed
		_combo_codes.append(effective)
		_combo_phys.append(key.physical_keycode)
	elif effective not in _combo_codes and _combo_codes.size() < 2 and not InputBindings.Chord.on_keypad(effective) and not InputBindings.Chord.on_keypad(_combo_codes[0]):
		_combo_codes.append(effective)
		_combo_phys.append(key.physical_keycode)
	var preview: String = _captured_string()
	if not preview.is_empty():
		record_button.text = preview + " …"

func _on_key_up(key: InputEventKey) -> void:
	var code: Key = key.keycode if key.keycode != KEY_NONE else key.physical_keycode
	var mod: Key = InputBindings.Chord.modifier_of(code)
	if mod == KEY_NONE:
		mod = InputBindings.Chord.modifier_of(key.physical_keycode)
	if mod != KEY_NONE:
		if not _had_non_mod and _lone_mod == mod:
			var mod_name: String = InputBindings.key_name(mod)
			end_capture()
			if not mod_name.is_empty():
				_apply_captured(mod_name)
		return
	if _combo_codes.is_empty():
		return
	var written: String = _captured_string()
	end_capture()
	if not written.is_empty():
		_apply_captured(written)

func _captured_string() -> String:
	if _combo_codes.is_empty():
		return ""
	var mods: PackedStringArray = []
	if _cap_ctrl:
		mods.append("Ctrl")
	if _cap_alt:
		mods.append("Alt")
	if _cap_shift:
		mods.append("Shift")
	if _cap_meta:
		mods.append("Meta")
	if _combo_codes.size() == 2:
		var a: String = InputBindings.key_name(_combo_codes[0])
		var b: String = InputBindings.key_name(_combo_codes[1])
		var joined: String = "+".join(mods + PackedStringArray([a, b]))
		var combo_spec: InputBindings.Spec = InputBindings.parse(joined)
		return combo_spec.text if combo_spec != null else ""
	var single: Key = _combo_codes[0]
	var named: String = InputBindings.key_name(single)
	if InputBindings.Chord.on_keypad(single):
		named = named.replace("Kp ", "Keypad ")
	elif physical_box.button_pressed and not InputBindings.Chord.on_keypad(single):
		var phys_code: Key = _combo_phys[0] if _combo_phys[0] != KEY_NONE else single
		named = "Physical " + InputBindings.key_name(phys_code)
	mods.append(named)
	var spec: InputBindings.Spec = InputBindings.parse("+".join(mods))
	return spec.text if spec != null else ""

static func key_input(key: InputEventKey) -> String:
	var code: Key = key.keycode if key.keycode != KEY_NONE else key.physical_keycode
	if InputBindings.Chord.on_keypad(key.physical_keycode):
		code = key.physical_keycode
	if code == KEY_NONE:
		return ""
	var named: String = InputBindings.key_name(code)
	if InputBindings.Chord.on_keypad(code):
		named = named.replace("Kp ", "Keypad ")
	if named.is_empty():
		return ""
	var mods: PackedStringArray = []
	if key.ctrl_pressed:
		mods.append("Ctrl")
	if key.alt_pressed:
		mods.append("Alt")
	if key.shift_pressed:
		mods.append("Shift")
	if key.meta_pressed:
		mods.append("Meta")
	mods.append(named)
	var made: InputBindings.Spec = InputBindings.parse("+".join(mods))
	return made.text if made != null else ""

static func key_label(key: InputEventKey) -> String:
	return "label %s, keycode %d, place %d" % [InputBindings.key_name(key.key_label), key.keycode, key.physical_keycode]

static func is_modifier_key(key: InputEventKey) -> bool:
	return InputBindings.Chord.modifier_of(key.keycode) != KEY_NONE or InputBindings.Chord.modifier_of(key.physical_keycode) != KEY_NONE

static func is_capture_left(event: InputEvent) -> bool:
	if event is InputEventKey:
		var k: InputEventKey = event
		var code: Key = k.keycode
		return k.is_pressed() and not k.is_echo() and code == KEY_ESCAPE and not (k.ctrl_pressed or k.alt_pressed or k.shift_pressed or k.meta_pressed)
	if event is InputEventMouseButton:
		var m: InputEventMouseButton = event
		return m.is_pressed() and m.button_index == MOUSE_BUTTON_LEFT and not (m.ctrl_pressed or m.alt_pressed or m.shift_pressed or m.meta_pressed or m.double_click)
	return false
