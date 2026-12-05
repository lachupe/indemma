class_name LayoutFacts
extends RefCounted

static func fill(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var layout: MapLayout = catalogue.layout
	if not layout.ground is GroundChoice:
		GroundChoice.take(layout)
	var choice: GroundChoice = layout.ground as GroundChoice
	layout.grounds = choice.records(overlay)
	layout.space_grounds = choice.space_records(overlay)
	layout.storeys = Storeys.records(catalogue, overlay, layout)
	layout.buildings = MapBuildings.records(catalogue, overlay)
	layout.space_facts = SpaceFacts.records(catalogue, overlay, layout)
	layout.forest = ForestSeeds.records(catalogue, overlay)
	WaterFlow.field(catalogue)
	layout.sea_levels = SeaLevel.records(catalogue, overlay)
