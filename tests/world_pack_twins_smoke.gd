# tier: fast
extends "res://tests/test_support.gd"

# The world pack's binary twins (FEAT.519, ADR 0262) hold what the game used to parse: for every twinned file of the bake folder
# (BakeFolder.folder(): data/world, or a trial's under MUME_WORLD_FINE), the twin read as the game reads it (WorldPack.read(), the
# compressed file's get_var()) deep-equals JSON.parse() of the JSON beside it, key by key and type by type, floats exactly (every
# number a float, as JSON gives it in Godot; where Godot's parse drops digits past the 17th, the twin holds the bake's exact
# value, said). Also: the encoder's fixture is the bytes Godot's own var_to_bytes() gives
# (tests/test_world_pack_twins.py holds bake/godot_variant.py to tests/fixtures/world_pack/variant_fixture.bin; `-- --fixture`
# writes that file again from this Godot), a JSON without its twin is a loud error and null, and no file is no value, quietly.
# The list of twinned files is bake/godot_variant.py TWINNED (TWINNED below; tests/test_world_pack_twins.py holds the two equal).
#
#   ./run.sh --headless --script tests/world_pack_twins_smoke.gd [-- --fixture]

const TWINNED: Array[String] = ["world.json", "heights.json", "ledges.json", "massifs.json", "sea_mask.json", "surface.json", "water.json",
	"edges.json.gz", "ways.json.gz", "people.json", "play_zones.json", "room_floors.json", "mouth_seats.json", "front_stairs.json", "rooms.json.gz"]
const FIXTURE: String = "res://tests/fixtures/world_pack/variant_fixture"

const NATIVE_FIXTURE: String = "res://tests/fixtures/world_pack/native_fixture.bin"

func _initialize() -> void: call_deferred("run")

static func native_fixture() -> Dictionary:
	return {"vec3i": Vector3i(1, -2, 3), "vec3": Vector3(0.5, -1.25, 3.0), "vec2": Vector2(0.5, 2.0), "vec2i": Vector2i(4, -5),
		"vec4": Vector4(1.0, 2.0, 3.0, 4.0), "rect": Rect2(1.0, 2.0, 3.0, 4.0), "colour": Color(0.5, 0.25, 1.0, 1.0),
		"transform": Transform3D(Basis(Vector3(1.0, 2.0, 3.0), Vector3(4.0, 5.0, 6.0), Vector3(7.0, 8.0, 9.0)), Vector3(10.0, 11.0, 12.0)),
		"name": &"space:inn", "strings": PackedStringArray(["", "abc", "\u00e9", "abcd"]),
		"vec2s": PackedVector2Array([Vector2(1.0, 2.0), Vector2(3.0, 4.0)]), "vec3s": PackedVector3Array([Vector3(1.0, 2.0, 3.0)]),
		"colours": PackedColorArray([Color(0.5, 0.25, 1.0, 1.0)]), "cells": {Vector3i(1, 2, 3): ["7"], Vector2i(4, 5): 2},
		"ints": PackedInt64Array([1, -2]), "doubles": PackedFloat64Array([0.1, 2.0]), "count": 7}

func run() -> void:
	var fixture: Variant = JsonFile.read(FIXTURE + ".json")
	if "--fixture" in OS.get_cmdline_user_args():
		var out := FileAccess.open(FIXTURE + ".bin", FileAccess.WRITE)
		out.store_buffer(var_to_bytes(fixture))
		out.close()
		print("  wrote %s.bin" % FIXTURE)
	check(var_to_bytes(fixture) == FileAccess.get_file_as_bytes(FIXTURE + ".bin"),
		"the fixture's bytes are Godot's var_to_bytes() of its JSON (the encoder's test holds bake/godot_variant.py to them)")
	if "--fixture" in OS.get_cmdline_user_args():
		var native_out := FileAccess.open(NATIVE_FIXTURE, FileAccess.WRITE)
		native_out.store_buffer(var_to_bytes(native_fixture()))
		native_out.close()
		print("  wrote %s" % NATIVE_FIXTURE)
	check(var_to_bytes(native_fixture()) == FileAccess.get_file_as_bytes(NATIVE_FIXTURE),
		"the native fixture's bytes are Godot's var_to_bytes() of native_fixture() (tests/test_world_pack_twins.py holds the encoder's native kinds to them)")

	var folder: String = BakeFolder.folder()
	var compared: int = 0
	var json_ms: float = 0.0
	var twin_ms: float = 0.0
	for name: String in TWINNED:
		var path: String = folder.path_join(name)
		if not FileAccess.file_exists(path):
			print("  %s: not in %s" % [name, folder])
			continue
		var started: int = Time.get_ticks_usec()
		var parsed: Variant = JsonFile.read(path)
		var parse_ms: float = (Time.get_ticks_usec() - started) / 1000.0
		started = Time.get_ticks_usec()
		var twin: Variant = WorldPack.read(path)
		var read_ms: float = (Time.get_ticks_usec() - started) / 1000.0
		json_ms += parse_ms
		twin_ms += read_ms
		var diffs: Array[String] = []
		same(twin, parsed, name, diffs)
		check(diffs.is_empty(), "%s: the twin is what JSON.parse gives (%s)" % [name, "; ".join(diffs.slice(0, 5)) if not diffs.is_empty() else "equal"])
		print("  %s: JSON parse %.0f ms, twin read %.0f ms%s" % [name, parse_ms, read_ms,
			", %d numbers past the 17 digits Godot's JSON parse keeps (the twin holds the bake's exact value)" % _ulp_off if _ulp_off > 0 else ""])
		_ulp_off = 0
		compared += 1
	print("  %d files: JSON parse %.0f ms, twin read %.0f ms in all" % [compared, json_ms, twin_ms])
	check(compared > 0 or not FileAccess.file_exists(folder.path_join("world.json")), "the bake folder's twinned files are compared")

	# The rules of the reader, on made-up files.
	var dir: String = test_path("world_pack_twins")
	DirAccess.make_dir_recursive_absolute(dir)
	check(WorldPack.read(dir.path_join("nothing.json")) == null and not WorldPack.exists(dir.path_join("nothing.json")),
		"no file and no twin: no value, quietly")
	AtomicFile.write_text(dir.path_join("alone.json"), "{\"a\": 1}")
	check(WorldPack.exists(dir.path_join("alone.json")), "a JSON without its twin is there")
	print("  (an error follows: a JSON without its twin)")
	check(WorldPack.read(dir.path_join("alone.json")) == null, "a JSON without its twin reads as nothing (and an error names the step)")
	check(WorldPack.twin_of("res://data/world/edges.json.gz") == "res://data/world/edges.var" and WorldPack.twin_of("a/world.json") == "a/world.var",
		"the twin's name is the JSON's without .json(.gz), with .var")
	end_test(1 if failed else 0)

var failed: bool = false

## Floats where Godot's JSON parse of the same text dropped digits past the 17th (same()).
static var _ulp_off: int = 0

## Type and value, key by key and item by item; floats exactly, but where Godot's own parse drops digits past the 17th.
static func same(a: Variant, b: Variant, at: String, diffs: Array[String]) -> void:
	if diffs.size() >= 5:
		return
	if typeof(a) != typeof(b):
		diffs.append("%s: %s against %s" % [at, type_string(typeof(a)), type_string(typeof(b))])
		return
	if a is Dictionary:
		var da: Dictionary = a
		var db: Dictionary = b
		if da.size() != db.size():
			diffs.append("%s: %d keys against %d" % [at, da.size(), db.size()])
		for key: Variant in db:
			if not da.has(key):
				diffs.append("%s: no key %s" % [at, str(key)])
			else:
				same(da[key], db[key], "%s.%s" % [at, str(key)], diffs)
	elif a is Array:
		var la: Array = a
		var lb: Array = b
		if la.size() != lb.size():
			diffs.append("%s: %d items against %d" % [at, la.size(), lb.size()])
			return
		for i: int in la.size():
			same(la[i], lb[i], "%s[%d]" % [at, i], diffs)
	elif a is float:
		var fa: float = a
		var fb: float = b
		if not (fa == fb or (is_nan(fa) and is_nan(fb))):
			if absf(fa - fb) <= maxf(1.0e-17, 1.0e-15 * absf(fa)):
				# Godot's JSON parse keeps about 17 digits, the zeros after the point counted (core/io/json.cpp: String::to_float):
				# a number written with more (0.000661849975585938, a float32 value printed whole, in ways.json.gz) loses its last
				# digits (0.00066184997558593). The twin holds the value the bake wrote, Python's correctly rounded parse
				# (bake/godot_variant.py check holds it so); here it is counted and said, any larger difference fails.
				_ulp_off += 1
				return
			diffs.append("%s: %s against %s (bits %s, %s)" % [at, var_to_str(fa), var_to_str(fb), var_to_bytes(fa).hex_encode(), var_to_bytes(fb).hex_encode()])
	elif a != b:
		diffs.append("%s: %s against %s" % [at, str(a), str(b)])
