# tier: map timeout=900
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const Fill = preload("res://tests/side_fill_fixture.gd")
const THIRD := "0"

var map: MapCatalogue
var overlay: MapOverlay
var pieces: SidePieces
var draw: SideDraw
var way_holders: Dictionary[String, bool] = {}

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var loaded: Dictionary = open_baked_parts(MapSource.require())
	map = loaded["catalogue"]
	overlay = loaded["overlay"]
	pieces = SidePieces.of(BakedEdges.of(map))
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	var cases: Array = faces_walled_until_the_way_is_seen()
	for one: Array in cases:
		way_holders[holder_of(one[2])] = true
	check(cases.size() > 0, "the map has ways told openly on one side only")
	var changed: Array[String] = []
	var still_closed := 0
	var bare: Array[String] = []
	var opened := 0
	var through: Array[String] = []
	var opened_kerbs: Array[String] = []
	var third_blind := 0
	var marked: Array[String] = []
	var third_marked := 0
	for batch: Array in apart(cases):
		policy.configure(map, {}, true)
		for one: Array in batch:
			policy.visit(one[0])
		var across := behind(batch)
		for i: int in batch.size():
			if not across[i].is_empty():
				through.append("%s %s" % [batch[i][0], batch[i][1]])
		var kerb := kerbs(batch)
		var before := pictures(batch, false)
		for one: Array in batch:
			policy.visit(one[3])
		var after := pictures(batch, false)
		var elsewhere := pictures(batch, true)
		var still := behind(batch)
		var third := behind(batch, THIRD)
		var kerb_after := kerbs(batch)
		var marks := markers(batch)
		third_marked += markers(batch, THIRD).filter(func(shown: Array) -> bool: return not shown.is_empty()).size()
		for i: int in batch.size():
			if not marks[i].is_empty():
				marked.append("%s %s" % [batch[i][0], batch[i][1]])
			if kerb_after[i] != kerb[i]:
				opened_kerbs.append("%s %s" % [batch[i][0], batch[i][1]])
			if third[i].is_empty():
				third_blind += 1
			if not still[i].is_empty() and not "%s %s" % [batch[i][0], batch[i][1]] in through:
				through.append("%s %s" % [batch[i][0], batch[i][1]])
		for one: Array in batch:
			policy.learn(one[0], one[1])
		var found := pictures(batch, false)
		for i: int in batch.size():
			if before[i].is_empty():
				bare.append("%s %s" % [batch[i][0], batch[i][1]])
			if after[i] != before[i]:
				changed.append("%s %s" % [batch[i][0], batch[i][1]])
			if elsewhere[i] == before[i]:
				still_closed += 1
			if found[i] != before[i]:
				opened += 1
	check(bare.size() < cases.size(), "walled sides are pictured from their own room")
	check_eq(changed.size(), 0, "a visit next door changes nothing the walled side's own room sees, first: %s" % str(changed.slice(0, 8)))
	check(still_closed < cases.size(), "seen from the other room the way is drawn as before")
	check(opened > 0, "the found way is drawn from its own room")
	check_eq(through.size(), 0, "nothing built from the other room stands in a walled side, first: %s" % str(through.slice(0, 8)))
	check(third_blind < cases.size(), "once shown, a third room sees the way that stepping into the walled room closes")
	check_eq(opened_kerbs.size(), 0, "the kerb stays whole before a whole wall after a visit next door, %d, first: %s" % [opened_kerbs.size(), str(opened_kerbs.slice(0, 8))])
	print("hidden_way_other_room_smoke: %d walled sides, %d with nothing drawn from their room, %d changed by a visit next door, %d unchanged from the other room, %d opened once found, %d with the other room's work in the wall" % [cases.size(), bare.size(), changed.size(), still_closed, opened, through.size()])
	check(third_marked > 0, "a third room sees the neighbour's exit mark")
	check_eq(marked.size(), 0, "no exit mark of the other room shows in a walled room, %d, first: %s" % [marked.size(), str(marked.slice(0, 8))])
	print("hidden_way_other_room_smoke: %d walled sides with the other room's exit mark showing, %d seen from a third room" % [marked.size(), third_marked])
	covered_sides(policy)
	each_far_room_draws_its_own(policy)
	policy.configure(map, {}, false)
	guild_backing()
	draw.free()
	end_test(0)

func guild_backing() -> void:
	var edge := "8047:south|"
	var backing := holder_of(edge) + SideKitDraw.WALLED_READING
	var spans: Array[Vector2] = []
	var drawn := 0
	var expected := 0
	draw.follow_discovery()
	var view := MapRoomView.new()
	root.add_child(view)
	view.course_stones = draw.course_stones
	view.build_map_room(map, overlay, "8047")
	draw.follow_inside("8006")
	for tile: Vector4i in pieces.tiles_of_room("8047"):
		var prepared := draw.kit_prepared(draw.posed_of(tile))
		var groups := TypedRead.dict(TypedRead.dict(prepared, "groups"), edge)
		if groups.is_empty():
			continue
		draw.follow_frame(tile.x, [tile.y])
		if not draw.built.has(tile):
			draw.upload(tile)
		draw.remask([tile])
		var node := draw.built.get(tile) as Node3D
		if node == null:
			continue
		var holder := node.get_node_or_null(backing) as Node3D
		check(holder != null and holder.is_visible_in_tree(), "The guild wall faces the fountain")
		if holder == null:
			continue
		var bays := ClosedBays.of_side(pieces, map, edge, tile)
		var exterior: Array[Mesh] = []
		for row: Array in bays.over(groups).values():
			var mesh_name := str(row[0])
			if mesh_name.ends_with(":lining"):
				continue
			check(mesh_name != bays.door, "The guild gate is absent outside")
			exterior.append(draw.kit_mesh(mesh_name))
			for pose: Transform3D in SideKitDraw.poses_of(row[4]):
				var at := (pose.origin - bays.middle).dot(bays.tangent)
				var radius := bays.width_of(mesh_name) * pose.basis.x.length() * 0.5
				spans.append(Vector2(at - radius, at + radius))
				expected += 1
		for child: Node in holder.get_children():
			var batch := child as MultiMeshInstance3D
			if batch == null or not batch.is_visible_in_tree() or batch.multimesh == null:
				continue
			var mesh := batch.multimesh.mesh
			if mesh != null and mesh in exterior and mesh.get_surface_count() > 0 and batch.has_meta("opaque_material"):
				drawn += batch.multimesh.instance_count
	view.free()
	spans.sort()
	var reach := -1.0
	for span: Vector2 in spans:
		if span.x <= reach:
			reach = maxf(reach, span.y)
	check(reach >= 1.0 and drawn > 0 and drawn == expected, "The opaque backing crosses the guild doorway without a gap: %s (%d/%d)" % [str(spans), drawn, expected])

func covered_sides(policy: DiscoveryPolicy) -> void:
	var cases: Array = faces_told_openly_on_one_side()
	var closing: Array = cases.filter(func(one: Array) -> bool: return one[5])
	check(closing.size() > 0, "secret faces outside a whole wall draw a cover of their own")
	var changed: Array[String] = []
	var opened_kerbs: Array[String] = []
	var through: Array[String] = []
	var self_hidden: Array[String] = []
	var marked: Array[String] = []
	var third_marked := 0
	var bare_when_open: Array[String] = []
	var drawn := 0
	var other_frame := 0
	var own_work := 0
	for batch: Array in tiles_apart(closing):
		policy.configure(map, {}, true)
		for one: Array in batch:
			policy.visit(one[0])
		var kerb := kerbs(batch)
		var before := pictures(batch, false, true)
		for one: Array in batch:
			policy.visit(one[3])
		var after := pictures(batch, false, true)
		var kerb_after := kerbs(batch)
		var across := behind(batch)
		var third := behind(batch, THIRD)
		var marks := markers(batch)
		third_marked += markers(batch, THIRD).filter(func(shown: Array) -> bool: return not shown.is_empty()).size()
		for i: int in batch.size():
			var one: Array = batch[i]
			var named := "%s %s" % [one[0], one[1]]
			if not marks[i].is_empty():
				marked.append(named)
			if hidden_from_itself(one):
				self_hidden.append(named)
			if after[i] != before[i]:
				changed.append(named)
			if kerb_after[i] != kerb[i]:
				opened_kerbs.append(named)
			if not third[i].is_empty():
				drawn += 1
			if map.layout.frame_of(one[0]) != map.layout.frame_of(one[3]):
				other_frame += 1
				continue
			if not across[i].is_empty():
				through.append(named)
			if not WayObject.draws_face(one[6], one[7]):
				continue
			own_work += 1
			var face: Dictionary = one[6]["faces"][one[7]]
			if not WayObject.hangs_leaf(one[6], one[7]):
				if face["cover"]["of"] == "shell":
					if not held_by_shell(one[0], one[1]):
						bare_when_open.append(named)
					continue
				if face["cover"]["of"] == "leaf" and face["cover"]["word"] == "" and face["wall"] == "none":
					continue
			if work(one, true, true).is_empty():
				bare_when_open.append(named)
	check(drawn > 0, "a third room sees the way another room has shown")
	check_eq(changed.size(), 0, "a visit next door changes nothing the covering room sees, %d, first: %s" % [changed.size(), str(changed)])
	check_eq(opened_kerbs.size(), 0, "the kerb stays before a covered side after a visit next door, %d, first: %s" % [opened_kerbs.size(), str(opened_kerbs)])
	check_eq(through.size(), 0, "nothing of an unfound way's other side shows from a room with its own cover, %d, first: %s" % [through.size(), str(through.slice(0, 8))])
	check(own_work > 0, "covering rooms draw work of their own")
	check_eq(self_hidden.size(), 0, "the covering room's own way is never hidden from its own figure, %d, first: %s" % [self_hidden.size(), str(self_hidden.slice(0, 8))])
	check(third_marked > 0, "a third room sees the neighbour's exit mark")
	check_eq(marked.size(), 0, "no exit mark of the other room shows in a covering room, %d, first: %s" % [marked.size(), str(marked.slice(0, 8))])
	check_eq(bare_when_open.size(), 0, "an open way not yet learnt never leaves the covering room a bare doorway, %d, first: %s" % [bare_when_open.size(), str(bare_when_open)])
	print("hidden_way_other_room_smoke: %d covered sides outside a whole wall, %d changed by a visit next door, %d in another frame, %d with work of their own, %d with the other room's work showing, %d bare when open, %d seen from a third room, %d with the other room's exit mark showing (%d from a third room)" % [closing.size(), changed.size(), other_frame, own_work, through.size(), bare_when_open.size(), drawn, marked.size(), third_marked])

func held_by_shell(room: String, direction: String) -> bool:
	var store: TileStore = TileStore.of(map)
	var key := "%s:%s" % [room, direction]
	var rows: Dictionary = (store.frames[store.frame_of[room]] as Dictionary).get("secrets", {})
	return rows.has(key) and not CaveSecretFaces.known(map, key)

func work(one: Array, open: bool, both: bool) -> Array:
	var views: Array[MapRoomView] = []
	for end: Array in ([[one[0], one[1]], [one[3], one[4]]] if both else [[one[0], one[1]]]):
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(map, overlay, end[0])
		views.append(view)
	for view: MapRoomView in views:
		WayObject.hold_open(view, open)
	draw.follow_inside(one[0])
	var seen: Array = []
	for i: int in views.size():
		var direction: String = one[1] if i == 0 else one[4]
		for way: WayObject in WayObject.of_view(views[i]):
			if way.direction() != direction or not way.visible:
				continue
			for part: String in [WayObject.COVER_NODE, WayObject.LEAF_NODE]:
				var node: Node = way.get_node_or_null(part)
				if node == null:
					continue
				for mesh: Node in node.find_children("*", "GeometryInstance3D", true, false):
					if (mesh as Node3D).is_visible_in_tree():
						seen.append(str(mesh.name))
	for view: MapRoomView in views:
		view.free()
	return seen

func hidden_from_itself(one: Array) -> bool:
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(map, overlay, one[0])
	var hidden := false
	for way: WayObject in WayObject.of_view(view):
		if way.direction() == one[1] and way.has_meta(InsideOnly.BLIND):
			var held: Array = way.get_meta(InsideOnly.BLIND)
			hidden = hidden or (one[0] in (held[0] as PackedStringArray)) != bool(held[1])
	view.free()
	return hidden

func markers(cases: Array, standing: String = "") -> Array:
	var out: Array = []
	for one: Array in cases:
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(map, overlay, one[3])
		draw.follow_inside(one[0] if standing.is_empty() else standing)
		var shown: Array = []
		for kind: String in ["ExitWarning_", "ExitManner_", "ExitSign_"]:
			var marker := view.get_node_or_null(kind + str(one[4])) as Node3D
			if marker != null and marker.visible:
				shown.append(str(marker.name))
		view.free()
		out.append(shown)
	return out

func faces_told_openly_on_one_side() -> Array:
	var cases: Array = []
	var sides := WayRecords.sides(map)
	var edges := BakedEdges.of(map)
	for key: String in sides:
		var row := TypedRead.dict(sides, key)
		var faces := TypedRead.dict(row, "faces")
		var openly: Array = faces.values().filter(func(face: Dictionary) -> bool: return DiscoveryPolicy.face_shows(face))
		if openly.is_empty():
			continue
		for f: String in faces:
			var face := TypedRead.dict(faces, f)
			var room := TypedRead.text(face, "room")
			var direction := TypedRead.text(face, "dir")
			if DiscoveryPolicy.face_conceals(face) and map.room_table.has(room) and not HouseDoor.in_whole_wall(map, row, room):
				cases.append([room, direction, pieces.key_of(edges, room, Grid.SIDES.find(direction)), TypedRead.text(openly[0], "room"), TypedRead.text(openly[0], "dir"), WayObject.covered(row, f), row, f])
	return cases

func kerbs(cases: Array) -> Array:
	return cases.map(func(one: Array) -> Array:
		var side: int = Grid.SIDES.find(one[1])
		return StreetDressing.pavement_runs(one[0], map)[side] if side >= 0 and StreetDressing.is_street(map, one[0]) else [])

func each_far_room_draws_its_own(policy: DiscoveryPolicy) -> void:
	var cases: Array = faces_whose_far_room_is_not_beside()
	check(cases.size() > 0, "the map has ways whose two rooms do not stand beside each other")
	policy.configure(map, {}, true)
	var told_early: Array[String] = []
	for one: Dictionary in cases:
		if one["undrawn_before"] and not drawn_by(one).is_empty():
			told_early.append(one["said"])
	for one: Dictionary in cases:
		policy.learn(one["room"], one["dir"])
	var unseen: Array[String] = []
	var free: Array[String] = []
	var tally: Dictionary = {}
	var built := 0
	for one: Dictionary in cases:
		var leaf := drawn_by(one).has(WayObject.LEAF)
		built += 1 if one["built"] else 0
		tally[one["kind"]] = int(tally.get(one["kind"], 0)) + 1
		if one["built"] and not leaf:
			unseen.append(one["said"])
		elif not one["built"] and not one["seated_anyway"] and leaf:
			free.append(one["said"])
	print("hidden_way_other_room_smoke: %d hidden faces whose far room is not beside, %d drawn by us in a built wall, of them %d show no leaf once found; %d of the others stand free; by kind %s" % [cases.size(), built, unseen.size(), free.size(), tally])
	check_eq(unseen.size(), 0, "a found hidden way whose far room is not beside shows its leaf in this room's built wall, first: %s" % str(unseen.slice(0, 12)))
	check_eq(free.size(), 0, "no leaf is added where no built wall of ours holds it: a bare edge, or a way whose door a model draws, first: %s" % str(free.slice(0, 12)))
	check_eq(told_early.size(), 0, "an unfound way shows nothing where only the far room drew it, first: %s" % str(told_early.slice(0, 8)))

func faces_whose_far_room_is_not_beside() -> Array:
	var cases: Array = []
	var sides := WayRecords.sides(map)
	for key: String in sides:
		var row := TypedRead.dict(sides, key)
		var faces := TypedRead.dict(row, "faces")
		var leaf := TypedRead.text(TypedRead.dict(row, "leaf"), "kind")
		var drawer := TypedRead.text(row, "drawer")
		if not WayRecords.shuts(row) or leaf in ["", "none"] or drawer.begins_with("model:kit:") or drawer.is_empty():
			continue
		for f: String in faces:
			var face := TypedRead.dict(faces, f)
			var room := TypedRead.text(face, "room")
			var side := Grid.SIDES.find(TypedRead.text(face, "dir"))
			if side < 0 or not map.room_table.has(room) or TypedRead.flag(face, "falls") or TypedRead.flag(face, "leafless"):
				continue
			if face.has("model") or TypedRead.text(face, "wall").begins_with("model:") or not DiscoveryPolicy.face_conceals(face):
				continue
			var far: Array = faces.keys().filter(func(other: String) -> bool: return other != f).map(func(other: String) -> String: return TypedRead.text(TypedRead.dict(faces, other), "room"))
			var beside: Array = map.layout.beside(room, side)
			if far.is_empty() or far.any(func(id: String) -> bool: return beside.has(id)):
				continue
			var crosses: bool = faces.values().any(func(end: Dictionary) -> bool: return TypedRead.text(end, "frame") != TypedRead.text(face, "frame"))
			var model_outside: bool = drawer.begins_with("model:") and crosses and TypedRead.text(face, "frame") != drawer.trim_prefix("model:gem:").trim_prefix("model:")
			var wall := TypedRead.text(face, "wall")
			var kind := "%s cover=%s wall=%s" % ["way_object" if drawer == "way_object" else "model", TypedRead.text(TypedRead.dict(face, "cover"), "of"),
				TypedRead.text(face, "wall").get_slice(":", 0)]
			cases.append({"room": room, "dir": TypedRead.text(face, "dir"), "said": "%s %s" % [room, TypedRead.text(face, "dir")],
				"undrawn_before": model_outside and TypedRead.text(TypedRead.dict(face, "cover"), "of") == "leaf", "kind": kind,
				"built": drawer == "way_object" and (wall == "kit" or wall.begins_with("course:")), "seated_anyway": WayObject.seats(row).has(f)})
	return cases

func drawn_by(one: Dictionary) -> Array[String]:
	var view := MapRoomView.new()
	root.add_child(view)
	view.course_stones = draw.course_stones
	view.build_map_room(map, overlay, one["room"])
	var shown: Array[String] = []
	for way: WayObject in WayObject.of_view(view):
		if way.direction() != one["dir"] or not way.visible:
			continue
		for mesh: Node in way.find_children("*", "GeometryInstance3D", true, false):
			if (mesh as Node3D).is_visible_in_tree():
				shown.append(way.shown)
				break
	view.free()
	return shown

func faces_walled_until_the_way_is_seen() -> Array:
	var cases: Array = []
	var sides := WayRecords.sides(map)
	var edges := BakedEdges.of(map)
	for key: String in sides:
		var row := TypedRead.dict(sides, key)
		var faces := TypedRead.dict(row, "faces").values()
		var openly: Array = faces.filter(func(face: Dictionary) -> bool: return DiscoveryPolicy.face_shows(face))
		if openly.is_empty():
			continue
		for face: Dictionary in faces:
			var room := TypedRead.text(face, "room")
			var direction := TypedRead.text(face, "dir")
			if DiscoveryPolicy.face_conceals(face) and map.room_table.has(room) and HouseDoor.walled_up(map, row, room):
				cases.append([room, direction, pieces.key_of(edges, room, Grid.SIDES.find(direction)), TypedRead.text(openly[0], "room"), TypedRead.text(openly[0], "dir")])
	return cases

func apart(cases: Array) -> Array:
	var batches: Array = []
	for one: Array in cases:
		var fitting: Array = batches.filter(func(batch: Array) -> bool: return batch.all(func(other: Array) -> bool: return other[0] != one[3] and one[0] != other[3]))
		if fitting.is_empty():
			batches.append([one])
		else:
			fitting[0].append(one)
	return batches

func tiles_apart(cases: Array) -> Array:
	var batches: Array = []
	var taken: Array[Dictionary] = []
	for one: Array in cases:
		var tiles: Array = pieces.tiles_of_room(one[0]).keys() + pieces.tiles_of_room(one[3]).keys()
		var i := 0
		while i < batches.size() and tiles.any(func(tile: Vector4i) -> bool: return taken[i].has(tile)):
			i += 1
		if i == batches.size():
			batches.append([])
			taken.append({})
		batches[i].append(one)
		for tile: Vector4i in tiles:
			taken[i][tile] = true
	return batches

func pictures(cases: Array, from_other: bool, whole_tiles: bool = false) -> Array:
	if draw != null:
		draw.free()
	draw = Fill.filled(map, pieces)
	root.add_child(draw)
	draw.catalogue = map
	draw.follow_origin(Vector3i.ZERO)
	var out: Array = []
	for one: Array in cases:
		out.append(picture(one[0], one[1], one[2], one[3] if from_other else one[0], whole_tiles))
	return out

func picture(room: String, direction: String, edge: String, standing: String, whole_tiles: bool) -> Array:
	var seen: Array = []
	var view := MapRoomView.new()
	root.add_child(view)
	view.course_stones = draw.course_stones
	view.build_map_room(map, overlay, room)
	draw.follow_inside(standing)
	if not edge.is_empty():
		var named := holder_of(edge)
		for tile: Vector4i in pieces.tiles_of_room(room):
			draw.upload(tile)
			var node: Node3D = draw.built.get(tile)
			if node == null:
				continue
			draw.remask([tile])
			for holder: Node in node.get_children():
				if not str(holder.name).begins_with(named) or not (holder as Node3D).visible:
					continue
				for child: Node in holder.get_children():
					var batch := child as MultiMeshInstance3D
					if batch != null and batch.visible:
						seen.append([str(batch.name) if not str(batch.name).begins_with("@") else "", batch.multimesh.instance_count, hash(batch.multimesh.buffer)])
	if whole_tiles:
		for tile: Vector4i in pieces.tiles_of_room(room):
			draw.upload(tile)
			if draw.built.get(tile) == null:
				continue
			draw.remask([tile])
			for node: Node in (draw.built[tile] as Node).find_children("*", "MultiMeshInstance3D", true, false):
				var batch := node as MultiMeshInstance3D
				if shown_under(batch, draw.built[tile]) and not of_another_way(batch.get_parent(), edge):
					seen.append(["tile", str(batch.name) if not str(batch.name).begins_with("@") else "", batch.multimesh.instance_count, hash(batch.multimesh.buffer)])
	for way: WayObject in WayObject.of_view(view):
		if way.direction() == direction and way.visible:
			for mesh: Node in way.find_children("*", "GeometryInstance3D", true, false):
				if (mesh as Node3D).is_visible_in_tree():
					seen.append(["way", str(mesh.name)])
	var panes := 0
	for window: Node in view.find_children("*", "MultiMeshInstance3D", false, false):
		var glazed := (window as MultiMeshInstance3D).multimesh.mesh is QuadMesh and (window as MultiMeshInstance3D).multimesh.use_custom_data
		if glazed and (window as Node3D).visible:
			panes += (window as MultiMeshInstance3D).multimesh.instance_count
	if panes > 0:
		seen.append(["window", panes])
	view.free()
	seen.sort()
	return seen

func holder_of(edge: String) -> String:
	return SideKitDraw.EDGE_PREFIX + edge.replace(":", "_").replace("|", "__")

func of_another_way(holder: Node, edge: String) -> bool:
	var named := str(holder.name).trim_suffix(SideKitDraw.WALLED_READING)
	return way_holders.has(named) and named != holder_of(edge)

func shown_under(node: Node, top: Node) -> bool:
	while node != top:
		if not (node as Node3D).visible:
			return false
		node = node.get_parent()
	return true

func behind(cases: Array, standing: String = "") -> Array:
	if draw == null:
		draw = Fill.filled(map, pieces)
		root.add_child(draw)
		draw.catalogue = map
	var out: Array = []
	for one: Array in cases:
		var view := MapRoomView.new()
		root.add_child(view)
		view.course_stones = draw.course_stones
		view.build_map_room(map, overlay, one[3])
		draw.follow_inside(one[0] if standing.is_empty() else standing)
		var seen: Array = []
		for way: WayObject in WayObject.of_view(view):
			if way.direction() == one[4] and way.visible:
				for mesh: Node in way.find_children("*", "GeometryInstance3D", true, false):
					if (mesh as Node3D).is_visible_in_tree():
						seen.append(str(mesh.name))
		view.free()
		out.append(seen)
	return out
