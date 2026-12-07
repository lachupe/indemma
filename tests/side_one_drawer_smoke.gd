# tier: map
extends "res://tests/test_support.gd"

# Every closed side of a room is drawn by exactly ONE drawer (FEAT.67 P2.2, step S1; the architecture count `runtime_edge_deciders` is to
# reach 0 on it). Three kinds of drawer put visible nodes on a side: SideDraw (the bake's pieces, data/world/side_pieces.bin), the room
# view's own nodes (its wall shell and ground twin: RoomSides, RoomBorders, RoomBands, the hedges, LowWallRun) and the edge layer's barrier
# (EdgeLayer). SidePieces.drawer_of() says which one should draw a side, by the conditions of the old builders.
#
# Around the places edge_pieces_once_smoke builds, for every room the window draws and every side with no exit, the drawers that really
# show a node there are counted (SideNodes, as tools/world_capture.gd --dump-sides reads them), then:
#   (a) at most one drawer shows on a side;
#   (b) where drawer_of() says `bake`, no drawer but SideDraw shows, and never none: a side whose pieces lie only in tiles past SideDraw's
#       reach shows none (counted apart, not a failure); one the bake has no piece for in the frame and storeys drawn is a failure.
#   The room's face (RoomFaces: the ground from its floor down to the floor across, under a raised room's side, never a wall) is not a
#   drawer of the side: it stands under the side's foot, the bake lays no face in a frame, and it is the room's by design (check (c)).
# (a) to (d) fail (S3.3 removed the kit walls' own copies; the aloft canopy's went in S3.1).
#   (c) S2's contract: where drawer_of() says `bake` for a side WITH an exit (an opening's or a door's), SideDraw draws its edge and the
#       room's copy of the side holds no course of the old opening builders (OLD_COURSE: a bank or hedge run, a fence and its gate posts,
#       a kit's arch): only the door's leaf and label, the faces and the climbs stay the room's.
#   (d) S3.2's contract: where drawer_of() says `city` (a city's own side, or the interface beside one), SideDraw shows nothing: the city
#       draws its own walls, gates and entrances, and nothing stands on the interface (the user, 2026-11-05).
#   (e) S3.4 D1's contract: a door in a way through a kit wall the bake draws with a doorway piece (SidePieces.kit_way()), in a frame or on the
#       land, has ONE drawer of its leaf, WayObject (one to each face of the way), and no leaf node of the room's own, unless the door is a secret or a hand
#       states it open.
#   (f) S3.4 D2a's contract: SideDraw shows no kit wall of an edge whose rooms the window leaves out with the body (Storeys.drawn_with(): a
#       miniature's storeys over the one the body stands on, or under it). Round the Commander's Tent (18808) the North Tower's and the
#       Battlements' walls (18806, 18807, over the Mustering Grounds) stood in the air, their floors not drawn.
#   (g) FEAT.67 S4 K0: where drawer_of() says `open` (a one-way floor: the room across has the exit, this room none), nothing is built: no
#       bake piece (SidePieces.draws()) and no node of the room's own builders or the edge layer.
#   (h) FEAT.67 D1: no node of the room's own builders (RoomSides, RoomBorders, RoomBands, the hedges, LowWallRun) stands on a side drawer_of()
#       calls `bake`, wherever the room is drawn: a room drawn smaller than its cell too, whose walls stand off its cell's edge ((b) counts
#       those only on the cell's edge).
#   (i) FEAT.67 D1, tightened in S4c D1 and at the end of FEAT.210: every closed side is owned by a final drawer (`bake`, `city` or `open`).
#       Never a closed side drawn by nobody.
#   (k) FIX.434, D4, over the whole bin and edge table: a face whose own exit is a door not HIDDEN is never a secret: its door look (the leaf
#       the room hangs) is no secret, and where the bake lays that face alone ("room:dir|") it frames its entrance (a secret's whole wall has
#       no entrance row), nor where its pair's key lays the side's kit wall (side_portals.shared(): the row names the hidden face). A way into
#       a place whose entrance model is off (look none) is the room's own way: never kind `drawn`.
#   (j) FEAT.67 S4c D1: on no side, closed or with a way, does an old builder stand but a city's own (SidePieces.city_draws(), the bake
#       DECIDES a side once): no node of the room's own walls on a closed side, and no course of the old opening builders (OLD_COURSE, a
#       bank or hedge run) on a way; the door's leaf and label, the faces and the climbs stay the room's.
# These are checks on every map, not on today's counts: a red names the sides still drawn twice or by an old builder, which is what the
# slices of P2.2 remove. The counts by category and by the drawers shown are printed.
#
#   ./run.sh --headless --script tests/side_one_drawer_smoke.gd -- --map=$(tools/store_paths.py map)

const MapSource = preload("res://tests/map_source.gd")
const SideNodes = preload("res://tools/lib/side_nodes.gd")
const WorldTerrainScript = preload("res://src/runtime/world/world_terrain.gd")
## The places edge_pieces_once_smoke builds: Woodhall, and the woods and fields round Staddle; Paddock in an elven village's frame; a hall
## of Moria (a frame of kit walls and kit doorways, its halls raised and sunk off their storey's floor, where (e) looks at doors); the
## Commander's Tent, a miniature's ground floor in an instance with floors over and under it (f).
## 255 and 606: land rooms with one-way floors (`open` sides, g). 761 (Dank Grove, a storey under the land) and 11350 (an Attic, a storey
## over it): the world's rooms off storey 0, whose kit walls SideDraw draws at their storey (FEAT.67 S4 B2: (a) and (b) there).
const PLACES: Array[String] = ["2840", "117864", "110445", "1589", "34062", "18808", "255", "606", "761", "11350", "99388"]
const SHOWN: int = 8
## Node names the old opening builders gave what they stood on a side (FenceDoors' run and posts, a kit's arch, the stone wall's gate);
## the group of a natural bank or hedge run (RoomBorders.BARRIER). None stands on a side the bake draws (S2).
const OLD_COURSE: PackedStringArray = ["Fence", "GatePost", "DoorArch", "Mouth"]

var app: Node

func _initialize() -> void: call_deferred("run")

## The names of the drawers that show a node on room `id`'s side `side` of `view`: "SideDraw" where the bake's edge is drawn and a tile
## of it is built, "room" for the view's own nodes, "edge" for the edge layer's.
func drawers_of(window: MapWindow, view: MapRoomView, id: String, side: int, present: Dictionary[int, bool]) -> PackedStringArray:
	var shown: PackedStringArray = []
	var draw: SideDraw = SideNodes.side_draw_of(window)
	var index: int = edge_of(window, id, side)
	if index >= 0 and present.has(index) and draw.shows(index):
		shown.append("SideDraw")
	if not wall_nodes(view, side).is_empty() and on_cell_edge(window.catalogue, id, side):
		shown.append("room")
	if not SideNodes.edge_nodes(window, view, side, false).is_empty():
		shown.append("edge")
	return shown

func drawn_edges(draw: SideDraw) -> Dictionary[int, bool]:
	var out: Dictionary[int, bool] = {}
	if draw == null or draw.pieces == null or not draw.is_visible_in_tree():
		return out
	for tile: Vector4i in draw.built:
		if not draw.built[tile].is_visible_in_tree():
			continue
		var span: Vector2i = draw.span_of(tile)
		for at: int in range(span.x, span.x + span.y):
			var edge: int = draw.pieces.data.decode_u32(at * SidePieces.RECORD + 17)
			if not draw.pieces.shell_gap(edge, tile.x) and not draw.pieces.shell_wall(at) and draw.shows(edge):
				out[edge] = true
	return out

## The index of room `id`'s side `side`'s edge in the bake's file, where SideDraw draws it (SidePieces.draws()); -1 where it does not. The
## face's own key where the bake keyed that face alone (SidePieces.key_of(): a plank door's wall, a kit wall whose room across keeps its side).
func edge_of(window: MapWindow, id: String, side: int) -> int:
	var ways: EdgeWays = EdgeWays.of(window.catalogue, window.overlay)
	var pieces: SidePieces = SidePieces.of(ways) if ways != null and ways.baked_loaded() else null
	var key: String = pieces.key_of(ways, id, side) if pieces != null else ""
	return pieces.edge_index[key] if not key.is_empty() and pieces.draws(key) else -1

## The room's visible nodes on its copy of side `side` (SideNodes.copy_nodes()), less its face (RoomFaces' holder "Face"/"FaceLip"): ground
## under the side's foot, from its floor to the floor across, not a drawer of the side.
func wall_nodes(view: MapRoomView, side: int) -> Array[VisualInstance3D]:
	var found: Array[VisualInstance3D] = []
	for node: VisualInstance3D in SideNodes.copy_nodes(view, side, true):
		var up: Node = node.get_parent()
		while up != null and up != view and not str(up.name).begins_with("Face"):
			up = up.get_parent()
		if up == null or up == view:
			found.append(node)
	return found

## Whether `node` stands under a node named `holder` inside `view`: the sea cliff's face (SeaCliffs) is the room's face down to the sea, like
## RoomFaces' ground, not a course on the side: it stands on a cliff top's open side, which is open floor.
func under_named(node: Node, view: Node, holder: String) -> bool:
	var up: Node = node.get_parent()
	while up != null and up != view:
		if str(up.name) == holder:
			return true
		up = up.get_parent()
	return false

## The edges SideDraw has pieces of in the frame and storeys drawn, as {edge index: true}: all of them, or those of tiles within its reach.
func edges_drawn(draw: SideDraw, near: bool) -> Dictionary[int, bool]:
	var found: Dictionary[int, bool] = {}
	for tile: Vector4i in draw.drawn_keys():
		if near and not draw.within_reach(tile):
			continue
		var span: Vector2i = draw.span_of(tile)
		for at: int in range(span.x, span.x + span.y):
			found[draw.pieces.data.decode_u32(at * SidePieces.RECORD + 17)] = true
	return found

## The kit walls SideDraw shows of edges whose rooms are all left out with the body in `body` (f): "edge key" each.
func walls_left_out(draw: SideDraw, map: MapCatalogue, body: String) -> Array[String]:
	var found: Array[String] = []
	for tile: Vector4i in draw.built:
		if not draw.built[tile].is_visible_in_tree():
			continue
		var span: Vector2i = draw.span_of(tile)
		var seen: Dictionary[int, bool] = {}
		for at: int in range(span.x, span.x + span.y):
			var edge: int = draw.pieces.data.decode_u32(at * SidePieces.RECORD + 17)
			if seen.has(edge):
				continue
			seen[edge] = true
			var rooms: Array[String] = [draw.pieces.room_a[edge], draw.pieces.room_b[edge]]
			if rooms.any(func(room: String) -> bool: return not room.is_empty() and Storeys.drawn_with(map.layout, room, body)):
				continue
			var holder: Node = draw.built[tile].get_node_or_null(SideKitDraw.EDGE_PREFIX + draw.pieces.edges[edge].replace(":", "_").replace("|", "__"))
			if holder != null and (holder as Node3D).is_visible_in_tree():
				found.append(draw.pieces.edges[edge])
	return found

## What of the old opening builders stands in `view`'s copy of side `side`: the names of OLD_COURSE nodes and "barrier" for a bank or
## hedge run (RoomBorders.BARRIER); empty where none does.
func old_course(view: MapRoomView, side: int) -> PackedStringArray:
	var found: PackedStringArray = []
	var roots: Array[Node] = []
	if side < view.wall_shells.size():
		roots.append(view.wall_shells[side])
	if side < view.wall_groups.size():
		roots.append(view.wall_groups[side])
	for root: Node in roots:
		if root.is_in_group(RoomBorders.BARRIER) and not "barrier" in found:
			found.append("barrier")
		for node: Node in root.find_children("*", "", true, false):
			if node.is_in_group(RoomBorders.BARRIER) and not "barrier" in found:
				found.append("barrier")
			for name: String in OLD_COURSE:
				if str(node.name).begins_with(name) and not name in found and not (node is Node3D and not (node as Node3D).visible):
					found.append(name)   #
	return found

## Why the door on `view`'s side `side` has more than one drawer of its leaf where (e) wants one: "" where it has one at most. (FIX.794: the leaf is
## WayObject's, one to each face of the way and none in a doorway holder; no node of the old leaf drawers stands on the side.)
func leaf_off_arch(view: MapRoomView, side: int, way: String) -> String:
	if way in ["", "-"] or not view.doors.has(Grid.SIDES[side]) or MapPresentation.secret_door(view.door_entries[side]) \
			or RoomSides.stated_open(view, side) or view.freed_sides.has(side):   # (a copy the window freed: the door stands on the one shown, ARCH.15)
		return ""
	var ways: Array[WayObject] = WayObject.of_view(view).filter(func(one: WayObject) -> bool: return one.direction() == Grid.SIDES[side])
	if ways.size() > 1:
		return "%d WayObjects for one way %s" % [ways.size(), way]
	for holder: Node in [view.wall_groups[side], view.wall_shells[side]]:
		for node: Node in holder.find_children("*", "", true, false):
			if str(node.name).begins_with("DoorLeaf") or str(node.name).begins_with("DoorFrame"):
				return "a leaf drawn by the room beside WayObject's: %s on %s" % [node.name, way]
	return ""

## Whether room `id`'s side `side` lies on its cell's edge, where the bake's edge is: a room drawn smaller than its cell (a cottage, a barn)
## has its own walls on its rectangle inside the cell, another line than the bake's course on the cell's edge.
func on_cell_edge(map: MapCatalogue, id: String, side: int) -> bool:
	if SidePieces.place_of(map, id) != "small":
		return true
	var rect: Rect2 = map.layout.rect_of(id)
	var cell: Vector2 = Vector2(roundf(rect.get_center().x), roundf(rect.get_center().y))
	var at: float = [rect.position.x, rect.end.y, rect.end.x, rect.position.y][side]          # Grid.SIDES: west, north (+y), east, south
	var edge: float = [cell.x - 0.5, cell.y + 0.5, cell.x + 0.5, cell.y - 0.5][side]
	return absf(at - edge) < 0.01

## Check (k) over every room of the map: the faces whose own exit is a door not HIDDEN that the edge table or the bake makes a secret, and
## the ways into a place with its model off still kind `drawn`.
func secret_walls(map: MapCatalogue, pieces: SidePieces, ways: EdgeWays) -> Array[String]:
	var found: Array[String] = []
	var faces: int = 0
	var per_face: bool = false
	for id: String in map.rooms:
		var exits: Dictionary = map.exits_of(id)
		for side: int in range(Grid.SIDES.size()):
			var direction: String = Grid.SIDES[side]
			var own: Dictionary = exits.get(direction, {})
			var edge: EdgeWay = ways.baked_record(id, direction)
			per_face = per_face or edge != null and edge.discovery.has("secret_a")
			if edge != null and EdgeWays.unmodelled(edge) and edge.kind == EdgeWay.DRAWN:
				found.append("%s:%s a way in with its model off is still drawn" % [id, direction])
			if not MapPresentation.visible_exit(own) or not "DOOR" in own.get("flags", []) or MapPresentation.secret_door(own):
				continue
			faces += 1
			if bool(ways.looked(id, direction).get("secret", false)):
				found.append("%s:%s door look secret" % [id, direction])
			if edge == null or edge.b.is_empty() or not edge.kind in [EdgeWay.OPENING, EdgeWay.DRAWN]:
				continue        # a way to no room across (void: a jump) is another rule's
			var key: String = pieces.key_of(ways, id, side)
			if pieces.draws(key) and not pieces.city_edges.has(key) and not pieces.held.has(key) and not pieces.entrances.has(key):   # held: nothing laid, a reason row
				found.append("%s:%s %s with no entrance" % [id, direction, "laid alone" if key.ends_with("|") else "laid by its pair"])
	if not per_face:
		print("(k) skipped: the edge table predates FIX.434 (no per-face secrecy): the next edge bake and bake write it")
		return []
	print("(k) %d faces with a door not HIDDEN, %d made a secret" % [faces, found.size()])
	return found

func run() -> void:
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	var map: MapCatalogue = app.catalogue
	check(EdgeWays.of(map, app.window.overlay).baked_current(),
		"(l) the bake's edge table read on the loader's thread answers under the committed map's stamp, not the loader's")
	var terrain: WorldTerrainScript = app.world_terrain
	if map.layout.has_land() and terrain.surface != null and terrain.surface.loaded:
		var drawn_now: Image = WorldTerrainScript.country_image(map, terrain.surface, map.layout)
		check(terrain.country != null and terrain.country.get_data() == drawn_now.get_data(),
			"(m) the land's country picture shown is the committed layout's (stamp %s), not one made on the loader's thread before commit()" % map.layout.world_stamp())
	map.discovery.configure(map, {}, false)
	for id: String in PLACES:
		if not map.rooms.has(id):
			skip("the map has no room %s" % id)
			return
	var window: MapWindow = app.window
	var counted: Dictionary[String, bool] = {}
	var by_category: Dictionary[String, int] = {}
	var by_shown: Dictionary[String, int] = {}
	var unbuilt: int = 0
	var twice: Array[String] = []
	var not_bake: Array[String] = []
	var ways_baked: int = 0
	var ways_seen: Dictionary[String, bool] = {}
	var ways_old: Array[String] = []
	var city_by_bake: Array[String] = []
	var open_built: Array[String] = []
	var open_count: int = 0
	var old_on_bake: Array[String] = []
	var not_small: Array[String] = []
	var sea_cliff_wrong: Array[String] = []
	var old_decides: Array[String] = []
	var by_old: Dictionary[String, int] = {}
	var old_seen: Dictionary[String, bool] = {}
	var kit_doors: int = 0
	var shell_shown: Array[String] = []
	var shell_count: int = 0
	var off_arch: Array[String] = []
	var local_bake: int = 0
	var local_drawn: int = 0
	var lacking: Array[String] = []
	var left_out: Array[String] = []
	# The edges the bake closes with no piece, as nothing is meant to stand there: the raised land's own cut, a city's interface (SidePieces._mark_closed()).
	var bare: Dictionary[int, bool] = {}
	var all_pieces: SidePieces = SidePieces.of(EdgeWays.of(map, window.overlay))
	var fresh_ways := EdgeWays.new(map, window.overlay, map.layout)
	fresh_ways.use_baked()
	var fresh_pieces: SidePieces = SidePieces.of(fresh_ways)
	check(all_pieces.judged_on == map.layout.version and fresh_pieces != null and all_pieces.closed == fresh_pieces.closed,
		"(l) the side pieces read on the loader's thread are judged on the layout as committed (version %d, judged on %d): the same edges drawn as a table read now"
		% [map.layout.version, all_pieces.judged_on])
	for key: String in all_pieces.land_edges + all_pieces.interface + PackedStringArray(all_pieces.held.keys()):   # held: a twin's pieces on its line show it (S4 K2)
		if all_pieces.edge_index.has(key):
			bare[all_pieces.edge_index[key]] = true
	var open_walled: Array[String] = secret_walls(map, all_pieces, EdgeWays.of(map, window.overlay))
	check(open_walled.is_empty(), "(k) A face whose own exit is a door not HIDDEN is no secret's whole wall, and no way in is left to a model that is off (%d are): %s" % [
		open_walled.size(), open_walled.slice(0, SHOWN)])
	for place: String in PLACES:
		app.navigator.confirm_room(place, true)
		window.reload_visuals(true)
		await await_until(func() -> bool: return window.drawn_whole(), 120.0, "the window round %s" % place)
		window.settle_now()
		for frame: int in range(10):
			await process_frame
		var draw: SideDraw = SideNodes.side_draw_of(window)
		await await_until(func() -> bool: return draw.waiting().is_empty(), 60.0, "SideDraw's tiles round %s" % place)
		var present: Dictionary[int, bool] = SideNodes.side_draw_edges(draw)
		left_out.append_array(walls_left_out(draw, map, window.current))
		var really: Dictionary[int, bool] = drawn_edges(draw)
		var in_frame: Dictionary[int, bool] = edges_drawn(draw, false)
		var in_reach: Dictionary[int, bool] = edges_drawn(draw, true)
		for id: String in window.views:
			var view: MapRoomView = window.views[id]
			var exits: Dictionary = map.exits_of(id)
			for side: int in range(Grid.SIDES.size()):
				if not old_seen.has(id + ":" + str(side)) and not view.freed_sides.has(side):
					old_seen[id + ":" + str(side)] = true
					var city_side: bool = SidePieces.city_draws(map, window.overlay, id, side)
					by_old["city" if city_side else "none"] = by_old.get("city" if city_side else "none", 0) + 1
					if not city_side and SidePieces.drawer_of(map, window.overlay, id, side) != "bake":
						var stands: PackedStringArray = old_course(view, side)
						var own: Array = wall_nodes(view, side).filter(func(n: Node) -> bool: return not under_named(n, view, "SeaCliff"))   # (the sea cliff's face, as (g))
						if not exits.has(Grid.SIDES[side]) and on_cell_edge(map, id, side) and not own.is_empty():
							stands.append("%d nodes" % own.size())
						if not stands.is_empty():
							old_decides.append("%s:%s (%s) %s" % [id, Grid.SIDES[side], map.rooms[id].get("name", ""), ", ".join(stands)])
				if exits.has(Grid.SIDES[side]) and SidePieces.drawer_of(map, window.overlay, id, side) == "shell" \
						and not ways_seen.has(id + ":" + str(side)):
					ways_seen[id + ":" + str(side)] = true
					shell_count += 1
					var on_shell: PackedStringArray = drawers_of(window, view, id, side, really)
					if not on_shell.is_empty() or not wall_nodes(view, side).is_empty():
						shell_shown.append("%s:%s (%s) %s" % [id, Grid.SIDES[side], map.rooms[id].get("name", ""), "+".join(on_shell)])
				if exits.has(Grid.SIDES[side]) and not ways_seen.has(id + ":" + str(side)) \
						and SidePieces.drawer_of(map, window.overlay, id, side) == "bake":
					ways_seen[id + ":" + str(side)] = true
					ways_baked += 1
					var old: PackedStringArray = old_course(view, side)
					var pieces: SidePieces = SidePieces.of(EdgeWays.of(map, window.overlay))
					if not pieces.drawn_side(EdgeWays.of(map, window.overlay), id, side):
						old.append("not drawn by SideDraw")
					if not old.is_empty():
						ways_old.append("%s:%s (%s) %s" % [id, Grid.SIDES[side], map.rooms[id].get("name", ""), ", ".join(old)])
					var way: String = pieces.kit_way(EdgeWays.of(map, window.overlay), id, side)
					kit_doors += 1 if view.doors.has(Grid.SIDES[side]) and not way in ["", "-"] else 0
					var why: String = leaf_off_arch(view, side, way)
					if not why.is_empty():
						off_arch.append("%s:%s (%s) %s" % [id, Grid.SIDES[side], map.rooms[id].get("name", ""), why])
				if exits.has(Grid.SIDES[side]) or counted.has(id + ":" + str(side)):
					continue
				counted[id + ":" + str(side)] = true
				var category: String = SidePieces.drawer_of(map, window.overlay, id, side)
				var shown: PackedStringArray = drawers_of(window, view, id, side, present)
				by_category[category] = by_category.get(category, 0) + 1
				var word: String = "+".join(shown) if not shown.is_empty() else "none"
				by_shown[category + " > " + word] = by_shown.get(category + " > " + word, 0) + 1
				var label: String = "%s:%s (%s, %s) %s shown by %s" % [id, Grid.SIDES[side], map.rooms[id].get("name", ""),
					SidePieces.place_of(map, id), category, word]
				if shown.size() > 1:
					twice.append(label)
				if category == "open":
					open_count += 1
					var own_nodes: Array = wall_nodes(view, side).filter(func(n: Node) -> bool: return not under_named(n, view, "SeaCliff"))
					var open_record: EdgeWay = EdgeWays.of(map, window.overlay).baked_record(id, Grid.SIDES[side])
					if not (shown.size() == 1 and shown[0] == "room" and own_nodes.is_empty()) and (not shown.is_empty() or (open_record != null and all_pieces.draws(open_record.key))):
						open_built.append(label + " " + ", ".join(own_nodes.slice(0, 4).map(func(n: Node) -> String: return str(view.get_path_to(n)))))
				if category == "bake" and not wall_nodes(view, side).is_empty():
					old_on_bake.append(label)
				if category == "shell":
					shell_count += 1
					var on_side: PackedStringArray = drawers_of(window, view, id, side, really)
					if not on_side.is_empty() or not wall_nodes(view, side).is_empty():
						shell_shown.append(label + " " + "+".join(on_side))
				if not category in ["shell", "bake", "city", "open", "sea_cliff"]:
					not_small.append(label)
				# A sea cliff's edge (FIX.617 item 5): the cliff room's SeaCliffs face is its one drawer; the room of water across shows nothing.
				if category == "sea_cliff":
					var cliff_top: bool = MapPresentation.sea_cliff(window.catalogue, window.overlay, id, side)
					var face: bool = side < view.wall_groups.size() and view.wall_groups[side].find_child("SeaCliff", true, false) != null
					if (cliff_top and not face) or (not cliff_top and not shown.is_empty()) or "SideDraw" in shown:
						sea_cliff_wrong.append(label + (" with no SeaCliff face" if cliff_top and not face else ""))
				if category == "city" and "SideDraw" in shown:
					city_by_bake.append(label)
				if category == "bake":
					if SidePieces.place_of(map, id) == "local":
						local_bake += 1
						local_drawn += 1 if shown == PackedStringArray(["SideDraw"]) else 0
					var index: int = edge_of(window, id, side)
					if shown.is_empty() and (index < 0 or (in_reach.has(index) and not all_pieces.held.has(all_pieces.edges[index])) or (not in_frame.has(index) and not bare.has(index))):
						lacking.append(label)
					elif shown.is_empty():
						unbuilt += 1
					elif shown != PackedStringArray(["SideDraw"]):
						not_bake.append(label)
	print("One drawer: %d closed sides, %d drawn by more than one drawer, %d of `bake` shown by another drawer, %d of `bake` past SideDraw's reach, %d of `bake` shown by none within it" % [
		counted.size(), twice.size(), not_bake.size(), unbuilt, lacking.size()])
	for category: String in SidePieces.DRAWERS:
		print("  %-10s %d" % [category, by_category.get(category, 0)])
	var keys: Array = by_shown.keys()
	keys.sort()
	for key: String in keys:
		print("    %-32s %d" % [key, by_shown[key]])
	print("Ways the bake draws: %d sides with an exit, %d with an old opening builder's course" % [ways_baked, ways_old.size()])
	for label: String in twice.slice(0, SHOWN) + not_bake.slice(0, SHOWN) + lacking.slice(0, SHOWN) + ways_old.slice(0, SHOWN):
		print("  " + label)
	print("Local rooms: %d `bake` sides, %d shown by SideDraw alone" % [local_bake, local_drawn])
	var drawn_sides: int = 0
	var drawn_wrong: Array[String] = []
	var map_ways: EdgeWays = EdgeWays.of(map, window.overlay)
	for room: String in map.rooms:
		for side: int in range(Grid.SIDES.size()):
			var drawn_record: EdgeWay = map_ways.baked_record(room, Grid.SIDES[side])
			if drawn_record == null or drawn_record.kind != EdgeWay.DRAWN:
				continue
			drawn_sides += 1
			var drawer: String = SidePieces.drawer_of(map, window.overlay, room, side)
			if drawer in ["no_record", "opening", "door"]:
				drawn_wrong.append("%s %s: %s" % [room, Grid.SIDES[side], drawer])
	check(drawn_wrong.is_empty(), "A side whose baked edge is DRAWN is the way in's or the bake's, never the room's own guess (%d of %d are): %s" % [
		drawn_wrong.size(), drawn_sides, drawn_wrong.slice(0, SHOWN)])
	check(local_bake == 0 or local_drawn > 0, "Where the bake draws a side of a room in a frame, SideDraw shows it there (%d of %d)" % [local_drawn, local_bake])
	check(counted.size() >= 50, "The places hold closed sides to count (%d)" % counted.size())
	check(twice.is_empty(), "No closed side is drawn by more than one drawer (%d are): %s" % [twice.size(), twice.slice(0, SHOWN)])
	check(not_bake.is_empty(), "Where drawer_of() says `bake`, no drawer but SideDraw shows (%d do): %s" % [not_bake.size(), not_bake.slice(0, SHOWN)])
	check(lacking.is_empty(), "Where drawer_of() says `bake`, SideDraw shows the side within its reach (%d none does): %s" % [lacking.size(), lacking.slice(0, SHOWN)])
	check(city_by_bake.is_empty(), "Where a city draws a side itself, or beside it, SideDraw shows nothing (%d it does): %s" % [
		city_by_bake.size(), city_by_bake.slice(0, SHOWN)])
	check(ways_old.is_empty(), "Where the bake draws an opening's or a door's side, no old opening builder stands there (%d do): %s" % [
		ways_old.size(), ways_old.slice(0, SHOWN)])
	check(old_on_bake.is_empty(), "No node of the room's own builders stands on a side the bake draws, wherever the room is drawn (%d do): %s" % [
		old_on_bake.size(), old_on_bake.slice(0, SHOWN)])
	print("Sides the cave shell draws: %d, with a side piece or a room's own wall: %d" % [shell_count, shell_shown.size()])
	check(shell_shown.is_empty(), "Where the cave shell draws a side, no side piece and no wall of the room's own stands (%d do): %s" % [
		shell_shown.size(), shell_shown.slice(0, SHOWN)])
	check(not_small.is_empty(), "Every closed side is owned by the cave shell, the bake, a city, an open floor or a sea cliff's face (%d are not): %s" % [
		not_small.size(), not_small.slice(0, SHOWN)])
	check(sea_cliff_wrong.is_empty(), "A sea cliff's edge is drawn by its cliff room's SeaCliffs face alone (%d are not): %s" % [
		sea_cliff_wrong.size(), sea_cliff_wrong.slice(0, SHOWN)])
	print("Old builders (a city's own sides, SidePieces.city_draws()): %s" % [by_old])
	check(old_decides.is_empty(), "No old builder decides a side but a city's own (%d do): %s" % [old_decides.size(), old_decides.slice(0, SHOWN)])
	print("One-way floors (`open`): %d sides, %d with something built" % [open_count, open_built.size()])
	check(open_built.is_empty(), "Nothing is built on a one-way floor, no bake piece and no old builder's node (%d are): %s" % [open_built.size(), open_built.slice(0, SHOWN)])
	print("Doors in the bake's kit doorways: %d, %d with no leaf in the doorway" % [kit_doors, off_arch.size()])
	check(kit_doors > 0, "The places hold doors in kit doorways the bake draws (%d)" % kit_doors)
	check(off_arch.is_empty(), "A door in a kit doorway the bake draws hangs its leaf in it (%d do not): %s" % [off_arch.size(), off_arch.slice(0, SHOWN)])
	check(left_out.is_empty(), "SideDraw shows no wall of rooms left out with the body (%d it does): %s" % [left_out.size(), left_out.slice(0, SHOWN)])
	end_test(0)
