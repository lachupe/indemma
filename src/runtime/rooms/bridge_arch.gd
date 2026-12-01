class_name BridgeArch
extends RefCounted

# The arched deck of a bridge whose banks cannot rise (GroundHeight.deck_arch(), the bake's verdict; the user, 2026-10-07, TODO FIX.84): the
# deck's ends stay at the bank's level, on the roads, and its middle rises by the bake's arch_rise() (bake/settle.py: toward
# BRIDGE_CLEARANCE over the water's surface, a low arc of at most an eighth of the deck's span, the crown's underside clear of
# the water). Hobbiton's Bridge over the Water (2434) stands between a miniature's road and an instance's door, 1.5 over the
# Water; level, its deck was at a swimmer's head.
#
# The rise along the deck is GroundHeight.deck_profile(): a smooth hump, level at both ends (no kink where the road meets the deck) and
# at the crown, with no step anywhere. Two things follow it:
#   - what is drawn: bend() lifts every vertex of the bridge's prop (ObjectBridges.build_bridge(): the planks or
#     the slab, the beams, the rails or the parapet, the posts, a covered bridge's roof) by the rise at its place
#     along the deck, so that the bridge is whichever the words made it, of stone or wood, only arched. Long pieces
#     (a slab, a beam, a rail) are cut along the deck first so that they curve;
#   - what is walked: the record apply() leaves on the bridge's view and on the view of the river under it
#     (`deck_arch`), which ShapedRooms.surface_room() and GroundField.surface() add to the deck's height through
#     GroundHeight.deck_lift(), so that a figure on the deck stands on the arch and walks over it.
# Only bridges in the world's frame with their river run under them arch (MapLayout.settle_surface()).

## The meta on the bent prop: the rise it was bent by, in its own units.
const BENT: StringName = &"arch"
## How long a piece of a mesh along the deck may stay straight, in the deck's units.
const SEGMENT: float = 0.5

## GroundHeight.deck_profile()'s slope, for the normals.
static func slope(t: float) -> float:
	if t <= 0.0 or t >= 1.0:
		return 0.0
	return PI * sin(TAU * t)

## The deck of a bridge's view: the RoomObjectView under its bridge prop's holder, null for none.
static func deck_of(view: Node3D) -> Node3D:
	var holder: Node = view.get_node_or_null("Props/bridge") if view != null else null
	if holder == null:
		return null
	for child: Node in holder.get_children():
		if child is RoomObjectView:
			return child as Node3D
	return null

## `node`'s transform in the frame of its ancestor `above`.
static func within(node: Node3D, above: Node) -> Transform3D:
	var result := Transform3D.IDENTITY
	var walker: Node = node
	while walker != null and walker != above:
		if walker is Node3D:
			result = (walker as Node3D).transform * result
		walker = walker.get_parent()
	return result

## After the room of `view` is built with its props (MapWindow.make_room()). A bridge whose deck arches by the
## layout: its prop is bent, the record left on its view and on the view of the river run under it, where that is
## built already. The river run under such a bridge: it takes the record of the bridge's view, where that is built
## already. So whichever of the two is made second joins them; they are looked for among the view's siblings, since
## a window keeps its rooms in several places (shown, at rest, in a frame put away) and under one node.
static func settle(view: MapRoomView, catalogue: MapCatalogue) -> void:
	if view == null or catalogue == null or catalogue.layout == null:
		return
	var layout: MapLayout = catalogue.layout
	# A bridge drawn by a model brings its own arches (BridgeModel, FIX.491): its deck is not bent, nor its walk lifted.
	if BridgeModel.owns(view.get_node_or_null("Props/bridge")):
		return
	if layout.ground.deck_arch(view.id) > 0.0:
		var record: Dictionary = apply(view, catalogue)
		var river: String = LayoutLand.river_under(layout, view.id)
		if not record.is_empty() and not river.is_empty():
			for other: MapRoomView in siblings(view, river):
				link(view, other)
		return
	var bridge: String = LayoutLand.under_bridge(layout, view.id)
	if bridge.is_empty() or layout.ground.deck_arch(bridge) <= 0.0:
		return
	for other: MapRoomView in siblings(view, bridge):
		if other.has_meta(GroundHeight.DECK_ARCH):
			link(other, view)
			return

## The views of room `id` built under the same node as `view`.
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

## Arches the bridge of `view`, just built with its props, where the layout says its deck arches: bends the prop
## and leaves the record on the view. Returns the record, {} for a level deck.
static func apply(view: MapRoomView, catalogue: MapCatalogue) -> Dictionary:
	if view == null or catalogue == null or not view.bridge:
		return {}
	var rise: float = catalogue.layout.ground.deck_arch(view.id)
	var deck: Node3D = deck_of(view)
	# A deck that turns a corner (RoomObjectView.turn) stays level: the hump runs along one straight deck.
	if rise <= 0.0 or deck == null or (deck is RoomObjectView and (deck as RoomObjectView).turn != 0):
		return {}
	var frame: Transform3D = within(deck, view)
	# The view's own scale: the rise is the world's, the prop's vertices its own.
	var up: float = (view.transform.basis * frame.basis).y.length()
	bend(deck, rise / maxf(up, 0.0001))
	var record: Dictionary = {"rise": rise, "origin": frame.origin, "along": frame.basis.x.normalized(),
		"length": ObjectBridges.DECK_LENGTH * frame.basis.x.length()}
	view.set_meta(GroundHeight.DECK_ARCH, record)
	return record

## Gives the view of a river run under a bridge the arch of that bridge's deck, from the bridge's view and in the
## river's view's own frame, so that ShapedRooms.surface_room(), which finds the deck through the river's view, lifts
## it as it is drawn.
static func link(bridge_view: MapRoomView, river_view: MapRoomView) -> void:
	if river_view == null or bridge_view == null or not bridge_view.has_meta(GroundHeight.DECK_ARCH):
		return
	var record: Dictionary = (bridge_view.get_meta(GroundHeight.DECK_ARCH) as Dictionary).duplicate()
	var across: Transform3D = river_view.transform.affine_inverse() * bridge_view.transform
	var along: Vector3 = across.basis * Vector3(record["along"])
	record["origin"] = across * Vector3(record["origin"])
	record["length"] = float(record["length"]) * along.length()
	record["along"] = along.normalized()
	river_view.set_meta(GroundHeight.DECK_ARCH, record)

## Bends everything drawn under `deck` (a bridge's RoomObjectView, the deck along its X, DECK_LENGTH long about its
## middle) into the arch: each vertex up by `rise` times GroundHeight.deck_profile() at its place along the deck, each normal turned
## with the slope. Every mesh under it becomes its own (the shared boxes and cylinders are left as they are), a long
## box or cylinder cut along the deck first; the nodes keep their transforms and their materials.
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

## `mesh` with enough cuts along the deck (the X of `frame`'s parent) to curve: a box or a cylinder longer than
## SEGMENT that way, as a copy with more subdivisions; anything else as it is.
static func cut(mesh: Mesh, frame: Transform3D) -> Mesh:
	# How far each of the mesh's own axes runs along the deck.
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

## `mesh`, drawn at `frame` in the deck's own frame, bent into the arch of `rise` and given back in its own frame:
## null where it has no surface to bend.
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
			at.y += rise * GroundHeight.deck_profile(t)
			vertices[i] = back * at
			if i < normals.size():
				# The normal of a surface sheared up along the deck by the slope there.
				var normal: Vector3 = (turn * normals[i]).normalized()
				normal.x -= rise * slope(t) / ObjectBridges.DECK_LENGTH * normal.y
				normals[i] = (frame.basis.transposed() * normal).normalized()
		arrays[Mesh.ARRAY_VERTEX] = vertices
		if not normals.is_empty():
			arrays[Mesh.ARRAY_NORMAL] = normals
		var primitive: int = Mesh.PRIMITIVE_TRIANGLES
		if mesh is ArrayMesh:
			primitive = (mesh as ArrayMesh).surface_get_primitive_type(surface)
		result.add_surface_from_arrays(primitive, arrays)
		var material: Material = mesh.surface_get_material(surface)
		if material != null:
			result.surface_set_material(result.get_surface_count() - 1, material)
	return result if result.get_surface_count() > 0 else null
