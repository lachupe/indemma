extends "res://tools/lib/tool_base.gd"

# The census of the ground the player sees in the rooms of the instances (FIX.519): the game itself goes to the rooms of every
# local frame, storey by storey, and each room the window draws is measured where it stands (tools/lib/ground_seen.gd): a visible
# ground under its points, nothing ground-like over them, water in a room of water. Headless; writes one line a room to --out
# (json lines) and goes on from what is there, so a long census is run a slice at a time.
#
#   ./run.sh --headless --script tools/instance_ground_census.gd -- --map=$(tools/store_paths.py map) --rooms=5096,5405,5406 [--hits]
#   ./run.sh --headless --script tools/instance_ground_census.gd -- --map=... --out=PATH.jsonl [--seconds=480] [--frames=TEXT]
#   ./run.sh --headless --script tools/instance_ground_census.gd -- --map=... --out=PATH.jsonl --summary

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const GroundSeen = preload("res://tools/lib/ground_seen.gd")

var app: MapExplorer

func run() -> void:
	var out: String = HeadlessWorld.argument("out", "")
	var done: Dictionary = read_done(out)
	if HeadlessWorld.flag("summary"):
		summary(done)
		end_test(0)
		return
	app = await HeadlessWorld.boot(self, HeadlessWorld.require()) as MapExplorer
	var catalogue: MapCatalogue = app.catalogue
	var layout: MapLayout = catalogue.layout
	var named: PackedStringArray = HeadlessWorld.list("rooms")
	if not named.is_empty():
		for id: String in named:
			if not await go(id):
				print("%s: the game does not go there" % id)
				continue
			var record: Dictionary = GroundSeen.measure(app, [id])[id]
			print(GroundSeen.line(record, catalogue))
			if HeadlessWorld.flag("hits"):
				for point: Dictionary in record.get("points", []):
					print("  point %s" % [(point["at"] as Vector3).snappedf(0.01)])
					var hits: Array = point["hits"]
					hits.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["y"]) > float(b["y"]))
					var told: Dictionary = {}
					for hit: Dictionary in hits:
						var text: String = "    %+.2f %s%s%s %s" % [hit["y"], hit["kind"] if str(hit["kind"]) != "" else "-", " water" if hit["water"] else "",
							" own" if hit["own"] else "", hit["by"]]
						if absf(float(hit["y"])) <= 8.0 and not told.has(text):
							told[text] = true
							print(text)
		end_test(0)
		return
	var limit: int = Time.get_ticks_msec() + int(float(HeadlessWorld.argument("seconds", "480")) * 1000.0)
	var only: String = HeadlessWorld.argument("frames", "")
	# The rooms of each frames storey, in the maps order.
	var groups: Dictionary = {}
	for id: String in catalogue.rooms:
		var frame: StringName = layout.frame_of(id)
		if frame == MapLayout.WORLD or done.has(id) or (not only.is_empty() and not str(frame).contains(only)):
			continue
		var key: String = "%s|%d" % [frame, layout.storey_of(id)]
		if not groups.has(key):
			groups[key] = []
		(groups[key] as Array).append(id)
	var keys: Array = groups.keys()
	keys.sort()
	var file: FileAccess = null
	if not out.is_empty():
		file = FileAccess.open(out, FileAccess.READ_WRITE) if FileAccess.file_exists(out) else FileAccess.open(out, FileAccess.WRITE)
		file.seek_end()
	var measured: int = 0
	var windows: int = 0
	var left: int = 0
	for key: String in keys:
		var waiting: Array = groups[key]
		while not waiting.is_empty():
			if Time.get_ticks_msec() > limit:
				left += waiting.size()
				break
			var at: String = waiting[0]
			var records: Dictionary = {}
			if await go(at):
				windows += 1
				records = GroundSeen.measure(app, waiting)
			else:
				records[at] = {"id": at, "verdict": "not entered"}
			# The room gone to is settled whatever the window drew of it; another is taken where the window drew it when its ground is seen
			# there, and is gone to itself otherwise: a house's or a smial's inside is not drawn from the street (Hobbiton's and the Dunland
			# huts' "none" were the measure's; each has its floor when the game is in it).
			var rest: Array = []
			for id: String in waiting:
				var record: Dictionary = records.get(id, {"id": id, "verdict": "no view"})
				if id != at and str(record["verdict"]) != "ok":
					rest.append(id)
					continue
				measured += 1
				var kept: Dictionary = {"id": id, "name": str(catalogue.rooms[id].get("name", "")), "terrain": str(catalogue.field(id, "terrain", "")),
					"frame": str(layout.frame_of(id)), "storey": layout.storey_of(id), "from": at, "verdict": record["verdict"],
					"by": record.get("by", ""), "why": record.get("why", "")}
				if record.has("floor") and not is_nan(float(record["floor"])):
					kept["floor"] = snappedf(float(record["floor"]), 0.01)
				if file != null:
					file.store_line(JSON.stringify(kept))
				if str(record["verdict"]) != "ok":
					print(GroundSeen.line(record, catalogue))
			waiting = rest
		if file != null:
			file.flush()
	print("instance_ground_census: %d rooms measured in %d windows this run, %d waiting (run again)" % [measured, windows, left])
	end_test(0)

## The game at room `id`, its window drawn and its surround made. False where the game does not go there (a deathtrap).
func go(id: String) -> bool:
	if not app.navigator.request_room(id, true):
		return false
	var waited: int = 0
	var steady: int = 0
	while waited < 3000 and steady < 4:
		await process_frame
		waited += 1
		var whole: bool = app.window.current == id and app.window.drawn_whole() and not app.window.surround.building and app.window.view_of(id) != null
		steady = steady + 1 if whole else 0
	return true

## The records of --out read back: id -> record.
func read_done(path: String) -> Dictionary:
	var done: Dictionary = {}
	if path.is_empty() or not FileAccess.file_exists(path):
		return done
	for text: String in FileAccess.get_file_as_string(path).split("\n", false):
		var parsed: Variant = JSON.parse_string(text)
		if parsed is Dictionary:
			done[str((parsed as Dictionary)["id"])] = parsed
	return done

func summary(done: Dictionary) -> void:
	var counts: Dictionary = {}
	var shown: Dictionary = {}
	for id: Variant in done:
		var verdict: String = str((done[id] as Dictionary)["verdict"])
		counts[verdict] = int(counts.get(verdict, 0)) + 1
		if verdict != "ok":
			if not shown.has(verdict):
				shown[verdict] = []
			(shown[verdict] as Array).append("%s %s (%s, %s storey %d) %s" % [id, done[id]["name"], done[id]["terrain"], done[id]["frame"],
				int(done[id]["storey"]), done[id].get("why", "")])
	print("instance_ground_census: %d rooms: %s" % [done.size(), counts])
	for verdict: Variant in shown:
		print("%s (%d):" % [verdict, (shown[verdict] as Array).size()])
		for text: String in shown[verdict]:
			print("  " + text)
