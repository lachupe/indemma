# tier: fast
extends "res://tests/test_support.gd"

# The shared vocabularies (ARCH.6, data/vocab/*.json): that Vocab reads each file as written, and that the client's sources hold no
# copy of their own (the files' terrain sets and step patterns written out). tests/test_vocab_parity.py is the Python twin
# (bake/vocab.py and the bake's names against the same files).
#
#   ./run.sh --headless --script tests/vocab_parity_smoke.gd

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func same(label: String, got: Array, want: Array) -> void:
	checks_run += 1
	if got != want:
		failed = true
		printerr("FAIL %s: got %s, want %s" % [label, got, want])

func file_array(name: String, key: String) -> Array:
	var raw: Variant = JsonFile.read(Vocab.DIR + name + ".json")
	var out: Array = []
	for item: Variant in (raw as Dictionary)[key]:
		out.append(str(item))
	return out

func sorted_names(names: Variant) -> Array:
	var out: Array = []
	for name: Variant in names:
		out.append(str(name))
	out.sort()
	return out

## The client's consts that hold a set of the terrain file (a const cannot call Vocab): each the file's set, as a set.
func run_water_consts() -> void:
	var held: Dictionary = {
		"RoomWays.WATER_TERRAINS": [RoomWays.WATER_TERRAINS, "water_and_under"],
		"SkyRule.WATER_TERRAIN": [SkyRule.WATER_TERRAIN, "water_and_under"],
		"RoomHedges.HEDGE_WET": [RoomHedges.HEDGE_WET, "water_and_under"],
		"EdgeRules.WATER": [EdgeRules.WATER, "water_and_under"],
		"OneWayKind.WATERY": [OneWayKind.WATERY, "water_and_under"],
		"WaterReaches.REACH_TERRAINS": [load("res://src/runtime/world/water_reaches.gd").REACH_TERRAINS, "water"],
		"GroundHeight.SWUM_TERRAINS": [GroundHeight.SWUM_TERRAINS, "open_water"],
		"FleeRisk.WATER": [FleeRisk.WATER, "water_deep_and_under"],
	}
	for label: String in held:
		same(label, sorted_names(held[label][0]), sorted_names(Vocab.terrain(str(held[label][1]))))

func run_directions() -> void:
	var spec: Dictionary = JsonFile.read(Vocab.DIR + "directions.json") as Dictionary
	var order: Array = file_array("directions", "order")
	checks_run += 1
	if order.size() != 6 or sorted_names(order) != ["down", "east", "north", "south", "up", "west"]:
		failed = true
		printerr("FAIL directions.json: order is not the six ways: %s" % [order])
	same("Vocab.directions()", Array(Vocab.directions()), order)
	same("Vocab.directions(4)", Array(Vocab.directions(4)), order.slice(0, 4))
	for name: String in order:
		var letter: String = str((spec["letter"] as Dictionary)[name])
		var back: String = str((spec["opposite"] as Dictionary)[name])
		same("letters %s" % name, [Vocab.letters()[name]], [letter])
		same("opposite %s" % name, [Vocab.opposite()[name]], [back])
		same("opposite of opposite %s" % name, [str((spec["opposite"] as Dictionary)[back])], [name])
	same("Reach.DIRECTIONS", Array(Reach.DIRECTIONS), order)
	var compass: Dictionary = Vocab.opposite(4)
	same("PathRules.OPPOSITE", sorted_names(PathRules.OPPOSITE.keys()), sorted_names(compass.keys()))
	for name: String in PathRules.OPPOSITE:
		same("PathRules.OPPOSITE %s" % name, [PathRules.OPPOSITE[name]], [compass[name]])

## data/vocab/hash_noise.json: ValueHash gives the spec's vectors (tests/test_vocab_parity.py recomputes them from the spec's constants).
func run_hashes() -> void:
	var spec: Dictionary = JsonFile.read(Vocab.DIR + "hash_noise.json") as Dictionary
	for row: Array in spec["cell_hash"]["vectors"]:
		same("ValueHash.cell%s" % [row.slice(0, 3)], [roundi(ValueHash.cell(int(row[0]), int(row[1]), int(row[2])) * 16777215.0)], [int(row[3])])
	for row: Array in spec["lattice"]["vectors"]:
		same("ValueHash.lattice%s" % [row.slice(0, 3)], [roundi(ValueHash.lattice(int(row[0]), int(row[1]), int(row[2])) * 65535.0)], [int(row[3])])
	for row: Array in spec["lattice24"]["vectors"]:
		same("ValueHash.lattice24%s" % [row.slice(0, 2)], [roundi(ValueHash.lattice24(int(row[0]), int(row[1])) * 16777215.0)], [int(row[2])])

# The hashes as the copies they replaced worked them (git c6918be87), over negative, large and 64-bit values: the replacement is the
# same function (ARCH.6). Written here once so that a later edit to ValueHash cannot change a noise's output without this going red.
static func old_mul32(a: int, b: int) -> int:
	return (a * (b & 0xFFFF) + (((a * (b >> 16)) & 0xFFFF) << 16)) & 0xFFFFFFFF

static func old_terrain_edge_hash(x: int, y: int) -> float:
	var h: int = old_mul32(x & 0xFFFFFFFF, 1597334677) ^ old_mul32(y & 0xFFFFFFFF, 3812015801)
	h ^= h >> 15
	h = old_mul32(h, 2246822519)
	h ^= h >> 13
	return float(h & 16777215) / 16777215.0

static func old_zone_edge_hash(x: int, y: int) -> float:
	var h: int = (((x & 0xFFFFFFFF) * 1597334677) & 0xFFFFFFFF) ^ (((y & 0xFFFFFFFF) * 3812015801) & 0xFFFFFFFF)
	h ^= h >> 15
	h = (h * 2246822519) & 0xFFFFFFFF
	h ^= h >> 13
	return float(h & 16777215) / 16777215.0

static func old_salted(a: int, b: int, salt: int) -> float:
	var h: int = ((a * 1597334677) ^ (b * 3812015801) ^ (salt * 2654435761)) & 0xFFFFFFFF
	h ^= h >> 15
	h = (h * 2246822519) & 0xFFFFFFFF
	h ^= h >> 13
	return float(h & 16777215) / 16777215.0

static func old_lattice(i: int, j: int, offset: int) -> float:
	var h: int = (i * 374761393 + j * 668265263 + offset) & 0x7FFFFFFF
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7FFFFFFF
	return float((h ^ (h >> 16)) & 0xFFFF) / 65535.0

static func old_lattice24(x: int, y: int) -> float:
	var h: int = (x * 374761393 + y * 668265263) & 0xFFFFFFFF
	h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
	h = h ^ (h >> 16)
	return float(h & 0xFFFFFF) / float(0xFFFFFF)

func run_old_copies() -> void:
	var values: Array[int] = [0, 1, -1, 2, -2, 7, -3, 300, -300, 4095, -4096, 65535, 65536, 123456789, -987654321, 2147483647,
		-2147483648, 4294967295, 4294967296, -4294967296, 9007199254740993, 4611686018427387904, -4611686018427387904]
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for k: int in 40:
		values.append(rng.randi() - 2147483648)
		values.append(rng.randi_range(-5000, 5000))
		values.append((rng.randi() << 20) ^ rng.randi())
	var wrong: Dictionary = {}
	for a: int in values:
		for b: int in values:
			var cell: float = ValueHash.cell(a, b)
			if old_terrain_edge_hash(a, b) != cell:
				wrong["TerrainFacts.edge_hash (mul32)"] = true
			if old_zone_edge_hash(a, b) != cell:
				wrong["ZoneMap.edge_hash"] = true
			if old_salted(a, b, 0) != cell:
				wrong["WaterCrash._seed"] = true
			for salt: int in [1, 5, -7, 99, 1013904223, 2147483647, 4294967295]:
				if old_salted(a, b, salt) != ValueHash.cell(a, b, salt):
					wrong["salted (waterfalls, lips, cover)"] = true
			if old_lattice(a, b, 0) != ValueHash.lattice(a, b):
				wrong["LayoutLand.lattice"] = true
			if old_lattice(a, b, 1013904223) != ValueHash.lattice(a, b, 1013904223):
				wrong["ObjectBridges.rock_lattice"] = true
			if old_lattice24(a, b) != ValueHash.lattice24(a, b):
				wrong["RoomHedges.hedge_lattice"] = true
	checks_run += 1
	if not wrong.is_empty():
		failed = true
		printerr("FAIL ValueHash differs from the copy it replaced: %s" % [wrong.keys()])

func run() -> void:
	run_old_copies()
	run_hashes()
	for kind: String in ["enclosed", "enclosed_terrain", "water", "water_and_under", "open_water", "water_deep_and_under", "natural", "closed_to_open_door", "rock_look", "surround_skipped"]:
		var want: Array = file_array("terrain_kinds", kind)
		checks_run += 1
		if want.is_empty():
			failed = true
			printerr("FAIL terrain_kinds.json: %s is empty" % kind)
		same("Vocab.terrain(%s)" % kind, Array(Vocab.terrain(kind)), want)
	run_water_consts()
	run_directions()
	var steps: Dictionary = (JsonFile.read(Vocab.DIR + "step_words.json") as Dictionary)["elevation"]
	var rows: Array = steps["rows"]
	checks_run += 1
	if rows.size() != 4:
		failed = true
		printerr("FAIL step_words.json: elevation has %d rows, 4 expected" % rows.size())
	var want_rows: Array = []
	for row: Dictionary in rows:
		want_rows.append([str(row["word"]), float(row["step"]), str(row["pattern"])])
		RegEx.create_from_string(str(row["pattern"]))
		var compiled: RegEx = RegEx.create_from_string(str(row["pattern"]))
		checks_run += 1
		if compiled == null or not compiled.is_valid():
			failed = true
			printerr("FAIL step_words.json: %s pattern does not compile" % row["word"])
	same("Vocab.step_rows", Vocab.step_rows("elevation"), want_rows)
	checks_run += 1
	if not is_equal_approx(Vocab.step_default("elevation"), float(steps["default"])):
		failed = true
		printerr("FAIL Vocab.step_default %s != file %s" % [Vocab.step_default("elevation"), steps["default"]])
	var sources: Array[String] = ["res://src/shared/map/height/map_elevation.gd", "res://src/runtime/rooms/room_borders.gd", "res://src/runtime/rooms/face_dressing.gd", "res://src/runtime/rooms/soil_skirt.gd"]
	for path: String in sources:
		var text: String = FileAccess.get_file_as_string(path)
		for kind: String in ["water_and_under", "open_water", "natural"]:
			var names: Array = file_array("terrain_kinds", kind)
			var literal: String = "[" + ", ".join(names.map(func(n: Variant) -> String: return "\"%s\"" % n)) + "]"
			checks_run += 1
			if text.contains(literal):
				failed = true
				printerr("FAIL %s writes the %s set out: %s" % [path, kind, literal])
		for row: Dictionary in rows:
			checks_run += 1
			if text.contains(str(row["pattern"]).replace("\\", "\\\\")):
				failed = true
				printerr("FAIL %s writes a step pattern out" % path)
	print("vocab_parity_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)
