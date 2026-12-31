class_name RoofWalk
extends RefCounted
const LapSpy = preload("res://tools/lap_spy.gd")

const PLANS := "res://data/house_kit/roof_walks.json"
const NODE := "RoofWalk"
const HIP := "hip"
const PLANKS := "planks"
const CAP := "cap"
const AIR := "air"
const HALF := Grid.SIZE * 0.5
const LAP := 0.03
const CAP_RADIUS := 2.4
const BODY_HALF := HALF - 1.0
const TOWER_HALF := BODY_HALF
const BEAM_APART := 0.23
const BEAM_WIDE := 0.45
const BEAM_DEEP := 0.4
const BEAM_FOOT := BEAM_APART + BEAM_WIDE * 0.5
const BEAM_BEARING := 0.4
const LADDER_HALF := 0.48
const RUNG_STEP := 0.31
const COURSE := 0.8
const PLANK := 0.4
const DETAIL := 0.6
const STEPS := 16
const WOOD := Color("eee3cf")
const TILE := Color("e6e1d9")

var form: String = AIR
var rise: float = 0.0
var body: int = -1
var storey: int = 0
var beams := Vector3.ZERO
var ladder: Dictionary = {}
var ways: Dictionary = {}

static func proud() -> float:
	LapSpy.lap("roof_walk:38")
	return SurfaceRank.offset(SurfaceRank.Layer.COVER)

static func of(catalogue: MapCatalogue, id: String) -> RoofWalk:
	LapSpy.lap("roof_walk:41")
	if catalogue == null or catalogue.layout == null or not catalogue.room_table.has(id) or catalogue.layout.storey_of(id) < 1:
		LapSpy.lap("roof_walk:42")
		return null
	LapSpy.lap("roof_walk:43")
	var row := TypedRead.dict(TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(PLANS)), "rooms"), OverlayKeys.stable_key(catalogue, id))
	LapSpy.lap("roof_walk:44")
	return null if row.is_empty() else read(row, catalogue.layout.storey_of(id))

static func read(row: Dictionary, level: int) -> RoofWalk:
	LapSpy.lap("roof_walk:47")
	var made := RoofWalk.new()
	LapSpy.lap("roof_walk:48")
	made.form = TypedRead.text(row, "form", AIR)
	LapSpy.lap("roof_walk:49")
	made.rise = TypedRead.num(row, "rise")
	LapSpy.lap("roof_walk:50")
	made.body = TypedRead.int_of(row, "body", -1)
	LapSpy.lap("roof_walk:51")
	made.storey = level
	LapSpy.lap("roof_walk:52")
	made.beams = towards(TypedRead.text(row, "beams"))
	LapSpy.lap("roof_walk:53")
	made.ladder = TypedRead.dict(row, "ladder")
	LapSpy.lap("roof_walk:54")
	made.ways = TypedRead.dict(row, "ways")
	LapSpy.lap("roof_walk:55")
	return made

static func towards(side: String) -> Vector3:
	LapSpy.lap("roof_walk:58")
	var at := Grid.SIDES.find(side)
	LapSpy.lap("roof_walk:59")
	return RectIndex.side_normal(at) if at >= 0 else Vector3.ZERO

func walked() -> bool:
	LapSpy.lap("roof_walk:62")
	return form != AIR

func on_beam(local: Vector3) -> bool:
	LapSpy.lap("roof_walk:65")
	if beams.is_zero_approx():
		LapSpy.lap("roof_walk:66")
		return false
	LapSpy.lap("roof_walk:67")
	var along := local.dot(beams)
	LapSpy.lap("roof_walk:68")
	return along >= HALF and along <= HALF + Grid.SIZE and absf(local.dot(beams.cross(Vector3.UP))) <= BEAM_FOOT

func holds(local: Vector3) -> bool:
	LapSpy.lap("roof_walk:71")
	if not walked():
		LapSpy.lap("roof_walk:72")
		return false
	LapSpy.lap("roof_walk:73")
	if form == CAP:
		LapSpy.lap("roof_walk:74")
		return Vector2(local.x, local.z).length() <= TOWER_HALF
	LapSpy.lap("roof_walk:75")
	return maxf(absf(local.x), absf(local.z)) <= HALF or on_beam(local)

func reach(corner: Vector3) -> Vector3:
	LapSpy.lap("roof_walk:78")
	return corner + beams * Grid.SIZE if corner.dot(beams) > 0.0 else corner

func height(local: Vector3) -> float:
	LapSpy.lap("roof_walk:81")
	match form:
		HIP:
			LapSpy.lap("roof_walk:83")
			return proud() + rise * clampf(1.0 - maxf(absf(local.x), absf(local.z)) / HALF, 0.0, 1.0)
		CAP:
			LapSpy.lap("roof_walk:85")
			return proud() + rise * clampf((TOWER_HALF - Vector2(local.x, local.z).length()) / (TOWER_HALF - CAP_RADIUS), 0.0, 1.0)
		PLANKS:
			LapSpy.lap("roof_walk:87")
			return proud()
	LapSpy.lap("roof_walk:88")
	return 0.0

func raised(local: Vector3) -> Vector3:
	LapSpy.lap("roof_walk:91")
	return Vector3(local.x, height(local), local.z)

func way_at(direction: String) -> Vector3:
	LapSpy.lap("roof_walk:94")
	var at := TypedRead.arr(ways, direction)
	LapSpy.lap("roof_walk:95")
	return Vector3(TypedRead.num_of(at[0]), 0.0, TypedRead.num_of(at[1])) if at.size() == 2 else Vector3.INF

func build(view: Node3D) -> void:
	LapSpy.lap("roof_walk:98")
	if not walked():
		LapSpy.lap("roof_walk:99")
		return
	LapSpy.lap("roof_walk:100")
	var whole := surface()
	LapSpy.lap("roof_walk:101")
	var fine := surface()
	LapSpy.lap("roof_walk:102")
	var timber := surface()
	LapSpy.lap("roof_walk:103")
	var rungs := surface()
	LapSpy.lap("roof_walk:104")
	match form:
		HIP:
			LapSpy.lap("roof_walk:106")
			hip(whole, fine)
			LapSpy.lap("roof_walk:107")
			show(view, whole, NODE, "slate")
			LapSpy.lap("roof_walk:108")
			detail(view, fine, "Courses", "slate")
		PLANKS:
			LapSpy.lap("roof_walk:110")
			GroundWayBuilder.box(whole, Vector3.UP * (proud() - 0.09), Vector3.BACK, Vector3(Grid.SIZE, 0.18, Grid.SIZE), WOOD)
			LapSpy.lap("roof_walk:111")
			boards(fine)
			LapSpy.lap("roof_walk:112")
			show(view, whole, NODE, "oak")
			LapSpy.lap("roof_walk:113")
			detail(view, fine, "Boards", "oak")
		CAP:
			LapSpy.lap("roof_walk:115")
			tower(whole)
			LapSpy.lap("roof_walk:116")
			show(view, whole, NODE, "oak")
	LapSpy.lap("roof_walk:117")
	if body >= 0:
		LapSpy.lap("roof_walk:118")
		stand_body(view)
	LapSpy.lap("roof_walk:119")
	if not beams.is_zero_approx():
		LapSpy.lap("roof_walk:120")
		for side: float in [-BEAM_APART, BEAM_APART]:
			LapSpy.lap("roof_walk:121")
			GroundWayBuilder.box(timber, beams * Grid.SIZE + beams.cross(Vector3.UP) * side + Vector3.UP * (proud() - BEAM_DEEP * 0.5), beams,
					Vector3(BEAM_WIDE, BEAM_DEEP, Grid.SIZE + BEAM_BEARING * 2.0), WOOD)
	LapSpy.lap("roof_walk:123")
	if not ladder.is_empty():
		LapSpy.lap("roof_walk:124")
		stand_ladder(timber, rungs)
		LapSpy.lap("roof_walk:125")
		detail(view, rungs, "Rungs", "oak")
	LapSpy.lap("roof_walk:126")
	if not beams.is_zero_approx() or not ladder.is_empty():
		LapSpy.lap("roof_walk:127")
		show(view, timber, "Timber", "oak")

static func surface() -> SurfaceTool:
	LapSpy.lap("roof_walk:130")
	var made := SurfaceTool.new()
	LapSpy.lap("roof_walk:131")
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy.lap("roof_walk:132")
	made.set_smooth_group(-1)
	LapSpy.lap("roof_walk:133")
	return made

static func show(view: Node3D, tool: SurfaceTool, label: String, finish: String) -> MeshInstance3D:
	LapSpy.lap("roof_walk:136")
	tool.generate_normals()
	LapSpy.lap("roof_walk:137")
	return stand(view, GpuReadback.made(tool), label, finish)

static func detail(view: Node3D, tool: SurfaceTool, label: String, finish: String) -> void:
	LapSpy.lap("roof_walk:140")
	DrawReach.decor(show(view, tool, label, finish), DETAIL)

static func stand(view: Node3D, mesh: Mesh, label: String, finish: String) -> MeshInstance3D:
	LapSpy.lap("roof_walk:143")
	var made := MeshInstance3D.new()
	LapSpy.lap("roof_walk:144")
	made.name = label
	LapSpy.lap("roof_walk:145")
	made.mesh = mesh
	LapSpy.lap("roof_walk:146")
	made.material_override = HouseScans.shared_for(finish)
	LapSpy.lap("roof_walk:147")
	view.add_child(made)
	LapSpy.lap("roof_walk:148")
	return made

func hip(whole: SurfaceTool, courses: SurfaceTool) -> void:
	LapSpy.lap("roof_walk:151")
	for side: int in Grid.SIDES.size():
		LapSpy.lap("roof_walk:152")
		var out := RectIndex.side_normal(side)
		LapSpy.lap("roof_walk:153")
		var across := out.cross(Vector3.UP)
		LapSpy.lap("roof_walk:154")
		GroundWayBuilder.facet(whole, raised((out - across) * HALF), raised((out + across) * HALF), raised(Vector3.ZERO), Vector3.UP, TILE)
		LapSpy.lap("roof_walk:155")
		GroundWayBuilder.box(whole, out * (HALF - 0.1) + Vector3.UP * (proud() - 0.13), across, Vector3(0.2, 0.24, Grid.SIZE), TILE)
		LapSpy.lap("roof_walk:156")
		for row: int in range(floori(HALF / COURSE)):
			LapSpy.lap("roof_walk:157")
			var low := HALF - COURSE * row
			LapSpy.lap("roof_walk:158")
			var tint := TILE.lightened(float((row * 17) % 5) * 0.015)
			LapSpy.lap("roof_walk:159")
			var foot_a := raised((out - across) * low) + Vector3.UP * LAP
			LapSpy.lap("roof_walk:160")
			var foot_b := raised((out + across) * low) + Vector3.UP * LAP
			LapSpy.lap("roof_walk:161")
			var head_a := raised((out - across) * (low - COURSE))
			LapSpy.lap("roof_walk:162")
			var head_b := raised((out + across) * (low - COURSE))
			LapSpy.lap("roof_walk:163")
			var lip := Vector3.UP * LAP * 2.0
			LapSpy.lap("roof_walk:164")
			GroundWayBuilder.facet(courses, foot_a, foot_b, head_b, Vector3.UP, tint)
			LapSpy.lap("roof_walk:165")
			GroundWayBuilder.facet(courses, foot_a, head_b, head_a, Vector3.UP, tint)
			LapSpy.lap("roof_walk:166")
			GroundWayBuilder.facet(courses, foot_a, foot_b, foot_b - lip, out, tint)
			LapSpy.lap("roof_walk:167")
			GroundWayBuilder.facet(courses, foot_a, foot_b - lip, foot_a - lip, out, tint)

static func boards(st: SurfaceTool) -> void:
	LapSpy.lap("roof_walk:170")
	for i: int in range(roundi(Grid.SIZE / PLANK)):
		LapSpy.lap("roof_walk:171")
		var z := (i + 0.5) * PLANK - HALF
		LapSpy.lap("roof_walk:172")
		var tint := WOOD.darkened(float((i * 13) % 7) * 0.02)
		LapSpy.lap("roof_walk:173")
		GroundWayBuilder.box(st, Vector3(0.0, proud(), z), Vector3.BACK, Vector3(Grid.SIZE, LAP, PLANK - 0.02), tint)

func tower(planks: SurfaceTool) -> void:
	LapSpy.lap("roof_walk:176")
	var wide := CAP_RADIUS / 6.0
	LapSpy.lap("roof_walk:177")
	for i: int in range(12):
		LapSpy.lap("roof_walk:178")
		var z := (i - 5.5) * wide
		LapSpy.lap("roof_walk:179")
		GroundWayBuilder.box(planks, Vector3(0.0, proud() + rise - 0.02, z), Vector3.BACK,
				Vector3(2.0 * sqrt(CAP_RADIUS * CAP_RADIUS - z * z), 0.08, wide - 0.02), WOOD.darkened(float(i % 4) * 0.05))

func stand_body(view: Node3D) -> void:
	LapSpy.lap("roof_walk:183")
	var tall := (storey - body) * Grid.LEVEL_HEIGHT
	LapSpy.lap("roof_walk:184")
	if tall <= 0.0:
		LapSpy.lap("roof_walk:185")
		return
	LapSpy.lap("roof_walk:186")
	var walls := surface()
	LapSpy.lap("roof_walk:187")
	for side: int in Grid.SIDES.size():
		LapSpy.lap("roof_walk:188")
		var out := RectIndex.side_normal(side)
		LapSpy.lap("roof_walk:189")
		var across := out.cross(Vector3.UP) * BODY_HALF
		LapSpy.lap("roof_walk:190")
		var middle := out * BODY_HALF
		LapSpy.lap("roof_walk:191")
		var down := Vector3.DOWN * tall
		LapSpy.lap("roof_walk:192")
		GroundWayBuilder.facet(walls, middle - across, middle + across, middle + across + down, out, Color.WHITE)
		LapSpy.lap("roof_walk:193")
		GroundWayBuilder.facet(walls, middle - across, middle + across + down, middle - across + down, out, Color.WHITE)
	LapSpy.lap("roof_walk:194")
	show(view, walls, "Body", "stone")

func stand_ladder(rails: SurfaceTool, rungs: SurfaceTool) -> void:
	LapSpy.lap("roof_walk:197")
	var out := towards(TypedRead.text(ladder, "side"))
	LapSpy.lap("roof_walk:198")
	var across := out.cross(Vector3.UP)
	LapSpy.lap("roof_walk:199")
	var tall := TypedRead.int_of(ladder, "storeys", 1) * Grid.LEVEL_HEIGHT
	LapSpy.lap("roof_walk:200")
	var foot := out * (HALF + TypedRead.num(ladder, "out")) + across * TypedRead.num(ladder, "aside") + Vector3.DOWN * tall
	LapSpy.lap("roof_walk:201")
	for side: float in [-LADDER_HALF, LADDER_HALF]:
		LapSpy.lap("roof_walk:202")
		GroundWayBuilder.box(rails, foot + across * side + Vector3.UP * (tall + 0.4) * 0.5, out, Vector3(0.12, tall + 0.4, 0.14), WOOD)
	LapSpy.lap("roof_walk:203")
	for rung: int in range(1, floori(tall / RUNG_STEP) + 1):
		LapSpy.lap("roof_walk:204")
		GroundWayBuilder.box(rungs, foot + Vector3.UP * rung * RUNG_STEP, out, Vector3(LADDER_HALF * 2.0, 0.07, 0.09), WOOD)

static func route(first: RoofWalk, last: RoofWalk, a: Vector3, b: Vector3) -> PackedVector3Array:
	LapSpy.lap("roof_walk:207")
	var points := PackedVector3Array()
	LapSpy.lap("roof_walk:208")
	if first == null or last == null or not first.walked() or not last.walked():
		LapSpy.lap("roof_walk:209")
		return points
	LapSpy.lap("roof_walk:210")
	var level := Vector3(b.x - a.x, 0.0, b.z - a.z)
	LapSpy.lap("roof_walk:211")
	var axis := level.normalized()
	LapSpy.lap("roof_walk:212")
	if maxf(absf(axis.x), absf(axis.z)) < 0.9999:
		LapSpy.lap("roof_walk:213")
		return points
	LapSpy.lap("roof_walk:214")
	var spanned := first.beams.is_equal_approx(axis) or last.beams.is_equal_approx(-axis)
	LapSpy.lap("roof_walk:215")
	if absf(level.length() - Grid.SIZE * (2.0 if spanned else 1.0)) > 0.01:
		LapSpy.lap("roof_walk:216")
		return points
	LapSpy.lap("roof_walk:217")
	var climbed := first.form == CAP or last.form == CAP
	LapSpy.lap("roof_walk:218")
	if absf(absf(b.y - a.y) - (Grid.LEVEL_HEIGHT if climbed else 0.0)) > 0.02:
		LapSpy.lap("roof_walk:219")
		return points
	LapSpy.lap("roof_walk:220")
	for i: int in range(1, STEPS + 1):
		LapSpy.lap("roof_walk:221")
		points.append(a + first.raised(axis * (HALF * i / STEPS)))
	LapSpy.lap("roof_walk:222")
	for i: int in range(STEPS + 1):
		LapSpy.lap("roof_walk:223")
		points.append(b + last.raised(-axis * (HALF * (STEPS - i) / STEPS)))
	LapSpy.lap("roof_walk:224")
	return points
