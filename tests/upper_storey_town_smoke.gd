# tier: parked
extends "res://tests/test_support.gd"

# An upper storey over its town is drawn with the town under it (TODO FIX.71): Atop the City Wall (1710), up from
# Rampart Road (1611) in the Grey Havens, stood alone on bare land, a walled box, since the window drew one storey at
# a time. The game itself on the real map, the shipped overlay layers alone (MapSource), headless:
#
#   ./run.sh --headless --script tests/upper_storey_town_smoke.gd -- --map=$(tools/store_paths.py map)
#
#   - the rule: the wall walk's storey stands over its town (Storeys.over_town()), and is kept under the town's storey
#     (MapWindow.key_storey()); a cave's levels are not (The Last Bridge Fortress's tunnels);
#   - on the wall the window draws the street the way up came from and the town round it, keeps the frame it drew
#     (no switch, nothing built down), and the surround and the lowest storey are the town's;
#   - what it draws is what a window made afresh there draws (MapWindowDigest.frame_digest()), up on the wall and back down
#     on the street, where nothing of the wall's storey is left drawn;
#   - the wall walk is drawn as the top of the city wall (FIX.71, the user's decision of 2026-10-15; wall_top_checks()):
#     each of WALL_TOPS is a wall top MapPresentation.wall_top() finds (its sides are the bake's, FEAT.67); each stands
#     on a slab of masonry (RoomPlinths.terrace_gap()), the walk over Rampart Road on one a whole storey tall down to the street; the street under it keeps its own sides;
#   - a room under rock on a storey that stands over its town (the Old Castle's Dungeons, under rock by their look
#     alone) draws its storey alone, as before,
#     and so does a cave level: the window holds the rooms of its storey only, with the surround of that storey.

const MapSource = preload("res://tests/map_source.gd")
const STREET: String = "1611"
const WALL: String = "1710"
## A tunnel of The Last Bridge Fortress, on a storey of tunnels over another (tools/upper_storeys_report.gd's survey).
const TUNNEL: String = "123177"
## The Old Castle north of Fornost, an instance of its own since MAPEDIT.34, and its Dungeons.
## (A room of it finds the space, space_holding().)
const OLD_CASTLE_ROOM: String = "mume:12476201"
const DUNGEONS: String = "4008"
## The wall tops (FIX.71): Atop the City Wall and the Watchtower over the Grey Havens' streets, On Top of the City Wall
## over the Post Office, On the Battlements of Fornost's castle over its hall, and the Tower at the Gate's top.
## How high a wall top's parapet stands at most over its floor, and an earth wall's crest over the walk (FIX.71).
## How high a wall top's parapet stands at most over its floor, and an earth wall's crest over the walk (FIX.71).
const PARAPET_TOP: float = 2.0
const CREST_TOP: float = 1.5
const WALL_TOPS: Array[String] = ["1703", "1710", "1750", "17856", "3779"]
## The top of Caras Galadhon's green earth wall (MapPresentation.earth_wall_top(), the user 2026-10-15): the Northern,
## Eastern and Western Wall, On the Wall, the Wall above the Gates and the Southern Wall.
const EARTH_WALLS: Array[String] = ["22024", "22025", "22026", "22027", "22036", "22037", "22038", "22039", "22040", "22041",
	"22042", "22047", "22522", "22523", "22524", "22525"]
## Those of them that stand on a slab of green earth down to the ground: nothing is drawn under them. The Northern,
## Eastern and Western Wall and On the Wall stand on their own cells of the city's ring (FIX.212, the user 2026-10-15:
## "Add walls where they are due"; tools/place_by_hand/caras_galadhon_wall.json), not stacked over the city room their
## way down leads to; the Wall above the Gates (22040) stands over the Peleryn of the Guards (21957) in their stack.
## The Southern Wall (22041, 22042), a storey of the gate's stack, stands over Galadriel's Garden (21958) and the
## Fountain Stream (21959) as the stack lays it, and has no earth under it: the slab buried those two rooms.
const EARTH_SLABS: Array[String] = ["22024", "22025", "22026", "22027", "22036", "22037", "22038", "22039", "22047",
	"22522", "22523", "22524", "22525"]
## The wall rooms with a way down to a room of the city beside them, and that room: each reaches a sliver over the
## other's side so the two meet over and under, and its earth stops at that room's side.
const EARTH_WAYS_DOWN: Dictionary[String, String] = {"22024": "21985", "22036": "21981", "22522": "21968"}
## The wall rooms on the city's ring, each where it stands (FIX.212): the cell of the frame drawn, on storey 1.
const EARTH_RING: Dictionary[String, Vector2i] = {"22024": Vector2i(422, -138), "22025": Vector2i(423, -138),
	"22026": Vector2i(424, -138), "22027": Vector2i(425, -138), "22036": Vector2i(428, -141), "22037": Vector2i(428, -142),
	"22038": Vector2i(428, -143), "22039": Vector2i(428, -144), "22522": Vector2i(419, -144), "22523": Vector2i(419, -143),
	"22524": Vector2i(419, -142), "22525": Vector2i(419, -141)}
const LORIEN_ROOM: String = "mume:9580728"
const LORIEN_BRIDGE: String = "21954"
## The Gates of Caras Galadhon, on the ground in the lane between the green walls: no wall top; its way west onto the
## bridge over the fosse stays a way.
const LORIEN_GATE: String = "21955"
## Ost-in-Edhil, a ruined town whose streets MMapper marks FIELD, known as streets by their ROAD-flagged exits only
## (FIX.436, MAPEDIT.544): the Vaulted Belfry over the Foundation of the Bell Tower.
const BELFRY: String = "13241"
const BELL_FOUNDATION: String = "13277"

var failed: bool = false
var app: MapExplorer
var window: MapWindow
var fresh: MapWindow

func _initialize() -> void:
	call_deferred("run")

## The game's frames until nothing waits, then everything else at once (tests/instance_cache_smoke.gd's settle_scene()).
func settle_scene() -> void:
	await await_frames_until(func() -> bool:
		return window.settled() and window.reach_preload.reach_settled() and not window.surround.building and not window.horizon.building, 120.0)
	window.surround.finish()
	if window.reach_preload.reach_on():
		window.reach_preload.settle_reach_now()
	else:
		window.settle_now()
	await process_frame
	await process_frame

func go(id: String, relocate: bool = false) -> void:
	app.navigator.request_room(id, relocate)
	check(app.body_view.current == id, "at %s" % id) if app.body_view.current != id else null

## The digest of a second window built afresh at the room the game's window is at, as the game's stands
## (tests/instance_cache_smoke.gd's fresh_digest()).
func fresh_digest(parts: Dictionary) -> String:
	if fresh == null:
		fresh = MapWindow.new()
		fresh.name = "FreshWindow"
		fresh.visible = false
		root.add_child(fresh)
		fresh.catalogue = app.catalogue
		fresh.origin = window.origin
		fresh.reach_preload.reach_enabled = false
	fresh.radius = window.radius
	fresh.limit = window.limit
	fresh.regime = window.regime
	fresh.grid_enabled = window.grid_enabled
	fresh.roofing.ceilings = window.roofing.ceilings
	fresh.details_shown = window.details_shown
	fresh.overlay = app.overlay
	fresh.current = app.body_view.current
	fresh.reload_visuals(true)
	fresh.settle_now()
	fresh.surround.finish()
	fresh.settle_now()
	return MapWindowDigest.frame_digest(fresh, parts)

func same_as_fresh(what: String) -> void:
	var mine: Dictionary = {}
	var theirs: Dictionary = {}
	var kept: String = MapWindowDigest.frame_digest(window, mine)
	var made: String = fresh_digest(theirs)
	if kept != made:
		var shown: int = 0
		for key: Variant in mine:
			if mine[key] != theirs.get(key) and shown < 6:
				print("  differs: %s\n    kept:  %s\n    fresh: %s" % [key, mine[key], theirs.get(key, "(none)")])
				shown += 1
		for key: Variant in theirs:
			if not mine.has(key) and shown < 6:
				print("  differs: %s\n    kept:  (none)\n    fresh: %s" % [key, theirs[key]])
				shown += 1
	check(kept == made, "drawn == drawn afresh %s (%d rooms)" % [what, window.views.size()])

## The storeys of the rooms the window draws, and how many on each.
func drawn_storeys() -> Dictionary:
	var layout: MapLayout = app.catalogue.layout
	var found: Dictionary = {}
	for id: String in window.views:
		var storey: int = layout.storey_of(id)
		found[storey] = int(found.get(storey, 0)) + 1
	return found

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	InstanceSurround.threaded = false
	app = load("res://scenes/world.tscn").instantiate() as MapExplorer
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	check(app.catalogue != null, "The explorer loaded the map")
	if app.catalogue == null:
		end_test(1)
		return
	window = app.window
	var catalogue: MapCatalogue = app.catalogue
	var layout: MapLayout = catalogue.layout
	var havens: StringName = layout.frame_of(STREET)
	check(catalogue.room_table.has(WALL) and layout.frame_of(WALL) == havens and havens != MapLayout.WORLD
		and layout.storey_of(WALL) == layout.storey_of(STREET) + 1 and WALL in catalogue.room_table.leads(STREET, "up"),
		"Atop the City Wall (%s) is up from Rampart Road (%s), a storey over it in one instance (%s)" % [WALL, STREET, havens])
	var street_storey: int = layout.storey_of(STREET)
	var wall_storey: int = layout.storey_of(WALL)
	check(Storeys.over_town(catalogue, app.overlay, layout, havens, wall_storey) and STREET in Storeys.town_under(catalogue, app.overlay, layout, WALL),
		"The wall walk's storey stands over its town, Rampart Road under it")
	check(not Storeys.over_town(catalogue, app.overlay, layout, havens, street_storey), "The town's own storey stands over nothing")
	check(window.key_storey(WALL) == street_storey and window.floor_storey(WALL) == street_storey and window.key_storey(STREET) == street_storey,
		"The wall walk is kept under the town's storey (%d) and drawn down to it (%d)" % [window.key_storey(WALL), window.floor_storey(WALL)])
	var ruin: StringName = layout.frame_of(BELFRY)
	var belfry_storey: int = layout.storey_of(BELFRY)
	check(ruin != MapLayout.WORLD and layout.frame_of(BELL_FOUNDATION) == ruin and layout.storey_of(BELL_FOUNDATION) == belfry_storey - 1
		and BELL_FOUNDATION in RectIndex.below(layout, BELFRY),
		"The Vaulted Belfry (%s) stands over the Foundation of the Bell Tower (%s) in one instance (%s)" % [BELFRY, BELL_FOUNDATION, ruin])
	var town_floor: int = belfry_storey
	while Storeys.over_town(catalogue, app.overlay, layout, ruin, town_floor) and town_floor > belfry_storey - 16:
		town_floor -= 1
	check(Storeys.over_town(catalogue, app.overlay, layout, ruin, belfry_storey) and not Storeys.town_under(catalogue, app.overlay, layout, BELFRY).is_empty()
		and town_floor <= layout.storey_of(BELL_FOUNDATION)   # a bound, not the rule: the town reaches below the Foundation (MAPEDIT.540/541); the exact checks are the == to town_floor below
		and window.key_storey(BELFRY) == town_floor and window.floor_storey(BELFRY) == town_floor,
		"and its storey stands over its town, drawn down to the lowest storey of that town, %d (key %d, floor %d)" % [town_floor, window.key_storey(BELFRY), window.floor_storey(BELFRY)])
	var tunnel_frame: StringName = layout.frame_of(TUNNEL)
	var tunnel_storey: int = layout.storey_of(TUNNEL)
	check(catalogue.room_table.has(TUNNEL) and tunnel_frame != MapLayout.WORLD and SkyRule.on(catalogue, app.overlay).sky(TUNNEL) == SkyRule.UNDERGROUND
		and not layout.index_of(tunnel_frame).keys().filter(func(cell: Vector3i) -> bool: return cell.z == tunnel_storey - 1).is_empty(),
		"A tunnel of a cave (%s, %s) stands on a storey of tunnels over another" % [TUNNEL, tunnel_frame])
	check(not Storeys.over_town(catalogue, app.overlay, layout, tunnel_frame, tunnel_storey) and window.key_storey(TUNNEL) == tunnel_storey
		and window.floor_storey(TUNNEL) == tunnel_storey, "and a cave's level stands over no town: it is drawn alone, as before")

	print("The street and the wall")
	go(STREET, true)
	await settle_scene()
	check(window.active_frame == havens and window.drawn_storey == street_storey and drawn_storeys().keys() == [street_storey],
		"On the street the window draws the town's storey alone: %s" % [drawn_storeys()])
	var asked: int = window.cache.hits + window.cache.misses
	var built: int = window.created_count + window.reach_preload.ahead_count
	var street_views: Dictionary = {}
	for id: String in window.views:
		street_views[id] = window.views[id].get_instance_id()
	go(WALL)
	await settle_scene()
	var storeys: Dictionary = drawn_storeys()
	check(window.active_frame == havens and window.drawn_storey == street_storey and window.lowest_storey == street_storey,
		"On the wall the window keeps the town's frame and storey (%s@%d), its lowest storey the town's (%d)" % [window.active_frame,
		window.drawn_storey, window.lowest_storey])
	check(window.views.has(WALL) and window.views.has(STREET) and window.views[STREET].visible and window.views[WALL].visible,
		"and draws the wall walk with Rampart Road under it")
	check(int(storeys.get(street_storey, 0)) >= 100 and int(storeys.get(wall_storey, 0)) >= 1,
		"and the town round it, the whole storey (%s)" % [storeys])
	check(window.cache.hits + window.cache.misses == asked and window.views[STREET].get_instance_id() == street_views[STREET],
		"Going up switched no frame or storey, and the street's room is the same view")
	check(window.surround.level == street_storey and window.surround.frame == havens,
		"The surround is the town's ground, not bare land at the wall's height (storey %d)" % window.surround.level)
	same_as_fresh("on the wall")
	go(STREET)
	await settle_scene()
	var shown_up: int = 0
	for id: String in window.views:
		if layout.storey_of(id) != street_storey:
			shown_up += 1
	check(window.drawn_storey == street_storey and shown_up == 0 and (not window.views.has(WALL)),
		"Back on the street the wall walk is no longer drawn (%d rooms of another storey drawn)" % shown_up)
	var visible_up: int = 0
	for child: Node in window.get_children():
		var view: MapRoomView = child as MapRoomView
		if view != null and view.visible and layout.storey_of(view.id) != street_storey:
			visible_up += 1
	check(visible_up == 0, "and no view of it is left showing (%d)" % visible_up)
	check(window.resting_pool.resting.has(WALL) and window.cache.entry_of(WALL) == null, "The wall walk is kept at rest beside the town, and in no frame put away")
	same_as_fresh("back on the street")
	var before_again: int = window.created_count + window.reach_preload.ahead_count
	go(WALL)
	await settle_scene()
	check(window.created_count + window.reach_preload.ahead_count == before_again, "Up again builds no room (%d)" % (window.created_count + window.reach_preload.ahead_count - before_again))
	print("  rooms built on the street and the wall: %d" % (window.created_count + window.reach_preload.ahead_count - built))

	await wall_top_checks()
	await earth_wall_checks()

	print("Under rock")
	var cell_room: String = DUNGEONS
	check(layout.frame_of(cell_room) == space_holding(layout, OLD_CASTLE_ROOM) and window.key_storey(cell_room) < layout.storey_of(cell_room)
		and SkyRule.on(catalogue, app.overlay).look_sky(cell_room) == SkyRule.UNDERGROUND,
		"The Dungeons (%s) are under rock on a storey of the Old Castle over its gate's: frame %s, key storey %d, storey %d"
		% [cell_room, layout.frame_of(cell_room), window.key_storey(cell_room), layout.storey_of(cell_room)])
	if not cell_room.is_empty():
		go(cell_room, true)
		await settle_scene()
		check(window.lowest_storey == layout.storey_of(cell_room) and drawn_storeys().keys() == [layout.storey_of(cell_room)]
			and window.surround.level == layout.storey_of(cell_room),
			"In %s (%s) the window draws its storey alone, with that storey's surround: %s" % [cell_room, layout.room_name(cell_room), drawn_storeys()])
		same_as_fresh("under rock")
	print("A cave's level")
	go(TUNNEL, true)
	await settle_scene()
	check(window.active_frame == tunnel_frame and window.drawn_storey == tunnel_storey and window.lowest_storey == tunnel_storey
		and drawn_storeys().keys() == [tunnel_storey] and window.surround.level == tunnel_storey,
		"In the tunnel the window draws its level alone, as before: %s" % [drawn_storeys()])
	same_as_fresh("in the tunnel")
	if fresh != null:
		fresh.queue_free()
	end_test(0)

func wall_top_checks() -> void:
	print("The wall tops")
	var catalogue: MapCatalogue = app.catalogue
	var overlay: MapOverlay = app.overlay
	var layout: MapLayout = catalogue.layout
	var tops: Array[String] = []
	for id: String in catalogue.room_table.ids():
		if catalogue.drawn(id) and BakedRooms.flag(catalogue, id, "wall_top"):
			tops.append(id)
	tops.sort()
	for id: String in WALL_TOPS:
		check(id in tops, "%s is a wall top: %s" % [id, tops])
	check(not BakedRooms.flag(catalogue, STREET, "wall_top"), "Rampart Road under the walk is no wall top")
	low_sides_check(tops, PARAPET_TOP, "parapet")
	var under: Array[String] = []
	var gap: float = RoomPlinths.terrace_gap(catalogue, WALL, under)
	check(absf(gap - Grid.LEVEL_HEIGHT) < 0.05 and under == [WALL],
		"Atop the City Wall stands on the wall's masonry a storey tall down to Rampart Road, in its own stone: %.2f %s" % [gap, under])
	for side: int in range(4):
		var told: Dictionary = MapPresentation.boundary(catalogue, overlay, STREET, side)
		check(str(MapPresentation.side_style(catalogue, overlay, STREET, side, layout.beside(STREET, side), str(told["kind"])).get("kind", "")) != "parapet",
			"Rampart Road's side %s is no parapet" % Grid.SIDES[side])
	for id: String in WALL_TOPS:
		go(id, true)
		await settle_scene()
		var view: MapRoomView = window.views.get(id)
		check(view != null, "%s is built" % id)
		if view == null:
			continue
		var slabs := view.find_children("Terrace", "MeshInstance3D", true, false)
		var depth := RoomPlinths.terrace_gap(catalogue, id)
		check(slabs.size() == 1 and depth > 0.0, "%s stands on a slab of masonry (%.2f)" % [id, depth])
		if slabs.size() == 1:
			check_tower_ladder(view, slabs[0] as MeshInstance3D)

func check_tower_ladder(view: MapRoomView, slab: MeshInstance3D) -> void:
	var catalogue := app.catalogue
	var layout := catalogue.layout
	var frame := layout.frame_of(view.id)
	var down := TypedRead.dict(view.anchors, "exit:down")
	for lower: String in catalogue.room_table.leads(view.id, "down"):
		if layout.frame_of(lower) != frame or layout.storey_of(view.id) - layout.storey_of(lower) != 2 or not BakedRooms.flag(catalogue, lower, "encloses"):
			continue
		var up := WayRecords.of(catalogue).anchor_of(lower, "up")
		if TypedRead.text(up, "way") != "ladder":
			continue
		var rise := SpaceRead.floor_in_frame(layout, view.id, frame) - SpaceRead.floor_in_frame(layout, lower, frame)
		var bounds := slab.transform * slab.mesh.get_aabb()
		check(is_equal_approx(rise + bounds.position.y, RoomPlinths.storey_walls(catalogue, lower)), "%s masonry meets the walls of %s" % [view.id, lower])
		check(TypedRead.text(down, "column") == lower and TypedRead.arr(down, "at") == TypedRead.arr(up, "at"), "%s ladder aligns with %s" % [view.id, lower])
		check(is_equal_approx(WayShape.reach_of(down, "down"), rise) and is_equal_approx(WayShape.reach_of(up, "up"), rise), "%s ladder reaches both floors" % view.id)
		var hole := RoomExits.stair_hole(view)
		check(hole.has_area(), "%s ladder has an opening" % view.id)
		var centre := hole.get_center()
		var ray := Vector3(centre.x, 1.0, centre.y)
		var faces := slab.mesh.get_faces()
		for i: int in range(0, faces.size(), 3):
			if Geometry3D.ray_intersects_triangle(ray, Vector3.DOWN, slab.transform * faces[i], slab.transform * faces[i + 1], slab.transform * faces[i + 2]) != null:
				check(false, "%s masonry blocks the ladder" % view.id)
				break

## The height rule of FIX.71 on the bake's own sides (SidePieces.wall_top(), what the shipped side_pieces.bin draws): a closed side of a wall top
## `rooms` stands under `limit` over the floor, never a room-high wall. Any room MapPresentation finds, not a list.
func low_sides_check(rooms: Array[String], limit: float, what: String) -> void:
	var build: RoomBuild = RoomBuild.new(app.catalogue, app.overlay)
	var tall: Array[String] = []
	for id: String in rooms:
		for side: int in range(4):
			if not is_nan(build.entrance_of(id, side).x):
				continue    # an entrance the bake framed (an arch through the wall) is no closed side
			var top: float = build.wall_top_by_bake(id, side)
			if top >= limit:
				tall.append("%s %s %.2f" % [id, Grid.SIDES[side], top])
	check(tall.is_empty(), "No closed side of a %s top stands %.1f or more over its floor (%d of %d rooms do): %s" % [what, limit, tall.size(), rooms.size(), tall])

func earth_wall_checks() -> void:
	print("The green earth wall")
	var catalogue: MapCatalogue = app.catalogue
	var overlay: MapOverlay = app.overlay
	var layout: MapLayout = catalogue.layout
	var tops: Array[String] = []
	for id: String in catalogue.room_table.ids():
		if catalogue.drawn(id) and MapPresentation.earth_wall_top(catalogue, overlay, id):
			tops.append(id)
	tops.sort()
	check(tops == EARTH_WALLS, "The earth wall tops are %s: %s" % [EARTH_WALLS, tops])
	low_sides_check(tops, CREST_TOP, "earth wall")
	for id: String in tops:
		check(not BakedRooms.flag(catalogue, id, "wall_top"), "%s is no battlement of stone" % id)
		var under: Array[String] = []
		var gap: float = RoomPlinths.terrace_gap(catalogue, id, under)
		if id in EARTH_SLABS:
			check(absf(gap - Grid.LEVEL_HEIGHT) < 0.05 and under == [id], "%s stands on a storey of green earth: %.2f %s" % [id, gap, under])
		else:
			check(gap == 0.0, "%s buries no room under it in a slab: %.2f" % [id, gap])
	for id: String in EARTH_RING:
		check(layout.frame_of(id) == space_holding(layout, LORIEN_ROOM) and layout.storey_of(id) == 1 and layout.cell_of(id) == Vector3i(EARTH_RING[id].x, EARTH_RING[id].y, 1),
			"%s stands on its cell of the city's ring, %s on storey 1: %s %s" % [id, EARTH_RING[id], layout.frame_of(id), layout.cell_of(id)])
	for id: String in EARTH_WAYS_DOWN:
		var lower: String = EARTH_WAYS_DOWN[id]
		var centre: Vector2 = layout.rect_of(lower).get_center()
		check(lower in RectIndex.below(layout, id) and id in RectIndex.above(layout, lower),
			"%s's way down meets %s under it, and its way up meets %s over it" % [id, lower, id])
		check(centre.distance_to(Vector2(layout.cell_of(lower).x, layout.cell_of(lower).y)) < 0.03 and layout.storey_of(lower) == 0,
			"%s stands where it stood, in its cell %s (%s)" % [lower, layout.cell_of(lower), centre])
		var slab: Rect2 = RoomPlinths.earth_slab_rect(layout, id)
		check(slab.intersection(layout.rect_of(lower)).get_area() < 0.0001 and slab.size.x > 0.9 and slab.size.y > 0.9,
			"%s's earth stops at %s's side: %s" % [id, lower, slab])
		if MapBuildings.encloses(catalogue, overlay, lower, layout):
			check(not (window.buildings.describe(lower, [lower])["capped"] as Array).has(true), "%s, a building, keeps its lid" % lower)
	for id: String in tops:
		var under: Array[String] = []
		if RoomPlinths.terrace_gap(catalogue, id, under) <= 0.0 or under != [id]:
			continue
		var slab: Rect2 = RoomPlinths.earth_slab_rect(layout, id)
		var buried: Array[String] = []
		for frame: StringName in [layout.space_of(id), layout.frame_of(id)]:
			var storey: int = layout.cell_of(id).z if frame == layout.space_of(id) else layout.storey_of(id)
			for other: String in layout.taken_by(slab if frame == layout.space_of(id) else layout.rect_of(id), frame, storey - (1 if frame == layout.space_of(id) else 0), [id]):
				if frame != layout.space_of(id) and layout.space_of(other) == layout.space_of(id):
					continue
				if catalogue.drawn(other) and not RoomPlinths.reaches_over(layout, id, other, frame) and not buried.has(other):
					buried.append(other)
		check(buried.is_empty(), "%s's earth buries no room: %s" % [id, buried])
	check(not MapPresentation.earth_wall_top(catalogue, overlay, LORIEN_GATE), "The Gates of Caras Galadhon are no wall top")
	var gate_west: Dictionary = MapPresentation.boundary(catalogue, overlay, LORIEN_GATE, 0)
	var gate_north: Dictionary = MapPresentation.boundary(catalogue, overlay, LORIEN_GATE, 1)
	check(bool(gate_west["opening"]) and bool(gate_north["opening"]),
		"The Gates' ways west onto the bridge and north into the city stay open (%s, %s)" % [gate_west, gate_north])
	for id: String in EARTH_WALLS:
		go(id, true)
		await settle_scene()
		var view: MapRoomView = window.views.get(id)
		check(view != null, "%s is built" % id)
		if view == null:
			continue
		check((view.find_children("Terrace", "MeshInstance3D", true, false).size() == 1) == (id in EARTH_SLABS),
			"%s has a slab of earth only where nothing stands under it" % id)
	await bridge_checks()

func bridge_checks() -> void:
	print("The bridge over the fosse")
	var catalogue: MapCatalogue = app.catalogue
	var overlay: MapOverlay = app.overlay
	var layout: MapLayout = catalogue.layout
	go(LORIEN_BRIDGE, true)
	await settle_scene()
	var bridge_view: MapRoomView = window.views.get(LORIEN_BRIDGE)
	check(bridge_view != null and bridge_view.bridge and absf(layout.ground.room_floor(LORIEN_BRIDGE)) < 0.01,
		"The Arched Bridge is drawn as a bridge on the street's floor")
	check(bool(MapPresentation.boundary(catalogue, overlay, LORIEN_BRIDGE, 2)["opening"]),
		"The bridge's way east to the gate stays open")
