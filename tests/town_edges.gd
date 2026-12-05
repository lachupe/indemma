extends RefCounted
## Per town, the sides of its rooms with no way out that the built window leaves with nothing standing on them
## (TODO FIX.57, "every town's outer edge closed"), and the doors of its rooms built as a free door, a doorway in a
## short piece of wall with the side open either side of it (RoomSides.lone_door(), TODO FIX.65). Used by
## tests/town_sides_smoke.gd.
##
## A town is a cluster of town rooms (MapPresentation.built_room(): CITY or INDOORS, or indoors by the sky rule) joined
## by their ways and by standing side by side, with at least MIN_STREETS CITY rooms. Every room of it is built in the
## window (MapWindow, radius WINDOW cells round a room not built yet, built whole) and each side of it read as built: a whole side
## (MapRoomView.boundary_styles) or each piece of a long side (MapRoomView.long_sides). A side is open when it has no
## way out and no door, its own copy is "none", and so is the copy of the room across it where one stands there
## (the window shows one of the two, MapWindow.update_owners()). Each open side is counted by what is across it:
## another room of the town, a room not of the town, or nobody. A sea edge (FIX.69(a)) is open onto the water by
## design and not counted.

const MIN_STREETS: int = 3
## The window's radius while the towns are built: 5 since 2026-10-08, 16 before. A town in an instance's frame is built
## whole whatever the radius; a town of the world's is a few cells across, and a window of 33 by 33 cells built whole
## round each of its rooms was a thousand rooms of land a time (47 s for the 26 rooms of the Elven Village).
const WINDOW: int = 5

## {"towns": {label: {"town": n, "other": n, "none": n, "rooms": n, "sides": [..]}}, "lines": [..], "total": n,
##  "lone": [room side, ..], "unsettled": [room, ..]}. `each` is called after every window built whole, for whoever
## measures something else in it (tests/roof_fit.gd's lids, tests/wall_stretch.gd).
static func count(test: SceneTree, app: Node, each: Callable = Callable()) -> Dictionary:
	var map: MapCatalogue = app.catalogue
	var overlay: MapOverlay = app.overlay
	var layout: MapLayout = map.layout
	var towns: Array = clusters(map, overlay)
	var window: Variant = app.window
	var old_radius: int = window.radius
	window.radius = WINDOW
	var result: Dictionary = {}
	var lines: Array[String] = []
	var total: int = 0
	var lone: Array[String] = []
	# The rooms whose window was not whole within two minutes: a failure of the test's (town_sides_smoke checks it).
	var unsettled: Array[String] = []
	var support: Variant = test
	var reloaded: bool = false
	for members: Dictionary in towns:
		var label: String = name_of(map, members)
		var tally: Dictionary = {"town": 0, "other": 0, "none": 0, "rooms": members.size(), "sides": []}
		var done: Dictionary = {}
		var began: int = Time.get_ticks_msec()
		var windows: int = 0
		for id: String in members:
			if done.has(id):
				continue
			if window.view_of(id) == null:
				app.navigator.confirm_room(id, true)
				# Everything built before is let go of once, for the radius set above; after that the window keeps the
				# frames it leaves (MapWindow.cache), so a town's frame is built once however many of its houses and
				# storeys the body is put in after it. Until 2026-10-08 every move dropped them all and built the
				# town again (reload_visuals(true) each time).
				if not reloaded:
					window.reload_visuals(true)
					reloaded = true
				windows += 1
				# The window built whole before it is read (MapWindow.settle_now(), then the frames for what waits
				# on a worker). Until 2026-10-08 four frames were waited: a window of a town was then a room or two
				# built, the next room not built yet started it again, and 1,200 windows were begun for the 1,720
				# rooms (5 minutes). Read whole, a room's side is also read with the room across it built, as the
				# header says it is ("the window shows one of the two").
				window.settle_now()
				if not await support.await_frames_until(func() -> bool: return window.drawn_whole(), 120.0):
					unsettled.append(id)
				if each.is_valid():
					await each.call()
			for room: String in members:
				if done.has(room) or window.view_of(room) == null:
					continue
				done[room] = true
				lone.append_array(lone_doors(window.view_of(room)))
				for open: Array in open_sides(app, room):
					var across: Array = open[1]
					var kind: String = "none" if across.is_empty() else "town" if members.has(str(across[0])) else "other"
					tally[kind] += 1
					(tally["sides"] as Array).append("%s %s%s" % [room, Grid.SIDES[open[0]], "" if across.is_empty() else " " + str(across[0])])
		var open_count: int = int(tally["town"]) + int(tally["other"]) + int(tally["none"])
		total += open_count
		tally["built"] = done.size()
		result[label] = tally
		lines.append("Town %s (%d rooms, %d built): open no-exit sides %d (town|town %d, town|other %d, town|nobody %d) %s; %s; the body put in %d rooms, %.1f s"
			% [label, members.size(), done.size(), open_count, tally["town"], tally["other"], tally["none"],
				(tally["sides"] as Array).slice(0, 12), features(map, members), windows, (Time.get_ticks_msec() - began) / 1000.0])
	window.radius = old_radius
	lines.append("Towns: %d, open no-exit sides in all: %d" % [towns.size(), total])
	lines.append("Town doors built as a free door with the side open either side: %d %s" % [lone.size(), lone.slice(0, 12)])
	return {"towns": result, "lines": lines, "total": total, "lone": lone, "unsettled": unsettled}

## What a town has of the things the faults counted here came from, told from the map and the layout before anything
## is built: `feet`, its rooms beside a cell a miniature's footprint claims that they are no room of (FIX.57: a street
## facing the part of a house's footprint no room of it covers); `long`, its rooms larger or smaller than a cell or
## with more than one room across a side, whose sides are built in pieces; `doors`, its sides with a door (FIX.65).
static func features(map: MapCatalogue, members: Dictionary) -> Dictionary:
	var layout: MapLayout = map.layout
	var found: Dictionary = {"feet": 0, "long": 0, "doors": 0}
	for id: String in members:
		var pieces: bool = not RoomFacts.unit_room(layout, id)
		for side: int in range(4):
			if "DOOR" in (map.exits_of(id).get(Grid.SIDES[side], {}) as Dictionary).get("flags", []):
				found["doors"] += 1
			pieces = pieces or layout.beside(id, side).size() > 1
		found["long"] += 1 if pieces else 0
		var claims: Dictionary = SpaceNesting.footprints(layout, layout.frame_of(id))
		for cell: Vector3i in RectIndex.rect_cells(layout.rect_of(id).grow(1.0), layout.cell_of(id).z):
			var claim: Variant = claims.get(cell)
			if claim != null and layout.miniature_space(StringName(str(claim))) and layout.space_of(id) != StringName(str(claim)):
				found["feet"] += 1
				break
	return found

## The sides of a built room whose door is a free door (RoomSides.lone_door(), as RoomSides.build_side() asks it).
static func lone_doors(view: MapRoomView) -> Array[String]:
	var found: Array[String] = []
	for side: int in range(4):
		if not Grid.SIDES[side] in view.doors or not view.open_sides[side]:
			continue
		var step: Dictionary = view.side_steps[side] if side < view.side_steps.size() else {}
		var face: bool = bool(step.get("face", false)) and not bool(step.get("plinth", false))
		if RoomSides.lone_door(view, side, true, true, view.boundary_styles[side], face):
			found.append("%s %s" % [view.id, Grid.SIDES[side]])
	return found

## The town clusters, each a Dictionary of its room ids, largest first.
static func clusters(map: MapCatalogue, overlay: MapOverlay) -> Array:
	var layout: MapLayout = map.layout
	var built: Dictionary = {}
	for id: String in map.rooms:
		if map.drawn(id) and MapPresentation.built_room(map, overlay, id, layout) and not MapPresentation.in_rock(map, overlay, id):      # a room in the rock is a cave's (walled())
			built[id] = true
	var seen: Dictionary = {}
	var found: Array = []
	for start: String in built:
		if seen.has(start):
			continue
		var members: Dictionary = {}
		var queue: Array[String] = [start]
		seen[start] = true
		while not queue.is_empty():
			var id: String = queue.pop_back()
			members[id] = true
			var next: Array = []
			for direction: String in map.exits_of(id):
				next.append_array((map.exits_of(id)[direction] as Dictionary).get("outgoing", []))
			for side: int in range(4):
				next.append_array(layout.beside(id, side))
			for other: Variant in next:
				var key: String = str(other)
				if built.has(key) and not seen.has(key):
					seen[key] = true
					queue.append(key)
		var streets: int = 0
		for id: String in members:
			if map.field(id, "terrain", "") == "CITY":
				streets += 1
		if streets >= MIN_STREETS:
			found.append(members)
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.size() > b.size())
	return found

## A town's label: its lowest room id with that room's name.
static func name_of(map: MapCatalogue, members: Dictionary) -> String:
	var lowest: int = -1
	for id: String in members:
		if map.field(id, "terrain", "") == "CITY" and (lowest < 0 or int(id) < lowest):
			lowest = int(id)
	return "%d:%s" % [lowest, str((map.rooms[str(lowest)] as Dictionary).get("name", "?"))]

## The sides of a built room left open with no way out: [side, rooms across].
static func open_sides(app: Node, id: String) -> Array:
	var map: MapCatalogue = app.catalogue
	var layout: MapLayout = map.layout
	var window: Variant = app.window
	var view: MapRoomView = window.view_of(id)
	var found: Array = []
	for side: int in range(4):
		var entry: Dictionary = map.exits_of(id).get(Grid.SIDES[side], {})
		if MapPresentation.visible_exit(entry):
			continue
		var back: int = (side + 2) % 4
		var pieces: Array = view.long_sides[side]
		if pieces.is_empty():
			var across: Array = layout.beside(id, side)
			if view.boundary_styles[side] != "none" or view.open_sides[side] or Grid.SIDES[side] in view.doors:
				continue
			if view.bridge or walked(id, side):
				continue
			# Inside a palisaded settlement drawn as a miniature its ring stands on the footprint (FEAT.201): open up to it.
			if Settlements.palisade_inner(map, app.overlay, id, side, layout):
				continue
			if closed_from(app, across, back, id) or onto_water(app, id, side) or modelled_open(app, id, side, across) \
					or not open_by_rule(app, id, side, across).is_empty():
				continue
			found.append([side, across])
			continue
		# FIX.66b (381e5d7d2, 2026-10-13): the unused part of a partially occupied town cell is the frame's ground
		# (RoomSides.open_to_unclaimed()), open by design: Guild Street's (3896) south 218.5..219.0 since FIX.135 drew
		# the library in place (FIX.179). Such a piece is not a side left open.
		var gaps: Array[Vector2] = []
		if not view.indoor:
			gaps = SideGaps.runs(layout, id, side, map.drawn)
		for piece: Array in pieces:
			var boundary: Dictionary = piece[3]
			if str(boundary["kind"]) != "none" or bool(boundary["opening"]) or bool(boundary["door"]):
				continue
			var middle: float = ((piece[4] as Vector2).x + (piece[4] as Vector2).y) * 0.5
			if gaps.any(func(gap: Vector2) -> bool: return gap.x - 0.001 <= middle and middle <= gap.y + 0.001):
				continue
			var across: Array = window.across_piece(id, side, piece, layout.beside(id, side))
			if view.bridge or walked(id, side) or closed_from(app, across, back, id) or onto_water(app, id, side) \
					or modelled_open(app, id, side, across) or not open_by_rule(app, id, side, across).is_empty():
				continue
			found.append([side, across])
	return found

## Why a side with no way out stays open by a rule of the sides (FIX.597), not a town left open:
## - `open_by` that boundary() records for a closure the rules leave open with a stated reason (FIX.530's acceptance: a waterfront's
##   room, a bridge's deck, a river's bank, a palisade's ring);
## - no room on either side is a town's or a building's by the sky rule (walled(): FIX.530, Fable E1+E2, a building's wall needs a
##   roofed room): an INDOORS room the readings or its sky set under the open sky (a garden, a roofless storeroom, a cage in a yard)
##   is closed by what states a closure, as the open country is;
## - a deathtrap, which nobody draws (boundary() takes no side from it).
const STATED_OPEN_BY: Array[String] = ["waterfront", "bridge", "bank", "palisade"]

static func open_by_rule(app: Node, id: String, side: int, across: Array) -> String:
	var map: MapCatalogue = app.catalogue
	var told: Dictionary = MapPresentation.boundary(map, app.overlay, id, side, across if not across.is_empty() else null)
	if str(told.get("open_by", "")) in STATED_OPEN_BY:
		return str(told["open_by"])
	if map.layout.deathtrap(id) or (not across.is_empty() and across.all(func(other: Variant) -> bool: return map.layout.deathtrap(str(other)))):
		return "deathtrap"
	if not walled(app, id) and not across.any(func(other: Variant) -> bool: return walled(app, str(other))):
		return "open sky"
	return ""

## Whether room `id` is a town's or a building's as the sides' rules read it: a CITY room, or a room indoors by the sky rule
## (MapPresentation.is_indoor(), which reads the readings' environment and a deathtrap's sky); never a deathtrap, and never a room in
## the rock (MapPresentation.in_rock(): its own entry states its walls natural or hewn rock, as Gabil Felak's cavern halls 62-64 and 73,
## CITY by the map; its sides are the cave's rock whatever stands across, FIX.765), which is a cave's, not a town's.
static func walled(app: Node, id: String) -> bool:
	var map: MapCatalogue = app.catalogue
	return map.drawn(id) and not map.layout.deathtrap(id) and not MapPresentation.in_rock(map, app.overlay, id) \
		and (map.field(id, "terrain", "") == "CITY" or MapPresentation.is_indoor(map, app.overlay, id))

## Whether a hand states the side open (`boundaries` "none") on a room it draws as a house model of its own (`house_model`), this one or one
## across: MAPEDIT.323 (the user, 2026-11-04: Small Street's hobbit holes "should NOT be surrounded by the walls") stands the hole as a hill
## in the land, the model its one drawer; not a town's side left open.
static func modelled_open(app: Node, id: String, side: int, across: Array) -> bool:
	if hand_model_open(app, id, side):
		return true
	for other: Variant in across:
		if hand_model_open(app, str(other), (side + 2) % 4):
			return true
	return false

static func hand_model_open(app: Node, id: String, side: int) -> bool:
	var resolved: Dictionary = app.overlay.resolve(app.catalogue, id)
	return not str(resolved.get("house_model", "")).is_empty() \
		and str((resolved.get("boundaries", {}) as Dictionary).get(Grid.SIDES[side], "")) == "none"

## Whether the side is a sea edge (MapPresentation.boundary()'s `sea`, TODO FIX.69(a)): open onto the water by design, a
## quay's or a shore's (the Grey Havens' Grand Quay 1651 west), not a town left open onto the land.
static func onto_water(app: Node, id: String, side: int) -> bool:
	return bool(MapPresentation.boundary(app.catalogue, app.overlay, id, side).get("sea", false))

## Whether a way is walked through room `id`'s side `side`: the side stage held a corridor on its face (bake/side_frames.py ways_doc(),
## side_ways.json.gz `ways`, FIX.833 d: every flagged way's window), its own way's or another room's way in. A one-way in opens the side,
## whether its room stands across (a door's one-way) or not (FIX.834 batch 3: the way down off Tharbad's roof 11581 lands in the Old Tower
## Street 11541 through its south side, the Grocery 11537 moved half a cell off it, nobody across). The stage's own fact, read once; until
## 2026-12-04 the test listed the rooms across with an exit into `id` instead, and missed a way in from a room not beside it.
static var _walked: Dictionary = {}

static func walked(id: String, side: int) -> bool:
	if _walked.is_empty():
		_walked[""] = false   # read once, found or not
		var path: String = BakeFolder.named("side_ways.json.gz")
		if FileAccess.file_exists(path):
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_bytes(path).decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP).get_string_from_utf8())
			for row: Variant in (parsed as Dictionary).get("ways", []) if parsed is Dictionary else []:
				for face: String in str((row as Array)[0]).split("|", false):
					_walked[face] = true
	return _walked.has("%s:%s" % [id, Grid.SIDES[side]])

## Whether the side stage's corridors were read (walked()): a bake before FIX.833 d wrote none, and every way in would read as a side left open.
static func corridors_read() -> bool:
	walked("", 0)
	return _walked.size() > 1

## Whether a room across builds a closing piece of its own towards `id`.
static func closed_from(app: Node, across: Array, back: int, id: String) -> bool:
	for other: Variant in across:
		var view: MapRoomView = app.window.view_of(str(other))
		if view == null:
			continue
		var pieces: Array = view.long_sides[back]
		if pieces.is_empty():
			if view.boundary_styles[back] != "none" and not view.bridge:
				return true
			continue
		for piece: Array in pieces:
			if id in app.window.across_piece(view.id, back, piece, app.catalogue.layout.beside(view.id, back)) \
					and str((piece[3] as Dictionary)["kind"]) != "none":
				return true
	return false
