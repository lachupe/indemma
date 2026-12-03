class_name HudPalette
extends RefCounted

# The HUD's one palette service (docs/specs/hud-v1.md §3, "Central palette settings"): it owns the semantic colour
# tokens every HUD component and the minimap ask for (HudPalettePresets.TOKENS), the preset they start from, the
# user's overrides of single tokens and the reset, and it says when they changed.
#
# How a component follows it:
#   - a Label or a Button takes a theme type variation (HudStyle.text(), HudStyle.tint(); "HudText", "HudDim",
#     "HudButton", ...). The variations live in the project theme (project.godot gui/theme/custom,
#     assets/ui/hud_theme.tres), which apply() rewrites in place, so a control anywhere -- under any CanvasLayer, in
#     a popup, in a test scene without a Hud -- resolves them with no wiring of its own;
#   - a control that draws itself reads HudStyle.ink(self, token) (every token is a theme colour of type
#     TOKEN_TYPE) in _draw() and redraws on NOTIFICATION_THEME_CHANGED; one that keeps colours of its own, or is no
#     Control, reads colour() and connects to `changed` (the minimap drops its cached tiles there, both sizes, since
#     the corner and the large map are one Minimap).
# apply() ends with NOTIFICATION_THEME_CHANGED sent down the whole tree, because Godot's own notice of a changed
# theme stops at CanvasLayers.
#
# Hud owns the one instance (Hud.palette); features reach it through Contexts.ui.palette. Kept in the user settings
# with the client's other look settings (the HUD's section of the settings store, Hud.settings(): "palette": to_settings()): the preset's
# name and the overridden tokens as html strings. The palette changes nothing of a profile or of what commands do.

signal changed

## The theme type variations apply() writes, each a base type and its colours by token. A Label variation sets
## font_color; HudButton also its hover/pressed colours and its ground's style boxes.
const LABEL_VARIATIONS: Dictionary[StringName, StringName] = {
	&"HudText": &"text",
	&"HudDim": &"text_dim",
	&"HudTitle": &"title",
	&"HudAccent": &"accent",
	&"HudWarning": &"warning",
	&"HudDanger": &"danger",
	&"HudGood": &"good",
	&"HudPartial": &"partial",
	&"HudOff": &"off",
	&"HudUnknown": &"unknown",
}
const BUTTON_VARIATION: StringName = &"HudButton"
## A window's primary button: the themed Button with the `focus` edge at rest (HudStyle.window_button(), FEAT.239).
const PRIMARY_VARIATION: StringName = &"WindowPrimary"
## A window's destructive button (Quit, Delete, Reset): the themed Button with `danger` words (FEAT.239).
const DANGER_VARIATION: StringName = &"WindowDanger"
## The theme type every token is written under as a colour, so that a control reads any token with
## get_theme_color(token, TOKEN_TYPE) (HudStyle.ink()).
const TOKEN_TYPE: StringName = &"HudPalette"

var preset: StringName = HudPalettePresets.DEFAULT
## Token -> Color, the user's own choices over the preset.
var overrides: Dictionary[StringName, Color] = {}
## The live values: the preset's with the overrides over them.
var _tokens: Dictionary[StringName, Color] = {}

func _init() -> void:
	_rebuild()

## The colour of `token` now. An unknown token is magenta and warned about, so that a typo shows at once.
func colour(token: StringName) -> Color:
	if _tokens.has(token):
		return _tokens[token]
	push_warning("HudPalette: no token %s" % token)
	return Color.MAGENTA

## `token`'s colour with its alpha multiplied by `alpha`.
func faded(token: StringName, alpha: float) -> Color:
	var c: Color = colour(token)
	return Color(c, c.a * alpha)

func tokens() -> Dictionary[StringName, Color]:
	return _tokens.duplicate()

## Every preset's name, the default first.
static func presets() -> Array[StringName]:
	var names: Array[StringName] = []
	names.assign(HudPalettePresets.PRESETS.keys())
	return names

## A preset's value for `token`, falling back to the default preset's.
static func preset_colour(which: StringName, token: StringName) -> Color:
	var values: Dictionary = HudPalettePresets.PRESETS.get(which, HudPalettePresets.PRESETS[HudPalettePresets.DEFAULT])
	if values.has(token):
		return values[token]
	return HudPalettePresets.PRESETS[HudPalettePresets.DEFAULT][token]

## Switches to a preset, keeping the overrides; false for an unknown name.
func set_preset(which: StringName) -> bool:
	if not HudPalettePresets.PRESETS.has(which):
		return false
	preset = which
	_rebuild()
	return true

## Overrides one token; false for an unknown token.
func set_token(token: StringName, value: Color) -> bool:
	if not HudPalettePresets.TOKENS.has(token):
		return false
	overrides[token] = value
	_rebuild()
	return true

## Takes one override back.
func clear_token(token: StringName) -> void:
	if overrides.erase(token):
		_rebuild()

## Back to the default preset with no overrides.
func reset() -> void:
	preset = HudPalettePresets.DEFAULT
	overrides.clear()
	_rebuild()

## What the user settings keep: the preset and the overrides as html strings.
func to_settings() -> Dictionary:
	var kept: Dictionary = {}
	for token: StringName in overrides:
		kept[String(token)] = overrides[token].to_html(true)
	return {"preset": String(preset), "overrides": kept}

## Takes back what to_settings() wrote; anything unknown or unreadable is left out.
func from_settings(settings: Variant) -> void:
	overrides.clear()
	preset = HudPalettePresets.DEFAULT
	if settings is Dictionary:
		var which := StringName(str((settings as Dictionary).get("preset", "")))
		if HudPalettePresets.PRESETS.has(which):
			preset = which
		var kept: Variant = (settings as Dictionary).get("overrides", {})
		if kept is Dictionary:
			for key: Variant in kept:
				var token := StringName(str(key))
				var html: String = str((kept as Dictionary)[key])
				if HudPalettePresets.TOKENS.has(token) and Color.html_is_valid(html):
					overrides[token] = Color.html(html)
	_rebuild()

func _rebuild() -> void:
	_tokens.clear()
	for token: StringName in HudPalettePresets.TOKENS:
		_tokens[token] = overrides[token] if overrides.has(token) else preset_colour(preset, token)
	changed.emit()

## Writes the variations into `theme` (the project theme unless one is given), as one change: the theme's `changed`
## is held while its fifty-odd colours and boxes are written and given once at the end. Each write used to be a change
## of its own, and every control in the window answers a change of the project theme: the start's first apply took 26 s
## of the 30 the user waited on the boot splash (2026-10-10, "Starting screen took like half a minute without any
## progress"; measured headless, Hud.restore_settings()'s from_settings()).
func write_theme(theme: Theme) -> void:
	if theme == null:
		return
	var held: bool = theme.is_blocking_signals()
	theme.set_block_signals(true)
	_write_theme(theme)
	theme.set_block_signals(held)
	if not held:
		theme.emit_changed()

func _write_theme(theme: Theme) -> void:
	for token: StringName in _tokens:
		theme.set_color(token, TOKEN_TYPE, _tokens[token])
	for variation: StringName in LABEL_VARIATIONS:
		theme.set_type_variation(variation, &"Label")
		theme.set_color(&"font_color", variation, colour(LABEL_VARIATIONS[variation]))
		theme.set_color(&"font_outline_color", variation, colour(&"shadow"))
	theme.set_type_variation(BUTTON_VARIATION, &"Button")
	theme.set_color(&"font_color", BUTTON_VARIATION, colour(&"text"))
	theme.set_color(&"font_disabled_color", BUTTON_VARIATION, colour(&"text_dim"))
	for state: StringName in [&"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color", &"font_focus_color"]:
		theme.set_color(state, BUTTON_VARIATION, colour(&"focus"))
	# hover_pressed too: without it Godot takes the default theme's, 4 px margins, and a pressed button under the pointer
	# grew from 18 to 24 px (keeper_card's Rent).
	for pair: Array in [[&"normal", &"button"], [&"hover", &"button_hover"], [&"pressed", &"button_pressed"],
			[&"hover_pressed", &"button_pressed"], [&"disabled", &"button"]]:
		var box := theme.get_stylebox(pair[0], BUTTON_VARIATION) as StyleBoxFlat \
			if theme.has_stylebox(pair[0], BUTTON_VARIATION) else null
		if box == null:
			box = HudStyle.soft_panel(Color.BLACK, HudStyle.ROUND, 7.0, 1.0)
			theme.set_stylebox(pair[0], BUTTON_VARIATION, box)
		box.bg_color = colour(pair[1])
		# The one highlight (guide 5.1): a 1 px `focus` edge under the pointer and while pressed, none at rest.
		var lit: bool = pair[0] in [&"hover", &"pressed", &"hover_pressed"]
		box.border_color = colour(&"focus")
		box.set_border_width_all(1 if lit else 0)
	theme.set_color(&"font_pressed_color", BUTTON_VARIATION, colour(&"title"))
	theme.set_color(&"font_hover_pressed_color", BUTTON_VARIATION, colour(&"title"))
	if not theme.has_stylebox(&"focus", BUTTON_VARIATION):
		theme.set_stylebox(&"focus", BUTTON_VARIATION, StyleBoxEmpty.new())
	# Every plain tooltip: small words on the dense ground, not Godot's large default (the room details window's
	# help reads like a help page, HudStyle.help_card()).
	theme.set_font_size(&"font_size", &"TooltipLabel", HudStyle.SMALL_SIZE)
	theme.set_color(&"font_color", &"TooltipLabel", colour(&"text"))
	var tip := theme.get_stylebox(&"panel", &"TooltipPanel") as StyleBoxFlat \
		if theme.has_stylebox(&"panel", &"TooltipPanel") else null
	# The one tooltip look (guide 7.1): `surface_window` ground, 1 px `outline`, radius 4, padding 8 x 4.
	if tip == null:
		tip = HudStyle.panel(Color.BLACK, 4.0, true)
		theme.set_stylebox(&"panel", &"TooltipPanel", tip)
	tip.content_margin_left = 8.0
	tip.content_margin_right = 8.0
	tip.content_margin_top = 4.0
	tip.content_margin_bottom = 4.0
	tip.bg_color = colour(&"surface_window")
	tip.border_color = colour(&"outline")
	_write_base_controls(theme)

## The control types every window is made of, so that no Godot default grey shows (FEAT.233,
## docs/current/ui-style.md): buttons, fields, tabs, lists, check boxes, drop-downs, menus, separators, scroll bars and
## embedded dialogs, in palette tokens at SMALL_SIZE. A chosen tab and a pressed toggle are told apart by an `accent`
## edge and `title` words, not by their ground alone. Boxes are made once and changed in place at each write.
const CONTROL_TYPES: Array[StringName] = [&"Button", &"MenuButton", &"OptionButton", &"CheckBox", &"CheckButton",
	&"LineEdit", &"TabBar", &"TabContainer", &"Tree", &"ItemList", &"PopupMenu"]

func _write_base_controls(theme: Theme) -> void:
	for type: StringName in CONTROL_TYPES:
		theme.set_font_size(&"font_size", type, HudStyle.SMALL_SIZE)
	theme.set_font_size(&"title_button_font_size", &"Tree", HudStyle.SMALL_SIZE)
	theme.set_font_size(&"font_separator_size", &"PopupMenu", HudStyle.TINY_SIZE)
	var text: Color = colour(&"text")
	var dim: Color = colour(&"text_dim")
	var title: Color = colour(&"title")
	var focus: Color = colour(&"focus")
	var accent: Color = colour(&"accent")
	var outline: Color = colour(&"outline")
	var window: Color = colour(&"surface_window")
	# Buttons, one state table for every kind (docs/current/ui-style.md 5.1; ADR 0227, F3): rest a plain ground; hover
	# the brass highlight, `button_hover` ground + 1 px `focus` edge + `focus` words; pressed and on (a toggle, a tab) the
	# pressed ground with an `accent` edge and `title` words, the edge `focus` again under the pointer.
	for type: StringName in [&"Button", &"MenuButton", &"OptionButton"]:
		_box(theme, &"normal", type, colour(&"button"), Color.TRANSPARENT, 0, 4, 8.0, 3.0)
		_box(theme, &"hover", type, colour(&"button_hover"), focus, 1, 4, 8.0, 3.0)
		_box(theme, &"pressed", type, colour(&"button_pressed"), accent, 1, 4, 8.0, 3.0)
		_box(theme, &"hover_pressed", type, colour(&"button_pressed"), focus, 1, 4, 8.0, 3.0)
		_box(theme, &"disabled", type, Color(colour(&"button"), colour(&"button").a * 0.5), Color.TRANSPARENT, 0, 4, 8.0, 3.0)
		_box(theme, &"focus", type, Color.TRANSPARENT, focus, 1, 4, 0.0, 0.0)
	for type: StringName in [&"Button", &"MenuButton", &"OptionButton", &"CheckBox", &"CheckButton"]:
		theme.set_color(&"font_color", type, text)
		theme.set_color(&"font_hover_color", type, focus)
		theme.set_color(&"font_focus_color", type, text)
		theme.set_color(&"font_pressed_color", type, title)
		theme.set_color(&"font_hover_pressed_color", type, title)
		theme.set_color(&"font_disabled_color", type, Color(dim, dim.a * 0.7))
	# A window's primary button stands out by its `focus` edge, a destructive one by `danger` words (FEAT.239,
	# docs/current/ui-style.md, its button order); both are plain Buttons otherwise.
	theme.set_type_variation(PRIMARY_VARIATION, &"Button")
	_box(theme, &"normal", PRIMARY_VARIATION, colour(&"button"), focus, 1, 4, 8.0, 3.0)
	# Its hover brightens the standing edge to `title`, so the highlight still shows on it (guide 5.1).
	_box(theme, &"hover", PRIMARY_VARIATION, colour(&"button_hover"), title, 1, 4, 8.0, 3.0)
	# The default mark (ADR 0227, amended by the user 2026-12-03): a disabled default keeps its edge at half strength,
	# so the dialog's default still reads while it waits for its input.
	_box(theme, &"disabled", PRIMARY_VARIATION, Color(colour(&"button"), colour(&"button").a * 0.5), Color(focus, focus.a * 0.5), 1, 4, 8.0, 3.0)
	theme.set_type_variation(DANGER_VARIATION, &"Button")
	var danger: Color = colour(&"danger")
	for state: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color", &"font_focus_color"]:
		theme.set_color(state, DANGER_VARIATION, danger)
	theme.set_stylebox(&"normal_mirrored", &"OptionButton", theme.get_stylebox(&"normal", &"OptionButton"))
	theme.set_stylebox(&"hover_mirrored", &"OptionButton", theme.get_stylebox(&"hover", &"OptionButton"))
	theme.set_stylebox(&"pressed_mirrored", &"OptionButton", theme.get_stylebox(&"pressed", &"OptionButton"))
	theme.set_stylebox(&"disabled_mirrored", &"OptionButton", theme.get_stylebox(&"disabled", &"OptionButton"))
	# Check boxes: no ground, the mark on in `good`, off in the dim words' colour.
	for type: StringName in [&"CheckBox", &"CheckButton"]:
		for item: StringName in [&"normal", &"pressed", &"hover", &"hover_pressed", &"disabled"]:
			_box(theme, item, type, Color.TRANSPARENT, Color.TRANSPARENT, 0, 4, 4.0, 2.0)
		_box(theme, &"focus", type, Color.TRANSPARENT, focus, 1, 4, 0.0, 0.0)
	# The off mark is an outline (FEAT.367): Godot's own is a dark filled square, unseen on the window's dark ground, so
	# an unticked row read as plain words. White, so that checkbox_unchecked_color (dim) tints it.
	var unticked: ImageTexture = unticked_mark()
	for item: StringName in [&"unchecked", &"unchecked_disabled"]:
		theme.set_icon(item, &"CheckBox", unticked)
	theme.set_color(&"checkbox_checked_color", &"CheckBox", colour(&"good"))
	theme.set_color(&"checkbox_unchecked_color", &"CheckBox", dim)
	theme.set_color(&"button_checked_color", &"CheckButton", colour(&"good"))
	theme.set_color(&"button_unchecked_color", &"CheckButton", dim)
	# Fields: a sunk ground with an edge, the focus edge over it.
	_box(theme, &"normal", &"LineEdit", colour(&"button_pressed"), outline, 1, 4, 6.0, 3.0)
	_box(theme, &"read_only", &"LineEdit", Color.TRANSPARENT, outline, 1, 4, 6.0, 3.0)
	_box(theme, &"focus", &"LineEdit", Color.TRANSPARENT, focus, 1, 4, 0.0, 0.0)
	theme.set_color(&"font_color", &"LineEdit", text)
	theme.set_color(&"font_selected_color", &"LineEdit", title)
	theme.set_color(&"font_uneditable_color", &"LineEdit", dim)
	theme.set_color(&"font_placeholder_color", &"LineEdit", Color(dim, dim.a * 0.8))
	theme.set_color(&"caret_color", &"LineEdit", focus)
	theme.set_color(&"selection_color", &"LineEdit", Color(accent, 0.4))
	theme.set_color(&"clear_button_color", &"LineEdit", dim)
	theme.set_color(&"clear_button_color_pressed", &"LineEdit", focus)
	for side: String in ["up", "down"]:
		_box(theme, StringName(side + "_background"), &"SpinBox", colour(&"button"), Color.TRANSPARENT, 0, 2, 2.0, 0.0)
		_box(theme, StringName(side + "_background_hovered"), &"SpinBox", colour(&"button_hover"), Color.TRANSPARENT, 0, 2, 2.0, 0.0)
		_box(theme, StringName(side + "_background_pressed"), &"SpinBox", colour(&"button_pressed"), accent, 1, 2, 2.0, 0.0)
		_box(theme, StringName(side + "_background_disabled"), &"SpinBox", Color.TRANSPARENT, Color.TRANSPARENT, 0, 2, 2.0, 0.0)
		theme.set_color(StringName(side + "_icon_modulate"), &"SpinBox", text)
		theme.set_color(StringName(side + "_hover_icon_modulate"), &"SpinBox", focus)
		theme.set_color(StringName(side + "_pressed_icon_modulate"), &"SpinBox", title)
		theme.set_color(StringName(side + "_disabled_icon_modulate"), &"SpinBox", Color(dim, 0.5))
	theme.set_stylebox(&"field_and_buttons_separator", &"SpinBox", StyleBoxEmpty.new())
	theme.set_stylebox(&"up_down_buttons_separator", &"SpinBox", StyleBoxEmpty.new())
	# Tabs: the chosen one stands on the window's ground with an accent edge on top and title words; the rest are
	# bare dim words that brighten under the pointer.
	for type: StringName in [&"TabBar", &"TabContainer"]:
		var chosen: StyleBoxFlat = _box(theme, &"tab_selected", type, window, accent, 0, 4, 10.0, 4.0)
		chosen.border_width_top = 2
		chosen.corner_radius_bottom_left = 0
		chosen.corner_radius_bottom_right = 0
		_box(theme, &"tab_unselected", type, Color.TRANSPARENT, Color.TRANSPARENT, 0, 4, 10.0, 4.0)
		_box(theme, &"tab_hovered", type, colour(&"surface_soft"), Color.TRANSPARENT, 0, 4, 10.0, 4.0)
		_box(theme, &"tab_disabled", type, Color.TRANSPARENT, Color.TRANSPARENT, 0, 4, 10.0, 4.0)
		_box(theme, &"tab_focus", type, Color.TRANSPARENT, focus, 1, 4, 0.0, 0.0)
		theme.set_color(&"font_selected_color", type, title)
		theme.set_color(&"font_hovered_color", type, text)
		theme.set_color(&"font_unselected_color", type, dim)
		theme.set_color(&"font_disabled_color", type, Color(dim, dim.a * 0.5))
		theme.set_color(&"drop_mark_color", type, focus)
	theme.set_stylebox(&"panel", &"TabContainer", StyleBoxEmpty.new())
	theme.set_stylebox(&"tabbar_background", &"TabContainer", StyleBoxEmpty.new())
	# Lists: no ground of their own (they stand on the window's); a chosen row in accent with title words.
	for type: StringName in [&"Tree", &"ItemList"]:
		theme.set_stylebox(&"panel", type, StyleBoxEmpty.new())
		theme.set_stylebox(&"focus", type, StyleBoxEmpty.new())
		# The rows of a Tree or an ItemList look as ListRow's (guide 9.3, F5): `row_hover` under the pointer, `row_picked`
		# with a 2 px `accent` bar at the left when chosen.
		for item: StringName in [&"selected", &"selected_focus", &"hovered_selected", &"hovered_selected_focus"]:
			var picked: StyleBoxFlat = _box(theme, item, type, colour(&"row_picked"), accent, 0, 2, 0.0, 0.0)
			picked.border_width_left = 2
		_box(theme, &"hovered", type, colour(&"row_hover"), Color.TRANSPARENT, 0, 2, 0.0, 0.0)
		_box(theme, &"cursor", type, Color.TRANSPARENT, focus, 1, 2, 0.0, 0.0)
		_box(theme, &"cursor_unfocused", type, Color.TRANSPARENT, outline, 1, 2, 0.0, 0.0)
		theme.set_color(&"font_color", type, text)
		theme.set_color(&"font_selected_color", type, title)
		theme.set_color(&"font_hovered_color", type, text)
		theme.set_color(&"font_hovered_selected_color", type, title)
		theme.set_color(&"guide_color", type, Color(outline, outline.a * 0.5))
	_box(theme, &"hovered_dimmed", &"Tree", colour(&"surface_soft"), Color.TRANSPARENT, 0, 2, 0.0, 0.0)
	theme.set_color(&"font_disabled_color", &"Tree", Color(dim, dim.a * 0.7))
	theme.set_color(&"font_hovered_dimmed_color", &"Tree", text)
	theme.set_color(&"title_button_color", &"Tree", dim)
	theme.set_color(&"relationship_line_color", &"Tree", outline)
	for pair: Array in [[&"title_button_normal", &"button"], [&"title_button_hover", &"button_hover"],
			[&"title_button_pressed", &"button_pressed"], [&"button_hover", &"button_hover"], [&"button_pressed", &"button_pressed"],
			[&"custom_button", &"button"], [&"custom_button_hover", &"button_hover"], [&"custom_button_pressed", &"button_pressed"]]:
		_box(theme, pair[0], &"Tree", colour(pair[1]), Color.TRANSPARENT, 0, 2, 4.0, 1.0)
	# Menus: the window's ground with an edge.
	_box(theme, &"panel", &"PopupMenu", window, outline, 1, 4, 4.0, 4.0)
	_box(theme, &"hover", &"PopupMenu", colour(&"button_hover"), Color.TRANSPARENT, 0, 2, 0.0, 0.0)
	theme.set_color(&"font_color", &"PopupMenu", text)
	theme.set_color(&"font_hover_color", &"PopupMenu", title)
	theme.set_color(&"font_accelerator_color", &"PopupMenu", dim)
	theme.set_color(&"font_disabled_color", &"PopupMenu", Color(dim, dim.a * 0.6))
	theme.set_color(&"font_separator_color", &"PopupMenu", dim)
	# Separators and scroll bars: aged metal, thin.
	for item: StringName in [&"separator", &"labeled_separator_left", &"labeled_separator_right"]:
		_line(theme, item, &"PopupMenu", outline, false)
	_line(theme, &"separator", &"HSeparator", outline, false)
	_line(theme, &"separator", &"VSeparator", outline, true)
	for type: StringName in [&"HScrollBar", &"VScrollBar"]:
		_box(theme, &"scroll", type, colour(&"bar_back"), Color.TRANSPARENT, 0, 3, 3.0, 3.0)
		_box(theme, &"scroll_focus", type, colour(&"bar_back"), Color.TRANSPARENT, 0, 3, 3.0, 3.0)
		_box(theme, &"grabber", type, outline, Color.TRANSPARENT, 0, 3, 3.0, 3.0)
		_box(theme, &"grabber_highlight", type, accent, Color.TRANSPARENT, 0, 3, 3.0, 3.0)
		_box(theme, &"grabber_pressed", type, focus, Color.TRANSPARENT, 0, 3, 3.0, 3.0)
	# Embedded dialogs (Godot's own Window popups): the window ground and edge round Godot's title bar.
	for item: StringName in [&"embedded_border", &"embedded_unfocused_border"]:
		var border := theme.get_stylebox(item, &"Window") as StyleBoxFlat if theme.has_stylebox(item, &"Window") else null
		if border == null:
			border = ThemeDB.get_default_theme().get_stylebox(item, &"Window").duplicate() as StyleBoxFlat
			if border == null:
				continue
			theme.set_stylebox(item, &"Window", border)
		border.bg_color = window
		border.border_color = outline
	theme.set_color(&"title_color", &"Window", title)
	_box(theme, &"panel", &"AcceptDialog", window, Color.TRANSPARENT, 0, 0, 8.0, 8.0)

## The flat box `item` of `type` in `theme`, made the first time and changed in place after: `ground`, a `border`
## px edge of `edge`, corners of `radius`, `side` and `upright` content margins.
## The check box's off mark: a rounded outline square, white (the theme's colour tints it), as large as Godot's own.
static func unticked_mark() -> ImageTexture:
	const SIDE: int = 16
	var image := Image.create_empty(SIDE, SIDE, false, Image.FORMAT_RGBA8)
	for y: int in range(1, SIDE - 1):
		for x: int in range(1, SIDE - 1):
			if x in [1, SIDE - 2] or y in [1, SIDE - 2]:
				# The corners half seen: a softly rounded square.
				image.set_pixel(x, y, Color(1, 1, 1, 0.5 if x in [1, SIDE - 2] and y in [1, SIDE - 2] else 1.0))
	return ImageTexture.create_from_image(image)

func _box(theme: Theme, item: StringName, type: StringName, ground: Color, edge: Color, border: int, radius: int,
		side: float, upright: float) -> StyleBoxFlat:
	var box := theme.get_stylebox(item, type) as StyleBoxFlat if theme.has_stylebox(item, type) else null
	if box == null:
		box = StyleBoxFlat.new()
		theme.set_stylebox(item, type, box)
	box.bg_color = ground
	box.border_color = edge
	box.set_border_width_all(border)
	box.draw_center = ground.a > 0.0
	box.set_corner_radius_all(radius)
	box.content_margin_left = side
	box.content_margin_right = side
	box.content_margin_top = upright
	box.content_margin_bottom = upright
	return box

func _line(theme: Theme, item: StringName, type: StringName, edge: Color, vertical: bool) -> void:
	var line := theme.get_stylebox(item, type) as StyleBoxLine if theme.has_stylebox(item, type) else null
	if line == null:
		line = StyleBoxLine.new()
		theme.set_stylebox(item, type, line)
	line.color = edge
	line.thickness = 1
	line.vertical = vertical

## Writes the project theme and tells every control under `root` that the theme changed: Godot's own notice stops at
## the CanvasLayers the HUD stands on.
func apply(root: Node) -> void:
	write_theme(ThemeDB.get_project_theme())
	if root != null:
		root.propagate_notification(Control.NOTIFICATION_THEME_CHANGED)
