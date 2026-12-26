# tier: fast
extends "res://tests/test_support.gd"

# The bands' bodies in C++ (native/band_body/, NativeBands; the native-bands experiment of 2026-10-09) against
# GDScript's, with no map: the random draws (RandomNumberGenerator, PCG32), RoomHedges.hedge_noise(), the ground
# (GroundHeight.room_ground_at() and drawn_height()) over random reliefs and edges of every shape the ground reads (hills,
# a raised room's lift with its sides' stretches and a bridge's abutment, a way's bed, a small climb's bank, the eased
# edge), and whole bodies of made-up hedge and rock bands on hilly ground, with an opening, a
# corner's curve, a free end, a wandering line and a room across: every piece alike (the piece, role, mesh, material
# token, transform within 1e-4, shadow), the depth, a bank's mound strips and the style a cliff leaves; plain bands and
# every finer kind the readings name (SideKindBands). configure() is held to its rules (NativeBandConfig). Fails where the
# library of this platform (Linux x86_64) is not usable; skipped where none is built or the nature kit is not installed.
#
#   ./run.sh --headless --script tests/native_bands_smoke.gd
#

var failed: bool = false
## How many made-up bands, and the kinds they cycle through: the plain band ("") and SideKindBands' finer kinds.
const BODIES: int = 60
const STYLES: Array[String] = ["", "cliff", "ruin_wall", "fence", "scree", "crag", "bank", "thorns", "brush", "wood_edge"]

func run() -> void:
	var native: Object = BandBodies.native()
	if native == null:
		# Where the library is built at all (Linux x86_64) a missing or unfit one is a failure, not a skip: the default path draws
		# with it (ARCH.6), so a gate that skipped would pass a map the player never sees. Elsewhere GDScript's body is the only one.
		if OS.has_feature("linux") and OS.has_feature("x86_64") and not OS.has_feature("web"):
			check(false, "the native bands library is not usable: %s (tools/build_native.sh, tools/worktree_setup.sh)" % BandBodies.native_missing())
			print("native_bands_smoke: %d checks, FAILED" % checks_run)
			end_test(1)
			return
		skip("the native bands library (%s) is not built for this platform" % BandBodies.LIBRARY)
		return
	configure(native)
	palettes(Callable(native, &"body"))
	draws(native)
	noise(native)
	hashes(native)
	ground(native)
	if NatureKit.available():
		bodies(native)
	else:
		print("native_bands_smoke: the nature kit is not installed; the bodies are not compared")
	print("native_bands_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)

## NativeBands.configure(): the lists and numbers GDScript's consts hold are taken whole, and a list that is missing, an extra one or a
## number that differs from C++'s is said, not drawn with.
func configure(native: Object) -> void:
	var spec: Dictionary = NativeBandConfig.spec()
	check(str(native.call(&"configure", spec)) == "", "configure() takes NativeBandConfig.spec()")
	var lists: Dictionary = (spec["lists"] as Dictionary).duplicate()
	lists.erase("flat")
	check("flat" in str(native.call(&"configure", with(spec, "lists", lists))), "a missing list is named")
	lists = (spec["lists"] as Dictionary).duplicate()
	lists["extra_kit"] = ["fern"]
	check(str(native.call(&"configure", with(spec, "lists", lists))) != "", "a list C++ does not ask for is refused")
	var numbers: Dictionary = (spec["numbers"] as Dictionary).duplicate()
	numbers["BAND_REACH"] = float(numbers["BAND_REACH"]) + 0.5
	check("BAND_REACH" in str(native.call(&"configure", with(spec, "numbers", numbers))), "a number that drifted is named")
	numbers = (spec["numbers"] as Dictionary).duplicate()
	numbers["BAND_DEPTH"] = Vector2(0.7, 2.7)
	check("BAND_DEPTH" in str(native.call(&"configure", with(spec, "numbers", numbers))), "a vector that drifted is named")
	var heights: Dictionary = (spec["tree_heights"] as Dictionary).duplicate()
	heights.erase("hedge_tree")
	check("hedge_tree" in str(native.call(&"configure", with(spec, "tree_heights", heights))), "a missing tree height is named")
	var keys: Dictionary = (spec["ctx_keys"] as Dictionary).duplicate()
	keys.erase("wooded")
	check("wooded" in str(native.call(&"configure", with(spec, "ctx_keys", keys))), "a missing ctx key is named")
	keys = (spec["ctx_keys"] as Dictionary).duplicate()
	keys["extra_key"] = "x"
	check(str(native.call(&"configure", with(spec, "ctx_keys", keys))) != "", "a ctx key C++ does not ask for is refused")
	var styles: Dictionary = (spec["styles"] as Dictionary).duplicate()
	styles.erase("crag")
	check("crag" in str(native.call(&"configure", with(spec, "styles", styles))), "a missing style is named")
	check(str(native.call(&"configure", spec)) == "", "a refused spec leaves the library configured and ready")
	ctx_key_parity()

## A copy of `spec` with `field` replaced.
static func with(spec: Dictionary, field: String, value: Variant) -> Dictionary:
	var made: Dictionary = spec.duplicate()
	made[field] = value
	return made

## The keys C++ is handed (NativeBandConfig.CTX_KEYS) are those the ctx has: every top-level key of a made ctx, and every key
## RoomBands assigns into its ctx, is a key C++ reads or one only GDScript's own code reads; every key C++ reads is in a made ctx;
## the styles are names of data/vocab side kinds (OverlaySchema.SIDE_KINDS).
func ctx_key_parity() -> void:
	var only_gdscript: Array[String] = ["near_ok", "far_ok", "across_room", "frozen"]
	var top: Dictionary = {}
	for field: String in NativeBandConfig.CTX_KEYS:
		if not (field.begins_with("fillet_") or field.begins_with("line_") or field.begins_with("across_") and field != "across_axis"
				or field.begins_with("out_")):
			top[NativeBandConfig.CTX_KEYS[field]] = true
	var rng := RandomNumberGenerator.new()
	var relief: PackedFloat32Array = random_relief(rng, 0)
	var made: Dictionary = made_ctx(1, "rock", "k", relief, PackedFloat32Array(), 1)
	for key: String in made:
		check(top.has(key) or key in only_gdscript, "made ctx key %s is neither read by C++ nor a GDScript-only key" % key)
	for key: String in top:
		check(made.has(key) or key == "ground_tone", "ctx key %s is read by C++ but a made ctx has none (ground_tone has a default)" % key)
	var source: String = FileAccess.get_file_as_string("res://src/runtime/rooms/room_bands.gd")
	var assigned := RegEx.create_from_string("\\bctx\\[\"([a-z_]+)\"\\]\\s*=[^=]")
	for found: RegExMatch in assigned.search_all(source):
		var key: String = found.get_string(1)
		check(top.has(key) or key in only_gdscript, "room_bands.gd assigns ctx[%s], which C++ is not told of" % key)
	for style: Variant in NativeBandConfig.styles().values():
		check(str(style) in OverlaySchema.SIDE_KINDS, "style %s is a side kind of OverlaySchema.SIDE_KINDS" % style)

func draws(native: Object) -> void:
	for seed: int in [0, 1, 124010, ":pools".hash(), "1:2:3:hedge:band:pitch".hash(), 4294967295, 9007199254740993]:
		var got: PackedFloat64Array = native.call(&"rng_draws", seed, 400)
		var rng := RandomNumberGenerator.new()
		rng.seed = seed
		var bad: int = 0
		for i: int in range(got.size()):
			var want: float
			match i % 4:
				0: want = rng.randf()
				1: want = rng.randf_range(-3.0, 7.0)
				2: want = float(rng.randi())
				_: want = float(rng.randi_range(1, 5))
			if got[i] != want:
				bad += 1
		check(bad == 0, "the draws of seed %d: %d of %d differ" % [seed, bad, got.size()])

## terrain.cpp's hashes against the vectors of data/vocab/hash_noise.json (the salt-free ones: C++ keeps no salted cell hash).
func hashes(native: Object) -> void:
	var spec: Dictionary = JsonFile.read(Vocab.DIR + "hash_noise.json") as Dictionary
	var bad: int = 0
	for row: Array in spec["cell_hash"]["vectors"]:
		if int(row[2]) == 0 and roundi(float(native.call(&"cell_hash", int(row[0]), int(row[1]))) * 16777215.0) != int(row[3]):
			bad += 1
	for row: Array in spec["lattice24"]["vectors"]:
		if roundi(float(native.call(&"lattice24", int(row[0]), int(row[1]))) * 16777215.0) != int(row[2]):
			bad += 1
	check(bad == 0, "terrain.cpp's cell hash and hedge lattice give the spec's vectors: %d differ" % bad)

func noise(native: Object) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var bad: int = 0
	for i: int in range(2000):
		var p := Vector2(rng.randf_range(-5000.0, 5000.0), rng.randf_range(-5000.0, 5000.0))
		if float(native.call(&"hedge_noise", p)) != RoomHedges.hedge_noise(p):
			bad += 1
	check(bad == 0, "hedge_noise: %d of 2000 points differ" % bad)

## A relief of every part the ground reads (TerrainFacts.relief_of(), MapElevation.controls_by_point()), drawn at random.
static func random_relief(rng: RandomNumberGenerator, kind: int) -> PackedFloat32Array:
	var relief := PackedFloat32Array()
	relief.append(float(rng.randi_range(-300, 300)) * Grid.SIZE)
	relief.append(float(rng.randi_range(-300, 300)) * Grid.SIZE)
	for k: int in range(9):
		relief.append(rng.randf_range(0.0, 4.6) if rng.randf() < 0.7 else 0.0)
	if kind == 3:
		relief[2] = -1.0
	var land: int = rng.randi() & ReliefMaths.LAND_MASK if rng.randf() < 0.5 else 0
	var banks: int = rng.randi() & ReliefMaths.BANK_MASK if rng.randf() < 0.3 else 0
	var ways: int = rng.randi() & ReliefMaths.WAY_MASK if rng.randf() < 0.4 else 0
	var built: int = 1 << ReliefMaths.BUILT_AT if kind == 4 else 0
	relief.append(float(land | (banks << ReliefMaths.BANK_AT) | (ways << ReliefMaths.WAY_AT) | built))
	if kind == 0:
		return relief
	# A raised room: the height it stands at, its nine, and the stretches of its sides.
	for k: int in range(9):
		relief.append(rng.randf_range(-4.0, 4.0))
	if kind >= 2:
		for side: int in range(4):
			if rng.randf() < 0.5:
				var from: float = rng.randf_range(-8.0, 2.0)
				var code: int = side + (4 if rng.randf() < 0.3 else 0) if kind < 4 else side + ReliefMaths.STRAIGHT_CODE \
					+ (ReliefMaths.RAMP_CODE if rng.randf() < 0.6 else 0)
				relief.append_array(PackedFloat32Array([code, from, from + rng.randf_range(1.0, 6.0), rng.randf_range(-3.0, 3.0),
					rng.randf_range(-3.0, 3.0), rng.randf_range(-3.0, 3.0)]))
	return relief

## An eased edge (TerrainFacts.land_edge()). No edge carries a cliff's shoulders since ARCH.15 (TerrainFacts dropped them; the
## library's shoulder_height() is dead with them and goes at its next build).
static func random_edge(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var edge := PackedFloat32Array()
	if rng.randf() < 0.25:
		return edge
	edge.append(float(rng.randi_range(-300, 300)) * Grid.SIZE)
	edge.append(float(rng.randi_range(-300, 300)) * Grid.SIZE)
	for k: int in range(ReliefMaths.EDGE_LATTICE * ReliefMaths.EDGE_LATTICE):
		edge.append(rng.randf_range(-5.0, 3.0))
	edge.append(float(rng.randi() & 511))
	edge.append(float(rng.randi() & 511) if rng.randf() < 0.3 else 0.0)
	return edge

func ground(native: Object) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	var bad_ground: int = 0
	var bad_drawn: int = 0
	var points: int = 0
	for r: int in range(240):
		var relief: PackedFloat32Array = random_relief(rng, r % 5)
		var edge: PackedFloat32Array = random_edge(rng)
		for i: int in range(40):
			var at := Vector2(rng.randf_range(-9.0, 9.0), rng.randf_range(-9.0, 9.0))
			points += 1
			if float(native.call(&"ground_height", relief, edge, at)) != GroundHeight.room_ground_at(relief, edge, at):
				bad_ground += 1
			if float(native.call(&"drawn_height", relief, edge, at)) != GroundHeight.room_drawn_at(relief, edge, at):
				bad_drawn += 1
	check(bad_ground == 0, "ground_height: %d of %d points differ" % [bad_ground, points])
	check(bad_drawn == 0, "drawn_height: %d of %d points differ" % [bad_drawn, points])

## A band's ctx as the band builder once made it, made up: side `side`, `kind`, on `relief`.
static func made_ctx(side: int, kind: String, key: String, relief: PackedFloat32Array, edge: PackedFloat32Array, variant: int) -> Dictionary:
	var normals: Array[Vector3] = [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK]
	var normal: Vector3 = normals[side]
	var axis: Vector3 = Vector3.RIGHT if side % 2 == 1 else Vector3.BACK
	var across_axis: Vector3 = Vector3.BACK if side % 2 == 1 else Vector3.RIGHT
	var into: float = -normal.dot(across_axis)
	var gaps: Array[Vector2] = []
	var openings: Array[Vector2] = []
	if variant % 3 == 1:
		openings.append(Vector2(-2.2, 2.2))
		gaps.append(openings[0])
	var foreign: Array[Rect2] = []
	var own: Array[Rect2] = []
	if variant % 4 == 2:
		own.append(Rect2(-3.0, -6.0, 2.5, 2.5))
	var fillets: Array[Dictionary] = []
	var free: Array[float] = []
	var ends := Vector2(-INF, INF)
	if variant % 2 == 1:
		var radius: float = 6.2
		fillets.append({"e": 1.0, "radius": radius, "inner": into})
		ends.y = Grid.SIZE * 0.5 - radius * (1.0 - sqrt(0.5))
	else:
		free.append(-Grid.SIZE * 0.5)
	var across: Dictionary = {}
	if variant % 3 == 2:
		across = {"normal": normal, "ground": 0.8, "relief": relief, "edge": PackedFloat32Array(), "shift": Vector2.ZERO,
			"squash": Vector2.ONE}
	var adds: Array = []
	var lines: Array[String] = []
	lines.assign(["FOREST", "BRUSH"] if variant % 2 == 0 else ["FIELD", "HILLS"])
	return {"side": side, "kind": kind, "foreign": foreign, "normal": normal, "axis": axis, "across_axis": across_axis,
		"key": key, "lift": 0.0, "gaps": gaps, "origin": Vector2(relief[0], relief[1]), "openings": openings,
		"span": Vector2(-INF, INF), "high": RoomBands.BAND_REACH, "low": -RoomBands.BAND_REACH, "near_ok": true, "far_ok": true,
		"shades": [1, 2], "stone_shades": [0, 3], "across_room": "x" if not across.is_empty() else "",
		"tones": [Color(0.8, 0.75, 0.7), Color(0.6, 0.62, 0.66)], "shore": variant % 5 == 3, "style": "", "tall": 1.0,
		"floors_apart": 0.0, "fillets": fillets, "free_ends": free, "ends": ends, "part": Vector2(-INF, INF),
		"abs_high": 4.8, "abs_low": -4.8,
		"line": {"mode": "two" if variant % 3 != 0 else "one", "plus": 1.2, "minus": 0.9, "land": variant % 3 == 0},
		"lands": lines, "wooded": variant % 2 == 0,
		"has_relief": true, "relief": relief, "land_edge": edge, "segment": Transform3D.IDENTITY, "across": across,
		"own_rects": own, "beyond": PackedFloat32Array(), "hill_mine": true, "hill_theirs": variant % 2 == 0,
		"kit": {}, "frozen": false, "out": {"adds": adds, "depth": 0.0, "missed": false}}

func palettes(body: Callable) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 13
	var valid: Dictionary = made_ctx(1, "rock", "palette", random_relief(rng, 1), PackedFloat32Array(), 1)
	for key: String in ["shades", "stone_shades", "tones"]:
		var missing: Dictionary = valid.duplicate(true)
		missing.erase(key)
		reject_palette(body, missing, "missing " + key)
		var first: Variant = (valid[key] as Array)[0]
		for malformed: Variant in [null, 3, [], [first], [first, "invalid"]]:
			var ctx: Dictionary = valid.duplicate(true)
			ctx[key] = malformed
			reject_palette(body, ctx, "%s = %s" % [key, malformed])
	check(bool(body.call(valid)), "a complete palette is accepted after malformed inputs")

func reject_palette(body: Callable, ctx: Dictionary, label: String) -> void:
	var before: Dictionary = ctx.duplicate(true)
	check(not bool(body.call(ctx)), "refuses " + label)
	check(ctx == before, "leaves the context and output intact for " + label)

func bodies(native: Object) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	var kit: Dictionary = {}
	var alike: int = 0
	var pieces: int = 0
	var strips: int = 0
	for b: int in range(BODIES):
		var relief: PackedFloat32Array = random_relief(rng, 1 + b % 2)
		# Steep now and then: the hillside's planting.
		if b % 3 == 0:
			for k: int in range(ReliefMaths.LIFT_AT + 1, ReliefMaths.LIFT_AT + 9):
				relief[k] = rng.randf_range(-6.0, 6.0)
		var edge: PackedFloat32Array = random_edge(rng) if b % 4 == 3 else PackedFloat32Array()
		var ctx: Dictionary = made_ctx(b % 4, "hedge" if b % 2 == 0 else "rock", "%d:%d:edge:band" % [b, b * 7], relief, edge, b)
		ctx["kit"] = kit
		# The finer kinds the readings name (SideKindBands), each twice and more, low, high and as they are.
		var style: String = STYLES[b % STYLES.size()]
		ctx["style"] = style
		ctx["tall"] = [1.0, 0.65, 1.4][(b / STYLES.size()) % 3]
		ctx["floors_apart"] = 1.5 if b % 5 == 0 else 0.0
		ctx["ground_tone"] = Color(0.5, 0.48, 0.3)
		var given: Dictionary = ctx.duplicate(false)
		RoomBands.band_body(ctx)
		var mine: Dictionary = given.duplicate(false)
		mine["frozen"] = true
		var adds: Array = []
		mine["out"] = {"adds": adds, "depth": 0.0, "missed": false}
		check(bool(native.call(&"body", mine)), "body %d is the C++ one's kind" % b)
		var a: Dictionary = ctx["out"]
		var tallest: float = TreeHeights.most("side_band") * maxf(1.0, float(ctx["tall"]))
		for add: Array in a["adds"]:
			if add[1] == "tree":
				var tree: float = (add[2] as Mesh).get_aabb().size.y * (add[4] as Transform3D).basis.get_scale().y
				check(tree <= tallest + 0.01, "body %d: a band's tree stands in its class: %.2f of %.2f" % [b, tree, tallest])
		var c: Dictionary = mine["out"]
		var same: bool = absf(float(a["depth"]) - float(c["depth"])) <= 1e-4 and not bool(c["missed"]) \
			and (a["adds"] as Array).size() == (c["adds"] as Array).size() and str(ctx["style"]) == str(mine["style"]) \
			and a.get("strips", []) == c.get("strips", [])
		strips += (a.get("strips", []) as Array).size()
		if same:
			for k: int in range((a["adds"] as Array).size()):
				var x: Array = a["adds"][k]
				var y: Array = c["adds"][k]
				var t: Transform3D = x[4]
				var u: Transform3D = y[4]
				if x[0] != y[0] or x[1] != y[1] or x[2] != y[2] or x[3] != y[3] or x[5] != y[5] or not t.is_equal_approx(u):
					same = false
		pieces += (a["adds"] as Array).size()
		if same:
			alike += 1
		else:
			check(false, "body %d (%s '%s', side %d): %d pieces by GDScript, %d by C++, depth %.4f vs %.4f, missed %s" % [b, ctx["kind"],
				style, b % 4, (a["adds"] as Array).size(), (c["adds"] as Array).size(), float(a["depth"]), float(c["depth"]), c["missed"]])
	print("native_bands_smoke: bodies %d of %d alike, %d pieces, %d strips" % [alike, BODIES, pieces, strips])
	check(alike == BODIES and pieces > 400, "bodies: %d of %d alike, %d pieces, %d strips" % [alike, BODIES, pieces, strips])
