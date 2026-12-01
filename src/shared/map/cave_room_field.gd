class_name CaveRoomField
extends RefCounted
## What a cave shell's room is really like, in the room's own frame (x east, z south, from its middle), from the bake
## (bake/cave_shell/packing.py pack_fields()): how far each point is inside the hollow, and how high its floor stands.
## The one answer for anything that stands in a shell room: props, stalagmites, figures. Any thread.

## The meta a shell room's view holds its field under.
const META: StringName = &"cave_field"
## The meta of a room a cave shell walls and roofs, with a field or without (a room of water).
const SHELL: StringName = &"cave_shell"
## How far a wall prop stands off the real wall.
const WALL_KEEP: float = 0.7
const STEP: float = 1.0
const DEPTH_STEPS: float = 8.0
const FLOOR_STEPS: float = 64.0
const PIECE: int = 10
## How far a wall piece is looked for, from where it starts, and in what steps.
const WALL_REACH: float = 14.0
const WALL_STEP: float = 0.2

var columns: int = 0
var rows: int = 0
var west: float = 0.0
var north: float = 0.0
var depths := PackedByteArray()
var floors := PackedByteArray()
## The formations the bake chose for the room (CaveFormations), PIECE bytes each.
var pieces := PackedByteArray()

func _cell(x: float, z: float) -> Vector4:
	var u: float = clampf((x - west) / STEP, 0.0, float(columns - 1))
	var v: float = clampf((z - north) / STEP, 0.0, float(rows - 1))
	var i: int = mini(int(u), columns - 2)
	var j: int = mini(int(v), rows - 2)
	return Vector4(i, j, u - i, v - j)

## Units into the hollow at a point; negative in the rock.
func depth_at(x: float, z: float) -> float:
	var c: Vector4 = _cell(x, z)
	var at: int = int(c.y) * columns + int(c.x)
	var near: float = lerpf(depths.decode_s8(at), depths.decode_s8(at + 1), c.z)
	var far: float = lerpf(depths.decode_s8(at + columns), depths.decode_s8(at + columns + 1), c.z)
	return lerpf(near, far, c.w) / DEPTH_STEPS

## The floor's height at a point, over the room's own floor.
func floor_at(x: float, z: float) -> float:
	var c: Vector4 = _cell(x, z)
	var at: int = (int(c.y) * columns + int(c.x)) * 2
	var step: int = columns * 2
	var near: float = lerpf(floors.decode_s16(at), floors.decode_s16(at + 2), c.z)
	var far: float = lerpf(floors.decode_s16(at + step), floors.decode_s16(at + step + 2), c.z)
	return lerpf(near, far, c.w) / FLOOR_STEPS

## The direction from the wall into the hollow at a point.
func into(x: float, z: float) -> Vector3:
	var way := Vector3(depth_at(x + STEP, z) - depth_at(x - STEP, z), 0.0, depth_at(x, z + STEP) - depth_at(x, z - STEP))
	return way.normalized() if way.length() > 0.001 else Vector3.ZERO

## Where something `keep` units off the wall stands, going from `start` along `way`: the last point with that much hollow round it.
## `start` where it has none, or Vector3.INF where the line finds none at all.
func against_wall(start: Vector3, way: Vector3, keep: float) -> Vector3:
	var best: Vector3 = Vector3.INF
	var run: float = 0.0
	while run <= WALL_REACH:
		var at: Vector3 = start + way * run
		if depth_at(at.x, at.z) >= keep:
			best = at
		elif best != Vector3.INF:
			break
		run += WALL_STEP
	return best

## Hands `view` its field; nothing for a room with none (one of water).
static func attach(view: Node, field: CaveRoomField) -> void:
	view.set_meta(SHELL, true)
	if field != null:
		view.set_meta(META, field)

## The field of `room`, or null.
static func of(room: Node) -> CaveRoomField:
	return room.get_meta(META) as CaveRoomField if room != null and room.has_meta(META) else null

## The ground under `local` in `room`: a shell's own floor, else what GroundHeight says. Outside GroundHeight, which the bake's steps run:
## a shell is the game's drawing, and the bake's outputs do not depend on it.
static func height_in(room: Node, local: Vector3) -> float:
	var field: CaveRoomField = of(room)
	return field.floor_at(local.x, local.z) if field != null else GroundHeight.in_room(room, local)

## Whether something `radius` round at `point` would stand in the rock of a room with a field.
static func in_rock(room: Node, point: Vector3, radius: float) -> bool:
	var field: CaveRoomField = of(room)
	return field != null and field.depth_at(point.x, point.z) < radius

## `slot` at the real wall of a room with a field: from `start` along `way` to the last point WALL_KEEP off the rock, facing out of it.
static func on_wall(room: Node, start: Vector3, way: Vector3, slot: Dictionary) -> Dictionary:
	var field: CaveRoomField = of(room)
	if field == null:
		return slot
	var seat: Vector3 = field.against_wall(start, way, WALL_KEEP)
	if seat != Vector3.INF:
		slot["position"] = seat
		# What hangs on the wall (a lamp, shackles: MapProps.place()) takes this back: its back goes on the rock, not the seat's depth off it.
		slot["off_wall"] = field.depth_at(seat.x, seat.z)
		var out: Vector3 = field.into(seat.x, seat.z)
		if out != Vector3.ZERO:
			slot["yaw"] = atan2(out.x, out.z)
	return slot

## The floor of a room with a field as a ground to settle on (a point -> its height), an empty Callable for none.
static func ground_of(room: Node) -> Callable:
	var field: CaveRoomField = of(room)
	return (func(point: Vector3) -> float: return field.floor_at(point.x, point.z)) if field != null else Callable()

## Whether a cave shell is `room`'s ceiling: its own stays hidden.
static func takes_ceiling(room: Node) -> bool:
	if not room.has_meta(SHELL):
		return false
	var own: Variant = room.get("ceiling")
	if own is Node3D:
		(own as Node3D).visible = false
	return true
