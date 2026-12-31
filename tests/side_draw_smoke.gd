# tier: map
extends "res://tests/test_support.gd"

const SideFillFixture = preload("res://tests/side_fill_fixture.gd")

var failed: bool = false

func check_shared_stretches() -> void:
	var spans: Array = [{"kind": "wall", "from": -4.0, "to": 4.0, "face": 7.5}]
	check_eq(SidePieces.sides_of("rest:north/a#0"), [["a", 1]] as Array[Array], "a side left over between two ways belongs to its room")
	check_eq(SidePieces.sides_of("rest:a:east|b:west"), [["a", 2], ["b", 0]] as Array[Array], "a stretch two rooms leave over belongs to both")
	check_eq(SidePieces.rooms_of("rest:a:east|b:west"), PackedStringArray(["a", "b"]), "a stretch two rooms leave over is shown with both")
	check_eq(SidePieces.sides_of("a:east|b:west"), [["a", 2], ["b", 0]] as Array[Array], "a way belongs to the rooms on both its sides")
	for side: int in 4:
		var room := Rect2(0.0, 0.0, 1.5, 1.5)
		var parts: Array = SidePieces.placed_spans(spans, Vector2(0.0, 0.5), room, side) + SidePieces.placed_spans(spans, Vector2(0.5, 1.5), room, side)
		check(RoomBuild.wall_run({"walled": true, "stretches": parts}, -8.0, 8.0), "the stretches of a side close it from corner to corner")
	var lower := Rect2(0.0, 0.0, 1.5, 1.0)
	var upper := Rect2(1.0, 1.0, 1.0, 1.0)
	check(RectIndex.stretch_between(lower, upper, 1) == RectIndex.stretch_between(upper, lower, 3), "both rooms name one shared stretch")
	check(RectIndex.stretch_between(lower, Rect2(1.5, 1.0, 1.0, 1.0), 1) == Vector2.ZERO, "rooms that only touch at a corner share no wall")

func check_families() -> void:
	var table: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/props/side_families.json"))
	check(table is Dictionary and (table as Dictionary).has("families"), "data/props/side_families.json reads")
	if not table is Dictionary:
		return
	var families: Dictionary = (table as Dictionary)["families"]
	check((families["fence"]["models"] as Array).size() > 2, "the fence family has models to choose from")
	for mesh_name: String in families:
		var models: Array = families[mesh_name]["models"]
		if models.size() < 2:
			continue
		for at: int in range(models.size()):
			check(SideDraw.model_of(SideDraw.drawn_of(mesh_name, at)) == str(models[at]),
				"a %s piece of variant %d draws the table's model %d, the one the bake chose" % [mesh_name, at, at])

func check_fence_depth() -> void:
	var layer: Dictionary = {"fit": Vector2(0.5, 1.0), "own": false, "foot": 0.0}
	var plain: Vector3 = SideDraw.piece_pose("wall", "wall", 2.0, 2.0, 0.0, Vector3.ZERO, layer).basis.get_scale()
	var fence: Vector3 = SideDraw.piece_pose("fence", "fence", 2.0, 2.0, 0.0, Vector3.ZERO, layer).basis.get_scale()
	check(is_equal_approx(fence.x, plain.x) and is_equal_approx(fence.y, plain.y), "a fence panel keeps the length and the height the bake gives it")
	check(is_equal_approx(fence.z, plain.z * SideDraw.DEEPER["fence"]) and fence.z > plain.z, "a fence panel is drawn thicker across its line")

func check_gate_posts_and_beams() -> void:
	check(SideDraw.modelled("post") and SideDraw.modelled("lintel"), "gate posts and beams are modelled, not box stand-ins")
	var post_mesh: Mesh = SideDraw.piece_mesh("post")
	check(post_mesh != null and post_mesh.get_surface_count() > 0 and post_mesh.surface_get_material(0) is ShaderMaterial, "the default gate post wears the house timber shader")
	var stone_post: Mesh = SideDraw.piece_mesh(SideDraw.drawn_of("post", 1))
	check(stone_post != null and stone_post.get_surface_count() > 0, "the Grey Havens stone post variant loads")
	var draw := SideDraw.new()
	for at: int in SideDraw.models_of("lintel").size():
		var drawn: String = SideDraw.drawn_of("lintel", at)
		draw.learn(PackedStringArray([drawn]))
		var beam_mesh: Mesh = draw.mesh_of(drawn)
		check(beam_mesh != null and beam_mesh.get_surface_count() > 0 and beam_mesh.surface_get_material(0) is ShaderMaterial, drawn + " wears the house timber shader")
		if beam_mesh == null:
			continue
		var beam_box: AABB = beam_mesh.get_aabb()
		var posed: Transform3D = SideDraw.piece_pose("lintel", drawn, 3.6, 0.35, 0.0, Vector3.ZERO, draw.shared_facts()[drawn] as Dictionary)
		var world_box: AABB = posed * beam_box
		check(is_equal_approx(world_box.size.x, 3.6) and is_equal_approx(world_box.size.y, 0.35) and is_equal_approx(world_box.size.z, 0.35),
			drawn + " keeps its length, height and 0.35 m depth: " + str(world_box.size))
		check(absf(world_box.position.y) < 0.01, drawn + " sits on its bottom edge: " + str(world_box.position.y))
	draw.free()
	var open_post: Mesh = BarrierOpening.made_mesh("post")
	check(open_post != null and open_post.get_surface_count() > 0 and open_post.surface_get_material(0) is ShaderMaterial, "BarrierOpening post wears the house timber shader")
	if open_post != null:
		var open_box: AABB = open_post.get_aabb()
		check(absf(open_box.position.y) < 0.01 and is_equal_approx(open_box.size.y, 1.0) and is_equal_approx(open_box.size.x, 0.26),
			"BarrierOpening post keeps its 0.26 x 1.0 unit footprint on y 0: " + str(open_box))

func run() -> void:
	check_near_lookup()
	check_families()
	check_fence_depth()
	check_gate_posts_and_beams()
	for wide: float in [0.14, 4.035, 7.9305]:
		check_kit_mesh("kit:house_parts/bree_line/palisade-b:cut:%.3f:0.000" % wide,
			{"path": "res://assets/house_parts/bree_line/palisade-b.glb", "width": wide, "height": 5.0, "depth": 1.0, "mirror": false, "cut": 0.0})
	var pieces := SidePieces.new()
	var path: String = BakeFolder.folder().path_join(BakeFolder.SIDE_PIECES)
	if not FileAccess.file_exists(path):
		skip("data/world/side_pieces.bin is not in this checkout")
		return
	check(pieces.read(path), "the file reads: " + pieces.reason)
	if not pieces.loaded:
		end_test(1)
		return
	check(pieces.count > 0 and pieces.tiles.size() > 0, "it holds pieces by tile")
	check_kit_mesh("kit:look/timber/wall:box", {"path": "", "width": 1.0, "height": 1.0, "depth": 0.6, "mirror": false, "box": true, "look": "timber", "piece": "wall"})
	var used_meshes := PackedByteArray()
	used_meshes.resize(pieces.meshes.size())
	for at: int in range(pieces.count):
		used_meshes[pieces.data.decode_u16(at * SidePieces.RECORD + SidePieces.MESH_AT)] = 1
	for i: int in range(pieces.meshes.size()):
		var mesh_name: String = pieces.meshes[i]
		if SideKitDraw.is_kit(mesh_name):
			check_kit_mesh(mesh_name, pieces.kit_meshes.get(mesh_name, {}))
			continue
		check(SideDraw.KIND_OF.has(mesh_name), "the file's mesh %s has a stand-in in SideDraw.KIND_OF" % mesh_name)
		if used_meshes[i] == 1:
			check(mesh_name in ["tree", "crown", "limb", "bank"] or not SideDraw.KIND_OF[mesh_name].is_empty() or SideDraw.modelled(mesh_name),
				"no baked side piece falls through to box(): " + mesh_name)
		if not SideDraw.model_of(mesh_name).is_empty():
			check(SideDraw.modelled(mesh_name), "%s draws its model %s, installed, not a fallback" % [mesh_name, SideDraw.model_of(mesh_name)])
	var total: int = 0
	for tile: Vector2i in pieces.tiles:
		total += pieces.tiles[tile].y
	for tile: Vector4i in pieces.frame_tiles:
		total += pieces.frame_tiles[tile].y
	check(total == pieces.count, "the tiles hold every piece once")
	var holds := PackedByteArray()
	holds.resize(pieces.edges.size())
	for at: int in range(pieces.count):
		holds[pieces.data.decode_u32(at * SidePieces.RECORD + 17)] = 1
	var bare: Array[String] = []
	for key: String in pieces.edge_index:
		var edge: int = pieces.edge_index[key]
		if pieces.closed[edge] == 1 and holds[edge] == 0 and not pieces.interface.has(key) and not pieces.land_edges.has(key) and not pieces.held.has(key):
			bare.append(key)
	check(bare.is_empty(), "every edge the bake draws holds a piece or is the land's, an interface's or held by another drawer (%d bare): %s" % [bare.size(), bare.slice(0, 6)])
	var draw := SideDraw.new()
	draw.pieces = pieces
	var wall: Mesh = draw.mesh_of("field_wall")
	check(SideDraw.modelled("field_wall") and wall != null and wall.get_surface_count() >= 1, "the field wall is a model")
	check(draw.mesh_of("block") == null, "no code-made block mesh is left")
	if wall != null:
		var box: AABB = wall.get_aabb()
		check(box.size.x > 3.0 and box.size.y > 0.8 and absf(box.position.y) < 0.1, "the field wall model stands on y 0 and runs along x: " + str(box))
		var normals: PackedVector3Array = wall.surface_get_arrays(0)[Mesh.ARRAY_NORMAL]
		var sound: bool = not normals.is_empty()
		for n: Vector3 in normals:
			sound = sound and n.is_finite() and absf(n.length() - 1.0) < 0.01
		check(sound, "the wall's normals are unit")
		var held: Array = GpuReadback.surfaces_of(wall as ArrayMesh)
		var levels: Array = (held[0] as Dictionary).get("lods", []) as Array
		var width: int = 2 if wall.surface_get_array_len(0) < 65536 else 4
		var counts: Array[int] = [wall.surface_get_array_index_len(0) / 3]
		var edges: Array[float] = []
		for at: int in range(0, levels.size() - 1, 2):
			edges.append(float(levels[at]))
			counts.append((levels[at + 1] as PackedByteArray).size() / width / 3)
		print("SIDE_WALL_LODS triangles per level, nearest first: ", counts, " edge lengths ", edges)
		check(not levels.is_empty(), "the wall model keeps distance levels through the copy the side drawer makes: %s" % str(counts))
	draw.free()
	check_lips()
	check_kits()
	check_one_inner_face_per_ring_side()
	check_kit_looks()
	check_concealed_frames()
	check_filled(pieces)
	if FileAccess.file_exists("res://data/world/sides.json"):
		var doc: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/world/sides.json"))
		var entrances: int = 0
		var bad: int = 0
		for key: String in (doc as Dictionary)["sides"]:
			var side: Dictionary = (doc as Dictionary)["sides"][key]
			if not side.has("entrance"):
				continue
			entrances += 1
			var entrance: Dictionary = side["entrance"]
			var faces: Dictionary = entrance.get("faces", {})
			if not entrance is Dictionary or (entrance.get("at", []) as Array).size() != 2 or faces.is_empty() or faces.size() > 2:
				bad += 1
		check(entrances > 0 and bad == 0, "every entrance is one record: one point, one or two faces (%d entrances, %d bad)" % [entrances, bad])
	end_test(1 if failed else 0)

func check_filled(pieces: SidePieces) -> void:
	var map: MapCatalogue = SideFillFixture.map_of_folder()
	check(SideFillFixture.chunks_here(map), "the bake folder holds %s" % SideChunks.FILE)
	var draw: SideDraw = SideFillFixture.filled(map, pieces)
	if draw == null:
		check(false, "the side fill finishes")
		return
	draw.catalogue = null
	draw.follow_origin(Vector3i.ZERO)
	var best: Vector4i = SideFillFixture.densest(draw)
	check(best.x == 0, "the world has a side tile")
	if best.x != 0:
		draw.free()
		return
	draw.upload(best)
	check(draw.built.has(best), "the tile is built")
	var node: Node3D = draw.built[best]
	var posed: Dictionary = draw.posed_of(best)
	var closing: int = 0
	for key: String in posed["layers"]:
		closing += int(posed["layers"][key]["count"]) if key.ends_with(SideDraw.CLOSING) else 0
	check(node.find_children("*", "MultiMeshInstance3D", true, false).size() == draw.layers, "every MultiMesh is counted a layer (%d layers)" % draw.layers)
	for part: Node in node.get_children():
		if not part.name.begins_with("Part_"):
			continue
		var stand_ins: Dictionary = {}
		for child: Node in part.get_children():
			if child is MultiMeshInstance3D:
				check(not stand_ins.has(child.name), "a MultiMesh a mesh: %s once in %s" % [child.name, part.name])
				stand_ins[child.name] = true
				var box: AABB = (child as MultiMeshInstance3D).multimesh.get_aabb()
				check(box.size.x <= SideDraw.PART + 12.0 and box.size.z <= SideDraw.PART + 12.0, "%s/%s stays within its part (%s)" % [part.name, child.name, box.size])
	check_closing_unhidden(node, closing)
	var inside: bool = true
	for layer: Node in node.find_children("Side_*", "MultiMeshInstance3D", true, false):
		if not layer.has_meta(SideDraw.META_ROW):
			continue
		var multi: MultiMesh = (layer as MultiMeshInstance3D).multimesh
		var plain: String = layer.name.trim_prefix("Side_").get_slice("_r_", 0)
		if NatureKit.is_tree(plain):
			check((layer as MultiMeshInstance3D).visibility_range_end == 0.0 and not multi.use_colors, "%s is a forest model with no visibility range (FIX.552: never cut by the camera's distance), no cone" % layer.name)
		if plain in SideDraw.SMALL:
			var row: Array = layer.get_meta(SideDraw.META_ROW)
			var scale: Vector3 = BatchPoses.from_rows(row[0] as PackedFloat32Array, 0).basis.get_scale()
			var size: float = multi.mesh.get_aabb().get_longest_axis_size() * maxf(scale.x, maxf(scale.y, scale.z))
			var ranged: bool = (layer as MultiMeshInstance3D).visibility_range_end > 0.0
			check(ranged == (DrawReach.reach_of(size) > 0.0), "%s, %.2f long, has a visibility range as its size asks (%s)" % [layer.name, size, ranged])
		for k: int in range(multi.instance_count):
			var pose: Transform3D = multi.get_instance_transform(k)
			inside = inside and pose.origin.is_finite() and pose.origin.x >= -1.0 and pose.origin.x <= SidePieces.TILE + 1.0 \
				and pose.origin.z <= 1.0 and pose.origin.z >= -SidePieces.TILE - 1.0 and pose.basis.get_scale().is_finite() and pose.basis.get_scale().y > 0.0
	check(inside, "every pose is finite and stands in its tile")
	check_room_tiles(draw, pieces)
	check_discovery(draw, pieces, best, map)
	check_land_hidden(draw)
	check_frames(draw, pieces)
	draw.free()
	check_kit_trees(map, pieces, best)

func check_discovery(draw: SideDraw, pieces: SidePieces, best: Vector4i, map: MapCatalogue) -> void:
	var posed: Dictionary = draw.posed_of(best)
	var edges := PackedInt32Array(posed["edges"])
	var pick: int = -1
	for edge: int in edges:
		if edge >= 0 and pieces.closed[edge] == 1 and not pieces.room_a[edge].is_empty():
			pick = edge
			break
	check(pick >= 0, "the densest tile has a closed edge between rooms")
	if pick < 0:
		return
	draw.catalogue = map
	for edge: int in edges:
		for id: String in [pieces.room_a[edge], pieces.room_b[edge]] if edge >= 0 else []:
			if not id.is_empty() and not map.room_table.has(id):
				map.room_table.add(room_record(id, {}))
	DiscoveryPolicy.of(map).enabled = true
	draw.follow_discovery()
	var none: PackedByteArray = draw.masks[best]
	check(none.count(0) == none.size(), "no room discovered: every edge of the tile is masked")
	var version: int = draw.tiles_version
	draw.follow_discovery()
	check(draw.tiles_version == version, "no change in discovery: nothing is touched")
	DiscoveryPolicy.of(map).visit(pieces.room_a[pick])
	draw.follow_discovery()
	var mask: PackedByteArray = draw.masks[best]
	var wrong: int = 0
	var shown: int = 0
	for k: int in edges.size():
		var edge: int = edges[k]
		var wanted: bool = edge >= 0 and pieces.closed[edge] == 1 and (pieces.room_a[edge] == pieces.room_a[pick] or pieces.room_b[edge] == pieces.room_a[pick])
		shown += 1 if mask[k] != 0 else 0
		wrong += 1 if (mask[k] != 0) != wanted else 0
	check(wrong == 0 and shown > 0, "a room discovered: its sides show, no other (%d shown, %d wrong)" % [shown, wrong])
	check(draw.tiles_version == version + 1, "only the tile of the discovered room is touched (%d)" % (draw.tiles_version - version))
	check(mask == draw.mask_of(best, posed), "incremental sight equals the full recompute")
	DiscoveryPolicy.of(map).enabled = false
	DiscoveryPolicy.of(map).configure(map, {}, false)
	draw.follow_discovery()

func check_closing_unhidden(node: Node3D, closing: int) -> void:
	for mesh_name: String in SideDraw.SMALL:
		check(not SideDraw.ranged(mesh_name + SideDraw.CLOSING), "a closing %s has no hide distance" % mesh_name)
	var drawn: int = 0
	var hidden: int = 0
	var cut: int = 0
	for child: Node in node.find_children("*", "MultiMeshInstance3D", true, false):
		var layer := child as MultiMeshInstance3D
		if layer != null and String(layer.name).ends_with(SideDraw.CLOSING.replace(":", "_")):
			drawn += layer.multimesh.instance_count
			hidden += layer.multimesh.instance_count if layer.visibility_range_end > 0.0 else 0
			cut += layer.multimesh.instance_count if cut_in_the_way(layer.multimesh.mesh) else 0
	check(drawn == closing, "every closing piece of the tile is drawn in a closing layer (%d of %d)" % [drawn, closing])
	check(hidden == 0, "no closing piece has a hide distance (%d)" % hidden)
	check(cut == 0, "no closing piece is left out between the camera and the figure: its leaves fade as walls do (%d)" % cut)

static func cut_in_the_way(mesh: Mesh) -> bool:
	for surface: int in range(mesh.get_surface_count() if mesh != null else 0):
		var shaded := mesh.surface_get_material(surface) as ShaderMaterial
		if shaded != null and Palette.is_canopy(shaded.shader) and not is_equal_approx(float(shaded.get_shader_parameter("in_the_way")), Palette.FADE_OPACITY):
			return true
	return false

func check_lips() -> void:
	check(SidePieces.rooms_of("lip:ridge:253.-72/4411#2") == PackedStringArray(["4411", ""]), "a lip's room is the one after the slash")
	check(SidePieces.rooms_of("steps:9:north|7:south") == PackedStringArray(["9", "7"]), "a way's steps show with the way's two rooms")
	check(SidePieces.pseudo("rest:south/8037#0") and SidePieces.rooms_of("rest:south/8037#0") == PackedStringArray(["8037", ""]),
		"a room's own wall past its ways (FIX.417) is a pseudo side shown with its room")
	check(SidePieces.pseudo("steps:9:north|7:south") and SidePieces.pseudo("lip:r/1#0") and not SidePieces.pseudo("9:north|7:south"),
		"the pseudo sides are kept out of the edge table's exclusion")
	check(SidePieces.rooms_of("9:north|7:south") == PackedStringArray(["9", "7"]) and SidePieces.rooms_of("9:north") == PackedStringArray(["9", ""]), "a plain key and one without a bar read")
	var header := {"schema": SidePieces.SCHEMA, "meshes": ["tree", "rock"], "roles": ["core", "hero"], "edges": ["lip:ridge:1.2/4411#0", "lonely", "5:north|6:south", "7:north|8:south", "9:north|10:south"],
		"side_index": {"flags": [1, 1, 1, 0, 1], "shell": [0, 0, 0, 0, 0], "role_flags": [1, 1], "tile_edges": [[0, 1, 2]], "walls": [-1, -1, -1, -1, -1]},
		"inside_only": {}, "interface": ["9:north|10:south"], "count": 3, "tiles": [[0, 0, 0, 3]]}
	var text: PackedByteArray = JSON.stringify(header).to_utf8_buffer()
	var raw := PackedByteArray()
	raw.append_array("SIDP".to_ascii_buffer())
	raw.resize(8)
	raw.encode_u32(4, text.size())
	raw.append_array(text)
	var poses: Array[Transform3D] = []
	for k: int in range(3):
		var record := PackedByteArray()
		record.resize(SidePieces.RECORD)
		record.encode_u16(SidePieces.MESH_AT, 0 if k == 0 else 1)
		record.encode_u16(2, 1000 * (k + 1))
		record.encode_u16(4, 2000)
		record.encode_u16(10, 100)
		record.encode_u16(12, 600)
		record[14] = 30
		record[15] = 50
		record[16] = 20
		record.encode_u32(17, k)
		raw.append_array(record)
	var made := SidePieces.new()
	check(made.from_raw(raw), "synthetic file reads: " + made.reason)
	check(made.room_a[0] == "4411" and made.room_b[0] == "" and made.room_a[1] == "lonely" and made.room_b[2] == "6", "the rooms of lip, lonely and plain edges")
	check(made.draws("lip:ridge:1.2/4411#0") and made.draws("lonely"), "lip and bar-less pieces are closed courses")
	check(made.interface == PackedStringArray(["9:north|10:south"]), "the header's interface list reads")
	check(made.draws("9:north|10:south"), "the interface beside a city counts drawn with no piece: the old builders stand down")
	check(made.interface_edges.has("9:north|10:south") and not made.interface_edges.has("7:north|8:south") and not made.interface_edges.has("5:north|6:south"),
		"a city's interface is nobody's to close (SidePieces.in_interface(): no hedge prop of the room's words there); a city's own side is the bake's")
	var map := MapCatalogue.new()
	map.room_table.add(room_record("4411", {}))
	DiscoveryPolicy.of(map).enabled = true
	check(not made.lit(0, map), "a lip does not show while its room is not drawn")
	made.forget_lit()
	DiscoveryPolicy.of(map).visit("4411")
	check(made.lit(0, map) and not made.lit(2, map), "a lip shows when its room is drawn")
	check(SideDraw.lifted_colour(Color8(30, 50, 20)).v >= SideDraw.UNDERGROWTH_VALUE - 0.001 and SideDraw.lifted_colour(Color(0.9, 0.9, 0.9)).v > 0.89 \
		and SideDraw.lifted_colour(Color8(0x4a, 0x5a, 0x2c)).s <= SideDraw.UNDERGROWTH_SATURATION + 0.001, "dark undergrowth is lifted, light is not, no lifted green is lime")

func check_kit_trees(map: MapCatalogue, pieces: SidePieces, best: Vector4i) -> void:
	var trees_key: String = "%s/%s" % [GraphicsSettings.SECTION, GraphicsSettings.TREES_KEY]
	ProjectSettings.set_setting(trees_key, "2k")
	var kit: SideDraw = SideFillFixture.filled(map, pieces)
	if kit != null:
		kit.follow_origin(Vector3i.ZERO)
		kit.upload(best)
		var meshed: bool = kit.built.has(best)
		for layer: Node in (kit.built[best] as Node3D).find_children("Side_*", "MultiMeshInstance3D", true, false) if meshed else []:
			meshed = meshed and (layer as MultiMeshInstance3D).multimesh.mesh != null
		check(not NatureKit.trial_looks().is_empty() and meshed, "with the kit's trees every layer has a mesh (%d layers)" % kit.layers)
		kit.free()
	ProjectSettings.set_setting(trees_key, null)

func check_kit_mesh(mesh_name: String, facts: Dictionary) -> void:
	check(not facts.is_empty() and (facts.has("look") or ResourceLoader.exists(str(facts.get("path", "")))),
		"the kit mesh %s is in the kits table with its file (or the wall look it is built of)" % mesh_name)
	var kits := SideKitDraw.new()
	var shape: Mesh = kits.mesh_of(mesh_name, facts)
	check(shape != null and shape.get_surface_count() > 0, "the kit mesh %s loads" % mesh_name)
	if shape == null or bool(facts.get("box", false)):
		return
	var box: AABB = shape.get_aabb()
	var near: float = 0.05 if facts.has("look") else 0.02
	var stands: float = box.size.y
	if facts.has("cut"):
		var whole_facts: Dictionary = facts.duplicate()
		whole_facts.erase("cut")
		var whole: Mesh = kits.mesh_of(":".join(mesh_name.split(":").slice(0, 2)), whole_facts)
		var low: float = float(facts["cut"])
		var top: float = top_within(whole, float(facts.get("width", 0.0)) * 0.5)
		check(absf(box.position.y) < near and absf(box.end.y - (top - low)) < near,
			"%s is as tall as the model stands within its cut (%s, the model %s less %s)" % [mesh_name, box, top, low])
		stands = whole.get_aabb().end.y - low
	check(absf(box.size.x - float(facts.get("width", 0.0))) < near and absf(stands - float(facts.get("height", 0.0))) < near,
		"%s is as wide and tall as the bake laid it (%s, table %s x %s)" % [mesh_name, box.size, facts.get("width"), facts.get("height")])
	if bool(facts.get("mirror", false)):
		var plain: Mesh = kits.mesh_of(mesh_name.trim_suffix(":m"), facts.merged({"mirror": false}, true))
		check(plain != shape and absf(box.position.x + plain.get_aabb().end.x) < 0.01, "%s is the module turned end to end" % mesh_name)

func top_within(mesh: Mesh, half: float) -> float:
	var faces: PackedVector3Array = mesh.get_faces()
	var top: float = -INF
	for at: int in range(faces.size()):
		var from: Vector3 = faces[at]
		var to: Vector3 = faces[at + 1 if at % 3 < 2 else at - 2]
		if absf(from.x) <= half:
			top = maxf(top, from.y)
		for line: float in [-half, half]:
			if (from.x - line) * (to.x - line) < 0.0:
				top = maxf(top, lerpf(from.y, to.y, (line - from.x) / (to.x - from.x)))
	return top

func kit_pose(record: PackedByteArray, facts: Dictionary) -> Transform3D:
	var along: float = record.decode_u16(10) / 100.0 / float(facts["width"])
	var depth: float = float(facts["depth"])
	var basis := Basis(Vector3.UP, record.decode_u16(8) / 65535.0 * TAU) * Basis.from_scale(Vector3(along,
		record.decode_u16(12) / 100.0 / float(facts["height"]), depth if depth > 0.0 else along))
	return Transform3D(basis, Vector3(record.decode_u16(2) / 65535.0 * SidePieces.TILE, record.decode_s16(6) / 100.0,
		-record.decode_u16(4) / 65535.0 * SidePieces.TILE))

func kit_rows(poses: Array[Transform3D]) -> PackedFloat32Array:
	var rows := PackedFloat32Array()
	for pose: Transform3D in poses:
		rows.append_array(PackedFloat32Array([pose.basis.x.x, pose.basis.y.x, pose.basis.z.x, pose.origin.x,
			pose.basis.x.y, pose.basis.y.y, pose.basis.z.y, pose.origin.y, pose.basis.x.z, pose.basis.y.z, pose.basis.z.z, pose.origin.z]))
	return rows

func check_one_inner_face_per_ring_side() -> void:
	var kits := SideKitDraw.new()
	var names: Array[String] = ["kit:house_parts/tharbad/city-wall-a", "kit:house_parts/tharbad/city-wall-b"]
	var files: Array[String] = ["city-wall-a", "city-wall-b"]
	var groups: Dictionary = {}
	var runs: Array[AABB] = []
	for which: int in 2:
		var facts: Dictionary = {"path": "res://assets/house_parts/tharbad/%s.glb" % files[which], "width": 4.0, "height": 6.0, "depth": 1.4, "mirror": false}
		var shape: Mesh = kits.mesh_of(names[which], facts)
		check(shape != null, "%s loads" % files[which])
		if shape == null:
			return
		var poses: Array[Transform3D] = []
		for module: int in range(which, 4, 2):
			poses.append(Transform3D(Basis.IDENTITY, Vector3(-8.0 + module * 4.0 + 2.0, 0.0, 0.0)))
		var rows := kit_rows(poses)
		groups[names[which]] = [names[which], [], 2, poses.size(), rows, 0.0, Rect2(), true, facts]
		var run := BatchPoses.from_rows(rows, 0) * shape.get_aabb()
		for at: int in range(12, rows.size(), 12):
			run = run.merge(BatchPoses.from_rows(rows, at) * shape.get_aabb())
		runs.append(run)
	var pieces := SidePieces.new()
	var merged := kits.wall_runs(groups, pieces, false, true)
	var union := runs[0].merge(runs[1])
	check(merged.size() == 1 and merged[0].is_equal_approx(union), "the wall runs of a ring side, city-wall-a and city-wall-b, are one run (%s, want %s)" % [merged, union])
	check(merged[0].size.x > runs[0].size.x + 3.0 and merged[0].size.x > runs[1].size.x + 3.0, "that run is longer than either wall alone")
	var apart := kits.wall_runs(groups, pieces, false, false)
	check(apart.size() == 2 and apart[0].is_equal_approx(runs[0]) and apart[1].is_equal_approx(runs[1]), "off a ring each wall keeps its own run")
	groups[names[1]][7] = false
	check(kits.wall_runs(groups, pieces, false, true).size() == 1 and kits.wall_runs(groups, pieces, false, true)[0].is_equal_approx(runs[0]), "a group that is not a wall run is left out of the run")

func check_kits() -> void:
	var kits := {"meshes": {
		"kit:cavekit/template-wall": {"path": "res://assets/cavekit/template-wall.glb", "width": 4.0, "height": 4.05, "depth": 0.5, "mirror": false},
		"kit:cavekit/template-wall:m": {"path": "res://assets/cavekit/template-wall.glb", "width": 4.0, "height": 4.05, "depth": 0.5, "mirror": true},
		"kit:cavekit/template-detail": {"path": "res://assets/cavekit/template-detail.glb", "width": 2.64, "height": 4.35, "depth": 0.0, "mirror": false}},
		"looks": [["afab98", 0.2]]}
	var header := {"schema": SidePieces.SCHEMA, "inside_only": {}, "meshes": ["rock", "kit:cavekit/template-wall", "kit:cavekit/template-wall:m", "kit:cavekit/template-detail"],
		"side_index": {"flags": [5], "shell": [0], "role_flags": [1, 5, 5], "tile_edges": [[0]], "walls": [0], "layouts": [[0, [[0, 1000, 420]]]],
			"shapes": [[{"kind": "wall", "face": 7.5, "from": -8, "to": -4, "top": 4.15}]]},
		"roles": ["core", "kit_wall", "kit_seam"], "edges": ["1:east|2:west"], "kits": kits, "count": 3, "tiles": [[0, 0, 0, 3]]}
	var text: PackedByteArray = JSON.stringify(header).to_utf8_buffer()
	var raw := PackedByteArray()
	raw.append_array("SIDP".to_ascii_buffer())
	raw.resize(8)
	raw.encode_u32(4, text.size())
	raw.append_array(text)
	var poses: Array[Transform3D] = []
	for k: int in range(3):
		var record := PackedByteArray()
		record.resize(SidePieces.RECORD)
		record.encode_u16(SidePieces.MESH_AT, k + 1)
		record[1] = 2 if k == 2 else 1
		record.encode_u16(2, 8000)
		record.encode_u16(4, 8000 if k < 2 else 9000)
		record.encode_s16(6, 1000)
		record.encode_u16(8, 0 if k == 0 else 32767)
		record.encode_u16(10, 412 if k < 2 else 100)
		record.encode_u16(12, 420)
		record[16] = k
		record.encode_u32(17, 0)
		raw.append_array(record)
		poses.append(kit_pose(record, kits["meshes"][header["meshes"][k + 1]]))
	var made := SidePieces.new()
	check(made.from_raw(raw), "a kit file reads: " + made.reason)
	var wall: Array = made.wall_layout("1:east|2:west")
	check(is_equal_approx(made.wall_top(wall, 10.0), 4.2) and made.wall_top(wall, 9.0) == 0.0, "wall height follows the live floor")
	made.roles[2] = SidePieces.POST
	made.data.encode_u16(2 * SidePieces.RECORD + 12, 500)
	check(is_equal_approx(made.own_wall_top("1", "1:east|2:west", 10.0), 4.2) and made.own_wall_top("1", "1:east|2:west", 9.0) == 0.0
		and made.own_wall_top("1", "3:east|", 10.0) == 0.0, "a taller corner post is no part of the wall's own top")
	made.roles[2] = "kit_seam"
	made.data.encode_u16(2 * SidePieces.RECORD + 12, 420)
	var view := MapRoomView.new()
	view.wall_kit = "timber"
	view.bake_sides.append({"drawn": true, "stretches": made.wall_spans(wall)})
	var spans: Array[Dictionary] = PropWallArt.baked_stretches(view, 0)
	check(spans.size() == 1 and spans[0]["from"] == -8.0 and spans[0]["kit"] == "timber" and not made.wall_spans(wall)[0].has("kit"),
		"mounts use the exported spans without changing the shared wall")
	view.free()
	check_shared_stretches()
	check(made.kit_meshes.size() == 3 and made.kit_looks.size() == 1 and made.kit_edges[0] == 1 and made.draws("1:east|2:west"),
		"its kits table reads and the edge is a kit's, drawn by the bake")
	var names := PackedStringArray(header["meshes"] as Array) + PackedStringArray(header["roles"] as Array)
	var roles: Array[int] = [names.find("kit_wall"), names.find("kit_wall"), names.find("kit_seam")]
	var kit_list: Array = []
	for k: int in range(3):
		kit_list.append({"edge": 0, "mesh": k + 1, "look": 0, "tone": k, "poses": kit_rows([poses[k]]), "roles": PackedInt32Array([roles[k]])})
	var line_sum: Vector3 = poses[0].origin + poses[1].origin
	var run: float = poses[0].origin.x
	var half: float = 412 / 100.0 * 0.5
	var decoded := {"names": names, "edges": PackedStringArray(["1:east|2:west"]), "game_edges": PackedInt32Array([0]), "drawn": PackedStringArray(),
		"across": PackedVector3Array([Vector3.RIGHT]), "rows": PackedByteArray(), "count": 0, "banks": [], "kits": kit_list,
		"lines": [{"edge": 0, "sum": line_sum, "count": 2, "z": Vector3.BACK, "x": Vector3.RIGHT, "lo": run - half, "hi": run + half}]}
	var posed: Dictionary = SideDraw.pose_chunk(decoded, made, {}, {})
	var draw := SideDraw.new()
	draw.take_pieces(made)
	draw.follow_origin(Vector3i.ZERO)
	var tile: Vector4i = SideDraw.key_of(Vector2i.ZERO)
	draw.fill().posed[tile] = posed
	draw.make_now(posed)
	draw.upload(tile)
	var holders: Array = (draw.built[tile] as Node3D).get_children()
	check(draw.instances == 3 and draw.layers == 3 and holders.size() == 1 and holders[0].has_meta("plane_center"),
		"the edge's three modules draw under one node (%d in %d layers, %d nodes)" % [draw.instances, draw.layers, holders.size()])
	var good: bool = true
	for layer: Node in (holders[0] as Node).get_children():
		var multi: MultiMesh = (layer as MultiMeshInstance3D).multimesh
		good = good and multi.mesh != null and not multi.use_colors and Chamber.opaque_of(layer) is ShaderMaterial
		for k: int in range(multi.instance_count):
			var scale: Vector3 = multi.get_instance_transform(k).basis.get_scale()
			good = good and scale.x > 0.0 and scale.y > 0.0 and scale.z > 0.0 and absf(scale.y - 420.0 / 405.0) < 0.05 if layer.name.contains("wall") else good
	check(good, "every module has its mesh, a palette material and no negative scale")
	(draw.built[SideDraw.key_of(Vector2i.ZERO)] as Node3D).position = Vector3.ZERO
	var camera := Camera3D.new()
	camera.position = Vector3(8.0, 12.0, -20.0)
	get_root().add_child(camera)
	get_root().add_child(draw)
	camera.look_at(Vector3(8.0, 10.0, -8.0))
	SideKitDraw.fade(draw.built, camera, Vector3(8.0, 10.0, -2.0), true)
	var layer0 := (holders[0] as Node).get_child(0) as GeometryInstance3D
	check(bool(holders[0].get_meta("faded", false)) and layer0.material_override != Chamber.opaque_of(layer0),
		"a kit wall between the camera and the player is see-through")
	SideKitDraw.fade(draw.built, camera, Vector3(8.0, 10.0, -2.0), false)
	check(not bool(holders[0].get_meta("faded", false)) and layer0.material_override == Chamber.opaque_of(layer0), "and solid again with the switch off")
	check_inside_only(draw, made, camera)
	var before: Array = (draw.built[tile] as Node3D).get_children()
	var kit_holder: Node = before[0]
	made.closed[0] = 0
	draw.remask([tile])
	var hidden: bool = true
	for layer: Node in kit_holder.get_children():
		hidden = hidden and not (layer as Node3D).visible
	check((draw.built[tile] as Node3D).get_children() == before and hidden and bool(kit_holder.get_meta(SideKitDraw.MASKED_META, false)),
		"a hidden edge's kit modules are masked in place, not rebuilt")
	made.closed[0] = 1
	draw.remask([tile])
	check((kit_holder.get_child(0) as Node3D).visible and not bool(kit_holder.get_meta(SideKitDraw.MASKED_META, false)), "and shown again when it shows")
	draw.queue_free()
	camera.queue_free()

func check_inside_only(draw: SideDraw, made: SidePieces, camera: Camera3D) -> void:
	var tile: Vector4i = SideDraw.key_of(Vector2i.ZERO)
	made.inside_only = {"1:east|2:west": ["1"]}
	draw.follow_inside("9")
	draw.release(tile)
	draw.upload(tile)
	var holder := (draw.built[tile] as Node3D).get_child(0) as Node3D
	check(holder.has_meta("inside_only") and not holder.visible, "an inside-only kit wall built with the body outside its building is hidden")
	(draw.built[tile] as Node3D).position = Vector3.ZERO
	SideKitDraw.fade(draw.built, camera, Vector3(8.0, 10.0, -2.0), true)
	check(not bool(holder.get_meta("faded", false)), "a hidden inside-only wall never fades (nor fades a lid with it)")
	draw.follow_inside("1")
	check(holder.visible, "it shows with the body in the building's room")
	draw.follow_inside("2")
	check(not holder.visible, "and hides again in the room across, outside the building")
	draw.follow_inside("1")
	draw.release(tile)
	draw.upload(tile)
	check(((draw.built[tile] as Node3D).get_child(0) as Node3D).visible, "a tile built with the body inside shows it")
	var leaf := MeshInstance3D.new()
	leaf.set_meta(InsideOnly.META, PackedStringArray(["1"]))
	leaf.add_to_group(InsideOnly.LEAVES)
	draw.add_child(leaf)
	draw.follow_inside("1")
	check(leaf.visible, "a door leaf in an inside-only doorway hung with the body inside shows")
	draw.follow_inside("2")
	check(not leaf.visible, "it hides with the wall outside the building, where the model is the door")
	kept_answers(draw, leaf)
	leaf.free()
	made.inside_only = {}
	draw.follow_inside("")
	draw.release(tile)
	draw.upload(tile)
	check(((draw.built[tile] as Node3D).get_child(0) as Node3D).visible, "a kit wall not listed shows wherever the body is")

func kept_answers(draw: SideDraw, leaf: Node3D) -> void:
	var held: MapCatalogue = draw.catalogue
	draw.catalogue = MapCatalogue.new()
	draw.catalogue.layout = MapLayout.new(draw.catalogue)
	draw.follow_inside("2")
	check(leaf.has_meta(InsideOnly.ANSWER) and not leaf.visible, "a leaf keeps its answer while the body stands still")
	InsideOnly.tag(leaf, PackedStringArray(["2"]))
	draw.follow_inside("2")
	check(leaf.visible, "a leaf given other rooms is asked again though the body stood still")
	InsideOnly.blind(leaf, PackedStringArray(["2"]), false)
	draw.follow_inside("2")
	check(not leaf.visible, "so is one made blind to the room")
	InsideOnly.blind(leaf, PackedStringArray(), false)
	draw.follow_inside("2")
	check(leaf.visible, "and one that is blind no more")
	leaf.visible = false
	draw.follow_inside("2")
	check(leaf.visible, "a leaf something else hid is put right in the next frame")
	var late := MeshInstance3D.new()
	InsideOnly.tag(late, PackedStringArray(["1"]))
	draw.add_child(late)
	draw.follow_inside("2")
	check(not late.visible, "a leaf hung while the body stands still is asked too")
	draw.follow_inside("1")
	check(late.visible and not leaf.visible, "in another room every leaf is asked again")
	late.free()
	var place: InsideOnly.Place = draw.place_of("2")
	check(place != null and draw.place_of("2") == place, "standing still in an unchanged map is one place")
	draw.catalogue.room_table.revision += 1
	check(draw.place_of("2") != place, "the same room of a changed map is another")
	draw.catalogue = held

func check_kit_looks() -> void:
	var kits := SideKitDraw.new()
	var look_facts := {"path": "", "width": 4.0, "height": 2.4, "depth": 0.0, "mirror": false, "look": MaterialRule.TIMBER, "piece": "wall"}
	var shape: Mesh = kits.mesh_of("kit:look/timber/wall", look_facts)
	check(shape != null and shape.get_surface_count() > 0, "a wall look's piece is built with no file")
	var row: Array = ["afab98", 0.2, MaterialRule.TIMBER, [1.0, 1.0, 1.0]]
	var plain: ShaderMaterial = kits.material_of(shape, "kit:look/timber/wall", row, 2, look_facts)
	check(plain != null and plain == kits.material_of(shape, "kit:look/timber/wall", row, 2, look_facts)
		and plain != kits.material_of(shape, "kit:look/timber/wall", row, 0, look_facts), "its palette material is kept per shade")
	for look: String in MaterialRule.PIECE_LOOKS:
		for piece: String in ["wall", "wall_detail"]:
			var facts: Dictionary = look_facts.merged({"look": look, "piece": piece}, true)
			var name: String = "kit:look/%s/%s" % [look, piece]
			var straight: Mesh = SideKitDraw.new().mesh_of(name, facts)
			var turned: Mesh = SideKitDraw.new().mesh_of(name + ":m", facts.merged({"mirror": true}, true))
			if straight == null or turned == null:
				continue
			var look_row: Array = ["afab98", 0.2, look, [1.0, 1.0, 1.0]]
			check(WallPieces.is_model(turned) == WallPieces.is_model(straight) and WallPieces.is_piece(turned) == WallPieces.is_piece(straight)
				and same_material(SideKitDraw.new().material_of(turned, name + ":m", look_row, 2, facts),
					SideKitDraw.new().material_of(straight, name, look_row, 2, facts)),
				"the mirrored %s %s draws as its plain one" % [look, piece])
	for look: String in MaterialRule.PIECE_LOOKS:
		for piece: String in WallPieces.PIECES:
			var facts: Dictionary = look_facts.merged({"look": look, "piece": piece}, true)
			var name: String = "kit:look/%s/%s" % [look, piece]
			var straight: Mesh = SideKitDraw.new().mesh_of(name, facts)
			var turned: Mesh = SideKitDraw.new().mesh_of(name + ":m", facts.merged({"mirror": true}, true))
			if straight == null or turned == null:
				continue
			var plain_share: float = front_share(straight)
			check(plain_share > 0.9 and absf(front_share(turned) - plain_share) < 0.02,
				"the mirrored %s %s keeps its front faces (%.2f of its triangles, the plain piece %.2f)" % [look, piece, front_share(turned), plain_share])
	var bare := SurfaceTool.new()
	bare.begin(Mesh.PRIMITIVE_TRIANGLES)
	for corner: Vector3 in [Vector3(0, 0, 0), Vector3(0, 1, 0), Vector3(1, 0, 0)]:
		bare.set_normal(Vector3.BACK)
		bare.add_vertex(corner)
	var one: ArrayMesh = GpuReadback.commit(bare)
	check(front_share(one) == 1.0 and front_share(ModelMeshes.mirrored(one)) == 1.0, "a mesh with no index is wound again when mirrored")
	var base: Mesh = kits.mesh_of("kit:cavekit/template-wall", {"path": "res://assets/cavekit/template-wall.glb"})
	if base == null:
		return
	var own: Dictionary = {"path": "res://assets/cavekit/template-wall.glb", "own": [0.5, 0.5, 0.5]}
	var coloured: ShaderMaterial = kits.material_of(base, "kit:own/a", row, 2, own)
	var palette: ShaderMaterial = kits.material_of(base, "kit:own/b", row, 2, {"path": "x"})
	check(coloured != null and palette != null and coloured != palette, "a kit in its own colours is not drawn in the palette's")

func check_concealed_frames() -> void:
	var key: String = "1:north|2:south"
	var made := SidePieces.new()
	made.concealed_frames = {key: ["2"]}
	var rows := PackedByteArray()
	rows.resize(SideChunks.ROW_SIZE)
	rows.encode_u16(0, 0)
	rows.encode_u16(2, 1)
	rows.encode_u16(4, 0)
	rows.encode_u16(24, 20)
	rows.encode_u16(26, 140)
	var decoded: Dictionary = {"names": PackedStringArray(["post", "frame"]), "edges": PackedStringArray([key]),
		"game_edges": PackedInt32Array([0]), "drawn": PackedStringArray(["post"]), "across": PackedVector3Array([Vector3.RIGHT]),
		"rows": rows, "count": 1, "banks": [], "kits": [], "lines": []}
	var facts: Dictionary = {"post": {"shape": true, "foot": 0.0, "fit": Vector2.ONE, "own": false, "palette": false}}
	var posed: Dictionary = SideDraw.pose_chunk(decoded, made, facts, {})
	var tagged: String = ""
	for layer_key: String in posed["layers"]:
		tagged = str((posed["layers"][layer_key] as Dictionary).get("frame_edge", tagged))
	check(tagged == key, "a hidden way's frame piece is posed in its own layer tagged to its way (%s)" % tagged)
	var draw := SideDraw.new()
	draw.pieces = made
	var holder := Node3D.new()
	holder.set_meta(SideDraw.FRAME_EDGE_META, key)
	holder.set_meta(InsideOnly.STANDING, true)
	draw.add_child(holder)
	get_root().add_child(draw)
	var map := MapCatalogue.new()
	var records := WayRecords.new()
	records.side_rows = {key: {"key": key, "faces": {
		"a": {"room": "1", "dir": "north", "exit": true, "secret": true, "covered": true},
		"b": {"room": "2", "dir": "south", "exit": true, "secret": false, "covered": false}}}}
	map.set_meta(&"way_records", records)
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	draw.catalogue = map
	draw.follow_inside("2", "2")
	draw.style_frame_holder(holder)
	check(holder.visible, "unfound: the frame shows in the room that may see the way")
	draw.follow_inside("1", "1")
	check(not holder.visible, "unfound: the frame hides in the room the way is secret from")
	draw.follow_inside("3", "3")
	check(not holder.visible, "unfound: the frame hides in a third room")
	policy.secrets = {"1": {"north": true}}
	draw.style_frame_holder(holder)
	check(holder.visible and not holder.has_meta(InsideOnly.META), "found: the frame shows from every room")
	policy.configure(map, {}, false)
	draw.style_frame_holder(holder)
	check(holder.visible, "with Discovery off the frame shows from every room")
	made.concealed_frames = {}
	var tile := Node3D.new()
	var gate := Node3D.new()
	gate.set_meta(SideDraw.FRAME_EDGE_META, key)
	gate.set_meta(InsideOnly.STANDING, true)
	tile.add_child(gate)
	draw.add_child(tile)
	for known: bool in [false, true]:
		policy.configure(map, {}, true)
		if known:
			policy.secrets = {"1": {"north": true}}
		draw.style_frames(tile)
		for room: String in ["1", "2", "3"]:
			draw.follow_inside(room, room)
			check(gate.visible == known,
					"a ring's gate piece no room may see stands only when its way is known (known %s, room %s)" % [known, room])
	policy.configure(map, {}, false)
	draw.style_frames(tile)
	check(gate.visible, "with Discovery off a ring's gate piece stands")
	draw.free()

func front_share(mesh: Mesh) -> float:
	var front: int = 0
	var total: int = 0
	for surface: int in range(mesh.get_surface_count()):
		var arrays: Array = GpuReadback.arrays(mesh, surface)
		if arrays.is_empty() or not arrays[Mesh.ARRAY_NORMAL] is PackedVector3Array:
			continue
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] is PackedInt32Array else PackedInt32Array()
		var count: int = index.size() if not index.is_empty() else vertices.size()
		for i: int in range(0, count - 2, 3):
			var a: int = index[i] if not index.is_empty() else i
			var b: int = index[i + 1] if not index.is_empty() else i + 1
			var c: int = index[i + 2] if not index.is_empty() else i + 2
			var cross: Vector3 = (vertices[b] - vertices[a]).cross(vertices[c] - vertices[a])
			if cross.length_squared() < 1e-12:
				continue
			total += 1
			if cross.dot(normals[a] + normals[b] + normals[c]) < 0.0:
				front += 1
	return float(front) / float(total) if total > 0 else 0.0

func same_material(one: ShaderMaterial, other: ShaderMaterial) -> bool:
	if one == null or other == null or one.shader != other.shader:
		return false
	for uniform: Dictionary in one.shader.get_shader_uniform_list():
		if one.get_shader_parameter(uniform["name"]) != other.get_shader_parameter(uniform["name"]):
			return false
	return true

func check_room_tiles(draw: SideDraw, pieces: SidePieces) -> void:
	var keys: Array = draw.fill().posed.keys()
	var missed: int = 0
	var looked: int = 0
	for k: int in range(0, keys.size(), maxi(1, roundi(keys.size() / 200.0))):
		var key: Vector4i = keys[k]
		for edge: int in PackedInt32Array(draw.posed_of(key)["edges"]):
			if edge < 0:
				continue
			for room: String in [pieces.room_a[edge], pieces.room_b[edge]]:
				if room.is_empty():
					continue
				looked += 1
				if not pieces.tiles_of_room(room).has(key):
					missed += 1
	check(looked > 0 and missed == 0, "the table's room index holds every posed tile of an edge's rooms (%d of %d missed)" % [missed, looked])

func check_land_hidden(draw: SideDraw) -> void:
	var under: int = 0
	for key: Vector4i in draw.fill().posed:
		if key.x == 0 and key.y < under:
			under = key.y
	if under == 0:
		print("  (the file holds no world tile under the land: B8 not checked)")
		return
	draw.follow_frame(0, [0])
	draw.draw_near(SideDraw.centre_of(SideFillFixture.densest(draw)))
	var land: int = 0
	for key: Vector4i in draw.built:
		if key.y == 0:
			land += 1
	var kept: int = draw.built.size()
	var began: int = Time.get_ticks_usec()
	draw.follow_frame(0, [under])
	var out_ms: float = (Time.get_ticks_usec() - began) / 1000.0
	var seen: int = 0
	for key: Vector4i in draw.built:
		if key.y == 0 and draw.built[key].visible:
			seen += 1
	check(land > 0 and seen == 0, "the player under the land: no storey-0 tile of the land shows (%d built, %d seen)" % [land, seen])
	draw.follow_frame(0, [under, 0])
	var back: int = 0
	for key: Vector4i in draw.built:
		if key.y == 0 and draw.built[key].visible:
			back += 1
	check(back == land and draw.built.size() == kept, "back on the land: its tiles show again, none rebuilt (%d of %d)" % [back, land])
	print("  storey switch under the land: %.3f ms" % out_ms)
	draw.clear()

func check_frames(draw: SideDraw, pieces: SidePieces) -> void:
	var weight: Dictionary[int, int] = {}
	for key: Vector4i in draw.fill().posed:
		if key.x != 0:
			weight[key.x] = weight.get(key.x, 0) + 1
	if weight.is_empty():
		print("  (the file holds no frame tiles: frames not checked)")
		return
	var frame: int = weight.keys()[0]
	for f: int in weight:
		if weight[f] > weight[frame]:
			frame = f
	check(frame > 0 and frame < pieces.frames.size(), "a frame tile names a frame of the header (%d of %d)" % [frame, pieces.frames.size()])
	var storeys: Array[int] = []
	var keys: Array[Vector4i] = []
	for key: Vector4i in draw.fill().posed:
		if key.x == frame:
			keys.append(key)
			if not key.y in storeys:
				storeys.append(key.y)
	storeys.sort()
	var began: int = Time.get_ticks_usec()
	draw.follow_frame(frame, storeys.slice(0, 1))
	for key: Vector4i in keys:
		if key.y == storeys[0] and draw.has_pieces(key):
			draw.upload(key)
	var cold: float = (Time.get_ticks_usec() - began) / 1000.0
	var rows: int = 0
	var all_right: bool = true
	for key: Vector4i in draw.built:
		rows += 1
		all_right = all_right and key.x == frame and key.y == storeys[0] and draw.built[key].visible \
			and absf(draw.built[key].position.y - key.y * Grid.LEVEL_HEIGHT) < 0.001
	check(rows > 0 and all_right, "only the tiles of the frame and storey drawn are built, shown, and stand their storey up (%d)" % rows)
	if storeys.size() > 1:
		draw.follow_frame(frame, [storeys[1]])
		var hidden: bool = true
		for key: Vector4i in draw.built:
			hidden = hidden and not draw.built[key].visible
		check(hidden, "another storey drawn: the tiles of the first stay built, hidden")
		draw.follow_frame(frame, [storeys[0]])
	var instances: int = draw.instances
	var layers: int = draw.layers
	var built_keys: int = draw.built.size()
	var swing: int = Time.get_ticks_usec()
	draw.follow_frame(0, [0])
	var gone: bool = true
	for key: Vector4i in draw.built:
		gone = gone and not draw.built[key].visible
	draw.follow_frame(frame, [storeys[0]])
	var back: float = (Time.get_ticks_usec() - swing) / 1000.0
	var shown: bool = true
	for key: Vector4i in draw.built:
		shown = shown and draw.built[key].visible
	check(gone and shown and draw.built.size() == built_keys and draw.instances == instances and draw.layers == layers,
		"a frame switch keeps the tiles: hidden in the world, shown again, none rebuilt")
	print("  frame %s: %d tiles built cold in %.1f ms, out and back in %.3f ms" % [pieces.frames[frame], built_keys, cold, back])
	draw.follow_frame(0, [0])
	var window := MapWindow.new()
	draw.attach(window)
	window.cache.put(StringName(pieces.frames[frame]), 0, FrameState.new())
	window.cache.drop_all()
	draw.drop_unkept()
	check(draw.built.is_empty() and draw.instances == 0, "a frame left and let go by the cache frees its tiles")
	draw.attached = null
	window.free()

func check_near_lookup() -> void:
	var draw := SideDraw.new()
	draw.pieces = SidePieces.new()
	var anchor := Vector2i(-5, -2)
	var centre: Vector2 = SideDraw.centre_of(SideDraw.key_of(anchor))
	var some: Dictionary = {"layers": {"rock": {"parts": {}}}, "banks": [], "kits": [], "lines": {}, "edges": []}
	for x: int in range(-12, 4):
		for y: int in range(-8, 6):
			for frame: int in [0, 1]:
				for level: int in [-1, 0, 1]:
					draw.fill().posed[SideDraw.key_of(Vector2i(x, y), frame, level)] = some
	draw.fill().stage = SideFill.READY
	var ready := Node3D.new()
	draw.add_child(ready)
	draw.built[SideDraw.key_of(anchor)] = ready
	check(draw.waiting().is_empty(), "no nearby requests before the first centre")
	var spent := FrameBudget.new()
	spent.spent(&"other", FrameBudget.SLICE_CAP_USEC)
	for frame: int in [0, 1, -1]:
		draw.follow_frame(frame, [-1, 0])
		for detail: String in ["near", "normal", "far"]:
			draw.detail = detail
			for offset: float in [0.0, -0.5, 0.5]:
				draw.follow_ring(centre + Vector2.RIGHT * offset, spent)
				var expected: Array[Vector4i] = []
				for tile: Vector4i in draw.drawn_keys():
					if draw.within_reach(tile) and not draw.built.has(tile):
						expected.append(tile)
				var found: Array[Vector4i] = draw.waiting()
				expected.sort()
				found.sort()
				check(found == expected, "near lookup matches full enumeration across origins, reach boundaries, frames and storeys")
	draw.built.clear()
	draw.free()
