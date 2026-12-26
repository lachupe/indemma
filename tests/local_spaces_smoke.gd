# tier: nightly idle
extends "res://tests/local_spaces_base.gd"

const MapSource = preload("res://tests/map_source.gd")
const LayoutRules = preload("res://tests/layout_rules.gd")
const EDGE_STRIP: float = 2.0

func run() -> void:
	fast_rooms_off()
	var map_path: String = MapSource.require()
	if map_path.is_empty():
		end_test(1)
		return
	await real_map(map_path)
	print("Local spaces smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)


func real_map(map_path: String) -> void:
	var started: int = Time.get_ticks_msec()
	var world := MapCatalogue.new()
	check(world.load_map(map_path), world.error)
	if not world.error.is_empty(): return
	var every: Array = world.room_table.ids()
	lap("the map read")
	var identity_ids: Array = every
	identity(world, identity_ids, "the map")
	var sampled: int = 0
	for index: int in range(0, every.size(), 37):
		var id: String = every[index]
		var grid: Array[String] = []
		for room: String in world.neighborhood(id, 8, 100000):
			if room == id or not world.layout.deathtrap(room):
				grid.append(room)
		check(RectIndex.near(world.layout, id, 8, 100000) == grid, "near(%s) is the grid's neighbourhood less its deathtraps" % id)
		check(pick_agrees(world, id, Vector3i(world.room_table.coordinate(id).x - 3, world.room_table.coordinate(id).y + 5, 0), ""),
			"A point in room %s picks what the old formula picked" % id)
		sampled += 1
	print("Identity over %d rooms of %d, windows and picks over %d, in %d ms" % [identity_ids.size(), every.size(), sampled, Time.get_ticks_msec() - started])
	lap("the identity")

	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	check(app.catalogue != null, "The explorer loaded the map")
	if app.catalogue == null: return
	var baked: Array[String] = []
	baked.assign(TypedRead.strings(OverlayCompiled.read(app.catalogue.bake_folder), "sources"))
	check(app.overlay.sources == baked, "The explorer's overlay is the bake's merged overlay: %s" % [app.overlay.sources])
	lap("the explorer's load")
	check(app.layout != null and app.layout == app.catalogue.layout, "The explorer's layout is its catalogue's")
	white_square(app.catalogue, app.overlay, app.layout)
	lap("the white square")
	check_rules_real(app.layout)
	lap("the rules over the map")
	for place: String in ["117063", "1191", "117078", "117651"]:
		if not app.catalogue.room_table.has(place):
			check(false, "Room %s is in the map" % place)
			continue
		app.navigator.request_room(place, true)
		await settle_scene()
		var window: MapWindow = app.window
		check(window.active_frame == app.layout.frame_of(place), "At %s the window draws the room's frame" % place)
		var near_drawn: Array[String] = RectIndex.near(app.layout, place, window.reach_for(place), window.limit).filter(func(id: String) -> bool:
			return app.catalogue.drawn(id) and StoreyRead.drawn_with(app.layout, id, place))
		check(window.desired == near_drawn, "At %s the window holds its frame's rooms near it" % place)
		if window.active_frame != MapLayout.WORLD:
			var whole: Array[String] = RectIndex.near(app.layout, place, 64, 100000).filter(func(id: String) -> bool:
				return app.catalogue.drawn(id) and StoreyRead.drawn_with(app.layout, id, place))
			var held: Array[String] = window.desired.duplicate()
			held.sort()
			whole.sort()
			check(whole.size() <= window.limit and held == whole and window.reach_for(place) > window.radius,
				"At %s the window holds the instance's whole storey: %d of %d rooms, reach %d" % [place, held.size(), whole.size(), window.reach_for(place)])
		if window.active_frame == MapLayout.WORLD:
			var grid: Array[String] = []
			for id: String in app.catalogue.neighborhood(place, window.radius, window.limit):
				if app.layout.space_of(id) == MapLayout.WORLD and not app.layout.deathtrap(id):
					grid.append(id)
			var own: Array[String] = window.desired.filter(func(id: String) -> bool: return not app.layout.realised(id))
			var kept_storey: Callable = func(id: String) -> bool: return app.layout.cell_of(id) == app.layout.mmapper_cell(id)
			own = own.filter(kept_storey)
			grid = grid.filter(kept_storey)
			var common: int = mini(own.size(), grid.size())
			check(own.slice(0, common) == grid.slice(0, common) and common > 50,
				"At %s that is the grid's neighbourhood less the spaces' rooms, %d of them" % [place, common])
		var misplaced: Array[String] = []
		var foreign: Array[String] = []
		for id: String in window.views:
			var view: MapRoomView = window.views[id]
			var where: Transform3D = RectIndex.room_transform(app.layout, id, window.active_frame, window.origin)
			if window.center(id) != where.origin or window.placement(id) != where or view.transform != where:
				misplaced.append(id)
			if app.layout.frame_of(id) != window.active_frame:
				foreign.append(id)
			if window.active_frame == MapLayout.WORLD and not app.layout.realised(id) and app.layout.cell_of(id).z == app.layout.mmapper_cell(id).z \
					and app.layout.rect_of(id).get_center() == Vector2(app.catalogue.room_table.coordinate(id).x, app.catalogue.room_table.coordinate(id).y) \
					and where != Transform3D(Basis.IDENTITY,
					old_center(app.catalogue, id, window.origin) + Vector3.UP * app.layout.ground.room_floor(id)):
				misplaced.append(id)
		check(misplaced.is_empty(), "At %s every room is built where the layout puts it: %s" % [place, misplaced])
		check(foreign.is_empty(), "At %s the window holds no room of another frame: %s" % [place, foreign])
		if place == "117063":
			var bree_rooms: Array[String] = []
			for id: String in SpaceRead.members_of(app.layout, space_holding(app.layout, "mume:5449420")):
				if window.views.has(id):
					bree_rooms.append(id)
			check(bree_rooms.is_empty() and window.local_spaces.space_roots.has(space_holding(app.layout, "mume:5449420")),
				"At Bree's gate the world's window holds none of Bree's rooms, and Bree's gate stands there: %s" % [bree_rooms])
			var in_batch: int = 0
			for id: String in window.horizon.indices:
				if app.layout.frame_of(id) != MapLayout.WORLD:
					in_batch += 1
			var on_level: int = 0
			for id: StringName in RectIndex.spaces_in(app.layout, MapLayout.WORLD):
				if app.layout.cell_of(str(app.layout.front_way(id).get("room", ""))).z == window.horizon.level \
						and str(app.layout.space(id).get("outside", "")) != "none":
					on_level += 1
			check(in_batch == 0 and window.horizon.tile_indices.size() == on_level and on_level > 0,
				"The world's distant map leaves out every space's rooms and has a tile for each of its %d spaces: %d, %d" % [on_level,
					in_batch, window.horizon.tile_indices.size()])
		var walks: int = 0
		for id: String in window.views:
			for direction: String in app.catalogue.room_table.exits(id):
				for to: String in app.catalogue.room_table.leads(id, direction):
					walks += 1
					var moved: bool = app.layout.cell_of(id) != app.catalogue.room_table.coordinate(id) or app.layout.cell_of(to) != app.catalogue.room_table.coordinate(to)
					if app.layout.frame_of(to) == app.layout.frame_of(id) and not app.layout.realised(id) and not app.layout.realised(to) and moved:
						var side: int = Grid.SIDES.find(direction)
						var meets: bool = side >= 0 and app.layout.cell_of(to) - app.layout.cell_of(id) == Grid.OFFSETS[side]
						if meets:
							check(not app.walker.meeting_side(id, to).is_empty(), "A step from %s to %s, moved by a hand to meet, is walked" % [id, to])
					elif app.layout.frame_of(to) == app.layout.frame_of(id) and not app.layout.realised(id) and not app.layout.realised(to):
						check(app.walker.meeting_side(id, to).is_empty() != meets_by_cell(app.catalogue, id, to),
							"A step from %s to %s is walked as it was" % [id, to])
					elif app.layout.frame_of(to) == app.layout.frame_of(id):
						check(RectIndex.crossing(app.layout, id, to).is_empty() and not app.walker.step_way(id, to) in ["enter", "leave"],
							"A step from %s into or out of the miniature of %s is no crossing" % [id, to])
					else:
						check(app.walker.meeting_side(id, to).is_empty() and app.walker.step_way(id, to) in ["enter", "leave", ""],
							"A step from %s to %s crosses into or out of a space" % [id, to])
		check(walks > 50, "At %s the window's exits were walked: %d" % [place, walks])
		lap("the window at %s" % place)
		await picks_agree(place)
		lap("the picks at %s" % place)
	await check_stairwell_marker()
	lap("the stairwell's marker")
	await real_crossings()
	lap("the crossings")
	await side_doors_drawn()
	lap("the side doors")
	await perch_walked_in_place()
	lap("the perch walked in place")

func white_square(map: MapCatalogue, visuals: MapOverlay, beside: MapLayout) -> void:
	var square: StringName = space_holding(beside, "mume:11173232")
	var door: String = "2420"
	if beside.space(square).is_empty() or not map.room_table.has(door):
		check(false, "White Square (%s) is laid out from the shipped layers: %s" % [square, why_not_laid_out(beside, square, visuals.spaces())])
		return
	var entrance: String = SpaceSchema.front_into(beside.space(square))
	var start: Vector2 = beside.centre_of(door)
	var level: int = beside.storey_of(door)
	var rules: SpaceRules = SpaceRulesLoad.derive(map, visuals)
	var centres: Array[Vector3] = []
	var rooms: Array[Vector2] = []
	var origins: Array[Vector2] = []
	for shift: float in [0.0, -0.25, -0.5, -0.75, 0.25]:
		var positions: Dictionary = OverlayPositions.room_positions(visuals).duplicate(true)
		var line: Dictionary = (positions.get(door, {}) as Dictionary).duplicate(true)
		line["at"] = [start.x + shift, start.y, level]
		line.erase("was")
		positions[door] = line
		var layout := MapLayout.new(map)
		layout.share_caches(beside)
		if LandRead.land_sampler(beside).is_valid():
			LayoutLand.use_land(layout, LandRead.land_sampler(beside))
		LayoutSpaces.apply_spaces(layout, visuals.spaces(), rules, positions)
		centres.append(layout.space(square).get("footprint_centre", Vector3.INF))
		rooms.append(layout.centre_of(entrance))
		var fit: Dictionary = layout.space(square)["front_fit"]
		origins.append((fit["at"] as Vector2) + (fit["toward"] as Vector2) / Grid.SIZE)
	var wrong: Array[String] = []
	for k: int in range(1, centres.size()):
		var moved: float = [-0.25, -0.5, -0.75, 0.25][k - 1]
		if absf((centres[k].x - centres[0].x) - moved * Grid.SIZE) > 0.01 or absf(centres[k].z - centres[0].z) > 0.01 \
				or absf((rooms[k].x - rooms[0].x) - moved) > 0.001 or absf((origins[k].x - origins[0].x) - moved) > 0.001:
			wrong.append("%+.2f: footprint %+.2f units, entrance %+.3f cells" % [moved, centres[k].x - centres[0].x, rooms[k].x - rooms[0].x])
	check(wrong.is_empty(), "White Square's footprint and rooms follow its door room's rectangle, a quarter cell for a quarter cell: %s" % [wrong])

static func why_not_laid_out(layout: MapLayout, id: StringName, spaces: Dictionary) -> String:
	var entry: Variant = spaces.get(str(id))
	if entry is Dictionary and str((entry as Dictionary).get("state", "")) == "rejected":
		return "a layer turns it down (state: rejected)"
	if layout.rejected.has(id):
		return "the rules' space is turned down"
	if layout.superseded.has(id):
		return "a hand's space stands in for it: %s" % layout.superseded[id]
	var said: Array[String] = []
	for warning: String in layout.warnings:
		if str(id) in warning:
			said.append(warning)
	if not said.is_empty():
		return "; ".join(said)
	return "no layer names it" if entry == null else "the layout left it out without a warning"

func check_rules_real(layout: MapLayout) -> void:
	check(layout.rules_source == "found", "The explorer applied the rules' spaces from found.json: '%s'" % layout.rules_source)
	for failure: String in LayoutRules.failures(layout, app.catalogue):
		check(false, failure)
	var started: int = Time.get_ticks_usec()
	var again: SpaceRules = SpaceRulesLoad.derive(app.catalogue, app.overlay)
	var derived_ms: float = (Time.get_ticks_usec() - started) / 1000.0
	var busy: float = load_factor()
	print("  the rules taken again from %s in %.1f ms; the spaces laid out in %s ms; the machine %.2f times as busy as it has cores" % [
		again.source, derived_ms, layout.apply_ms, busy])
	check(again.source in ["memory", "cache"], "The rules' result is taken again, not worked out: %s" % again.source)
	timing_check(derived_ms < 250.0 * busy, "The rules' result is taken again in %.1f ms, under %.0f" % [derived_ms, 250.0 * busy])
	timing_check(float(layout.apply_ms.get("total", INF)) < 2500.0 * busy,
		"Laying out every space costs well under the load: %s against %.0f ms" % [layout.apply_ms, 2500.0 * busy])

static func load_factor() -> float:
	var minute: float = machine_load()
	if minute < 0.0:
		return 1.0
	return maxf(1.0, minute / maxf(1.0, float(OS.get_processor_count())))

func check_stairwell_marker() -> void:
	var layout: MapLayout = app.layout
	var chosen: StringName = &""
	for id: StringName in RectIndex.spaces_in(layout, MapLayout.WORLD):
		if SpaceSchema.front_stair(layout.space(id)) == "down" and LocalSpaceRoot.way_leads_in(app.catalogue, layout.space(id)) \
				and not layout.water_down(str(layout.front_way(id).get("room", "")), "down"):
			chosen = id
			break
	check(not chosen.is_empty(), "Some space in the world is entered by a way down")
	if chosen.is_empty():
		return
	var record: Dictionary = layout.space(chosen)
	var anchor: String = str(layout.front_way(chosen).get("room", ""))
	app.navigator.request_room(anchor, true)
	await settle_scene()
	var window: MapWindow = app.window
	var root: LocalSpaceRoot = window.local_spaces.space_roots.get(chosen)
	check(root != null and root.icon != null and root.icon.kind in ["stair", "shaft"] and none_built(window, root),
		"At %s the space %s entered by its way down is a %s, none of its rooms built" % [anchor, chosen, root.icon.kind if root != null and root.icon != null else "nothing"])
	if root == null:
		return
	var place: Dictionary = window.places(anchor).get("exit:down", {})
	var pivot: Vector3 = window.center(anchor) + WayShape.point(place)
	check(root.global_position.is_equal_approx(pivot), "and it stands at the room's stairwell: %s at %s" % [root.global_position, pivot])
	var way_kind: String = str(place.get("way", ""))
	var wanted: String = "stair" if way_kind in LocalSpaceRoot.STAIR_WAYS else "shaft"
	check(root.icon != null and (way_kind.is_empty() or str(record.get("icon_by", "")) == "hand" or root.icon.kind == wanted),
		"and it is the head of the room's own way down, a %s over its %s" % [root.icon.kind if root.icon != null else "nothing", way_kind])
	app.navigator.request_room("17720", true)
	await settle_scene()
	if space_holding(layout, "mm:18070") == layout.space_of("17720"):
		return
	var up: LocalSpaceRoot = app.window.local_spaces.space_roots.get(space_holding(layout, "mm:18070"))
	check(up != null and up.icon != null and up.icon.kind == "stair" and up.icon.has_meta(PortalIcon.BARE_HEAD) and up.icon.pieces.is_empty(),
		"At the Pine Grove under the open sky the way up to the Guild of Mystics has no landing in the air and no arch: %s" % [
			up.icon.get_children().map(func(child: Node) -> String: return str(child.name)) if up != null and up.icon != null else "nothing"])

func side_doors_drawn() -> void:
	for case: Array in [["2773", "hut", true]]:
		var room: String = case[0]
		app.navigator.request_room(room, true)
		await settle_scene()
		var key := StringName("%s|%s|0" % [space_holding(app.layout, "mume:10760459"), room])
		var door: LocalSpaceRoot = app.window.local_spaces.space_roots.get(key)
		check(door != null and door.icon != null and door.icon.kind == case[1] and none_built(app.window, door),
			"At %s the way into the tunnels' instance stands as a %s: %s" % [room, case[1], door.icon.kind if door != null and door.icon != null else "nothing"])
		if door == null:
			continue
		var middle: Vector3 = app.window.center(room)
		var offset: Vector3 = door.global_position - middle
		check((offset.x < -Grid.SIZE * 0.5 + 0.01) != bool(case[2]) and offset.x < 0.0 and absf(offset.z) < 0.01,
			"on the west, %s the room: %s" % ["inside" if case[2] else "across the side from", offset])
		var bound: Dictionary = MapPresentation.boundary(app.catalogue, app.overlay, room, 0)
		check(not bool(bound["door"]), "and the room builds no door of its own there: %s" % [bound])
	var blending: int = 0
	var wrong: Array[String] = []
	for id: StringName in SpaceRead.space_ids(app.layout):
		var record: Dictionary = app.layout.space(id)
		if not FootRead.blends_with_land(app.layout, id):
			continue
		blending += 1
		if str(record.get("display", "")) == "miniature" or StringName(str(record.get("parent", MapLayout.WORLD))) != MapLayout.WORLD \
				or bool(record.get("inside", true)) or record.has("cells"):
			wrong.append(str(id))
	print("  %d portals' footprints blend with the land" % blending)
	check(blending > 0 and wrong.is_empty(), "%d portals' footprints blend with the land, none in another frame nor a miniature: %s" % [blending, wrong])
	var hole: LocalSpaceRoot = app.window.local_spaces.space_roots.get(StringName("%s|2773|0" % space_holding(app.layout, "mume:10760459")))
	if hole != null and hole.icon != null:
		var names: Array = hole.icon.pieces.map(func(piece: MeshInstance3D) -> String: return str(piece.name))
		check(("Door" in names and "Front" in names) or ("Model" in names and hole.icon.has_meta("smial_model")),
			"The holes' way in is a hobbit-hole's front, or one of the Shire's hobbit-hole models: %s %s" % [names, hole.icon.get_meta("smial_model", "")])

func real_crossings() -> void:
	var window: MapWindow = app.window
	for walk: Array in [["117078", "117079", space_holding(app.layout, "mume:11103264")], ["117651", "117652", space_holding(app.layout, "mume:10977145")]]:
		app.navigator.request_room(str(walk[0]), true)
		await settle_scene()
		var outside: StringName = window.active_frame
		var kept: Array[String] = window.cache.order()
		var street: MapRoomView = window.views.get(str(walk[0]))
		var miniature: LocalSpaceRoot = window.local_spaces.space_roots.get(walk[2])
		check(miniature != null and miniature.display == "miniature", "At %s the miniature %s stands in the window" % [walk[0], walk[2]])
		var way: String = app.walker.step_way(str(walk[0]), str(walk[1]))
		check(way in Grid.SIDES, "From %s into %s is a walk: %s" % [walk[0], walk[1], way])
		app.navigator.request_room(str(walk[1]))
		await settle_scene()
		app.walker.settle_size(app.actor)
		app.walker.fit_to_room(1.0)
		var scale: float = miniature.scale.x if miniature != null else 1.0
		check(window.active_frame == outside and window.cache.order() == kept and street != null and street.visible,
			"Into %s the frame round it stays drawn: %s" % [walk[2], window.active_frame])
		check(is_equal_approx(app.actor.scale.x, scale) and is_equal_approx(window.drawn_scale(str(walk[1])), scale),
			"and the body stands at the miniature's size: %s of %s" % [app.actor.scale.x, scale])
		app.navigator.request_room(str(walk[0]))
		await settle_scene()
		app.walker.settle_size(app.actor)
		app.walker.fit_to_room(1.0)
		check(window.views.get(str(walk[0])) == street and is_equal_approx(app.actor.scale.x, 1.0), "and back out in the same street, at full size")
	for walk: Array in [["1191", "1494", space_holding(app.layout, "mume:6638479")], ["117063", "117064", space_holding(app.layout, "mume:5449420")],
			["14967", "34357", space_holding(app.layout, "mume:14605767")], ["8896", "113418", space_holding(app.layout, "mm:113418")]]:
		app.navigator.request_room(str(walk[0]), true)
		await settle_scene()
		var outside: StringName = window.active_frame
		var roots: Array[StringName] = []
		roots.assign(window.local_spaces.space_roots.keys())
		check(walk[2] in roots, "At %s the space entered from it stands in the window: %s" % [walk[0], roots])
		var views_before: int = window.views.size()
		var started: int = Time.get_ticks_usec()
		check(app.walker.step_way(str(walk[0]), str(walk[1])) == "enter", "From %s into %s is entering" % [walk[0], walk[1]])
		app.navigator.request_room(str(walk[1]))
		var entering_ms: float = (Time.get_ticks_usec() - started) / 1000.0
		var put_away: FrameCache.Entry = window.cache.entry_of(str(walk[0]))
		check(window.active_frame == walk[2] and put_away != null and put_away.frame == outside, "Into %s, with %s kept hidden" % [walk[2], outside])
		var hidden: bool = put_away != null
		for view: MapRoomView in (put_away.state.views.values() if put_away != null else []):
			hidden = hidden and not view.visible
		check(hidden, "Everything of the frame outside is hidden")
		await settle_scene()
		var inside_views: int = window.views.size()
		started = Time.get_ticks_usec()
		app.navigator.request_room(str(walk[0]))
		var leaving_ms: float = (Time.get_ticks_usec() - started) / 1000.0
		check(window.active_frame == outside and window.views.size() == views_before, "and out again, the same rooms shown: %d %d" % [window.views.size(), views_before])
		print("  %s -> %s: entering %.1f ms, leaving %.1f ms, %d rooms inside, %d outside" % [walk[0], walk[1], entering_ms, leaving_ms, inside_views, views_before])
	app.navigator.request_room("8896", true)
	await settle_scene()
	var ridge_frame: StringName = window.active_frame
	app.navigator.request_room("9191")
	await settle_scene()
	check(window.active_frame == space_holding(app.layout, "mume:12440403"), "From the ridge into the intact Small Village: %s" % window.active_frame)
	app.navigator.request_room("8896")
	await settle_scene()
	check(window.active_frame == ridge_frame, "and back on the ridge: %s" % window.active_frame)
	app.navigator.request_room("1191", true)
	await settle_scene()
	app.navigator.request_room("1494")
	await settle_scene()
	check(window.views.has("113542") and not window.views.has("114531") and not window.views.has("113791"),
		"Inside Elostirion only the ground floor is drawn: %s" % [window.views.keys()])
	app.navigator.request_room("114531")
	await settle_scene()
	check(window.center("114531").is_equal_approx(window.center("1494") + Vector3.UP * Grid.LEVEL_HEIGHT)
		and window.views.has("114535") and not window.views.has("1494"), "The first floor stands over the ground floor, drawn alone")
	var first_floor: Vector3 = window.center("114531")
	app.navigator.request_room("1494")
	await settle_scene()
	check(first_floor.is_equal_approx(window.center("1494") + Vector3.UP * Grid.LEVEL_HEIGHT), "one level height up")
	app.navigator.request_room("1191")
	await settle_scene()
	var door: Dictionary = SpaceRead.inner_footprint(app.layout, "1191", 1)
	check(not door.is_empty() and app.actor.position.z > window.center("1191").z - 0.01, "Out of the tower the body stands in front of its door")
	app.navigator.request_room("117078", true)
	await settle_scene()
	var pony: LocalSpaceRoot = window.local_spaces.space_roots.get(space_holding(app.layout, "mume:11103264"))
	if pony != null and window.views.has("117611"):
		check(pony.lamp_count() == 0 and is_equal_approx(pony.window_scale(), 2.0 / 3.0) and window.views["117611"].miniature,
			"The Pony's root is at two thirds, with no lamps, and stretched to fill its footprint: %s" % pony.scale)
		var hit: Vector3 = window.views["117611"].global_position
		check(RectIndex.pick(app.layout, window.active_frame, hit, window.origin, app.body_view.current) == "117611", "A click on the Pony's common room picks it")
	else:
		check(false, "The Pony's common room is built in the street")
	var stray_masses: Array = window.masses.keys().filter(func(cell: Vector3i) -> bool: return not SpaceNesting.holes(app.layout, window.active_frame).has(cell))
	check(stray_masses.is_empty(), "Every closed building in the street stands on a hole of its frame: %s" % [stray_masses])

func perch_walked_in_place() -> void:
	var window: MapWindow = app.window
	var space: StringName = space_holding(app.layout, "mume:14661055")
	check(app.layout.space_of("12524") == space and app.layout.space_of("12535") == space
		and app.layout.frame_of("12524") == MapLayout.WORLD and app.layout.frame_of("12535") == MapLayout.WORLD
		and RectIndex.authored_cell(app.layout, "12524") == app.catalogue.room_table.coordinate("12524")
		and RectIndex.authored_cell(app.layout, "12535") - RectIndex.authored_cell(app.layout, "12524") == Vector3i(-1, 0, 0),
		"The top of the hill stands beside its foot, which keeps its own cell, on one storey of its own layout, both rooms of the world: %s %s" % [
			RectIndex.authored_cell(app.layout, "12524"), RectIndex.authored_cell(app.layout, "12535")])
	app.navigator.request_room("12160", true)
	await settle_scene()
	var outside: StringName = window.active_frame
	var root: LocalSpaceRoot = window.local_spaces.space_roots.get(space)
	check(outside == MapLayout.WORLD and root != null and root.display == "miniature" and window.views.has("12524") and window.views.has("12535"),
		"From the path the hill stands in the window, its two rooms the window's")
	check(app.walker.step_way("12160", "12524") == "south", "The path's way south into the foot of the hill is walked: %s" % app.walker.step_way("12160", "12524"))
	var path_rooms: Array[String] = []
	path_rooms.assign(window.views.keys())
	app.navigator.request_room("12524")
	await settle_scene()
	check(window.active_frame == outside and window.views.has("12160") and window.views.has("12524") and window.views.size() * 10 >= path_rooms.size() * 9,
		"At the foot the world stays drawn round it: %d rooms, %d from the path" % [window.views.size(), path_rooms.size()])
	var foot: Vector3 = window.center("12524")
	check(foot.is_equal_approx(window.to_global(window.views["12524"].position)), "The body's room at the foot is where the layout draws it")
	check(app.walker.step_way("12524", "12535") == "up", "and the way up is walked: %s" % app.walker.step_way("12524", "12535"))
	app.navigator.request_room("12535")
	await settle_scene()
	var top: Vector3 = window.center("12535")
	check(window.active_frame == outside and window.views.has("12160") and top.is_equal_approx(window.to_global(window.views["12535"].position))
		and top.y > foot.y + 0.5, "Up on the top the world is still drawn, and the top stands higher than the foot: %.2f over %.2f" % [top.y, foot.y])
	print("  Top of the Hill: the body at %.2f on the top, %.2f at the foot, %d rooms drawn round it" % [top.y, foot.y, window.views.size()])
	check(app.layout.ground.band_lift("12535") > 0.5 and is_equal_approx(app.layout.ground.band_lift("12524"), 0.0),
		"The top is lifted over its foot, a room of the world raised: %s" % app.layout.ground.band_lift("12535"))
	app.navigator.request_room("12524")
	await settle_scene()
	check(app.walker.step_way("12524", "12160") == "north", "and from the foot the way north back to the path is walked")
	app.navigator.request_room("12160")
	await settle_scene()
	check(window.active_frame == outside and window.views.has("12160"), "Back on the path")

func picks_agree(place: String) -> void:
	var camera: Camera3D = app.rig.camera
	var screen: Vector2 = app.get_viewport().get_visible_rect().size
	var layout: MapLayout = app.layout
	var window: MapWindow = app.window
	var tried: int = 0
	var found: int = 0
	var spaced: int = 0
	var vacated: int = 0
	for pose: Vector2 in [Vector2(48.0, 0.8), Vector2(400.0, 0.8), Vector2(400.0, 1.35)]:
		var size: float = pose.x
		app.rig.follow_enabled = false
		app.rig.focus = window.center(place) + Vector3.UP * 0.7
		app.rig.pitch = pose.y
		camera.size = size
		app.rig.update_camera()
		await process_frame
		var columns: int = 20
		var rows: int = 12
		for u: int in range(0, columns + 1):
			for v: int in range(0, rows + 1):
				var point := Vector2(screen.x * u / float(columns), screen.y * v / float(rows))
				var ray_origin: Vector3 = camera.project_ray_origin(point)
				var ray: Vector3 = camera.project_ray_normal(point)
				var picked: String = app.room_menu.room_at_screen(point)
				tried += 1
				if not picked.is_empty(): found += 1
				if absf(ray.y) < 0.00001:
					check(picked.is_empty(), "At %s a ray along the floor picks nothing" % place)
					continue
				var hit: Vector3 = GroundHeight.floor_ray(layout, window.active_frame, ray_origin, ray, window.origin, app.body_view.current)
				var drawn: Dictionary = app.room_menu.ground_hit(ray_origin, ray)
				if not drawn.is_empty():
					hit = drawn["point"]
					if window.is_inside_tree():
						hit = window.global_transform.affine_inverse() * hit
				if hit == Vector3.INF:
					check(picked.is_empty(), "At %s a ray away from the floor picks nothing" % place)
					continue
				var at: Vector3 = hit + RectIndex.units(window.origin)
				var on: StringName = &""
				var strip: bool = false
				for space: StringName in RectIndex.spaces_in(layout, window.active_frame):
					var record: Dictionary = layout.space(space)
					if RectIndex.footprint_holds(record, at):
						if RectIndex.footprint_holds(record, at + Vector3(EDGE_STRIP, 0.0, 0.0)) \
								and RectIndex.footprint_holds(record, at - Vector3(EDGE_STRIP, 0.0, 0.0)) \
								and RectIndex.footprint_holds(record, at + Vector3(0.0, 0.0, EDGE_STRIP)) \
								and RectIndex.footprint_holds(record, at - Vector3(0.0, 0.0, EDGE_STRIP)):
							on = space
						else:
							strip = true
				if strip and on.is_empty():
					checks_run += 1
					continue
				if not on.is_empty():
					spaced += 1
					var within: bool = false
					var up: StringName = layout.space_of(picked) if not picked.is_empty() else MapLayout.WORLD
					while up != MapLayout.WORLD and not within:
						within = up == on
						up = layout.space(up).get("parent", MapLayout.WORLD)
					if picked == SpaceSchema.front_into(layout.space(on)) or within:
						checks_run += 1
					else:
						check(false, "At %s, zoom %d pitch %.2f, %s on %s picks one of its rooms or of a space nested in it, not %s" % [place, int(size), pose.y, point, on, picked])
					continue
				var cell := Vector3i(floori(hit.x / Grid.SIZE + 0.5) + window.origin.x,
					floori(-hit.z / Grid.SIZE + 0.5) + window.origin.y, window.horizon.level)
				var here: Array = layout.rooms_at(window.active_frame, cell)
				var expected: String = app.body_view.current if app.body_view.current in here else (str(here[0]) if not here.is_empty() else "")
				var spot := Vector2(hit.x / Grid.SIZE + window.origin.x, -hit.z / Grid.SIZE + window.origin.y)
				var holding: Array = here.filter(func(id: Variant) -> bool:
					return layout.rect_in(str(id), window.active_frame).grow(0.0001).has_point(spot))
				var met: String = str(drawn.get("room", ""))
				if not holding.is_empty():
					expected = app.body_view.current if app.body_view.current in holding else (met if met in holding else str(holding[0]))
				elif not here.is_empty() and not app.body_view.current in here:
					expected = ""
				var on_edge: bool = expected.is_empty() and not picked.is_empty() and layout.rect_in(picked, window.active_frame).grow(0.02).has_point(spot)
				if picked == expected or on_edge:
					checks_run += 1
				else:
					var rects: Array = []
					for id: Variant in here:
						rects.append("%s %s" % [id, layout.rect_in(str(id), window.active_frame)])
					check(false, "At %s, zoom %d pitch %.2f, %s picks %s, not %s (at %s, the ground's room %s, the cell's %s)" % [
						place, int(size), pose.y, point, expected, picked, spot, met, rects])
				if window.active_frame == MapLayout.WORLD and not layout.has_land():
					var grid: String = old_pick(app.catalogue, hit, window.origin, window.horizon.level, app.body_view.current)
					if grid != expected:
						vacated += 1
						check(expected.is_empty() and layout.space_of(grid) != MapLayout.WORLD,
							"At %s, zoom %d pitch %.2f, %s the grid's %s is only left out where a space took it: %s" % [place, int(size), pose.y, point, grid, expected])
		await process_frame
	app.rig.pitch = 0.8
	app.rig.update_camera()
	check(found > 20, "At %s the screen was mostly over rooms: %d of %d points" % [place, found, tried])
	print("  picks at %s: %d of %d on a room, %d on a space, %d where a space's room left the world" % [place, found, tried, spaced, vacated])
	app.rig.follow_enabled = true
