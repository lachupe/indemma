extends SceneTree

# Today's layout and skies of a list of local spaces, in ONE headless run, as the JSON tools/place_reading.py reads
# with --today (derive, propose) and tools/place_reading_show.py reads with --today: {"spaces": {<space>: {"anchor",
# "entrance", "display", "rooms": {<key>: {"name", "terrain", "sky", "masonry", "mm", "at", "storey", "size",
# "elevation", "height"}}}}}. A room's key is the overlay's (OverlayKeys.stable_key(): mume:<id>, else fp:<fingerprint>), as the
# readings and the layers name it. `sky` is the client's own answer for the room (SkyRule.on().sky(): open, roofed, underground), `masonry`
# the stone its walls are drawn in as the layers resolve it (natural, worked; CaveRule.default_family() unsaid), `at`,
# `storey`, `size`, `elevation` and `height` as tools/space_dump.gd writes them: where the game's layout stands the
# room with the given stack of layers (the shipped layers alone with no --overlay).
#
#   ./run.sh --headless --script tools/place_reading_today.gd -- --map=$(tools/store_paths.py map) \
#       --spaces=cave:mume:12206087,patch:mume:12274872 | --manifest=FILE --out=FILE [--overlay=PATH ...]
#
# --manifest=FILE is a JSON list of {"space": id} rows (the run folder's manifest.json). Nothing is written but --out
# and --hold-out.
#
# --hold=<space>=<PATH>, repeatable, with --hold-out=FILE: a proposal held in the game, in the same run. PATH is a layer
# with the place's lines (tools/pandora_place.py's assemble() of a draft); the map is laid out again with it laid over the
# shipped layers (until FEAT.109, 2026-10-24, it took the place of the shipped Pandora layer, which is retired since),
# and held against the shipped layout room by room (frame, space, cell, rectangle, place in the world within 0.01
# units). --hold-out gets {<space>: {"layer", "rooms": <the place's rooms as above, with the proposal>, "own_moved":
# how many of the place's rooms stand elsewhere, "outside_moved": [{"key", "name", "space", "was", "is"}] for every
# OTHER room of the map that stands elsewhere for it, "warnings": the layout's warnings that name the space}}.

const MapReportTool = preload("res://tools/map_report.gd")
const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

const TOLERANCE: float = 0.01

## Where every room of the map stands: {id: [frame, space, cell, place in the world, rectangle]} (the outside test's).
func stands(catalogue: MapCatalogue) -> Dictionary:
	var layout: MapLayout = catalogue.layout
	var result: Dictionary = {}
	for id: Variant in catalogue.rooms:
		var room: String = str(id)
		var frame: StringName = layout.frame_of(room)
		var local: Vector3 = layout.local_position(room)
		var world: Vector3 = RectIndex.frame_in(layout, frame, MapLayout.WORLD) * Vector3(local.x * Grid.SIZE, local.z * Grid.LEVEL_HEIGHT, -local.y * Grid.SIZE)
		result[room] = [str(frame), str(layout.space_of(room)), local, world, layout.rect_of(room)]
	return result

func differ(a: Array, b: Array) -> bool:
	if a.size() != 5 or b.size() != 5:
		return true
	return a[0] != b[0] or a[1] != b[1] or (a[2] as Vector3).distance_to(b[2]) > 0.0001 or (a[3] as Vector3).distance_to(b[3]) > TOLERANCE \
		or not (a[4] as Rect2).is_equal_approx(b[4])

func said(at: Array) -> String:
	if at.size() != 5:
		return "(not in the map)"
	return "%s cell %s at %s" % ["the world" if str(at[0]).is_empty() else str(at[0]), at[2], (at[3] as Vector3).snappedf(0.01)]

## The rooms of one space as the layout stands them.
func rooms_of(catalogue: MapCatalogue, overlay: MapOverlay, members: Array) -> Dictionary:
	var layout: MapLayout = catalogue.layout
	var rooms: Dictionary = {}
	for id: String in members:
		var centre: Vector2 = layout.centre_of(id)
		var dims: Vector2 = layout.dims_of(id)
		rooms[OverlayKeys.stable_key(catalogue, id)] = {
			"name": str(catalogue.rooms[id].get("name", "")), "terrain": catalogue.field(id, "terrain", ""),
			"sky": SkyRule.on(catalogue, overlay, layout).sky(id), "space": str(layout.space_of(id)),
			"masonry": str(overlay.resolve(catalogue, id).get("masonry", CaveRule.default_family(str(catalogue.field(id, "terrain", ""))))),
			"mm": catalogue.rooms[id]["map_position_enu"], "at": [centre.x, centre.y], "storey": layout.storey_of(id),
			"size": [dims.x, dims.y], "elevation": layout.ground.raise_of(id),
			"height": RectIndex.room_transform(layout, id, layout.space_of(id)).origin.y,
		}
	return rooms

func _initialize() -> void:
	var map_path: String = HeadlessWorld.require()
	var spaces: PackedStringArray = []
	var out: String = ""
	var holds: Array = []
	var hold_out: String = ""
	for hold: String in HeadlessWorld.values("hold"):
		var parts: PackedStringArray = hold.split("=", true, 1)
		if parts.size() == 2:
			holds.append([parts[0], parts[1]])
	hold_out = HeadlessWorld.argument("hold-out", hold_out)
	spaces.append_array(HeadlessWorld.list("spaces"))
	for manifest: String in HeadlessWorld.values("manifest"):
		var rows: Variant = JSON.parse_string(FileAccess.get_file_as_string(manifest))
		if rows is Array:
			for row: Variant in rows:
				if row is Dictionary and row.has("space"):
					spaces.append(str(row["space"]))
	out = HeadlessWorld.argument("out", out)
	if map_path.is_empty() or spaces.is_empty() or out.is_empty():
		push_error("place_reading_today: --map=, --spaces= or --manifest=, and --out= are needed")
		quit(2)
		return
	print("place_reading_today: loading the map and laying it out (a minute or two)")
	var loaded: Dictionary = MapReportTool.load_map(map_path, HeadlessWorld.stack(HeadlessWorld.overlays(OS.get_cmdline_user_args())))
	if loaded.has("error"):
		push_error(str(loaded["error"]))
		quit(1)
		return
	var catalogue: MapCatalogue = loaded["catalogue"]
	var overlay: MapOverlay = loaded["overlay"]
	var layout: MapLayout = catalogue.layout
	var dumped: Dictionary = {}
	var missing: PackedStringArray = []
	for name: String in spaces:
		var space := StringName(name)
		var record: Dictionary = layout.space(space)
		if record.is_empty():
			missing.append(name)
			continue
		var rooms: Dictionary = rooms_of(catalogue, overlay, record["members"])
		# A space with no anchor or no entrance (three of the 541 read) says "" for it.
		var ends: Dictionary = {}
		for end: String in ["anchor", "entrance"]:
			var id: String = str(record.get(end, ""))
			ends[end] = OverlayKeys.stable_key(catalogue, id) if catalogue.rooms.has(id) else ""
		dumped[name] = {"anchor": ends["anchor"], "entrance": ends["entrance"],
			"display": str(record.get("display", "")), "rooms": rooms}
	var file := FileAccess.open(out, FileAccess.WRITE)
	if file == null:
		push_error("place_reading_today: cannot write %s" % out)
		quit(1)
		return
	file.store_string(JSON.stringify({"map": map_path, "spaces": dumped, "missing": missing}, " "))
	file.close()
	print("place_reading_today: %d spaces, %d not found (%s) -> %s" % [dumped.size(), missing.size(), ", ".join(missing), out])
	if holds.is_empty() or hold_out.is_empty():
		quit(1 if not missing.is_empty() else 0)
		return
	var before: Dictionary = stands(catalogue)
	var members_of: Dictionary = {}
	for hold: Array in holds:
		members_of[hold[0]] = (layout.space(StringName(str(hold[0]))).get("members", []) as Array).duplicate()
	var held: Dictionary = {}
	for hold: Array in holds:
		var name: String = str(hold[0])
		var path: String = HeadlessWorld.project_path(str(hold[1]))
		print("place_reading_today: holding %s with %s" % [name, path])
		var stack: Array[String] = HeadlessWorld.layers()
		stack.append(path)
		var again: Dictionary = MapReportTool.load_map(map_path, stack, false)
		if again.has("error"):
			held[name] = {"layer": path, "error": str(again["error"])}
			continue
		var other: MapCatalogue = again["catalogue"]
		var after: Dictionary = stands(other)
		var own: Dictionary = {}
		for id: String in members_of[name]:
			own[id] = true
		var own_moved: int = 0
		var outside: Array = []
		for id: String in before:
			if not differ(before[id], after.get(id, [])):
				continue
			if own.has(id):
				own_moved += 1
			else:
				outside.append({"key": OverlayKeys.stable_key(other, id), "name": str(other.rooms[id].get("name", "")),
					"space": str(before[id][1]), "was": said(before[id]), "is": said(after.get(id, []))})
		var warnings: Array = []
		for warning: String in other.layout.warnings:
			if warning.contains(name):
				warnings.append(warning)
		var stale: Array = []
		for item: Dictionary in other.layout.places.stale:
			if own.has(str(item["room"])):
				stale.append("%s: %s" % [item["room"], item["text"]])
		var said_new: Array = []
		for warning: String in (again["overlay"] as MapOverlay).warnings:
			if not overlay.warnings.has(warning):
				said_new.append(warning)
		held[name] = {"layer": path, "rooms": rooms_of(other, again["overlay"], members_of[name]), "own": own.size(),
			"own_moved": own_moved, "outside_moved": outside, "warnings": warnings, "stale": stale, "overlay_warnings": said_new}
		print("place_reading_today: %s: %d of its %d rooms stand elsewhere, %d rooms outside it do, %d stale, %d warnings" % [
			name, own_moved, own.size(), outside.size(), stale.size(), warnings.size()])
	var held_file := FileAccess.open(hold_out, FileAccess.WRITE)
	held_file.store_string(JSON.stringify({"map": map_path, "holds": held}, " "))
	held_file.close()
	print("place_reading_today: %d holds -> %s" % [held.size(), hold_out])
	quit(1 if not missing.is_empty() else 0)
