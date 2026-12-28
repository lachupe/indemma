# tier: fast
extends "res://tests/test_support.gd"

const FIXTURE: String = "res://tests/fixtures/parity/road_offsets.json"

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var rows: Dictionary = JsonFile.read(FIXTURE)
	var cases: Array = rows.get("offsets", [])
	check(not cases.is_empty() and not (rows.get("path_bytes", []) as Array).is_empty(), "The fixture has rows")
	for row: Dictionary in cases:
		var got: PackedByteArray = RoadOffsets.offsets(snapshot(row), bool(row["enabled"]), row["secrets"])
		check_eq(Array(got), wanted(row["bytes"]), "RoadOffsets.offsets: %s" % row["name"])
	for row: Dictionary in rows.get("path_bytes", []):
		check_eq(GroundModel.path_offset_byte(int(row["side"]), float(row["offset"]), float(row["width"])), int(row["byte"]),
			"GroundModel.path_offset_byte(%s)" % row)
	var watch_cases: Array = rows.get("foot_watch", [])
	check(not watch_cases.is_empty(), "The fixture has watch cases")
	for row: Dictionary in watch_cases:
		check_eq(watch_of(row), row["watch"], "GroundModel foot watch: %s" % row["name"])
	print("Road offsets parity smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

static func watch_of(row: Dictionary) -> Dictionary:
	var by_id: Dictionary = {}
	var spaces: Array = []
	for space: Dictionary in row["spaces"]:
		by_id[StringName(space["id"])] = space
		spaces.append(StringName(space["id"]))
	var rooms: Array = row["rooms"]
	var lists: Dictionary = GroundModel.watch_lists(GroundModel.space_watchers(spaces,
		func(space: StringName) -> Dictionary: return by_id[space]["front"],
		func(space: StringName) -> Array: return by_id[space]["members"],
		func(id: String) -> bool: return rooms.has(id)))
	var found: Dictionary = {}
	for space: StringName in lists:
		found[str(space)] = Array(lists[space])
	return found

static func wanted(values: Array) -> Array:
	var found: Array = []
	for value: Variant in values:
		found.append(int(value))
	return found

static func snapshot(row: Dictionary) -> Dictionary:
	var rect: Array = row["rect"]
	var dims: Array = row["dims"]
	var sides: Array[Dictionary] = []
	for side: Dictionary in row["sides"]:
		var crossing := PackedVector2Array()
		for at: Variant in side["crossing"]:
			crossing.append(MapLayout.NO_CROSSING if at == null else Vector2(float(at[0]), float(at[1])))
		var back := PackedByteArray()
		for bits: Variant in side["back"]:
			back.append(int(bits))
		sides.append({"next": PackedStringArray(side["next"]), "targets": PackedStringArray(side["targets"]), "secret": bool(side["secret"]),
			"back": back, "crossing": crossing})
	return {"id": "1", "rect": Rect2(rect[0], rect[1], rect[2], rect[3]), "dims": Vector2(dims[0], dims[1]), "sides": sides,
		"near": PackedStringArray()}
