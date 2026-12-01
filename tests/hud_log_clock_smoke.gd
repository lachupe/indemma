# tier: fast
extends "res://tests/test_support.gd"

# HUD v1's log, command row and game time (docs/specs/hud-v1.md §6 and §7), synthetic, no map:
#   - the command row: the prompt's flags (ModeLetters) and ">" at the input's left, the placeholder "Enter to type
#     command", no tab strip and nothing under the input; the channels and their lines are kept;
#   - the game time in the top-right corner: only the precision the clock has (to the minute, to the hour, about), unknown
#     said as unknown, never the computer's clock; placed above the minimap, right-aligned against the corner game menu, visible with the large map.
#
#   ./run.sh --headless --script tests/hud_log_clock_smoke.gd

var failed: bool = false

func run() -> void:
	# -- The clock's words --
	check(GameClockLabel.words(false, 14.5, "none", "", "day") == "Time unknown", "unknown is said as unknown")
	check(GameClockLabel.words(true, 14.5833, "time", "minute", "day") == "14:34 · Day", "to the minute: 14:34 · Day")
	check(GameClockLabel.words(true, 15.2, "time", "hour", "day") == "3pm · Day", "to the hour: 3pm")
	check(GameClockLabel.words(true, 6.5, "sun", "", "dawn") == "about 6am · Dawn", "from the sun alone: about 6am")
	check(GameClockLabel.words(true, 22.0, "time", "day", "night") == "about 10pm · Night", "a clock good to the day: about")

	# -- In the Hud --
	root.size = Vector2i(1440, 880)
	var hud := Hud.new()
	root.add_child(hud)
	var console := ConsolePanel.new()
	hud.attach(console, [] as Array[Control])
	await process_frame
	await process_frame
	check(hud.modes.get_parent() == console.flags_slot and console.input_row.get_children().find(console.flags_slot)
		< console.input_row.get_children().find(console.input), "the prompt's flags stand at the input's left")
	check(console.prompt_mark.text == ">" and console.input.placeholder_text == "Enter to type command", "then '>', and the placeholder")
	check(not console.tabs.visible and console.tabs.tab_count == ConsolePanel.CHANNELS.size(), "no tab strip; the channels are kept")
	var column: Node = console.input_row.get_parent()
	var after: Array = column.get_children().slice(console.input_row.get_index() + 1).filter(func(node: Node) -> bool:
		return node is Control and (node as Control).visible)
	check(after.is_empty(), "nothing visible under the command row: %s" % [after])
	var clock := WorldClock.new()
	hud.add_child(clock)
	hud.bind_clock(clock)
	hud.layout()
	await process_frame
	check(hud.game_clock.text == "Time unknown", "an unknown clock says so")
	# Since FEAT.266 the clock stands in the very corner, the game menu's glyphs left of it (the user, 2026-11-12).
	var clock_end: float = hud.game_clock.get_rect().end.x
	var menu_end: float = hud.menu.get_rect().end.x
	check(hud.game_clock.position.y == 2.0 and hud.game_clock.get_rect().end.y <= hud.map_corner.position.y
		and absf(clock_end - (hud.screen.x - Hud.EDGE_PAD)) < 0.5 and menu_end <= hud.game_clock.position.x
		and hud.game_clock.position.x - menu_end <= Hud.EDGE_PAD + 0.5,
		"the clock in the top-right corner above the minimap, the game menu left of it: clock ends %.1f, menu ends %.1f"
		% [clock_end, menu_end])
	hud.set_map_large(true)
	check(hud.game_clock.visible, "clock remains in its corner with the large map")
	hud.set_map_large(false)
	check(hud.game_clock.visible, "back with the corner")
	hud.queue_free()

	await process_frame
	if not failed:
		print("PASS: the command row with the prompt's flags and no tabs; the game time in the top-right corner, to its precision")
	end_test(1 if failed else 0)
