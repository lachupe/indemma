extends SceneTree

func _initialize() -> void: call_deferred("run")

func run() -> void:
	root.size = Vector2i(1280, 720)
	var out: String = OS.get_cmdline_user_args()[0]
	var panel := ClosingPanel.new()
	root.add_child(panel)
	for step: String in ClosingPanel.STEPS:
		await panel.drawn(step)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/closing-%d.png" % [out, ClosingPanel.STEPS.find(step) + 1])
	print("closing_capture: %d pictures" % ClosingPanel.STEPS.size())
	quit()
