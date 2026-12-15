# tier: fast
extends "res://tests/test_support.gd"

# One owner orders the windows (DialogStack.front()): whichever window opens, or is shown again, is drawn over every
# other and is the one Escape closes (FIX.920: the bug report opened behind other dialogs). Every window the HUD takes in
# (WindowPlace.taken) is opened over all the others in turn, then each is opened again from the bottom of the stack;
# the room details window, the sheet and the command line's prompt are opened over them all as well. The explorer with
# no map and an offline link.
#
#   ./run.sh --headless --script tests/window_front_smoke.gd

var app: Node
var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func top_item(hud: Hud) -> Node:
	return hud.popup_layer.get_child(hud.popup_layer.get_child_count() - 1)

func carries(item: Node, panel: Node) -> bool:
	return item == panel or item.is_ancestor_of(panel)

func run() -> void:
	root.size = Vector2i(1600, 900)
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	var link := OfflineLink.new()
	app.link.free()
	app.link = link
	root.add_child(app)
	await settle(5)
	var hud: Hud = app.hud
	app.commands.join_known()
	var windows: Array[Control] = []
	for window: Control in hud.windows.taken:
		if is_instance_valid(window) and window.get_parent() != null and window.get_parent().get_parent() == hud.popup_layer:
			windows.append(window)
	check(windows.size() >= 8, "the HUD has taken its windows in: %d" % windows.size())
	var behind: Array[String] = []
	for window: Control in windows:
		window.hide()
	await settle(2)
	for window: Control in windows:
		window.show()
		if not carries(top_item(hud), window):
			behind.append(String(window.name))
		window.hide()
	check(behind.is_empty(), "each window shown alone comes to the front: behind: %s" % [behind])
	for window: Control in windows:
		window.show()
	await settle(2)
	behind.clear()
	for window: Control in windows:
		window.hide()
		window.show()
		if not carries(top_item(hud), window):
			behind.append(String(window.name))
	check(behind.is_empty(), "each window shown again over all the others comes to the front: behind: %s" % [behind])
	var oldest: Control = windows[0]
	oldest.hide()
	oldest.show()
	check(carries(top_item(hud), oldest), "the oldest window opened again is in front")
	if oldest.is_in_group(DialogStack.GROUP):
		check(DialogStack.top(root.get_tree()) == oldest, "and it is the one Escape closes")
	for window: Control in windows:
		window.hide()
	var settings: SettingsWindow = app.main_menu.settings
	var log_window: LogSettingsDialog = app.session_controller.log_settings
	settings.open()
	log_window.open()
	settings.open(SettingsWindow.CLIENT)
	await settle(2)
	check(carries(top_item(hud), settings) and DialogStack.top(self) == settings,
		"reopening Settings raises its existing window and gives it Escape")
	check(DialogStack.close_top(self) and log_window.visible and not settings.visible,
		"only the raised Settings closes")
	hud.info.open_details()
	log_window.open()
	hud.info.open_details()
	check(DialogStack.top(self) == hud.info.details, "reopened room details also take Escape")
	log_window.close()
	await settle(2)
	check(top_item(hud) == hud.info.details_host, "the room details window opens in front")
	oldest.hide()
	oldest.show()
	check(carries(top_item(hud), oldest), "a window opened over the room details window is in front of it")
	hud.info.open_details()
	check(top_item(hud) == hud.info.details_host, "the room details window opened again is in front of the windows")
	app.commands.prompt.ask_whom("tell", "tell $0", "", PackedStringArray())
	await settle(2)
	check(top_item(hud) == app.commands.prompt, "the tell prompt asking is in front of the room details window")
	if not failed:
		print("PASS: every window opens in front")
	end_test(1 if failed else 0)
