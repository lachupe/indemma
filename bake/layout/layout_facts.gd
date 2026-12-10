class_name LayoutFacts
extends RefCounted

static func fill(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var layout: MapLayout = catalogue.layout
	var choice: GroundChoice = GroundChoice.of(layout)
	layout.take_grounds(choice.records(overlay))
	layout.space_grounds = choice.space_records(overlay)
	layout.storeys = Storeys.records(catalogue, overlay, layout)
	layout.buildings = MapBuildings.records(catalogue, overlay)
	layout.space_facts = SpaceFacts.records(catalogue, overlay, layout)
	layout.forest = ForestSeeds.records(catalogue, overlay)
	WaterFlow.field(catalogue)
	layout.sea_levels = SeaLevel.records(catalogue, overlay)
	layout.room_rows = GroundModel.room_rows(catalogue, overlay, layout)
