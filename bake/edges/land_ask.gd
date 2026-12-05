class_name LandAsk
extends SideAnswers

const BANK: String = "bank"
const LAND: String = "land"
const SEA: String = "sea"
const FACE: String = "face"

static var _asking: bool = false
static var _hypothesis: Dictionary = {}
static var _stack: Array[Dictionary] = []

static func asking(hypothesis: Dictionary) -> void:
	SideAnswers.use(LandAsk.new())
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

static func land() -> SideAnswers:
	return SideAnswers.new()

func bank(laid: MapLayout, id: String, side: int, neighbours: Array) -> String:
	if not _asking:
		return super.bank(laid, id, side, neighbours)
	var across: PackedStringArray = []
	for n: Variant in neighbours:
		across.append(str(n))
	return str(_ask("%s|%s|%d|%s" % [BANK, id, side, ",".join(across)], ""))

func land_at(laid: MapLayout, id: String, side: int, cell: Vector3i) -> bool:
	if not _asking:
		return super.land_at(laid, id, side, cell)
	return bool(_ask("%s|%s|%d|%d,%d" % [LAND, id, side, cell.x, cell.y], false))

func sea_at(laid: MapLayout, id: String, side: int, cell: Vector3i) -> bool:
	if not _asking:
		return super.sea_at(laid, id, side, cell)
	return bool(_ask("%s|%s|%d|%d,%d" % [SEA, id, side, cell.x, cell.y], false))

func face(id: String, side: int, rule: Callable) -> bool:
	if not _asking:
		return bool(rule.call())
	var none: bool = bool(rule.call())
	return bool(_ask("%s|%s|%d|%d" % [FACE, id, side, 1 if none else 0], none))

func door_look(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, laid: MapLayout) -> String:
	return EdgeWays.look_on(catalogue, overlay, id, side, laid)

static func answers_of(question: String) -> Array:
	if question.begins_with(BANK + "|"):
		return ["", "cut", "bar"]
	if question.begins_with(FACE + "|"):
		return [true, false] if question.ends_with("|1") else [false, true]
	return [false, true]
