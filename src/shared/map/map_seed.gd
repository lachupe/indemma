class_name MapSeed
extends RefCounted

const MAP_FILE: String = "map.txt"
const MARKERS_FILE: String = "markers.txt"
const ROOMS_FOLDER: String = "rooms"
const SERVER_PREFIX: String = "mume:"
const LINEAGE_PREFIX: String = "mm:"
const BLOCK: int = 1000
const SEED_EXIT_TAGS: Array[String] = ["door_kept"]
const MARKER_TAGS: Array[String] = ["type", "class", "angle", "pos1", "pos2", "text"]
const SUM_VERSION: String = "bake-manifest 2"

static func is_seed(path: String) -> bool:
	return not path.is_empty() and FileAccess.file_exists(path.path_join(MAP_FILE))

static func room_files(folder: String) -> PackedStringArray:
	var names: PackedStringArray = []
	for name: String in DirAccess.get_files_at(folder.path_join(ROOMS_FOLDER)):
		if name.ends_with(".txt"):
			names.append(name)
	names.sort()
	var out: PackedStringArray = []
	for name: String in names:
		out.append(folder.path_join(ROOMS_FOLDER).path_join(name))
	return out

static func read_files(folder: String) -> Dictionary[String, PackedByteArray]:
	var out: Dictionary[String, PackedByteArray] = {MAP_FILE: FileAccess.get_file_as_bytes(folder.path_join(MAP_FILE))}
	if FileAccess.file_exists(folder.path_join(MARKERS_FILE)):
		out[MARKERS_FILE] = FileAccess.get_file_as_bytes(folder.path_join(MARKERS_FILE))
	for file: String in room_files(folder):
		out[ROOMS_FOLDER + "/" + file.get_file()] = FileAccess.get_file_as_bytes(file)
	return out

static func sum(files: Dictionary[String, PackedByteArray], parallel: bool) -> String:
	var names: PackedStringArray = PackedStringArray(files.keys())
	names.sort()
	var sums: Array[String] = []
	sums.resize(names.size())
	if parallel:
		FanOut.run(MapSeed._sum_file.bind(names, files, sums), names.size(), "MapSeed file sums")
	else:
		for at: int in names.size():
			_sum_file(at, names, files, sums)
	var hashing := HashingContext.new()
	hashing.start(HashingContext.HASH_SHA256)
	hashing.update(SUM_VERSION.to_utf8_buffer())
	for at: int in names.size():
		var head: PackedByteArray = str(names[at].length()).to_utf8_buffer()
		head.append(0)
		head.append_array(names[at].to_utf8_buffer())
		head.append(0)
		head.append_array(str(sums[at].length()).to_utf8_buffer())
		head.append(0)
		head.append_array(sums[at].to_utf8_buffer())
		hashing.update(head)
	return hashing.finish().hex_encode()

static func _sum_file(at: int, names: PackedStringArray, files: Dictionary[String, PackedByteArray], sums: Array[String]) -> void:
	var hashing := HashingContext.new()
	hashing.start(HashingContext.HASH_SHA256)
	var bytes: PackedByteArray = files[names[at]]
	if not bytes.is_empty():
		hashing.update(bytes)
	sums[at] = hashing.finish().hex_encode()

class Parsed:
	extends RefCounted
	var rooms: Array[Dictionary] = []
	var items: Array = []
	var error: String = ""

static func _lines(text: String, where: String, parsed: Parsed) -> PackedStringArray:
	if text.is_empty():
		return PackedStringArray()
	if not text.ends_with("\n"):
		parsed.error = "%s: no line break at the end" % where
		return PackedStringArray()
	return text.substr(0, text.length() - 1).split("\n")

static func _item(lines: PackedStringArray, at: int, indent: String, where: String, parsed: Parsed) -> Array:
	if at >= lines.size():
		return []
	var line: String = lines[at]
	if line.is_empty() or not line.begins_with(indent):
		return []
	var rest: String = line.substr(indent.length())
	if rest.begins_with(" ") or rest.begins_with("|") or rest.is_empty():
		return []
	var space: int = rest.find(" ")
	var tag: String = rest if space < 0 else rest.substr(0, space)
	var value: String = "" if space < 0 else rest.substr(space + 1)
	if space >= 0 and value.is_empty():
		parsed.error = "%s:%d: a space with no value" % [where, at + 1]
		return []
	at += 1
	if at < lines.size() and lines[at].begins_with("|"):
		if not value.is_empty():
			parsed.error = "%s:%d: %s has a value and | lines" % [where, at, tag]
			return []
		var parts: PackedStringArray = []
		while at < lines.size() and lines[at].begins_with("|"):
			parts.append(lines[at].substr(1))
			at += 1
		if parts.size() < 2:
			parsed.error = "%s:%d: one | line is written `%s <value>`" % [where, at, tag]
			return []
		value = "\n".join(parts)
	return [tag, value, at]

static func parse_rooms(text: String, where: String) -> Parsed:
	var parsed := Parsed.new()
	var lines: PackedStringArray = _lines(text, where, parsed)
	var at: int = 0
	while at < lines.size() and parsed.error.is_empty():
		if not parsed.rooms.is_empty():
			if not lines[at].is_empty():
				parsed.error = "%s:%d: a blank line between rooms" % [where, at + 1]
				break
			at += 1
		var head: String = lines[at] if at < lines.size() else ""
		if not head.begins_with("room ") or head.length() == 5:
			parsed.error = "%s:%d: expected `room <key>`" % [where, at + 1]
			break
		var key: String = head.substr(5)
		at += 1
		var room: Dictionary = {"room_id": "", "server_id": "", "name": "", "attributes": {}, "fields": {}, "exits": {}}
		var attributes: Dictionary = room["attributes"]
		var ids: int = 0
		while at < lines.size() and not lines[at].is_empty() and parsed.error.is_empty():
			var item: Array = _item(lines, at, "", where, parsed)
			if item.is_empty():
				if parsed.error.is_empty():
					parsed.error = "%s:%d: cannot read %s" % [where, at + 1, lines[at]]
				break
			var tag: String = item[0]
			var value: String = item[1]
			at = item[2]
			match tag:
				"id":
					ids += 1
					room["room_id"] = value
					attributes["id"] = value
					if key.begins_with(SERVER_PREFIX):
						room["server_id"] = key.substr(SERVER_PREFIX.length())
						attributes["server_id"] = room["server_id"]
				"name":
					room["name"] = value
					attributes["name"] = value
				"fingerprint":
					attributes["fingerprint"] = value
				"coord":
					var axes: PackedStringArray = value.split(" ")
					if axes.size() != 3 or not (axes[0].is_valid_int() and axes[1].is_valid_int() and axes[2].is_valid_int()):
						parsed.error = "%s: invalid coordinate in room %s" % [where, key]
						break
					room["map_position_enu"] = [int(axes[0]), int(axes[1]), int(axes[2])]
				"exit":
					var exit_attributes: Dictionary = {"dir": value}
					var entry: Dictionary = {"outgoing": [], "door_name": "", "flags": [], "door_flags": [], "fields": {}, "attributes": exit_attributes}
					while true:
						var sub: Array = _item(lines, at, "  ", where, parsed)
						if sub.is_empty():
							break
						at = sub[2]
						match str(sub[0]):
							"to": (entry["outgoing"] as Array).append(str(sub[1]).strip_edges())
							"exitflag": (entry["flags"] as Array).append(str(sub[1]).strip_edges())
							"doorflag": (entry["door_flags"] as Array).append(str(sub[1]).strip_edges())
							"doorname":
								entry["door_name"] = sub[1]
								exit_attributes["doorname"] = sub[1]
							var own when SEED_EXIT_TAGS.has(own):
								MapCatalogue.append_field(entry["fields"], own, str(sub[1]))
							_:
								parsed.error = "%s: room %s exit %s: %s" % [where, key, value, sub[0]]
					if value.is_empty() or (room["exits"] as Dictionary).has(value):
						parsed.error = "%s: missing or duplicate exit direction in room %s" % [where, key]
						break
					MapCatalogue.finish_exit(room, value, entry)
				_:
					MapCatalogue.append_field(room["fields"], tag, value)
		if not parsed.error.is_empty():
			break
		var id: String = room["room_id"]
		if ids != 1 or not id.is_valid_int() or str(int(id)) != id:
			parsed.error = "%s: room %s: one `id <MMapper id>` line" % [where, key]
		elif not key.begins_with(SERVER_PREFIX) and key != MapCatalogue.lineage_key(id):
			parsed.error = "%s: room %s: a room without a server id is keyed mm:<its id>" % [where, key]
		elif not room.has("map_position_enu"):
			parsed.error = "Room has no coordinates: " + id
		else:
			parsed.rooms.append(room)
	return parsed

static func parse_items(text: String, where: String) -> Parsed:
	var parsed := Parsed.new()
	var lines: PackedStringArray = _lines(text, where, parsed)
	var at: int = 0
	while at < lines.size() and parsed.error.is_empty():
		var item: Array = _item(lines, at, "", where, parsed)
		if item.is_empty():
			if parsed.error.is_empty():
				parsed.error = "%s:%d: cannot read" % [where, at + 1]
			break
		parsed.items.append([item[0], item[1]])
		at = item[2]
	return parsed

static func parse_markers(text: String, where: String) -> Parsed:
	var parsed := Parsed.new()
	var lines: PackedStringArray = _lines(text, where, parsed)
	var at: int = 0
	var count: int = 0
	while at < lines.size() and parsed.error.is_empty():
		if count > 0:
			if not lines[at].is_empty():
				parsed.error = "%s:%d: a blank line between markers" % [where, at + 1]
				break
			at += 1
		if at >= lines.size() or lines[at] != "marker":
			parsed.error = "%s:%d: expected `marker`" % [where, at + 1]
			break
		at += 1
		count += 1
		var marker: Dictionary = {"type": "", "class": "", "text": "", "angle": 0.0}
		while true:
			var item: Array = _item(lines, at, "  ", where, parsed)
			if item.is_empty():
				break
			at = item[2]
			var value: String = item[1]
			match str(item[0]):
				"type", "class": marker[item[0]] = value
				"angle": marker["angle"] = float(value) if value.is_valid_float() else 0.0
				"text": marker["text"] = value.strip_edges()
				"pos1", "pos2":
					var axes: PackedStringArray = value.split(" ")
					var cell := Vector3(float(axes[0]), float(axes[1]), float(axes[2])) if axes.size() == 3 else Vector3.ZERO
					marker["at" if item[0] == "pos1" else "to"] = cell / Vector3(100.0, 100.0, 1.0)
				_:
					parsed.error = "%s: marker tag %s" % [where, item[0]]
		if marker.has("at"):
			parsed.items.append(marker)
	return parsed
