class_name FillerRanks
extends RefCounted
## The forest band's trees on the distance dial (FEAT.295; DistanceDial, DialRanks for a room's): MapFiller's trees between the
## rooms read as the rooms' own do, by the distance from the figure, so that one wood reads as one wood from the figure to the
## horizon.
##
## - How many: a band cell asks the number of trees a forest room of its kind asks (ForestStand: light, ordinary, deep, by its
##   seed's region and name), the middle of its span, so a cell and the room beside it carry about as many trees on as much
##   ground; the block's `keep` curve still thins the band away from its rooms (ForestBand.cell_pieces()).
## - Its own trees are class tree (custom (0, tree, size_far, 0)): as big as before near the figure, shrinking far off as a
##   room's do.
## - Extra ranks (extras(), through PiecePlacer.extra_ranks(), the room's own path): (count_far - 1) for each own tree, at most most_extra a cell (the tree class's numbers in
##   data/render/distance_dial.json, as a room's, capped by the tier's budget row), each growing in from its start, spread over the cell by darts of their
##   own hash, spaced from the cell's trees by the class's spacing at the largest footprint they ever have
##   (DistanceDial.peak()), and never on a texel of water or road (the cell itself is never a room: ForestBand).
## - Far off is the dial's: the crown masses the cells from 3 on held until now (a far shape by the distance from the rooms) are
##   gone; the filler's far trees are the dial's small trees.
## - Beyond the detail window: a forest room past the window's square has none of its own trees (the distant map draws its
##   ground only), so its cell (a lit seed of the band) carries the band's trees too, with their extra ranks, marked
##   DistanceDial.BEYOND: at nothing inside the window's square, where the room's own trees stand, on the dial outside it.
##   The wood then goes on past the window as far as the band's reach (MapFiller.DETAIL).
## - The cost: the tier's `filler_extra` in the data file's `budget` table (DistanceDial.filler_extra()) caps a mesh's extra ranks over the window, the latest
##   starts of the farthest chunks left out first (MapFiller.build_chunk()).

## Where the extra ranks' darts start in the cell's hash (ForestBand.hashed()), clear of the own trees' (n * 16 + 15 at most); a dart's eight hashes from k = HASH_FROM + (slot * tries + attempt) * 8 (PiecePlacer.tries()).
const HASH_FROM: int = 1 << 16

## The number of trees a band cell of `region` asks, its seed's room named `room_name`: the middle of a forest room's span of
## its kind (ForestStand).
static func trees_of(density: Dictionary, region: String, room_name: String) -> int:
	var kind: String = ForestStand.kind_of(density, region, room_name, 1.0)
	var span: Array = ((density.get("kinds", {}) as Dictionary).get(kind, {}) as Dictionary).get("trees", [ForestBand.CLOSE_TREES, ForestBand.CLOSE_TREES])
	return roundi((float(span[0]) + float(span[1])) * 0.5)

## The extra ranks of a band cell whose own trees are `own` (ForestBand.cell_pieces()' pieces): pieces of the same form, a
## sixth field the t each starts at (rising). `class_at` and `land` as cell_pieces() takes them; `foot_of` (kind, height) ->
## how far round a tree of that height reaches (units); `tier` the quality tier whose budget caps the count (DistanceDial.budget()).
static func extras(cell: Vector2i, own: Array, dial: Dictionary, class_at: Callable, land: Callable, foot_of: Callable,
		tier: String = "") -> Array:
	var found: Array = []
	if own.is_empty() or not DistanceDial.on(dial):
		return found
	var crowd := PiecePlacer.Crowd.new()
	for piece: Array in own:
		var at: Vector3 = piece[1]
		crowd.add(Vector3(at.x * Grid.SIZE, 0.0, at.z * Grid.SIZE), float(foot_of.call(str(piece[0]), float(piece[2]))))
	var attempts: int = PiecePlacer.tries(dial)
	var jitter: Vector2 = PiecePlacer.size_jitter(dial)
	var dart: Callable = func(slot: int, attempt: int, _start: float) -> Array:
		var k: int = HASH_FROM + (slot * attempts + attempt) * 8
		var at := Vector2(cell.x + (ForestBand.hashed(cell.x, cell.y, k) - 0.5) * ForestBand.INSET * 2.0,
			cell.y + (ForestBand.hashed(cell.x, cell.y, k + 1) - 0.5) * ForestBand.INSET * 2.0)
		var model: Array = own[mini(int(ForestBand.hashed(cell.x, cell.y, k + 2) * own.size()), own.size() - 1)]
		var tall: float = float(model[2]) * lerpf(jitter.x, jitter.y, ForestBand.hashed(cell.x, cell.y, k + 3))
		return [model[0], Vector3(at.x * Grid.SIZE, 0.0, at.y * Grid.SIZE), float(foot_of.call(str(model[0]), tall)), at, tall, k]
	var take: Callable = func(d: Array, start: float, _foot: float) -> int:
		var at: Vector2 = d[3]
		if class_at.is_valid():
			var kind_here: Color = class_at.call(at)
			if kind_here.b > ForestBand.WATER_CLASS or kind_here.a > ForestBand.ROAD_CLASS:
				return PiecePlacer.AGAIN
		var ground: float = float(land.call(at)) if land.is_valid() else 0.0
		found.append([d[0], Vector3(at.x, ground - ForestBand.SINK, at.y), d[4], ForestBand.hashed(cell.x, cell.y, int(d[5]) + 4) * TAU, 0.0, start])
		return PiecePlacer.TAKEN
	PiecePlacer.wood_ranks(dial, own.size(), tier, crowd, dart, take)
	return found
