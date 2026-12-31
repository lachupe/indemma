# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

class Errors:
	extends Logger
	var lock := Mutex.new()
	var errors: int = 0
	var reasons: PackedStringArray = []

	func _log_error(_function: String, _file: String, _line: int, code: String, rationale: String, _editor_notify: bool, error_type: int,
			_backtraces: Array[ScriptBacktrace]) -> void:
		lock.lock()
		if error_type == ERROR_TYPE_WARNING:
			reasons.append(rationale if not rationale.is_empty() else code)
		else:
			errors += 1
		lock.unlock()

static func batch(points: int, index: Array[int], material: int = 1, layer_count: int = 8, mark: int = 0) -> PackedByteArray:
	var body := PackedByteArray()
	body.resize(4 + TileStore.BATCH_HEAD)
	body.encode_u32(0, 0)
	body.encode_u16(4, TileStore.NO_ROOM)
	body.encode_u16(6, material)
	body[8] = layer_count
	body[9] = 0
	body.encode_u32(10, points)
	body.encode_u32(14, index.size())
	var planes := PackedByteArray()
	planes.resize(points * (11 + layer_count))
	for k: int in range(points):
		planes[k] = 1
	planes[points * 11] = 2
	planes[points * 13] = 255
	if layer_count > 7:
		planes[points * 18] = 90
	if layer_count > 9:
		planes[points * 20] = mark
	body.append_array(planes)
	var low := PackedByteArray()
	var high := PackedByteArray()
	var before: int = 0
	for i: int in index:
		var step: int = (i - before) & 0xFFFF
		low.append(step & 0xFF)
		high.append(step >> 8)
		before = i
	body.append_array(low)
	body.append_array(high)
	var out := PackedByteArray([TileStore.GEOMETRY, 0, 0, 0, 0])
	out.encode_u32(1, body.size())
	out.append_array(body)
	return out

static func shell_file(raw: PackedByteArray, fields: PackedByteArray, magic: String = TileStore.MAGIC) -> PackedByteArray:
	var tile: PackedByteArray = raw.compress(FileAccess.COMPRESSION_ZSTD)
	var block: PackedByteArray = fields.compress(FileAccess.COMPRESSION_ZSTD)
	var header: Dictionary = {"tile": 128.0, "materials": ["cave|floor", "cave|walls"], "layers": ["", "ice", "hewn"], "formations": [],
		"frames": {"space:a": {"rock": "6a6058", "rooms": ["7"], "open": ["7:north"], "under_open": ["8"], "halls": {}, "doors": {}, "storeys": {"0": {"0,0": [0, tile.size(), raw.size()]}},
		"formations": {}, "secrets": {}, "fields": [tile.size(), block.size(), fields.size()]}}}
	var text: PackedByteArray = JSON.stringify(header).to_utf8_buffer()
	var out: PackedByteArray = magic.to_ascii_buffer()
	var length := PackedByteArray()
	length.resize(4)
	length.encode_u32(0, text.size())
	out.append_array(length)
	out.append_array(text)
	out.append_array(tile)
	out.append_array(block)
	return out

static func fields_of(id: int, columns: int, rows: int) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(4 + 16)
	out.encode_u32(0, 1)
	out.encode_u32(4, id)
	out.encode_u16(8, columns)
	out.encode_u16(10, rows)
	var cells := PackedByteArray()
	cells.resize(columns * rows * 3 + 2)
	out.append_array(cells)
	return out

static func write(path: String, data: PackedByteArray) -> void:
	var handle: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	handle.store_buffer(data)
	handle.close()

static func batches(store: TileStore, row: Array) -> Array:
	return (store.tile_at(row).get(TileStore.GEOMETRY, {}) as Dictionary).get("batches", [])

static func near(a: Variant, b: Variant, within: float = 1e-4) -> bool:
	if a is Array or a is PackedFloat32Array or a is PackedInt32Array or a is PackedByteArray:
		if b.size() != a.size():
			return false
		for k: int in range(a.size()):
			if not near(a[k], b[k], within):
				return false
		return true
	return absf(float(a) - float(b)) <= within

static func flat3(points: Variant) -> Array:
	var out: Array = []
	for p: Variant in points:
		if p is Color:
			out.append_array([p.r, p.g, p.b])
		else:
			out.append_array([p.x, p.y, p.z])
	return out

func python_sample(folder: String) -> Dictionary:
	var output: Array = []
	var code: int = OS.execute("python3", [ProjectSettings.globalize_path("res://tests/tile_sample.py"), folder], output, true)
	check_eq(code, 0, "tests/tile_sample.py packed a sample store: %s" % str(output))
	return JSON.parse_string(FileAccess.get_file_as_string(folder.path_join("sample.json"))) if code == 0 else {}

func decodes_what_python_packed(folder: String) -> void:
	var expected: Dictionary = python_sample(folder)
	if expected.is_empty():
		return
	var store: TileStore = TileStore.read(folder.path_join("sample.bin"))
	check_eq(store.material_key(1), "sample|b", "the header's materials name a batch's material")
	var tile: Dictionary = store.tile_at(store.frames["space:sample"]["storeys"]["0"]["0,0"])
	check(tile.has(TileStore.GEOMETRY) and tile.has(TileStore.INSTANCES) and tile.has(TileStore.PLACEMENTS), "a tile holds its three sections")
	check_room_reads(store, store.frames["space:sample"]["storeys"]["0"]["0,0"], tile)
	var geometry: Dictionary = tile[TileStore.GEOMETRY]
	check_eq(JSON.stringify(geometry["records"][3]), JSON.stringify(expected["records"]["3"]), "a room's record in the geometry header reads back")
	var got: Array = geometry["batches"]
	check_eq(got.size(), (expected["batches"] as Array).size(), "every batch reads")
	for k: int in range(mini(got.size(), (expected["batches"] as Array).size())):
		var want: Dictionary = expected["batches"][k]
		var arrays: Array = got[k][2]
		check(int(got[k][0]) == int(want["room"]) and int(got[k][1]) == int(want["material"]), "batch %d: its room and material" % k)
		var points: Array = []
		for p: Array in want["points"]:
			points.append_array(p)
		check(near(flat3(arrays[Mesh.ARRAY_VERTEX]), points), "batch %d: points as Python reads them" % k)
		var normals: Array = []
		for n: Array in want["normals"]:
			normals.append_array(n)
		check(near(flat3(arrays[Mesh.ARRAY_NORMAL]), normals, 1e-3), "batch %d: normals" % k)
		var tones: Array = []
		for t: Array in want["tones"]:
			tones.append_array(t)
		check(near(flat3(arrays[Mesh.ARRAY_COLOR]), tones), "batch %d: tones" % k)
		var index: Array = []
		for t: Array in want["triangles"]:
			index.append_array(t)
		check(near(arrays[Mesh.ARRAY_INDEX], index, 0.0), "batch %d: triangles" % k)
		var layer_count: int = (want["layers"][0] as Array).size()
		var layers_same: bool = true
		for part: int in range(3):
			layers_same = layers_same and (arrays[Mesh.ARRAY_CUSTOM0 + part] != null) == (layer_count > part * 4)
		for p: int in range((want["layers"] as Array).size()):
			for c: int in range(layer_count):
				var byte: int = (arrays[Mesh.ARRAY_CUSTOM0 + (c >> 2)] as PackedByteArray)[p * 4 + (c & 3)]
				layers_same = layers_same and byte == int(want["layers"][p][c])
		check(layers_same, "batch %d: its %d layer bytes in CUSTOM0, CUSTOM1 and CUSTOM2, four a channel" % [k, layer_count])
		for pair: Array in [["uvs", Mesh.ARRAY_TEX_UV], ["uvs2", Mesh.ARRAY_TEX_UV2]]:
			if want[pair[0]] == null:
				check(arrays[pair[1]] == null, "batch %d: no %s" % [k, pair[0]])
				continue
			var uv: Array = []
			for u: Array in want[pair[0]]:
				uv.append_array(u)
			var read: Array = []
			for u: Vector2 in arrays[pair[1]]:
				read.append_array([u.x, u.y])
			check(near(read, uv), "batch %d: %s" % [k, pair[0]])
	var rows: Dictionary = tile[TileStore.INSTANCES]
	var want_rows: Dictionary = expected["instances"]
	check(near(rows["room"], want_rows["room"], 0.0) and near(rows["model"], want_rows["model"], 0.0) and near(rows["flags"], want_rows["flags"], 0.0),
		"instance rows: rooms, models and flags")
	var placed_same: bool = true
	for k: int in range((rows["transform"] as Array).size()):
		var form: Transform3D = rows["transform"][k]
		var q: Array = want_rows["rotation"][k]
		var s: Array = want_rows["scale"][k]
		var p: Array = want_rows["position"][k]
		var want := Transform3D(Basis(Quaternion(q[0], q[1], q[2], q[3])) * Basis.from_scale(Vector3(s[0], s[1], s[2])), Vector3(p[0], p[1], p[2]))
		placed_same = placed_same and form.origin.distance_to(want.origin) < 1e-4
		for axis: int in range(3):
			placed_same = placed_same and form.basis[axis].distance_to(want.basis[axis]) < 1e-3
	check(placed_same, "instance rows: each one's place, turn (yaw or tilted) and scale")
	var groups: Array = tile[TileStore.PLACEMENTS]
	check_eq(groups.size(), (expected["placements"] as Array).size(), "placement groups")
	for k: int in range(mini(groups.size(), (expected["placements"] as Array).size())):
		var want: Dictionary = expected["placements"][k]
		var group: Dictionary = groups[k]
		check(int(group["room"]) == int(want["room"]) and int(group["kind"]) == int(want["kind"]) and int(group["own"]) == int(want["own"])
			and int(group["extra"]) == int(want["extra"]), "group %d: room, kind, own and extra counts" % k)
		var where: Array = []
		for p: Array in want["position"]:
			where.append_array(p)
		check(near(flat3(group["position"]), where) and near(group["yaw"], want["yaw"]) and near(group["scale"], want["scale"]) and near(group["rise"], want["rise"])
			and near(group["start"], want["start"]) and near(group["rank"], want["rank"], 0.0) and near(group["class"], want["class"], 0.0),
			"group %d: rows as Python reads them" % k)
	var worker: Array = []
	var task: int = WorkerThreadPool.add_task(func() -> void:
		worker.append(TileStore.decode_tile(store.section(store.frames["space:sample"]["storeys"]["0"]["0,0"]), store)))
	WorkerThreadPool.wait_for_task_completion(task)
	check(worker.size() == 1 and ((worker[0] as Dictionary)[TileStore.GEOMETRY]["batches"] as Array).size() == got.size(), "a worker reads and decodes the tile")

func check_room_reads(store: TileStore, row: Array, tile: Dictionary) -> void:
	if OS.has_feature("linux") and OS.has_feature("x86_64") and not OS.has_feature("web"):
		check(BandBodies.native() != null, "the native library is not usable: %s (tools/build_native.sh, tools/worktree_setup.sh)" % BandBodies.native_missing())
	var tags: Array[int] = [TileStore.RECORDS_ONLY, TileStore.PLACEMENTS]
	for first: bool in [true, false]:
		var key: String = str(first)
		if first:
			store.kept_tile(key, row, 4, [TileStore.GEOMETRY])
		var dressing: Dictionary = store.kept_tile(key, row, 4, tags)
		var ground: Dictionary = store.kept_tile(key, row, 4, [TileStore.GEOMETRY])
		check(dressing[TileStore.GEOMETRY]["records"] == tile[TileStore.GEOMETRY]["records"] and
			dressing[TileStore.PLACEMENTS] == tile[TileStore.PLACEMENTS], "dressing keeps all records and placement groups")
		check((dressing[TileStore.GEOMETRY]["batches"] as Array).is_empty() and
			ground[TileStore.GEOMETRY] == tile[TileStore.GEOMETRY], "only ground decodes mesh batches in either request order")
	var body: Object = BandBodies.native_if_wanted()
	if body == null:
		return
	check(body.has_method(&"tile_arrays"), "the native library includes the mesh decoder")
	if not body.has_method(&"tile_arrays"):
		return
	var unpack := Callable(body, &"tile_arrays")
	var raw: PackedByteArray = store.section(row)
	var result: Array = []
	var task: int = WorkerThreadPool.add_task(func() -> void:
		result.append(TileStore.decode_tile(raw, store, TileStore.EVERY_SECTION, unpack)))
	WorkerThreadPool.wait_for_task_completion(task)
	check(result.size() == 1 and var_to_bytes(result[0]) == var_to_bytes(tile), "worker native arrays match the script byte for byte")
	for sample: PackedByteArray in [batch(3, [0, 1, 2]), batch(3, [0, 1, 4]), batch(3, [0, 1, 2]).slice(0, 30)]:
		var script: Dictionary = TileStore.decode_tile(sample)
		var native: Dictionary = TileStore.decode_tile(sample, null, TileStore.EVERY_SECTION, unpack)
		check(var_to_bytes(script) == var_to_bytes(native), "valid and malformed batches have the same outcome")
	var short: Array = unpack.call(PackedByteArray(), 0, 3, 3, 0, Vector3i.ZERO, 0, Vector2i.ZERO, Vector2i.ZERO)
	check(short.is_empty(), "native input bounds are checked before reading")

func inline_shell_reads_are_made_once(file: TileStore) -> void:
	var fill := RoomFill.new()
	var task: int = Workers.start(fill.start_shells.bind(file))
	Workers.wait(task)
	Workers.forget(task)
	fill.fill_now()
	check(fill.ready() and fill.shells_made == 1 and fill.shell_meshes("space:a|0|0,0").size() == 2, "inline shell reads also make the tile's meshes")

func parapet_stands_on_its_line() -> void:
	var line := PackedVector3Array([Vector3(0.0, 9.0, 2.0), Vector3(4.0, 9.0, 2.0), Vector3(7.0, 8.7, 2.0)])
	var posts: PackedVector3Array = CaveShellDraw.parapet_posts(line)
	check(posts.size() > 2 and posts[0].is_equal_approx(line[0]) and posts[-1].is_equal_approx(line[2]), "a parapet's posts run from end to end of its line")
	for at: int in posts.size() - 1:
		check(posts[at].distance_to(posts[at + 1]) <= CaveShellDraw.PARAPET_BAY + 0.001, "no bay is wider than told")
	var post := AABB(Vector3(-0.25, 0.0, -0.25), Vector3(0.5, 1.16, 0.5))
	var coping := AABB(Vector3(-0.5, -0.55, -0.16), Vector3(1.0, 0.68, 0.32))
	var stones: Array[Transform3D] = []
	var copings: Array[Transform3D] = []
	CaveShellDraw.parapet_places(line, post, coping, stones, copings)
	check(copings.size() == posts.size() - 1 and stones.size() == posts.size() * 2 - 1, "a coping a bay, a post between bays and a baluster in each")
	var first: AABB = stones[0] * post
	check(is_equal_approx(first.position.y, 9.0) and is_equal_approx(first.end.y, 9.0 + CaveShellDraw.PARAPET_HIGH), "a post stands on the floor, as high as told")
	var rail: AABB = copings[0] * coping
	check(is_equal_approx(rail.end.y, 9.0 + CaveShellDraw.PARAPET_HIGH) and rail.position.y > 9.5, "the coping tops it and the bay under it is open")
	check(rail.size.x > (stones[2] * post).size.x * 4.0, "the parapet is pierced: its balusters fill little of a bay")

func pool_lies_level_and_faces_up() -> void:
	var ring := PackedVector3Array([Vector3(2.0, -0.6, 0.0), Vector3(0.0, -0.6, -1.0), Vector3(-2.0, -0.6, 0.0), Vector3(0.0, -0.6, 1.0)])
	var points: PackedVector3Array = CaveShellDraw.pool_face(ring).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	check_eq(points.size(), ring.size() * 3, "a pool's face is a fan over its ring")
	for at: int in ring.size():
		var a: Vector3 = points[at * 3]
		check(is_equal_approx(a.y, -0.6) and Plane(a, points[at * 3 + 1], points[at * 3 + 2]).normal.y > 0.99, "level, its front up")

func a_pool_stands_at_its_place_on_arrival() -> void:
	var store := TileStore.new()
	store.frames = {"space:a": {"storeys": {}, "pools": {"0": [[[2.0, -0.6, 0.0], [0.0, -0.6, -1.0], [-2.0, -0.6, 0.0]]]}}}
	var draw := CaveShellDraw.new()
	draw.follow(store, "space:a", [0], Vector3i(3, -2, 1), Vector3.ZERO, null)
	var water := draw.get_node_or_null("Pools_0") as Node3D
	check(water != null and water.visible and water.position.is_equal_approx(Vector3(-3.0 * Grid.SIZE, -Grid.LEVEL_HEIGHT, -2.0 * Grid.SIZE)),
		"a pool stands at its frame's place from the first follow")
	draw.free()

func run() -> void:
	parapet_stands_on_its_line()
	pool_lies_level_and_faces_up()
	a_pool_stands_at_its_place_on_arrival()
	var errors := Errors.new()
	OS.add_logger(errors)
	var folder: String = ProjectSettings.globalize_path(test_path("tile_store"))
	DirAccess.make_dir_recursive_absolute(folder)
	decodes_what_python_packed(folder)
	var path: String = folder.path_join("cave_shell.bin")
	write(path, shell_file(batch(3, [0, 1, 2]), fields_of(7, 3, 3)))
	var file: TileStore = TileStore.read(path)
	var row: Array = file.frames["space:a"]["storeys"]["0"]["0,0"]
	check(file.owns("7"), "the header names its room")
	check(file.opens_into("7", Grid.SIDES.find("north")) and not file.opens_into("7", Grid.SIDES.find("south")) and not file.opens_into("8", Grid.SIDES.find("north")),
		"the header names the side of a room that is open to a hall below")
	check(file.stands_under_open("8") and not file.stands_under_open("7"), "the header names the room under a recess that is open above")
	check_eq(batches(file, row).size(), 1, "a whole tile reads as its one batch")
	check(CaveRoomField.in_shell(file, "7") != null, "a 3 by 3 room map reads")
	check_eq(file.look_of("space:a"), "6a6058", "a frame's look is its rock colour")
	check_eq(CaveShellDraw.colour_of(file.look_of("space:a")), Color.html("6a6058"), "read back as a colour")
	check_eq(file.layers, ["", "ice", "hewn"], "the header names the surfaces in the order of the points' layer bytes")
	var arrays: Array = batches(file, row)[0][2]
	var first: PackedByteArray = arrays[Mesh.ARRAY_CUSTOM0]
	check(first.size() == 12 and first[0] == 2 and first[4] == 2 and first[2] == 255 and first[10] == 255,
		"each point's surfaces are four bytes in CUSTOM0: its layer, the next, its share")
	check_eq((arrays[Mesh.ARRAY_CUSTOM1] as PackedByteArray).size(), 12, "and four in CUSTOM1: the overlays")
	check((arrays[Mesh.ARRAY_CUSTOM1] as PackedByteArray)[3] == 90 and (arrays[Mesh.ARRAY_CUSTOM1] as PackedByteArray)[11] == 90, "the dirt is CUSTOM1's fourth")
	var meshes: Array = CaveShellMeshes.meshes_of(CaveShellMeshes.batches_of(file, row))
	check((meshes[0][0] as ArrayMesh).get_surface_count() == 1 and (meshes[0][1] as PackedInt32Array) == PackedInt32Array([CaveShellMeshes.WALLS]),
		"the shell's walls go to the map camera's mesh by their material key")
	check((meshes[0][0] as ArrayMesh).surface_get_format(0) & Mesh.ARRAY_FORMAT_CUSTOM0 != 0, "a batch's surfaces go into its mesh")
	var fill := RoomFill.new()
	fill.start_shells(file)
	fill.start_shells(file)
	fill.fill_now()
	var ready: Array = fill.shell_meshes("space:a|0|0,0")
	check(fill.ready() and fill.shells_made == 1 and ready.size() == 2, "the fill makes every shell tile's meshes ahead")
	if ready.size() == 2:
		check((ready[0][0] as ArrayMesh).get_surface_count() == (meshes[0][0] as ArrayMesh).get_surface_count() and ready[0][1] == meshes[0][1],
			"a shell made ahead is the one made when asked")
	inline_shell_reads_are_made_once(file)
	var old_path: String = path.get_basename() + "_old.bin"
	write(old_path, shell_file(batch(3, [0, 1, 2]), fields_of(7, 3, 3), "CSH7"))
	var said_old: int = errors.reasons.size()
	check(TileStore.read(old_path).frames.is_empty() and errors.reasons.size() > said_old, "a file of another magic is no store, with a reason")
	DirAccess.remove_absolute(old_path)
	var stones: Dictionary = RockMass.stone_arrays(RockMass.CAVE_STONE_LAYERS)
	if ResourceLoader.exists(RockMass.CAVE_STONES["stone_maps"]):
		check(stones.size() == 2 and (stones["stone_maps"] as TextureLayered).get_layers() == RockMass.CAVE_STONE_LAYERS.size()
			and (stones["stone_normals"] as TextureLayered).get_layers() == RockMass.CAVE_STONE_LAYERS.size(), "the arrays hold a slice a surface")
		check(RockMass.stone_arrays([""]).size() == 2, "an older file's land rock is slice 0")
	check(RockMass.stone_arrays(["", "granite"]).is_empty(), "a surface the arrays lack: no arrays, the flat colour")
	var walls := MapCatalogue.new()
	walls.set_meta(&"cave_shells", file)
	check_eq(CaveRoomField.of_room(walls, "7").stretch, Vector2.ONE, "a shell room of a cell's size has its field at size one")
	check(StoreyRead.open_overhead(walls, "8") and not StoreyRead.open_overhead(walls, "7"), "a room under a recess that is open above has no ceiling of its own")
	walls.layout.rects.sizes["7"] = Vector2(0.75, 1.5)
	check_eq(CaveRoomField.of_room(walls, "7").stretch, Vector2(0.75, 1.5), "a resized room's field has its own size")
	check(RockMass.shell_face(walls, "8") == null, "a room outside the shell has no shell face")
	file.surface_of["7"] = "hewn"
	var walled: ShaderMaterial = RockMass.shell_face(walls, "7")
	check(walled.shader == RockMass.SHELL_SHADER and int(walled.get_shader_parameter("one_surface")) == 2, "a shell room's built face is its shell rock, in its own surface")
	check(Palette.fades(walled) and Palette.cuts(walled), "a shell room's built face fades as a wall in the way and is cut with its storey")
	var marked_path: String = folder.path_join("marked.bin")
	write(marked_path, shell_file(batch(3, [0, 1, 2], 1, 10, 200), fields_of(7, 3, 3)))
	var marked: TileStore = TileStore.read(marked_path)
	var marked_arrays: Array = batches(marked, marked.frames["space:a"]["storeys"]["0"]["0,0"])[0][2]
	var marked_custom: PackedByteArray = marked_arrays[Mesh.ARRAY_CUSTOM2]
	check(marked_custom.size() == 12 and marked_custom[1] == 200 and marked_custom[5] == 200 and marked_custom[9] == 200,
		"the 10th layer byte is CUSTOM2.g")
	var old_layers_path: String = folder.path_join("old_layers.bin")
	write(old_layers_path, shell_file(batch(3, [0, 1, 2], 1, 9), fields_of(7, 3, 3)))
	var old_layers: TileStore = TileStore.read(old_layers_path)
	var old_arrays: Array = batches(old_layers, old_layers.frames["space:a"]["storeys"]["0"]["0,0"])[0][2]
	var old_custom: PackedByteArray = old_arrays[Mesh.ARRAY_CUSTOM2]
	check(old_custom.size() == 12 and old_custom[1] == 0 and old_custom[5] == 0 and old_custom[9] == 0,
		"an old 9-layer tile reads mark 0 in CUSTOM2.g")
	var other: String = folder.path_join("cave_shell.bin.part")
	var newer := PackedByteArray()
	newer.resize(4096)
	write(other, newer)
	DirAccess.rename_absolute(other, path)
	check_eq(batches(file, row).size(), 1, "after a new file is renamed over the name, the tile still reads from the file its header came from")
	check(CaveRoomField.in_shell(file, "7") != null, "and so does a room's map")
	var broken: Array = [
		["a batch running past its end", batch(3, [0, 1, 2]).slice(0, 30), fields_of(7, 3, 3)],
		["an index past its points", batch(3, [0, 1, 5]), fields_of(7, 3, 3)],
		["a section of an unknown tag", PackedByteArray([90, 0, 0, 0, 0]), fields_of(7, 3, 3)],
		["a room map of one column", batch(3, [0, 1, 2]), fields_of(7, 1, 3)],
		["a fields block cut short", batch(3, [0, 1, 2]), fields_of(7, 3, 3).slice(0, 12)],
	]
	for case: Array in broken:
		var named: String = folder.path_join("broken.bin")
		write(named, shell_file(case[1], case[2]))
		var bad: TileStore = TileStore.read(named)
		var tile_row: Array = bad.frames["space:a"]["storeys"]["0"]["0,0"]
		var said: int = errors.reasons.size()
		bad.tile_at(tile_row)
		CaveRoomField.in_shell(bad, "7")
		check(errors.reasons.size() > said, "%s: a warning says why" % case[0])
	var wrong: Array = [row[0], row[1], int(row[2]) + 5]
	var said_before: int = errors.reasons.size()
	check(batches(file, wrong).is_empty() and errors.reasons.size() > said_before, "a section that unpacks to another size than its header says is left out, with a reason")
	check_eq(batches(file, [1 << 30, 10, 10]).size(), 0, "a section past the file's end is left out")
	check_eq(errors.errors, 0, "no engine or script error on any of it (no read out of bounds): %s" % [errors.reasons])
	OS.remove_logger(errors)
	check(ViewRegime.of(true, 0.8, 40.0) == ViewRegime.EYES, "regime: first person is the eyes, whatever the rig's pose")
	check(ViewRegime.of(false, 0.27, 40.0) == ViewRegime.THIRD and ViewRegime.of(false, 0.8, 4.0) == ViewRegime.THIRD,
		"regime: an orbit camera looking across, or low among the walls, is third person")
	check(ViewRegime.of(false, 0.8, 30.0) == ViewRegime.MAP, "regime: one looking down from high is the map's")
	check(SightCone.Cave.third_radius(1.0) == SightCone.Cave.RADIUS and SightCone.Cave.third_radius(1000.0) == SightCone.Cave.RADIUS_MOST
		and SightCone.Cave.third_radius(30.0) >= SightCone.Cave.third_radius(20.0), "regime: the third-person cut widens with the eye's distance, within its bounds")
	end_test(1 if failed else 0)
