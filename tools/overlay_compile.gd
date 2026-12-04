extends SceneTree

# PERF.51: compiles the shipped overlay for a map ahead of the loads that read it (OverlayCompiled): the stacks the game,
# the tests and the editor load -- MapOverlay.DEFAULTS whole (a user's own file over them, LayoutPipeline with no edited
# file), DEFAULTS with its last layer as the edited one (OverlayIO.stack("")) and with the hand layer edited
# (OverlayIO.stack(MapOverlay.SPACES)). Each is read where its stamp matches and compiled where not; the keys a layer
# cannot place on this map are listed per layer, counts and keys. Run it once before a test run so that no parallel test
# compiles (each would, at the first load after a layer changed). With --release=PATH it also writes the release's file
# for the stack a release loads (DEFAULTS whole): what LoadProduct.shipped_path("overlay") reads in an export.
#
#     ./run.sh --headless --script tools/overlay_compile.gd -- --map=$(tools/store_paths.py map) [--keys] [--release=PATH]
#
# The compile itself is OverlayIO.load_files()' own (merge_layer(), OverlayIO.compile_shipped()): nothing here merges.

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
	var stacks: Array[Array] = [[MapOverlay.DEFAULTS, false], [OverlayIO.stack(""), true], [OverlayIO.stack(MapOverlay.SPACES), true]]
	var whole: MapOverlay = null
	for entry: Array in stacks:
		var layers: Array[String] = []
		layers.assign(entry[0])
		var overlay := MapOverlay.new()
		var started: int = Time.get_ticks_msec()
		if not OverlayIO.load_files(overlay, layers, map, bool(entry[1])):
			push_error("the overlay does not load: " + overlay.error)
			quit(1)
			return
		print("%d layers, the last %s: %s, %d ms" % [layers.size(), "edited" if bool(entry[1]) else "shipped too", overlay.compiled,
			Time.get_ticks_msec() - started])
		if whole == null:
			whole = overlay
	print("")
	print(OverlayCompiled.unplaced_summary(whole.unplaced))
	var files: Array = whole.unplaced.keys()
	files.sort()
	for file: Variant in files:
		var counts: Dictionary = whole.unplaced[file]
		print("  %-30s mume %5d  fp %5d  local %5d  spaces %5d" % [file, counts["mume"], counts["fp"], counts["local"], counts["spaces"]])
		if HeadlessWorld.flag("keys") or int(counts["local"]) > 0:
			for key: Variant in counts["keys"]:
				if HeadlessWorld.flag("keys") or str(key).begins_with(MapCatalogue.LOCAL_PREFIX):
					print("      %s" % key)
	var release: String = HeadlessWorld.argument("release")
	if not release.is_empty():
		var stamp: Dictionary = OverlayCompiled.stamp(MapOverlay.DEFAULTS, map)
		var payload: Variant = LoadProduct.read(OverlayCompiled.PRODUCT, stamp)
		if not payload is Dictionary or LoadProduct.write_file(release, OverlayCompiled.PRODUCT, stamp, payload) != OK:
			push_error("the release's compiled overlay is not written: " + release)
			quit(1)
			return
		print("written for a release: %s (%.1f MB)" % [release, FileAccess.get_file_as_bytes(release).size() / 1048576.0])
	quit(0)
