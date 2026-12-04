class_name ForestBand
extends RefCounted

# The forest band past the forest rooms (TODO 2.13, the filler's first slice; design note
# storage/designs/forest-band-2026-10-11.md). The user, 2026-10-11: "Currently when you come to the border of the forest,
# you see a plain. Only the areas with rooms have actual forest. I want at least some 3 rooms of forest around our
# foresty areas to be also filled with the actual trees, not just marked as such, so that the feeling of the forest
# stays." His answers: 3 cells solid, thinning to 5 (the near tier 3, the far tier 5); the big five first (Mirkwood
# with the Old Forest Road, Emyn-nu-Fuin and Dol Guldur, Fangorn, Lorien, the Old Forest, the Trollshaws); hills inside
# forest areas thin trees, mountains and steep slopes none; the old one-ring skirt of the dark wood retired.
#
# The rule, apart from anything drawn (MapFiller draws it, SettledLand lays its ground):
#   seeds   the rooms of a region with a `filler` block (data/overlays/regions.json; a world room at its layout cell, a
#           local space's on MMapper's grid: seat_of()) whose terrain is one
#           of the block's `seeds` (FOREST and BRUSH; Mirkwood and Dol Guldur also FIELD and ROAD, as their dark wood
#           reaches them: TerrainDressing.DEEP_TERRAINS);
#   cells   a cell of the world joins the band of its nearest seed (Chebyshev, the rings of cells round it) within the
#           block's `band`, when it is open (a callable: MapLayout.cell_free(), land over the sea, not water nor road:
#           open_on()) and the vote holds: no open-sky room of other ground (VOTERS: FIELD, HILLS, MOUNTAINS, CITY)
#           stands nearer than that seed. Tunnels, caverns and rooms indoors do not vote. The vote, not the bake's
#           forest: the band stops where open country begins, whatever the GIS forest says.
#   look    a cell's `factor`: 1, HILL_SHARE where it is hill country (a hill room of a filler region beside it, or the
#           land stepping HILLY between it and a neighbour), 0 on the mountains (land over MOUNTAIN_LAND) and steep
#           slopes (a step over STEEP): there no tree stands, and no forest ground is laid.
#   pieces  cell_pieces(): close-set trees (the tier's `trees` a cell, else CLOSE_TREES; MapFiller asks a forest room's
#           number, ForestStand), scattered by best-candidate darts (no rows), each kept by the block's `keep` curve at its own distance from
#           the seed plus a wandering of value noise seeded by the cell hash: the band's edge is never a cell's straight
#           side. Each stands on the drawn land (the `land` callable), sunk SINK; none on a texel of water or road.
#
# Discovery: the band grows only from seeds switched on (light()): MapFiller lights those entered, so nothing shows round
# a wood not entered. Lighting more seeds only lowers distances, so light() is incremental and returns the cells it
# changed; a mode switched or knowledge replaced starts over (a new ForestBand).
#
# Deterministic: everything from hashes of the cells and SALT, no randomness at run time.

const SALT: String = "filler-v1"
## The widest band a block may ask for.
const REACH_MOST: int = 5
## Rooms of these grounds under the open sky vote against the band nearer than its seed.
const VOTERS: Array[String] = ["FIELD", "HILLS", "MOUNTAINS", "CITY"]
const DEFAULT_SEEDS: Array[String] = ["FOREST", "BRUSH"]
const DEFAULT_KEEP: Array = [1.0, 0.9, 0.7, 0.4, 0.2]
## How far the edge wanders, in cells, either way.
const WANDER: float = 0.7
## Close-set trees a cell where the tier names no number. (Until FEAT.295 the cells from 3 on held 4-6 crown masses, a far
## shape by the distance from the rooms; far off is now the distance dial's, by the distance from the figure.)
const CLOSE_TREES: int = 14
## How far a piece's foot stands under the drawn land.
const SINK: float = 0.4
## How far from a cell's middle a piece stands at most, in cells: inside its cell, off the rooms beside it.
const INSET: float = 0.46
## The land: over this height, mountains; a step between neighbouring cells over HILLY, hill country; over STEEP, a
## steep slope. In world units.
const MOUNTAIN_LAND: float = 70.0
const HILLY: float = 2.5
const STEEP: float = 7.0
const HILL_SHARE: float = 0.35
## A texel of water or road (WorldSurface.classes' b and a) over these takes no piece.
const WATER_CLASS: float = LandCodecs.READ_BAND
const ROAD_CLASS: float = 0.25

## The `filler` block of each region that has one, by region.
var specs: Dictionary = {}
## Every seed cell of the map: [region, z, room ids].
var seeds: Dictionary[Vector2i, Array] = {}
## The cells with a voting room.
var voters: Dictionary[Vector2i, bool] = {}
## Cells beside a hill room of a filler region (hill country inside the woods).
var hills: Dictionary[Vector2i, bool] = {}
## The seeds switched on.
var lit: Dictionary[Vector2i, bool] = {}
## Every cell within reach of a lit seed: [distance, region, z, seed cell].
var nearest: Dictionary[Vector2i, Array] = {}
## The band: [distance, region, z, seed cell, factor] by cell.
var cells: Dictionary[Vector2i, Array] = {}
## (cell: Vector3i) -> bool: whether the cell may be filled (open_on()).
var open: Callable
## (cell: Vector2i) -> float: the land's height at a cell, or an invalid callable for none (factor 1 everywhere).
var height: Callable
## Grows with every change of `cells`.
var revision: int = 0

## A rule for `catalogue`'s map with `overlay`'s regions, no seed lit.
static func for_map(catalogue: MapCatalogue, overlay: MapOverlay) -> ForestBand:
	var band := ForestBand.new()
	band.specs = specs_of(overlay)
	var layout: MapLayout = catalogue.layout
	for id: String in catalogue.rooms:
		var at: Vector3i = seat_of(catalogue, id)
		var cell := Vector2i(at.x, at.y)
		var terrain: String = str(catalogue.field(id, "terrain", ""))
		var region: String = overlay.region_of(catalogue, id)
		var spec: Dictionary = band.specs.get(region, {})
		if not spec.is_empty() and terrain in (spec.get("seeds", DEFAULT_SEEDS) as Array) \
				and not MapPresentation.is_indoor(catalogue, overlay, id, layout):
			if not band.seeds.has(cell):
				band.seeds[cell] = [region, at.z, []]
			(band.seeds[cell][2] as Array).append(id)
			continue
		if terrain == "HILLS" and not spec.is_empty():
			for dy: int in range(-1, 2):
				for dx: int in range(-1, 2):
					band.hills[cell + Vector2i(dx, dy)] = true
		# Only a town's rooms are asked whether they are under a roof (a shop the map calls CITY): asking every room of
		# the map cost most of the rule's time.
		if terrain in VOTERS and (terrain != "CITY" or not MapPresentation.is_indoor(catalogue, overlay, id, layout)):
			band.voters[cell] = true
	for cell: Vector2i in band.seeds:
		band.voters.erase(cell)
	band.open = open_on(layout)
	if layout.has_land():
		band.height = func(cell: Vector2i) -> float: return layout.ground.at_cell(Vector3i(cell.x, cell.y, 0))
	return band

## Where a room stands on the world's grid for the band: a room of the world where the layout draws it; a room of a
## local space (a miniature, a portal's instance: the Old Forest's rooms are all behind its portal) on MMapper's grid,
## where the wood is on the land the world shows. Without the second the Old Forest would have no band at all.
static func seat_of(catalogue: MapCatalogue, id: String) -> Vector3i:
	var layout: MapLayout = catalogue.layout
	return layout.cell_of(id) if layout.frame_of(id) == MapLayout.WORLD else catalogue.coordinate(id)

## The regions' `filler` blocks, by region.
static func specs_of(overlay: MapOverlay) -> Dictionary:
	var found: Dictionary = {}
	if overlay == null:
		return found
	var regions: Dictionary = overlay.regions()
	for region: Variant in regions:
		var entry: Variant = regions[region]
		if entry is Dictionary and (entry as Dictionary).get("filler") is Dictionary:
			found[str(region)] = (entry as Dictionary)["filler"]
	return found

## Whether a cell of the world may be filled: no room nor footprint takes it (MapLayout.cell_free()), and where the map
## has land, it stands over the sea and is neither water nor road (LayoutLand.land_kind(), the bake's classes).
static func open_on(layout: MapLayout) -> Callable:
	return func(cell: Vector3i) -> bool:
		if not layout.cell_free(MapLayout.WORLD, cell):
			return false
		if not layout.has_land():
			return true
		if layout.ground.at_cell(cell) <= 0.5:
			return false
		var kind: Color = LayoutLand.land_kind(layout, cell)
		return kind.b <= WATER_CLASS and kind.a <= ROAD_CLASS

## A block's band, at most REACH_MOST.
func reach_of(region: String) -> int:
	return clampi(int((specs.get(region, {}) as Dictionary).get("band", REACH_MOST)), 0, REACH_MOST)

## The seed rooms of a seed cell (MapFiller lights the cell once one of them is entered).
func seed_ids(cell: Vector2i) -> Array:
	return seeds[cell][2] if seeds.has(cell) else []

## Lights every seed.
func light_all() -> Dictionary[Vector2i, bool]:
	return light(seeds.keys())

## Lights `more` seed cells; returns the cells whose band entry changed (joined, left or changed distance or region).
func light(more: Array) -> Dictionary[Vector2i, bool]:
	var touched: Dictionary[Vector2i, bool] = {}
	for value: Variant in more:
		var seed: Vector2i = value
		if lit.has(seed) or not seeds.has(seed):
			continue
		lit[seed] = true
		var region: String = seeds[seed][0]
		var z: int = int(seeds[seed][1])
		var reach: int = reach_of(region)
		for dy: int in range(-reach, reach + 1):
			for dx: int in range(-reach, reach + 1):
				var cell: Vector2i = seed + Vector2i(dx, dy)
				if seeds.has(cell) or voters.has(cell):
					continue
				var d: int = maxi(absi(dx), absi(dy))
				var was: Array = nearest.get(cell, [])
				if was.is_empty() or before(d, region, seed, was):
					nearest[cell] = [d, region, z, seed]
					touched[cell] = true
	var changed: Dictionary[Vector2i, bool] = {}
	for cell: Vector2i in touched:
		var entry: Array = settle(cell)
		var had: Array = cells.get(cell, [])
		if entry == had:
			continue
		if entry.is_empty():
			cells.erase(cell)
		else:
			cells[cell] = entry
		changed[cell] = true
	if not changed.is_empty():
		revision += 1
	return changed

## Whether a seed at `d` of `region` from `seed` is nearer than `was` ([d, region, z, seed]); ties go by region, then
## by the seed's place, so that the order seeds are lit in does not matter.
static func before(d: int, region: String, seed: Vector2i, was: Array) -> bool:
	if d != int(was[0]):
		return d < int(was[0])
	if region != str(was[1]):
		return region < str(was[1])
	var other: Vector2i = was[3]
	return seed.y < other.y or (seed.y == other.y and seed.x < other.x)

## A cell's band entry from its nearest seed: [] where it is past the seed's band, not open, or outvoted.
func settle(cell: Vector2i) -> Array:
	var near: Array = nearest.get(cell, [])
	if near.is_empty():
		return []
	var d: int = near[0]
	if d < 1 or d > reach_of(str(near[1])):
		return []
	if open.is_valid() and not open_for(cell, int(near[2])):
		return []
	# The vote: a voting room strictly nearer than the seed.
	for r: int in range(1, d):
		for dy: int in range(-r, r + 1):
			for dx: int in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) == r and voters.has(cell + Vector2i(dx, dy)):
					return []
	return [d, near[1], near[2], near[3], factor_of(cell)]

## Whether `cell` may take the band of a seed on storey `z`: open on the seed's storey and on the land's (storey 0), where the band's trees
## stand (MapFiller seats them on the world's ground). FIX.582: a tree-top room a storey up (118067-118070 east of the Old Forest) opened
## the cells round it on its own storey only, over the forest rooms of the ground.
func open_for(cell: Vector2i, z: int) -> bool:
	return bool(open.call(Vector3i(cell.x, cell.y, z))) and (z == 0 or bool(open.call(Vector3i(cell.x, cell.y, 0))))

## How much of the band's growth a cell takes: 1; HILL_SHARE in hill country; 0 on the mountains and steep slopes.
func factor_of(cell: Vector2i) -> float:
	var factor: float = HILL_SHARE if hills.has(cell) else 1.0
	if not height.is_valid():
		return factor
	var here: float = float(height.call(cell))
	if here > MOUNTAIN_LAND:
		return 0.0
	var step: float = 0.0
	for side: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		step = maxf(step, absf(float(height.call(cell + side)) - here))
	if step > STEEP:
		return 0.0
	return HILL_SHARE if step > HILLY else factor

## The band's cells within `most` of their seed, by group of regions (`groups`: a name by region; a region not in it
## counts under its own name).
func census(most: int, groups: Dictionary = {}) -> Dictionary:
	var counts: Dictionary = {}
	for cell: Vector2i in cells:
		var entry: Array = cells[cell]
		if int(entry[0]) > most:
			continue
		var name: String = str(groups.get(entry[1], entry[1]))
		counts[name] = int(counts.get(name, 0)) + 1
	return counts

# --- The pieces --------------------------------------------------------------------------------------------------------

## A whole-number hash of a cell, an index and a salt, 0 to 1 (no sine hash).
static func hashed(x: int, y: int, k: int) -> float:
	var h: int = (x * 73856093 ^ y * 19349663 ^ k * 83492791 ^ SALT.hash()) & 0xFFFFFFFF
	h ^= h >> 16
	h = (h * 2246822519) & 0xFFFFFFFF
	h ^= h >> 13
	h = (h * 3266489917) & 0xFFFFFFFF
	h ^= h >> 16
	return float(h & 16777215) / 16777215.0

## Smooth value noise at a point in cells, -1 to 1: two octaves over a lattice hashed with SALT.
static func wander(p: Vector2) -> float:
	return value_noise(p * 0.55, 1) * 0.75 + value_noise(p * 1.6, 2) * 0.25

static func value_noise(p: Vector2, octave: int) -> float:
	var i := Vector2i(floori(p.x), floori(p.y))
	var f := Vector2(p.x - i.x, p.y - i.y)
	var u := Vector2(f.x * f.x * (3.0 - 2.0 * f.x), f.y * f.y * (3.0 - 2.0 * f.y))
	var a: float = hashed(i.x, i.y, 900 + octave)
	var b: float = hashed(i.x + 1, i.y, 900 + octave)
	var c: float = hashed(i.x, i.y + 1, 900 + octave)
	var d: float = hashed(i.x + 1, i.y + 1, 900 + octave)
	return lerpf(lerpf(a, b, u.x), lerpf(c, d, u.x), u.y) * 2.0 - 1.0

## How much of the growth a point keeps, 0 to 1: the block's `keep` curve (by distance 1, 2, ...) at the point's own
## distance from its seed -- half Chebyshev, half straight, so that no ring is square -- wandered by the noise, falling
## to 0 half a cell past `band`.
static func keep_at(p: Vector2, seed: Vector2i, keep: Array, band: int) -> float:
	var off := Vector2(absf(p.x - seed.x), absf(p.y - seed.y))
	var d: float = lerpf(maxf(off.x, off.y), off.length(), 0.5) + wander(p) * WANDER
	var last: int = mini(band, keep.size())
	if last <= 0:
		return 0.0
	if d <= 1.0:
		return float(keep[0])
	if d >= last + 0.5:
		return 0.0
	if d >= last:
		return lerpf(float(keep[last - 1]), 0.0, (d - last) / 0.5)
	var k: int = floori(d)
	return lerpf(float(keep[k - 1]), float(keep[k]), d - k)

## The pieces of a band cell: [kind, Vector3(x, foot height, y) in world cells and units, height, yaw, 0] where
## kind is one of the block's `kinds` or "tree_dead". `entry` is the cell's band entry, `spec`
## its block, `tier` {"band", "share", "trees"}; `land` (Vector2) -> float the drawn land's height at a point of the world in
## cells, `class_at` (Vector2) -> Color the drawn classes there (an invalid callable for none).
static func cell_pieces(cell: Vector2i, entry: Array, spec: Dictionary, tier: Dictionary, land: Callable,
		class_at: Callable) -> Array:
	var found: Array = []
	var d: int = entry[0]
	var factor: float = entry[4]
	var band: int = mini(int(tier.get("band", REACH_MOST)), int(spec.get("band", REACH_MOST)))
	if factor <= 0.0 or d > band:
		return found
	var seed: Vector2i = entry[3]
	var keep: Array = spec.get("keep", DEFAULT_KEEP)
	var count: int = int(tier.get("trees", CLOSE_TREES))
	var share: float = float(tier.get("share", 1.0)) * factor
	var kinds: Array = spec.get("kinds", ["tree_broadleaf"])
	var tall: Array = spec.get("height", [5.0, 8.0])
	var dead: float = float(spec.get("dead", 0.0))
	var placed: Array[Vector2] = []
	for n: int in range(count):
		# Best of five darts: the one furthest from those already placed (a Poisson-like scatter, no rows).
		var best := Vector2.ZERO
		var best_gap: float = -1.0
		for c: int in range(5):
			var dart := Vector2(cell.x + (hashed(cell.x, cell.y, n * 16 + c * 2) - 0.5) * INSET * 2.0,
				cell.y + (hashed(cell.x, cell.y, n * 16 + c * 2 + 1) - 0.5) * INSET * 2.0)
			var gap: float = 9.0
			for other: Vector2 in placed:
				gap = minf(gap, dart.distance_to(other))
			if gap > best_gap:
				best_gap = gap
				best = dart
		placed.append(best)
		if hashed(cell.x, cell.y, n * 16 + 11) >= keep_at(best, seed, keep, band) * share:
			continue
		if class_at.is_valid():
			var kind_here: Color = class_at.call(best)
			if kind_here.b > WATER_CLASS or kind_here.a > ROAD_CLASS:
				continue
		var ground: float = float(land.call(best)) if land.is_valid() else 0.0
		var pick: float = hashed(cell.x, cell.y, n * 16 + 12)
		var size: float = lerpf(float(tall[0]), float(tall[1]), hashed(cell.x, cell.y, n * 16 + 13))
		var yaw: float = hashed(cell.x, cell.y, n * 16 + 14) * TAU
		var kind: String = "tree_dead" if pick < dead else str(kinds[mini(int(pow(hashed(cell.x, cell.y, n * 16 + 15), 1.4) * kinds.size()), kinds.size() - 1)])
		found.append([kind, Vector3(best.x, ground - SINK, best.y), size * (0.7 if kind == "tree_dead" else 1.0), yaw, 0.0])
	return found
