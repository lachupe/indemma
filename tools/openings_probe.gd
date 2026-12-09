# ticket: FEAT.144
extends SceneTree

# FEAT.144 T3: open ways (no door) whose words name a built opening (a gate, doorway, archway, wicket: MapPresentation.named_opening())
# on their own side where the room is indoors or under rock, so that named_wall() does not ask, and what the side is drawn as
# today (boundary kind, arch reading, doorless wall). Headless; prints counts and a few examples.
#
#   ./run.sh --headless --script tools/openings_probe.gd -- --map=$(tools/store_paths.py map)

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
	var overlay: MapOverlay = loaded["overlay"]
	var seen: Dictionary[String, bool] = {}
	var counts: Dictionary[String, int] = {}
	var examples: Dictionary[String, Array] = {}
	var ids: Array = map.rooms.keys()
	ids.sort()
	for id: Variant in ids:
		var room: String = str(id)
		if not map.drawn(room):
			continue
		for side: int in range(4):
			for other: String in map.layout.beside(room, side):
				var key: String = "%s|%s" % [room, other] if room < other else "%s|%s" % [other, room]
				if seen.has(key) or not map.drawn(other):
					continue
				seen[key] = true
				var back: int = (side + 2) % 4
				var record: EdgeWay = EdgeWays.owner_for(map, overlay).record(room, Grid.SIDES[side])
				if record == null or not record.door.is_empty():
					continue
				var said: String = MapPresentation.named_opening(map, room, side, true)
				if said.is_empty():
					said = MapPresentation.named_opening(map, other, back, true)
				if said.is_empty():
					continue
				var boundary: Dictionary = MapPresentation.boundary(map, overlay, room, side, [other], true)
				var indoors: bool = MapPresentation.is_indoor(map, overlay, room) or MapPresentation.is_indoor(map, overlay, other) \
					or SkyRule.on(map, overlay).look_sky(room) != SkyRule.OPEN or SkyRule.on(map, overlay).look_sky(other) != SkyRule.OPEN
				var label: String = "%s kind=%s way=%s" % ["inside" if indoors else "outside", boundary["kind"], record.way_kind]
				counts[label] = int(counts.get(label, 0)) + 1
				if not examples.has(label):
					examples[label] = []
				if examples[label].size() < (40 if label.begins_with("inside kind=none way=open") else 5):
					var words: String = ""
					for who: String in [room, other]:
						var text: String = MapPresentation.room_text(map, who)
						var found: RegExMatch = RuleSettings.of_map(map).regex("opening_words").search(text)
						if found != null:
							words += " [%s: ...%s...]" % [who, text.substr(maxi(0, found.get_start() - 50), 110).replace("\n", " ")]
					examples[label].append("%s %s %s -> %s %s%s" % [room, Grid.SIDES[side], map.rooms[room].get("name", ""), other, map.rooms[other].get("name", ""), words])
	var labels: Array = counts.keys()
	labels.sort()
	for label: String in labels:
		print("openings_probe: %s: %d ways" % [label, counts[label]])
		for line: String in examples.get(label, []):
			print("    ", line)
	quit(0)
