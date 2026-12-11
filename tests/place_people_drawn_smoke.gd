# tier: map
extends "res://tests/test_support.gd"

# The drawn check of `place.people` (docs/contracts/facts.json; ADR 0231, O1 slice 2): who built a room is decided once, by the
# release's people step (bake/inputs/folk.py), and what is DRAWN follows that record. Over the shipped map, for four rooms whose people four
# different levels of the chain named (the hand, a room's reading, the spread, the region; the next levels where one names no room with a
# kit wall), each the first such room by map id whose baked faces wear a kit of its people:
#
# - the game's resolve() lays the record's people as the room's `culture` (PlacePeople, nothing else);
# - every face the edge bake drew for the room (data/world/edges.json.gz `kit_a`/`kit_b`: the walls and doorways as drawn) wears the kit
#   and look the game's own KitFace gives it today from that record -- so the bake read the same people, not a culture of its own.
#
# A bake made before the record (O1 slice 2 read the patch culture) may disagree where a picked room's people changed: then it waits for the
# package's bake.
#
#   ./run.sh --headless --script tests/place_people_drawn_smoke.gd -- --map=$(tools/store_paths.py map)

const MapSource = preload("res://tests/map_source.gd")
const MapReportTool = preload("res://tools/map_report.gd")
## The chain's levels, in the order a room is looked for; the first four that name a room with a kit wall are checked.
const LEVELS: Array[String] = ["hand", "room reading", "spread", "region", "site hand", "site", "area"]
const WANTED: int = 4
## What a baked face carries that the comparison reads.
const FACE_FIELDS: Array[String] = ["kit", "look", "family", "roofed"]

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
	if not parsed is Dictionary or int((parsed as Dictionary).get("rooms", -1)) != catalogue.rooms.size():
		check(false, "The edge bake's file is there and baked for this map: %s" % path)
		end_test(1)
		return
	# Every baked face with a kit, by its room: [record, "a" or "b"].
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
	# The first room by map id of each level whose people have a kit and whose baked faces wear one.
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
			"%s (%s, %s by the %s): resolve()'s culture is the record's people: %s" % [id, catalogue.rooms[id].get("name", ""), people, level, patch.get("culture", "")])
		for pair: Array in faces[id]:
			var baked: Dictionary = (pair[0] as Dictionary)["kit_" + str(pair[1])]
			var record: Dictionary = {}
			for field: String in ["a", "b", "dir_a", "dir_b", "kind", "passage"]:
				if (pair[0] as Dictionary).has(field):
					record[field] = (pair[0] as Dictionary)[field]
			KitFace.annotate(catalogue, overlay, record)
			var drawn: Dictionary = record.get("kit_" + str(pair[1]), {})
			var same: bool = true
			for field: String in FACE_FIELDS:
				same = same and str(baked.get(field, "")) == str(drawn.get(field, ""))
			check(same, "%s's %s face as baked wears what its people's record gives (%s, by the %s): baked %s, now %s" % [id,
				(pair[0] as Dictionary).get("dir_" + str(pair[1]), ""), people, level, baked.get("kit", ""), drawn.get("kit", "")])
	print("place_people_drawn_smoke: %s" % [picked])
	end_test(0)
