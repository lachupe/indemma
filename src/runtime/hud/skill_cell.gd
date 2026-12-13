extends HBoxContainer

signal slot_requested(entry_name: String, at: Vector2)

const ICON_SIDE: float = HudStyle.LIST_ROW_PICTURE
const NO_SLOT: String = "+ Put in Slot…"

var entry_name: String = ""
var icon := TextureRect.new()
var label: Label
var pill := Button.new()

func _init(name_of: String = "", words: String = "", picture: Texture2D = null, slot: int = 0) -> void:
	entry_name = name_of
	name = "SkillCell"
	add_theme_constant_override("separation", HudStyle.GAP)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	icon.name = "Icon"
	icon.custom_minimum_size = Vector2(ICON_SIDE, ICON_SIDE)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.texture = picture
	add_child(icon)
	label = HudStyle.text(words if not words.is_empty() else name_of, HudStyle.SMALL_SIZE, &"text")
	label.name = "Name"
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	HudStyle.soft_button(pill, pill_words(slot), HudStyle.TINY_SIZE)
	pill.name = "SlotPill"
	HudStyle.keep_keys_away(pill)
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pill.pressed.connect(func() -> void: slot_requested.emit(entry_name, pill.get_screen_position() + Vector2(0.0, pill.size.y)))
	add_child(pill)

static func pill_words(slot: int) -> String:
	return "In Slot %d" % slot if slot > 0 else NO_SLOT
