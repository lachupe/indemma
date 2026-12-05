extends SceneTree

# PERF.51: the shipped overlay merged for a map, fresh (OverlayIO.merge_fresh(), merge_layer() over MapOverlay.DEFAULTS):
# the keys each layer cannot place on this map, counts and keys (the `local:` keys always, every one with --keys), and with
# --release=PATH the release's compiled file for the stack a release loads (DEFAULTS whole): what
# LoadProduct.shipped_path("overlay") reads in an export. A tool has no code key (LoadProduct.code_key()), so nothing here
# reads or keeps the tests' and the game's cache: the tests and the game compile it themselves at their first load.
#
#     ./run.sh --headless --script tools/overlay_compile.gd -- --map=$(tools/store_paths.py map) [--keys] [--release=PATH]
#
# Nothing here merges: the compile is OverlayIO's.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var map_path: String = HeadlessWorld.require()
	if map_path.is_empty():
		quit(2)
		return
	var map := MapCatalogue.new()
	if not map.load_xml(map_path):
		push_error("the map does not read: " + map.error)
		quit(1)
		return
	var whole := MapOverlay.new()
	var started: int = Time.get_ticks_msec()
	var state: OverlayIO.MergeState = OverlayIO.merge_fresh(whole, MapOverlay.DEFAULTS, map)
	if state == null:
		push_error("the shipped layers do not merge: " + whole.error)
		quit(1)
		return
	var payload: Dictionary = OverlayCompiled.pack(state, whole)
	whole.unplaced = state.unplaced
	print("%d layers merged in %d ms" % [MapOverlay.DEFAULTS.size(), Time.get_ticks_msec() - started])
	print("")
	print(OverlayCompiled.unplaced_summary(whole.unplaced))
	var files: Array = whole.unplaced.keys()
	files.sort()
	for file: Variant in files:
		var counts: Dictionary = whole.unplaced[file]
		print("  %-30s mume %5d  mm %5d  local %5d  old %5d  spaces %5d" % [file, counts["mume"], counts["mm"], counts["local"], counts["old"], counts["spaces"]])
		if HeadlessWorld.flag("keys") or int(counts["local"]) > 0:
			for key: Variant in counts["keys"]:
				if HeadlessWorld.flag("keys") or str(key).begins_with(RoomKey.LOCAL_PREFIX):
					print("      %s" % key)
	var release: String = HeadlessWorld.argument("release")
	if not release.is_empty():
		var stamp: Dictionary = OverlayCompiled.stamp(MapOverlay.DEFAULTS)
		var held: Dictionary = {"version": OverlayCompiled.MERGE_VERSION, "binding": state.table}
		if LoadProduct.write_file(release, OverlayCompiled.PRODUCT, stamp, held, payload) != OK:
			push_error("the release's compiled overlay is not written: " + release)
			quit(1)
			return
		print("written for a release: %s (%.1f MB)" % [release, FileAccess.get_file_as_bytes(release).size() / 1048576.0])
	quit(0)
