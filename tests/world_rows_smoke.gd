# tier: fast
extends "res://tests/test_support.gd"

const FOLDER: String = "res://tests/fixtures/world_pack/"
const FIXTURE: String = FOLDER + "rows_fixture"
const Twins = preload("res://tests/world_pack_twins_smoke.gd")

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var doc: Dictionary = JsonFile.read(FIXTURE + ".json")
	var rows: WorldRows = WorldRows.open(FIXTURE + ".var")
	check(rows != null, "the fixture written by bake/shared/game_file.py rows_file() opens")
	if rows != null:
		holds(rows, doc, "the file")
		var first: PackedByteArray = var_to_bytes(rows.row("rooms", "1"))
		check(not rows.row("rooms", "3").has("sky") and rows.row("rooms", "3").is_empty(), "a row of defaults alone is written empty")
		check(not rows.row("rooms", "1").has("tint") and rows.row("rooms", "2").has("tint"), "a row holds only what differs from its defaults")
		check(not rows.nested("rooms", "1", "exits", "north").has("road") and rows.nested("rooms", "1", "exits", "up").is_empty(),
			"a nested record holds only what differs from its defaults")
		check(rows.row("rooms", "1").is_read_only(), "a decoded row is read-only")
		rows.keep("rooms", 1)
		rows.row("rooms", "2")
		check(var_to_bytes(rows.row("rooms", "1")) == first, "a row decoded again past the cache's bound is the same row")
		check(typeof(rows.head("count")) == TYPE_FLOAT and is_same(rows.row("edges", "1:north"), rows.row("edges", "2:south")),
			"two keys of one row answer the one decoded row")
		check(rows.row("rooms", "nobody").is_empty() and rows.value("rooms", "nobody", "sky") == "open" and not rows.has("rooms", "nobody"),
			"a key the table does not hold answers its defaults")
		print("  (two errors follow: a field in neither the row nor the defaults, a head value the file lacks)")
		check(rows.value("rooms", "1", "nowhere") == null and rows.head("nothing") == null, "a field in neither is null, said once")
	var packed: WorldRows = WorldRows.open(FOLDER + "rows_packed.var")
	check(packed != null, "the fixture with rows deflated one by one opens")
	if packed != null:
		holds(packed, doc, "rows deflated one by one")
	print("  (three errors follow: no file, a file that is no row file, another version)")
	check(WorldRows.open(FOLDER + "nothing.var") == null, "no file: null, said")
	check(WorldRows.open(FOLDER + "variant_fixture.var") == null, "a file that is no row file: null, said")
	check(WorldRows.open(FOLDER + "rows_later.var") == null, "another version: refused, said")
	end_test(1 if failed else 0)

var failed: bool = false

func holds(rows: WorldRows, doc: Dictionary, what: String) -> void:
	var diffs: Array[String] = []
	Twins.same(rows.head("looks"), doc["head"]["looks"], "head.looks", diffs)
	for name: String in doc["defaults"]:
		Twins.same(rows.defaults(name), doc["defaults"][name], "defaults." + name, diffs)
	var tables: Dictionary = doc["tables"]
	for name: String in tables:
		var table: Dictionary = tables[name]
		var base: Dictionary = doc["defaults"].get(table["defaults"], {})
		var keys: Array = rows.keys(name)
		keys.sort()
		var wanted: Array = (table["keys"] as Dictionary).keys()
		wanted.sort()
		if keys != wanted or rows.count(name) != (table["rows"] as Array).size():
			diffs.append("%s: keys %s against %s" % [name, str(keys), str(wanted)])
		for key: String in table["keys"]:
			var source: Dictionary = table["rows"][int(table["keys"][key])]
			var filled: Dictionary = rows.row(name, key).merged(base)
			for field: String in table["nested"]:
				var records: Dictionary = {}
				for exit: String in filled[field]:
					records[exit] = (filled[field][exit] as Dictionary).merged(rows.nested_defaults(name, field))
					for inner: String in source[field][exit]:
						Twins.same(rows.nested_value(name, key, field, exit, inner), source[field][exit][inner], "%s.%s.%s.%s.%s" % [name, key, field, exit, inner], diffs)
				filled[field] = records
			Twins.same(filled, source, "%s.%s" % [name, key], diffs)
			for field: String in source:
				Twins.same(rows.value(name, key, field) if base.has(field) or rows.row(name, key).has(field) else null, source[field] if not table["nested"].has(field) else rows.value(name, key, field), "%s.%s.%s" % [name, key, field], diffs)
	check(diffs.is_empty(), "%s: every row filled with its defaults is the input row, and value() answers each field (%s)" % [what, "; ".join(diffs) if not diffs.is_empty() else "equal"])
