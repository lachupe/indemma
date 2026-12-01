# tier: fast
extends "res://tests/test_support.gd"

# The one reader of the kits' files (KitLoad, FEAT.154, 2026-10-29), no map, headless: the kits read their files through
# KitLoad.scene() alone (NatureKit, CaveKit, TownKit name no load() of a model of their own), a file never asked for is
# read there and then (the sync fall back) and counted "cold", a second read of it is no main-thread read, and what a
# kit read is used(), so that KitWarmer lets its hold go. The reads ahead on the loader's threads run only with a
# renderer (KitLoad.threaded() is false under the headless display): the long-frame probe measures them
# (tools/long_frames_probe.gd, KITLOAD and KITSLOW). tests/architecture_smoke.gd's kit_read kind keeps every threaded
# read of src/ in KitLoad.
#
#   ./run.sh --headless --script tests/kit_load_smoke.gd

var failed: bool = false

## The kits whose files KitLoad reads, and what in their source would read one past it.
const KITS: Array[String] = ["res://src/runtime/rooms/nature_kit.gd", "res://src/runtime/rooms/cave_kit.gd", "res://src/runtime/rooms/town_kit.gd"]
const PAST_IT: String = "ModelTextures\\.load_scene\\(|[^_.a-z]load\\([^)]*\\)\\)?\\s*as\\s+PackedScene|load_threaded_"
## The functions that may read a model past KitLoad: NatureKit.geometry_of() reads a bush's reduced copies on whatever
## thread makes the bush (BarrierPreload's worker among them), and KitLoad is the main thread's.
const EXEMPT: Array[String] = ["res://src/runtime/rooms/nature_kit.gd:geometry_of"]

func run() -> void:
	var past := RegEx.create_from_string(PAST_IT)
	for path: String in KITS:
		var lines: PackedStringArray = FileAccess.get_file_as_string(path).split("\n")
		var function: String = ""
		for index: int in range(lines.size()):
			var line: String = lines[index].strip_edges()
			if line.begins_with("static func ") or line.begins_with("func "):
				function = line.get_slice("func ", 1).get_slice("(", 0)
			if line.begins_with("#") or "%s:%s" % [path, function] in EXEMPT:
				continue
			check(past.search(line) == null, "%s:%d reads a file past KitLoad: %s" % [path, index + 1, line])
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
		check(KitLoad.used(CaveKit.path_of("wall", CaveKit.DEFAULT_FAMILY)), "CaveKit reads through KitLoad")
	if TownKit.available():
		var town_before: int = int(KitLoad.counts()["cold"]) + int(KitLoad.counts()["cached"])
		check(TownKit.mesh("well") != null, "a town piece made")
		check(int(KitLoad.counts()["cold"]) + int(KitLoad.counts()["cached"]) > town_before, "TownKit reads through KitLoad")
	# A missing file: null, nothing counted.
	var missing_before: Dictionary = KitLoad.counts()
	check(KitLoad.scene("res://assets/no-such-kit/none.glb") == null, "a missing file gives null")
	check_eq(KitLoad.counts(), missing_before, "a missing file is not counted")
	KitLoad.drain()
	check_eq(KitLoad.held_count(), 0, "drain() lets every file go")
	end_test(1 if failed else 0)
