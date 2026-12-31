class_name SideDressing
extends RefCounted
const LapSpy_side_dressing = preload("res://tools/lap_spy.gd")

static func dress(groups: Dictionary[String, Array], site: DressingSite) -> void:
	LapSpy_side_dressing.lap("side_dressing:5")
	if site.side.edge == null:
		LapSpy_side_dressing.lap("side_dressing:6")
		return
	LapSpy_side_dressing.lap("side_dressing:7")
	var edge_rng := RandomNumberGenerator.new()
	LapSpy_side_dressing.lap("side_dressing:8")
	edge_rng.seed = (site.key + ":side-edge-v1").hash()
	LapSpy_side_dressing.lap("side_dressing:9")
	if site.side.edge.band:
		LapSpy_side_dressing.lap("side_dressing:10")
		edge_band(groups, site, edge_rng)
	LapSpy_side_dressing.lap("side_dressing:11")
	if site.stand.is_empty() and site.side.edge.facing != 0 and site.terrain in SPILL_TERRAINS:
		LapSpy_side_dressing.lap("side_dressing:12")
		spill(groups, site, edge_rng)

class Wood:
	var gaps: Array[PackedVector2Array] = []
	var closed: Array[int] = []
	var spill_kinds: Dictionary = {}
	var edge: SideFalloff.Room = null
	var light: bool = false

	func in_gap(kind: String, point: Vector3) -> bool:
		if gaps.is_empty() or not SideDressing.thins(kind, light):
			return false
		var reach: float = GAP_TREE if NatureKit.is_tree(kind, light) or kind.begins_with("tree") else GAP_LOW
		var at := Vector2(point.x, point.z)
		var tree: bool = reach == GAP_TREE
		for gap: PackedVector2Array in gaps:
			var near: Vector2 = Geometry2D.get_closest_point_to_segment(at, gap[0], gap[1])
			var gone: float = reach
			if tree and gap[0].distance_to(near) >= OUTER_FROM * gap[0].distance_to(gap[1]) \
					and ValueHash.cell(roundi(point.x * 100.0), roundi(point.z * 100.0), 30617) < OUTER_TREES:
				gone = GAP_TREE_OUTER
			if near.distance_to(at) < gone:
				return true
		return false

	func keeps(kind: String, point: Vector3) -> bool:
		if in_gap(kind, point):
			return false
		if edge == null or not edge.band or not SideDressing.thins(kind, light):
			return true
		var at: Array = edge.edge_at(point)
		if float(at[0]) <= 0.0 or SideDressing.band_piece(kind, int(at[1])):
			return true
		var tree: bool = NatureKit.is_tree(kind, light) or kind.begins_with("tree")
		return ValueHash.cell(roundi(point.x * 100.0), roundi(point.z * 100.0), 30616) < SideFalloff.keep(at[0], at[1], tree)

	func spilled(kind: String) -> bool:
		return spill_kinds.has(kind)
const GAP_TREE: float = 1.6
const GAP_LOW: float = 0.9
const OUTER_FROM: float = 0.7
const OUTER_TREES: float = 0.45
const GAP_TREE_OUTER: float = 1.05
const LINING: Vector2i = Vector2i(3, 5)
const LINING_OFF: Vector2 = Vector2(1.0, 1.6)
const GAP_PAST: float = 1.0
const BAND: float = 3.4

static func wood_sides(site: DressingSite) -> void:
	LapSpy_side_dressing.lap("side_dressing:61")
	var open: Array = site.border_open
	LapSpy_side_dressing.lap("side_dressing:62")
	site.side.gaps.clear()
	LapSpy_side_dressing.lap("side_dressing:63")
	site.side.closed.clear()
	LapSpy_side_dressing.lap("side_dressing:64")
	if open.size() != 4:
		LapSpy_side_dressing.lap("side_dressing:65")
		return
	LapSpy_side_dressing.lap("side_dressing:66")
	for side: int in range(4):
		LapSpy_side_dressing.lap("side_dressing:67")
		if not bool(open[side]):
			LapSpy_side_dressing.lap("side_dressing:68")
			site.side.closed.append(side)
			LapSpy_side_dressing.lap("side_dressing:69")
			continue
		LapSpy_side_dressing.lap("side_dressing:70")
		var normal: Vector3 = site.normals[side] if side < site.normals.size() else [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK][side]
		LapSpy_side_dressing.lap("side_dressing:71")
		var toward: Vector3 = Vector3.ZERO
		LapSpy_side_dressing.lap("side_dressing:72")
		if side < site.sides.size():
			LapSpy_side_dressing.lap("side_dressing:73")
			toward = site.sides[side].get("toward", Vector3.ZERO)
		LapSpy_side_dressing.lap("side_dressing:74")
		var door: Vector3 = normal * (Grid.SIZE * 0.5 + GAP_PAST) + Vector3(toward.x, 0.0, toward.z)
		LapSpy_side_dressing.lap("side_dressing:75")
		site.side.gaps.append(PackedVector2Array([Vector2.ZERO, Vector2(door.x, door.z)]))

static func closed_spots(site: DressingSite, rng: RandomNumberGenerator) -> Array[Vector3]:
	LapSpy_side_dressing.lap("side_dressing:78")
	var spots: Array[Vector3] = []
	LapSpy_side_dressing.lap("side_dressing:79")
	for side: int in site.side.closed:
		LapSpy_side_dressing.lap("side_dressing:80")
		var normal: Vector3 = [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK][side]
		LapSpy_side_dressing.lap("side_dressing:81")
		var along := Vector3(-normal.z, 0.0, normal.x)
		LapSpy_side_dressing.lap("side_dressing:82")
		for depth: float in [5.3, 7.1]:
			LapSpy_side_dressing.lap("side_dressing:83")
			for step: float in [-2.2, -0.7, 0.8, 2.3]:
				LapSpy_side_dressing.lap("side_dressing:84")
				if rng.randf() >= 0.14:
					LapSpy_side_dressing.lap("side_dressing:85")
					spots.append(normal * (depth + rng.randf_range(-0.4, 0.4)) + along * (step + rng.randf_range(-0.4, 0.4)))
	LapSpy_side_dressing.lap("side_dressing:86")
	return spots

static func band(groups: Dictionary[String, Array], site: DressingSite, rng: RandomNumberGenerator, trunks: Vector2i, stand: Callable,
		under: Array) -> void:
	LapSpy_side_dressing.lap("side_dressing:90")
	lining(groups, site, rng, under)
	LapSpy_side_dressing.lap("side_dressing:91")
	for side: int in site.side.closed:
		LapSpy_side_dressing.lap("side_dressing:92")
		var normal: Vector3 = [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK][side]
		LapSpy_side_dressing.lap("side_dressing:93")
		var along := Vector3(-normal.z, 0.0, normal.x)
		LapSpy_side_dressing.lap("side_dressing:94")
		var count: int = rng.randi_range(trunks.x, trunks.y)
		LapSpy_side_dressing.lap("side_dressing:95")
		for i: int in range(count):
			LapSpy_side_dressing.lap("side_dressing:96")
			var t: float = lerpf(-4.6, 4.6, (float(i) + rng.randf_range(0.2, 0.8)) / float(count))
			LapSpy_side_dressing.lap("side_dressing:97")
			var point: Vector3 = normal * (Grid.SIZE * 0.5 - rng.randf_range(0.9, BAND - 0.6)) + along * t
			LapSpy_side_dressing.lap("side_dressing:98")
			if not KeptClear.in_wells(site.wells, point, 0.6):
				LapSpy_side_dressing.lap("side_dressing:99")
				stand.call(point)
		LapSpy_side_dressing.lap("side_dressing:100")
		var centre: Vector3 = normal * (Grid.SIZE * 0.5 - rng.randf_range(1.6, BAND)) + along * rng.randf_range(-3.5, 3.5)
		LapSpy_side_dressing.lap("side_dressing:101")
		TerrainPlacing.thicket(groups, site, rng, centre, 2.6, rng.randi_range(4, 6), under, 0.75)
		LapSpy_side_dressing.lap("side_dressing:102")
		var log_at: Vector3 = normal * (Grid.SIZE * 0.5 - rng.randf_range(1.8, BAND)) + along * rng.randf_range(-3.5, 3.5)
		LapSpy_side_dressing.lap("side_dressing:103")
		TerrainPlacing.strew(groups, site, "log" if rng.randf() < 0.6 else "log_small", log_at, rng.randf_range(2.0, 3.0),
			atan2(along.x, along.z) + rng.randf_range(-0.35, 0.35))

static func lining(groups: Dictionary[String, Array], site: DressingSite, rng: RandomNumberGenerator, under: Array) -> void:
	LapSpy_side_dressing.lap("side_dressing:107")
	if under.is_empty():
		LapSpy_side_dressing.lap("side_dressing:108")
		return
	LapSpy_side_dressing.lap("side_dressing:109")
	for gap: PackedVector2Array in site.side.gaps:
		LapSpy_side_dressing.lap("side_dressing:110")
		var line: Vector2 = gap[1] - gap[0]
		LapSpy_side_dressing.lap("side_dressing:111")
		if line.length() < 0.5:
			LapSpy_side_dressing.lap("side_dressing:112")
			continue
		LapSpy_side_dressing.lap("side_dressing:113")
		var across := Vector2(-line.y, line.x).normalized()
		LapSpy_side_dressing.lap("side_dressing:114")
		for i: int in range(rng.randi_range(LINING.x, LINING.y)):
			LapSpy_side_dressing.lap("side_dressing:115")
			var at: Vector2 = gap[0] + line * rng.randf_range(0.25, 0.95) + across * rng.randf_range(LINING_OFF.x, LINING_OFF.y) * (1.0 if rng.randf() < 0.5 else -1.0)
			LapSpy_side_dressing.lap("side_dressing:116")
			var point := Vector3(at.x, 0.0, at.y)
			LapSpy_side_dressing.lap("side_dressing:117")
			if absf(point.x) > 7.6 or absf(point.z) > 7.6 or KeptClear.in_wells(site.wells, point, 0.3):
				LapSpy_side_dressing.lap("side_dressing:118")
				continue
			LapSpy_side_dressing.lap("side_dressing:119")
			TerrainPlacing.plant(groups, site, str(under[rng.randi() % under.size()]), point, rng.randf_range(0.5, 0.8), rng.randf_range(0.0, TAU))

const SPILL_TERRAINS: Array[String] = ["FIELD", "HILLS"]
const SPILL_TREES := Vector2i(0, 2)
const SPILL_BUSHES := Vector2i(1, 2)
const SPILL_DEPTH := Vector2(0.4, 3.2)
const EDGE_DRAWS: int = 120
const BAND_PIECES: Array = [["tufts", 0.34, 0.34], ["tufts", 0.34, 0.34], ["brush", 0.7, 0.1], ["reeds", 1.6, 1.0]]

static func thins(kind: String, light: bool) -> bool:
	LapSpy_side_dressing.lap("side_dressing:129")
	return not NatureKit.is_rock(kind, light) and not kind in NatureKit.UNDERGROWTH["tufts"] and not kind in NatureKit.UNDERGROWTH["stones"]

static func band_piece(kind: String, edge: int) -> bool:
	LapSpy_side_dressing.lap("side_dressing:132")
	var piece: Array = BAND_PIECES[clampi(edge, 0, BAND_PIECES.size() - 1)]
	LapSpy_side_dressing.lap("side_dressing:133")
	return kind == str(piece[0]) or kind in NatureKit.UNDERGROWTH.get(str(piece[0]), [])

static func edge_band(groups: Dictionary[String, Array], site: DressingSite, rng: RandomNumberGenerator) -> void:
	LapSpy_side_dressing.lap("side_dressing:136")
	for i: int in range(EDGE_DRAWS):
		LapSpy_side_dressing.lap("side_dressing:137")
		var point := Vector3(rng.randf_range(-7.6, 7.6), 0.0, rng.randf_range(-7.6, 7.6))
		LapSpy_side_dressing.lap("side_dressing:138")
		var edge: Array = site.side.edge.edge_at(point)
		LapSpy_side_dressing.lap("side_dressing:139")
		var piece: Array = BAND_PIECES[clampi(int(edge[1]), 0, BAND_PIECES.size() - 1)]
		LapSpy_side_dressing.lap("side_dressing:140")
		if rng.randf() >= float(edge[0]) * float(piece[2]) or KeptClear.in_wells(site.wells, point, 0.3):
			LapSpy_side_dressing.lap("side_dressing:141")
			continue
		LapSpy_side_dressing.lap("side_dressing:142")
		var pool: Array = NatureKit.UNDERGROWTH.get(str(piece[0]), [piece[0]])
		LapSpy_side_dressing.lap("side_dressing:143")
		var kind: String = str(pool[rng.randi() % pool.size()])
		LapSpy_side_dressing.lap("side_dressing:144")
		var tall: float = float(piece[1]) * rng.randf_range(0.7, 1.3)
		LapSpy_side_dressing.lap("side_dressing:145")
		if str(piece[0]) == "reeds":
			LapSpy_side_dressing.lap("side_dressing:146")
			kind = NatureKit.ordinary_reed(tall, site.light)
		LapSpy_side_dressing.lap("side_dressing:147")
		TerrainPlacing.plant(groups, site, kind, point, tall, rng.randf_range(0.0, TAU))

static func spill(groups: Dictionary[String, Array], site: DressingSite, rng: RandomNumberGenerator) -> void:
	LapSpy_side_dressing.lap("side_dressing:150")
	var trees: Array = NatureKit.trial_trees(site.id, 0, NatureKit.TREES[NatureKit.FOREST_TREES[0]], site.mood, site.region, site.species)
	LapSpy_side_dressing.lap("side_dressing:151")
	var bushes: Array = NatureKit.UNDERGROWTH["shrubs"]
	LapSpy_side_dressing.lap("side_dressing:152")
	for side: int in range(4):
		LapSpy_side_dressing.lap("side_dressing:153")
		if ((site.side.edge.facing >> side) & 1) == 0:
			LapSpy_side_dressing.lap("side_dressing:154")
			continue
		LapSpy_side_dressing.lap("side_dressing:155")
		var count: int = rng.randi_range(SPILL_TREES.x, SPILL_TREES.y)
		LapSpy_side_dressing.lap("side_dressing:156")
		var total: int = count + rng.randi_range(SPILL_BUSHES.x, SPILL_BUSHES.y)
		LapSpy_side_dressing.lap("side_dressing:157")
		var made: int = 0
		LapSpy_side_dressing.lap("side_dressing:158")
		for draw: int in range(total * 4):
			LapSpy_side_dressing.lap("side_dressing:159")
			var tree: bool = made < count
			LapSpy_side_dressing.lap("side_dressing:160")
			var depth: float = rng.randf_range(SPILL_DEPTH.x, SPILL_DEPTH.y if tree else SPILL_DEPTH.y * 0.7)
			LapSpy_side_dressing.lap("side_dressing:161")
			var along: float = rng.randf_range(-6.5, 6.5)
			LapSpy_side_dressing.lap("side_dressing:162")
			var point: Vector3 = [Vector3(-8.0 + depth, 0.0, along), Vector3(along, 0.0, -8.0 + depth), Vector3(8.0 - depth, 0.0, along),
				Vector3(along, 0.0, 8.0 - depth)][side]
			LapSpy_side_dressing.lap("side_dressing:164")
			if KeptClear.in_wells(site.wells, point, 0.6):
				LapSpy_side_dressing.lap("side_dressing:165")
				continue
			LapSpy_side_dressing.lap("side_dressing:166")
			if tree:
				LapSpy_side_dressing.lap("side_dressing:167")
				var kind: String = str(trees[rng.randi() % trees.size()])
				LapSpy_side_dressing.lap("side_dressing:168")
				var scale: float = NatureKit.scale_for(kind, TreeHeights.draw("room_spill", rng) * NatureKit.trial_height(kind), site.light)
				LapSpy_side_dressing.lap("side_dressing:169")
				if not groups.has(kind):
					LapSpy_side_dressing.lap("side_dressing:170")
					site.side.spill_kinds[kind] = true
				LapSpy_side_dressing.lap("side_dressing:171")
				if TerrainPlacing.add(groups, site, kind, point, Vector3.ONE * scale, rng.randf_range(0.0, TAU), NatureKit.radius_of(kind, site.light) * scale):
					LapSpy_side_dressing.lap("side_dressing:172")
					made += 1
			else:
				LapSpy_side_dressing.lap("side_dressing:174")
				var bush: String = str(bushes[rng.randi() % bushes.size()])
				LapSpy_side_dressing.lap("side_dressing:175")
				if not groups.has(bush):
					LapSpy_side_dressing.lap("side_dressing:176")
					site.side.spill_kinds[bush] = true
				LapSpy_side_dressing.lap("side_dressing:177")
				TerrainPlacing.plant(groups, site, bush, point, 0.75 * rng.randf_range(0.7, 1.3), rng.randf_range(0.0, TAU))
				LapSpy_side_dressing.lap("side_dressing:178")
				made += 1
			LapSpy_side_dressing.lap("side_dressing:179")
			if made >= total:
				LapSpy_side_dressing.lap("side_dressing:180")
				break
