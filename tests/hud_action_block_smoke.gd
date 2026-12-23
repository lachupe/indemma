# tier: fast
extends "res://tests/test_support.gd"

# HUD v1's action block and opponent marker (docs/specs/hud-v1.md §6 and §9), synthetic, no map:
#   - a row of ActionButtons in cells mode: square cells with the generated pictures and no word, empty cells up to
#     its places, an empty cell's click opening the slots' menu and never sending; a click on a cell sends its command
#     once, the same as before;
#   - in the Hud: the fight line over the twelve cells (six skills, six spells), the block centred, the quick
#     actions over it;
#   - the marker's scale: seven words, the word's own mark, unknown lights none; with no fight it does not show.
#
#   ./run.sh --headless --script tests/hud_action_block_smoke.gd

var failed: bool = false
var sent: PackedStringArray = []

func run() -> void:
	var icons := HudIcons.new()
	var row := ActionButtons.new("skills")
	root.add_child(row)
	row.bind(null, func(command: String) -> void: sent.append(command), SessionGate.playing_when(func() -> bool: return true))
	row.use_cells(6, icons)
	row.load_entries([{"name": "bash", "target": true, "aim": "enemy"}, {"name": "kick", "target": true, "aim": "enemy"},
		{"name": "made up skill"}])
	row.visible = true
	await process_frame
	await process_frame
	var bash: Button = row.buttons[row.place_named("bash")]
	check(bash.icon != null and bash.text.is_empty(), "a cell shows its picture and no word")
	check(is_equal_approx(bash.size.x, ActionButtons.CELL_SIZE) and is_equal_approx(bash.size.y, ActionButtons.CELL_SIZE),
		"square cells: %s" % bash.size)
	check(row.buttons[row.place_named("made up skill")].icon == null and row.buttons[row.place_named("made up skill")].text == "Made", "no picture: its short word")
	check(row.empties.size() == 3 and row.get_child_count() >= 6, "empty cells up to six: %d" % row.empties.size())
	check(row.add == null or not row.add.visible, "no '+' in cells mode")
	row.empties[0].pressed.emit()
	check(sent.is_empty(), "an empty cell's click sends nothing")
	bash.pressed.emit()
	check(Array(sent) == ["bash"], "a cell's click sends its command once: %s" % [sent])
	row.queue_free()

	# -- In the Hud --
	root.size = Vector2i(1440, 880)
	var hud := Hud.new()
	root.add_child(hud)
	await process_frame
	hud.skill_buttons.load_entries([{"name": "bash"}, {"name": "kick"}])
	hud.spell_buttons.load_entries([{"name": "armour"}])
	for buttons: ActionButtons in [hud.skill_buttons, hud.spell_buttons]:
		buttons.bind(null, func(_command: String) -> void: pass, SessionGate.playing_when(func() -> bool: return true))
	hud.refresh_skills()
	for frame: int in range(4):
		await process_frame
	hud.layout()
	await process_frame
	check(hud.skill_buttons.cells and hud.spell_buttons.cells and hud.skill_buttons.places + hud.spell_buttons.places == 12,
		"twelve cells: six skills and six spells")
	# The Target · Door line (selected_row: the fight line and the door row) stands over the cells.
	check(hud.cell_row.get_child_count() == 2 and hud.selected_row.get_children().has(hud.target)
		and hud.fight_row.get_children().find(hud.selected_row) < hud.fight_row.get_children().find(hud.cell_row),
		"the fight line stands over the cells")
	var cells_at: Rect2 = hud.cell_row.get_global_rect()
	check(absf(cells_at.get_center().x - hud.screen.x * 0.5) < 4.0 and cells_at.end.y <= hud.screen.y, "the block in the middle, at the bottom: %s" % cells_at)
	check(cells_at.size.x >= 12.0 * ActionButtons.CELL_SIZE, "as wide as twelve cells: %.0f" % cells_at.size.x)
	check(hud.marker.get_parent() == hud.base and not hud.marker.visible, "the marker is there, hidden with no fight")
	hud.queue_free()

	# -- The marker's scale --
	check(TargetMarker.WORDS.size() == 7 and TargetMarker.mark_of("Hurt") == 2 and TargetMarker.mark_of("dying") == 6,
		"seven words, the word's own mark")
	check(TargetMarker.mark_of("") == -1 and TargetMarker.mark_of("bleeding") == -1, "an unknown word lights none")
	check(TargetMarker.states_of(null, {}).is_empty(), "no figure, no states")
	# The health bar in steps (FIX.137): a segment for each word from Awful up to Healthy, Dying a one-pixel sliver.
	var steps: Array[int] = []
	for said: String in ["dying", "awful", "bad", "wounded", "hurt", "fine", "healthy"]:
		steps.append(TargetMarker.steps_of(said))
	check(steps == [0, 1, 2, 3, 4, 5, 6] and TargetMarker.SEGMENTS == 6, "Dying to Healthy fill 0 to 6 segments: %s" % str(steps))
	check(is_equal_approx(TargetMarker.fill_of("Healthy", 100.0), 1.0) and is_equal_approx(TargetMarker.fill_of("hurt", 100.0), 4.0 / 6.0)
		and is_equal_approx(TargetMarker.fill_of("dying", 100.0), 0.01) and TargetMarker.fill_of("bleeding", 100.0) < 0.0,
		"the share filled: all, four sixths, a one-pixel sliver, none for an unknown word")

	await process_frame
	if not failed:
		print("PASS: the action block: cells with pictures and empties, the fight line over them, the marker's scale")
	end_test(1 if failed else 0)
