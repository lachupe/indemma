class_name OverlayMerge
extends RefCounted


static func load_file(overlay: MapOverlay, path: String, catalogue: MapCatalogue) -> bool:
	return load_files(overlay, [path], catalogue)

static func stack(edited: String) -> Array[String]:
	var layers: Array[String] = []
	for path: String in MapOverlay.shipped():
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
	var candidate: Dictionary = OverlayIO.read_file(overlay, path)
	if timed:
		at = _lap(clock, "read_file", at)
	if candidate.is_empty():
		return false
	if OverlaySchema.is_found(candidate):
		var problem: String = FoundLayer.validate(candidate)
		if not problem.is_empty():
			overlay.error = "%s (%s)" % [problem, path]
			return false
	var source: RoomKey.Source = OverlayIO.key_source(path)
	if OverlaySchema.is_found(candidate):
		OverlayKeys.bind_found(candidate, catalogue, null, source)
		if catalogue != null:
			note_unplaced(state.unplaced, path, candidate)
		if timed:
			_lap(clock, "bind", at)
		state.found = candidate
		state.loaded.append(path)
		return true
	OverlayKeys.bind_rooms(candidate, catalogue, null, source)
	OverlayKeys.bind_spaces(candidate, catalogue, null, source)
	if catalogue != null:
		note_unplaced(state.unplaced, path, candidate)
	if timed:
		at = _lap(clock, "bind", at)
	if into_under:
		MapOverlay.layer(state.under, candidate, MapOverlay.hand_layer(path))
		if timed:
			at = _lap(clock, "merge_under", at)
	elif edited:
		for key: Variant in candidate:
			if str(key).begins_with("_"):
				state.merged[key] = candidate[key]
	overlay.note_layer(path, index, candidate)
	if timed:
		at = _lap(clock, "note", at)
	MapOverlay.layer(state.merged, candidate, MapOverlay.hand_layer(path))
	if timed:
		_lap(clock, "merge", at)
	state.loaded.append(path)
	return true

static func _lap(clock: Dictionary, part: String, since: int) -> int:
	var now: int = Time.get_ticks_usec()
	clock[part] = int(clock.get(part, 0)) + now - since
	return now

static func note_unplaced(unplaced: Dictionary, path: String, candidate: Dictionary) -> void:
	var counts: Dictionary = {"mume": 0, "mm": 0, "old": 0, "spaces": 0, "keys": []}
	for key: Variant in candidate.get("rooms", {}):
		var text: String = str(key)
		var kind: String = "mume" if text.begins_with(RoomKey.SERVER_PREFIX) else "mm" if text.begins_with(RoomKey.LINEAGE_PREFIX) \
			else "old" if SpaceIds.stored_key(text) else ""
		if kind.is_empty():
			continue
		counts[kind] = int(counts[kind]) + 1
		(counts["keys"] as Array).append(text)
	for key: Variant in candidate.get("spaces", {}):
		var text: String = str(key)
		if text.contains(RoomKey.LINEAGE_PREFIX):
			counts["spaces"] = int(counts["spaces"]) + 1
			(counts["keys"] as Array).append(text)
	if not (counts["keys"] as Array).is_empty():
		unplaced[path.get_file()] = counts
