# tier: fast
extends "res://tests/test_support.gd"

# FEAT.417, ADR 0175: the client never writes a tracked file. A play store reads its shipped file as a read-only base
# and keeps what this install learns in its own file (user://play/<store>.json), only those entries, laid over the base
# when it is read; each entry saved is told once (`learned`), and FindsShare queues it as one `update` record, only in
# the data program. Checked for the exit store (JsonStore, as the item store) and the mob database, whose own parts are
# seen, examined and model (a model cleared by hand travels as null). What the Worker took is kept in the share's sent.txt
# by its content id, and is never queued again by this machine, after a restart and on another day too.
#
#   ./run.sh --headless --script tests/play_updates_smoke.gd
#
# Synthetic: every file is a scratch file in the test's user://, removed at the end.

var failed: bool = false
var folder: String = "user://play-updates-smoke-%d" % OS.get_process_id()
var told: Array[Array] = []

func _initialize() -> void:
	call_deferred("run")

func file(name: String) -> String:
	return folder.path_join(name)

func bytes_of(path: String) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(path) if FileAccess.file_exists(path) else PackedByteArray()

func run() -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	exits()
	mobs()
	share()
	await a_save_is_not_felt()
	remove(folder)
	print("play_updates_smoke: ", "FAILED" if failed else "passed")
	end_test(1 if failed else 0)

func remove(path: String) -> void:
	var dir: DirAccess = DirAccess.open(path)
	if dir == null:
		return
	for name: String in dir.get_files():
		DirAccess.remove_absolute(path.path_join(name))
	for name: String in dir.get_directories():
		remove(path.path_join(name))
	DirAccess.remove_absolute(path)

func a_save_is_not_felt() -> void:
	var queue: IoQueue = IoQueue.install(root)
	await process_frame
	var outbox: FindsShare = FindsShare.new()
	outbox.root = file("share-felt")
	outbox.shares = DataProgramDialog.all_of(true)
	var from: int = Time.get_ticks_usec()
	var manifest: Variant = JsonFile.read_if_exists(FindsShare.WORLD_MANIFEST)
	var one_read: int = Time.get_ticks_usec() - from
	from = Time.get_ticks_usec()
	for number: int in 20:
		outbox.queue_update("exits", "mume:%d" % number, {"south": {"description": "Road %d." % number}}, "dev")
	var twenty: int = Time.get_ticks_usec() - from
	check(not manifest is Dictionary or twenty < one_read * 3, "twenty updates do not read the world's manifest twenty times: %d us, one read %d us" % [twenty, one_read])
	var db := MobDatabase.new()
	db.persist = false
	db.local_path = file("play/mobs-felt.json")
	check(db.load_file(), "the shipped creatures are read")
	for number: int in 62:
		db.record_seen(number, {"id": number, "name": "a stand-in beast %d" % number, "type": "npc"})
	db.save_file()
	outbox.listen_store("mobs", db.learned, func() -> String: return db.base_version)
	for number: int in 8:
		db.record_seen(100 + number, {"id": 100 + number, "name": "a stand-in bird %d" % number, "type": "npc"})
	db.save_in_background()
	queue.flush_and_wait()
	from = Time.get_ticks_usec()
	db.finish_writing()
	var took: float = (Time.get_ticks_usec() - from) / 1000.0
	from = Time.get_ticks_usec()
	db.reindex()
	print("MEASURED save: finishing one with 70 own creatures, 8 of them new, held the main thread %.2f ms; one full pass over the names %.2f ms; one read of the manifest %.2f ms%s" % [
		took, (Time.get_ticks_usec() - from) / 1000.0, one_read / 1000.0, " (WARNING: over 8 ms)" if took > 8.0 else ""])
	db.free()
	outbox.free()
	queue.flush_and_wait()
	queue.close()
	queue.queue_free()
	await process_frame

func exit_store() -> ExitDatabase:
	var store := ExitDatabase.new()
	store.persist = false
	store.local_path = file("play/exits.json")
	store.learned.connect(func(key: String, entry: Dictionary) -> void: told.append(["exits", key, entry]))
	return store

func exits() -> void:
	var base: String = file("exits-base.json")
	AtomicFile.write_text(base, JSON.stringify({"about": "shipped", "schema": 1, "version": "playdata-2026.12.01-1", "exits": {
		"mume:1": {"north": {"description": "A gate.", "with": "look north", "at": "2026-10-01"}}}}))
	var shipped: PackedByteArray = bytes_of(base)
	var store: ExitDatabase = exit_store()
	check(store.load_file(base) and store.filed_exit("mume:1", "north").get("description") == "A gate.", "the shipped exits are read")
	check(store.base_version == "playdata-2026.12.01-1" and store.own_entries.is_empty(), "the base's version, nothing of this install's yet")
	store.record("mume:2", "south", "A road runs south.", "look south")
	store.record("mume:1", "east", "A wall.", "look east")
	check(told.is_empty(), "nothing is told before it is saved")
	check(store.save_file() == OK, "the save is written")
	check(bytes_of(base) == shipped, "the shipped file is untouched")
	var mine: Variant = JSON.parse_string(FileAccess.get_file_as_string(file("play/exits.json")))
	var own: Dictionary = (mine as Dictionary).get("exits", {}) if mine is Dictionary else {}
	check(own.keys().size() == 2 and own.has("mume:1") and own.has("mume:2") and str((mine as Dictionary).get("base_version")) == "playdata-2026.12.01-1",
		"the own file holds only the two rooms this install filed, and the base's version: %s" % [own.keys()])
	check(told.size() == 2 and told.all(func(item: Array) -> bool: return item[0] == "exits"), "each saved room is told once: %d" % told.size())
	check(store.save_file() == OK and told.size() == 2, "a save with nothing new tells nothing")
	store.free()
	var again: ExitDatabase = exit_store()
	check(again.load_file(base), "read again")
	check(again.filed_exit("mume:1", "north").get("description") == "A gate." and again.filed_exit("mume:1", "east").get("description") == "A wall."
		and again.filed_exit("mume:2", "south").get("description") == "A road runs south.",
		"after a restart the own rooms lie over the shipped ones, which stay")
	check(again.own_entries.keys().size() == 2, "and only they are this install's")
	again.free()
	# A newer shipped file holds one of them (a reviewed update landed; its day stamp differs): the own file drops it.
	var newer: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(base))
	newer["version"] = "playdata-2026.12.08-1"
	newer["exits"]["mume:2"] = {"south": {"description": "A road runs south.", "with": "look south", "at": "2026-12-01"}}
	AtomicFile.write_text(base, JSON.stringify(newer))
	var updated: ExitDatabase = exit_store()
	check(updated.load_file(base) and updated.own_entries.keys() == ["mume:1"] and updated.dirty,
		"over a newer shipped file, what it already holds leaves the own file: %s" % [updated.own_entries.keys()])
	check(updated.filed_exit("mume:2", "south").get("description") == "A road runs south." and updated.filed_exit("mume:1", "east").get("description") == "A wall.",
		"and nothing is lost to the view")
	check(updated.save_file() == OK and not ((JSON.parse_string(FileAccess.get_file_as_string(file("play/exits.json"))) as Dictionary)["exits"] as Dictionary).has("mume:2"),
		"the own file is written without it")
	updated.free()
	told.clear()

func mobs() -> void:
	# Names no real creature has: a body made for one (data/mobs/made_for.json) would stand over the hand's choice.
	var base: String = file("mobs-base.json")
	AtomicFile.write_text(base, JSON.stringify({"about": "shipped", "schema": 2, "sources": {}, "mobs": {
		"stand-in orc": {"names": ["stand-in orc"], "room": ["An orc is here."], "sources": {"wiki": [{"level": 5}]},
			"model": {"by": "hand", "archetype": "orc", "at": "2026-10-01"}},
		"stand-in wolf": {"names": ["stand-in wolf"], "room": ["A wolf is here."], "sources": {}}}}))
	var shipped: PackedByteArray = bytes_of(base)
	var db := MobDatabase.new()
	db.persist = false
	db.local_path = file("play/mobs.json")
	db.learned.connect(func(key: String, entry: Dictionary) -> void: told.append(["mobs", key, entry]))
	check(db.load_file(base) and db.base_version == JsonStore.BASE_DEV, "the shipped mobs are read; no version means dev")
	check(str(db.assignment("stand-in orc").get("archetype")) == "orc", "the shipped model stands")
	db.assign("stand-in wolf", "wolf")
	db.unassign("stand-in orc")
	check(db.save_file() == OK and bytes_of(base) == shipped, "saved, and the shipped file is untouched")
	var mine: Variant = JSON.parse_string(FileAccess.get_file_as_string(file("play/mobs.json")))
	var own: Dictionary = (mine as Dictionary).get("mobs", {}) if mine is Dictionary else {}
	check(own.keys().size() == 2 and (own.get("stand-in wolf", {}) as Dictionary).get("model") is Dictionary and not (own.get("stand-in wolf", {}) as Dictionary).has("names"),
		"the own file holds only the parts this install set: %s" % [own])
	check((own.get("stand-in orc", {}) as Dictionary).has("model") and (own["stand-in orc"] as Dictionary)["model"] == null,
		"a shipped model cleared by hand is kept as null: %s" % [own.get("stand-in orc")])
	check(told.size() == 2, "both told once: %d" % told.size())
	db.free()
	var again := MobDatabase.new()
	again.persist = false
	again.local_path = file("play/mobs.json")
	check(again.load_file(base), "read again")
	check(again.assignment("stand-in orc").is_empty() and str(again.assignment("stand-in wolf").get("archetype")) == "wolf",
		"after a restart the hand's choices stand over the shipped file")
	again.free()
	# A newer shipped file gives the wolf that model: the own file drops the wolf, keeps the orc's cleared model.
	var newer: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(base))
	newer["mobs"]["stand-in wolf"]["model"] = {"by": "hand", "archetype": "wolf", "at": "2026-12-01"}
	AtomicFile.write_text(base, JSON.stringify(newer))
	var updated := MobDatabase.new()
	updated.persist = false
	updated.local_path = file("play/mobs.json")
	check(updated.load_file(base) and updated.own_entries.keys() == ["stand-in orc"] and updated.dirty,
		"over a newer shipped file, a creature it already holds leaves the own file: %s" % [updated.own_entries.keys()])
	updated.free()
	told.clear()

func share() -> void:
	var outbox: FindsShare = FindsShare.new()
	outbox.root = file("share")
	outbox.shares = DataProgramDialog.all_of(false)
	check(not outbox.queue_update("exits", "mume:2", {"south": {"description": "A road."}}, "dev"), "out of the program nothing is queued")
	check(outbox.outbox().is_empty(), "and the outbox stays empty")
	outbox.shares = DataProgramDialog.all_of(true)
	var entry: Dictionary = {"south": {"description": "A road.", "with": "look south"}}
	check(outbox.queue_update("exits", "mume:2", entry, "dev") and outbox.queue_update("exits", "mume:2", entry, "dev"), "in it, queued")
	var files: Array[String] = outbox.outbox()
	check(files.size() == 1, "the same entry twice is one record: %d" % files.size())
	var record: Variant = JsonFile.read(files[0]) if not files.is_empty() else null
	var payload: Dictionary = (record as Dictionary).get("payload", {}) if record is Dictionary else {}
	check(record is Dictionary and str((record as Dictionary)["kind"]) == "update" and str((record as Dictionary)["id"]).length() == 32
		and str((record as Dictionary)["character"]).is_empty(), "an update record, its id the content's, no character name: %s" % [record])
	check(payload.get("store") == "exits" and payload.get("key") == "mume:2" and payload.get("entry") == entry and payload.get("base_version") == "dev",
		"the payload is the store, the key, the entry and the base's version")
	outbox.queue_update("exits", "mume:2", {"south": {"description": "A wide road."}}, "dev")
	check(outbox.outbox().size() == 2, "a later change is a record of its own")
	check(FindsShare.content_id("exits", "mume:2", {"south": {"description": "A road.", "at": "2026-11-29"}})
		== FindsShare.content_id("exits", "mume:2", {"south": {"description": "A road.", "at": "2026-12-03"}}),
		"the same knowledge seen on another day, or by another install, has the same id")
	# The Worker takes the first (accepted) and already held the second (duplicate): both are this machine's sent ids.
	var ids: Array[String] = []
	for path: String in outbox.outbox():
		ids.append(path.get_file().get_basename())
	outbox.batch = outbox.outbox()
	outbox.took_records(200, {"accepted": [ids[0]], "duplicate": [ids[1]], "rejected": []})
	check(outbox.outbox().is_empty() and outbox.was_sent("update", ids[0]) and outbox.was_sent("update", ids[1]),
		"what the Worker took leaves the outbox and is kept as sent")
	var sent_lines: PackedStringArray = FileAccess.get_file_as_string(file("share/sent.txt")).split("\n", false)
	check(sent_lines.size() == 2 and sent_lines[0] == "update:" + ids[0], "one line each in sent.txt: %s" % [sent_lines])
	check(not outbox.queue_update("exits", "mume:2", entry, "dev") and outbox.outbox().is_empty(),
		"the same entry learned again is not queued again")
	outbox.free()
	var later: FindsShare = FindsShare.new()
	later.root = file("share")
	later.shares = DataProgramDialog.all_of(true)
	check(not later.queue_update("exits", "mume:2", {"south": {"description": "A road.", "with": "look south", "at": "2027-01-01"}}, "dev"),
		"after a restart, on another day, still not sent again")
	check(later.queue_update("exits", "mume:3", entry, "dev"), "while a new one is")
	later.free()

