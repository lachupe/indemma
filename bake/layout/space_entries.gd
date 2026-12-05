class_name SpaceEntries
extends RefCounted

# How a space's entry becomes a space, and the models at a portal's other ways in, moved out of MapLayout
# (docs/current/architecture.md, "Split files"): the hand's entry laid over what the rules
# found (resolve_entry()), the displaced rule from one seed (displaced_patch(), sources_near()), a rules' space giving
# way to a hand's own (give_way(), repoint_superseded()) and the side doors (place_side_doors()). MapLayout holds the
# state (`doors`, a SpaceDoors that this file alone writes; superseded, rejected, repointed_positions, _levels ...) and the small questions
# that read it (side_door(), side_doors_of()); everything here is a static function given the layout, keeping nothing
# between calls, run on whichever thread lays the layout out, as before.

## What a way in leads into for its model to be a cave's mouth or a hut (LocalSpaceRoot.configure_portal()): a tunnel or
## a cave, or a building; into anything else a waymark (icon MARKER, PortalIcon.build_waymark()). And the open ground, under
## the sky, a way in must be taken from to have a model at all. A way in from a room under a roof or under rock is that
## room's own doorway or opening (look "door"): a hut stood outside a hall's wall, and a cave's mouth in the next cell of
## a tunnel. A way in from open water (WATER_GROUNDS) is none of these: it always gets the muted waymark, a hand's plain
## entry or none at all (the user, FIX.434, 2026-11-10, of Tharbad's west and east river gates: "a rule draws the muted
## waymark for any way in from a WATER room"). UNDERWATER is not open water: it is under the surface (BUILT_OR_DUG), so a
## way in from it stays the room's own opening.
const SIDE_DOOR_TERRAINS: Array[String] = ["TUNNEL", "CAVERN", "INDOORS"]
const WATER_GROUNDS: Array[String] = ["WATER", "RAPIDS"]
const SIDE_DOOR_GROUNDS: Array[String] = ["FIELD", "FOREST", "HILLS", "MOUNTAINS", "BRUSH", "ROAD", "SHALLOW", "CITY", "WATER", "RAPIDS"]
## The icon of a way in into open land, a street or water: PortalIcon.WAYMARK.
const MARKER: String = "waymark"

## The most rooms of a place that is one building with one model (place_side_doors()).
const ONE_BUILDING: int = 2

## Stands a model at each of a portal's other ways in from a room of open ground other than the one its own model stands
## by (FEAT.83 step 8, the user, 2026-10-22: "Every way in, not one-ways out though"; DESIGN 2.8): the tunnels in the
## hills entered from A Beautiful Valley, the Abandoned Hobbit Holes entered from Bridgefields, each meadow's way into
## the Outlook in the Plains. From its parent, the world, or any other frame the room outside is drawn in (Main Street
## from the yard of a house beside it); also into a place whose own way in is a stair. It stands in the cell across the
## room's side where no room or footprint takes that cell, taking it. Otherwise it stands inside the room against that
## side, as a small building's does. Such a way in was a door standing on its own in the field: "2778 ... gets too small
## representation in the original room".
static func place_side_doors(layout: MapLayout) -> void:
	layout.doors.clear_doors()
	# The ways UP and DOWN into a place from a room that is not of it (the user, 2026-10-09, of Durin's Tower on the
	# peak: "May be that room should be simply rendered outside?"; its only way into Moria is the Endless Stair's top,
	# down): no model stands at such a crossing, the stair in the room's floor is the door (RoomWays), so nothing is
	# placed; it is recorded, by the room outside and the way's direction, for whoever asks what a room's way up or
	# down leads into (MapLayout.way_door()). A place's own way in by a stair (its `way`) is its front room, not this.
	for space: StringName in layout.frames.spaces:
		var entered: Dictionary = layout.frames.spaces[space]
		if not str(entered["display"]) in ["portal", LayoutPlacement.LEGEND_HOME]:
			continue
		for crossing: Array in SpaceNesting.crossings_of(layout, space):
			var from_room: String = crossing[0]
			var into: String = crossing[2]
			if not str(crossing[1]) in ["up", "down"] or layout.frame_of(into) != space or layout.frame_of(from_room) == space:
				continue
			if from_room == front_room(entered) and into == front_into(entered):
				continue
			layout.doors.add_way_door(from_room, str(crossing[1]), space, into)
	for space: StringName in layout.frames.spaces:
		var record: Dictionary = layout.frames.spaces[space]
		if not str(record["display"]) in ["portal", LayoutPlacement.LEGEND_HOME] or front_room(record).is_empty():
			continue
		var parent: StringName = record["parent"]
		# A legend's home is a door in the side of each room of its parent's frame it is entered from, its front room's and
		# every other's, and no model (LayoutPlacement.door_only()).
		if LayoutPlacement.door_only(record):
			for crossing: Array in SpaceNesting.crossings_of(layout, space):
				var side_of: int = MapLayout.HORIZONTAL.find(str(crossing[1]))
				if side_of < 0 or layout.frame_of(str(crossing[0])) == space or layout.frame_of(str(crossing[2])) != space:
					continue
				layout.doors.add_door_only(str(crossing[0]), side_of, space)
			continue
		# The outsides a hand gave the place at other ways in (its entry's `outsides`, TODO FEAT.4: "place farlond city
		# icon where it belongs on the map!", the Grey Havens' second town outside Forlond's North Gate): by the room
		# outside and the way's direction. Such a way in takes the model the hand names whatever it leads from and into.
		# A hand's plain entrance (display "plain": a crack, a path) stops the rule's side door there: a natural way in
		# keeps no model (docs/tasks/archive/height-field/entrances.md); except from open water (WATER_GROUNDS), where
		# plain or unsaid it is the muted waymark (FIX.434, 2026-11-10, the user's choice (b)). A hand's own icon or model wins.
		# A hand's `at` and `facing` (FEAT.84) stand and turn the model there, whoever's it is; with nothing else said
		# (display "rule") it is the rules' model.
		var said: Dictionary = {}
		var plain: Dictionary = {}
		var placed: Dictionary = {}
		for hand_outside: Variant in record.get("hand_ways", []):
			if hand_outside is Dictionary:
				var said_key: String = "%s|%s" % [SpaceNesting.resolve_key(layout, str((hand_outside as Dictionary).get("room", ""))), (hand_outside as Dictionary).get("side", "")]
				if (hand_outside as Dictionary).has("at") or (hand_outside as Dictionary).has("facing"):
					placed[said_key] = hand_outside
				match OverlaySchema.entrance_display(hand_outside):
					"plain":
						plain[said_key] = true
					"rule":
						pass
					_:
						said[said_key] = hand_outside
		for crossing: Array in SpaceNesting.crossings_of(layout, space):
			var outside: String = crossing[0]
			var member: String = crossing[2]
			var side: int = MapLayout.HORIZONTAL.find(str(crossing[1]))
			var hand: Dictionary = said.get("%s|%s" % [outside, crossing[1]], {})
			var from_water: bool = layout.terrain_of(outside) in WATER_GROUNDS
			if plain.has("%s|%s" % [outside, crossing[1]]) and not from_water:
				continue
			# From its parent, or from the world into a space nested deeper: the Watery Chute, under the
			# Source of the Nen-i-Sul, is a room of the laboratory inside the Ledge inside Theddin's Deep.
			var from: StringName = layout.frame_of(outside)
			# Or, where a hand gave the outside, from a miniature drawn in the parent: The Great Gates (17903), the
			# terrace of the East Gate's miniature, is Moria's east way in (docs/current/map-layout.md, "Named places").
			var drawn_beside: bool = not hand.is_empty() and from != MapLayout.WORLD and layout.miniature_space(from) \
				and layout.space(from).get("parent", &"") == parent
			# Or from any other frame the room outside is drawn in, where the model stands in that frame's cells.
			var stands_in: StringName = parent if from == parent or from == MapLayout.WORLD or drawn_beside else from
			if side < 0 or layout.frame_of(member) != space:
				continue
			# The way back out of a place nested here, to the room it is entered from, is that place's own door, not a
			# way into this one (the user, 2026-10-31, MAPEDIT.183: Durin's Hall's way back east to the Marble Archway
			# drew the halls' cave model inside the home).
			if from != parent and from != MapLayout.WORLD and front_room(layout.space(from)) == member \
					and front_into(layout.space(from)) == outside:
				continue
			if hand.is_empty() and not layout.terrain_of(outside) in SIDE_DOOR_GROUNDS:
				continue
			if outside == front_room(record) and side == front_side(record):
				continue
			if layout.side_models_of(outside).has(side) or not SpaceNesting.outer_portal(layout, outside, side).is_empty() \
					or not SpaceNesting.inner_footprint(layout, outside, side).is_empty():
				continue
			var cell: Vector3i = layout.cell_of(outside) + Grid.OFFSETS[side]
			# A waymark into open land, a street or water stands in the room beside the way, taking no cell and leaving the
			# side open (MapLayout.side_door()); the user, 2026-10-23: "ways into towns and towers get a small, muted marker
			# instead of the big white place icon".
			# ... and so does another way into a small place drawn as one building (ONE_BUILDING rooms at most, a house or a hut): the place
			# is one model, at its front way; a second building at its other door stood beside or behind the first (the user, 2026-11-15,
			# MAPEDIT.814: "this instance has two entrance, both separate, even though standing back to back. Make it one"; MAPEDIT.461).
			var one_building: bool = (record.get("members", []) as Array).size() <= ONE_BUILDING and str(record.get("icon", "")) in ["house", "hut"]
			var marker: bool = hand.is_empty() and (from_water or not layout.terrain_of(member) in SIDE_DOOR_TERRAINS or one_building)
			var inside: bool = marker or not (layout.cell_free(stands_in, cell) and layout.in_miniature(stands_in, cell))
			if not inside:
				layout.doors.take_side_cell(stands_in, cell, space)
			var door: Dictionary = {"space": space, "member": member, "inside": inside, "cell": cell}
			if marker:
				door["icon"] = MARKER
				door["marker"] = true
			if not hand.is_empty():
				# A hand's portal entrance with no icon of its own is drawn as the place's (Forlond's town, Zaugurz's cave).
				door["icon"] = str(hand.get("icon", record.get("icon", "town")))
				door["model"] = str(hand.get("model", ""))
				door["by"] = "hand"
				if hand.has("size"):
					door["size"] = float(hand["size"])
				if hand.has("front"):
					door["front"] = float(hand["front"])
				if hand.has("sink"):
					door["sink"] = float(hand["sink"])
			var stood: Dictionary = placed.get("%s|%s" % [outside, crossing[1]], {})
			if stood.get("at") is Array:
				door["hand_at"] = Vector2(float(stood["at"][0]), float(stood["at"][1]))
			if stood.has("facing"):
				door["hand_facing"] = float(stood["facing"])
			layout.doors.put_side_door(outside, side, door)
	list_portals(layout)

## The Portals of every space, or of the spaces `only` (MapLayout.seat_vertical(): those seated anew), (FEAT.83 step 1a,
## docs/tasks/archive/space-model/DESIGN.md 2.1 and 2.6): one for each way into it
## from a room outside it, read by MapLayout.portals_of(), front_portal(), portals_from() and window_of(), and each
## space's main way (MapLayout.front_way()), the front Portal's even where the map has no way in there. An adapter
## over today's records, after the side doors are placed, which reproduces today exactly: the front room's way is the front
## Portal with today's fit (the footprint, absolute in the parent's cells), a side door (a hand's entrance or the rule's
## model) has today's side-door placement, and every other way in is drawn by its rooms (drawn_look(), FEAT.83 step 8):
## a way up or down by the room's stair, a miniature's walked in place, one from under a roof by the room's doorway; it
## looks `none` only for a hidden place and a hand's plain entrance. Each Portal:
##
##   key        "<outside room> <direction>", the way it serves
##   space      the space it leads into
##   room, dir  the room outside and the way's direction; `to` the room inside (the front's: the space's entrance)
##   front      the space's main way: discovery, naming, a miniature's window
##   look       "model" (an instance's entrance model, a side door's), "door" (a legend's home's, the room's own doorway or
##              opening, a miniature's other way), "window" (a miniature's front), "stairwell" (an instance entered up or
##              down, the room's stair at any other way up or down), "none" (nothing drawn: hidden, or a hand's say)
##   at, size   in cells of the frame the outside room stands in: the front's footprint rectangle (centre and size);
##              a side door's cell across the side, or the outside room's centre where it stands inside that room
##              (LocalSpaceRoot.side_door_stand() works out its spot); the way's middle, of no size, for one drawn none
##   storey     the outside room's storey; facing, a bearing in degrees (the footprint's; into the room for the rest)
##   icon, model, evidence, by ("front", "hand", "rule", "way", "plain": what made it), and for a side
##   door `cell` (the parent's cell its model takes, null inside the room) and `inside`, and where a hand sized its
##   model `sized` (units), `sized_front` and `sink`; where a hand stood or turned it, `hand_at` (cells, also `at`) and
##   `hand_facing` (also `facing`); a hand's entrance's `footprint` where it states one
##
## The front first, then by room and direction, so that the bytes of the bake's input (BakeAnswer.of()) are
## stable. Every way in is known to the land, not the front room's alone (the user, 2026-10-17, of the Zaugurz Outpost: "So
## we need to allow instances to have multiple exits? ... Needs a solution for sure").
static func list_portals(layout: MapLayout, only: Array[StringName] = []) -> void:
	if only.is_empty():
		layout.doors.portals.clear()
	for space: StringName in layout.frames.spaces:
		if not only.is_empty() and not space in only:
			continue
		var record: Dictionary = layout.frames.spaces[space]
		var own: Dictionary[String, bool] = {}
		for room: String in record["claimed"]:
			own[room] = true
		var hand_of: Dictionary = {}
		for hand: Variant in record.get("hand_ways", []):
			if hand is Dictionary:
				hand_of["%s|%s" % [SpaceNesting.resolve_key(layout, str((hand as Dictionary).get("room", ""))), (hand as Dictionary).get("side", "")]] = hand
		var found: Array[Dictionary] = []
		var seen: Dictionary = {}
		var front_way: Dictionary = layout.front_way(space)
		var main_room: String = str(front_way.get("room", ""))
		var front_dir: String = str(front_way.get("dir", ""))
		for crossing: Array in SpaceNesting.crossings_of(layout, space):
			var outside: String = crossing[0]
			var direction: String = crossing[1]
			var member: String = crossing[2]
			if own.has(outside) or not own.has(member):
				continue
			var key: String = "%s|%s" % [outside, direction]
			if seen.has(key):
				continue
			seen[key] = true
			var side: int = MapLayout.HORIZONTAL.find(direction)
			var middle: Vector2 = layout.centre_of(outside)
			if side >= 0:
				middle += Vector2(Grid.OFFSETS[side].x, Grid.OFFSETS[side].y) * layout.dims_of(outside) * 0.5
			var portal: Dictionary = {"key": "%s %s" % [outside, direction], "space": space, "room": outside, "dir": direction,
				"to": member, "front": false, "look": "none", "at": middle, "size": Vector2.ZERO, "storey": layout.storey_of(outside),
				"facing": MapLayout.BEARINGS[(side + 2) % 4] if side >= 0 else 0.0, "cell": null, "inside": false, "icon": "",
				"model": "", "evidence": ""}
			var door: Dictionary = layout.side_models_of(outside).get(side, {}) if side >= 0 else {}
			if outside == main_room and direction == front_dir:
				var fit: Dictionary = record["front_fit"]
				portal.merge({"front": true, "look": front_look(record), "icon": str(record.get("icon", "")), "model": str(record.get("model", "")),
					"by": "front", "to": str(front_way["to"]) if not str(front_way["to"]).is_empty() else member,
					"at": fit["at"], "size": fit["size"], "facing": float(fit["facing"]), "toward": fit["toward"],
					"inside": bool(record.get("inside", false))}, true)   # where the layout stood it (place()), one truth with the row's (FIX.665)
				# What a hand stated of the front's place and size, for the bake's building front (bake/building_fronts.py, FIX of
				# MAPEDIT.623: a hand's size and place reached the layout but never the drawn front).
				if str(record.get("footprint_by", "")) == "hand":
					var stated: Dictionary = LayoutPlacement.stated_fit(layout, record.get("entry", {}), outside)
					var said_at: Variant = null
					var said_size: Variant = null
					if stated.has("at"):
						said_at = ((fit["at"] as Vector2) - layout.centre_of(outside)) * Grid.SIZE
					# a rule's size is the layout's claim only (`claim`, FIX.797 slice 2): the bake's near rule draws the model, not the claim
					if stated.has("size") and not bool(stated.get("claim", false)):
						said_size = (fit["size"] as Vector2) * Grid.SIZE
					var said_front: Dictionary = hand_front(direction, layout.dims_of(outside), said_at, said_size)
					if not said_front.is_empty():
						portal["hand_front"] = said_front
			elif not door.is_empty() and StringName(door["space"]) == space:
				var cell: Vector3i = door["cell"]
				# Its icon only where a hand or the waymark said one: which piece stands there is the bake's (the edge's portal `piece`,
				# DoorLook.piece_of(), FEAT.224 package 2), never this room's land.
				portal.merge({"look": "model", "icon": str(door.get("icon", "")),
					"model": str(door.get("model", "")), "by": str(door.get("by", "rule")), "inside": bool(door["inside"]),
					"cell": null if bool(door["inside"]) else cell, "at": layout.centre_of(outside) if bool(door["inside"]) else Vector2(cell.x, cell.y),
					"size": Vector2.ZERO if bool(door["inside"]) else Vector2.ONE}, true)
				# A hand's size for its model (a great gate, in units), the share of its depth inside the room and how far it is
				# sunk (LocalSpaceRoot.side_door_stand(), configure_portal()).
				for said: Array in [["size", "sized"], ["front", "sized_front"], ["sink", "sink"]]:
					if door.has(said[0]):
						portal[said[1]] = float(door[said[0]])
				# Where a hand stood and turned its model (FEAT.84): its middle in cells, the bearing it faces.
				if door.has("hand_at"):
					portal["hand_at"] = door["hand_at"]
					portal["at"] = door["hand_at"]
				if door.has("hand_facing"):
					portal["hand_facing"] = door["hand_facing"]
					portal["facing"] = door["hand_facing"]
				var door_at: Variant = null
				var door_size: Variant = null
				if door.has("hand_at"):
					door_at = ((door["hand_at"] as Vector2) - layout.centre_of(outside)) * Grid.SIZE
				else:
					# A hand's room place of the way ("exit:<side>" with `at`, FIX.555, 5706 west): its place along the side is the
					# front's, where the bake lays the pocket and the game stands the model (LocalSpaceRoot.side_door_stand()).
					door_at = RoomPositions.hand_exit_at(layout, outside, direction)
				if door.has("size"):
					door_size = Vector2.ONE * float(door["size"])
				var side_front: Dictionary = hand_front(direction, layout.dims_of(outside), door_at, door_size)
				if not side_front.is_empty():
					portal["hand_front"] = side_front
			elif direction in MapLayout.VERTICAL and not layout.way_door(outside, direction).is_empty():
				portal["by"] = "way"
			else:
				portal["by"] = "hand" if hand_of.has(key) else "plain"
				# A legend's home is a door in the side of each room it is entered from (place_side_doors()).
				if side >= 0 and layout.door_only(outside, side) == space:
					portal["look"] = "door"
			if str(portal["look"]) == "none" and not bool(portal["front"]):
				portal["look"] = drawn_look(layout, record, portal, hand_of.get(key, {}))
			if hand_of.has(key):
				portal["evidence"] = str((hand_of[key] as Dictionary).get("evidence", ""))
			found.append(portal)
		found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			if bool(a["front"]) != bool(b["front"]):
				return bool(a["front"])
			return "%s|%s" % [a["room"], a["dir"]] < "%s|%s" % [b["room"], b["dir"]])
		layout.doors.portals[space] = found
	# By the room outside each, the spaces as placed (`only`: listed again over the others as they were).
	layout.doors.portals_from.clear()
	for space: StringName in layout.frames.spaces:
		for portal: Dictionary in layout.portals_of(space):
			layout.doors.add_portal_from(portal)

## The main way's key in the entry describe() and place() read (`merged`), where the hand states no `front` of its own but keys a
## Portal by the way the space's main way resolved to (`main_room` `direction`; either spelling of the room, "mume:ID" or the
## room's number): that Portal is the front's, so SpaceSchema.front_said() reads its place, size and look for the layout, the
## edge's `hand_front` and the bake, and SpaceSchema.said_ways() takes it for no other way. FIX.665: the hut at Overgrown Track
## 12861, whose hand Portal `mume:8914264 south` was read as a side way, stood by the rule in the camp's cell, under its land.
## In place.
static func merged_front(layout: MapLayout, merged: Dictionary, hand_front: bool, main_room: String, direction: String) -> void:
	if hand_front or main_room.is_empty() or direction.is_empty() or not merged.get("portals") is Dictionary:
		return
	var keys: Array = (merged["portals"] as Dictionary).keys()
	keys.sort()
	for key: Variant in keys:
		var way: PackedStringArray = SpaceIds.way_of(str(key))
		if way[1] == direction and not way[0].is_empty() and SpaceNesting.resolve_key(layout, way[0]) == main_room:
			merged["front"] = str(key)
			return

## What a hand stated of a horizontal way in's drawn front (the bake's building front, bake/building_fronts.py reads it off the
## edge's portal), in units of the room `dims` (cells) it is entered from across its side `direction`: `at` the model's middle round
## the room's middle (Vector2, or null where the hand said none), `size` its footprint in the frame's x and y (Vector2, or null).
## {"along": units along the side from its middle (east along a north or south side, north along an east or west one), "width",
## "depth": units across and deep}; a size is a model's only where both its axes are under a cell (decided by Fable, 2026-11-14: a cell
## or more is a footprint the place stands in, read as the kind's own size). No `inside`: every front stands outside its doorway, and
## inside its room only by the bake's last resort (the user, 2026-11-28, ADR 0163: "Same rule as the rest"; the bake refuses a hand's).
static func hand_front(direction: String, _dims: Vector2, at: Variant, size: Variant) -> Dictionary:
	var side: int = MapLayout.HORIZONTAL.find(direction)
	var out: Dictionary = {}
	if side < 0:
		return out
	var normal := Vector2(Grid.OFFSETS[side].x, Grid.OFFSETS[side].y)
	var across_x: bool = is_zero_approx(normal.x)
	if at is Vector2:
		var middle: Vector2 = at
		out["along"] = snappedf(middle.x if across_x else middle.y, 0.01)
	if size is Vector2:
		var box: Vector2 = size
		var width: float = box.x if across_x else box.y
		var depth: float = box.y if across_x else box.x
		if width > 0.0 and depth > 0.0 and width < Grid.SIZE and depth < Grid.SIZE:
			out["width"] = snappedf(width, 0.01)
			out["depth"] = snappedf(depth, 0.01)
	return out

## How a way in with no model of its own is drawn (FEAT.83 step 8, DESIGN 2.8): every way in is, but where nothing is
## drawn on purpose. A way up or down is the room's own stair (RoomWays), "stairwell"; a way into a miniature is walked
## in place, through its window's edge, and a way from a room under a roof or under rock or in water is that room's own
## doorway or opening (place_side_doors()), both "door". "none" stays for a hidden place and a hand's plain way in (a
## crack, a path: docs/tasks/archive/height-field/entrances.md), not from open water: that has the waymark side door
## (WATER_GROUNDS), and where none could stand (the side is taken) it is "none" like any ground's, never a room's door.
static func drawn_look(layout: MapLayout, record: Dictionary, portal: Dictionary, hand: Dictionary) -> String:
	var from_water: bool = layout.terrain_of(str(portal["room"])) in WATER_GROUNDS
	if str(record.get("display", "")) == "hidden" or (not hand.is_empty() and OverlaySchema.entrance_display(hand) == "plain" and not from_water):
		return "none"
	if str(portal["dir"]) in MapLayout.VERTICAL:
		return "stairwell"
	if str(record.get("display", "")) == "miniature" or not layout.terrain_of(str(portal["room"])) in SIDE_DOOR_GROUNDS:
		return "door"
	return "none"

## How a space's front Portal is drawn today, from its record: a miniature's window, a legend's home's door, nothing
## where it is hidden or a hand wants nothing at its way in (`outside`: "none"), a stairwell for an instance entered up
## or down, else an instance's entrance model.
static func front_look(record: Dictionary) -> String:
	var display: String = str(record.get("display", ""))
	if display == "miniature":
		return "window"
	if display == LayoutPlacement.LEGEND_HOME:
		return "door"
	if display == "hidden" or str(record.get("outside", "")) == "none":
		return "none"
	return "stairwell" if not front_stair(record).is_empty() else "model"


## A rules' space that a hand's own space stands in for gives way to it: one entered from the same
## front room into the same room, or holding nearly the same rooms (four fifths of each other's). The
## hand made Elostirion a tower of ten rooms before the rules found its patch, for one. A hand's own is
## one no rule found, or one whose rooms the hand lists under a rules' id (SpaceSchema.hand_picks_rooms()):
## the orc outpost of MAPEDIT.1012, twelve rooms entered east from Smelly Plains 9096 under the flooded
## tunnel's id, lost its fortress to the rules' tower found later at the same door (FIX.593). So does a rules'
## space whose every room a hand's line adds to its own (`add`): MAPEDIT.414's Ruined Crypt lost the two caves it
## added to a two-room cave the rules found in them (FIX.593). The hand's
## positions made in the rules' space are applied in the hand's (repoint_superseded()).
static func give_way(layout: MapLayout, candidates: Array[Dictionary]) -> Array[Dictionary]:
	layout.repointed_positions.clear()
	var by_door: Dictionary[String, StringName] = {}
	var hand_of: Dictionary[String, StringName] = {}
	var sizes: Dictionary[StringName, int] = {}
	for record: Dictionary in candidates:
		if not (record["found"] as Dictionary).is_empty() and not SpaceSchema.hand_picks_rooms(record["hand"]):
			continue
		by_door["%s>%s" % [front_room(record), front_into(record)]] = record["id"]
		sizes[record["id"]] = (record["claimed"] as Array).size()
		for room: String in record["claimed"]:
			hand_of[room] = record["id"]
	# The rooms a hand's line `add`s to its space, by that space: a rules' space found only among them gives way too.
	var added_to: Dictionary[String, StringName] = {}
	for record: Dictionary in candidates:
		for key: Variant in ((record["hand"] as Dictionary).get("add", []) as Array):
			added_to[SpaceNesting.resolve_key(layout, str(key))] = record["id"]
	if sizes.is_empty() and added_to.is_empty():
		return candidates
	var kept: Array[Dictionary] = []
	for record: Dictionary in candidates:
		if (record["found"] as Dictionary).is_empty() or not (record["hand"] as Dictionary).is_empty():
			kept.append(record)
			continue
		var instead: StringName = by_door.get("%s>%s" % [front_room(record), front_into(record)], &"")
		if instead.is_empty():
			var shared: Dictionary[StringName, int] = {}
			for room: String in record["claimed"]:
				if hand_of.has(room):
					shared[hand_of[room]] = shared.get(hand_of[room], 0) + 1
			var size: int = (record["claimed"] as Array).size()
			for other: StringName in shared:
				if shared[other] >= layout.settings.give_way * size and shared[other] >= layout.settings.give_way * sizes[other]:
					instead = other
		var owner: StringName = added_to.get(str((record["claimed"] as Array)[0]), &"") if not (record["claimed"] as Array).is_empty() else &""
		if instead.is_empty() and not owner.is_empty() and (record["claimed"] as Array).all(func(room: String) -> bool: return added_to.get(room, &"") == owner):
			instead = owner
		if instead.is_empty():
			kept.append(record)
		else:
			layout.superseded[record["id"]] = instead
	repoint_superseded(layout)
	return kept

## Points the hand's positions and sizes that name a rules' space given way to (`superseded`) at the
## hand's space that stands in for it, in the layout's own copy of them: the overlay is left as it is,
## and each line is listed in `repointed_positions`. A space's id is its door room's key, so a hand's space
## made at the same door under another id, or one that took over the rules' rooms, would otherwise leave
## every position made in the rules' space unapplied.
static func repoint_superseded(layout: MapLayout) -> void:
	if layout.superseded.is_empty() or layout.places.hand.is_empty():
		return
	var copied: bool = false
	var keys: Array = layout.places.hand.keys()
	keys.sort()
	for key: Variant in keys:
		var entry: Variant = layout.places.hand[key]
		if not entry is Dictionary:
			continue
		# Its place and size in a space are its `local`'s (SpaceSchema.place_in(), size_frame()).
		var local: Variant = (entry as Dictionary).get("local")
		var local_space := StringName(str((local as Dictionary).get("space", ""))) if local is Dictionary else &""
		if not layout.superseded.has(local_space):
			continue
		if not copied:
			# The caller's dictionary stays as it was given.
			layout.places.hand = layout.places.hand.duplicate()
			copied = true
		var moved: Dictionary = (entry as Dictionary).duplicate(true)
		SpaceSchema.repoint_room(moved, str(local_space), str(layout.superseded[local_space]))
		if SpaceSchema.place_in(entry, str(local_space)).has("at"):
			layout.repointed_positions.append({"room": str(key), "field": "local", "from": str(local_space), "to": str(layout.superseded[local_space])})
		if SpaceSchema.size_frame(entry) == str(local_space):
			layout.repointed_positions.append({"room": str(key), "field": "size", "from": str(local_space), "to": str(layout.superseded[local_space])})
		layout.places.hand[key] = moved

## The rules' spaces (SpaceRules.entries, from a run and from found.json alike, overlay schema 4: `front`, `frame`, `into`)
## as resolve_entry() reads them: shallow copies, so that `entries` is left as it was (a session's memory may hold it).
static func rules_entries(entries: Dictionary[StringName, Dictionary]) -> Dictionary[StringName, Dictionary]:
	var result: Dictionary[StringName, Dictionary] = {}
	for id: StringName in entries:
		result[id] = entries[id].duplicate()
	return result

## One space before it is settled among the others: the hand's entry `entry` laid over what the rules
## found under the same id, `found` ({} where they found nothing): the rooms it names or its rule
## finds, less those taken out by hand, its front room, the side of the front room it lies on or the way up
## or down it is entered by, and its entrance. {} for an entry that was turned down or cannot be used,
## with a warning for the second.
static func resolve_entry(layout: MapLayout, id: StringName, entry: Dictionary, found: Dictionary = {}) -> Dictionary:
	# A layer's "auto" for the display, the icon or the scale leaves it to the fit and the rooms, whatever
	# a layer under it says: the field is taken as not said at all, and describe() and place() never see it.
	entry = OverlaySchema.without_auto(entry)
	if SpaceIds.is_rejected(entry):
		# A hand's own space turned down as well as a rules' one: a position made in either is dead for the
		# same reason (frame_reason()).
		layout.rejected.append(id)
		return {}
	var claimed: Dictionary[String, bool] = {}
	var rule: String = str(entry.get("rule", ""))
	var seed: String = ""
	# The hand says which rooms it holds where it names a rule or its rooms; otherwise the rules do.
	var by_hand: bool = found.is_empty() or SpaceSchema.hand_picks_rooms(entry)
	var members: Array[String] = []
	if not rule.is_empty():
		if not rule in MapLayout.RULES:
			layout.warnings.append("Space %s: unknown rule %s" % [id, rule])
			return {}
		seed = SpaceNesting.resolve_key(layout, str(entry.get("seed", "")))
		if seed.is_empty():
			layout.warnings.append("Space %s: its seed %s is not in this map" % [id, entry.get("seed", "")])
			return {}
		for room: String in displaced_patch(layout, seed):
			claimed[room] = true
	if not by_hand:
		rule = str(found.get("rule", ""))
		for room: String in found.get("members", []):
			claimed[room] = true
	var changed: bool = by_hand
	for field: String in ["rooms", "add"]:
		for key: Variant in entry.get(field, []):
			var room: String = SpaceNesting.resolve_key(layout, str(key))
			if room.is_empty():
				layout.warnings.append("Space %s names room %s, which this map lacks" % [id, key])
				continue
			claimed[room] = true
			changed = true
	for key: Variant in entry.get("remove", []):
		claimed.erase(SpaceNesting.resolve_key(layout, str(key)))
		changed = true
	if claimed.is_empty():
		layout.warnings.append("Space %s has no rooms in this map" % id)
		return {}
	# The main way (overlay schema 4, SpaceSchema): the hand's `front` over the rules', "<outside room> <direction>". The
	# room inside: the hand's `into` with its front, else the rules' room inside where their front is the one (their
	# `into`, else from the map: SpaceIds.room_inside()); else worked out below from the map.
	var cell_of: Callable = func(room: String) -> Variant: return layout.mmapper_cell(room) if layout.rooms.has(room) else null
	var hand_front: bool = entry.get("front") is String and not str(entry["front"]).is_empty()
	var found_front: String = str(found["front"]) if found.get("front") is String else ""
	var found_targets: Callable = func(room: String, direction: String) -> Array:
		return ExitRule.of_room(layout.rooms, room, direction) if layout.rooms.has(room) else []
	# What the rules' records say the space is entered at: the room inside their front, or the room that stands for a
	# space they enter from nowhere.
	var found_inside: String = "" if found.is_empty() else SpaceIds.room_inside(found, found_targets, cell_of)
	var said_way: PackedStringArray = SpaceIds.way_of(str(entry["front"]) if hand_front else found_front)
	var inside_said: bool = (hand_front and entry.get("into") is String) or (not hand_front and not found_front.is_empty())
	var inside: String = (str(entry["into"]) if entry.get("into") is String else "") if hand_front else (found_inside if not found_front.is_empty() else "")
	# The frame's base cell (FEAT.83: seeded from the room the way led into), which picks that room again among the
	# rooms the way leads to where a file names no room inside.
	var base: Variant = SpaceIds.base_of(entry.get("frame", found.get("frame") if not hand_front else null))
	var main_room: String = SpaceNesting.resolve_key(layout, said_way[0])
	var said_side: String = said_way[1]
	var side: int = MapLayout.HORIZONTAL.find(said_side)
	var way: String = said_side if said_side in MapLayout.VERTICAL else ""
	var entrance: String = SpaceNesting.resolve_key(layout, inside)
	# The room a way out only leads back from (below): the room inside, but not the room the frame is seeded from.
	var way_out_only: bool = false
	# Whether its records give it a way in at all: a space that has one keeps having one while any way leads into its
	# rooms, whatever became of the rooms that way was taken from or led into (settle_front()).
	var entered: bool = not said_way[0].is_empty()
	if entered and main_room.is_empty():
		layout.warnings.append("Space %s: the room %s it was entered from is not in this map" % [id, said_way[0]])
	if not main_room.is_empty():
		if claimed.has(main_room):
			layout.warnings.append("Space %s: its front room %s is one of its own rooms" % [id, main_room])
			return {}
		if entrance.is_empty():
			var directions: Array[String] = []
			if side >= 0 or not way.is_empty():
				directions.append(said_side)
			else:
				directions.assign(MapLayout.HORIZONTAL + MapLayout.VERTICAL)
			for direction: String in directions:
				var targets: Array[String] = ExitRule.of_room(layout.rooms, main_room, direction)
				# A record that names no room inside (schema 4's front, SpaceSchema): the one the way leads to on the frame's
				# base cell, else the member there (a way out only), else the first (SpaceIds.way_into(), as found.json's).
				if base != null and entrance.is_empty() and not inside_said and (side >= 0 or not way.is_empty()):
					var ordered: Array = claimed.keys()
					ordered.sort_custom(func(a: String, b: String) -> bool: return int(a) < int(b))
					entrance = SpaceIds.way_into(targets, claimed, ordered, base, cell_of)
				for target: String in targets:
					if entrance.is_empty() and claimed.has(target):
						entrance = target
						if side < 0 and way.is_empty():
							side = MapLayout.HORIZONTAL.find(direction)
							way = direction if direction in MapLayout.VERTICAL else ""
			# A said way the front room has no exit for is a way out only: the room inside is the member whose way back
			# leads to the front room (FIX.593: Dol Guldur's Tunnel Opening 115837 south to Naked Hillside 116022, which
			# has no way north; the broken road's Terminal Moraine 119323 down to Mountain Pass 119099, no way up).
			if entrance.is_empty() and not inside_said and not said_side.is_empty() and ExitRule.of_room(layout.rooms, main_room, said_side).is_empty():
				var back: String = MapPresentation.opposite(said_side)
				var ordered: Array = claimed.keys()
				ordered.sort_custom(func(a: String, b: String) -> bool: return int(a) < int(b))
				for room: String in ordered:
					if main_room in ExitRule.of_room(layout.rooms, room, back):
						entrance = room
						way_out_only = true
						break
		if side < 0 and way.is_empty():
			for direction: String in MapLayout.HORIZONTAL + MapLayout.VERTICAL:
				if entrance in ExitRule.of_room(layout.rooms, main_room, direction):
					side = MapLayout.HORIZONTAL.find(direction)
					way = direction if direction in MapLayout.VERTICAL else ""
					break
		if side < 0 and way.is_empty() and not entrance.is_empty():
			# Only a way out of the space leads to the front room: the front room stands across its opposite.
			for direction: String in MapLayout.HORIZONTAL + MapLayout.VERTICAL:
				if main_room in ExitRule.of_room(layout.rooms, entrance, direction):
					var back: String = MapPresentation.opposite(direction)
					side = MapLayout.HORIZONTAL.find(back)
					way = back if back in MapLayout.VERTICAL else ""
					break
		if side < 0 and way.is_empty():
			layout.warnings.append("Space %s: no side of its front room leads in; taken as north" % id)
			side = 1
		# A rules' front room across a side its room has no exit on at all is a way out only: nothing is drawn there, and
		# the space is entered by its first way that does lead in (MAPEDIT.83, the user, 2026-10-21: "Remove the instance
		# 'entrance', its a one way out. This may be a general rule btw", applied to the rules' front rooms only). A hand's
		# front room stays as it is said, and so does one whose side has an exit that leads elsewhere.
		if not hand_front and side >= 0 and not (layout.rooms[main_room]["exits"] as Dictionary).has(MapLayout.HORIZONTAL[side]):
			var way_in: Array = way_in_of(layout, claimed)
			if not way_in.is_empty():
				main_room = way_in[0]
				side = MapLayout.HORIZONTAL.find(way_in[1])
				way = way_in[1] if way_in[1] in MapLayout.VERTICAL else ""
				entrance = way_in[2]
	members.assign(claimed.keys())
	if changed:
		members.sort_custom(func(a: String, b: String) -> bool: return int(a) < int(b))
	if entrance.is_empty() and main_room.is_empty():
		var shown_by: String = found_inside if found_front.is_empty() else ""
		entrance = shown_by if claimed.has(shown_by) else members[0]
	# The room its frame is seeded from where no layer stores the frame's numbers (LayoutPlacement.frame_numbers()).
	# A way out only leads into no room: the frame is seeded from the first way that does lead in, as it was before the
	# way out was read (settle_front()), so that the hand's places made in it hold.
	var way_in: Array = way_in_of(layout, claimed) if way_out_only else []
	var frame_seed: String = str(way_in[2]) if way_in.size() > 2 else entrance
	if not claimed.has(entrance):
		# The room its way in led into is none of its rooms now (taken out, or gone from the map): the space stays, entered
		# by another way (settle_front()).
		entrance = ""
	# What describe() and place() read: the rules' say, with the hand's over it.
	var merged: Dictionary = {}
	# `frame`: a stored space's frame numbers (found.json of schema 4, FEAT.83), read by LayoutPlacement.frame_numbers();
	# `number`: its stored number (FEAT.106, SpaceSchema.number_of()), a hand's own over it.
	for field: String in ["name", "family", "icon", "evidence", "origin", "frame", "number"]:
		if found.has(field):
			merged[field] = found[field]
	# A hand's front room lays the space out anew: the rules' frame was seeded from their own way in.
	if hand_front and not entry.has("frame"):
		merged.erase("frame")
	MapOverlay.merge_patch(merged, entry)
	var direction: String = "" if main_room.is_empty() else (way if not way.is_empty() else (MapLayout.HORIZONTAL[side] if side >= 0 else ""))
	merged_front(layout, merged, hand_front, main_room, direction)
	return {"id": id, "family": str(merged.get("family", "")), "entry": merged, "hand": entry, "found": found, "claimed": members,
		"front": {"room": main_room, "dir": direction, "to": entrance}, "entered": entered, "frame_seed": frame_seed,
		"rule": rule, "seed": seed, "origin": str(merged.get("origin", "hand")), "evidence": str(merged.get("evidence", ""))}

## A space record's main way (`front`, MapLayout.front_way()): the room outside it is entered from ("" for a space
## entered from nowhere), the side of that room the way leaves by (-1 for a way up or down, or none), the way up or down
## ("" for a way across a side), and the room inside it comes to (the room that stands for a space entered from nowhere).
## "", -1, "" and "" for {} (no such space).
static func front_room(record: Dictionary) -> String:
	return str((record.get("front", {}) as Dictionary).get("room", ""))

static func front_side(record: Dictionary) -> int:
	return MapLayout.HORIZONTAL.find(str((record.get("front", {}) as Dictionary).get("dir", "")))

static func front_stair(record: Dictionary) -> String:
	var direction: String = str((record.get("front", {}) as Dictionary).get("dir", ""))
	return direction if direction in MapLayout.VERTICAL else ""

static func front_into(record: Dictionary) -> String:
	return str((record.get("front", {}) as Dictionary).get("to", ""))

## Settles a space's main way once the spaces hold their rooms (`holder`, room -> space; MapLayout.apply_spaces()): the
## way its records name (resolve_entry(): the rules' front room, a hand's over it) where it still leads into a room the
## space holds; else the first way that does (way_in_of()); else none, the space drawn only from inside. A room the way
## was taken from or led into that left the space, went to a smaller one or is gone from the map takes the way with it,
## never the space (FEAT.83, the user's decision A: "This room should be possible to delete right after the space with
## it was created. Delete, remove, move - anything."). Sets the record's `front` (front_room() and the rest;
## MapLayout.front_way()); false for a space left with no room of its own, which is dropped.
static func settle_front(layout: MapLayout, record: Dictionary, holder: Dictionary[String, StringName]) -> bool:
	var own: Array = record["members"]
	if own.is_empty():
		layout.warnings.append("Space %s: every room it names is a smaller space's" % record["id"])
		return false
	# Settled from what the records said each time the spaces are settled again, not from the last settling.
	if not record.has("said_front"):
		record["said_front"] = (record["front"] as Dictionary).duplicate()
	var said: Dictionary = record["said_front"]
	record["front"] = said.duplicate()
	if holder.get(str(said["to"]), &"") == record["id"] and (not str(said["room"]).is_empty() or not bool(record.get("entered", false))):
		return true
	if not bool(record.get("entered", false)):
		# Entered from nowhere by its records: one of its rooms stands for it where one is asked for.
		record["front"]["to"] = own[0]
		return true
	var held: Dictionary[String, bool] = {}
	for room: String in own:
		held[room] = true
	var way: Array = way_in_of(layout, held)
	var was: String = "%s %s" % [said["room"], said["dir"]]
	if way.is_empty():
		layout.warnings.append("Space %s: its way in (%s) leads into none of its rooms now, and no other way does; drawn only from inside" % [record["id"], was])
		record["front"] = {"room": "", "dir": "", "to": own[0]}
		return true
	layout.warnings.append("Space %s: its way in (%s) leads into none of its rooms now; entered by %s %s" % [record["id"], was, way[0], way[1]])
	record["front"] = {"room": way[0], "dir": str(way[1]), "to": way[2]}
	return true

## The space a space is drawn in (FEAT.83, docs/tasks/archive/space-model/DESIGN.md 2.5): the `parent` a hand stored ("" the
## world), where that space is laid out; else derived from its main way (settle_front()), the space holding the room it
## is entered from, as before; the world for a space entered from nowhere.
static func parent_of(layout: MapLayout, record: Dictionary, holder: Dictionary[String, StringName], by_id: Dictionary[StringName, Dictionary]) -> StringName:
	var hand: Dictionary = record["hand"]
	if hand.get("parent") is String:
		var stored := StringName(str(hand["parent"]))
		if stored.is_empty():
			return MapLayout.WORLD
		if by_id.has(stored) and stored != record["id"]:
			return stored
		layout.warnings.append("Space %s: its parent %s is laid out nowhere; nested by its way in" % [record["id"], stored])
	var main_room: String = front_room(record)
	return holder.get(main_room, MapLayout.WORLD) if not main_room.is_empty() else MapLayout.WORLD

## The first way into the rooms `claimed` from a room outside them that really leads in, as [that room, direction, the
## room it leads into]: across a side before a way up or down, then by the lower room id outside, then the direction
## (resolve_entry(), for a rules' front room that is a way out only). A way in with no way back counts (MapLayout._incoming,
## as SpaceNesting.crossings_of() reads it). Empty where none leads in.
static func way_in_of(layout: MapLayout, claimed: Dictionary[String, bool]) -> Array:
	layout.build_incoming()
	var outside: Dictionary[String, bool] = {}
	for room: String in claimed:
		for source: String in layout.frames.incoming.get(room, []):
			if not claimed.has(source):
				outside[source] = true
	var rooms: Array[String] = outside.keys()
	rooms.sort_custom(func(a: String, b: String) -> bool: return int(a) < int(b))
	for directions: Array in [MapLayout.HORIZONTAL, MapLayout.VERTICAL]:
		for room: String in rooms:
			for direction: String in directions:
				for target: String in ExitRule.of_room(layout.rooms, room, direction):
					if claimed.has(target):
						return [room, direction, target]
	return []

## The displaced rule from one seed, for a hand's entry that names it: the rooms joined to `seed` by
## exits in the six directions, either way, that span fewer than DISPLACED_CUT cells measured as
## |dx| + |dy| + |dz|, as SpaceRules cuts the whole map. A place MMapper drew away from where it
## stands and tied back with long exits comes out whole; in adra.xml, from the Old East Road inside
## Bree's east gate, that is Bree's 191 rooms. (Measured as the larger of |dx| and |dy|, as phase 1
## did, a diagonal exit of 7 and 6 cells was short, and the map came apart into 104 patches rather
## than the 174 the survey counted.)
static func displaced_patch(layout: MapLayout, seed: String, cut: int = -1) -> Array[String]:
	if cut < 0:
		cut = layout.settings.space_cut
	var seen: Dictionary[String, bool] = {seed: true}
	var queue: Array[String] = [seed]
	var head: int = 0
	while true:
		while head < queue.size():
			var room: String = queue[head]
			head += 1
			var here: Vector3i = layout.mmapper_cell(room)
			for direction: String in layout.rooms[room]["exits"]:
				if not direction in MapLayout.HORIZONTAL and not direction in MapLayout.VERTICAL:
					continue
				for other: String in ExitRule.of_room(layout.rooms, room, direction):
					if seen.has(other):
						continue
					var there: Vector3i = layout.mmapper_cell(other)
					if absi(there.x - here.x) + absi(there.y - here.y) + absi(there.z - here.z) >= cut:
						continue
					seen[other] = true
					queue.append(other)
		# The rooms that lead in by a short exit of their own with none back: they can only stand
		# within `cut` cells of the patch, so only the cells round it are looked in, not the map.
		var joining: Array[String] = sources_near(layout, seen, cut)
		if joining.is_empty():
			break
		for room: String in joining:
			seen[room] = true
			queue.append(room)
	return queue

## The rooms outside `found` that have a short exit into it, found by looking in the cells within
## `cut` of it on every level of the map.
static func sources_near(layout: MapLayout, found: Dictionary[String, bool], cut: int) -> Array[String]:
	var low := Vector2i(1 << 30, 1 << 30)
	var high := -low
	for room: String in found:
		var cell: Vector3i = layout.mmapper_cell(room)
		low = low.min(Vector2i(cell.x, cell.y))
		high = high.max(Vector2i(cell.x, cell.y))
	if layout.frames.levels_rooms != layout.rooms.size():
		var seen_levels: Dictionary[int, bool] = {}
		for cell: Vector3i in layout.cells:
			seen_levels[cell.z] = true
		layout.frames.levels.assign(seen_levels.keys())
		layout.frames.levels_rooms = layout.rooms.size()
	var joining: Array[String] = []
	for z: int in layout.frames.levels:
		for y: int in range(low.y - cut + 1, high.y + cut):
			for x: int in range(low.x - cut + 1, high.x + cut):
				for source: String in layout.cells.get(Vector3i(x, y, z), []):
					if found.has(source) or source in joining:
						continue
					for direction: String in layout.rooms[source]["exits"]:
						if not direction in MapLayout.HORIZONTAL and not direction in MapLayout.VERTICAL:
							continue
						var leads: bool = false
						for target: String in ExitRule.of_room(layout.rooms, source, direction):
							var there: Vector3i = layout.mmapper_cell(target)
							if found.has(target) and absi(there.x - x) + absi(there.y - y) + absi(there.z - z) < cut:
								leads = true
						if leads:
							joining.append(source)
							break
	return joining
