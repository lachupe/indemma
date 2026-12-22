# tier: fast
extends "res://tests/test_support.gd"

# What the mob database says in the client's log (the user, 2026-10-11: "What was that? Why 981?", "I think i need a
# log entry for stuff the automatic examination is doing"), synthetic, no file written:
#   - a first examine: "Examined a stray dog (new; N known)";
#   - a creature seen for the first time and one seen in a new room are summed at the save: "Seen ...", "Updated ...:
#     2 rooms", then "Mobs saved: 1 new, 1 updated" (MobDatabase.flush_notes(), which log_write() calls);
#   - a model chosen by hand: "Model for ...: wolf (was automatic)".
#
#   ./run.sh --headless --script tests/mob_notes_smoke.gd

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
	db.record_examined(MobDatabase.key_of("a stray dog"), "examine dog", "dog", "A thin dog with a matted coat sniffs about.")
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
	if not failed:
		print("PASS: the mob database's notes: examined, seen, updated, saved, a model chosen")
	end_test(1 if failed else 0)
