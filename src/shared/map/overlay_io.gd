class_name OverlayIO
extends RefCounted

# Reading and writing overlay files: the layers a file is read with, a file read and checked, an old
# schema converted, the layers merged into an overlay, and an overlay written back as the file a hand
# edits -- only what differs from the layers under it, laid out a line for each thing. These were
# MapOverlay's own functions; they moved here as they were (docs/current/architecture.md, "Split files"), the
# instance ones taking the overlay they read into or write from as their first parameter. MapOverlay
# keeps one-line forwarders with the same signatures for one round.
#
# Threads: nothing here keeps state. load_files() writes the overlay it is given, so it runs on whichever
# thread owns that overlay (the loader's for one being built, LayoutPipeline).

## Loads one file, replacing anything already loaded.
static func load_file(overlay: MapOverlay, path: String, catalogue: MapCatalogue) -> bool:
	return load_files(overlay, [path], catalogue)

## The layers the explorer loads for an overlay file: what ships with the project, then the file
## itself, last, as the one being edited. A file that is itself one of the shipped layers is
## edited in its own right rather than loaded twice.
static func stack(edited: String) -> Array[String]:
	var layers: Array[String] = []
	for path: String in MapOverlay.DEFAULTS:
		if path != edited:
			layers.append(path)
	if not edited.is_empty():
		layers.append(edited)
	return layers

## Loads several files in order, each overriding the previous one field by field. The last
## is the file being edited: everything before it becomes `base`, which a save leaves out.
## With `last_is_edited` off every file is base, and edits start from nothing of their own.
##
## The shipped layers are merged once per change of their inputs (PERF.51, OverlayCompiled): where the stack is the
## shipped one, its shipped part is read from the compiled overlay, or compiled by merge_layer() and kept; the rest (a
## user's file, the edited layer) is merged over it here, by the same merge_layer().
static func load_files(overlay: MapOverlay, paths: Array[String], catalogue: MapCatalogue, last_is_edited: bool = true) -> bool:
	var named: Array[String] = []
	for path: String in paths:
		if not path.is_empty():
			named.append(path)
	var state := MergeState.new()
	overlay.warnings.clear()
	overlay.compiled = ""
	var start: int = OverlayCompiled.covered(named, last_is_edited, catalogue, overlay)
	if start > 0:
		var shipped: Array[String] = named.slice(0, start)
		var compiled: Dictionary = OverlayCompiled.take(overlay, shipped, catalogue, OverlayIO.merge_fresh.bind(overlay, shipped, catalogue))
		if compiled.is_empty():
			return false
		state.take(overlay, compiled, catalogue)
	for index: int in range(start, named.size()):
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

## What a load has merged so far: the layers merged (`merged`), the layers under the edited file merged (`under`), the
## files read, the found layer, the keys each layer could not place (OverlayCompiled.note_unplaced()), and for a compile
## the binding table (`table`: OverlayKeys' kinds -> key -> what it was bound to; null for a load).
class MergeState:
	extends RefCounted
	var merged: Dictionary = OverlaySchema.empty()
	var under: Dictionary = OverlaySchema.empty()
	var loaded: Array[String] = []
	var found: Dictionary = {}
	var unplaced: Dictionary = {}
	var table: Variant = null

	## Starts from a compiled overlay (OverlayCompiled.take(), its pack()): every layer of it under the edited file, so
	## `under` and `merged` both hold it, as two copies (an edit of `data` must not reach `base`); each room and space
	## under the id `catalogue` binds its stable key to (OverlayCompiled.bound_id()), with the layers that named it.
	func take(overlay: MapOverlay, compiled: Dictionary, catalogue: MapCatalogue) -> void:
		var built: Dictionary = (compiled.get("top", {}) as Dictionary).duplicate()
		var noted: Dictionary = {}
		for group: String in OverlaySchema.GROUPS:
			var section: Dictionary = {}
			var kept: Dictionary = compiled.get(group, {})
			for key: Variant in kept:
				var id: String = OverlayCompiled.bound_id(group, str(key), catalogue) if group in OverlayCompiled.BOUND_GROUPS else str(key)
				var item: Dictionary = kept[key]
				section[id] = item["entry"]
				var layers: PackedInt32Array = item.get("layers", PackedInt32Array())
				if not layers.is_empty():
					(noted.get_or_add(group, {}) as Dictionary)[id] = layers
			built[group] = section
		under = built
		merged = under.duplicate(true)
		found = compiled.get("found", {})
		loaded.assign(compiled.get("loaded", []))
		unplaced = compiled.get("unplaced", {})
		overlay.warnings.assign(compiled.get("warnings", []))
		overlay.provenance_index = noted
		overlay.provenance_paths.assign(compiled.get("provenance_paths", []))

## The shipped layers merged fresh, with the binding table (OverlayCompiled.take()'s `fresh`): merge_layer() over each,
## into one merged copy. Null with overlay.error where a layer cannot be read.
static func merge_fresh(overlay: MapOverlay, layers: Array[String], catalogue: MapCatalogue) -> MergeState:
	var state := MergeState.new()
	state.table = {}
	for index: int in range(layers.size()):
		if not merge_layer(overlay, state, layers[index], index, catalogue, false, false):
			return null
	return state

## Reads one layer (read_file()), binds its keys to the map and lays it over `state.merged`; over `state.under` too
## where `into_under`, and where `edited` (the edited file) its own notes (`_comment`) go into `merged`, for a save. The
## one merge of a layer (PERF.51): a load and the compile both run it. False, with overlay.error, where it cannot be read.
## `clock`, where a Dictionary (tools/overlay_split_probe.gd), is given the microseconds of each part: "read_file", "bind",
## "note", "merge", "merge_under".
static func merge_layer(overlay: MapOverlay, state: MergeState, path: String, index: int, catalogue: MapCatalogue,
		into_under: bool, edited: bool, clock: Variant = null) -> bool:
	var timed: bool = clock is Dictionary
	var at: int = Time.get_ticks_usec() if timed else 0
	var candidate: Dictionary = read_file(overlay, path)
	if timed:
		at = _lap(clock, "read_file", at)
	if candidate.is_empty():
		return false
	# Where the layer's keys were written decides whether its `mm:` keys bind (FIX.941): the one place a layer's source is said.
	var source: RoomKey.Source = key_source(path)
	# The found layer is kept apart, never merged (MapOverlay.found): a rule's word and a hand's stay told apart.
	if FoundLayer.is_found(candidate):
		OverlayKeys.bind_found(candidate, catalogue, state.table, source)
		if catalogue != null:
			OverlayCompiled.note_unplaced(state.unplaced, path, candidate)
		if timed:
			_lap(clock, "bind", at)
		state.found = candidate
		state.loaded.append(path)
		return true
	OverlayKeys.bind_rooms(candidate, catalogue, state.table, source)
	OverlayKeys.bind_spaces(candidate, catalogue, state.table, source)
	if catalogue != null:
		OverlayCompiled.note_unplaced(state.unplaced, path, candidate)
	if timed:
		at = _lap(clock, "bind", at)
	if into_under:
		MapOverlay.layer(state.under, candidate)
		if timed:
			at = _lap(clock, "merge_under", at)
	elif edited:
		# The edited file's own notes (`_comment`) go back into it with a save (portable()).
		for key: Variant in candidate:
			if str(key).begins_with("_"):
				state.merged[key] = candidate[key]
	# FEAT.26: which layer names which room, so the room details window can say where each value came from.
	overlay.note_layer(path, index, candidate)
	if timed:
		at = _lap(clock, "note", at)
	MapOverlay.layer(state.merged, candidate)
	if timed:
		_lap(clock, "merge", at)
	state.loaded.append(path)
	return true

## Where layer `path`'s room keys were written (FIX.941, ADR 0255 addendum; RoomKey.Source): a shipped layer
## (MapOverlay.DEFAULTS) is SHIPPED, its `mm:` keys of data/world/map_lineage.json's lineage, bound only on a map of it;
## any other file (a test's own layers, a user's file) is OWN, of the map it is loaded on, its `mm:` keys bound there. Every
## binding of a layer's keys asks here (merge_layer(), OverlayProvenance.read_layer()).
static func key_source(path: String) -> RoomKey.Source:
	return RoomKey.Source.SHIPPED if path in MapOverlay.DEFAULTS else RoomKey.Source.OWN

## Adds the microseconds since `since` to `clock[part]`; the time now.
static func _lap(clock: Dictionary, part: String, since: int) -> int:
	var now: int = Time.get_ticks_usec()
	clock[part] = int(clock.get(part, 0)) + now - since
	return now

## One layer file as a load holds it, checked: {} with overlay.error where it cannot be used. A layer of schema 3 or
## older has its spaces and room lines read into schema 4 once (SpaceSchema.spaces_from_v3(), rooms_from_v3()), what it
## cannot say warned of.
static func read_file(overlay: MapOverlay, path: String) -> Dictionary:
	var parsed: Variant = JsonFile.read_quiet(path)
	if not parsed is Dictionary:
		overlay.error = "Invalid overlay JSON: " + path
		return {}
	var candidate: Dictionary = parsed
	var schema: int = int(candidate.get("schema", candidate.get("schema_version", 0)))
	# A found layer (its `found` header) is checked as one: its spaces name the rules' own rules and fields; one of schema 4
	# (FEAT.83's rekey) is read back into the rules' shape by SpaceRulesLoad.as_rules().
	var found_layer: bool = FoundLayer.is_found(candidate)
	if schema == 1:
		candidate = migrate_v1(overlay, candidate, path)
	elif schema == 2:
		convert_v2(candidate)
	elif schema == OverlaySchema.SCHEMA and not found_layer:
		# A hand's layer of schema 4 (FEAT.83 step 3): held as written.
		var problem: String = SpaceSchema.file_from_v4(candidate)
		if not problem.is_empty():
			overlay.error = "%s (%s)" % [problem, path]
			return {}
	elif schema != OverlaySchema.SCHEMA_V3 and not (found_layer and schema == OverlaySchema.SCHEMA):
		overlay.error = "Expected overlay schema %d in %s" % [OverlaySchema.SCHEMA_V3, path]
		return {}
	# A layer written before the rekey names its spaces by the ids they had then: read under the ids they have now.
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
	# The props layer holds an entry for every room its bake saw, an empty list included; a room with nothing baked is a room
	# with no entry as far as a load is concerned (OverlaySchema.PROPS_LAYER), so those lines are not merged.
	if path.get_file() == OverlaySchema.PROPS_LAYER.get_file():	# by name: the found refresh reads a copy of the layers from a folder of its own
		var rooms: Dictionary = candidate.get("rooms", {})
		for key: String in rooms.keys():
			var entry: Dictionary = rooms[key]
			if entry.size() == 1 and entry.get("baked_props") is Array and (entry["baked_props"] as Array).is_empty():
				rooms.erase(key)
	return candidate

## Converts a schema-2 file to schema 3 in place and returns how many rooms' lines it changed. In schema 2 a
## room's `at` was its cell and a `size` grew the room east and north from it; in schema 3 `at` is the
## rectangle's centre. So a sized room's `at` gains (size - 1) / 2 on x and y where its position and its size
## count in the same frame, which keeps the rectangle where it was. A size with no position of its own frame in
## the entry -- the room stands on the cell its frame's layout gives it, or its position was made in another
## frame, or in another layer -- keeps growing from that cell: it is marked `"grow": "ne"`, which MapLayout reads
## as schema 2 read it (MapLayout.hand_shift()). Nothing else changes. Also what `geo rekey` runs on a file.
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

## A number as a file writes it: a whole number where it is one, else the float to a thousandth.
static func whole_or_float(value: float) -> Variant:
	var snapped: float = snappedf(value, 0.001)
	return roundi(snapped) if is_equal_approx(snapped, roundf(snapped)) else snapped

## Schema 1 keyed rooms by "mume:<server id>" or a key by the map file's hash and called the
## terrain section "profiles". Those room keys cannot be rewritten without the catalogue,
## so they are dropped with a warning rather than silently mismapped onto map-file ids.
static func migrate_v1(overlay: MapOverlay, candidate: Dictionary, path: String) -> Dictionary:
	var result: Dictionary = OverlaySchema.empty()
	result["terrain"] = candidate.get("profiles", {}).duplicate(true)
	var rooms: Dictionary = candidate.get("rooms", {})
	if not rooms.is_empty():
		overlay.warnings.append("Dropped %d schema-1 room overrides from %s: they were keyed by server id."
			% [rooms.size(), path.get_file()])
	return result

## The data as a file holds it: what the edited file says, which is whatever differs from the
## layers under it, with rooms keyed by the game's own id wherever one is known, since that is
## what survives a reimport and means the same room in another map. A room of the map the files
## were read against that has none is keyed by its fingerprint (stable_key()), and so is every room
## a space names and the room key a space's id or a frame embeds. A room with a MUME id that the
## entry does not record keeps the map file's id, and a `mume:` or `fp:` room this map lacks is
## passed through.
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
			# The id the entry was written against travels with anything said about the room,
			# whichever layer recorded it, and decides the key the room is written under.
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

## The fields of `entry` that `under` does not already say, as a patch that recreates the
## entry when laid over it. The keyed fields are compared key by key, as they are merged. A space's
## "auto" (AUTO) is written only over a layer that says the field: over one that does not, the field is
## unsaid either way.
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

## Equality as a file means it: numbers by value whichever way they were written, containers
## by what they hold.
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

## The edited layer as its file says it (portable()) in overlay schema 4 (FEAT.83, SpaceSchema.file_to_v4()): the shape
## the files keep since the rekey, the shipped hand layer's too, its spaces as held. {"file", "problem"}: "" or why it
## cannot be written.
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

## The text of a layer file with `file` (the layer as it is to be) in place of what it holds, by patch_text(): only the entries that
## differ are set or removed, in their sorted place, and every other line stays as the file has it (a shipped layer keeps its own
## numbers, 162.0 not 162, and a hand's line breaks). The one writer of an existing layer (ARCH.30). "" where it cannot be done
## line by line (a file laid out differently, a top-level value or section that differs, a result that does not read back as
## `file`): the caller writes layout(file) whole then.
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

## Fields written one entry to a line: a room's placements, its fingerprints, and its lists of
## props. Anything else about an entry is short enough to share the line with its name.
const SPREAD_FIELDS: Array[String] = ["place", "fingerprints", "props", "add", "hand"]

## An overlay as its file is laid out: a line for each thing in it.
##
## Each section, each entry and each field of an entry starts a line of its own, and so does each
## placement and each prop in a room's lists, while whatever is inside one of those stays on its
## line. Moving one prop then changes one line, which is what a diff of a hand-curated file should
## show; the writer's own layout gave every number a line and a room thirty of them. Keys are
## sorted, so saving twice writes the same file. It is still plain JSON, and reads and edits by
## hand as before.
static func layout(file: Dictionary) -> String:
	var lines: PackedStringArray = []
	var keys: Array = file.keys()
	keys.sort()
	for key: Variant in keys:
		var value: Variant = file[key]
		var text: String = layout_section(value, str(key) == "spaces") if str(key) in OverlaySchema.GROUPS and value is Dictionary else inline(value)
		lines.append("\t%s: %s" % [JSON.stringify(str(key)), text])
	return "{\n" + ",\n".join(lines) + "\n}\n"

## One section, an entry to a line and each field of an entry on a line of its own. In `spaces` an
## entry that says one thing is kept on its own line whole, `"bree": {"display": "portal"}`: that is
## what a hand's change to a space the rules found usually is, and deleting the line reverts it.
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

## A layer's text (as layout() lays a layer out) with the entries of one `section` ({id: entry}) set, each as layout_section()
## writes an entry (in `spaces` one that says one thing stays on its own line whole), in its sorted place, and every other
## line kept exactly as it was: a shipped layer written with its own numbers (162.0, not 162) would change if the whole
## layer were written again. The one patcher of a layer's text (ARCH.30; patch_layer() and `found reject` use it); `removed` ids are
## taken out. "" where the text has no such section laid out so.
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

## A value on one line, keys sorted, with a space after each separator.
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
