class_name WayRules
extends RefCounted

# The rules that stand a room's ways up and down (FIX.795 step 1): run ONCE, in the bake (bake/steps/bake_ways.gd), whose records
# (data/world/ways.json.gz) the game and the bake's Python stages read (WayRecords, bake/way_records.py). Nothing under src/runtime calls
# them (tests/test_way_records_contract.py); RoomLayout.placed_ways() hands them out only where a bake step laid the map out in the rules'
# mode (WayRecords.use_rules()). Moved here whole from RoomLayout; the bake's cave shell and plate stages adjust their spots after them
# (bake/way_records.py) where the game read those stages' own records before.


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
	# A room that is its share of a spiral stair: its ways on its steps (SpiralStair.lay_ways()).
	SpiralStair.lay_ways(catalogue, id, result)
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
	if far.is_empty() or not catalogue.rooms.has(far) or not id in ExitRule.of_room(catalogue.rooms, far, back) or not layout.rooms.has(far) \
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
	var handed: bool = str(anchor.get("placed_by", "")) == "hand"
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
		var far: String = RoomWays.far_end(catalogue, id, direction)
		way = aloft_climb(catalogue, overlay, layout, id, direction, far, way)
		var kind: String = str(way["kind"])
		var anchor: Dictionary = (RoomLayout.EXITS[direction] as Dictionary).duplicate(true)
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
		# A deck and the river under it (FEAT.272 S4, RoomWays.deck_mode()): a ladder beside the deck at its end on the bank by default, a
		# flight down on the bank for named stairs, down through the deck only where the words name a hatch or a hole. A hand's bare point
		# for the way on a deck chooses the deck's end and edge (deck_choice()); it does not keep the way on the deck.
		var deck: String = "" if over else deck_pair(layout, id, far)
		var point: Vector2 = bare_point(hand, direction)
		if (not hand.has("exit:" + direction) or hand_toward(hand, direction, layout, id, far) or (not deck.is_empty() and point.is_finite())) \
				and (not modelled or not laid.is_empty()) and not over and GroundWays.applies(layout, id, far, not laid.is_empty()):
			var bank: int = -1
			var how: String = ""
			var aside: float = 0.0
			if not deck.is_empty():
				var river: String = far if deck == id else id
				how = RoomWays.deck_mode(catalogue, overlay, river, deck)
				if how != "through":
					bank = LayoutLand.bank_side(layout, river)
					if point.is_finite():
						var chosen: Vector2i = deck_choice(bank, point)
						bank = chosen.x
						aside = float(chosen.y)
			var planned: Dictionary = GroundWays.plan(layout, id, far, RoomWays.hand_kind(catalogue, overlay, id, direction), laid, bank,
				pair_words(catalogue, id, direction, far), pair_text(catalogue, id, far), fall_aside(catalogue, overlay, layout, id, far), how, aside)
			# FIX.795 step 3: two rooms of a cave shell side by side on two storeys: the branch "side passage" (side_passage()).
			var passing: bool = not planned.is_empty() and side_passage(catalogue, layout, id, far)
			var landing: float = NAN
			if passing:
				# The piece by the kind of the pair's lower id's end, so that both ends plan the one piece.
				var pair_kind: String = kind if id == str(planned["lo"]) \
					else str(aloft_climb(catalogue, overlay, layout, far, MapPresentation.opposite(direction), id,
						RoomWays.way_of(catalogue, overlay, far, MapPresentation.opposite(direction)))["kind"])
				var through: Dictionary = GroundWays.passage(layout, planned, pair_kind, pair_text(catalogue, id, far))
				landing = passage_landing(layout, through)
				passing = not is_nan(landing)
				if passing:
					planned = through
				else:
					# A room under the upper room, beside the lower one: no rock between the storeys is free for a passage, and steps over
					# the ground would lie in rock. The lower room climbs instead, against the side they share (climb_at_side()).
					var climbing: Dictionary = climb_at_side(catalogue, overlay, layout, id, direction, far, planned, way, doorways)
					if not climbing.is_empty():
						result[direction] = climbing
						depths_of[direction] = depths
						continue
			if not planned.is_empty():
				anchor = GroundWays.anchor_for(layout, id, planned)
				if passing:
					anchor["branch"] = "side passage"
					var upper: bool = layout.ground.stand_height(id) > layout.ground.stand_height(far)
					# The stretch this room's storey opens: the whole way in the lower room's, from the landing on in the upper's.
					anchor["passage"] = GroundWays.passage_ends(layout, id, planned, landing if upper else 0.0)
					# The lower end draws the piece; the upper end draws its landing, the stretch its storey opens (a cave draws one
					# storey at a time, Storeys.shown_storeys(), so the lower room's piece is never seen from the upper room), where
					# that stretch is a step long at least.
					if upper and (1.0 - landing) * float(planned["run"]) >= LANDING_LEAST:
						anchor["landing"] = not bool(anchor.get("drawn_here", false))
						anchor["drawn_here"] = true
						anchor["landing_from"] = snappedf(landing, 0.001)
						anchor["facing_way"] = "ground"
					elif upper:
						# Its storey's rock holds a room right by it (over the lower room): nothing of the way shows from here but its
						# arrow, and the shell opens nothing on this storey.
						anchor["drawn_here"] = false
						anchor["facing_way"] = "arrow"
						anchor.erase("passage")
				if not deck.is_empty():
					anchor["beside_deck"] = bank >= 0
					anchor["beneath"] = bank < 0
					if bank >= 0:
						anchor["border"] = bank
						if planned.has("deck_flight") and kind == "stairs":
							anchor["way"] = "stairs"
					if planned.has("deck_ladder"):
						anchor["branch"] = "deck ladder"
					elif how == "ladder":
						# No ladder drops from beside this deck (it lies on its banks): the flight on the bank, nothing climbed.
						anchor["branch"] = "no support"
						anchor["support"] = {"kind": "none"}
				if not anchor.has("support"):
					anchor["support"] = ground_support(layout, id, planned)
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
		var fit_pending: bool = false
		# A way of a cave shell room (B10b/B10c, moved here from bake/cave_shell/rooms.py spot_ways() by FIX.795): its rock's own rule
		# (shell_placed()); the shell stage cuts its opening and seats it there (bake/way_records.py). Not where a hand placed it.
		if not hand.has("exit:" + direction) and not modelled:
			placed = shell_placed(catalogue, overlay, layout, id, direction, far, kind, over, doorways, cache)
			if not placed.is_empty():
				by = "shell"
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
			# A way down on the land's plate stands where its plate holds its opening (fit_on_plate(), below: on its outline as turned).
			# A hand's place for the way wins over the fit (RoomLayout.by_hand(), below): nothing is fitted or shrunk under it.
			fit_pending = direction == "down" and not hand.has("exit:" + direction)
		anchor.merge(placed, true)
		# A stairwell in the room to a room beside it runs toward that room, its head on the side facing it (FIX.292; the user,
		# 2026-10-25: "I think up exits should always try to lead to the room they are connected to"): turned half round where
		# it ran away (the same floor, its footprint the same rectangle turned).
		if by != "shell" and not over and not modelled and GroundWays.applies(layout, id, far) and not hand.has("exit:" + direction):
			anchor["way"] = kind
			if run_toward(anchor, direction, layout, id, far) < 0.0:
				anchor["facing"] = fposmod(float(anchor.get("facing", RoomLayout.EXITS[direction]["facing"])) + 180.0, 360.0)
		# FIX.518, FIX.606: the way down of a room of the land where its plate holds its opening, the outline as it is turned.
		if fit_pending:
			anchor["way"] = kind
			anchor["way_door"] = way["door"]     # a way with a door keeps a leaf in its small kind (small_kind())
			anchor = fit_on_plate(catalogue, overlay, layout, id, anchor)
			kind = str(anchor["way"])     # the small kind, where the plate held only its opening (FIX.795 step 5)
		anchor["way"] = kind
		anchor["way_origin"] = way["origin"]
		anchor["way_evidence"] = way["evidence"]
		anchor["way_material"] = way["material"]
		anchor["way_door"] = way["door"]
		anchor["way_said"] = way["said"]
		anchor["placed_by"] = by
		if hand.has("exit:" + direction):
			anchor = RoomLayout.by_hand("exit:" + direction, anchor, hand["exit:" + direction])
			anchor["placed_by"] = "hand"
		result[direction] = anchor
	# A shell room's ways keep their rock's rule, unless the two stand on each other (100835 Small Cavern's tree up in its slope down): then
	# they are arranged as any room's two ways are.
	var shell_pair: bool = result.has("up") and result.has("down") and (shelled(result["up"]) or shelled(result["down"]))
	if result.has("up") and result.has("down") and (not shell_pair or RoomLayout.stairwell_rect("up", result["up"]).grow(RoomWays.WAY_CLEARANCE)
			.intersects(RoomLayout.stairwell_rect("down", result["down"]))):
		# In a room of open land a way stepping clear of the other keeps STAND_EDGE inside the room's rectangle (point 21 of the review of
		# 2026-10-18), not in a far corner of it.
		var keep := Vector2.INF
		if layout != null and layout.ground.land_holds(id):
			keep = Vector2.ONE * (Grid.SIZE * 0.5 - STAND_EDGE)
		arrange(result, depths_of, doorways, keep)
	# FIX.930: a way's piece keeps off the floor of another room drawn over this room's rectangle.
	if layout != null:
		clear_of_rooms(layout, id, result, depths_of, doorways)
	# FIX.795 step 4: a climbed way stands against something, or stands free.
	if layout != null:
		lean(catalogue, overlay, layout, id, result, depths_of, doorways, cache)
	cache[key] = result
	return result

## Whether the way from `id` to `far` leads into (or out of) a space a hand placed, its two rooms in different frames: its two ends meet
## only where the room's own rules put it, so neither the shell's rule places it (shell_placed()) nor the shell moves its spot (bake_ways.gd
## `keep_spot`; bake/way_records.py shell_spots() `stays`: its arrow alone is seated).
static func into_hand_space(layout: MapLayout, id: String, far: String) -> bool:
	if layout == null or not layout.rooms.has(id) or not layout.rooms.has(far) or layout.frame_of(far) == layout.frame_of(id):
		return false
	return hand_space(layout, id) or hand_space(layout, far)

## Whether room `id` stands in a space a hand placed (its record's origin "hand").
static func hand_space(layout: MapLayout, id: String) -> bool:
	var frame: StringName = layout.frame_of(id)
	return frame != MapLayout.WORLD and str(layout.space(frame).get("origin", "")) == "hand"

## Whether `anchor` was placed by a cave shell room's rule (shell_placed()).
static func shelled(anchor: Dictionary) -> bool:
	return bool(anchor.get("shell_rule", false))

## How far, in cells along either axis, a room beside one of a cave shell's lies for its way to be turned toward it (shell_placed()).
const SHELL_REACH: float = 2.5

## The place of way `direction` of a room of a cave shell (CaveShellFile.owns(): the rooms the shell stage draws): against the side facing
## the room it leads to, else in the far corner (north-west down, north-east up), its depths the rock's (WALL_NATURAL on a closed side,
## WALL_OPEN where an exit along the ground goes through; of both rooms for a way up to the room right over it); turned half round where
## it ran away from a room beside within SHELL_REACH; a way down right over a shell room's way up placed so is that way (RoomWays.linked()),
## and over a room the shell does not draw it is not the shell's to place ({}). The rule the shell stage had in Python (bake/cave_shell/rooms.py
## spot_ways(), bake/vertical_ways.py shell_anchor()), here once. {} for a room the shell does not draw.
static func shell_placed(catalogue: MapCatalogue, overlay: MapOverlay, layout: MapLayout, id: String, direction: String, far: String,
		kind: String, over: bool, doorways: Array[bool], cache: Dictionary) -> Dictionary:
	if not shell_owns(catalogue, id) or layout == null:
		return {}
	# Nor a way into a space a hand placed: the hand stood that space where the room's own rules put the way (its words, its side), so
	# the two ends meet only there (1525 Grave Vault's ladder "up the southern wall" to 1187: the shell's corner stood it in the rock,
	# away from the trapdoor of the room above; FIX.795 round 3).
	if into_hand_space(layout, id, far):
		return {}
	over = over or shell_stacked(layout, id, far, direction)
	if direction == "down" and over:
		if not shell_owns(catalogue, far):
			return {}
		var partner: Dictionary = placed_own(catalogue, overlay, far, ["up"], cache, layout).get("up", {})
		if not partner.is_empty() and shelled(partner):
			var joined: Dictionary = RoomWays.linked(partner, kind)
			joined["shell_linked"] = true
			joined["shell_rule"] = true
			return joined
	var depths: Array[float] = shell_depths(doorways)
	if direction == "up" and over:
		var above: Array[float] = shell_depths(shell_doorways(catalogue, far))
		for side: int in range(4):
			depths[side] = maxf(depths[side], above[side])
	# The two rooms' cells as the shell reads them: each rectangle's middle rounded (a sized room a hand centred between cells too).
	var toward := Vector2i.ZERO
	var beside: bool = not far.is_empty() and layout.rooms.has(far) and layout.frame_of(far) == layout.frame_of(id)
	if beside:
		var a: Vector2 = layout.rect_of(id).get_center()
		var b: Vector2 = layout.rect_of(far).get_center()
		toward = Vector2i(int(floorf(b.x + 0.5)) - int(floorf(a.x + 0.5)), int(floorf(b.y + 0.5)) - int(floorf(a.y + 0.5)))
	var side: int = -1
	if beside and absi(toward.x) != absi(toward.y) and maxi(absi(toward.x), absi(toward.y)) <= 3:
		side = (2 if toward.x > 0 else 0) if absi(toward.x) > absi(toward.y) else (1 if toward.y > 0 else 3)
	var placed: Dictionary = RoomWays.place_against(kind, direction, side, RoomWays.corner_of(direction, side), doorways[side], depths) \
		if side >= 0 else RoomWays.place_in_slot(kind, direction, "nw" if direction == "down" else "ne", depths, doorways)
	# Turned half round where its run (its foot to its head, the way's +z) leads away from a room beside within SHELL_REACH.
	if beside and toward != Vector2i.ZERO and maxi(absi(toward.x), absi(toward.y)) <= SHELL_REACH:
		var turn: float = deg_to_rad(float(RoomLayout.EXITS[direction]["facing"]) - float(placed["facing"]))
		if sin(turn) * toward.x - cos(turn) * toward.y < 0.0:
			placed["facing"] = fposmod(float(placed["facing"]) + 180.0, 360.0)
	placed["shell_rule"] = true      # the shell cuts and seats it (bake/way_records.py shell_spots()), wherever arrange() moves it
	return placed

## The rooms the cave shell draws, as the bake's step names them (bake_ways.gd --shell-rooms: bake/cave_shell/rooms.py shell_members() on
## this bake's edge table); where none were given, those of the bake folder's cave_shell.bin.
static var shell_rooms: Dictionary = {}
static var shell_given: bool = false

static func shell_owns(catalogue: MapCatalogue, id: String) -> bool:
	if shell_given:
		return shell_rooms.has(id)
	var file: CaveShellFile = CaveShellFile.of(catalogue)
	return file != null and file.owns(id)

## Whether the way between `id` and `far` takes the branch "side passage" (FIX.795 step 3): both rooms are the cave shell's
## (shell_owns()), in one frame, on two storeys, side by side (a way over the ground joins them, GroundWays.applies(); not one right over
## the other, shell_stacked()). The rock between their storeys is opened along the way (GroundWays.passage(), bake/cave_shell).
static func side_passage(catalogue: MapCatalogue, layout: MapLayout, id: String, far: String) -> bool:
	if layout == null or far.is_empty() or not layout.rooms.has(id) or not layout.rooms.has(far):
		return false
	if layout.frame_of(id) != layout.frame_of(far) or layout.storey_of(id) == layout.storey_of(far):
		return false
	if shell_stacked(layout, id, far, "up" if layout.storey_of(far) > layout.storey_of(id) else "down"):
		return false
	return shell_owns(catalogue, id) and shell_owns(catalogue, far)

## The shortest stretch of a side passage the upper room draws as its landing (units of run): less, it draws its arrow alone.
const LANDING_LEAST: float = 1.0

## Where a side passage's upper room's landing begins (GroundWays.passage() `way`; FIX.795 step 3): the share of the way from its foot
## at which the upper room's storey opens it (GroundWays.passage_open(); 0 the whole way); NAN where the lower room's storey cannot open
## the whole of it (a room under the upper room, beside the lower: the rock between is not free) or `way` is none: then the pair is no
## side passage.
static func passage_landing(layout: MapLayout, way: Dictionary) -> float:
	if way.is_empty():
		return NAN
	var a: Vector3 = way["a"]
	var b: Vector3 = way["b"]
	var low: String = str(way["lo"]) if a.y <= b.y else str(way["hi"])
	var high: String = str(way["hi"]) if low == str(way["lo"]) else str(way["lo"])
	var foot: Vector3 = a if a.y <= b.y else b
	var head: Vector3 = b if a.y <= b.y else a
	if GroundWays.passage_open(layout, low, high, foot, head) < 1.0:
		return NAN
	return 1.0 - GroundWays.passage_open(layout, high, low, head, foot)

## Whether `far` stands right over (`direction` "up") or under ("down") `id` in a cave, one storey off in one cell, where a hand centred
## one of them between cells (a sized room, 118902 Lofty Cavern under 118904 Long Slope, s1130k): the other is in its cell where its
## rectangle holds that cell's middle. (The shell's own rule, bake/cave_shell/rooms.py stacked_over() before FIX.795; stacked() reads the
## layout's cells alone.)
static func shell_stacked(layout: MapLayout, id: String, far: String, direction: String) -> bool:
	if far.is_empty() or not layout.rooms.has(far) or layout.frame_of(far) != layout.frame_of(id) \
			or layout.storey_of(far) - layout.storey_of(id) != (1 if direction == "up" else -1):
		return false
	var near: Rect2 = layout.rect_of(id)
	var other: Rect2 = layout.rect_of(far)
	var a := Vector2(floorf(near.get_center().x + 0.5), floorf(near.get_center().y + 0.5))
	var b := Vector2(floorf(other.get_center().x + 0.5), floorf(other.get_center().y + 0.5))
	if a == b:
		return true
	if centred(near) and not centred(other):
		return other.position.x <= a.x and a.x <= other.end.x and other.position.y <= a.y and a.y <= other.end.y
	if centred(other) and not centred(near):
		return near.position.x <= b.x and b.x <= near.end.x and near.position.y <= b.y and b.y <= near.end.y
	return false

## Whether a rectangle's middle is a cell's middle (a hand's centre between cells is not).
static func centred(rect: Rect2) -> bool:
	var x: float = fposmod(rect.get_center().x, 1.0)
	var y: float = fposmod(rect.get_center().y, 1.0)
	return minf(x, 1.0 - x) < 1e-4 and minf(y, 1.0 - y) < 1e-4

## A cave shell room's sides' depths: WALL_OPEN where an exit along the ground goes through (`doorways`), the rock's WALL_NATURAL else.
static func shell_depths(doorways: Array[bool]) -> Array[float]:
	var depths: Array[float] = []
	for side: int in range(4):
		depths.append(RoomWays.WALL_OPEN if side < doorways.size() and doorways[side] else RoomWays.WALL_NATURAL)
	return depths

## Per side of room `id`, whether an exit along the ground goes through it.
static func shell_doorways(catalogue: MapCatalogue, id: String) -> Array[bool]:
	var exits: Dictionary = catalogue.exits_of(id) if catalogue.rooms.has(id) else {}
	var doorways: Array[bool] = []
	for side: String in Grid.SIDES:
		doorways.append(MapPresentation.visible_exit(exits.get(side, {})))
	return doorways

## Whether a hand's place for a way to a room beside is only its point, on the side facing that room (a hand that moved the way
## toward the room it leads to: 5706 Forest under the Ridge's way up, moved to the south-west "so that it is closer to the actual
## room it leads to", the user 2026-10-07, before ways over the ground): the way over the ground (GroundWays) then serves the
## hand's wish, from this room's edge facing the far room to that room's (FIX.292). A hand's facing, model or anything more keeps
## the hand's stairwell.
## Where along the side two rooms share their way up or down stands for a waterfall on that side (GroundWays.plan()'s `fall_aside`):
## either room's `waterfall` naming that side, the way at the side's end away from the fall's middle (its `along`: +1 the east or north
## end, -1 the west or south one; the east or north end where the fall stands in the middle). 0 where no fall names the side. The user
## at 16477 The Dimrill Stair: "way up is some crazy climb up right next to the waterwall on the eastern side of it".
static func fall_aside(_catalogue: MapCatalogue, overlay: MapOverlay, layout: MapLayout, id: String, far: String) -> float:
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
static func inside_stand(layout: MapLayout, catalogue: MapCatalogue, id: String, _direction: String, placed: Dictionary, side: int) -> Dictionary:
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

## A hand's place for way `direction` that is its point alone ({"at": [east, north]}, nothing more): the point, else Vector2.INF.
static func bare_point(hand: Dictionary, direction: String) -> Vector2:
	var place: Variant = hand.get("exit:" + direction)
	if not place is Dictionary:
		return Vector2.INF
	for key: Variant in (place as Dictionary):
		if not str(key) in ["at", "by_hand"]:
			return Vector2.INF
	var at: Array = (place as Dictionary).get("at", [])
	return Vector2(float(at[0]), float(at[1])) if at.size() >= 2 else Vector2.INF

## The deck's end and edge a hand's bare point for a bridge's way down chooses (MAPEDIT.1296's 667, its way at [1.5, -4]: the south end,
## the east edge): Vector2i(the bank side toward the point's end of the deck, +1 or -1 the edge on the point's side, GroundWays.deck_ladder()).
static func deck_choice(bank: int, point: Vector2) -> Vector2i:
	var along := Vector2(Grid.OFFSETS[bank].x, Grid.OFFSETS[bank].y)
	var side: int = bank if point.dot(along) >= 0.0 else (bank + 2) % 4
	along = Vector2(Grid.OFFSETS[side].x, Grid.OFFSETS[side].y)
	return Vector2i(side, 1 if point.dot(Vector2(along.y, -along.x)) >= 0.0 else -1)

# --- What a climbed way stands against (FIX.795 step 4) ---------------------------------------------------------------------------------

## The kinds a figure climbs that stand against something (FIX.795 step 4): their record names what (`support`), or the pair takes a kind
## that stands free (`branch` "no support").
const CLIMBS: Array[String] = ["climb", "ladder", "rope", "rope_ladder"]
## The kinds of support, strongest first (lean()): a hand's model or an entrance's (and the far room's frame front), a cliff or wall face of
## the room's sides, a tree, a deck's side; "hand" where a hand's place keeps a way that stands against none of them.
const SUPPORTS: Array[String] = ["model", "face", "tree", "deck", "hand", "hang"]
## The climbed kinds that hang from the opening they come through, a face or none behind them (lean(): support "hang", never a flight that
## stands free). The user, 2026-12-02: "strictly vertical into an opening with a rope"; the ways trial 2026-12-03 drew the rope of 7316
## Inside the Dark Well, which found no face, as a 2.4 x 5 slope in the rope's material.
const HANGING: Array[String] = ["rope", "rope_ladder"]
## How far behind a way's back its support may stand (the contract: "a support within 0.5 behind it").
const SUPPORT_REACH: float = 0.5
## The side kinds that are a face a way leans on (MapPresentation.boundary(): a cliff's rock, a wall's stone).
const FACE_KINDS: Array[String] = ["rock", "stone"]

## What a way over the ground (GroundWays.plan(), `way`) stands against, for room `id`'s end: a ladder up a face of the land ("face", at the
## foot of its first stage, the normal away from the face), a ladder or rope from a deck's edge ("deck", at its head, the normal out of the
## deck's side); {} for a way walked (path, steps, a laid model, a ledge) or its arrow alone. `at` east, north of the room's middle.
static func ground_support(layout: MapLayout, id: String, way: Dictionary) -> Dictionary:
	if way.is_empty():
		return {}
	var middle: Vector2 = layout.rect_of(id).get_center() * Grid.SIZE
	var piece: String = str(way.get("piece", ""))
	if way.has("deck_ladder") or piece == "rope":
		var head: Vector3 = way["a"] if (way["a"] as Vector3).y >= (way["b"] as Vector3).y else way["b"]
		var out: Vector3 = (way["deck_ladder"] as Dictionary)["out"] if way.has("deck_ladder") else Vector3.ZERO
		var found: Dictionary = {"kind": "deck", "at": [snappedf(head.x - middle.x, 0.01), snappedf(-head.z - middle.y, 0.01)],
			"normal": [snappedf(out.x, 0.01), snappedf(-out.z, 0.01)]}
		if way.has("deck_ladder"):
			# The ladder's line in world units (east, north, up: its head at the deck's floor, its foot on the bank or a pier) and the deck
			# room's middle (east, north), for the checks that read it against the drawn land (tests/test_way_supports.py).
			var ladder: Dictionary = way["deck_ladder"]
			var foot: Vector3 = ladder["foot"]
			found["pier"] = bool(ladder["pier"])
			found["line"] = [[snappedf(head.x, 0.01), snappedf(-head.z, 0.01), snappedf(head.y, 0.01)],
				[snappedf(foot.x, 0.01), snappedf(-foot.z, 0.01), snappedf(foot.y, 0.01)]]
			var deck_middle: Vector2 = layout.rect_of(str(ladder["deck"])).get_center() * Grid.SIZE
			found["deck"] = [snappedf(deck_middle.x, 0.01), snappedf(deck_middle.y, 0.01)]
		return found
	if piece == "ladder":
		var stages: Array = way.get("stages", [])
		var a: Vector3 = way["a"]
		var b: Vector3 = way["b"]
		var foot: Vector3 = a if a.y <= b.y else b
		var top: Vector3 = b if foot == a else a
		if not stages.is_empty():
			foot = (stages[0] as Array)[0]
			top = (stages[0] as Array)[1]
		var away := Vector2(foot.x - top.x, -(foot.z - top.z))
		away = away.normalized() if away.length() > 0.01 else Vector2.ZERO
		return {"kind": "face", "at": [snappedf(foot.x - middle.x, 0.01), snappedf(-foot.z - middle.y, 0.01)],
			"normal": [snappedf(away.x, 0.01), snappedf(away.y, 0.01)], "of": "land"}
	return {}

## A way between a room up a tree (RoomFacts.stands_aloft(): not indoors, not a bridge) and the room under it is climbed: a walked kind (a
## slope, a flight) the words gave becomes a ladder, unless a hand chose it (ADR 0228 amended by the user, 2026-12-04, "Yes, ladder or rope":
## 106703 Creaking Boughs, up in the boughs, drew a rock scree slope from the room below's "Along the upward slope", which speaks of that
## room's own ground). `way` is RoomWays.way_of()'s; the kind it said stays in `said`.
static func aloft_climb(catalogue: MapCatalogue, overlay: MapOverlay, layout: MapLayout, id: String, direction: String, far: String,
		way: Dictionary) -> Dictionary:
	if layout == null or str(way.get("origin", "")) == "hand" or str(way["kind"]) in CLIMBS or str(way["kind"]) in ["water", "winding"]:
		return way
	var aloft: String = id if direction == "down" else far
	if aloft.is_empty() or not catalogue.rooms.has(aloft) or not RoomFacts.stands_aloft(catalogue, overlay, aloft, layout):
		return way
	var climbed: Dictionary = way.duplicate()
	climbed["kind"] = "ladder"
	climbed["material"] = RoomWays.material_for("ladder", "", RoomWays.terrains_of(catalogue, id, direction))
	climbed["evidence"] = "%s; climbed, the room up a tree (WayRules.aloft_climb(), ADR 0228)" % str(way.get("evidence", ""))
	return climbed

## The pair of rooms of a cave shell on two storeys side by side whose rock holds no passage (a room under the upper room, beside the lower
## one: 6831/6860's kind of pair, step 3's leftovers): the lower room's way up a ladder (or the climbed kind the words give) against the side
## facing the upper room, through its ceiling (the shell's rule, shell_placed()); the upper room's end its arrow alone (a one-sided exit's
## end draws its own). Branch "climb at side". {} where the shell does not draw room `id`.
static func climb_at_side(catalogue: MapCatalogue, overlay: MapOverlay, layout: MapLayout, id: String, direction: String, far: String,
		planned: Dictionary, way: Dictionary, doorways: Array[bool]) -> Dictionary:
	var kind: String = str(way["kind"]) if str(way["kind"]) in CLIMBS else "ladder"
	# The lower end draws; a one-sided exit (no way back from `far`) draws at its own end, whichever.
	var lower: bool = layout.ground.stand_height(id) <= layout.ground.stand_height(far) \
		or not id in ExitRule.of_room(catalogue.rooms, far, MapPresentation.opposite(direction))
	var placed: Dictionary = shell_placed(catalogue, overlay, layout, id, direction, far, kind, false, doorways, {})
	if placed.is_empty():
		return {}
	var anchor: Dictionary = (RoomLayout.EXITS[direction] as Dictionary).duplicate(true)
	anchor.merge(placed, true)
	anchor["way"] = kind
	anchor["way_origin"] = way["origin"]
	anchor["way_evidence"] = way["evidence"]
	anchor["way_material"] = way["material"]
	anchor["way_door"] = way["door"]
	anchor["way_said"] = way["said"]
	anchor["placed_by"] = "shell"
	anchor["branch"] = "climb at side"
	anchor["reach"] = snappedf(maxf(absf(float(planned.get("rise", Grid.LEVEL_HEIGHT))), 0.3), 0.01)
	if not lower:
		anchor["facing_way"] = "arrow"
		anchor["drawn_here"] = false
	return anchor

## FIX.795 step 4: each climbed way of `result` (CLIMBS; not a way over the ground, whose plan found its face or deck, nor an arrow alone)
## given what it stands against, in this order: a hand's or an entrance's model on the way, or the far room's frame front beside this room
## (a castle's wall: 11426, the climb up to the keep's walk); a cliff or wall face of the room's sides; the tree a room up a tree stands in;
## (a deck: GroundWays.deck_ladder()). A way not against its support is moved there, its back to it, facing away from it; with none in the
## room it takes a kind that stands free (stairs where the way is worked, a slope else: RoomWays.worked()) and `branch` "no support". A
## hand's place keeps its spot ("hand" where nothing stands behind it). `support` {"kind", "at" [east, north] behind the way's back, "normal"
## [east, north] from the support toward the way, "side" the room's side where it is one}.
##
## A way down linked to the room below's way up (one column) and a way joined to its room's other way as one post keep their place and
## take that way's support: the column stands against what it stands against, or stands free with it.
static func lean(catalogue: MapCatalogue, overlay: MapOverlay, layout: MapLayout, id: String, result: Dictionary, depths_of: Dictionary,
		doorways: Array[bool], cache: Dictionary) -> void:
	var order: Array[String] = []
	for direction: String in result.keys():
		if str((result[direction] as Dictionary).get("placed_by", "")) != "well":
			order.append(direction)
	for direction: String in result.keys():
		if not direction in order:
			order.append(direction)
	for direction: String in order:
		var anchor: Dictionary = result[direction]
		if anchor.has("ground_way") or RoomWays.arrow_only(anchor) or anchor.has("support") or not str(anchor.get("way", "")) in CLIMBS:
			continue
		var far: String = RoomWays.far_end(catalogue, id, direction)
		var column: Dictionary = {}
		if direction == "down" and (str(anchor.get("placed_by", "")) == "linked" or bool(anchor.get("shell_linked", false))):
			column = placed_own(catalogue, overlay, far, ["up"], cache, layout).get("up", {})
		elif str(anchor.get("placed_by", "")) == "well" and str(anchor.get("joined", "")) == "post":
			column = result.get("down" if direction == "up" else "up", {})
		if not column.is_empty() and column.has("support"):
			if column.has("climbed"):
				# The column stands free (stand_free()): so does this end of it, the same flight seen from its other end.
				var free: Dictionary = anchor.duplicate()
				free.merge(RoomWays.linked(column, str(column["way"])) if direction == "down" and far != id else {}, true)
				free["climbed"] = str(anchor["way"])
				free["way"] = str(column["way"])
				free["way_material"] = str(column.get("way_material", free.get("way_material", "")))
				free["size"] = column.get("size", free.get("size"))
				free["branch"] = "no support"
				free["support"] = {"kind": "none"}
				result[direction] = free
			else:
				var shared: Dictionary = (column["support"] as Dictionary).duplicate()
				shared["column"] = true
				anchor["support"] = shared
				if str(anchor.get("placed_by", "")) == "well":
					# A post goes on from the other way where that one now stands (it may have moved to its support).
					for candidate: Dictionary in RoomWays.well_places(str(anchor["way"]), direction, RoomWays.size_of(anchor), column):
						if str(candidate["joined"]) == "post":
							anchor.merge(candidate, true)
							break
			continue
		if not column.is_empty() and direction == "down" and not str(column.get("way", "")) in CLIMBS and not str(anchor["way"]) in HANGING:
			# (A rope never becomes the flight up from below: HANGING, below. 11686's words name a rope dangling from a beam; the room
			# below's way up, worked out with no words of its own, was a flight, and the rope was drawn as its stairs.)
			# The column is a piece walked, not climbed (a flight up from the room below): this end is that piece seen from its top.
			anchor["climbed"] = str(anchor["way"])
			anchor["way"] = str(column.get("way", anchor["way"]))
			continue
		if str(anchor["way"]) in HANGING:
			# A rope hangs from its opening: it stands against nothing and never turns into a flight (HANGING).
			anchor["support"] = {"kind": "hang", "of": "the opening it hangs from"}
			result[direction] = anchor
			continue
		var depths: Array[float] = depths_of.get(direction, RoomWays.wall_depths(catalogue, overlay, id, layout))
		if shelled(anchor):
			depths = shell_depths(doorways)
		var faces: Array[bool] = face_sides(catalogue, overlay, layout, id, doorways)
		var other: Dictionary = result.get("down" if direction == "up" else "up", {})
		var support: Dictionary = {}
		var modelled: bool = overlay != null and not str((overlay.resolve(catalogue, id).get("way_models", {}) as Dictionary).get(direction, "")).is_empty()
		if modelled or hand_stairwell(catalogue, layout, id, direction):
			support = {"kind": "model", "of": "the way's model"}
		elif str(anchor.get("placed_by", "")) == "hand":
			support = behind(anchor, direction, depths, faces)
			if support.is_empty():
				support = {"kind": "hand"}
		else:
			var front: int = front_side(layout, id, far)
			if front >= 0:
				if not against(anchor, direction, front, 0.0):
					var moved: Dictionary = moved_against(anchor, direction, front, doorways, depths_with(depths, front, RoomWays.SIDE_GAP), other)
					if not moved.is_empty():
						anchor = moved
				if against(anchor, direction, front, RoomWays.SIDE_GAP):
					support = side_support(anchor, direction, front, "model", RoomWays.SIDE_GAP)
					support["of"] = "the far room's frame front"
			if support.is_empty():
				support = behind(anchor, direction, depths, faces)
			if support.is_empty():
				for side: int in face_order(layout, id, far, faces, doorways):
					var moved: Dictionary = moved_against(anchor, direction, side, doorways, depths, other)
					if not moved.is_empty() and bool(moved.get("fit_plate", false)):
						# A way down on the land's plate stands where the plate holds its opening (fit_on_plate()), still against the face.
						moved = fit_on_plate(catalogue, overlay, layout, id, moved)
						if not against(moved, direction, side, depths[side]):
							moved = {}
					if moved.is_empty():
						continue
					anchor = moved
					support = side_support(anchor, direction, side, "face", depths[side])
					anchor["leaned"] = true
					break
			if support.is_empty() and (RoomFacts.stands_aloft(catalogue, overlay, id, layout)
					or (not far.is_empty() and catalogue.rooms.has(far) and RoomFacts.stands_aloft(catalogue, overlay, far, layout))):
				support = {"kind": "tree", "of": "the tree the room stands up in"}
		if support.is_empty():
			anchor = stand_free(catalogue, id, direction, anchor, depths, doorways, other)
			if direction == "down" and bool(anchor.get("fit_plate", false)):
				# A flight's opening is larger than the climb's: on the land's plate it stands where the plate holds it, or takes the
				# small kind (fit_on_plate(); FIX.795 step 5), so that no way down's opening hangs off its plate.
				anchor = fit_on_plate(catalogue, overlay, layout, id, anchor)
		else:
			anchor["support"] = support
			var refit: Dictionary = fit_on_plate(catalogue, overlay, layout, id, anchor) \
				if direction == "down" and bool(anchor.get("fit_plate", false)) and str(anchor.get("plate_fit", "")) != NOWHERE else anchor
			if (refit["at"] as Array) != (anchor["at"] as Array) or str(refit.get("way", "")) != str(anchor.get("way", "")):
				# Moved to its support after its plate fit (a model's front, a face) where its plate does not hold its opening: the support's
				# place wins and the record says so (FIX.795 step 5: SUPPORTED), its kind kept (a ladder stays a ladder, as its far end is).
				anchor["plate_fit"] = SUPPORTED
		result[direction] = anchor

## The side of room `id` that a far room's frame front stands beside (a space a hand or a rule drew as a model on the cells of its footprint,
## next to this room's cell, on its storey: the castle of Minhiriath north of 11426): that side, else -1.
static func front_side(layout: MapLayout, id: String, far: String) -> int:
	if layout == null or far.is_empty() or not layout.rooms.has(far) or not layout.rooms.has(id) or layout.frame_of(far) == layout.frame_of(id):
		return -1
	# The spaces the far room stands in, its own and each that holds it, up to this room's frame.
	var holding: Array[StringName] = []
	var frame: StringName = layout.frame_of(far)
	while frame != MapLayout.WORLD and frame != layout.frame_of(id) and not frame in holding:
		holding.append(frame)
		frame = layout.parent_of(frame)
	var claims: Dictionary = layout.claimed.cells.get(layout.frame_of(id), {})
	var here: Vector3i = layout.cell_of(id)
	for side: int in range(4):
		var claim: Variant = claims.get(here + Grid.OFFSETS[side])
		if claim != null and StringName(str(claim)) in holding:
			return side
	return -1

## Per side of room `id`: whether it is a face a way leans on (FACE_KINDS, no doorway through it), every side of a room the cave shell
## draws that its rock closes.
static func face_sides(catalogue: MapCatalogue, overlay: MapOverlay, layout: MapLayout, id: String, doorways: Array[bool]) -> Array[bool]:
	var faces: Array[bool] = []
	var rock: bool = shell_owns(catalogue, id)
	for side: int in range(4):
		var open: bool = side < doorways.size() and doorways[side]
		# The side as drawn: a way in from the room beside (a one-sided exit into this one) leaves it open whatever this room's exits say.
		var kind: String = str(MapPresentation.boundary(catalogue, overlay, id, side, null, true, layout)["kind"])
		faces.append(not open and (kind in FACE_KINDS or (rock and kind != "none")))
	return faces

## The face sides of room `id` in the order a way tries them: the side toward the room it leads to, then the far ones (north, the west and
## east, south: as the corners the rules use).
static func face_order(layout: MapLayout, id: String, far: String, faces: Array[bool], doorways: Array[bool]) -> Array[int]:
	var order: Array[int] = []
	var toward: int = toward_side(layout, id, far)
	if toward >= 0 and faces[toward]:
		order.append(toward)
	# Never the south side unless the way leads that way (toward): the camera looks north, and a way leaned against the south wall
	# stands where it loses it behind that wall (the rule a way placed by default keeps, way_placement_smoke; 111550, 8593 in bake1204).
	for side: int in [1, 0, 2]:
		if faces[side] and not side in order and not doorways[side]:
			order.append(side)
	return order

## Whether way `anchor`'s back is against `side`: facing from it, its back no deeper in than the side's wall (`depth` from the side's line)
## and SUPPORT_REACH off it at most.
static func against(anchor: Dictionary, direction: String, side: int, depth: float) -> bool:
	if absf(wrapf(float(anchor.get("facing", 0.0)) - RoomWays.facing_to(direction, side), -180.0, 180.0)) > 1.0:
		return false
	var back: Vector3 = RoomWays.in_room(direction, anchor, Vector3(0.0, 0.0, RoomWays.size_of(anchor).y / 2.0))
	var gap: float = Grid.SIZE / 2.0 - Vector2(back.x, -back.z).dot(RoomWays.NORMALS[side])
	return gap >= depth - 0.1 and gap <= depth + SUPPORT_REACH

## The face behind way `anchor` where it stands against one of `faces` (against()), {} for none.
static func behind(anchor: Dictionary, direction: String, depths: Array[float], faces: Array[bool]) -> Dictionary:
	for side: int in range(4):
		if side == SOUTH and str(anchor.get("placed_by", "")) == "default":
			continue     # a way placed by default never takes the south wall (face_order())
		if faces[side] and against(anchor, direction, side, depths[side]):
			return side_support(anchor, direction, side, "face", depths[side])
	return {}

## A support on room side `side` behind way `anchor`: the face `depth` inside the side's line (as far as the side's wall reaches into the
## room, RoomWays.wall_depths()), straight behind the way's back.
static func side_support(anchor: Dictionary, direction: String, side: int, kind: String, depth: float) -> Dictionary:
	var back: Vector3 = RoomWays.in_room(direction, anchor, Vector3(0.0, 0.0, RoomWays.size_of(anchor).y / 2.0))
	var normal: Vector2 = RoomWays.NORMALS[side]
	var spot := Vector2(back.x, -back.z)
	spot += normal * (Grid.SIZE / 2.0 - depth - spot.dot(normal))
	return {"kind": kind, "side": Grid.SIDES[side], "at": [snappedf(spot.x, 0.01), snappedf(spot.y, 0.01)],
		"normal": [snappedf(-normal.x, 0.01), snappedf(-normal.y, 0.01)]}

## `depths` with side `side` set to `depth`.
static func depths_with(depths: Array[float], side: int, depth: float) -> Array[float]:
	var out: Array[float] = depths.duplicate()
	out[side] = depth
	return out

## Way `anchor` stood against `side` (RoomWays.place_against(), its back to it), where it keeps inside the room, off where people stand and
## clear of the room's other way `other`; {} where it cannot.
static func moved_against(anchor: Dictionary, direction: String, side: int, doorways: Array[bool], depths: Array[float],
		other: Dictionary) -> Dictionary:
	var kind: String = str(anchor["way"])
	var placed: Dictionary = RoomWays.place_against(kind, direction, side, RoomWays.corner_of(direction, side), doorways[side], depths)
	if placed.is_empty():
		return {}
	var moved: Dictionary = anchor.duplicate()
	moved.merge(placed, true)
	moved.erase("well")
	moved.erase("stepped")
	var rect: Rect2 = RoomLayout.stairwell_rect(direction, moved)
	if not RoomWays.fits(rect, depths):
		return {}
	if not other.is_empty() and not RoomWays.arrow_only(other) and not other.has("ground_way") \
			and rect.grow(RoomWays.WAY_CLEARANCE).intersects(RoomLayout.stairwell_rect("down" if direction == "up" else "up", other)):
		return {}
	return moved

## A climbed way with nothing in its room to stand against: a kind that stands free (stairs where the way is worked, RoomWays.worked(); a
## slope else), where it stood if it fits there, else in its far corner; `branch` "no support", `climbed` the kind it was.
static func stand_free(catalogue: MapCatalogue, id: String, direction: String, anchor: Dictionary, depths: Array[float],
		doorways: Array[bool], other: Dictionary) -> Dictionary:
	var kind: String = "stairs" if RoomWays.worked(catalogue, id, direction) else "slope"
	var free: Dictionary = anchor.duplicate()
	free["climbed"] = str(anchor["way"])
	free["way"] = kind
	# The flight's own material, never the climbed kind's (a slope drawn in a rope's texture, 7316, 2026-12-03).
	free["way_material"] = RoomWays.material_for(kind, "", RoomWays.terrains_of(catalogue, id, direction))
	free["size"] = [(RoomWays.SIZES[kind] as Vector2).x, (RoomWays.SIZES[kind] as Vector2).y]
	var clear := func(placed: Dictionary) -> bool:
		var rect: Rect2 = RoomLayout.stairwell_rect(direction, placed)
		return RoomWays.fits(rect, depths) and (other.is_empty() or RoomWays.arrow_only(other) or other.has("ground_way")
			or not rect.grow(RoomWays.WAY_CLEARANCE).intersects(RoomLayout.stairwell_rect("down" if direction == "up" else "up", other)))
	if not clear.call(free):
		for slot: String in RoomWays.STEPS:
			var candidate: Dictionary = free.duplicate()
			candidate.merge(RoomWays.place_in_slot(kind, direction, slot, depths, doorways), true)
			if clear.call(candidate):
				free = candidate
				break
	free["branch"] = "no support"
	free["support"] = {"kind": "none"}
	return free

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
	if not RoomLayout.stairwell_rect("up", up).grow(RoomWays.WAY_CLEARANCE).intersects(RoomLayout.stairwell_rect("down", down)):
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
	var other_rect: Rect2 = RoomLayout.stairwell_rect("down" if direction == "up" else "up", other).grow(RoomWays.WAY_CLEARANCE)
	var depths: Array[float] = depths_of[direction]
	for slot: String in RoomWays.STEPS:
		if slot == RoomWays.STEPS_SOUTH:
			# No north place is clear (a ledge along the whole north face takes both corners): before the south side,
			# where the camera looking north loses a way behind the wall, down the west or the east wall just clear of
			# the other way, still in the north half.
			for corner: String in RoomWays.STEPS_SLID:
				var slid: Dictionary = slid_south(direction, moving, corner, other_rect, depths, doorways)
				if slid.is_empty() or in_approach("down" if direction == "up" else "up", other, RoomLayout.stairwell_rect(direction, slid)):
					continue
				moving.merge(slid, true)
				moving["stepped"] = corner + " slid"
				return
		var candidate: Dictionary = moving.duplicate()
		candidate.merge(RoomWays.place_in_slot(str(moving["way"]), direction, slot, depths, doorways), true)
		if keep.is_finite():
			var at: Array = candidate["at"]
			candidate["at"] = [clampf(float(at[0]), -keep.x, keep.x), clampf(float(at[1]), -keep.y, keep.y)]
		var rect: Rect2 = RoomLayout.stairwell_rect(direction, candidate)
		if rect.intersects(other_rect) or not RoomWays.fits(rect, depths):
			continue
		moving.merge(candidate, true)
		moving["stepped"] = slot
		return

## How far a way's piece may cross another room's rectangle on both axes, in units (bake/tools/vertical_ways_census.py PIECE_CROSS).
const PIECE_CROSS: float = 0.3
## How far (cells) a room's rectangle may fall short of another's and still count as drawn inside it (crossed_rooms()).
const ENCLOSE_SLACK: float = 0.01

## The floor a way's piece takes (RoomLayout.stairwell_rect()) in the plan of the room's frame, in cells (x east, y north): its spot in
## the room's frame stretched over the room's rectangle (MapLayout.dims_of()), its shape at the room's scale (MapLayout.scale_of()), as
## the game draws it (bake/way_records.py RoomFrame, piece_box()).
static func piece_rect(layout: MapLayout, id: String, direction: String, anchor: Dictionary) -> Rect2:
	var box: Rect2 = RoomLayout.stairwell_rect(direction, anchor)     # x east, y south, units off the room's middle
	var at: Array = anchor.get("at", [0.0, 0.0])
	var east: float = float(at[0])
	var north: float = float(at[1])
	var dims: Vector2 = layout.dims_of(id)
	var scale: float = layout.scale_of(id)
	var spot: Vector2 = layout.centre_of(id) * Grid.SIZE + Vector2(dims.x * east, dims.y * north)
	var low := Vector2(box.position.x - east, -box.end.y - north) * scale
	return Rect2((spot + low) / Grid.SIZE, box.size * scale / Grid.SIZE)

## The other rooms of the frame and storey whose rectangle the way's piece crosses by more than PIECE_CROSS on both axes: a room drawn
## over part of this room's rectangle (inside it, stretched or placed off its cell over it). A room whose rectangle holds this room's whole
## (this room drawn inside it: room.stand_points) is no neighbour: every piece of this room stands on it. The census's class
## piece_into_neighbour (bake/tools/vertical_ways_census.py, the same measure).
static func crossed_rooms(layout: MapLayout, id: String, direction: String, anchor: Dictionary) -> Array[String]:
	var found: Array[String] = []
	var piece: Rect2 = piece_rect(layout, id, direction, anchor)
	var own: Rect2 = layout.rect_of(id)
	var least: float = PIECE_CROSS / Grid.SIZE
	for other: String in RectIndex.near_point(layout, piece.get_center(), maxf(piece.size.x, piece.size.y) + 1.0, layout.frame_of(id),
			layout.storey_of(id)):
		if other == id or layout.rect_of(other).grow(ENCLOSE_SLACK).encloses(own):
			continue
		var shared: Rect2 = piece.intersection(layout.rect_of(other))
		if shared.size.x > least and shared.size.y > least:
			found.append(other)
	return found

## FIX.930: each way of `ways` whose piece crosses another room drawn over this one (crossed_rooms()) steps to the first slot of
## RoomWays.STEPS where it crosses none, fits the room (RoomWays.fits()) and keeps clear of the room's other way; a hand's, a linked, a
## shell's, a fitted way down (its plate's spot) and a way over the ground or drawn as its arrow alone keep their place. One that finds
## no slot keeps its place and says which rooms (`into_rooms`).
static func clear_of_rooms(layout: MapLayout, id: String, ways: Dictionary, depths_of: Dictionary, doorways: Array[bool]) -> void:
	for direction: String in ways:
		var anchor: Dictionary = ways[direction]
		if not anchor.has("at") or str(anchor.get("placed_by", "")) in ["hand", "linked", "shell"] or shelled(anchor) \
				or bool(anchor.get("fit_plate", false)) or RoomWays.arrow_only(anchor) or anchor.has("ground_way") or bool(anchor.get("well", false)):
			continue
		var crossed: Array[String] = crossed_rooms(layout, id, direction, anchor)
		if crossed.is_empty():
			continue
		var other_direction: String = "down" if direction == "up" else "up"
		var other_rect := Rect2()
		if ways.has(other_direction) and (ways[other_direction] as Dictionary).has("at"):
			other_rect = RoomLayout.stairwell_rect(other_direction, ways[other_direction]).grow(RoomWays.WAY_CLEARANCE)
		var depths: Array[float] = [0.0, 0.0, 0.0, 0.0]
		if depths_of.has(direction):
			depths.assign(depths_of[direction])
		var moved: bool = false
		for slot: String in RoomWays.STEPS:
			var candidate: Dictionary = anchor.duplicate()
			candidate.merge(RoomWays.place_in_slot(str(anchor.get("way", "")), direction, slot, depths, doorways), true)
			var rect: Rect2 = RoomLayout.stairwell_rect(direction, candidate)
			if (other_rect.has_area() and rect.intersects(other_rect)) or not RoomWays.fits(rect, depths) \
					or not crossed_rooms(layout, id, direction, candidate).is_empty():
				continue
			anchor.merge(candidate, true)
			anchor["stepped"] = slot
			anchor["clear_of"] = crossed
			moved = true
			break
		if not moved:
			anchor["into_rooms"] = crossed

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
	var rect: Rect2 = RoomLayout.stairwell_rect(direction, result)
	if not rect.intersects(other_rect):
		return {}
	# A plan point's north is the rect's negative y (RoomLayout.point()): south is less of `at`'s second number.
	var shift: float = ceilf((other_rect.end.y - rect.position.y) * 100.0) / 100.0 + 0.01
	result["at"] = [float(result["at"][0]), snappedf(float(result["at"][1]) - shift, 0.01)]
	rect = RoomLayout.stairwell_rect(direction, result)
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
	var rect: Rect2 = RoomLayout.stairwell_rect(direction, placed)
	var other_rect: Rect2 = RoomLayout.stairwell_rect(other_direction, other)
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

# --- a way down's opening on its plate (FIX.606: the search the bake ran in Python before FIX.795) -------------------------------------

## The search's step, in units.
const HOLE_STEP: float = 0.1

## `placed`, a way down of a room of the land (its kind and facing set), moved where the room's plate (surface.json `plates`, of a rim)
## holds its opening outline (RoomLayout.hole_rect() grown by RoomWays.OPENING_MARGIN, as its record carries it) HOLE_MARGIN inside the rim
## (RoomGround.opening_on(), the one check): its own spot where it does, else the nearest spot that does in its half of the room (north or
## south of the middle), else anywhere; where none does, the same with SMALL_KIND's opening (`small_kind` the kind it was); where that
## fits nowhere either, its own spot kept and `plate_fit` NOWHERE, a bake error (bake_ways.gd). `fit_plate` and `plate_fit` ("kept" |
## "moved" | "nowhere") say so on the way's record. As it was where the room has no plate with a rim.
static func fit_on_plate(catalogue: MapCatalogue, overlay: MapOverlay, layout: MapLayout, id: String, placed: Dictionary) -> Dictionary:
	var ground: GroundHeight = layout.ground
	if ground == null or not ground.owns_any() or ground.surface == null or not placed.has("at"):
		return placed
	var entry: Variant = ground.surface.plates.get(id)
	if not entry is Dictionary or ((entry as Dictionary).get("rim", []) as Array).size() != PlateRim.BEARINGS:
		return placed
	var plate: Dictionary = RoomGround.plate_from(entry, layout.centre_of(id))
	var fitted: Dictionary = _fit_on(plate, placed)
	if str(fitted["plate_fit"]) != NOWHERE:
		return fitted
	# The room's finish is asked only of a way its plate does not hold.
	return fit_on(plate, placed, small_kind(RoomWays.finish_of_room(catalogue, overlay, id) if catalogue != null and catalogue.rooms.has(id) \
		else RoomWays.FINISHED, bool(placed.get("way_door", false))), fitted)

## The kind a way down on a plate too small for its own opening takes (fit_on_plate(), small_kind()) in a rough or built room: a trapdoor,
## the smallest opening a way down has (1.1 x 0.95).
const SMALL_KIND: String = "trapdoor"
## The same in a natural room: a hole with the same opening (RoomWays.hole() of a hole of SMALL_HOLE's size), drawn by WayMouth as an
## irregular dark ring with a knotted rope (the user, 2026-12-02: "the bad things are - square form, unnatural"; "Cave probably needs just
## a dark opening, with some ornament, stones, rope hanging").
const SMALL_NATURAL: String = "hole"
const SMALL_HOLE: Vector2 = Vector2(1.1 + RoomWays.HOLE_RIM, 0.95 + RoomWays.HOLE_RIM)

## {"way", "size"} of the small kind for a room of finish `finish` (RoomWays.finish(): the walls' masonry's owner) and a way that has a
## door or not (its exit's DOOR flag, the record's `way_door`). A way with a door takes SMALL_KIND in any room: the trapdoor's frame and leaf
## are what the door opens and shuts; a natural hole has no leaf, so a shut door drew the same open hole (ways trial 2026-12-03: 7211 shut
## and open alike, 651's door frame of planks around a hole). The natural hole is for a way with no door.
static func small_kind(finish: String, door: bool = false) -> Dictionary:
	if finish == RoomWays.FINISH_NATURAL and not door:
		return {"way": SMALL_NATURAL, "size": SMALL_HOLE}
	return {"way": SMALL_KIND, "size": RoomWays.SIZES[SMALL_KIND]}

## How far every radius of a plate's rim must reach for the plate to hold the opening of either small kind (small_kind(), natural or
## not) with the way's spot at its middle: the farthest corner of the opening outline (opening_outline()) from the spot plus
## RoomGround.HOLE_MARGIN, the larger of the two kinds (_fit_on() searches only spots that leave so much room).
## The bake's planes stage grows a way down's flat core until its plate reaches this (bake/planes_region.py core_holding_opening(),
## FIX.731), read from the settle input (bake_facts.gd `way_down_reach`): the one owner of the sizes stays here.
static func small_plate_reach() -> float:
	var most: float = 0.0
	for small: Dictionary in [small_kind(RoomWays.FINISH_NATURAL), small_kind(RoomWays.FINISHED)]:
		var size: Vector2 = small["size"]
		var outline: Rect2 = opening_outline({"way": str(small["way"]), "size": [size.x, size.y], "at": [0.0, 0.0]}, Vector2.ZERO)
		for corner: Vector2 in [outline.position, outline.end, Vector2(outline.position.x, outline.end.y), Vector2(outline.end.x, outline.position.y)]:
			most = maxf(most, corner.length())
	return most + RoomGround.HOLE_MARGIN

## A way down whose plate holds no opening, not even SMALL_KIND's (fit_on_plate()): a bake error with the room named (bake_ways.gd),
## never a spot at the plate's middle.
const NOWHERE: String = "nowhere"
## Grid.SIDES' south, the side the camera looks over (face_order(), behind()).
const SOUTH: int = 3
## A way down that lean() moved to its support off the spot its plate holds its opening at (the support's place wins; recorded).
const SUPPORTED: String = "support"

## fit_on_plate() on the plate `plate` (RoomGround.plate_from()), `small_way` the room's small kind (small_kind(); a built room's without), `own` the fit of
## its own kind where it was already asked.
static func fit_on(plate: Dictionary, placed: Dictionary, small_way: Dictionary = {}, own: Dictionary = {}) -> Dictionary:
	var fitted: Dictionary = own if not own.is_empty() else _fit_on(plate, placed)
	if small_way.is_empty():
		small_way = small_kind(RoomWays.FINISHED)
	if str(fitted.get("plate_fit", "")) != NOWHERE or bool(placed.has("small_kind")):
		return fitted
	# FIX.795 step 5 (7211): a plate too small for the way's own opening takes the kind with the small opening (1.1 x 0.95: a natural room's
	# hole, a rough or built room's trapdoor; small_kind()), recorded (`small_kind`: the kind it was), never a spot at the plate's middle.
	var small: Dictionary = placed.duplicate()
	small["way"] = str(small_way["way"])
	var size: Vector2 = small_way["size"]
	small["size"] = [size.x, size.y]
	var shrunk: Dictionary = _fit_on(plate, small)
	if str(shrunk.get("plate_fit", "")) == NOWHERE:
		return fitted
	shrunk["small_kind"] = str(placed.get("way", ""))
	return shrunk

static func _fit_on(plate: Dictionary, placed: Dictionary) -> Dictionary:
	var at: Array = placed["at"]
	var spot := Vector2(float(at[0]), float(at[1]))
	var outline: Rect2 = opening_outline(placed, spot)
	var how: String = "kept"
	if not RoomGround.opening_on(plate, outline):
		var reach: float = 0.0
		for corner: Vector2 in [outline.position, outline.end, Vector2(outline.position.x, outline.end.y), Vector2(outline.end.x, outline.position.y)]:
			reach = maxf(reach, corner.distance_to(spot))
		var room: float = max_radius(plate) - reach - RoomGround.HOLE_MARGIN
		how = NOWHERE
		if room >= 0.0:
			var found: Variant = nearest_opening(plate, outline, spot, room, (1.0 if spot.y > 0.0 else -1.0) if spot.y != 0.0 else 1.0)
			if found == null:
				found = nearest_opening(plate, outline, spot, room, 0.0)
			if found != null:
				spot = found
				how = "moved"
	var result: Dictionary = placed.duplicate()
	result["at"] = [snappedf(spot.x, 0.01), snappedf(spot.y, 0.01)] + at.slice(2)
	result["fit_plate"] = true
	result["plate_fit"] = how
	return result

## The widest radius of a plate's rim.
static func max_radius(plate: Dictionary) -> float:
	var most: float = 0.0
	for r: float in (plate["r"] as PackedFloat32Array):
		most = maxf(most, r)
	return most

## A way down's opening outline (east, north of the room's middle, as a Rect2 from its south-west corner) with its spot at `spot`: the
## record's `opening` (RoomLayout.hole_rect() grown by RoomWays.OPENING_MARGIN).
static func opening_outline(placed: Dictionary, spot: Vector2) -> Rect2:
	var moved: Dictionary = placed.duplicate()
	moved["at"] = [spot.x, spot.y]
	var cut: Rect2 = RoomLayout.hole_rect(moved).grow(RoomWays.OPENING_MARGIN)     # x east, y south
	return Rect2(Vector2(cut.position.x, -cut.end.y), cut.size)

## The spot nearest `spot` where `plate` holds the opening `outline` (its spot at `spot`) moved there, in rings of HOLE_STEP (on a ring
## the bearing nearest the plate's centre first), none farther than `room` from the plate's centre; `half` 1 keeps to the room's north
## half, -1 its south, 0 anywhere. null for none.
static func nearest_opening(plate: Dictionary, outline: Rect2, spot: Vector2, room: float, half: float) -> Variant:
	var c: Vector2 = plate["c"]
	var inward: float = (c - spot).angle()
	var reach: float = c.distance_to(spot) + room
	var ring: float = HOLE_STEP
	while ring <= reach:
		var count: int = maxi(8, ceili(TAU * ring / HOLE_STEP))
		for k: int in range(count):
			var turn: float = TAU * ceilf(k * 0.5) / count * (1.0 if k % 2 == 1 else -1.0)
			var p: Vector2 = (spot + Vector2.from_angle(inward + turn) * ring).snappedf(0.01)     # the spot as the record keeps it
			if half != 0.0 and p.y * half < 0.0:
				continue
			if p.distance_to(c) <= room + 0.0001 and RoomGround.opening_on(plate, Rect2(outline.position + p - spot, outline.size)):
				return p
		ring += HOLE_STEP
	return null
