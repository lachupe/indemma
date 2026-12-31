class_name HudStyle
extends RefCounted


const TITLE_SIZE: int = 14
const BODY_SIZE: int = 12
const SMALL_SIZE: int = 11
const TINY_SIZE: int = 10
const HERO_SIZE: int = 20
const LIT_TINT := Color(2.4, 2.1, 1.3)

static func panel(ground: Variant = &"surface", margin: float = 8.0, edge: bool = false, alpha: float = -1.0) -> StyleBoxFlat:
	var box: StyleBoxFlat = _box_of(ground, alpha, &"outline" if edge else &"")
	if edge:
		box.set_border_width_all(1)
	box.set_corner_radius_all(4)
	box.set_content_margin_all(margin)
	return box

static func _box_of(ground: Variant, alpha: float, edge: StringName) -> StyleBoxFlat:
	var token: StringName = StringName(ground) if (ground is StringName or ground is String) else &""
	if token.is_empty() and edge.is_empty():
		var plain := StyleBoxFlat.new()
		plain.bg_color = ground if alpha < 0.0 else Color(ground, alpha)
		return plain
	var box := TokenBox.new(token, alpha, edge)
	if token.is_empty():
		box.bg_color = ground if alpha < 0.0 else Color(ground, alpha)
	return box

class TokenBox extends StyleBoxFlat:
	var ground_token: StringName = &""
	var ground_alpha: float = -1.0
	var edge_token: StringName = &""
	var edge_alpha: float = -1.0

	func _init(ground: StringName = &"", alpha: float = -1.0, edge: StringName = &"", border_alpha: float = -1.0) -> void:
		ground_token = ground
		ground_alpha = alpha
		edge_token = edge
		edge_alpha = border_alpha
		paint()
		var theme: Theme = ThemeDB.get_project_theme()
		if theme != null and not (ground.is_empty() and edge.is_empty()):
			theme.changed.connect(paint)

	func paint() -> void:
		if not ground_token.is_empty():
			var ground: Color = HudStyle.ink(null, ground_token)
			if ground_alpha >= 0.0:
				ground.a = ground_alpha
			if bg_color != ground:
				bg_color = ground
		if not edge_token.is_empty():
			var edge: Color = HudStyle.ink(null, edge_token)
			if edge_alpha >= 0.0:
				edge.a = edge_alpha
			if border_color != edge:
				border_color = edge

const WINDOW_GROUP: StringName = &"hud_window"

static func ornament_kind(control: Control) -> int:
	if control != null and control.has_theme_constant(UiTheme.ORNAMENT_CONSTANT, UiTheme.TOKEN_TYPE):
		return control.get_theme_constant(UiTheme.ORNAMENT_CONSTANT, UiTheme.TOKEN_TYPE)
	return UiTheme.live_ornament()

static func window_ground(window: Control, margin: float) -> StyleBoxFlat:
	var box := panel(ink(window, &"surface_window"), margin, true)
	box.border_color = ink(window, &"outline")
	var kind_now: int = ornament_kind(window)
	box.set_corner_radius_all(2 if kind_now == UiTheme.ORNAMENT_SHADOW else 4)
	window.add_theme_stylebox_override("panel", box)
	window.add_to_group(WINDOW_GROUP)
	window.draw.connect(func() -> void: _draw_window_ornaments(window))
	on_theme(window, func() -> void:
		var ground: Color = ink(window, &"surface_window")
		var edge: Color = ink(window, &"outline")
		var kind: int = ornament_kind(window)
		var corner_radius: int = 2 if kind == UiTheme.ORNAMENT_SHADOW else 4
		if box.bg_color != ground:
			box.bg_color = ground
		if box.border_color != edge:
			box.border_color = edge
		if box.corner_radius_top_left != corner_radius:
			box.set_corner_radius_all(corner_radius)
		window.queue_redraw())
	return box

static func _draw_window_ornaments(window: Control) -> void:
	var ground: StyleBox = window.get_theme_stylebox(&"panel")
	if ground is StyleBoxEmpty:
		return
	var edged: bool = not ground is StyleBoxFlat or (ground as StyleBoxFlat).border_width_left > 0
	var kind: int = ornament_kind(window)
	if kind == UiTheme.ORNAMENT_OFF:
		return
	var w: float = window.size.x
	var h: float = window.size.y
	if w < 48.0 or h < 48.0:
		return
	var inset: float = 4.5
	var inner := Rect2(inset, inset, w - inset * 2.0, h - inset * 2.0)
	if kind == UiTheme.ORNAMENT_SHADOW:
		var iron: Color = ink(window, &"ornament_dark")
		if edged:
			window.draw_rect(inner, Color(iron, iron.a * 0.30), false, 1.0)
		var stroke: Color = Color(iron, iron.a * 0.72)
		var rivet: Color = Color(iron, iron.a * 0.65)
		for corner: Array in [
			[Vector2(inset, inset), Vector2(1.0, 1.0)],
			[Vector2(w - inset, inset), Vector2(-1.0, 1.0)],
			[Vector2(inset, h - inset), Vector2(1.0, -1.0)],
			[Vector2(w - inset, h - inset), Vector2(-1.0, -1.0)],
		]:
			var o: Vector2 = corner[0]
			var s: Vector2 = corner[1]
			window.draw_polyline(PackedVector2Array([
				o + Vector2(0.0, 9.5 * s.y),
				o + Vector2(0.0, 3.5 * s.y),
				o + Vector2(3.5 * s.x, 0.0),
				o + Vector2(9.5 * s.x, 0.0),
			]), stroke, 1.2, true)
			window.draw_circle(o + Vector2(3.5 * s.x, 3.5 * s.y), 1.2, rivet)
	else:
		var metal: Color = free_peoples_metal(window)
		if edged:
			window.draw_rect(inner, Color(metal, metal.a * 0.28), false, 1.0)
		var stroke: Color = Color(metal, metal.a * 0.72)
		var dot: Color = Color(metal, metal.a * 0.78)
		for corner: Array in [
			[Vector2(inset, inset), Vector2(1.0, 1.0)],
			[Vector2(w - inset, inset), Vector2(-1.0, 1.0)],
			[Vector2(inset, h - inset), Vector2(1.0, -1.0)],
			[Vector2(w - inset, h - inset), Vector2(-1.0, -1.0)],
		]:
			var o: Vector2 = corner[0]
			var s: Vector2 = corner[1]
			window.draw_polyline(PackedVector2Array([
				o + Vector2(0.0, 9.5 * s.y),
				o,
				o + Vector2(9.5 * s.x, 0.0),
			]), stroke, 1.1, true)
			window.draw_rect(Rect2(o - Vector2(1.1, 1.1), Vector2(2.2, 2.2)), dot)


const WINDOW_SIZE: int = 16
const WINDOW_MARGIN: float = 12.0
const COMPACT_WIDTH := Vector2(320.0, 440.0)
const LIST_WIDTH := Vector2(480.0, 880.0)
const WORKSPACE_WIDTH := Vector2(720.0, 1160.0)
const NARROW_WIDTH: float = 680.0
const HIT: float = 24.0
const ROW: float = 20.0
const HEAD_GROUP: StringName = &"hud_window_head"
const FOOT_GROUP: StringName = &"hud_window_foot"
const ROLE: StringName = &"window_button_role"
const UNDER_FLOOR: StringName = &"under_hit_floor"
const TARGET_EXCEPTIONS: Dictionary[StringName, String] = {}

const WINDOW_TITLE_SIZE: int = 16
const WINDOW_BODY_SIZE: int = 13
const WINDOW_CONTROL_SIZE: int = 12
const WINDOW_META_SIZE: int = 11
const WINDOW_HIT: float = 28.0
const WINDOW_TYPE: Dictionary[int, int] = {TINY_SIZE: WINDOW_META_SIZE, SMALL_SIZE: WINDOW_CONTROL_SIZE,
	BODY_SIZE: WINDOW_BODY_SIZE, TITLE_SIZE: TITLE_SIZE, WINDOW_SIZE: WINDOW_TITLE_SIZE}
const WINDOW_TYPED: StringName = &"hud_window_typed"
const SCROLL_BODY_GROUP: StringName = &"hud_window_scroll_body"
const BODY_FULL: StringName = &"hud_window_body_full"

const CLOSE_SIZE: int = HERO_SIZE
const CLOSE_HIT: float = 28.0

static func close_button(button: Button = null) -> Button:
	if button == null:
		button = Button.new()
	bare_button(button, "×", CLOSE_SIZE)
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.custom_minimum_size = Vector2(CLOSE_HIT, CLOSE_HIT)
	glance(button)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return button

static func hit_floor(button: Control, floor_size: Vector2 = Vector2(HIT, HIT)) -> void:
	button.custom_minimum_size = button.custom_minimum_size.max(floor_size)

static func pad_to_hit(button: Button, drawn: Vector2) -> Vector2:
	var pad: Vector2 = ((Vector2(HIT, HIT) - drawn) * 0.5).max(Vector2.ZERO).floor()
	for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled"]:
		if not button.has_theme_stylebox_override(state):
			continue
		var box: StyleBox = button.get_theme_stylebox(state)
		box.content_margin_left = pad.x
		box.content_margin_right = pad.x
		box.content_margin_top = pad.y
		box.content_margin_bottom = pad.y
	return pad

static func art_button(button: Button, picture: Texture2D, drawn: float) -> void:
	bare_button(button, "")
	button.icon = picture
	button.expand_icon = true
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.custom_minimum_size = Vector2(HIT, HIT)
	pad_to_hit(button, Vector2(drawn, drawn))
	keep_keys_away(button)

static func window_head(title: Label, close: Callable, actions: Array[Control] = [], button: Button = null) -> HBoxContainer:
	var head := HBoxContainer.new()
	head.name = "WindowHead"
	head.add_to_group(HEAD_GROUP)
	head.add_theme_constant_override("separation", 8)
	if title != null:
		title.add_theme_font_size_override("font_size", WINDOW_SIZE)
		tint(title, &"title")
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		head.add_child(title)
	for action: Control in actions:
		action.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		head.add_child(action)
	if close.is_valid():
		var x: Button = close_button(button)
		if x.name.is_empty() or x.name.begins_with("@"):
			x.name = "CloseButton"
		x.pressed.connect(close)
		head.add_child(x)
		head.set_meta(&"close_button", x)
	draw_rule_beside(head, false)
	return head

static func draw_rule_beside(part: Control, above: bool) -> void:
	part.draw.connect(func() -> void:
		var holder := part.get_parent() as VBoxContainer
		var gap: float = float(holder.get_theme_constant(&"separation")) if holder != null else float(GAP)
		var y: float = -roundf(gap * 0.5) - 1.0 if above else part.size.y + roundf(gap * 0.35)
		var rule_col: Color = ink(part, &"rule")
		var kind: int = ornament_kind(part)
		if above or kind == UiTheme.ORNAMENT_OFF or part.size.x < 120.0:
			part.draw_rect(Rect2(0.0, y, part.size.x, 1.0), rule_col)
			return
		var mid: float = roundf(part.size.x * 0.5)
		var cy: float = y + 0.5
		if kind == UiTheme.ORNAMENT_SHADOW:
			var clear: float = 10.0
			part.draw_rect(Rect2(0.0, y, maxf(mid - clear, 0.0), 1.0), rule_col)
			part.draw_rect(Rect2(mid + clear, y, maxf(part.size.x - mid - clear, 0.0), 1.0), rule_col)
			var core: Color = ink(part, &"ornament_dark").lerp(ink(part, &"danger"), 0.22)
			part.draw_colored_polygon(PackedVector2Array([
				Vector2(mid, cy - 2.0),
				Vector2(mid + 7.0, cy),
				Vector2(mid, cy + 2.0),
				Vector2(mid - 7.0, cy),
			]), Color(core, 0.80))
		else:
			var clear: float = 7.0
			part.draw_rect(Rect2(0.0, y, maxf(mid - clear, 0.0), 1.0), rule_col)
			part.draw_rect(Rect2(mid + clear, y, maxf(part.size.x - mid - clear, 0.0), 1.0), rule_col)
			var metal: Color = free_peoples_metal(part)
			part.draw_colored_polygon(PackedVector2Array([
				Vector2(mid, cy - 2.0),
				Vector2(mid + 3.5, cy),
				Vector2(mid, cy + 2.0),
				Vector2(mid - 3.5, cy),
			]), Color(metal, 0.78)))

static func window_button(button: Button, words: String, role: StringName = &"", action: Callable = Callable(),
		size: int = SMALL_SIZE) -> Button:
	if button == null:
		button = Button.new()
	button.text = words
	button.add_theme_font_size_override("font_size", size)
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	keep_keys_away(button)
	set_role(button, role)
	if action.is_valid():
		button.pressed.connect(action)
	return button

static func set_role(button: Button, role: StringName) -> void:
	button.set_meta(ROLE, role)
	match role:
		&"primary":
			button.theme_type_variation = UiTheme.PRIMARY_VARIATION
		&"danger":
			button.theme_type_variation = UiTheme.DANGER_VARIATION
		_:
			button.theme_type_variation = &""

static func window_foot(buttons: Array[Button], destructive: Array[Button] = []) -> HBoxContainer:
	var foot := HBoxContainer.new()
	foot.name = "WindowFoot"
	foot.add_to_group(FOOT_GROUP)
	foot.add_theme_constant_override("separation", 8)
	for button: Button in destructive:
		if button.get_meta(ROLE, &"") != &"danger":
			set_role(button, &"danger")
		foot.add_child(button)
	var gap := Control.new()
	gap.name = "Gap"
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot.add_child(gap)
	for button: Button in buttons:
		foot.add_child(button)
	draw_rule_beside(foot, true)
	return foot

static func label(text: String = "", size: int = BODY_SIZE, colour: Variant = &"text") -> Label:
	var control := Label.new()
	control.text = text
	control.add_theme_font_size_override("font_size", size)
	colour_words(control, colour)
	return control

static func colour_words(control: Label, colour: Variant) -> void:
	if colour is StringName or colour is String:
		tint(control, StringName(colour))
	else:
		control.add_theme_color_override("font_color", colour)

static func window_type(root: Control) -> void:
	var all: Array[Node] = root.find_children("*", "Control", true, false)
	all.push_front(root)
	for node: Node in all:
		var control := node as Control
		if control == null or control.has_meta(WINDOW_TYPED):
			continue
		control.set_meta(WINDOW_TYPED, true)
		if control is RichTextLabel:
			for key: StringName in [&"normal_font_size", &"bold_font_size", &"italics_font_size", &"mono_font_size"]:
				var had: int = control.get_theme_font_size(key) if control.has_theme_font_size_override(key) else BODY_SIZE
				control.add_theme_font_size_override(key, int(WINDOW_TYPE.get(had, had)))
			continue
		if control.has_theme_font_size_override(&"font_size"):
			var size: int = control.get_theme_font_size(&"font_size")
			if WINDOW_TYPE.has(size):
				control.add_theme_font_size_override(&"font_size", WINDOW_TYPE[size])
		elif control is Label or control is TextEdit:
			control.add_theme_font_size_override(&"font_size", WINDOW_BODY_SIZE)
		elif control is BaseButton or control is LineEdit or control is Tree or control is ItemList or control is TabBar:
			control.add_theme_font_size_override(&"font_size", WINDOW_CONTROL_SIZE)
		if (control is Button or control is LineEdit or control is SpinBox) and control.custom_minimum_size.y < WINDOW_HIT:
			control.custom_minimum_size.y = WINDOW_HIT

static func scroll_body(content: Control) -> ScrollContainer:
	var body := ScrollContainer.new()
	body.name = "ScrollBody"
	body.add_to_group(SCROLL_BODY_GROUP)
	body.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.follow_focus = true
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(content)
	return body

static func shrinkable(body: Control, full: float) -> void:
	if body.has_meta(BODY_FULL) and is_equal_approx(float(body.get_meta(BODY_FULL)), full):
		return
	body.add_to_group(SCROLL_BODY_GROUP)
	body.set_meta(BODY_FULL, full)
	body.custom_minimum_size.y = full

const HELP_WIDTH: float = 340.0

static func help_card(words: String, size: int = SMALL_SIZE) -> Control:
	var text := Label.new()
	text.text = words
	text.theme_type_variation = &"TooltipLabel"
	text.add_theme_font_size_override("font_size", size)
	text.add_theme_constant_override("line_spacing", 2)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var font: Font = text.get_theme_font("font")
	var wide: float = font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x if font != null else HELP_WIDTH
	text.custom_minimum_size.x = minf(ceilf(wide) + 1.0, HELP_WIDTH)
	return text

const GAME_INFO: StringName = &"game_info"

static func game_info(control: Control, words: String) -> void:
	control.set_meta(GAME_INFO, true)
	control.tooltip_text = words

class HelpLabel extends Label:
	func _make_custom_tooltip(for_text: String) -> Object:
		return HudStyle.help_card(for_text)

class LiveTip extends Button:
	var told: Label

	func _make_custom_tooltip(for_text: String) -> Object:
		return card_of(for_text)

	func card_of(words: String) -> Label:
		told = HudStyle.help_card(words) as Label
		return told

	func say(words: String) -> void:
		HudStyle.game_info(self, words)
		if is_instance_valid(told):
			told.text = words

static func help_label(words: String = "", size: int = BODY_SIZE, colour: Variant = &"text") -> Label:
	var control := HelpLabel.new()
	control.text = words
	control.add_theme_font_size_override("font_size", size)
	colour_words(control, colour)
	return control

static func text(words: String = "", size: int = BODY_SIZE, token: StringName = &"text") -> Label:
	var control := Label.new()
	control.text = words
	control.add_theme_font_size_override("font_size", size)
	tint(control, token)
	return control

static func cut_with_dots(label: Label) -> void:
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.mouse_filter = Control.MOUSE_FILTER_PASS
	label.resized.connect(HudStyle.say_what_is_cut.bind(label))

static func is_cut(label: Label) -> bool:
	var wanted: float = label.get_theme_font(&"font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size(&"font_size")).x
	return label.clip_text and wanted > label.size.x

static func say_what_is_cut(label: Label) -> void:
	label.tooltip_text = label.text if is_cut(label) else ""

static func tint(control: Control, token: StringName) -> void:
	if control is Button:
		control.theme_type_variation = UiTheme.BUTTON_VARIATION
		unfollow(control)
		for name_of: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_disabled_color"]:
			control.remove_theme_color_override(name_of)
		if token != &"text":
			follow(control, [&"font_color"], func(c: Control) -> Color: return HudStyle.ink(c, token))
		return
	for variation: StringName in UiTheme.LABEL_VARIATIONS:
		if UiTheme.LABEL_VARIATIONS[variation] == token:
			unfollow(control)
			control.theme_type_variation = variation
			control.remove_theme_color_override("font_color")
			return
	push_warning("HudStyle.tint: no variation for %s" % token)

static func follow(control: Control, names: Array, pick: Callable) -> void:
	if control.has_meta(FOLLOW):
		for name_of: StringName in (control.get_meta(FOLLOW) as Array)[0]:
			if not names.has(name_of):
				control.remove_theme_color_override(name_of)
	control.set_meta(FOLLOW, [names, pick])
	if not control.has_meta(FOLLOW_CONNECTED):
		control.set_meta(FOLLOW_CONNECTED, true)
		on_theme(control, HudStyle._refollow.bind(control))
	write_theme(control, HudStyle._refollow.bind(control))

static func unfollow(control: Control) -> void:
	if not control.has_meta(FOLLOW):
		return
	for name_of: StringName in (control.get_meta(FOLLOW) as Array)[0]:
		control.remove_theme_color_override(name_of)
	control.remove_meta(FOLLOW)

const FOLLOW: StringName = &"hud_follow"
const FOLLOW_CONNECTED: StringName = &"hud_follow_connected"

static func _refollow(control: Control) -> void:
	if not is_instance_valid(control) or not control.has_meta(FOLLOW):
		return
	var held: Array = control.get_meta(FOLLOW)
	var now: Color = (held[1] as Callable).call(control)
	for name_of: StringName in held[0]:
		if not control.has_theme_color_override(name_of) or control.get_theme_color(name_of) != now:
			control.add_theme_color_override(name_of, now)

static func on_theme(control: Control, write: Callable) -> void:
	if not control.has_meta(THEME_WRITERS):
		control.set_meta(THEME_WRITERS, [])
		control.theme_changed.connect(HudStyle._theme_changed.bind(control))
	(control.get_meta(THEME_WRITERS) as Array).append(write)

static func write_theme(control: Control, write: Callable) -> void:
	if control.has_meta(THEME_WRITING):
		write.call()
		return
	control.set_meta(THEME_WRITING, true)
	write.call()
	if is_instance_valid(control):
		control.remove_meta(THEME_WRITING)

const THEME_WRITERS: StringName = &"hud_theme_writers"
const THEME_WRITING: StringName = &"hud_theme_writing"

static func _theme_changed(control: Control) -> void:
	if not is_instance_valid(control) or control.has_meta(THEME_WRITING):
		return
	write_theme(control, func() -> void:
		for write: Callable in control.get_meta(THEME_WRITERS):
			if write.is_valid():
				write.call())

static func free_peoples_metal(control: Control) -> Color:
	return ink(control, &"outline").lerp(ink(control, &"accent"), 0.35)

static func ink(control: Control, token: StringName) -> Color:
	if control != null and control.has_theme_color(token, UiTheme.TOKEN_TYPE):
		return control.get_theme_color(token, UiTheme.TOKEN_TYPE)
	return UiTheme.live(token)

static func told(colour: String, otherwise: Color) -> Color:
	return Color.from_string(colour, otherwise)

static func fade(alpha: float) -> Color:
	return Color(1.0, 1.0, 1.0, alpha)

const CLEAR := Color(0.0, 0.0, 0.0, 0.0)


const GAP_ROW: int = 4
const GAP: int = 8
const GAP_GROUP: int = 12
const GAP_COLUMN: int = 16
const GAP_LIST_ROW: int = 2
const GAPS: Array[int] = [0, GAP_LIST_ROW, GAP_ROW, GAP, GAP_GROUP, GAP_COLUMN, 24]
const LIST_ROW: float = 24.0
const LIST_ROW_PICTURE: float = 28.0
const HOVER_ALPHA: float = 0.12
const RULE_ALPHA: float = 0.45
const MENU_WAIT_SECONDS: float = 8.0
const PENDING: StringName = &"hud_pending"
const HELD_ALPHA: float = 0.7

static func rule(vertical: bool = false) -> Control:
	var line := ColorRect.new()
	line.name = "Rule"
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.color = ink(null, &"rule")
	if vertical:
		line.custom_minimum_size = Vector2(1.0, 0.0)
		line.size_flags_vertical = Control.SIZE_EXPAND_FILL
	else:
		line.custom_minimum_size = Vector2(0.0, 1.0)
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	on_theme(line, func() -> void: line.color = ink(line, &"rule"))
	return line

static func list_head(columns: Array[Dictionary]) -> HBoxContainer:
	return ListRow.Head.new(columns)

static func group_heading(column: Container, words: String) -> Control:
	var box := VBoxContainer.new()
	box.name = "GroupHeading"
	box.add_theme_constant_override("separation", GAP_ROW)
	var label := text(words.to_upper(), TINY_SIZE, &"text_dim")
	label.name = "Words"
	var spaced := FontVariation.new()
	spaced.base_font = label.get_theme_default_font()
	spaced.spacing_glyph = 1
	label.add_theme_font_override(&"font", spaced)
	box.add_child(label)
	box.add_child(rule())
	if column != null:
		column.add_child(box)
	return box

static func fact_rows(pairs: Array) -> GridContainer:
	var grid := GridContainer.new()
	grid.name = "FactRows"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", GAP_GROUP)
	grid.add_theme_constant_override("v_separation", GAP_ROW)
	for pair: Variant in pairs:
		var row: Array = pair as Array
		if row == null or row.size() < 2:
			continue
		var key := text(str(row[0]), SMALL_SIZE, &"text_dim")
		key.name = "Key"
		var value := text(str(row[1]), SMALL_SIZE, StringName(row[2]) if row.size() > 2 else &"text")
		value.name = "Value"
		value.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(key)
		grid.add_child(value)
	return grid

static func tile(name_of: String, figure: String) -> Control:
	var box := VBoxContainer.new()
	box.name = "Tile"
	box.custom_minimum_size.x = 64.0
	box.add_theme_constant_override("separation", 0)
	var value := text(figure, TITLE_SIZE, &"title")
	value.name = "Figure"
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	embolden(value)
	var key := text(name_of, TINY_SIZE, &"text_dim")
	key.name = "Name"
	key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(value)
	box.add_child(key)
	return box

static func account_menu_wait(control: Control, on: bool) -> void:
	hold(control, on)
	if control == null or not is_instance_valid(control):
		return
	var timer: Timer = control.get_node_or_null(^"MenuWaitTimer") as Timer
	if not on:
		if timer != null:
			timer.stop()
		return
	if timer == null:
		timer = Timer.new()
		timer.name = "MenuWaitTimer"
		timer.one_shot = true
		timer.timeout.connect(HudStyle.account_menu_wait.bind(control, false))
		control.add_child(timer, false, Node.INTERNAL_MODE_BACK)
	timer.wait_time = MENU_WAIT_SECONDS
	timer.autostart = true
	if timer.is_inside_tree():
		timer.start()

static func hold(control: Control, on: bool) -> void:
	if control == null or not is_instance_valid(control) or on == control.has_meta(PENDING):
		return
	foot_line(control, on)
	control.modulate = fade(HELD_ALPHA if on else 1.0)
	if on:
		control.set_meta(PENDING, true)
	else:
		control.remove_meta(PENDING)
	if not control is BaseButton:
		return
	var button := control as BaseButton
	if on:
		control.set_meta(&"hud_pending_was_disabled", button.disabled)
		button.disabled = true
	else:
		button.disabled = bool(control.get_meta(&"hud_pending_was_disabled", false))
		control.remove_meta(&"hud_pending_was_disabled")

static func allow(button: BaseButton, on: bool) -> void:
	if button.has_meta(PENDING):
		button.set_meta(&"hud_pending_was_disabled", not on)
	else:
		button.disabled = not on

static func foot_line(control: Control, on: bool) -> void:
	var line: ColorRect = control.get_node_or_null(^"PendingLine") as ColorRect
	if line == null and on:
		line = ColorRect.new()
		line.name = "PendingLine"
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.color = ink(control, &"partial")
		line.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		line.offset_top = -2.0
		control.add_child(line, false, Node.INTERNAL_MODE_BACK)
	if line != null:
		line.visible = on

const PICKED_ALPHA: float = 0.30
const FLASH_ALPHA: float = 0.45

static func ground(control: Control, token: StringName, alpha: float) -> Color:
	return Color(ink(control, token), alpha)

static func markup_colour(token: StringName) -> String:
	return "#" + ink(null, token).to_html(false)

static func embolden(control: Control) -> void:
	var base: Font = control.get_theme_font("font") if control.has_theme_font("font") else control.get_theme_default_font()
	if base == ShippedFonts.BOOK:
		control.add_theme_font_override("font", ShippedFonts.BOLD)
		return
	if base == ShippedFonts.UI:
		control.add_theme_font_override("font", ShippedFonts.UI_BOLD)
		return
	if base == ShippedFonts.TITLE:
		control.add_theme_font_override("font", ShippedFonts.TITLE_BOLD)
		return
	var bold := FontVariation.new()
	bold.base_font = base
	bold.variation_embolden = 0.6
	control.add_theme_font_override("font", bold)

static func monospace(bold: bool = false) -> Font:
	return ShippedFonts.BOLD if bold else ShippedFonts.BOOK

static func keep_keys_away(control: Control) -> void:
	control.focus_mode = Control.FOCUS_NONE


const ROUND: int = 9

static func soft_panel(ground: Variant = &"surface_soft", radius: int = ROUND, side: float = 8.0, upright: float = 2.0,
		alpha: float = -1.0) -> StyleBoxFlat:
	var box: StyleBoxFlat = _box_of(ground, alpha, &"")
	box.set_corner_radius_all(radius)
	box.anti_aliasing = true
	box.content_margin_left = side
	box.content_margin_right = side
	box.content_margin_top = upright
	box.content_margin_bottom = upright
	return box

static func block(button: BaseButton, reason: String, named: String = "") -> void:
	button.disabled = not reason.is_empty()
	button.tooltip_text = named if reason.is_empty() else reason

static func soft_button(button: Button, text: String, size: int = SMALL_SIZE, radius: int = ROUND) -> void:
	button.text = text
	button.add_theme_font_size_override("font_size", size)
	button.theme_type_variation = UiTheme.BUTTON_VARIATION
	if radius != ROUND:
		var theme: Theme = ThemeDB.get_project_theme()
		for which: StringName in BUTTON_STATES:
			var source: StyleBoxFlat = theme.get_stylebox(which, UiTheme.BUTTON_VARIATION) as StyleBoxFlat \
				if theme != null and theme.has_stylebox(which, UiTheme.BUTTON_VARIATION) else null
			var box: StyleBoxFlat = source.duplicate() if source != null else soft_panel(&"surface_soft", radius, 7.0, 1.0)
			box.set_corner_radius_all(radius)
			box.set_meta(FROM_VARIATION, which)
			button.add_theme_stylebox_override(which, box)
		if not button.has_meta(FROM_VARIATION):
			button.set_meta(FROM_VARIATION, true)
			on_theme(button, HudStyle._follow_variation.bind(button))
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	keep_keys_away(button)

const BUTTON_STATES: Array[StringName] = [&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled"]
const FROM_VARIATION: StringName = &"hud_from_variation"

static func _follow_variation(button: Button) -> void:
	var theme: Theme = ThemeDB.get_project_theme()
	if not is_instance_valid(button) or theme == null:
		return
	for which: StringName in BUTTON_STATES:
		if not button.has_theme_stylebox_override(which):
			continue
		var box := button.get_theme_stylebox(which) as StyleBoxFlat
		if box == null or not box.has_meta(FROM_VARIATION):
			continue
		var state: StringName = box.get_meta(FROM_VARIATION)
		var source := theme.get_stylebox(state, UiTheme.BUTTON_VARIATION) as StyleBoxFlat \
			if theme.has_stylebox(state, UiTheme.BUTTON_VARIATION) else null
		if source == null:
			continue
		if box.bg_color != source.bg_color:
			box.bg_color = source.bg_color
		if box.border_color != source.border_color:
			box.border_color = source.border_color

static func framed_button(button: Button, text: String, size: int = SMALL_SIZE) -> void:
	soft_button(button, text, size)
	frame_grounds(button)

static func exit_pill(button: Button, text: String, tone: StringName = &"text") -> void:
	framed_button(button, text, TINY_SIZE)
	tint(button, tone)
	for which: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var box := button.get_theme_stylebox(which) as StyleBoxFlat
		if box != null:
			box.content_margin_left = 6.0
			box.content_margin_right = 6.0
			box.content_margin_top = 1.0
			box.content_margin_bottom = 1.0

static func frame_grounds(button: Button) -> void:
	var side: float = 3.0 if button.icon != null else 7.0
	for state: StringName in BUTTON_STATES:
		var pressed: bool = state in [&"pressed", &"hover_pressed"]
		var border: StringName = &"focus" if pressed or state == &"hover" else &"outline"
		var box := TokenBox.new(&"button_pressed" if pressed else &"surface_dense", -1.0, border, 0.35 if state == &"disabled" else -1.0)
		box.set_border_width_all(1)
		box.set_corner_radius_all(3)
		box.content_margin_left = side
		box.content_margin_right = side
		box.content_margin_top = 2.0
		box.content_margin_bottom = 2.0
		box.anti_aliasing = true
		button.add_theme_stylebox_override(state, box)

const DOUBLE_CLICK_SECONDS: float = 0.3

static func one_or_two_clicks(button: Button, single: Callable, twice: Callable) -> void:
	button.button_mask = MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT
	button.gui_input.connect(func(event: InputEvent) -> void:
		var press := event as InputEventMouseButton
		if press == null or not press.pressed or button.disabled:
			return
		var serial: int = int(button.get_meta(&"click_serial", 0)) + 1
		button.set_meta(&"click_serial", serial)
		if bool(button.get_meta(&"one_click_menu", false)) and press.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			twice.call()
			return
		if press.button_index == MOUSE_BUTTON_RIGHT or (press.button_index == MOUSE_BUTTON_LEFT and press.double_click):
			twice.call()
		elif press.button_index == MOUSE_BUTTON_LEFT and button.is_inside_tree():
			Later.after(button, DOUBLE_CLICK_SECONDS, func() -> void:
				if int(button.get_meta(&"click_serial", 0)) == serial:
					single.call()))

static func theme_box(button: Button, state: StringName) -> StyleBox:
	if not button.is_inside_tree() and not button.has_theme_stylebox_override(state):
		var theme: Theme = ThemeDB.get_project_theme()
		var variation: StringName = button.theme_type_variation
		if theme != null and variation != &"" and theme.has_stylebox(state, variation):
			return theme.get_stylebox(state, variation)
	return button.get_theme_stylebox(state)

static func bare_button(button: Button, text: String, size: int = SMALL_SIZE) -> void:
	soft_button(button, text, size, 6)
	var empty := StyleBoxEmpty.new()
	button.add_theme_stylebox_override("normal", empty)
	button.add_theme_stylebox_override("disabled", empty)
	(button.get_theme_stylebox("hover") as StyleBoxFlat).set_content_margin_all(0.0)
	(button.get_theme_stylebox("pressed") as StyleBoxFlat).set_content_margin_all(0.0)
	button.add_theme_constant_override("outline_size", 1)
	button.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.35))

const SHADOW := Color(0.0, 0.0, 0.0, 0.75)

static func shadowed(control: Control) -> void:
	control.add_theme_color_override("font_shadow_color", SHADOW)
	control.add_theme_constant_override("shadow_offset_x", 1)
	control.add_theme_constant_override("shadow_offset_y", 1)


const STATUS_PAD: float = 3.0
const PROMPT_LETTER_W: float = 18.0
const PROMPT_LETTER_PAD: float = 2.0

static func prompt_letter_cell(button: Button, text: String) -> void:
	status_cell(button, text)
	button.custom_minimum_size = Vector2(PROMPT_LETTER_W, HIT)
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	for which: String in ["normal", "hover", "pressed", "disabled"]:
		var box: StyleBox = button.get_theme_stylebox(which)
		box.content_margin_left = PROMPT_LETTER_PAD
		box.content_margin_right = PROMPT_LETTER_PAD

static func status_cell(button: Button, text: String) -> void:
	bare_button(button, text, SMALL_SIZE)
	button.custom_minimum_size = Vector2(HIT, HIT)
	var empty := StyleBoxEmpty.new()
	empty.content_margin_left = STATUS_PAD
	empty.content_margin_right = STATUS_PAD
	button.add_theme_stylebox_override("normal", empty)
	button.add_theme_stylebox_override("disabled", empty)
	for which: String in ["hover", "pressed"]:
		var ground := button.get_theme_stylebox(which) as StyleBoxFlat
		ground.set_corner_radius_all(3)
		ground.content_margin_left = STATUS_PAD
		ground.content_margin_right = STATUS_PAD
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.size_flags_vertical = Control.SIZE_FILL

const GLANCE_OUTLINE: int = 4

static func glance(control: Control) -> void:
	control.add_theme_color_override("font_outline_color", ink(control, &"glance_outline"))
	control.add_theme_constant_override("outline_size", GLANCE_OUTLINE)

static func corner_ground(control: Control, corner: Vector2, reach_down: float = 0.65, alpha: float = HudFade.CORNER_GROUND_ALPHA,
		hold: Vector2 = Vector2(0.55, 0.55), pad: Vector2 = Vector2.ZERO, bleed: bool = true) -> HudFade:
	var box := HudFade.make(ink(control, &"surface_corner"), alpha, corner, hold, 0.0)
	box.reach = Vector2(0.0, reach_down)
	box.pad = pad
	box.bleed = bleed
	return box

static func margins(margin: float) -> StyleBoxEmpty:
	var box := StyleBoxEmpty.new()
	box.set_content_margin_all(margin)
	return box

static func status_dot() -> Label:
	var dot := label("·", SMALL_SIZE, &"text_dim")
	dot.self_modulate = fade(0.45)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	dot.size_flags_vertical = Control.SIZE_FILL
	return dot

static func prompt_letter_width(button: Button, texts: PackedStringArray) -> float:
	var font: Font = button.get_theme_font("font")
	var size: int = button.get_theme_font_size("font_size")
	var widest: float = 0.0
	for text: String in texts:
		widest = maxf(widest, font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
	var width: float = maxf(ceilf(widest) + PROMPT_LETTER_PAD * 2.0, PROMPT_LETTER_W)
	button.custom_minimum_size.x = width
	return width

static func status_width(button: Button, texts: PackedStringArray) -> float:
	var font: Font = button.get_theme_font("font")
	var size: int = button.get_theme_font_size("font_size")
	var widest: float = 0.0
	for text: String in texts:
		widest = maxf(widest, font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
	var width: float = maxf(ceilf(widest) + STATUS_PAD * 2.0, HIT)
	button.custom_minimum_size.x = width
	return width

static func fitted_width(preferred: float, room: float, least: float) -> float:
	return clampf(room, least, preferred)

static func variable_pill(button: Button, words: String = "") -> void:
	soft_button(button, words, SMALL_SIZE, 10)
	_paint_variable_pill(button, 8.0, 10)
	on_theme(button, HudStyle._paint_variable_pill.bind(button, 8.0, 10))

static func trouble_pill(button: Button, words: String = "") -> void:
	status_cell(button, words)
	_paint_variable_pill(button, STATUS_PAD, 8)
	on_theme(button, HudStyle._paint_variable_pill.bind(button, STATUS_PAD, 8))

static func _paint_variable_pill(button: Button, pad_x: float = 8.0, radius: int = 10) -> void:
	if not is_instance_valid(button):
		return
	var ground := StyleBoxFlat.new()
	ground.bg_color = Color(ink(button, &"surface_dense"), 0.80)
	ground.border_color = Color(ink(button, &"outline"), 0.72)
	ground.set_border_width_all(1)
	ground.set_corner_radius_all(radius)
	ground.content_margin_left = pad_x
	ground.content_margin_right = pad_x
	ground.content_margin_top = 2.0
	ground.content_margin_bottom = 2.0
	ground.anti_aliasing = true
	var hover: StyleBoxFlat = ground.duplicate()
	hover.bg_color = Color(ink(button, &"surface_window"), 0.88)
	hover.border_color = ink(button, &"focus")
	var pressed: StyleBoxFlat = hover.duplicate()
	pressed.bg_color = ink(button, &"button_pressed")
	var disabled: StyleBoxFlat = ground.duplicate()
	disabled.bg_color = Color(ink(button, &"surface_dense"), 0.68)
	disabled.border_color = Color(ink(button, &"outline"), 0.48)
	for pair: Array in [[&"normal", ground], [&"hover", hover], [&"pressed", pressed], [&"hover_pressed", pressed], [&"disabled", disabled]]:
		button.add_theme_stylebox_override(pair[0], pair[1])
	button.add_theme_constant_override("outline_size", 1)
	button.add_theme_color_override("font_outline_color", ink(button, &"glance_outline"))

static func icon_button(button: Button, icon_texture: Texture2D, tip: String, side: float = HIT) -> Button:
	if button == null:
		button = Button.new()
	button.icon = icon_texture
	framed_button(button, "", SMALL_SIZE)
	button.tooltip_text = tip
	button.expand_icon = false
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.custom_minimum_size = Vector2(side, side)
	_paint_icon_button(button)
	on_theme(button, HudStyle._paint_icon_button.bind(button))
	return button

static func _paint_icon_button(button: Button) -> void:
	if not is_instance_valid(button):
		return
	var rest: Color = ink(button, &"text")
	var lit: Color = ink(button, &"focus")
	button.add_theme_color_override("icon_normal_color", rest)
	button.add_theme_color_override("icon_focus_color", rest)
	button.add_theme_color_override("icon_hover_color", lit)
	button.add_theme_color_override("icon_pressed_color", lit)
	button.add_theme_color_override("icon_hover_pressed_color", lit)
	button.add_theme_color_override("icon_disabled_color", Color(ink(button, &"text_dim"), 0.7))
