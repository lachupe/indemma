extends RefCounted

# What tools/face_report.gd --meshes and tests/cliff_face_smoke.gd measure of a face's MESH by itself (round 6 of the
# relief reading, docs/current/map-knowledge.md, "The relief reading"): its fans, and the edges it ends at that nothing stands against.
#
#   const FaceMeasure = preload("res://tools/face_measure.gd")
#
# A FAN is the mesh running from its full height to nothing in one unit (the needle of round 5's panel 26). The
# report counts a face whose height changes by more than FAN_HIGH from one of its points to the next (it knows the
# ground, which may fall as fast along a face). fans() is the strict form for a face on ground that does not: a
# triangle taller than FAN_HIGH whose corners lie within FAN_WIDE of one another on the map; a cliff's rows are 6.7
# high at the most, and the shelf behind a rim, on steep land, is as tall and far wider. An OPEN EDGE is a steep edge of the mesh that only one triangle has (where the sheet of rock ENDS) with air
# beside it and no other rock within a unit of it: one looks past it, at the sky or at the land's back.

## From how tall a triangle whose corners lie within FAN_WIDE of one another on the map is a fan; in a slab, which has
## four rows whatever its height, from FAN_OF_SLAB of the mesh's height where that is more.
const FAN_HIGH: float = 8.0
const FAN_WIDE: float = 2.2
const FAN_OF_SLAB: float = 0.3
## How near another rock's mesh must stand to an edge a mesh ends at for the two to meet: within MEET of a cell of
## CELL that rock touches, so a unit at the most (horizontally; and within MEET_HIGH of its height there).
const MEET: float = 0.5
const CELL: float = 0.5
const MEET_HIGH: float = 0.6
## From how much of such edges in all a face has an unmet end.
const OPEN_LEAST: float = 1.5
## A rib of the face's own mesh (MapRoomView.build_rib(), the holder's `face_ribs`: where it stands and how high)
## closes the edges that end within this of its axis: its top is that wide at the least.
const RIB_NEAR: float = 0.9

## How many of a mesh's triangles (`vertices` in threes) are fans: taller than `least`.
static func fans(vertices: PackedVector3Array, least: float = FAN_HIGH) -> int:
	var found: int = 0
	for i: int in range(0, vertices.size() - 2, 3):
		var a: Vector3 = vertices[i]
		var b: Vector3 = vertices[i + 1]
		var c: Vector3 = vertices[i + 2]
		var high: float = maxf(a.y, maxf(b.y, c.y)) - minf(a.y, minf(b.y, c.y))
		var wide: float = maxf(Vector2(a.x - b.x, a.z - b.z).length(), maxf(Vector2(b.x - c.x, b.z - c.z).length(), Vector2(a.x - c.x, a.z - c.z).length()))
		if high > least and wide < FAN_WIDE:
			found += 1
	return found

## The steep edges a mesh ENDS at: those only one of its triangles has (`vertices` in threes, joined to the thousandth),
## that climb more than they run and more than `least`: [from, to] each.
static func end_edges(vertices: PackedVector3Array, least: float = 0.5) -> Array[PackedVector3Array]:
	var seen: Dictionary = {}
	for i: int in range(0, vertices.size() - 2, 3):
		for k: int in range(3):
			var a: Vector3 = vertices[i + k]
			var b: Vector3 = vertices[i + (k + 1) % 3]
			var ka := Vector3i((a * 1000.0).round())
			var kb := Vector3i((b * 1000.0).round())
			if ka == kb:
				continue
			var key: Array = [ka, kb] if (ka.x < kb.x or (ka.x == kb.x and (ka.y < kb.y or (ka.y == kb.y and ka.z < kb.z)))) else [kb, ka]
			if seen.has(key):
				seen[key][0] = int(seen[key][0]) + 1
			else:
				seen[key] = [1, a, b]
	var result: Array[PackedVector3Array] = []
	for key: Array in seen:
		var entry: Array = seen[key]
		if int(entry[0]) != 1:
			continue
		var a: Vector3 = entry[1]
		var b: Vector3 = entry[2]
		var climb: float = absf(a.y - b.y)
		if climb > least and climb > Vector2(a.x - b.x, a.z - b.z).length():
			result.append(PackedVector3Array([a, b]))
	return result

## Adds a mesh (`vertices` in threes, in the world's frame) to `cover` under `group`: every cell of CELL that a
## triangle's bounds touch remembers how low and how high that group's rock stands there.
static func add_cover(cover: Dictionary, group: String, vertices: PackedVector3Array) -> void:
	for i: int in range(0, vertices.size() - 2, 3):
		var a: Vector3 = vertices[i]
		var b: Vector3 = vertices[i + 1]
		var c: Vector3 = vertices[i + 2]
		var low: float = minf(a.y, minf(b.y, c.y))
		var high: float = maxf(a.y, maxf(b.y, c.y))
		for x: int in range(floori(minf(a.x, minf(b.x, c.x)) / CELL), floori(maxf(a.x, maxf(b.x, c.x)) / CELL) + 1):
			for z: int in range(floori(minf(a.z, minf(b.z, c.z)) / CELL), floori(maxf(a.z, maxf(b.z, c.z)) / CELL) + 1):
				var by: Dictionary = cover.get_or_add(Vector2i(x, z), {})
				var span: Vector2 = by.get(group, Vector2(INF, -INF))
				by[group] = Vector2(minf(span.x, low), maxf(span.y, high))

## Whether rock of another group than `group` stands at `point` of the world: in a cell within MEET (add_cover()).
static func met(cover: Dictionary, group: String, point: Vector3) -> bool:
	for x: int in range(floori((point.x - MEET) / CELL), floori((point.x + MEET) / CELL) + 1):
		for z: int in range(floori((point.z - MEET) / CELL), floori((point.z + MEET) / CELL) + 1):
			var by: Dictionary = cover.get(Vector2i(x, z), {})
			for other: String in by:
				if other == group:
					continue
				var span: Vector2 = by[other]
				if point.y >= span.x - MEET_HIGH and point.y <= span.y + MEET_HIGH:
					return true
	return false

## How much of the `edges` (end_edges(), in the world's frame) nothing of another group stands against, summed along
## their height: each is asked at its middle and its two quarter points. `ribs`: the face's own ribs, in the world's
## frame (x, top, z), which stand round the edges at a break.
static func unmet(cover: Dictionary, group: String, edges: Array, ribs: PackedVector3Array = PackedVector3Array()) -> float:
	var open: float = 0.0
	for edge: PackedVector3Array in edges:
		var missed: int = 0
		for t: float in [0.25, 0.5, 0.75]:
			var point: Vector3 = edge[0].lerp(edge[1], t)
			var ribbed: bool = false
			for rib: Vector3 in ribs:
				ribbed = ribbed or (Vector2(point.x - rib.x, point.z - rib.z).length() <= RIB_NEAR and point.y <= rib.y + MEET_HIGH)
			if not ribbed and not met(cover, group, point):
				missed += 1
		open += absf(edge[0].y - edge[1].y) * missed / 3.0
	return open
