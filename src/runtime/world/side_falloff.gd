class_name SideFalloff
extends RefCounted
## The neighbour's effect at a side (FEAT.306 step A; the user, 2026-11-17: "Plains may have an effect on forests room, on the sides ...
## less forest, less trees on the sides and a bit of grass"). Where a wood meets open ground through an open side, the bake marks that
## side on the wood's cell of cover.bin (bake/cover_stage.py soft_edges(), cover_codecs EDGE_*), and ONE falloff reads it: pull() here,
## ported line for line from the land shader's cover_edge_pull() (cover_ground.gdshaderinc). Three readers, so the gap in the trees and the
## grass line up:
##   - the land shader: the ground gives way to the across kind's ground by the pull (ground(): an open cell's region, its grass the land's own);
##   - CoverPlan.read(): the near pieces' kinds likewise (grass tufts where the forest floor's pieces were);
##   - the room's own trees and undergrowth (TerrainDressing.add(), through room_of()): a wood's piece stands by keep(), and the open room
##     stands a few trees and bushes over the line (TerrainDressing.spill()).
## Step 5's pairs: what lies across the side is the across cell's edge kind (kind_of(), CoverCodecs.EDGE_KINDS: open, road, brush, water),
## and the one falloff takes its numbers by it (CoverCodecs.EDGE_TABLE, row(): the band's depth, how much the trees and the undergrowth thin,
## the ground it turns to (ground()), the accent it brings in (accent()): a verge's grass and a few bushes, a brush's bushes, a bank's reeds).
## The seed of FEAT.306's one placer (step 2): a pull is an area's mask (PiecePlacer.Area.mask: keep()), from the two rooms' kinds and the
## side between them, never per room.

## Where a room sees the cover: its texture cell's bytes, the room's middle in texture coordinates and the box (for the absolute point).
class Room:
	extends RefCounted
	var base: Callable          # (Vector2i) -> PackedByteArray: a cell's base texel
	var middle: Vector2         # the room's middle (room-local 0, 0) in texture cell coordinates (a cell's middle at n + 0.5)
	var west: int = 0
	var north: int = 0
	var band: bool = false      # the room's own cell has a soft side: its pieces thin toward it (a wood's, a field's toward water)
	var facing: int = 0         # the sides (EDGE order) whose neighbour has a soft side toward this room

	## The texture point of a room-local point (x east, z south; the room -8..8).
	func texture_point(local: Vector3) -> Vector2:
		return middle + Vector2(local.x, local.z) / CoverPlan.SIZE

	## The pull at a room-local point (pull(), at the point wandered as the cover reads it: CoverPlan.wander()).
	func pull_at(local: Vector3) -> float:
		return edge_at(local)[0]

	## [pull, edge kind] at a room-local point (pull()'s first and third).
	func edge_at(local: Vector3) -> Array:
		var p: Vector2 = absolute(texture_point(local))
		var e: Array = SideFalloff.pull(base, texture_point(local) + CoverPlan.wander(p) / CoverPlan.SIZE, p, texture_point(local))
		return [e[0], e[2]]

	## The absolute point (CoverPlan's frame: x east, z south) of a texture point.
	func absolute(r: Vector2) -> Vector2:
		return Vector2((r.x + west - 0.5) * CoverPlan.SIZE, (r.y - north - 0.5) * CoverPlan.SIZE)

## The sides' steps in texture cells: west, north, east, south (rows run north to south).
## The fine grid's points to a cell (WorldSurface.FINE_PER_CELL; heights.json's cores are in them, the bake's cells their middles // it).
const FINE_PER_CELL: int = 8
const STEPS: Array[Vector2i] = [Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1)]

## A base texel's soft sides (cover_edges()): 0 on a planted field's (its row step).
static func edges_of(tx: PackedByteArray) -> int:
	if tx.size() < 4 or CoverPlan.is_crop(tx):
		return 0
	return ((tx[0] >> CoverCodecs.EDGE_SHIFT) & 7) | (((tx[1] >> CoverCodecs.EDGE_SHIFT) & 1) << 3)

## A base texel's edge kind (cover_edge_kind(), CoverCodecs.EDGE_KINDS): what the cell shows across a soft side; a planted field's is open.
static func kind_of(tx: PackedByteArray) -> int:
	if tx.size() < 4 or CoverPlan.is_crop(tx):
		return CoverCodecs.EDGE_OPEN
	return (tx[1] >> CoverCodecs.EDGE_KIND_SHIFT) & CoverCodecs.EDGE_KIND_MASK

## An edge kind's row of CoverCodecs.EDGE_TABLE (band in, thin trees, thin undergrowth, ground A, B, share, accent, accent share).
static func row(kind: int) -> Array:
	return CoverCodecs.EDGE_TABLE[clampi(kind, 0, CoverCodecs.EDGE_TABLE.size() - 1)]

## cover_edge_ground(): [kind A, kind B, A's share] the ground turns to across a side of edge kind `kind`, `region` the across cell's region
## texel (an open ground's and a brush's look; none: grass), or the kind's own (a road's verge grass, a bank's marsh grass and mud).
static func ground(kind: int, region: PackedByteArray) -> Array:
	var r: Array = row(kind)
	if int(r[3]) >= 0:
		return [int(r[3]), int(r[4]), float(r[5])]
	var grass: int = CoverCodecs.BASE_KINDS.find("grass")
	var ta: int = grass if (region[0] & CoverCodecs.KIND_MASK) == 0 else region[0] & CoverCodecs.KIND_MASK
	var tk: int = ta if (region[1] & CoverCodecs.KIND_MASK) == 0 else region[1] & CoverCodecs.KIND_MASK
	return [ta, tk, 1.0 if (region[0] & CoverCodecs.KIND_MASK) == 0 else region[2] / 255.0]

## [accent kind (0 none), share] an edge kind's band brings in at full pull (bushes at a verge and at brush, reeds on a bank).
static func accent(kind: int) -> Array:
	var r: Array = row(kind)
	return [int(r[6]), float(r[7])]

## cover_edge_pull(): [pull 0..1, the across cell (Vector2i) whose region the point takes, its edge kind] at texture point `r` (wandered,
## CoverPlan.wander()) and absolute point `pa`; `base` (Vector2i) -> a cell's base texel. The band's depth is the kind's (row()). A bank
## (EDGE_WATER) follows the shore, not the cover's meander: its depth is measured at the point unwandered, `ru` (the wander reaches 6
## units, more than a bank's band, and would carry the reeds into the water or the room's middle); `ru` defaults to `r`.
static func pull(base: Callable, r: Vector2, pa: Vector2, ru: Vector2 = Vector2.INF) -> Array:
	if ru == Vector2.INF:
		ru = r
	var home := Vector2i(floori(r.x), floori(r.y))
	var f: Vector2 = r - Vector2(home) - Vector2(0.5, 0.5)
	var depth: Array[float] = [0.5 + f.x, 0.5 + f.y, 0.5 - f.x, 0.5 - f.y]
	var own: int = edges_of(base.call(home))
	var grain: float = 1.0 + (CoverPlan.edge_noise(pa / CoverCodecs.EDGE_GRAIN_SCALE) - 0.5) * 2.0 * CoverCodecs.EDGE_GRAIN_AMP
	var best: float = 0.0
	var toward: Vector2i = home
	var kind: int = CoverCodecs.EDGE_OPEN
	for s: int in range(4):
		var n: Vector2i = home + STEPS[s]
		var p: float = 0.0
		var to: Vector2i = home
		var k: int = CoverCodecs.EDGE_OPEN
		if ((own >> s) & 1) != 0:
			k = kind_of(base.call(n))
			if k != CoverCodecs.EDGE_WATER:
				p = 1.0 - smoothstep(0.0, float(row(k)[0]) * grain, depth[s])
				to = n
		elif ((edges_of(base.call(n)) >> ((s + 2) & 3)) & 1) != 0:
			k = kind_of(base.call(home))
			if k != CoverCodecs.EDGE_WATER:      # the water itself takes no band
				p = 1.0 - smoothstep(0.0, CoverCodecs.EDGE_OUT, depth[s])
		if p > best:
			best = p
			toward = to
			kind = k
	# the bank: at the unwandered point, toward a water cell across a soft side
	var home_u := Vector2i(floori(ru.x), floori(ru.y))
	var fu: Vector2 = ru - Vector2(home_u) - Vector2(0.5, 0.5)
	var depth_u: Array[float] = [0.5 + fu.x, 0.5 + fu.y, 0.5 - fu.x, 0.5 - fu.y]
	var own_u: int = edges_of(base.call(home_u))
	for s: int in range(4):
		if ((own_u >> s) & 1) == 0 or kind_of(base.call(home_u + STEPS[s])) != CoverCodecs.EDGE_WATER:
			continue
		var p: float = 1.0 - smoothstep(0.0, float(row(CoverCodecs.EDGE_WATER)[0]) * grain, depth_u[s])
		if p > best:
			best = p
			toward = home_u + STEPS[s]
			kind = CoverCodecs.EDGE_WATER
	return [best, toward, kind]

## How much of a soft room's pieces stand where the pull is `p` toward edge kind `kind`: a tree's share (`tree`) or the undergrowth's (a
## verge keeps a few bushes, a brush edge most of its undergrowth); a few trees stand to the line.
static func keep(p: float, kind: int = CoverCodecs.EDGE_OPEN, tree: bool = true) -> float:
	return 1.0 - float(row(kind)[1 if tree else 2]) * p

## The cover as a room sees it (Room), or null where there is none: no land, no cover map, no record of the room's core, or no soft side
## at or toward the room.
static func room_of(catalogue: MapCatalogue, id: String) -> Room:
	if catalogue == null or catalogue.layout == null or catalogue.layout.ground == null:
		return null
	var surface: Variant = catalogue.layout.ground.surface
	if surface == null or surface.get("cover_image") == null:
		return null
	var image: Image = surface.get("cover_image")
	var core: Variant = (surface.get("room_heights") as Dictionary).get(id, {}).get("core") if surface.get("room_heights") is Dictionary else null
	if not (core is Array) or (core as Array).size() < 4:
		return null
	var fine: float = float(FINE_PER_CELL)
	var room := Room.new()
	room.middle = Vector2((float(core[0]) + float(core[1]) + 1.0) * 0.5 / fine, (float(core[2]) + float(core[3]) + 1.0) * 0.5 / fine)
	room.west = int(surface.get("west"))
	room.north = int(surface.get("north"))
	room.base = func(c: Vector2i) -> PackedByteArray:
		var x: int = c.x * CoverCodecs.TEXELS_PER_CELL
		if c.x < 0 or c.y < 0 or x >= image.get_width() or c.y >= image.get_height():
			return PackedByteArray([0, 0, 0, 0])
		var px: Color = image.get_pixel(x, c.y)
		return PackedByteArray([px.r8, px.g8, px.b8, px.a8])
	var home := Vector2i(floori(room.middle.x), floori(room.middle.y))
	room.band = edges_of(room.base.call(home)) != 0
	for s: int in range(4):
		if ((edges_of(room.base.call(home + STEPS[s])) >> ((s + 2) & 3)) & 1) != 0:
			room.facing |= 1 << s
	return room if room.band or room.facing != 0 else null
