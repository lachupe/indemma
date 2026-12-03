extends SceneTree

# Writes the project theme (assets/ui/hud_theme.tres, project.godot gui/theme/custom) from the default palette
# (UiTheme.DEFAULT, data/ui/themes/claude.json): the HUD's theme variations (HudText, HudDim, ..., HudButton) with their default colours, so that a control
# outside a running Hud -- a test scene, a tool -- reads the same colours the game shows before any palette change.
# Run it after changing the default palette; tests/hud_palette_smoke.gd fails while the two differ.
#
#   ./run.sh --headless --script tools/hud_theme_bake.gd

const PATH: String = "res://assets/ui/hud_theme.tres"

func _initialize() -> void:
	var theme := Theme.new()
	UiTheme.write(theme, UiTheme.palette(UiTheme.DEFAULT))
	var error: Error = ResourceSaver.save(theme, PATH)
	print("hud_theme_bake: %s -> %s" % [PATH, error_string(error)])
	quit(0 if error == OK else 1)
