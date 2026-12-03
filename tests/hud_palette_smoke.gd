# tier: fast
extends "res://tests/test_support.gd"

# The HUD's palette service (HudPalette, src/runtime/hud/hud_palette.gd; docs/specs/hud-v1.md §3), synthetic, no map:
#   - the palettes are files (data/ui/themes, UiTheme, FEAT.493); the default is "claude", the user's "Claude" (today's
#     values kept, 2026-12-03); the HUD shows each file's colours exactly;
#   - data/ui/metrics.json holds HudStyle's measures;
#   - HudStyle's and the minimap's constants are the default preset's values, and the project theme
#     (assets/ui/hud_theme.tres, tools/hud_theme_bake.gd) holds the default's variations;
#   - a warning reads apart from a selection (hue), the vitals apart from one another;
#   - preset, override, clear, reset, each saying `changed`; to_settings() and back; junk settings ignored;
#   - a palette change reaches a Label under a CanvasLayer through its variation, and the minimap's ink; an apply is
#     one change of the project theme, however many colours it writes (the boot's 26 s, 2026-10-10);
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
	# -- The palettes are files (FEAT.493, UiTheme) --
	check(UiTheme.DEFAULT == &"claude" and UiTheme.names()[0] == &"claude" and UiTheme.label(&"claude") == "Claude",
		"the default palette is the user's \"Claude\", first: %s" % [UiTheme.names()])
	check(UiTheme.names().has(&"classic") and UiTheme.problems().is_empty(), "every game palette loads: %s" % [UiTheme.problems()])
	check(UiTheme.known(&"charcoal") == &"claude" and UiTheme.known(&"neon") == &"", "a former name finds its file")
	# The HUD resolves, token for token, what each file says: read here from the file itself, apart from the loader.
	var schema: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(UiTheme.TOKENS_PATH))
	for which: StringName in UiTheme.names():
		var file: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(UiTheme.GAME_THEMES.path_join(String(which) + ".json")))
		var shown := HudPalette.new()
		shown.set_preset(which)
		var differ: Array = []
		for token: String in schema["tokens"]:
			if shown.colour(StringName(token)) != UiTheme.parse_colour(file["tokens"][token]):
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

	# -- The constants are the default's --
	var palette := HudPalette.new()
	var pairs: Array = [[HudStyle.TEXT, &"text"], [HudStyle.DIM, &"text_dim"], [HudStyle.TITLE, &"title"],
		[HudStyle.WARNING, &"warning"], [HudStyle.DANGER, &"danger"], [HudStyle.ACCENT, &"accent"],
		[HudStyle.GROUND, &"surface"], [HudStyle.DENSE, &"surface_dense"], [HudStyle.EDGE, &"outline"],
		[HudStyle.SOFT, &"surface_soft"], [HudStyle.FAINT, &"surface_faint"],
		[Minimap.ROAD, &"map_road"], [Minimap.WALL, &"map_wall"], [Minimap.SHOP, &"map_shop"], [Minimap.GUILD, &"map_guild"],
		[Minimap.NAME, &"map_name"], [Minimap.BODY, &"map_body"], [Minimap.GHOST, &"map_ghost"],
		[Minimap.ONE_WAY, &"map_one_way"], [Minimap.BEHIND, &"map_behind"], [Minimap.GROUP_LEADER_COLOUR, &"map_leader"],
		[Minimap.WATERS["WATER"], &"map_water"], [Minimap.WATERS["SHALLOW"], &"map_shallow"],
		[Minimap.WATERS["RAPIDS"], &"map_rapids"], [Minimap.WATERS["UNDERWATER"], &"map_underwater"]]
	var off: Array = []
	for pair: Array in pairs:
		if not near(pair[0], palette.colour(pair[1])):
			off.append(pair[1])
	check(off.is_empty(), "HudStyle's and Minimap's constants are the default preset's: %s differ" % [off])

	# -- Readable apart --
	check(hue_apart(palette.colour(&"warning"), palette.colour(&"accent")) > 0.04
		and absf(palette.colour(&"warning").s - palette.colour(&"accent").s) > 0.1,
		"a warning reads apart from a selection: hues %.3f and %.3f" % [palette.colour(&"warning").h, palette.colour(&"accent").h])
	check(hue_apart(palette.colour(&"hp"), palette.colour(&"mana")) > 0.2 and hue_apart(palette.colour(&"mana"), palette.colour(&"moves")) > 0.2
		and hue_apart(palette.colour(&"hp"), palette.colour(&"moves")) > 0.12, "hit points, mana and moves are apart in hue")
	check(palette.colour(&"text").get_luminance() > 0.75 and palette.colour(&"text_dim").get_luminance() > 0.5
		and palette.colour(&"text").get_luminance() > palette.colour(&"text_dim").get_luminance(), "parchment text over warm grey, both light")
	check(palette.colour(&"surface").r > palette.colour(&"surface").b, "the ground is warm charcoal, not cool grey")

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
	check(palette.set_preset(&"classic") and said[0] == 1, "a preset change says so")
	check(near(palette.colour(&"text"), UiTheme.colour(&"classic", &"text")), "and its colours are the preset's")
	check(not palette.set_preset(&"neon") and palette.preset == &"classic", "an unknown preset is refused")
	check(palette.set_token(&"hp", Color.DARK_RED) and near(palette.colour(&"hp"), Color.DARK_RED), "a token can be overridden")
	check(not palette.set_token(&"nonsense", Color.RED), "an unknown token is refused")
	palette.set_preset(&"claude")
	check(near(palette.colour(&"hp"), Color.DARK_RED), "an override outlives a preset change")
	var kept: Dictionary = palette.to_settings()
	var again := HudPalette.new()
	again.from_settings(JSON.parse_string(JSON.stringify(kept)))
	check(again.preset == &"claude" and near(again.colour(&"hp"), Color.DARK_RED), "to_settings() and back, through JSON: %s" % [kept])
	palette.clear_token(&"hp")
	check(near(palette.colour(&"hp"), UiTheme.colour(&"claude", &"hp")), "an override can be taken back")
	palette.set_preset(&"classic")
	palette.reset()
	check(palette.preset == &"claude" and palette.overrides.is_empty(), "reset goes back to the default with no overrides")
	again.from_settings({"preset": "nope", "overrides": {"text": "not a colour", "bogus": "#ffffff", "hp": 3}})
	check(again.preset == &"claude" and again.overrides.is_empty(), "junk settings are left out")
	again.from_settings({"preset": "charcoal", "overrides": {}})
	check(again.preset == &"claude", "a kept \"charcoal\" (before the palettes were files) is Claude")
	again.from_settings("a string")
	check(again.preset == &"claude", "settings that are not a dictionary give the default")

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
	live.set_preset(&"classic")
	live.apply(root)
	await process_frame
	check(near(label.get_theme_color(&"font_color"), UiTheme.colour(&"classic", &"text_dim")),
		"after a palette change the label under a CanvasLayer shows the new colour")
	check(near(button.get_theme_color(&"font_color"), UiTheme.colour(&"classic", &"text")), "and the button")
	check(near(map.ink(&"map_road"), UiTheme.colour(&"classic", &"map_road")), "and the minimap draws in it")
	live.reset()
	live.apply(root)
	check(near(label.get_theme_color(&"font_color"), HudStyle.DIM), "reset brings the default back")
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
	live.set_preset(&"classic")
	var started: int = Time.get_ticks_msec()
	live.apply(root)
	var took: int = Time.get_ticks_msec() - started
	project_theme.changed.disconnect(counter)
	check(changes[0] == 1, "an apply is one change of the theme, not one per colour: %d" % changes[0])
	check(not project_theme.is_blocking_signals(), "and the theme gives its changes again afterwards")
	check(near(label.get_theme_color(&"font_color"), UiTheme.colour(&"classic", &"text_dim")),
		"the colours written while it was held still reach the label")
	print("apply over 300 labels: %d ms" % took)
	live.reset()
	live.apply(root)
	layer.queue_free()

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
	check(mono.get_font_name() == "DejaVu Sans Mono" and HudStyle.monospace(true).get_font_name() == "DejaVu Sans Mono",
		"the room flow's face ships with the game, Book and Bold: %s" % mono.get_font_name())
	var bold: float = HudStyle.monospace(true).get_string_size("W".repeat(80), HORIZONTAL_ALIGNMENT_LEFT, -1, HudStyle.BODY_SIZE).x
	check(absf(bold - wide) < 1.0, "its Bold keeps the 80-column width: %.1f px against %.1f px" % [bold, wide])

	await process_frame
	if not failed:
		print("PASS: the HUD palette: the palette files, the default's constants and theme, changes, settings, live refresh, pictures")
	end_test(1 if failed else 0)
