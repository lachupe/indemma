# tier: fast
extends "res://tests/test_support.gd"

const LayoutOrder = preload("res://tests/layout_order_smoke.gd")
const EAST: int = 2

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func pair(map: MapCatalogue, row: int, words: String, door: bool = false, name: String = "", terrain: String = "FIELD") -> String:
	var id: String = str(100 + row * 2)
	var other: String = str(101 + row * 2)
	LayoutOrder.add_room(map, id, Vector3i(0, row * 4, 0), terrain, {}, {"description": words})
	LayoutOrder.add_room(map, other, Vector3i(1, row * 4, 0), "FIELD", {}, {"description": "A meadow."})
	for ends: Array in [[id, "east", other], [other, "west", id]]:
		map.room_table.set_exit(ends[0], ends[1], {"flags": ["EXIT", "DOOR"] if door else ["EXIT"], "door_flags": [],
			"door_name": name, "outgoing": [ends[2]]})
	return id

func built(map: MapCatalogue, overlay: MapOverlay, id: String) -> MapRoomView:
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(map, overlay, id)
	RoomMaterials.dress(view, map, overlay)
	return view

func arch_of(view: MapRoomView) -> Node:
	var found: Array[Node] = view.find_children("Arch", "Node3D", true, false)
	return found[0] if not found.is_empty() else null

func loose_ways(view: MapRoomView) -> int:
	var count: int = 0
	for node: Node in view.find_children("*", "Node3D", true, false):
		if node.has_meta("kind") and str(node.get_meta("kind")) in PropNames.DOORWAY_KINDS:
			count += 1
	return count

func arches_in(view: MapRoomView) -> int:
	return view.find_children("Arch", "Node3D", true, false).size()

func with_prop(overlay: MapOverlay, id: String, prop: String) -> void:
	overlay.set_room_entry(id, {"props": [{"prop": prop, "origin": "words", "evidence": "test"}]})

func kind(map: MapCatalogue, id: String) -> String:
	return BakedEdges.of(map).record(id, "east").way_kind

func walled(map: MapCatalogue, ids: Array[String], framed: Array[String] = []) -> void:
	var ways: BakedEdges = BakedEdges.of(map)
	var arches_keys: Array[String] = []
	var edges_keys: Array[String] = []
	var entrances_map: Dictionary = {}
	for id: String in ids:
		var key: String = ways.record(id, "east").key
		arches_keys.append(key)
		if id in framed:
			edges_keys.append(key)
			entrances_map[key] = [0.0, 4.0, "archway", "", {"frame": "none"}, 0.0]
	var flags: Array[int] = []
	var walls: Array[int] = []
	var tile_edge_ids: Array[int] = []
	var shell: Array[int] = []
	for i: int in range(edges_keys.size()):
		flags.append(3)
		walls.append(-1)
		shell.append(0)
		tile_edge_ids.append(i)
	var header: Dictionary = {
		"schema": SidePieces.SCHEMA, "inside_only": {}, "meshes": ["kit:wallkits/mannish/wall"], "roles": ["kit_wall"],
		"edges": edges_keys, "arches": arches_keys, "entrances": entrances_map,
		"side_index": {"flags": flags, "shell": shell, "role_flags": [1], "tile_edges": [tile_edge_ids], "walls": walls},
		"count": 0, "tiles": [[0, 0, 0, 0]],
	}
	var text: PackedByteArray = JSON.stringify(header).to_utf8_buffer()
	var raw := PackedByteArray()
	raw.append_array("SIDP".to_ascii_buffer())
	raw.resize(8)
	raw.encode_u32(4, text.size())
	raw.append_array(text)
	var pieces := SidePieces.new()
	check(pieces.from_raw(raw), "synthetic side_pieces reads: " + pieces.reason)
	ways.bake_pieces = pieces

func same_geometry(first: Mesh, second: Mesh) -> bool:
	if first.get_surface_count() != second.get_surface_count() or not first.get_aabb().is_equal_approx(second.get_aabb()):
		return false
	for surface: int in range(first.get_surface_count()):
		var first_vertices: PackedVector3Array = GpuReadback.arrays(first, surface)[Mesh.ARRAY_VERTEX]
		var second_vertices: PackedVector3Array = GpuReadback.arrays(second, surface)[Mesh.ARRAY_VERTEX]
		if first_vertices != second_vertices:
			return false
	return true

func baked_arch(map: MapCatalogue, overlay: MapOverlay, id: String, kit: String, piece: String) -> void:
	var edge: EdgeWay = BakedEdges.of(map).record(id, "east")
	var file: String = WallKits.path_of(kit, piece).trim_prefix("res://assets/").trim_suffix(".glb").simplify_path()
	var expected: Mesh = CaveKit.mesh(piece, "worked", kit)
	check(edge != null and expected != null, "The fixture edge and baked doorway model are available: %s" % file)
	if edge == null or expected == null:
		return
	edge.arch = {"kind": "elven_open", "kit": "elven", "bars": false}
	edge.kit_facts["doorway"] = {"piece": "gate_open", "of": piece, "kit": kit, "file": file, "drawn": file, "opening": DoorwayOpenings.of(file)}
	var view: MapRoomView = built(map, overlay, id)
	var arch := arch_of(view) as MeshInstance3D
	check(arch != null and arch.mesh != null, "The open way draws its baked doorway")
	if arch == null or arch.mesh == null:
		view.free()
		return
	var facts: DoorArch = DoorArch.of(arch)
	check(facts != null and not facts.hangs_leaf and facts.leaf_kit == kit and facts.clear.is_equal_approx(DoorwayOpenings.clear(file)),
		"The open arch carries the kit and measured opening of its baked model")
	check(same_geometry(arch.mesh, expected), "The drawn arch uses the baked model's geometry: %s" % file)

	view._catalogue = map
	view._overlay = overlay
	view.room_build = RoomBuild.new(map, overlay)
	var surface := Node3D.new()
	view.add_child(surface)
	var walking_floor: float = expected.get_aabb().size.y
	view.set_meta(DrawnGround.WALKED_FLOOR, func(_point: Vector3) -> float: return walking_floor)
	var raised := RoomArches.stand(view, map, surface, EAST, view.normals[EAST] * Grid.SIZE * 0.5, 0.0, true, false) as MeshInstance3D
	check(raised != null and raised.mesh != null, "An arch on a raised walking floor is drawn")
	if raised != null and raised.mesh != null:
		var box: AABB = raised.transform * raised.mesh.get_aabb()
		check(is_equal_approx(box.position.y, walking_floor) and is_equal_approx(box.size.y, expected.get_aabb().size.y),
			"A raised arch stands on the walking floor at its model's own height, even with lower ground below")
	view.remove_meta(DrawnGround.WALKED_FLOOR)
	view.room_build = null
	view._catalogue = null
	view._overlay = null
	view.free()

func run() -> void:
	var map := MapCatalogue.new()
	var overlay: MapOverlay = LayoutOrder.empty_overlay()
	var plain: String = pair(map, 0, "An archway leads east.", false, "", "INDOORS")
	var gateway: String = pair(map, 1, "A gateway opens to the east.")
	var away: String = pair(map, 2, "An archway leads north.")
	var door: String = pair(map, 3, "An archway leads east.", true, "door")
	var ruin: String = pair(map, 4, "A ruined arch stands to the east.", false, "", "INDOORS")
	var none: String = pair(map, 5, "Grass.")
	var prop_open: String = pair(map, 6, "A hall.", false, "", "INDOORS")
	var prop_wood: String = pair(map, 7, "A carved, wooden arch stands to the east.", false, "", "INDOORS")
	var prop_bars: String = pair(map, 8, "A hall.", false, "", "INDOORS")
	var bars_door: String = pair(map, 9, "A portcullis hangs in the doorway to the east.", true, "")
	var door_words: String = pair(map, 10, "An archway leads east.", true, "door")
	var bars_loose: String = pair(map, 11, "A large iron gate hangs here halfway open with its long sharp ends pointing towards the ground.", false, "", "INDOORS")
	var bars_iron: String = pair(map, 12, "A paved yard.", false, "", "CITY")
	var bars_across: String = pair(map, 13, "A hall.", false, "", "INDOORS")
	var free: String = pair(map, 14, "An archway leads east.")
	var unwalled: String = pair(map, 15, "An archway leads east.", false, "", "INDOORS")
	with_prop(overlay, prop_open, "archway@east")
	with_prop(overlay, prop_wood, "archway@east")
	with_prop(overlay, prop_bars, "portcullis@east")
	with_prop(overlay, bars_door, "portcullis@east")
	with_prop(overlay, door_words, "archway@east")
	with_prop(overlay, bars_loose, "portcullis")
	with_prop(overlay, bars_iron, "portcullis:iron")
	with_prop(overlay, bars_across, "archway@east")
	with_prop(overlay, str(int(bars_across) + 1), "portcullis@west")
	LayoutSpaces.apply_spaces(map.layout, {}, null, {})
	check_eq(BakedFixture.layout(map, overlay), "", "the made-up map's layout is baked")
	check_eq(BakedFixture.ways(map, overlay), "", "the made-up map's edges are baked")
	walled(map, [plain, ruin, prop_open, prop_wood, prop_bars, bars_across, door, door_words, bars_door, away], [prop_bars, ruin])

	check(kind(map, plain) == "arch", "an open way whose own side words say an archway is an arch, got '%s'" % kind(map, plain))
	check(kind(map, gateway) == "gateway", "a gateway is a gateway, got '%s'" % kind(map, gateway))
	check(kind(map, away) == "open", "an arch named on another side is no arch, got '%s'" % kind(map, away))
	check(kind(map, door) == "door", "a door called door with arch words is still a door, got '%s'" % kind(map, door))
	check(kind(map, none) == "open", "no words, an open way")

	var stone: MapRoomView = built(map, overlay, plain)
	check(arch_of(stone) != null, "an arch piece stands on a named archway")
	check(arch_of(built(map, overlay, away)) == null, "no arch where another side is named")
	check(arch_of(built(map, overlay, free)) == null, "no arch where the bake's side holds no wall on both sides of it: never a single archway (ADR 0427)")
	check(arch_of(built(map, overlay, unwalled)) == null, "a walled room's arch stands only where the bake says its side holds wall on both sides")
	check(arch_of(built(map, overlay, door)) == null, "no loose arch beside a door")
	var ruined: Node = arch_of(built(map, overlay, ruin))
	check(ruined != null and bool((ruined.get_meta("arch_choice") as Dictionary)["ruin"]), "a ruined arch takes the ruin choice")

	var open_view: MapRoomView = built(map, overlay, prop_open)
	check(arches_in(open_view) == 1 and loose_ways(open_view) == 0, "an archway prop on an open way: one arch by the side, no loose prop (%d, %d)" % [arches_in(open_view), loose_ways(open_view)])
	var across: MapRoomView = built(map, overlay, str(int(prop_open) + 1))
	check(arches_in(across) == 0 and loose_ways(across) == 0, "and the room across stands none: one arch for the edge")
	var wood_view: MapRoomView = built(map, overlay, prop_wood)
	var timber: Node = wood_view.find_child("Arch", true, false)
	check(timber != null and bool((timber.get_meta("arch_choice") as Dictionary).get("wood", false)) and loose_ways(wood_view) == 0, "a carved wooden arch is the timber frame")
	var bar_view: MapRoomView = built(map, overlay, prop_bars)
	var bar_arch: Node = bar_view.find_child("Arch", true, false)
	check(bar_arch != null and bool((bar_arch.get_meta("arch_choice") as Dictionary)["bars"]) and loose_ways(bar_view) == 0, "a portcullis on an open way: the arch with its raised bars, no loose prop")
	var across_arch: Node = built(map, overlay, bars_across).find_child("Arch", true, false)
	check(across_arch != null and bool((across_arch.get_meta("arch_choice") as Dictionary)["bars"]),
		"a portcullis the room across names on the way: the arch hangs its bars")
	if WayLid.bars_leaf() != null:
		var leaves := bar_view.find_children("Bars*", "MeshInstance3D", true, false)
		check(not leaves.is_empty(), "and the bars are the barred leaf")
		for leaf: Node in leaves:
			check(leaf.get_parent() == bar_arch, "The arch carries each raised leaf")
	var door_view: MapRoomView = built(map, overlay, bars_door)
	var bars_look: String = str(BakedEdges.door_on(map, bars_door, EAST).get("look", ""))
	check(bars_look == "barred", "a portcullis on a way with a door: the barred leaf, got '%s'" % bars_look)
	check(arches_in(door_view) == 0 and loose_ways(door_view) == 0, "and no second prop or arch beside the door")
	var both: MapRoomView = built(map, overlay, door_words)
	check(arches_in(both) == 0 and loose_ways(both) == 0, "a door with arch words and an archway prop: the door's doorway, no extra arch")
	for loose: String in [bars_loose, bars_iron]:
		var yard: MapRoomView = built(map, overlay, loose)
		MapProps.build(yard, map, overlay)
		check(loose_ways(yard) == 0, "a portcullis without a side stands no loose prop (room %s: %d)" % [loose, loose_ways(yard)])
	check(PropNames.side_owned("portcullis") and PropNames.side_owned("portcullis:iron") and not PropNames.side_owned("archway"),
		"a portcullis is a way's look with or without a side; an archway is a prop the bake keeps to a side")

	var said: Dictionary = {"kind": "elven_open", "kit": "elven", "bars": false}
	check(RoomArches.choice(said, true, false)["piece"] == "gate_open", "an elven arch record: the elven gate_open")
	var named_kit: Dictionary = {"kind": "elven_open", "kit": "rivendell_panel", "bars": false}
	check(RoomArches.choice(named_kit, true, false)["kit"] == "rivendell_panel", "An arch uses the baked side's kit")
	baked_arch(map, overlay, plain, "rivendell_panel", "gate_open")
	baked_arch(map, overlay, prop_open, "rivendell_wall", "gate_carved")
	baked_arch(map, overlay, bars_across, "havens_house", "gate_open")
	var dressed: Dictionary = RoomArches.choice({"kind": "kit", "kit": "", "bars": false}, true, false)
	check(dressed["piece"] == "gate" and not dressed["ruin"], "a town's record: the dressed-stone doorway")
	check(RoomArches.choice({"kind": "ruin", "kit": "", "bars": false}, true, false)["ruin"], "a ruin record is the ruin")
	var wooden: Dictionary = RoomArches.choice({"kind": "timber", "kit": "timber", "bars": false}, true, false)
	check(wooden["kit"] == "timber" and not wooden["ruin"], "a wooden arch is the timber frame")
	check(RoomArches.choice({"kind": "growth", "kit": "", "bars": false}, true, false)["piece"] == "growth", "a growth record is the grown arch")
	check(RoomArches.choice(said, true, true).is_empty() and RoomArches.choice(said, false, false).is_empty() and RoomArches.choice({}, true, false).is_empty(),
		"none with a door, no opening or no record")
	print("Arches smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
