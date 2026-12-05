extends SceneTree

# The edge step's producer (borders design §1 and §7, slice P1.1; FEAT.516, ADR 0257): EdgeWays run once, headless, on the whole map
# laid out as the game lays it (BakeLoad), every side of every room one EdgeWay with its `kind` (EdgeWay), the table written to the
# scratch file `--emit` names. bake/transform_edges.py (tools/edges_bake.sh) starts it, puts the table into the piece store as pieces and
# exports data/world/edges.json.gz from them; the client's EdgeWays reads that file (use_baked()). It reads no piece and no store, writes
# no file but the emit and the report, and has no default output (D3). Needs the map and the overlays alone: no land bytes (refused
# otherwise; tests/test_edges_no_land.py traces the files it opens). The checker
# (EdgeTable.problems(), T10) stops it on a failure: nothing is emitted.
#
#   ./run.sh --headless --script bake/steps/bake_edges.gd -- --map=MAP.xml --emit=FILE [--report=FILE] [--people=FILE] [--overlay=FILE]
#        [--facts=FILE] [--census=FILE] [--bake-input=FILE]
#
# --facts, --census, --bake-input (one Godot run per layout, bake reshaping round 2 D): the bake facts of the same layout (write_facts()),
# the release's settle input, rect census and bake list, written before the table is made. bake/transform_edges.py passes them to its first
# producer run only (a run that would skip the producer runs it on no room for them).
#
# --only=FILE (FEAT.517, a per-change run; bake/transform_edges.py names it): {"rooms": [map ids]}: the records of those rooms' faces only
# (EdgeWays.sides_of(): as the whole map decides them), their doors, kit facts and side rows; the whole-map sections (frames with pools and
# fronts, world, models, kit_table, unplaced) as always. The emit has the table's sections; its `edges` are those records, `counts` theirs.
# --view=FILE: the producer's view of the map for the step (written in both modes): {"rooms": the catalogue's ids in its order, "sorted":
# the ids in id order, "ranks": {edge key: EdgeWays.rank_of()}, "views": {id: the hash of what the room's records read of the layout
# (view_of())}, "done": with --only, the rooms whose every record and door the emit holds (EdgeWays.sides_rooms)}: the step orders the
# pieces by the ranks and wakes the rooms whose view moved.
# --overlay: a hand overlay laid over the shipped layers. Prints the report (edges by kind and by rule, the through-ways, T0 as a report: closed sides that read open
# today) and the parts' times. Exit 0 written, 1 the map would not load, a problem was found, or the file could not be written, 2 usage.

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var map_path: String = BakeLoad.map_argument()
	if map_path.is_empty():
		quit(2)
		return
	var begun: int = Time.get_ticks_msec()
	var out: String = BakeLoad.argument("emit")        # the scratch file bake/transform_edges.py names (D3: no default path)
	if out.is_empty():
		push_error("bake_edges: --emit=FILE is required (bake/transform_edges.py, tools/edges_bake.sh)")
		quit(2)
		return
	# No land (FEAT.517; the user, 2026-12-05: "Lets try to break it and make the map reproducible"): the table is the map's and the
	# overlays' alone, never the last bake's land, story, way records or found answers. bake/transform_edges.py runs it with the bake
	# folder pointed at an empty one and the story off; anything else is refused.
	if BakeFolder.story_on() or FileAccess.file_exists(BakeFolder.named(BakeFolder.WORLD)) or BakeFolder.trial().is_empty():
		push_error("bake_edges: reads no land: run it with MUME_WORLD_FINE=<an empty folder> INDEMMA_HEIGHTS=off (bake/transform_edges.py)")
		quit(2)
		return
	LandAsk.asking({})      # every land question answered "no land" and noted against its record (land_if())
	var laid: LayoutPipeline.LayoutResult = BakeLoad.load(map_path, false, false, BakeLoad.argument("overlay"))
	if not laid.error.is_empty():
		push_error(laid.error)
		quit(1)
		return
	# The bake facts of this same layout (one Godot run per layout, bake reshaping round 2 D): what `tools/found.gd bake-input` wrote from
	# a start of its own, before the edge table touches the layout.
	if not write_facts(laid, map_path):
		quit(1)
		return
	var started: int = Time.get_ticks_msec()
	var times: Dictionary = {"load": (started - begun) / 1000.0}
	var owner := EdgeWays.new(laid.catalogue, laid.overlay, laid.catalogue.layout)
	laid.catalogue.layout.edge_ways = owner
	var only: Array = []
	var only_file: String = BakeLoad.argument("only")
	if not only_file.is_empty():
		var asked: Variant = JSON.parse_string(FileAccess.get_file_as_string(only_file))
		if not asked is Dictionary or not (asked as Dictionary).get("rooms") is Array:
			push_error("bake_edges: --only=%s holds no {\"rooms\": [...]}" % only_file)
			quit(2)
			return
		only = (asked as Dictionary)["rooms"]
	Prof.begin("bake.edge_table")   # Tracy zones when profiling (src/shared/core/prof.gd)
	var made: Array[EdgeWay] = owner.sides_of(only) if not only_file.is_empty() else owner.sides()
	var table: Dictionary = EdgeTable.build_of(owner, laid.catalogue, made, owner.sides_rooms if not only_file.is_empty() else laid.catalogue.rooms.keys())
	Prof.end("bake.edge_table")
	times["table"] = (Time.get_ticks_msec() - started) / 1000.0
	var facts_from: int = Time.get_ticks_msec()
	Prof.begin("bake.edge_facts")
	# Each face's kit facts on a closed side (KitFace, FEAT.67 P2.2 S3.3): what bake/side_kits.py lays kit modules from.
	for record: Dictionary in table["edges"]:
		LandAsk.begin()
		KitFace.annotate(laid.catalogue, laid.overlay, record)
		owner.note_questions(str(record["key"]), LandAsk.end())
	table["kit_table"] = KitFace.table()
	# Each local frame's rooms in the frame's own coordinates (FrameGeometry, FEAT.67 P2.2 S3.4 B): what bake/side_frames.py lays their sides from.
	table["frames"] = FrameGeometry.of(laid.catalogue, laid.overlay)
	# ... and its lone pools, which the floor draws: no body of the frame's land (MAPEDIT.799).
	WaterRooms.mark_pools(laid.catalogue, laid.overlay, table["frames"])
	mark_fronts(laid.catalogue.layout, table["frames"])
	# The world's rooms drawn off their MMapper cell (FIX.411): where the land's side passes lay their sides.
	table["world"] = FrameGeometry.world_moved(laid.catalogue)
	# The rooms drawn as a building model (a hut, a hand's house): the model is their walls, the side bake lays none (side_small.model_rooms()).
	table["models"] = EdgeTable.building_models(laid.catalogue, laid.overlay)
	table["models_inside"] = EdgeTable.inside_models(laid.catalogue, laid.overlay, table["models"])   # ... and those whose model is their inside (ADR 0093)
	# Every way through a side, decided once (WaySides, FIX.794 / FIX.793 S3): the windows the side plans of both stages keep open, read from
	# here; bake/steps/bake_ways.gd carries the same rows into ways.json.gz for the game.
	var rows: Dictionary = {}
	for record: Dictionary in table["edges"]:
		LandAsk.begin()
		var row: Dictionary = WaySides.row(laid.catalogue.layout, record, laid.catalogue)
		owner.note_questions(str(record["key"]), LandAsk.end())
		if not row.is_empty():
			rows[str(record["key"])] = row
	table["sides"] = {"schema": WaySides.SCHEMA, "rows": rows}
	# Each record that asked the land, made again under every answer the land could give (land_if()): the bake's own land picks one
	# (bake/transform_edge_land.py, between its two land stages).
	var land_from: int = Time.get_ticks_msec()
	var asked: Dictionary = land_if(owner, laid, made, table)
	if asked.has("error"):
		push_error("bake_edges: %s" % asked["error"])
		quit(1)
		return
	table["land_if"] = asked
	times["land_if"] = (Time.get_ticks_msec() - land_from) / 1000.0
	Prof.end("bake.edge_facts")
	times["facts"] = (Time.get_ticks_msec() - facts_from) / 1000.0
	var checks_from: int = Time.get_ticks_msec()
	var edges: Array[EdgeWay] = made
	# A per-change run holds every record of the rooms it decided (EdgeWays.sides_rooms): the checks hold for those rooms; the joined table's
	# faces are the step's check (bake/transform_edges.py faces_checked()).
	var problems := PackedStringArray()
	if only_file.is_empty() or not owner.sides_rooms.is_empty():
		problems = EdgeTable.problems(edges, laid.catalogue.rooms.keys() if only_file.is_empty() else owner.sides_rooms, laid.catalogue)
	problems.append_array(owner.clashes)      # FIX.833: a face decided twice (EdgeWays.record())
	problems.append_array(KitFace.doorway_problems(table["edges"]))      # FIX.922 F3: a doorway piece with no measured opening
	if not problems.is_empty():
		for line: String in problems.slice(0, 40):
			push_error("bake_edges: " + line)
		push_error("bake_edges: %d problems, nothing written" % problems.size())
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out.get_base_dir())
	var written := FileAccess.open(out, FileAccess.WRITE)
	if written == null:
		push_error("bake_edges: cannot write %s" % out)
		quit(1)
		return
	written.store_buffer(EdgeTable.encode(table))
	written.close()
	var view_file: String = BakeLoad.argument("view")
	if not view_file.is_empty() and not write_view(view_file, owner, laid.catalogue, made, owner.sides_rooms if not only_file.is_empty() else []):
		quit(1)
		return
	var text: String = EdgeTable.report(edges, table.get("unplaced", []))
	var report: String = BakeLoad.argument("report")
	if not report.is_empty():
		var file := FileAccess.open(report, FileAccess.WRITE)
		if file != null:
			file.store_string(text + "\n")
			file.close()
	print(text)
	times["checks"] = (Time.get_ticks_msec() - checks_from) / 1000.0
	# The clock of the step's parts (SLICE2-PLAN section 9 (3)): load and layout, the table (sides(), record_of), the facts (KitFace,
	# FrameGeometry, WaySides), the checks and the write.
	print("bake_edges: %d edges, %d doors, %d asking the land -> %s (%.1f s; load %.1f, table %.1f, facts %.1f (land_if %.1f), checks %.1f)" % [
		edges.size(), (table["doors"] as Dictionary).size(), (table["land_if"] as Dictionary).size(), out, (Time.get_ticks_msec() - started) / 1000.0,
		times["load"], times["table"], times["facts"], times["land_if"], times["checks"]])
	quit(0)

## The bake facts (BakeFacts, BakeAnswer) of the layout the edge step laid out (story off, no land: the bake's inputs hold the layers'
## storeys, never the last bake's choice, and no bake's land): `--facts=FILE` the settle input, `--census=FILE` the rect census,
## `--bake-input=FILE` the bake's list of spaces (found.json's `bake` section as a file). bake/recipe.py inputs() names them in the edge
## step; the found tool's `bake-input` verb, its own start, writes the same files for found.json. False, said, where one cannot be written.
static func write_facts(laid: LayoutPipeline.LayoutResult, map_path: String) -> bool:
	var facts: String = BakeLoad.argument("facts")
	if not facts.is_empty():
		var settled: Dictionary = BakeFacts.settle(laid.layout, laid.catalogue, laid.overlay, map_path)
		if not BakeFacts.write(settled, facts):
			return false
		print("bake_edges: settle input: %s -> %s" % [BakeFacts.summary(settled), facts])
	var census: String = BakeLoad.argument("census")
	if not census.is_empty() and not BakeFacts.write(BakeFacts.census(laid.layout, laid.catalogue, map_path), census):
		return false
	var listed: String = BakeLoad.argument("bake-input")
	if not listed.is_empty() and AtomicFile.write_text(listed, JSON.stringify(BakeAnswer.of(laid, map_path), "\t")) != OK:
		push_error("bake_edges: cannot write " + listed)
		return false
	return true

## Each space's main way (MapLayout.front_way()) onto its frame's row as `front` {"room", "dir", "in"}: `in` false where the way does
## not lead from its room into the space (a space with no way in, its front across its way out, SpaceEntries.resolve_entry(); or none at
## all): bake/mouth_choice.py drawn_table() gives such a front the word `none` (the user, MAPEDIT.83: "Remove the instance 'entrance',
## its a one way out. This may be a general rule btw"), so every front the game draws has its word (fact wayin.drawn).
static func mark_fronts(layout: MapLayout, frames: Dictionary) -> void:
	for space: StringName in layout.frames.spaces:
		var way: Dictionary = layout.front_way(space)
		var room: String = str(way.get("room", ""))
		if room.is_empty() or not frames.has(str(space)) or not layout.rooms.has(room):
			continue
		var direction: String = str(way.get("dir", ""))
		var leads: bool = str(way.get("to", "")) in layout.targets(room, direction)
		(frames[str(space)] as Dictionary)["front"] = {"room": room, "dir": direction, "in": leads}

## The view file (--view): the catalogue's order and the id order of the rooms, each record's rank (EdgeWays.rank_of()), each room's view.
static func write_view(path: String, owner: EdgeWays, catalogue: MapCatalogue, made: Array[EdgeWay], done: Array) -> bool:
	var rooms: Array = []
	var order: Dictionary = {}
	for id: Variant in catalogue.rooms:
		order[str(id)] = rooms.size()
		rooms.append(str(id))
	var by_id: Array = rooms.duplicate()
	by_id.sort_custom(func(x: Variant, y: Variant) -> bool: return str(x).naturalnocasecmp_to(str(y)) < 0)
	var ranks: Dictionary = {}
	for edge: EdgeWay in made:
		var rank: Array = owner.rank_of(edge, order)
		if rank.is_empty():
			push_error("bake_edges: no rank for %s (neither a way's record nor a closed one)" % edge.key)
			return false
		ranks[edge.key] = rank
	var views: Dictionary = {}
	for id: String in rooms:
		views[id] = view_of(catalogue.layout, id)
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("bake_edges: cannot write %s" % path)
		return false
	file.store_string(JSON.stringify({"rooms": rooms, "sorted": by_id, "ranks": ranks, "views": views, "done": done}, "", true))
	file.close()
	return true

## What a room's records read of the layout beyond its own room and exits (FEAT.517 C), as a hash: its rectangle, storey, frame, group and
## scale and the rooms drawn beside each side (the layout is the map's and the overlays', laid as a whole: a move reaches past the room).
## The step wakes a room whose view moved, whatever moved it.
static func view_of(layout: MapLayout, id: String) -> String:
	var beside: Array = []
	for side: int in range(EdgeWays.SIDE_DIRS.size()):
		beside.append(layout.beside(id, side))
	return var_to_str([layout.rect_of(id), layout.storey_of(id), layout.frame_of(id), layout.group_of(id), layout.scale_of(id), beside]).md5_text()

## The answers a land question may have (LandAsk): a bank "", "cut" or "bar"; land and sea false or true. The first is "no land".
static func answers_of(question: String) -> Array:
	return ["", "cut", "bar"] if question.begins_with(LandAsk.BANK + "|") else [false, true]

## {record key: {"questions": [..], "if": [{"answers": {question: answer}, "record": .., "row": ..}]}} for every record of `made` that asked
## the land while it was made, its looks laid, annotated or its side row made (EdgeWays.land_questions): the record and its side row made
## again (EdgeWays.remake()) under each combination of answers but "no land", listed where it differs from the table's. Every record is
## first made again under "no land" and must equal the table's (else {"error"}: remake() is not the way it was made); a combination that
## asks a question the record did not ask under "no land" is an error too (the list would be short).
static func land_if(owner: EdgeWays, laid: LayoutPipeline.LayoutResult, made: Array[EdgeWay], table: Dictionary) -> Dictionary:
	var records: Dictionary = {}
	for record: Dictionary in table["edges"]:
		records[str(record["key"])] = record
	var rows: Dictionary = table["sides"]["rows"]
	var out: Dictionary = {}
	for edge: EdgeWay in made:
		var questions: Array = owner.land_questions.get(edge.key, [])
		if questions.is_empty():
			continue
		var combos: Array = [{}]
		for question: String in questions:
			var grown: Array = []
			for combo: Dictionary in combos:
				for answer: Variant in answers_of(question):
					grown.append(combo.merged({question: answer}))
			combos = grown
		var alternatives: Array = []
		for combo: Dictionary in combos:
			var hypothesis: Dictionary = {}
			for question: String in combo:
				if combo[question] != answers_of(question)[0]:
					hypothesis[question] = combo[question]
			var again: Array = made_under(owner, laid, edge, hypothesis)
			if again.is_empty():
				return {"error": "%s could not be made again" % edge.key}
			var more: Array = (again[2] as Array).filter(func(q: Variant) -> bool: return not q in questions)
			if not more.is_empty():
				return {"error": "%s asked %s under %s, not under no land" % [edge.key, str(more), str(hypothesis)]}
			if hypothesis.is_empty():
				if again[0] != records[edge.key] or again[1] != rows.get(edge.key, {}):
					return {"error": "%s made again under no land differs from the table's (EdgeWays.remake())" % edge.key}
				continue
			if again[0] != records[edge.key] or again[1] != rows.get(edge.key, {}):
				alternatives.append({"answers": hypothesis, "record": again[0], "row": again[1]})
		if not alternatives.is_empty():
			out[edge.key] = {"questions": questions, "if": alternatives}
	LandAsk.asking({})
	return out

## [record, side row, the questions asked] of `edge` made again under `hypothesis` as the table makes it (record_of(), KitFace.annotate(),
## WaySides.row()); [] where it cannot be.
static func made_under(owner: EdgeWays, laid: LayoutPipeline.LayoutResult, edge: EdgeWay, hypothesis: Dictionary) -> Array:
	LandAsk.asking(hypothesis)
	LandAsk.begin()
	var again: EdgeWay = owner.remake(edge)
	var record: Dictionary = {}
	var row: Dictionary = {}
	if again != null:
		record = EdgeTable.record_of(owner, again)
		KitFace.annotate(laid.catalogue, laid.overlay, record)
		row = WaySides.row(laid.catalogue.layout, record, laid.catalogue)
	var asked: Array = LandAsk.end()
	LandAsk.asking({})
	return [] if again == null else [record, row, asked]
