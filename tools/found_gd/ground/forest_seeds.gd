class_name ForestSeeds
extends RefCounted

const VOTERS: Array[String] = ["FIELD", "HILLS", "MOUNTAINS", "CITY"]
const DEFAULT_SEEDS: Array[String] = ["FOREST", "BRUSH"]


static func records(catalogue: MapCatalogue, overlay: MapOverlay) -> Dictionary:
	var specs: Dictionary = {}
	var regions: Dictionary = overlay.regions() if overlay != null else {}
	for region: Variant in regions:
		var entry: Variant = regions[region]
		if entry is Dictionary and (entry as Dictionary).get("filler") is Dictionary:
			specs[str(region)] = (entry as Dictionary)["filler"]
	var layout: MapLayout = catalogue.layout
	var seeds: Dictionary = {}
	var voters: Dictionary = {}
	var hills: Dictionary = {}
	for id: String in catalogue.room_table.ids():
		var at: Vector3i = layout.cell_of(id) if layout.frame_of(id) == MapLayout.WORLD else catalogue.room_table.coordinate(id)
		var cell := Vector2i(at.x, at.y)
		var terrain: String = str(catalogue.field(id, "terrain", ""))
		var region: String = overlay.region_of(catalogue, id)
		var spec: Dictionary = specs.get(region, {})
		if not spec.is_empty() and terrain in (spec.get("seeds", DEFAULT_SEEDS) as Array) \
				and not MapPresentation.is_indoor(catalogue, overlay, id, layout):
			if not seeds.has(cell):
				seeds[cell] = [region, at.z, []]
			(seeds[cell][2] as Array).append(id)
			continue
		if terrain == "HILLS" and not spec.is_empty():
			for dy: int in range(-1, 2):
				for dx: int in range(-1, 2):
					hills[cell + Vector2i(dx, dy)] = true
		if terrain in VOTERS and (terrain != "CITY" or not MapPresentation.is_indoor(catalogue, overlay, id, layout)):
			voters[cell] = true
	for cell: Vector2i in seeds:
		voters.erase(cell)
	return {"seeds": seeds, "voters": voters.keys(), "hills": hills.keys()}
