class_name PathRecord
extends RefCounted
const LapSpy_path_record = preload("res://tools/lap_spy.gd")

# One exit drawn as a trodden path instead of a line (docs/current/ground-and-ways.md, "Trodden paths"): what PathRules.find_all() found for an exit
# end, kept on the layout (MapLayout.paths, path_of()). A pair with a way back has one course, and both exit ends point
# at the same record; `from` is the end it was worked out from, whose named side it leaves by. The floors (P2), the
# land (P3) and the walker (P4) read it; nothing here is drawn.

## The kinds of course (docs/current/ground-and-ways.md, "Trodden paths").
## X: b beside a on a side across the exit's way; the path leaves by the named side and bends round into b.
const X: String = "X"
## W: over at most PathRules.MOST_FREE free cells, a breadth-first course; `river` when both rooms are water.
const W: String = "W"
## K: b on the diagonal ahead, a quarter turn at the corner of the open room between (`pivot`).
const K: String = "K"
## UNDER: water on to water two cells on, under the bridge between them (`pivot`): the channel runs on under the deck.
const UNDER: String = "UNDER"
## `pivot` where there is none.
const NO_PIVOT: String = ""
const CORNER_CLEAR: float = 0.5

## One crossing of a side on the course: the cell the course leaves by it (x east, y north, on the from room's storey),
## the side of that cell (west, north, east, south: Grid.SIDES' order), and where along the side it crosses, -0.5 to
## 0.5 of the side from its middle, towards the east along a north or south side and towards the north along a west or
## east side. The offset is the side's own (RectIndex.line_hash(), as RectIndex.crossing_shift() seeds its shift from
## the line between two cells), so the two cells either side of it agree.
class Crossing:
	extends RefCounted
	var cell: Vector2i
	var side: int
	var offset: float

	func _init(at: Vector2i = Vector2i.ZERO, crossed: int = 0, along: float = 0.0) -> void:
		cell = at
		side = crossed
		offset = along

	func _to_string() -> String:
		return "%s %s %+.2f" % [cell, Grid.SIDES[side], offset]

## X, W, K or UNDER.
var kind: String = ""
## The two rooms, by map id: the room the exit leaves and the room it leads to.
var from: String = ""
var to: String = ""
## The exit's direction, out of `from`: west, north, east or south.
var dir: String = ""
## The free cells the course runs over, in order from `from` (none for K and UNDER).
var cells: Array[Vector2i] = []
## The room the course turns in: K's open room at whose corner it turns, X's open room beyond the free cell where the
## course goes through one, UNDER's bridge; NO_PIVOT for none.
var pivot: String = NO_PIVOT
## The sides the course crosses, in order from `from`: the first is `from`'s named side, the last the side of the last
## cell (or room) before `to`.
var crossings: Array[Crossing] = []
## The side of `to` the course comes in by, Grid.SIDES' order.
var enter_side: int = -1
## How much higher `to`'s floor stands than `from`'s (GroundHeight.room_floor()), in world units.
var rise: float = 0.0
## Whether the cells are a river's channel rather than a trodden path: both rooms water (W), or the river under a
## bridge (UNDER).
var river: bool = false
## Whether the course fails only the height limits (an X, W or K whose rise is over LEDGE_SHEER_GRADE per free cell, or a
## K crossing over LEDGE_GENTLE_GRADE): phase 2 draws its climb through the ledge machinery (GroundWays.choose() picks its
## look). A sideways climb (an up or down exit to a room 1 to 3 free cells aside on the same storey and land) is a steep
## W whose `dir` is the exit's own "up" or "down" (package P8).
var steep: bool = false
## A steep record's climb (PathRules.climb_of(); package P8, docs/current/ground-and-ways.md, "Trodden paths"): the ledge piece at its
## steepest side crossing that touches a room. {"kind", "by", "why"} as GroundWays.choose() picks them from the two
## rooms' words; "crossing", its index in `crossings`; "room", the room the piece stands in (the lower where both sides
## of the crossing are rooms); "side", the side of that room it stands against (Grid.SIDES' order); "rise", how much
## higher the far side of the crossing stands than that room's floor. Empty for a level record.
var climb: Dictionary = {}

func _to_string() -> String:
	LapSpy_path_record.lap("path_record:76")
	return "%s %s %s->%s cells %s pivot %s enter %s rise %.2f%s crossings %s" % [kind, dir, from, to, cells,
		pivot if pivot != NO_PIVOT else "-", Grid.SIDES[enter_side] if enter_side >= 0 else "?", rise,
		(" river" if river else "") + (" steep" if steep else ""), crossings]

static func offset_on(layout: MapLayout, id: String, side: int, crossing: PathRecord.Crossing, width: float) -> float:
	LapSpy_path_record.lap("path_record:81")
	var centre: Vector2 = layout.centre_of(id)
	LapSpy_path_record.lap("path_record:82")
	var dims: Vector2 = layout.dims_of(id)
	LapSpy_path_record.lap("path_record:83")
	var across_ns: bool = side % 2 == 1
	LapSpy_path_record.lap("path_record:84")
	var along: float = (float(crossing.cell.x) + crossing.offset - centre.x) if across_ns \
		else -(float(crossing.cell.y) + crossing.offset - centre.y)
	LapSpy_path_record.lap("path_record:86")
	var half: float = (dims.x if across_ns else dims.y) * Grid.SIZE * 0.5
	LapSpy_path_record.lap("path_record:87")
	var reach: float = maxf(half - width * 0.5 - CORNER_CLEAR, 0.0)
	LapSpy_path_record.lap("path_record:88")
	return clampf(along * Grid.SIZE, -reach, reach)
