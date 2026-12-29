# tier: fast
extends "res://tests/test_support.gd"

const MUSIC: String = "res://assets/zones/areas/bree.mp3"

var failed: bool = false

class Gate:
	var open: bool = false

static func hold(gate: Gate) -> void:
	var until: int = Time.get_ticks_msec() + 10000
	while not gate.open and Time.get_ticks_msec() < until:
		WorkerPause.usec(500)

static func hold_writer(gate: Semaphore) -> int:
	gate.wait()
	return 0

func request(id: String) -> Dictionary:
	return {"schema_version": 1, "request_id": id, "created_at": "2026-11-07T10:00:00Z", "description": "move this room",
		"map": {"source": "fixture.xml", "name": "fixture.xml", "sha256": "a".repeat(64)}, "rooms": [], "context": {}}

func text_of(file: String) -> String:
	return FileAccess.get_file_as_string(file) if FileAccess.file_exists(file) else ""

func remove_tree(folder: String) -> void:
	if not DirAccess.dir_exists_absolute(folder):
		return
	for sub: String in DirAccess.get_directories_at(folder):
		remove_tree(folder.path_join(sub))
	for name: String in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(name))
	DirAccess.remove_absolute(folder)

func run() -> void:
	var queue: IoQueue = IoQueue.install(root)
	await process_frame
	queue.flush_and_wait()
	await writers(queue)
	queue.close()
	queue.queue_free()
	await process_frame
	await markers()
	await music()
	print("main_thread_writes_smoke: %s" % ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func writers(queue: IoQueue) -> void:
	var gate := Semaphore.new()
	var held: IoJob = IoQueue.run(hold_writer.bind(gate))

	var unread_before: String = text_of(UnreadLines.PATH)
	UnreadLines.keep("get all", "You cannot carry that much.")
	check(text_of(UnreadLines.PATH) == unread_before, "an unread line is not written by the caller")

	var folder: String = test_path("main-thread-writes-share")
	remove_tree(folder)
	var share := FindsShare.new()
	share.root = folder
	share.shares = DataProgramDialog.all_of(true)
	var outbox: String = folder.path_join("outbox")
	var entry: Dictionary = {"south": {"description": "A road."}}
	check(share.queue_update("exits", "mume:2", entry, "dev"), "an update is queued")
	var update_id: String = FindsShare.content_id("exits", "mume:2", entry)
	var pictured: String = "1".repeat(32)
	var refused: String = "2".repeat(32)
	var picture: Dictionary = {"bytes": PackedByteArray([1, 2, 3]), "width": 1, "height": 1}
	share.file_request(request(pictured), picture)
	share.file_request(request(refused), picture)
	share.save_config()
	check(not DirAccess.dir_exists_absolute(folder), "queueing an update, a request, its picture and the settings writes nothing on the caller's thread")

	var mesh_folder: String = test_path("main-thread-writes-model.glb")
	FileAccess.open(mesh_folder, FileAccess.WRITE).store_string("a model")
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, SphereMesh.new().get_mesh_arrays())
	mesh.resource_path = mesh_folder + "::ArrayMesh_w"
	var disk_file: String = GpuReadback._disk_file(mesh, 0)
	if FileAccess.file_exists(disk_file):
		DirAccess.remove_absolute(disk_file)
	var read: Array = GpuReadback.arrays(mesh, 0)
	check(not disk_file.is_empty() and not FileAccess.file_exists(disk_file), "a mesh read back is not written to the disk by the caller")
	read[Mesh.ARRAY_VERTEX] = PackedVector3Array()

	var record_folder: String = test_path("main-thread-writes-warmup")
	var warmup := ShaderWarmup.new()
	warmup.shipped_path = record_folder + "/shipped.json"
	warmup.walk_path = record_folder + "/walk.json"
	warmup.record_all = true
	warmup.read_kinds()
	warmup.note({"m": "res://made/up.gdshader", "f": 3, "p": Mesh.PRIMITIVE_TRIANGLES, "i": false})
	warmup.save_walk()
	check(not FileAccess.file_exists(warmup.walk_path), "the warm-up's walk file is not written by the caller")

	gate.post()
	await await_until(func() -> bool: return not held.is_alive(), 10.0, "the held writer")
	held.wait_to_finish()
	queue.flush_and_wait()

	check(text_of(UnreadLines.PATH) == unread_before + "get all\tYou cannot carry that much.\n", "the writer adds the unread line")
	var files: Array[String] = share.outbox()
	check_eq(files.size(), 3, "the writer puts every record in the outbox")
	check(FileAccess.file_exists(outbox.path_join(pictured + FindsShare.PICTURE_SUFFIX)) and FileAccess.file_exists(folder.path_join("install.cfg")),
		"and the picture and the settings")
	check(FileAccess.file_exists(disk_file) and FileAccess.file_exists(warmup.walk_path), "and the mesh's arrays and the warm-up's walk file")
	mesh.resource_path = ""
	var later := ArrayMesh.new()
	later.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, SphereMesh.new().get_mesh_arrays())
	later.resource_path = mesh_folder + "::ArrayMesh_w"
	var stored: Array = GpuReadback._from_disk(later, 0)
	check(stored.size() == Mesh.ARRAY_MAX and (stored[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() == later.surface_get_array_len(0),
		"the disk holds the arrays as they were read, whatever the caller did to its copy after")
	later.resource_path = ""

	held = IoQueue.run(hold_writer.bind(gate))
	share.batch = files
	share.batch_requests = [pictured, refused]
	share.took_records(200, {"accepted": [update_id, pictured], "duplicate": [], "rejected": [{"id": refused, "reason": "too long"}]})
	check(files.all(func(path: String) -> bool: return FileAccess.file_exists(path)) and not FileAccess.file_exists(folder.path_join(FindsShare.SENT_FILE)),
		"the Worker's answer removes, moves and writes nothing on the caller's thread")
	check(share.outbox().is_empty() and share.was_sent("update", update_id) and share.was_sent("request", pictured),
		"yet the outbox no longer offers what was settled, and what was taken counts as sent")
	check(share.pictures() == [outbox.path_join(pictured + FindsShare.PICTURE_SUFFIX)], "a taken record's picture waits for its upload, a refused one's does not: %s" % [share.pictures()])
	share.batch = share.pictures()
	share.took_picture(200)
	check(share.pictures().is_empty() and FileAccess.file_exists(outbox.path_join(pictured + FindsShare.PICTURE_SUFFIX)),
		"an uploaded picture is no longer offered, and is not removed by the caller")
	gate.post()
	await await_until(func() -> bool: return not held.is_alive(), 10.0, "the held writer")
	held.wait_to_finish()
	queue.flush_and_wait()

	check(DirAccess.get_files_at(outbox).is_empty(), "the writer empties the outbox: %s" % [DirAccess.get_files_at(outbox)])
	var sent_lines: PackedStringArray = text_of(folder.path_join(FindsShare.SENT_FILE)).split("\n", false)
	check(sent_lines.size() == 2 and "update:" + update_id in sent_lines and "request:" + pictured in sent_lines, "the ids taken are kept: %s" % [sent_lines])
	var rejected: String = folder.path_join("rejected")
	var kept: Variant = JsonFile.read_if_exists(rejected.path_join(refused + ".json"))
	check(kept is Dictionary and str((kept as Dictionary).get("reason", "")) == "too long" and (kept as Dictionary).get("record") is Dictionary
		and FileAccess.file_exists(rejected.path_join(refused + FindsShare.PICTURE_SUFFIX)), "a refused record goes to rejected/ with its reason and its picture")

	share.free()
	warmup.free()
	remove_tree(folder)
	remove_tree(record_folder)
	DirAccess.remove_absolute(disk_file)
	DirAccess.remove_absolute(UnreadLines.PATH)
	if not unread_before.is_empty():
		IoQueue.write_replace(UnreadLines.PATH, unread_before)

func markers() -> void:
	var gate := Gate.new()
	var blockers: Array[int] = []
	for index: int in range(OS.get_processor_count() * 2):
		blockers.append(Workers.start(hold.bind(gate), null, true, "main_thread_writes_smoke blocker"))
	var wait := CompileWait.new()
	wait.begin(Time.get_ticks_msec(), CompileWait.pipelines_asked(), Time.get_ticks_msec(), false, false, CompileWait.Proof.ONE_ROUND)
	check(not wait.through(), "a wait behind a busy pool is not through")
	wait.finish()
	check_eq(wait.markers_out(), 2, "a wait dropped while its markers are queued lets them go: it does not wait for them")
	wait.begin(Time.get_ticks_msec(), CompileWait.pipelines_asked(), Time.get_ticks_msec(), false, false, CompileWait.Proof.ONE_ROUND)
	check_eq(wait.markers_out(), 4, "nor does the next wait")
	wait.finish()
	gate.open = true
	for task: int in blockers:
		Workers.wait(task)
		Workers.forget(task)
	await await_until(func() -> bool:
		wait.through()
		return wait.markers_out() == 0, 10.0, "the markers")
	check_eq(wait.markers_out(), 0, "markers let go are collected once the pool has run them")

func music() -> void:
	if not FileAccess.file_exists(MUSIC):
		print("main_thread_writes_smoke: no %s in this checkout, the music read is not checked" % MUSIC)
		return
	var file: String = ProjectSettings.globalize_path(MUSIC)
	var engine := SoundEngine.new(SoundSettings.new(test_path("main-thread-writes-sound.cfg"), false))
	root.add_child(engine)
	var voices := LoopVoices.new(engine, &"Master", "TestVoices", func(_key: String) -> String: return file)
	engine.add_child(voices)
	voices.fade.want("bree")
	voices.tick(0.1, 1.0, 0.0, true)
	var slot: int = -1
	for index: int in voices.fade.slots.size():
		if voices.fade.slots[index].key == "bree":
			slot = index
	check(slot >= 0 and voices.fade.slots[slot].loading and voices.voices[slot].stream == null and engine.reads.size() == 1,
		"a music file outside the pack is not read in the frame that asks for it")
	await await_until(func() -> bool:
		voices.tick(0.1, 1.0, 0.0, true)
		return engine.reads.is_empty(), 20.0, "the music read")
	check(slot >= 0 and voices.voices[slot].stream is AudioStreamMP3 and not voices.fade.slots[slot].loading, "it plays once a worker has read it")
	engine.queue_free()
	await process_frame
