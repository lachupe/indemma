class_name ZoneMap
extends RefCounted

# The Zone of each land cell (FEAT.6, decision 1): every cell of the world surface's box takes the Zone of its nearest
# room, as far as REACH cells from the rooms -- about as far as the near-rooms tint (world_terrain.gdshader's area_*,
# room_mask blurred over some two cells) colours the land -- and none beyond: the open sea and the empty wilds belong
# to no Zone. One byte a cell, the Zone's number (ZoneBook.number_of(); 0 none), the rows north to south as the
# surface's images have them: the cell (x, y) is byte (north - y) * width + (x - west). The land reads it as a texture
# (WorldTerrain.set_zones()) and draws each Zone's border along the land from it, and the pointer is told its Zone by
# the same vote over the cells round it (vote()), so the two agree.
#
# The rooms are those the land draws on level 0, the discovered ones only in Discovery mode (as the land's mask holds
# them), so an unfound Zone has no cell (decision 8). A rectangle is a room's as MapLayout.rect_of() has it, in cells,
# a cell's middle on whole numbers.
#
# Pure data, thread-safe on its own arrays: a whole map is worked out on a worker (ZoneController), the rooms
# discovered later added here on the main thread (add()).

## How far from a room's rectangle, in cells, the land still takes its Zone.
const REACH: float = 2.0
## The vote's spread (cells) and its reach: the cells within VOTE_SIDE of a point each way count, weighed by a
## Gaussian of VOTE_SIGMA, so the border runs smooth and round across the cells rather than along their sides.
const VOTE_SIGMA: float = 0.7
const VOTE_SIDE: int = 2

var west: int = 0
var north: int = 0
var width: int = 0
var height: int = 0
## The Zone's number of each cell, and how far it is from its room squared (INF where none is near).
var zones := PackedByteArray()
var distances := PackedFloat32Array()
## Bumped by every change, for the texture that shows it.
var version: int = 0

func _init(box_west: int = 0, box_north: int = 0, box_width: int = 0, box_height: int = 0) -> void:
	west = box_west
	north = box_north
	width = maxi(box_width, 0)
	height = maxi(box_height, 0)
	clear()

func clear() -> void:
	zones = PackedByteArray()
	zones.resize(width * height)
	distances = PackedFloat32Array()
	distances.resize(width * height)
	distances.fill(INF)
	version += 1

## Lays rooms in: `rects` two entries a room (position, size, in cells), `numbers` a byte a room, its Zone (0: the
## room is left out). A cell nearer a room laid in than to any before takes its Zone; at the same distance the room
## laid in first keeps it. How many cells changed.
func add(rects: PackedVector2Array, numbers: PackedByteArray) -> int:
	var changed: int = 0
	var reach2: float = REACH * REACH
	for row: int in range(numbers.size()):
		var number: int = numbers[row]
		if number == 0:
			continue
		var low: Vector2 = rects[row * 2]
		var high: Vector2 = low + rects[row * 2 + 1]
		var x0: int = maxi(ceili(low.x - REACH), west)
		var x1: int = mini(floori(high.x + REACH), west + width - 1)
		var y0: int = maxi(ceili(low.y - REACH), north - height + 1)
		var y1: int = mini(floori(high.y + REACH), north)
		for y: int in range(y0, y1 + 1):
			var dy: float = maxf(maxf(low.y - y, y - high.y), 0.0)
			var dy2: float = dy * dy
			if dy2 > reach2:
				continue
			var line: int = (north - y) * width - west
			for x: int in range(x0, x1 + 1):
				var dx: float = maxf(maxf(low.x - x, x - high.x), 0.0)
				var d2: float = dx * dx + dy2
				if d2 > reach2:
					continue
				var at: int = line + x
				if d2 < distances[at]:
					distances[at] = d2
					if zones[at] != number:
						zones[at] = number
						changed += 1
	version += 1
	return changed

## The Zone's number of a cell, 0 outside the box or where no room is near.
func at_cell(x: int, y: int) -> int:
	if x < west or x >= west + width or y > north or y <= north - height:
		return 0
	return zones[(north - y) * width + (x - west)]

## The Zone at a point of the map (cells, a cell's middle on whole numbers) as the land draws it: the cells round it
## vote, each by a Gaussian of its distance, and the Zone with the most weight wins -- no Zone (0) too. The land's
## shader (world_terrain.gdshader's zone_vote()) is the same, so the pointer's Zone is the one drawn under it.
## [winner, its share, the runner-up, its share].
func vote(point: Vector2) -> Array:
	var base := Vector2i(floori(point.x), floori(point.y))
	var weights: Dictionary[int, float] = {}
	var total: float = 0.0
	var spread: float = 2.0 * VOTE_SIGMA * VOTE_SIGMA
	for oy: int in range(-VOTE_SIDE + 1, VOTE_SIDE + 1):
		for ox: int in range(-VOTE_SIDE + 1, VOTE_SIDE + 1):
			var cell := Vector2i(base.x + ox, base.y + oy)
			var weight: float = exp(-Vector2(cell).distance_squared_to(point) / spread)
			var number: int = at_cell(cell.x, cell.y)
			weights[number] = weights.get(number, 0.0) + weight
			total += weight
	var first: int = 0
	var first_share: float = -1.0
	var second: int = 0
	var second_share: float = 0.0
	for number: int in weights:
		var share: float = weights[number] / total
		if share > first_share:
			second = first
			second_share = maxf(first_share, 0.0)
			first = number
			first_share = share
		elif share > second_share:
			second = number
			second_share = share
	return [first, first_share, second, second_share]

## The Zone's number at a point as the land draws it: the point wandered as the shader wanders it (wander()), then
## vote()'s winner.
func zone_at(point: Vector2) -> int:
	return TypedRead.int_val(vote(wander(point))[0])

## The point moved as world_terrain.gdshader moves it before its vote, so a border bends with the land: by edge_noise()
## (edge_wander.gdshaderinc) at 0.6 of the point, up to WANDER / 2 each way.
const WANDER: float = 0.9
static func wander(point: Vector2) -> Vector2:
	var shift := Vector2(TerrainFacts.edge_noise(point * 0.6), TerrainFacts.edge_noise(point * 0.6 + Vector2(31.0, 7.0))) - Vector2(0.5, 0.5)
	return point + shift * WANDER

## The map as an image for the land, one R8 texel a cell.
func image() -> Image:
	return Image.create_from_data(maxi(width, 1), maxi(height, 1), false, Image.FORMAT_R8, zones if not zones.is_empty() else PackedByteArray([0]))

## How many cells each Zone holds, by number (the tests).
func counts() -> Dictionary[int, int]:
	var result: Dictionary[int, int] = {}
	for number: int in zones:
		if number != 0:
			result[number] = result.get(number, 0) + 1
	return result
