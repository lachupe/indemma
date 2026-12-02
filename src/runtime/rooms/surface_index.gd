class_name SurfaceIndex
extends RefCounted
## The lookup of ShapedRooms.surface_at(): the shaped rooms by the 16-unit cells their squares reach in world space, so a
## lookup tests the few rooms over its cell and not every room built (the reach preload built some 1,000 and a step cost
## 1-3 ms more). Built lazily from ShapedRooms.rooms and rebuilt when that list changes (its size: a room added by
## build(), dead entries let go); a room is not moved once built (the window retires one whose placement changed). The
## entries of a cell are in descending order of the list's, the order surface_at() looked in. A room not yet in the tree
## has no place to index: while one is, the index is not `complete` and the caller scans the list whole, as it did before.
##
## The index is a plain Dictionary ({"version": int, "built_version": int, "built_for": int, "complete": bool, "cells":
## Dictionary}) held by ShapedRooms beside rooms (a script object held in a static var aborts the process at
## exit). It is rebuilt when ShapedRooms.shaped_changed() has bumped "version" since (a room gained, lost, replaced or
## re-placed), or when the list's size is not what it was built for (an entry added by hand, as tests do).

const CELL: float = Grid.SIZE  # FIX.800: the one home of a cell's size
## What the squares are widened by, so that a point on the edge of one is found in its cells.
const PAD: float = 0.05

static func current(index: Dictionary, entries: Array[WeakRef]) -> bool:
	return int(index.get("built_version", -1)) == int(index.get("version", 0)) and int(index.get("built_for", -1)) == entries.size()

## Builds the index over `entries`, letting go of the freed ones.
static func build(index: Dictionary, entries: Array[WeakRef]) -> void:
	for i: int in range(entries.size() - 1, -1, -1):
		if entries[i].get_ref() == null:
			entries.remove_at(i)
	var cells: Dictionary = {}
	var complete: bool = true
	for i: int in range(entries.size() - 1, -1, -1):
		var room: Node3D = entries[i].get_ref() as Node3D
		if room == null or not room.is_inside_tree():
			complete = false
			continue
		var low := Vector2(INF, INF)
		var high := Vector2(-INF, -INF)
		for corner: Vector3 in [Vector3(-8, 0, -8), Vector3(8, 0, -8), Vector3(8, 0, 8), Vector3(-8, 0, 8)]:
			var world: Vector3 = room.global_transform * corner
			low = Vector2(minf(low.x, world.x), minf(low.y, world.z))
			high = Vector2(maxf(high.x, world.x), maxf(high.y, world.z))
		var first := Vector2i(floori((low.x - PAD) / CELL), floori((low.y - PAD) / CELL))
		var last := Vector2i(floori((high.x + PAD) / CELL), floori((high.y + PAD) / CELL))
		for cx: int in range(first.x, last.x + 1):
			for cz: int in range(first.y, last.y + 1):
				var key := Vector2i(cx, cz)
				if not cells.has(key):
					cells[key] = []
				(cells[key] as Array).append(i)
	index["cells"] = cells
	index["complete"] = complete
	index["built_for"] = entries.size()
	index["built_version"] = int(index.get("version", 0))

## The indices into the list of the rooms that may hold `point`, descending.
static func at(index: Dictionary, point: Vector3) -> Array:
	return (index["cells"] as Dictionary).get(Vector2i(floori(point.x / CELL), floori(point.z / CELL)), [])
