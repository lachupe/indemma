# tier: fast
extends "res://tests/comms_window_move_smoke.gd"

func press(control: Control) -> void:
	var at: Vector2 = control.get_global_rect().get_center()
	await pointer(at)
	await button(at, true)
	await button(at, false)

func leave(app: MapExplorer) -> void:
	await pointer(app.hud.screen * Vector2(0.5, 0.4))
	await settle(4)

func run() -> void:
	root.size = Vector2i(1280, 800)
	var app: MapExplorer = await start_app()
	var drawer: CommsDrawer = await comms_of(app)
	await leave(app)
	var solid: Rect2 = drawer.get_global_rect()
	check(DialogStack.top(self) == drawer and is_equal_approx(drawer.self_modulate.a, 1.0) and drawer.chips_flow.visible,
		"not pinned it is a solid dialog with its controls, pointer or not: top %s, alpha %s" % [DialogStack.top(self), drawer.self_modulate.a])

	await press(drawer.pin_button)
	check(app.hud.comms_pinned and is_equal_approx(drawer.self_modulate.a, 1.0) and drawer.chips_flow.is_visible_in_tree(),
		"pinned and under the pointer it is solid and shows its controls")
	await leave(app)
	var lines: float = drawer.log_view.size.y
	check(is_equal_approx(drawer.self_modulate.a, HudFade.PINNED_ALPHA) and is_equal_approx(drawer.log_view.modulate.a, 1.0),
		"away from the pointer its ground is half transparent and its text is not")
	check(drawer.chips_flow.is_visible_in_tree() and not drawer.reply_input.is_visible_in_tree() and drawer.pin_button.is_visible_in_tree(),
		"its reply line folds away, the channel buttons and the head with the pin stay")
	check(drawer.get_global_rect().is_equal_approx(solid), "folding keeps its place and size: %s -> %s" % [solid, drawer.get_global_rect()])
	check(DialogStack.top(self) == null and not app.commands.close_dialog() and drawer.visible, "Close dialog passes it by")
	app.commands.escape_contexts()
	check(drawer.visible, "Escape passes it by")
	check(root.gui_get_focus_owner() == null or not drawer.is_ancestor_of(root.gui_get_focus_owner()), "it has no key focus")

	await pointer(drawer.get_global_rect().get_center())
	await settle(4)
	check(is_equal_approx(drawer.log_view.size.y, lines) and drawer.reply_input.is_visible_in_tree(),
		"the reply line comes back beside the window and the lines keep their room: %s -> %s" % [lines, drawer.log_view.size.y])
	await press(drawer.log_view)
	check(root.gui_get_focus_owner() == null or not drawer.is_ancestor_of(root.gui_get_focus_owner()), "a click on its lines takes no key focus")
	app.readers.comms_feed.on_speech({"tag": "tell", "text": "Elrond tells you 'Wait!'"})
	app.readers.comms_feed.show_command("only tell")
	await settle()
	await press(drawer.reply_input)
	check(drawer.reply_input.has_focus(), "a click on the reply line takes the keyboard")
	await leave(app)
	check(drawer.reply_input.is_visible_in_tree() and is_equal_approx(drawer.self_modulate.a, 1.0), "it stays whole while a reply is typed")
	app.commands.escape_contexts()
	await leave(app)
	check(drawer.visible and not drawer.reply_input.has_focus() and not drawer.reply_input.is_visible_in_tree(),
		"Escape leaves the reply line and the window stays")

	await pointer(drawer.get_global_rect().get_center())
	await settle(4)
	await drag(title_of(drawer), title_of(drawer) + Vector2(-150.0, -70.0))
	await leave(app)
	var moved: Rect2 = drawer.get_global_rect()
	check(moved.position.is_equal_approx(solid.position + Vector2(-150.0, -70.0)), "pinned it still moves by its head: %s" % moved)

	app.hud.gate.set_in_game(false)
	check(not drawer.visible, "out of the game it is away")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(app.hud.settings()))
	drawer = null
	app.queue_free()
	await settle()
	app = await start_app()
	app.hud.gate.set_in_game(false)
	app.hud.restore_settings(saved)
	await settle()
	drawer = app.hud.comms_drawer as CommsDrawer
	check(drawer == null or not drawer.visible, "the next start keeps it away until the game is entered")
	app.hud.gate.set_in_game(true)
	await leave(app)
	drawer = app.hud.comms_drawer as CommsDrawer
	check(drawer != null and drawer.visible and is_equal_approx(drawer.self_modulate.a, HudFade.PINNED_ALPHA)
		and drawer.get_global_rect().is_equal_approx(moved),
		"entering the game opens it by itself, pinned where it was left: %s" % (drawer.get_global_rect() if drawer != null else Rect2()))

	drawer.close()
	await leave(app)
	drawer.open()
	check(is_equal_approx(drawer.self_modulate.a, HudFade.PINNED_ALPHA) and not drawer.foot_flap.visible,
		"opened again away from the pointer it is see-through from its first frame: %s" % drawer.self_modulate.a)
	await settle(4)

	await pointer(drawer.get_global_rect().get_center())
	await settle(4)
	await press(drawer.pin_button)
	await leave(app)
	check(not app.hud.comms_pinned and is_equal_approx(drawer.self_modulate.a, 1.0) and drawer.chips_flow.visible,
		"unpinned it is solid again with its controls")
	check(app.commands.close_dialog() and not drawer.visible, "and Close dialog closes it")

	drawer = null
	app.queue_free()
	app = null
	await settle()
	end_test(1 if failed else 0)
