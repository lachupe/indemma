class_name BridgeArch
extends RefCounted


const BENT: StringName = &"arch"
const SEGMENT: float = 0.5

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

static func settle(view: MapRoomView, catalogue: MapCatalogue) -> void:
	if view == null or catalogue == null or catalogue.layout == null:
		return
	var layout: MapLayout = catalogue.layout
	var model := view.get_node_or_null("Props/bridge/" + BridgeModel.NODE) as Node3D
	if model != null:
		if model.has_meta(BridgeModel.PROFILE):
			var frame := within(model, view)
			view.set_meta(DrawnGround.DECK_ARCH, {"origin": frame.origin, "along": frame.basis.x.normalized(),
				"length": ObjectBridges.DECK_LENGTH * frame.basis.x.length(), "profile": model.get_meta(BridgeModel.PROFILE)})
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
		var bent: ArrayMesh = bent_mesh(cut(piece.mesh, frame), frame, rise)
		if bent != null:
			piece.mesh = bent

static func cut(mesh: Mesh, frame: Transform3D) -> Mesh:
	var along := Vector3(absf(frame.basis.x.x), absf(frame.basis.y.x), absf(frame.basis.z.x))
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
	return mesh

static func bent_mesh(mesh: Mesh, frame: Transform3D, rise: float) -> ArrayMesh:
	var result := ArrayMesh.new()
	var back: Transform3D = frame.affine_inverse()
	var turn: Basis = frame.basis.inverse().transposed()
	for surface: int in range(mesh.get_surface_count()):
		var arrays: Array = GpuReadback.arrays(mesh, surface)
		if arrays.is_empty() or arrays[Mesh.ARRAY_VERTEX] == null:
			continue
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
		for i: int in range(vertices.size()):
			var at: Vector3 = frame * vertices[i]
			var t: float = at.x / ObjectBridges.DECK_LENGTH + 0.5
			at.y += rise * DrawnGround.deck_profile(t)
			vertices[i] = back * at
			if i < normals.size():
				var normal: Vector3 = (turn * normals[i]).normalized()
				normal.x -= rise * slope(t) / ObjectBridges.DECK_LENGTH * normal.y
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
