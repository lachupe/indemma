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
const RADIAL := 28
const BODY_HALF := HALF - 1.0
const TOWER_HALF := BODY_HALF
const DRUM_ROWS := 11
const DRUM_LEAN := 0.09
const CORBEL := 0.5
const CORBEL_OUT := 0.16
const CORBEL_WEAR := 0.012
const BRICK := Color("f2e2d8")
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
		return Vector2(local.x, local.z).length() <= TOWER_HALF
	return maxf(absf(local.x), absf(local.z)) <= HALF or on_beam(local)

func reach(corner: Vector3) -> Vector3:
	return corner + beams * Grid.SIZE if corner.dot(beams) > 0.0 else corner

func height(local: Vector3) -> float:
	match form:
		HIP:
			return LIFT + rise * clampf(1.0 - maxf(absf(local.x), absf(local.z)) / HALF, 0.0, 1.0)
		CAP:
			return LIFT + rise * clampf((TOWER_HALF - Vector2(local.x, local.z).length()) / (TOWER_HALF - CAP_RADIUS), 0.0, 1.0)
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
	drum(bricks)
	corbel(bricks)
	roof_cone(bricks)
	show(view, bricks, "Bricks", "red_brick")
	var wide := CAP_RADIUS / 6.0
	for i: int in range(12):
		var z := (i - 5.5) * wide
		GroundWayBuilder.box(planks, Vector3(0.0, LIFT + rise - 0.02, z), Vector3.BACK,
				Vector3(2.0 * sqrt(CAP_RADIUS * CAP_RADIUS - z * z), 0.08, wide - 0.02), WOOD.darkened(float(i % 4) * 0.05))

static func on_wheel(turn: int, radius: float, y: float) -> Vector3:
	var angle := TAU * turn / RADIAL
	return Vector3(cos(angle) * radius, y, sin(angle) * radius)

static func wheel_out(turn: int) -> Vector3:
	return on_wheel(turn, 1.0, 0.0).lerp(on_wheel(turn + 1, 1.0, 0.0), 0.5).normalized()

func drum(bricks: SurfaceTool) -> void:
	var foot := LIFT - Grid.LEVEL_HEIGHT
	var row_tall := (Grid.LEVEL_HEIGHT - CORBEL) / DRUM_ROWS
	for row: int in DRUM_ROWS:
		var low := foot + row_tall * row
		for turn: int in RADIAL:
			var tint := BRICK.darkened(float((row * 13 + turn * 7) % 5) * 0.035 + float((turn + row) % 2) * 0.1 + float(row % 3) * 0.04)
			var out := wheel_out(turn)
			var foot_a := on_wheel(turn, TOWER_HALF + DRUM_LEAN, low)
			var foot_b := on_wheel(turn + 1, TOWER_HALF + DRUM_LEAN, low)
			var head_a := on_wheel(turn, TOWER_HALF - DRUM_LEAN, low + row_tall)
			var head_b := on_wheel(turn + 1, TOWER_HALF - DRUM_LEAN, low + row_tall)
			GroundWayBuilder.facet(bricks, foot_a, foot_b, head_b, out, tint)
			GroundWayBuilder.facet(bricks, foot_a, head_b, head_a, out, tint)

func corbel(bricks: SurfaceTool) -> void:
	var under := LIFT - CORBEL
	for turn: int in RADIAL:
		var worn := float((turn * 11) % 5) * CORBEL_WEAR
		var reach_a := TOWER_HALF + CORBEL_OUT - float(((turn * 11) % 5)) * CORBEL_WEAR
		var reach_b := TOWER_HALF + CORBEL_OUT - float((((turn + 1) * 11) % 5)) * CORBEL_WEAR
		var tint := BRICK.lightened(0.04).darkened(worn * 3.0)
		var out := wheel_out(turn)
		var neck_a := on_wheel(turn, TOWER_HALF - DRUM_LEAN, under)
		var neck_b := on_wheel(turn + 1, TOWER_HALF - DRUM_LEAN, under)
		var rim_a := on_wheel(turn, reach_a, under)
		var rim_b := on_wheel(turn + 1, reach_b, under)
		var lip_a := on_wheel(turn, reach_a, LIFT)
		var lip_b := on_wheel(turn + 1, reach_b, LIFT)
		var edge_a := on_wheel(turn, TOWER_HALF, LIFT)
		var edge_b := on_wheel(turn + 1, TOWER_HALF, LIFT)
		GroundWayBuilder.facet(bricks, neck_a, neck_b, rim_b, Vector3.DOWN, tint)
		GroundWayBuilder.facet(bricks, neck_a, rim_b, rim_a, Vector3.DOWN, tint)
		GroundWayBuilder.facet(bricks, rim_a, rim_b, lip_b, out, tint)
		GroundWayBuilder.facet(bricks, rim_a, lip_b, lip_a, out, tint)
		GroundWayBuilder.facet(bricks, lip_a, lip_b, edge_b, Vector3.UP, tint)
		GroundWayBuilder.facet(bricks, lip_a, edge_b, edge_a, Vector3.UP, tint)

func roof_cone(bricks: SurfaceTool) -> void:
	for turn: int in RADIAL:
		var tint := BRICK.darkened(float((turn * 5) % 4) * 0.05 + float(turn % 2) * 0.06)
		var edge_a := on_wheel(turn, TOWER_HALF, LIFT)
		var edge_b := on_wheel(turn + 1, TOWER_HALF, LIFT)
		var top_a := on_wheel(turn, CAP_RADIUS, LIFT + rise)
		var top_b := on_wheel(turn + 1, CAP_RADIUS, LIFT + rise)
		GroundWayBuilder.facet(bricks, edge_a, edge_b, top_b, Vector3.UP, tint)
		GroundWayBuilder.facet(bricks, edge_a, top_b, top_a, Vector3.UP, tint)
		GroundWayBuilder.facet(bricks, Vector3.UP * (LIFT + rise), top_b, top_a, Vector3.UP, tint)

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
