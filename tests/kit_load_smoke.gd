# tier: fast
extends "res://tests/test_support.gd"

# The one reader of the model files (KitLoad, FEAT.154, 2026-10-29; PERF.11, 2026-12-04), no map, headless: the kits read
# their files through KitLoad.scene() (tests/architecture_smoke.gd's model_read kind forbids a model read past it in src/,
# its kit_read kind a threaded read), a file never asked for is read there and then (the sync fall back) and counted "cold",
# a second read of it is no main-thread read, and what a kit read is used(), so that KitWarmer lets its hold go. The reads
# ahead on the loader's threads run only with a renderer (KitLoad.threaded() is false under the headless display): the
# long-frame probe measures them (tools/long_frames_probe.gd, KITLOAD and KITSLOW).
# KitWarmer's hold (PERF.3, 2026-12-04, "a frame never waits for a file"): a room ahead waits for its files however long
# that takes (no time-out that would build it on a read in flight or a cold read), its files go to the front of the reads,
# and a file that is not there, or that the loader's threads could not read, holds no room.
#
#   ./run.sh --headless --script tests/kit_load_smoke.gd

var failed: bool = false

func run() -> void:
	check(not KitLoad.threaded(), "no read ahead under the headless display (INDEMMA_KIT_WARM unset)")
	# A piece of NatureKit's own, read cold the first time, by KitLoad.
	var piece: String = ""
	for each: String in NatureKit.PIECES:
		var file: String = NatureKit.path_of(each)
		if not file.is_empty() and ResourceLoader.exists(file) and not NatureKit.cached(each) and not ResourceLoader.has_cached(ModelTextures.resolve(file)):
			piece = each
			break
	if piece.is_empty():
		skip("no NatureKit piece installed")
		return
	var path: String = NatureKit.path_of(piece)
	check(not KitLoad.request(path), "request() asks nothing without threads")
	check(not KitLoad.used(path) and not KitLoad.held(path) and not KitLoad.reading(path), "%s: not read yet" % piece)
	var before: Dictionary = KitLoad.counts()
	var mesh: Mesh = NatureKit.mesh(piece)
	var after: Dictionary = KitLoad.counts()
	check(mesh != null, "%s: made" % piece)
	check_eq(int(after["cold"]) - int(before["cold"]), 1, "%s: read cold, once, by KitLoad.scene()" % piece)
	check(KitLoad.used(path) and KitLoad.ready(path), "%s: used, no further read needed" % piece)
	# The kit keeps the mesh, not the scene: read again, the file is read again (no kit asks; the warmer lets it go).
	var again: PackedScene = KitLoad.scene(path)
	check(again != null, "read again")
	check(KitLoad.cached(path) and KitLoad.cached_scene(path) == again, "the scene is in memory while a caller holds it")
	var cached_before: int = int(KitLoad.counts()["cached"])
	check(KitLoad.scene(path) == again and int(KitLoad.counts()["cached"]) == cached_before + 1, "while held, a read is a cached one")
	# The other kits read through it too: a cave piece and, where the town pack is installed, a town piece.
	var rock: Mesh = CaveKit.mesh("wall")
	if rock != null:
		# Asked of the path, not of a counter: under load another run may have read the piece already.
		check(KitLoad.used(CaveKit.path_of("wall", WallKits.DEFAULT_FAMILY)), "CaveKit reads through KitLoad")
	if TownKit.available():
		var town_before: int = int(KitLoad.counts()["cold"]) + int(KitLoad.counts()["cached"])
		check(TownKit.mesh("well") != null, "a town piece made")
		check(int(KitLoad.counts()["cold"]) + int(KitLoad.counts()["cached"]) > town_before, "TownKit reads through KitLoad")
	# A missing file: null, nothing counted.
	var missing_before: Dictionary = KitLoad.counts()
	check(KitLoad.scene("res://assets/no-such-kit/none.glb") == null, "a missing file gives null")
	check_eq(KitLoad.counts(), missing_before, "a missing file is not counted")
	warmer_holds()
	KitLoad.drain()
	check_eq(KitLoad.held_count(), 0, "drain() lets every file go")
	end_test(1 if failed else 0)

## KitWarmer.ready_for() holds a room until its files are in, with no time-out; a missing file holds none.
func warmer_holds() -> void:
	var file: String = ""
	for each: String in NatureKit.PIECES:
		var path: String = NatureKit.path_of(each)
		if not path.is_empty() and ResourceLoader.exists(path) and not NatureKit.cached(each) and not KitLoad.ready(path):
			file = path
			break
	if file.is_empty():
		skip("no NatureKit file left unread")
		return
	var warmer := KitWarmer.new()
	warmer.enabled = true
	var other: String = "res://assets/no-such-kit/other.glb"
	warmer.want(other)
	warmer.expect("held", PackedStringArray([file]))
	var now: int = Time.get_ticks_msec()
	check(not warmer.ready_for("held", now), "a room whose file is not in is held")
	check_eq(warmer.next_read(), file, "its file is asked for ahead of the other reads")
	# Long past the old time-outs (1.5 s, 6 s): still held, said once in the log, never built on a read.
	var later: int = now + KitWarmer.HELD_WARN_MSEC + 1
	check(not warmer.ready_for("held", later) and not warmer.ready_for("held", later + 1), "no time-out builds it on its file")
	check_eq(warmer.held_long, 1, "a room held past HELD_WARN_MSEC is said once")
	check(warmer.held_most_msec >= KitWarmer.HELD_WARN_MSEC, "the longest hold is counted")
	# Its file in (here read by a kit): the room is built.
	check(KitLoad.scene(file) != null and warmer.ready_for("held"), "a room whose file is in is ready")
	# A file that is not there holds no room (KitLoad.request() marks it failed; threads on only for the ask).
	var missing: String = "res://assets/no-such-kit/held.glb"
	var was: String = OS.get_environment(KitLoad.ENV)
	OS.set_environment(KitLoad.ENV, "1")
	check(not KitLoad.request(missing), "a missing file is not read")
	OS.set_environment(KitLoad.ENV, was)
	warmer.expect("missing", PackedStringArray([missing]))
	check(KitLoad.failed(missing) and warmer.ready_for("missing"), "a missing file holds no room")
