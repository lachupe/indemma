# tier: fast
extends "res://tests/test_support.gd"

# The console's line store and its time gutter (FEAT.485; facts row console.line). The user: "timestamp on keypress in
# transcript and log", "press a key and timestamps blend in on the left side, release they are gone. Or tick a box in
# the settings. to show always". On a bare ConsolePanel, no map, no MUME:
#   - the store: every line keeps its arrival beside it, in order; trimming the scrollback drops a line and its time
#     together, and the label shows exactly the lines kept (Main, a sorted tab, the Log);
#   - the gutter: hidden and 0 wide as shipped; the peek blends it in and the release out; it draws the times of the
#     lines in view, each its own line's, top to bottom, standing on the lines whether the label is full or not; the
#     label's text never carries a time;
#   - the setting "always show times" (log_view.always_times) keeps it shown and round-trips; the old key
#     log_view.timestamps is read once and not written again.
#
#   ./run.sh --headless --script tests/time_gutter_smoke.gd

const BASE: float = 1760000000.0
const STAMP: String = "[0-9][0-9]:[0-9][0-9]:[0-9][0-9]"

var failed: bool = false
var console: ConsolePanel
var now: float = BASE
var stamp := RegEx.create_from_string(STAMP)
var numbered := RegEx.create_from_string("(?:line|log|note) (\\d+)")

func _initialize() -> void:
	call_deferred("run")

## The n of a test line ("line n", "log n", "note n", in whatever markup), -1 for none.
func number_of(line: String) -> int:
	var found: RegExMatch = numbered.search(line)
	return int(found.get_string(1)) if found != null else -1

func run() -> void:
	var holder := Control.new()
	holder.size = Vector2(640, 320)
	root.add_child(holder)
	console = ConsolePanel.new()
	console.clock = func() -> float: return now
	holder.add_child(console)
	console.position = Vector2.ZERO
	console.size = holder.size
	await settle(2)
	store_keeps_times()
	await settle(2)
	waiting_lines_keep_their_times()
	await text_waits_for_no_old_line()
	await gutter_blends()
	await short_label()
	await a_drag_outlives_old_lines()
	setting_round_trip()
	holder.queue_free()
	await settle(1)
	if not failed:
		print("PASS: each line keeps its time beside it and loses it with it; the gutter blends in on the peek and out on"
			+ " the release, draws each shown line's own time and never writes one into the text; the setting keeps it")
	end_test(1 if failed else 0)

## Main, the Log and Info, filled past a short scrollback: line n carries "line n" and the time BASE + n.
func store_keeps_times() -> void:
	console.set_view_setting("scrollback", 500)
	check_eq(console.scrollback_lines, 500, "the scrollback set short")
	for n: int in 1200:
		now = BASE + float(n)
		console.write("line %d\n" % n)
		console.write_log_note("log %d" % n, "", {"received": now, "local": true})
		console.write_notice("note %d" % n)
	for tab: String in ["main", "log", "info"]:
		var lines: PackedStringArray = console.lines_of(tab)
		var times: PackedFloat64Array = console.times_of(tab)
		check(lines.size() == 500 and times.size() == 500, "%s: lines and times trimmed together to 500 (%d, %d)" % [tab, lines.size(), times.size()])
		var aligned: bool = true
		var ordered: bool = true
		for index: int in lines.size():
			var number: int = number_of(lines[index])
			if number < 0 or not is_equal_approx(times[index], BASE + float(number)):
				aligned = false
			if index > 0 and times[index] < times[index - 1]:
				ordered = false
		check(aligned, "%s: each kept line's time is its own after trimming" % tab)
		check(ordered, "%s: the times are in order" % tab)
	console.show_channel("main")
	check_eq(console.transcript.get_paragraph_count(), console.lines_of("main").size() + (0 if console.shown_pending().is_empty() else 1),
		"the label shows exactly the lines the store keeps")
	check(stamp.search(console.transcript.get_parsed_text()) == null, "no time in the label's text")

func waiting_lines_keep_their_times() -> void:
	var store := ConsoleLines.new()
	var wrong: int = 0
	for n: int in 2200:
		store.add("line %d" % n, BASE + float(n))
		store.trim(500)
		for number: int in range(maxi(store.dropped - ConsoleLines.SPARE, 0), store.dropped):
			wrong += 0 if is_equal_approx(store.time_of(number), BASE + float(number)) else 1
	check(wrong == 0, "the last %d lines trimmed keep their times whenever the store is packed: %d wrong" % [ConsoleLines.SPARE, wrong])
	check(store.size() == 500 and store.lines.size() == 500 and store.line_at(0) == "line 1700", "and the store holds what it should")

func a_drag_outlives_old_lines() -> void:
	var label: RichTextLabel = console.transcript
	var window_before: Vector2i = root.size
	root.size = Vector2i(1280, 800)
	await settle(ConsoleLines.SPARE + 10)
	for n: int in range(3000, 3060):
		now = BASE + float(n)
		console.write("line %d\n" % n)
	await settle(3)
	var waiting: int = console.overdue_lines()
	var at: Vector2 = label.get_global_rect().position + Vector2(6.0, label.size.y - 12.0)
	var pressed: Array[InputEvent] = []
	var hear := func(event: InputEvent) -> void: pressed.append(event)
	label.gui_input.connect(hear)
	press(at, true)
	await settle(4)
	label.gui_input.disconnect(hear)
	check(not pressed.is_empty(), "the press lands on a line of the log")
	var held: int = console.overdue_lines()
	var move := InputEventMouseMotion.new()
	move.position = at + Vector2(60.0, 0.0)
	move.global_position = move.position
	move.relative = Vector2(60.0, 0.0)
	move.button_mask = MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(move)
	var until: int = Time.get_ticks_msec() + 3000
	while label.get_selected_text().is_empty() and Time.get_ticks_msec() < until:
		await process_frame
	check(waiting > 0 and held >= waiting - 1, "no old line goes while the button is held: %d waited, then %d" % [waiting, held])
	check(not label.get_selected_text().is_empty(), "a drag begun while old lines wait selects: %s" % JSON.stringify(label.get_selected_text()))
	press(move.position, false)
	await settle(2)
	label.deselect()
	await settle(ConsoleLines.SPARE + 10)
	check_eq(console.overdue_lines(), 0, "let go of, they leave")
	root.size = window_before

func press(at: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.position = at
	event.global_position = at
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	Input.parse_input_event(event)

func text_waits_for_no_old_line() -> void:
	var label: RichTextLabel = console.transcript
	await settle(3)
	var full: int = label.get_paragraph_count()
	check_eq(full, console.lines_of("main").size(), "the log is full and at rest")
	for n: int in range(1200, 1206):
		now = BASE + float(n)
		console.write("line %d\n" % n)
	console.flush_render()
	check_eq(label.get_paragraph_count(), full + 6, "new lines are in the label before any old one is taken out")
	check_eq(console.lines_of("main").size(), full, "while the store keeps to its length")
	var times: PackedFloat64Array = console.paragraph_times(label, 0, full + 6)
	var own: bool = true
	var words: PackedStringArray = label.get_parsed_text().split("\n")
	for at: int in times.size():
		own = own and is_equal_approx(times[at], BASE + float(number_of(words[at])))
	check(own, "a line still shown past the store's length has its own time")
	await process_frame
	label.get_content_height()
	var newest: float = label.get_paragraph_offset(label.get_paragraph_count() - 1) - label.get_v_scroll_bar().value
	check(console.overdue_lines() > 0 and str(console.main_entry_at(Vector2(4.0, newest + 2.0)).get("plain", "")) == "line 1205",
		"a line under the pointer is that line while old ones wait: %s with %d waiting" % [console.main_entry_at(Vector2(4.0, newest + 2.0)), console.overdue_lines()])
	var most: int = 0
	var last: int = label.get_paragraph_count()
	for frame: int in 12:
		await process_frame
		most = maxi(most, last - label.get_paragraph_count())
		last = label.get_paragraph_count()
	check(last == full and most == 1, "the old lines go one a frame once no text comes: %d left, %d at most in a frame" % [last, most])
	check(not console.inputs.animating(console.leave_behind), "and then nothing is asked every frame")
	check(number_of(label.get_parsed_text().split("\n")[0]) == number_of(console.lines_of("main")[0]), "the oldest line shown is the oldest kept")
	console.show_channel("log")
	for n: int in range(1206, 1206 + ConsoleLines.SPARE + 50):
		now = BASE + float(n)
		console.write("line %d\n" % n)
	console.show_channel("main")
	check_eq(label.get_paragraph_count(), full, "a tab left for long is written anew and not line by line")

func gutter_blends() -> void:
	var gutter: TimeGutter = console.gutter
	check(not gutter.visible and gutter.custom_minimum_size.x == 0.0, "the gutter is hidden and takes no room as shipped")
	var width_before: float = console.transcript.size.x
	console.peek_times(true)
	await settle(2)
	check(gutter.visible and gutter.custom_minimum_size.x > 0.0, "the peek shows it, as wide as a time")
	await create_timer(TimeGutter.BLEND + 0.1).timeout
	check(is_equal_approx(gutter.modulate.a, 1.0), "blended in after %.2f s" % TimeGutter.BLEND)
	check(console.transcript.size.x < width_before, "the lines make room for it")
	var rows: Array[Dictionary] = gutter.rows()
	check(not rows.is_empty(), "times drawn for the lines in view")
	var mine: bool = true
	var down: bool = true
	var lines: PackedStringArray = console.lines_of("main")
	var first: int = console.lines_of("main").size() - console.transcript.get_paragraph_count()
	for at: int in rows.size():
		var paragraph: int = int(rows[at]["paragraph"])
		var line: String = lines[first + paragraph] if first + paragraph < lines.size() else ""
		if number_of(line) != int(float(rows[at]["time"]) - BASE):
			mine = false
		if at > 0 and float(rows[at]["y"]) <= float(rows[at - 1]["y"]):
			down = false
	check(mine, "each time drawn is its own line's")
	check(down, "top to bottom")
	var last: Dictionary = rows[-1]
	check(is_equal_approx(float(last["time"]), console.times_of("main")[-1]), "the newest line in view shows the newest time")
	var line_height: float = float(console.line_height())
	var bottom: float = float(last["y"]) + line_height
	var label_bottom: float = console.transcript.global_position.y - gutter.global_position.y + console.transcript.size.y
	check(absf(bottom - label_bottom) <= line_height, "the newest time stands on the newest line, at the label's foot (%.1f, %.1f)" % [bottom, label_bottom])
	check(stamp.search(console.transcript.get_parsed_text()) == null, "the label's text still carries no time")
	console.peek_times(false)
	await create_timer(TimeGutter.BLEND + 0.1).timeout
	await settle(2)
	check(not gutter.visible and gutter.custom_minimum_size.x == 0.0, "released, blended out and takes no room again")
	check(is_equal_approx(console.transcript.size.x, width_before), "the lines have their width back")

## Two lines in a tall label, which draws them at its foot: their times stand beside them, not at the top.
func short_label() -> void:
	console.show_channel("combat")
	now = BASE + 5000.0
	console.write_to("combat", "a short tab's first line")
	now = BASE + 5001.0
	console.write_to("combat", "and its second")
	console.set_view_setting("always_times", true)
	await settle(3)
	var gutter: TimeGutter = console.gutter
	var rows: Array[Dictionary] = gutter.rows()
	check_eq(rows.size(), 2, "two lines, two times")
	if rows.size() == 2:
		var label: RichTextLabel = console.transcript
		var label_bottom: float = label.global_position.y - gutter.global_position.y + label.size.y
		var line_height: float = float(console.line_height())
		check(absf(float(rows[1]["y"]) + line_height - label_bottom) <= line_height, "at the label's foot beside their lines (%.1f, %.1f)" % [float(rows[1]["y"]) + line_height, label_bottom])
		check(is_equal_approx(float(rows[0]["time"]), BASE + 5000.0) and is_equal_approx(float(rows[1]["time"]), BASE + 5001.0), "each its own time")
	console.set_view_setting("always_times", false)
	await create_timer(TimeGutter.BLEND + 0.1).timeout
	check(not gutter.visible, "the setting off, they go")
	console.show_channel("main")

func setting_round_trip() -> void:
	check(console.view_settings().get("always_times") == false, "off as shipped")
	console.set_view_setting("always_times", true)
	check(console.gutter.visible and console.view_settings().get("always_times") == true, "ticked, the gutter stays")
	var kept: Dictionary = console.view_settings()
	console.restore_view_settings({})
	check(console.always_times == false, "a missing key gives what ships")
	console.restore_view_settings(kept)
	check(console.always_times == true, "and the saved value comes back")
	console.restore_view_settings({"timestamps": true})
	check(console.always_times == true and not console.view_settings().has("timestamps"),
		"the old key (log_view.timestamps) is read once and not written again")
	console.restore_view_settings({})
