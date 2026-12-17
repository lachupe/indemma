# tier: map
extends "res://tests/test_support.gd"

func run() -> void:
	check_fill()
	end_test(0)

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
	print("Side fill: %d tiles posed in %d ms" % [fill.posed.size(), Time.get_ticks_msec() - started])
	var chunks := SideChunks.new()
	check(chunks.read(folder.path_join(SideChunks.FILE)), chunks.reason)
	var known: int = 0
	for key: Vector4i in chunks.where.keys():
		if key.x < chunks.frames.size() and pieces.frames.has(chunks.frames[key.x]):
			known += 1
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
