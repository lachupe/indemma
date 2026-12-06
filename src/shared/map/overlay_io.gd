class_name OverlayIO
extends RefCounted


static func load_file(overlay: MapOverlay, path: String, catalogue: MapCatalogue) -> bool:
	return load_files(overlay, [path], catalogue)

static func stack(edited: String) -> Array[String]:
	var layers: Array[String] = []
	for path: String in MapOverlay.DEFAULTS:
		if path != edited:
			layers.append(path)
	if not edited.is_empty():
		layers.append(edited)
	return layers

static func load_files(overlay: MapOverlay, paths: Array[String], catalogue: MapCatalogue, last_is_edited: bool = true) -> bool:
	var named: Array[String] = []
	for path: String in paths:
		if not path.is_empty():
			named.append(path)
	var state := MergeState.new()
	overlay.warnings.clear()
	overlay.compiled = ""
	for index: int in range(named.size()):
		var into_under: bool = index < named.size() - 1 or not last_is_edited
		if not merge_layer(overlay, state, named[index], index, catalogue, into_under, not into_under):
			return false
	overlay.data = state.merged
	overlay.base = state.under
	overlay.sources = state.loaded
	overlay.found = state.found
	overlay.unplaced = state.unplaced
	overlay.found_land = FoundLayer.read_land(catalogue) if not state.found.is_empty() else {}
	overlay.bound_to = catalogue
	overlay.forget_resolved()
	OverlayKeys.revalidate(overlay, catalogue)
	return true

class MergeState:
	extends RefCounted
	var merged: Dictionary = OverlaySchema.empty()
	var under: Dictionary = OverlaySchema.empty()
	var loaded: Array[String] = []
	var found: Dictionary = {}
	var unplaced: Dictionary = {}

static func merge_layer(overlay: MapOverlay, state: MergeState, path: String, index: int, catalogue: MapCatalogue,
		into_under: bool, edited: bool, clock: Variant = null) -> bool:
	var timed: bool = clock is Dictionary
	var at: int = Time.get_ticks_usec() if timed else 0
	var candidate: Dictionary = read_file(overlay, path)
	if timed:
		at = _lap(clock, "read_file", at)
	if candidate.is_empty():
		return false
	var source: RoomKey.Source = key_source(path)
	if FoundLayer.is_found(candidate):
		OverlayKeys.bind_found(candidate, catalogue, null, source)
		if catalogue != null:
			OverlayCompiled.note_unplaced(state.unplaced, path, candidate)
		if timed:
			_lap(clock, "bind", at)
		state.found = candidate
		state.loaded.append(path)
		return true
	OverlayKeys.bind_rooms(candidate, catalogue, null, source)
	OverlayKeys.bind_spaces(candidate, catalogue, null, source)
	if catalogue != null:
		OverlayCompiled.note_unplaced(state.unplaced, path, candidate)
	if timed:
		at = _lap(clock, "bind", at)
	if into_under:
		MapOverlay.layer(state.under, candidate)
		if timed:
			at = _lap(clock, "merge_under", at)
	elif edited:
		for key: Variant in candidate:
			if str(key).begins_with("_"):
				state.merged[key] = candidate[key]
	overlay.note_layer(path, index, candidate)
	if timed:
		at = _lap(clock, "note", at)
	MapOverlay.layer(state.merged, candidate)
	if timed:
		_lap(clock, "merge", at)
	state.loaded.append(path)
	return true

static func key_source(path: String) -> RoomKey.Source:
	return RoomKey.Source.SHIPPED if path in MapOverlay.DEFAULTS else RoomKey.Source.OWN

static func _lap(clock: Dictionary, part: String, since: int) -> int:
	var now: int = Time.get_ticks_usec()
	clock[part] = int(clock.get(part, 0)) + now - since
	return now

static func read_file(overlay: MapOverlay, path: String) -> Dictionary:
	var parsed: Variant = JsonFile.read_quiet(path)
	if not parsed is Dictionary:
		overlay.error = "Invalid overlay JSON: " + path
		return {}
	var candidate: Dictionary = parsed
	var schema: int = int(candidate.get("schema", candidate.get("schema_version", 0)))
	var found_layer: bool = FoundLayer.is_found(candidate)
	if schema == 1:
		candidate = migrate_v1(overlay, candidate, path)
	elif schema == 2:
		convert_v2(candidate)
	elif schema == OverlaySchema.SCHEMA and not found_layer:
		var problem: String = SpaceSchema.file_from_v4(candidate)
		if not problem.is_empty():
			overlay.error = "%s (%s)" % [problem, path]
			return {}
	elif schema != OverlaySchema.SCHEMA_V3 and not (found_layer and schema == OverlaySchema.SCHEMA):
		overlay.error = "Expected overlay schema %d in %s" % [OverlaySchema.SCHEMA_V3, path]
		return {}
	if schema < OverlaySchema.SCHEMA and not found_layer:
		SpaceSchema.translate_ids(candidate, overlay.space_ids if overlay.space_ids is Dictionary else SpaceSchema.table())
		for warning: String in SpaceSchema.spaces_from_v3(candidate) + SpaceSchema.rooms_from_v3(candidate):
			overlay.warnings.append("%s (%s, schema %d, read as schema %d)" % [warning, path.get_file(), schema, OverlaySchema.SCHEMA])
	if candidate.get("world") != "mume":
		overlay.error = "Overlay is not for the mume world: " + path
		return {}
	if found_layer:
		var problem: String = FoundLayer.validate(candidate)
		if not problem.is_empty():
			overlay.error = "%s (%s)" % [problem, path]
			return {}
		return candidate
	for group: String in OverlaySchema.GROUPS:
		var section: Variant = candidate.get(group, {})
		if not section is Dictionary:
			overlay.error = "Overlay section '%s' must be an object in %s" % [group, path]
			return {}
		for key: String in section:
			var patch: Variant = section[key]
			if not patch is Dictionary:
				overlay.error = "Overlay entry %s/%s must be an object in %s" % [group, key, path]
				return {}
			var reason: String = OverlaySchema.space_error(patch) if group == "spaces" else OverlaySchema.patch_error(patch)
			if not reason.is_empty():
				overlay.error = "%s in %s/%s (%s)" % [reason, group, key, path]
				return {}
			if group == "terrain" and not key in OverlaySchema.TERRAINS:
				overlay.error = "Unknown terrain '%s' in %s" % [key, path]
				return {}
	if path.get_file() == OverlaySchema.PROPS_LAYER.get_file():
		var rooms: Dictionary = candidate.get("rooms", {})
		for key: String in rooms.keys():
			var entry: Dictionary = rooms[key]
			if entry.size() == 1 and entry.get("baked_props") is Array and (entry["baked_props"] as Array).is_empty():
				rooms.erase(key)
	return candidate

static func convert_v2(candidate: Dictionary) -> int:
	var changed: int = 0
	var rooms: Variant = candidate.get("rooms", {})
	if rooms is Dictionary:
		for key: Variant in rooms:
			var entry: Variant = rooms[key]
			if not entry is Dictionary:
				continue
			var size: Variant = (entry as Dictionary).get("size")
			if not size is Dictionary or not (size as Dictionary).get("cells") is Array or ((size as Dictionary)["cells"] as Array).size() != 2:
				continue
			var cells: Array = size["cells"]
			if not OverlaySchema.finite_number(cells[0]) or not OverlaySchema.finite_number(cells[1]):
				continue
			var shift := Vector2((float(cells[0]) - 1.0) * 0.5, (float(cells[1]) - 1.0) * 0.5)
			if shift == Vector2.ZERO:
				continue
			var position: Variant = (entry as Dictionary).get("position")
			if position is Dictionary and (position as Dictionary).get("at") is Array and ((position as Dictionary)["at"] as Array).size() >= 2 \
					and str((position as Dictionary).get("frame", "")) == str((size as Dictionary).get("frame", "")) \
					and OverlaySchema.finite_number(position["at"][0]) and OverlaySchema.finite_number(position["at"][1]):
				var at: Array = (position["at"] as Array).duplicate()
				at[0] = whole_or_float(float(at[0]) + shift.x)
				at[1] = whole_or_float(float(at[1]) + shift.y)
				position["at"] = at
			else:
				size["grow"] = "ne"
			changed += 1
	candidate["schema"] = OverlaySchema.SCHEMA_V3
	return changed

static func whole_or_float(value: float) -> Variant:
	var snapped: float = snappedf(value, 0.001)
	return roundi(snapped) if is_equal_approx(snapped, roundf(snapped)) else snapped

static func migrate_v1(overlay: MapOverlay, candidate: Dictionary, path: String) -> Dictionary:
	var result: Dictionary = OverlaySchema.empty()
	result["terrain"] = candidate.get("profiles", {}).duplicate(true)
	var rooms: Dictionary = candidate.get("rooms", {})
	if not rooms.is_empty():
		overlay.warnings.append("Dropped %d schema-1 room overrides from %s: they were keyed by server id."
			% [rooms.size(), path.get_file()])
	return result

static func portable(overlay: MapOverlay) -> Dictionary:
	var data: Dictionary = overlay.data
	var base: Dictionary = overlay.base
	var bound_to: MapCatalogue = overlay.bound_to
	var result: Dictionary = OverlaySchema.empty()
	for key: String in data:
		if not key in OverlaySchema.GROUPS:
			result[key] = data[key]
	var translate: Callable = func(room: String) -> String: return OverlayKeys.portable_key(room, bound_to)
	for group: String in OverlaySchema.GROUPS:
		var section: Dictionary = result[group]
		for key: String in data.get(group, {}):
			var entry: Dictionary = data[group][key]
			var changed: Dictionary = difference(entry, base.get(group, {}).get(key, {}))
			changed.erase("server_id")
			if changed.is_empty():
				continue
			if group == "spaces":
				var written: Dictionary = OverlayKeys.space_keys(changed, translate)
				if written.get("parent") is String and not str(written["parent"]).is_empty():
					written["parent"] = OverlayKeys.portable_space_id(str(written["parent"]), bound_to)
				section[OverlayKeys.portable_space_id(key, bound_to)] = written
				continue
			if group != "rooms":
				section[key] = changed
				continue
			changed = OverlayKeys.portable_frames(changed, bound_to)
			var server: String = str(entry.get("server_id", ""))
			if key.begins_with(OverlayKeys.SERVER_PREFIX):
				if not server.is_empty():
					changed["server_id"] = server
				section[key] = changed
			elif server.is_empty():
				section[OverlayKeys.portable_key(key, bound_to)] = changed
			else:
				section[OverlayKeys.SERVER_PREFIX + server] = changed
	return result

static func difference(entry: Dictionary, under: Dictionary) -> Dictionary:
	var changed: Dictionary = {}
	for field: String in entry:
		if field in OverlaySchema.AUTO_FIELDS and entry[field] is String and entry[field] == OverlaySchema.AUTO and not under.has(field):
			continue
		if field in OverlaySchema.KEYED_FIELDS:
			var keys: Dictionary = {}
			var below: Dictionary = under.get(field, {})
			for key: String in entry[field]:
				if not below.has(key) or not same(below[key], entry[field][key]):
					keys[key] = (entry[field][key] as Variant)
			if not keys.is_empty():
				changed[field] = keys.duplicate(true)
		elif not under.has(field) or not same(entry[field], under[field]):
			var value: Variant = entry[field]
			changed[field] = value.duplicate(true) if (value is Array or value is Dictionary) else value
	return changed

static func same(a: Variant, b: Variant) -> bool:
	if (a is int or a is float) and (b is int or b is float):
		return is_equal_approx(float(a), float(b))
	if a is Array and b is Array:
		if (a as Array).size() != (b as Array).size():
			return false
		for i: int in range((a as Array).size()):
			if not same(a[i], b[i]):
				return false
		return true
	if a is Dictionary and b is Dictionary:
		if (a as Dictionary).size() != (b as Dictionary).size():
			return false
		for key: Variant in a:
			if not (b as Dictionary).has(key) or not same(a[key], b[key]):
				return false
		return true
	return typeof(a) == typeof(b) and a == b

static func saved(overlay: MapOverlay) -> Dictionary:
	var file: Dictionary = portable(overlay)
	var problem: String = SpaceSchema.file_to_v4(file, overlay.bound_to)
	return {"file": file, "problem": problem}

static func save_file(overlay: MapOverlay, path: String) -> Error:
	var written: Dictionary = saved(overlay)
	if not str(written["problem"]).is_empty():
		push_error("%s is not saved: %s" % [path, written["problem"]])
		return ERR_INVALID_DATA
	var text: String = layout(written["file"])
	if FileAccess.file_exists(path):
		var patched: String = patch_layer(FileAccess.get_file_as_string(path), written["file"])
		if not patched.is_empty():
			text = patched
	return AtomicFile.write_text(path, text)

static func patch_layer(text: String, file: Dictionary) -> String:
	var held: Variant = JSON.parse_string(text)
	if not held is Dictionary:
		return ""
	var old: Dictionary = held
	for key: Variant in file:
		var as_section: bool = str(key) in OverlaySchema.GROUPS and file[key] is Dictionary and old.get(key) is Dictionary
		if not as_section and not (old.has(key) and same(old[key], file[key])):
			return ""
	for key: Variant in old:
		if not file.has(key):
			return ""
	var result: String = text
	for section: String in OverlaySchema.GROUPS:
		if not file.has(section):
			continue
		var was: Dictionary = old[section]
		var now: Dictionary = file[section]
		var changed: Dictionary = {}
		var gone: Array = []
		for id: Variant in now:
			if not was.has(id) or not same(was[id], now[id]):
				changed[id] = now[id]
		for id: Variant in was:
			if not now.has(id):
				gone.append(id)
		if changed.is_empty() and gone.is_empty():
			continue
		result = patch_text(result, section, changed, gone)
		if result.is_empty():
			return ""
	var back: Variant = JSON.parse_string(result)
	return result if back is Dictionary and same(back, file) else ""

const SPREAD_FIELDS: Array[String] = ["place", "fingerprints", "props", "add", "hand"]

static func layout(file: Dictionary) -> String:
	var lines: PackedStringArray = []
	var keys: Array = file.keys()
	keys.sort()
	for key: Variant in keys:
		var value: Variant = file[key]
		var text: String = layout_section(value, str(key) == "spaces") if str(key) in OverlaySchema.GROUPS and value is Dictionary else inline(value)
		lines.append("\t%s: %s" % [JSON.stringify(str(key)), text])
	return "{\n" + ",\n".join(lines) + "\n}\n"

static func layout_section(section: Dictionary, single_lines: bool = false) -> String:
	if section.is_empty():
		return "{}"
	var keys: Array = section.keys()
	keys.sort()
	var lines: PackedStringArray = []
	for key: Variant in keys:
		var entry: Variant = section[key]
		var text: String = inline(entry)
		if entry is Dictionary and not (single_lines and (entry as Dictionary).size() <= 1):
			text = layout_entry(entry)
		lines.append("\t\t%s: %s" % [JSON.stringify(str(key)), text])
	return "{\n" + ",\n".join(lines) + "\n\t}"

static func layout_entry(entry: Dictionary) -> String:
	if entry.is_empty():
		return "{}"
	var fields: Array = entry.keys()
	fields.sort()
	var lines: PackedStringArray = []
	for field: Variant in fields:
		var value: Variant = entry[field]
		var text: String = inline(value)
		if str(field) in SPREAD_FIELDS and value is Dictionary and (value as Dictionary).size() > 1:
			var keys: Array = (value as Dictionary).keys()
			keys.sort()
			var parts: PackedStringArray = []
			for key: Variant in keys:
				parts.append("\t\t\t\t%s: %s" % [JSON.stringify(str(key)), inline(value[key])])
			text = "{\n" + ",\n".join(parts) + "\n\t\t\t}"
		elif str(field) in SPREAD_FIELDS and value is Array and (value as Array).size() > 1:
			var parts: PackedStringArray = []
			for item: Variant in value:
				parts.append("\t\t\t\t" + inline(item))
			text = "[\n" + ",\n".join(parts) + "\n\t\t\t]"
		lines.append("\t\t\t%s: %s" % [JSON.stringify(str(field)), text])
	return "{\n" + ",\n".join(lines) + "\n\t\t}"

static func patch_text(text: String, section: String, entries: Dictionary, removed: Array = []) -> String:
	var lines: PackedStringArray = text.split("\n")
	var opening: String = "\t%s: {" % JSON.stringify(section)
	var start: int = -1
	for index: int in range(lines.size()):
		if lines[index].begins_with(opening):
			start = index
			break
	if start < 0:
		return ""
	var blocks: Dictionary = {}
	var end: int = start
	var closing: String = ""
	var head: String = lines[start]
	if head.trim_suffix(",") == opening + "}":
		closing = "\t}" + ("," if head.ends_with(",") else "")
	else:
		var id: String = ""
		end = start + 1
		while end < lines.size() and not lines[end].begins_with("\t}"):
			var line: String = lines[end]
			if line.begins_with("\t\t\""):
				var cut: int = line.find("\": ")
				id = str(JSON.parse_string(line.substr(2, cut - 1)))
				blocks[id] = []
			if not id.is_empty():
				(blocks[id] as Array).append(line)
			end += 1
		if end >= lines.size():
			return ""
		closing = lines[end]
		for kept: Variant in blocks:
			var block: Array = blocks[kept]
			block[block.size() - 1] = block[block.size() - 1].trim_suffix(",")
			blocks[kept] = "\n".join(PackedStringArray(block))
	for id: Variant in removed:
		blocks.erase(str(id))
	for id: Variant in entries:
		var entry: Variant = entries[id]
		var laid: String = inline(entry)
		if entry is Dictionary and not (section == "spaces" and (entry as Dictionary).size() <= 1):
			laid = layout_entry(entry)
		blocks[str(id)] = "\t\t%s: %s" % [JSON.stringify(str(id)), laid]
	var ids: Array = blocks.keys()
	ids.sort()
	var body: PackedStringArray = []
	for id: Variant in ids:
		body.append(str(blocks[id]))
	var result: PackedStringArray = lines.slice(0, start)
	if body.is_empty():
		result.append(opening + "}" + ("," if closing.ends_with(",") else ""))
	else:
		result.append(opening)
		result.append(",\n".join(body))
		result.append(closing)
	result.append_array(lines.slice(end + 1))
	return "\n".join(result)

static func inline(value: Variant) -> String:
	if value is Dictionary:
		var keys: Array = (value as Dictionary).keys()
		if keys.is_empty():
			return "{}"
		keys.sort()
		var parts: PackedStringArray = []
		for key: Variant in keys:
			parts.append("%s: %s" % [JSON.stringify(str(key)), inline(value[key])])
		return "{" + ", ".join(parts) + "}"
	if value is Array:
		var parts: PackedStringArray = []
		for item: Variant in value:
			parts.append(inline(item))
		return "[" + ", ".join(parts) + "]"
	return JSON.stringify(value)
