extends "res://tools/long_frames_probe.gd"

func run() -> void:
	create_timer(500.0).timeout.connect(func() -> void: quit(2))
	if not await load_world(HeadlessWorld.argument("start", local_reference("1"))):
		return
	begin_stats()
	for leg: String in HeadlessWorld.argument("legs", "").split(",", false):
		var stops := leg.split(">", false)
		var path: Array[String] = [stops[0]]
		for i: int in range(1, stops.size()):
			path.append_array(ProbeRoute.way_to(app.catalogue, stops[i - 1], stops[i]))
		for i: int in path.size():
			print("GO ", path[i], " frame ", Engine.get_process_frames())
			go(path[i], i == 0)
			for n: int in (240 if i == 0 else pace):
				await process_frame
				var last: Dictionary = app.window.budget.last_frame
				var ms := int(last.get("frame_usec", 0)) / 1000.0
				if ms < frame_ms:
					continue
				var noted: Dictionary = last.get("noted", {})
				var names: Array = noted.keys()
				names.sort_custom(func(a: Variant, b: Variant) -> bool: return int(noted[a]) > int(noted[b]))
				var parts: PackedStringArray = []
				for name: Variant in names.slice(0, 22):
					parts.append("%s %.1f" % [name, int(noted[name]) / 1000.0])
				print("ARR room=%s n=%d frame=%d ms=%.0f :: %s" % [path[i], n, int(last.get("frame", -1)), ms, ", ".join(parts)])
	quit(0)
