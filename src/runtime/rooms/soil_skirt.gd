class_name SoilSkirt
extends RefCounted
const LapSpy_soil_skirt = preload("res://tools/lap_spy.gd")


const NAME: String = "SoilSkirt"
const EPSILON: float = 0.08
const FOOT: float = 0.5
const STEP: float = 0.5
const PROBE: float = 0.05
const MARCH: float = 0.25
const MARCH_MOST: float = 6.5
const EARTH := Color("5e5547")
const ROCK := Color("6c6962")
const TINT_DEPTH: float = 0.35
const ROCK_DEPTH: float = 2.5
const DRAWN: int = 0
const BY_LAND: int = 1
const BY_CLIFF: int = 2

const READ_PAST: float = 0.25

static func read_by(layout: MapLayout, id: String) -> Array[String]:
	LapSpy_soil_skirt.lap("soil_skirt:23")
	var found: Array[String] = []
	LapSpy_soil_skirt.lap("soil_skirt:24")
	var frame: StringName = layout.frame_of(id)
	LapSpy_soil_skirt.lap("soil_skirt:25")
	var rect: Rect2 = layout.rect_of(id)
	LapSpy_soil_skirt.lap("soil_skirt:26")
	for cell: Vector3i in RectIndex.rect_cells(rect.grow(READ_PAST * 2.0), layout.storey_of(id)):
		LapSpy_soil_skirt.lap("soil_skirt:27")
		for other: Variant in layout.rooms_at(frame, cell):
			LapSpy_soil_skirt.lap("soil_skirt:28")
			var room: String = str(other)
			LapSpy_soil_skirt.lap("soil_skirt:29")
			if room == id or found.has(room):
				LapSpy_soil_skirt.lap("soil_skirt:30")
				continue
			LapSpy_soil_skirt.lap("soil_skirt:31")
			var dims: Vector2 = layout.dims_of(room)
			LapSpy_soil_skirt.lap("soil_skirt:32")
			if layout.rect_of(room).grow(READ_PAST * maxf(dims.x, dims.y)).intersects(rect):
				LapSpy_soil_skirt.lap("soil_skirt:33")
				found.append(room)
	LapSpy_soil_skirt.lap("soil_skirt:34")
	return found

static func build(view: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	LapSpy_soil_skirt.lap("soil_skirt:37")
	if not wanted(view, catalogue):
		LapSpy_soil_skirt.lap("soil_skirt:38")
		return
	LapSpy_soil_skirt.lap("soil_skirt:39")
	var ctx: Dictionary = RoomGroundFrame.soil_context(view)
	LapSpy_soil_skirt.lap("soil_skirt:40")
	if ctx.is_empty():
		LapSpy_soil_skirt.lap("soil_skirt:41")
		ctx = context(view, catalogue, overlay)
	LapSpy_soil_skirt.lap("soil_skirt:42")
	var parent: Node3D = RoomGroundFrame.ground_node(view)
	LapSpy_soil_skirt.lap("soil_skirt:43")
	var job := SkirtJob.new(parent, ctx)
	LapSpy_soil_skirt.lap("soil_skirt:44")
	if RoomPlans.plan(view, job):
		LapSpy_soil_skirt.lap("soil_skirt:45")
		return
	LapSpy_soil_skirt.lap("soil_skirt:46")
	attach(parent, ctx, job.samples(), -1)

static func attach(parent: Node3D, ctx: Dictionary, samples: Array[Dictionary], index: int) -> void:
	LapSpy_soil_skirt.lap("soil_skirt:49")
	if samples.is_empty() or not is_instance_valid(parent):
		LapSpy_soil_skirt.lap("soil_skirt:50")
		return
	LapSpy_soil_skirt.lap("soil_skirt:51")
	var mesh: SkirtMesh = skirt_mesh(ctx, samples)
	LapSpy_soil_skirt.lap("soil_skirt:52")
	if mesh == null:
		LapSpy_soil_skirt.lap("soil_skirt:53")
		return
	LapSpy_soil_skirt.lap("soil_skirt:54")
	var node := MeshInstance3D.new()
	LapSpy_soil_skirt.lap("soil_skirt:55")
	node.name = NAME
	LapSpy_soil_skirt.lap("soil_skirt:56")
	node.mesh = mesh
	LapSpy_soil_skirt.lap("soil_skirt:57")
	node.material_override = MaterialLibrary.standard(Color.WHITE, 1.0, MaterialLibrary.VERTEX_COLOURS)
	LapSpy_soil_skirt.lap("soil_skirt:58")
	DrawReach.none(node)
	LapSpy_soil_skirt.lap("soil_skirt:59")
	parent.add_child(node)
	LapSpy_soil_skirt.lap("soil_skirt:60")
	if index >= 0 and index < parent.get_child_count() - 1:
		LapSpy_soil_skirt.lap("soil_skirt:61")
		parent.move_child(node, index)

static func wanted(view: MapRoomView, catalogue: MapCatalogue) -> bool:
	LapSpy_soil_skirt.lap("soil_skirt:64")
	if view.surfaced:
		LapSpy_soil_skirt.lap("soil_skirt:65")
		return false
	LapSpy_soil_skirt.lap("soil_skirt:66")
	if view.bridge or view.aloft or view.has_meta("aloft") or view.id.is_empty():
		LapSpy_soil_skirt.lap("soil_skirt:67")
		return false
	LapSpy_soil_skirt.lap("soil_skirt:68")
	var layout: MapLayout = catalogue.layout
	LapSpy_soil_skirt.lap("soil_skirt:69")
	if layout.undrawn(view.id):
		LapSpy_soil_skirt.lap("soil_skirt:70")
		return false
	LapSpy_soil_skirt.lap("soil_skirt:71")
	var kind: String = str(layout.elevation_record(view.id).get("kind", ""))
	LapSpy_soil_skirt.lap("soil_skirt:72")
	if kind == "tree":
		LapSpy_soil_skirt.lap("soil_skirt:73")
		return false
	LapSpy_soil_skirt.lap("soil_skirt:74")
	if layout.ground.raise_of(view.id) > ElevationRead.SAME and not kind in ["terrain", "water"]:
		LapSpy_soil_skirt.lap("soil_skirt:75")
		return false
	LapSpy_soil_skirt.lap("soil_skirt:76")
	if not view.miniature:
		LapSpy_soil_skirt.lap("soil_skirt:77")
		return false
	LapSpy_soil_skirt.lap("soil_skirt:78")
	return view.floor_laid

static func context(view: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay) -> Dictionary:
	LapSpy_soil_skirt.lap("soil_skirt:81")
	var layout: MapLayout = catalogue.layout
	LapSpy_soil_skirt.lap("soil_skirt:82")
	var id: String = view.id
	LapSpy_soil_skirt.lap("soil_skirt:83")
	var place: Transform3D = RectIndex.room_transform(layout, id, MapLayout.WORLD, Vector3i.ZERO) * RoomGroundFrame.ground_node(view).transform
	LapSpy_soil_skirt.lap("soil_skirt:84")
	var cell: Vector3i = layout.cell_of(id)
	LapSpy_soil_skirt.lap("soil_skirt:85")
	var by_cell: bool = layout.ground.land_cell(id)
	LapSpy_soil_skirt.lap("soil_skirt:86")
	var spans: Array = view.ground_facts.land_spans if by_cell else [[], [], [], []]
	LapSpy_soil_skirt.lap("soil_skirt:87")
	var cliff: Array = RoomFaces.cliff_facts(view, catalogue) if by_cell and not view.miniature else [Vector4.ZERO, [[], [], [], []], Vector4.ZERO]
	LapSpy_soil_skirt.lap("soil_skirt:88")
	var closed: Array[bool] = [false, false, false, false]
	LapSpy_soil_skirt.lap("soil_skirt:89")
	for side: int in range(4):
		LapSpy_soil_skirt.lap("soil_skirt:90")
		var step: Dictionary = view.side_steps[side] if side < view.side_steps.size() else {}
		LapSpy_soil_skirt.lap("soil_skirt:91")
		var downward: bool = float(step.get("ground", step.get("rise", 0.0))) <= 0.0
		LapSpy_soil_skirt.lap("soil_skirt:92")
		closed[side] = (bool(step.get("face", false)) and downward) or bool(step.get("plinth", false))
	LapSpy_soil_skirt.lap("soil_skirt:93")
	var land_any: bool = false
	LapSpy_soil_skirt.lap("soil_skirt:94")
	for side: int in range(4):
		LapSpy_soil_skirt.lap("soil_skirt:95")
		land_any = land_any or not (spans[side] as Array).is_empty()
	LapSpy_soil_skirt.lap("soil_skirt:96")
	var ctx: Dictionary = {
		"catalogue": catalogue, "overlay": overlay, "layout": layout, "id": id, "frame": layout.frame_of(id),
		"place": place, "cell": cell, "map": Vector2(place.origin.x, place.origin.z),
		"relief": view.ground_facts.relief, "edge": view.ground_facts.land_edge,
		"heights": {}, "spans": spans, "land_any": land_any, "cliff": cliff, "closed": closed,
		"roads": view.ground_facts.road_lines if by_cell else {},
		"tint": skirt_tint(view, catalogue),
		"land": layout.has_land() and layout.frame_of(id) == MapLayout.WORLD and (layout.storey_of(id) == 0 or view.miniature),
		"near": {},
	}
	LapSpy_soil_skirt.lap("soil_skirt:106")
	if view.soil_near is Dictionary:
		LapSpy_soil_skirt.lap("soil_skirt:107")
		var shared: Dictionary = view.soil_near
		LapSpy_soil_skirt.lap("soil_skirt:108")
		if not shared.has(ctx["frame"]):
			LapSpy_soil_skirt.lap("soil_skirt:109")
			shared[ctx["frame"]] = {}
		LapSpy_soil_skirt.lap("soil_skirt:110")
		ctx["near"] = shared[ctx["frame"]]
	LapSpy_soil_skirt.lap("soil_skirt:111")
	var near: Array[String] = []
	LapSpy_soil_skirt.lap("soil_skirt:112")
	for side: int in range(4):
		LapSpy_soil_skirt.lap("soil_skirt:113")
		for other: Variant in layout.beside(id, side):
			LapSpy_soil_skirt.lap("soil_skirt:114")
			if str(other) != id and not near.has(str(other)):
				LapSpy_soil_skirt.lap("soil_skirt:115")
				near.append(str(other))
	LapSpy_soil_skirt.lap("soil_skirt:116")
	if by_cell:
		LapSpy_soil_skirt.lap("soil_skirt:117")
		for corner: Vector2i in [Vector2i(-1, 1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
			LapSpy_soil_skirt.lap("soil_skirt:118")
			for other: Variant in layout.rooms_at(ctx["frame"], cell + Vector3i(corner.x, corner.y, 0)):
				LapSpy_soil_skirt.lap("soil_skirt:119")
				if str(other) != id and not near.has(str(other)):
					LapSpy_soil_skirt.lap("soil_skirt:120")
					near.append(str(other))
	LapSpy_soil_skirt.lap("soil_skirt:121")
	ctx["near_ids"] = near
	LapSpy_soil_skirt.lap("soil_skirt:122")
	return ctx

static func skirt_tint(view: MapRoomView, catalogue: MapCatalogue) -> Color:
	LapSpy_soil_skirt.lap("soil_skirt:125")
	if view.terrain in Vocab.terrain("water_and_under") or view.sky == BakedRooms.UNDERGROUND:
		LapSpy_soil_skirt.lap("soil_skirt:126")
		return EARTH
	LapSpy_soil_skirt.lap("soil_skirt:127")
	return catalogue.layout.ground.ground_colour(view.id)


static func outline(ctx: Dictionary) -> Array[Dictionary]:
	LapSpy_soil_skirt.lap("soil_skirt:131")
	var samples: Array[Dictionary] = []
	LapSpy_soil_skirt.lap("soil_skirt:132")
	outline_step({"ctx": ctx, "samples": samples, "at": 0}, -1)
	LapSpy_soil_skirt.lap("soil_skirt:133")
	return samples

const WALK_STARTS: Array[Vector2] = [Vector2(-8.0, -8.0), Vector2(8.0, -8.0), Vector2(8.0, 8.0), Vector2(-8.0, 8.0)]
const WALK_RUNS: Array[Vector2] = [Vector2(1.0, 0.0), Vector2(0.0, 1.0), Vector2(-1.0, 0.0), Vector2(0.0, -1.0)]
const WALKED: Array[int] = [1, 2, 3, 0]

static func outline_step(job: Dictionary, until: int) -> bool:
	LapSpy_soil_skirt.lap("soil_skirt:140")
	var ctx: Dictionary = job["ctx"]
	LapSpy_soil_skirt.lap("soil_skirt:141")
	var samples: Array[Dictionary] = job["samples"]
	LapSpy_soil_skirt.lap("soil_skirt:142")
	var count: int = roundi(Grid.SIZE / STEP)
	LapSpy_soil_skirt.lap("soil_skirt:143")
	var total: int = 4 * count
	LapSpy_soil_skirt.lap("soil_skirt:144")
	while int(job["at"]) < total * 2:
		LapSpy_soil_skirt.lap("soil_skirt:145")
		var at: int = job["at"]
		LapSpy_soil_skirt.lap("soil_skirt:146")
		if at < total:
			@warning_ignore("integer_division")
			LapSpy_soil_skirt.lap("soil_skirt:148")
			var k: int = at / count
			LapSpy_soil_skirt.lap("soil_skirt:149")
			var n: int = at % count
			LapSpy_soil_skirt.lap("soil_skirt:150")
			var side: int = WALKED[k]
			LapSpy_soil_skirt.lap("soil_skirt:151")
			var line: Vector2 = WALK_STARTS[k] + WALK_RUNS[k] * (n * STEP)
			LapSpy_soil_skirt.lap("soil_skirt:152")
			var sides: Array[int] = [side]
			LapSpy_soil_skirt.lap("soil_skirt:153")
			if n == 0:
				LapSpy_soil_skirt.lap("soil_skirt:154")
				sides.append(WALKED[(k + 3) % 4])
			LapSpy_soil_skirt.lap("soil_skirt:155")
			samples.append(edge_sample(ctx, line, sides))
		else:
			LapSpy_soil_skirt.lap("soil_skirt:157")
			var sample: Dictionary = samples[at - total]
			LapSpy_soil_skirt.lap("soil_skirt:158")
			if not bool(sample["skip"]):
				LapSpy_soil_skirt.lap("soil_skirt:159")
				sample["top"] = own_height(ctx, sample["q"])
				LapSpy_soil_skirt.lap("soil_skirt:160")
				sample["across"] = ground_across(ctx, sample)
		LapSpy_soil_skirt.lap("soil_skirt:161")
		job["at"] = at + 1
		LapSpy_soil_skirt.lap("soil_skirt:162")
		if until >= 0 and Time.get_ticks_usec() >= until:
			LapSpy_soil_skirt.lap("soil_skirt:163")
			break
	LapSpy_soil_skirt.lap("soil_skirt:164")
	return int(job["at"]) >= total * 2

static func edge_sample(ctx: Dictionary, line: Vector2, sides: Array[int]) -> Dictionary:
	LapSpy_soil_skirt.lap("soil_skirt:167")
	var closed: Array[bool] = ctx["closed"]
	LapSpy_soil_skirt.lap("soil_skirt:168")
	var all_closed: bool = true
	LapSpy_soil_skirt.lap("soil_skirt:169")
	for side: int in sides:
		LapSpy_soil_skirt.lap("soil_skirt:170")
		all_closed = all_closed and closed[side]
	LapSpy_soil_skirt.lap("soil_skirt:171")
	var sample: Dictionary = {"q": line, "line": line, "sides": sides, "cut": DRAWN, "skip": all_closed}
	LapSpy_soil_skirt.lap("soil_skirt:172")
	if all_closed:
		LapSpy_soil_skirt.lap("soil_skirt:173")
		return sample
	LapSpy_soil_skirt.lap("soil_skirt:174")
	var cut: int = cut_by(ctx, line)
	LapSpy_soil_skirt.lap("soil_skirt:175")
	if cut == DRAWN:
		LapSpy_soil_skirt.lap("soil_skirt:176")
		return sample
	LapSpy_soil_skirt.lap("soil_skirt:177")
	var normals: Array[Vector2] = [Vector2(-1.0, 0.0), Vector2(0.0, -1.0), Vector2(1.0, 0.0), Vector2(0.0, 1.0)]
	LapSpy_soil_skirt.lap("soil_skirt:178")
	var cutting: int = cut_mask(ctx, line, true) & 15
	LapSpy_soil_skirt.lap("soil_skirt:179")
	var inward := Vector2.ZERO
	LapSpy_soil_skirt.lap("soil_skirt:180")
	for side: int in range(4):
		LapSpy_soil_skirt.lap("soil_skirt:181")
		if cutting & (1 << side):
			LapSpy_soil_skirt.lap("soil_skirt:182")
			inward -= normals[side]
	LapSpy_soil_skirt.lap("soil_skirt:183")
	inward = inward.normalized() if inward != Vector2.ZERO else -line.normalized()
	LapSpy_soil_skirt.lap("soil_skirt:184")
	var most: float = minf(MARCH_MOST, line.length() - ReliefMaths.PLAY_RADIUS)
	LapSpy_soil_skirt.lap("soil_skirt:185")
	var t: float = 0.0
	LapSpy_soil_skirt.lap("soil_skirt:186")
	var last_cut: int = cut
	LapSpy_soil_skirt.lap("soil_skirt:187")
	while t < most:
		LapSpy_soil_skirt.lap("soil_skirt:188")
		t += MARCH
		LapSpy_soil_skirt.lap("soil_skirt:189")
		var found: int = cut_by(ctx, line + inward * t)
		LapSpy_soil_skirt.lap("soil_skirt:190")
		if found == DRAWN:
			LapSpy_soil_skirt.lap("soil_skirt:191")
			var low: float = t - MARCH
			LapSpy_soil_skirt.lap("soil_skirt:192")
			var high: float = t
			LapSpy_soil_skirt.lap("soil_skirt:193")
			for half: int in range(4):
				LapSpy_soil_skirt.lap("soil_skirt:194")
				var middle: float = (low + high) * 0.5
				LapSpy_soil_skirt.lap("soil_skirt:195")
				var there: int = cut_by(ctx, line + inward * middle)
				LapSpy_soil_skirt.lap("soil_skirt:196")
				if there == DRAWN:
					LapSpy_soil_skirt.lap("soil_skirt:197")
					high = middle
				else:
					LapSpy_soil_skirt.lap("soil_skirt:199")
					low = middle
					LapSpy_soil_skirt.lap("soil_skirt:200")
					last_cut = there
			LapSpy_soil_skirt.lap("soil_skirt:201")
			sample["q"] = line + inward * high
			LapSpy_soil_skirt.lap("soil_skirt:202")
			sample["cut"] = last_cut
			LapSpy_soil_skirt.lap("soil_skirt:203")
			sample["skip"] = last_cut == BY_CLIFF
			LapSpy_soil_skirt.lap("soil_skirt:204")
			return sample
		LapSpy_soil_skirt.lap("soil_skirt:205")
		last_cut = found
	LapSpy_soil_skirt.lap("soil_skirt:206")
	sample["cut"] = last_cut
	LapSpy_soil_skirt.lap("soil_skirt:207")
	sample["skip"] = true
	LapSpy_soil_skirt.lap("soil_skirt:208")
	return sample

static func cut_by(ctx: Dictionary, q: Vector2) -> int:
	LapSpy_soil_skirt.lap("soil_skirt:211")
	return cut_mask(ctx, q, false) >> 4

static func cut_mask(ctx: Dictionary, q: Vector2, all: bool) -> int:
	LapSpy_soil_skirt.lap("soil_skirt:214")
	var mask: int = 0
	LapSpy_soil_skirt.lap("soil_skirt:215")
	var what: int = DRAWN
	LapSpy_soil_skirt.lap("soil_skirt:216")
	var p: Vector2 = (ctx["map"] as Vector2) + q
	LapSpy_soil_skirt.lap("soil_skirt:217")
	var from_side: Array[float] = [q.x + 8.0, q.y + 8.0, 8.0 - q.x, 8.0 - q.y]
	LapSpy_soil_skirt.lap("soil_skirt:218")
	if bool(ctx["land_any"]):
		LapSpy_soil_skirt.lap("soil_skirt:219")
		var spans: Array = ctx["spans"]
		LapSpy_soil_skirt.lap("soil_skirt:220")
		var reach: float = ReliefMaths.edge_reach(p)
		LapSpy_soil_skirt.lap("soil_skirt:221")
		for side: int in range(4):
			LapSpy_soil_skirt.lap("soil_skirt:222")
			var stretches: Array = spans[side]
			LapSpy_soil_skirt.lap("soil_skirt:223")
			if stretches.is_empty():
				LapSpy_soil_skirt.lap("soil_skirt:224")
				continue
			LapSpy_soil_skirt.lap("soil_skirt:225")
			var along: float = q.y if side % 2 == 0 else q.x
			LapSpy_soil_skirt.lap("soil_skirt:226")
			var past: float = 1e4
			LapSpy_soil_skirt.lap("soil_skirt:227")
			for k: int in range(mini(2, stretches.size())):
				LapSpy_soil_skirt.lap("soil_skirt:228")
				var span: Vector2 = stretches[k]
				LapSpy_soil_skirt.lap("soil_skirt:229")
				past = minf(past, maxf(maxf(span.x - along, along - span.y), 0.0))
			LapSpy_soil_skirt.lap("soil_skirt:230")
			var to_land: float = Vector2(from_side[side], past).length()
			LapSpy_soil_skirt.lap("soil_skirt:231")
			if to_land < reach and (to_land < reach * ROAD_FRAY or not on_road(ctx, q)):
				LapSpy_soil_skirt.lap("soil_skirt:232")
				mask |= 1 << side
				LapSpy_soil_skirt.lap("soil_skirt:233")
				what = BY_LAND
				LapSpy_soil_skirt.lap("soil_skirt:234")
				if not all:
					LapSpy_soil_skirt.lap("soil_skirt:235")
					return mask | (what << 4)
	LapSpy_soil_skirt.lap("soil_skirt:236")
	var cliff: Array = ctx["cliff"]
	LapSpy_soil_skirt.lap("soil_skirt:237")
	var sides: Vector4 = cliff[0]
	LapSpy_soil_skirt.lap("soil_skirt:238")
	if sides != Vector4.ZERO:
		LapSpy_soil_skirt.lap("soil_skirt:239")
		for side: int in range(4):
			LapSpy_soil_skirt.lap("soil_skirt:240")
			if sides[side] <= 0.5:
				LapSpy_soil_skirt.lap("soil_skirt:241")
				continue
			LapSpy_soil_skirt.lap("soil_skirt:242")
			var stretches: Array = (cliff[1] as Array)[side]
			LapSpy_soil_skirt.lap("soil_skirt:243")
			if stretches.is_empty():
				LapSpy_soil_skirt.lap("soil_skirt:244")
				continue
			LapSpy_soil_skirt.lap("soil_skirt:245")
			var span: Vector2 = stretches[0]
			LapSpy_soil_skirt.lap("soil_skirt:246")
			var along: float = q.y if side % 2 == 0 else q.x
			LapSpy_soil_skirt.lap("soil_skirt:247")
			var away: float = Vector2(from_side[side], maxf(maxf(span.x - along, along - span.y), 0.0)).length()
			LapSpy_soil_skirt.lap("soil_skirt:248")
			var inside: float = minf(along - span.x, span.y - along)
			LapSpy_soil_skirt.lap("soil_skirt:249")
			if away < ReliefMaths.cut_reach(p, inside):
				LapSpy_soil_skirt.lap("soil_skirt:250")
				mask |= 1 << side
				LapSpy_soil_skirt.lap("soil_skirt:251")
				what = BY_CLIFF if what == DRAWN else what
				LapSpy_soil_skirt.lap("soil_skirt:252")
				if not all:
					LapSpy_soil_skirt.lap("soil_skirt:253")
					return mask | (BY_CLIFF << 4)
	LapSpy_soil_skirt.lap("soil_skirt:254")
	return mask | (what << 4)

static func own_height(ctx: Dictionary, q: Vector2) -> float:
	LapSpy_soil_skirt.lap("soil_skirt:257")
	var relief: PackedFloat32Array = ctx["relief"]
	LapSpy_soil_skirt.lap("soil_skirt:258")
	if relief.is_empty():
		LapSpy_soil_skirt.lap("soil_skirt:259")
		return 0.0
	LapSpy_soil_skirt.lap("soil_skirt:260")
	return drawn(relief, ctx["edge"], ctx["heights"], q)

static func drawn(relief: PackedFloat32Array, edge: PackedFloat32Array, cache: Dictionary, at: Vector2) -> float:
	LapSpy_soil_skirt.lap("soil_skirt:263")
	var step: float = ReliefMaths.RELIEF_STEP
	LapSpy_soil_skirt.lap("soil_skirt:264")
	var i0: int = floori((at.x + 8.0) / step)
	LapSpy_soil_skirt.lap("soil_skirt:265")
	var j0: int = floori((at.y + 8.0) / step)
	LapSpy_soil_skirt.lap("soil_skirt:266")
	var fx: float = (at.x + 8.0) / step - i0
	LapSpy_soil_skirt.lap("soil_skirt:267")
	var fz: float = (at.y + 8.0) / step - j0
	LapSpy_soil_skirt.lap("soil_skirt:268")
	var a: float = corner(relief, edge, cache, i0, j0)
	LapSpy_soil_skirt.lap("soil_skirt:269")
	var c: float = corner(relief, edge, cache, i0 + 1, j0 + 1)
	LapSpy_soil_skirt.lap("soil_skirt:270")
	if fx >= fz:
		LapSpy_soil_skirt.lap("soil_skirt:271")
		var b: float = corner(relief, edge, cache, i0 + 1, j0)
		LapSpy_soil_skirt.lap("soil_skirt:272")
		return a + fx * (b - a) + fz * (c - b)
	LapSpy_soil_skirt.lap("soil_skirt:273")
	var d: float = corner(relief, edge, cache, i0, j0 + 1)
	LapSpy_soil_skirt.lap("soil_skirt:274")
	return a + fz * (d - a) + fx * (c - d)

static func corner(relief: PackedFloat32Array, edge: PackedFloat32Array, cache: Dictionary, i: int, j: int) -> float:
	LapSpy_soil_skirt.lap("soil_skirt:277")
	var key := Vector2i(i, j)
	LapSpy_soil_skirt.lap("soil_skirt:278")
	if cache.has(key):
		LapSpy_soil_skirt.lap("soil_skirt:279")
		return cache[key]
	LapSpy_soil_skirt.lap("soil_skirt:280")
	var step: float = ReliefMaths.RELIEF_STEP
	LapSpy_soil_skirt.lap("soil_skirt:281")
	var height: float = GroundHeight.room_ground_at(relief, edge, Vector2(-8.0 + i * step, -8.0 + j * step))
	LapSpy_soil_skirt.lap("soil_skirt:282")
	cache[key] = height
	LapSpy_soil_skirt.lap("soil_skirt:283")
	return height

const ROAD_FRAY: float = 0.35

static func on_road(ctx: Dictionary, q: Vector2) -> bool:
	LapSpy_soil_skirt.lap("soil_skirt:288")
	var record: Dictionary = ctx.get("roads", {})
	LapSpy_soil_skirt.lap("soil_skirt:289")
	if record.is_empty():
		LapSpy_soil_skirt.lap("soil_skirt:290")
		return false
	LapSpy_soil_skirt.lap("soil_skirt:291")
	var widths: Vector4 = record["widths"]
	LapSpy_soil_skirt.lap("soil_skirt:292")
	var edges: Vector4 = record["edges"]
	LapSpy_soil_skirt.lap("soil_skirt:293")
	for part: Dictionary in record["parts"]:
		LapSpy_soil_skirt.lap("soil_skirt:294")
		var half: float = 0.0
		LapSpy_soil_skirt.lap("soil_skirt:295")
		for side: int in part["sides"]:
			LapSpy_soil_skirt.lap("soil_skirt:296")
			half = maxf(half, maxf(widths[side], edges[side]) * 0.5)
		LapSpy_soil_skirt.lap("soil_skirt:297")
		if RoadLines.road_distance(part, q, widths, record["styles"], record["offsets"], record["reach"]) < half:
			LapSpy_soil_skirt.lap("soil_skirt:298")
			return true
	LapSpy_soil_skirt.lap("soil_skirt:299")
	return false


static func ground_across(ctx: Dictionary, sample: Dictionary) -> float:
	LapSpy_soil_skirt.lap("soil_skirt:303")
	var q: Vector2 = sample["q"]
	LapSpy_soil_skirt.lap("soil_skirt:304")
	var top: float = world_y(ctx, q, float(sample["top"]))
	LapSpy_soil_skirt.lap("soil_skirt:305")
	if int(sample["cut"]) == BY_LAND:
		LapSpy_soil_skirt.lap("soil_skirt:306")
		var out: Vector2 = q + q.normalized() * PROBE
		LapSpy_soil_skirt.lap("soil_skirt:307")
		var spot: Vector3 = (ctx["place"] as Transform3D) * Vector3(out.x, 0.0, out.y)
		LapSpy_soil_skirt.lap("soil_skirt:308")
		return land_at(ctx, Vector2(spot.x, spot.z)) if bool(ctx["land"]) else NAN
	LapSpy_soil_skirt.lap("soil_skirt:309")
	var outs: Array[Vector2] = []
	LapSpy_soil_skirt.lap("soil_skirt:310")
	var sides: Array = sample["sides"]
	LapSpy_soil_skirt.lap("soil_skirt:311")
	var normals: Array[Vector2] = [Vector2(-1.0, 0.0), Vector2(0.0, -1.0), Vector2(1.0, 0.0), Vector2(0.0, 1.0)]
	LapSpy_soil_skirt.lap("soil_skirt:312")
	var diagonal := Vector2.ZERO
	LapSpy_soil_skirt.lap("soil_skirt:313")
	for side: int in sides:
		LapSpy_soil_skirt.lap("soil_skirt:314")
		outs.append(q + normals[side] * PROBE)
		LapSpy_soil_skirt.lap("soil_skirt:315")
		diagonal += normals[side]
	LapSpy_soil_skirt.lap("soil_skirt:316")
	if sides.size() > 1:
		LapSpy_soil_skirt.lap("soil_skirt:317")
		outs.append(q + diagonal * PROBE)
	LapSpy_soil_skirt.lap("soil_skirt:318")
	var lowest: float = NAN
	LapSpy_soil_skirt.lap("soil_skirt:319")
	for out: Vector2 in outs:
		LapSpy_soil_skirt.lap("soil_skirt:320")
		var there: float = ground_at(ctx, out, top)
		LapSpy_soil_skirt.lap("soil_skirt:321")
		if not is_nan(there) and (is_nan(lowest) or there < lowest):
			LapSpy_soil_skirt.lap("soil_skirt:322")
			lowest = there
	LapSpy_soil_skirt.lap("soil_skirt:323")
	return lowest

static func ground_at(ctx: Dictionary, out: Vector2, near_y: float) -> float:
	LapSpy_soil_skirt.lap("soil_skirt:326")
	var spot: Vector3 = (ctx["place"] as Transform3D) * Vector3(out.x, 0.0, out.y)
	LapSpy_soil_skirt.lap("soil_skirt:327")
	var found: float = NAN
	LapSpy_soil_skirt.lap("soil_skirt:328")
	for other: String in ctx["near_ids"]:
		LapSpy_soil_skirt.lap("soil_skirt:329")
		var there: float = room_ground(ctx, other, spot)
		LapSpy_soil_skirt.lap("soil_skirt:330")
		if not is_nan(there) and (is_nan(found) or absf(there - near_y) < absf(found - near_y)):
			LapSpy_soil_skirt.lap("soil_skirt:331")
			found = there
	LapSpy_soil_skirt.lap("soil_skirt:332")
	if not is_nan(found) or not bool(ctx["land"]):
		LapSpy_soil_skirt.lap("soil_skirt:333")
		return found
	LapSpy_soil_skirt.lap("soil_skirt:334")
	var layout: MapLayout = ctx["layout"]
	LapSpy_soil_skirt.lap("soil_skirt:335")
	var cell := Vector3i(roundi(spot.x / Grid.SIZE), roundi(-spot.z / Grid.SIZE), 0)
	LapSpy_soil_skirt.lap("soil_skirt:336")
	var tried: Array = ctx["near_ids"]
	LapSpy_soil_skirt.lap("soil_skirt:337")
	for other: Variant in layout.rooms_at(MapLayout.WORLD, cell):
		LapSpy_soil_skirt.lap("soil_skirt:338")
		if str(other) == str(ctx["id"]) or tried.has(other):
			LapSpy_soil_skirt.lap("soil_skirt:339")
			continue
		LapSpy_soil_skirt.lap("soil_skirt:340")
		var there: float = room_ground(ctx, str(other), spot)
		LapSpy_soil_skirt.lap("soil_skirt:341")
		if not is_nan(there) and (is_nan(found) or absf(there - near_y) < absf(found - near_y)):
			LapSpy_soil_skirt.lap("soil_skirt:342")
			found = there
	LapSpy_soil_skirt.lap("soil_skirt:343")
	if not is_nan(found):
		LapSpy_soil_skirt.lap("soil_skirt:344")
		return found
	LapSpy_soil_skirt.lap("soil_skirt:345")
	var land: float = land_at(ctx, Vector2(spot.x, spot.z))
	LapSpy_soil_skirt.lap("soil_skirt:346")
	var footprint: float = layout.footprint_level(cell)
	LapSpy_soil_skirt.lap("soil_skirt:347")
	return land if is_nan(footprint) else minf(land, footprint)

static func land_at(ctx: Dictionary, spot: Vector2) -> float:
	LapSpy_soil_skirt.lap("soil_skirt:350")
	return GroundHeight.land_drawn(ctx["layout"], Vector2(spot.x, -spot.y) / Grid.SIZE) - SurfaceRank.LAND_UNDER

static func room_ground(ctx: Dictionary, other: String, spot: Vector3) -> float:
	LapSpy_soil_skirt.lap("soil_skirt:353")
	var known: Dictionary = ctx["near"]
	LapSpy_soil_skirt.lap("soil_skirt:354")
	var layout: MapLayout = ctx["layout"]
	LapSpy_soil_skirt.lap("soil_skirt:355")
	if not known.has(other):
		LapSpy_soil_skirt.lap("soil_skirt:356")
		var placed: Transform3D = RectIndex.room_transform(layout, other, MapLayout.WORLD, Vector3i.ZERO)
		LapSpy_soil_skirt.lap("soil_skirt:357")
		known[other] = {"place": placed * Transform3D(RoomGroundFrame.ground_basis(layout.ground.relief_scale(other)), Vector3.ZERO)}
	LapSpy_soil_skirt.lap("soil_skirt:358")
	var facts: Dictionary = known[other]
	LapSpy_soil_skirt.lap("soil_skirt:359")
	if facts.has("none"):
		LapSpy_soil_skirt.lap("soil_skirt:360")
		return NAN
	LapSpy_soil_skirt.lap("soil_skirt:361")
	var place: Transform3D = facts["place"]
	LapSpy_soil_skirt.lap("soil_skirt:362")
	var local: Vector3 = place.affine_inverse() * spot
	LapSpy_soil_skirt.lap("soil_skirt:363")
	var q := Vector2(local.x, local.z)
	LapSpy_soil_skirt.lap("soil_skirt:364")
	if absf(q.x) > 8.001 or absf(q.y) > 8.001:
		LapSpy_soil_skirt.lap("soil_skirt:365")
		return NAN
	LapSpy_soil_skirt.lap("soil_skirt:366")
	if not facts.has("relief"):
		LapSpy_soil_skirt.lap("soil_skirt:367")
		facts.merge(room_facts(ctx, other, place))
		LapSpy_soil_skirt.lap("soil_skirt:368")
		if facts.has("none"):
			LapSpy_soil_skirt.lap("soil_skirt:369")
			return NAN
	LapSpy_soil_skirt.lap("soil_skirt:370")
	if bool(facts["land_any"]) and cut_by(facts, q) == BY_LAND:
		LapSpy_soil_skirt.lap("soil_skirt:371")
		return NAN
	LapSpy_soil_skirt.lap("soil_skirt:372")
	var relief: PackedFloat32Array = facts["relief"]
	LapSpy_soil_skirt.lap("soil_skirt:373")
	var height: float = 0.0 if relief.is_empty() else drawn(relief, facts["edge"], facts["heights"], q)
	LapSpy_soil_skirt.lap("soil_skirt:374")
	return (place * Vector3(q.x, height, q.y)).y

static func room_facts(ctx: Dictionary, other: String, place: Transform3D) -> Dictionary:
	LapSpy_soil_skirt.lap("soil_skirt:377")
	var catalogue: MapCatalogue = ctx["catalogue"]
	LapSpy_soil_skirt.lap("soil_skirt:378")
	var overlay: MapOverlay = ctx["overlay"]
	LapSpy_soil_skirt.lap("soil_skirt:379")
	var layout: MapLayout = ctx["layout"]
	LapSpy_soil_skirt.lap("soil_skirt:380")
	if not catalogue.drawn(other) or bridge(catalogue, overlay, other):
		LapSpy_soil_skirt.lap("soil_skirt:381")
		return {"none": true}
	LapSpy_soil_skirt.lap("soil_skirt:382")
	if layout.frame_of(other) != ctx["frame"] and layout.storey_of(other) != 0:
		LapSpy_soil_skirt.lap("soil_skirt:383")
		return {"none": true}
	LapSpy_soil_skirt.lap("soil_skirt:384")
	var realised: bool = layout.realised(other) and not layout.ground.on_slope(other)
	LapSpy_soil_skirt.lap("soil_skirt:385")
	var indoors: bool = BakedRooms.indoor(catalogue, other)
	LapSpy_soil_skirt.lap("soil_skirt:386")
	var relief: PackedFloat32Array = PackedFloat32Array() if realised else catalogue.layout.ground.relief(other)
	LapSpy_soil_skirt.lap("soil_skirt:387")
	var edge: PackedFloat32Array = PackedFloat32Array() if realised or indoors else catalogue.layout.ground.edge(other)
	LapSpy_soil_skirt.lap("soil_skirt:388")
	if relief.is_empty() and not edge.is_empty():
		LapSpy_soil_skirt.lap("soil_skirt:389")
		relief = catalogue.layout.ground.relief(other)
	LapSpy_soil_skirt.lap("soil_skirt:390")
	var spans: Array = [[], [], [], []]
	LapSpy_soil_skirt.lap("soil_skirt:391")
	var land_any: bool = false
	LapSpy_soil_skirt.lap("soil_skirt:392")
	if layout.ground.land_cell(other) and layout.frame_of(other) == MapLayout.WORLD:
		LapSpy_soil_skirt.lap("soil_skirt:393")
		spans = catalogue.layout.ground.land_spans(other)
		LapSpy_soil_skirt.lap("soil_skirt:394")
		for side: int in range(4):
			LapSpy_soil_skirt.lap("soil_skirt:395")
			land_any = land_any or not (spans[side] as Array).is_empty()
	LapSpy_soil_skirt.lap("soil_skirt:396")
	return {"map": Vector2(place.origin.x, place.origin.z), "relief": relief, "edge": edge, "heights": {},
		"spans": spans, "land_any": land_any, "cliff": [Vector4.ZERO, [[], [], [], []], Vector4.ZERO]}

static func bridge(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> bool:
	LapSpy_soil_skirt.lap("soil_skirt:400")
	for prop: String in overlay.room_props(catalogue, id):
		LapSpy_soil_skirt.lap("soil_skirt:401")
		if MapOverlay.is_span(PropNames.kind_of(prop)):
			LapSpy_soil_skirt.lap("soil_skirt:402")
			return true
	LapSpy_soil_skirt.lap("soil_skirt:403")
	return not BakedRooms.record(catalogue, id, "waterfront_deck").is_empty()

static func world_y(ctx: Dictionary, q: Vector2, height: float) -> float:
	LapSpy_soil_skirt.lap("soil_skirt:406")
	return ((ctx["place"] as Transform3D) * Vector3(q.x, height, q.y)).y

static func local_y(ctx: Dictionary, q: Vector2, y: float) -> float:
	LapSpy_soil_skirt.lap("soil_skirt:409")
	var place: Transform3D = ctx["place"]
	LapSpy_soil_skirt.lap("soil_skirt:410")
	var base: float = (place * Vector3(q.x, 0.0, q.y)).y
	LapSpy_soil_skirt.lap("soil_skirt:411")
	var per: float = (place.basis * Vector3.UP).y
	LapSpy_soil_skirt.lap("soil_skirt:412")
	return (y - base) / per if absf(per) > 0.0001 else 0.0


static func skirt_mesh(ctx: Dictionary, samples: Array[Dictionary]) -> SkirtMesh:
	LapSpy_soil_skirt.lap("soil_skirt:416")
	var total: int = samples.size()
	LapSpy_soil_skirt.lap("soil_skirt:417")
	var over: Array[bool] = []
	LapSpy_soil_skirt.lap("soil_skirt:418")
	var usable: Array[bool] = []
	LapSpy_soil_skirt.lap("soil_skirt:419")
	for sample: Dictionary in samples:
		LapSpy_soil_skirt.lap("soil_skirt:420")
		var ok: bool = not bool(sample["skip"]) and not is_nan(float(sample.get("across", NAN)))
		LapSpy_soil_skirt.lap("soil_skirt:421")
		usable.append(ok)
		LapSpy_soil_skirt.lap("soil_skirt:422")
		over.append(ok and world_y(ctx, sample["q"], float(sample["top"])) - float(sample["across"]) > EPSILON)
	LapSpy_soil_skirt.lap("soil_skirt:423")
	if not over.has(true):
		LapSpy_soil_skirt.lap("soil_skirt:424")
		return null
	LapSpy_soil_skirt.lap("soil_skirt:425")
	var kept: Array[bool] = []
	LapSpy_soil_skirt.lap("soil_skirt:426")
	for k: int in range(total):
		LapSpy_soil_skirt.lap("soil_skirt:427")
		kept.append(usable[k] and (over[k] or over[(k + 1) % total] or over[(k + total - 1) % total]))
	LapSpy_soil_skirt.lap("soil_skirt:428")
	var columns: Dictionary = {}
	LapSpy_soil_skirt.lap("soil_skirt:429")
	for k: int in range(total):
		LapSpy_soil_skirt.lap("soil_skirt:430")
		if not kept[k]:
			LapSpy_soil_skirt.lap("soil_skirt:431")
			continue
		LapSpy_soil_skirt.lap("soil_skirt:432")
		var sample: Dictionary = samples[k]
		LapSpy_soil_skirt.lap("soil_skirt:433")
		var q: Vector2 = sample["q"]
		LapSpy_soil_skirt.lap("soil_skirt:434")
		var top: float = float(sample["top"])
		LapSpy_soil_skirt.lap("soil_skirt:435")
		var lowest: float = minf(world_y(ctx, q, top), float(sample["across"])) - FOOT
		LapSpy_soil_skirt.lap("soil_skirt:436")
		columns[k] = [q, top, minf(local_y(ctx, q, lowest), top - FOOT)]
	LapSpy_soil_skirt.lap("soil_skirt:437")
	simplify(samples, kept, columns, total)
	LapSpy_soil_skirt.lap("soil_skirt:438")
	var vertices := PackedVector3Array()
	LapSpy_soil_skirt.lap("soil_skirt:439")
	var normals := PackedVector3Array()
	LapSpy_soil_skirt.lap("soil_skirt:440")
	var colours := PackedColorArray()
	LapSpy_soil_skirt.lap("soil_skirt:441")
	var indices := PackedInt32Array()
	LapSpy_soil_skirt.lap("soil_skirt:442")
	var boxes: Array[AABB] = []
	LapSpy_soil_skirt.lap("soil_skirt:443")
	var tint: Color = ctx["tint"]
	LapSpy_soil_skirt.lap("soil_skirt:444")
	var firsts: Dictionary = {}
	LapSpy_soil_skirt.lap("soil_skirt:445")
	var keys: Array = columns.keys()
	LapSpy_soil_skirt.lap("soil_skirt:446")
	keys.sort()
	LapSpy_soil_skirt.lap("soil_skirt:447")
	for k: int in keys:
		LapSpy_soil_skirt.lap("soil_skirt:448")
		var column: Array = columns[k]
		LapSpy_soil_skirt.lap("soil_skirt:449")
		var q: Vector2 = column[0]
		LapSpy_soil_skirt.lap("soil_skirt:450")
		var top: float = column[1]
		LapSpy_soil_skirt.lap("soil_skirt:451")
		var foot: float = column[2]
		LapSpy_soil_skirt.lap("soil_skirt:452")
		var normal: Vector3 = column_normal(columns, keys, k)
		LapSpy_soil_skirt.lap("soil_skirt:453")
		firsts[k] = vertices.size()
		LapSpy_soil_skirt.lap("soil_skirt:454")
		for depth: float in column_depths(top - foot):
			LapSpy_soil_skirt.lap("soil_skirt:455")
			vertices.append(Vector3(q.x, top - depth, q.y))
			LapSpy_soil_skirt.lap("soil_skirt:456")
			normals.append(normal)
			LapSpy_soil_skirt.lap("soil_skirt:457")
			colours.append(depth_colour(tint, depth))
	LapSpy_soil_skirt.lap("soil_skirt:458")
	for n: int in range(keys.size()):
		LapSpy_soil_skirt.lap("soil_skirt:459")
		var k: int = keys[n]
		LapSpy_soil_skirt.lap("soil_skirt:460")
		var next: int = keys[(n + 1) % keys.size()]
		LapSpy_soil_skirt.lap("soil_skirt:461")
		if keys.size() < 2 or (next - k + total) % total != gap_of(samples, k, next, total):
			LapSpy_soil_skirt.lap("soil_skirt:462")
			continue
		LapSpy_soil_skirt.lap("soil_skirt:463")
		if not (over[k] or over[next] or over_between(over, k, next, total)):
			LapSpy_soil_skirt.lap("soil_skirt:464")
			continue
		LapSpy_soil_skirt.lap("soil_skirt:465")
		var a: Array = columns[k]
		LapSpy_soil_skirt.lap("soil_skirt:466")
		var b: Array = columns[next]
		LapSpy_soil_skirt.lap("soil_skirt:467")
		var rows_a: int = column_depths(float(a[1]) - float(a[2])).size()
		LapSpy_soil_skirt.lap("soil_skirt:468")
		var rows_b: int = column_depths(float(b[1]) - float(b[2])).size()
		LapSpy_soil_skirt.lap("soil_skirt:469")
		var rows: int = maxi(rows_a, rows_b)
		LapSpy_soil_skirt.lap("soil_skirt:470")
		for row: int in range(rows - 1):
			LapSpy_soil_skirt.lap("soil_skirt:471")
			var a0: int = firsts[k] + mini(row, rows_a - 1)
			LapSpy_soil_skirt.lap("soil_skirt:472")
			var a1: int = firsts[k] + mini(row + 1, rows_a - 1)
			LapSpy_soil_skirt.lap("soil_skirt:473")
			var b0: int = firsts[next] + mini(row, rows_b - 1)
			LapSpy_soil_skirt.lap("soil_skirt:474")
			var b1: int = firsts[next] + mini(row + 1, rows_b - 1)
			LapSpy_soil_skirt.lap("soil_skirt:475")
			var outward: Vector3 = normals[a0] + normals[b0]
			LapSpy_soil_skirt.lap("soil_skirt:476")
			add_triangle(vertices, indices, a0, b0, b1, outward)
			LapSpy_soil_skirt.lap("soil_skirt:477")
			add_triangle(vertices, indices, a0, b1, a1, outward)
		LapSpy_soil_skirt.lap("soil_skirt:478")
		var box := AABB(vertices[firsts[k]], Vector3.ZERO)
		LapSpy_soil_skirt.lap("soil_skirt:479")
		for index: int in [firsts[k] + rows_a - 1, firsts[next], firsts[next] + rows_b - 1]:
			LapSpy_soil_skirt.lap("soil_skirt:480")
			box = box.expand(vertices[index])
		LapSpy_soil_skirt.lap("soil_skirt:481")
		boxes.append(box)
	LapSpy_soil_skirt.lap("soil_skirt:482")
	if indices.is_empty():
		LapSpy_soil_skirt.lap("soil_skirt:483")
		return null
	LapSpy_soil_skirt.lap("soil_skirt:484")
	var arrays: Array = []
	LapSpy_soil_skirt.lap("soil_skirt:485")
	arrays.resize(Mesh.ARRAY_MAX)
	LapSpy_soil_skirt.lap("soil_skirt:486")
	arrays[Mesh.ARRAY_VERTEX] = vertices
	LapSpy_soil_skirt.lap("soil_skirt:487")
	arrays[Mesh.ARRAY_NORMAL] = normals
	LapSpy_soil_skirt.lap("soil_skirt:488")
	arrays[Mesh.ARRAY_COLOR] = colours
	LapSpy_soil_skirt.lap("soil_skirt:489")
	arrays[Mesh.ARRAY_INDEX] = indices
	LapSpy_soil_skirt.lap("soil_skirt:490")
	var mesh := SkirtMesh.new()
	LapSpy_soil_skirt.lap("soil_skirt:491")
	GpuReadback.add_shown(mesh, Mesh.PRIMITIVE_TRIANGLES, arrays)
	LapSpy_soil_skirt.lap("soil_skirt:492")
	mesh.boxes.assign(boxes)
	LapSpy_soil_skirt.lap("soil_skirt:493")
	return mesh

static func simplify(samples: Array[Dictionary], kept: Array[bool], columns: Dictionary, total: int) -> void:
	LapSpy_soil_skirt.lap("soil_skirt:496")
	for k: int in range(total):
		LapSpy_soil_skirt.lap("soil_skirt:497")
		if not columns.has(k):
			LapSpy_soil_skirt.lap("soil_skirt:498")
			continue
		LapSpy_soil_skirt.lap("soil_skirt:499")
		var before: int = (k + total - 1) % total
		LapSpy_soil_skirt.lap("soil_skirt:500")
		var after: int = (k + 1) % total
		LapSpy_soil_skirt.lap("soil_skirt:501")
		if not (columns.has(before) and columns.has(after)):
			LapSpy_soil_skirt.lap("soil_skirt:502")
			continue
		LapSpy_soil_skirt.lap("soil_skirt:503")
		var here: Dictionary = samples[k]
		LapSpy_soil_skirt.lap("soil_skirt:504")
		if int(here["cut"]) != DRAWN or (here["sides"] as Array).size() != 1 or int(samples[before]["cut"]) != DRAWN \
				or int(samples[after]["cut"]) != DRAWN:
			LapSpy_soil_skirt.lap("soil_skirt:506")
			continue
		LapSpy_soil_skirt.lap("soil_skirt:507")
		var q: Vector2 = here["q"]
		LapSpy_soil_skirt.lap("soil_skirt:508")
		if absf(q.x - roundf(q.x)) < 0.01 and absf(q.y - roundf(q.y)) < 0.01:
			LapSpy_soil_skirt.lap("soil_skirt:509")
			continue
		LapSpy_soil_skirt.lap("soil_skirt:510")
		var a: Array = columns[before]
		LapSpy_soil_skirt.lap("soil_skirt:511")
		var b: Array = columns[after]
		LapSpy_soil_skirt.lap("soil_skirt:512")
		var c: Array = columns[k]
		LapSpy_soil_skirt.lap("soil_skirt:513")
		if absf(float(c[1]) - (float(a[1]) + float(b[1])) * 0.5) > 0.01 or absf(float(c[2]) - (float(a[2]) + float(b[2])) * 0.5) > 0.05:
			LapSpy_soil_skirt.lap("soil_skirt:514")
			continue
		LapSpy_soil_skirt.lap("soil_skirt:515")
		columns.erase(k)
		LapSpy_soil_skirt.lap("soil_skirt:516")
		kept[k] = false
		LapSpy_soil_skirt.lap("soil_skirt:517")
		samples[k]["dropped"] = true

static func gap_of(samples: Array[Dictionary], k: int, next: int, total: int) -> int:
	LapSpy_soil_skirt.lap("soil_skirt:520")
	var n: int = 1
	LapSpy_soil_skirt.lap("soil_skirt:521")
	var at: int = (k + 1) % total
	LapSpy_soil_skirt.lap("soil_skirt:522")
	while at != next and bool(samples[at].get("dropped", false)):
		LapSpy_soil_skirt.lap("soil_skirt:523")
		n += 1
		LapSpy_soil_skirt.lap("soil_skirt:524")
		at = (at + 1) % total
	LapSpy_soil_skirt.lap("soil_skirt:525")
	return n

static func over_between(over: Array[bool], k: int, next: int, total: int) -> bool:
	LapSpy_soil_skirt.lap("soil_skirt:528")
	var at: int = (k + 1) % total
	LapSpy_soil_skirt.lap("soil_skirt:529")
	while at != next:
		LapSpy_soil_skirt.lap("soil_skirt:530")
		if over[at]:
			LapSpy_soil_skirt.lap("soil_skirt:531")
			return true
		LapSpy_soil_skirt.lap("soil_skirt:532")
		at = (at + 1) % total
	LapSpy_soil_skirt.lap("soil_skirt:533")
	return false

static func column_depths(depth: float) -> Array[float]:
	LapSpy_soil_skirt.lap("soil_skirt:536")
	var depths: Array[float] = [0.0]
	LapSpy_soil_skirt.lap("soil_skirt:537")
	if depth > TINT_DEPTH * 1.6:
		LapSpy_soil_skirt.lap("soil_skirt:538")
		depths.append(TINT_DEPTH)
	LapSpy_soil_skirt.lap("soil_skirt:539")
	if depth > ROCK_DEPTH * 1.3:
		LapSpy_soil_skirt.lap("soil_skirt:540")
		depths.append(ROCK_DEPTH)
	LapSpy_soil_skirt.lap("soil_skirt:541")
	depths.append(depth)
	LapSpy_soil_skirt.lap("soil_skirt:542")
	return depths

static func depth_colour(tint: Color, depth: float) -> Color:
	LapSpy_soil_skirt.lap("soil_skirt:545")
	if depth <= TINT_DEPTH:
		LapSpy_soil_skirt.lap("soil_skirt:546")
		return tint.lerp(EARTH, depth / TINT_DEPTH)
	LapSpy_soil_skirt.lap("soil_skirt:547")
	return EARTH.lerp(ROCK, clampf((depth - TINT_DEPTH) / (ROCK_DEPTH - TINT_DEPTH), 0.0, 1.0))

static func column_normal(columns: Dictionary, keys: Array, k: int) -> Vector3:
	LapSpy_soil_skirt.lap("soil_skirt:550")
	var at: int = keys.find(k)
	LapSpy_soil_skirt.lap("soil_skirt:551")
	var here: Vector2 = (columns[k] as Array)[0]
	LapSpy_soil_skirt.lap("soil_skirt:552")
	var before: Vector2 = (columns[keys[(at + keys.size() - 1) % keys.size()]] as Array)[0]
	LapSpy_soil_skirt.lap("soil_skirt:553")
	var after: Vector2 = (columns[keys[(at + 1) % keys.size()]] as Array)[0]
	LapSpy_soil_skirt.lap("soil_skirt:554")
	var along: Vector2 = after - before
	LapSpy_soil_skirt.lap("soil_skirt:555")
	if along.length_squared() < 0.0001:
		LapSpy_soil_skirt.lap("soil_skirt:556")
		along = Vector2(-here.y, here.x)
	LapSpy_soil_skirt.lap("soil_skirt:557")
	var out := Vector2(along.y, -along.x).normalized()
	LapSpy_soil_skirt.lap("soil_skirt:558")
	if out.dot(here) < 0.0:
		LapSpy_soil_skirt.lap("soil_skirt:559")
		out = -out
	LapSpy_soil_skirt.lap("soil_skirt:560")
	return Vector3(out.x, 0.0, out.y)

static func add_triangle(vertices: PackedVector3Array, indices: PackedInt32Array, a: int, b: int, c: int, outward: Vector3) -> void:
	LapSpy_soil_skirt.lap("soil_skirt:563")
	var area: Vector3 = (vertices[b] - vertices[a]).cross(vertices[c] - vertices[a])
	LapSpy_soil_skirt.lap("soil_skirt:564")
	if area.length_squared() < 0.0000001:
		LapSpy_soil_skirt.lap("soil_skirt:565")
		return
	LapSpy_soil_skirt.lap("soil_skirt:566")
	if area.dot(outward) > 0.0:
		LapSpy_soil_skirt.lap("soil_skirt:567")
		indices.append_array(PackedInt32Array([a, c, b]))
	else:
		LapSpy_soil_skirt.lap("soil_skirt:569")
		indices.append_array(PackedInt32Array([a, b, c]))
