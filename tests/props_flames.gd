extends RefCounted

const BAND: float = 0.08
const NEAR: float = 0.05
const SAMPLE: int = 24

static func head_of(drawn: MeshInstance3D, at: float) -> Vector3:
	var box: AABB = drawn.mesh.get_aabb()
	var height: float = box.position.y + box.size.y * at
	var low := Vector3(INF, height, INF)
	var high := Vector3(-INF, height, -INF)
	for surface: int in range(drawn.mesh.get_surface_count()):
		var points: PackedVector3Array = drawn.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
		for point: Vector3 in points:
			if absf(point.y - height) <= box.size.y * BAND:
				low = Vector3(minf(low.x, point.x), height, minf(low.z, point.z))
				high = Vector3(maxf(high.x, point.x), height, maxf(high.z, point.z))
	return (low + high) * 0.5

static func flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

static func point_of(t, name: String, drawn: MeshInstance3D, point: Array) -> Vector3:
	var source := Vector3(float(point[0]), float(point[1]), float(point[2]))
	t.check(drawn.mesh.get_aabb().grow(NEAR).has_point(source), "%s: its flame's point lies on the model" % name)
	return source

static func burning_pieces() -> Dictionary:
	var burning: Dictionary = MapProps.FIRE_PIECES.duplicate()
	for name: String in ImportedPieces.names():
		var fire: Variant = ImportedPieces.value(name, "fire")
		if fire is Dictionary:
			burning[name] = fire
	return burning

static func on_models(t) -> void:
	var burning: Dictionary = burning_pieces()
	var seen: int = 0
	var off: Array[String] = []
	for name: String in burning:
		var node: MeshInstance3D = MapProps.kit_piece({"piece": name}, null)
		if node == null:
			continue
		seen += 1
		var flames: Array[Node] = node.find_children("*", "FireView", true, false)
		t.check(flames.size() == 1, "%s burns with one flame: %d" % [name, flames.size()])
		if flames.size() == 1:
			var spec: Dictionary = burning[name]
			var head: Vector3 = point_of(t, name, node, spec["point"] as Array) if spec.has("point") else head_of(node, float(spec["at"]))
			var apart: float = flat((flames[0] as Node3D).position * node.scale, head * node.scale)
			if apart > NEAR:
				off.append("%s %.3f m" % [name, apart])
		node.free()
	print("flames on their models: %d models, %d with the flame off the head: %s" % [seen, off.size(), ", ".join(off)])
	t.check(seen > 0 and off.is_empty(), "Every burning model's flame stands on its head: %s" % ", ".join(off))

static func on_map(t, catalogue: MapCatalogue, overlay: MapOverlay, every: bool = false) -> void:
	on_models(t)
	var asked: Array[String] = []
	for id: String in catalogue.room_table.ids():
		for name: String in overlay.room_props(catalogue, id):
			if PropNames.kind_of(name) in ["torch", "lamp", "brazier", "campfire"]:
				asked.append(id)
				break
	var burning: Dictionary = burning_pieces()
	var count: Dictionary = {"rooms": 0, "shell": 0, "flames": 0, "shell flames": 0, "flames off": 0, "shell flames off": 0,
		"lights off": 0, "torches without a flame": 0}
	var faults: Array[String] = []
	var step: int = 1 if every else maxi(1, asked.size() / SAMPLE)
	for index: int in range(0, asked.size(), step):
		var id: String = asked[index]
		var view := MapRoomView.new()
		t.root.add_child(view)
		view.build_map_room(catalogue, overlay, id)
		var shell: bool = CaveRoomField.of(view) != null
		MapProps.build(view, catalogue, overlay)
		count["rooms"] += 1
		count["shell"] += int(shell)
		var group: Node = view.get_node_or_null("Props")
		for holder: Node in (group.get_children() if group != null else []):
			var flames: Array[Node] = holder.find_children("*", "FireView", true, false)
			var lamps: Array[Node] = holder.find_children("PropLamp*", "OmniLight3D", true, false)
			var label: String = "%s of room %s" % [holder.get_meta("kind", ""), id]
			if str(holder.get_meta("kind", "")) == "torch" and not lamps.is_empty() and flames.is_empty():
				count["torches without a flame"] += 1
				faults.append(label + " has no flame")
			for flame: Node in flames:
				var drawn := flame.get_parent() as MeshInstance3D
				if drawn == null:
					continue
				for name: String in burning:
					if NatureMeshes.mesh(name) != drawn.mesh:
						continue
					count["flames"] += 1
					count["shell flames"] += int(shell)
					var head: Vector3 = head_of(drawn, float((burning[name] as Dictionary)["at"]))
					var apart: float = flat((flame as Node3D).position * drawn.scale, head * drawn.scale)
					if apart > NEAR:
						count["flames off"] += 1
						count["shell flames off"] += int(shell)
						faults.append("%s: the flame %.2f m off its head" % [label, apart])
					break
			if flames.is_empty():
				continue
			var burns_at: Vector3 = NatureMeshes.relative_transform(flames[0] as Node3D, holder as Node3D).origin
			for lamp: Node in lamps:
				var light_apart: float = flat(NatureMeshes.relative_transform(lamp as Node3D, holder as Node3D).origin, burns_at)
				if light_apart > NEAR:
					count["lights off"] += 1
					faults.append("%s: its light %.2f m from the flame" % [label, light_apart])
		view.free()
	print("flames in rooms (%s): %s" % ["all" if every else "sample", JSON.stringify(count)])
	t.check(count["flames"] > 0, "The sample draws burning models: %d" % count["flames"])
	t.check(faults.is_empty(), "Flames on their heads and lights at their flames: %d faults, %s" % [faults.size(), "; ".join(faults.slice(0, 8))])
