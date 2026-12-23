class_name OverlayProvenance
extends RefCounted

# Where each value of an overlay entry came from, and why that source won (FEAT.26; the user, 2026-10-13: "i want
# source of the final data and why this source was picked"). MapOverlay.field_sources() and resolved_sources() answer
# through here, for the room details window.
#
# What is recorded, and when. While the layers are merged (OverlayMerge.load_files()), MapOverlay.note_layer() keeps for
# each entry only the load-order indices of the layers that name it: `MapOverlay.provenance_index[group][key]` is a
# PackedInt32Array of indices into `MapOverlay.sources`. No value is kept. The values are read back on demand, when a
# developer opens one room's details, from those layers' files alone (read_file() and the same key binding as a load),
# so the merged data costs nothing more to hold. An overlay whose layers were not noted at load (one loaded before the
# hook was wired, a snapshot()) is indexed here on first use by reading every source once (index()).
#
# The merge rules being described, as MapOverlay.layer() and merge_patch() apply them -- nothing here changes them:
#   - Layers are merged in load order (MapOverlay.DEFAULTS, then the edited file, which is last). The found layer is
#     read with them but never merged (MapOverlay.found), so it is never a source here.
#   - A plain field (`note`, `masonry`, `add`, `position`, ...) is REPLACED whole by a later layer that
#     states it: lists are not appended and dictionaries are not deep-merged. One layer wins; the others are listed
#     as overridden.
#   - The keyed fields (OverlaySchema.KEYED_FIELDS: boundaries, door_leaves, side_kinds, place, fingerprints, anchor,
#     footprint) are merged one level deep, key by key. They are reported per key, as "<field>.<key>" (for example
#     "boundaries.north"), each with exactly one winner: the field's final value is those winners together.
#   - A file naming one room under two keys (mume:, map id, fp:) is merged into one entry when it is read
#     (OverlayKeys.bind_rooms()); that file is one source here.
#   - Whatever the merged entry in memory holds that no file says (an edit not saved yet, a frame re-pointed by
#     OverlayKeys.repoint_frame()) is reported as the source "unsaved edit", which wins.
# resolve() adds four stages, each over the one before it, the same way: terrain default < region < derived (the room's
# words, a forest's variant) < room entry; and then its own rules (masonry from the readings' materials, cut rock,
# street floors, an area's culture, the wall kit), which are reported as the source "rule".

const UNSAVED: String = "unsaved edit"
const RULE: String = "rule"
const STAGES: Array[String] = ["terrain default", "region", "derived", "room"]

## Why resolve() set a key by a rule of its own, by the key.
const RULE_WHY: Dictionary[String, String] = {
	"masonry": "resolve() rule: one owner, MasonryRule.of(): the readings, the uncut words, the complex's verdict and the cut rock (FIX.803)",
	"hewn": "resolve() rule: masonry `hewn` is cut rock (WallKitRule.MASONRY_KITS)",
	"culture": "resolve() rule: who built the room, PlacePeople alone (data/world/people.json, bake/inputs/folk.py)",
	"dressing": "resolve() rule: one dressing per complex, the room's verdict and why (ComplexRule.verdict)",
	"materials": "resolve() rule: a complex's room takes the complex's stone and paving, or the natural rock (ComplexRule.lay)",
	"wall_kit": "resolve() rule: the wall kit from culture, state, masonry and roof (WallKitRule.kit_for)",
}

## Notes which entries one layer names: `index` is its place in the load order (MapOverlay.sources), `candidate` the
## file as read and bound. Index 0 starts a new load.
static func note(overlay: MapOverlay, path: String, index: int, candidate: Dictionary) -> void:
	if index == 0 or overlay.provenance_paths.size() > index:
		overlay.provenance_index.clear()
		overlay.provenance_paths.clear()
	while overlay.provenance_paths.size() <= index:
		overlay.provenance_paths.append("")
	overlay.provenance_paths[index] = path
	for group: String in OverlaySchema.GROUPS:
		var section: Variant = candidate.get(group, {})
		if not section is Dictionary or (section as Dictionary).is_empty():
			continue
		if not overlay.provenance_index.has(group):
			overlay.provenance_index[group] = {}
		var keys: Dictionary = overlay.provenance_index[group]
		for key: Variant in section:
			var at: PackedInt32Array = keys.get(key, PackedInt32Array())
			at.append(index)
			keys[key] = at

## Whether the noted indices still describe `overlay.sources` (a found layer is read but never noted).
static func noted_current(overlay: MapOverlay) -> bool:
	if overlay.provenance_paths.is_empty() and not overlay.sources.is_empty():
		return false
	if overlay.provenance_paths.size() > overlay.sources.size():
		return false
	for index: int in range(overlay.provenance_paths.size()):
		var path: String = overlay.provenance_paths[index]
		if not path.is_empty() and path != overlay.sources[index]:
			return false
	return true

## Indexes every source by reading it once: for an overlay whose load did not note its layers.
static func index(overlay: MapOverlay) -> void:
	overlay.provenance_index.clear()
	overlay.provenance_paths.clear()
	for at: int in range(overlay.sources.size()):
		var candidate: Dictionary = read_layer(overlay, overlay.sources[at])
		if not candidate.is_empty():
			note(overlay, overlay.sources[at], at, candidate)

## One layer's file, read and bound as a load reads it, or {} for a found layer or one that no longer reads.
static func read_layer(overlay: MapOverlay, path: String) -> Dictionary:
	var sink := MapOverlay.new()
	var candidate: Dictionary = OverlayIO.read_file(sink, path)
	if candidate.is_empty() or OverlaySchema.is_found(candidate):
		return {}
	OverlayKeys.bind_rooms(candidate, overlay.bound_to, null, OverlayIO.key_source(path))
	OverlayKeys.bind_spaces(candidate, overlay.bound_to, null, OverlayIO.key_source(path))
	return candidate

## What each layer naming `group`/`key` says of it, in load order: [{"layer", "order", "patch"}], checked against the
## merged entry: each layer's lines for the entry alone are cut out of its file first (quick_patch()), and where that
## does not give back exactly what memory holds, the layers are read whole, as a load reads them. `files` caches the
## whole layers read during one call.
static func layer_patches(overlay: MapOverlay, group: String, key: String, files: Dictionary) -> Array[Dictionary]:
	if not noted_current(overlay):
		index(overlay)
	var quick: Array[Dictionary] = _patches(overlay, group, key, files, true)
	var merged: Dictionary = {}
	for found: Dictionary in quick:
		MapOverlay.merge_patch(merged, found["patch"], hand_source(overlay, found))
	if OverlayIO.same(merged, (overlay.data.get(group, {}) as Dictionary).get(key, {})):
		return quick
	return _patches(overlay, group, key, files, false)

static func _patches(overlay: MapOverlay, group: String, key: String, files: Dictionary, quick: bool) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var at: PackedInt32Array = (overlay.provenance_index.get(group, {}) as Dictionary).get(key, PackedInt32Array())
	for order: int in at:
		var path: String = overlay.sources[order]
		var patch: Variant = quick_patch(overlay, path, group, key) if quick and not files.has(path) else null
		if patch == null:
			if not files.has(path):
				files[path] = read_layer(overlay, path)
			patch = ((files[path] as Dictionary).get(group, {}) as Dictionary).get(key)
		if patch is Dictionary:
			result.append({"layer": path.get_file(), "order": order, "patch": patch})
	return result

## One layer's entry for `group`/`key` cut out of its file's text, so that one room's sources do not parse every
## layer whole (a few ms against a few hundred): the object after each key the file may name the entry by, bound as a
## load binds it. Null where this cannot be sure -- a schema a load converts, a key found twice, the spaces, whose ids
## are bound with their rooms -- and layer_patches() checks what it gives against the merged entry besides.
static func quick_patch(overlay: MapOverlay, path: String, group: String, key: String) -> Variant:
	if group == "spaces" or path.ends_with(".gz"):
		return null
	var text: String = FileAccess.get_file_as_string(path)
	var schema_at: int = text.find("\"schema\"")
	if schema_at < 0:
		return null
	var colon: int = text.find(":", schema_at)
	if colon < 0 or int(text.substr(colon + 1, 8).strip_edges().to_int()) != OverlaySchema.SCHEMA_V3:
		return null
	var keys: Array[String] = [key]
	var catalogue: MapCatalogue = overlay.bound_to
	if group == "rooms" and catalogue != null and catalogue.rooms.has(key):
		var server: String = str(catalogue.rooms[key].get("server_id", ""))
		if not server.is_empty():
			keys.append(OverlayKeys.SERVER_PREFIX + server)
		var stored: String = catalogue.stable_key(key)
		if not stored.is_empty() and not stored in keys:
			keys.append(stored)
	var found: Dictionary = {}
	for name: String in keys:
		var needle: String = JSON.stringify(name)
		var at: int = text.find(needle)
		while at >= 0:
			var next: int = _skip_space(text, at + needle.length())
			if next < text.length() and text[next] == ":":
				next = _skip_space(text, next + 1)
				if next < text.length() and text[next] == "{":
					var end: int = _object_end(text, next)
					var parsed: Variant = JSON.parse_string(text.substr(next, end - next + 1)) if end > next else null
					if not parsed is Dictionary or found.has(name):
						return null
					found[name] = parsed
			at = text.find(needle, at + needle.length())
	if found.is_empty():
		return null
	if group != "rooms":
		return found.get(key)
	var candidate: Dictionary = {"rooms": found}
	# Its frames through the rekey's table and its lines in schema 4, as a load reads a layer of schema 3
	# (OverlayIO.read_file(), FEAT.83).
	SpaceSchema.translate_ids(candidate, overlay.space_ids if overlay.space_ids is Dictionary else SpaceSchema.table())
	SpaceSchema.rooms_from_v3(candidate)
	OverlayKeys.bind_rooms(candidate, catalogue, null, OverlayIO.key_source(path))
	return (candidate["rooms"] as Dictionary).get(key)

static func _skip_space(text: String, at: int) -> int:
	while at < text.length() and text[at] in [" ", "\t", "\n", "\r"]:
		at += 1
	return at

## Where the JSON object opening at `start` closes, or -1.
static func _object_end(text: String, start: int) -> int:
	var depth: int = 0
	var quoted: bool = false
	var at: int = start
	while at < text.length():
		var c: String = text[at]
		if quoted:
			if c == "\\":
				at += 1
			elif c == "\"":
				quoted = false
		elif c == "\"":
			quoted = true
		elif c == "{" or c == "[":
			depth += 1
		elif c == "}" or c == "]":
			depth -= 1
			if depth == 0:
				return at
		at += 1
	return -1

## field -> [{"layer", "value", "won", "why"}] for the merged entry `group`/`key`, from its layers and what memory
## holds beyond them.
static func entry_sources(overlay: MapOverlay, group: String, key: String) -> Dictionary:
	var files: Dictionary = {}
	var stages: Array[Dictionary] = []
	for found: Dictionary in layer_patches(overlay, group, key, files):
		found["stage"] = 0
		stages.append(found)
	var result: Dictionary = stack(overlay, stages, false)
	settle(result, (overlay.data.get(group, {}) as Dictionary).get(key, {}), UNSAVED,
		"in memory and in no file: an edit not saved yet (or a frame re-pointed), which is what the game uses")
	return result

## The same for resolve(catalogue, id): its four stages, each from the layers that say it, then its own rules.
static func resolved_sources(overlay: MapOverlay, catalogue: MapCatalogue, id: String) -> Dictionary:
	var files: Dictionary = {}
	var terrain: String = catalogue.field(id, "terrain", "FIELD")
	var region: String = overlay.region_of(catalogue, id)
	var stages: Array[Dictionary] = []
	var groups: Array = [["terrain", terrain], ["regions", region]]
	for stage: int in range(groups.size()):
		var group: String = groups[stage][0]
		var name: String = groups[stage][1]
		var from_files: Array[Dictionary] = layer_patches(overlay, group, name, files)
		for found: Dictionary in from_files:
			found["stage"] = stage
			found["hand"] = hand_source(overlay, found)
			found["layer"] = "%s (%s) from %s" % [STAGES[stage], name, found["layer"]]
			stages.append(found)
		# What memory holds of the terrain's or region's entry beyond its files.
		var merged: Dictionary = {}
		for found: Dictionary in from_files:
			MapOverlay.merge_patch(merged, found["patch"], found["hand"])
		var held: Variant = (overlay.data[group] as Dictionary).get(name)
		if held is Dictionary and not OverlayIO.same(merged, held):
			stages.append({"layer": "%s (%s): %s" % [STAGES[stage], name, UNSAVED], "order": 1 << 20, "stage": stage,
				"patch": OverlayIO.difference(held, merged)})
	var room_files: Array[Dictionary] = layer_patches(overlay, "rooms", id, files)
	var room_merged: Dictionary = {}
	for found: Dictionary in room_files:
		found["stage"] = 3
		stages.append(found)
		MapOverlay.merge_patch(room_merged, found["patch"], hand_source(overlay, found))
	var room_held: Variant = (overlay.rooms() as Dictionary).get(id)
	if room_held is Dictionary and not OverlayIO.same(room_merged, room_held):
		stages.append({"layer": UNSAVED, "order": 1 << 20, "stage": 3, "patch": OverlayIO.difference(room_held, room_merged)})
	var result: Dictionary = stack(overlay, stages, true)
	settle(result, overlay.resolve(catalogue, id), RULE, "")
	return result

## Lays `stages` (each {"layer", "order", "stage", "patch"}, in precedence order) over each other as merge_patch()
## does, and says for each field which one won and why.
static func stack(overlay: MapOverlay, stages: Array[Dictionary], staged: bool) -> Dictionary:
	var result: Dictionary = {}
	for source: Dictionary in stages:
		var patch: Dictionary = source["patch"]
		for field: String in patch:
			if field in OverlaySchema.KEYED_FIELDS and patch[field] is Dictionary:
				for sub: Variant in patch[field]:
					_add(result, "%s.%s" % [field, sub], source, patch[field][sub])
			else:
				_add(result, field, source, _laid(overlay, result, field, source, patch[field]))
	var count: int = overlay.sources.size()
	var edited: String = overlay.sources[count - 1].get_file() if count > 0 and not overlay.sources[count - 1] in MapOverlay.DEFAULTS else ""
	for field: String in result:
		var entries: Array = result[field]
		var winner: Dictionary = entries[entries.size() - 1]
		winner["won"] = true
		var keyed: String = "; merged key by key, the other keys of `%s` may come from other layers" % field.get_slice(".", 0) \
			if field.contains(".") else ""
		if entries.size() == 1:
			winner["why"] = "only source" + keyed
		elif staged and int(winner["stage"]) > int(entries[entries.size() - 2]["stage"]):
			winner["why"] = "%s overrides %s (resolve order: terrain default < region < derived < room)" % [
				STAGES[int(winner["stage"])], STAGES[int(entries[entries.size() - 2]["stage"])]] + keyed
		elif not edited.is_empty() and str(winner["layer"]) == edited:
			winner["why"] = "hand layer %s loads last and wins over every shipped layer" % edited + keyed
		elif str(winner["layer"]) == UNSAVED or str(winner["layer"]).ends_with(UNSAVED):
			winner["why"] = "in memory and in no file: an edit not saved yet, which wins" + keyed
		else:
			winner["why"] = "later layer overrides earlier (load order %d of %d)" % [int(winner["order"]) + 1, count] + keyed
		for at: int in range(entries.size() - 1):
			entries[at]["won"] = false
			entries[at]["why"] = "overridden by %s, which comes later in %s" % [winner["layer"],
				"resolve order" if staged and int(winner["stage"]) != int(entries[at]["stage"]) else "load order"]
		for entry: Dictionary in entries:
			entry.erase("order")
			entry.erase("stage")
	return result

static func hand_source(overlay: MapOverlay, source: Dictionary) -> bool:
	if source.has("hand"):
		return source["hand"]
	var order: int = source["order"]
	return order >= overlay.sources.size() or MapOverlay.hand_layer(overlay.sources[order])

static func _laid(overlay: MapOverlay, result: Dictionary, field: String, source: Dictionary, value: Variant) -> Variant:
	var before: Array = result.get(field, [])
	if field != "materials" or before.is_empty() or not value is Dictionary or not before[-1]["value"] is Dictionary \
			or before[-1]["stage"] != source.get("stage", 0) or not hand_source(overlay, source):
		return value
	return MapOverlay.lay_materials(before[-1]["value"], value)

## Adds a winner for what `final` (the value the game uses) holds that the stacked sources do not say, or say
## otherwise: an unsaved edit for an entry, a rule for resolve(). A field the sources say and `final` lacks is marked
## too (an edit took it out).
static func settle(result: Dictionary, final: Dictionary, layer: String, why: String) -> void:
	var said: Dictionary = {}
	for field: String in final:
		if field in OverlaySchema.KEYED_FIELDS and final[field] is Dictionary:
			for sub: Variant in final[field]:
				said["%s.%s" % [field, sub]] = final[field][sub]
		else:
			said[field] = final[field]
	for field: String in said:
		var entries: Array = result.get(field, [])
		if not entries.is_empty() and OverlayIO.same(entries[entries.size() - 1]["value"], said[field]):
			continue
		_overrule(result, field, layer, said[field], why if not why.is_empty() else str(RULE_WHY.get(field.get_slice(".", 0),
			"resolve() rule: set after the stages are merged (MapOverlay._resolve_body)")))
	for field: String in result.keys():
		if not said.has(field):
			_overrule(result, field, layer, null, "taken out after the merge (%s): the game uses no value" % layer)

static func _overrule(result: Dictionary, field: String, layer: String, value: Variant, why: String) -> void:
	var entries: Array = result.get(field, [])
	for entry: Dictionary in entries:
		if bool(entry["won"]):
			entry["won"] = false
			entry["why"] = "overridden by %s" % layer
	entries.append({"layer": layer, "value": value, "won": true, "why": why})
	result[field] = entries

static func _add(result: Dictionary, field: String, source: Dictionary, value: Variant) -> void:
	if not result.has(field):
		result[field] = []
	(result[field] as Array).append({"layer": source["layer"], "value": value, "won": false, "why": "",
		"order": source["order"], "stage": source.get("stage", 0)})
