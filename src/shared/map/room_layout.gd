class_name RoomLayout
extends RefCounted

const MapElevation = preload("res://src/shared/map/height/map_elevation.gd")

# The places in a room that are not props but still stand somewhere: the up and down exits,
# the spots where the player, the mobs and the group stand and where a guildmaster or a
# shopkeeper keeps to, and the slots the rules place props into.
#
# Every one of them is a special location in the room's own frame -- east and north of the
# room's middle, in room units, with a compass facing -- and each has a default the renderer
# has always used. An overlay moves one by naming it in the room's `place`, exactly as it moves
# a prop the words earned, so that the editor has one kind of thing to drag whatever it is.
#
# Kept apart from the geometry that uses them: MapRoomView builds its stairwells here, MapProps
# takes its slots from here, and the explorer stands people on the spots, but none of them owns
# where the places are.

## Which way each stairwell faces unless an overlay turns it, and the place its pieces are laid
## out at before they are carried to where it stands (see MapRoomView.build_vertical_exit). The facing
## is the frame every way is built in (RoomWays); where a way stands and how it is turned are worked
## out per room from the kind of way, the room's words, the rooms it joins and the walls behind it
## (placed_ways()). These positions are the fallback for a place carrying no kind of way, and the spot
## a space entered by a way up or down is first stood at, its entrance's middle over it, where the
## spaces are laid out on a thread RoomWays may not be used on (MapLayout.place_vertical()): the far
## corners, north-east for up and north-west for down, where the camera, which looks north, sees them.
## MapLayout.seat_vertical() then stands the space at the anchor's way as placed, with the way back
## out of its entrance right over or under it: one stair for the two rooms.
const EXITS: Dictionary = {
	"up": {"at": [5.6, 4.5], "facing": 0.0},
	"down": {"at": [-5.6, 4.5], "facing": 180.0},
}
## How far a stairwell reaches from its pivot, in the room's frame at its default facing: west,
## east, north and south edges, as offsets. The rules keep props and scatter out of this. A place
## carrying its kind of way takes that kind's footprint instead (RoomWays.footprint).
const STAIRWELL: Dictionary = {
	"up": Rect2(-1.9, -2.5, 4.3, 6.0),
	"down": Rect2(-2.4, -2.5, 4.3, 6.0),
}
## The opening a way down cuts in the floor, around its pivot at its default facing.
const HOLE := Rect2(-1.3, -1.7, 2.6, 3.4)

## Where people stand: the player, the ring the mobs stand in, and the group. GroupState reads
## MUME's Group package, but nothing yet tells which of the room's Room.Chars figures a member
## is, so until something does the group's spot only moves its handle. "loot" is where a
## container MUME lists in the room stands when no prop from the room's words is that
## container: by default a wall slot ahead of the player (see container_view.gd), and wherever a
## hand sets it once one has.
const SPOTS: Array[String] = ["player", "mobs", "group", "loot"]
## Spots with no fixed default, listed among a room's places only once a hand has set one, as a
## role's is: the loot spot's default follows the player, so a handle in the middle of the room
## would say nothing true.
const SET_BY_HAND: Array[String] = ["loot"]
## Characters whose name says what they do there, and who keep to a spot of their own in a
## room that has one set. Anyone else stands in the ring.
const ROLES: Array[String] = ["guildmaster", "shopkeeper", "innkeeper"]
## How far to either side of straight ahead a keeper's default spot may lie, in degrees: inside
## what the first-person camera shows, so that nobody the room is about stands out of view.
const KEEPER_VIEW: float = 55.0
## How far inside the walls a keeper's default spot is kept, and how near the player it may come.
const KEEPER_MARGIN: float = 1.6
const KEEPER_NEAREST: float = 2.5
## The slots the rules place landmarks, corner pieces and centre pieces into. The wall slots and
## the edge band are not listed: they follow the walls, and the edge band is scattered.
const QUADRANT: float = 4.7
const CORNER: float = 6.3
const SLOTS: Dictionary = {
	"quadrant:nw": [-QUADRANT, QUADRANT], "quadrant:ne": [QUADRANT, QUADRANT],
	"quadrant:sw": [-QUADRANT, -QUADRANT], "quadrant:se": [QUADRANT, -QUADRANT],
	"corner:nw": [-CORNER, CORNER], "corner:ne": [CORNER, CORNER],
	"corner:sw": [-CORNER, -CORNER], "corner:se": [CORNER, -CORNER],
	"center": [0.0, 0.0],
}

## Every place in the room, by id, each as {"at": [east, north], "facing": bearing}, with the
## room's own `place` laid over the defaults. A way up or down the room does not have is not
## listed, and a role's spot only once someone has set one. `cache` is placed_ways()'s, for a caller
## resolving many rooms in one pass, and `layout` the layout it places the ways for (placed_ways()).
static func resolve(catalogue: MapCatalogue, overlay: MapOverlay, id: String, vertical_exits: Array[String],
		cache: Dictionary = {}, layout: MapLayout = null) -> Dictionary:
	var result: Dictionary = {}
	# What each way is (RoomWays), and so how much floor it takes and where it stands clear of the walls,
	# is carried on its place for everything that asks. Where it stands is worked out for the room's ways
	# together, whichever of them is asked for, so that every caller sees it in one place.
	var ways: Dictionary = placed_ways(catalogue, overlay, id, vertical_exits, cache, layout)
	for direction: String in vertical_exits:
		if not EXITS.has(direction) or not ways.has(direction):
			continue
		result["exit:" + direction] = (ways[direction] as Dictionary).duplicate(true)
	# Where the surface owns the room's ground the slots stand on its plate (RoomGround): STAND content (the spots people stand
	# on, the slots the rules place landmarks and furniture into) is clipped to it, EDGE content (the ways, above) is not.
	var plate: Dictionary = {}
	var on: MapLayout = layout if layout != null else catalogue.layout
	if on != null and on.ground != null and on.ground.owns_any() and on.ground.land_holds(id):
		plate = RoomGround.plate_of(on, id)
	# The people's spots keep off the floor the room's ways take (ways_kept()), as the crowd does (RoomOccupants' clear_floor()):
	# on a small plate a way's end stands near its middle (7829 High in the Dark Mountains: the ladder down to 7830 starts at
	# the rim of a plate two units wide, and the player stood on its route).
	var kept: Array[Rect2] = ways_kept(result, vertical_exits)
	for spot: String in SPOTS:
		if spot in SET_BY_HAND:
			continue
		var stand: Vector2 = Vector2.ZERO if plate.is_empty() else RoomGround.clip_slot(plate, Vector2.ZERO)
		stand = clear_of_ways(stand, plate, kept)
		result["spot:" + spot] = {"at": [stand.x, stand.y], "facing": 0.0}
	for slot: String in SLOTS:
		var spot: Array = (SLOTS[slot] as Array).duplicate()
		if not plate.is_empty():
			var clipped: Vector2 = RoomGround.clip_slot(plate, Vector2(float(spot[0]), float(spot[1])))
			spot = [clipped.x, clipped.y]
		result["slot:" + slot] = {"at": spot, "facing": 0.0}
	var placed: Dictionary = overlay.room_places(catalogue, id)
	for key: String in placed:
		if not is_place(key):
			continue
		if key.begins_with("exit:"):
			continue
		result[key] = by_hand(key, result.get(key, {"at": [0.0, 0.0], "facing": 0.0}), placed[key])
	# A room that is its share of a spiral stair (SpiralStair): its spots on its steps (its ways are there in their records: lay_ways()).
	SpiralStair.lay_spots(catalogue, id, result)
	return result

## A place with a hand's `place` for it laid over it.
static func by_hand(key: String, anchor: Dictionary, hand: Dictionary) -> Dictionary:
	var result: Dictionary = anchor.duplicate(true)
	result.merge(hand, true)
	result["by_hand"] = true
	if key == "exit:down":
		# The opening under a way down is cut square to the room, so the stairwell turns
		# only in quarter turns.
		result["facing"] = fposmod(snappedf(float(result.get("facing", 180.0)), 90.0), 360.0)
	return result

## Where a room's ways up and down stand: "up" and "down" -> the way's place, as resolve() lists it (the way's kind, footprint, facing, the
## rule that placed it, `placed_by`), of every way the room's exits show and any of `asked`. The bake decided them once (FIX.795): its
## records (WayRecords, data/world/ways.json.gz) are read for the map laid out (WayRecords.applies()); a bake step laying the map out in the
## rules' mode, and a catalogue of made-up rooms (a test's), run the rules themselves (WayRules.placed_ways(): what they are and in what
## order they apply). `cache` and `on` are the rules' (WayRules).
static func placed_ways(catalogue: MapCatalogue, overlay: MapOverlay, id: String, asked: Array[String] = [],
		cache: Dictionary = {}, on: MapLayout = null) -> Dictionary:
	if not WayRecords.applies(catalogue):
		return WayRules.placed_ways(catalogue, overlay, id, asked, cache, on)
	return WayRecords.ends(catalogue, id, asked)

## Whether the bake's cave shell cut way `anchor`'s opening through its rock (the record's `shell_cut`, bake/way_records.py): the game
## cuts no hole of its own there.
static func baked(anchor: Dictionary) -> bool:
	return bool(anchor.get("shell_cut", false))

## Whether an id names one of these places rather than a prop.
static func is_place(key: String) -> bool:
	return key.begins_with("exit:") or key.begins_with("spot:") or key.begins_with("slot:")

## A place's point in the room's frame, as the renderer's coordinates: east, up, south.
static func point(anchor: Dictionary) -> Vector3:
	var at: Array = anchor.get("at", [0.0, 0.0])
	return Vector3(float(at[0]), float(at[2]) if at.size() > 2 else 0.0, -float(at[1]))

## The turn that brings a stairwell from its default facing to the one it is given. Compass
## bearings run clockwise seen from above, and a turn about +Y the other way.
static func exit_turn(direction: String, anchor: Dictionary) -> float:
	var default_facing: float = float(EXITS[direction]["facing"])
	return deg_to_rad(default_facing - float(anchor.get("facing", default_facing)))

## Where a stairwell's pivot is by default, as the renderer's coordinates.
static func exit_pivot(direction: String) -> Vector3:
	return point(EXITS[direction])

## The floor a stairwell takes, as a rectangle in the room's frame (east, south): the stairwell's reach turned with it and boxed square to the room.
static func stairwell_rect(direction: String, anchor: Dictionary) -> Rect2:
	var reach: Rect2 = RoomWays.footprint(anchor) if anchor.has("way") else STAIRWELL[direction]
	return turned_rect(reach, point(anchor), exit_turn(direction, anchor))

## How wide the floor kept clear along a way over the ground is, either side of its line, past the piece's own half width.
const WAY_KEPT: float = 0.6
## How far a people's spot (SPOTS) stands off the floor a way takes (clear_of_ways()).
const SPOT_CLEARANCE: float = 0.5

## The floor a way over the ground (GroundWays, an anchor with its "ground_route") takes in its room: a box round each stretch of its
## route over this room's floor, WAY_KEPT past the piece's half width (a hand's model's widest: 16350's marble stair, MAPEDIT.710), in the
## room's frame (x east, z south). RoomExits.keep_clear_of_ways().
static func route_kept(anchor: Dictionary) -> Array[Rect2]:
	var boxes: Array[Rect2] = []
	var route: PackedVector3Array = anchor.get("ground_route", PackedVector3Array())
	var half: float = Grid.SIZE * 0.5 + 1.0
	var wide: float = (GroundWays.MODEL_WIDEST if (anchor.get("ground_way", {}) as Dictionary).has("model") else GroundWays.WIDTH) * 0.5 + WAY_KEPT
	for i: int in range(route.size() - 1):
		var a := Vector2(route[i].x, route[i].z)
		var b := Vector2(route[i + 1].x, route[i + 1].z)
		# Only the stretch over this room's floor (the route runs on over the room it leads to).
		if maxf(absf(a.x), absf(a.y)) > half and maxf(absf(b.x), absf(b.y)) > half:
			continue
		boxes.append(Rect2(a, Vector2.ZERO).expand(b).grow(wide))
	return boxes

## The floor the ways up and down of a room's places (resolve()'s "exit:<direction>") take, as RoomExits.in_stairwell() reads it: each
## way's stairwell, and a way over the ground's route (route_kept()), in the room's frame (x east, z south).
static func ways_kept(places: Dictionary, vertical_exits: Array[String]) -> Array[Rect2]:
	var kept: Array[Rect2] = []
	for direction: String in vertical_exits:
		var anchor: Dictionary = places.get("exit:" + direction, {})
		if anchor.is_empty():
			continue
		kept.append(stairwell_rect(direction, anchor))
		kept.append_array(route_kept(anchor))
	return kept

## `stand` (east, north of the room's middle) moved off the floor `kept` (ways_kept()) by SPOT_CLEARANCE: unchanged where it is clear, else the
## nearest clear point on the room's plate, of the whole room without one or where the plate has none (MAPEDIT.934), or `stand` where none is.
static func clear_of_ways(stand: Vector2, plate: Dictionary, kept: Array[Rect2]) -> Vector2:
	if kept.is_empty() or spot_clear(stand, kept):
		return stand
	var centre: Vector2 = Vector2.ZERO if plate.is_empty() else plate["c"]
	var room_reach: float = Grid.SIZE * 0.5 - RoomGround.PROP_RADIUS - RoomGround.RIM_MARGIN
	var best: Vector2 = stand
	var best_distance: float = INF
	for ring: int in range(1, 9):
		for bearing: int in range(16):
			var toward: Vector2 = centre + Vector2.from_angle(TAU * bearing / 16.0) * ring
			var at: Vector2 = toward.clampf(-room_reach, room_reach) if plate.is_empty() else RoomGround.clip_slot(plate, toward)
			if spot_clear(at, kept) and at.distance_to(stand) < best_distance:
				best = at
				best_distance = at.distance_to(stand)
	return best if best_distance < INF or plate.is_empty() else clear_of_ways(stand, {}, kept)

## Whether `stand` (east, north) is SPOT_CLEARANCE off every rectangle of `kept` (x east, z south).
static func spot_clear(stand: Vector2, kept: Array[Rect2]) -> bool:
	var at := Vector2(stand.x, -stand.y)
	for rect: Rect2 in kept:
		if rect.grow(SPOT_CLEARANCE).has_point(at):
			return false
	return true

## The opening a way down cuts in the floor.
static func hole_rect(anchor: Dictionary) -> Rect2:
	return turned_rect(RoomWays.hole(anchor) if anchor.has("way") else HOLE, point(anchor), exit_turn("down", anchor))

## `offsets` around a pivot, turned about it and boxed square to the room.
static func turned_rect(offsets: Rect2, pivot: Vector3, turn: float) -> Rect2:
	var basis := Basis(Vector3.UP, turn)
	var corners: Array[Vector2] = [offsets.position, Vector2(offsets.end.x, offsets.position.y), offsets.end,
		Vector2(offsets.position.x, offsets.end.y)]
	var result := Rect2()
	for i: int in range(corners.size()):
		var turned: Vector3 = pivot + basis * Vector3(corners[i].x, 0.0, corners[i].y)
		var flat := Vector2(turned.x, turned.z)
		result = Rect2(flat, Vector2.ZERO) if i == 0 else result.expand(flat)
	return result

## Where the words of `phrase` first stand together in `words`, or -1.
static func phrase_at(words: PackedStringArray, phrase: PackedStringArray) -> int:
	if phrase.is_empty() or phrase.size() > words.size():
		return -1
	for start: int in range(words.size() - phrase.size() + 1):
		var whole: bool = true
		for offset: int in range(phrase.size()):
			if words[start + offset] != phrase[offset]:
				whole = false
				break
		if whole:
			return start
	return -1

## The words of a name as names are compared here: lower case, accents folded (MUME writes
## Dor-lomin where Tolkien has Dor-lómin), a hyphen parting words (a stone-troll is a troll, the
## Elven-smith a smith), an apostrophe joining them (Durin's Bane is "durins bane", so a
## possessive is not the name), and anything else a space. A leading article is dropped.
static func name_words(name: String) -> PackedStringArray:
	var cleaned: String = ""
	for character: String in name.to_lower():
		if character == "'" or character == "’":
			continue
		var plain: String = str(FOLDED.get(character, character))
		cleaned += plain if plain.to_upper() != plain.to_lower() or plain.is_valid_int() else " "
	var words: PackedStringArray = cleaned.split(" ", false)
	if not words.is_empty() and words[0] in ["a", "an", "the"]:
		words.remove_at(0)
	return words

## Accented letters and the plain ones they are compared as.
const FOLDED: Dictionary = {
	"á": "a", "à": "a", "â": "a", "ä": "a", "ã": "a", "å": "a", "é": "e", "è": "e", "ê": "e", "ë": "e",
	"í": "i", "ì": "i", "î": "i", "ï": "i", "ó": "o", "ò": "o", "ô": "o", "ö": "o", "õ": "o", "ø": "o",
	"ú": "u", "ù": "u", "û": "u", "ü": "u", "ý": "y", "ñ": "n", "ç": "c",
}

## Where a keeper stands in a room whose layout sets no spot for them: in front of what the room is about -- the
## counter, the altar, the shelf -- when that is in view, and otherwise at the far side of the room straight ahead
## along `facing`, the way the view looks; pulled nearer and along it until clear and in view. `seen(point, at_anchor)`
## says what is in view (RoomOccupantsFloor.keeper_seen(): the map camera's picture clear of the HUD, wider at the
## room's own pieces; the eyes'), by default in_view() (FIX.347: the innkeeper of the Crown of Arnor Inn stood ahead of a
## player facing the map camera, under the hotbar). `anchors` are the room's pieces the role belongs at, best first, each
## {"at": Vector3, "front": Vector3 (the way it faces into the room), "reach": float (how far in front of its middle a
## person stands)}. `lateral` moves the far-side spot to one side, so that two keepers do not stand on one point.
## `taken` is what already stands on the floor, each Vector3(x, z, radius) in the world as PropSlots.occupied gives it;
## `stands(point) -> bool`, where given, the room's floor rule (FigureFloor.allows(): off the ways in and the wells, FIX.364).
static func keeper_spot(viewer: Vector3, facing: Vector3, floor_rect: Rect2, anchors: Array = [], lateral: float = 0.0,
		taken: Array[Vector3] = [], seen: Callable = Callable(), stands: Callable = Callable()) -> Vector3:
	var ahead := Vector3(facing.x, 0.0, facing.z)
	ahead = ahead.normalized() if ahead.length() > 0.01 else Vector3(0.0, 0.0, -1.0)
	if not seen.is_valid():
		seen = func(point: Vector3, _at_anchor: bool) -> bool: return in_view(viewer, ahead, point)
	for anchor: Variant in anchors:
		if not anchor is Dictionary:
			continue
		var spot: Vector3 = keep_inside(counter_spot(anchor as Dictionary, viewer), floor_rect)
		spot.y = viewer.y
		if seen.call(spot, true) and clear(spot, taken) and (not stands.is_valid() or bool(stands.call(spot))):
			return spot
	var first: Vector3 = far_spot(viewer, ahead, floor_rect, lateral)
	first.y = viewer.y
	# Along the far side, then nearer, nearest the middle first; in view. Where no spot in view stands (the floor rule, `stands`:
	# FigureFloor.allows(), off every doorway and well), the same spots out of view: the floor rule wins over being seen, and the far
	# side as it is stands only where no spot of the floor passes it (FIX.874: the last fallback skipped the rule and could stand him in
	# the room's only doorway, FIX.364's bug again).
	for in_view: bool in [true, false]:
		for pull: float in [0.0, 1.5, 3.0, 4.5, 6.0, 7.5, 9.0]:
			for step: float in [0.0, 1.2, -1.2, 2.4, -2.4, 3.6, -3.6]:
				var spot: Vector3 = keep_inside(far_spot(viewer, ahead, floor_rect, lateral + step) - ahead * pull, floor_rect)
				spot.y = viewer.y
				if (not in_view or seen.call(spot, false)) and clear(spot, taken) and (not stands.is_valid() or bool(stands.call(spot))):
					return spot
	return first

## Where a keeper stands at one of the room's pieces its role belongs at (`anchor`: {at, front, reach}, as
## FigureFloor.anchors() gives them): `reach` before its middle, on the room's side of it, on the floor's plane (`at`'s
## height where no `floor` point is given). The one keeper-at-counter rule (figure.spot, FIX.806): the live keepers
## (keeper_spot()) and the mobs where they in theory belong (RoomMobs.plan()) both stand here.
static func counter_spot(anchor: Dictionary, floor: Vector3 = Vector3.INF) -> Vector3:
	var at: Vector3 = anchor.get("at", Vector3.ZERO)
	var front: Vector3 = anchor.get("front", Vector3.ZERO)
	front.y = 0.0
	var spot: Vector3 = at + (front.normalized() if front.length() > 0.01 else Vector3.ZERO) * float(anchor.get("reach", 1.0))
	if floor != Vector3.INF:
		spot.y = floor.y
	return spot

## How much floor a person standing takes, for keeping a keeper out of the furniture.
const KEEPER_RADIUS: float = 0.45

static func clear(point: Vector3, taken: Array[Vector3]) -> bool:
	for other: Vector3 in taken:
		if Vector2(point.x - other.x, point.z - other.y).length() < KEEPER_RADIUS + other.z:
			return false
	return true

## Whether `point` stands where the player looks: ahead, within KEEPER_VIEW of straight on, and not
## on top of them.
static func in_view(viewer: Vector3, ahead: Vector3, point: Vector3) -> bool:
	var towards := Vector3(point.x - viewer.x, 0.0, point.z - viewer.z)
	if towards.length() < KEEPER_NEAREST:
		return false
	return towards.normalized().dot(ahead) >= cos(deg_to_rad(KEEPER_VIEW))

## The far side of the room straight ahead of the player, `lateral` to their right (negative, left).
static func far_spot(viewer: Vector3, ahead: Vector3, floor_rect: Rect2, lateral: float = 0.0) -> Vector3:
	var reach: float = 6.0
	if floor_rect.has_area():
		var inner: Rect2 = floor_rect.grow(-KEEPER_MARGIN)
		reach = INF
		if ahead.x > 0.001:
			reach = minf(reach, (inner.end.x - viewer.x) / ahead.x)
		elif ahead.x < -0.001:
			reach = minf(reach, (inner.position.x - viewer.x) / ahead.x)
		if ahead.z > 0.001:
			reach = minf(reach, (inner.end.y - viewer.z) / ahead.z)
		elif ahead.z < -0.001:
			reach = minf(reach, (inner.position.y - viewer.z) / ahead.z)
		if reach == INF:
			reach = 6.0
	reach = clampf(reach, KEEPER_NEAREST + 0.5, 12.0)
	var right := Vector3(-ahead.z, 0.0, ahead.x)
	var spot: Vector3 = keep_inside(viewer + ahead * reach + right * lateral, floor_rect)
	spot.y = viewer.y
	return spot

static func keep_inside(point: Vector3, floor_rect: Rect2) -> Vector3:
	if not floor_rect.has_area():
		return point
	var inner: Rect2 = floor_rect.grow(-KEEPER_MARGIN)
	return Vector3(clampf(point.x, inner.position.x, inner.end.x), point.y, clampf(point.z, inner.position.y, inner.end.y))
