extends SceneTree

const View = preload("res://src/runtime/hud/inventory_window.gd")
const Demo = preload("res://tests/inventory_fixture.gd")

var out: String = "user://"


func _initialize() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--out="):
			out = argument.trim_prefix("--out=")
	call_deferred("run")


func run() -> void:
	root.size = Vector2i(1920, 1080)
	var ground := ColorRect.new()
	ground.color = UiTheme.colour(UiTheme.DEFAULT, &"surface_window").darkened(0.5)
	ground.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(ground)
	var view := View.new()
	root.add_child(view)
	var demo := Demo.new(view)
	for tab: Dictionary in view.model.tabs:
		if tab.keyword == "backpack":
			var kept: Array = (view.model.contents[tab.id]["items"] as Array).slice(0, 9)
			view.model.contents[tab.id] = {"items": kept, "closed": false, "ms": 0}
	view.people.assign(view.people.slice(0, 7))
	view.title.text = "Equipment & inventory"
	view.visible = true
	view.refresh()
	view.say("")
	for i: int in range(30):
		await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(out)
	root.get_texture().get_image().save_png(out.path_join("inventory.png"))
	print("inventory capture: %s (%s), fixture %s" % [out.path_join("inventory.png"), view.get_global_rect(), demo != null])
	quit()
