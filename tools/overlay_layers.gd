extends SceneTree

# Writes docs/current/overlay-layers.md, the shipped overlay layers in order, from MapOverlay.DEFAULTS
# (MapOverlay.layers_page(); AGT.4). Run it after changing the list; tests/overlay_layers_smoke.gd fails while the page is
# out of date. Headless, no map.
#
#   ./run.sh --headless --script tools/overlay_layers.gd

func _initialize() -> void:
	var path: String = ProjectSettings.globalize_path(MapOverlay.LAYERS_PAGE)
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("overlay_layers: cannot write %s" % path)
		quit(1)
		return
	file.store_string(MapOverlay.layers_page())
	file.close()
	print("overlay_layers: wrote %s" % path)
	quit(0)
