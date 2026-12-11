class_name ForestStand
extends RefCounted
## A forest room's own trees as a stated number (FEAT.303 D, the user 2026-11-16: "Forests actually cover the whole room, so
## trees should be placed not as sparsingly as before ... This should be a value defined by the forest and the zone"): the
## room asks for a number of trees by its forest's kind and its zone (asked(), data/render/forest_density.json), and plant()
## draws points over the whole room, leaning a little toward its closed sides (TerrainDressing.closed_lean()), drawing again
## after each rejection until the number stands or the free ground is full. The keep-outs are TerrainDressing.add()'s (the
## active area, its ways, the roads) and a spacing between the trees (PiecePlacer.Crowd). What was asked and what stood are
## kept on the room (ASKED, STOOD): no silent two-tree woods.
##
## Dark woods (TerrainDressing.dress_deep_forest()) and CanopyWood rooms keep their own planting.

const DATA_PATH: String = "res://data/render/forest_density.json"
## The metas on a room: the trees it asked for and how many stood.
const ASKED: StringName = &"forest_asked"
const STOOD: StringName = &"forest_stood"

## The numbers (the data file), read once for the process.
static func numbers() -> Dictionary:
	var parsed: Variant = JsonFile.fixed(DATA_PATH)
	return parsed if parsed is Dictionary else {}

## The kind of forest a room is: its region's (`regions`), deep where its name names a deep wood (`deep_names`)
## or says so (`deep_words`), light where its name says so (`light_words`) or where it is a wood's edge or a copse (`light_edge`: the share of forest round it), else the default.
static func kind_of(data: Dictionary, region: String, room_name: String, round_share: float) -> String:
	var kind: String = str((data.get("regions", {}) as Dictionary).get(region, data.get("default", "ordinary")))
	if round_share <= float(data.get("light_edge", 0.25)):
		return "light"
	var words: PackedStringArray = room_name.to_lower().replace(",", " ").split(" ", false)
	for word: Variant in data.get("light_words", []):
		if str(word) in words:
			return "light"
	for phrase: Variant in data.get("deep_names", []):
		if room_name.to_lower().contains(str(phrase)):
			return "deep"
	for word: Variant in data.get("deep_words", []):
		if str(word) in words:
			return "deep"
	return kind

## How many trees a room of `kind` asks for, drawn from its [least, most] with `rng`.
static func asked(data: Dictionary, kind: String, rng: RandomNumberGenerator) -> int:
	var span: Array = ((data.get("kinds", {}) as Dictionary).get(kind, {}) as Dictionary).get("trees", [12, 16])
	return rng.randi_range(int(span[0]), int(span[1]))

## The spacing share of a room of `kind`.
static func spacing(data: Dictionary, kind: String) -> float:
	return float(((data.get("kinds", {}) as Dictionary).get(kind, {}) as Dictionary).get("spacing", 0.6))

## Plants `count` trees in `groups` for `room` (TerrainDressing.build_details(), so add() keeps off the room's area and roads):
## each a point over the room, a kind from `species` (the first kind first, so its batch is always there), its height from
## `height_of` (rng -> float) and its footprint from `foot_of` (kind, tall -> [scale, footprint]). Where it fits and keeps the
## spacing it stands; else another point is drawn, up to the data's `draws` a tree. The trunks' points, in the order they stood.
static func plant(groups: Dictionary[String, Array], room: MapRoomView, rng: RandomNumberGenerator, count: int, gap: float,
		species: Array, height_of: Callable, foot_of: Callable) -> Array[Vector3]:
	var stood: Array[Vector3] = []
	var crowd := PiecePlacer.Crowd.new()
	var data: Dictionary = numbers()
	# how far from the room's middle a trunk may stand (its crown may reach into the next room, as a wood's does), and the draws
	# for each tree asked before the ground counts as full: the data's `reach` and `draws`
	var reach: float = float(data.get("reach", 7.4))
	var draws: int = int(data.get("draws", 14))
	var open: Array = room.get_meta(TerrainDressing.BORDER_OPEN, [])
	# a tree the wood's thinning toward open ground takes (SideDressing.state().keeps(), FEAT.306) is not drawn again elsewhere: the wood
	# has fewer trees, not the same trees pushed inward
	var thinned: int = 0
	for draw: int in range(count * draws):
		if stood.size() + thinned >= count:
			break
		var point: Vector3 = TerrainDressing.lean_point(open, rng, reach)
		var kind: String = str(species[0] if stood.is_empty() else species[rng.randi() % species.size()])
		var made: Array = foot_of.call(kind, float(height_of.call(rng)))
		var scale: float = made[0]
		var foot: float = made[1]
		var yaw: float = rng.randf_range(0.0, TAU)
		# (an open side's gap, FEAT.320, is no place for a tree: drawn again, so the wood keeps its number)
		if RoomExits.in_stairwell(room, point, 0.6) or crowd.crowded(point, foot, gap) or SideDressing.state().in_gap(kind, point):
			continue
		if not SideDressing.state().keeps(kind, point):
			thinned += 1
			continue
		if TerrainDressing.add(groups, kind, point, Vector3.ONE * scale, yaw, foot):
			crowd.add(point, foot)
			stood.append(point)
	room.set_meta(ASKED, count)
	room.set_meta(STOOD, stood.size())
	return stood
