extends SceneTree

# The props bake's word dump (FEAT.126): what the word rules (RoomProps.derive()) say of every room, for tools/props_bake.py,
# which decides each room's props from the whole reading and writes the props layer (data/overlays/props.json.gz) the
# client draws. tools/props_bake.sh runs both.
#
#   ./run.sh --headless --script tools/bake_props.gd -- --dump --map=$(tools/store_paths.py map) --out=<file> [--rooms=<ids.json>]
#
# The word rules are an input of the bake, not a second source at run time: the client reads the layer and nothing else
# (see tools/lib/props_dump.gd, the dump itself). The earlier modes of this tool (an overlay file of `props` lists per room,
# `--all`, `--report`) went with the client's own reading of the words: put a room's props in the hand layer instead
# ("Keep room props" in the editor).

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const PropsDump = preload("res://tools/lib/props_dump.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	if not HeadlessWorld.flag("dump"):
		push_error("bake_props.gd: only --dump is left (see the header); tools/props_bake.sh makes the props layer")
		quit(2)
		return
	PropsDump.run(self)
