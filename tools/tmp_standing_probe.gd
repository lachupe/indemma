extends "res://tools/long_frames_probe.gd"

func run() -> void:
	create_timer(1500.0).timeout.connect(func() -> void: quit(2))
	InstanceSurround.threaded = true
	if not await load_world(HeadlessWorld.argument("start", local_reference("1"))):
		return
	begin_stats()
	for stop: String in HeadlessWorld.argument("legs", "").split(",", false):
		go(stop, true)
		var from := Time.get_ticks_msec()
		for until: int in [20, 45, 55]:
			var sums: Dictionary[StringName, int] = {}
			var worst: Dictionary[StringName, int] = {}
			var frames := 0
			var lengths: Array[int] = []
			while Time.get_ticks_msec() - from < until * 1000:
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
			print("LEAVES ", get_nodes_in_group(InsideOnly.LEAVES).size())
			print("STAND room=%s to=%ds frames=%d frame_ms median=%.1f p95=%.1f script_ms=%.2f pending=%d views=%d :: %s" % [stop, until, frames,
				lengths[lengths.size() / 2] / 1000.0, lengths[int(lengths.size() * 0.95)] / 1000.0, total / 1000.0 / frames, app.window.pending.size(), app.window.views.size(),
				", ".join(PackedStringArray(names.slice(0, 22).map(func(name: StringName) -> String: return "%s %.2f/%.0f" % [name, sums[name] / 1000.0 / frames, worst[name] / 1000.0])))])
	quit(0)
