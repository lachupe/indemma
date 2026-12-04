class_name HudPalette
extends RefCounted

# The live palette (docs/specs/hud-v1.md §3, "Central palette settings"): which palette the user chose, the user's
# overrides of single tokens and the reset, and it says when they changed. The palettes themselves are files and
# UiTheme (ui_theme.gd) reads them and writes the Godot Theme from the values held here (FEAT.493, fact `ui.look`):
# this file holds no colour of its own.
#
# How a component follows it:
#   - a Label or a Button takes a theme type variation (HudStyle.text(), HudStyle.tint(); "HudText", "HudDim",
#     "HudButton", ...: UiTheme.LABEL_VARIATIONS). The variations live in the project theme (project.godot
#     gui/theme/custom, assets/ui/hud_theme.tres), which apply() rewrites in place, so a control anywhere -- under any
#     CanvasLayer, in a popup, in a test scene without a Hud -- resolves them with no wiring of its own;
#   - a control that draws itself reads HudStyle.ink(self, token) (every token is a theme colour of type
#     UiTheme.TOKEN_TYPE) in _draw() and redraws on NOTIFICATION_THEME_CHANGED; one that keeps colours of its own, or
#     is no Control, reads colour() and connects to `changed` (the minimap drops its cached tiles there, both sizes,
#     since the corner and the large map are one Minimap).
# apply() ends with NOTIFICATION_THEME_CHANGED sent down the whole tree, because Godot's own notice of a changed
# theme stops at CanvasLayers.
#
# Hud owns the one instance (Hud.palette); features reach it through Contexts.ui.palette. Kept in the user settings
# with the client's other look settings (the HUD's section of the settings store, Hud.settings(): "palette": to_settings()): the palette's
# name and the overridden tokens as html strings. The palette changes nothing of a profile or of what commands do.

signal changed

## The chosen palette: a theme file's name (UiTheme.names()).
var preset: StringName = UiTheme.DEFAULT
## Token -> Color, the user's own choices over the palette.
var overrides: Dictionary[StringName, Color] = {}
## The live values: the palette's with the overrides over them.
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

## Switches to a palette, keeping the overrides; false for an unknown name.
func set_preset(which: StringName) -> bool:
	var name: StringName = UiTheme.known(which)
	if name.is_empty():
		return false
	preset = name
	_rebuild()
	return true

## Overrides one token; false for an unknown token.
func set_token(token: StringName, value: Color) -> bool:
	if not UiTheme.has_token(token):
		return false
	overrides[token] = value
	_rebuild()
	return true

## Takes one override back.
func clear_token(token: StringName) -> void:
	if overrides.erase(token):
		_rebuild()

## Back to the default palette with no overrides.
func reset() -> void:
	preset = UiTheme.DEFAULT
	overrides.clear()
	_rebuild()

## What the user settings keep: the palette's name and the overrides as html strings.
func to_settings() -> Dictionary:
	var kept: Dictionary = {}
	for token: StringName in overrides:
		kept[String(token)] = overrides[token].to_html(true)
	return {"preset": String(preset), "overrides": kept}

## Takes back what to_settings() wrote; anything unknown or unreadable is left out. A palette no longer offered
## ("claude", "classic", "charcoal": UiTheme.FORMER_NAMES) is Westmarch, and the next save keeps that: the move happens
## once, as the settings store reads an older name (Settings, section "hud").
func from_settings(settings: Variant) -> void:
	overrides.clear()
	preset = UiTheme.DEFAULT
	if settings is Dictionary:
		var which: StringName = UiTheme.known(StringName(str((settings as Dictionary).get("preset", ""))))
		if not which.is_empty():
			preset = which
		var kept: Variant = (settings as Dictionary).get("overrides", {})
		if kept is Dictionary:
			for key: Variant in kept:
				var token := StringName(str(key))
				var html: String = str((kept as Dictionary)[key])
				if UiTheme.has_token(token) and Color.html_is_valid(html):
					overrides[token] = Color.html(html)
	_rebuild()

func _rebuild() -> void:
	_tokens = UiTheme.palette(preset)
	for token: StringName in overrides:
		_tokens[token] = overrides[token]
	changed.emit()

## Writes the project theme and tells every control under `root` that the theme changed: Godot's own notice stops at
## the CanvasLayers the HUD stands on.
func apply(root: Node) -> void:
	UiTheme.write(ThemeDB.get_project_theme(), _tokens)
	if root != null:
		root.propagate_notification(Control.NOTIFICATION_THEME_CHANGED)
