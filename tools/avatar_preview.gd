extends SceneTree

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
## Standalone visual check; no map, live connection or persistent profile data.
const Screen = preload("res://src/runtime/hud/profile_screen.gd")
const Store = preload("res://src/runtime/profile/profile_store.gd")
const Races = preload("res://src/runtime/profile/profile_races.gd")
const Catalogue = preload("res://src/runtime/profile/avatar_catalogue.gd")

func _initialize() -> void:
	call_deferred("show_preview")

func show_preview() -> void:
	root.size = Vector2i(1100, 800)
	var background := ColorRect.new()
	background.color = Color("202625")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(background)
	var store := Store.new("user://avatar-preview-unused", false)
	var identity := {"name": "Eldara", "race": "elf", "sex": "female", "subrace": "sinda", "side": "free", "class": "healer"}
	var catalogue := Catalogue.new()
	identity["avatar_id"] = catalogue.choices(identity)[0]["id"]
	var profile: Dictionary = store.create(identity)
	var frame := UnitFrame.new()
	root.add_child(frame)
	frame.position = Vector2(24, 22)
	frame.layout_for(88)
	frame.set_profile("elf", "Eldara", "female", "healer", profile)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(centre)
	var screen := Screen.new()
	screen.bind(store, Races.new())
	centre.add_child(screen)
	screen.show_picker()
	screen.edit_selected()
	screen.visible = true
	screen.update_preview()
	for i: int in range(30):
		await process_frame
	await RenderingServer.frame_post_draw
	# Default: <storage>/reports/avatar/ (tools/store_paths.py reports); --capture=PATH overrides.
	var out: Array = []
	var dir: String = "/tmp"
	if OS.execute("python3", [ProjectSettings.globalize_path("res://tools/store_paths.py"), "reports"], out) == 0 and out.size() > 0:
		dir = String(out[0]).strip_edges().path_join("avatar")
		DirAccess.make_dir_recursive_absolute(dir)
	var path: String = dir.path_join("avatar-selection-preview.png")
	path = HeadlessWorld.argument("capture", path)
	var result: Error = root.get_texture().get_image().save_png(path)
	print("Avatar preview: ", path, " (", error_string(result), ")")
	quit(0 if result == OK else 1)
