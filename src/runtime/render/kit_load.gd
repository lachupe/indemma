class_name KitLoad
extends RefCounted

# The one reader of the kits' model files (FEAT.154, 2026-10-29): NatureKit's pieces, CaveKit's (and through it the wall
# kits', the low walls', the doors' models), TownKit's, and the files BarrierPreload makes the barriers' meshes of; since
# PERF.11 (2026-12-04) every model file the world reads besides (wall pieces, roofs' and smials' models, ships, portal
# icons, containers, props on bodies: ModelTextures.load_scene() is gone), so that each read is counted, a slow one
# named (slow()), and a cold one learned by area and read ahead the next time (KitMisses). tests/architecture_smoke.gd's
# model_read kind forbids a model read past it in src/ (the bodies' own files are what is left, PERF.12).
#
# Before, each kit called load() itself on the main thread, and KitWarmer and BarrierPreload each asked the loader's
# threads on their own (load_threaded_request()), held what came back so that the resource cache kept it, and let it go
# again; a kit found the file cached or read it whole in the frame that wanted it ("kit.load": on a cold Bree-Fornost
# walk up to ~330 ms a frame, a cave's or a wall kit's files and their textures). Now:
#   - request(): a file read on the loader's threads (where threaded() allows), ahead of need. KitWarmer decides which
#     files and when (the rooms the window builds next, the kits' own pieces, the files a room is likely to want);
#     BarrierPreload asks for the barriers' files.
#   - poll(): each frame, the reads finished are taken and held (so the resource cache keeps them).
#   - scene(): what a kit calls for its file, on the main thread: the file held, or one in the resource cache, at once;
#     one still being read is waited for (load_threaded_get()); one never asked for is read there and then (load()), the
#     sync fall back. Each is counted by how it came (counts()), and a read of SLOW_MSEC or more is remembered (slow())
#     for the long-frame probe. The file is marked used(): the kits keep the mesh they make of it, so it never needs
#     reading again and its hold may go.
#   - release(): a file held let go (KitWarmer's sweep; take() for BarrierPreload, which hands its scenes to a worker).
#
# Looks are unchanged: every kit makes its meshes as before, from the same resource; only when the file is read moves.
# The state is the main thread's: scene() called on another thread (a room's plan, a mesh made in MaterialLibrary's
# shapes on a worker) reads the file there and touches nothing here. Paths are as the kits name them;
# ModelTextures.resolve() picks the copy read (its Low tier).

## INDEMMA_KIT_WARM: "0" off, "1" on; unset, on but under the headless display, where the dummy renderer's storage is not
## safe for a resource made on a loading thread beside the main thread ("Attempting to initialize the wrong RID" and
## null meshes in the log: the tests and the tools run there), so a probe turns it on to measure it. Off, request() asks
## nothing and every file is read by scene().
const ENV: String = "INDEMMA_KIT_WARM"
## A scene() read at least this long is remembered (slow()).
const SLOW_MSEC: float = 10.0
## The slow reads remembered at most (the oldest go first).
const SLOW_MOST: int = 400

## Reads under way: resolved path -> when asked (msec).
static var _flight: Dictionary[String, int] = {}
## Files read and held: resolved path -> the resource.
static var _held: Dictionary[String, Resource] = {}
## Files the loader's threads could not read: scene() reads them itself, and says why.
static var _failed: Dictionary[String, bool] = {}
## Files a kit read through scene() (resolved): the kit keeps what it made of it.
static var _used: Dictionary[String, bool] = {}
## How scene()'s reads came: held, cached, waited (in flight), cold (load() on the main thread); the ms of the last two;
## and request()'s reads asked and taken.
static var _counts: Dictionary[String, float] = {"held": 0.0, "cached": 0.0, "waited": 0.0, "cold": 0.0,
	"waited_ms": 0.0, "cold_ms": 0.0, "requested": 0.0, "loaded": 0.0, "failed": 0.0}
## The slow reads: [path, ms, how, msec, how long before the wait it was asked for (msec; -1 but for "waited")].
static var _slow: Array[Array] = []

## Whether files may be read on the loader's threads (ENV).
static func threaded() -> bool:
	return OS.get_environment(ENV) == "1" or (OS.get_environment(ENV) != "0" and DisplayServer.get_name() != "headless")

## Asks the loader's threads for the file at `path`, where it is not held, being read, in the resource cache or used
## already. Whether a read was started.
static func request(path: String) -> bool:
	if path.is_empty() or not threaded():
		return false
	var resolved: String = ModelTextures.resolve(path)
	if _held.has(resolved) or _flight.has(resolved) or _failed.has(resolved) or _used.has(resolved) \
			or ResourceLoader.has_cached(resolved):
		return false
	# A file not there is never read: ready() at once, so that KitWarmer holds no room for it (scene() gives null).
	if not ResourceLoader.exists(resolved):
		_failed[resolved] = true
		return false
	if ResourceLoader.load_threaded_request(resolved) != OK:
		_failed[resolved] = true
		_counts["failed"] += 1
		return false
	_flight[resolved] = Time.get_ticks_msec()
	_counts["requested"] += 1
	return true

## Takes the reads finished and holds them. Once a frame (KitWarmer.poll(), BarrierPreload.read()); cheap when idle.
static func poll() -> void:
	for resolved: String in _flight.keys():
		match ResourceLoader.load_threaded_get_status(resolved):
			ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				pass
			ResourceLoader.THREAD_LOAD_LOADED:
				var got: Resource = ResourceLoader.load_threaded_get(resolved)
				_flight.erase(resolved)
				if got == null:
					_failed[resolved] = true
					_counts["failed"] += 1
				else:
					_held[resolved] = got
					_counts["loaded"] += 1
			_:
				_flight.erase(resolved)
				_failed[resolved] = true
				_counts["failed"] += 1

## The scene of the file at `path` for a kit, on the main thread, named `label` in the long-frame log (kit.load, or
## kit.load.barrier for a barrier's piece) with the GPU memory it made: held or cached at once, waited for where it is
## being read, else read now. Null where there is no such scene.
static func scene(path: String, label: StringName = &"kit.load") -> PackedScene:
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	var resolved: String = ModelTextures.resolve(path)
	if not Threads.main():
		return load(resolved) as PackedScene
	FrameBudget.begin(label, path)
	var bytes: int = GpuReadback.gpu_bytes()
	var started: int = Time.get_ticks_usec()
	var how: String = "held"
	var asked_ms: int = -1
	var found: Resource = null
	if _held.has(resolved):
		found = _held[resolved]
	elif _flight.has(resolved):
		how = "waited"
		asked_ms = Time.get_ticks_msec() - _flight[resolved]
		_flight.erase(resolved)
		found = ResourceLoader.load_threaded_get(resolved)
		if found == null:
			found = load(resolved)
	else:
		how = "cached" if ResourceLoader.has_cached(resolved) else "cold"
		found = load(resolved)
	var ms: float = (Time.get_ticks_usec() - started) / 1000.0
	_counts[how] += 1
	if how == "waited" or how == "cold":
		_counts[how + "_ms"] += ms
	if ms >= SLOW_MSEC:
		_slow.append([resolved, ms, how, Time.get_ticks_msec(), asked_ms])
		if _slow.size() > SLOW_MOST:
			_slow.pop_front()
	_used[resolved] = true
	GpuReadback.charge(label, GpuReadback.gpu_bytes() - bytes)
	FrameBudget.end(label)
	return found as PackedScene

## Takes the file at `path` out of the hold (BarrierPreload's, for its worker): the resource, or null where it is not
## held.
static func take(path: String) -> Resource:
	var resolved: String = ModelTextures.resolve(path)
	var found: Resource = _held.get(resolved)
	_held.erase(resolved)
	return found

## The scene of the file at `path` where it is held or in the resource cache, without reading it; else null.
static func cached_scene(path: String) -> PackedScene:
	var resolved: String = ModelTextures.resolve(path)
	if _held.has(resolved):
		return _held[resolved] as PackedScene
	return load(resolved) as PackedScene if not _flight.has(resolved) and ResourceLoader.has_cached(resolved) else null

## Whether the file at `path` is held or in the resource cache (and not being read).
static func cached(path: String) -> bool:
	var resolved: String = ModelTextures.resolve(path)
	return _held.has(resolved) or (not _flight.has(resolved) and ResourceLoader.has_cached(resolved))

## Waits for every read under way, the server synced meanwhile (a read may wait on its queue), so that none is left to
## the loader at exit, and lets every file held go (MapWindow._exit_tree(), after BarrierPreload.drain()).
static func drain() -> void:
	for resolved: String in _flight.keys():
		while ResourceLoader.load_threaded_get_status(resolved) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			RenderingServer.force_sync()
			OS.delay_usec(500)
		if ResourceLoader.load_threaded_get_status(resolved) == ResourceLoader.THREAD_LOAD_LOADED:
			ResourceLoader.load_threaded_get(resolved)
	_flight.clear()
	_held.clear()

## Lets the file at `path` go: its resource stays only while something else holds it.
static func release(path: String) -> void:
	_held.erase(ModelTextures.resolve(path))

## Whether the file at `path` is held.
static func held(path: String) -> bool:
	return _held.has(ModelTextures.resolve(path))

## Whether the file at `path` is being read on the loader's threads.
static func reading(path: String) -> bool:
	return _flight.has(ModelTextures.resolve(path))

## Whether the loader's threads could not read the file at `path` (scene() reads it, and says why).
static func failed(path: String) -> bool:
	return _failed.has(ModelTextures.resolve(path))

## Whether a kit read the file at `path` through scene() (and keeps what it made of it).
static func used(path: String) -> bool:
	return _used.has(ModelTextures.resolve(path))

## Whether scene() would not read the file at `path` on the main thread: held, in the resource cache and not being read,
## used already, or failed on the threads.
static func ready(path: String) -> bool:
	var resolved: String = ModelTextures.resolve(path)
	return _held.has(resolved) or _used.has(resolved) or _failed.has(resolved) \
		or (not _flight.has(resolved) and ResourceLoader.has_cached(resolved))

## Reads under way.
static func in_flight() -> int:
	return _flight.size()

## Files held.
static func held_count() -> int:
	return _held.size()

## How scene()'s reads came, and request()'s reads (a copy).
static func counts() -> Dictionary[String, float]:
	return _counts.duplicate()

## The slow reads since `since_msec` (Time.get_ticks_msec()): [path, ms, how, msec, asked msec before] each.
static func slow(since_msec: int = 0) -> Array[Array]:
	var found: Array[Array] = []
	for each: Array in _slow:
		if int(each[3]) >= since_msec:
			found.append(each)
	return found
