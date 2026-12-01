# tier: map
extends "res://tests/test_support.gd"

# Checks the saves made on a thread of their own (TODO P.8): the collector's stores (JsonStore:
# ExitDatabase and ItemDatabase, their own files under user://, FEAT.417) and a profile's knowledge
# (ProfileKnowledge, knowledge.json). For each, at the size of the full map (30,000 rooms): a save
# runs on a thread of its own and costs the main thread little (both costs are printed, the save in
# place's being what every save cost before); the file it writes is byte for byte what a save in
# place writes, what another run wrote into the file since being kept; a change made while a save is
# being written is saved after it; freeing the store or closing the window waits for the save
# under way and writes what is left; and what lets the thread share the entries with the store --
# an entry filed is replaced, never changed in place -- holds for exits, items and knowledge.
#
#   ./run.sh --headless --script tests/save_thread_smoke.gd
#
# Synthetic: no map. Every file is a scratch file in the test's user://, removed at the end, and the
# stores are kept out of the tree, so that nothing saves unless the test says so.

const ROOMS: int = 30000

var failed: bool = false
var files: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func scratch(stem: String) -> String:
	var file: String = "user://save-thread-test-%s-%d.json" % [stem, OS.get_process_id()]
	files.append(file)
	files.append(file + ".tmp")
	if FileAccess.file_exists(file):
		DirAccess.remove_absolute(file)
	return file

func bytes_of(file: String) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(file) if FileAccess.file_exists(file) else PackedByteArray()

## Waits, frame by frame, for a save being written on its own thread to be done.
func written(writer_of: Callable) -> void:
	var frames: int = 0
	while writer_of.call() != null and (writer_of.call() as IoJob).is_alive() and frames < 3000:
		await process_frame
		frames += 1

func exit_store(file: String) -> ExitDatabase:
	var store := ExitDatabase.new()
	# No shipped base: every room is this install's own, saved in `file` (FEAT.417: a store writes only its own file).
	store.path = ""
	store.local_path = file
	for i: int in ROOMS:
		var room: Dictionary = {}
		for direction: String in ["north", "east", "down"]:
			room[direction] = {"description": "A narrow path winds %s from room %d, past old stones and heather." % [direction, i],
				"with": "look " + direction, "at": "2026-09-30"}
		if i % 7 == 0:
			room["east"]["door"] = "gate"
		store.entries["mume:%d" % i] = room
	return store

## The file as another run left it: an entry this one has not, one field this one's entry lacks, and
## a top-level field this client does not know.
func other_run(file: String) -> void:
	var text: String = JSON.stringify({"about": "old words", "schema": 1, "hand": {"kept": true}, "exits": {
		"mume:999999": {"west": {"description": "Written by another run.", "with": "look west", "at": "2026-09-29"}},
		"mume:5": {"up": {"description": "Only the other run looked up.", "with": "look up", "at": "2026-09-29"}},
		"mume:6": {"north": {"description": "Old words.", "with": "look north", "at": "2026-09-01"},
			"note": {"by": "hand"}}}})
	AtomicFile.write_text(file, text)

func run() -> void:
	await exits()
	await knowledge()
	for file: String in files:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)
	print("save_thread_smoke: ", "FAILED" if failed else "passed")
	end_test(1 if failed else 0)

func exits() -> void:
	print("Exits (JsonStore), %d rooms:" % ROOMS)
	var in_place_file: String = scratch("exits-in-place")
	var threaded_file: String = scratch("exits-threaded")
	other_run(in_place_file)
	other_run(threaded_file)
	var in_place: ExitDatabase = exit_store(in_place_file)
	var threaded: ExitDatabase = exit_store(threaded_file)
	threaded.dirty = true

	var started: int = Time.get_ticks_usec()
	var result: Error = in_place.save_file()
	var in_place_ms: float = (Time.get_ticks_usec() - started) / 1000.0
	check(result == OK, "a save in place writes")

	started = Time.get_ticks_usec()
	threaded.save_in_background()
	var threaded_ms: float = (Time.get_ticks_usec() - started) / 1000.0
	check(threaded._writer != null and threaded._writer.is_started(), "a save is written on a thread of its own")
	check(not threaded.dirty, "and the store is no longer waiting to be written")
	print("  main thread: %.1f ms in place (before), %.1f ms for a save on its thread (after); %d bytes" %
		[in_place_ms, threaded_ms, bytes_of(in_place_file).size()])
	check(threaded_ms * 4.0 < in_place_ms, "a save on its thread costs the main thread a fraction of one in place")
	started = Time.get_ticks_usec()
	var deep: Dictionary = in_place.entries.duplicate(true)
	print("  (a deep copy of the entries would have cost %.1f ms of it; %d entries)" % [(Time.get_ticks_usec() - started) / 1000.0, deep.size()])
	await written(func() -> IoJob: return threaded._writer)
	threaded.finish_writing()
	check(threaded._writer == null and threaded.error.is_empty(), "the thread is joined and the save went well")
	check(bytes_of(threaded_file) == bytes_of(in_place_file), "the file is byte for byte what a save in place writes")
	var on_disk: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(threaded_file))
	var stored: Dictionary = on_disk.get("exits", {})
	check(on_disk.get("hand", {}).get("kept") == true, "a field of the file this client does not know is kept")
	check(stored.has("mume:999999") and stored["mume:5"].has("up") and stored["mume:5"].has("north"),
		"what another run wrote is kept")
	check(stored["mume:6"].get("note", {}).get("by") == "hand" and stored["mume:6"]["north"]["at"] == "2026-09-30",
		"and of an entry both have, what only the file had, this run's words winning")
	check(threaded.entries == in_place.entries, "and taken in as a save in place takes it in")

	# The thread writes from a copy of the list of entries and shares the entries themselves, which
	# holds only while an entry filed is replaced and never changed in place.
	var filed: Dictionary = threaded.entries["mume:1"]
	var as_filed: Dictionary = filed.duplicate(true)
	threaded.record("mume:1", "north", "New words for an old exit.", "look north")
	threaded.record("mume:1", "west", "A new exit.", "look west", "door")
	check(filed == as_filed and threaded.entries["mume:1"] != as_filed, "an exit filed is replaced, not changed in place")
	var items := ItemDatabase.new()
	items.record_object("A wooden chest stands here.", "mume:1", "chest", "examine chest", "A chest.")
	var key: String = ItemDatabase.object_key("A wooden chest stands here.")
	var item: Dictionary = items.entries[key]
	var item_as_filed: Dictionary = item.duplicate(true)
	items.saw_object("A wooden chest stands here.", "mume:2")
	items.record_object("A wooden chest stands here.", "mume:3", "wooden", "examine wooden", "A wooden chest.")
	items.record_item("a long sword", "wielded", "sword", "examine sword", "A sword.")
	var sword: Dictionary = items.entries[ItemDatabase.item_key("a long sword")]
	var sword_as_filed: Dictionary = sword.duplicate(true)
	items.record_item("a long sword", "belt", "long", "examine long", "A long sword.")
	check(item == item_as_filed and items.entries[key] != item_as_filed and sword == sword_as_filed,
		"an item filed is replaced, not changed in place")
	items.persist = false
	items.free()

	# A change while the save is being written.
	threaded.save_in_background() # Not dirty: still written, as a save in place would be.
	threaded.record("mume:1000001", "south", "Looked while the save was being written.", "look south")
	check(threaded.dirty, "a change made while a save is being written leaves the store dirty")
	await written(func() -> IoJob: return threaded._writer)
	threaded.finish_writing()
	check(threaded.dirty, "and still waiting to be written when that save is done")
	threaded.save_in_background()
	await written(func() -> IoJob: return threaded._writer)
	threaded.finish_writing()
	check(not threaded.dirty and FileAccess.get_file_as_string(threaded_file).contains("mume:1000001"),
		"the change is saved after it")

	# Closing and freeing wait for the save under way and write what is left.
	threaded.record("mume:1000002", "south", "Looked before the window closed.", "look south")
	threaded.save_in_background()
	threaded.record("mume:1000003", "south", "Looked while the last save was being written.", "look south")
	threaded.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	check(threaded._writer == null and not threaded.dirty, "closing the window joins the save under way and writes what is left")
	check(FileAccess.get_file_as_string(threaded_file).contains("mume:1000003"), "the last change is on disk")
	threaded.record("mume:1000004", "south", "Looked before the store was freed.", "look south")
	threaded.save_in_background()
	threaded.record("mume:1000005", "south", "Looked as the store was freed.", "look south")
	threaded.free()
	var last: String = FileAccess.get_file_as_string(threaded_file)
	check(last.contains("mume:1000004") and last.contains("mume:1000005"), "freeing the store joins the save under way and writes what is left")
	in_place.free()

func knowledge() -> void:
	print("Knowledge (ProfileKnowledge), %d rooms:" % ROOMS)
	var folder: String = "user://save-thread-test-knowledge-%d" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(folder)
	var file: String = folder.path_join(ProfileKnowledge.FILE)
	files.append(file)
	files.append(file + ".tmp")
	if FileAccess.file_exists(file):
		DirAccess.remove_absolute(file)
	var known := ProfileKnowledge.new()
	known.open(folder, true)
	var rooms: Dictionary = known.data["rooms"]
	for i: int in ROOMS:
		rooms["mume:%d" % i] = {"first": 1790000000 + i, "last": 1790500000 + i, "visits": 1 + i % 9, "src": "live" if i % 3 else "offline"}
	for i: int in range(0, ROOMS, 50):
		known.data["exits"]["mume:%d" % i] = {"north": {"found": 1790000000, "src": "live", "evidence": "traversed", "door": "wall", "targets": [str(i + 1)], "fp": ""}}
	known.touch()

	var started: int = Time.get_ticks_usec()
	check(known.flush() == OK, "a flush writes at once")
	var in_place_ms: float = (Time.get_ticks_usec() - started) / 1000.0
	var in_place_bytes: PackedByteArray = bytes_of(file)
	DirAccess.remove_absolute(file)

	known.touch()
	started = Time.get_ticks_usec()
	known.save_in_background()
	var threaded_ms: float = (Time.get_ticks_usec() - started) / 1000.0
	check(known._writer != null and known._writer.is_started(), "a save is written on a thread of its own")
	check(not known.saver.waiting() and not known.dirty, "and the knowledge is no longer waiting to be written")
	print("  main thread: %.1f ms in place (before), %.1f ms for a save on its thread (after); %d bytes" %
		[in_place_ms, threaded_ms, in_place_bytes.size()])
	check(threaded_ms * 4.0 < in_place_ms, "a save on its thread costs the main thread a fraction of one in place")
	await written(func() -> IoJob: return known._writer)
	known.finish_writing()
	check(known._writer == null and known.error.is_empty(), "the thread is joined and the save went well")
	check(bytes_of(file) == in_place_bytes, "the file is byte for byte what a flush writes")

	# The thread writes from a copy of each section and shares the records, which holds only while a
	# record is replaced and never changed in place, and rekey(), which changes them, waits for it.
	var catalogue := MapCatalogue.new()
	catalogue.rooms["7"] = {"room_id": 7, "server_id": "7", "name": "A room", "exits": {}}
	catalogue.rooms["50"] = {"room_id": 50, "server_id": "50", "name": "A cave", "exits": {
		"west": {"flags": ["DOOR"], "door_flags": ["HIDDEN"], "door_name": "slab", "outgoing": ["7"]}}}
	var visit: Dictionary = rooms["mume:7"]
	var visit_as_filed: Dictionary = visit.duplicate(true)
	known.record_visit(catalogue, "7", "live", 1800000000)
	var doors: Dictionary = known.data["exits"]["mume:50"]
	var doors_as_filed: Dictionary = doors.duplicate(true)
	check(known.record_secret(catalogue, "50", "west", "traversed"), "a secret door is recorded")
	check(visit == visit_as_filed and doors == doors_as_filed and known.room("mume:7") != visit_as_filed
		and (known.data["exits"]["mume:50"] as Dictionary).has("west"), "a record is replaced, not changed in place")
	known.save_in_background()
	known.rekey(catalogue)
	check(known._writer == null, "rekey() waits for the save under way before changing records in place")
	known.flush()

	# A change while the save is being written.
	known.touch()
	known.save_in_background()
	(known.data["rooms"] as Dictionary)["mume:1000001"] = {"first": 1, "last": 1, "visits": 1, "src": "live"}
	known.touch()
	await written(func() -> IoJob: return known._writer)
	known.finish_writing()
	check(known.dirty and not FileAccess.get_file_as_string(file).contains("mume:1000001"),
		"a change made while a save is being written is not in it, and leaves the knowledge dirty")
	known.save_in_background()
	await written(func() -> IoJob: return known._writer)
	known.finish_writing()
	check(not known.dirty and FileAccess.get_file_as_string(file).contains("mume:1000001"), "the change is saved after it")

	# Switching profiles, closing and freeing wait for the save under way and write what is left.
	(known.data["rooms"] as Dictionary)["mume:1000002"] = {"first": 2, "last": 2, "visits": 1, "src": "live"}
	known.touch()
	known.save_in_background()
	(known.data["rooms"] as Dictionary)["mume:1000003"] = {"first": 3, "last": 3, "visits": 1, "src": "live"}
	known.touch()
	known.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	check(known._writer == null and not known.dirty and FileAccess.get_file_as_string(file).contains("mume:1000003"),
		"closing the window joins the save under way and writes what is left")
	(known.data["rooms"] as Dictionary)["mume:1000004"] = {"first": 4, "last": 4, "visits": 1, "src": "live"}
	known.touch()
	known.save_in_background()
	(known.data["rooms"] as Dictionary)["mume:1000005"] = {"first": 5, "last": 5, "visits": 1, "src": "live"}
	known.touch()
	known.free()
	var last: String = FileAccess.get_file_as_string(file)
	check(last.contains("mume:1000004") and last.contains("mume:1000005"), "freeing the knowledge joins the save under way and writes what is left")
	var reread := ProfileKnowledge.new()
	reread.open(folder, true)
	check(reread.room_count() == ROOMS + 5, "and it reads back whole")
	reread.free()
	if FileAccess.file_exists(file):
		DirAccess.remove_absolute(file)
	DirAccess.remove_absolute(folder)
