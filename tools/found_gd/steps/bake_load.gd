class_name BakeLoad
extends RefCounted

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
	return preload("res://bake/steps/bake_step.gd").argument(name)

static func load(map_path: String, story: bool, edited_overlay: String = "", rules: bool = false, layers: Array[String] = [], edges: Dictionary = {}, found_land: Dictionary = {}) -> LayoutPipeline.LayoutResult:
	WayRules.use_rules(rules or not WayRecords.present(BakeFolder.folder()))
	var options := LayoutPipeline.Options.new()
	options.check_edits = false
	options.apply_story = story
	options.edge_table = edges
	options.found_land = found_land
	var stack: Array[String] = layers.duplicate() if not layers.is_empty() else OverlayMerge.stack(edited_overlay) if not edited_overlay.is_empty() else MapOverlay.shipped()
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
