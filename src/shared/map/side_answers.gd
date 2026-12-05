class_name SideAnswers
extends RefCounted

static var _current: SideAnswers = null

static func now() -> SideAnswers:
	if _current == null:
		_current = SideAnswers.new()
	return _current

static func use(answers: SideAnswers) -> void:
	_current = answers

func bank(laid: MapLayout, id: String, side: int, neighbours: Array) -> String:
	if laid == null or laid.ground == null or laid.ground.surface == null:
		return ""
	var banks: Dictionary = laid.ground.surface.banks
	if banks.is_empty():
		return ""
	var own: Variant = (banks.get(id, {}) as Dictionary).get(MapPresentation.SIDES[side].substr(0, 1))
	if own != null:
		return str(own)
	var back: String = MapPresentation.SIDES[(side + 2) % 4].substr(0, 1)
	for neighbor: Variant in neighbours:
		var theirs: Variant = (banks.get(str(neighbor), {}) as Dictionary).get(back)
		if theirs != null:
			return str(theirs)
	return ""

func land_at(laid: MapLayout, _id: String, _side: int, cell: Vector3i) -> bool:
	return laid.has_land() and laid.ground.at_cell(cell) > 0.5

func sea_at(laid: MapLayout, _id: String, _side: int, cell: Vector3i) -> bool:
	return laid.has_land() and LandClasses.is_sea(LayoutLand.land_kind(laid, cell))

func face(_id: String, _side: int, rule: Callable) -> bool:
	return bool(rule.call())

func door_look(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, laid: MapLayout) -> String:
	return MapPresentation.door_look(catalogue, overlay, id, side, laid)
