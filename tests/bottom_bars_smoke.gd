# tier: fast
extends "res://tests/test_support.gd"


const Answers = preload("res://tests/command_answer_support.gd")
var failed: bool = false
var app: Node3D
var link: OfflineLink

func _initialize() -> void:
	call_deferred("run")

static func press(button: MouseButton, double: bool = false) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = true
	event.double_click = double
	return event

func click(control: Control, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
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

func sent_since(from: int) -> Array[String]:
	return link.sent.slice(from)

func run() -> void:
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
	hud.bindings.lay([fixture_layer("input/fight_keys.txt")])

	check(stats.visible and hud.skill_buttons.visible and not target.visible and not modes.visible,
		"while MUME has sent nothing of a character the cells and the figures stand, as in the game; no fight line, no switches")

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
	var right_edge: float = hud.right_edge(hud.screen)
	check(absf(hud.bars.get_rect().end.y - (hud.screen.y - Hud.BOTTOM_INSET)) < 0.5 and hud.bars.position.x >= console.get_rect().end.x
		and hud.bars.get_rect().end.x <= stats.get_global_rect().position.x and not hud.bars.get_rect().intersects(console.get_rect()),
		"the bars stand on the bottom inset, between the log and the lower right: %s by %s" % [hud.bars.get_rect(), console.get_rect()])
	var settings_at: Rect2 = hud.mode_row.get_global_rect()
	var purse_at: Rect2 = hud.status_corner.purse_money.get_global_rect()
	var progress_at: Rect2 = hud.status_corner.progress_row.get_global_rect()
	var system_at: Rect2 = hud.system.get_global_rect()
	check(absf(stats.get_global_rect().end.x - right_edge) < 0.5 and absf(purse_at.end.x - right_edge) < 0.5 and absf(system_at.end.x - right_edge - hud.strip_reserve()) < 0.5
		and absf(settings_at.end.x - right_edge) < 0.5
		and absf(system_at.end.y - (hud.screen.y - Hud.EDGE_PAD * 0.5)) < 0.5
		and settings_at.end.y + Hud.STATUS_GUTTER <= stats.get_global_rect().position.y
		and absf(progress_at.position.y - stats.get_global_rect().end.y - Hud.STATUS_GUTTER) < 0.5
		and hud.status_corner.progress_row.visible and progress_at.position.y >= stats.get_global_rect().end.y
		and progress_at.end.y + Hud.STATUS_GUTTER <= purse_at.position.y and purse_at.end.y <= system_at.position.y - StatusCorner.GROUP_GAP,
		"settings, stats, XP/TP bars and purse over the system strip on the bottom inset, right-aligned: %s, %s, %s on %s" % [stats.get_global_rect(), settings_at, system_at, hud.screen])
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
	var big := hud.minimap.get_rect()
	check(absf(big.size.x - hud.screen.x * 0.85) < 1.0 and absf(big.size.y - hud.screen.y * 0.85) < 1.0
		and absf(big.get_center().x - hud.screen.x * 0.5) < 1.0 and absf(big.get_center().y - hud.screen.y * 0.5) < 1.0,
		"and the large map is centred at 85%% of the screen: %s on %s" % [big, hud.screen])
	hud.set_map_large(false)
	await settle(2)

	for figure: String in StatsBar.FIGURES:
		var label: Button = stats.figure_cells[figure]
		var shown_name: String = StatsBar.figure_label(figure)
		check(label.text == shown_name and (stats.figure_values[figure] as Label).text == "—" and stats.figure_text(figure) == "%s —" % shown_name
			and is_equal_approx(label.modulate.a, StatsBar.ALPHA_OLD),
			"%s unknown, faint, until a stat" % shown_name)
	var badges: ModeBadges = stats.badges
	check(badges.mood.text == "aggressive" and stats.effort.text == "normal" and not badges.alertness.visible and not badges.wimpy.visible,
		"the display defaults while nothing is said (bare words since round 3), no alertness: %s %s"
		% [badges.mood.text, stats.effort.text])
	link.feed([ProtocolFrames.char_stat({"ob": 60, "db": -5, "pb": 55, "armour": 66, "wimpy": 20, "mood": "wimpy",
		"affects": [], "wounds": []})])
	stats.refresh()
	check(stats.figure_text("ob") == "OB 60" and stats.figure_text("db") == "DB -5" and (stats.figure_values["db"] as Label).text == "-5"
		and stats.figure_text("pb") == "PB 55" and stats.figure_text("armour") == "Arm 66%", "OB, DB, PB and Arm from MMapper.Char.Stat")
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
	check(badges.mood.text == "normal" and badges.alertness.visible and badges.alertness.text == "paranoid" and stats.effort.visible
		and badges.mood.get_theme_color("font_color") == HudStyle.ink(null, &"mood_normal")
		and stats.effort.text == "quick" and stats.effort.get_theme_color("font_color") == HudStyle.ink(null, &"danger"),
		"MUME modes, normal green, quick red and paranoid shown: %s %s" % [badges.mood.text, stats.effort.text])
	link.feed([ProtocolFrames.char_vitals({"mood": "prudent", "spell-effort": "normal", "alertness": "normal"})])
	stats.refresh()
	await settle(2)
	check(badges.mood.text == "prudent" and not badges.alertness.visible and stats.effort.visible
		and stats.effort.text == "normal" and badges.mood.get_global_rect().end.x <= stats.effort.get_global_rect().position.x
		and absf(stats.effort.get_global_rect().end.x - right_edge) < 0.5
		and absf(hud.status_corner.purse_money.get_global_rect().end.x - right_edge) < 0.5,
		"Char.Vitals' own words, the mood then the effort, purse money ending at the right edge: %s %s" % [badges.mood.text, stats.effort.text])
	await settle(3)
	check(absf(stats.get_global_rect().size.y - Hud.STATUS_HEIGHT) < 0.5 and absf(stats.get_global_rect().end.x - right_edge) < 0.5,
		"the row is still one line with every word said, right-aligned: %s" % stats.get_global_rect())
	check(badges == hud.mode_row and badges.get_global_rect().encloses(stats.effort.get_global_rect()) and badges.get_global_rect().encloses(badges.mood.get_global_rect())
		and absf(badges.get_global_rect().size.y - Hud.STATUS_HEIGHT) < 0.5,
		"the settings' cells inside their own one-line row: %s" % badges.get_global_rect())

	link.feed([ProtocolFrames.session_state({"quiet": 0})])
	var mark: int = link.sent.size()
	await click(stats.figure_cells["ob"])
	check(sent_since(mark) == ["stat"] and stats.waiting(StatsBar.STAT) and not stats.menu.visible,
		"a click on a figure sends stat and opens no menu: %s" % [sent_since(mark)])
	Answers.answer(stats)
	stats.refresh()
	check(stats.menu.item_count == CharModes.SPELL_EFFORTS.size() + 1, "the menu is spellcasting's alone: %d items" % stats.menu.item_count)
	mark = link.sent.size()
	stats.menu.id_pressed.emit(StatsBar.EFFORT_ID + CharModes.SPELL_EFFORTS.find("fast"))
	check(sent_since(mark) == ["change spellcasting fast"] and stats.waiting("spell-effort"),
		"a spellcasting choice sends change spellcasting, and waits: %s" % [sent_since(mark)])
	Answers.answer(hud)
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
	Answers.answer(hud)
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
	Answers.answer(hud)
	link.feed([ProtocolFrames.char_vitals({"mood": "aggressive"})])
	stats.refresh()
	check(badges.mood.get_theme_color("font_color") == HudStyle.ink(null, &"danger") and badges.mood.get_theme_stylebox("normal") is StyleBoxFlat,
		"an aggressive mood is highlighted in red (abb2bbe40; the user, 2026-11-12, FIX.453)")
	mark = link.sent.size()
	await click(badges.alertness)
	badges.press_wimpy()
	check(sent_since(mark) == ["change wimpy 20"], "the hidden alertness takes no click, the wimpy goes by its press: %s" % [sent_since(mark)])
	Answers.answer(hud)
	link.feed([ProtocolFrames.char_vitals({"alertness": "normal"})])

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
	check(sneak.text == "S" and sneak.get_theme_color("font_color") == ModeLetters.colour(null, "") and modes.waiting("S") and sneak.disabled and sneak.modulate.a < 1.0,
		"and does not flip it: it waits for MUME, faded")
	mark = link.sent.size()
	await click(sneak)
	check(sent_since(mark).is_empty(), "a second click while it waits sends nothing")
	Answers.answer(hud)
	link.feed([ProtocolFrames.char_vitals({"sneak": "S", "swim": false, "climb": "c"})])
	modes.refresh()
	check(sneak.text == "S" and sneak.get_theme_color("font_color") == ModeLetters.colour(null, "on") and not modes.waiting("S") and not sneak.disabled,
		"MUME's answer shows it, bright, and it waits no more")
	check(swim.text == "W" and swim.get_theme_color("font_color") == ModeLetters.colour(null, "off") and climb.text == "C" and climb.get_theme_color("font_color") == ModeLetters.colour(null, "on"),
		"swim off, grey; any climbing (c here) a plain Climb in the on colour, the modes not told apart (the user, 2026-09-30)")
	Answers.answer(hud)
	link.feed([ProtocolFrames.char_vitals({"sneak": "s"})])
	modes.refresh()
	check(sneak.text == "S" and sneak.get_theme_color("font_color") == ModeLetters.colour(null, "partial"), "a small s is sneaking that cannot just now")
	Answers.answer(hud)
	link.feed([ProtocolFrames.char_vitals({"sneak": null})])
	modes.refresh()
	check(sneak.text == "S" and sneak.get_theme_color("font_color") == ModeLetters.colour(null, "off"), "and null is off")

	mark = link.sent.size()
	await click(swim)
	check(sent_since(mark) == ["swim"] and modes.waiting("W"), "Swim sends swim and waits")
	Answers.answer(modes, CommandLine.UNCLEAR)
	modes.refresh()
	check(not modes.waiting("W") and not swim.disabled and swim.get_theme_color("font_color") == ModeLetters.colour(null, "off"),
		"with no clear answer it shows what MUME last said again")
	mark = link.sent.size()
	await click(climb)
	check(sent_since(mark) == ["climb"] and climb.text == "C" and climb.get_theme_color("font_color") == ModeLetters.colour(null, "on"), "Climb sends plain climb")
	Answers.answer(modes)
	Answers.answer(hud)
	link.feed([ProtocolFrames.char_vitals({"climb": null})])
	modes.refresh()
	check(climb.text == "C" and climb.get_theme_color("font_color") == ModeLetters.colour(null, "off") and not modes.waiting("C"),
		"and the next Char.Vitals shows where it went: null is off")

	mark = link.sent.size()
	await click(ride)
	check(sent_since(mark).is_empty(), "Ride sends nothing while not riding")
	Answers.answer(hud)
	link.feed([ProtocolFrames.char_vitals({"ride": true, "mount-moves": "slow", "hidden": true})])
	modes.refresh()
	check(ride.get_theme_color("font_color") == ModeLetters.colour(null, "on") and ride.tooltip_text.is_empty()
		and ride.text == "R" and KeyHints.hint_of(ride) == "ride · mount slow" and KeyHints.hint_of(modes.buttons["H"]) == "hidden" and (modes.buttons["H"] as Button).visible,
		"riding lights Ride, its hint the word and the mount's moves; hiding shows Hidden")
	mark = link.sent.size()
	await click(ride)
	check(sent_since(mark) == ["lead"] and modes.waiting("R"), "and Ride then sends lead (the user, 2026-10-01): %s" % [sent_since(mark)])
	Answers.answer(hud)
	link.feed([ProtocolFrames.char_vitals({"ride": false})])
	modes.refresh()
	mark = link.sent.size()
	await click(ride)
	check(sent_since(mark) == ["ride"] and ride.get_theme_color("font_color") == ModeLetters.colour(null, "off"),
		"down with the mount following, Ride sends bare ride: %s" % [sent_since(mark)])
	Answers.answer(hud)
	link.feed([ProtocolFrames.char_vitals({"ride": true})])
	modes.refresh()
	await settle(3)
	check(not target.visible, "riding alone does not bring up the fight line")

	check(hud.effects.trouble_words().is_empty(), "no trouble on the status line while nothing troubles the character")
	link.feed([ProtocolFrames.group_set([{"id": 1, "name": "Tester", "type": "you", "hungry": true, "blind": false}])])
	link.feed([ProtocolFrames.char_stat({"ob": 60, "db": -5, "pb": 55, "condition": ["thirsty"], "affects": [],
		"wounds": ["a light wound at the head (clean)", "a deep wound at the leg (clean)"]}),
		ProtocolFrames.char_affects([{"name": "wound", "source": "stat", "severity": "light", "location": "head", "state": "clean"},
			{"name": "wound", "source": "stat", "severity": "deep", "location": "leg", "state": "clean"}])])
	hud.effects.refresh()
	await settle(2)
	var troubles: PackedStringArray = hud.effects.trouble_words()
	var sources: Dictionary = hud.effects.flags.current()
	check(hud.effects.visible and "Hungry" in troubles and hud.effects.flags.live("hungry") == [1, "group (GMCP)"], "hungry from the player's own group member")
	check("Thirsty" in troubles and str(sources.get("thirsty", "")).contains("stat"), "thirsty from the last stat")
	check(not "Blind" in troubles and not sources.has("blind"), "a false affect has no word")
	var wounds_cell: Button = hud.effects.trouble_cells["wounds"]
	check("Wounds 2" in troubles and wounds_cell.tooltip_text.contains("Deep wound, leg"), "the wounds counted, each named on hover: %s" % wounds_cell.tooltip_text)
	check(hud.effects.get_parent() == hud.status_corner.rows
		and absf(hud.effects.get_global_rect().end.y - (hud.variables.get_global_rect().position.y - StatusCorner.GROUP_GAP)) < 0.5
		and absf(hud.effects.get_global_rect().end.x - right_edge) < 0.5
		and absf(wounds_cell.get_global_rect().end.x - right_edge) < 1.0,
		"troubles are right-aligned above the Stats header: %s" % wounds_cell.get_global_rect())

	link.feed([ProtocolFrames.room_chars_set([
		{"id": 7, "name": "a big orc", "type": "npc", "position": "resting"},
		{"id": 8, "name": "a big orc", "type": "npc", "fighting": "you"},
	])])
	var occupants: RoomOccupants = app.occupants
	if not occupants.views.has(8):
		occupants.set_viewer(Vector3.ZERO, Vector3(0.0, 0.0, -1.0), true, Rect2())
		occupants.rebuild()
	link.feed([ProtocolFrames.char_vitals({"opponent": "a big orc", "opponent-hits": "hurt", "position": "fighting"})])
	await settle(4)
	check(target.visible and hud.bars.visible, "the fight line comes up in a fight")
	check(absf(hud.fight_row.get_global_rect().get_center().x - hud.screen.x * 0.5) < 2.0
		and absf(hud.fight_row.get_global_rect().end.y - hud.bars.get_rect().end.y) < 1.0,
		"in the middle of the screen, on the bottom line: %s" % hud.fight_row.get_global_rect())
	var cells_at: Rect2 = hud.cell_row.get_global_rect()
	check(target.get_global_rect().end.y <= cells_at.position.y + 0.5 and (hud.skill_buttons.get_global_rect().end.y <= hud.spell_buttons.get_global_rect().position.y if hud.cell_row.vertical
			else hud.skill_buttons.get_global_rect().end.x <= hud.spell_buttons.get_global_rect().position.x)
		and cells_at.encloses(hud.skill_buttons.get_global_rect()) and cells_at.encloses(hud.spell_buttons.get_global_rect()),
		"the line over the cells, the skills first and the spells after them: %s over %s" % [target.get_global_rect(), cells_at])
	check(target.flee.text == "Flee" and KeyHints.hint_of(target.flee) == "Space",
		"Flee is its word, its key from the key table is its hint: %s" % KeyHints.hint_of(target.flee))
	check(target.assist_ally().is_empty() and not target.buffer.visible, "Assist has nobody to name, and no buffer is said")
	check(not target.row.get_children().any(func(child: Node) -> bool: return child is Label and (child as Label).text.contains("F10")),
		"and no list of keys")
	check(target.target.text == "Big orc" and app.combat.targets.command("kill") == "kill 2.orc",
		"naming the opponent, and the words Hit sends: %s %s" % [target.target.text, app.combat.targets.command("kill")])
	check(target.health.visible and target.health.known and target.health.word == "Hurt",
		"its health as MUME's word: %s" % target.health.word)
	check(not target.health.estimated and target.health.segments == TargetMarker.SEGMENTS
		and is_equal_approx(target.health.target, 4.0 / 6.0) and not target.health.danger,
		"in six steps, Hurt four of them: %.3f" % target.health.target)
	mark = link.sent.size()
	target.press_hit()
	check(sent_since(mark) == ["kill 2.orc"] and sent_since(mark) == [app.combat.targets.command("kill")],
		"Hit sends kill 2.orc: %s" % [sent_since(mark)])
	check(hud.notice().shown_text() == "You're already fighting!",
		"at the one already fought it is useless, MUME's words on the line: %s" % hud.notice().shown_text())
	mark = link.sent.size()
	await click(target.flee)
	check(sent_since(mark) == ["flee"], "Flee sends flee: %s" % [sent_since(mark)])
	link.feed([ProtocolFrames.group_set([{"id": 2, "name": "Gandalf", "type": "ally", "leader": true}, {"id": 1, "name": "Tester", "type": "you", "hungry": true, "blind": false}])])
	link.feed([ProtocolFrames.char_vitals({"buffer": "Gandalf", "buffer-hits": "wounded"})])
	await settle(3)
	check(target.assist_ally().get("title", "") == "Gandalf" and target.buffer.visible
		and target.buffer.text == "→ Gandalf wounded" and KeyHints.hint_of(target.buffer) == "F9 · rescue",
		"the leader is who Assist names, the buffer after the health has its key as a hint: %s" % [target.buffer.text])
	var fight_at: Rect2 = hud.fight_row.get_global_rect()
	check(target.get_global_rect().end.y <= hud.cell_row.get_global_rect().position.y + 0.5 and fight_at.encloses(target.get_global_rect())
		and hud.bars.get_global_rect().encloses(fight_at)
		and not fight_at.intersects(stats.get_global_rect()) and not fight_at.intersects(hud.effects.get_global_rect())
		and not fight_at.intersects(hud.mode_row.get_global_rect()) and not fight_at.intersects(hud.system.get_global_rect()),
		"the longer line still stands over the cells, inside the band, clear of the lower right: %s" % target.get_global_rect())
	var bash_cell: Button = hud.skill_buttons.buttons[hud.skill_buttons.place_named("bash")]
	check(bash_cell.get_global_rect().size.is_equal_approx(Vector2(ActionButtons.CELL_SIZE, ActionButtons.CELL_SIZE))
		and absf(hud.fight_row.size.y - hud.fight_row.get_combined_minimum_size().y) < 0.5
		and absf(bash_cell.get_global_rect().end.y - fight_at.end.y) < 0.5 and target.get_global_rect().end.y <= bash_cell.get_global_rect().position.y,
		"the cells are square and stand on the fight row's foot, the line over them: %s, %s by %s" % [hud.fight_row.size,
			bash_cell.get_global_rect(), target.get_global_rect()])
	hud.layout(Vector2(1280.0, 800.0))
	var narrow: Rect2 = hud.fight_row.get_rect()
	print("at 1280: fight row %s (skills %.0f, line %.0f, spells %.0f) in a band of %.0f, left corner to %.0f, right corner from %.0f" % [narrow,
		hud.skill_buttons.size.x, target.size.x, hud.spell_buttons.size.x, hud.bars.size.x, hud.left_row.get_rect().end.x if hud.left_row.visible else 0.0,
		hud.bars.size.x])
	check(narrow.position.x >= (hud.left_row.get_rect().end.x if hud.left_row.visible else 0.0) and narrow.end.x <= hud.bars.size.x + 0.5
		and narrow.size.x >= hud.fight_row.get_combined_minimum_size().x - 0.5
		and not hud.cell_row.vertical
		and not hud.fight_row.get_global_rect().intersects(hud.effects.get_global_rect()) and not hud.fight_row.get_global_rect().intersects(hud.stats.get_global_rect())
		and not hud.fight_row.get_global_rect().intersects(console.get_rect()),
		"at 1280 logical the action bar fits on one scaled row inside the band, clear of the log and lower right: %s, %.0f to spare" % [narrow,
			hud.bars.size.x - narrow.end.x])
	var cmds: Array = []
	for cmd_idx: int in range(ActionButtons.EXTRAS_PLACES):
		var cmd: Dictionary = hud.extra_buttons.entry_of_item({"label": "C%d" % (cmd_idx + 1), "command": "look"})
		cmd["place"] = cmd_idx
		cmds.append(cmd)
	hud.extra_buttons.load_entries(cmds)
	await settle(2)
	var extra_width_fallback: float = hud.fit_fight_row(400.0, 400.0)
	check(hud.cell_row.vertical and hud.extra_buttons.cell_children().size() == ActionButtons.EXTRAS_PLACES
		and hud.extra_buttons.row_count() >= 2 and extra_width_fallback <= 400.5
		and hud.extra_buttons.get_combined_minimum_size().x <= 400.5,
		"at 400px fallback 12 configured Commands wrap within budget: rows=%d width=%.1f" % [
			hud.extra_buttons.row_count(), hud.extra_buttons.get_combined_minimum_size().x])
	hud.layout(Vector2(1600.0, 900.0))
	check(not hud.cell_row.vertical and hud.extra_buttons.row_count() == 1
		and is_equal_approx(hud.skill_buttons.cell_side, ActionButtons.CELL_SIZE),
		"restoring 1600x900 returns action cells to single row at %.1f" % hud.skill_buttons.cell_side)
	hud.extra_buttons.load_entries([cmds[0]])
	await settle(2)
	hud.layout()
	await settle(2)
	var spells_at: Rect2 = hud.spell_buttons.get_global_rect()
	var extras_at: Rect2 = hud.extra_buttons.get_global_rect()
	check(extras_at.position.x >= spells_at.end.x and absf(extras_at.end.y - spells_at.end.y) < 1.0,
		"a thirteenth button stands in the same line as the twelve cells while there is room: %s after %s" % [extras_at, spells_at])
	var usual_log: float = hud.log_width_share
	hud.log_width_share = 0.4
	hud.layout(Vector2(1920.0, 1163.0))
	check(hud.extra_buttons.get_parent() == hud.cell_row
		and is_equal_approx(hud.skill_buttons.cell_side, ActionButtons.CELL_SIZE),
		"beside a wide Log on the player's 1920x1163 the bottom line keeps room for the thirteenth button: cells %.0f, Log to %.0f, stats from %.0f" % [
			hud.skill_buttons.cell_side, console.position.x + console.size.x, hud.status_corner.left()])
	hud.log_width_share = usual_log
	hud.layout()
	await settle(3)
	hud.extra_buttons.load_entries([])
	await settle(2)
	hud.layout()
	await settle(2)
	mark = link.sent.size()
	target.press_assist()
	check(sent_since(mark).is_empty() and not target.waiting("assist") and hud.notice().shown_text().begins_with("No way!"),
		"Assist while fighting: nothing sent, and why: %s" % hud.notice().shown_text())
	target.press_assist()
	await click(target.buffer)
	check(sent_since(mark) == ["assist gandalf", "rescue gandalf"] and target.waiting("assist") and target.waiting("rescue"),
		"Assist again and the buffer by a click: %s" % [sent_since(mark)])
	var column: GroupFrames = hud.group
	check(column.targets == app.combat.targets and column.item_of(2) != null, "the group's frames know the fight")
	Answers.answer(target)
	link.feed([ProtocolFrames.char_vitals({"buffer": "", "buffer-hits": ""})])
	link.feed([ProtocolFrames.group_set([{"id": 1, "name": "Tester", "type": "you", "hungry": true, "blind": false}])])
	await settle(3)
	check(not target.waiting("assist") and not target.waiting("rescue") and not target.buffer.visible and target.assist_ally().is_empty(),
		"both answered, and gone with the group")

	var bash: Button = hud.skill_buttons.buttons[hud.skill_buttons.place_named("bash")]
	check(hud.skill_buttons.cell_names() == ["Kill", "bash", "kick", "rescue", "Open", "Close"]
		and hud.spell_buttons.cell_names() == ["Unlock", "Lock", "chill touch", "magic missile", "cure light", "armour"],
		"the slots are the default commands and the table's skills and spells, the passive ones left out: %s %s" % [hud.skill_buttons.cell_names(), hud.spell_buttons.cell_names()])
	check(bash.tooltip_text.is_empty() and KeyHints.hint_of(bash).begins_with("bash 2.orc") and KeyHints.hint_of(bash).contains("Fair"),
		"a skill has no tooltip; its hint begins with what a click sends, its key standing in the cell's corner, and MUME's word for how well it is known: %s" % KeyHints.hint_of(bash))
	check(KeyHints.hint_of(hud.spell_buttons.buttons[hud.spell_buttons.place_named("magic missile")]).contains("10 mana"),
		"a spell's: its mana: %s" % KeyHints.hint_of(hud.spell_buttons.buttons[hud.spell_buttons.place_named("magic missile")]))
	mark = link.sent.size()
	await click(bash)
	await click(hud.spell_buttons.buttons[hud.spell_buttons.place_named("magic missile")])
	await click(hud.spell_buttons.buttons[hud.spell_buttons.place_named("armour")])
	check(sent_since(mark) == ["bash 2.orc", "cast 'magic missile' 2.orc", "cast 'armour'"],
		"they send the skill or the spell, at the target where it takes one: %s" % [sent_since(mark)])

	app.combat.targets.select(7)
	await settle(2)
	check(target.target.text == "Big orc" and app.combat.targets.command("kill") == "kill 1.orc"
		and not target.health.known, "a picked figure is the target, with no health word: %s" % app.combat.targets.command("kill"))
	app.combat.targets.select(-1)

	link.feed([ProtocolFrames.room_chars_set([])])
	link.feed([ProtocolFrames.char_vitals({"opponent": "", "opponent-hits": "", "position": "resting"})])
	await settle(3)
	check(not target.visible, "resting alone leaves the fight row closed")
	link.feed([ProtocolFrames.char_vitals({"position": "standing", "ride": false, "hidden": false})])
	await settle(3)
	check(not target.visible and stats.visible, "no fight, no target, nothing to say: no fight line")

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

	var prompt: PromptField = app.commands.prompt
	for window: Vector2i in [Vector2i(1920, 1163), Vector2i(1280, 720)]:
		root.size = window
		await settle(4)
		for index: int in FloatingMessages.MAX_LINES:
			hud.messages.add("Gandalf tells you 'Fly %d!'" % index)
		prompt.ask("say:", "say %s")
		await settle(3)
		var lifted: float = hud.bars.position.y - Hud.STRIP_GAP - QuickStrip.HEIGHT - Hud.MARGIN - hud.screen.y * 0.075
		var lowest: Rect2 = (hud.messages.get_child(FloatingMessages.MAX_LINES - 1) as Control).get_global_rect()
		var highest: Rect2 = (hud.messages.get_child(0) as Control).get_global_rect()
		check(absf(lowest.end.y - lifted) < 1.0,
			"%s: the lowest floating line ends 7.5%% of the height above the strip's margin: %.1f for %.1f" % [window, lowest.end.y, lifted])
		check(prompt.visible and highest.position.y >= prompt.get_global_rect().end.y,
			"%s: five one-line messages stay clear of the prompt field: %s under %s" % [window, highest, prompt.get_global_rect()])
		prompt.cancel()
		hud.messages.clear()
		await settle(2)
	for window: Vector2 in [Vector2(1280, 720), Vector2(1920, 1080)]:
		hud.layout(window / UiScale.total(&"auto", window))
		var narrow_share: float = maxf(hud.stats_width() - hud.strip_reserve(), 240.0)
		var corner_width: float = hud.effects.size.x
		var row: Rect2 = hud.fight_row.get_global_rect()
		var cell: float = (hud.skill_buttons.buttons[0] as Button).get_combined_minimum_size().x
		check(not hud.cell_row.vertical and is_equal_approx(cell, ActionButtons.CELL_SIZE)
			and row.position.x >= console.get_global_rect().end.x and row.end.x <= hud.status_corner.left(),
			"%s: the action row keeps its full-size cells on one row between the log and the lower right: cell %.0f, %s, the lower right from %.0f"
			% [window, cell, row, hud.status_corner.left()])
		check(corner_width > narrow_share + (40.0 if window.x == 1920.0 else 0.0),
			"%s: the lower right takes the width the log and the cells leave free: %.0f over %.0f" % [window, corner_width, narrow_share])
		print("%s: the lower right %.0f wide, by its share alone %.0f" % [window, corner_width, narrow_share])
	root.size = Vector2i(1920, 1080)
	UiScale.refresh(root)
	hud.quick.clear()
	link.feed([ProtocolFrames.char_vitals({"opponent": "", "opponent-hits": "", "position": "resting"})])
	await settle(4)
	var resting_width: float = hud.effects.size.x
	var share_width: float = maxf(hud.stats_width() - hud.strip_reserve(), 240.0)
	check(not target.visible and not hud.quick.visible and resting_width > share_width + 40.0,
		"with no fight line and no quick button the lower right is wide: %.0f over %.0f" % [resting_width, share_width])
	hud.quick.put("Go 1", "look", QuickButtons.PRIORITY_USUAL)
	await settle(3)
	check(is_equal_approx(hud.effects.size.x, resting_width), "a quick button that fits beside it leaves the lower right as wide: %.0f" % hud.effects.size.x)
	link.feed([ProtocolFrames.room_chars_set([{"id": 8, "name": "a big orc", "type": "npc", "fighting": "you"}]),
		ProtocolFrames.char_vitals({"opponent": "a big orc", "opponent-hits": "hurt", "position": "fighting"})])
	await settle(4)
	var widths: Array[float] = [hud.effects.size.x]
	for number: int in range(2, QuickButtons.MOST + 1):
		if is_equal_approx(widths[-1], share_width):
			break
		hud.quick.put("Go %d" % number, "look %d" % number, QuickButtons.PRIORITY_USUAL)
		await settle(3)
		widths.append(hud.effects.size.x)
	check(target.visible and widths.all(func(width: float) -> bool: return is_equal_approx(width, resting_width) or is_equal_approx(width, share_width))
		and is_equal_approx(widths[-1], share_width),
		"the filled fight line and quick buttons take the lower right back to its share in one step: %s" % [widths])
	check(hud.quick.drawn_labels().size() == hud.quick.entries.size() and hud.fight_row.get_global_rect().end.x <= hud.status_corner.left(),
		"and every quick button the width by share has room for is drawn, clear of it: %s of %s, %s, the line wants %.0f"
		% [hud.quick.drawn_labels(), hud.quick.labels(), hud.fight_row.get_global_rect(), hud.action_line_width()])
	print("(1920, 1080) filled: lower right %s, the line wants %.0f, drawn %s" % [widths, hud.action_line_width(), hud.quick.drawn_labels()])
	for label: String in hud.quick.labels().slice(1):
		hud.quick.take(label)
	await settle(3)
	check(is_equal_approx(hud.effects.size.x, share_width), "an offer that leaves in the fight does not move the lower right: %.0f" % hud.effects.size.x)
	hud.quick.clear()
	link.feed([ProtocolFrames.char_vitals({"opponent": "", "opponent-hits": "", "position": "resting"})])
	await settle(4)
	check(not target.visible and is_equal_approx(hud.effects.size.x, resting_width), "with both gone it is wide again: %.0f" % hud.effects.size.x)
	root.content_scale_factor = 1.0
	root.size = Vector2i(2200, 800)
	await settle(4)

	var calls: GroupCalls = hud.group_calls()
	var long_call := "Gandalf: DISENGAGE west now — trolls and wargs incoming from the bridge, fall back to the crossroads and hold"
	for window: Vector2i in [Vector2i(1280, 720), Vector2i(1600, 900)]:
		root.size = window
		await settle(4)
		calls.forget()
		calls.show_banner("Gandalf: FLEE")
		await settle(2)
		var short_rect: Rect2 = calls.shown.get_global_rect()
		check(calls.shown.is_visible_in_tree() and calls.banner.visible
			and calls.banner.autowrap_mode == TextServer.AUTOWRAP_OFF
			and absf(short_rect.get_center().x - hud.screen.x * 0.5) <= 1.0
			and short_rect.position.x >= hud.bottom_span.x - 0.5 and short_rect.end.x <= hud.bottom_span.y + 0.5
			and not short_rect.intersects(console.get_global_rect()) and short_rect.end.x <= hud.status_corner.left()
			and short_rect.end.y <= hud.bars.position.y,
			"%s: short GroupCalls banner stays centred inside bottom_span above bars: %s, span %s, log %s, corner %.0f"
			% [window, short_rect, hud.bottom_span, console.get_global_rect(), hud.status_corner.left()])
		calls.show_banner(long_call)
		await settle(2)
		var long_rect: Rect2 = calls.shown.get_global_rect()
		check(calls.banner.autowrap_mode == TextServer.AUTOWRAP_WORD_SMART
			and long_rect.position.x >= hud.bottom_span.x - 0.5 and long_rect.end.x <= hud.bottom_span.y + 0.5
			and not long_rect.intersects(console.get_global_rect()) and long_rect.end.x <= hud.status_corner.left()
			and long_rect.end.y <= hud.bars.position.y and long_rect.position.y >= 0.0
			and long_rect.size.y > short_rect.size.y and long_rect.position.y < short_rect.position.y,
			"%s: long GroupCalls banner wraps inside bottom_span and rises upward: %s vs short %s, span %s, log %s"
			% [window, long_rect, short_rect, hud.bottom_span, console.get_global_rect()])
		app.contexts.ui.tell("Notice over call")
		await settle(2)
		var notice_over: Rect2 = hud.notice().get_global_rect()
		check(hud.notice().is_visible_in_tree() and notice_over.end.y <= long_rect.position.y
			and not notice_over.intersects(long_rect),
			"%s: ActionNotice stacks above wrapped GroupCalls/Heard: notice %s, calls %s" % [window, notice_over, long_rect])
		calls.forget()
		calls.show_line(long_call)
		await settle(2)
		var line_rect: Rect2 = calls.shown.get_global_rect()
		check(calls.line.visible and calls.line.autowrap_mode == TextServer.AUTOWRAP_WORD_SMART
			and line_rect.position.x >= hud.bottom_span.x - 0.5 and line_rect.end.x <= hud.bottom_span.y + 0.5
			and not line_rect.intersects(console.get_global_rect()) and line_rect.end.x <= hud.status_corner.left()
			and line_rect.end.y <= hud.bars.position.y and line_rect.position.y >= 0.0
			and calls.line.get_line_count() > 1,
			"%s: long GroupCalls line wraps inside bottom_span above bars: %s, span %s, log %s, lines=%d"
			% [window, line_rect, hud.bottom_span, console.get_global_rect(), calls.line.get_line_count()])
	calls.forget()

	link.feed([ProtocolFrames.session_state({"role": "driving", "upstream": "connected", "game": "rented", "echo": true})])
	await settle(3)
	check(not target.visible and not modes.visible and not hud.effects.visible and stats.visible and hud.skill_buttons.visible,
		"leaving the game hides the fight line, the switches and the effects; the cells and the figures stand, as in the game")
	check(not app.char_modes.known("sneak"), "and forgets the modes")

	var words := "This MMapper is older than this client needs (Room.Info, Char.Vitals, Comm.Channel, Guild.Teacher): update it, or some features will not work."
	for window: Vector2i in [Vector2i(1280, 720), Vector2i(1600, 900)]:
		root.size = window
		await settle(4)
		app.contexts.ui.tell(words)
		await settle(4)
		var told: Rect2 = hud.notice().get_global_rect()
		check(hud.notice().shown_text() == words and hud.notice().is_visible_in_tree()
			and not told.intersects(console.get_global_rect()) and told.end.x <= hud.status_corner.left()
			and told.end.y <= hud.bars.position.y and told.position.y >= 0.0,
			"%s: a long line stands above the bars, clear of the log and the lower right: %s, the log %s, the lower right from %.0f, the bars from %.0f"
			% [window, told, console.get_global_rect(), hud.status_corner.left(), hud.bars.position.y])

	app.queue_free()
	await settle(2)
	if failed:
		end_test(1)
		return
	print("PASS: the bottom bars: mode letters, the stats block, effects, the fight line with skill and spell buttons, floating tells")
	end_test(0)
