extends SceneTree

func _initialize() -> void: call_deferred("run")

func run() -> void:
	root.size = Vector2i(1280, 720)
	var given: PackedStringArray = OS.get_cmdline_user_args()
	if given.is_empty() or not DirAccess.dir_exists_absolute(given[0]):
		printerr("closing_capture: name an existing folder for the pictures after --")
		quit(1)
		return
	var out: String = given[0]
	var panel := ClosingPanel.new()
	root.add_child(panel)
	for step: String in ClosingPanel.STEPS:
		await panel.drawn(step)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/closing-%d.png" % [out, ClosingPanel.STEPS.find(step) + 1])
	print("closing_capture: %d pictures" % ClosingPanel.STEPS.size())
	quit()
