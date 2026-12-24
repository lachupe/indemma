class_name RoofWalk
extends RefCounted

const PLANS := "res://data/house_kit/roof_walks.json"
const NODE := "RoofWalk"
const HIP := "hip"
const PLANKS := "planks"
const CAP := "cap"
const AIR := "air"
const HALF := Grid.SIZE * 0.5
const LIFT := 0.05
const LAP := 0.03
const CAP_RADIUS := 2.4
const RADIAL := 32
const BODY_HALF := HALF - 1.0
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

static func of(catalogue: MapCatalogue, id: String) -> RoofWalk:
	if catalogue == null or catalogue.layout == null or not catalogue.room_table.has(id) or catalogue.layout.storey_of(id) < 1:
		return null
	var row := TypedRead.dict(TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(PLANS)), "rooms"), OverlayKeys.stable_key(catalogue, id))
	return null if row.is_empty() else read(row, catalogue.layout.storey_of(id))

static func read(row: Dictionary, level: int) -> RoofWalk:
	var made := RoofWalk.new()
	made.form = TypedRead.text(row, "form", AIR)
	made.rise = TypedRead.num(row, "rise")
	made.body = TypedRead.int_of(row, "body", -1)
	made.storey = level
	made.beams = towards(TypedRead.text(row, "beams"))
	made.ladder = TypedRead.dict(row, "ladder")
	made.ways = TypedRead.dict(row, "ways")
	return made

static func towards(side: String) -> Vector3:
	var at := Grid.SIDES.find(side)
	return RectIndex.side_normal(at) if at >= 0 else Vector3.ZERO

func walked() -> bool:
	return form != AIR

func on_beam(local: Vector3) -> bool:
	if beams.is_zero_approx():
		return false
	var along := local.dot(beams)
	return along >= HALF and along <= HALF + Grid.SIZE and absf(local.dot(beams.cross(Vector3.UP))) <= BEAM_FOOT

func holds(local: Vector3) -> bool:
	if not walked():
		return false
	if form == CAP:
		return Vector2(local.x, local.z).length() <= HALF
	return maxf(absf(local.x), absf(local.z)) <= HALF or on_beam(local)

func reach(corner: Vector3) -> Vector3:
	return corner + beams * Grid.SIZE if corner.dot(beams) > 0.0 else corner

func height(local: Vector3) -> float:
	match form:
		HIP:
			return LIFT + rise * clampf(1.0 - maxf(absf(local.x), absf(local.z)) / HALF, 0.0, 1.0)
		CAP:
			return LIFT + rise * clampf((HALF - Vector2(local.x, local.z).length()) / (HALF - CAP_RADIUS), 0.0, 1.0)
		PLANKS:
			return LIFT
	return 0.0

func raised(local: Vector3) -> Vector3:
	return Vector3(local.x, height(local), local.z)

func way_at(direction: String) -> Vector3:
	var at := TypedRead.arr(ways, direction)
	return Vector3(TypedRead.num_of(at[0]), 0.0, TypedRead.num_of(at[1])) if at.size() == 2 else Vector3.INF

func build(view: Node3D) -> void:
	if not walked():
		return
	var whole := surface()
	var fine := surface()
	var timber := surface()
	var rungs := surface()
	match form:
		HIP:
			hip(whole, fine)
			show(view, whole, NODE, "slate")
			detail(view, fine, "Courses", "slate")
		PLANKS:
			GroundWayBuilder.box(whole, Vector3.UP * (LIFT - 0.09), Vector3.BACK, Vector3(Grid.SIZE, 0.18, Grid.SIZE), WOOD)
			boards(fine)
			show(view, whole, NODE, "oak")
			detail(view, fine, "Boards", "oak")
		CAP:
			tower(view, whole)
			show(view, whole, NODE, "oak")
	if body >= 0:
		stand_body(view)
	if not beams.is_zero_approx():
		for side: float in [-BEAM_APART, BEAM_APART]:
			GroundWayBuilder.box(timber, beams * Grid.SIZE + beams.cross(Vector3.UP) * side + Vector3.UP * (LIFT - BEAM_DEEP * 0.5), beams,
					Vector3(BEAM_WIDE, BEAM_DEEP, Grid.SIZE + BEAM_BEARING * 2.0), WOOD)
	if not ladder.is_empty():
		stand_ladder(timber, rungs)
		detail(view, rungs, "Rungs", "oak")
	if not beams.is_zero_approx() or not ladder.is_empty():
		show(view, timber, "Timber", "oak")

static func surface() -> SurfaceTool:
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	made.set_smooth_group(-1)
	return made

static func show(view: Node3D, tool: SurfaceTool, label: String, finish: String) -> MeshInstance3D:
	tool.generate_normals()
	return stand(view, GpuReadback.made(tool), label, finish)

static func detail(view: Node3D, tool: SurfaceTool, label: String, finish: String) -> void:
	DrawReach.decor(show(view, tool, label, finish), DETAIL)

static func stand(view: Node3D, mesh: Mesh, label: String, finish: String) -> MeshInstance3D:
	var made := MeshInstance3D.new()
	made.name = label
	made.mesh = mesh
	made.material_override = HouseScans.shared_for(finish)
	view.add_child(made)
	return made

func hip(whole: SurfaceTool, courses: SurfaceTool) -> void:
	for side: int in Grid.SIDES.size():
		var out := RectIndex.side_normal(side)
		var across := out.cross(Vector3.UP)
		GroundWayBuilder.facet(whole, raised((out - across) * HALF), raised((out + across) * HALF), raised(Vector3.ZERO), Vector3.UP, TILE)
		GroundWayBuilder.box(whole, out * (HALF - 0.1) + Vector3.UP * (LIFT - 0.13), across, Vector3(0.2, 0.24, Grid.SIZE), TILE)
		for row: int in range(floori(HALF / COURSE)):
			var low := HALF - COURSE * row
			var tint := TILE.lightened(float((row * 17) % 5) * 0.015)
			var foot_a := raised((out - across) * low) + Vector3.UP * LAP
			var foot_b := raised((out + across) * low) + Vector3.UP * LAP
			var head_a := raised((out - across) * (low - COURSE))
			var head_b := raised((out + across) * (low - COURSE))
			var lip := Vector3.UP * LAP * 2.0
			GroundWayBuilder.facet(courses, foot_a, foot_b, head_b, Vector3.UP, tint)
			GroundWayBuilder.facet(courses, foot_a, head_b, head_a, Vector3.UP, tint)
			GroundWayBuilder.facet(courses, foot_a, foot_b, foot_b - lip, out, tint)
			GroundWayBuilder.facet(courses, foot_a, foot_b - lip, foot_a - lip, out, tint)

static func boards(st: SurfaceTool) -> void:
	for i: int in range(roundi(Grid.SIZE / PLANK)):
		var z := (i + 0.5) * PLANK - HALF
		var tint := WOOD.darkened(float((i * 13) % 7) * 0.02)
		GroundWayBuilder.box(st, Vector3(0.0, LIFT, z), Vector3.BACK, Vector3(Grid.SIZE, LAP, PLANK - 0.02), tint)

func tower(view: Node3D, planks: SurfaceTool) -> void:
	var bricks := surface()
	GpuReadback.append(bricks, ShapeLibrary.make_cylinder(HALF, HALF, Grid.LEVEL_HEIGHT, RADIAL, 1), 0,
			Transform3D(Basis.IDENTITY, Vector3.UP * (LIFT - Grid.LEVEL_HEIGHT * 0.5)))
	GpuReadback.append(bricks, ShapeLibrary.make_cylinder(HALF, CAP_RADIUS, rise, RADIAL, 1), 0,
			Transform3D(Basis.IDENTITY, Vector3.UP * (LIFT + rise * 0.5)))
	stand(view, GpuReadback.made(bricks), "Bricks", "red_brick")
	var wide := CAP_RADIUS / 6.0
	for i: int in range(12):
		var z := (i - 5.5) * wide
		GroundWayBuilder.box(planks, Vector3(0.0, LIFT + rise - 0.02, z), Vector3.BACK,
				Vector3(2.0 * sqrt(CAP_RADIUS * CAP_RADIUS - z * z), 0.08, wide - 0.02), WOOD.darkened(float(i % 4) * 0.05))

func stand_body(view: Node3D) -> void:
	var tall := (storey - body) * Grid.LEVEL_HEIGHT
	if tall <= 0.0:
		return
	var walls := surface()
	for side: int in Grid.SIDES.size():
		var out := RectIndex.side_normal(side)
		var across := out.cross(Vector3.UP) * BODY_HALF
		var middle := out * BODY_HALF
		var down := Vector3.DOWN * tall
		GroundWayBuilder.facet(walls, middle - across, middle + across, middle + across + down, out, Color.WHITE)
		GroundWayBuilder.facet(walls, middle - across, middle + across + down, middle - across + down, out, Color.WHITE)
	show(view, walls, "Body", "stone")

func stand_ladder(rails: SurfaceTool, rungs: SurfaceTool) -> void:
	var out := towards(TypedRead.text(ladder, "side"))
	var across := out.cross(Vector3.UP)
	var tall := TypedRead.int_of(ladder, "storeys", 1) * Grid.LEVEL_HEIGHT
	var foot := out * (HALF + TypedRead.num(ladder, "out")) + across * TypedRead.num(ladder, "aside") + Vector3.DOWN * tall
	for side: float in [-LADDER_HALF, LADDER_HALF]:
		GroundWayBuilder.box(rails, foot + across * side + Vector3.UP * (tall + 0.4) * 0.5, out, Vector3(0.12, tall + 0.4, 0.14), WOOD)
	for rung: int in range(1, floori(tall / RUNG_STEP) + 1):
		GroundWayBuilder.box(rungs, foot + Vector3.UP * rung * RUNG_STEP, out, Vector3(LADDER_HALF * 2.0, 0.07, 0.09), WOOD)

static func route(first: RoofWalk, last: RoofWalk, a: Vector3, b: Vector3) -> PackedVector3Array:
	var points := PackedVector3Array()
	if first == null or last == null or not first.walked() or not last.walked():
		return points
	var level := Vector3(b.x - a.x, 0.0, b.z - a.z)
	var axis := level.normalized()
	if maxf(absf(axis.x), absf(axis.z)) < 0.9999:
		return points
	var spanned := first.beams.is_equal_approx(axis) or last.beams.is_equal_approx(-axis)
	if absf(level.length() - Grid.SIZE * (2.0 if spanned else 1.0)) > 0.01:
		return points
	var climbed := first.form == CAP or last.form == CAP
	if absf(absf(b.y - a.y) - (Grid.LEVEL_HEIGHT if climbed else 0.0)) > 0.02:
		return points
	for i: int in range(1, STEPS + 1):
		points.append(a + first.raised(axis * (HALF * i / STEPS)))
	for i: int in range(STEPS + 1):
		points.append(b + last.raised(-axis * (HALF * (STEPS - i) / STEPS)))
	return points
