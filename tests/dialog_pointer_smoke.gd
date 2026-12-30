# tier: fast
extends "res://tests/test_support.gd"

# FIX.2426: any window a player must answer frees the pointer while the view would look, and looking resumes when the
# last one closes; keys typed there do not move the character; a tooltip-like window takes nothing.
#
#   ./run.sh --headless --script tests/dialog_pointer_smoke.gd

const SmallWorld = preload("res://tests/small_world.gd")

var failed: bool = false
var app: Node3D

func _initialize() -> void:
	call_deferred("run")

func key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	await settle(2)

func tap(code: Key) -> void:
	await key(code, true)
	await key(code, false)

func freed() -> bool:
	return app.camera_controller.pointer_wanted(self) and not app.camera_controller.look.looking

func looking() -> bool:
	return not app.camera_controller.pointer_wanted(self) and app.camera_controller.look.looking

func check_frees(words: String, open: Callable, close: Callable) -> void:
	open.call()
	await settle(3)
	check(freed(), "%s frees the pointer" % words)
	await close.call()
	await settle(3)
	check(looking(), "closing %s gives the pointer back" % words)

func run() -> void:
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	var link := OfflineLink.new()
	link.attached = false
	link.driving = false
	app.link.free()
	app.link = link
	root.add_child(app)
	await settle()
	if not await SmallWorld.load_into(self, app):
		return
	await settle(5)
	app.main_menu.load_key_layers()
	app.navigator.confirm_room("1", true)
	await settle()
	var share: FindsShare = app.find_children("*", "FindsShare", true, false)[0]
	share.root = OS.get_user_data_dir().path_join("dialog_pointer_smoke")
	app.camera_controller.set_first_person(true)
	await settle(3)
	check(looking(), "first person looks")

	var program: Callable = share.open_program
	var program_close: Callable = share.dialog.close
	var escape: Callable = tap.bind(KEY_ESCAPE)
	await check_frees("the data collection program", program, program_close)
	await check_frees("the program, by Escape", program, escape)
	check(not share.dialog.visible and app.first_person, "Escape closes the program and stays in first person")
	await check_frees("the picture question", share.picture_dialog.open, share.picture_dialog.hide)
	await check_frees("the picture question, by Escape", share.picture_dialog.open, escape)
	check(not share.picture_dialog.visible and app.first_person, "Escape closes the question and stays in first person")

	var plain := AcceptDialog.new()
	app.add_child(plain)
	var files := FileDialog.new()
	app.add_child(files)
	await check_frees("any accept dialog", plain.popup_centered, plain.hide)
	await check_frees("a file dialog", files.popup_centered, files.hide)

	share.open_program()
	await settle(3)
	var room: String = app.body_view.current
	var sent: int = link.sent.size()
	await tap(KEY_KP_6)
	check(app.body_view.current == room and link.sent.size() == sent, "a key typed in a dialog does not move the character")
	share.picture_dialog.open()
	await settle(3)
	share.picture_dialog.hide()
	await settle(3)
	check(freed(), "one dialog closed over another keeps the pointer free")
	share.dialog.close()
	await settle(3)
	check(looking(), "the last one closed gives it back")

	await key(KEY_CTRL, true)
	share.open_program()
	await settle(3)
	await key(KEY_CTRL, false)
	share.dialog.close()
	await settle(3)
	check(looking(), "a free key let go inside a dialog does not stay held")

	var tip := PopupPanel.new()
	tip.unfocusable = true
	app.add_child(tip)
	tip.popup(Rect2i(10, 10, 60, 30))
	await settle(3)
	check(tip.visible and looking(), "a window that takes no focus leaves the pointer to the eyes")
	tip.hide()

	await tap(KEY_ESCAPE)
	check(not app.camera_controller.look.looking, "Escape frees the pointer")
	share.open_program()
	await settle(3)
	share.dialog.close()
	await settle(3)
	check(not app.camera_controller.look.looking, "a pointer the player freed stays free after a dialog")

	app.camera_controller.set_first_person(false, CameraController.THIRD_PERSON)
	app.camera_controller.set_third_mouse_look(true)
	await settle(3)
	check(looking(), "third person with the mouse turning the camera looks")
	await check_frees("the program in third person", program, program_close)
	end_test(1 if failed else 0)
