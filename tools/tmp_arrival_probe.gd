extends "res://tools/long_frames_probe.gd"

func run() -> void:
	create_timer(1500.0).timeout.connect(func() -> void: quit(2))
	InstanceSurround.threaded = true
	if not await load_world(HeadlessWorld.argument("start", local_reference("1"))):
		return
	begin_stats()
	app.window.transparent_walls = false
	var compare := HeadlessWorld.argument("compare", "") == "yes"
	var sides: SideDraw = app.window.sides
	for leg: String in HeadlessWorld.argument("legs", "").split(",", false):
		var stops := leg.split(">", false)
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
					names_at = names_at.slice(0, 5).map(func(name: Variant) -> String: return "%s %.0f" % [name, int(noted[name]) / 1000.0])
			print("STEP room=%s%s worst=%d under_body=%.1f upload=%.1f discovery=%.1f :: %s" % [path[i], " jump" if i == 0 else "", worst, under, near, discovery, ", ".join(names_at)])
			if compare:
				same_as_new(sides, path[i])
	quit(0)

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
				look_of((part as GeometryInstance3D).material_override), (part as Node3D).position])
		out[str(holder.name)] = [parts, bool(holder.get_meta(&"side_kit_masked", false)), holder.get_meta(&"side_kit_closed", [])]
	return out

func look_of(material: Material) -> String:
	if material == null or not material.resource_path.is_empty():
		return material.resource_path if material != null else ""
	var said := PackedStringArray([material.get_class()])
	for field: Dictionary in material.get_property_list():
		if int(field["usage"]) & PROPERTY_USAGE_STORAGE == 0:
			continue
		var value: Variant = material.get(str(field["name"]))
		var inner := value as Resource if value is Resource else null
		said.append("%s=%s" % [field["name"], (inner.resource_path if not inner.resource_path.is_empty() else inner.get_class()) if inner != null else str(value)])
	return "|".join(said)

func what_differs(a: Array, b: Array) -> String:
	if a.is_empty() or b.is_empty():
		return "missing"
	var said := PackedStringArray()
	if a[1] != b[1]:
		said.append("masked %s > %s" % [a[1], b[1]])
	if a[2] != b[2]:
		said.append("state %s > %s" % [a[2], b[2]])
	var one: Array = a[0]
	var two: Array = b[0]
	if one.size() != two.size():
		said.append("parts %s > %s" % [one.map(func(x: Array) -> String: return x[0]), two.map(func(x: Array) -> String: return x[0])])
	for k: int in mini(one.size(), two.size()):
		for f: int in 5:
			if one[k][f] == two[k][f]:
				continue
			if f == 3:
				var x := str(one[k][3]).split("|")
				var y := str(two[k][3]).split("|")
				for m: int in maxi(x.size(), y.size()):
					var left := x[m] if m < x.size() else "-"
					var right := y[m] if m < y.size() else "-"
					if left != right:
						said.append("%s look %s > %s" % [one[k][0], left.left(160), right.left(160)])
			else:
				said.append("%s field %d %s > %s" % [one[k][0], f, str(one[k][f]).left(200), str(two[k][f]).left(200)])
	return "; ".join(said).left(1500)

func compared(kind: String, room: String, before: Dictionary, after: Dictionary) -> int:
	var wrong := 0
	for name: String in after:
		if before.get(name) != after[name]:
			wrong += 1
			print(kind, " room=", room, " ", name, " :: ", what_differs(before.get(name, []), after[name]))
	for name: String in before:
		if not after.has(name):
			wrong += 1
			print(kind, " EXTRA room=", room, " ", name)
	return wrong

func same_as_new(sides: SideDraw, room: String) -> void:
	var wrong := 0
	var control := 0
	if app.window.transparent_walls:
		print("NOT OFF: see-through walls")
	var walls := 0
	for tile: Vector4i in sides.built.keys():
		if tile.x != sides._frame or tile == sides._steps_tile and not sides._steps.is_empty():
			continue
		var before := digest(sides.built[tile])
		sides.release(tile)
		sides.upload(tile)
		var after := digest(sides.built[tile])
		sides.release(tile)
		sides.upload(tile)
		var again := digest(sides.built[tile])
		walls += after.size()
		wrong += compared("DIFF", room, before, after)
		control += compared("CONTROL", room, after, again)
	print("SAME room=%s walls=%d wrong=%d control=%d" % [room, walls, wrong, control])
