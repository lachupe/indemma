extends RefCounted

# The logic of tools/found.gd (docs/current/map-knowledge.md, "The found layer"; TODO R.4): the found tool, which runs the
# space rules and the facts once, offline, and keeps what they found as shipped data in data/overlays/found.json, so
# that a load can read it instead of finding it again (landing 4). Only this tool writes found.json; FoundLayer
# (bake/layout/found_layer.gd) holds the file's format, the matcher that keeps a space's id from run to run and the diff.
#
#   run [--steps=1-5] [--scores]    steps 1-5 of the design: (1) the keys, every room by the key that outlasts an
#                                   export (OverlayKeys.stable_key()), every space by today's id as a file writes it
#                                   (OverlayKeys.portable_space_id()); (2) the facts from words and flags: the kind
#                                   of each way up or down (RoomWays.derive(), L-16), the maze rooms (any RANDOM exit,
#                                   the user's definition, 2026-10-01) and the rooms up a tree by their words
#                                   (E-15's word part); (3) the sky (K-1 to K-4) over MMapper's grid with the shipped
#                                   layers' statements, kept where it is not the terrain's own; (4) the space rules,
#                                   SpaceRules.run() unchanged, their finds given their stored ids by the matcher;
#                                   (5) the rule's moves on MMapper's grid, from one layout of the map with the
#                                   shipped layers (LayoutPipeline.relayout(), the rules' spaces): L-4's detached
#                                   groups and L-2's rivers under their bridges as `position`s with `origin: "rule"`,
#                                   with what the load needs to make them again in the rule's order (`found.move`,
#                                   `found.under`), and the rooms of water a deck may stand in (`found.banks`).
#                                   --steps=1-4 leaves the stored moves as they are.
#                                   Writes .found/found.next.json (the file as it would be with every proposal taken)
#                                   and .found/found.diff.json (one entry per change), and checks the stored form:
#                                   read back and bound as a load binds it, it must give the rules' own spaces, rooms,
#                                   anchors and parents ("the migration check"; any difference is a bug, exit 1),
#                                   and, with step 5, the map laid out again from the file as written must stand
#                                   exactly as the rule laid it out ("the step-5 check", LayoutPipeline.fingerprint(),
#                                   the moves, the rivers and the decks; a difference is a bug, exit 1)
#                                   A run takes no step that reads the baked land: the placement answers are the `land`
#                                   verb's (found_land.json, below), so found.json has no land stamp and no pass after the bake.
#   review [--type=T] [--rule=S-8] [--flag=F] [--json]
#                                   the open entries of the last run's diff, numbered, flagged first in each type
#   accept N... | --all | --unflagged [--type=T] [--rule=X] [--flag=F]
#                                   writes the entries' values into found.json (FoundReview.accept())
#   reject N... [--type=T] [--rule=X] [--flag=F] [--why=TEXT]
#                                   an added space turned down in data/overlays/layout_hand.json, any other change held in
#                                   found.json so that the same proposal is not asked again (FoundReview.reject())
#   land                            the placement answers (BAKE.16 step 1): each space's fit beside its anchor (a way's spots are
#                                   the way records', never stored here), searched on the baked land of the bake folder
#                                   (BakeFolder.folder(): data/world, or the trial's MUME_WORLD_FINE) from found.json's spaces and
#                                   moves, and written there as found_land.json (FoundLayer.land_file(), a bake OUTPUT of the world
#                                   pack, read by MapOverlay.found_land). Checked on writing: the map laid out from the file is
#                                   the search's, every fit to the bit. bake/release.sh runs it once after
#                                   the bake; found.json is never written by it.
#   status                          found.json's header, and with --map whether it is fresh for that map, these rules
#                                   and the shipped layers' statements; the entries of the last run still open
#   bake-input [--out=FILE]         the `bake` section (landing 7, section 7): what tools/world_bake.py reads, and with
#                                   --out the list its --spaces and the Pandora and relief tools take. The map laid out as a load lays it out (LayoutPipeline.load()
#                                   over found.json and the shipped layers, the user's overlay never), every space standing
#                                   in the world with its rule, anchor, rooms and footprint, where the rooms of the world
#                                   stand off MMapper's cell (`positions`) and the rectangles that are not a cell (`rects`),
#                                   in the shape the retired `spaces.gd rooms` wrote before landing 8 (map ids), stamped `layers` with the hash of the
#                                   layers' positions, sizes and spaces (RoomPositions.inputs_fingerprint()). Written into
#                                   found.json; with --out=FILE, as that file's exact bytes instead (found.json untouched).
#                                   One load, not a run: a hand's edit to layout_hand.json changes what the bake needs with no
#                                   rule changing. An `accept` that changes the spaces or the moves clears the stamp, so
#                                   that the bake refuses the section until this runs again.
#
#   refresh --since=DIR[,DIR...] [--dry-run]
#                                   the whole round after a layer changed, taking nothing it cannot explain: run, every
#                                   entry with the change to a shipped layer since DIR that explains it, accept (only
#                                   when all are explained), bake-input, status. tools/found_refresh.sh is its door,
#                                   which makes DIR from git; refresh() below has the rules of an explanation.
#
# The reference a run measures the stored form by is laid out from the run's own spaces under the ids its matcher gave
# them (matched_rules(), TODO FIX.88): the ids the file holds and a hand's statement names. The step-2 facts
# (`ways`, `maze`, `aloft`) are in found.next.json but FoundLayer's diff has no entry type for them yet, so no review
# can accept them and found.json holds the spaces and the skies only.
#
# The tool reads the map and the shipped layers (MapOverlay.DEFAULTS but found.json, every file as base) and never the user's overlay:
# what it finds ships. Steps 1-4 read MMapper's grid alone; step 5 lays the map out through LayoutPipeline.
# Accept and reject refuse a diff made against another found.json than the one on disk (run again).
#
# Paths: --found=PATH (data/overlays/found.json), --spaces=PATH (the layer a rejection is written to,
# data/overlays/layout_hand.json), --layers=A,B (the shipped layers read; MapOverlay.DEFAULTS), --dir=PATH (res://.found,
# gitignored). A test gives its own. Exit codes: 0 done; 1 refused or failed; 2 a usage or load error.

const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const DONE: int = 0
const REFUSED: int = 1
const USAGE: int = 2
## The tool's version, in the header's `tool`.
const TOOL: int = 1
## Where a run leaves its files.
const WORK_DIR: String = "res://.found"
## The steps a run takes unless told otherwise; ALL_STEPS are those it can take.
const STEPS: String = "1-5"
const ALL_STEPS: Array[String] = ["1-4", "1-5"]
## How many lines of a failed check a run prints, and how many spaces or rooms a failed part of it names.
const CHECK_LINES: int = 60
const CHECK_NAMED: int = 12
## Each rule's id in docs/current/map-knowledge.md, "The dynamic rules".
const RULE_IDS: Dictionary = {"special": "S-1", "displaced": "S-2", "tower": "S-5", "keep": "S-6", "house": "S-7",
	"cave": "S-8", "perch": "S-9", "compact": "S-10", "enclosed": "S-11"}
const USAGE_TEXT: String = """Usage: ./run.sh --headless --no-header --script tools/found.gd -- [--map=PATH] [--found=PATH] [--spaces=PATH]
    [--layers=A,B] [--dir=PATH] [--people=FILE] [--json] COMMAND
  (--people: who built each room, the people step's record, read by PlacePeople; default data/world/people.json)
  run [--steps=1-4|1-5] [--scores]       (needs --map)
  land --emit=FILE                        (needs --map; the answers on the bake folder's land, into its found_land.json, then the layout as layout does)
  layout --emit=FILE                      (needs --map; the layout the game draws, laid out on the bake folder, handed to bake/layout/transform_layout.py as FILE)
  review [--type=T] [--rule=S-8] [--flag=F] [--json]
  accept N... | --all | --unflagged [--type=T] [--rule=X] [--flag=F]
  reject N... [--type=T] [--rule=X] [--flag=F] [--why=TEXT]
  status                                  (with --map: fresh or stale, and why)
  bake-input [--out=FILE] [--facts=FILE] [--census=FILE]   (needs --map; the `bake` section of found.json, or the bake's input file;
                                          --facts the settle input and --census the rect census the bake reads: BakeFacts)
  refresh --since=DIR [--commits=FILE] [--dry-run]   (needs --map; tools/found_refresh.sh is its door)
See the header of bake/steps/found_tool.gd and the found layer section of docs/current/map-knowledge.md."""
const NO_EMIT: String = "found %s needs --emit=<the file the layout is handed over as>: python3 -m bake.layout.transform_layout step runs it and puts the layout into the store"
const FLAGS_TAKEN: Array[String] = ["--map=", "--found=", "--spaces=", "--layers=", "--dir=", "--steps=", "--type=",
	"--rule=", "--flag=", "--why=", "--out=", "--since=", "--commits=", "--facts=", "--census=", "--people=", "--emit="]
const SWITCHES: Array[String] = ["--json", "--all", "--unflagged", "--scores", "--dry-run"]

## The found file the tool reads and writes. Its keys are bound as a load reads it (FIX.941): OverlayIO.key_source(found_path),
## the shipped found.json SHIPPED, a test's own found file OWN; every binding of the tool's keys asks it.
var found_path: String = FoundLayer.PATH
var spaces_path: String = MapOverlay.SPACES
var layer_paths: Array[String] = []
var work_dir: String = WORK_DIR
## Whether run() says on the command line when it starts and ends, and what it found, as it goes (off in a test).
var echo: bool = true
## Whether the rules' scores are kept in each space (`--scores`).
var scores: bool = false
var catalogue: MapCatalogue
var overlay: MapOverlay
## What the last run found, for a test: the rules' result, the census, the migration check's problems.
var rules: SpaceRules
## The rules' spaces a stored frame was laid over (kept_frames()), by the rules' id: the reference is laid out from them too.
var reframed: Dictionary[StringName, Dictionary] = {}
var census: Dictionary = {}
var problems: Array[String] = []
## The run's stored numbers by bound id (carry_numbers()), for matched_rules().
var numbers: Dictionary = {}
## Whether a run with nothing to review brings found.json's header up to date (off for `refresh --dry-run`).
var refresh_header: bool = true
## The land the `land` verb searches on (a test gives a made-up sampler: Callable(layout) -> height; its stamp "test"), the
## folder whose files the land's stamp is made from, and what they were made into once (land_holder()).
var land_override: Callable = Callable()
var land_dir: String = BakeFolder.folder()
var _holder: MapLayout = null
var _holder_made: bool = false
var _surface: RefCounted = null
## The map as parsed once (load_map()) and its path.
var _parsed: MapCatalogue = null
var _parsed_path: String = ""

func _init() -> void:
	# The hand's shipped layers: found.json is among MapOverlay.DEFAULTS since R.4's landing 4, and is what the tool
	# writes, never a layer it reads its statements, its rejections or its reserved ids from.
	layer_paths.assign(MapOverlay.DEFAULTS.filter(func(path: String) -> bool: return path != FoundLayer.PATH))

func next_path() -> String:
	return work_dir + "/found.next.json"

func diff_path() -> String:
	return work_dir + "/found.diff.json"

## What the last run was made against: the found file and its md5, so that accept and reject refuse a stale diff.
func record_path() -> String:
	return work_dir + "/found.run.json"

# --- The command line -----------------------------------------------------------------------------------------------

## Runs the command line `arguments` (the words after --): {"code", "out", "err"}.
func main(arguments: PackedStringArray) -> Dictionary:
	var words: PackedStringArray = []
	var options: Dictionary = {}
	for argument: String in arguments:
		if not argument.begins_with("--"):
			words.append(argument)
			continue
		var known: bool = false
		for flag: String in FLAGS_TAKEN:
			if argument.begins_with(flag):
				options[flag.trim_suffix("=")] = argument.trim_prefix(flag)
				known = true
		if argument in SWITCHES:
			options[argument] = true
			known = true
		if not known:
			return failure("found does not know %s.\n%s" % [argument, USAGE_TEXT])
	if words.is_empty():
		return failure(USAGE_TEXT)
	if options.has("--found"):
		found_path = str(options["--found"])
	if options.has("--spaces"):
		spaces_path = str(options["--spaces"])
	if options.has("--dir"):
		work_dir = str(options["--dir"])
	if options.has("--layers"):
		layer_paths.clear()
		for path: String in str(options["--layers"]).split(",", false):
			layer_paths.append(path)
	scores = options.has("--scores")
	var verb: String = words[0]
	var rest: PackedStringArray = words.slice(1)
	match verb:
		"run":
			if not rest.is_empty():
				return failure("found run takes no words: %s" % " ".join(rest))
			var steps: String = str(options.get("--steps", STEPS))
			if not steps in ALL_STEPS:
				return refusal("found run runs steps %s." % " or ".join(ALL_STEPS))
			return run(str(options.get("--map", "")), steps)
		"review":
			return review(options)
		"accept", "reject":
			return decide(verb, rest, options)
		"land":
			return land(str(options.get("--map", "")), str(options.get("--emit", "")))
		"layout":
			return layout_only(str(options.get("--map", "")), str(options.get("--emit", "")))
		"status":
			return status(str(options.get("--map", "")))
		"bake-input":
			return bake_input(str(options.get("--map", "")), str(options.get("--out", "")), str(options.get("--facts", "")), str(options.get("--census", "")))
		"refresh":
			return refresh(str(options.get("--map", "")), str(options.get("--since", "")), str(options.get("--commits", "")), options.has("--dry-run"))
	return failure("found does not know the command %s.\n%s" % [verb, USAGE_TEXT])

static func failure(message: String) -> Dictionary:
	return {"code": USAGE, "out": "", "err": message}

static func refusal(message: String, out: String = "") -> Dictionary:
	return {"code": REFUSED, "out": out, "err": message}

func say(line: String) -> void:
	if echo:
		print(line)

# --- Loading ----------------------------------------------------------------------------------------------------------

## Reads the map and the shipped layers, every one as base (none is edited). "" or why it could not. The map is parsed
## once a tool (a refresh's run, bake-input and status share the parse): a later call for the same file takes a sibling
## of that catalogue (MapCatalogue.sibling(), a layout of its own over the same rooms), the layers read again.
func load_map(map_path: String) -> String:
	if map_path.is_empty() or not MapSeed.is_seed(map_path):
		return "found needs --map=<the MMapper XML map>%s" % ("" if map_path.is_empty() else "; not found: " + map_path)
	if _parsed != null and _parsed_path == map_path:
		catalogue = _parsed.sibling()
	else:
		var started: int = Time.get_ticks_msec()
		catalogue = MapCatalogue.new()
		if not catalogue.load_map(map_path):
			return catalogue.error
		_parsed = catalogue
		_parsed_path = map_path
		say("found: the map read in %.1f s" % ((Time.get_ticks_msec() - started) / 1000.0))
	overlay = RoomLook.adopt(MapOverlay.new())
	for path: String in layer_paths:
		if not FileAccess.file_exists(path):
			return "Layer not found: " + path
	if not OverlayMerge.load_files(overlay, layer_paths, catalogue, false):
		return overlay.error
	return ""

## A gzipped layer (props.json.gz) is made by a bake, never written by hand, and holds no space the rules found: the hand's
## layers and the layer changes skip it by this rule, not by a failed parse (FIX.563: it was read as text, an engine error).
static func is_generated_layer(path: String) -> bool:
	return path.ends_with(".gz")

## The shipped layers as written, by file name, each space's id as a file writes it (a map id embedded in an old id,
## `cave:38945`, as the key it has now): what the review names as the hand's, and what a rejection is looked up in.
func written_layers() -> Dictionary:
	var result: Dictionary = {}
	for path: String in layer_paths:
		if is_generated_layer(path):
			continue
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
		if not parsed is Dictionary:
			continue
		var layer: Dictionary = parsed
		var spaces: Dictionary = layer.get("spaces", {}) if layer.get("spaces") is Dictionary else {}
		var renamed: Dictionary = {}
		for id: Variant in spaces:
			renamed[portable_id(str(id))] = spaces[id]
		layer["spaces"] = renamed
		result[path.get_file()] = layer
	return result

## A space's id as a file writes it, from any form a file or the rules have it in.
func portable_id(id: String) -> String:
	return OverlayKeys.portable_space_id(SpaceIds.bound_space_id(id, catalogue, OverlayIO.key_source(found_path)), catalogue)

func key(id: String) -> String:
	return OverlayKeys.stable_key(catalogue, id)

func keys(ids: Variant) -> Array:
	var result: Array = []
	for id: Variant in ids:
		result.append(key(str(id)))
	result.sort()
	return result

# --- run (steps 1-4) --------------------------------------------------------------------------------------------------

func run(map_path: String, steps: String = STEPS) -> Dictionary:
	var started: int = Time.get_ticks_msec()
	say("found run: started %s, steps %s, map %s" % [Time.get_time_string_from_system(), steps, map_path])
	var error: String = load_map(map_path)
	if not error.is_empty():
		return failure(error)
	var loaded_ms: int = Time.get_ticks_msec() - started
	# Step 4 first: the rules, as a load runs them (SpaceRulesLoad.derive() without its cache).
	# S-18 keeps apart the spaces a hand names by the id found.json holds (SpaceRules.stored_apart_rooms()), as a load
	# does: since FEAT.83's rekey every hand's line names a rule's space so. The tool reads no found layer with the others.
	var held_found: Dictionary = overlay.found
	var errors_found: Array[String] = []
	overlay.found = FoundLayer.read(found_path, errors_found)
	rules = SpaceRules.new(catalogue, overlay)
	overlay.found = held_found
	rules.run()
	var rules_ms: int = Time.get_ticks_msec() - started - loaded_ms
	# Step 1: the keys. Today's ids as a file writes them.
	var today: Dictionary = {}
	for id: StringName in rules.entries:
		today[str(id)] = portable_id(str(id))
	var finds: Dictionary = {}
	for id: StringName in rules.entries:
		finds[today[str(id)]] = stored_space(rules.entries[id], today)
	# Steps 2 and 3: the facts and the sky.
	var facts_started: int = Time.get_ticks_msec()
	var facts: Dictionary = {"sky": skies(), "masonry": masonries(), "ways": way_kinds(), "maze": maze_rooms(), "aloft": aloft_rooms(),
		"chamber": chambers()}
	var facts_ms: int = Time.get_ticks_msec() - facts_started
	var errors: Array[String] = []
	var stored: Dictionary = FoundLayer.read(found_path, errors)
	if not errors.is_empty():
		return refusal("\n".join(errors))
	var first: bool = stored.is_empty()
	if first:
		stored = FoundLayer.empty({"tool": TOOL})
	var layers: Dictionary = written_layers()
	# A hand's own ids (village:hobbiton) a new find must not take; an id a hand states over a rule's space is that
	# space's, as it is today.
	var reserved: Array = []
	for name: Variant in layers:
		for id: Variant in (layers[name] as Dictionary).get("spaces", {}):
			if not finds.has(id) and not id in reserved:
				reserved.append(id)
	# A found file of schema 4 (FEAT.83's rekey, SpaceSchema): a new find keeps the id the rules minted from its name
	# (SpaceRules.emit()) where nothing has taken it; else one
	# minted again from its name past the ids taken. Every space is written in schema 4 as the rules hand it on.
	var v4: bool = int(stored.get("schema", 0)) == OverlaySchema.SCHEMA
	var mint: Callable = func(today: String, taken: Dictionary) -> String:
		if not taken.has(today):
			return today
		return SpaceIds.mint(find_name(finds[today]), taken)
	var matched: Dictionary = FoundMatch.match_ids(finds, stored, reserved, mint if v4 else Callable())
	var next: Dictionary = stored.duplicate(true)
	next["spaces"] = FoundLayer.renamed(kept_frames(finds, today, matched, stored.get("spaces", {})), matched)
	carry_numbers(next["spaces"], stored.get("spaces", {}), layers)
	var misnamed: Array[String] = apart_by_another_name(layers, matched)
	next["facts"] = facts
	# Step 5: the rule's moves, from the map laid out with the shipped layers as a load lays it out: the rules' spaces of
	# this run under the ids the matcher just gave them (matched_rules()), which are the ids the file will hold and a
	# hand's statement names.
	var moves_started: int = Time.get_ticks_msec()
	var five: bool = steps == "1-5"
	var laid: LayoutPipeline.LayoutResult = null
	var layers_said: Dictionary = {"rule_inputs": SpaceRulesLoad.fingerprint(overlay)}
	var stored_layers: Dictionary = (stored.get("found", {}) as Dictionary).get("layers", {}) \
		if (stored.get("found", {}) as Dictionary).get("layers") is Dictionary else {}
	if five:
		laid = lay_out(false, false, matched_rules(matched))
		if not laid.error.is_empty():
			return refusal("found run could not lay the map out for step 5: " + laid.error)
		next["rooms"] = rule_moves(laid.layout)
		layers_said["layout_inputs"] = RoomPositions.inputs_fingerprint(overlay.data)
	elif stored_layers.has("layout_inputs"):
		layers_said["layout_inputs"] = str(stored_layers["layout_inputs"])
	# What the placement answers (the `land` verb) read of the layers: every statement, kept here as `layers.placements`
	# for `refresh`, which finds the folder found.json was made from by it. No land is read by a run.
	layers_said["placements"] = FoundLayer.placement_inputs(overlay.data)
	next["found"] = FoundLayer.header({"tool": TOOL, "rules": RulesHash.stamp(RuleSettings.of_map(catalogue)),
		"layers": layers_said, "steps": steps})
	var moves_ms: int = Time.get_ticks_msec() - moves_started
	census = census_of(next, matched)
	var made: Variant = (next["found"] as Dictionary).get("made")
	next["found"] = FoundLayer.header({"tool": TOOL, "rules": RulesHash.stamp(RuleSettings.of_map(catalogue)),
		"layers": layers_said, "steps": steps, "census": census, "made": made})
	var invalid: String = FoundLayer.validate(JsonFile.whole_numbers(next))
	if not invalid.is_empty():
		return refusal("found run made a file that does not check: " + invalid)
	var entries: Array[Dictionary] = FoundReview.diff(stored, next, matched, layers)
	problems = migration_check(next, matched, today)
	var check_started: int = Time.get_ticks_msec()
	if five:
		problems.append_array(moves_check(next, laid))
	var check_ms: int = Time.get_ticks_msec() - check_started
	# Nothing to review, but the code, the shipped layers' statements or the map have changed since found.json was
	# made (a change to the rules' files that finds the same spaces): the header is brought up to date, since no accept
	# can do it with no entry to accept, and a load or found_fresh_smoke would otherwise call the file stale for ever.
	var refreshed: bool = false
	if entries.is_empty() and problems.is_empty() and not first and refresh_header:
		var was: Dictionary = stored["found"]
		var now: Dictionary = next["found"]
		# The facts too (sky, masonry, ways, chamber ...): the rules' answers, never reviewed, so no diff entry carries them; a new
		# kind of fact (FIX.816's masonry and chamber) reached found.json only with an unrelated accept, and the bake stopped on its
		# absence ("holds no facts.masonry") after a run that had computed it.
		if str(was.get("rules", "")) != str(now.get("rules", "")) or not OverlayIO.same(was.get("layers"), now.get("layers")) \
				or was.has("map") or not OverlayIO.same(stored.get("facts"), next["facts"]):
			var kept: Dictionary = stored.duplicate(true)
			kept["found"] = now.duplicate(true)
			kept["facts"] = (next["facts"] as Dictionary).duplicate(true)
			recount(kept)
			if FoundLayer.write(found_path, kept) != OK:
				return refusal("Could not write " + found_path)
			refreshed = true
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(work_dir))
	if FoundLayer.write(next_path(), next) != OK:
		return refusal("Could not write " + next_path())
	if AtomicFile.write_text(diff_path(), FoundReview.diff_text(entries)) != OK:
		return refusal("Could not write " + diff_path())
	var record: Dictionary = {"found": found_path, "md5": file_md5(found_path), "made": next["found"]["made"],
		"map": map_path, "entries": entries.size(), "check": problems.size()}
	if AtomicFile.write_text(record_path(), JSON.stringify(record, "\t", true) + "\n") != OK:
		return refusal("Could not write " + record_path())
	var lines: PackedStringArray = []
	lines.append("found run: %d rooms, %d spaces found (%s), %d skies kept (%s), %d drawn by the cave shell, %d ways, %d maze rooms, %d rooms aloft" % [
		catalogue.rooms.size(), (next["spaces"] as Dictionary).size(), counts_text(census.get("rules", {})),
		(facts["sky"] as Dictionary).size(), counts_text(census.get("skies", {})), (facts["masonry"] as Dictionary).size(), (facts["ways"] as Dictionary).size(),
		(facts["maze"] as Array).size(), (facts["aloft"] as Array).size()])
	lines.append("found run: ids %s against %s%s" % [counts_text(census.get("ids", {})), found_path,
		" (none stored: a migration, every id today's)" if first else ""])
	if five:
		var counted: Dictionary = census.get("moves", {})
		lines.append("found run: step 5, the rule's moves: %d rooms moved by L-4, %d rivers under their bridges (L-2b), %d rooms of water a deck may stand in (%d decks)" % [
			int(counted.get(RoomPositions.DETACHED_RULE, 0)), int(counted.get(RoomPositions.UNDER_RULE, 0)), int(counted.get("banks", 0)),
			laid.layout.deck_pairs().size()])
	lines.append("found run: the diff has %d entries (%s), %d flagged; %s, %s" % [entries.size(),
		counts_text(type_counts(entries)), entries.filter(func(change: Dictionary) -> bool: return not (change["flags"] as Array).is_empty()).size(),
		diff_path(), next_path()])
	if not misnamed.is_empty():
		lines.append("found run: note, %d hand entries S-18 reads by today's id name a space by a stored id the rules know by another today, so S-18's merge does not keep them apart (SpaceRules._apart_ids): %s%s" % [
			misnamed.size(), ", ".join(PackedStringArray(misnamed.slice(0, 3))), "" if misnamed.size() <= 3 else " ..."])
	if refreshed:
		lines.append("found run: nothing to review; %s's header brought up to date (rules %s, statements %s)" % [found_path,
			str(next["found"].get("rules", "")).left(12), str((next["found"].get("layers", {}) as Dictionary).get("rule_inputs", ""))])
	if problems.is_empty():
		lines.append("found run: the migration check holds: the stored form, read back and bound, gives the rules' %d spaces as they are" % rules.entries.size())
		if five:
			lines.append("found run: the step-5 check holds: the map laid out from the stored form stands exactly as the rule laid it out")
	else:
		lines.append("found run: the migration check FAILED, %d differences:" % problems.size())
		lines.append_array(PackedStringArray(problems.slice(0, CHECK_LINES)))
		if problems.size() > CHECK_LINES:
			lines.append("... and %d more lines" % (problems.size() - CHECK_LINES))
	lines.append("found run: done %s in %.1f s (map and layers %.1f s, rules %.1f s, facts and sky %.1f s, the moves %.1f s, their check %.1f s)" % [
		Time.get_time_string_from_system(), (Time.get_ticks_msec() - started) / 1000.0, loaded_ms / 1000.0, rules_ms / 1000.0,
		facts_ms / 1000.0, moves_ms / 1000.0, check_ms / 1000.0])
	var out: String = "\n".join(lines) + "\n"
	if not problems.is_empty():
		return refusal("the migration check failed", out)
	return {"code": DONE, "out": out, "err": ""}

## Each space's stored number (FEAT.106, SpaceSchema.number_of()), in place: a space the file keeps carries its own; a new
## find takes one past the highest the file and the hand's layers store (`layers`, written_layers()), in the order of
## their ids, once. `numbers` (bound id -> number) is what matched_rules() gives the run's own layout.
func carry_numbers(spaces: Dictionary, stored: Dictionary, layers: Dictionary) -> void:
	var highest: int = 0
	for id: Variant in stored:
		if stored[id] is Dictionary and ((stored[id] as Dictionary).get("number") is int or (stored[id] as Dictionary).get("number") is float):
			highest = maxi(highest, int(stored[id]["number"]))
	for name: Variant in layers:
		var said: Dictionary = (layers[name] as Dictionary).get("spaces", {})
		for id: Variant in said:
			if said[id] is Dictionary and ((said[id] as Dictionary).get("number") is int or (said[id] as Dictionary).get("number") is float):
				highest = maxi(highest, int(said[id]["number"]))
	var ids: Array = spaces.keys()
	ids.sort()
	numbers.clear()
	for id: Variant in ids:
		var kept: Variant = (stored.get(id, {}) as Dictionary).get("number") if stored.get(id) is Dictionary else null
		if kept is int or kept is float:
			spaces[id]["number"] = int(kept)
		else:
			highest += 1
			spaces[id]["number"] = highest
		numbers[StringName(SpaceIds.bound_space_id(str(id), catalogue, OverlayIO.key_source(found_path)))] = int(spaces[id]["number"])

## The name a new find's id is minted from again where its own is taken (SpaceIds.mint()): the rules' (SpaceRules
## .emit() makes one up where they find none).
func find_name(find: Dictionary) -> String:
	var name: String = str(find.get("name", "")).strip_edges()
	return name if not name.is_empty() else SpaceIds.made_up_name(str(find.get("family", "")), "", 1)

## The run's finds (stored_space()) with the frame each stored space keeps (seeded once, DESIGN 2.3): a find the matcher
## gave a stored id that holds a frame takes it, with the room its front leads into kept (SpaceSchema.reframe(), on the
## rules' entry in map ids, `into` where the map would give another room under the kept frame). A new find keeps the
## frame the rules seeded (SpaceRules.emit()). `today` and `ids` as run() has them.
func kept_frames(finds: Dictionary, today: Dictionary, matched: Dictionary, stored: Dictionary) -> Dictionary:
	var result: Dictionary = finds.duplicate()
	var ids: Dictionary = matched.get("ids", {})
	var targets: Callable = SpaceSchema.catalogue_targets(catalogue)
	var cell_of: Callable = SpaceSchema.catalogue_cells(catalogue)
	reframed.clear()
	for id: StringName in rules.entries:
		var given: String = str(ids.get(today[str(id)], ""))
		var kept: Variant = (stored.get(given, {}) as Dictionary).get("frame") if stored.get(given) is Dictionary else null
		if not kept is Dictionary or OverlayIO.same(kept, (rules.entries[id] as Dictionary).get("frame")):
			continue
		var entry: Dictionary = SpaceSchema.reframe(rules.entries[id].duplicate(), (kept as Dictionary).duplicate(true), targets, cell_of)
		reframed[id] = entry
		result[today[str(id)]] = stored_space(entry, today)
	return result

## A space of the rules as found.json keeps it: every room by its key, the parent by its id as a file writes it, the
## overlay's space fields and the rules' own (OverlaySchema.FOUND_SPACE_FIELDS). The flags are their kinds, as S-16
## names them; their reasons go to the notes. A field the rules leave empty is left out, `own` where it is the rooms.
func stored_space(entry: Dictionary, today: Dictionary) -> Dictionary:
	var rule: String = str(entry.get("rule", ""))
	var space: Dictionary = {"origin": "rule", "rule": rule, "rule_id": str(RULE_IDS.get(rule, "")),
		"rooms": keys(entry.get("members", [])), "evidence": str(entry.get("evidence", "")),
		"kind": str(entry.get("kind", "")), "dark": bool(entry.get("dark", false)), "open": bool(entry.get("open", false)),
		"name_by": str(entry.get("name_by", "")), "depth": int(entry.get("depth", 0))}
	var named: Array = []
	for item: Variant in entry.get("rules", []):
		named.append(str(item))
	space["rules"] = named
	var own: Array = keys(entry.get("own", []))
	if own != space["rooms"]:
		space["own"] = own
	for field: String in ["name", "icon", "family"]:
		if not str(entry.get(field, "")).strip_edges().is_empty():
			space[field] = str(entry[field])
	# What the place's words said of its family (FoundFamily.read()), for the matcher alone: FoundLayer.renamed() leaves it out of the file.
	if not str(entry.get("family_read", "")).is_empty():
		space["family_read"] = str(entry["family_read"])
	var flags: Array = []
	var notes: Array = []
	for note: Variant in entry.get("notes", []):
		notes.append(str(note))
	for flag: Variant in entry.get("flags", []):
		if flag is Dictionary:
			flags.append(str(flag.get("kind", "")))
			notes.append("%s: %s" % [flag.get("kind", ""), flag.get("reason", "")])
		else:
			flags.append(str(flag))
	space["flags"] = flags
	space["notes"] = notes
	if entry.get("skies") is Dictionary:
		space["skies"] = (entry["skies"] as Dictionary).duplicate(true)
	if scores and entry.get("scores") is Dictionary:
		space["scores"] = (entry["scores"] as Dictionary).duplicate(true)
	var parent: String = str(entry.get("parent_id", ""))
	space["parent"] = str(today.get(parent, "")) if not parent.is_empty() else ""
	# Schema 4 as the rules hand it on (SpaceRules.emit()): the main way, the frame's numbers, the room inside where the
	# map would give another; rooms by their keys.
	if entry.get("front") is String:
		var way: PackedStringArray = SpaceIds.way_of(str(entry["front"]))
		space["front"] = SpaceIds.way_key(key(way[0]), way[1])
	if entry.get("frame") is Dictionary:
		space["frame"] = (entry["frame"] as Dictionary).duplicate(true)
	if entry.get("into") is String:
		space["into"] = key(str(entry["into"]))
	return space

## Step 3: the sky over every room (K-1 to K-4), on MMapper's grid with the shipped layers' statements, as the rules'
## own reader (SpaceRules.GridSky) answers it with the step for water under rock taken (the light takes it; the rules
## do not yet, docs/current/map-knowledge.md, "The found layer", duplicate 7). Kept by room key where it is not the terrain's own sky.
func skies() -> Dictionary:
	var reader := SpaceRules.new(catalogue, overlay)
	reader.index_map()
	reader.sky_rule().reads_water = true
	var result: Dictionary = {}
	for id: String in catalogue.rooms:
		var said: String = reader.sky_name(id)
		if not said.is_empty() and said != SkyRule.terrain_sky(catalogue.field(id, "terrain", "")):
			result[key(id)] = said
	return result

## Step 2 (FIX.816): who draws each room the cave shell draws, and in what form, by room key: MasonryRule's answer (of(), as the room
## resolves) with its drawer (MasonryRule.drawer(): the room's terrain, words, sky and wall kit), {"drawer": "shell", "masonry", "hewn",
## "cut_kit", "finish"}. A room it does not list is drawn by its builder. The shell and the frame's land read it (bake/cave_shell/masonry.py).
var debug_ids: Array = []
func masonries() -> Dictionary:
	var reader := SpaceRules.new(catalogue, overlay)
	reader.index_map()
	reader.sky_rule().reads_water = true
	var result: Dictionary = {}
	for id: String in catalogue.rooms:
		var resolved: Dictionary = overlay.resolve(catalogue, id)
		# The kit as its walls wear it (KitFace.room_kit(): under a roof, a built room with no kit of its own in its people's indoor kit), the
		# kit the side bake lays and the shell read before FIX.816.
		var terrain: String = catalogue.field(id, "terrain", "")
		# Its family as most of its sides take it (KitFace.of(): the rock's where the room or a room across lies in the rock,
		# MapPresentation.cave_masonry()); "" where most sides have none.
		var votes: Dictionary = {}
		for side: int in Grid.SIDES.size():
			var said: String = MapPresentation.cave_masonry(catalogue, overlay, id, side)
			votes[said] = int(votes.get(said, 0)) + 1
		var family: String = ""
		for said: String in votes:
			if int(votes[said]) > int(votes.get(family, 0)):
				family = said
		if family.is_empty():
			family = str(resolved.get("masonry", CaveRule.default_family(terrain)))
		# A kit from its sides only for a room with materials or built terrain of its own (decided by Fable, 2026-12-03, call B 3): a room of
		# water or rock with no materials (11799 A Dark Underwater Cave) takes no people's indoor kit from the rooms beside it.
		if resolved.get("materials") == null and (MasonryRule.wet(terrain) or CaveRule.applies_to(terrain)):
			family = "natural" if family == "worked" else family
		var kit: String = str(KitFace.room_kit(catalogue, overlay, id, resolved, family)["kit"])
		var answer: Dictionary = {"masonry": str(resolved.get("masonry", "")), "hewn": bool(resolved.get("hewn", false))}
		var drawn: Dictionary = MasonryRule.drawer(answer, terrain, str(catalogue.rooms[id].get("name", "")),
			catalogue.field(id, "description", ""), reader.sky_name(id) == SkyRule.UNDERGROUND, kit, family)
		if debug_ids.has(id):
			print("masonry %s %s terrain=%s resolved.masonry=%s hewn=%s wall_kit=%s family=%s kit=%s sky=%s -> %s" % [id, catalogue.rooms[id].get("name", ""),
				terrain, resolved.get("masonry", "-"), resolved.get("hewn", false), resolved.get("wall_kit", "-"), family, kit, reader.sky_name(id), drawn])
		if str(drawn["drawer"]) == MasonryRule.SHELL:
			answer.merge(drawn, true)	# the owner's answer as it gives it: who draws the room and its finish (MasonryRule.drawer())
			answer["cut_kit"] = kit if bool(answer["hewn"]) else ""
			result[key(id)] = answer
	return result

## Step 2: the rooms the cave shell hollows as chambers, not passages (MasonryRule.chamber(): a cavern or a chamber by its name, never a
## passage by its name), of the terrains it may hollow (under the rock, or water), by room key: the shell reads it (bake/cave_shell/masonry.py
## chambers(); FIX.816 step 3, its own WORD_CHAMBER and WORD_PASSAGE deleted).
func chambers() -> Array:
	var result: Array = []
	for id: String in catalogue.rooms:
		var terrain: String = catalogue.field(id, "terrain", "")
		if (MasonryRule.cave_terrain(terrain) or MasonryRule.wet(terrain)) \
				and MasonryRule.chamber(str(catalogue.rooms[id].get("name", "")), terrain):
			result.append(key(id))
	result.sort()
	return result

## Step 2: what each way up or down is, by its words, door, flags and terrain (L-16's kind; never the hand's, which
## a load lays over it), by room key and direction.
func way_kinds() -> Dictionary:
	var result: Dictionary = {}
	for id: String in catalogue.rooms:
		var exits: Dictionary = catalogue.rooms[id].get("exits", {})
		var kinds: Dictionary = {}
		for direction: String in ["up", "down"]:
			if exits.has(direction) and not RoomWays.far_end(catalogue, id, direction).is_empty():
				kinds[direction] = str(RoomWays.derive(catalogue, id, direction, overlay).get("kind", ""))
		if not kinds.is_empty():
			result[key(id)] = kinds
	return result

## Step 2: the maze rooms, every room with a RANDOM exit (the user, 2026-10-01: the mist's definition).
func maze_rooms() -> Array:
	var result: Array = []
	var rule: MazeRule = MazeRule.of(catalogue)
	for id: String in catalogue.rooms:
		if rule.is_maze(id):
			result.append(key(id))
	result.sort()
	return result

## Step 2: the rooms up a tree (RoomFacts.up_a_tree(): what the shipped layers say, the readings' `up_a_tree` under a
## hand's, else the climb from the forest floor for a room nobody has said anything of; ARCH.26), before the indoors and
## the span props have their say.
func aloft_rooms() -> Array:
	var result: Array = []
	for id: String in catalogue.rooms:
		if RoomFacts.up_a_tree(catalogue, overlay, id):
			result.append(key(id))
	result.sort()
	return result

## The map laid out again (LayoutPipeline.relayout()) with the shipped layers the tool read: with `use_found`, the
## spaces, the rule's moves and the placements from `overlay.found` where it holds (the step-5 and step-6 checks);
## without, the spaces `given` (matched_rules(): the run's own, under their matched ids), the moves worked out and the
## placements searched (step 5: the reference). No land, no check of the hand's changes: the moves read neither.
## With `prepare`, the ways into the spaces entered up or down worked out ahead as a load works them out (step 6).
func lay_out(use_found: bool, prepare: bool = false, given: SpaceRules = null, land: bool = false, search: bool = false) -> LayoutPipeline.LayoutResult:
	var options := LayoutPipeline.Options.new()
	options.use_found = use_found
	options.check_edits = false
	options.prepare_vertical = prepare
	options.search_placements = search
	if land:
		options.share_from = land_holder()
	var started: int = Time.get_ticks_msec()
	var what: String = "%s%s%s" % ["from the found layer" if use_found else "from the rules", ", on the land" if land else "",
		", placements searched" if search else ""]
	if use_found:
		var stored: LayoutPipeline.LayoutResult = LayoutPipeline.relayout(catalogue, overlay, options)
		say("found: laid out %s in %.1f s" % [what, (Time.get_ticks_msec() - started) / 1000.0])
		return stored
	options.rules = given
	# Nothing of the reference reads the found layer on disk: the spaces are given, and with use_found off the moves and
	# the placements are worked out. Hidden all the same, so that a later reader of it cannot make the reference lean on
	# the file it is the measure of.
	var kept: Dictionary = overlay.found
	var kept_land: Dictionary = overlay.found_land
	overlay.found = {}
	overlay.found_land = {}
	var laid: LayoutPipeline.LayoutResult = LayoutPipeline.relayout(catalogue, overlay, options)
	overlay.found = kept
	overlay.found_land = kept_land
	say("found: laid out %s in %.1f s" % [what, (Time.get_ticks_msec() - started) / 1000.0])
	return laid

## A layout that holds the shipped land, for a layout out to start from (Options.share_from): the baked land
## (WorldSurface, data/world) where it was baked for this map, a test's made-up sampler, else null (no land).
func land_holder() -> MapLayout:
	if _holder_made:
		return _holder
	_holder_made = true
	var sampler: Callable = land_override
	if not sampler.is_valid():
		_surface = WorldSurfaceScript.new()
		if _surface.load_file(BakeFolder.world_path(land_dir)) and _surface.fits(catalogue):
			sampler = _surface.height_at
	if sampler.is_valid():
		_holder = MapLayout.new(catalogue)
		GroundChoice.of(_holder)
		LayoutLand.set_land(_holder, sampler)
	return _holder

## The stamp of the land the `land` verb searched on (FoundLayer.land_stamp()).
func land_stamp() -> String:
	return "test" if land_override.is_valid() else FoundLayer.land_stamp(land_dir)

## Step 6's search: the map laid out as a load lays it out, on the land, from `next` as the found layer (the spaces and
## the rule's moves it holds), the placements searched whatever `next` holds of them, the ways worked out ahead.
func land_search(next: Dictionary) -> LayoutPipeline.LayoutResult:
	return lay_out_from(next, true, true)

## The map laid out from `next` as a load reads the found layer (written, read back and bound), with the land, the
## placements searched (`search`) or read from `answers`, a found_land file as FoundLayer.land_file() makes it (the `land` check).
func lay_out_from(next: Dictionary, land: bool, search: bool, answers: Dictionary = {}) -> LayoutPipeline.LayoutResult:
	var found: Dictionary = JSON.parse_string(FoundLayer.layout(next))
	OverlayKeys.bind_found(found, catalogue, null, OverlayIO.key_source(found_path))
	var kept: Dictionary = overlay.found
	var kept_land: Dictionary = overlay.found_land
	overlay.found = found
	overlay.found_land = FoundLayer.bound_land(answers, catalogue, OverlayIO.key_source(found_path)) if not answers.is_empty() else {}
	var laid: LayoutPipeline.LayoutResult = lay_out(true, true, null, land, search)
	overlay.found = kept
	overlay.found_land = kept_land
	return laid

## The run's own spaces (`rules`) under the ids `matched` (FoundMatch.match_ids() in run()) gave them, every `parent_id`
## with them: what the reference layout is laid out from (TODO FIX.88). The rules name a space by today's anchor
## (`<prefix>:<anchor key>`); the file, and so every hand statement written since the first run (a rejection of
## `keep:mume:8041985`, a `frame`, a hand entry laid over a rule's space), names it by the id the matcher keeps for it.
## Laid out under today's names the reference did not take those statements, where a load (found.json's spaces, or
## SpaceRulesLoad.derive() adopting its ids) does: the reference stood otherwise than the stored form in every such place,
## and the answers the file kept for them were not the load's. One matching, this run's, for the file and the reference.
func matched_rules(matched: Dictionary) -> SpaceRules:
	var rename: Callable = FoundLayer.renamer(matched, portable_id, func(id: String) -> String: return SpaceIds.bound_space_id(id, catalogue, OverlayIO.key_source(found_path)))
	var families: Dictionary = {}
	for id: Variant in matched.get("families", {}):
		families[SpaceIds.bound_space_id(str(id), catalogue, OverlayIO.key_source(found_path))] = matched["families"][id]
	var result := SpaceRules.new(null, null)
	# Each under the frame the file keeps for it (kept_frames()): the numbers are stored once, for the file and the
	# reference alike.
	var entries: Dictionary[StringName, Dictionary] = rules.entries.duplicate()
	for id: StringName in reframed:
		entries[id] = reframed[id]
	result.entries.assign(FoundLayer.renamed_entries(entries, rename, families))
	# Each with the number the file stores for it (carry_numbers()), as the layout from the file reads it.
	for id: StringName in result.entries:
		if numbers.has(id):
			result.entries[id]["number"] = numbers[id]
	result.census = rules.census
	result.dropped = rules.dropped
	result.key = rules.key
	result.source = "run"
	return result

## The hand's space entries the rules keep apart from S-18's one-place merge (SpaceRules.apart_ids(): a rejection, or
## an entry with rooms of its own) that name their space by a stored id the matcher kept only by a split or a merge
## (`matched`), each as "<stored id> (today <id>)". Inside run(), before any id is matched, the rules know a stored id
## by its stored rooms (SpaceRules.stored_apart(): at least KEEP_SHARE of both), which such a space has drifted from, so
## the entry may not keep its space apart there: the file and the reference share it, and no check of this tool can see
## it. Said by a run, for a reader.
func apart_by_another_name(layers: Dictionary, matched: Dictionary) -> Array[String]:
	var today_of: Dictionary = {}
	var ids: Dictionary = matched.get("ids", {})
	var how: Dictionary = matched.get("how", {})
	for today: Variant in ids:
		if str(ids[today]) != str(today) and str(how.get(today, "")) in ["split", "merge"]:
			today_of[str(ids[today])] = str(today)
	var result: Array[String] = []
	for name: Variant in layers:
		for id: Variant in SpaceRules.apart_ids(layers[name]):
			if today_of.has(id) and not ("%s (today %s)" % [id, today_of[id]]) in result:
				result.append("%s (today %s)" % [id, today_of[id]])
	result.sort()
	return result

## The fit answers (MapLayout.fit_answers) as text, one line a space, its id passed through `rename`, sorted.
static func answers_text(answers: Dictionary, rename: Callable) -> String:
	var lines: PackedStringArray = []
	for id: Variant in answers:
		lines.append("%s|%s" % [rename.call(str(id)), var_to_str(answers[id]).replace("\n", " ")])
	lines.sort()
	return "\n".join(lines)

## What LayoutPipeline.fingerprint() hashes (fingerprint_lines()), as sorted text with every space id passed through `rename`.
static func layout_text(result: LayoutPipeline.LayoutResult, rename: Callable) -> String:
	var lines: PackedStringArray = LayoutPipeline.fingerprint_lines(result, rename)
	lines.sort()
	return "\n".join(lines)

## Step 5: the rule's moves of a laid-out layout, as found.json's `rooms` holds them, by room key: L-4's moves
## (RoomPositions.detached_moves_of()) and the rivers under their bridges as `position`s with `origin: "rule"`, the rule
## and the evidence; beside them in `found` what the load needs to make them again (`move`: the rule's words, the
## anchor, its exit, the room the group grew from and the room's place in it, which give the rule's order; `under`: the
## bridge and the river's course either side of it); and the rooms of water a deck may stand in with their banks
## (`found.banks`, LayoutLand.bank_pairs()).
func rule_moves(layout: MapLayout) -> Dictionary:
	var result: Dictionary = {}
	for move: Dictionary in RoomPositions.detached_moves_of(layout):
		var entry: Dictionary = result.get_or_add(key(move["room"]), {})
		entry["position"] = {"at": cell_list(move["at"]), "was": cell_list(move["from"]), "origin": "rule",
			"rule": RoomPositions.DETACHED_RULE, "evidence": move["evidence"]}
		(entry.get_or_add("found", {}) as Dictionary)["move"] = {"how": move["how"], "anchor": key(move["anchor"]),
			"way": move["way"], "start": key(move["start"]), "n": move["n"]}
	var under_bridges: Dictionary[String, Array] = layout.under_bridges()
	for river: String in under_bridges:
		var under: Array = under_bridges[river]
		var bridge: String = str(under[0])
		var entry: Dictionary = result.get_or_add(key(river), {})
		entry["position"] = {"at": cell_list(layout.cell_of(river)), "was": cell_list(layout.mmapper_cell(river)), "origin": "rule",
			"rule": RoomPositions.UNDER_RULE, "evidence": "%s runs under %s (%s), on its course between %s and %s" % [
				catalogue.rooms[river].get("name", ""), catalogue.rooms[bridge].get("name", ""), key(bridge), key(str(under[1])),
				key(str(under[2]))]}
		(entry.get_or_add("found", {}) as Dictionary)["under"] = {"bridge": key(bridge), "course": [key(str(under[1])), key(str(under[2]))]}
	var banks: Dictionary = LayoutLand.bank_pairs(layout)
	for id: Variant in banks:
		var pairs: Array = []
		for pair: Array in banks[id]:
			pairs.append([key(str(pair[0])), key(str(pair[1])), int(pair[2])])
		var entry: Dictionary = result.get_or_add(key(str(id)), {})
		(entry.get_or_add("found", {}) as Dictionary)["banks"] = pairs
	return result

static func cell_list(cell: Vector3i) -> Array:
	return [cell.x, cell.y, cell.z]

## The step-5 check: the map laid out again with `next` as the found layer a load reads (written, read back and bound
## as OverlayIO binds it) stands exactly as `laid`, the rule's own layout: the same LayoutPipeline.fingerprint(), the
## same moves of the hand and the rule in the same order, the same rivers under the same bridges and the same decks.
## The moves must come from the file (state "stored", none refused).
##
## (The placement answers' own check is land_check().)
##
## Both layouts stand under the file's ids (matched_rules()), so the two are compared as they are. One line a part that
## differs, and under it the spaces and the rooms that do (differing_lines()): the stored form's line and the rules'.
func moves_check(next: Dictionary, laid: LayoutPipeline.LayoutResult) -> Array[String]:
	var differences: Array[String] = []
	var same := func(id: String) -> String: return id
	# The moves from the file, the placements searched, on no land: as the rule laid the map out.
	var again: LayoutPipeline.LayoutResult = lay_out_from(next, false, true)
	if not again.error.is_empty():
		return ["the map does not lay out from the stored form: " + again.error]
	if str(again.moves.get("state", "")) != "stored" or again.layout.found_moves.has("refused"):
		differences.append("the moves are not read back from the stored form: %s%s" % [again.moves,
			" (refused: %s)" % again.layout.found_moves["refused"] if again.layout.found_moves.has("refused") else ""])
	if LayoutPipeline.fingerprint(again) != LayoutPipeline.fingerprint(laid):
		differences.append("the layout's fingerprint differs")
		differences.append_array(differing_lines(layout_text(again, same), layout_text(laid, same), 2))
	for part: String in ["moved", "under", "decks"]:
		if moves_text(again.layout, part) != moves_text(laid.layout, part):
			differences.append("the %s differ" % part)
			var named: Array[String] = differing_lines(part_lines(again.layout, part), part_lines(laid.layout, part), 1)
			if named.is_empty():
				named.append("  the same entries, in another order")
			differences.append_array(named)
	return differences

## The lines of two texts that differ, for a failed check: each text's lines by their first `fields` fields (a space's or
## a room's `kind|id`, or the id alone), and for every key whose line is not the same in both, "  <key>: stored <rest>;
## the rules <rest>" ("none" where one side has no such line). In the keys' order, CHECK_NAMED at most and then how
## many more. [] where the two hold the same lines, whatever their order.
static func differing_lines(stored_text: String, rules_text: String, fields: int) -> Array[String]:
	var sides: Array[Dictionary] = [{}, {}]
	var texts: Array[String] = [stored_text, rules_text]
	for side: int in range(2):
		for line: String in texts[side].split("\n", false):
			var parts: PackedStringArray = line.split("|")
			var key: String = "|".join(parts.slice(0, fields))
			sides[side][key] = "|".join(parts.slice(fields))
	var keys: Dictionary = {}
	for side: Dictionary in sides:
		for key: Variant in side:
			if str(sides[0].get(key, "none")) != str(sides[1].get(key, "none")):
				keys[key] = true
	var ordered: Array = keys.keys()
	ordered.sort()
	var result: Array[String] = []
	for key: Variant in ordered.slice(0, CHECK_NAMED):
		result.append("  %s: stored %s; the rules %s" % [key, str(sides[0].get(key, "none")), str(sides[1].get(key, "none"))])
	if ordered.size() > CHECK_NAMED:
		result.append("  ... and %d more" % (ordered.size() - CHECK_NAMED))
	return result

## A layout's moves, rivers under bridges or decks (moves_text()) as lines `key|value`, one an entry, for
## differing_lines().
static func part_lines(layout: MapLayout, part: String) -> String:
	var held: Dictionary = layout.moved_rooms() if part == "moved" else (layout.under_bridges() if part == "under" else layout.deck_pairs())
	var lines: PackedStringArray = []
	for key: Variant in held:
		lines.append("%s|%s" % [key, var_to_str(held[key]).replace("\n", " ")])
	return "\n".join(lines)

## A layout's moves (`moved`, every room a hand or the rule moved and why, in order), rivers under bridges (`under`) or
## decks (`decks`) as one text, for the step-5 check.
static func moves_text(layout: MapLayout, part: String) -> String:
	match part:
		"moved":
			return var_to_str(layout.moved_rooms())
		"under":
			return var_to_str(layout.under_bridges())
	return var_to_str(layout.deck_pairs())

## What a run found, in counts: spaces by rule, the skies kept by sky, and how the ids were given.
func census_of(next: Dictionary, matched: Dictionary) -> Dictionary:
	var by_rule: Dictionary = {}
	for id: Variant in next["spaces"]:
		var rule: String = str((next["spaces"][id] as Dictionary).get("rule", ""))
		by_rule[rule] = int(by_rule.get(rule, 0)) + 1
	var by_sky: Dictionary = {}
	var sky: Dictionary = (next["facts"] as Dictionary).get("sky", {})
	for room: Variant in sky:
		by_sky[sky[room]] = int(by_sky.get(sky[room], 0)) + 1
	var how: Dictionary = {}
	for today: Variant in matched.get("how", {}):
		var kind: String = str(matched["how"][today])
		how[kind] = int(how.get(kind, 0)) + 1
	if not (matched.get("gone", []) as Array).is_empty():
		how["gone"] = (matched["gone"] as Array).size()
	return {"spaces": (next["spaces"] as Dictionary).size(), "rules": by_rule, "skies": by_sky, "ids": how,
		"rooms": catalogue.rooms.size(), "moves": moves_census(next)}

## The rule's moves a found file holds, by rule (L-4, L-2b), and the rooms of water a deck may stand in (`banks`).
static func moves_census(found: Dictionary) -> Dictionary:
	var counted: Dictionary = {}
	var rooms: Dictionary = found.get("rooms", {})
	for id: Variant in rooms:
		var entry: Dictionary = rooms[id] if rooms[id] is Dictionary else {}
		if entry.get("position") is Dictionary:
			var rule: String = str(entry["position"].get("rule", ""))
			counted[rule] = int(counted.get(rule, 0)) + 1
		if entry.get("found") is Dictionary and (entry["found"] as Dictionary).has("banks"):
			counted["banks"] = int(counted.get("banks", 0)) + 1
	return counted

## The migration check (section 8): the file as stored, read back as a load binds it (OverlayKeys.bind_found(),
## SpaceRulesLoad.as_rules()), against the rules' own result: the same spaces, each with the same rooms, own rooms,
## main way and room inside (as the layout reads them back), entrance, parent, rule, name, kind and icon, under its
## matched id. One line a difference.
func migration_check(next: Dictionary, matched: Dictionary, today: Dictionary) -> Array[String]:
	var found: Dictionary = JSON.parse_string(FoundLayer.layout(next))
	OverlayKeys.bind_found(found, catalogue, null, OverlayIO.key_source(found_path))
	var back: SpaceRules = SpaceRulesLoad.as_rules(found, catalogue)
	var differences: Array[String] = []
	var ids: Dictionary = matched.get("ids", {})
	var memory: Dictionary = {}
	for id: StringName in rules.entries:
		memory[id] = StringName(SpaceIds.bound_space_id(str(ids.get(today[str(id)], today[str(id)])), catalogue, OverlayIO.key_source(found_path)))
	if back.entries.size() != rules.entries.size():
		differences.append("%d spaces read back, the rules found %d" % [back.entries.size(), rules.entries.size()])
	for id: StringName in rules.entries:
		var bound: StringName = memory[id]
		if not back.entries.has(bound):
			differences.append("%s is not read back (as %s)" % [id, bound])
			continue
		# The room inside as the layout reads it (SpaceIds.room_inside()): the stored frame may be another than the rules
		# seeded, the room inside the same (kept_frames()).
		var was: Dictionary = rules.entries[id]
		var now: Dictionary = back.entries[bound]
		for field: String in ["members", "own"]:
			if sorted_strings(was.get(field, [])) != sorted_strings(now.get(field, [])):
				differences.append("%s: its %s differ" % [id, field])
		for field: String in ["rule", "name", "kind", "icon", "front"]:
			if str(was.get(field, "")) != str(now.get(field, "")):
				differences.append("%s: its %s %s read back as %s" % [id, field, was.get(field, ""), now.get(field, "")])
		var targets: Callable = SpaceSchema.catalogue_targets(catalogue)
		var cell_of: Callable = SpaceSchema.catalogue_cells(catalogue)
		var inside: String = SpaceIds.room_inside(was, targets, cell_of)
		var inside_now: String = SpaceIds.room_inside(now, targets, cell_of)
		if inside != inside_now:
			differences.append("%s: the room it is entered at, %s, read back as %s" % [id, inside, inside_now])
		var parent: String = str(was.get("parent_id", ""))
		var parent_now: String = str(memory.get(StringName(parent), "")) if not parent.is_empty() else ""
		if parent_now != str(now.get("parent_id", "")):
			differences.append("%s: its parent %s read back as %s" % [id, parent, now.get("parent_id", "")])
	return differences

static func sorted_strings(values: Variant) -> Array:
	var result: Array = []
	if values is Array or values is PackedStringArray:
		for value: Variant in values:
			result.append(str(value))
	result.sort()
	return result

# --- review, accept, reject -------------------------------------------------------------------------------------------

## The last run's diff, its numbers as written; [] with the reason in `errors` where there is none.
func read_entries(errors: Array[String]) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if not FileAccess.file_exists(diff_path()):
		errors.append("No diff at %s: run `found run` first." % diff_path())
		return result
	for change: Dictionary in FoundReview.read_diff(diff_path(), errors):
		result.append(JsonFile.whole_numbers(change) as Dictionary)
	return result

## The entries not yet accepted or rejected that every filter given keeps.
static func open_entries(entries: Array[Dictionary], options: Dictionary) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for change: Dictionary in entries:
		if change.has("done"):
			continue
		if options.has("--type") and str(change["type"]) != str(options["--type"]):
			continue
		if options.has("--rule") and str(change.get("rule_id", "")) != str(options["--rule"]):
			continue
		if options.has("--flag") and not str(options["--flag"]) in (change.get("flags", []) as Array):
			continue
		result.append(change)
	return result

func review(options: Dictionary) -> Dictionary:
	var errors: Array[String] = []
	var entries: Array[Dictionary] = read_entries(errors)
	if not errors.is_empty():
		return refusal("\n".join(errors))
	var open: Array[Dictionary] = open_entries(entries, options)
	if options.has("--json"):
		return {"code": DONE, "out": JSON.stringify(open) + "\n", "err": ""}
	var lines: PackedStringArray = FoundReview.review_lines(open)
	lines.append("%d open entries (%s) of %d in %s%s" % [open.size(), counts_text(type_counts(open)), entries.size(), diff_path(),
		"" if stale_reason().is_empty() else "; " + stale_reason()])
	return {"code": DONE, "out": "\n".join(lines) + "\n", "err": ""}

## Why the last run's diff no longer applies to the found file on disk, or "".
func stale_reason() -> String:
	if not FileAccess.file_exists(record_path()):
		return "no record of the last run at %s: run again" % record_path()
	var record: Variant = JSON.parse_string(FileAccess.get_file_as_string(record_path()))
	if not record is Dictionary:
		return "the record of the last run does not read: run again"
	if str(record.get("found", "")) != found_path:
		return "the last run was made against %s, not %s: run again" % [record.get("found", ""), found_path]
	if str(record.get("md5", "")) != file_md5(found_path):
		return "%s changed since the last run: run again" % found_path
	return ""

## accept or reject the entries the words and the options name.
func decide(verb: String, words: PackedStringArray, options: Dictionary) -> Dictionary:
	var numbers: Array[int] = []
	for word: String in words:
		if not word.is_valid_int():
			return failure("found %s takes entry numbers, --all or --unflagged: %s" % [verb, word])
		numbers.append(int(word))
	var filtered: bool = options.has("--type") or options.has("--rule") or options.has("--flag")
	if numbers.is_empty() and not options.has("--all") and not options.has("--unflagged") and not filtered:
		return failure("found %s needs entry numbers, --all, --unflagged or a --type, --rule or --flag." % verb)
	var stale: String = stale_reason()
	if not stale.is_empty():
		return refusal("found %s refused: %s." % [verb, stale])
	var errors: Array[String] = []
	var entries: Array[Dictionary] = read_entries(errors)
	if not errors.is_empty():
		return refusal("\n".join(errors))
	var open: Array[Dictionary] = open_entries(entries, options)
	var picked: Array[Dictionary] = []
	if numbers.is_empty() and not options.has("--unflagged"):
		picked = open
	else:
		picked = FoundReview.pick(open, numbers, options.has("--unflagged"))
	for n: int in numbers:
		if not picked.any(func(change: Dictionary) -> bool: return int(change["n"]) == n):
			return refusal("found %s: entry %d is not an open entry%s." % [verb, n, " of that filter" if filtered else ""])
	if picked.is_empty():
		return refusal("found %s: no open entry is named." % verb)
	var found: Dictionary = FoundLayer.read(found_path, errors)
	if not errors.is_empty():
		return refusal("\n".join(errors))
	var next: Dictionary = FoundLayer.read(next_path(), errors)
	if not errors.is_empty() or next.is_empty():
		return refusal("The last run's file does not read: %s" % next_path())
	if found.is_empty():
		found = FoundLayer.empty({"tool": TOOL})
	var spaces_text: String = ""
	if verb == "accept":
		FoundReview.accept(found, picked)
		# What the bake holds was made from the spaces and the moves as they stood: stale until bake-input runs again.
		if (found.get("bake", {}) as Dictionary).has("layers") and picked.any(func(change: Dictionary) -> bool: return change["type"] != "sky"):
			found["bake"]["layers"] = ""
		# The header is the run's: the map, the rules and the layers the accepted entries were found with.
		found["found"] = (next["found"] as Dictionary).duplicate(true)
	else:
		var why: String = str(options.get("--why", "turned down in review"))
		var on: String = Time.get_date_string_from_system()
		var layer: Dictionary = {}
		var adds: bool = picked.any(func(change: Dictionary) -> bool: return change["type"] == "added")
		var written: String = ""
		if adds:
			written = FileAccess.get_file_as_string(spaces_path) if FileAccess.file_exists(spaces_path) else ""
			var parsed: Variant = JSON.parse_string(written) if not written.is_empty() else null
			if not parsed is Dictionary:
				return refusal("The spaces layer a rejection is written to does not read: " + spaces_path)
			layer = parsed
		var said_before: Dictionary = (layer.get("spaces", {}) as Dictionary).duplicate(true) if layer.get("spaces") is Dictionary else {}
		FoundReview.reject(found, layer, picked, why, on)
		if adds:
			var turned_down: Dictionary = {}
			for change: Dictionary in picked:
				if change["type"] == "added":
					# What the layer said of the space already (a hand's name or model over the rules') stays with it.
					var entry: Dictionary = (said_before.get(change["id"], {}) as Dictionary).duplicate(true) if said_before.get(change["id"]) is Dictionary else {}
					entry.merge(layer["spaces"][change["id"]], true)
					turned_down[change["id"]] = entry
			spaces_text = OverlayIO.patch_text(written, "spaces", turned_down)
			var reread: Variant = JSON.parse_string(spaces_text)
			if not reread is Dictionary or not turned_down.keys().all(func(id: Variant) -> bool:
					return OverlayIO.same(((reread as Dictionary).get("spaces", {}) as Dictionary).get(id), turned_down[id])):
				return refusal("found reject could not write the rejections into %s as it is laid out" % spaces_path)
	recount(found)
	var invalid: String = FoundLayer.validate(JsonFile.whole_numbers(found))
	if not invalid.is_empty():
		return refusal("found %s would write a file that does not check: %s" % [verb, invalid])
	if not spaces_text.is_empty() and AtomicFile.write_text(spaces_path, spaces_text) != OK:
		return refusal("Could not write " + spaces_path)
	if FoundLayer.write(found_path, found) != OK:
		return refusal("Could not write " + found_path)
	var done: Dictionary = {}
	for change: Dictionary in picked:
		done[int(change["n"])] = true
	for change: Dictionary in entries:
		if done.has(int(change["n"])):
			change["done"] = "accepted" if verb == "accept" else "rejected"
	if AtomicFile.write_text(diff_path(), FoundReview.diff_text(entries)) != OK:
		return refusal("Could not write " + diff_path())
	# The diff now applies to the file as written.
	var record: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(record_path()))
	record["md5"] = file_md5(found_path)
	AtomicFile.write_text(record_path(), JSON.stringify(record, "\t", true) + "\n")
	var left: int = open_entries(entries, {}).size()
	return {"code": DONE, "out": "found %s: %d entries (%s) into %s%s; %d open entries left\n" % [verb, picked.size(),
		counts_text(type_counts(picked)), found_path, " and " + spaces_path if not spaces_text.is_empty() else "", left], "err": ""}

# --- land (BAKE.16 step 1) ---------------------------------------------------------------------------------------------

## `land`: see the header. The placement answers searched on the bake folder's land from found.json's spaces and moves, checked
## against their stored form, written as found_land.json into that folder. found.json is read, never written.
func land(map_path: String, emit: String) -> Dictionary:
	if map_path.is_empty() or not MapSeed.is_seed(map_path):
		return failure("found land needs --map=<the MMapper XML map>%s" % ("" if map_path.is_empty() else "; not found: " + map_path))
	if emit.is_empty():
		return failure(NO_EMIT % "land")
	var errors: Array[String] = []
	var stored: Dictionary = FoundLayer.read(found_path, errors)
	if not errors.is_empty():
		return refusal("\n".join(errors))
	if stored.is_empty():
		return refusal("found land: %s does not exist; run found first." % found_path)
	var started: int = Time.get_ticks_msec()
	say("found land: started %s, map %s, land %s" % [Time.get_time_string_from_system(), map_path, land_dir])
	var error: String = load_map(map_path)
	if not error.is_empty():
		return failure(error)
	if land_holder() == null:
		return refusal("found land: no baked land for this map in %s (world.json missing or made for another map)" % land_dir)
	var searched: LayoutPipeline.LayoutResult = land_search(stored)
	if not searched.error.is_empty():
		return refusal("found land could not lay the map out on the land: " + searched.error)
	var answers: Dictionary = FoundMatch.placements(searched.layout, portable_id)
	# Only the spaces found.json holds, as found.json's `placed` always did: a space only a hand's layer states is searched at load.
	for id: Variant in answers.keys():
		if not (stored.get("spaces", {}) as Dictionary).has(id):
			answers.erase(id)
	var file: Dictionary = FoundLayer.land_file(answers, FoundLayer.placement_inputs(overlay.data), land_stamp())
	var differences: Array[String] = land_check(stored, searched, file)
	if not differences.is_empty():
		var shown: Array[String] = differences.slice(0, CHECK_LINES)
		return refusal("the placement check failed", "found land: the check FAILED, %d differences:\n%s\n" % [differences.size(), "\n".join(PackedStringArray(shown))])
	DirAccess.make_dir_recursive_absolute(land_dir)
	if FoundLayer.write_land(land_dir, file) != OK:
		return refusal("Could not write " + land_dir.path_join(FoundLayer.LAND_FILE))
	var laid_out: String = hand_layout(map_path, emit)
	if not laid_out.is_empty():
		return refusal(laid_out)
	return {"code": DONE, "out": "found land: %d fits, searched on the land %s; every one read back from the stored form is the search's; %s, the layout handed over as %s (%.1f s)\n" % [
		answers.size(), str(file["land"]), land_dir.path_join(FoundLayer.LAND_FILE), emit, (Time.get_ticks_msec() - started) / 1000.0], "err": ""}

func layout_only(map_path: String, emit: String) -> Dictionary:
	if map_path.is_empty() or not MapSeed.is_seed(map_path):
		return failure("found layout needs --map=<a map seed folder>")
	if emit.is_empty():
		return failure(NO_EMIT % "layout")
	var why: String = hand_layout(map_path, emit)
	if not why.is_empty():
		return refusal(why)
	return {"code": DONE, "out": "found layout: handed over as %s\n" % emit, "err": ""}

func hand_layout(map_path: String, emit: String) -> String:
	var laid: LayoutPipeline.LayoutResult = BakeLoad.load(map_path, true, false, OverlaySchema.GAME_OVERLAY)
	if not laid.error.is_empty():
		return "found land could not lay the map out as the game draws it: " + laid.error
	var why: String = LayoutEmit.write(laid.catalogue, emit)
	if not why.is_empty():
		return why
	return OverlayBake.write(laid.overlay, laid.catalogue, land_dir)

## The map laid out on the land from the file `file` (found_land.json as written): every fit answer (to the bit) must be the
## search's. The differences, "" lines none.
func land_check(stored: Dictionary, searched: LayoutPipeline.LayoutResult, file: Dictionary) -> Array[String]:
	var differences: Array[String] = []
	var same := func(id: String) -> String: return id
	var stored_form: LayoutPipeline.LayoutResult = lay_out_from(stored, true, false, file)
	if not stored_form.error.is_empty():
		return ["the map does not lay out on the land from the stored form: " + stored_form.error]
	if str(stored_form.placed.get("state", "")) != "stored":
		differences.append("the placements are not read back from the stored form: %s" % stored_form.placed)
	var fits: Array[String] = differing_lines(answers_text(stored_form.layout.fit_answers, same), answers_text(searched.layout.fit_answers, same), 1)
	if not fits.is_empty():
		differences.append("the fit answers differ")
		differences.append_array(fits)
	return differences

# --- bake-input (landing 7) ---------------------------------------------------------------------------------------------

## The layers a load reads for the bake, as geo --shipped reads them: found.json first, the shipped layers
## after it, the shipped spaces layer last as the layer "edited". Never the user's overlay.
func bake_stack() -> Array[String]:
	# The game's order (MapOverlay.DEFAULTS): layout_hand.json in its own place, under the Pandora layer, as `run` reads
	# them; not last, which laid it over pandora.json and made a space both state stale for ever.
	var stack: Array[String] = [found_path]
	var placed: bool = false
	for path: String in layer_paths:
		if path == MapOverlay.SPACES or path == spaces_path:
			if not placed:
				stack.append(spaces_path)
				placed = true
		else:
			stack.append(path)
	if not placed:
		stack.append(spaces_path)
	return stack

## The map laid out as a load lays it out for the bake (bake_stack(): found.json and the shipped layers, none edited;
## the story off: the bake's input is the layers' storeys, never the last bake's choice, circular otherwise), committed.
## On the map this tool already parsed (load_map(): a refresh's run lays it out several times before), on no land, by
## LayoutPipeline.relayout(), the pipeline layout_pipeline_smoke holds to load(). Called inside without_world().
func bake_layout(map_path: String) -> LayoutPipeline.LayoutResult:
	var failed := LayoutPipeline.LayoutResult.new()
	var error: String = load_map(map_path)
	if not error.is_empty():
		failed.error = error
		return failed
	var stack: Array[String] = bake_stack()
	if not FileAccess.file_exists(spaces_path):
		stack.erase(spaces_path)
	var layers := MapOverlay.new()
	if not OverlayMerge.load_files(layers, stack, catalogue, false):
		failed.error = layers.error
		return failed
	var options := LayoutPipeline.Options.new()
	options.check_edits = false
	options.apply_story = false
	var laid: LayoutPipeline.LayoutResult = LayoutPipeline.relayout(catalogue, layers, options)
	if laid.error.is_empty():
		LayoutPipeline.commit(laid)
	return laid

## found.json's `bake` section as the map, the layers and the rules give it now (bake_layout(), BakeAnswer.of()), over no bake
## (without_world()); {} where the map does not lay out.
func bake_answer(map_path: String) -> Dictionary:
	return without_world(func() -> Dictionary:
		var laid: LayoutPipeline.LayoutResult = bake_layout(map_path)
		return BakeAnswer.of(laid, map_path) if laid.error.is_empty() else {})

## `work` run over an empty bake folder with the story off: found's bake input is the map, the layers and the rules, and no file of
## data/world or of a trial bake changes it (Fable's decision, 2026-12-06: found.json's `bake` was made over the last bake's ways and
## land, and every bake that moved a way staled it).
static func without_world(work: Callable) -> Variant:
	var kept: Dictionary = {}
	for name: String in [BakeFolder.WORLD_FINE_ENV, BakeFolder.HEIGHTS_ENV]:
		kept[name] = OS.get_environment(name)
	var none: String = OS.get_user_data_dir().path_join("found-no-world-%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(none)
	OS.set_environment(BakeFolder.WORLD_FINE_ENV, none)
	OS.set_environment(BakeFolder.HEIGHTS_ENV, "off")
	var result: Variant = work.call()
	for name: String in kept:
		if str(kept[name]).is_empty():
			OS.unset_environment(name)
		else:
			OS.set_environment(name, str(kept[name]))
	DirAccess.remove_absolute(none)
	return result

## `bake-input`: see the header. The answer's text is the file's bytes when --out is given.
func bake_input(map_path: String, out: String, facts: String = "", census_file: String = "") -> Dictionary:
	return without_world(_bake_input.bind(map_path, out, facts, census_file))

func _bake_input(map_path: String, out: String, facts: String, census_file: String) -> Dictionary:
	if map_path.is_empty() or not MapSeed.is_seed(map_path):
		return failure("found bake-input needs --map=<the MMapper XML map>%s" % ("" if map_path.is_empty() else "; not found: " + map_path))
	var errors: Array[String] = []
	var stored: Dictionary = FoundLayer.read(found_path, errors)
	if not errors.is_empty():
		return refusal("\n".join(errors))
	if stored.is_empty():
		return refusal("found bake-input: %s does not exist; run found first." % found_path)
	say("found bake-input: started %s, map %s" % [Time.get_time_string_from_system(), map_path])
	var started: int = Time.get_ticks_msec()
	var laid: LayoutPipeline.LayoutResult = bake_layout(map_path)
	if not laid.error.is_empty():
		return refusal("found bake-input could not lay the map out: " + laid.error)
	say("found bake-input: laid out as a load lays it out in %.1f s" % ((Time.get_ticks_msec() - started) / 1000.0))
	var made: String = bake_facts(laid, map_path, facts, census_file)
	if not made.is_empty():
		return refusal(made)
	var answer: Dictionary = BakeAnswer.of(laid, map_path)
	var counted: String = "%d spaces hold %d of %d rooms, %d rooms off MMapper's cell, %d rects, %d paths" % [(answer["spaces"] as Dictionary).size(),
		int(answer["held"]), int(answer["rooms"]), (answer["positions"] as Dictionary).size(), (answer["rects"] as Dictionary).size(),
		(answer["paths"] as Dictionary).size()]
	if not out.is_empty():
		if AtomicFile.write_text(out, JSON.stringify(answer, "\t")) != OK:
			return refusal("Could not write " + out)
		return {"code": DONE, "out": "found bake-input: %s, the bake's list in %s (%.1f s)\n" % [counted, out, (Time.get_ticks_msec() - started) / 1000.0], "err": ""}
	var section: Dictionary = answer.duplicate()
	section["layers"] = RoomPositions.inputs_fingerprint(laid.overlay.data)
	stored["bake"] = section
	var invalid: String = FoundLayer.validate(JsonFile.whole_numbers(stored))
	if not invalid.is_empty():
		return refusal("found bake-input would write a file that does not check: " + invalid)
	var was_md5: String = file_md5(found_path)
	if FoundLayer.write(found_path, stored) != OK:
		return refusal("Could not write " + found_path)
	# A last run's diff still applies to the file as it is now.
	if FileAccess.file_exists(record_path()):
		var record: Variant = JSON.parse_string(FileAccess.get_file_as_string(record_path()))
		if record is Dictionary and str(record.get("md5", "")) == was_md5:
			record["md5"] = file_md5(found_path)
			AtomicFile.write_text(record_path(), JSON.stringify(record, "\t", true) + "\n")
	var header_layers: Dictionary = (stored["found"] as Dictionary).get("layers", {}) if (stored["found"] as Dictionary).get("layers") is Dictionary else {}
	var note: String = "" if str(header_layers.get("layout_inputs", "")) == str(section["layers"]) \
		else "; the header's layout_inputs (%s) are not the layers' (%s): run found again" % [header_layers.get("layout_inputs", "none"), section["layers"]]
	return {"code": DONE, "out": "found bake-input: %s, into %s (%.1f s)%s\n" % [counted, found_path, (Time.get_ticks_msec() - started) / 1000.0, note], "err": ""}

## The bake's Godot input pass on this layout (BAKE.7, BakeFacts): the settle input into `facts` and the rect census into `census_file`
## where they are named. "" or why one could not be written.
func bake_facts(laid: LayoutPipeline.LayoutResult, map_path: String, facts: String, census_file: String) -> String:
	if not facts.is_empty():
		var settled: Dictionary = BakeFacts.settle(laid.layout, laid.catalogue, laid.overlay, map_path)
		if not BakeFacts.write(settled, facts):
			return "found bake-input: could not write " + facts
		say("found bake-input: settle input: %s -> %s" % [BakeFacts.summary(settled), facts])
	if not census_file.is_empty() and not BakeFacts.write(BakeFacts.census(laid.layout, laid.catalogue, map_path), census_file):
		return "found bake-input: could not write " + census_file
	return ""

## The header's census of what the file now holds.
static func recount(found: Dictionary) -> void:
	var top: Dictionary = found.get_or_add("found", {})
	var counted: Dictionary = (top.get("census", {}) as Dictionary).duplicate(true)
	counted["spaces"] = (found.get("spaces", {}) as Dictionary).size()
	counted["skies"] = ((found.get("facts", {}) as Dictionary).get("sky", {}) as Dictionary).size()
	counted.erase("ids")
	counted.erase("rules")
	var by_rule: Dictionary = {}
	for id: Variant in found.get("spaces", {}):
		var rule: String = str((found["spaces"][id] as Dictionary).get("rule", ""))
		by_rule[rule] = int(by_rule.get(rule, 0)) + 1
	counted["rules"] = by_rule
	counted["moves"] = moves_census(found)
	top["census"] = counted

# --- status -----------------------------------------------------------------------------------------------------------

func status(map_path: String) -> Dictionary:
	var errors: Array[String] = []
	var found: Dictionary = JsonFile.whole_numbers(FoundLayer.read(found_path, errors))
	if not errors.is_empty():
		return refusal("\n".join(errors))
	var lines: PackedStringArray = []
	var code: int = DONE
	if found.is_empty():
		lines.append("%s: none; a load computes every space as today" % found_path)
		code = REFUSED
	else:
		var top: Dictionary = found["found"]
		lines.append("%s: made %s by tool %s, steps %s; %d spaces, %d skies, %d retired, %d held" % [
			found_path, top.get("made", "?"), top.get("tool", "?"), top.get("steps", "?"), (found.get("spaces", {}) as Dictionary).size(),
			((found.get("facts", {}) as Dictionary).get("sky", {}) as Dictionary).size(), (found.get("retired", []) as Array).size(),
			(found.get("held", {}) as Dictionary).size()])
		if not map_path.is_empty():
			var error: String = load_map(map_path)
			if not error.is_empty():
				return failure(error)
			var state: Dictionary = FoundLayer.check(found, RulesHash.stamp(RuleSettings.of_map(catalogue)))
			var inputs: String = SpaceRulesLoad.fingerprint(overlay)
			var made_with: String = str((top.get("layers", {}) as Dictionary).get("rule_inputs", "")) if top.get("layers") is Dictionary else ""
			lines.append("against %s: %s%s" % [map_path, state["state"], "" if str(state["why"]).is_empty() else " (%s)" % state["why"]])
			lines.append("the shipped layers' statements the rules read: %s" % ("as made" if inputs == made_with else
				"changed since (%s, made with %s): run again" % [inputs, made_with]))
			var placed_inputs: String = RoomPositions.inputs_fingerprint(overlay.data)
			var placed_with: String = str((top.get("layers", {}) as Dictionary).get("layout_inputs", "")) if top.get("layers") is Dictionary else ""
			lines.append("the shipped layers' positions, sizes and spaces the rule's moves read: %s" % ("as made" if placed_inputs == placed_with
				else "changed since (%s, made with %s): run again" % [placed_inputs, placed_with if not placed_with.is_empty() else "none"]))
			# The placement answers are the `land` verb's file in the bake folder, not found.json's: said here, never refused.
			var land_path: String = land_dir.path_join(FoundLayer.LAND_FILE)
			var land_file: Dictionary = FoundLayer.read_land(catalogue, land_dir)
			lines.append("%s: %s" % [land_path, "none for this map (a load searches the placements itself); run the release or `found land`" if land_file.is_empty()
				else ("searched on the land %s%s" % [str(land_file.get("land", "")), "" if str(land_file.get("land", "")) == land_stamp() else " (the folder's land is now %s: `found land` again)" % land_stamp()])])
			if state["state"] != "fresh" or inputs != made_with or placed_inputs != placed_with:
				code = REFUSED
	if FileAccess.file_exists(diff_path()):
		var entries: Array[Dictionary] = read_entries(errors)
		var open: Array[Dictionary] = open_entries(entries, {})
		var stale: String = stale_reason()
		lines.append("the last run's diff: %d entries, %d open (%s)%s" % [entries.size(), open.size(), counts_text(type_counts(open)),
			"" if stale.is_empty() else "; " + stale])
	else:
		lines.append("no run's diff at %s" % diff_path())
	return {"code": code, "out": "\n".join(lines) + "\n", "err": ""}

# --- Small helpers ----------------------------------------------------------------------------------------------------

static func file_md5(path: String) -> String:
	return FileAccess.get_md5(path) if FileAccess.file_exists(path) else ""

static func type_counts(entries: Array[Dictionary]) -> Dictionary:
	var counts: Dictionary = {}
	for change: Dictionary in entries:
		counts[change["type"]] = int(counts.get(change["type"], 0)) + 1
	return counts

## `{"a": 2, "b": 1}` as "a 2, b 1", the keys in sorted order; "none" for none.
static func counts_text(counts: Dictionary) -> String:
	if counts.is_empty():
		return "none"
	var names: Array = counts.keys()
	names.sort()
	var parts: PackedStringArray = []
	for name: Variant in names:
		parts.append("%s %s" % [name, counts[name]])
	return ", ".join(parts)

# --- refresh (docs/current/map-knowledge.md, "The found layer") --------------------------------------------------------------------

## `refresh --since=DIR [--commits=FILE] [--dry-run]`: found.json brought up to date after the layers changed, in one
## go that takes nothing it cannot explain (tools/found_refresh.sh is its door: it writes the layers as they were when
## found.json was last committed into DIR, and the commits that touched them since into FILE).
##
##      --since may name several folders, the newest first: the first whose layers are those found.json was made from
##      (its header's `layers.placements`) is the base; each may hold `base.txt` (what it is) and `commits.tsv`.
##   1. `run`. A failed check, a map that does not load: refused, as `run` refuses.
##   2. Every entry of the diff, grouped by space, with what explains it: a change to a shipped layer since DIR
##      (layer_changes(): an entry of a layer's `rooms` or `spaces` added, taken out or said otherwise), found by
##      explain(): the entry's own space or room, a frame the hand names, a space over or under it, or a space or a room
##      and, for a placement or a rule's move only, a space beside it in the same frame. A sky needs a stated sky,
##      environment, building or region on the room or on a room of its space.
##   3. All explained, and the rules as found.json was made with: `accept --all`. Otherwise nothing is written; the
##      entries no change explains are listed and the answer is REFUSED: review them with `review` and decide by hand.
##      A change to the rules' code or settings since found.json was made explains nothing here, since no entry can
##      then be told from the rules' own change: every entry is for a reader.
##   4. `bake-input`, and what of the bake's input it changed (the bake itself is never run here).
##   5. `status`: fresh, or REFUSED.
##
## With nothing proposed, step 1 has brought the header up to date by itself where the layers changed, and 4 and 5
## follow. `--dry-run` stops after 2 and writes nothing (not the header either).
func refresh(map_path: String, since: String, commits_path: String, dry: bool) -> Dictionary:
	var candidates: PackedStringArray = since.split(",", false)
	for candidate: String in candidates:
		if not DirAccess.dir_exists_absolute(candidate):
			return failure("found refresh: --since names a folder that is not there: " + candidate)
	if candidates.is_empty():
		return failure("found refresh needs --since=<a folder holding the shipped layers as they were>[,<an older one>...]")
	var errors: Array[String] = []
	var before: Dictionary = FoundLayer.read(found_path, errors)
	if not errors.is_empty():
		return refusal("\n".join(errors))
	if not ((before.get("held", {}) as Dictionary).is_empty()):
		return refusal("found refresh refused: found.json holds %d rejected proposals (`held`), which a refresh cannot weigh: run, review and decide by hand." % (before["held"] as Dictionary).size())
	var kept_text: String = FileAccess.get_file_as_string(found_path) if FileAccess.file_exists(found_path) else ""
	var out: PackedStringArray = []
	refresh_header = not dry
	var ran: Dictionary = run(map_path)
	refresh_header = true
	out.append(str(ran.get("out", "")).strip_edges(false, true))
	if int(ran["code"]) != DONE:
		return {"code": int(ran["code"]), "out": "\n".join(out) + "\nfound refresh: refused, the run failed; nothing accepted\n", "err": str(ran.get("err", ""))}
	var entries: Array[Dictionary] = open_entries(read_entries(errors), {})
	if not errors.is_empty():
		return refusal("\n".join(errors), "\n".join(out) + "\n")
	var next: Dictionary = FoundLayer.read(next_path(), errors)
	# The folder is what found.json was made from, or explains nothing: the header keeps the md5 of every statement
	# of the layers its run read (`layers.placements`, FoundLayer.placement_inputs()), and the folder's layers must give it.
	var made_with: String = str(((before.get("found", {}) as Dictionary).get("layers", {}) as Dictionary).get("placements", "")) \
		if (before.get("found", {}) as Dictionary).get("layers") is Dictionary else ""
	since = candidates[0]
	var base_said: String = ""
	for candidate: String in candidates:
		var said_there: String = base_placements(candidate)
		if base_said.is_empty():
			base_said = said_there
		if said_there == made_with:
			since = candidate
			base_said = said_there
			break
	if commits_path.is_empty():
		commits_path = since.path_join("commits.tsv")
	var base_label: String = FileAccess.get_file_as_string(since.path_join("base.txt")).strip_edges() if FileAccess.file_exists(since.path_join("base.txt")) else since
	if base_said != made_with and not entries.is_empty():
		restore(kept_text)
		return refusal("found refresh refused: the layers in %s are not those found.json was made from" % since,
			"\n".join(out) + "\nfound refresh: REFUSED, the layers in %s (statements %s) are not those found.json was made from (%s): no change can be told since. found.json is as it was; review and accept by hand.\n" % [
				since, base_said, made_with if not made_with.is_empty() else "none kept"])
	var changes: Array[Dictionary] = layer_changes(since)
	var commits: Dictionary = read_commits(commits_path)
	var made: String = str((before.get("found", {}) as Dictionary).get("made", "never"))
	out.append("found refresh: %d open entries (%s); %d changes to the shipped layers since %s (found.json made %s): %s" % [
		entries.size(), counts_text(type_counts(entries)), changes.size(), base_label, made, changes_summary(changes)])
	# The commits behind the layers' changes; those to the code and the settings only where an entry wants a reader.
	var changed_layers: Dictionary = {}
	for change: Dictionary in changes:
		changed_layers[change["layer"]] = true
	out.append_array(commit_lines(commits, func(name: String) -> bool: return changed_layers.has(name)))
	var rules_was: String = str((before.get("found", {}) as Dictionary).get("rules", ""))
	var rules_now: String = RulesHash.stamp(RuleSettings.of_map(catalogue))
	var rules_changed: bool = not before.is_empty() and rules_was != rules_now
	if rules_changed:
		out.append("found refresh: the rules' version or settings changed since found.json was made (RULES_VERSION: raise it when a rule's output changed) (%s, now %s)" % [rules_was.left(12), rules_now.left(12)])
	var unexplained: Array[Dictionary] = []
	if not entries.is_empty():
		var explained: Dictionary = explain(entries, before, next, changes)
		out.append_array(explained_lines(entries, explained, changes, next, before))
		for change: Dictionary in entries:
			if str((explained[int(change["n"])] as Dictionary).get("how", "")).is_empty():
				unexplained.append(change)
	if dry:
		out.append("found refresh: a dry run; nothing written (%d of %d entries explained)" % [entries.size() - unexplained.size(), entries.size()])
		return {"code": DONE if unexplained.is_empty() and not (rules_changed and not entries.is_empty()) else REFUSED, "out": "\n".join(out) + "\n", "err": ""}
	if not unexplained.is_empty() or (rules_changed and not entries.is_empty()):
		var why: String = "%d of %d entries are explained by no change to a shipped layer" % [unexplained.size(), entries.size()] if not unexplained.is_empty() \
			else "the rules changed, so no entry can be told from the rules' own change"
		out.append("found refresh: REFUSED, %s; found.json is as it was. Review (`found review`), then `accept` or `reject` by hand, `bake-input` and `status`:" % why)
		for change: Dictionary in (unexplained if not unexplained.is_empty() else entries).slice(0, CHECK_LINES):
			out.append("  %4d  %s %s" % [change["n"], change["type"], change["id"]])
		var others: PackedStringArray = commit_lines(commits, func(name: String) -> bool: return not changed_layers.has(name) and not name.ends_with(".json") or name.ends_with("rule_settings.json"))
		if not others.is_empty():
			out.append("found refresh: what else changed since, that an entry may come from (the settings, the layout's code, this tool):")
			out.append_array(others)
		return refusal("found refresh refused: " + why, "\n".join(out) + "\n")
	if not entries.is_empty():
		var accepted: Dictionary = decide("accept", PackedStringArray(), {"--all": true})
		out.append(str(accepted.get("out", "")).strip_edges(false, true))
		if int(accepted["code"]) != DONE:
			restore(kept_text)
			return {"code": int(accepted["code"]), "out": "\n".join(out) + "\nfound refresh: the accept failed; found.json is as it was\n", "err": str(accepted.get("err", ""))}
	var bake_was: Dictionary = (before.get("bake", {}) as Dictionary).duplicate(true)
	var baked: Dictionary = bake_input(map_path, "")
	out.append(str(baked.get("out", "")).strip_edges(false, true))
	if int(baked["code"]) != DONE:
		restore(kept_text)
		return {"code": int(baked["code"]), "out": "\n".join(out) + "\nfound refresh: bake-input failed; found.json is as it was\n", "err": str(baked.get("err", ""))}
	var after: Dictionary = FoundLayer.read(found_path, errors)
	out.append("found refresh: the bake's input (`bake`; no bake is run here): %s" % bake_changes(bake_was, after.get("bake", {})))
	var state: Dictionary = status(map_path)
	out.append(str(state.get("out", "")).strip_edges(false, true))
	var fresh: bool = int(state["code"]) == DONE
	if not fresh:
		restore(kept_text)
		out.append("found refresh: NOT FRESH after the refresh (see above); found.json is as it was")
	else:
		out.append("found refresh: done, found.json is fresh; %s" % ("it is byte for byte as it was" if FileAccess.get_file_as_string(found_path) == kept_text
			else "it changed: commit it with the layers' change"))
	return {"code": DONE if fresh else REFUSED, "out": "\n".join(out) + "\n", "err": "" if fresh else "found refresh: not fresh"}

## found.json as it was before a refresh that failed after it wrote: the file's bytes back, and the last run's record
## no longer naming a file it was not made against.
func restore(text: String) -> void:
	if text.is_empty() or FileAccess.get_file_as_string(found_path) == text:
		return
	AtomicFile.write_text(found_path, text)
	if FileAccess.file_exists(record_path()):
		var record: Variant = JSON.parse_string(FileAccess.get_file_as_string(record_path()))
		if record is Dictionary:
			record["md5"] = file_md5(found_path)
			AtomicFile.write_text(record_path(), JSON.stringify(record, "\t", true) + "\n")

## FoundLayer.placement_inputs() of the shipped layers as the folder `since` holds them (each under its file name; a
## layer with no file there left out), read and bound as a run reads them: what a found.json made from them keeps in
## its header's `layers.placements`. "" where they do not read.
func base_placements(since: String) -> String:
	var paths: Array[String] = []
	for path: String in layer_paths:
		if FileAccess.file_exists(since.path_join(path.get_file())):
			paths.append(since.path_join(path.get_file()))
	var base := MapOverlay.new()
	if not OverlayMerge.load_files(base, paths, catalogue, false):
		return ""
	return FoundLayer.placement_inputs(base.data)

## What changed in the shipped layers since they stood as the files of the folder `since` say (each under its own file
## name; a layer with no file there is new): one record an entry of a layer's `rooms` or `spaces` that was added, taken
## out or says something else, {"layer", "section", "key", "how", "fields", "said", "rooms", "spaces"}: the fields that
## differ, the entry's evidence or note, the rooms it names by key (the room itself; a space entry's rooms, added and
## removed rooms, anchor and entrance) and the spaces it names by the id a file writes (the space itself; a `frame`).
## A change anywhere else in a layer that a load reads (an area's, a region's or a terrain's statement) is one record
## with `wide`: it reaches rooms no entry names, and explains nothing.
func layer_changes(since: String) -> Array[Dictionary]:
	var changes: Array[Dictionary] = []
	for path: String in layer_paths:
		var name: String = path.get_file()
		var now: Dictionary = read_layer(path)
		var was: Dictionary = read_layer(since.path_join(name))
		var sections: Dictionary = {}
		sections.merge(was)
		sections.merge(now)
		var names: Array = sections.keys()
		names.sort()
		for section: Variant in names:
			if str(section) in UNREAD_SECTIONS or OverlayIO.same(was.get(section), now.get(section)):
				continue
			var a: Variant = was.get(section, {})
			var b: Variant = now.get(section, {})
			if not str(section) in ENTRY_SECTIONS or not a is Dictionary or not b is Dictionary:
				changes.append({"layer": name, "section": str(section), "key": "", "how": "changed", "fields": [], "said": "", "rooms": [],
					"spaces": [], "wide": true})
				continue
			var keys_seen: Dictionary = {}
			keys_seen.merge(a)
			keys_seen.merge(b)
			var ordered: Array = keys_seen.keys()
			ordered.sort()
			for entry_key: Variant in ordered:
				if not OverlayIO.same((a as Dictionary).get(entry_key), (b as Dictionary).get(entry_key)):
					changes.append(layer_change(name, str(section), str(entry_key), (a as Dictionary).get(entry_key), (b as Dictionary).get(entry_key)))
	return changes

const ENTRY_SECTIONS: Array[String] = ["rooms", "spaces"]
## A layer's keys no layout reads: its comment, its format, the world's name, the Pandora tool's own account of its run.
const UNREAD_SECTIONS: Array[String] = ["_comment", "schema", "world", "pandora"]
## How much of a hand entry's evidence a refresh prints.
const SAID_LENGTH: int = 150

static func read_layer(path: String) -> Dictionary:
	if is_generated_layer(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	return parsed if parsed is Dictionary else {}

func layer_change(layer: String, section: String, entry_key: String, was: Variant, now: Variant) -> Dictionary:
	var a: Dictionary = was if was is Dictionary else {}
	var b: Dictionary = now if now is Dictionary else {}
	var fields: Array = []
	var seen: Dictionary = {}
	seen.merge(a)
	seen.merge(b)
	for field: Variant in seen:
		if not OverlayIO.same(a.get(field), b.get(field)):
			fields.append(str(field))
	fields.sort()
	var said: String = ""
	for entry: Dictionary in [b, a]:
		for field: String in ["evidence", "note"]:
			if said.is_empty() and entry.get(field) is String:
				said = str(entry[field])
		for field: Variant in fields:
			if said.is_empty() and entry.get(field) is Dictionary:
				said = str((entry[field] as Dictionary).get("evidence", (entry[field] as Dictionary).get("note", "")))
	var rooms: Dictionary = {}
	var spaces: Dictionary = {}
	if section == "rooms":
		rooms[room_key(entry_key)] = true
		for entry: Dictionary in [a, b]:
			# Its `local` space (a room line as held since FEAT.105), or a `frame` (a log line written before).
			if entry.get("local") is Dictionary and not str((entry["local"] as Dictionary).get("space", "")).is_empty():
				spaces[portable_id(str(entry["local"]["space"]))] = true
			for field: Variant in entry:
				if entry[field] is Dictionary and not str((entry[field] as Dictionary).get("frame", "")).is_empty():
					spaces[portable_id(str(entry[field]["frame"]))] = true
	else:
		spaces[portable_id(entry_key)] = true
		for entry: Dictionary in [a, b]:
			for field: String in ["rooms", "add", "remove"]:
				if entry.get(field) is Array:
					for room: Variant in entry[field]:
						rooms[room_key(str(room))] = true
			if entry.get("anchor") is Dictionary:
				for end: String in ["room", "to"]:
					if (entry["anchor"] as Dictionary).has(end):
						rooms[room_key(str(entry["anchor"][end]))] = true
			if entry.has("entrance"):
				rooms[room_key(str(entry["entrance"]))] = true
			# Schema 4: the room outside its main way, and the room inside where it names one.
			if entry.get("front") is String:
				rooms[room_key(SpaceIds.way_of(str(entry["front"]))[0])] = true
			if entry.get("into") is String:
				rooms[room_key(str(entry["into"]))] = true
	rooms.erase("")
	return {"layer": layer, "section": section, "key": entry_key, "how": "added" if was == null else ("taken out" if now == null else "changed"),
		"fields": fields, "said": said.left(SAID_LENGTH) + ("..." if said.length() > SAID_LENGTH else ""), "rooms": rooms.keys(), "spaces": spaces.keys()}

## A room's key as found.json writes it, from any form a layer has it in; "" for a room the map does not have.
func room_key(written: String) -> String:
	var bound: String = OverlayKeys.found_room(written, catalogue, OverlayIO.key_source(found_path))
	return key(bound) if catalogue.rooms.has(bound) else ""

static func changes_summary(changes: Array[Dictionary]) -> String:
	var counts: Dictionary = {}
	for change: Dictionary in changes:
		var label: String = "%s %s%s" % [change["layer"], change["section"], " (wide)" if change.has("wide") else ""]
		counts[label] = int(counts.get(label, 0)) + 1
	return counts_text(counts)

## The commits (read_commits()) of the files `wanted` takes, a line a file, COMMITS_SHOWN of each and each cut short.
static func commit_lines(commits: Dictionary, wanted: Callable) -> PackedStringArray:
	var lines: PackedStringArray = []
	for name: Variant in commits:
		if not wanted.call(str(name)):
			continue
		var shown: PackedStringArray = []
		for commit: Variant in (commits[name] as Array).slice(0, COMMITS_SHOWN):
			shown.append(str(commit).left(90))
		var more: int = (commits[name] as Array).size() - shown.size()
		lines.append("  %s: %s%s" % [name, "; ".join(shown), "" if more <= 0 else "; and %d more" % more])
	return lines

const COMMITS_SHOWN: int = 3

## The commits that touched each layer since found.json was committed, as tools/found_refresh.sh writes them: a line a
## commit, `<file name>\t<sha> <subject>`; {file name: [commit]}.
static func read_commits(path: String) -> Dictionary:
	var result: Dictionary = {}
	if path.is_empty() or not FileAccess.file_exists(path):
		return result
	for line: String in FileAccess.get_file_as_string(path).split("\n", false):
		var parts: PackedStringArray = line.split("\t", true, 1)
		if parts.size() == 2:
			(result.get_or_add(parts[0], []) as Array).append(parts[1])
	return result

## What explains each of `entries` (the open entries of a run's diff): {n: {"how", "by", "said"}}, `by` the index of the
## change in `changes` (layer_changes()), `how` one of
##   "own"     a hand's entry for the space itself, or a statement on the room itself (for a space: on one of its rooms);
##   "frame"   a hand's statement that names the space as a room's frame;
##   "family"  a space over or under it (its ancestors, its descendants, a space holding the room) has such a change;
##   "beside"  only for where a thing is put (BESIDE_TYPES): its space stands in the same frame as a space explained
##             by one of the above (in the world's frame: within the fit's reach of it besides), whose refit moves it;
##   ""        nothing: the entry is for a reader.
## `before` and `next` are found.json as it was and the run's file; a space's rooms are those of both.
func explain(entries: Array[Dictionary], before: Dictionary, next: Dictionary, changes: Array[Dictionary]) -> Dictionary:
	var rooms_of: Dictionary = {}
	var parent_of: Dictionary = {}
	for file: Dictionary in [before, next]:
		var spaces: Dictionary = file.get("spaces", {})
		for id: Variant in spaces:
			var held: Dictionary = rooms_of.get_or_add(str(id), {})
			for room: Variant in (spaces[id] as Dictionary).get("rooms", []):
				held[str(room)] = true
			if not str((spaces[id] as Dictionary).get("parent", "")).is_empty():
				parent_of[str(id)] = str(spaces[id]["parent"])
	# What the changes name: rooms and spaces by the change naming them, and the rooms within a named space besides.
	var stated_rooms: Dictionary = {}
	var sky_rooms: Dictionary = {}
	var stated_spaces: Dictionary = {}
	var framed: Dictionary = {}
	for index: int in range(changes.size()):
		var change: Dictionary = changes[index]
		if change.has("wide"):
			continue
		for room: Variant in change["rooms"]:
			if not stated_rooms.has(room):
				stated_rooms[room] = index
			if change["section"] == "rooms" and not sky_rooms.has(room) and (change["fields"] as Array).any(
					func(field: Variant) -> bool: return str(field) in SpaceRulesLoad.STATED_FIELDS):
				sky_rooms[room] = index
		for id: Variant in change["spaces"]:
			var into: Dictionary = stated_spaces if change["section"] == "spaces" else framed
			if not into.has(id):
				into[id] = index
	var reach: int = RuleSettings.of_map(catalogue).fit_reach
	var result: Dictionary = {}
	var firsts: Dictionary = {}
	for change: Dictionary in entries:
		var id: String = str(change["id"])
		var of_space: bool = not str(change["type"]) in ROOM_TYPES
		var rooms: Array = (rooms_of.get(id, {}) as Dictionary).keys() if of_space else [id]
		var answer: Dictionary = {"how": "", "by": -1, "said": ""}
		if of_space and stated_spaces.has(id):
			answer = {"how": "own", "by": stated_spaces[id], "said": "the hand's entry for the space"}
		if str(change["type"]) == "sky":
			# A sky: a statement the sky rule reads, on the room itself or on a room of the smallest space holding both
			# (a pocket's sky is its rooms' together), and nothing else.
			var held_with: Dictionary = rooms_of.get(smallest_holder(rooms_of, id), {})
			if sky_rooms.has(id):
				answer = {"how": "own", "by": sky_rooms[id], "said": "a stated sky on the room"}
			for room: Variant in sky_rooms:
				if answer["how"] == "" and held_with.has(room):
					answer = {"how": "family", "by": sky_rooms[room], "said": "a stated sky on %s, a room of the same space" % room}
			firsts[int(change["n"])] = answer
			continue
		if answer["how"] == "":
			for room: Variant in rooms:
				if stated_rooms.has(room):
					answer = {"how": "own", "by": stated_rooms[room], "said": "a statement on %s" % ("the room" if not of_space else "its room %s" % room)}
					break
		if answer["how"] == "" and of_space and framed.has(id):
			answer = {"how": "frame", "by": framed[id], "said": "a room placed in its frame"}
		if answer["how"] == "":
			# Over it: its ancestors, or for a room every space holding it. Under it: a named space whose ancestors hold it.
			var over: Array = []
			if of_space:
				var at: String = id
				var steps: int = 0
				while parent_of.has(at) and steps < 64:
					at = parent_of[at]
					over.append(at)
					steps += 1
			else:
				for space: Variant in rooms_of:
					if (rooms_of[space] as Dictionary).has(id):
						over.append(space)
			for space: Variant in over:
				for named: Dictionary in [stated_spaces, framed]:
					if answer["how"] == "" and named.has(space):
						answer = {"how": "family", "by": named[space], "said": "%s, which holds it" % space}
			if answer["how"] == "" and of_space:
				for named: Dictionary in [stated_spaces, framed]:
					for space: Variant in named:
						var at: String = str(space)
						var steps: int = 0
						while answer["how"] == "" and parent_of.has(at) and steps < 64:
							at = parent_of[at]
							steps += 1
							if at == id:
								answer = {"how": "family", "by": named[space], "said": "%s, a space inside it" % space}
		firsts[int(change["n"])] = answer
	# Beside: a placement or a rule's move (never a space's rooms, anchor, name or kind, never a sky) of a space that
	# stands in the same frame as a space explained above, whose refit takes or frees the cells its own fit reads; in
	# the world's frame, which holds half the map, only within the fit's reach of it on MMapper's grid.
	var explained_in: Dictionary = {}
	for change: Dictionary in entries:
		var first: Dictionary = firsts[int(change["n"])]
		if str(first["how"]).is_empty():
			continue
		var space: String = str(change["id"]) if not str(change["type"]) in ROOM_TYPES else str(smallest_holder(rooms_of, str(change["id"])))
		for named: Variant in [space]:
			(explained_in.get_or_add(str(parent_of.get(named, "")), []) as Array).append([named, int(first["by"])])
	for named: Dictionary in [stated_spaces, framed]:
		for space: Variant in named:
			(explained_in.get_or_add(str(parent_of.get(space, "")), []) as Array).append([str(space), int(named[space])])
	for change: Dictionary in entries:
		var n: int = int(change["n"])
		var answer: Dictionary = firsts[n]
		if str(answer["how"]).is_empty() and str(change["type"]) in BESIDE_TYPES:
			var id: String = str(change["id"])
			var space: String = id if not str(change["type"]) in ROOM_TYPES else str(smallest_holder(rooms_of, id))
			var frame: String = str(parent_of.get(space, "")) if not space.is_empty() else ""
			var rooms: Array = (rooms_of.get(id, {}) as Dictionary).keys() if not str(change["type"]) in ROOM_TYPES else [id]
			for other: Array in explained_in.get(frame, []):
				if str(other[0]) == space:
					continue
				if not frame.is_empty():
					answer = {"how": "beside", "by": other[1], "said": "in %s's frame with %s" % [frame, other[0]]}
					break
				var far: int = cells_apart(rooms, (rooms_of.get(other[0], {}) as Dictionary).keys(), reach)
				if far <= reach:
					answer = {"how": "beside", "by": other[1], "said": "in the world, %d cells from %s (the fit's reach is %d)" % [far, other[0], reach]}
					break
		result[n] = answer
	return result

## The diff's types a neighbour's change explains ("beside"): where a space or a room is put, never what it is.
const BESIDE_TYPES: Array[String] = ["moved", "unmoved", "found"]

## The space with the fewest rooms that holds `room`, of `rooms_of` ({id: {room: true}}); "" for a room of the world.
static func smallest_holder(rooms_of: Dictionary, room: String) -> String:
	var best: String = ""
	for space: Variant in rooms_of:
		if (rooms_of[space] as Dictionary).has(room) and (best.is_empty() or (rooms_of[space] as Dictionary).size() < (rooms_of[best] as Dictionary).size()):
			best = str(space)
	return best

## The least distance in cells of MMapper's grid (east and north, whichever is more) between a room of `a` and one of
## `b`, by key; `limit` + 1 where none is within `limit`.
func cells_apart(a: Array, b: Array, limit: int) -> int:
	var best: int = limit + 1
	var cells: Array[Vector2i] = []
	for room: Variant in b:
		if grid_cell(str(room)) != NO_CELL:
			cells.append(grid_cell(str(room)))
	for room: Variant in a:
		var at: Vector2i = grid_cell(str(room))
		if at == NO_CELL:
			continue
		for cell: Vector2i in cells:
			best = mini(best, maxi(absi(cell.x - at.x), absi(cell.y - at.y)))
	return best

## The diff's types that are a room's, not a space's (FoundReview.diff()).
const ROOM_TYPES: Array[String] = ["moved", "unmoved", "found", "sky"]
const NO_CELL: Vector2i = Vector2i(-999999, -999999)

## Where a room (by key) stands on MMapper's grid, east and north; NO_CELL for one the map does not have.
func grid_cell(room: String) -> Vector2i:
	var id: String = OverlayKeys.found_room(room, catalogue, OverlayIO.key_source(found_path))
	if not catalogue.rooms.has(id) or not (catalogue.rooms[id] as Dictionary).has("map_position_enu"):
		return NO_CELL
	var at: Array = catalogue.rooms[id]["map_position_enu"]
	return Vector2i(int(at[0]), int(at[1]))

## The entries with what explains each, grouped by space (a room's entry under the smallest space holding it, or the
## world), the spaces in the order of their ids, the unexplained marked.
func explained_lines(entries: Array[Dictionary], explained: Dictionary, changes: Array[Dictionary], next: Dictionary, before: Dictionary) -> PackedStringArray:
	var spaces: Dictionary = (before.get("spaces", {}) as Dictionary).duplicate()
	spaces.merge(next.get("spaces", {}), true)
	var holder: Dictionary = {}
	for id: Variant in spaces:
		var rooms: Array = (spaces[id] as Dictionary).get("rooms", [])
		for room: Variant in rooms:
			if not holder.has(room) or rooms.size() < ((spaces[holder[room]] as Dictionary).get("rooms", []) as Array).size():
				holder[room] = id
	var groups: Dictionary = {}
	for change: Dictionary in entries:
		var group: String = str(change["id"]) if not str(change["type"]) in ROOM_TYPES else str(holder.get(change["id"], "the world"))
		(groups.get_or_add(group, []) as Array).append(change)
	var ids: Array = groups.keys()
	ids.sort()
	var lines: PackedStringArray = []
	for group: Variant in ids:
		var space: Dictionary = spaces.get(group, {})
		lines.append("%s%s:" % [group, "" if space.is_empty() else " (%s, %s, %d rooms)" % [space.get("name", "no name"), space.get("rule", ""),
			(space.get("rooms", []) as Array).size()]])
		var grouped: Array[Dictionary] = []
		grouped.assign(groups[group])
		for line: String in FoundReview.review_lines(grouped):
			if not line.begins_with(" "):
				continue
			var n: int = int(line.strip_edges().get_slice(" ", 0))
			var answer: Dictionary = explained[n]
			lines.append(line.left(REVIEW_WIDTH) + ("..." if line.length() > REVIEW_WIDTH else ""))
			if str(answer["how"]).is_empty():
				lines.append("        UNEXPLAINED: no change to a shipped layer names it, a space over or under it, or (for a placement) one beside it")
			else:
				var by: Dictionary = changes[int(answer["by"])]
				lines.append("        %s: %s; %s %s %s %s%s%s" % [answer["how"], answer["said"], by["layer"], by["section"], by["key"], by["how"],
					"" if (by["fields"] as Array).is_empty() else " (%s)" % ", ".join(PackedStringArray(by["fields"])),
					"" if str(by["said"]).is_empty() else ": \"%s\"" % by["said"]])
	return lines

## How much of an entry's review line a refresh prints.
const REVIEW_WIDTH: int = 260

## What `bake-input` changed in the bake's section, by part: how many keys differ.
static func bake_changes(was: Dictionary, now: Variant) -> String:
	var after: Dictionary = now if now is Dictionary else {}
	if OverlayIO.same(was, after):
		return "as it was"
	var parts: PackedStringArray = []
	for part: Variant in after:
		var a: Variant = was.get(part)
		var b: Variant = after[part]
		if OverlayIO.same(a, b):
			continue
		if a is Dictionary and b is Dictionary:
			var differing: int = 0
			var seen: Dictionary = {}
			seen.merge(a)
			seen.merge(b)
			for item: Variant in seen:
				if not OverlayIO.same((a as Dictionary).get(item), (b as Dictionary).get(item)):
					differing += 1
			parts.append("%s %d" % [part, differing])
		else:
			parts.append("%s %s -> %s" % [part, a, b])
	return "changed (%s): the next world bake reads it" % ", ".join(parts)
