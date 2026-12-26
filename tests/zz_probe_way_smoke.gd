# tier: map timeout=1800
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const Fill = preload("res://tests/side_fill_fixture.gd")

var map: MapCatalogue
var overlay: MapOverlay
var pieces: SidePieces
var edges: BakedEdges
var draw: SideDraw

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var loaded: Dictionary = open_baked_parts(MapSource.require())
	map = loaded["catalogue"]
	overlay = loaded["overlay"]
	edges = BakedEdges.of(map)
	pieces = SidePieces.of(edges)
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	timing()
	why()
	var cases: Array = concealing_faces()
	print("TOTAL %d" % cases.size())
	var mixed: Array = cases.filter(func(one: Array) -> bool: return not str(one[3]).is_empty())
	var closed: Array = cases.filter(func(one: Array) -> bool: return str(one[3]).is_empty())
	for batch: Array in apart(mixed) + chunks(closed, 400):
		policy.configure(map, {}, true)
		for one: Array in batch:
			policy.visit(one[0])
		var unfound := states(batch)
		for one: Array in batch:
			if not str(one[3]).is_empty():
				policy.visit(one[3])
		var sighted := states(batch)
		for one: Array in batch:
			policy.learn(one[0], one[1])
		var found := states(batch)
		for i: int in batch.size():
			report(batch[i], unfound[i], sighted[i], found[i])
	draw.free()
	policy.configure(map, {}, false)
	check(true, "probe")
	end_test(0)

func timing() -> void:
	for room: String in ["0", "553", "553", "17236", "17236"]:
		if not map.room_table.has(room):
			continue
		var out: Array = []
		for side: int in 4:
			var from := Time.get_ticks_usec()
			var wall := RoomWindows.blind_to_way(map, room, side)
			var reads := WayObject.reads_as_wall(map, room, Grid.SIDES[side])
			var took := Time.get_ticks_usec() - from
			from = Time.get_ticks_usec()
			var row := WayRecords.side_row(map, room, Grid.SIDES[side])
			var a := Time.get_ticks_usec() - from
			from = Time.get_ticks_usec()
			map.known_targets(room, Grid.SIDES[side])
			var b := Time.get_ticks_usec() - from
			from = Time.get_ticks_usec()
			if not row.is_empty():
				HouseDoor.in_whole_wall(map, row, room)
			var c := Time.get_ticks_usec() - from
			from = Time.get_ticks_usec()
			BuildingIndex.resolved(map, "courses")
			var d := Time.get_ticks_usec() - from
			out.append([Grid.SIDES[side], reads, took, not row.is_empty(), a, b, c, d, wall.size()])
		print("TIME %s [side, reads, usec, has_row, side_row, known_targets, in_whole_wall, courses] %s" % [room, str(out)])

func why() -> void:
	for asked: Array in [["707", "north"], ["11315", "west"], ["11318", "south"], ["13229", "east"], ["13231", "north"], ["13393", "north"], ["13765", "north"], ["13970", "south"], ["14146", "east"], ["18800", "north"], ["110034", "east"]]:
		var row := WayRecords.side_row(map, asked[0], asked[1])
		var out: Array = []
		for face: Dictionary in TypedRead.dict(row, "faces").values():
			var id := TypedRead.text(face, "room")
			var side: int = Grid.SIDES.find(TypedRead.text(face, "dir"))
			var key := pieces.key_of(edges, id, side)
			var way := TypedRead.text(row, "key")
			var laid := way if pieces.edge_index.has(way) else key
			out.append({"room": id, "dir": face.get("dir"), "conceals": DiscoveryPolicy.face_conceals(face), "frame": face.get("frame"),
				"house": HouseDoor.house_on(map.layout, id), "rock": HouseDoor.rock_wall_on(map, id, side),
				"kit": HouseDoor.own_cover_in_doorway(map, face), "cover": face.get("cover"), "edge": key, "laid": laid,
				"inside": Array(pieces.inside_rooms(map, laid)), "socket": map.layout.ground.building_sockets.has(id), "entrance": pieces.entrances.has(laid),
				"spans": HouseDoor.laid_spans(map, pieces, laid).map(func(span: Dictionary) -> String: return str(span["kind"])) if pieces.edge_index.has(laid) else [],
				"wall_laid": HouseDoor.wall_laid(map, way, id, side, id)})
		print("WHY %s %s drawer=%s kind=%s %s" % [asked[0], asked[1], row.get("drawer"), row.get("kind"), JSON.stringify(out)])

func concealing_faces() -> Array:
	var cases: Array = []
	var sides := WayRecords.sides(map)
	for key: String in sides:
		var row := TypedRead.dict(sides, key)
		var faces := TypedRead.dict(row, "faces").values()
		var openly: Array = faces.filter(func(face: Dictionary) -> bool: return DiscoveryPolicy.face_shows(face))
		for face: Dictionary in faces:
			var room := TypedRead.text(face, "room")
			var direction := TypedRead.text(face, "dir")
			if DiscoveryPolicy.face_conceals(face) and map.room_table.has(room):
				var other := "" if openly.is_empty() else TypedRead.text(openly[0], "room")
				var back := "" if openly.is_empty() else TypedRead.text(openly[0], "dir")
				var side: int = Grid.SIDES.find(direction)
				cases.append([room, direction, pieces.key_of(edges, room, side) if side >= 0 else "", other, back, key])
	return cases

func chunks(cases: Array, size: int) -> Array:
	var out: Array = []
	for at: int in range(0, cases.size(), size):
		out.append(cases.slice(at, at + size))
	return out

func apart(cases: Array) -> Array:
	var batches: Array = []
	for one: Array in cases:
		var fitting: Array = batches.filter(func(batch: Array) -> bool: return batch.all(func(other: Array) -> bool: return other[0] != one[3] and one[0] != other[3]))
		if fitting.is_empty():
			batches.append([one])
		else:
			fitting[0].append(one)
	return batches

func states(cases: Array) -> Array:
	if draw != null:
		draw.free()
	draw = Fill.filled(map, pieces)
	root.add_child(draw)
	draw.catalogue = map
	draw.follow_origin(Vector3i.ZERO)
	var out: Array = []
	for one: Array in cases:
		var state := snapshot(one[0], one[1], one[2])
		state["behind"] = behind(one)
		out.append(state)
	return out

func mesh_name(mesh: Mesh) -> String:
	if mesh == null:
		return "-"
	if not mesh.resource_name.is_empty():
		return mesh.resource_name
	if not mesh.resource_path.is_empty():
		return mesh.resource_path.get_file()
	return "%s%s" % [mesh.get_class(), str(mesh.get_aabb().size.snappedf(0.1))]

func entry(node: Node) -> String:
	var at := str((node as Node3D).global_position.snappedf(0.1))
	var named := "" if str(node.name).begins_with("@") else str(node.name)
	var batch := node as MultiMeshInstance3D
	if batch != null and batch.multimesh != null:
		return "%s %s %s x%d %d %s" % [named, mesh_name(batch.multimesh.mesh), at, batch.multimesh.instance_count, hash(batch.multimesh.buffer), str(batch.multimesh.visible_instance_count)]
	var single := node as MeshInstance3D
	if single != null:
		return "%s %s %s %s" % [named, mesh_name(single.mesh), at, str(single.mesh.get_aabb().size.snappedf(0.1)) if single.mesh != null else ""]
	return "%s %s %s" % [named, node.get_class(), at]

func shown_under(node: Node, out: Array, skip_ways: bool) -> void:
	if node is Node3D and not (node as Node3D).visible:
		return
	if skip_ways and node is WayObject:
		return
	if node is GeometryInstance3D or node is Light3D:
		out.append(entry(node))
	for child: Node in node.get_children():
		shown_under(child, out, skip_ways)

func snapshot(room: String, direction: String, edge: String) -> Dictionary:
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(map, overlay, room)
	draw.follow_inside(room)
	var named := "-none-" if edge.is_empty() else SideKitDraw.EDGE_PREFIX + edge.replace(":", "_").replace("|", "__")
	var here: Array = []
	var around: Array = []
	for tile: Vector4i in pieces.tiles_of_room(room):
		draw.upload(tile)
		var node: Node3D = draw.built.get(tile)
		if node == null:
			continue
		draw.remask([tile])
		for holder: Node in node.get_children():
			var into: Array = here if str(holder.name) == named or str(holder.name).begins_with(named + "_") else around
			shown_under(holder, into, false)
	var ways: Array = []
	for way: WayObject in WayObject.of_view(view):
		if way.direction() == direction and way.visible:
			var meshes: Array = []
			shown_under(way, meshes, false)
			ways.append("%s %s %s" % [way.shown, way.over_wall, str(meshes)])
	var own_box: Array = []
	for way: WayObject in WayObject.of_view(view):
		if way.direction() == direction and way.visible:
			boxes(way, own_box)
	var room_view: Array = []
	shown_under(view, room_view, true)
	var others: Array = []
	for way: WayObject in WayObject.of_view(view):
		if way.direction() != direction and way.visible:
			shown_under(way, others, false)
	view.free()
	var land: Array = [str(LandDoorways.gaps_of(map, room)), str(HouseFronts.ways_shown(map, room))]
	var kerb: Array = [] if side_of(direction) < 0 else [str(StreetDressing._runs(map, room, side_of(direction)))]
	here.sort()
	around.sort()
	room_view.sort()
	others.sort()
	ways.sort()
	return {"kerb": kerb, "own_box": own_box, "way": ways, "edge": here, "tiles": around, "view": room_view, "otherways": others, "land": land}

func side_of(direction: String) -> int:
	return Grid.SIDES.find(direction)

func boxes(node: Node, out: Array) -> void:
	if node is Node3D and not (node as Node3D).visible:
		return
	var shape := node as MeshInstance3D
	if shape != null and shape.mesh != null:
		var box: AABB = shape.global_transform * shape.mesh.get_aabb()
		out.append("%s|%.2f %.2f %.2f|%.2f %.2f %.2f" % [node.name, box.position.x, box.position.y, box.position.z, box.end.x, box.end.y, box.end.z])
	for child: Node in node.get_children():
		boxes(child, out)

func behind(one: Array) -> Array:
	var seen: Array = []
	if str(one[3]).is_empty():
		return seen
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(map, overlay, one[3])
	draw.follow_inside(one[0])
	for way: WayObject in WayObject.of_view(view):
		if way.direction() == one[4] and way.visible:
			boxes(way, seen)
	view.free()
	seen.sort()
	return seen

func differs(a: Dictionary, b: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for name: String in a:
		if a[name] == b[name]:
			continue
		var gone: Array = (a[name] as Array).filter(func(item: String) -> bool: return not item in b[name])
		var come: Array = (b[name] as Array).filter(func(item: String) -> bool: return not item in a[name])
		out[name] = {"gone": gone.size(), "come": come.size(), "was": gone.slice(0, 4), "now": come.slice(0, 4)}
	return out

func report(one: Array, unfound: Dictionary, sighted: Dictionary, found: Dictionary) -> void:
	var row := TypedRead.dict(WayRecords.sides(map), one[5])
	var room: String = one[0]
	var side: int = Grid.SIDES.find(one[1])
	var face: Dictionary = {}
	var mine := ""
	var other: Dictionary = {}
	for f: String in TypedRead.dict(row, "faces"):
		var each := TypedRead.dict(TypedRead.dict(row, "faces"), f)
		if TypedRead.text(each, "room") == room and TypedRead.text(each, "dir") == one[1]:
			face = each
			mine = f
		else:
			other = each
	var far := TypedRead.text(face, "far")
	var key: String = one[2]
	var out := {"room": room, "dir": one[1], "row": one[5], "edge": key, "mixed": not str(one[3]).is_empty(),
		"kind": row.get("kind"), "drawer": row.get("drawer"), "cover": face.get("cover"), "wall": face.get("wall"),
		"frame": face.get("frame"), "farframe": other.get("frame"), "leaf": TypedRead.text(TypedRead.dict(row, "leaf"), "kind"),
		"seated": WayObject.seats(row).has(mine), "hangs": WayObject.hangs_leaf(row, mine), "shuts": WayRecords.shuts(row), "draws": WayObject.draws_face(row, mine),
		"sky": BakedRooms.sky(map, room), "farsky": BakedRooms.sky(map, far) if map.room_table.has(far) else "",
		"house": HouseDoor.house_on(map.layout, room), "farhouse": HouseDoor.house_on(map.layout, far) if map.room_table.has(far) else false,
		"surfaced": map.layout.ground.surfaced(room), "shell": TileStore.of(map).owns(room), "whole": HouseDoor.in_whole_wall(map, row, room),
		"rock": side >= 0 and HouseDoor.rock_wall_on(map, room, side), "entrance": pieces.entrances.has(key), "indexed": pieces.edge_index.has(key),
		"socket": map.layout.ground.building_sockets.has(room),
		"spans": HouseDoor.laid_spans(map, pieces, key).map(func(span: Dictionary) -> String: return str(span["kind"])) if pieces.edge_index.has(key) else [],
		"own0": unfound["own_box"], "kerb0": unfound["kerb"], "kerb1": sighted["kerb"], "way0": unfound["way"], "way2": found["way"], "edge0": unfound["edge"].slice(0, 12), "edge_n": unfound["edge"].size(),
		"behind0": unfound["behind"], "behind1": sighted["behind"],
		"d01": differs(unfound, sighted), "d12": differs(sighted, found), "d02": differs(unfound, found).keys()}
	print("CASE " + JSON.stringify(out))
