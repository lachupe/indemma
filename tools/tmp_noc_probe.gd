extends "res://tools/long_frames_probe.gd"

func run() -> void:
	create_timer(1600.0).timeout.connect(func() -> void: quit(2))
	InstanceSurround.threaded = true
	if not await load_world(HeadlessWorld.argument("start", local_reference("1"))):
		return
	begin_stats()
	var stops := HeadlessWorld.argument("legs", "").split(">", false)
	go(stops[0], true)
	await stand("before " + stops[0], 60)
	var here := stops[0]
	for i: int in range(1, stops.size()):
		var path := ProbeRoute.way_to(app.catalogue, here, stops[i])
		print("WALK %s > %s: %d steps" % [here, stops[i], path.size()])
		for room: String in path:
			go(room)
			for n: int in 24:
				await process_frame
		if not path.is_empty():
			here = stops[i]
		for until: int in ([5, 20, 60, 60] if i == stops.size() - 1 else [5]):
			await stand("at " + here, until)
	quit(0)

func stand(label: String, seconds: int) -> void:
	var from := Time.get_ticks_msec()
	var sums: Dictionary[StringName, int] = {}
	var worst: Dictionary[StringName, int] = {}
	var frames := 0
	var lengths: Array[int] = []
	while Time.get_ticks_msec() - from < seconds * 1000:
		await process_frame
		var last: Dictionary = app.window.budget.last_frame
		frames += 1
		lengths.append(int(last.get("frame_usec", 0)))
		var noted: Dictionary = last.get("noted", {})
		for name: StringName in noted:
			sums[name] = sums.get(name, 0) + int(noted[name])
			worst[name] = maxi(worst.get(name, 0), int(noted[name]))
	lengths.sort()
	var total := 0
	for name: StringName in sums:
		total += sums[name]
	var names: Array = sums.keys()
	names.sort_custom(func(a: StringName, b: StringName) -> bool: return sums[a] > sums[b])
	print("STAND %s for=%ds frames=%d frame_ms median=%.1f p95=%.1f max=%.0f script_ms=%.2f nodes=%d orphans=%d static_mb=%d pending=%d views=%d resting=%d cached=%d :: %s" % [label, seconds, frames,
		lengths[lengths.size() / 2] / 1000.0, lengths[int(lengths.size() * 0.95)] / 1000.0, lengths[-1] / 1000.0, total / 1000.0 / frames,
		int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
		int(Performance.get_monitor(Performance.MEMORY_STATIC)) >> 20, app.window.pending.size(), app.window.views.size(), app.window.resting_pool.resting.size(), app.window.cache.entries.size(),
		", ".join(PackedStringArray(names.slice(0, 20).map(func(name: StringName) -> String: return "%s %.2f/%.0f" % [name, sums[name] / 1000.0 / frames, worst[name] / 1000.0])))])
