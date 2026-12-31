class_name BridgeArch
extends RefCounted
const LapSpy_bridge_arch = preload("res://tools/lap_spy.gd")


const BENT: StringName = &"arch"
const SEGMENT: float = 0.5
const STEP: float = 0.05

static func slope(t: float) -> float:
	LapSpy_bridge_arch.lap("bridge_arch:10")
	if t <= 0.0 or t >= 1.0:
		LapSpy_bridge_arch.lap("bridge_arch:11")
		return 0.0
	LapSpy_bridge_arch.lap("bridge_arch:12")
	return PI * sin(TAU * t)

static func deck_of(view: Node3D) -> Node3D:
	LapSpy_bridge_arch.lap("bridge_arch:15")
	var holder: Node = view.get_node_or_null("Props/bridge") if view != null else null
	LapSpy_bridge_arch.lap("bridge_arch:16")
	if holder == null:
		LapSpy_bridge_arch.lap("bridge_arch:17")
		return null
	LapSpy_bridge_arch.lap("bridge_arch:18")
	for child: Node in holder.get_children():
		LapSpy_bridge_arch.lap("bridge_arch:19")
		if child is RoomObjectView:
			LapSpy_bridge_arch.lap("bridge_arch:20")
			return child as Node3D
	LapSpy_bridge_arch.lap("bridge_arch:21")
	return null

static func within(node: Node3D, above: Node) -> Transform3D:
	LapSpy_bridge_arch.lap("bridge_arch:24")
	var result := Transform3D.IDENTITY
	LapSpy_bridge_arch.lap("bridge_arch:25")
	var walker: Node = node
	LapSpy_bridge_arch.lap("bridge_arch:26")
	while walker != null and walker != above:
		LapSpy_bridge_arch.lap("bridge_arch:27")
		if walker is Node3D:
			LapSpy_bridge_arch.lap("bridge_arch:28")
			result = (walker as Node3D).transform * result
		LapSpy_bridge_arch.lap("bridge_arch:29")
		walker = walker.get_parent()
	LapSpy_bridge_arch.lap("bridge_arch:30")
	return result

static func drawn_profile(model: Node3D, scale_y: float) -> PackedFloat32Array:
	LapSpy_bridge_arch.lap("bridge_arch:33")
	var heights: PackedFloat32Array = model.get_meta(BridgeModel.PROFILE)
	LapSpy_bridge_arch.lap("bridge_arch:34")
	if is_equal_approx(scale_y, 1.0):
		LapSpy_bridge_arch.lap("bridge_arch:35")
		return heights
	LapSpy_bridge_arch.lap("bridge_arch:36")
	var drawn := heights.duplicate()
	LapSpy_bridge_arch.lap("bridge_arch:37")
	for i: int in drawn.size():
		LapSpy_bridge_arch.lap("bridge_arch:38")
		drawn[i] *= scale_y
	LapSpy_bridge_arch.lap("bridge_arch:39")
	return drawn

static func seat_floor_items(props: Node3D, model: Node3D, profile: PackedFloat32Array) -> void:
	LapSpy_bridge_arch.lap("bridge_arch:42")
	var deck := within(model, props)
	LapSpy_bridge_arch.lap("bridge_arch:43")
	var sink := BridgeModel.SINK * deck.basis.y.length() if model.has_meta(BridgeModel.SUNK) else 0.0
	LapSpy_bridge_arch.lap("bridge_arch:44")
	for child: Node in props.get_children():
		LapSpy_bridge_arch.lap("bridge_arch:45")
		var item := child as Node3D
		LapSpy_bridge_arch.lap("bridge_arch:46")
		if item == null or item.get_meta(MapProps.ANCHOR_META, "") != "floor":
			LapSpy_bridge_arch.lap("bridge_arch:47")
			continue
		LapSpy_bridge_arch.lap("bridge_arch:48")
		var point := deck.affine_inverse() * item.position
		LapSpy_bridge_arch.lap("bridge_arch:49")
		var width := TypedRead.num_of(model.get_meta(ObjectBridges.WIDTH_META, 0.0))
		LapSpy_bridge_arch.lap("bridge_arch:50")
		if absf(point.z) <= width * 0.5 and absf(point.x) <= ObjectBridges.DECK_LENGTH * 0.5:
			LapSpy_bridge_arch.lap("bridge_arch:51")
			Placement.hang_at(item, deck.origin.y - sink + DrawnGround.road_lift(profile, point.x / ObjectBridges.DECK_LENGTH + 0.5))

static func settle(view: MapRoomView, catalogue: MapCatalogue) -> void:
	LapSpy_bridge_arch.lap("bridge_arch:54")
	if view == null or catalogue == null or catalogue.layout == null:
		LapSpy_bridge_arch.lap("bridge_arch:55")
		return
	LapSpy_bridge_arch.lap("bridge_arch:56")
	var layout: MapLayout = catalogue.layout
	LapSpy_bridge_arch.lap("bridge_arch:57")
	var model := view.get_node_or_null("Props/bridge/" + BridgeModel.NODE) as Node3D
	LapSpy_bridge_arch.lap("bridge_arch:58")
	if model != null:
		LapSpy_bridge_arch.lap("bridge_arch:59")
		if model.has_meta(BridgeModel.PROFILE):
			LapSpy_bridge_arch.lap("bridge_arch:60")
			var frame := within(model, view)
			LapSpy_bridge_arch.lap("bridge_arch:61")
			var road: Dictionary = {"origin": frame.origin, "along": frame.basis.x.normalized(),
				"length": ObjectBridges.DECK_LENGTH * frame.basis.x.length(), "profile": drawn_profile(model, frame.basis.y.length())}
			LapSpy_bridge_arch.lap("bridge_arch:63")
			var arms: Array[Rect2] = arms_of(model)
			LapSpy_bridge_arch.lap("bridge_arch:64")
			if not arms.is_empty():
				LapSpy_bridge_arch.lap("bridge_arch:65")
				road["arms"] = arms
				LapSpy_bridge_arch.lap("bridge_arch:66")
				road["to_deck"] = frame.affine_inverse()
				LapSpy_bridge_arch.lap("bridge_arch:67")
				road["span"] = ObjectBridges.DECK_LENGTH
			LapSpy_bridge_arch.lap("bridge_arch:68")
			view.set_meta(DrawnGround.DECK_ARCH, road)
			LapSpy_bridge_arch.lap("bridge_arch:69")
			seat_floor_items(model.get_parent().get_parent() as Node3D, model, road["profile"])
			LapSpy_bridge_arch.lap("bridge_arch:70")
			for other: MapRoomView in siblings(view, MapLayout.river_under(layout, view.id)):
				LapSpy_bridge_arch.lap("bridge_arch:71")
				link(view, other)
		LapSpy_bridge_arch.lap("bridge_arch:72")
		return
	LapSpy_bridge_arch.lap("bridge_arch:73")
	if layout.ground.deck_arch(view.id) > 0.0:
		LapSpy_bridge_arch.lap("bridge_arch:74")
		var record: Dictionary = apply(view, catalogue)
		LapSpy_bridge_arch.lap("bridge_arch:75")
		var river: String = MapLayout.river_under(layout, view.id)
		LapSpy_bridge_arch.lap("bridge_arch:76")
		if not record.is_empty() and not river.is_empty():
			LapSpy_bridge_arch.lap("bridge_arch:77")
			for other: MapRoomView in siblings(view, river):
				LapSpy_bridge_arch.lap("bridge_arch:78")
				link(view, other)
		LapSpy_bridge_arch.lap("bridge_arch:79")
		return
	LapSpy_bridge_arch.lap("bridge_arch:80")
	var bridge: String = LandRead.under_bridge(layout, view.id)
	LapSpy_bridge_arch.lap("bridge_arch:81")
	if bridge.is_empty():
		LapSpy_bridge_arch.lap("bridge_arch:82")
		return
	LapSpy_bridge_arch.lap("bridge_arch:83")
	for other: MapRoomView in siblings(view, bridge):
		LapSpy_bridge_arch.lap("bridge_arch:84")
		if other.has_meta(DrawnGround.DECK_ARCH):
			LapSpy_bridge_arch.lap("bridge_arch:85")
			link(other, view)
			LapSpy_bridge_arch.lap("bridge_arch:86")
			return

static func arms_of(model: Node3D) -> Array[Rect2]:
	LapSpy_bridge_arch.lap("bridge_arch:89")
	var openings: Array = TypedRead.arr_of(model.get_meta(BridgeModel.OPENINGS, []))
	LapSpy_bridge_arch.lap("bridge_arch:90")
	if openings.is_empty():
		LapSpy_bridge_arch.lap("bridge_arch:91")
		return []
	LapSpy_bridge_arch.lap("bridge_arch:92")
	return DeckSpans.deck_rects(0, openings, TypedRead.num_of(model.get_meta(ObjectBridges.WIDTH_META))).slice(1)

static func siblings(view: Node3D, id: String) -> Array[MapRoomView]:
	LapSpy_bridge_arch.lap("bridge_arch:95")
	var found: Array[MapRoomView] = []
	LapSpy_bridge_arch.lap("bridge_arch:96")
	var parent: Node = view.get_parent()
	LapSpy_bridge_arch.lap("bridge_arch:97")
	if parent == null:
		LapSpy_bridge_arch.lap("bridge_arch:98")
		return found
	LapSpy_bridge_arch.lap("bridge_arch:99")
	for child: Node in parent.get_children():
		LapSpy_bridge_arch.lap("bridge_arch:100")
		var other := child as MapRoomView
		LapSpy_bridge_arch.lap("bridge_arch:101")
		if other != null and other != view and other.id == id and not other.is_queued_for_deletion():
			LapSpy_bridge_arch.lap("bridge_arch:102")
			found.append(other)
	LapSpy_bridge_arch.lap("bridge_arch:103")
	return found

static func apply(view: MapRoomView, catalogue: MapCatalogue) -> Dictionary:
	LapSpy_bridge_arch.lap("bridge_arch:106")
	if view == null or catalogue == null or not view.bridge:
		LapSpy_bridge_arch.lap("bridge_arch:107")
		return {}
	LapSpy_bridge_arch.lap("bridge_arch:108")
	var rise: float = catalogue.layout.ground.deck_arch(view.id)
	LapSpy_bridge_arch.lap("bridge_arch:109")
	var deck: Node3D = deck_of(view)
	LapSpy_bridge_arch.lap("bridge_arch:110")
	if rise <= 0.0 or deck == null or (deck is RoomObjectView and (deck as RoomObjectView).turn != 0):
		LapSpy_bridge_arch.lap("bridge_arch:111")
		return {}
	LapSpy_bridge_arch.lap("bridge_arch:112")
	var frame: Transform3D = within(deck, view)
	LapSpy_bridge_arch.lap("bridge_arch:113")
	var up: float = (view.transform.basis * frame.basis).y.length()
	LapSpy_bridge_arch.lap("bridge_arch:114")
	bend(deck, rise / maxf(up, 0.0001))
	LapSpy_bridge_arch.lap("bridge_arch:115")
	var record: Dictionary = {"rise": rise, "origin": frame.origin, "along": frame.basis.x.normalized(),
		"length": ObjectBridges.DECK_LENGTH * frame.basis.x.length()}
	LapSpy_bridge_arch.lap("bridge_arch:117")
	view.set_meta(DrawnGround.DECK_ARCH, record)
	LapSpy_bridge_arch.lap("bridge_arch:118")
	return record

static func link(bridge_view: MapRoomView, river_view: MapRoomView) -> void:
	LapSpy_bridge_arch.lap("bridge_arch:121")
	if river_view == null or bridge_view == null or not bridge_view.has_meta(DrawnGround.DECK_ARCH):
		LapSpy_bridge_arch.lap("bridge_arch:122")
		return
	LapSpy_bridge_arch.lap("bridge_arch:123")
	var record: Dictionary = (bridge_view.get_meta(DrawnGround.DECK_ARCH) as Dictionary).duplicate()
	LapSpy_bridge_arch.lap("bridge_arch:124")
	var across: Transform3D = river_view.transform.affine_inverse() * bridge_view.transform
	LapSpy_bridge_arch.lap("bridge_arch:125")
	var along: Vector3 = across.basis * Vector3(record["along"])
	LapSpy_bridge_arch.lap("bridge_arch:126")
	record["origin"] = across * Vector3(record["origin"])
	LapSpy_bridge_arch.lap("bridge_arch:127")
	record["length"] = float(record["length"]) * along.length()
	LapSpy_bridge_arch.lap("bridge_arch:128")
	record["along"] = along.normalized()
	LapSpy_bridge_arch.lap("bridge_arch:129")
	if record.has("to_deck"):
		LapSpy_bridge_arch.lap("bridge_arch:130")
		var to_deck: Transform3D = record["to_deck"]
		LapSpy_bridge_arch.lap("bridge_arch:131")
		record["to_deck"] = to_deck * across.affine_inverse()
	LapSpy_bridge_arch.lap("bridge_arch:132")
	river_view.set_meta(DrawnGround.DECK_ARCH, record)

static func bend(deck: Node3D, rise: float) -> void:
	LapSpy_bridge_arch.lap("bridge_arch:135")
	if deck == null or rise <= 0.0 or deck.has_meta(BENT):
		LapSpy_bridge_arch.lap("bridge_arch:136")
		return
	LapSpy_bridge_arch.lap("bridge_arch:137")
	deck.set_meta(BENT, rise)
	LapSpy_bridge_arch.lap("bridge_arch:138")
	for found: Node in deck.find_children("*", "MeshInstance3D", true, false):
		LapSpy_bridge_arch.lap("bridge_arch:139")
		var piece := found as MeshInstance3D
		LapSpy_bridge_arch.lap("bridge_arch:140")
		if piece.mesh == null:
			LapSpy_bridge_arch.lap("bridge_arch:141")
			continue
		LapSpy_bridge_arch.lap("bridge_arch:142")
		var frame: Transform3D = within(piece, deck)
		LapSpy_bridge_arch.lap("bridge_arch:143")
		var bent: ArrayMesh = bent_mesh(cut(piece.mesh, frame), frame,
			func(x: float, _z: float) -> float: return rise * DrawnGround.deck_profile(x / ObjectBridges.DECK_LENGTH + 0.5),
			func(x: float, _z: float) -> Vector2: return Vector2(rise * slope(x / ObjectBridges.DECK_LENGTH + 0.5) / ObjectBridges.DECK_LENGTH, 0.0))
		LapSpy_bridge_arch.lap("bridge_arch:146")
		if bent != null:
			LapSpy_bridge_arch.lap("bridge_arch:147")
			piece.mesh = bent

static func bend_arms(model: Node3D, profile: PackedFloat32Array) -> void:
	LapSpy_bridge_arch.lap("bridge_arch:150")
	var arms: Array[Rect2] = arms_of(model)
	LapSpy_bridge_arch.lap("bridge_arch:151")
	for child: Node in model.get_children():
		LapSpy_bridge_arch.lap("bridge_arch:152")
		var built := child as RoomObjectView
		LapSpy_bridge_arch.lap("bridge_arch:153")
		if built == null:
			LapSpy_bridge_arch.lap("bridge_arch:154")
			continue
		LapSpy_bridge_arch.lap("bridge_arch:155")
		for arm: Rect2 in arms:
			LapSpy_bridge_arch.lap("bridge_arch:156")
			if arm.has_point(Vector2(built.position.x, built.position.z)):
				LapSpy_bridge_arch.lap("bridge_arch:157")
				bend_arm(model, built, arm, profile)

static func bend_arm(model: Node3D, built: RoomObjectView, arm: Rect2, profile: PackedFloat32Array) -> void:
	LapSpy_bridge_arch.lap("bridge_arch:160")
	var lift: Callable = func(x: float, z: float) -> float:
		LapSpy_bridge_arch.lap("bridge_arch:161")
		return DrawnGround.arm_lift(profile, arm, Vector2(x, z), ObjectBridges.DECK_LENGTH)
	LapSpy_bridge_arch.lap("bridge_arch:162")
	for found: Node in built.find_children("*", "MeshInstance3D", true, false):
		LapSpy_bridge_arch.lap("bridge_arch:163")
		var piece := found as MeshInstance3D
		LapSpy_bridge_arch.lap("bridge_arch:164")
		if piece.mesh == null:
			LapSpy_bridge_arch.lap("bridge_arch:165")
			continue
		LapSpy_bridge_arch.lap("bridge_arch:166")
		var frame: Transform3D = within(piece, model)
		LapSpy_bridge_arch.lap("bridge_arch:167")
		var bent: ArrayMesh = bent_mesh(cut(piece.mesh, frame, true), frame, lift, steep_of(lift))
		LapSpy_bridge_arch.lap("bridge_arch:168")
		if bent != null:
			LapSpy_bridge_arch.lap("bridge_arch:169")
			piece.mesh = bent

static func steep_of(lift: Callable) -> Callable:
	LapSpy_bridge_arch.lap("bridge_arch:172")
	return func(x: float, z: float) -> Vector2:
		LapSpy_bridge_arch.lap("bridge_arch:173")
		return Vector2(TypedRead.num_of(lift.call(x + STEP, z)) - TypedRead.num_of(lift.call(x - STEP, z)),
			TypedRead.num_of(lift.call(x, z + STEP)) - TypedRead.num_of(lift.call(x, z - STEP))) / (2.0 * STEP)

static func cut(mesh: Mesh, frame: Transform3D, both_ways: bool = false) -> Mesh:
	LapSpy_bridge_arch.lap("bridge_arch:177")
	var along := Vector3(absf(frame.basis.x.x), absf(frame.basis.y.x), absf(frame.basis.z.x))
	LapSpy_bridge_arch.lap("bridge_arch:178")
	if both_ways:
		LapSpy_bridge_arch.lap("bridge_arch:179")
		along = along.max(Vector3(absf(frame.basis.x.z), absf(frame.basis.y.z), absf(frame.basis.z.z)))
	LapSpy_bridge_arch.lap("bridge_arch:180")
	if mesh is BoxMesh:
		LapSpy_bridge_arch.lap("bridge_arch:181")
		var box := mesh as BoxMesh
		LapSpy_bridge_arch.lap("bridge_arch:182")
		var runs: Vector3 = box.size * along
		LapSpy_bridge_arch.lap("bridge_arch:183")
		if maxf(runs.x, maxf(runs.y, runs.z)) <= SEGMENT:
			LapSpy_bridge_arch.lap("bridge_arch:184")
			return mesh
		LapSpy_bridge_arch.lap("bridge_arch:185")
		var copy := box.duplicate() as BoxMesh
		LapSpy_bridge_arch.lap("bridge_arch:186")
		copy.subdivide_width = maxi(box.subdivide_width, ceili(runs.x / SEGMENT) - 1)
		LapSpy_bridge_arch.lap("bridge_arch:187")
		copy.subdivide_height = maxi(box.subdivide_height, ceili(runs.y / SEGMENT) - 1)
		LapSpy_bridge_arch.lap("bridge_arch:188")
		copy.subdivide_depth = maxi(box.subdivide_depth, ceili(runs.z / SEGMENT) - 1)
		LapSpy_bridge_arch.lap("bridge_arch:189")
		return copy
	LapSpy_bridge_arch.lap("bridge_arch:190")
	if mesh is CylinderMesh:
		LapSpy_bridge_arch.lap("bridge_arch:191")
		var cylinder := mesh as CylinderMesh
		LapSpy_bridge_arch.lap("bridge_arch:192")
		var run: float = cylinder.height * along.y
		LapSpy_bridge_arch.lap("bridge_arch:193")
		if run <= SEGMENT:
			LapSpy_bridge_arch.lap("bridge_arch:194")
			return mesh
		LapSpy_bridge_arch.lap("bridge_arch:195")
		var copy := cylinder.duplicate() as CylinderMesh
		LapSpy_bridge_arch.lap("bridge_arch:196")
		copy.rings = maxi(cylinder.rings, ceili(run / SEGMENT) - 1)
		LapSpy_bridge_arch.lap("bridge_arch:197")
		return copy
	LapSpy_bridge_arch.lap("bridge_arch:198")
	return mesh

static func used_vertices(arrays: Array, count: int) -> PackedByteArray:
	LapSpy_bridge_arch.lap("bridge_arch:201")
	var used := PackedByteArray()
	LapSpy_bridge_arch.lap("bridge_arch:202")
	used.resize(count)
	LapSpy_bridge_arch.lap("bridge_arch:203")
	var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] is PackedInt32Array else PackedInt32Array()
	LapSpy_bridge_arch.lap("bridge_arch:204")
	if order.is_empty():
		LapSpy_bridge_arch.lap("bridge_arch:205")
		used.fill(1)
	LapSpy_bridge_arch.lap("bridge_arch:206")
	for index: int in order:
		LapSpy_bridge_arch.lap("bridge_arch:207")
		used[index] = 1
	LapSpy_bridge_arch.lap("bridge_arch:208")
	return used

static func bent_mesh(mesh: Mesh, frame: Transform3D, lift: Callable, steep: Callable) -> ArrayMesh:
	LapSpy_bridge_arch.lap("bridge_arch:211")
	var result := ArrayMesh.new()
	LapSpy_bridge_arch.lap("bridge_arch:212")
	var back: Transform3D = frame.affine_inverse()
	LapSpy_bridge_arch.lap("bridge_arch:213")
	var turn: Basis = frame.basis.inverse().transposed()
	LapSpy_bridge_arch.lap("bridge_arch:214")
	for surface: int in range(mesh.get_surface_count()):
		LapSpy_bridge_arch.lap("bridge_arch:215")
		var arrays: Array = GpuReadback.arrays(mesh, surface)
		LapSpy_bridge_arch.lap("bridge_arch:216")
		if arrays.is_empty() or arrays[Mesh.ARRAY_VERTEX] == null:
			LapSpy_bridge_arch.lap("bridge_arch:217")
			continue
		LapSpy_bridge_arch.lap("bridge_arch:218")
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		LapSpy_bridge_arch.lap("bridge_arch:219")
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
		LapSpy_bridge_arch.lap("bridge_arch:220")
		var used: PackedByteArray = used_vertices(arrays, vertices.size())
		LapSpy_bridge_arch.lap("bridge_arch:221")
		for i: int in range(vertices.size()):
			LapSpy_bridge_arch.lap("bridge_arch:222")
			if used[i] == 0:
				LapSpy_bridge_arch.lap("bridge_arch:223")
				continue
			LapSpy_bridge_arch.lap("bridge_arch:224")
			var at: Vector3 = frame * vertices[i]
			LapSpy_bridge_arch.lap("bridge_arch:225")
			var rise: float = lift.call(at.x, at.z)
			LapSpy_bridge_arch.lap("bridge_arch:226")
			vertices[i] = back * (at + Vector3.UP * rise)
			LapSpy_bridge_arch.lap("bridge_arch:227")
			if i < normals.size():
				LapSpy_bridge_arch.lap("bridge_arch:228")
				var normal: Vector3 = (turn * normals[i]).normalized()
				LapSpy_bridge_arch.lap("bridge_arch:229")
				var tilt: Vector2 = steep.call(at.x, at.z)
				LapSpy_bridge_arch.lap("bridge_arch:230")
				normal -= Vector3(tilt.x, 0.0, tilt.y) * normal.y
				LapSpy_bridge_arch.lap("bridge_arch:231")
				normals[i] = (frame.basis.transposed() * normal).normalized()
		LapSpy_bridge_arch.lap("bridge_arch:232")
		arrays[Mesh.ARRAY_VERTEX] = vertices
		LapSpy_bridge_arch.lap("bridge_arch:233")
		if not normals.is_empty():
			LapSpy_bridge_arch.lap("bridge_arch:234")
			arrays[Mesh.ARRAY_NORMAL] = normals
		LapSpy_bridge_arch.lap("bridge_arch:235")
		var primitive: int = Mesh.PRIMITIVE_TRIANGLES
		LapSpy_bridge_arch.lap("bridge_arch:236")
		if mesh is ArrayMesh:
			LapSpy_bridge_arch.lap("bridge_arch:237")
			primitive = (mesh as ArrayMesh).surface_get_primitive_type(surface)
		LapSpy_bridge_arch.lap("bridge_arch:238")
		GpuReadback.add_held(result, primitive, arrays)
		LapSpy_bridge_arch.lap("bridge_arch:239")
		var material: Material = mesh.surface_get_material(surface)
		LapSpy_bridge_arch.lap("bridge_arch:240")
		if material != null:
			LapSpy_bridge_arch.lap("bridge_arch:241")
			result.surface_set_material(result.get_surface_count() - 1, material)
	LapSpy_bridge_arch.lap("bridge_arch:242")
	return result if result.get_surface_count() > 0 else null
