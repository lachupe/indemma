class_name RockTop
extends RefCounted

## Draws the rock one stands on, in its foot room's view: the room on top has no land view of its own to draw it in. Where it stands,
## what it keeps clear and how it is walked is RockSite's.

## The drawn rock's node name.
const NODE: String = "RockTor"

## The registered rock piece whose model is installed, "" for none: then nothing of a rock is drawn and the old way is.
static func model() -> String:
	var named: String = RockSite.piece()
	return named if not named.is_empty() and ResourceLoader.exists(TypedRead.text(ImportedPieces.row(named), "path")) else ""

## Whether room `id` is the top of a rock that is drawn.
static func stands_on_one(catalogue: MapCatalogue, id: String) -> bool:
	return not RockSite.foot_of(catalogue, id).is_empty() and not model().is_empty()

## Whether the drawn rock takes the place of the way `direction` of room `id`.
static func draws_way(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	var other: String = RockSite.top_over(catalogue, id) if direction == "up" else RockSite.foot_of(catalogue, id)
	return not other.is_empty() and not model().is_empty()

## Adds the rock to `view` where a room stands on one over it, in the land's rock; true when it did.
static func build(view: MapRoomView, catalogue: MapCatalogue) -> bool:
	var top: String = RockSite.top_over(catalogue, view.id)
	var named: String = model() if not top.is_empty() else ""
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
