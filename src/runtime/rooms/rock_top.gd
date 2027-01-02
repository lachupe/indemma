class_name RockTop
extends RefCounted

const NODE: String = "RockTor"

static func model() -> String:
	var named: String = RockSite.piece()
	return named if not named.is_empty() and ResourceLoader.exists(TypedRead.text(ImportedPieces.row(named), "path")) else ""

static func stands_on_one(catalogue: MapCatalogue, id: String) -> bool:
	return not RockSite.foot_of(catalogue, id).is_empty() and not model().is_empty()

static func draws_way(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	var other: String = RockSite.top_over(catalogue, id) if direction == "up" else RockSite.foot_of(catalogue, id)
	return not other.is_empty() and not model().is_empty()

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
