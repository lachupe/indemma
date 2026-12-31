class_name OverlayIO
extends RefCounted
const LapSpy_overlay_io = preload("res://tools/lap_spy.gd")


static func key_source(path: String) -> RoomKey.Source:
	LapSpy_overlay_io.lap("overlay_io:6")
	return RoomKey.Source.SHIPPED if path in MapOverlay.DEFAULTS else RoomKey.Source.OWN

static func read_file(overlay: MapOverlay, path: String) -> Dictionary:
	LapSpy_overlay_io.lap("overlay_io:9")
	var parsed: Variant = JsonFile.read_quiet(path)
	LapSpy_overlay_io.lap("overlay_io:10")
	if not parsed is Dictionary:
		LapSpy_overlay_io.lap("overlay_io:11")
		overlay.error = "Invalid overlay JSON: " + path
		LapSpy_overlay_io.lap("overlay_io:12")
		return {}
	LapSpy_overlay_io.lap("overlay_io:13")
	var candidate: Dictionary = parsed
	LapSpy_overlay_io.lap("overlay_io:14")
	var schema: int = int(candidate.get("schema", candidate.get("schema_version", 0)))
	LapSpy_overlay_io.lap("overlay_io:15")
	var found_layer: bool = OverlaySchema.is_found(candidate)
	LapSpy_overlay_io.lap("overlay_io:16")
	if schema == 1:
		LapSpy_overlay_io.lap("overlay_io:17")
		candidate = migrate_v1(overlay, candidate, path)
	elif schema == 2:
		LapSpy_overlay_io.lap("overlay_io:19")
		convert_v2(candidate)
	elif schema == OverlaySchema.SCHEMA and not found_layer:
		LapSpy_overlay_io.lap("overlay_io:21")
		var problem: String = SpaceSchema.file_from_v4(candidate)
		LapSpy_overlay_io.lap("overlay_io:22")
		if not problem.is_empty():
			LapSpy_overlay_io.lap("overlay_io:23")
			overlay.error = "%s (%s)" % [problem, path]
			LapSpy_overlay_io.lap("overlay_io:24")
			return {}
	elif schema != OverlaySchema.SCHEMA_V3 and not (found_layer and schema == OverlaySchema.SCHEMA):
		LapSpy_overlay_io.lap("overlay_io:26")
		overlay.error = "Expected overlay schema %d in %s" % [OverlaySchema.SCHEMA_V3, path]
		LapSpy_overlay_io.lap("overlay_io:27")
		return {}
	LapSpy_overlay_io.lap("overlay_io:28")
	if schema < OverlaySchema.SCHEMA and not found_layer:
		LapSpy_overlay_io.lap("overlay_io:29")
		SpaceSchema.translate_ids(candidate, overlay.space_ids if overlay.space_ids is Dictionary else SpaceSchema.table())
		LapSpy_overlay_io.lap("overlay_io:30")
		for warning: String in SpaceSchema.spaces_from_v3(candidate) + SpaceSchema.rooms_from_v3(candidate):
			LapSpy_overlay_io.lap("overlay_io:31")
			overlay.warnings.append("%s (%s, schema %d, read as schema %d)" % [warning, path.get_file(), schema, OverlaySchema.SCHEMA])
	LapSpy_overlay_io.lap("overlay_io:32")
	if candidate.get("world") != "mume":
		LapSpy_overlay_io.lap("overlay_io:33")
		overlay.error = "Overlay is not for the mume world: " + path
		LapSpy_overlay_io.lap("overlay_io:34")
		return {}
	LapSpy_overlay_io.lap("overlay_io:35")
	if found_layer:
		LapSpy_overlay_io.lap("overlay_io:36")
		return candidate
	LapSpy_overlay_io.lap("overlay_io:37")
	for group: String in OverlaySchema.GROUPS:
		LapSpy_overlay_io.lap("overlay_io:38")
		var section: Variant = candidate.get(group, {})
		LapSpy_overlay_io.lap("overlay_io:39")
		if not section is Dictionary:
			LapSpy_overlay_io.lap("overlay_io:40")
			overlay.error = "Overlay section '%s' must be an object in %s" % [group, path]
			LapSpy_overlay_io.lap("overlay_io:41")
			return {}
		LapSpy_overlay_io.lap("overlay_io:42")
		for key: String in section:
			LapSpy_overlay_io.lap("overlay_io:43")
			var patch: Variant = section[key]
			LapSpy_overlay_io.lap("overlay_io:44")
			if not patch is Dictionary:
				LapSpy_overlay_io.lap("overlay_io:45")
				overlay.error = "Overlay entry %s/%s must be an object in %s" % [group, key, path]
				LapSpy_overlay_io.lap("overlay_io:46")
				return {}
			LapSpy_overlay_io.lap("overlay_io:47")
			var reason: String = OverlaySchema.space_error(patch) if group == "spaces" else OverlaySchema.patch_error(patch)
			LapSpy_overlay_io.lap("overlay_io:48")
			if not reason.is_empty():
				LapSpy_overlay_io.lap("overlay_io:49")
				overlay.error = "%s in %s/%s (%s)" % [reason, group, key, path]
				LapSpy_overlay_io.lap("overlay_io:50")
				return {}
			LapSpy_overlay_io.lap("overlay_io:51")
			if group == "terrain" and not key in OverlaySchema.TERRAINS:
				LapSpy_overlay_io.lap("overlay_io:52")
				overlay.error = "Unknown terrain '%s' in %s" % [key, path]
				LapSpy_overlay_io.lap("overlay_io:53")
				return {}
	LapSpy_overlay_io.lap("overlay_io:54")
	if path.get_file() == OverlaySchema.PROPS_FILE:
		LapSpy_overlay_io.lap("overlay_io:55")
		var rooms: Dictionary = candidate.get("rooms", {})
		LapSpy_overlay_io.lap("overlay_io:56")
		for key: String in rooms.keys():
			LapSpy_overlay_io.lap("overlay_io:57")
			var entry: Dictionary = rooms[key]
			LapSpy_overlay_io.lap("overlay_io:58")
			if entry.size() == 1 and entry.get("baked_props") is Array and (entry["baked_props"] as Array).is_empty():
				LapSpy_overlay_io.lap("overlay_io:59")
				rooms.erase(key)
	LapSpy_overlay_io.lap("overlay_io:60")
	return candidate

static func convert_v2(candidate: Dictionary) -> int:
	LapSpy_overlay_io.lap("overlay_io:63")
	var changed: int = 0
	LapSpy_overlay_io.lap("overlay_io:64")
	var rooms: Variant = candidate.get("rooms", {})
	LapSpy_overlay_io.lap("overlay_io:65")
	if rooms is Dictionary:
		LapSpy_overlay_io.lap("overlay_io:66")
		for key: Variant in rooms:
			LapSpy_overlay_io.lap("overlay_io:67")
			var entry: Variant = rooms[key]
			LapSpy_overlay_io.lap("overlay_io:68")
			if not entry is Dictionary:
				LapSpy_overlay_io.lap("overlay_io:69")
				continue
			LapSpy_overlay_io.lap("overlay_io:70")
			var size: Variant = (entry as Dictionary).get("size")
			LapSpy_overlay_io.lap("overlay_io:71")
			if not size is Dictionary or not (size as Dictionary).get("cells") is Array or ((size as Dictionary)["cells"] as Array).size() != 2:
				LapSpy_overlay_io.lap("overlay_io:72")
				continue
			LapSpy_overlay_io.lap("overlay_io:73")
			var cells: Array = size["cells"]
			LapSpy_overlay_io.lap("overlay_io:74")
			if not OverlaySchema.finite_number(cells[0]) or not OverlaySchema.finite_number(cells[1]):
				LapSpy_overlay_io.lap("overlay_io:75")
				continue
			LapSpy_overlay_io.lap("overlay_io:76")
			var shift := Vector2((float(cells[0]) - 1.0) * 0.5, (float(cells[1]) - 1.0) * 0.5)
			LapSpy_overlay_io.lap("overlay_io:77")
			if shift == Vector2.ZERO:
				LapSpy_overlay_io.lap("overlay_io:78")
				continue
			LapSpy_overlay_io.lap("overlay_io:79")
			var position: Variant = (entry as Dictionary).get("position")
			LapSpy_overlay_io.lap("overlay_io:80")
			if position is Dictionary and (position as Dictionary).get("at") is Array and ((position as Dictionary)["at"] as Array).size() >= 2 \
					and str((position as Dictionary).get("frame", "")) == str((size as Dictionary).get("frame", "")) \
					and OverlaySchema.finite_number(position["at"][0]) and OverlaySchema.finite_number(position["at"][1]):
				LapSpy_overlay_io.lap("overlay_io:83")
				var at: Array = (position["at"] as Array).duplicate()
				LapSpy_overlay_io.lap("overlay_io:84")
				at[0] = whole_or_float(float(at[0]) + shift.x)
				LapSpy_overlay_io.lap("overlay_io:85")
				at[1] = whole_or_float(float(at[1]) + shift.y)
				LapSpy_overlay_io.lap("overlay_io:86")
				position["at"] = at
			else:
				LapSpy_overlay_io.lap("overlay_io:88")
				size["grow"] = "ne"
			LapSpy_overlay_io.lap("overlay_io:89")
			changed += 1
	LapSpy_overlay_io.lap("overlay_io:90")
	candidate["schema"] = OverlaySchema.SCHEMA_V3
	LapSpy_overlay_io.lap("overlay_io:91")
	return changed

static func whole_or_float(value: float) -> Variant:
	LapSpy_overlay_io.lap("overlay_io:94")
	var snapped: float = snappedf(value, 0.001)
	LapSpy_overlay_io.lap("overlay_io:95")
	return roundi(snapped) if is_equal_approx(snapped, roundf(snapped)) else snapped

static func migrate_v1(overlay: MapOverlay, candidate: Dictionary, path: String) -> Dictionary:
	LapSpy_overlay_io.lap("overlay_io:98")
	var result: Dictionary = OverlaySchema.empty()
	LapSpy_overlay_io.lap("overlay_io:99")
	result["terrain"] = candidate.get("profiles", {}).duplicate(true)
	LapSpy_overlay_io.lap("overlay_io:100")
	var rooms: Dictionary = candidate.get("rooms", {})
	LapSpy_overlay_io.lap("overlay_io:101")
	if not rooms.is_empty():
		LapSpy_overlay_io.lap("overlay_io:102")
		overlay.warnings.append("Dropped %d schema-1 room overrides from %s: they were keyed by server id."
			% [rooms.size(), path.get_file()])
	LapSpy_overlay_io.lap("overlay_io:104")
	return result

static func portable(overlay: MapOverlay) -> Dictionary:
	LapSpy_overlay_io.lap("overlay_io:107")
	var data: Dictionary = overlay.data
	LapSpy_overlay_io.lap("overlay_io:108")
	var base: Dictionary = overlay.base
	LapSpy_overlay_io.lap("overlay_io:109")
	var bound_to: MapCatalogue = overlay.bound_to
	LapSpy_overlay_io.lap("overlay_io:110")
	var result: Dictionary = OverlaySchema.empty()
	LapSpy_overlay_io.lap("overlay_io:111")
	for key: String in data:
		LapSpy_overlay_io.lap("overlay_io:112")
		if not key in OverlaySchema.GROUPS:
			LapSpy_overlay_io.lap("overlay_io:113")
			result[key] = data[key]
	LapSpy_overlay_io.lap("overlay_io:114")
	var translate: Callable = func(room: String) -> String: return OverlayKeys.portable_key(room, bound_to)
	LapSpy_overlay_io.lap("overlay_io:115")
	for group: String in OverlaySchema.GROUPS:
		LapSpy_overlay_io.lap("overlay_io:116")
		var section: Dictionary = result[group]
		LapSpy_overlay_io.lap("overlay_io:117")
		var under: Dictionary = base.get(group, {})
		LapSpy_overlay_io.lap("overlay_io:118")
		var now: Dictionary = data.get(group, {})
		LapSpy_overlay_io.lap("overlay_io:119")
		for key: String in now:
			LapSpy_overlay_io.lap("overlay_io:120")
			var entry: Dictionary = now.get(key, {})
			LapSpy_overlay_io.lap("overlay_io:121")
			var below: Dictionary = under.get(key, {})
			LapSpy_overlay_io.lap("overlay_io:122")
			var changed: Dictionary = difference(entry, below)
			LapSpy_overlay_io.lap("overlay_io:123")
			changed.erase("server_id")
			LapSpy_overlay_io.lap("overlay_io:124")
			if changed.is_empty():
				LapSpy_overlay_io.lap("overlay_io:125")
				continue
			LapSpy_overlay_io.lap("overlay_io:126")
			if group == "spaces":
				LapSpy_overlay_io.lap("overlay_io:127")
				var written: Dictionary = OverlayKeys.space_keys(changed, translate)
				LapSpy_overlay_io.lap("overlay_io:128")
				if written.get("parent") is String and not str(written["parent"]).is_empty():
					LapSpy_overlay_io.lap("overlay_io:129")
					written["parent"] = OverlayKeys.portable_space_id(str(written["parent"]), bound_to)
				LapSpy_overlay_io.lap("overlay_io:130")
				section[OverlayKeys.portable_space_id(key, bound_to)] = written
				LapSpy_overlay_io.lap("overlay_io:131")
				continue
			LapSpy_overlay_io.lap("overlay_io:132")
			if group != "rooms":
				LapSpy_overlay_io.lap("overlay_io:133")
				section[key] = changed
				LapSpy_overlay_io.lap("overlay_io:134")
				continue
			LapSpy_overlay_io.lap("overlay_io:135")
			changed = OverlayKeys.portable_frames(changed, bound_to)
			LapSpy_overlay_io.lap("overlay_io:136")
			var server: String = str(entry.get("server_id", below.get("server_id", "")))
			LapSpy_overlay_io.lap("overlay_io:137")
			if key.begins_with(OverlayKeys.SERVER_PREFIX):
				LapSpy_overlay_io.lap("overlay_io:138")
				if not server.is_empty():
					LapSpy_overlay_io.lap("overlay_io:139")
					changed["server_id"] = server
				LapSpy_overlay_io.lap("overlay_io:140")
				section[key] = changed
			elif server.is_empty():
				LapSpy_overlay_io.lap("overlay_io:142")
				section[OverlayKeys.portable_key(key, bound_to)] = changed
			else:
				LapSpy_overlay_io.lap("overlay_io:144")
				section[RoomKey.server(server)] = changed
	LapSpy_overlay_io.lap("overlay_io:145")
	return result

static func difference(entry: Dictionary, under: Dictionary) -> Dictionary:
	LapSpy_overlay_io.lap("overlay_io:148")
	var changed: Dictionary = {}
	LapSpy_overlay_io.lap("overlay_io:149")
	for field: String in entry:
		LapSpy_overlay_io.lap("overlay_io:150")
		if field in OverlaySchema.AUTO_FIELDS and entry[field] is String and entry[field] == OverlaySchema.AUTO and not under.has(field):
			LapSpy_overlay_io.lap("overlay_io:151")
			continue
		LapSpy_overlay_io.lap("overlay_io:152")
		if field in OverlaySchema.KEYED_FIELDS:
			LapSpy_overlay_io.lap("overlay_io:153")
			var keys: Dictionary = {}
			LapSpy_overlay_io.lap("overlay_io:154")
			var below: Dictionary = under.get(field, {})
			LapSpy_overlay_io.lap("overlay_io:155")
			for key: String in entry[field]:
				LapSpy_overlay_io.lap("overlay_io:156")
				if not below.has(key) or not same(below[key], entry[field][key]):
					LapSpy_overlay_io.lap("overlay_io:157")
					keys[key] = (entry[field][key] as Variant)
			LapSpy_overlay_io.lap("overlay_io:158")
			if not keys.is_empty():
				LapSpy_overlay_io.lap("overlay_io:159")
				changed[field] = keys.duplicate(true)
		elif not under.has(field) or not same(entry[field], under[field]):
			LapSpy_overlay_io.lap("overlay_io:161")
			var value: Variant = entry[field]
			LapSpy_overlay_io.lap("overlay_io:162")
			changed[field] = value.duplicate(true) if (value is Array or value is Dictionary) else value
	LapSpy_overlay_io.lap("overlay_io:163")
	return changed

static func same(a: Variant, b: Variant) -> bool:
	LapSpy_overlay_io.lap("overlay_io:166")
	if (a is int or a is float) and (b is int or b is float):
		LapSpy_overlay_io.lap("overlay_io:167")
		return is_equal_approx(float(a), float(b))
	LapSpy_overlay_io.lap("overlay_io:168")
	if a is Array and b is Array:
		LapSpy_overlay_io.lap("overlay_io:169")
		if (a as Array).size() != (b as Array).size():
			LapSpy_overlay_io.lap("overlay_io:170")
			return false
		LapSpy_overlay_io.lap("overlay_io:171")
		for i: int in range((a as Array).size()):
			LapSpy_overlay_io.lap("overlay_io:172")
			if not same(a[i], b[i]):
				LapSpy_overlay_io.lap("overlay_io:173")
				return false
		LapSpy_overlay_io.lap("overlay_io:174")
		return true
	LapSpy_overlay_io.lap("overlay_io:175")
	if a is Dictionary and b is Dictionary:
		LapSpy_overlay_io.lap("overlay_io:176")
		if (a as Dictionary).size() != (b as Dictionary).size():
			LapSpy_overlay_io.lap("overlay_io:177")
			return false
		LapSpy_overlay_io.lap("overlay_io:178")
		for key: Variant in a:
			LapSpy_overlay_io.lap("overlay_io:179")
			if not (b as Dictionary).has(key) or not same(a[key], b[key]):
				LapSpy_overlay_io.lap("overlay_io:180")
				return false
		LapSpy_overlay_io.lap("overlay_io:181")
		return true
	LapSpy_overlay_io.lap("overlay_io:182")
	return typeof(a) == typeof(b) and a == b

static func saved(overlay: MapOverlay) -> Dictionary:
	LapSpy_overlay_io.lap("overlay_io:185")
	var file: Dictionary = portable(overlay)
	LapSpy_overlay_io.lap("overlay_io:186")
	var problem: String = SpaceSchema.file_to_v4(file, overlay.bound_to)
	LapSpy_overlay_io.lap("overlay_io:187")
	return {"file": file, "problem": problem}

static func save_file(overlay: MapOverlay, path: String) -> Error:
	LapSpy_overlay_io.lap("overlay_io:190")
	var written: Dictionary = saved(overlay)
	LapSpy_overlay_io.lap("overlay_io:191")
	if not str(written["problem"]).is_empty():
		LapSpy_overlay_io.lap("overlay_io:192")
		push_error("%s is not saved: %s" % [path, written["problem"]])
		LapSpy_overlay_io.lap("overlay_io:193")
		return ERR_INVALID_DATA
	LapSpy_overlay_io.lap("overlay_io:194")
	var text: String = layout(written["file"])
	LapSpy_overlay_io.lap("overlay_io:195")
	if FileAccess.file_exists(path):
		LapSpy_overlay_io.lap("overlay_io:196")
		var patched: String = patch_layer(FileAccess.get_file_as_string(path), written["file"])
		LapSpy_overlay_io.lap("overlay_io:197")
		if not patched.is_empty():
			LapSpy_overlay_io.lap("overlay_io:198")
			text = patched
	LapSpy_overlay_io.lap("overlay_io:199")
	return AtomicFile.write_text(path, text)

static func patch_layer(text: String, file: Dictionary) -> String:
	LapSpy_overlay_io.lap("overlay_io:202")
	var held: Variant = JSON.parse_string(text)
	LapSpy_overlay_io.lap("overlay_io:203")
	if not held is Dictionary:
		LapSpy_overlay_io.lap("overlay_io:204")
		return ""
	LapSpy_overlay_io.lap("overlay_io:205")
	var old: Dictionary = held
	LapSpy_overlay_io.lap("overlay_io:206")
	for key: Variant in file:
		LapSpy_overlay_io.lap("overlay_io:207")
		var as_section: bool = str(key) in OverlaySchema.GROUPS and file[key] is Dictionary and old.get(key) is Dictionary
		LapSpy_overlay_io.lap("overlay_io:208")
		if not as_section and not (old.has(key) and same(old[key], file[key])):
			LapSpy_overlay_io.lap("overlay_io:209")
			return ""
	LapSpy_overlay_io.lap("overlay_io:210")
	for key: Variant in old:
		LapSpy_overlay_io.lap("overlay_io:211")
		if not file.has(key):
			LapSpy_overlay_io.lap("overlay_io:212")
			return ""
	LapSpy_overlay_io.lap("overlay_io:213")
	var result: String = text
	LapSpy_overlay_io.lap("overlay_io:214")
	for section: String in OverlaySchema.GROUPS:
		LapSpy_overlay_io.lap("overlay_io:215")
		if not file.has(section):
			LapSpy_overlay_io.lap("overlay_io:216")
			continue
		LapSpy_overlay_io.lap("overlay_io:217")
		var was: Dictionary = old[section]
		LapSpy_overlay_io.lap("overlay_io:218")
		var now: Dictionary = file[section]
		LapSpy_overlay_io.lap("overlay_io:219")
		var changed: Dictionary = {}
		LapSpy_overlay_io.lap("overlay_io:220")
		var gone: Array = []
		LapSpy_overlay_io.lap("overlay_io:221")
		for id: Variant in now:
			LapSpy_overlay_io.lap("overlay_io:222")
			if not was.has(id) or not same(was[id], now[id]):
				LapSpy_overlay_io.lap("overlay_io:223")
				changed[id] = now[id]
		LapSpy_overlay_io.lap("overlay_io:224")
		for id: Variant in was:
			LapSpy_overlay_io.lap("overlay_io:225")
			if not now.has(id):
				LapSpy_overlay_io.lap("overlay_io:226")
				gone.append(id)
		LapSpy_overlay_io.lap("overlay_io:227")
		if changed.is_empty() and gone.is_empty():
			LapSpy_overlay_io.lap("overlay_io:228")
			continue
		LapSpy_overlay_io.lap("overlay_io:229")
		result = patch_text(result, section, changed, gone)
		LapSpy_overlay_io.lap("overlay_io:230")
		if result.is_empty():
			LapSpy_overlay_io.lap("overlay_io:231")
			return ""
	LapSpy_overlay_io.lap("overlay_io:232")
	var back: Variant = JSON.parse_string(result)
	LapSpy_overlay_io.lap("overlay_io:233")
	return result if back is Dictionary and same(back, file) else ""

const SPREAD_FIELDS: Array[String] = ["place", "fingerprints", "props", "add", "hand"]

static func layout(file: Dictionary) -> String:
	LapSpy_overlay_io.lap("overlay_io:238")
	var lines: PackedStringArray = []
	LapSpy_overlay_io.lap("overlay_io:239")
	var keys: Array = file.keys()
	LapSpy_overlay_io.lap("overlay_io:240")
	keys.sort()
	LapSpy_overlay_io.lap("overlay_io:241")
	for key: Variant in keys:
		LapSpy_overlay_io.lap("overlay_io:242")
		var value: Variant = file[key]
		LapSpy_overlay_io.lap("overlay_io:243")
		var text: String = layout_section(value, str(key) == "spaces") if str(key) in OverlaySchema.GROUPS and value is Dictionary else inline(value)
		LapSpy_overlay_io.lap("overlay_io:244")
		lines.append("\t%s: %s" % [JSON.stringify(str(key)), text])
	LapSpy_overlay_io.lap("overlay_io:245")
	return "{\n" + ",\n".join(lines) + "\n}\n"

static func layout_section(section: Dictionary, single_lines: bool = false) -> String:
	LapSpy_overlay_io.lap("overlay_io:248")
	if section.is_empty():
		LapSpy_overlay_io.lap("overlay_io:249")
		return "{}"
	LapSpy_overlay_io.lap("overlay_io:250")
	var keys: Array = section.keys()
	LapSpy_overlay_io.lap("overlay_io:251")
	keys.sort()
	LapSpy_overlay_io.lap("overlay_io:252")
	var lines: PackedStringArray = []
	LapSpy_overlay_io.lap("overlay_io:253")
	for key: Variant in keys:
		LapSpy_overlay_io.lap("overlay_io:254")
		var entry: Variant = section[key]
		LapSpy_overlay_io.lap("overlay_io:255")
		var text: String = inline(entry)
		LapSpy_overlay_io.lap("overlay_io:256")
		if entry is Dictionary and not (single_lines and (entry as Dictionary).size() <= 1):
			LapSpy_overlay_io.lap("overlay_io:257")
			text = layout_entry(entry)
		LapSpy_overlay_io.lap("overlay_io:258")
		lines.append("\t\t%s: %s" % [JSON.stringify(str(key)), text])
	LapSpy_overlay_io.lap("overlay_io:259")
	return "{\n" + ",\n".join(lines) + "\n\t}"

static func layout_entry(entry: Dictionary) -> String:
	LapSpy_overlay_io.lap("overlay_io:262")
	if entry.is_empty():
		LapSpy_overlay_io.lap("overlay_io:263")
		return "{}"
	LapSpy_overlay_io.lap("overlay_io:264")
	var fields: Array = entry.keys()
	LapSpy_overlay_io.lap("overlay_io:265")
	fields.sort()
	LapSpy_overlay_io.lap("overlay_io:266")
	var lines: PackedStringArray = []
	LapSpy_overlay_io.lap("overlay_io:267")
	for field: Variant in fields:
		LapSpy_overlay_io.lap("overlay_io:268")
		var value: Variant = entry[field]
		LapSpy_overlay_io.lap("overlay_io:269")
		var text: String = inline(value)
		LapSpy_overlay_io.lap("overlay_io:270")
		if str(field) in SPREAD_FIELDS and value is Dictionary and (value as Dictionary).size() > 1:
			LapSpy_overlay_io.lap("overlay_io:271")
			var keys: Array = (value as Dictionary).keys()
			LapSpy_overlay_io.lap("overlay_io:272")
			keys.sort()
			LapSpy_overlay_io.lap("overlay_io:273")
			var parts: PackedStringArray = []
			LapSpy_overlay_io.lap("overlay_io:274")
			for key: Variant in keys:
				LapSpy_overlay_io.lap("overlay_io:275")
				parts.append("\t\t\t\t%s: %s" % [JSON.stringify(str(key)), inline(value[key])])
			LapSpy_overlay_io.lap("overlay_io:276")
			text = "{\n" + ",\n".join(parts) + "\n\t\t\t}"
		elif str(field) in SPREAD_FIELDS and value is Array and (value as Array).size() > 1:
			LapSpy_overlay_io.lap("overlay_io:278")
			var parts: PackedStringArray = []
			LapSpy_overlay_io.lap("overlay_io:279")
			for item: Variant in value:
				LapSpy_overlay_io.lap("overlay_io:280")
				parts.append("\t\t\t\t" + inline(item))
			LapSpy_overlay_io.lap("overlay_io:281")
			text = "[\n" + ",\n".join(parts) + "\n\t\t\t]"
		LapSpy_overlay_io.lap("overlay_io:282")
		lines.append("\t\t\t%s: %s" % [JSON.stringify(str(field)), text])
	LapSpy_overlay_io.lap("overlay_io:283")
	return "{\n" + ",\n".join(lines) + "\n\t\t}"

static func patch_text(text: String, section: String, entries: Dictionary, removed: Array = []) -> String:
	LapSpy_overlay_io.lap("overlay_io:286")
	var lines: PackedStringArray = text.split("\n")
	LapSpy_overlay_io.lap("overlay_io:287")
	var opening: String = "\t%s: {" % JSON.stringify(section)
	LapSpy_overlay_io.lap("overlay_io:288")
	var start: int = -1
	LapSpy_overlay_io.lap("overlay_io:289")
	for index: int in range(lines.size()):
		LapSpy_overlay_io.lap("overlay_io:290")
		if lines[index].begins_with(opening):
			LapSpy_overlay_io.lap("overlay_io:291")
			start = index
			LapSpy_overlay_io.lap("overlay_io:292")
			break
	LapSpy_overlay_io.lap("overlay_io:293")
	if start < 0:
		LapSpy_overlay_io.lap("overlay_io:294")
		return ""
	LapSpy_overlay_io.lap("overlay_io:295")
	var blocks: Dictionary = {}
	LapSpy_overlay_io.lap("overlay_io:296")
	var end: int = start
	LapSpy_overlay_io.lap("overlay_io:297")
	var closing: String = ""
	LapSpy_overlay_io.lap("overlay_io:298")
	var head: String = lines[start]
	LapSpy_overlay_io.lap("overlay_io:299")
	if head.trim_suffix(",") == opening + "}":
		LapSpy_overlay_io.lap("overlay_io:300")
		closing = "\t}" + ("," if head.ends_with(",") else "")
	else:
		LapSpy_overlay_io.lap("overlay_io:302")
		var id: String = ""
		LapSpy_overlay_io.lap("overlay_io:303")
		end = start + 1
		LapSpy_overlay_io.lap("overlay_io:304")
		while end < lines.size() and not lines[end].begins_with("\t}"):
			LapSpy_overlay_io.lap("overlay_io:305")
			var line: String = lines[end]
			LapSpy_overlay_io.lap("overlay_io:306")
			if line.begins_with("\t\t\""):
				LapSpy_overlay_io.lap("overlay_io:307")
				var cut: int = line.find("\": ")
				LapSpy_overlay_io.lap("overlay_io:308")
				id = str(JSON.parse_string(line.substr(2, cut - 1)))
				LapSpy_overlay_io.lap("overlay_io:309")
				blocks[id] = []
			LapSpy_overlay_io.lap("overlay_io:310")
			if not id.is_empty():
				LapSpy_overlay_io.lap("overlay_io:311")
				(blocks[id] as Array).append(line)
			LapSpy_overlay_io.lap("overlay_io:312")
			end += 1
		LapSpy_overlay_io.lap("overlay_io:313")
		if end >= lines.size():
			LapSpy_overlay_io.lap("overlay_io:314")
			return ""
		LapSpy_overlay_io.lap("overlay_io:315")
		closing = lines[end]
		LapSpy_overlay_io.lap("overlay_io:316")
		for kept: Variant in blocks:
			LapSpy_overlay_io.lap("overlay_io:317")
			var block: Array = blocks[kept]
			LapSpy_overlay_io.lap("overlay_io:318")
			block[block.size() - 1] = block[block.size() - 1].trim_suffix(",")
			LapSpy_overlay_io.lap("overlay_io:319")
			blocks[kept] = "\n".join(PackedStringArray(block))
	LapSpy_overlay_io.lap("overlay_io:320")
	for id: Variant in removed:
		LapSpy_overlay_io.lap("overlay_io:321")
		blocks.erase(str(id))
	LapSpy_overlay_io.lap("overlay_io:322")
	for id: Variant in entries:
		LapSpy_overlay_io.lap("overlay_io:323")
		var entry: Variant = entries[id]
		LapSpy_overlay_io.lap("overlay_io:324")
		var laid: String = inline(entry)
		LapSpy_overlay_io.lap("overlay_io:325")
		if entry is Dictionary and not (section == "spaces" and (entry as Dictionary).size() <= 1):
			LapSpy_overlay_io.lap("overlay_io:326")
			laid = layout_entry(entry)
		LapSpy_overlay_io.lap("overlay_io:327")
		blocks[str(id)] = "\t\t%s: %s" % [JSON.stringify(str(id)), laid]
	LapSpy_overlay_io.lap("overlay_io:328")
	var ids: Array = blocks.keys()
	LapSpy_overlay_io.lap("overlay_io:329")
	ids.sort()
	LapSpy_overlay_io.lap("overlay_io:330")
	var body: PackedStringArray = []
	LapSpy_overlay_io.lap("overlay_io:331")
	for id: Variant in ids:
		LapSpy_overlay_io.lap("overlay_io:332")
		body.append(str(blocks[id]))
	LapSpy_overlay_io.lap("overlay_io:333")
	var result: PackedStringArray = lines.slice(0, start)
	LapSpy_overlay_io.lap("overlay_io:334")
	if body.is_empty():
		LapSpy_overlay_io.lap("overlay_io:335")
		result.append(opening + "}" + ("," if closing.ends_with(",") else ""))
	else:
		LapSpy_overlay_io.lap("overlay_io:337")
		result.append(opening)
		LapSpy_overlay_io.lap("overlay_io:338")
		result.append(",\n".join(body))
		LapSpy_overlay_io.lap("overlay_io:339")
		result.append(closing)
	LapSpy_overlay_io.lap("overlay_io:340")
	result.append_array(lines.slice(end + 1))
	LapSpy_overlay_io.lap("overlay_io:341")
	return "\n".join(result)

static func inline(value: Variant) -> String:
	LapSpy_overlay_io.lap("overlay_io:344")
	if value is Dictionary:
		LapSpy_overlay_io.lap("overlay_io:345")
		var keys: Array = (value as Dictionary).keys()
		LapSpy_overlay_io.lap("overlay_io:346")
		if keys.is_empty():
			LapSpy_overlay_io.lap("overlay_io:347")
			return "{}"
		LapSpy_overlay_io.lap("overlay_io:348")
		keys.sort()
		LapSpy_overlay_io.lap("overlay_io:349")
		var parts: PackedStringArray = []
		LapSpy_overlay_io.lap("overlay_io:350")
		for key: Variant in keys:
			LapSpy_overlay_io.lap("overlay_io:351")
			parts.append("%s: %s" % [JSON.stringify(str(key)), inline(value[key])])
		LapSpy_overlay_io.lap("overlay_io:352")
		return "{" + ", ".join(parts) + "}"
	LapSpy_overlay_io.lap("overlay_io:353")
	if value is Array:
		LapSpy_overlay_io.lap("overlay_io:354")
		var parts: PackedStringArray = []
		LapSpy_overlay_io.lap("overlay_io:355")
		for item: Variant in value:
			LapSpy_overlay_io.lap("overlay_io:356")
			parts.append(inline(item))
		LapSpy_overlay_io.lap("overlay_io:357")
		return "[" + ", ".join(parts) + "]"
	LapSpy_overlay_io.lap("overlay_io:358")
	return JSON.stringify(value)
