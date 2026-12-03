extends SceneTree

# FIX.816 step 2: MasonryRule's drawer for every room of the map (the found tool's masonries(), what a found run writes to found.json
# `facts.masonry`), written as JSON without a found run: what tools/masonry_census.py compares with the cave shell's own owner rule.
#
#   tools/godot_slot.sh ./run.sh --headless --no-header --script tools/masonry_census.gd -- --map=$(tools/store_paths.py map) --out=FILE

const FoundTool = preload("res://bake/steps/found_tool.gd")

func _initialize() -> void:
	var options: Dictionary = {"--all-layers": ""} if "--all-layers" in OS.get_cmdline_user_args() else {}
	for argument: String in OS.get_cmdline_user_args():
		var at: int = argument.find("=")
		if at > 0:
			options[argument.substr(0, at)] = argument.substr(at + 1)
	var tool := FoundTool.new()
	tool.echo = false
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--ids="):
			tool.debug_ids.assign(argument.substr(6).split(","))
	if options.has("--all-layers"):
		tool.layer_paths.assign(MapOverlay.DEFAULTS)
	var error: String = tool.load_map(str(options.get("--map", "")))
	if not error.is_empty() or not options.has("--out"):
		printerr(error if not error.is_empty() else "masonry_census needs --out=FILE")
		quit(2)
		return
	var file := FileAccess.open(str(options["--out"]), FileAccess.WRITE)
	file.store_string(JSON.stringify(tool.masonries(), "\t", true) + "\n")
	file.close()
	quit(0)
