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
	var before := pictures(cases, false)
	for id: String in map.room_table.ids():
		policy.visit(id)
	var after := pictures(cases, false)
	var elsewhere := pictures(cases, true)
	for i: int in cases.size():
		if cases[i][0] == "1590":
			print("PROBE %s %s\nPROBE before %s\nPROBE after %s\nPROBE else %s" % [cases[i][0], cases[i][2], str(before[i]), str(after[i]), str(elsewhere[i])])
	var changed: Array[String] = []
	var still_closed := 0
	for i: int in cases.size():
		if after[i] != before[i]:
			changed.append("%s %s" % [cases[i][0], cases[i][1]])
		if elsewhere[i] == before[i]:
			still_closed += 1
	check_eq(changed.size(), 0, "a visit next door changes nothing the walled side's own room sees, first: %s" % str(changed.slice(0, 8)))
	check(still_closed < cases.size(), "seen from the other room the way is drawn as before")
	for one: Array in cases:
		policy.learn(one[0], one[1])
	var found := pictures(cases, false)
	var opened := 0
	for i: int in cases.size():
		if found[i] != before[i]:
			opened += 1
	check(opened > 0, "the found way is drawn from its own room")
	print("hidden_way_other_room_smoke: %d walled sides, %d changed by a visit next door, %d unchanged from the other room, %d opened once found" % [cases.size(), changed.size(), still_closed, opened])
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
				cases.append([room, direction, pieces.key_of(edges, room, Grid.SIDES.find(direction)), TypedRead.text(openly[0], "room")])
	return cases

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
			draw.remask([tile])
			if room == "1590" and draw.built.has(tile):
				for holder: Node in (draw.built[tile] as Node3D).get_children():
					if "1590_south" in str(holder.name):
						print("PROBE mask %d %s %s" % [int((draw.masks[tile] as PackedByteArray)[int(holder.get_meta(SideKitDraw.EDGE_META))]), str(holder.get_meta(SideKitDraw.MASKED_META, "none")), str(holder.get_children().map(func(k: Node) -> String: return "%s %s" % [k.name, str(k.get("visible"))]))])
			var node: Node3D = draw.built.get(tile)
			if node == null:
				continue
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
	view.free()
	seen.sort()
	return seen
