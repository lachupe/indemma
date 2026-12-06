class_name OverlayEdits
extends RefCounted


static func edits(overlay: MapOverlay) -> Dictionary:
	return OverlayIO.saved(overlay, true)


static func save(overlay: MapOverlay, path: String) -> Error:
	var written: Dictionary = edits(overlay)
	if not str(written["problem"]).is_empty():
		push_error("%s is not saved: %s" % [path, written["problem"]])
		return ERR_INVALID_DATA
	var changes: Dictionary = written["file"]
	var old_text: String = FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""
	var held: Variant = JSON.parse_string(old_text) if not old_text.is_empty() else null
	var layer: Dictionary = (held as Dictionary).duplicate(true) if held is Dictionary else OverlaySchema.empty()
	apply(layer, changes)
	var text: String = OverlayIO.patch_layer(old_text, layer) if not old_text.is_empty() else ""
	return AtomicFile.write_text(path, text if not text.is_empty() else OverlayIO.layout(layer))


static func apply(layer: Dictionary, changes: Dictionary) -> void:
	for key: Variant in changes:
		if not str(key) in OverlaySchema.GROUPS:
			layer[key] = changes[key]
	for group: String in OverlaySchema.GROUPS:
		var said: Dictionary = TypedRead.dict(changes, group)
		if said.is_empty():
			continue
		if not layer.get(group) is Dictionary:
			layer[group] = {}
		var section: Dictionary = layer[group]
		for id: Variant in said:
			var entry: Dictionary = TypedRead.dict(section, id).duplicate(true)
			apply_entry(entry, TypedRead.dict(said, id))
			if entry.is_empty() or (entry.size() == 1 and entry.has("server_id")):
				section.erase(id)
			else:
				section[id] = entry


static func apply_entry(entry: Dictionary, change: Dictionary) -> void:
	for field: Variant in change:
		if str(field) == OverlayIO.REMOVED:
			continue
		var value: Variant = change[field]
		if str(field) in OverlaySchema.KEYED_FIELDS and value is Dictionary and entry.get(field) is Dictionary:
			var keyed: Dictionary = (entry[field] as Dictionary).duplicate(true)
			keyed.merge((value as Dictionary).duplicate(true), true)
			entry[field] = keyed
		else:
			entry[field] = value.duplicate(true) if (value is Dictionary or value is Array) else value
	for gone: Variant in TypedRead.arr(change, OverlayIO.REMOVED):
		if gone is Array:
			var keyed: Variant = entry.get(str(gone[0]))
			if keyed is Dictionary:
				(keyed as Dictionary).erase(gone[1])
				if (keyed as Dictionary).is_empty():
					entry.erase(str(gone[0]))
		else:
			entry.erase(str(gone))


static func restore(overlay: MapOverlay, file: Dictionary, catalogue: MapCatalogue) -> void:
	var bound: Dictionary = file.duplicate(true)
	bound.erase("recovery")
	OverlayKeys.bind_rooms(bound, catalogue, null, RoomKey.Source.OWN)
	OverlayKeys.bind_spaces(bound, catalogue, null, RoomKey.Source.OWN)
	apply(overlay.data, bound)
	overlay.forget_resolved()


static func revert(overlay: MapOverlay) -> void:
	overlay.data = overlay.base.duplicate(true)
	overlay.forget_resolved()


static func read_layer(overlay: MapOverlay, path: String, catalogue: MapCatalogue) -> bool:
	var candidate: Dictionary = OverlayIO.read_file(overlay, path)
	if candidate.is_empty():
		return false
	OverlayKeys.bind_rooms(candidate, catalogue, null, OverlayIO.key_source(path))
	OverlayKeys.bind_spaces(candidate, catalogue, null, OverlayIO.key_source(path))
	overlay.data = candidate
	overlay.base = candidate.duplicate(true)
	overlay.sources.assign([path])
	overlay.bound_to = catalogue
	overlay.forget_resolved()
	return true
