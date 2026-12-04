extends SceneTree

# PERF.51 step 1: where the overlay's load time goes. For each shipped layer (MapOverlay.DEFAULTS), in the order a load
# reads them: the file's read (gzip included), the JSON parse, the rest of OverlayIO.read_file() (the checks and the
# schema's conversion), the key translation (OverlayKeys.bind_*), the provenance note, and the field-by-field merge --
# once into `merged` and, as today's load does for every layer under the edited file, once more into `base` -- with the
# layer's sha256 (what the compiled overlay's stamp costs). Then the compiled overlay: a whole load that compiles, one
# that reads, and the parts of the read (the file's decode, the second copy for `base`, revalidate()).
#
#     ./run.sh --headless --script tools/overlay_split_probe.gd -- --map=$(tools/store_paths.py map) [--out=FILE.json]
#
# Prints a table (ms) and, with --out, writes the numbers as JSON. Reads the layers only; the one file it writes is the
# compiled overlay's own cache entry (user://cache/products/overlay), as any load would.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

func _initialize() -> void:
	call_deferred("run")

static func ms_since(started: int) -> float:
	return (Time.get_ticks_usec() - started) / 1000.0

func run() -> void:
	var map_path: String = HeadlessWorld.require()
	if map_path.is_empty():
		quit(2)
		return
	var started: int = Time.get_ticks_usec()
	var map := MapCatalogue.new()
	if not map.load_xml(map_path):
		push_error("the map does not read: " + map.error)
		quit(1)
		return
	var map_ms: float = ms_since(started)
	var rows: Array[Dictionary] = []
	var overlay := MapOverlay.new()
	var merged: Dictionary = OverlaySchema.empty()
	var under: Dictionary = OverlaySchema.empty()
	var layers: Array[String] = MapOverlay.DEFAULTS
	for index: int in range(layers.size()):
		var path: String = layers[index]
		var row: Dictionary = {"layer": path.get_file(), "bytes": FileAccess.get_file_as_bytes(path).size()}
		started = Time.get_ticks_usec()
		var text: String = JsonFile.text_of(path)
		row["read_ms"] = ms_since(started)
		started = Time.get_ticks_usec()
		var json := JSON.new()
		json.parse(text)
		row["parse_ms"] = ms_since(started)
		started = Time.get_ticks_usec()
		var candidate: Dictionary = OverlayIO.read_file(overlay, path)
		row["read_file_ms"] = ms_since(started)
		row["checks_ms"] = maxf(0.0, row["read_file_ms"] - row["read_ms"] - row["parse_ms"])
		started = Time.get_ticks_usec()
		row["sha256"] = FileAccess.get_sha256(path).left(12)
		row["hash_ms"] = ms_since(started)
		if candidate.is_empty():
			push_error("%s does not read: %s" % [path, overlay.error])
			quit(1)
			return
		row["rooms"] = (candidate.get("rooms", {}) as Dictionary).size()
		row["spaces"] = (candidate.get("spaces", {}) as Dictionary).size()
		if FoundLayer.is_found(candidate):
			started = Time.get_ticks_usec()
			OverlayKeys.bind_found(candidate, map)
			row["bind_ms"] = ms_since(started)
			row["note_ms"] = 0.0
			row["merge_ms"] = 0.0
			row["merge_under_ms"] = 0.0
			rows.append(row)
			continue
		started = Time.get_ticks_usec()
		OverlayKeys.bind_rooms(candidate, map)
		OverlayKeys.bind_spaces(candidate, map)
		row["bind_ms"] = ms_since(started)
		started = Time.get_ticks_usec()
		overlay.note_layer(path, index, candidate)
		row["note_ms"] = ms_since(started)
		started = Time.get_ticks_usec()
		MapOverlay.layer(merged, candidate)
		row["merge_ms"] = ms_since(started)
		started = Time.get_ticks_usec()
		MapOverlay.layer(under, candidate)
		row["merge_under_ms"] = ms_since(started)
		rows.append(row)

	var totals: Dictionary = {}
	print("%-28s %9s %8s %8s %8s %8s %8s %8s %8s %8s" % ["layer", "KB", "read", "parse", "checks", "bind", "note", "merge", "+base", "sha256"])
	for row: Dictionary in rows:
		print("%-28s %9d %8.1f %8.1f %8.1f %8.1f %8.1f %8.1f %8.1f %8.1f" % [row["layer"], int(row["bytes"]) / 1024, row["read_ms"],
			row["parse_ms"], row["checks_ms"], row["bind_ms"], row["note_ms"], row["merge_ms"], row["merge_under_ms"], row["hash_ms"]])
		for key: String in ["read_ms", "parse_ms", "checks_ms", "bind_ms", "note_ms", "merge_ms", "merge_under_ms", "hash_ms"]:
			totals[key] = float(totals.get(key, 0.0)) + float(row[key])
	print("%-28s %9s %8.1f %8.1f %8.1f %8.1f %8.1f %8.1f %8.1f %8.1f" % ["TOTAL", "", totals["read_ms"], totals["parse_ms"],
		totals["checks_ms"], totals["bind_ms"], totals["note_ms"], totals["merge_ms"], totals["merge_under_ms"], totals["hash_ms"]])
	print("(read_file = read + parse + checks; the parse above is a second parse, timed alone)")

	# The compiled overlay: a load that compiles (its file taken away first), one that reads, and the parts of a read.
	var stamp: Dictionary = OverlayCompiled.stamp(layers, map)
	var product: String = LoadProduct.path_of(OverlayCompiled.PRODUCT, stamp)
	started = Time.get_ticks_usec()
	OverlayCompiled.stamp(layers, map)
	var stamp_ms: float = ms_since(started)
	DirAccess.remove_absolute(product)
	var making := MapOverlay.new()
	started = Time.get_ticks_usec()
	OverlayIO.load_files(making, layers, map, false)
	var make_ms: float = ms_since(started)
	var reading := MapOverlay.new()
	started = Time.get_ticks_usec()
	OverlayIO.load_files(reading, layers, map, false)
	var read_ms: float = ms_since(started)
	started = Time.get_ticks_usec()
	var payload: Variant = LoadProduct.read(OverlayCompiled.PRODUCT, stamp)
	var decode_ms: float = ms_since(started)
	var copy_ms: float = -1.0
	if payload is Dictionary:
		started = Time.get_ticks_usec()
		((payload as Dictionary)["merged"] as Dictionary).duplicate(true)
		copy_ms = ms_since(started)
	started = Time.get_ticks_usec()
	OverlayKeys.revalidate(reading, map)
	var revalidate_ms: float = ms_since(started)
	started = Time.get_ticks_usec()
	FoundLayer.read_land(map)
	var land_ms: float = ms_since(started)
	var size: int = FileAccess.get_file_as_bytes(product).size() if FileAccess.file_exists(product) else -1
	print("")
	print("map read %.0f ms (%d rooms)" % [map_ms, map.rooms.size()])
	print("compiled overlay: a load that compiles %.0f ms (%s), a load that reads %.0f ms (%s)" % [make_ms, making.compiled, read_ms, reading.compiled])
	print("  of a read: the stamp (hashes) %.0f ms, the file's decode %.0f ms, the copy for base %.0f ms, revalidate %.0f ms, found_land %.0f ms" % [
		stamp_ms, decode_ms, copy_ms, revalidate_ms, land_ms])
	print("  the file: %s, %.1f MB" % [product, size / 1048576.0])
	print("  %s" % OverlayCompiled.unplaced_summary(reading.unplaced))
	var out: String = HeadlessWorld.argument("out")
	if not out.is_empty():
		var report: Dictionary = {"map": map_path.get_file(), "map_ms": map_ms, "rows": rows, "totals": totals, "stamp_ms": stamp_ms,
			"compile_load_ms": make_ms, "read_load_ms": read_ms, "decode_ms": decode_ms, "copy_ms": copy_ms, "revalidate_ms": revalidate_ms,
			"found_land_ms": land_ms, "file_bytes": size, "unplaced": reading.unplaced}
		JsonFile.write(out, report)
		print("written: " + out)
	quit(0)
