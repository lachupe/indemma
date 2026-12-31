# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

func run() -> void:
	var db := MobDatabase.new()
	db.persist = false
	var said: Array[String] = []
	db.noted.connect(func(text: String, _kind: String) -> void: said.append(text))
	db.room = "100"
	db.record_seen(1, {"name": "a stray dog", "type": "npc"})
	db.record_seen(2, {"name": "a woman", "type": "npc"})
	db.flush_notes()
	check(said.has("Mobs saved: 2 new, 0 updated") and said.has("Seen a stray dog (new; 2 known)"), "two first seen, summed at the save: %s" % [said])
	said.clear()
	db.room = "101"
	db.record_seen(3, {"name": "a woman", "type": "npc"})
	db.room = "102"
	db.record_seen(4, {"name": "a woman", "type": "npc"})
	db.record_examined(MobDatabase.key_of("a stray dog"), "examine dog", "dog", "A thin dog with a matted coat sniffs about.\nA stray dog is in an excellent condition.")
	check(said == ["Examined a stray dog (new; 2 known)"], "a first examine says so at once: %s" % [said])
	said.clear()
	db.flush_notes()
	check(said == ["Updated a woman: 2 rooms", "Mobs saved: 0 new, 1 updated"], "a creature seen in two new rooms: %s" % [said])
	said.clear()
	db.flush_notes()
	check(said.is_empty(), "nothing more while nothing changed")
	db.assign(MobDatabase.key_of("a stray dog"), "wolf")
	check(said == ["Model for a stray dog: wolf (was automatic)"], "a model chosen: %s" % [said])
	db.free()
	places()
	if not failed:
		print("PASS: the mob database's notes: examined, seen, updated, saved, a model chosen, and where they stand")
	end_test(1 if failed else 0)

func places() -> void:
	IoQueue.install(root)
	var hud := Hud.new()
	root.add_child(hud)
	hud.reactions = ReactionRules.shipped()
	var console := ConsolePanel.new()
	hud.attach(console, [])
	hud.reaction_places.console = console
	var db := MobDatabase.new()
	db.persist = false
	db.noted.connect(hud.reaction_places.tell)
	db.room = "100"
	db.record_seen(1, {"name": "a dwarven sergeant", "type": "npc"})
	db.flush_notes()
	db.room = "101"
	db.record_seen(2, {"name": "a dwarven sergeant", "type": "npc"})
	db.flush_notes()
	db.record_examined(MobDatabase.key_of("a dwarven sergeant"), "examine sergeant", "sergeant", "A stout dwarf in polished mail.\nA dwarven sergeant is in an excellent condition.")
	IoQueue.flush_shared()
	var system_log: String = IoQueue.read_text(IoQueue.PLAY_LOG)
	for report: String in ["Seen a dwarven sergeant (new; 1 known)", "Mobs saved: 1 new, 0 updated", "Updated a dwarven sergeant: 1 rooms",
			"Mobs saved: 0 new, 1 updated", "Examined a dwarven sergeant (new; 1 known)"]:
		check(system_log.contains(report), "in the system log: " + report)
		for tab: String in ["main", "log", "info"]:
			check(not "\n".join(console.lines_of(tab)).contains(report), "not in %s: %s" % [tab, report])
	db.assign(MobDatabase.key_of("a dwarven sergeant"), "dwarf")
	check("\n".join(console.lines_of("main")).contains("Model for a dwarven sergeant: dwarf"), "a model the player chose is answered in the Transcript")
	db.free()
	hud.queue_free()
