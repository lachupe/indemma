class_name FittedScroll
extends ScrollContainer

# FEAT.220: the part of a centred window that scrolls where the window is too short for it, so that the window never
# reaches the top of the screen nor the loading panel along the bottom (Hud's character windows stand MapGate.CHARACTER_LIFT
# above the middle). Everything but the window's buttons goes in `body`; the buttons stand below the scroll.

const MARGIN: float = 8.0

var body := VBoxContainer.new()
## The window this scrolls in (its panel): what it measures as its own chrome.
var window: Control

## Makes a scroll in `column` (a VBox of `owner_window`, its rows 8 apart), returns its body.
static func inside(column: VBoxContainer, owner_window: Control) -> VBoxContainer:
	var scroll := FittedScroll.new()
	column.add_theme_constant_override("separation", 8)
	scroll.window = owner_window
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.body.add_theme_constant_override("separation", 8)
	scroll.add_child(scroll.body)
	column.add_child(scroll)
	scroll.body.minimum_size_changed.connect(scroll.fit)
	owner_window.visibility_changed.connect(scroll.fit)
	return scroll.body

func _ready() -> void:
	get_viewport().size_changed.connect(fit)

func fit() -> void:
	if not is_inside_tree() or not is_visible_in_tree():
		return
	custom_minimum_size.y = 0.0
	var room: float = get_viewport().get_visible_rect().size.y - 2.0 * MapGate.CHARACTER_LIFT - 2.0 * MARGIN - window.get_combined_minimum_size().y
	custom_minimum_size.y = clampf(minf(body.get_combined_minimum_size().y, room), 120.0, 4000.0)
