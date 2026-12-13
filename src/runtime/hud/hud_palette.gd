class_name HudPalette
extends RefCounted

signal changed

const ORNAMENT_MODES: Array[StringName] = [&"auto", &"free", &"shadow", &"off"]
const ORNAMENT_LABELS: Dictionary[StringName, String] = {
	&"auto": "Auto (character side)",
	&"free": "Free Peoples",
	&"shadow": "Dark Side",
	&"off": "Off",
}

var preset: StringName = UiTheme.DEFAULT
var ornament_mode: StringName = &"auto"
var character_side: String = ""
var overrides: Dictionary[StringName, Color] = {}
var _tokens: Dictionary[StringName, Color] = {}

func _init() -> void:
	_rebuild()

func colour(token: StringName) -> Color:
	if _tokens.has(token):
		return _tokens[token]
	push_warning("HudPalette: no token %s" % token)
	return Color.MAGENTA

func faded(token: StringName, alpha: float) -> Color:
	var c: Color = colour(token)
	return Color(c, c.a * alpha)

func tokens() -> Dictionary[StringName, Color]:
	return _tokens.duplicate()

func set_preset(which: StringName) -> bool:
	var name: StringName = UiTheme.known(which)
	if name.is_empty():
		return false
	preset = name
	_rebuild()
	return true

func set_ornament_mode(mode: StringName) -> bool:
	if not mode in ORNAMENT_MODES:
		return false
	if mode == ornament_mode:
		return true
	ornament_mode = mode
	changed.emit()
	return true

func set_side(side: String) -> void:
	var cleaned: String = side.strip_edges().to_lower()
	if cleaned == character_side:
		return
	character_side = cleaned
	if ornament_mode == &"auto":
		changed.emit()

func resolved_ornament() -> int:
	match ornament_mode:
		&"off":
			return UiTheme.ORNAMENT_OFF
		&"free":
			return UiTheme.ORNAMENT_FREE
		&"shadow":
			return UiTheme.ORNAMENT_SHADOW
		_:
			return UiTheme.ORNAMENT_SHADOW if character_side == "shadow" else UiTheme.ORNAMENT_FREE

func set_token(token: StringName, value: Color) -> bool:
	if not UiTheme.has_token(token):
		return false
	overrides[token] = value
	_rebuild()
	return true

func clear_token(token: StringName) -> void:
	if overrides.erase(token):
		_rebuild()

func reset() -> void:
	preset = UiTheme.DEFAULT
	ornament_mode = &"auto"
	overrides.clear()
	_rebuild()

func to_settings() -> Dictionary:
	var kept: Dictionary = {}
	for token: StringName in overrides:
		kept[String(token)] = overrides[token].to_html(true)
	var out: Dictionary = {"preset": String(preset), "overrides": kept}
	if ornament_mode != &"auto":
		out["ornaments"] = String(ornament_mode)
	return out

func from_settings(settings: Variant) -> void:
	overrides.clear()
	preset = UiTheme.DEFAULT
	ornament_mode = &"auto"
	if settings is Dictionary:
		var dict := settings as Dictionary
		var which: StringName = UiTheme.known(StringName(str(dict.get("preset", ""))))
		if not which.is_empty():
			preset = which
		var mode := StringName(str(dict.get("ornaments", "auto")))
		if mode in ORNAMENT_MODES:
			ornament_mode = mode
		var kept: Variant = dict.get("overrides", {})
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

func apply(root: Node) -> void:
	UiTheme.write(ThemeDB.get_project_theme(), _tokens, resolved_ornament())
	if root != null:
		root.propagate_notification(Control.NOTIFICATION_THEME_CHANGED)
