# tier: fast
extends "res://tests/test_support.gd"


const CoverClutterScript = preload("res://src/runtime/world/cover_clutter.gd")
const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")

const WEST: int = 0
const NORTH: int = 10
const FIELD = NatureMeshes.FieldFoliage
const FOLIAGE_TONE_SPREAD: float = 0.2
const FOLIAGE_HUED: float = 0.02
const FOLIAGE_WOOD_SPREAD: float = 0.5
const FOLIAGE_WOODLESS: PackedStringArray = ["m1121_thicket_dense", "urgent_forest_edge_thicket_dark", "m1121_barrier_thorn_hedge",
	"wood_edge_fir", "wood_edge_mixed", "wood_edge_dark", "wood_edge_thorn"]

func base(kind: String, kind_b: String, share: float, state: String, variant: int, row: int) -> PackedByteArray:
	var a: int = CoverCodecs.BASE_KINDS.find(kind)
	var b: int = CoverCodecs.BASE_KINDS.find(kind_b)
	return PackedByteArray([a | ((row >> 3) << CoverCodecs.ROW_SHIFT), b | ((row & 7) << CoverCodecs.ROW_SHIFT), roundi(share * 255.0),
		CoverCodecs.STATES.find(state) | (variant << CoverCodecs.VARIANT_SHIFT)])

func accent(kind: String, size: String) -> int:
	return CoverCodecs.ACCENT_KINDS.find(kind) | (CoverCodecs.SIZES.find(size) << CoverCodecs.ACCENT_SIZE_SHIFT) | CoverCodecs.ACCENT_SEEDED

func region(kind: String, kind_b: String, share: float, patch: String) -> PackedByteArray:
	return PackedByteArray([CoverCodecs.BASE_KINDS.find(kind), CoverCodecs.BASE_KINDS.find(kind_b), roundi(share * 255.0), CoverCodecs.PATCHES.find(patch)])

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

func source(cover: Image, noise: Image, name: String, plots: Array = [], west: int = WEST, north: int = NORTH) -> CoverPlan.Source:
	var wide: int = cover.get_width() / CoverCodecs.TEXELS_PER_CELL
	var folder: String = ProjectSettings.globalize_path(test_path("cover_plan_" + name))
	DirAccess.make_dir_recursive_absolute(folder)
	var raw := FileAccess.open(folder.path_join("cover.raw"), FileAccess.WRITE)
	raw.store_buffer(cover.get_data())
	raw.close()
	var printed: Array = []
	var code: int = OS.execute("python3", [ProjectSettings.globalize_path("res://tests/cover_field_sample.py"), folder.path_join("cover.raw"),
		str(wide), str(cover.get_height()), str(west), str(north), folder], printed, true)
	check(code == 0, "tests/cover_field_sample.py baked the ground field of %s (exit %d) %s" % [name, code, printed])
	var field: GroundFieldFile = GroundFieldFile.open(folder, JSON.parse_string(FileAccess.get_file_as_string(folder.path_join("field.json"))))
	check(field != null, "the ground field of %s opens" % name)
	return CoverPlan.Source.new(CoverCells.of(cover, wide, cover.get_height()), field, noise, west, north, plots)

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
	put(cover, Vector2i(5, 0), PackedByteArray([0, 0, 0, 0]), [accent("fallen_trees", "few")])
	var noise: Image = LandBind.noise_image()
	var src: CoverPlan.Source = source(cover, noise, "plans")
	var detail: Dictionary = CoverPlan.DETAIL["normal"]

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

	var bank: Array = CoverPlan.plan_cell(src, Vector2i(5, 0), detail)
	check(bank.any(func(r: Array) -> bool: return r[0] == "fallen_tree"), "a cell with no ground plans the trunk written in it")

	var pieces: int = 0
	for c: Vector2i in plans:
		pieces += (plans[c] as Array).size()
	print("Cover plan: %d pieces in 10 cells, %.1f ms a cell" % [pieces, (Time.get_ticks_usec() - started) / 20000.0])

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
	var split_west: int = 7
	var split_north: int = -10
	var split_src: CoverPlan.Source = source(cover, noise, "split", [
		{"cell": [split_west, -split_north], "bounds": [8.0, 0.0, 16.0, 16.0]},
		{"cell": [split_west + 1, -split_north], "bounds": [8.0, 0.0, 16.0, 16.0]},
	], split_west, split_north)
	var growing_split: Array = CoverPlan.plan_cell(split_src, Vector2i(0, 0), detail)
	var growing_box: Rect2 = CoverPlan.cell_box(split_src, Vector2i(0, 0))
	var growing_plot := Rect2(growing_box.position + Vector2(8.0, 0.0), Vector2(8.0, 16.0)).grow(
		-CoverPlan.SIZE * (CoverCodecs.FIELD_MARGIN + CoverCodecs.FIELD_EDGE_BAND))
	for row: Array in growing_split:
		if row[0] == "stalks":
			check(growing_plot.has_point(row[1]), "growing grain stays inside the split field bounds at %s" % [row[1]])
	check(growing_split.any(func(r: Array) -> bool: return r[0] == "stalks"), "a split growing plot keeps wheat rows")
	var split_plan: Array = CoverPlan.plan_cell(split_src, Vector2i(1, 0), detail)
	var split_box: Rect2 = CoverPlan.cell_box(split_src, Vector2i(1, 0))
	var split_plot := Rect2(split_box.position + Vector2(8.0, 0.0), Vector2(8.0, 16.0)).grow(
		-CoverPlan.SIZE * (CoverCodecs.FIELD_MARGIN + CoverCodecs.FIELD_EDGE_BAND))
	for row: Array in split_plan:
		if row[0] in ["stubble", "stook", "haycock"]:
			check(split_plot.has_point(row[1]), "harvested %s stays inside the split field bounds at %s" % [row[0], row[1]])
	check(split_plan.any(func(r: Array) -> bool: return r[0] == "stubble"), "a split harvested plot keeps stubble")
	check(split_plan.any(func(r: Array) -> bool: return r[0] == "stook" or r[0] == "haycock"), "a split harvested plot keeps its sheaves")
	var vines: int = plans[Vector2i(2, 0)].filter(func(r: Array) -> bool: return r[0] == "vine_row").size()
	check(vines >= 10, "a vineyard stands its vine rows (%d)" % vines)
	var trees: Array = plans[Vector2i(3, 0)].filter(func(r: Array) -> bool: return r[0] == "apple_tree")
	check(trees.size() >= 4 and trees.size() <= 16, "an orchard stands a grid of trees (%d)" % trees.size())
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
	var bunches: Dictionary = {}
	var nettles: int = 0
	for row: Array in plans[Vector2i(0, 1)]:
		if row[0] != "nettle":
			continue
		nettles += 1
		var bunch: Variant = row[CoverPlan.ROW_BUNCH] if row.size() > CoverPlan.ROW_BUNCH else null
		check(bunch != null, "a planned nettle belongs to a bunch: %s" % [row])
		bunches[bunch] = int(bunches.get(bunch, 0)) + 1
	check(not bunches.is_empty() and nettles * 2 >= bunches.size() * 3 and bunches.values().all(func(n: int) -> bool: return n <= 3),
		"a nettle bed stands two or three together: %d nettles in %d bunches" % [nettles, bunches.size()])

	var drifts: Dictionary = {}
	var box: Rect2 = CoverPlan.cell_box(src, Vector2i(0, 1))
	for row: Array in plans[Vector2i(0, 1)]:
		if row[0] != "heather":
			continue
		var drift: Variant = row[CoverPlan.ROW_BUNCH] if row.size() > CoverPlan.ROW_BUNCH else null
		check(drift != null and box.has_point(row[1]), "a planned heather plant belongs to a drift inside its cell: %s" % [row])
		drifts[drift] = int(drifts.get(drift, 0)) + 1
	var widest: int = drifts.values().max()
	check(widest > 3 and widest <= 7, "heather stands in drifts of up to seven: %d in the widest of %d" % [widest, drifts.size()])

	var meadow: Dictionary = CoverPlan.summary(src, CoverPlan.cell_middle(src, Vector2i(3, 1)))
	check(float((meadow["w"] as Dictionary).get("meadow", 0.0)) > 0.9, "a meadow's middle reads the meadow from the field's grass: %s" % [meadow["w"]])
	var heath: Dictionary = CoverPlan.summary(src, CoverPlan.cell_middle(src, Vector2i(0, 1)))
	check(float((heath["w"] as Dictionary).get("heath", 0.0)) > 0.3 and float(heath["total"]) <= 1.0 + 1e-3,
		"a heath reads its heath and at most the whole ground: %s" % [heath["w"]])
	var classes := Image.create(12, 6, false, Image.FORMAT_RGBA8)
	classes.fill(Color(0, 0, 0, 0))
	classes.set_pixel(0, 0, Color(0, 0, 1, 0))
	var paint := Image.create(48, 24, false, Image.FORMAT_RGBA8)
	paint.fill(Color(0, 1, 0, 0))
	for i: int in range(48):
		paint.set_pixel(i, 12, Color(0, 0.05, 0.6, 0))
	var water_p := Vector2(-4.0, -NORTH * 16.0 - 4.0)
	check(CoverSettle.water_refuses(water_p, WEST, NORTH, 6, classes), "nothing stands on the classes' water")
	var road_p := Vector2(20.0, (12.5 / 8.0 - NORTH - 0.5) * 16.0)
	check(CoverSettle.path_distance(road_p, WEST, NORTH, paint, Vector2i.ZERO, "cover") < CoverSettle.PATH_CLEAR,
		"nothing stands on a walked path")
	var open_p := Vector2(20.0, -NORTH * 16.0 + 6.0)
	check(not CoverSettle.water_refuses(open_p, WEST, NORTH, 6, classes)
		and CoverSettle.path_distance(open_p, WEST, NORTH, paint, Vector2i.ZERO, "cover") >= CoverSettle.PATH_CLEAR,
		"open ground takes pieces")

	for clump: String in ["stubble", "blades"]:
		var spec: Dictionary = CoverPlan.CLUMPS[clump]
		var mesh: ArrayMesh = CoverSettle.clump_mesh(spec, Color(1, 1, 1), null)
		check_eq(mesh.surface_get_array_index_len(0), int(spec["blades"]) * 6, "%s: two triangles a blade" % clump)
		check(mesh.get_aabb().end.y <= 1.001, "%s is one unit tall at most" % clump)
	var clutter: Node = CoverClutterScript.new()
	for piece: String in PiecePlacer.kinds():
		var look: Array = clutter.look_of(piece, Color(1, 1, 1))
		check(not look.is_empty(), "%s draws (its model or its stand-in)" % piece)
		for name: String in PiecePlacer.kind_row(piece).get("models", []):
			if CoverSettle.drawable(name) and not look.is_empty():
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
	check_meadow(noise)
	check_tall_grass(noise)
	check_wheat(noise)
	check_water_edge_reeds()
	check_bare_beds()
	check_bushes()
	check_thorn_species()
	check_scenery()
	check_budget()
	check_tables_texture()
	print("Cover plan smoke: %d checks" % checks_run)
	end_test(0)


func dry_layout() -> MapLayout:
	var surface: WorldSurfaceScript = WorldSurfaceScript.new()
	surface.west = -4
	surface.south = -4
	surface.east = 3
	surface.north = 3
	surface.width = 8
	surface.height = 8
	var per: int = WorldSurfaceScript.FINE_PER_CELL
	surface.fine = Image.create_empty(surface.width * per, surface.height * per, false, Image.FORMAT_RH)
	surface.fine.fill(Color(1.0, 0.0, 0.0))
	BakedFixture.whole_land(surface)
	surface.loaded = true
	var layout := MapLayout.new(MapCatalogue.new())
	layout.ground = GroundHeight.new()
	layout.ground.land = GroundLand.of_surface(surface)
	return layout

func check_bare_beds() -> void:
	var layout: MapLayout = dry_layout()
	var surface: WorldSurfaceScript = layout.ground.land.surface
	var bare: String = "havens_forlond_small"
	var row: Dictionary = {"id": "gem.bare", "piece": bare, "laid": true, "drawn": true, "centre": [0.25, 0.5], "half": [12.0, 6.0], "turn": 0, "rooms": {}}
	var grassy: Dictionary = row.duplicate(true)
	grassy["id"] = "gem.grassy"
	grassy["piece"] = "tharbad_small"
	var inside: Array[Vector2] = [Vector2(4.0, -8.0), Vector2(15.5, -8.0), Vector2(-7.5, -8.0), Vector2(4.0, -13.5), Vector2(4.0, -2.5)]
	var outside: Array[Vector2] = [Vector2(16.5, -8.0), Vector2(-8.5, -8.0), Vector2(4.0, -14.5), Vector2(4.0, -1.5)]
	for rows: Array in [[], [grassy], [row]]:
		surface.read_sockets({"list": rows})
		var settle := CoverSettle.new("grass", layout, {}, surface, [null, Vector2i.ZERO], Vector3i.ZERO, Vector3.ZERO, false, {}, {})
		var named: String = "none" if rows.is_empty() else str(rows[0]["piece"])
		var stands: Callable = func(p: Vector2) -> bool: return not is_nan(settle.ground_at(p, CoverSettle.PATH_CLEAR, 1.0))
		check_eq(inside.map(stands).count(true), 0 if named == bare else inside.size(), "cover inside the bed of %s, over several cells" % named)
		check_eq(outside.map(stands).count(true), outside.size(), "cover stands past the bed of %s" % named)
		check_eq(settle.spot_open(Vector2(17.0, -8.0), 2.0, ""), named != bare, "a large piece leaning over the bed of %s" % named)
		check(settle.spot_open(Vector2(19.0, -8.0), 2.0, ""), "a large piece clear of the bed of %s" % named)
	row["turn"] = 90
	surface.read_sockets({"list": [row]})
	var beds: Array[Rect2] = CoverSettle.bare_beds(layout)
	check(beds.size() == 1 and beds[0].is_equal_approx(Rect2(-2.0, -20.0, 12.0, 24.0)), "a turned bed closes the ground it lies on: %s" % [beds])

func check_water_edge_reeds() -> void:
	var layout: MapLayout = dry_layout()
	var surface: WorldSurfaceScript = layout.ground.land.surface
	var per: int = WorldSurfaceScript.FINE_PER_CELL
	surface.water_levels = PackedFloat32Array([0.0, 0.0])
	var runs := PackedInt32Array()
	for j: int in range(surface.height * per):
		runs.append_array([j, 0, surface.width * per, 1])
	surface.water_chunks = {Vector2i.ZERO: runs}
	var looks: Dictionary = CoverSettle.look_table()
	var settle := CoverSettle.new("cover", layout, {}, surface, [null, Vector2i.ZERO], Vector3i.ZERO, Vector3.ZERO, false, looks, {})
	var low: float = CoverPlan.height_of("reed", 0.0)
	var high: float = CoverPlan.height_of("reed", 1.0)
	var turned: int = 0
	var outside: Array[float] = []
	for i: int in range(24):
		var p := Vector2(i * 0.37 - 4.0, i * 0.23 - 3.0)
		var made: Array = settle.settle_row(["marsh_blades", p, i * 0.9, CoverPlan.height_of("marsh_blades", 0.5), Color.WHITE, 0.0, 0.0, 1.0])
		var unit: Array = settle.settle_row(["reed", p, i * 0.9, 1.0, Color.WHITE, 0.0, 0.0, 1.0])
		if made.is_empty() or unit.is_empty() or str(made[CoverSettle.KIND]) != "reed":
			continue
		turned += 1
		var tall: float = (made[CoverSettle.POSE] as Transform3D).basis.get_scale().y / (unit[CoverSettle.POSE] as Transform3D).basis.get_scale().y
		if tall < low - 0.001 or tall > high + 0.001:
			outside.append(tall)
	check(turned == 24, "marsh grass at the water's edge settles as reeds: %d of 24" % turned)
	check(outside.is_empty(), "a reed out of marsh grass takes a reed's height (%.2f to %.2f), not the grass's: %s" % [low, high, outside])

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
	var littered: Array = PiecePlacer.place(area, [], row, PiecePlacer.amount(PiecePlacer.LITTERED), 3)
	var own_littered: int = littered.filter(func(p: Array) -> bool: return float(p[3]) <= 0.0).size()
	check(own_littered > own.size() * 2.5, "littered stands far more near pieces (%d against %d)" % [own_littered, own.size()])
	var few: Array = PiecePlacer.place(area, [], row, PiecePlacer.amount(PiecePlacer.FEW), 3)
	check(not few.is_empty() and few.all(func(p: Array) -> bool: return float(p[3]) == 0.0), "few: a fixed count, no far ranks")
	for n: int in [1, 2, 5]:
		var counted: Array = PiecePlacer.place(area, [], CoverPlan.row_of("stump", 1.0, 0.3, dial), PiecePlacer.amount(PiecePlacer.COUNTED, n), 9)
		check_eq(counted.size(), n, "counted(%d) stands exactly %d" % [n, n])
		check(counted.all(func(p: Array) -> bool: return float(p[3]) == 0.0 and int(p[4]) == int(PiecePlacer.CODES[PiecePlacer.COUNT])),
			"counted pieces are near ranks of class counted (never multiplied)")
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

func check_clear(src: CoverPlan.Source) -> void:
	var dial: Dictionary = DistanceDial.numbers()
	for c: Vector2i in [Vector2i(0, 0), Vector2i(1, 1), Vector2i(3, 1)]:
		var middle: Vector2 = CoverPlan.cell_middle(src, c)
		var room: PiecePlacer.Clear = PiecePlacer.clear_of(RoomArea.plain(), middle)
		for r: Array in CoverPlan.plan_cell(src, c, CoverPlan.DETAIL["normal"], dial, [room]):
			var local := Vector3((r[1] as Vector2).x - middle.x, 0.0, (r[1] as Vector2).y - middle.y)
			if not room.area.keeps_clear(local, 0.0):
				var cap: float = CoverPlan.WHEAT_KNEE_CAP if r[0] == "stalks" and r.size() > CoverPlan.ROW_FOOT else ActiveArea.LOW
				check(float(r[3]) <= cap + 1e-6, "%s %.2f tall on cell %s's active area or a way" % [r[0], r[3], c])
		var held: Array = CoverPlan.plan_grass_cell(src, c, CoverPlan.DETAIL["normal"], dial, [room])
		var free: Array = CoverPlan.plan_grass_cell(src, c, CoverPlan.DETAIL["normal"], dial, [])
		check(held == free, "an open room's area and ways leave the land's grass of cell %s as it grows (%d of %d)" % [c, held.size(), free.size()])
	check_roofed(src, dial)
	check_floor_under()
	var doors: Array[Vector3] = [Vector3(8.0, 0.0, 0.0)]
	var middle_w: Vector2 = CoverPlan.cell_middle(src, Vector2i(0, 0))
	var walled: PiecePlacer.Clear = PiecePlacer.clear_of(ActiveArea.inside(Rect2(-8.0, -8.0, 16.0, 16.0), doors), middle_w)
	for r: Array in CoverPlan.plan_grass_cell(src, Vector2i(0, 0), CoverPlan.DETAIL["normal"], dial, [walled]):
		var local := Vector3((r[1] as Vector2).x - middle_w.x, 0.0, (r[1] as Vector2).y - middle_w.y)
		check(not walled.area.at_door(local), "no grass at a walled room's door: %s at %s" % [r[0], r[1]])

class RoofProbe extends CoverClutterScript:
	var middle: Vector2 = Vector2.ZERO
	var roof: Rect2 = Rect2()

	func cell_open(_window: MapWindow, _cell: Vector2i) -> Array:
		return [true, [["room", middle]]]

	func floor_under(_catalogue: MapCatalogue, _id: String) -> Rect2:
		return roof

func check_roofed(src: CoverPlan.Source, dial: Dictionary) -> void:
	var c := Vector2i(1, 1)
	var probe := RoofProbe.new()
	var room_middle: Vector2 = CoverPlan.cell_middle(src, c)
	probe.middle = room_middle
	var window := MapWindow.new()
	var under: Callable = func(r: Array) -> bool: return Rect2(-3.0, -3.0, 6.0, 6.0).has_point((r[1] as Vector2) - room_middle)
	var detail: Dictionary = CoverPlan.DETAIL["normal"]
	var roofed: Dictionary = {}
	var open: Dictionary = {}
	for pair: Array in [[roofed, Rect2(-3.0, -3.0, 6.0, 6.0)], [open, Rect2()]]:
		probe.roof = pair[1]
		var clear: Array = probe.clear_of(window, Vector2i(0, 0), 1)
		var held: Dictionary = pair[0]
		held["clears"] = clear.size()
		held["grass"] = CoverPlan.plan_grass_cell(src, c, detail, dial, clear)
		held["plants"] = CoverPlan.plan_cell(src, c, detail, dial, clear)
	check_eq(open["clears"], 1, "an open room's list holds its own clear only")
	check_eq(roofed["clears"], 2, "a roofed room's list holds its own clear and its roof's")
	check((open["grass"] as Array).filter(under).size() > 0, "grass stands in the square of an open room (%d)" % (open["grass"] as Array).filter(under).size())
	check_eq((roofed["grass"] as Array).filter(under).size(), 0, "no grass stands under a roofed room's floor")
	check_eq((roofed["plants"] as Array).filter(under).size(), 0, "no plant or stone stands under a roofed room's floor")
	window.free()
	probe.free()
	var outside: Callable = func(r: Array) -> bool: return not under.call(r)
	check((roofed["grass"] as Array).filter(outside) == (open["grass"] as Array).filter(outside), "the grass round the roofed floor is as it grew")
	check((roofed["plants"] as Array).filter(outside) == (open["plants"] as Array).filter(outside), "the plants round the roofed floor stay")

func check_floor_under() -> void:
	var clutter: Node = CoverClutterScript.new()
	var roofed_map: MapCatalogue = clutter_map("Roofed room")
	BakedFixture.room_rows(roofed_map, {"1": {"sky": BakedRooms.ROOFED}})
	var size: Vector2 = roofed_map.layout.dims_of("1") * Grid.SIZE
	check(size.x > 0.0 and size.y > 0.0, "the roofed room is drawn over some floor (%s)" % [size])
	check_eq(clutter.floor_under(roofed_map, "1"), Rect2(-size * 0.5, size), "a roofed room's floor is its size round its middle")
	var open_map: MapCatalogue = clutter_map("Open room")
	BakedFixture.room_rows(open_map, {"1": {"sky": BakedRooms.OPEN}})
	check(not (clutter.floor_under(open_map, "1") as Rect2).has_area(), "an open room with no floor of its own has none")
	check(not (clutter.floor_under(null, "1") as Rect2).has_area(), "no catalogue, no floor")
	clutter.free()

func check_grass(noise: Image) -> void:
	var dial: Dictionary = DistanceDial.numbers()
	var empty := Image.create(4 * CoverCodecs.TEXELS_PER_CELL, 2, false, Image.FORMAT_RGBA8)
	empty.fill(Color(0, 0, 0, 0))
	put(empty, Vector2i(3, 1), base("crop_grain", "crop_grain", 1.0, "growing", 0, 10))
	var classes := Image.create(4, 2, false, Image.FORMAT_RGBA8)
	classes.fill(Color(0, 0, 0, 0))
	classes.set_pixel(1, 0, Color(0, 0, 1, 0))
	classes.set_pixel(2, 0, Color(0, 0, 0, 1))
	classes.set_pixel(0, 1, Color(1, 0, 0, 0))
	var src: CoverPlan.Source = source(empty, noise, "grass").with_land(classes, null, 4)
	var d: Dictionary = CoverPlan.DETAIL["normal"]
	var land: Array = CoverPlan.plan_grass_cell(src, Vector2i(0, 0), d, dial)
	check(land.size() > 200, "the land's own grass, no reading: near grass stands (%d)" % land.size())
	check(CoverPlan.plan_cell(src, Vector2i(0, 0), d, dial).is_empty(), "no reading: no cover pieces")
	var names: Dictionary = {}
	for r: Array in land:
		names[r[0]] = true
		check(float(r[3]) > 0.0, "a clump has a height")
	check(names.has("fine_grass"), "fine blades on the land's grass: %s" % [names.keys()])
	for c: Vector2i in [Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1)]:
		var middle: Vector2 = CoverPlan.cell_middle(src, c)
		var inner := Rect2(middle - Vector2(4, 4), Vector2(8, 8))
		var there: Array = CoverPlan.plan_grass_cell(src, c, d, dial).filter(func(r: Array) -> bool: return inner.has_point(r[1]))
		check(there.is_empty(), "no near grass in the middle of cell %s (water, road, wood): %d" % [c, there.size()])
	var field: Array = CoverPlan.plan_grass_cell(src, Vector2i(3, 1), d, dial)
	var middle_f: Vector2 = CoverPlan.cell_middle(src, Vector2i(3, 1))
	var plot := Rect2(middle_f - Vector2(5, 5), Vector2(10, 10))
	check(field.filter(func(r: Array) -> bool: return plot.has_point(r[1])).is_empty(), "no near grass on a field's plot (its crops stand there)")
	var read := Image.create(3 * CoverCodecs.TEXELS_PER_CELL, 1, false, Image.FORMAT_RGBA8)
	put(read, Vector2i(0, 0), base("meadow", "meadow", 1.0, "growing", 0, 0), [accent("wildflowers", "whole")])
	put(read, Vector2i(1, 0), base("meadow", "meadow", 1.0, "growing", 0, 0), [accent("clover", "whole")])
	put(read, Vector2i(2, 0), base("dry_grass", "dry_grass", 1.0, "growing", 0, 0))
	var rsrc: CoverPlan.Source = source(read, noise, "accents")
	for pair: Array in [[Vector2i(0, 0), "fine_flowers"], [Vector2i(1, 0), "fine_clover"], [Vector2i(2, 0), "fine_dry"]]:
		var got: int = CoverPlan.plan_grass_cell(rsrc, pair[0], d, dial).filter(func(r: Array) -> bool: return r[0] == pair[1]).size()
		check(got > 5, "%s on cell %s (%d)" % [pair[1], pair[0], got])
	for clump: String in ["fine_grass", "fine_dry", "fine_flowers", "fine_clover", "fine_worn", "fine_tall"]:
		for v: int in range(CoverPlan.VARIANTS.size()):
			var mesh: ArrayMesh = CoverSettle.clump_mesh(CoverPlan.CLUMPS[clump], Color(1, 1, 1), null, v)
			check(mesh.get_aabb().end.y <= 1.06 and mesh.surface_get_array_index_len(0) >= 6, "%s variant %d: a small clump" % [clump, v])
	for clump: String in ["fine_grass", "fine_tall"]:
		check_lush_clump(clump)
		check_lush_lods(clump)
	var plain: Array = CoverSettle.clump_arrays(CoverPlan.CLUMPS["blades"], Color.WHITE, 0)
	check(plain[Mesh.ARRAY_TEX_UV] == null, "non-lush clumps keep the shared lighting untagged")
	var wheat_arrays: Array = CoverSettle.clump_arrays(CoverPlan.CLUMPS["stalks"], Color.WHITE, 0)
	var wheat_uvs: PackedVector2Array = wheat_arrays[Mesh.ARRAY_TEX_UV]
	var wheat_tagged: bool = wheat_uvs.size() == (wheat_arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	for uv: Vector2 in wheat_uvs:
		wheat_tagged = wheat_tagged and uv.x > 0.5
	check(wheat_tagged, "wheat sheaves carry the double-sided sweep tag")

func check_meadow(noise: Image) -> void:
	var cover := Image.create(4 * CoverCodecs.TEXELS_PER_CELL, 3, false, Image.FORMAT_RGBA8)
	for x: int in range(4):
		for y: int in range(3):
			put(cover, Vector2i(x, y), base("meadow", "meadow", 1.0, "growing", 0, 0))
	put(cover, Vector2i(0, 2), base("heath", "heath", 1.0, "growing", 0, 0))
	put(cover, Vector2i(1, 2), base("crop_other", "crop_other", 1.0, "growing", 0, 0))
	put(cover, Vector2i(2, 2), base("turf", "turf", 1.0, "growing", 0, 0))
	var src: CoverPlan.Source = source(cover, noise, "meadow")
	var d: Dictionary = CoverPlan.DETAIL["normal"]
	var dial: Dictionary = DistanceDial.numbers()
	var tall: Array = []
	var fine_heights: Array = []
	var by_cell: Dictionary = {}
	var patched_tints: Dictionary = {}
	var ground: CoverPlan.Ground = CoverPlan.Ground.new(src)
	var wrong_patched: int = 0
	var wrong_unpatched: int = 0
	var lush_total: int = 0
	var lush_tall: int = 0
	var warm_total: int = 0
	var warm_tall: int = 0
	var lush_heights: float = 0.0
	var lush_fine: int = 0
	var warm_heights: float = 0.0
	var warm_fine: int = 0
	var meadow_total: int = 0
	for x: int in range(4):
		for y: int in range(2):
			var c := Vector2i(x, y)
			var rows: Array = CoverPlan.plan_grass_cell(src, c, d, dial, [], ground)
			var cell_tall: int = 0
			for row: Array in rows:
				meadow_total += 1
				var p: Vector2 = row[1]
				var swath: float = CoverPlan.swath_at(src, p)
				var warm: bool = swath >= 0.58
				var lush: bool = swath <= 0.42
				if row[0] == "fine_tall":
					cell_tall += 1
					tall.append(float(row[3]))
				if row[0] == "fine_grass" or row[0] == "fine_tall":
					var tint: Color = row[4]
					if CoverPlan.ground_meadow_share(ground.at(p)) > 0.0:
						if tint != CoverPlan.MEADOW_COOL_TINT and tint != CoverPlan.MEADOW_WARM_TINT:
							wrong_patched += 1
						patched_tints[tint] = true
					else:
						if tint != Color(1, 1, 1):
							wrong_unpatched += 1
				if lush:
					lush_total += 1
					if row[0] == "fine_tall":
						lush_tall += 1
				if warm:
					warm_total += 1
					if row[0] == "fine_tall":
						warm_tall += 1
				if row[0] == "fine_grass":
					fine_heights.append(float(row[3]))
					if lush:
						lush_heights += float(row[3])
						lush_fine += 1
					if warm:
						warm_heights += float(row[3])
						warm_fine += 1
			by_cell[c] = cell_tall
	check(meadow_total > 200, "a meadow stands a full carpet of fine grass (%d)" % meadow_total)
	var classes: Dictionary = CoverPlan.cover_dial(dial)["classes"]
	var grass_class: Dictionary = classes.get("cover_grass", {})
	var count_far: float = float(grass_class.get("count_far", 1.0))
	var expected: float = CoverPlan.GRASS_DENSITY * CoverPlan.SIZE * CoverPlan.SIZE / 100.0 * count_far * 8.0
	check(meadow_total <= int(ceil(expected * 1.15)), "the meadow's fine grass stays within its density budget (%d)" % meadow_total)
	check(tall.size() > 10, "uneven patches of taller seed heads rise above the meadow's undergrowth (%d)" % tall.size())
	check(tall.size() * 2 < meadow_total, "taller tufts are a patch of the meadow, not its whole carpet (%d of %d)" % [tall.size(), meadow_total])
	check(wrong_patched == 0, "every meadow-patched pose carries a meadow tint (%d wrong)" % wrong_patched)
	check(wrong_unpatched == 0, "every unpatched pose keeps the white tint (%d wrong)" % wrong_unpatched)
	var most: int = 0
	var least: int = 1 << 30
	for c: Vector2i in by_cell:
		most = maxi(most, int(by_cell[c]))
		least = mini(least, int(by_cell[c]))
	check(most > 0 and least < most, "the taller tufts gather in uneven patches across the cells (%d..%d)" % [least, most])
	check(lush_total > 20 and warm_total > 20, "the meadow samples both sides of the swath (%d lush, %d warm)" % [lush_total, warm_total])
	var lush_rate: float = float(lush_tall) / maxf(float(lush_total), 1.0)
	var warm_rate: float = float(warm_tall) / maxf(float(warm_total), 1.0)
	check(lush_rate > warm_rate * 1.5, "taller tufts favour the lush swath (%.3f against %.3f)" % [lush_rate, warm_rate])
	check(lush_fine > 0 and warm_fine > 0 and lush_heights / lush_fine > warm_heights / warm_fine * 1.15,
		"shorter grass follows the warmer swath (%.2f against %.2f)" % [warm_heights / maxf(warm_fine, 1.0), lush_heights / maxf(lush_fine, 1.0)])
	check(patched_tints.size() == 2 and patched_tints.has(CoverPlan.MEADOW_COOL_TINT) and patched_tints.has(CoverPlan.MEADOW_WARM_TINT),
		"meadow-patched poses use only the two discrete tints (%d)" % patched_tints.size())
	var low: float = INF
	var high: float = 0.0
	for height: float in fine_heights:
		low = minf(low, height)
		high = maxf(high, height)
	check(low < 0.2, "short grass patches draw the fine blades lower (%.2f)" % low)
	check(high <= 0.55 * CoverPlan.MEADOW_LUSH_GROW + 1e-4 and high > 0.25, "lush grass keeps its tall undergrowth (%.2f)" % high)
	var tallest: float = 0.0
	for height: float in tall:
		tallest = maxf(tallest, height)
	check(tallest > high, "a taller seed head stands above the fine undergrowth (%.2f against %.2f)" % [tallest, high])
	var mean: float = float(meadow_total) / 8.0
	var heath: Array = CoverPlan.plan_grass_cell(src, Vector2i(0, 2), d, dial)
	check(float(heath.size()) < mean * 0.5, "sparse land keeps far fewer blades than the meadow's per-cell mean (%.0f against %.0f)" % [heath.size(), mean])
	check(heath.all(func(row: Array) -> bool: return row[0] != "fine_tall"), "sparse land grows no meadow tall patch")
	var turf: Array = CoverPlan.plan_grass_cell(src, Vector2i(2, 2), d, dial)
	var turf_only: int = 0
	var turf_blend: int = 0
	for row: Array in turf:
		var p: Vector2 = row[1]
		var key := Vector2i(floori(p.x / CoverPlan.READ_STEP), floori(p.y / CoverPlan.READ_STEP))
		var e: Dictionary = CoverPlan.summary(src, (Vector2(key) + Vector2(0.5, 0.5)) * CoverPlan.READ_STEP)
		var w: Dictionary = e["w"]
		var lush: float = 0.0
		for name: String in CoverPlan.MEADOW_PATCH_KINDS:
			lush += float(w.get(name, 0.0))
		var turf_weight: float = float(w.get("turf", 0.0))
		if turf_weight >= lush:
			turf_only += 1
			check(row[0] != "fine_tall", "turf-dominant ground keeps no meadow tall patch: %s at %s" % [row[0], p])
			check(row[4] == Color(1, 1, 1), "turf-dominant ground keeps its unpatched tint at %s" % p)
		else:
			turf_blend += 1
	check(turf_only > 0 and turf_only + turf_blend == turf.size(), "turf cell separates its own ground (%d) from meadow blend (%d)" % [turf_only, turf_blend])
	var pure_cover := Image.create(3 * CoverCodecs.TEXELS_PER_CELL, 3, false, Image.FORMAT_RGBA8)
	for x: int in range(3):
		for y: int in range(3):
			put(pure_cover, Vector2i(x, y), base("turf", "turf", 1.0, "growing", 0, 0))
	var pure_src: CoverPlan.Source = source(pure_cover, noise, "meadow_turf")
	var pure_turf: Array = CoverPlan.plan_grass_cell(pure_src, Vector2i(1, 1), d, dial)
	check(pure_turf.size() > 100, "pure turf stands its short grass (%d)" % pure_turf.size())
	check(pure_turf.all(func(row: Array) -> bool: return row[0] != "fine_tall"), "pure turf keeps its short grass without meadow tall patch")
	check(pure_turf.all(func(row: Array) -> bool: return row[4] == Color(1, 1, 1)), "pure turf keeps its unpatched tint")
	var plough_cell := Vector2i(1, 2)
	var plough: Array = CoverPlan.plan_grass_cell(src, plough_cell, d, dial)
	var plough_middle: Vector2 = CoverPlan.cell_middle(src, plough_cell)
	var plot := Rect2(plough_middle - Vector2(5, 5), Vector2(10, 10))
	check(plough.filter(func(row: Array) -> bool: return plot.has_point(row[1])).is_empty(), "the plough's owned plot keeps no meadow growth")
	var seam_a: Vector2 = Vector2(7.999, -NORTH * 16.0 + 4.0)
	var seam_b: Vector2 = Vector2(8.001, -NORTH * 16.0 + 4.0)
	check(absf(CoverPlan.swath_at(src, seam_a) - CoverPlan.swath_at(src, seam_b)) < 0.01,
		"the meadow swath crosses a cell boundary unbroken")
	var meadow_cell := Vector2i(2, 0)
	var free: Array = CoverPlan.plan_grass_cell(src, meadow_cell, d, dial)
	var middle: Vector2 = CoverPlan.cell_middle(src, meadow_cell)
	var open: PiecePlacer.Clear = PiecePlacer.clear_of(RoomArea.plain(), middle)
	check(CoverPlan.plan_grass_cell(src, meadow_cell, d, dial, [open]) == free, "an open way leaves the meadow's grass as it grows")
	var doors: Array[Vector3] = [Vector3.ZERO]
	var walled: PiecePlacer.Clear = PiecePlacer.clear_of(ActiveArea.inside(Rect2(-8.0, -8.0, 16.0, 16.0), doors), middle)
	var cleared: Array = CoverPlan.plan_grass_cell(src, meadow_cell, d, dial, [walled])
	check(cleared.size() < free.size(), "a walled room's door clears the meadow's grass (%d of %d)" % [cleared.size(), free.size()])
	for row: Array in cleared:
		var local := Vector3((row[1] as Vector2).x - middle.x, 0.0, (row[1] as Vector2).y - middle.y)
		check(not walled.area.at_door(local), "no meadow grass at a walled room's door: %s at %s" % [row[0], row[1]])
	var spec: Dictionary = CoverPlan.CLUMPS["fine_tall"]
	var tip: Color = spec["tip"]
	var foot: Color = spec["foot"]
	var seeded: int = int(spec.get("seed_heads", 0))
	var tall_count: int = int(spec["blades"])
	var under_count: int = int(spec["undergrowth"])
	check(seeded > 0 and not spec.has("heads") and tip.r > foot.r and tip.r / maxf(tip.g, 1e-4) > foot.r / maxf(foot.g, 1e-4),
		"tall meadow tips warm toward straw and carry tapered seed heads")
	check(bool(spec.get("lush", false)) and int(spec.get("bunches", 0)) >= 4 and under_count >= tall_count
		and float(spec.get("radius", 0.0)) >= 1.15,
		"tall meadow grass grows bunches over a dense basal carpet")
	var arrays: Array = CoverSettle.clump_arrays(spec, Color.WHITE, 0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	check(indices.size() == tall_count * 9 + seeded * 6 + under_count * 3,
		"tall blades curve through three triangles, short tufts take one, and each seed head adds two")
	check(verts.size() == tall_count * 5 + seeded * 4 + under_count * 3, "each lush blade has a bend and taper cross-sections")
	var up_facing: bool = true
	for normal: Vector3 in normals:
		up_facing = up_facing and normal.y > 0.5
	check(up_facing, "meadow blades and seed heads face upward")
	var tall_sum: float = 0.0
	for b: int in range(tall_count):
		var at_b: int = b * 9 if b < seeded else seeded * 9 + (b - seeded) * 5
		var root_mid: Vector3 = (verts[at_b] + verts[at_b + 1]) * 0.5
		var mid_mid: Vector3 = (verts[at_b + 2] + verts[at_b + 3]) * 0.5
		var stem_tip: Vector3 = verts[at_b + 4]
		var top_at: int = at_b + 8 if b < seeded else at_b + 4
		var top: Vector3 = verts[top_at]
		check((verts[at_b] - verts[at_b + 1]).length() > (verts[at_b + 2] - verts[at_b + 3]).length()
			and (verts[at_b + 2] - verts[at_b + 3]).length() > 0.001, "meadow blade %d tapers from foot to mid" % b)
		var mid_share: float = (mid_mid.y - root_mid.y) / (stem_tip.y - root_mid.y)
		check((mid_mid - root_mid.lerp(stem_tip, mid_share)).length() > 0.01,
			"meadow blade %d bends its mid-section off the straight chord at the same height" % b)
		tall_sum += top.y
	var under_from: int = tall_count * 5 + seeded * 4
	var under_high: float = 0.0
	var under_sum: float = 0.0
	for u: int in range(under_count):
		var at_u: int = under_from + u * 3
		var top_u: Vector3 = verts[at_u + 2]
		check((verts[at_u] - verts[at_u + 1]).length() > 0.001 and top_u.y > 0.0,
			"undergrowth blade %d is one tapered triangle" % u)
		under_high = maxf(under_high, top_u.y)
		under_sum += top_u.y
	check(under_high <= float(spec["under_high"]) + 1e-4, "short undergrowth stays low (%.2f)" % under_high)
	check(tall_sum / float(tall_count) > under_sum / float(under_count) * 1.5,
		"taller meadow blades rise well above the basal carpet (%.2f against %.2f)" % [tall_sum / float(tall_count), under_sum / float(under_count)])
	for h: int in range(seeded):
		var head_at: int = h * 9
		var stem_top: Vector3 = verts[head_at + 4]
		var ear_low: Vector3 = verts[head_at + 5]
		var left: Vector3 = verts[head_at + 6]
		var right: Vector3 = verts[head_at + 7]
		var head_top: Vector3 = verts[head_at + 8]
		check((ear_low - stem_top).length() < 1e-5, "seed head %d shares its stem junction" % h)
		check(head_top.y > stem_top.y and left.y > stem_top.y and right.y > stem_top.y,
			"seed head %d extends up from the junction" % h)
		check(ear_low.y < head_top.y and left.y < head_top.y and right.y < head_top.y, "seed head %d lies along the upper stem" % h)
		check((left - right).length() > 0.001 and ear_low.distance_to(head_top) > (left - right).length() * 3.5,
			"seed head %d is a much slimmer elongated tapered spike" % h)
		check(colours[head_at + 8].r > colours[head_at + 8].b, "seed head %d is warm straw" % h)
	var p_way: Vector2 = Vector2(4.0, -NORTH * 16.0 + 4.0)
	var unmarked: Image = Image.create(32, 32, false, Image.FORMAT_RGBA8)
	unmarked.fill(Color(0.0, 0.1, 0.2, 0.0))
	var flagged: Image = unmarked.duplicate()
	flagged.fill(Color(0.0, 0.4, 0.5, 0.0))
	var marked: Image = unmarked.duplicate()
	marked.fill(Color(0.0, 0.1, 0.7, 0.0))
	check(absf(CoverSettle.path_distance(p_way, WEST, NORTH, null, Vector2i.ZERO, "grass") - 1.0) < 1e-4,
		"grass stands on absent paint")
	check(absf(CoverSettle.path_distance(p_way, WEST, NORTH, unmarked, Vector2i.ZERO, "grass") - 1.0) < 1e-4
		and absf(CoverSettle.path_distance(p_way, WEST, NORTH, unmarked, Vector2i.ZERO, "cover") - 0.1) < 0.01,
		"grass ignores an unmarked walk while other pieces read its distance")
	check(absf(CoverSettle.path_distance(p_way, WEST, NORTH, flagged, Vector2i.ZERO, "grass") - 0.4) < 0.01,
		"grass reads the distance of a flagged trail")
	check(absf(CoverSettle.path_distance(p_way, WEST, NORTH, marked, Vector2i.ZERO, "grass") - 0.1) < 0.01,
		"grass reads the distance of a marked road")
	var edge_paint: Image = Image.create(32, 32, false, Image.FORMAT_RGBA8)
	edge_paint.fill(Color8(0, 26, 0, 0))
	for at: Vector2i in [Vector2i(5, 5), Vector2i(6, 5), Vector2i(5, 6)]:
		edge_paint.set_pixel(at.x, at.y, Color8(0, 26, 255, 0))
	var edge_distance: float = CoverSettle.path_distance(p_way, WEST, NORTH, edge_paint, Vector2i.ZERO, "grass")
	check(edge_paint.get_pixel(6, 6).b < CoverSettle.PATH_MARKED and absf(edge_distance - 26.0 / 255.0) < 0.01
		and edge_distance < CoverSettle.PATH_CLEAR,
		"grass reads a marked road's nonuniform edge bilinearly, not its nearest unmarked texel")
	var worn_edge: Image = Image.create(32, 32, false, Image.FORMAT_RGBA8)
	worn_edge.fill(Color8(0, 102, 0, 0))
	for at: Vector2i in [Vector2i(5, 5), Vector2i(6, 5), Vector2i(5, 6)]:
		worn_edge.set_pixel(at.x, at.y, Color8(0, 102, 255, 0))
	var worn_edge_distance: float = CoverSettle.path_distance(p_way, WEST, NORTH, worn_edge, Vector2i.ZERO, "grass")
	var edge_row: Array = ["fine_grass", p_way, 0.0, 0.5, Color.WHITE, 0.0, 0.0, 1.0]
	var edge_adjusted: Array = CoverSettle.adjust_row("fine_grass", edge_row, "grass", worn_edge_distance)
	check(worn_edge_distance >= CoverSettle.PATH_CLEAR and worn_edge_distance < CoverSettle.WORN_EDGE
		and absf(worn_edge_distance - 102.0 / 255.0) < 0.01,
		"grass reads a nonuniform trail edge's blended distance inside the worn band")
	check(edge_adjusted.is_empty() or (str(edge_adjusted[0]) == "fine_worn"
		and absf(float(edge_adjusted[1]) - CoverPlan.height_of("fine_worn", CoverPlan.hash_at(p_way, 92))) < 1e-5),
		"a nonuniform edge's worn grass takes its worn piece and height, not its nearest unmarked ground")
	var wheat_foot: float = 1.0
	var near_trail: Image = Image.create(32, 32, false, Image.FORMAT_RGBA8)
	near_trail.fill(Color(1.0, 1.0, 0.0, 0.0))
	near_trail.set_pixel(6, 6, Color8(0, 102, 128, 0))
	near_trail.set_pixel(7, 6, Color8(0, 0, 128, 0))
	var near_p := Vector2(5.9, -155.0)
	var safe_p := Vector2(5.05, -155.0)
	check(not CoverSettle.wheat_path_open(near_p, WEST, NORTH, near_trail, Vector2i.ZERO, null, wheat_foot)
		and CoverSettle.wheat_path_open(safe_p, WEST, NORTH, near_trail, Vector2i.ZERO, null, wheat_foot),
		"bilinear wheat path sampling separates a nearer marked trail and a safe side within one sampled texel")
	var way_paint: Image = Image.create(32, 32, false, Image.FORMAT_RGBA8)
	way_paint.fill(Color(1.0, 1.0, 0.0, 0.0))
	way_paint.set_pixel(6, 6, Color8(0, 200, 128, 0))
	var way_center := Vector2(5.0, -155.0)
	var ways: Image = Image.create(32, 32, false, Image.FORMAT_RGBA8)
	ways.fill(Color(1.0, 1.0, 0.0, 0.0))
	ways.set_pixel(6, 6, Color8(140, 128, 40, 255))
	check(not CoverSettle.wheat_path_open(way_center, WEST, NORTH, way_paint, Vector2i.ZERO, ways, wheat_foot),
		"ways offset guards the whole wheat footprint near a marked trail")
	ways.set_pixel(6, 6, Color8(160, 128, 40, 255))
	check(CoverSettle.wheat_path_open(way_center, WEST, NORTH, way_paint, Vector2i.ZERO, ways, wheat_foot),
		"a wider ways offset clears the marked trail edge")
	ways.set_pixel(6, 6, Color8(160, 128, 48, 255))
	check(not CoverSettle.wheat_path_open(way_center, WEST, NORTH, way_paint, Vector2i.ZERO, ways, wheat_foot),
		"a wider variable ways half width keeps the wheat footprint clear")
	var opposite_paint: Image = Image.create(32, 32, false, Image.FORMAT_RGBA8)
	opposite_paint.fill(Color(1.0, 1.0, 0.0, 0.0))
	opposite_paint.set_pixel(6, 6, Color8(0, 102, 166, 0))
	opposite_paint.set_pixel(7, 6, Color8(0, 102, 166, 0))
	ways.set_pixel(6, 6, Color8(160, 128, 64, 255))
	ways.set_pixel(7, 6, Color8(96, 128, 64, 255))
	check(not CoverSettle.wheat_path_open(Vector2(6.0, -155.0), WEST, NORTH, opposite_paint, Vector2i.ZERO, ways, wheat_foot),
		"opposite signed offsets at a marked road centre cancel and stay blocked")
	var short_paint: Image = Image.create(32, 32, false, Image.FORMAT_RGBA8)
	short_paint.fill(Color8(0, 80, 128, 0))
	var gentle_paint: Image = Image.create(32, 32, false, Image.FORMAT_RGBA8)
	gentle_paint.fill(Color8(0, 82, 128, 0))
	check(not CoverSettle.wheat_path_open(p_way, WEST, NORTH, short_paint, Vector2i.ZERO, null, 0.1)
		and CoverSettle.wheat_path_open(p_way, WEST, NORTH, gentle_paint, Vector2i.ZERO, null, 0.1),
		"short growth keeps the original minimum path clearance")
	check(CoverSettle.wheat_path_open(p_way, WEST, NORTH, unmarked, Vector2i.ZERO, null, wheat_foot)
		and CoverSettle.wheat_path_open(p_way, WEST, NORTH, null, Vector2i.ZERO, null, wheat_foot),
		"growing wheat ignores unmarked corridors and absent paint")
	check(not CoverSettle.wheat_path_open(p_way, WEST, NORTH, marked, Vector2i.ZERO, null, wheat_foot),
		"growing wheat keeps off a marked road's centre")

func check_tall_grass(noise: Image) -> void:
	var cover := Image.create(3 * CoverCodecs.TEXELS_PER_CELL, 3, false, Image.FORMAT_RGBA8)
	for x: int in range(3):
		for y: int in range(3):
			put(cover, Vector2i(x, y), base("tall_grass", "tall_grass", 1.0, "growing", 0, 0))
	var rows: Array = CoverPlan.plan_grass_cell(source(cover, noise, "tall_grass"), Vector2i(1, 1), CoverPlan.DETAIL["normal"], DistanceDial.numbers())
	var counts: Dictionary[String, int] = {"fine_grass": 0, "fine_tall": 0}
	var sums: Dictionary[String, float] = {"fine_grass": 0.0, "fine_tall": 0.0}
	for row: Array in rows:
		if counts.has(row[0]):
			counts[row[0]] += 1
			sums[row[0]] += float(row[3])
	check(counts["fine_grass"] > 40 and counts["fine_tall"] > 40,
		"overgrown ground grows short grass and tall grass (%d and %d)" % [counts["fine_grass"], counts["fine_tall"]])
	var short: float = sums["fine_grass"] / maxi(counts["fine_grass"], 1)
	var tall: float = sums["fine_tall"] / maxi(counts["fine_tall"], 1)
	check(tall > short * 2.2, "on overgrown ground the tall grass stands clearly above the short (%.2f against %.2f)" % [tall, short])

func check_wheat(noise: Image) -> void:
	var cover := Image.create(4 * CoverCodecs.TEXELS_PER_CELL, 2, false, Image.FORMAT_RGBA8)
	put(cover, Vector2i(0, 0), base("crop_grain", "crop_grain", 1.0, "growing", 0, 10))
	put(cover, Vector2i(1, 0), base("crop_grain", "crop_grain", 1.0, "growing", 0, 18))
	put(cover, Vector2i(2, 0), base("crop_grain", "crop_grain", 1.0, "growing", 0, 26))
	put(cover, Vector2i(3, 0), base("crop_grain", "crop_grain", 1.0, "harvested", CoverCodecs.VARIANT_STUBBLE, 0))
	put(cover, Vector2i(0, 1), base("crop_grain", "crop_grain", 1.0, "withered", 0, 10))
	put(cover, Vector2i(1, 1), base("crop_grain", "crop_grain", 1.0, "fallow", 0, 10))
	put(cover, Vector2i(2, 1), base("crop_grain", "crop_grain", 1.0, "burnt", 0, 10))
	put(cover, Vector2i(3, 1), base("crop_other", "crop_other", 1.0, "growing", 0, 10))
	var src: CoverPlan.Source = source(cover, noise, "wheat")
	var dial: Dictionary = DistanceDial.numbers()
	var detail: Dictionary = CoverPlan.DETAIL["normal"]
	check_wheat_fields(src, dial, detail)
	check_wheat_clearance(src, dial, detail)
	check_wheat_geometry()

func check_wheat_fields(src: CoverPlan.Source, dial: Dictionary, detail: Dictionary) -> void:
	var inset: float = CoverPlan.SIZE * (0.5 - CoverCodecs.FIELD_MARGIN - CoverCodecs.FIELD_EDGE_BAND)
	var plots: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)]
	var tints: Dictionary = {}
	var look_table: Dictionary = CoverSettle.look_table()
	var mesh_keys: Dictionary = {}
	for c: Vector2i in plots:
		var plans: Array = CoverPlan.plan_cell(src, c, detail, dial)
		check(plans == CoverPlan.plan_cell(src, c, detail, dial), "mature grain plot %s repeats its rows deterministically" % c)
		var middle: Vector2 = CoverPlan.cell_middle(src, c)
		var plot := Rect2(middle - Vector2(inset, inset), Vector2(inset, inset) * 2.0)
		var stalks: Array = plans.filter(func(r: Array) -> bool: return r[0] == "stalks")
		check(stalks.size() > 100, "mature grain plot %s stands a full sheaf crop (%d)" % [c, stalks.size()])
		var low: float = INF
		var high: float = 0.0
		var inside_plot: bool = true
		var full_growth: bool = true
		var finitely_tinted: bool = true
		for i: int in range(stalks.size()):
			var r: Array = stalks[i]
			var p: Vector2 = r[1]
			var foot: float = float(r[CoverPlan.ROW_FOOT]) if r.size() > CoverPlan.ROW_FOOT else float(r[3])
			inside_plot = inside_plot and plot.grow(-CoverPlan.wheat_reach(foot)).grow(1e-4).has_point(p)
			full_growth = full_growth and r.size() > CoverPlan.ROW_FOOT and absf(float(r[3]) - foot) < 1e-5 \
				and float(r[3]) >= 0.75 - 1e-4 and float(r[3]) <= 1.05 + 1e-4
			finitely_tinted = finitely_tinted and CoverPlan.GRAIN_RIPENESS.has(r[4] as Color)
			tints[r[4]] = true
			low = minf(low, float(r[3]))
			high = maxf(high, float(r[3]))
			if i < 40:
				var tint_colour: Color = r[4] as Color
				var look: Array = CoverSettle.look_row(look_table, "stalks", tint_colour, fposmod(float(r[2]) * 1.618, 1.0))
				if not look.is_empty():
					mesh_keys[look[0]] = true
		check(inside_plot, "mature grain plot %s keeps its sheaf footprint off the headlands" % c)
		check(full_growth, "mature grain plot %s keeps its full outdoor height range" % c)
		check(finitely_tinted, "mature grain plot %s uses the finite ripeness palette" % c)
		check(low < 0.85 and high > 1.0 and high - low > 0.15, "mature grain plot %s varies its full heights (%.2f..%.2f)" % [c, low, high])
	check(tints.size() <= CoverPlan.GRAIN_RIPENESS.size(), "mature grain keeps a bounded tint set (%d)" % tints.size())
	check(not mesh_keys.is_empty() and mesh_keys.size() <= CoverPlan.GRAIN_RIPENESS.size() * CoverPlan.VARIANTS.size(),
		"wheat clump mesh keys stay bounded (%d)" % mesh_keys.size())
	var harvested: Array = CoverPlan.plan_cell(src, Vector2i(3, 0), detail, dial)
	check(harvested.all(func(r: Array) -> bool: return r[0] != "stalks"), "harvested grain keeps stubble and no growing wheat")
	var plough: Array = CoverPlan.plan_cell(src, Vector2i(3, 1), detail, dial)
	check(plough.all(func(r: Array) -> bool: return r[0] != "stalks"), "another field keeps no standing wheat")
	var burnt: Array = CoverPlan.plan_cell(src, Vector2i(2, 1), detail, dial)
	check(burnt.all(func(r: Array) -> bool: return r[0] != "stalks"), "a burnt field keeps no standing wheat")
	for c: Vector2i in [Vector2i(0, 1), Vector2i(1, 1)]:
		var old_middle: Vector2 = CoverPlan.cell_middle(src, c)
		var old_room: PiecePlacer.Clear = PiecePlacer.clear_of(RoomArea.plain(), old_middle)
		var old_rows: Array = CoverPlan.plan_cell(src, c, detail, dial).filter(func(r: Array) -> bool: return r[0] == "stalks")
		check(not old_rows.is_empty() and old_rows.all(func(r: Array) -> bool: return r.size() == 8),
			"non-growing grain %s keeps its legacy row and path rules" % c)
		check(CoverSettle.path_layer("stalks", old_rows[0] as Array, "cover") == "cover",
			"non-growing grain %s reads the cover path lanes" % c)
		var old_held: Array = CoverPlan.plan_cell(src, c, detail, dial, [old_room])
		var old_inside: int = 0
		for r: Array in old_held:
			if r[0] != "stalks":
				continue
			var local := Vector3((r[1] as Vector2).x - old_middle.x, 0.0, (r[1] as Vector2).y - old_middle.y)
			if not old_room.area.keeps_clear(local, 0.0):
				old_inside += 1
		var old_free_inside: int = 0
		for r: Array in old_rows:
			var local := Vector3((r[1] as Vector2).x - old_middle.x, 0.0, (r[1] as Vector2).y - old_middle.y)
			if not old_room.area.keeps_clear(local, 0.0):
				old_free_inside += 1
		check(old_inside == 0 and old_free_inside > 10, "non-growing grain %s stays off open walking areas" % c)

func check_wheat_clearance(src: CoverPlan.Source, dial: Dictionary, detail: Dictionary) -> void:
	var spec: Dictionary = CoverPlan.CLUMPS["stalks"]
	var inset: float = CoverPlan.SIZE * (0.5 - CoverCodecs.FIELD_MARGIN - CoverCodecs.FIELD_EDGE_BAND)
	var c0 := Vector2i(0, 0)
	var middle: Vector2 = CoverPlan.cell_middle(src, c0)
	var plot := Rect2(middle - Vector2(inset, inset), Vector2(inset, inset) * 2.0)
	var free_stalks: Array = CoverPlan.plan_cell(src, c0, detail, dial).filter(func(r: Array) -> bool: return r[0] == "stalks")
	var room: PiecePlacer.Clear = PiecePlacer.clear_of(RoomArea.plain(), middle)
	var room_rows: Array = CoverPlan.plan_cell(src, c0, detail, dial, [room])
	check(room_rows == CoverPlan.plan_cell(src, c0, detail, dial, [room]), "grain rows with a room clear repeat deterministically")
	var room_stalks: Array = room_rows.filter(func(r: Array) -> bool: return r[0] == "stalks")
	check(room_stalks.size() == free_stalks.size() and room_stalks.size() > 100,
		"an open room's area and ways keep the wheat row count (%d of %d)" % [room_stalks.size(), free_stalks.size()])
	var same_rows: bool = true
	var footprints: bool = true
	for i: int in range(mini(room_stalks.size(), free_stalks.size())):
		var a: Array = free_stalks[i]
		var b: Array = room_stalks[i]
		same_rows = same_rows and a[1] == b[1] and absf(float(a[2]) - float(b[2])) < 1e-5 and a[4] == b[4] \
			and absf(float(a[5]) - float(b[5])) < 1e-6 and int(a[6]) == int(b[6]) and absf(float(a[7]) - float(b[7])) < 1e-6
		footprints = footprints and b.size() > CoverPlan.ROW_FOOT and absf(float(b[CoverPlan.ROW_FOOT]) - float(a[3])) < 1e-5
	check(same_rows, "open area and ways preserve wheat row centres, yaw, thinning, keys and palette")
	check(footprints, "shortened wheat keeps its full footprint height")
	check(CoverSettle.path_layer("stalks", room_stalks[0] as Array, "cover") == "wheat"
		and CoverSettle.path_layer("stubble", room_stalks[0] as Array, "cover") == "cover",
		"only growing stalks read the wheat path layer")
	var max_radii: Array[float] = []
	var max_heights: Array[float] = []
	var worst_reach: float = 0.0
	for v: int in range(CoverPlan.VARIANTS.size()):
		var made: Array = CoverSettle.clump_arrays(spec, Color.WHITE, v)
		var verts: PackedVector3Array = made[Mesh.ARRAY_VERTEX]
		var mr: float = 0.0
		var mh: float = 0.0
		for point: Vector3 in verts:
			mr = maxf(mr, Vector2(point.x, point.z).length())
			mh = maxf(mh, point.y)
		max_radii.append(mr)
		max_heights.append(mh)
		worst_reach = maxf(worst_reach, mr)
	check(worst_reach <= float(spec["reach"]) + 1e-4,
		"wheat mesh overhang stays inside its conservative footprint (%.3f <= %.2f)" % [worst_reach, float(spec["reach"])])
	var inside: int = 0
	var in_area: int = 0
	var in_way: int = 0
	var overhang: int = 0
	var eased: int = 0
	var full: int = 0
	var capped: bool = true
	var overhang_capped: bool = true
	var full_ok: bool = true
	var y_only: bool = true
	var headland_ok: bool = true
	var bounds_ok: bool = true
	var short_low: float = INF
	var short_high: float = 0.0
	for i: int in range(room_stalks.size()):
		var r: Array = room_stalks[i]
		var other: Array = free_stalks[i]
		var tall: float = float(other[3])
		var foot: float = float(r[CoverPlan.ROW_FOOT])
		var reach: float = CoverPlan.wheat_reach(foot)
		var p: Vector2 = r[1]
		var local := Vector3(p.x - middle.x, 0.0, p.y - middle.y)
		var gap: float = CoverPlan.ease_gap(room.area, local, reach)
		var height: float = float(r[3])
		var variant: int = mini(int(fposmod(float(r[2]) * 1.618, 1.0) * CoverPlan.VARIANTS.size()), CoverPlan.VARIANTS.size() - 1)
		headland_ok = headland_ok and plot.grow(-max_radii[variant] * foot).grow(1e-4).has_point(p)
		bounds_ok = bounds_ok and max_heights[variant] * height <= tall + 1e-4
		if gap <= 0.0:
			inside += 1
			if room.area.on_area(local, reach):
				in_area += 1
			if room.area.on_way(local, reach):
				in_way += 1
			if room.area.keeps_clear(local, 0.0):
				overhang += 1
				overhang_capped = overhang_capped and height <= CoverPlan.WHEAT_KNEE_CAP + 1e-6
			capped = capped and height <= CoverPlan.WHEAT_KNEE_CAP + 1e-6 and max_heights[variant] * height <= CoverPlan.WHEAT_KNEE_CAP + 1e-4
			short_low = minf(short_low, height)
			short_high = maxf(short_high, height)
			if height < tall - 1e-5:
				var scales: Vector3 = CoverSettle.scale_basis("stalks", r, float(r[2]), 1.0, height).get_scale()
				y_only = y_only and absf(scales.y - height) < 1e-4 and absf(scales.x - foot) < 1e-4 and absf(scales.z - foot) < 1e-4
		elif gap < CoverPlan.WHEAT_KNEE_EASE:
			eased += 1
		else:
			full += 1
			full_ok = full_ok and absf(height - tall) < 1e-5
	check(inside > 50 and in_area > 10 and in_way > 10, "the open room cuts a real area and ways through the crop (%d, %d, %d)" % [inside, in_area, in_way])
	check(overhang > 10 and overhang_capped, "whole sheaves overhanging the open area or ways cap at knee height (%d)" % overhang)
	check(capped, "wheat sheaves including their ears stay at most knee height on the outdoor area and ways")
	check(short_high <= CoverPlan.WHEAT_KNEE_CAP + 1e-6 and short_low > 0.2 and short_high - short_low > 0.02,
		"short wheat keeps a natural height variation up to the knee cap (%.2f..%.2f)" % [short_low, short_high])
	check(y_only, "shortened wheat scales only in y and preserves its footprint")
	check(headland_ok and bounds_ok, "every wheat sheaf's transformed ears stay inside its plot and natural bounds")
	check(eased > 0 and full > 50 and full_ok,
		"wheat eases up beyond its footprint and stands full height outside (%d eased, %d full)" % [eased, full])
	var worn_p := Vector2.ZERO
	for i: int in range(1000):
		worn_p = Vector2(float(i) * 0.01, 0.0)
		if CoverPlan.hash_at(worn_p, 91) <= CoverSettle.WORN_KEEP:
			break
	var worn_distance: float = 0.4
	check(worn_distance >= CoverSettle.PATH_CLEAR and worn_distance < CoverSettle.WORN_EDGE,
		"the worn test verge survives path clearance inside the worn edge")
	var worn_row: Array = ["fine_grass", worn_p, 0.0, 0.5, Color.WHITE, 0.0, 0.0, 1.0]
	var adjusted: Array = CoverSettle.adjust_row("fine_grass", worn_row, "grass", worn_distance)
	check(not adjusted.is_empty() and str(adjusted[0]) == "fine_worn", "grass worn by a path resolves to fine_worn")
	if not adjusted.is_empty():
		var worn_height: float = float(adjusted[1])
		check(absf(worn_height - CoverPlan.height_of("fine_worn", CoverPlan.hash_at(worn_p, 92))) < 1e-5
			and absf(worn_height - 0.5) > 1e-3, "worn grass recalculates its height")
		var worn_scales: Vector3 = CoverSettle.scale_basis("fine_worn", worn_row, 0.0, 1.0, worn_height).get_scale()
		check(absf(worn_scales.y - worn_height) < 1e-4 and absf(worn_scales.x - worn_height) < 1e-4,
			"scale_basis uses the resolved worn height")
	var doors: Array[Vector3] = [Vector3(4.0, 0.0, 0.0)]
	var walled: PiecePlacer.Clear = PiecePlacer.clear_of(ActiveArea.inside(Rect2(-4.0, -4.0, 8.0, 8.0), doors), middle)
	var walled_stalks: Array = CoverPlan.plan_cell(src, c0, detail, dial, [walled]).filter(func(r: Array) -> bool: return r[0] == "stalks")
	var expected: int = 0
	var overhang_blocked: int = 0
	for r: Array in free_stalks:
		var p: Vector2 = r[1]
		var local := Vector3(p.x - middle.x, 0.0, p.y - middle.y)
		var reach: float = CoverPlan.wheat_reach(float(r[3]))
		if walled.area.keeps_clear(local, reach):
			expected += 1
		elif walled.area.keeps_clear(local, 0.0):
			overhang_blocked += 1
	check(walled_stalks.size() == expected and expected > 0 and expected < free_stalks.size(),
		"walled room clearance removes the wheat whose footprint touches its area or ways (%d of %d)" % [walled_stalks.size(), free_stalks.size()])
	check(overhang_blocked > 0, "walled area guards its boundary against overhanging sheaves (%d)" % overhang_blocked)
	var walled_ok: bool = true
	for r: Array in walled_stalks:
		var p: Vector2 = r[1]
		var local := Vector3(p.x - middle.x, 0.0, p.y - middle.y)
		var reach: float = CoverPlan.wheat_reach(float(r[3]))
		walled_ok = walled_ok and walled.area.grows(local) and walled.area.keeps_clear(local, reach) and not walled.area.at_door(local, reach) \
			and float(r[3]) >= 0.75 - 1e-4 and float(r[3]) <= 1.05 + 1e-4
	check(walled_ok, "a walled room's area, ways and door stay clear of the whole wheat sheaf")
	var swing_row: Dictionary = {"states": ["open", "closed"], "leaf": {"kind": "plank", "size": [2.0, 3.2]},
		"faces": {"a": {"room": "house", "dir": "north", "window": {"at": [0.0, 8.0]}}}}
	var outside: ActiveArea = ActiveArea.outdoor(Vector3.ZERO, ActiveArea.every_side())
	outside.reserve_swing(swing_row, "house", Grid.SIDES.find("north"))
	check(not outside.indoor and not outside.swings.is_empty(), "the open outdoor test room lays a real door swing")
	var swing_clear: PiecePlacer.Clear = PiecePlacer.clear_of(outside, middle)
	var swing_stalks: Array = CoverPlan.plan_cell(src, c0, detail, dial, [swing_clear]).filter(func(r: Array) -> bool: return r[0] == "stalks")
	var expected_swing: Array = []
	var swing_blocked: int = 0
	var swing_overhang: int = 0
	var swing_walk: int = 0
	var kept_walk: int = 0
	var kept_capped: bool = true
	for r: Array in room_stalks:
		var p: Vector2 = r[1]
		var local := Vector3(p.x - middle.x, 0.0, p.y - middle.y)
		var reach: float = CoverPlan.wheat_reach(float(r[CoverPlan.ROW_FOOT]))
		if outside.clears_swing(local, reach):
			expected_swing.append(r)
			if outside.on_way(local, 0.0) or outside.on_area(local, 0.0):
				kept_walk += 1
				kept_capped = kept_capped and float(r[3]) <= CoverPlan.WHEAT_KNEE_CAP + 1e-6
		else:
			swing_blocked += 1
			if outside.clears_swing(local, 0.0):
				swing_overhang += 1
			if outside.on_way(local, 0.0) or outside.on_area(local, 0.0):
				swing_walk += 1
	check(swing_stalks == expected_swing and swing_blocked > 0 and swing_overhang > 0,
		"an outdoor door swing clears every growing sheaf whose reach crosses its sweep (%d blocked, %d by overhang)" % [swing_blocked, swing_overhang])
	check(swing_walk > 0 and kept_walk > 0 and kept_capped,
		"the outdoor swing cuts wheat from open walks while other open-walk wheat keeps its knee height (%d cut, %d kept)" % [swing_walk, kept_walk])
	check_clutter_clear(src, dial, detail, swing_stalks)

func clutter_map(name: String) -> MapCatalogue:
	var map: MapCatalogue = made_up_catalogue({"1": {"cell": Vector3i(0, 10, 0), "name": name, "exits": {"north": "2"}},
		"2": {"cell": Vector3i(10, 10, 0), "name": "Far room"}})
	map.layout.grounds["1"] = {"h": true}
	return map

func check_clutter_clear(src: CoverPlan.Source, dial: Dictionary, detail: Dictionary, expected_stalks: Array) -> void:
	var found: Array = []
	var hidden: Array = []
	for side: int in range(Grid.SIDES.size()):
		found.append({"targets": ["2"] if Grid.SIDES[side] == "north" else [], "partner": ""})
		hidden.append({"targets": [], "partner": ""})
	var side_rows: Dictionary = {"sides": {"found": found, "hidden": hidden}}
	var door_row: Dictionary = {"key": "1:north|2:south", "kind": "door", "states": ["open", "closed"],
		"leaf": {"kind": "plank", "size": [2.0, 3.2]},
		"faces": {"a": {"room": "1", "dir": "north", "window": {"at": [0.0, 8.0]}},
			"b": {"room": "2", "dir": "south", "window": {"at": [0.0, -8.0]}}}}
	var east_row: Dictionary = {"key": "1:east|3:west", "kind": "door", "states": ["open", "closed"],
		"leaf": {"kind": "plank", "size": [2.0, 3.2]},
		"faces": {"a": {"room": "1", "dir": "east", "window": {"at": [8.0, 0.0]}},
			"b": {"room": "3", "dir": "west", "window": {"at": [-8.0, 0.0]}}}}
	var map: MapCatalogue = clutter_map("Field room")
	BakedFixture.room_rows(map, {"1": side_rows})
	var records := WayRecords.new()
	records.found = true
	records.rooms = {"1": {"north": {"room_name": "Field room"}}}
	records.side_rows = {"1:north|2:south": door_row, "1:east|3:west": east_row}
	map.set_meta(&"way_records", records)
	var window := MapWindow.new()
	window.catalogue = map
	var clutter: Node = CoverClutterScript.new()
	var no_view: Array = clutter.clear_of(window, Vector2i(0, 5), 2)
	var no_view_clear: PiecePlacer.Clear = no_view[0] if no_view.size() == 1 else null
	check(no_view_clear != null and not no_view_clear.area.swings.is_empty(),
		"CoverClutter.clear_of reserves a catalogue door swing before the room view loads")
	check(no_view_clear != null and no_view_clear.area.ways.size() == ActiveArea.every_side().size(),
		"CoverClutter.clear_of keeps the missing view's plain every_side open walks")
	var room_view: MapRoomView = MapRoomView.new()
	room_view.id = "1"
	room_view.built_facts.record(room_view, map, null, {})
	window.views["1"] = room_view
	var with_view: Array = clutter.clear_of(window, Vector2i(0, 5), 2)
	var with_view_clear: PiecePlacer.Clear = with_view[0] if with_view.size() == 1 else null
	check(with_view_clear != null and no_view_clear != null and with_view_clear.area.swings == no_view_clear.area.swings,
		"CoverClutter.clear_of keeps the same catalogue door swing once the view is built")
	check(no_view_clear != null and with_view_clear != null
		and no_view_clear.area.swings.size() == 1 and with_view_clear.area.swings.size() == 1
		and no_view_clear.area.clears_swing(Vector3(7.0, 0.0, 0.0), 0.0)
		and with_view_clear.area.clears_swing(Vector3(7.0, 0.0, 0.0), 0.0),
		"a valid door row on a non-target side adds no swing to CoverClutter.clear_of")
	check(no_view_clear != null and with_view_clear != null
		and not no_view_clear.area.clears_swing(Vector3(0.0, 0.0, -6.8), 0.65)
		and not with_view_clear.area.clears_swing(Vector3(0.0, 0.0, -6.8), 0.65)
		and no_view_clear.area.clears_swing(Vector3(0.0, 0.0, -5.0), 0.65),
		"the catalogue door swing clears the sheaf reach both before and after the view loads")
	var planned: Array = CoverPlan.plan_cell(src, Vector2i(0, 0), detail, dial, no_view).filter(
		func(r: Array) -> bool: return r[0] == "stalks")
	check(planned == expected_stalks,
		"planning through CoverClutter.clear_of before the view loads clears the same wheat sheaves")
	window.views.erase("1")
	room_view.free()
	clutter.free()
	window.free()
	var plain_map: MapCatalogue = clutter_map("Plain field room")
	BakedFixture.room_rows(plain_map, {"1": side_rows})
	var plain_window := MapWindow.new()
	plain_window.catalogue = plain_map
	var plain_clutter: Node = CoverClutterScript.new()
	var plain: Array = plain_clutter.clear_of(plain_window, Vector2i(0, 5), 2)
	var plain_clear: PiecePlacer.Clear = plain[0] if plain.size() == 1 else null
	check(plain_clear != null and plain_clear.area.swings.is_empty()
		and plain_clear.area.ways.size() == ActiveArea.every_side().size(),
		"with no baked way records CoverClutter.clear_of keeps the plain every_side open walk and no swing")
	plain_clutter.free()
	plain_window.free()
	var open_row: Dictionary = door_row.duplicate(true)
	open_row["states"] = ["open"]
	var open_map: MapCatalogue = clutter_map("Open doorway room")
	BakedFixture.room_rows(open_map, {"1": side_rows})
	var open_records := WayRecords.new()
	open_records.found = true
	open_records.rooms = {"1": {"north": {"room_name": "Open doorway room"}}}
	open_records.side_rows = {"1:north|2:south": open_row}
	open_map.set_meta(&"way_records", open_records)
	var open_window := MapWindow.new()
	open_window.catalogue = open_map
	var open_clutter: Node = CoverClutterScript.new()
	var open_clears: Array = open_clutter.clear_of(open_window, Vector2i(0, 5), 2)
	var open_clear: PiecePlacer.Clear = open_clears[0] if open_clears.size() == 1 else null
	check(open_clear != null and open_clear.area.swings.is_empty()
		and open_clear.area.ways.size() == ActiveArea.every_side().size(),
		"a non-shutting door way keeps CoverClutter.clear_of's plain open walk without a swing")
	open_clutter.free()
	open_window.free()
	var foreign := WayRecords.new()
	foreign.found = true
	foreign.rooms = {"1": {"north": {"room_name": "Other map room"}}}
	foreign.side_rows = {"1:north|2:south": door_row}
	var foreign_map: MapCatalogue = clutter_map("Foreign field room")
	BakedFixture.room_rows(foreign_map, {"1": side_rows})
	foreign_map.set_meta(&"way_records", foreign)
	var foreign_window := MapWindow.new()
	foreign_window.catalogue = foreign_map
	var foreign_clutter: Node = CoverClutterScript.new()
	var foreign_clears: Array = foreign_clutter.clear_of(foreign_window, Vector2i(0, 5), 2)
	var foreign_clear: PiecePlacer.Clear = foreign_clears[0] if foreign_clears.size() == 1 else null
	check(foreign_clear != null and foreign_clear.area.swings.is_empty()
		and foreign_clear.area.ways.size() == ActiveArea.every_side().size(),
		"a way record that is not ours leaves CoverClutter.clear_of's plain open walk without a swing")
	foreign_clutter.free()
	foreign_window.free()

func check_wheat_geometry() -> void:
	var spec: Dictionary = CoverPlan.CLUMPS["stalks"]
	check(bool(spec.get("wheat", false)) and not spec.has("ear") and not spec.has("blades"),
		"standing wheat uses its sheaf structure, not the legacy blades and ear")
	var previous_indices: int = 1 << 30
	var previous_verts: int = 1 << 30
	for v: int in range(CoverPlan.VARIANTS.size()):
		var arrays: Array = CoverSettle.clump_arrays(spec, Color.WHITE, v)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var counts: Dictionary = CoverSettle.wheat_counts(spec, v)
		var stems: int = int(counts["stems"])
		var ears: int = int(counts["ears"])
		var leaves: int = int(counts["leaves"])
		var bare: int = stems - ears
		check(indices.size() == ears * 21 + bare * 9 + leaves * 3 and verts.size() == ears * 11 + bare * 5 + leaves * 3,
			"wheat variant %d: stems, tapered ears and leaves make its geometry" % v)
		check(indices.size() < previous_indices and verts.size() < previous_verts, "wheat variant %d: reduced detail draws fewer elements" % v)
		previous_indices = indices.size()
		previous_verts = verts.size()
		var tagged: bool = uvs.size() == verts.size()
		for uv: Vector2 in uvs:
			tagged = tagged and uv.x > 0.5
		check(tagged, "wheat variant %d carries its double-sided sweep tag" % v)
		var up: bool = true
		for n: Vector3 in normals:
			up = up and n.y > 0.5
		var max_y: float = 0.0
		var max_r: float = 0.0
		for point: Vector3 in verts:
			max_y = maxf(max_y, point.y)
			max_r = maxf(max_r, Vector2(point.x, point.z).length())
		check(up, "wheat variant %d faces its light upward" % v)
		check(max_y <= 1.0 + 1e-4 and max_y > 0.85, "wheat variant %d stays within one local unit including its ears (%.3f)" % [v, max_y])
		check(max_r <= float(spec["reach"]) + 1e-4 and max_r > 0.4, "wheat variant %d keeps its mass inside a bounded footprint (%.2f)" % [v, max_r])
		if v == 0:
			check(indices.size() <= 500 and verts.size() <= 280, "wheat keeps a bounded geometry budget (%d vertices, %d indices)" % [verts.size(), indices.size()])
		var parents: PackedInt32Array = CoverSettle.wheat_leaf_parents(counts)
		var stem_bases: PackedInt32Array = PackedInt32Array()
		var root_reach: float = 0.0
		var root_sum: float = 0.0
		var root_centre := Vector2.ZERO
		var quadrants: Array[int] = [0, 0, 0, 0]
		var heights: Array[float] = []
		var lean_vectors: Array[Vector2] = []
		var stem_tips: Dictionary = {}
		var ear_tops: Dictionary = {}
		var ear_top_max: float = 0.0
		var lower_straw: float = 0.0
		var ear_pale: float = 0.0
		var ear_dark: float = 0.0
		var warm: bool = true
		var shapes: bool = true
		var lean_top: float = 0.0
		var cursor: int = 0
		for b: int in range(stems):
			var seeded: bool = b < ears
			var at_b: int = cursor
			stem_bases.append(at_b)
			cursor += 11 if seeded else 5
			var w_base: float = (verts[at_b] - verts[at_b + 1]).length()
			var w_mid: float = (verts[at_b + 2] - verts[at_b + 3]).length()
			var root_mid: Vector3 = (verts[at_b] + verts[at_b + 1]) * 0.5
			var stem_tip: Vector3 = verts[at_b + 4]
			shapes = shapes and w_base > 0.005 and w_base <= 0.025 and w_mid < w_base and w_mid > 0.001 \
				and absf(root_mid.y) < 1e-5 and stem_tip.y > root_mid.y + 0.3
			var root2 := Vector2(root_mid.x, root_mid.z)
			root_reach = maxf(root_reach, root2.length())
			root_sum += root2.length()
			root_centre += root2
			quadrants[(1 if root2.x >= 0.0 else 0) + (2 if root2.y >= 0.0 else 0)] += 1
			var lean := Vector2(stem_tip.x - root_mid.x, stem_tip.z - root_mid.z)
			lean_vectors.append(lean)
			lean_top = maxf(lean_top, lean.length() / maxf(stem_tip.y - root_mid.y, 1e-4))
			var c_root: Color = colours[at_b]
			var c_tip: Color = colours[at_b + 4]
			warm = warm and c_root.r > c_root.g and c_root.g > c_root.b and c_tip.r > c_tip.b
			lower_straw += c_root.r * 0.2126 + c_root.g * 0.7152 + c_root.b * 0.0722
			stem_tips[c_tip] = true
			if seeded:
				var ear_low: Vector3 = verts[at_b + 5]
				var ear_top: Vector3 = verts[at_b + 10]
				var lower_w: float = (verts[at_b + 6] - verts[at_b + 7]).length()
				var upper_w: float = (verts[at_b + 8] - verts[at_b + 9]).length()
				var ear_len: float = ear_low.distance_to(ear_top)
				shapes = shapes and (stem_tip - ear_low).length() < 1e-5 and stem_tip.y < ear_top.y \
					and lower_w <= 0.05 and upper_w < lower_w * 0.6 and upper_w > 0.001 and ear_len > lower_w * 3.5
				ear_top_max = maxf(ear_top_max, ear_top.y)
				var c_low: Color = colours[at_b + 5]
				var c_high: Color = colours[at_b + 10]
				warm = warm and c_low.r > c_low.b and c_high.r > c_high.g and c_high.g > c_high.b
				ear_dark += c_low.r * 0.2126 + c_low.g * 0.7152 + c_low.b * 0.0722
				ear_pale += c_high.r * 0.2126 + c_high.g * 0.7152 + c_high.b * 0.0722
				ear_tops[c_high] = true
				heights.append(ear_top.y)
			else:
				heights.append(stem_tip.y)
		check(shapes, "wheat variant %d: slender tapered stems carry slim attached ears" % v)
		var leaf_ok: bool = true
		for l: int in range(leaves):
			var at_l: int = cursor + l * 3
			var parent: int = parents[l]
			var parent_base: int = stem_bases[parent]
			var stem_root: Vector3 = (verts[parent_base] + verts[parent_base + 1]) * 0.5
			var stem_mid: Vector3 = (verts[parent_base + 2] + verts[parent_base + 3]) * 0.5
			var stem_end: Vector3 = verts[parent_base + 4]
			var node: Vector3 = (verts[at_l] + verts[at_l + 1]) * 0.5
			var tip_l: Vector3 = verts[at_l + 2]
			var leaf_w: float = (verts[at_l] - verts[at_l + 1]).length()
			var reach_l: float = Vector2(tip_l.x - node.x, tip_l.z - node.z).length()
			var area_l: float = ((verts[at_l + 1] - verts[at_l]).cross(tip_l - verts[at_l])).length() * 0.5
			var on_stem: bool = minf(segment_distance(node, stem_root, stem_mid), segment_distance(node, stem_mid, stem_end)) < 1e-4
			leaf_ok = leaf_ok and on_stem and node.y > 0.05 and node.y < 0.7 and tip_l.y > 0.0 \
				and leaf_w > 0.005 and leaf_w <= 0.03 and reach_l > 0.08 and area_l > 1e-4 \
				and colours[at_l].r > colours[at_l].b and colours[at_l + 2].r > colours[at_l + 2].g \
				and colours[at_l + 2].g > colours[at_l + 2].b
		check(leaf_ok and leaves > 0, "wheat variant %d: narrow angled leaves attach to their rendered parent stem segment" % v)
		var tallest: float = 0.0
		var lowest: float = INF
		for h: float in heights:
			tallest = maxf(tallest, h)
			lowest = minf(lowest, h)
		root_centre /= float(stems)
		var mean_root: float = root_sum / float(stems)
		var lean_sum := Vector2.ZERO
		for one_lean: Vector2 in lean_vectors:
			lean_sum += one_lean
		var mean_lean: Vector2 = lean_sum / float(maxi(lean_vectors.size(), 1))
		var shared_lean: bool = mean_lean.length() > 0.02 and lean_top < 0.35
		for one_lean: Vector2 in lean_vectors:
			shared_lean = shared_lean and one_lean.normalized().dot(mean_lean.normalized()) > 0.5
		check(shared_lean, "wheat variant %d sheaves share a gentle lean (%.3f)" % [v, mean_lean.length()])
		check(root_reach <= float(spec["spread"]) * 0.5 * 1.05 + 1e-4 and root_reach >= float(spec["spread"]) * 0.5 * 0.7
			and quadrants[0] > 0 and quadrants[1] > 0 and quadrants[2] > 0 and quadrants[3] > 0
			and root_centre.length() <= mean_root * 0.5,
			"wheat variant %d keeps its base footprint bounded and balanced (%.2f)" % [v, root_reach])
		check(tallest <= 1.0 + 1e-4 and tallest - lowest > 0.12 and lowest > 0.5 and ear_top_max <= 1.0 + 1e-4,
			"wheat variant %d varies its stalk heights within one unit (%.2f..%.2f)" % [v, lowest, tallest])
		check(warm and ear_top_max > 0.8 and lower_straw / float(stems) < ear_pale / float(ears) - 0.1
			and ear_pale / float(ears) > ear_dark / float(ears) and ear_tops.size() >= 3 and stem_tips.size() >= 3,
			"wheat variant %d grades from warm lower straw to a honey-to-flax palette" % v)
		check_wheat_lods(spec, arrays, v)

func check_wheat_lods(spec: Dictionary, arrays: Array, v: int) -> void:
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var counts: Dictionary = CoverSettle.wheat_counts(spec, v)
	var stems: int = int(counts["stems"])
	var ears: int = int(counts["ears"])
	var leaves: int = int(counts["leaves"])
	var parents: PackedInt32Array = CoverSettle.wheat_leaf_parents(counts)
	var stem_bases: PackedInt32Array = PackedInt32Array()
	var cursor: int = 0
	for b: int in range(stems):
		stem_bases.append(cursor)
		cursor += 11 if b < ears else 5
	var lods: Dictionary = CoverSettle.clump_lods(spec, arrays, v)
	check(not lods.is_empty(), "wheat variant %d carries native index LODs" % v)
	if lods.is_empty():
		return
	var keys: Array = lods.keys()
	keys.sort()
	check(keys.size() == 2 and float(keys[0]) > 0.0 and float(keys[1]) > float(keys[0]) * 1.5,
		"wheat variant %d: two increasing LOD thresholds (%s)" % [v, str(keys)])
	var full_tris: Dictionary = triangle_set(indices)
	var middle_lod: PackedInt32Array = lods[keys[0]]
	var coarse_lod: PackedInt32Array = lods[keys[1]]
	var middle_tris: Dictionary = triangle_set(middle_lod)
	var coarse_tris: Dictionary = triangle_set(coarse_lod)
	var nested: bool = true
	for tri: Variant in middle_tris:
		nested = nested and full_tris.has(tri)
	for tri: Variant in coarse_tris:
		nested = nested and middle_tris.has(tri)
	check(nested and coarse_tris.size() < middle_tris.size() and middle_tris.size() < full_tris.size()
		and coarse_lod.size() * 2 <= indices.size(),
		"wheat variant %d: LOD triangles are nested and shrink (%d < %d < %d)" % [v, coarse_tris.size(), middle_tris.size(), full_tris.size()])
	for k: int in range(keys.size()):
		var lod: PackedInt32Array = lods[keys[k]]
		var used: Dictionary = {}
		for index: int in lod:
			used[index] = true
		var blocks_ok: bool = true
		var kept_stems: int = 0
		for b: int in range(stems):
			var base: int = stem_bases[b]
			var block: int = 11 if b < ears else 5
			var any_used: bool = false
			var all_used: bool = true
			for vi: int in range(base, base + block):
				any_used = any_used or used.has(vi)
				all_used = all_used and used.has(vi)
			blocks_ok = blocks_ok and any_used == all_used
			if all_used:
				kept_stems += 1
		var kept_leaves: int = 0
		var orphans: int = 0
		for l: int in range(leaves):
			var base: int = cursor + l * 3
			var any_used: bool = false
			var all_used: bool = true
			for vi: int in range(base, base + 3):
				any_used = any_used or used.has(vi)
				all_used = all_used and used.has(vi)
			blocks_ok = blocks_ok and any_used == all_used
			if all_used:
				kept_leaves += 1
				var pbase: int = stem_bases[parents[l]]
				var pblock: int = 11 if parents[l] < ears else 5
				var parent_used: bool = true
				for vi: int in range(pbase, pbase + pblock):
					parent_used = parent_used and used.has(vi)
				if not parent_used:
					orphans += 1
		check(blocks_ok and kept_stems > 0 and kept_stems < stems and kept_leaves > 0 and orphans == 0,
			"wheat variant %d LOD %d keeps whole stems and only leaves whose parent survives (%d stems, %d leaves)" % [v, k, kept_stems, kept_leaves])
	var mesh: ArrayMesh = CoverSettle.clump_mesh(spec, Color.WHITE, null, v)
	check(mesh.surface_get_array_index_len(0) == indices.size() and mesh.surface_get_array_len(0) == verts.size()
		and mesh.get_aabb().end.y <= 1.0 + 1e-4 and GpuReadback.kept(mesh, 0),
		"wheat variant %d keeps its full mesh maps and budget beside its LODs" % v)

func segment_distance(from: Vector3, a: Vector3, b: Vector3) -> float:
	var span: Vector3 = b - a
	var len2: float = span.length_squared()
	if len2 <= 1e-12:
		return from.distance_to(a)
	var along: float = clampf((from - a).dot(span) / len2, 0.0, 1.0)
	return from.distance_to(a + span * along)

func check_lush_clump(piece: String) -> void:
	var spec: Dictionary = CoverPlan.CLUMPS[piece]
	var radius: float = float(spec["radius"])
	var seeds: int = int(spec.get("seed_heads", 0))
	var former: Dictionary = {"fine_grass": [28, 0.045], "fine_tall": [22, 0.04]}
	var former_blades: int = int((former[piece] as Array)[0])
	var former_width: float = float((former[piece] as Array)[1])
	var former_full: float = former_width * 2.0
	var base_width: float = 0.0
	var base_area: float = 0.0
	var base_tri: int = 0
	var root_min: float = INF
	var root_max: float = 0.0
	var previous_verts: int = 1 << 30
	var root_colours: Dictionary = {}
	var rooted: int = 0
	var darker_roots: int = 0
	var leaning: float = 0.0
	var lean_sum: float = 0.0
	var under_counted: int = 0
	for v: int in range(CoverPlan.VARIANTS.size()):
		var arrays: Array = CoverSettle.clump_arrays(spec, Color(1, 1, 1), v)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var raw_share: float = CoverPlan.VARIANTS[v]
		var share: float = 0.82 + 0.18 * raw_share
		var tall_count: int = maxi(roundi(int(spec["blades"]) * share), 2)
		var under_count: int = maxi(roundi(int(spec["undergrowth"]) * share), 1)
		var seeded: int = clampi(roundi(float(seeds) * raw_share + 0.49), 0, seeds) if seeds > 0 else 0
		seeded = mini(seeded, tall_count)
		var tri_count: int = roundi(float(indices.size()) / 3.0)
		check(indices.size() == tall_count * 9 + seeded * 6 + under_count * 3,
			"%s variant %d: curved blades, slim spikes and one-triangle tufts make its triangles" % [piece, v])
		check(verts.size() == tall_count * 5 + seeded * 4 + under_count * 3,
			"%s variant %d: every tall blade carries its curved cross-sections" % [piece, v])
		check(verts.size() < previous_verts, "%s variant %d: reduced detail uses fewer vertices (%d)" % [piece, v, verts.size()])
		previous_verts = verts.size()
		if v == 0:
			base_tri = tri_count
		else:
			check(tri_count < base_tri, "%s variant %d: reduced detail draws fewer triangles (%d)" % [piece, v, tri_count])
		var up_facing: bool = true
		for n: Vector3 in normals:
			up_facing = up_facing and n.y > 0.5
		check(up_facing, "%s variant %d: blades and spikes face upward for soft light" % [piece, v])
		var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var tagged: bool = uvs.size() == verts.size()
		for uv: Vector2 in uvs:
			tagged = tagged and uv.x > 0.5
		check(tagged, "%s variant %d: lush geometry carries its double-sided sweep tag" % [piece, v])
		var face_area: float = 0.0
		for i: int in range(0, indices.size(), 3):
			var ia: Vector3 = verts[indices[i]]
			var ib: Vector3 = verts[indices[i + 1]]
			var ic: Vector3 = verts[indices[i + 2]]
			face_area += (ib - ia).cross(ic - ia).length() * 0.5
		check(face_area >= float(former_blades) * former_width,
			"%s variant %d: blade face area keeps the former %.0f x %.3f cover (%.2f)" % [piece, v, former_blades, former_width, face_area])
		if v == 0:
			base_area = face_area
		else:
			check(face_area >= base_area * 0.9, "%s variant %d: reduced detail keeps its visual blade area (%.2f against %.2f)" % [piece, v, face_area, base_area])
		var mesh_height: float = 0.0
		for pos: Vector3 in verts:
			mesh_height = maxf(mesh_height, pos.y)
		var roots: Array[Vector2] = []
		var basal: Array[Vector2] = []
		var tall_roots: Array[Vector2] = []
		var widths: float = 0.0
		for b: int in range(tall_count):
			var at_b: int = b * 9 if b < seeded else seeded * 9 + (b - seeded) * 5
			var w_base: float = (verts[at_b] - verts[at_b + 1]).length()
			var w_mid: float = (verts[at_b + 2] - verts[at_b + 3]).length()
			check(w_base <= former_width * 1.1 and w_base > w_mid and w_mid > 0.0,
				"%s variant %d blade %d: a slender tapered blade no wider than the former half-width" % [piece, v, b])
			widths += w_base
			var root_mid: Vector3 = (verts[at_b] + verts[at_b + 1]) * 0.5
			var mid_mid: Vector3 = (verts[at_b + 2] + verts[at_b + 3]) * 0.5
			var stem_tip: Vector3 = verts[at_b + 4]
			check(absf(root_mid.y) < 1e-5, "%s variant %d blade %d: roots at ground level" % [piece, v, b])
			var root_colour: Color = colours[at_b]
			var tip_colour: Color = colours[at_b + 4]
			var root_luma: float = root_colour.r * 0.2126 + root_colour.g * 0.7152 + root_colour.b * 0.0722
			var tip_luma: float = tip_colour.r * 0.2126 + tip_colour.g * 0.7152 + tip_colour.b * 0.0722
			rooted += 1
			if root_luma < tip_luma:
				darker_roots += 1
			root_colours[root_colour] = true
			roots.append(Vector2(root_mid.x, root_mid.z))
			tall_roots.append(Vector2(root_mid.x, root_mid.z))
			check(stem_tip.y > root_mid.y + 0.05 and mid_mid.y > root_mid.y and mid_mid.y < stem_tip.y,
				"%s variant %d blade %d: mid-section sits between root and tip" % [piece, v, b])
			var mid_share: float = (mid_mid.y - root_mid.y) / (stem_tip.y - root_mid.y)
			check((mid_mid - root_mid.lerp(stem_tip, mid_share)).length() > 0.01,
				"%s variant %d blade %d: mid-section bends off the straight chord at the same height" % [piece, v, b])
			if b < seeded:
				var ear_low: Vector3 = verts[at_b + 5]
				var left: Vector3 = verts[at_b + 6]
				var right: Vector3 = verts[at_b + 7]
				var head_top: Vector3 = verts[at_b + 8]
				check((verts[at_b + 4] - ear_low).length() < 1e-5 and head_top.y > ear_low.y,
					"%s variant %d spike %d attaches to its stem" % [piece, v, b])
				check(ear_low.distance_to(head_top) > (left - right).length() * 3.5,
					"%s variant %d spike %d is much slimmer than its length" % [piece, v, b])
		var under_from: int = tall_count * 5 + seeded * 4
		for u: int in range(under_count):
			var at_u: int = under_from + u * 3
			var w_base: float = (verts[at_u] - verts[at_u + 1]).length()
			var root_u: Vector3 = (verts[at_u] + verts[at_u + 1]) * 0.5
			var tip_u: Vector3 = verts[at_u + 2]
			check(w_base > 0.001 and w_base <= former_width * 1.1,
				"%s variant %d undergrowth %d is a simple slender tapered tuft" % [piece, v, u])
			check(absf(root_u.y) < 1e-5 and tip_u.y > 0.0 and tip_u.y <= float(spec["under_high"]) + 1e-4,
				"%s variant %d undergrowth %d roots at ground and stays short" % [piece, v, u])
			var under_root: Color = colours[at_u]
			var under_tip: Color = colours[at_u + 2]
			var under_root_luma: float = under_root.r * 0.2126 + under_root.g * 0.7152 + under_root.b * 0.0722
			var under_tip_luma: float = under_tip.r * 0.2126 + under_tip.g * 0.7152 + under_tip.b * 0.0722
			rooted += 1
			if under_root_luma < under_tip_luma:
				darker_roots += 1
			root_colours[under_root] = true
			var lean: float = Vector2(tip_u.x - root_u.x, tip_u.z - root_u.z).length()
			leaning = maxf(leaning, lean)
			lean_sum += lean
			under_counted += 1
			roots.append(Vector2(root_u.x, root_u.z))
			basal.append(Vector2(root_u.x, root_u.z))
			widths += w_base
		var mean_width: float = widths / float(tall_count + under_count)
		check(mean_width <= former_full / 2.3, "%s variant %d: average blade width keeps a %.1f cut from the former width (%.4f)" % [piece, v, 2.3, mean_width])
		var root_reach: float = 0.0
		var root_sum: float = 0.0
		var root_centre := Vector2.ZERO
		var outer: int = 0
		var quadrants: Array[int] = [0, 0, 0, 0]
		for root: Vector2 in roots:
			var r: float = root.length()
			root_reach = maxf(root_reach, r)
			root_sum += r
			root_centre += root
			if r >= radius * 0.5 * mesh_height:
				outer += 1
				quadrants[(1 if root.x >= 0.0 else 0) + (2 if root.y >= 0.0 else 0)] += 1
		root_centre /= float(roots.size())
		var mean_root: float = root_sum / float(roots.size())
		check(root_reach >= radius * 0.88 * mesh_height and root_reach <= radius * 1.3 * mesh_height,
			"%s variant %d: roots reach the clump's %.2f height-unit radius (%.2f at height %.2f)" % [piece, v, radius, root_reach, mesh_height])
		check(mean_root >= radius * 0.5 * mesh_height, "%s variant %d: roots spread across the disc (mean %.2f)" % [piece, v, mean_root])
		check(float(outer) / float(roots.size()) >= 0.45, "%s variant %d: most roots sit in the outer half of the clump (%.2f)" % [piece, v, float(outer) / float(roots.size())])
		check(root_centre.length() <= mean_root * 0.3, "%s variant %d: roots balance around the clump centre (%.2f)" % [piece, v, root_centre.length()])
		check(quadrants[0] > 0 and quadrants[1] > 0 and quadrants[2] > 0 and quadrants[3] > 0,
			"%s variant %d: outer roots reach every quarter around the clump (%s)" % [piece, v, quadrants])
		var basal_reach: float = 0.0
		var basal_outer: int = 0
		for root: Vector2 in basal:
			var r: float = root.length()
			basal_reach = maxf(basal_reach, r)
			if r >= radius * 0.5 * mesh_height:
				basal_outer += 1
		check(basal_reach >= radius * 0.82 * mesh_height,
			"%s variant %d: the basal carpet reaches the ground's edge (%.2f of %.2f)" % [piece, v, basal_reach, radius * mesh_height])
		check(float(basal_outer) / float(basal.size()) >= 0.4,
			"%s variant %d: the basal carpet spreads outward evenly (%.2f)" % [piece, v, float(basal_outer) / float(basal.size())])
		var tall_reach: float = 0.0
		var tall_outer: int = 0
		var tall_quadrants: Array[int] = [0, 0, 0, 0]
		for root: Vector2 in tall_roots:
			var r: float = root.length()
			tall_reach = maxf(tall_reach, r)
			if r >= radius * 0.5 * mesh_height:
				tall_outer += 1
				tall_quadrants[(1 if root.x >= 0.0 else 0) + (2 if root.y >= 0.0 else 0)] += 1
		check(tall_reach >= radius * 0.75 * mesh_height, "%s variant %d: tall fans reach across the clump (%.2f)" % [piece, v, tall_reach])
		check(float(tall_outer) / float(tall_roots.size()) >= 0.45, "%s variant %d: tall fans spread outward evenly (%.2f)" % [piece, v, float(tall_outer) / float(tall_roots.size())])
		check(tall_quadrants[0] > 0 and tall_quadrants[1] > 0 and tall_quadrants[2] > 0 and tall_quadrants[3] > 0,
			"%s variant %d: tall fans point into every quarter (%s)" % [piece, v, tall_quadrants])
		var closest_basal: float = INF
		for i: int in range(basal.size()):
			for j: int in range(i + 1, basal.size()):
				closest_basal = minf(closest_basal, basal[i].distance_to(basal[j]))
		check(closest_basal > 0.02, "%s variant %d: basal roots stay spaced apart (%.3f)" % [piece, v, closest_basal])
		var closest_tall: float = INF
		for i: int in range(tall_roots.size()):
			for j: int in range(i + 1, tall_roots.size()):
				closest_tall = minf(closest_tall, tall_roots[i].distance_to(tall_roots[j]))
		check(closest_tall > 0.02, "%s variant %d: tall fan roots stay spaced apart (%.3f)" % [piece, v, closest_tall])
		var closest_roots: float = INF
		for i: int in range(roots.size()):
			for j: int in range(i + 1, roots.size()):
				closest_roots = minf(closest_roots, roots[i].distance_to(roots[j]))
		check(closest_roots > 0.004, "%s variant %d: basal and tall roots do not pile up (%.3f)" % [piece, v, closest_roots])
		root_min = minf(root_min, root_reach)
		root_max = maxf(root_max, root_reach)
		if v == 0:
			base_width = widths
		check(widths >= base_width * 0.72, "%s variant %d: reduced detail keeps its visible coverage" % [piece, v])
	check(root_min >= root_max * 0.9, "%s: reduced variants keep the clump's root footprint (%.2f..%.2f)" % [piece, root_min, root_max])
	check(root_colours.size() >= 6, "%s: root colours vary between blades (%d)" % [piece, root_colours.size()])
	check(darker_roots * 5 >= rooted * 4, "%s: blades and tufts darken toward their bases (%d of %d)" % [piece, darker_roots, rooted])
	check(leaning > 0.08 and lean_sum / float(maxi(under_counted, 1)) > 0.04,
		"%s: low blades lean out from the clump (%.3f, mean %.3f)" % [piece, leaning, lean_sum / float(maxi(under_counted, 1))])

func triangle_set(indices: PackedInt32Array) -> Dictionary:
	var out: Dictionary = {}
	for i: int in range(0, indices.size(), 3):
		out[Vector3i(indices[i], indices[i + 1], indices[i + 2])] = true
	return out

func check_lush_lods(piece: String) -> void:
	var spec: Dictionary = CoverPlan.CLUMPS[piece]
	var radius: float = float(spec["radius"])
	for v: int in range(CoverPlan.VARIANTS.size()):
		var arrays: Array = CoverSettle.clump_arrays(spec, Color(1, 1, 1), v)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var full: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var lods: Dictionary = CoverSettle.clump_lods(spec, arrays, v)
		check(not lods.is_empty(), "%s variant %d: lush clumps carry native index LODs" % [piece, v])
		if lods.is_empty():
			continue
		var keys: Array = lods.keys()
		keys.sort()
		check(keys.size() == 2 and float(keys[0]) > 0.0 and float(keys[1]) > float(keys[0]) * 1.5,
			"%s variant %d: two increasing LOD thresholds (%s)" % [piece, v, str(keys)])
		var counts: Dictionary = CoverSettle.lush_counts(spec, v)
		var tall_count: int = int(counts["tall"])
		var seeded: int = int(counts["seeded"])
		var under: int = int(counts["under"])
		var under_from: int = tall_count * 5 + seeded * 4
		var full_tris: Dictionary = triangle_set(full)
		var middle_tris: Dictionary = triangle_set(lods[keys[0]])
		var coarse_tris: Dictionary = triangle_set(lods[keys[1]])
		var middle_nested: bool = true
		for tri: Variant in middle_tris:
			middle_nested = middle_nested and full_tris.has(tri)
		var coarse_nested: bool = true
		for tri: Variant in coarse_tris:
			coarse_nested = coarse_nested and middle_tris.has(tri)
		check(middle_nested, "%s variant %d: the middle LOD draws only full triangles" % [piece, v])
		check(coarse_nested, "%s variant %d: the coarsest LOD draws only middle LOD triangles" % [piece, v])
		check(coarse_tris.size() < middle_tris.size() and middle_tris.size() < full_tris.size(),
			"%s variant %d: LOD triangles are strictly nested (%d < %d < %d)" % [piece, v, coarse_tris.size(), middle_tris.size(), full_tris.size()])
		var previous: int = full.size()
		for k: int in range(keys.size()):
			var lod: PackedInt32Array = lods[keys[k]]
			check(lod.size() < previous and lod.size() >= 3 and lod.size() % 3 == 0,
				"%s variant %d LOD %d: fewer triangles than the level before (%d of %d)" % [piece, v, k, lod.size() / 3, previous / 3])
			previous = lod.size()
			var used: Dictionary = {}
			var valid: bool = true
			for index: int in lod:
				valid = valid and index >= 0 and index < verts.size()
				used[index] = true
			check(valid, "%s variant %d LOD %d: every index reads the full mesh's vertices" % [piece, v, k])
			for b: int in range(seeded):
				var base: int = b * 9
				var stem: bool = true
				for vertex: int in range(base, base + 9):
					stem = stem and used.has(vertex)
				check(stem, "%s variant %d LOD %d preserves seed head %d with its stem" % [piece, v, k, b])
			var tall_kept: int = 0
			var tall_quarters: Array[int] = [0, 0, 0, 0]
			for b: int in range(seeded, tall_count):
				var base: int = seeded * 9 + (b - seeded) * 5
				if used.has(base):
					tall_kept += 1
					var root_mid: Vector3 = (verts[base] + verts[base + 1]) * 0.5
					tall_quarters[(1 if root_mid.x >= 0.0 else 0) + (2 if root_mid.z >= 0.0 else 0)] += 1
			check(tall_kept > 0 and tall_kept < tall_count - seeded,
				"%s variant %d LOD %d: a subset of curved blades stands (%d of %d)" % [piece, v, k, tall_kept, tall_count - seeded])
			check(tall_quarters[0] > 0 and tall_quarters[1] > 0 and tall_quarters[2] > 0 and tall_quarters[3] > 0,
				"%s variant %d LOD %d: kept blades spread around the clump (%s)" % [piece, v, k, tall_quarters])
			var under_kept: int = 0
			var under_quarters: Array[int] = [0, 0, 0, 0]
			var under_reach: float = 0.0
			for u: int in range(under):
				var base: int = under_from + u * 3
				if used.has(base):
					under_kept += 1
					var root_u: Vector3 = (verts[base] + verts[base + 1]) * 0.5
					under_quarters[(1 if root_u.x >= 0.0 else 0) + (2 if root_u.z >= 0.0 else 0)] += 1
					under_reach = maxf(under_reach, Vector2(root_u.x, root_u.z).length())
			check(under_kept > 0 and under_kept < under,
				"%s variant %d LOD %d: a subset of basal tufts stands (%d of %d)" % [piece, v, k, under_kept, under])
			check(under_quarters[0] > 0 and under_quarters[1] > 0 and under_quarters[2] > 0 and under_quarters[3] > 0,
				"%s variant %d LOD %d: kept bases spread around the clump (%s)" % [piece, v, k, under_quarters])
			check(under_reach >= radius * 0.5, "%s variant %d LOD %d: kept bases reach the clump's edge (%.2f)" % [piece, v, k, under_reach])
		check(previous * 2 <= full.size(), "%s variant %d: the finest LOD cuts index work at least in half (%d of %d)" % [piece, v, previous, full.size()])
		var mesh: ArrayMesh = CoverSettle.clump_mesh(spec, Color.WHITE, null, v)
		check(mesh.surface_get_array_index_len(0) == full.size() and mesh.surface_get_array_len(0) == verts.size(),
			"%s variant %d: the full near mesh keeps every vertex and index" % [piece, v])
		check(GpuReadback.kept(mesh, 0), "%s variant %d: the mesh keeps its arrays beside its LODs" % [piece, v])

func check_budget() -> void:
	check(CoverClutterScript.within(99, 100, 0.0, false, 0.7), "a near piece under the budget stands")
	check(not CoverClutterScript.within(100, 100, 0.0, false, 0.7), "a near piece at the budget is left out")
	check(not CoverClutterScript.within(70, 100, 0.3, false, 0.7), "a rank-fill piece is left out first")
	check(CoverClutterScript.within(5000, 100, 0.0, true, 0.7), "a counted piece is never left out by a budget")
	var b: Dictionary = CoverClutterScript.budgets(DistanceDial.numbers(), "near")
	check(int(b["grass"]) > 0 and int(b["clump"]) > 0 and float(b["fill_share"]) < 1.0, "the near tier's budgets come from the dial's file")

func foliage_entry(piece: String, light: bool) -> Dictionary:
	var entry: Dictionary = NatureKit.entry_of(piece, false).duplicate(true)
	entry["light"] = light
	return entry

func foliage_source(path: String, entry: Dictionary) -> Mesh:
	var source: Mesh = NatureMeshes.geometry_of(path)
	if source != null and bool(entry.get("centre", false)):
		source = NatureMeshes.centred(source)
	return source

func foliage_lod_table(mesh: Mesh) -> Dictionary:
	var whole: Array = mesh.get_meta(GpuReadback.WHOLE, [])
	if whole.is_empty() or not whole[0] is Dictionary:
		return {}
	return whole[0] as Dictionary

func foliage_indices_of(arrays: Array, count: int) -> PackedInt32Array:
	var order: Variant = arrays[Mesh.ARRAY_INDEX]
	if order is PackedInt32Array:
		return order as PackedInt32Array
	return PackedInt32Array(range(count))

func foliage_bounds(points: PackedVector3Array, indices: PackedInt32Array) -> AABB:
	var box: AABB = AABB()
	var started: bool = false
	for index: int in indices:
		if index < 0 or index >= points.size():
			continue
		if not started:
			box = AABB(points[index], Vector3.ZERO)
			started = true
		else:
			box = box.expand(points[index])
	return box

func foliage_attributes_ok(arrays: Array, count: int) -> bool:
	var vertices: Variant = arrays[Mesh.ARRAY_VERTEX]
	if not vertices is PackedVector3Array or (vertices as PackedVector3Array).size() != count:
		return false
	var points: PackedVector3Array = vertices as PackedVector3Array
	for point: Vector3 in points:
		if not point.is_finite():
			return false
	var normals_v: Variant = arrays[Mesh.ARRAY_NORMAL]
	var colours_v: Variant = arrays[Mesh.ARRAY_COLOR]
	if not normals_v is PackedVector3Array or not colours_v is PackedColorArray:
		return false
	var normals: PackedVector3Array = normals_v as PackedVector3Array
	var colours: PackedColorArray = colours_v as PackedColorArray
	if normals.size() != count or colours.size() != count:
		return false
	for i: int in range(count):
		var normal: Vector3 = normals[i]
		if not normal.is_finite() or absf(normal.length() - 1.0) > 0.02:
			return false
		var colour: Color = colours[i]
		if not (is_finite(colour.r) and is_finite(colour.g) and is_finite(colour.b) and is_finite(colour.a)):
			return false
		if colour.r < -0.001 or colour.r > 1.001 or colour.g < -0.001 or colour.g > 1.001 \
				or colour.b < -0.001 or colour.b > 1.001 or colour.a < -0.001 or colour.a > 1.001:
			return false
	var tangents_v: Variant = arrays[Mesh.ARRAY_TANGENT]
	if tangents_v != null:
		if not tangents_v is PackedFloat32Array or (tangents_v as PackedFloat32Array).size() != count * 4:
			return false
	var uv_v: Variant = arrays[Mesh.ARRAY_TEX_UV]
	if uv_v != null:
		if not uv_v is PackedVector2Array or (uv_v as PackedVector2Array).size() != count:
			return false
	var uv2_v: Variant = arrays[Mesh.ARRAY_TEX_UV2]
	if uv2_v != null:
		if not uv2_v is PackedVector2Array or (uv2_v as PackedVector2Array).size() != count:
			return false
	return true

func foliage_triangles_ok(arrays: Array, indices: PackedInt32Array) -> bool:
	var vertices: Variant = arrays[Mesh.ARRAY_VERTEX]
	if not vertices is PackedVector3Array:
		return false
	var points: PackedVector3Array = vertices as PackedVector3Array
	if indices.is_empty() or indices.size() % 3 != 0:
		return false
	for index: int in indices:
		if index < 0 or index >= points.size():
			return false
	for t: int in range(0, indices.size(), 3):
		var a: Vector3 = points[indices[t]]
		var b: Vector3 = points[indices[t + 1]]
		var c: Vector3 = points[indices[t + 2]]
		if not (a.is_finite() and b.is_finite() and c.is_finite()):
			return false
		if (b - a).cross(c - a).length_squared() <= 1e-20:
			return false
	return true

func foliage_extent_ok(box: AABB, source_box: AABB) -> bool:
	if box.size.length_squared() <= 0.0 or source_box.size.length_squared() <= 0.0:
		return false
	var slack: float = maxf(maxf(source_box.size.x, maxf(source_box.size.y, source_box.size.z)) * 0.01, 0.001)
	if box.position.x < source_box.position.x - slack or box.position.y < source_box.position.y - slack \
			or box.position.z < source_box.position.z - slack or box.end.x > source_box.end.x + slack \
			or box.end.y > source_box.end.y + slack or box.end.z > source_box.end.z + slack:
		return false
	if absf(box.position.y - source_box.position.y) > maxf(source_box.size.y * 0.02, slack):
		return false
	return box.size.x >= source_box.size.x * 0.75 and box.size.y >= source_box.size.y * 0.75 \
		and box.size.z >= source_box.size.z * 0.75

func bush_shader_ok(shaded: ShaderMaterial, dry: bool) -> bool:
	if shaded == null or shaded.shader != Palette.BUSH_CARDS_SHADER or shaded.get_shader_parameter("dry_leaves") != dry:
		return false
	var atlas := shaded.get_shader_parameter("source_texture") as Texture2D
	var threshold: Variant = shaded.get_shader_parameter("alpha_cut")
	if not threshold is float:
		return false
	var cut: float = threshold
	return atlas != null and atlas.resource_path == FIELD.LEAF_ATLAS and is_equal_approx(cut, 0.42)

func bush_uv_ok(arrays: Array, dense: bool) -> bool:
	if not arrays[Mesh.ARRAY_TEX_UV] is PackedVector2Array:
		return false
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var positions: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	if uv.size() != positions.size():
		return false
	var uv2 := PackedVector2Array()
	if dense:
		if not arrays[Mesh.ARRAY_TEX_UV2] is PackedVector2Array:
			return false
		uv2 = arrays[Mesh.ARRAY_TEX_UV2]
		if uv2.size() != uv.size():
			return false
	var leaves := 0
	var solids := 0
	for i: int in uv.size():
		var at := uv[i]
		if not at.is_finite():
			return false
		if at.x >= 0.0:
			if at.x >= 1.0 or at.y < 0.0 or at.y >= 1.0:
				return false
			leaves += 1
		elif dense:
			if at.x != -2.0 or not uv2[i].is_finite() or at.y < -0.001 or at.y > 1.001:
				return false
			solids += 1
		elif at == Vector2(-1.0, -1.0):
			solids += 1
		else:
			return false
	return leaves > 0 and solids > 0

func foliage_material_ok(mesh: Mesh, entry: Dictionary) -> bool:
	if mesh == null or mesh.get_surface_count() != 1:
		return false
	var material: StandardMaterial3D = mesh.surface_get_material(0) as StandardMaterial3D
	if material == null or not material.vertex_color_use_as_albedo or not material.vertex_color_is_srgb:
		return false
	if material.roughness < 0.9 or material.metallic > 0.001 or material.specular_mode != BaseMaterial3D.SPECULAR_DISABLED:
		return false
	var file := TypedRead.text(entry, "path").get_file()
	var cards := FIELD.uses_sprays(file) and ResourceLoader.exists(FIELD.LEAF_ATLAS)
	if cards:
		if material.cull_mode != BaseMaterial3D.CULL_DISABLED or material.albedo_texture == null or material.albedo_texture.resource_path != FIELD.LEAF_ATLAS:
			return false
		if material.transparency != BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR or not is_equal_approx(material.alpha_scissor_threshold, 0.42):
			return false
		if not material.has_meta(Palette.CANOPY_CUTOUT) or not material.has_meta(Palette.BUSH_CARDS) or material.get_meta(Palette.BUSH_CARDS) != entry.has("albedo"):
			return false
		if not bush_uv_ok(GpuReadback.arrays(mesh, 0), file in FIELD.DENSE_THICKET_FILES):
			return false
	elif material.cull_mode != BaseMaterial3D.CULL_BACK or material.albedo_texture != null or material.has_meta(Palette.BUSH_CARDS):
		return false
	if entry.has("albedo"):
		var dry: Color = Color(str(entry.get("albedo", "ffffff")))
		var gain: float = float(entry.get("gain", 1.0))
		if not material.albedo_color.is_equal_approx(Color(dry.r * gain, dry.g * gain, dry.b * gain, 1.0)):
			return false
	elif material.albedo_color.s < FOLIAGE_TONE_SPREAD:
		return false
	var shaded: ShaderMaterial = Palette.shade(material, Palette.COUNTRY)
	if cards:
		return bush_shader_ok(shaded, entry.has("albedo"))
	return shaded != null and shaded.shader == Palette.SHADER

func foliage_tones_neutral(arrays: Array) -> bool:
	for colour: Color in arrays[Mesh.ARRAY_COLOR] as PackedColorArray:
		if colour.s > FOLIAGE_WOOD_SPREAD:
			return false
	return true

func foliage_wood_brown(mesh: Mesh, shaded: ShaderMaterial, woody: bool) -> bool:
	if shaded == null:
		return false
	var tint: Color = shaded.get_shader_parameter("tint")
	var wood: int = 0
	var arrays := GpuReadback.arrays(mesh, 0)
	var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var cards := shaded.shader == Palette.BUSH_CARDS_SHADER
	if cards and not bush_uv_ok(arrays, not woody):
		return false
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV] if cards else PackedVector2Array()
	for i: int in colours.size():
		var colour := colours[i]
		if cards and uv[i].x != -1.0:
			if colour.s > FOLIAGE_HUED:
				return false
			continue
		var drawn: Color = tint * colour
		if drawn.r > drawn.g and drawn.g > drawn.b:
			wood += 1
		elif colour.s > FOLIAGE_HUED:
			return false
	return wood > 0 or not woody

func foliage_room_wood_brown(mesh: Mesh, woody: bool) -> bool:
	var colours: Array = Palette.for_room({})
	return foliage_wood_brown(mesh, Palette.shade(mesh.surface_get_material(0) as StandardMaterial3D, colours[0], float(colours[1])), woody)

func check_side_foliage() -> void:
	if ResourceLoader.exists(FIELD.LEAF_ATLAS):
		var tone := RoomTone.new()
		for piece: String in ["bush", "bush_c", "bush_small", "bush_dry", "bush_dry_b", "bush_thorn"]:
			var dry := NatureKit.entry_of(piece).has("albedo")
			var look := DressingLook.of(tone, piece, false, Color.WHITE)
			var shown: Mesh = look[DressingLook.SHOWN]
			var effective: Material = look[DressingLook.MATERIAL]
			if effective == null:
				effective = shown.surface_get_material(0)
			check(bush_shader_ok(effective as ShaderMaterial, dry), "%s room dressing keeps the cutout on its effective material" % piece)
			var cover := CoverClutterScript.toned(piece, NatureMeshes.mesh(piece))
			check(bush_shader_ok(cover.surface_get_material(0) as ShaderMaterial, dry), "%s ground cover keeps the cutout" % piece)
	for family: String in SideDraw.LEAFY:
		if not SideDraw.modelled(family):
			continue
		var models: Array = SideDraw.models_of(family)
		for i: int in range(models.size()):
			for ending: String in ["", SideDraw.CLOSING]:
				var key: String = family + SideDraw.VARIANT + str(i) + ending
				var side: Mesh = SideDraw.piece_mesh(key)
				var file := NatureKit.path_of(str(models[i])).get_file()
				if ResourceLoader.exists(FIELD.LEAF_ATLAS) and file in FIELD.THICKET_FILES:
					var cards_ok := side != null and side.get_surface_count() == 1 and bush_shader_ok(side.surface_get_material(0) as ShaderMaterial, false)
					check(cards_ok, "%s keeps its leaf cutout on the side" % key)
				check(side != null and side.get_surface_count() == 1 \
					and foliage_wood_brown(side, side.surface_get_material(0) as ShaderMaterial, not str(models[i]) in FOLIAGE_WOODLESS),
					"%s is drawn with brown twigs along a side" % key)

func foliage_check(mesh: Mesh, label: String, entry: Dictionary, source_box: AABB, reduced: bool, budgets: Array) -> void:
	var surface_ok: bool = mesh != null and mesh.get_surface_count() == 1
	check(surface_ok, "%s stays one replacement surface" % label)
	if not surface_ok:
		return
	check(GpuReadback.kept(mesh, 0), "%s keeps its cached arrays" % label)
	check(foliage_material_ok(mesh, entry), "%s keeps its matte vertex-coloured material" % label)
	var arrays: Array = GpuReadback.arrays(mesh, 0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
	check(foliage_attributes_ok(arrays, points.size()), "%s keeps finite aligned vertex attributes" % label)
	check(foliage_tones_neutral(arrays), "%s keeps its leaf hue on the material, its vertex colours at most half saturated (brown twigs, light and dark)" % label)
	var woody: bool = not label.trim_suffix(" light") in FOLIAGE_WOODLESS
	check(foliage_room_wood_brown(mesh, woody), "%s is drawn with brown twigs and stalks in a room" % label)
	check(arrays[Mesh.ARRAY_INDEX] is PackedInt32Array, "%s keeps its own index buffer" % label)
	var indices: PackedInt32Array = foliage_indices_of(arrays, points.size())
	check(foliage_triangles_ok(arrays, indices), "%s has valid nondegenerate base triangles" % label)
	check(foliage_extent_ok(foliage_bounds(points, indices), source_box), "%s base stays rooted within source extent" % label)
	var base_tris: int = indices.size() / 3
	var base_budget: int = int(budgets[1] if reduced else budgets[0])
	check(base_tris > 0 and base_tris <= base_budget, "%s base fits its %s budget (%d of %d)" % [label, "mid" if reduced else "near", base_tris, base_budget])
	var lods: Dictionary = foliage_lod_table(mesh)
	var keys: Array = lods.keys()
	keys.sort()
	var expected_count: int = 1 if reduced else 2
	check(keys.size() == expected_count, "%s keeps its %d LOD levels" % [label, expected_count])
	var expected_keys: Array[float] = NatureMeshes.lod_keys(source_box.size.y, expected_count,
		NatureMeshes.BUSH_PIXELS_FROM_MIDDLE if reduced else NatureMeshes.BUSH_PIXELS)
	var keys_ok: bool = keys.size() == expected_count
	var costs: Array[int] = [indices.size()]
	for i: int in range(keys.size()):
		var key: float = float(keys[i])
		keys_ok = keys_ok and i < expected_keys.size() and absf(key - expected_keys[i]) <= maxf(expected_keys[i] * 0.01, 0.000001)
		var level: PackedInt32Array = lods[keys[i]] as PackedInt32Array
		check(foliage_triangles_ok(arrays, level), "%s LOD %d keeps valid nondegenerate indices" % [label, i])
		check(foliage_extent_ok(foliage_bounds(points, level), source_box), "%s LOD %d stays rooted within source extent" % [label, i])
		costs.append(level.size())
		var level_budget: int = int(budgets[2]) if reduced else int(budgets[mini(i + 1, 2)])
		var level_tris: int = level.size() / 3
		check(level_tris > 0 and level_tris <= level_budget, "%s LOD %d fits its budget (%d of %d)" % [label, i, level_tris, level_budget])
	check(keys_ok, "%s keeps its source-height LOD thresholds" % label)
	var decreasing: bool = costs[0] > 0
	for i: int in range(1, costs.size()):
		decreasing = decreasing and costs[i] > 0 and costs[i] < costs[i - 1]
	check(decreasing, "%s cuts triangle cost from near through its LODs (%s)" % [label, costs])
	var far_meta: Variant = TypedRead.meta(mesh, NatureMeshes.FAR)
	var far_ok: bool = far_meta is Mesh and (far_meta as Mesh).get_surface_count() == 1 and GpuReadback.kept(far_meta as Mesh, 0)
	check(far_ok, "%s keeps its cached far copy" % label)
	if not far_ok:
		return
	var far_mesh: Mesh = far_meta as Mesh
	check(foliage_material_ok(far_mesh, entry), "%s far copy keeps its matte material" % label)
	var far_arrays: Array = GpuReadback.arrays(far_mesh, 0)
	var far_points: PackedVector3Array = far_arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
	check(foliage_attributes_ok(far_arrays, far_points.size()), "%s far copy keeps finite aligned vertex attributes" % label)
	check(foliage_tones_neutral(far_arrays), "%s far copy keeps its leaf hue on the material, its vertex colours at most half saturated (brown twigs, light and dark)" % label)
	check(foliage_room_wood_brown(far_mesh, woody), "%s far copy is drawn with brown twigs and stalks in a room" % label)
	check(far_arrays[Mesh.ARRAY_INDEX] is PackedInt32Array, "%s far copy keeps its own index buffer" % label)
	var far_indices: PackedInt32Array = foliage_indices_of(far_arrays, far_points.size())
	check(foliage_triangles_ok(far_arrays, far_indices), "%s far copy has valid nondegenerate triangles" % label)
	check(foliage_extent_ok(foliage_bounds(far_points, far_indices), source_box), "%s far copy stays rooted within source extent" % label)
	var far_tris: int = far_indices.size() / 3
	var far_budget: int = int(budgets[2])
	check(far_tris > 0 and far_tris <= far_budget, "%s far copy fits its far budget (%d of %d)" % [label, far_tris, far_budget])
	if keys.size() == expected_count:
		var far_level: PackedInt32Array = lods[keys[keys.size() - 1]] as PackedInt32Array
		check(far_indices.size() == far_level.size(), "%s far copy carries only far-level detail" % label)
		var matches: bool = far_indices.size() == far_level.size()
		if matches:
			for t: int in range(far_level.size()):
				if not points[far_level[t]].is_equal_approx(far_points[far_indices[t]]):
					matches = false
					break
		check(matches, "%s far copy shares its far LOD geometry" % label)

func foliage_same(a: Mesh, b: Mesh) -> bool:
	if a == null or b == null or a.get_surface_count() != 1 or b.get_surface_count() != 1:
		return false
	var left: Array = GpuReadback.arrays(a, 0)
	var right: Array = GpuReadback.arrays(b, 0)
	if left[Mesh.ARRAY_VERTEX] != right[Mesh.ARRAY_VERTEX] or left[Mesh.ARRAY_NORMAL] != right[Mesh.ARRAY_NORMAL] \
			or left[Mesh.ARRAY_COLOR] != right[Mesh.ARRAY_COLOR] or left[Mesh.ARRAY_INDEX] != right[Mesh.ARRAY_INDEX]:
		return false
	var a_lods: Dictionary = foliage_lod_table(a)
	var b_lods: Dictionary = foliage_lod_table(b)
	if a_lods.size() != b_lods.size():
		return false
	var keys: Array = a_lods.keys()
	keys.sort()
	var b_keys: Array = b_lods.keys()
	b_keys.sort()
	for i: int in range(keys.size()):
		if keys[i] != b_keys[i] or a_lods[keys[i]] != b_lods[keys[i]]:
			return false
	var a_far: Variant = TypedRead.meta(a, NatureMeshes.FAR)
	var b_far: Variant = TypedRead.meta(b, NatureMeshes.FAR)
	if not (a_far is Mesh and b_far is Mesh):
		return false
	var a_far_arrays: Array = GpuReadback.arrays(a_far as Mesh, 0)
	var b_far_arrays: Array = GpuReadback.arrays(b_far as Mesh, 0)
	return a_far_arrays[Mesh.ARRAY_VERTEX] == b_far_arrays[Mesh.ARRAY_VERTEX] \
		and a_far_arrays[Mesh.ARRAY_NORMAL] == b_far_arrays[Mesh.ARRAY_NORMAL] \
		and a_far_arrays[Mesh.ARRAY_COLOR] == b_far_arrays[Mesh.ARRAY_COLOR] \
		and a_far_arrays[Mesh.ARRAY_INDEX] == b_far_arrays[Mesh.ARRAY_INDEX]

func foliage_check_clump(name: String, clump: Mesh, parts: Array, leaves: Dictionary) -> void:
	var label: String = "combined hedge %s" % name
	var surface_ok: bool = clump != null and clump.get_surface_count() == 1
	check(surface_ok, "%s stays one surface" % label)
	if not surface_ok:
		return
	check(GpuReadback.kept(clump, 0), "%s keeps its cached arrays" % label)
	var arrays: Array = GpuReadback.arrays(clump, 0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
	check(foliage_attributes_ok(arrays, points.size()), "%s keeps finite aligned vertex attributes" % label)
	var first_part := parts[0] as Array
	check(foliage_material_ok(clump, foliage_entry(str(first_part[0]), false)), "%s keeps its leaves' matte material and UVs" % label)
	var expected_uv := PackedVector2Array()
	var coarse_uv := PackedVector2Array()
	check(arrays[Mesh.ARRAY_INDEX] is PackedInt32Array, "%s keeps its near index buffer" % label)
	var indices: PackedInt32Array = foliage_indices_of(arrays, points.size())
	check(foliage_triangles_ok(arrays, indices), "%s has valid nondegenerate near triangles" % label)
	var near_box: AABB = foliage_bounds(points, indices)
	var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR] as PackedColorArray
	var near_offset: int = 0
	var near_expected: int = 0
	var far_expected: int = 0
	var far_vertices: int = 0
	var far_colours: PackedColorArray = PackedColorArray()
	var colours_ok: bool = true
	var parts_ok: bool = true
	for part: Array in parts:
		var piece: String = str(part[0])
		var leaf: Mesh = leaves.get(piece) as Mesh
		if leaf == null or leaf.get_surface_count() != 1:
			parts_ok = false
			continue
		var leaf_arrays: Array = GpuReadback.arrays(leaf, 0)
		if leaf_arrays[Mesh.ARRAY_TEX_UV] is PackedVector2Array:
			expected_uv.append_array(leaf_arrays[Mesh.ARRAY_TEX_UV] as PackedVector2Array)
		var leaf_points: PackedVector3Array = leaf_arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
		var leaf_colours: PackedColorArray = leaf_arrays[Mesh.ARRAY_COLOR] as PackedColorArray
		var leaf_indices: PackedInt32Array = foliage_indices_of(leaf_arrays, leaf_points.size())
		near_expected += leaf_indices.size()
		var light: float = float(part[4])
		for i: int in range(leaf_points.size()):
			if near_offset + i >= colours.size() or i >= leaf_colours.size():
				colours_ok = false
				break
			var source_colour: Color = leaf_colours[i]
			var expected: Color = Color(light * source_colour.r, light * source_colour.g, light * source_colour.b, source_colour.a)
			if not colours[near_offset + i].is_equal_approx(expected):
				colours_ok = false
				break
		near_offset += leaf_points.size()
		var far_meta: Variant = TypedRead.meta(leaf, NatureMeshes.FAR)
		if not far_meta is Mesh:
			parts_ok = false
			continue
		var far_mesh: Mesh = far_meta as Mesh
		var far_arrays: Array = GpuReadback.arrays(far_mesh, 0)
		if far_arrays[Mesh.ARRAY_TEX_UV] is PackedVector2Array:
			coarse_uv.append_array(far_arrays[Mesh.ARRAY_TEX_UV] as PackedVector2Array)
		var far_points: PackedVector3Array = far_arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
		var far_indices: PackedInt32Array = foliage_indices_of(far_arrays, far_points.size())
		far_expected += far_indices.size()
		far_vertices += far_points.size()
		var far_source_colours: PackedColorArray = far_arrays[Mesh.ARRAY_COLOR] as PackedColorArray
		if far_source_colours.size() != far_points.size():
			parts_ok = false
		for j: int in range(mini(far_points.size(), far_source_colours.size())):
			var far_source: Color = far_source_colours[j]
			far_colours.append(Color(light * far_source.r, light * far_source.g, light * far_source.b, far_source.a))
	if ResourceLoader.exists(FIELD.LEAF_ATLAS):
		expected_uv.append_array(coarse_uv)
		check(arrays[Mesh.ARRAY_TEX_UV] == expected_uv, "%s preserves the exact twig and leaf UVs in both levels" % label)
	check(parts_ok and near_offset > 0, "%s combines all its field leaf parts" % label)
	check(indices.size() == near_expected, "%s keeps every near leaf triangle" % label)
	check(colours_ok, "%s keeps its leaves' vertex colour variation" % label)
	check(points.size() == near_offset + far_vertices and far_colours.size() == far_vertices, "%s keeps its near and far leaf vertices" % label)
	var far_colours_ok: bool = colours.size() == points.size() and near_offset + far_colours.size() <= colours.size()
	if far_colours_ok:
		for k: int in range(far_colours.size()):
			if not colours[near_offset + k].is_equal_approx(far_colours[k]):
				far_colours_ok = false
				break
	check(far_colours_ok, "%s keeps its far leaves' vertex colours" % label)
	var lods: Dictionary = foliage_lod_table(clump)
	var keys: Array = lods.keys()
	keys.sort()
	check(keys.size() == 1, "%s keeps its combined far LOD" % label)
	if keys.size() != 1:
		return
	var key: float = float(keys[0])
	var expected_key: float = NatureMeshes.lod_keys(near_box.size.y, 1, NatureMeshes.BUSH_PIXELS_FROM_MIDDLE)[0]
	check(absf(key - expected_key) <= maxf(expected_key * 0.01, 0.000001), "%s keys its far LOD from its height" % label)
	var coarse: PackedInt32Array = lods[keys[0]] as PackedInt32Array
	check(foliage_triangles_ok(arrays, coarse), "%s far LOD has valid nondegenerate indices" % label)
	check(coarse.size() == far_expected and coarse.size() > 0 and coarse.size() < indices.size(), "%s far LOD combines every far leaf part and cuts cost" % label)
	var coarse_box: AABB = foliage_bounds(points, coarse)
	var slack: float = maxf(maxf(near_box.size.x, maxf(near_box.size.y, near_box.size.z)) * 0.02, 0.001)
	var inside: bool = coarse_box.size.length_squared() > 0.0 \
		and coarse_box.position.x >= near_box.position.x - slack and coarse_box.position.y >= near_box.position.y - slack \
		and coarse_box.position.z >= near_box.position.z - slack and coarse_box.end.x <= near_box.end.x + slack \
		and coarse_box.end.y <= near_box.end.y + slack and coarse_box.end.z <= near_box.end.z + slack
	check(inside, "%s far LOD stays within the combined near extent" % label)

func foliage_centre_coverage(points: PackedVector3Array, indices: PackedInt32Array, box: AABB, across_x: bool,
		atlas: Image, uv: PackedVector2Array, cut: float) -> float:
	if points.is_empty() or indices.is_empty() or box.size.x <= 1e-6 or box.size.y <= 1e-6 or box.size.z <= 1e-6:
		return 0.0
	var columns: int = 24
	var rows: int = 12
	var filled: PackedByteArray = PackedByteArray()
	filled.resize(columns * rows)
	filled.fill(0)
	var low_side: float = box.position.x if across_x else box.position.z
	var span_side: float = box.size.x if across_x else box.size.z
	var low_y: float = box.position.y
	var span_y: float = box.size.y
	for t: int in range(0, indices.size() - 2, 3):
		var ia: int = indices[t]
		var ib: int = indices[t + 1]
		var ic: int = indices[t + 2]
		if ia < 0 or ib < 0 or ic < 0 or ia >= points.size() or ib >= points.size() or ic >= points.size():
			continue
		var a: Vector3 = points[ia]
		var b: Vector3 = points[ib]
		var c: Vector3 = points[ic]
		var ax: float = ((a.x if across_x else a.z) - low_side) / span_side * float(columns)
		var ay: float = (a.y - low_y) / span_y * float(rows)
		var bx: float = ((b.x if across_x else b.z) - low_side) / span_side * float(columns)
		var by: float = (b.y - low_y) / span_y * float(rows)
		var cx: float = ((c.x if across_x else c.z) - low_side) / span_side * float(columns)
		var cy: float = (c.y - low_y) / span_y * float(rows)
		var denom: float = (by - cy) * (ax - cx) + (cx - bx) * (ay - cy)
		if absf(denom) < 1e-12:
			continue
		var min_x: int = maxi(0, int(floor(minf(ax, minf(bx, cx)))))
		var max_x: int = mini(columns - 1, int(ceil(maxf(ax, maxf(bx, cx)))))
		var min_y: int = maxi(0, int(floor(minf(ay, minf(by, cy)))))
		var max_y: int = mini(rows - 1, int(ceil(maxf(ay, maxf(by, cy)))))
		for j: int in range(min_y, max_y + 1):
			var py: float = float(j) + 0.5
			for i: int in range(min_x, max_x + 1):
				var cell: int = j * columns + i
				if filled[cell] != 0:
					continue
				var px: float = float(i) + 0.5
				var u: float = ((by - cy) * (px - cx) + (cx - bx) * (py - cy)) / denom
				var v: float = ((cy - ay) * (px - cx) + (ax - cx) * (py - cy)) / denom
				if u >= -0.000001 and v >= -0.000001 and u + v <= 1.000001:
					if atlas != null and uv[ia].x >= 0.0:
						var at := uv[ia] * u + uv[ib] * v + uv[ic] * (1.0 - u - v)
						var texel := Vector2i(at * Vector2(atlas.get_size()))
						if atlas.get_pixelv(texel).a < cut:
							continue
					filled[cell] = 1
	var count: int = 0
	var covered: int = 0
	for j: int in range(rows):
		var ny: float = (float(j) + 0.5) / float(rows)
		if ny < 0.10 or ny > 0.76:
			continue
		for i: int in range(columns):
			var nx: float = (float(i) + 0.5) / float(columns)
			if nx < 0.25 or nx > 0.75:
				continue
			count += 1
			if filled[j * columns + i] != 0:
				covered += 1
	return float(covered) / float(maxi(count, 1))

func foliage_opacity_range(mesh: Mesh, box: AABB, atlas: Image) -> Dictionary[String, float]:
	if mesh == null or mesh.get_surface_count() != 1:
		return {"low": 0.0, "mean": 0.0}
	var arrays: Array = GpuReadback.arrays(mesh, 0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
	var uv := PackedVector2Array()
	var cut := 0.0
	if atlas != null:
		var material := mesh.surface_get_material(0) as StandardMaterial3D
		if material == null or not arrays[Mesh.ARRAY_TEX_UV] is PackedVector2Array:
			return {"low": 0.0, "mean": 0.0}
		uv = arrays[Mesh.ARRAY_TEX_UV]
		if uv.size() != points.size():
			return {"low": 0.0, "mean": 0.0}
		cut = material.alpha_scissor_threshold
	var levels: Array[PackedInt32Array] = []
	levels.append(foliage_indices_of(arrays, points.size()))
	var lods: Dictionary = foliage_lod_table(mesh)
	var keys: Array = lods.keys()
	keys.sort()
	for i: int in range(keys.size()):
		levels.append(lods[keys[i]] as PackedInt32Array)
	var low: float = 1.0
	var total: float = 0.0
	var samples: int = 0
	for level: PackedInt32Array in levels:
		for view: int in range(2):
			var coverage: float = foliage_centre_coverage(points, level, box, view == 0, atlas, uv, cut)
			low = minf(low, coverage)
			total += coverage
			samples += 1
	return {"low": low, "mean": total / float(maxi(samples, 1))}

func check_thicket_opacity(dense: Array[Mesh], airy: Array[Mesh], dense_box: AABB, airy_box: AABB) -> void:
	check(dense.size() == 2 and airy.size() == 2, "both thicket looks build normal and light detail")
	var atlas: Image = null
	if ResourceLoader.exists(FIELD.LEAF_ATLAS):
		atlas = Image.new()
		var loaded := atlas.load_png_from_buffer(FileAccess.get_file_as_bytes(FIELD.LEAF_ATLAS)) == OK and not atlas.is_empty()
		check(loaded, "the leaf atlas is readable for the cutout coverage check")
		if not loaded:
			return
	var dense_low: float = 1.0
	var dense_total: float = 0.0
	var airy_total: float = 0.0
	var count: int = 0
	for i: int in range(mini(dense.size(), airy.size())):
		var solid := foliage_opacity_range(dense[i], dense_box, atlas)
		var open := foliage_opacity_range(airy[i], airy_box, atlas)
		var solid_low: float = float(solid["low"])
		var solid_mean: float = float(solid["mean"])
		var open_mean: float = float(open["mean"])
		dense_low = minf(dense_low, solid_low)
		dense_total += solid_mean
		airy_total += open_mean
		count += 1
		check(solid_low >= 0.95, "dense thicket centre stays solid at every LOD and view (lowest %.2f)" % solid_low)
		check(solid_mean - open_mean >= 0.05,
			"dense thicket reads solid where the open thicket stays airy (%.2f against %.2f)" % [solid_mean, open_mean])
	var divisor: float = float(maxi(count, 1))
	check(dense_low >= 0.95 and dense_total / divisor - airy_total / divisor >= 0.05,
		"dense thicket is substantially more opaque than the open thicket across normal and light levels")

func check_scenery() -> void:
	var single: Dictionary = (CoverPlan.CLUMPS["flowers"] as Dictionary).duplicate()
	single["blades"] = 1
	single["heads"] = 1
	var flower: Array = CoverSettle.clump_arrays(single, Color.WHITE)
	single["heads"] = 0
	var stem: Array = CoverSettle.clump_arrays(single, Color.WHITE)
	var stem_size: int = (stem[Mesh.ARRAY_INDEX] as PackedInt32Array).size()
	var order: PackedInt32Array = flower[Mesh.ARRAY_INDEX]
	var points: PackedVector3Array = flower[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = flower[Mesh.ARRAY_NORMAL]
	check(order.size() == stem_size + 15, "each flower has five petals")
	for offset: int in range(stem_size, order.size(), 3):
		var a: Vector3 = points[order[offset]]
		var b: Vector3 = points[order[offset + 1]]
		var c: Vector3 = points[order[offset + 2]]
		var normal: Vector3 = normals[order[offset]]
		check(normal.y > 0.0 and (c - a).cross(b - a).dot(normal) > 0.0, "the petal faces the sky with its lit side")
	for name: String in ["flowers", "fine_flowers"]:
		var spec: Dictionary = CoverPlan.CLUMPS[name]
		var plain: Dictionary = spec.duplicate()
		plain["heads"] = 0
		for variant: int in CoverPlan.VARIANTS.size():
			var whole: Array = CoverSettle.clump_arrays(spec, Color.WHITE, variant)
			var stems: Array = CoverSettle.clump_arrays(plain, Color.WHITE, variant)
			var indices: PackedInt32Array = whole[Mesh.ARRAY_INDEX]
			var petals: int = (indices.size() - (stems[Mesh.ARRAY_INDEX] as PackedInt32Array).size()) / 3
			check(petals > 2 and petals <= (int(spec["heads"]) + 1) * 5, "%s keeps petalled flowers within the head budget" % name)
			check(foliage_triangles_ok(whole, indices), "%s has complete flower triangles" % name)
	if not NatureKit.available():
		return
	for piece: String in ["m1121_boulder", "m1121_rock_angular", "m1121_rock_slab", "m1121_stones",
			"lcplants_gorse_bush_a", "lcplants_gorse_bush_b", "lcplants_bramble_mound_a", "lcplants_bramble_mound_b", "lcplants_bramble_mound_c",
			"tevy_juniper_shrub", "tevy_heather_carpet", "tevy_bilberry_bush", "tevy_hazel_shrub"]:
		var entry: Dictionary = NatureKit.entry_of(piece, false)
		var path: String = ModelTextures.resolve(str(entry.get("path", "")))
		check(ResourceLoader.exists(path), "%s has an installed source" % piece)
		if not ResourceLoader.exists(path):
			continue
		var scene := load(path) as PackedScene
		var mesh: Mesh = NatureMeshes.from_scene(scene, entry)
		check(mesh != null and mesh.get_surface_count() > 0, "%s builds its full mesh" % piece)
		if mesh == null:
			continue
		var box: AABB = mesh.get_aabb()
		check(box.size.is_finite() and box.size.y > 0.0, "%s retains a finite silhouette" % piece)
		if piece.begins_with("m1121_"):
			var original: Mesh = NatureMeshes.geometry_of_scene(scene)
			check(original != null and mesh.get_surface_count() == original.get_surface_count(), "%s preserves surface count" % piece)
			if original != null:
				check(box.size.is_equal_approx(original.get_aabb().size) or box.size.distance_to(original.get_aabb().size) < box.size.length() * 0.02,
					"%s retains its placement footprint" % piece)
				var finish := mesh.surface_get_material(0) as StandardMaterial3D
				check(finish != null and finish.vertex_color_use_as_albedo, "%s shows the weathered surface" % piece)
				var stone: Array = GpuReadback.arrays(mesh, 0)
				check(stone[Mesh.ARRAY_COLOR] is PackedColorArray and (stone[Mesh.ARRAY_COLOR] as PackedColorArray).size() == (stone[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(),
					"%s keeps a surface shade per vertex" % piece)
		var levels: int = NatureMeshes.lod_paths_of(entry).size()
		if levels > 0:
			check(foliage_lod_table(mesh).size() == levels, "%s keeps the authored distance switches" % piece)
		var count: int = 0
		for surface: int in mesh.get_surface_count():
			var arrays: Array = GpuReadback.arrays(mesh, surface)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var indices: PackedInt32Array = foliage_indices_of(arrays, vertices.size())
			count += indices.size() / 3
			check(indices.size() > 0 and indices.size() % 3 == 0, "%s has complete triangles" % piece)
		print("Scenery ", piece, " near ", count, " bounds ", box.size, " levels ", levels)

func check_thorn_species() -> void:
	var pool: Array = PropNames.kind_row("bush")["pieces"][0]["any"]
	check(pool.slice(-3) == ["wild_rose", "blackthorn", "hawthorn"], "named shrubs occupy the three replacement slots")
	check(NatureKit.entry_of("bush_flowering").get("thorn_species") == "wild_rose", "flowering bush resolves to the rose")
	if not ResourceLoader.exists(FIELD.LEAF_ATLAS):
		return
	for piece: String in ["wild_rose", "blackthorn", "hawthorn", "blackberry", "bush_flowering", "raspberry", "gooseberry", "currant"]:
		if piece in ["raspberry", "gooseberry", "currant"]:
			check(NatureMeshes.ThornMeshes.species_of(piece) == piece and not pool.has(piece), "%s uses its own canes only where the words support it" % piece)
		check(NatureKit.is_plant(piece), "%s is living foliage" % piece)
		for reduced: bool in [false, true]:
			var mesh: Mesh = NatureMeshes.mesh(piece, reduced)
			var label := "%s %s" % [piece, "reduced" if reduced else "full"]
			check(mesh != null and mesh.get_surface_count() == 2, "%s has canes and leaf sprays" % label)
			if mesh == null or mesh.get_surface_count() != 2:
				continue
			check(mesh == NatureMeshes.mesh(piece, reduced), "%s reuses its mesh" % label)
			var box := mesh.get_aabb()
			check(absf(box.position.y) < 0.001 and is_equal_approx(box.size.y, NatureKit.height_of(piece)), "%s keeps its height and roots" % label)
			if piece in NatureMeshes.ThornMeshes.FIELD_BERRIES:
				check(is_equal_approx(box.size.x, NatureKit.width_of(piece)) and is_equal_approx(box.size.z, NatureKit.depth_of(piece)), "%s keeps its planting footprint" % label)
			var leaves := mesh.surface_get_material(1) as StandardMaterial3D
			check(leaves != null and bush_shader_ok(Palette.shade(leaves, Palette.COUNTRY), false), "%s draws cutout leaves" % label)
			var whole: Array = mesh.get_meta(GpuReadback.WHOLE, [])
			check(whole.size() == 2, "%s records levels for each surface" % label)
			if whole.size() != 2:
				continue
			var counts: Array[int] = [0, 0, 0]
			for surface: int in 2:
				var lods: Dictionary = whole[surface]
				var keys: Array = lods.keys()
				keys.sort()
				check(keys.size() == (1 if reduced else 2), "%s keeps the expected switches" % label)
				var arrays: Array = GpuReadback.arrays(mesh, surface)
				counts[1 if reduced else 0] += (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
				for i: int in keys.size():
					counts[3 - keys.size() + i] += (lods[keys[i]] as PackedInt32Array).size() / 3
			check(reduced or counts[0] > counts[1], "%s simplifies after close range" % label)
			check(counts[1] > counts[2] and counts[1] <= 2000 and counts[2] > 0 and counts[2] <= 300, "%s fits the distance budgets %s" % [label, counts])
			print("Shrub ", label, " ", counts, " ", box.size)

func check_bushes() -> void:
	if not NatureKit.available():
		return
	seed(20260601)
	var budgets: Dictionary = {
		"grass": [650, 160, 40],
		"grass_large": [1100, 230, 60],
		"thicket": [2200, 540, 130],
		"bush": [3000, 650, 160],
	}
	var roles: Array[Dictionary] = [
		{"piece": "grass", "family": "grass", "light": true},
		{"piece": "grass_large", "family": "grass_large", "light": true},
		{"piece": "m1121_thicket_dense", "family": "thicket", "light": true},
		{"piece": "urgent_forest_edge_thicket_dark", "family": "thicket", "light": true},
		{"piece": "m1121_thicket_open", "family": "thicket", "light": true},
		{"piece": "m1121_barrier_thorn_hedge", "family": "thicket", "light": true},
		{"piece": "m1121_barrier_undergrowth", "family": "bush", "light": true},
		{"piece": "m1121_barrier_bramble", "family": "bush", "light": true},
		{"piece": "bush", "family": "bush", "light": true},
		{"piece": "bush_small", "family": "bush"},
		{"piece": "bush_c", "family": "bush"},
		{"piece": "bush_large", "family": "bush"},
		{"piece": "bush_triangle", "family": "bush"},
		{"piece": "bush_f", "family": "bush"},
		{"piece": "bush_double", "family": "bush"},
		{"piece": "plant", "family": "bush"},
		{"piece": "bush_dry", "family": "bush"},
		{"piece": "bush_dry_b", "family": "bush"},
		{"piece": "bush_thorn", "family": "bush"},
		{"piece": "hedge_leaf_a", "family": "bush"},
		{"piece": "hedge_leaf_b", "family": "bush"},
		{"piece": "hedge_leaf_c", "family": "bush"},
		{"piece": "hedge_leaf_d", "family": "bush"},
		{"piece": "hedge_leaf_e", "family": "bush"},
		{"piece": "hedge_leaf_f", "family": "bush"},
		{"piece": "hedge_leaf_wide", "family": "bush"},
		{"piece": "hedge_leaf_double", "family": "bush"},
		{"piece": "m1121_tussock", "family": "grass"},
		{"piece": "grass_leafs", "family": "grass"},
		{"piece": "rustic_grass_tuft_large", "family": "grass_large"},
		{"piece": "rustic_bush_a", "family": "bush"},
		{"piece": "rustic_bush_b", "family": "bush"},
		{"piece": "rustic_bush_c", "family": "bush"},
		{"piece": "rustic_bush_d", "family": "bush"},
		{"piece": "rustic_bush_e", "family": "bush"},
		{"piece": "rustic_bush_f", "family": "bush"},
		{"piece": "rustic_bush_wide", "family": "bush"},
		{"piece": "rustic_bush_double", "family": "bush"},
	]
	var variety_roles: Array[String] = ["grass", "grass_large", "m1121_thicket_dense", "bush", "bush_small", "bush_c", "bush_double"]
	var repeat_roles: Array[String] = ["grass", "grass_large", "m1121_thicket_dense", "bush", "hedge_leaf_d"]
	var cache_roles: Array[String] = ["grass", "grass_large", "m1121_thicket_dense", "bush", "rustic_bush_a"]
	var scene_cache: Dictionary = {}
	var source_cache: Dictionary = {}
	var near_shapes: Dictionary = {}
	var dense_meshes: Array[Mesh] = []
	var airy_meshes: Array[Mesh] = []
	var dense_box: AABB = AABB()
	var airy_box: AABB = AABB()
	for spec: Dictionary in roles:
		var piece: String = str(spec["piece"])
		var family: String = str(spec["family"])
		var entry: Dictionary = foliage_entry(piece, false)
		var path: String = NatureKit.path_of(piece, false)
		if not scene_cache.has(path):
			var resolved: String = ModelTextures.resolve(path)
			var loaded: PackedScene = null
			if ResourceLoader.exists(resolved):
				loaded = load(resolved) as PackedScene
			scene_cache[path] = loaded
		var scene: PackedScene = scene_cache[path] as PackedScene
		var source_key: String = "%s|%s" % [path, str(bool(entry.get("centre", false)))]
		if not source_cache.has(source_key):
			source_cache[source_key] = foliage_source(path, entry)
		var source: Mesh = source_cache[source_key] as Mesh
		check(scene != null and source != null, "%s has its source model at %s" % [piece, path])
		if scene == null or source == null:
			continue
		var source_box: AABB = source.get_aabb()
		var limits: Array = budgets[family] as Array
		var made: Mesh = NatureMeshes.from_scene(scene, entry)
		foliage_check(made, piece, entry, source_box, bool(entry.get("reduced", false)), limits)
		if piece in ModelGrowth.GROWTH_STEMS or piece == ModelGrowth.GROWTH_BRAMBLE:
			var prepared := NatureMeshes.making_entry(piece)
			var material := prepared[FIELD.MATERIAL] as StandardMaterial3D
			check(is_equal_approx(float(prepared[FIELD.SHARE]), PlantColours.share_of(material)), "%s prepares its own leaf tint for twig compensation" % piece)
		if piece == "urgent_forest_edge_thicket_dark":
			check(FIELD.is_field_source(path.get_file()), "the rounded dark thicket uses shared field foliage levels")
			check(FIELD.leaf_colour(entry).get_luminance() < FIELD.LEAF_COLOUR.get_luminance(),
				"the rounded thicket keeps its dark leaf tone")
		if piece == "m1121_thicket_dense":
			dense_meshes.append(made)
			dense_box = source_box
		elif piece == "m1121_thicket_open":
			airy_meshes.append(made)
			airy_box = source_box
		if piece in variety_roles and made != null and made.get_surface_count() == 1:
			var shape_arrays: Array = GpuReadback.arrays(made, 0)
			near_shapes[piece] = shape_arrays[Mesh.ARRAY_VERTEX]
		if bool(spec.get("light", false)):
			var light_entry: Dictionary = entry.duplicate(true)
			light_entry["light"] = true
			var light: Mesh = NatureMeshes.from_scene(scene, light_entry)
			foliage_check(light, "%s light" % piece, light_entry, source_box, true, limits)
			if piece == "m1121_thicket_dense":
				dense_meshes.append(light)
			elif piece == "m1121_thicket_open":
				airy_meshes.append(light)
			if light != null and light.get_surface_count() == 1 and made != null and made.get_surface_count() == 1:
				var light_arrays: Array = GpuReadback.arrays(light, 0)
				var light_points: PackedVector3Array = light_arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
				var light_indices: PackedInt32Array = foliage_indices_of(light_arrays, light_points.size())
				var normal_lods: Dictionary = foliage_lod_table(made)
				var normal_keys: Array = normal_lods.keys()
				normal_keys.sort()
				if normal_keys.size() == 2:
					var normal_mid: PackedInt32Array = normal_lods[normal_keys[0]] as PackedInt32Array
					var normal_far: PackedInt32Array = normal_lods[normal_keys[1]] as PackedInt32Array
					check(light_indices.size() == normal_mid.size(), "%s light base keeps the mid triangle count" % piece)
					var light_lods: Dictionary = foliage_lod_table(light)
					var light_keys: Array = light_lods.keys()
					if light_keys.size() == 1:
						var light_far: PackedInt32Array = light_lods[light_keys[0]] as PackedInt32Array
						check(light_far.size() == normal_far.size(), "%s light far keeps the far triangle count" % piece)
		if piece in repeat_roles:
			seed(104729)
			for _roll: int in range(5):
				randi()
			var again: Mesh = NatureMeshes.from_scene(scene, entry)
			check(foliage_same(made, again), "%s rebuilds deterministically apart from global RNG" % piece)
		if piece in cache_roles:
			var cached: Mesh = NatureMeshes.mesh(piece)
			check(cached != null and cached.get_surface_count() == 1 and GpuReadback.kept(cached, 0) \
				and is_same(cached, NatureMeshes.mesh(piece)), "%s replacement mesh is cached once" % piece)
	var varied: bool = near_shapes.size() == variety_roles.size()
	for i: int in range(variety_roles.size()):
		for j: int in range(i + 1, variety_roles.size()):
			var left: String = variety_roles[i]
			var right: String = variety_roles[j]
			if not near_shapes.has(left) or not near_shapes.has(right) or near_shapes[left] == near_shapes[right]:
				varied = false
	check(varied, "the four families and bush forms build varied geometry")
	check_thicket_opacity(dense_meshes, airy_meshes, dense_box, airy_box)
	check_side_foliage()
	var other_roles: Array[String] = ["fern"]
	for other: String in other_roles:
		var other_entry: Dictionary = foliage_entry(other, false)
		var other_path: String = NatureKit.path_of(other, false)
		var other_resolved: String = ModelTextures.resolve(other_path)
		var other_scene: PackedScene = null
		if ResourceLoader.exists(other_resolved):
			other_scene = load(other_resolved) as PackedScene
		var other_key: String = "%s|%s" % [other_path, str(bool(other_entry.get("centre", false)))]
		var other_source: Mesh = source_cache.get(other_key) as Mesh
		if other_source == null:
			other_source = foliage_source(other_path, other_entry)
		check(other_scene != null and other_source != null, "%s has its source model" % other)
		if other_scene == null or other_source == null:
			continue
		check(NatureMeshes.field_replacement(other_source, other_entry) == null, "%s is outside the four field foliage families" % other)
		var other_made: Mesh = NatureMeshes.from_scene(other_scene, other_entry)
		check(other_made != null and not other_made.has_meta(NatureMeshes.FAR) \
			and other_made.get_surface_count() == other_source.get_surface_count(), "%s stays on its ordinary model path" % other)
		if other_made != null:
			var other_arrays: Array = GpuReadback.arrays(other_made, 0)
			var other_source_arrays: Array = GpuReadback.arrays(other_source, 0)
			check(other_arrays[Mesh.ARRAY_VERTEX] == other_source_arrays[Mesh.ARRAY_VERTEX] \
				and other_arrays[Mesh.ARRAY_INDEX] == other_source_arrays[Mesh.ARRAY_INDEX], "%s keeps its source geometry untouched" % other)
	var hedge_leaves: Dictionary = {}
	for role: String in NatureKit.PIECES:
		if not role.begins_with("hedge_leaf_"):
			continue
		var leaf_entry: Dictionary = foliage_entry(role, false)
		var leaf_path: String = NatureKit.path_of(role, false)
		if not scene_cache.has(leaf_path):
			var leaf_resolved: String = ModelTextures.resolve(leaf_path)
			var leaf_loaded: PackedScene = null
			if ResourceLoader.exists(leaf_resolved):
				leaf_loaded = load(leaf_resolved) as PackedScene
			scene_cache[leaf_path] = leaf_loaded
		var leaf_scene: PackedScene = scene_cache[leaf_path] as PackedScene
		var leaf: Mesh = NatureMeshes.from_scene(leaf_scene, leaf_entry)
		check(leaf != null and leaf.get_surface_count() == 1 and GpuReadback.kept(leaf, 0) \
			and leaf.has_meta(NatureMeshes.FAR), "%s makes a reduced field leaf for hedges" % role)
		if leaf != null:
			hedge_leaves[role] = leaf
	check(hedge_leaves.size() == 8, "all hedge_leaf roles join the combined hedges (%d)" % hedge_leaves.size())
	var masses: Array[String] = []
	for mass_key: String in NatureKit.HEDGE_MASSES:
		var mass_parts: Array = NatureKit.HEDGE_MASSES[mass_key] as Array
		var all_leaf: bool = not mass_parts.is_empty()
		for part: Array in mass_parts:
			all_leaf = all_leaf and str(part[0]).begins_with("hedge_leaf_")
		if all_leaf:
			masses.append(mass_key)
	check(masses.size() >= 4, "hedge masses combine hedge_leaf parts (%s)" % [masses])
	for mass_name: String in masses:
		var parts: Array = NatureKit.HEDGE_MASSES[mass_name] as Array
		foliage_check_clump(mass_name, NatureMeshes.clump_of(mass_name, hedge_leaves), parts, hedge_leaves)
	var cached_clump: Mesh = NatureMeshes.clump("hedge_mixed")
	check(cached_clump != null and cached_clump.get_surface_count() == 1 and GpuReadback.kept(cached_clump, 0) \
		and is_same(cached_clump, NatureMeshes.clump("hedge_mixed")), "a combined hedge mesh is cached once")

func check_tables_texture() -> void:
	var image: Image = CoverCodecs.tables_image()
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
