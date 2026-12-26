extends "res://tools/long_frames_probe.gd"

const START_ROOM: String = "117635"

func run() -> void:
	if not HeadlessWorld.apply_preset(get_root(), "laptop", 2):
		quit(1)
		return
	if not await load_world("local:" + START_ROOM):
		return
	var actual: String = app.body_view.body_room
	var shot := app.startup.snapshot()
	var fill := RoomFill.kept_on(app.catalogue)
	if actual != START_ROOM or not TypedRead.flag(shot, "settled") or app.startup.is_active() or not TypedRead.flag(shot, "loaded"):
		push_error("WALL_START_FAILED actual=%s settled=%s loaded=%s" % [actual, shot["settled"], shot["loaded"]])
		quit(1)
		return
	var trial: bool = not OS.get_environment(WallColumns.TRIAL_ENV).is_empty()
	if fill == null or fill.stage != RoomFill.READY or not fill.prepare_walls or fill.facts_ms < 0 or fill.trial_loaded != trial:
		push_error("WALL_START_FAILED missing or invalid wall measurement")
		quit(1)
		return
	print(("WALL_START_DONE label=%s trial=%s actual=%s loaded_ms=%d settled_ms=%d tiles_ms=%d facts_ms=%d kept=%d made=%d peak_mb=%.0f rss_mb=%.0f swap_mb=%d")
		% [label, trial, actual, shot["loaded_ms"], shot["settled_ms"], fill.took_ms, fill.facts_ms, fill.trial_kept, fill.closures_made, peak_mb(), rss_mb(), ProcessMemory.read()["swap_mb"]])
	quit(0)
