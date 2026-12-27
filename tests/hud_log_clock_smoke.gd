# tier: fast
extends "res://tests/test_support.gd"

# HUD v1's log, command row and game time (docs/specs/hud-v1.md §6 and §7), synthetic, no map:
#   - the command row: the prompt's flags (ModeLetters) and ">" at the input's left, the placeholder "Enter to type
#     command", no tab strip and nothing under the input; the channels and their lines are kept;
#
#   ./run.sh --headless --script tests/hud_log_clock_smoke.gd

var failed: bool = false

func run() -> void:
	# -- The clock's words --
	check(GameClockLabel.words(false, 14.5, "none", "", "day") == "Time unknown", "unknown is said as unknown")
	check(GameClockLabel.words(true, 14.5833, "time", "minute", "day") == "14:34 · Day", "to the minute: 14:34 · Day")
	for whole: int in 24:
		for minute: int in 60:
			var said: String = GameClockLabel.words(true, float(whole) + float(minute) / 60.0, "clock", "minute", "")
			check(said == "%02d:%02d" % [whole, minute], "each minute MMapper sends is shown as sent: %02d:%02d is %s" % [whole, minute, said])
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
	hud.minimap.visible = true
	hud.layout()
	await process_frame
	var clock_rect: Rect2 = hud.map_clock.get_global_rect()
	check(under_the_map(hud), "the clock under the minimap, clear of the map: %s, %s" % [clock_rect, hud.map_corner])
	hud.set_map_large(true)
	await process_frame
	check(hud.map_clock.is_visible_in_tree() and hud.map_clock.get_global_rect().position.y >= hud.top_strip.get_rect().end.y,
		"with the large map the clock stands under the top strip")
	hud.set_map_large(false)
	await process_frame
	check(under_the_map(hud), "back under the minimap")
	hud.queue_free()

	await process_frame
	if not failed:
		print("PASS: the command row with the prompt's flags and no tabs; the game time under the minimap, to its precision")
	end_test(1 if failed else 0)

func under_the_map(hud: Hud) -> bool:
	var time: Rect2 = hud.map_clock.get_global_rect()
	return not hud.map_corner.intersects(time) and absf(time.position.y - hud.map_corner.end.y - HudStyle.GAP_ROW) < 0.5
