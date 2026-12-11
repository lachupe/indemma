# ticket: FIX.290
extends SceneTree
## FIX.290's census: every way up or down the map draws as a slope, and what it is drawn as before the fix and after it: "steps"
## (a flight or a stair model), "ramp" (the way kit's ramp model) or "bare" (the untextured wedge, Mesher.slope()). Before: a slope
## was steps only in stone (RoomWays.worked() of 2026-10-04: a city or a building at either end, or words of steps), the kit's
## scree slope only where the words named loose rock, else the bare wedge. After: RoomWays.worked() also takes a road (a ROAD room
## at either end, an exit marked ROAD) and a ruin; a worked slope takes the stair models (RoomWaysBuilder.model_kind()); a natural
## one the kit's ramp, whatever the words (model_material(), pick_model()).
##
##   ./run.sh --headless --script tools/wedge_census.gd -- --map=MAP [--out=FILE.json]

const MapReportTool = preload("res://tools/map_report.gd")
const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

## RoomWays.WORKED_WORDS before FIX.290 (no ruins).
const OLD_WORDS: String = "\\b(?:steps?|stairs?|stairways?|staircases?|carved|cut)\\b"

func _initialize() -> void:
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	var map_path: String = HeadlessWorld.require()
	var out: String = ""
	out = HeadlessWorld.argument("out", out)
	var loaded: Dictionary = MapReportTool.load_map(map_path, HeadlessWorld.stack(HeadlessWorld.overlays(arguments)))
	if loaded.has("error"):
		push_error(str(loaded["error"]))
		quit(1)
		return
	var catalogue: MapCatalogue = loaded["catalogue"]
	var overlay: MapOverlay = loaded["overlay"]
	var counts: Dictionary = {"before": {}, "after": {}}
	var changed: Array[Dictionary] = []
	for key: Variant in catalogue.rooms:
		var id: String = str(key)
		for direction: String in ["up", "down"]:
			if not (catalogue.rooms[id]["exits"] as Dictionary).has(direction):
				continue
			var way: Dictionary = RoomWays.way_of(catalogue, overlay, id, direction)
			if str(way["kind"]) != "slope":
				continue
			var words: String = (str(catalogue.rooms[id].get("name", "")) + " " + catalogue.field(id, "description", "")).to_lower()
			var before: String = old_draw(catalogue, id, direction, way, words)
			var after: String = new_draw(str(way["material"]), words, "%s|%s" % [id, direction])
			counts["before"][before] = int(counts["before"].get(before, 0)) + 1
			counts["after"][after] = int(counts["after"].get(after, 0)) + 1
			if before != after:
				changed.append({"room": id, "direction": direction, "name": str(catalogue.rooms[id].get("name", "")),
					"terrain": catalogue.field(id, "terrain", ""), "before": before, "after": after})
	print("wedge_census: slopes before %s, after %s; %d change" % [counts["before"], counts["after"], changed.size()])
	for row: Dictionary in changed:
		print("  %s %s %s (%s): %s -> %s" % [row["room"], row["direction"], row["name"], row["terrain"], row["before"], row["after"]])
	if not out.is_empty():
		var file := FileAccess.open(out, FileAccess.WRITE)
		file.store_string(JSON.stringify({"counts": counts, "changed": changed}, "\t"))
		file.close()
	quit(0)

## What a slope drew before FIX.290.
static func old_draw(catalogue: MapCatalogue, id: String, direction: String, way: Dictionary, words: String) -> String:
	var material: String = str(way["material"])
	if material == "stone" and not old_worked(catalogue, id, direction) and str(way.get("origin", "")) != "hand" \
			and RoomWays.worked(catalogue, id, direction):
		# stone only by FIX.290's road or ruin: before, the terrain's own material
		material = RoomWays.material_for("slope", "", RoomWays.terrains_of(catalogue, id, direction))
	if material == "stone":
		return "steps"
	for piece: String in NatureKit.way_pieces("slope", material):
		for tag: Variant in (NatureKit.entry_of(piece).get("way", {}) as Dictionary).get("tags", []):
			if words.contains(str(tag)):
				return "ramp"
	return "bare"

## What it draws now.
static func new_draw(material: String, words: String, seed: String) -> String:
	if RoomWaysBuilder.hewn("slope", material):
		return "steps"
	var pieces: Array[String] = NatureKit.way_pieces(RoomWaysBuilder.model_kind("slope", material), RoomWaysBuilder.model_material("slope", material))
	if pieces.is_empty():
		return "bare"
	return "ramp" if not RoomWaysBuilder.pick_model(pieces, "slope", 4.6, WayShape.size("slope"), words, seed).is_empty() else "bare"

## RoomWays.worked() before FIX.290.
static func old_worked(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	var ends: Array[String] = [id]
	var other: String = RoomWays.far_end(catalogue, id, direction)
	if not other.is_empty():
		ends.append(other)
	for room: String in ends:
		if catalogue.field(room, "terrain", "") in ["CITY", "INDOORS"]:
			return true
		if catalogue.layout != null and catalogue.layout.family_of(catalogue.layout.space_of(room)) in WayShape.built_spaces():
			return true
		var text: String = (str(catalogue.rooms[room].get("name", "")) + " " + catalogue.field(room, "description", "")).to_lower()
		if RegEx.create_from_string(OLD_WORDS).search(text) != null:
			return true
	return false
