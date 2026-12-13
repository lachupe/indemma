extends SceneTree

# A picture of the keymap overlay (W2.3) over the game's HUD, off screen only, in a virtual display:
#
#   env -u DISPLAY -u WAYLAND_DISPLAY XDG_DATA_HOME=<scratch> xvfb-run -a -s "-screen 0 1920x1080x24" \
#       ./run.sh --display-driver x11 --rendering-method forward_plus --script tools/keymap_overlay_capture.gd -- --out=<folder>
#
# Saves keymap-overlay.png (F5 hovered) and keymap-overlay-filter.png (the filter "slot"). Nothing is written to the
# player's settings; the run quits by itself.

func _initialize() -> void:
	call_deferred("run")

func out_folder() -> String:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--out="):
			return argument.trim_prefix("--out=")
	return "user://keymap-overlay-capture"

func save(name: String) -> void:
	for i: int in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out_folder().path_join(name))

func run() -> void:
	DirAccess.make_dir_recursive_absolute(out_folder())
	root.size = Vector2i(1280, 800)
	var app: Node3D = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	for i: int in 6:
		await process_frame
	app.main_menu.load_key_layers()
	app.main_menu.open_keymap()
	for i: int in 4:
		await process_frame
	var overlay: KeymapOverlay = app.main_menu.keymap
	overlay.hover(overlay.cap_by_id["F5"][0])
	print("OVERLAY rect=%s min=%s viewport=%s" % [overlay.get_global_rect(), overlay.get_combined_minimum_size(), root.size])
	await save("keymap-overlay.png")
	overlay.hover(null)
	overlay.filter.text = "slot"
	overlay.filter.text_changed.emit("slot")
	await save("keymap-overlay-filter.png")
	root.size = Vector2i(1920, 1080)
	overlay.filter.text = ""
	overlay.filter.text_changed.emit("")
	overlay.close()
	await process_frame
	overlay.open()
	await process_frame
	overlay.hover(overlay.cap_by_id["F5"][0])
	print("OVERLAY1920 rect=%s" % overlay.get_global_rect())
	await save("keymap-overlay-1920.png")
	quit(0)
