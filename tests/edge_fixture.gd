class_name EdgeFixture
extends RefCounted

static func bake(catalogue: MapCatalogue, overlay: MapOverlay) -> BakedEdges:
	LandAsk.asking({})
	var owner: EdgeWays = EdgeWays.owner_for(catalogue, overlay)
	var table: Dictionary = EdgeTable.build_of(owner, catalogue, owner.sides(), catalogue.rooms.keys())
	for record: Dictionary in table["edges"]:
		KitFace.annotate(catalogue, overlay, record)
	var parsed: Variant = JSON.parse_string(JSON.stringify(table, "", true))
	return BakedEdges.install(catalogue, parsed as Dictionary)
