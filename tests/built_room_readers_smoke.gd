# tier: fast
extends "res://tests/test_support.gd"

const LayoutOrder = preload("res://tests/layout_order_smoke.gd")
const SpaceFixture = preload("res://tests/space_fixture.gd")

const FLOOR: float = 5.0

var failed: bool = false

func _initialize() -> void:
	run.call_deferred()

func slope_edge(rise: float) -> PackedFloat32Array:
	var edge := PackedFloat32Array([0.0, 0.0, FLOOR])
	for row: int in range(ReliefMaths.GRID_COUNT):
		for _column: int in range(ReliefMaths.GRID_COUNT):
			edge.append(-float(row - ReliefMaths.GRID_REACH) / 8.0 * rise)
	return edge

func flat_relief() -> PackedFloat32Array:
	var relief := PackedFloat32Array()
	relief.resize(12)
	return relief

func make_side_pieces(map: MapCatalogue) -> void:
	var kits := {
		"meshes": {
			"kit:cavekit/template-wall": {
				"path": "res://assets/cavekit/template-wall.glb",
				"width": 4.0,
				"height": 4.05,
				"depth": 0.5,
				"mirror": false,
			},
		},
		"looks": [["afab98", 0.2]],
	}
	var header := {
		"schema": SidePieces.SCHEMA,
		"inside_only": {},
		"meshes": ["rock", "kit:cavekit/template-wall"],
		"side_index": {
			"flags": [5],
			"shell": [0],
			"role_flags": [1, 5],
			"tile_edges": [[0]],
			"walls": [0],
			"layouts": [[0, [[0, 1000, 420]]]],
			"shapes": [[{"kind": "wall", "face": 7.5, "from": -8, "to": -4, "top": 4.15}]],
		},
		"roles": ["core", "kit_wall"],
		"edges": ["1:east|2:west"],
		"kits": kits,
		"count": 1,
		"tiles": [[0, 0, 0, 1]],
	}
	var text: PackedByteArray = JSON.stringify(header).to_utf8_buffer()
	var raw := PackedByteArray()
	raw.append_array("SIDP".to_ascii_buffer())
	raw.resize(8)
	raw.encode_u32(4, text.size())
	raw.append_array(text)
	var record := PackedByteArray()
	record.resize(SidePieces.RECORD)
	record.encode_u16(SidePieces.MESH_AT, 1)
	record[1] = 1
	record.encode_u16(2, 8000)
	record.encode_u16(4, 8000)
	record.encode_s16(6, 0)
	record.encode_u16(8, 0)
	record.encode_u16(10, 400)
	record.encode_u16(12, 420)
	record[16] = 0
	record.encode_u32(17, 0)
	raw.append_array(record)
	var pieces := SidePieces.new()
	check(pieces.from_raw(raw), "synthetic side pieces read: " + pieces.reason)
	BakedEdges.of(map).bake_pieces = pieces

func make_land_inputs(map: MapCatalogue) -> void:
	var folder: String = test_path("built_room_readers_land")
	DirAccess.make_dir_recursive_absolute(folder)
	var rock := PackedByteArray()
	rock.resize(2 * 2 * 4)
	for i: int in range(4):
		rock[i * 4] = 120
		rock[i * 4 + 1] = 100
		rock[i * 4 + 2] = 80
		rock[i * 4 + 3] = 255
	var file := FileAccess.open_compressed(folder.path_join(LandInputsFile.FILE), FileAccess.WRITE, FileAccess.COMPRESSION_DEFLATE)
	file.store_var({"format": LandInputsFile.FORMAT, "version": LandInputsFile.VERSION, "box": Rect2(0, 1, 2, 2), "palette": {},
		"plate_cuts": [], "held_rooms": {}, "country": PackedByteArray([0, 0, 0, 0]), "owned": PackedByteArray([0, 0, 0, 0]), "rock": rock})
	file.close()
	var inputs := LandInputsFile.new()
	check(inputs.read_in(folder).is_empty(), "synthetic land inputs read")
	map.land_inputs = inputs

func make_formation_field(view: MapRoomView) -> void:
	var field := CaveRoomField.new()
	field.stretch = Vector2.ONE
	field.pieces.resize(CaveRoomField.PIECE)
	field.pieces[0] = 0
	field.pieces.encode_s16(2, 128)
	field.pieces.encode_s16(4, 64)
	field.pieces[8] = 128
	CaveRoomField.attach(view, field, Vector2.ONE)

func run() -> void:
	var map := MapCatalogue.new()
	var overlay: MapOverlay = LayoutOrder.empty_overlay()
	LayoutOrder.add_room(map, "1", Vector3i(0, 0, 0), "FIELD", {"east": "2", "up": "3", "down": "4"})
	LayoutOrder.add_room(map, "2", Vector3i(1, 0, 0), "FIELD", {"west": "1", "north": "5", "up": "6"})
	LayoutOrder.add_room(map, "3", Vector3i(0, 0, 1), "FIELD", {"down": "1"})
	LayoutOrder.add_room(map, "4", Vector3i(0, 0, -1), "CAVERN", {"up": "1"})
	LayoutOrder.add_room(map, "5", Vector3i(1, 1, 0), "ROAD", {"south": "2"})
	LayoutOrder.add_room(map, "6", Vector3i(1, 0, 1), "FIELD", {"down": "2"})
	var positions := {"5": {"local": {"space": "town", "at": [0, 0, 0], "origin": "hand"}}}
	LayoutSpaces.apply_spaces(map.layout, SpaceFixture.section({"town": {
		"rooms": ["5"],
		"front": "2 north",
		"origin": "hand",
		"display": "instance",
		"name": "town",
		"stairwell_model": "res://assets/props/meshy-entrances/Ruined_Catacomb_Entrance.glb",
	}}), null, positions)
	map.layout.ground = GroundHeight.new(map.layout)
	overlay.set_room_entry("1", {"way_models": {"up": "ruined_catacomb_entrance"}})
	bake_made_up(map, overlay)
	BakedFixture.rooms(map, overlay)
	var rows: Dictionary = {}
	for id: String in ["1", "2", "3", "4", "5", "6"]:
		rows[id] = BakedRooms.of(map).rows.row(BakedRooms.TABLE, id).duplicate(true)
	var row1: Dictionary = rows["1"]
	row1["natural_ground"] = true
	row1["masonry"] = "natural"
	row1["sky"] = BakedRooms.OPEN
	row1["look_sky"] = BakedRooms.OPEN
	row1["wall_look"] = "timber"
	var row2: Dictionary = rows["2"]
	row2["sky"] = BakedRooms.OPEN
	row2["look_sky"] = BakedRooms.OPEN
	var row3: Dictionary = rows["3"]
	row3["aloft"] = true
	row3["sky"] = BakedRooms.OPEN
	row3["look_sky"] = BakedRooms.OPEN
	row3["tree_model"] = "oak"
	row3["tree_platform"] = 2.0
	var row6: Dictionary = rows["6"]
	row6["aloft"] = false
	row6["sky"] = BakedRooms.OPEN
	row6["look_sky"] = BakedRooms.OPEN
	BakedFixture.room_rows(map, rows)
	overlay.looks = BakedRooms.looks(map)
	map.layout.rects.sizes["1"] = Vector2(2.0, 1.0)
	var grounds: Dictionary = {}
	for id: String in ["1", "2", "3", "4", "5", "6"]:
		if map.layout.has_ground_record(id):
			grounds[id] = map.layout.ground_record(id).duplicate(true)
	grounds["5"] = {"f": FLOOR, "ed": slope_edge(6.0)}
	map.layout.take_grounds(grounds)
	make_side_pieces(map)
	make_land_inputs(map)
	TileStore.of(map).formation_kinds = ["stalagmite_tall"]
	var east_edge: EdgeWay = BakedEdges.of(map).record("1", "east")
	check(east_edge != null, "east edge record exists")
	if east_edge != null:
		if east_edge.a == "1":
			east_edge.runs_a.clear()
			east_edge.runs_a[BakedEdges.WHOLE_SIDE] = {"side": {"place": "stone_wall"}}
		else:
			east_edge.runs_b.clear()
			east_edge.runs_b[BakedEdges.WHOLE_SIDE] = {"side": {"place": "stone_wall"}}
	var down_edge: EdgeWay = BakedEdges.of(map).record("1", "down")
	check(down_edge != null, "down edge record exists")
	if down_edge != null:
		down_edge.door = {"leaf": "trapdoor"}
	var old_ways: WayRecords = WayRecords.of(map)
	var ways := WayRecords.new()
	ways.found = old_ways.found
	ways.side_rows = old_ways.side_rows.duplicate(true)
	ways.side_rows["1:east|2:west"] = {
		"states": ["open", "closed"],
		"leaf": {"kind": "plank", "size": [2.4, 3.0], "opening": {"depth": 1.2}},
		"faces": {"a": {"room": "1", "dir": "east", "window": {"at": [8.0, 0.0]}}},
	}
	map.set_meta(WayRecords.HELD, ways)
	map.set_meta(WayRecords.OURS, true)

	var view := MapRoomView.new()
	root.add_child(view)
	make_formation_field(view)
	view.begin_build(map, overlay, "1")
	check_eq(built_catalogue_reads_of(func() -> void: check(view.catalogue_of() == map, "building view returns its catalogue")), 0,
		"building view does not error on catalogue_of")

	var up_anchor := {"way": "climb"}
	var down_anchor := {"way_door": true}
	var area_during: ActiveArea = RoomArea.make(view)
	var faces_during: Array[float] = PropSlots.room_faces(view)
	var parts_during: Array[Dictionary] = PropWallArt.wall_parts(view, 2)
	var rock_during: Color = LandRock.under(view)
	var natural_during: bool = view.natural_rock()
	var stamped_up_during: Dictionary = WayMouth.stamped(view, "up", up_anchor)
	var stamped_down_during: Dictionary = WayMouth.stamped(view, "down", down_anchor)
	var is_way_during: bool = WayModel.is_way(view, "up")
	var pillars_during: Array[Mesh] = MapProps.pillar_parts_of(view, map)
	var formations_during: Array[Vector3] = CaveFormations.footprints(view)
	var bands_during: Dictionary = RoomBands.side_facts(view, 2)

	view.end_build()

	var area_after: ActiveArea = RoomArea.make(view)
	var faces_after: Array[float] = PropSlots.room_faces(view)
	var parts_after: Array[Dictionary] = PropWallArt.wall_parts(view, 2)
	var rock_after: Color = LandRock.under(view)
	var natural_after: bool = view.natural_rock()
	var stamped_up_after: Dictionary = WayMouth.stamped(view, "up", up_anchor)
	var stamped_down_after: Dictionary = WayMouth.stamped(view, "down", down_anchor)
	var is_way_after: bool = WayModel.is_way(view, "up")
	var pillars_after: Array[Mesh] = MapProps.pillar_parts_of(view, map)
	var formations_after: Array[Vector3] = CaveFormations.footprints(view)
	var bands_after: Dictionary = RoomBands.side_facts(view, 2)

	check(not area_during.ways.is_empty() and not area_during.swings.is_empty() and area_after.ways == area_during.ways and area_after.stand == area_during.stand
		and area_after.indoor == area_during.indoor and area_after.swings == area_during.swings,
		"room_area.make matches during and after build")
	check(faces_during != PropSlots.UNIT_FACES and faces_after == faces_during,
		"prop_slots.room_faces matches during and after build: %s vs %s" % [faces_during, faces_after])
	check(not parts_during.is_empty() and parts_after == parts_during,
		"prop_wall_art.wall_parts matches during and after build: %s vs %s" % [parts_during, parts_after])
	check(rock_during.a > 0.0 and rock_after == rock_during,
		"land_rock.under matches during and after build: %s vs %s" % [rock_during, rock_after])
	check(natural_during and natural_after == natural_during,
		"natural_rock matches during and after build")
	check(not bool(stamped_up_during.get(WayMouth.OPEN_AIR, true)) and bool(stamped_up_during.get(WayMouth.INTO_TREE, false))
		and stamped_up_during.get(WayMouth.FINISH) == WayMouth.NATURAL and stamped_up_after == stamped_up_during,
		"way_mouth.stamped(up) matches during and after build: %s vs %s" % [stamped_up_during, stamped_up_after])
	check(stamped_down_during.get(WayMouth.FINISH) == WayMouth.FINISHED and stamped_down_after == stamped_down_during,
		"way_mouth.stamped(down) keeps planked lid finish after build: %s vs %s" % [stamped_down_during, stamped_down_after])
	check(is_way_during and is_way_after == is_way_during,
		"way_model.is_way(hand_model) matches during and after build")
	check(pillars_during.size() == 3 and pillars_after == pillars_during,
		"map_props.pillar_parts_of matches during and after build: %d vs %d" % [pillars_during.size(), pillars_after.size()])
	check(formations_during.size() == 1 and formations_after == formations_during,
		"cave_formations.footprints matches during and after build: %s vs %s" % [formations_during, formations_after])
	check(str(bands_during.get("place", "")) == "stone_wall" and bands_after == bands_during,
		"room_bands.side_facts matches during and after build: %s vs %s" % [bands_during, bands_after])

	check_eq(built_catalogue_reads_of(func() -> void: check(view.catalogue_of() == null, "built view returns null catalogue")), 1,
		"asking a built view for catalogue_of emits an error")
	check_eq(built_catalogue_reads_of(func() -> void: check(DrawnGround.catalogue_of(view) == null, "DrawnGround sees null catalogue on built view")), 1,
		"DrawnGround.catalogue_of on a built view emits an error")
	check(DrawnGround.catalogue_of(null) == null, "DrawnGround.catalogue_of returns null for null room")
	view.free()

	var front_view := MapRoomView.new()
	root.add_child(front_view)
	front_view.begin_build(map, overlay, "2")
	var space_way_during: bool = WayModel.is_way(front_view, "north")
	var open_up_during: Dictionary = WayMouth.stamped(front_view, "up", up_anchor)
	front_view.end_build()
	var space_way_after: bool = WayModel.is_way(front_view, "north")
	var open_up_after: Dictionary = WayMouth.stamped(front_view, "up", up_anchor)
	check(space_way_during and space_way_after == space_way_during,
		"way_model.is_way(space_head) matches during and after build")
	check(bool(open_up_during.get(WayMouth.OPEN_AIR, false)) and open_up_after == open_up_during,
		"way_mouth.stamped(open_air up) matches during and after build: %s vs %s" % [open_up_during, open_up_after])
	front_view.free()

	var slope_view := MapRoomView.new()
	root.add_child(slope_view)
	slope_view.begin_build(map, overlay, "5")
	check(slope_view.ground_facts.on_slope, "begin_build records ground_facts.on_slope for room 5")
	slope_view.ground_facts.relief = flat_relief()
	slope_view.ground_facts.land_edge = slope_edge(6.0)
	var sample := Vector3(0.0, -7.0 / 8.0 * 6.0, 7.0)
	var beside_during: float = ShapedRooms.beside_floor(slope_view, sample)
	slope_view.end_build()
	var beside_after: float = ShapedRooms.beside_floor(slope_view, sample)
	check(beside_during < 0.05 and is_equal_approx(beside_after, beside_during),
		"shaped_rooms.beside_floor matches during and after build: %.3f vs %.3f" % [beside_during, beside_after])
	slope_view.free()

	print("built room readers smoke %s" % ("FAILED" if failed else "OK"))
	end_test(1 if failed else 0)
