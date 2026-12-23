extends RefCounted

const MIN_STREETS: int = 3
const WINDOW: int = 5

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
				if not reloaded:
					window.reload_visuals(true)
					reloaded = true
				windows += 1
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

static func features(map: MapCatalogue, members: Dictionary) -> Dictionary:
	var layout: MapLayout = map.layout
	var found: Dictionary = {"feet": 0, "long": 0, "doors": 0}
	for id: String in members:
		var pieces: bool = not MapLayout.unit_room(layout, id)
		for side: int in range(4):
			if "DOOR" in (map.exits_of(id).get(Grid.SIDES[side], {}) as Dictionary).get("flags", []):
				found["doors"] += 1
			pieces = pieces or layout.beside(id, side).size() > 1
		found["long"] += 1 if pieces else 0
		var claims: Dictionary = SpaceRead.footprints(layout, layout.frame_of(id))
		for cell: Vector3i in RectIndex.rect_cells(layout.rect_of(id).grow(1.0), layout.cell_of(id).z):
			var claim: Variant = claims.get(cell)
			if claim != null and layout.miniature_space(StringName(str(claim))) and layout.space_of(id) != StringName(str(claim)):
				found["feet"] += 1
				break
	return found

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

static func clusters(map: MapCatalogue, overlay: MapOverlay) -> Array:
	var layout: MapLayout = map.layout
	var built: Dictionary = {}
	for id: String in map.rooms:
		if map.drawn(id) and MapPresentation.built_room(map, overlay, id, layout) and not MapPresentation.in_rock(map, overlay, id):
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

static func name_of(map: MapCatalogue, members: Dictionary) -> String:
	var lowest: int = -1
	for id: String in members:
		if map.field(id, "terrain", "") == "CITY" and (lowest < 0 or int(id) < lowest):
			lowest = int(id)
	return "%d:%s" % [lowest, str((map.rooms[str(lowest)] as Dictionary).get("name", "?"))]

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
			if Settlements.palisade_inner(map, app.overlay, id, side, layout):
				continue
			if closed_from(app, across, back, id) or onto_water(app, id, side) or modelled_open(app, id, side, across) \
					or not open_by_rule(app, id, side, across).is_empty():
				continue
			found.append([side, across])
			continue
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

const STATED_OPEN_BY: Array[String] = ["waterfront", "bridge", "bank", "palisade", "hand"]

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

static func walled(app: Node, id: String) -> bool:
	var map: MapCatalogue = app.catalogue
	return map.drawn(id) and not map.layout.deathtrap(id) and not MapPresentation.in_rock(map, app.overlay, id) \
		and (map.field(id, "terrain", "") == "CITY" or MapPresentation.is_indoor(map, app.overlay, id))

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

static func onto_water(app: Node, id: String, side: int) -> bool:
	return bool(MapPresentation.boundary(app.catalogue, app.overlay, id, side).get("sea", false))

static var _walked: Dictionary = {}

static func walked(id: String, side: int) -> bool:
	if _walked.is_empty():
		_walked[""] = false
		var path: String = BakeFolder.folder().path_join(BakeFolder.SIDE_WAYS)
		if FileAccess.file_exists(path):
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_bytes(path).decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP).get_string_from_utf8())
			for row: Variant in (parsed as Dictionary).get("ways", []) if parsed is Dictionary else []:
				for face: String in str((row as Array)[0]).split("|", false):
					_walked[face] = true
	return _walked.has("%s:%s" % [id, Grid.SIDES[side]])

static func corridors_read() -> bool:
	walked("", 0)
	return _walked.size() > 1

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
