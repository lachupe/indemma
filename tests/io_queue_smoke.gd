# tier: fast
extends "res://tests/test_support.gd"

# The game's one writer of files in play (IoQueue, TODO P.18; the user, 2026-10-11: "move every write during play off
# the main thread: one writer thread, batched logs, and the databases saved at most once a minute or at quiet
# moments"):
#   (a) a write made in play goes to the writer: appends wait for their batch and become one write, a replace makes
#       the replace before it pointless, an in-order call comes after the lines before it, and all of it is on disk
#       after flush_and_wait();
#   (b) the writer is not the main thread: a job waiting for a signal holds no frame, and runs on another thread;
#   (c) a database (JsonStore) with two changes in the save window saves once, at DB_SAVE_INTERVAL_MS after the
#       first, or sooner at a quiet moment (idle), not within QUIET_SAVE_GAP_MS of its last save, and saves what is
#       left when it is freed (the game quitting);
#   (d) closing the writer writes what waits, and after it a write goes to disk at once;
#   (e) quitting writes each store once (FIX.190): the close request writes a store with a change, a store without
#       one writes nothing, and freeing it after writes again only what changed since; the quit's log (QuitClock)
#       names a store "written" only when it was, and marks the end of an object's free (QuitClock.mark_freed(): the
#       2.5 s of frees no mark named in the user's quit of 2026-10-16);
#   (f) a quit that ends without the free (QuitExit): save_all() writes what a store would write as it is freed, once,
#       so the free after writes nothing; the stores are found in SavedStore's registry (not by has_method), and every
#       source whose _notification writes at NOTIFICATION_PREDELETE owns a SavedStore with a save_at_exit() for it; headless (the tests) the free is kept unless asked;
#   (g) and it waits for an engine pipeline cache being written (FIX.190 follow-up): a whole file (its header's data
#       size and its length agree) is not waited for, an old one is not looked at, one cut short that grows is waited
#       for until whole, and one that has stopped growing is given up after the still time; one longer than its
#       header names (Godot's save that named less than it held, FEAT.154) is not waited for and is cut to the
#       header's size at the quit (QuitExit.mend_pipeline_caches()), whole and short ones left alone.
#
#   ./run.sh --headless --script tests/io_queue_smoke.gd
#
# Synthetic: no map. Every file is a scratch file in the test's user://, removed at the end.

var failed: bool = false
var files: Array[String] = []

## A store that tells which of its writes went through (JsonStore.log_write(), called for each).
class CountingStore extends JsonStore:
	var writes: Array[String] = []
	func log_write(written_to: String) -> void:
		writes.append(written_to.get_file())

static func hold_job(release_job: Semaphore, result: int) -> int:
	var deadline: int = Time.get_ticks_msec() + 5000
	while not release_job.try_wait():
		if Time.get_ticks_msec() >= deadline:
			return -1
		OS.delay_msec(1)
	return result

func scratch(stem: String) -> String:
	var file: String = "user://io-queue-test-%s-%d.txt" % [stem, OS.get_process_id()]
	files.append(file)
	files.append(file + ".tmp")
	if FileAccess.file_exists(file):
		DirAccess.remove_absolute(file)
	return file

## A file in the engine's pipeline cache shape: the header naming `size` bytes of data, and `written` of them.
func write_cache(path: String, size: int, written: int) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_32(869)
	file.store_32(size)
	file.store_64(0x53e1df28)
	var rest := PackedByteArray()
	rest.resize(QuitExit.CACHE_HEADER_BYTES - 16 + written)
	file.store_buffer(rest)

func text_of(file: String) -> String:
	return FileAccess.get_file_as_string(file) if FileAccess.file_exists(file) else ""

class LeavingQueue extends IoQueue:
	var target: String
	var before_join: String

	func begin() -> void:
		_thread = Thread.new()
		_thread.start(_drain_and_append)

	func _drain_and_append() -> void:
		_run()
		IoQueue.append(target, "last\n")
		before_join = FileAccess.get_file_as_string(target)


func late_append() -> void:
	var queue := LeavingQueue.new()
	queue.target = scratch("tail")
	Engine.set_meta(IoQueue.SHARED, queue)
	queue.begin()
	IoQueue.append(queue.target, "first\n")
	queue.close()
	check_eq(queue.before_join, "first\nlast\n", "once the writer exits, a submitter writes immediately without racing a second drain")
	check_eq(text_of(queue.target), queue.before_join, "joining leaves no detached writes")
	queue.free()


func distinct_temporary_files() -> void:
	var folder: String = test_path("write-race")
	DirAccess.make_dir_recursive_absolute(folder)
	var path: String = folder.path_join("file")
	check_eq(AtomicFile.write_text(path + ".tmp", "neighbor"), OK, "another writer owns the neighboring file")
	var first: String = "rûn".repeat(8192)
	var second: String = "船".repeat(8192)
	var gate := Semaphore.new()
	var a := Thread.new()
	var b := Thread.new()
	a.start(write_after.bind(gate, path, first))
	b.start(write_after.bind(gate, path, second))
	gate.post()
	gate.post()
	check_eq(a.wait_to_finish(), OK, "first writer replaces the target")
	check_eq(b.wait_to_finish(), OK, "second writer replaces the target")
	check(text_of(path) in [first, second], "concurrent replacements leave one whole UTF-8 payload")
	check_eq(text_of(path + ".tmp"), "neighbor", "the neighboring temporary file belongs to neither writer")
	if OS.get_name() == "Linux":
		var parent := DirAccess.open(folder)
		var stage: String = ProjectSettings.globalize_path(AtomicFile.staging_path(path))
		check_eq(parent.create_link(ProjectSettings.globalize_path(path + ".tmp"), stage), OK, "stage is a link")
		check(AtomicFile.write_text(path, "unexpected") != OK and text_of(path + ".tmp") == "neighbor",
			"the writer refuses a linked stage without following it")
		DirAccess.remove_absolute(stage)
	var blocked: String = folder.path_join("occupied")
	DirAccess.make_dir_recursive_absolute(blocked)
	var kept: String = blocked.path_join("kept")
	check_eq(AtomicFile.write_text(kept, "original"), OK, "make a nonempty directory at the destination")
	check(AtomicFile.write_text(blocked, "replacement") != OK, "a failed rename reports the failure")
	check_eq(text_of(kept), "original", "a failed rename preserves the destination")
	check_eq(DirAccess.get_files_at(folder).size(), 2, "successful and failed replacements clean up their temporary files")


static func write_after(gate: Semaphore, path: String, payload: String) -> Error:
	gate.wait()
	return AtomicFile.write_text(path, payload)


func run() -> void:
	distinct_temporary_files()
	check(IoQueue.shared() == null, "no writer before one is installed")
	var direct: String = scratch("direct")
	IoQueue.append(direct, "at once\n")
	check(text_of(direct) == "at once\n", "without a writer an append is written at once, as before")

	var queue: IoQueue = IoQueue.install(root)
	await process_frame
	check(IoQueue.shared() == queue and queue.is_inside_tree(), "the writer is installed under the root")
	queue.flush_and_wait()

	# (a) Batched appends, superseded replaces, ordered calls.
	var log_file: String = scratch("log")
	var writes: int = queue.writes_made
	IoQueue.append(log_file, "one\n")
	IoQueue.append(log_file, "two\n")
	check(not FileAccess.file_exists(log_file) and queue.pending(), "an append waits for its batch (LOG_FLUSH_MS)")
	var whole: String = scratch("whole")
	IoQueue.replace(whole, "first")
	IoQueue.replace(whole, "second")
	var seen: Array[String] = []
	IoQueue.in_order(func() -> void: seen.append(FileAccess.get_file_as_string(log_file)))
	IoQueue.append(log_file, "three\n")
	queue.flush_and_wait()
	check(not queue.pending(), "flush_and_wait() leaves nothing waiting")
	check(text_of(log_file) == "one\ntwo\nthree\n", "the appends are on disk in order after flush_and_wait()")
	check(text_of(whole) == "second" and not FileAccess.file_exists(whole + ".tmp"), "a replace is written whole, the later one winning")
	check(seen == ["one\ntwo\n"], "a call in order sees the lines given before it and not those after")
	check(queue.writes_made - writes == 3, "two appends before the call made one write, two replaces one (%d writes)" % (queue.writes_made - writes))

	# (b) The writer is not the main thread.
	var release_slow := Semaphore.new()
	var slow_thread: Array[int] = []
	var started_usec: int = Time.get_ticks_usec()
	var slow: IoJob = IoQueue.run(func() -> int:
		slow_thread.append(OS.get_thread_caller_id())
		return hold_job(release_slow, 7))
	var submit_ms: float = (Time.get_ticks_usec() - started_usec) / 1000.0
	var frames: int = 0
	while slow.is_alive() and frames < 3:
		await process_frame
		frames += 1
	var frames_ms: float = (Time.get_ticks_usec() - started_usec) / 1000.0
	timing_check(submit_ms < 50.0, "handing over a slow job takes %.1f ms" % submit_ms)
	check(frames == 3 and slow.is_alive(), "three frames passed while the job was held")
	release_slow.post()
	timing_check(frames_ms < 350.0, "three frames took %.0f ms" % frames_ms)
	check(slow.wait_to_finish() == 7, "the job's answer comes back")
	check(slow_thread.size() == 1 and slow_thread[0] != OS.get_main_thread_id(), "the job ran on the writer's thread, not the main thread")

	var busy_path: String = scratch("busy-db")
	var fast_path: String = scratch("fast-read")
	var idle_path: String = scratch("idle-read")
	var release_busy := Semaphore.new()
	var busy_job: IoJob = IoQueue.run(func() -> int:
		return hold_job(release_busy, 1), busy_path)
	IoQueue.replace(fast_path, "from-memory")
	var read_began: int = Time.get_ticks_usec()
	var fast_exists: bool = IoQueue.has_file(fast_path)
	var fast_text: String = IoQueue.read_text(fast_path)
	IoQueue.settle(idle_path)
	var read_ms: float = (Time.get_ticks_usec() - read_began) / 1000.0
	check(fast_exists and fast_text == "from-memory" and busy_job.is_alive(), "read and settle finish before the busy path")
	release_busy.post()
	timing_check(read_ms < 100.0,
		"path-scoped read_text and settle do not wait on unrelated slow jobs (%.1f ms)" % read_ms)
	check(busy_job.wait_to_finish() == 1, "the slow job finishes on its own")
	queue.flush_and_wait()

	# (c) A database's saves: two changes in the window make one save; a quiet moment saves sooner; freeing saves.
	var db_file: String = scratch("db").get_basename() + ".json"
	files.append(db_file)
	files.append(db_file + ".tmp")
	var store := JsonStore.new()
	store.local_path = db_file
	store.about = "io_queue_smoke"
	store.entries["a"] = {"x": 1}
	store.touch("a")
	var due: int = store.saver.due_ms
	check(due - Time.get_ticks_msec() > IoQueue.DB_SAVE_INTERVAL_MS - 1000, "a change is saved DB_SAVE_INTERVAL_MS after it")
	store.entries["b"] = {"x": 2}
	store.touch("b")
	check(store.saver.due_ms == due, "a second change in the window does not move the save")
	queue.pretend_idle(0)
	store.process_frame_work(0.0)
	check(store._writer == null and store.dirty, "nothing is saved before its time while the player is busy")
	var calls: int = queue.calls_done
	store.saver.due_ms = Time.get_ticks_msec() # the minute has passed
	store.process_frame_work(0.0)
	check(store._writer != null and not store.dirty, "the save starts once the minute is up")
	store.process_frame_work(0.0)
	store.finish_writing()
	store.process_frame_work(0.0)
	queue.flush_and_wait()
	check(queue.calls_done - calls == 1, "two changes in the window were one save on the writer (%d)" % (queue.calls_done - calls))
	var saved: Variant = JSON.parse_string(text_of(db_file))
	check(saved is Dictionary and ((saved as Dictionary).get("entries", {}) as Dictionary).has("a")
		and ((saved as Dictionary).get("entries", {}) as Dictionary).has("b"), "the save holds both changes")

	store.entries["c"] = {"x": 3}
	store.touch("c")
	queue.pretend_idle(IoQueue.IDLE_QUIET_MS + 100)
	store.process_frame_work(0.0)
	check(store._writer == null, "a quiet moment does not save within QUIET_SAVE_GAP_MS of the last save")
	store.saver.saved_ms = Time.get_ticks_msec() - IoQueue.QUIET_SAVE_GAP_MS - 100
	store.process_frame_work(0.0)
	check(store._writer != null, "a quiet moment (no input for IDLE_QUIET_MS) saves before the minute is up")
	store.finish_writing()
	queue.pretend_idle(0)

	store.entries["d"] = {"x": 4}
	store.touch("d")
	store.free() # The game quitting frees it: what is left is saved at once.
	saved = JSON.parse_string(text_of(db_file))
	check(saved is Dictionary and ((saved as Dictionary).get("entries", {}) as Dictionary).has("d"), "a store freed saves what is left")

	var last: String = scratch("last")
	IoQueue.append(last, "waiting\n")
	queue.close()
	check(text_of(last) == "waiting\n", "closing the writer writes what waits")
	check(IoQueue.shared() == null, "a closed writer is no longer shared")
	IoQueue.append(last, "after\n")
	check(text_of(last) == "waiting\nafter\n", "after closing, a write goes to disk at once")
	queue.queue_free()
	await process_frame
	late_append()

	# (e) Quitting: the close request, then the tree freeing the stores (FIX.190).
	var quit_writes: Array[String] = []
	var quit_stores: Array[CountingStore] = []
	for stem: String in ["changed", "clean", "late"]:
		var quit_file: String = scratch("quit-" + stem).get_basename() + ".json"
		files.append(quit_file)
		files.append(quit_file + ".tmp")
		var quit_store := CountingStore.new()
		quit_store.writes = quit_writes
		quit_store.local_path = quit_file
		quit_store.about = "io_queue_smoke"
		quit_store.entries["a"] = {"x": 1}
		quit_stores.append(quit_store)
	quit_stores[0].touch("a")
	quit_stores[2].touch("a")
	QuitClock.start("io_queue_smoke close request")
	for quit_store: CountingStore in quit_stores:
		quit_store.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	var changed_name: String = quit_stores[0].local_path.get_file()
	var clean_name: String = quit_stores[1].local_path.get_file()
	var late_name: String = quit_stores[2].local_path.get_file()
	check(quit_writes == [changed_name, late_name], "the close request writes each store with a change, and not the one without: %s" % [quit_writes])
	quit_stores[2].entries["b"] = {"x": 2}
	quit_stores[2].touch("b")
	var late_file: String = quit_stores[2].local_path
	for quit_store: CountingStore in quit_stores:
		quit_store.free()
	check(quit_writes == [changed_name, late_name, late_name],
		"freed after, a store the close request wrote is not written again; one changed since is: %s" % [quit_writes])
	saved = JSON.parse_string(text_of(late_file))
	check(saved is Dictionary and ((saved as Dictionary).get("entries", {}) as Dictionary).has("b"), "and its late change is on disk")
	var steps: PackedStringArray = QuitClock.steps()
	check(steps.count(changed_name + " written") == 1 and steps.count(late_name + " written") == 2
		and steps.count(clean_name + " written") == 0 and steps.count(clean_name + ": nothing to write") == 1 and steps.size() == 4,
		"the quit's log names a store written only when it was: %s" % [steps])
	var freed_owner := Node.new()
	freed_owner.add_child(Node.new())
	QuitClock.mark_freed(freed_owner, "io_queue_smoke owner freed")
	check(not QuitClock.steps().has("io_queue_smoke owner freed"), "an object's free is not marked before it is freed")
	freed_owner.free()
	check(QuitClock.steps().count("io_queue_smoke owner freed") == 1, "and is marked once when it is: %s" % [QuitClock.steps()])
	QuitClock.reset()

	# (f) The quit without the free (FIX.190, QuitExit).
	check(not QuitExit.wanted() or OS.get_environment("INDEMMA_FAST_EXIT") == "1", "headless, the quit keeps the free")
	var exit_writes: Array[String] = []
	var holder := Node.new()
	var nested := Node.new()
	holder.add_child(nested)
	var exit_store := CountingStore.new()
	exit_store.writes = exit_writes
	exit_store.local_path = scratch("quit-exit").get_basename() + ".json"
	files.append(exit_store.local_path)
	files.append(exit_store.local_path + ".tmp")
	exit_store.about = "io_queue_smoke"
	exit_store.entries["a"] = {"x": 1}
	nested.add_child(exit_store)
	exit_store.touch("a")
	check(QuitExit.save_all(holder) == 1, "save_all() asks the store deep in the tree")
	check(exit_writes.size() == 1 and FileAccess.file_exists(exit_store.local_path), "and it writes its change: %s" % [exit_writes])
	QuitExit.save_all(holder)
	holder.free()
	check(exit_writes.size() == 1, "asked again, and freed after, it writes nothing more: %s" % [exit_writes])
	var missing: Array[String] = []
	var dirs: Array[String] = ["res://src"]
	while not dirs.is_empty():
		var dir: String = dirs.pop_back()
		for sub: String in DirAccess.get_directories_at(dir):
			dirs.append(dir.path_join(sub))
		for file_name: String in DirAccess.get_files_at(dir):
			if not file_name.ends_with(".gd"):
				continue
			var source: String = FileAccess.get_file_as_string(dir.path_join(file_name))
			var at: int = source.find("func _notification(")
			if at < 0:
				continue
			var end: int = source.find("\nfunc ", at + 1)
			var body: String = source.substr(at, (end - at) if end > 0 else -1)
			if not body.contains("NOTIFICATION_PREDELETE"):
				continue
			var writes_at_free: bool = false
			for call: String in ["save_file(", "flush(", "write_all(", "save_profile(", "save_at_exit("]:
				writes_at_free = writes_at_free or body.contains(call)
			if writes_at_free and not (source.contains("func save_at_exit(") and source.contains("SavedStore.new(")):
				missing.append(dir.path_join(file_name))
	check(missing.is_empty(), "every node that writes as it is freed is a SavedStore with a save_at_exit() for the quit without the free: missing in %s" % [missing])

	# (g) The pipeline cache a save is writing (QuitExit.wait_for_pipeline_caches()).
	var caches: String = test_path("quit-caches")
	DirAccess.make_dir_recursive_absolute(caches)
	var whole_cache: String = caches.path_join("pipelines.whole.cache")
	write_cache(whole_cache, 64, 64)
	var cut: String = caches.path_join("pipelines.cut.cache")
	write_cache(cut, 64, 10)
	var old: String = caches.path_join("pipelines.old.cache")
	write_cache(old, 64, 10)
	OS.execute("touch", ["-d", "2026-01-01", ProjectSettings.globalize_path(old)])
	check(QuitExit.cache_whole(whole_cache) and not QuitExit.cache_whole(cut), "a whole cache file is whole, one cut short is not")
	check(QuitExit.caches_being_written(caches) == PackedStringArray([cut]),
		"only the recent file cut short may be being written: %s" % [QuitExit.caches_being_written(caches)])
	check(QuitExit.caches_being_written(test_path("quit-caches-none")).is_empty(), "no folder, nothing to wait for")
	var began: int = Time.get_ticks_msec()
	var left: PackedStringArray = QuitExit.wait_for_pipeline_caches(PackedStringArray([cut]), 5000, 150)
	var waited: int = Time.get_ticks_msec() - began
	check(left == PackedStringArray([cut]) and waited >= 150 and waited < 1000,
		"a file that does not grow is given up after the still time: %s in %d ms" % [left, waited])
	# A save still writing: it grows twice, 100 ms apart (under the still time), and is then whole.
	var writer := Thread.new()
	writer.start(func() -> void:
		for part: int in [20, 34]:
			OS.delay_msec(100)
			var file: FileAccess = FileAccess.open(cut, FileAccess.READ_WRITE)
			file.seek_end()
			file.store_buffer(PackedByteArray(range(part)))
			file.close()
	)
	left = QuitExit.wait_for_pipeline_caches(PackedStringArray([cut]), 5000, 150)
	writer.wait_to_finish()
	check(left.is_empty() and QuitExit.cache_whole(cut), "a file a save is writing is waited for until whole: %s" % [left])
	# The save that names less than it holds (the cache grew while it was copied out): long, not being written, and
	# cut to its header's size at the quit; a whole file and one still short are left as they are.
	var long_cache: String = caches.path_join("pipelines.long.cache")
	write_cache(long_cache, 64, 64 + 1000)
	write_cache(old, 64, 10)
	check_eq(QuitExit.cache_state(long_cache), QuitExit.CacheState.LONG, "a file longer than its header names is long")
	check_eq(QuitExit.cache_state(whole_cache), QuitExit.CacheState.WHOLE, "a whole file is whole")
	check_eq(QuitExit.cache_state(old), QuitExit.CacheState.SHORT, "a file cut short is short")
	check_eq(QuitExit.cache_state(caches.path_join("pipelines.none.cache")), QuitExit.CacheState.MISSING, "no file is missing")
	var opened: String = caches.path_join("pipelines.opened.cache")
	FileAccess.open(opened, FileAccess.WRITE).close()
	check_eq(QuitExit.cache_state(opened), QuitExit.CacheState.SHORT, "an empty file (a save has just opened it) is short")
	check(opened in QuitExit.caches_being_written(caches), "an empty recent file may be being written")
	DirAccess.remove_absolute(opened)
	check(long_cache not in QuitExit.caches_being_written(caches), "a long file is not being written: %s" % [QuitExit.caches_being_written(caches)])
	began = Time.get_ticks_msec()
	left = QuitExit.wait_for_pipeline_caches(PackedStringArray([long_cache]), 5000, 150)
	check(left.is_empty() and Time.get_ticks_msec() - began < 100, "a long file is not waited for: %s" % [left])
	var whole_before: PackedByteArray = FileAccess.get_file_as_bytes(whole_cache)
	var long_before: PackedByteArray = FileAccess.get_file_as_bytes(long_cache)
	var preserved: Dictionary[String, PackedByteArray] = {}
	for name: String in ["foreign.cache", "pipelines.invalid.cache", "pipelines.empty.cache", "pipelines.hash.cache",
			"pipelines.excess.cache", "pipelines.partial.cache", "pipelines.changed.cache"]:
		var path: String = caches.path_join(name)
		var data: PackedByteArray = long_before.duplicate()
		match name:
			"pipelines.invalid.cache": data.encode_u32(0, 0)
			"pipelines.empty.cache": data.encode_u32(4, 0)
			"pipelines.hash.cache": data.encode_u32(12, 1)
			"pipelines.changed.cache": data[QuitExit.CACHE_HEADER_BYTES] = 1
			"pipelines.excess.cache": data.encode_u32(4, 0xffffffff)
			"pipelines.partial.cache": data.resize(12)
		var output := FileAccess.open(path, FileAccess.WRITE)
		output.store_buffer(data)
		output.close()
		preserved[path] = data
	var mended: PackedStringArray = QuitExit.mend_pipeline_caches(caches)
	for path: String in preserved:
		check(FileAccess.get_file_as_bytes(path) == preserved[path], "repair leaves %s unchanged" % path.get_file())
	check(mended == PackedStringArray([long_cache]), "only the long file is mended: %s" % [mended])
	check(QuitExit.cache_whole(long_cache) and FileAccess.get_file_as_bytes(long_cache) == long_before.slice(0, QuitExit.CACHE_HEADER_BYTES + 64),
		"the long file is cut to its header's size, its start kept: %d bytes" % FileAccess.get_file_as_bytes(long_cache).size())
	check(FileAccess.get_file_as_bytes(whole_cache) == whole_before and QuitExit.cache_state(old) == QuitExit.CacheState.SHORT,
		"a whole file and a short one are left as they are")
	check(QuitExit.mend_pipeline_caches(caches).is_empty(), "a second mend has nothing to do")
	check(QuitExit.mend_pipeline_caches(test_path("quit-caches-none")).is_empty(), "no folder, nothing to mend")

	for file: String in files:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)
	print("io_queue_smoke: %s" % ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
