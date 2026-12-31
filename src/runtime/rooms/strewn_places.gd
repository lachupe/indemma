class_name StrewnPlaces
extends RefCounted

const COLUMNS: int = 8
const TURN_SALT: int = 9
const HASH_STEPS: float = 16777215.0
const HASH_INDEX_BITS: int = 24
const HASH_INDEX_MASK: int = (1 << HASH_INDEX_BITS) - 1

var salt: int
var row: Dictionary
var step: float
var strip := Strip.new()
var clear: Array = []
var evenly: Dictionary
var column: int
var poses: Array = []
var reached: int = 0
var ready: bool = false

static func nowhere() -> StrewnPlaces:
	var places := StrewnPlaces.new()
	places.ready = true
	return places

static func over(field: CaveRoomField, area: ActiveArea, foot: float, seeded_with: int) -> StrewnPlaces:
	var places := StrewnPlaces.new()
	var half: float = Grid.SIZE / 2 - foot
	places.salt = seeded_with
	places.evenly = {"class": PiecePlacer.WHOLE, "near": PiecePlacer.amount(PiecePlacer.LITTERED)["near"], "far": 1.0}
	places.row = {"step": 2.0 * foot * float(PiecePlacer.amount_row(PiecePlacer.LITTERED).get("spread", 1.2)), "height": [1.0, 1.0]}
	places.step = float(places.row["step"]) / sqrt(maxf(float(places.evenly["near"]), 0.01))
	places.strip.whole = Rect2(-half, -half, half * 2.0, half * 2.0)
	places.strip.field = field
	places.strip.foot = foot
	if field == null and not area.indoor:
		places.clear = [PiecePlacer.clear_of(area, Vector2.ZERO)]
	places.column = floori(places.strip.whole.position.x / places.step)
	return places

func run(until: int) -> bool:
	while not ready:
		if column * step < strip.whole.end.x:
			_strew()
		else:
			poses = hash_order(poses, salt + TURN_SALT)
			ready = true
		if Time.get_ticks_usec() >= until:
			break
	return ready

func left() -> bool:
	return reached < poses.size()

func next() -> Dictionary:
	var pose: Array = poses[reached]
	reached += 1
	var at: Vector2 = pose[0]
	return {"position": Vector3(at.x, 0.0, at.y), "yaw": float(pose[1]), "side": -1}

func _strew() -> void:
	strip.rect = Rect2((column + 0.5) * step, strip.whole.position.y, (COLUMNS - 1) * step, strip.whole.size.y)
	poses.append_array(PiecePlacer.place(strip, clear, row, evenly, salt))
	column += COLUMNS

static func hash_order(found: Array, turned: int) -> Array:
	var ranks := PackedInt64Array()
	ranks.resize(found.size())
	for index: int in range(found.size()):
		ranks[index] = (roundi(PiecePlacer.h((found[index] as Array)[0], turned) * HASH_STEPS) << HASH_INDEX_BITS) | index
	ranks.sort()
	var ordered: Array = []
	ordered.resize(found.size())
	for place: int in range(ranks.size()):
		ordered[place] = found[ranks[place] & HASH_INDEX_MASK]
	return ordered

class Strip:
	extends PiecePlacer.Area
	var whole: Rect2
	var field: CaveRoomField
	var foot: float

	func holds(at: Vector2, _share: float) -> bool:
		return whole.has_point(at) and (field == null or field.depth_at(at.x, at.y) >= foot)
