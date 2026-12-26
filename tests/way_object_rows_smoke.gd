# tier: map
# world: readonly
extends "res://tests/test_support.gd"

const SAMPLE: int = 200

class FakeDoors extends Node:
	func key_of(_catalogue: MapCatalogue, id: String) -> String:
		return id
	func is_open(_key: String, _direction: String) -> bool:
		return false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	var opened: BakedMapLoad.Loaded = open_baked_map(map_path)
	if not opened.error.is_empty():
		end_test(1)
		return
	var catalogue: MapCatalogue = opened.catalogue
	var records: WayRecords = WayRecords.of(catalogue)
	if records.side_rows.is_empty():
		skip("data/world/ways.json.gz has no \"sides\" rows (a bake before FIX.794)")
		return
	var secrets: Array[String] = []
	for key: String in records.side_rows:
		var row: Dictionary = records.side_rows[key]
		if str(row.get("drawer", "")) != WayObject.DRAWER:
			continue
		for f: String in (row.get("faces", {}) as Dictionary):
			if bool(row["faces"][f].get("secret", false)):
				secrets.append(key)
				break
	check(not secrets.is_empty(), "the map has secret ways drawn by WayObject")
	var gaps: Array[String] = []
	for key: String in records.side_rows:
		var row: Dictionary = records.side_rows[key]
		for f: String in TypedRead.dict(row, "faces"):
			var face := TypedRead.dict(TypedRead.dict(row, "faces"), f)
			if not WayObject.covered(row, f) or TypedRead.flag(face, "falls") or TypedRead.text(TypedRead.dict(face, "cover"), "of") == "leaf":
				continue
			var drawn := WayObject.make(row, f)
			if drawn == null:
				gaps.append("%s %s" % [key, f])
			else:
				drawn.free()
	check(gaps.is_empty(), "each hidden face whose wall goes on over it is drawn, a model's way too: %d leave a gap, e.g. %s" % [gaps.size(), gaps.slice(0, 8)])
	var bare: Array[String] = []
	var doubled: Array[String] = []
	for key: String in records.side_rows:
		var row: Dictionary = records.side_rows[key]
		if not WayRecords.shuts(row) or str(TypedRead.dict(row, "leaf").get("kind", "none")) in ["none", ""]:
			continue
		var faces := TypedRead.dict(row, "faces")
		if faces.values().any(func(face: Dictionary) -> bool: return TypedRead.flag(face, "falls")):
			continue
		for f: String in faces:
			if WayObject.leafless(row, f):
				continue
			var owners := owners_seen(catalogue, row, f)
			if owners.is_empty():
				bare.append("%s %s" % [key, f])
			elif owners.size() > 1:
				doubled.append("%s %s %s" % [key, f, owners])
	check(bare.is_empty(), "the rule names an owner for each face of a way with a door, falls aside (it does not ask whether a model carries a leaf): %d faces have none, e.g. %s"
			% [bare.size(), bare.slice(0, 8)])
	check(doubled.is_empty(), "the rule names no second owner for a face of a way with a door: %d faces have more, e.g. %s" % [doubled.size(), doubled.slice(0, 8)])
	var guardroom: Dictionary = records.side_rows.get("103154:east|103155:west", {})
	if not guardroom.is_empty():
		check(WayObject.make(guardroom, "a") == null, "103154:east outside portal model gets no WayObject")
		var guardroom_way: WayObject = WayObject.make(guardroom, "b")
		check(guardroom_way != null and WayObject.hangs_leaf(guardroom, "b"), "103155:west inside the Guardroom hangs its door leaf")
		if guardroom_way != null:
			guardroom_way.free()
	var step: int = maxi(1, floori(float(secrets.size()) / SAMPLE))
	var holder := Node3D.new()
	root.add_child(holder)
	var doors := FakeDoors.new()
	holder.add_child(doors)
	var looked: int = 0
	for i: int in range(0, secrets.size(), step):
		var key: String = secrets[i]
		var row: Dictionary = records.side_rows[key]
		DiscoveryPolicy.of(catalogue).configure(catalogue, {}, true)
		var ways: Array[WayObject] = []
		for f: String in (row["faces"] as Dictionary):
			if bool(row["faces"][f].get("falls", false)):
				check(WayObject.make(row, f) == null, "%s %s: no WayObject behind a waterfall" % [key, f])
				continue
			var way: WayObject = WayObject.make(row, f)
			check(way != null, "%s %s: a WayObject" % [key, f])
			if way == null:
				continue
			holder.add_child(way)
			way.follow(catalogue, doors, DiscoveryPolicy.of(catalogue))
			ways.append(way)
			var shut: bool = "closed" in (row.get("states", []) as Array)
			if bool(row["faces"][f]["secret"]) and shut and HouseDoor.walled_up(catalogue, row, str(row["faces"][f]["room"])):
				check(way.shown == WayObject.WALLED and way.find_child(WayObject.COVER_NODE, true, false) == null,
						"%s %s: unknown and shut, the house's own wall stands and no cover (%s)" % [key, f, way.shown])
			elif bool(row["faces"][f]["secret"]) and shut and row["faces"][f].get("cover") is Dictionary:
				check(way.shown == WayObject.COVER and way.find_child(WayObject.COVER_NODE, true, false) != null,
						"%s %s: unknown and shut, the cover stands (%s)" % [key, f, way.shown])
			elif bool(row["faces"][f]["secret"]) and shut:
				check(way.shown != WayObject.COVER and way.find_child(WayObject.COVER_NODE, true, false) == null,
						"%s %s: a secret door its room's words describe has no cover (%s)" % [key, f, way.shown])
		var finder: Dictionary = row["faces"][(row["faces"] as Dictionary).keys().back()]
		DiscoveryPolicy.of(catalogue).learn(str(finder["room"]), str(finder["dir"]))
		for way: WayObject in ways:
			var said: String = "%s %s found" % [key, way.face]
			check(way.shown != WayObject.COVER and way.find_child(WayObject.COVER_NODE, true, false) == null, "%s: no cover left" % said)
			var leaf := TypedRead.text(TypedRead.dict(way.row, "leaf"), "kind", "none")
			var leafed: bool = "closed" in (row.get("states", []) as Array) and not leaf in ["none", ""] and WayObject.seats(way.row).has(way.face)
			check(way.shown == (WayObject.LEAF if leafed else WayObject.NOTHING), "%s: %s (%s)" % [said, "the leaf" if leafed else "nothing", way.shown])
			way.queue_free()
		looked += 1
	gate_models_hang(catalogue, records, holder, doors)
	print("way_object_rows_smoke: %d secret ways looked at of %d" % [looked, secrets.size()])
	holder.queue_free()
	house_sides_close(catalogue, records)
	built_sides_close(catalogue, records)
	DiscoveryPolicy.of(catalogue).configure(catalogue, {}, false)
	end_test(0)

func gate_models_hang(catalogue: MapCatalogue, records: WayRecords, holder: Node3D, doors: Node) -> void:
	var models := TypedRead.dict(JsonFile.fixed(HouseKitCrown.PATH), "gate_models")
	check(not models.is_empty(), "the crowns name gate models")
	for key: String in models:
		var row := TypedRead.dict(records.side_rows, key)
		check(not row.is_empty(), "gate model %s names a row of the ways" % key)
		if row.is_empty():
			continue
		var model := TypedRead.dict(models, key)
		var lift := TypedRead.text(model, "lift_frame")
		var faces := TypedRead.dict(row, "faces")
		DiscoveryPolicy.of(catalogue).configure(catalogue, {}, true)
		var ways: Array[WayObject] = []
		for f: String in faces:
			var way: WayObject = WayObject.make(row, f)
			check(way != null, "%s %s: a WayObject" % [key, f])
			if way == null:
				continue
			holder.add_child(way)
			way.follow(catalogue, doors, DiscoveryPolicy.of(catalogue))
			ways.append(way)
			var lifted: bool = not lift.is_empty() and TypedRead.text(TypedRead.dict(faces, f), "frame") == lift
			var kind := TypedRead.text(TypedRead.dict(way.row, "leaf"), "kind", "none")
			check((kind == "portcullis") == lifted, "%s %s: %s, its row's leaf is %s" % [key, f, "a portcullis" if lifted else "no portcullis", kind])
		for f: String in faces:
			DiscoveryPolicy.of(catalogue).learn(str(faces[f]["room"]), str(faces[f]["dir"]))
		var hung: Array[int] = []
		for way: WayObject in ways:
			var leaf: Node = way.get_node_or_null(WayObject.LEAF_NODE)
			if leaf != null:
				hung.append(WayObject.hung_leaves(leaf).size())
			way.queue_free()
		var pieces: int = 1 if not lift.is_empty() else 2
		check(hung == [pieces], "%s: its gate hangs on one face, leaves %d: %s" % [key, pieces, hung])

func house_sides_close(catalogue: MapCatalogue, records: WayRecords) -> void:
	BuildingIndex.new().configure(catalogue, HouseKitCrown.wall_plans(catalogue), SideKitDraw.site_facts)
	DiscoveryPolicy.of(catalogue).configure(catalogue, {}, true)
	var edges := BakedEdges.of(catalogue)
	var pieces := SidePieces.of(edges)
	var holed: int = 0
	var open: Array[String] = []
	for key: String in records.side_rows:
		var row: Dictionary = records.side_rows[key]
		if not DiscoveryPolicy.row_conceals(row):
			continue
		for f: String in TypedRead.dict(row, "faces"):
			var face := TypedRead.dict(TypedRead.dict(row, "faces"), f)
			var room := TypedRead.text(face, "room")
			var side: int = Grid.SIDES.find(TypedRead.text(face, "dir"))
			var layout := catalogue.layout
			var drawn_by_model := TypedRead.text(face, "wall").begins_with("model:")
			if side < 0 or drawn_by_model or not (HouseDoor.house_on(layout, room) or SpaceRead.house_model(layout, layout.space_of(room))):
				continue
			var edge: String = key if pieces.edge_index.has(key) else pieces.key_of(edges, room, side)
			var kinds: Array = [] if edge.is_empty() else HouseDoor.laid_spans(catalogue, pieces, edge).map(func(span: Dictionary) -> String: return span["kind"])
			if not "wall" in kinds or kinds.all(func(kind: String) -> bool: return kind == "wall"):
				continue
			holed += 1
			if not HouseDoor.walled_up(catalogue, row, room):
				open.append("%s %s %s %s" % [key, f, layout.space_of(room), row.get("drawer", "")])
	print("way_object_rows_smoke: %d hidden faces in a house wall with a hole, %d open before they are found" % [holed, open.size()])
	for line: String in open:
		print("  open: " + line)
	check(holed > 0, "the map has hidden ways through house walls")
	check(open.is_empty(), "before it is found no hidden way leaves a hole in its house's wall: %d do, e.g. %s" % [open.size(), open.slice(0, 8)])

func built_sides_close(catalogue: MapCatalogue, records: WayRecords) -> void:
	var edges := BakedEdges.of(catalogue)
	var pieces := SidePieces.of(edges)
	var tally := {}
	var open: Array[String] = []
	var closed: int = 0
	var modelled: Array[String] = []
	var bared: Array[String] = []
	var own_walls := {}
	for key: String in records.side_rows:
		var row: Dictionary = records.side_rows[key]
		for f: String in TypedRead.dict(row, "faces"):
			var face := TypedRead.dict(TypedRead.dict(row, "faces"), f)
			if not DiscoveryPolicy.face_conceals(face):
				continue
			var room := TypedRead.text(face, "room")
			var side: int = Grid.SIDES.find(TypedRead.text(face, "dir"))
			if side < 0:
				continue
			var edge: String = key if pieces.edge_index.has(key) else pieces.key_of(edges, room, side)
			var entrance := TypedRead.arr(pieces.entrances, edge)
			var door: bool = entrance.size() > 4 and TypedRead.text(TypedRead.dict_of(entrance[4]), "frame") == "kit_doorway"
			var indoors: bool = door and room in pieces.inside_rooms(catalogue, edge) \
					and HouseDoor.laid_spans(catalogue, pieces, edge).any(func(span: Dictionary) -> bool: return span["kind"] == "wall")
			var laid: bool = door and (indoors or HouseDoor.wall_laid(catalogue, key, room, side))
			var walled: bool = HouseDoor.walled_up(catalogue, row, room)
			var cover := TypedRead.text(TypedRead.dict(face, "cover"), "of")
			var kind := "%s/%s frame=%s doorway=%s laid=%s walled=%s" % [TypedRead.text(face, "wall").get_slice(":", 0), cover,
					TypedRead.text(TypedRead.dict(row, "frame"), "kind"), door, laid, walled]
			if door and not walled:
				var spans: Array = HouseDoor.laid_spans(catalogue, pieces, edge).map(func(span: Dictionary) -> String: return span["kind"])
				print("  stays: %s %s %s %s spans=%s roofed=%s shellgap=%s" % [key, f, catalogue.layout.space_of(room), cover, spans,
						pieces.covered_rooms(catalogue, edge), SidePieces.shell_drawn(catalogue, room, side)])
			tally[kind] = TypedRead.int_val(tally.get(kind, 0)) + 1
			var by_model: bool = TypedRead.text(row, "drawer").begins_with("model:") and not in_old_wall(catalogue, row, room)
			if by_model and laid and cover == "kit":
				modelled.append("%s %s" % [key, f])
				if walled:
					bared.append("%s %s" % [key, f])
				continue
			if walled and laid and not in_old_wall(catalogue, row, room):
				var walls := "%s %s" % [TypedRead.text(row, "drawer"), TypedRead.dict(row, "faces").values().map(func(one: Dictionary) -> String: return TypedRead.text(one, "wall").get_slice(":", 0))]
				own_walls[walls] = TypedRead.int_val(own_walls.get(walls, 0)) + 1
			if laid and cover in ["kit", "course"]:
				closed += 1
				if not walled:
					open.append("%s %s %s %s" % [key, f, catalogue.layout.space_of(room), kind])
	for kind: String in tally:
		print("way_object_rows_smoke: %d hidden faces %s" % [tally[kind], kind])
	print("way_object_rows_smoke: %d hidden faces with our own cover beside a laid wall, %d show a doorway before they are found" % [closed, open.size()])
	for line: String in open:
		print("  shows: " + line)
	check(open.is_empty(), "before it is found no doorway stands round our own cover of a hidden way: %d do, e.g. %s" % [open.size(), open.slice(0, 8)])
	for walls: String in own_walls:
		print("way_object_rows_smoke: %d walled for our own cover alone, %s" % [own_walls[walls], walls])
	print("way_object_rows_smoke: %d hidden faces where a model draws the door behind our own cover, %d left with nothing in front of it" % [modelled.size(), bared.size()])
	for line: String in modelled:
		print("  modelled: " + line)
	check(not modelled.is_empty(), "the map has hidden ways whose door a model draws behind our own cover")
	check(bared.is_empty(), "before it is found our own cover stays in front of a door a model draws: %d bared, e.g. %s" % [bared.size(), bared.slice(0, 8)])
	var south := TypedRead.dict(records.side_rows, "34334:south|38129:north")
	check(not south.is_empty() and HouseDoor.walled_up(catalogue, south, "34334"), "34334 south: before it is found the whole wall stands")

func in_old_wall(catalogue: MapCatalogue, row: Dictionary, room: String) -> bool:
	var layout := catalogue.layout
	for face: Dictionary in TypedRead.dict(row, "faces").values():
		var id := TypedRead.text(face, "room")
		var side: int = Grid.SIDES.find(TypedRead.text(face, "dir"))
		if layout.frame_of(id) == layout.frame_of(room) and (HouseDoor.house_on(layout, id) or HouseDoor.rock_wall_on(catalogue, id, side)) \
				and HouseDoor.wall_laid(catalogue, TypedRead.text(row, "key"), id, side, room):
			return true
	return false

func owners_seen(catalogue: MapCatalogue, row: Dictionary, f: String) -> Array[String]:
	var out: Array[String] = []
	var faces := TypedRead.dict(row, "faces")
	var here := TypedRead.text(TypedRead.dict(faces, f), "room")
	var frame := TypedRead.text(TypedRead.dict(faces, f), "frame")
	if WayObject.model_face(row) == f:
		out.append("model")
	for seat: String in WayObject.seats(row):
		var side := TypedRead.dict(faces, seat)
		if TypedRead.text(side, "frame") != frame or not WayObject.hangs_leaf(row, seat) or not WayObject.refusal(row, seat).is_empty():
			continue
		if WayObject.behind_model(row, seat) and not here in InsideOnly.roofed(catalogue, TypedRead.text(side, "room")):
			continue
		out.append("way_object " + seat)
	return out
