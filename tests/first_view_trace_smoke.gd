# tier: fast
extends "res://tests/test_support.gd"

const FirstViewTrace = preload("res://tools/lib/first_view_trace.gd")
const FRAME_USEC: int = 10000

var failed: bool = false


func run() -> void:
	check_window()
	check_joins_by_frame()
	check_overlaps()
	check_missing()
	check_reset()
	check_late_post_draw()
	check_drawn_twice()
	check_ambiguous_post_draw()
	check_never_drawn()
	await check_connections()
	end_test(1 if failed else 0)


func counts(surface: int, special: int = 0) -> PackedInt64Array:
	return [0, 0, surface, 0, special]


func start_of(frame: int) -> int:
	return frame * FRAME_USEC


func play(trace: FirstViewTrace, frame: int, seen: bool, post: bool = true) -> void:
	trace.note_start(frame, start_of(frame), counts(frame * 3))
	trace.note_budget(budget_of(frame - 1))
	trace.note_drawing(frame, start_of(frame) + 6000, counts(frame * 3 + 1), seen)
	if post:
		trace.note_drawn(frame, start_of(frame) + 9000, counts(frame * 3 + 3))


func budget_of(frame: int) -> Dictionary:
	return {"frame": frame, "frame_usec": FRAME_USEC, "work_usec": 6000, "attributed_usec": 5000,
		"owners": {&"fill.room_tiles": 2000}, "noted": {&"fill.room_tiles": 1000, &"place_cover": 2000}}


func row_of(trace: FirstViewTrace, frame: int) -> Dictionary:
	for row: Dictionary in trace.report():
		if row["frame"] == frame:
			return row
	return {}


func played(first: int, last: int) -> FirstViewTrace:
	var trace := FirstViewTrace.new()
	for frame: int in range(first - 20, last + 1):
		play(trace, frame, frame >= first)
	return trace


func check_window() -> void:
	var trace: FirstViewTrace = played(100, 130)
	check(trace.closed, "the window closes by itself")
	var frames: Array[Dictionary] = trace.report()
	check_eq(frames.size(), FirstViewTrace.LEAD_FRAMES + 1 + FirstViewTrace.FRAMES_AFTER, "the frames before, the first and those after")
	check_eq(frames[0]["frame"], 100 - FirstViewTrace.LEAD_FRAMES, "it starts before the first drawn frame")
	check(row_of(trace, 100)["first"] == true and row_of(trace, 101)["first"] == false, "one frame is the first")
	check(frames.all(func(row: Dictionary) -> bool: return row["budget"] == "joined" and row["post_draw"] == "matched"),
		"every frame of a whole trace is joined")
	check(trace.rows.size() <= frames.size() + 2, "no frame outside the window is kept")


func check_joins_by_frame() -> void:
	var trace := FirstViewTrace.new()
	for frame: int in range(5, 20):
		trace.note_start(frame, start_of(frame), counts(0))
		trace.note_budget({"frame": frame - 1, "frame_usec": (frame - 1) * 1000, "work_usec": 0, "attributed_usec": 0})
		trace.note_drawing(frame, start_of(frame) + 1, counts(0), frame >= 8)
	for row: Dictionary in trace.report():
		var frame: int = row["frame"]
		check_eq(row["wall_ms"], float(frame), "frame %d holds its own timing, not a neighbour's" % frame)
	var skipped := FirstViewTrace.new()
	skipped.note_start(8, start_of(8), counts(0))
	skipped.note_drawing(8, start_of(8) + 1, counts(0), true)
	skipped.note_start(10, start_of(10), counts(9))
	skipped.note_budget(budget_of(7))
	var alone: Dictionary = row_of(skipped, 8)
	check(alone["budget"] == "missing" and alone["wall_ms"] == null, "an earlier frame's timing is never taken for this one's")
	check(alone["wall_by_signals_ms"] == null and alone["requests_frame"] == null, "a frame that is not the next one bounds nothing")


func check_overlaps() -> void:
	var trace := FirstViewTrace.new()
	trace.note_start(1, 0, counts(0))
	trace.note_drawing(1, 6000, counts(4, 8), true)
	trace.note_drawn(1, 9000, counts(12, 8))
	trace.note_start(2, 10000, counts(12, 9))
	var budget: Dictionary = budget_of(1)
	budget.merge({"ran_usec": 3000, "queued_usec": 0, "blocked_usec": 7000, "work_blocked_usec": 1000,
		"waits": {"futex_do_wait": 7500, "0": 2500}})
	trace.note_budget(budget)
	var row: Dictionary = row_of(trace, 1)
	check(row["wall_ms"] == 10.0 and row["work_ms"] == 6.0 and row["draw_and_after_ms"] == 4.0, "work and draw make the wall time")
	check(row["draw_call_ms"] == 3.0 and row["after_draw_ms"] == 1.0, "what follows the draw is not drawing")
	check(row["fill_ms"] == 3.0 and row["unscoped_work_ms"] == 1.0, "a scope's two books add up and the rest stays unscoped")
	check(row["blocked_ms"] == 7.0 and row["draw_blocked_ms"] == 6.0, "the blocked time is split at the draw")
	var waits: Dictionary = row["sampled_waits_ms_overlapping"]
	check_eq(waits.size(), 2, "the sampled waits stand apart from the scopes")
	check((row["requests_work"] as Dictionary)["surface"] == 4 and (row["requests_draw"] as Dictionary)["surface"] == 8
		and (row["requests_after"] as Dictionary)["specialization"] == 1, "requests are told by the part of the frame that made them")
	check_eq((row["requests_frame"] as Dictionary)["surface"], 12, "the parts make the frame's requests")
	budget["attributed_usec"] = 6500
	check_eq(row_of(trace, 1)["unscoped_work_ms"], null, "scopes that pass the work's end leave the rest unknown")


func check_missing() -> void:
	var trace := FirstViewTrace.new()
	trace.note_start(1, 0, counts(0))
	trace.note_drawing(1, 6000, counts(1), true)
	trace.note_start(2, 10000, counts(2))
	trace.note_budget({"frame": 1, "frame_usec": 10000, "work_usec": -1, "attributed_usec": 500})
	var row: Dictionary = row_of(trace, 1)
	for key: String in ["work_ms", "draw_and_after_ms", "draw_call_ms", "after_draw_ms", "unscoped_work_ms", "ran_ms", "blocked_ms",
			"draw_blocked_ms", "sampled_waits_ms_overlapping", "requests_draw", "requests_after"]:
		check(row.has(key) and row[key] == null, "%s stays unknown without its signal" % key)
	check_eq((row["requests_frame"] as Dictionary)["surface"], 2, "the whole frame is still known")
	check_eq(row["post_draw"], "missing", "the missing signal is named")


func check_reset() -> void:
	check_eq(FirstViewTrace.rise(counts(9), counts(2)), null, "a counter that fell back gives no count")
	check_eq(FirstViewTrace.rise(PackedInt64Array(), counts(2)), null, "a missing reading gives no count")


func check_late_post_draw() -> void:
	var trace := FirstViewTrace.new()
	trace.note_start(1, 0, counts(0))
	trace.note_drawing(1, 6000, counts(1), true)
	trace.note_start(2, 10000, counts(2))
	trace.note_drawn(2, 10500, counts(2))
	trace.note_drawing(2, 16000, counts(3), true)
	trace.note_drawn(2, 19000, counts(4))
	var late: Dictionary = row_of(trace, 1)
	check(late["post_draw"] == "late" and late["draw_call_ms"] == null and late["requests_draw"] == null, "a late signal ends no draw")
	var own: Dictionary = row_of(trace, 2)
	check(own["post_draw"] == "matched" and own["draw_call_ms"] == 3.0, "the next frame keeps its own")


func check_drawn_twice() -> void:
	var trace := FirstViewTrace.new()
	play(trace, 1, true)
	trace.note_drawing(1, start_of(1) + 9500, counts(7), true)
	var row: Dictionary = row_of(trace, 1)
	check(row["post_draw"] == "missing" and row["draw_call_ms"] == null and row["requests_draw"] == null,
		"a second draw in a frame does not take the first one's end")


func check_ambiguous_post_draw() -> void:
	var trace := FirstViewTrace.new()
	play(trace, 1, true, false)
	play(trace, 2, true, false)
	trace.note_drawn(2, start_of(2) + 9000, counts(9))
	play(trace, 3, true)
	for frame: int in [1, 2, 3]:
		var row: Dictionary = row_of(trace, frame)
		check(row["post_draw"] == "ambiguous" and row["draw_call_ms"] == null, "frame %d takes no signal it may not own" % frame)


func check_never_drawn() -> void:
	var trace := FirstViewTrace.new()
	for frame: int in range(1, 200):
		play(trace, frame, false)
	check(trace.report().is_empty() and trace.rows.size() <= FirstViewTrace.LEAD_FRAMES + 1, "a world never drawn keeps a few frames and reports none")
	check(trace.lines("x")[0].contains("world_never_drawn"), "and says so")


func connected(trace: FirstViewTrace) -> bool:
	return process_frame.is_connected(trace._on_process_frame) or RenderingServer.frame_pre_draw.is_connected(trace._on_pre_draw) \
		or RenderingServer.frame_post_draw.is_connected(trace._on_post_draw)


func check_connections() -> void:
	var trace := FirstViewTrace.new()
	await process_frame
	check(not trace.watching() and not connected(trace) and trace.rows.is_empty(), "a trace not begun listens to nothing")
	trace.begin(self)
	check(connected(trace), "a begun trace listens")
	trace.end()
	trace.end()
	check(not trace.watching() and not connected(trace), "an ended trace listens to nothing")
