class_name HudStyle
extends RefCounted

# The look the pieces drawn over the world share: one translucent ground, small type and the
# handful of colours that mean something. Kept in one place so that the info bar, the menu, the
# transcript and the minimap agree, and small on purpose: the 3D view is the point, and whatever
# stands in front of it has to stay out of its way.
#
# The colours are the palette's (HudPalette, docs/specs/hud-v1.md §3; fact `ui.look`, whose one writer is UiTheme).
# Every helper here takes a palette token and reads the live palette: text(), label() and tint() give a control a
# theme variation or a colour that follows a palette change; panel() and soft_panel() given a token make a TokenBox,
# which paints itself again at every palette switch; ink() is a token's colour now. A control drawing itself reads
# ink(self, token) in _draw() and redraws on NOTIFICATION_THEME_CHANGED.

const TITLE_SIZE: int = 14
const BODY_SIZE: int = 12
const SMALL_SIZE: int = 11
const TINY_SIZE: int = 10
## The start screen's title alone (docs/current/ui-style.md, "Type").
const HERO_SIZE: int = 20

## A ground with `margin` inside, radius 4, and with `edge` a 1 px `outline` edge. `ground` is a palette token (the
## box then follows a palette switch: TokenBox) or a Color the caller worked out; `alpha` at or above 0 replaces the
## ground's alpha.
static func panel(ground: Variant = &"surface", margin: float = 8.0, edge: bool = false, alpha: float = -1.0) -> StyleBoxFlat:
	var box: StyleBoxFlat = _box_of(ground, alpha, &"outline" if edge else &"")
	if edge:
		box.set_border_width_all(1)
	box.set_corner_radius_all(4)
	box.set_content_margin_all(margin)
	return box

## A box whose ground is `ground` (a token, followed, or a fixed Color) at `alpha` (below 0: its own), and whose edge
## colour is the token `edge` (none: &"").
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

## A StyleBoxFlat whose colours are palette tokens (panel() and soft_panel() given a token, or an edge): it takes them
## from the live palette when made and again at every change of the project theme, which HudPalette.apply() writes
## once per switch, so a ground built once follows a palette switch with no wiring in its caller. An empty token
## leaves that colour as set. A copy (duplicate()) is a fixed box: a caller who recolours a copy keeps its colours.
## A caller sets no colour on a TokenBox itself (the next switch would paint over it): it asks for a Color ground.
class TokenBox extends StyleBoxFlat:
	var ground_token: StringName = &""
	## The ground's alpha, or below 0 the token's own.
	var ground_alpha: float = -1.0
	var edge_token: StringName = &""

	func _init(ground: StringName = &"", alpha: float = -1.0, edge: StringName = &"") -> void:
		ground_token = ground
		ground_alpha = alpha
		edge_token = edge
		paint()
		var theme: Theme = ThemeDB.get_project_theme()
		if theme != null and not (ground.is_empty() and edge.is_empty()):
			theme.changed.connect(paint)

	## Takes the tokens' colours now; a colour already right is not written again (a write says `changed`).
	func paint() -> void:
		if not ground_token.is_empty():
			var ground: Color = HudStyle.ink(null, ground_token)
			if ground_alpha >= 0.0:
				ground.a = ground_alpha
			if bg_color != ground:
				bg_color = ground
		if not edge_token.is_empty():
			var edge: Color = HudStyle.ink(null, edge_token)
			if border_color != edge:
				border_color = edge

## The group every window is in (window_ground()): Hud.add_popup() takes in only windows of this group.
const WINDOW_GROUP: StringName = &"hud_window"

## Gives `window` its ground: the palette's `surface_window` with an `outline` edge, `margin` inside (FEAT.232). The
## one way a window gets its ground; no window colours its own. The box follows a palette change: on the window's
## theme_changed its colours are written again where they differ (a changed box gives theme_changed once more).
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
		var metal: Color = ink(window, &"outline").lerp(ink(window, &"accent"), 0.35)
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

# -- The window frame (FEAT.234, FIX.452, FEAT.239; docs/current/ui-style.md: window frame, button order, targets) --

## Every window title's size, and the margin inside every window.
const WINDOW_SIZE: int = 16
const WINDOW_MARGIN: float = 12.0
## A window's size class's least and preferred width (FIX.739; docs/current/ui-style.md 8.2), for the windows that still
## fit themselves in fit_room(): the same numbers as WindowPlace.CLASSES, which owns the classes. A new window calls
## WindowPlace.fit(panel, class) instead (tests/test_hud_style_contract.py, own_width).
const COMPACT_WIDTH := Vector2(320.0, 400.0)
const LIST_WIDTH := Vector2(480.0, 640.0)
const WORKSPACE_WIDTH := Vector2(720.0, 920.0)
## Below this much room a window collapses what is optional: side previews, secondary columns (FIX.739).
const NARROW_WIDTH: float = 680.0
## The smallest hit area of anything pressed in play, and the height of a list row.
const HIT: float = 24.0
const ROW: float = 20.0
## The group of every window head (window_head()); the tests find a window's head by it.
const HEAD_GROUP: StringName = &"hud_window_head"
## The group of every window foot (window_foot()), and a button's role in it (window_button()).
const FOOT_GROUP: StringName = &"hud_window_foot"
const ROLE: StringName = &"window_button_role"
## A pressable control's meta naming why it may stay under the HIT floor (tests/hud_targets_smoke.gd); each reason is
## one of TARGET_EXCEPTIONS.
const UNDER_FLOOR: StringName = &"under_hit_floor"
## Why a control may be pressed under the HIT floor. None today: the status line and the selected-variables line grew
## to HIT (the user, 2026-11-12, FIX.452); a new exception needs a reason here.
const TARGET_EXCEPTIONS: Dictionary[StringName, String] = {}

## The windows' type scale (FEAT.431; ADR 0224, decided by Fable 2026-12-03, superseding ADR 0195's numbers): one step
## over the HUD's, not two: 16 window titles, 14 titles, 13 reading text, 12 controls and list rows, 11 metadata, and
## 28 px click targets. A window's parts are made with the HUD's sizes; window_type() maps them (WINDOW_TYPE) when
## WindowPlace places the window, so every window takes the scale in one place, rows built later included.
const WINDOW_TITLE_SIZE: int = 16
const WINDOW_BODY_SIZE: int = 13
const WINDOW_CONTROL_SIZE: int = 12
const WINDOW_META_SIZE: int = 11
const WINDOW_HIT: float = 28.0
## A HUD size in a window -> its window size.
const WINDOW_TYPE: Dictionary[int, int] = {TINY_SIZE: WINDOW_META_SIZE, SMALL_SIZE: WINDOW_CONTROL_SIZE,
	BODY_SIZE: WINDOW_BODY_SIZE, TITLE_SIZE: TITLE_SIZE, WINDOW_SIZE: WINDOW_TITLE_SIZE}
## A control's meta: window_type() has set its size.
const WINDOW_TYPED: StringName = &"hud_window_typed"
## The group of a window's scrolling body (scroll_body()): WindowPlace shortens it where the window is taller than its
## room, the head and foot staying (FEAT.431, the dialogs review page 2: "a fixed header and footer, a scrolling body").
const SCROLL_BODY_GROUP: StringName = &"hud_window_scroll_body"
## A body's meta: its height at full (shrinkable()), for a body that is not a ScrollContainer.
const BODY_FULL: StringName = &"hud_window_body_full"

## The close "×" glyph size and its hit area (FIX.693; FIX.696, the user 2026-11-29: "the cross could be a bit bigger"):
## the hero size inside the same 28 px target, the head no taller.
const CLOSE_SIZE: int = HERO_SIZE
const CLOSE_HIT: float = 28.0

## The one close "×": a bare glyph at CLOSE_SIZE centred in a CLOSE_HIT x CLOSE_HIT hit area (FIX.452, FIX.693). Window
## heads (window_head()) and the cards' corners (examine, mob panel, zone card) all use it; it takes no size of its own.
static func close_button(button: Button = null) -> Button:
	if button == null:
		button = Button.new()
	bare_button(button, "×", CLOSE_SIZE)
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.custom_minimum_size = Vector2(CLOSE_HIT, CLOSE_HIT)
	glance(button)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return button

## Gives `button` at least the HIT x HIT hit area (FIX.452); what it draws may stay smaller.
static func hit_floor(button: Control, floor_size: Vector2 = Vector2(HIT, HIT)) -> void:
	button.custom_minimum_size = button.custom_minimum_size.max(floor_size)

## Pads a picture button drawn `drawn` large out to the HIT x HIT hit area: its grounds get the margin, so the picture
## keeps its size in the middle of a larger target (FIX.452). Returns the padding on each side; a caller placing the
## button by hand moves it that much up and left and makes it that much larger.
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

## A window's head (FEAT.234), with its rule under it (draw_rule_beside()): `title` at WINDOW_SIZE in the `title` colour on the left, then `actions`, then the "×"
## that calls `close` (none when `close` is not valid: a step screen whose dismiss is a word in its foot). `button`: the
## caller's own close button to dress, else a new one. Every window builds its head here.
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

## Draws the window's rule (guide 4.4 a, b) along `part`'s bottom (a head) or top (`above`: a foot), full width, in the
## middle of the gap its VBoxContainer leaves: the head and the foot draw their own, so no window adds a separator.
static func draw_rule_beside(part: Control, above: bool) -> void:
	part.draw.connect(func() -> void:
		var holder := part.get_parent() as VBoxContainer
		var gap: float = float(holder.get_theme_constant(&"separation")) if holder != null else float(GAP)
		var y: float = -roundf(gap * 0.5) - 1.0 if above else part.size.y + roundf(gap * 0.5)
		var rule_col: Color = ink(part, &"rule")
		var kind: int = ornament_kind(part)
		if above or kind == UiTheme.ORNAMENT_OFF or part.size.x < 120.0:
			part.draw_rect(Rect2(0.0, y, part.size.x, 1.0), rule_col)
			return
		var mid: float = roundf(part.size.x * 0.5)
		var cy: float = y + 0.5
		if kind == UiTheme.ORNAMENT_SHADOW:
			var clear: float = 11.0
			part.draw_rect(Rect2(0.0, y, maxf(mid - clear, 0.0), 1.0), rule_col)
			part.draw_rect(Rect2(mid + clear, y, maxf(part.size.x - mid - clear, 0.0), 1.0), rule_col)
			var core: Color = ink(part, &"ornament_dark").lerp(ink(part, &"danger"), 0.22)
			part.draw_colored_polygon(PackedVector2Array([
				Vector2(mid, cy - 2.5),
				Vector2(mid + 8.0, cy),
				Vector2(mid, cy + 2.5),
				Vector2(mid - 8.0, cy),
			]), Color(core, 0.80))
		else:
			var clear: float = 8.0
			part.draw_rect(Rect2(0.0, y, maxf(mid - clear, 0.0), 1.0), rule_col)
			part.draw_rect(Rect2(mid + clear, y, maxf(part.size.x - mid - clear, 0.0), 1.0), rule_col)
			var metal: Color = ink(part, &"outline").lerp(ink(part, &"accent"), 0.35)
			part.draw_colored_polygon(PackedVector2Array([
				Vector2(mid, cy - 3.0),
				Vector2(mid + 4.0, cy),
				Vector2(mid, cy + 3.0),
				Vector2(mid - 4.0, cy),
			]), Color(metal, 0.78)))

## A window's button (FEAT.239): `role` &"" a plain one, &"primary" the window's main action (the `focus` edge,
## rightmost in its foot), &"danger" a destructive one (Quit, Delete, Reset: `danger` words, apart at the foot's left).
## Small type, the mouse only (keep_keys_away) unless the caller gives it focus. Every window button is made here.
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

## Gives `button` its role in a foot (window_button()): the variation that draws it, and the meta the tests read.
static func set_role(button: Button, role: StringName) -> void:
	button.set_meta(ROLE, role)
	match role:
		&"primary":
			button.theme_type_variation = UiTheme.PRIMARY_VARIATION
		&"danger":
			button.theme_type_variation = UiTheme.DANGER_VARIATION
		_:
			button.theme_type_variation = &""

## A window's foot (FEAT.239), with its rule over it (draw_rule_beside()): `destructive` apart at the far left, then a gap, then `buttons` right-aligned in the
## order given, which is [Cancel/Close] [secondary] [Primary]: dismiss left of the primary, the primary rightmost.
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

## A label at `size` in `colour`: a palette token (tint(), which follows a palette change) or a Color the caller
## worked out (a state's colour; kept as given).
static func label(text: String = "", size: int = BODY_SIZE, colour: Variant = &"text") -> Label:
	var control := Label.new()
	control.text = text
	control.add_theme_font_size_override("font_size", size)
	colour_words(control, colour)
	return control

## Gives a Label `colour`: a token through tint(), a Color as its own font colour.
static func colour_words(control: Label, colour: Variant) -> void:
	if colour is StringName or colour is String:
		tint(control, StringName(colour))
	else:
		control.add_theme_color_override("font_color", colour)

## Gives `root` and every control under it the windows' type scale (FEAT.431): a size override of the HUD's scale
## becomes its window size (WINDOW_TYPE); a control with none takes WINDOW_CONTROL_SIZE (WINDOW_BODY_SIZE for read
## text); a pressable control is at least WINDOW_HIT tall. Each control once (WINDOW_TYPED), so it may run at every
## placing. Sizes not in the HUD's scale (the close "×", a picture's glyph) stay.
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

## A window's scrolling body around `content` (SCROLL_BODY_GROUP): as tall as its content until WindowPlace shortens it.
static func scroll_body(content: Control) -> ScrollContainer:
	var body := ScrollContainer.new()
	body.name = "ScrollBody"
	body.add_to_group(SCROLL_BODY_GROUP)
	body.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.follow_focus = true
	# Fills a page that is taller (a Settings tab); in a window sized to its content WindowPlace.fit_bodies() sets it.
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(content)
	return body

## Makes `body` a window's body that WindowPlace may shorten like a scroll_body() (FEAT.431; the review of 2026-12-03,
## A4): `full` tall at most, down to WindowPlace.SHORTEST_BODY where the window's room is short. For a body that scrolls
## inside (a split of two lists, a list), not a ScrollContainer.
static func shrinkable(body: Control, full: float) -> void:
	body.add_to_group(SCROLL_BODY_GROUP)
	body.set_meta(BODY_FULL, full)
	body.custom_minimum_size.y = full

## The widest a help card's text runs before it wraps, in pixels.
const HELP_WIDTH: float = 340.0

## A tooltip that reads like a help page: the words in small type, wrapping at HELP_WIDTH and line-spaced; Godot puts
## it on the tooltip's own ground (the theme's TooltipPanel). A short text keeps its own width. Return it from a
## control's _make_custom_tooltip().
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

## The marker of a game-information hover (ADR 0226 as the user amended it, 2026-12-03: "keep things like item stats,
## spells info, additional effect info"): a hover about a game thing (an item's stats, a spell's or skill's book values,
## an effect's words and time, a mob, a figure) may explain freely; a plain UI control's tooltip only names
## (docs/current/ui-style.md 7). The tooltip checks (tests/tooltips_smoke.gd, tests/test_hud_style_contract.py) pass
## over a control so marked, and over nothing else.
const GAME_INFO: StringName = &"game_info"

## Marks `control`'s hover as game information (GAME_INFO) and sets `words` as its tooltip: the one way a hover may
## explain. A control that builds its card in _make_custom_tooltip() passes the text Godot needs to show one.
static func game_info(control: Control, words: String) -> void:
	control.set_meta(GAME_INFO, true)
	control.tooltip_text = words

## A label whose tooltip is a help card (help_card()), for long tooltips such as a room's description.
class HelpLabel extends Label:
	func _make_custom_tooltip(for_text: String) -> Object:
		return HudStyle.help_card(for_text)

## label(), with its tooltip shown as a help card.
static func help_label(words: String = "", size: int = BODY_SIZE, colour: Variant = &"text") -> Label:
	var control := HelpLabel.new()
	control.text = words
	control.add_theme_font_size_override("font_size", size)
	colour_words(control, colour)
	return control

## A label in the palette's `token` colour (UiTheme.LABEL_VARIATIONS: &"text", &"text_dim", &"title", &"accent",
## &"warning", &"danger", &"good", &"partial", &"off", &"unknown"), which follows a palette change.
static func text(words: String = "", size: int = BODY_SIZE, token: StringName = &"text") -> Label:
	var control := Label.new()
	control.text = words
	control.add_theme_font_size_override("font_size", size)
	tint(control, token)
	return control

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

## The palette's `token` colour as `control` sees it now (UiTheme.TOKEN_TYPE in its theme), else the live palette's
## (UiTheme.live(): the project theme's, which HudPalette.apply() rewrites in place; also for a static builder, with no
## control). A control drawing itself reads its colours here in _draw() and redraws on NOTIFICATION_THEME_CHANGED.
static func ink(control: Control, token: StringName) -> Color:
	if control != null and control.has_theme_color(token, UiTheme.TOKEN_TYPE):
		return control.get_theme_color(token, UiTheme.TOKEN_TYPE)
	return UiTheme.live(token)

## White at `alpha`: a modulate that only fades what it is laid on, never tints it (FEAT.236; decided by Fable,
## 2026-11-12, user asleep). A tinted fade is a token (ground()).
static func fade(alpha: float) -> Color:
	return Color(1.0, 1.0, 1.0, alpha)

## Nothing: a ground or a fill that is not drawn.
const CLEAR := Color(0.0, 0.0, 0.0, 0.0)

# -- The guide's helpers (docs/current/ui-style.md; FEAT.UX slice A, the Fable review of 2026-12-03) ------------------

## The spacing scale (guide 4.1): between rows, the standard gap (a label and its control, a card's margin), between
## groups, between columns; list rows stand LIST_ROW_GAP apart. No other gap exists in a window.
const GAP_ROW: int = 4
const GAP: int = 8
const GAP_GROUP: int = 12
const GAP_COLUMN: int = 16
const GAP_LIST_ROW: int = 2
## Every gap the guide allows (tests/test_hud_style_contract.py reads this list's values).
const GAPS: Array[int] = [0, GAP_LIST_ROW, GAP_ROW, GAP, GAP_GROUP, GAP_COLUMN, 24]
## A list row's height in a window (guide 9.3), and with a picture.
const LIST_ROW: float = 24.0
const LIST_ROW_PICTURE: float = 28.0
## The alpha of a row's ground under the pointer (`accent`, guide 3.1 `row_hover`) and of a rule (`outline`).
const HOVER_ALPHA: float = 0.12
const RULE_ALPHA: float = 0.45
## How long a control stays pending (pending()) when nothing answers.
const PENDING_SECONDS: float = 8.0
## The meta pending() keeps on a control while it waits.
const PENDING: StringName = &"hud_pending"

## The one rule (guide 4.4): a 1 px line in the `rule` token, horizontal unless `vertical`. Window heads and feet draw
## their own; a window adds one only under a group heading or between two panes.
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

## A list's head (guide 9.2): one TINY `text_dim` cell per column, {title, width (0 = expands), align, sort_key}; a
## column with a sort_key is pressable and its press emits ListRow.Head.sort(sort_key). Rows made by ListRow.new() with
## the same `columns` line up under it.
static func list_head(columns: Array[Dictionary]) -> HBoxContainer:
	return ListRow.Head.new(columns)

## A group heading inside a window (guide 2.4): TINY capitals in `text_dim`, letter-spaced 1 px, with a rule under it;
## added to `column` when one is given. Returns the heading (its label and its rule in one box).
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

## Key and value rows (guide 10.1): `pairs` is [key, value] or [key, value, token]; keys `text_dim` left, values in one
## aligned column GAP_GROUP to the right of the longest key, the value in `token` (default `text`).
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

## A headline figure (guide 10.3): `figure` at TITLE bold over its `name` at TINY `text_dim`, 64 wide, centred.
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

## Marks `control` as waiting for MUME (guide 6.1) while `on`: its words dim, a 2 px `partial` line runs along its
## bottom, a button is not pressable; cleared by pending(control, false) or after PENDING_SECONDS.
static func pending(control: Control, on: bool) -> void:
	if control == null or not is_instance_valid(control):
		return
	var line: ColorRect = control.get_node_or_null(^"PendingLine") as ColorRect
	var timer: Timer = control.get_node_or_null(^"PendingTimer") as Timer
	if not on:
		if not control.has_meta(PENDING):
			return
		control.remove_meta(PENDING)
		control.modulate = Color.WHITE
		if control is BaseButton:
			(control as BaseButton).disabled = bool(control.get_meta(&"hud_pending_was_disabled", false))
			control.remove_meta(&"hud_pending_was_disabled")
		if line != null:
			line.queue_free()
		if timer != null:
			timer.stop()
		return
	if not control.has_meta(PENDING) and control is BaseButton:
		control.set_meta(&"hud_pending_was_disabled", (control as BaseButton).disabled)
		(control as BaseButton).disabled = true
	control.set_meta(PENDING, true)
	control.modulate = Color(1.0, 1.0, 1.0, 0.7)
	if line == null:
		line = ColorRect.new()
		line.name = "PendingLine"
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.color = ink(control, &"partial")
		line.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		line.offset_top = -2.0
		control.add_child(line, false, Node.INTERNAL_MODE_BACK)
	# The give-up clock is the control's own child, so it goes with the control (no callback outlives it); a new
	# pending() starts it again.
	if timer == null:
		timer = Timer.new()
		timer.name = "PendingTimer"
		timer.one_shot = true
		timer.timeout.connect(HudStyle.pending.bind(control, false))
		control.add_child(timer, false, Node.INTERNAL_MODE_BACK)
	timer.wait_time = PENDING_SECONDS
	timer.autostart = true
	if timer.is_inside_tree():
		timer.start()

## The alphas of a picked row's ground (`accent`) and of a row's flash (`partial`) under ground() (FIX.453).
const PICKED_ALPHA: float = 0.30
const FLASH_ALPHA: float = 0.45

## The palette's `token` as `control` sees it, at `alpha`: a ground derived from a state's colour (a picked row is
## `accent` at PICKED_ALPHA, a flash `partial` at FLASH_ALPHA), so it follows a palette change with no token of its own.
static func ground(control: Control, token: StringName, alpha: float) -> Color:
	return Color(ink(control, token), alpha)

## The palette's live `token` as BBCode's #rrggbb, for text whose colour is written into its markup (the Log's
## client lines and timestamps, FIX.453): a palette change recolours the lines written after it.
static func markup_colour(token: StringName) -> String:
	return "#" + ink(null, token).to_html(false)

## Draws `control`'s words bold (a call's banner; FEAT.235): on the shipped fixed-width face its Bold cut (FEAT.238),
## on any other face that face emboldened.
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

## Nothing drawn over the world takes the keyboard: keys belong to the hotkeys and to the one
## command line. A focused button would turn Enter into a click and a focused tab strip would
## take the arrows.
static func keep_keys_away(control: Control) -> void:
	control.focus_mode = Control.FOCUS_NONE

# -- The soft look of the bottom bars (TODO 11.7, second pass) ---------------------------------
#
# The user, 2026-09-30: "The UI is a bit bulky, edgy." Thin, soft, semi-transparent and rounded: no
# border, no separator line, a ground the world shows through.

const ROUND: int = 9

## A rounded ground with no edge, `radius` in pixels, and small margins either side. `ground` is a palette token
## (followed: TokenBox) or a Color the caller worked out; `alpha` at or above 0 replaces the ground's alpha.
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

## A small rounded button that takes the mouse, never the keyboard: no edge, a faint ground that
## lightens under the pointer.
static func soft_button(button: Button, text: String, size: int = SMALL_SIZE, radius: int = ROUND) -> void:
	button.text = text
	button.add_theme_font_size_override("font_size", size)
	# The colours and the grounds are the palette's HudButton variation (UiTheme.write()), so that they
	# follow a palette change; only a radius other than ROUND takes grounds of its own, copied from it, and their
	# colours copied again at every change of its theme (_follow_variation()).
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
	keep_keys_away(button)

## A button's grounds, by state.
const BUTTON_STATES: Array[StringName] = [&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled"]
## A ground's meta: the HudButton state it was copied from (soft_button()), so its colours follow that state's.
const FROM_VARIATION: StringName = &"hud_from_variation"

## Copies the HudButton variation's colours, as the project theme holds them now, into `button`'s grounds that were
## copied from it (FROM_VARIATION); a colour already right is not written again.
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

## A button that reads as a button (HUD v1 round 3; the user, 2026-10-10: "Inventory etc. should be buttons, not
## text"): a dense charcoal ground with an aged-metal edge, as the skill cells have (ActionButtons.cell_style()), the
## edge lit under the pointer. Its colours are the palette's tokens as `button` sees them now: call it again on
## NOTIFICATION_THEME_CHANGED to follow a palette change.
static func framed_button(button: Button, text: String, size: int = SMALL_SIZE) -> void:
	soft_button(button, text, size)
	frame_grounds(button)

## framed_button()'s grounds alone, for a palette change.
static func frame_grounds(button: Button) -> void:
	var ground := StyleBoxFlat.new()
	ground.bg_color = ink(button, &"surface_dense")
	ground.border_color = ink(button, &"outline")
	ground.set_border_width_all(1)
	ground.set_corner_radius_all(3)
	# A picture button (SystemButtons, round 4) keeps its picture large in a small square.
	var side: float = 3.0 if button.icon != null else 7.0
	ground.content_margin_left = side
	ground.content_margin_right = side
	ground.content_margin_top = 2.0
	ground.content_margin_bottom = 2.0
	ground.anti_aliasing = true
	var hover: StyleBoxFlat = ground.duplicate()
	hover.border_color = ink(button, &"focus")
	var pressed: StyleBoxFlat = hover.duplicate()
	pressed.bg_color = ink(button, &"button_pressed")
	var disabled: StyleBoxFlat = ground.duplicate()
	disabled.border_color = Color(ground.border_color, 0.35)
	for pair: Array in [["normal", ground], ["hover", hover], ["pressed", pressed], ["hover_pressed", pressed], ["disabled", disabled]]:
		button.add_theme_stylebox_override(pair[0], pair[1])

## How long a first click waits for a second before it counts as one.
const DOUBLE_CLICK_SECONDS: float = 0.3

## One left click on a button does `single`, two do `twice` (the user, 2026-10-01: "one click swaps ... a
## double click opens the full menu"). The single click waits out the double-click window before it
## acts, rather than acting at once and being undone: what it does is a command to MUME, and sending one
## to take it back would flicker there. A right click does `twice` at once, as a menu's usual way in.
static func one_or_two_clicks(button: Button, single: Callable, twice: Callable) -> void:
	button.button_mask = MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT
	button.gui_input.connect(func(event: InputEvent) -> void:
		var press := event as InputEventMouseButton
		if press == null or not press.pressed or button.disabled:
			return
		var serial: int = int(button.get_meta(&"click_serial", 0)) + 1
		button.set_meta(&"click_serial", serial)
		# A button marked `one_click_menu` (HUD v1's settings row: "clickable and selectable") opens its menu at once.
		if bool(button.get_meta(&"one_click_menu", false)) and press.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			twice.call()
			return
		if press.button_index == MOUSE_BUTTON_RIGHT or (press.button_index == MOUSE_BUTTON_LEFT and press.double_click):
			twice.call()
		elif press.button_index == MOUSE_BUTTON_LEFT and button.is_inside_tree():
			Later.after(button, DOUBLE_CLICK_SECONDS, func() -> void:
				if int(button.get_meta(&"click_serial", 0)) == serial:
					single.call()))

## The ground `button` draws in `state`, as the theme gives it once the button is in the tree. A button not in the
## tree yet is not told the project theme's variations: its own get_theme_stylebox() answers with the default theme's
## (4 px margins), and a copy made from that grew HudButton's pills from 18 to 24 px (HUD v1 slice 1). Read the
## project theme's variation here instead.
static func theme_box(button: Button, state: StringName) -> StyleBox:
	if not button.is_inside_tree() and not button.has_theme_stylebox_override(state):
		var theme: Theme = ThemeDB.get_project_theme()
		var variation: StringName = button.theme_type_variation
		if theme != null and variation != &"" and theme.has_stylebox(state, variation):
			return theme.get_stylebox(state, variation)
	return button.get_theme_stylebox(state)

## A button that is only its text until the pointer is over it (the mode letters, the stats block). Its words carry a
## soft shadow rather than an outline: the 3 px outline they had read as a strange outlined font at the lower right
## (the user's screenshot, 2026-10-10), where the ground is now almost transparent (HudFade.CORNER_ALPHA).
static func bare_button(button: Button, text: String, size: int = SMALL_SIZE) -> void:
	soft_button(button, text, size, 6)
	var empty := StyleBoxEmpty.new()
	button.add_theme_stylebox_override("normal", empty)
	button.add_theme_stylebox_override("disabled", empty)
	(button.get_theme_stylebox("hover") as StyleBoxFlat).set_content_margin_all(0.0)
	(button.get_theme_stylebox("pressed") as StyleBoxFlat).set_content_margin_all(0.0)
	button.add_theme_constant_override("outline_size", 1)
	button.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.35))

## The shadow under text drawn over the world with little or no ground under it (the room's flow, the log, the lower
## right): one pixel down and right, dark and soft, so a bright scene does not swallow it and the letters keep their
## own shape (no outline).
const SHADOW := Color(0.0, 0.0, 0.0, 0.75)

static func shadowed(control: Control) -> void:
	control.add_theme_color_override("font_shadow_color", SHADOW)
	control.add_theme_constant_override("shadow_offset_x", 1)
	control.add_theme_constant_override("shadow_offset_y", 1)

# -- The status line (docs/current/hud-and-input.md, "Lower right: effects, modes and figures") ----------------------------------------------
#
# One line across the very bottom of the screen: words with their state, parted by a thin "·", no
# frames, no pills. Every cell is as wide as its longest text, so that a state that changes moves
# nothing beside it.

## What a cell of the status line leaves either side of its words, for the ground under the pointer.
const STATUS_PAD: float = 3.0

## A cell of the status line: a bare button at the small size, its words at its left, as tall as the
## line it stands in (HIT, FIX.452) and never narrower than HIT.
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

## The outline round text read at a glance over the world (the status line, the hero's name): thick and dark, so
## that it reads over a bright daylight scene (the user, 2026-11-12, FIX.453: "Yes, make them stand out").
const GLANCE_OUTLINE: int = 4

## Gives `control`'s words the glance outline (GLANCE_OUTLINE in the palette's `glance_outline`).
static func glance(control: Control) -> void:
	control.add_theme_color_override("font_outline_color", ink(control, &"glance_outline"))
	control.add_theme_constant_override("outline_size", GLANCE_OUTLINE)

## The ground of a HUD block that stands in a screen corner: the palette's `surface_corner` at `alpha`, darkest in
## `corner` (each axis 0 or 1, as HudFade's anchor) and gradually lighter away from it, held for `hold` of the way across
## (x) and down (y), easing out across and keeping `reach_down` of its strength at the far side down; `pad` is the tail
## past the block it eases out in, and `bleed` runs it on to the screen's edges toward its corner (HudFade.ground_rect()).
## Every corner block stands on one (HudCorners; the user, 2026-11-12: "Gradually more dark and place most important
## things closer to the corners").
static func corner_ground(control: Control, corner: Vector2, reach_down: float = 0.65, alpha: float = HudFade.CORNER_GROUND_ALPHA,
		hold: Vector2 = Vector2(0.55, 0.55), pad: Vector2 = Vector2.ZERO, bleed: bool = true) -> HudFade:
	var box := HudFade.make(ink(control, &"surface_corner"), alpha, corner, hold, 0.0)
	box.reach = Vector2(0.0, reach_down)
	box.pad = pad
	box.bleed = bleed
	return box

## No ground, only `margin` round the content: a block that stands on the HUD's corner grounds (HudCorners).
static func margins(margin: float) -> StyleBoxEmpty:
	var box := StyleBoxEmpty.new()
	box.set_content_margin_all(margin)
	return box

## The thin "·" between two cells of the status line; it takes no pointer.
static func status_dot() -> Label:
	var dot := label("·", SMALL_SIZE, &"text_dim")
	# The dim words at 0.45, as the dot always was: self_modulate fades only the dot's own drawing.
	dot.self_modulate = fade(0.45)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	dot.size_flags_vertical = Control.SIZE_FILL
	return dot

## Gives a status cell the width of the longest of `texts`, measured with the cell's own font, so that it
## keeps its place whichever of them it shows; returns that width.
static func status_width(button: Button, texts: PackedStringArray) -> float:
	var font: Font = button.get_theme_font("font")
	var size: int = button.get_theme_font_size("font_size")
	var widest: float = 0.0
	for text: String in texts:
		widest = maxf(widest, font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
	var width: float = maxf(ceilf(widest) + STATUS_PAD * 2.0, HIT)
	button.custom_minimum_size.x = width
	return width

## A window's width for `room` (WindowPlace.room(), FIX.739): its `preferred` width where the room allows it, else the
## room, never below `least` (a window narrower than its least runs off the screen's edge rather than over the room
## panel, as WindowPlace.window_rect() rules).
static func fitted_width(preferred: float, room: float, least: float) -> float:
	return clampf(room, least, preferred)
