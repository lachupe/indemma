# tier: map
extends "res://tests/test_support.gd"


class StreamingDraw extends SideDraw:
	var delivered: Array[Vector4i] = []
	var expired: bool = false

	func took(posed: Dictionary, tile: Vector4i) -> void:
		delivered.append(tile)
		if expired:
			finish_tile(posed, tile, 0)
		else:
			super.took(posed, tile)

	func finish_requests() -> void:
		for pass_index: int in range(3):
			if _jobs.pending() == 0:
				break
			_jobs.drain()
			_jobs.poll(_jobs.pending())

var failed: bool = false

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

func run() -> void:
	check_near_lookup()
	check_families()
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
	for mesh_name: String in pieces.meshes:
		if SideKitDraw.is_kit(mesh_name):
			check_kit_mesh(mesh_name, pieces.kit_meshes.get(mesh_name, {}))
			continue
		check(SideDraw.KIND_OF.has(mesh_name), "the file's mesh %s has a stand-in in SideDraw.KIND_OF" % mesh_name)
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
	var source: String = FileAccess.get_file_as_string("res://src/runtime/world/side_draw.gd")
	var code: PackedStringArray = []
	for line: String in source.split("\n"):
		if not line.strip_edges().begins_with("##") and not line.strip_edges().begins_with("#"):
			code.append(line.get_slice(" # ", 0))
	var body: String = "\n".join(code)
	for word: String in ["MapRoomView", "room_id", ".draws(", "edge_index", "\"edge\"", "catalogue.rooms[", "RoomSides"]:
		check(not body.contains(word), "side_draw.gd names no room or edge (T4): " + word)
	var best := Vector2i.ZERO
	var most: int = -1
	for tile: Vector2i in pieces.tiles:
		if pieces.tiles[tile].y > most:
			most = pieces.tiles[tile].y
			best = tile
	var draw := SideDraw.new()
	draw.pieces = pieces
	var stone: Mesh = draw.mesh_of("block")
	check(stone != null and stone.get_surface_count() == 1, "the block mesh is made")
	if stone != null:
		var box: AABB = stone.get_aabb()
		check(absf(box.size.x - 1.0) < 0.2 and absf(box.size.z - SideDraw.BLOCK_DEPTH) < 0.2 and absf(box.size.y - 1.0) < 0.2 and absf(box.position.y) < 0.1, "the block stands on y 0, about 1 x 1 x BLOCK_DEPTH: " + str(box))
		var normals: PackedVector3Array = stone.surface_get_arrays(0)[Mesh.ARRAY_NORMAL]
		var sound: bool = not normals.is_empty()
		for n: Vector3 in normals:
			sound = sound and n.is_finite() and absf(n.length() - 1.0) < 0.01
		check(sound, "the block's normals are unit")
	draw.build_tile(SideDraw.key_of(best))
	var expected: int = 0
	var span: Vector2i = pieces.tiles[best]
	var closing: int = 0
	for at: int in range(span.x, span.x + span.y):
		var one: Dictionary = pieces.piece(best, at)
		if pieces.draws(str(one["edge"])):
			expected += 1
			closing += 1 if bool(one["closes"]) and (str(one["mesh"]) in SideDraw.SMALL or str(one["mesh"]) in SideDraw.LEAFY) else 0
	check(draw.built.has(SideDraw.key_of(best)), "the tile is built")
	check(draw.instances == expected, "every piece of a closed course is drawn once, none of an opening's (%d of %d)" % [draw.instances, expected])
	var node: Node3D = draw.built[SideDraw.key_of(best)]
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
		check(stand_ins.size() <= SideDraw.KIND_OF.size() + SideDraw.TREES.size() + SideDraw.SMALL.size() + SideDraw.LEAFY.size(), "a MultiMesh a mesh (%d stand-in layers)" % stand_ins.size())
	check_closing_unhidden(node, closing)
	var inside: bool = true
	for layer: Node in node.find_children("*", "MultiMeshInstance3D", true, false):
		var multi: MultiMesh = (layer as MultiMeshInstance3D).multimesh
		if NatureKit.is_tree(layer.name.trim_prefix("Side_")):
			check((layer as MultiMeshInstance3D).visibility_range_end == 0.0 and not multi.use_colors, "%s is a forest model with no visibility range (FIX.552: never cut by the camera's distance), no cone" % layer.name)
		if layer.name.trim_prefix("Side_") in SideDraw.SMALL:
			check((layer as MultiMeshInstance3D).visibility_range_end > 0.0, "%s has a visibility range" % layer.name)
		for k: int in range(multi.instance_count):
			var pose: Transform3D = multi.get_instance_transform(k)
			inside = inside and pose.origin.is_finite() and pose.origin.x >= -1.0 and pose.origin.x <= SidePieces.TILE + 1.0 \
				and pose.origin.z <= 1.0 and pose.origin.z >= -SidePieces.TILE - 1.0 and pose.basis.get_scale().is_finite() and pose.basis.get_scale().y > 0.0
	check(inside, "every pose is finite and stands in its tile")
	check_worker_pose(draw, SideDraw.key_of(best))
	draw.free()
	var pick: int = -1
	for at: int in range(span.x, span.x + span.y):
		var edge: int = pieces.data.decode_u32(at * SidePieces.RECORD + 17)
		if pieces.closed[edge] == 1 and not pieces.room_a[edge].is_empty():
			pick = edge
			break
	check(pick >= 0, "the densest tile has a closed edge between rooms")
	if pick >= 0:
		var map := MapCatalogue.new()
		for id: String in [pieces.room_a[pick], pieces.room_b[pick]]:
			if not id.is_empty():
				map.rooms[id] = {}
		DiscoveryPolicy.of(map).enabled = true
		var hidden := SideDraw.new()
		hidden.pieces = pieces
		hidden.catalogue = map
		hidden.build_tile(SideDraw.key_of(best))
		check(hidden.instances == 0 and hidden.built.has(SideDraw.key_of(best)), "no room discovered: the tile draws nothing (%d)" % hidden.instances)
		var other := Vector2i(best.x + 100000, best.y)
		hidden.build_tile(SideDraw.key_of(other))
		hidden.follow_discovery()
		check(hidden.built[SideDraw.key_of(best)].get_child_count() == 0, "no change in discovery: nothing is rebuilt")
		DiscoveryPolicy.of(map).visit(pieces.room_a[pick])
		hidden.follow_discovery()
		var wanted: int = 0
		for at: int in range(span.x, span.x + span.y):
			var edge: int = pieces.data.decode_u32(at * SidePieces.RECORD + 17)
			if pieces.closed[edge] == 1 and (pieces.room_a[edge] == pieces.room_a[pick] or pieces.room_b[edge] == pieces.room_a[pick]):
				wanted += 1
		check(hidden.instances == wanted and wanted > 0, "a room discovered: its sides' pieces draw (%d of %d)" % [hidden.instances, wanted])
		check(hidden.built.has(SideDraw.key_of(other)) and hidden.built[SideDraw.key_of(other)].get_child_count() == 0, "a tile it does not change is left alone")
		hidden.built[SideDraw.key_of(other)].free()
		hidden.built.erase(SideDraw.key_of(other))
		hidden.free()
	check_incremental_discovery()
	check_lips()
	check_kits()
	check_frames(pieces)
	check_land_hidden(pieces)
	check_room_tiles(pieces)
	check_kit_looks()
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


func check_worker_pose(draw: SideDraw, tile: Vector4i) -> void:
	var job: Dictionary = draw.tile_job(tile)
	var next: Dictionary = draw.tile_job(tile)
	check(is_same(job.facts, next.facts) and is_same(job.dial, next.dial) and is_same(job.looks, next.looks), "successive jobs reuse stable input snapshots")
	check(is_same(job.pieces, next.pieces) and not job.has("files") and job.facts.is_read_only(), "the model comes from the shared table's record: the job carries no model list of its own")
	var learned: String = SideDraw.FACT_TREE + "test-missing"
	draw.learn(PackedStringArray([learned]))
	check(not job.facts.has(learned) and draw.shared_facts().has(learned), "new facts leave the earlier worker input intact")
	var here: Dictionary = SideDraw.pose_tile(job)
	check((here["missing"] as PackedStringArray).is_empty(), "a built tile's job misses no mesh facts (%s)" % [here["missing"]])
	var there: Array = [{}]
	var task: int = WorkerThreadPool.add_task(func() -> void: there[0] = SideDraw.pose_tile(job))
	WorkerThreadPool.wait_for_task_completion(task)
	var theirs: Dictionary = there[0]
	var same: bool = theirs.has("layers") and (theirs["layers"] as Dictionary).keys() == (here["layers"] as Dictionary).keys()
	if same:
		for key: String in here["layers"]:
			var mine: Dictionary = here["layers"][key]["parts"]
			var other: Dictionary = theirs["layers"][key]["parts"]
			same = same and mine.keys() == other.keys()
			for part: Vector2i in mine:
				same = same and other.has(part) and mine[part][0] == other[part][0] and int(mine[part][1]) == int(other[part][1]) \
					and is_equal_approx(float(mine[part][2]), float(other[part][2]))
	same = same and theirs["bank"] == here["bank"] and theirs["kits"] == here["kits"]
	check(same and not (here["layers"] as Dictionary).is_empty(), "a worker poses the tile, its bank too, as the main thread does (%d layers)" % (here["layers"] as Dictionary).size())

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
		if shaded != null and shaded.shader == Palette.CANOPY_SHADER and not is_equal_approx(float(shaded.get_shader_parameter("in_the_way")), Palette.FADE_OPACITY):
			return true
	return false

func check_incremental_discovery() -> void:
	var header := {"schema": SidePieces.SCHEMA, "inside_only": {}, "meshes": ["rock"], "roles": ["core"], "edges": ["a:north", "b:north", "c:north"],
		"side_index": {"flags": [1, 1, 1], "role_flags": [1], "tile_edges": [[0, 1], [2]], "tile_ends": [[1, 2], [1]], "tile_banks": [[], []], "walls": [-1, -1, -1]},
		"count": 3, "tiles": [[0, 0, 0, 2], [1, 0, 2, 1]]}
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
		record.encode_u16(2, 12000 + k * 8000)
		record.encode_u16(4, 20000)
		record.encode_u16(10, 100)
		record.encode_u16(12, 100)
		record[14] = 80
		record[15] = 70
		record[16] = 60
		record.encode_u32(17, k)
		raw.append_array(record)
	var made := SidePieces.new()
	check(made.from_raw(raw), "the incremental discovery fixture reads: " + made.reason)
	var map := MapCatalogue.new()
	for id: String in ["a", "b", "c"]:
		map.rooms[id] = {}
	DiscoveryPolicy.of(map).enabled = true
	DiscoveryPolicy.of(map).seen = {"a": true}
	DiscoveryPolicy.of(map).sight_revision += 1
	var changed := SideDraw.new()
	changed.pieces = made
	changed.catalogue = map
	changed.follow_discovery()
	var first: Vector4i = SideDraw.key_of(Vector2i.ZERO)
	var other: Vector4i = SideDraw.key_of(Vector2i(1, 0))
	changed.build_tile(first)
	changed.build_tile(other)
	var first_before: Node3D = changed.built[first]
	var other_before: Node3D = changed.built[other]
	var records_before: PackedInt32Array = changed.built_records(first)
	DiscoveryPolicy.of(map).seen = {"b": true}
	DiscoveryPolicy.of(map).sight_revision += 1
	changed.follow_discovery()
	var records_after: PackedInt32Array = changed.built_records(first)
	check(records_before.size() == 1 and records_after.size() == 1 and records_before != records_after,
		"a sight step replaces the shown record even when the tile's shown count stays one (%s -> %s)" % [records_before, records_after])
	check(changed.built[first] != first_before and changed.built[other] == other_before,
		"only the tile touching a room whose sight state changed is rebuilt")
	var full := SideDraw.new()
	full.pieces = made
	full.catalogue = map
	full.follow_discovery()
	full.build_tile(first)
	full.build_tile(other)
	check(changed.built_records(first) == full.built_records(first) and changed.built_records(other) == full.built_records(other),
		"incremental sight has exactly the full recompute's shown records")
	full.free()

	DiscoveryPolicy.of(map).configure(map, {}, false)
	changed.follow_discovery()
	var first_off: Node3D = changed.built[first]
	var other_off: Node3D = changed.built[other]
	DiscoveryPolicy.of(map).seen["c"] = true
	DiscoveryPolicy.of(map).look(map, "a", true, func(_room: String, _direction: String) -> bool: return true)
	changed.follow_discovery()
	check(changed.built[first] == first_off and changed.built[other] == other_off,
		"a sight revision while Discovery mode is off rechecks no side tile")
	changed.free()
	var streaming := StreamingDraw.new()
	streaming.take_pieces(made)
	streaming.catalogue = map
	streaming.follow_discovery()
	streaming.async = true
	streaming.build_near(SideDraw.centre_of(first), 0)
	var initial: Dictionary = streaming.tile_job(first)
	var held: Dictionary = initial.facts.duplicate(true)
	streaming.take_pieces(null)
	streaming.take_pieces(made)
	streaming.follow_discovery()
	var refreshed: Dictionary = streaming.tile_job(first)
	check(not is_same(initial.facts, refreshed.facts) and initial.facts.is_read_only() and initial.facts == held and is_same(initial.pieces, refreshed.pieces),
		"model changes replace the snapshot without disturbing earlier jobs")
	var spent := FrameBudget.new()
	spent.spent(&"other", FrameBudget.SLICE_CAP_USEC)
	streaming.stream_near(SideDraw.centre_of(first), spent)
	check(streaming.stream_stats().side_wait_ms >= 0 and streaming.stream_stats().side_jobs == 0,
		"a denied turn starts the wait without starting work")
	streaming.ask_tile(first)
	streaming.finish_requests()
	check(streaming.built.has(first) and streaming.delivered.count(first) <= 2,
		"a cold tile learns all selected meshes on the first pass (%d deliveries)" % streaming.delivered.count(first))
	streaming.free_tile(first)
	streaming.delivered.clear()
	streaming.ask_tile(first)
	streaming.finish_requests()
	check(streaming.built.has(first) and streaming.delivered.count(first) == 1, "a warm tile needs one worker pass")
	streaming.delivered.clear()
	var original: Node3D = streaming.built[first]
	streaming.ask_tile(other)
	streaming.rebuild_tiles([first])
	streaming.rebuild_tiles([first])
	streaming.finish_requests()
	check(streaming.built.has(other) and streaming.delivered.has(other),
		"a model arriving on one tile preserves another wall in flight")
	check(streaming.built.has(first) and streaming.built[first] != original and not streaming.building(),
		"the current replacement attaches and both tiles finish")
	streaming.stream_near(SideDraw.centre_of(first), FrameBudget.new())
	var complete: Dictionary = streaming.stream_stats()
	check(complete.side_wait_ms == -1 and complete.side_last_ms >= 0 and complete.side_mesh_waits > 0,
		"the trace distinguishes completed work from an active wait")
	var idle := FrameBudget.new()
	streaming.stream_near(SideDraw.centre_of(first), idle)
	check(not idle.report().has(&"side_draw.near"), "a settled view skips the nearby tile scan")
	streaming.stream_near(SideDraw.centre_of(other), spent)
	check(streaming.stream_stats().side_wait_ms >= 0, "movement wakes an idle queue with no allowance")
	streaming.stream_near(SideDraw.centre_of(first), spent)
	check(streaming.stream_stats().side_wait_ms == -1, "returning before work starts drops the obsolete wait")
	streaming.delivered.clear()
	streaming.free_tile(other)
	streaming.stream_near(SideDraw.centre_of(first), spent)
	check(streaming.stream_stats().side_wait_ms >= 0, "a released tile wakes the nearby queue")
	streaming.ask_tile(other)
	streaming.rebuild_tiles([other])
	streaming.finish_requests()
	check(not streaming.built.has(other) and streaming.delivered.is_empty(), "invalidating an unfinished tile rejects its old result")
	streaming.ask_tile(other)
	streaming.clear()
	streaming.finish_requests()
	check(streaming.built.is_empty() and streaming.delivered.is_empty(), "clearing all tiles still rejects every outstanding result")
	streaming.free()


func check_lips() -> void:
	check(SidePieces.rooms_of("lip:ridge:253.-72/4411#2") == PackedStringArray(["4411", ""]), "a lip's room is the one after the slash")
	check(SidePieces.rooms_of("steps:9:north|7:south") == PackedStringArray(["9", "7"]), "a way's steps show with the way's two rooms")
	check(SidePieces.pseudo("rest:south/8037#0") and SidePieces.rooms_of("rest:south/8037#0") == PackedStringArray(["8037", ""]),
		"a room's own wall past its ways (FIX.417) is a pseudo side shown with its room")
	check(SidePieces.pseudo("steps:9:north|7:south") and SidePieces.pseudo("lip:r/1#0") and not SidePieces.pseudo("9:north|7:south"),
		"the pseudo sides are kept out of the edge table's exclusion")
	check(SidePieces.rooms_of("9:north|7:south") == PackedStringArray(["9", "7"]) and SidePieces.rooms_of("9:north") == PackedStringArray(["9", ""]), "a plain key and one without a bar read")
	var header := {"schema": SidePieces.SCHEMA, "meshes": ["tree", "rock"], "roles": ["core", "hero"], "edges": ["lip:ridge:1.2/4411#0", "lonely", "5:north|6:south", "7:north|8:south", "9:north|10:south"],
		"side_index": {"flags": [1, 1, 1, 0, 1], "role_flags": [1, 1], "tile_edges": [[0, 1, 2]], "walls": [-1, -1, -1, -1, -1]},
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
		record[0] = 0 if k == 0 else 1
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
	map.rooms["4411"] = {}
	DiscoveryPolicy.of(map).enabled = true
	check(not made.lit(0, map), "a lip does not show while its room is not drawn")
	made.forget_lit()
	DiscoveryPolicy.of(map).visit("4411")
	check(made.lit(0, map) and not made.lit(2, map), "a lip shows when its room is drawn")
	var draw := SideDraw.new()
	draw.pieces = made
	draw.build_tile(SideDraw.key_of(Vector2i.ZERO))
	check(draw.instances == 3 and draw.layers == 2, "tree and rock pieces draw (%d in %d layers)" % [draw.instances, draw.layers])
	draw.free()
	var trees_key: String = "%s/%s" % [GraphicsSettings.SECTION, GraphicsSettings.TREES_KEY]
	ProjectSettings.set_setting(trees_key, "2k")
	var kit := SideDraw.new()
	kit.pieces = made
	kit.follow_trees()
	kit.build_tile(SideDraw.key_of(Vector2i.ZERO))
	var meshed: bool = kit.layers == 2
	for layer: Node in (kit.built[SideDraw.key_of(Vector2i.ZERO)] as Node3D).find_children("*", "MultiMeshInstance3D", true, false):
		meshed = meshed and (layer as MultiMeshInstance3D).multimesh.mesh != null
	check(not NatureKit.trial_looks().is_empty() and meshed, "with the kit's trees every layer has a mesh (%d layers)" % kit.layers)
	kit.free()
	ProjectSettings.set_setting(trees_key, null)
	check(SideDraw.lifted_colour(Color8(30, 50, 20)).v >= SideDraw.UNDERGROWTH_VALUE - 0.001 and SideDraw.lifted_colour(Color(0.9, 0.9, 0.9)).v > 0.89 \
		and SideDraw.lifted_colour(Color8(0x4a, 0x5a, 0x2c)).s <= SideDraw.UNDERGROWTH_SATURATION + 0.001, "dark undergrowth is lifted, light is not, no lifted green is lime")


func check_kit_mesh(mesh_name: String, facts: Dictionary) -> void:
	check(not facts.is_empty() and (facts.has("look") or ResourceLoader.exists(str(facts.get("path", "")))),
		"the kit mesh %s is in the kits table with its file (or the wall look it is built of)" % mesh_name)
	var kits := SideKitDraw.new()
	var shape: Mesh = kits.mesh_of(mesh_name, facts)
	check(shape != null and shape.get_surface_count() > 0, "the kit mesh %s loads" % mesh_name)
	if shape == null:
		return
	var box: AABB = shape.get_aabb()
	var near: float = 0.05 if facts.has("look") else 0.02
	check(absf(box.size.x - float(facts.get("width", 0.0))) < near and absf(box.size.y - float(facts.get("height", 0.0))) < near,
		"%s is as wide and tall as the bake laid it (%s, table %s x %s)" % [mesh_name, box.size, facts.get("width"), facts.get("height")])
	if bool(facts.get("mirror", false)):
		var plain: Mesh = kits.mesh_of(mesh_name.trim_suffix(":m"), facts.merged({"mirror": false}, true))
		check(plain != shape and absf(box.position.x + plain.get_aabb().end.x) < 0.01, "%s is the module turned end to end" % mesh_name)

func check_banked_ranges() -> void:
	var made := SidePieces.new()
	made.meshes = PackedStringArray(["rock", BankMesh.MESH])
	made.edges = PackedStringArray(["1:north", "2:north"])
	made.closed = PackedByteArray([1, 1])
	made.count = 6
	made.data.resize(6 * SidePieces.RECORD)
	for i: int in 6:
		made.data[i * SidePieces.RECORD] = int(i == 3 or i == 5)
		made.data.encode_u32(i * SidePieces.RECORD + 17, int(i >= 4))
	var span := Vector2i(2, 4)
	made.tiles[Vector2i(-1, 0)] = span
	var draw := SideDraw.new()
	draw.pieces = made
	var key := SideDraw.key_of(Vector2i(-1, 0))
	var other := SideDraw.key_of(Vector2i.ZERO)
	var shown: PackedInt32Array = draw.shown_records(key)
	var banks: Array = draw.bank_records(other)
	check(not made.read_runs(span, [0, 1], [2, 3], [1, 3]), "incomplete runs fail validation")
	check(not made.read_runs(span, [0, 1], [2, 4], [1, 4]), "a bank outside its tile fails validation")
	check(made.read_runs(span, [0, 1], [2, 4], [1, 3]), "the index is relative to each tile")
	check(shown.size() == 4 and banks.size() == 2 and draw.shown_records(key) == shown and draw.bank_records(other) == banks, "indexed visibility and neighbouring banks match the original pack")
	made.closed[0] = 0
	check(draw.shown_records(key) == PackedInt32Array([4, 5]) and draw.bank_records(other) == [banks[1]], "live exclusions remove a whole run and its bank")
	draw.free()

func kit_pose(record: PackedByteArray, facts: Dictionary) -> Transform3D:
	var along: float = record.decode_u16(10) / 100.0 / float(facts["width"])
	var depth: float = float(facts["depth"])
	var basis := Basis(Vector3.UP, record.decode_u16(8) / 65535.0 * TAU) * Basis.from_scale(Vector3(along,
		record.decode_u16(12) / 100.0 / float(facts["height"]), depth if depth > 0.0 else along))
	return Transform3D(basis, Vector3(record.decode_u16(2) / 65535.0 * SidePieces.TILE, record.decode_s16(6) / 100.0,
		-record.decode_u16(4) / 65535.0 * SidePieces.TILE))

func kit_column(poses: Array[Transform3D], groups: Array) -> PackedByteArray:
	var block := PackedByteArray()
	for group: Array in groups:
		block.append_array(PackedInt32Array([group.size()] + group).to_byte_array())
		for at: int in group:
			var pose: Transform3D = poses[at]
			block.append_array(PackedFloat32Array([pose.basis.x.x, pose.basis.y.x, pose.basis.z.x, pose.origin.x,
				pose.basis.x.y, pose.basis.y.y, pose.basis.z.y, pose.origin.y, pose.basis.x.z, pose.basis.y.z, pose.basis.z.z, pose.origin.z]).to_byte_array())
	return PackedInt32Array([0x3142544b, 1, block.size()]).to_byte_array() + block

func drawn_poses(prepared: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for edge: String in prepared["groups"]:
		for group: String in prepared["groups"][edge]:
			var row: Array = prepared["groups"][edge][group]
			var rows: PackedFloat32Array = row[4]
			check(rows.size() == (row[3] as Array).size() * 12, "a batch's buffer holds one pose per drawn piece")
			out[row[0]] = row[3]
	return out

func same_poses(got: Array, want: Array) -> bool:
	if got.size() != want.size():
		return false
	for k: int in got.size():
		if not (got[k] as Transform3D).is_equal_approx(want[k]):
			return false
	return true

func check_kit_batches(raw: PackedByteArray, poses: Array[Transform3D], meshes: Array) -> void:
	var column: PackedByteArray = kit_column(poses, [[0], [1], [2]])
	var broken := SidePieces.new()
	check(not broken.from_raw(raw + column.slice(0, -4)), "a truncated kit batch column fails the reader")
	var made := SidePieces.new()
	check(made.from_raw(raw + column), "a kit batch column reads after the records: " + made.reason)
	var span := Vector2i(0, 3)
	var all: Dictionary = drawn_poses(SideKitDraw.prepare(made, PackedInt32Array([0, 1, 2]), span))
	check(all.size() == 3 and same_poses(all[meshes[0]], [poses[0]]) and same_poses(all[meshes[1]], [poses[1]]) and same_poses(all[meshes[2]], [poses[2]]),
		"turned and scaled kit pieces draw with the baked Basis(UP, yaw) poses")
	var part: Dictionary = drawn_poses(SideKitDraw.prepare(made, PackedInt32Array([1, 2]), span))
	check(part.size() == 2 and not part.has(meshes[0]), "a hidden piece's batch stays out")
	var shared := SidePieces.new()
	shared.from_raw(raw + kit_column(poses, [[0, 1], [2]]))
	var one: Dictionary = drawn_poses(SideKitDraw.prepare(shared, PackedInt32Array([1, 2]), span))
	check(one.size() == 2 and same_poses(one[meshes[1]], [poses[1]]), "a partly hidden batch draws only its shown pieces' poses")
	var lines: Dictionary = SideKitDraw.prepare(made, PackedInt32Array([1, 2]), span)["lines"]
	check(lines.has("1:east|2:west") and int(lines["1:east|2:west"][1]) == 1, "fade planes count only the shown wall pieces")

func check_kits() -> void:
	check_banked_ranges()
	var kits := {"meshes": {
		"kit:cavekit/template-wall": {"path": "res://assets/cavekit/template-wall.glb", "width": 4.0, "height": 4.05, "depth": 0.5, "mirror": false},
		"kit:cavekit/template-wall:m": {"path": "res://assets/cavekit/template-wall.glb", "width": 4.0, "height": 4.05, "depth": 0.5, "mirror": true},
		"kit:cavekit/template-detail": {"path": "res://assets/cavekit/template-detail.glb", "width": 2.64, "height": 4.35, "depth": 0.0, "mirror": false}},
		"looks": [["afab98", 0.2]]}
	var header := {"schema": SidePieces.SCHEMA, "inside_only": {}, "meshes": ["rock", "kit:cavekit/template-wall", "kit:cavekit/template-wall:m", "kit:cavekit/template-detail"],
		"side_index": {"flags": [5], "role_flags": [1, 5, 5], "tile_edges": [[0]], "tile_ends": [[3]], "tile_banks": [[]], "walls": [0], "layouts": [[0, [[0, 1000, 420]]]],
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
		record[0] = k + 1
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
	check_kit_batches(raw, poses, (header["meshes"] as Array).slice(1))
	var made := SidePieces.new()
	check(made.from_raw(raw + kit_column(poses, [[0], [1], [2]])), "a kit file reads: " + made.reason)
	var waiting := StreamingDraw.new()
	waiting.take_pieces(made)
	waiting.async = true
	var tile := SideDraw.key_of(Vector2i.ZERO)
	waiting.build_near(SideDraw.centre_of(tile), 0)
	var job: Dictionary = waiting.tile_job(tile)
	var result: Array = [{}]
	var task: int = WorkerThreadPool.add_task(func() -> void: result[0] = SideDraw.pose_tile(job))
	WorkerThreadPool.wait_for_task_completion(task)
	var on_main: Dictionary = SideDraw.pose_tile(job)
	check(result[0]["kits"] == on_main["kits"] and on_main["kits"]["models"].size() == 3, "workers prepare the same kit groups, transforms and fade lines")
	waiting.expired = true
	waiting.ask_tile(tile)
	waiting.finish_requests()
	check(waiting.built.is_empty() and waiting.stream_stats().side_jobs == 1, "an expired turn holds the ready tile without attaching it")
	waiting.rebuild_tiles([tile])
	waiting.poll_tiles(-1)
	check(waiting.built.is_empty() and waiting.stream_stats().side_jobs == 0, "an edit discards the obsolete delivery")
	waiting.ask_tile(tile)
	waiting.finish_requests()
	waiting.poll_tiles(-1)
	check(waiting.built.has(tile) and waiting.delivered.size() == 2, "the current delivery resumes without a third worker run")
	waiting.free()
	var wall: Array = made.wall_layout("1:east|2:west")
	check(is_equal_approx(made.wall_top(wall, 10.0), 4.2) and made.wall_top(wall, 9.0) == 0.0, "wall height follows the live floor")
	var view := MapRoomView.new()
	view.wall_kit = "timber"
	view.bake_sides.append({"drawn": true, "stretches": made.wall_spans(wall)})
	var spans: Array[Dictionary] = PropWallArt.baked_stretches(view, 0)
	check(spans.size() == 1 and spans[0]["from"] == -8.0 and spans[0]["kit"] == "timber" and not made.wall_spans(wall)[0].has("kit"),
		"mounts use the exported spans without changing the shared wall")
	view.free()
	check(made.kit_meshes.size() == 3 and made.kit_looks.size() == 1 and made.kit_edges[0] == 1 and made.draws("1:east|2:west"),
		"its kits table reads and the edge is a kit's, drawn by the bake")
	var draw := SideDraw.new()
	draw.pieces = made
	draw.build_tile(SideDraw.key_of(Vector2i.ZERO))
	var holders: Array = (draw.built[SideDraw.key_of(Vector2i.ZERO)] as Node3D).get_children()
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
	draw.queue_free()
	camera.queue_free()

func check_inside_only(draw: SideDraw, made: SidePieces, camera: Camera3D) -> void:
	var tile: Vector4i = SideDraw.key_of(Vector2i.ZERO)
	made.inside_only = {"1:east|2:west": ["1"]}
	draw.follow_inside("9")
	draw.rebuild_tiles([tile])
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
	draw.rebuild_tiles([tile])
	check(((draw.built[tile] as Node3D).get_child(0) as Node3D).visible, "a tile built with the body inside shows it")
	var leaf := MeshInstance3D.new()
	leaf.set_meta(InsideOnly.META, PackedStringArray(["1"]))
	leaf.add_to_group(InsideOnly.LEAVES)
	draw.add_child(leaf)
	draw.follow_inside("1")
	check(leaf.visible, "a door leaf in an inside-only doorway hung with the body inside shows")
	draw.follow_inside("2")
	check(not leaf.visible, "it hides with the wall outside the building, where the model is the door")
	leaf.free()
	made.inside_only = {}
	draw.follow_inside("")
	draw.rebuild_tiles([tile])
	check(((draw.built[tile] as Node3D).get_child(0) as Node3D).visible, "a kit wall not listed shows wherever the body is")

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
	check(front_share(one) == 1.0 and front_share(SideKitDraw.mirrored(one)) == 1.0, "a mesh with no index is wound again when mirrored")
	var base: Mesh = kits.mesh_of("kit:cavekit/template-wall", {"path": "res://assets/cavekit/template-wall.glb"})
	if base == null:
		return
	var own: Dictionary = {"path": "res://assets/cavekit/template-wall.glb", "own": [0.5, 0.5, 0.5]}
	var coloured: ShaderMaterial = kits.material_of(base, "kit:own/a", row, 2, own)
	var palette: ShaderMaterial = kits.material_of(base, "kit:own/b", row, 2, {"path": "x"})
	check(coloured != null and palette != null and coloured != palette, "a kit in its own colours is not drawn in the palette's")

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

func check_room_tiles(pieces: SidePieces) -> void:
	var keys: Array[Vector4i] = []
	for tile: Vector2i in pieces.tiles:
		keys.append(SideDraw.key_of(tile))
	keys.append_array(pieces.frame_tiles.keys())
	var missed: int = 0
	var looked: int = 0
	for k: int in range(0, keys.size(), maxi(1, roundi(keys.size() / 200.0))):
		var key: Vector4i = keys[k]
		var span: Vector2i = SideDraw.span_in(pieces, key)
		for at: int in range(span.x, span.x + span.y):
			var edge: int = pieces.data.decode_u32(at * SidePieces.RECORD + 17)
			for room: String in [pieces.room_a[edge], pieces.room_b[edge]]:
				if room.is_empty():
					continue
				looked += 1
				if not pieces.tiles_of_room(room).has(key):
					missed += 1
	check(looked > 0 and missed == 0, "the table's room index holds the tile of every record's rooms (%d of %d missed)" % [missed, looked])

func check_land_hidden(pieces: SidePieces) -> void:
	var under: int = 0
	for key: Vector4i in pieces.frame_tiles:
		if key.x == 0 and key.y < under:
			under = key.y
	if under == 0:
		print("  (the file holds no world tile under the land: B8 not checked)")
		return
	var draw := SideDraw.new()
	draw.pieces = pieces
	draw.follow_origin(Vector3i.ZERO)
	draw.follow_frame(0, [0])
	draw.build_near(SideDraw.centre_of(SideDraw.key_of(pieces.tiles.keys()[0])), 40)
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
	draw.free()

func check_frames(pieces: SidePieces) -> void:
	if pieces.frame_tiles.is_empty():
		print("  (the file holds no frame tiles: frames not checked)")
		return
	var weight: Dictionary[int, int] = {}
	for key: Vector4i in pieces.frame_tiles:
		weight[key.x] = weight.get(key.x, 0) + pieces.frame_tiles[key].y
	var frame: int = weight.keys()[0]
	for f: int in weight:
		if weight[f] > weight[frame]:
			frame = f
	check(frame > 0 and frame < pieces.frames.size(), "a frame tile names a frame of the header (%d of %d)" % [frame, pieces.frames.size()])
	var storeys: Array[int] = []
	var keys: Array[Vector4i] = []
	for key: Vector4i in pieces.frame_tiles:
		if key.x == frame:
			keys.append(key)
			if not key.y in storeys:
				storeys.append(key.y)
	storeys.sort()
	var draw := SideDraw.new()
	draw.pieces = pieces
	draw.follow_origin(Vector3i.ZERO)
	var began: int = Time.get_ticks_usec()
	draw.follow_frame(frame, storeys.slice(0, 1))
	draw.build_near(Vector2.ZERO, 0)
	for key: Vector4i in keys:
		if key.y == storeys[0]:
			draw.build_tile(key)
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
	print("  frame %s: %d pieces, %d tiles built cold in %.1f ms, out and back in %.3f ms" % [pieces.frames[frame], weight[frame], built_keys, cold, back])
	draw.on_released(StringName(pieces.frames[frame]), 0)
	check(draw.built.is_empty() and draw.instances == 0, "the frame cache releasing the frame frees its tiles")
	draw.free()

func check_near_lookup() -> void:
	var draw := SideDraw.new()
	draw.pieces = SidePieces.new()
	var anchor := Vector2i(-5, -2)
	var centre: Vector2 = SideDraw.centre_of(SideDraw.key_of(anchor))
	for x: int in range(-12, 4):
		for y: int in range(-8, 6):
			var cell := Vector2i(x, y)
			draw.pieces.tiles[cell] = Vector2i(0, 1)
			for frame: int in [0, 1]:
				for level: int in [-1, 0, 1]:
					if frame != 0 or level != 0:
						draw.pieces.frame_tiles[SideDraw.key_of(cell, frame, level)] = Vector2i(0, 1)
	var ready := Node3D.new()
	draw.add_child(ready)
	draw.built[SideDraw.key_of(anchor)] = ready
	check(draw.waiting().is_empty(), "no nearby requests before the first centre")
	for frame: int in [0, 1, -1]:
		draw.follow_frame(frame, [-1, 0])
		for detail: String in ["near", "normal", "far"]:
			draw.detail = detail
			for offset: float in [0.0, -0.5, 0.5]:
				draw.build_near(centre + Vector2.RIGHT * offset, 0)
				var expected: Array[Vector4i] = []
				for tile: Vector4i in draw.drawn_keys():
					if draw.within_reach(tile) and not draw.built.has(tile):
						expected.append(tile)
				var found: Array[Vector4i] = draw.waiting()
				expected.sort()
				found.sort()
				check(found == expected, "near lookup matches full enumeration across origins, reach boundaries, frames and storeys")
	draw.free()
