class_name RockTop
extends RefCounted

## Draws the rock one stands on, in its foot room's view: the room on top has no land view of its own to draw it in. Where it stands,
## what it keeps clear and how it is walked is RockSite's.

## The drawn rock's node name.
const NODE: String = "RockTor"

## Adds the rock to `view` where a room stands on one over it, in the land's rock; true when it did.
static func build(view: MapRoomView, catalogue: MapCatalogue) -> bool:
	var top: String = RockSite.top_over(catalogue, view.id)
	var named: String = RockSite.piece() if not top.is_empty() else ""
	var mesh: Mesh = NatureMeshes.mesh(named) if not named.is_empty() else null
	if mesh == null:
		return false
	var node := MeshInstance3D.new()
	node.name = NODE
	node.mesh = mesh
	node.material_override = LandRock.skin_of(LandRock.under(view))
	node.transform = Transform3D(RectIndex.size_basis(catalogue.layout, view.id).inverse(), Vector3.ZERO) \
		* RockSite.placed(catalogue.layout, view.id, top, named)
	DrawReach.cast(node)
	view.add_child(node)
	return true
