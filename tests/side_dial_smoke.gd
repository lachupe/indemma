# tier: map
extends "res://tests/test_support.gd"

const SideFillFixture = preload("res://tests/side_fill_fixture.gd")
const POLLS_MOST: int = 10000

class HeldReader:
	extends KitLoad.Reader

	var done: bool = false
	var fail: String = ""

	func ask(_resolved: String) -> bool:
		return true

	func status(resolved: String) -> ResourceLoader.ThreadLoadStatus:
		if done and not fail.is_empty() and resolved.get_file().get_basename() == fail:
			return ResourceLoader.THREAD_LOAD_FAILED
		return ResourceLoader.THREAD_LOAD_LOADED if done else ResourceLoader.THREAD_LOAD_IN_PROGRESS

	func take(resolved: String) -> Resource:
		return ResourceLoader.load(resolved)

class LateWave:
	extends SideFill

	func begin_piece(draw: SideDraw, kind: String) -> void:
		var rows := PackedByteArray()
		rows.resize(SideChunks.ROW_SIZE)
		rows.encode_u16(2, 1)
		rows.encode_u16(24, 20)
		rows.encode_u16(26, 140)
		_games.append(Vector4i.ZERO)
		_wave.append(0)
		_made.resize(1)
		_decoded.append({"names": PackedStringArray([kind, "core"]), "edges": PackedStringArray(["a"]), "game_edges": PackedInt32Array([0]),
			"drawn": PackedStringArray([kind]), "needs": PackedStringArray([kind]), "across": PackedVector3Array([Vector3.RIGHT]),
			"rows": rows, "count": 1, "banks": [], "kits": [], "lines": []})
		stage = NAMING
		step(draw, true)
		learn_some(draw, 0)

class StaleDraw:
	extends SideDraw

	var stale: bool = false

	func facts_stale(posed: Dictionary) -> bool:
		return stale or super.facts_stale(posed)

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func box_points() -> Array[float]:
	return [0.0, 0.25, 0.5, 0.75, 1.0]

func drawn_y(dial: Dictionary, t: float, pose: Transform3D, custom: Color, y: float) -> float:
	return pose.origin.y + pose.basis.y.length() * DistanceDial.lowered_at(dial, t, custom, y)

func run() -> void:
	late_model_facts()
	await late_tile()
	NatureMeshes.forget_made()   # the late tile's failed model leaves its stand-in in the shared meshes
	again_cap()
	var dial: Dictionary = DistanceDial.numbers()
	var far: float = DistanceDial.size_far(dial, DistanceDial.LINE)
	check(far > 0.0 and far <= 1.0, "a LINE piece gets lower, never cut and never taller (size_far %.2f)" % far)
	var land: float = 2.0
	var base := Transform3D(Basis(Vector3.UP, 0.3) * Basis.from_scale(Vector3(0.7, 0.6, 0.56)), Vector3(4.0, land - 0.1, -3.0))
	var course := Transform3D(Basis(Vector3.UP, 0.35) * Basis.from_scale(Vector3(0.5, 0.5, 0.4)), Vector3(4.1, land - 0.1 + 0.58, -3.0))
	var base_custom: Color = SideDial.custom_of(dial, "field_wall", "core", base, land)
	var course_custom: Color = SideDial.custom_of(dial, "field_wall", "core", course, land)
	check(base_custom.g == DistanceDial.LINE and course_custom.g == DistanceDial.LINE and DistanceDial.upright(base_custom),
		"a field wall's stones are on the dial as LINE")
	for t: float in [0.0, 0.2, 0.5, 0.8, 1.0]:
		check(DistanceDial.spread_at(dial, t, base_custom) == 1.0, "a LINE piece keeps its length and depth at t %.1f" % t)
		for y: float in box_points():
			var was: float = drawn_y(dial, 0.0, base, Color(), y)
			var now: float = drawn_y(dial, t, base, base_custom, y)
			if t == 0.0:
				check(is_equal_approx(now, was), "at t 0 a LINE piece is as it was (y %.2f)" % y)
			check(now <= was + 0.00001, "no point of a LINE piece goes up (t %.1f, y %.2f)" % [t, y])
			if was <= land:
				check(is_equal_approx(now, was), "what is under the land stays: the foot does not move (t %.1f, y %.2f)" % [t, y])
		var top: float = drawn_y(dial, t, base, base_custom, 1.0)
		check(top > land, "a LINE piece keeps some of its height over the land at t %.1f (never cut)" % t)
		var wanted: float = land + (base.origin.y + base.basis.y.length() - land) * DistanceDial.size_at(dial, t, base_custom)
		check(absf(top - wanted) < 0.0001, "its height over the land is size_at() of what it was at t %.1f" % t)
		check(absf(drawn_y(dial, t, course, course_custom, 0.0) - drawn_y(dial, t, base, base_custom, 1.0) - (course.origin.y - base.origin.y
			- base.basis.y.length()) * DistanceDial.size_at(dial, t, base_custom)) < 0.0001, "a course stone still rests on its base stone at t %.1f" % t)
	check(absf(drawn_y(dial, 1.0, base, base_custom, 1.0) - land - far * (base.origin.y + base.basis.y.length() - land)) < 0.0001,
		"at t 1 a LINE piece stands size_far as high over the land")
	for yaw: float in [0.0, 0.7, 2.1, 4.0]:
		for along: Vector3 in [Vector3.RIGHT, Vector3(1.0, 0.0, 1.0).normalized()]:
			var across := Vector3(-along.z, 0.0, along.x)
			var hedge := Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(1.8, 1.5, 1.8)), Vector3(1.0, land - 0.1, 2.0))
			var custom: Color = SideDial.custom_of(dial, "thicket", "core", hedge, land, across)
			check(custom.g == DistanceDial.LINE_THIN and DistanceDial.upright(custom), "a hedge piece is LINE_THIN")
			for t: float in [0.0, 0.5, 1.0]:
				for corner: Vector2 in [Vector2(0.5, 0.0), Vector2(0.0, 0.5), Vector2(0.35, -0.35)]:
					var was: Vector3 = hedge.basis * Vector3(corner.x, 0.0, corner.y)
					var moved: Vector2 = DistanceDial.thinned_at(dial, t, custom, corner)
					var now: Vector3 = hedge.basis * Vector3(moved.x, 0.0, moved.y)
					check(absf(now.dot(along) - was.dot(along)) < 0.0001, "a hedge keeps its length along its side (t %.1f)" % t)
					var wanted: float = was.dot(across) * DistanceDial.size_at(dial, t, custom)
					check(absf(now.dot(across) - wanted) < 0.0001, "a hedge thins across its side by its size (t %.1f)" % t)
	check(SideDial.custom_of(dial, "thicket", "core", base, land).g == DistanceDial.LINE, "a hedge piece whose side is not known only gets lower")
	check(SideDial.class_of("field_wall", "core") == DistanceDial.LINE and SideDial.class_of("fence", "core") == DistanceDial.LINE,
		"what is built only gets lower")
	var last: float = INF
	for away: float in [0.0, 0.5, 1.0, 2.0, 3.0, SideDial.GATE_REACH, SideDial.GATE_REACH * 2.0, INF]:
		var custom: Color = SideDial.custom_of(dial, "field_wall", "enclosure", base, land, Vector3.ZERO, away)
		var top: float = drawn_y(dial, 1.0, base, custom, 1.0)
		if away == 0.0:
			check(is_equal_approx(top, drawn_y(dial, 0.0, base, Color(), 1.0)), "a wall at its gate meets the gate at full height at t 1")
		check(top <= last + 0.00001, "a wall is never lower nearer its gate (%.1f)" % away)
		last = top
	check(is_equal_approx(SideDial.custom_of(dial, "field_wall", "core", base, land, Vector3.ZERO, SideDial.GATE_REACH).b, far),
		"from GATE_REACH on a wall is on the dial as any other")
	for role: String in ["frame", "lintel", "ford", "mouth", "kit_wall", "kit_door"]:
		check(SideDial.custom_of(dial, "field_wall", role, base, land).g == DistanceDial.OFF, "an opening's or a kit's part (%s) is off the dial" % role)
	for mesh_name: String in ["wall", "post", "mound", "tree", "lip_crag", "lintel", "crown", "limb", "kit:cavekit/template-wall"]:
		check(SideDial.custom_of(dial, mesh_name, "core", base, land).g == DistanceDial.OFF, "a %s is off the dial" % mesh_name)
	check(SideDial.custom_of(dial, "field_wall", "core", base, NAN).g == DistanceDial.OFF, "a piece with no land under it is off the dial")
	check(SideDial.custom_of(DistanceDial.with("on", false), "field_wall", "core", base, land).g == DistanceDial.OFF, "the dial off: no class")
	check_limbs()
	check_tile()
	print("Side dial: %s" % ("FAILED" if failed else "OK"))
	end_test(1 if failed else 0)

func check_limbs() -> void:
	var long_key := SideDraw.drawn_of("limb", 0, 16.0)
	check(long_key != SideDraw.drawn_of("limb", 0, 6.57), "the opening and full side use distinct branch models")
	for span: float in [6.57, 8.0, 16.0]:
		var key := SideDraw.drawn_of("limb", 0, span)
		var shape := SideDraw.piece_mesh(key)
		var bark := shape.surface_get_material(0) as StandardMaterial3D
		check(bark != null and bark.albedo_texture != null, "a limb wears bark")
		var pose := SideDraw.piece_pose("limb", key, span, 0.38, 0.0, Vector3.ZERO, {"fit": SideDraw.fit_of("limb", shape), "own": false})
		var arrays := GpuReadback.arrays(shape, 0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var full: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var coords: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		check(coords.size() == points.size(), "each limb vertex has a bark or end grain coordinate")
		var levels := FarLevels.own_levels(shape, 0)
		check(levels.size() == 2, "branches have middle and distant levels")
		var previous := full.size() + 1
		var tiers: Array[PackedInt32Array] = [full]
		for level: PackedInt32Array in levels.values():
			tiers.append(level)
		for indices: PackedInt32Array in tiers:
			check(indices.size() > 0 and indices.size() < previous, "each limb level removes triangles")
			previous = indices.size()
			var joins := Vector2i.ZERO
			var fits := true
			var seated := true
			for index: int in indices:
				var p := pose * points[index]
				fits = fits and absf(p.x) <= span * 0.5 + 0.001
				if absf(absf(p.x) - span * 0.5) < 0.001:
					seated = seated and absf(Vector2(p.y, p.z).length() - 0.19) < 0.001
					joins.x += int(p.x < 0.0)
					joins.y += int(p.x > 0.0)
			check(fits, "a shoot stays clear of the opening")
			check(seated, "limb ends keep their radius around the baked centre")
			check(joins.x >= 3 and joins.y >= 3, "the limb meets both ends of its span")

func check_tile() -> void:
	var pieces := SidePieces.new()
	var path: String = BakeFolder.folder().path_join(BakeFolder.SIDE_PIECES)
	var map: MapCatalogue = SideFillFixture.map_of_folder()
	if not FileAccess.file_exists(path) or not pieces.read(path) or not SideFillFixture.chunks_here(map):
		print("Side dial: no side_pieces.bin and side_chunks.bin, the tile check is left out")
		return
	var draw: SideDraw = SideFillFixture.filled(map, pieces)
	check(draw != null, "the side fill finishes")
	if draw == null:
		return
	var layers: Dictionary = draw.posed_of(SideFillFixture.densest(draw))["layers"]
	var lined: int = 0
	var far: float = minf(DistanceDial.size_far(DistanceDial.numbers(), DistanceDial.LINE),
		DistanceDial.size_far(DistanceDial.numbers(), DistanceDial.LINE_THIN))
	var by_class: Dictionary = {}
	for key: String in layers:
		var layer: Dictionary = layers[key]
		var drawn: String = key.trim_suffix(SideDraw.CLOSING)
		var mesh_name: String = SideDraw.base_of(key)
		if not bool(layer["dialled"]):
			continue
		var stride: int = 12 + (0 if bool(layer["own"]) else 4) + 4
		for part: Vector2i in layer["parts"]:
			var rows: PackedFloat32Array = layer["parts"][part][0]
			for k: int in range(int(layer["parts"][part][1])):
				var at: int = k * stride + stride - 4
				var custom := Color(rows[at], rows[at + 1], rows[at + 2], rows[at + 3])
				if DistanceDial.upright(custom):
					lined += 1
					var named: String = "%s %s" % [drawn, DistanceDial.NAMES[int(custom.g)]]
					by_class[named] = int(by_class.get(named, 0)) + 1
					check(SideDial.lines(mesh_name, "core"), "only a line's mesh is on the dial (%s)" % mesh_name)
					check(custom.b >= far - 0.0001 and custom.b <= 1.0, "a side's piece's far size is between its class's and 1 (%s)" % mesh_name)
					check(is_finite(custom.a), "a piece on the dial carries its height over the land (%s %.2f)" % [mesh_name, custom.a])
				else:
					check(custom.g == DistanceDial.OFF, "a side's piece is LINE or off (%s)" % mesh_name)
	print("Side dial: the densest tile's pieces on the dial %s" % by_class)
	for name: String in by_class:
		var drawn: String = name.get_slice(" ", 0)
		if SideDraw.modelled(drawn):
			var shape: Mesh = draw.mesh_of(drawn)
			check(shape != null and DialRanks.palette_drawn(shape, null), "a side's model on the dial draws the dial (%s)" % drawn)
	draw.free()

func late_model_facts() -> void:
	var held := HeldReader.new()
	var was: KitLoad.Reader = KitLoad.reader
	KitLoad.reader = held
	KitLoad.mode = KitLoad.Mode.PLAY
	var kind: String = ""
	var families: Dictionary = (SideDraw.FAMILIES.data as Dictionary).get("families", {}) as Dictionary
	for piece: String in families:
		if SideDraw.modelled(piece) and not NatureKit.is_tree(piece):
			var path: String = NatureKit.path_of(SideDraw.model_of(piece))
			if not path.is_empty() and not KitLoad.has(path):
				kind = piece
				break
	if kind.is_empty():
		check(false, "no piece model is unread to learn a fact from a stand-in")
		KitLoad.mode = KitLoad.Mode.OFFLINE
		KitLoad.reader = was
		return
	var draw := SideDraw.new()
	var wave := LateWave.new()
	wave.begin_piece(draw, kind)
	check(wave.stage == SideFill.LEARNING, "the learning slice ended before the worker snapshot")
	var standing: Dictionary = (draw.shared_facts()[kind] as Dictionary).duplicate(true)
	held.done = true
	var polls: int = 0
	while (KitLoad.pending() > 0 or KitLoad.in_flight() > 0) and polls < POLLS_MOST:
		KitLoad.poll()
		polls += 1
	KitLoad.mode = KitLoad.Mode.OFFLINE
	KitLoad.reader = was
	check(not draw.shared_facts().has(kind), "the arriving model invalidated its stand-in between learning slices")
	wave.fill_now(draw)
	var layers := TypedRead.dict(wave.posed[Vector4i.ZERO], "layers")
	check(TypedRead.int_of(TypedRead.dict(layers, kind), "count") == 1, "the first wave still draws the piece after replacement")
	var late := TypedRead.dict(draw.shared_facts(), kind)
	var fresh := SideDraw.new()
	fresh.learn(PackedStringArray([kind]))
	var early: Dictionary = (fresh.shared_facts()[kind] as Dictionary).duplicate(true)
	check(standing != early, "a stand-in's facts are not the model's (%s)" % kind)
	check_eq(late, early, "a piece learnt from a stand-in has the model's facts once the model came (%s)" % kind)
	draw.free()
	fresh.free()

func standing_paths(posed: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for key: String in posed["layers"]:
		var mesh: Mesh = posed["layers"][key].get("mesh")
		if ModelMeshes.is_stand_in(mesh):
			for path: String in KitLoad.paths_of(mesh):
				if not path in out:
					out.append(path)
	return out

func layer_values(layer: Dictionary) -> Dictionary:
	var mesh: Mesh = layer.get("mesh")
	var material: Material = layer.get("material")
	var parts: Dictionary = {}
	for part: Vector2i in layer["parts"]:
		var row: Array = layer["parts"][part]
		parts[part] = row.duplicate()
	var array := mesh as ArrayMesh
	return {
		"own": layer["own"], "dialled": layer["dialled"], "count": layer["count"], "parts": parts,
		"stand_in": ModelMeshes.is_stand_in(mesh),
		"shape": [mesh.get_aabb(), mesh.get_surface_count()] if mesh != null else null,
		"levels": [FarLevels.without(mesh), array != null and FarLevels.carries_lods(array)] if mesh != null else null,
		"material": [material.get_class(), material.get("albedo_color"), material.get("shader")] if material != null else null,
	}

func again_cap() -> void:
	var pieces := SidePieces.new()
	var path: String = BakeFolder.folder().path_join(BakeFolder.SIDE_PIECES)
	var map: MapCatalogue = SideFillFixture.map_of_folder()
	if not FileAccess.file_exists(path) or not pieces.read(path) or not SideFillFixture.chunks_here(map):
		check(false, "the pose limit needs side_pieces.bin and side_chunks.bin")
		return
	var draw := StaleDraw.new()
	draw.catalogue = map
	draw.take_pieces(pieces)
	draw.follow_trees()
	draw.fill_now()
	check(draw.fill().ready(), "a side fill for the pose limit finishes")
	var tile: Vector4i = SideFillFixture.densest(draw)
	check(draw.fill().posed.has(tile), "the pose limit has a tile to pose again")
	if not draw.fill().posed.has(tile):
		draw.free()
		return
	draw.upload(tile)
	check(draw.built.has(tile), "the tile of the pose limit is built")
	var node: Node3D = draw.built.get(tile)
	var then: Dictionary = draw.posed_of(tile)
	var waves: int = draw.fill().waves
	draw.stale = true
	draw.fill().again(tile)
	draw.fill_now()
	check(draw.fill().ready(), "a tile whose facts stay stale ends its poses")
	check(draw.fill().waves - waves == SideFill.AGAIN_MOST + 1, "a tile is posed %d times for the same facts (%d)" % [SideFill.AGAIN_MOST + 1, draw.fill().waves - waves])
	check(draw.built.get(tile) == node and node != null and not node.is_queued_for_deletion(), "a tile at the pose limit keeps the tile already built")
	check(is_same(draw.posed_of(tile), then), "a tile at the pose limit keeps the pose it was built from")
	draw.free()

func only_lost(layer: Dictionary, lost: PackedStringArray) -> bool:
	var paths: PackedStringArray = KitLoad.paths_of(layer.get("mesh"))
	for path: String in paths:
		if not path in lost:
			return false
	return not paths.is_empty()

func late_tile() -> void:
	var pieces := SidePieces.new()
	var path: String = BakeFolder.folder().path_join(BakeFolder.SIDE_PIECES)
	var map: MapCatalogue = SideFillFixture.map_of_folder()
	if not FileAccess.file_exists(path) or not pieces.read(path) or not SideFillFixture.chunks_here(map):
		check(false, "a late side tile needs side_pieces.bin and side_chunks.bin")
		return
	var held := HeldReader.new()
	var was: KitLoad.Reader = KitLoad.reader
	KitLoad.reader = held
	KitLoad.mode = KitLoad.Mode.PLAY
	var draw: SideDraw = SideFillFixture.filled(map, pieces)
	check(draw != null, "a side fill with stand-ins finishes")
	if draw == null:
		KitLoad.mode = KitLoad.Mode.OFFLINE
		KitLoad.reader = was
		return
	var tile: Vector4i = Vector4i(-1, 0, 0, 0)
	var standing := PackedStringArray()
	var most: int = -1
	for here: Vector4i in draw.fill().posed:
		if here.x != 0 or here.y != 0:
			continue
		var paths: PackedStringArray = standing_paths(draw.posed_of(here))
		var count: int = 0
		for key: String in draw.posed_of(here)["layers"]:
			count += int(draw.posed_of(here)["layers"][key]["count"])
		if paths.size() >= 2 and count > most:
			most = count
			tile = here
			standing = paths
	check(standing.size() >= 2, "a side tile was first posed with two stand-ins, one of which can fail")
	if standing.size() < 2:
		KitLoad.mode = KitLoad.Mode.OFFLINE
		KitLoad.reader = was
		draw.free()
		return
	held.fail = standing[0].get_file().get_basename()
	var lost := PackedStringArray([standing[0]])
	var centre: Vector2 = SideDraw.centre_of(tile)
	draw.upload(tile)
	var uploaded: Dictionary = {}
	if draw.built.has(tile):
		uploaded[draw.built[tile].get_instance_id()] = true
	held.done = true
	var polls: int = 0
	var quiet: int = 0
	var after: int = 0
	var waits_then: int = 0
	while polls < POLLS_MOST and quiet < 30:
		await process_frame
		KitLoad.poll()
		draw.follow_fill(centre, tile.x)
		if not draw.built.has(tile):
			draw.upload(tile)
		if draw.built.has(tile):
			uploaded[draw.built[tile].get_instance_id()] = true
		var busy: bool = KitLoad.pending() > 0 or KitLoad.in_flight() > 0 or draw.fill().filling()
		if busy:
			quiet = 0
		else:
			quiet += 1
		if quiet <= 1:
			after = uploaded.size()
			waits_then = int(draw.stream_stats()["side_mesh_waits"])
		polls += 1
	var waits: int = int(draw.stream_stats()["side_mesh_waits"])
	print("Side dial: late tile %s uploads %d (%d when the last model came), side_mesh_waits %d (%d), polls %d, failing %s" % [
		tile, uploaded.size(), after, waits, waits_then, polls, held.fail])
	check(polls < POLLS_MOST, "the late side tile settles")
	check(uploaded.size() == after and waits == waits_then, "after the last model no side tile is uploaded again")
	check(uploaded.size() <= 2, "a late side tile is built twice at most (%d)" % uploaded.size())
	print("Side dial: facts of %d posed tiles compared in %d us" % [draw.fill().stale_tiles, draw.fill().stale_usec])
	KitLoad.mode = KitLoad.Mode.OFFLINE
	KitLoad.reader = was
	var late: Dictionary = draw.posed_of(tile)
	print("Side dial: late tile settled, posing the same tile with the models in")
	var fresh: SideDraw = SideFillFixture.filled(map, pieces)
	print("Side dial: the model-in tile is posed")
	check(fresh != null, "a side fill with the models in finishes")
	if fresh != null:
		var early: Dictionary = fresh.posed_of(tile)
		check((late["layers"] as Dictionary).keys() == (early["layers"] as Dictionary).keys(), "a late tile has the layers of one posed with the models in")
		var compared: int = 0
		for key: String in early["layers"]:
			if not late["layers"].has(key):
				continue
			var then: Dictionary = layer_values(late["layers"][key])
			var now: Dictionary = layer_values(early["layers"][key])
			if then["stand_in"] and only_lost(late["layers"][key], lost):
				continue
			compared += 1
			for field: String in now:
				check(then[field] == now[field], "a late tile's layer %s has the model-in tile's %s" % [key, field])
		check(compared > 0, "a late tile has layers to compare")
		check(late["lines"] == early["lines"], "a late tile's lines equal the model-in tile's")
		check(late["edges"] == early["edges"], "a late tile's edges equal the model-in tile's")
		print("Side dial: late tile compared %d layers" % compared)
		fresh.free()
	draw.free()
