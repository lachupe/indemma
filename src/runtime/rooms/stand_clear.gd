class_name StandClear
extends RefCounted
const LapSpy_stand_clear = preload("res://tools/lap_spy.gd")
## Where a body may stand in a built room: clear of everything drawn there that a body would stand in -- a way's stair model, a prop,
## a bush or a fern of the dressing -- not only of the floor its ways take (RoomSpots.clear_of_ways()). The arrival probe
## (tools/arrival_spots_probe.gd) found bodies put into 16350's marble stair, a fern in 2733 and a bush in 5407. What stands there is
## read from what the room drew (its meshes' boxes, its dressing's placements), once a room, and a spot inside one is moved to the
## nearest clear point round it.

## How wide a body is round its feet, and the band over its feet a solid must reach into to be in its way (a lid or a flat stone
## under LOW, a bough over HIGH, is not).
const BODY: float = 0.3
const LOW: float = 0.25
const HIGH: float = 1.5
## A box reaching this far under the feet is what the body stands ON, not in: a bridge model or a deck spanning down to its river, a
## raised floor's body (MAPEDIT.1147: the Last Bridge 5549's model box held its deck, and the spot was moved off it into the river).
const UNDER: float = 0.6
## How far round a spot a clear one is looked for, in steps of STEP.
const STEP: float = 0.5
const RINGS: int = 14
## How far from its middle a clear spot may stand, in the room's own units (a body's width inside its sides).
const IN_ROOM: float = Grid.SIZE * 0.5 - 1.0
## A box this wide both ways is no solid a body stands in (the room's shell, its ground): left out.
const TOO_WIDE: float = 14.0
const WALKABLE := &"walkable_surface"
const META: StringName = &"stand_solids"
const MODELS: StringName = &"stand_models"
const COLUMN: float = 100000.0

## `point` (the world) where it is clear, else the nearest clear point round it on the room's floor plane; as it is where the room is
## not built (a room the body walks into before it streams in), and on a bridge, whose floor is its deck alone: a point moved off the
## spot there stood beside the deck, over the river. With `stands_at` (a Callable of a point in the room's own units, true where
## the body may stand) a spot it refuses is not clear either, and the point it is moved to is one it accepts.
static func clear(view: MapRoomView, point: Vector3, stands_at: Callable = Callable()) -> Vector3:
	LapSpy_stand_clear.lap("stand_clear:34")
	if view == null or not view.is_inside_tree() or view.bridge:
		LapSpy_stand_clear.lap("stand_clear:35")
		return point
	LapSpy_stand_clear.lap("stand_clear:36")
	var boxes: Array[AABB] = solids(view)
	LapSpy_stand_clear.lap("stand_clear:37")
	if is_free(boxes, point) and (stands_at.is_null() or stands_at.call(view.to_local(point))):
		LapSpy_stand_clear.lap("stand_clear:38")
		return point
	LapSpy_stand_clear.lap("stand_clear:39")
	for ring: int in range(1, RINGS + 1):
		LapSpy_stand_clear.lap("stand_clear:40")
		for k: int in range(16):
			LapSpy_stand_clear.lap("stand_clear:41")
			var at: Vector3 = point + Vector3.BACK.rotated(Vector3.UP, TAU * k / 16.0) * STEP * ring
			LapSpy_stand_clear.lap("stand_clear:42")
			var local: Vector3 = view.to_local(at)
			LapSpy_stand_clear.lap("stand_clear:43")
			if is_free(boxes, at) and absf(local.x) <= IN_ROOM and absf(local.z) <= IN_ROOM \
					and (stands_at.is_null() or stands_at.call(local)):
				LapSpy_stand_clear.lap("stand_clear:45")
				return at
	LapSpy_stand_clear.lap("stand_clear:46")
	return point

static func is_free(boxes: Array[AABB], point: Vector3) -> bool:
	LapSpy_stand_clear.lap("stand_clear:49")
	for box: AABB in boxes:
		LapSpy_stand_clear.lap("stand_clear:50")
		if box.position.y > -COLUMN and (box.position.y > point.y + HIGH or box.end.y < point.y + LOW or box.position.y < point.y - UNDER):
			LapSpy_stand_clear.lap("stand_clear:51")
			continue
		LapSpy_stand_clear.lap("stand_clear:52")
		if point.x > box.position.x - BODY and point.x < box.end.x + BODY and point.z > box.position.z - BODY and point.z < box.end.z + BODY:
			LapSpy_stand_clear.lap("stand_clear:53")
			return false
	LapSpy_stand_clear.lap("stand_clear:54")
	return true

static func solids(view: MapRoomView) -> Array[AABB]:
	LapSpy_stand_clear.lap("stand_clear:57")
	var kept: Array = view.get_meta(META, [])
	LapSpy_stand_clear.lap("stand_clear:58")
	if kept.size() == 2 and str(kept[0]) == view.id:
		LapSpy_stand_clear.lap("stand_clear:59")
		return kept[1]
	LapSpy_stand_clear.lap("stand_clear:60")
	var boxes: Array[AABB] = []
	LapSpy_stand_clear.lap("stand_clear:61")
	for found: Node in view.find_children("*", "GeometryInstance3D", true, false):
		LapSpy_stand_clear.lap("stand_clear:62")
		var shape := found as GeometryInstance3D
		# A single curb batch spans both sides of the street, including empty air.
		LapSpy_stand_clear.lap("stand_clear:64")
		if shape.has_meta(WALKABLE):
			LapSpy_stand_clear.lap("stand_clear:65")
			continue
		LapSpy_stand_clear.lap("stand_clear:66")
		var name: String = str(shape.name)
		LapSpy_stand_clear.lap("stand_clear:67")
		if not shape.is_visible_in_tree() or shape is Label3D or shape is SpriteBase3D or name.begins_with("TerrainSurface"):
			LapSpy_stand_clear.lap("stand_clear:68")
			continue
		LapSpy_stand_clear.lap("stand_clear:69")
		if shape is MultiMeshInstance3D:
			LapSpy_stand_clear.lap("stand_clear:70")
			var batch := shape as MultiMeshInstance3D
			LapSpy_stand_clear.lap("stand_clear:71")
			if batch.multimesh == null or batch.multimesh.mesh == null or PropSlots.is_ground_cover(name.trim_prefix("Terrain_")):
				LapSpy_stand_clear.lap("stand_clear:72")
				continue
			LapSpy_stand_clear.lap("stand_clear:73")
			var size: AABB = batch.multimesh.mesh.get_aabb()
			LapSpy_stand_clear.lap("stand_clear:74")
			for pose: Variant in BatchPoses.of(batch):
				LapSpy_stand_clear.lap("stand_clear:75")
				if pose is Transform3D:
					LapSpy_stand_clear.lap("stand_clear:76")
					keep(boxes, batch.global_transform * (pose as Transform3D) * size)
		elif shape is MeshInstance3D and (shape as MeshInstance3D).mesh != null:
			LapSpy_stand_clear.lap("stand_clear:78")
			keep(boxes, TreeStand.solid_of(shape, shape.global_transform * (shape as MeshInstance3D).get_aabb()))
	LapSpy_stand_clear.lap("stand_clear:79")
	boxes.append_array(models(view))
	LapSpy_stand_clear.lap("stand_clear:80")
	if view.rung >= RoomRung.PROPS:
		LapSpy_stand_clear.lap("stand_clear:81")
		view.set_meta(META, [view.id, boxes])
	LapSpy_stand_clear.lap("stand_clear:82")
	return boxes

static func models(view: MapRoomView) -> Array[AABB]:
	LapSpy_stand_clear.lap("stand_clear:85")
	var boxes: Array[AABB] = []
	LapSpy_stand_clear.lap("stand_clear:86")
	if view == null or not view.is_inside_tree():
		LapSpy_stand_clear.lap("stand_clear:87")
		return boxes
	LapSpy_stand_clear.lap("stand_clear:88")
	for part: AABB in view.get_meta(MODELS, []):
		LapSpy_stand_clear.lap("stand_clear:89")
		var box: AABB = view.global_transform * part
		LapSpy_stand_clear.lap("stand_clear:90")
		boxes.append(AABB(Vector3(box.position.x, -COLUMN, box.position.z), Vector3(box.size.x, COLUMN * 2.0, box.size.z)))
	LapSpy_stand_clear.lap("stand_clear:91")
	return boxes

static func keep(boxes: Array[AABB], box: AABB) -> void:
	LapSpy_stand_clear.lap("stand_clear:94")
	if box.size.x < TOO_WIDE or box.size.z < TOO_WIDE:
		LapSpy_stand_clear.lap("stand_clear:95")
		boxes.append(box)
