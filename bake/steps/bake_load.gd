class_name BakeLoad
extends RefCounted

# The one load of the map for a Godot step of the bake (BAKE.19): tools/arrow_census.gd,
# bake/steps/ledge_input.gd and tools/terrain_facts.gd lay the map out here, the way the game loads it but with the bake's
# choices as parameters, not environment: the shipped layers alone (MapOverlay.DEFAULTS, the user's overlay never, no layer
# edited), the bake's story (heights.json's storeys) on or off, the ledges planned on the land or read from the bake.
# The land is BakeFolder's (data/world, or the trial bake MUME_WORLD_FINE names). A bake step preloads nothing under
# res://tests/ (tests/architecture_smoke.gd holds the scripts release.sh, baseline.sh and found_refresh.sh run to it).

## The map the command line names (`-- --map=PATH`), "" with an error pushed where none is named or it is not there. No
## default: exports differ between machines and MMapper versions, so a built-in one would bake the wrong world.
static func map_argument() -> String:
	var selected: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="):
			selected = argument.trim_prefix("--map=")
	if selected.is_empty():
		push_error("No map supplied. Add -- --map=<a map seed folder, data/map> to the command.")
		return ""
	if not MapSeed.is_seed(selected):
		push_error("Map not found: " + selected)
		return ""
	return selected

## The value of `--NAME=` among the command line's user arguments, "" where it is not given.
static func argument(name: String) -> String:
	var prefix: String = "--%s=" % name
	var value: String = ""
	for given: String in OS.get_cmdline_user_args():
		if given.begins_with(prefix):
			value = given.trim_prefix(prefix)
	return value

## The map at `map_path` laid out over the shipped layers and committed (main thread). `story`: the bake's storeys
## (heights.json) put right after the positions, as the game does; off for the bake's own inputs, which must hold the
## layers' storeys and not the last bake's choice (circular otherwise). `plan_ledges`: the ledges' courses planned on the
## land (the bake's planner) rather than read from the bake's shipped ones. The result's `error` says why where it failed;
## the caller keeps the result while it reads the layout (it holds the WorldSurface the land's sampler reads). `edited_overlay`: a
## user's overlay file laid over the shipped layers (the door re-bake of a hand edit, FEAT.207 step 3); never the full bake's.
## The ways up and down stand where the bake folder's records say (WayRecords, as the game reads them); `rules` (bake_ways.gd, which
## writes those records), or a folder with none yet, lays the map out with the rules themselves (WayRules.use_rules()).
static func load(map_path: String, story: bool, plan_ledges: bool, edited_overlay: String = "", rules: bool = false, layers: Array[String] = [], edges: Dictionary = {}) -> LayoutPipeline.LayoutResult:
	WayRules.use_rules(rules or not WayRecords.present(BakeFolder.folder()))
	var options := LayoutPipeline.Options.new()
	options.check_edits = false
	options.apply_story = story
	options.plan_ledges = plan_ledges
	options.edge_table = edges
	var stack: Array[String] = layers.duplicate() if not layers.is_empty() else OverlayMerge.stack(edited_overlay) if not edited_overlay.is_empty() else MapOverlay.DEFAULTS.duplicate()
	var laid: LayoutPipeline.LayoutResult = LayoutPipeline.load(map_path, stack, options)
	if laid.error.is_empty():
		LayoutPipeline.commit(laid)
	return laid

static func edge_table() -> Dictionary:
	var path: String = argument("edges")
	if path.is_empty():
		path = BakeFolder.baking(BakeFolder.EDGES)
	if not FileAccess.file_exists(path):
		push_error("no edge table at %s (--edges=)" % path)
		return {}
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
	var table: Variant = JSON.parse_string(bytes.decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP).get_string_from_utf8() if path.ends_with(".gz") \
			else bytes.get_string_from_utf8())
	if not table is Dictionary or not (table as Dictionary).get("sides") is Dictionary or not (table as Dictionary).get(EdgeDoors.SECTION) is Dictionary:
		push_error("%s has no sides or doors section (bake the edges again)" % path)
		return {}
	return table
