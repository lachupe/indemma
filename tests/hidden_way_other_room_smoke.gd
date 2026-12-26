# tier: map timeout=900
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const Fill = preload("res://tests/side_fill_fixture.gd")

var map: MapCatalogue
var overlay: MapOverlay
var pieces: SidePieces
var draw: SideDraw

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var loaded: Dictionary = open_baked_parts(MapSource.require())
	map = loaded["catalogue"]
	overlay = loaded["overlay"]
	pieces = SidePieces.of(BakedEdges.of(map))
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	var cases: Array = faces_walled_until_the_way_is_seen()
	check(cases.size() > 0, "the map has ways told openly on one side only")
	var changed: Array[String] = []
	var still_closed := 0
	var bare: Array[String] = []
	var opened := 0
	var through: Array[String] = []
	for batch: Array in apart(cases):
		policy.configure(map, {}, true)
		for one: Array in batch:
			policy.visit(one[0])
		var across := behind(batch)
		for i: int in batch.size():
			if not across[i].is_empty():
				through.append("%s %s" % [batch[i][0], batch[i][1]])
		var before := pictures(batch, false)
		for one: Array in batch:
			policy.visit(one[3])
		var after := pictures(batch, false)
		var elsewhere := pictures(batch, true)
		var still := behind(batch)
		for i: int in batch.size():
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
	print("hidden_way_other_room_smoke: %d walled sides, %d with nothing drawn from their room, %d changed by a visit next door, %d unchanged from the other room, %d opened once found, %d with the other room's work in the wall" % [cases.size(), bare.size(), changed.size(), still_closed, opened, through.size()])
	draw.free()
	policy.configure(map, {}, false)
	end_test(0)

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

func pictures(cases: Array, from_other: bool) -> Array:
	if draw != null:
		draw.free()
	draw = Fill.filled(map, pieces)
	root.add_child(draw)
	draw.catalogue = map
	draw.follow_origin(Vector3i.ZERO)
	var out: Array = []
	for one: Array in cases:
		out.append(picture(one[0], one[1], one[2], one[3] if from_other else one[0]))
	return out

func picture(room: String, direction: String, edge: String, standing: String) -> Array:
	var seen: Array = []
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(map, overlay, room)
	draw.follow_inside(standing)
	if not edge.is_empty():
		var named := SideKitDraw.EDGE_PREFIX + edge.replace(":", "_").replace("|", "__")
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

func behind(cases: Array) -> Array:
	if draw == null:
		draw = Fill.filled(map, pieces)
		root.add_child(draw)
		draw.catalogue = map
	var out: Array = []
	for one: Array in cases:
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(map, overlay, one[3])
		draw.follow_inside(one[0])
		var seen: Array = []
		for way: WayObject in WayObject.of_view(view):
			if way.direction() == one[4] and way.visible:
				for mesh: Node in way.find_children("*", "GeometryInstance3D", true, false):
					if (mesh as Node3D).is_visible_in_tree():
						seen.append(str(mesh.name))
		view.free()
		out.append(seen)
	return out
