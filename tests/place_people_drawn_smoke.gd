# tier: map
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const MapReportTool = preload("res://tools/map_report.gd")
const LEVELS: Array[String] = ["hand", "room reading", "spread", "region", "site hand", "site", "area"]
const WANTED: int = 4

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	var loaded: Dictionary = MapReportTool.load_map(map_path, MapSource.layers())
	if loaded.has("error"):
		check(false, "The map loads: %s" % loaded["error"])
		end_test(1)
		return
	var catalogue: MapCatalogue = loaded["catalogue"]
	var overlay: MapOverlay = loaded["overlay"]
	var path: String = BakeFolder.in_map(catalogue, BakeFolder.EDGES)
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
	var parsed: Variant = JSON.parse_string(bytes.decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP).get_string_from_utf8()) if not bytes.is_empty() else null
	if not parsed is Dictionary or int((parsed as Dictionary).get("rooms", -1)) != catalogue.room_table.size():
		check(false, "The edge bake's file is there and baked for this map: %s" % path)
		end_test(1)
		return
	var faces: Dictionary = {}
	for raw: Variant in (parsed as Dictionary).get("edges", []):
		var record: Dictionary = raw
		for face: String in ["a", "b"]:
			var kit: Variant = record.get("kit_" + face)
			if kit is Dictionary and not str((kit as Dictionary).get("kit", "")).is_empty():
				var room: String = str(record.get(face, ""))
				if not faces.has(room):
					faces[room] = []
				(faces[room] as Array).append([record, face])
	var picked: Dictionary = {}
	var ids: Array = faces.keys()
	ids.sort_custom(func(a: Variant, b: Variant) -> bool: return int(a) < int(b))
	for id: Variant in ids:
		var level: String = PlacePeople.by(catalogue, str(id))
		if level in LEVELS and not picked.has(level) and WallKitRule.CULTURE_KITS.has(PlacePeople.kit_culture(catalogue, str(id))):
			picked[level] = str(id)
	var levels: Array[String] = []
	for level: String in LEVELS:
		if picked.has(level) and levels.size() < WANTED:
			levels.append(level)
	check(levels.size() == WANTED, "Four levels of the chain name a room with a kit wall: %s" % [picked])
	for level: String in levels:
		var id: String = picked[level]
		var people: String = PlacePeople.of(catalogue, id)
		var patch: Dictionary = overlay.resolve(catalogue, id)
		check(str(patch.get("culture", "")) == PlacePeople.kit_of(people),
			"%s (%s, %s by the %s): resolve()'s culture is the record's people: %s" % [id, catalogue.room_table.name_of(id), people, level, patch.get("culture", "")])
		for pair: Array in faces[id]:
			var baked: Dictionary = (pair[0] as Dictionary)["kit_" + str(pair[1])]
			check(str(baked.get("culture", "")) == PlacePeople.kit_culture(catalogue, id),
				"%s's %s face as baked carries its people's record (%s, by the %s): baked %s, the record %s" % [id,
				(pair[0] as Dictionary).get("dir_" + str(pair[1]), ""), people, level, baked.get("culture", ""), PlacePeople.kit_culture(catalogue, id)])
	print("place_people_drawn_smoke: %s" % [picked])
	end_test(0)
