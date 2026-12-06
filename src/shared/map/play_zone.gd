class_name PlayZone
extends RefCounted
## The play scale and play zone of a room (FEAT.268), as the bake wrote them (bake/play_zones.py, play_zones.json in the bake's
## folder): in such a room every figure -- the body, other players, mobs, loot, corpses -- is drawn at `scale` (SMALLEST..1) and
## stands inside `zone`, an outline on the room's floor; the camera closes in to match over CHANGE_SECONDS. A room with no record:
## scale 1 and FEAT.303's active area, nothing changes. The game only reads the record; who fills it (the hand's rows, the cave
## shell's hook) is the bake's.
##
## The zone is in the room's own frame, as ActiveArea: x east, z south of the room's middle, room units of one cell (Grid.SIZE).
## Neighbours see the room's figures small too: the scale goes with the room a figure stands in, not with the viewer's.

const FILE: String = "play_zones.json"
## The smallest figure scale (the user, 2026-11-13).
const SMALLEST: float = 0.3
## The camera's change on entering or leaving such a room (the user, 2026-11-13: "a smooth change over 0.5 s").
const CHANGE_SECONDS: float = 0.5

## The rooms' records of the bake's folder ({} without the file): WorldPack.cached() keeps the twin read while the file is unchanged.
static func rooms() -> Dictionary:
	var parsed: Variant = WorldPack.cached(BakeFolder.named(FILE))
	return (parsed as Dictionary).get("rooms", {}) if parsed is Dictionary else {}

## Room `id`'s record ({} without one).
static func of(id: String) -> Dictionary:
	var found: Variant = rooms().get(id)
	return found if found is Dictionary else {}

## Whether room `id` has a play zone.
static func has(id: String) -> bool:
	return not of(id).is_empty()

## The scale room `id`'s figures are drawn at, as a share of the room's own (1 without a record).
static func scale_of(id: String) -> float:
	var record: Dictionary = of(id)
	return clampf(float(record.get("scale", 1.0)), SMALLEST, 1.0) if not record.is_empty() else 1.0

## The zone's outline (x, z of the room's frame); empty without a record.
static func outline_of(record: Dictionary) -> PackedVector2Array:
	var points := PackedVector2Array()
	for point: Variant in record.get("zone", []):
		points.append(Vector2(float(point[0]), float(point[1])))
	return points

## The zone's stand point (room frame, y 0): where the figure stands and the ways to the exits start.
static func stand_of(record: Dictionary) -> Vector3:
	var at: Array = record.get("stand", [0.0, 0.0])
	return Vector3(float(at[0]), 0.0, float(at[1]))

## How room `id`'s human-sized dressing is drawn, as the bake decided (bake/play_zones.py DRESSINGS): SCALED (props, clutter, the
## terrain and feature dressing laid as a full-size room and drawn at the zone's scale: ZoneDressing), BARE (none: the place's model
## is the room), or SCALED for a room with no record, which draws it at 1.
const SCALED: String = "scaled"
const BARE: String = "none"
static func dressing_of(id: String) -> String:
	return str(of(id).get("dressing", SCALED))
