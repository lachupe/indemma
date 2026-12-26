# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

func run() -> void:
	var folder: String = "user://knowledge-invalid-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var path: String = folder.path_join(ProfileKnowledge.FILE)
	check_eq(DirAccess.make_dir_recursive_absolute(folder), OK, "create a private profile folder")
	var map := MapCatalogue.new()
	check(map.index_room({"room_id": "1", "server_id": "123", "map_position_enu": [0, 0, 0]}), "index the test room")
	var knowledge := ProfileKnowledge.new()
	var damaged: Array[String] = ["{\"rooms\":", "", "[]", "null", "false", "{\"schema\":99}",
		"{\"schema\":null}", "{\"schema\":1.5}", "{\"rooms\":[]}", "{\"zones\":false}"]
	for text: String in damaged:
		check_eq(AtomicFile.write_text(path, text), OK, "write the damaged or unsupported file")
		knowledge.open(folder, true)
		check(not knowledge.persist and path in knowledge.error, "report the file and disable saving for %s" % text)
		knowledge.record_visit(map, "1", "offline")
		check(knowledge.dirty and knowledge.room_count() == 1, "visits still work in memory")
		knowledge.save_in_background()
		knowledge.finish_writing()
		check_eq(FileAccess.get_file_as_bytes(path), text.to_utf8_buffer(), "background save preserves the original bytes")
		knowledge.flush()
		check_eq(FileAccess.get_file_as_bytes(path), text.to_utf8_buffer(), "flush preserves the original bytes")
		knowledge.record_visit(map, "1", "offline")
		check(not knowledge.save_at_exit(), "exit skips the invalid file")
		knowledge.record_visit(map, "1", "offline")
		knowledge.open("", false)
		check_eq(FileAccess.get_file_as_bytes(path), text.to_utf8_buffer(), "exit and switching preserve the original bytes")

	check_eq(DirAccess.remove_absolute(path), OK, "start without a file")
	knowledge.open(folder, true)
	check(knowledge.persist and knowledge.error.is_empty(), "a missing file allows saves")
	knowledge.record_visit(map, "1", "offline")
	knowledge.save_in_background()
	knowledge.finish_writing()
	knowledge.open(folder, true)
	check_eq(TypedRead.int_of(knowledge.room("mume:123"), "visits"), 1, "a new file records the first visit")

	check_eq(JsonFile.write(path, {"rooms": {"mume:123": {"visits": 3}}, "extra": "kept"}), OK, "write schema-less knowledge")
	knowledge.open(folder, true)
	check(knowledge.persist and knowledge.error.is_empty(), "legacy knowledge remains writable")
	knowledge.record_visit(map, "1", "offline")
	check(knowledge.save_at_exit(), "exit writes legacy knowledge")
	knowledge.open(folder, true)
	check_eq(TypedRead.int_of(knowledge.room("mume:123"), "visits"), 4, "legacy visits survive the next save")
	check_eq(knowledge.data.get("extra"), "kept", "unknown fields survive the next save")
	knowledge.free()
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(folder)
	end_test(1 if failed else 0)
