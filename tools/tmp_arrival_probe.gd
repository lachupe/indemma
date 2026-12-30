extends "res://tools/long_frames_probe.gd"

func run() -> void:
	create_timer(1500.0).timeout.connect(func() -> void: quit(2))
	InstanceSurround.threaded = true
	if not await load_world(HeadlessWorld.argument("start", local_reference("1"))):
		return
	begin_stats()
	stages()
	stages()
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

func stages() -> void:
	var finishes := BuildingIndex.resolved(app.catalogue, "finishes")
	var plans: Array[Dictionary] = []
	for id: String in finishes:
		var plan := TypedRead.dict(TypedRead.dict(finishes, id), "plan")
		var ground := TypedRead.arr(plan, "miniature_ground")
		var sides := TypedRead.dict(TypedRead.dict(plan, "frames"), id)
		for side: String in sides:
			var rows: Array = TypedRead.arr(TypedRead.dict(sides, side), "rows").map(func(at: Variant) -> Dictionary: return TypedRead.dict_of(ground[int(at)]))
			if not rows.is_empty() and app.catalogue.layout.frame_of(id) == &"space:bree":
				plans.append({"placements": rows, "family": plan.get("family", "")})
	var spent := {}
	var clock := func(what: String, work: Callable) -> void:
		var from := Time.get_ticks_usec()
		work.call()
		spent[what] = int(spent.get(what, 0)) + Time.get_ticks_usec() - from
	var pieces := 0
	for plan: Dictionary in plans:
		pieces += (plan["placements"] as Array).size()
		clock.call("hash", func() -> void: hash(plan))
		clock.call("kit_of", func() -> void: HouseKitParts.kit_of(plan))
		var kit := HouseKitParts.kit_of(plan)
		clock.call("bays_in", func() -> void: HouseKitParts.bays_in(plan["placements"] as Array))
		clock.call("piece_for", func() -> void:
			for row: Dictionary in plan["placements"]:
				HouseKitParts.piece_for(row, kit))
		clock.call("fill", func() -> void: HouseKitParts.fill(plan))
		var pour := HouseKitCrown.Pour.new(true)
		clock.call("append (with fill)", func() -> void: HouseKitCrown.append_plan(plan, Vector3.ZERO, pour, pour, HouseKitCrown.Panes.new("", false)))
		clock.call("sheets", func() -> void: pour.press())
		clock.call("meshes", func() -> void:
			for key: String in pour.kinds:
				pour.mesh_of(key))
		clock.call("materials", func() -> void:
			for key: String in pour.kinds:
				pour.material_of(key))
		clock.call("nodes", func() -> void:
			for node: Node in pour.nodes():
				node.free())
	print("STAGES plans=", plans.size(), " pieces=", pieces, " ms=", spent.keys().map(func(what: Variant) -> String: return "%s %.1f" % [what, int(spent[what]) / 1000.0]))
