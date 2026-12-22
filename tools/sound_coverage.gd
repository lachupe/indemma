extends SceneTree

func _initialize() -> void:
	var sounds := SoundCatalogue.shipped()
	var zones := ZoneBook.load_from()
	zones.images_folder = ZoneBook.PACK_FOLDER
	var tracks := {}
	var issues := PackedStringArray()
	for key: String in zones.zones:
		var path := zones.music_path(key)
		tracks[key] = path
		if path.is_empty() or not decoded(path):
			issues.append("Missing zone track " + key)
	var resolved := inspect_pack(sounds, decoded, issues)
	print("SOUND_COVERAGE ", JSON.stringify({"ids": resolved, "zones": tracks, "issues": issues, "marks": SoundMarks.ALL}))
	quit()

static func inspect_pack(sounds: SoundCatalogue, usable: Callable, issues: PackedStringArray) -> Dictionary:
	var installed: Dictionary[String, bool] = {}
	var resolved := {}
	var heard: Dictionary[String, bool] = {}
	for event: String in sounds.reactions.shipped_ids():
		heard[sounds.reactions.sound_of(event)] = true
	for id: String in sounds.sounds:
		for path: String in sounds.paths_of(id):
			if not installed.has(path):
				installed[path] = usable.call(path)
			if not installed[path]:
				issues.append("%s unavailable take %s" % [id, path])
	var available := func(path: String) -> bool: return installed.get(path, false)
	for id: String in sounds.sounds:
		var row := sounds.entry(id)
		var take := sounds.resolve(id, available)
		var kind := "missing"
		match take.kind:
			SoundCatalogue.Recording.Kind.ZONE:
				kind = "dynamic"
			SoundCatalogue.Recording.Kind.FILE:
				kind = "direct" if take.id == id else "fallback"
			SoundCatalogue.Recording.Kind.SILENT:
				match TypedRead.text(row, "status"):
					"silent", "superseded": kind = TypedRead.text(row, "status")
					"wanted": kind = "planned"
		resolved[id] = {"kind": kind, "plays": take.id}
		if kind == "missing" or (take.id.is_empty() and heard.has(id)):
			issues.append(id + " has no usable recording")
		if not SoundMix.BUS_OF.has(TypedRead.text(row, "bus")):
			issues.append(id + " unknown bus")
	return resolved

func decoded(path: String) -> bool:
	if not FileAccess.file_exists(path) or not ResourceLoader.exists(path):
		return false
	var stream := ResourceLoader.load(path) as AudioStream
	return stream != null and stream.get_length() > 0.0
