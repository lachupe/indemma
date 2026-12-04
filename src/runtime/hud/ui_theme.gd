class_name UiTheme
extends RefCounted

# The look as data, and the one writer of the Godot Theme (FEAT.493; Fable's theme review, THEME.md 5.2). Fact
# `ui.look` in docs/contracts/facts.json: the one place a colour of the interface is decided.
#
#   data/ui/tokens.json         every colour token: what it colours, its contrast floor and against what
#   data/ui/metrics.json        the type scale, gaps, radii, hit sizes, row heights, pads
#   data/ui/themes/<name>.json  a palette: {"label", "line"?, "order"?, "extends"?, "exempt_floors"?, "tokens": {token: value}}
#   user://themes/<name>.json   the user's own palettes, the same form; one that fails the schema is skipped, and
#                               problems() says why (one line each, which Hud writes in the Log)
#
# A palette is a file and no code: the list is the files found, the default first, then the game's by their `order`
# (then name), then the user's. Three are offered (the user, 2026-12-04: "remove claude. make westmarch default offer 3
# for selection"): Westmarch, Imladris and Gondor, each with its `line` under its name on the picker's card (LookCards).
# `extends` takes another palette's values under the file's own. A value is "#rrggbb", "#rrggbbaa", or [r, g, b] / [r, g, b, a] in 0..1.
#
# HudPalette (the live palette: the chosen file and the user's overrides) asks palette() for its values and write()
# to rewrite the project theme with them. tests/test_ui_theme_files.py holds the files to the schema and the floors.

## The default palette: Westmarch, the Red Book (the user, 2026-12-04, FEAT.493).
const DEFAULT: StringName = &"westmarch"
## Palettes no longer offered, and the one a kept choice of them now means (HudPalette.from_settings(), the settings
## store's section "hud" reading it once): "charcoal" (before the palettes were files), "claude" (today's look of
## 2026-12-03, removed by the user 2026-12-04) and "classic" (historical) all move to Westmarch.
const FORMER_NAMES: Dictionary[StringName, StringName] = {&"charcoal": DEFAULT, &"claude": DEFAULT, &"classic": DEFAULT}
const TOKENS_PATH: String = "res://data/ui/tokens.json"
const METRICS_PATH: String = "res://data/ui/metrics.json"
const GAME_THEMES: String = "res://data/ui/themes"
const USER_THEMES: String = "user://themes"

## The theme type variations write() makes, each a base type and its colours by token. A Label variation sets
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

## What the files say, read once a process (or again by reload()).
class Files:
	## Token -> what it colours, in tokens.json's order.
	var tokens: Dictionary[StringName, String] = {}
	var metrics: Dictionary = {}
	## Palette name -> {"label": String, "line": String, "order": int, "tokens": Dictionary[StringName, Color]}, every token
	## resolved.
	var palettes: Dictionary[StringName, Dictionary] = {}
	var order: Array[StringName] = []
	var problems: PackedStringArray = []

static var _files: Files = null

## Every palette's name, the default first.
static func names() -> Array[StringName]:
	_load()
	return _files.order.duplicate()

## The name a kept setting means: a former name is taken to its file's; "" for no palette.
static func known(name: StringName) -> StringName:
	_load()
	var now: StringName = FORMER_NAMES.get(name, name)
	return now if _files.palettes.has(now) else &""

## A palette's name for a menu.
static func label(name: StringName) -> String:
	_load()
	return str(_files.palettes.get(name, _files.palettes[DEFAULT])["label"])

## A palette's short line under its name ("The Red Book"); "" where its file has none.
static func line(name: StringName) -> String:
	_load()
	return str(_files.palettes.get(name, _files.palettes[DEFAULT])["line"])

## Every token, in tokens.json's order.
static func token_names() -> Array[StringName]:
	_load()
	return _files.tokens.keys()

static func has_token(token: StringName) -> bool:
	_load()
	return _files.tokens.has(token)

## What `token` colours (tokens.json).
static func describe(token: StringName) -> String:
	_load()
	return _files.tokens.get(token, "")

## Every token's colour in palette `name` (the default for an unknown name), a copy.
static func palette(name: StringName) -> Dictionary[StringName, Color]:
	_load()
	var values: Dictionary[StringName, Color] = _files.palettes.get(name, _files.palettes[DEFAULT])["tokens"]
	return values.duplicate()

## One token's colour in palette `name`; magenta for an unknown token, warned about.
static func colour(name: StringName, token: StringName) -> Color:
	_load()
	var values: Dictionary = _files.palettes.get(name, _files.palettes[DEFAULT])["tokens"]
	if values.has(token):
		return values[token]
	push_warning("UiTheme: no token %s" % token)
	return Color.MAGENTA

## `token`'s colour in the palette live now: the one write() last put into the project theme (the chosen palette with
## the user's overrides, every token under TOKEN_TYPE); with no project theme holding it, nothing has been chosen
## yet and the default palette's is live (HudStyle.ink() asks here last).
static func live(token: StringName) -> Color:
	var theme: Theme = ThemeDB.get_project_theme()
	if theme != null and theme.has_color(token, TOKEN_TYPE):
		return theme.get_color(token, TOKEN_TYPE)
	return colour(DEFAULT, token)

## A measure from metrics.json by its path ("type.small", "pads.button"); null if there is none.
static func metric(path: String) -> Variant:
	_load()
	var here: Variant = _files.metrics
	for part: String in path.split("."):
		if not (here is Dictionary and (here as Dictionary).has(part)):
			push_warning("UiTheme: no metric %s" % path)
			return null
		here = (here as Dictionary)[part]
	return here

## One line per palette file that was skipped, saying why; Hud writes them in the Log.
static func problems() -> PackedStringArray:
	_load()
	return _files.problems.duplicate()

## Reads the files again (a test, or a user palette added while running).
static func reload() -> void:
	_files = null
	_load()

## A theme file's value as a Color, or null if it is none: "#rrggbb", "#rrggbbaa", [r, g, b] or [r, g, b, a] in 0..1.
static func parse_colour(value: Variant) -> Variant:
	if value is String:
		var html: String = value
		if html.begins_with("#") and html.length() in [7, 9] and Color.html_is_valid(html):
			return Color.html(html)
		return null
	if value is Array and (value as Array).size() in [3, 4]:
		var parts: Array[float] = []
		for part: Variant in value:
			if not (part is float or part is int) or float(part) < 0.0 or float(part) > 1.0:
				return null
			parts.append(float(part))
		return Color(parts[0], parts[1], parts[2], parts[3] if parts.size() == 4 else 1.0)
	return null

static func _load() -> void:
	if _files != null:
		return
	_files = Files.new()
	var schema: Variant = _read_json(TOKENS_PATH)
	if schema is Dictionary and (schema as Dictionary).get("tokens") is Dictionary:
		var listed: Dictionary = (schema as Dictionary)["tokens"]
		for token: Variant in listed:
			_files.tokens[StringName(str(token))] = str((listed[token] as Dictionary).get("colours", "")) \
				if listed[token] is Dictionary else ""
	else:
		push_error("UiTheme: %s is not readable" % TOKENS_PATH)
	var metrics: Variant = _read_json(METRICS_PATH)
	_files.metrics = metrics if metrics is Dictionary else {}
	if _files.metrics.is_empty():
		push_error("UiTheme: %s is not readable" % METRICS_PATH)
	# Read every file first, then resolve: a file may extend one that comes after it.
	var raw: Dictionary[StringName, Dictionary] = {}
	var game: Array[StringName] = []
	var user: Array[StringName] = []
	for folder: String in [GAME_THEMES, USER_THEMES]:
		var mine: bool = folder == USER_THEMES
		var files: PackedStringArray = DirAccess.get_files_at(folder) if DirAccess.dir_exists_absolute(folder) else PackedStringArray()
		files.sort()
		for file_name: String in files:
			if file_name.get_extension() != "json":
				continue
			var path: String = folder.path_join(file_name)
			var name := StringName(file_name.get_basename())
			var data: Variant = _read_json(path)
			var why: String = _shape_problem(data)
			if why.is_empty() and raw.has(name):
				why = "a palette of that name is already there"
			if not why.is_empty():
				_skip(path, why, mine)
				continue
			raw[name] = data
			raw[name]["_path"] = path
			raw[name]["_user"] = mine
			(user if mine else game).append(name)
	for name: StringName in game + user:
		var resolving: Array[StringName] = []
		_resolve(name, raw, resolving)
	if not _files.palettes.has(DEFAULT):
		push_error("UiTheme: the default palette %s is missing or broken" % DEFAULT)
		var none: Dictionary[StringName, Color] = {}
		_files.palettes[DEFAULT] = {"label": String(DEFAULT), "line": "", "order": 0, "tokens": none}
	_files.order.append(DEFAULT)
	# The game's by their order (stable: name order among equals), then the user's in name order.
	var ranked: Array[StringName] = []
	ranked.assign(game.filter(func(each: StringName) -> bool: return _files.palettes.has(each)))
	ranked.sort_custom(func(a: StringName, b: StringName) -> bool:
		var first: int = _files.palettes[a]["order"]
		var second: int = _files.palettes[b]["order"]
		return first < second or (first == second and String(a) < String(b)))
	for name: StringName in ranked + user:
		if _files.palettes.has(name) and name != DEFAULT:
			_files.order.append(name)

## Resolves palette `name` and what it extends into _files.palettes; false if it cannot be (and says why once).
static func _resolve(name: StringName, raw: Dictionary[StringName, Dictionary], resolving: Array[StringName]) -> bool:
	if _files.palettes.has(name):
		return true
	if not raw.has(name) or name in resolving:
		return false
	var data: Dictionary = raw[name]
	resolving.append(name)
	var values: Dictionary[StringName, Color] = {}
	var base := StringName(str(data.get("extends", "")))
	if not String(base).is_empty():
		if not _resolve(base, raw, resolving):
			_skip(data["_path"], "it extends %s, which is not a palette here" % base, data["_user"])
			raw.erase(name)
			return false
		values.assign(_files.palettes[base]["tokens"])
	var own: Dictionary = data["tokens"]
	for key: Variant in own:
		values[StringName(str(key))] = parse_colour(own[key])
	var missing: Array[String] = []
	for token: StringName in _files.tokens:
		if not values.has(token):
			missing.append(String(token))
	if not missing.is_empty():
		_skip(data["_path"], "no %s" % ", ".join(missing), data["_user"])
		raw.erase(name)
		return false
	_files.palettes[name] = {"label": str(data["label"]), "line": str(data.get("line", "")),
		"order": int(data.get("order", 1000)), "tokens": values}
	return true

## Why a file's content is not a palette, or "": the form, then every token known and every value a colour.
static func _shape_problem(data: Variant) -> String:
	if not data is Dictionary:
		return "it is not a JSON object"
	var file: Dictionary = data
	if not file.get("label") is String or str(file["label"]).strip_edges().is_empty():
		return "no label"
	if file.has("line") and not file["line"] is String:
		return "its line is not words"
	if file.has("order") and not (file["order"] is float or file["order"] is int):
		return "its order is not a number"
	if file.has("extends") and not file["extends"] is String:
		return "its extends is not a palette's name"
	if not file.get("tokens") is Dictionary:
		return "no tokens"
	for key: Variant in file["tokens"]:
		if not _files.tokens.has(StringName(str(key))):
			return "no token %s in data/ui/tokens.json" % key
		if parse_colour((file["tokens"] as Dictionary)[key]) == null:
			return "%s is not a colour" % key
	return ""

static func _skip(path: String, why: String, mine: bool) -> void:
	var line: String = "Palette %s skipped: %s." % [path.get_file(), why]
	if mine:
		_files.problems.append(line)
		push_warning("UiTheme: " + line)
	else:
		push_error("UiTheme: %s: %s" % [path, why])

static func _read_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	return JsonFile.read_quiet(path)

static func _c(tokens: Dictionary[StringName, Color], token: StringName) -> Color:
	if tokens.has(token):
		return tokens[token]
	push_warning("UiTheme: no token %s" % token)
	return Color.MAGENTA

static func _size(name: StringName) -> int:
	return int(metric("type." + String(name)))

static func _radius(name: StringName) -> int:
	return int(metric("radii." + String(name)))

## A control's content margins, [side, upright] in metrics.json's pads.
static func _pad(name: StringName) -> Vector2:
	var pair: Variant = metric("pads." + String(name))
	return Vector2(float(pair[0]), float(pair[1])) if pair is Array else Vector2.ZERO

## Writes `tokens` (every token's colour: HudPalette's live values) and the variations made of them into `theme`,
## as one change: the theme's `changed`
## is held while its fifty-odd colours and boxes are written and given once at the end. Each write used to be a change
## of its own, and every control in the window answers a change of the project theme: the start's first apply took 26 s
## of the 30 the user waited on the boot splash (2026-10-10, "Starting screen took like half a minute without any
## progress"; measured headless, Hud.restore_settings()'s from_settings()).
static func write(theme: Theme, tokens: Dictionary[StringName, Color]) -> void:
	if theme == null:
		return
	var held: bool = theme.is_blocking_signals()
	theme.set_block_signals(true)
	_write_variations(theme, tokens)
	theme.set_block_signals(held)
	if not held:
		theme.emit_changed()

static func _write_variations(theme: Theme, tokens: Dictionary[StringName, Color]) -> void:
	for token: StringName in tokens:
		theme.set_color(token, TOKEN_TYPE, tokens[token])
	for variation: StringName in LABEL_VARIATIONS:
		theme.set_type_variation(variation, &"Label")
		theme.set_color(&"font_color", variation, _c(tokens, LABEL_VARIATIONS[variation]))
		theme.set_color(&"font_outline_color", variation, _c(tokens, &"shadow"))
	theme.set_type_variation(BUTTON_VARIATION, &"Button")
	theme.set_color(&"font_color", BUTTON_VARIATION, _c(tokens, &"text"))
	theme.set_color(&"font_disabled_color", BUTTON_VARIATION, _c(tokens, &"text_dim"))
	for state: StringName in [&"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color", &"font_focus_color"]:
		theme.set_color(state, BUTTON_VARIATION, _c(tokens, &"focus"))
	# hover_pressed too: without it Godot takes the default theme's, 4 px margins, and a pressed button under the pointer
	# grew from 18 to 24 px (keeper_card's Rent).
	for pair: Array in [[&"normal", &"button"], [&"hover", &"button_hover"], [&"pressed", &"button_pressed"],
			[&"hover_pressed", &"button_pressed"], [&"disabled", &"button"]]:
		var box := theme.get_stylebox(pair[0], BUTTON_VARIATION) as StyleBoxFlat \
			if theme.has_stylebox(pair[0], BUTTON_VARIATION) else null
		if box == null:
			box = StyleBoxFlat.new()
			box.set_corner_radius_all(_radius(&"round"))
			box.anti_aliasing = true
			box.content_margin_left = 7.0
			box.content_margin_right = 7.0
			box.content_margin_top = 1.0
			box.content_margin_bottom = 1.0
			theme.set_stylebox(pair[0], BUTTON_VARIATION, box)
		box.bg_color = _c(tokens, pair[1])
		# The one highlight (guide 5.1): a 1 px `focus` edge under the pointer and while pressed, none at rest.
		var lit: bool = pair[0] in [&"hover", &"pressed", &"hover_pressed"]
		box.border_color = _c(tokens, &"focus")
		box.set_border_width_all(1 if lit else 0)
	theme.set_color(&"font_pressed_color", BUTTON_VARIATION, _c(tokens, &"title"))
	theme.set_color(&"font_hover_pressed_color", BUTTON_VARIATION, _c(tokens, &"title"))
	if not theme.has_stylebox(&"focus", BUTTON_VARIATION):
		theme.set_stylebox(&"focus", BUTTON_VARIATION, StyleBoxEmpty.new())
	# Every plain tooltip: small words on the dense ground, not Godot's large default (the room details window's
	# help reads like a help page, HudStyle.help_card()).
	theme.set_font_size(&"font_size", &"TooltipLabel", _size(&"small"))
	theme.set_color(&"font_color", &"TooltipLabel", _c(tokens, &"text"))
	var tip := theme.get_stylebox(&"panel", &"TooltipPanel") as StyleBoxFlat \
		if theme.has_stylebox(&"panel", &"TooltipPanel") else null
	# The one tooltip look (guide 7.1): `surface_window` ground, 1 px `outline`, radius 4, padding 8 x 4.
	if tip == null:
		tip = StyleBoxFlat.new()
		tip.set_border_width_all(1)
		tip.set_corner_radius_all(_radius(&"tooltip"))
		theme.set_stylebox(&"panel", &"TooltipPanel", tip)
	var tip_pad: Vector2 = _pad(&"tooltip")
	tip.content_margin_left = tip_pad.x
	tip.content_margin_right = tip_pad.x
	tip.content_margin_top = tip_pad.y
	tip.content_margin_bottom = tip_pad.y
	tip.bg_color = _c(tokens, &"surface_window")
	tip.border_color = _c(tokens, &"outline")
	_write_base_controls(theme, tokens)

## The control types every window is made of, so that no Godot default grey shows (FEAT.233,
## docs/current/ui-style.md): buttons, fields, tabs, lists, check boxes, drop-downs, menus, separators, scroll bars and
## embedded dialogs, in palette tokens at SMALL_SIZE. A chosen tab and a pressed toggle are told apart by an `accent`
## edge and `title` words, not by their ground alone. Boxes are made once and changed in place at each write.
const CONTROL_TYPES: Array[StringName] = [&"Button", &"MenuButton", &"OptionButton", &"CheckBox", &"CheckButton",
	&"LineEdit", &"TabBar", &"TabContainer", &"Tree", &"ItemList", &"PopupMenu"]

static func _write_base_controls(theme: Theme, tokens: Dictionary[StringName, Color]) -> void:
	for type: StringName in CONTROL_TYPES:
		theme.set_font_size(&"font_size", type, _size(&"small"))
	theme.set_font_size(&"title_button_font_size", &"Tree", _size(&"small"))
	theme.set_font_size(&"font_separator_size", &"PopupMenu", _size(&"tiny"))
	var text: Color = _c(tokens, &"text")
	var dim: Color = _c(tokens, &"text_dim")
	var title: Color = _c(tokens, &"title")
	var focus: Color = _c(tokens, &"focus")
	var accent: Color = _c(tokens, &"accent")
	var outline: Color = _c(tokens, &"outline")
	var window: Color = _c(tokens, &"surface_window")
	# Buttons, one state table for every kind (docs/current/ui-style.md 5.1; ADR 0227, F3): rest a plain ground; hover
	# the brass highlight, `button_hover` ground + 1 px `focus` edge + `focus` words; pressed and on (a toggle, a tab) the
	# pressed ground with an `accent` edge and `title` words, the edge `focus` again under the pointer.
	for type: StringName in [&"Button", &"MenuButton", &"OptionButton"]:
		_box(theme, &"normal", type, _c(tokens, &"button"), Color.TRANSPARENT, 0, _radius(&"control"), _pad(&"button"))
		_box(theme, &"hover", type, _c(tokens, &"button_hover"), focus, 1, _radius(&"control"), _pad(&"button"))
		_box(theme, &"pressed", type, _c(tokens, &"button_pressed"), accent, 1, _radius(&"control"), _pad(&"button"))
		_box(theme, &"hover_pressed", type, _c(tokens, &"button_pressed"), focus, 1, _radius(&"control"), _pad(&"button"))
		_box(theme, &"disabled", type, Color(_c(tokens, &"button"), _c(tokens, &"button").a * 0.5), Color.TRANSPARENT, 0, _radius(&"control"), _pad(&"button"))
		_box(theme, &"focus", type, Color.TRANSPARENT, focus, 1, _radius(&"control"), Vector2.ZERO)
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
	_box(theme, &"normal", PRIMARY_VARIATION, _c(tokens, &"button"), focus, 1, _radius(&"control"), _pad(&"button"))
	# Its hover brightens the standing edge to `title`, so the highlight still shows on it (guide 5.1).
	_box(theme, &"hover", PRIMARY_VARIATION, _c(tokens, &"button_hover"), title, 1, _radius(&"control"), _pad(&"button"))
	# The default mark (ADR 0227, amended by the user 2026-12-03): a disabled default keeps its edge at half strength,
	# so the dialog's default still reads while it waits for its input.
	_box(theme, &"disabled", PRIMARY_VARIATION, Color(_c(tokens, &"button"), _c(tokens, &"button").a * 0.5), Color(focus, focus.a * 0.5), 1, _radius(&"control"), _pad(&"button"))
	theme.set_type_variation(DANGER_VARIATION, &"Button")
	var danger: Color = _c(tokens, &"danger")
	for state: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color", &"font_focus_color"]:
		theme.set_color(state, DANGER_VARIATION, danger)
	theme.set_stylebox(&"normal_mirrored", &"OptionButton", theme.get_stylebox(&"normal", &"OptionButton"))
	theme.set_stylebox(&"hover_mirrored", &"OptionButton", theme.get_stylebox(&"hover", &"OptionButton"))
	theme.set_stylebox(&"pressed_mirrored", &"OptionButton", theme.get_stylebox(&"pressed", &"OptionButton"))
	theme.set_stylebox(&"disabled_mirrored", &"OptionButton", theme.get_stylebox(&"disabled", &"OptionButton"))
	# Check boxes: no ground, the mark on in `good`, off in the dim words' colour.
	for type: StringName in [&"CheckBox", &"CheckButton"]:
		for item: StringName in [&"normal", &"pressed", &"hover", &"hover_pressed", &"disabled"]:
			_box(theme, item, type, Color.TRANSPARENT, Color.TRANSPARENT, 0, _radius(&"control"), _pad(&"check"))
		_box(theme, &"focus", type, Color.TRANSPARENT, focus, 1, _radius(&"control"), Vector2.ZERO)
	# The off mark is an outline (FEAT.367): Godot's own is a dark filled square, unseen on the window's dark ground, so
	# an unticked row read as plain words. White, so that checkbox_unchecked_color (dim) tints it.
	var unticked: ImageTexture = unticked_mark()
	for item: StringName in [&"unchecked", &"unchecked_disabled"]:
		theme.set_icon(item, &"CheckBox", unticked)
	theme.set_color(&"checkbox_checked_color", &"CheckBox", _c(tokens, &"good"))
	theme.set_color(&"checkbox_unchecked_color", &"CheckBox", dim)
	theme.set_color(&"button_checked_color", &"CheckButton", _c(tokens, &"good"))
	theme.set_color(&"button_unchecked_color", &"CheckButton", dim)
	# Fields: a sunk ground with an edge, the focus edge over it.
	_box(theme, &"normal", &"LineEdit", _c(tokens, &"button_pressed"), outline, 1, _radius(&"control"), _pad(&"field"))
	_box(theme, &"read_only", &"LineEdit", Color.TRANSPARENT, outline, 1, _radius(&"control"), _pad(&"field"))
	_box(theme, &"focus", &"LineEdit", Color.TRANSPARENT, focus, 1, _radius(&"control"), Vector2.ZERO)
	theme.set_color(&"font_color", &"LineEdit", text)
	theme.set_color(&"font_selected_color", &"LineEdit", title)
	theme.set_color(&"font_uneditable_color", &"LineEdit", dim)
	theme.set_color(&"font_placeholder_color", &"LineEdit", Color(dim, dim.a * 0.8))
	theme.set_color(&"caret_color", &"LineEdit", focus)
	theme.set_color(&"selection_color", &"LineEdit", Color(accent, 0.4))
	theme.set_color(&"clear_button_color", &"LineEdit", dim)
	theme.set_color(&"clear_button_color_pressed", &"LineEdit", focus)
	for side: String in ["up", "down"]:
		_box(theme, StringName(side + "_background"), &"SpinBox", _c(tokens, &"button"), Color.TRANSPARENT, 0, _radius(&"small"), _pad(&"spin"))
		_box(theme, StringName(side + "_background_hovered"), &"SpinBox", _c(tokens, &"button_hover"), Color.TRANSPARENT, 0, _radius(&"small"), _pad(&"spin"))
		_box(theme, StringName(side + "_background_pressed"), &"SpinBox", _c(tokens, &"button_pressed"), accent, 1, _radius(&"small"), _pad(&"spin"))
		_box(theme, StringName(side + "_background_disabled"), &"SpinBox", Color.TRANSPARENT, Color.TRANSPARENT, 0, _radius(&"small"), _pad(&"spin"))
		theme.set_color(StringName(side + "_icon_modulate"), &"SpinBox", text)
		theme.set_color(StringName(side + "_hover_icon_modulate"), &"SpinBox", focus)
		theme.set_color(StringName(side + "_pressed_icon_modulate"), &"SpinBox", title)
		theme.set_color(StringName(side + "_disabled_icon_modulate"), &"SpinBox", Color(dim, 0.5))
	theme.set_stylebox(&"field_and_buttons_separator", &"SpinBox", StyleBoxEmpty.new())
	theme.set_stylebox(&"up_down_buttons_separator", &"SpinBox", StyleBoxEmpty.new())
	# Tabs: the chosen one stands on the window's ground with an accent edge on top and title words; the rest are
	# bare dim words that brighten under the pointer.
	for type: StringName in [&"TabBar", &"TabContainer"]:
		var chosen: StyleBoxFlat = _box(theme, &"tab_selected", type, window, accent, 0, _radius(&"control"), _pad(&"tab"))
		chosen.border_width_top = 2
		chosen.corner_radius_bottom_left = 0
		chosen.corner_radius_bottom_right = 0
		_box(theme, &"tab_unselected", type, Color.TRANSPARENT, Color.TRANSPARENT, 0, _radius(&"control"), _pad(&"tab"))
		_box(theme, &"tab_hovered", type, _c(tokens, &"surface_soft"), Color.TRANSPARENT, 0, _radius(&"control"), _pad(&"tab"))
		_box(theme, &"tab_disabled", type, Color.TRANSPARENT, Color.TRANSPARENT, 0, _radius(&"control"), _pad(&"tab"))
		_box(theme, &"tab_focus", type, Color.TRANSPARENT, focus, 1, _radius(&"control"), Vector2.ZERO)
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
			var picked: StyleBoxFlat = _box(theme, item, type, _c(tokens, &"row_picked"), accent, 0, _radius(&"small"), Vector2.ZERO)
			picked.border_width_left = 2
		_box(theme, &"hovered", type, _c(tokens, &"row_hover"), Color.TRANSPARENT, 0, _radius(&"small"), Vector2.ZERO)
		_box(theme, &"cursor", type, Color.TRANSPARENT, focus, 1, _radius(&"small"), Vector2.ZERO)
		_box(theme, &"cursor_unfocused", type, Color.TRANSPARENT, outline, 1, _radius(&"small"), Vector2.ZERO)
		theme.set_color(&"font_color", type, text)
		theme.set_color(&"font_selected_color", type, title)
		theme.set_color(&"font_hovered_color", type, text)
		theme.set_color(&"font_hovered_selected_color", type, title)
		theme.set_color(&"guide_color", type, Color(outline, outline.a * 0.5))
	_box(theme, &"hovered_dimmed", &"Tree", _c(tokens, &"surface_soft"), Color.TRANSPARENT, 0, _radius(&"small"), Vector2.ZERO)
	theme.set_color(&"font_disabled_color", &"Tree", Color(dim, dim.a * 0.7))
	theme.set_color(&"font_hovered_dimmed_color", &"Tree", text)
	theme.set_color(&"title_button_color", &"Tree", dim)
	theme.set_color(&"relationship_line_color", &"Tree", outline)
	for pair: Array in [[&"title_button_normal", &"button"], [&"title_button_hover", &"button_hover"],
			[&"title_button_pressed", &"button_pressed"], [&"button_hover", &"button_hover"], [&"button_pressed", &"button_pressed"],
			[&"custom_button", &"button"], [&"custom_button_hover", &"button_hover"], [&"custom_button_pressed", &"button_pressed"]]:
		_box(theme, pair[0], &"Tree", _c(tokens, pair[1]), Color.TRANSPARENT, 0, _radius(&"small"), _pad(&"tree_button"))
	# Menus: the window's ground with an edge.
	_box(theme, &"panel", &"PopupMenu", window, outline, 1, _radius(&"control"), _pad(&"menu"))
	_box(theme, &"hover", &"PopupMenu", _c(tokens, &"button_hover"), Color.TRANSPARENT, 0, _radius(&"small"), Vector2.ZERO)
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
		_box(theme, &"scroll", type, _c(tokens, &"bar_back"), Color.TRANSPARENT, 0, _radius(&"scroll"), _pad(&"scroll"))
		_box(theme, &"scroll_focus", type, _c(tokens, &"bar_back"), Color.TRANSPARENT, 0, _radius(&"scroll"), _pad(&"scroll"))
		_box(theme, &"grabber", type, outline, Color.TRANSPARENT, 0, _radius(&"scroll"), _pad(&"scroll"))
		_box(theme, &"grabber_highlight", type, accent, Color.TRANSPARENT, 0, _radius(&"scroll"), _pad(&"scroll"))
		_box(theme, &"grabber_pressed", type, focus, Color.TRANSPARENT, 0, _radius(&"scroll"), _pad(&"scroll"))
	# A gap between a scroll body's content and its bar, so that nothing at the content's right edge (the sheet's purse,
	# a row's last figure) stands against or under the bar (FIX.857, the picture verdict of 2026-12-03). Godot leaves the
	# gap out where the content is wider than the scroll; the HUD's scroll bodies lay their content out in their width.
	theme.set_constant(&"scrollbar_h_separation", &"ScrollContainer", int(metric("margins.scroll_bar")))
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
	_box(theme, &"panel", &"AcceptDialog", window, Color.TRANSPARENT, 0, 0, _pad(&"dialog"))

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

## The flat box `item` of `type` in `theme`, made the first time and changed in place after: `ground`, a `border`
## px edge of `edge`, corners of `radius`, `pad` content margins (side, upright).
static func _box(theme: Theme, item: StringName, type: StringName, ground: Color, edge: Color, border: int, radius: int,
		pad: Vector2) -> StyleBoxFlat:
	var box := theme.get_stylebox(item, type) as StyleBoxFlat if theme.has_stylebox(item, type) else null
	if box == null:
		box = StyleBoxFlat.new()
		theme.set_stylebox(item, type, box)
	box.bg_color = ground
	box.border_color = edge
	box.set_border_width_all(border)
	box.draw_center = ground.a > 0.0
	box.set_corner_radius_all(radius)
	box.content_margin_left = pad.x
	box.content_margin_right = pad.x
	box.content_margin_top = pad.y
	box.content_margin_bottom = pad.y
	return box

static func _line(theme: Theme, item: StringName, type: StringName, edge: Color, vertical: bool) -> void:
	var line := theme.get_stylebox(item, type) as StyleBoxLine if theme.has_stylebox(item, type) else null
	if line == null:
		line = StyleBoxLine.new()
		theme.set_stylebox(item, type, line)
	line.color = edge
	line.thickness = 1
	line.vertical = vertical

