# tier: fast
extends "res://tests/test_support.gd"

# The bottom bars (TODO 11.7, second pass; HUD v1, docs/specs/hud-v1.md §2), synthetic: the world scene with no
# map and a link that says it is attached and driving and records what would have been sent, fed
# MUME's GMCP and MMapper's packages by hand. That nothing shows while no character is in the game;
# that in the game the twelve square skill and spell cells stand in the middle of the screen on the bottom inset,
# between the log and the lower right, the fight line over them (HUD v1), with the group kept above them, the large
# map centred at 85% of the screen, and in the lower right, right-aligned and bottom up, the system strip, the
# settings' row, the stats and the effects, the switches being the prompt's flags in the console's command row
# (tests/status_line_smoke.gd has the rows' own checks); that OB, DB and PB come from MMapper.Char.Stat, drawn fully
# while fresh, with the mood, the spellcasting effort and the alertness on their own row under them (the wimpy has
# no cell; TODO 8.5; each pill's clicks are tests/badges_smoke.gd's); that a switch is its bare word, the faintest until GMCP Char.Vitals says it and
# then coloured by its state (on, blocked, off), and a click sends MUME's own command without flipping it,
# faded until the next Char.Vitals carrying the key or five seconds; that Ride sends lead while riding
# and bare ride once down; that a click on a figure sends `stat`, the effort's menu's choices send
# `change spellcasting`, and a click on the mood or the effort swaps it (two clicks or a right click open a menu); that the effect bubbles come from the player's own Group member and the last
# stat (hungry, thirsty, wounds counted); that the fight line comes up centred in a fight with the
# opponent's name, what to type for it, MUME's word for its health and its state, with "Space: Flee"
# and "F1: Hit" and no key list; that the skill and spell buttons (the character's own, from a `prac` table fed here) send `bash
# 2.orc`, `cast 'magic missile' 2.orc` and `cast 'armour'`; that a tell received floats on the left
# and the player's own does not; and that leaving the game hides the fight line, the switches and the effects (the
# cells and the figures stand out of the game too, since HUD v1's second round) and forgets the modes.
#
#   ./run.sh --headless --script tests/bottom_bars_smoke.gd

var failed: bool = false
var app: Node3D
var link: OfflineLink

func _initialize() -> void:
	call_deferred("run")

## A press and release in the middle of a control, as the mouse would give it.
## A press on a control as the engine hands it to its gui_input.
static func press(button: MouseButton, double: bool = false) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = true
	event.double_click = double
	return event

func click(control: Control, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	# The containers sort their children a frame after a text changes: aim at where it stands now.
	await settle(2)
	var point: Vector2 = root.get_final_transform() * control.get_global_rect().get_center()
	var down := InputEventMouseButton.new()
	down.position = point
	down.global_position = point
	down.button_index = button
	down.button_mask = MOUSE_BUTTON_MASK_RIGHT if button == MOUSE_BUTTON_RIGHT else MOUSE_BUTTON_MASK_LEFT
	down.pressed = true
	Input.parse_input_event(down)
	await settle(1)
	var up: InputEventMouseButton = down.duplicate()
	up.button_mask = 0
	up.pressed = false
	Input.parse_input_event(up)
	await settle(2)

## What was sent since `from`.
func sent_since(from: int) -> Array[String]:
	return link.sent.slice(from)

func run() -> void:
	# Wide enough for the action block with four skills and four spells to stand whole between the log and the lower
	# right, and for the figures' row to keep its names (StatsBar.fit()); 1280 logical is measured further down.
	root.size = Vector2i(2200, 800)
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	link = OfflineLink.new()
	app.link.free()
	app.link = link
	root.add_child(app)
	await settle(5)
	var hud: Hud = app.hud
	var stats: StatsBar = hud.stats
	var target: TargetBar = hud.target
	var modes: ModeLetters = hud.modes
	# The fight line's key hints below are checked with the function keys as they were (F1 kill, F4 assist, F9
	# rescue): the "classic" preset, since HUD v1 round 3 gives F1-F12 to the twelve cells.
	hud.bindings.lay([], "classic")

	# -- Out of the game --
	# HUD v1's second round (the user, 2026-10-10: "Do show skills, log window, stat window, buttons etc. ... default is
	# as in the game"): the cells and the figures stand out of the game too; the fight line and the switches do not.
	check(stats.visible and hud.skill_buttons.visible and not target.visible and not modes.visible,
		"while MUME has sent nothing of a character the cells and the figures stand, as in the game; no fight line, no switches")

	# -- In the game, no fight --
	# The character's `prac` table, as MMapper publishes it: the slots show its skills and spells (four of each here,
	# as wide as the placeholder's were, for the layout checks below).
	link.feed([[Protocol.MMAPPER_CHAR_SKILLS, {"sessionsLeft": 3, "complete": true, "paged": false, "rows": [
		{"name": "Bash", "knowledge": "Fair", "class": "Warrior"}, {"name": "Kick", "knowledge": "Good", "class": "Warrior"},
		{"name": "Rescue", "knowledge": "Average", "class": "Warrior"}, {"name": "Escape", "knowledge": "Poor", "class": "Thief"},
		{"name": "Parry", "knowledge": "Fair", "class": "Warrior"},
		{"name": "Magic missile", "knowledge": "Superb", "class": "Magic User", "mana": 10, "casting": "Very short"},
		{"name": "Chill touch", "knowledge": "Good", "class": "Magic User", "mana": 15, "casting": "Very short"},
		{"name": "Cure light", "knowledge": "Average", "class": "Cleric", "mana": 12, "casting": "Very short"},
		{"name": "Armour", "knowledge": "Good", "class": "Magic User", "mana": 30, "casting": "Very short"}]}]])
	link.feed([ProtocolFrames.char_status_vars({"name": "Tester", "level": 10})])
	link.feed([ProtocolFrames.char_vitals({"hp": 90, "maxhp": 100, "mana": 40, "maxmana": 50, "mp": 80, "maxmp": 90})])
	await settle(4)
	check(stats.visible and modes.visible and hud.skill_buttons.visible and hud.spell_buttons.visible and hud.bars.visible,
		"the stats block, the mode letters and the skill and spell buttons show once the character is in the game")
	check(not target.visible, "and the fight line does not, with no fight and no target")
	var console: ConsolePanel = app.console
	var right_edge: float = hud.screen.x - Hud.EDGE_PAD
	check(absf(hud.bars.get_rect().end.y - (hud.screen.y - Hud.BOTTOM_INSET)) < 0.5 and hud.bars.position.x >= console.get_rect().end.x
		and hud.bars.get_rect().end.x <= stats.get_global_rect().position.x and not hud.bars.get_rect().intersects(console.get_rect()),
		"the bars stand on the bottom inset, between the log and the lower right: %s by %s" % [hud.bars.get_rect(), console.get_rect()])
	# HUD v1: bottom up, the system strip on the bottom inset, the settings' row (Hud.mode_row) over it, the figures over
	# those; the switches are the prompt's flags in the console's command row (slice 5).
	var settings_at: Rect2 = hud.mode_row.get_global_rect()
	var system_at: Rect2 = hud.system.get_global_rect()
	check(absf(stats.get_global_rect().end.x - right_edge) < 0.5 and absf(settings_at.end.x - right_edge) < 0.5 and absf(system_at.end.x - right_edge) < 0.5
		and absf(system_at.end.y - (hud.screen.y - Hud.EDGE_PAD * 0.5)) < 0.5
		and settings_at.end.y <= system_at.position.y
		and absf(stats.get_global_rect().end.y - (settings_at.position.y - Hud.STATUS_GUTTER * 2.0 - 1.0)) < 0.5
		and hud.stats_rule.visible and hud.stats_rule.get_global_rect().position.y >= stats.get_global_rect().end.y
		and hud.stats_rule.get_global_rect().end.y <= settings_at.position.y,
		"the stats, a thin rule, the settings over the alias row (where the equipment buttons stood) over the system strip on the bottom inset, right-aligned: %s, %s, %s on %s" % [stats.get_global_rect(), settings_at, system_at, hud.screen])
	check(console.is_ancestor_of(modes) and console.get_global_rect().encloses(modes.get_global_rect())
		and modes.get_global_rect().end.x <= console.input.get_global_rect().position.x + 0.5,
		"the switches in the command row, inside the console, left of the input: %s" % modes.get_global_rect())
	check(absf(hud.fight_row.get_global_rect().get_center().x - hud.screen.x * 0.5) < 2.0,
		"the skill and spell buttons in the middle: %s" % hud.fight_row.get_global_rect())
	check(absf(stats.get_global_rect().size.y - Hud.STATUS_HEIGHT) < 0.5, "the stats are one line: %s" % stats.get_global_rect())
	check((hud.group.get_rect().end.y <= hud.bars.position.y and hud.group.position.x >= hud.frame.get_rect().end.x) or not hud.group.visible,
		"the group, right of the player's frame at the top, stops above them")
	hud.set_map_large(true)
	await settle(2)
	# The large map no longer stops above the bars: the user asked for it at 85% of both viewport dimensions, centred,
	# whatever panels are open (d4aff3d3, 2026-10-05), so it covers the bars while it is open.
	var big := hud.minimap.get_rect()
	check(absf(big.size.x - hud.screen.x * 0.85) < 1.0 and absf(big.size.y - hud.screen.y * 0.85) < 1.0
		and absf(big.get_center().x - hud.screen.x * 0.5) < 1.0 and absf(big.get_center().y - hud.screen.y * 0.5) < 1.0,
		"and the large map is centred at 85%% of the screen: %s on %s" % [big, hud.screen])
	hud.set_map_large(false)
	await settle(2)

	# -- The figures and the manner --
	for figure: String in StatsBar.FIGURES:
		var label: Button = stats.figure_cells[figure]
		check(label.text == figure.to_upper() and (stats.figure_values[figure] as Label).text == "—" and stats.figure_text(figure) == "%s —" % figure.to_upper()
			and is_equal_approx(label.modulate.a, StatsBar.ALPHA_OLD),
			"%s unknown, faint, until a stat" % figure.to_upper())
	var badges: ModeBadges = stats.badges
	# Since abb2bbe40 (display defaults and mode colours, as tests/status_line_smoke.gd checks): before MUME says
	# anything the mood reads aggressive and the casting normal. The alertness ("paranoid") is not drawn since the
	# user's first live play-test (2026-10-16).
	check(badges.mood.text == "aggressive" and stats.effort.text == "normal" and not badges.alertness.visible and not badges.wimpy.visible,
		"the display defaults while nothing is said (bare words since round 3), no alertness: %s %s"
		% [badges.mood.text, stats.effort.text])
	link.feed([ProtocolFrames.char_stat({"ob": 60, "db": -5, "pb": 55, "armour": 66, "wimpy": 20, "mood": "wimpy",
		"affects": [], "wounds": []})])
	stats.refresh()
	check(stats.figure_text("ob") == "OB 60" and stats.figure_text("db") == "DB -5" and (stats.figure_values["db"] as Label).text == "-5"
		and stats.figure_text("pb") == "PB 55", "OB, DB and PB from MMapper.Char.Stat")
	check(is_equal_approx((stats.figure_cells["ob"] as Button).modulate.a, StatsBar.ALPHA_FRESH), "drawn fully while fresh")
	check(StatsBar.figure_alpha(StatsBar.FRESH + 1.0) == StatsBar.ALPHA_AGING and StatsBar.figure_alpha(StatsBar.STALE + 1.0) == StatsBar.ALPHA_OLD,
		"fainter after two minutes, faint after ten")
	check(stats.tooltip_text.is_empty() and stats.describe().contains("OB: from stat/info"),
		"no tooltip, describe() says where and when: %s" % stats.describe())
	check(badges.mood.visible and badges.mood.text == "wimpy",
		"the mood from the stat, while Char.Vitals has none: %s" % badges.mood.text)
	check(not badges.show_wimpy and not badges.wimpy.visible and badges.wimpy_text() == "Flee <20 · 22%" and not badges.alertness.visible
		and stats.effort.text == "normal", "the wimpy from the stat, as a share of the hit points now, kept off the line: %s" % badges.wimpy_text())
	link.feed([ProtocolFrames.char_vitals({"mood": "normal", "spell-effort": "quick", "alertness": "paranoid"})])
	stats.refresh()
	check(badges.mood.text == "normal" and not badges.alertness.visible and stats.effort.visible
		and badges.mood.get_theme_color("font_color") == HudStyle.ink(null, &"mood_normal")
		and stats.effort.text == "quick" and stats.effort.get_theme_color("font_color") == HudStyle.ink(null, &"danger"),
		"the mood and the effort in MUME's bare words, normal green, quick red (abb2bbe40; the user, 2026-11-12, FIX.453); paranoid not drawn: %s %s" % [badges.mood.text, stats.effort.text])
	link.feed([ProtocolFrames.char_vitals({"mood": "prudent", "spell-effort": "normal", "alertness": "normal"})])
	stats.refresh()
	await settle(2)
	check(badges.mood.text == "prudent" and not badges.alertness.visible and stats.effort.visible
		and stats.effort.text == "normal" and badges.mood.get_global_rect().end.x <= stats.effort.get_global_rect().position.x
		and absf(stats.effort.get_global_rect().end.x - right_edge) < 0.5,
		"Char.Vitals' own words, the mood then the effort, ending at the right edge: %s %s" % [badges.mood.text, stats.effort.text])
	await settle(3)
	check(absf(stats.get_global_rect().size.y - Hud.STATUS_HEIGHT) < 0.5 and absf(stats.get_global_rect().end.x - right_edge) < 0.5,
		"the row is still one line with every word said, right-aligned: %s" % stats.get_global_rect())
	# HUD v1: the settings are their own row (StatsBar.split_modes()), the effort's cell among them.
	check(badges == hud.mode_row and badges.get_global_rect().encloses(stats.effort.get_global_rect()) and badges.get_global_rect().encloses(badges.mood.get_global_rect())
		and absf(badges.get_global_rect().size.y - Hud.STATUS_HEIGHT) < 0.5,
		"the settings' cells inside their own one-line row: %s" % badges.get_global_rect())

	# -- A figure reads them again; the menu: sent, not flipped --
	var mark: int = link.sent.size()
	await click(stats.figure_cells["ob"])
	check(sent_since(mark) == ["stat"] and stats.waiting(StatsBar.STAT) and not stats.menu.visible,
		"a click on a figure sends stat and opens no menu: %s" % [sent_since(mark)])
	stats.pending.clear()
	stats.refresh()
	check(stats.menu.item_count == CharModes.SPELL_EFFORTS.size() + 1, "the menu is spellcasting's alone: %d items" % stats.menu.item_count)
	mark = link.sent.size()
	stats.menu.id_pressed.emit(StatsBar.EFFORT_ID + CharModes.SPELL_EFFORTS.find("fast"))
	check(sent_since(mark) == ["change spellcasting fast"] and stats.waiting("spell-effort"),
		"a spellcasting choice sends change spellcasting, and waits: %s" % [sent_since(mark)])
	link.feed([ProtocolFrames.char_vitals({"spell-effort": "fast"})])
	stats.refresh()
	check(stats.effort.text == "fast" and stats.effort.visible and not stats.waiting("spell-effort"), "until MUME says so: %s" % stats.effort.text)
	stats.effort.gui_input.emit(press(MOUSE_BUTTON_RIGHT))
	check(stats.menu.visible, "a right click on the effort opens the menu too")
	stats.menu.hide()
	mark = link.sent.size()
	stats.effort.gui_input.emit(press(MOUSE_BUTTON_LEFT))
	check(stats.menu.visible and sent_since(mark).is_empty(), "and so does one click (round 3: clickable and selectable), sending nothing")
	stats.menu.hide()
	mark = link.sent.size()
	badges.mood.gui_input.emit(press(MOUSE_BUTTON_LEFT))
	var mood_menu_shown: bool = badges.mood_menu.visible
	badges.mood_menu.hide()
	check(mood_menu_shown and sent_since(mark).is_empty() and not stats.menu.visible, "one click on the mood opens the menu of moods and sends nothing: %s" % [sent_since(mark)])
	badges.mood_menu.id_pressed.emit(CharModes.MOODS.find("wimpy"))
	check(sent_since(mark) == ["change mood wimpy"] and badges.waiting("mood") and badges.mood.text == "prudent" and badges.mood.modulate.a < 1.0,
		"a choice in it sends that mood, and waits: %s" % [sent_since(mark)])
	link.feed([ProtocolFrames.char_vitals({"mood": "normal"})])
	stats.refresh()
	check(badges.mood.text == "normal" and not badges.waiting("mood"), "and the mood follows Char.Vitals")
	mark = link.sent.size()
	badges.mood.gui_input.emit(press(MOUSE_BUTTON_RIGHT))
	mood_menu_shown = badges.mood_menu.visible
	badges.mood_menu.hide()
	check(mood_menu_shown and sent_since(mark).is_empty(), "a right click opens it too: %s" % [sent_since(mark)])
	badges.mood_menu.id_pressed.emit(CharModes.MOODS.find("prudent"))
	check(sent_since(mark) == ["change mood prudent"], "a choice in it sends that mood: %s" % [sent_since(mark)])
	link.feed([ProtocolFrames.char_vitals({"mood": "aggressive"})])
	stats.refresh()
	check(badges.mood.get_theme_color("font_color") == HudStyle.ink(null, &"danger") and badges.mood.get_theme_stylebox("normal") is StyleBoxFlat,
		"an aggressive mood is highlighted in red (abb2bbe40; the user, 2026-11-12, FIX.453)")
	mark = link.sent.size()
	await click(badges.alertness)
	badges.press_wimpy()
	check(sent_since(mark) == ["change wimpy 20"], "the hidden alertness takes no click, the wimpy goes by its press: %s" % [sent_since(mark)])
	link.feed([ProtocolFrames.char_vitals({"alertness": "normal"})])

	# -- The switches: unknown, then sent without flipping --
	var sneak: Button = modes.buttons["S"]
	var swim: Button = modes.buttons["W"]
	var climb: Button = modes.buttons["C"]
	var ride: Button = modes.buttons["R"]
	for letter: String in ["R", "C", "W", "S"]:
		var button: Button = modes.buttons[letter]
		check(button.text == str(ModeLetters.LETTERS[letter][2]) and button.get_theme_color("font_color") == ModeLetters.colour(null, "") and button.tooltip_text.is_empty(),
			"%s unknown until Char.Vitals says it, with no tooltip" % button.text)
	check(not (modes.buttons["H"] as Button).visible, "Hidden only while hidden")
	check(sneak.focus_mode == Control.FOCUS_NONE and sneak.mouse_filter == Control.MOUSE_FILTER_STOP,
		"the switches take the mouse, never the keyboard")
	mark = link.sent.size()
	await click(sneak)
	check(sent_since(mark) == ["sneak"], "a click on Sneak sends sneak: %s" % [sent_since(mark)])
	check(sneak.text == "S" and sneak.get_theme_color("font_color") == ModeLetters.colour(null, "") and modes.waiting("sneak") and sneak.disabled and sneak.modulate.a < 1.0,
		"and does not flip it: it waits for MUME, faded")
	mark = link.sent.size()
	await click(sneak)
	check(sent_since(mark).is_empty(), "a second click while it waits sends nothing")
	link.feed([ProtocolFrames.char_vitals({"sneak": "S", "swim": false, "climb": "c"})])
	modes.refresh()
	check(sneak.text == "S" and sneak.get_theme_color("font_color") == ModeLetters.colour(null, "on") and not modes.waiting("sneak") and not sneak.disabled,
		"MUME's answer shows it, bright, and it waits no more")
	check(swim.text == "W" and swim.get_theme_color("font_color") == ModeLetters.colour(null, "off") and climb.text == "C" and climb.get_theme_color("font_color") == ModeLetters.colour(null, "on"),
		"swim off, grey; any climbing (c here) a plain Climb in the on colour, the modes not told apart (the user, 2026-09-30)")
	link.feed([ProtocolFrames.char_vitals({"sneak": "s"})])
	modes.refresh()
	check(sneak.text == "S" and sneak.get_theme_color("font_color") == ModeLetters.colour(null, "partial"), "a small s is sneaking that cannot just now")
	link.feed([ProtocolFrames.char_vitals({"sneak": null})])
	modes.refresh()
	check(sneak.text == "S" and sneak.get_theme_color("font_color") == ModeLetters.colour(null, "off"), "and null is off")

	mark = link.sent.size()
	await click(swim)
	check(sent_since(mark) == ["swim"] and modes.waiting("swim"), "Swim sends swim and waits")
	(modes.pending["swim"] as Dictionary)["at"] = modes.now() - ModeLetters.AWAIT_SECONDS - 1.0
	modes.refresh()
	check(not modes.waiting("swim") and not swim.disabled and swim.get_theme_color("font_color") == ModeLetters.colour(null, "off"),
		"with no answer in five seconds it shows what MUME last said again")
	mark = link.sent.size()
	await click(climb)
	check(sent_since(mark) == ["climb"] and climb.text == "C" and climb.get_theme_color("font_color") == ModeLetters.colour(null, "on"), "Climb sends plain climb")
	link.feed([ProtocolFrames.char_vitals({"climb": null})])
	modes.refresh()
	check(climb.text == "C" and climb.get_theme_color("font_color") == ModeLetters.colour(null, "off") and not modes.waiting("climb"),
		"and the next Char.Vitals shows where it went: null is off")

	mark = link.sent.size()
	await click(ride)
	check(sent_since(mark).is_empty(), "Ride sends nothing while not riding")
	link.feed([ProtocolFrames.char_vitals({"ride": true, "mount-moves": "slow", "hidden": true})])
	modes.refresh()
	check(ride.get_theme_color("font_color") == ModeLetters.colour(null, "on") and ride.tooltip_text.is_empty()
		and ride.text == "R" and KeyHints.hint_of(ride) == "ride · mount slow" and KeyHints.hint_of(modes.buttons["H"]) == "hidden" and (modes.buttons["H"] as Button).visible,
		"riding lights Ride, its hint the word and the mount's moves; hiding shows Hidden")
	mark = link.sent.size()
	await click(ride)
	check(sent_since(mark) == ["lead"] and modes.waiting("ride"), "and Ride then sends lead (the user, 2026-10-01): %s" % [sent_since(mark)])
	link.feed([ProtocolFrames.char_vitals({"ride": false})])
	modes.refresh()
	mark = link.sent.size()
	await click(ride)
	check(sent_since(mark) == ["ride"] and ride.get_theme_color("font_color") == ModeLetters.colour(null, "off"),
		"down with the mount following, Ride sends bare ride: %s" % [sent_since(mark)])
	link.feed([ProtocolFrames.char_vitals({"ride": true})])
	modes.refresh()
	await settle(3)
	check(not target.visible, "riding alone does not bring up the fight line")

	# -- Effects --
	check(hud.effects.trouble_words().is_empty(), "no trouble on the status line while nothing troubles the character")
	link.feed([ProtocolFrames.group_set([{"id": 1, "name": "Tester", "type": "you", "hungry": true, "blind": false}])])
	link.feed([ProtocolFrames.char_stat({"ob": 60, "db": -5, "pb": 55, "condition": ["thirsty"], "affects": [],
		"wounds": ["a light wound at the head (clean)", "a deep wound at the leg (clean)"]})])
	hud.effects.refresh()
	await settle(2)
	# The troubles were bubbles in the band's right corner; since 2026-10-02 they are words at the right end of the
	# effects strip (tests/effects_strip_smoke.gd), read from the same source (EffectBubbles); in HUD v1 the strip
	# stands right-aligned above the figures.
	var troubles: PackedStringArray = hud.effects.trouble_words()
	var sources: Dictionary = hud.effects.flags.current()
	check(hud.effects.visible and "Hungry" in troubles and str(sources.get("hungry", "")).contains("group"), "hungry from the player's own group member")
	check("Thirsty" in troubles and str(sources.get("thirsty", "")).contains("stat"), "thirsty from the last stat")
	check(not "Blind" in troubles and not sources.has("blind"), "a false affect has no word")
	check("Wounds 2" in troubles and str(sources.get("wounds", "")).contains("deep wound at the leg"), "the wounds counted, each listed by the source")
	var wounds_cell: Button = hud.effects.trouble_cells["wounds"]
	check(hud.effects.get_parent() == hud.base and hud.corner.get_child_count() == 0 and not hud.corner.visible
		and absf(hud.effects.get_global_rect().end.y - (hud.stats.get_global_rect().position.y - Hud.STATUS_GUTTER * 4.0)) < 0.5
		and absf(hud.effects.get_global_rect().end.x - right_edge) < 0.5
		and absf(wounds_cell.get_global_rect().end.x - right_edge) < 1.0,
		# (No longer "under the switches": since HUD v1 slice 5 they stand in the console's command row.)
		"right-aligned above the figures; the band's right corner is empty: %s" % wounds_cell.get_global_rect())

	# -- A fight --
	link.feed([ProtocolFrames.room_chars_set([
		{"id": 7, "name": "a big orc", "type": "npc", "position": "resting"},
		{"id": 8, "name": "a big orc", "type": "npc", "fighting": "you"},
	])])
	var occupants: RoomOccupants = app.occupants
	if not occupants.views.has(8):
		# No map, so no room for the crowd to stand in: build it where the viewer is.
		occupants.set_viewer(Vector3.ZERO, Vector3(0.0, 0.0, -1.0), true, Rect2())
		occupants.rebuild()
	link.feed([ProtocolFrames.char_vitals({"opponent": "a big orc", "opponent-hits": "hurt", "position": "fighting"})])
	await settle(4)
	check(target.visible and hud.bars.visible, "the fight line comes up in a fight")
	check(absf(hud.fight_row.get_global_rect().get_center().x - hud.screen.x * 0.5) < 2.0
		and absf(hud.fight_row.get_global_rect().end.y - hud.bars.get_rect().end.y) < 1.0,
		"in the middle of the screen, on the bottom line: %s" % hud.fight_row.get_global_rect())
	# HUD v1: the fight line stands over the twelve cells, the skills' six first and the spells' six after them.
	var cells_at: Rect2 = hud.cell_row.get_global_rect()
	check(target.get_global_rect().end.y <= cells_at.position.y + 0.5 and (hud.skill_buttons.get_global_rect().end.y <= hud.spell_buttons.get_global_rect().position.y if hud.cell_row.vertical
			else hud.skill_buttons.get_global_rect().end.x <= hud.spell_buttons.get_global_rect().position.x)
		and cells_at.encloses(hud.skill_buttons.get_global_rect()) and cells_at.encloses(hud.spell_buttons.get_global_rect()),
		"the line over the cells, the skills first and the spells after them: %s over %s" % [target.get_global_rect(), cells_at])
	check(target.flee.text == "Flee" and target.hit.text == "Hit" and KeyHints.hint_of(target.flee) == TargetBar.ESCAPE_TEXT % "Space"
		and KeyHints.hint_of(target.hit) == "F1", "the buttons are their words, their keys from the key table are their hints: %s %s"
		% [KeyHints.hint_of(target.flee), KeyHints.hint_of(target.hit)])
	check(target.assist.text == "Assist" and target.assist.disabled and not target.buffer.visible,
		"Assist with nobody to name is disabled, and no buffer is said")
	check(not target.row.get_children().any(func(child: Node) -> bool: return child is Label and (child as Label).text.contains("F10")),
		"and no list of keys")
	# Step 2b: beside Hit stand the very words a press sends.
	check(target.target.text == "Big orc" and target.word.text == "kill 2.orc" and target.word.visible,
		"naming the opponent and the words Hit sends: %s %s" % [target.target.text, target.word.text])
	check(target.health.visible and target.health.known and target.health.word == "Hurt",
		"its health as MUME's word: %s" % target.health.word)
	# In steps (FIX.137): six red segments, Hurt filling four, not a hatched estimate in the danger colour.
	check(not target.health.estimated and target.health.segments == TargetMarker.SEGMENTS
		and is_equal_approx(target.health.target, 4.0 / 6.0) and not target.health.danger,
		"in six steps, Hurt four of them: %.3f" % target.health.target)
	check(target.state.text == "Fighting you" and target.fight.text == "Pinned",
		"its state from Room.Chars, and the player pinned: %s / %s" % [target.state.text, target.fight.text])
	mark = link.sent.size()
	# Since TODO 8.13 step 2 the line asks the action model, and this target is the one already fought: the rules
	# call a second `kill` useless ("You're already fighting!", kill.already). A useless answer is no block: the
	# click sends as before, the button is drawn lighter and the line says the quiet reason.
	await click(target.hit)
	check(sent_since(mark) == ["kill 2.orc"] and sent_since(mark) == [app.combat.targets.command("kill")],
		"Hit sends kill 2.orc: %s" % [sent_since(mark)])
	check(hud.notice().shown_text() == "You're already fighting!" and target.hit.modulate.a < 1.0 and not target.hit.disabled,
		"at the one already fought it is useless: dimmed lighter, MUME's words on the line: %s" % hud.notice().shown_text())
	mark = link.sent.size()
	await click(target.flee)
	check(sent_since(mark) == ["flee"], "Flee sends flee: %s" % [sent_since(mark)])
	# The group's leader to assist, and whom the opponent is on (tests/badges_smoke.gd has the rest).
	link.feed([ProtocolFrames.group_set([{"id": 2, "name": "Gandalf", "type": "ally"}, {"id": 1, "name": "Tester", "type": "you", "hungry": true, "blind": false}])])
	link.feed([ProtocolFrames.char_vitals({"buffer": "Gandalf", "buffer-hits": "wounded"})])
	await settle(3)
	check(target.assist.text == "Assist Gandalf" and KeyHints.hint_of(target.assist) == "F4" and not target.assist.disabled and target.buffer.visible
		and target.buffer.text == "→ Gandalf wounded" and KeyHints.hint_of(target.buffer) == "F9 · rescue",
		"the leader on Assist, the buffer after the health, each with its key as a hint: %s / %s" % [target.assist.text, target.buffer.text])
	var fight_at: Rect2 = hud.fight_row.get_global_rect()
	check(target.get_global_rect().end.y <= hud.cell_row.get_global_rect().position.y + 0.5 and fight_at.encloses(target.get_global_rect())
		and hud.bars.get_global_rect().encloses(fight_at) and not hud.corner.visible
		and not fight_at.intersects(stats.get_global_rect()) and not fight_at.intersects(hud.effects.get_global_rect())
		and not fight_at.intersects(hud.mode_row.get_global_rect()) and not fight_at.intersects(hud.system.get_global_rect()),
		"the longer line still stands over the cells, inside the band, clear of the lower right: %s" % target.get_global_rect())
	# HUD v1 slice 3: the skills and spells are square cells (ActionButtons.CELL_SIZE), no longer worded pills level with
	# the line; the fight row is the line over the cells, no taller than the two ask. At 1280 logical, the default
	# window, the row must still stand whole inside the band, clear of the log and the lower right.
	var bash_cell: Button = hud.skill_buttons.buttons["bash"]
	check(bash_cell.get_global_rect().size.is_equal_approx(Vector2(ActionButtons.CELL_SIZE, ActionButtons.CELL_SIZE))
		and absf(hud.fight_row.size.y - hud.fight_row.get_combined_minimum_size().y) < 0.5
		and absf(bash_cell.get_global_rect().end.y - fight_at.end.y) < 0.5 and target.get_global_rect().end.y <= bash_cell.get_global_rect().position.y,
		"the cells are square and stand on the fight row's foot, the line over them: %s, %s by %s" % [hud.fight_row.size,
			bash_cell.get_global_rect(), target.get_global_rect()])
	hud.layout(Vector2(1280.0, 800.0))
	var narrow: Rect2 = hud.fight_row.get_rect()
	print("at 1280: fight row %s (skills %.0f, line %.0f, spells %.0f) in a band of %.0f, left corner to %.0f, right corner from %.0f" % [narrow,
		hud.skill_buttons.size.x, target.size.x, hud.spell_buttons.size.x, hud.bars.size.x, hud.left_row.get_rect().end.x if hud.left_row.visible else 0.0,
		hud.corner.position.x if hud.corner.visible else hud.bars.size.x])
	check(narrow.position.x >= (hud.left_row.get_rect().end.x if hud.left_row.visible else 0.0) and narrow.end.x <= hud.bars.size.x + 0.5
		and narrow.size.x >= hud.fight_row.get_combined_minimum_size().x - 0.5 and not hud.corner.visible
		and hud.cell_row.vertical == (ActionButtons.CELL_SIZE * 12.0 + ActionButtons.CELL_GAP * 11.0 > hud.bars.size.x)
		and not hud.fight_row.get_global_rect().intersects(hud.effects.get_global_rect()) and not hud.fight_row.get_global_rect().intersects(hud.stats.get_global_rect())
		and not hud.fight_row.get_global_rect().intersects(console.get_rect()),
		"at 1280 logical the row (the cells in two rows where one does not fit) is whole and inside the band, with nothing in the right corner, clear of the log and the lower right: %s, %.0f to spare" % [narrow,
			hud.bars.size.x - narrow.end.x])
	hud.layout()
	await settle(2)
	mark = link.sent.size()
	# Assist in a fight of one's own is blocked by the rules ("No way! You are fighting for your life!", assist.fighting):
	# the first click sends nothing, the second sends (TODO 8.13 step 2). The rescue of the buffer goes at once.
	await click(target.assist)
	check(sent_since(mark).is_empty() and not target.waiting("assist") and hud.notice().shown_text().begins_with("No way!"),
		"Assist while fighting: nothing sent, and why: %s" % hud.notice().shown_text())
	await click(target.assist)
	await click(target.buffer)
	check(sent_since(mark) == ["assist gandalf", "rescue gandalf"] and target.waiting("assist") and target.waiting("rescue"),
		"Assist again and the buffer by a click: %s" % [sent_since(mark)])
	var column: GroupFrames = hud.group
	check(column.targets == app.combat.targets and column.item_of(2) != null, "the group's frames know the fight")
	link.feed([["MMapper.Combat.Event", {"kind": "assist", "actor": "you", "target": "Gandalf"}]])
	link.feed([ProtocolFrames.char_vitals({"buffer": "", "buffer-hits": ""})])
	link.feed([ProtocolFrames.group_set([{"id": 1, "name": "Tester", "type": "you", "hungry": true, "blind": false}])])
	await settle(3)
	check(not target.waiting("assist") and not target.waiting("rescue") and not target.buffer.visible and target.assist.disabled,
		"both answered, and gone with the group")

	# -- Skill and spell buttons (the character's own) --
	var bash: Button = hud.skill_buttons.buttons["bash"]
	check(hud.skill_buttons.buttons.keys() == ["bash", "kick", "rescue", "escape"] and hud.spell_buttons.buttons.keys() == ["chill touch", "magic missile", "cure light", "armour"],
		"the slots are the table's skills and spells, the passive ones left out: %s %s" % [hud.skill_buttons.buttons.keys(), hud.spell_buttons.buttons.keys()])
	check(bash.tooltip_text.is_empty() and KeyHints.hint_of(bash).contains("bash 2.orc") and KeyHints.hint_of(bash).contains("Fair"),
		"a skill has no tooltip; its hint says what a click sends and MUME's word for how well it is known: %s" % KeyHints.hint_of(bash))
	check(KeyHints.hint_of(hud.spell_buttons.buttons["magic missile"]).contains("10 mana"),
		"a spell's: its mana: %s" % KeyHints.hint_of(hud.spell_buttons.buttons["magic missile"]))
	mark = link.sent.size()
	await click(bash)
	await click(hud.spell_buttons.buttons["magic missile"])
	await click(hud.spell_buttons.buttons["armour"])
	check(sent_since(mark) == ["bash 2.orc", "cast 'magic missile' 2.orc", "cast 'armour'"],
		"they send the skill or the spell, at the target where it takes one: %s" % [sent_since(mark)])

	app.combat.targets.select(7)
	await settle(2)
	check(target.target.text == "Big orc" and target.word.text == "kill 1.orc" and target.state.text == "Resting"
		and not target.health.known, "a picked figure is the target, with its own state and no health word: %s %s" % [target.word.text, target.state.text])
	app.combat.targets.select(-1)

	# -- No target --
	link.feed([ProtocolFrames.room_chars_set([])])
	link.feed([ProtocolFrames.char_vitals({"opponent": "", "opponent-hits": "", "position": "resting"})])
	await settle(3)
	check(target.visible and target.pose.text == "Resting" and target.hit.disabled and not target.target.visible,
		"with only the player's state to say, Hit is disabled: %s" % target.pose.text)
	link.feed([ProtocolFrames.char_vitals({"position": "standing", "ride": false, "hidden": false})])
	await settle(3)
	check(not target.visible and stats.visible, "no fight, no target, nothing to say: no fight line")

	# -- Messages --
	link.feed([["MMapper.Xml.Element", {"tag": "tell", "category": "communication", "text": "Gandalf tells you 'Fly, you fools!'"}]])
	link.feed([["MMapper.Xml.Element", {"tag": "tell", "category": "communication", "text": "You tell Gandalf 'Coming.'"}]])
	link.feed([["MMapper.Xml.Element", {"tag": "say", "category": "communication", "text": "Bob says 'hi'"}]])
	await settle(2)
	check(hud.messages.lines() == PackedStringArray(["Gandalf tells you 'Fly, you fools!'"]),
		"a tell received floats on the left; the player's own and a say do not: %s" % hud.messages.lines())
	var floated: Rect2 = hud.messages.get_global_rect()
	check(absf(floated.get_center().x - hud.screen.x * 0.5) < 1.0 and floated.end.y <= hud.bars.position.y
		and floated.position.y >= hud.frame.get_rect().end.y and not floated.intersects(hud.info.get_rect()),
		"floating centred above the bars, under the top regions: %s" % floated)
	var line: RichTextLabel = hud.messages.get_child(0)
	hud.messages.ages[line] = FloatingMessages.HOLD_SECONDS + FloatingMessages.FADE_SECONDS * 0.5
	await settle(1)
	check(line.modulate.a < 0.9 and line.modulate.a > 0.0, "it fades after a while")
	hud.messages.ages[line] = FloatingMessages.HOLD_SECONDS + FloatingMessages.FADE_SECONDS + 1.0
	await settle(2)
	check(hud.messages.lines().is_empty(), "and goes")

	# -- Out of the game again --
	link.feed([ProtocolFrames.session_state({"role": "driving", "upstream": "connected", "game": "rented", "echo": true})])
	await settle(3)
	check(not target.visible and not modes.visible and not hud.effects.visible and stats.visible and hud.skill_buttons.visible,
		"leaving the game hides the fight line, the switches and the effects; the cells and the figures stand, as in the game")
	check(not app.char_modes.known("sneak"), "and forgets the modes")

	app.queue_free()
	await settle(2)
	if failed:
		end_test(1)
		return
	print("PASS: the bottom bars: mode letters, the stats block, effects, the fight line with skill and spell buttons, floating tells")
	end_test(0)
