# tier: map
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const SideNodes = preload("res://tools/lib/side_nodes.gd")
const PLACES: Array[String] = ["118668", "2840", "117864", "110445", "1589", "34062", "18808", "255", "606", "761", "11350", "99388"]
const SHOWN: int = 8
const OLD_COURSE: PackedStringArray = ["Fence", "GatePost", "DoorArch", "Mouth"]

var app: MapExplorer

func _initialize() -> void: call_deferred("run")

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
		var posed: Dictionary = draw.posed_of(tile)
		var edges := PackedInt32Array(posed["edges"])
		var mask: PackedByteArray = draw.mask_of(tile, posed)
		for k: int in edges.size():
			if mask[k] & SideDraw.ROWS_SHOWN:
				out[edges[k]] = true
	return out

func edge_of(window: MapWindow, id: String, side: int) -> int:
	var ways: BakedEdges = BakedEdges.of(window.catalogue)
	var pieces: SidePieces = SidePieces.of(ways) if ways != null and ways.loaded() else null
	var key: String = pieces.key_of(ways, id, side) if pieces != null else ""
	return pieces.edge_index[key] if not key.is_empty() and pieces.draws(key) else -1

func wall_nodes(view: MapRoomView, side: int) -> Array[VisualInstance3D]:
	var found: Array[VisualInstance3D] = []
	for node: VisualInstance3D in SideNodes.copy_nodes(view, side, true):
		var up: Node = node.get_parent()
		while up != null and up != view and not str(up.name).begins_with("Face"):
			up = up.get_parent()
		if up == null or up == view:
			found.append(node)
	return found

func under_named(node: Node, view: Node, holder: String) -> bool:
	var up: Node = node.get_parent()
	while up != null and up != view:
		if str(up.name) == holder:
			return true
		up = up.get_parent()
	return false

func edges_drawn(draw: SideDraw, near: bool) -> Dictionary[int, bool]:
	var found: Dictionary[int, bool] = {}
	for tile: Vector4i in draw.drawn_keys():
		if near and not draw.within_reach(tile):
			continue
		for edge: int in PackedInt32Array(draw.posed_of(tile)["edges"]):
			if edge >= 0:
				found[edge] = true
	return found

func walls_left_out(draw: SideDraw, map: MapCatalogue, body: String) -> Array[String]:
	var found: Array[String] = []
	for tile: Vector4i in draw.built:
		if not draw.built[tile].is_visible_in_tree():
			continue
		for edge: int in PackedInt32Array(draw.posed_of(tile)["edges"]):
			if edge < 0:
				continue
			var rooms: Array[String] = [draw.pieces.room_a[edge], draw.pieces.room_b[edge]]
			if rooms.any(func(room: String) -> bool: return not room.is_empty() and StoreyRead.drawn_with(map.layout, room, body)):
				continue
			var holder: Node = draw.built[tile].get_node_or_null(SideKitDraw.EDGE_PREFIX + draw.pieces.edges[edge].replace(":", "_").replace("|", "__"))
			if holder != null and (holder as Node3D).is_visible_in_tree() and holder.get_children().any(func(layer: Node) -> bool: return (layer as Node3D).visible):
				found.append(draw.pieces.edges[edge])
	return found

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
					found.append(name)
	return found

func leaf_off_arch(view: MapRoomView, side: int, way: String) -> String:
	if way in ["", "-"] or not view.doors.has(Grid.SIDES[side]) or TypedRead.flag(view.door_entries[side], "secret") \
			or RoomSides.stated_open(view, side) or view.freed_sides.has(side):
		return ""
	var ways: Array[WayObject] = WayObject.of_view(view).filter(func(one: WayObject) -> bool: return one.direction() == Grid.SIDES[side])
	if ways.size() > 1:
		return "%d WayObjects for one way %s" % [ways.size(), way]
	for holder: Node in [view.wall_groups[side], view.wall_shells[side]]:
		for node: Node in holder.find_children("*", "", true, false):
			if str(node.name).begins_with("DoorLeaf") or str(node.name).begins_with("DoorFrame"):
				return "a leaf drawn by the room beside WayObject's: %s on %s" % [node.name, way]
	return ""

func on_cell_edge(map: MapCatalogue, id: String, side: int) -> bool:
	if SidePieces.place_of(map, id) != "small":
		return true
	var rect: Rect2 = map.layout.rect_of(id)
	var cell: Vector2 = Vector2(roundf(rect.get_center().x), roundf(rect.get_center().y))
	var at: float = [rect.position.x, rect.end.y, rect.end.x, rect.position.y][side]
	var edge: float = [cell.x - 0.5, cell.y + 0.5, cell.x + 0.5, cell.y - 0.5][side]
	return absf(at - edge) < 0.01

func bare_cave_way(edge: EdgeWay) -> bool:
	var prop: Dictionary = edge.doorway_prop
	return TypedRead.text(edge.portal, "icon") == "cave" and edge.door.is_empty() \
		and (prop.is_empty() or TypedRead.flag(prop, "dropped")) \
		and not edge.closure_a.get("accent") and not edge.closure_b.get("accent")

func secret_walls(map: MapCatalogue, pieces: SidePieces, ways: BakedEdges) -> Array[String]:
	var found: Array[String] = []
	var faces: int = 0
	var per_face: bool = false
	for id: String in map.room_table.ids():
		var exits: Dictionary = map.exits_of(id)
		for side: int in range(Grid.SIDES.size()):
			var direction: String = Grid.SIDES[side]
			var own: Dictionary = exits.get(direction, {})
			var edge: EdgeWay = ways.record(id, direction)
			per_face = per_face or edge != null and edge.discovery.has("secret_a")
			if edge != null and edge.kind == EdgeWay.DRAWN and edge.passage != EdgeWay.VERTICAL \
					and TypedRead.text(edge.portal, "look") == "none" and not bare_cave_way(edge):
				found.append("%s:%s a way in with its model off is still drawn" % [id, direction])
			if not ExitRule.exit_of(own) or not "DOOR" in own.get("flags", []) or "HIDDEN" in own.get("door_flags", []):
				continue
			faces += 1
			if TypedRead.flag(ways.door(id, direction), "secret"):
				found.append("%s:%s door look secret" % [id, direction])
			if edge == null or edge.b.is_empty() or not edge.kind in [EdgeWay.OPENING, EdgeWay.DRAWN]:
				continue
			var key: String = pieces.key_of(ways, id, side)
			if pieces.draws(key) and not pieces.interface_edges.has(key) and not pieces.held.has(key) and not pieces.entrances.has(key):
				found.append("%s:%s %s with no entrance" % [id, direction, "laid alone" if key.ends_with("|") else "laid by its pair"])
	if not per_face:
		print("(k) skipped: the edge table predates FIX.434 (no per-face secrecy): the next edge bake and bake write it")
		return []
	print("(k) %d faces with a door not HIDDEN, %d made a secret" % [faces, found.size()])
	return found

func far_grounds(window: MapWindow) -> Array[String]:
	var found: Array[String] = []
	if not TileStore.of(window.catalogue).frames.has(str(window.active_frame)):
		return found
	var here: Vector2 = SurroundMesh.window_rect(window.catalogue.layout.rect_of(window.current), window.origin).get_center()
	for hole: Dictionary in window.surround.current_holes():
		var rect: Rect2 = hole["rect"]
		if TypedRead.flag(hole, "virtual") and str(hole["sky"]) == BakedRooms.OPEN \
				and not (here.x > rect.position.x and here.x < rect.end.x) and not (here.y > rect.position.y and here.y < rect.end.y):
			found.append("%s sees %s" % [window.current, rect])
	return found

func rock_walls(map: MapCatalogue, pieces: SidePieces) -> void:
	var shells: TileStore = TileStore.of(map)
	var bare: Array[String] = []
	var told: Array[String] = []
	var closed: int = 0
	var gated: int = 0
	var hidden: int = 0
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	for key: String in pieces.edges:
		var edge: int = pieces.edge_index[key]
		var rooms: Array[String] = [pieces.room_a[edge], pieces.room_b[edge]]
		if SidePieces.pseudo(key) or not pieces.rock_wall(shells, edge):
			continue
		var built: String = rooms[1] if shells.owns(rooms[0]) else rooms[0]
		var face: Array = SidePieces.sides_of(key)[1 if shells.owns(rooms[0]) else 0]
		var rows_stand: bool = SidePieces.drawer_of(map, built, int(face[1])) != "shell"
		var way: bool = pieces.entrances.has(key)
		closed += 0 if way else 1
		gated += 1 if way else 0
		if not rows_stand:
			bare.append(key)
		if DiscoveryPolicy.row_conceals(TypedRead.dict(WayRecords.sides(map), key)):
			hidden += 1
			if not SideKitDraw.closes_edge(map, key):
				told.append(key)
	policy.configure(map, {}, false)
	check(closed > 0 and gated > 0 and hidden > 0, "(m) The map has kit walls between built rooms and cave rooms: %d closed, %d with a way, %d of them hidden" % [closed, gated, hidden])
	check(bare.is_empty(), "(m) The bake's wall between a built room and a cave room of one frame stands (%d do not): %s" % [bare.size(), bare.slice(0, SHOWN)])
	check(told.is_empty(), "(m) A hidden way the player does not know stands as the whole wall beside a cave (%d do not): %s" % [told.size(), told.slice(0, SHOWN)])

func cave_kit_seams(map: MapCatalogue, pieces: SidePieces) -> void:
	var shells: TileStore = TileStore.of(map)
	var draw: SideDraw = SideDraw.new()
	draw.catalogue = map
	draw.take_pieces(pieces)
	var chunks := SideChunks.new()
	if not chunks.read(MapBake.in_map(map, SideChunks.FILE)):
		check(false, "(n) the bake has side chunks")
		draw.free()
		return
	var kits := SideKitDraw.new()
	var seams: Dictionary[String, bool] = {}
	var gates: Dictionary[String, bool] = {}
	var flat: Array[String] = []
	var spilt: Array[String] = []
	for tile: Vector4i in chunks.where:
		var decoded: Dictionary = SideChunks.decode(chunks.blob(tile))
		if decoded.is_empty():
			continue
		var game_edges := PackedInt32Array()
		for key: String in decoded["edges"] as PackedStringArray:
			game_edges.append(pieces.edge_index.get(key, -1))
		decoded.merge({"game_edges": game_edges, "drawn": PackedStringArray(), "count": 0}, true)
		var posed: Dictionary = SideDraw.pose_chunk(decoded, pieces, {}, {})
		var prepared: Dictionary = draw.kit_prepared(posed)
		for edge: String in prepared["groups"]:
			if not pieces.edge_index.has(edge):
				continue
			var cave_colour := pieces.cave_rock(shells, pieces.edge_index[edge])
			if cave_colour.is_empty():
				continue
			var cave := Vector3.ZERO
			for face: Array in SidePieces.sides_of(edge):
				if shells.owns(str(face[0])):
					cave = -RectIndex.side_normal(int(face[1]))
			var ours: Dictionary[Mesh, String] = {}
			var both_rooms: Dictionary[Mesh, bool] = {}
			var lone: Dictionary[Mesh, bool] = {}
			var original: Dictionary[Array, ShaderMaterial] = {}
			for row: Array in (prepared["groups"][edge] as Dictionary).values():
				var facts: Dictionary = pieces.kit_meshes.get(str(row[0]), {})
				var path: String = TypedRead.text(facts, "path")
				if WallKits.bare_rock(path.trim_prefix("res://assets/").get_basename()):
					var shape: Mesh = kits.mesh_of(str(row[0]), facts)
					if shape == null:
						check(false, "(n) missing cave kit mesh %s on %s" % [row[0], edge])
						continue
					ours[shape] = str(row[0])
					both_rooms[shape] = path.get_file().begins_with("gate")
					var plan := Rect2(shape.get_aabb().position.x, shape.get_aabb().position.z, shape.get_aabb().size.x, shape.get_aabb().size.z)
					lone[shape] = plan.size.x > 0.4 and plan.size.y > 0.4 and plan.grow(-0.2).has_point(Vector2.ZERO)
					var own := kits.material_of(shape, str(row[0]), row[1], int(row[2]), facts)
					for pose: Transform3D in SideKitDraw.poses_of(row[4]):
						original[[shape, pose]] = own
			if ours.is_empty():
				continue
			var shell := RockSkin.shared(Color(cave_colour), SideKitDraw.NATURAL_STONE)
			var plane := SideKitDraw.wall_line(pieces, edge, shells.owned, map.layout, tile)
			var line := Vector3(plane.x, plane.y, plane.z)
			var holder := Node3D.new()
			kits.build(pieces, holder, {"tile": tile, "groups": {edge: prepared["groups"][edge]}, "locals": prepared["locals"], "lines": prepared["lines"]}, map)
			for layer: Node in holder.find_children("*", "MultiMeshInstance3D", true, false):
				var multi: MultiMesh = (layer as MultiMeshInstance3D).multimesh
				if not ours.has(multi.mesh):
					continue
				var material := (layer as MultiMeshInstance3D).material_override as ShaderMaterial
				var rock: bool = material == shell
				if both_rooms[multi.mesh]:
					gates["%s %s" % [edge, ours[multi.mesh]]] = true
					if not rock:
						flat.append("%s %s" % [edge, ours[multi.mesh]])
					continue
				for pose: Transform3D in SideKitDraw.poses_of(multi.buffer):
					var body: Vector3 = pose.origin - line if lone[multi.mesh] else pose * multi.mesh.get_aabb().get_center() - pose.origin
					if body.dot(cave) > 0.0:
						seams[edge] = true
						if not rock:
							flat.append("%s %s" % [edge, ours[multi.mesh]])
					elif material == null or material != original.get([multi.mesh, pose]):
						spilt.append("%s %s" % [edge, ours[multi.mesh]])
			holder.free()
	draw.free()
	print("(n) %d seams have cave kit walls towards the cave, %d cave kit gates checked" % [seams.size(), gates.size()])
	check(not seams.is_empty() and not gates.is_empty() and flat.is_empty(), "(n) cave-side walls, spurs and gates wear the cave rock (%d flat): %s" % [flat.size(), flat.slice(0, SHOWN)])
	check(spilt.is_empty(), "(n) built-side pieces keep their original material (%d changed): %s" % [spilt.size(), spilt.slice(0, SHOWN)])

func run() -> void:
	app = load("res://scenes/world.tscn").instantiate() as MapExplorer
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
	var window: MapWindow = app.window
	var ways: BakedEdges = BakedEdges.of(map)
	var edge_path: String = WorldPack.twin_of(MapBake.in_map(map, BakedEdges.NAME))
	var edges_ready: bool = ways != null and ways.loaded() and ways.catalogue_of() == window.catalogue \
		and ways.rows.path == edge_path and TypedRead.int_val(ways.rows.head("rooms")) == map.room_table.size()
	check(edges_ready, "(l) the committed window uses the edge table from its bake folder with a matching room count (%s)" % edge_path)
	if not edges_ready:
		end_test(1)
		return
	DiscoveryPolicy.of(map).configure(map, {}, false)
	for id: String in PLACES:
		if not map.room_table.has(id):
			skip("the map has no room %s" % id)
			return
	var all_pieces: SidePieces = SidePieces.of(ways)
	if all_pieces == null:
		check(false, "The committed map has baked side pieces")
		end_test(1)
		return
	rock_walls(map, all_pieces)
	cave_kit_seams(map, all_pieces)
	var plates: Array[String] = []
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
	var old_seen: Dictionary[String, bool] = {}
	var kit_doors: int = 0
	var shell_shown: Array[String] = []
	var shell_count: int = 0
	var off_arch: Array[String] = []
	var local_bake: int = 0
	var local_drawn: int = 0
	var lacking: Array[String] = []
	var left_out: Array[String] = []
	var bare: Dictionary[int, bool] = {}
	for key: String in all_pieces.land_edges + all_pieces.interface + PackedStringArray(all_pieces.held.keys()):
		if all_pieces.edge_index.has(key):
			bare[all_pieces.edge_index[key]] = true
	var open_walled: Array[String] = secret_walls(map, all_pieces, ways)
	check(open_walled.is_empty(), "(k) A face whose own exit is a door not HIDDEN is no secret's whole wall, and no way in is left to a model that is off (%d are): %s" % [
		open_walled.size(), open_walled.slice(0, SHOWN)])
	for place: String in PLACES:
		app.navigator.confirm_room(place, true)
		window.reload_visuals(true)
		await await_until(func() -> bool: return window.drawn_whole(), 120.0, "the window round %s" % place)
		window.settle_now()
		for frame: int in range(10):
			await process_frame
		plates.append_array(far_grounds(window))
		var draw: SideDraw = SideNodes.side_draw_of(window)
		await await_until(func() -> bool: return SideNodes.side_draw_whole(draw), 60.0, "SideDraw's tiles round %s" % place)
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
					if SidePieces.drawer_of(map, id, side) != "bake":
						var stands: PackedStringArray = old_course(view, side)
						var own: Array = wall_nodes(view, side).filter(func(n: Node) -> bool: return not under_named(n, view, "SeaCliff"))
						if not exits.has(Grid.SIDES[side]) and on_cell_edge(map, id, side) and not own.is_empty():
							stands.append("%d nodes" % own.size())
						if not stands.is_empty():
							old_decides.append("%s:%s (%s) %s" % [id, Grid.SIDES[side], map.room_table.name_of(id), ", ".join(stands)])
				if exits.has(Grid.SIDES[side]) and SidePieces.drawer_of(map, id, side) == "shell" \
						and not ways_seen.has(id + ":" + str(side)):
					ways_seen[id + ":" + str(side)] = true
					shell_count += 1
					var on_shell: PackedStringArray = drawers_of(window, view, id, side, really)
					if not on_shell.is_empty() or not wall_nodes(view, side).is_empty():
						shell_shown.append("%s:%s (%s) %s" % [id, Grid.SIDES[side], map.room_table.name_of(id), "+".join(on_shell)])
				if exits.has(Grid.SIDES[side]) and not ways_seen.has(id + ":" + str(side)) \
						and SidePieces.drawer_of(map, id, side) == "bake":
					ways_seen[id + ":" + str(side)] = true
					ways_baked += 1
					var old: PackedStringArray = old_course(view, side)
					if not all_pieces.drawn_side(ways, id, side):
						old.append("not drawn by SideDraw")
					if not old.is_empty():
						ways_old.append("%s:%s (%s) %s" % [id, Grid.SIDES[side], map.room_table.name_of(id), ", ".join(old)])
					var way: String = all_pieces.kit_way(ways, id, side)
					kit_doors += 1 if view.doors.has(Grid.SIDES[side]) and not way in ["", "-"] else 0
					var why: String = leaf_off_arch(view, side, way)
					if not why.is_empty():
						off_arch.append("%s:%s (%s) %s" % [id, Grid.SIDES[side], map.room_table.name_of(id), why])
				if exits.has(Grid.SIDES[side]) or counted.has(id + ":" + str(side)):
					continue
				counted[id + ":" + str(side)] = true
				var category: String = SidePieces.drawer_of(map, id, side)
				var shown: PackedStringArray = drawers_of(window, view, id, side, present)
				by_category[category] = by_category.get(category, 0) + 1
				var word: String = "+".join(shown) if not shown.is_empty() else "none"
				by_shown[category + " > " + word] = by_shown.get(category + " > " + word, 0) + 1
				var label: String = "%s:%s (%s, %s) %s shown by %s" % [id, Grid.SIDES[side], map.room_table.name_of(id),
					SidePieces.place_of(map, id), category, word]
				if shown.size() > 1:
					twice.append(label)
				if category == "open":
					open_count += 1
					var own_nodes: Array = wall_nodes(view, side).filter(func(n: Node) -> bool: return not under_named(n, view, "SeaCliff"))
					var open_record: EdgeWay = ways.record_at(id, side)
					if not (shown.size() == 1 and shown[0] == "room" and own_nodes.is_empty()) and (not shown.is_empty() or (open_record != null and all_pieces.draws(open_record.key))):
						open_built.append(label + " " + ", ".join(own_nodes.slice(0, 4).map(func(n: Node) -> String: return str(view.get_path_to(n)))))
				if category == "bake" and not wall_nodes(view, side).is_empty():
					old_on_bake.append(label)
				if category == "shell":
					shell_count += 1
					var on_side: PackedStringArray = drawers_of(window, view, id, side, really)
					if not on_side.is_empty() or not wall_nodes(view, side).is_empty():
						shell_shown.append(label + " " + "+".join(on_side))
				if not category in ["shell", "bake", "interface", "open", "sea_cliff"]:
					not_small.append(label)
				if category == "sea_cliff":
					var cliff_top: bool = BakedRooms.on_side(map, id, "sea_cliff", side)
					var face: bool = side < view.wall_groups.size() and view.wall_groups[side].find_child("SeaCliff", true, false) != null
					if (cliff_top and not face) or (not cliff_top and not shown.is_empty()) or "SideDraw" in shown:
						sea_cliff_wrong.append(label + (" with no SeaCliff face" if cliff_top and not face else ""))
				if category == "interface" and "SideDraw" in shown:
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
	check(plates.is_empty(), "(n) In a cave the ground outside a way out lies only before a room that looks out over it: %s" % [plates.slice(0, SHOWN)])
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
	for room: String in map.room_table.ids():
		for side: int in range(Grid.SIDES.size()):
			var drawn_record: EdgeWay = ways.record_at(room, side)
			if drawn_record == null or drawn_record.kind != EdgeWay.DRAWN:
				continue
			drawn_sides += 1
			var drawer: String = SidePieces.drawer_of(map, room, side)
			if drawer in ["no_record", "opening", "door"]:
				drawn_wrong.append("%s %s: %s" % [room, Grid.SIDES[side], drawer])
	check(drawn_wrong.is_empty(), "A side whose baked edge is DRAWN is the way in's or the bake's, never the room's own guess (%d of %d are): %s" % [
		drawn_wrong.size(), drawn_sides, drawn_wrong.slice(0, SHOWN)])
	check(local_bake == 0 or local_drawn > 0, "Where the bake draws a side of a room in a frame, SideDraw shows it there (%d of %d)" % [local_drawn, local_bake])
	check(counted.size() >= 50, "The places hold closed sides to count (%d)" % counted.size())
	check(twice.is_empty(), "No closed side is drawn by more than one drawer (%d are): %s" % [twice.size(), twice.slice(0, SHOWN)])
	check(not_bake.is_empty(), "Where drawer_of() says `bake`, no drawer but SideDraw shows (%d do): %s" % [not_bake.size(), not_bake.slice(0, SHOWN)])
	check(lacking.is_empty(), "Where drawer_of() says `bake`, SideDraw shows the side within its reach (%d none does): %s" % [lacking.size(), lacking.slice(0, SHOWN)])
	check(city_by_bake.is_empty(), "Beside a city (its interface), SideDraw shows nothing (%d it does): %s" % [
		city_by_bake.size(), city_by_bake.slice(0, SHOWN)])
	check(ways_old.is_empty(), "Where the bake draws an opening's or a door's side, no old opening builder stands there (%d do): %s" % [
		ways_old.size(), ways_old.slice(0, SHOWN)])
	check(old_on_bake.is_empty(), "No node of the room's own builders stands on a side the bake draws, wherever the room is drawn (%d do): %s" % [
		old_on_bake.size(), old_on_bake.slice(0, SHOWN)])
	print("Sides the cave shell draws: %d, with a side piece or a room's own wall: %d" % [shell_count, shell_shown.size()])
	check(shell_shown.is_empty(), "Where the cave shell draws a side, no side piece and no wall of the room's own stands (%d do): %s" % [
		shell_shown.size(), shell_shown.slice(0, SHOWN)])
	check(not_small.is_empty(), "Every closed side is owned by the cave shell, the bake, a city's interface, an open floor or a sea cliff's face (%d are not): %s" % [
		not_small.size(), not_small.slice(0, SHOWN)])
	check(sea_cliff_wrong.is_empty(), "A sea cliff's edge is drawn by its cliff room's SeaCliffs face alone (%d are not): %s" % [
		sea_cliff_wrong.size(), sea_cliff_wrong.slice(0, SHOWN)])
	check(old_decides.is_empty(), "No old builder decides a side (%d do): %s" % [old_decides.size(), old_decides.slice(0, SHOWN)])
	print("One-way floors (`open`): %d sides, %d with something built" % [open_count, open_built.size()])
	check(open_built.is_empty(), "Nothing is built on a one-way floor, no bake piece and no old builder's node (%d are): %s" % [open_built.size(), open_built.slice(0, SHOWN)])
	print("Doors in the bake's kit doorways: %d, %d with no leaf in the doorway" % [kit_doors, off_arch.size()])
	check(kit_doors > 0, "The places hold doors in kit doorways the bake draws (%d)" % kit_doors)
	check(off_arch.is_empty(), "A door in a kit doorway the bake draws hangs its leaf in it (%d do not): %s" % [off_arch.size(), off_arch.slice(0, SHOWN)])
	check(left_out.is_empty(), "SideDraw shows no wall of rooms left out with the body (%d it does): %s" % [left_out.size(), left_out.slice(0, SHOWN)])
	end_test(0)
