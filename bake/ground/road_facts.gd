class_name RoadFacts
extends RefCounted

# Where the roads of a room of level 0 leave its sides, as the land paints them (SecretWays.offsets_of(), the
# room_offsets texture), worked out from data (docs/current/world-streaming.md, "Level 0 residency"): the same answers as
# RoomFacts.side_facts() and MapTerrain.road_leaves() give, which read the layout's lazily made index and the
# catalogue's Discovery-filtered exits and so want the main thread, here split in two:
#
# - snapshot(): what side_facts() reads of one room, taken as plain data -- its rectangle and size, the rooms across
#   each side (MapLayout.beside()), its own ways out each side (the map's, with whether each is a secret door), whether
#   each room across has a way back into it (and whether that is a secret door), and where each pair's way crosses
#   (RectIndex.way_crossing(), with its shift, crossing_shift()). It reads the layout, so it runs on the thread that
#   owns it: LayoutPipeline.load()'s loader thread before commit() (GroundModel.prepare()), or the main thread.
# - offsets(): the four sides' offsets from a snapshot and what is found of the secret doors (DiscoveryPolicy's
#   `enabled` and `secrets`, read only). Pure: no Node, no MapOverlay.resolve(), no RoomFacts, no layout; any thread.
#
# side_facts() reads nothing else for the offsets: not stands_aloft() (the trees), not RoomWays' rules. The offsets
# are worked out for all four sides; a side without a road is OFFSET_ZERO where the land reads them (mask()).
#
# Floats: the rectangle, the crossings and the sizes are kept as the Vector2/Rect2 the layout gives, and offsets()
# does the arithmetic of way_along(), toward_at() and road_leaves() in the same order and types, so the bytes are the
# same (tests/road_facts_smoke.gd, every road room of the map, Discovery off and on, secrets known and not).
#
# A side's axis and the side across are taken with `&` (side & 1, (side + 2) & 3), not `%`: an exported build caches an
# int's modulo on its first run, which is not safe for two threads at once (godot#124010, GroundJobs), and offsets()
# runs on the ground's workers, the loader and the main thread.

## As WorldTerrain.OFFSET_STEP and OFFSET_ZERO: an offset in units, OFFSET_STEP to a unit about OFFSET_ZERO.
const OFFSET_STEP: float = 16.0
const OFFSET_ZERO: int = 128
## RoomFacts.ALONG_EPSILON.
const ALONG_EPSILON: float = 0.0001
const SIDES: Array[String] = ["west", "north", "east", "south"]
## A snapshot's `back` bits for a room across a side: its way back leads into the room; that way is a secret door.
const BACK_LEADS: int = 1
const BACK_SECRET: int = 2

## Whether a room's roads can leave its sides off their middles, as SecretWays.offsets_of() asks: a room of one cell
## at full size (RoomFacts.unit_room()) whose middle is a cell's. The layout's owner thread. A mild miniature
## (ReliefScale) counts as one at full size: its ground and its roads keep the land's scale.
static func centred_cell(layout: MapLayout, id: String) -> Variant:
	var rect: Rect2 = layout.rect_of(id)
	if not rect.size.is_equal_approx(Vector2.ONE) \
			or not is_equal_approx(clampf(layout.scale_of(id) / ReliefScale.of(layout, id), 0.01, 1.0), 1.0):
		return null
	var centre: Vector2 = rect.get_center()
	var cell := Vector2i(roundi(centre.x), roundi(centre.y))
	return cell if centre.is_equal_approx(Vector2(cell)) else null

## What side_facts() and road_leaves() read of room `id` for its roads' offsets, as data (see the header):
## {"id", "rect", "dims", "sides": four {"next": PackedStringArray, "targets": PackedStringArray, "secret": bool,
## "back": PackedByteArray (BACK_* per room of next), "crossing": PackedVector2Array (way_crossing() per room of
## next)}, "near": the rooms whose secret doors the offsets follow (SecretWays.secret_rooms_near())}. Empty where the
## room cannot be done from data: a side whose cells across are more than one (way_cell() would read the targets'
## places), which a room of one cell standing on a cell never has. The layout's owner thread; the layout laid out.
static func snapshot(catalogue: MapCatalogue, layout: MapLayout, id: String) -> Dictionary:
	var exits: Dictionary = catalogue.rooms[id]["exits"]
	var lists: Array = []
	for side: int in range(4):
		lists.append(layout.beside(id, side))
	# The rooms whose secret doors the offsets follow, in SecretWays.secret_rooms_near()'s order.
	var near: PackedStringArray = []
	if has_secret(catalogue, id):
		near.append(id)
	for side: int in range(4):
		for other: Variant in lists[side]:
			var room: String = str(other)
			if not near.has(room) and catalogue.rooms.has(room) and has_secret(catalogue, room):
				near.append(room)
	var sides: Array[Dictionary] = []
	for side: int in range(4):
		if layout.edge_cells(id, side).size() > 1:
			return {}
		var entry: Dictionary = exits.get(SIDES[side], {})
		var targets: PackedStringArray = []
		for target: Variant in entry.get("outgoing", []):
			targets.append(str(target))
		var next: PackedStringArray = []
		var back := PackedByteArray()
		var back_way: String = SIDES[(side + 2) & 3]
		for other: Variant in lists[side]:
			var room: String = str(other)
			next.append(room)
			var bits: int = 0
			if catalogue.rooms.has(room):
				var way: Dictionary = (catalogue.rooms[room]["exits"] as Dictionary).get(back_way, {})
				if id in (way.get("outgoing", []) as Array):
					bits |= BACK_LEADS
				if MapPresentation.secret_door(way):
					bits |= BACK_SECRET
			back.append(bits)
		var here: Dictionary = {"next": next, "targets": targets, "secret": MapPresentation.secret_door(entry), "back": back}
		# Where each pair's way crosses: for a room no secret door touches only the partner's, which nothing found
		# changes (partner()); the others are never read.
		var crossing := PackedVector2Array()
		var every: bool = not near.is_empty()
		var only: int = -1 if every else partner(here, id, side, false, {})
		for k: int in range(next.size()):
			crossing.append(RectIndex.way_crossing(layout, id, next[k], lists) if every or k == only else MapLayout.NO_CROSSING)
		here["crossing"] = crossing
		sides.append(here)
	return {"id": id, "rect": layout.rect_of(id), "dims": layout.dims_of(id), "sides": sides, "near": near}

## Whether any of a room's ways is a secret door (SecretWays.secret_rooms_near()).
static func has_secret(catalogue: MapCatalogue, id: String) -> bool:
	var exits: Dictionary = catalogue.rooms[id]["exits"]
	for direction: String in exits:
		if MapPresentation.secret_door(exits[direction]):
			return true
	return false

## The four sides' offsets of a snapshot (snapshot()), OFFSET_STEP to a unit about OFFSET_ZERO, with the secret doors
## known as DiscoveryPolicy has them: `enabled` its mode, `secrets` its {room: {direction: true}} (read only). Every
## side worked out, road or not. Pure; any thread.
static func offsets(facts: Dictionary, enabled: bool = false, secrets: Dictionary = {}) -> PackedByteArray:
	var values := PackedByteArray([OFFSET_ZERO, OFFSET_ZERO, OFFSET_ZERO, OFFSET_ZERO])
	var id: String = facts["id"]
	var rect: Rect2 = facts["rect"]
	var dims: Vector2 = facts["dims"]
	var sides: Array = facts["sides"]
	for side: int in range(4):
		var here: Dictionary = sides[side]
		var across: int = partner(here, id, side, enabled, secrets)
		# RoomFacts.way_along(): at the pair's crossing, else the side's middle (one cell across at most: snapshot()).
		var span: Vector2 = side_span(rect, side)
		var along: float = (span.x + span.y) * 0.5
		if across >= 0:
			var at: Vector2 = (here["crossing"] as PackedVector2Array)[across]
			if not is_nan(at.x):
				along = clampf(at.y if (side & 1) == 0 else at.x, span.x, span.y)
		# RoomFacts.toward_at() and MapTerrain.road_leaves()' offset.
		var toward: Vector3 = toward_at(rect, side, along)
		var offset: float = toward.z * dims.y if (side & 1) == 0 else toward.x * dims.x
		values[side] = clampi(roundi(offset * OFFSET_STEP) + OFFSET_ZERO, 0, 255)
	return values

## The room across one side of a snapshot's (`here`, one of its "sides") its way that way crosses into, as an index of
## its "next": RoomFacts.way_partner() with the ways as the character knows them (DiscoveryPolicy.exits()) -- the
## first of the way's own targets across, else the first room across whose way back leads here; -1 for none. Pure.
static func partner(here: Dictionary, id: String, side: int, enabled: bool, secrets: Dictionary) -> int:
	var next: PackedStringArray = here["next"]
	var back: PackedByteArray = here["back"]
	# The way's own targets: none through a secret not found.
	if not unknown(enabled, secrets, id, SIDES[side], bool(here["secret"])):
		for target: String in here["targets"] as PackedStringArray:
			var k: int = next.find(target)
			if k >= 0:
				return k
	var back_way: String = SIDES[(side + 2) & 3]
	for k: int in range(next.size()):
		if back[k] & BACK_LEADS and not unknown(enabled, secrets, next[k], back_way, bool(back[k] & BACK_SECRET)):
			return k
	return -1

## Whether a way is a secret door not found (DiscoveryPolicy.secret_unknown()).
static func unknown(enabled: bool, secrets: Dictionary, id: String, direction: String, secret: bool) -> bool:
	return enabled and secret and not (secrets.get(id, {}) as Dictionary).has(direction)

## RoomFacts.side_span().
static func side_span(rect: Rect2, side: int) -> Vector2:
	return Vector2(rect.position.y, rect.end.y) if (side & 1) == 0 else Vector2(rect.position.x, rect.end.x)

## RoomFacts.toward_at() of a rectangle.
static func toward_at(rect: Rect2, side: int, at: float) -> Vector3:
	var span: Vector2 = side_span(rect, side)
	var along: float = ((at - span.x) / maxf(span.y - span.x, ALONG_EPSILON) - 0.5) * Grid.SIZE
	if is_zero_approx(along):
		return Vector3.ZERO
	return Vector3(0.0, 0.0, -along) if (side & 1) == 0 else Vector3(along, 0.0, 0.0)
