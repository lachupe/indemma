extends RefCounted

# The logic of tools/geo.gd (docs/current/editor-and-map-edits.md, "From the shell: tools/geo.gd"): the geometry of a map without a screen,
# for the AI and for the shell. It loads the map and the overlay stack as the game does when it loads
# (LayoutPipeline: the catalogue, the layers merged, the land, the bridges at their banks, the rules' spaces
# from their cache, the hand's positions, the raised rooms, the water), and answers:
#
#   query room KEY               a room as JSON: its ids, cells, frame chain, size, scale, height and why,
#                                whether it is kept or stale, its exits with where they lead and whether they
#                                jump, the spaces entered from it
#   query space ID               the space as the layout lays it out, with where each of its rooms stands
#   query box X0 Y0 X1 Y1        every room and space whose rectangle touches the box (--frame=ID for a
#                                space's frame), each as above, and the exits between the rooms
#   query area NAME              the same for an area tag: its rooms, the spaces most of whose rooms are in
#                                it, and the exits between the rooms (the name as --area takes it)
#   plan FILE|-                  what a script would do and refuse, and the map after it; writes nothing
#   apply FILE|-                 the same, then the overlay written (a file beside it renamed over it) and a
#                                journal entry kept under user://geo-journal/
#   verify [--area=NAME ...]     the map report (src/runtime/map/map_measures.gd), as text or JSON
#   clashes                      every Clash (FEAT.78, OpsClashes): two rooms a rough move left in one place;
#                                refused (exit 1) while there is one, so an Edit pack closes, and main lands, with none
#   lost                         every lost hand place (FEAT.79, OpsWhere.lost()): a hand position the layout does not
#                                apply, or applies over a base that moved; refused (exit 1) while one is lost that
#                                data/lost_places_known.json does not name, so an Edit pack closes with none new
#   undo                         the newest journal entry for the file taken back, where the file still is
#                                as that entry left it
#   rekey [FILE ...] [--dry-run] the old room keys of overlay files rewritten to the keys that outlast an
#                                export (the logic that was tools/rekey_overlay.gd's, now here); with no
#                                FILE, every layer of the stack; needs only the map, not the world laid out;
#                                a schema-2 file is converted to schema 3 as well (MapOverlay.convert_v2())
#   render --view=SPEC           a picture by the capture console (tools/capture_console.gd) in a subprocess under xvfb-run, with
#          [--out=PATH]          the same overlays; prints the PNG's path. Refused where xvfb-run is
#                                missing: it never draws on the user's screen
#   normalise SPACE [--dry-run]  a miniature made a group (R4, docs/current/map-layout.md, "Groups, macros and the relax solver"): `sselect SPACE` and
#                                `sdraw group` applied as a script is, with its journal entry, which undo takes
#                                back; --dry-run plans it and writes nothing
#   relax [X0 Y0 X1 Y1]          rooms laid out again inside a box by the relax solver (docs/current/map-layout.md, "Groups, macros and the relax solver",
#          --select=KEYS|        section 6): `mselect` and `mrelax` applied as a script is, journal and undo
#          --space=ID|           included; --space=ID takes a space's rooms and the box they are drawn in, a
#          --area=NAME           miniature normalised first (`sselect`, `sdraw group`); --area=NAME an area's
#          [--frame=ID|world]    rooms (300 at most, of one frame: --frame keeps those of one) and the box round
#          [--pin=KEYS]          them; --pin, --scale,
#          [--scale=S] [--keep-order=W] [--iterations=N] [--dry-run]    --keep-order and --iterations as mrelax takes them
#
# Everything is done in functions a
# test can call in-process (tests/geo_tool_smoke.gd): use_world() takes a map and an overlay already made,
# load_world() reads them the game's way, run() takes the words of the command line.
#
# Exit codes: 0 done; 1 refused or failed, what was refused still printed; 2 a usage or load error.

const GeoJournal = preload("res://tools/lib/geo_journal.gd")
const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const MapReportTool = preload("res://tools/map_report.gd")
const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")

const DONE: int = 0
const REFUSED: int = 1
const USAGE: int = 2
## The overlay the game loads where it last used none (MapExplorer.reset_overlay()).
const DEFAULT_OVERLAY: String = OverlaySchema.GAME_OVERLAY
const USAGE_TEXT: String = """Usage: ./run.sh --headless --no-header --script tools/geo.gd -- --map=PATH [--overlay=PATH ...] [--shipped] [--json] COMMAND
  query room KEY | query space ID | query box X0 Y0 X1 Y1 [--frame=ID] | query area NAME
  plan FILE|- | apply FILE|- [--area=NAME ...] | normalise SPACE [--dry-run]
  relax [X0 Y0 X1 Y1] --select=KEYS|--space=ID|--area=NAME [--frame=ID|world] [--pin=KEYS] [--scale=S] [--keep-order=W]
    [--iterations=N] [--dry-run]
    (the box in cells, both corners inclusive; KEYS comma-separated; a dry run still costs a full layout and report,
    about 5 s a place with the normalise; --shipped writes data/overlays/layout_hand.json; undo takes back the last apply
    of the file written)
  verify [--area=NAME ...] | clashes | lost | undo | rekey [FILE ...] [--dry-run]
  render --view=NAME|NAME:ROOM:CAMERA[:BEARING:PITCH:SIZE] [--out=DIR|FILE.png] (under xvfb-run only)
See the header of tools/geo_tool.gd and docs/current/editor-and-map-edits.md, "From the shell: tools/geo.gd"."""

## The flags geo relax takes, beside --dry-run and --area= (relax_command()).
const RELAX_FLAGS: Array[String] = ["--select=", "--pin=", "--scale=", "--keep-order=", "--iterations=", "--space="]

var catalogue: MapCatalogue
var overlay: MapOverlay
var ops: GeometryOps
## The file the height statements (mstorey, mheight) are written to, put on every GeometryOps made (use_world()); a test names a copy.
var heights_path: String = GeometryOps.HEIGHTS_FILE
## The files laid, in order, and the one written: the last of them, or data/overlays/layout_hand.json with
## --shipped. "" where none is written.
var layers: Array[String] = []
var edited: String = ""
var map_path: String = ""
## The undo journal: one file an apply (tools/lib/geo_journal.gd).
var journal := GeoJournal.new()
## How long the map and its overlay took to load, in milliseconds.
var load_ms: int = 0
## The land the layout stands the world's rooms on (load_world()).
var surface: WorldSurfaceScript
## The program render runs the capture under; a test names one that does not exist to see the refusal.
var xvfb: String = "xvfb-run"
## How long render lets the capture stand still before it gives up, in seconds (the console's --watchdog).
var render_limit: int = 240

# --- Loading ---------------------------------------------------------------------------------------------

## Takes a map and an overlay made already, `edited` the file an apply writes: what a test does.
func use_world(catalogue_: MapCatalogue, overlay_: MapOverlay, edited_: String) -> void:
	catalogue = catalogue_
	overlay = overlay_
	edited = edited_
	ops = GeometryOps.new(catalogue, overlay, catalogue.layout, LayoutLand.land_sampler(catalogue.layout))
	ops.heights_path = heights_path

## The overlay the explorer last opened (user://map-loader.json), else the one it ships with.
static func user_overlay() -> String:
	if FileAccess.file_exists("user://map-loader.json"):
		var settings: Variant = JSON.parse_string(FileAccess.get_file_as_string("user://map-loader.json"))
		if settings is Dictionary and not str((settings as Dictionary).get("overlay", "")).is_empty():
			return str(settings["overlay"])
	return DEFAULT_OVERLAY

## The files laid over the map for the command line `arguments`, and the one written: --shipped writes the
## shipped spaces over the shipped layers; else every --overlay in order over the shipped layers, the last
## written, or the overlay the explorer last opened. {"layers", "edited"}.
static func stack_for(arguments: PackedStringArray) -> Dictionary:
	if "--shipped" in arguments:
		return {"layers": OverlayIO.stack(MapOverlay.SPACES), "edited": MapOverlay.SPACES}
	var named: Array[String] = HeadlessWorld.overlays(arguments)
	if named.is_empty():
		named = [HeadlessWorld.project_path(user_overlay())]
	return {"layers": HeadlessWorld.stack(named), "edited": named[named.size() - 1]}

## Reads the map and the layers as the game does when it loads, by the game's own sequence (LayoutPipeline.load()
## and commit()): the catalogue, the layers merged in order (the edited file last, or left out while it does not
## exist yet, when an apply makes it), the land from data/world/, the bridges at their banks, the rules' spaces
## from their cache and the hand's positions, the raised rooms, the water, and the spaces entered by a way up or
## down seated. The check of the hand's prop changes is left out: nothing here reads it, and verify measures the
## stale and dead positions itself. Main thread. "" or why it could not.
func load_world(map_path_: String, layers_: Array[String], edited_: String) -> String:
	var started: int = Time.get_ticks_msec()
	map_path = map_path_
	edited = edited_
	layers = layers_.duplicate()
	# HeadlessWorld.load(): the edited file is the pipeline's edited one while it exists (else it is left out of the layers).
	var result: LayoutPipeline.LayoutResult = HeadlessWorld.load(map_path, layers, edited if not edited.is_empty() else HeadlessWorld.LAST)
	if not result.error.is_empty():
		return result.error
	# Kept: the layout holds only a Callable of its height_at(), which does not keep a RefCounted alive, and a
	# plan's layout laid out again after load_world() returned stood every room of the world on no land (R4).
	surface = result.surface
	use_world(result.catalogue, result.overlay, edited)
	load_ms = Time.get_ticks_msec() - started
	return ""

# --- The command line ------------------------------------------------------------------------------------

## Runs the command line `arguments` (the words after --), loading the map where the command needs it:
## {"code": the exit code, "out": what goes to stdout, "err": what goes to stderr}.
func main(arguments: PackedStringArray) -> Dictionary:
	var words: PackedStringArray = []
	var map_arg: String = ""
	for argument: String in arguments:
		if argument.begins_with("--map="):
			map_arg = argument.trim_prefix("--map=")
		elif not argument.begins_with("--"):
			words.append(argument)
		elif not (argument in ["--json", "--shipped", "--dry-run"] or argument.begins_with("--overlay=") or argument.begins_with("--area=")
				or argument.begins_with("--frame=") or argument.begins_with("--out=") or argument.begins_with("--view=")
				or RELAX_FLAGS.any(func(flag: String) -> bool: return argument.begins_with(flag))):
			return failure("geo does not know %s.\n%s" % [argument, USAGE_TEXT])
	if words.is_empty():
		return failure(USAGE_TEXT)
	var command: String = " ".join(words.slice(0, 2)) if words[0] == "query" and words.size() > 1 else words[0]
	if command == "normalise" and words.size() != 2:
		return failure("geo normalise takes the id of one space, as geo normalise village:hobbiton.")
	if command == "relax" and not (words.size() == 1 or words.size() == 5):
		return failure("geo relax takes the box X0 Y0 X1 Y1 or none (--space and --area default it), as geo relax 159 -78 165 -76 --select=mume:2474,mume:2475.")
	if not command in ["query room", "query space", "query box", "query area", "plan", "apply", "verify", "clashes", "lost", "undo", "rekey", "render", "normalise", "relax"]:
		return failure("geo does not know the command %s.\n%s" % [" ".join(words), USAGE_TEXT])
	var stack: Dictionary = stack_for(arguments)
	if command != "undo" or not map_arg.is_empty():
		if map_arg.is_empty() or not FileAccess.file_exists(map_arg):
			return failure("geo %s needs --map=<the MMapper XML map>%s" % [command, "" if map_arg.is_empty() else "; not found: " + map_arg])
		if command == "render":
			# The capture loads the map itself, in its own process.
			map_path = map_arg
			layers = stack["layers"]
			edited = str(stack["edited"])
		elif command == "rekey":
			# Only the catalogue: the files are read as they are, old keys and all, not laid out.
			var started: int = Time.get_ticks_msec()
			var map := MapCatalogue.new()
			if not map.load_xml(map_arg):
				return failure(map.error)
			catalogue = map
			map_path = map_arg
			layers = stack["layers"]
			edited = str(stack["edited"])
			load_ms = Time.get_ticks_msec() - started
		else:
			var trouble: String = load_world(map_arg, stack["layers"], stack["edited"])
			if not trouble.is_empty():
				return failure(trouble)
	else:
		edited = str(stack["edited"])
	return run(words, arguments)

## Runs a command on the world loaded: `words` the command and its arguments, `arguments` the whole command
## line for its flags. {"code", "out", "err"}.
func run(words: PackedStringArray, arguments: PackedStringArray) -> Dictionary:
	var as_json: bool = "--json" in arguments
	var areas: PackedStringArray = []
	var frame: String = ""
	for argument: String in arguments:
		if argument.begins_with("--area="):
			areas.append(argument.trim_prefix("--area="))
		elif argument.begins_with("--frame="):
			frame = argument.trim_prefix("--frame=")
	var answer: Dictionary = {}
	match words[0]:
		"query":
			if words.size() < 3 and not (words.size() >= 2 and words[1] == "box"):
				return failure("geo query takes room KEY, space ID, box X0 Y0 X1 Y1 or area NAME.")
			match words[1]:
				"room":
					answer = query_room(words[2])
				"space":
					answer = query_space(StringName(words[2]))
				"area":
					# An area's name may hold spaces: every word after `area`.
					answer = query_area(" ".join(words.slice(2)))
				"box":
					if words.size() < 6 or not (words[2].is_valid_float() and words[3].is_valid_float() and words[4].is_valid_float() and words[5].is_valid_float()):
						return failure("geo query box takes the corners X0 Y0 X1 Y1, in cells.")
					answer = query_box(Vector2(float(words[2]), float(words[3])), Vector2(float(words[4]), float(words[5])), StringName(frame))
		"normalise":
			# A thin door onto the editor's own step: the script it amounts to, planned or applied with its journal.
			var text: String = normalise_script(words[1])
			answer = plan_script(text, areas) if "--dry-run" in arguments else apply_script(text, areas)
		"relax":
			answer = relax_command(words, arguments)
		"plan", "apply", "verify", "undo":
			if words[0] in ["plan", "apply"]:
				if words.size() < 2:
					return failure("geo %s takes a script's path, or - to read it from stdin." % words[0])
				var text: Variant = script_text(words[1])
				if text == null:
					return failure("No script at %s." % words[1])
				answer = plan_script(str(text), areas) if words[0] == "plan" else apply_script(str(text), areas)
			elif words[0] == "verify":
				answer = verify(areas)
			else:
				answer = undo()
		"clashes":
			answer = clashes()
		"lost":
			answer = lost()
		"rekey":
			var files: Array[String] = []
			for word: String in words.slice(1):
				files.append(HeadlessWorld.project_path(word))
			answer = rekey(files if not files.is_empty() else layers, "--dry-run" in arguments)
		"render":
			answer = render(arguments)
	var refused: bool = answer.has("error") or (answer.has("ok") and not bool(answer["ok"]))
	var out: String = JSON.stringify(plain(answer), "\t", true) + "\n" if as_json else text_of(words, answer)
	return {"code": REFUSED if refused else DONE, "out": out, "err": str(answer.get("error", ""))}

## Every clash of the overlay stack loaded (OpsClashes.find()): {"ok": none, "clashes": [{"rooms": keys, "frame", "at"}],
## "report": mclashes' text}.
func clashes() -> Dictionary:
	var found: Array[Dictionary] = OpsClashes.find(ops)
	var listed: Array = []
	for clash: Dictionary in found:
		var keys: Array = []
		for room: Variant in clash["rooms"]:
			keys.append(SpaceNesting.key_of(catalogue.layout, str(room)))
		listed.append({"rooms": keys, "frame": str(clash["frame"]), "at": GeometryOps.cell_array(clash["at"])})
	return {"ok": found.is_empty(), "clashes": listed, "report": OpsClashes.report(ops)}

## Every lost hand place of the overlay stack loaded (OpsWhere.lost()): {"ok": none lost but those of the known list
## (OpsWhere.known_lost()), "lost": [{"room": key, "frame", "reason", "known"}], "new": how many are not on that list,
## "report": mstale's list and that count}.
func lost() -> Dictionary:
	var known: Dictionary[String, String] = OpsWhere.known_lost_rooms(ops)
	var found: Array[Dictionary] = OpsWhere.lost(ops)
	var listed: Array = []
	var fresh: int = 0
	for item: Dictionary in found:
		var room: String = str(item["room"])
		var key: String = SpaceNesting.key_of(catalogue.layout, room)
		listed.append({"room": key, "frame": str(item["frame"]), "reason": str(item["reason"]), "known": known.has(room)})
		fresh += 0 if known.has(room) else 1
	var report: String = OpsWhere.lost_report(ops)
	if not found.is_empty():
		report += "\n%d of them not among the known lost places of %s%s" % [fresh, OpsWhere.KNOWN_LOST_PATH,
			": the pack closes with none of those" if fresh > 0 else ""]
	return {"ok": fresh == 0, "lost": listed, "new": fresh, "report": report}

static func failure(why: String) -> Dictionary:
	return {"code": USAGE, "out": "", "err": why}

## A script's text: a file (a path of the project, user:// or absolute), or stdin for "-"; null where there is
## none.
static func script_text(path: String) -> Variant:
	if path == "-":
		var read: PackedStringArray = []
		for i: int in range(100000):
			var line: String = OS.read_string_from_stdin()
			if line.is_empty():
				break
			read.append(line.trim_suffix("\n"))
		return "\n".join(read)
	var file: String = HeadlessWorld.project_path(path)
	return FileAccess.get_file_as_string(file) if FileAccess.file_exists(file) else null

# --- Queries -----------------------------------------------------------------------------------------------

## A room as JSON: its key and ids, name and area, MMapper's cell, its frame and the spaces round it outward,
## its cell (`at`) and size in that frame and the scale it is drawn at, its height and where that came from,
## why it stands where it does, whether a hand keeps it, why its hand position is not applied, its exits and
## the spaces entered from it. {"error"} where the map has no such room.
func query_room(word: String) -> Dictionary:
	var room: String = ops.resolve_room(word, true)
	if room.is_empty():
		return {"error": "No room %s in this map." % word}
	var layout: MapLayout = catalogue.layout
	var key: String = SpaceNesting.key_of(layout, room)
	var server: String = str(catalogue.rooms[room].get("server_id", ""))
	var chain: Array = []
	var scale: float = 1.0
	var drawn_apart: bool = false
	var up: StringName = layout.frame_of(room)
	while up != MapLayout.WORLD and chain.size() < 16:
		chain.append(str(up))
		var record: Dictionary = layout.space(up)
		if record.is_empty():
			break
		# A miniature is drawn small in the frame round it; an instance or a hidden space apart, at full size.
		if not drawn_apart and str(record.get("display", "")) == "miniature":
			scale *= float(record.get("scale", 1.0))
		else:
			drawn_apart = true
		up = record.get("parent", MapLayout.WORLD)
	var moved: Dictionary = layout.moved(room)
	var why: Dictionary = {"placed_by": "map", "evidence": "MMapper's cell" if layout.frame_of(room) == MapLayout.WORLD else "the space's own layout"}
	if not moved.is_empty():
		why = {"placed_by": str(moved.get("by", "rule")), "evidence": str(moved.get("evidence", "")) if moved.get("by") == "hand" else "%s: %s" % [moved.get("rule", ""), moved.get("evidence", "")]}
	elif layout.kept(room):
		why = {"placed_by": "hand", "evidence": "kept where the map has it by hand"}
	# Why its hand position is not applied, where the map moved the room since or its space is gone; a
	# position kept for another frame the room is not in now is not stale.
	var stale: Variant = null
	var off: Dictionary = OpsWhere.off_lines(ops)
	for kind: String in ["stale", "dead"]:
		for item: Dictionary in off[kind]:
			if str(item["room"]) == room:
				stale = str(item["reason"])
	var record: Dictionary = layout.elevation_record(room)
	var spaces: Array = []
	for id: StringName in SpaceNesting.fronts_from(layout, room):
		spaces.append(str(id))
	return {"key": key, "ids": {"mume": server if not server.is_empty() else null, "map": room, "fp": key if key.begins_with("fp:") else null},
		"name": str(catalogue.rooms[room]["name"]), "area": MapMeasures.room_area(catalogue, room), "mmapper_cell": cell_json(layout.mmapper_cell(room)),
		"frame": str(layout.frame_of(room)), "chain": chain, "at": cell_json(layout.cell_of(room)), "size": [layout.size_of(room).x, layout.size_of(room).y],
		"scale": snappedf(scale, 0.0001), "elevation": {"value": snappedf(layout.ground.raise_of(room), 0.01), "origin": record.get("origin") if record.has("origin") else null},
		"why": why, "kept": layout.kept(room), "stale": stale, "exits": exits_of(room), "spaces_entered": spaces}

## A room's exits, each {"dir", "to": the key, "to_at": its cell, "to_frame" where it is in another frame,
## "beside": whether a step along it could be walked, "jump": how many cells apart they stand where it cannot,
## else 0}. As the map report measures a jump: west, north, east and south to a room of the same frame not
## across that side; up and down only to a room on the same level of the same frame, across none of its sides.
func exits_of(room: String) -> Array:
	var layout: MapLayout = catalogue.layout
	var found: Array = []
	for direction: String in MapMeasures.DIRECTIONS:
		for other: String in catalogue.targets(room, direction):
			var exit: Dictionary = {"dir": direction, "to": SpaceNesting.key_of(layout, other), "to_at": cell_json(layout.cell_of(other)), "beside": false, "jump": 0}
			var cell: Vector3i = layout.cell_of(room)
			var there: Vector3i = layout.cell_of(other)
			var apart: int = absi(cell.x - there.x) + absi(cell.y - there.y) + absi(cell.z - there.z)
			if layout.frame_of(other) != layout.frame_of(room):
				exit["to_frame"] = str(layout.frame_of(other))
			elif direction in MapLayout.HORIZONTAL:
				exit["beside"] = other in layout.beside(room, MapLayout.HORIZONTAL.find(direction))
				exit["jump"] = 0 if exit["beside"] or other == room else apart
			else:
				var stacked: bool = other in (RectIndex.above(layout, room) if direction == "up" else RectIndex.below(layout, room))
				var level: bool = there.z == cell.z
				exit["beside"] = stacked or (level and MapMeasures.beside_any(layout, room, other))
				exit["jump"] = apart if level and not exit["beside"] and other != room else 0
			found.append(exit)
	return found

## A space as the layout lays it out (MapLayout.space()), plus where each of its rooms stands in its frame,
## {key: cell}; where it is known but not laid out, why, and what the overlay and the rules say of it.
## {"error"} where it is neither.
func query_space(id: StringName) -> Dictionary:
	var layout: MapLayout = catalogue.layout
	var record: Dictionary = layout.space(id)
	if record.is_empty():
		if not ops.known_space(id):
			return {"error": "No space %s is laid out or named in the overlay." % id}
		return {"id": str(id), "laid_out": false, "reason": ops.unlaid_reason(id), "entry": overlay.space_entry(str(id)),
			"derived": layout.derived.get(id, {})}
	var result: Dictionary = record.duplicate()
	var at: Dictionary = {}
	for room: String in SpaceNesting.members_of(layout, id):
		at[SpaceNesting.key_of(layout, room)] = cell_json(layout.cell_of(room))
	result["rooms_at"] = at
	result["laid_out"] = true
	return result

## Every room of a frame (the world where `frame` is &"") whose cells touch the box `low` to `high`, in cells,
## each as query_room() gives it; every space standing in that frame whose footprint touches it, each as
## query_space() gives it; and the exits between those rooms.
func query_box(low: Vector2, high: Vector2, frame: StringName = &"") -> Dictionary:
	var layout: MapLayout = catalogue.layout
	var box_low := Vector2(minf(low.x, high.x), minf(low.y, high.y))
	var box_high := Vector2(maxf(low.x, high.x), maxf(low.y, high.y))
	var inside: Array[String] = []
	for room: String in catalogue.rooms:
		if layout.frame_of(room) != frame or layout.deathtrap(room):
			continue
		for cell: Vector3i in RoomPositions.covered_cells(layout, room):
			if cell.x >= box_low.x and cell.x <= box_high.x and cell.y >= box_low.y and cell.y <= box_high.y:
				inside.append(room)
				break
	var found: Array[StringName] = []
	for id: StringName in SpaceNesting.space_ids(layout):
		var record: Dictionary = layout.space(id)
		if record.get("parent", MapLayout.WORLD) != frame or SpaceEntries.front_room(record).is_empty():
			continue
		# The front Portal's rectangle as place() fitted it (LayoutPlacement.put_fit()), in cells of the frame.
		var fit: Dictionary = record.get("front_fit", {})
		var middle: Vector2 = fit.get("at", Vector2.ZERO)
		var half: Vector2 = LayoutPlacement.fit_units(record, Vector2.ONE * Grid.SIZE) / Grid.SIZE * 0.5
		if middle.x + half.x >= box_low.x - 0.5 and middle.x - half.x <= box_high.x + 0.5 and middle.y + half.y >= box_low.y - 0.5 and middle.y - half.y <= box_high.y + 0.5:
			found.append(id)
	var result: Dictionary = {"frame": str(frame), "box": [box_low.x, box_low.y, box_high.x, box_high.y]}
	result.merge(gathered(inside, found))
	return result

## query area: every room whose area tag is `name` (as --area compares it: without case or a leading "the"),
## each as query_room() gives it; every space laid out whose rooms are mostly of that area, each as
## query_space() gives it; and the exits between those rooms. A deathtrap is left out, as the box leaves it.
## {"error"} where no room of the map carries the tag.
func query_area(name: String) -> Dictionary:
	var layout: MapLayout = catalogue.layout
	var wanted: String = MapMeasures.normal_area(name)
	var area_of: Dictionary[String, String] = {}
	var inside: Array[String] = []
	var tag: String = ""
	for room: String in catalogue.rooms:
		area_of[room] = MapMeasures.room_area(catalogue, room)
		if MapMeasures.normal_area(area_of[room]) == wanted:
			tag = area_of[room]
			if not layout.deathtrap(room):
				inside.append(room)
	if tag.is_empty():
		return {"error": "No room of this map is in the area %s." % name}
	var found: Array[StringName] = []
	for id: StringName in SpaceNesting.space_ids(layout):
		if MapMeasures.normal_area(MapMeasures.area_of_space(layout, id, area_of)) == wanted:
			found.append(id)
	var result: Dictionary = {"area": tag}
	result.merge(gathered(inside, found))
	return result

## What query box and query area answer for the rooms `inside` and the spaces `found`: {"rooms": each as
## query_room() gives it, in natural order of map id, "spaces": each as query_space() gives it, "exits": those
## between the rooms, {"from", "dir", "to", "jump"}}.
func gathered(inside: Array[String], found: Array[StringName]) -> Dictionary:
	var layout: MapLayout = catalogue.layout
	var sorted: Array[String] = inside.duplicate()
	sorted.sort_custom(func(a: String, b: String) -> bool: return a.naturalnocasecmp_to(b) < 0)
	var rooms: Array = []
	var chosen: Dictionary[String, bool] = {}
	for room: String in sorted:
		chosen[room] = true
		rooms.append(query_room("map:" + room))
	var spaces: Array = []
	for id: StringName in found:
		spaces.append(query_space(id))
	var between: Array = []
	for room: String in sorted:
		for exit: Dictionary in exits_of(room):
			var other: String = SpaceNesting.resolve_key(layout, str(exit["to"]))
			if other.is_empty():
				other = str(exit["to"])
			if chosen.has(other):
				between.append({"from": SpaceNesting.key_of(layout, room), "dir": exit["dir"], "to": exit["to"], "jump": exit["jump"]})
	return {"rooms": rooms, "spaces": spaces, "exits": between}

# --- Plan, apply, undo ---------------------------------------------------------------------------------------

## The lines of a script as the operations take them (GeometryOps.script_lines()), with their numbers.
static func script_entries(text: String) -> Array[Dictionary]:
	return GeometryOps.script_lines(text)

## plan: what a script would do and refuse (GeometryOps.plan()), with nothing written: {"ok", "steps":
## [{"line": its number in the script, "text", "ok", "code", "message", "blocking", "blocking_keys", "warning",
## "diff"}], "diff": the steps' merged, by overlay key, "after": the map after it}. A room is named with its
## prefix; a bare number is refused.
## `raw`, where given, receives the map after it with its whole report ("after"), which the plan shown leaves out.
func plan_script(text: String, areas: PackedStringArray = PackedStringArray(), raw: Dictionary = {}) -> Dictionary:
	var entries: Array[Dictionary] = script_entries(text)
	var lines: Array[String] = []
	for entry: Dictionary in entries:
		lines.append(str(entry["text"]))
	var planned: Dictionary = ops.plan(lines, GeometryOps.Selection.new(), false, areas)
	raw["after"] = planned.get("after", {})
	return shown_plan(planned, entries)

## normalise SPACE: the script that makes a miniature a group, as the editor would type it (GeometryOps.group_space()).
static func normalise_script(space: String) -> String:
	return "# geo normalise %s\nsselect %s\nsdraw group\n" % [space, space]

## relax [X0 Y0 X1 Y1] --select=KEYS | --space=ID | --area=NAME [--frame=ID|world] [--pin=KEYS] [--scale=S] [--keep-order=W]
## [--iterations=N] [--dry-run]: a thin door onto mrelax (GeometryOps.relax_rooms()), as normalise is onto sdraw group:
## the script -- `sselect ID` and `sdraw group` first for a miniature's --space, whose rooms' lines are written in its
## own frame, then `mselect` the rooms and `mrelax` the box -- planned, or applied with its journal. With no box,
## --space and --area take the box of whole cells round the rectangles the rooms are drawn in. Refused above 300
## rooms, and for an area whose rooms lie in several frames (named), unless --frame keeps those of one. The answer is the plan's or the apply's, with
## "relax": {"rooms", "box", "script", "jumps_before", "jumps_after": the report's jumps between two of the rooms before
## and after, -1 where not measured}; what the solver says is the mrelax step's warning.
func relax_command(words: PackedStringArray, arguments: PackedStringArray) -> Dictionary:
	var layout: MapLayout = catalogue.layout
	var flags: Dictionary = {}
	var areas: PackedStringArray = []
	for argument: String in arguments:
		for flag: String in RELAX_FLAGS:
			if argument.begins_with(flag):
				flags[flag] = argument.trim_prefix(flag)
		if argument.begins_with("--area="):
			areas.append(argument.trim_prefix("--area="))
	var ways: int = (1 if flags.has("--select=") else 0) + (1 if flags.has("--space=") else 0) + (0 if areas.is_empty() else 1)
	if ways != 1 or areas.size() > 1:
		return {"ok": false, "error": "geo relax takes the rooms one way: --select=KEYS, --space=ID or one --area=NAME."}
	var box_words: PackedStringArray = words.slice(1)
	for word: String in box_words:
		if not word.is_valid_float():
			return {"ok": false, "error": "geo relax takes the box X0 Y0 X1 Y1 in cells; %s is no number." % word}
	var prefix: Array[String] = []
	var members: Array[String] = []
	if flags.has("--space="):
		var id := StringName(str(flags["--space="]))
		if layout.space(id).is_empty():
			return {"ok": false, "error": "No space %s is laid out." % id}
		members = SpaceNesting.members_of(layout, id)
		if str(layout.space(id).get("display", "")) == "miniature" and not layout.is_group(id):
			# Its rooms' lines are written in its own frame; the group's are the world's, where the box is.
			prefix = ["sselect " + str(id), "sdraw group"]
	elif not areas.is_empty():
		var wanted: String = MapMeasures.normal_area(areas[0])
		# --frame=ID (or world) keeps only the area's rooms whose lines are written in that frame: on adra.xml every area
		# of at most 300 rooms has rooms in miniatures or instances too.
		var only: String = ""
		for argument: String in arguments:
			if argument.begins_with("--frame="):
				only = argument.trim_prefix("--frame=")
		for room: String in catalogue.rooms:
			if not layout.deathtrap(room) and MapMeasures.normal_area(MapMeasures.room_area(catalogue, room)) == wanted \
					and (only.is_empty() or str(layout.space_of(room)) == ("" if only == "world" else only)):
				members.append(room)
		if members.is_empty():
			return {"ok": false, "error": "No room of this map is in the area %s%s." % [areas[0], "" if only.is_empty() else " in the frame " + only]}
		var frames: Array[String] = []
		for room: String in members:
			var frame: String = str(layout.space_of(room)) if layout.space_of(room) != MapLayout.WORLD else "world"
			if not frame in frames:
				frames.append(frame)
		if frames.size() > 1:
			frames.sort()
			return {"ok": false, "error": "The area %s has rooms in %d frames (%s); relax lays out rooms of one frame: --frame=ID (or world) takes the area's rooms of one, --space or --select others." % [
				areas[0], frames.size(), ", ".join(PackedStringArray(frames))]}
	else:
		for key: String in str(flags["--select="]).replace(",", " ").split(" ", false):
			var room: String = ops.resolve_room(key, false)
			if room.is_empty():
				return {"ok": false, "error": "No room %s in this map (a room is named with its prefix, as mume:2474 or map:2474)." % key}
			if not room in members:
				members.append(room)
	if members.is_empty():
		return {"ok": false, "error": "geo relax has no rooms to lay out."}
	if members.size() > RelaxSolver.MOST_ROOMS:
		return {"ok": false, "error": "geo relax lays out at most %d rooms at a time, and %d were given: it is not a map-wide tool." % [RelaxSolver.MOST_ROOMS, members.size()]}
	members.sort_custom(func(a: String, b: String) -> bool: return int(a) < int(b))
	if box_words.is_empty():
		if flags.has("--select="):
			return {"ok": false, "error": "geo relax --select takes the box X0 Y0 X1 Y1; --space and --area default it."}
		var bounds: Rect2 = layout.rect_of(members[0])
		for room: String in members:
			bounds = bounds.merge(layout.rect_of(room))
		box_words = [str(floori(bounds.position.x + 0.5 + 0.001)), str(floori(bounds.position.y + 0.5 + 0.001)),
			str(ceili(bounds.end.x - 0.5 - 0.001)), str(ceili(bounds.end.y - 0.5 - 0.001))]
	var relax_line: String = "mrelax " + " ".join(box_words)
	for pair: Array in [["--scale=", "scale"], ["--keep-order=", "order"], ["--iterations=", "iterations"]]:
		if flags.has(pair[0]):
			relax_line += " %s %s" % [pair[1], flags[pair[0]]]
	if flags.has("--pin="):
		var pins: PackedStringArray = []
		for key: String in str(flags["--pin="]).replace(",", " ").split(" ", false):
			var room: String = ops.resolve_room(key, false)
			if room.is_empty():
				return {"ok": false, "error": "No room %s in this map to pin." % key}
			pins.append("map:" + room)
		relax_line += " pin " + " ".join(pins)
	var keys: PackedStringArray = []
	for room: String in members:
		keys.append("map:" + room)
	var lines: PackedStringArray = ["# geo relax %s" % " ".join(arguments)]
	lines.append_array(PackedStringArray(prefix))
	lines.append("mselect " + " ".join(keys))
	lines.append(relax_line)
	var text: String = "\n".join(lines) + "\n"
	var before: int = jumps_among(layout, members)
	var raw: Dictionary = {}
	var dry: bool = "--dry-run" in arguments
	var answer: Dictionary = plan_script(text, areas, raw) if dry else apply_script(text, areas, raw)
	answer["dry_run"] = dry
	var after: int = -1
	var report: Variant = (raw.get("after", {}) as Dictionary).get("report")
	if report is Dictionary and (report as Dictionary).has("jumps"):
		after = 0
		for jump: Dictionary in report["jumps"]:
			if str(jump["rooms"][0]) in members and str(jump["rooms"][1]) in members:
				after += 1
	answer["relax"] = {"rooms": members.size(), "box": Array(box_words), "script": text, "jumps_before": before, "jumps_after": after}
	return answer

## How many pairs of `members` an exit joins that the map report counts as a jump in `layout` (MapMeasures.jumps(),
## for these rooms only): a way across between two rooms not beside each other, a way up or down between two of one
## storey and lift that are not beside each other.
func jumps_among(layout: MapLayout, members: Array[String]) -> int:
	var inside: Dictionary[String, bool] = {}
	for room: String in members:
		inside[room] = true
	var pairs: Dictionary[String, bool] = {}
	for id: String in members:
		if layout.deathtrap(id):
			continue
		var exits: Dictionary = catalogue.rooms[id]["exits"]
		for direction: String in exits:
			var side: int = Grid.SIDES.find(direction)
			if side < 0 and direction != "up" and direction != "down":
				continue
			for target: String in catalogue.targets(id, direction):
				if target == id or not inside.has(target) or layout.deathtrap(target) or layout.frame_of(target) != layout.frame_of(id):
					continue
				if side >= 0:
					if target in layout.beside(id, side) or (layout.space_of(id) != layout.space_of(target) and RectIndex.adjacent(layout, id, target, side)):
						continue
				elif layout.cell_of(target).z != layout.cell_of(id).z or not layout.ground.same_band(id, target) or MapMeasures.beside_any(layout, id, target) \
						or LayoutLand.under_bridge(layout, id) == target or LayoutLand.under_bridge(layout, target) == id:
					continue
				pairs[(id + ">" + target) if int(id) < int(target) else (target + ">" + id)] = true
	return pairs.size()

## apply: plan() and, where no line is refused, the same lines run against the overlay and the file written
## (AtomicFile.write_text(): a file beside it renamed over it), with a journal entry that undo() takes back.
func apply_script(text: String, areas: PackedStringArray = PackedStringArray(), raw: Dictionary = {}) -> Dictionary:
	if edited.is_empty():
		return {"ok": false, "error": "No overlay file to write."}
	var entries: Array[Dictionary] = script_entries(text)
	var lines: Array[String] = []
	for entry: Dictionary in entries:
		lines.append(str(entry["text"]))
	var before_text: Variant = FileAccess.get_file_as_string(edited) if FileAccess.file_exists(edited) else null
	var file_texts: Dictionary = files_now()
	var applied: Dictionary = ops.apply(lines, GeometryOps.Selection.new(), false, areas)
	raw["after"] = applied.get("after", {})
	var shown: Dictionary = shown_plan(applied, entries)
	shown["written"] = false
	if not bool(applied["ok"]) or not bool(applied["applied"]):
		return shown
	var result: Error = OverlayIO.save_file(overlay, edited)
	if result != OK:
		ops.write(applied["diff"], true)
		shown["ok"] = false
		shown["error"] = "Could not write %s (%s); nothing was written." % [edited, error_string(result)]
		return shown
	var step: EditStep = EditStep.of(applied["diff"])
	var sides: Dictionary = step.to_json(overlay_key)
	var entry := GeoJournal.Entry.new()
	entry.overlay = edited
	entry.file = ProjectSettings.globalize_path(edited)
	entry.lines = lines
	entry.before = sides["before"]
	entry.after = sides["after"]
	entry.written = Time.get_datetime_string_from_system()
	entry.text_before = before_text
	entry.md5_after = FileAccess.get_md5(edited)
	# The files besides the overlay the step wrote (the height statements), each as it was and as the apply left it.
	for file: String in step.files(ops):
		entry.files.append({"path": file, "text_before": file_texts.get(file), "md5_after": FileAccess.get_md5(file) if FileAccess.file_exists(file) else ""})
	shown["written"] = true
	shown["journal"] = journal.write(entry)
	return shown

## A plan or an apply as the tool prints it, rooms by their overlay keys.
func shown_plan(planned: Dictionary, entries: Array[Dictionary]) -> Dictionary:
	var steps: Array = []
	var index: int = 0
	for step: Dictionary in planned["steps"]:
		var result: GeometryOps.OpResult = step["result"]
		steps.append({"line": int(entries[index]["line"]) if index < entries.size() else 0, "text": step["line"], "ok": result.ok, "code": str(result.code),
			"message": result.message, "blocking": Array(result.blocking), "blocking_keys": keys_of(result.blocking), "warning": step.get("warning", ""),
			"diff": {"rooms": keyed(result.diff, "rooms"), "spaces": result.diff.get("spaces", {})}})
		index += 1
	var after: Dictionary = (planned.get("after", {}) as Dictionary).duplicate()
	after.erase("report")
	return {"ok": bool(planned["ok"]), "steps": steps, "diff": {"rooms": keyed(planned["diff"], "rooms"), "spaces": planned["diff"].get("spaces", {})},
		"after": after}

## The rooms among ids by their overlay keys, the rest as they are.
func keys_of(ids: Array) -> Array:
	var found: Array = []
	for id: Variant in ids:
		found.append(SpaceNesting.key_of(catalogue.layout, str(id)) if catalogue.rooms.has(str(id)) else str(id))
	return found

## A diff group's entries by overlay key, both sides.
func keyed(diff: Dictionary, group: String) -> Dictionary:
	var found: Dictionary = {}
	for key: Variant in diff.get(group, {}):
		found[overlay_key(str(key)) if group == "rooms" else str(key)] = diff[group][key]
	return found

## A room's overlay key, a map id as it is where the map has no such room.
func overlay_key(id: String) -> String:
	return SpaceNesting.key_of(catalogue.layout, id) if catalogue.rooms.has(id) else id

## The text of each file besides the overlay an apply may write now (the heights file; null where it is not there), by path.
func files_now() -> Dictionary:
	var texts: Dictionary = {}
	if ops != null and not ops.heights_path.is_empty():
		texts[ProjectSettings.globalize_path(ops.heights_path)] = FileAccess.get_file_as_string(ops.heights_path) if FileAccess.file_exists(ops.heights_path) else null
	return texts

## Reads the layers again as they are on disk now, the edited file last: what undo compares with the journal,
## where another hand may have changed the file since. "" or why it could not.
func reload_overlay() -> String:
	if layers.is_empty():
		return ""
	var laid: Array[String] = layers.duplicate()
	var editing: bool = true
	if not edited.is_empty() and not FileAccess.file_exists(edited):
		laid.erase(edited)
		editing = false
	var fresh := MapOverlay.new()
	if not OverlayIO.load_files(fresh, laid, catalogue, editing):
		return fresh.error
	use_world(catalogue, fresh, edited)
	return ""

## undo: takes the newest journal entry for the file back, as an EditStep (rooms, spaces and the height statements).
## Where the overlay is as that apply left it, it is written back as it was, byte for byte; where it changed since only
## elsewhere, the entries the apply touched are put back as they were, where they still say what the apply wrote; else
## it is refused. The same for each file besides (the heights file, the entry's "files"; an entry from before heights
## has none): as the apply left it, it is written back byte for byte, else the statements are put back where they
## still are what the apply wrote. The entry is kept, renamed .undone.
func undo() -> Dictionary:
	var entries: Array[GeoJournal.Entry] = journal.entries_for(ProjectSettings.globalize_path(edited))
	if entries.is_empty():
		return {"ok": false, "error": "Nothing in the journal (%s) to undo for %s." % [journal.dir, edited]}
	var entry: GeoJournal.Entry = entries[0]
	var path: String = entry.path
	var now: String = FileAccess.get_md5(edited) if FileAccess.file_exists(edited) else ""
	var result: Dictionary = {"ok": true, "journal": path, "overlay": edited, "script": entry.lines}
	var exact: bool = now == entry.md5_after
	var changed: PackedStringArray = []
	if not exact:
		if catalogue == null:
			return {"ok": false, "error": "%s changed since %s; name the map with --map= to take back only the entries it touched." % [edited, path]}
		var trouble: String = reload_overlay()
		if not trouble.is_empty():
			return {"ok": false, "error": trouble}
		for group: String in ["rooms", "spaces"]:
			for key: Variant in entry.after.get(group, {}):
				var id: String = SpaceNesting.resolve_key(catalogue.layout, str(key)) if group == "rooms" else str(key)
				var current: Dictionary = overlay.room_entry(id) if group == "rooms" else overlay.space_entry(id)
				var same: bool = OverlayIO.same(current, entry.after[group][key])
				if id.is_empty() or not same:
					changed.append(str(key))
	var step: EditStep = EditStep.from_json(entry.to_dict(), func(key: String) -> String:
		return SpaceNesting.resolve_key(catalogue.layout, key) if catalogue != null else "")
	# The other files: those as the apply left them are written back whole; for the rest the statements must be as written.
	var spent: Array[Dictionary] = []
	for file: Variant in entry.files:
		var held: Dictionary = file
		var at: String = str(held.get("path", ""))
		var md5: String = FileAccess.get_md5(at) if FileAccess.file_exists(at) else ""
		if md5 == str(held.get("md5_after", "")):
			spent.append(held)
		elif ops == null or ProjectSettings.globalize_path(ops.heights_path) != at or not step.has_heights() \
				or JSON.stringify(OpsHeights.statements(ops), "", true) != JSON.stringify(entry.after.get("heights", []), "", true):
			changed.append(at.get_file())
	if not changed.is_empty():
		return {"ok": false, "error": "%s changed since %s was applied, in %s; nothing was undone." % [edited, path, ", ".join(changed)]}
	if exact:
		var before: Variant = entry.text_before
		var written: Error = OK
		if before == null:
			written = DirAccess.remove_absolute(ProjectSettings.globalize_path(edited))
		else:
			written = AtomicFile.write_text(edited, str(before))
		if written != OK:
			return {"ok": false, "error": "Could not write %s (%s)." % [edited, error_string(written)]}
		result["how"] = "the file as it was before"
		if ops != null and not spent.size() == entry.files.size():
			step.walk(true, {"heights": func(list: Array) -> void: OpsHeights.store(ops, list)})
	else:
		step.apply(ops, true)
		var saved: Error = OverlayIO.save_file(overlay, edited)
		if saved != OK:
			return {"ok": false, "error": "Could not write %s (%s)." % [edited, error_string(saved)]}
		result["how"] = "the entries it touched, the rest of the file as it is"
	for held: Dictionary in spent:
		var at: String = str(held["path"])
		var text: Variant = held.get("text_before")
		var restored: Error = DirAccess.remove_absolute(at) if text == null else AtomicFile.write_text(at, str(text))
		if restored != OK:
			return {"ok": false, "error": "Could not write %s (%s)." % [at, error_string(restored)]}
		if ops != null:
			ops.heights = {}
	DirAccess.rename_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(path.get_basename() + ".undone"))
	return result

# --- Verify ---------------------------------------------------------------------------------------------------

## verify: the map report (MapMeasures.measure()) of the world loaded, for `areas` or every room, with what was
## measured. Exits 0 whatever it counts.
func verify(areas: PackedStringArray = PackedStringArray()) -> Dictionary:
	var report: Dictionary = MapMeasures.measure(catalogue, catalogue.layout, overlay, areas)
	report.merge({"tool": "tools/geo.gd verify", "map": map_path.get_file(), "map_sha256": catalogue.source_hash, "map_rooms": catalogue.rooms.size(),
		"layers": layers, "spaces_laid_out": SpaceNesting.space_ids(catalogue.layout).size()})
	return report

# --- Rekey ------------------------------------------------------------------------------------------------------
#
# The old room keys of overlay files rewritten to the keys that outlast an export of the map (docs/current/map-layout.md, "The grid and the catalogue",
# "Keys"): what was tools/rekey_overlay.gd, which now calls these. A room MUME gave no id was keyed by its map id,
# which the next export numbers afresh; it is keyed by its fingerprint now, `fp:<twelve hex>`. Every room key is
# rewritten wherever a file holds one: the rooms section; a space's rooms, add, remove, seed and anchor; and a
# space's own id and the frame of a room's position or size, where they embed a room's key. A map id is read as
# the room with that id in the map named, which must be the export the file was written against; an entry that
# recorded its `server_id` is keyed by that id; `local:<hash>:<map id>` only against the export with that hash.
# A key the map cannot resolve is kept and said. Two keys that come to name one room are merged as the game
# merges them (MapOverlay.bind_rooms()). A file that needs nothing is not written; one that does is written whole
# in the editor's layout and read back through the overlay's own checks before it replaces the file.

## rekey: each of `files` rekeyed against the map loaded, and written unless `dry_run`: {"ok", "map", "census":
## census_line(), "dry_run", "files": [{"path", "changes", "kept", "counts", "written", "summary", "error"}]}.
func rekey(files: Array[String], dry_run: bool = false) -> Dictionary:
	var result: Dictionary = {"ok": true, "map": map_path.get_file(), "census": census_line(catalogue, map_path), "dry_run": dry_run, "files": []}
	var failed: PackedStringArray = []
	for path: String in files:
		var outcome: Dictionary = rekey_file(path, catalogue, dry_run)
		var error: String = str(outcome.get("error", ""))
		(result["files"] as Array).append({"path": path, "changes": outcome.get("changes", []), "kept": outcome.get("kept", []),
			"counts": outcome.get("counts", {}), "written": bool(outcome.get("written", false)), "error": error,
			"summary": summary(outcome, dry_run) if error.is_empty() else ""})
		if not error.is_empty():
			failed.append("%s: %s" % [path, error])
	if not failed.is_empty():
		result["ok"] = false
		result["error"] = "; ".join(failed)
	return result

## What the map's fingerprints came to, in a line.
static func census_line(map: MapCatalogue, path_of_map: String) -> String:
	var census: Dictionary = map.fingerprint_census
	return "%s: %d rooms, %d without a MUME id: %d keyed by their own fingerprint, %d by it with their neighbours' descriptions, %d alike to another and keyed by this export's map id%s" % [
		path_of_map.get_file(), map.rooms.size(), int(census.get("rooms", 0)), int(census.get("unique", 0)),
		int(census.get("extended", 0)), int(census.get("ambiguous", 0)),
		"; %d rooms carried MMapper's fingerprint" % map.fingerprints_carried if map.fingerprints_carried > 0 else ""]

## The counts of one file's outcome, in words.
static func summary(outcome: Dictionary, dry_run: bool) -> String:
	var counts: Dictionary = outcome["counts"]
	var total: int = 0
	var parts: PackedStringArray = []
	for what: String in ["sized", "rooms", "members", "anchors", "seeds", "spaces", "frames", "merged"]:
		if int(counts.get(what, 0)) > 0:
			parts.append("%d %s" % [int(counts[what]), what])
			total += int(counts[what])
	if total == 0:
		return "nothing to rekey%s" % (", %d kept as they are" % (outcome["kept"] as Array).size() if not (outcome["kept"] as Array).is_empty() else "")
	var done: String = "would change" if dry_run else ("changed" if bool(outcome.get("written", false)) else "not written")
	return "%s %d keys (%s)%s" % [done, total, ", ".join(parts),
		", %d kept as they are" % (outcome["kept"] as Array).size() if not (outcome["kept"] as Array).is_empty() else ""]

## Rekeys the file at `path` against `map`, and writes it unless `dry_run` or nothing needed it:
## rekey_text()'s outcome, with "written".
static func rekey_file(path: String, map: MapCatalogue, dry_run: bool = false) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"error": "no such file"}
	var original: String = FileAccess.get_file_as_string(path)
	var outcome: Dictionary = rekey_text(original, map)
	outcome["written"] = false
	if not str(outcome.get("error", "")).is_empty() or dry_run or (outcome["changes"] as Array).is_empty():
		return outcome
	var text: String = outcome["text"]
	var probe: String = path + ".check"
	if AtomicFile.write_text(probe, text) != OK:
		outcome["error"] = "cannot write beside the file"
		return outcome
	var check := MapOverlay.new()
	var readable: bool = not OverlayIO.read_file(check, probe).is_empty()
	DirAccess.remove_absolute(probe)
	if not readable:
		outcome["error"] = "the rekeyed file would not read back: " + check.error
		return outcome
	if AtomicFile.write_text(path, text) != OK:
		outcome["error"] = "cannot write the file"
		return outcome
	outcome["written"] = true
	return outcome

## An overlay file's text rekeyed against `map`: {"text": the file laid out as the editor writes it,
## "changes": a line for each key rewritten, "kept": a line for each key left because the map cannot
## rewrite it, "counts": {"rooms", "members", "anchors", "seeds", "spaces", "frames", "merged"}, "error"}.
static func rekey_text(text: String, map: MapCatalogue) -> Dictionary:
	var outcome: Dictionary = {"text": text, "changes": [], "kept": [], "error": "",
		"counts": {"rooms": 0, "members": 0, "anchors": 0, "seeds": 0, "spaces": 0, "frames": 0, "merged": 0}}
	var parsed: Variant = JSON.parse_string(text)
	if not parsed is Dictionary:
		outcome["error"] = "not an overlay"
		return outcome
	var file: Dictionary = parsed
	# JSON reads every number as a float; the schema is written as the whole number it is.
	file["schema"] = int(file.get("schema", OverlaySchema.SCHEMA_V3))
	var changes: Array = outcome["changes"]
	var kept: Array = outcome["kept"]
	var counts: Dictionary = outcome["counts"]
	# Schema 2 to 3 (docs/current/map-layout.md, "The overlay"): a sized room's `at` becomes its rectangle's centre,
	# as MapOverlay.read_file() converts a file it reads (MapOverlay.convert_v2()). A file with no sized room
	# means the same in either schema: it is written as 3 when something else changes it, and is no change alone.
	if int(file["schema"]) == 2:
		var converted: int = OverlayIO.convert_v2(file)
		if converted > 0:
			changes.append("schema: 2 -> %d, %d sized room%s converted" % [OverlaySchema.SCHEMA_V3, converted, "" if converted == 1 else "s"])
			counts["sized"] = converted
	if file.get("rooms") is Dictionary:
		var rooms: Dictionary = file["rooms"]
		var out: Dictionary = {}
		var ranks: Dictionary = {}
		for key: String in rooms:
			var entry: Dictionary = (rooms[key] as Dictionary).duplicate(true) if rooms[key] is Dictionary else {}
			var recorded: String = str(entry.get("server_id", "")) if not key.begins_with(OverlayKeys.SERVER_PREFIX) else ""
			var rekeyed: Dictionary = room_key(key, map, recorded)
			var target: String = rekeyed["key"]
			if target != key:
				changes.append("rooms: %s -> %s" % [key, target])
				counts["rooms"] += 1
				if target.begins_with(OverlayKeys.SERVER_PREFIX):
					entry.erase("server_id")
			elif not str(rekeyed["note"]).is_empty():
				kept.append("rooms: %s, %s" % [key, rekeyed["note"]])
			# The space a line names: its `local`'s (schema 4), or a `frame` of a file of schema 3 or older.
			var named: Array = [["local", "space"], ["position", "frame"], ["size", "frame"]]
			for pair: Array in named:
				var value: Variant = entry.get(pair[0])
				if value is Dictionary and (value as Dictionary).get(pair[1]) is String:
					var frame: String = str(value[pair[1]])
					var moved: String = space_id(frame, map, kept, "rooms/%s/%s.%s" % [target, pair[0], pair[1]])
					if moved != frame:
						value[pair[1]] = moved
						changes.append("rooms/%s/%s.%s: %s -> %s" % [target, pair[0], pair[1], frame, moved])
						counts["frames"] += 1
			var rank: int = 2 if key.begins_with(OverlayKeys.SERVER_PREFIX) else (0 if SpaceIds.stored_key(key) else 1)
			merge_into(out, ranks, target, entry, rank, counts, changes, "rooms")
		file["rooms"] = out
	if file.get("spaces") is Dictionary:
		var spaces: Dictionary = file["spaces"]
		var out: Dictionary = {}
		var ranks: Dictionary = {}
		for key: String in spaces:
			var target: String = space_id(key, map, kept, "spaces/" + key)
			if target != key:
				changes.append("spaces: %s -> %s" % [key, target])
				counts["spaces"] += 1
			var entry: Dictionary = (spaces[key] as Dictionary).duplicate(true) if spaces[key] is Dictionary else {}
			for field: String in ["rooms", "add", "remove", "house_join"]:
				if entry.get(field) is Array:
					var keys: Array = []
					for value: Variant in entry[field]:
						keys.append(member_key(value, map, "spaces/%s/%s" % [target, field], changes, kept, counts, "members"))
					entry[field] = keys
			if entry.get("seed") is String:
				entry["seed"] = member_key(entry["seed"], map, "spaces/%s/seed" % target, changes, kept, counts, "seeds")
			# A file of schema 3 or older: its anchor's rooms (the game reads them into schema 4 once, SpaceSchema.spaces_from_v3()).
			if entry.get("anchor") is Dictionary:
				var anchor: Dictionary = entry["anchor"]
				for field: String in ["room", "to"]:
					if anchor.get(field) is String:
						anchor[field] = member_key(anchor[field], map, "spaces/%s/anchor.%s" % [target, field], changes, kept, counts, "anchors")
			# The main way's room, the room inside it names and each Portal's way (overlay schema 4, SpaceSchema).
			if entry.get("front") is String and not str(entry["front"]).is_empty():
				var way: PackedStringArray = SpaceIds.way_of(str(entry["front"]))
				entry["front"] = SpaceIds.way_key(str(member_key(way[0], map, "spaces/%s/front" % target, changes, kept, counts, "anchors")), way[1])
			if entry.get("into") is String:
				entry["into"] = member_key(entry["into"], map, "spaces/%s/into" % target, changes, kept, counts, "anchors")
			if entry.get("portals") is Dictionary:
				var portals: Dictionary = {}
				for way_key: Variant in entry["portals"]:
					var way: PackedStringArray = SpaceIds.way_of(str(way_key))
					portals[str(way_key) if way[0].is_empty() else SpaceIds.way_key(str(member_key(way[0], map, "spaces/%s/portals" % target, changes, kept, counts, "anchors")), way[1])] = entry["portals"][way_key]
				entry["portals"] = portals
			merge_into(out, ranks, target, entry, 1 if target == key else 0, counts, changes, "spaces")
		file["spaces"] = out
	outcome["text"] = OverlayIO.layout(file)
	return outcome

## The key a room key is rewritten to in `map`: {"key", "note"}, the note saying why a key that looks like a
## room's is kept. `recorded` is the server id an entry under a map id recorded, which decides its key.
static func room_key(key: String, map: MapCatalogue, recorded: String = "") -> Dictionary:
	if key.begins_with(OverlayKeys.SERVER_PREFIX):
		return {"key": key, "note": ""}
	if key.begins_with(MapCatalogue.FINGERPRINT_PREFIX):
		return {"key": key, "note": "" if not map.room_of_key(key).is_empty() else "not in this map"}
	var id: String = key
	if key.begins_with(MapCatalogue.LOCAL_PREFIX):
		id = map.room_of_key(key)
		if id.is_empty():
			return {"key": key, "note": "made against another export, or not in this map"}
	elif not key.is_valid_int():
		return {"key": key, "note": ""}
	if not recorded.is_empty():
		return {"key": OverlayKeys.SERVER_PREFIX + recorded, "note": ""}
	if not map.rooms.has(id):
		return {"key": key, "note": "not in this map"}
	var server: String = str(map.rooms[id].get("server_id", ""))
	if not server.is_empty():
		return {"key": OverlayKeys.SERVER_PREFIX + server, "note": ""}
	return {"key": map.fingerprint_key(id), "note": ""}

## One room key of a space's lists, anchor or seed, rewritten, with the change counted under `what`.
static func member_key(value: Variant, map: MapCatalogue, where: String, changes: Array, kept: Array, counts: Dictionary, what: String) -> Variant:
	if not value is String:
		return value
	var rekeyed: Dictionary = room_key(str(value), map)
	if str(rekeyed["key"]) != str(value):
		changes.append("%s: %s -> %s" % [where, value, rekeyed["key"]])
		counts[what] += 1
	elif not str(rekeyed["note"]).is_empty():
		kept.append("%s: %s, %s" % [where, value, rekeyed["note"]])
	return rekeyed["key"]

## A space's id, or a frame, with the room keys it embeds rewritten (MapOverlay.map_space_id()): a room
## without a MUME id by its fingerprint. A map id of a room with a MUME id is left, and said.
static func space_id(id: String, map: MapCatalogue, kept: Array, where: String) -> String:
	return SpaceIds.map_space_id(id, func(part: String) -> String:
		if not (part.is_valid_int() or part.begins_with(MapCatalogue.LOCAL_PREFIX)):
			return part
		var room: String = part if part.is_valid_int() else map.room_of_key(part)
		if room.is_empty() or not map.rooms.has(room):
			if part.begins_with(MapCatalogue.LOCAL_PREFIX) or not room.is_empty():
				kept.append("%s: %s, not in this map" % [where, part])
			return part
		var stored: String = map.fingerprint_key(room)
		if stored.is_empty():
			kept.append("%s: %s names a room with a MUME id by its map id" % [where, part])
			return part
		return stored)

## Puts `entry` under `target` in `out`, merged field by field with an entry already there as the game
## merges two keys of one room: the higher `rank` wins (the game's id 2, a map id 1, a fingerprint 0).
static func merge_into(out: Dictionary, ranks: Dictionary, target: String, entry: Dictionary, rank: int, counts: Dictionary, changes: Array, section: String) -> void:
	if not out.has(target):
		out[target] = entry
		ranks[target] = rank
		return
	changes.append("%s: two entries for %s merged" % [section, target])
	counts["merged"] += 1
	if rank > int(ranks[target]):
		(out[target] as Dictionary).merge(entry, true)
		ranks[target] = rank
	else:
		entry.merge(out[target], true)
		out[target] = entry

# --- Render -----------------------------------------------------------------------------------------------------

## Whether `program`, a plain name, is on the PATH. (OS.execute() hands a command whose output it reads to a
## shell, so the name is checked to hold nothing a shell would read.)
static func on_path(program: String) -> bool:
	var plain_name := RegEx.create_from_string("^[A-Za-z0-9._+-]+$")
	if plain_name.search(program) == null:
		return false
	var output: Array = []
	return OS.execute("sh", ["-c", "command -v " + program], output) == 0

## render: a picture of one view by the capture console (tools/capture_console.gd, a #view line), run in a subprocess
## inside a virtual display (xvfb-run, x11 and OpenGL, Wayland's display unset), with the same overlays as this invocation:
## the named --overlay files over the shipped layers, --shipped the shipped layers alone, else the overlay the explorer last
## opened. `--view=NAME:ROOM:CAMERA[:BEARING:PITCH:SIZE]` (ROOM a map id; CAMERA eyes, orbit, overview, side, outside, up,
## prop or look, as #view takes them). `--out=DIR` puts the PNG in DIR as NAME.png, `--out=FILE.png` names it; by default
## user://geo-render/. Refused where xvfb-run is missing: it never draws on the user's screen. {"ok", "png", "view",
## "layers", "ms", "log"}, or {"ok": false, "error"}.
func render(arguments: PackedStringArray) -> Dictionary:
	var view: String = ""
	var out: String = "user://geo-render"
	for argument: String in arguments:
		if argument.begins_with("--view="):
			view = argument.trim_prefix("--view=")
		elif argument.begins_with("--out="):
			out = argument.trim_prefix("--out=")
	if view.is_empty():
		return {"ok": false, "error": "geo render takes --view=NAME:ROOM:CAMERA[:BEARING:PITCH:SIZE]."}
	var view_name: String = view.get_slice(":", 0)
	if view.split(":").size() < 3 or view_name.is_empty() or "/" in view_name:
		return {"ok": false, "error": "A view is NAME:ROOM:CAMERA[:BEARING:PITCH:SIZE], e.g. bridge:2434:orbit:0:0.7:80: %s" % view}
	if not on_path(xvfb):
		return {"ok": false, "error": "geo render draws only inside a virtual display, and %s is not installed; nothing was drawn." % xvfb}
	var file: String = ""
	var directory: String = out
	if out.get_extension().to_lower() == "png":
		file = ProjectSettings.globalize_path(HeadlessWorld.project_path(out))
		directory = "user://geo-render"
	directory = ProjectSettings.globalize_path(HeadlessWorld.project_path(directory))
	var png: String = directory.path_join(view_name + ".png")
	DirAccess.make_dir_recursive_absolute(directory)
	if FileAccess.file_exists(png):
		DirAccess.remove_absolute(png)
	# The same overlays as this invocation, as the console takes them.
	var overlays: PackedStringArray = []
	if "--shipped" in arguments:
		overlays.append("--shipped")
	else:
		var named: Array[String] = HeadlessWorld.overlays(arguments)
		if named.is_empty():
			named = [HeadlessWorld.project_path(user_overlay())]
		for path: String in named:
			overlays.append("--overlay=" + path)
	# The project's renderer draws (Forward+, Compatibility where Vulkan is missing), as in the game.
	var script_path: String = directory.path_join(view_name + ".capture.txt")
	var commands := FileAccess.open(script_path, FileAccess.WRITE)
	if commands == null:
		return {"ok": false, "error": "Could not write the capture script %s." % script_path}
	commands.store_string("#view %s\n" % view)
	commands.close()
	var command: PackedStringArray = ["-a", "-s", "-screen 0 1280x800x24", "env", "-u", "WAYLAND_DISPLAY",
		ProjectSettings.globalize_path("res://run.sh"), "--display-driver", "x11",
		"--script", "tools/capture_console.gd", "--", "--map=" + ProjectSettings.globalize_path(map_path), "--out=" + directory,
		"--capture-script=" + script_path, "--watchdog=%d" % render_limit]
	command.append_array(overlays)
	var started: int = Time.get_ticks_msec()
	var output: Array = []
	var code: int = OS.execute(xvfb, command, output, true)
	var ms: int = Time.get_ticks_msec() - started
	DirAccess.remove_absolute(script_path)
	var lines: PackedStringArray = "".join(PackedStringArray(output)).strip_edges().split("\n")
	var last: String = "\n".join(lines.slice(maxi(0, lines.size() - 12)))
	if code != 0 or not FileAccess.file_exists(png) or FileAccess.get_file_as_bytes(png).is_empty():
		return {"ok": false, "error": "The capture under %s exited %d and wrote no picture at %s:\n%s" % [xvfb, code, png, last], "log": last}
	if not file.is_empty():
		DirAccess.make_dir_recursive_absolute(file.get_base_dir())
		if DirAccess.copy_absolute(png, file) != OK:
			return {"ok": false, "error": "Could not copy the picture %s to %s." % [png, file]}
		DirAccess.remove_absolute(png)
		png = file
	return {"ok": true, "png": png, "view": view, "layers": Array(overlays), "ms": ms, "log": last}

# --- Output ------------------------------------------------------------------------------------------------------

## A value as JSON can hold it: vectors as arrays, a transform as its origin and basis, names as strings.
static func plain(value: Variant) -> Variant:
	if value is Dictionary:
		var result: Dictionary = {}
		for key: Variant in value:
			result[str(key)] = plain(value[key])
		return result
	if value is Array:
		var list: Array = []
		for item: Variant in value:
			list.append(plain(item))
		return list
	if value is Vector2 or value is Vector2i:
		return [value.x, value.y]
	if value is Vector3 or value is Vector3i:
		return [value.x, value.y, value.z]
	if value is Transform3D:
		var basis: Basis = (value as Transform3D).basis
		return {"origin": plain((value as Transform3D).origin), "basis": [plain(basis.x), plain(basis.y), plain(basis.z)]}
	if value is StringName:
		return str(value)
	if value is PackedStringArray:
		return Array(value)
	if value is Object:
		return str(value)
	return value

static func cell_json(cell: Vector3i) -> Array:
	return [cell.x, cell.y, cell.z]

## What the tool prints without --json.
func text_of(words: PackedStringArray, answer: Dictionary) -> String:
	if answer.has("error") and not answer.has("steps") and not answer.has("files"):
		return ""
	var lines: PackedStringArray = []
	match words[0]:
		"query":
			if words[1] == "room":
				lines.append_array(room_lines(answer))
			elif words[1] == "space":
				lines.append("%s  %s" % [answer.get("id", words[2]), answer.get("name", "")])
				if not bool(answer.get("laid_out", true)):
					lines.append("  not laid out: %s" % answer.get("reason", ""))
				else:
					lines.append("  drawn as %s, %d rooms, entered from %s; in %s" % [answer.get("display", ""), (answer.get("members", []) as Array).size(),
						SpaceEntries.front_room(answer), "the world" if str(answer.get("parent", "")).is_empty() else answer.get("parent", "")])
					for key: Variant in answer.get("rooms_at", {}):
						lines.append("  %s at %s" % [key, answer["rooms_at"][key]])
			else:
				var what: String = ("Area %s" % answer["area"]) if words[1] == "area" else ("Box %s in %s" % [answer["box"], "the world" if str(answer["frame"]).is_empty() else answer["frame"]])
				lines.append("%s: %d rooms, %d spaces, %d exits between the rooms" % [what,
					(answer["rooms"] as Array).size(), (answer["spaces"] as Array).size(), (answer["exits"] as Array).size()])
				for room: Dictionary in answer["rooms"]:
					lines.append("  %s %s at %s%s" % [room["key"], room["name"], room["at"], "" if room["stale"] == null else ", stale: %s" % room["stale"]])
				for space: Dictionary in answer["spaces"]:
					lines.append("  space %s %s" % [space.get("id", ""), space.get("name", "")])
				for exit: Dictionary in answer["exits"]:
					if int(exit["jump"]) > 0:
						lines.append("  %s %s to %s jumps %d cells" % [exit["from"], exit["dir"], exit["to"], exit["jump"]])
		"plan", "apply", "normalise", "relax":
			if words[0] == "relax" and answer.has("error") and not answer.has("steps"):
				return ""
			for step: Dictionary in answer.get("steps", []):
				lines.append("line %d  %s\n  %s%s" % [step["line"], step["text"], str(step["message"]).get_slice("\n", 0),
					"\n  " + str(step["warning"]).replace("\n", "\n  ") if not str(step["warning"]).is_empty() else ""])
			if bool(answer.get("ok", false)):
				var after: Dictionary = answer.get("after", {})
				lines.append("After it: %s jumps, %d stale positions, %s dead, %d layout warnings" % [after.get("jumps", "?"), (after.get("stale", []) as Array).size(),
					str((after.get("dead", []) as Array).size()) if bool(after.get("dead_measured", false)) else "not measured", (after.get("warnings", []) as Array).size()])
			if words[0] == "relax" and answer.has("relax") and bool(answer.get("ok", false)):
				var relaxed: Dictionary = answer["relax"]
				lines.append("Relax: %d rooms in the box %s, jumps between them %d before, %s after." % [relaxed["rooms"], " ".join(PackedStringArray(relaxed["box"])),
					relaxed["jumps_before"], str(relaxed["jumps_after"]) if int(relaxed["jumps_after"]) >= 0 else "not measured"])
			if words[0] == "apply" or (words[0] in ["normalise", "relax"] and (answer.has("written") or bool(answer.get("dry_run", false)))):
				lines.append("Written to %s; the journal keeps %s." % [edited, answer.get("journal", "")] if bool(answer.get("written", false))
					else "Nothing written.")
		"verify":
			return MapReportTool.as_text(answer)
		"clashes", "lost":
			lines.append(str(answer["report"]))
		"undo":
			lines.append("Undid %s in %s: %s." % [answer.get("journal", ""), answer.get("overlay", ""), answer.get("how", "")] if bool(answer.get("ok", false)) else "")
		"rekey":
			lines.append(str(answer["census"]))
			for file: Dictionary in answer["files"]:
				for line: Variant in file.get("changes", []):
					lines.append("  " + str(line))
				for line: Variant in file.get("kept", []):
					lines.append("  kept: " + str(line))
				lines.append("%s: %s" % [file["path"], str(file["error"]) if not str(file.get("error", "")).is_empty() else file["summary"]])
		"render":
			lines.append(str(answer["png"]))
	return "\n".join(lines) + "\n"

static func room_lines(room: Dictionary) -> PackedStringArray:
	var lines: PackedStringArray = []
	lines.append("%s  %s (%s)" % [room["key"], room["name"], room["area"]])
	lines.append("  MMapper %s; at %s in %s, %s cells, drawn at %s" % [room["mmapper_cell"], room["at"], "the world" if str(room["frame"]).is_empty()
		else " < ".join(PackedStringArray(room["chain"])), room["size"], room["scale"]])
	lines.append("  placed by %s: %s%s" % [room["why"]["placed_by"], room["why"]["evidence"], "; kept" if room["kept"] else ""])
	if room["stale"] != null:
		lines.append("  its hand position is not applied: %s" % room["stale"])
	lines.append("  height %s (%s)" % [room["elevation"]["value"], room["elevation"]["origin"]])
	for exit: Dictionary in room["exits"]:
		lines.append("  %s to %s at %s%s" % [exit["dir"], exit["to"], exit["to_at"], " in " + str(exit["to_frame"]) if exit.has("to_frame")
			else (", jumps %d" % exit["jump"] if int(exit["jump"]) > 0 else "")])
	if not (room["spaces_entered"] as Array).is_empty():
		lines.append("  entered from it: %s" % ", ".join(PackedStringArray(room["spaces_entered"])))
	return lines
