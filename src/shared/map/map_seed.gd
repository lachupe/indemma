class_name MapSeed
extends RefCounted
const LapSpy_map_seed = preload("res://tools/lap_spy.gd")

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
	LapSpy_map_seed.lap("map_seed:15")
	return not path.is_empty() and FileAccess.file_exists(path.path_join(MAP_FILE))

static func room_files(folder: String) -> PackedStringArray:
	LapSpy_map_seed.lap("map_seed:18")
	var names: PackedStringArray = []
	LapSpy_map_seed.lap("map_seed:19")
	for name: String in DirAccess.get_files_at(folder.path_join(ROOMS_FOLDER)):
		LapSpy_map_seed.lap("map_seed:20")
		if name.ends_with(".txt"):
			LapSpy_map_seed.lap("map_seed:21")
			names.append(name)
	LapSpy_map_seed.lap("map_seed:22")
	names.sort()
	LapSpy_map_seed.lap("map_seed:23")
	var out: PackedStringArray = []
	LapSpy_map_seed.lap("map_seed:24")
	for name: String in names:
		LapSpy_map_seed.lap("map_seed:25")
		out.append(folder.path_join(ROOMS_FOLDER).path_join(name))
	LapSpy_map_seed.lap("map_seed:26")
	return out

static func read_files(folder: String) -> Dictionary[String, PackedByteArray]:
	LapSpy_map_seed.lap("map_seed:29")
	var out: Dictionary[String, PackedByteArray] = {MAP_FILE: FileAccess.get_file_as_bytes(folder.path_join(MAP_FILE))}
	LapSpy_map_seed.lap("map_seed:30")
	if FileAccess.file_exists(folder.path_join(MARKERS_FILE)):
		LapSpy_map_seed.lap("map_seed:31")
		out[MARKERS_FILE] = FileAccess.get_file_as_bytes(folder.path_join(MARKERS_FILE))
	LapSpy_map_seed.lap("map_seed:32")
	for file: String in room_files(folder):
		LapSpy_map_seed.lap("map_seed:33")
		out[ROOMS_FOLDER + "/" + file.get_file()] = FileAccess.get_file_as_bytes(file)
	LapSpy_map_seed.lap("map_seed:34")
	return out

static func sum(files: Dictionary[String, PackedByteArray], parallel: bool) -> String:
	LapSpy_map_seed.lap("map_seed:37")
	var names: PackedStringArray = PackedStringArray(files.keys())
	LapSpy_map_seed.lap("map_seed:38")
	names.sort()
	LapSpy_map_seed.lap("map_seed:39")
	var sums: Array[String] = []
	LapSpy_map_seed.lap("map_seed:40")
	sums.resize(names.size())
	LapSpy_map_seed.lap("map_seed:41")
	if parallel:
		LapSpy_map_seed.lap("map_seed:42")
		FanOut.run(MapSeed._sum_file.bind(names, files, sums), names.size(), "MapSeed file sums")
	else:
		LapSpy_map_seed.lap("map_seed:44")
		for at: int in names.size():
			LapSpy_map_seed.lap("map_seed:45")
			_sum_file(at, names, files, sums)
	LapSpy_map_seed.lap("map_seed:46")
	var hashing := HashingContext.new()
	LapSpy_map_seed.lap("map_seed:47")
	hashing.start(HashingContext.HASH_SHA256)
	LapSpy_map_seed.lap("map_seed:48")
	hashing.update(SUM_VERSION.to_utf8_buffer())
	LapSpy_map_seed.lap("map_seed:49")
	for at: int in names.size():
		LapSpy_map_seed.lap("map_seed:50")
		var head: PackedByteArray = str(names[at].length()).to_utf8_buffer()
		LapSpy_map_seed.lap("map_seed:51")
		head.append(0)
		LapSpy_map_seed.lap("map_seed:52")
		head.append_array(names[at].to_utf8_buffer())
		LapSpy_map_seed.lap("map_seed:53")
		head.append(0)
		LapSpy_map_seed.lap("map_seed:54")
		head.append_array(str(sums[at].length()).to_utf8_buffer())
		LapSpy_map_seed.lap("map_seed:55")
		head.append(0)
		LapSpy_map_seed.lap("map_seed:56")
		head.append_array(sums[at].to_utf8_buffer())
		LapSpy_map_seed.lap("map_seed:57")
		hashing.update(head)
	LapSpy_map_seed.lap("map_seed:58")
	return hashing.finish().hex_encode()

static func _sum_file(at: int, names: PackedStringArray, files: Dictionary[String, PackedByteArray], sums: Array[String]) -> void:
	LapSpy_map_seed.lap("map_seed:61")
	var hashing := HashingContext.new()
	LapSpy_map_seed.lap("map_seed:62")
	hashing.start(HashingContext.HASH_SHA256)
	LapSpy_map_seed.lap("map_seed:63")
	var bytes: PackedByteArray = files[names[at]]
	LapSpy_map_seed.lap("map_seed:64")
	if not bytes.is_empty():
		LapSpy_map_seed.lap("map_seed:65")
		hashing.update(bytes)
	LapSpy_map_seed.lap("map_seed:66")
	sums[at] = hashing.finish().hex_encode()

class Parsed:
	extends RefCounted
	var rooms: Array[Dictionary] = []
	var items: Array = []
	var error: String = ""

static func _lines(text: String, where: String, parsed: Parsed) -> PackedStringArray:
	LapSpy_map_seed.lap("map_seed:75")
	if text.is_empty():
		LapSpy_map_seed.lap("map_seed:76")
		return PackedStringArray()
	LapSpy_map_seed.lap("map_seed:77")
	if not text.ends_with("\n"):
		LapSpy_map_seed.lap("map_seed:78")
		parsed.error = "%s: no line break at the end" % where
		LapSpy_map_seed.lap("map_seed:79")
		return PackedStringArray()
	LapSpy_map_seed.lap("map_seed:80")
	return text.substr(0, text.length() - 1).split("\n")

static func _item(lines: PackedStringArray, at: int, indent: String, where: String, parsed: Parsed) -> Array:
	LapSpy_map_seed.lap("map_seed:83")
	if at >= lines.size():
		LapSpy_map_seed.lap("map_seed:84")
		return []
	LapSpy_map_seed.lap("map_seed:85")
	var line: String = lines[at]
	LapSpy_map_seed.lap("map_seed:86")
	if line.is_empty() or not line.begins_with(indent):
		LapSpy_map_seed.lap("map_seed:87")
		return []
	LapSpy_map_seed.lap("map_seed:88")
	var rest: String = line.substr(indent.length())
	LapSpy_map_seed.lap("map_seed:89")
	if rest.begins_with(" ") or rest.begins_with("|") or rest.is_empty():
		LapSpy_map_seed.lap("map_seed:90")
		return []
	LapSpy_map_seed.lap("map_seed:91")
	var space: int = rest.find(" ")
	LapSpy_map_seed.lap("map_seed:92")
	var tag: String = rest if space < 0 else rest.substr(0, space)
	LapSpy_map_seed.lap("map_seed:93")
	var value: String = "" if space < 0 else rest.substr(space + 1)
	LapSpy_map_seed.lap("map_seed:94")
	if space >= 0 and value.is_empty():
		LapSpy_map_seed.lap("map_seed:95")
		parsed.error = "%s:%d: a space with no value" % [where, at + 1]
		LapSpy_map_seed.lap("map_seed:96")
		return []
	LapSpy_map_seed.lap("map_seed:97")
	at += 1
	LapSpy_map_seed.lap("map_seed:98")
	if at < lines.size() and lines[at].begins_with("|"):
		LapSpy_map_seed.lap("map_seed:99")
		if not value.is_empty():
			LapSpy_map_seed.lap("map_seed:100")
			parsed.error = "%s:%d: %s has a value and | lines" % [where, at, tag]
			LapSpy_map_seed.lap("map_seed:101")
			return []
		LapSpy_map_seed.lap("map_seed:102")
		var parts: PackedStringArray = []
		LapSpy_map_seed.lap("map_seed:103")
		while at < lines.size() and lines[at].begins_with("|"):
			LapSpy_map_seed.lap("map_seed:104")
			parts.append(lines[at].substr(1))
			LapSpy_map_seed.lap("map_seed:105")
			at += 1
		LapSpy_map_seed.lap("map_seed:106")
		if parts.size() < 2:
			LapSpy_map_seed.lap("map_seed:107")
			parsed.error = "%s:%d: one | line is written `%s <value>`" % [where, at, tag]
			LapSpy_map_seed.lap("map_seed:108")
			return []
		LapSpy_map_seed.lap("map_seed:109")
		value = "\n".join(parts)
	LapSpy_map_seed.lap("map_seed:110")
	return [tag, value, at]

static func parse_rooms(text: String, where: String) -> Parsed:
	LapSpy_map_seed.lap("map_seed:113")
	var parsed := Parsed.new()
	LapSpy_map_seed.lap("map_seed:114")
	var lines: PackedStringArray = _lines(text, where, parsed)
	LapSpy_map_seed.lap("map_seed:115")
	var at: int = 0
	LapSpy_map_seed.lap("map_seed:116")
	while at < lines.size() and parsed.error.is_empty():
		LapSpy_map_seed.lap("map_seed:117")
		if not parsed.rooms.is_empty():
			LapSpy_map_seed.lap("map_seed:118")
			if not lines[at].is_empty():
				LapSpy_map_seed.lap("map_seed:119")
				parsed.error = "%s:%d: a blank line between rooms" % [where, at + 1]
				LapSpy_map_seed.lap("map_seed:120")
				break
			LapSpy_map_seed.lap("map_seed:121")
			at += 1
		LapSpy_map_seed.lap("map_seed:122")
		var head: String = lines[at] if at < lines.size() else ""
		LapSpy_map_seed.lap("map_seed:123")
		if not head.begins_with("room ") or head.length() == 5:
			LapSpy_map_seed.lap("map_seed:124")
			parsed.error = "%s:%d: expected `room <key>`" % [where, at + 1]
			LapSpy_map_seed.lap("map_seed:125")
			break
		LapSpy_map_seed.lap("map_seed:126")
		var key: String = head.substr(5)
		LapSpy_map_seed.lap("map_seed:127")
		at += 1
		LapSpy_map_seed.lap("map_seed:128")
		var room: Dictionary = {"room_id": "", "server_id": "", "name": "", "attributes": {}, "fields": {}, "exits": {}}
		LapSpy_map_seed.lap("map_seed:129")
		var attributes: Dictionary = room["attributes"]
		LapSpy_map_seed.lap("map_seed:130")
		var ids: int = 0
		LapSpy_map_seed.lap("map_seed:131")
		while at < lines.size() and not lines[at].is_empty() and parsed.error.is_empty():
			LapSpy_map_seed.lap("map_seed:132")
			var item: Array = _item(lines, at, "", where, parsed)
			LapSpy_map_seed.lap("map_seed:133")
			if item.is_empty():
				LapSpy_map_seed.lap("map_seed:134")
				if parsed.error.is_empty():
					LapSpy_map_seed.lap("map_seed:135")
					parsed.error = "%s:%d: cannot read %s" % [where, at + 1, lines[at]]
				LapSpy_map_seed.lap("map_seed:136")
				break
			LapSpy_map_seed.lap("map_seed:137")
			var tag: String = item[0]
			LapSpy_map_seed.lap("map_seed:138")
			var value: String = item[1]
			LapSpy_map_seed.lap("map_seed:139")
			at = item[2]
			LapSpy_map_seed.lap("map_seed:140")
			match tag:
				"id":
					LapSpy_map_seed.lap("map_seed:142")
					ids += 1
					LapSpy_map_seed.lap("map_seed:143")
					room["room_id"] = value
					LapSpy_map_seed.lap("map_seed:144")
					attributes["id"] = value
					LapSpy_map_seed.lap("map_seed:145")
					if key.begins_with(SERVER_PREFIX):
						LapSpy_map_seed.lap("map_seed:146")
						room["server_id"] = key.substr(SERVER_PREFIX.length())
						LapSpy_map_seed.lap("map_seed:147")
						attributes["server_id"] = room["server_id"]
				"name":
					LapSpy_map_seed.lap("map_seed:149")
					room["name"] = value
					LapSpy_map_seed.lap("map_seed:150")
					attributes["name"] = value
				"fingerprint":
					LapSpy_map_seed.lap("map_seed:152")
					attributes["fingerprint"] = value
				"coord":
					LapSpy_map_seed.lap("map_seed:154")
					var axes: PackedStringArray = value.split(" ")
					LapSpy_map_seed.lap("map_seed:155")
					if axes.size() != 3 or not (axes[0].is_valid_int() and axes[1].is_valid_int() and axes[2].is_valid_int()):
						LapSpy_map_seed.lap("map_seed:156")
						parsed.error = "%s: invalid coordinate in room %s" % [where, key]
						LapSpy_map_seed.lap("map_seed:157")
						break
					LapSpy_map_seed.lap("map_seed:158")
					room["map_position_enu"] = [int(axes[0]), int(axes[1]), int(axes[2])]
				"exit":
					LapSpy_map_seed.lap("map_seed:160")
					var exit_attributes: Dictionary = {"dir": value}
					LapSpy_map_seed.lap("map_seed:161")
					var entry: Dictionary = {"outgoing": [], "door_name": "", "flags": [], "door_flags": [], "fields": {}, "attributes": exit_attributes}
					LapSpy_map_seed.lap("map_seed:162")
					while true:
						LapSpy_map_seed.lap("map_seed:163")
						var sub: Array = _item(lines, at, "  ", where, parsed)
						LapSpy_map_seed.lap("map_seed:164")
						if sub.is_empty():
							LapSpy_map_seed.lap("map_seed:165")
							break
						LapSpy_map_seed.lap("map_seed:166")
						at = sub[2]
						LapSpy_map_seed.lap("map_seed:167")
						match str(sub[0]):
							"to": (entry["outgoing"] as Array).append(str(sub[1]).strip_edges())
							"exitflag": (entry["flags"] as Array).append(str(sub[1]).strip_edges())
							"doorflag": (entry["door_flags"] as Array).append(str(sub[1]).strip_edges())
							"doorname":
								LapSpy_map_seed.lap("map_seed:172")
								entry["door_name"] = sub[1]
								LapSpy_map_seed.lap("map_seed:173")
								exit_attributes["doorname"] = sub[1]
							var own when SEED_EXIT_TAGS.has(own):
								LapSpy_map_seed.lap("map_seed:175")
								MapCatalogue.append_field(entry["fields"], own, str(sub[1]))
							_:
								LapSpy_map_seed.lap("map_seed:177")
								parsed.error = "%s: room %s exit %s: %s" % [where, key, value, sub[0]]
					LapSpy_map_seed.lap("map_seed:178")
					if value.is_empty() or (room["exits"] as Dictionary).has(value):
						LapSpy_map_seed.lap("map_seed:179")
						parsed.error = "%s: missing or duplicate exit direction in room %s" % [where, key]
						LapSpy_map_seed.lap("map_seed:180")
						break
					LapSpy_map_seed.lap("map_seed:181")
					MapCatalogue.finish_exit(room, value, entry)
				_:
					LapSpy_map_seed.lap("map_seed:183")
					MapCatalogue.append_field(room["fields"], tag, value)
		LapSpy_map_seed.lap("map_seed:184")
		if not parsed.error.is_empty():
			LapSpy_map_seed.lap("map_seed:185")
			break
		LapSpy_map_seed.lap("map_seed:186")
		var id: String = room["room_id"]
		LapSpy_map_seed.lap("map_seed:187")
		if ids != 1 or not id.is_valid_int() or str(int(id)) != id:
			LapSpy_map_seed.lap("map_seed:188")
			parsed.error = "%s: room %s: one `id <MMapper id>` line" % [where, key]
		elif not key.begins_with(SERVER_PREFIX) and key != MapCatalogue.lineage_key(id):
			LapSpy_map_seed.lap("map_seed:190")
			parsed.error = "%s: room %s: a room without a server id is keyed mm:<its id>" % [where, key]
		elif not room.has("map_position_enu"):
			LapSpy_map_seed.lap("map_seed:192")
			parsed.error = "Room has no coordinates: " + id
		else:
			LapSpy_map_seed.lap("map_seed:194")
			parsed.rooms.append(room)
	LapSpy_map_seed.lap("map_seed:195")
	return parsed

static func parse_items(text: String, where: String) -> Parsed:
	LapSpy_map_seed.lap("map_seed:198")
	var parsed := Parsed.new()
	LapSpy_map_seed.lap("map_seed:199")
	var lines: PackedStringArray = _lines(text, where, parsed)
	LapSpy_map_seed.lap("map_seed:200")
	var at: int = 0
	LapSpy_map_seed.lap("map_seed:201")
	while at < lines.size() and parsed.error.is_empty():
		LapSpy_map_seed.lap("map_seed:202")
		var item: Array = _item(lines, at, "", where, parsed)
		LapSpy_map_seed.lap("map_seed:203")
		if item.is_empty():
			LapSpy_map_seed.lap("map_seed:204")
			if parsed.error.is_empty():
				LapSpy_map_seed.lap("map_seed:205")
				parsed.error = "%s:%d: cannot read" % [where, at + 1]
			LapSpy_map_seed.lap("map_seed:206")
			break
		LapSpy_map_seed.lap("map_seed:207")
		parsed.items.append([item[0], item[1]])
		LapSpy_map_seed.lap("map_seed:208")
		at = item[2]
	LapSpy_map_seed.lap("map_seed:209")
	return parsed

static func parse_markers(text: String, where: String) -> Parsed:
	LapSpy_map_seed.lap("map_seed:212")
	var parsed := Parsed.new()
	LapSpy_map_seed.lap("map_seed:213")
	var lines: PackedStringArray = _lines(text, where, parsed)
	LapSpy_map_seed.lap("map_seed:214")
	var at: int = 0
	LapSpy_map_seed.lap("map_seed:215")
	var count: int = 0
	LapSpy_map_seed.lap("map_seed:216")
	while at < lines.size() and parsed.error.is_empty():
		LapSpy_map_seed.lap("map_seed:217")
		if count > 0:
			LapSpy_map_seed.lap("map_seed:218")
			if not lines[at].is_empty():
				LapSpy_map_seed.lap("map_seed:219")
				parsed.error = "%s:%d: a blank line between markers" % [where, at + 1]
				LapSpy_map_seed.lap("map_seed:220")
				break
			LapSpy_map_seed.lap("map_seed:221")
			at += 1
		LapSpy_map_seed.lap("map_seed:222")
		if at >= lines.size() or lines[at] != "marker":
			LapSpy_map_seed.lap("map_seed:223")
			parsed.error = "%s:%d: expected `marker`" % [where, at + 1]
			LapSpy_map_seed.lap("map_seed:224")
			break
		LapSpy_map_seed.lap("map_seed:225")
		at += 1
		LapSpy_map_seed.lap("map_seed:226")
		count += 1
		LapSpy_map_seed.lap("map_seed:227")
		var marker: Dictionary = {"type": "", "class": "", "text": "", "angle": 0.0}
		LapSpy_map_seed.lap("map_seed:228")
		while true:
			LapSpy_map_seed.lap("map_seed:229")
			var item: Array = _item(lines, at, "  ", where, parsed)
			LapSpy_map_seed.lap("map_seed:230")
			if item.is_empty():
				LapSpy_map_seed.lap("map_seed:231")
				break
			LapSpy_map_seed.lap("map_seed:232")
			at = item[2]
			LapSpy_map_seed.lap("map_seed:233")
			var value: String = item[1]
			LapSpy_map_seed.lap("map_seed:234")
			match str(item[0]):
				"type", "class": marker[item[0]] = value
				"angle": marker["angle"] = float(value) if value.is_valid_float() else 0.0
				"text": marker["text"] = value.strip_edges()
				"pos1", "pos2":
					LapSpy_map_seed.lap("map_seed:239")
					var axes: PackedStringArray = value.split(" ")
					LapSpy_map_seed.lap("map_seed:240")
					var cell := Vector3(float(axes[0]), float(axes[1]), float(axes[2])) if axes.size() == 3 else Vector3.ZERO
					LapSpy_map_seed.lap("map_seed:241")
					marker["at" if item[0] == "pos1" else "to"] = cell / Vector3(100.0, 100.0, 1.0)
				_:
					LapSpy_map_seed.lap("map_seed:243")
					parsed.error = "%s: marker tag %s" % [where, item[0]]
		LapSpy_map_seed.lap("map_seed:244")
		if marker.has("at"):
			LapSpy_map_seed.lap("map_seed:245")
			parsed.items.append(marker)
	LapSpy_map_seed.lap("map_seed:246")
	return parsed
