extends SceneTree

# The geometry of a map from the shell, headless (docs/current/editor-and-map-edits.md, "From the shell: tools/geo.gd"): query a room, a space or
# a box of cells as JSON, plan a script of the editor's commands and apply it to the overlay with a journal,
# verify the map with the map report, and undo the last apply. It loads the map and the overlay stack as the
# game does, so it refuses what the game refuses; the game watches the overlay file and takes an apply up.
# The logic is tools/geo_tool.gd, which a test loads; this is only its door.
#
#   ./run.sh --headless --no-header --script tools/geo.gd -- --map=$(tools/store_paths.py map) --json query room mume:2137388
#   ./run.sh --headless --no-header --script tools/geo.gd -- --map=$(tools/store_paths.py map) query box 158 -78 165 -74
#   ./run.sh --headless --no-header --script tools/geo.gd -- --map=$(tools/store_paths.py map) plan hobbiton.geo
#   ./run.sh --headless --no-header --script tools/geo.gd -- --map=$(tools/store_paths.py map) apply hobbiton.geo
#   ./run.sh --headless --no-header --script tools/geo.gd -- --map=$(tools/store_paths.py map) --json verify --area=Shire
#   ./run.sh --headless --no-header --script tools/geo.gd -- undo
#   ./run.sh --headless --no-header --script tools/geo.gd -- --map=$(tools/store_paths.py map) --shipped normalise village:hobbiton --dry-run
#   ./run.sh --headless --no-header --script tools/geo.gd -- --map=$(tools/store_paths.py map) --shipped relax --space=village:hobbiton --dry-run
#   ./run.sh --headless --no-header --script tools/geo.gd -- --map=$(tools/store_paths.py map) --json query area Shire
#   ./run.sh --headless --no-header --script tools/geo.gd -- --map=$(tools/store_paths.py map) rekey --dry-run data/overlays/spaces.json
#   ./run.sh --headless --no-header --script tools/geo.gd -- --map=$(tools/store_paths.py map) render --view=hobbiton-bridge --out=/tmp/h.png
#
# --overlay=PATH, repeatable: the files laid over the shipped layers, the last the one written; with none, the
# overlay the explorer last opened (its user settings, Settings), else data/world_overlay.json. --shipped writes
# data/overlays/layout_hand.json instead. --json prints JSON on stdout; errors go to stderr. --no-header (Godot's
# own, before --script) keeps the engine's first line off stdout, so that the JSON is all there is.
# Exit codes: 0 done, 1 refused or failed, 2 a usage or load error. `render` runs tools/capture_console.gd in
# a subprocess under xvfb-run only, and is refused (exit 1) where xvfb-run is missing: it never draws on the
# screen. `rekey` with no FILE rewrites every layer of the stack. `normalise SPACE [--dry-run]` makes a miniature a group
# (`sselect SPACE`, `sdraw group`, applied with its journal, which undo takes back). `relax [X0 Y0 X1 Y1]
# --select=KEYS|--space=ID|--area=NAME [--pin=KEYS] [--scale=S] [--keep-order=W] [--iterations=N] [--dry-run]` lays
# rooms out again inside a box (`mselect`, `mrelax`, docs/current/map-layout.md, "Groups, macros and the relax solver"); a dry run still costs a full
# layout and report (about 5 s a place with the normalise, beside the map's load).
#
# A script (plan, apply): the explorer's commands, one a line, # for a comment, `select` and `space` for
# mselect and sselect, rooms named with their prefix (mume:2474, map:2474); FILE or - for stdin.

const GeoTool = preload("res://tools/geo_tool.gd")

func _initialize() -> void:
	var tool := GeoTool.new()
	var answer: Dictionary = tool.main(OS.get_cmdline_user_args())
	if not str(answer.get("out", "")).is_empty():
		printraw(str(answer["out"]))
	if not str(answer.get("err", "")).is_empty():
		printerr(str(answer["err"]))
	quit(int(answer.get("code", GeoTool.USAGE)))
