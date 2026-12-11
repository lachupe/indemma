class_name SideDressing
extends RefCounted
## The neighbour's effect at a side as the room's dressing lays it (FEAT.306 step A and step 5's pairs; SideFalloff holds the one falloff): a
## room thins toward a soft side (keeps(), by the across kind: open ground, a road's verge, brush, water), its floor there taking the kind's
## band pieces (edge_band(): grass tufts toward open ground and along a verge, the brush's bushes, a bank's reeds); an open room stands a few of
## the wood's trees and bushes over the line (spill()). State is set by begin() and cleared by end() inside TerrainDressing.build_details().

## Starts a room's dressing: reads the cover at its soft sides (null where none, or for a terrain that takes no border).
static func begin(catalogue: MapCatalogue, id: String, border: bool) -> void:
	_edge = SideFalloff.room_of(catalogue, id) if border else null

## Lays the room's band at its own soft sides and its spill (open ground beside a wood) into `groups`.
static func dress(groups: Dictionary[String, Array], room: MapRoomView, catalogue: MapCatalogue) -> void:
	if _edge == null:
		return
	var edge_rng := RandomNumberGenerator.new()
	edge_rng.seed = (OverlayKeys.stable_key(catalogue, room.id) + ":side-edge-v1").hash()
	if _edge.band:
		edge_band(groups, room, edge_rng)
	if _edge.facing != 0 and room.terrain in SPILL_TERRAINS:
		spill(groups, room, edge_rng)

static func end() -> void:
	_edge = null
	_wood.spill_kinds.clear()
	_wood.gaps.clear()
	_wood.closed.clear()

## FEAT.320, a wood reads its sides (the user, 2026-11-19, in Mirkwood: "It is VERY hard to understand where the edges of the room are,
## which exits are open and which are not"). The same per-side rule as the soft sides above, for a wood's sides toward its own woods: the
## room's exits decide (TerrainDressing.open_sides_of(): a way out that way), never the look alone.
##   - an open side: its band is left open. A gap from the room's middle to the side's crossing (the way's, RoomFacts.side_facts()
##     `toward`), GAP_TREE either side for a tree's trunk and GAP_LOW for undergrowth, stumps and logs (in_gap(), through keeps(): the room's
##     own pieces, a dark wood's tall trees and the dial's far ranks alike, so a far copy never stands in a way either). The ground's
##     trodden track along it is the land paint's walk (land_paint.gdshaderinc, a wood's walk).
##   - a closed side: a dense band, BAND deep along it (band()): close trunks, thicket and tangled undergrowth, a fallen trunk along it;
##     the bake's side course on the line keeps its own kind (webs, thorns, rock, a wall: bake/side_pieces/side_pieces.py), the band stands behind it.
## Set by wood_sides() for a room dressed as a wood (a FOREST room, a dark wood's), cleared by end().
class Wood:
	var gaps: Array[PackedVector2Array] = []
	var closed: Array[int] = []
	## The open room's kinds spill() stood (build_details() clears them with _edge).
	var spill_kinds: Dictionary = {}
static var _wood := Wood.new()
const GAP_TREE: float = 1.6
const GAP_LOW: float = 0.9
## In the gap's outer part (from this share of its length to the side) a few trunks (by their point's hash, OUTER_TREES of them) stand
## back at GAP_TREE_OUTER from the way's line: a way between trees, not a cut.
const OUTER_FROM: float = 0.7
const OUTER_TREES: float = 0.45
const GAP_TREE_OUTER: float = 1.05
## Undergrowth lining a way's edges: how many a way, how far off its line.
const LINING: Vector2i = Vector2i(3, 5)
const LINING_OFF: Vector2 = Vector2(1.0, 1.6)
## How far past the side's line a gap runs (the next room's own gap meets it there).
const GAP_PAST: float = 1.0
const BAND: float = 3.4

## Starts a wood room's sides: `open` its four sides (TerrainDressing.open_sides_of(), west, north, east, south).
static func wood_sides(room: MapRoomView, open: Array) -> void:
	_wood.gaps.clear()
	_wood.closed.clear()
	if open.size() != 4:
		return
	for side: int in range(4):
		if not bool(open[side]):
			_wood.closed.append(side)
			continue
		var normal: Vector3 = room.normals[side] if side < room.normals.size() else [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK][side]
		var toward: Vector3 = Vector3.ZERO
		if side < room.sides_known.size():
			toward = room.sides_known[side].get("toward", Vector3.ZERO)
		var door: Vector3 = normal * (Grid.SIZE * 0.5 + GAP_PAST) + Vector3(toward.x, 0.0, toward.z)
		_wood.gaps.append(PackedVector2Array([Vector2.ZERO, Vector2(door.x, door.z)]))

## The closed sides of the wood room being dressed (wood_sides()), west 0 to south 3.
static func closed_sides() -> Array[int]:
	return _wood.closed

## A dark wood's close-set trunk spots across its closed sides (FEAT.320): the middle stretch as close-set as the corners, a row deep inside the
## side as well as at it. An open side's stretch stays clear (in_gap() keeps every trunk off its way).
static func closed_spots(rng: RandomNumberGenerator) -> Array[Vector3]:
	var spots: Array[Vector3] = []
	for side: int in _wood.closed:
		var normal: Vector3 = [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK][side]
		var along := Vector3(-normal.z, 0.0, normal.x)
		for depth: float in [5.3, 7.1]:
			for step: float in [-2.2, -0.7, 0.8, 2.3]:
				if rng.randf() >= 0.14:
					spots.append(normal * (depth + rng.randf_range(-0.4, 0.4)) + along * (step + rng.randf_range(-0.4, 0.4)))
	return spots

## Whether a piece of `kind` at room-local `point` stands in an open side's gap (wood_sides()): a tree by its trunk, GAP_TREE; else GAP_LOW.
static func in_gap(kind: String, point: Vector3) -> bool:
	if _wood.gaps.is_empty() or not thins(kind):
		return false
	var reach: float = GAP_TREE if NatureKit.is_tree(kind) or kind.begins_with("tree") else GAP_LOW
	var at := Vector2(point.x, point.z)
	var tree: bool = reach == GAP_TREE
	for gap: PackedVector2Array in _wood.gaps:
		var near: Vector2 = Geometry2D.get_closest_point_to_segment(at, gap[0], gap[1])
		var gone: float = reach
		if tree and gap[0].distance_to(near) >= OUTER_FROM * gap[0].distance_to(gap[1]) \
				and ValueHash.cell(roundi(point.x * 100.0), roundi(point.z * 100.0), 30617) < OUTER_TREES:
			gone = GAP_TREE_OUTER
		if near.distance_to(at) < gone:
			return true
	return false

## A closed side's band (wood_sides()): for each closed side, `trunks` close trunks drawn by `stand` (Callable (point: Vector3) -> void,
## the wood's own tree: a dark wood's tall one, an ordinary wood's of its kind), thickets of `under`, and a fallen trunk lying along it.
static func band(groups: Dictionary[String, Array], room: MapRoomView, rng: RandomNumberGenerator, trunks: Vector2i, stand: Callable,
		under: Array) -> void:
	lining(groups, room, rng, under)
	for side: int in _wood.closed:
		var normal: Vector3 = [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK][side]
		var along := Vector3(-normal.z, 0.0, normal.x)
		var count: int = rng.randi_range(trunks.x, trunks.y)
		for i: int in range(count):
			# spread along the side's middle stretch (the corners are the wood's own), close to the line
			var t: float = lerpf(-4.6, 4.6, (float(i) + rng.randf_range(0.2, 0.8)) / float(count))
			var point: Vector3 = normal * (Grid.SIZE * 0.5 - rng.randf_range(0.9, BAND - 0.6)) + along * t
			if not RoomExits.in_stairwell(room, point, 0.6):
				stand.call(point)
		# one thicket a side: the bake's side course on the line is already thicket and brush (bake/side_pieces/side_pieces.py)
		var centre: Vector3 = normal * (Grid.SIZE * 0.5 - rng.randf_range(1.6, BAND)) + along * rng.randf_range(-3.5, 3.5)
		TerrainDressing.thicket(groups, room, rng, centre, 2.6, rng.randi_range(4, 6), under, 0.75)
		var log_at: Vector3 = normal * (Grid.SIZE * 0.5 - rng.randf_range(1.8, BAND)) + along * rng.randf_range(-3.5, 3.5)
		# lying along the side, give or take a little
		TerrainDressing.strew(groups, "log" if rng.randf() < 0.6 else "log_small", log_at, rng.randf_range(2.0, 3.0),
			atan2(along.x, along.z) + rng.randf_range(-0.35, 0.35))

## Low undergrowth lining each open side's way (wood_sides()): LINING pieces a side, either edge of the gap's line, outside GAP_LOW.
static func lining(groups: Dictionary[String, Array], room: MapRoomView, rng: RandomNumberGenerator, under: Array) -> void:
	if under.is_empty():
		return
	for gap: PackedVector2Array in _wood.gaps:
		var line: Vector2 = gap[1] - gap[0]
		if line.length() < 0.5:
			continue
		var across := Vector2(-line.y, line.x).normalized()
		for i: int in range(rng.randi_range(LINING.x, LINING.y)):
			var at: Vector2 = gap[0] + line * rng.randf_range(0.25, 0.95) + across * rng.randf_range(LINING_OFF.x, LINING_OFF.y) * (1.0 if rng.randf() < 0.5 else -1.0)
			var point := Vector3(at.x, 0.0, at.y)
			if absf(point.x) > 7.6 or absf(point.z) > 7.6 or RoomExits.in_stairwell(room, point, 0.3):
				continue
			TerrainDressing.plant(groups, str(under[rng.randi() % under.size()]), point, rng.randf_range(0.5, 0.8), rng.randf_range(0.0, TAU))

## The cover as the room build_details() is dressing sees it at its soft sides (SideFalloff.room_of()), null where none: main thread,
## set and read inside build_details(), like _dressing_room.
static var _edge: SideFalloff.Room = null
## The open grounds that stand a wood's trees and bushes over the line (cover_stage.py EDGE_ACROSS's open kind).
const SPILL_TERRAINS: Array[String] = ["FIELD", "HILLS"]
## A soft side's spill: trees and bushes each side, how far into the open room they stand (units from the line), and how many grass
## tufts a wood's band draws for.
const SPILL_TREES := Vector2i(0, 2)
const SPILL_BUSHES := Vector2i(1, 2)
const SPILL_DEPTH := Vector2(0.4, 3.2)
const EDGE_DRAWS: int = 120
## A band's pieces by the across edge kind (CoverCodecs.EDGE_KINDS order): the pool (NatureKit.UNDERGROWTH's, or the piece), its size, and
## the share of EDGE_DRAWS it stands (bushes are bigger than tufts; a bank stands its reeds thick: about 10 along a side, tufts 5, bushes 1-2).
## A bank's reeds stand chest high like a marsh's beds (TerrainDressing.REED_BED_TALL; a figure is 3.9), above the grass.
const BAND_PIECES: Array = [["tufts", 0.34, 0.34], ["tufts", 0.34, 0.34], ["brush", 0.7, 0.1], ["reed", 1.6, 1.0]]

## Whether a piece of a wood thins toward its soft sides (SideFalloff.keep()): trees, undergrowth, stumps and logs; not stones nor grass.
static func thins(kind: String) -> bool:
	return not NatureKit.is_rock(kind) and not kind in NatureKit.UNDERGROWTH["tufts"] and not kind in NatureKit.UNDERGROWTH["stones"]

## Whether a wood's piece at room-local `point` stands: never in an open side's gap (in_gap(), FEAT.320), and by the pull of its soft
## sides: by SideFalloff.keep(), against the point's own hash (the same piece at the same point always, the dial's far ranks too).
static func keeps(kind: String, point: Vector3) -> bool:
	if in_gap(kind, point):
		return false
	if _edge == null or not _edge.band or not thins(kind):
		return true
	var edge: Array = _edge.edge_at(point)
	if float(edge[0]) <= 0.0 or band_piece(kind, int(edge[1])):
		return true
	var tree: bool = NatureKit.is_tree(kind) or kind.begins_with("tree")
	return ValueHash.cell(roundi(point.x * 100.0), roundi(point.z * 100.0), 30616) < SideFalloff.keep(edge[0], edge[1], tree)

## Whether `kind` is a piece only the spill stood in this room: it takes no extra ranks on the dial (DialRanks.extras()), which would
## put its copies elsewhere in the room and count the spill again.
static func spilled(kind: String) -> bool:
	return _wood.spill_kinds.has(kind)

## Whether `kind` is a band piece of edge kind `edge` (BAND_PIECES): the band's own pieces never thin by it.
static func band_piece(kind: String, edge: int) -> bool:
	var piece: Array = BAND_PIECES[clampi(edge, 0, BAND_PIECES.size() - 1)]
	return kind == str(piece[0]) or kind in NatureKit.UNDERGROWTH.get(str(piece[0]), [])

## A room's band at its soft sides: the across kind's pieces (BAND_PIECES) where the pull is (by its share), in place of the undergrowth
## that thinned there.
static func edge_band(groups: Dictionary[String, Array], room: MapRoomView, rng: RandomNumberGenerator) -> void:
	for i: int in range(EDGE_DRAWS):
		var point := Vector3(rng.randf_range(-7.6, 7.6), 0.0, rng.randf_range(-7.6, 7.6))
		var edge: Array = _edge.edge_at(point)
		var piece: Array = BAND_PIECES[clampi(int(edge[1]), 0, BAND_PIECES.size() - 1)]
		if rng.randf() >= float(edge[0]) * float(piece[2]) or RoomExits.in_stairwell(room, point, 0.3):
			continue
		var pool: Array = NatureKit.UNDERGROWTH.get(str(piece[0]), [piece[0]])
		TerrainDressing.plant(groups, str(pool[rng.randi() % pool.size()]), point, float(piece[1]) * rng.randf_range(0.7, 1.3), rng.randf_range(0.0, TAU))

## The open room beside a wood's soft side: a few of the wood's trees and bushes stand over the line, within SPILL_DEPTH of it.
static func spill(groups: Dictionary[String, Array], room: MapRoomView, rng: RandomNumberGenerator) -> void:
	var trees: Array = NatureKit.trial_trees(room.id, 0, NatureKit.TREES[NatureKit.FOREST_TREES[0]], room.tree_mood, room.region, room.tree_species)
	var bushes: Array = NatureKit.UNDERGROWTH["shrubs"]
	for side: int in range(4):
		if ((_edge.facing >> side) & 1) == 0:
			continue
		var count: int = rng.randi_range(SPILL_TREES.x, SPILL_TREES.y)
		var total: int = count + rng.randi_range(SPILL_BUSHES.x, SPILL_BUSHES.y)
		var made: int = 0
		for draw: int in range(total * 4):
			var tree: bool = made < count
			var depth: float = rng.randf_range(SPILL_DEPTH.x, SPILL_DEPTH.y if tree else SPILL_DEPTH.y * 0.7)
			var along: float = rng.randf_range(-6.5, 6.5)
			var point: Vector3 = [Vector3(-8.0 + depth, 0.0, along), Vector3(along, 0.0, -8.0 + depth), Vector3(8.0 - depth, 0.0, along),
				Vector3(along, 0.0, 8.0 - depth)][side]
			if RoomExits.in_stairwell(room, point, 0.6):
				continue
			if tree:
				var kind: String = str(trees[rng.randi() % trees.size()])
				var scale: float = NatureKit.scale_for(kind, minf(rng.randf_range(3.0, 4.4), TerrainDressing.MAX_TREE_HEIGHT) * NatureKit.trial_height(kind))
				if not groups.has(kind):
					_wood.spill_kinds[kind] = true
				if TerrainDressing.add(groups, kind, point, Vector3.ONE * scale, rng.randf_range(0.0, TAU), NatureKit.radius_of(kind) * scale):
					made += 1
			else:
				var bush: String = str(bushes[rng.randi() % bushes.size()])
				if not groups.has(bush):
					_wood.spill_kinds[bush] = true
				TerrainDressing.plant(groups, bush, point, 0.75 * rng.randf_range(0.7, 1.3), rng.randf_range(0.0, TAU))
				made += 1
			if made >= total:
				break
