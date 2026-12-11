# tier: fast
extends "res://tests/test_support.gd"

const SIZES: Array[Vector2] = [Vector2(1920, 1080), Vector2(1280, 720), Vector2(2560, 1080)]

func run() -> void:
	root.size = Vector2i(1920, 1080)
	var hud := Hud.new()
	root.add_child(hud)
	var console := ConsolePanel.new()
	hud.attach(console, [] as Array[Control])
	for frame: int in range(4):
		await process_frame

	var cycles: KeyCycles = hud.bindings.cycles
	check(cycles.lists.get("view") == PackedStringArray(["world", "log", "transcript"]), "the view list holds the three views: %s" % [cycles.lists.get("view")])
	check(cycles.current_of("view") == "world" and not console.expanded, "the world to begin with")

	check(cycles.press("view", [KEY_CTRL], KEY_T).is_empty() and cycles.press("view", [KEY_CTRL], KEY_T).is_empty(), "Ctrl held, T twice")
	var ran: Array[String] = cycles.release(KEY_CTRL)
	check(ran == ["#mode transcript"], "Ctrl held and T tapped twice steps world -> log -> transcript: %s" % [ran])

	hud.quick.put("bash", "bash")
	hud.set_view_mode("transcript")
	for frame: int in range(3):
		await process_frame
	for size: Vector2 in SIZES:
		hud.layout(size)
		var text: Rect2 = console.get_rect()
		check(hud.view_mode == "transcript" and console.expanded and console.visible, "%s: in Transcript mode the transcript stands opened up" % size)
		check(text.size.x >= size.x * 0.5 and text.size.y >= size.y * 0.5, "%s: the transcript takes the screen's middle: %s" % [size, text])
		check(not hud.info.visible, "%s: the room panel is covered" % size)
		check(hud.transcript_ground.visible and hud.transcript_ground.get_rect() == Rect2(Vector2.ZERO, size), "%s: the ground covers the room view" % size)
		check(text.end.y <= size.y - Hud.BOTTOM_INSET - hud.target.get_combined_minimum_size().y + 0.5,
			"%s: the fight line's height stays free under the transcript: %s" % [size, text])
		check(text.position.y < hud.frame.get_rect().end.y and text.size.y >= size.y * 0.75,
			"%s: the transcript is maxed, the avatars over it: %s" % [size, text])
		check(text.end.x <= hud.map_corner.position.x + 0.5, "%s: the minimap's column stays clear of text" % size)
		check(text.end.x <= hud.status_corner.left() + 0.5, "%s: the lower right stays clear" % size)
	check(not hud.skill_buttons.visible and not hud.spell_buttons.visible and not hud.extra_buttons.visible and not hud.variables.visible,
		"the slots and the variables line are hidden")
	check(not hud.quick.visible and not hud.strip.visible, "no quick actions show")
	check(root.disable_3d, "the world is not drawn while covered")
	check(hud.base.layer > hud.log_layer.layer and hud.top.layer > hud.log_layer.layer and hud.frame.visible
		and hud.frame.get_parent() != null, "the avatars and the group's column stand over the transcript, and the minimap")
	check(hud.minimap.visible, "the minimap shows")
	check(not hud.messages.visible, "no floating messages over the transcript")
	check(not hud.marker.step(), "no fight popup over the transcript")
	hud.ensure_popup_layer()
	check(hud.popup_layer.layer > hud.top.layer, "Settings and the dialogs open over everything")
	check(hud.transcript_chip.visible and hud.transcript_chip.text.contains("Ctrl+T"), "the chip shows the way back: %s" % hud.transcript_chip.text)
	check(hud.settings()["view"] == "transcript", "the chosen view is kept")

	hud.set_view_mode("world", false)
	for frame: int in range(2):
		await process_frame
	check(hud.settings()["view"] == "transcript", "a view switched automatically is not saved")
	check(not root.disable_3d and not console.expanded and hud.info.visible and not hud.transcript_ground.visible
		and hud.messages.visible and hud.log_layer.layer == hud.base.layer, "back in the world: drawn again, the log at rest, the room panel back")
	check(hud.skill_buttons.visible and hud.quick.visible, "the slots and the quick actions are back")

	hud.set_view_mode("log")
	await process_frame
	console.set_expanded(false)
	await process_frame
	check(hud.view_mode == "world", "the log's own button puts it down: the view follows")
	check(not hud.set_view_mode("sky").is_empty() and hud.view_mode == "world", "an unknown view is refused")

	var again := Hud.new()
	root.add_child(again)
	var second := ConsolePanel.new()
	again.attach(second, [] as Array[Control])
	again.restore_settings({"view": "transcript"})
	await process_frame
	check(again.view_mode == "transcript" and second.expanded, "after a restart the view the player left is back")
	again.set_view_mode("world")
	await process_frame
	root.disable_3d = false
	for node: Hud in [hud, again]:
		node.grip.free()
		node.queue_free()
	await process_frame
	end_test(0)
