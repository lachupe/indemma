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
		if not EXITS.has(direction):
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
	# A room that is its share of a spiral stair (SpiralStair): its ways and spots on its steps.
	SpiralStair.lay_places(catalogue, id, result)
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

## Where a room's ways up and down stand: "up" and "down" -> the way's place, as resolve() lists it, with
## the kind of way (RoomWays.way_of()), its footprint and facing, and `placed_by`, the rule of
## RoomWays.PLACED_BY that put it there. Every way the room's exits flag is placed, and any other of
## `asked`. The first rule that gives a place wins; none of them depends on where a camera is:
##
## - hand: the room's `place` for it in the overlay, which nothing moves;
## - ground: a way to a room beside this one in its frame, not over or under it (GroundWays): from this room's edge
##   point to the other's over the ground between, one piece for the pair (a path, steps, a ladder at a face, a
##   rope from a deck), drawn by the room at its lower end;
## - linked: a way down to the room right under this one, in the same frame, is the way up of that room
##   seen from its top, whose hole it goes down through: in its place (RoomWays.linked()). The room below
##   is placed first, so that a tower's storeys stand on one stair;
## - well: a room's way up and way down stand together as one stairwell (arrange(), RoomWays.well_places()),
##   where neither is placed by hand or on a side: the one placed by the stronger rule stays, a way down
##   linked to the room below above all, and the other joins it;
## - described: the side the way's own sentence names ("a ladder against the east wall"), where the
##   sentence is this room's or the other room stands right over or under it;
## - toward: the side of the room the other room lies on, where it is not right over or under;
## - default: the far corner, north-west for a way down and north-east for a way up.
##
## Where the two can make no well, the one standing on the other steps through RoomWays.STEPS until it is
## clear; of two, the one placed by the weaker rule steps, the way up where they are placed alike, and
## never one placed by hand or linked to the room below.
##
## `cache` keeps what this worked out for each room, the room below of a linked pair included, for a caller
## placing many rooms in one pass: it hands one dictionary to every call of the pass and drops it after, so
## that nothing kept outlives a change to the layout, the overlay or a hand's place, and nothing is shared
## between threads. The places it hands back from it are shared: read them, or duplicate them to change
## them (as resolve() does). Without one, nothing is kept.
##
## `layout` is the layout the rooms stand in, the catalogue's where null. A layout laid out again on a worker thread
## (LayoutPipeline.relayout()) is not the catalogue's until commit(), and MapLayout.prepare_vertical() places the ways
## for it there while the main thread still draws the catalogue's own (package 1.12c): everything read of the rooms'
## places and sides below is read of this one.
static func placed_ways(catalogue: MapCatalogue, overlay: MapOverlay, id: String, asked: Array[String] = [],
		cache: Dictionary = {}, on: MapLayout = null) -> Dictionary:
	var own: Dictionary = placed_own(catalogue, overlay, id, asked, cache, on)
	if own.is_empty():
		return own
	var layout: MapLayout = on if on != null else catalogue.layout
	var key: String = "pair|%d|%d|%d|%s|%s" % [catalogue.get_instance_id(), overlay.get_instance_id() if overlay != null else 0,
		layout.get_instance_id() if layout != null else 0, id, ",".join(PackedStringArray(own.keys()))]
	if cache.has(key):
		return cache[key]
	var result: Dictionary = own.duplicate()
	for direction: String in own:
		var role: String = one_drawer(catalogue, overlay, layout, id, direction, own[direction], cache)
		if role == "arrow":
			var arrow: Dictionary = (own[direction] as Dictionary).duplicate()
			arrow["facing_way"] = "arrow"
			arrow["drawn_here"] = false
			result[direction] = arrow
		elif role == "draws":
			# The pair's one piece reaches the other room's floor where the two stand on one storey (a miniature's rooms side by side,
			# 113182 and 113193 a unit and a half apart), not a whole storey into the air.
			var far: String = RoomWays.far_end(catalogue, id, direction)
			var rise: float = absf(layout.ground.stand_height(far) - layout.ground.stand_height(id))
			if not (own[direction] as Dictionary).has("reach") and rise >= 0.3 and rise < Grid.LEVEL_HEIGHT:
				var reaching: Dictionary = (own[direction] as Dictionary).duplicate()
				reaching["reach"] = snappedf(rise, 0.01)
				result[direction] = reaching
	cache[key] = result
	return result

## One way per pair (worker ways5, review 2026-10-18 E3 and E15): a pair of exits (A up B, B down A) is ONE way, drawn once, whatever
## cells its rooms stand in. 113182 Dry Gulch's climb up and the down of 113193 On a Rocky Shelf beside it each drew their own (a climb,
## and "a blue down slot" in the upper room: "unnecessary: going down is the same ladder, as going up"). Whether the end `direction` of
## room `id`, as placed_own() placed it (`anchor`), draws the pair's piece: "draws", "arrow" (its arrow alone, RoomWays.arrow_only()),
## or "own" where the rule leaves the end as it was:
##   - a way over the ground (GroundWays) already has its one drawer, the pair's lower end;
##   - a sideways climb drawn as a trodden path (PathRules, PathClimbs) is the way, a one-sided exit's too: the ends are their arrows;
##   - a one-sided exit (no exit back) draws its own;
##   - ends on two storeys (a column through a floor, the room right over the other: the way up and the hole it goes up through,
##     linked(); a trapdoor down to a room below drawn aside) and the two ends of a way into another frame (a space's entrance) are never
##     seen together, the window drawing one storey: each end draws its part, through its own floor or ceiling;
##   - otherwise one end draws, the other is its arrow: the end with a hand's place or a hand's model for the way, else the lower
##     (storey, then floor), else the lower id.
static func one_drawer(catalogue: MapCatalogue, overlay: MapOverlay, layout: MapLayout, id: String, direction: String, anchor: Dictionary,
		cache: Dictionary) -> String:
	if anchor.has("ground_way") or RoomWays.arrow_only(anchor) or layout == null:
		return "own"
	# A sideways climb drawn as a trodden path is the way, a one-sided exit's too.
	if layout.paths_drawn:
		var record: PathRecord = layout.path_of(id, direction)
		if record != null and record.steep and record.dir in ["up", "down"] and not record.climb.is_empty():
			return "arrow"
	var far: String = RoomWays.far_end(catalogue, id, direction)
	var back: String = MapPresentation.opposite(direction)
	if far.is_empty() or not catalogue.rooms.has(far) or not id in catalogue.targets(far, back) or not layout.rooms.has(far) \
			or not layout.rooms.has(id) or layout.frame_of(far) != layout.frame_of(id) or layout.storey_of(far) != layout.storey_of(id):
		return "own"
	var theirs: Dictionary = placed_own(catalogue, overlay, far, [back], cache, layout).get(back, {})
	if theirs.is_empty() or theirs.has("ground_way") or RoomWays.arrow_only(theirs):
		return "own"
	var mine: Array = drawer_rank(catalogue, overlay, layout, id, direction, anchor)
	var other: Array = drawer_rank(catalogue, overlay, layout, far, back, theirs)
	for i: int in range(mine.size()):
		if mine[i] != other[i]:
			return "draws" if mine[i] < other[i] else "arrow"
	return "draws"

## How strongly an end of a pair draws it (one_drawer()), lowest first: [not placed or modelled by hand, storey, floor, id].
static func drawer_rank(catalogue: MapCatalogue, overlay: MapOverlay, layout: MapLayout, id: String, direction: String, anchor: Dictionary) -> Array:
	var handed: bool = str(anchor.get("placed_by", "")) in ["hand", "off_deck"]
	if not handed and overlay != null:
		handed = not str((overlay.resolve(catalogue, id).get("way_models", {}) as Dictionary).get(direction, "")).is_empty()
	return [0 if handed else 1, layout.storey_of(id), snappedf(layout.ground.stand_height(id), 0.01), id]

## placed_ways() before one way per pair (one_drawer()): each end placed on its own, as the rules below say.
static func placed_own(catalogue: MapCatalogue, overlay: MapOverlay, id: String, asked: Array[String] = [],
		cache: Dictionary = {}, on: MapLayout = null) -> Dictionary:
	var result: Dictionary = {}
	var exits: Dictionary = catalogue.exits_of(id) if catalogue.rooms.has(id) else {}
	var directions: Array[String] = []
	# The way down first: the way up of a room with both stands with it.
	for direction: String in ["down", "up"]:
		if MapPresentation.visible_exit(exits.get(direction, {})) or direction in asked:
			directions.append(direction)
	if directions.is_empty():
		return result
	var layout: MapLayout = on if on != null else catalogue.layout
	var key: String = "%d|%d|%d|%s|%s" % [catalogue.get_instance_id(), overlay.get_instance_id() if overlay != null else 0,
		layout.get_instance_id() if layout != null else 0, id, ",".join(directions)]
	if cache.has(key):
		return cache[key]
	var depths: Array[float] = RoomWays.wall_depths(catalogue, overlay, id, layout)
	var doorways: Array[bool] = []
	for side: String in Grid.SIDES:
		doorways.append(MapPresentation.visible_exit(exits.get(side, {})))
	var hand: Dictionary = overlay.room_places(catalogue, id) if overlay != null else {}
	var depths_of: Dictionary = {}
	for direction: String in directions:
		var way: Dictionary = RoomWays.way_of(catalogue, overlay, id, direction)
		var kind: String = str(way["kind"])
		var anchor: Dictionary = (EXITS[direction] as Dictionary).duplicate(true)
		var far: String = RoomWays.far_end(catalogue, id, direction)
		var over: bool = stacked(layout, id, far, direction)
		# A way a hand stood a model on (`way_models`: the ruined catacomb over a way down, RoomWaysBuilder.way_head()) is
		# drawn in this room as its model.
		var modelled: bool = overlay != null and catalogue.rooms.has(id) \
			and not str((overlay.resolve(catalogue, id).get("way_models", {}) as Dictionary).get(direction, "")).is_empty()
		# A way over the ground to a room beside (GroundWays, part E of 2026-10-17): its two edge points and the ground's
		# profile between them, one piece for the pair, drawn by the room at its lower end. A hand's place or model for
		# the way keeps it in the room (below).
		# A hand's stair model on the way, named by either room (`way_models`: the marble stair of Moria's east gate on the
		# Threshold's way up), to a room beside: laid over the ground from the lower room's ground to the upper's floor.
		var laid: String = laid_model(catalogue, overlay, id, far, direction)
		if (not hand.has("exit:" + direction) or hand_toward(hand, direction, layout, id, far)) and (not modelled or not laid.is_empty()) \
				and not over and GroundWays.applies(layout, id, far, not laid.is_empty()):
			# A deck and the river under it: a flight the words put beside the bridge stands beside the deck, from the bank at its
			# end, where the river has its way up to the bridge; any other way goes down through the deck (RoomWays.beside_bridge()).
			var deck: String = deck_pair(layout, id, far)
			var bank: int = -1
			if not deck.is_empty():
				var river: String = far if deck == id else id
				if MapPresentation.visible_exit(catalogue.exits_of(river).get("up", {})) \
						and RoomWays.beside_bridge(catalogue, river, deck, kind):
					bank = LayoutLand.bank_side(layout, river)
			var planned: Dictionary = GroundWays.plan(layout, id, far, RoomWays.hand_kind(catalogue, overlay, id, direction), laid, bank,
				pair_words(catalogue, id, direction, far), pair_text(catalogue, id, far), fall_aside(catalogue, overlay, layout, id, far))
			if not planned.is_empty():
				anchor = GroundWays.anchor_for(layout, id, planned)
				if not deck.is_empty():
					anchor["beside_deck"] = bank >= 0
					anchor["beneath"] = bank < 0
					if bank >= 0:
						anchor["border"] = bank
						anchor["way"] = "stairs" if kind == "stairs" else str(anchor["way"])
				anchor["way_origin"] = way["origin"]
				anchor["way_evidence"] = way["evidence"]
				anchor["way_material"] = way["material"]
				anchor["way_door"] = way["door"]
				anchor["way_said"] = way["said"]
				anchor["placed_by"] = "ground"
				# The kind the room's words or a hand give the way, which a kit flight in place of steps follows
				# (GroundWayBuilder.stair_model()).
				anchor["way_kind"] = kind
				result[direction] = anchor
				depths_of[direction] = depths
				continue
		# A bridge's way down to a room of water (8537 A Creaking Bridge to 8552 Mountain River, "You can actually enter the river
		# itself down here"): a ladder off the deck's edge down to what lies under the deck, not a stairwell on the deck.
		if direction == "down" and not hand.has("exit:down") and not modelled:
			var off: Dictionary = off_deck_way(catalogue, layout, id, far, doorways)
			if not off.is_empty():
				anchor.merge(off, true)
				anchor["way_origin"] = way["origin"]
				anchor["way_evidence"] = way["evidence"]
				anchor["way_material"] = "wood"
				anchor["way_door"] = false
				anchor["way_said"] = way["said"]
				anchor["placed_by"] = "off_deck"
				result[direction] = anchor
				depths_of[direction] = depths
				continue
		# A way up to the room right over this one is that room's way down too (linked): it keeps clear of
		# the walls of both.
		var room_depths: Array[float] = depths
		if direction == "up" and over:
			room_depths = depths.duplicate()
			var above: Array[float] = RoomWays.wall_depths(catalogue, overlay, far, layout)
			for side: int in range(4):
				room_depths[side] = maxf(room_depths[side], above[side])
		depths_of[direction] = room_depths
		var placed: Dictionary = {}
		var by: String = ""
		# A way of a cave shell room stands where the bake cut its opening (CaveShellFile.way_spot(), B10c): no search here. Not where a hand placed
		# it or gave it another kind than the bake placed.
		if not hand.has("exit:" + direction) and not modelled:
			placed = CaveShellFile.of(catalogue).way_spot(id, direction)
			if str(placed.get("way", "")) == kind:
				by = "bake"
			else:
				placed = {}
		if placed.is_empty() and direction == "down" and over:
			var partner: Dictionary = placed_own(catalogue, overlay, far, ["up"], cache, layout).get("up", {})
			if not partner.is_empty() and not partner.has("ground_way"):
				placed = RoomWays.linked(partner, kind)
				by = "linked"
		if placed.is_empty():
			var side: int = Grid.SIDES.find(str(way.get("side", "")))
			if side >= 0 and (str(way.get("side_room", "")) == id or over):
				by = "described"
			else:
				side = toward_side(layout, id, far)
				by = "toward" if side >= 0 else "default"
			if side >= 0:
				placed = RoomWays.place_against(kind, direction, side, RoomWays.corner_of(direction, side), doorways[side], room_depths)
			else:
				placed = RoomWays.place_in_slot(kind, direction, "nw" if direction == "down" else "ne", room_depths, doorways)
		# A way up to a room of open land right over this one is that room's way down too (linked): it stands inside the upper room's
		# stand area as a way of its own would (Haudh-en-Morgwaith 12926's stair from the barrow under it stood 1.2 off its edge).
		var held: bool = layout.ground.land_holds(id) or (direction == "up" and over and layout.ground.land_holds(far))
		# A way a hand made (a hand's model on it, a hand's stairwell model at it) keeps the place it was made at (the user, 2026-10-21: "If this
		# was a hand edit - keep hand edit"); an automatic one takes its corner or its stand slot, the shorter walk between the exits (shorter_walk()).
		if by in ["described", "toward", "default"] and held and not (modelled or hand_stairwell(catalogue, layout, id, direction)):
			var stand: Dictionary = inside_stand(layout, catalogue, id if layout.ground.land_holds(id) else far, direction, placed,
				Grid.SIDES.find(str(way.get("side", ""))) if by == "described" else toward_side(layout, id, far) if by == "toward" else -1)
			placed = stand if feature_way(catalogue, id if layout.ground.land_holds(id) else far) \
				else shorter_walk([stand, placed], walk_ends(doorways, result))
			if direction == "down": placed = RoomGround.opening_spot(layout, id, placed)   # the bake's spot, its plate holds the opening (FIX.518, FIX.606)
		anchor.merge(placed, true)
		# A stairwell in the room to a room beside it runs toward that room, its head on the side facing it (FIX.292; the user,
		# 2026-10-25: "I think up exits should always try to lead to the room they are connected to"): turned half round where
		# it ran away (the same floor, its footprint the same rectangle turned).
		if by != "bake" and not over and not modelled and GroundWays.applies(layout, id, far) and not hand.has("exit:" + direction):
			anchor["way"] = kind
			if run_toward(anchor, direction, layout, id, far) < 0.0:
				anchor["facing"] = fposmod(float(anchor.get("facing", EXITS[direction]["facing"])) + 180.0, 360.0)
		anchor["way"] = kind
		anchor["way_origin"] = way["origin"]
		anchor["way_evidence"] = way["evidence"]
		anchor["way_material"] = way["material"]
		anchor["way_door"] = way["door"]
		anchor["way_said"] = way["said"]
		anchor["placed_by"] = by
		if hand.has("exit:" + direction):
			anchor = by_hand("exit:" + direction, anchor, hand["exit:" + direction])
			anchor["placed_by"] = "hand"
		result[direction] = anchor
	if result.has("up") and result.has("down") and not (baked(result["up"]) or baked(result["down"])):   # the bake placed a shell room's ways clear of each other
		# In a room of open land a way stepping clear of the other keeps STAND_EDGE inside the room's rectangle (point 21 of the review of
		# 2026-10-18), not in a far corner of it.
		var keep := Vector2.INF
		if layout != null and layout.ground.land_holds(id):
			keep = Vector2.ONE * (Grid.SIZE * 0.5 - STAND_EDGE)
		arrange(result, depths_of, doorways, keep)
	cache[key] = result
	return result

## Whether `anchor` stands where the bake put it (placed_by "bake", CaveShellFile.way_spot()).
static func baked(anchor: Dictionary) -> bool:
	return str(anchor.get("placed_by", "")) == "bake"

## Whether a hand's place for a way to a room beside is only its point, on the side facing that room (a hand that moved the way
## toward the room it leads to: 5706 Forest under the Ridge's way up, moved to the south-west "so that it is closer to the actual
## room it leads to", the user 2026-10-07, before ways over the ground): the way over the ground (GroundWays) then serves the
## hand's wish, from this room's edge facing the far room to that room's (FIX.292). A hand's facing, model or anything more keeps
## the hand's stairwell.
## Where along the side two rooms share their way up or down stands for a waterfall on that side (GroundWays.plan()'s `fall_aside`):
## either room's `waterfall` naming that side, the way at the side's end away from the fall's middle (its `along`: +1 the east or north
## end, -1 the west or south one; the east or north end where the fall stands in the middle). 0 where no fall names the side. The user
## at 16477 The Dimrill Stair: "way up is some crazy climb up right next to the waterwall on the eastern side of it".
static func fall_aside(catalogue: MapCatalogue, overlay: MapOverlay, layout: MapLayout, id: String, far: String) -> float:
	if overlay == null or layout == null or not layout.rooms.has(far):
		return 0.0
	var rooms: Dictionary = overlay.rooms()
	for pair: Array in [[id, far], [far, id]]:
		var entry: Variant = rooms.get(str(pair[0]), {})
		var fall: Variant = (entry as Dictionary).get("waterfall") if entry is Dictionary else null
		if not fall is Dictionary or str((fall as Dictionary).get("side", "")) != Grid.SIDES[GroundWays.side_toward(layout, str(pair[0]), str(pair[1]))]:
			continue
		var along: float = float((fall as Dictionary).get("along", 0.0))
		return -1.0 if along > 0.0 else 1.0
	return 0.0

static func hand_toward(hand: Dictionary, direction: String, layout: MapLayout, id: String, far: String) -> bool:
	var place: Variant = hand.get("exit:" + direction)
	if not place is Dictionary or layout == null or far.is_empty() or not layout.rooms.has(far):
		return false
	for key: Variant in (place as Dictionary):
		if not str(key) in ["at", "by_hand"]:
			return false
	var at: Array = (place as Dictionary).get("at", [])
	if at.size() < 2:
		return false
	var side: int = GroundWays.side_toward(layout, id, far)
	var offset: Vector3i = Grid.OFFSETS[side]
	return float(at[0]) * offset.x + float(at[1]) * offset.y > 0.0

## How far a stairwell's run (its foot to its head, RoomWays.mouth() to the far end of its footprint) goes toward the room it
## leads to: positive toward it, negative away (the dot of the run with the line between the two rooms' middles, in cells).
static func run_toward(anchor: Dictionary, direction: String, layout: MapLayout, id: String, far: String) -> float:
	var size: Vector2 = RoomWays.size_of(anchor)
	var foot: Vector3 = RoomWays.in_room(direction, anchor, RoomWays.mouth(anchor))
	var head: Vector3 = RoomWays.in_room(direction, anchor, Vector3(0.0, 0.0, size.y * 0.5))
	var toward: Vector2 = layout.rect_of(far).get_center() - layout.rect_of(id).get_center()
	return Vector2(head.x - foot.x, -(head.z - foot.z)).dot(toward)

## How far from the middle an up/down way of open ground leans toward the side of the room it leads to, and how far at most
## one stands off the middle otherwise (inside_stand()).
const STAND_LEAN: float = 4.0
const STAND_NEAR: float = 2.0
## How far inside its room's rectangle a way's middle stands at least (inside_stand()).
const STAND_EDGE: float = 2.5
# The words of a room's name that make its way down the room's own feature, at its very middle.
# (the list: data/vocab/room_words.json, "room_layout.FEATURE_WORDS")

## An up or down way of a room the land holds placed inside the room's stand area, not at its edge (review 2026-10-18 point 21, 480
## Small Sinkhole: "The exits down are often at the very edge of the room. It is hard to tell which room the exit belongs to."):
## leaning STAND_LEAN toward `side`, the side of the room it leads to, where there is one; within STAND_NEAR of the middle
## otherwise (the room over or under it, another frame's); at the middle where the room's name makes the way down its feature (a
## sinkhole, a well, a hole, a pit). A room with walls -- a building, a cave -- keeps its way against them, as it was.
## `id` is the room of open land the way stands in (the upper room of a column whose foot stands in a room under it, placed_own()).
static func inside_stand(layout: MapLayout, catalogue: MapCatalogue, id: String, direction: String, placed: Dictionary, side: int) -> Dictionary:
	if placed.is_empty() or not placed.has("at") or not layout.ground.land_holds(id):
		return placed
	var result: Dictionary = placed.duplicate()
	var at: Array = placed["at"]
	var spot := Vector2(float(at[0]), float(at[1]))
	if feature_way(catalogue, id):
		spot = Vector2.ZERO
	elif side >= 0 and side < 4:
		spot = RoomWays.NORMALS[side] * STAND_LEAN
	elif spot.length() > STAND_NEAR:
		spot = spot.normalized() * STAND_NEAR
	# Never at the edge: STAND_EDGE inside the room at least. A way's place is in the room's own frame, Grid.SIZE across whatever its
	# rectangle (RectIndex.room_transform() draws that frame over it).
	var keep: float = Grid.SIZE * 0.5 - STAND_EDGE
	spot = Vector2(clampf(spot.x, -keep, keep), clampf(spot.y, -keep, keep))
	result["at"] = [snappedf(spot.x, 0.01), snappedf(spot.y, 0.01)]
	return result

## Whether the name of room `id` makes its way the room's own feature (FEATURE_WORDS: a sinkhole, a well, a pit), at its middle.
static func feature_way(catalogue: MapCatalogue, id: String) -> bool:
	return catalogue.rooms.has(id) and WordLists.rx("room_layout.FEATURE_WORDS").search(str(catalogue.rooms[id].get("name", "")).to_lower()) != null

## Whether the way `direction` of `id` leads into a space whose stairwell is a hand's model standing at this room (a space's
## `stairwell_model` anchored here: the catacomb at 4574): a hand made the way there.
static func hand_stairwell(catalogue: MapCatalogue, layout: MapLayout, id: String, direction: String) -> bool:
	if layout == null or not catalogue.rooms.has(id):
		return false
	for target: Variant in (catalogue.exits_of(id).get(direction, {}) as Dictionary).get("outgoing", []):
		var space: StringName = layout.space_of(str(target))
		var front: Dictionary = layout.front_way(space)
		if not str(layout.space(space).get("stairwell_model", "")).is_empty() and str(front.get("room", "")) == id \
				and str(front.get("dir", "")) == direction:
			return true
	return false

## The points of a room's other exits a way's walk is measured to (shorter_walk()), in the room's frame: the middle of each side
## with a doorway, and the other way up or down already placed in `placed` (the way down is placed first).
static func walk_ends(doorways: Array[bool], placed: Dictionary) -> Array[Vector2]:
	var ends: Array[Vector2] = []
	for side: int in range(mini(doorways.size(), 4)):
		if doorways[side]:
			ends.append(RoomWays.NORMALS[side] * Grid.SIZE * 0.5)
	for other: Variant in placed.values():
		var at: Array = (other as Dictionary).get("at", [])
		if at.size() >= 2:
			ends.append(Vector2(float(at[0]), float(at[1])))
	return ends

## Of the places an automatic way may take (`slots`: its stand slot first, inside_stand(), then its corner against the room's
## side), the one with the shorter walk between the room's exits: the sum of the distances from the way to each of `ends`
## (walk_ends()). The user, 2026-10-21, of a96b9a171 moving the ways of Rocky Plains 5640 and others from their corner to the
## middle, where the ruin over them no longer had room: "If this was automatic, use the one with shorter distanced between
## exits". The first on a tie, and where the room has no other exit.
static func shorter_walk(slots: Array[Dictionary], ends: Array[Vector2]) -> Dictionary:
	var best: Dictionary = slots[0]
	var best_walk: float = INF
	for slot: Dictionary in slots:
		var at: Array = slot.get("at", [])
		if at.size() < 2:
			continue
		var spot := Vector2(float(at[0]), float(at[1]))
		var walk: float = 0.0
		for end: Vector2 in ends:
			walk += spot.distance_to(end)
		if walk < best_walk - 0.01:
			best = slot
			best_walk = walk
	return best

## What the words of a pair say of its way (GroundWays.plan()'s `words`): the sentence each end's way was read from (RoomWays.derive()),
## the lower id's first, so that both ends plan the same way.
static func pair_words(catalogue: MapCatalogue, id: String, direction: String, far: String) -> String:
	var ends: Array = [[id, direction], [far, MapPresentation.opposite(direction)]]
	if far < id:
		ends.reverse()
	var said: PackedStringArray = []
	for end: Array in ends:
		var room: String = str(end[0])
		if not catalogue.rooms.has(room):
			continue
		var way: Dictionary = RoomWays.derived_way(catalogue, room, str(end[1]))
		if str(way.get("origin", "")) == "words":
			said.append(str(way.get("sentence", "")))
	return " ".join(said)

## Both rooms' names and descriptions, the lower id's first (GroundWays.look_of(): the way's look by the pair's whole text, FEAT.103).
static func pair_text(catalogue: MapCatalogue, id: String, far: String) -> String:
	var said: PackedStringArray = []
	for room: String in ([id, far] if id < far else [far, id]):
		if catalogue.rooms.has(room):
			said.append(str((catalogue.rooms[room] as Dictionary).get("name", "")))
			said.append(catalogue.field(room, "description", ""))
	return " ".join(said)

## The deck of a pair that is a bridge and the river run under it (LayoutLand.under_bridge()), or "".
static func deck_pair(layout: MapLayout, id: String, far: String) -> String:
	if far.is_empty():
		return ""
	if LayoutLand.under_bridge(layout, far) == id:
		return id
	if LayoutLand.under_bridge(layout, id) == far:
		return far
	return ""

## The stair model a hand named for the way `direction` of `id` to `far` (the overlay's `way_models`, on this room for the way,
## or on the far room for its way back), "" for none or for "built". Only a model whose name says a stair or steps is laid
## over the ground; a ruin standing over a way down (the catacomb, RoomWaysBuilder.way_head()) stays the room's.
static func laid_model(catalogue: MapCatalogue, overlay: MapOverlay, id: String, far: String, direction: String) -> String:
	if overlay == null or far.is_empty() or not catalogue.rooms.has(id):
		return ""
	var piece: String = str((overlay.resolve(catalogue, id).get("way_models", {}) as Dictionary).get(direction, ""))
	if piece.is_empty() and catalogue.rooms.has(far):
		piece = str((overlay.resolve(catalogue, far).get("way_models", {}) as Dictionary).get(MapPresentation.opposite(direction), ""))
	return piece if piece.contains("stair") or piece.contains("steps") else ""

## The climb between a deck and a room beside it in the other direction's terms: how far the deck stands over the lower floor, positive,
## for a way down from the deck or a way up to it; NAN where neither room is a deck or the way goes the wrong way round.
static func deck_drop(layout: MapLayout, id: String, far: String, direction: String) -> float:
	var ground: GroundHeight = layout.ground
	if not (ground.is_fixed(id) or ground.is_fixed(far)):
		return NAN
	var mine: float = ground.baked_floor(id)
	var theirs: float = ground.baked_floor(far)
	if is_nan(mine) or is_nan(theirs):
		return NAN
	var drop: float = (mine - theirs) if direction == "down" else (theirs - mine)
	return drop if drop > 0.0 else NAN

## The way up and the way down of one room, as placed_ways() has placed each, made one stairwell: the one
## placed by the stronger rule stays where it is and the other joins it (RoomWays.well_places()), the way up
## where they are placed alike. A way placed by hand or on a side (border) never moves, nor a way down linked
## to the room below, which is that room's way up; so a building's storeys chain up one shaft, each way up
## joining the way down its room shares with the room below. Where both are pinned, or no place of the well
## keeps inside the room, off where people stand and out of the other's approach, the one placed by the
## weaker rule steps clear of the other instead, as it always did.
##
## `keep`: how far from the room's middle, east and north, a way that steps clear may stand at most (a room of open land), INF for as
## far as the walls let it.
static func arrange(ways: Dictionary, depths_of: Dictionary, doorways: Array[bool], keep: Vector2 = Vector2.INF) -> void:
	var up: Dictionary = ways["up"]
	var down: Dictionary = ways["down"]
	# A way drawn as its arrow alone takes no floor, and a way over the ground stands at its edge point: nothing to join.
	if RoomWays.arrow_only(up) or RoomWays.arrow_only(down) or up.has("ground_way") or down.has("ground_way"):
		return
	var joining: String = well_joiner(up, down)
	if not joining.is_empty():
		var moving: Dictionary = ways[joining]
		var staying: String = "down" if joining == "up" else "up"
		var anchor: Dictionary = ways[staying]
		for candidate: Dictionary in RoomWays.well_places(str(moving["way"]), joining, RoomWays.size_of(moving), anchor):
			var placed: Dictionary = moving.duplicate()
			placed.merge(candidate, true)
			if str(candidate["joined"]) != "post" and not well_clear(joining, placed, staying, anchor, depths_of[joining], doorways):
				continue
			moving.merge(placed, true)
			moving["placed_by"] = "well"
			moving["well"] = true
			anchor["well"] = true
			return
	if not stairwell_rect("up", up).grow(RoomWays.WAY_CLEARANCE).intersects(stairwell_rect("down", down)):
		return
	var rank_up: int = RoomWays.PLACED_BY.find(str(up["placed_by"]))
	var rank_down: int = RoomWays.PLACED_BY.find(str(down["placed_by"]))
	var direction: String = "up" if rank_up >= rank_down else "down"
	var moving: Dictionary = ways[direction]
	var other: Dictionary = ways["down" if direction == "up" else "up"]
	# A hand's place never moves, nor the way down that is the room below's way up: the two rooms' one
	# stair is worth more than the clearance.
	if moving["placed_by"] in ["hand", "linked"]:
		return
	var other_rect: Rect2 = stairwell_rect("down" if direction == "up" else "up", other).grow(RoomWays.WAY_CLEARANCE)
	var depths: Array[float] = depths_of[direction]
	for slot: String in RoomWays.STEPS:
		if slot == RoomWays.STEPS_SOUTH:
			# No north place is clear (a ledge along the whole north face takes both corners): before the south side,
			# where the camera looking north loses a way behind the wall, down the west or the east wall just clear of
			# the other way, still in the north half.
			for corner: String in RoomWays.STEPS_SLID:
				var slid: Dictionary = slid_south(direction, moving, corner, other_rect, depths, doorways)
				if slid.is_empty() or in_approach("down" if direction == "up" else "up", other, stairwell_rect(direction, slid)):
					continue
				moving.merge(slid, true)
				moving["stepped"] = corner + " slid"
				return
		var candidate: Dictionary = moving.duplicate()
		candidate.merge(RoomWays.place_in_slot(str(moving["way"]), direction, slot, depths, doorways), true)
		if keep.is_finite():
			var at: Array = candidate["at"]
			candidate["at"] = [clampf(float(at[0]), -keep.x, keep.x), clampf(float(at[1]), -keep.y, keep.y)]
		var rect: Rect2 = stairwell_rect(direction, candidate)
		if rect.intersects(other_rect) or not RoomWays.fits(rect, depths):
			continue
		moving.merge(candidate, true)
		moving["stepped"] = slot
		return

## A way's place in a north corner (`corner`, a slot of RoomWays.SLOTS) moved south along that corner's side wall until
## it is clear of `other_rect`, the room's other way with its clearance: `moving` with the new place, or {} where the
## corner is clear already (arrange() has tried it), a doorway goes through that side, the place would not keep inside
## the room and off where people stand (RoomWays.fits()), or its middle would pass the room's middle into the south half.
static func slid_south(direction: String, moving: Dictionary, corner: String, other_rect: Rect2, depths: Array[float],
		doorways: Array[bool]) -> Dictionary:
	if doorways[int((RoomWays.SLOTS[corner] as Array)[0])]:
		return {}
	var result: Dictionary = moving.duplicate()
	result.merge(RoomWays.place_in_slot(str(moving["way"]), direction, corner, depths, doorways), true)
	var rect: Rect2 = stairwell_rect(direction, result)
	if not rect.intersects(other_rect):
		return {}
	# A plan point's north is the rect's negative y (point()): south is less of `at`'s second number.
	var shift: float = ceilf((other_rect.end.y - rect.position.y) * 100.0) / 100.0 + 0.01
	result["at"] = [float(result["at"][0]), snappedf(float(result["at"][1]) - shift, 0.01)]
	rect = stairwell_rect(direction, result)
	if rect.intersects(other_rect) or rect.get_center().y > 0.0 or not RoomWays.fits(rect, depths):
		return {}
	return result

## Which of a room's two ways joins the other's well: "up" or "down", or "" where neither may move. The one
## placed by the weaker rule of RoomWays.PLACED_BY, the way up where they are alike; never one placed by
## hand or on a side, nor a way down linked to the room below; and none beside a way down under a bridge's
## deck, which goes down beyond the room's floor.
static func well_joiner(up: Dictionary, down: Dictionary) -> String:
	if bool(down.get("beneath", false)) or bool(up.get("beneath", false)):
		return ""
	var up_free: bool = not str(up["placed_by"]) in ["hand", "ground"]
	var down_free: bool = not str(down["placed_by"]) in ["hand", "ground", "linked"]
	if up_free and (not down_free or RoomWays.PLACED_BY.find(str(up["placed_by"])) >= RoomWays.PLACED_BY.find(str(down["placed_by"]))):
		return "up"
	if down_free:
		return "down"
	return ""

## Where a way that would join its room's other way in one well may stand: inside the walls and off where
## people stand (RoomWays.fits()), clear of the kit walls' spurs (RoomWays.seams()), of the other way and of
## the doorways' approaches, and neither in the way of whoever steps off the other towards the middle of the
## room.
static func well_clear(direction: String, placed: Dictionary, other_direction: String, other: Dictionary, depths: Array[float],
		doorways: Array[bool]) -> bool:
	var rect: Rect2 = stairwell_rect(direction, placed)
	var other_rect: Rect2 = stairwell_rect(other_direction, other)
	if rect.grow(RoomWays.WELL_GAP / 2.0).intersects(other_rect) or not RoomWays.fits(rect, depths):
		return false
	for seam: Rect2 in RoomWays.seams(depths):
		if rect.intersects(seam):
			return false
	var half: float = Grid.SIZE / 2.0
	for side: int in range(4):
		if not doorways[side]:
			continue
		# The lane from the doorway into the room, from the side to WELL_LANE inside its wall, as wide as the
		# side's middle is kept clear.
		var normal: Vector2 = RoomWays.NORMALS[side]
		var deep: float = (depths[side] + WELL_LANE) / 2.0
		var across: float = deep if normal.x != 0.0 else RoomWays.SIDE_CLEAR
		var along: float = deep if normal.y != 0.0 else RoomWays.SIDE_CLEAR
		var lane := Rect2(Vector2(normal.x, -normal.y) * (half - deep), Vector2.ZERO).grow_individual(across, along, across, along)
		if rect.intersects(lane):
			return false
	return not in_approach(direction, placed, other_rect) and not in_approach(other_direction, other, rect)

## How far into the room a doorway's lane reaches from the side, which a way joining a well keeps out of.
const WELL_LANE: float = 3.0
## How far from a way's mouth towards the middle of the room whoever steps off it walks clear of the other
## way: as far as the stairs smoke test looks for where people stand.
const WELL_APPROACH: float = 3.5

## Whether `rect` stands in the path from a way's mouth towards the middle of the room, as far as
## WELL_APPROACH, where whoever comes off the way walks: on the line itself, or where one stands at its end
## (a person's floor there, as the stairs smoke test measures it). A path grazing a corner of the other
## way's first steps is allowed.
static func in_approach(direction: String, anchor: Dictionary, rect: Rect2) -> bool:
	var mouth: Vector3 = RoomWays.in_room(direction, anchor, RoomWays.mouth(anchor))
	var from := Vector2(mouth.x, mouth.z)
	var inward: Vector2 = -from
	var reach: float = minf(WELL_APPROACH, inward.length())
	var towards: Vector2 = inward.normalized() if inward.length() > 0.01 else Vector2.ZERO
	for i: int in range(0, 21):
		if rect.has_point(from + towards * reach * i / 20.0):
			return true
	var person := Vector2(RoomWays.PERSON, RoomWays.PERSON)
	return Rect2(from + towards * reach - person, person * 2.0).grow(0.02).intersects(rect)

## Whether `far`, where a way `direction` out of `id` leads, stands right over (up) or under (down) it,
## in the same frame: the two ends of one stair, ladder or hole.
static func stacked(layout: MapLayout, id: String, far: String, direction: String) -> bool:
	if layout == null or far.is_empty() or far == id or layout.frame_of(far) != layout.frame_of(id):
		return false
	var offset: Vector3i = layout.cell_of(far) - layout.cell_of(id)
	return offset.x == 0 and offset.y == 0 and offset.z == (1 if direction == "up" else -1)

## The side of `id` that faces `far` in the same frame -- west, north, east, south as Grid.SIDES
## -- where it lies beside it, one side more than the other and no more than MapElevation.NEAR cells
## off, and not right over or under it; -1 otherwise.
## The way down off a bridge's deck to the room of water `far` under it (placed_ways()): a ladder hung from the deck's edge, on
## a side across the deck's run (the one towards `far` where that is across it), its top at the edge in the middle of the
## side and its foot on the land or the water under the deck there (`reach`). `off_deck` marks it: no stairwell is cut in
## the deck or sunk into the land under it (RoomWaysBuilder.sunk(), RoomExits.stair_hole()), the deck's rail is open over
## it (PropSlots.deck_openings()), and the space it leads into draws no stair head or shaft rim on the deck
## (LocalSpaceRoot.configure()). {} for any other room or way.
static func off_deck_way(catalogue: MapCatalogue, layout: MapLayout, id: String, far: String, doorways: Array[bool]) -> Dictionary:
	if layout == null or far.is_empty() or not layout.land.bridges.has(id) or not layout.rooms.has(far) or not layout.water(far) \
			or layout.water(id):
		return {}
	# The deck runs between its ways along the ground: across it are the two sides square to that run.
	var west_east: int = int(doorways[0]) + int(doorways[2])
	var north_south: int = int(doorways[1]) + int(doorways[3])
	var across: Array[int] = [1, 3]
	if west_east < north_south:
		across = [0, 2]
	var side: int = toward_side(layout, id, far)
	if not side in across:
		side = across[0] if not doorways[across[0]] or doorways[across[1]] else across[1]
	var size: Vector2 = RoomWays.SIZES["ladder"]
	var edge: float = RoomWays.DECK_WIDTH / 2.0
	var at: Vector2 = RoomWays.NORMALS[side] * (edge - size.y / 2.0)
	# What the ladder's foot comes down to: the land under the deck there, or the water's surface over it.
	var drop: float = Grid.LEVEL_HEIGHT
	var ground: GroundHeight = layout.ground
	if ground != null and ground.has_land() and layout.frame_of(id) == MapLayout.WORLD:
		var middle: Vector2 = layout.rect_of(id).get_center() * Grid.SIZE
		var foot: Vector2 = Vector2(middle.x, -middle.y) + Vector2(at.x, -at.y) + Vector2(RoomWays.NORMALS[side].x, -RoomWays.NORMALS[side].y) * 0.4
		var below: float = ground.at(foot.x, foot.y)
		var level: float = ground.reach_level(far)
		if not is_nan(level):
			below = maxf(below, level)
		var deck: float = ground.room_floor(id)
		if not is_nan(below) and deck - below > 0.3:
			drop = deck - below
	return {"at": [snappedf(at.x, 0.01), snappedf(at.y, 0.01)], "size": [snappedf(size.x, 0.01), snappedf(size.y, 0.01)],
		"facing": RoomWays.facing_to("down", side), "way": "ladder", "reach": snappedf(drop, 0.01), "off_deck": true}

static func toward_side(layout: MapLayout, id: String, far: String) -> int:
	if layout == null or far.is_empty() or far == id or layout.frame_of(far) != layout.frame_of(id):
		return -1
	var offset: Vector3i = layout.cell_of(far) - layout.cell_of(id)
	var across: int = absi(offset.x)
	var along: int = absi(offset.y)
	if across == along or maxi(across, along) > 3:
		return -1
	if across > along:
		return 2 if offset.x > 0 else 0
	return 1 if offset.y > 0 else 3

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
## `taken` is what already stands on the floor, each Vector3(x, z, radius) in the world as PropSlots.occupied gives it.
static func keeper_spot(viewer: Vector3, facing: Vector3, floor_rect: Rect2, anchors: Array = [], lateral: float = 0.0,
		taken: Array[Vector3] = [], seen: Callable = Callable()) -> Vector3:
	var ahead := Vector3(facing.x, 0.0, facing.z)
	ahead = ahead.normalized() if ahead.length() > 0.01 else Vector3(0.0, 0.0, -1.0)
	if not seen.is_valid():
		seen = func(point: Vector3, _at_anchor: bool) -> bool: return in_view(viewer, ahead, point)
	for anchor: Variant in anchors:
		if not anchor is Dictionary:
			continue
		var at: Vector3 = (anchor as Dictionary).get("at", viewer)
		var front: Vector3 = (anchor as Dictionary).get("front", Vector3.ZERO)
		front.y = 0.0
		var spot: Vector3 = at + (front.normalized() if front.length() > 0.01 else Vector3.ZERO) * float((anchor as Dictionary).get("reach", 1.0))
		spot = keep_inside(spot, floor_rect)
		spot.y = viewer.y
		if seen.call(spot, true) and clear(spot, taken):
			return spot
	var first: Vector3 = far_spot(viewer, ahead, floor_rect, lateral)
	# Along the far side, then nearer, nearest the middle first; in view, or the far side as it is.
	for pull: float in [0.0, 1.5, 3.0, 4.5, 6.0, 7.5, 9.0]:
		for step: float in [0.0, 1.2, -1.2, 2.4, -2.4, 3.6, -3.6]:
			var spot: Vector3 = keep_inside(far_spot(viewer, ahead, floor_rect, lateral + step) - ahead * pull, floor_rect)
			spot.y = viewer.y
			if seen.call(spot, false) and clear(spot, taken):
				return spot
	return first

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
