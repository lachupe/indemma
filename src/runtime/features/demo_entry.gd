extends Node

# The game's way into the demo studio (TODO 7.14): Game > Demo studio… starts it as a process of its own, so that
# the game's map, profile, MMapper link and saves stay as they are while the studio runs beside it. No key: the
# letter keys and Tab are for play. The studio itself (tools/demo_studio.gd) marks its explorer "demo_studio" and
# does not offer the item again.

## The explorer, set by the explorer before add_feature().
var app: Node3D

func _ready() -> void:
	if app.has_meta("demo_studio"):
		return
	app.hud.menu.registry.add(&"developer.demo_studio", "Developer", "Demo studio…", open_studio, 900)

## Starts the studio beside the game, with the same engine and project.
func open_studio() -> void:
	var arguments: PackedStringArray = ["--path", ProjectSettings.globalize_path("res://"), "--script", "res://tools/demo_studio.gd"]
	var pid: int = OS.create_process(OS.get_executable_path(), arguments)
	app.flash("Demo studio opening in its own window" if pid > 0 else "The demo studio could not be started")
