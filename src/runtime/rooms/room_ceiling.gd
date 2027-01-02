extends RefCounted

const DwarvenHall = preload("res://src/runtime/rooms/dwarven_hall.gd")
const GradedHall = preload("res://src/runtime/rooms/graded_hall.gd")
const DwarvenFront = preload("res://src/runtime/rooms/dwarven_front.gd")
const CeilingShaft = preload("res://src/runtime/rooms/ceiling_shaft.gd")


const ROCK: String = "rock"
const HEWN: String = "hewn"
const CUT: String = "cut"
const VAULT: String = "vault"
const TIMBER: String = "timber"
const ROCKY: Array[String] = [ROCK, CUT]
const SEAM_LEAST: float = 0.06

const WALL: String = "wall"
const OPEN: String = "open"
const HOLED: String = "holed"
const HALF: String = "half"
const MOUTH: String = "mouth"

const VARIANTS: int = 5
const BUILT_VARIANTS: int = 2

const ROOF_SAID: Array[String] = ["desc", "stated", "named"]

const TUCK: float = 0.12
const SIDE_INSET: float = 0.02
const SEAM_DARK_INSET: float = 0.3
const SEAM_LAP := Vector2(0.6, 1.2)
const DROOP: float = 0.45
const MOUTH_DROOP: float = 0.8
const DROOP_REACH: float = 0.3
const STOREY_GAP: float = 0.12
const RISE: Dictionary = {ROCK: 1.1, CUT: 0.45, HEWN: 1.3, VAULT: 1.0, TIMBER: 0.0}
const LARGE_RISE: Dictionary = {ROCK: 2.9, CUT: 1.0, HEWN: 3.0, VAULT: 1.6, TIMBER: 0.0}
const MAX_SKIRT: float = 1.3
const LOWEST_TIP: float = 2.75
const RUN_STANDS: float = 2.0
const RUN_SHORT: float = 0.02
const RUN_BEHIND: float = 0.45
const LIP: float = 0.1
const FACE_OVER: float = 0.35
const SIDE_SNAP: float = 2.0
const SHAFT_RISE: float = 1.3
const SHAFT_FOOT: float = 0.06
const PLANKS: int = 50
const HOLES: Array[Array] = [
	[Vector3i(-5, 8, 5), Vector3i(1, 21, 4), Vector3i(-2, 36, 5), Vector3i(3, 41, 3)],
	[Vector3i(2, 7, 4), Vector3i(-5, 19, 5), Vector3i(3, 30, 5), Vector3i(-3, 40, 3)],
]

const CEILINGS: String = "res://data/house_kit/ceilings.json"
const STRONGHOLDS: StringName = &"stone_strongholds"
const CeilingRubble = preload("res://src/runtime/rooms/ceiling_rubble.gd")
const BrokenVault = preload("res://src/runtime/rooms/broken_vault.gd")
const PLANK_SHADER := preload("res://src/runtime/world/shaders/ceiling_boards.gdshader")
const BOARD := Color(0.37, 0.28, 0.19)
const BEAM := Color(0.25, 0.19, 0.14)
const GAP := Color(0.10, 0.08, 0.06)
const PLAIN_ROCK := Color(0.30, 0.30, 0.31)
const PLAIN_STONE := Color(0.44, 0.43, 0.40)

const NORMALS: Array[Vector3] = [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK]

static var _meshes: Dictionary[String, ArrayMesh] = {}
static var _swatches: Dictionary[String, Vector2] = {}
static var _outlines: Dictionary[String, Dictionary] = {}
static var _outline_frame: int = -1
static var _outline_source: String = ""
static var _said: Dictionary = {}
static func build(view: MapRoomView, catalogue: MapCatalogue = null, overlay: MapOverlay = null) -> MeshInstance3D:
	var plan: Dictionary = plan_for(view, catalogue, overlay)
	var scale: float = float(plan["scale"])
	var node := MeshInstance3D.new()
	node.name = "Ceiling"
	if catalogue != null and HouseKitRoofs.clear_ceiling(catalogue, view.id):
		node.set_meta("ceiling_kind", plan["kind"])
		node.set_meta("ceiling_plan", plan)
		return node
	node.mesh = lifted(mesh_for(plan), view.ground_facts.relief, int(plan["turn"]), scale)
	node.material_override = material_for(view, plan)
	var art: Material = ceiling_art(view, catalogue, plan)
	var skirt_look: Material = node.material_override if art == null or bool(plan.get("painted", false)) else art
	if art != null and bool(plan.get("painted", false)) and node.mesh != null and node.mesh.get_surface_count() > 1:
		node.set_surface_override_material(0, art)
		node.set_surface_override_material(1, node.material_override)
		node.material_override = null
	elif art != null:
		node.material_override = art
	DrawReach.none(node)
	node.rotation.y = float(plan["turn"]) * PI / 2.0
	node.scale = Vector3(1.0, scale, 1.0)
	node.set_meta("ceiling_kind", plan["kind"])
	node.set_meta("ceiling_plan", plan)
	if bool(plan.get("unseen", false)) and overlay != null and catalogue != null \
			and overlay.resolve(catalogue, view.id).get("envelope") is Dictionary:
		node.mesh = null
		node.set_meta("envelope_dark", true)
		return node
	var caves: Array[String] = []
	var face: ArrayMesh = seam_face(plan, caves)
	if face != null:
		var closing := MeshInstance3D.new()
		closing.name = SEAM_FACE
		closing.mesh = lifted(face, view.ground_facts.relief, int(plan["turn"]), scale)
		var unseen: bool = bool(plan.get("unseen", false))
		var first: int = closing.mesh.get_surface_count() - caves.size()
		for i: int in range(first):
			closing.set_surface_override_material(i, CaveLight.lost_face() if unseen else skirt_look)
		for i: int in range(caves.size()):
			var rock: Material = RockMass.shell_face(catalogue, caves[i])
			if rock == null:
				rock = view.face_material() if unseen else skirt_look
			closing.set_surface_override_material(first + i, rock)
		DrawReach.none(closing)
		node.add_child(closing)
	var stones_down: ArrayMesh = fallen_stones(plan)
	if stones_down != null:
		var heap := MeshInstance3D.new()
		heap.name = FALLEN_STONES
		heap.mesh = lifted(stones_down, view.ground_facts.relief, int(plan["turn"]), scale)
		heap.material_override = material_for(view, plan) if not str(plan.get("picture", "")).is_empty() \
				else MaterialLibrary.standard(PLAIN_STONE * view.kit_tint.lerp(Color.WHITE, 0.6), 1.0, MaterialLibrary.VERTEX_COLOURS)
		DrawReach.none(heap)
		node.add_child(heap)
	var veil: ArrayMesh = dark_veil(plan)
	if veil != null:
		var hung := MeshInstance3D.new()
		hung.name = VEIL
		hung.mesh = lifted(veil, view.ground_facts.relief, int(plan["turn"]), scale)
		hung.material_override = CaveLight.lost_veil()
		DrawReach.none(hung)
		hung.sorting_offset = VEIL_AFTER
		node.add_child(hung)
	if TypedRead.flag(plan, "dwarven"):
		const DwarvenGalleries = preload("res://src/runtime/rooms/dwarven_galleries.gd")
		DwarvenGalleries.build(node, view, catalogue, plan)
	const SilverChains = preload("res://src/runtime/rooms/silver_chains.gd")
	SilverChains.build(node, view, catalogue, overlay, plan)
	DwarvenFront.close(node, view, catalogue, overlay, plan)
	return node

static func refresh_columns(view: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var node := view.ceiling
	if node == null or node.mesh == null:
		return
	var plan := plan_for(view, catalogue, overlay)
	if not ribbed(plan):
		return
	node.mesh = lifted(mesh_for(plan), view.ground_facts.relief, TypedRead.int_of(plan, "turn"), TypedRead.num(plan, "scale"))
	node.set_meta("ceiling_plan", plan)

static func height_over(view: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay, point: Vector3, column: bool = false) -> float:
	return height_of_plan(view, plan_for(view, catalogue, overlay), point, column)

static func height_of_plan(view: MapRoomView, plan: Dictionary, point: Vector3, column: bool = false) -> float:
	var own: Vector3 = Basis(Vector3.UP, -float(plan["turn"]) * PI / 2.0) * point
	var height: float = float(plan["edge"])
	if not bool(plan.get("unseen", false)):
		var kind: String = str(plan["kind"])
		var within: Rect2 = plan.get("within", Rect2())
		if within.has_area() and kind != TIMBER:
			own = (own - Vector3(within.get_center().x, 0.0, within.get_center().y)) * Vector3(Grid.SIZE / within.size.x, 1.0, Grid.SIZE / within.size.y)
		match ROCK if ROCKY.has(kind) else kind:
			ROCK:
				height = rock_drawn(view, plan, own)
			HEWN, VAULT:
				height = dome_height(plan, own.x, own.z) if bool(plan.get("domed", false)) else course_height(plan, own.z)
	var top := height * TypedRead.num(plan, "scale")
	if column and ribbed(plan):
		top = bearing_height(plan, own, height) * TypedRead.num(plan, "scale")
		top += GroundHeight.room_lift_at(view.ground_facts.relief, Vector2(point.x, point.z))
	return top

static func plan_for(view: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay) -> Dictionary:
	var mapped: bool = catalogue != null and overlay != null and catalogue.room_table.has(view.id)
	var scale: float = scale_of_view(view, catalogue)
	var outline: Dictionary = outline_of(catalogue, overlay, view.id, view.boundary_styles) if mapped \
		else outline_of_view(view)
	var kind: String = outline["kind"]
	var edge: float = outline["edge"]
	if mapped and WholeHouse.is_open(catalogue, view.id):
		edge = TypedRead.num(WholeHouse.plan_of(catalogue, view.id), "wall_top") / scale
	elif mapped and WholeHouse.is_small(catalogue, view.id):
		edge = minf(edge, TypedRead.num(WholeHouse.plan_of(catalogue, view.id), "wall_top") / scale)
		outline = outline.merged({"tops": (outline["tops"] as Array).map(func(top: float) -> float: return minf(top, edge))}, true)
	var rise: float = outline["rise"]
	var room_sides: Array = outline["sides"]
	var seed: int = absi(view.id.hash())
	var vaulted: bool = kind == HEWN or kind == VAULT
	var room_through: Array[bool] = [false, false, false, false]
	var beams: int = int(outline.get("beams", -1))
	var hall_id: String = str(outline.get("hall_id", ""))
	var lower: Array[float] = [-1.0, -1.0, -1.0, -1.0]
	if mapped:
		for side: int in range(4):
			if room_sides[side] != OPEN:
				continue
			var beyond: String = str(outline["across"][side])
			if beyond.is_empty():
				continue
			var theirs: Dictionary = outline_of(catalogue, overlay, beyond)
			var their_top: float = float(theirs["tops"][(side + 2) % 4]) * MapLayout.room_scale(catalogue.layout, beyond) \
				+ floor_of(catalogue, beyond) - floor_of(catalogue, view.id)
			var kit: bool = kit_roofed(catalogue, beyond)
			if not kit:
				their_top = minf(their_top, standard_edge() * scale + floor_of(catalogue, beyond) - floor_of(catalogue, view.id))
			if kit and not hall_id.is_empty() and str(theirs.get("hall_id", "")) == hall_id and vaults_level(catalogue, view.id, outline, beyond, theirs) and str(theirs["kind"]) != TIMBER \
					and (str(theirs["kind"]) in ROCKY) == (kind in ROCKY) and drawn_alike(catalogue, view.id, beyond, side):
				room_through[side] = true
			elif their_top < float(outline["tops"][side]) * scale - SEAM_LEAST:
				lower[side] = their_top / scale
	var roofs: Array[float] = [-1.0, -1.0, -1.0, -1.0]
	for side: int in range(4):
		var seam: Vector2 = TileStore.of(catalogue).seam_of(view.id, side) if mapped and room_sides[side] == OPEN else Vector2.ZERO
		if seam != Vector2.ZERO:
			lower[side] = minf(seam.x / scale, lower[side] if lower[side] >= 0.0 else float(outline["tops"][side]))
			roofs[side] = seam.y / scale
	if (vaulted or beams >= 0) and mapped:
		for side: int in range(4):
			if room_through[side] or room_sides[side] != OPEN or side % 2 != (int(outline["axis"]) if vaulted else beams):
				continue
			var beyond: String = str(outline["across"][side])
			if beyond.is_empty() or not kit_roofed(catalogue, beyond):
				continue
			var built: MapRoomView = view.drawn_view_of.call(beyond) if view.drawn_view_of.is_valid() else null
			var theirs: Dictionary = outline_of(catalogue, overlay, beyond,
				built.boundary_styles if built != null else [])
			if vaulted:
				room_through[side] = not bool(outline.get("domed", false)) and not bool(theirs.get("domed", false)) \
					and str(theirs["kind"]) in [HEWN, VAULT] and int(theirs["axis"]) == int(outline["axis"]) \
					and is_equal_approx(float(theirs["rise"]), rise) and is_equal_approx(float(theirs["edge"]), edge) \
					and str(theirs.get("hall_id", "")) == hall_id \
					and drawn_alike(catalogue, view.id, beyond, side, not hall_id.is_empty() and theirs["sides"][(side + 2) % 4] == OPEN)
			else:
				room_through[side] = str(theirs["kind"]) == TIMBER and int(theirs.get("beams", -1)) == beams \
					and is_equal_approx(float(theirs["edge"]), edge) and drawn_alike(catalogue, view.id, beyond, side)
	var look: String = str(outline.get("look", ""))
	var family: String = "natural" if ROCKY.has(kind) else "worked"
	var room_hole := Rect2()
	var up: Dictionary = view.anchors.get("exit:up", {})
	if "up" in view.vertical_exits and WayShape.drawn_room_end(up) and WayShape.top_of(up, "up") > edge - 0.4:
		room_hole = opening_for(WayShape.stairwell_rect("up", up), up)
	var skirts: Array[float] = []
	var seam_skirts: Array[float] = [-1.0, -1.0, -1.0, -1.0]
	var relief: PackedFloat32Array = view.ground_facts.relief
	var run_skirts: Array[Array] = [[], [], [], []]
	for side: int in range(4):
		var top: float = RoomSides.side_top(view, side, false)
		if top > 0.0:
			top -= GroundHeight.room_lift_at(relief, Vector2(NORMALS[side].x, NORMALS[side].z) * Grid.SIZE * 0.5)
			top /= scale
		var skirt: float = skirt_start(top, float(outline["tops"][side]), float(outline.get("lift", 0.0)), family == "worked" and room_sides[side] == WALL, lower[side])
		if roofs[side] >= 0.0:
			seam_skirts[side] = skirt
			skirts.append(-1.0)
		else:
			skirts.append(skirt)
			if lower[side] < 0.0:
				run_skirts[side] = skirts_of_runs(RoomBuild.runs_of(catalogue, RoomBuild.side(view, side)), RoomBuild.side(view, side).has("storey_top"), float(outline["tops"][side]), scale, skirt)
	var dark_aprons: Array[float] = [-1.0, -1.0, -1.0, -1.0]
	if bool(outline.get("unseen", false)):
		for side: int in range(4):
			if room_sides[side] == OPEN and lower[side] >= 0.0:
				dark_aprons[side] = snappedf(lower[side] - 0.3, 0.05)
	var turns: Array[int] = [0, 1, 2, 3]
	if vaulted:
		turns.assign([int(outline["axis"]), int(outline["axis"]) + 2])
	elif beams >= 0:
		turns.assign([beams + 1, posmod(beams + 3, 4)])
	var best: String = ""
	var even: Array[int] = []
	for candidate: int in turns:
		var arranged: String = ""
		for m: int in range(4):
			arranged += "%s%d," % [room_sides[posmod(m - candidate, 4)], int(room_through[posmod(m - candidate, 4)])]
		if even.is_empty() or arranged < best:
			best = arranged
			even.clear()
		if arranged == best:
			even.append(candidate)
	var turn: int = even[(seed / VARIANTS) % even.size()]
	var sides: Array[String] = []
	var through: Array[bool] = []
	var fitted := vaulted and DwarvenHall.fitted(view, catalogue)
	var crags := kind == ROCK and mapped and edge > 5.0 and DwarvenHall.selected(catalogue, view.id, WallKits.row("dwarven"))
	var ruby := fitted and mapped and TypedRead.text(TypedRead.dict(overlay.resolve(catalogue, view.id), "materials"), "floor_look") == "ruby"
	var columns: Array[Dictionary] = []
	if fitted and mapped:
		columns = overlay.room_items(catalogue, view.id, false)
		for side: int in 4:
			if room_sides[side] != WALL and run_skirts[side].is_empty():
				run_skirts[side] = grade_returns(catalogue, view.id, side)
	var stations: Array[float] = []
	if fitted:
		stations = DwarvenHall.column_stations(columns, turn, view.loose_hall_columns)
	var loose := fitted and (not view.loose_hall_columns.is_empty() or columns.any(DwarvenHall.loose_column))
	var openings := 0
	for m: int in range(4):
		sides.append(str(room_sides[posmod(m - turn, 4)]))
		through.append(room_through[posmod(m - turn, 4)])
		if fitted and m in [1, 3]:
			var side := posmod(m - turn, 4)
			var closure := BakedEdges.closure_on(catalogue, view.id, side)
			var open := side < view.open_sides.size() and view.open_sides[side]
			if open or view.doors.has(Grid.SIDES[side]) or bool(closure["opening"]) or bool(closure["door"]):
				openings |= 1 << m
	var plan := {"skirts": skirts, "run_skirts": run_skirts, "seam_skirts": seam_skirts, "seam_roofs": roofs, "seam_across": outline.get("across", []), "scale": scale,
		"stretch": catalogue.layout.dims_of(view.id) if mapped else Vector2.ONE,
		"crags": crags, "dwarven": fitted, "dwarven_openings": openings, "ruby": ruby, "brackets_only": view.ground_facts.on_slope,
		"kind": kind, "edge": snappedf(edge, 0.01), "rise": snappedf(rise, 0.05),
		"column_stations": stations, "loose_columns": loose,
		"variant": seed % (VARIANTS if ROCKY.has(kind) else BUILT_VARIANTS), "turn": turn,
		"family": family, "look": look, "picture": "" if bool(outline.get("unseen", false)) else stone_picture(view, catalogue, overlay, kind, look, bool(outline.get("domed", false))), "board": look_colour(look, "board", BOARD), "beam": look_colour(look, "beam", BEAM),
		"hole": turn_rect(room_hole, -turn), "room_hole": room_hole,
		"within": turn_rect(HouseInside.body_in(catalogue, view.id), -turn) if mapped else Rect2(),
		"shaft_top": CeilingShaft.rise_over(view, catalogue, up, scale) if room_hole.has_area() else 0.0,
		"shaft_dark": room_hole.has_area() and CeilingShaft.into_dark(view, catalogue),
		"large": outline["large"], "cap": outline["cap"],
		"sides": sides, "through": through, "room_sides": room_sides.duplicate(),
		"axis": outline["axis"], "lift": outline.get("lift", 0.0), "tops": outline["tops"],
		"unseen": outline.get("unseen", false),
		"dark_aprons": dark_aprons,
		"hall": turn_rect(outline["hall"], -turn), "hall_id": hall_id,
		"domed": bool(outline.get("domed", false)),
		"roof": BakedRooms.roof_state(catalogue, view.id) if mapped else "",
		"open_side": OverlaySchema.ROOF_SIDES.find(BakedRooms.roof_open_side(catalogue, view.id)) if mapped else -1,
		"painted": vaulted and mapped and not ceiling_picture(view, catalogue, bool(outline.get("unseen", false))).is_empty(),
	}
	if fitted and mapped:
		GradedHall.fit(view, catalogue, plan)
	return plan

static func grade_returns(catalogue: MapCatalogue, id: String, side: int) -> Array:
	var layout := catalogue.layout
	var leads := catalogue.room_table.leads(id, Grid.SIDES[side])
	if leads.size() != 1 or layout.ground == null:
		return []
	var other: String = leads[0]
	if not catalogue.room_table.has(other) or layout.frame_of(other) != layout.frame_of(id) or layout.storey_of(other) == layout.storey_of(id):
		return []
	if not (layout.ground.on_slope(id) or layout.ground.on_slope(other)):
		return []
	return returns_at(layout.rect_of(id), layout.rect_of(other), side)

static func returns_at(here: Rect2, there: Rect2, side: int) -> Array:
	var runs: Array[Vector3] = []
	if not is_equal_approx(RectIndex.side_line(here, side), RectIndex.side_line(there, (side + 2) % 4)):
		return runs
	var span := RectIndex.side_span(here, side)
	var passable := RectIndex.overlap_along(here, there, side)
	if passable.y <= passable.x or span.y <= span.x:
		return runs
	var half := Grid.SIZE * 0.5
	var hole := (passable - Vector2.ONE * span.x) * Grid.SIZE / (span.y - span.x) - Vector2.ONE * half
	if side >= 2:
		hole = Vector2(-hole.y, -hole.x)
	if hole.x > -half + 0.01:
		runs.append(Vector3(-half, hole.x, -0.15))
	if hole.y < half - 0.01:
		runs.append(Vector3(hole.y, half, -0.15))
	return runs

static func same_span(a: Rect2, b: Rect2, side: int) -> bool:
	var opposite := (side + 2) % 4
	return is_equal_approx(RectIndex.side_line(a, side), RectIndex.side_line(b, opposite)) \
		and aligned(a, b, side) and aligned(b, a, opposite)

static func drawn_alike(catalogue: MapCatalogue, id: String, beyond: String, side: int, shared_vault: bool = false) -> bool:
	var layout: MapLayout = catalogue.layout
	var a := layout.rect_of(id)
	var b := layout.rect_of(beyond)
	if not a.size.is_equal_approx(b.size):
		if not shared_vault or not same_span(a, b, side) or not DwarvenHall.fitted_edge(catalogue, PackedStringArray([id, beyond])):
			return false
	return is_equal_approx(MapLayout.room_scale(layout, id), MapLayout.room_scale(layout, beyond)) \
		and aligned(a, b, side) \
		and absf(floor_of(catalogue, id) - floor_of(catalogue, beyond)) <= SEAM_LEAST

static func skirt_start(top: float, meets: float, lift: float, reaches_wall: bool, lower: float) -> float:
	if lower >= 0.0:
		return snappedf(lower - 0.05, 0.05)
	var most: float = INF if lift > 0.0 or reaches_wall else MAX_SKIRT
	return snappedf(maxf(top - 0.05, meets - most), 0.05) if top > 0.0 and top < meets - 0.1 else -1.0

static func skirts_of_runs(runs: Array, storeyed: bool, meets: float, scale: float, whole: float) -> Array:
	var made: Array = []
	if storeyed:
		return made
	for run: Array in runs:
		var top: float = float(run[2]) / scale
		if top < RUN_STANDS or top >= meets - RUN_SHORT:
			continue
		var bottom: float = snappedf(top - RUN_BEHIND, 0.05)
		if whole < 0.0 or bottom < whole:
			made.append(Vector3(float(run[0]), float(run[1]), bottom))
	return made

static func vault_level(catalogue: MapCatalogue, id: String, outline: Dictionary) -> float:
	return floor_of(catalogue, id) + float(outline["edge"]) * MapLayout.room_scale(catalogue.layout, id)

static func vaults_level(catalogue: MapCatalogue, id: String, outline: Dictionary, beyond: String, theirs: Dictionary) -> bool:
	return absf(vault_level(catalogue, id, outline) - vault_level(catalogue, beyond, theirs)) < SEAM_LEAST

static func floor_of(catalogue: MapCatalogue, id: String) -> float:
	return catalogue.layout.ground.stand_height(id) if catalogue.layout.ground != null else 0.0

static func aligned(rect: Rect2, other: Rect2, side: int) -> bool:
	var along: Vector2 = RectIndex.overlap_along(rect, other, side)
	return along.y - along.x >= (rect.size.y if side % 2 == 0 else rect.size.x) - 0.01

static func lifted(mesh: ArrayMesh, relief: PackedFloat32Array, turn: int, scale: float = 1.0) -> ArrayMesh:
	if mesh == null or not relief_lifts(relief):
		return mesh
	var result := ArrayMesh.new()
	for surface: int in range(mesh.get_surface_count()):
		var arrays: Array = lifted_arrays(GpuReadback.arrays(mesh, surface), relief, turn, scale)
		GpuReadback.add_held(result, Mesh.PRIMITIVE_TRIANGLES, arrays)
	return result

static func relief_lifts(relief: PackedFloat32Array) -> bool:
	if relief.size() < ReliefMaths.LIFT_AT + 9:
		return false
	for k: int in range(9):
		if absf(relief[ReliefMaths.LIFT_AT + k]) > 0.005:
			return true
	return false

static func lifted_arrays(flat: Array, relief: PackedFloat32Array, turn: int, scale: float) -> Array:
	var basis := Basis(Vector3.UP, float(turn) * PI / 2.0)
	var arrays: Array = finer(flat, LIFT_SPAN)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i: int in range(points.size()):
		var at: Vector3 = basis * points[i]
		points[i].y += GroundHeight.room_lift_at(relief, Vector2(at.x, at.z)) / scale
	arrays[Mesh.ARRAY_VERTEX] = points
	return arrays

const LIFT_SPAN: float = 4.0

static func finer(arrays: Array, span: float) -> Array:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] is PackedVector3Array else PackedVector3Array()
	var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR] if arrays[Mesh.ARRAY_COLOR] is PackedColorArray else PackedColorArray()
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV] if arrays[Mesh.ARRAY_TEX_UV] is PackedVector2Array else PackedVector2Array()
	var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] is PackedInt32Array else PackedInt32Array(range(points.size()))
	var tangents: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT] if arrays[Mesh.ARRAY_TANGENT] is PackedFloat32Array else PackedFloat32Array()
	for kind: int in [Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS, Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1]:
		if arrays[kind] != null:
			return arrays
	var limit: float = span * span
	for pass_number: int in range(6):
		var next := PackedInt32Array()
		var cut: bool = false
		for t: int in range(0, order.size() - 2, 3):
			var corner: Array[int] = [order[t], order[t + 1], order[t + 2]]
			var middle: Array[int] = [-1, -1, -1]
			var cuts: int = 0
			for e: int in range(3):
				var a: Vector3 = points[corner[e]]
				var b: Vector3 = points[corner[(e + 1) % 3]]
				if (a.x - b.x) * (a.x - b.x) + (a.z - b.z) * (a.z - b.z) <= limit:
					continue
				middle[e] = points.size()
				points.append((a + b) * 0.5)
				if not normals.is_empty():
					normals.append(((normals[corner[e]] + normals[corner[(e + 1) % 3]]) * 0.5).normalized())
				if not colours.is_empty():
					colours.append(colours[corner[e]].lerp(colours[corner[(e + 1) % 3]], 0.5))
				if not uvs.is_empty():
					uvs.append((uvs[corner[e]] + uvs[corner[(e + 1) % 3]]) * 0.5)
				if not tangents.is_empty():
					for k: int in range(4):
						tangents.append((tangents[corner[e] * 4 + k] + tangents[corner[(e + 1) % 3] * 4 + k]) * 0.5)
				cuts += 1
			if cuts == 0:
				next.append_array(PackedInt32Array(corner))
				continue
			cut = true
			if cuts == 3:
				next.append_array(PackedInt32Array([corner[0], middle[0], middle[2], middle[0], corner[1], middle[1],
					middle[2], middle[1], corner[2], middle[0], middle[1], middle[2]]))
			elif cuts == 1:
				var e: int = middle.find(middle.max())
				next.append_array(PackedInt32Array([corner[e], middle[e], corner[(e + 2) % 3], middle[e], corner[(e + 1) % 3], corner[(e + 2) % 3]]))
			else:
				var whole: int = middle.find(-1)
				var a: int = corner[whole]
				var b: int = corner[(whole + 1) % 3]
				var c: int = corner[(whole + 2) % 3]
				var bc: int = middle[(whole + 1) % 3]
				var ca: int = middle[(whole + 2) % 3]
				next.append_array(PackedInt32Array([c, ca, bc, a, b, bc, a, bc, ca]))
		order = next
		if not cut:
			break
	var made: Array = arrays.duplicate()
	made[Mesh.ARRAY_VERTEX] = points
	if not normals.is_empty():
		made[Mesh.ARRAY_NORMAL] = normals
	if not colours.is_empty():
		made[Mesh.ARRAY_COLOR] = colours
	if not uvs.is_empty():
		made[Mesh.ARRAY_TEX_UV] = uvs
	if not tangents.is_empty():
		made[Mesh.ARRAY_TANGENT] = tangents
	made[Mesh.ARRAY_INDEX] = order
	return made

static func outline_of(catalogue: MapCatalogue, overlay: MapOverlay, id: String, styles: Array = []) -> Dictionary:
	freshen(catalogue, overlay)
	if styles.is_empty() and _outlines.has(id):
		return _outlines[id]
	var words: String = RoomWords.joined(catalogue, id)
	var kind: String = ceiling_kind(catalogue, overlay, id)
	var look: String = ceiling_look(catalogue, overlay, id)
	var terrain: String = catalogue.field(id, "terrain", "")
	var above: bool = not RectIndex.above(catalogue.layout, id).is_empty()
	var hall: Dictionary = hall_of(catalogue, overlay, id) if overlay != null else {}
	var large: bool = terrain == "CAVERN" or matches(WordLists.rx("room_ceiling.LARGE_WORDS"), words)
	if not hall.is_empty():
		above = int(hall["over"]) == 1
		if look.is_empty():
			kind = hall_kind(hall, kind)
		large = large or bool(hall.get("large", false))
	var stairwell: bool = not ROCKY.has(kind) and is_stairwell(catalogue, overlay, id)
	if stairwell and hall.is_empty() and catalogue.layout != null:
		var layout: MapLayout = catalogue.layout
		above = not layout.taken_by(layout.rect_of(id), layout.frame_of(id), layout.storey_of(id) + 1, [id]).is_empty()
	var sides: Array[String] = []
	var across: Array[String] = []
	var timber: Array[bool] = []
	var vast: bool = overlay != null and overlay.resolve(catalogue, id).get("envelope") is Dictionary
	for side: int in range(4):
		var style: String = str(styles[side]) if side < styles.size() \
			else str(KnownExits.closure_on(catalogue, id, side)["kind"])
		var beyond: String = "" if style != "none" else beside_one(catalogue, id, side)
		var theirs: String = "" if beyond.is_empty() else ceiling_kind(catalogue, overlay, beyond)
		sides.append(WALL if style != "none" else OPEN if vast or not theirs.is_empty() else MOUTH)
		across.append(beyond if not theirs.is_empty() else "")
		timber.append(theirs == TIMBER)
	var outline: Dictionary = shape(kind, large, above, sides)
	var flat: Variant = look_row(look).get("rise")
	if flat is float:
		outline["rise"] = snappedf(minf(float(outline["rise"]), float(flat)), 0.05)
	var said: Variant = overlay.resolve(catalogue, id).get("ceiling_rise") if overlay != null else null
	outline["lift"] = 0.0
	outline["look"] = look
	var unseen: bool = overlay != null and overlay.resolve(catalogue, id).get("ceiling_unseen") == true
	if not (said is float or said is int) and not unseen and not hall.is_empty():
		unseen = bool(hall.get("unseen", false))
	if not (said is float or said is int) and not hall.is_empty() and float(hall.get("rise", 0.0)) > 0.0:
		said = float(hall["rise"])
	outline["unseen"] = unseen
	if unseen and not (said is float or said is int):
		said = LIFT_MOST_UNDER
	if said is float or said is int:
		var minimum := float(hall.get("clearance", 0.0)) if unseen else float(hall.get("rise", 0.0))
		var total := maxf(float(said), minimum)
		if outline["cap"] == INF and catalogue.layout != null:
			if not hall.is_empty():
				if int(hall["over"]) > 1:
					outline["cap"] = cap_under(int(hall["over"]))
			else:
				for up: int in range(2, int(ceilf((float(outline["edge"]) + total) / Grid.LEVEL_HEIGHT)) + 1):
					if room_over(catalogue.layout, id, up):
						outline["cap"] = cap_under(up)
						break
		if outline["cap"] != INF:
			total = clampf(total, 0.0, float(outline["cap"]) - float(outline["edge"]))
		var rocky: bool = ROCKY.has(kind)
		var share: float = ROCK_SHARE if rocky else VAULT_SHARE
		var form: float = 0.0 if kind == TIMBER else minf(total, clampf(total * share, float(RISE.get(ROCK if rocky else kind, 0.0)), ROCK_MOST if rocky else VAULT_MOST))
		var most: float = LIFT_MOST_UNDER if rocky or kind == HEWN or stairwell else LIFT_MOST_ROOFED
		var high_rock := kind == ROCK and not hall.is_empty() and total - form > most \
			and str(catalogue.layout.space_of(id)) in TypedRead.arr(WallKits.row("dwarven"), "fitted_halls")
		var apart := (unseen or high_rock) and catalogue.layout != null and catalogue.layout.frame_of(id) != MapLayout.WORLD
		if unseen or stairwell:
			form = 0.0
			if not apart:
				total = minf(total, most)
		if not apart and total - form > most:
			form = 0.0 if kind == TIMBER else total - most
			total = most + form
		outline["lift"] = snappedf(total - form, 0.05)
		outline["edge"] = snappedf(float(outline["edge"]) + float(outline["lift"]), 0.01)
		outline["rise"] = snappedf(form, 0.05)
	if overlay != null and kind in [HEWN, VAULT]:
		outline["edge"] = snappedf(float(outline["edge"]) + GradedHall.high_end(catalogue, id, outline), 0.01)
	outline["hall"] = Rect2()
	outline["hall_id"] = ""
	if not hall.is_empty() and not kind.is_empty() and kind != TIMBER:
		var own: Rect2 = catalogue.layout.rect_of(id)
		var box: Rect2 = hall["box"]
		var middle: Vector2 = own.get_center()
		var from := Vector2((box.position.x - middle.x) / own.size.x, -(box.end.y - middle.y) / own.size.y) * Grid.SIZE
		var to := Vector2((box.end.x - middle.x) / own.size.x, -(box.position.y - middle.y) / own.size.y) * Grid.SIZE
		outline["hall"] = Rect2(from, to - from)
		outline["hall_id"] = str(hall["id"])
		outline["axis"] = int(hall["axis"])
	outline["domed"] = not unseen and not (outline["hall"] as Rect2).has_area() and kind in [HEWN, VAULT] and is_domed(catalogue, overlay, id)
	var tops: Array[float] = []
	for side: int in range(4):
		var top: float = float(outline["edge"])
		if (outline["hall"] as Rect2).has_area() and kind != ROCK and side % 2 != int(outline["axis"]):
			var at: Vector3 = NORMALS[side] * Grid.SIZE * 0.5
			top = profile(float(outline["edge"]), float(outline["rise"]), outline["hall"], int(outline["axis"]), at.x, at.z)
		tops.append(snappedf(top, 0.01))
	outline["tops"] = tops
	outline["across"] = across
	var beams: int = -1
	if kind == TIMBER:
		var along_x: int = int(timber[0]) + int(timber[2])
		var along_z: int = int(timber[1]) + int(timber[3])
		if along_x + along_z > 0:
			beams = 1 if along_z > along_x else 0
	outline["beams"] = beams
	if styles.is_empty():
		_outlines[id] = outline
	return outline

static func is_stairwell(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> bool:
	var stated: Dictionary = overlay.resolve(catalogue, id) if overlay != null else {}
	var ways: Dictionary = TypedRead.dict(stated, "ways")
	return TypedRead.num(stated, "ceiling_rise") >= Grid.LEVEL_HEIGHT \
		and BakedRooms.SIDES.any(func(side: String) -> bool: return TypedRead.text(ways, side) == "stairs")

const VAULT_SHARE: float = 0.3
const VAULT_MOST: float = 4.0
const ROCK_SHARE: float = 0.45
const ROCK_MOST: float = 6.0
const LIFT_MOST_ROOFED: float = 2.4
const LIFT_MOST_UNDER: float = 4.4

const VEIL_UNDER: float = 1.5
const VEIL_SHORT: float = 1.1
const VEIL_LAYERS: int = 12
const VEIL_TAKES := Vector2(0.07, 0.3)
const APRON_REACH: float = 3.2
const APRON_TAKES: float = 0.9
const FALLEN_STONES: String = "FallenStones"
const VEIL: String = "DarkVeil"
const SEAM_FACE: String = "SeamFace"
const VEIL_AFTER: float = 4000.0

static func toned_quad(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, low: Color, high: Color, uv: Vector2) -> void:
	var normal: Vector3 = (b - a).cross(d - a).normalized()
	for corner: Array in [[a, low], [b, low], [c, high], [a, low], [c, high], [d, high]]:
		surface.set_normal(normal)
		surface.set_color(corner[1])
		surface.set_uv(uv)
		surface.add_vertex(corner[0])

static func dark_veil(plan: Dictionary) -> ArrayMesh:
	if not bool(plan.get("unseen", false)):
		return null
	var half: float = Grid.SIZE / 2.0
	var top: float = float(plan["edge"]) - VEIL_SHORT
	var foot: float = standard_edge() - VEIL_UNDER
	if top - foot < 0.5:
		return null
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for layer: int in range(VEIL_LAYERS):
		var share: float = float(layer) / (VEIL_LAYERS - 1)
		var level: float = lerpf(foot, top, share)
		var takes := Color(1.0, 1.0, 1.0, lerpf(VEIL_TAKES.x, VEIL_TAKES.y, share))
		toned_quad(surface, Vector3(-half, level, -half), Vector3(half, level, -half), Vector3(half, level, half),
			Vector3(-half, level, half), takes, takes, Vector2.ZERO)
	var back := Basis(Vector3.UP, -float(plan["turn"]) * PI / 2.0)
	var aprons: Array = plan.get("dark_aprons", [])
	var rng := RandomNumberGenerator.new()
	rng.seed = int(plan["variant"]) * 4099 + 59
	for side: int in range(mini(4, aprons.size())):
		var level: float = float(aprons[side])
		if level < 0.0:
			continue
		var normal: Vector3 = (back * NORMALS[side]).round()
		var tangent := Vector3(-normal.z, 0.0, normal.x)
		var steps: int = 8
		var inner: Array[Vector3] = []
		for k: int in range(steps + 1):
			inner.append(normal * (half + APRON_REACH * rng.randf_range(0.55, 1.0)) + tangent * (-half + Grid.SIZE * k / steps) + Vector3.UP * level)
		for k: int in range(steps):
			var a: Vector3 = normal * half + tangent * (-half + Grid.SIZE * k / steps) + Vector3.UP * level
			var b: Vector3 = normal * half + tangent * (-half + Grid.SIZE * (k + 1) / steps) + Vector3.UP * level
			toned_quad(surface, a, b, inner[k + 1], inner[k], Color(1.0, 1.0, 1.0, APRON_TAKES), Color(1.0, 1.0, 1.0, 0.0), Vector2.ZERO)
	return GpuReadback.made(surface)

static func room_over(layout: MapLayout, id: String, up: int) -> bool:
	if layout.frames.frame_of.is_empty() and layout.places.local.is_empty():
		return layout.room_table.has_cell(layout.room_table.coordinate(id) + Vector3i(0, 0, up))
	if layout.rects.realised.has(id):
		return not RectIndex.stacked_on(layout, id, up).is_empty()
	return not layout.rooms_at(layout.frame_of(id), layout.cell_of(id) + Vector3i(0, 0, up)).is_empty()

static func kit_roofed(catalogue: MapCatalogue, id: String) -> bool:
	return not TileStore.of(catalogue).owns(id)

static func monument_clearance(patch: Dictionary) -> float:
	var tallest := 0.0
	for item: Dictionary in patch.get("hand", []):
		var prop := str(item.get("prop", ""))
		if PropNames.kind_of(prop) != "statue":
			continue
		var variants: Dictionary = PropNames.kind_value("statue", "appearances", {})
		var spec: Dictionary = variants.get(PropNames.appearance_of(prop), {})
		var height := float(spec.get("height", 0.0)) * float(item.get("scale", 1.0))
		tallest = maxf(tallest, height)
	return tallest + Grid.LEVEL_HEIGHT if tallest > 0.0 else 0.0

static func hall_of(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> Dictionary:
	var kept: Dictionary = halls_of(catalogue, overlay)
	if kept.is_empty():
		return {}
	var hall: Dictionary = (kept["halls"] as Dictionary).get((kept["of_room"] as Dictionary).get(id, ""), {})
	if int(hall.get("rooms", 0)) <= 1:
		return {}
	if not hall.has("kinds"):
		read_members(catalogue, overlay, hall)
	return hall

static func halls_of(catalogue: MapCatalogue, overlay: MapOverlay) -> Dictionary:
	if catalogue == null or overlay == null or catalogue.layout == null:
		return {}
	var source: String = "%d:%d" % [catalogue.get_instance_id(), (overlay.rooms() as Dictionary).size()]
	var kept: Dictionary = overlay.get_meta(&"ceiling_halls", {})
	if str(kept.get("source", "")) != source:
		var barred: Dictionary[String, bool] = {}
		var reaching: Array[String] = [""]
		while not reaching.is_empty():
			kept = gathered_halls(catalogue, overlay, barred)
			kept["source"] = source
			overlay.set_meta(&"ceiling_halls", kept)
			forget_halls()
			reaching.clear()
			var of_room: Dictionary = kept["of_room"]
			for other: String in of_room:
				if reaches_floor_over(catalogue, overlay, other):
					reaching.append(other)
					barred["%s %s" % [of_room[other], other]] = true
	return kept

static func forget_halls() -> void:
	for key: String in _outlines.keys():
		if not key.begins_with("base:") and not key.begins_with("own:"):
			_outlines.erase(key)

static func read_members(catalogue: MapCatalogue, overlay: MapOverlay, hall: Dictionary) -> void:
	var kinds: Dictionary = {}
	var large: bool = false
	for key: String in hall["members"]:
		var own: String = base_kind(catalogue, overlay, key)
		kinds[own] = int(kinds.get(own, 0)) + 1
		large = large or catalogue.field(key, "terrain", "") == "CAVERN" \
			or matches(WordLists.rx("room_ceiling.LARGE_WORDS"), RoomWords.joined(catalogue, key))
	hall["kinds"] = kinds
	hall["large"] = large

static func gathered_halls(catalogue: MapCatalogue, overlay: MapOverlay, barred: Dictionary[String, bool]) -> Dictionary:
	var halls: Dictionary = {}
	var of_room: Dictionary = {}
	var rooms: Dictionary = overlay.rooms()
	for key: Variant in rooms:
		var entry: Variant = rooms[key]
		if not entry is Dictionary or not (entry as Dictionary).get("ceiling_hall") is String or not catalogue.room_table.has(str(key)):
			continue
		var name: String = "%s|%s|%d" % [(entry as Dictionary)["ceiling_hall"], SpaceSchema.seed_of(catalogue.layout, str(catalogue.layout.frame_of(str(key)))), catalogue.layout.storey_of(str(key))]
		var rise: Variant = (entry as Dictionary).get("ceiling_rise")
		if (entry as Dictionary).get("ceiling_unseen") == true and not (rise is float or rise is int):
			name += "|unseen"
		if barred.has("%s %s" % [name, key]):
			continue
		var rect: Rect2 = catalogue.layout.rect_of(str(key))
		var one: Dictionary = halls.get(name, {})
		if one.is_empty():
			one = {"id": name, "box": rect, "rooms": 0, "rise": 0.0, "under": []}
			halls[name] = one
		if rise is float or rise is int:
			one["rise"] = maxf(float(one["rise"]), float(rise))
			if (entry as Dictionary).get("ceiling_unseen") == true:
				one["clearance"] = maxf(float(one.get("clearance", 0.0)), monument_clearance(overlay.resolve(catalogue, str(key))))
		one["box"] = (one["box"] as Rect2).merge(rect)
		one["rooms"] = int(one["rooms"]) + 1
		(one["under"] as Array).append(nearest_over(catalogue.layout, str(key)))
		of_room[str(key)] = name
	var joined: Dictionary = join_open_rooms(catalogue, overlay, halls, of_room, barred)
	for key: String in of_room:
		((halls[of_room[key]] as Dictionary).get_or_add("members", []) as Array).append(key)
	for name: String in halls:
		var box: Rect2 = halls[name]["box"]
		halls[name]["unseen"] = name.ends_with("|unseen")
		halls[name]["axis"] = 1 if box.size.y > box.size.x + 0.01 else 0
		halls[name]["over"] = hall_over(halls[name]["under"])
	return {"halls": halls, "of_room": of_room, "joined": joined}

static func hall_kind(hall: Dictionary, own: String) -> String:
	var make: Array = []
	for family: Array in [[HEWN, VAULT], ROCKY]:
		if own in family:
			make = family
	if make.is_empty():
		return own
	var kinds: Dictionary = hall.get("kinds", {})
	var best: String = own
	for kind: String in make:
		if int(kinds.get(kind, 0)) > int(kinds.get(best, 0)) or (int(kinds.get(kind, 0)) == int(kinds.get(best, 0)) and kind < best):
			best = kind
	return best

static func join_open_rooms(catalogue: MapCatalogue, overlay: MapOverlay, halls: Dictionary, of_room: Dictionary,
		barred: Dictionary[String, bool]) -> Dictionary:
	var rooms: Dictionary = overlay.rooms()
	var members: Array = of_room.keys().filter(func(key: Variant) -> bool: return int((halls[of_room[key]] as Dictionary)["rooms"]) > 1)
	members.sort_custom(func(a: Variant, b: Variant) -> bool: return str(a).naturalnocasecmp_to(str(b)) < 0)
	var joined: Dictionary = {}
	for key: Variant in members:
		var id: String = str(key)
		var name: String = of_room[id]
		var frame: String = str(catalogue.layout.frame_of(id))
		var storey: int = catalogue.layout.storey_of(id)
		var terrain: String = BakedRooms.word(catalogue, id, "floor_terrain")
		for side: int in range(4):
			if str(KnownExits.closure_on(catalogue, id, side)["kind"]) != "none":
				continue
			var other: String = beside_one(catalogue, id, side)
			if other.is_empty() or not catalogue.room_table.has(other) or joined.has(other) or (of_room.has(other) and int((halls[of_room[other]] as Dictionary)["rooms"]) > 1):
				continue
			var own: Variant = rooms.get(other, {})
			if own is Dictionary and ((own as Dictionary).has("ceiling_rise") or (own as Dictionary).has("ceiling_unseen")):
				continue
			if str(catalogue.layout.frame_of(other)) != frame or catalogue.layout.storey_of(other) != storey:
				continue
			if BakedRooms.word(catalogue, other, "floor_terrain") != terrain or own_place(catalogue, other) or barred.has("%s %s" % [name, other]):
				continue
			if kit_roofed(catalogue, other) != kit_roofed(catalogue, id):
				continue
			if str(overlay.resolve(catalogue, other).get("masonry", "")) != str(overlay.resolve(catalogue, id).get("masonry", "")):
				continue
			if base_kind(catalogue, overlay, other) != base_kind(catalogue, overlay, id):
				continue
			joined[other] = name
			var hall: Dictionary = halls[name]
			hall["rooms"] = int(hall["rooms"]) + 1
			(hall["under"] as Array).append(nearest_over(catalogue.layout, other))
	for other: String in joined:
		of_room[other] = joined[other]
	return joined

static func nearest_over(layout: MapLayout, id: String) -> int:
	for up: int in range(1, HALL_OVER_MOST + 1):
		if room_over(layout, id, up):
			return up
	return 0

static func cap_under(up: int) -> float:
	return Grid.LEVEL_HEIGHT * up - STOREY_GAP

static func lid_of(outline: Dictionary) -> float:
	var half: float = Grid.SIZE / 2.0
	var hall: Rect2 = outline["hall"]
	var middle: Vector2 = hall.get_center()
	return profile(float(outline["edge"]), float(outline["rise"]), hall, int(outline["axis"]),
		clampf(middle.x, -half, half), clampf(middle.y, -half, half))

static func reaches_floor_over(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> bool:
	var up: int = nearest_over(catalogue.layout, id)
	return up > 0 and lid_of(outline_of(catalogue, overlay, id)) * MapLayout.room_scale(catalogue.layout, id) > cap_under(up)

const OWN_PLACE_FLAGS: Array[String] = ["SHOP", "FOOD_SHOP", "PET_SHOP", "WEAPON_SHOP", "ARMOUR_SHOP", "RENT", "GUILD",
	"SCOUT_GUILD", "MAGE_GUILD", "CLERIC_GUILD", "WARRIOR_GUILD", "RANGER_GUILD", "POSTMAN", "MAIL", "BANK"]

static func own_place(catalogue: MapCatalogue, id: String) -> bool:
	for flag: Variant in catalogue.room_table.values(id, "mobflag"):
		if str(flag) in OWN_PLACE_FLAGS:
			return true
	return false

const HALL_OVER_MOST: int = 5

static func hall_over(under: Array) -> int:
	var furthest: int = 0
	for nearest: Variant in under:
		if int(nearest) <= 0:
			return 0
		furthest = maxi(furthest, int(nearest))
	return furthest

static func profile(edge: float, rise: float, hall: Rect2, axis: int, x: float, z: float) -> float:
	var half: float = Grid.SIZE / 2.0
	var t: float = absf(x if axis == 1 else z) / half
	if hall.has_area():
		var middle: Vector2 = hall.get_center()
		t = absf(x - middle.x) / (hall.size.x / 2.0) if axis == 1 else absf(z - middle.y) / (hall.size.y / 2.0)
	return edge + rise * pow(cos(clampf(t, 0.0, 1.0) * PI / 2.0), 0.55)

static func outline_of_view(view: MapRoomView) -> Dictionary:
	var sides: Array[String] = []
	for side: int in range(4):
		sides.append(WALL if side < view.boundary_styles.size() and view.boundary_styles[side] != "none" else OPEN)
	var outline: Dictionary = shape(cut_of(kind_of(view.sky, view.masonry, ""), view.hewn), view.terrain == "CAVERN", false, sides)
	outline["across"] = ["", "", "", ""]
	outline["beams"] = -1
	outline["lift"] = 0.0
	outline["unseen"] = false
	outline["hall"] = Rect2()
	outline["hall_id"] = ""
	outline["domed"] = false
	outline["tops"] = [outline["edge"], outline["edge"], outline["edge"], outline["edge"]]
	return outline

static func is_domed(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> bool:
	if catalogue == null or not catalogue.room_table.has(id):
		return false
	if overlay != null:
		var said: Variant = overlay.resolve(catalogue, id).get("dome")
		if said is bool:
			return said
	return matches(WordLists.rx("dome_rule.DOME_WORDS"), RoomWords.normalize(RoomWords.joined(catalogue, id)))

static func beside_one(catalogue: MapCatalogue, id: String, side: int) -> String:
	var beyond: Array = catalogue.layout.beside(id, side)
	if beyond.size() <= 1:
		return "" if beyond.is_empty() else str(beyond[0])
	var led: String = RectIndex.across(catalogue.layout, id, side)
	if not led.is_empty():
		return led
	for other: Variant in beyond:
		if id in catalogue.room_table.leads(str(other), BakedRooms.SIDES[(side + 2) % 4]):
			return str(other)
	var best: String = str(beyond[0])
	var most: float = -INF
	for other: Variant in beyond:
		var along: Vector2 = RectIndex.overlap(catalogue.layout, id, str(other), side)
		if along.y - along.x > most + 0.0001:
			most = along.y - along.x
			best = str(other)
	return best

static func shape(kind: String, large: bool, above: bool, sides: Array[String]) -> Dictionary:
	var edge: float = standard_edge()
	var rise: float = float((LARGE_RISE if large else RISE).get(kind, 0.0))
	var cap: float = INF
	if above:
		cap = cap_under(1)
		edge = minf(edge, cap)
		rise = clampf(cap - edge, 0.0, rise)
	var along_x: int = int(sides[0] == OPEN) + int(sides[2] == OPEN)
	var along_z: int = int(sides[1] == OPEN) + int(sides[3] == OPEN)
	return {"kind": kind, "edge": snappedf(edge, 0.01), "rise": snappedf(rise, 0.05), "cap": cap,
		"large": large, "sides": sides, "axis": 1 if along_z > along_x else 0}

static func timber_frame(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> bool:
	if overlay.resolve(catalogue, id).has("ceiling_hall") or is_domed(catalogue, overlay, id) or ceiling_entry(catalogue, id) != null:
		return false
	var doc: Dictionary = JsonFile.fixed(CEILINGS)
	var said := own_words(catalogue, id)
	if not said.is_empty():
		return said == TIMBER
	if dwarven(catalogue, id):
		return false
	var stony := TypedRead.arr(doc, "stone_over") + TypedRead.arr(doc, "no_house")
	var homely := TypedRead.arr(doc, "houses")
	var model := BakedRooms.word(catalogue, id, "house_model")
	if bears(catalogue.room_table.name_of(id), stony) or bears(model.get_file().get_basename(), stony) or HouseKitCrown.stone_crown(id):
		return false
	if not model.is_empty() or bears(catalogue.room_table.name_of(id), homely) or HouseKitCrown.owns_room(id) \
			or BuildingIndex.resolved(catalogue, "sockets").has(id) or under_lifted_gate(catalogue, id):
		return true
	var names := building_names(catalogue, id)
	if names.any(bears.bind(stony)) or walls_of(overlay.resolve(catalogue, id)) in TypedRead.arr(doc, "stone_walls"):
		return false
	return names.any(bears.bind(homely)) or not stronghold(catalogue, catalogue.layout.space_of(id))

static func under_lifted_gate(catalogue: MapCatalogue, id: String) -> bool:
	for direction: String in Grid.SIDES:
		var way := WayRecords.side_row(catalogue, id, direction)
		if way.get("kind") == "portal":
			var model := HouseKitCrown.gate_model(TypedRead.text(way, "key"))
			if model.has("lift_frame") and model["lift_frame"] == catalogue.layout.frame_of(id):
				return true
	return false

static func own_words(catalogue: MapCatalogue, id: String) -> String:
	return said_over(RoomWords.joined(catalogue, id))

static func said_over(text: String) -> String:
	if _said.is_empty():
		var says := TypedRead.dict(JsonFile.fixed(CEILINGS), "says")
		_said = {VAULT: WordLists.compiled(TypedRead.text(says, "stone")), TIMBER: WordLists.compiled(TypedRead.text(says, "timber"))}
	var stone := matches(_said[VAULT], text)
	return "" if stone == matches(_said[TIMBER], text) else (VAULT if stone else TIMBER)

static func walls_of(patch: Dictionary) -> String:
	return TypedRead.text(TypedRead.dict(patch, "materials"), "walls")

static func building_names(catalogue: MapCatalogue, id: String) -> Array:
	var held := TypedRead.dict_of(catalogue.layout.buildings)
	var building := TypedRead.dict(TypedRead.dict(held, "clusters"), TypedRead.text(TypedRead.dict(held, "keys"), id))
	var rooms: Array = [id] if building.is_empty() else TypedRead.arr(building, "rooms")
	return rooms.map(func(room: Variant) -> String: return catalogue.room_table.name_of(str(room)))

static func bears(title: String, words: Array) -> bool:
	var plain := title.to_lower()
	for mark: String in [",", "'", "-", ":", ".", "_"]:
		plain = plain.replace(mark, " ")
	for word: String in plain.split(" ", false):
		if words.has(word):
			return true
	return false

const HALL_LOOK: StringName = &"ceiling_hall_look"

static func stronghold(catalogue: MapCatalogue, space: StringName) -> bool:
	if space == MapLayout.WORLD:
		return false
	var kept: Variant = catalogue.derived_get(STRONGHOLDS, space)
	if kept is bool:
		return kept
	var doc: Dictionary = JsonFile.fixed(CEILINGS)
	var stony := TypedRead.arr(doc, "stone_over") + TypedRead.arr(doc, "no_house")
	var covered := 0
	var named := 0
	var buried := 0
	for room: String in SpaceRead.members_of(catalogue.layout, space):
		var sky := BakedRooms.sky(catalogue, room)
		covered += int(sky != BakedRooms.OPEN)
		buried += int(sky == BakedRooms.UNDERGROUND)
		named += int(sky != BakedRooms.OPEN and bears(catalogue.room_table.name_of(room), stony))
	var stone: bool = bears(str(space), TypedRead.arr(doc, "strongholds")) or maxi(named, buried) * 2 > covered
	catalogue.derived_set(STRONGHOLDS, space, stone)
	return stone

static func base_kind(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> String:
	var key: String = "base:" + id
	freshen(catalogue, overlay)
	if _outlines.has(key):
		return str(_outlines[key]["kind"])
	var patch: Dictionary = overlay.resolve(catalogue, id)
	var sky: String = BakedRooms.look_sky(catalogue, id)
	var stated: String = str(patch.get("masonry", ""))
	var roof: Array = roof_of(patch.get("materials"))
	if not bool(roof[1]) and HouseKitCrown.stone_crown(id):
		roof[0] = VAULT
	var framed: bool = sky == BakedRooms.ROOFED and not bool(roof[1]) and (stated == "worked" or roof[0] == VAULT) and timber_frame(catalogue, overlay, id)
	var kind: String = kind_of(sky, BakedRooms.word(catalogue, id, "masonry"), stated, str(roof[0]), bool(roof[1]), framed)
	if bool(patch.get("hewn", false)) and kind in [ROCK, HEWN]:
		kind = ROCK if patch.get("ceiling_hall") is String else CUT
	if StoreyRead.open_overhead(catalogue, id) or BuildingIndex.roofless(catalogue, id):
		kind = ""
	_outlines[key] = {"kind": kind}
	return kind

static func ceiling_kind(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> String:
	var key: String = "kind:" + id
	freshen(catalogue, overlay)
	if _outlines.has(key):
		return str(_outlines[key]["kind"])
	var kind: String = base_kind(catalogue, overlay, id)
	var look: String = "" if kind.is_empty() else hall_look(catalogue, overlay, id)
	if not look.is_empty():
		kind = look_kind(look)
	_outlines[key] = {"kind": kind, "look": look}
	return kind

static func ceiling_look(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> String:
	ceiling_kind(catalogue, overlay, id)
	return str(_outlines["kind:" + id].get("look", ""))

static func hall_look(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> String:
	var hall: Dictionary = hall_of(catalogue, overlay, id)
	if hall.is_empty():
		return own_look(catalogue, overlay, id)
	var kept: Variant = catalogue.derived_get(HALL_LOOK, "%d:%s" % [overlay.get_instance_id(), hall["id"]])
	if kept is String:
		return kept
	var counts: Dictionary = {}
	var open: bool = false
	for member: Variant in hall.get("members", []):
		var one: String = own_look(catalogue, overlay, str(member))
		if not one.is_empty():
			counts[one] = int(counts.get(one, 0)) + 1
		elif base_kind(catalogue, overlay, str(member)) in [VAULT, HEWN, TIMBER]:
			open = true
	var shared: String = ""
	var cave: String = TypedRead.text(JsonFile.fixed(CEILINGS), "cave_look")
	if counts.has(cave):
		shared = cave
	elif not open:
		var most: int = 0
		for one: String in counts:
			if int(counts[one]) > most:
				most = int(counts[one])
				shared = one
	catalogue.derived_set(HALL_LOOK, "%d:%s" % [overlay.get_instance_id(), hall["id"]], shared)
	return shared

static func own_look(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> String:
	var key: String = "own:" + id
	freshen(catalogue, overlay)
	if _outlines.has(key):
		return str(_outlines[key]["look"])
	var kind: String = base_kind(catalogue, overlay, id)
	var look: String = ""
	if (kind == VAULT or kind == HEWN or kind == TIMBER) and not dwarven(catalogue, id) and not stone_fixed(catalogue, overlay, id):
		look = placed_look(catalogue, overlay, id, BakedRooms.look_sky(catalogue, id))
		if kind == TIMBER and look_kind(look) != TIMBER:
			look = ""
	_outlines[key] = {"look": look}
	return look

static func placed_look(catalogue: MapCatalogue, overlay: MapOverlay, id: String, sky: String) -> String:
	var people: String = BakedRooms.word(catalogue, id, "people")
	var terrain: String = catalogue.field(id, "terrain", "")
	if sky == BakedRooms.UNDERGROUND and said_timber(catalogue, overlay, id):
		var wood: String = people_look(people, BakedRooms.ROOFED)
		return wood if look_kind(wood) == TIMBER else TypedRead.text(JsonFile.fixed(CEILINGS), "wood_look")
	if cave_words(catalogue, overlay, id, sky):
		return TypedRead.text(JsonFile.fixed(CEILINGS), "cave_look")
	if overlay.resolve(catalogue, id).has("ceiling_hall"):
		return ""
	var look: String = people_look(people, sky)
	if look.is_empty():
		look = house_look(catalogue, id, sky)
	if look.is_empty():
		look = men_look(sky, catalogue.room_table.name_of(id))
	if look_kind(look) == TIMBER and not cave_look(sky, terrain).is_empty():
		look = cave_look(sky, terrain)
	return look

static func said_timber(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> bool:
	var roof: Array = roof_of(overlay.resolve(catalogue, id).get("materials"))
	return (bool(roof[1]) and roof[0] == TIMBER) or own_words(catalogue, id) == TIMBER

static func cave_words(catalogue: MapCatalogue, overlay: MapOverlay, id: String, sky: String) -> bool:
	var doc: Dictionary = JsonFile.fixed(CEILINGS)
	if sky != BakedRooms.UNDERGROUND or str(overlay.resolve(catalogue, id).get("masonry", "")) == "worked":
		return false
	if bears(catalogue.room_table.name_of(id), TypedRead.arr(TypedRead.dict(doc, "under_house"), "names")):
		return false
	return matches(WordLists.compiled(TypedRead.text(doc, "cave_words")), RoomWords.joined(catalogue, id))

static func dwarven(catalogue: MapCatalogue, id: String) -> bool:
	return dwarven_made(BakedRooms.word(catalogue, id, "people"), BakedRooms.word(catalogue, id, "kit"))

static func dwarven_made(people: String, kit: String) -> bool:
	var doc: Dictionary = JsonFile.fixed(CEILINGS)
	if not people.is_empty():
		return TypedRead.arr(doc, "keeps").has(people)
	return kit.begins_with(TypedRead.text(doc, "keeps_kit"))

static func stone_fixed(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> bool:
	var roof: Array = roof_of(overlay.resolve(catalogue, id).get("materials"))
	return is_domed(catalogue, overlay, id) or ceiling_entry(catalogue, id) != null \
		or HouseKitCrown.stone_crown(id) or (bool(roof[1]) and roof[0] == VAULT) or own_words(catalogue, id) == VAULT

static func firm(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> bool:
	return overlay.resolve(catalogue, id).has("ceiling_hall") or stone_fixed(catalogue, overlay, id)

static func people_look(people: String, sky: String) -> String:
	var held: Variant = TypedRead.dict(JsonFile.fixed(CEILINGS), "people_looks").get(people, "")
	return TypedRead.text(held as Dictionary, sky) if held is Dictionary else str(held)

static func cave_look(sky: String, terrain: String) -> String:
	var doc: Dictionary = JsonFile.fixed(CEILINGS)
	return TypedRead.text(doc, "cave_look") if sky == BakedRooms.UNDERGROUND and TypedRead.arr(doc, "cave_terrains").has(terrain) else ""

static func house_look(catalogue: MapCatalogue, id: String, sky: String) -> String:
	var held: Dictionary = TypedRead.dict(JsonFile.fixed(CEILINGS), "under_house")
	if sky != BakedRooms.UNDERGROUND or not bears(catalogue.room_table.name_of(id), TypedRead.arr(held, "names")):
		return ""
	var stated: bool = matches(WordLists.compiled(TypedRead.text(held, "above")), RoomWords.joined(catalogue, id))
	for target: String in ExitSigns.targets(catalogue, id, "up"):
		stated = stated or BakedRooms.look_sky(catalogue, target) == BakedRooms.ROOFED
	return TypedRead.text(held, "look") if stated else ""

static func men_look(sky: String, title: String) -> String:
	var doc: Dictionary = JsonFile.fixed(CEILINGS)
	if bears(title, TypedRead.arr(doc, "stone_over")):
		return ""
	if sky == BakedRooms.UNDERGROUND or bears(title, TypedRead.arr(doc, "no_house")):
		return TypedRead.text(doc, "men_look")
	return ""

static func stone_picture(view: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay, kind: String, look: String, domed: bool) -> String:
	if (kind != VAULT and kind != HEWN) or domed or catalogue == null or overlay == null:
		return ""
	if not bool(look_row(look).get("picture", false)) and dwarven(catalogue, view.id):
		return ""
	if ceiling_picture(view, catalogue, false) != "":
		return ""
	var held: Dictionary = TypedRead.dict(JsonFile.fixed(CEILINGS), "stone_picture")
	var materials: Variant = overlay.resolve(catalogue, view.id).get("materials")
	var named_stone: String = TypedRead.text(TypedRead.dict(held, "stones"), roof_stone(materials))
	if not named_stone.is_empty():
		return named_stone
	var people: String = BakedRooms.word(catalogue, view.id, "people")
	var own: String = TypedRead.text(TypedRead.dict(held, "layers"), people)
	if not own.is_empty():
		var cut: String = TypedRead.text(TypedRead.dict(held, "named"), people)
		return cut if not cut.is_empty() and stone_named(materials) else own
	var space: StringName = catalogue.layout.space_of(view.id)
	var rough: bool = (CeilingRubble.rubble_room(catalogue, overlay, view.id) if space == MapLayout.WORLD
			else CeilingRubble.place_rubble(catalogue, overlay, space))
	return TypedRead.text(held, "rubble") if rough else TypedRead.text(held, "default")

static func picture_tint(view: MapRoomView, family: String, picture: String) -> Color:
	if picture_coat(picture) > 0.0:
		return view.wall_rock(family)
	return (HouseScans.scan_values(picture)["tint"] as Color) * view.kit_tint.lerp(Color.WHITE, 0.6)


static func picture_coat(picture: String) -> float:
	var coated: bool = TypedRead.arr(TypedRead.dict(JsonFile.fixed(CEILINGS), "stone_picture"), "coated").has(picture)
	return TypedRead.num(TypedRead.dict(TypedRead.dict(HouseScans.spec_doc(), "materials"), picture), "coat") if coated else 0.0

static func look_row(look: String) -> Dictionary:
	return TypedRead.dict(TypedRead.dict(JsonFile.fixed(CEILINGS), "looks"), look)

static func look_kind(look: String) -> String:
	return {"timber": TIMBER, "rock": ROCK, "vault": VAULT}.get(TypedRead.text(look_row(look), "kind"), "")

static func look_material(look: String) -> String:
	return TypedRead.text(look_row(look), "material")

static func look_colour(look: String, part: String, fallback: Color) -> Color:
	var held: String = TypedRead.text(look_row(look), part)
	return Color.html(held) if not held.is_empty() else fallback

static func roof_stone(materials: Variant) -> String:
	if not materials is Dictionary or str((materials as Dictionary).get("roof", "")) != "stone":
		return ""
	return str((materials as Dictionary).get("roof_stone", ""))

static func stone_named(materials: Variant) -> bool:
	var said: Array = roof_of(materials)
	return str(said[0]) == VAULT and str(TypedRead.dict(materials as Dictionary, "how").get("roof", "")) == "named"


static func roof_of(materials: Variant) -> Array:
	if not materials is Dictionary:
		return ["", false]
	var roof: String = {"timber": TIMBER, "hide": TIMBER, "stone": VAULT}.get(str(materials.get("roof", "")), "")
	var how: Variant = materials.get("how", {})
	return [roof, how is Dictionary and str((how as Dictionary).get("roof", "")) in ROOF_SAID]

static func freshen(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var source: String = "%d:%d" % [catalogue.get_instance_id(), overlay.get_instance_id()]
	var frame: int = Engine.get_process_frames()
	if frame != _outline_frame or source != _outline_source:
		_outlines.clear()
		_outline_frame = frame
		_outline_source = source

static func kind_of(sky: String, masonry: String, stated_masonry: String, roof: String = "", said: bool = false, framed: bool = false) -> String:
	if sky == BakedRooms.UNDERGROUND:
		return HEWN if masonry == "worked" else ROCK
	if sky != BakedRooms.ROOFED:
		return ""
	if stated_masonry == "natural": return ROCK
	if (said and roof == TIMBER) or (framed and not said):
		return TIMBER
	if stated_masonry == "worked" or roof == VAULT:
		return VAULT
	return TIMBER

static func cut_of(kind: String, hewn: bool) -> String:
	return CUT if hewn and kind in [ROCK, HEWN] else kind

static func matches(pattern: RegEx, text: String) -> bool:
	return not text.is_empty() and pattern.search(text) != null

static func standard_edge() -> float:
	var top: float = INF
	for family: String in WallKits.packs():
		var mesh: Mesh = CaveKit.mesh("wall", family)
		if mesh != null:
			top = minf(top, mesh.get_aabb().end.y)
	if top == INF:
		return MapRoomView.CEILING_HEIGHT
	return maxf(top - TUCK, 2.9)

static func edge_of(view: MapRoomView, catalogue: MapCatalogue = null) -> float:
	return standard_edge() * scale_of_view(view, catalogue)

static func scale_of_view(view: MapRoomView, catalogue: MapCatalogue) -> float:
	if catalogue == null or catalogue.layout == null or not catalogue.room_table.has(view.id):
		return 1.0
	return MapLayout.room_scale(catalogue.layout, view.id)

static func tallest_under(node: Node3D, room: Node3D, only: Dictionary[Mesh, bool] = {}) -> float:
	var top: float = 0.0
	for child: Node in node.find_children("*", "MeshInstance3D", true, false):
		var mesh_view := child as MeshInstance3D
		if mesh_view.mesh == null or (not only.is_empty() and not only.has(mesh_view.mesh)):
			continue
		top = maxf(top, box_in(mesh_view, room).end.y)
	return top

static func box_in(mesh_view: MeshInstance3D, room: Node3D) -> AABB:
	var into := Transform3D.IDENTITY
	var walk: Node = mesh_view
	while walk != null and walk != room:
		if walk is Node3D:
			into = (walk as Node3D).transform * into
		walk = walk.get_parent()
	return into * mesh_view.mesh.get_aabb()

static func opening_for(stairs: Rect2, up: Dictionary) -> Rect2:
	var half: float = Grid.SIZE / 2.0
	var snap: Vector3 = WayShape.back_of(up).get_scale() * SIDE_SNAP
	var grown: Rect2 = stairs.grow(WayShape.opening_margin())
	var x0: float = clampf(grown.position.x, -half, half)
	var z0: float = clampf(grown.position.y, -half, half)
	var x1: float = clampf(grown.end.x, -half, half)
	var z1: float = clampf(grown.end.y, -half, half)
	if x0 - -half < snap.x: x0 = -half
	if half - x1 < snap.x: x1 = half
	if z0 - -half < snap.z: z0 = -half
	if half - z1 < snap.z: z1 = half
	if x1 - x0 < 0.5 or z1 - z0 < 0.5:
		return Rect2()
	return Rect2(x0, z0, x1 - x0, z1 - z0)

static func turn_rect(rect: Rect2, quarters: int) -> Rect2:
	if not rect.has_area():
		return rect
	var basis := Basis(Vector3.UP, float(quarters) * PI / 2.0)
	var result := Rect2()
	var corners: Array[Vector2] = [rect.position, Vector2(rect.end.x, rect.position.y), rect.end,
		Vector2(rect.position.x, rect.end.y)]
	for i: int in range(4):
		var turned: Vector3 = basis * Vector3(corners[i].x, 0.0, corners[i].y)
		var flat := Vector2(snappedf(turned.x, 0.001), snappedf(turned.z, 0.001))
		result = Rect2(flat, Vector2.ZERO) if i == 0 else result.expand(flat)
	return result

static func mesh_for(plan: Dictionary) -> ArrayMesh:
	var within: Rect2 = plan.get("within", Rect2())
	if within.has_area():
		var whole := mesh_for(plan.merged({"within": Rect2()}, true))
		var ended: Callable = ends_at if str(plan["kind"]) == TIMBER or bool(plan.get("unseen", false)) else fitted_to
		if (plan["hole"] as Rect2).has_area():
			return ended.call(whole, within)
		var cut_key := "cut|%d|%s" % [whole.get_instance_id(), within]
		if not _meshes.has(cut_key):
			_meshes[cut_key] = ended.call(whole, within)
		return _meshes[cut_key]
	var hole: Rect2 = plan["hole"]
	var skirted: bool = false
	for skirt: float in plan.get("skirts", []):
		skirted = skirted or skirt >= 0.0
	var runs: Array = plan.get("run_skirts", [])
	for of_side: Array in runs:
		skirted = skirted or not of_side.is_empty()
	var key: String = "%s|%d|%.2f|%.2f|%s|%s|%s|%.2f|%s|%s|%s|%s|%s|%s" % [plan["kind"], plan["variant"], plan["edge"], plan["rise"],
		plan["family"], str(plan.get("look", "")) + str(plan.get("picture", "")), plan["large"], minf(float(plan.get("cap", INF)), 99.0), str(plan["turn"]) if skirted else "-",
		plan.get("skirts", []), plan.get("sides", []), plan.get("through", []), plan.get("hall", Rect2()),
		plan.get("tops", []) if skirted else "-"] + ("|unseen" if bool(plan.get("unseen", false)) else "") \
		+ ("|domed" if bool(plan.get("domed", false)) else "") \
		+ ("|painted" if bool(plan.get("painted", false)) else "") + "|" + str(plan.get("roof", "")) + (str(runs) if skirted else "") \
		+ ("|open %d %d" % [plan["open_side"], plan["turn"]] if int(plan.get("open_side", -1)) >= 0 else "")
	if bool(plan.get("dwarven", false)):
		key += "|%s|%s" % [DwarvenHall.interior_ribs(plan), DwarvenHall.full_piers(plan)]
		if skirted:
			key += "%s|%s" % [plan.get("seam_skirts", []), plan.get("stretch", Vector2.ONE)]
		key += "|dwarven|%s|%s|%s" % [plan.get("dwarven_openings", 0), plan.get("ruby", false), plan.get("brackets_only", false)]
		key += "|grade%s|%s" % [plan["turn"], plan["grade"]] if plan.has("grade") else ""
	if bool(plan.get("crags", false)):
		key += "|crags"
	if not hole.has_area() and _meshes.has(key):
		return _meshes[key]
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var uv: Vector2 = swatch(str(plan["family"]))
	var flat: bool = bool(plan.get("unseen", false)) and not hole.has_area()
	var shape: String = "" if flat else str(plan["kind"])
	match ROCK if ROCKY.has(shape) else shape:
		"":
			var half: float = Grid.SIZE / 2.0
			var level: float = float(plan["edge"])
			var sheet: Color = CaveLight.lost_tone(0.0)
			quad(surface, Vector3(-half, level, -half), Vector3(half, level, -half), Vector3(half, level, half),
				Vector3(-half, level, half), Vector3.DOWN, sheet, uv)
			var face_top: float = maxf(level, minf(level + FACE_OVER, float(plan.get("cap", INF))))
			for side: int in range(4):
				if side_of(plan, side) == MOUTH:
					var rim: Array[Vector3] = [on_side(side, -half, level), on_side(side, half, level)]
					face_side(surface, plan, side, rim, face_top, sheet, uv)
			var rng := RandomNumberGenerator.new()
			rng.seed = int(plan["variant"]) * 7919 + 101
			for rib: int in range(2 + int(plan["variant"]) % 2):
				var at: float = lerpf(-half + 2.5, half - 2.5, (rib + rng.randf_range(0.2, 0.8)) / 3.0)
				var reach: float = half - rng.randf_range(1.0, 3.5)
				var joints: int = 5 + rng.randi() % 3
				var line: Array[Vector3] = []
				var widths: Array[float] = []
				for k: int in range(joints + 1):
					var along: float = lerpf(-reach, reach, float(k) / joints) + (rng.randf_range(-0.5, 0.5) if k > 0 and k < joints else 0.0)
					var swell: float = sin(PI * float(k) / joints)
					line.append(Vector3(along, level - rng.randf_range(0.25, 0.9) * swell, at + rng.randf_range(-0.45, 0.45)))
					widths.append(rng.randf_range(0.25, 0.85) * (0.35 + 0.65 * swell))
				for k: int in range(joints):
					var lift: float = rng.randf_range(0.3, 1.0)
					var a0: Vector3 = line[k] + Vector3(0.0, 0.0, -widths[k])
					var a1: Vector3 = line[k + 1] + Vector3(0.0, 0.0, -widths[k + 1])
					var b0: Vector3 = line[k] + Vector3(0.0, 0.0, widths[k])
					var b1: Vector3 = line[k + 1] + Vector3(0.0, 0.0, widths[k + 1])
					quad(surface, a0, a1, b1, b0, Vector3.DOWN, CaveLight.lost_tone(lift), uv)
					var flank: float = rng.randf_range(0.3, 0.9)
					toned_quad(surface, a0, a1, Vector3(a1.x, level, a1.z - flank), Vector3(a0.x, level, a0.z - flank),
						CaveLight.lost_tone(lift * 0.7), sheet, uv)
					toned_quad(surface, b0, b1, Vector3(b1.x, level, b1.z + flank), Vector3(b0.x, level, b0.z + flank),
						CaveLight.lost_tone(lift * 0.55), sheet, uv)
		ROCK:
			build_rock(surface, plan, uv)
		HEWN, VAULT:
			if bool(plan.get("domed", false)):
				if bool(plan.get("painted", false)):
					var stone := SurfaceTool.new()
					stone.begin(Mesh.PRIMITIVE_TRIANGLES)
					build_dome(surface, plan, uv, stone)
					add_skirts(stone, plan, uv)
					var painted: ArrayMesh = GpuReadback.made(surface)
					GpuReadback.made(stone, painted)
					if not hole.has_area():
						_meshes[key] = painted
					return painted
				build_dome(surface, plan, uv)
			elif bool(plan.get("painted", false)):
				var stone := SurfaceTool.new()
				stone.begin(Mesh.PRIMITIVE_TRIANGLES)
				build_vault(surface, plan, uv, stone)
				add_skirts(stone, plan, uv)
				var painted: ArrayMesh = GpuReadback.made(surface)
				GpuReadback.made(stone, painted)
				if not hole.has_area():
					_meshes[key] = painted
				return painted
			else:
				build_vault(surface, plan, uv)
		_:
			build_timber(surface, plan)
	add_skirts(surface, plan, uv)
	if plan.has("grade"):
		GradedHall.build(surface, plan, uv)
	var mesh: ArrayMesh = GpuReadback.made(surface)
	if not hole.has_area():
		_meshes[key] = mesh
	return mesh

static func ends_at(mesh: ArrayMesh, within: Rect2) -> ArrayMesh:
	var cell := Rect2(Vector2.ONE * Grid.SIZE * -0.5, Vector2.ONE * Grid.SIZE)
	return cut_to(mesh if cell.encloses(within) else fitted_to(mesh, cell.merge(within)), within)

static func fitted_to(mesh: ArrayMesh, within: Rect2) -> ArrayMesh:
	var made := ArrayMesh.new()
	var middle := within.get_center()
	var fit := Transform3D(Basis.from_scale(Vector3(within.size.x / Grid.SIZE, 1.0, within.size.y / Grid.SIZE)), Vector3(middle.x, 0.0, middle.y))
	var turned := fit.basis.inverse().transposed()
	for at: int in mesh.get_surface_count():
		var arrays := GpuReadback.arrays(mesh, at).duplicate()
		arrays[Mesh.ARRAY_VERTEX] = fit * (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)
		var normals := PackedVector3Array()
		for normal: Vector3 in arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array:
			normals.append((turned * normal).normalized())
		arrays[Mesh.ARRAY_NORMAL] = normals
		GpuReadback.add_held(made, Mesh.PRIMITIVE_TRIANGLES, arrays)
	return made

static func cut_to(mesh: ArrayMesh, within: Rect2) -> ArrayMesh:
	var sides: Array[Plane] = [Plane(Vector3.LEFT, -within.position.x), Plane(Vector3.RIGHT, within.end.x), Plane(Vector3.FORWARD, -within.position.y), Plane(Vector3.BACK, within.end.y)]
	var made := ArrayMesh.new()
	for at: int in mesh.get_surface_count():
		var arrays := GpuReadback.arrays(mesh, at)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] is PackedInt32Array else PackedInt32Array(range(points.size()))
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		for t: int in range(0, order.size(), 3):
			var corners: Array[Array] = []
			for k: int in 3:
				var i := order[t + k]
				corners.append([points[i], colours[i], uvs[i]])
			for side: Plane in sides:
				corners = kept_behind(corners, side)
			for k: int in range(1, corners.size() - 1):
				for corner: Array in [corners[0], corners[k], corners[k + 1]]:
					surface.set_normal(normals[order[t]])
					surface.set_color(corner[1])
					surface.set_uv(corner[2])
					surface.add_vertex(corner[0])
		GpuReadback.made(surface, made)
	return made

static func kept_behind(corners: Array[Array], side: Plane) -> Array[Array]:
	var kept: Array[Array] = []
	for k: int in corners.size():
		var from: Array = corners[k]
		var to: Array = corners[(k + 1) % corners.size()]
		var near := side.distance_to(from[0] as Vector3)
		var far := side.distance_to(to[0] as Vector3)
		if near <= 0.0:
			kept.append(from)
		if (near < 0.0 and far > 0.0) or (near > 0.0 and far < 0.0):
			var share := near / (near - far)
			kept.append([(from[0] as Vector3).lerp(to[0] as Vector3, share), (from[1] as Color).lerp(to[1] as Color, share), (from[2] as Vector2).lerp(to[2] as Vector2, share)])
	return kept

const MURALS: JSON = preload("res://data/props/murals.json")

const ART_SHADER: Shader = preload("res://src/runtime/world/shaders/ceiling_art.gdshader")

static func ceiling_art(view: MapRoomView, catalogue: MapCatalogue, plan: Dictionary) -> Material:
	var picture: String = ceiling_picture(view, catalogue, bool(plan.get("unseen", false)))
	if picture.is_empty():
		return null
	return art_material(load(picture), not repeats(catalogue, view.id), bool(plan.get("domed", false)))

static func art_material(art: Texture2D, once: bool, domed: bool = false) -> ShaderMaterial:
	return MaterialLibrary.shaded_with(ART_SHADER, {"art": art, "tile": Grid.SIZE, "once": once, "domed": domed})

static func warm_drawn() -> Array[Dictionary]:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	quad(surface, Vector3.ZERO, Vector3.RIGHT, Vector3(1.0, 0.0, 1.0), Vector3.BACK, Vector3.DOWN, Color.WHITE, Vector2.ZERO)
	var ceiling := MeshInstance3D.new()
	ceiling.mesh = GpuReadback.made(surface)
	ceiling.material_override = art_material(null, true)
	var planks := MeshInstance3D.new()
	planks.mesh = ceiling.mesh
	planks.material_override = MaterialLibrary.shaded(PLANK_SHADER)
	var rock := MeshInstance3D.new()
	rock.mesh = ceiling.mesh
	rock.material_override = MaterialLibrary.shaded(RockMass.SHELL_SHADER)
	var drawn: Array[Dictionary] = [{"piece": ceiling}, {"piece": planks}, {"piece": rock}]
	for lost: Material in [CaveLight.lost_ceiling(), CaveLight.lost_toned(), CaveLight.lost_face(), CaveLight.lost_veil()]:
		var lost_piece := MeshInstance3D.new()
		lost_piece.mesh = ceiling.mesh
		lost_piece.material_override = lost
		drawn.append({"piece": lost_piece})
	return drawn

static func ceiling_entry(catalogue: MapCatalogue, id: String) -> Variant:
	return ((MURALS.data as Dictionary).get("ceilings", {}) as Dictionary).get(OverlayKeys.stable_key(catalogue, id))

static func repeats(catalogue: MapCatalogue, id: String) -> bool:
	var entry: Variant = ceiling_entry(catalogue, id)
	return entry is Dictionary and bool((entry as Dictionary).get("repeat", false))

static func ceiling_picture(view: MapRoomView, catalogue: MapCatalogue, unseen: bool) -> String:
	if catalogue == null or not catalogue.room_table.has(view.id) or unseen:
		return ""
	var entry: Variant = ceiling_entry(catalogue, view.id)
	var picture: String = str((entry as Dictionary).get("picture", "")) if entry is Dictionary else str(view.get_meta("ceiling_mural", ""))
	return picture if not picture.is_empty() and ResourceLoader.exists(picture) else ""

static func material_for(view: MapRoomView, plan: Dictionary) -> Material:
	var kind: String = str(plan["kind"])
	if bool(plan.get("unseen", false)):
		return CaveLight.lost_ceiling() if (plan["hole"] as Rect2).has_area() else CaveLight.lost_toned()
	if kind == TIMBER:
		var made: String = look_material(str(plan.get("look", "")))
		var layer := HouseScans.material_layer(made if not made.is_empty() else "timber")
		if layer >= 0:
			var grain := HouseScans.albedo_atlas()
			if grain != null:
				return MaterialLibrary.shaded_with(PLANK_SHADER, {"grain":grain, "layer":float(layer), "tint":view.kit_tint.lerp(Color.WHITE, 0.6)})
	if kind != TIMBER and not str(plan.get("picture", "")).is_empty():
		var scan: Dictionary = HouseScans.scan_values(str(plan["picture"]))
		if not scan.is_empty():
			return MaterialLibrary.shaded_with(PLANK_SHADER, {"grain": scan["albedo_height"], "normals": scan["normal_rough"], "layer": scan["layer"],
				"metres": scan["metres"], "rough": scan["rough"], "bump": scan["bump"], "coat": picture_coat(str(plan["picture"])), "tint": picture_tint(view, str(plan["family"]), str(plan["picture"]))})
	if kind != TIMBER and WallKits.own_colour(view.wall_kit) and WallKits.base(view.wall_kit) == str(plan["family"]):
		return Palette.shade(null, view.wall_rock(str(plan["family"])), 0.0, 0.0, Palette.DETAIL_ROCK)
	if kind != TIMBER:
		var wall: Mesh = CaveKit.mesh("wall", str(plan["family"]))
		if wall != null:
			return view.kit_material(wall)
	var base: Color = Color.WHITE
	if ROCKY.has(kind):
		base = PLAIN_ROCK
	elif kind != TIMBER:
		base = PLAIN_STONE
	return MaterialLibrary.standard(base * view.kit_tint.lerp(Color.WHITE, 0.6), 1.0, MaterialLibrary.VERTEX_COLOURS)

static func swatch(family: String, kit: String = "") -> Vector2:
	var held := family + "|" + kit
	if _swatches.has(held):
		return _swatches[held]
	var found := Vector2(0.5, 0.5)
	var wall: Mesh = CaveKit.mesh("wall", family, kit)
	if wall != null and wall.get_surface_count() > 0:
		var arrays: Array = GpuReadback.arrays(wall, 0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var uvs: Variant = arrays[Mesh.ARRAY_TEX_UV]
		var indices: Variant = arrays[Mesh.ARRAY_INDEX]
		if uvs is PackedVector2Array and not (uvs as PackedVector2Array).is_empty():
			var order: PackedInt32Array = indices if indices is PackedInt32Array else PackedInt32Array(range(points.size()))
			var weight: Dictionary[Vector2, float] = {}
			for t: int in range(0, order.size() - 2, 3):
				var a: Vector3 = points[order[t]]
				var area: float = (points[order[t + 1]] - a).cross(points[order[t + 2]] - a).length()
				var at: Vector2 = ((uvs as PackedVector2Array)[order[t]] * 64.0).floor() / 64.0 + Vector2(0.5, 0.5) / 64.0
				weight[at] = float(weight.get(at, 0.0)) + area
			var best: float = -1.0
			for at: Vector2 in weight:
				if weight[at] > best:
					best = weight[at]
					found = at
	_swatches[held] = found
	return found

static func triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, toward: Vector3,
		colour: Color, uv: Vector2) -> void:
	var normal: Vector3 = (b - a).cross(c - a)
	if turned_away(a, b, c, toward):
		var swap: Vector3 = b
		b = c
		c = swap
		normal = -normal
	surface.set_normal(-normal.normalized())
	surface.set_color(colour)
	surface.set_uv(uv)
	surface.add_vertex(a)
	surface.add_vertex(b)
	surface.add_vertex(c)

static func turned_away(a: Vector3, b: Vector3, c: Vector3, toward: Vector3) -> bool:
	return (b - a).cross(c - a).dot(toward) > 0.0

static func quad(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3,
		toward: Vector3, colour: Color, uv: Vector2) -> void:
	triangle(surface, a, b, c, toward, colour, uv)
	triangle(surface, a, c, d, toward, colour, uv)

static func crag(surface: SurfaceTool, ends: Array[Vector3], bottom: float, top: float, uv: Vector2, seed: int) -> void:
	var inward := -ends[2]
	var tangent := (ends[1] - ends[0]).normalized()
	var width := ends[0].distance_to(ends[1])
	var bays := clampi(ceili(width / 1.2), 3, 16)
	var levels := clampi(ceili((top - bottom) / 1.35), 3, 12)
	var shift := minf(0.38, width / bays * 0.3)
	var heave := minf(0.34, (top - bottom) / levels * 0.3)
	var last: Array[Vector3] = []
	for row: int in levels + 1:
		var points: Array[Vector3] = []
		var rise := float(row) / levels
		for i: int in bays + 1:
			var ridge := lattice(seed, i, 0)
			var foot := maxf(0.0, bottom - 0.55 - 0.4 * ridge)
			var point := ends[0].lerp(ends[1], float(i) / bays) + Vector3.UP * lerpf(foot, top, rise)
			if row > 0 and row < levels and i > 0 and i < bays:
				var variation := lattice(seed, i, row)
				var depth := (0.78 + 0.48 * ridge + 0.25 * variation) * sin(PI * rise)
				point += inward * depth + tangent * variation * shift + Vector3.UP * lattice(seed + 1, i, row) * heave
			points.append(point)
			if row > 0 and i > 0:
				var tone := Color(0.62, 0.7, 0.82) * (0.95 + 0.17 * lattice(seed + 2, i, row))
				tone.a = 1.0
				triangle(surface, last[i - 1], last[i], point, inward, tone, uv)
				triangle(surface, last[i - 1], point, points[i - 1], inward, tone.darkened(0.09), uv)
		last = points

static func add_skirts(surface: SurfaceTool, plan: Dictionary, uv: Vector2) -> void:
	var skirts: Array = plan.get("skirts", [])
	if skirts.is_empty():
		return
	var kind: String = str(plan["kind"])
	var base_top: float = float(plan["edge"]) - (DROOP if kind == ROCK else 0.0) + 0.05
	var tops: Array = plan.get("tops", [])
	var runs: Array = plan.get("run_skirts", [])
	var walls: Array = plan.get("room_sides", [])
	for side: int in range(mini(4, skirts.size())):
		var top: float = maxf(base_top, float(tops[side]) + 0.05) if side < tops.size() else base_top
		var whole: float = float(skirts[side])
		var rocky := TypedRead.flag(plan, "crags") and not TypedRead.flag(plan, "unseen")
		var seed := TypedRead.int_of(plan, "variant") * 7919 + side
		if whole >= 0.0 and whole < top:
			var solid := side_of(plan, posmod(side + int(plan["turn"]), 4)) == WALL
			if rocky and solid and top - whole > 1.5:
				crag(surface, side_ends(plan, side), whole, top, uv, seed)
			else:
				add_skirt(surface, plan, side_ends(plan, side), whole, top, uv)
		elif str(plan.get("family", "")) == "worked" and side < walls.size() and str(walls[side]) == WALL:
			add_skirt(surface, plan, side_ends(plan, side), float(plan["edge"]) - LIP, top, uv)
		var side_runs: Array = runs[side] if side < runs.size() else []
		if not side_runs.is_empty() and TypedRead.flag(plan, "dwarven") and not TypedRead.flag(plan, "brackets_only"):
			var seams: Array = plan.get("seam_skirts", [])
			var head := float(seams[side]) if side < seams.size() and float(seams[side]) >= 0.0 else whole
			DwarvenHall.landing_arch(surface, side_ends(plan, side), side_runs, minf(head, top), uv)
		for run: Vector3 in side_runs:
			if run.z >= top:
				continue
			var ends: Array[Vector3] = side_ends(plan, side)
			var along: Vector3 = (ends[1] - ends[0]) / Grid.SIZE
			var middle: Vector3 = (ends[0] + ends[1]) * 0.5
			var section: Array[Vector3] = [middle + along * run.x, middle + along * run.y, ends[2]]
			if run.z < 0.0 and TypedRead.flag(plan, "dwarven"):
				DwarvenHall.return_wall(surface, section, run.z, top, DwarvenHall.return_depth(return_stretch(plan, side)))
			elif rocky and whole < 0.0 and top - run.z > 1.5 and run.y - run.x > 2.4:
				crag(surface, section, run.z, top, uv, seed + roundi(run.x * 100))
			else:
				add_skirt(surface, plan, section, run.z, top, uv)

static func return_stretch(plan: Dictionary, side: int) -> float:
	var stretch: Vector2 = plan.get("stretch", Vector2.ONE)
	return stretch.x if side % 2 == 0 else stretch.y

static func add_skirt(surface: SurfaceTool, plan: Dictionary, ends: Array[Vector3], bottom: float, top: float, uv: Vector2) -> void:
	var kind: String = str(plan["kind"])
	var colour: Color = plan.get("beam", BEAM) if kind == TIMBER else Color(0.8, 0.8, 0.8)
	var tex: Vector2 = Vector2.ZERO if kind == TIMBER else uv
	var a: Vector3 = ends[0]
	var b: Vector3 = ends[1]
	var normal: Vector3 = ends[2]
	if bool(plan.get("unseen", false)):
		var mid: float = minf(bottom + 2.0, lerpf(bottom, top, 0.5))
		toned_quad(surface, b + Vector3.UP * bottom, a + Vector3.UP * bottom, a + Vector3.UP * mid, b + Vector3.UP * mid,
			CaveLight.lost_tone(1.0), CaveLight.lost_tone(0.0), tex)
		quad(surface, a + Vector3.UP * mid, b + Vector3.UP * mid, b + Vector3.UP * top, a + Vector3.UP * top, -normal,
			CaveLight.lost_tone(0.0), tex)
		return
	quad(surface, a + Vector3.UP * bottom, b + Vector3.UP * bottom, b + Vector3.UP * top,
		a + Vector3.UP * top, -normal, colour, tex)
	if bool(plan.get("painted", false)) and top - bottom > CORNICE_FROM:
		add_ledge(surface, a, b, normal, bottom, 0.22, 0.3, colour.darkened(0.28), tex)
		add_ledge(surface, a, b, normal, top - 0.32, 0.32, 0.26, colour.darkened(0.28), tex)

static func side_ends(plan: Dictionary, side: int) -> Array[Vector3]:
	var half: float = Grid.SIZE / 2.0
	var normal: Vector3 = (Basis(Vector3.UP, -float(plan["turn"]) * PI / 2.0) * NORMALS[side]).round()
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var plane: Vector3 = normal * (half - float(plan.get("inset", SIDE_INSET)))
	return [plane - tangent * half, plane + tangent * half, normal]

static func seam_face(plan: Dictionary, caves: Array[String] = []) -> ArrayMesh:
	var bottoms: Array = plan.get("seam_skirts", [])
	if bottoms.all(func(bottom: float) -> bool: return bottom < 0.0):
		return null
	var unseen: bool = bool(plan.get("unseen", false))
	var closed: Dictionary = plan.duplicate()
	closed.erase("run_skirts")
	closed.erase("room_sides")
	closed["skirts"] = bottoms.map(func(bottom: float) -> float: return minf(bottom, standard_edge()) if unseen else bottom)
	if unseen:
		closed["inset"] = SEAM_DARK_INSET
	var uv: Vector2 = swatch(str(plan["family"]))
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	add_skirts(surface, closed, uv)
	for side: int in range(bottoms.size() if unseen else 0):
		var from: float = float(closed["skirts"][side])
		if from < 0.0:
			continue
		var front: Array[Vector3] = side_ends(closed, side)
		var back: Array[Vector3] = side_ends(plan, side)
		quad(surface, front[0] + Vector3.UP * from, front[1] + Vector3.UP * from, back[1] + Vector3.UP * from, back[0] + Vector3.UP * from,
			Vector3.DOWN, CaveLight.BACKDROP, uv)
	var face: ArrayMesh = GpuReadback.made(surface)
	var proud: Dictionary = plan.duplicate()
	proud["inset"] = -SIDE_INSET
	for side: int in range(bottoms.size()):
		var bottom: float = float(bottoms[side])
		var high: float = float(plan["seam_roofs"][side])
		if bottom < 0.0 or high <= bottom or is_equal_approx(high, bottom):
			continue
		var ends: Array[Vector3] = side_ends(proud, side)
		var past: Vector3 = (ends[1] - ends[0]).normalized() * SIDE_INSET
		var from: Vector3 = ends[0] - past
		var to: Vector3 = ends[1] + past
		var rock := SurfaceTool.new()
		rock.begin(Mesh.PRIMITIVE_TRIANGLES)
		quad(rock, from + Vector3.UP * bottom, to + Vector3.UP * bottom, to + Vector3.UP * high, from + Vector3.UP * high,
			ends[2], Color.WHITE, uv)
		var lap: Vector3 = ends[2] * SEAM_LAP.x + Vector3.UP * SEAM_LAP.y
		quad(rock, from + Vector3.UP * high, to + Vector3.UP * high, to + Vector3.UP * high + lap,
			from + Vector3.UP * high + lap, (ends[2] * SEAM_LAP.y + Vector3.DOWN * SEAM_LAP.x).normalized(), Color.WHITE, uv)
		GpuReadback.made(rock, face)
		caves.append(str(plan["seam_across"][side]))
	return face if face.get_surface_count() > 0 else null

const CORNICE_FROM: float = 1.2

static func add_ledge(surface: SurfaceTool, a: Vector3, b: Vector3, normal: Vector3, y: float, depth: float,
		height: float, colour: Color, tex: Vector2) -> void:
	var inward: Vector3 = -normal * depth
	var low: Vector3 = Vector3.UP * y
	var high: Vector3 = Vector3.UP * (y + height)
	quad(surface, a + inward + low, b + inward + low, b + inward + high, a + inward + high, -normal, colour, tex)
	quad(surface, a + high, b + high, b + inward + high, a + inward + high, Vector3.UP, colour.lightened(0.08), tex)
	quad(surface, a + low, b + low, b + inward + low, a + inward + low, Vector3.DOWN, colour.darkened(0.2), tex)

static func lattice(seed: int, x: int, z: int) -> float:
	return float(posmod(hash(Vector3i(seed, x, z)), 20001)) / 10000.0 - 1.0

static func noise(seed: int, x: float, z: float, cell: float) -> float:
	var fx: float = x / cell
	var fz: float = z / cell
	var ix: int = floori(fx)
	var iz: int = floori(fz)
	var tx: float = smoothstep(0.0, 1.0, fx - ix)
	var tz: float = smoothstep(0.0, 1.0, fz - iz)
	return lerpf(lerpf(lattice(seed, ix, iz), lattice(seed, ix + 1, iz), tx),
		lerpf(lattice(seed, ix, iz + 1), lattice(seed, ix + 1, iz + 1), tx), tz)

static func side_of(plan: Dictionary, side: int) -> String:
	var sides: Array = plan.get("sides", [])
	return str(sides[side]) if side < sides.size() else WALL

static func side_runs_on(plan: Dictionary, side: int) -> bool:
	var through: Array = plan.get("through", [])
	return side_of(plan, side) == OPEN and side < through.size() and bool(through[side])

static func hole_touches(hole: Rect2, side: int) -> bool:
	if not hole.has_area():
		return false
	var half: float = Grid.SIZE / 2.0
	match side:
		0: return hole.position.x <= -half + 0.01
		1: return hole.position.y <= -half + 0.01
		2: return hole.end.x >= half - 0.01
		_: return hole.end.y >= half - 0.01

static func side_spans(hole: Rect2, side: int) -> Array[Vector2]:
	var half: float = Grid.SIZE / 2.0
	if not hole_touches(hole, side):
		return [Vector2(-half, half)]
	var from: float = hole.position.y if side % 2 == 0 else hole.position.x
	var to: float = hole.end.y if side % 2 == 0 else hole.end.x
	var spans: Array[Vector2] = []
	if from > -half + 0.01:
		spans.append(Vector2(-half, from))
	if to < half - 0.01:
		spans.append(Vector2(to, half))
	return spans

static func on_side(side: int, along: float, height: float) -> Vector3:
	var half: float = Grid.SIZE / 2.0
	match side:
		0: return Vector3(-half, height, along)
		1: return Vector3(along, height, -half)
		2: return Vector3(half, height, along)
		_: return Vector3(along, height, half)

static func outside_of(x0: float, x1: float, z0: float, z1: float, hole: Rect2) -> Array[Rect2]:
	var whole := Rect2(x0, z0, x1 - x0, z1 - z0)
	if not hole.has_area() or not whole.intersects(hole):
		return [whole]
	var pieces: Array[Rect2] = []
	var hx0: float = maxf(hole.position.x, x0)
	var hx1: float = minf(hole.end.x, x1)
	var hz0: float = maxf(hole.position.y, z0)
	var hz1: float = minf(hole.end.y, z1)
	if hx0 > x0 + 0.001:
		pieces.append(Rect2(x0, z0, hx0 - x0, z1 - z0))
	if hx1 < x1 - 0.001:
		pieces.append(Rect2(hx1, z0, x1 - hx1, z1 - z0))
	if hz0 > z0 + 0.001:
		pieces.append(Rect2(hx0, z0, hx1 - hx0, hz0 - z0))
	if hz1 < z1 - 0.001:
		pieces.append(Rect2(hx0, hz1, hx1 - hx0, z1 - hz1))
	return pieces

static func left_out(plan: Dictionary) -> Array[Rect2]:
	var gaps: Array[Rect2] = [plan["hole"]]
	var half: float = Grid.SIZE / 2.0
	var row: float = Grid.SIZE / PLANKS
	var variant: int = int(plan["variant"]) % BUILT_VARIANTS
	var seed: int = variant * 7001 + 29
	match str(plan.get("roof", "")) if str(plan["kind"]) == TIMBER else "":
		HALF:
			for p: int in range(PLANKS):
				var broken: float = lattice(seed, p / 4, 0) * 1.1 + lattice(seed, p, 1) * 0.5
				var z: float = -half + p * row
				var side: int = int(plan.get("open_side", -1))
				if side < 0:
					gaps.append(Rect2(broken, z, half - broken, row) if variant == 0 else Rect2(-half, z, broken + half, row))
				else:
					gaps.append(turn_rect(side_gap(side, z, row, broken), -int(plan["turn"])))
		HOLED:
			for spot: Vector3i in HOLES[variant]:
				for p: int in range(spot.z):
					var reach: float = 1.8 if p > 0 and p < spot.z - 1 else 1.1
					var from: float = spot.x - reach + lattice(seed, spot.y + p, 2) * 0.5
					var to: float = spot.x + reach + lattice(seed, spot.y + p, 3) * 0.5
					gaps.append(Rect2(from, -half + (spot.y + p) * row, to - from, row))
	return gaps

static func side_gap(side: int, at: float, width: float, broken: float) -> Rect2:
	var half: float = Grid.SIZE / 2.0
	match side:
		0: return Rect2(-half, at, broken + half, width)
		1: return Rect2(at, -half, width, broken + half)
		2: return Rect2(broken, at, half - broken, width)
		_: return Rect2(at, broken, width, half - broken)

static func broken_stone(plan: Dictionary) -> bool:
	return (str(plan["kind"]) == VAULT or str(plan["kind"]) == HEWN) and str(plan.get("roof", "")) in [HALF, HOLED] \
			and not bool(plan.get("unseen", false))

static func broken_holes(plan: Dictionary) -> Array[Vector3]:
	var row: float = Grid.SIZE / PLANKS
	var holes: Array[Vector3] = []
	for spot: Vector3i in HOLES[int(plan["variant"]) % BUILT_VARIANTS]:
		holes.append(Vector3(spot.x, -Grid.SIZE / 2.0 + (spot.y + spot.z / 2.0) * row, 0.9 + 0.2 * spot.z))
	return holes

static func broken_gaps(plan: Dictionary) -> Array[PackedVector2Array]:
	return BrokenVault.gaps(str(plan["roof"]), int(plan["variant"]) % BUILT_VARIANTS, broken_holes(plan))

static func fallen_stones(plan: Dictionary) -> ArrayMesh:
	if not broken_stone(plan):
		return null
	var gone: Array[PackedVector2Array] = []
	if str(plan["roof"]) == HALF:
		gone = broken_gaps(plan)
	var spots: Array[Vector2] = BrokenVault.fallen_spots(str(plan["roof"]), gone, broken_holes(plan), plan["hole"])
	if spots.is_empty():
		return null
	var rng := RandomNumberGenerator.new()
	rng.seed = int(plan["variant"]) * 31 + 7
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var unit: Array = Smial.unit_box()
	for spot: Vector2 in spots:
		for k: int in range(HEAP_STONES):
			var size := Vector3(rng.randf_range(BrokenVault.STONE.x, BrokenVault.STONE.y), rng.randf_range(0.3, 0.45), rng.randf_range(0.32, 0.48))
			var upper: bool = k >= HEAP_STONES - HEAP_UPPER
			var spread: float = 0.5 if upper else 1.3
			var at := Vector3(spot.x + rng.randf_range(-spread, spread), (0.45 if upper else 0.12) + size.y / 2.0,
				spot.y + rng.randf_range(-spread, spread))
			var lean := Basis(Vector3.UP, rng.randf_range(0.0, TAU)) * Basis(Vector3.RIGHT, rng.randf_range(-0.45, 0.45)) * \
				Basis(Vector3.BACK, rng.randf_range(-0.45, 0.45))
			Smial.add_box(surface, unit, size, Transform3D(lean, at), Color.WHITE * rng.randf_range(0.8, 0.98))
		TownModel.rubble(surface, Vector3(spot.x, 0.0, spot.y), 2.2, rng)
	return GpuReadback.made(surface)

const HEAP_STONES: int = 9
const HEAP_UPPER: int = 2

static func build_broken(soffit: SurfaceTool, faces: SurfaceTool, plan: Dictionary, uv: Vector2, mural: bool,
		gone: Array[PackedVector2Array]) -> void:
	var variant: int = int(plan["variant"]) % BUILT_VARIANTS
	var stones: Array[PackedVector2Array] = []
	if not mural:
		stones = BrokenVault.band(variant, gone)
	var domed: bool = bool(plan.get("domed", false))
	var half: float = Grid.SIZE / 2.0
	var seed: int = int(plan["variant"]) * 104729 + 3
	var whole: Color = Color(0.93, 0.93, 0.93) if domed and not mural else Color.WHITE
	var taken: Array[PackedVector2Array] = gone + stones
	var rows: Array[Array] = BrokenVault.by_row(variant, taken)
	var marks: PackedFloat32Array = BrokenVault.marks(variant)
	var heights: Array[Vector2] = []
	for row: int in range(BrokenVault.ROWS):
		heights.append(Vector2(vault_at(plan, Vector2(0.0, marks[row])), vault_at(plan, Vector2(0.0, marks[row + 1]))))
		var from := Vector2(-half, -half)
		for shape: PackedVector2Array in rows[row] + [BrokenVault.piece(marks[row], marks[row + 1], Vector2(half, half), Vector2(half, half))]:
			var to: Vector2 = BrokenVault.left_of(shape).max(from)
			if to.x - from.x > 0.001 or to.y - from.y > 0.001:
				vault_stone(soffit, plan, BrokenVault.piece(marks[row], marks[row + 1], from, to), Vector2(marks[row], marks[row + 1]),
					heights[row], 0.0, whole, uv, mural)
			from = from.max(BrokenVault.right_of(shape))
	for i: int in range(stones.size()):
		var stone: PackedVector2Array = stones[i]
		var shade: float = 0.84 + 0.16 * (lattice(seed, i, 3) * 0.5 + 0.5)
		var sink: float = 0.04 * (lattice(seed, i, 4) * 0.5 + 0.5)
		var row: int = marks.bsearch((stone[0].y + stone[3].y) / 2.0) - 1
		var span := Vector2(marks[row], marks[row + 1])
		vault_stone(soffit, plan, stone, span, heights[row], 0.0, BED, uv, false)
		var in_x := Vector2(STONE_JOINT, STONE_JOINT)
		var face: PackedVector2Array = BrokenVault.piece(stone[0].y + STONE_JOINT, stone[3].y - STONE_JOINT,
			BrokenVault.left_of(stone) + in_x, BrokenVault.right_of(stone) - in_x)
		vault_stone(soffit, plan, face, span, heights[row], -0.01 - sink, Color(shade, shade, shade), uv, false)
	break_faces(faces, plan, uv, gone)

const BED := Color(0.55, 0.55, 0.55)
const STONE_JOINT: float = 0.025

static func vault_stone(surface: SurfaceTool, plan: Dictionary, shape: PackedVector2Array, span: Vector2, heights: Vector2,
		lift: float, colour: Color, uv: Vector2, mural: bool) -> void:
	var domed: bool = bool(plan.get("domed", false))
	for part: PackedVector2Array in less_shaft(shape, plan["hole"]):
		var slices: int = maxi(ceili(BrokenVault.bounds(part).size.x), 1) if domed else 1
		for s: int in range(slices):
			var points: Array[Vector3] = []
			var uvs: Array[Vector2] = []
			for corner: int in range(4):
				var back: int = 0 if corner < 2 else 3
				var front: int = 1 if corner < 2 else 2
				var share: float = float(s + int(corner == 1 or corner == 2)) / slices
				var at: Vector2 = part[back].lerp(part[front], share)
				var height: float = vault_at(plan, at) if domed else lerpf(heights.x, heights.y, (at.y - span.x) / (span.y - span.x))
				points.append(Vector3(at.x, height + lift, at.y))
				uvs.append(dome_uv(plan, at.x, at.y) if domed and mural else uv)
			if domed:
				dome_quad(surface, points[0], points[1], points[2], points[3], uvs[0], uvs[1], uvs[2], uvs[3], colour)
			else:
				quad(surface, points[0], points[1], points[2], points[3], Vector3.DOWN, colour, uv)

static func less_shaft(shape: PackedVector2Array, hole: Rect2) -> Array[PackedVector2Array]:
	if not hole.has_area() or not BrokenVault.bounds(shape).intersects(hole):
		return [shape]
	var z0: float = shape[0].y
	var z1: float = shape[3].y
	var cuts: PackedFloat32Array = [z0]
	for z: float in [hole.position.y, hole.end.y]:
		if z > z0 + 0.001 and z < z1 - 0.001:
			cuts.append(z)
	cuts.append(z1)
	var parts: Array[PackedVector2Array] = []
	for k: int in range(cuts.size() - 1):
		var a: float = (cuts[k] - z0) / (z1 - z0)
		var b: float = (cuts[k + 1] - z0) / (z1 - z0)
		var left := Vector2(lerpf(shape[0].x, shape[3].x, a), lerpf(shape[0].x, shape[3].x, b))
		var right := Vector2(lerpf(shape[1].x, shape[2].x, a), lerpf(shape[1].x, shape[2].x, b))
		var middle: float = (cuts[k] + cuts[k + 1]) / 2.0
		if middle < hole.position.y or middle > hole.end.y:
			parts.append(BrokenVault.piece(cuts[k], cuts[k + 1], left, right))
			continue
		var before := right.min(Vector2(hole.position.x, hole.position.x))
		if before.x > left.x + 0.001 or before.y > left.y + 0.001:
			parts.append(BrokenVault.piece(cuts[k], cuts[k + 1], left, before.max(left)))
		var after := left.max(Vector2(hole.end.x, hole.end.x))
		if right.x > after.x + 0.001 or right.y > after.y + 0.001:
			parts.append(BrokenVault.piece(cuts[k], cuts[k + 1], after.min(right), right))
	return parts

static func break_faces(surface: SurfaceTool, plan: Dictionary, uv: Vector2, gone: Array[PackedVector2Array]) -> void:
	var variant: int = int(plan["variant"]) % BUILT_VARIANTS
	var rows: Array[Array] = BrokenVault.by_row(variant, gone)
	var marks: PackedFloat32Array = BrokenVault.marks(variant)
	var hole: Rect2 = plan["hole"]
	var half: float = Grid.SIZE / 2.0
	var seed: int = int(plan["variant"]) * 104729 + 11
	for row: int in range(BrokenVault.ROWS):
		var z0: float = marks[row]
		var z1: float = marks[row + 1]
		for gap: PackedVector2Array in rows[row]:
			for side: int in range(2):
				var edge: Vector2 = BrokenVault.left_of(gap) if side == 0 else BrokenVault.right_of(gap)
				var middle := Vector2((edge.x + edge.y) / 2.0, (z0 + z1) / 2.0)
				if absf(middle.x) > half - 0.01 or (hole.has_area() and hole.has_point(middle)):
					continue
				var normal := Vector3(1.0, 0.0, -(edge.y - edge.x) / (z1 - z0)).normalized()
				break_face(surface, plan, uv, Vector2(edge.x, z0), Vector2(edge.y, z1), normal * (1.0 if side == 0 else -1.0),
					seed, row, side)
		if row + 1 == BrokenVault.ROWS:
			continue
		var above: Array[Vector2] = []
		for gap: PackedVector2Array in rows[row]:
			above.append(Vector2(gap[3].x, gap[2].x))
		var below: Array[Vector2] = []
		for gap: PackedVector2Array in rows[row + 1]:
			below.append(Vector2(gap[0].x, gap[1].x))
		for toward: float in [-1.0, 1.0]:
			for run: Vector2 in (above if toward < 0.0 else below):
				for part: Vector2 in runs_less(run, below if toward < 0.0 else above):
					if part.y - part.x < 0.01 or (hole.has_area() and hole.has_point(Vector2((part.x + part.y) / 2.0, z1))):
						continue
					break_face(surface, plan, uv, Vector2(part.x, z1), Vector2(part.y, z1), Vector3(0.0, 0.0, toward),
						seed, row, 2)

static func break_face(surface: SurfaceTool, plan: Dictionary, uv: Vector2, from: Vector2, to: Vector2, toward: Vector3,
		seed: int, row: int, side: int) -> void:
	var thick: float = 0.45 + 0.1 * (lattice(seed, row, side) * 0.5 + 0.5)
	var shade: float = 0.55 + 0.25 * (lattice(seed + 1, row, side) * 0.5 + 0.5)
	var h0: float = vault_at(plan, from) - 0.02
	var h1: float = vault_at(plan, to) - 0.02
	quad(surface, Vector3(from.x, h0, from.y), Vector3(to.x, h1, to.y), Vector3(to.x, h1 + thick, to.y),
		Vector3(from.x, h0 + thick, from.y), toward, Color(shade, shade, shade), uv)

static func runs_less(run: Vector2, others: Array) -> Array[Vector2]:
	var left: Array[Vector2] = [run]
	for other: Vector2 in others:
		var parted: Array[Vector2] = []
		for part: Vector2 in left:
			if part.x < other.x:
				parted.append(Vector2(part.x, minf(part.y, other.x)))
			if part.y > other.y:
				parted.append(Vector2(maxf(part.x, other.y), part.y))
		left = parted
	return left

static func vault_at(plan: Dictionary, at: Vector2) -> float:
	return dome_height(plan, at.x, at.y) if bool(plan.get("domed", false)) else course_height(plan, at.y)

static func across(gaps: Array[Rect2], z0: float, z1: float) -> Array[Rect2]:
	var band := Rect2(-Grid.SIZE / 2.0, z0, Grid.SIZE, z1 - z0)
	var near: Array[Rect2] = []
	for gap: Rect2 in gaps:
		if band.intersects(gap):
			near.append(gap)
	return near

static func pieces_of(x0: float, x1: float, z0: float, z1: float, gaps: Array[Rect2]) -> Array[Rect2]:
	var pieces: Array[Rect2] = [Rect2(x0, z0, x1 - x0, z1 - z0)]
	for gap: Rect2 in gaps:
		var cut: Array[Rect2] = []
		for piece: Rect2 in pieces:
			cut.append_array(outside_of(piece.position.x, piece.end.x, piece.position.y, piece.end.y, gap))
		pieces = cut
	return pieces

static func rock_height(plan: Dictionary, x: float, z: float) -> float:
	var half: float = Grid.SIZE / 2.0
	var u: float = clampf(x / half, -1.0, 1.0)
	var v: float = clampf(z / half, -1.0, 1.0)
	var own_band: float = smoothstep(0.0, 1.0, clampf((1.0 - maxf(absf(u), absf(v))) / DROOP_REACH, 0.0, 1.0))
	var band: float = own_band
	var dome: float = pow((1.0 - u * u) * (1.0 - v * v), 0.7)
	var hall: Rect2 = plan.get("hall", Rect2())
	if hall.has_area():
		var hu: float = clampf((x - hall.get_center().x) / (hall.size.x / 2.0), -1.0, 1.0)
		var hv: float = clampf((z - hall.get_center().y) / (hall.size.y / 2.0), -1.0, 1.0)
		dome = pow((1.0 - hu * hu) * (1.0 - hv * hv), 0.7)
		var nearest: float = 2.0
		var from_sides: Array[float] = [1.0 + u, 1.0 + v, 1.0 - u, 1.0 - v]
		for side: int in range(4):
			if not side_runs_on(plan, side):
				nearest = minf(nearest, from_sides[side])
		band = smoothstep(0.0, 1.0, clampf(nearest / DROOP_REACH, 0.0, 1.0))
	var seed: int = int(plan["variant"]) * 7919 + 17
	var rise: float = float(plan["rise"])
	var rough: float = noise(seed, x, z, 4.5) * (0.35 + 0.12 * minf(rise, float(LARGE_RISE[ROCK]))) + noise(seed + 1, x, z, 1.7) * 0.22
	var reach: Array[float] = [1.0 + u, 1.0 + v, 1.0 - u, 1.0 - v]
	var droop: float = 0.0
	var rock_lip := DROOP
	if TypedRead.flag(plan, "crags"):
		rock_lip *= 1.8 + 1.25 * noise(seed + 2, x, z, 2.4)
	var keep: float = 1.0
	for side: int in range(4):
		var near: float = 1.0 - smoothstep(0.0, 1.0, clampf(reach[side] / DROOP_REACH, 0.0, 1.0))
		match side_of(plan, side):
			WALL: droop = maxf(droop, near * rock_lip)
			MOUTH: droop = maxf(droop, near * MOUTH_DROOP)
			_: keep = minf(keep, 1.0 - near)
	if str(plan["kind"]) == CUT:
		rough = noise(seed, x, z, 0.9) * 0.07 + noise(seed + 1, x, z, 2.6) * 0.05
	var height: float = float(plan["edge"]) - droop * keep + band * rise * dome + (own_band if hall.has_area() else band) * rough
	return minf(height, float(plan.get("cap", INF)))

static func grid_lines(steps: int, from: float, to: float, cut: bool) -> PackedFloat32Array:
	var half: float = Grid.SIZE / 2.0
	var lines := PackedFloat32Array()
	for i: int in range(steps + 1):
		var at: float = -half + Grid.SIZE * i / steps
		if cut and i > 0 and i < steps and (absf(at - from) < 0.35 or absf(at - to) < 0.35):
			continue
		lines.append(at)
	if cut:
		for at: float in [from, to]:
			if absf(at) < half - 0.01:
				lines.append(at)
		lines.sort()
	return lines

static func rock_lines(plan: Dictionary) -> Array[PackedFloat32Array]:
	var hole: Rect2 = plan["hole"]
	var steps := 16 if TypedRead.flag(plan, "crags") else 10
	return [grid_lines(steps, hole.position.x, hole.end.x, hole.has_area()),
		grid_lines(steps, hole.position.y, hole.end.y, hole.has_area())]

static func rock_corner(plan: Dictionary, xs: PackedFloat32Array, zs: PackedFloat32Array, i: int, j: int) -> Vector3:
	var hole: Rect2 = plan["hole"]
	var x: float = xs[i]
	var z: float = zs[j]
	var on_cut: bool = hole.has_area() and (is_equal_approx(x, hole.position.x) or is_equal_approx(x, hole.end.x)
		or is_equal_approx(z, hole.position.y) or is_equal_approx(z, hole.end.y))
	if i > 0 and i < xs.size() - 1 and j > 0 and j < zs.size() - 1 and not on_cut:
		var seed: int = int(plan["variant"]) * 7919 + 17
		x += lattice(seed + 2, i, j) * minf(xs[i] - xs[i - 1], xs[i + 1] - xs[i]) * 0.3
		z += lattice(seed + 3, i, j) * minf(zs[j] - zs[j - 1], zs[j + 1] - zs[j]) * 0.3
	return Vector3(x, rock_height(plan, x, z), z)

static func rock_holed(hole: Rect2, xs: PackedFloat32Array, zs: PackedFloat32Array, i: int, j: int) -> bool:
	return hole.has_area() and hole.has_point(Vector2((xs[i] + xs[i + 1]) / 2.0, (zs[j] + zs[j + 1]) / 2.0))

static func rock_cell(a: Vector3, b: Vector3, c: Vector3, d: Vector3, odd: bool) -> PackedVector3Array:
	var faces := PackedVector3Array([a, b, d, b, c, d] if odd else [a, b, c, a, c, d])
	for t: int in [0, 3]:
		if turned_away(faces[t], faces[t + 1], faces[t + 2], Vector3.DOWN):
			var swap: Vector3 = faces[t + 1]
			faces[t + 1] = faces[t + 2]
			faces[t + 2] = swap
	return faces

static func rock_drawn(view: MapRoomView, plan: Dictionary, point: Vector3) -> float:
	var half: float = Grid.SIZE / 2.0
	var at := Vector2(clampf(point.x, -half, half), clampf(point.z, -half, half))
	var lines: Array[PackedFloat32Array] = rock_lines(plan)
	var xs: PackedFloat32Array = lines[0]
	var zs: PackedFloat32Array = lines[1]
	var column: int = clampi(xs.bsearch(at.x, false) - 1, 0, xs.size() - 2)
	var row: int = clampi(zs.bsearch(at.y, false) - 1, 0, zs.size() - 2)
	var made: Dictionary[Vector2i, Vector3] = {}
	for di: int in [0, -1, 1]:
		for dj: int in [0, -1, 1]:
			var i: int = column + di
			var j: int = row + dj
			if i < 0 or j < 0 or i > xs.size() - 2 or j > zs.size() - 2 or rock_holed(plan["hole"], xs, zs, i, j):
				continue
			for key: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
				if not made.has(key):
					made[key] = rock_corner(plan, xs, zs, key.x, key.y)
			var faces: PackedVector3Array = rock_cell(made[Vector2i(i, j)], made[Vector2i(i + 1, j)],
				made[Vector2i(i + 1, j + 1)], made[Vector2i(i, j + 1)], (i + j) % 2 == 1)
			for t: int in [0, 3]:
				var height: float = height_in(faces.slice(t, t + 3), PackedInt32Array([0, 1, 2]), at)
				if not is_nan(height):
					return lifted_height(view.ground_facts.relief, plan, faces.slice(t, t + 3), at, height)
	return rock_height(plan, at.x, at.y)

static func lifted_height(relief: PackedFloat32Array, plan: Dictionary, face: PackedVector3Array, at: Vector2, flat: float) -> float:
	if not relief_lifts(relief):
		return flat
	var turn: int = TypedRead.int_of(plan, "turn")
	var scale: float = TypedRead.num(plan, "scale")
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = face
	var pieces: Array = lifted_arrays(arrays, relief, turn, scale)
	var height: float = height_in(pieces[Mesh.ARRAY_VERTEX], pieces[Mesh.ARRAY_INDEX], at)
	if is_nan(height):
		return flat
	var world: Vector3 = Basis(Vector3.UP, float(turn) * PI / 2.0) * Vector3(at.x, 0.0, at.y)
	return height - GroundHeight.room_lift_at(relief, Vector2(world.x, world.z)) / scale

static func height_in(points: PackedVector3Array, order: PackedInt32Array, at: Vector2) -> float:
	for t: int in range(0, order.size() - 2, 3):
		var a: Vector3 = points[order[t]]
		var b: Vector3 = points[order[t + 1]]
		var c: Vector3 = points[order[t + 2]]
		var share: Vector3 = Geometry3D.get_triangle_barycentric_coords(Vector3(at.x, 0.0, at.y),
			Vector3(a.x, 0.0, a.z), Vector3(b.x, 0.0, b.z), Vector3(c.x, 0.0, c.z))
		if minf(share.x, minf(share.y, share.z)) >= -0.0001:
			return a.y * share.x + b.y * share.y + c.y * share.z
	return NAN

static func rock_facets(surface: SurfaceTool, plan: Dictionary, uv: Vector2) -> Array[Array]:
	var lines: Array[PackedFloat32Array] = rock_lines(plan)
	var xs: PackedFloat32Array = lines[0]
	var zs: PackedFloat32Array = lines[1]
	var seed: int = int(plan["variant"]) * 7919 + 17
	var corners: Array[Array] = []
	for i: int in range(xs.size()):
		var row: Array[Vector3] = []
		for j: int in range(zs.size()):
			row.append(rock_corner(plan, xs, zs, i, j))
		corners.append(row)
	for i: int in range(xs.size() - 1):
		for j: int in range(zs.size() - 1):
			if rock_holed(plan["hole"], xs, zs, i, j):
				continue
			var faces: PackedVector3Array = rock_cell(corners[i][j], corners[i + 1][j], corners[i + 1][j + 1], corners[i][j + 1], (i + j) % 2 == 1)
			var shade: float = 0.86 + 0.14 * (lattice(seed + 4, i, j) * 0.5 + 0.5)
			var other: float = 0.86 + 0.14 * (lattice(seed + 5, i, j) * 0.5 + 0.5)
			triangle(surface, faces[0], faces[1], faces[2], Vector3.DOWN, Color(shade, shade, shade), uv)
			triangle(surface, faces[3], faces[4], faces[5], Vector3.DOWN, Color(other, other, other), uv)
	return corners

static func build_rock(surface: SurfaceTool, plan: Dictionary, uv: Vector2) -> void:
	var hole: Rect2 = plan["hole"]
	var cut: bool = hole.has_area()
	var lines: Array[PackedFloat32Array] = rock_lines(plan)
	var xs: PackedFloat32Array = lines[0]
	var zs: PackedFloat32Array = lines[1]
	var corners: Array[Array] = rock_facets(surface, plan, uv)
	var highest: float = -INF
	for row: Array in corners:
		for point: Vector3 in row:
			highest = maxf(highest, point.y)
	var cap: float = float(plan.get("cap", INF))
	var face_top: float = maxf(highest, minf(highest + FACE_OVER, cap))
	for side: int in range(4):
		if side_of(plan, side) != MOUTH:
			continue
		var line: Array[Vector3] = []
		if side % 2 == 0:
			for j: int in range(zs.size()):
				line.append(corners[0 if side == 0 else xs.size() - 1][j])
		else:
			for i: int in range(xs.size()):
				line.append(corners[i][0 if side == 1 else zs.size() - 1])
		face_side(surface, plan, side, line, face_top, Color(0.8, 0.8, 0.8), uv)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("ceiling:%s:%d" % [plan["kind"], plan["variant"]])
	var count: int = 3 + int(plan["variant"]) % 3 + (3 if bool(plan["large"]) else 0)
	if str(plan["kind"]) == CUT:
		count = 0
	for form: int in range(count):
		var at := Vector2(rng.randf_range(-5.5, 5.5), rng.randf_range(-5.5, 5.5))
		if cut and hole.grow(1.0).has_point(at):
			continue
		var top: float = rock_height(plan, at.x, at.y)
		var reach: float = minf(rng.randf_range(0.7, 1.7) * (1.6 if bool(plan["large"]) else 1.0), top - LOWEST_TIP)
		if reach < 0.3:
			continue
		hanging_rock(surface, Vector3(at.x, top, at.y), rng.randf_range(0.5, 1.0), reach, rng, uv, cap)
		if rng.randf() < 0.6:
			var near: Vector2 = at + Vector2(rng.randf_range(-1.2, 1.2), rng.randf_range(-1.2, 1.2))
			if cut and hole.grow(0.6).has_point(near):
				continue
			var near_top: float = rock_height(plan, near.x, near.y)
			var near_reach: float = minf(reach * rng.randf_range(0.35, 0.7), near_top - LOWEST_TIP)
			if near_reach >= 0.25:
				hanging_rock(surface, Vector3(near.x, near_top, near.y), rng.randf_range(0.2, 0.45), near_reach, rng, uv, cap)
	if cut:
		var walls: Array[Array] = []
		for side: int in range(4):
			var foot: Array[Vector3] = []
			var fixed: float = [hole.position.x, hole.position.y, hole.end.x, hole.end.y][side]
			var across: PackedFloat32Array = zs if side % 2 == 0 else xs
			var lo: float = hole.position.y if side % 2 == 0 else hole.position.x
			var hi: float = hole.end.y if side % 2 == 0 else hole.end.x
			for at: float in across:
				if at < lo - 0.001 or at > hi + 0.001:
					continue
				var p: Vector3 = Vector3(fixed, 0.0, at) if side % 2 == 0 else Vector3(at, 0.0, fixed)
				p.y = rock_height(plan, p.x, p.z)
				foot.append(p)
			walls.append(foot)
		CeilingShaft.add(surface, plan, walls, Color(0.8, 0.8, 0.8), uv)

static func face_side(surface: SurfaceTool, plan: Dictionary, side: int, line: Array[Vector3], top: float,
		colour: Color, uv: Vector2) -> void:
	var outward: Vector3 = NORMALS[side]
	var spans: Array[Vector2] = side_spans(plan["hole"], side)
	for k: int in range(line.size() - 1):
		var a: Vector3 = line[k]
		var b: Vector3 = line[k + 1]
		var from: float = a.z if side % 2 == 0 else a.x
		var to: float = b.z if side % 2 == 0 else b.x
		if is_equal_approx(from, to):
			continue
		for span: Vector2 in spans:
			var low: float = clampf(minf(from, to), span.x, span.y)
			var high: float = clampf(maxf(from, to), span.x, span.y)
			if high - low < 0.001:
				continue
			var p: Vector3 = a.lerp(b, (low - from) / (to - from))
			var q: Vector3 = a.lerp(b, (high - from) / (to - from))
			quad(surface, p + Vector3.DOWN * 0.02, q + Vector3.DOWN * 0.02, Vector3(q.x, top, q.z), Vector3(p.x, top, p.z),
				outward, colour, uv)

const TRIM_DROP: float = 0.22
const TRIM_OUT: float = 0.16

static func add_hole_trim(surface: SurfaceTool, hole: Rect2, feet: Array[Array], colour: Color) -> void:
	var half: float = Grid.SIZE / 2.0
	var inward: Array[Vector3] = [Vector3.RIGHT, Vector3.BACK, Vector3.LEFT, Vector3.FORWARD]
	for side: int in range(4):
		var fixed: float = [hole.position.x, hole.position.y, hole.end.x, hole.end.y][side]
		if absf(fixed) >= half - 0.01:
			continue
		var foot: Array = feet[side]
		for k: int in range(foot.size() - 1):
			var a: Vector3 = foot[k]
			var b: Vector3 = foot[k + 1]
			var along: Vector3 = (b - a).normalized() * TRIM_OUT
			var out: Vector3 = -inward[side] * TRIM_OUT
			var a_up := Vector3(a.x, a.y - 0.06, a.z) - along
			var b_up := Vector3(b.x, b.y - 0.06, b.z) + along
			var a_low: Vector3 = a_up + Vector3.DOWN * TRIM_DROP
			var b_low: Vector3 = b_up + Vector3.DOWN * TRIM_DROP
			quad(surface, a_low, b_low, b_up, a_up, inward[side], colour * 0.9, Vector2.ZERO)
			quad(surface, a_low, b_low, b_low + out, a_low + out, Vector3.DOWN, colour, Vector2.ZERO)
			quad(surface, a_low + out, b_low + out, b_up + out, a_up + out, -inward[side], colour * 0.8, Vector2.ZERO)

static func hanging_rock(surface: SurfaceTool, root: Vector3, radius: float, reach: float,
		rng: RandomNumberGenerator, uv: Vector2, cap: float = INF) -> void:
	var sunk: float = clampf(cap - root.y, 0.0, 0.35)
	var sides: int = 6
	var ring: Array[Vector3] = []
	var turn: float = rng.randf() * TAU
	for k: int in range(sides):
		var angle: float = turn + TAU * k / sides
		var r: float = radius * rng.randf_range(0.75, 1.15)
		ring.append(root + Vector3(cos(angle) * r, sunk, sin(angle) * r))
	var waist: Array[Vector3] = []
	var lean := Vector3(rng.randf_range(-0.15, 0.15), 0.0, rng.randf_range(-0.15, 0.15))
	for k: int in range(sides):
		var outward: Vector3 = ring[k] - root
		outward.y = 0.0
		waist.append(root + outward * 0.45 + lean + Vector3.DOWN * reach * 0.45)
	var tip: Vector3 = root + lean * 2.0 + Vector3.DOWN * reach
	for k: int in range(sides):
		var n: int = (k + 1) % sides
		var shade: float = rng.randf_range(0.78, 0.95)
		var colour := Color(shade, shade, shade)
		var out_upper: Vector3 = ((ring[k] + ring[n]) / 2.0 - root) * Vector3(1, 0, 1) + Vector3.DOWN * 0.2
		quad(surface, ring[k], ring[n], waist[n], waist[k], out_upper, colour, uv)
		var out_lower: Vector3 = ((waist[k] + waist[n]) / 2.0 - root) * Vector3(1, 0, 1) + Vector3.DOWN * 0.3
		triangle(surface, waist[k], waist[n], tip, out_lower, colour * 0.95, uv)

const DOME_STEPS: int = 16
const DOME_ARC_STEPS: int = 16

static func dome_height(plan: Dictionary, x: float, z: float) -> float:
	var half: float = Grid.SIZE / 2.0
	var u: float = clampf(x / half, -1.0, 1.0)
	var v: float = clampf(z / half, -1.0, 1.0)
	var arch: float = cos(u * PI / 2.0) * cos(v * PI / 2.0)
	return float(plan["edge"]) + float(plan["rise"]) * pow(maxf(arch, 0.0), 0.55)

static func dome_uv(plan: Dictionary, x: float, z: float) -> Vector2:
	var half: float = Grid.SIZE / 2.0
	var at := Vector2(clampf(x, -half, half), clampf(z, -half, half))
	var whole: float = dome_arc(plan, Vector2(half, 0.0))
	return Vector2(0.5, 0.5) + at.normalized() * (0.5 * dome_arc(plan, at) / whole)

static func dome_arc(plan: Dictionary, to: Vector2) -> float:
	var total: float = 0.0
	var prev := Vector3(0.0, dome_height(plan, 0.0, 0.0), 0.0)
	for k: int in range(1, DOME_ARC_STEPS + 1):
		var flat: Vector2 = to * (float(k) / DOME_ARC_STEPS)
		var at := Vector3(flat.x, dome_height(plan, flat.x, flat.y), flat.y)
		total += prev.distance_to(at)
		prev = at
	return total

static func dome_triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3,
		ua: Vector2, ub: Vector2, uc: Vector2, colour: Color) -> void:
	var normal: Vector3 = (b - a).cross(c - a)
	if normal.dot(Vector3.DOWN) > 0.0:
		var swap_p: Vector3 = b
		b = c
		c = swap_p
		var swap_u: Vector2 = ub
		ub = uc
		uc = swap_u
		normal = -normal
	surface.set_normal(-normal.normalized())
	surface.set_color(colour)
	surface.set_uv(ua)
	surface.add_vertex(a)
	surface.set_uv(ub)
	surface.add_vertex(b)
	surface.set_uv(uc)
	surface.add_vertex(c)

static func dome_quad(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3,
		ua: Vector2, ub: Vector2, uc: Vector2, ud: Vector2, colour: Color) -> void:
	dome_triangle(surface, a, b, c, ua, ub, uc, colour)
	dome_triangle(surface, a, c, d, ua, uc, ud, colour)

static func build_dome(surface: SurfaceTool, plan: Dictionary, uv: Vector2, stone: SurfaceTool = null) -> void:
	var hole: Rect2 = plan["hole"]
	var cut: bool = hole.has_area()
	var xs: PackedFloat32Array = grid_lines(DOME_STEPS, hole.position.x, hole.end.x, cut)
	var zs: PackedFloat32Array = grid_lines(DOME_STEPS, hole.position.y, hole.end.y, cut)
	var painted: bool = stone != null
	var seed: int = int(plan["variant"]) * 104729 + 7
	var points: Array[Array] = []
	var uvs: Array[Array] = []
	var crown: float = float(plan["edge"]) + float(plan["rise"])
	for i: int in range(xs.size()):
		var row_p: Array[Vector3] = []
		var row_u: Array[Vector2] = []
		for j: int in range(zs.size()):
			row_p.append(Vector3(xs[i], dome_height(plan, xs[i], zs[j]), zs[j]))
			row_u.append(dome_uv(plan, xs[i], zs[j]) if painted else uv)
		points.append(row_p)
		uvs.append(row_u)
	var broken: bool = broken_stone(plan)
	if broken:
		build_broken(surface, stone if painted else surface, plan, uv, painted, broken_gaps(plan))
	for i: int in range(0 if broken else xs.size() - 1):
		for j: int in range(zs.size() - 1):
			if cut and hole.has_point(Vector2((xs[i] + xs[i + 1]) / 2.0, (zs[j] + zs[j + 1]) / 2.0)):
				continue
			var shade: float = 1.0 if painted else 0.88 + 0.10 * (lattice(seed, i, j) * 0.5 + 0.5)
			dome_quad(surface, points[i][j], points[i + 1][j], points[i + 1][j + 1], points[i][j + 1],
				uvs[i][j], uvs[i + 1][j], uvs[i + 1][j + 1], uvs[i][j + 1], Color(shade, shade, shade))
	var target: SurfaceTool = stone if painted else surface
	var end_colour := Color(0.78, 0.78, 0.78)
	var half: float = Grid.SIZE / 2.0
	var edge: float = float(plan["edge"])
	for side: int in range(4):
		if side_of(plan, side) != MOUTH:
			continue
		var line: Array[Vector3] = []
		for k: int in range(DOME_STEPS + 1):
			line.append(on_side(side, -half + Grid.SIZE * k / DOME_STEPS, edge))
		face_side(target, plan, side, line, crown + FACE_OVER, end_colour, uv)
	if cut:
		var walls: Array[Array] = []
		for side: int in range(4):
			var foot: Array[Vector3] = []
			var fixed: float = [hole.position.x, hole.position.y, hole.end.x, hole.end.y][side]
			var lines: PackedFloat32Array = zs if side % 2 == 0 else xs
			var lo: float = hole.position.y if side % 2 == 0 else hole.position.x
			var hi: float = hole.end.y if side % 2 == 0 else hole.end.x
			for at: float in lines:
				if at < lo - 0.001 or at > hi + 0.001:
					continue
				var pt: Vector3 = Vector3(fixed, 0.0, at) if side % 2 == 0 else Vector3(at, 0.0, fixed)
				pt.y = dome_height(plan, pt.x, pt.z)
				foot.append(pt)
			walls.append(foot)
		CeilingShaft.add(target, plan, walls, end_colour, uv)

static func vault_height(plan: Dictionary, across: float) -> float:
	return profile(float(plan["edge"]), float(plan["rise"]), plan.get("hall", Rect2()), 0, 0.0, across)

const COURSES: int = 12
const RIB_RECESS := 0.02

static func rib_depth(plan: Dictionary) -> float:
	if TypedRead.flag(plan, "painted"):
		return 0.35
	return 0.4 if TypedRead.flag(plan, "large") else 0.26

static func ribbed(plan: Dictionary) -> bool:
	return TypedRead.flag(plan, "dwarven") and not TypedRead.flag(plan, "unseen") and not TypedRead.flag(plan, "domed") \
		and not TypedRead.flag(look_row(TypedRead.text(plan, "look")), "plain")

static func rib_width(plan: Dictionary) -> float:
	if TypedRead.flag(plan, "painted"):
		return 0.9
	return 0.8 if TypedRead.flag(plan, "large") else 0.55

static func rib_spans(plan: Dictionary, rib_x: float, gone: Array[PackedVector2Array]) -> Array[Vector2]:
	var half := Grid.SIZE * 0.5
	var hole: Rect2 = plan["hole"]
	var width := rib_width(plan)
	var spans: Array[Vector2] = [Vector2(-half, half)]
	if not gone.is_empty():
		spans.clear()
		for held: Vector2 in BrokenVault.held_runs(gone, Vector2(rib_x, -half), Vector2(rib_x, half), Vector2(width / 2.0, 0.0)):
			spans.append(held - Vector2(half, half))
		if absf(rib_x) > half - width and not BrokenVault.standing(gone, Vector2(signf(rib_x) * (half - 0.01), 0.0)):
			spans.clear()
	if hole.has_area() and rib_x + width * 0.5 > hole.position.x and rib_x - width * 0.5 < hole.end.x:
		var parted: Array[Vector2] = []
		for span: Vector2 in spans:
			if span.x < hole.position.y:
				parted.append(Vector2(span.x, minf(span.y, hole.position.y)))
			if span.y > hole.end.y:
				parted.append(Vector2(maxf(span.x, hole.end.y), span.y))
		spans = parted
	return spans

static func rib_course(span: Vector2, course: int) -> Vector2:
	var half := Grid.SIZE * 0.5
	var z0 := -half + Grid.SIZE * course / COURSES
	var z1 := -half + Grid.SIZE * (course + 1) / COURSES
	var run := Vector2(maxf(z0, span.x), minf(z1, span.y))
	return run if run.y - run.x >= 0.01 else Vector2.ZERO

static func bearing_height(plan: Dictionary, point: Vector3, vault: float) -> float:
	for station: float in DwarvenHall.interior_ribs(plan):
		if absf(point.x - station) >= 0.0001:
			continue
		var gone: Array[PackedVector2Array] = []
		if broken_stone(plan):
			gone = broken_gaps(plan)
		for span: Vector2 in rib_spans(plan, station, gone):
			for s: int in COURSES:
				var run := rib_course(span, s)
				if run == Vector2.ZERO or point.z < run.x or point.z > run.y:
					continue
				var share := (point.z - run.x) / (run.y - run.x)
				return lerpf(vault_height(plan, run.x), vault_height(plan, run.y), share) - RIB_RECESS - rib_depth(plan)
	return vault


static func course_height(plan: Dictionary, across: float) -> float:
	var half: float = Grid.SIZE / 2.0
	var width: float = Grid.SIZE / COURSES
	var course: int = clampi(floori((across + half) / width), 0, COURSES - 1)
	var z0: float = -half + width * course
	return lerpf(vault_height(plan, z0), vault_height(plan, z0 + width), (across - z0) / width)

static func hewn_block(surface: SurfaceTool, piece: Rect2, z0: float, h0: float, z1: float, h1: float,
		shade: float, uv: Vector2) -> void:
	var a := lerpf(h0, h1, (piece.position.y - z0) / (z1 - z0))
	var b := lerpf(h0, h1, (piece.end.y - z0) / (z1 - z0))
	var ring: Array[Vector3] = [Vector3(piece.position.x, a, piece.position.y), Vector3(piece.end.x, a, piece.position.y),
		Vector3(piece.end.x, b, piece.end.y), Vector3(piece.position.x, b, piece.end.y)]
	var cut := Vector3(piece.get_center().x + (shade - 0.93) * piece.size.x, (a + b) * 0.5 - 0.085, piece.get_center().y)
	for i: int in 4:
		triangle(surface, ring[i], ring[(i + 1) % 4], cut, Vector3.DOWN, Color(shade, shade, shade), uv)

static func build_vault(surface: SurfaceTool, plan: Dictionary, uv: Vector2, stone: SurfaceTool = null) -> void:
	var hole: Rect2 = plan["hole"]
	var gaps: Array[Rect2] = left_out(plan)
	var half: float = Grid.SIZE / 2.0
	var plain: bool = bool(look_row(str(plan.get("look", ""))).get("plain", false))
	var picture: bool = not str(plan.get("picture", "")).is_empty()
	var carved := bool(plan.get("dwarven", false))
	var block: float = Grid.SIZE / 6.0 if carved else 2.0
	var joint: float = 0.028 if carved else 0.05
	var seed: int = int(plan["variant"]) * 104729 + 3
	var bed := Color(0.55, 0.55, 0.55)
	var edge: float = float(plan["edge"])
	var crown: float = maxf(vault_height(plan, 0.0), maxf(vault_height(plan, -half), vault_height(plan, half)))
	var broken: bool = broken_stone(plan)
	var gone: Array[PackedVector2Array] = []
	if broken:
		gone = broken_gaps(plan)
		build_broken(surface, stone if stone != null else surface, plan, uv, stone != null, gone)
		if stone != null:
			surface = stone
	elif stone != null or picture:
		for course: int in range(COURSES):
			var z0: float = -half + Grid.SIZE * course / COURSES
			var z1: float = -half + Grid.SIZE * (course + 1) / COURSES
			for piece: Rect2 in pieces_of(-half, half, z0, z1, across(gaps, z0, z1)):
				strip(surface, piece, z0, vault_height(plan, z0), z1, vault_height(plan, z1), Color.WHITE, uv)
		if stone != null:
			surface = stone
	for course: int in range(COURSES if stone == null and not picture and not broken else 0):
		var z0: float = -half + Grid.SIZE * course / COURSES
		var z1: float = -half + Grid.SIZE * (course + 1) / COURSES
		var h0: float = vault_height(plan, z0)
		var h1: float = vault_height(plan, z1)
		var stagger: float = block / 2.0 if course % 2 == 1 else 0.0
		var x: float = -half - stagger
		var index: int = 0
		var near: Array[Rect2] = across(gaps, z0, z1)
		while x < half:
			var x0: float = maxf(x, -half)
			var x1: float = minf(x + block, half)
			x += block
			index += 1
			if x1 - x0 < 0.05:
				continue
			for piece: Rect2 in pieces_of(x0, x1, z0, z1, near):
				strip(surface, piece, z0, h0 + 0.05, z1, h1 + 0.05, bed, uv)
			var shade: float = 0.84 + 0.18 * (lattice(seed, course, index) * 0.5 + 0.5)
			var sink: float = (0.13 if carved else 0.03) * (lattice(seed + 1, course, index) * 0.5 + 0.5)
			var bz0: float = z0 + joint
			var bz1: float = z1 - joint
			var bh0: float = vault_height(plan, bz0) - sink
			var bh1: float = vault_height(plan, bz1) - sink
			for piece: Rect2 in pieces_of(x0 + joint, x1 - joint, bz0, bz1, near):
				if carved:
					hewn_block(surface, piece, bz0, bh0, bz1, bh1, shade, uv)
				else:
					strip(surface, piece, bz0, bh0, bz1, bh1, Color(shade, shade, shade), uv)
	var end_colour := Color(0.78, 0.78, 0.78)
	var through: Array = plan.get("through", [])
	for side: int in [0, 2]:
		var shaft := Vector2(hole.position.y, hole.end.y) if hole_touches(hole, side) else Vector2.ZERO
		var state: String = side_of(plan, side)
		if state == OPEN and side < through.size() and bool(through[side]):
			continue
		var end: float = -half if side == 0 else half
		var low: float = edge - (NOTCH_DEEP if broken else 0.3) if state == WALL else edge
		for s: int in range(COURSES):
			var z0: float = -half + Grid.SIZE * s / COURSES
			var z1: float = -half + Grid.SIZE * (s + 1) / COURSES
			var marks: PackedFloat32Array = [z0, (z0 + z1) / 2.0, z1] if broken else PackedFloat32Array([z0, z1])
			for cut: float in [shaft.x, shaft.y]:
				if cut > z0 + 0.01 and cut < z1 - 0.01:
					marks.append(cut)
			marks.sort()
			for m: int in range(marks.size() - 1):
				var za: float = marks[m]
				var zb: float = marks[m + 1]
				if broken and not BrokenVault.standing(gone, Vector2(end * 0.999, (za + zb) / 2.0)):
					continue
				var toward := Vector3(-signf(end), 0.0, 0.0)
				if (za + zb) / 2.0 > shaft.x and (za + zb) / 2.0 < shaft.y:
					under_shaft(surface, plan, end, low, Vector2(za, zb), toward, end_colour, uv)
					continue
				quad(surface, Vector3(end, low, za), Vector3(end, low, zb), Vector3(end, vault_height(plan, zb) + 0.05, zb),
					Vector3(end, vault_height(plan, za) + 0.05, za), toward, end_colour, uv)
	if broken:
		close_notches(surface, plan, uv, gone, end_colour)
	for side: int in range(4):
		if side_of(plan, side) != MOUTH:
			continue
		var line: Array[Vector3] = []
		for k: int in range(COURSES + 1):
			line.append(on_side(side, -half + Grid.SIZE * k / COURSES, edge))
		face_side(surface, plan, side, line, crown + FACE_OVER, end_colour, uv)
	if plain:
		if hole.has_area():
			CeilingShaft.add(surface, plan, vault_feet(plan, hole), end_colour, uv)
		return
	var width := rib_width(plan)
	var depth := rib_depth(plan)
	var rib_colour := Color(0.97, 0.97, 0.97)
	var ribs: Array[float] = [-half + width / 2.0, half - width / 2.0]
	var interior := DwarvenHall.interior_ribs(plan)
	ribs.append_array(interior)
	for rib_x: float in ribs:
		if carved:
			if bool(plan.get("ruby", false)) and not hole.has_area() and rib_x in interior:
				var apex := Vector3(rib_x, vault_height(plan, 0.0) - depth - RIB_RECESS, 0.0)
				surface.set_uv(uv)
				DwarvenHall.block(surface, apex, Vector3(width + 0.2, 0.62, 0.72), 0.74)
				for normal: Vector3 in [Vector3.LEFT, Vector3.RIGHT]:
					DwarvenHall.ruby(surface, apex + normal * (width * 0.5 + 0.1) - Vector3.UP * 0.29, normal, 0.58, 0.54)
			for side: int in [1, 3]:
				if not DwarvenHall.bears(plan, side):
					continue
				var hand := -1.0 if side == 1 else 1.0
				var y := vault_height(plan, hand * half) - depth - RIB_RECESS
				var inner := hand * (half - 1.25)
				var lift := course_height(plan, inner) - vault_height(plan, hand * half)
				if lift > 0.001:
					var left := Vector3(rib_x - width * 0.5, y, inner)
					var right := left + Vector3.RIGHT * width
					var up := Vector3.UP * lift
					var back := Vector3.BACK * hand * 1.25
					quad(surface, left, right, right + up, left + up, -back, rib_colour, uv)
					triangle(surface, left, left + up, left + back, Vector3.LEFT, rib_colour * 0.9, uv)
					triangle(surface, right, right + up, right + back, Vector3.RIGHT, rib_colour * 0.9, uv)
				var stand := DwarvenHall.pier_foot(plan, side, rib_x) if rib_x in interior else NAN
				if not is_nan(stand):
					var projection := half - DwarvenHall.PIER_FACE
					var foot := Vector3(rib_x, stand, hand * (half - projection * 0.5))
					surface.set_uv(uv)
					DwarvenHall.support(surface, foot, y - 0.64 - stand, DwarvenHall.PILASTER_WIDTH, projection, true, Vector3.FORWARD * hand)
					if bool(plan.get("ruby", false)):
						var collar := DwarvenHall.end_height(y - 0.64 - stand)
						var jewel := foot + Vector3.UP * collar + Vector3.FORWARD * hand * projection * 0.36
						DwarvenHall.ruby(surface, jewel, Vector3.FORWARD * hand, y - 0.64 - stand - 2.0 * collar, 0.45)
				for tier: int in 3:
					var reach := 1.25 - tier * 0.22
					var span := minf(width + 0.36 - tier * 0.1, 2.0 * (half - absf(rib_x)))
					var centre := Vector3(rib_x, y - 0.105 - tier * 0.22, hand * (half - reach * 0.5))
					surface.set_uv(uv)
					DwarvenHall.block(surface, centre, Vector3(span, 0.22, reach), 0.93 - tier * 0.08)
		var l: float = rib_x - width / 2.0
		var r: float = rib_x + width / 2.0
		var spans := rib_spans(plan, rib_x, gone)
		for s: int in range(COURSES):
			for span: Vector2 in spans:
				var run := rib_course(span, s)
				if run == Vector2.ZERO:
					continue
				var h0: float = vault_height(plan, run.x) - RIB_RECESS
				var h1: float = vault_height(plan, run.y) - RIB_RECESS
				quad(surface, Vector3(l, h0 - depth, run.x), Vector3(r, h0 - depth, run.x),
					Vector3(r, h1 - depth, run.y), Vector3(l, h1 - depth, run.y), Vector3.DOWN, rib_colour, uv)
				quad(surface, Vector3(l, h0, run.x), Vector3(l, h0 - depth, run.x),
					Vector3(l, h1 - depth, run.y), Vector3(l, h1, run.y), Vector3.LEFT, rib_colour * 0.9, uv)
				quad(surface, Vector3(r, h0, run.x), Vector3(r, h0 - depth, run.x),
					Vector3(r, h1 - depth, run.y), Vector3(r, h1, run.y), Vector3.RIGHT, rib_colour * 0.9, uv)
				for end: int in range(2):
					var at: float = run[end]
					if absf(at) < half - 0.01 and is_equal_approx(at, span[end]):
						var h: float = vault_height(plan, at) - RIB_RECESS
						quad(surface, Vector3(l, h, at), Vector3(r, h, at), Vector3(r, h - depth, at),
							Vector3(l, h - depth, at), Vector3.BACK if end == 1 else Vector3.FORWARD, rib_colour * 0.85, uv)
	add_springing_ribs(surface, plan, uv, width, depth, rib_colour, gone)
	if hole.has_area():
		CeilingShaft.add(surface, plan, vault_feet(plan, hole), end_colour, uv)

const NOTCH_DEEP: float = 1.3

static func close_notches(surface: SurfaceTool, plan: Dictionary, uv: Vector2, gone: Array[PackedVector2Array], colour: Color) -> void:
	var half: float = Grid.SIZE / 2.0
	var edge: float = float(plan["edge"])
	var rows: Array[Array] = BrokenVault.by_row(int(plan["variant"]) % BUILT_VARIANTS, gone)
	for side: int in [1, 3]:
		if side_of(plan, side) != WALL:
			continue
		var at: float = (half - 0.04) * (-1.0 if side == 1 else 1.0)
		var opened: Array[Vector2] = []
		for gap: PackedVector2Array in rows[0 if side == 1 else BrokenVault.ROWS - 1]:
			opened.append(Vector2(gap[0].x, gap[1].x) if side == 1 else Vector2(gap[3].x, gap[2].x))
		for held: Vector2 in runs_less(Vector2(-half, half), opened):
			for span: Vector2 in side_spans(plan["hole"], side):
				var a: float = maxf(held.x, span.x)
				var b: float = minf(held.y, span.y)
				if b - a > 0.01:
					quad(surface, Vector3(a, edge - NOTCH_DEEP, at), Vector3(b, edge - NOTCH_DEEP, at), Vector3(b, edge + 0.05, at),
						Vector3(a, edge + 0.05, at), Vector3(0.0, 0.0, -signf(at)), colour, uv)

static func add_springing_ribs(surface: SurfaceTool, plan: Dictionary, uv: Vector2, width: float, depth: float,
		colour: Color, gone: Array[PackedVector2Array] = []) -> void:
	var half: float = Grid.SIZE / 2.0
	var hole: Rect2 = plan["hole"]
	var edge: float = float(plan["edge"])
	var low: float = edge - depth
	var reach: float = width * 0.8
	var haunch: float = reach + width
	for side: int in [1, 3]:
		if side_of(plan, side) != OPEN or side_runs_on(plan, side) or GradedHall.springs(plan, side):
			continue
		var outer: float = -half if side == 1 else half
		var inner: float = outer - signf(outer) * reach
		var far: float = outer - signf(outer) * haunch
		var top: float = vault_height(plan, far) + 0.02
		var inward := Vector3(0.0, 0.0, -signf(outer))
		var spans: Array[Vector2] = side_spans(hole, side)
		if not gone.is_empty():
			var held: Array[Vector2] = []
			for run: Vector2 in BrokenVault.held_runs(gone, Vector2(-half, outer * 0.9), Vector2(half, outer * 0.9), Vector2.ZERO):
				for span: Vector2 in spans:
					var shared := Vector2(maxf(span.x, run.x - half), minf(span.y, run.y - half))
					if shared.y - shared.x > 0.01:
						held.append(shared)
			spans = held
		for span: Vector2 in spans:
			var a: float = span.x
			var b: float = span.y
			quad(surface, Vector3(a, low, outer), Vector3(b, low, outer), Vector3(b, low, inner), Vector3(a, low, inner),
				Vector3.DOWN, colour, uv)
			quad(surface, Vector3(a, low, inner), Vector3(b, low, inner), Vector3(b, top, far), Vector3(a, top, far),
				inward + Vector3.DOWN, colour * 0.92, uv)
			quad(surface, Vector3(a, low, outer), Vector3(b, low, outer), Vector3(b, edge, outer), Vector3(a, edge, outer),
				-inward, colour * 0.9, uv)
			for end: float in [a, b]:
				var toward := Vector3(signf(end - (a + b) / 2.0), 0.0, 0.0)
				quad(surface, Vector3(end, low, outer), Vector3(end, low, inner), Vector3(end, top, far),
					Vector3(end, edge, outer), toward, colour * 0.85, uv)

static func under_shaft(surface: SurfaceTool, plan: Dictionary, end: float, low: float, run: Vector2, toward: Vector3, colour: Color, uv: Vector2) -> void:
	var from: float = course_height(plan, run.x) - SHAFT_FOOT
	var to: float = course_height(plan, run.y) - SHAFT_FOOT
	if maxf(from, to) <= low:
		return
	if minf(from, to) < low:
		var meets: float = lerpf(run.x, run.y, (low - from) / (to - from))
		run = Vector2(meets, run.y) if from < low else Vector2(run.x, meets)
	quad(surface, Vector3(end, low, run.x), Vector3(end, low, run.y), Vector3(end, maxf(to, low), run.y),
		Vector3(end, maxf(from, low), run.x), toward, colour, uv)

static func vault_feet(plan: Dictionary, hole: Rect2) -> Array[Array]:
	var half: float = Grid.SIZE / 2.0
	var width: float = Grid.SIZE / COURSES
	var across: PackedFloat32Array = [hole.position.y]
	for k: int in range(1, COURSES):
		var at: float = -half + width * k
		if at > hole.position.y + 0.01 and at < hole.end.y - 0.01:
			across.append(at)
	across.append(hole.end.y)
	var feet: Array[Array] = []
	for side: int in range(4):
		var foot: Array[Vector3] = []
		if side % 2 == 0:
			var x: float = hole.position.x if side == 0 else hole.end.x
			for z: float in across:
				foot.append(Vector3(x, course_height(plan, z), z))
		else:
			var z: float = hole.position.y if side == 1 else hole.end.y
			var h: float = course_height(plan, z)
			foot.append(Vector3(hole.position.x, h, z))
			foot.append(Vector3(hole.end.x, h, z))
		feet.append(foot)
	return feet

static func strip(surface: SurfaceTool, piece: Rect2, z0: float, h0: float, z1: float, h1: float,
		colour: Color, uv: Vector2) -> void:
	var a: float = lerpf(h0, h1, (piece.position.y - z0) / (z1 - z0))
	var b: float = lerpf(h0, h1, (piece.end.y - z0) / (z1 - z0))
	quad(surface, Vector3(piece.position.x, a, piece.position.y), Vector3(piece.end.x, a, piece.position.y),
		Vector3(piece.end.x, b, piece.end.y), Vector3(piece.position.x, b, piece.end.y), Vector3.DOWN, colour, uv)

static func build_timber(surface: SurfaceTool, plan: Dictionary) -> void:
	var hole: Rect2 = plan["hole"]
	var half: float = Grid.SIZE / 2.0
	var edge: float = float(plan["edge"])
	var seed: int = int(plan["variant"]) * 6007 + 11
	var board_colour: Color = plan.get("board", BOARD)
	var beam_colour: Color = plan.get("beam", BEAM)
	var gaps: Array[Rect2] = left_out(plan)
	var width := float(Grid.SIZE) / PLANKS
	var length := 8.0
	var gap := 0.006
	for p: int in range(PLANKS):
		var z0: float = -half + p * width
		var z1: float = z0 + width
		var stagger := 2.0 + 4.0 * posmod(p + int(plan["variant"]), 2)
		var x: float = -half - stagger
		var index: int = 0
		var near: Array[Rect2] = across(gaps, z0, z1)
		while x < half:
			var x0: float = maxf(x, -half)
			var x1: float = minf(x + length, half)
			x += length
			index += 1
			if x1 - x0 < 0.05:
				continue
			for piece: Rect2 in pieces_of(x0, x1, z0, z1, near):
				strip(surface, piece, z0, edge + 0.03, z1, edge + 0.03, GAP, Vector2.ZERO)
			var shade: float = 0.82 + 0.26 * (lattice(seed, p, index) * 0.5 + 0.5)
			for piece: Rect2 in pieces_of(x0 + gap, x1 - gap, z0 + gap, z1 - gap, near):
				strip(surface, piece, z0, edge, z1, edge, board_colour * shade, Vector2.RIGHT)
	var beam_width: float = 0.42
	var beam_depth: float = 0.48
	for beam: int in range(4):
		var bx: float = -6.0 + beam * 4.0
		var l: float = bx - beam_width / 2.0
		var r: float = bx + beam_width / 2.0
		var shade: float = 0.85 + 0.2 * (lattice(seed + 1, beam, 0) * 0.5 + 0.5)
		var colour: Color = beam_colour * shade
		var bottom: float = edge - beam_depth
		var crossed: bool = hole.has_area() and r > hole.position.x and l < hole.end.x
		for s: int in range(16):
			var z0: float = -half + s
			var z1: float = z0 + 1.0
			var runs: Array[Vector2] = [Vector2(z0, z1)]
			if crossed:
				runs.clear()
				if z0 < hole.position.y:
					runs.append(Vector2(z0, minf(z1, hole.position.y)))
				if z1 > hole.end.y:
					runs.append(Vector2(maxf(z0, hole.end.y), z1))
			for run: Vector2 in runs:
				if run.y - run.x < 0.01:
					continue
				quad(surface, Vector3(l, bottom, run.x), Vector3(r, bottom, run.x),
					Vector3(r, bottom, run.y), Vector3(l, bottom, run.y), Vector3.DOWN, colour, Vector2.ZERO)
				quad(surface, Vector3(l, edge, run.x), Vector3(l, bottom, run.x),
					Vector3(l, bottom, run.y), Vector3(l, edge, run.y), Vector3.LEFT, colour * 0.85, Vector2.ZERO)
				quad(surface, Vector3(r, edge, run.x), Vector3(r, bottom, run.x),
					Vector3(r, bottom, run.y), Vector3(r, edge, run.y), Vector3.RIGHT, colour * 0.85, Vector2.ZERO)
				for cut: float in [run.x, run.y]:
					var at_hole: bool = crossed and (is_equal_approx(cut, hole.position.y) or is_equal_approx(cut, hole.end.y))
					var at_side: bool = absf(cut) >= half - 0.01
					if at_side and not at_hole and side_runs_on(plan, 1 if cut < 0.0 else 3):
						continue
					if at_hole or at_side:
						var toward: Vector3 = Vector3.BACK if (at_hole and is_equal_approx(cut, hole.position.y)) \
							or (not at_hole and cut > 0.0) else Vector3.FORWARD
						quad(surface, Vector3(l, edge, cut), Vector3(r, edge, cut), Vector3(r, bottom, cut),
							Vector3(l, bottom, cut), toward, colour * 0.75, Vector2.ZERO)
	for side: int in range(4):
		if side_of(plan, side) != MOUTH:
			continue
		for span: Vector2 in side_spans(hole, side):
			var a: Vector3 = on_side(side, span.x, edge - 0.25)
			var b: Vector3 = on_side(side, span.y, edge - 0.25)
			var up := Vector3.UP * 0.6
			quad(surface, a, b, b + up, a + up, NORMALS[side], beam_colour * 0.9, Vector2.ZERO)
			quad(surface, a, b, b + up, a + up, -NORMALS[side], beam_colour * 0.8, Vector2.ZERO)
	if hole.has_area():
		var feet: Array[Array] = []
		for side: int in range(4):
			var fixed: float = [hole.position.x, hole.position.y, hole.end.x, hole.end.y][side]
			var foot: Array[Vector3] = []
			if side % 2 == 0:
				foot.append(Vector3(fixed, edge, hole.position.y))
				foot.append(Vector3(fixed, edge, hole.end.y))
			else:
				foot.append(Vector3(hole.position.x, edge, fixed))
				foot.append(Vector3(hole.end.x, edge, fixed))
			feet.append(foot)
		CeilingShaft.add(surface, plan, feet, board_colour * 1.2, Vector2.ZERO, true)
