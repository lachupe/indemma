extends SceneTree

# The way bake (FIX.795 step 1): where every way up and down stands, decided ONCE, by the rules (WayRules), on the map laid out as the
# game lays it (BakeLoad, the shipped layers, the story on) over the land of BakeFolder (release.sh: the stage-1 land, beside the ledges;
# the ways read the land: a way over the ground's profile, a deck's drop, the rooms the land holds), and the cave shell's rooms of that
# folder's cave_shell.bin (which rooms the shell draws: their rock's rule, WayRules.shell_placed()). Writes ways.json.gz (WayRecords):
# every end of every way up or down, the place the rules gave it; the world bake's Python stages then fit a way down on its final
# plate and seat a cave's way in its hollow through bake/way_records.py, and the game reads the result.
#
#   ./run.sh --headless --script bake/steps/bake_ways.gd -- --map=MAP.xml --out=FILE.json.gz --edges=EDGES.json.gz [--shell-rooms=FILE.json]
#        [--ledges=FILE.json]
#
# --ledges (one Godot run per layout, bake reshaping round 2 D): the ledges' courses (bake/steps/ledge_input.gd write()) of the same load,
# first, as that step's own start makes them: the ledges planned on the land (layout.plan_ledges) and no cave shell's rooms given; then
# the shell's rooms are given and the ways placed with the ledges read from the folder (plan_ledges off), as this step's own start.
#
# --edges: this bake's edge table (bake/steps/bake_edges.gd); the "sides" section (FIX.794: every way through a side, WaySides) is made
# from it. Without it, BakeFolder's edges.json.gz; none there: exit 1 (a file without its sides would leave the game's doors undrawn).
#
# --shell-rooms: the rooms the cave shell draws (python3 -m bake.way_records shell-rooms, on this bake's edge table); without it, those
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
		quit(2)
		return
	var started: int = Time.get_ticks_msec()
	var ledges: String = BakeLoad.argument("ledges")
	if ledges.is_empty() and not give_shell():
		quit(1)
		return
	var laid: LayoutPipeline.LayoutResult = BakeLoad.load(map_path, true, not ledges.is_empty(), "", true)
	if not laid.error.is_empty():
		push_error(laid.error)
		quit(1)
		return
	if not ledges.is_empty():
		if not LedgeInput.write(laid.catalogue, laid.overlay, map_path, ledges) or not give_shell():
			quit(1)
			return
		laid.catalogue.layout.plan_ledges = false
	var counts: Dictionary = {}
	var ends: Dictionary = records(laid.catalogue, laid.overlay, counts)
	var sides: Variant = _sides(counts)
	if sides == null:
		quit(1)
		return
	var text: String = JSON.stringify({"schema": WayRecords.SCHEMA, "tool": "bake/steps/bake_ways.gd", "ends": ends, "sides": sides}, "", false)
	DirAccess.make_dir_recursive_absolute(out.get_base_dir())
	var written := FileAccess.open(out, FileAccess.WRITE)
	if written == null:
		push_error("bake_ways: cannot write %s" % out)
		quit(1)
		return
	written.store_buffer(text.to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP))   # a plain gzip file: Python's gzip reads it
	written.close()
	# FIX.795 step 5: a way down whose plate holds no opening, not even the small kind's (WayRules.fit_on_plate()), is a bake error with
	# its room named, never a spot at the plate's middle (the file is written first, for the rooms to be looked at).
	# Each is named; past the ceiling (RATCHET, only falls: FIX.731 grows those plates) the bake stops.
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
		quit(3)
		return
	var keys: Array = counts.keys()
	keys.sort()
	var by: PackedStringArray = []
	for key: Variant in keys:
		by.append("%s %d" % [key, counts[key]])
	var side_rows: int = ((sides as Dictionary)["rows"] as Dictionary).size()
	print("bake_ways: %d rooms' ways, %d side ways (%s) -> %s (%.1f s)" % [ends.size(), side_rows, ", ".join(by), out,
		(Time.get_ticks_msec() - started) / 1000.0])
	quit(0)

## The cave shell's rooms --shell-rooms names given to WayRules (none given: those of BakeFolder's cave_shell.bin). False, said, where
## the file holds no list.
static func give_shell() -> bool:
	var shell: String = BakeLoad.argument("shell-rooms")
	if shell.is_empty():
		return true
	var listed: Variant = JSON.parse_string(FileAccess.get_file_as_string(shell))
	if not listed is Array:
		push_error("bake_ways: %s is not a list of rooms" % shell)
		return false
	WayRules.shell_given = true
	for id: Variant in listed:
		WayRules.shell_rooms[str(id)] = true
	return true

## The "sides" section (FIX.794): {"schema", "rows": {edge key: row}} of every way through a side, as the edge step decided it (WaySides' rows()
## in bake/steps/bake_edges.gd, edges.json.gz "sides") and carried here unchanged for the game (WayRecords.sides()); nothing is decided here.
## The edge table --edges names (BakeFolder's when not given); null, said, where there is none or it has no sides. `counts` gets the rows by
## kind ("side " first).
static func _sides(counts: Dictionary) -> Variant:
	var path: String = BakeLoad.argument("edges")
	if path.is_empty():
		path = BakeFolder.named("edges.json.gz")
	if not FileAccess.file_exists(path):
		push_error("bake_ways: no edge table at %s (--edges=)" % path)
		return null
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
	var table: Variant = JSON.parse_string(bytes.decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP).get_string_from_utf8() if path.ends_with(".gz") \
			else bytes.get_string_from_utf8())
	if not table is Dictionary or not (table as Dictionary).get("sides") is Dictionary:
		push_error("bake_ways: %s has no sides section (an edge table older than FIX.793 S3: bake the edges again)" % path)
		return null
	var sides: Dictionary = (table as Dictionary)["sides"]
	for row: Variant in (sides.get("rows", {}) as Dictionary).values():
		var kind: String = "side " + str((row as Dictionary).get("kind", ""))
		counts[kind] = int(counts.get(kind, 0)) + 1
	return sides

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

## {room: {"up" | "down": record}} of every room with a way up or down: the ways its exits show, placed together as its view asks for
## them, and each other way it has (a hidden one, a space's entrance asked for alone) as a caller asking for it alone gets it.
## `counts` gets the ends by the rule that placed them.
static func records(catalogue: MapCatalogue, overlay: MapOverlay, counts: Dictionary) -> Dictionary:
	var cache: Dictionary = {}
	var result: Dictionary = {}
	# The way a space is entered by, asked of its front room as the layout seats the space (Storeys.vertical_ways()), whatever its exits show.
	var fronts: Dictionary = {}
	for space: StringName in Storeys.vertical_seating(catalogue.layout):
		var front: Dictionary = catalogue.layout.front_way(space)
		fronts["%s:%s" % [front.get("room", ""), front.get("dir", "")]] = true
	var ids: Array = catalogue.rooms.keys()
	ids.sort_custom(func(a: Variant, b: Variant) -> bool: return int(str(a)) < int(str(b)))
	for key: Variant in ids:
		var id: String = str(key)
		var exits: Dictionary = catalogue.exits_of(id)
		var own: Dictionary = {}
		var shown: Dictionary = WayRules.placed_ways(catalogue, overlay, id, [], cache)
		for direction: String in ["up", "down"]:
			if not exits.has(direction) and not fronts.has(id + ":" + direction):
				continue
			var anchor: Dictionary = shown.get(direction, {})
			if anchor.is_empty():
				anchor = (WayRules.placed_ways(catalogue, overlay, id, [direction], cache) as Dictionary).get(direction, {})
			if anchor.is_empty():
				continue
			own[direction] = WayRecords.encode(direction, anchor)
			own[direction]["room_name"] = str(catalogue.rooms[id].get("name", ""))
			var far: String = RoomWays.far_end(catalogue, id, direction)
			own[direction]["far"] = far
			# A way into a space a hand placed (its frame stands where the hand put it, so the two ends meet only where the rules put
			# them): the cave shell does not seat it off that spot (bake/way_records.py shell_spots()).
			if WayRules.into_hand_space(catalogue.layout, id, far):
				own[direction]["keep_spot"] = true
			var by: String = str(anchor.get("placed_by", ""))
			counts[by] = int(counts.get(by, 0)) + 1
		if not own.is_empty():
			result[id] = own
	return result
