# ticket: FEAT.144
extends SceneTree

# FEAT.144 T14: the ways into spaces (the bake's "portal" entrances SideDraw draws, which carry no frame since feat/67-entrances), counted over the map by what their place's
# words put there instead (PlaceFronts.look_at(): hollow, gap, a building, or nothing but the track). Headless; prints counts and examples.
#
#   ./run.sh --headless --script tools/place_fronts_probe.gd -- --map=$(tools/store_paths.py map)

const MapReportTool = preload("res://tools/map_report.gd")
const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

func _initialize() -> void:
	var map_path: String = HeadlessWorld.require()
	if map_path.is_empty():
		quit(2)
		return
	var loaded: Dictionary = MapReportTool.load_map(map_path, HeadlessWorld.stack(HeadlessWorld.overlays(OS.get_cmdline_user_args())))
	if loaded.has("error"):
		push_error(str(loaded["error"]))
		quit(1)
		return
	var map: MapCatalogue = loaded["catalogue"]
	var pieces: SidePieces = SidePieces.of(EdgeWays.owner_for(map, loaded["overlay"]))
	var counts: Dictionary[String, int] = {}
	var examples: Dictionary[String, Array] = {}
	var frames: int = 0
	for key: String in pieces.entrances:
		if str(pieces.entrances[key][2]) != "portal" or not pieces.draws(key):
			continue
		frames += 1
		var look: String = "nothing (its rules' own icon, or a path)"
		var named: String = "?"
		for half: String in key.split("|"):
			var room: String = half.get_slice(":", 0)
			var side: int = MapPresentation.SIDES.find(half.get_slice(":", 1))
			if side < 0 or not map.rooms.has(room):
				continue
			var found: String = PlaceFronts.look_at(map, EdgeWays.owner_for(map, loaded["overlay"]).record(room, half.get_slice(":", 1)), room, side)
			if not PlaceFronts.space_across(map, room, side).is_empty():
				named = "%s %s -> %s" % [room, half.get_slice(":", 1), PlaceFronts.space_across(map, room, side).get("name", "")]
				look = found if not found.is_empty() else "nothing but the track"
		var label: String = "frame -> %s" % look
		counts[label] = int(counts.get(label, 0)) + 1
		if not examples.has(label):
			examples[label] = []
		if examples[label].size() < 6:
			examples[label].append("%s (%s)" % [named, key])
	print("place_fronts_probe: %d ways into spaces" % frames)
	for label: String in counts:
		print("place_fronts_probe: %s: %d" % [label, counts[label]])
		for line: String in examples.get(label, []):
			print("    ", line)
	quit(0)
