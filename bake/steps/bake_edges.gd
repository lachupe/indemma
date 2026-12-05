extends SceneTree

# The edge bake (borders design §1 and §7, slice P1.1): EdgeWays run once, headless, on the map laid out as the game lays it
# (BakeLoad), every side of every room one EdgeWay with its `kind` (EdgeWay), written to data/world/edges.json.gz; the client's
# EdgeWays reads the file (use_baked()) in place of computing. Needs the map and the overlays alone: no land bytes are written, so it
# runs before and apart from the land bake. The checker (EdgeTable.problems(), T10) stops it on a failure.
#
#   ./run.sh --headless --script bake/steps/bake_edges.gd -- --map=MAP.xml [--out=data/world/edges.json.gz] [--report=FILE]
#
# Rooms mode (FEAT.207 step 3, tools/door_rebake.sh): `-- --map=MAP.xml --rooms=ID,ID --out=PATCH.json [--overlay=FILE] [--base=EDGES.gz] [--whole]` builds the door
# and edge records of the faces that touch those rooms only, with the same EdgeWays/EdgeTable code, and writes the patch
# (EdgeTable.patch()) the client lays over the kept edges file; `--overlay` is the user's overlay laid over the shipped layers
# (the hand edit), `--base` the kept edges file the patch is stamped with (data/world/edges.json.gz by default). `--whole` (tools/preview_bake.sh
# --rooms, FEAT.222) also writes the file's whole-map tables (kit_table, frames, world) into the patch, so tools/edges_merge.py can lay
# the patch into a complete edges file and see whether a room moved (then only the full edge bake is right).
#
# Prints the report (edges by kind and by rule, the through-ways, T0 as a report: closed sides that read open today).
# Exit 0 written, 1 the map would not load, a problem was found, or the file could not be written, 2 usage.

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var map_path: String = BakeLoad.map_argument()
	if map_path.is_empty():
		quit(2)
		return
	var out: String = BakeLoad.argument("out")
	var rooms_given: String = BakeLoad.argument("rooms")
	if out.is_empty():
		if not rooms_given.is_empty():
			push_error("bake_edges: --rooms needs --out=PATCH.json")
			quit(2)
			return
		out = ProjectSettings.globalize_path(EdgeWays.PATH)
	var laid: LayoutPipeline.LayoutResult = BakeLoad.load(map_path, true, false, BakeLoad.argument("overlay"))
	if not laid.error.is_empty():
		push_error(laid.error)
		quit(1)
		return
	var started: int = Time.get_ticks_msec()
	var owner := EdgeWays.new(laid.catalogue, laid.overlay, laid.catalogue.layout)
	laid.catalogue.layout.edge_ways = owner
	if not rooms_given.is_empty():
		write_patch(owner, laid.catalogue, rooms_given, out, started)
		return
	Prof.begin("bake.edge_table")   # Tracy zones when profiling (src/shared/core/prof.gd)
	var table: Dictionary = EdgeTable.build(owner, laid.catalogue)
	Prof.end("bake.edge_table")
	Prof.begin("bake.edge_facts")
	# Each face's kit facts on a closed side (KitFace, FEAT.67 P2.2 S3.3): what bake/side_kits.py lays kit modules from.
	for record: Dictionary in table["edges"]:
		KitFace.annotate(laid.catalogue, laid.overlay, record)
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
	table["sides"] = {"schema": WaySides.SCHEMA, "rows": WaySides.rows(laid.catalogue.layout, table["edges"], {}, laid.catalogue)}
	Prof.end("bake.edge_facts")
	var edges: Array[EdgeWay] = owner.sides()
	var problems: PackedStringArray = EdgeTable.problems(edges, laid.catalogue.rooms.keys(), laid.catalogue)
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
	var text: String = EdgeTable.report(edges, table.get("unplaced", []))
	var report: String = BakeLoad.argument("report")
	if not report.is_empty():
		var file := FileAccess.open(report, FileAccess.WRITE)
		if file != null:
			file.store_string(text + "\n")
			file.close()
	print(text)
	print("bake_edges: %d edges, %d doors -> %s (%.1f s)" % [edges.size(), (table["doors"] as Dictionary).size(), out,
		(Time.get_ticks_msec() - started) / 1000.0])
	quit(0)

## Rooms mode: the patch of the faces touching `rooms_given` (comma separated ids) written to `out`.
func write_patch(owner: EdgeWays, catalogue: MapCatalogue, rooms_given: String, out: String, started: int) -> void:
	var rooms: Array = []
	for id: String in rooms_given.split(",", false):
		rooms.append(id.strip_edges())
	var base_file: String = BakeLoad.argument("base")
	if base_file.is_empty():
		base_file = ProjectSettings.globalize_path(EdgeWays.PATH)
	var patch: Dictionary = EdgeTable.patch(owner, catalogue, rooms, EdgeTable.base_of(base_file))
	# The same per-edge marks the full bake adds (KitFace), so a patched record equals the full bake's.
	for key: Variant in patch["edges"]:
		KitFace.annotate(catalogue, owner.overlay_of(), patch["edges"][key])
	var unmeasured: PackedStringArray = KitFace.doorway_problems((patch["edges"] as Dictionary).values())
	if not unmeasured.is_empty():       # FIX.922 F3: as the full bake, a doorway piece with no measured opening stops the patch
		for line: String in unmeasured:
			push_error("bake_edges: " + line)
		quit(1)
		return
	if OS.get_cmdline_user_args().has("--whole"):
		patch["kit_table"] = KitFace.table()
		patch["frames"] = FrameGeometry.of(catalogue, owner.overlay_of())
		WaterRooms.mark_pools(catalogue, owner.overlay_of(), patch["frames"])
		mark_fronts(catalogue.layout, patch["frames"])
		patch["world"] = FrameGeometry.world_moved(catalogue)
		patch["models"] = EdgeTable.building_models(catalogue, owner.overlay_of())
		patch["models_inside"] = EdgeTable.inside_models(catalogue, owner.overlay_of(), patch["models"])
	DirAccess.make_dir_recursive_absolute(out.get_base_dir())
	if AtomicFile.write_text(out, JSON.stringify(patch, "", true)) != OK:
		push_error("bake_edges: cannot write %s" % out)
		quit(1)
		return
	print("bake_edges: patch for %d rooms: %d faces, %d doors, %d edges -> %s (%.1f s)" % [(patch["rooms"] as Array).size(),
		(patch["faces"] as Array).size(), (patch["doors"] as Dictionary).size(), (patch["edges"] as Dictionary).size(), out,
		(Time.get_ticks_msec() - started) / 1000.0])
	quit(0)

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
		var leads: bool = str(way.get("to", "")) in ExitRule.of_room(layout.rooms, room, direction)
		(frames[str(space)] as Dictionary)["front"] = {"room": room, "dir": direction, "in": leads}
