class_name CutLeaf
extends RefCounted

static func cut_of(row: Dictionary, face: String) -> Dictionary:
	var leaf := TypedRead.dict(row, "leaf")
	var faces := TypedRead.dict(row, "faces")
	var hinged := TypedRead.dict(faces, TypedRead.text(leaf, "hinge"))
	if hinged.is_empty() or TypedRead.text(hinged, "frame") != TypedRead.text(TypedRead.dict(faces, face), "frame"):
		return {}
	return TypedRead.dict(leaf, "cut")

static func hang(view: MapRoomView, node: Node3D, cut: Dictionary, near: float, zero: float, turned: bool, stone: Material) -> WayLooks.Slab:
	var thick: float = TypedRead.num(cut, "thick")
	var leaf := WayLooks.Slab.new()
	leaf.name = WayLooks.PIECE
	leaf.mesh = mesh(cut)
	leaf.near = near
	leaf.far = thick - near
	leaf.half = SeatedSlab.outline(TypedRead.arr(cut, "front"))[-1].x
	var own: Material = SeatedSlab.own_stone(stone)
	SeatedSlab.wear(leaf, own)
	leaf.set_meta("made", "wall")
	node.add_child(leaf)
	var frame := Transform3D(Basis(Vector3.UP, PI) if turned else Basis(), Vector3(0.0, zero, 0.0))
	WayLid.hang_leaf(view, leaf, frame, Vector3.DOWN, Vector3(leaf.half, 0.0, -near), Vector3.ONE,
		Transform3D(Basis(), Vector3(-leaf.half, 0.0, 0.0)), WayLid.DOOR_SWING)
	var door := Door.of(leaf)
	door.fixed = true
	SeatedSlab.turn_stone(door, own)
	var tall: float = leaf.mesh.get_aabb().size.y
	node.add_child(WayObject.collider(Vector3(2.0 * leaf.half, tall, thick), frame * Vector3(0.0, tall * 0.5, thick * 0.5 - near)))
	return leaf

static func mesh(cut: Dictionary) -> Mesh:
	var front := SeatedSlab.outline(TypedRead.arr(cut, "front"))
	var back := SeatedSlab.outline(TypedRead.arr(cut, "back"))
	var thick: float = TypedRead.num(cut, "thick")
	var faces := SeatedSlab.Faces.new()
	faces.sheet(front, 0.0, Vector3.FORWARD)
	faces.sheet(back, thick, Vector3.BACK)
	faces.taper(front, back, 0.0, thick)
	return faces.mesh()
