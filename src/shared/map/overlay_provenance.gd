class_name OverlayProvenance
extends RefCounted
const LapSpy_overlay_provenance = preload("res://tools/lap_spy.gd")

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
#   - A plain field (`note`, `masonry`, `materials`, `add`, `position`, ...) is REPLACED whole by a later layer that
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
	LapSpy_overlay_provenance.lap("overlay_provenance:49")
	if index == 0 or overlay.provenance_paths.size() > index:
		LapSpy_overlay_provenance.lap("overlay_provenance:50")
		overlay.provenance_index.clear()
		LapSpy_overlay_provenance.lap("overlay_provenance:51")
		overlay.provenance_paths.clear()
	LapSpy_overlay_provenance.lap("overlay_provenance:52")
	while overlay.provenance_paths.size() <= index:
		LapSpy_overlay_provenance.lap("overlay_provenance:53")
		overlay.provenance_paths.append("")
	LapSpy_overlay_provenance.lap("overlay_provenance:54")
	overlay.provenance_paths[index] = path
	LapSpy_overlay_provenance.lap("overlay_provenance:55")
	for group: String in OverlaySchema.GROUPS:
		LapSpy_overlay_provenance.lap("overlay_provenance:56")
		var section: Variant = candidate.get(group, {})
		LapSpy_overlay_provenance.lap("overlay_provenance:57")
		if not section is Dictionary or (section as Dictionary).is_empty():
			LapSpy_overlay_provenance.lap("overlay_provenance:58")
			continue
		LapSpy_overlay_provenance.lap("overlay_provenance:59")
		if not overlay.provenance_index.has(group):
			LapSpy_overlay_provenance.lap("overlay_provenance:60")
			overlay.provenance_index[group] = {}
		LapSpy_overlay_provenance.lap("overlay_provenance:61")
		var keys: Dictionary = overlay.provenance_index[group]
		LapSpy_overlay_provenance.lap("overlay_provenance:62")
		for key: Variant in section:
			LapSpy_overlay_provenance.lap("overlay_provenance:63")
			var at: PackedInt32Array = keys.get(key, PackedInt32Array())
			LapSpy_overlay_provenance.lap("overlay_provenance:64")
			at.append(index)
			LapSpy_overlay_provenance.lap("overlay_provenance:65")
			keys[key] = at

## Whether the noted indices still describe `overlay.sources` (a found layer is read but never noted).
static func noted_current(overlay: MapOverlay) -> bool:
	LapSpy_overlay_provenance.lap("overlay_provenance:69")
	if overlay.provenance_paths.is_empty() and not overlay.sources.is_empty():
		LapSpy_overlay_provenance.lap("overlay_provenance:70")
		return false
	LapSpy_overlay_provenance.lap("overlay_provenance:71")
	if overlay.provenance_paths.size() > overlay.sources.size():
		LapSpy_overlay_provenance.lap("overlay_provenance:72")
		return false
	LapSpy_overlay_provenance.lap("overlay_provenance:73")
	for index: int in range(overlay.provenance_paths.size()):
		LapSpy_overlay_provenance.lap("overlay_provenance:74")
		var path: String = overlay.provenance_paths[index]
		LapSpy_overlay_provenance.lap("overlay_provenance:75")
		if not path.is_empty() and path != overlay.sources[index]:
			LapSpy_overlay_provenance.lap("overlay_provenance:76")
			return false
	LapSpy_overlay_provenance.lap("overlay_provenance:77")
	return true

## Indexes every source by reading it once: for an overlay whose load did not note its layers.
static func index(overlay: MapOverlay) -> void:
	LapSpy_overlay_provenance.lap("overlay_provenance:81")
	overlay.provenance_index.clear()
	LapSpy_overlay_provenance.lap("overlay_provenance:82")
	overlay.provenance_paths.clear()
	LapSpy_overlay_provenance.lap("overlay_provenance:83")
	for at: int in range(overlay.sources.size()):
		LapSpy_overlay_provenance.lap("overlay_provenance:84")
		var candidate: Dictionary = read_layer(overlay, overlay.sources[at])
		LapSpy_overlay_provenance.lap("overlay_provenance:85")
		if not candidate.is_empty():
			LapSpy_overlay_provenance.lap("overlay_provenance:86")
			note(overlay, overlay.sources[at], at, candidate)

## One layer's file, read and bound as a load reads it, or {} for a found layer or one that no longer reads.
static func read_layer(overlay: MapOverlay, path: String) -> Dictionary:
	LapSpy_overlay_provenance.lap("overlay_provenance:90")
	var sink := MapOverlay.new()
	LapSpy_overlay_provenance.lap("overlay_provenance:91")
	var candidate: Dictionary = OverlayIO.read_file(sink, path)
	LapSpy_overlay_provenance.lap("overlay_provenance:92")
	if candidate.is_empty() or OverlaySchema.is_found(candidate):
		LapSpy_overlay_provenance.lap("overlay_provenance:93")
		return {}
	LapSpy_overlay_provenance.lap("overlay_provenance:94")
	OverlayKeys.bind_rooms(candidate, overlay.bound_to, null, OverlayIO.key_source(path))
	LapSpy_overlay_provenance.lap("overlay_provenance:95")
	OverlayKeys.bind_spaces(candidate, overlay.bound_to, null, OverlayIO.key_source(path))
	LapSpy_overlay_provenance.lap("overlay_provenance:96")
	return candidate

## What each layer naming `group`/`key` says of it, in load order: [{"layer", "order", "patch"}], checked against the
## merged entry: each layer's lines for the entry alone are cut out of its file first (quick_patch()), and where that
## does not give back exactly what memory holds, the layers are read whole, as a load reads them. `files` caches the
## whole layers read during one call.
static func layer_patches(overlay: MapOverlay, group: String, key: String, files: Dictionary) -> Array[Dictionary]:
	LapSpy_overlay_provenance.lap("overlay_provenance:103")
	if not noted_current(overlay):
		LapSpy_overlay_provenance.lap("overlay_provenance:104")
		index(overlay)
	LapSpy_overlay_provenance.lap("overlay_provenance:105")
	var quick: Array[Dictionary] = _patches(overlay, group, key, files, true)
	LapSpy_overlay_provenance.lap("overlay_provenance:106")
	var merged: Dictionary = {}
	LapSpy_overlay_provenance.lap("overlay_provenance:107")
	for found: Dictionary in quick:
		LapSpy_overlay_provenance.lap("overlay_provenance:108")
		MapOverlay.merge_patch(merged, found["patch"])
	LapSpy_overlay_provenance.lap("overlay_provenance:109")
	if OverlayIO.same(merged, (overlay.data.get(group, {}) as Dictionary).get(key, {})):
		LapSpy_overlay_provenance.lap("overlay_provenance:110")
		return quick
	LapSpy_overlay_provenance.lap("overlay_provenance:111")
	return _patches(overlay, group, key, files, false)

static func _patches(overlay: MapOverlay, group: String, key: String, files: Dictionary, quick: bool) -> Array[Dictionary]:
	LapSpy_overlay_provenance.lap("overlay_provenance:114")
	var result: Array[Dictionary] = []
	LapSpy_overlay_provenance.lap("overlay_provenance:115")
	var at: PackedInt32Array = (overlay.provenance_index.get(group, {}) as Dictionary).get(key, PackedInt32Array())
	LapSpy_overlay_provenance.lap("overlay_provenance:116")
	for order: int in at:
		LapSpy_overlay_provenance.lap("overlay_provenance:117")
		var path: String = overlay.sources[order]
		LapSpy_overlay_provenance.lap("overlay_provenance:118")
		var patch: Variant = quick_patch(overlay, path, group, key) if quick and not files.has(path) else null
		LapSpy_overlay_provenance.lap("overlay_provenance:119")
		if patch == null:
			LapSpy_overlay_provenance.lap("overlay_provenance:120")
			if not files.has(path):
				LapSpy_overlay_provenance.lap("overlay_provenance:121")
				files[path] = read_layer(overlay, path)
			LapSpy_overlay_provenance.lap("overlay_provenance:122")
			patch = ((files[path] as Dictionary).get(group, {}) as Dictionary).get(key)
		LapSpy_overlay_provenance.lap("overlay_provenance:123")
		if patch is Dictionary:
			LapSpy_overlay_provenance.lap("overlay_provenance:124")
			result.append({"layer": path.get_file(), "order": order, "patch": patch})
	LapSpy_overlay_provenance.lap("overlay_provenance:125")
	return result

static func quick_patch(overlay: MapOverlay, path: String, group: String, key: String) -> Variant:
	LapSpy_overlay_provenance.lap("overlay_provenance:128")
	if group == "spaces" or path.ends_with(".gz"):
		LapSpy_overlay_provenance.lap("overlay_provenance:129")
		return null
	LapSpy_overlay_provenance.lap("overlay_provenance:130")
	var text: String = FileAccess.get_file_as_string(path)
	LapSpy_overlay_provenance.lap("overlay_provenance:131")
	var schema_at: int = text.find("\"schema\"")
	LapSpy_overlay_provenance.lap("overlay_provenance:132")
	if schema_at < 0:
		LapSpy_overlay_provenance.lap("overlay_provenance:133")
		return null
	LapSpy_overlay_provenance.lap("overlay_provenance:134")
	var colon: int = text.find(":", schema_at)
	LapSpy_overlay_provenance.lap("overlay_provenance:135")
	if colon < 0 or int(text.substr(colon + 1, 8).strip_edges().to_int()) != OverlaySchema.SCHEMA_V3:
		LapSpy_overlay_provenance.lap("overlay_provenance:136")
		return null
	LapSpy_overlay_provenance.lap("overlay_provenance:137")
	var keys: Array[String] = [key]
	LapSpy_overlay_provenance.lap("overlay_provenance:138")
	var catalogue: MapCatalogue = overlay.bound_to
	LapSpy_overlay_provenance.lap("overlay_provenance:139")
	if group == "rooms" and catalogue != null and catalogue.room_table.has(key):
		LapSpy_overlay_provenance.lap("overlay_provenance:140")
		var server: String = catalogue.room_table.server_of(key)
		LapSpy_overlay_provenance.lap("overlay_provenance:141")
		if not server.is_empty():
			LapSpy_overlay_provenance.lap("overlay_provenance:142")
			keys.append(RoomKey.server(server))
		LapSpy_overlay_provenance.lap("overlay_provenance:143")
		var stored: String = catalogue.stable_key(key)
		LapSpy_overlay_provenance.lap("overlay_provenance:144")
		if not stored.is_empty() and not stored in keys:
			LapSpy_overlay_provenance.lap("overlay_provenance:145")
			keys.append(stored)
	LapSpy_overlay_provenance.lap("overlay_provenance:146")
	var found: Dictionary = {}
	LapSpy_overlay_provenance.lap("overlay_provenance:147")
	for name: String in keys:
		LapSpy_overlay_provenance.lap("overlay_provenance:148")
		var needle: String = JSON.stringify(name)
		LapSpy_overlay_provenance.lap("overlay_provenance:149")
		var at: int = text.find(needle)
		LapSpy_overlay_provenance.lap("overlay_provenance:150")
		while at >= 0:
			LapSpy_overlay_provenance.lap("overlay_provenance:151")
			var next: int = _skip_space(text, at + needle.length())
			LapSpy_overlay_provenance.lap("overlay_provenance:152")
			if next < text.length() and text[next] == ":":
				LapSpy_overlay_provenance.lap("overlay_provenance:153")
				next = _skip_space(text, next + 1)
				LapSpy_overlay_provenance.lap("overlay_provenance:154")
				if next < text.length() and text[next] == "{":
					LapSpy_overlay_provenance.lap("overlay_provenance:155")
					var end: int = _object_end(text, next)
					LapSpy_overlay_provenance.lap("overlay_provenance:156")
					var parsed: Variant = JSON.parse_string(text.substr(next, end - next + 1)) if end > next else null
					LapSpy_overlay_provenance.lap("overlay_provenance:157")
					if not parsed is Dictionary or found.has(name):
						LapSpy_overlay_provenance.lap("overlay_provenance:158")
						return null
					LapSpy_overlay_provenance.lap("overlay_provenance:159")
					found[name] = parsed
			LapSpy_overlay_provenance.lap("overlay_provenance:160")
			at = text.find(needle, at + needle.length())
	LapSpy_overlay_provenance.lap("overlay_provenance:161")
	if found.is_empty():
		LapSpy_overlay_provenance.lap("overlay_provenance:162")
		return null
	LapSpy_overlay_provenance.lap("overlay_provenance:163")
	if group != "rooms":
		LapSpy_overlay_provenance.lap("overlay_provenance:164")
		return found.get(key)
	LapSpy_overlay_provenance.lap("overlay_provenance:165")
	var candidate: Dictionary = {"rooms": found}
	LapSpy_overlay_provenance.lap("overlay_provenance:166")
	SpaceSchema.translate_ids(candidate, overlay.space_ids if overlay.space_ids is Dictionary else SpaceSchema.table())
	LapSpy_overlay_provenance.lap("overlay_provenance:167")
	SpaceSchema.rooms_from_v3(candidate)
	LapSpy_overlay_provenance.lap("overlay_provenance:168")
	OverlayKeys.bind_rooms(candidate, catalogue, null, OverlayIO.key_source(path))
	LapSpy_overlay_provenance.lap("overlay_provenance:169")
	return (candidate["rooms"] as Dictionary).get(key)

static func _skip_space(text: String, at: int) -> int:
	LapSpy_overlay_provenance.lap("overlay_provenance:172")
	while at < text.length() and text[at] in [" ", "\t", "\n", "\r"]:
		LapSpy_overlay_provenance.lap("overlay_provenance:173")
		at += 1
	LapSpy_overlay_provenance.lap("overlay_provenance:174")
	return at

## Where the JSON object opening at `start` closes, or -1.
static func _object_end(text: String, start: int) -> int:
	LapSpy_overlay_provenance.lap("overlay_provenance:178")
	var depth: int = 0
	LapSpy_overlay_provenance.lap("overlay_provenance:179")
	var quoted: bool = false
	LapSpy_overlay_provenance.lap("overlay_provenance:180")
	var at: int = start
	LapSpy_overlay_provenance.lap("overlay_provenance:181")
	while at < text.length():
		LapSpy_overlay_provenance.lap("overlay_provenance:182")
		var c: String = text[at]
		LapSpy_overlay_provenance.lap("overlay_provenance:183")
		if quoted:
			LapSpy_overlay_provenance.lap("overlay_provenance:184")
			if c == "\\":
				LapSpy_overlay_provenance.lap("overlay_provenance:185")
				at += 1
			elif c == "\"":
				LapSpy_overlay_provenance.lap("overlay_provenance:187")
				quoted = false
		elif c == "\"":
			LapSpy_overlay_provenance.lap("overlay_provenance:189")
			quoted = true
		elif c == "{" or c == "[":
			LapSpy_overlay_provenance.lap("overlay_provenance:191")
			depth += 1
		elif c == "}" or c == "]":
			LapSpy_overlay_provenance.lap("overlay_provenance:193")
			depth -= 1
			LapSpy_overlay_provenance.lap("overlay_provenance:194")
			if depth == 0:
				LapSpy_overlay_provenance.lap("overlay_provenance:195")
				return at
		LapSpy_overlay_provenance.lap("overlay_provenance:196")
		at += 1
	LapSpy_overlay_provenance.lap("overlay_provenance:197")
	return -1

## field -> [{"layer", "value", "won", "why"}] for the merged entry `group`/`key`, from its layers and what memory
## holds beyond them.
static func entry_sources(overlay: MapOverlay, group: String, key: String) -> Dictionary:
	LapSpy_overlay_provenance.lap("overlay_provenance:202")
	var files: Dictionary = {}
	LapSpy_overlay_provenance.lap("overlay_provenance:203")
	var stages: Array[Dictionary] = []
	LapSpy_overlay_provenance.lap("overlay_provenance:204")
	for found: Dictionary in layer_patches(overlay, group, key, files):
		LapSpy_overlay_provenance.lap("overlay_provenance:205")
		found["stage"] = 0
		LapSpy_overlay_provenance.lap("overlay_provenance:206")
		stages.append(found)
	LapSpy_overlay_provenance.lap("overlay_provenance:207")
	var result: Dictionary = stack(overlay, stages, false)
	LapSpy_overlay_provenance.lap("overlay_provenance:208")
	settle(result, (overlay.data.get(group, {}) as Dictionary).get(key, {}), UNSAVED,
		"in memory and in no file: an edit not saved yet (or a frame re-pointed), which is what the game uses")
	LapSpy_overlay_provenance.lap("overlay_provenance:210")
	return result

## The same for resolve(catalogue, id): its four stages, each from the layers that say it, then its own rules.
static func resolved_sources(overlay: MapOverlay, catalogue: MapCatalogue, id: String) -> Dictionary:
	LapSpy_overlay_provenance.lap("overlay_provenance:214")
	var files: Dictionary = {}
	LapSpy_overlay_provenance.lap("overlay_provenance:215")
	var terrain: String = catalogue.field(id, "terrain", "FIELD")
	LapSpy_overlay_provenance.lap("overlay_provenance:216")
	var region: String = overlay.region_of(catalogue, id)
	LapSpy_overlay_provenance.lap("overlay_provenance:217")
	var stages: Array[Dictionary] = []
	LapSpy_overlay_provenance.lap("overlay_provenance:218")
	var groups: Array = [["terrain", terrain], ["regions", region]]
	LapSpy_overlay_provenance.lap("overlay_provenance:219")
	for stage: int in range(groups.size()):
		LapSpy_overlay_provenance.lap("overlay_provenance:220")
		var group: String = groups[stage][0]
		LapSpy_overlay_provenance.lap("overlay_provenance:221")
		var name: String = groups[stage][1]
		LapSpy_overlay_provenance.lap("overlay_provenance:222")
		var from_files: Array[Dictionary] = layer_patches(overlay, group, name, files)
		LapSpy_overlay_provenance.lap("overlay_provenance:223")
		for found: Dictionary in from_files:
			LapSpy_overlay_provenance.lap("overlay_provenance:224")
			found["stage"] = stage
			LapSpy_overlay_provenance.lap("overlay_provenance:225")
			found["layer"] = "%s (%s) from %s" % [STAGES[stage], name, found["layer"]]
			LapSpy_overlay_provenance.lap("overlay_provenance:226")
			stages.append(found)
		# What memory holds of the terrain's or region's entry beyond its files.
		LapSpy_overlay_provenance.lap("overlay_provenance:228")
		var merged: Dictionary = {}
		LapSpy_overlay_provenance.lap("overlay_provenance:229")
		for found: Dictionary in from_files:
			LapSpy_overlay_provenance.lap("overlay_provenance:230")
			MapOverlay.merge_patch(merged, found["patch"])
		LapSpy_overlay_provenance.lap("overlay_provenance:231")
		var held: Variant = (overlay.data[group] as Dictionary).get(name)
		LapSpy_overlay_provenance.lap("overlay_provenance:232")
		if held is Dictionary and not OverlayIO.same(merged, held):
			LapSpy_overlay_provenance.lap("overlay_provenance:233")
			stages.append({"layer": "%s (%s): %s" % [STAGES[stage], name, UNSAVED], "order": 1 << 20, "stage": stage,
				"patch": OverlayIO.difference(held, merged)})
	LapSpy_overlay_provenance.lap("overlay_provenance:235")
	var room_files: Array[Dictionary] = layer_patches(overlay, "rooms", id, files)
	LapSpy_overlay_provenance.lap("overlay_provenance:236")
	var room_merged: Dictionary = {}
	LapSpy_overlay_provenance.lap("overlay_provenance:237")
	for found: Dictionary in room_files:
		LapSpy_overlay_provenance.lap("overlay_provenance:238")
		found["stage"] = 3
		LapSpy_overlay_provenance.lap("overlay_provenance:239")
		stages.append(found)
		LapSpy_overlay_provenance.lap("overlay_provenance:240")
		MapOverlay.merge_patch(room_merged, found["patch"])
	LapSpy_overlay_provenance.lap("overlay_provenance:241")
	var room_held: Variant = (overlay.rooms() as Dictionary).get(id)
	LapSpy_overlay_provenance.lap("overlay_provenance:242")
	if room_held is Dictionary and not OverlayIO.same(room_merged, room_held):
		LapSpy_overlay_provenance.lap("overlay_provenance:243")
		stages.append({"layer": UNSAVED, "order": 1 << 20, "stage": 3, "patch": OverlayIO.difference(room_held, room_merged)})
	LapSpy_overlay_provenance.lap("overlay_provenance:244")
	var result: Dictionary = stack(overlay, stages, true)
	LapSpy_overlay_provenance.lap("overlay_provenance:245")
	settle(result, overlay.resolve(catalogue, id), RULE, "")
	LapSpy_overlay_provenance.lap("overlay_provenance:246")
	return result

## Lays `stages` (each {"layer", "order", "stage", "patch"}, in precedence order) over each other as merge_patch()
## does, and says for each field which one won and why.
static func stack(overlay: MapOverlay, stages: Array[Dictionary], staged: bool) -> Dictionary:
	LapSpy_overlay_provenance.lap("overlay_provenance:251")
	var result: Dictionary = {}
	LapSpy_overlay_provenance.lap("overlay_provenance:252")
	for source: Dictionary in stages:
		LapSpy_overlay_provenance.lap("overlay_provenance:253")
		var patch: Dictionary = source["patch"]
		LapSpy_overlay_provenance.lap("overlay_provenance:254")
		for field: String in patch:
			LapSpy_overlay_provenance.lap("overlay_provenance:255")
			if field in OverlaySchema.KEYED_FIELDS and patch[field] is Dictionary:
				LapSpy_overlay_provenance.lap("overlay_provenance:256")
				for sub: Variant in patch[field]:
					LapSpy_overlay_provenance.lap("overlay_provenance:257")
					_add(result, "%s.%s" % [field, sub], source, patch[field][sub])
			else:
				LapSpy_overlay_provenance.lap("overlay_provenance:259")
				_add(result, field, source, patch[field])
	LapSpy_overlay_provenance.lap("overlay_provenance:260")
	var count: int = overlay.sources.size()
	LapSpy_overlay_provenance.lap("overlay_provenance:261")
	var edited: String = overlay.sources[count - 1].get_file() if count > 0 and not overlay.sources[count - 1] in MapOverlay.DEFAULTS else ""
	LapSpy_overlay_provenance.lap("overlay_provenance:262")
	for field: String in result:
		LapSpy_overlay_provenance.lap("overlay_provenance:263")
		var entries: Array = result[field]
		LapSpy_overlay_provenance.lap("overlay_provenance:264")
		var winner: Dictionary = entries[entries.size() - 1]
		LapSpy_overlay_provenance.lap("overlay_provenance:265")
		winner["won"] = true
		LapSpy_overlay_provenance.lap("overlay_provenance:266")
		var keyed: String = "; merged key by key, the other keys of `%s` may come from other layers" % field.get_slice(".", 0) \
			if field.contains(".") else ""
		LapSpy_overlay_provenance.lap("overlay_provenance:268")
		if entries.size() == 1:
			LapSpy_overlay_provenance.lap("overlay_provenance:269")
			winner["why"] = "only source" + keyed
		elif staged and int(winner["stage"]) > int(entries[entries.size() - 2]["stage"]):
			LapSpy_overlay_provenance.lap("overlay_provenance:271")
			winner["why"] = "%s overrides %s (resolve order: terrain default < region < derived < room)" % [
				STAGES[int(winner["stage"])], STAGES[int(entries[entries.size() - 2]["stage"])]] + keyed
		elif not edited.is_empty() and str(winner["layer"]) == edited:
			LapSpy_overlay_provenance.lap("overlay_provenance:274")
			winner["why"] = "hand layer %s loads last and wins over every shipped layer" % edited + keyed
		elif str(winner["layer"]) == UNSAVED or str(winner["layer"]).ends_with(UNSAVED):
			LapSpy_overlay_provenance.lap("overlay_provenance:276")
			winner["why"] = "in memory and in no file: an edit not saved yet, which wins" + keyed
		else:
			LapSpy_overlay_provenance.lap("overlay_provenance:278")
			winner["why"] = "later layer overrides earlier (load order %d of %d)" % [int(winner["order"]) + 1, count] + keyed
		LapSpy_overlay_provenance.lap("overlay_provenance:279")
		for at: int in range(entries.size() - 1):
			LapSpy_overlay_provenance.lap("overlay_provenance:280")
			entries[at]["won"] = false
			LapSpy_overlay_provenance.lap("overlay_provenance:281")
			entries[at]["why"] = "overridden by %s, which comes later in %s" % [winner["layer"],
				"resolve order" if staged and int(winner["stage"]) != int(entries[at]["stage"]) else "load order"]
		LapSpy_overlay_provenance.lap("overlay_provenance:283")
		for entry: Dictionary in entries:
			LapSpy_overlay_provenance.lap("overlay_provenance:284")
			entry.erase("order")
			LapSpy_overlay_provenance.lap("overlay_provenance:285")
			entry.erase("stage")
	LapSpy_overlay_provenance.lap("overlay_provenance:286")
	return result

## Adds a winner for what `final` (the value the game uses) holds that the stacked sources do not say, or say
## otherwise: an unsaved edit for an entry, a rule for resolve(). A field the sources say and `final` lacks is marked
## too (an edit took it out).
static func settle(result: Dictionary, final: Dictionary, layer: String, why: String) -> void:
	LapSpy_overlay_provenance.lap("overlay_provenance:292")
	var said: Dictionary = {}
	LapSpy_overlay_provenance.lap("overlay_provenance:293")
	for field: String in final:
		LapSpy_overlay_provenance.lap("overlay_provenance:294")
		if field in OverlaySchema.KEYED_FIELDS and final[field] is Dictionary:
			LapSpy_overlay_provenance.lap("overlay_provenance:295")
			for sub: Variant in final[field]:
				LapSpy_overlay_provenance.lap("overlay_provenance:296")
				said["%s.%s" % [field, sub]] = final[field][sub]
		else:
			LapSpy_overlay_provenance.lap("overlay_provenance:298")
			said[field] = final[field]
	LapSpy_overlay_provenance.lap("overlay_provenance:299")
	for field: String in said:
		LapSpy_overlay_provenance.lap("overlay_provenance:300")
		var entries: Array = result.get(field, [])
		LapSpy_overlay_provenance.lap("overlay_provenance:301")
		if not entries.is_empty() and OverlayIO.same(entries[entries.size() - 1]["value"], said[field]):
			LapSpy_overlay_provenance.lap("overlay_provenance:302")
			continue
		LapSpy_overlay_provenance.lap("overlay_provenance:303")
		_overrule(result, field, layer, said[field], why if not why.is_empty() else str(RULE_WHY.get(field.get_slice(".", 0),
			"resolve() rule: set after the stages are merged (MapOverlay._resolve_body)")))
	LapSpy_overlay_provenance.lap("overlay_provenance:305")
	for field: String in result.keys():
		LapSpy_overlay_provenance.lap("overlay_provenance:306")
		if not said.has(field):
			LapSpy_overlay_provenance.lap("overlay_provenance:307")
			_overrule(result, field, layer, null, "taken out after the merge (%s): the game uses no value" % layer)

static func _overrule(result: Dictionary, field: String, layer: String, value: Variant, why: String) -> void:
	LapSpy_overlay_provenance.lap("overlay_provenance:310")
	var entries: Array = result.get(field, [])
	LapSpy_overlay_provenance.lap("overlay_provenance:311")
	for entry: Dictionary in entries:
		LapSpy_overlay_provenance.lap("overlay_provenance:312")
		if bool(entry["won"]):
			LapSpy_overlay_provenance.lap("overlay_provenance:313")
			entry["won"] = false
			LapSpy_overlay_provenance.lap("overlay_provenance:314")
			entry["why"] = "overridden by %s" % layer
	LapSpy_overlay_provenance.lap("overlay_provenance:315")
	entries.append({"layer": layer, "value": value, "won": true, "why": why})
	LapSpy_overlay_provenance.lap("overlay_provenance:316")
	result[field] = entries

static func _add(result: Dictionary, field: String, source: Dictionary, value: Variant) -> void:
	LapSpy_overlay_provenance.lap("overlay_provenance:319")
	if not result.has(field):
		LapSpy_overlay_provenance.lap("overlay_provenance:320")
		result[field] = []
	LapSpy_overlay_provenance.lap("overlay_provenance:321")
	(result[field] as Array).append({"layer": source["layer"], "value": value, "won": false, "why": "",
		"order": source["order"], "stage": source.get("stage", 0)})
