class_name LandAsk
extends RefCounted

const BANK: String = "bank"
const LAND: String = "land"
const SEA: String = "sea"
const FACE: String = "face"

static var _asking: bool = false
static var _hypothesis: Dictionary = {}
static var _stack: Array[Dictionary] = []

static func asking(hypothesis: Dictionary) -> void:
	_asking = true
	_hypothesis = hypothesis

static func stop() -> void:
	_asking = false
	_hypothesis = {}
	_stack.clear()

static func is_asking() -> bool:
	return _asking

static func begin() -> void:
	if _asking:
		_stack.append({})

static func end() -> Array:
	if not _asking or _stack.is_empty():
		return []
	var asked: Dictionary = _stack.pop_back()
	if not _stack.is_empty():
		_stack.back().merge(asked)
	var out: Array = asked.keys()
	out.sort()
	return out

static func _ask(question: String, otherwise: Variant) -> Variant:
	if not _stack.is_empty():
		_stack.back()[question] = true
	return _hypothesis.get(question, otherwise)

static func bank(laid: MapLayout, id: String, side: int, neighbours: Array) -> String:
	if not _asking:
		return land_bank(laid, id, side, neighbours)
	var across: PackedStringArray = []
	for n: Variant in neighbours:
		across.append(str(n))
	return str(_ask("%s|%s|%d|%s" % [BANK, id, side, ",".join(across)], ""))

static func land_at(laid: MapLayout, id: String, side: int, cell: Vector3i) -> bool:
	if not _asking:
		return land_land_at(laid, cell)
	return bool(_ask("%s|%s|%d|%d,%d" % [LAND, id, side, cell.x, cell.y], false))

static func sea_at(laid: MapLayout, id: String, side: int, cell: Vector3i) -> bool:
	if not _asking:
		return land_sea_at(laid, cell)
	return bool(_ask("%s|%s|%d|%d,%d" % [SEA, id, side, cell.x, cell.y], false))

static func face(id: String, side: int, rule: Callable) -> bool:
	if not _asking:
		return bool(rule.call())
	var none: bool = bool(rule.call())
	return bool(_ask("%s|%s|%d|%d" % [FACE, id, side, 1 if none else 0], none))

static func door_look(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, laid: MapLayout) -> String:
	var decided: EdgeDoors = EdgeDoors.of(catalogue)
	if decided != null:
		return decided.look_at(id, side)
	return str(SecretsHidden.known(catalogue, MapPresentation.door_look.bind(catalogue, overlay, id, side, laid)))

static func land_bank(laid: MapLayout, id: String, side: int, neighbours: Array) -> String:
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

static func land_land_at(laid: MapLayout, cell: Vector3i) -> bool:
	return laid.has_land() and laid.ground.at_cell(cell) > 0.5

static func land_sea_at(laid: MapLayout, cell: Vector3i) -> bool:
	return laid.has_land() and LandClasses.is_sea(LandRead.land_kind(laid, cell))

static func answers_of(question: String) -> Array:
	if question.begins_with(BANK + "|"):
		return ["", "cut", "bar"]
	if question.begins_with(FACE + "|"):
		return [true, false] if question.ends_with("|1") else [false, true]
	return [false, true]
