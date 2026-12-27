class_name QuitExit
extends RefCounted

# Leaving the game without freeing it (FIX.190). After a 30-minute session the user's quit of 2026-10-16 spent 31.8 s
# freeing the tree once everything was saved (the window's nodes 15.4 s, the playground's nodes and data 16.4 s):
# memory the OS takes back at once when the process ends. So once the quit goes ahead (plan()) and the tree has left
# (the playground's _exit_tree: the writer closed, every store's close handler run, the threads joined), now() makes
# every write a node would have made as it was freed (save_all()) and ends the process (OS.kill on its own pid).
#
# Not taken (the whole free runs as before, and the drains wait for their jobs):
#   - with --verbose (Godot's own: the leak hunt names what is left at exit), or INDEMMA_FREE_AT_EXIT=1;
#   - headless (the tests and probes end as they always did), unless INDEMMA_FAST_EXIT=1 (tools/quit_probe.gd);
#   - in the first START_GRACE_MS of a run: run.sh takes a death within 10 s of the start for a renderer that failed;
#     and a short run frees in a moment anyway.
# What the engine would still have done and does not: its pipeline cache's last chunk (it saves in chunks while the game
# runs; the driver keeps its own) and the free's own checks. The process's exit status is that of a kill (137).
#
# The pipeline cache (FIX.190 follow-up, 2026-10-16): the engine writes the whole file (623 MB on the user's machine) in
# place, on a worker, each time the cache has grown by a chunk; Godot 4.7 opens it for writing without a .tmp beside it,
# and a file cut short fails the engine's check of its header (the data's size and hash) at the next start, which then
# throws the whole cache away. So now() first waits for a cache file that is being written (wait_for_pipeline_caches():
# one written within the last CACHE_RECENT_S that is short of its header's size), for at most CACHE_WAIT_MOST_MS; a file that has
# stopped growing for CACHE_STILL_MS is not being written and is left. In the common case no cache file was written in
# the last minute and nothing is waited for (one listing of user://vulkan).
#
# The save that names less than it holds (2026-10-29, FEAT.154; indemma-knowledge proposals/review-2026-10-28/
# performance/shader-cache-2026-10-29.md). A save in play asks the driver for the cache's size, and a worker copies
# it out later; pipelines compiled meanwhile grow the cache, the copy is VK_INCOMPLETE, the driver writes the whole
# entries that fit (fewer bytes than asked), and Godot 4.7.2 (RenderingDeviceDriverVulkan::pipeline_cache_serialize)
# puts the bytes written in the header (and its hash of them) but writes the buffer of the size asked. The next start
# finds the header's size short of the file's and throws the whole cache away. 12 of 42 saves of a Bree-Fornost walk
# on the desktop (NVIDIA, Mobile) came out so, and some in every start while the twins compile; the engine's own save at
# a full exit is made with nothing compiling and is whole, but the quit here leaves the last save of play. So now() cuts
# such a file to the header's size (mend_pipeline_caches()): those bytes are the driver's own whole entries and the
# header's hash is theirs, so the next start takes them (checked: every such file, cut, has the hash it names).
#
# Main thread only. The plan is an Engine meta (no static state).

const META: StringName = &"quit_exit"
const LEAVERS: StringName = &"leaves_at_quit"
const START_GRACE_MS: int = 15000
const PIPELINE_CACHE_DIR: String = "user://vulkan"
## The engine's header before the cache's data (RenderingDevice's PipelineCacheHeader): magic, the data's size (u32 at
## 4), its hash (u64), vendor, device, driver version (u32 each), the device's UUID (16 bytes), the driver's ABI, padded.
const CACHE_MAGIC: int = 869
const CACHE_HEADER_BYTES: int = 48
const CACHE_RECENT_S: int = 60
const CACHE_WAIT_MOST_MS: int = 30000
const CACHE_STILL_MS: int = 500
enum CacheState { MISSING, WHOLE, SHORT, LONG, INVALID }

class CacheHeader:
	var length: int = -1
	var named: int = 0
	var checksum: int = 0
	var state: CacheState = CacheState.MISSING

	func _init(file: FileAccess) -> void:
		if file == null:
			return
		length = file.get_length()
		if length < CACHE_HEADER_BYTES:
			state = CacheState.SHORT
			return
		var bytes: PackedByteArray = file.get_buffer(CACHE_HEADER_BYTES)
		if file.get_error() != OK or bytes.size() != CACHE_HEADER_BYTES \
				or bytes.decode_u32(0) != CACHE_MAGIC or bytes.decode_u32(12) != 0:
			state = CacheState.INVALID
			return
		var size: int = bytes.decode_u32(4)
		if size == 0:
			state = CacheState.INVALID
			return
		checksum = bytes.decode_u32(8)
		named = CACHE_HEADER_BYTES + size
		state = CacheState.WHOLE if length == named else CacheState.SHORT if length < named else CacheState.LONG

	func verified(file: FileAccess) -> bool:
		if state != CacheState.LONG:
			return false
		var size: int = named - CACHE_HEADER_BYTES
		var available: int = TypedRead.int_of(OS.get_memory_info(), "available", -1)
		if size > 1 << 30 or (size > 1 << 20 and available < size * 3):
			return false
		var payload: PackedByteArray = file.get_buffer(size)
		if payload.size() != size or file.get_error() != OK or (hash(payload) & 0xffffffff) != checksum:
			return false
		file.seek(0)
		var fresh := CacheHeader.new(file)
		return fresh.state == state and fresh.named == named and fresh.length == length and fresh.checksum == checksum

## The quit goes ahead: decides whether it ends without the free. Returns the decision.
static func plan() -> bool:
	var fast: bool = wanted()
	Engine.set_meta(META, fast)
	return fast

static func wanted() -> bool:
	if OS.get_environment("INDEMMA_FREE_AT_EXIT") == "1" or OS.is_stdout_verbose():
		return false
	if OS.get_environment("INDEMMA_FAST_EXIT") == "1":
		return true
	return DisplayServer.get_name() != "headless" and Time.get_ticks_msec() >= START_GRACE_MS

## The quit will end without the free: the drains need not wait for jobs nothing will take up.
static func planned() -> bool:
	return Engine.has_meta(META) and TypedRead.flag_of(Engine.get_meta(META))

## Every write a node under `root` would make as it is freed, made now (every SavedStore whose owner is in the tree).
## Returns how many were asked.
static func save_all(root: Node) -> int:
	return SavedStore.save_all_at_exit(root)

static func leave_all(tree: SceneTree) -> int:
	var leavers: Array[Node] = tree.get_nodes_in_group(LEAVERS)
	for node: Node in leavers:
		node.call(&"leave_at_quit")
	return leavers.size()

## The planned quit's end, in one go: no frame may be drawn once the parts have left, since the shader warm-up then no
## longer hides the world it has not compiled, and drawing that takes many seconds.
static func leave(tree: SceneTree, at_end: Callable = Callable()) -> void:
	var left: int = leave_all(tree)
	QuitClock.mark("%d parts of the game wrote what they held" % left)
	now(tree.root, at_end)

## Saves what is left and ends the process. The writer is closed by now (the root's last child, it left first); one
## still open writes what waits first.
static func now(root: Node, at_end: Callable = Callable()) -> void:
	var asked: int = save_all(root)
	var queue: IoQueue = IoQueue.shared()
	if queue != null:
		queue.close()
	var writing: PackedStringArray = caches_being_written(PIPELINE_CACHE_DIR)
	if not writing.is_empty():
		var left: PackedStringArray = wait_for_pipeline_caches(writing, CACHE_WAIT_MOST_MS, CACHE_STILL_MS)
		QuitClock.mark("the pipeline cache written out (%s)" % (", ".join(left) + " not whole" if not left.is_empty() else "whole"))
	var mended: PackedStringArray = mend_pipeline_caches(PIPELINE_CACHE_DIR)
	if not mended.is_empty():
		QuitClock.mark("the pipeline cache's last save named less than it held: cut to its header (%s)" % ", ".join(mended))
	QuitClock.mark("everything saved (%d asked); the process ends without the free" % asked)
	if at_end.is_valid():
		at_end.call()
	OS.kill(OS.get_process_id())

## Whether the engine's pipeline cache file at `path` is whole: as long as its header and the data's size the header
## names. (The hash the engine checks too is not computed: a file cut short is short.)
static func cache_whole(path: String) -> bool:
	return cache_state(path) == CacheState.WHOLE

static func cache_state(path: String) -> CacheState:
	return _read_cache(path).state

static func _read_cache(path: String) -> CacheHeader:
	var file := FileAccess.open(path, FileAccess.READ)
	var header := CacheHeader.new(file)
	if file != null:
		file.close()
	return header

## The cache files under `dir` written within CACHE_RECENT_S and short of their header's size: those a save may be
## writing now. (A save writes the file from its start, header first, so while it writes the file is short.)
static func caches_being_written(dir: String) -> PackedStringArray:
	var found := PackedStringArray()
	for path: String in cache_files(dir):
		if int(Time.get_unix_time_from_system()) - FileAccess.get_modified_time(path) <= CACHE_RECENT_S \
				and cache_state(path) == CacheState.SHORT:
			found.append(path)
	return found

static func mend_pipeline_caches(dir: String) -> PackedStringArray:
	var mended := PackedStringArray()
	for path: String in cache_files(dir):
		var file := FileAccess.open(path, FileAccess.READ_WRITE)
		if file == null:
			continue
		var header := CacheHeader.new(file)
		if header.verified(file) and file.resize(header.named) == OK:
			mended.append(path)
		file.close()
	return mended

## The pipeline cache files under `dir`.
static func cache_files(dir: String) -> PackedStringArray:
	var found := PackedStringArray()
	var directory := DirAccess.open(dir)
	if directory == null:
		return found
	for file_name: String in directory.get_files():
		if file_name.begins_with("pipelines.") and file_name.ends_with(".cache") and not directory.is_link(file_name):
			found.append(dir.path_join(file_name))
	return found

## Waits until each of `paths` is written out (whole, or long: mend_pipeline_caches() cuts it), for at most `most_ms`;
## one whose length has not changed for `still_ms` is not being written and is given up. Returns those still short.
static func wait_for_pipeline_caches(paths: PackedStringArray, most_ms: int, still_ms: int) -> PackedStringArray:
	var began: int = Time.get_ticks_msec()
	var lengths: Dictionary = {}
	var changed_ms: Dictionary = {}
	var left: PackedStringArray = paths.duplicate()
	var given_up := PackedStringArray()
	while not left.is_empty() and Time.get_ticks_msec() - began < most_ms:
		var now_ms: int = Time.get_ticks_msec()
		for path: String in left.duplicate():
			var header: CacheHeader = _read_cache(path)
			if header.state in [CacheState.WHOLE, CacheState.LONG]:
				left.remove_at(left.find(path))
				continue
			var length: int = header.length
			if not lengths.has(path) or lengths[path] != length:
				lengths[path] = length
				changed_ms[path] = now_ms
			elif now_ms - TypedRead.int_val(changed_ms[path]) >= still_ms:
				given_up.append(path)
				left.remove_at(left.find(path))
		if not left.is_empty():
			OS.delay_msec(20)
	given_up.append_array(left)
	return given_up

## Forgets the plan (the tests).
static func reset() -> void:
	if Engine.has_meta(META):
		Engine.remove_meta(META)
