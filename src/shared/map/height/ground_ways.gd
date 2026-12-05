class_name GroundWays
extends RefCounted

# Connections between rooms, one system (the refactor of 2026-10-17, part E). A way between two rooms that stand
# side by side (a way up or down to a room beside, or an exit along the ground whose ground is steep) is two edge
# points on the ground -- GroundHeight.edge_point() of each room, facing the other -- and the ground's profile between
# them. The piece follows from the profile alone:
#   path    the profile is gentle (PATH_GRADE): stones laid along it;
#   steps   it is steeper: treads, each level, on the profile;
#   ladder  only against a real face: a stretch steeper than FACE_GRADE that rises FACE_LEAST at least;
#   rope    from a deck's edge down to the floor under it (WayRules.deck_drop()'s rule): a rope ladder;
#   arrow   nothing fits (the ends meet, or no ground joins them; off the land a rise over a stair's: the room's own way), or
#           the two rooms are of one body of water, swum between (plan()).
#   model   a stair model laid from the lower end's ground up to the upper end's floor: a hand's (the overlay's `way_models` on
#           either room, the marble stair of Moria's east gate) chooses it, and the lower end then steps back into its room so
#           the flight is no steeper than MODEL_GRADE (the Threshold's ledge before part E). A kit flight in place of plain
#           steps is the builder's choice (GroundWayBuilder.stair_model()), on the same ends.
# Only an up or down exit gets a piece; an exit along the ground (a compass side) gets none, the land is the way.
# A pair is planned the same from either end (the ids in order) and drawn once, by the room at the pair's lower end.
# A hand's kind for the way (the overlay's `ways`) chooses the piece instead; a hand's place for it or a hand's model
# keeps the way in the room (RoomLayout.placed_ways()), and the entrances' portals stay the spaces' (MapLayout.portals_of()).
# What is built is RoomWaysBuilder.build()'s; what a figure walks is route().

## Rise per run up to which a way is a path (about 24 degrees).
const PATH_GRADE: float = 0.45
## Steeper than this over a stretch, the ground is a face.
const FACE_GRADE: float = 1.6
## The least rise of a face that takes a ladder (RoomLayout.COLUMN_LEAST).
const FACE_LEAST: float = 1.2
## A way rising less than this over a gentle profile builds nothing: the land is the way. The profile's spacing, in units.
const FLAT: float = 0.3
const SAMPLE: float = 0.5
## How far apart (in cells, either way) two rooms may stand for the ground between them to be their way.
const REACH_CELLS: float = 2.5
## A piece's width; how wide a hand's stair model (`model`) is laid at most (GroundWayBuilder.laid_stair(), RoomLayout.route_kept()).
const WIDTH: float = 1.6
const MODEL_WIDEST: float = 9.0
## Where the ground of the two rooms is no land (a space's frame), a rise up to this is steps, over it a ladder.
const STAIR_MOST: float = Grid.LEVEL_HEIGHT * 1.5

## The steepest a laid stair model runs (rise over run, 31 degrees): a pair whose ends are closer than that steps the lower end back
## into its room, along the upper room's edge normal only (model_ends()).
const MODEL_GRADE: float = 0.6
## How far inside its room's rectangle a laid model's foot stays.
const MODEL_INSET: float = 0.5

## The hand's kinds (the overlay's `ways`) and the piece each chooses.
const HAND_PIECES: Dictionary = {"stairs": "steps", "winding": "steps", "slope": "path", "climb": "ladder", "ladder": "ladder",
	"rope": "rope", "rope_ladder": "rope", "trapdoor": "ladder", "ledge": "ledge"}
## What each piece is called as a way's kind (WayShape.KINDS), for what reads the kind (the walker's climbing, the editor).
const KIND_OF: Dictionary = {"path": "slope", "steps": "stairs", "ladder": "ladder", "rope": "rope_ladder", "arrow": "slope",
	"model": "stairs", "ledge": "slope"}

## Whether the way from `id` to `far` is a way over the ground between them: two rooms of one frame, both a miniature's or
## neither, standing side by side (not one over the other) within REACH_CELLS. `laid`: a hand's
## model is laid on the way (plan()'s `model`), which joins a miniature's rooms drawn in one frame too (the Threshold of Moria and
## the Great Gates' terrace, gate:hand:great-gates).
static func applies(layout: MapLayout, id: String, far: String, laid: bool = false) -> bool:
	if layout == null or far.is_empty() or far == id or not layout.rooms.has(far) or not layout.rooms.has(id):
		return false
	if layout.frame_of(id) != layout.frame_of(far):
		return false
	# A miniature's room is drawn in the miniature (the perch of Dry Gulch 113182 and its shelf 113193, side by side in half cells): two
	# of the same miniature are joined over their ground as two rooms of the world are (review 2026-10-18 E24), one with a room
	# outside it only by a hand's model.
	if not laid and (layout.realised(id) or layout.realised(far)) \
			and not (layout.realised(id) and layout.realised(far) and layout.space_of(id) == layout.space_of(far)):
		return false
	var a: Rect2 = layout.rect_of(id)
	var b: Rect2 = layout.rect_of(far)
	# One over the other is a way through a floor, not over the ground; but a deck and the room under it in its cell
	# are joined at the deck's edge (WayRules.deck_drop()).
	if a.intersects(b) and not (a.end.x <= b.position.x + 0.001 or b.end.x <= a.position.x + 0.001
			or a.end.y <= b.position.y + 0.001 or b.end.y <= a.position.y + 0.001):
		return layout.ground.is_fixed(id) or layout.ground.is_fixed(far)
	var apart: Vector2 = b.get_center() - a.get_center()
	return maxf(absf(apart.x), absf(apart.y)) <= REACH_CELLS

## The side of `id` (Grid.SIDES: 0 west, 1 north, 2 east, 3 south) that faces `far`.
static func side_toward(layout: MapLayout, id: String, far: String) -> int:
	var apart: Vector2 = layout.rect_of(far).get_center() - layout.rect_of(id).get_center()
	if absf(apart.x) >= absf(apart.y):
		return 2 if apart.x > 0.0 else 0
	return 1 if apart.y > 0.0 else 3

## Whether the ground between two rooms is the land's (both the land's own ground, GroundHeight.at()).
static func on_land(layout: MapLayout, a: String, b: String) -> bool:
	var ground: GroundHeight = layout.ground
	return ground.has_land() and layout.frame_of(a) == MapLayout.WORLD and ground.land_holds(a) and ground.land_holds(b)

## The way between `id` and `far` ({} where applies() is false): {"lo", "hi" (the pair's ids in order), "a", "b" (the two
## ends, world units of the frame: a in lo, b in hi), "profile" (points from a to b on the ground), "piece", "rise"
## (b over a), "run", "face" ([first, last] profile index of the face a ladder climbs), "builder" (the room that draws
## it), "deck", "model" (a laid model's piece)}. The same for either end. `hand` is the hand's kind for the way, "" for none;
## `model` a hand's stair model for it (the overlay's `way_models` of either room), "" for none.
## `words`: what the rooms' words say of the way, the sentences it was read from (RoomWays.derive(), both ends, in the pair's order):
## a ladder or a ledge where they name one (choose()).
## `deck`: how a bridge's way down goes where the pair is a deck and the river under it (RoomWays.deck_mode()): "ladder" a ladder beside
## the deck at its end on the bank `beside` (deck_ladder(); `deck_edge` +1/-1 the deck's edge a hand's point chose, 0 either), "flight" a
## flight down on that bank (beside_ends()), else down from the deck's edge facing the river (through the deck where the words name a hatch).
static func plan(layout: MapLayout, id: String, far: String, hand: String = "", model: String = "", beside: int = -1,
		words: String = "", text: String = "", fall_aside: float = 0.0, deck: String = "", deck_edge: float = 0.0) -> Dictionary:
	if not applies(layout, id, far, not model.is_empty()):
		return {}
	var lo: String = id if id < far else far
	var hi: String = far if lo == id else id
	var ground: GroundHeight = layout.ground
	var a: Vector3 = end_of(layout, lo, hi)
	var b: Vector3 = end_of(layout, hi, lo)
	# A deck over the room under it in its cell (WayRules.deck_drop()): the rope hangs from the deck's edge facing that
	# room, straight down to its ground.
	if not model.is_empty():
		var laid: Array = model_ends(layout, lo, hi, a, b)
		var way: Dictionary = between(layout, laid[0], laid[1], on_land(layout, lo, hi), hand, false, true)
		way["model"] = model
		way["lo"] = lo
		way["hi"] = hi
		var lower: bool = (laid[0] as Vector3).y <= (laid[1] as Vector3).y
		way["builder"] = drawer(layout, lo if lower else hi, hi if lower else lo)
		return way
	var ladder: Dictionary = {}
	if layout.rect_of(lo).intersects(layout.rect_of(hi)) and (ground.is_fixed(lo) or ground.is_fixed(hi)):
		var deck_id: String = lo if ground.is_fixed(lo) else hi
		var under: String = hi if deck_id == lo else lo
		var edge: Vector3 = ground.edge_point(deck_id, side_toward(layout, deck_id, under), under)
		var foot := Vector3(edge.x, ground.at(edge.x, edge.z) if ground.land_holds(under) else ground.stand_height(under), edge.z)
		if beside >= 0 and deck == "ladder":
			# FEAT.272 S4: a ladder beside the deck at its end on the bank, its foot on the bank or a pier, its line clear of the land.
			ladder = deck_ladder(layout, deck_id, under, beside, deck_edge)
			if ladder.is_empty():
				# Nowhere beside the deck does a ladder drop far enough (the deck lies on its bank): a flight down on the bank, nothing climbed.
				deck = "flight"
			else:
				edge = ladder["head"]
				foot = ladder["foot"]
		if beside >= 0 and deck != "ladder":
			# A flight beside the deck (RoomWays.deck_mode() "flight", `beside` the bank's side of the river's cell): from the deck's
			# side near its end on that bank down along the deck to the river's ground, a flight's width out past the deck's edge.
			var flights: Array = beside_ends(layout, deck_id, under, beside)
			edge = flights[0]
			foot = flights[1]
			hand = "stairs"
		a = edge if deck_id == lo else foot
		b = foot if deck_id == lo else edge
	else:
		var aside: Vector3 = aside_of(layout, lo, hi, fall_aside)
		if aside != Vector3.ZERO:
			a = shifted_end(layout, lo, a, aside)
			b = shifted_end(layout, hi, b, aside)
	var pair: Array = [lo, hi]
	pair.sort()
	var result: Dictionary = between(layout, a, b, on_land(layout, lo, hi), hand, not ladder.is_empty() or
		(beside < 0 and (not is_nan(WayRules.deck_drop(layout, lo, hi, "up")) or not is_nan(WayRules.deck_drop(layout, lo, hi, "down")))),
		false, ground.has_land() and ground.land_holds(lo), ground.has_land() and ground.land_holds(hi), words, wide_enough(layout, lo, hi),
		"|".join(PackedStringArray(pair)))
	if beside >= 0:
		result["beside"] = beside
	if not ladder.is_empty():
		result["deck_ladder"] = ladder
	elif beside >= 0:
		result["deck_flight"] = true
	# Off the land, a rise over a stair's is a way through a floor (a hole, a trapdoor, a stairwell: the room's own, RoomWays), never
	# a ladder standing in the air with no face behind it (8551 Below a Ledge, 28 units off the cliff).
	if not bool(result["land"]) and hand.is_empty() and str(result["piece"]) == "arrow" and float(result["run"]) >= SAMPLE:
		return {}
	# Two rooms of one body of water (one reach, GroundHeight.reach_of()) are swum between: no path or steps, its arrow alone.
	# 3157 to 3166, a pond's two rooms at one level, drew a path at the water's surface, 1.6 over the bed (FIX.255).
	if hand.is_empty() and ground.reach_of(lo) > 0 and ground.reach_of(lo) == ground.reach_of(hi):
		result["piece"] = "arrow"
		result["chosen_by"] = "water"
	SideWays.mark(result, layout, lo, hi, hand); result["lo"] = lo      # SideWays: a way up or down that is also the rooms' shared side
	result["hi"] = hi
	look_of(result, hand, text, "|".join(PackedStringArray(pair)))
	result["builder"] = drawer(layout, lo if a.y <= b.y else hi, hi if a.y <= b.y else lo)
	if result.has("stages"):
		# The rim at the upper room's own floor (its stand), not the profile's end.
		result["stages"] = land_stages(layout, result, maxf(ground.stand_height(lo), ground.stand_height(hi)))
	return result

## FIX.795 step 3: the steepest a side passage runs (rise over run, 31 degrees, a laid flight's MODEL_GRADE): its foot steps back into
## the lower room, away from the upper, until it is no steeper (passage()).
const PASSAGE_GRADE: float = MODEL_GRADE

## A way planned by plan() between two rooms of a cave shell standing side by side on two storeys (WayRules.side_passage()), made the
## branch "side passage" (FIX.795 step 3; the user on 119261 and 109292: "No connection between up and down"): one straight ramp through
## the rock between the storeys, from its foot in the lower room to its head in the upper, both at the side the two rooms share; the
## cave shell opens the rock along it (bake/cave_shell: the passage's hollow and ramped ground on both storeys). The head is the upper
## room's end (end_of()); the foot the lower room's, stepped back away from the upper room only as far as PASSAGE_GRADE asks (inside the
## lower room, MODEL_INSET in). The profile is the straight line between them (the rock is opened along it, no ground lies between the
## two floors to follow); the piece is by the way's `kind`: a slope a path, anything else steps. The lower end draws it (`builder`); the
## upper end draws it too, as its landing (WayRules), because a cave draws one storey at a time. {} where `way` is no piece (an arrow).
static func passage(layout: MapLayout, way: Dictionary, kind: String, text: String) -> Dictionary:
	if str(way.get("piece", "arrow")) in ["arrow", "model", "rope"]:
		return {}
	var lo: String = str(way["lo"])
	var hi: String = str(way["hi"])
	var a: Vector3 = way["a"]
	var b: Vector3 = way["b"]
	var low_id: String = lo if a.y <= b.y else hi
	var low: Vector3 = a if low_id == lo else b
	var high: Vector3 = b if low_id == lo else a
	var flat := Vector2(low.x - high.x, low.z - high.z)
	var run: float = flat.length()
	var wanted: float = absf(high.y - low.y) / PASSAGE_GRADE
	if run > 0.001 and wanted > run:
		var away: Vector2 = flat / run
		# Inside the lower room's rectangle (world units: x east, z south), MODEL_INSET in.
		var rect: Rect2 = layout.rect_of(low_id)
		var west: float = rect.position.x * Grid.SIZE + MODEL_INSET
		var east: float = rect.end.x * Grid.SIZE - MODEL_INSET
		var north: float = -rect.end.y * Grid.SIZE + MODEL_INSET
		var south: float = -rect.position.y * Grid.SIZE - MODEL_INSET
		var reach: float = wanted
		for axis: int in range(2):
			var step: float = away[axis]
			var from: float = high.x if axis == 0 else high.z
			var lo_edge: float = west if axis == 0 else north
			var hi_edge: float = east if axis == 0 else south
			if step > 0.0001:
				reach = minf(reach, (hi_edge - from) / step)
			elif step < -0.0001:
				reach = minf(reach, (lo_edge - from) / step)
		reach = maxf(reach, run)
		low = Vector3(high.x + away.x * reach, low.y, high.z + away.y * reach)
	var result: Dictionary = between(layout, low if low_id == lo else high, high if low_id == lo else low, false, "", false, true)
	result["piece"] = "path" if kind == "slope" else "steps"
	result["chosen_by"] = "side passage"
	result["branch"] = "side passage"
	result["lo"] = lo
	result["hi"] = hi
	var pair: Array = [lo, hi]
	pair.sort()
	look_of(result, "", text, "|".join(PackedStringArray(pair)))
	result["builder"] = drawer(layout, low_id, hi if low_id == lo else lo)
	return result

## How far a side passage's line keeps off a room of its storey that is not of its pair (the cave shell's hollow round the line, 2.6 to
## 3.4 units, and a rock wall before the other room's hollow): passage_open().
const PASSAGE_KEEP: float = 4.0

## The share of a side passage from `from` (its end in room `id`) toward `to` (world units) that room `id`'s storey can open: up to the
## first point of the line within PASSAGE_KEEP of the cell of another room of that storey and frame than `id` and `far` (a room under the
## upper room, or over the lower). 1 where the whole line is clear. The lower room's storey opens it whole or the pair is no side passage
## (WayRules.side_passage()); the upper room's opens it from its head as far as this gives (its landing).
static func passage_open(layout: MapLayout, id: String, far: String, from: Vector3, to: Vector3) -> float:
	const SAMPLES: int = 64
	var storey: int = layout.storey_of(id)
	var frame: StringName = layout.frame_of(id)
	var cells: Array[Rect2] = []
	for other: Variant in layout.rooms:
		var key: String = str(other)
		if key == id or key == far or layout.storey_of(key) != storey or layout.frame_of(key) != frame:
			continue
		var rect: Rect2 = layout.rect_of(key)
		var cell := Rect2(rect.get_center() - Vector2(0.5, 0.5), Vector2.ONE).merge(rect)
		cells.append(Rect2(cell.position * Grid.SIZE, cell.size * Grid.SIZE).grow(PASSAGE_KEEP))
	if cells.is_empty():
		return 1.0
	for i: int in range(SAMPLES + 1):
		var p: Vector3 = from.lerp(to, float(i) / SAMPLES)
		var plan := Vector2(p.x, -p.z)
		for cell: Rect2 in cells:
			if cell.has_point(plan):
				return float(maxi(i - 1, 0)) / SAMPLES
	return 1.0

## A side passage's foot and head (passage()) in room `id`'s frame, the stretch `from` (a share of the way from foot to head) on:
## [foot east, foot north, foot up, head east, head north, head up], units from the room's middle and its floor (stand_height()): what
## the way record carries for the cave shell (`passage`: the stretch of it the room's storey opens).
static func passage_ends(layout: MapLayout, id: String, way: Dictionary, from: float = 0.0) -> Array:
	var a: Vector3 = way["a"]
	var b: Vector3 = way["b"]
	var foot: Vector3 = a if a.y <= b.y else b
	var head: Vector3 = b if a.y <= b.y else a
	var ends: PackedVector3Array = local_points(layout, id, PackedVector3Array([foot.lerp(head, from), head]))
	var out: Array = []
	for p: Vector3 in ends:
		out.append_array([snappedf(p.x, 0.01), snappedf(-p.z, 0.01), snappedf(p.y, 0.01)])
	return out

## How far along the side the pair shares the way between `lo` and `hi` steps aside (world units), plan()'s ends moved by it
## (shifted_end()): of a way in's model on that side (aside_of_mouth()), or, `fall_aside` not 0 (WayRules.fall_aside()), of a
## waterfall there: the way climbs at the side's far end beside the falling water, as far along as the rooms allow (shifted_end()
## keeps it EDGE_KEEP inside them; the user at 16477: "the stair should be for example on the MAX east possible side of the room
## and the waterfall falling down"). ZERO where it stays at the edge points.
static func aside_of(layout: MapLayout, lo: String, hi: String, fall_aside: float = 0.0) -> Vector3:
	if fall_aside == 0.0:
		return aside_of_mouth(layout, lo, hi)
	var side: int = side_toward(layout, lo, hi)
	return (Vector3(FALL_ASIDE, 0.0, 0.0) if side == 1 or side == 3 else Vector3(0.0, 0.0, -FALL_ASIDE)) * signf(fall_aside)

## How far along the side a way steps aside of a waterfall on that side: to the side's end (shifted_end() holds it inside the rooms).
const FALL_ASIDE: float = Grid.SIZE

## How far along the side a way steps aside of a model standing at a way in on that side (MAPEDIT.90 round 3: the rope down
## Treacherous Cliff 8988's east face landed on the Bear's Cave's mouth in 9020's west side, both on the side's middle).
const MOUTH_ASIDE: float = 5.0

## The step aside (world units, along the side the pair shares) for a way between `lo` and `hi` where either room has a way in's
## model on that side (a Portal's look "model": a cave's mouth, a door, a hut): MOUTH_ASIDE toward the side's north or east end,
## or ZERO where none stands there. The same from either end.
static func aside_of_mouth(layout: MapLayout, lo: String, hi: String) -> Vector3:
	for pair: Array in [[lo, hi], [hi, lo]]:
		var side: int = side_toward(layout, str(pair[0]), str(pair[1]))
		for portal: Dictionary in layout.portals_from(str(pair[0])):
			if str(portal.get("look", "")) == "model" and str(portal.get("dir", "")) == Grid.SIDES[side]:
				# Along the side: east for a north or south side, north (-z) for a west or east one.
				return Vector3(MOUTH_ASIDE, 0.0, 0.0) if side == 1 or side == 3 else Vector3(0.0, 0.0, -MOUTH_ASIDE)
	return Vector3.ZERO

## A way's end `end` in room `id` moved by `aside`, kept EDGE_KEEP inside the room's rectangle and on the ground there.
static func shifted_end(layout: MapLayout, id: String, end: Vector3, aside: Vector3) -> Vector3:
	var rect: Rect2 = layout.rect_of(id)
	var moved: Vector3 = end + aside
	moved.x = clampf(moved.x, rect.position.x * Grid.SIZE + EDGE_KEEP, maxf(rect.end.x * Grid.SIZE - EDGE_KEEP, rect.position.x * Grid.SIZE + EDGE_KEEP))
	moved.z = clampf(moved.z, -rect.end.y * Grid.SIZE + EDGE_KEEP, maxf(-rect.position.y * Grid.SIZE - EDGE_KEEP, -rect.end.y * Grid.SIZE + EDGE_KEEP))
	var ground: GroundHeight = layout.ground
	if ground.has_land() and ground.land_holds(id):
		moved.y = ground.at(moved.x, moved.z)
		moved = meet_floor(layout, id, moved)
	return moved

## Whether both rooms of a pair are LEDGE_ROOM cells wide at the least across the way between them, where a ledge's lanes run.
static func wide_enough(layout: MapLayout, lo: String, hi: String) -> bool:
	var apart: Vector2 = layout.rect_of(hi).get_center() - layout.rect_of(lo).get_center()
	var across := Vector2(absf(apart.y), absf(apart.x)).normalized() if apart.length() > 0.001 else Vector2(1.0, 0.0)
	for id: String in [lo, hi]:
		var size: Vector2 = layout.rect_of(id).size
		if absf(size.x * across.x) + absf(size.y * across.y) < LEDGE_ROOM - 0.001:
			return false
	return true

## The room that draws a pair's piece: the lower end, `low`, unless only the other end has the way (a one-way exit down a well,
## 2123 Thinker's Hill down to 17874 Bottom of the Well, which has no way up): the room with no way of the pair builds none of
## its ways, so the piece was nobody's and both ends were their arrow alone (door_ways_down_smoke).
static func drawer(layout: MapLayout, low: String, high: String) -> String:
	if leads(layout, low, high) or not leads(layout, high, low):
		return low
	return high

## Whether a room has a way up or down to another.
static func leads(layout: MapLayout, from: String, to: String) -> bool:
	for direction: String in MapLayout.VERTICAL:
		if to in ExitRule.of_room(layout.rooms, from, direction):
			return true
	return false

## How far in from the cell's side on the bank the head of a flight beside a deck stands, and the steepest it runs.
const BESIDE_IN: float = 1.6
const BESIDE_GRADE: float = 0.9

## The two ends of a flight beside a deck (plan()): [its head at the deck's floor, its foot on the ground of the room under it],
## world units. Along the deck from BESIDE_IN inside the cell's `side` (the bank) toward its middle, as far as its rise at
## BESIDE_GRADE asks (half a cell at most), a flight's half width past the deck's edge (WayShape.DECK_WIDTH).
static func beside_ends(layout: MapLayout, deck: String, under: String, side: int) -> Array:
	var ground: GroundHeight = layout.ground
	var middle: Vector2 = layout.rect_of(deck).get_center()
	var centre := Vector3(middle.x * Grid.SIZE, 0.0, -middle.y * Grid.SIZE)
	var along := Vector3(Grid.OFFSETS[side].x, 0.0, -Grid.OFFSETS[side].y)
	var across := Vector3(-along.z, 0.0, along.x)
	var out: float = WayShape.DECK_WIDTH * 0.5 + WIDTH * 0.5
	var head: Vector3 = centre + along * (Grid.SIZE * 0.5 - BESIDE_IN) + across * out
	head.y = ground.stand_height(deck)
	var low: float = ground.at(head.x, head.z) if ground.land_holds(under) else ground.stand_height(under)
	var run: float = clampf(absf(head.y - low) / BESIDE_GRADE, WIDTH, Grid.SIZE * 0.5 - BESIDE_IN)
	var foot: Vector3 = head - along * run
	foot.y = ground.at(foot.x, foot.z) if ground.land_holds(under) else ground.stand_height(under)
	return [head, foot]

## FEAT.272 S4 (the user, 2026-11-30): a bridge's ladder down. The least drop it climbs, how far past the deck's edge it hangs, half its
## width along the deck (its rails), and how far its foot leans out.
const LADDER_LEAST: float = 1.0
const LADDER_OUT: float = 0.3
const LADDER_HALF: float = 0.35
const LADDER_FOOT_OUT: float = 0.2

## The ladder beside a bridge's deck (plan(), RoomWays.deck_mode() "ladder"): hung a little past the deck's edge (`aside` +1 the edge to the
## left of the way toward the bank `side`, -1 the right, 0 either, the left first), from BESIDE_IN inside the cell's side on the bank toward
## the middle, at the first point where it drops LADDER_LEAST at least: {"head" (its top at the deck's floor), "foot" (on the bank: the land
## under its whole line, rails and leaning foot, is no higher than its foot, so nothing of it stands in the land), "pier" (no bank there:
## its foot stands on a pier at the river's surface), "out" (the deck edge's outward normal, x east, z south: what it leans against is the
## deck's side, whose face it faces)}. A foot on the bank wins over one on a pier; {} where it drops too little all along.
static func deck_ladder(layout: MapLayout, deck: String, under: String, side: int, aside: float = 0.0) -> Dictionary:
	var ground: GroundHeight = layout.ground
	var middle: Vector2 = layout.rect_of(deck).get_center()
	var centre := Vector3(middle.x * Grid.SIZE, 0.0, -middle.y * Grid.SIZE)
	var along := Vector3(Grid.OFFSETS[side].x, 0.0, -Grid.OFFSETS[side].y)
	var top: float = ground.stand_height(deck)
	var land: bool = ground.land_holds(under)
	var water: float = ground.reach_level(under) if layout.water(under) else NAN
	var on_pier: Dictionary = {}
	for sign: float in ([aside] if aside != 0.0 else [1.0, -1.0]):
		var out := Vector3(-along.z, 0.0, along.x) * sign
		var t: float = 0.0
		while t <= Grid.SIZE * 0.5 - BESIDE_IN:
			var head: Vector3 = centre + along * (Grid.SIZE * 0.5 - BESIDE_IN - t) + out * (WayShape.DECK_WIDTH * 0.5 + LADDER_OUT)
			head.y = top
			var low: float = -INF
			for p: Vector3 in [head + along * LADDER_HALF, head - along * LADDER_HALF, head + out * LADDER_FOOT_OUT,
					head + out * LADDER_FOOT_OUT + along * LADDER_HALF, head + out * LADDER_FOOT_OUT - along * LADDER_HALF]:
				low = maxf(low, ground.at(p.x, p.z) if land else ground.stand_height(under))
			var bank: bool = is_nan(water) or low >= water - 0.05
			var foot := Vector3(head.x, low if bank else water, head.z)
			if top - foot.y >= LADDER_LEAST:
				var found: Dictionary = {"head": head, "foot": foot, "pier": not bank, "out": out, "deck": deck}
				if bank:
					return found
				if on_pier.is_empty():
					on_pier = found
			t += SAMPLE
	return on_pier

## How far inside its room's rectangle a way's end stands at least (end_of(); review 2026-10-18 point 21: "The exits down are often at
## the very edge of the room. It is hard to tell which room the exit belongs to").
const EDGE_KEEP: float = 1.6

## The end in room `id` of the way to `far`: its edge point facing `far` (GroundHeight.edge_point()) where the ground meets the room's
## floor (meet_floor()), kept EDGE_KEEP inside the room's rectangle (a half cell's plate reaches to 1.2 of its side), on the ground.
static func end_of(layout: MapLayout, id: String, far: String) -> Vector3:
	var ground: GroundHeight = layout.ground
	var end: Vector3 = meet_floor(layout, id, ground.edge_point(id, side_toward(layout, id, far), far))
	var rect: Rect2 = layout.rect_of(id)
	var west: float = rect.position.x * Grid.SIZE + EDGE_KEEP
	var east: float = rect.end.x * Grid.SIZE - EDGE_KEEP
	var north: float = -rect.end.y * Grid.SIZE + EDGE_KEEP
	var south: float = -rect.position.y * Grid.SIZE - EDGE_KEEP
	if west < east and north < south:
		var kept := Vector3(clampf(end.x, west, east), end.y, clampf(end.z, north, south))
		if kept.distance_to(end) > 0.001:
			end = kept
			if ground.has_land() and ground.land_holds(id):
				end.y = ground.at(end.x, end.z)
	return end

## A way's end in room `id` where the ground meets the room's floor (review 2026-10-18 point 24, 8260 Mountain Peak: "ladder is
## cool, but it ends mid climb"): the edge point (GroundHeight.edge_point()) where the land there stands within FLAT of the room's
## floor, else the first point in from it toward the room's middle where it does, on at(), so that the way's profile holds the
## whole face up to the top edge (or down to its foot) and its piece reaches the floor; the middle at the floor where none does.
## Only where the land holds the room: elsewhere the edge point stands at the floor already.
static func meet_floor(layout: MapLayout, id: String, end: Vector3) -> Vector3:
	var ground: GroundHeight = layout.ground
	if not ground.has_land() or not ground.land_holds(id):
		return end
	var stand: float = ground.stand_height(id)
	if absf(end.y - stand) <= FLAT:
		return end
	var middle: Vector2 = layout.rect_of(id).get_center()
	var centre := Vector3(middle.x * Grid.SIZE, stand, -middle.y * Grid.SIZE)
	var flat := Vector2(centre.x - end.x, centre.z - end.z)
	var run: float = flat.length()
	var steps: int = int(floorf(run / SAMPLE))
	for i: int in range(1, steps + 1):
		var p: Vector3 = end.lerp(centre, i * SAMPLE / run)
		p.y = ground.at(p.x, p.z)
		if absf(p.y - stand) <= FLAT:
			return p
	# No point toward the middle stands at the floor (a room too narrow for a rim): the middle, on the ground there, never in the air.
	centre.y = ground.at(centre.x, centre.z)
	return centre

## The ends of a laid model's way (plan()): [lo's end, hi's end]. The upper end stays at its edge point; the lower end stands on the
## upper room's edge normal through it (the side facing the lower room, side_toward()), so the flight runs square to that edge, and
## steps back along that normal only, never sideways, until the flight is no steeper than MODEL_GRADE, at most to MODEL_INSET inside
## the room's rectangle, on the ground there (GroundHeight.at() where the land holds the room, else its floor). FIX.315, the user
## 2026-10-28 on the Threshold of Moria's marble stair: "Why is the stair not straight?": the foot was the lower room's own end
## (end_of(), walked toward its middle by meet_floor()), so any offset between it and the head skewed the flight.
static func model_ends(layout: MapLayout, lo: String, hi: String, a: Vector3, b: Vector3) -> Array:
	var ground: GroundHeight = layout.ground
	var low_id: String = lo if a.y <= b.y else hi
	var low: Vector3 = a if low_id == lo else b
	var high: Vector3 = b if low_id == lo else a
	var high_id: String = hi if low_id == lo else lo
	high = plate_head(layout, high_id, low_id, high)
	var away: Vector2 = model_axis(layout, high_id, low_id)
	var wanted: float = maxf(absf(high.y - low.y) / MODEL_GRADE, maxf(Vector2(low.x - high.x, low.z - high.z).dot(away), 0.0))
	# Inside the lower room's rectangle (world units: x east, z south), MODEL_INSET in.
	var rect: Rect2 = layout.rect_of(low_id)
	var west: float = rect.position.x * Grid.SIZE + MODEL_INSET
	var east: float = rect.end.x * Grid.SIZE - MODEL_INSET
	var north: float = -rect.end.y * Grid.SIZE + MODEL_INSET
	var south: float = -rect.position.y * Grid.SIZE - MODEL_INSET
	var reach: float = wanted
	for axis: int in range(2):
		var step: float = away[axis]
		var from: float = high.x if axis == 0 else high.z
		var lo_edge: float = west if axis == 0 else north
		var hi_edge: float = east if axis == 0 else south
		if step > 0.0001:
			reach = minf(reach, (hi_edge - from) / step)
		elif step < -0.0001:
			reach = minf(reach, (lo_edge - from) / step)
	reach = maxf(reach, 0.0)
	var foot := Vector3(high.x + away.x * reach, 0.0, high.z + away.y * reach)
	foot.y = ground.at(foot.x, foot.z) if ground.has_land() and layout.frame_of(low_id) == MapLayout.WORLD and ground.land_holds(low_id) \
		else ground.stand_height(low_id)
	return [foot, high] if low_id == lo else [high, foot]

## The line a laid model's flight runs along, from its head down to its foot (world units: x east, z south): the outward normal of
## the upper room's side facing the lower room (side_toward(); Grid.SIDES: 0 west, 1 north, 2 east, 3 south).
static func model_axis(layout: MapLayout, high_id: String, low_id: String) -> Vector2:
	match side_toward(layout, high_id, low_id):
		0:
			return Vector2(-1.0, 0.0)
		1:
			return Vector2(0.0, -1.0)
		2:
			return Vector2(1.0, 0.0)
	return Vector2(0.0, 1.0)

## The head of a laid model's way up to a built floor (GroundHeight.built_floor(): a plate of its own, not the land's) whose rectangle
## meets the lower room's along the side facing it: on that side, at the plate's floor, so the flight climbs to the plate's edge and
## not EDGE_INSET over its floor (The Great Gates' terrace, 17903, the user 2026-10-21: "built floor, own plate"; MAPEDIT.13: "the
## marble stair climbs the whole storey to the terrace's edge"). `head` otherwise.
static func plate_head(layout: MapLayout, high_id: String, low_id: String, head: Vector3) -> Vector3:
	if not GroundHeight.built_floor(layout, high_id) or layout.ground.land_holds(high_id):
		return head
	var side: int = side_toward(layout, high_id, low_id)
	var plate: Rect2 = layout.rect_of(high_id)
	var other: Rect2 = layout.rect_of(low_id)
	const MEET: float = 0.001
	var line: float
	match side:
		0:
			if absf(plate.position.x - other.end.x) > MEET:
				return head
			line = plate.position.x * Grid.SIZE
		2:
			if absf(plate.end.x - other.position.x) > MEET:
				return head
			line = plate.end.x * Grid.SIZE
		1:
			if absf(plate.end.y - other.position.y) > MEET:
				return head
			line = -plate.end.y * Grid.SIZE
		_:
			if absf(plate.position.y - other.end.y) > MEET:
				return head
			line = -plate.position.y * Grid.SIZE
	var at := head
	if side == 0 or side == 2:
		at.x = line
	else:
		at.z = line
	at.y = layout.ground.stand_height(high_id)
	return at

## The way between two points of a frame (world units), over the ground when `land` (GroundHeight.at()), else a step at
## the middle: {"a", "b", "profile", "rise", "run", "face", "land", "piece"}. `decked`: one end is a deck's edge (a rope).
## `laid`: a model is laid on it, whose flight is the way: the profile a straight line from end to end.
## `key`: the pair's two rooms in order ("a|b"), which names the bake's shipped ledge (WorldSurface.ledges).
static func between(layout: MapLayout, a: Vector3, b: Vector3, land: bool, hand: String = "", decked: bool = false,
		laid: bool = false, land_a: bool = false, land_b: bool = false, words: String = "", wide: bool = true, key: String = "") -> Dictionary:
	var ground: GroundHeight = layout.ground
	var run: float = Vector2(b.x - a.x, b.z - a.z).length()
	var count: int = maxi(int(ceilf(run / SAMPLE)), 1)
	var section := PackedVector3Array()
	for i: int in range(count + 1):
		var t: float = float(i) / count
		var p: Vector3 = a.lerp(b, t)
		if laid:
			pass
		elif land and i > 0 and i < count:
			p.y = ground.at(p.x, p.z)
		elif not land:
			# One end's room the land holds (a built floor's room beside open ground: 8547 A Valley under 8548 On the Edge): its half
			# of the profile is the land's, so no tread stands over the ground there.
			var held: bool = land_a if t < 0.5 else land_b
			p.y = ground.at(p.x, p.z) if held and i > 0 and i < count else (a.y if t < 0.5 else b.y)
		section.append(p)
	var result: Dictionary = {"a": a, "b": b, "profile": section, "rise": b.y - a.y, "run": run, "face": [], "land": land}
	result["piece"] = "model" if laid else "rope" if decked else choose(result, hand, words, wide)
	if str(result["piece"]) == "ledge":
		# One face a ledge zigzags up, the way's largest; any other is walked or climbed as before (GroundWayBuilder.parts()).
		result["faces"] = [result["face"]]
		var surface: GroundHeight.WorldSurfaceScript = ground.surface if ground != null else null
		if layout.plan_ledges or surface == null or not surface.ledges_shipped:
			result["course"] = GroundLedges.ledge_course(layout, result)
		else:
			# The bake's course, never planned again here (fix10 round 4), seated on the land (GroundLedges.seated()). No course shipped
			# for the pair, or one whose seated lanes are no whole zigzag (its notch lost to a later pass of the bake: MAPEDIT.796, 15242,
			# 38 of 55 shipped), is a ladder up the face: never a ledge drawn on land no notch holds for it.
			var seated: PackedVector3Array = GroundLedges.seated(surface.ledges.get(key, PackedVector3Array()), ground.at)
			if GroundLedges.seated_whole(seated):
				result["course"] = seated
				result["shipped"] = true
			else:
				result["piece"] = "ladder"
				result["chosen_by"] = "notch lost" if surface.ledges.has(key) else "no shipped ledge"
	if str(result["piece"]) == "ladder" and land:
		result["stages"] = land_stages(layout, result)
	return result

## A ladder's stages on the land (fix10 round 4, the user's rule: "everything stands on the standing surface at its own point, never on
## a room's level"): for each face the way climbs, the face's place found on the land (where the ground crosses half its rise between
## the face's two ends), the foot just in front of it on the ground there, the top at the rim behind it -- the first point past the face
## where the ground reaches the upper end's height within FLAT -- on the ground there; a face over LADDER_MOST in stages, their joints
## against the face (a stone ledge under each, drawn by the rooms' way builder). [[foot, top], ...] in the way's frame (world units).
## `upper`: the upper room's floor where the pair is known (plan()); else the face's high end is the rim's height.
static func land_stages(layout: MapLayout, way: Dictionary, upper: float = NAN) -> Array:
	var ground: GroundHeight = layout.ground
	var section: PackedVector3Array = way["profile"]
	var stages: Array = []
	for face: Array in way.get("faces", []):
		var first: int = clampi(int(face[0]), 0, section.size() - 1)
		var last: int = clampi(int(face[1]), first, section.size() - 1)
		if last <= first:
			continue
		var low: Vector3 = section[first] if section[first].y <= section[last].y else section[last]
		var high: Vector3 = section[last] if low == section[first] else section[first]
		var span := Vector2(high.x - low.x, high.z - low.z)
		var run: float = span.length()
		var dir: Vector2 = span / run if run > 0.01 else Vector2(0.0, 1.0)
		var half: float = (low.y + high.y) * 0.5
		var face_t: float = run * 0.5
		var t: float = 0.0
		while t <= run:
			if ground.at(low.x + dir.x * t, low.z + dir.y * t) >= half:
				face_t = t
				break
			t += STAGE_STEP
		var rim_t: float = run
		t = face_t
		while t <= run:
			if ground.at(low.x + dir.x * t, low.z + dir.y * t) >= (high.y if is_nan(upper) else maxf(upper, high.y)) - FLAT * 0.5:
				rim_t = minf(t + STAGE_STEP, run)
				break
			t += STAGE_STEP
		var rise: float = high.y - low.y
		var lean: float = clampf(rise * 0.1, STAGE_CLEAR, STAGE_LEAN)
		var foot_t: float = maxf(face_t - lean, 0.0)
		var foot := Vector3(low.x + dir.x * foot_t, 0.0, low.z + dir.y * foot_t)
		foot.y = ground.at(foot.x, foot.z)
		var top := Vector3(low.x + dir.x * rim_t, 0.0, low.z + dir.y * rim_t)
		top.y = ground.at(top.x, top.z)
		var against_t: float = maxf(face_t - STAGE_CLEAR, 0.0)
		var count: int = maxi(int(ceilf((top.y - foot.y) / STAGE_MOST)), 1)
		var from: Vector3 = foot
		for k: int in range(1, count):
			var joint := Vector3(low.x + dir.x * against_t, lerpf(foot.y, top.y, float(k) / count), low.z + dir.y * against_t)
			stages.append([from, joint])
			from = joint
		stages.append([from, top])
	return stages

## The step (units) the face and the rim are looked for along a ladder's line (land_stages()); the ladder's clearance off the face, its
## lean at the most and the longest one ladder may be (as GroundWayBuilder's FACE_CLEAR, LEAN_MOST and LADDER_MOST, which draws them).
const STAGE_STEP: float = 0.1
const STAGE_CLEAR: float = 0.12
const STAGE_LEAN: float = 0.6
const STAGE_MOST: float = 6.0

## A way's faces (index pairs into its profile) for room `id`'s local_profile(), which runs from this room's end: reversed with it.
static func local_faces(layout: MapLayout, id: String, way: Dictionary) -> Array:
	var faces: Array = way.get("faces", [])
	if str(way["lo"]) == id:
		return faces
	var n: int = (way["profile"] as PackedVector3Array).size()
	var out: Array = []
	for face: Array in faces:
		out.append([n - 1 - int(face[1]), n - 1 - int(face[0])])
	return out

# The words that make a way up or down a ladder (a ladder, a rope, handholds, a climb up a wall or a cliff, a sheer face) and a
# ledge (a ledge, a winding or narrow path, a track or a trail that climbs, a scramble, a climb up a slope): choose(). A ladder's
# words win where a sentence says both (113193 On a Rocky Shelf: "a way to descend to the bottom of the gulch by using some small
# cracks as handholds").
# (fix10 round 2, the user, 2026-10-19 at 101787: "you have to climb": a climb the words call difficult is handholds, not a stair:
# "making climbing up to the fields ... difficult", "a severely difficult climb down".)
# (the list: data/vocab/room_words.json, "ground_ways.LADDER_WORDS")
# (the list: data/vocab/room_words.json, "ground_ways.LEDGE_WORDS")
## Over this grade a face is sheer (67 degrees): a ladder, where nothing is said; up to it a ledge zigzags up it where the rooms are
## wide enough for its lanes (LEDGE_ROOM cells across the way, both).
const SHEER_GRADE: float = 2.4
const LEDGE_ROOM: float = 0.75

## The piece a planned way is (see the file's head). A hand's kind decides; then the words (LADDER_WORDS, LEDGE_WORDS), where there is
## a face for them; then the profile: a ledge up a face that is steep but not sheer where the rooms have the width, a ladder up a
## sheer or a narrow one (review 2026-10-18 E23: "What happened to the zig zag rocky ledges, btw? They do make sense sometimes.").
## `way["chosen_by"]` says which: "hand", "words" or "profile" (plan() sets "water" over it for two rooms of one body of water).
static func choose(way: Dictionary, hand: String, words: String = "", wide: bool = true) -> String:
	var rise: float = float(way["rise"])
	var run: float = float(way["run"])
	way["chosen_by"] = "profile"
	if hand == "ledge":
		# A hand's ledge (the user, 2026-10-25, at 115322 Garbage-strewn Canyon: "let go with hand setting for now"): the zigzag up the
		# way's face on the land however sheer the face or narrow the rooms (the bake's notch carves the lanes into a cut,
		# bake/steps/ledge_input.gd plans them); where the way has no face on the land the profile chooses, as with no hand.
		var faced: Array = face_of(way["profile"], false) if bool(way["land"]) and run >= SAMPLE else []
		if not faced.is_empty():
			way["chosen_by"] = "hand"
			way["face"] = faced
			var all_faces: Array = faces_of(way["profile"])
			way["faces"] = all_faces if not all_faces.is_empty() else [faced]
			return "ledge"
		hand = ""
	if HAND_PIECES.has(hand):
		way["chosen_by"] = "hand"
		var chosen: String = HAND_PIECES[hand]
		if chosen == "ladder":
			way["face"] = face_of(way["profile"], true)
			var faces: Array = faces_of(way["profile"])
			way["faces"] = faces if not faces.is_empty() else [way["face"]]
		return chosen
	if run < SAMPLE:
		return "arrow" if absf(rise) > FLAT else "path"
	var section: PackedVector3Array = way["profile"]
	var ladder_said: bool = not words.is_empty() and WordLists.rx("ground_ways.LADDER_WORDS").search(words) != null
	var ledge_said: bool = not ladder_said and not words.is_empty() and WordLists.rx("ground_ways.LEDGE_WORDS").search(words) != null
	if not bool(way["land"]):
		if absf(rise) <= FLAT:
			return "path"
		# Off the land the rooms' floors meet in a step at the middle: their words' ladder or climb up it (the gulch's handholds),
		# where that step is a face of FACE_LEAST at least. Tilted floors meeting in a lower step take steps (107060 Grey, Silky
		# Ladders up to 107061, a step of 1.0 in a rise of 1.2 on full5's land, 2026-10-20).
		var step: Array = face_of(section, false)
		if ladder_said and absf(rise) >= FACE_LEAST and not step.is_empty():
			way["chosen_by"] = "words"
			way["face"] = step
			way["faces"] = [way["face"]]
			return "ladder"
		if absf(rise) <= STAIR_MOST:
			return "steps"
		# No face to stand a ladder against off the land: nothing fits (plan() hands the way back to the room's own).
		return "arrow"
	var face: Array = face_of(section, false)
	if not face.is_empty():
		way["face"] = face
		var faces: Array = faces_of(section)
		way["faces"] = faces if not faces.is_empty() else [face]
		if ladder_said:
			way["chosen_by"] = "words"
			return "ladder"
		if ledge_said:
			way["chosen_by"] = "words"
			return "ledge"
		var sheer: bool = false
		for one: Array in way["faces"]:
			var first: int = int(one[0])
			var last: int = int(one[1])
			for i: int in range(first, last):
				sheer = sheer or absf(section[i + 1].y - section[i].y) / SAMPLE > SHEER_GRADE * 1.5
			var grade: float = absf(section[last].y - section[first].y) / maxf((last - first) * SAMPLE, SAMPLE)
			sheer = sheer or grade > SHEER_GRADE
		return "ladder" if sheer or not wide else "ledge"
	# The steepest stretch of two units.
	var steepest: float = absf(rise) / maxf(run, 0.001)
	var window: int = maxi(int(roundf(2.0 / SAMPLE)), 1)
	for i: int in range(section.size() - window):
		steepest = maxf(steepest, absf(section[i + window].y - section[i].y) / (window * SAMPLE))
	return "path" if steepest <= PATH_GRADE else "steps"

# The looks under each piece (FEAT.103, docs/tasks/mountains/WAYS-VARIETY.md; the user, 2026-10-22: "a few types of ladders and not
# bad procedural stairs all over the mountains ... it feels overused"). The piece stays the gameplay's (walked or climbed, the clip);
# the look is only how it is drawn (GroundWayBuilder.build()). A ladder piece: "ladder" (timber rails and rungs), "holds" (handholds
# in the rock: the wild's own), "crack" (handholds up a dark cleft), "scramble" (rocks stacked against a low face), "rope" (a rope
# fixed on iron pins), "iron" (iron rungs driven into the rock). Steps: "cut" (treads cut in the rock) or "boulders" (rocks laid as
# steps). A path: "stones". A ledge: "ledge" (its zigzag lanes, walked: the user, "Zigzag was supposed to be walkable").
# The words are the pair's whole text (both rooms' names and descriptions, WayRules.pair_text()).
# (the list: data/vocab/room_words.json, "ground_ways.LOOK_LADDER_WORDS")
# (the list: data/vocab/room_words.json, "ground_ways.LOOK_ROPE_WORDS")
# (the list: data/vocab/room_words.json, "ground_ways.LOOK_IRON_WORDS")
# (the list: data/vocab/room_words.json, "ground_ways.LOOK_CRACK_WORDS")
# (the list: data/vocab/room_words.json, "ground_ways.LOOK_SCRAMBLE_WORDS")
## The wild's climbs, where nothing is said: a face rising no more than this a scramble over stacked rocks for LOOK_SCRAMBLE_SHARE of
## the pairs (seeded), else handholds; a sheer one (choose()'s SHEER_GRADE) a rope fixed on pins for LOOK_ROPE_SHARE, else handholds.
const LOOK_SCRAMBLE_RISE: float = 3.5
const LOOK_SCRAMBLE_SHARE: float = 0.5
const LOOK_ROPE_SHARE: float = 0.4
## And on any other face a cleft (a crack's handholds) for this share: half, so no wild look is over half a bucket (FIX.600, Fable 11-22).
const LOOK_CRACK_SHARE: float = 0.5
# (the list: data/vocab/room_words.json, "ground_ways.LOOK_BOULDER_WORDS")
# (the list: data/vocab/room_words.json, "ground_ways.LOOK_CUT_WORDS")
## The share of the wild's steps (no words) drawn as boulders, the rest cut, by the pair's seed.
const LOOK_BOULDER_SHARE: float = 0.45

## The look of a planned way: way["look"], and way["look_by"] ("hand", "words", "seed", "wild": a climb's handholds where nothing else
## is chosen, or "piece": the piece has one look). A hand's
## kind keeps today's look for its piece (a hand's ladder is a ladder). `key` the pair ("lo|hi"): the seed, the same from either end and
## across loads. GroundWayBuilder.build() draws "holds", "rope", "iron" and "boulders" only in natural rock (a built place's way keeps
## the ladder and the plain treads).
static func look_of(way: Dictionary, hand: String, text: String, key: String) -> String:
	var piece: String = str(way.get("piece", ""))
	var look: String = ""
	var by: String = "piece"
	match piece:
		"ladder":
			if HAND_PIECES.has(hand):
				# a hand's climb is over the rock (RoomWays' "climb over rock"): handholds; its ladder or trapdoor a timber ladder, its rope a rope
				look = "holds" if hand == "climb" else ("rope" if hand in ["rope", "rope_ladder"] else "ladder")
				by = "hand"
			elif _said(WordLists.rx("ground_ways.LOOK_LADDER_WORDS"), text):
				look = "ladder"
				by = "words"
			elif _said(WordLists.rx("ground_ways.LOOK_IRON_WORDS"), text):
				look = "iron"
				by = "words"
			elif _said(WordLists.rx("ground_ways.LOOK_ROPE_WORDS"), text):
				look = "rope"
				by = "words"
			elif _said(WordLists.rx("ground_ways.LOOK_CRACK_WORDS"), text):
				look = "crack"
				by = "words"
			elif _said(WordLists.rx("ground_ways.LOOK_SCRAMBLE_WORDS"), text) and climb_measure(way).x <= LOOK_SCRAMBLE_RISE:
				look = "scramble"
				by = "words"
			else:
				var measure: Vector2 = climb_measure(way)
				look = "holds"
				by = "wild"
				if measure.x <= LOOK_SCRAMBLE_RISE and seeded(key, 2) < LOOK_SCRAMBLE_SHARE:
					look = "scramble"
					by = "seed"
				elif measure.y > SHEER_GRADE and seeded(key, 3) < LOOK_ROPE_SHARE:
					look = "rope"
					by = "seed"
				elif seeded(key, 4) < LOOK_CRACK_SHARE:
					look = "crack"
					by = "seed"
		"steps":
			if HAND_PIECES.has(hand):
				look = "cut"
				by = "hand"
			elif _said(WordLists.rx("ground_ways.LOOK_CUT_WORDS"), text):
				look = "cut"
				by = "words"
			elif _said(WordLists.rx("ground_ways.LOOK_BOULDER_WORDS"), text):
				look = "boulders"
				by = "words"
			else:
				look = "boulders" if seeded(key, 1) < LOOK_BOULDER_SHARE else "cut"
				by = "seed"
		"path":
			look = "stones"
		"ledge":
			look = "ledge"
		_:
			look = piece
	way["look"] = look
	way["look_by"] = by
	return look

## A climb's highest face (x, units) and its steepest grade (y, rise a unit over the face's run), over the way's faces (choose()).
static func climb_measure(way: Dictionary) -> Vector2:
	var section: PackedVector3Array = way.get("profile", PackedVector3Array())
	var faces: Array = way.get("faces", [])
	if faces.is_empty() and (way.get("face", []) as Array).size() == 2:
		faces = [way["face"]]
	var highest: float = 0.0
	var steepest: float = 0.0
	for face: Array in faces:
		var first: int = clampi(int(face[0]), 0, maxi(section.size() - 1, 0))
		var last: int = clampi(int(face[1]), first, maxi(section.size() - 1, 0))
		if last <= first:
			continue
		var rise: float = absf(section[last].y - section[first].y)
		highest = maxf(highest, rise)
		steepest = maxf(steepest, rise / maxf((last - first) * SAMPLE, SAMPLE))
	if highest == 0.0:
		highest = absf(float(way.get("rise", 0.0)))
	return Vector2(highest, steepest)

static func _said(pattern: RegEx, text: String) -> bool:
	return not text.is_empty() and pattern.search(text) != null

## A number in [0, 1) from a pair's key and a salt: the same for the same pair, from either end and in every load (String.hash()),
## stirred so that two salts of one pair are not alike (the hash of "k#3" and "k#4" differ by one: a pair that missed one draw missed
## the next as well).
static func seeded(key: String, salt: int) -> float:
	var h: float = sin(float(absi(key.hash()) % 1000003) * 12.9898 + float(salt) * 78.233) * 43758.5453
	return h - floorf(h)

## The face a ladder climbs on a profile: [first, last] index of the longest stretch steeper than FACE_GRADE that rises
## FACE_LEAST at least, [] for none; `any` takes the steepest stretch whatever it rises (a hand's ladder).
## A gentle stretch shorter than this between two steep ones is a crack in one face (face_of()): the ladder runs over it.
const FACE_GAP: int = 3

## Every face a ladder climbs on a profile (review 2026-10-18 E13, 7854 Misty Mountains: "a slab ledge, a short ladder piece, another
## slab, with bare face between"): each stretch steeper than FACE_GRADE (a crack of up to FACE_GAP gentle points inside it bridged) that
## rises FACE_LEAST at least, as [first, last] profile indices in order. GroundWayBuilder climbs each and walks the rest (GroundWayBuilder.parts()).
static func faces_of(section: PackedVector3Array) -> Array:
	var result: Array = []
	var start: int = -1
	var gentle: int = 0
	var count: int = section.size()
	for i: int in range(count):
		var steep: bool = i < count - 1 and absf(section[i + 1].y - section[i].y) / SAMPLE > FACE_GRADE
		if steep:
			if start < 0:
				start = i
			gentle = 0
			continue
		if start < 0:
			continue
		var ahead: bool = false
		for k: int in range(i, mini(i + FACE_GAP, count - 1)):
			ahead = ahead or absf(section[k + 1].y - section[k].y) / SAMPLE > FACE_GRADE
		if ahead and i < count - 1:
			gentle += 1
			continue
		# The face ends where the last steep stretch ended, not after the gentle points that follow it.
		var last: int = i - gentle
		if absf(section[last].y - section[start].y) >= FACE_LEAST:
			result.append([start, last])
		start = -1
		gentle = 0
	return result

static func face_of(section: PackedVector3Array, any: bool) -> Array:
	var best: Array = []
	var best_rise: float = 0.0
	var start: int = -1
	var gentle: int = 0
	for i: int in range(section.size()):
		var steep: bool = i < section.size() - 1 and absf(section[i + 1].y - section[i].y) / SAMPLE > FACE_GRADE
		# A short gentle stretch inside a face does not end it, unless the profile ends there.
		if not steep and start >= 0 and i < section.size() - 1:
			var ahead: bool = false
			for k: int in range(i + 1, mini(i + FACE_GAP + 1, section.size() - 1)):
				ahead = ahead or absf(section[k + 1].y - section[k].y) / SAMPLE > FACE_GRADE
			if ahead:
				gentle += 1
				continue
		if steep:
			gentle = 0
		if steep and start < 0:
			start = i
		elif not steep and start >= 0:
			var rise: float = absf(section[i].y - section[start].y)
			if rise > best_rise:
				best_rise = rise
				best = [start, i]
			start = -1
	if best_rise >= FACE_LEAST or (any and not best.is_empty()):
		return best
	if any and section.size() >= 2:
		return [0, section.size() - 1]
	return []

## The anchor of a way up or down that is a way over the ground, in RoomLayout.placed_ways()' terms, for room `id`:
## its place at this room's end of the way, facing the other end, with the plan kept as "ground_way".
static func anchor_for(layout: MapLayout, id: String, way: Dictionary) -> Dictionary:
	var here: Vector3 = way["a"] if str(way["lo"]) == id else way["b"]
	var there: Vector3 = way["b"] if str(way["lo"]) == id else way["a"]
	var middle: Vector2 = layout.rect_of(id).get_center()
	var east: float = here.x - middle.x * Grid.SIZE
	var north: float = -here.z - middle.y * Grid.SIZE
	var bearing: float = fposmod(rad_to_deg(atan2(there.x - here.x, -(there.z - here.z))), 360.0)
	if way.has("deck_ladder"):
		# A ladder beside a deck hangs straight down: it faces the deck's side it hangs from (deck_ladder() `out`, turned back).
		var out: Vector3 = (way["deck_ladder"] as Dictionary)["out"]
		bearing = fposmod(rad_to_deg(atan2(-out.x, out.z)), 360.0)
	var piece: String = str(way["piece"])
	return {"at": [snappedf(east, 0.01), snappedf(north, 0.01), snappedf(here.y - layout.ground.stand_height(id), 0.01)],
		"facing": snappedf(bearing, 0.1), "size": [WIDTH, 2.0], "way": KIND_OF[piece], "ground_way": way, "to": str(way["hi"] if str(way["lo"]) == id else way["lo"]),
		"drawn_here": str(way["builder"]) == id and piece != "arrow", "facing_way": "arrow" if piece == "arrow" or str(way["builder"]) != id else "ground",
		"reach": snappedf(maxf(absf(float(way["rise"])), 0.3), 0.01), "ground_route": route(layout, id, way)}

## The way's profile in room `id`'s ground frame (east, up off the room's floor, south), from this room's end to the other.
static func local_profile(layout: MapLayout, id: String, way: Dictionary) -> PackedVector3Array:
	var out: PackedVector3Array = local_points(layout, id, way["profile"])
	if str(way["lo"]) != id:
		out.reverse()
	return out

## Points of the frame (world units) in room `id`'s ground frame.
static func local_points(layout: MapLayout, id: String, points: PackedVector3Array) -> PackedVector3Array:
	var middle: Vector2 = layout.rect_of(id).get_center()
	var base := Vector3(middle.x * Grid.SIZE, layout.ground.stand_height(id), -middle.y * Grid.SIZE)
	var out := PackedVector3Array()
	for p: Vector3 in points:
		out.append(p - base)
	return out

## What a figure walks of the way, world units, from the lo end to the hi end: the profile, with a ledge's face walked by its course
## (ledge_course()) and not straight up it.
static func walked(way: Dictionary) -> PackedVector3Array:
	var section: PackedVector3Array = way["profile"]
	var course: PackedVector3Array = way.get("course", PackedVector3Array())
	if course.size() < 2 or (way.get("face", []) as Array).size() != 2:
		return section
	var first: int = int(way["face"][0])
	var last: int = int(way["face"][1])
	var ordered := PackedVector3Array(course)
	if section[first].y > section[last].y:
		ordered.reverse()
	var out := PackedVector3Array(section.slice(0, first))
	out.append_array(ordered)
	out.append_array(section.slice(last + 1))
	return out

## The path a figure takes coming out of the way into room `id`, in the room's ground frame: from the other end over what it
## walks of the way (walked()) to this end.
static func route(layout: MapLayout, id: String, way: Dictionary) -> PackedVector3Array:
	var points: PackedVector3Array = local_points(layout, id, walked(way))
	if str(way["lo"]) == id:
		points.reverse()
	return points
