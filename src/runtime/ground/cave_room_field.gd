class_name CaveRoomField
extends RefCounted

const META: StringName = &"cave_field"
const SHELL: StringName = &"cave_shell"
const WALL_KEEP: float = 0.7
const STEP: float = 1.0
const DEPTH_STEPS: float = 8.0
const FLOOR_STEPS: float = 64.0
const PIECE: int = 10
const WALL_REACH: float = 14.0
const WALL_STEP: float = 0.2
const WALL_TRIES: int = 4
const LOOK_LEAST: float = 1.0
const LOOK_MOST: float = 4.0
const LOOK_BEHIND: float = 3.0
const GAP_LEAST: float = 0.3
const FACE_WIDE: Array[float] = [-0.35, 0.0, 0.35]
const FACE_HIGH: Array[float] = [-0.3, 0.0, 0.3]
const OPEN_ABOVE: float = 0.5
const OPEN_DEEPEST: float = Grid.LEVEL_HEIGHT * 1.5
const OPEN_LEAST: float = 0.1
const NO_FLOORS: Array[Array] = []

var columns: int = 0
var rows: int = 0
var west: float = 0.0
var north: float = 0.0
var stretch := Vector2.ONE
var depths := PackedByteArray()
var floors := PackedByteArray()
var pieces := PackedByteArray()
var rock := Callable()
var to_rock := Transform3D.IDENTITY
var openings := Callable()

func _cell(x: float, z: float) -> Vector4:
	var u: float = clampf((x * stretch.x - west) / STEP, 0.0, float(columns - 1))
	var v: float = clampf((z * stretch.y - north) / STEP, 0.0, float(rows - 1))
	var i: int = mini(int(u), columns - 2)
	var j: int = mini(int(v), rows - 2)
	return Vector4(i, j, u - i, v - j)

func depth_at(x: float, z: float) -> float:
	var c: Vector4 = _cell(x, z)
	var at: int = int(c.y) * columns + int(c.x)
	var near: float = lerpf(depths.decode_s8(at), depths.decode_s8(at + 1), c.z)
	var far: float = lerpf(depths.decode_s8(at + columns), depths.decode_s8(at + columns + 1), c.z)
	return lerpf(near, far, c.w) / DEPTH_STEPS

func floor_at(x: float, z: float) -> float:
	var c: Vector4 = _cell(x, z)
	var at: int = (int(c.y) * columns + int(c.x)) * 2
	var step: int = columns * 2
	var near: float = lerpf(floors.decode_s16(at), floors.decode_s16(at + 2), c.z)
	var far: float = lerpf(floors.decode_s16(at + step), floors.decode_s16(at + step + 2), c.z)
	return lerpf(near, far, c.w) / FLOOR_STEPS

func open_floors() -> Array[Array]:
	if not openings.is_valid():
		return NO_FLOORS
	var found: Array[Array] = openings.call()
	return found

func opened_at(x: float, z: float) -> float:
	var found: Array[Array] = open_floors()
	if found.is_empty():
		return NAN
	var closed: float = floor_at(x, z)
	var at: Vector3 = to_rock * Vector3(x, closed, z)
	for held: Array in found:
		var rect: Rect2 = held[0]
		if not rect.has_point(Vector2(at.x, at.z)):
			continue
		var faces: TriangleMesh = held[1]
		var met: Dictionary = faces.intersect_segment(at + Vector3.UP * OPEN_ABOVE, at + Vector3.DOWN * OPEN_DEEPEST)
		if met.is_empty():
			continue
		var point: Vector3 = met["position"]
		var floor_there: float = (to_rock.affine_inverse() * point).y
		if floor_there < closed - OPEN_LEAST:
			return floor_there
	return NAN

func stand_at(x: float, z: float) -> float:
	var opened: float = opened_at(x, z)
	return floor_at(x, z) if is_nan(opened) else opened

static func openings_of(room: Node) -> Array[Array]:
	var field: CaveRoomField = of(room)
	return NO_FLOORS if field == null else field.open_floors()

func into(x: float, z: float) -> Vector3:
	var step: Vector2 = Vector2(STEP, STEP) / stretch
	var way := Vector3(depth_at(x + step.x, z) - depth_at(x - step.x, z), 0.0, depth_at(x, z + step.y) - depth_at(x, z - step.y))
	return way.normalized() if way.length() > 0.001 else Vector3.ZERO

func stretch_along(way: Vector3) -> float:
	return way.x * way.x * stretch.x + way.z * way.z * stretch.y if way != Vector3.ZERO else 1.0

func against_wall(start: Vector3, way: Vector3, keep: float, reach: float = WALL_REACH) -> Vector3:
	var best: Vector3 = Vector3.INF
	var run: float = 0.0
	while run <= reach:
		var at: Vector3 = start + way * run
		if depth_at(at.x, at.z) >= keep:
			best = at
		elif best != Vector3.INF:
			break
		run += WALL_STEP
	return best

func along_wall(from: Vector3, turn: float, run: float, keep: float) -> Vector3:
	var here: Vector3 = into(from.x, from.z)
	if here == Vector3.ZERO:
		return Vector3.INF
	var at: Vector3 = from + Vector3(here.z, 0.0, -here.x) * (turn * run)
	for step: int in range(WALL_TRIES):
		var out: Vector3 = into(at.x, at.z)
		if out == Vector3.ZERO:
			return Vector3.INF
		at += out * ((keep - depth_at(at.x, at.z)) / stretch_along(out))
	return at if absf(depth_at(at.x, at.z) - keep) < WALL_STEP else Vector3.INF

func nearest_wall(start: Vector3, keep: float) -> Vector3:
	var at: Vector3 = start
	for step: int in range(roundi(WALL_REACH / WALL_STEP)):
		var way: Vector3 = into(at.x, at.z)
		var next: Vector3 = at - way * WALL_STEP
		if way == Vector3.ZERO:
			return Vector3.INF
		if depth_at(next.x, next.z) < keep:
			return at
		at = next
	return Vector3.INF

func clearest(back: Vector3, toward: Vector3) -> float:
	var far: float = LOOK_LEAST
	var deepest: float = -INF
	for step: int in range(roundi(LOOK_MOST / WALL_STEP) + 1):
		var at: Vector3 = back + toward * (step * WALL_STEP)
		var depth: float = depth_at(at.x, at.z)
		if depth > deepest + 0.01:
			deepest = depth
			far = maxf(step * WALL_STEP, LOOK_LEAST)
	return far

func proud_of(back: Vector3, toward: Vector3, behind: float = 0.0) -> float:
	if not rock.is_valid():
		return 0.0
	var met: Variant = rock.call(to_rock * (back + toward * clearest(back, toward)), to_rock * (back - toward * behind))
	if met == null:
		return 0.0
	var point: Vector3 = met
	var proud: float = (to_rock.affine_inverse() * point - back).dot(toward)
	return 0.0 if proud < 0.0 and proud > -GAP_LEAST else maxf(proud, -behind)

func stand_off(middle: Vector3, toward: Vector3, wide: float, high: float, behind: float = 0.0) -> float:
	var tangent := Vector3(toward.z, 0.0, -toward.x)
	var found := PackedFloat32Array()
	for across: float in FACE_WIDE:
		for up: float in FACE_HIGH:
			found.append(proud_of(middle + tangent * (across * wide) + Vector3.UP * (up * high), toward, behind))
	found.sort()
	return found[found.size() >> 1]

func least_depth(at: Vector3, feet: PackedVector2Array) -> float:
	var least: float = INF
	for foot: Vector2 in feet:
		least = minf(least, depth_at(at.x + foot.x / stretch.x, at.z + foot.y / stretch.y))
	return least

func room_for(from: Vector3, feet: PackedVector2Array) -> Vector3:
	var best: Vector3 = from
	var deepest: float = least_depth(from, feet)
	var run: float = from.length()
	while deepest < 0.0 and run > 0.0:
		run = maxf(run - WALL_STEP, 0.0)
		var at: Vector3 = from.normalized() * run
		var depth: float = least_depth(at, feet)
		if depth > deepest:
			best = at
			deepest = depth
	return best

static func attach(view: Node, field: CaveRoomField) -> void:
	view.set_meta(SHELL, true)
	if field != null:
		view.set_meta(META, field)

static func of_room(map: MapCatalogue, id: String) -> CaveRoomField:
	var file: TileStore = TileStore.of(map)
	var field: CaveRoomField = in_shell(file, id) if file.owns(id) else null
	if field != null:
		field.stretch = map.layout.dims_of(id)
	return field

static func of(room: Node) -> CaveRoomField:
	if room == null or not room.has_meta(META):
		return null
	var held: Object = room.get_meta(META)
	return held as CaveRoomField

static func in_rock(room: Node, point: Vector3, radius: float) -> bool:
	var field: CaveRoomField = of(room)
	return field != null and field.depth_at(point.x, point.z) < radius

static func clear_of_rock(room: Node, point: Vector3, radius: float) -> Vector3:
	if not in_rock(room, point, radius):
		return point
	var flat := Vector3(point.x, 0.0, point.z)
	return of(room).against_wall(Vector3.ZERO, flat.normalized(), radius, flat.length())

static func on_wall(room: Node, start: Vector3, way: Vector3, slot: Dictionary, keep: float = WALL_KEEP) -> Dictionary:
	var field: CaveRoomField = of(room)
	if field == null:
		return slot
	var seat: Vector3 = field.against_wall(start, way, keep)
	if seat == Vector3.INF or field.against_wall(start, way, keep, WALL_REACH + WALL_STEP * 2.0) != seat:
		return {}
	slot["position"] = seat
	var out: Vector3 = field.into(seat.x, seat.z)
	slot["off_wall"] = field.depth_at(seat.x, seat.z) / field.stretch_along(out)
	if out != Vector3.ZERO:
		slot["yaw"] = atan2(out.x, out.z)
	return slot

static func ground_of(room: Node) -> Callable:
	var field: CaveRoomField = of(room)
	return (func(point: Vector3) -> float: return field.floor_at(point.x, point.z)) if field != null else Callable()

static func takes_ceiling(room: Node) -> bool:
	if not room.has_meta(SHELL):
		return false
	var own: Variant = room.get("ceiling")
	if own is Node3D:
		var node: Node3D = own
		node.visible = false
	return true

static func in_shell(file: TileStore, id: String) -> CaveRoomField:
	if file == null or not file.frame_of.has(id):
		return null
	var frame: String = file.frame_of[id]
	var held: Dictionary = file.fields_of(frame, read_fields.bind(file, TypedRead.arr_of(file.frames[frame]["fields"])))
	var found: Object = held.get(id)
	return found as CaveRoomField

static func read_fields(file: TileStore, row: Array) -> Dictionary:
	var out: Dictionary = {}
	var raw: PackedByteArray = file.section(row)
	if raw.size() < 4:
		return out
	var at: int = 4
	for index: int in range(raw.decode_u32(0)):
		if at + 16 > raw.size():
			file.fault("a room map's head runs past its block's end")
			break
		var field := CaveRoomField.new()
		var id: String = str(raw.decode_u32(at))
		field.columns = raw.decode_u16(at + 4)
		field.rows = raw.decode_u16(at + 6)
		field.west = raw.decode_float(at + 8)
		field.north = raw.decode_float(at + 12)
		at += 16
		var cells: int = field.columns * field.rows
		if at + cells * 3 + 2 > raw.size():
			file.fault("a room map's cells run past its block's end")
			break
		field.depths = raw.slice(at, at + cells)
		field.floors = raw.slice(at + cells, at + cells * 3)
		at += cells * 3
		var pieces: int = raw.decode_u16(at)
		if at + 2 + pieces * CaveRoomField.PIECE > raw.size():
			file.fault("a room map's formations run past its block's end")
			break
		field.pieces = raw.slice(at + 2, at + 2 + pieces * CaveRoomField.PIECE)
		at += 2 + pieces * CaveRoomField.PIECE
		if field.columns < 2 or field.rows < 2:
			file.fault("a room map smaller than 2 by 2 cells (room %s)" % id)
			continue
		out[id] = field
	return out
