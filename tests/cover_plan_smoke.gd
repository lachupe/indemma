# tier: fast
extends "res://tests/test_support.gd"

# The land cover's near pieces (FEAT.290 cover detail; CoverPlan, CoverClutter) on a made-up cover map: a field's crops stand on its ridges'
# middle lines, straight across the plot and never on its headland; an orchard's trees in a grid; every accent's plant inside the patch the
# shader's mask draws there (CoverPlan.accent_mask(), cover_accents()'s); counted accents keep their count; nothing outside its cell; the plan is
# the same each time; the row step rides in the base texel's kind bits (CoverCodecs); the bake's maps keep pieces off water and paths.
# FIX.572: the kind tables' texture (CoverCodecs.tables_texture()) holds every table value where the land's shader reads it.
# FEAT.298: the one placer (PiecePlacer) is deterministic, honours the amounts (counted exactly n near and far, littered far more, few a
# fixed count), ranks a near share 1 / count_far and the rest on the dial's starts; a vine row never thins; nothing taller than
# ActiveArea.LOW on a room's active area or its ways; the near grass stands on the land's own grass where no reading is, and never on the
# classes' water or roads, nor on a field's plot; a budget trims rank-fill pieces first and never counted ones.
# FEAT.306 step 3: every standing cover kind has its data row (PiecePlacer.kind_row(), data/render/piece_kinds.json) and a dial class
# that changes it with the dial; every piece the plan stands has a row; a mixed-in kind takes its host's class; a field's pieces show
# never fewer far off than near.
#
#   ./run.sh --headless --script tests/cover_plan_smoke.gd

const WorldTerrainScript = preload("res://src/runtime/world/world_terrain.gd")
const CoverClutterScript = preload("res://src/runtime/world/cover_clutter.gd")

const WEST: int = 0
const NORTH: int = 10

func base(kind: String, kind_b: String, share: float, state: String, variant: int, row: int) -> PackedByteArray:
	var a: int = CoverCodecs.BASE_KINDS.find(kind)
	var b: int = CoverCodecs.BASE_KINDS.find(kind_b)
	return PackedByteArray([a | ((row >> 3) << CoverCodecs.ROW_SHIFT), b | ((row & 7) << CoverCodecs.ROW_SHIFT), roundi(share * 255.0),
		CoverCodecs.STATES.find(state) | (variant << CoverCodecs.VARIANT_SHIFT)])

func accent(kind: String, size: String) -> int:
	return CoverCodecs.ACCENT_KINDS.find(kind) | (CoverCodecs.SIZES.find(size) << CoverCodecs.ACCENT_SIZE_SHIFT) | CoverCodecs.ACCENT_SEEDED

## The region texel: kinds A and B, A's share, the room's patch class (CoverCodecs.PATCHES).
func region(kind: String, kind_b: String, share: float, patch: String) -> PackedByteArray:
	return PackedByteArray([CoverCodecs.BASE_KINDS.find(kind), CoverCodecs.BASE_KINDS.find(kind_b), roundi(share * 255.0), CoverCodecs.PATCHES.find(patch)])

## A cell's three texels; with no region given, the cell's own kinds (grass round a field) and no patch.
func put(image: Image, c: Vector2i, tx: PackedByteArray, accents: Array = [], reg: PackedByteArray = PackedByteArray()) -> void:
	var T: int = CoverCodecs.TEXELS_PER_CELL
	image.set_pixel(c.x * T, c.y, Color8(tx[0], tx[1], tx[2], tx[3]))
	var acc := [0, 0, 0, 0]
	for k: int in range(accents.size()):
		acc[k] = accents[k]
	image.set_pixel(c.x * T + 1, c.y, Color8(acc[0], acc[1], acc[2], acc[3]))
	if reg.is_empty():
		var g: int = CoverCodecs.BASE_KINDS.find("grass")
		reg = PackedByteArray([g, g, 255, 0]) if CoverCodecs.is_crop(tx[0] & CoverCodecs.KIND_MASK) \
			else PackedByteArray([tx[0] & CoverCodecs.KIND_MASK, tx[1] & CoverCodecs.KIND_MASK, tx[2], 0])
	image.set_pixel(c.x * T + CoverCodecs.REGION_TEXEL, c.y, Color8(reg[0], reg[1], reg[2], reg[3]))

func run() -> void:
	var cover := Image.create(6 * CoverCodecs.TEXELS_PER_CELL, 3, false, Image.FORMAT_RGBA8)
	put(cover, Vector2i(0, 0), base("crop_grain", "crop_grain", 1.0, "growing", 0, 10))
	put(cover, Vector2i(1, 0), base("crop_grain", "crop_grain", 1.0, "harvested", CoverCodecs.VARIANT_STUBBLE, 0))
	put(cover, Vector2i(2, 0), base("vineyard", "vineyard", 1.0, "growing", 0, 16))
	put(cover, Vector2i(3, 0), base("orchard", "orchard", 1.0, "growing", 0, 8))
	put(cover, Vector2i(4, 0), base("crop_vegetables", "crop_vegetables", 1.0, "growing", 0, 40))
	put(cover, Vector2i(0, 1), base("heath", "grass", 0.7, "growing", 0, 0), [accent("gorse", "patches"), accent("nettles", "whole")])
	put(cover, Vector2i(1, 1), base("tall_grass", "tall_grass", 1.0, "growing", 0, 0), [accent("boulders", "few"), accent("fallen_trees", "patches")])
	put(cover, Vector2i(2, 1), base("marsh_grass", "mud", 0.8, "growing", 0, 0), [accent("reeds", "patches")])
	put(cover, Vector2i(3, 1), base("meadow", "meadow", 1.0, "growing", 0, 0), [accent("wildflowers", "whole"), accent("brambles", "few")])
	var noise: Image = WorldTerrainScript.noise_image()
	var src := CoverPlan.Source.new(cover, noise, WEST, NORTH)
	var detail: Dictionary = CoverPlan.DETAIL["normal"]

	# the codec: the row step and the kinds come back apart
	var split: Dictionary = CoverCodecs.split_base(src.base(Vector2i(0, 0))[0], src.base(Vector2i(0, 0))[1], 255, 0)
	check_eq(split["row"], 10, "the row step rides in the kinds' top bits")
	check_eq(CoverCodecs.BASE_KINDS[split["a"]], "crop_grain", "the kind is the low five bits")

	var plans: Dictionary = {}
	var started: int = Time.get_ticks_usec()
	for x: int in range(5):
		for y: int in range(2):
			var c := Vector2i(x, y)
			plans[c] = CoverPlan.plan_cell(src, c, detail)
			check(plans[c] == CoverPlan.plan_cell(src, c, detail), "cell %s plans the same each time" % c)
			for row: Array in plans[c]:
				check(CoverPlan.cell_box(src, c).grow(0.01).has_point(row[1]), "%s of cell %s stands in its cell" % [row[0], c])

	var pieces: int = 0
	for c: Vector2i in plans:
		pieces += (plans[c] as Array).size()
	# twice each (the sameness check): the plan's cost a cell, for the worker's budget (printed, no check: timings warn only)
	print("Cover plan: %d pieces in 10 cells, %.1f ms a cell" % [pieces, (Time.get_ticks_usec() - started) / 20000.0])

	# a field's crops on its ridges' middles, straight, inside the plot
	for c: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(4, 0)]:
		var tx: PackedByteArray = src.base(c)
		var frame: Array = CoverPlan.rows_of(tx)
		var inset: float = CoverPlan.SIZE * (0.5 - CoverCodecs.FIELD_MARGIN)
		var middle: Vector2 = CoverPlan.cell_middle(src, c)
		var on_rows: int = 0
		var lines: Dictionary = {}
		for row: Array in plans[c]:
			if not row[0] in ["stalks", "stubble", "leafy", "veg_bed", "stook", "haycock"]:
				continue
			var p: Vector2 = row[1]
			var across: float = CoverPlan.row_across(tx, p) - float(frame[3]) * 0.5
			check(absf(across - roundf(across)) < 1e-3, "%s at %s stands on a ridge's middle line (%.4f)" % [row[0], p, across])
			check(absf(p.x - middle.x) <= inset and absf(p.y - middle.y) <= inset, "%s at %s inside the plot, not on its headland" % [row[0], p])
			lines[roundi(across)] = true
			on_rows += 1
		check(on_rows > 100, "field %s stands crops (%d)" % [c, on_rows])
		check(lines.size() >= 8, "field %s has its rows (%d lines)" % [c, lines.size()])
	var harvested: Array = plans[Vector2i(1, 0)].map(func(r: Array) -> String: return r[0])
	check("stubble" in harvested and ("stook" in harvested or "haycock" in harvested), "a harvested field stands stubble and stooks")
	check(not "stalks" in harvested, "a harvested field stands no growing stalks")
	var vines: int = plans[Vector2i(2, 0)].filter(func(r: Array) -> bool: return r[0] == "vine_row").size()
	check(vines >= 10, "a vineyard stands its vine rows (%d)" % vines)
	var trees: Array = plans[Vector2i(3, 0)].filter(func(r: Array) -> bool: return r[0] == "apple_tree")
	check(trees.size() >= 4 and trees.size() <= 16, "an orchard stands a grid of trees (%d)" % trees.size())
	# a regular grid along the field's rows: every tree on a row line and a column line of its spacing (a hair of jitter)
	var o_frame: Array = CoverPlan.rows_of(src.base(Vector2i(3, 0)))
	var o_mid: Vector2 = CoverPlan.cell_middle(src, Vector2i(3, 0))
	var jitter: float = float(PiecePlacer.kind_row("apple_tree")["jitter"])
	for t: Array in trees:
		var p: Vector2 = t[1] - o_mid
		var a: float = p.dot(o_frame[1]) / float(o_frame[2]) - 0.5
		var l: float = p.dot(o_frame[0]) / float(o_frame[2]) - 0.5
		check(absf(a - roundf(a)) <= jitter + 1e-3 and absf(l - roundf(l)) <= jitter + 1e-3,
			"an orchard tree at %s stands on its grid (%.3f, %.3f)" % [p, a, l])
	var leaves: int = plans[Vector2i(2, 0)].filter(func(r: Array) -> bool: return r[0] == "vine_leaf").size()
	check(leaves >= 30, "a vineyard's rows are in leaf (%d clumps)" % leaves)
	check(plans[Vector2i(3, 0)].all(func(r: Array) -> bool: return r[0] != "stalks" and r[0] != "leafy"), "an orchard has no crop rows")

	# accents' plants inside the shader's patches
	var by_piece: Dictionary = {}
	for kind: String in CoverPlan.ACCENT_PIECES:
		for piece: String in CoverPlan.ACCENT_PIECES[kind]:
			by_piece[piece] = CoverCodecs.ACCENT_KINDS.find(kind)
	var accented: int = 0
	for c: Vector2i in [Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1)]:
		for row: Array in plans[c]:
			if not by_piece.has(row[0]) or row[0] in ["reed", "stone"] and c != Vector2i(2, 1):
				continue
			var kind: int = by_piece[row[0]]
			var mask: float = CoverPlan.mask_at(src, row[1], kind)
			check(mask >= CoverPlan.MASK_KEEP, "%s at %s stands inside its patch (mask %.2f)" % [row[0], row[1], mask])
			accented += 1
	check(accented > 20, "the accents stand plants (%d)" % accented)
	var fallen: Array = plans[Vector2i(1, 1)].filter(func(r: Array) -> bool: return r[0] == "fallen_tree")
	check(fallen.size() >= 1 and fallen.size() <= int(CoverCodecs.ACCENT_COUNTS["fallen_trees"][1]), "counted fallen trees keep their count (%d)" % fallen.size())
	check(fallen.all(func(r: Array) -> bool: return float(r[5]) == 0.0), "counted pieces are all near ranks: the same count at every t")
	var heather: int = plans[Vector2i(0, 1)].filter(func(r: Array) -> bool: return r[0] == "heather").size()
	check(heather > 10, "heath stands heather tufts (%d)" % heather)

	# the region and the rooms' own patches (cover_read(), ported as read()): the region runs through, a room's own ground a patch round its middle
	var land := Image.create(8 * CoverCodecs.TEXELS_PER_CELL, 8, false, Image.FORMAT_RGBA8)
	var heath_region: PackedByteArray = region("heath", "heath", 1.0, "none")
	for cy: int in range(8):
		for cx: int in range(8):
			put(land, Vector2i(cx, cy), base("heath", "heath", 1.0, "growing", 0, 0), [], heath_region)
	put(land, Vector2i(3, 3), base("sand", "sand", 1.0, "growing", 0, 0), [], region("heath", "heath", 1.0, "whole"))
	put(land, Vector2i(5, 2), base("gravel", "gravel", 1.0, "growing", 0, 0), [], region("heath", "heath", 1.0, "plain"))
	put(land, Vector2i(1, 5), base("mud", "mud", 1.0, "growing", 0, 0), [], region("heath", "heath", 1.0, "none"))
	put(land, Vector2i(5, 5), base("heath", "heath", 1.0, "growing", 0, 0), [], region("sand", "sand", 1.0, "none"))
	put(land, Vector2i(6, 5), base("heath", "heath", 1.0, "growing", 0, 0), [], region("mud", "mud", 1.0, "none"))
	put(land, Vector2i(5, 6), base("heath", "heath", 1.0, "growing", 0, 0), [], region("peat", "peat", 1.0, "none"))
	put(land, Vector2i(6, 6), base("heath", "heath", 1.0, "growing", 0, 0), [], region("scree", "scree", 1.0, "none"))
	var rsrc := CoverPlan.Source.new(land, noise, WEST, NORTH)
	var kind := func(name: String) -> int: return CoverCodecs.BASE_KINDS.find(name)
	# the point (absolute units) whose wandered place is `at` room sizes from the room's middle (the wander is smooth: a fixed point is found)
	var meet := func(c: Vector2i, at: Vector2) -> Vector2:
		var goal: Vector2 = CoverPlan.cell_middle(rsrc, c) + at * CoverPlan.SIZE
		var q: Vector2 = goal
		for i: int in range(60):
			q = goal - CoverPlan.wander(q)
		return q
	var amp: float = CoverCodecs.PATCH_NOISE_AMP
	for ang: int in range(12):
		var way: Vector2 = Vector2.from_angle(float(ang) * CoverPlan.TAU_F / 12.0)
		var core: float = CoverCodecs.PATCH_TABLE[CoverCodecs.PATCHES.find("whole")][0] - amp
		var here: Dictionary = CoverPlan.read(rsrc, meet.call(Vector2i(3, 3), way * core))
		check(absf(CoverPlan.kind_weight(here, kind.call("sand")) - 1.0) < 1e-3, "whole-room words fill the room's core (angle %d)" % ang)
		var past: float = CoverCodecs.PATCH_TABLE[CoverCodecs.PATCHES.find("whole")][1] + amp + 0.01
		here = CoverPlan.read(rsrc, meet.call(Vector2i(3, 3), way * past))
		check(CoverPlan.kind_weight(here, kind.call("sand")) < 1e-6 and absf(CoverPlan.kind_weight(here, kind.call("heath")) - 1.0) < 1e-3,
			"past its reach the room is its region's (angle %d)" % ang)
		here = CoverPlan.read(rsrc, meet.call(Vector2i(5, 2), way * (CoverCodecs.PATCH_TABLE[CoverCodecs.PATCHES.find("plain")][1] + amp + 0.01)))
		check(CoverPlan.kind_weight(here, kind.call("gravel")) < 1e-6, "a plain reading's patch keeps to its middle (angle %d)" % ang)
	check(absf(CoverPlan.kind_weight(CoverPlan.read(rsrc, meet.call(Vector2i(5, 2), Vector2.ZERO)), kind.call("gravel")) - 1.0) < 1e-3,
		"a plain reading's own ground at its middle")
	check(CoverPlan.kind_weight(CoverPlan.read(rsrc, meet.call(Vector2i(1, 5), Vector2.ZERO)), kind.call("mud")) < 1e-6,
		"no patch class: the room's own ground is not drawn, its region is")
	# four regions meet at a corner: a quarter each, and the weights sum to one
	var corner: Dictionary = CoverPlan.read(rsrc, meet.call(Vector2i(5, 5), Vector2(0.5, 0.5)))
	var sum: float = 0.0
	for name: String in ["sand", "mud", "peat", "scree"]:
		var w: float = CoverPlan.kind_weight(corner, kind.call(name))
		check(absf(w - 0.25) < 1e-3, "a quarter of %s at the corner: %.4f" % [name, w])
		sum += w
	check(absf(sum - 1.0) < 1e-3, "the ground's weights sum to one: %.4f" % sum)

	# the bake's maps keep pieces off water and paths
	var classes := Image.create(12, 6, false, Image.FORMAT_RGBA8)
	classes.fill(Color(0, 0, 0, 0))
	classes.set_pixel(0, 0, Color(0, 0, 1, 0))
	var paint := Image.create(48, 24, false, Image.FORMAT_RGBA8)
	paint.fill(Color(0, 1, 0, 0))
	for i: int in range(48):
		paint.set_pixel(i, 12, Color(0, 0.05, 0.6, 0))
	var water_p := Vector2(-4.0, -NORTH * 16.0 - 4.0)
	check(CoverClutterScript.maps_refuse(water_p, WEST, NORTH, 6, classes, null, Vector2i.ZERO), "nothing stands on the classes' water")
	var road_p := Vector2(20.0, (12.5 / 8.0 - NORTH - 0.5) * 16.0)
	check(CoverClutterScript.maps_refuse(road_p, WEST, NORTH, 6, null, paint, Vector2i.ZERO), "nothing stands on a walked path")
	check(not CoverClutterScript.maps_refuse(Vector2(20.0, -NORTH * 16.0 + 6.0), WEST, NORTH, 6, classes, paint, Vector2i.ZERO),
		"open ground takes pieces")

	# the clumps: two triangles a blade (two more for a grain's ear), one unit tall at most
	for clump: String in ["stalks", "stubble", "blades"]:
		var spec: Dictionary = CoverPlan.CLUMPS[clump]
		var mesh: ArrayMesh = CoverClutterScript.clump_mesh(spec, Color(1, 1, 1), null)
		check_eq(mesh.surface_get_array_index_len(0), int(spec["blades"]) * (12 if spec.has("ear") else 6), "%s: two triangles a blade, two an ear" % clump)
		check(mesh.get_aabb().end.y <= 1.001, "%s is one unit tall at most" % clump)
	# every piece draws something: its model where the model's file loads here, else its stand-in (an entry whose model was never
	# imported drew nothing at all, 2026-11-16: no vines, no apple trees)
	var clutter: Node = CoverClutterScript.new()
	for piece: String in PiecePlacer.kinds():
		var look: Array = clutter.look_of(piece, Color(1, 1, 1))
		check(not look.is_empty(), "%s draws (its model or its stand-in)" % piece)
		for name: String in PiecePlacer.kind_row(piece).get("models", []):
			if CoverClutterScript.drawable(name) and not look.is_empty():
				check_eq(look[1], "model", "%s draws its loadable model, not the stand-in" % piece)
	clutter.free()
	for piece: String in PiecePlacer.kinds():
		var spec: Dictionary = PiecePlacer.kind_row(piece)
		check(spec.has("clump") and CoverPlan.CLUMPS.has(spec["clump"]) or spec.has("kit") or spec.has("kits"),
			"%s has a stand-in where its model is not installed" % piece)
	check_placer()
	check_kinds()
	check_clear(src)
	check_grass(noise)
	check_budget()
	check_tables_texture()
	print("Cover plan smoke: %d checks" % checks_run)
	end_test(0)


## The one placer's rules on a plain square.
func check_placer() -> void:
	var dial: Dictionary = DistanceDial.numbers()
	var classes: Dictionary = CoverPlan.cover_dial(dial)["classes"]
	var box := Rect2(0, 0, 16, 16)
	var area: PiecePlacer.Area = PiecePlacer.area_of(box)
	var row: Dictionary = CoverPlan.row_of("blades", 1.0, 1.0, dial)
	var whole: Dictionary = PiecePlacer.amount(PiecePlacer.WHOLE)
	var a: Array = PiecePlacer.place(area, [], row, whole, 3)
	check(a == PiecePlacer.place(area, [], row, whole, 3), "the placer gives the same poses for the same inputs")
	check(a != PiecePlacer.place(area, [], row, whole, 4), "another seed, other darts")
	var own: Array = a.filter(func(p: Array) -> bool: return float(p[3]) == 0.0)
	var count_far: float = float(classes[PiecePlacer.RANK]["count_far"])
	var expect: float = float(a.size()) / count_far
	check(absf(own.size() - expect) < expect * 0.25 + 4.0, "a near share 1 / count_far: %d of %d (%.0f)" % [own.size(), a.size(), expect])
	var starts: Vector2 = DistanceDial.starts(dial)
	check(a.all(func(p: Array) -> bool: return float(p[3]) == 0.0 or (float(p[3]) >= starts.x - 1e-6 and float(p[3]) <= starts.y + 1e-6)),
		"the far ranks start between the dial's starts")
	check(a.all(func(p: Array) -> bool: return box.has_point(p[0])), "every pose inside its area")
	check(a.all(func(p: Array) -> bool: return absf(float(p[5]) - float(classes[PiecePlacer.RANK]["size_far"])) < 1e-6),
		"a rank piece carries its class's size far")
	# littered: far more near pieces than the same kind's whole
	var littered: Array = PiecePlacer.place(area, [], row, PiecePlacer.amount(PiecePlacer.LITTERED), 3)
	var own_littered: int = littered.filter(func(p: Array) -> bool: return float(p[3]) == 0.0).size()
	check(own_littered > own.size() * 2.5, "littered stands far more near pieces (%d against %d)" % [own_littered, own.size()])
	# few: a fixed count, no far ranks (size only)
	var few: Array = PiecePlacer.place(area, [], row, PiecePlacer.amount(PiecePlacer.FEW), 3)
	check(not few.is_empty() and few.all(func(p: Array) -> bool: return float(p[3]) == 0.0), "few: a fixed count, no far ranks")
	# counted: exactly n, near and far, whatever the kind's density
	for n: int in [1, 2, 5]:
		var counted: Array = PiecePlacer.place(area, [], CoverPlan.row_of("stump", 1.0, 0.3, dial), PiecePlacer.amount(PiecePlacer.COUNTED, n), 9)
		check_eq(counted.size(), n, "counted(%d) stands exactly %d" % [n, n])
		check(counted.all(func(p: Array) -> bool: return float(p[3]) == 0.0 and int(p[4]) == int(PiecePlacer.CODES[PiecePlacer.COUNT])),
			"counted pieces are near ranks of class counted (never multiplied)")
	# a vine row (height only): its own pieces end to end, no far ranks, none thinned
	var line: PiecePlacer.Area = PiecePlacer.area_of(box)
	line.layout = "lines"
	line.along = Vector2.RIGHT
	line.across = Vector2(0, 1)
	line.lines = PackedFloat32Array([8.0])
	line.keys = PackedInt32Array([0])
	line.span = Vector2(0.0, 16.0)
	var vines: Array = PiecePlacer.place(line, [], CoverPlan.row_of("vine_row", 2.6, 1.0, dial, {"yaw": "along"}), PiecePlacer.amount(PiecePlacer.WHOLE), 1)
	vines.sort_custom(func(x: Array, y: Array) -> bool: return (x[0] as Vector2).x < (y[0] as Vector2).x)
	check(vines.size() >= 5, "a vine row along its line (%d)" % vines.size())
	for k: int in range(1, vines.size()):
		check(absf((vines[k][0] as Vector2).x - (vines[k - 1][0] as Vector2).x - 2.6) < 1e-3, "a vine row has no gap")
	check(vines.all(func(p: Array) -> bool: return float(p[3]) == 0.0 and int(p[4]) == DistanceDial.LINE), "a vine row is a LINE piece, never thinned")

## Every standing cover kind's data row and dial class (FEAT.306 step 3), and the far count of a field's pieces never under the near one.
func check_kinds() -> void:
	var dial: Dictionary = DistanceDial.numbers()
	var classes: Dictionary = PiecePlacer.cover_classes(CoverPlan.cover_dial(dial), dial)
	var kinds: Dictionary = PiecePlacer.kinds()
	check(kinds.size() > 30, "the cover's kinds have their data rows (%d)" % kinds.size())
	for piece: String in kinds:
		var row: Dictionary = kinds[piece]
		var cls: String = str(row.get("class", ""))
		check(PiecePlacer.CODES.has(cls), "%s has a dial class (%s)" % [piece, cls])
		var numbers: Dictionary = classes.get(cls, {})
		check(float(numbers.get("count_far", 1.0)) > 1.0 or float(numbers.get("size_far", 1.0)) < 1.0, "%s changes with the dial (%s)" % [piece, cls])
		check((row.get("height", []) as Array).size() == 2, "%s has its heights" % piece)
		for other: String in (row.get("mixes", {}) as Dictionary):
			check(kinds.has(other) and str((kinds.get(other, {}) as Dictionary).get("class", "")) == cls, "%s mixes in %s of its own class" % [piece, other])
	var named: Array = ["road_stone", "fine_grass", "fine_tall", "fine_dry", "fine_worn", "fine_flowers", "fine_clover"]
	for list: Array in CoverPlan.ACCENT_PIECES.values():
		named.append_array(list)
	for tuft: Array in CoverPlan.TUFTS.values():
		named.append(tuft[0])
	var fields: Dictionary = PiecePlacer.layer().get("fields", {})
	check(fields.has("other"), "a crop no field row names has its pieces")
	var field_pieces: Array = []
	for field: Dictionary in fields.values():
		for list: Array in field.values():
			field_pieces.append_array(list)
	for piece: String in named + field_pieces:
		check(kinds.has(piece), "%s, which the plan stands, has its data row" % piece)
	# a field's pieces on a ridge (or an orchard's grid): as the dial's t rises, never fewer show
	var box := Rect2(0, 0, 16, 16)
	var whole: Dictionary = PiecePlacer.amount(PiecePlacer.WHOLE)
	for piece: String in field_pieces:
		var row: Dictionary = kinds.get(piece, {})
		var area: PiecePlacer.Area = PiecePlacer.area_of(box)
		area.along = Vector2.RIGHT
		area.across = Vector2(0, 1)
		var step: float = float(row.get("step", 4.0)) * CoverCodecs.LAND_DETAIL_SCALE
		if str(row.get("layout", "lines")) == "grid":
			area.layout = "grid"
			area.origin = Vector2(8.0, 8.0)
			area.reach = ceili(16.0 / step)
		else:
			area.layout = "lines"
			area.lines = PackedFloat32Array([4.0, 8.0, 12.0])
			area.keys = PackedInt32Array([0, 1, 2])
			area.span = Vector2(0.0, 16.0)
		var poses: Array = PiecePlacer.place(area, [], CoverPlan.row_of(piece, step, 1.0, dial), whole, 7)
		var last: int = -1
		for t: float in [0.0, 0.25, 0.5, 0.75, 1.0]:
			var shown: int = poses.filter(func(p: Array) -> bool: return float(p[3]) <= t).size()
			check(shown >= last, "%s: no fewer show at t %.2f (%d after %d)" % [piece, t, shown, last])
			last = shown
		check(last > 0, "%s stands on a field" % piece)

## The clear places: nothing taller than ActiveArea.LOW on a room's active area or its ways, the low ones thinned.
func check_clear(src: CoverPlan.Source) -> void:
	var dial: Dictionary = DistanceDial.numbers()
	for c: Vector2i in [Vector2i(0, 0), Vector2i(1, 1), Vector2i(3, 1)]:
		var middle: Vector2 = CoverPlan.cell_middle(src, c)
		var room: PiecePlacer.Clear = PiecePlacer.clear_of(RoomArea.plain(), middle)
		var on_area: int = 0
		for rows: Array in [CoverPlan.plan_cell(src, c, CoverPlan.DETAIL["normal"], dial, [room]),
				CoverPlan.plan_grass_cell(src, c, CoverPlan.DETAIL["normal"], dial, [room])]:
			for r: Array in rows:
				var local := Vector3((r[1] as Vector2).x - middle.x, 0.0, (r[1] as Vector2).y - middle.y)
				if not room.area.keeps_clear(local, 0.0):
					on_area += 1
					check(float(r[3]) <= ActiveArea.LOW + 1e-6, "%s %.2f tall on cell %s's active area or a way" % [r[0], r[3], c])
		var free: int = CoverPlan.plan_grass_cell(src, c, CoverPlan.DETAIL["normal"], dial, []).size()
		check(free == 0 or on_area < free, "the active area is thinned, not bald nor full (%d of %d)" % [on_area, free])

## The near grass: on the land's own grass where no reading is; none on the classes' water or roads; none on a field's plot.
func check_grass(noise: Image) -> void:
	var dial: Dictionary = DistanceDial.numbers()
	var empty := Image.create(4 * CoverCodecs.TEXELS_PER_CELL, 2, false, Image.FORMAT_RGBA8)
	empty.fill(Color(0, 0, 0, 0))
	put(empty, Vector2i(3, 1), base("crop_grain", "crop_grain", 1.0, "growing", 0, 10))
	var classes := Image.create(4, 2, false, Image.FORMAT_RGBA8)
	classes.fill(Color(0, 0, 0, 0))
	classes.set_pixel(1, 0, Color(0, 0, 1, 0))         # water
	classes.set_pixel(2, 0, Color(0, 0, 0, 1))         # a road
	classes.set_pixel(0, 1, Color(1, 0, 0, 0))         # a wood
	var src := CoverPlan.Source.new(empty, noise, WEST, NORTH).with_land(classes, null, 4)
	var d: Dictionary = CoverPlan.DETAIL["normal"]
	var land: Array = CoverPlan.plan_grass_cell(src, Vector2i(0, 0), d, dial)
	check(land.size() > 200, "the land's own grass, no reading: near grass stands (%d)" % land.size())
	check(CoverPlan.plan_cell(src, Vector2i(0, 0), d, dial).is_empty(), "no reading: no cover pieces")
	var names: Dictionary = {}
	for r: Array in land:
		names[r[0]] = true
		check(float(r[3]) > 0.0, "a clump has a height")
	check(names.has("fine_grass"), "fine blades on the land's grass: %s" % [names.keys()])
	# the middle of a water texel, of a road's and of a wood's: nothing (their edges blend with the next cell's, as the shader's)
	for c: Vector2i in [Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1)]:
		var middle: Vector2 = CoverPlan.cell_middle(src, c)
		var inner := Rect2(middle - Vector2(4, 4), Vector2(8, 8))
		var there: Array = CoverPlan.plan_grass_cell(src, c, d, dial).filter(func(r: Array) -> bool: return inner.has_point(r[1]))
		check(there.is_empty(), "no near grass in the middle of cell %s (water, road, wood): %d" % [c, there.size()])
	var field: Array = CoverPlan.plan_grass_cell(src, Vector2i(3, 1), d, dial)
	var middle_f: Vector2 = CoverPlan.cell_middle(src, Vector2i(3, 1))
	var plot := Rect2(middle_f - Vector2(5, 5), Vector2(10, 10))
	check(field.filter(func(r: Array) -> bool: return plot.has_point(r[1])).is_empty(), "no near grass on a field's plot (its crops stand there)")
	# flowers where wildflowers are read, clover where clover is, dry stems on dry grass
	var read := Image.create(3 * CoverCodecs.TEXELS_PER_CELL, 1, false, Image.FORMAT_RGBA8)
	put(read, Vector2i(0, 0), base("meadow", "meadow", 1.0, "growing", 0, 0), [accent("wildflowers", "whole")])
	put(read, Vector2i(1, 0), base("meadow", "meadow", 1.0, "growing", 0, 0), [accent("clover", "whole")])
	put(read, Vector2i(2, 0), base("dry_grass", "dry_grass", 1.0, "growing", 0, 0))
	var rsrc := CoverPlan.Source.new(read, noise, WEST, NORTH)
	for pair: Array in [[Vector2i(0, 0), "fine_flowers"], [Vector2i(1, 0), "fine_clover"], [Vector2i(2, 0), "fine_dry"]]:
		var got: int = CoverPlan.plan_grass_cell(rsrc, pair[0], d, dial).filter(func(r: Array) -> bool: return r[0] == pair[1]).size()
		check(got > 5, "%s on cell %s (%d)" % [pair[1], pair[0], got])
	# the fine clumps: varied, thin, under a unit and a bit (a flower head)
	for clump: String in ["fine_grass", "fine_dry", "fine_flowers", "fine_clover", "fine_worn", "fine_tall"]:
		for v: int in range(CoverPlan.VARIANTS.size()):
			var mesh: ArrayMesh = CoverClutterScript.clump_mesh(CoverPlan.CLUMPS[clump], Color(1, 1, 1), null, v)
			check(mesh.get_aabb().end.y <= 1.06 and mesh.surface_get_array_index_len(0) >= 6, "%s variant %d: a small clump" % [clump, v])

## A budget trims rank-fill pieces first and never counted ones.
func check_budget() -> void:
	check(CoverClutterScript.within(99, 100, 0.0, false, 0.7), "a near piece under the budget stands")
	check(not CoverClutterScript.within(100, 100, 0.0, false, 0.7), "a near piece at the budget is left out")
	check(not CoverClutterScript.within(70, 100, 0.3, false, 0.7), "a rank-fill piece is left out first")
	check(CoverClutterScript.within(5000, 100, 0.0, true, 0.7), "a counted piece is never left out by a budget")
	var b: Dictionary = CoverClutterScript.budgets(DistanceDial.numbers(), "near")
	check(int(b["grass"]) > 0 and int(b["clump"]) > 0 and float(b["fill_share"]) < 1.0, "the near tier's budgets come from the dial's file")

## FIX.572: the land's shader reads the kind tables from CoverCodecs.tables_texture(), one table a row in SHADER_TABLES' order, each
## kind's row laid one after the other: every value there, to a 32-bit float's precision.
func check_tables_texture() -> void:
	var image: Image = CoverCodecs.tables_texture().get_image()
	check(image.get_format() == Image.FORMAT_RF and image.get_height() == CoverCodecs.SHADER_TABLES.size(),
		"the tables' texture is one float row a table (%d rows)" % image.get_height())
	var wrong: int = 0
	for y: int in range(CoverCodecs.SHADER_TABLES.size()):
		var at: int = 0
		for row: Array in CoverCodecs.SHADER_TABLES[y]:
			for value: float in row:
				wrong += 0 if absf(image.get_pixel(at, y).r - value) <= 1e-6 * maxf(1.0, absf(value)) else 1
				at += 1
	check(wrong == 0, "every table value is in the texture where the shader reads it (%d wrong)" % wrong)
