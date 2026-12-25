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
const END_SLACK: float = 0.3
const NONE: float = -1.0e9
const TOP_REACH: float = 1.2
const HELD_LEAST: float = 0.8

var columns: int = 0
var rows: int = 0
var west: float = 0.0
var north: float = 0.0
var depths := PackedByteArray()
var floors := PackedByteArray()
var pieces := PackedByteArray()
var tops := PackedFloat32Array()

func _cell(x: float, z: float) -> Vector4:
	var u: float = clampf((x - west) / STEP, 0.0, float(columns - 1))
	var v: float = clampf((z - north) / STEP, 0.0, float(rows - 1))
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

func top_near(x: float, z: float, reach: float = TOP_REACH) -> float:
	var best: float = NONE
	if tops.size() != columns * rows:
		return best
	var first: int = maxi(floori((x - reach - west) / STEP), 0)
	var last: int = mini(ceili((x + reach - west) / STEP), columns - 1)
	var near: int = maxi(floori((z - reach - north) / STEP), 0)
	var far: int = mini(ceili((z + reach - north) / STEP), rows - 1)
	for row: int in range(near, far + 1):
		for column: int in range(first, last + 1):
			best = maxf(best, tops[row * columns + column])
	return best

func held_up(point: Vector3) -> bool:
	return top_near(point.x, point.z) - point.y >= HELD_LEAST

func into(x: float, z: float) -> Vector3:
	var way := Vector3(depth_at(x + STEP, z) - depth_at(x - STEP, z), 0.0, depth_at(x, z + STEP) - depth_at(x, z - STEP))
	return way.normalized() if way.length() > 0.001 else Vector3.ZERO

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

static func attach(view: Node, field: CaveRoomField) -> void:
	view.set_meta(SHELL, true)
	if field != null:
		view.set_meta(META, field)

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
	if seat == Vector3.INF:
		return {}
	slot["position"] = seat
	slot["off_wall"] = field.depth_at(seat.x, seat.z)
	var out: Vector3 = field.into(seat.x, seat.z)
	if out != Vector3.ZERO:
		slot["yaw"] = atan2(out.x, out.z)
	return slot

static func rock_at_ends(room: Node, slot: Dictionary, half: float) -> bool:
	var field: CaveRoomField = of(room)
	if not slot.has("position"):
		return true
	if field == null:
		return held_without_field(room)
	var seat: Vector3 = slot["position"]
	var out: Vector3 = field.into(seat.x, seat.z)
	if out == Vector3.ZERO:
		return false
	var along := Vector3(-out.z, 0.0, out.x)
	var off: float = slot["off_wall"] if slot.has("off_wall") else 0.0
	var reach: float = maxf(WALL_KEEP, off) + END_SLACK
	for way: float in [-1.0, 0.0, 1.0]:
		var end: Vector3 = seat + along * half * way
		if way != 0.0 and field.depth_at(end.x, end.z) > reach:
			return false
		if not field.held_up(end):
			return false
	return true

static func held_without_field(room: Node) -> bool:
	if not room.has_meta(SHELL):
		return true
	push_warning("cave room %s has a rock shell without a rock field: no web is held there" % room.name)
	return false

static func rock_at_corner(room: Node, place: Vector3, half: float) -> bool:
	var field: CaveRoomField = of(room)
	if field == null:
		return held_without_field(room)
	var out := Vector3(-signf(place.x), 0.0, -signf(place.z)).normalized()
	var along := Vector3(-out.z, 0.0, out.x)
	for way: float in [-1.0, 0.0, 1.0]:
		var end: Vector3 = place + along * half * way
		if field.depth_at(end.x, end.z) > WALL_KEEP + END_SLACK or not field.held_up(end):
			return false
	return true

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
