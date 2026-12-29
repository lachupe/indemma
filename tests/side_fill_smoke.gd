# tier: map
extends "res://tests/test_support.gd"

class QueueProbe:
	extends SideFill

	func prepare() -> void:
		_queue_tiles()

	func mapping() -> Array:
		return [_keys, _games, _at]

	func known_count() -> int:
		return _keys.size()

	func advance() -> void:
		_take_wave()

	func selection() -> Array:
		return [_wave, _left]

class NamedFill:
	extends SideFill

	func rows() -> PackedByteArray:
		return _decoded[0]["rows"]

class GrowthDraw:
	extends SideDraw

	var named := NamedFill.new()

	func _init() -> void:
		super()
		_fill = named

class OriginalQueue:
	extends QueueProbe

	func pending() -> bool:
		return not _left.is_empty()

	func revisit(index: int) -> Vector4i:
		_left.append(index)
		return _games[index]

	func first() -> int:
		return _wave[0]

	func linear_queue() -> void:
		for key: Vector4i in chunks.where.keys():
			var game: int = pieces.frames.find(chunks.frames[key.x]) if key.x < chunks.frames.size() else -1
			if game < 0:
				continue
			_left.append(_keys.size())
			_at[Vector4i(game, key.y, key.z, key.w)] = _keys.size()
			_keys.append(key)
			_games.append(Vector4i(game, key.y, key.z, key.w))

	func repeated_wave(frame: int, near: Vector2) -> void:
		_left.sort_custom(func(a: int, b: int) -> bool:
			var first: Vector4i = _games[a]
			var second: Vector4i = _games[b]
			if (first.x == frame) != (second.x == frame):
				return first.x == frame
			return SideDraw.centre_of(first).distance_squared_to(near) < SideDraw.centre_of(second).distance_squared_to(near))
		var size: int = mini(_wave_size, _left.size())
		_wave = _left.slice(0, size)
		_left = _left.slice(size)
		_wave_size = mini(_wave_size * 2, SideFill.WAVE_MOST)

func run() -> void:
	check_changed_queue()
	check_fill()
	check_regions_pass_on()
	check_growth_gives_way()
	end_test(0)

func growth_of(pieces: Array) -> PackedByteArray:
	var rows := PackedByteArray()
	rows.resize(pieces.size() * SideChunks.ROW_SIZE)
	for n: int in pieces.size():
		var start: int = n * SideChunks.ROW_SIZE
		var piece: Array = pieces[n]
		rows.encode_u16(start, int(piece[0]))
		rows.encode_float(start + 8, float(piece[1]))
		rows.encode_float(start + 16, -float(piece[2]))
		rows.encode_u16(start + 24, roundi(float(piece[3]) * 100.0))
		rows.encode_u16(start + 26, 200)
	return rows

func named_tile(made: Array, hand: Array) -> PackedByteArray:
	var rows: PackedByteArray = growth_of(made)
	var raw: PackedByteArray = SideChunks.TILE_MAGIC.to_ascii_buffer()
	for strings: Array in [["thicket", "field_wall"], ["garden:south|"]]:
		raw.append_array(u32(strings.size()))
		for text: String in strings:
			raw.append_array(counted(text))
	raw.resize(raw.size() + SideChunks.EDGE_SIZE)
	raw.append_array(u32(made.size()))
	raw.append_array(rows)
	raw.resize(raw.size() + 12)
	var packed: PackedByteArray = raw.compress(FileAccess.COMPRESSION_ZSTD)
	var file: PackedByteArray = SideChunks.MAGIC.to_ascii_buffer()
	for number: int in [SideChunks.VERSION, 1]:
		file.append_array(u32(number))
	file.append_array(counted("ground"))
	file.append_array(u32(1))
	var index := PackedByteArray()
	index.resize(SideChunks.INDEX_SIZE)
	index.encode_u64(16, file.size() + SideChunks.INDEX_SIZE)
	index.encode_u32(24, packed.size())
	file.append_array(index)
	file.append_array(packed)
	var map := MapCatalogue.new()
	map.bake_folder = test_path("side_growth")
	DirAccess.make_dir_recursive_absolute(map.bake_folder)
	FileAccess.open(map.bake_folder.path_join(SideChunks.FILE), FileAccess.WRITE).store_buffer(file)
	map.room_table.add({"room_id": "garden", "map_position_enu": [2, 1, 0]})
	map.layout = MapLayout.new(map)
	var overlay := MapOverlay.new()
	overlay.data["rooms"]["garden"] = {"hand": hand}
	var window := MapWindow.new()
	window.overlay = overlay
	var pieces := SidePieces.new()
	pieces.frames = PackedStringArray(["ground"])
	var draw := GrowthDraw.new()
	draw.catalogue = map
	draw.attached = window
	draw.take_pieces(pieces)
	draw.start_fill(Vector2.ZERO, 0)
	draw.fill().step(draw, true)
	var named: PackedByteArray = draw.named.rows()
	draw.fill().reset()
	draw.catalogue = null
	draw.free()
	window.free()
	return named

static func u32(number: int) -> PackedByteArray:
	return PackedInt32Array([number]).to_byte_array()

static func counted(text: String) -> PackedByteArray:
	var out := PackedByteArray([0, 0])
	out.encode_u16(0, text.to_utf8_buffer().size())
	out.append_array(text.to_utf8_buffer())
	return out

func check_growth_gives_way() -> void:
	var hand: Array = [{"prop": "bush", "anchor": "floor", "at": [0.0, -4.8]}, {"prop": "bush"},
		{"prop": "lantern", "anchor": "floor", "at": [2.0, -4.8]}]
	var line: float = 8.0
	var footprint: float = float(PropNames.kind_row("bush")["footprint"])
	var reach: float = 3.2 - footprint
	var corner: float = (footprint + 1.0) * 0.9
	var made: Array = [[0, 32.0, line + 2.5, 2.0], [0, 44.0, line + 2.5, 2.0], [0, 32.0, line - 2.5, 2.0],
		[1, 32.0, line + 2.5, 2.0], [0, 32.0, line + 1.0, 6.0],
		[0, 32.0, line + 8.0, 2.0], [0, 32.0 + corner, line + 3.2 - corner, 2.0]]
	var before: PackedByteArray = growth_of(made)
	var after: PackedByteArray = named_tile(made, hand)
	check(after.size() == before.size(), "no piece of a side's growth is dropped")
	for n: int in [0, 4]:
		var row: Dictionary = SideChunks.row(after, n)
		var deep: float = -(row["position"] as Vector3).z - line
		check(deep + float(row["w"]) * 0.5 <= reach + 0.01 and deep >= -0.001,
			"growth gives way to a planted bush toward its own line: piece %d reaches %.2f of %.2f" % [n, deep + float(row["w"]) * 0.5, reach])
		check(float(row["w"]) >= float(made[n][3]) * SideFill.GIVES_AT_MOST - 0.01, "a piece keeps at least half its size: %.2f" % float(row["w"]))
	for n: int in [1, 2, 3, 5, 6]:
		var at: int = n * SideChunks.ROW_SIZE
		check(after.slice(at, at + SideChunks.ROW_SIZE) == before.slice(at, at + SideChunks.ROW_SIZE),
			"growth that touches no planted bush, or is no growth at all, stays: piece %d" % n)

func check_fill() -> void:
	var folder: String = BakeFolder.folder()
	var pieces := SidePieces.new()
	if not FileAccess.file_exists(folder.path_join(SideChunks.FILE)) or not pieces.read(folder.path_join(BakeFolder.SIDE_PIECES)):
		skip("no %s and %s in the bake folder" % [SideChunks.FILE, BakeFolder.SIDE_PIECES])
		return
	var map := MapCatalogue.new()
	map.bake_folder = folder
	var draw := SideDraw.new()
	draw.catalogue = map
	draw.take_pieces(pieces)
	var started: int = Time.get_ticks_msec()
	draw.fill_now()
	var fill: SideFill = draw.fill()
	draw.catalogue = null
	check(fill.ready(), "the fill finishes (stage %d)" % fill.stage)
	check(fill.distance_bytes() == 0, "a completed fill releases cached distances")
	print("Side fill: %d tiles posed in %d ms" % [fill.posed.size(), Time.get_ticks_msec() - started])
	var chunks := SideChunks.new()
	check(chunks.read(folder.path_join(SideChunks.FILE)), chunks.reason)
	print("Side fill first wave %d ms, all waves %d ms" % [fill.first_wave_ms, fill.took_ms])
	var queue := QueueProbe.new()
	queue.chunks = chunks
	queue.pieces = pieces
	compare_queue(queue, false)
	var known: int = queue.known_count()
	queue.reset()
	check(fill.posed.size() == known, "every tile of a known frame is posed once: %d of %d" % [fill.posed.size(), known])
	var rows: int = 0
	var unknown: int = 0
	var best := Vector4i.ZERO
	var most: int = -1
	for tile: Vector4i in fill.posed:
		var posed: Dictionary = fill.posed[tile]
		var edges := PackedInt32Array(posed["edges"])
		unknown += edges.count(-1)
		var here: int = 0
		for key: String in posed["layers"]:
			var layer: Dictionary = posed["layers"][key]
			var stride: int = 12 + (0 if bool(layer["own"]) else 4) + (4 if bool(layer["dialled"]) else 0)
			var counted: int = 0
			for part: Vector2i in layer["parts"]:
				var row: Array = layer["parts"][part]
				check((row[0] as PackedFloat32Array).size() == int(row[1]) * stride and (row[4] as PackedInt32Array).size() == int(row[1]),
					"a part's rows and edges are one per instance (%s %s)" % [tile, key])
				counted += int(row[1])
			check(counted == int(layer["count"]), "a layer's parts hold its count (%s %s)" % [tile, key])
			here += counted
		rows += here
		if tile.x == 0 and tile.y == 0 and here > most:
			most = here
			best = tile
	print("Side fill: %d instances, %d edges the table does not know" % [rows, unknown])
	check(rows > 0, "the fill poses pieces")
	if most <= 0:
		return
	var at: Vector2 = SideDraw.centre_of(best)
	draw.draw_near(at)
	check(draw.built.has(best), "the ring draws the densest tile at its centre")
	print("Side fill: drawn %d tiles" % draw.built.size())
	var node: Node3D = draw.built.get(best)
	if node == null:
		return
	var layers: Array[Node] = node.find_children("Side_*", "MultiMeshInstance3D", true, false)
	check(not layers.is_empty(), "the tile has MultiMesh layers")
	var version: int = draw.tiles_version
	draw.remask([best])
	check(draw.tiles_version == version, "a remask with nothing changed touches nothing")
	var posed: Dictionary = draw.posed_of(best)
	var edges := PackedInt32Array(posed["edges"])
	var local: int = -1
	for layer: Node in layers:
		var row: Array = layer.get_meta(SideDraw.META_ROW)
		if not (row[4] as PackedInt32Array).is_empty():
			local = (row[4] as PackedInt32Array)[0]
			break
	if local < 0 or edges[local] < 0:
		return
	var edge: int = edges[local]
	pieces.closed[edge] = 0
	draw.remask([best])
	var mask: PackedByteArray = draw.masks[best]
	check(not draw.shows(edge) and mask[local] == 0 and draw.tiles_version == version + 1, "an edge no longer closed clears its mask and the tile is touched once")
	for layer: Node in layers:
		var row: Array = layer.get_meta(SideDraw.META_ROW)
		var stride: int = layer.get_meta(SideDraw.META_STRIDE)
		var shown: PackedFloat32Array = SideDraw.masked(row[0], row[4], mask, stride)
		for k: int in (row[4] as PackedInt32Array).size():
			var hidden: bool = (row[4] as PackedInt32Array)[k] == local
			var zero: bool = shown.slice(k * stride, k * stride + 12) == PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
			check(hidden == zero or not hidden, "a hidden edge's instance is zeroed, the rest kept")
			if hidden and not zero:
				return
	pieces.closed[edge] = 1
	draw.remask([best])
	check((draw.masks[best] as PackedByteArray)[local] != 0, "closing the edge again shows it")
	draw.free()

func check_regions_pass_on() -> void:
	var folder: String = BakeFolder.folder()
	var pieces := SidePieces.new()
	if not FileAccess.file_exists(folder.path_join(SideChunks.FILE)) or not pieces.read(folder.path_join(BakeFolder.SIDE_PIECES)):
		return
	var map := MapCatalogue.new()
	map.bake_folder = folder
	var overlay := MapOverlay.new()
	for at: int in pieces.edges.size():
		for id: String in [pieces.room_a[at], pieces.room_b[at]]:
			if not id.is_empty():
				if not map.room_table.has(id):
					map.room_table.add({"room_id": id, "map_position_enu": [map.room_table.size(), 0, 0]})
				overlay.data["rooms"][id] = {"region": "mirkwood"}
	overlay.data["regions"]["mirkwood"] = {"palette": "7a8270", "saturation": 0.15}
	var window := MapWindow.new()
	window.overlay = overlay
	var draw := SideDraw.new()
	draw.catalogue = map
	draw.attached = window
	draw.take_pieces(pieces)
	draw.fill_now()
	var tinted: int = 0
	var plain: int = 0
	for tile: Vector4i in draw.fill().posed:
		for key: String in draw.posed_of(tile)["layers"]:
			if key.contains(SideDraw.REGION):
				tinted += 1
			elif bool(draw.posed_of(tile)["layers"][key]["own"]) and (draw.shared_facts().get(SideDraw.base_of(key), {}) as Dictionary).get("plant", false):
				plain += 1
	print("Side fill: %d region layers, %d own plant layers with none" % [tinted, plain])
	check(tinted > 0, "the regions of the edges reach the posing: layers named with a region stand")
	check(plain == 0, "with every room in Mirkwood no own plant layer is left without its region")
	draw.catalogue = null
	draw.free()
	window.free()

func check_changed_queue() -> void:
	var queue := QueueProbe.new()
	var chunks := SideChunks.new()
	chunks.frames = PackedStringArray(["north", "south", "north", "east"])
	for frame: int in chunks.frames.size() + 1:
		for x: int in range(-8, 8):
			for z: int in range(-8, 8):
				chunks.where[Vector4i(frame, frame, x, z)] = Vector2i.ZERO
	queue.pieces = SidePieces.new()
	queue.pieces.frames = chunks.frames
	queue.chunks = chunks
	compare_queue(queue, true)
	queue.reset(true)
	check(queue.distance_bytes() == 0, "a dial restart discards queued distances while keeping poses")
	queue.pieces.frames = PackedStringArray(["south", "north", "north"])
	queue.chunks = chunks
	compare_queue(queue, true)

func compare_queue(queue: QueueProbe, moving: bool) -> void:
	var original := OriginalQueue.new()
	original.chunks = queue.chunks
	original.pieces = queue.pieces
	var before: int = Time.get_ticks_usec()
	original.linear_queue()
	var linear: int = Time.get_ticks_usec() - before
	before = Time.get_ticks_usec()
	queue.prepare()
	var mapped: int = Time.get_ticks_usec() - before
	check(queue.mapping() == original.mapping(), "frame names map to the first match, skipping missing and invalid frames")
	var near := Vector2.ZERO
	var frame: int = 0
	var wave: int = 0
	var repeated: int = 0
	var cached: int = 0
	var again: int = -1
	while original.pending():
		if moving and wave == 2:
			near = Vector2(-357.25, 184.5)
		if moving and wave == 3:
			frame = 1
			queue.stage = SideFill.POSING
			queue.again(original.revisit(again))
		if moving and wave == 4:
			near = Vector2(10240, -20480)
		queue.aim(frame, near)
		before = Time.get_ticks_usec()
		original.repeated_wave(frame, near)
		repeated += Time.get_ticks_usec() - before
		before = Time.get_ticks_usec()
		queue.advance()
		cached += Time.get_ticks_usec() - before
		check(queue.selection() == original.selection(), "side wave %d preserves selection and tie order" % wave)
		if wave == 0:
			again = original.first()
		wave += 1
	if not moving:
		print("Side queue linear/mapped setup %d/%d us, repeated/cached wave selection %d/%d us, cache %d bytes" % [linear, mapped, repeated, cached, queue.distance_bytes()])
