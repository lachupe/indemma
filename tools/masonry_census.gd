extends SceneTree

# FIX.816 step 2: MasonryRule's drawer for every room of the map (the found tool's masonries(), what a found run writes to found.json
# `facts.masonry`), written as JSON without a found run: what bake/tools/masonry_census.py compares with the cave shell's own owner rule.
#
#   tools/godot_slot.sh ./run.sh --headless --no-header --script tools/masonry_census.gd -- --map=$(tools/store_paths.py map) --out=FILE

const FoundTool = preload("res://tools/found_gd/steps/found_tool.gd")

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

func _initialize() -> void:
	var tool := FoundTool.new()
	tool.echo = false
	tool.debug_ids.assign(HeadlessWorld.list("ids"))
	if HeadlessWorld.flag("all-layers"):
		tool.layer_paths.assign(MapOverlay.DEFAULTS)
	var out: String = HeadlessWorld.argument("out")
	var error: String = tool.load_map(HeadlessWorld.argument("map"))
	if not error.is_empty() or out.is_empty():
		printerr(error if not error.is_empty() else "masonry_census needs --out=FILE")
		quit(2)
		return
	var file := FileAccess.open(out, FileAccess.WRITE)
	file.store_string(JSON.stringify(tool.masonries(), "\t", true) + "\n")
	file.close()
	quit(0)
