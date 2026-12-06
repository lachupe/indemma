extends SceneTree

# PERF.51 step 1: where the overlay's load time goes. Each shipped layer (MapOverlay.DEFAULTS) goes through the one merge,
# OverlayIO.merge_layer(), with its clock on, as today's load runs it for a layer under the edited file (into `base` too):
# read_file (the file read, the parse, the checks), the key translation (bind), the provenance note, the merge into
# `merged` and into `base`. Beside it, alone: the file's read and its JSON parse (to split read_file), and its sha256
# (what the compiled overlay's stamp costs). Then the compiled overlay's parts: the stamp, the pack, the file written and
# read back, the binding's check (OverlayCompiled.holds()), the unpack (OverlayIO.MergeState.take(), the copy for base
# in it), revalidate() and found_land.
#
#     ./run.sh --headless --script tools/overlay_split_probe.gd -- --map=$(tools/store_paths.py map) [--out=FILE.json]
#
# Prints a table (ms) and, with --out, writes the numbers as JSON. Reads the layers only; the one file it writes is a
# product file under a scratch name in user://, taken away at the end. Nothing here merges: the merge is merge_layer()'s.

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
	if not map.load_map(map_path):
		push_error("the map does not read: " + map.error)
		quit(1)
		return
	var map_ms: float = ms_since(started)
	var rows: Array[Dictionary] = []
	var overlay := MapOverlay.new()
	var state := OverlayIO.MergeState.new()
	state.table = {}
	var layers: Array[String] = MapOverlay.DEFAULTS
	var parts: Array[String] = ["read_file", "bind", "note", "merge", "merge_under"]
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
		FileAccess.get_sha256(path)
		row["hash_ms"] = ms_since(started)
		var clock: Dictionary = {}
		if not OverlayIO.merge_layer(overlay, state, path, index, map, true, false, clock):
			push_error("%s does not read: %s" % [path, overlay.error])
			quit(1)
			return
		for part: String in parts:
			row[part + "_ms"] = int(clock.get(part, 0)) / 1000.0
		row["checks_ms"] = maxf(0.0, float(row["read_file_ms"]) - float(row["read_ms"]) - float(row["parse_ms"]))
		rows.append(row)

	var columns: Array[String] = ["read_ms", "parse_ms", "checks_ms", "bind_ms", "note_ms", "merge_ms", "merge_under_ms", "hash_ms"]
	var totals: Dictionary = {}
	print("%-28s %9s %8s %8s %8s %8s %8s %8s %8s %8s" % ["layer", "KB", "read", "parse", "checks", "bind", "note", "merge", "+base", "sha256"])
	for row: Dictionary in rows:
		var cells: Array = [row["layer"], int(row["bytes"]) / 1024]
		for column: String in columns:
			cells.append(float(row.get(column, 0.0)))
			totals[column] = float(totals.get(column, 0.0)) + float(row.get(column, 0.0))
		print("%-28s %9d %8.1f %8.1f %8.1f %8.1f %8.1f %8.1f %8.1f %8.1f" % cells)
	var total_cells: Array = ["TOTAL", 0]
	for column: String in columns:
		total_cells.append(float(totals[column]))
	print("%-28s %9d %8.1f %8.1f %8.1f %8.1f %8.1f %8.1f %8.1f %8.1f" % total_cells)
	print("(read_file = read + parse + checks, timed inside merge_layer(); read and parse are timed again alone)")

	# The compiled overlay's parts, on the state just merged (the base copy above is today's, not the compile's).
	started = Time.get_ticks_usec()
	var stamp: Dictionary = OverlayCompiled.stamp(layers)
	var stamp_ms: float = ms_since(started)
	started = Time.get_ticks_usec()
	var payload: Dictionary = OverlayCompiled.pack(state, overlay)
	var pack_ms: float = ms_since(started)
	var held: Dictionary = {"version": OverlayCompiled.MERGE_VERSION, "binding": state.table}
	var scratch: String = "user://perf51-probe-%d.bin" % OS.get_process_id()
	started = Time.get_ticks_usec()
	LoadProduct.write_file(scratch, OverlayCompiled.PRODUCT, stamp, held, payload)
	var write_ms: float = ms_since(started)
	var size: int = FileAccess.get_file_as_bytes(scratch).size()
	started = Time.get_ticks_usec()
	var header: Dictionary = LoadProduct.header_of(scratch)
	var header_ms: float = ms_since(started)
	started = Time.get_ticks_usec()
	var changed: PackedStringArray = OverlayCompiled.holds((header.get("held", {}) as Dictionary).get("binding", {}), map)
	var holds_ms: float = ms_since(started)
	started = Time.get_ticks_usec()
	var read: Variant = LoadProduct.read_file(scratch, OverlayCompiled.PRODUCT, stamp, [], Callable())
	var read_ms: float = ms_since(started)
	var reading := MapOverlay.new()
	var taken := OverlayIO.MergeState.new()
	started = Time.get_ticks_usec()
	if read is Dictionary:
		taken.take(reading, read, map)
	var take_ms: float = ms_since(started)
	started = Time.get_ticks_usec()
	(taken.under as Dictionary).duplicate(true)
	var copy_ms: float = ms_since(started)
	reading.data = taken.merged
	started = Time.get_ticks_usec()
	OverlayKeys.revalidate(reading, map)
	var revalidate_ms: float = ms_since(started)
	started = Time.get_ticks_usec()
	FoundLayer.read_land(map)
	var land_ms: float = ms_since(started)
	LoadProduct.remove(scratch)
	var bound_keys: int = 0
	for kind: Variant in state.table:
		bound_keys += ((state.table as Dictionary)[kind] as Dictionary).size()
	print("")
	print("map read %.0f ms (%d rooms)" % [map_ms, map.rooms.size()])
	print("compiled overlay: stamp %.0f ms, pack %.0f ms, write %.0f ms, %.1f MB, %d keys bound" % [stamp_ms, pack_ms, write_ms,
		size / 1048576.0, bound_keys])
	print("  a read: header %.0f ms, binding check %.0f ms (%s), payload %.0f ms, unpack %.0f ms (of it the copy for base ~%.0f ms), revalidate %.0f ms, found_land %.0f ms" % [
		header_ms, holds_ms, "holds" if changed.is_empty() else "DIFFERS: " + changed[0], read_ms, take_ms, copy_ms, revalidate_ms, land_ms])
	print("  %s" % OverlayCompiled.unplaced_summary(state.unplaced))
	var out: String = HeadlessWorld.argument("out")
	if not out.is_empty():
		var report: Dictionary = {"map": map_path.get_file(), "map_ms": map_ms, "rows": rows, "totals": totals, "stamp_ms": stamp_ms,
			"pack_ms": pack_ms, "write_ms": write_ms, "file_bytes": size, "bound_keys": bound_keys, "header_ms": header_ms,
			"holds_ms": holds_ms, "payload_ms": read_ms, "unpack_ms": take_ms, "copy_ms": copy_ms, "revalidate_ms": revalidate_ms,
			"found_land_ms": land_ms, "unplaced": state.unplaced}
		JsonFile.write(out, report)
		print("written: " + out)
	quit(0)
