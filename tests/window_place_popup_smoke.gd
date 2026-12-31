# tier: fast
extends "res://tests/test_support.gd"

const SCREENS: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1600, 900)]

const SkillsScript = preload("res://src/runtime/hud/skills_window.gd")
const BagScript = preload("res://src/runtime/hud/inventory_window.gd")
const TrophiesScript = preload("res://src/runtime/hud/trophies_window.gd")

var failed: bool = false

func run() -> void:
	for screen: Vector2i in SCREENS:
		root.size = screen
		var hud := Hud.new()
		hud.room_width_share = Hud.ROOM_SHARE
		root.add_child(hud)
		var console := ConsolePanel.new()
		hud.attach(console, [] as Array[Control])
		hud.layout(Vector2(screen))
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
			program.open(DataProgramDialog.all_of(joined))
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
		check_centered(explicit, explicit_area, "explicit AcceptDialog at %s" % str(screen))
		explicit.hide()
		WindowPlace.popup(explicit, Vector2i.ZERO)
		await settle(3)
		check(explicit.size.x < 440 and explicit.size.y < 180,
			"reopening explicit AcceptDialog with Vector2i.ZERO at %s does not keep stale min_size: %s" % [screen, explicit.size])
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
		check_centered(auto_dialog, auto_area, "Vector2i.ZERO AcceptDialog at %s" % str(screen))
		auto_dialog.hide()
		auto_dialog.queue_free()

		hud.queue_free()
		await settle(1)

	await check_resize_reuse()
	await check_cascade()
	await check_tall_cascade()

	if not failed:
		print("PASS: WindowPlace.popup() sizes autowrap and fixed dialogs within the available region")
	end_test(1 if failed else 0)

func check_cascade() -> void:
	for trophies_first: bool in [false, true]:
		await check_cascade_order(trophies_first)

func check_cascade_order(trophies_first: bool) -> void:
	for screen: Vector2i in [Vector2i(950, 1153), Vector2i(1920, 1080)]:
		root.size = screen
		var hud := Hud.new()
		root.add_child(hud)
		var console := ConsolePanel.new()
		hud.attach(console, [] as Array[Control])
		hud.layout(Vector2(screen))
		await settle(2)
		var bag: Control = BagScript.new()
		var skills: Control = SkillsScript.new()
		var trophies: Control = TrophiesScript.new()
		var opened: Array[Control] = [bag, trophies, skills]
		if not trophies_first:
			opened = [bag, skills, trophies]
		for window: Control in opened:
			window.visible = false
			hud.add_popup(window)
		for window: Control in opened:
			window.visible = true
			await settle(3)
		for upper: int in range(1, opened.size()):
			for under: int in range(upper):
				check(not opened[upper].get_rect().has_point(opened[under].position + Vector2(16.0, 20.0)),
					"%s: window %d leaves the title of window %d in sight: %s over %s" % [screen, upper, under, opened[upper].get_rect(), opened[under].get_rect()])
			check(opened[upper].position.x < screen.x and opened[upper].get_rect().end.y <= screen.y + 1.0,
				"%s: window %d stays on the screen: %s" % [screen, upper, opened[upper].get_rect()])
		var last: Control = opened[2]
		var placed: Rect2 = last.get_rect()
		WindowPlace.ask_again(last)
		await settle(3)
		check(last.get_rect().is_equal_approx(placed), "%s: placing again does not walk the window on: %s to %s" % [screen, placed, last.get_rect()])
		hud.queue_free()
		await settle(1)

func tall_window(wide: float, tall: float, scrolls: bool) -> PanelContainer:
	var window := PanelContainer.new()
	HudStyle.window_ground(window, 12.0)
	var content := Control.new()
	content.custom_minimum_size = Vector2(0.0, 4000.0 if scrolls else 0.0)
	if scrolls:
		window.add_child(HudStyle.scroll_body(content))
		WindowPlace.fit(window, &"list")
	else:
		window.add_child(content)
		window.custom_minimum_size = Vector2(wide, tall)
	window.visible = false
	return window

func check_tall_cascade() -> void:
	for screen: Vector2i in [Vector2i(950, 1153), Vector2i(1920, 1080)]:
		root.size = screen
		var hud := Hud.new()
		root.add_child(hud)
		var console := ConsolePanel.new()
		hud.attach(console, [] as Array[Control])
		hud.layout(Vector2(screen))
		await settle(2)
		for spare: float in [200.0, 100.0, 20.0]:
			await check_tall_stack(hud, Vector2(300.0, hud.window_area().size.y - spare), false, "%s, %d px spare" % [screen, int(spare)])
		await check_tall_stack(hud, hud.window_area().size.floor(), false, "%s, no room" % screen)
		await check_tall_stack(hud, Vector2.ZERO, true, "%s, a long list" % screen)
		hud.queue_free()
		await settle(1)

func check_tall_stack(hud: Hud, wanted: Vector2, scrolls: bool, label: String) -> void:
	var opened: Array[Control] = []
	for at: int in range(3):
		var window: PanelContainer = tall_window(wanted.x, wanted.y, scrolls)
		window.name = "Tall%d" % at
		hud.add_popup(window)
		window.visible = true
		opened.append(window)
		await settle(3)
	var area: Rect2 = hud.window_area()
	var first: Rect2 = opened[0].get_rect()
	var third_step: float = first.end.y + WindowPlace.CASCADE_STEP.y * 2.0
	check(third_step > area.end.y or area.size.y - first.size.y > 180.0,
		"%s: a full step would pass the action bar: %s in %s" % [label, first, area])
	var sideways: bool = area.end.x - first.end.x >= WindowPlace.CASCADE_STEP.x * 2.0
	for upper: int in range(opened.size()):
		var rect: Rect2 = opened[upper].get_rect()
		check(rect.end.y <= area.end.y + 1.0, "%s: window %d ends above the action bar: %s in %s" % [label, upper, rect, area])
		check(rect.position.y >= area.position.y - 1.0 and rect.position.x >= area.position.x - 1.0,
			"%s: window %d has its title in sight: %s in %s" % [label, upper, rect, area])
		check(rect.size.is_equal_approx(first.size), "%s: window %d keeps its size: %s, the first %s" % [label, upper, rect.size, first.size])
		for under: int in range(upper):
			if sideways:
				check(not rect.has_point(opened[under].position + Vector2(16.0, 20.0)),
					"%s: window %d leaves the title of window %d in sight: %s over %s" % [label, upper, under, rect, opened[under].get_rect()])
	if wanted.x >= area.size.x - 1.0:
		check(opened[2].position.is_equal_approx(first.position), "%s: a window with no room to step opens at its own place: %s, not %s" % [label, opened[2].position, first.position])
	var placed: Rect2 = opened[2].get_rect()
	WindowPlace.ask_again(opened[2])
	await settle(3)
	check(opened[2].get_rect().is_equal_approx(placed), "%s: placing again does not walk the window on: %s to %s" % [label, placed, opened[2].get_rect()])
	for window: Control in opened:
		window.visible = false
	await settle(1)

func check_resize_reuse() -> void:
	var small := Vector2i(800, 520)
	var large := Vector2i(1600, 900)
	root.size = small
	var hud := Hud.new()
	hud.room_width_share = Hud.ROOM_SHARE
	root.add_child(hud)
	var console := ConsolePanel.new()
	hud.attach(console, [] as Array[Control])
	hud.layout(Vector2(small))
	await settle(2)

	var preserved := AcceptDialog.new()
	preserved.dialog_text = "Caller min_size dialog."
	preserved.min_size = Vector2i(600, 420)
	hud.add_child(preserved)
	WindowPlace.popup(preserved, Vector2i.ZERO)
	await settle(3)
	var small_area: Rect2 = hud.windows.region(Vector2(preserved.size))
	check(float(preserved.size.x) <= small_area.size.x + 1.0 and float(preserved.size.y) <= small_area.size.y + 1.0,
		"caller min_size dialog clamps to small area %s: %s" % [small_area.size, preserved.size])
	preserved.hide()

	var picker := FileDialog.new()
	hud.add_child(picker)
	WindowPlace.popup(picker, Vector2i(720, 520))
	await settle(3)
	var picker_base_min: Vector2i = picker.min_size
	picker.hide()

	root.size = large
	hud.layout(Vector2(large))
	await settle(2)

	WindowPlace.popup(preserved, Vector2i.ZERO)
	await settle(3)
	check(preserved.size.x >= 600 and preserved.size.y >= 420 and preserved.min_size == Vector2i(600, 420),
		"reopening after resize restores caller min_size (600, 420): size=%s min=%s max=%s"
		% [preserved.size, preserved.min_size, preserved.max_size])
	preserved.hide()
	preserved.queue_free()

	WindowPlace.popup(picker, Vector2i(720, 520))
	await settle(3)
	check(picker.size.x >= 720 and picker.size.y >= 520 and picker.min_size.x < 720 and picker.min_size.y < 520,
		"FileDialog opens at (720, 520) after resize without locking min_size: size=%s min=%s (was %s)"
		% [picker.size, picker.min_size, picker_base_min])
	picker.hide()
	picker.queue_free()

	hud.queue_free()
	await settle(1)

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
	var contents_min: Vector2 = dialog.get_contents_minimum_size()
	check(float(dialog.size.y) >= contents_min.y - 1.0,
		"%s at %s height %d is not clipped below contents minimum %.1f (size %s)" % [label, screen, dialog.size.y, contents_min.y, dialog.size])
	var ok_btn: Button = dialog.get_ok_button()
	var ok_rect: Rect2 = ok_btn.get_global_rect()
	var dialog_local := Rect2(Vector2.ZERO, Vector2(dialog.size))
	check(dialog_local.grow(1.0).encloses(ok_rect),
		"%s at %s OK button %s stays inside dialog %s" % [label, screen, ok_rect, dialog_local])
	var rect := Rect2(Vector2(dialog.position), Vector2(dialog.size))
	var on_screen := Rect2(Vector2.ZERO, hud.screen)
	check(on_screen.encloses(rect), "%s at %s stays on screen: rect=%s area=%s hud_screen=%s" % [label, screen, rect, area, hud.screen])

func check_centered(window: Window, area: Rect2, label: String) -> void:
	var expected: Rect2 = WindowPlace.window_rect(area, Vector2(window.size))
	var delta := Vector2(window.position) - expected.position
	check(absf(delta.x) <= 2.0 and absf(delta.y) <= 2.0,
		"%s centered in %s: got %s expected %s" % [label, area, window.position, expected.position])
