class_name DiscoverySection
extends VBoxContainer

var mode := CheckBox.new()
var deathtraps := CheckBox.new()
var minimap := OptionButton.new()
var secrets_early := CheckBox.new()
var signs_early := CheckBox.new()
var door_names := OptionButton.new()
const PICKER_WIDTH: float = 124.0

var _minimap_label: Label
var _door_names_label: Label

func _init() -> void:
	name = "DiscoverySection"
	add_theme_constant_override("separation", 2)
	setup(mode, "Discovery mode: the map shows only what I have found")
	add_child(mode)
	var under := VBoxContainer.new()
	under.add_theme_constant_override("separation", 2)
	var indent := MarginContainer.new()
	indent.add_theme_constant_override("margin_left", 18)
	indent.add_child(under)
	add_child(indent)
	setup(deathtraps, DiscoveryOptions.LABELS[DiscoveryOptions.DEATHTRAPS])
	under.add_child(deathtraps)
	_minimap_label = choice_row(under, DiscoveryOptions.LABELS[DiscoveryOptions.MINIMAP], minimap, DiscoveryOptions.MINIMAP_NAMES)
	setup(secrets_early, DiscoveryOptions.LABELS[DiscoveryOptions.SECRETS_EARLY])
	under.add_child(secrets_early)
	setup(signs_early, DiscoveryOptions.LABELS[DiscoveryOptions.SIGNS_EARLY])
	under.add_child(signs_early)
	_door_names_label = choice_row(under, DiscoveryOptions.LABELS[DiscoveryOptions.DOOR_NAMES], door_names, DiscoveryOptions.DOOR_NAMES_NAMES)
	mode.toggled.connect(func(_on: bool) -> void: update_greying())
	set_values(false, DiscoveryOptions.DEFAULTS)

func choice_row(under: VBoxContainer, words: String, picker: OptionButton, choices: PackedStringArray) -> Label:
	var row := HBoxContainer.new()
	var label: Label = HudStyle.label(words, HudStyle.SMALL_SIZE, &"text")
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(label)
	for choice: String in choices:
		picker.add_item(choice)
	picker.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	picker.custom_minimum_size.x = PICKER_WIDTH
	picker.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	HudStyle.keep_keys_away(picker)
	row.add_child(picker)
	under.add_child(row)
	return label

func setup(box: CheckBox, words: String) -> void:
	box.text = words
	box.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(box)

func set_values(on: bool, values: Dictionary) -> void:
	var full: Dictionary = DiscoveryOptions.merged(DiscoveryOptions.DEFAULTS, values)
	mode.set_pressed_no_signal(on)
	deathtraps.button_pressed = bool(full[DiscoveryOptions.DEATHTRAPS])
	minimap.select(maxi(DiscoveryOptions.MINIMAP_MODES.find(str(full[DiscoveryOptions.MINIMAP])), 0))
	secrets_early.button_pressed = bool(full[DiscoveryOptions.SECRETS_EARLY])
	signs_early.button_pressed = bool(full[DiscoveryOptions.SIGNS_EARLY])
	door_names.select(maxi(DiscoveryOptions.DOOR_NAMES_MODES.find(str(full[DiscoveryOptions.DOOR_NAMES])), 0))
	update_greying()

func show_profile(profile: Dictionary) -> void:
	set_values(DiscoveryOptions.enabled_in(profile), DiscoveryOptions.of(profile))

func enabled() -> bool:
	return mode.button_pressed

func values() -> Dictionary:
	return {DiscoveryOptions.DEATHTRAPS: deathtraps.button_pressed,
		DiscoveryOptions.MINIMAP: DiscoveryOptions.MINIMAP_MODES[clampi(minimap.selected, 0, DiscoveryOptions.MINIMAP_MODES.size() - 1)],
		DiscoveryOptions.SECRETS_EARLY: secrets_early.button_pressed, DiscoveryOptions.SIGNS_EARLY: signs_early.button_pressed,
		DiscoveryOptions.DOOR_NAMES: DiscoveryOptions.DOOR_NAMES_MODES[clampi(door_names.selected, 0, DiscoveryOptions.DOOR_NAMES_MODES.size() - 1)]}

func update_greying() -> void:
	var off: bool = not mode.button_pressed
	for control: BaseButton in [deathtraps, minimap, secrets_early, signs_early, door_names]:
		HudStyle.block(control, "Only with Discovery mode on" if off else "")
	for label: Label in [_minimap_label, _door_names_label]:
		HudStyle.tint(label, &"text_dim" if off else &"text")
