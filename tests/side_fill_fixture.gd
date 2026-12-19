extends RefCounted

static func chunks_here(catalogue: MapCatalogue) -> bool:
	return FileAccess.file_exists(BakeFolder.in_map(catalogue, SideChunks.FILE))

static func map_of_folder() -> MapCatalogue:
	var map := MapCatalogue.new()
	map.bake_folder = BakeFolder.folder()
	return map

static func filled(catalogue: MapCatalogue, pieces: SidePieces) -> SideDraw:
	if not chunks_here(catalogue):
		return null
	var draw := SideDraw.new()
	draw.catalogue = catalogue
	draw.take_pieces(pieces)
	draw.follow_trees()
	draw.fill_now()
	if not draw.fill().ready():
		draw.free()
		return null
	return draw

static func densest(draw: SideDraw, frame: int = 0, storey: int = 0) -> Vector4i:
	var best := Vector4i(-1, 0, 0, 0)
	var most: int = -1
	for tile: Vector4i in draw.fill().posed:
		if tile.x != frame or tile.y != storey:
			continue
		var here: int = 0
		for key: String in draw.posed_of(tile)["layers"]:
			here += int(draw.posed_of(tile)["layers"][key]["count"])
		if here > most:
			most = here
			best = tile
	return best

static func edge_rows(posed: Dictionary, edge: int) -> Dictionary:
	var edges := PackedInt32Array(posed["edges"])
	var out: Dictionary = {}
	for key: String in posed["layers"]:
		var layer: Dictionary = posed["layers"][key]
		var stride: int = 12 + (0 if bool(layer["own"]) else 4) + (4 if bool(layer["dialled"]) else 0)
		var parts: Dictionary = {}
		var count: int = 0
		for part: Vector2i in layer["parts"]:
			var row: Array = layer["parts"][part]
			var rows: PackedFloat32Array = row[0]
			var locals: PackedInt32Array = row[4]
			var kept := PackedFloat32Array()
			var kept_edges := PackedInt32Array()
			for k: int in locals.size():
				if edges[locals[k]] == edge:
					kept.append_array(rows.slice(k * stride, (k + 1) * stride))
					kept_edges.append(locals[k])
			if not kept_edges.is_empty():
				parts[part] = [kept, kept_edges.size(), row[2], row[3], kept_edges]
				count += kept_edges.size()
		if count > 0:
			out[key] = {"own": layer["own"], "dialled": layer["dialled"], "count": count, "parts": parts}
	return out
