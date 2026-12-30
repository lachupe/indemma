extends Walker

const _Study = preload("res://tools/placement_walk/study.gd")

signal folded(offset: Vector3)

const TURN_RATE: float = 10.0

var study: _Study
var base: Vector3
var pace: float = 6.0
var _link: _Study.Link = null
var _legs: Array[PackedVector3Array] = []
var _joined: bool = false
var _walk: Tween = null
var _ended: bool = false
var _was := Vector3.INF

func _init(explorer_ports: Contexts, from: _Study, at: Vector3) -> void:
	super(explorer_ports)
	study = from
	base = at

func study_link(from: String, to: String, walked: String) -> _Study.Link:
	return study.link_of(from, to, walked) if study.has(from) and study.has(to) else null

func step_way(from: String, to: String, walked: String = "") -> String:
	if not study.has(from) and not study.has(to):
		return super(from, to, walked)
	var taken: _Study.Link = study_link(from, to, walked)
	return taken.way if taken != null and taken.walkable() else ""

func came_in_by(from: String, to: String, way: String) -> String:
	return BakedRooms.opposite(way) if study.has(to) else super(from, to, way)

func arrival_side(from: String, to: String) -> String:
	return "" if study.has(from) or study.has(to) else super(from, to)

func player_spot(id: String, came_from: String) -> Vector3:
	return base + study.rooms[id].stand if study.has(id) else super(id, came_from)

func doors_of(id: String) -> Dictionary:
	if not study.has(id):
		return super(id)
	var out: Dictionary = {}
	for side: String in Grid.SIDES:
		out[side] = player_spot(id, "")
	return out

func floor_rect(id: String) -> Rect2:
	if not study.has(id):
		return super(id)
	var room: _Study.Room = study.rooms[id]
	var at := Vector2(room.stand.x, room.stand.z)
	var own: Rect2 = room.floors[0]
	for rect: Rect2 in room.floors:
		if rect.has_point(at):
			own = rect
	return Rect2(own.position + Vector2(base.x, base.z), own.size)

func room_water(id: String) -> String:
	return "" if study.has(id) else super(id)

func on_drawn_ground(point: Vector3, room: String = "") -> Vector3:
	return point if study.has(room) else super(point, room)

func walk_into(figure: EntityView, from: String, to: String, duration: float, walked: String = "") -> Vector3:
	var taken: _Study.Link = study_link(from, to, walked)
	if taken == null or not taken.walkable():
		return super(figure, from, to, duration, walked)
	settle_size(figure)
	size_at_door(figure, to, 0.0)
	if figure != ports.body.actor:
		figure.snap(player_spot(to, ""))
		return facing_of(figure)
	var ahead: Array[PackedVector3Array] = []
	var under_way: _Study.Link = walked_link(figure)
	var turned_back: bool = under_way != null and not _joined and under_way.from == to and under_way.to == from
	if under_way != null:
		ahead = _back(figure.position) if turned_back else _left(figure.position)
	_joined = under_way != null and not turned_back
	if not turned_back:
		for leg: PackedVector3Array in taken.legs:
			var placed: PackedVector3Array = []
			for point: Vector3 in leg:
				placed.append(base + point)
			if ahead.is_empty():
				placed.insert(0, figure.position)
				ahead.append(placed)
			elif ahead[-1][-1].distance_to(placed[0]) < 0.01:
				var run: PackedVector3Array = ahead[-1]
				run.append_array(placed.slice(1))
				ahead[-1] = run
			else:
				ahead.append(placed)
	_link = taken
	_legs = ahead
	_ended = false
	_next_leg(figure)
	var way: Vector3 = _heading(figure.position)
	figure.face_towards(way)
	return way if way != Vector3.ZERO else facing_of(figure)

func walked_link(figure: EntityView) -> _Study.Link:
	return _link if _walk != null and figure.motion == _walk and _walk.is_running() else null

func path() -> Array[PackedVector3Array]:
	return _legs.duplicate()

func due(figure: EntityView) -> Vector3:
	if walked_link(figure) != null:
		return along(_legs[0], pace * _walk.get_total_elapsed_time())
	return _legs[-1][-1] if _ended else Vector3.INF

static func along(line: PackedVector3Array, metres: float) -> Vector3:
	var left: float = metres
	for k: int in line.size() - 1:
		var length: float = line[k].distance_to(line[k + 1])
		if left < length:
			return line[k].lerp(line[k + 1], left / length)
		left -= length
	return line[-1]

func left_to_walk(figure: EntityView) -> float:
	var metres: float = 0.0
	if walked_link(figure) == null:
		return metres
	for leg: PackedVector3Array in _left(figure.position):
		for k: int in leg.size() - 1:
			metres += leg[k].distance_to(leg[k + 1])
	return metres

func turn_with_walk(figure: EntityView, delta: float) -> void:
	var moved := Vector2(figure.position.x - _was.x, figure.position.z - _was.z) if _was != Vector3.INF else Vector2.ZERO
	_was = figure.position
	if figure.moving() and moved.length() > 0.001 and moved.length() < 2.0:
		figure.rotation.y = lerp_angle(figure.rotation.y, atan2(moved.x, moved.y), 1.0 - exp(-TURN_RATE * delta))

func _next_leg(figure: EntityView) -> void:
	var leg: PackedVector3Array = _legs[0]
	var metres: float = 0.0
	var at: Vector3 = figure.position
	for point: Vector3 in leg:
		metres += at.distance_to(point)
		at = point
	figure.move_path(leg, metres / pace)
	_walk = figure.motion
	var then: Callable = _cross_fold if _legs.size() > 1 else _end
	if figure.motion == null:
		then.call(figure)
	else:
		figure.motion.finished.connect(then.bind(figure))

func _end(_figure: EntityView) -> void:
	_ended = true

func _cross_fold(figure: EntityView) -> void:
	var offset: Vector3 = _legs[1][0] - _legs[0][-1]
	_legs.remove_at(0)
	figure.snap(_legs[0][0])
	_was = Vector3.INF
	folded.emit(offset)
	_next_leg(figure)

func _left(at: Vector3) -> Array[PackedVector3Array]:
	var out: Array[PackedVector3Array] = _legs.duplicate()
	if out.is_empty():
		return out
	var k: int = _segment(out[0], at)
	var rest: PackedVector3Array = [at]
	rest.append_array(out[0].slice(k + 1))
	out[0] = rest
	return out

func _back(at: Vector3) -> Array[PackedVector3Array]:
	var out: Array[PackedVector3Array] = []
	var passed: int = _link.legs.size() - _legs.size()
	for k: int in passed + 1:
		var leg: PackedVector3Array = []
		for point: Vector3 in _link.legs[k]:
			leg.append(base + point)
		if k == passed:
			leg = leg.slice(0, _segment(leg, at) + 1)
			leg.append(at)
		leg.reverse()
		out.push_front(leg)
	return out

func _heading(at: Vector3) -> Vector3:
	for point: Vector3 in _legs[0]:
		var way := Vector3(point.x - at.x, 0.0, point.z - at.z)
		if way.length() > 0.2:
			return way.normalized()
	return Vector3.ZERO

static func _segment(line: PackedVector3Array, at: Vector3) -> int:
	var best: int = 0
	var least: float = INF
	for k: int in line.size() - 1:
		var off: float = Geometry3D.get_closest_point_to_segment(at, line[k], line[k + 1]).distance_to(at)
		if off < least - 0.001:
			least = off
			best = k
	return best
