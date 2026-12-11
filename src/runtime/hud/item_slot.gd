extends Control

# One cell of the inventory window: a place on the paper doll, a square of the carried grid or of
# a container's, or the drop area. It draws its item's icon -- the pack's picture, or a plain
# glyph where the pack has none -- with a grouped count small in the corner, and an empty
# paper-doll cell names its slot faintly. Dragging an item out of it and dropping one onto it are
# Godot's own drag and drop; what a drop means is the window's to decide, so the cell asks it.
# Only a cell holding an item has hover text, and that is the item's card.

const ItemGlyphs = preload("res://src/runtime/hud/item_glyphs.gd")
const ItemTooltip = preload("res://src/runtime/hud/item_tooltip.gd")

# The cell is drawn in the palette's tokens (FIX.453): `surface_dense` ground, `outline` edge, `focus` where a drop
# would go or the item is picked.
## How faint an empty doll cell's outline is (the palette's `text` at it).
const OUTLINE_ALPHA: float = 0.13
## MUME's condition words, as shares of a whole for the doll's thin bar: the poor half (ItemTooltip.POOR) low, the
## middling words between, the good ones whole; a word not here is drawn half full rather than guessed.
const CONDITION_GOOD: PackedStringArray = ["brand new", "new", "flawless", "excellent", "very good", "good", "fine"]
const CONDITION_FAIR: PackedStringArray = ["satisfactory", "fair", "used", "average"]

## "equipment", "inventory", "container", "drop" or "sell" (the shop's Sell target, FEAT.32).
var role: String = "inventory"
## For a paper-doll cell: the slot id, and which of the slot's cells it is (two fingers).
var slot: String = ""
var place: int = 0
## The item's index in its listing, -1 when empty.
var index: int = -1
## For a container's cell: its tab.
var tab: String = ""
var item: Dictionary = {}
var observed_item: Dictionary = {}
## The classifier's answer for the item.
var info: Dictionary = {}
var texture: Texture2D
## What an empty cell says: its slot, or "Drop" for the drop area.
var caption: String = ""
## Whoever answers can_drop(cell, data), drop(cell, data) and tooltip_for(cell): the window.
var window: Object
var _accepts: bool = false
var list_mode: bool = false
var row_name: Label
var row_detail: Label
var row_count: Label
## On the Equipment doll (FEAT.25): the faint outline of what goes in an empty cell, a pack picture or a glyph id; the
## Hand's mark ("R", "L": the character's right and left, not the screen's); whether this cell shows the second Hand
## of a two-handed wield, drawn fainter, as one weapon in both Hands; whether a thin condition bar is drawn where MUME
## gave the condition.
var outline_texture: Texture2D
var outline_glyph: String = ""
var mark: String = ""
var shared: bool = false
var condition_bar: bool = false
## In a tall cell (a Hand): the turn, in radians, that stands the item's picture upright, a long weapon's diagonal along
## the cell's height; 0 draws it flat, as large as the cell's width allows (EquipmentDoll.upright_angle()).
var upright: float = 0.0
var _outline: Control

func set_list_mode(enabled: bool) -> void:
	list_mode = enabled
	if enabled and row_name == null:
		row_name = HudStyle.text("", HudStyle.BODY_SIZE)
		row_name.autowrap_mode = TextServer.AUTOWRAP_OFF
		row_name.max_lines_visible = 1
		row_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		row_detail = HudStyle.text("", HudStyle.TINY_SIZE, &"text_dim")
		row_detail.clip_text = true
		row_detail.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row_count = HudStyle.text("", HudStyle.SMALL_SIZE, &"title")
		row_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row_count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		for label: Label in [row_name, row_detail, row_count]:
			label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(label)
	if row_name != null:
		for label: Label in [row_name, row_detail, row_count]:
			label.visible = enabled
	queue_redraw()


func _init(side: float = 40.0) -> void:
	HudStyle.on_theme(self, queue_redraw)
	custom_minimum_size = Vector2(side, side)
	mouse_filter = Control.MOUSE_FILTER_STOP
	HudStyle.keep_keys_away(self)
	# A person in the Room drawer has the window's person card, beside the row, instead of an item's card.
	mouse_entered.connect(func() -> void:
		if role == "recipient" and window != null and not item.is_empty():
			window.call("show_person", self))
	mouse_exited.connect(func() -> void:
		if role == "recipient" and window != null:
			window.call("hide_person", self))

## Puts an item in the cell, or empties it with an empty Dictionary.
func show_item(entry: Dictionary, at: int, about: Dictionary = {}, icon: Texture2D = null) -> void:
	item = entry
	observed_item = entry
	index = at if not entry.is_empty() else -1
	info = about
	texture = icon
	if _outline != null:
		_outline.visible = entry.is_empty() and outline_texture == null
	# Hover text only where there is an item; its card is built in _make_custom_tooltip().
	HudStyle.game_info(self, str(entry.get("name", "")) if not entry.is_empty() and role != "recipient" else "")
	if list_mode:
		row_name.text = str(entry.get("name", ""))
		row_detail.text = str(entry.get("badge", "")) if role == "recipient" else str(entry["offer"]) if entry.has("offer") \
			else str(entry.get("condition", "") if entry.get("condition") != null else "")
		row_count.text = "×%d" % int(entry.get("count", 1)) if int(entry.get("count", 1)) > 1 else ""
		var count_width: float = 34.0 if not row_count.text.is_empty() else 8.0
		var detail_width: float = 0.0 if row_detail.text.is_empty() else row_detail.get_theme_default_font().get_string_size(row_detail.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x + 14.0
		row_name.position = Vector2(38, 0)
		row_name.size = Vector2(maxf(30, size.x - 38 - detail_width - count_width), size.y)
		row_detail.position = Vector2(size.x - detail_width - count_width + 6, 0)
		row_detail.size = Vector2(maxf(0, detail_width - 6), size.y)
		row_count.position = Vector2(size.x - count_width, 0)
		row_count.size = Vector2(maxf(0, count_width - 6), size.y)
	queue_redraw()

func is_empty() -> bool:
	return item.is_empty()

## What a drag out of this cell carries.
func source() -> Dictionary:
	return {"role": role, "index": index, "tab": tab, "name": str(item.get("name", "")), "observed_item": observed_item.duplicate(true),
		"count": maxi(1, int(item.get("count", 1)))}

## What a drop onto this cell aims at.
func target() -> Dictionary:
	return {"role": role, "slot": slot, "place": place, "index": index, "tab": tab}

func _draw() -> void:
	var box := Rect2(Vector2.ZERO, size)
	draw_rect(box, HudStyle.ink(self, &"surface_dense"))
	var selected: bool = window != null and window.selected_source.get("role") == role and window.selected_source.get("index") == index and window.selected_source.get("tab", "") == tab and not item.is_empty()
	draw_rect(box.grow(-0.5), HudStyle.ink(self, &"focus" if _accepts or selected else &"outline"), false, 1.0)
	var font: Font = get_theme_default_font()
	if not mark.is_empty():
		draw_string(font, Vector2(4.0, HudStyle.TINY_SIZE + 2.0), mark, HORIZONTAL_ALIGNMENT_LEFT, -1, HudStyle.TINY_SIZE, HudStyle.ink(self, &"text_dim"))
	if item.is_empty():
		if outline_texture != null:
			draw_texture_rect(outline_texture, box.grow(-maxf(6.0, size.x * 0.18)), false, HudStyle.ground(self, &"text", OUTLINE_ALPHA))
		if not caption.is_empty():
			var line: Vector2 = font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, HudStyle.TINY_SIZE)
			draw_string(font, Vector2((size.x - minf(line.x, size.x - 4.0)) * 0.5, (size.y + HudStyle.TINY_SIZE * 0.7) * 0.5),
				caption, HORIZONTAL_ALIGNMENT_LEFT, size.x - 4.0, HudStyle.TINY_SIZE, HudStyle.ink(self, &"text_dim").darkened(0.25))
		return
	var inner: Rect2 = Rect2(6, (size.y - 24) * 0.5, 24, 24) if list_mode else box.grow(-maxf(3.0, size.x * 0.08))
	if not list_mode and size.y > size.x * 1.2:
		# A tall cell draws its item as a square, centred, as wide as the cell.
		var square: float = inner.size.x
		inner = Rect2(inner.position.x, (size.y - square) * 0.5, square, square)
	var shade: Color = HudStyle.fade(0.4 if bool(item.get("pending", false)) else 0.62 if bool(item.get("guessed", false)) else 1.0)
	if shared:
		# The second Hand of a two-handed wield: the same weapon, greyed well back (the user, 2026-10-16).
		shade = Color(HudStyle.ink(self, &"off"), shade.a * 0.3)
	if role == "recipient":
		var centre: Vector2 = inner.get_center()
		# A figure: head and shoulders in the secondary text's colour (no blue outside mana and water, FIX.453).
		draw_circle(centre + Vector2(0, -7), 5, HudStyle.ink(self, &"text_dim"))
		draw_style_box(HudStyle.panel(HudStyle.ink(self, &"text_dim"), 0), Rect2(centre + Vector2(-9, 0), Vector2(18, 11)))
	elif texture != null:
		if upright != 0.0 and not list_mode:
			# Turned about the cell's centre, its diagonal as long as the cell is tall; the corners the turn throws
			# past the sides are the picture's empty ones, and the cell clips them.
			var side: float = minf(size.y * 0.92, size.x * 2.2) / sqrt(2.0)
			draw_set_transform(size * 0.5, upright)
			draw_texture_rect(texture, Rect2(Vector2(-side, -side) * 0.5, Vector2(side, side)), false, shade)
			draw_set_transform(Vector2.ZERO)
		else:
			draw_texture_rect(texture, inner, false, shade)
	else:
		ItemGlyphs.draw(self, str(info.get("glyph", "bundle")), inner)
	if condition_bar and item.get("condition") != null and not shared:
		var share: float = condition_share(str(item["condition"]))
		var bar := Rect2(3.0, size.y - 4.0, size.x - 6.0, 2.0)
		draw_rect(bar, HudStyle.ink(self, &"bar_back"))
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * share, bar.size.y)), condition_colour(self, share))
	var count: int = int(item.get("count", 1))
	if count > 1 and not list_mode:
		var text: String = str(count)
		var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, HudStyle.TINY_SIZE).x
		var at := Vector2(size.x - width - 3.0, size.y - 3.0)
		draw_string(font, at + Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, HudStyle.TINY_SIZE, HudStyle.ink(self, &"shadow"))
		draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, HudStyle.TINY_SIZE, HudStyle.ink(self, &"text"))

func _get_drag_data(_at_position: Vector2) -> Variant:
	if item.is_empty() or role in ["drop", "recipient", "view"]:
		return null
	# The same cell, smaller and faint, follows the pointer: a glyph drags as well as an icon.
	# Direct fixture queries are not real drags and must not create a viewport preview.
	if is_inside_tree() and get_viewport().gui_is_dragging():
		var preview: Control = (get_script() as GDScript).new(36.0)
		preview.show_item(item, index, info, texture)
		preview.tooltip_text = ""
		preview.modulate = HudStyle.fade(0.8)
		set_drag_preview(preview)
	var data: Dictionary = source()
	data["kind"] = "mume_item"
	# Shift+drag asks how many of a stack (FEAT.25 decision 30); a plain drag moves it whole.
	data["ask_amount"] = Input.is_key_pressed(KEY_SHIFT)
	return data

func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	return window != null and data is Dictionary and window.call("can_drop", self, data)

func _drop_data(_at_position: Vector2, data: Variant) -> void:
	if window != null and data is Dictionary:
		window.call("drop", self, data)

func _make_custom_tooltip(_for_text: String) -> Object:
	if item.is_empty() or window == null:
		return null
	return window.call("tooltip_for", self)

func _notification(what: int) -> void:
	match what:
		NOTIFICATION_DRAG_BEGIN:
			var data: Variant = get_viewport().gui_get_drag_data()
			# Lit where the drop would go and, on the doll, only where the item is made to go: a hint, not a rule.
			_accepts = window != null and data is Dictionary and bool(window.call("can_drop", self, data)) \
				and (not window.has_method("hints") or bool(window.call("hints", self, data)))
			queue_redraw()
		NOTIFICATION_DRAG_END:
			_accepts = false
			queue_redraw()

func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or item.is_empty() or role in ["recipient", "view"] or window == null:
		return
	if click.button_index == MOUSE_BUTTON_RIGHT:
		if window.give_mode():
			accept_event()
			return
		window.context_for(self)
		accept_event()
	elif click.button_index == MOUSE_BUTTON_LEFT:
		window.select_item(self)
		if window.give_mode():
			return
		if click.double_click or role == "equipment":
			window.browse_container(self)

## How whole an item in `condition` is, 0..1, for the doll's thin bar: by the three bands of CONDITION_GOOD,
## CONDITION_FAIR and ItemTooltip.POOR.
static func condition_share(condition: String) -> float:
	var word: String = condition.strip_edges().to_lower()
	if word in CONDITION_GOOD:
		return 1.0
	if word in CONDITION_FAIR:
		return 0.62
	if word in ItemTooltip.POOR:
		return 0.28
	return 0.5

## The bar's colour: the palette's three steps, `good` for whole, `partial` between, `danger` for poor (no rarity
## colours; FIX.453), as `control` sees the palette.
static func condition_colour(control: Control, share: float) -> Color:
	return Color(HudStyle.ink(control, &"good" if share >= 0.9 else &"partial" if share >= 0.45 else &"danger"), 0.9)

## Gives an empty doll cell the faint outline of a glyph (ItemGlyphs) where there is no pack picture for it.
func set_outline_glyph(glyph: String) -> void:
	outline_glyph = glyph
	if _outline == null and not glyph.is_empty():
		_outline = Outline.new()
		_outline.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_outline.set_anchors_preset(Control.PRESET_FULL_RECT)
		_outline.self_modulate = HudStyle.fade(OUTLINE_ALPHA)
		add_child(_outline)
	if _outline != null:
		_outline.set("glyph", glyph)
		_outline.visible = item.is_empty() and not glyph.is_empty() and outline_texture == null
		_outline.queue_redraw()

## The faint glyph of an empty doll cell, drawn in a child so that it can be faded as a whole.
class Outline extends Control:
	var glyph: String = ""
	func _draw() -> void:
		var inset: float = maxf(6.0, size.x * 0.18)
		ItemGlyphs.draw(self, glyph, Rect2(Vector2.ZERO, size).grow(-inset))
