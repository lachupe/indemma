# tier: fast
extends "res://tests/test_support.gd"

const FIXTURE: String = "res://tests/fixtures/parity/wall_kits.json"
const BAKE_ONLY: Array[String] = ["keeps_to_room", "leaf_models", "model_fits", "fitted_leaf", "timber_leaf"]

func _initialize() -> void:
	call_deferred("run")

func leaf(found: WallKits.Leaf) -> Variant:
	if found == null:
		return null
	return [found.path.trim_prefix((WallKits.ROOT % WallKits.FOLDER).trim_suffix(".glb")).trim_suffix(".glb"),
		[found.size.x, found.size.y, found.size.z], found.pair]

func answer(ask: String, of: Array) -> Variant:
	match ask:
		"path_of":
			return WallKits.path_of(of[0], of[1])
		"kit_file":
			return WallKits.kit_file(of[0])
		"kit_path":
			return WallKits.kit_path(of[0])
		"mixed":
			return float(WallKits.mixed(of[0]))
		"leading_number":
			return float(str(of[0]))
		"variant":
			return WallKits.variant(of[0], of[1], of[2])
		"opening_of":
			return DoorwayOpenings.of(of[0])
		"drawn_file":
			return DoorwayOpenings.drawn_file(of[0])
		"look_gates":
			return DoorwayOpenings.look_gates()
		"ring_gates":
			return SettleRead.ring_gates()
		"ring_gate_model":
			return SettleRead.ring_gate_model(of[0], of[1])
		"packs":
			return WallKits.packs()
		"way_files":
			return WallKits.way_files()
		"has":
			return WallKits.has(of[0])
		"base":
			return WallKits.base(of[0])
		"has_piece":
			return WallKits.has_piece(of[0], of[1])
		"windows":
			return WallKits.windows()
		"windowed":
			return WallKits.windowed(of[0])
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
		"inside_kit":
			return WallKits.inside_kit(of[0])
		"is_inside":
			return WallKits.is_inside(of[0])
		"paired_face":
			return WallKits.paired_face(of[0])
		"under_roof":
			return WallKits.under_roof(of[0])
		"face_kit":
			return WallKits.face_kit(of[0], of[1])
		"side_kit":
			return WallKits.side_kit(of[0], of[1], of[2], of[3])
		"stone_leaf":
			return WallKits.stone_leaf(of[0])
		"leaf_of":
			return leaf(WallKits.leaf_of(of[0], of[1], of[2] if of.size() > 2 else ""))
		"hangs_leaf":
			return WallKits.hangs_leaf(of[0])
		"leaf_path":
			return WallKits.leaf_from(of[0]).path
		"look_row":
			var row: Dictionary = WallKits.look_row(of[0])
			return [row.get("has", []), bool(row.get("plain", false)), leaf(WallKits.leaf_from(row))]
	return "no such lookup: " + ask

func run() -> void:
	var fixture: Dictionary = JsonFile.read(FIXTURE)
	var rows: Array = fixture.get("rows", [])
	check(not rows.is_empty(), "The fixture has rows")
	JsonFile.forget()
	JsonFile._kept["fixed:" + WallKits.TABLE] = [0, 0, fixture["table"]]
	JsonFile._kept["fixed:" + DoorwayOpenings.TABLE] = [0, 0, {"openings": fixture["openings"], "leaves": fixture["leaves"]}]
	for row: Dictionary in rows:
		if str(row["ask"]) in BAKE_ONLY:
			continue
		var found: Variant = answer(str(row["ask"]), row["of"])
		var wanted: Variant = row["is"]
		check(typeof(found) == typeof(wanted) and found == wanted, "%s%s is %s, the shared row says %s" % [row["ask"], row["of"], found, wanted])
	JsonFile.forget()
	end_test()
