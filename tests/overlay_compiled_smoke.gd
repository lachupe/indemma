# tier: map
extends "res://tests/test_support.gd"

# The shipped overlay is merged once (PERF.51, facts.json "overlay.merged", its one owner OverlayIO.merge_layer()): a load of
# the shipped layers reads the compiled overlay (OverlayCompiled, a LoadProduct) where its stamp matches and its binding
# holds on the map, and that compiled overlay is the fresh merge, field by field and type by type, on the real map. Also:
# a changed input file changes the stamp, the stamp never names the map, a key bound otherwise breaks the binding, a
# second load reads what the first kept, `data` and `base` are two copies, every key counted as unplaced is one the map
# cannot place, and a release's check reads a shipped file by its release fields alone. A compiled overlay found wrong
# is taken away. Run under run.sh (its INDEMMA_CODE_KEY): a script run without it merges fresh (LoadProduct.code_key()).
#
#   ./run.sh --headless --script tests/overlay_compiled_smoke.gd -- --map=/path/to/arda.xml

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var map: MapCatalogue = load_real_map()
	if map == null:
		return
	var layers: Array[String] = MapOverlay.DEFAULTS.duplicate()
	check(OverlayCompiled.covered(layers, false, map, MapOverlay.new()) == layers.size(), "the shipped stack is compiled whole")
	check(OverlayCompiled.covered(OverlayIO.stack(""), true, map, MapOverlay.new()) == layers.size() - 1,
		"the shipped stack with its last layer edited is compiled but for that layer")
	check(OverlayCompiled.covered([MapOverlay.REGIONS, "user://no-such-layer.json"] as Array[String], true, map, MapOverlay.new()) == 0,
		"a test's few layers are merged as they are")

	# The fresh merge: merge_layer() over the layers, no file read or kept.
	var fresh := MapOverlay.new()
	var started: int = Time.get_ticks_usec()
	var merged: OverlayIO.MergeState = OverlayIO.merge_fresh(fresh, layers, map)
	var fresh_ms: float = (Time.get_ticks_usec() - started) / 1000.0
	check(merged != null, "the shipped layers merge: " + fresh.error)
	if merged == null:
		end_test(1)
		return
	var product: String = LoadProduct.path_of(OverlayCompiled.PRODUCT, OverlayCompiled.stamp(layers), OverlayCompiled.binding_tag(merged.table))

	# A load, which reads the compiled overlay or makes it; then a second, which must read it.
	var first := MapOverlay.new()
	started = Time.get_ticks_usec()
	check(OverlayIO.load_files(first, layers, map, false), "the shipped layers load: " + first.error)
	var first_ms: float = (Time.get_ticks_usec() - started) / 1000.0
	check(first.compiled == "read" or first.compiled.begins_with("made"), "the load went through the compiled overlay (%s)" % first.compiled)
	var second := MapOverlay.new()
	started = Time.get_ticks_usec()
	check(OverlayIO.load_files(second, layers, map, false), "the shipped layers load again: " + second.error)
	var second_ms: float = (Time.get_ticks_usec() - started) / 1000.0
	check_eq(second.compiled, "read", "a second load reads what the first kept")
	print("  fresh merge %.0f ms, first load %.0f ms (%s), second load %.0f ms" % [fresh_ms, first_ms, first.compiled, second_ms])
	timing_check(second_ms < fresh_ms, "a load from the compiled overlay (%.0f ms) is faster than the merge (%.0f ms)" % [second_ms, fresh_ms])

	var wrong: bool = false
	for loaded: MapOverlay in [first, second]:
		var diffs: Array[String] = []
		same_strict(loaded.data, merged.merged, "data", diffs)
		same_strict(loaded.base, merged.merged, "base", diffs)
		same_strict(loaded.found, merged.found, "found", diffs)
		same_strict(plain(loaded.sources), plain(merged.loaded), "sources", diffs)
		same_strict(plain(loaded.provenance_paths), plain(fresh.provenance_paths), "provenance_paths", diffs)
		same_strict(loaded.provenance_index, fresh.provenance_index, "provenance_index", diffs)
		same_strict(loaded.unplaced, merged.unplaced, "unplaced", diffs)
		# The warnings of a load are the layers' reading's and then revalidate()'s, made afresh: the reading's come first.
		var read_warnings: Array = plain(fresh.warnings)
		if plain(loaded.warnings.slice(0, read_warnings.size())) != read_warnings:
			diffs.append("warnings: the reading's differ")
		check(diffs.is_empty(), "the %s load equals the fresh merge field by field (%d differ: %s)" % [
			"first" if loaded == first else "second", diffs.size(), "; ".join(diffs.slice(0, 12))])
		wrong = wrong or not diffs.is_empty()
	# A compiled overlay found wrong is taken away, so the next load (and the next run of this test) merges afresh.
	if wrong:
		LoadProduct.remove(product)
		print("  removed the compiled overlay found wrong: " + product)

	# The binding: what the file holds for. It holds on the map it was made on, and a key bound otherwise does not.
	check(OverlayCompiled.holds(merged.table, map).is_empty(), "the binding holds on the map it was made on")
	var moved: Dictionary = merged.table.duplicate(true)
	var rooms_bound: Dictionary = moved.get(OverlayKeys.ROOM, {})
	if not rooms_bound.is_empty():
		var some_key: Variant = rooms_bound.keys()[0]
		rooms_bound[some_key] = ["no-such-room", ""]
		check(not OverlayCompiled.holds(moved, map).is_empty(), "a key bound otherwise breaks the binding")
	var stamp_now: Dictionary = OverlayCompiled.stamp(layers)
	check(not var_to_str(stamp_now).contains(map.source_hash), "the stamp never names the map's hash")

	# `data` and `base` are two copies: an edit of the one leaves the other.
	var some_room: String = ""
	for key: Variant in second.data["rooms"]:
		some_room = str(key)
		break
	if not some_room.is_empty():
		(second.data["rooms"][some_room] as Dictionary)["perf51_probe"] = true
		check(not (second.base["rooms"][some_room] as Dictionary).has("perf51_probe"), "an edit of data does not reach base")

	# Every key counted as unplaced is one the map cannot place, kept in the merge as it was written.
	var placed_wrongly: Array[String] = []
	for file: Variant in second.unplaced:
		var counts: Dictionary = second.unplaced[file]
		var keys: Array = counts["keys"]
		check_eq(int(counts["mume"]) + int(counts["mm"]) + int(counts["local"]) + int(counts["old"]) + int(counts["spaces"]), keys.size(),
			"%s: the counts add up to its keys" % file)
		for key: Variant in keys:
			if map.rooms.has(str(key)):
				placed_wrongly.append("%s %s" % [file, key])
	check(placed_wrongly.is_empty(), "no key counted unplaced is a room of the map: %s" % ", ".join(placed_wrongly.slice(0, 10)))
	print("  %s" % OverlayCompiled.unplaced_summary(second.unplaced))

	# A changed input file changes the stamp; the same bytes give the same stamp.
	var probe: String = test_path("perf51_layer.json")
	check(AtomicFile.write_text(probe, "{\"a\": 1}\n") == OK, "a probe file is written")
	var named: Array[String] = [probe]
	var stamp_before: Dictionary = {"files": LoadProduct.file_hashes(named)}
	check(AtomicFile.write_text(probe, "{\"a\": 1}\n") == OK, "the probe file is written again as it was")
	check_eq(LoadProduct.key_of({"files": LoadProduct.file_hashes(named)}), LoadProduct.key_of(stamp_before), "the same bytes give the same stamp")
	check(AtomicFile.write_text(probe, "{\"a\": 2}\n") == OK, "the probe file is changed")
	check(LoadProduct.key_of({"files": LoadProduct.file_hashes(named)}) != LoadProduct.key_of(stamp_before), "a changed file changes the stamp")
	check(stamp_now.has("code") and stamp_now.has("files") and int(stamp_now["version"]) == OverlayCompiled.MERGE_VERSION,
		"the overlay's stamp names its code, its files and its version")

	# A product's file reads back by its whole stamp, and by its release fields alone where the code or files differ.
	var shipped: String = test_path("perf51_product.bin")
	var payload: Dictionary = {"rooms": {"mume:1": {"entry": {"x": 1.5, "v": Vector2(1, 2)}, "layers": PackedInt32Array([1, 2])}}}
	check(LoadProduct.write_file(shipped, "probe", stamp_now, {"version": 1}, payload) == OK, "a product's file is written")
	var read_diffs: Array[String] = []
	same_strict(LoadProduct.read_file(shipped, "probe", stamp_now, [], Callable()), payload, "payload", read_diffs)
	check(read_diffs.is_empty(), "a product's payload reads back as written, types kept: %s" % ", ".join(read_diffs.slice(0, 5)))
	var other_code: Dictionary = stamp_now.duplicate(true)
	other_code["code"] = "another"
	check(LoadProduct.read_file(shipped, "probe", other_code, [], Callable()) == null, "another code's stamp does not read it")
	check(LoadProduct.read_file(shipped, "probe", other_code, OverlayCompiled.RELEASE_FIELDS, Callable()) != null, "a release reads it by its release fields")
	check(LoadProduct.read_file(shipped, "probe", stamp_now, [], func(_header: Dictionary) -> bool: return false) == null,
		"a header the reader does not accept is not read")
	check(LoadProduct.read_file(shipped, "other", stamp_now, [], Callable()) == null, "another product does not read it")
	end_test(1 if failed else 0)

## `list` as an untyped Array, to compare lists whose element type is not the point.
static func plain(list: Variant) -> Array:
	var result: Array = []
	result.assign(list)
	return result

## Whether `a` and `b` are the same value of the same type all the way down (typed arrays' element type too): what
## differs is added to `diffs` by path, up to 50.
func same_strict(a: Variant, b: Variant, path: String, diffs: Array[String]) -> void:
	if diffs.size() >= 50:
		return
	if typeof(a) != typeof(b):
		diffs.append("%s: %s vs %s" % [path, type_string(typeof(a)), type_string(typeof(b))])
		return
	if a is Dictionary:
		var x: Dictionary = a
		var y: Dictionary = b
		if x.is_typed() != y.is_typed() or x.get_typed_key_builtin() != y.get_typed_key_builtin() \
				or x.get_typed_value_builtin() != y.get_typed_value_builtin():
			diffs.append("%s: dictionary types differ" % path)
		if x.size() != y.size():
			diffs.append("%s: %d keys vs %d" % [path, x.size(), y.size()])
		for key: Variant in x:
			if not y.has(key):
				diffs.append("%s/%s: missing" % [path, key])
				continue
			same_strict(x[key], y[key], "%s/%s" % [path, key], diffs)
		return
	if a is Array:
		var x: Array = a
		var y: Array = b
		if x.is_typed() != y.is_typed() or x.get_typed_builtin() != y.get_typed_builtin():
			diffs.append("%s: array types differ" % path)
		if x.size() != y.size():
			diffs.append("%s: %d items vs %d" % [path, x.size(), y.size()])
			return
		for i: int in range(x.size()):
			same_strict(x[i], y[i], "%s[%d]" % [path, i], diffs)
		return
	if a != b:
		diffs.append("%s: %s vs %s" % [path, var_to_str(a), var_to_str(b)])
