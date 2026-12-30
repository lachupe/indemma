extends "res://tools/long_frames_probe.gd"

func run() -> void:
	create_timer(1500.0).timeout.connect(func() -> void: quit(2))
	InstanceSurround.threaded = true
	if not await load_world(HeadlessWorld.argument("start", local_reference("1"))):
		return
	begin_stats()
	var compare := HeadlessWorld.argument("compare", "") == "yes"
	var sides: SideDraw = app.window.sides
	for leg: String in HeadlessWorld.argument("legs", "").split(",", false):
		var stops := Array(leg.split(">", false)).map(func(stop: String) -> String:
			return outside(stop.trim_prefix("out:")) if stop.begins_with("out:") else stop)
		var path: Array[String] = [stops[0]]
		for i: int in range(1, stops.size()):
			path.append_array(ProbeRoute.way_to(app.catalogue, stops[i - 1], stops[i]))
		for i: int in path.size():
			go(path[i], i == 0)
			var worst := 0
			var under := 0.0
			var near := 0.0
			var discovery := 0.0
			var names_at: Array = []
			for n: int in (240 if i == 0 else pace):
				await process_frame
				var last: Dictionary = app.window.budget.last_frame
				var ms := int(last.get("frame_usec", 0)) / 1000
				var noted: Dictionary = last.get("noted", {})
				under = maxf(under, int(noted.get(&"side_draw.under_body", 0)) / 1000.0)
				near = maxf(near, int(noted.get(&"side_draw.upload", 0)) / 1000.0)
				discovery = maxf(discovery, int(noted.get(&"discovery", 0)) / 1000.0)
				if noted.has(&"step.surround"):
					var parts: Array = noted.keys().filter(func(name: Variant) -> bool: return str(name).begins_with("z.") or name == &"step.surround")
					print("SURROUND room=%s :: %s" % [path[i], ", ".join(PackedStringArray(parts.map(func(name: Variant) -> String: return "%s %.1f" % [name, int(noted[name]) / 1000.0])))])
				if ms >= 40:
					var top: Array = noted.keys()
					top.sort_custom(func(a: Variant, b: Variant) -> bool: return int(noted[a]) > int(noted[b]))
					print("SLOW room=%s after=%d ms=%d waits=%d :: %s" % [path[i], n, ms, sides._mesh_waits, ", ".join(PackedStringArray(top.slice(0, 7).map(func(name: Variant) -> String: return "%s %.0f" % [name, int(noted[name]) / 1000.0])))])
				if ms > worst:
					worst = ms
					names_at = noted.keys()
					names_at.sort_custom(func(a: Variant, b: Variant) -> bool: return int(noted[a]) > int(noted[b]))
					names_at = names_at.slice(0, 30).map(func(name: Variant) -> String: return "%s %.1f" % [name, int(noted[name]) / 1000.0])
			print("STEP room=%s%s worst=%d under_body=%.1f upload=%.1f discovery=%.1f :: %s" % [path[i], " jump" if i == 0 else "", worst, under, near, discovery, ", ".join(names_at)])
			if compare:
				same_as_new(sides, path[i])
	quit(0)

func outside(to: String) -> String:
	var seen := {to: true}
	var queue: Array[String] = [to]
	while not queue.is_empty():
		var here: String = queue.pop_front()
		if app.catalogue.layout.frame_of(here) == MapLayout.WORLD:
			return here
		for direction: String in ProbeRoute.DIRECTIONS:
			for target: String in app.catalogue.room_table.leads(here, direction):
				if not seen.has(target):
					seen[target] = true
					queue.append(target)
	return to

func digest(node: Node3D) -> Dictionary:
	var out: Dictionary = {}
	for holder: Node in node.get_children():
		if not holder.has_meta(&"side_kit_edge") and not str(holder.name).begins_with("Kit_"):
			continue
		var parts: Array = []
		for part: Node in holder.find_children("*", "GeometryInstance3D", true, false):
			var layer := part as MultiMeshInstance3D
			var mesh := part as MeshInstance3D
			var shape: Mesh = layer.multimesh.mesh if layer != null else (mesh.mesh if mesh != null else null)
			var name := part.get_class() if str(part.name).begins_with("@") else str(part.name)
			parts.append([name, BatchPoses.of(layer) if layer != null else [], shape.get_aabb() if shape != null else AABB(),
				str((part as GeometryInstance3D).material_override), (part as Node3D).position])
		out[str(holder.name)] = [parts, bool(holder.get_meta(&"side_kit_masked", false)), holder.get_meta(&"side_kit_closed", [])]
	return out

func same_as_new(sides: SideDraw, room: String) -> void:
	var wrong := 0
	var walls := 0
	var tiles := 0
	var counted := [sides.instances, sides.layers]
	for tile: Vector4i in sides.built.keys():
		if tile.x != sides._frame or tile == sides._steps_tile and not sides._steps.is_empty():
			continue
		tiles += 1
		var before := digest(sides.built[tile])
		sides.release(tile)
		sides.upload(tile)
		var after := digest(sides.built[tile])
		walls += after.size()
		for name: String in after:
			if before.get(name) != after[name]:
				wrong += 1
				var old: Array = before.get(name, [])
				print("DIFF room=", room, " tile=", tile, " ", name, " parts ", str(old[0] if not old.is_empty() else "none").left(500), " > ", str(after[name][0]).left(500), " state ", old[2] if old.size() > 2 else "none", " > ", after[name][2])
		for name: String in before:
			if not after.has(name):
				wrong += 1
				print("EXTRA room=", room, " tile=", tile, " ", name)
	print("SAME room=%s tiles=%d walls=%d wrong=%d waiting=%s counted=%s>%s" % [room, tiles, walls, wrong, sides.call(&"work_waits") if sides.has_method(&"work_waits") else "-", counted, [sides.instances, sides.layers]])

