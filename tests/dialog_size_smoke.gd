# tier: fast
extends "res://tests/test_support.gd"

# FIX.2426: a dialog the client opens has the same size and look at its first and its second opening; a map request held
# for the data collection program waits for the answer, and one that is dropped is told with its own text.
#
#   ./run.sh --headless --script tests/dialog_size_smoke.gd

const SmallWorld = preload("res://tests/small_world.gd")

const KEPT_WORDS: String = "the door north of the fountain is missing"
const DROPPED_WORDS: String = "the well has no water in it"

var failed: bool = false
var app: Node3D

func _initialize() -> void:
	call_deferred("run")

func shape(window: Window) -> PackedStringArray:
	var out := PackedStringArray(["window %s" % window.size])
	for found: Node in window.find_children("*", "Control", true, false):
		var control := found as Control
		if control.is_visible_in_tree():
			out.append("%s %s" % [window.get_path_to(control), control.get_rect()])
	return out

func opened(window: Window, open: Callable) -> PackedStringArray:
	open.call()
	await settle(6)
	var out: PackedStringArray = shape(window)
	window.hide()
	await settle(3)
	return out

func check_twice(words: String, window: Window, open: Callable) -> void:
	var first: PackedStringArray = await opened(window, open)
	var second: PackedStringArray = await opened(window, open)
	print("%s: first %s, second %s" % [words, first[0], second[0]])
	check(first[0] == second[0], "%s has one size at both openings" % words)
	var differ := PackedStringArray()
	for line: String in first:
		if not line in second:
			differ.append(line)
	check(differ.is_empty() and first.size() == second.size(), "%s looks the same at both openings: %s" % [words, "; ".join(differ.slice(0, 4))])

func told(words: String) -> int:
	var found: int = 0
	for kept: Dictionary in app.console.log_entries:
		if str(kept.get("plain", "")).contains(words):
			found += 1
	return found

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
	app.navigator.confirm_room("1", true)
	await settle()
	var share: FindsShare = app.find_children("*", "FindsShare", true, false)[0]
	share.root = OS.get_user_data_dir().path_join("dialog_size_smoke_%d" % Time.get_ticks_usec())
	share.set_picture_mode(FindsShare.PICTURE_NEVER)

	await check_twice("the data collection program", share.dialog, share.open_program)
	await check_twice("the picture question", share.picture_dialog, share.picture_dialog.open)
	share.ask_run_report()
	await settle(3)
	share.report_dialog.hide()
	share.report_dialog.queue_free()
	share.report_dialog = null
	await settle(3)
	share.ask_run_report()
	await settle(6)
	var first: PackedStringArray = shape(share.report_dialog)
	share.report_dialog.hide()
	await settle(3)
	var second: PackedStringArray = await opened(share.report_dialog, share.ask_run_report)
	check(first == second, "the run report question is the same at both openings: %s / %s" % [first[0], second[0]])

	app.session_controller.create_ticket(DROPPED_WORDS)
	await settle(3)
	check(share.dialog.visible and share.held.size() == 1 and share.outbox().is_empty(), "a request typed before the answer waits")
	share.dialog.close()
	await settle(3)
	check(share.held.is_empty() and share.outbox().is_empty(), "a closed program sends nothing")
	check(told("#createticket " + DROPPED_WORDS) == 1, "the dropped request is told with its own text")

	app.session_controller.create_ticket(KEPT_WORDS)
	await settle(3)
	share.dialog.ticks[FindsShare.TICKETS].button_pressed = true
	share.dialog.confirmed.emit()
	share.dialog.hide()
	await settle(3)
	var queued: PackedStringArray = share.outbox()
	check(queued.size() == 1 and FileAccess.get_file_as_string(queued[0]).contains(KEPT_WORDS), "a yes sends the request that waited")
	check(told("#createticket " + KEPT_WORDS) == 0, "and it is not told as dropped")
	end_test(1 if failed else 0)
