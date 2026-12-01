extends SceneTree

# The found tool from the shell, headless (docs/current/map-knowledge.md, "The found layer", TODO R.4): runs the space rules and the facts once
# and keeps what they found in data/overlays/found.json after a review. The logic is bake/steps/found_tool.gd, which a
# test loads; this is only its door. Run it under tools/godot_slot.sh.
#
#   ./run.sh --headless --no-header --script tools/found.gd -- --map=$(tools/store_paths.py map) run
#   ./run.sh --headless --no-header --script tools/found.gd -- review [--type=added] [--rule=S-8] [--flag=maze] [--json]
#   ./run.sh --headless --no-header --script tools/found.gd -- accept 3 7 12 | --all | --unflagged
#   ./run.sh --headless --no-header --script tools/found.gd -- reject 14 --why="keeps the hand's 7 rooms"
#   ./run.sh --headless --no-header --script tools/found.gd -- --map=$(tools/store_paths.py map) status
#   ./run.sh --headless --no-header --script tools/found.gd -- --map=$(tools/store_paths.py map) bake-input [--out=FILE]
#   MUME_WORLD_FINE=DIR ./run.sh --headless --no-header --script tools/found.gd -- --map=$(tools/store_paths.py map) land
#
# `run` writes .found/found.next.json and .found/found.diff.json (gitignored) and says when it starts and ends; only
# accept and reject write data/overlays/found.json (and a rejected new space data/overlays/layout_hand.json). The load does
# not read found.json before R.4's landing 4.
#
# The placement answers (each space's fit, the way spots a space entered up or down is seated by) are the `land` verb's, not
# a run's: they are searched ON THE BAKED LAND of the bake folder (FIX.217: a way's spot may depend on a cliff's rock), which the
# world bake writes from this file's spaces, and written as found_land.json into that folder (a bake output of the world pack,
# BAKE.16 step 1); the game reads the answers and searches nothing. bake/release.sh runs `land` once after the bake.
# found.json holds only what does not depend on the land, so it needs no refresh after a bake. A hand's anchor, footprint or exit
# `place` is an input of the search and wins over it; nothing is written before accept. Exit codes: 0 done; 1 refused or failed
# (status: not fresh); 2 a usage or load error.

const FoundTool = preload("res://bake/steps/found_tool.gd")

func _initialize() -> void:
	var tool := FoundTool.new()
	var answer: Dictionary = tool.main(OS.get_cmdline_user_args())
	if not str(answer.get("out", "")).is_empty():
		printraw(str(answer["out"]))
	if not str(answer.get("err", "")).is_empty():
		printerr(str(answer["err"]))
	quit(int(answer.get("code", FoundTool.USAGE)))
