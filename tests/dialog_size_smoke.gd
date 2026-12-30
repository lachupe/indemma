# tier: fast
extends "res://tests/test_support.gd"

# FIX.2426: a dialog the client opens has the same size and look at its first and its second opening; a map request held
# for the data collection program waits for the answer, and one that is dropped, on any path, is told once with its own
# text, as typed.
#
#   ./run.sh --headless --script tests/dialog_size_smoke.gd

const SmallWorld = preload("res://tests/small_world.gd")

const KEPT_WORDS: String = "the door north of the fountain is missing"
const DROPPED_WORDS: String = "the [b]well[/b] has no [url=x]water[/url]\nin it [lb]\nsee the second line"
const QUEUED_WORDS: String = KEPT_WORDS
const ASKED_WORDS: String = "the baker stands in the wall"
const SLOW_WORDS: String = "the stair goes nowhere"
const REFUSED_WORDS: String = "the sign is blank"
const LOST_WORDS: String = "the bridge is under the river"
const ARRIVED_WORDS: String = "the lamp is in the air"

signal picture_ready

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

func dropped(words: String) -> int:
	return told("#createticket " + words)

func shown(words: String) -> bool:
	for found: Node in app.console.find_children("*", "RichTextLabel", true, false):
		if (found as RichTextLabel).get_parsed_text().contains(words):
			return true
	return false

func slow_picture() -> Image:
	await picture_ready
	return null

func send_out(share: FindsShare) -> String:
	share.batch = share.outbox()
	var id: String = share.batch[0].get_file().get_basename()
	share.batch_requests.assign([id])
	return id

func other_drops(share: FindsShare) -> void:
	var none: Dictionary[String, bool] = DataProgramDialog.all_of(false)
	var all: Dictionary[String, bool] = DataProgramDialog.all_of(true)
	share.set_picture_mode(FindsShare.PICTURE_ASK)
	app.session_controller.create_ticket(ASKED_WORDS)
	await settle(3)
	check(share.asking.size() == 1 and share.picture_dialog.visible, "a request waits on the picture question")
	share.set_shares(none)
	await settle(3)
	check(share.asking.is_empty() and share.outbox().is_empty() and not share.picture_dialog.visible, "sharing off takes both, and the picture question closes")
	share.set_shares(none)
	share.settle_offer()
	await settle(3)
	check(dropped(ASKED_WORDS) == 1, "the request waiting on the picture question is told once")
	check(dropped(QUEUED_WORDS) == 1, "the queued request is told once")

	share.set_shares(all)
	share.set_picture_mode(FindsShare.PICTURE_ALWAYS)
	share.grab = slow_picture
	app.session_controller.create_ticket(SLOW_WORDS)
	share.set_shares(none)
	picture_ready.emit()
	await settle(3)
	check(dropped(SLOW_WORDS) == 1 and share.outbox().is_empty(), "a request waiting on its picture is told once")

	share.set_picture_mode(FindsShare.PICTURE_NEVER)
	share.set_shares(all)
	app.session_controller.create_ticket(REFUSED_WORDS)
	await settle(3)
	var id: String = send_out(share)
	share.took_records(200, {"accepted": [], "duplicate": [], "rejected": [{"id": id, "reason": "too many links"}]})
	await settle(3)
	check(dropped(REFUSED_WORDS) == 1 and told("too many links") == 1, "a refused request is told once, with the reason")

	app.session_controller.create_ticket(LOST_WORDS)
	await settle(3)
	send_out(share)
	share.busy = "records"
	share.set("on_wire", true)
	share.set_shares(none)
	await settle(3)
	check(dropped(LOST_WORDS) == 0, "a request on its way is not told as dropped before the answer")
	share.took_answer(HTTPRequest.RESULT_CANT_CONNECT, 0, PackedStringArray(), PackedByteArray())
	await settle(3)
	check(dropped(LOST_WORDS) == 1, "and is told once when the server does not confirm it")

	share.set_shares(all)
	app.session_controller.create_ticket(ARRIVED_WORDS)
	await settle(3)
	id = send_out(share)
	share.busy = "records"
	share.set("on_wire", true)
	share.set_shares(none)
	share.busy = ""
	share.took_records(200, {"accepted": [id], "duplicate": [], "rejected": []})
	await settle(3)
	check(dropped(ARRIVED_WORDS) == 0 and share.said[-1].contains("sent to the Indemma project"), "one that arrived is told as sent")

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
	share.set_process(false)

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
	check(dropped(DROPPED_WORDS) == 1, "the dropped request is told with its own text")
	check(shown(DROPPED_WORDS), "brackets and lines stand in the transcript as typed")

	app.session_controller.create_ticket(KEPT_WORDS)
	await settle(3)
	share.dialog.ticks[FindsShare.TICKETS].button_pressed = true
	share.dialog.confirmed.emit()
	share.dialog.hide()
	await settle(3)
	var queued: PackedStringArray = share.outbox()
	check(queued.size() == 1 and FileAccess.get_file_as_string(queued[0]).contains(KEPT_WORDS), "a yes sends the request that waited")
	check(dropped(KEPT_WORDS) == 0, "and it is not told as dropped")
	await other_drops(share)
	end_test(1 if failed else 0)
