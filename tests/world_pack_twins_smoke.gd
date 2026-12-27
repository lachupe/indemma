# tier: map
extends "res://tests/test_support.gd"


const TWINNED: Array[String] = ["world.json", "heights.json", "massifs.json", "sea_mask.json", "surface.json", "water.json",
	"edges.json.gz", "ways.json.gz", "people.json", "play_zones.json", "people_floors.json", "room_floors.json", "mouth_seats.json", "front_stairs.json", "rooms.json.gz",
	"side_banks.json"]
const ROW_FILES: Array[String] = [BakeFolder.ROOMS, BakeFolder.EDGES, BakeFolder.SIDE_BANKS]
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
		"ints": PackedInt64Array([1, -2]), "doubles": PackedFloat64Array([0.1, 2.0]), "count": 7,
		"singles": PackedFloat32Array([0.5, -1.25]), "ints32": PackedInt32Array([1, -2]), "bytes": PackedByteArray([0, 1, 255]),
		"by_int": {7: true}}

func run() -> void:
	var fixture: Variant = JsonFile.read(FIXTURE + ".json")
	if "--fixture" in OS.get_cmdline_user_args():
		var out := FileAccess.open(FIXTURE + ".bin", FileAccess.WRITE)
		out.store_buffer(var_to_bytes(fixture))
		out.close()
		print("  wrote %s.bin" % FIXTURE)
	check(var_to_bytes(fixture) == FileAccess.get_file_as_bytes(FIXTURE + ".bin"),
		"the fixture's bytes are Godot's var_to_bytes() of its JSON (the encoder's test holds bake/shared/godot_variant.py to them)")
	if "--fixture" in OS.get_cmdline_user_args():
		var native_out := FileAccess.open(NATIVE_FIXTURE, FileAccess.WRITE)
		native_out.store_buffer(var_to_bytes(native_fixture()))
		native_out.close()
		print("  wrote %s" % NATIVE_FIXTURE)
	check(var_to_bytes(native_fixture()) == FileAccess.get_file_as_bytes(NATIVE_FIXTURE),
		"the native fixture's bytes are Godot's var_to_bytes() of native_fixture() (tests/test_game_file.py holds bake/shared/game_file.py's native kinds to them)")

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
		var diffs: Array[String] = []
		if name in ROW_FILES:
			var rows: WorldRows = WorldRows.open(WorldPack.twin_of(path))
			check(rows != null and parsed is Dictionary, "%s: its row file opens" % name)
			if rows != null and parsed is Dictionary:
				var held: int = rooms_hold(rows, parsed, diffs) if name == BakeFolder.ROOMS else edges_hold(rows, parsed, diffs) \
					if name == BakeFolder.EDGES else banks_hold(rows, parsed, diffs)
				check(diffs.is_empty(), "%s: each of its %d rows, filled with the file's defaults, is its JSON row (%s)" % [name, held,
					"; ".join(diffs.slice(0, 5)) if not diffs.is_empty() else "equal"])
		else:
			same(WorldPack.read(path), parsed, name, diffs)
			check(diffs.is_empty(), "%s: the twin is what JSON.parse gives (%s)" % [name, "; ".join(diffs.slice(0, 5)) if not diffs.is_empty() else "equal"])
		var read_ms: float = (Time.get_ticks_usec() - started) / 1000.0
		json_ms += parse_ms
		twin_ms += read_ms
		print("  %s: JSON parse %.0f ms, twin read %.0f ms%s" % [name, parse_ms, read_ms,
			", %d numbers past the 17 digits Godot's JSON parse keeps (the twin holds the bake's exact value)" % _ulp_off if _ulp_off > 0 else ""])
		_ulp_off = 0
		compared += 1
	print("  %d files: JSON parse %.0f ms, twin read %.0f ms in all" % [compared, json_ms, twin_ms])
	check(compared > 0 or not FileAccess.file_exists(folder.path_join("world.json")), "the bake folder's twinned files are compared")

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

func rooms_hold(rows: WorldRows, parsed: Dictionary, diffs: Array[String]) -> int:
	var rooms: Dictionary = parsed["rooms"]
	if rows.count("rooms") != rooms.size():
		diffs.append("%d rows against %d rooms" % [rows.count("rooms"), rooms.size()])
	for id: String in rooms:
		row_holds(rows, "rooms", id, rooms[id], diffs)
	for name: String in parsed:
		if name != "rooms":
			same(rows.head(name), parsed[name], "head." + name, diffs)
	return rooms.size()

func edges_hold(rows: WorldRows, parsed: Dictionary, diffs: Array[String]) -> int:
	var edges: Array = parsed.get("edges", [])
	if rows.count("edges") != edges.size():
		diffs.append("%d rows against %d edges" % [rows.count("edges"), edges.size()])
	var faces: Dictionary = {}
	for edge: Dictionary in edges:
		faces["%s:%s" % [edge["a"], edge["dir_a"]]] = edge
		if not str(edge.get("b", "")).is_empty():
			faces["%s:%s" % [edge["b"], edge["dir_b"]]] = edge
	if rows.keys("edges").size() != faces.size():
		diffs.append("%d faces against %d" % [rows.keys("edges").size(), faces.size()])
	var seen: Dictionary = {}
	var kinds: PackedByteArray = rows.head("kinds")
	var names: Array = rows.head("kind_names")
	for face: String in faces:
		var at: int = rows.number("edges", face)
		if str(names[kinds[at]]) != str(faces[face].get("kind", "")):
			diffs.append("face %s: the kinds column says %s, the record %s" % [face, str(names[kinds[at]]), str(faces[face].get("kind", ""))])
		if not seen.has(at):
			seen[at] = true
			row_holds(rows, "edges", face, faces[face], diffs)
		elif str(rows.value("edges", face, "key")) != str(faces[face]["key"]):
			diffs.append("face %s answers the record %s" % [face, str(rows.value("edges", face, "key"))])
	if seen.size() != edges.size():
		diffs.append("%d records reached by their faces of %d" % [seen.size(), edges.size()])
	for section: String in ["doors", "exit_doors"]:
		var records: Dictionary = parsed.get(section, {})
		if rows.count(section) != records.size():
			diffs.append("%s: %d rows against %d" % [section, rows.count(section), records.size()])
		for face: String in records:
			row_holds(rows, section, face, records[face], diffs)
	same(rows.head("models"), parsed.get("models", {}), "head.models", diffs)
	same(rows.head("rooms"), parsed.get("rooms"), "head.rooms", diffs)
	return edges.size() + (parsed.get("doors", {}) as Dictionary).size() + (parsed.get("exit_doors", {}) as Dictionary).size()

func row_holds(rows: WorldRows, table: String, key: String, source: Dictionary, diffs: Array[String]) -> void:
	if diffs.size() >= 5:
		return
	var sparse: Dictionary = rows.row(table, key)
	if not rows.has(table, key):
		diffs.append("%s: no row %s" % [table, key])
		return
	for field: String in sparse:
		if not source.has(field):
			diffs.append("%s.%s: the row holds %s, its JSON row does not" % [table, key, field])
	for field: String in source:
		var base: Dictionary = rows.nested_defaults(table, field)
		if base.is_empty() or not source[field] is Dictionary:
			same(rows.value(table, key, field), source[field], "%s.%s.%s" % [table, key, field], diffs)
			continue
		var records: Dictionary = source[field]
		var held: Dictionary = TypedRead.dict_of(rows.value(table, key, field))
		if held.size() != records.size():
			diffs.append("%s.%s.%s: %d records against %d" % [table, key, field, held.size(), records.size()])
		for name: String in records:
			for inner: String in records[name]:
				same(rows.nested_value(table, key, field, name, inner), records[name][inner], "%s.%s.%s.%s.%s" % [table, key, field, name, inner], diffs)
			for inner: String in rows.nested(table, key, field, name):
				if not (records[name] as Dictionary).has(inner):
					diffs.append("%s.%s.%s.%s: the record holds %s, its JSON does not" % [table, key, field, name, inner])

static var _ulp_off: int = 0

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
				_ulp_off += 1
				return
			diffs.append("%s: %s against %s (bits %s, %s)" % [at, var_to_str(fa), var_to_str(fb), var_to_bytes(fa).hex_encode(), var_to_bytes(fb).hex_encode()])
	elif a != b:
		diffs.append("%s: %s against %s" % [at, str(a), str(b)])

static func banks_hold(rows: WorldRows, parsed: Dictionary, diffs: Array[String]) -> int:
	var table: Dictionary = parsed.get(LandRead.BANKS, {})
	if rows.count(LandRead.BANKS) != table.size():
		diffs.append("%d rows, the JSON %d" % [rows.count(LandRead.BANKS), table.size()])
	for room: Variant in table:
		var sides: Variant = rows.value(LandRead.BANKS, str(room), "sides")
		if sides == null or Array(sides) != table[room]:
			diffs.append("%s: %s, the JSON %s" % [room, str(sides), str(table[room])])
	return table.size()
