# tier: fast
extends "res://tests/test_support.gd"

const SmallWorld = preload("res://tests/small_world.gd")

var app: Node3D
var path: String

func _initialize() -> void: call_deferred("run")

func edit(scale: float) -> void:
	var before: Dictionary = app.overlay.room_entry("7")
	var after: Dictionary = before.duplicate(true)
	after["elevation"] = scale
	app.document.editor.commit("7", before, after, "Raise the room")

func write_outside(text: String) -> void:
	check_eq(AtomicFile.write_text(path, text), OK, "another program writes the layer")

func held() -> String:
	return FileAccess.get_file_as_string(path)

func beside() -> PackedStringArray:
	var found: PackedStringArray = []
	for name: String in DirAccess.get_files_at(path.get_base_dir()):
		if ".game-" in name:
			found.append(name)
	return found

func run() -> void:
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	await settle()
	if not await SmallWorld.load_into(self, app):
		return
	path = ProjectSettings.globalize_path(test_path("disk-guard")).path_join("layer.json")
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	write_outside(OverlayIO.layout(OverlaySchema.empty()))
	app.document.load_overlay(path)

	edit(1.0)
	check(app.document.save_overlay(path), "a layer nobody else touched is saved")
	check("elevation" in held() and beside().is_empty(), "the edit is in the layer, no second file: %s" % held())

	edit(2.0)
	var theirs: String = OverlayIO.layout(OverlaySchema.empty())
	write_outside(theirs)
	check(not app.document.save_overlay(path), "a layer changed on disk since it was read is not saved over")
	check_eq(held(), theirs, "the other program's layer stands as it was written")
	check(beside().size() == 1 and "elevation" in FileAccess.get_file_as_string(path.get_base_dir().path_join(beside()[0])),
		"the edit is in a file beside it: %s" % beside())
	check(app.document.editor.dirty, "the edit still counts as unsaved")

	app.document.keep_unsaved_overlay()
	check(app.document.save_overlay(path) and "elevation" in held(), "after Keep mine the save writes the layer")
	app.queue_free()
	await settle()
	end_test(0)
