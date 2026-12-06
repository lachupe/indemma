extends RefCounted


static func room(id: String, server: String, name: String, cell: Vector3i, terrain: String, exits: Dictionary = {},
		fields: Array = []) -> String:
	var lines: PackedStringArray = ["room " + (MapSeed.SERVER_PREFIX + server if not server.is_empty() else MapCatalogue.lineage_key(id)),
		"id " + id, line("name", name), "coord %d %d %d" % [cell.x, cell.y, cell.z], line("terrain", terrain)]
	for field: Array in fields:
		lines.append(line(str(field[0]), str(field[1])))
	for direction: String in exits:
		lines.append("exit " + direction)
		var way: Variant = exits[direction]
		if way is Dictionary:
			var spec: Dictionary = way
			if not str(spec.get("door_name", "")).is_empty():
				lines.append("  doorname " + str(spec["door_name"]))
			var targets: Variant = spec.get("to", [])
			for target: Variant in (targets if targets is Array else [targets]):
				lines.append("  to " + str(target))
			for flag: Variant in spec.get("flags", []):
				lines.append("  exitflag " + str(flag))
			for flag: Variant in spec.get("door_flags", []):
				lines.append("  doorflag " + str(flag))
		elif not str(way).is_empty():
			lines.append("  to " + str(way))
	return "\n".join(lines) + "\n"

static func line(tag: String, value: String) -> String:
	if value.is_empty():
		return tag
	if not value.contains("\n"):
		return tag + " " + value
	var out: PackedStringArray = [tag]
	for part: String in value.split("\n"):
		out.append("|" + part)
	return "\n".join(out)

static func join(rooms: Array) -> String:
	var blocks: PackedStringArray = []
	for block: Variant in rooms:
		blocks.append(str(block))
	return "\n".join(blocks)

static func write(folder: String, text: String, markers: String = "") -> String:
	remove(folder)
	DirAccess.make_dir_recursive_absolute(folder.path_join(MapSeed.ROOMS_FOLDER))
	var by_block: Dictionary = {}
	var count: int = 0
	for block: String in text.split("\n\n", false):
		var body: String = block.strip_edges(true, false)
		if not body.ends_with("\n"):
			body += "\n"
		var id: int = int(body.split("\n")[1].trim_prefix("id "))
		var file: int = id / MapSeed.BLOCK
		if not by_block.has(file):
			by_block[file] = {}
		(by_block[file] as Dictionary)[id * 100000 + count] = body
		count += 1
	_store(folder.path_join(MapSeed.MAP_FILE), "type mmapper2xml\nversion 1.0.0\n")
	if not markers.is_empty():
		_store(folder.path_join(MapSeed.MARKERS_FILE), markers if markers.ends_with("\n") else markers + "\n")
	for file: int in by_block:
		var rooms: Dictionary = by_block[file]
		var ids: Array = rooms.keys()
		ids.sort()
		var parts: PackedStringArray = []
		for id: int in ids:
			parts.append(rooms[id])
		_store(folder.path_join(MapSeed.ROOMS_FOLDER).path_join("%03d.txt" % file), "\n".join(parts))
	return folder

static func remove(folder: String) -> void:
	var rooms: String = folder.path_join(MapSeed.ROOMS_FOLDER)
	if DirAccess.dir_exists_absolute(rooms):
		for name: String in DirAccess.get_files_at(rooms):
			DirAccess.remove_absolute(rooms.path_join(name))
		DirAccess.remove_absolute(rooms)
	if DirAccess.dir_exists_absolute(folder):
		for name: String in DirAccess.get_files_at(folder):
			DirAccess.remove_absolute(folder.path_join(name))
		DirAccess.remove_absolute(folder)

static func _store(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
