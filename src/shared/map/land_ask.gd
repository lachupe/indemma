class_name LandAsk
extends RefCounted
## The land's three answers the side rules read (FEAT.517; the user, 2026-12-05: "Lets try to break it and make the map reproducible"),
## the one door through which MapPresentation.boundary() and SideWater reach the land:
##   bank  the bank the river's bend made of a side (WorldSurface.banks, surface.json): "cut", "bar" or "" (MapPresentation.river_bank())
##   land  whether the land stands out of the sea at a cell's middle (GroundHeight.at_cell() > 0.5): a water room's side onto land
##   sea   whether the land's class at a cell is the sea (LandClasses.is_sea(LayoutLand.land_kind())): a land room's shore
##   face  whether a raised room's face of rock closes a side (MapPresentation.boundary(): the rise and the floors read the land); its
##         answer with no land is the rule's own on the layout without land, written into the question (`face|room|side|0` or `|1`)
## The game asks the land it loaded. The edge step's producer loads no land (bake/steps/bake_edges.gd) and asks with a HYPOTHESIS
## instead (asking()): each question is answered from the hypothesis ("", false, false where it says nothing) and noted against every
## record being made (begin()/end()), so the step can give, per record, the record under each answer (EdgeWays.land_if()) and the bake
## pick the one its own land answers (bake/edge_land.py). A question names its face: `kind|room|side|...`.

const BANK: String = "bank"
const LAND: String = "land"
const SEA: String = "sea"
const FACE: String = "face"

static var _asking: bool = false
static var _hypothesis: Dictionary = {}
## The questions asked while each record on the stack was made: [{question: true}], innermost last.
static var _stack: Array[Dictionary] = []

## Asks with `hypothesis` {question: answer} from now on (the edge step's producer, which loads no land).
static func asking(hypothesis: Dictionary) -> void:
	_asking = true
	_hypothesis = hypothesis

static func stop() -> void:
	_asking = false
	_hypothesis = {}
	_stack.clear()

static func is_asking() -> bool:
	return _asking

## A record is being made: the questions asked until end() are its own (and every outer record's).
static func begin() -> void:
	if _asking:
		_stack.append({})

## The record is made: the questions asked since begin(), sorted.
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

## The bank the river's bend made of room `id`'s side `side`, from its own record or the record of a room across on the side back.
static func bank(laid: MapLayout, id: String, side: int, neighbours: Array) -> String:
	if _asking:
		var across: PackedStringArray = []
		for n: Variant in neighbours:
			across.append(str(n))
		return str(_ask("%s|%s|%d|%s" % [BANK, id, side, ",".join(across)], ""))
	if laid == null or laid.ground == null or laid.ground.surface == null:
		return ""
	var banks: Dictionary = laid.ground.surface.banks
	if banks.is_empty():
		return ""
	var letter: String = MapPresentation.SIDES[side].substr(0, 1)
	var own: Variant = (banks.get(id, {}) as Dictionary).get(letter)
	if own != null:
		return str(own)
	var back: String = MapPresentation.SIDES[(side + 2) % 4].substr(0, 1)
	for neighbor: Variant in neighbours:
		var theirs: Variant = (banks.get(str(neighbor), {}) as Dictionary).get(back)
		if theirs != null:
			return str(theirs)
	return ""

## Whether the land stands out of the sea at the middle of the cell across room `id`'s side `side` (the cell `cell`).
static func land_at(laid: MapLayout, id: String, side: int, cell: Vector3i) -> bool:
	if _asking:
		return bool(_ask("%s|%s|%d|%d,%d" % [LAND, id, side, cell.x, cell.y], false))
	return laid.has_land() and laid.ground.at_cell(cell) > 0.5

## Whether the land's class at the cell across room `id`'s side `side` (the cell `cell`) is the sea.
static func sea_at(laid: MapLayout, id: String, side: int, cell: Vector3i) -> bool:
	if _asking:
		return bool(_ask("%s|%s|%d|%d,%d" % [SEA, id, side, cell.x, cell.y], false))
	return laid.has_land() and LandClasses.is_sea(LayoutLand.land_kind(laid, cell))

## Whether a raised room's face of rock closes room `id`'s side `side`: `rule` (MapPresentation.boundary()'s), on the land loaded; asked with
## no land, the rule's answer then is the question's own "no land" answer.
static func face(id: String, side: int, rule: Callable) -> bool:
	if _asking:
		var none: bool = bool(rule.call())
		return bool(_ask("%s|%s|%d|%d" % [FACE, id, side, 1 if none else 0], none))
	return bool(rule.call())

## The answers a question may have, its "no land" answer first.
static func answers_of(question: String) -> Array:
	if question.begins_with(BANK + "|"):
		return ["", "cut", "bar"]
	if question.begins_with(FACE + "|"):
		return [true, false] if question.ends_with("|1") else [false, true]
	return [false, true]
