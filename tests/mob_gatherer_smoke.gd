# tier: fast
extends "res://tests/test_support.gd"

# Checks the collector's mob gatherer (src/runtime/features/collector.gd, once src/session/mob_gatherer.gd):
# whom it looks at, the look that names each creature, and when it holds its tongue. The other
# kinds, and the collector as a whole, are checked by tests/collector_smoke.gd.
#
#   ./run.sh --headless --script tests/mob_gatherer_smoke.gd
#
# Headless, with the explorer replaced by a stand-in that records what would have been sent. No
# MMapper and no MUME are involved, and the mob database is kept out of the tree, so it writes
# nothing anywhere.

## A link that is up and drives when told to; kept out of the tree, it opens no socket.
class FakeApp extends Node:
	var link := OfflineLink.new()
	var remote_echo: bool = true
	var db: MobDatabase
	var sent: Array[String] = []
	func send_to_mume(text: String) -> bool:
		sent.append(text)
		db.command_sent(text)
		return true
	func collecting_changed(_mode: String) -> void:
		pass

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func answer(db: MobDatabase, text: String) -> void:
	db.output_received(text + "\n", "mud", false)
	db.output_received("\n> ", "mud", true)

func run() -> void:
	var chars := RoomChars.new()
	var db := MobDatabase.new()
	db.persist = false
	db.path = "user://gatherer-test-mobs-%d.json" % OS.get_process_id()
	db.listen(chars)
	var app := FakeApp.new()
	app.db = db
	var gatherer := Collector.new(SessionReaders.new().classifier())
	gatherer.exits.persist = false
	gatherer.items.persist = false
	# What the explorer does in setup_link(): the typed contexts, over the stand-in's members.
	var contexts := Contexts.new()
	contexts.session.link = app.link
	contexts.session._remote_echo = func() -> bool: return app.remote_echo
	contexts.commands._send_to_mume = func(text: String, _echo: bool) -> bool: return app.send_to_mume(text)
	contexts.commands._send_auto = func(text: String, _source: String, _said: String, _echo: bool) -> bool: return app.send_to_mume(text)
	contexts.ui._collecting_changed = app.collecting_changed
	gatherer.bind_contexts(contexts)
	gatherer.settle_ms = 0
	gatherer.interval_ms = 0
	gatherer.listen(chars, db)

	chars.apply_set([{"id": 1, "name": "a giant rat", "type": "npc"}, {"id": 2, "name": "*Gandalf*", "type": "neutral"},
		{"id": 3, "name": "a giant rat", "type": "npc"}, {"id": 4, "name": "a grey wolf", "type": "npc"}])
	gatherer._process(0.0)
	check(app.sent.is_empty(), "Nothing is sent while gathering is off")

	gatherer.set_kinds({"mobs": true})
	gatherer.set_mode(Collector.DEVELOPER)
	gatherer._process(0.0)
	check(str(app.sent) == str(["examine 1.rat"]), "The first creature with no description is examined: " + str(app.sent))
	check(db.examining(), "and the mob database waits for the reply")
	gatherer._process(0.0)
	check(app.sent.size() == 1, "Nothing more is sent while a look waits for its reply")
	answer(db, "A big grey rat, its whiskers twitching.\nA giant rat is in an excellent condition.")
	check(str(db.entry("giant rat").get("description", "")) == "A big grey rat, its whiskers twitching.",
		"The reply is filed as the creature's description")
	gatherer._process(0.0)
	check(str(app.sent) == str(["examine 1.rat", "examine wolf"]),
		"The second rat is the same creature, and the player is never looked at, so the wolf is next: " + str(app.sent))
	answer(db, "A lean grey wolf.\nA grey wolf is in an excellent condition.")

	# Each creature is tried once a session, answered or not.
	chars.apply_set([{"id": 9, "name": "a brown bear", "type": "npc"}])
	gatherer._process(0.0)
	check(app.sent.back() == "examine bear", "A new creature is examined")
	gatherer.capture.abort()
	chars.apply_set([{"id": 10, "name": "a brown bear", "type": "npc"}])
	gatherer._process(0.0)
	check(app.sent.back() == "examine bear" and app.sent.size() == 3, "A creature whose look went unanswered is not tried again")

	# Not while anyone is fighting.
	chars.apply_set([{"id": 20, "name": "a snarling orc", "type": "npc", "fighting": "you"}, {"id": 21, "name": "a cave troll", "type": "npc"}])
	gatherer._process(0.0)
	check(app.sent.size() == 3, "Nothing is sent while someone fights the player")
	chars.apply_update({"id": 20, "fighting": null})
	gatherer._process(0.0)
	check(app.sent.back() == "examine orc", "Once the fight is over, looking resumes: " + str(app.sent.back()))
	answer(db, "An ugly orc.\nA snarling orc is in an excellent condition.")

	# Not while MUME has echo off, not while another client drives, not while the link is down.
	chars.apply_set([{"id": 30, "name": "a white horse", "type": "npc"}])
	var before: int = app.sent.size()
	app.remote_echo = false
	gatherer._process(0.0)
	app.remote_echo = true
	app.link.driving = false
	gatherer._process(0.0)
	app.link.driving = true
	app.link.attached = false
	gatherer._process(0.0)
	app.link.attached = true
	check(app.sent.size() == before, "Nothing is sent during a password, from an observer, or with the link down")

	# Only once the room has been quiet for a moment, and not more often than the interval.
	gatherer.settle_ms = 60000
	gatherer.stir()
	gatherer._process(0.0)
	check(app.sent.size() == before, "Nothing is sent before the room has settled")
	gatherer.settle_ms = 0
	gatherer._process(0.0)
	check(app.sent.back() == "examine horse", "then the horse is examined")
	answer(db, "A white horse.\nA white horse is in an excellent condition.")
	gatherer.interval_ms = 60000
	chars.apply_set([{"id": 31, "name": "a black crow", "type": "npc"}])
	gatherer._process(0.0)
	check(app.sent.back() == "examine horse", "and nothing else until the interval has passed")

	# The look names the creature as a target is named, RoomChars.target_for: the small rat is the
	# third answering to "rat" if MUME takes the start of a word, the rat-catcher counted, and the
	# second if it takes only whole words.
	chars.apply_set([{"id": 40, "name": "a giant rat", "type": "npc"}, {"id": 41, "name": "a rat-catcher", "type": "npc"},
		{"id": 42, "name": "a small rat", "type": "npc"}])
	var command: String = Collector.command_for(chars, 42)
	var nth: String = "3" if RoomChars.KEYWORD_PREFIXES else "2"
	check(command == "examine %s.rat" % nth, "The small rat is %s.rat: %s" % [nth, command])
	check(command == "examine " + chars.target_for(42), "the same word a kill would be aimed at")
	check(MobDatabase.match_occupant(chars, ExamineCapture.examine_target(command)) == chars.occupants[42],
		"and the mob database's capture reads it as the same creature")
	check(Collector.command_for(chars, 40) == "examine 1.rat", "The first of several is 1.rat")
	chars.apply_set([{"id": 43, "name": "a giant rat", "type": "npc"}])
	check(Collector.command_for(chars, 43) == "examine rat", "and one on its own needs no number")

	gatherer.set_mode(Collector.DISABLED)
	gatherer.free()
	app.link.free()
	app.free()
	db.free()
	chars.free()
	print("PASS: gathering examines creatures with no description, once each, only when the room is quiet" if not failed else "FAIL: gathering")
	end_test(1 if failed else 0)
