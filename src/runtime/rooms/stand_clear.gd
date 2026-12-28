class_name StandClear
extends RefCounted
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
	if view == null or not view.is_inside_tree() or view.bridge:
		return point
	var boxes: Array[AABB] = solids(view)
	if is_free(boxes, point) and (stands_at.is_null() or stands_at.call(view.to_local(point))):
		return point
	for ring: int in range(1, RINGS + 1):
		for k: int in range(16):
			var at: Vector3 = point + Vector3.FORWARD.rotated(Vector3.UP, TAU * k / 16.0) * STEP * ring
			var local: Vector3 = view.to_local(at)
			if is_free(boxes, at) and absf(local.x) <= IN_ROOM and absf(local.z) <= IN_ROOM \
					and (stands_at.is_null() or stands_at.call(local)):
				return at
	return point

## Whether a body standing at `point` crosses none of `boxes`.
static func is_free(boxes: Array[AABB], point: Vector3) -> bool:
	for box: AABB in boxes:
		if box.position.y > -COLUMN and (box.position.y > point.y + HIGH or box.end.y < point.y + LOW or box.position.y < point.y - UNDER):
			continue
		if point.x > box.position.x - BODY and point.x < box.end.x + BODY and point.z > box.position.z - BODY and point.z < box.end.z + BODY:
			return false
	return true

static func solids(view: MapRoomView) -> Array[AABB]:
	var kept: Array = view.get_meta(META, [])
	if kept.size() == 2 and str(kept[0]) == view.id:
		return kept[1]
	var boxes: Array[AABB] = []
	for found: Node in view.find_children("*", "GeometryInstance3D", true, false):
		var shape := found as GeometryInstance3D
		# A single curb batch spans both sides of the street, including empty air.
		if shape.has_meta(WALKABLE):
			continue
		var name: String = str(shape.name)
		if not shape.is_visible_in_tree() or shape is Label3D or shape is SpriteBase3D or name.begins_with("TerrainSurface"):
			continue
		if shape is MultiMeshInstance3D:
			var batch := shape as MultiMeshInstance3D
			if batch.multimesh == null or batch.multimesh.mesh == null or PropSlots.is_ground_cover(name.trim_prefix("Terrain_")):
				continue
			var size: AABB = batch.multimesh.mesh.get_aabb()
			for pose: Variant in BatchPoses.of(batch):
				if pose is Transform3D:
					keep(boxes, batch.global_transform * (pose as Transform3D) * size)
		elif shape is MeshInstance3D and (shape as MeshInstance3D).mesh != null:
			keep(boxes, TreeStand.solid_of(shape, shape.global_transform * (shape as MeshInstance3D).get_aabb()))
	boxes.append_array(models(view))
	view.set_meta(META, [view.id, boxes])
	return boxes

static func models(view: MapRoomView) -> Array[AABB]:
	var boxes: Array[AABB] = []
	if view == null or not view.is_inside_tree():
		return boxes
	for part: AABB in view.get_meta(MODELS, []):
		var box: AABB = view.global_transform * part
		box.position.y = -COLUMN
		box.size.y = COLUMN * 2.0
		boxes.append(box)
	return boxes

static func mark_models(view: MapRoomView, layout: MapLayout, id: String) -> void:
	if layout.ground == null or layout.ground.land.surface == null:
		return
	var rows: Array = layout.ground.land.surface.floor_solids_of(id)
	if rows.is_empty():
		return
	var frame: StringName = layout.frame_of(id)
	var into: Transform3D = RectIndex.room_transform(layout, id, frame).affine_inverse()
	var parts: Array[AABB] = []
	for row: Dictionary in rows:
		var owner: String = str((row["rooms"] as Dictionary).keys()[0])
		if layout.frame_of(owner) != frame:
			continue
		var middle := Transform3D(Basis.IDENTITY, RectIndex.room_transform(layout, owner, frame).origin - RectIndex.size_offset(layout, owner))
		var stands: Transform3D = into * middle * GemStand.floor_spot(row)
		for part: Array in footprint(row):
			parts.append(stands * AABB(Vector3(part[0], 0.0, part[1]), Vector3(float(part[2]) - float(part[0]), 1.0, float(part[3]) - float(part[1]))))
	view.set_meta(MODELS, parts)

static func footprint(row: Dictionary) -> Array:
	var size: Array = row.get("size", [0.0, 0.0])
	var half := Vector2(float(size[0]), float(size[1])) * 0.5
	var gem: Dictionary = NatureKit.entry_of(str(row.get("piece", ""))).get("gem", {})
	return gem.get("solid", [[-half.x, -half.y, half.x, half.y]])

static func keep(boxes: Array[AABB], box: AABB) -> void:
	if box.size.x < TOO_WIDE or box.size.z < TOO_WIDE:
		boxes.append(box)
