# tier: fast
extends "res://tests/test_support.gd"

class FakeApp extends Node:
	var link := OfflineLink.new()
	var remote_echo: bool = true
	var vitals: CharVitals = null
	var capture: ExamineCapture
	var sent: Array[String] = []
	func send_to_mume(text: String) -> bool:
		sent.append(text)
		if remote_echo:
			capture.command_sent(text)
		return true
	func collecting_changed(_mode: String) -> void:
		pass

const DAY: int = 86400

var failed: bool = false
var app: FakeApp
var collector: Collector
var chars: RoomChars
var db: MobDatabase
var files: Array[String] = []
var now: Array[int] = [1000000000]

func _initialize() -> void:
	call_deferred("run")

func scratch(stem: String) -> String:
	var file: String = "user://mob-look-week-%s-%d.json" % [stem, OS.get_process_id()]
	files.append(file)
	return file

func package(name: String, payload: Variant) -> void:
	app.link.package_received.emit(name, payload)

func tick() -> void:
	collector._process(0.0)

func enter(room_id: int, mob_id: int) -> void:
	enter_named(room_id, mob_id, "a brown bear")

func enter_named(room_id: int, mob_id: int, name: String) -> void:
	chars.apply_set([{"id": mob_id, "name": name, "type": "npc"}])
	package("Room.Info", {"id": room_id, "exits": {}})
	package("MMapper.Room.Contents", {"serverId": room_id, "objects": []})
	collector.rebuild()

func run() -> void:
	chars = RoomChars.new()
	db = MobDatabase.new()
	db.persist = false
	db.path = scratch("mobs")
	db.local_path = scratch("mobs-own")
	db.listen(chars)
	app = FakeApp.new()
	collector = Collector.new(SessionReaders.new().classifier())
	check(collector.mode == Collector.CAREFUL and collector.active(), "The collector is Careful by default")
	collector.set_mode(Collector.DEVELOPER, false)
	collector.exits.persist = false
	collector.items.persist = false
	collector.exits.path = ""
	collector.items.path = ""
	collector.exits.local_path = scratch("exits")
	collector.items.local_path = scratch("items")
	var contexts := Contexts.new()
	contexts.session.link = app.link
	contexts.session._remote_echo = func() -> bool: return app.remote_echo
	contexts.commands._send_to_mume = func(text: String, _echo: bool) -> bool: return app.send_to_mume(text)
	contexts.commands._send_auto = func(text: String, _source: String, _said: String, _echo: bool) -> bool: return app.send_to_mume(text)
	contexts.ui._collecting_changed = app.collecting_changed
	collector.bind_contexts(contexts)
	collector.settle_ms = 0
	collector.interval_ms = 0
	collector.player_quiet_ms = 0
	collector.listen(chars, db, app.link)
	app.capture = collector.capture
	check(db.capture == collector.capture, "The mob database's looks go through the collector's capture")

	db.unix_clock = func() -> int: return now[0]
	check(db.get("unix_clock") != null, "The mob database keeps the time of a look")

	enter(300, 1)
	check(collector.commands() == PackedStringArray(["examine bear"]), "A mob never looked at is asked: %s" % str(collector.commands()))
	tick()
	check(app.sent.size() == 1, "The look went out")
	collector.capture.abort("timeout")
	enter(301, 2)
	check(collector.commands().is_empty(), "A mob whose look timed out is not asked again in the next room: %s" % str(collector.commands()))
	enter(302, 3)
	check(collector.commands().is_empty(), "nor in the one after: %s" % str(collector.commands()))

	var kept: Dictionary = JSON.parse_string(JSON.stringify(db.own_entries))
	var again := MobDatabase.new()
	again.persist = false
	again.path = scratch("mobs2")
	again.local_path = scratch("mobs2-own")
	again.unix_clock = func() -> int: return now[0]
	again.take_in_own(kept)
	check(again.looked_recently("brown bear"), "The time of the look survives a restart")
	again.free()

	db.note_looked("grey wolf")
	now[0] += 6 * DAY
	enter_named(303, 4, "a grey wolf")
	check(collector.commands().is_empty(), "Six days on a mob is still not asked: %s" % str(collector.commands()))
	now[0] += 2 * DAY
	enter_named(304, 5, "a grey wolf")
	check(collector.commands() == PackedStringArray(["examine wolf"]), "Eight days on it is asked again: %s" % str(collector.commands()))

	db.record_examined("grey fox", "examine fox", "fox", "A lean grey fox with yellow eyes, watching you.")
	check(db.looked_recently("grey fox"), "A look by the player counts as well")

	collector.free()
	app.link.free()
	app.free()
	db.free()
	chars.free()
	for file: String in files:
		for leftover: String in [file, file + ".tmp"]:
			if FileAccess.file_exists(leftover):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(leftover))
	print("PASS: a mob looked at, answered or not, is not looked at again by the collector for a week" if not failed else "FAIL: mob look week")
	end_test(1 if failed else 0)
