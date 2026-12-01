# tier: fast
extends "res://tests/test_support.gd"

# The overlay layer list (AGT.4): docs/current/overlay-layers.md is MapOverlay.layers_page(), so a layer added to or taken
# out of MapOverlay.DEFAULTS without `./run.sh --headless --script tools/overlay_layers.gd` fails here. Every layer is on
# the page and every file it names exists.
#
#   ./run.sh --headless --script tests/overlay_layers_smoke.gd

var failed: bool = false

func run() -> void:
	var written: String = FileAccess.get_file_as_string(MapOverlay.LAYERS_PAGE)
	var made: String = MapOverlay.layers_page()
	check(written == made, "%s is up to date (./run.sh --headless --script tools/overlay_layers.gd writes it): %d characters, %d made" % [
		MapOverlay.LAYERS_PAGE, written.length(), made.length()])
	for path: String in MapOverlay.DEFAULTS:
		check(("`%s`" % path.trim_prefix("res://")) in made, "%s is on the page" % path)
		check(FileAccess.file_exists(path), "%s exists" % path)
	print("Overlay layers smoke: %d layers" % MapOverlay.DEFAULTS.size())
	end_test(1 if failed else 0)
