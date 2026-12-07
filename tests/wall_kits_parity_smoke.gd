# tier: fast
extends "res://tests/test_support.gd"

const FIXTURE: String = "res://tests/fixtures/parity/wall_kits.json"

func _initialize() -> void:
	call_deferred("run")

func leaf(found: WallKits.Leaf) -> Variant:
	if found == null:
		return null
	return [found.path.trim_prefix(WallKits.ROOT.get_base_dir() + "/").trim_suffix("." + WallKits.ROOT.get_extension()),
		[found.size.x, found.size.y, found.size.z], found.pair]

func answer(ask: String, of: Array) -> Variant:
	match ask:
		"has":
			return WallKits.has(of[0])
		"base":
			return WallKits.base(of[0])
		"has_piece":
			return WallKits.has_piece(of[0], of[1])
		"variants_of":
			return WallKits.variants_of(of[0], of[1])
		"own_colour":
			return WallKits.own_colour(of[0])
		"tint_of":
			var tint: Color = WallKits.tint_of(of[0])
			return [tint.r, tint.g, tint.b]
		"bare_outside":
			return WallKits.bare_outside(of[0])
		"outside_kit":
			return WallKits.outside_kit(of[0])
		"under_roof":
			return WallKits.under_roof(of[0])
		"face_kit":
			return WallKits.face_kit(of[0], of[1])
		"side_kit":
			return WallKits.side_kit(of[0], of[1], of[2], of[3])
		"stone_leaf":
			return WallKits.stone_leaf(of[0])
		"leaf_of":
			return leaf(WallKits.leaf_of(of[0], of[1]))
		"hangs_leaf":
			return WallKits.hangs_leaf(of[0])
		"look_row":
			var row: Dictionary = WallKits.look_row(of[0])
			return [row.get("has", []), bool(row.get("plain", false)), leaf(WallKits.leaf_from(row))]
	return "no such lookup: " + ask

func run() -> void:
	var fixture: Dictionary = JsonFile.read(FIXTURE)
	var rows: Array = fixture.get("rows", [])
	check(not rows.is_empty(), "The fixture has rows")
	var kept: Array = [WallKits.KITS, WallKits.ROOFED_KITS, WallKits.LOOK_LEAVES]
	var made: Dictionary = WallKits.table_of(fixture["table"])
	WallKits.KITS = made["kits"]
	WallKits.ROOFED_KITS = made["roofed"]
	WallKits.LOOK_LEAVES = made["look_leaves"]
	for row: Dictionary in rows:
		var found: Variant = answer(str(row["ask"]), row["of"])
		var wanted: Variant = row["is"]
		check(typeof(found) == typeof(wanted) and found == wanted, "%s%s is %s, the shared row says %s" % [row["ask"], row["of"], found, wanted])
	WallKits.KITS = kept[0]
	WallKits.ROOFED_KITS = kept[1]
	WallKits.LOOK_LEAVES = kept[2]
	end_test()
