# tier: map
extends "res://tests/test_support.gd"

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var map: MapCatalogue = load_real_map()
	if map == null:
		return
	var fresh := MapOverlay.new()
	check(OverlayMerge.load_files(fresh, MapOverlay.DEFAULTS.duplicate(), map, false), "the shipped layers merge: " + fresh.error)
	var folder: String = test_path("overlay_baked")
	DirAccess.make_dir_recursive_absolute(folder)
	check_eq(BakedFixture.overlay_file(fresh, map, folder), "", "the bake writes the merged overlay")
	var baked := MapOverlay.new()
	check_eq(OverlayCompiled.fill(baked, map, OverlayCompiled.read(folder)), "", "the game fills its overlay from the baked file")
	var diffs: Array[String] = []
	same_strict(baked.data, fresh.data, "data", diffs)
	same_strict(baked.base, fresh.base, "base", diffs)
	same_strict(baked.found, fresh.found, "found", diffs)
	same_strict(plain(baked.sources), plain(fresh.sources), "sources", diffs)
	same_strict(plain(baked.provenance_paths), plain(fresh.provenance_paths), "provenance_paths", diffs)
	same_strict(baked.provenance_index, fresh.provenance_index, "provenance_index", diffs)
	same_strict(baked.unplaced, fresh.unplaced, "unplaced", diffs)
	same_strict(plain(baked.warnings), plain(fresh.warnings), "warnings", diffs)
	check(diffs.is_empty(), "the baked overlay equals the merge field by field (%d differ: %s)" % [diffs.size(), "; ".join(diffs.slice(0, 12))])
	check(not is_same(baked.data, baked.base), "data and base are two copies")
	var other: MapCatalogue = MapCatalogue.new()
	other.room_table.add(room_record("no-such-room", {}))
	check(not OverlayCompiled.fill(MapOverlay.new(), other, OverlayCompiled.read(folder)).is_empty(), "a baked overlay of another map is refused")
	end_test(1 if failed else 0)

static func plain(list: Variant) -> Array:
	var result: Array = []
	result.assign(list)
	return result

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
