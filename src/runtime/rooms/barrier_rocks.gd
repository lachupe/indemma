class_name BarrierRocks
extends RefCounted
const LapSpy_barrier_rocks = preload("res://tools/lap_spy.gd")

const VARIANTS: int = 16
## The least height of a cluster's big rock (the clarity rule, FEAT.91 step 1: a barrier at least 2.4 high), and its most.
const CLEAR_TALL: float = 2.4
const MAIN_TALL := Vector2(2.5, 3.4)
## A lip's big rock (a drop's top: the drop is the barrier, the lip a broken rim; no wall over the edge, nor over the head of one
## standing below it, whom the camera looks over: OrbitRig leaves rock over the head out, MAPEDIT.12).
const LIP_TALL := Vector2(1.3, 1.9)
## The widest gap along a side between two clusters' rocks, but at an exit.
const GAP_MOST: float = 0.8
## The least a rock's middle stands in from the cell line (RoomBorders.ACCENT_IN's least and a little: a rock may reach over the
## line, never stand on it), and the most its inner edge reaches into the room (TODO FEAT.303: 5.0 reaches a unit into the active
## area's disc, ActiveArea.RADIUS; the sides' ticket decides, since the rows' slope is built on it).
const MIDDLE_LEAST: float = 1.4
const EDGE_MOST: float = 5.0
## A run's half length along the side, and the half gap at an exit (RoomBorders.ACCENT_END and ACCENT_GAP).
const HALF: float = 7.0
const EXIT_HALF: float = 5.6
## A hidden door's half gap: the barrier of loose rock runs on both sides up to the door, which is part of the heap (the user at
## 15257, MAPEDIT.11: "where are the rocks?? They are like knee high and then there is none left and right of it"; package 18's
## screen of the same rock fills the gap).
const HIDDEN_HALF: float = 2.0
const BANK_LEAVES: Array[String] = ["heap", "boulder"]

static func in_bank(secret: bool, leaf: String) -> bool:
	LapSpy_barrier_rocks.lap("barrier_rocks:28")
	return secret or leaf in BANK_LEAVES

static func door_in_bank(view: MapRoomView, side: int) -> bool:
	LapSpy_barrier_rocks.lap("barrier_rocks:31")
	if side >= view.door_entries.size():
		LapSpy_barrier_rocks.lap("barrier_rocks:32")
		return false
	LapSpy_barrier_rocks.lap("barrier_rocks:33")
	var leaf: String = ""
	LapSpy_barrier_rocks.lap("barrier_rocks:34")
	if view.room_build != null:
		LapSpy_barrier_rocks.lap("barrier_rocks:35")
		leaf = str(BakedEdges.door_on(view.room_build.catalogue, view.id, side).get("leaf", ""))
	LapSpy_barrier_rocks.lap("barrier_rocks:36")
	return in_bank(bool(view.door_entries[side].get("secret", false)), leaf)
## How much taller the rocks flanking an exit stand (the opening reads as a pass between rock).
const FLANK: float = 1.15
## The least half width of an exit's gap no rock reaches into (the clarity rule's exit gap, 2.6 to 3.2 wide).
const EXIT_KEEP: float = 1.6
## The rock's base colour (RockMass's), the shade and tone multiplying it.
const BASE := Color(0.66, 0.66, 0.67)

## How many of the VARIANTS one side draws (a MultiMesh a variant: a side makes at most this many batches).
const SIDE_VARIANTS: int = 4

## The unit rock of variant `variant`: about a unit high, standing on y 0, made on first use and shared; `light` the same rock once
## divided (80 triangles, the light detail's) instead of twice (320).
static func mesh(variant: int, light: bool = false) -> Mesh:
	LapSpy_barrier_rocks.lap("barrier_rocks:50")
	var shape: String = "barrier_rocks:%d" % posmod(variant, VARIANTS)
	LapSpy_barrier_rocks.lap("barrier_rocks:51")
	var key: String = shape + (":light" if light else "")
	LapSpy_barrier_rocks.lap("barrier_rocks:52")
	return MaterialLibrary.shapes().built(key, func() -> Mesh: return _make(shape, 1 if light else 2))

## A variant of the side's SIDE_VARIANTS, from `base` (the side's first draw).
static func pick(rng: RandomNumberGenerator, base: int) -> int:
	LapSpy_barrier_rocks.lap("barrier_rocks:56")
	return posmod(base + rng.randi() % SIDE_VARIANTS, VARIANTS)

## The width of variant `variant` (x and z the larger) for each unit of its height.
static func aspect(variant: int) -> float:
	LapSpy_barrier_rocks.lap("barrier_rocks:60")
	var box: AABB = mesh(variant).get_aabb()
	LapSpy_barrier_rocks.lap("barrier_rocks:61")
	return maxf(box.size.x, box.size.z) / maxf(box.size.y, 0.001)

static func material() -> ShaderMaterial:
	LapSpy_barrier_rocks.lap("barrier_rocks:64")
	return RockSkin.shared(BASE)

static func warm_drawn() -> Array[Dictionary]:
	LapSpy_barrier_rocks.lap("barrier_rocks:67")
	var rock := MeshInstance3D.new()
	LapSpy_barrier_rocks.lap("barrier_rocks:68")
	rock.mesh = mesh(0)
	LapSpy_barrier_rocks.lap("barrier_rocks:69")
	rock.material_override = material()
	LapSpy_barrier_rocks.lap("barrier_rocks:70")
	return [{"piece": rock}]

## The rocks of a side, from one end to the other: [{"along", "in" (from the cell line, into the room), "tall", "width", "yaw",
## "variant", "role" ("main", "side", "back", "foot", "slope")}]. `seed` the edge's; `opening` keeps the middle `gap` clear (EXIT_HALF; HIDDEN_HALF at a hidden door);
## `lip` lower rocks on a drop's top; `slope` a boulder slope; `light` the light detail.
static func plan(seed: int, opening: bool, lip: bool = false, slope: bool = false, light: bool = false, gap: float = EXIT_HALF) -> Array[Dictionary]:
	LapSpy_barrier_rocks.lap("barrier_rocks:76")
	var rng := RandomNumberGenerator.new()
	LapSpy_barrier_rocks.lap("barrier_rocks:77")
	rng.seed = seed
	LapSpy_barrier_rocks.lap("barrier_rocks:78")
	var out: Array[Dictionary] = []
	LapSpy_barrier_rocks.lap("barrier_rocks:79")
	if slope:
		LapSpy_barrier_rocks.lap("barrier_rocks:80")
		_slope(out, rng, opening, light, rng.randi() % VARIANTS, gap)
		LapSpy_barrier_rocks.lap("barrier_rocks:81")
		return _clear_of_exit(out, gap) if opening else out
	LapSpy_barrier_rocks.lap("barrier_rocks:82")
	var tall_range: Vector2 = LIP_TALL if lip else MAIN_TALL
	LapSpy_barrier_rocks.lap("barrier_rocks:83")
	var phase: float = rng.randf_range(0.0, TAU)
	LapSpy_barrier_rocks.lap("barrier_rocks:84")
	var at: float = -HALF - rng.randf_range(0.0, 0.8)
	LapSpy_barrier_rocks.lap("barrier_rocks:85")
	var zig: float = -1.0 if rng.randf() < 0.5 else 1.0
	LapSpy_barrier_rocks.lap("barrier_rocks:86")
	var base: int = rng.randi() % VARIANTS
	LapSpy_barrier_rocks.lap("barrier_rocks:87")
	while at < HALF + 0.5:
		LapSpy_barrier_rocks.lap("barrier_rocks:88")
		var tall: float = rng.randf_range(tall_range.x, tall_range.y)
		LapSpy_barrier_rocks.lap("barrier_rocks:89")
		var variant: int = pick(rng, base)
		LapSpy_barrier_rocks.lap("barrier_rocks:90")
		var width: float = tall * aspect(variant)
		LapSpy_barrier_rocks.lap("barrier_rocks:91")
		var centre: float = at + width * 0.5
		# the flanks of an exit stand taller
		LapSpy_barrier_rocks.lap("barrier_rocks:93")
		if opening and absf(centre) < gap + width:
			LapSpy_barrier_rocks.lap("barrier_rocks:94")
			tall *= FLANK
			LapSpy_barrier_rocks.lap("barrier_rocks:95")
			width *= FLANK
		# the exit's gap: a cluster that would stand in it stands at the edge it began on (the barrier runs up to the gap)
		LapSpy_barrier_rocks.lap("barrier_rocks:97")
		var jump: bool = false
		LapSpy_barrier_rocks.lap("barrier_rocks:98")
		if opening and absf(centre) < gap_edge(gap, width):
			LapSpy_barrier_rocks.lap("barrier_rocks:99")
			jump = at < 0.0
			LapSpy_barrier_rocks.lap("barrier_rocks:100")
			centre = gap_edge(gap, width) * (-1.0 if jump else 1.0)
		# the line wanders over the room the rock leaves (its middle off the line, its inner edge short of EDGE_MOST): two waves,
		# each cluster stepping in or out of the last, never a ruler's offset
		LapSpy_barrier_rocks.lap("barrier_rocks:103")
		var wave: float = sin(centre * 0.55 + phase) * 0.6 + sin(centre * 1.3 + phase * 2.1) * 0.4
		LapSpy_barrier_rocks.lap("barrier_rocks:104")
		zig = -zig
		LapSpy_barrier_rocks.lap("barrier_rocks:105")
		var deepest: float = maxf(EDGE_MOST - width * 0.5, MIDDLE_LEAST + 0.6)
		LapSpy_barrier_rocks.lap("barrier_rocks:106")
		var depth: float = lerpf(MIDDLE_LEAST, deepest, clampf(0.5 + 0.2 * wave + zig * rng.randf_range(0.2, 0.3), 0.0, 1.0))
		LapSpy_barrier_rocks.lap("barrier_rocks:107")
		cluster(out, rng, centre, depth, tall, variant, width, light, base)
		# the next cluster begins before this one's big rock ends: no gap
		LapSpy_barrier_rocks.lap("barrier_rocks:109")
		at = gap_edge(gap, 0.0) if jump else centre + width * rng.randf_range(0.3, 0.45)
	LapSpy_barrier_rocks.lap("barrier_rocks:110")
	return _clear_of_exit(out, gap) if opening else out

## The most stones a rim the land closes keeps (rim_stones()), how far in from the cell line they lie (least, most), how high, and
## how far apart along the side two of them keep at least (spread, never a row).
const RIM_MOST: int = 3
const RIM_IN := Vector2(2.6, 5.0)
const RIM_TALL := Vector2(0.3, 0.7)
const RIM_APART: float = 2.5

## The few stones on a rim the land closes itself (RoomBorders.rim_rule(); the user, 2026-10-25: rock lines "on the edge of a cliff or
## high hill"): none to RIM_MOST (light: one at most), each off the line (RIM_IN), low (RIM_TALL), lying where it fell (`role`
## "foot": no shadow), along the side at random and RIM_APART apart, so they never make a row. Same dictionaries as plan().
static func rim_stones(seed: int, light: bool = false) -> Array[Dictionary]:
	LapSpy_barrier_rocks.lap("barrier_rocks:123")
	var rng := RandomNumberGenerator.new()
	LapSpy_barrier_rocks.lap("barrier_rocks:124")
	rng.seed = seed
	LapSpy_barrier_rocks.lap("barrier_rocks:125")
	var out: Array[Dictionary] = []
	LapSpy_barrier_rocks.lap("barrier_rocks:126")
	var base: int = rng.randi() % VARIANTS
	LapSpy_barrier_rocks.lap("barrier_rocks:127")
	var count: int = rng.randi_range(0, 1 if light else RIM_MOST)
	LapSpy_barrier_rocks.lap("barrier_rocks:128")
	for k: int in range(count):
		LapSpy_barrier_rocks.lap("barrier_rocks:129")
		var along: float = rng.randf_range(-HALF + 1.0, HALF - 1.0)
		LapSpy_barrier_rocks.lap("barrier_rocks:130")
		var tall: float = rng.randf_range(RIM_TALL.x, RIM_TALL.y)
		LapSpy_barrier_rocks.lap("barrier_rocks:131")
		var variant: int = pick(rng, base)
		LapSpy_barrier_rocks.lap("barrier_rocks:132")
		var depth: float = rng.randf_range(RIM_IN.x, RIM_IN.y)
		LapSpy_barrier_rocks.lap("barrier_rocks:133")
		var yaw: float = rng.randf_range(0.0, TAU)
		LapSpy_barrier_rocks.lap("barrier_rocks:134")
		var near: bool = false
		LapSpy_barrier_rocks.lap("barrier_rocks:135")
		for stone: Dictionary in out:
			LapSpy_barrier_rocks.lap("barrier_rocks:136")
			near = near or absf(float(stone["along"]) - along) < RIM_APART
		LapSpy_barrier_rocks.lap("barrier_rocks:137")
		if near:
			LapSpy_barrier_rocks.lap("barrier_rocks:138")
			continue
		LapSpy_barrier_rocks.lap("barrier_rocks:139")
		out.append({"along": along, "in": depth, "tall": tall, "width": tall * aspect(variant), "yaw": yaw, "variant": variant,
			"role": "foot"})
	LapSpy_barrier_rocks.lap("barrier_rocks:141")
	return out

## The least distance from the side's middle a rock `width` wide stands at an exit of half gap `gap`: its middle past the gap, its
## flank past EXIT_KEEP.
static func gap_edge(gap: float, width: float) -> float:
	LapSpy_barrier_rocks.lap("barrier_rocks:146")
	return maxf(gap, EXIT_KEEP + width * 0.5) + 0.01

## `rocks` without those standing in an exit's gap: a middle within `gap` (EXIT_HALF; HIDDEN_HALF at a hidden door) or a flank within EXIT_KEEP of the side's middle.
static func _clear_of_exit(rocks: Array[Dictionary], gap: float) -> Array[Dictionary]:
	LapSpy_barrier_rocks.lap("barrier_rocks:150")
	return rocks.filter(func(rock: Dictionary) -> bool: return absf(float(rock["along"])) >= gap \
		and absf(float(rock["along"])) - float(rock["width"]) * 0.5 >= EXIT_KEEP)

## One cluster into `out`: the big rock (`tall`, `variant`, `width`) at `centre` along and `depth` in, one or two lower rocks leaning on
## its flanks, a bulky one behind it toward the side and (Full) a stone or two at its foot toward the room. `base` the side's variants
## (pick()).
static func cluster(out: Array[Dictionary], rng: RandomNumberGenerator, centre: float, depth: float, tall: float, variant: int,
		width: float, light: bool, base: int) -> void:
	LapSpy_barrier_rocks.lap("barrier_rocks:158")
	out.append(_rock(centre, depth, tall, width, rng, variant, "main"))
	# one or two lower rocks leaning on its flanks, overlapping it by a fifth to two fifths of their width
	LapSpy_barrier_rocks.lap("barrier_rocks:160")
	var sides: int = 1 if light else rng.randi_range(1, 2)
	LapSpy_barrier_rocks.lap("barrier_rocks:161")
	var first_way: float = -1.0 if rng.randf() < 0.5 else 1.0
	LapSpy_barrier_rocks.lap("barrier_rocks:162")
	for k: int in range(sides):
		LapSpy_barrier_rocks.lap("barrier_rocks:163")
		var way: float = first_way * (1.0 if k == 0 else -1.0)
		LapSpy_barrier_rocks.lap("barrier_rocks:164")
		var t2: float = tall * rng.randf_range(0.5, 0.75)
		LapSpy_barrier_rocks.lap("barrier_rocks:165")
		var v2: int = pick(rng, base)
		LapSpy_barrier_rocks.lap("barrier_rocks:166")
		var w2: float = t2 * aspect(v2)
		LapSpy_barrier_rocks.lap("barrier_rocks:167")
		var reach: float = width * 0.5 + w2 * (0.5 - rng.randf_range(0.2, 0.4))
		LapSpy_barrier_rocks.lap("barrier_rocks:168")
		out.append(_rock(centre + way * reach, depth + rng.randf_range(-0.7, 0.5), t2, w2, rng, v2, "side"))
	# a bulky one behind, toward the side (the mass reaching back)
	LapSpy_barrier_rocks.lap("barrier_rocks:170")
	var t3: float = tall * rng.randf_range(0.8, 1.1)
	LapSpy_barrier_rocks.lap("barrier_rocks:171")
	var v3: int = pick(rng, base)
	LapSpy_barrier_rocks.lap("barrier_rocks:172")
	out.append(_rock(centre + rng.randf_range(-0.3, 0.3) * width, depth - rng.randf_range(0.9, 1.5), t3, t3 * aspect(v3),
		rng, v3, "back"))
	# a stone or two wedged at its foot, toward the room
	LapSpy_barrier_rocks.lap("barrier_rocks:175")
	if not light:
		LapSpy_barrier_rocks.lap("barrier_rocks:176")
		for k: int in range(rng.randi_range(0, 3 - sides)):
			LapSpy_barrier_rocks.lap("barrier_rocks:177")
			var t4: float = rng.randf_range(0.5, 0.9)
			LapSpy_barrier_rocks.lap("barrier_rocks:178")
			var v4: int = pick(rng, base)
			LapSpy_barrier_rocks.lap("barrier_rocks:179")
			out.append(_rock(centre + rng.randf_range(-0.5, 0.5) * width, depth + width * 0.45 + rng.randf_range(0.1, 0.5), t4,
				t4 * aspect(v4), rng, v4, "foot"))

## A boulder slope: rows of rock rising in size toward the side, each row's rocks touching, the rows staggered.
static func _slope(out: Array[Dictionary], rng: RandomNumberGenerator, opening: bool, light: bool, base: int, gap: float) -> void:
	# (depth from the cell line, tall least, tall most) a row, the far row biggest
	LapSpy_barrier_rocks.lap("barrier_rocks:185")
	var rows: Array[Vector3] = [Vector3(1.6, 2.4, 3.2), Vector3(3.2, 1.3, 2.0)]
	LapSpy_barrier_rocks.lap("barrier_rocks:186")
	if not light:
		LapSpy_barrier_rocks.lap("barrier_rocks:187")
		rows.append(Vector3(4.5, 0.6, 1.1))
	LapSpy_barrier_rocks.lap("barrier_rocks:188")
	for row: Vector3 in rows:
		LapSpy_barrier_rocks.lap("barrier_rocks:189")
		var at: float = -HALF - rng.randf_range(0.0, 1.0)
		LapSpy_barrier_rocks.lap("barrier_rocks:190")
		while at < HALF + 0.5:
			LapSpy_barrier_rocks.lap("barrier_rocks:191")
			var tall: float = rng.randf_range(row.y, row.z)
			LapSpy_barrier_rocks.lap("barrier_rocks:192")
			var variant: int = pick(rng, base)
			LapSpy_barrier_rocks.lap("barrier_rocks:193")
			var width: float = tall * aspect(variant)
			LapSpy_barrier_rocks.lap("barrier_rocks:194")
			var centre: float = at + width * 0.5
			LapSpy_barrier_rocks.lap("barrier_rocks:195")
			var jump: bool = false
			LapSpy_barrier_rocks.lap("barrier_rocks:196")
			if opening and absf(centre) < gap_edge(gap, width):
				LapSpy_barrier_rocks.lap("barrier_rocks:197")
				jump = at < 0.0
				LapSpy_barrier_rocks.lap("barrier_rocks:198")
				centre = gap_edge(gap, width) * (-1.0 if jump else 1.0)
			LapSpy_barrier_rocks.lap("barrier_rocks:199")
			out.append(_rock(centre, row.x + rng.randf_range(-0.6, 0.6) + sin(centre * 0.7 + row.x) * 0.4, tall, width, rng, variant,
				"slope"))
			LapSpy_barrier_rocks.lap("barrier_rocks:201")
			at = gap_edge(gap, 0.0) if jump else centre + width * rng.randf_range(0.35, 0.5)

static func _rock(along: float, depth: float, tall: float, width: float, rng: RandomNumberGenerator, variant: int,
		role: String) -> Dictionary:
	# its middle off the line, its inner edge short of the walkable middle
	LapSpy_barrier_rocks.lap("barrier_rocks:206")
	depth = clampf(depth, MIDDLE_LEAST, maxf(EDGE_MOST - width * 0.5, MIDDLE_LEAST + 0.6))
	LapSpy_barrier_rocks.lap("barrier_rocks:207")
	return {"along": along, "in": depth, "tall": tall, "width": width, "yaw": rng.randf_range(0.0, TAU), "variant": variant,
		"role": role}

## The unit rock (`shape` its seed): an icosphere divided `depth` times, chipped by a few flat cuts, squashed and stretched by its seed, its top cut by a
## tilted bedding plane and its foot by the ground's, normalised to a unit's height on y 0; flat facets.
static func _make(shape: String, depth: int) -> Mesh:
	LapSpy_barrier_rocks.lap("barrier_rocks:213")
	var key: String = shape
	LapSpy_barrier_rocks.lap("barrier_rocks:214")
	var rng := RandomNumberGenerator.new()
	LapSpy_barrier_rocks.lap("barrier_rocks:215")
	rng.seed = key.hash()
	LapSpy_barrier_rocks.lap("barrier_rocks:216")
	var points: PackedVector3Array = []
	LapSpy_barrier_rocks.lap("barrier_rocks:217")
	var faces: PackedInt32Array = []
	LapSpy_barrier_rocks.lap("barrier_rocks:218")
	icosphere(points, faces, depth)
	LapSpy_barrier_rocks.lap("barrier_rocks:219")
	var stretch := Vector3(rng.randf_range(0.95, 1.15), rng.randf_range(1.0, 1.25), rng.randf_range(0.8, 1.0))
	LapSpy_barrier_rocks.lap("barrier_rocks:220")
	var chips: Array[Vector4] = []
	LapSpy_barrier_rocks.lap("barrier_rocks:221")
	for k: int in range(rng.randi_range(9, 13)):
		LapSpy_barrier_rocks.lap("barrier_rocks:222")
		var aim := Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-0.4, 1.0), rng.randf_range(-1.0, 1.0)).normalized()
		LapSpy_barrier_rocks.lap("barrier_rocks:223")
		chips.append(Vector4(aim.x, aim.y, aim.z, rng.randf_range(0.62, 0.86)))
	LapSpy_barrier_rocks.lap("barrier_rocks:224")
	var top := Vector3(rng.randf_range(-0.25, 0.25), 1.0, rng.randf_range(-0.25, 0.25)).normalized()
	LapSpy_barrier_rocks.lap("barrier_rocks:225")
	var top_at: float = rng.randf_range(0.55, 0.8)
	LapSpy_barrier_rocks.lap("barrier_rocks:226")
	for i: int in range(points.size()):
		LapSpy_barrier_rocks.lap("barrier_rocks:227")
		var p: Vector3 = points[i]
		LapSpy_barrier_rocks.lap("barrier_rocks:228")
		var lump: float = 1.0 + 0.08 * sin(p.x * 5.1 + p.z * 3.7 + float(key.hash() % 13)) + 0.06 * sin(p.y * 7.3 - p.x * 4.1)
		LapSpy_barrier_rocks.lap("barrier_rocks:229")
		p *= lump
		# a chip: no point past the cut's plane (a flat facet where the rock broke)
		LapSpy_barrier_rocks.lap("barrier_rocks:231")
		for chip: Vector4 in chips:
			LapSpy_barrier_rocks.lap("barrier_rocks:232")
			var n := Vector3(chip.x, chip.y, chip.z)
			LapSpy_barrier_rocks.lap("barrier_rocks:233")
			var over: float = p.dot(n) - chip.w
			LapSpy_barrier_rocks.lap("barrier_rocks:234")
			if over > 0.0:
				LapSpy_barrier_rocks.lap("barrier_rocks:235")
				p -= n * over
		LapSpy_barrier_rocks.lap("barrier_rocks:236")
		var over_top: float = p.dot(top) - top_at
		LapSpy_barrier_rocks.lap("barrier_rocks:237")
		if over_top > 0.0:
			LapSpy_barrier_rocks.lap("barrier_rocks:238")
			p -= top * over_top
		LapSpy_barrier_rocks.lap("barrier_rocks:239")
		p.y = maxf(p.y, -0.75)
		LapSpy_barrier_rocks.lap("barrier_rocks:240")
		points[i] = p * stretch
	LapSpy_barrier_rocks.lap("barrier_rocks:241")
	var low := Vector3(INF, INF, INF)
	LapSpy_barrier_rocks.lap("barrier_rocks:242")
	var high := Vector3(-INF, -INF, -INF)
	LapSpy_barrier_rocks.lap("barrier_rocks:243")
	for p: Vector3 in points:
		LapSpy_barrier_rocks.lap("barrier_rocks:244")
		low = low.min(p)
		LapSpy_barrier_rocks.lap("barrier_rocks:245")
		high = high.max(p)
	LapSpy_barrier_rocks.lap("barrier_rocks:246")
	var size: float = maxf(high.y - low.y, 0.001)
	LapSpy_barrier_rocks.lap("barrier_rocks:247")
	var middle := Vector3((low.x + high.x) * 0.5, low.y, (low.z + high.z) * 0.5)
	LapSpy_barrier_rocks.lap("barrier_rocks:248")
	var tool := SurfaceTool.new()
	LapSpy_barrier_rocks.lap("barrier_rocks:249")
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_barrier_rocks.lap("barrier_rocks:250")
	tool.set_smooth_group(-1)
	LapSpy_barrier_rocks.lap("barrier_rocks:251")
	for f: int in range(0, faces.size(), 3):
		LapSpy_barrier_rocks.lap("barrier_rocks:252")
		for c: int in [faces[f], faces[f + 2], faces[f + 1]]:
			LapSpy_barrier_rocks.lap("barrier_rocks:253")
			var q: Vector3 = (points[c] - middle) / size
			LapSpy_barrier_rocks.lap("barrier_rocks:254")
			tool.set_uv(Vector2(q.x, q.z))
			LapSpy_barrier_rocks.lap("barrier_rocks:255")
			tool.add_vertex(q)
	LapSpy_barrier_rocks.lap("barrier_rocks:256")
	tool.generate_normals()
	LapSpy_barrier_rocks.lap("barrier_rocks:257")
	tool.set_material(MaterialLibrary.standard(Color.WHITE))
	LapSpy_barrier_rocks.lap("barrier_rocks:258")
	return GpuReadback.made(tool)

## An icosphere of radius 1 divided `depth` times, into `points` and `faces` (three indices a face, counter-clockwise outward).
static func icosphere(points: PackedVector3Array, faces: PackedInt32Array, depth: int) -> void:
	LapSpy_barrier_rocks.lap("barrier_rocks:262")
	var t: float = (1.0 + sqrt(5.0)) * 0.5
	LapSpy_barrier_rocks.lap("barrier_rocks:263")
	for p: Vector3 in [Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0), Vector3(0, -1, t), Vector3(0, 1, t),
			Vector3(0, -1, -t), Vector3(0, 1, -t), Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1)]:
		LapSpy_barrier_rocks.lap("barrier_rocks:265")
		points.append(p.normalized())
	LapSpy_barrier_rocks.lap("barrier_rocks:266")
	faces.append_array([0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11, 1, 5, 9, 5, 11, 4, 11, 10, 2, 10, 7, 6, 7, 1, 8,
		3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9, 4, 9, 5, 2, 4, 11, 6, 2, 10, 8, 6, 7, 9, 8, 1])
	LapSpy_barrier_rocks.lap("barrier_rocks:268")
	for d: int in range(depth):
		LapSpy_barrier_rocks.lap("barrier_rocks:269")
		var halves: Dictionary[int, int] = {}
		LapSpy_barrier_rocks.lap("barrier_rocks:270")
		var next: PackedInt32Array = []
		LapSpy_barrier_rocks.lap("barrier_rocks:271")
		for f: int in range(0, faces.size(), 3):
			LapSpy_barrier_rocks.lap("barrier_rocks:272")
			var a: int = faces[f]
			LapSpy_barrier_rocks.lap("barrier_rocks:273")
			var b: int = faces[f + 1]
			LapSpy_barrier_rocks.lap("barrier_rocks:274")
			var c: int = faces[f + 2]
			LapSpy_barrier_rocks.lap("barrier_rocks:275")
			var ab: int = _half(points, halves, a, b)
			LapSpy_barrier_rocks.lap("barrier_rocks:276")
			var bc: int = _half(points, halves, b, c)
			LapSpy_barrier_rocks.lap("barrier_rocks:277")
			var ca: int = _half(points, halves, c, a)
			LapSpy_barrier_rocks.lap("barrier_rocks:278")
			next.append_array([a, ab, ca, b, bc, ab, c, ca, bc, ab, bc, ca])
		LapSpy_barrier_rocks.lap("barrier_rocks:279")
		faces.clear()
		LapSpy_barrier_rocks.lap("barrier_rocks:280")
		faces.append_array(next)

static func _half(points: PackedVector3Array, halves: Dictionary[int, int], a: int, b: int) -> int:
	LapSpy_barrier_rocks.lap("barrier_rocks:283")
	var key: int = mini(a, b) * 100000 + maxi(a, b)
	LapSpy_barrier_rocks.lap("barrier_rocks:284")
	if halves.has(key):
		LapSpy_barrier_rocks.lap("barrier_rocks:285")
		return halves[key]
	LapSpy_barrier_rocks.lap("barrier_rocks:286")
	points.append(((points[a] + points[b]) * 0.5).normalized())
	LapSpy_barrier_rocks.lap("barrier_rocks:287")
	halves[key] = points.size() - 1
	LapSpy_barrier_rocks.lap("barrier_rocks:288")
	return points.size() - 1
