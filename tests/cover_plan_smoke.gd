# tier: fast
extends "res://tests/test_support.gd"


const CoverClutterScript = preload("res://src/runtime/world/cover_clutter.gd")

const WEST: int = 0
const NORTH: int = 10

class TestRoomView extends MapRoomView:
	var test_catalogue: MapCatalogue = null

	func catalogue_of() -> MapCatalogue:
		return test_catalogue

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

func source(cover: Image, noise: Image, name: String) -> CoverPlan.Source:
	var wide: int = cover.get_width() / CoverCodecs.TEXELS_PER_CELL
	var folder: String = ProjectSettings.globalize_path(test_path("cover_plan_" + name))
	DirAccess.make_dir_recursive_absolute(folder)
	var raw := FileAccess.open(folder.path_join("cover.raw"), FileAccess.WRITE)
	raw.store_buffer(cover.get_data())
	raw.close()
	var printed: Array = []
	var code: int = OS.execute("python3", [ProjectSettings.globalize_path("res://tests/cover_field_sample.py"), folder.path_join("cover.raw"),
		str(wide), str(cover.get_height()), str(WEST), str(NORTH), folder], printed, true)
	check(code == 0, "tests/cover_field_sample.py baked the ground field of %s (exit %d) %s" % [name, code, printed])
	var field: GroundFieldFile = GroundFieldFile.open(folder, JSON.parse_string(FileAccess.get_file_as_string(folder.path_join("field.json"))))
	check(field != null, "the ground field of %s opens" % name)
	return CoverPlan.Source.new(CoverCells.of(cover, wide, cover.get_height()), field, noise, WEST, NORTH)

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
	check_wheat(noise)
	check_bushes()
	check_budget()
	check_tables_texture()
	print("Cover plan smoke: %d checks" % checks_run)
	end_test(0)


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
	var own_littered: int = littered.filter(func(p: Array) -> bool: return float(p[3]) == 0.0).size()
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
	var doors: Array[Vector3] = [Vector3(8.0, 0.0, 0.0)]
	var middle_w: Vector2 = CoverPlan.cell_middle(src, Vector2i(0, 0))
	var walled: PiecePlacer.Clear = PiecePlacer.clear_of(ActiveArea.inside(Rect2(-8.0, -8.0, 16.0, 16.0), doors), middle_w)
	for r: Array in CoverPlan.plan_grass_cell(src, Vector2i(0, 0), CoverPlan.DETAIL["normal"], dial, [walled]):
		var local := Vector3((r[1] as Vector2).x - middle_w.x, 0.0, (r[1] as Vector2).y - middle_w.y)
		check(not walled.area.at_door(local), "no grass at a walled room's door: %s at %s" % [r[0], r[1]])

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
	var room_view: TestRoomView = TestRoomView.new()
	room_view.id = "1"
	room_view.test_catalogue = map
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

func bush_entry(piece: String, light: bool) -> Dictionary:
	var entry: Dictionary = NatureKit.entry_of(piece).duplicate(true)
	entry["light"] = light
	return entry

func bush_order(arrays: Array, count: int) -> PackedInt32Array:
	var order: Variant = arrays[Mesh.ARRAY_INDEX]
	if order is PackedInt32Array:
		return order as PackedInt32Array
	return PackedInt32Array(range(count))

func bush_bounds(points: PackedVector3Array, count: int) -> AABB:
	var box := AABB(points[0], Vector3.ZERO)
	for i: int in range(count):
		box = box.expand(points[i])
	return box

func bush_ratio(part: float, whole: float) -> float:
	return part / maxf(whole, 0.00001)

func check_bushes() -> void:
	if not NatureKit.available():
		return
	var roles: Array[String] = ["bush", "bush_small", "bush_c"]
	var opted: Array[String] = []
	for name: String in NatureKit.PIECES:
		if (NatureKit.PIECES[name] as Dictionary).has(NatureMeshes.BUSH_FORM):
			opted.append(name)
	var opted_ok: bool = opted.size() == roles.size()
	for piece: String in roles:
		opted_ok = opted_ok and piece in opted
	check(opted_ok, "only bush, bush_small and bush_c opt into bush shaping: %s" % [opted])
	var lobe_shapes: Dictionary = {}
	for piece: String in roles:
		var entry: Dictionary = NatureKit.entry_of(piece)
		var form: Dictionary = entry.get(NatureMeshes.BUSH_FORM, {})
		check(not form.is_empty(), "%s opts into shaped bush geometry" % piece)
		lobe_shapes[int(form.get("lobes", 0))] = true
		var path: String = NatureKit.path_of(piece)
		var scene: PackedScene = load(ModelTextures.resolve(path)) as PackedScene
		var raw: Mesh = NatureMeshes.geometry_of(path)
		var lod_path: String = str(entry.get("lod", ""))
		var far_path: String = lod_path.replace("_Lod.", "_Far.")
		var raw_reduced: Mesh = NatureMeshes.geometry_of(lod_path)
		var raw_far: Mesh = NatureMeshes.geometry_of(far_path)
		check(scene != null and raw != null and raw_reduced != null and raw_far != null, "%s has its source, reduced and far meshes" % piece)
		if scene == null or raw == null or raw_reduced == null or raw_far == null:
			continue
		var made: Mesh = NatureMeshes.from_scene(scene, bush_entry(piece, false))
		check(made != null and made.get_surface_count() == 1, "%s stays one shaped surface" % piece)
		if made == null or made.get_surface_count() != 1:
			continue
		check(GpuReadback.kept(made, 0), "%s keeps its shaped arrays for cached readback" % piece)
		var material := made.surface_get_material(0) as StandardMaterial3D
		check(material != null and material.albedo_texture != null and material.vertex_color_use_as_albedo and material.roughness >= 0.9,
			"%s keeps its foliage texture with matte shaded vertex colours" % piece)
		if material != null:
			var shaded: ShaderMaterial = Palette.shade(material, Palette.COUNTRY)
			check(shaded != null and shaded.shader == Palette.SHADER, "%s still draws through Palette.shade" % piece)
		var whole: Array = GpuReadback.arrays(made, 0)
		var points: PackedVector3Array = whole[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = whole[Mesh.ARRAY_NORMAL]
		var tangents: PackedFloat32Array = whole[Mesh.ARRAY_TANGENT]
		var uvs: PackedVector2Array = whole[Mesh.ARRAY_TEX_UV]
		var colours: PackedColorArray = whole[Mesh.ARRAY_COLOR]
		var indices: PackedInt32Array = bush_order(whole, points.size())
		check(colours.size() == points.size() and normals.size() == points.size() and tangents.size() == points.size() * 4
			and uvs.size() == points.size(), "%s keeps all shaped vertex attributes aligned" % piece)
		var uv2: Variant = whole[Mesh.ARRAY_TEX_UV2]
		check(uv2 == null or (uv2 is PackedVector2Array and (uv2 as PackedVector2Array).size() == points.size()),
			"%s keeps no stale UV2 on its shaped arrays" % piece)
		var raw_arrays: Array = GpuReadback.arrays(raw, 0)
		var raw_points: PackedVector3Array = raw_arrays[Mesh.ARRAY_VERTEX]
		var raw_indices: PackedInt32Array = bush_order(raw_arrays, raw_points.size())
		var raw_box: AABB = bush_bounds(raw_points, raw_points.size())
		var raw_tris: int = raw_indices.size() / 3
		var near_tris: int = indices.size() / 3
		var added_tris: int = near_tris - raw_tris
		check(added_tris > 0 and added_tris * 10 <= raw_tris, "%s adds a modest near-only leaf budget (%d of %d triangles)" % [piece, added_tris, raw_tris])
		var near_vertices: int = 0
		for index: int in indices:
			near_vertices = maxi(near_vertices, index + 1)
		var core_count: int = raw_points.size()
		check(near_vertices > core_count and near_vertices <= points.size(), "%s keeps its new leaves in the near level" % piece)
		var core_box: AABB = bush_bounds(points, core_count)
		var near_box: AABB = bush_bounds(points, near_vertices)
		var ratio_x: float = bush_ratio(near_box.size.x, raw_box.size.x)
		var ratio_y: float = bush_ratio(near_box.size.y, raw_box.size.y)
		var ratio_z: float = bush_ratio(near_box.size.z, raw_box.size.z)
		check(ratio_x > 0.88 and ratio_x < 1.14 and ratio_y > 0.90 and ratio_y < 1.14 and ratio_z > 0.88 and ratio_z < 1.14,
			"%s shaped bounds stay near its authored footprint (%.2f, %.2f, %.2f)" % [piece, ratio_x, ratio_y, ratio_z])
		check(absf(near_box.position.y - raw_box.position.y) <= raw_box.size.y * 0.02, "%s stays rooted at its authored foot" % piece)
		check(bush_ratio(core_box.size.x, raw_box.size.x) > 0.92 and bush_ratio(core_box.size.x, raw_box.size.x) < 1.08
			and bush_ratio(core_box.size.z, raw_box.size.z) > 0.92 and bush_ratio(core_box.size.z, raw_box.size.z) < 1.08
			and bush_ratio(core_box.size.y, raw_box.size.y) > 0.96 and bush_ratio(core_box.size.y, raw_box.size.y) < 1.08,
			"%s core deformation keeps its approximate bounds" % piece)
		var moved: int = 0
		var most_moved: float = 0.0
		for i: int in range(core_count):
			var moved_by: float = points[i].distance_to(raw_points[i])
			if moved_by > raw_box.size.y * 0.01:
				moved += 1
			most_moved = maxf(most_moved, moved_by)
		check(moved > core_count / 2 and most_moved > raw_box.size.y * 0.03 and most_moved <= raw_box.size.y * 0.18,
			"%s core gets a smooth normalized lobed deformation (%d moved, max %.3f)" % [piece, moved, most_moved])
		var unit_normals: bool = true
		for i: int in range(near_vertices):
			unit_normals = unit_normals and absf(normals[i].length() - 1.0) < 0.01
		check(unit_normals, "%s keeps unit normals after shaping" % piece)
		var leaf_box := AABB(points[core_count], Vector3.ZERO)
		var leaf_min_y: float = INF
		var leaf_max_y: float = -INF
		for i: int in range(core_count, near_vertices):
			leaf_box = leaf_box.expand(points[i])
			leaf_min_y = minf(leaf_min_y, points[i].y)
			leaf_max_y = maxf(leaf_max_y, points[i].y)
		check(leaf_max_y > core_box.end.y and leaf_min_y < core_box.end.y - core_box.size.y * 0.2,
			"%s leaf sprays break the upper and side contours" % piece)
		var side_break: bool = leaf_box.position.x < core_box.position.x - 1e-6 or leaf_box.end.x > core_box.end.x + 1e-6 \
			or leaf_box.position.z < core_box.position.z - 1e-6 or leaf_box.end.z > core_box.end.z + 1e-6
		check(side_break, "%s leaf sprays reach past a side contour" % piece)
		var small_leaf: bool = true
		var foliage_uv: bool = true
		var leaf_winding: bool = true
		for t: int in range(raw_indices.size(), indices.size(), 3):
			var ia: int = indices[t]
			var ib: int = indices[t + 1]
			var ic: int = indices[t + 2]
			var pa: Vector3 = points[ia]
			var pb: Vector3 = points[ib]
			var pc: Vector3 = points[ic]
			var edge: float = maxf(pa.distance_to(pb), maxf(pb.distance_to(pc), pc.distance_to(pa)))
			var area: float = (pb - pa).cross(pc - pa).length() * 0.5
			small_leaf = small_leaf and edge <= core_box.size.y * 0.20 and area > 1e-8
			var winding: Vector3 = (pc - pa).cross(pb - pa)
			leaf_winding = leaf_winding and winding.length_squared() > 1e-12
			var winding_normal: Vector3 = winding.normalized() if winding.length_squared() > 1e-12 else Vector3.ZERO
			for vertex: int in [ia, ib, ic]:
				var uv: Vector2 = uvs[vertex]
				foliage_uv = foliage_uv and uv.x >= 0.05 and uv.x <= 0.88 and uv.y >= 0.0 and uv.y <= 0.06
				leaf_winding = leaf_winding and winding_normal.dot(normals[vertex]) > 0.99
		check(small_leaf and foliage_uv and leaf_winding,
			"%s adds small clockwise-wound leaf sprays with foliage-atlas UVs and matching normals on both sides" % piece)
		var base_sum: float = 0.0
		var base_count: int = 0
		var tip_sum: float = 0.0
		var tip_count: int = 0
		var low_luma: float = 2.0
		var high_luma: float = -1.0
		for i: int in range(core_count):
			var h: float = bush_ratio(points[i].y - core_box.position.y, core_box.size.y)
			var luma: float = colours[i].r * 0.2126 + colours[i].g * 0.7152 + colours[i].b * 0.0722
			low_luma = minf(low_luma, luma)
			high_luma = maxf(high_luma, luma)
			if h < 0.25:
				base_sum += luma
				base_count += 1
			elif h > 0.75:
				tip_sum += luma
				tip_count += 1
		check(base_count > 0 and tip_count > 0 and base_sum / base_count < tip_sum / tip_count - 0.1 and high_luma - low_luma > 0.15,
			"%s shades darker bases toward sunlit tips" % piece)
		var leaf_root_sum: float = 0.0
		var leaf_root_count: int = 0
		var leaf_tip_sum: float = 0.0
		var leaf_tip_count: int = 0
		for i: int in range(core_count, near_vertices):
			var slot: int = (i - core_count) % 4
			var luma: float = colours[i].r * 0.2126 + colours[i].g * 0.7152 + colours[i].b * 0.0722
			if slot == 0:
				leaf_root_sum += luma
				leaf_root_count += 1
			elif slot == 2:
				leaf_tip_sum += luma
				leaf_tip_count += 1
		check(leaf_root_count > 0 and leaf_tip_count > 0 and leaf_tip_sum / leaf_tip_count > leaf_root_sum / leaf_root_count + 0.1,
			"%s leaf sprays grade dark roots to sunlit tips" % piece)
		var whole_meta: Array = made.get_meta(GpuReadback.WHOLE, [])
		var lods: Dictionary = whole_meta[0] if not whole_meta.is_empty() and whole_meta[0] is Dictionary else {}
		var keys: Array = lods.keys()
		keys.sort()
		var first_key: float = raw_box.size.y * NatureMeshes.BUSH_LOD_ERROR
		check(keys.size() == 2 and absf(float(keys[0]) - first_key) <= first_key * 0.01
			and absf(float(keys[1]) - float(keys[0]) * 3.0) <= float(keys[0]) * 0.001,
			"%s keeps its full-to-reduced-to-far LOD thresholds" % piece)
		var reduced_arrays: Array = GpuReadback.arrays(raw_reduced, 0)
		var reduced_points: PackedVector3Array = reduced_arrays[Mesh.ARRAY_VERTEX]
		var reduced_indices: PackedInt32Array = bush_order(reduced_arrays, reduced_points.size())
		var far_arrays: Array = GpuReadback.arrays(raw_far, 0)
		var far_points: PackedVector3Array = far_arrays[Mesh.ARRAY_VERTEX]
		var far_indices: PackedInt32Array = bush_order(far_arrays, far_points.size())
		if keys.size() == 2:
			var reduced_level: PackedInt32Array = lods[keys[0]]
			var far_level: PackedInt32Array = lods[keys[1]]
			check(reduced_level.size() == reduced_indices.size() and far_level.size() == far_indices.size(),
				"%s reduced and far levels keep their authored detail, no leaf additions" % piece)
			check(far_level.size() < reduced_level.size() and reduced_level.size() < indices.size(),
				"%s LOD triangles shrink from near to reduced to far" % piece)
			var level_indices_valid: bool = true
			for index: int in reduced_level:
				level_indices_valid = level_indices_valid and index >= 0 and index < points.size()
			for index: int in far_level:
				level_indices_valid = level_indices_valid and index >= 0 and index < points.size()
			check(level_indices_valid, "%s LOD indices stay inside the shaped mesh" % piece)
			var reduced_offset: int = near_vertices
			var far_offset: int = reduced_offset + reduced_points.size()
			check(points.size() == far_offset + far_points.size(), "%s keeps its elevated level vertex blocks" % piece)
			if points.size() == far_offset + far_points.size():
				var reduced_moved: int = 0
				var far_moved: int = 0
				for i: int in range(reduced_points.size()):
					if points[reduced_offset + i].distance_to(reduced_points[i]) > raw_reduced.get_aabb().size.y * 0.002:
						reduced_moved += 1
				for i: int in range(far_points.size()):
					if points[far_offset + i].distance_to(far_points[i]) > raw_far.get_aabb().size.y * 0.002:
						far_moved += 1
				check(reduced_moved > reduced_points.size() / 2 and far_moved > far_points.size() / 3,
					"%s deforms reduced and far levels with the same normalized form" % piece)
		var far_copy: Variant = TypedRead.meta(made, NatureMeshes.FAR)
		check(far_copy is Mesh and (far_copy as Mesh).get_surface_count() == 1 and GpuReadback.kept(far_copy as Mesh, 0),
			"%s keeps its shaped far copy" % piece)
		if far_copy is Mesh:
			var far_copy_arrays: Array = GpuReadback.arrays(far_copy as Mesh, 0)
			var far_copy_points: PackedVector3Array = far_copy_arrays[Mesh.ARRAY_VERTEX]
			var far_copy_indices: PackedInt32Array = bush_order(far_copy_arrays, far_copy_points.size())
			check(far_copy_indices.size() == far_indices.size() and far_copy_points.size() == far_points.size(),
				"%s far copy has no near leaf detail" % piece)
			var far_box: AABB = bush_bounds(far_copy_points, far_copy_points.size())
			var far_raw_box: AABB = raw_far.get_aabb()
			check(bush_ratio(far_box.size.x, far_raw_box.size.x) > 0.85 and bush_ratio(far_box.size.x, far_raw_box.size.x) < 1.15
				and bush_ratio(far_box.size.y, far_raw_box.size.y) > 0.85 and bush_ratio(far_box.size.y, far_raw_box.size.y) < 1.15
				and bush_ratio(far_box.size.z, far_raw_box.size.z) > 0.85 and bush_ratio(far_box.size.z, far_raw_box.size.z) < 1.15,
				"%s shaped far copy keeps its bounds" % piece)
		var light: Mesh = NatureMeshes.from_scene(scene, bush_entry(piece, true))
		check(light != null and light.get_surface_count() == 1 and GpuReadback.kept(light, 0), "%s keeps its cached light mesh" % piece)
		if light != null and light.get_surface_count() == 1:
			var light_arrays: Array = GpuReadback.arrays(light, 0)
			var light_points: PackedVector3Array = light_arrays[Mesh.ARRAY_VERTEX]
			var light_indices: PackedInt32Array = bush_order(light_arrays, light_points.size())
			check(light_indices.size() == reduced_indices.size(), "%s light path keeps the reduced triangle count, no near leaves" % piece)
			var light_meta: Array = light.get_meta(GpuReadback.WHOLE, [])
			var light_lods: Dictionary = light_meta[0] if not light_meta.is_empty() and light_meta[0] is Dictionary else {}
			var light_keys: Array = light_lods.keys()
			light_keys.sort()
			var light_key: float = raw_reduced.get_aabb().size.y * NatureMeshes.BUSH_LOD_ERROR * 2.0
			check(light_keys.size() == 1 and absf(float(light_keys[0]) - light_key) <= light_key * 0.01,
				"%s light path keeps its reduced-to-far threshold" % piece)
			if light_keys.size() == 1:
				var light_far: PackedInt32Array = light_lods[light_keys[0]]
				check(light_far.size() == far_indices.size() and light_far.size() < light_indices.size(),
					"%s light path keeps only its far level above the reduced base" % piece)
			var light_far_meta: Variant = TypedRead.meta(light, NatureMeshes.FAR)
			check(light_far_meta is Mesh and (light_far_meta as Mesh).get_surface_count() == 1 and GpuReadback.kept(light_far_meta as Mesh, 0),
				"%s light path keeps its far copy" % piece)
			var light_near_count: int = 0
			for index: int in light_indices:
				light_near_count = maxi(light_near_count, index + 1)
			var light_box: AABB = bush_bounds(light_points, light_near_count)
			var reduced_box: AABB = raw_reduced.get_aabb()
			check(bush_ratio(light_box.size.x, reduced_box.size.x) > 0.88 and bush_ratio(light_box.size.x, reduced_box.size.x) < 1.14
				and bush_ratio(light_box.size.y, reduced_box.size.y) > 0.88 and bush_ratio(light_box.size.y, reduced_box.size.y) < 1.14
				and bush_ratio(light_box.size.z, reduced_box.size.z) > 0.88 and bush_ratio(light_box.size.z, reduced_box.size.z) < 1.14
				and absf(light_box.position.y - reduced_box.position.y) <= reduced_box.size.y * 0.03,
				"%s light base keeps its shaped reduced bounds and foot" % piece)
		var cached: Mesh = NatureMeshes.mesh(piece)
		check(cached != null and is_same(cached, NatureMeshes.mesh(piece)), "%s shaped mesh is made once and cached" % piece)
		var repeat: Mesh = NatureMeshes.from_scene(scene, bush_entry(piece, false))
		var repeat_arrays: Array = GpuReadback.arrays(repeat, 0) if repeat != null else []
		check(repeat != null and repeat_arrays[Mesh.ARRAY_VERTEX] == points and repeat_arrays[Mesh.ARRAY_INDEX] == indices,
			"%s shaped creation is deterministic" % piece)
	check(lobe_shapes.size() == roles.size(), "the three bush roles have distinct multi-lobed forms")
	var hedge_entry: Dictionary = NatureKit.entry_of("hedge_leaf_d").duplicate(true)
	var hedge_path: String = NatureKit.path_of("hedge_leaf_d")
	var hedge_scene: PackedScene = load(ModelTextures.resolve(hedge_path)) as PackedScene
	var hedge: Mesh = NatureMeshes.from_scene(hedge_scene, hedge_entry)
	var hedge_raw: Mesh = NatureMeshes.geometry_of(str(hedge_entry.get("lod", "")))
	if hedge != null and hedge_raw != null:
		var hedge_arrays: Array = GpuReadback.arrays(hedge, 0)
		var hedge_raw_arrays: Array = GpuReadback.arrays(hedge_raw, 0)
		var hedge_points: PackedVector3Array = hedge_arrays[Mesh.ARRAY_VERTEX]
		var hedge_raw_points: PackedVector3Array = hedge_raw_arrays[Mesh.ARRAY_VERTEX]
		var hedge_indices: PackedInt32Array = bush_order(hedge_arrays, hedge_points.size())
		var hedge_raw_indices: PackedInt32Array = bush_order(hedge_raw_arrays, hedge_raw_points.size())
		var unchanged: bool = hedge_points.size() >= hedge_raw_points.size() and hedge_indices == hedge_raw_indices
		for i: int in range(mini(hedge_points.size(), hedge_raw_points.size())):
			unchanged = unchanged and hedge_points[i].is_equal_approx(hedge_raw_points[i])
		check(unchanged, "hedge_leaf_d shares a bush model without its shaping")
	var uv2_arrays: Array = []
	uv2_arrays.resize(Mesh.ARRAY_MAX)
	uv2_arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(0.0, 0.0, 0.0), Vector3(1.0, 0.0, 0.0), Vector3(0.0, 0.0, 1.0)])
	uv2_arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP])
	uv2_arrays[Mesh.ARRAY_TANGENT] = PackedFloat32Array([1.0, 0.0, 0.0, 1.0, 1.0, 0.0, 0.0, 1.0, 1.0, 0.0, 0.0, 1.0])
	uv2_arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2.ZERO, Vector2.RIGHT, Vector2.UP])
	uv2_arrays[Mesh.ARRAY_TEX_UV2] = PackedVector2Array([Vector2.ZERO, Vector2.RIGHT, Vector2.UP])
	uv2_arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2])
	var shaped_uv2: Array = NatureMeshes.shaped_bush_arrays(uv2_arrays, {"lobes": 3, "turn": 0.4, "sprays": 0, "leaves": 0},
		AABB(Vector3.ZERO, Vector3.ONE), false)
	var carried_uv2: Variant = shaped_uv2[Mesh.ARRAY_TEX_UV2]
	check(carried_uv2 == null or (carried_uv2 is PackedVector2Array
		and (carried_uv2 as PackedVector2Array).size() == (shaped_uv2[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()),
		"shaped bush drops or pads a present UV2 array")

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
