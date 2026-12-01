# tier: fast
extends "res://tests/test_support.gd"

# HUD v1's third round (the user's second look in the game, 2026-10-10), synthetic, no map:
#   - the compass needle on the minimap turns with the camera's bearing (north up looking north, left looking east);
#   - MMapper's link and the role, compact, beside capture at the top (LinkStatus);
#   - "Target: —  Door: —" over the twelve cells (VariablesLine), always there;
#   - the twelve cells are slots 1-12 in their order (FightKeys' positional plan), the skills' six then the spells' six;
#   - with no choice and no `prac` table the cells hold a mage's starters, Ennor's own spells for Ennor;
#   - the picker shows every skill and spell picture and puts the one picked in the cell it was opened for;
#   - five cloak/boots equipment placeholders have icons and send nothing (retired from the corner since 2026-10-16: the
#     alias row stands there); the system strip is framed buttons.
#
#   ./run.sh --headless --script tests/hud_round3_smoke.gd

var failed: bool = false

func names(row: ActionButtons) -> Array:
	return row.entries.map(func(entry: Dictionary) -> String: return str(entry["name"]))

func run() -> void:
	root.size = Vector2i(1440, 880)
	var hud := Hud.new()
	root.add_child(hud)
	for frame: int in range(3):
		await process_frame
	hud.layout()
	await process_frame

	# -- The needle --
	hud.minimap.set_compass(0.0)
	var north: Vector2 = hud.minimap.needle_axis()[1]
	check(north.is_equal_approx(Vector2(0.0, -1.0)), "looking north the needle's north end points up: %s" % north)
	hud.minimap.set_compass(PI * 0.5)
	north = hud.minimap.needle_axis()[1]
	check(north.is_equal_approx(Vector2(-1.0, 0.0)), "looking east it points left: %s" % north)
	hud.minimap.set_compass(PI)
	north = hud.minimap.needle_axis()[1]
	check(north.is_equal_approx(Vector2(0.0, 1.0)), "looking south it points down: %s" % north)
	check(hud.compass.visible and hud.compass.get_rect().end.x < hud.map_corner.position.x,
		"compass stands left of the minimap")

	# -- The link --
	var link: LinkStatus = hud.link
	check(link.get_parent() == hud.top_status and link.words.text == "MMapper disconnected", "disconnected to begin with: %s" % link.words.text)
	link.show_state("connecting")
	check(link.words.text == "MMapper connecting", "connecting: %s" % link.words.text)
	link.show_state("connected", "disconnected", "driving")
	check(link.words.text == "MUME disconnected", "MMapper up, MUME not: %s" % link.words.text)
	link.show_state("connected", "connected", "driving")
	check(link.words.text == "Connected" and link.dot.get_theme_color("font_color") == HudStyle.ink(link, &"good"), "driving, in the good colour")
	link.show_state("connected", "connected", "observing", "rented")
	check(link.words.text == "Watching · rented" and link.dot.get_theme_color("font_color") == HudStyle.ink(link, &"warning"),
		"observing, warm, with the away word: %s" % link.words.text)
	# FIX.471: with no link, what the port look found is the reading; a link opened since forgets it.
	link.show_state("disconnected")
	link.show_probe("ready")
	check(link.words.text == "MMapper ready" and link.dot.get_theme_color("font_color") == HudStyle.ink(link, &"text_dim"),
		"no link, MMapper's port answers: ready, not red: %s" % link.words.text)
	link.show_probe("absent")
	check(link.words.text == "MMapper not running", "nothing on the port: %s" % link.words.text)
	link.show_state("connecting")
	link.show_state("disconnected")
	check(link.words.text == "MMapper disconnected", "a link gone since the look reads disconnected again: %s" % link.words.text)
	hud.layout()
	check(link.get_global_rect().position.y < hud.map_corner.position.y,
		"MMapper status occupies the top row")
	var capture_mark := Button.new()
	HudStyle.bare_button(capture_mark, LiveCapture.ON_WORDS, HudStyle.TINY_SIZE)
	hud.attach_capture_mark(capture_mark)
	for frame: int in range(3):
		await process_frame
	hud.layout()
	check(capture_mark.get_parent() == hud.top_status and capture_mark.get_global_rect().end.x < link.get_global_rect().position.x
		and absf(capture_mark.get_global_rect().position.y - link.get_global_rect().position.y) < 0.5,
		"capture and MMapper status sit side by side at the top")
	capture_mark.text = LiveCapture.OFF_WORDS
	link.show_state("disconnected")
	for frame: int in range(3):
		await process_frame
	check(absf(hud.top_status.get_rect().get_center().x - hud.screen.x * 0.5) < 0.5,
		"status row stays centered when capture and connection text change")
	capture_mark.hide()
	for frame: int in range(3):
		await process_frame
	check(link.visible and absf(hud.top_status.get_rect().get_center().x - hud.screen.x * 0.5) < 0.5,
		"MMapper status stays visible and centered when the capture mark is hidden")

	# -- The variables line --
	check(hud.variables.get_parent() == hud.fight_row and hud.variables.target_value.text == VariablesLine.NONE
		and hud.variables.door_value.text == VariablesLine.NONE, "Target: — and Door: — out of the game")
	check(hud.variables.visible and hud.variables.get_global_rect().end.y <= hud.cell_row.get_global_rect().position.y + 0.5,
		"over the cells: %s over %s" % [hud.variables.get_global_rect(), hud.cell_row.get_global_rect()])
	check(VariablesLine.LETTERS["north"] == "n" and DoorRow.word_of({"name": "barndoor", "dir": "north"}) == "barndoor",
		"a door reads by its name and its direction's letter")

	# -- The starters and the twelve keys --
	check(names(hud.skill_buttons) == ["escape", "search", "track", "hide", "sneak", "bandage"]
		and names(hud.spell_buttons) == ["magic missile", "chill touch", "burning hands", "lightning bolt", "shield", "armour"],
		"no character and no table: a mage's starters: %s %s" % [names(hud.skill_buttons), names(hud.spell_buttons)])
	var vitals := CharVitals.new()
	var director := CombatDirector.new()
	director.vitals = vitals
	hud.add_child(vitals)
	hud.add_child(director)
	var sent: Array[String] = []
	var playing: Callable = func() -> bool: return true
	var send: Callable = func(command: String) -> bool:
		sent.append(command)
		return true
	var known := KnownSkills.new()
	hud.add_child(known)
	for row: ActionButtons in [hud.skill_buttons, hud.spell_buttons]:
		row.bind(director.targets, send, SessionGate.playing_when(playing))
		row.bind_skills(known)
	vitals.character = "Ennor"
	for frame: int in range(3):
		await process_frame
	check(names(hud.spell_buttons) == ["lightning bolt", "burning hands", "earthquake", "block door", "shield", "armour"],
		"Ennor's own spells: %s" % [names(hud.spell_buttons)])
	var fight: FightKeys = hud.fight_keys()
	fight.bind(hud.bindings, null, null, hud.skill_buttons, hud.spell_buttons, director.targets, SessionGate.playing_when(playing))
	await process_frame
	check(hud.skill_buttons.slots.get("escape") == 1 and hud.skill_buttons.slots.get("bandage") == 6
		and hud.spell_buttons.slots.get("lightning bolt") == 7 and hud.spell_buttons.slots.get("armour") == 12,
		"the cells are slots 1-12 in their order: %s %s" % [hud.skill_buttons.slots, hud.spell_buttons.slots])
	var keys: InputBindings = hud.bindings
	check(hud.skill_buttons.hint_of("search") == keys.hint("#slot 2")
		and hud.spell_buttons.hint_of("burning hands") == keys.hint("#slot 8"), "each cell shows the key bound to its slot's `#slot N`")
	sent.clear()
	check(fight.press_slot(8) and sent == ["cast 'burning hands'"], "the eighth cell's key casts its spell: %s" % [sent])

	# -- The picker --
	hud.skill_buttons.open_picker(1)
	var picker: SkillPicker = hud.skill_buttons.picker
	# Round 4: Ennor's guild (a mage, by the starters) first, under "Yours".
	check(picker != null and picker.mine.has("lightning bolt") and not picker.mine.has("bash") and picker.sections.get_child(0) is Label
		and (picker.sections.get_child(0) as Label).text == "Yours", "the picker puts the mage's spells first: %s" % [picker.mine.slice(0, 5)])
	check(picker != null and picker.names.has("lightning bolt") and picker.names.has("bash") and picker.names.size() >= 100
		and not picker.names.has("rescue v2"), "every skill and spell picture is offered: %d" % (picker.names.size() if picker != null else 0))
	picker.picked.emit("fireball")
	check(names(hud.skill_buttons)[1] == "fireball", "the one picked takes the cell: %s" % [names(hud.skill_buttons)])
	sent.clear()
	hud.skill_buttons.use(hud.skill_buttons.entries[1])
	check(sent == ["cast 'fireball'"], "a spell in the skills' cells is cast: %s" % [sent])
	hud.skill_buttons.open_picker(1)
	picker.emptied.emit()
	check(not names(hud.skill_buttons).has("fireball") and names(hud.skill_buttons).size() == 5, "Empty this slot clears it")
	if picker.visible:
		picker.hide()

	# -- Equipment and system --
	var equip: EquipButtons = hud.equip
	equip.bind(hud.icons, send, SessionGate.playing_when(playing))
	sent.clear()
	check(equip.buttons.size() == 5, "five equipment swap placeholders")
	var purposes: PackedStringArray = ["Move", "Defence", "Offence", "Move", "Defence"]
	for index: int in range(equip.buttons.size()):
		var button: Button = equip.buttons[index]
		check(button.tooltip_text == purposes[index]
			and button.icon != null and button.get_node_or_null("Role") != null
			and ((button.get_node("Role") as TextureRect).texture != null)
			and button.pressed.get_connections().is_empty() and button.gui_input.get_connections().is_empty(),
			"the cloak/boots placeholder has its item's picture and the role glyph beside it, its purpose as its name")
		button.pressed.emit()
	check(sent.is_empty(), "equipment placeholders send no commands")
	# Existing profile commands cannot accidentally turn a placeholder into an action.
	equip.open_profile(null, {"slug": "test", "equip": {"": [{"label": "Sword", "send": "wield sword"}]}})
	check(equip.buttons.size() == 5 and equip.purposes() == PackedStringArray(purposes),
		"saved equipment commands leave placeholders alone")
	var account: Button = hud.system.get_node("Account")
	var ground := account.get_theme_stylebox("normal") as StyleBoxFlat
	check(ground != null and ground.border_width_top == 1, "the system strip's words are framed buttons")
	hud.layout()
	check(not hud.equip.visible and hud.mode_row.get_rect().end.y <= hud.system.position.y and not hud.corner_rule.visible,
		"bottom up: system, the modes; the alias row and its rule no longer stand (FEAT.60: its buttons are cells of the action bar)")

	hud.queue_free()
	for frame: int in range(5):
		await process_frame
	if not failed:
		print("PASS: round 3: the needle, the link's line, the variables, the slot cells with a mage's starters, the picker, the equipment")
	end_test(1 if failed else 0)
