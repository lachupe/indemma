class_name BridgeArch
extends RefCounted


const BENT: StringName = &"arch"
const SEGMENT: float = 0.5
const STEP: float = 0.05

static func slope(t: float) -> float:
	if t <= 0.0 or t >= 1.0:
		return 0.0
	return PI * sin(TAU * t)

static func deck_of(view: Node3D) -> Node3D:
	var holder: Node = view.get_node_or_null("Props/bridge") if view != null else null
	if holder == null:
		return null
	for child: Node in holder.get_children():
		if child is RoomObjectView:
			return child as Node3D
	return null

static func within(node: Node3D, above: Node) -> Transform3D:
	var result := Transform3D.IDENTITY
	var walker: Node = node
	while walker != null and walker != above:
		if walker is Node3D:
			result = (walker as Node3D).transform * result
		walker = walker.get_parent()
	return result

static func drawn_profile(model: Node3D, scale_y: float) -> PackedFloat32Array:
	var heights: PackedFloat32Array = model.get_meta(BridgeModel.PROFILE)
	if is_equal_approx(scale_y, 1.0):
		return heights
	var drawn := heights.duplicate()
	for i: int in drawn.size():
		drawn[i] *= scale_y
	return drawn

static func seat_floor_items(props: Node3D, model: Node3D, profile: PackedFloat32Array) -> void:
	var deck := within(model, props)
	var sink := BridgeModel.SINK * deck.basis.y.length() if model.has_meta(BridgeModel.SUNK) else 0.0
	for child: Node in props.get_children():
		var item := child as Node3D
		if item == null or item.get_meta(MapProps.ANCHOR_META, "") != "floor":
			continue
		var point := deck.affine_inverse() * item.position
		var width := TypedRead.num_of(model.get_meta(ObjectBridges.WIDTH_META, 0.0))
		var elbow: Vector2i = DeckElbow.of_model(model)
		if elbow != Vector2i.ZERO:
			var at := Vector2(point.x, point.z)
			if DeckElbow.holds(elbow, width, at):
				Placement.hang_at(item, deck.origin.y - sink + DrawnGround.elbow_lift(profile, elbow, at, ObjectBridges.DECK_LENGTH))
		elif absf(point.z) <= width * 0.5 and absf(point.x) <= ObjectBridges.DECK_LENGTH * 0.5:
			Placement.hang_at(item, deck.origin.y - sink + DrawnGround.road_lift(profile, point.x / ObjectBridges.DECK_LENGTH + 0.5))

static func settle(view: MapRoomView, catalogue: MapCatalogue) -> void:
	if view == null or catalogue == null or catalogue.layout == null:
		return
	var layout: MapLayout = catalogue.layout
	var model := view.get_node_or_null("Props/bridge/" + BridgeModel.NODE) as Node3D
	if model != null:
		if model.has_meta(BridgeModel.PROFILE):
			var frame := within(model, view)
			var road: Dictionary = {"origin": frame.origin, "along": frame.basis.x.normalized(),
				"length": ObjectBridges.DECK_LENGTH * frame.basis.x.length(), "profile": drawn_profile(model, frame.basis.y.length())}
			var arms: Array[Rect2] = arms_of(model)
			if not arms.is_empty():
				road["arms"] = arms
				road["to_deck"] = frame.affine_inverse()
				road["span"] = ObjectBridges.DECK_LENGTH
				road["elbow"] = DeckElbow.of_model(model)
			view.set_meta(DrawnGround.DECK_ARCH, road)
			seat_floor_items(model.get_parent().get_parent() as Node3D, model, road["profile"])
			for other: MapRoomView in siblings(view, MapLayout.river_under(layout, view.id)):
				link(view, other)
		return
	if layout.ground.deck_arch(view.id) > 0.0:
		var record: Dictionary = apply(view, catalogue)
		var river: String = MapLayout.river_under(layout, view.id)
		if not record.is_empty() and not river.is_empty():
			for other: MapRoomView in siblings(view, river):
				link(view, other)
		return
	var bridge: String = LandRead.under_bridge(layout, view.id)
	if bridge.is_empty():
		return
	for other: MapRoomView in siblings(view, bridge):
		if other.has_meta(DrawnGround.DECK_ARCH):
			link(other, view)
			return

static func arms_of(model: Node3D) -> Array[Rect2]:
	var openings: Array = TypedRead.arr_of(model.get_meta(BridgeModel.OPENINGS, []))
	if openings.is_empty():
		return []
	return DeckSpans.deck_rects(0, openings, TypedRead.num_of(model.get_meta(ObjectBridges.WIDTH_META))).slice(1)

static func siblings(view: Node3D, id: String) -> Array[MapRoomView]:
	var found: Array[MapRoomView] = []
	var parent: Node = view.get_parent()
	if parent == null:
		return found
	for child: Node in parent.get_children():
		var other := child as MapRoomView
		if other != null and other != view and other.id == id and not other.is_queued_for_deletion():
			found.append(other)
	return found

static func apply(view: MapRoomView, catalogue: MapCatalogue) -> Dictionary:
	if view == null or catalogue == null or not view.bridge:
		return {}
	var rise: float = catalogue.layout.ground.deck_arch(view.id)
	var deck: Node3D = deck_of(view)
	if rise <= 0.0 or deck == null or (deck is RoomObjectView and (deck as RoomObjectView).turn != 0):
		return {}
	var frame: Transform3D = within(deck, view)
	var up: float = (view.transform.basis * frame.basis).y.length()
	bend(deck, rise / maxf(up, 0.0001))
	var record: Dictionary = {"rise": rise, "origin": frame.origin, "along": frame.basis.x.normalized(),
		"length": ObjectBridges.DECK_LENGTH * frame.basis.x.length()}
	view.set_meta(DrawnGround.DECK_ARCH, record)
	return record

static func link(bridge_view: MapRoomView, river_view: MapRoomView) -> void:
	if river_view == null or bridge_view == null or not bridge_view.has_meta(DrawnGround.DECK_ARCH):
		return
	var record: Dictionary = (bridge_view.get_meta(DrawnGround.DECK_ARCH) as Dictionary).duplicate()
	var across: Transform3D = river_view.transform.affine_inverse() * bridge_view.transform
	var along: Vector3 = across.basis * Vector3(record["along"])
	record["origin"] = across * Vector3(record["origin"])
	record["length"] = float(record["length"]) * along.length()
	record["along"] = along.normalized()
	if record.has("to_deck"):
		var to_deck: Transform3D = record["to_deck"]
		record["to_deck"] = to_deck * across.affine_inverse()
	river_view.set_meta(DrawnGround.DECK_ARCH, record)

static func bend(deck: Node3D, rise: float) -> void:
	if deck == null or rise <= 0.0 or deck.has_meta(BENT):
		return
	deck.set_meta(BENT, rise)
	for found: Node in deck.find_children("*", "MeshInstance3D", true, false):
		var piece := found as MeshInstance3D
		if piece.mesh == null:
			continue
		var frame: Transform3D = within(piece, deck)
		var bent: ArrayMesh = bent_mesh(cut(piece.mesh, frame), frame,
			func(x: float, _z: float) -> float: return rise * DrawnGround.deck_profile(x / ObjectBridges.DECK_LENGTH + 0.5),
			func(x: float, _z: float) -> Vector2: return Vector2(rise * slope(x / ObjectBridges.DECK_LENGTH + 0.5) / ObjectBridges.DECK_LENGTH, 0.0))
		if bent != null:
			piece.mesh = bent

static func bend_arms(model: Node3D, profile: PackedFloat32Array) -> void:
	var arms: Array[Rect2] = arms_of(model)
	for child: Node in model.get_children():
		var built := child as RoomObjectView
		if built == null:
			continue
		for arm: Rect2 in arms:
			if arm.has_point(Vector2(built.position.x, built.position.z)):
				bend_arm(model, built, arm, profile)

static func bend_arm(model: Node3D, built: RoomObjectView, arm: Rect2, profile: PackedFloat32Array) -> void:
	var lift: Callable = func(x: float, z: float) -> float:
		return DrawnGround.arm_lift(profile, arm, Vector2(x, z), ObjectBridges.DECK_LENGTH)
	for found: Node in built.find_children("*", "MeshInstance3D", true, false):
		var piece := found as MeshInstance3D
		if piece.mesh == null:
			continue
		var frame: Transform3D = within(piece, model)
		var bent: ArrayMesh = bent_mesh(cut(piece.mesh, frame, true), frame, lift, steep_of(lift))
		if bent != null:
			piece.mesh = bent

static func steep_of(lift: Callable) -> Callable:
	return func(x: float, z: float) -> Vector2:
		return Vector2(TypedRead.num_of(lift.call(x + STEP, z)) - TypedRead.num_of(lift.call(x - STEP, z)),
			TypedRead.num_of(lift.call(x, z + STEP)) - TypedRead.num_of(lift.call(x, z - STEP))) / (2.0 * STEP)

static func cut(mesh: Mesh, frame: Transform3D, both_ways: bool = false) -> Mesh:
	var along := Vector3(absf(frame.basis.x.x), absf(frame.basis.y.x), absf(frame.basis.z.x))
	if both_ways:
		along = along.max(Vector3(absf(frame.basis.x.z), absf(frame.basis.y.z), absf(frame.basis.z.z)))
	if mesh is BoxMesh:
		var box := mesh as BoxMesh
		var runs: Vector3 = box.size * along
		if maxf(runs.x, maxf(runs.y, runs.z)) <= SEGMENT:
			return mesh
		var copy := box.duplicate() as BoxMesh
		copy.subdivide_width = maxi(box.subdivide_width, ceili(runs.x / SEGMENT) - 1)
		copy.subdivide_height = maxi(box.subdivide_height, ceili(runs.y / SEGMENT) - 1)
		copy.subdivide_depth = maxi(box.subdivide_depth, ceili(runs.z / SEGMENT) - 1)
		return copy
	if mesh is CylinderMesh:
		var cylinder := mesh as CylinderMesh
		var run: float = cylinder.height * along.y
		if run <= SEGMENT:
			return mesh
		var copy := cylinder.duplicate() as CylinderMesh
		copy.rings = maxi(cylinder.rings, ceili(run / SEGMENT) - 1)
		return copy
	return parted(mesh, frame, both_ways)

static func parted(mesh: Mesh, frame: Transform3D, both_ways: bool) -> Mesh:
	var result := ArrayMesh.new()
	var changed: bool = false
	for surface: int in range(mesh.get_surface_count()):
		if mesh is ArrayMesh and (mesh as ArrayMesh).surface_get_primitive_type(surface) != Mesh.PRIMITIVE_TRIANGLES:
			return mesh
		var arrays: Array = GpuReadback.arrays(mesh, surface)
		if arrays.is_empty() or arrays[Mesh.ARRAY_VERTEX] == null:
			return mesh
		var pairs: PackedInt32Array = part_long_edges(arrays, frame, both_ways)
		for kind: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2] as Array[int]:
			arrays[kind] = with_middles(arrays[kind], pairs)
		changed = changed or not pairs.is_empty()
		GpuReadback.add_held(result, Mesh.PRIMITIVE_TRIANGLES, arrays)
		var material: Material = mesh.surface_get_material(surface)
		if material != null:
			result.surface_set_material(result.get_surface_count() - 1, material)
	return result if changed else mesh

static func part_long_edges(arrays: Array, frame: Transform3D, both_ways: bool) -> PackedInt32Array:
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var spots := PackedVector2Array()
	for vertex: Vector3 in vertices:
		var at: Vector3 = frame * vertex
		spots.append(Vector2(at.x, at.z if both_ways else 0.0))
	var waiting := PackedInt32Array()
	if arrays[Mesh.ARRAY_INDEX] is PackedInt32Array:
		waiting = arrays[Mesh.ARRAY_INDEX]
	if waiting.is_empty():
		waiting = PackedInt32Array(range(vertices.size()))
	var pairs := PackedInt32Array()
	var done := PackedInt32Array()
	var middles: Dictionary[Vector2i, int] = {}
	while not waiting.is_empty():
		var next := PackedInt32Array()
		for t: int in range(0, waiting.size(), 3):
			var longest: int = 0
			var most: float = 0.0
			for side: int in range(3):
				var across: Vector2 = (spots[waiting[t + side]] - spots[waiting[t + (side + 1) % 3]]).abs()
				if maxf(across.x, across.y) > most:
					most = maxf(across.x, across.y)
					longest = side
			var a: int = waiting[t + longest]
			var b: int = waiting[t + (longest + 1) % 3]
			var c: int = waiting[t + (longest + 2) % 3]
			if most <= SEGMENT:
				done.append_array([a, b, c])
				continue
			var edge := Vector2i(mini(a, b), maxi(a, b))
			if not middles.has(edge):
				middles[edge] = spots.size()
				spots.append((spots[a] + spots[b]) * 0.5)
				pairs.append_array([a, b])
			next.append_array([a, middles[edge], c, middles[edge], b, c])
		waiting = next
	arrays[Mesh.ARRAY_INDEX] = done
	return pairs

static func with_middles(values: Variant, pairs: PackedInt32Array) -> Variant:
	if values is PackedVector3Array:
		var points: PackedVector3Array = values
		for k: int in range(0, pairs.size(), 2):
			points.append((points[pairs[k]] + points[pairs[k + 1]]) * 0.5)
		return points
	if values is PackedVector2Array:
		var spots: PackedVector2Array = values
		for k: int in range(0, pairs.size(), 2):
			spots.append((spots[pairs[k]] + spots[pairs[k + 1]]) * 0.5)
		return spots
	if values is PackedColorArray:
		var colours: PackedColorArray = values
		for k: int in range(0, pairs.size(), 2):
			colours.append(colours[pairs[k]].lerp(colours[pairs[k + 1]], 0.5))
		return colours
	if values is PackedFloat32Array:
		var tangents: PackedFloat32Array = values
		for k: int in range(0, pairs.size(), 2):
			for part: int in range(4):
				tangents.append(tangents[pairs[k] * 4 + part])
		return tangents
	return values

static func used_vertices(arrays: Array, count: int) -> PackedByteArray:
	var used := PackedByteArray()
	used.resize(count)
	var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] is PackedInt32Array else PackedInt32Array()
	if order.is_empty():
		used.fill(1)
	for index: int in order:
		used[index] = 1
	return used

static func bent_mesh(mesh: Mesh, frame: Transform3D, lift: Callable, steep: Callable) -> ArrayMesh:
	var result := ArrayMesh.new()
	var back: Transform3D = frame.affine_inverse()
	var turn: Basis = frame.basis.inverse().transposed()
	for surface: int in range(mesh.get_surface_count()):
		var arrays: Array = GpuReadback.arrays(mesh, surface)
		if arrays.is_empty() or arrays[Mesh.ARRAY_VERTEX] == null:
			continue
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
		var used: PackedByteArray = used_vertices(arrays, vertices.size())
		for i: int in range(vertices.size()):
			if used[i] == 0:
				continue
			var at: Vector3 = frame * vertices[i]
			var rise: float = lift.call(at.x, at.z)
			vertices[i] = back * (at + Vector3.UP * rise)
			if i < normals.size():
				var normal: Vector3 = (turn * normals[i]).normalized()
				var tilt: Vector2 = steep.call(at.x, at.z)
				normal -= Vector3(tilt.x, 0.0, tilt.y) * normal.y
				normals[i] = (frame.basis.transposed() * normal).normalized()
		arrays[Mesh.ARRAY_VERTEX] = vertices
		if not normals.is_empty():
			arrays[Mesh.ARRAY_NORMAL] = normals
		var primitive: int = Mesh.PRIMITIVE_TRIANGLES
		if mesh is ArrayMesh:
			primitive = (mesh as ArrayMesh).surface_get_primitive_type(surface)
		GpuReadback.add_held(result, primitive, arrays)
		var material: Material = mesh.surface_get_material(surface)
		if material != null:
			result.surface_set_material(result.get_surface_count() - 1, material)
	return result if result.get_surface_count() > 0 else null
