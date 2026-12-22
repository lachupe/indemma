extends Node

var app: Node3D

func _ready() -> void:
	if app.has_meta("demo_studio"):
		return
	app.hud.menu.registry.add(&"developer.demo_studio", MenuRegistry.DEVELOPER, "Demo studio…", open_studio, 320)

func open_studio() -> void:
	var arguments: PackedStringArray = ["--path", ProjectSettings.globalize_path("res://"), "--script", "res://tools/demo_studio.gd"]
	var pid: int = OS.create_process(OS.get_executable_path(), arguments)
	app.flash("Demo studio opening in its own window" if pid > 0 else "The demo studio could not be started")
