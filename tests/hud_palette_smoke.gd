# tier: fast
extends "res://tests/test_support.gd"

const WindowFrameSmoke = preload("res://tests/window_frame_smoke.gd")

# The HUD's palette service (HudPalette, src/runtime/hud/hud_palette.gd; docs/specs/hud-v1.md §3), synthetic, no map:
#   - the palettes are files (data/ui/themes, UiTheme, FEAT.493); the default is "claude", the user's "Claude" (today's
#     values kept, 2026-12-03); the HUD shows each file's colours exactly;
#   - data/ui/metrics.json holds HudStyle's measures;
#   - HudStyle's and the minimap's constants are the default preset's values, and the project theme
#     (assets/ui/hud_theme.tres, tools/hud_theme_bake.gd) holds the default's variations;
#   - the vitals read apart from one another;
#   - preset, override, clear, reset, each saying `changed`; to_settings() and back; junk settings ignored;
#   - a palette change reaches a Label under a CanvasLayer through its variation, and the minimap's ink; an apply is
#     one change of the project theme, however many colours it writes (the boot's 26 s, 2026-10-10);
#   - the swap (FEAT.493, THEME.md 5.4): HudStyle's helpers given a token show the new palette after a switch; then
#     the whole HUD with every window, switched through every palette file and back, shows no colour of the palette
#     before but in the files of STALE_KNOWN (what THEME.md 5.5 slice 3 still has to move);
#   - the room flow's face (HudStyle.monospace()) is fixed width: an 80-column line of narrow letters is as wide as one
#     of wide letters, so the room width is 80 columns on every machine (FEAT.238);
#   - HudIcons finds the generated pictures by the HUD's own words, and they import at most 128 px.
#
#   ./run.sh --headless --script tests/hud_palette_smoke.gd

var failed: bool = false

func near(a: Color, b: Color) -> bool:
	return a.is_equal_approx(b)

func hue_apart(a: Color, b: Color) -> float:
	var d: float = absf(a.h - b.h)
	return minf(d, 1.0 - d)

func run() -> void:
	check(UiTheme.names().slice(0, 3) == [&"westmarch", &"imladris", &"gondor"] and UiTheme.DEFAULT == &"westmarch",
		"three palettes are offered, the default first: %s" % [UiTheme.names()])
	check(UiTheme.problems().is_empty(), "every game palette loads: %s" % [UiTheme.problems()])
	for former: StringName in [&"charcoal", &"claude", &"classic"]:
		check(UiTheme.known(former) == UiTheme.DEFAULT, "a kept %s finds the default palette" % former)
	check(UiTheme.known(&"neon") == &"", "an unknown name is no palette")
	for which: StringName in UiTheme.names():
		check(not UiTheme.label(which).is_empty() and not UiTheme.note(which).is_empty(), "%s has a name and a line under it" % which)
	# The HUD resolves, token for token, what each file says: read here from the file itself, apart from the loader.
	var schema: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(UiTheme.TOKENS_PATH))
	for which: StringName in UiTheme.names():
		var file: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(UiTheme.GAME_THEMES.path_join(String(which) + ".json")))
		var said: Dictionary = file["tokens"]
		if file.has("extends"):
			var base: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(UiTheme.GAME_THEMES.path_join(str(file["extends"]) + ".json")))
			said = (base["tokens"] as Dictionary).merged(said, true)
		var shown := HudPalette.new()
		shown.set_preset(which)
		var differ: Array = []
		for token: String in schema["tokens"]:
			if shown.colour(StringName(token)) != UiTheme.parse_colour(said[token]):
				differ.append(token)
		check(differ.is_empty() and shown.tokens().size() == (schema["tokens"] as Dictionary).size(),
			"%s: the HUD's colours are its file's, exactly: %s differ" % [which, differ])
	# metrics.json and HudStyle's constants agree until the constants go (THEME.md 5.5, slices 3 and 9).
	var measures: Array = [["type.hero", HudStyle.HERO_SIZE], ["type.title", HudStyle.TITLE_SIZE], ["type.body", HudStyle.BODY_SIZE],
		["type.small", HudStyle.SMALL_SIZE], ["type.tiny", HudStyle.TINY_SIZE], ["window_type.title", HudStyle.WINDOW_TITLE_SIZE],
		["window_type.body", HudStyle.WINDOW_BODY_SIZE], ["window_type.control", HudStyle.WINDOW_CONTROL_SIZE],
		["window_type.meta", HudStyle.WINDOW_META_SIZE], ["gaps.list_row", HudStyle.GAP_LIST_ROW], ["gaps.row", HudStyle.GAP_ROW],
		["gaps.gap", HudStyle.GAP], ["gaps.group", HudStyle.GAP_GROUP], ["gaps.column", HudStyle.GAP_COLUMN],
		["radii.round", HudStyle.ROUND], ["hits.hud", HudStyle.HIT], ["hits.window", HudStyle.WINDOW_HIT],
		["hits.close", HudStyle.CLOSE_HIT], ["rows.hud", HudStyle.ROW], ["rows.list", HudStyle.LIST_ROW],
		["rows.list_picture", HudStyle.LIST_ROW_PICTURE], ["margins.window", HudStyle.WINDOW_MARGIN],
		["margins.status", HudStyle.STATUS_PAD], ["outlines.glance", HudStyle.GLANCE_OUTLINE]]
	var unequal: Array = []
	for measure: Array in measures:
		if UiTheme.metric(measure[0]) == null or not is_equal_approx(float(UiTheme.metric(measure[0])), float(measure[1])):
			unequal.append(measure[0])
	check(unequal.is_empty(), "data/ui/metrics.json is HudStyle's measures: %s differ" % [unequal])
	check(int(UiTheme.metric("gaps.wide")) == HudStyle.GAPS[-1], "the widest gap is the scale's last")

	var palette := HudPalette.new()

	# -- Readable apart --
	check(hue_apart(palette.colour(&"hp"), palette.colour(&"mana")) > 0.2 and hue_apart(palette.colour(&"mana"), palette.colour(&"moves")) > 0.2
		and hue_apart(palette.colour(&"hp"), palette.colour(&"moves")) > 0.12, "hit points, mana and moves are apart in hue")
	check(palette.colour(&"text").get_luminance() > 0.75 and palette.colour(&"text_dim").get_luminance() > 0.5
		and palette.colour(&"text").get_luminance() > palette.colour(&"text_dim").get_luminance(), "parchment text over warm grey, both light")
	check(palette.colour(&"surface").r > palette.colour(&"surface").b, "the default ground is warm")

	# -- The project theme holds the default --
	var theme: Theme = ThemeDB.get_project_theme()
	check(theme != null, "the project theme is set (project.godot gui/theme/custom)")
	if theme != null:
		var stale: Array = []
		for variation: StringName in UiTheme.LABEL_VARIATIONS:
			if not theme.has_color(&"font_color", variation) \
					or not near(theme.get_color(&"font_color", variation), palette.colour(UiTheme.LABEL_VARIATIONS[variation])):
				stale.append(variation)
		check(stale.is_empty(), "assets/ui/hud_theme.tres is the default preset (else run tools/hud_theme_bake.gd): %s differ" % [stale])
		check(theme.has_stylebox(&"normal", UiTheme.BUTTON_VARIATION), "the theme has the HUD's button")
		# FEAT.233: the base controls are the palette's, no Godot default grey.
		var unthemed: Array = []
		for pair: Array in [[&"normal", &"Button"], [&"focus", &"Button"], [&"normal", &"OptionButton"], [&"normal", &"MenuButton"],
				[&"normal", &"LineEdit"], [&"focus", &"LineEdit"], [&"tab_selected", &"TabBar"], [&"tab_selected", &"TabContainer"],
				[&"panel", &"TabContainer"], [&"selected", &"Tree"], [&"panel", &"Tree"], [&"selected", &"ItemList"],
				[&"normal", &"CheckBox"], [&"normal", &"CheckButton"], [&"up_background", &"SpinBox"], [&"panel", &"PopupMenu"],
				[&"hover", &"PopupMenu"], [&"separator", &"HSeparator"], [&"separator", &"VSeparator"], [&"grabber", &"VScrollBar"],
				[&"scroll", &"HScrollBar"], [&"embedded_border", &"Window"], [&"panel", &"AcceptDialog"]]:
			if not theme.has_stylebox(pair[0], pair[1]):
				unthemed.append("%s/%s" % [pair[1], pair[0]])
		for type: StringName in UiTheme.CONTROL_TYPES:
			if theme.get_font_size(&"font_size", type) != HudStyle.SMALL_SIZE:
				unthemed.append("%s/font_size" % type)
		check(unthemed.is_empty(), "the base controls are themed at SMALL_SIZE: %s missing" % [unthemed])
		var chosen := theme.get_stylebox(&"tab_selected", &"TabBar") as StyleBoxFlat
		var other := theme.get_stylebox(&"tab_unselected", &"TabBar") as StyleBoxFlat
		check(chosen != null and other != null and chosen.border_width_top > other.border_width_top
			and not chosen.bg_color.is_equal_approx(other.bg_color)
			and not theme.get_color(&"font_selected_color", &"TabBar").is_equal_approx(theme.get_color(&"font_unselected_color", &"TabBar")),
			"a chosen tab differs from the rest in ground, edge and words")
		var pressed := theme.get_stylebox(&"pressed", &"Button") as StyleBoxFlat
		var normal := theme.get_stylebox(&"normal", &"Button") as StyleBoxFlat
		check(pressed != null and normal != null and pressed.border_width_top > normal.border_width_top
			and not pressed.bg_color.is_equal_approx(normal.bg_color)
			and not theme.get_color(&"font_pressed_color", &"Button").is_equal_approx(theme.get_color(&"font_color", &"Button")),
			"a pressed toggle differs from a plain button in ground, edge and words")
		check(theme.has_stylebox(&"focus", UiTheme.BUTTON_VARIATION) and theme.has_stylebox(&"hover_pressed", UiTheme.BUTTON_VARIATION),
			"the HUD's button keeps its own focus and hover-pressed boxes over the themed Button's")
		var popup := theme.get_stylebox(&"panel", &"PopupMenu") as StyleBoxFlat
		check(popup != null and popup.bg_color.is_equal_approx(palette.colour(&"surface_window")), "a menu stands on the window ground")

	# -- Changes --
	var said: Array[int] = [0]
	palette.changed.connect(func() -> void: said[0] += 1)
	check(palette.set_preset(&"gondor") and said[0] == 1, "a preset change says so")
	check(near(palette.colour(&"text"), UiTheme.colour(&"gondor", &"text")), "and its colours are the preset's")
	check(not palette.set_preset(&"neon") and palette.preset == &"gondor", "an unknown preset is refused")
	check(palette.set_token(&"hp", Color.DARK_RED) and near(palette.colour(&"hp"), Color.DARK_RED), "a token can be overridden")
	check(not palette.set_token(&"nonsense", Color.RED), "an unknown token is refused")
	palette.set_preset(UiTheme.DEFAULT)
	check(near(palette.colour(&"hp"), Color.DARK_RED), "an override outlives a preset change")
	var kept: Dictionary = palette.to_settings()
	var again := HudPalette.new()
	again.from_settings(JSON.parse_string(JSON.stringify(kept)))
	check(again.preset == UiTheme.DEFAULT and near(again.colour(&"hp"), Color.DARK_RED), "to_settings() and back, through JSON: %s" % [kept])
	palette.set_side("shadow")
	check(palette.resolved_ornament() == UiTheme.ORNAMENT_SHADOW, "auto ornaments follow Dark Side character side")
	palette.set_side("free")
	check(palette.resolved_ornament() == UiTheme.ORNAMENT_FREE, "auto ornaments follow Free Peoples character side")
	check(palette.set_ornament_mode(&"off") and palette.resolved_ornament() == UiTheme.ORNAMENT_OFF, "ornaments can be switched off")
	var kept_orn: Dictionary = palette.to_settings()
	var again_orn := HudPalette.new()
	again_orn.from_settings(JSON.parse_string(JSON.stringify(kept_orn)))
	check(again_orn.ornament_mode == &"off", "ornament mode survives settings round-trip")
	palette.set_ornament_mode(&"auto")
	palette.clear_token(&"hp")
	check(near(palette.colour(&"hp"), UiTheme.colour(UiTheme.DEFAULT, &"hp")), "an override can be taken back")
	palette.set_preset(&"gondor")
	palette.reset()
	check(palette.preset == UiTheme.DEFAULT and palette.overrides.is_empty(), "reset goes back to the default with no overrides")
	again.from_settings({"preset": "nope", "overrides": {"text": "not a colour", "bogus": "#ffffff", "hp": 3}})
	check(again.preset == UiTheme.DEFAULT and again.overrides.is_empty(), "junk settings are left out")
	again.from_settings({"preset": "charcoal", "overrides": {}})
	check(again.preset == UiTheme.DEFAULT, "a kept \"charcoal\" is the default")
	again.from_settings("a string")
	check(again.preset == UiTheme.DEFAULT, "settings that are not a dictionary give the default")

	# -- Live: a label under a CanvasLayer, and the minimap --
	var layer := CanvasLayer.new()
	root.add_child(layer)
	var label: Label = HudStyle.text("Hurt", HudStyle.SMALL_SIZE, &"text_dim")
	layer.add_child(label)
	var button := Button.new()
	HudStyle.soft_button(button, "Bash")
	layer.add_child(button)
	var map := Minimap.new()
	layer.add_child(map)
	await process_frame
	var live := HudPalette.new()
	live.apply(root)
	map.bind_palette(live)
	check(near(label.get_theme_color(&"font_color"), live.colour(&"text_dim")), "a tinted label shows the palette's colour")
	check(near(button.get_theme_color(&"font_color"), live.colour(&"text")), "a soft button shows the palette's text")
	live.set_preset(&"gondor")
	live.apply(root)
	await process_frame
	check(near(label.get_theme_color(&"font_color"), UiTheme.colour(&"gondor", &"text_dim")),
		"after a palette change the label under a CanvasLayer shows the new colour")
	check(near(button.get_theme_color(&"font_color"), UiTheme.colour(&"gondor", &"text")), "and the button")
	check(near(map.ink(&"map_road"), UiTheme.colour(&"gondor", &"map_road")), "and the minimap draws in it")
	live.reset()
	live.apply(root)
	check(near(label.get_theme_color(&"font_color"), UiTheme.colour(UiTheme.DEFAULT, &"text_dim")), "reset brings the default back")
	# One change of the theme per apply, not one per colour written: every control in the window answers a change of
	# the project theme, and the start's first apply, one change per write, held the boot splash 26 s of the 30 the
	# user waited (2026-10-10, "Starting screen took like half a minute without any progress").
	var project_theme: Theme = ThemeDB.get_project_theme()
	var changes: Array[int] = [0]
	var counter := func() -> void: changes[0] += 1
	project_theme.changed.connect(counter)
	for index: int in range(300):
		layer.add_child(HudStyle.text("Line %d" % index, HudStyle.SMALL_SIZE, &"text"))
	await process_frame
	live.set_preset(&"gondor")
	var started: int = Time.get_ticks_msec()
	live.apply(root)
	var took: int = Time.get_ticks_msec() - started
	project_theme.changed.disconnect(counter)
	check(changes[0] == 1, "an apply is one change of the theme, not one per colour: %d" % changes[0])
	check(not project_theme.is_blocking_signals(), "and the theme gives its changes again afterwards")
	check(near(label.get_theme_color(&"font_color"), UiTheme.colour(&"gondor", &"text_dim")),
		"the colours written while it was held still reach the label")
	print("apply over 300 labels: %d ms" % took)
	live.reset()
	live.apply(root)
	layer.queue_free()

	await swap()

	# -- The pictures --
	var icons := HudIcons.new()
	check(icons.ids_of("skill").size() >= 34 and icons.ids_of("spell").size() >= 73 and icons.ids_of("effect").size() >= 22,
		"the catalogue's skills, spells and effects are all known")
	for word: String in ["bash", "kick", "armour", "shield", "breath of briskness", "poison", "blind", "wounds", "hungry",
			"thirsty", "sanctuary", "cure light", "magic missile", "bleeding"]:
		check(icons.texture(word, "effect" if word in ["poison", "blind", "wounds", "hungry", "thirsty", "bleeding"] else "") != null,
			"a picture for '%s' (%s)" % [word, icons.id_of(word)])
	check(icons.id_of("bash") == "skill.bash" and icons.id_of("shield") == "spell.shield" and icons.id_of("wounds") == "effect.wounded",
		"names find the right kind")
	check(icons.texture("no such thing") == null, "an unknown name has no picture")
	var bash: Texture2D = icons.texture("bash")
	check(bash != null and bash.get_width() <= 128 and bash.get_height() <= 128,
		"the pictures import at most 128 px: %s" % [bash.get_size() if bash != null else "none"])

	# -- The room flow's face is fixed width (FEAT.238) --
	var mono: Font = HudStyle.monospace()
	var narrow: float = mono.get_string_size("i".repeat(80), HORIZONTAL_ALIGNMENT_LEFT, -1, HudStyle.BODY_SIZE).x
	var wide: float = mono.get_string_size("W".repeat(80), HORIZONTAL_ALIGNMENT_LEFT, -1, HudStyle.BODY_SIZE).x
	check(narrow > 0.0 and absf(narrow - wide) < 1.0, "the room flow's face is fixed width: 80 i %.1f px, 80 W %.1f px" % [narrow, wide])
	check(mono.get_font_name() == "JetBrains Mono" and HudStyle.monospace(true).get_font_name() == "JetBrains Mono",
		"the room flow's face ships with the game, Book and Bold: %s" % mono.get_font_name())
	if theme != null:
		check(theme.default_font != null and theme.default_font.get_font_name() == "Fira Sans",
			"the UI default face is Fira Sans: %s" % [theme.default_font.get_font_name() if theme.default_font != null else "none"])
		var title_font: Font = theme.get_font(&"font", &"HudTitle")
		check(title_font != null and title_font.get_font_name().begins_with("Spectral"),
			"titles use Spectral: %s" % [title_font.get_font_name() if title_font != null else "none"])
	var bold: float = HudStyle.monospace(true).get_string_size("W".repeat(80), HORIZONTAL_ALIGNMENT_LEFT, -1, HudStyle.BODY_SIZE).x
	check(absf(bold - wide) < 1.0, "its Bold keeps the 80-column width: %.1f px against %.1f px" % [bold, wide])

	await process_frame
	if not failed:
		print("PASS: the HUD palette: the palette files, the default's constants and theme, changes, settings, live refresh, pictures")
	end_test(1 if failed else 0)

# -- The swap (FEAT.493, THEME.md 5.4): a palette switch leaves nothing in the one before --

## The files whose controls still show the palette they were built in after a switch (FEAT.493 slice 2's run, claude
## -> classic -> claude). THEME.md 5.5 slice 3 moves them to tokens and takes each off this list; the helpers
## (hud_style.gd) are on no list. A file found stale and not listed fails; a listed file found clean is said, to be
## taken off. All but effects_strip.gd also read HudStyle's fixed colour constants (tests/test_hud_style_contract.py,
## fixed_colour_constant, holds their count):
##   console_panel, discovery_section, door_row, info_bar, stats_bar: a label coloured from a constant;
##   target_bar: its pill's ground made once from ink() and kept;
##   effects_strip: its cells painted once from ModeLetters.colour() (ink) and kept, no constant.
const STALE_KNOWN: Array[String] = []

## What the swap reads on a control: its style boxes' grounds and edges, and its words' colours, as resolved.
const SWAP_BOXES: Array[StringName] = [&"panel", &"normal", &"hover", &"pressed", &"disabled", &"background", &"fill"]
const SWAP_FONTS: Array[StringName] = [&"font_color", &"default_color"]

## A colour's red, green and blue, for comparing one with a token's whatever alpha a caller gave it.
func rgb_key(colour: Color) -> String:
	return "%.3f %.3f %.3f" % [colour.r, colour.g, colour.b]

## The colours of `before` that `after` has nowhere: a control showing one after the switch still shows `before`.
func gone_colours(before: Dictionary[StringName, Color], after: Dictionary[StringName, Color]) -> Dictionary[String, StringName]:
	var kept: Dictionary[String, bool] = {}
	for token: StringName in after:
		kept[rgb_key(after[token])] = true
	# A colour Godot's own default theme draws (white words, a focus edge, a TextEdit's ground inside a Tree) says
	# nothing of the palette before, even where a palette has the same.
	for colour: Color in godot_colours():
		kept[rgb_key(colour)] = true
	var gone: Dictionary[String, StringName] = {}
	for token: StringName in before:
		var key: String = rgb_key(before[token])
		if not kept.has(key):
			gone[key] = token
	return gone

## Every colour of Godot's default theme: its colours and its flat boxes' grounds and edges.
func godot_colours() -> Array[Color]:
	var theme: Theme = ThemeDB.get_default_theme()
	var colours: Array[Color] = [Color.WHITE, Color.BLACK]
	for type: StringName in theme.get_type_list():
		for item: StringName in theme.get_color_list(type):
			colours.append(theme.get_color(item, type))
		for item: StringName in theme.get_stylebox_list(type):
			var box := theme.get_stylebox(item, type) as StyleBoxFlat
			if box != null:
				colours.append(box.bg_color)
				colours.append(box.border_color)
	return colours

## [what, Color] for every colour `control` shows that the swap reads.
func shown(control: Control) -> Array:
	var colours: Array = []
	if control is Label or control is Button or control is RichTextLabel or control is LineEdit:
		for item: StringName in SWAP_FONTS:
			if control.has_theme_color(item):
				colours.append([item, control.get_theme_color(item)])
	for item: StringName in SWAP_BOXES:
		if not control.has_theme_stylebox(item):
			continue
		var box := control.get_theme_stylebox(item) as StyleBoxFlat
		if box == null:
			continue
		if box.draw_center and box.bg_color.a > 0.0:
			colours.append([String(item) + " ground", box.bg_color])
		if box.border_width_top > 0 or box.border_width_left > 0:
			colours.append([String(item) + " edge", box.border_color])
	return colours

## The file that built `control`: its own script's, or its nearest scripted parent's.
func owner_file(control: Node) -> String:
	var node: Node = control
	while node != null:
		var script := node.get_script() as Script
		if script != null and script.resource_path.begins_with("res://src/"):
			return script.resource_path.get_file()
		node = node.get_parent()
	return "?"

func collect(folder: String, into: Array[String]) -> void:
	for file: String in DirAccess.get_files_at(folder):
		if file.ends_with(".gd"):
			into.append(folder.path_join(file))
	for sub: String in DirAccess.get_directories_at(folder):
		collect(folder.path_join(sub), into)

## The helpers first, alone (nothing of the HUD): what each makes from a token shows the new palette after a switch.
## Then the whole HUD with every window, switched through every palette file and back to the first: no control may
## show a colour of the palette before, but those of STALE_KNOWN.
func swap() -> void:
	var first: StringName = UiTheme.names()[0]
	var other: StringName = UiTheme.names()[1]
	var palette := HudPalette.new()
	var layer := CanvasLayer.new()
	root.add_child(layer)
	var box: StyleBoxFlat = HudStyle.panel(&"surface_dense", 8.0, true)
	var faded: StyleBoxFlat = HudStyle.panel(&"surface_dense", 8.0, false, 0.5)
	var soft: StyleBoxFlat = HudStyle.soft_panel()
	var label: Label = HudStyle.label("Words", HudStyle.SMALL_SIZE, &"text_dim")
	var titled: Label = HudStyle.help_label("Room", HudStyle.SMALL_SIZE, &"title")
	var dot: Label = HudStyle.status_dot()
	var warned := Button.new()
	HudStyle.soft_button(warned, "Flee")
	HudStyle.tint(warned, &"warning")
	var bare := Button.new()
	HudStyle.bare_button(bare, "×")
	for control: Control in [label, titled, dot, warned, bare]:
		layer.add_child(control)
	await process_frame
	check(near(warned.get_theme_color(&"font_color"), UiTheme.colour(first, &"warning")), "a button tinted `warning` shows it")
	palette.set_preset(other)
	palette.apply(root)
	await process_frame
	var helpers: Array = [["panel()'s ground", box.bg_color, &"surface_dense"], ["panel()'s edge", box.border_color, &"outline"],
		["soft_panel()'s ground", soft.bg_color, &"surface_soft"], ["label()", label.get_theme_color(&"font_color"), &"text_dim"],
		["help_label()", titled.get_theme_color(&"font_color"), &"title"], ["status_dot()", dot.get_theme_color(&"font_color"), &"text_dim"],
		["tint() on a Button", warned.get_theme_color(&"font_color"), &"warning"],
		["bare_button()'s hover ground", (bare.get_theme_stylebox(&"hover") as StyleBoxFlat).bg_color, &"button_hover"]]
	var behind: Array = []
	for helper: Array in helpers:
		if not near(helper[1], UiTheme.colour(other, helper[2])):
			behind.append(helper[0])
	check(behind.is_empty(), "after a switch to %s every helper shows the new palette: %s do not" % [other, behind])
	var thin: Color = UiTheme.colour(other, &"surface_dense")
	check(near(faded.bg_color, Color(thin, 0.5)), "a token ground at a caller's alpha keeps the alpha and takes the new colour")
	palette.reset()
	palette.apply(root)
	await process_frame
	check(near(box.bg_color, UiTheme.colour(first, &"surface_dense")) and near(warned.get_theme_color(&"font_color"),
		UiTheme.colour(first, &"warning")), "and back")
	var both := Button.new()
	HudStyle.soft_button(both, "Door")
	layer.add_child(both)
	HudStyle.tint(both, &"title")
	HudStyle.follow(both, [&"font_color"], func(c: Control) -> Color: return Color(HudStyle.ink(c, &"warning"), 0.5))
	palette.set_preset(other)
	palette.apply(root)
	await process_frame
	check(near(both.get_theme_color(&"font_color"), Color(UiTheme.colour(other, &"warning"), 0.5)),
		"a button tinted and then followed has one colour writer, the last: it shows the follow's colour after a switch")
	HudStyle.tint(both, &"title")
	palette.reset()
	palette.apply(root)
	await process_frame
	check(near(both.get_theme_color(&"font_color"), UiTheme.colour(first, &"title")), "and tinted again, the tint's")
	var runs: Array[int] = [0]
	var flip := Label.new()
	layer.add_child(flip)
	HudStyle.on_theme(flip, func() -> void:
		runs[0] += 1
		flip.add_theme_color_override(&"font_color", Color(randf(), randf(), randf())))
	flip.add_theme_constant_override(&"outline_size", 1)
	check(runs[0] == 1, "a theme writer whose every run writes a new colour runs once for one change, never re-entered: %d runs" % runs[0])
	layer.queue_free()

	root.size = Vector2i(1920, 1080)
	var hud := Hud.new()
	root.add_child(hud)
	var console := ConsolePanel.new()
	hud.attach(console, [] as Array[Control])
	await settle()
	var all: Array[String] = []
	collect("res://src/runtime/hud", all)
	for path: String in all:
		if not FileAccess.get_file_as_string(path).contains("HudStyle.window_ground(self"):
			continue
		var script := load(path) as GDScript
		var window := WindowFrameSmoke.bare_window(script)
		if window == null:
			continue
		window.name = path.get_file().get_basename()
		window.visible = false
		hud.add_popup(window)
	await settle(2)
	var order: Array[StringName] = UiTheme.names()
	order.append(order[0])
	var stale: Dictionary[String, Array] = {}
	for index: int in range(1, order.size()):
		var gone: Dictionary[String, StringName] = gone_colours(UiTheme.palette(order[index - 1]), UiTheme.palette(order[index]))
		hud.palette.set_preset(order[index])
		await settle(2)
		for found: Node in hud.find_children("*", "Control", true, false):
			var control := found as Control
			for what: Array in shown(control):
				var key: String = rgb_key(what[1])
				if gone.has(key):
					var file: String = owner_file(control)
					if not stale.has(file):
						stale[file] = []
					stale[file].append("%s %s: %s's %s (%s -> %s)" % [hud.get_path_to(control), what[0], order[index - 1],
						gone[key], order[index - 1], order[index]])
	var unknown: Array[String] = []
	for file: String in stale:
		if not STALE_KNOWN.has(file):
			unknown.append("%s (%d): %s" % [file, stale[file].size(), stale[file][0]])
	unknown.sort()
	check(unknown.is_empty(), "after a switch no control shows the palette before, but the known files' (STALE_KNOWN):\n  %s"
		% "\n  ".join(unknown))
	var clean: Array[String] = []
	for file: String in STALE_KNOWN:
		if not stale.has(file):
			clean.append(file)
	if not clean.is_empty():
		print("hud_palette_smoke: clean now, take off STALE_KNOWN: %s" % ", ".join(clean))
	var known_found: Array = stale.keys().filter(func(file: String) -> bool: return STALE_KNOWN.has(file))
	known_found.sort()
	print("hud_palette_smoke: the swap's known stale files (THEME.md 5.5 slice 3): %s" % ", ".join(known_found))
	hud.palette.reset()
	await settle()
	hud.queue_free()
	await settle()
