extends "res://bake/steps/bake_step.gd"

# The way bake (FIX.795 step 1): where every way up and down stands, decided ONCE, by the rules (WayRules), on the map laid out as the
# game lays it (BakeLoad, the shipped layers, the story on) over the land of BakeFolder (release.sh: the stage-1 land, beside the ledges;
# the ways read the land: a way over the ground's profile, a deck's drop, the rooms the land holds), and the cave shell's rooms of that
# folder's cave_shell.bin (which rooms the shell draws: their rock's rule, WayRules.shell_placed()). Writes ways.json.gz (WayRecords):
# every end of every way up or down, the place the rules gave it.
#
#   ./run.sh --headless --script bake/steps/bake_ways.gd -- --map=MAP.xml --out=FILE.json.gz --edges=EDGES.json.gz [--shell-rooms=FILE.json]
#        [--ledges=FILE.json]
#
# --edges: this bake's edge table (bake/steps/bake_edges.gd); the "sides" section (FIX.794: every way through a side, WaySides) is made
# from it. Without it, BakeFolder's edges.json.gz; none there: exit 1 (a file without its sides would leave the game's doors undrawn).
#
# --shell-rooms: the rooms the cave shell draws (python3 -m bake.cave_shell.shell_members, on this bake's edge table); without it, those
# of BakeFolder's cave_shell.bin.
#
# Exit 0 written, 1 the map would not load or the file could not be written, 2 usage, 3 more ways down fit on no spot of their plate than
# tests/way_plate_ratchet.json allows (FIX.795 step 5: the rooms are named).

const LedgeInput = preload("res://bake/steps/ledge_input.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var map_path: String = BakeLoad.map_argument()
	var out: String = BakeLoad.argument("out")
	if map_path.is_empty() or out.is_empty():
		push_error("bake_ways: --map= and --out= are needed")
		done(2)
		return
	var started: int = Time.get_ticks_msec()
	var ledges: String = BakeLoad.argument("ledges")
	var seat: bool = BakeLoad.argument("seat") == "ground"
	if seat and not ledges.is_empty():
		push_error("bake_ways: --seat=ground reads the folder's shipped ledges; --ledges plans them, not both")
		done(2)
		return
	if ledges.is_empty() and not give_shell():
		done(1)
		return
	if not FileAccess.file_exists(BakeFolder.baking(FrontStairsRead.NAME)):
		push_error("bake_ways: %s has no %s (the layout step's, copied in by the land bake)" % [BakeFolder.folder(), FrontStairsRead.NAME])
		done(1)
		return
	var table: Dictionary = BakeLoad.edge_table()
	if table.is_empty():
		done(1)
		return
	var laid: LayoutPipeline.LayoutResult = BakeLoad.load(map_path, true, not ledges.is_empty(), "", true, [], table)
	if not laid.error.is_empty():
		push_error(laid.error)
		done(1)
		return
	if not ledges.is_empty():
		if not LedgeInput.write(laid.catalogue, laid.overlay, map_path, ledges) or not give_shell():
			done(1)
			return
		laid.catalogue.layout.plan_ledges = false
	if seat:
		done(seat_ground(laid.catalogue, laid.overlay, out, started))
		return
	var counts: Dictionary = {}
	var doc: Dictionary = file_of(laid.catalogue, laid.overlay, table, counts)
	var ends: Dictionary = doc["ends"]
	var sides: Dictionary = doc["sides"]
	var refused: PackedStringArray = refused_ends(laid.catalogue, ends)
	for line: String in refused:
		push_error("bake_ways: %s" % line)
	if not refused.is_empty():
		done(4)
		return
	if not write_gzip(out, doc):
		done(1)
		return
	var nowhere: PackedStringArray = unfitted(ends)
	var most: int = unfit_ceiling()
	for line: String in nowhere:
		if nowhere.size() > most:
			push_error("bake_ways: %s" % line)
		else:
			print("bake_ways: no plate holds it: %s" % line)
	if nowhere.size() > most:
		push_error("bake_ways: %d ways down fit on no spot of their plate, not even a trapdoor's opening, more than the %d of %s (grow the plate or move the way by hand)" % [
			nowhere.size(), most, RATCHET])
		done(3)
		return
	var keys: Array = counts.keys()
	keys.sort()
	var by: PackedStringArray = []
	for key: Variant in keys:
		by.append("%s %d" % [key, counts[key]])
	var side_rows: int = (sides["rows"] as Dictionary).size()
	print("bake_ways: %d rooms' ways, %d side ways (%s) -> %s (%.1f s)" % [ends.size(), side_rows, ", ".join(by), out,
		(Time.get_ticks_msec() - started) / 1000.0])
	done(0)

static func refused_ends(catalogue: MapCatalogue, ends: Dictionary) -> PackedStringArray:
	var refused: PackedStringArray = []
	for id: String in ends:
		var exits: Dictionary = catalogue.exits_of(id) if catalogue.rooms.has(id) else {}
		var own: Dictionary = ends[id]
		for direction: String in own:
			var end: Dictionary = own[direction]
			if not exits.has(direction):
				refused.append("room %s: an end %s where the room has no exit %s" % [id, direction, direction])
			elif not end.has("at") or (end["at"] as Array).size() < 2:
				refused.append("room %s: its way %s has no spot" % [id, direction])
			elif str(end.get("way", "")).is_empty() and not bool(end.get("arrow", false)):
				refused.append("room %s: its way %s has no kind" % [id, direction])
			elif end.has("column") and str(end["column"]) != str(end.get("far", "")):
				refused.append("room %s: its way %s stands in the column of %s, not of its far room %s" % [id, direction, end["column"], end.get("far", "")])
	return refused

static func file_of(catalogue: MapCatalogue, overlay: MapOverlay, table: Dictionary, counts: Dictionary) -> Dictionary:
	var ends: Dictionary = records(catalogue, overlay, counts)
	WayHeights.put(ends, WayHeights.of_records(catalogue, ends))
	return {"schema": WayRecords.SCHEMA, "tool": "bake/steps/bake_ways.gd", "ends": ends, "sides": _sides(table, counts)}

static func write_gzip(out: String, doc: Dictionary) -> bool:
	DirAccess.make_dir_recursive_absolute(out.get_base_dir())
	var written := FileAccess.open(out, FileAccess.WRITE)
	if written == null:
		push_error("bake_ways: cannot write %s" % out)
		return false
	written.store_buffer(JSON.stringify(doc, "", false).to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP))
	written.close()
	return true

static func seat_ground(catalogue: MapCatalogue, overlay: MapOverlay, out: String, started: int) -> int:
	var surface: GroundHeight.WorldSurfaceScript = catalogue.layout.ground.land.surface
	if surface == null or not surface.ledges_shipped:
		push_error("bake_ways: --seat=ground needs the folder's ledges.json, the world bake's after the notch: %s" % BakeFolder.folder())
		return 1
	var ground: Dictionary = {}
	var ways: Dictionary = {}
	var ends: Dictionary = records(catalogue, overlay, {})
	for id: String in ends:
		for direction: String in ends[id]:
			var row: Dictionary = ends[id][direction]
			if not bool(row.get("ground", false)):
				continue
			if not ground.has(id):
				ground[id] = {}
			ground[id][direction] = row
			ways[str(row.get("way", ""))] = int(ways.get(str(row.get("way", "")), 0)) + 1
	var records: String = BakeLoad.argument("records")
	if records.is_empty():
		push_error("bake_ways: --seat=ground needs --records=FILE, the way records through the cave shell (python3 -m bake.ways.way_export hand)")
		return 2
	var laid: Dictionary = WayRecords.read(records).rooms.duplicate(true)
	for id: String in ground:
		if not laid.has(id):
			laid[id] = {}
		for direction: String in ground[id]:
			laid[id][direction] = ground[id][direction]
	var heights: Dictionary = WayHeights.of_records(catalogue, laid)
	if not write_gzip(out, {"schema": WayRecords.SCHEMA, "tool": "bake/steps/bake_ways.gd --seat=ground", "ends": ground, "heights": heights}):
		return 1
	var keys: Array = ways.keys()
	keys.sort()
	var by: PackedStringArray = []
	for key: Variant in keys:
		by.append("%s %d" % [key, ways[key]])
	print("bake_ways: the ground ways seated on %s: %d rooms' ends over the ground (%s), %d courses shipped -> %s (%.1f s)" % [
		BakeFolder.folder(), ground.size(), ", ".join(by), surface.ledges.size(), out, (Time.get_ticks_msec() - started) / 1000.0])
	return 0

static func give_shell() -> bool:
	var shell: String = BakeLoad.argument("shell-rooms")
	if shell.is_empty():
		return true
	var record: Variant = JSON.parse_string(FileAccess.get_file_as_string(shell))
	if not record is Dictionary or not (record as Dictionary).get("rooms") is Array:
		push_error("bake_ways: %s holds no list of rooms under \"rooms\"" % shell)
		return false
	WayRules.shell_given = true
	for id: Variant in ((record as Dictionary)["rooms"] as Array):
		WayRules.shell_rooms[str(id)] = true
	return true

static func _sides(table: Dictionary, counts: Dictionary) -> Dictionary:
	var sides: Dictionary = (table["sides"] as Dictionary).duplicate()
	var rows: Dictionary = {}
	for key: Variant in (sides.get("rows", {}) as Dictionary):
		var row: Dictionary = (sides["rows"][key] as Dictionary).duplicate()
		for prose: String in PROSE:
			row.erase(prose)
		rows[key] = row
		var kind: String = "side " + str(row.get("kind", ""))
		counts[kind] = int(counts.get(kind, 0)) + 1
	sides["rows"] = rows
	return sides

const PROSE: Array[String] = ["by", "disagree"]

## The ceiling of ways down no plate holds (`most.plate_nowhere`): it only falls, by the user's word up (AGENTS.md, Verify).
const RATCHET: String = "res://tests/way_plate_ratchet.json"

static func unfit_ceiling() -> int:
	var doc: Variant = JSON.parse_string(FileAccess.get_file_as_string(RATCHET))
	if not doc is Dictionary or not (doc as Dictionary).get("most") is Dictionary:
		return 0
	return int(((doc as Dictionary)["most"] as Dictionary).get("plate_nowhere", 0))

## "ROOM (name): ..." of every way down in `ends` whose plate held its opening nowhere (WayRules.NOWHERE).
static func unfitted(ends: Dictionary) -> PackedStringArray:
	var out: PackedStringArray = []
	for id: Variant in ends:
		var end: Variant = (ends[id] as Dictionary).get("down")
		if end is Dictionary and str((end as Dictionary).get("plate_fit", "")) == WayRules.NOWHERE:
			out.append("%s (%s): its way down's opening (%s) fits on no spot of its plate" % [id, str((end as Dictionary).get("room_name", "")),
				str((end as Dictionary).get("way", ""))])
	return out

static func records(catalogue: MapCatalogue, overlay: MapOverlay, counts: Dictionary) -> Dictionary:
	var cache: Dictionary = {}
	var result: Dictionary = {}
	var ids: Array = catalogue.rooms.keys()
	ids.sort_custom(func(a: Variant, b: Variant) -> bool: return int(str(a)) < int(str(b)))
	for key: Variant in ids:
		var id: String = str(key)
		var front: Dictionary = FrontStairsRead.records_of(catalogue, id)
		var own: Dictionary = front.duplicate(true)
		for direction: String in front:
			var named: String = str((front[direction] as Dictionary).get("placed_by", ""))
			counts[named] = int(counts.get(named, 0)) + 1
		var exits: Dictionary = catalogue.exits_of(id)
		var shown: Dictionary = WayRules.placed_ways(catalogue, overlay, id, [], cache)
		var anchors: Dictionary = {}
		for direction: String in ["up", "down"]:
			if not exits.has(direction):
				continue
			var anchor: Dictionary = WayRecords.decode(front[direction], direction) if front.has(direction) else shown.get(direction, {})
			if anchor.is_empty():
				anchor = (WayRules.placed_ways(catalogue, overlay, id, [direction], cache) as Dictionary).get(direction, {})
			if not anchor.is_empty():
				anchors[direction] = anchor
		var kept: Array[Rect2] = WayRecords.kept_of(anchors)
		for direction: String in anchors:
			if front.has(direction):
				continue
			var anchor: Dictionary = anchors[direction]
			own[direction] = WayRecords.encode(direction, anchor, kept)
			own[direction]["room_name"] = str(catalogue.rooms[id].get("name", ""))
			var far: String = RoomWays.far_end(catalogue, id, direction)
			own[direction]["far"] = far
			if WayRules.into_hand_space(catalogue.layout, id, far):
				own[direction]["keep_spot"] = true
			var by: String = str(anchor.get("placed_by", ""))
			counts[by] = int(counts.get(by, 0)) + 1
		if not own.is_empty():
			result[id] = own
	return result
