# tier: map
extends "res://tests/test_support.gd"

func run() -> void:
	var file: String = BakeFolder.folder().path_join(SideChunks.FILE)
	if not FileAccess.file_exists(file):
		skip("no %s in the bake folder" % SideChunks.FILE)
		return
	var chunks := SideChunks.new()
	check(chunks.read(file), chunks.reason)
	var broken: Array[String] = []
	for key: Vector4i in chunks.where.keys():
		check(key.x >= 0 and key.x < chunks.frames.size(), "tile %s names a frame the file has" % key)
		var raw: PackedByteArray = chunks.blob(key)
		var tile: Dictionary = SideChunks.decode(raw)
		if tile.is_empty() or int(tile["size"]) != raw.size():
			broken.append(str(key))
			continue
		var names: int = (tile["names"] as PackedStringArray).size()
		var edges: int = (tile["edges"] as PackedStringArray).size()
		for n: int in int(tile["count"]):
			var row: Dictionary = SideChunks.row(tile["rows"], n)
			if int(row["mesh"]) >= names or int(row["role"]) >= names or int(row["edge"]) >= edges:
				broken.append("%s row %d" % [key, n])
				break
		for bank: Dictionary in tile["banks"]:
			if int(bank["edge"]) >= edges or (bank["indices"] as PackedInt32Array).size() % 3 != 0:
				broken.append("%s bank" % key)
		for kit: Dictionary in tile["kits"]:
			if int(kit["edge"]) >= edges or int(kit["mesh"]) >= names:
				broken.append("%s kit" % key)
	check(broken.is_empty(), "every side tile decodes whole, its rows, banks and kits naming its own names and edges: %s" % [broken.slice(0, 5)])
	end_test(0)
