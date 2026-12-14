class_name FaceDepth
extends RefCounted


const MapElevation = preload("res://tools/found_gd/ground/map_elevation.gd")

static func face_depth(catalogue: MapCatalogue, id: String, side: int, on: MapLayout = null) -> float:
	var layout: MapLayout = on if on != null else catalogue.layout
	if layout.realised(id) and not layout.in_open_space(id):
		return 0.0
	var step: Dictionary = MapElevation.across(catalogue, id, side, layout)
	if step.is_empty():
		return land_face_depth(layout, id, side)
	if not bool(step.get("face", false)) or bool(step.get("ledge", false)) or bool(step.get("climb", false)) \
			or bool(step.get("aloft", false)) or str(step.get("kind", "")) == "tree":
		return 0.0
	var ground: float = float(step.get("ground", step.get("rise", 0.0)))
	if absf(ground) <= ReliefMaths.CLIFF_LEAST:
		return 0.0
	return (ElevationRead.CLIFF_REACH.z if ground > 0.0 else clampf(0.6 + 0.25 * absf(ground), ElevationRead.CLIFF_SHOULDER.x, ElevationRead.CLIFF_SHOULDER.y)) + MapElevation.FACE_CLEAR


static func land_face_depth(layout: MapLayout, id: String, side: int) -> float:
	if layout.frame_of(id) != MapLayout.WORLD or not layout.has_land() or layout.in_open_space(id) or ElevationRead.on_grid(layout, id):
		return 0.0
	var beside: Vector3i = layout.cell_of(id) + Grid.OFFSETS[side]
	if not layout.rooms_at(MapLayout.WORLD, beside).is_empty() or layout.covered(MapLayout.WORLD, beside):
		return 0.0
	var own: float = layout.ground.raise_of(id)
	var footprint: float = layout.footprint_level(beside)
	var land: float = (footprint if not is_nan(footprint) else layout.ground.at_cell(beside)) - layout.ground.ground_under(id)
	var edge: float = land if not is_nan(footprint) else land * 0.5
	var faced: bool = absf(own) > ElevationRead.SAME or (is_nan(footprint) and not ElevationRead.water_level(layout, id) and absf(edge) > MapElevation.CLIFF)
	var ground: float = edge - own
	if not faced or absf(ground) <= ReliefMaths.CLIFF_LEAST:
		return 0.0
	return (ReliefMaths.CLIFF_TOE.y if ground > 0.0 else ReliefMaths.CLIFF_WANDER) + MapElevation.FACE_CLEAR
