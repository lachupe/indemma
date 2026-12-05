# ticket: FEAT.67
extends SceneTree

# Which drawer draws each closed side of the map (FEAT.67 P2.2, step S1: counting only; the goal is one drawer for every closed side).
# For every room of the catalogue and every compass side with no exit that way, SidePieces.drawer_of() answers with the drawer the old
# builders' own conditions give (RoomSides.build_side()'s `baked`, the city list, the side's opening and door, aloft):
#
#   bake       SideDraw draws it (the bake's course)            city       the city draws it itself (SidePieces.by_city(), final: S3.2)
#   open       a one-way floor: the room across has the exit, nothing is built here and none should be (final, S4 K0)
#   opening    an opening the bake does not draw                door       a door stands in the side, the bake does not draw it
#   aloft      the room is up a tree
#   no_record  the bake has no record for the side              no_bake    side_pieces.bin is not loaded
#
# Each is split by where the room is drawn (SidePieces.place_of()): land (the world's frame, a cell at full size), small (smaller than its
# cell) and local (a local space or an instance). Read-only; nothing is written but --out. This asks the map, not a built window: what only
# a built view knows is counted by tests/side_one_drawer_smoke.gd.
#
#   ./run.sh --headless --script tools/side_drawer_census.gd -- --map=$(tools/store_paths.py map) [--out=FILE.json] [--sides=FILE.tsv] [--old=FILE.tsv] [--overlay=PATH ...]
#
# --old writes every side, closed or a way, the room's own builders draw (SidePieces.city_draws(): a city's own walls, gates and entrances,
# read from the baked table), one a line: room, side, class (city), place, frame, edge key, closed (1) or a way (0).
#
# --sides writes every closed side no final drawer owns, one a line: room, side, drawer, place, frame, edge key ("" for none), for a
# classification by the bake's own reasons in Python (FEAT.67 S4 plan).
#
# Prints one line a category, `category count (land n, small n, local n)`, and up to EXAMPLES `room:side` of each, then
# `client_drawn_sides N of M closed`: the closed sides no final drawer owns (every category but OWNED), whose share of the closed sides
# tests/side_drawer_ratchet_smoke.gd holds under its frozen ceiling (only falls, to 0 at S4). The sides WITH an exit (an entrance's side) are counted apart, by the same drawers
# (`ways`): what slice S2 moved to the bake. --out writes {category: {count, by_place: {place: count}, examples}, "ways": {category: count},
# "client_drawn_sides": N, "closed_sides": M, "kit_walls": {causes, doubles, plate_bare, ways_kit, after}} (tools/kit_census.gd: the kit walls on the land), "frames": {rooms, closed,
# exits, stretches, faces, doors, ways_kit, models, storeys, picks} (tools/frame_census.gd: the sides of local and small rooms), "old_builders":
# {class: count} of every side, closed or a way, the room's own builders draw (SidePieces.city_draws(): class `city`), "all_sides".

const MapReportTool = preload("res://tools/map_report.gd")
const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

const EXAMPLES: int = 5
## The drawers that are final (FEAT.67 P2.2): the bake (SideDraw), `open` (a one-way floor: nothing to build, S4 K0), and a city, which draws its own walls, gates and entrances, and nothing
## on the interface beside it (S3.2, the user 2026-11-05). Every other category is a client builder the slices still have to retire.
const OWNED: PackedStringArray = ["bake", "city", "open", "sea_cliff"]   # sea_cliff: the cliff room's SeaCliffs face, its one drawer (FIX.617 item 5)

func _initialize() -> void:
	var loaded: Dictionary = MapReportTool.load_map(HeadlessWorld.require(), HeadlessWorld.stack(HeadlessWorld.overlays(OS.get_cmdline_user_args())))
	if loaded.has("error"):
		push_error(str(loaded["error"]))
		quit(1)
		return
	var catalogue: MapCatalogue = loaded["catalogue"]
	var overlay: MapOverlay = loaded["overlay"]
	var sides_out: String = HeadlessWorld.argument("sides")
	var old_out: String = HeadlessWorld.argument("old")
	var report: Dictionary = census(catalogue, overlay, not sides_out.is_empty() or not old_out.is_empty())
	if not old_out.is_empty() and not write_rows(old_out, report["old_sides"]):
		quit(1)
		return
	report.erase("old_sides")
	if not sides_out.is_empty() and not write_rows(sides_out, report["client_sides"]):
		quit(1)
		return
	report.erase("client_sides")
	for drawer: String in SidePieces.DRAWERS:
		var row: Dictionary = report[drawer]
		var places: Dictionary = row["by_place"]
		print("%-10s %d (land %d, small %d, local %d)  %s" % [drawer, row["count"], places["land"], places["small"], places["local"],
			" ".join(PackedStringArray(row["examples"]))])
	print("client_drawn_sides %d of %d closed" % [int(report["client_drawn_sides"]), int(report["closed_sides"])])
	var ways: Dictionary = report["ways"]
	var line: PackedStringArray = []
	for drawer: String in SidePieces.DRAWERS:
		line.append("%s %d" % [drawer, int(ways.get(drawer, 0))])
	print("ways (sides with an exit): " + ", ".join(line))
	print("old builders (outside a city's own sides) on %d of %d sides, closed and ways: %s" % [old_share_count(report), int(report["all_sides"]), report["old_builders"]])
	var kits: Dictionary = KitCensus.kit_walls(catalogue, overlay, report)   # S3.3 step A: kit walls on the land (tools/kit_census.gd)
	report["kit_walls"] = kits
	for text: String in KitCensus.lines(kits):
		print(text)
	var framed: Dictionary = FrameCensus.frames(catalogue, overlay)   # S3.4 step A: local and small rooms' sides (tools/frame_census.gd)
	report["frames"] = framed
	for text: String in FrameCensus.lines(framed):
		print(text)
	var out: String = HeadlessWorld.argument("out")
	if not out.is_empty():
		var file: FileAccess = FileAccess.open(out, FileAccess.WRITE)
		if file == null:
			push_error("Cannot write " + out)
			quit(1)
			return
		file.store_string(JSON.stringify(report, "\t"))
		file.close()
	quit(0)

## Writes `rows` to `path`, one tab-separated line a row; false (with an error) where it cannot.
static func write_rows(path: String, rows: Array) -> bool:
	var listing: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if listing == null:
		push_error("Cannot write " + path)
		return false
	for row: PackedStringArray in rows:
		listing.store_line("\t".join(row))
	listing.close()
	return true

## {drawer: {count, by_place, examples}} over every closed side of `catalogue`'s rooms: a side is closed where the room has no exit that way.
## `listed`: also `client_sides`, a row [room, side, drawer, place, frame, edge key] for each closed side no OWNED drawer draws.
static func census(catalogue: MapCatalogue, overlay: MapOverlay, listed: bool = false) -> Dictionary:
	var report: Dictionary = {}
	var rows: Array[PackedStringArray] = []
	var old_rows: Array[PackedStringArray] = []
	var edges: EdgeWays = EdgeWays.owner_for(catalogue, overlay) if listed else null
	for drawer: String in SidePieces.DRAWERS:
		report[drawer] = {"count": 0, "by_place": {"land": 0, "small": 0, "local": 0}, "examples": []}
	var ways: Dictionary = {}
	var old: Dictionary = {}
	for id: String in catalogue.rooms:
		var exits: Dictionary = catalogue.exits_of(id)
		var place: String = ""
		for side: int in range(Grid.SIDES.size()):
			var leftover: String = "city" if SidePieces.city_draws(catalogue, overlay, id, side) else ""
			if not leftover.is_empty():
				old[leftover] = int(old.get(leftover, 0)) + 1
				if listed:
					var at: EdgeWay = edges.baked_record(id, Grid.SIDES[side]) if edges.baked_loaded() else null
					old_rows.append(PackedStringArray([id, Grid.SIDES[side], leftover, SidePieces.place_of(catalogue, id), str(catalogue.layout.frame_of(id)),
						at.key if at != null else "", "0" if exits.has(Grid.SIDES[side]) else "1"]))
			if exits.has(Grid.SIDES[side]):
				var way: String = SidePieces.drawer_of(catalogue, overlay, id, side)
				ways[way] = int(ways.get(way, 0)) + 1
				continue
			if place.is_empty():
				place = SidePieces.place_of(catalogue, id)
			var drawer: String = SidePieces.drawer_of(catalogue, overlay, id, side)
			var row: Dictionary = report[drawer]
			if listed and not drawer in OWNED:
				var record: EdgeWay = edges.baked_record(id, Grid.SIDES[side]) if edges.baked_loaded() else null
				rows.append(PackedStringArray([id, Grid.SIDES[side], drawer, place, str(catalogue.layout.frame_of(id)), record.key if record != null else ""]))
			row["count"] = int(row["count"]) + 1
			(row["by_place"] as Dictionary)[place] = int((row["by_place"] as Dictionary)[place]) + 1
			if (row["examples"] as Array).size() < EXAMPLES:
				(row["examples"] as Array).append("%s:%s" % [id, Grid.SIDES[side]])
	report["ways"] = ways
	report["old_builders"] = old
	report["all_sides"] = catalogue.rooms.size() * Grid.SIDES.size()
	if listed:
		report["client_sides"] = rows
		report["old_sides"] = old_rows
	report["client_drawn_sides"] = client_drawn(report)
	report["closed_sides"] = closed_count(report)
	return report

## The sides of `report` (census()), closed and ways, the room's own builders draw in a class that is not a city's own sides: none (the
## old builders' classes are deleted; tests/side_drawer_ratchet_smoke.gd holds the share at 0).
static func old_share_count(report: Dictionary) -> int:
	var total: int = 0
	var old: Dictionary = report["old_builders"]
	for leftover: Variant in old:
		if str(leftover) != "city":
			total += int(old[leftover])
	return total

## The closed sides of `report` (census()) no final drawer owns: every category but OWNED.
static func client_drawn(report: Dictionary) -> int:
	var total: int = 0
	for drawer: String in SidePieces.DRAWERS:
		if not drawer in OWNED:
			total += int((report[drawer] as Dictionary)["count"])
	return total

## Every closed side of `report` (census()), whoever draws it.
static func closed_count(report: Dictionary) -> int:
	var total: int = 0
	for drawer: String in SidePieces.DRAWERS:
		total += int((report[drawer] as Dictionary)["count"])
	return total
