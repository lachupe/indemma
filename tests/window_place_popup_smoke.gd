# tier: fast
extends "res://tests/test_support.gd"

const SCREENS: Array[Vector2i] = [Vector2i(1280, 800), Vector2i(1920, 1080)]

var failed: bool = false

func run() -> void:
	for screen: Vector2i in SCREENS:
		root.size = screen
		var hud := Hud.new()
		hud.room_width_share = Hud.ROOM_SHARE
		root.add_child(hud)
		var console := ConsolePanel.new()
		hud.attach(console, [] as Array[Control])
		await settle(2)

		var requests := MapRequestsPage.new()
		hud.add_child(requests)
		requests.open()
		await settle(3)
		check_popup(hud, requests, "MapRequestsPage", screen, 440, 560)
		requests.hide()
		requests.queue_free()

		var program := DataProgramDialog.new()
		hud.add_child(program)
		for joined: bool in [false, true, false]:
			program.open(joined)
			await settle(3)
			var tag: String = "DataProgramDialog(joined=%s)" % str(joined)
			check_popup(hud, program, tag, screen, 440, 620)
			program.hide()
		program.queue_free()

		var picture := RequestPictureDialog.new()
		hud.add_child(picture)
		picture.open()
		await settle(3)
		check_popup(hud, picture, "RequestPictureDialog", screen, 440, 460)
		picture.hide()
		picture.queue_free()

		var explicit := AcceptDialog.new()
		explicit.dialog_text = "Explicit size dialog."
		hud.add_child(explicit)
		WindowPlace.popup(explicit, Vector2i(440, 180))
		await settle(3)
		var explicit_area: Rect2 = hud.windows.region(Vector2(explicit.size))
		check(explicit.visible and explicit.size.x >= 440 and explicit.size.y >= 180
			and float(explicit.size.x) <= explicit_area.size.x + 1.0
			and float(explicit.size.y) <= explicit_area.size.y + 1.0,
			"explicit AcceptDialog at %s has size %s in area %s" % [screen, explicit.size, explicit_area.size])
		explicit.hide()
		explicit.queue_free()

		var auto_dialog := AcceptDialog.new()
		auto_dialog.dialog_text = "Short default dialog."
		hud.add_child(auto_dialog)
		WindowPlace.popup(auto_dialog, Vector2i.ZERO)
		await settle(3)
		var auto_area: Rect2 = hud.windows.region(Vector2(auto_dialog.size))
		check(auto_dialog.visible and auto_dialog.size.x > 0 and auto_dialog.size.y > 0
			and float(auto_dialog.size.x) <= auto_area.size.x + 1.0
			and float(auto_dialog.size.y) <= auto_area.size.y + 1.0,
			"Vector2i.ZERO AcceptDialog at %s has size %s in area %s" % [screen, auto_dialog.size, auto_area.size])
		auto_dialog.hide()
		auto_dialog.queue_free()

		hud.queue_free()
		await settle(1)

	if not failed:
		print("PASS: WindowPlace.popup() sizes autowrap and fixed dialogs within the available region")
	end_test(1 if failed else 0)

func check_popup(hud: Hud, dialog: AcceptDialog, label: String, screen: Vector2i, min_w: int, wanted_w: int) -> void:
	var area: Rect2 = hud.windows.region(Vector2(dialog.size))
	var max_w: float = area.size.x + 1.0
	var max_h: float = area.size.y + 1.0
	var expected_min_w: int = mini(min_w, int(floorf(area.size.x)))
	check(dialog.visible, "%s at %s is visible" % [label, screen])
	check(dialog.size.x >= expected_min_w and float(dialog.size.x) <= max_w,
		"%s at %s width %d is in [%d, %.0f] (wanted %d, size %s)" % [label, screen, dialog.size.x, expected_min_w, max_w, wanted_w, dialog.size])
	check(dialog.size.y > 0 and float(dialog.size.y) <= max_h and dialog.size.y < 1000,
		"%s at %s height %d fits in %.0f and is not runaway (size %s)" % [label, screen, dialog.size.y, max_h, dialog.size])
	var rect := Rect2(Vector2(dialog.position), Vector2(dialog.size))
	var on_screen := Rect2(Vector2.ZERO, Vector2(screen))
	check(on_screen.encloses(rect), "%s at %s stays on screen: %s" % [label, screen, rect])
