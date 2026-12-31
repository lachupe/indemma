extends RefCounted
const LapSpy_room_ceiling = preload("res://tools/lap_spy.gd")

const DwarvenHall = preload("res://src/runtime/rooms/dwarven_hall.gd")
const GradedHall = preload("res://src/runtime/rooms/graded_hall.gd")
const DwarvenFront = preload("res://src/runtime/rooms/dwarven_front.gd")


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
	LapSpy_room_ceiling.lap("room_ceiling:72")
	var plan: Dictionary = plan_for(view, catalogue, overlay)
	LapSpy_room_ceiling.lap("room_ceiling:73")
	var scale: float = float(plan["scale"])
	LapSpy_room_ceiling.lap("room_ceiling:74")
	var node := MeshInstance3D.new()
	LapSpy_room_ceiling.lap("room_ceiling:75")
	node.name = "Ceiling"
	LapSpy_room_ceiling.lap("room_ceiling:76")
	if catalogue != null and HouseKitRoofs.clear_ceiling(catalogue, view.id):
		LapSpy_room_ceiling.lap("room_ceiling:77")
		node.set_meta("ceiling_kind", plan["kind"])
		LapSpy_room_ceiling.lap("room_ceiling:78")
		node.set_meta("ceiling_plan", plan)
		LapSpy_room_ceiling.lap("room_ceiling:79")
		return node
	LapSpy_room_ceiling.lap("room_ceiling:80")
	node.mesh = lifted(mesh_for(plan), view.ground_facts.relief, int(plan["turn"]), scale)
	LapSpy_room_ceiling.lap("room_ceiling:81")
	node.material_override = material_for(view, plan)
	LapSpy_room_ceiling.lap("room_ceiling:82")
	var art: Material = ceiling_art(view, catalogue, plan)
	LapSpy_room_ceiling.lap("room_ceiling:83")
	var skirt_look: Material = node.material_override if art == null or bool(plan.get("painted", false)) else art
	LapSpy_room_ceiling.lap("room_ceiling:84")
	if art != null and bool(plan.get("painted", false)) and node.mesh != null and node.mesh.get_surface_count() > 1:
		LapSpy_room_ceiling.lap("room_ceiling:85")
		node.set_surface_override_material(0, art)
		LapSpy_room_ceiling.lap("room_ceiling:86")
		node.set_surface_override_material(1, node.material_override)
		LapSpy_room_ceiling.lap("room_ceiling:87")
		node.material_override = null
	elif art != null:
		LapSpy_room_ceiling.lap("room_ceiling:89")
		node.material_override = art
	LapSpy_room_ceiling.lap("room_ceiling:90")
	DrawReach.none(node)
	LapSpy_room_ceiling.lap("room_ceiling:91")
	node.rotation.y = float(plan["turn"]) * PI / 2.0
	LapSpy_room_ceiling.lap("room_ceiling:92")
	node.scale = Vector3(1.0, scale, 1.0)
	LapSpy_room_ceiling.lap("room_ceiling:93")
	node.set_meta("ceiling_kind", plan["kind"])
	LapSpy_room_ceiling.lap("room_ceiling:94")
	node.set_meta("ceiling_plan", plan)
	LapSpy_room_ceiling.lap("room_ceiling:95")
	if bool(plan.get("unseen", false)) and overlay != null and catalogue != null \
			and overlay.resolve(catalogue, view.id).get("envelope") is Dictionary:
		LapSpy_room_ceiling.lap("room_ceiling:97")
		node.mesh = null
		LapSpy_room_ceiling.lap("room_ceiling:98")
		node.set_meta("envelope_dark", true)
		LapSpy_room_ceiling.lap("room_ceiling:99")
		return node
	LapSpy_room_ceiling.lap("room_ceiling:100")
	var caves: Array[String] = []
	LapSpy_room_ceiling.lap("room_ceiling:101")
	var face: ArrayMesh = seam_face(plan, caves)
	LapSpy_room_ceiling.lap("room_ceiling:102")
	if face != null:
		LapSpy_room_ceiling.lap("room_ceiling:103")
		var closing := MeshInstance3D.new()
		LapSpy_room_ceiling.lap("room_ceiling:104")
		closing.name = SEAM_FACE
		LapSpy_room_ceiling.lap("room_ceiling:105")
		closing.mesh = lifted(face, view.ground_facts.relief, int(plan["turn"]), scale)
		LapSpy_room_ceiling.lap("room_ceiling:106")
		var unseen: bool = bool(plan.get("unseen", false))
		LapSpy_room_ceiling.lap("room_ceiling:107")
		var first: int = closing.mesh.get_surface_count() - caves.size()
		LapSpy_room_ceiling.lap("room_ceiling:108")
		for i: int in range(first):
			LapSpy_room_ceiling.lap("room_ceiling:109")
			closing.set_surface_override_material(i, CaveLight.lost_face() if unseen else skirt_look)
		LapSpy_room_ceiling.lap("room_ceiling:110")
		for i: int in range(caves.size()):
			LapSpy_room_ceiling.lap("room_ceiling:111")
			var rock: Material = RockMass.shell_face(catalogue, caves[i])
			LapSpy_room_ceiling.lap("room_ceiling:112")
			if rock == null:
				LapSpy_room_ceiling.lap("room_ceiling:113")
				rock = view.face_material() if unseen else skirt_look
			LapSpy_room_ceiling.lap("room_ceiling:114")
			closing.set_surface_override_material(first + i, rock)
		LapSpy_room_ceiling.lap("room_ceiling:115")
		DrawReach.none(closing)
		LapSpy_room_ceiling.lap("room_ceiling:116")
		node.add_child(closing)
	LapSpy_room_ceiling.lap("room_ceiling:117")
	var stones_down: ArrayMesh = fallen_stones(plan)
	LapSpy_room_ceiling.lap("room_ceiling:118")
	if stones_down != null:
		LapSpy_room_ceiling.lap("room_ceiling:119")
		var heap := MeshInstance3D.new()
		LapSpy_room_ceiling.lap("room_ceiling:120")
		heap.name = FALLEN_STONES
		LapSpy_room_ceiling.lap("room_ceiling:121")
		heap.mesh = lifted(stones_down, view.ground_facts.relief, int(plan["turn"]), scale)
		LapSpy_room_ceiling.lap("room_ceiling:122")
		heap.material_override = material_for(view, plan) if not str(plan.get("picture", "")).is_empty() \
				else MaterialLibrary.standard(PLAIN_STONE * view.kit_tint.lerp(Color.WHITE, 0.6), 1.0, MaterialLibrary.VERTEX_COLOURS)
		LapSpy_room_ceiling.lap("room_ceiling:124")
		DrawReach.none(heap)
		LapSpy_room_ceiling.lap("room_ceiling:125")
		node.add_child(heap)
	LapSpy_room_ceiling.lap("room_ceiling:126")
	var veil: ArrayMesh = dark_veil(plan)
	LapSpy_room_ceiling.lap("room_ceiling:127")
	if veil != null:
		LapSpy_room_ceiling.lap("room_ceiling:128")
		var hung := MeshInstance3D.new()
		LapSpy_room_ceiling.lap("room_ceiling:129")
		hung.name = VEIL
		LapSpy_room_ceiling.lap("room_ceiling:130")
		hung.mesh = lifted(veil, view.ground_facts.relief, int(plan["turn"]), scale)
		LapSpy_room_ceiling.lap("room_ceiling:131")
		hung.material_override = CaveLight.lost_veil()
		LapSpy_room_ceiling.lap("room_ceiling:132")
		DrawReach.none(hung)
		LapSpy_room_ceiling.lap("room_ceiling:133")
		hung.sorting_offset = VEIL_AFTER
		LapSpy_room_ceiling.lap("room_ceiling:134")
		node.add_child(hung)
	LapSpy_room_ceiling.lap("room_ceiling:135")
	if TypedRead.flag(plan, "dwarven"):
		LapSpy_room_ceiling.lap("room_ceiling:136")
		const DwarvenGalleries = preload("res://src/runtime/rooms/dwarven_galleries.gd")
		LapSpy_room_ceiling.lap("room_ceiling:137")
		DwarvenGalleries.build(node, view, catalogue, plan)
	LapSpy_room_ceiling.lap("room_ceiling:138")
	DwarvenFront.close(node, view, catalogue, overlay, plan)
	LapSpy_room_ceiling.lap("room_ceiling:139")
	return node

static func refresh_columns(view: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	LapSpy_room_ceiling.lap("room_ceiling:142")
	var node := view.ceiling
	LapSpy_room_ceiling.lap("room_ceiling:143")
	if node == null or node.mesh == null:
		LapSpy_room_ceiling.lap("room_ceiling:144")
		return
	LapSpy_room_ceiling.lap("room_ceiling:145")
	var plan := plan_for(view, catalogue, overlay)
	LapSpy_room_ceiling.lap("room_ceiling:146")
	if not ribbed(plan):
		LapSpy_room_ceiling.lap("room_ceiling:147")
		return
	LapSpy_room_ceiling.lap("room_ceiling:148")
	node.mesh = lifted(mesh_for(plan), view.ground_facts.relief, TypedRead.int_of(plan, "turn"), TypedRead.num(plan, "scale"))
	LapSpy_room_ceiling.lap("room_ceiling:149")
	node.set_meta("ceiling_plan", plan)

static func height_over(view: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay, point: Vector3, column: bool = false) -> float:
	LapSpy_room_ceiling.lap("room_ceiling:152")
	return height_of_plan(view, plan_for(view, catalogue, overlay), point, column)

static func height_of_plan(view: MapRoomView, plan: Dictionary, point: Vector3, column: bool = false) -> float:
	LapSpy_room_ceiling.lap("room_ceiling:155")
	var own: Vector3 = Basis(Vector3.UP, -float(plan["turn"]) * PI / 2.0) * point
	LapSpy_room_ceiling.lap("room_ceiling:156")
	var height: float = float(plan["edge"])
	LapSpy_room_ceiling.lap("room_ceiling:157")
	if not bool(plan.get("unseen", false)):
		LapSpy_room_ceiling.lap("room_ceiling:158")
		var kind: String = str(plan["kind"])
		LapSpy_room_ceiling.lap("room_ceiling:159")
		match ROCK if ROCKY.has(kind) else kind:
			ROCK:
				LapSpy_room_ceiling.lap("room_ceiling:161")
				height = rock_drawn(view, plan, own)
			HEWN, VAULT:
				LapSpy_room_ceiling.lap("room_ceiling:163")
				height = dome_height(plan, own.x, own.z) if bool(plan.get("domed", false)) else course_height(plan, own.z)
	LapSpy_room_ceiling.lap("room_ceiling:164")
	var top := height * TypedRead.num(plan, "scale")
	LapSpy_room_ceiling.lap("room_ceiling:165")
	if column and ribbed(plan):
		LapSpy_room_ceiling.lap("room_ceiling:166")
		top = bearing_height(plan, own, height) * TypedRead.num(plan, "scale")
		LapSpy_room_ceiling.lap("room_ceiling:167")
		top += GroundHeight.room_lift_at(view.ground_facts.relief, Vector2(point.x, point.z))
	LapSpy_room_ceiling.lap("room_ceiling:168")
	return top

static func plan_for(view: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay) -> Dictionary:
	LapSpy_room_ceiling.lap("room_ceiling:171")
	var mapped: bool = catalogue != null and overlay != null and catalogue.room_table.has(view.id)
	LapSpy_room_ceiling.lap("room_ceiling:172")
	var scale: float = scale_of_view(view, catalogue)
	LapSpy_room_ceiling.lap("room_ceiling:173")
	var outline: Dictionary = outline_of(catalogue, overlay, view.id, view.boundary_styles) if mapped \
		else outline_of_view(view)
	LapSpy_room_ceiling.lap("room_ceiling:175")
	var kind: String = outline["kind"]
	LapSpy_room_ceiling.lap("room_ceiling:176")
	var edge: float = outline["edge"]
	LapSpy_room_ceiling.lap("room_ceiling:177")
	var rise: float = outline["rise"]
	LapSpy_room_ceiling.lap("room_ceiling:178")
	var room_sides: Array = outline["sides"]
	LapSpy_room_ceiling.lap("room_ceiling:179")
	var seed: int = absi(view.id.hash())
	LapSpy_room_ceiling.lap("room_ceiling:180")
	var vaulted: bool = kind == HEWN or kind == VAULT
	LapSpy_room_ceiling.lap("room_ceiling:181")
	var room_through: Array[bool] = [false, false, false, false]
	LapSpy_room_ceiling.lap("room_ceiling:182")
	var beams: int = int(outline.get("beams", -1))
	LapSpy_room_ceiling.lap("room_ceiling:183")
	var hall_id: String = str(outline.get("hall_id", ""))
	LapSpy_room_ceiling.lap("room_ceiling:184")
	var lower: Array[float] = [-1.0, -1.0, -1.0, -1.0]
	LapSpy_room_ceiling.lap("room_ceiling:185")
	if mapped:
		LapSpy_room_ceiling.lap("room_ceiling:186")
		for side: int in range(4):
			LapSpy_room_ceiling.lap("room_ceiling:187")
			if room_sides[side] != OPEN:
				LapSpy_room_ceiling.lap("room_ceiling:188")
				continue
			LapSpy_room_ceiling.lap("room_ceiling:189")
			var beyond: String = str(outline["across"][side])
			LapSpy_room_ceiling.lap("room_ceiling:190")
			if beyond.is_empty():
				LapSpy_room_ceiling.lap("room_ceiling:191")
				continue
			LapSpy_room_ceiling.lap("room_ceiling:192")
			var theirs: Dictionary = outline_of(catalogue, overlay, beyond)
			LapSpy_room_ceiling.lap("room_ceiling:193")
			var their_top: float = float(theirs["tops"][(side + 2) % 4]) * MapLayout.room_scale(catalogue.layout, beyond) \
				+ floor_of(catalogue, beyond) - floor_of(catalogue, view.id)
			LapSpy_room_ceiling.lap("room_ceiling:195")
			var kit: bool = kit_roofed(catalogue, beyond)
			LapSpy_room_ceiling.lap("room_ceiling:196")
			if not kit:
				LapSpy_room_ceiling.lap("room_ceiling:197")
				their_top = minf(their_top, standard_edge() * scale + floor_of(catalogue, beyond) - floor_of(catalogue, view.id))
			LapSpy_room_ceiling.lap("room_ceiling:198")
			if kit and not hall_id.is_empty() and str(theirs.get("hall_id", "")) == hall_id and str(theirs["kind"]) != TIMBER \
					and (str(theirs["kind"]) in ROCKY) == (kind in ROCKY) and drawn_alike(catalogue, view.id, beyond, side):
				LapSpy_room_ceiling.lap("room_ceiling:200")
				room_through[side] = true
			elif their_top < float(outline["tops"][side]) * scale - SEAM_LEAST:
				LapSpy_room_ceiling.lap("room_ceiling:202")
				lower[side] = their_top / scale
	LapSpy_room_ceiling.lap("room_ceiling:203")
	var roofs: Array[float] = [-1.0, -1.0, -1.0, -1.0]
	LapSpy_room_ceiling.lap("room_ceiling:204")
	for side: int in range(4):
		LapSpy_room_ceiling.lap("room_ceiling:205")
		var seam: Vector2 = TileStore.of(catalogue).seam_of(view.id, side) if mapped and room_sides[side] == OPEN else Vector2.ZERO
		LapSpy_room_ceiling.lap("room_ceiling:206")
		if seam != Vector2.ZERO:
			LapSpy_room_ceiling.lap("room_ceiling:207")
			lower[side] = minf(seam.x / scale, lower[side] if lower[side] >= 0.0 else float(outline["tops"][side]))
			LapSpy_room_ceiling.lap("room_ceiling:208")
			roofs[side] = seam.y / scale
	LapSpy_room_ceiling.lap("room_ceiling:209")
	if (vaulted or beams >= 0) and mapped:
		LapSpy_room_ceiling.lap("room_ceiling:210")
		for side: int in range(4):
			LapSpy_room_ceiling.lap("room_ceiling:211")
			if room_through[side] or room_sides[side] != OPEN or side % 2 != (int(outline["axis"]) if vaulted else beams):
				LapSpy_room_ceiling.lap("room_ceiling:212")
				continue
			LapSpy_room_ceiling.lap("room_ceiling:213")
			var beyond: String = str(outline["across"][side])
			LapSpy_room_ceiling.lap("room_ceiling:214")
			if beyond.is_empty() or not kit_roofed(catalogue, beyond):
				LapSpy_room_ceiling.lap("room_ceiling:215")
				continue
			LapSpy_room_ceiling.lap("room_ceiling:216")
			var built: MapRoomView = view.drawn_view_of.call(beyond) if view.drawn_view_of.is_valid() else null
			LapSpy_room_ceiling.lap("room_ceiling:217")
			var theirs: Dictionary = outline_of(catalogue, overlay, beyond,
				built.boundary_styles if built != null else [])
			LapSpy_room_ceiling.lap("room_ceiling:219")
			if vaulted:
				LapSpy_room_ceiling.lap("room_ceiling:220")
				room_through[side] = not bool(outline.get("domed", false)) and not bool(theirs.get("domed", false)) \
					and str(theirs["kind"]) in [HEWN, VAULT] and int(theirs["axis"]) == int(outline["axis"]) \
					and is_equal_approx(float(theirs["rise"]), rise) and is_equal_approx(float(theirs["edge"]), edge) \
					and str(theirs.get("hall_id", "")) == hall_id \
					and drawn_alike(catalogue, view.id, beyond, side, not hall_id.is_empty() and theirs["sides"][(side + 2) % 4] == OPEN)
			else:
				LapSpy_room_ceiling.lap("room_ceiling:226")
				room_through[side] = str(theirs["kind"]) == TIMBER and int(theirs.get("beams", -1)) == beams \
					and is_equal_approx(float(theirs["edge"]), edge) and drawn_alike(catalogue, view.id, beyond, side)
	LapSpy_room_ceiling.lap("room_ceiling:228")
	var look: String = str(outline.get("look", ""))
	LapSpy_room_ceiling.lap("room_ceiling:229")
	var family: String = "natural" if ROCKY.has(kind) else "worked"
	LapSpy_room_ceiling.lap("room_ceiling:230")
	var room_hole := Rect2()
	LapSpy_room_ceiling.lap("room_ceiling:231")
	var up: Dictionary = view.anchors.get("exit:up", {})
	LapSpy_room_ceiling.lap("room_ceiling:232")
	if "up" in view.vertical_exits and WayShape.drawn_room_end(up) and WayShape.top_of(up, "up") > edge - 0.4:
		LapSpy_room_ceiling.lap("room_ceiling:233")
		room_hole = opening_for(WayShape.stairwell_rect("up", up), up)
	LapSpy_room_ceiling.lap("room_ceiling:234")
	var skirts: Array[float] = []
	LapSpy_room_ceiling.lap("room_ceiling:235")
	var seam_skirts: Array[float] = [-1.0, -1.0, -1.0, -1.0]
	LapSpy_room_ceiling.lap("room_ceiling:236")
	var relief: PackedFloat32Array = view.ground_facts.relief
	LapSpy_room_ceiling.lap("room_ceiling:237")
	var run_skirts: Array[Array] = [[], [], [], []]
	LapSpy_room_ceiling.lap("room_ceiling:238")
	for side: int in range(4):
		LapSpy_room_ceiling.lap("room_ceiling:239")
		var top: float = RoomSides.side_top(view, side, false)
		LapSpy_room_ceiling.lap("room_ceiling:240")
		if top > 0.0:
			LapSpy_room_ceiling.lap("room_ceiling:241")
			top -= GroundHeight.room_lift_at(relief, Vector2(NORMALS[side].x, NORMALS[side].z) * Grid.SIZE * 0.5)
			LapSpy_room_ceiling.lap("room_ceiling:242")
			top /= scale
		LapSpy_room_ceiling.lap("room_ceiling:243")
		var skirt: float = skirt_start(top, float(outline["tops"][side]), float(outline.get("lift", 0.0)), family == "worked" and room_sides[side] == WALL, lower[side])
		LapSpy_room_ceiling.lap("room_ceiling:244")
		if roofs[side] >= 0.0:
			LapSpy_room_ceiling.lap("room_ceiling:245")
			seam_skirts[side] = skirt
			LapSpy_room_ceiling.lap("room_ceiling:246")
			skirts.append(-1.0)
		else:
			LapSpy_room_ceiling.lap("room_ceiling:248")
			skirts.append(skirt)
			LapSpy_room_ceiling.lap("room_ceiling:249")
			if lower[side] < 0.0:
				LapSpy_room_ceiling.lap("room_ceiling:250")
				run_skirts[side] = skirts_of_runs(RoomBuild.runs_of(catalogue, RoomBuild.side(view, side)), RoomBuild.side(view, side).has("storey_top"), float(outline["tops"][side]), scale, skirt)
	LapSpy_room_ceiling.lap("room_ceiling:251")
	var dark_aprons: Array[float] = [-1.0, -1.0, -1.0, -1.0]
	LapSpy_room_ceiling.lap("room_ceiling:252")
	if bool(outline.get("unseen", false)):
		LapSpy_room_ceiling.lap("room_ceiling:253")
		for side: int in range(4):
			LapSpy_room_ceiling.lap("room_ceiling:254")
			if room_sides[side] == OPEN and lower[side] >= 0.0:
				LapSpy_room_ceiling.lap("room_ceiling:255")
				dark_aprons[side] = snappedf(lower[side] - 0.3, 0.05)
	LapSpy_room_ceiling.lap("room_ceiling:256")
	var turns: Array[int] = [0, 1, 2, 3]
	LapSpy_room_ceiling.lap("room_ceiling:257")
	if vaulted:
		LapSpy_room_ceiling.lap("room_ceiling:258")
		turns.assign([int(outline["axis"]), int(outline["axis"]) + 2])
	elif beams >= 0:
		LapSpy_room_ceiling.lap("room_ceiling:260")
		turns.assign([beams + 1, posmod(beams + 3, 4)])
	LapSpy_room_ceiling.lap("room_ceiling:261")
	var best: String = ""
	LapSpy_room_ceiling.lap("room_ceiling:262")
	var even: Array[int] = []
	LapSpy_room_ceiling.lap("room_ceiling:263")
	for candidate: int in turns:
		LapSpy_room_ceiling.lap("room_ceiling:264")
		var arranged: String = ""
		LapSpy_room_ceiling.lap("room_ceiling:265")
		for m: int in range(4):
			LapSpy_room_ceiling.lap("room_ceiling:266")
			arranged += "%s%d," % [room_sides[posmod(m - candidate, 4)], int(room_through[posmod(m - candidate, 4)])]
		LapSpy_room_ceiling.lap("room_ceiling:267")
		if even.is_empty() or arranged < best:
			LapSpy_room_ceiling.lap("room_ceiling:268")
			best = arranged
			LapSpy_room_ceiling.lap("room_ceiling:269")
			even.clear()
		LapSpy_room_ceiling.lap("room_ceiling:270")
		if arranged == best:
			LapSpy_room_ceiling.lap("room_ceiling:271")
			even.append(candidate)
	LapSpy_room_ceiling.lap("room_ceiling:272")
	var turn: int = even[(seed / VARIANTS) % even.size()]
	LapSpy_room_ceiling.lap("room_ceiling:273")
	var sides: Array[String] = []
	LapSpy_room_ceiling.lap("room_ceiling:274")
	var through: Array[bool] = []
	LapSpy_room_ceiling.lap("room_ceiling:275")
	var fitted := vaulted and DwarvenHall.fitted(view, catalogue)
	LapSpy_room_ceiling.lap("room_ceiling:276")
	var crags := kind == ROCK and mapped and edge > 5.0 and DwarvenHall.selected(catalogue, view.id, WallKits.row("dwarven"))
	LapSpy_room_ceiling.lap("room_ceiling:277")
	var ruby := fitted and mapped and TypedRead.text(TypedRead.dict(overlay.resolve(catalogue, view.id), "materials"), "floor_look") == "ruby"
	LapSpy_room_ceiling.lap("room_ceiling:278")
	var columns: Array[Dictionary] = []
	LapSpy_room_ceiling.lap("room_ceiling:279")
	if fitted and mapped:
		LapSpy_room_ceiling.lap("room_ceiling:280")
		columns = overlay.room_items(catalogue, view.id, false)
		LapSpy_room_ceiling.lap("room_ceiling:281")
		for side: int in 4:
			LapSpy_room_ceiling.lap("room_ceiling:282")
			if room_sides[side] != WALL and run_skirts[side].is_empty():
				LapSpy_room_ceiling.lap("room_ceiling:283")
				run_skirts[side] = grade_returns(catalogue, view.id, side)
	LapSpy_room_ceiling.lap("room_ceiling:284")
	var stations: Array[float] = []
	LapSpy_room_ceiling.lap("room_ceiling:285")
	if fitted:
		LapSpy_room_ceiling.lap("room_ceiling:286")
		stations = DwarvenHall.column_stations(columns, turn, view.loose_hall_columns)
	LapSpy_room_ceiling.lap("room_ceiling:287")
	var loose := fitted and (not view.loose_hall_columns.is_empty() or columns.any(DwarvenHall.loose_column))
	LapSpy_room_ceiling.lap("room_ceiling:288")
	var openings := 0
	LapSpy_room_ceiling.lap("room_ceiling:289")
	for m: int in range(4):
		LapSpy_room_ceiling.lap("room_ceiling:290")
		sides.append(str(room_sides[posmod(m - turn, 4)]))
		LapSpy_room_ceiling.lap("room_ceiling:291")
		through.append(room_through[posmod(m - turn, 4)])
		LapSpy_room_ceiling.lap("room_ceiling:292")
		if fitted and m in [1, 3]:
			LapSpy_room_ceiling.lap("room_ceiling:293")
			var side := posmod(m - turn, 4)
			LapSpy_room_ceiling.lap("room_ceiling:294")
			var closure := BakedEdges.closure_on(catalogue, view.id, side)
			LapSpy_room_ceiling.lap("room_ceiling:295")
			var open := side < view.open_sides.size() and view.open_sides[side]
			LapSpy_room_ceiling.lap("room_ceiling:296")
			if open or view.doors.has(Grid.SIDES[side]) or bool(closure["opening"]) or bool(closure["door"]):
				LapSpy_room_ceiling.lap("room_ceiling:297")
				openings |= 1 << m
	LapSpy_room_ceiling.lap("room_ceiling:298")
	var plan := {"skirts": skirts, "run_skirts": run_skirts, "seam_skirts": seam_skirts, "seam_roofs": roofs, "seam_across": outline.get("across", []), "scale": scale,
		"stretch": catalogue.layout.dims_of(view.id) if mapped else Vector2.ONE,
		"crags": crags, "dwarven": fitted, "dwarven_openings": openings, "ruby": ruby, "brackets_only": view.ground_facts.on_slope,
		"kind": kind, "edge": snappedf(edge, 0.01), "rise": snappedf(rise, 0.05),
		"column_stations": stations, "loose_columns": loose,
		"variant": seed % (VARIANTS if ROCKY.has(kind) else BUILT_VARIANTS), "turn": turn,
		"family": family, "look": look, "picture": "" if bool(outline.get("unseen", false)) else stone_picture(view, catalogue, overlay, kind, look, bool(outline.get("domed", false))), "board": look_colour(look, "board", BOARD), "beam": look_colour(look, "beam", BEAM),
		"hole": turn_rect(room_hole, -turn), "room_hole": room_hole,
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
	LapSpy_room_ceiling.lap("room_ceiling:317")
	if fitted and mapped:
		LapSpy_room_ceiling.lap("room_ceiling:318")
		GradedHall.fit(view, catalogue, plan)
	LapSpy_room_ceiling.lap("room_ceiling:319")
	return plan

static func grade_returns(catalogue: MapCatalogue, id: String, side: int) -> Array:
	LapSpy_room_ceiling.lap("room_ceiling:322")
	var layout := catalogue.layout
	LapSpy_room_ceiling.lap("room_ceiling:323")
	var leads := catalogue.room_table.leads(id, Grid.SIDES[side])
	LapSpy_room_ceiling.lap("room_ceiling:324")
	if leads.size() != 1 or layout.ground == null:
		LapSpy_room_ceiling.lap("room_ceiling:325")
		return []
	LapSpy_room_ceiling.lap("room_ceiling:326")
	var other: String = leads[0]
	LapSpy_room_ceiling.lap("room_ceiling:327")
	if not catalogue.room_table.has(other) or layout.frame_of(other) != layout.frame_of(id) or layout.storey_of(other) == layout.storey_of(id):
		LapSpy_room_ceiling.lap("room_ceiling:328")
		return []
	LapSpy_room_ceiling.lap("room_ceiling:329")
	if not (layout.ground.on_slope(id) or layout.ground.on_slope(other)):
		LapSpy_room_ceiling.lap("room_ceiling:330")
		return []
	LapSpy_room_ceiling.lap("room_ceiling:331")
	return returns_at(layout.rect_of(id), layout.rect_of(other), side)

static func returns_at(here: Rect2, there: Rect2, side: int) -> Array:
	LapSpy_room_ceiling.lap("room_ceiling:334")
	var runs: Array[Vector3] = []
	LapSpy_room_ceiling.lap("room_ceiling:335")
	if not is_equal_approx(RectIndex.side_line(here, side), RectIndex.side_line(there, (side + 2) % 4)):
		LapSpy_room_ceiling.lap("room_ceiling:336")
		return runs
	LapSpy_room_ceiling.lap("room_ceiling:337")
	var span := RectIndex.side_span(here, side)
	LapSpy_room_ceiling.lap("room_ceiling:338")
	var passable := RectIndex.overlap_along(here, there, side)
	LapSpy_room_ceiling.lap("room_ceiling:339")
	if passable.y <= passable.x or span.y <= span.x:
		LapSpy_room_ceiling.lap("room_ceiling:340")
		return runs
	LapSpy_room_ceiling.lap("room_ceiling:341")
	var half := Grid.SIZE * 0.5
	LapSpy_room_ceiling.lap("room_ceiling:342")
	var hole := (passable - Vector2.ONE * span.x) * Grid.SIZE / (span.y - span.x) - Vector2.ONE * half
	LapSpy_room_ceiling.lap("room_ceiling:343")
	if side >= 2:
		LapSpy_room_ceiling.lap("room_ceiling:344")
		hole = Vector2(-hole.y, -hole.x)
	LapSpy_room_ceiling.lap("room_ceiling:345")
	if hole.x > -half + 0.01:
		LapSpy_room_ceiling.lap("room_ceiling:346")
		runs.append(Vector3(-half, hole.x, -0.15))
	LapSpy_room_ceiling.lap("room_ceiling:347")
	if hole.y < half - 0.01:
		LapSpy_room_ceiling.lap("room_ceiling:348")
		runs.append(Vector3(hole.y, half, -0.15))
	LapSpy_room_ceiling.lap("room_ceiling:349")
	return runs

static func same_span(a: Rect2, b: Rect2, side: int) -> bool:
	LapSpy_room_ceiling.lap("room_ceiling:352")
	var opposite := (side + 2) % 4
	LapSpy_room_ceiling.lap("room_ceiling:353")
	return is_equal_approx(RectIndex.side_line(a, side), RectIndex.side_line(b, opposite)) \
		and aligned(a, b, side) and aligned(b, a, opposite)

static func drawn_alike(catalogue: MapCatalogue, id: String, beyond: String, side: int, shared_vault: bool = false) -> bool:
	LapSpy_room_ceiling.lap("room_ceiling:357")
	var layout: MapLayout = catalogue.layout
	LapSpy_room_ceiling.lap("room_ceiling:358")
	var a := layout.rect_of(id)
	LapSpy_room_ceiling.lap("room_ceiling:359")
	var b := layout.rect_of(beyond)
	LapSpy_room_ceiling.lap("room_ceiling:360")
	if not a.size.is_equal_approx(b.size):
		LapSpy_room_ceiling.lap("room_ceiling:361")
		if not shared_vault or not same_span(a, b, side) or not DwarvenHall.fitted_edge(catalogue, PackedStringArray([id, beyond])):
			LapSpy_room_ceiling.lap("room_ceiling:362")
			return false
	LapSpy_room_ceiling.lap("room_ceiling:363")
	return is_equal_approx(MapLayout.room_scale(layout, id), MapLayout.room_scale(layout, beyond)) \
		and aligned(a, b, side) \
		and absf(floor_of(catalogue, id) - floor_of(catalogue, beyond)) <= SEAM_LEAST

static func skirt_start(top: float, meets: float, lift: float, reaches_wall: bool, lower: float) -> float:
	LapSpy_room_ceiling.lap("room_ceiling:368")
	if lower >= 0.0:
		LapSpy_room_ceiling.lap("room_ceiling:369")
		return snappedf(lower - 0.05, 0.05)
	LapSpy_room_ceiling.lap("room_ceiling:370")
	var most: float = INF if lift > 0.0 or reaches_wall else MAX_SKIRT
	LapSpy_room_ceiling.lap("room_ceiling:371")
	return snappedf(maxf(top - 0.05, meets - most), 0.05) if top > 0.0 and top < meets - 0.1 else -1.0

static func skirts_of_runs(runs: Array, storeyed: bool, meets: float, scale: float, whole: float) -> Array:
	LapSpy_room_ceiling.lap("room_ceiling:374")
	var made: Array = []
	LapSpy_room_ceiling.lap("room_ceiling:375")
	if storeyed:
		LapSpy_room_ceiling.lap("room_ceiling:376")
		return made
	LapSpy_room_ceiling.lap("room_ceiling:377")
	for run: Array in runs:
		LapSpy_room_ceiling.lap("room_ceiling:378")
		var top: float = float(run[2]) / scale
		LapSpy_room_ceiling.lap("room_ceiling:379")
		if top < RUN_STANDS or top >= meets - RUN_SHORT:
			LapSpy_room_ceiling.lap("room_ceiling:380")
			continue
		LapSpy_room_ceiling.lap("room_ceiling:381")
		var bottom: float = snappedf(top - RUN_BEHIND, 0.05)
		LapSpy_room_ceiling.lap("room_ceiling:382")
		if whole < 0.0 or bottom < whole:
			LapSpy_room_ceiling.lap("room_ceiling:383")
			made.append(Vector3(float(run[0]), float(run[1]), bottom))
	LapSpy_room_ceiling.lap("room_ceiling:384")
	return made

static func floor_of(catalogue: MapCatalogue, id: String) -> float:
	LapSpy_room_ceiling.lap("room_ceiling:387")
	return catalogue.layout.ground.stand_height(id) if catalogue.layout.ground != null else 0.0

static func aligned(rect: Rect2, other: Rect2, side: int) -> bool:
	LapSpy_room_ceiling.lap("room_ceiling:390")
	var along: Vector2 = RectIndex.overlap_along(rect, other, side)
	LapSpy_room_ceiling.lap("room_ceiling:391")
	return along.y - along.x >= (rect.size.y if side % 2 == 0 else rect.size.x) - 0.01

static func lifted(mesh: ArrayMesh, relief: PackedFloat32Array, turn: int, scale: float = 1.0) -> ArrayMesh:
	LapSpy_room_ceiling.lap("room_ceiling:394")
	if mesh == null or not relief_lifts(relief):
		LapSpy_room_ceiling.lap("room_ceiling:395")
		return mesh
	LapSpy_room_ceiling.lap("room_ceiling:396")
	var result := ArrayMesh.new()
	LapSpy_room_ceiling.lap("room_ceiling:397")
	for surface: int in range(mesh.get_surface_count()):
		LapSpy_room_ceiling.lap("room_ceiling:398")
		var arrays: Array = lifted_arrays(GpuReadback.arrays(mesh, surface), relief, turn, scale)
		LapSpy_room_ceiling.lap("room_ceiling:399")
		GpuReadback.add_held(result, Mesh.PRIMITIVE_TRIANGLES, arrays)
	LapSpy_room_ceiling.lap("room_ceiling:400")
	return result

static func relief_lifts(relief: PackedFloat32Array) -> bool:
	LapSpy_room_ceiling.lap("room_ceiling:403")
	if relief.size() < ReliefMaths.LIFT_AT + 9:
		LapSpy_room_ceiling.lap("room_ceiling:404")
		return false
	LapSpy_room_ceiling.lap("room_ceiling:405")
	for k: int in range(9):
		LapSpy_room_ceiling.lap("room_ceiling:406")
		if absf(relief[ReliefMaths.LIFT_AT + k]) > 0.005:
			LapSpy_room_ceiling.lap("room_ceiling:407")
			return true
	LapSpy_room_ceiling.lap("room_ceiling:408")
	return false

static func lifted_arrays(flat: Array, relief: PackedFloat32Array, turn: int, scale: float) -> Array:
	LapSpy_room_ceiling.lap("room_ceiling:411")
	var basis := Basis(Vector3.UP, float(turn) * PI / 2.0)
	LapSpy_room_ceiling.lap("room_ceiling:412")
	var arrays: Array = finer(flat, LIFT_SPAN)
	LapSpy_room_ceiling.lap("room_ceiling:413")
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	LapSpy_room_ceiling.lap("room_ceiling:414")
	for i: int in range(points.size()):
		LapSpy_room_ceiling.lap("room_ceiling:415")
		var at: Vector3 = basis * points[i]
		LapSpy_room_ceiling.lap("room_ceiling:416")
		points[i].y += GroundHeight.room_lift_at(relief, Vector2(at.x, at.z)) / scale
	LapSpy_room_ceiling.lap("room_ceiling:417")
	arrays[Mesh.ARRAY_VERTEX] = points
	LapSpy_room_ceiling.lap("room_ceiling:418")
	return arrays

const LIFT_SPAN: float = 4.0

static func finer(arrays: Array, span: float) -> Array:
	LapSpy_room_ceiling.lap("room_ceiling:423")
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	LapSpy_room_ceiling.lap("room_ceiling:424")
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] is PackedVector3Array else PackedVector3Array()
	LapSpy_room_ceiling.lap("room_ceiling:425")
	var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR] if arrays[Mesh.ARRAY_COLOR] is PackedColorArray else PackedColorArray()
	LapSpy_room_ceiling.lap("room_ceiling:426")
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV] if arrays[Mesh.ARRAY_TEX_UV] is PackedVector2Array else PackedVector2Array()
	LapSpy_room_ceiling.lap("room_ceiling:427")
	var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] is PackedInt32Array else PackedInt32Array(range(points.size()))
	LapSpy_room_ceiling.lap("room_ceiling:428")
	var tangents: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT] if arrays[Mesh.ARRAY_TANGENT] is PackedFloat32Array else PackedFloat32Array()
	LapSpy_room_ceiling.lap("room_ceiling:429")
	for kind: int in [Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS, Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1]:
		LapSpy_room_ceiling.lap("room_ceiling:430")
		if arrays[kind] != null:
			LapSpy_room_ceiling.lap("room_ceiling:431")
			return arrays
	LapSpy_room_ceiling.lap("room_ceiling:432")
	var limit: float = span * span
	LapSpy_room_ceiling.lap("room_ceiling:433")
	for pass_number: int in range(6):
		LapSpy_room_ceiling.lap("room_ceiling:434")
		var next := PackedInt32Array()
		LapSpy_room_ceiling.lap("room_ceiling:435")
		var cut: bool = false
		LapSpy_room_ceiling.lap("room_ceiling:436")
		for t: int in range(0, order.size() - 2, 3):
			LapSpy_room_ceiling.lap("room_ceiling:437")
			var corner: Array[int] = [order[t], order[t + 1], order[t + 2]]
			LapSpy_room_ceiling.lap("room_ceiling:438")
			var middle: Array[int] = [-1, -1, -1]
			LapSpy_room_ceiling.lap("room_ceiling:439")
			var cuts: int = 0
			LapSpy_room_ceiling.lap("room_ceiling:440")
			for e: int in range(3):
				LapSpy_room_ceiling.lap("room_ceiling:441")
				var a: Vector3 = points[corner[e]]
				LapSpy_room_ceiling.lap("room_ceiling:442")
				var b: Vector3 = points[corner[(e + 1) % 3]]
				LapSpy_room_ceiling.lap("room_ceiling:443")
				if (a.x - b.x) * (a.x - b.x) + (a.z - b.z) * (a.z - b.z) <= limit:
					LapSpy_room_ceiling.lap("room_ceiling:444")
					continue
				LapSpy_room_ceiling.lap("room_ceiling:445")
				middle[e] = points.size()
				LapSpy_room_ceiling.lap("room_ceiling:446")
				points.append((a + b) * 0.5)
				LapSpy_room_ceiling.lap("room_ceiling:447")
				if not normals.is_empty():
					LapSpy_room_ceiling.lap("room_ceiling:448")
					normals.append(((normals[corner[e]] + normals[corner[(e + 1) % 3]]) * 0.5).normalized())
				LapSpy_room_ceiling.lap("room_ceiling:449")
				if not colours.is_empty():
					LapSpy_room_ceiling.lap("room_ceiling:450")
					colours.append(colours[corner[e]].lerp(colours[corner[(e + 1) % 3]], 0.5))
				LapSpy_room_ceiling.lap("room_ceiling:451")
				if not uvs.is_empty():
					LapSpy_room_ceiling.lap("room_ceiling:452")
					uvs.append((uvs[corner[e]] + uvs[corner[(e + 1) % 3]]) * 0.5)
				LapSpy_room_ceiling.lap("room_ceiling:453")
				if not tangents.is_empty():
					LapSpy_room_ceiling.lap("room_ceiling:454")
					for k: int in range(4):
						LapSpy_room_ceiling.lap("room_ceiling:455")
						tangents.append((tangents[corner[e] * 4 + k] + tangents[corner[(e + 1) % 3] * 4 + k]) * 0.5)
				LapSpy_room_ceiling.lap("room_ceiling:456")
				cuts += 1
			LapSpy_room_ceiling.lap("room_ceiling:457")
			if cuts == 0:
				LapSpy_room_ceiling.lap("room_ceiling:458")
				next.append_array(PackedInt32Array(corner))
				LapSpy_room_ceiling.lap("room_ceiling:459")
				continue
			LapSpy_room_ceiling.lap("room_ceiling:460")
			cut = true
			LapSpy_room_ceiling.lap("room_ceiling:461")
			if cuts == 3:
				LapSpy_room_ceiling.lap("room_ceiling:462")
				next.append_array(PackedInt32Array([corner[0], middle[0], middle[2], middle[0], corner[1], middle[1],
					middle[2], middle[1], corner[2], middle[0], middle[1], middle[2]]))
			elif cuts == 1:
				LapSpy_room_ceiling.lap("room_ceiling:465")
				var e: int = middle.find(middle.max())
				LapSpy_room_ceiling.lap("room_ceiling:466")
				next.append_array(PackedInt32Array([corner[e], middle[e], corner[(e + 2) % 3], middle[e], corner[(e + 1) % 3], corner[(e + 2) % 3]]))
			else:
				LapSpy_room_ceiling.lap("room_ceiling:468")
				var whole: int = middle.find(-1)
				LapSpy_room_ceiling.lap("room_ceiling:469")
				var a: int = corner[whole]
				LapSpy_room_ceiling.lap("room_ceiling:470")
				var b: int = corner[(whole + 1) % 3]
				LapSpy_room_ceiling.lap("room_ceiling:471")
				var c: int = corner[(whole + 2) % 3]
				LapSpy_room_ceiling.lap("room_ceiling:472")
				var bc: int = middle[(whole + 1) % 3]
				LapSpy_room_ceiling.lap("room_ceiling:473")
				var ca: int = middle[(whole + 2) % 3]
				LapSpy_room_ceiling.lap("room_ceiling:474")
				next.append_array(PackedInt32Array([c, ca, bc, a, b, bc, a, bc, ca]))
		LapSpy_room_ceiling.lap("room_ceiling:475")
		order = next
		LapSpy_room_ceiling.lap("room_ceiling:476")
		if not cut:
			LapSpy_room_ceiling.lap("room_ceiling:477")
			break
	LapSpy_room_ceiling.lap("room_ceiling:478")
	var made: Array = arrays.duplicate()
	LapSpy_room_ceiling.lap("room_ceiling:479")
	made[Mesh.ARRAY_VERTEX] = points
	LapSpy_room_ceiling.lap("room_ceiling:480")
	if not normals.is_empty():
		LapSpy_room_ceiling.lap("room_ceiling:481")
		made[Mesh.ARRAY_NORMAL] = normals
	LapSpy_room_ceiling.lap("room_ceiling:482")
	if not colours.is_empty():
		LapSpy_room_ceiling.lap("room_ceiling:483")
		made[Mesh.ARRAY_COLOR] = colours
	LapSpy_room_ceiling.lap("room_ceiling:484")
	if not uvs.is_empty():
		LapSpy_room_ceiling.lap("room_ceiling:485")
		made[Mesh.ARRAY_TEX_UV] = uvs
	LapSpy_room_ceiling.lap("room_ceiling:486")
	if not tangents.is_empty():
		LapSpy_room_ceiling.lap("room_ceiling:487")
		made[Mesh.ARRAY_TANGENT] = tangents
	LapSpy_room_ceiling.lap("room_ceiling:488")
	made[Mesh.ARRAY_INDEX] = order
	LapSpy_room_ceiling.lap("room_ceiling:489")
	return made

static func outline_of(catalogue: MapCatalogue, overlay: MapOverlay, id: String, styles: Array = []) -> Dictionary:
	LapSpy_room_ceiling.lap("room_ceiling:492")
	freshen(catalogue, overlay)
	LapSpy_room_ceiling.lap("room_ceiling:493")
	if styles.is_empty() and _outlines.has(id):
		LapSpy_room_ceiling.lap("room_ceiling:494")
		return _outlines[id]
	LapSpy_room_ceiling.lap("room_ceiling:495")
	var words: String = RoomWords.joined(catalogue, id)
	LapSpy_room_ceiling.lap("room_ceiling:496")
	var kind: String = ceiling_kind(catalogue, overlay, id)
	LapSpy_room_ceiling.lap("room_ceiling:497")
	var look: String = ceiling_look(catalogue, overlay, id)
	LapSpy_room_ceiling.lap("room_ceiling:498")
	var terrain: String = catalogue.field(id, "terrain", "")
	LapSpy_room_ceiling.lap("room_ceiling:499")
	var above: bool = not RectIndex.above(catalogue.layout, id).is_empty()
	LapSpy_room_ceiling.lap("room_ceiling:500")
	var hall: Dictionary = hall_of(catalogue, overlay, id) if overlay != null else {}
	LapSpy_room_ceiling.lap("room_ceiling:501")
	var large: bool = terrain == "CAVERN" or matches(WordLists.rx("room_ceiling.LARGE_WORDS"), words)
	LapSpy_room_ceiling.lap("room_ceiling:502")
	if not hall.is_empty():
		LapSpy_room_ceiling.lap("room_ceiling:503")
		above = int(hall["over"]) == 1
		LapSpy_room_ceiling.lap("room_ceiling:504")
		if look.is_empty():
			LapSpy_room_ceiling.lap("room_ceiling:505")
			kind = hall_kind(hall, kind)
		LapSpy_room_ceiling.lap("room_ceiling:506")
		large = large or bool(hall.get("large", false))
	LapSpy_room_ceiling.lap("room_ceiling:507")
	var stairwell: bool = not ROCKY.has(kind) and is_stairwell(catalogue, overlay, id)
	LapSpy_room_ceiling.lap("room_ceiling:508")
	if stairwell and hall.is_empty() and catalogue.layout != null:
		LapSpy_room_ceiling.lap("room_ceiling:509")
		var layout: MapLayout = catalogue.layout
		LapSpy_room_ceiling.lap("room_ceiling:510")
		above = not layout.taken_by(layout.rect_of(id), layout.frame_of(id), layout.storey_of(id) + 1, [id]).is_empty()
	LapSpy_room_ceiling.lap("room_ceiling:511")
	var sides: Array[String] = []
	LapSpy_room_ceiling.lap("room_ceiling:512")
	var across: Array[String] = []
	LapSpy_room_ceiling.lap("room_ceiling:513")
	var timber: Array[bool] = []
	LapSpy_room_ceiling.lap("room_ceiling:514")
	var vast: bool = overlay != null and overlay.resolve(catalogue, id).get("envelope") is Dictionary
	LapSpy_room_ceiling.lap("room_ceiling:515")
	for side: int in range(4):
		LapSpy_room_ceiling.lap("room_ceiling:516")
		var style: String = str(styles[side]) if side < styles.size() \
			else str(KnownExits.closure_on(catalogue, id, side)["kind"])
		LapSpy_room_ceiling.lap("room_ceiling:518")
		var beyond: String = "" if style != "none" else beside_one(catalogue, id, side)
		LapSpy_room_ceiling.lap("room_ceiling:519")
		var theirs: String = "" if beyond.is_empty() else ceiling_kind(catalogue, overlay, beyond)
		LapSpy_room_ceiling.lap("room_ceiling:520")
		sides.append(WALL if style != "none" else OPEN if vast or not theirs.is_empty() else MOUTH)
		LapSpy_room_ceiling.lap("room_ceiling:521")
		across.append(beyond if not theirs.is_empty() else "")
		LapSpy_room_ceiling.lap("room_ceiling:522")
		timber.append(theirs == TIMBER)
	LapSpy_room_ceiling.lap("room_ceiling:523")
	var outline: Dictionary = shape(kind, large, above, sides)
	LapSpy_room_ceiling.lap("room_ceiling:524")
	var flat: Variant = look_row(look).get("rise")
	LapSpy_room_ceiling.lap("room_ceiling:525")
	if flat is float:
		LapSpy_room_ceiling.lap("room_ceiling:526")
		outline["rise"] = snappedf(minf(float(outline["rise"]), float(flat)), 0.05)
	LapSpy_room_ceiling.lap("room_ceiling:527")
	var said: Variant = overlay.resolve(catalogue, id).get("ceiling_rise") if overlay != null else null
	LapSpy_room_ceiling.lap("room_ceiling:528")
	outline["lift"] = 0.0
	LapSpy_room_ceiling.lap("room_ceiling:529")
	outline["look"] = look
	LapSpy_room_ceiling.lap("room_ceiling:530")
	var unseen: bool = overlay != null and overlay.resolve(catalogue, id).get("ceiling_unseen") == true
	LapSpy_room_ceiling.lap("room_ceiling:531")
	if not (said is float or said is int) and not unseen and not hall.is_empty():
		LapSpy_room_ceiling.lap("room_ceiling:532")
		unseen = bool(hall.get("unseen", false))
	LapSpy_room_ceiling.lap("room_ceiling:533")
	if not (said is float or said is int) and not hall.is_empty() and float(hall.get("rise", 0.0)) > 0.0:
		LapSpy_room_ceiling.lap("room_ceiling:534")
		said = float(hall["rise"])
	LapSpy_room_ceiling.lap("room_ceiling:535")
	outline["unseen"] = unseen
	LapSpy_room_ceiling.lap("room_ceiling:536")
	if unseen and not (said is float or said is int):
		LapSpy_room_ceiling.lap("room_ceiling:537")
		said = LIFT_MOST_UNDER
	LapSpy_room_ceiling.lap("room_ceiling:538")
	if said is float or said is int:
		LapSpy_room_ceiling.lap("room_ceiling:539")
		var minimum := float(hall.get("clearance", 0.0)) if unseen else float(hall.get("rise", 0.0))
		LapSpy_room_ceiling.lap("room_ceiling:540")
		var total := maxf(float(said), minimum)
		LapSpy_room_ceiling.lap("room_ceiling:541")
		if outline["cap"] == INF and catalogue.layout != null:
			LapSpy_room_ceiling.lap("room_ceiling:542")
			if not hall.is_empty():
				LapSpy_room_ceiling.lap("room_ceiling:543")
				if int(hall["over"]) > 1:
					LapSpy_room_ceiling.lap("room_ceiling:544")
					outline["cap"] = cap_under(int(hall["over"]))
			else:
				LapSpy_room_ceiling.lap("room_ceiling:546")
				for up: int in range(2, int(ceilf((float(outline["edge"]) + total) / Grid.LEVEL_HEIGHT)) + 1):
					LapSpy_room_ceiling.lap("room_ceiling:547")
					if room_over(catalogue.layout, id, up):
						LapSpy_room_ceiling.lap("room_ceiling:548")
						outline["cap"] = cap_under(up)
						LapSpy_room_ceiling.lap("room_ceiling:549")
						break
		LapSpy_room_ceiling.lap("room_ceiling:550")
		if outline["cap"] != INF:
			LapSpy_room_ceiling.lap("room_ceiling:551")
			total = clampf(total, 0.0, float(outline["cap"]) - float(outline["edge"]))
		LapSpy_room_ceiling.lap("room_ceiling:552")
		var rocky: bool = ROCKY.has(kind)
		LapSpy_room_ceiling.lap("room_ceiling:553")
		var share: float = ROCK_SHARE if rocky else VAULT_SHARE
		LapSpy_room_ceiling.lap("room_ceiling:554")
		var form: float = 0.0 if kind == TIMBER else minf(total, clampf(total * share, float(RISE.get(ROCK if rocky else kind, 0.0)), ROCK_MOST if rocky else VAULT_MOST))
		LapSpy_room_ceiling.lap("room_ceiling:555")
		var most: float = LIFT_MOST_UNDER if rocky or kind == HEWN or stairwell else LIFT_MOST_ROOFED
		LapSpy_room_ceiling.lap("room_ceiling:556")
		var high_rock := kind == ROCK and not hall.is_empty() and total - form > most \
			and str(catalogue.layout.space_of(id)) in TypedRead.arr(WallKits.row("dwarven"), "fitted_halls")
		LapSpy_room_ceiling.lap("room_ceiling:558")
		var apart := (unseen or high_rock) and catalogue.layout != null and catalogue.layout.frame_of(id) != MapLayout.WORLD
		LapSpy_room_ceiling.lap("room_ceiling:559")
		if unseen or stairwell:
			LapSpy_room_ceiling.lap("room_ceiling:560")
			form = 0.0
			LapSpy_room_ceiling.lap("room_ceiling:561")
			if not apart:
				LapSpy_room_ceiling.lap("room_ceiling:562")
				total = minf(total, most)
		LapSpy_room_ceiling.lap("room_ceiling:563")
		if not apart and total - form > most:
			LapSpy_room_ceiling.lap("room_ceiling:564")
			form = 0.0 if kind == TIMBER else total - most
			LapSpy_room_ceiling.lap("room_ceiling:565")
			total = most + form
		LapSpy_room_ceiling.lap("room_ceiling:566")
		outline["lift"] = snappedf(total - form, 0.05)
		LapSpy_room_ceiling.lap("room_ceiling:567")
		outline["edge"] = snappedf(float(outline["edge"]) + float(outline["lift"]), 0.01)
		LapSpy_room_ceiling.lap("room_ceiling:568")
		outline["rise"] = snappedf(form, 0.05)
	LapSpy_room_ceiling.lap("room_ceiling:569")
	if overlay != null and kind in [HEWN, VAULT]:
		LapSpy_room_ceiling.lap("room_ceiling:570")
		outline["edge"] = snappedf(float(outline["edge"]) + GradedHall.high_end(catalogue, id, outline), 0.01)
	LapSpy_room_ceiling.lap("room_ceiling:571")
	outline["hall"] = Rect2()
	LapSpy_room_ceiling.lap("room_ceiling:572")
	outline["hall_id"] = ""
	LapSpy_room_ceiling.lap("room_ceiling:573")
	if not hall.is_empty() and not kind.is_empty() and kind != TIMBER:
		LapSpy_room_ceiling.lap("room_ceiling:574")
		var own: Rect2 = catalogue.layout.rect_of(id)
		LapSpy_room_ceiling.lap("room_ceiling:575")
		var box: Rect2 = hall["box"]
		LapSpy_room_ceiling.lap("room_ceiling:576")
		var middle: Vector2 = own.get_center()
		LapSpy_room_ceiling.lap("room_ceiling:577")
		var from := Vector2((box.position.x - middle.x) / own.size.x, -(box.end.y - middle.y) / own.size.y) * Grid.SIZE
		LapSpy_room_ceiling.lap("room_ceiling:578")
		var to := Vector2((box.end.x - middle.x) / own.size.x, -(box.position.y - middle.y) / own.size.y) * Grid.SIZE
		LapSpy_room_ceiling.lap("room_ceiling:579")
		outline["hall"] = Rect2(from, to - from)
		LapSpy_room_ceiling.lap("room_ceiling:580")
		outline["hall_id"] = str(hall["id"])
		LapSpy_room_ceiling.lap("room_ceiling:581")
		outline["axis"] = int(hall["axis"])
	LapSpy_room_ceiling.lap("room_ceiling:582")
	outline["domed"] = not unseen and not (outline["hall"] as Rect2).has_area() and kind in [HEWN, VAULT] and is_domed(catalogue, overlay, id)
	LapSpy_room_ceiling.lap("room_ceiling:583")
	var tops: Array[float] = []
	LapSpy_room_ceiling.lap("room_ceiling:584")
	for side: int in range(4):
		LapSpy_room_ceiling.lap("room_ceiling:585")
		var top: float = float(outline["edge"])
		LapSpy_room_ceiling.lap("room_ceiling:586")
		if (outline["hall"] as Rect2).has_area() and kind != ROCK and side % 2 != int(outline["axis"]):
			LapSpy_room_ceiling.lap("room_ceiling:587")
			var at: Vector3 = NORMALS[side] * Grid.SIZE * 0.5
			LapSpy_room_ceiling.lap("room_ceiling:588")
			top = profile(float(outline["edge"]), float(outline["rise"]), outline["hall"], int(outline["axis"]), at.x, at.z)
		LapSpy_room_ceiling.lap("room_ceiling:589")
		tops.append(snappedf(top, 0.01))
	LapSpy_room_ceiling.lap("room_ceiling:590")
	outline["tops"] = tops
	LapSpy_room_ceiling.lap("room_ceiling:591")
	outline["across"] = across
	LapSpy_room_ceiling.lap("room_ceiling:592")
	var beams: int = -1
	LapSpy_room_ceiling.lap("room_ceiling:593")
	if kind == TIMBER:
		LapSpy_room_ceiling.lap("room_ceiling:594")
		var along_x: int = int(timber[0]) + int(timber[2])
		LapSpy_room_ceiling.lap("room_ceiling:595")
		var along_z: int = int(timber[1]) + int(timber[3])
		LapSpy_room_ceiling.lap("room_ceiling:596")
		if along_x + along_z > 0:
			LapSpy_room_ceiling.lap("room_ceiling:597")
			beams = 1 if along_z > along_x else 0
	LapSpy_room_ceiling.lap("room_ceiling:598")
	outline["beams"] = beams
	LapSpy_room_ceiling.lap("room_ceiling:599")
	if styles.is_empty():
		LapSpy_room_ceiling.lap("room_ceiling:600")
		_outlines[id] = outline
	LapSpy_room_ceiling.lap("room_ceiling:601")
	return outline

static func is_stairwell(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> bool:
	LapSpy_room_ceiling.lap("room_ceiling:604")
	var stated: Dictionary = overlay.resolve(catalogue, id) if overlay != null else {}
	LapSpy_room_ceiling.lap("room_ceiling:605")
	var ways: Dictionary = TypedRead.dict(stated, "ways")
	LapSpy_room_ceiling.lap("room_ceiling:606")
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
	LapSpy_room_ceiling.lap("room_ceiling:628")
	var normal: Vector3 = (b - a).cross(d - a).normalized()
	LapSpy_room_ceiling.lap("room_ceiling:629")
	for corner: Array in [[a, low], [b, low], [c, high], [a, low], [c, high], [d, high]]:
		LapSpy_room_ceiling.lap("room_ceiling:630")
		surface.set_normal(normal)
		LapSpy_room_ceiling.lap("room_ceiling:631")
		surface.set_color(corner[1])
		LapSpy_room_ceiling.lap("room_ceiling:632")
		surface.set_uv(uv)
		LapSpy_room_ceiling.lap("room_ceiling:633")
		surface.add_vertex(corner[0])

static func dark_veil(plan: Dictionary) -> ArrayMesh:
	LapSpy_room_ceiling.lap("room_ceiling:636")
	if not bool(plan.get("unseen", false)):
		LapSpy_room_ceiling.lap("room_ceiling:637")
		return null
	LapSpy_room_ceiling.lap("room_ceiling:638")
	var half: float = Grid.SIZE / 2.0
	LapSpy_room_ceiling.lap("room_ceiling:639")
	var top: float = float(plan["edge"]) - VEIL_SHORT
	LapSpy_room_ceiling.lap("room_ceiling:640")
	var foot: float = standard_edge() - VEIL_UNDER
	LapSpy_room_ceiling.lap("room_ceiling:641")
	if top - foot < 0.5:
		LapSpy_room_ceiling.lap("room_ceiling:642")
		return null
	LapSpy_room_ceiling.lap("room_ceiling:643")
	var surface := SurfaceTool.new()
	LapSpy_room_ceiling.lap("room_ceiling:644")
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_room_ceiling.lap("room_ceiling:645")
	for layer: int in range(VEIL_LAYERS):
		LapSpy_room_ceiling.lap("room_ceiling:646")
		var share: float = float(layer) / (VEIL_LAYERS - 1)
		LapSpy_room_ceiling.lap("room_ceiling:647")
		var level: float = lerpf(foot, top, share)
		LapSpy_room_ceiling.lap("room_ceiling:648")
		var takes := Color(1.0, 1.0, 1.0, lerpf(VEIL_TAKES.x, VEIL_TAKES.y, share))
		LapSpy_room_ceiling.lap("room_ceiling:649")
		toned_quad(surface, Vector3(-half, level, -half), Vector3(half, level, -half), Vector3(half, level, half),
			Vector3(-half, level, half), takes, takes, Vector2.ZERO)
	LapSpy_room_ceiling.lap("room_ceiling:651")
	var back := Basis(Vector3.UP, -float(plan["turn"]) * PI / 2.0)
	LapSpy_room_ceiling.lap("room_ceiling:652")
	var aprons: Array = plan.get("dark_aprons", [])
	LapSpy_room_ceiling.lap("room_ceiling:653")
	var rng := RandomNumberGenerator.new()
	LapSpy_room_ceiling.lap("room_ceiling:654")
	rng.seed = int(plan["variant"]) * 4099 + 59
	LapSpy_room_ceiling.lap("room_ceiling:655")
	for side: int in range(mini(4, aprons.size())):
		LapSpy_room_ceiling.lap("room_ceiling:656")
		var level: float = float(aprons[side])
		LapSpy_room_ceiling.lap("room_ceiling:657")
		if level < 0.0:
			LapSpy_room_ceiling.lap("room_ceiling:658")
			continue
		LapSpy_room_ceiling.lap("room_ceiling:659")
		var normal: Vector3 = (back * NORMALS[side]).round()
		LapSpy_room_ceiling.lap("room_ceiling:660")
		var tangent := Vector3(-normal.z, 0.0, normal.x)
		LapSpy_room_ceiling.lap("room_ceiling:661")
		var steps: int = 8
		LapSpy_room_ceiling.lap("room_ceiling:662")
		var inner: Array[Vector3] = []
		LapSpy_room_ceiling.lap("room_ceiling:663")
		for k: int in range(steps + 1):
			LapSpy_room_ceiling.lap("room_ceiling:664")
			inner.append(normal * (half + APRON_REACH * rng.randf_range(0.55, 1.0)) + tangent * (-half + Grid.SIZE * k / steps) + Vector3.UP * level)
		LapSpy_room_ceiling.lap("room_ceiling:665")
		for k: int in range(steps):
			LapSpy_room_ceiling.lap("room_ceiling:666")
			var a: Vector3 = normal * half + tangent * (-half + Grid.SIZE * k / steps) + Vector3.UP * level
			LapSpy_room_ceiling.lap("room_ceiling:667")
			var b: Vector3 = normal * half + tangent * (-half + Grid.SIZE * (k + 1) / steps) + Vector3.UP * level
			LapSpy_room_ceiling.lap("room_ceiling:668")
			toned_quad(surface, a, b, inner[k + 1], inner[k], Color(1.0, 1.0, 1.0, APRON_TAKES), Color(1.0, 1.0, 1.0, 0.0), Vector2.ZERO)
	LapSpy_room_ceiling.lap("room_ceiling:669")
	return GpuReadback.made(surface)

static func room_over(layout: MapLayout, id: String, up: int) -> bool:
	LapSpy_room_ceiling.lap("room_ceiling:672")
	if layout.frames.frame_of.is_empty() and layout.places.local.is_empty():
		LapSpy_room_ceiling.lap("room_ceiling:673")
		return layout.room_table.has_cell(layout.room_table.coordinate(id) + Vector3i(0, 0, up))
	LapSpy_room_ceiling.lap("room_ceiling:674")
	if layout.rects.realised.has(id):
		LapSpy_room_ceiling.lap("room_ceiling:675")
		return not RectIndex.stacked_on(layout, id, up).is_empty()
	LapSpy_room_ceiling.lap("room_ceiling:676")
	return not layout.rooms_at(layout.frame_of(id), layout.cell_of(id) + Vector3i(0, 0, up)).is_empty()

static func kit_roofed(catalogue: MapCatalogue, id: String) -> bool:
	LapSpy_room_ceiling.lap("room_ceiling:679")
	return not TileStore.of(catalogue).owns(id)

static func monument_clearance(patch: Dictionary) -> float:
	LapSpy_room_ceiling.lap("room_ceiling:682")
	var tallest := 0.0
	LapSpy_room_ceiling.lap("room_ceiling:683")
	for item: Dictionary in patch.get("hand", []):
		LapSpy_room_ceiling.lap("room_ceiling:684")
		var prop := str(item.get("prop", ""))
		LapSpy_room_ceiling.lap("room_ceiling:685")
		if PropNames.kind_of(prop) != "statue":
			LapSpy_room_ceiling.lap("room_ceiling:686")
			continue
		LapSpy_room_ceiling.lap("room_ceiling:687")
		var variants: Dictionary = PropNames.kind_value("statue", "appearances", {})
		LapSpy_room_ceiling.lap("room_ceiling:688")
		var spec: Dictionary = variants.get(PropNames.appearance_of(prop), {})
		LapSpy_room_ceiling.lap("room_ceiling:689")
		var height := float(spec.get("height", 0.0)) * float(item.get("scale", 1.0))
		LapSpy_room_ceiling.lap("room_ceiling:690")
		tallest = maxf(tallest, height)
	LapSpy_room_ceiling.lap("room_ceiling:691")
	return tallest + Grid.LEVEL_HEIGHT if tallest > 0.0 else 0.0

static func hall_of(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> Dictionary:
	LapSpy_room_ceiling.lap("room_ceiling:694")
	if catalogue == null or overlay == null or catalogue.layout == null:
		LapSpy_room_ceiling.lap("room_ceiling:695")
		return {}
	LapSpy_room_ceiling.lap("room_ceiling:696")
	var source: String = "%d:%d" % [catalogue.get_instance_id(), (overlay.rooms() as Dictionary).size()]
	LapSpy_room_ceiling.lap("room_ceiling:697")
	var kept: Dictionary = overlay.get_meta(&"ceiling_halls", {})
	LapSpy_room_ceiling.lap("room_ceiling:698")
	if str(kept.get("source", "")) != source:
		LapSpy_room_ceiling.lap("room_ceiling:699")
		var barred: Dictionary[String, bool] = {}
		LapSpy_room_ceiling.lap("room_ceiling:700")
		var reaching: Array[String] = [""]
		LapSpy_room_ceiling.lap("room_ceiling:701")
		while not reaching.is_empty():
			LapSpy_room_ceiling.lap("room_ceiling:702")
			kept = gathered_halls(catalogue, overlay, barred)
			LapSpy_room_ceiling.lap("room_ceiling:703")
			kept["source"] = source
			LapSpy_room_ceiling.lap("room_ceiling:704")
			overlay.set_meta(&"ceiling_halls", kept)
			LapSpy_room_ceiling.lap("room_ceiling:705")
			_outlines.clear()
			LapSpy_room_ceiling.lap("room_ceiling:706")
			reaching.clear()
			LapSpy_room_ceiling.lap("room_ceiling:707")
			var joined: Dictionary = kept["joined"]
			LapSpy_room_ceiling.lap("room_ceiling:708")
			for other: String in joined:
				LapSpy_room_ceiling.lap("room_ceiling:709")
				if reaches_floor_over(catalogue, overlay, other):
					LapSpy_room_ceiling.lap("room_ceiling:710")
					reaching.append(other)
					LapSpy_room_ceiling.lap("room_ceiling:711")
					barred["%s %s" % [joined[other], other]] = true
	LapSpy_room_ceiling.lap("room_ceiling:712")
	var hall: Dictionary = (kept["halls"] as Dictionary).get((kept["of_room"] as Dictionary).get(id, ""), {})
	LapSpy_room_ceiling.lap("room_ceiling:713")
	return hall if int(hall.get("rooms", 0)) > 1 else {}

static func gathered_halls(catalogue: MapCatalogue, overlay: MapOverlay, barred: Dictionary[String, bool]) -> Dictionary:
	LapSpy_room_ceiling.lap("room_ceiling:716")
	var halls: Dictionary = {}
	LapSpy_room_ceiling.lap("room_ceiling:717")
	var of_room: Dictionary = {}
	LapSpy_room_ceiling.lap("room_ceiling:718")
	var rooms: Dictionary = overlay.rooms()
	LapSpy_room_ceiling.lap("room_ceiling:719")
	for key: Variant in rooms:
		LapSpy_room_ceiling.lap("room_ceiling:720")
		var entry: Variant = rooms[key]
		LapSpy_room_ceiling.lap("room_ceiling:721")
		if not entry is Dictionary or not (entry as Dictionary).get("ceiling_hall") is String or not catalogue.room_table.has(str(key)):
			LapSpy_room_ceiling.lap("room_ceiling:722")
			continue
		LapSpy_room_ceiling.lap("room_ceiling:723")
		var name: String = "%s|%s|%d" % [(entry as Dictionary)["ceiling_hall"], SpaceSchema.seed_of(catalogue.layout, str(catalogue.layout.frame_of(str(key)))), catalogue.layout.storey_of(str(key))]
		LapSpy_room_ceiling.lap("room_ceiling:724")
		var rise: Variant = (entry as Dictionary).get("ceiling_rise")
		LapSpy_room_ceiling.lap("room_ceiling:725")
		if (entry as Dictionary).get("ceiling_unseen") == true and not (rise is float or rise is int):
			LapSpy_room_ceiling.lap("room_ceiling:726")
			name += "|unseen"
		LapSpy_room_ceiling.lap("room_ceiling:727")
		var rect: Rect2 = catalogue.layout.rect_of(str(key))
		LapSpy_room_ceiling.lap("room_ceiling:728")
		var one: Dictionary = halls.get(name, {})
		LapSpy_room_ceiling.lap("room_ceiling:729")
		if one.is_empty():
			LapSpy_room_ceiling.lap("room_ceiling:730")
			one = {"id": name, "box": rect, "rooms": 0, "rise": 0.0, "under": []}
			LapSpy_room_ceiling.lap("room_ceiling:731")
			halls[name] = one
		LapSpy_room_ceiling.lap("room_ceiling:732")
		if rise is float or rise is int:
			LapSpy_room_ceiling.lap("room_ceiling:733")
			one["rise"] = maxf(float(one["rise"]), float(rise))
			LapSpy_room_ceiling.lap("room_ceiling:734")
			if (entry as Dictionary).get("ceiling_unseen") == true:
				LapSpy_room_ceiling.lap("room_ceiling:735")
				one["clearance"] = maxf(float(one.get("clearance", 0.0)), monument_clearance(overlay.resolve(catalogue, str(key))))
		LapSpy_room_ceiling.lap("room_ceiling:736")
		one["box"] = (one["box"] as Rect2).merge(rect)
		LapSpy_room_ceiling.lap("room_ceiling:737")
		one["rooms"] = int(one["rooms"]) + 1
		LapSpy_room_ceiling.lap("room_ceiling:738")
		(one["under"] as Array).append(nearest_over(catalogue.layout, str(key)))
		LapSpy_room_ceiling.lap("room_ceiling:739")
		of_room[str(key)] = name
	LapSpy_room_ceiling.lap("room_ceiling:740")
	var joined: Dictionary = join_open_rooms(catalogue, overlay, halls, of_room, barred)
	LapSpy_room_ceiling.lap("room_ceiling:741")
	for key: String in of_room:
		LapSpy_room_ceiling.lap("room_ceiling:742")
		var one: Dictionary = halls[of_room[key]]
		LapSpy_room_ceiling.lap("room_ceiling:743")
		var kinds: Dictionary = one.get_or_add("kinds", {})
		LapSpy_room_ceiling.lap("room_ceiling:744")
		var own: String = base_kind(catalogue, overlay, key)
		LapSpy_room_ceiling.lap("room_ceiling:745")
		(one.get_or_add("members", []) as Array).append(key)
		LapSpy_room_ceiling.lap("room_ceiling:746")
		kinds[own] = int(kinds.get(own, 0)) + 1
		LapSpy_room_ceiling.lap("room_ceiling:747")
		one["large"] = bool(one.get("large", false)) or catalogue.field(key, "terrain", "") == "CAVERN" \
			or matches(WordLists.rx("room_ceiling.LARGE_WORDS"), RoomWords.joined(catalogue, key))
	LapSpy_room_ceiling.lap("room_ceiling:749")
	for name: String in halls:
		LapSpy_room_ceiling.lap("room_ceiling:750")
		var box: Rect2 = halls[name]["box"]
		LapSpy_room_ceiling.lap("room_ceiling:751")
		halls[name]["unseen"] = name.ends_with("|unseen")
		LapSpy_room_ceiling.lap("room_ceiling:752")
		halls[name]["axis"] = 1 if box.size.y > box.size.x + 0.01 else 0
		LapSpy_room_ceiling.lap("room_ceiling:753")
		halls[name]["over"] = hall_over(halls[name]["under"])
	LapSpy_room_ceiling.lap("room_ceiling:754")
	return {"halls": halls, "of_room": of_room, "joined": joined}

static func hall_kind(hall: Dictionary, own: String) -> String:
	LapSpy_room_ceiling.lap("room_ceiling:757")
	var make: Array = []
	LapSpy_room_ceiling.lap("room_ceiling:758")
	for family: Array in [[HEWN, VAULT], ROCKY]:
		LapSpy_room_ceiling.lap("room_ceiling:759")
		if own in family:
			LapSpy_room_ceiling.lap("room_ceiling:760")
			make = family
	LapSpy_room_ceiling.lap("room_ceiling:761")
	if make.is_empty():
		LapSpy_room_ceiling.lap("room_ceiling:762")
		return own
	LapSpy_room_ceiling.lap("room_ceiling:763")
	var kinds: Dictionary = hall.get("kinds", {})
	LapSpy_room_ceiling.lap("room_ceiling:764")
	var best: String = own
	LapSpy_room_ceiling.lap("room_ceiling:765")
	for kind: String in make:
		LapSpy_room_ceiling.lap("room_ceiling:766")
		if int(kinds.get(kind, 0)) > int(kinds.get(best, 0)) or (int(kinds.get(kind, 0)) == int(kinds.get(best, 0)) and kind < best):
			LapSpy_room_ceiling.lap("room_ceiling:767")
			best = kind
	LapSpy_room_ceiling.lap("room_ceiling:768")
	return best

static func join_open_rooms(catalogue: MapCatalogue, overlay: MapOverlay, halls: Dictionary, of_room: Dictionary,
		barred: Dictionary[String, bool]) -> Dictionary:
	LapSpy_room_ceiling.lap("room_ceiling:772")
	var rooms: Dictionary = overlay.rooms()
	LapSpy_room_ceiling.lap("room_ceiling:773")
	var members: Array = of_room.keys().filter(func(key: Variant) -> bool: return int((halls[of_room[key]] as Dictionary)["rooms"]) > 1)
	LapSpy_room_ceiling.lap("room_ceiling:774")
	members.sort_custom(func(a: Variant, b: Variant) -> bool: return str(a).naturalnocasecmp_to(str(b)) < 0)
	LapSpy_room_ceiling.lap("room_ceiling:775")
	var joined: Dictionary = {}
	LapSpy_room_ceiling.lap("room_ceiling:776")
	for key: Variant in members:
		LapSpy_room_ceiling.lap("room_ceiling:777")
		var id: String = str(key)
		LapSpy_room_ceiling.lap("room_ceiling:778")
		var name: String = of_room[id]
		LapSpy_room_ceiling.lap("room_ceiling:779")
		var frame: String = str(catalogue.layout.frame_of(id))
		LapSpy_room_ceiling.lap("room_ceiling:780")
		var storey: int = catalogue.layout.storey_of(id)
		LapSpy_room_ceiling.lap("room_ceiling:781")
		var masonry: String = str(overlay.resolve(catalogue, id).get("masonry", ""))
		LapSpy_room_ceiling.lap("room_ceiling:782")
		var terrain: String = BakedRooms.word(catalogue, id, "floor_terrain")
		LapSpy_room_ceiling.lap("room_ceiling:783")
		var kind: String = base_kind(catalogue, overlay, id)
		LapSpy_room_ceiling.lap("room_ceiling:784")
		for side: int in range(4):
			LapSpy_room_ceiling.lap("room_ceiling:785")
			if str(KnownExits.closure_on(catalogue, id, side)["kind"]) != "none":
				LapSpy_room_ceiling.lap("room_ceiling:786")
				continue
			LapSpy_room_ceiling.lap("room_ceiling:787")
			var other: String = beside_one(catalogue, id, side)
			LapSpy_room_ceiling.lap("room_ceiling:788")
			if other.is_empty() or not catalogue.room_table.has(other) or joined.has(other) or (of_room.has(other) and int((halls[of_room[other]] as Dictionary)["rooms"]) > 1):
				LapSpy_room_ceiling.lap("room_ceiling:789")
				continue
			LapSpy_room_ceiling.lap("room_ceiling:790")
			var own: Variant = rooms.get(other, {})
			LapSpy_room_ceiling.lap("room_ceiling:791")
			if own is Dictionary and ((own as Dictionary).has("ceiling_rise") or (own as Dictionary).has("ceiling_unseen")):
				LapSpy_room_ceiling.lap("room_ceiling:792")
				continue
			LapSpy_room_ceiling.lap("room_ceiling:793")
			if kit_roofed(catalogue, other) != kit_roofed(catalogue, id):
				LapSpy_room_ceiling.lap("room_ceiling:794")
				continue
			LapSpy_room_ceiling.lap("room_ceiling:795")
			if str(catalogue.layout.frame_of(other)) != frame or catalogue.layout.storey_of(other) != storey:
				LapSpy_room_ceiling.lap("room_ceiling:796")
				continue
			LapSpy_room_ceiling.lap("room_ceiling:797")
			if str(overlay.resolve(catalogue, other).get("masonry", "")) != masonry or BakedRooms.word(catalogue, other, "floor_terrain") != terrain:
				LapSpy_room_ceiling.lap("room_ceiling:798")
				continue
			LapSpy_room_ceiling.lap("room_ceiling:799")
			if base_kind(catalogue, overlay, other) != kind or own_place(catalogue, other):
				LapSpy_room_ceiling.lap("room_ceiling:800")
				continue
			LapSpy_room_ceiling.lap("room_ceiling:801")
			if barred.has("%s %s" % [name, other]):
				LapSpy_room_ceiling.lap("room_ceiling:802")
				continue
			LapSpy_room_ceiling.lap("room_ceiling:803")
			joined[other] = name
			LapSpy_room_ceiling.lap("room_ceiling:804")
			var hall: Dictionary = halls[name]
			LapSpy_room_ceiling.lap("room_ceiling:805")
			hall["rooms"] = int(hall["rooms"]) + 1
			LapSpy_room_ceiling.lap("room_ceiling:806")
			(hall["under"] as Array).append(nearest_over(catalogue.layout, other))
	LapSpy_room_ceiling.lap("room_ceiling:807")
	for other: String in joined:
		LapSpy_room_ceiling.lap("room_ceiling:808")
		of_room[other] = joined[other]
	LapSpy_room_ceiling.lap("room_ceiling:809")
	return joined

static func nearest_over(layout: MapLayout, id: String) -> int:
	LapSpy_room_ceiling.lap("room_ceiling:812")
	for up: int in range(1, HALL_OVER_MOST + 1):
		LapSpy_room_ceiling.lap("room_ceiling:813")
		if room_over(layout, id, up):
			LapSpy_room_ceiling.lap("room_ceiling:814")
			return up
	LapSpy_room_ceiling.lap("room_ceiling:815")
	return 0

static func cap_under(up: int) -> float:
	LapSpy_room_ceiling.lap("room_ceiling:818")
	return Grid.LEVEL_HEIGHT * up - STOREY_GAP

static func lid_of(outline: Dictionary) -> float:
	LapSpy_room_ceiling.lap("room_ceiling:821")
	var half: float = Grid.SIZE / 2.0
	LapSpy_room_ceiling.lap("room_ceiling:822")
	var hall: Rect2 = outline["hall"]
	LapSpy_room_ceiling.lap("room_ceiling:823")
	var middle: Vector2 = hall.get_center()
	LapSpy_room_ceiling.lap("room_ceiling:824")
	return profile(float(outline["edge"]), float(outline["rise"]), hall, int(outline["axis"]),
		clampf(middle.x, -half, half), clampf(middle.y, -half, half))

static func reaches_floor_over(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> bool:
	LapSpy_room_ceiling.lap("room_ceiling:828")
	var up: int = nearest_over(catalogue.layout, id)
	LapSpy_room_ceiling.lap("room_ceiling:829")
	return up > 0 and lid_of(outline_of(catalogue, overlay, id)) * MapLayout.room_scale(catalogue.layout, id) > cap_under(up)

const OWN_PLACE_FLAGS: Array[String] = ["SHOP", "FOOD_SHOP", "PET_SHOP", "WEAPON_SHOP", "ARMOUR_SHOP", "RENT", "GUILD",
	"SCOUT_GUILD", "MAGE_GUILD", "CLERIC_GUILD", "WARRIOR_GUILD", "RANGER_GUILD", "POSTMAN", "MAIL", "BANK"]

static func own_place(catalogue: MapCatalogue, id: String) -> bool:
	LapSpy_room_ceiling.lap("room_ceiling:835")
	for flag: Variant in catalogue.room_table.values(id, "mobflag"):
		LapSpy_room_ceiling.lap("room_ceiling:836")
		if str(flag) in OWN_PLACE_FLAGS:
			LapSpy_room_ceiling.lap("room_ceiling:837")
			return true
	LapSpy_room_ceiling.lap("room_ceiling:838")
	return false

const HALL_OVER_MOST: int = 5

static func hall_over(under: Array) -> int:
	LapSpy_room_ceiling.lap("room_ceiling:843")
	var furthest: int = 0
	LapSpy_room_ceiling.lap("room_ceiling:844")
	for nearest: Variant in under:
		LapSpy_room_ceiling.lap("room_ceiling:845")
		if int(nearest) <= 0:
			LapSpy_room_ceiling.lap("room_ceiling:846")
			return 0
		LapSpy_room_ceiling.lap("room_ceiling:847")
		furthest = maxi(furthest, int(nearest))
	LapSpy_room_ceiling.lap("room_ceiling:848")
	return furthest

static func profile(edge: float, rise: float, hall: Rect2, axis: int, x: float, z: float) -> float:
	LapSpy_room_ceiling.lap("room_ceiling:851")
	var half: float = Grid.SIZE / 2.0
	LapSpy_room_ceiling.lap("room_ceiling:852")
	var t: float = absf(x if axis == 1 else z) / half
	LapSpy_room_ceiling.lap("room_ceiling:853")
	if hall.has_area():
		LapSpy_room_ceiling.lap("room_ceiling:854")
		var middle: Vector2 = hall.get_center()
		LapSpy_room_ceiling.lap("room_ceiling:855")
		t = absf(x - middle.x) / (hall.size.x / 2.0) if axis == 1 else absf(z - middle.y) / (hall.size.y / 2.0)
	LapSpy_room_ceiling.lap("room_ceiling:856")
	return edge + rise * pow(cos(clampf(t, 0.0, 1.0) * PI / 2.0), 0.55)

static func outline_of_view(view: MapRoomView) -> Dictionary:
	LapSpy_room_ceiling.lap("room_ceiling:859")
	var sides: Array[String] = []
	LapSpy_room_ceiling.lap("room_ceiling:860")
	for side: int in range(4):
		LapSpy_room_ceiling.lap("room_ceiling:861")
		sides.append(WALL if side < view.boundary_styles.size() and view.boundary_styles[side] != "none" else OPEN)
	LapSpy_room_ceiling.lap("room_ceiling:862")
	var outline: Dictionary = shape(cut_of(kind_of(view.sky, view.masonry, ""), view.hewn), view.terrain == "CAVERN", false, sides)
	LapSpy_room_ceiling.lap("room_ceiling:863")
	outline["across"] = ["", "", "", ""]
	LapSpy_room_ceiling.lap("room_ceiling:864")
	outline["beams"] = -1
	LapSpy_room_ceiling.lap("room_ceiling:865")
	outline["lift"] = 0.0
	LapSpy_room_ceiling.lap("room_ceiling:866")
	outline["unseen"] = false
	LapSpy_room_ceiling.lap("room_ceiling:867")
	outline["hall"] = Rect2()
	LapSpy_room_ceiling.lap("room_ceiling:868")
	outline["hall_id"] = ""
	LapSpy_room_ceiling.lap("room_ceiling:869")
	outline["domed"] = false
	LapSpy_room_ceiling.lap("room_ceiling:870")
	outline["tops"] = [outline["edge"], outline["edge"], outline["edge"], outline["edge"]]
	LapSpy_room_ceiling.lap("room_ceiling:871")
	return outline

static func is_domed(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> bool:
	LapSpy_room_ceiling.lap("room_ceiling:874")
	if catalogue == null or not catalogue.room_table.has(id):
		LapSpy_room_ceiling.lap("room_ceiling:875")
		return false
	LapSpy_room_ceiling.lap("room_ceiling:876")
	if overlay != null:
		LapSpy_room_ceiling.lap("room_ceiling:877")
		var said: Variant = overlay.resolve(catalogue, id).get("dome")
		LapSpy_room_ceiling.lap("room_ceiling:878")
		if said is bool:
			LapSpy_room_ceiling.lap("room_ceiling:879")
			return said
	LapSpy_room_ceiling.lap("room_ceiling:880")
	return matches(WordLists.rx("dome_rule.DOME_WORDS"), RoomWords.normalize(RoomWords.joined(catalogue, id)))

static func beside_one(catalogue: MapCatalogue, id: String, side: int) -> String:
	LapSpy_room_ceiling.lap("room_ceiling:883")
	var beyond: Array = catalogue.layout.beside(id, side)
	LapSpy_room_ceiling.lap("room_ceiling:884")
	if beyond.size() <= 1:
		LapSpy_room_ceiling.lap("room_ceiling:885")
		return "" if beyond.is_empty() else str(beyond[0])
	LapSpy_room_ceiling.lap("room_ceiling:886")
	var led: String = RectIndex.across(catalogue.layout, id, side)
	LapSpy_room_ceiling.lap("room_ceiling:887")
	if not led.is_empty():
		LapSpy_room_ceiling.lap("room_ceiling:888")
		return led
	LapSpy_room_ceiling.lap("room_ceiling:889")
	for other: Variant in beyond:
		LapSpy_room_ceiling.lap("room_ceiling:890")
		if id in catalogue.room_table.leads(str(other), BakedRooms.SIDES[(side + 2) % 4]):
			LapSpy_room_ceiling.lap("room_ceiling:891")
			return str(other)
	LapSpy_room_ceiling.lap("room_ceiling:892")
	var best: String = str(beyond[0])
	LapSpy_room_ceiling.lap("room_ceiling:893")
	var most: float = -INF
	LapSpy_room_ceiling.lap("room_ceiling:894")
	for other: Variant in beyond:
		LapSpy_room_ceiling.lap("room_ceiling:895")
		var along: Vector2 = RectIndex.overlap(catalogue.layout, id, str(other), side)
		LapSpy_room_ceiling.lap("room_ceiling:896")
		if along.y - along.x > most + 0.0001:
			LapSpy_room_ceiling.lap("room_ceiling:897")
			most = along.y - along.x
			LapSpy_room_ceiling.lap("room_ceiling:898")
			best = str(other)
	LapSpy_room_ceiling.lap("room_ceiling:899")
	return best

static func shape(kind: String, large: bool, above: bool, sides: Array[String]) -> Dictionary:
	LapSpy_room_ceiling.lap("room_ceiling:902")
	var edge: float = standard_edge()
	LapSpy_room_ceiling.lap("room_ceiling:903")
	var rise: float = float((LARGE_RISE if large else RISE).get(kind, 0.0))
	LapSpy_room_ceiling.lap("room_ceiling:904")
	var cap: float = INF
	LapSpy_room_ceiling.lap("room_ceiling:905")
	if above:
		LapSpy_room_ceiling.lap("room_ceiling:906")
		cap = cap_under(1)
		LapSpy_room_ceiling.lap("room_ceiling:907")
		edge = minf(edge, cap)
		LapSpy_room_ceiling.lap("room_ceiling:908")
		rise = clampf(cap - edge, 0.0, rise)
	LapSpy_room_ceiling.lap("room_ceiling:909")
	var along_x: int = int(sides[0] == OPEN) + int(sides[2] == OPEN)
	LapSpy_room_ceiling.lap("room_ceiling:910")
	var along_z: int = int(sides[1] == OPEN) + int(sides[3] == OPEN)
	LapSpy_room_ceiling.lap("room_ceiling:911")
	return {"kind": kind, "edge": snappedf(edge, 0.01), "rise": snappedf(rise, 0.05), "cap": cap,
		"large": large, "sides": sides, "axis": 1 if along_z > along_x else 0}

static func timber_frame(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> bool:
	LapSpy_room_ceiling.lap("room_ceiling:915")
	if overlay.resolve(catalogue, id).has("ceiling_hall") or is_domed(catalogue, overlay, id) or ceiling_entry(catalogue, id) != null:
		LapSpy_room_ceiling.lap("room_ceiling:916")
		return false
	LapSpy_room_ceiling.lap("room_ceiling:917")
	var doc: Dictionary = JsonFile.fixed(CEILINGS)
	LapSpy_room_ceiling.lap("room_ceiling:918")
	var said := own_words(catalogue, id)
	LapSpy_room_ceiling.lap("room_ceiling:919")
	if not said.is_empty():
		LapSpy_room_ceiling.lap("room_ceiling:920")
		return said == TIMBER
	LapSpy_room_ceiling.lap("room_ceiling:921")
	if dwarven(catalogue, id):
		LapSpy_room_ceiling.lap("room_ceiling:922")
		return false
	LapSpy_room_ceiling.lap("room_ceiling:923")
	var stony := TypedRead.arr(doc, "stone_over") + TypedRead.arr(doc, "no_house")
	LapSpy_room_ceiling.lap("room_ceiling:924")
	var homely := TypedRead.arr(doc, "houses")
	LapSpy_room_ceiling.lap("room_ceiling:925")
	var model := BakedRooms.word(catalogue, id, "house_model")
	LapSpy_room_ceiling.lap("room_ceiling:926")
	if bears(catalogue.room_table.name_of(id), stony) or bears(model.get_file().get_basename(), stony) or HouseKitCrown.stone_crown(id):
		LapSpy_room_ceiling.lap("room_ceiling:927")
		return false
	LapSpy_room_ceiling.lap("room_ceiling:928")
	if not model.is_empty() or bears(catalogue.room_table.name_of(id), homely) or HouseKitCrown.owns_room(id) \
			or BuildingIndex.resolved(catalogue, "sockets").has(id) or under_lifted_gate(catalogue, id):
		LapSpy_room_ceiling.lap("room_ceiling:930")
		return true
	LapSpy_room_ceiling.lap("room_ceiling:931")
	var names := building_names(catalogue, id)
	LapSpy_room_ceiling.lap("room_ceiling:932")
	if names.any(bears.bind(stony)) or walls_of(overlay.resolve(catalogue, id)) in TypedRead.arr(doc, "stone_walls"):
		LapSpy_room_ceiling.lap("room_ceiling:933")
		return false
	LapSpy_room_ceiling.lap("room_ceiling:934")
	return names.any(bears.bind(homely)) or not stronghold(catalogue, catalogue.layout.space_of(id))

static func under_lifted_gate(catalogue: MapCatalogue, id: String) -> bool:
	LapSpy_room_ceiling.lap("room_ceiling:937")
	for direction: String in Grid.SIDES:
		LapSpy_room_ceiling.lap("room_ceiling:938")
		var way := WayRecords.side_row(catalogue, id, direction)
		LapSpy_room_ceiling.lap("room_ceiling:939")
		if way.get("kind") == "portal":
			LapSpy_room_ceiling.lap("room_ceiling:940")
			var model := HouseKitCrown.gate_model(TypedRead.text(way, "key"))
			LapSpy_room_ceiling.lap("room_ceiling:941")
			if model.has("lift_frame") and model["lift_frame"] == catalogue.layout.frame_of(id):
				LapSpy_room_ceiling.lap("room_ceiling:942")
				return true
	LapSpy_room_ceiling.lap("room_ceiling:943")
	return false

static func own_words(catalogue: MapCatalogue, id: String) -> String:
	LapSpy_room_ceiling.lap("room_ceiling:946")
	return said_over(RoomWords.joined(catalogue, id))

static func said_over(text: String) -> String:
	LapSpy_room_ceiling.lap("room_ceiling:949")
	if _said.is_empty():
		LapSpy_room_ceiling.lap("room_ceiling:950")
		var says := TypedRead.dict(JsonFile.fixed(CEILINGS), "says")
		LapSpy_room_ceiling.lap("room_ceiling:951")
		_said = {VAULT: WordLists.compiled(TypedRead.text(says, "stone")), TIMBER: WordLists.compiled(TypedRead.text(says, "timber"))}
	LapSpy_room_ceiling.lap("room_ceiling:952")
	var stone := matches(_said[VAULT], text)
	LapSpy_room_ceiling.lap("room_ceiling:953")
	return "" if stone == matches(_said[TIMBER], text) else (VAULT if stone else TIMBER)

static func walls_of(patch: Dictionary) -> String:
	LapSpy_room_ceiling.lap("room_ceiling:956")
	return TypedRead.text(TypedRead.dict(patch, "materials"), "walls")

static func building_names(catalogue: MapCatalogue, id: String) -> Array:
	LapSpy_room_ceiling.lap("room_ceiling:959")
	var held := TypedRead.dict_of(catalogue.layout.buildings)
	LapSpy_room_ceiling.lap("room_ceiling:960")
	var building := TypedRead.dict(TypedRead.dict(held, "clusters"), TypedRead.text(TypedRead.dict(held, "keys"), id))
	LapSpy_room_ceiling.lap("room_ceiling:961")
	var rooms: Array = [id] if building.is_empty() else TypedRead.arr(building, "rooms")
	LapSpy_room_ceiling.lap("room_ceiling:962")
	return rooms.map(func(room: Variant) -> String: return catalogue.room_table.name_of(str(room)))

static func bears(title: String, words: Array) -> bool:
	LapSpy_room_ceiling.lap("room_ceiling:965")
	var plain := title.to_lower()
	LapSpy_room_ceiling.lap("room_ceiling:966")
	for mark: String in [",", "'", "-", ":", ".", "_"]:
		LapSpy_room_ceiling.lap("room_ceiling:967")
		plain = plain.replace(mark, " ")
	LapSpy_room_ceiling.lap("room_ceiling:968")
	for word: String in plain.split(" ", false):
		LapSpy_room_ceiling.lap("room_ceiling:969")
		if words.has(word):
			LapSpy_room_ceiling.lap("room_ceiling:970")
			return true
	LapSpy_room_ceiling.lap("room_ceiling:971")
	return false

const HALL_LOOK: StringName = &"ceiling_hall_look"

static func stronghold(catalogue: MapCatalogue, space: StringName) -> bool:
	LapSpy_room_ceiling.lap("room_ceiling:976")
	if space == MapLayout.WORLD:
		LapSpy_room_ceiling.lap("room_ceiling:977")
		return false
	LapSpy_room_ceiling.lap("room_ceiling:978")
	var kept: Variant = catalogue.derived_get(STRONGHOLDS, space)
	LapSpy_room_ceiling.lap("room_ceiling:979")
	if kept is bool:
		LapSpy_room_ceiling.lap("room_ceiling:980")
		return kept
	LapSpy_room_ceiling.lap("room_ceiling:981")
	var doc: Dictionary = JsonFile.fixed(CEILINGS)
	LapSpy_room_ceiling.lap("room_ceiling:982")
	var stony := TypedRead.arr(doc, "stone_over") + TypedRead.arr(doc, "no_house")
	LapSpy_room_ceiling.lap("room_ceiling:983")
	var covered := 0
	LapSpy_room_ceiling.lap("room_ceiling:984")
	var named := 0
	LapSpy_room_ceiling.lap("room_ceiling:985")
	var buried := 0
	LapSpy_room_ceiling.lap("room_ceiling:986")
	for room: String in SpaceRead.members_of(catalogue.layout, space):
		LapSpy_room_ceiling.lap("room_ceiling:987")
		var sky := BakedRooms.sky(catalogue, room)
		LapSpy_room_ceiling.lap("room_ceiling:988")
		covered += int(sky != BakedRooms.OPEN)
		LapSpy_room_ceiling.lap("room_ceiling:989")
		buried += int(sky == BakedRooms.UNDERGROUND)
		LapSpy_room_ceiling.lap("room_ceiling:990")
		named += int(sky != BakedRooms.OPEN and bears(catalogue.room_table.name_of(room), stony))
	LapSpy_room_ceiling.lap("room_ceiling:991")
	var stone: bool = bears(str(space), TypedRead.arr(doc, "strongholds")) or maxi(named, buried) * 2 > covered
	LapSpy_room_ceiling.lap("room_ceiling:992")
	catalogue.derived_set(STRONGHOLDS, space, stone)
	LapSpy_room_ceiling.lap("room_ceiling:993")
	return stone

static func base_kind(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> String:
	LapSpy_room_ceiling.lap("room_ceiling:996")
	var key: String = "base:" + id
	LapSpy_room_ceiling.lap("room_ceiling:997")
	freshen(catalogue, overlay)
	LapSpy_room_ceiling.lap("room_ceiling:998")
	if _outlines.has(key):
		LapSpy_room_ceiling.lap("room_ceiling:999")
		return str(_outlines[key]["kind"])
	LapSpy_room_ceiling.lap("room_ceiling:1000")
	var patch: Dictionary = overlay.resolve(catalogue, id)
	LapSpy_room_ceiling.lap("room_ceiling:1001")
	var sky: String = BakedRooms.look_sky(catalogue, id)
	LapSpy_room_ceiling.lap("room_ceiling:1002")
	var stated: String = str(patch.get("masonry", ""))
	LapSpy_room_ceiling.lap("room_ceiling:1003")
	var roof: Array = roof_of(patch.get("materials"))
	LapSpy_room_ceiling.lap("room_ceiling:1004")
	if not bool(roof[1]) and HouseKitCrown.stone_crown(id):
		LapSpy_room_ceiling.lap("room_ceiling:1005")
		roof[0] = VAULT
	LapSpy_room_ceiling.lap("room_ceiling:1006")
	var framed: bool = sky == BakedRooms.ROOFED and not bool(roof[1]) and (stated == "worked" or roof[0] == VAULT) and timber_frame(catalogue, overlay, id)
	LapSpy_room_ceiling.lap("room_ceiling:1007")
	var kind: String = kind_of(sky, BakedRooms.word(catalogue, id, "masonry"), stated, str(roof[0]), bool(roof[1]), framed)
	LapSpy_room_ceiling.lap("room_ceiling:1008")
	if bool(patch.get("hewn", false)) and kind in [ROCK, HEWN]:
		LapSpy_room_ceiling.lap("room_ceiling:1009")
		kind = ROCK if patch.get("ceiling_hall") is String else CUT
	LapSpy_room_ceiling.lap("room_ceiling:1010")
	if StoreyRead.open_above(catalogue.layout, id) or BuildingIndex.roofless(catalogue, id):
		LapSpy_room_ceiling.lap("room_ceiling:1011")
		kind = ""
	LapSpy_room_ceiling.lap("room_ceiling:1012")
	_outlines[key] = {"kind": kind}
	LapSpy_room_ceiling.lap("room_ceiling:1013")
	return kind

static func ceiling_kind(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> String:
	LapSpy_room_ceiling.lap("room_ceiling:1016")
	var key: String = "kind:" + id
	LapSpy_room_ceiling.lap("room_ceiling:1017")
	freshen(catalogue, overlay)
	LapSpy_room_ceiling.lap("room_ceiling:1018")
	if _outlines.has(key):
		LapSpy_room_ceiling.lap("room_ceiling:1019")
		return str(_outlines[key]["kind"])
	LapSpy_room_ceiling.lap("room_ceiling:1020")
	var kind: String = base_kind(catalogue, overlay, id)
	LapSpy_room_ceiling.lap("room_ceiling:1021")
	var look: String = "" if kind.is_empty() else hall_look(catalogue, overlay, id)
	LapSpy_room_ceiling.lap("room_ceiling:1022")
	if not look.is_empty():
		LapSpy_room_ceiling.lap("room_ceiling:1023")
		kind = look_kind(look)
	LapSpy_room_ceiling.lap("room_ceiling:1024")
	_outlines[key] = {"kind": kind, "look": look}
	LapSpy_room_ceiling.lap("room_ceiling:1025")
	return kind

static func ceiling_look(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> String:
	LapSpy_room_ceiling.lap("room_ceiling:1028")
	ceiling_kind(catalogue, overlay, id)
	LapSpy_room_ceiling.lap("room_ceiling:1029")
	return str(_outlines["kind:" + id].get("look", ""))

static func hall_look(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> String:
	LapSpy_room_ceiling.lap("room_ceiling:1032")
	var hall: Dictionary = hall_of(catalogue, overlay, id)
	LapSpy_room_ceiling.lap("room_ceiling:1033")
	if hall.is_empty():
		LapSpy_room_ceiling.lap("room_ceiling:1034")
		return own_look(catalogue, overlay, id)
	LapSpy_room_ceiling.lap("room_ceiling:1035")
	var kept: Variant = catalogue.derived_get(HALL_LOOK, "%d:%s" % [overlay.get_instance_id(), hall["id"]])
	LapSpy_room_ceiling.lap("room_ceiling:1036")
	if kept is String:
		LapSpy_room_ceiling.lap("room_ceiling:1037")
		return kept
	LapSpy_room_ceiling.lap("room_ceiling:1038")
	var counts: Dictionary = {}
	LapSpy_room_ceiling.lap("room_ceiling:1039")
	var open: bool = false
	LapSpy_room_ceiling.lap("room_ceiling:1040")
	for member: Variant in hall.get("members", []):
		LapSpy_room_ceiling.lap("room_ceiling:1041")
		var one: String = own_look(catalogue, overlay, str(member))
		LapSpy_room_ceiling.lap("room_ceiling:1042")
		if not one.is_empty():
			LapSpy_room_ceiling.lap("room_ceiling:1043")
			counts[one] = int(counts.get(one, 0)) + 1
		elif base_kind(catalogue, overlay, str(member)) in [VAULT, HEWN, TIMBER]:
			LapSpy_room_ceiling.lap("room_ceiling:1045")
			open = true
	LapSpy_room_ceiling.lap("room_ceiling:1046")
	var shared: String = ""
	LapSpy_room_ceiling.lap("room_ceiling:1047")
	var cave: String = TypedRead.text(JsonFile.fixed(CEILINGS), "cave_look")
	LapSpy_room_ceiling.lap("room_ceiling:1048")
	if counts.has(cave):
		LapSpy_room_ceiling.lap("room_ceiling:1049")
		shared = cave
	elif not open:
		LapSpy_room_ceiling.lap("room_ceiling:1051")
		var most: int = 0
		LapSpy_room_ceiling.lap("room_ceiling:1052")
		for one: String in counts:
			LapSpy_room_ceiling.lap("room_ceiling:1053")
			if int(counts[one]) > most:
				LapSpy_room_ceiling.lap("room_ceiling:1054")
				most = int(counts[one])
				LapSpy_room_ceiling.lap("room_ceiling:1055")
				shared = one
	LapSpy_room_ceiling.lap("room_ceiling:1056")
	catalogue.derived_set(HALL_LOOK, "%d:%s" % [overlay.get_instance_id(), hall["id"]], shared)
	LapSpy_room_ceiling.lap("room_ceiling:1057")
	return shared

static func own_look(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> String:
	LapSpy_room_ceiling.lap("room_ceiling:1060")
	var key: String = "own:" + id
	LapSpy_room_ceiling.lap("room_ceiling:1061")
	freshen(catalogue, overlay)
	LapSpy_room_ceiling.lap("room_ceiling:1062")
	if _outlines.has(key):
		LapSpy_room_ceiling.lap("room_ceiling:1063")
		return str(_outlines[key]["look"])
	LapSpy_room_ceiling.lap("room_ceiling:1064")
	var kind: String = base_kind(catalogue, overlay, id)
	LapSpy_room_ceiling.lap("room_ceiling:1065")
	var look: String = ""
	LapSpy_room_ceiling.lap("room_ceiling:1066")
	if (kind == VAULT or kind == HEWN or kind == TIMBER) and not dwarven(catalogue, id) and not stone_fixed(catalogue, overlay, id):
		LapSpy_room_ceiling.lap("room_ceiling:1067")
		look = placed_look(catalogue, overlay, id, BakedRooms.look_sky(catalogue, id))
		LapSpy_room_ceiling.lap("room_ceiling:1068")
		if kind == TIMBER and look_kind(look) != TIMBER:
			LapSpy_room_ceiling.lap("room_ceiling:1069")
			look = ""
	LapSpy_room_ceiling.lap("room_ceiling:1070")
	_outlines[key] = {"look": look}
	LapSpy_room_ceiling.lap("room_ceiling:1071")
	return look

static func placed_look(catalogue: MapCatalogue, overlay: MapOverlay, id: String, sky: String) -> String:
	LapSpy_room_ceiling.lap("room_ceiling:1074")
	var people: String = BakedRooms.word(catalogue, id, "people")
	LapSpy_room_ceiling.lap("room_ceiling:1075")
	var terrain: String = catalogue.field(id, "terrain", "")
	LapSpy_room_ceiling.lap("room_ceiling:1076")
	if sky == BakedRooms.UNDERGROUND and said_timber(catalogue, overlay, id):
		LapSpy_room_ceiling.lap("room_ceiling:1077")
		var wood: String = people_look(people, BakedRooms.ROOFED)
		LapSpy_room_ceiling.lap("room_ceiling:1078")
		return wood if look_kind(wood) == TIMBER else TypedRead.text(JsonFile.fixed(CEILINGS), "wood_look")
	LapSpy_room_ceiling.lap("room_ceiling:1079")
	if cave_words(catalogue, overlay, id, sky):
		LapSpy_room_ceiling.lap("room_ceiling:1080")
		return TypedRead.text(JsonFile.fixed(CEILINGS), "cave_look")
	LapSpy_room_ceiling.lap("room_ceiling:1081")
	if overlay.resolve(catalogue, id).has("ceiling_hall"):
		LapSpy_room_ceiling.lap("room_ceiling:1082")
		return ""
	LapSpy_room_ceiling.lap("room_ceiling:1083")
	var look: String = people_look(people, sky)
	LapSpy_room_ceiling.lap("room_ceiling:1084")
	if look.is_empty():
		LapSpy_room_ceiling.lap("room_ceiling:1085")
		look = house_look(catalogue, id, sky)
	LapSpy_room_ceiling.lap("room_ceiling:1086")
	if look.is_empty():
		LapSpy_room_ceiling.lap("room_ceiling:1087")
		look = men_look(sky, catalogue.room_table.name_of(id))
	LapSpy_room_ceiling.lap("room_ceiling:1088")
	if look_kind(look) == TIMBER and not cave_look(sky, terrain).is_empty():
		LapSpy_room_ceiling.lap("room_ceiling:1089")
		look = cave_look(sky, terrain)
	LapSpy_room_ceiling.lap("room_ceiling:1090")
	return look

static func said_timber(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> bool:
	LapSpy_room_ceiling.lap("room_ceiling:1093")
	var roof: Array = roof_of(overlay.resolve(catalogue, id).get("materials"))
	LapSpy_room_ceiling.lap("room_ceiling:1094")
	return (bool(roof[1]) and roof[0] == TIMBER) or own_words(catalogue, id) == TIMBER

static func cave_words(catalogue: MapCatalogue, overlay: MapOverlay, id: String, sky: String) -> bool:
	LapSpy_room_ceiling.lap("room_ceiling:1097")
	var doc: Dictionary = JsonFile.fixed(CEILINGS)
	LapSpy_room_ceiling.lap("room_ceiling:1098")
	if sky != BakedRooms.UNDERGROUND or str(overlay.resolve(catalogue, id).get("masonry", "")) == "worked":
		LapSpy_room_ceiling.lap("room_ceiling:1099")
		return false
	LapSpy_room_ceiling.lap("room_ceiling:1100")
	if bears(catalogue.room_table.name_of(id), TypedRead.arr(TypedRead.dict(doc, "under_house"), "names")):
		LapSpy_room_ceiling.lap("room_ceiling:1101")
		return false
	LapSpy_room_ceiling.lap("room_ceiling:1102")
	return matches(WordLists.compiled(TypedRead.text(doc, "cave_words")), RoomWords.joined(catalogue, id))

static func dwarven(catalogue: MapCatalogue, id: String) -> bool:
	LapSpy_room_ceiling.lap("room_ceiling:1105")
	return dwarven_made(BakedRooms.word(catalogue, id, "people"), BakedRooms.word(catalogue, id, "kit"))

static func dwarven_made(people: String, kit: String) -> bool:
	LapSpy_room_ceiling.lap("room_ceiling:1108")
	var doc: Dictionary = JsonFile.fixed(CEILINGS)
	LapSpy_room_ceiling.lap("room_ceiling:1109")
	if not people.is_empty():
		LapSpy_room_ceiling.lap("room_ceiling:1110")
		return TypedRead.arr(doc, "keeps").has(people)
	LapSpy_room_ceiling.lap("room_ceiling:1111")
	return kit.begins_with(TypedRead.text(doc, "keeps_kit"))

static func stone_fixed(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> bool:
	LapSpy_room_ceiling.lap("room_ceiling:1114")
	var roof: Array = roof_of(overlay.resolve(catalogue, id).get("materials"))
	LapSpy_room_ceiling.lap("room_ceiling:1115")
	return is_domed(catalogue, overlay, id) or ceiling_entry(catalogue, id) != null \
		or HouseKitCrown.stone_crown(id) or (bool(roof[1]) and roof[0] == VAULT) or own_words(catalogue, id) == VAULT

static func firm(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> bool:
	LapSpy_room_ceiling.lap("room_ceiling:1119")
	return overlay.resolve(catalogue, id).has("ceiling_hall") or stone_fixed(catalogue, overlay, id)

static func people_look(people: String, sky: String) -> String:
	LapSpy_room_ceiling.lap("room_ceiling:1122")
	var held: Variant = TypedRead.dict(JsonFile.fixed(CEILINGS), "people_looks").get(people, "")
	LapSpy_room_ceiling.lap("room_ceiling:1123")
	return TypedRead.text(held as Dictionary, sky) if held is Dictionary else str(held)

static func cave_look(sky: String, terrain: String) -> String:
	LapSpy_room_ceiling.lap("room_ceiling:1126")
	var doc: Dictionary = JsonFile.fixed(CEILINGS)
	LapSpy_room_ceiling.lap("room_ceiling:1127")
	return TypedRead.text(doc, "cave_look") if sky == BakedRooms.UNDERGROUND and TypedRead.arr(doc, "cave_terrains").has(terrain) else ""

static func house_look(catalogue: MapCatalogue, id: String, sky: String) -> String:
	LapSpy_room_ceiling.lap("room_ceiling:1130")
	var held: Dictionary = TypedRead.dict(JsonFile.fixed(CEILINGS), "under_house")
	LapSpy_room_ceiling.lap("room_ceiling:1131")
	if sky != BakedRooms.UNDERGROUND or not bears(catalogue.room_table.name_of(id), TypedRead.arr(held, "names")):
		LapSpy_room_ceiling.lap("room_ceiling:1132")
		return ""
	LapSpy_room_ceiling.lap("room_ceiling:1133")
	var stated: bool = matches(WordLists.compiled(TypedRead.text(held, "above")), RoomWords.joined(catalogue, id))
	LapSpy_room_ceiling.lap("room_ceiling:1134")
	for target: String in ExitSigns.targets(catalogue, id, "up"):
		LapSpy_room_ceiling.lap("room_ceiling:1135")
		stated = stated or BakedRooms.look_sky(catalogue, target) == BakedRooms.ROOFED
	LapSpy_room_ceiling.lap("room_ceiling:1136")
	return TypedRead.text(held, "look") if stated else ""

static func men_look(sky: String, title: String) -> String:
	LapSpy_room_ceiling.lap("room_ceiling:1139")
	var doc: Dictionary = JsonFile.fixed(CEILINGS)
	LapSpy_room_ceiling.lap("room_ceiling:1140")
	if bears(title, TypedRead.arr(doc, "stone_over")):
		LapSpy_room_ceiling.lap("room_ceiling:1141")
		return ""
	LapSpy_room_ceiling.lap("room_ceiling:1142")
	if sky == BakedRooms.UNDERGROUND or bears(title, TypedRead.arr(doc, "no_house")):
		LapSpy_room_ceiling.lap("room_ceiling:1143")
		return TypedRead.text(doc, "men_look")
	LapSpy_room_ceiling.lap("room_ceiling:1144")
	return ""

static func stone_picture(view: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay, kind: String, look: String, domed: bool) -> String:
	LapSpy_room_ceiling.lap("room_ceiling:1147")
	if (kind != VAULT and kind != HEWN) or domed or catalogue == null or overlay == null:
		LapSpy_room_ceiling.lap("room_ceiling:1148")
		return ""
	LapSpy_room_ceiling.lap("room_ceiling:1149")
	if not bool(look_row(look).get("picture", false)) and dwarven(catalogue, view.id):
		LapSpy_room_ceiling.lap("room_ceiling:1150")
		return ""
	LapSpy_room_ceiling.lap("room_ceiling:1151")
	if ceiling_picture(view, catalogue, false) != "":
		LapSpy_room_ceiling.lap("room_ceiling:1152")
		return ""
	LapSpy_room_ceiling.lap("room_ceiling:1153")
	var held: Dictionary = TypedRead.dict(JsonFile.fixed(CEILINGS), "stone_picture")
	LapSpy_room_ceiling.lap("room_ceiling:1154")
	var materials: Variant = overlay.resolve(catalogue, view.id).get("materials")
	LapSpy_room_ceiling.lap("room_ceiling:1155")
	var named_stone: String = TypedRead.text(TypedRead.dict(held, "stones"), roof_stone(materials))
	LapSpy_room_ceiling.lap("room_ceiling:1156")
	if not named_stone.is_empty():
		LapSpy_room_ceiling.lap("room_ceiling:1157")
		return named_stone
	LapSpy_room_ceiling.lap("room_ceiling:1158")
	var people: String = BakedRooms.word(catalogue, view.id, "people")
	LapSpy_room_ceiling.lap("room_ceiling:1159")
	var own: String = TypedRead.text(TypedRead.dict(held, "layers"), people)
	LapSpy_room_ceiling.lap("room_ceiling:1160")
	if not own.is_empty():
		LapSpy_room_ceiling.lap("room_ceiling:1161")
		var cut: String = TypedRead.text(TypedRead.dict(held, "named"), people)
		LapSpy_room_ceiling.lap("room_ceiling:1162")
		return cut if not cut.is_empty() and stone_named(materials) else own
	LapSpy_room_ceiling.lap("room_ceiling:1163")
	var space: StringName = catalogue.layout.space_of(view.id)
	LapSpy_room_ceiling.lap("room_ceiling:1164")
	var rough: bool = (CeilingRubble.rubble_room(catalogue, overlay, view.id) if space == MapLayout.WORLD
			else CeilingRubble.place_rubble(catalogue, overlay, space))
	LapSpy_room_ceiling.lap("room_ceiling:1166")
	return TypedRead.text(held, "rubble") if rough else TypedRead.text(held, "default")

static func picture_tint(view: MapRoomView, family: String, picture: String) -> Color:
	LapSpy_room_ceiling.lap("room_ceiling:1169")
	if picture_coat(picture) > 0.0:
		LapSpy_room_ceiling.lap("room_ceiling:1170")
		return view.wall_rock(family)
	LapSpy_room_ceiling.lap("room_ceiling:1171")
	return (HouseScans.scan_values(picture)["tint"] as Color) * view.kit_tint.lerp(Color.WHITE, 0.6)


static func picture_coat(picture: String) -> float:
	LapSpy_room_ceiling.lap("room_ceiling:1175")
	var coated: bool = TypedRead.arr(TypedRead.dict(JsonFile.fixed(CEILINGS), "stone_picture"), "coated").has(picture)
	LapSpy_room_ceiling.lap("room_ceiling:1176")
	return TypedRead.num(TypedRead.dict(TypedRead.dict(HouseScans.spec_doc(), "materials"), picture), "coat") if coated else 0.0

static func look_row(look: String) -> Dictionary:
	LapSpy_room_ceiling.lap("room_ceiling:1179")
	return TypedRead.dict(TypedRead.dict(JsonFile.fixed(CEILINGS), "looks"), look)

static func look_kind(look: String) -> String:
	LapSpy_room_ceiling.lap("room_ceiling:1182")
	return {"timber": TIMBER, "rock": ROCK, "vault": VAULT}.get(TypedRead.text(look_row(look), "kind"), "")

static func look_material(look: String) -> String:
	LapSpy_room_ceiling.lap("room_ceiling:1185")
	return TypedRead.text(look_row(look), "material")

static func look_colour(look: String, part: String, fallback: Color) -> Color:
	LapSpy_room_ceiling.lap("room_ceiling:1188")
	var held: String = TypedRead.text(look_row(look), part)
	LapSpy_room_ceiling.lap("room_ceiling:1189")
	return Color.html(held) if not held.is_empty() else fallback

static func roof_stone(materials: Variant) -> String:
	LapSpy_room_ceiling.lap("room_ceiling:1192")
	if not materials is Dictionary or str((materials as Dictionary).get("roof", "")) != "stone":
		LapSpy_room_ceiling.lap("room_ceiling:1193")
		return ""
	LapSpy_room_ceiling.lap("room_ceiling:1194")
	return str((materials as Dictionary).get("roof_stone", ""))

static func stone_named(materials: Variant) -> bool:
	LapSpy_room_ceiling.lap("room_ceiling:1197")
	var said: Array = roof_of(materials)
	LapSpy_room_ceiling.lap("room_ceiling:1198")
	return str(said[0]) == VAULT and str(TypedRead.dict(materials as Dictionary, "how").get("roof", "")) == "named"


static func roof_of(materials: Variant) -> Array:
	LapSpy_room_ceiling.lap("room_ceiling:1202")
	if not materials is Dictionary:
		LapSpy_room_ceiling.lap("room_ceiling:1203")
		return ["", false]
	LapSpy_room_ceiling.lap("room_ceiling:1204")
	var roof: String = {"timber": TIMBER, "hide": TIMBER, "stone": VAULT}.get(str(materials.get("roof", "")), "")
	LapSpy_room_ceiling.lap("room_ceiling:1205")
	var how: Variant = materials.get("how", {})
	LapSpy_room_ceiling.lap("room_ceiling:1206")
	return [roof, how is Dictionary and str((how as Dictionary).get("roof", "")) in ROOF_SAID]

static func freshen(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	LapSpy_room_ceiling.lap("room_ceiling:1209")
	var source: String = "%d:%d" % [catalogue.get_instance_id(), overlay.get_instance_id()]
	LapSpy_room_ceiling.lap("room_ceiling:1210")
	var frame: int = Engine.get_process_frames()
	LapSpy_room_ceiling.lap("room_ceiling:1211")
	if frame != _outline_frame or source != _outline_source:
		LapSpy_room_ceiling.lap("room_ceiling:1212")
		_outlines.clear()
		LapSpy_room_ceiling.lap("room_ceiling:1213")
		_outline_frame = frame
		LapSpy_room_ceiling.lap("room_ceiling:1214")
		_outline_source = source

static func kind_of(sky: String, masonry: String, stated_masonry: String, roof: String = "", said: bool = false, framed: bool = false) -> String:
	LapSpy_room_ceiling.lap("room_ceiling:1217")
	if sky == BakedRooms.UNDERGROUND:
		LapSpy_room_ceiling.lap("room_ceiling:1218")
		return HEWN if masonry == "worked" else ROCK
	LapSpy_room_ceiling.lap("room_ceiling:1219")
	if sky != BakedRooms.ROOFED:
		LapSpy_room_ceiling.lap("room_ceiling:1220")
		return ""
	LapSpy_room_ceiling.lap("room_ceiling:1221")
	if stated_masonry == "natural": return ROCK
	LapSpy_room_ceiling.lap("room_ceiling:1222")
	if (said and roof == TIMBER) or (framed and not said):
		LapSpy_room_ceiling.lap("room_ceiling:1223")
		return TIMBER
	LapSpy_room_ceiling.lap("room_ceiling:1224")
	if stated_masonry == "worked" or roof == VAULT:
		LapSpy_room_ceiling.lap("room_ceiling:1225")
		return VAULT
	LapSpy_room_ceiling.lap("room_ceiling:1226")
	return TIMBER

static func cut_of(kind: String, hewn: bool) -> String:
	LapSpy_room_ceiling.lap("room_ceiling:1229")
	return CUT if hewn and kind in [ROCK, HEWN] else kind

static func matches(pattern: RegEx, text: String) -> bool:
	LapSpy_room_ceiling.lap("room_ceiling:1232")
	return not text.is_empty() and pattern.search(text) != null

static func standard_edge() -> float:
	LapSpy_room_ceiling.lap("room_ceiling:1235")
	var top: float = INF
	LapSpy_room_ceiling.lap("room_ceiling:1236")
	for family: String in WallKits.packs():
		LapSpy_room_ceiling.lap("room_ceiling:1237")
		var mesh: Mesh = CaveKit.mesh("wall", family)
		LapSpy_room_ceiling.lap("room_ceiling:1238")
		if mesh != null:
			LapSpy_room_ceiling.lap("room_ceiling:1239")
			top = minf(top, mesh.get_aabb().end.y)
	LapSpy_room_ceiling.lap("room_ceiling:1240")
	if top == INF:
		LapSpy_room_ceiling.lap("room_ceiling:1241")
		return MapRoomView.CEILING_HEIGHT
	LapSpy_room_ceiling.lap("room_ceiling:1242")
	return maxf(top - TUCK, 2.9)

static func edge_of(view: MapRoomView, catalogue: MapCatalogue = null) -> float:
	LapSpy_room_ceiling.lap("room_ceiling:1245")
	return standard_edge() * scale_of_view(view, catalogue)

static func scale_of_view(view: MapRoomView, catalogue: MapCatalogue) -> float:
	LapSpy_room_ceiling.lap("room_ceiling:1248")
	if catalogue == null or catalogue.layout == null or not catalogue.room_table.has(view.id):
		LapSpy_room_ceiling.lap("room_ceiling:1249")
		return 1.0
	LapSpy_room_ceiling.lap("room_ceiling:1250")
	return MapLayout.room_scale(catalogue.layout, view.id)

static func tallest_under(node: Node3D, room: Node3D, only: Dictionary[Mesh, bool] = {}) -> float:
	LapSpy_room_ceiling.lap("room_ceiling:1253")
	var top: float = 0.0
	LapSpy_room_ceiling.lap("room_ceiling:1254")
	for child: Node in node.find_children("*", "MeshInstance3D", true, false):
		LapSpy_room_ceiling.lap("room_ceiling:1255")
		var mesh_view := child as MeshInstance3D
		LapSpy_room_ceiling.lap("room_ceiling:1256")
		if mesh_view.mesh == null or (not only.is_empty() and not only.has(mesh_view.mesh)):
			LapSpy_room_ceiling.lap("room_ceiling:1257")
			continue
		LapSpy_room_ceiling.lap("room_ceiling:1258")
		top = maxf(top, box_in(mesh_view, room).end.y)
	LapSpy_room_ceiling.lap("room_ceiling:1259")
	return top

static func box_in(mesh_view: MeshInstance3D, room: Node3D) -> AABB:
	LapSpy_room_ceiling.lap("room_ceiling:1262")
	var into := Transform3D.IDENTITY
	LapSpy_room_ceiling.lap("room_ceiling:1263")
	var walk: Node = mesh_view
	LapSpy_room_ceiling.lap("room_ceiling:1264")
	while walk != null and walk != room:
		LapSpy_room_ceiling.lap("room_ceiling:1265")
		if walk is Node3D:
			LapSpy_room_ceiling.lap("room_ceiling:1266")
			into = (walk as Node3D).transform * into
		LapSpy_room_ceiling.lap("room_ceiling:1267")
		walk = walk.get_parent()
	LapSpy_room_ceiling.lap("room_ceiling:1268")
	return into * mesh_view.mesh.get_aabb()

static func opening_for(stairs: Rect2, up: Dictionary) -> Rect2:
	LapSpy_room_ceiling.lap("room_ceiling:1271")
	var half: float = Grid.SIZE / 2.0
	LapSpy_room_ceiling.lap("room_ceiling:1272")
	var snap: Vector3 = WayShape.back_of(up).get_scale() * SIDE_SNAP
	LapSpy_room_ceiling.lap("room_ceiling:1273")
	var grown: Rect2 = stairs.grow(WayShape.opening_margin())
	LapSpy_room_ceiling.lap("room_ceiling:1274")
	var x0: float = clampf(grown.position.x, -half, half)
	LapSpy_room_ceiling.lap("room_ceiling:1275")
	var z0: float = clampf(grown.position.y, -half, half)
	LapSpy_room_ceiling.lap("room_ceiling:1276")
	var x1: float = clampf(grown.end.x, -half, half)
	LapSpy_room_ceiling.lap("room_ceiling:1277")
	var z1: float = clampf(grown.end.y, -half, half)
	LapSpy_room_ceiling.lap("room_ceiling:1278")
	if x0 - -half < snap.x: x0 = -half
	LapSpy_room_ceiling.lap("room_ceiling:1279")
	if half - x1 < snap.x: x1 = half
	LapSpy_room_ceiling.lap("room_ceiling:1280")
	if z0 - -half < snap.z: z0 = -half
	LapSpy_room_ceiling.lap("room_ceiling:1281")
	if half - z1 < snap.z: z1 = half
	LapSpy_room_ceiling.lap("room_ceiling:1282")
	if x1 - x0 < 0.5 or z1 - z0 < 0.5:
		LapSpy_room_ceiling.lap("room_ceiling:1283")
		return Rect2()
	LapSpy_room_ceiling.lap("room_ceiling:1284")
	return Rect2(x0, z0, x1 - x0, z1 - z0)

static func turn_rect(rect: Rect2, quarters: int) -> Rect2:
	LapSpy_room_ceiling.lap("room_ceiling:1287")
	if not rect.has_area():
		LapSpy_room_ceiling.lap("room_ceiling:1288")
		return rect
	LapSpy_room_ceiling.lap("room_ceiling:1289")
	var basis := Basis(Vector3.UP, float(quarters) * PI / 2.0)
	LapSpy_room_ceiling.lap("room_ceiling:1290")
	var result := Rect2()
	LapSpy_room_ceiling.lap("room_ceiling:1291")
	var corners: Array[Vector2] = [rect.position, Vector2(rect.end.x, rect.position.y), rect.end,
		Vector2(rect.position.x, rect.end.y)]
	LapSpy_room_ceiling.lap("room_ceiling:1293")
	for i: int in range(4):
		LapSpy_room_ceiling.lap("room_ceiling:1294")
		var turned: Vector3 = basis * Vector3(corners[i].x, 0.0, corners[i].y)
		LapSpy_room_ceiling.lap("room_ceiling:1295")
		var flat := Vector2(snappedf(turned.x, 0.001), snappedf(turned.z, 0.001))
		LapSpy_room_ceiling.lap("room_ceiling:1296")
		result = Rect2(flat, Vector2.ZERO) if i == 0 else result.expand(flat)
	LapSpy_room_ceiling.lap("room_ceiling:1297")
	return result

static func mesh_for(plan: Dictionary) -> ArrayMesh:
	LapSpy_room_ceiling.lap("room_ceiling:1300")
	var hole: Rect2 = plan["hole"]
	LapSpy_room_ceiling.lap("room_ceiling:1301")
	var skirted: bool = false
	LapSpy_room_ceiling.lap("room_ceiling:1302")
	for skirt: float in plan.get("skirts", []):
		LapSpy_room_ceiling.lap("room_ceiling:1303")
		skirted = skirted or skirt >= 0.0
	LapSpy_room_ceiling.lap("room_ceiling:1304")
	var runs: Array = plan.get("run_skirts", [])
	LapSpy_room_ceiling.lap("room_ceiling:1305")
	for of_side: Array in runs:
		LapSpy_room_ceiling.lap("room_ceiling:1306")
		skirted = skirted or not of_side.is_empty()
	LapSpy_room_ceiling.lap("room_ceiling:1307")
	var key: String = "%s|%d|%.2f|%.2f|%s|%s|%s|%.2f|%s|%s|%s|%s|%s|%s" % [plan["kind"], plan["variant"], plan["edge"], plan["rise"],
		plan["family"], str(plan.get("look", "")) + str(plan.get("picture", "")), plan["large"], minf(float(plan.get("cap", INF)), 99.0), str(plan["turn"]) if skirted else "-",
		plan.get("skirts", []), plan.get("sides", []), plan.get("through", []), plan.get("hall", Rect2()),
		plan.get("tops", []) if skirted else "-"] + ("|unseen" if bool(plan.get("unseen", false)) else "") \
		+ ("|domed" if bool(plan.get("domed", false)) else "") \
		+ ("|painted" if bool(plan.get("painted", false)) else "") + "|" + str(plan.get("roof", "")) + (str(runs) if skirted else "") \
		+ ("|open %d %d" % [plan["open_side"], plan["turn"]] if int(plan.get("open_side", -1)) >= 0 else "")
	LapSpy_room_ceiling.lap("room_ceiling:1314")
	if bool(plan.get("dwarven", false)):
		LapSpy_room_ceiling.lap("room_ceiling:1315")
		key += "|%s|%s" % [DwarvenHall.interior_ribs(plan), DwarvenHall.full_piers(plan)]
		LapSpy_room_ceiling.lap("room_ceiling:1316")
		if skirted:
			LapSpy_room_ceiling.lap("room_ceiling:1317")
			key += "%s|%s" % [plan.get("seam_skirts", []), plan.get("stretch", Vector2.ONE)]
		LapSpy_room_ceiling.lap("room_ceiling:1318")
		key += "|dwarven|%s|%s|%s" % [plan.get("dwarven_openings", 0), plan.get("ruby", false), plan.get("brackets_only", false)]
		LapSpy_room_ceiling.lap("room_ceiling:1319")
		key += "|grade%s|%s" % [plan["turn"], plan["grade"]] if plan.has("grade") else ""
	LapSpy_room_ceiling.lap("room_ceiling:1320")
	if bool(plan.get("crags", false)):
		LapSpy_room_ceiling.lap("room_ceiling:1321")
		key += "|crags"
	LapSpy_room_ceiling.lap("room_ceiling:1322")
	if not hole.has_area() and _meshes.has(key):
		LapSpy_room_ceiling.lap("room_ceiling:1323")
		return _meshes[key]
	LapSpy_room_ceiling.lap("room_ceiling:1324")
	var surface := SurfaceTool.new()
	LapSpy_room_ceiling.lap("room_ceiling:1325")
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_room_ceiling.lap("room_ceiling:1326")
	var uv: Vector2 = swatch(str(plan["family"]))
	LapSpy_room_ceiling.lap("room_ceiling:1327")
	var flat: bool = bool(plan.get("unseen", false)) and not hole.has_area()
	LapSpy_room_ceiling.lap("room_ceiling:1328")
	var shape: String = "" if flat else str(plan["kind"])
	LapSpy_room_ceiling.lap("room_ceiling:1329")
	match ROCK if ROCKY.has(shape) else shape:
		"":
			LapSpy_room_ceiling.lap("room_ceiling:1331")
			var half: float = Grid.SIZE / 2.0
			LapSpy_room_ceiling.lap("room_ceiling:1332")
			var level: float = float(plan["edge"])
			LapSpy_room_ceiling.lap("room_ceiling:1333")
			var sheet: Color = CaveLight.lost_tone(0.0)
			LapSpy_room_ceiling.lap("room_ceiling:1334")
			quad(surface, Vector3(-half, level, -half), Vector3(half, level, -half), Vector3(half, level, half),
				Vector3(-half, level, half), Vector3.DOWN, sheet, uv)
			LapSpy_room_ceiling.lap("room_ceiling:1336")
			var face_top: float = maxf(level, minf(level + FACE_OVER, float(plan.get("cap", INF))))
			LapSpy_room_ceiling.lap("room_ceiling:1337")
			for side: int in range(4):
				LapSpy_room_ceiling.lap("room_ceiling:1338")
				if side_of(plan, side) == MOUTH:
					LapSpy_room_ceiling.lap("room_ceiling:1339")
					var rim: Array[Vector3] = [on_side(side, -half, level), on_side(side, half, level)]
					LapSpy_room_ceiling.lap("room_ceiling:1340")
					face_side(surface, plan, side, rim, face_top, sheet, uv)
			LapSpy_room_ceiling.lap("room_ceiling:1341")
			var rng := RandomNumberGenerator.new()
			LapSpy_room_ceiling.lap("room_ceiling:1342")
			rng.seed = int(plan["variant"]) * 7919 + 101
			LapSpy_room_ceiling.lap("room_ceiling:1343")
			for rib: int in range(2 + int(plan["variant"]) % 2):
				LapSpy_room_ceiling.lap("room_ceiling:1344")
				var at: float = lerpf(-half + 2.5, half - 2.5, (rib + rng.randf_range(0.2, 0.8)) / 3.0)
				LapSpy_room_ceiling.lap("room_ceiling:1345")
				var reach: float = half - rng.randf_range(1.0, 3.5)
				LapSpy_room_ceiling.lap("room_ceiling:1346")
				var joints: int = 5 + rng.randi() % 3
				LapSpy_room_ceiling.lap("room_ceiling:1347")
				var line: Array[Vector3] = []
				LapSpy_room_ceiling.lap("room_ceiling:1348")
				var widths: Array[float] = []
				LapSpy_room_ceiling.lap("room_ceiling:1349")
				for k: int in range(joints + 1):
					LapSpy_room_ceiling.lap("room_ceiling:1350")
					var along: float = lerpf(-reach, reach, float(k) / joints) + (rng.randf_range(-0.5, 0.5) if k > 0 and k < joints else 0.0)
					LapSpy_room_ceiling.lap("room_ceiling:1351")
					var swell: float = sin(PI * float(k) / joints)
					LapSpy_room_ceiling.lap("room_ceiling:1352")
					line.append(Vector3(along, level - rng.randf_range(0.25, 0.9) * swell, at + rng.randf_range(-0.45, 0.45)))
					LapSpy_room_ceiling.lap("room_ceiling:1353")
					widths.append(rng.randf_range(0.25, 0.85) * (0.35 + 0.65 * swell))
				LapSpy_room_ceiling.lap("room_ceiling:1354")
				for k: int in range(joints):
					LapSpy_room_ceiling.lap("room_ceiling:1355")
					var lift: float = rng.randf_range(0.3, 1.0)
					LapSpy_room_ceiling.lap("room_ceiling:1356")
					var a0: Vector3 = line[k] + Vector3(0.0, 0.0, -widths[k])
					LapSpy_room_ceiling.lap("room_ceiling:1357")
					var a1: Vector3 = line[k + 1] + Vector3(0.0, 0.0, -widths[k + 1])
					LapSpy_room_ceiling.lap("room_ceiling:1358")
					var b0: Vector3 = line[k] + Vector3(0.0, 0.0, widths[k])
					LapSpy_room_ceiling.lap("room_ceiling:1359")
					var b1: Vector3 = line[k + 1] + Vector3(0.0, 0.0, widths[k + 1])
					LapSpy_room_ceiling.lap("room_ceiling:1360")
					quad(surface, a0, a1, b1, b0, Vector3.DOWN, CaveLight.lost_tone(lift), uv)
					LapSpy_room_ceiling.lap("room_ceiling:1361")
					var flank: float = rng.randf_range(0.3, 0.9)
					LapSpy_room_ceiling.lap("room_ceiling:1362")
					toned_quad(surface, a0, a1, Vector3(a1.x, level, a1.z - flank), Vector3(a0.x, level, a0.z - flank),
						CaveLight.lost_tone(lift * 0.7), sheet, uv)
					LapSpy_room_ceiling.lap("room_ceiling:1364")
					toned_quad(surface, b0, b1, Vector3(b1.x, level, b1.z + flank), Vector3(b0.x, level, b0.z + flank),
						CaveLight.lost_tone(lift * 0.55), sheet, uv)
		ROCK:
			LapSpy_room_ceiling.lap("room_ceiling:1367")
			build_rock(surface, plan, uv)
		HEWN, VAULT:
			LapSpy_room_ceiling.lap("room_ceiling:1369")
			if bool(plan.get("domed", false)):
				LapSpy_room_ceiling.lap("room_ceiling:1370")
				if bool(plan.get("painted", false)):
					LapSpy_room_ceiling.lap("room_ceiling:1371")
					var stone := SurfaceTool.new()
					LapSpy_room_ceiling.lap("room_ceiling:1372")
					stone.begin(Mesh.PRIMITIVE_TRIANGLES)
					LapSpy_room_ceiling.lap("room_ceiling:1373")
					build_dome(surface, plan, uv, stone)
					LapSpy_room_ceiling.lap("room_ceiling:1374")
					add_skirts(stone, plan, uv)
					LapSpy_room_ceiling.lap("room_ceiling:1375")
					var painted: ArrayMesh = GpuReadback.made(surface)
					LapSpy_room_ceiling.lap("room_ceiling:1376")
					GpuReadback.made(stone, painted)
					LapSpy_room_ceiling.lap("room_ceiling:1377")
					if not hole.has_area():
						LapSpy_room_ceiling.lap("room_ceiling:1378")
						_meshes[key] = painted
					LapSpy_room_ceiling.lap("room_ceiling:1379")
					return painted
				LapSpy_room_ceiling.lap("room_ceiling:1380")
				build_dome(surface, plan, uv)
			elif bool(plan.get("painted", false)):
				LapSpy_room_ceiling.lap("room_ceiling:1382")
				var stone := SurfaceTool.new()
				LapSpy_room_ceiling.lap("room_ceiling:1383")
				stone.begin(Mesh.PRIMITIVE_TRIANGLES)
				LapSpy_room_ceiling.lap("room_ceiling:1384")
				build_vault(surface, plan, uv, stone)
				LapSpy_room_ceiling.lap("room_ceiling:1385")
				add_skirts(stone, plan, uv)
				LapSpy_room_ceiling.lap("room_ceiling:1386")
				var painted: ArrayMesh = GpuReadback.made(surface)
				LapSpy_room_ceiling.lap("room_ceiling:1387")
				GpuReadback.made(stone, painted)
				LapSpy_room_ceiling.lap("room_ceiling:1388")
				if not hole.has_area():
					LapSpy_room_ceiling.lap("room_ceiling:1389")
					_meshes[key] = painted
				LapSpy_room_ceiling.lap("room_ceiling:1390")
				return painted
			else:
				LapSpy_room_ceiling.lap("room_ceiling:1392")
				build_vault(surface, plan, uv)
		_:
			LapSpy_room_ceiling.lap("room_ceiling:1394")
			build_timber(surface, plan)
	LapSpy_room_ceiling.lap("room_ceiling:1395")
	add_skirts(surface, plan, uv)
	LapSpy_room_ceiling.lap("room_ceiling:1396")
	if plan.has("grade"):
		LapSpy_room_ceiling.lap("room_ceiling:1397")
		GradedHall.build(surface, plan, uv)
	LapSpy_room_ceiling.lap("room_ceiling:1398")
	var mesh: ArrayMesh = GpuReadback.made(surface)
	LapSpy_room_ceiling.lap("room_ceiling:1399")
	if not hole.has_area():
		LapSpy_room_ceiling.lap("room_ceiling:1400")
		_meshes[key] = mesh
	LapSpy_room_ceiling.lap("room_ceiling:1401")
	return mesh

const MURALS: JSON = preload("res://data/props/murals.json")

const ART_SHADER: Shader = preload("res://src/runtime/world/shaders/ceiling_art.gdshader")

static func ceiling_art(view: MapRoomView, catalogue: MapCatalogue, plan: Dictionary) -> Material:
	LapSpy_room_ceiling.lap("room_ceiling:1408")
	var picture: String = ceiling_picture(view, catalogue, bool(plan.get("unseen", false)))
	LapSpy_room_ceiling.lap("room_ceiling:1409")
	if picture.is_empty():
		LapSpy_room_ceiling.lap("room_ceiling:1410")
		return null
	LapSpy_room_ceiling.lap("room_ceiling:1411")
	return art_material(load(picture), not repeats(catalogue, view.id), bool(plan.get("domed", false)))

static func art_material(art: Texture2D, once: bool, domed: bool = false) -> ShaderMaterial:
	LapSpy_room_ceiling.lap("room_ceiling:1414")
	return MaterialLibrary.shaded_with(ART_SHADER, {"art": art, "tile": Grid.SIZE, "once": once, "domed": domed})

static func warm_drawn() -> Array[Dictionary]:
	LapSpy_room_ceiling.lap("room_ceiling:1417")
	var surface := SurfaceTool.new()
	LapSpy_room_ceiling.lap("room_ceiling:1418")
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_room_ceiling.lap("room_ceiling:1419")
	quad(surface, Vector3.ZERO, Vector3.RIGHT, Vector3(1.0, 0.0, 1.0), Vector3.BACK, Vector3.DOWN, Color.WHITE, Vector2.ZERO)
	LapSpy_room_ceiling.lap("room_ceiling:1420")
	var ceiling := MeshInstance3D.new()
	LapSpy_room_ceiling.lap("room_ceiling:1421")
	ceiling.mesh = GpuReadback.made(surface)
	LapSpy_room_ceiling.lap("room_ceiling:1422")
	ceiling.material_override = art_material(null, true)
	LapSpy_room_ceiling.lap("room_ceiling:1423")
	var planks := MeshInstance3D.new()
	LapSpy_room_ceiling.lap("room_ceiling:1424")
	planks.mesh = ceiling.mesh
	LapSpy_room_ceiling.lap("room_ceiling:1425")
	planks.material_override = MaterialLibrary.shaded(PLANK_SHADER)
	LapSpy_room_ceiling.lap("room_ceiling:1426")
	var rock := MeshInstance3D.new()
	LapSpy_room_ceiling.lap("room_ceiling:1427")
	rock.mesh = ceiling.mesh
	LapSpy_room_ceiling.lap("room_ceiling:1428")
	rock.material_override = MaterialLibrary.shaded(RockMass.SHELL_SHADER)
	LapSpy_room_ceiling.lap("room_ceiling:1429")
	var drawn: Array[Dictionary] = [{"piece": ceiling}, {"piece": planks}, {"piece": rock}]
	LapSpy_room_ceiling.lap("room_ceiling:1430")
	for lost: Material in [CaveLight.lost_ceiling(), CaveLight.lost_toned(), CaveLight.lost_face(), CaveLight.lost_veil()]:
		LapSpy_room_ceiling.lap("room_ceiling:1431")
		var lost_piece := MeshInstance3D.new()
		LapSpy_room_ceiling.lap("room_ceiling:1432")
		lost_piece.mesh = ceiling.mesh
		LapSpy_room_ceiling.lap("room_ceiling:1433")
		lost_piece.material_override = lost
		LapSpy_room_ceiling.lap("room_ceiling:1434")
		drawn.append({"piece": lost_piece})
	LapSpy_room_ceiling.lap("room_ceiling:1435")
	return drawn

static func ceiling_entry(catalogue: MapCatalogue, id: String) -> Variant:
	LapSpy_room_ceiling.lap("room_ceiling:1438")
	return ((MURALS.data as Dictionary).get("ceilings", {}) as Dictionary).get(OverlayKeys.stable_key(catalogue, id))

static func repeats(catalogue: MapCatalogue, id: String) -> bool:
	LapSpy_room_ceiling.lap("room_ceiling:1441")
	var entry: Variant = ceiling_entry(catalogue, id)
	LapSpy_room_ceiling.lap("room_ceiling:1442")
	return entry is Dictionary and bool((entry as Dictionary).get("repeat", false))

static func ceiling_picture(view: MapRoomView, catalogue: MapCatalogue, unseen: bool) -> String:
	LapSpy_room_ceiling.lap("room_ceiling:1445")
	if catalogue == null or not catalogue.room_table.has(view.id) or unseen:
		LapSpy_room_ceiling.lap("room_ceiling:1446")
		return ""
	LapSpy_room_ceiling.lap("room_ceiling:1447")
	var entry: Variant = ceiling_entry(catalogue, view.id)
	LapSpy_room_ceiling.lap("room_ceiling:1448")
	var picture: String = str((entry as Dictionary).get("picture", "")) if entry is Dictionary else str(view.get_meta("ceiling_mural", ""))
	LapSpy_room_ceiling.lap("room_ceiling:1449")
	return picture if not picture.is_empty() and ResourceLoader.exists(picture) else ""

static func material_for(view: MapRoomView, plan: Dictionary) -> Material:
	LapSpy_room_ceiling.lap("room_ceiling:1452")
	var kind: String = str(plan["kind"])
	LapSpy_room_ceiling.lap("room_ceiling:1453")
	if bool(plan.get("unseen", false)):
		LapSpy_room_ceiling.lap("room_ceiling:1454")
		return CaveLight.lost_ceiling() if (plan["hole"] as Rect2).has_area() else CaveLight.lost_toned()
	LapSpy_room_ceiling.lap("room_ceiling:1455")
	if kind == TIMBER:
		LapSpy_room_ceiling.lap("room_ceiling:1456")
		var made: String = look_material(str(plan.get("look", "")))
		LapSpy_room_ceiling.lap("room_ceiling:1457")
		var layer := HouseScans.material_layer(made if not made.is_empty() else "timber")
		LapSpy_room_ceiling.lap("room_ceiling:1458")
		if layer >= 0:
			LapSpy_room_ceiling.lap("room_ceiling:1459")
			var grain := HouseScans.albedo_atlas()
			LapSpy_room_ceiling.lap("room_ceiling:1460")
			if grain != null:
				LapSpy_room_ceiling.lap("room_ceiling:1461")
				return MaterialLibrary.shaded_with(PLANK_SHADER, {"grain":grain, "layer":float(layer), "tint":view.kit_tint.lerp(Color.WHITE, 0.6)})
	LapSpy_room_ceiling.lap("room_ceiling:1462")
	if kind != TIMBER and not str(plan.get("picture", "")).is_empty():
		LapSpy_room_ceiling.lap("room_ceiling:1463")
		var scan: Dictionary = HouseScans.scan_values(str(plan["picture"]))
		LapSpy_room_ceiling.lap("room_ceiling:1464")
		if not scan.is_empty():
			LapSpy_room_ceiling.lap("room_ceiling:1465")
			return MaterialLibrary.shaded_with(PLANK_SHADER, {"grain": scan["albedo_height"], "normals": scan["normal_rough"], "layer": scan["layer"],
				"metres": scan["metres"], "rough": scan["rough"], "bump": scan["bump"], "coat": picture_coat(str(plan["picture"])), "tint": picture_tint(view, str(plan["family"]), str(plan["picture"]))})
	LapSpy_room_ceiling.lap("room_ceiling:1467")
	if kind != TIMBER and WallKits.own_colour(view.wall_kit) and WallKits.base(view.wall_kit) == str(plan["family"]):
		LapSpy_room_ceiling.lap("room_ceiling:1468")
		return Palette.shade(null, view.wall_rock(str(plan["family"])), 0.0, 0.0, Palette.DETAIL_ROCK)
	LapSpy_room_ceiling.lap("room_ceiling:1469")
	if kind != TIMBER:
		LapSpy_room_ceiling.lap("room_ceiling:1470")
		var wall: Mesh = CaveKit.mesh("wall", str(plan["family"]))
		LapSpy_room_ceiling.lap("room_ceiling:1471")
		if wall != null:
			LapSpy_room_ceiling.lap("room_ceiling:1472")
			return view.kit_material(wall)
	LapSpy_room_ceiling.lap("room_ceiling:1473")
	var base: Color = Color.WHITE
	LapSpy_room_ceiling.lap("room_ceiling:1474")
	if ROCKY.has(kind):
		LapSpy_room_ceiling.lap("room_ceiling:1475")
		base = PLAIN_ROCK
	elif kind != TIMBER:
		LapSpy_room_ceiling.lap("room_ceiling:1477")
		base = PLAIN_STONE
	LapSpy_room_ceiling.lap("room_ceiling:1478")
	return MaterialLibrary.standard(base * view.kit_tint.lerp(Color.WHITE, 0.6), 1.0, MaterialLibrary.VERTEX_COLOURS)

static func swatch(family: String, kit: String = "") -> Vector2:
	LapSpy_room_ceiling.lap("room_ceiling:1481")
	var held := family + "|" + kit
	LapSpy_room_ceiling.lap("room_ceiling:1482")
	if _swatches.has(held):
		LapSpy_room_ceiling.lap("room_ceiling:1483")
		return _swatches[held]
	LapSpy_room_ceiling.lap("room_ceiling:1484")
	var found := Vector2(0.5, 0.5)
	LapSpy_room_ceiling.lap("room_ceiling:1485")
	var wall: Mesh = CaveKit.mesh("wall", family, kit)
	LapSpy_room_ceiling.lap("room_ceiling:1486")
	if wall != null and wall.get_surface_count() > 0:
		LapSpy_room_ceiling.lap("room_ceiling:1487")
		var arrays: Array = GpuReadback.arrays(wall, 0)
		LapSpy_room_ceiling.lap("room_ceiling:1488")
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		LapSpy_room_ceiling.lap("room_ceiling:1489")
		var uvs: Variant = arrays[Mesh.ARRAY_TEX_UV]
		LapSpy_room_ceiling.lap("room_ceiling:1490")
		var indices: Variant = arrays[Mesh.ARRAY_INDEX]
		LapSpy_room_ceiling.lap("room_ceiling:1491")
		if uvs is PackedVector2Array and not (uvs as PackedVector2Array).is_empty():
			LapSpy_room_ceiling.lap("room_ceiling:1492")
			var order: PackedInt32Array = indices if indices is PackedInt32Array else PackedInt32Array(range(points.size()))
			LapSpy_room_ceiling.lap("room_ceiling:1493")
			var weight: Dictionary[Vector2, float] = {}
			LapSpy_room_ceiling.lap("room_ceiling:1494")
			for t: int in range(0, order.size() - 2, 3):
				LapSpy_room_ceiling.lap("room_ceiling:1495")
				var a: Vector3 = points[order[t]]
				LapSpy_room_ceiling.lap("room_ceiling:1496")
				var area: float = (points[order[t + 1]] - a).cross(points[order[t + 2]] - a).length()
				LapSpy_room_ceiling.lap("room_ceiling:1497")
				var at: Vector2 = ((uvs as PackedVector2Array)[order[t]] * 64.0).floor() / 64.0 + Vector2(0.5, 0.5) / 64.0
				LapSpy_room_ceiling.lap("room_ceiling:1498")
				weight[at] = float(weight.get(at, 0.0)) + area
			LapSpy_room_ceiling.lap("room_ceiling:1499")
			var best: float = -1.0
			LapSpy_room_ceiling.lap("room_ceiling:1500")
			for at: Vector2 in weight:
				LapSpy_room_ceiling.lap("room_ceiling:1501")
				if weight[at] > best:
					LapSpy_room_ceiling.lap("room_ceiling:1502")
					best = weight[at]
					LapSpy_room_ceiling.lap("room_ceiling:1503")
					found = at
	LapSpy_room_ceiling.lap("room_ceiling:1504")
	_swatches[held] = found
	LapSpy_room_ceiling.lap("room_ceiling:1505")
	return found

static func triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, toward: Vector3,
		colour: Color, uv: Vector2) -> void:
	LapSpy_room_ceiling.lap("room_ceiling:1509")
	var normal: Vector3 = (b - a).cross(c - a)
	LapSpy_room_ceiling.lap("room_ceiling:1510")
	if turned_away(a, b, c, toward):
		LapSpy_room_ceiling.lap("room_ceiling:1511")
		var swap: Vector3 = b
		LapSpy_room_ceiling.lap("room_ceiling:1512")
		b = c
		LapSpy_room_ceiling.lap("room_ceiling:1513")
		c = swap
		LapSpy_room_ceiling.lap("room_ceiling:1514")
		normal = -normal
	LapSpy_room_ceiling.lap("room_ceiling:1515")
	surface.set_normal(-normal.normalized())
	LapSpy_room_ceiling.lap("room_ceiling:1516")
	surface.set_color(colour)
	LapSpy_room_ceiling.lap("room_ceiling:1517")
	surface.set_uv(uv)
	LapSpy_room_ceiling.lap("room_ceiling:1518")
	surface.add_vertex(a)
	LapSpy_room_ceiling.lap("room_ceiling:1519")
	surface.add_vertex(b)
	LapSpy_room_ceiling.lap("room_ceiling:1520")
	surface.add_vertex(c)

static func turned_away(a: Vector3, b: Vector3, c: Vector3, toward: Vector3) -> bool:
	LapSpy_room_ceiling.lap("room_ceiling:1523")
	return (b - a).cross(c - a).dot(toward) > 0.0

static func quad(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3,
		toward: Vector3, colour: Color, uv: Vector2) -> void:
	LapSpy_room_ceiling.lap("room_ceiling:1527")
	triangle(surface, a, b, c, toward, colour, uv)
	LapSpy_room_ceiling.lap("room_ceiling:1528")
	triangle(surface, a, c, d, toward, colour, uv)

static func crag(surface: SurfaceTool, ends: Array[Vector3], bottom: float, top: float, uv: Vector2, seed: int) -> void:
	LapSpy_room_ceiling.lap("room_ceiling:1531")
	var inward := -ends[2]
	LapSpy_room_ceiling.lap("room_ceiling:1532")
	var tangent := (ends[1] - ends[0]).normalized()
	LapSpy_room_ceiling.lap("room_ceiling:1533")
	var width := ends[0].distance_to(ends[1])
	LapSpy_room_ceiling.lap("room_ceiling:1534")
	var bays := clampi(ceili(width / 1.2), 3, 16)
	LapSpy_room_ceiling.lap("room_ceiling:1535")
	var levels := clampi(ceili((top - bottom) / 1.35), 3, 12)
	LapSpy_room_ceiling.lap("room_ceiling:1536")
	var shift := minf(0.38, width / bays * 0.3)
	LapSpy_room_ceiling.lap("room_ceiling:1537")
	var heave := minf(0.34, (top - bottom) / levels * 0.3)
	LapSpy_room_ceiling.lap("room_ceiling:1538")
	var last: Array[Vector3] = []
	LapSpy_room_ceiling.lap("room_ceiling:1539")
	for row: int in levels + 1:
		LapSpy_room_ceiling.lap("room_ceiling:1540")
		var points: Array[Vector3] = []
		LapSpy_room_ceiling.lap("room_ceiling:1541")
		var rise := float(row) / levels
		LapSpy_room_ceiling.lap("room_ceiling:1542")
		for i: int in bays + 1:
			LapSpy_room_ceiling.lap("room_ceiling:1543")
			var ridge := lattice(seed, i, 0)
			LapSpy_room_ceiling.lap("room_ceiling:1544")
			var foot := maxf(0.0, bottom - 0.55 - 0.4 * ridge)
			LapSpy_room_ceiling.lap("room_ceiling:1545")
			var point := ends[0].lerp(ends[1], float(i) / bays) + Vector3.UP * lerpf(foot, top, rise)
			LapSpy_room_ceiling.lap("room_ceiling:1546")
			if row > 0 and row < levels and i > 0 and i < bays:
				LapSpy_room_ceiling.lap("room_ceiling:1547")
				var variation := lattice(seed, i, row)
				LapSpy_room_ceiling.lap("room_ceiling:1548")
				var depth := (0.78 + 0.48 * ridge + 0.25 * variation) * sin(PI * rise)
				LapSpy_room_ceiling.lap("room_ceiling:1549")
				point += inward * depth + tangent * variation * shift + Vector3.UP * lattice(seed + 1, i, row) * heave
			LapSpy_room_ceiling.lap("room_ceiling:1550")
			points.append(point)
			LapSpy_room_ceiling.lap("room_ceiling:1551")
			if row > 0 and i > 0:
				LapSpy_room_ceiling.lap("room_ceiling:1552")
				var tone := Color(0.62, 0.7, 0.82) * (0.95 + 0.17 * lattice(seed + 2, i, row))
				LapSpy_room_ceiling.lap("room_ceiling:1553")
				tone.a = 1.0
				LapSpy_room_ceiling.lap("room_ceiling:1554")
				triangle(surface, last[i - 1], last[i], point, inward, tone, uv)
				LapSpy_room_ceiling.lap("room_ceiling:1555")
				triangle(surface, last[i - 1], point, points[i - 1], inward, tone.darkened(0.09), uv)
		LapSpy_room_ceiling.lap("room_ceiling:1556")
		last = points

static func add_skirts(surface: SurfaceTool, plan: Dictionary, uv: Vector2) -> void:
	LapSpy_room_ceiling.lap("room_ceiling:1559")
	var skirts: Array = plan.get("skirts", [])
	LapSpy_room_ceiling.lap("room_ceiling:1560")
	if skirts.is_empty():
		LapSpy_room_ceiling.lap("room_ceiling:1561")
		return
	LapSpy_room_ceiling.lap("room_ceiling:1562")
	var kind: String = str(plan["kind"])
	LapSpy_room_ceiling.lap("room_ceiling:1563")
	var base_top: float = float(plan["edge"]) - (DROOP if kind == ROCK else 0.0) + 0.05
	LapSpy_room_ceiling.lap("room_ceiling:1564")
	var tops: Array = plan.get("tops", [])
	LapSpy_room_ceiling.lap("room_ceiling:1565")
	var runs: Array = plan.get("run_skirts", [])
	LapSpy_room_ceiling.lap("room_ceiling:1566")
	var walls: Array = plan.get("room_sides", [])
	LapSpy_room_ceiling.lap("room_ceiling:1567")
	for side: int in range(mini(4, skirts.size())):
		LapSpy_room_ceiling.lap("room_ceiling:1568")
		var top: float = maxf(base_top, float(tops[side]) + 0.05) if side < tops.size() else base_top
		LapSpy_room_ceiling.lap("room_ceiling:1569")
		var whole: float = float(skirts[side])
		LapSpy_room_ceiling.lap("room_ceiling:1570")
		var rocky := TypedRead.flag(plan, "crags") and not TypedRead.flag(plan, "unseen")
		LapSpy_room_ceiling.lap("room_ceiling:1571")
		var seed := TypedRead.int_of(plan, "variant") * 7919 + side
		LapSpy_room_ceiling.lap("room_ceiling:1572")
		if whole >= 0.0 and whole < top:
			LapSpy_room_ceiling.lap("room_ceiling:1573")
			var solid := side_of(plan, posmod(side + int(plan["turn"]), 4)) == WALL
			LapSpy_room_ceiling.lap("room_ceiling:1574")
			if rocky and solid and top - whole > 1.5:
				LapSpy_room_ceiling.lap("room_ceiling:1575")
				crag(surface, side_ends(plan, side), whole, top, uv, seed)
			else:
				LapSpy_room_ceiling.lap("room_ceiling:1577")
				add_skirt(surface, plan, side_ends(plan, side), whole, top, uv)
		elif str(plan.get("family", "")) == "worked" and side < walls.size() and str(walls[side]) == WALL:
			LapSpy_room_ceiling.lap("room_ceiling:1579")
			add_skirt(surface, plan, side_ends(plan, side), float(plan["edge"]) - LIP, top, uv)
		LapSpy_room_ceiling.lap("room_ceiling:1580")
		var side_runs: Array = runs[side] if side < runs.size() else []
		LapSpy_room_ceiling.lap("room_ceiling:1581")
		if not side_runs.is_empty() and TypedRead.flag(plan, "dwarven") and not TypedRead.flag(plan, "brackets_only"):
			LapSpy_room_ceiling.lap("room_ceiling:1582")
			var seams: Array = plan.get("seam_skirts", [])
			LapSpy_room_ceiling.lap("room_ceiling:1583")
			var head := float(seams[side]) if side < seams.size() and float(seams[side]) >= 0.0 else whole
			LapSpy_room_ceiling.lap("room_ceiling:1584")
			DwarvenHall.landing_arch(surface, side_ends(plan, side), side_runs, minf(head, top), uv)
		LapSpy_room_ceiling.lap("room_ceiling:1585")
		for run: Vector3 in side_runs:
			LapSpy_room_ceiling.lap("room_ceiling:1586")
			if run.z >= top:
				LapSpy_room_ceiling.lap("room_ceiling:1587")
				continue
			LapSpy_room_ceiling.lap("room_ceiling:1588")
			var ends: Array[Vector3] = side_ends(plan, side)
			LapSpy_room_ceiling.lap("room_ceiling:1589")
			var along: Vector3 = (ends[1] - ends[0]) / Grid.SIZE
			LapSpy_room_ceiling.lap("room_ceiling:1590")
			var middle: Vector3 = (ends[0] + ends[1]) * 0.5
			LapSpy_room_ceiling.lap("room_ceiling:1591")
			var section: Array[Vector3] = [middle + along * run.x, middle + along * run.y, ends[2]]
			LapSpy_room_ceiling.lap("room_ceiling:1592")
			if run.z < 0.0 and TypedRead.flag(plan, "dwarven"):
				LapSpy_room_ceiling.lap("room_ceiling:1593")
				DwarvenHall.return_wall(surface, section, run.z, top, DwarvenHall.return_depth(return_stretch(plan, side)))
			elif rocky and whole < 0.0 and top - run.z > 1.5 and run.y - run.x > 2.4:
				LapSpy_room_ceiling.lap("room_ceiling:1595")
				crag(surface, section, run.z, top, uv, seed + roundi(run.x * 100))
			else:
				LapSpy_room_ceiling.lap("room_ceiling:1597")
				add_skirt(surface, plan, section, run.z, top, uv)

static func return_stretch(plan: Dictionary, side: int) -> float:
	LapSpy_room_ceiling.lap("room_ceiling:1600")
	var stretch: Vector2 = plan.get("stretch", Vector2.ONE)
	LapSpy_room_ceiling.lap("room_ceiling:1601")
	return stretch.x if side % 2 == 0 else stretch.y

static func add_skirt(surface: SurfaceTool, plan: Dictionary, ends: Array[Vector3], bottom: float, top: float, uv: Vector2) -> void:
	LapSpy_room_ceiling.lap("room_ceiling:1604")
	var kind: String = str(plan["kind"])
	LapSpy_room_ceiling.lap("room_ceiling:1605")
	var colour: Color = plan.get("beam", BEAM) if kind == TIMBER else Color(0.8, 0.8, 0.8)
	LapSpy_room_ceiling.lap("room_ceiling:1606")
	var tex: Vector2 = Vector2.ZERO if kind == TIMBER else uv
	LapSpy_room_ceiling.lap("room_ceiling:1607")
	var a: Vector3 = ends[0]
	LapSpy_room_ceiling.lap("room_ceiling:1608")
	var b: Vector3 = ends[1]
	LapSpy_room_ceiling.lap("room_ceiling:1609")
	var normal: Vector3 = ends[2]
	LapSpy_room_ceiling.lap("room_ceiling:1610")
	if bool(plan.get("unseen", false)):
		LapSpy_room_ceiling.lap("room_ceiling:1611")
		var mid: float = minf(bottom + 2.0, lerpf(bottom, top, 0.5))
		LapSpy_room_ceiling.lap("room_ceiling:1612")
		toned_quad(surface, b + Vector3.UP * bottom, a + Vector3.UP * bottom, a + Vector3.UP * mid, b + Vector3.UP * mid,
			CaveLight.lost_tone(1.0), CaveLight.lost_tone(0.0), tex)
		LapSpy_room_ceiling.lap("room_ceiling:1614")
		quad(surface, a + Vector3.UP * mid, b + Vector3.UP * mid, b + Vector3.UP * top, a + Vector3.UP * top, -normal,
			CaveLight.lost_tone(0.0), tex)
		LapSpy_room_ceiling.lap("room_ceiling:1616")
		return
	LapSpy_room_ceiling.lap("room_ceiling:1617")
	quad(surface, a + Vector3.UP * bottom, b + Vector3.UP * bottom, b + Vector3.UP * top,
		a + Vector3.UP * top, -normal, colour, tex)
	LapSpy_room_ceiling.lap("room_ceiling:1619")
	if bool(plan.get("painted", false)) and top - bottom > CORNICE_FROM:
		LapSpy_room_ceiling.lap("room_ceiling:1620")
		add_ledge(surface, a, b, normal, bottom, 0.22, 0.3, colour.darkened(0.28), tex)
		LapSpy_room_ceiling.lap("room_ceiling:1621")
		add_ledge(surface, a, b, normal, top - 0.32, 0.32, 0.26, colour.darkened(0.28), tex)

static func side_ends(plan: Dictionary, side: int) -> Array[Vector3]:
	LapSpy_room_ceiling.lap("room_ceiling:1624")
	var half: float = Grid.SIZE / 2.0
	LapSpy_room_ceiling.lap("room_ceiling:1625")
	var normal: Vector3 = (Basis(Vector3.UP, -float(plan["turn"]) * PI / 2.0) * NORMALS[side]).round()
	LapSpy_room_ceiling.lap("room_ceiling:1626")
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	LapSpy_room_ceiling.lap("room_ceiling:1627")
	var plane: Vector3 = normal * (half - float(plan.get("inset", SIDE_INSET)))
	LapSpy_room_ceiling.lap("room_ceiling:1628")
	return [plane - tangent * half, plane + tangent * half, normal]

static func seam_face(plan: Dictionary, caves: Array[String] = []) -> ArrayMesh:
	LapSpy_room_ceiling.lap("room_ceiling:1631")
	var bottoms: Array = plan.get("seam_skirts", [])
	LapSpy_room_ceiling.lap("room_ceiling:1632")
	if bottoms.all(func(bottom: float) -> bool: return bottom < 0.0):
		LapSpy_room_ceiling.lap("room_ceiling:1633")
		return null
	LapSpy_room_ceiling.lap("room_ceiling:1634")
	var unseen: bool = bool(plan.get("unseen", false))
	LapSpy_room_ceiling.lap("room_ceiling:1635")
	var closed: Dictionary = plan.duplicate()
	LapSpy_room_ceiling.lap("room_ceiling:1636")
	closed.erase("run_skirts")
	LapSpy_room_ceiling.lap("room_ceiling:1637")
	closed.erase("room_sides")
	LapSpy_room_ceiling.lap("room_ceiling:1638")
	closed["skirts"] = bottoms.map(func(bottom: float) -> float: return minf(bottom, standard_edge()) if unseen else bottom)
	LapSpy_room_ceiling.lap("room_ceiling:1639")
	if unseen:
		LapSpy_room_ceiling.lap("room_ceiling:1640")
		closed["inset"] = SEAM_DARK_INSET
	LapSpy_room_ceiling.lap("room_ceiling:1641")
	var uv: Vector2 = swatch(str(plan["family"]))
	LapSpy_room_ceiling.lap("room_ceiling:1642")
	var surface := SurfaceTool.new()
	LapSpy_room_ceiling.lap("room_ceiling:1643")
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_room_ceiling.lap("room_ceiling:1644")
	add_skirts(surface, closed, uv)
	LapSpy_room_ceiling.lap("room_ceiling:1645")
	for side: int in range(bottoms.size() if unseen else 0):
		LapSpy_room_ceiling.lap("room_ceiling:1646")
		var from: float = float(closed["skirts"][side])
		LapSpy_room_ceiling.lap("room_ceiling:1647")
		if from < 0.0:
			LapSpy_room_ceiling.lap("room_ceiling:1648")
			continue
		LapSpy_room_ceiling.lap("room_ceiling:1649")
		var front: Array[Vector3] = side_ends(closed, side)
		LapSpy_room_ceiling.lap("room_ceiling:1650")
		var back: Array[Vector3] = side_ends(plan, side)
		LapSpy_room_ceiling.lap("room_ceiling:1651")
		quad(surface, front[0] + Vector3.UP * from, front[1] + Vector3.UP * from, back[1] + Vector3.UP * from, back[0] + Vector3.UP * from,
			Vector3.DOWN, CaveLight.BACKDROP, uv)
	LapSpy_room_ceiling.lap("room_ceiling:1653")
	var face: ArrayMesh = GpuReadback.made(surface)
	LapSpy_room_ceiling.lap("room_ceiling:1654")
	var proud: Dictionary = plan.duplicate()
	LapSpy_room_ceiling.lap("room_ceiling:1655")
	proud["inset"] = -SIDE_INSET
	LapSpy_room_ceiling.lap("room_ceiling:1656")
	for side: int in range(bottoms.size()):
		LapSpy_room_ceiling.lap("room_ceiling:1657")
		var bottom: float = float(bottoms[side])
		LapSpy_room_ceiling.lap("room_ceiling:1658")
		var high: float = float(plan["seam_roofs"][side])
		LapSpy_room_ceiling.lap("room_ceiling:1659")
		if bottom < 0.0 or high <= bottom or is_equal_approx(high, bottom):
			LapSpy_room_ceiling.lap("room_ceiling:1660")
			continue
		LapSpy_room_ceiling.lap("room_ceiling:1661")
		var ends: Array[Vector3] = side_ends(proud, side)
		LapSpy_room_ceiling.lap("room_ceiling:1662")
		var past: Vector3 = (ends[1] - ends[0]).normalized() * SIDE_INSET
		LapSpy_room_ceiling.lap("room_ceiling:1663")
		var from: Vector3 = ends[0] - past
		LapSpy_room_ceiling.lap("room_ceiling:1664")
		var to: Vector3 = ends[1] + past
		LapSpy_room_ceiling.lap("room_ceiling:1665")
		var rock := SurfaceTool.new()
		LapSpy_room_ceiling.lap("room_ceiling:1666")
		rock.begin(Mesh.PRIMITIVE_TRIANGLES)
		LapSpy_room_ceiling.lap("room_ceiling:1667")
		quad(rock, from + Vector3.UP * bottom, to + Vector3.UP * bottom, to + Vector3.UP * high, from + Vector3.UP * high,
			ends[2], Color.WHITE, uv)
		LapSpy_room_ceiling.lap("room_ceiling:1669")
		GpuReadback.made(rock, face)
		LapSpy_room_ceiling.lap("room_ceiling:1670")
		caves.append(str(plan["seam_across"][side]))
	LapSpy_room_ceiling.lap("room_ceiling:1671")
	return face if face.get_surface_count() > 0 else null

const CORNICE_FROM: float = 1.2

static func add_ledge(surface: SurfaceTool, a: Vector3, b: Vector3, normal: Vector3, y: float, depth: float,
		height: float, colour: Color, tex: Vector2) -> void:
	LapSpy_room_ceiling.lap("room_ceiling:1677")
	var inward: Vector3 = -normal * depth
	LapSpy_room_ceiling.lap("room_ceiling:1678")
	var low: Vector3 = Vector3.UP * y
	LapSpy_room_ceiling.lap("room_ceiling:1679")
	var high: Vector3 = Vector3.UP * (y + height)
	LapSpy_room_ceiling.lap("room_ceiling:1680")
	quad(surface, a + inward + low, b + inward + low, b + inward + high, a + inward + high, -normal, colour, tex)
	LapSpy_room_ceiling.lap("room_ceiling:1681")
	quad(surface, a + high, b + high, b + inward + high, a + inward + high, Vector3.UP, colour.lightened(0.08), tex)
	LapSpy_room_ceiling.lap("room_ceiling:1682")
	quad(surface, a + low, b + low, b + inward + low, a + inward + low, Vector3.DOWN, colour.darkened(0.2), tex)

static func lattice(seed: int, x: int, z: int) -> float:
	LapSpy_room_ceiling.lap("room_ceiling:1685")
	return float(posmod(hash(Vector3i(seed, x, z)), 20001)) / 10000.0 - 1.0

static func noise(seed: int, x: float, z: float, cell: float) -> float:
	LapSpy_room_ceiling.lap("room_ceiling:1688")
	var fx: float = x / cell
	LapSpy_room_ceiling.lap("room_ceiling:1689")
	var fz: float = z / cell
	LapSpy_room_ceiling.lap("room_ceiling:1690")
	var ix: int = floori(fx)
	LapSpy_room_ceiling.lap("room_ceiling:1691")
	var iz: int = floori(fz)
	LapSpy_room_ceiling.lap("room_ceiling:1692")
	var tx: float = smoothstep(0.0, 1.0, fx - ix)
	LapSpy_room_ceiling.lap("room_ceiling:1693")
	var tz: float = smoothstep(0.0, 1.0, fz - iz)
	LapSpy_room_ceiling.lap("room_ceiling:1694")
	return lerpf(lerpf(lattice(seed, ix, iz), lattice(seed, ix + 1, iz), tx),
		lerpf(lattice(seed, ix, iz + 1), lattice(seed, ix + 1, iz + 1), tx), tz)

static func side_of(plan: Dictionary, side: int) -> String:
	LapSpy_room_ceiling.lap("room_ceiling:1698")
	var sides: Array = plan.get("sides", [])
	LapSpy_room_ceiling.lap("room_ceiling:1699")
	return str(sides[side]) if side < sides.size() else WALL

static func side_runs_on(plan: Dictionary, side: int) -> bool:
	LapSpy_room_ceiling.lap("room_ceiling:1702")
	var through: Array = plan.get("through", [])
	LapSpy_room_ceiling.lap("room_ceiling:1703")
	return side_of(plan, side) == OPEN and side < through.size() and bool(through[side])

static func hole_touches(hole: Rect2, side: int) -> bool:
	LapSpy_room_ceiling.lap("room_ceiling:1706")
	if not hole.has_area():
		LapSpy_room_ceiling.lap("room_ceiling:1707")
		return false
	LapSpy_room_ceiling.lap("room_ceiling:1708")
	var half: float = Grid.SIZE / 2.0
	LapSpy_room_ceiling.lap("room_ceiling:1709")
	match side:
		0: return hole.position.x <= -half + 0.01
		1: return hole.position.y <= -half + 0.01
		2: return hole.end.x >= half - 0.01
		_: return hole.end.y >= half - 0.01

static func side_spans(hole: Rect2, side: int) -> Array[Vector2]:
	LapSpy_room_ceiling.lap("room_ceiling:1716")
	var half: float = Grid.SIZE / 2.0
	LapSpy_room_ceiling.lap("room_ceiling:1717")
	if not hole_touches(hole, side):
		LapSpy_room_ceiling.lap("room_ceiling:1718")
		return [Vector2(-half, half)]
	LapSpy_room_ceiling.lap("room_ceiling:1719")
	var from: float = hole.position.y if side % 2 == 0 else hole.position.x
	LapSpy_room_ceiling.lap("room_ceiling:1720")
	var to: float = hole.end.y if side % 2 == 0 else hole.end.x
	LapSpy_room_ceiling.lap("room_ceiling:1721")
	var spans: Array[Vector2] = []
	LapSpy_room_ceiling.lap("room_ceiling:1722")
	if from > -half + 0.01:
		LapSpy_room_ceiling.lap("room_ceiling:1723")
		spans.append(Vector2(-half, from))
	LapSpy_room_ceiling.lap("room_ceiling:1724")
	if to < half - 0.01:
		LapSpy_room_ceiling.lap("room_ceiling:1725")
		spans.append(Vector2(to, half))
	LapSpy_room_ceiling.lap("room_ceiling:1726")
	return spans

static func on_side(side: int, along: float, height: float) -> Vector3:
	LapSpy_room_ceiling.lap("room_ceiling:1729")
	var half: float = Grid.SIZE / 2.0
	LapSpy_room_ceiling.lap("room_ceiling:1730")
	match side:
		0: return Vector3(-half, height, along)
		1: return Vector3(along, height, -half)
		2: return Vector3(half, height, along)
		_: return Vector3(along, height, half)

static func outside_of(x0: float, x1: float, z0: float, z1: float, hole: Rect2) -> Array[Rect2]:
	LapSpy_room_ceiling.lap("room_ceiling:1737")
	var whole := Rect2(x0, z0, x1 - x0, z1 - z0)
	LapSpy_room_ceiling.lap("room_ceiling:1738")
	if not hole.has_area() or not whole.intersects(hole):
		LapSpy_room_ceiling.lap("room_ceiling:1739")
		return [whole]
	LapSpy_room_ceiling.lap("room_ceiling:1740")
	var pieces: Array[Rect2] = []
	LapSpy_room_ceiling.lap("room_ceiling:1741")
	var hx0: float = maxf(hole.position.x, x0)
	LapSpy_room_ceiling.lap("room_ceiling:1742")
	var hx1: float = minf(hole.end.x, x1)
	LapSpy_room_ceiling.lap("room_ceiling:1743")
	var hz0: float = maxf(hole.position.y, z0)
	LapSpy_room_ceiling.lap("room_ceiling:1744")
	var hz1: float = minf(hole.end.y, z1)
	LapSpy_room_ceiling.lap("room_ceiling:1745")
	if hx0 > x0 + 0.001:
		LapSpy_room_ceiling.lap("room_ceiling:1746")
		pieces.append(Rect2(x0, z0, hx0 - x0, z1 - z0))
	LapSpy_room_ceiling.lap("room_ceiling:1747")
	if hx1 < x1 - 0.001:
		LapSpy_room_ceiling.lap("room_ceiling:1748")
		pieces.append(Rect2(hx1, z0, x1 - hx1, z1 - z0))
	LapSpy_room_ceiling.lap("room_ceiling:1749")
	if hz0 > z0 + 0.001:
		LapSpy_room_ceiling.lap("room_ceiling:1750")
		pieces.append(Rect2(hx0, z0, hx1 - hx0, hz0 - z0))
	LapSpy_room_ceiling.lap("room_ceiling:1751")
	if hz1 < z1 - 0.001:
		LapSpy_room_ceiling.lap("room_ceiling:1752")
		pieces.append(Rect2(hx0, hz1, hx1 - hx0, z1 - hz1))
	LapSpy_room_ceiling.lap("room_ceiling:1753")
	return pieces

static func left_out(plan: Dictionary) -> Array[Rect2]:
	LapSpy_room_ceiling.lap("room_ceiling:1756")
	var gaps: Array[Rect2] = [plan["hole"]]
	LapSpy_room_ceiling.lap("room_ceiling:1757")
	var half: float = Grid.SIZE / 2.0
	LapSpy_room_ceiling.lap("room_ceiling:1758")
	var row: float = Grid.SIZE / PLANKS
	LapSpy_room_ceiling.lap("room_ceiling:1759")
	var variant: int = int(plan["variant"]) % BUILT_VARIANTS
	LapSpy_room_ceiling.lap("room_ceiling:1760")
	var seed: int = variant * 7001 + 29
	LapSpy_room_ceiling.lap("room_ceiling:1761")
	match str(plan.get("roof", "")) if str(plan["kind"]) == TIMBER else "":
		HALF:
			LapSpy_room_ceiling.lap("room_ceiling:1763")
			for p: int in range(PLANKS):
				LapSpy_room_ceiling.lap("room_ceiling:1764")
				var broken: float = lattice(seed, p / 4, 0) * 1.1 + lattice(seed, p, 1) * 0.5
				LapSpy_room_ceiling.lap("room_ceiling:1765")
				var z: float = -half + p * row
				LapSpy_room_ceiling.lap("room_ceiling:1766")
				var side: int = int(plan.get("open_side", -1))
				LapSpy_room_ceiling.lap("room_ceiling:1767")
				if side < 0:
					LapSpy_room_ceiling.lap("room_ceiling:1768")
					gaps.append(Rect2(broken, z, half - broken, row) if variant == 0 else Rect2(-half, z, broken + half, row))
				else:
					LapSpy_room_ceiling.lap("room_ceiling:1770")
					gaps.append(turn_rect(side_gap(side, z, row, broken), -int(plan["turn"])))
		HOLED:
			LapSpy_room_ceiling.lap("room_ceiling:1772")
			for spot: Vector3i in HOLES[variant]:
				LapSpy_room_ceiling.lap("room_ceiling:1773")
				for p: int in range(spot.z):
					LapSpy_room_ceiling.lap("room_ceiling:1774")
					var reach: float = 1.8 if p > 0 and p < spot.z - 1 else 1.1
					LapSpy_room_ceiling.lap("room_ceiling:1775")
					var from: float = spot.x - reach + lattice(seed, spot.y + p, 2) * 0.5
					LapSpy_room_ceiling.lap("room_ceiling:1776")
					var to: float = spot.x + reach + lattice(seed, spot.y + p, 3) * 0.5
					LapSpy_room_ceiling.lap("room_ceiling:1777")
					gaps.append(Rect2(from, -half + (spot.y + p) * row, to - from, row))
	LapSpy_room_ceiling.lap("room_ceiling:1778")
	return gaps

static func side_gap(side: int, at: float, width: float, broken: float) -> Rect2:
	LapSpy_room_ceiling.lap("room_ceiling:1781")
	var half: float = Grid.SIZE / 2.0
	LapSpy_room_ceiling.lap("room_ceiling:1782")
	match side:
		0: return Rect2(-half, at, broken + half, width)
		1: return Rect2(at, -half, width, broken + half)
		2: return Rect2(broken, at, half - broken, width)
		_: return Rect2(at, broken, width, half - broken)

static func broken_stone(plan: Dictionary) -> bool:
	LapSpy_room_ceiling.lap("room_ceiling:1789")
	return (str(plan["kind"]) == VAULT or str(plan["kind"]) == HEWN) and str(plan.get("roof", "")) in [HALF, HOLED] \
			and not bool(plan.get("unseen", false))

static func broken_holes(plan: Dictionary) -> Array[Vector3]:
	LapSpy_room_ceiling.lap("room_ceiling:1793")
	var row: float = Grid.SIZE / PLANKS
	LapSpy_room_ceiling.lap("room_ceiling:1794")
	var holes: Array[Vector3] = []
	LapSpy_room_ceiling.lap("room_ceiling:1795")
	for spot: Vector3i in HOLES[int(plan["variant"]) % BUILT_VARIANTS]:
		LapSpy_room_ceiling.lap("room_ceiling:1796")
		holes.append(Vector3(spot.x, -Grid.SIZE / 2.0 + (spot.y + spot.z / 2.0) * row, 0.9 + 0.2 * spot.z))
	LapSpy_room_ceiling.lap("room_ceiling:1797")
	return holes

static func broken_gaps(plan: Dictionary) -> Array[PackedVector2Array]:
	LapSpy_room_ceiling.lap("room_ceiling:1800")
	return BrokenVault.gaps(str(plan["roof"]), int(plan["variant"]) % BUILT_VARIANTS, broken_holes(plan))

static func fallen_stones(plan: Dictionary) -> ArrayMesh:
	LapSpy_room_ceiling.lap("room_ceiling:1803")
	if not broken_stone(plan):
		LapSpy_room_ceiling.lap("room_ceiling:1804")
		return null
	LapSpy_room_ceiling.lap("room_ceiling:1805")
	var gone: Array[PackedVector2Array] = []
	LapSpy_room_ceiling.lap("room_ceiling:1806")
	if str(plan["roof"]) == HALF:
		LapSpy_room_ceiling.lap("room_ceiling:1807")
		gone = broken_gaps(plan)
	LapSpy_room_ceiling.lap("room_ceiling:1808")
	var spots: Array[Vector2] = BrokenVault.fallen_spots(str(plan["roof"]), gone, broken_holes(plan), plan["hole"])
	LapSpy_room_ceiling.lap("room_ceiling:1809")
	if spots.is_empty():
		LapSpy_room_ceiling.lap("room_ceiling:1810")
		return null
	LapSpy_room_ceiling.lap("room_ceiling:1811")
	var rng := RandomNumberGenerator.new()
	LapSpy_room_ceiling.lap("room_ceiling:1812")
	rng.seed = int(plan["variant"]) * 31 + 7
	LapSpy_room_ceiling.lap("room_ceiling:1813")
	var surface := SurfaceTool.new()
	LapSpy_room_ceiling.lap("room_ceiling:1814")
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_room_ceiling.lap("room_ceiling:1815")
	var unit: Array = Smial.unit_box()
	LapSpy_room_ceiling.lap("room_ceiling:1816")
	for spot: Vector2 in spots:
		LapSpy_room_ceiling.lap("room_ceiling:1817")
		for k: int in range(HEAP_STONES):
			LapSpy_room_ceiling.lap("room_ceiling:1818")
			var size := Vector3(rng.randf_range(BrokenVault.STONE.x, BrokenVault.STONE.y), rng.randf_range(0.3, 0.45), rng.randf_range(0.32, 0.48))
			LapSpy_room_ceiling.lap("room_ceiling:1819")
			var upper: bool = k >= HEAP_STONES - HEAP_UPPER
			LapSpy_room_ceiling.lap("room_ceiling:1820")
			var spread: float = 0.5 if upper else 1.3
			LapSpy_room_ceiling.lap("room_ceiling:1821")
			var at := Vector3(spot.x + rng.randf_range(-spread, spread), (0.45 if upper else 0.12) + size.y / 2.0,
				spot.y + rng.randf_range(-spread, spread))
			LapSpy_room_ceiling.lap("room_ceiling:1823")
			var lean := Basis(Vector3.UP, rng.randf_range(0.0, TAU)) * Basis(Vector3.RIGHT, rng.randf_range(-0.45, 0.45)) * \
				Basis(Vector3.BACK, rng.randf_range(-0.45, 0.45))
			LapSpy_room_ceiling.lap("room_ceiling:1825")
			Smial.add_box(surface, unit, size, Transform3D(lean, at), Color.WHITE * rng.randf_range(0.8, 0.98))
		LapSpy_room_ceiling.lap("room_ceiling:1826")
		TownModel.rubble(surface, Vector3(spot.x, 0.0, spot.y), 2.2, rng)
	LapSpy_room_ceiling.lap("room_ceiling:1827")
	return GpuReadback.made(surface)

const HEAP_STONES: int = 9
const HEAP_UPPER: int = 2

static func build_broken(soffit: SurfaceTool, faces: SurfaceTool, plan: Dictionary, uv: Vector2, mural: bool,
		gone: Array[PackedVector2Array]) -> void:
	LapSpy_room_ceiling.lap("room_ceiling:1834")
	var variant: int = int(plan["variant"]) % BUILT_VARIANTS
	LapSpy_room_ceiling.lap("room_ceiling:1835")
	var stones: Array[PackedVector2Array] = []
	LapSpy_room_ceiling.lap("room_ceiling:1836")
	if not mural:
		LapSpy_room_ceiling.lap("room_ceiling:1837")
		stones = BrokenVault.band(variant, gone)
	LapSpy_room_ceiling.lap("room_ceiling:1838")
	var domed: bool = bool(plan.get("domed", false))
	LapSpy_room_ceiling.lap("room_ceiling:1839")
	var half: float = Grid.SIZE / 2.0
	LapSpy_room_ceiling.lap("room_ceiling:1840")
	var seed: int = int(plan["variant"]) * 104729 + 3
	LapSpy_room_ceiling.lap("room_ceiling:1841")
	var whole: Color = Color(0.93, 0.93, 0.93) if domed and not mural else Color.WHITE
	LapSpy_room_ceiling.lap("room_ceiling:1842")
	var taken: Array[PackedVector2Array] = gone + stones
	LapSpy_room_ceiling.lap("room_ceiling:1843")
	var rows: Array[Array] = BrokenVault.by_row(variant, taken)
	LapSpy_room_ceiling.lap("room_ceiling:1844")
	var marks: PackedFloat32Array = BrokenVault.marks(variant)
	LapSpy_room_ceiling.lap("room_ceiling:1845")
	var heights: Array[Vector2] = []
	LapSpy_room_ceiling.lap("room_ceiling:1846")
	for row: int in range(BrokenVault.ROWS):
		LapSpy_room_ceiling.lap("room_ceiling:1847")
		heights.append(Vector2(vault_at(plan, Vector2(0.0, marks[row])), vault_at(plan, Vector2(0.0, marks[row + 1]))))
		LapSpy_room_ceiling.lap("room_ceiling:1848")
		var from := Vector2(-half, -half)
		LapSpy_room_ceiling.lap("room_ceiling:1849")
		for shape: PackedVector2Array in rows[row] + [BrokenVault.piece(marks[row], marks[row + 1], Vector2(half, half), Vector2(half, half))]:
			LapSpy_room_ceiling.lap("room_ceiling:1850")
			var to: Vector2 = BrokenVault.left_of(shape).max(from)
			LapSpy_room_ceiling.lap("room_ceiling:1851")
			if to.x - from.x > 0.001 or to.y - from.y > 0.001:
				LapSpy_room_ceiling.lap("room_ceiling:1852")
				vault_stone(soffit, plan, BrokenVault.piece(marks[row], marks[row + 1], from, to), Vector2(marks[row], marks[row + 1]),
					heights[row], 0.0, whole, uv, mural)
			LapSpy_room_ceiling.lap("room_ceiling:1854")
			from = from.max(BrokenVault.right_of(shape))
	LapSpy_room_ceiling.lap("room_ceiling:1855")
	for i: int in range(stones.size()):
		LapSpy_room_ceiling.lap("room_ceiling:1856")
		var stone: PackedVector2Array = stones[i]
		LapSpy_room_ceiling.lap("room_ceiling:1857")
		var shade: float = 0.84 + 0.16 * (lattice(seed, i, 3) * 0.5 + 0.5)
		LapSpy_room_ceiling.lap("room_ceiling:1858")
		var sink: float = 0.04 * (lattice(seed, i, 4) * 0.5 + 0.5)
		LapSpy_room_ceiling.lap("room_ceiling:1859")
		var row: int = marks.bsearch((stone[0].y + stone[3].y) / 2.0) - 1
		LapSpy_room_ceiling.lap("room_ceiling:1860")
		var span := Vector2(marks[row], marks[row + 1])
		LapSpy_room_ceiling.lap("room_ceiling:1861")
		vault_stone(soffit, plan, stone, span, heights[row], 0.0, BED, uv, false)
		LapSpy_room_ceiling.lap("room_ceiling:1862")
		var in_x := Vector2(STONE_JOINT, STONE_JOINT)
		LapSpy_room_ceiling.lap("room_ceiling:1863")
		var face: PackedVector2Array = BrokenVault.piece(stone[0].y + STONE_JOINT, stone[3].y - STONE_JOINT,
			BrokenVault.left_of(stone) + in_x, BrokenVault.right_of(stone) - in_x)
		LapSpy_room_ceiling.lap("room_ceiling:1865")
		vault_stone(soffit, plan, face, span, heights[row], -0.01 - sink, Color(shade, shade, shade), uv, false)
	LapSpy_room_ceiling.lap("room_ceiling:1866")
	break_faces(faces, plan, uv, gone)

const BED := Color(0.55, 0.55, 0.55)
const STONE_JOINT: float = 0.025

static func vault_stone(surface: SurfaceTool, plan: Dictionary, shape: PackedVector2Array, span: Vector2, heights: Vector2,
		lift: float, colour: Color, uv: Vector2, mural: bool) -> void:
	LapSpy_room_ceiling.lap("room_ceiling:1873")
	var domed: bool = bool(plan.get("domed", false))
	LapSpy_room_ceiling.lap("room_ceiling:1874")
	for part: PackedVector2Array in less_shaft(shape, plan["hole"]):
		LapSpy_room_ceiling.lap("room_ceiling:1875")
		var slices: int = maxi(ceili(BrokenVault.bounds(part).size.x), 1) if domed else 1
		LapSpy_room_ceiling.lap("room_ceiling:1876")
		for s: int in range(slices):
			LapSpy_room_ceiling.lap("room_ceiling:1877")
			var points: Array[Vector3] = []
			LapSpy_room_ceiling.lap("room_ceiling:1878")
			var uvs: Array[Vector2] = []
			LapSpy_room_ceiling.lap("room_ceiling:1879")
			for corner: int in range(4):
				LapSpy_room_ceiling.lap("room_ceiling:1880")
				var back: int = 0 if corner < 2 else 3
				LapSpy_room_ceiling.lap("room_ceiling:1881")
				var front: int = 1 if corner < 2 else 2
				LapSpy_room_ceiling.lap("room_ceiling:1882")
				var share: float = float(s + int(corner == 1 or corner == 2)) / slices
				LapSpy_room_ceiling.lap("room_ceiling:1883")
				var at: Vector2 = part[back].lerp(part[front], share)
				LapSpy_room_ceiling.lap("room_ceiling:1884")
				var height: float = vault_at(plan, at) if domed else lerpf(heights.x, heights.y, (at.y - span.x) / (span.y - span.x))
				LapSpy_room_ceiling.lap("room_ceiling:1885")
				points.append(Vector3(at.x, height + lift, at.y))
				LapSpy_room_ceiling.lap("room_ceiling:1886")
				uvs.append(dome_uv(plan, at.x, at.y) if domed and mural else uv)
			LapSpy_room_ceiling.lap("room_ceiling:1887")
			if domed:
				LapSpy_room_ceiling.lap("room_ceiling:1888")
				dome_quad(surface, points[0], points[1], points[2], points[3], uvs[0], uvs[1], uvs[2], uvs[3], colour)
			else:
				LapSpy_room_ceiling.lap("room_ceiling:1890")
				quad(surface, points[0], points[1], points[2], points[3], Vector3.DOWN, colour, uv)

static func less_shaft(shape: PackedVector2Array, hole: Rect2) -> Array[PackedVector2Array]:
	LapSpy_room_ceiling.lap("room_ceiling:1893")
	if not hole.has_area() or not BrokenVault.bounds(shape).intersects(hole):
		LapSpy_room_ceiling.lap("room_ceiling:1894")
		return [shape]
	LapSpy_room_ceiling.lap("room_ceiling:1895")
	var z0: float = shape[0].y
	LapSpy_room_ceiling.lap("room_ceiling:1896")
	var z1: float = shape[3].y
	LapSpy_room_ceiling.lap("room_ceiling:1897")
	var cuts: PackedFloat32Array = [z0]
	LapSpy_room_ceiling.lap("room_ceiling:1898")
	for z: float in [hole.position.y, hole.end.y]:
		LapSpy_room_ceiling.lap("room_ceiling:1899")
		if z > z0 + 0.001 and z < z1 - 0.001:
			LapSpy_room_ceiling.lap("room_ceiling:1900")
			cuts.append(z)
	LapSpy_room_ceiling.lap("room_ceiling:1901")
	cuts.append(z1)
	LapSpy_room_ceiling.lap("room_ceiling:1902")
	var parts: Array[PackedVector2Array] = []
	LapSpy_room_ceiling.lap("room_ceiling:1903")
	for k: int in range(cuts.size() - 1):
		LapSpy_room_ceiling.lap("room_ceiling:1904")
		var a: float = (cuts[k] - z0) / (z1 - z0)
		LapSpy_room_ceiling.lap("room_ceiling:1905")
		var b: float = (cuts[k + 1] - z0) / (z1 - z0)
		LapSpy_room_ceiling.lap("room_ceiling:1906")
		var left := Vector2(lerpf(shape[0].x, shape[3].x, a), lerpf(shape[0].x, shape[3].x, b))
		LapSpy_room_ceiling.lap("room_ceiling:1907")
		var right := Vector2(lerpf(shape[1].x, shape[2].x, a), lerpf(shape[1].x, shape[2].x, b))
		LapSpy_room_ceiling.lap("room_ceiling:1908")
		var middle: float = (cuts[k] + cuts[k + 1]) / 2.0
		LapSpy_room_ceiling.lap("room_ceiling:1909")
		if middle < hole.position.y or middle > hole.end.y:
			LapSpy_room_ceiling.lap("room_ceiling:1910")
			parts.append(BrokenVault.piece(cuts[k], cuts[k + 1], left, right))
			LapSpy_room_ceiling.lap("room_ceiling:1911")
			continue
		LapSpy_room_ceiling.lap("room_ceiling:1912")
		var before := right.min(Vector2(hole.position.x, hole.position.x))
		LapSpy_room_ceiling.lap("room_ceiling:1913")
		if before.x > left.x + 0.001 or before.y > left.y + 0.001:
			LapSpy_room_ceiling.lap("room_ceiling:1914")
			parts.append(BrokenVault.piece(cuts[k], cuts[k + 1], left, before.max(left)))
		LapSpy_room_ceiling.lap("room_ceiling:1915")
		var after := left.max(Vector2(hole.end.x, hole.end.x))
		LapSpy_room_ceiling.lap("room_ceiling:1916")
		if right.x > after.x + 0.001 or right.y > after.y + 0.001:
			LapSpy_room_ceiling.lap("room_ceiling:1917")
			parts.append(BrokenVault.piece(cuts[k], cuts[k + 1], after.min(right), right))
	LapSpy_room_ceiling.lap("room_ceiling:1918")
	return parts

static func break_faces(surface: SurfaceTool, plan: Dictionary, uv: Vector2, gone: Array[PackedVector2Array]) -> void:
	LapSpy_room_ceiling.lap("room_ceiling:1921")
	var variant: int = int(plan["variant"]) % BUILT_VARIANTS
	LapSpy_room_ceiling.lap("room_ceiling:1922")
	var rows: Array[Array] = BrokenVault.by_row(variant, gone)
	LapSpy_room_ceiling.lap("room_ceiling:1923")
	var marks: PackedFloat32Array = BrokenVault.marks(variant)
	LapSpy_room_ceiling.lap("room_ceiling:1924")
	var hole: Rect2 = plan["hole"]
	LapSpy_room_ceiling.lap("room_ceiling:1925")
	var half: float = Grid.SIZE / 2.0
	LapSpy_room_ceiling.lap("room_ceiling:1926")
	var seed: int = int(plan["variant"]) * 104729 + 11
	LapSpy_room_ceiling.lap("room_ceiling:1927")
	for row: int in range(BrokenVault.ROWS):
		LapSpy_room_ceiling.lap("room_ceiling:1928")
		var z0: float = marks[row]
		LapSpy_room_ceiling.lap("room_ceiling:1929")
		var z1: float = marks[row + 1]
		LapSpy_room_ceiling.lap("room_ceiling:1930")
		for gap: PackedVector2Array in rows[row]:
			LapSpy_room_ceiling.lap("room_ceiling:1931")
			for side: int in range(2):
				LapSpy_room_ceiling.lap("room_ceiling:1932")
				var edge: Vector2 = BrokenVault.left_of(gap) if side == 0 else BrokenVault.right_of(gap)
				LapSpy_room_ceiling.lap("room_ceiling:1933")
				var middle := Vector2((edge.x + edge.y) / 2.0, (z0 + z1) / 2.0)
				LapSpy_room_ceiling.lap("room_ceiling:1934")
				if absf(middle.x) > half - 0.01 or (hole.has_area() and hole.has_point(middle)):
					LapSpy_room_ceiling.lap("room_ceiling:1935")
					continue
				LapSpy_room_ceiling.lap("room_ceiling:1936")
				var normal := Vector3(1.0, 0.0, -(edge.y - edge.x) / (z1 - z0)).normalized()
				LapSpy_room_ceiling.lap("room_ceiling:1937")
				break_face(surface, plan, uv, Vector2(edge.x, z0), Vector2(edge.y, z1), normal * (1.0 if side == 0 else -1.0),
					seed, row, side)
		LapSpy_room_ceiling.lap("room_ceiling:1939")
		if row + 1 == BrokenVault.ROWS:
			LapSpy_room_ceiling.lap("room_ceiling:1940")
			continue
		LapSpy_room_ceiling.lap("room_ceiling:1941")
		var above: Array[Vector2] = []
		LapSpy_room_ceiling.lap("room_ceiling:1942")
		for gap: PackedVector2Array in rows[row]:
			LapSpy_room_ceiling.lap("room_ceiling:1943")
			above.append(Vector2(gap[3].x, gap[2].x))
		LapSpy_room_ceiling.lap("room_ceiling:1944")
		var below: Array[Vector2] = []
		LapSpy_room_ceiling.lap("room_ceiling:1945")
		for gap: PackedVector2Array in rows[row + 1]:
			LapSpy_room_ceiling.lap("room_ceiling:1946")
			below.append(Vector2(gap[0].x, gap[1].x))
		LapSpy_room_ceiling.lap("room_ceiling:1947")
		for toward: float in [-1.0, 1.0]:
			LapSpy_room_ceiling.lap("room_ceiling:1948")
			for run: Vector2 in (above if toward < 0.0 else below):
				LapSpy_room_ceiling.lap("room_ceiling:1949")
				for part: Vector2 in runs_less(run, below if toward < 0.0 else above):
					LapSpy_room_ceiling.lap("room_ceiling:1950")
					if part.y - part.x < 0.01 or (hole.has_area() and hole.has_point(Vector2((part.x + part.y) / 2.0, z1))):
						LapSpy_room_ceiling.lap("room_ceiling:1951")
						continue
					LapSpy_room_ceiling.lap("room_ceiling:1952")
					break_face(surface, plan, uv, Vector2(part.x, z1), Vector2(part.y, z1), Vector3(0.0, 0.0, toward),
						seed, row, 2)

static func break_face(surface: SurfaceTool, plan: Dictionary, uv: Vector2, from: Vector2, to: Vector2, toward: Vector3,
		seed: int, row: int, side: int) -> void:
	LapSpy_room_ceiling.lap("room_ceiling:1957")
	var thick: float = 0.45 + 0.1 * (lattice(seed, row, side) * 0.5 + 0.5)
	LapSpy_room_ceiling.lap("room_ceiling:1958")
	var shade: float = 0.55 + 0.25 * (lattice(seed + 1, row, side) * 0.5 + 0.5)
	LapSpy_room_ceiling.lap("room_ceiling:1959")
	var h0: float = vault_at(plan, from) - 0.02
	LapSpy_room_ceiling.lap("room_ceiling:1960")
	var h1: float = vault_at(plan, to) - 0.02
	LapSpy_room_ceiling.lap("room_ceiling:1961")
	quad(surface, Vector3(from.x, h0, from.y), Vector3(to.x, h1, to.y), Vector3(to.x, h1 + thick, to.y),
		Vector3(from.x, h0 + thick, from.y), toward, Color(shade, shade, shade), uv)

static func runs_less(run: Vector2, others: Array) -> Array[Vector2]:
	LapSpy_room_ceiling.lap("room_ceiling:1965")
	var left: Array[Vector2] = [run]
	LapSpy_room_ceiling.lap("room_ceiling:1966")
	for other: Vector2 in others:
		LapSpy_room_ceiling.lap("room_ceiling:1967")
		var parted: Array[Vector2] = []
		LapSpy_room_ceiling.lap("room_ceiling:1968")
		for part: Vector2 in left:
			LapSpy_room_ceiling.lap("room_ceiling:1969")
			if part.x < other.x:
				LapSpy_room_ceiling.lap("room_ceiling:1970")
				parted.append(Vector2(part.x, minf(part.y, other.x)))
			LapSpy_room_ceiling.lap("room_ceiling:1971")
			if part.y > other.y:
				LapSpy_room_ceiling.lap("room_ceiling:1972")
				parted.append(Vector2(maxf(part.x, other.y), part.y))
		LapSpy_room_ceiling.lap("room_ceiling:1973")
		left = parted
	LapSpy_room_ceiling.lap("room_ceiling:1974")
	return left

static func vault_at(plan: Dictionary, at: Vector2) -> float:
	LapSpy_room_ceiling.lap("room_ceiling:1977")
	return dome_height(plan, at.x, at.y) if bool(plan.get("domed", false)) else course_height(plan, at.y)

static func across(gaps: Array[Rect2], z0: float, z1: float) -> Array[Rect2]:
	LapSpy_room_ceiling.lap("room_ceiling:1980")
	var band := Rect2(-Grid.SIZE / 2.0, z0, Grid.SIZE, z1 - z0)
	LapSpy_room_ceiling.lap("room_ceiling:1981")
	var near: Array[Rect2] = []
	LapSpy_room_ceiling.lap("room_ceiling:1982")
	for gap: Rect2 in gaps:
		LapSpy_room_ceiling.lap("room_ceiling:1983")
		if band.intersects(gap):
			LapSpy_room_ceiling.lap("room_ceiling:1984")
			near.append(gap)
	LapSpy_room_ceiling.lap("room_ceiling:1985")
	return near

static func pieces_of(x0: float, x1: float, z0: float, z1: float, gaps: Array[Rect2]) -> Array[Rect2]:
	LapSpy_room_ceiling.lap("room_ceiling:1988")
	var pieces: Array[Rect2] = [Rect2(x0, z0, x1 - x0, z1 - z0)]
	LapSpy_room_ceiling.lap("room_ceiling:1989")
	for gap: Rect2 in gaps:
		LapSpy_room_ceiling.lap("room_ceiling:1990")
		var cut: Array[Rect2] = []
		LapSpy_room_ceiling.lap("room_ceiling:1991")
		for piece: Rect2 in pieces:
			LapSpy_room_ceiling.lap("room_ceiling:1992")
			cut.append_array(outside_of(piece.position.x, piece.end.x, piece.position.y, piece.end.y, gap))
		LapSpy_room_ceiling.lap("room_ceiling:1993")
		pieces = cut
	LapSpy_room_ceiling.lap("room_ceiling:1994")
	return pieces

static func rock_height(plan: Dictionary, x: float, z: float) -> float:
	LapSpy_room_ceiling.lap("room_ceiling:1997")
	var half: float = Grid.SIZE / 2.0
	LapSpy_room_ceiling.lap("room_ceiling:1998")
	var u: float = clampf(x / half, -1.0, 1.0)
	LapSpy_room_ceiling.lap("room_ceiling:1999")
	var v: float = clampf(z / half, -1.0, 1.0)
	LapSpy_room_ceiling.lap("room_ceiling:2000")
	var own_band: float = smoothstep(0.0, 1.0, clampf((1.0 - maxf(absf(u), absf(v))) / DROOP_REACH, 0.0, 1.0))
	LapSpy_room_ceiling.lap("room_ceiling:2001")
	var band: float = own_band
	LapSpy_room_ceiling.lap("room_ceiling:2002")
	var dome: float = pow((1.0 - u * u) * (1.0 - v * v), 0.7)
	LapSpy_room_ceiling.lap("room_ceiling:2003")
	var hall: Rect2 = plan.get("hall", Rect2())
	LapSpy_room_ceiling.lap("room_ceiling:2004")
	if hall.has_area():
		LapSpy_room_ceiling.lap("room_ceiling:2005")
		var hu: float = clampf((x - hall.get_center().x) / (hall.size.x / 2.0), -1.0, 1.0)
		LapSpy_room_ceiling.lap("room_ceiling:2006")
		var hv: float = clampf((z - hall.get_center().y) / (hall.size.y / 2.0), -1.0, 1.0)
		LapSpy_room_ceiling.lap("room_ceiling:2007")
		dome = pow((1.0 - hu * hu) * (1.0 - hv * hv), 0.7)
		LapSpy_room_ceiling.lap("room_ceiling:2008")
		var nearest: float = 2.0
		LapSpy_room_ceiling.lap("room_ceiling:2009")
		var from_sides: Array[float] = [1.0 + u, 1.0 + v, 1.0 - u, 1.0 - v]
		LapSpy_room_ceiling.lap("room_ceiling:2010")
		for side: int in range(4):
			LapSpy_room_ceiling.lap("room_ceiling:2011")
			if not side_runs_on(plan, side):
				LapSpy_room_ceiling.lap("room_ceiling:2012")
				nearest = minf(nearest, from_sides[side])
		LapSpy_room_ceiling.lap("room_ceiling:2013")
		band = smoothstep(0.0, 1.0, clampf(nearest / DROOP_REACH, 0.0, 1.0))
	LapSpy_room_ceiling.lap("room_ceiling:2014")
	var seed: int = int(plan["variant"]) * 7919 + 17
	LapSpy_room_ceiling.lap("room_ceiling:2015")
	var rise: float = float(plan["rise"])
	LapSpy_room_ceiling.lap("room_ceiling:2016")
	var rough: float = noise(seed, x, z, 4.5) * (0.35 + 0.12 * minf(rise, float(LARGE_RISE[ROCK]))) + noise(seed + 1, x, z, 1.7) * 0.22
	LapSpy_room_ceiling.lap("room_ceiling:2017")
	var reach: Array[float] = [1.0 + u, 1.0 + v, 1.0 - u, 1.0 - v]
	LapSpy_room_ceiling.lap("room_ceiling:2018")
	var droop: float = 0.0
	LapSpy_room_ceiling.lap("room_ceiling:2019")
	var rock_lip := DROOP
	LapSpy_room_ceiling.lap("room_ceiling:2020")
	if TypedRead.flag(plan, "crags"):
		LapSpy_room_ceiling.lap("room_ceiling:2021")
		rock_lip *= 1.8 + 1.25 * noise(seed + 2, x, z, 2.4)
	LapSpy_room_ceiling.lap("room_ceiling:2022")
	var keep: float = 1.0
	LapSpy_room_ceiling.lap("room_ceiling:2023")
	for side: int in range(4):
		LapSpy_room_ceiling.lap("room_ceiling:2024")
		var near: float = 1.0 - smoothstep(0.0, 1.0, clampf(reach[side] / DROOP_REACH, 0.0, 1.0))
		LapSpy_room_ceiling.lap("room_ceiling:2025")
		match side_of(plan, side):
			WALL: droop = maxf(droop, near * rock_lip)
			MOUTH: droop = maxf(droop, near * MOUTH_DROOP)
			_: keep = minf(keep, 1.0 - near)
	LapSpy_room_ceiling.lap("room_ceiling:2029")
	if str(plan["kind"]) == CUT:
		LapSpy_room_ceiling.lap("room_ceiling:2030")
		rough = noise(seed, x, z, 0.9) * 0.07 + noise(seed + 1, x, z, 2.6) * 0.05
	LapSpy_room_ceiling.lap("room_ceiling:2031")
	var height: float = float(plan["edge"]) - droop * keep + band * rise * dome + (own_band if hall.has_area() else band) * rough
	LapSpy_room_ceiling.lap("room_ceiling:2032")
	return minf(height, float(plan.get("cap", INF)))

static func grid_lines(steps: int, from: float, to: float, cut: bool) -> PackedFloat32Array:
	LapSpy_room_ceiling.lap("room_ceiling:2035")
	var half: float = Grid.SIZE / 2.0
	LapSpy_room_ceiling.lap("room_ceiling:2036")
	var lines := PackedFloat32Array()
	LapSpy_room_ceiling.lap("room_ceiling:2037")
	for i: int in range(steps + 1):
		LapSpy_room_ceiling.lap("room_ceiling:2038")
		var at: float = -half + Grid.SIZE * i / steps
		LapSpy_room_ceiling.lap("room_ceiling:2039")
		if cut and i > 0 and i < steps and (absf(at - from) < 0.35 or absf(at - to) < 0.35):
			LapSpy_room_ceiling.lap("room_ceiling:2040")
			continue
		LapSpy_room_ceiling.lap("room_ceiling:2041")
		lines.append(at)
	LapSpy_room_ceiling.lap("room_ceiling:2042")
	if cut:
		LapSpy_room_ceiling.lap("room_ceiling:2043")
		for at: float in [from, to]:
			LapSpy_room_ceiling.lap("room_ceiling:2044")
			if absf(at) < half - 0.01:
				LapSpy_room_ceiling.lap("room_ceiling:2045")
				lines.append(at)
		LapSpy_room_ceiling.lap("room_ceiling:2046")
		lines.sort()
	LapSpy_room_ceiling.lap("room_ceiling:2047")
	return lines

static func rock_lines(plan: Dictionary) -> Array[PackedFloat32Array]:
	LapSpy_room_ceiling.lap("room_ceiling:2050")
	var hole: Rect2 = plan["hole"]
	LapSpy_room_ceiling.lap("room_ceiling:2051")
	var steps := 16 if TypedRead.flag(plan, "crags") else 10
	LapSpy_room_ceiling.lap("room_ceiling:2052")
	return [grid_lines(steps, hole.position.x, hole.end.x, hole.has_area()),
		grid_lines(steps, hole.position.y, hole.end.y, hole.has_area())]

static func rock_corner(plan: Dictionary, xs: PackedFloat32Array, zs: PackedFloat32Array, i: int, j: int) -> Vector3:
	LapSpy_room_ceiling.lap("room_ceiling:2056")
	var hole: Rect2 = plan["hole"]
	LapSpy_room_ceiling.lap("room_ceiling:2057")
	var x: float = xs[i]
	LapSpy_room_ceiling.lap("room_ceiling:2058")
	var z: float = zs[j]
	LapSpy_room_ceiling.lap("room_ceiling:2059")
	var on_cut: bool = hole.has_area() and (is_equal_approx(x, hole.position.x) or is_equal_approx(x, hole.end.x)
		or is_equal_approx(z, hole.position.y) or is_equal_approx(z, hole.end.y))
	LapSpy_room_ceiling.lap("room_ceiling:2061")
	if i > 0 and i < xs.size() - 1 and j > 0 and j < zs.size() - 1 and not on_cut:
		LapSpy_room_ceiling.lap("room_ceiling:2062")
		var seed: int = int(plan["variant"]) * 7919 + 17
		LapSpy_room_ceiling.lap("room_ceiling:2063")
		x += lattice(seed + 2, i, j) * minf(xs[i] - xs[i - 1], xs[i + 1] - xs[i]) * 0.3
		LapSpy_room_ceiling.lap("room_ceiling:2064")
		z += lattice(seed + 3, i, j) * minf(zs[j] - zs[j - 1], zs[j + 1] - zs[j]) * 0.3
	LapSpy_room_ceiling.lap("room_ceiling:2065")
	return Vector3(x, rock_height(plan, x, z), z)

static func rock_holed(hole: Rect2, xs: PackedFloat32Array, zs: PackedFloat32Array, i: int, j: int) -> bool:
	LapSpy_room_ceiling.lap("room_ceiling:2068")
	return hole.has_area() and hole.has_point(Vector2((xs[i] + xs[i + 1]) / 2.0, (zs[j] + zs[j + 1]) / 2.0))

static func rock_cell(a: Vector3, b: Vector3, c: Vector3, d: Vector3, odd: bool) -> PackedVector3Array:
	LapSpy_room_ceiling.lap("room_ceiling:2071")
	var faces := PackedVector3Array([a, b, d, b, c, d] if odd else [a, b, c, a, c, d])
	LapSpy_room_ceiling.lap("room_ceiling:2072")
	for t: int in [0, 3]:
		LapSpy_room_ceiling.lap("room_ceiling:2073")
		if turned_away(faces[t], faces[t + 1], faces[t + 2], Vector3.DOWN):
			LapSpy_room_ceiling.lap("room_ceiling:2074")
			var swap: Vector3 = faces[t + 1]
			LapSpy_room_ceiling.lap("room_ceiling:2075")
			faces[t + 1] = faces[t + 2]
			LapSpy_room_ceiling.lap("room_ceiling:2076")
			faces[t + 2] = swap
	LapSpy_room_ceiling.lap("room_ceiling:2077")
	return faces

static func rock_drawn(view: MapRoomView, plan: Dictionary, point: Vector3) -> float:
	LapSpy_room_ceiling.lap("room_ceiling:2080")
	var half: float = Grid.SIZE / 2.0
	LapSpy_room_ceiling.lap("room_ceiling:2081")
	var at := Vector2(clampf(point.x, -half, half), clampf(point.z, -half, half))
	LapSpy_room_ceiling.lap("room_ceiling:2082")
	var lines: Array[PackedFloat32Array] = rock_lines(plan)
	LapSpy_room_ceiling.lap("room_ceiling:2083")
	var xs: PackedFloat32Array = lines[0]
	LapSpy_room_ceiling.lap("room_ceiling:2084")
	var zs: PackedFloat32Array = lines[1]
	LapSpy_room_ceiling.lap("room_ceiling:2085")
	var column: int = clampi(xs.bsearch(at.x, false) - 1, 0, xs.size() - 2)
	LapSpy_room_ceiling.lap("room_ceiling:2086")
	var row: int = clampi(zs.bsearch(at.y, false) - 1, 0, zs.size() - 2)
	LapSpy_room_ceiling.lap("room_ceiling:2087")
	var made: Dictionary[Vector2i, Vector3] = {}
	LapSpy_room_ceiling.lap("room_ceiling:2088")
	for di: int in [0, -1, 1]:
		LapSpy_room_ceiling.lap("room_ceiling:2089")
		for dj: int in [0, -1, 1]:
			LapSpy_room_ceiling.lap("room_ceiling:2090")
			var i: int = column + di
			LapSpy_room_ceiling.lap("room_ceiling:2091")
			var j: int = row + dj
			LapSpy_room_ceiling.lap("room_ceiling:2092")
			if i < 0 or j < 0 or i > xs.size() - 2 or j > zs.size() - 2 or rock_holed(plan["hole"], xs, zs, i, j):
				LapSpy_room_ceiling.lap("room_ceiling:2093")
				continue
			LapSpy_room_ceiling.lap("room_ceiling:2094")
			for key: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
				LapSpy_room_ceiling.lap("room_ceiling:2095")
				if not made.has(key):
					LapSpy_room_ceiling.lap("room_ceiling:2096")
					made[key] = rock_corner(plan, xs, zs, key.x, key.y)
			LapSpy_room_ceiling.lap("room_ceiling:2097")
			var faces: PackedVector3Array = rock_cell(made[Vector2i(i, j)], made[Vector2i(i + 1, j)],
				made[Vector2i(i + 1, j + 1)], made[Vector2i(i, j + 1)], (i + j) % 2 == 1)
			LapSpy_room_ceiling.lap("room_ceiling:2099")
			for t: int in [0, 3]:
				LapSpy_room_ceiling.lap("room_ceiling:2100")
				var height: float = height_in(faces.slice(t, t + 3), PackedInt32Array([0, 1, 2]), at)
				LapSpy_room_ceiling.lap("room_ceiling:2101")
				if not is_nan(height):
					LapSpy_room_ceiling.lap("room_ceiling:2102")
					return lifted_height(view.ground_facts.relief, plan, faces.slice(t, t + 3), at, height)
	LapSpy_room_ceiling.lap("room_ceiling:2103")
	return rock_height(plan, at.x, at.y)

static func lifted_height(relief: PackedFloat32Array, plan: Dictionary, face: PackedVector3Array, at: Vector2, flat: float) -> float:
	LapSpy_room_ceiling.lap("room_ceiling:2106")
	if not relief_lifts(relief):
		LapSpy_room_ceiling.lap("room_ceiling:2107")
		return flat
	LapSpy_room_ceiling.lap("room_ceiling:2108")
	var turn: int = TypedRead.int_of(plan, "turn")
	LapSpy_room_ceiling.lap("room_ceiling:2109")
	var scale: float = TypedRead.num(plan, "scale")
	LapSpy_room_ceiling.lap("room_ceiling:2110")
	var arrays: Array = []
	LapSpy_room_ceiling.lap("room_ceiling:2111")
	arrays.resize(Mesh.ARRAY_MAX)
	LapSpy_room_ceiling.lap("room_ceiling:2112")
	arrays[Mesh.ARRAY_VERTEX] = face
	LapSpy_room_ceiling.lap("room_ceiling:2113")
	var pieces: Array = lifted_arrays(arrays, relief, turn, scale)
	LapSpy_room_ceiling.lap("room_ceiling:2114")
	var height: float = height_in(pieces[Mesh.ARRAY_VERTEX], pieces[Mesh.ARRAY_INDEX], at)
	LapSpy_room_ceiling.lap("room_ceiling:2115")
	if is_nan(height):
		LapSpy_room_ceiling.lap("room_ceiling:2116")
		return flat
	LapSpy_room_ceiling.lap("room_ceiling:2117")
	var world: Vector3 = Basis(Vector3.UP, float(turn) * PI / 2.0) * Vector3(at.x, 0.0, at.y)
	LapSpy_room_ceiling.lap("room_ceiling:2118")
	return height - GroundHeight.room_lift_at(relief, Vector2(world.x, world.z)) / scale

static func height_in(points: PackedVector3Array, order: PackedInt32Array, at: Vector2) -> float:
	LapSpy_room_ceiling.lap("room_ceiling:2121")
	for t: int in range(0, order.size() - 2, 3):
		LapSpy_room_ceiling.lap("room_ceiling:2122")
		var a: Vector3 = points[order[t]]
		LapSpy_room_ceiling.lap("room_ceiling:2123")
		var b: Vector3 = points[order[t + 1]]
		LapSpy_room_ceiling.lap("room_ceiling:2124")
		var c: Vector3 = points[order[t + 2]]
		LapSpy_room_ceiling.lap("room_ceiling:2125")
		var share: Vector3 = Geometry3D.get_triangle_barycentric_coords(Vector3(at.x, 0.0, at.y),
			Vector3(a.x, 0.0, a.z), Vector3(b.x, 0.0, b.z), Vector3(c.x, 0.0, c.z))
		LapSpy_room_ceiling.lap("room_ceiling:2127")
		if minf(share.x, minf(share.y, share.z)) >= -0.0001:
			LapSpy_room_ceiling.lap("room_ceiling:2128")
			return a.y * share.x + b.y * share.y + c.y * share.z
	LapSpy_room_ceiling.lap("room_ceiling:2129")
	return NAN

static func rock_facets(surface: SurfaceTool, plan: Dictionary, uv: Vector2) -> Array[Array]:
	LapSpy_room_ceiling.lap("room_ceiling:2132")
	var lines: Array[PackedFloat32Array] = rock_lines(plan)
	LapSpy_room_ceiling.lap("room_ceiling:2133")
	var xs: PackedFloat32Array = lines[0]
	LapSpy_room_ceiling.lap("room_ceiling:2134")
	var zs: PackedFloat32Array = lines[1]
	LapSpy_room_ceiling.lap("room_ceiling:2135")
	var seed: int = int(plan["variant"]) * 7919 + 17
	LapSpy_room_ceiling.lap("room_ceiling:2136")
	var corners: Array[Array] = []
	LapSpy_room_ceiling.lap("room_ceiling:2137")
	for i: int in range(xs.size()):
		LapSpy_room_ceiling.lap("room_ceiling:2138")
		var row: Array[Vector3] = []
		LapSpy_room_ceiling.lap("room_ceiling:2139")
		for j: int in range(zs.size()):
			LapSpy_room_ceiling.lap("room_ceiling:2140")
			row.append(rock_corner(plan, xs, zs, i, j))
		LapSpy_room_ceiling.lap("room_ceiling:2141")
		corners.append(row)
	LapSpy_room_ceiling.lap("room_ceiling:2142")
	for i: int in range(xs.size() - 1):
		LapSpy_room_ceiling.lap("room_ceiling:2143")
		for j: int in range(zs.size() - 1):
			LapSpy_room_ceiling.lap("room_ceiling:2144")
			if rock_holed(plan["hole"], xs, zs, i, j):
				LapSpy_room_ceiling.lap("room_ceiling:2145")
				continue
			LapSpy_room_ceiling.lap("room_ceiling:2146")
			var faces: PackedVector3Array = rock_cell(corners[i][j], corners[i + 1][j], corners[i + 1][j + 1], corners[i][j + 1], (i + j) % 2 == 1)
			LapSpy_room_ceiling.lap("room_ceiling:2147")
			var shade: float = 0.86 + 0.14 * (lattice(seed + 4, i, j) * 0.5 + 0.5)
			LapSpy_room_ceiling.lap("room_ceiling:2148")
			var other: float = 0.86 + 0.14 * (lattice(seed + 5, i, j) * 0.5 + 0.5)
			LapSpy_room_ceiling.lap("room_ceiling:2149")
			triangle(surface, faces[0], faces[1], faces[2], Vector3.DOWN, Color(shade, shade, shade), uv)
			LapSpy_room_ceiling.lap("room_ceiling:2150")
			triangle(surface, faces[3], faces[4], faces[5], Vector3.DOWN, Color(other, other, other), uv)
	LapSpy_room_ceiling.lap("room_ceiling:2151")
	return corners

static func build_rock(surface: SurfaceTool, plan: Dictionary, uv: Vector2) -> void:
	LapSpy_room_ceiling.lap("room_ceiling:2154")
	var hole: Rect2 = plan["hole"]
	LapSpy_room_ceiling.lap("room_ceiling:2155")
	var cut: bool = hole.has_area()
	LapSpy_room_ceiling.lap("room_ceiling:2156")
	var lines: Array[PackedFloat32Array] = rock_lines(plan)
	LapSpy_room_ceiling.lap("room_ceiling:2157")
	var xs: PackedFloat32Array = lines[0]
	LapSpy_room_ceiling.lap("room_ceiling:2158")
	var zs: PackedFloat32Array = lines[1]
	LapSpy_room_ceiling.lap("room_ceiling:2159")
	var corners: Array[Array] = rock_facets(surface, plan, uv)
	LapSpy_room_ceiling.lap("room_ceiling:2160")
	var highest: float = -INF
	LapSpy_room_ceiling.lap("room_ceiling:2161")
	for row: Array in corners:
		LapSpy_room_ceiling.lap("room_ceiling:2162")
		for point: Vector3 in row:
			LapSpy_room_ceiling.lap("room_ceiling:2163")
			highest = maxf(highest, point.y)
	LapSpy_room_ceiling.lap("room_ceiling:2164")
	var cap: float = float(plan.get("cap", INF))
	LapSpy_room_ceiling.lap("room_ceiling:2165")
	var face_top: float = maxf(highest, minf(highest + FACE_OVER, cap))
	LapSpy_room_ceiling.lap("room_ceiling:2166")
	for side: int in range(4):
		LapSpy_room_ceiling.lap("room_ceiling:2167")
		if side_of(plan, side) != MOUTH:
			LapSpy_room_ceiling.lap("room_ceiling:2168")
			continue
		LapSpy_room_ceiling.lap("room_ceiling:2169")
		var line: Array[Vector3] = []
		LapSpy_room_ceiling.lap("room_ceiling:2170")
		if side % 2 == 0:
			LapSpy_room_ceiling.lap("room_ceiling:2171")
			for j: int in range(zs.size()):
				LapSpy_room_ceiling.lap("room_ceiling:2172")
				line.append(corners[0 if side == 0 else xs.size() - 1][j])
		else:
			LapSpy_room_ceiling.lap("room_ceiling:2174")
			for i: int in range(xs.size()):
				LapSpy_room_ceiling.lap("room_ceiling:2175")
				line.append(corners[i][0 if side == 1 else zs.size() - 1])
		LapSpy_room_ceiling.lap("room_ceiling:2176")
		face_side(surface, plan, side, line, face_top, Color(0.8, 0.8, 0.8), uv)
	LapSpy_room_ceiling.lap("room_ceiling:2177")
	var rng := RandomNumberGenerator.new()
	LapSpy_room_ceiling.lap("room_ceiling:2178")
	rng.seed = hash("ceiling:%s:%d" % [plan["kind"], plan["variant"]])
	LapSpy_room_ceiling.lap("room_ceiling:2179")
	var count: int = 3 + int(plan["variant"]) % 3 + (3 if bool(plan["large"]) else 0)
	LapSpy_room_ceiling.lap("room_ceiling:2180")
	if str(plan["kind"]) == CUT:
		LapSpy_room_ceiling.lap("room_ceiling:2181")
		count = 0
	LapSpy_room_ceiling.lap("room_ceiling:2182")
	for form: int in range(count):
		LapSpy_room_ceiling.lap("room_ceiling:2183")
		var at := Vector2(rng.randf_range(-5.5, 5.5), rng.randf_range(-5.5, 5.5))
		LapSpy_room_ceiling.lap("room_ceiling:2184")
		if cut and hole.grow(1.0).has_point(at):
			LapSpy_room_ceiling.lap("room_ceiling:2185")
			continue
		LapSpy_room_ceiling.lap("room_ceiling:2186")
		var top: float = rock_height(plan, at.x, at.y)
		LapSpy_room_ceiling.lap("room_ceiling:2187")
		var reach: float = minf(rng.randf_range(0.7, 1.7) * (1.6 if bool(plan["large"]) else 1.0), top - LOWEST_TIP)
		LapSpy_room_ceiling.lap("room_ceiling:2188")
		if reach < 0.3:
			LapSpy_room_ceiling.lap("room_ceiling:2189")
			continue
		LapSpy_room_ceiling.lap("room_ceiling:2190")
		hanging_rock(surface, Vector3(at.x, top, at.y), rng.randf_range(0.5, 1.0), reach, rng, uv, cap)
		LapSpy_room_ceiling.lap("room_ceiling:2191")
		if rng.randf() < 0.6:
			LapSpy_room_ceiling.lap("room_ceiling:2192")
			var near: Vector2 = at + Vector2(rng.randf_range(-1.2, 1.2), rng.randf_range(-1.2, 1.2))
			LapSpy_room_ceiling.lap("room_ceiling:2193")
			if cut and hole.grow(0.6).has_point(near):
				LapSpy_room_ceiling.lap("room_ceiling:2194")
				continue
			LapSpy_room_ceiling.lap("room_ceiling:2195")
			var near_top: float = rock_height(plan, near.x, near.y)
			LapSpy_room_ceiling.lap("room_ceiling:2196")
			var near_reach: float = minf(reach * rng.randf_range(0.35, 0.7), near_top - LOWEST_TIP)
			LapSpy_room_ceiling.lap("room_ceiling:2197")
			if near_reach >= 0.25:
				LapSpy_room_ceiling.lap("room_ceiling:2198")
				hanging_rock(surface, Vector3(near.x, near_top, near.y), rng.randf_range(0.2, 0.45), near_reach, rng, uv, cap)
	LapSpy_room_ceiling.lap("room_ceiling:2199")
	if cut:
		LapSpy_room_ceiling.lap("room_ceiling:2200")
		var walls: Array[Array] = []
		LapSpy_room_ceiling.lap("room_ceiling:2201")
		for side: int in range(4):
			LapSpy_room_ceiling.lap("room_ceiling:2202")
			var foot: Array[Vector3] = []
			LapSpy_room_ceiling.lap("room_ceiling:2203")
			var fixed: float = [hole.position.x, hole.position.y, hole.end.x, hole.end.y][side]
			LapSpy_room_ceiling.lap("room_ceiling:2204")
			var across: PackedFloat32Array = zs if side % 2 == 0 else xs
			LapSpy_room_ceiling.lap("room_ceiling:2205")
			var lo: float = hole.position.y if side % 2 == 0 else hole.position.x
			LapSpy_room_ceiling.lap("room_ceiling:2206")
			var hi: float = hole.end.y if side % 2 == 0 else hole.end.x
			LapSpy_room_ceiling.lap("room_ceiling:2207")
			for at: float in across:
				LapSpy_room_ceiling.lap("room_ceiling:2208")
				if at < lo - 0.001 or at > hi + 0.001:
					LapSpy_room_ceiling.lap("room_ceiling:2209")
					continue
				LapSpy_room_ceiling.lap("room_ceiling:2210")
				var p: Vector3 = Vector3(fixed, 0.0, at) if side % 2 == 0 else Vector3(at, 0.0, fixed)
				LapSpy_room_ceiling.lap("room_ceiling:2211")
				p.y = rock_height(plan, p.x, p.z)
				LapSpy_room_ceiling.lap("room_ceiling:2212")
				foot.append(p)
			LapSpy_room_ceiling.lap("room_ceiling:2213")
			walls.append(foot)
		LapSpy_room_ceiling.lap("room_ceiling:2214")
		add_shaft(surface, plan, walls, Color(0.8, 0.8, 0.8), uv)

static func face_side(surface: SurfaceTool, plan: Dictionary, side: int, line: Array[Vector3], top: float,
		colour: Color, uv: Vector2) -> void:
	LapSpy_room_ceiling.lap("room_ceiling:2218")
	var outward: Vector3 = NORMALS[side]
	LapSpy_room_ceiling.lap("room_ceiling:2219")
	var spans: Array[Vector2] = side_spans(plan["hole"], side)
	LapSpy_room_ceiling.lap("room_ceiling:2220")
	for k: int in range(line.size() - 1):
		LapSpy_room_ceiling.lap("room_ceiling:2221")
		var a: Vector3 = line[k]
		LapSpy_room_ceiling.lap("room_ceiling:2222")
		var b: Vector3 = line[k + 1]
		LapSpy_room_ceiling.lap("room_ceiling:2223")
		var from: float = a.z if side % 2 == 0 else a.x
		LapSpy_room_ceiling.lap("room_ceiling:2224")
		var to: float = b.z if side % 2 == 0 else b.x
		LapSpy_room_ceiling.lap("room_ceiling:2225")
		if is_equal_approx(from, to):
			LapSpy_room_ceiling.lap("room_ceiling:2226")
			continue
		LapSpy_room_ceiling.lap("room_ceiling:2227")
		for span: Vector2 in spans:
			LapSpy_room_ceiling.lap("room_ceiling:2228")
			var low: float = clampf(minf(from, to), span.x, span.y)
			LapSpy_room_ceiling.lap("room_ceiling:2229")
			var high: float = clampf(maxf(from, to), span.x, span.y)
			LapSpy_room_ceiling.lap("room_ceiling:2230")
			if high - low < 0.001:
				LapSpy_room_ceiling.lap("room_ceiling:2231")
				continue
			LapSpy_room_ceiling.lap("room_ceiling:2232")
			var p: Vector3 = a.lerp(b, (low - from) / (to - from))
			LapSpy_room_ceiling.lap("room_ceiling:2233")
			var q: Vector3 = a.lerp(b, (high - from) / (to - from))
			LapSpy_room_ceiling.lap("room_ceiling:2234")
			quad(surface, p + Vector3.DOWN * 0.02, q + Vector3.DOWN * 0.02, Vector3(q.x, top, q.z), Vector3(p.x, top, p.z),
				outward, colour, uv)

static func add_shaft(surface: SurfaceTool, plan: Dictionary, feet: Array[Array], colour: Color, uv: Vector2) -> void:
	LapSpy_room_ceiling.lap("room_ceiling:2238")
	var hole: Rect2 = plan["hole"]
	LapSpy_room_ceiling.lap("room_ceiling:2239")
	var half: float = Grid.SIZE / 2.0
	LapSpy_room_ceiling.lap("room_ceiling:2240")
	var highest: float = -INF
	LapSpy_room_ceiling.lap("room_ceiling:2241")
	for foot: Array in feet:
		LapSpy_room_ceiling.lap("room_ceiling:2242")
		for point: Vector3 in foot:
			LapSpy_room_ceiling.lap("room_ceiling:2243")
			highest = maxf(highest, point.y)
	LapSpy_room_ceiling.lap("room_ceiling:2244")
	var cap: float = float(plan.get("cap", INF))
	LapSpy_room_ceiling.lap("room_ceiling:2245")
	var top: float = highest + SHAFT_RISE if cap == INF else maxf(cap, highest + 0.3)
	LapSpy_room_ceiling.lap("room_ceiling:2246")
	var inward: Array[Vector3] = [Vector3.RIGHT, Vector3.BACK, Vector3.LEFT, Vector3.FORWARD]
	LapSpy_room_ceiling.lap("room_ceiling:2247")
	for side: int in range(4):
		LapSpy_room_ceiling.lap("room_ceiling:2248")
		var foot: Array = feet[side]
		LapSpy_room_ceiling.lap("room_ceiling:2249")
		var fixed: float = [hole.position.x, hole.position.y, hole.end.x, hole.end.y][side]
		LapSpy_room_ceiling.lap("room_ceiling:2250")
		var outer: bool = absf(fixed) >= half - 0.01
		LapSpy_room_ceiling.lap("room_ceiling:2251")
		for k: int in range(foot.size() - 1):
			LapSpy_room_ceiling.lap("room_ceiling:2252")
			var a: Vector3 = foot[k]
			LapSpy_room_ceiling.lap("room_ceiling:2253")
			var b: Vector3 = foot[k + 1]
			LapSpy_room_ceiling.lap("room_ceiling:2254")
			var a0 := Vector3(a.x, a.y - SHAFT_FOOT, a.z)
			LapSpy_room_ceiling.lap("room_ceiling:2255")
			var b0 := Vector3(b.x, b.y - SHAFT_FOOT, b.z)
			LapSpy_room_ceiling.lap("room_ceiling:2256")
			var a1 := Vector3(a.x, top, a.z)
			LapSpy_room_ceiling.lap("room_ceiling:2257")
			var b1 := Vector3(b.x, top, b.z)
			LapSpy_room_ceiling.lap("room_ceiling:2258")
			quad(surface, a0, b0, b1, a1, inward[side], colour * 0.95, uv)
			LapSpy_room_ceiling.lap("room_ceiling:2259")
			if outer:
				LapSpy_room_ceiling.lap("room_ceiling:2260")
				quad(surface, a0, b0, b1, a1, -inward[side], colour * 0.95, uv)
	LapSpy_room_ceiling.lap("room_ceiling:2261")
	var x0: float = hole.position.x
	LapSpy_room_ceiling.lap("room_ceiling:2262")
	var x1: float = hole.end.x
	LapSpy_room_ceiling.lap("room_ceiling:2263")
	var z0: float = hole.position.y
	LapSpy_room_ceiling.lap("room_ceiling:2264")
	var z1: float = hole.end.y
	LapSpy_room_ceiling.lap("room_ceiling:2265")
	quad(surface, Vector3(x0, top, z0), Vector3(x1, top, z0), Vector3(x1, top, z1), Vector3(x0, top, z1),
		Vector3.DOWN, colour * 0.85, uv)
	LapSpy_room_ceiling.lap("room_ceiling:2267")
	add_hole_trim(surface, hole, feet, colour)

const TRIM_DROP: float = 0.22
const TRIM_OUT: float = 0.16

static func add_hole_trim(surface: SurfaceTool, hole: Rect2, feet: Array[Array], colour: Color) -> void:
	LapSpy_room_ceiling.lap("room_ceiling:2273")
	var half: float = Grid.SIZE / 2.0
	LapSpy_room_ceiling.lap("room_ceiling:2274")
	var inward: Array[Vector3] = [Vector3.RIGHT, Vector3.BACK, Vector3.LEFT, Vector3.FORWARD]
	LapSpy_room_ceiling.lap("room_ceiling:2275")
	for side: int in range(4):
		LapSpy_room_ceiling.lap("room_ceiling:2276")
		var fixed: float = [hole.position.x, hole.position.y, hole.end.x, hole.end.y][side]
		LapSpy_room_ceiling.lap("room_ceiling:2277")
		if absf(fixed) >= half - 0.01:
			LapSpy_room_ceiling.lap("room_ceiling:2278")
			continue
		LapSpy_room_ceiling.lap("room_ceiling:2279")
		var foot: Array = feet[side]
		LapSpy_room_ceiling.lap("room_ceiling:2280")
		for k: int in range(foot.size() - 1):
			LapSpy_room_ceiling.lap("room_ceiling:2281")
			var a: Vector3 = foot[k]
			LapSpy_room_ceiling.lap("room_ceiling:2282")
			var b: Vector3 = foot[k + 1]
			LapSpy_room_ceiling.lap("room_ceiling:2283")
			var along: Vector3 = (b - a).normalized() * TRIM_OUT
			LapSpy_room_ceiling.lap("room_ceiling:2284")
			var out: Vector3 = -inward[side] * TRIM_OUT
			LapSpy_room_ceiling.lap("room_ceiling:2285")
			var a_up := Vector3(a.x, a.y - 0.06, a.z) - along
			LapSpy_room_ceiling.lap("room_ceiling:2286")
			var b_up := Vector3(b.x, b.y - 0.06, b.z) + along
			LapSpy_room_ceiling.lap("room_ceiling:2287")
			var a_low: Vector3 = a_up + Vector3.DOWN * TRIM_DROP
			LapSpy_room_ceiling.lap("room_ceiling:2288")
			var b_low: Vector3 = b_up + Vector3.DOWN * TRIM_DROP
			LapSpy_room_ceiling.lap("room_ceiling:2289")
			quad(surface, a_low, b_low, b_up, a_up, inward[side], colour * 0.9, Vector2.ZERO)
			LapSpy_room_ceiling.lap("room_ceiling:2290")
			quad(surface, a_low, b_low, b_low + out, a_low + out, Vector3.DOWN, colour, Vector2.ZERO)
			LapSpy_room_ceiling.lap("room_ceiling:2291")
			quad(surface, a_low + out, b_low + out, b_up + out, a_up + out, -inward[side], colour * 0.8, Vector2.ZERO)

static func hanging_rock(surface: SurfaceTool, root: Vector3, radius: float, reach: float,
		rng: RandomNumberGenerator, uv: Vector2, cap: float = INF) -> void:
	LapSpy_room_ceiling.lap("room_ceiling:2295")
	var sunk: float = clampf(cap - root.y, 0.0, 0.35)
	LapSpy_room_ceiling.lap("room_ceiling:2296")
	var sides: int = 6
	LapSpy_room_ceiling.lap("room_ceiling:2297")
	var ring: Array[Vector3] = []
	LapSpy_room_ceiling.lap("room_ceiling:2298")
	var turn: float = rng.randf() * TAU
	LapSpy_room_ceiling.lap("room_ceiling:2299")
	for k: int in range(sides):
		LapSpy_room_ceiling.lap("room_ceiling:2300")
		var angle: float = turn + TAU * k / sides
		LapSpy_room_ceiling.lap("room_ceiling:2301")
		var r: float = radius * rng.randf_range(0.75, 1.15)
		LapSpy_room_ceiling.lap("room_ceiling:2302")
		ring.append(root + Vector3(cos(angle) * r, sunk, sin(angle) * r))
	LapSpy_room_ceiling.lap("room_ceiling:2303")
	var waist: Array[Vector3] = []
	LapSpy_room_ceiling.lap("room_ceiling:2304")
	var lean := Vector3(rng.randf_range(-0.15, 0.15), 0.0, rng.randf_range(-0.15, 0.15))
	LapSpy_room_ceiling.lap("room_ceiling:2305")
	for k: int in range(sides):
		LapSpy_room_ceiling.lap("room_ceiling:2306")
		var outward: Vector3 = ring[k] - root
		LapSpy_room_ceiling.lap("room_ceiling:2307")
		outward.y = 0.0
		LapSpy_room_ceiling.lap("room_ceiling:2308")
		waist.append(root + outward * 0.45 + lean + Vector3.DOWN * reach * 0.45)
	LapSpy_room_ceiling.lap("room_ceiling:2309")
	var tip: Vector3 = root + lean * 2.0 + Vector3.DOWN * reach
	LapSpy_room_ceiling.lap("room_ceiling:2310")
	for k: int in range(sides):
		LapSpy_room_ceiling.lap("room_ceiling:2311")
		var n: int = (k + 1) % sides
		LapSpy_room_ceiling.lap("room_ceiling:2312")
		var shade: float = rng.randf_range(0.78, 0.95)
		LapSpy_room_ceiling.lap("room_ceiling:2313")
		var colour := Color(shade, shade, shade)
		LapSpy_room_ceiling.lap("room_ceiling:2314")
		var out_upper: Vector3 = ((ring[k] + ring[n]) / 2.0 - root) * Vector3(1, 0, 1) + Vector3.DOWN * 0.2
		LapSpy_room_ceiling.lap("room_ceiling:2315")
		quad(surface, ring[k], ring[n], waist[n], waist[k], out_upper, colour, uv)
		LapSpy_room_ceiling.lap("room_ceiling:2316")
		var out_lower: Vector3 = ((waist[k] + waist[n]) / 2.0 - root) * Vector3(1, 0, 1) + Vector3.DOWN * 0.3
		LapSpy_room_ceiling.lap("room_ceiling:2317")
		triangle(surface, waist[k], waist[n], tip, out_lower, colour * 0.95, uv)

const DOME_STEPS: int = 16
const DOME_ARC_STEPS: int = 16

static func dome_height(plan: Dictionary, x: float, z: float) -> float:
	LapSpy_room_ceiling.lap("room_ceiling:2323")
	var half: float = Grid.SIZE / 2.0
	LapSpy_room_ceiling.lap("room_ceiling:2324")
	var u: float = clampf(x / half, -1.0, 1.0)
	LapSpy_room_ceiling.lap("room_ceiling:2325")
	var v: float = clampf(z / half, -1.0, 1.0)
	LapSpy_room_ceiling.lap("room_ceiling:2326")
	var arch: float = cos(u * PI / 2.0) * cos(v * PI / 2.0)
	LapSpy_room_ceiling.lap("room_ceiling:2327")
	return float(plan["edge"]) + float(plan["rise"]) * pow(maxf(arch, 0.0), 0.55)

static func dome_uv(plan: Dictionary, x: float, z: float) -> Vector2:
	LapSpy_room_ceiling.lap("room_ceiling:2330")
	var half: float = Grid.SIZE / 2.0
	LapSpy_room_ceiling.lap("room_ceiling:2331")
	var at := Vector2(clampf(x, -half, half), clampf(z, -half, half))
	LapSpy_room_ceiling.lap("room_ceiling:2332")
	var whole: float = dome_arc(plan, Vector2(half, 0.0))
	LapSpy_room_ceiling.lap("room_ceiling:2333")
	return Vector2(0.5, 0.5) + at.normalized() * (0.5 * dome_arc(plan, at) / whole)

static func dome_arc(plan: Dictionary, to: Vector2) -> float:
	LapSpy_room_ceiling.lap("room_ceiling:2336")
	var total: float = 0.0
	LapSpy_room_ceiling.lap("room_ceiling:2337")
	var prev := Vector3(0.0, dome_height(plan, 0.0, 0.0), 0.0)
	LapSpy_room_ceiling.lap("room_ceiling:2338")
	for k: int in range(1, DOME_ARC_STEPS + 1):
		LapSpy_room_ceiling.lap("room_ceiling:2339")
		var flat: Vector2 = to * (float(k) / DOME_ARC_STEPS)
		LapSpy_room_ceiling.lap("room_ceiling:2340")
		var at := Vector3(flat.x, dome_height(plan, flat.x, flat.y), flat.y)
		LapSpy_room_ceiling.lap("room_ceiling:2341")
		total += prev.distance_to(at)
		LapSpy_room_ceiling.lap("room_ceiling:2342")
		prev = at
	LapSpy_room_ceiling.lap("room_ceiling:2343")
	return total

static func dome_triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3,
		ua: Vector2, ub: Vector2, uc: Vector2, colour: Color) -> void:
	LapSpy_room_ceiling.lap("room_ceiling:2347")
	var normal: Vector3 = (b - a).cross(c - a)
	LapSpy_room_ceiling.lap("room_ceiling:2348")
	if normal.dot(Vector3.DOWN) > 0.0:
		LapSpy_room_ceiling.lap("room_ceiling:2349")
		var swap_p: Vector3 = b
		LapSpy_room_ceiling.lap("room_ceiling:2350")
		b = c
		LapSpy_room_ceiling.lap("room_ceiling:2351")
		c = swap_p
		LapSpy_room_ceiling.lap("room_ceiling:2352")
		var swap_u: Vector2 = ub
		LapSpy_room_ceiling.lap("room_ceiling:2353")
		ub = uc
		LapSpy_room_ceiling.lap("room_ceiling:2354")
		uc = swap_u
		LapSpy_room_ceiling.lap("room_ceiling:2355")
		normal = -normal
	LapSpy_room_ceiling.lap("room_ceiling:2356")
	surface.set_normal(-normal.normalized())
	LapSpy_room_ceiling.lap("room_ceiling:2357")
	surface.set_color(colour)
	LapSpy_room_ceiling.lap("room_ceiling:2358")
	surface.set_uv(ua)
	LapSpy_room_ceiling.lap("room_ceiling:2359")
	surface.add_vertex(a)
	LapSpy_room_ceiling.lap("room_ceiling:2360")
	surface.set_uv(ub)
	LapSpy_room_ceiling.lap("room_ceiling:2361")
	surface.add_vertex(b)
	LapSpy_room_ceiling.lap("room_ceiling:2362")
	surface.set_uv(uc)
	LapSpy_room_ceiling.lap("room_ceiling:2363")
	surface.add_vertex(c)

static func dome_quad(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3,
		ua: Vector2, ub: Vector2, uc: Vector2, ud: Vector2, colour: Color) -> void:
	LapSpy_room_ceiling.lap("room_ceiling:2367")
	dome_triangle(surface, a, b, c, ua, ub, uc, colour)
	LapSpy_room_ceiling.lap("room_ceiling:2368")
	dome_triangle(surface, a, c, d, ua, uc, ud, colour)

static func build_dome(surface: SurfaceTool, plan: Dictionary, uv: Vector2, stone: SurfaceTool = null) -> void:
	LapSpy_room_ceiling.lap("room_ceiling:2371")
	var hole: Rect2 = plan["hole"]
	LapSpy_room_ceiling.lap("room_ceiling:2372")
	var cut: bool = hole.has_area()
	LapSpy_room_ceiling.lap("room_ceiling:2373")
	var xs: PackedFloat32Array = grid_lines(DOME_STEPS, hole.position.x, hole.end.x, cut)
	LapSpy_room_ceiling.lap("room_ceiling:2374")
	var zs: PackedFloat32Array = grid_lines(DOME_STEPS, hole.position.y, hole.end.y, cut)
	LapSpy_room_ceiling.lap("room_ceiling:2375")
	var painted: bool = stone != null
	LapSpy_room_ceiling.lap("room_ceiling:2376")
	var seed: int = int(plan["variant"]) * 104729 + 7
	LapSpy_room_ceiling.lap("room_ceiling:2377")
	var points: Array[Array] = []
	LapSpy_room_ceiling.lap("room_ceiling:2378")
	var uvs: Array[Array] = []
	LapSpy_room_ceiling.lap("room_ceiling:2379")
	var crown: float = float(plan["edge"]) + float(plan["rise"])
	LapSpy_room_ceiling.lap("room_ceiling:2380")
	for i: int in range(xs.size()):
		LapSpy_room_ceiling.lap("room_ceiling:2381")
		var row_p: Array[Vector3] = []
		LapSpy_room_ceiling.lap("room_ceiling:2382")
		var row_u: Array[Vector2] = []
		LapSpy_room_ceiling.lap("room_ceiling:2383")
		for j: int in range(zs.size()):
			LapSpy_room_ceiling.lap("room_ceiling:2384")
			row_p.append(Vector3(xs[i], dome_height(plan, xs[i], zs[j]), zs[j]))
			LapSpy_room_ceiling.lap("room_ceiling:2385")
			row_u.append(dome_uv(plan, xs[i], zs[j]) if painted else uv)
		LapSpy_room_ceiling.lap("room_ceiling:2386")
		points.append(row_p)
		LapSpy_room_ceiling.lap("room_ceiling:2387")
		uvs.append(row_u)
	LapSpy_room_ceiling.lap("room_ceiling:2388")
	var broken: bool = broken_stone(plan)
	LapSpy_room_ceiling.lap("room_ceiling:2389")
	if broken:
		LapSpy_room_ceiling.lap("room_ceiling:2390")
		build_broken(surface, stone if painted else surface, plan, uv, painted, broken_gaps(plan))
	LapSpy_room_ceiling.lap("room_ceiling:2391")
	for i: int in range(0 if broken else xs.size() - 1):
		LapSpy_room_ceiling.lap("room_ceiling:2392")
		for j: int in range(zs.size() - 1):
			LapSpy_room_ceiling.lap("room_ceiling:2393")
			if cut and hole.has_point(Vector2((xs[i] + xs[i + 1]) / 2.0, (zs[j] + zs[j + 1]) / 2.0)):
				LapSpy_room_ceiling.lap("room_ceiling:2394")
				continue
			LapSpy_room_ceiling.lap("room_ceiling:2395")
			var shade: float = 1.0 if painted else 0.88 + 0.10 * (lattice(seed, i, j) * 0.5 + 0.5)
			LapSpy_room_ceiling.lap("room_ceiling:2396")
			dome_quad(surface, points[i][j], points[i + 1][j], points[i + 1][j + 1], points[i][j + 1],
				uvs[i][j], uvs[i + 1][j], uvs[i + 1][j + 1], uvs[i][j + 1], Color(shade, shade, shade))
	LapSpy_room_ceiling.lap("room_ceiling:2398")
	var target: SurfaceTool = stone if painted else surface
	LapSpy_room_ceiling.lap("room_ceiling:2399")
	var end_colour := Color(0.78, 0.78, 0.78)
	LapSpy_room_ceiling.lap("room_ceiling:2400")
	var half: float = Grid.SIZE / 2.0
	LapSpy_room_ceiling.lap("room_ceiling:2401")
	var edge: float = float(plan["edge"])
	LapSpy_room_ceiling.lap("room_ceiling:2402")
	for side: int in range(4):
		LapSpy_room_ceiling.lap("room_ceiling:2403")
		if side_of(plan, side) != MOUTH:
			LapSpy_room_ceiling.lap("room_ceiling:2404")
			continue
		LapSpy_room_ceiling.lap("room_ceiling:2405")
		var line: Array[Vector3] = []
		LapSpy_room_ceiling.lap("room_ceiling:2406")
		for k: int in range(DOME_STEPS + 1):
			LapSpy_room_ceiling.lap("room_ceiling:2407")
			line.append(on_side(side, -half + Grid.SIZE * k / DOME_STEPS, edge))
		LapSpy_room_ceiling.lap("room_ceiling:2408")
		face_side(target, plan, side, line, crown + FACE_OVER, end_colour, uv)
	LapSpy_room_ceiling.lap("room_ceiling:2409")
	if cut:
		LapSpy_room_ceiling.lap("room_ceiling:2410")
		var walls: Array[Array] = []
		LapSpy_room_ceiling.lap("room_ceiling:2411")
		for side: int in range(4):
			LapSpy_room_ceiling.lap("room_ceiling:2412")
			var foot: Array[Vector3] = []
			LapSpy_room_ceiling.lap("room_ceiling:2413")
			var fixed: float = [hole.position.x, hole.position.y, hole.end.x, hole.end.y][side]
			LapSpy_room_ceiling.lap("room_ceiling:2414")
			var lines: PackedFloat32Array = zs if side % 2 == 0 else xs
			LapSpy_room_ceiling.lap("room_ceiling:2415")
			var lo: float = hole.position.y if side % 2 == 0 else hole.position.x
			LapSpy_room_ceiling.lap("room_ceiling:2416")
			var hi: float = hole.end.y if side % 2 == 0 else hole.end.x
			LapSpy_room_ceiling.lap("room_ceiling:2417")
			for at: float in lines:
				LapSpy_room_ceiling.lap("room_ceiling:2418")
				if at < lo - 0.001 or at > hi + 0.001:
					LapSpy_room_ceiling.lap("room_ceiling:2419")
					continue
				LapSpy_room_ceiling.lap("room_ceiling:2420")
				var pt: Vector3 = Vector3(fixed, 0.0, at) if side % 2 == 0 else Vector3(at, 0.0, fixed)
				LapSpy_room_ceiling.lap("room_ceiling:2421")
				pt.y = dome_height(plan, pt.x, pt.z)
				LapSpy_room_ceiling.lap("room_ceiling:2422")
				foot.append(pt)
			LapSpy_room_ceiling.lap("room_ceiling:2423")
			walls.append(foot)
		LapSpy_room_ceiling.lap("room_ceiling:2424")
		add_shaft(target, plan, walls, end_colour, uv)

static func vault_height(plan: Dictionary, across: float) -> float:
	LapSpy_room_ceiling.lap("room_ceiling:2427")
	return profile(float(plan["edge"]), float(plan["rise"]), plan.get("hall", Rect2()), 0, 0.0, across)

const COURSES: int = 12
const RIB_RECESS := 0.02

static func rib_depth(plan: Dictionary) -> float:
	LapSpy_room_ceiling.lap("room_ceiling:2433")
	if TypedRead.flag(plan, "painted"):
		LapSpy_room_ceiling.lap("room_ceiling:2434")
		return 0.35
	LapSpy_room_ceiling.lap("room_ceiling:2435")
	return 0.4 if TypedRead.flag(plan, "large") else 0.26

static func ribbed(plan: Dictionary) -> bool:
	LapSpy_room_ceiling.lap("room_ceiling:2438")
	return TypedRead.flag(plan, "dwarven") and not TypedRead.flag(plan, "unseen") and not TypedRead.flag(plan, "domed") \
		and not TypedRead.flag(look_row(TypedRead.text(plan, "look")), "plain")

static func rib_width(plan: Dictionary) -> float:
	LapSpy_room_ceiling.lap("room_ceiling:2442")
	if TypedRead.flag(plan, "painted"):
		LapSpy_room_ceiling.lap("room_ceiling:2443")
		return 0.9
	LapSpy_room_ceiling.lap("room_ceiling:2444")
	return 0.8 if TypedRead.flag(plan, "large") else 0.55

static func rib_spans(plan: Dictionary, rib_x: float, gone: Array[PackedVector2Array]) -> Array[Vector2]:
	LapSpy_room_ceiling.lap("room_ceiling:2447")
	var half := Grid.SIZE * 0.5
	LapSpy_room_ceiling.lap("room_ceiling:2448")
	var hole: Rect2 = plan["hole"]
	LapSpy_room_ceiling.lap("room_ceiling:2449")
	var width := rib_width(plan)
	LapSpy_room_ceiling.lap("room_ceiling:2450")
	var spans: Array[Vector2] = [Vector2(-half, half)]
	LapSpy_room_ceiling.lap("room_ceiling:2451")
	if not gone.is_empty():
		LapSpy_room_ceiling.lap("room_ceiling:2452")
		spans.clear()
		LapSpy_room_ceiling.lap("room_ceiling:2453")
		for held: Vector2 in BrokenVault.held_runs(gone, Vector2(rib_x, -half), Vector2(rib_x, half), Vector2(width / 2.0, 0.0)):
			LapSpy_room_ceiling.lap("room_ceiling:2454")
			spans.append(held - Vector2(half, half))
		LapSpy_room_ceiling.lap("room_ceiling:2455")
		if absf(rib_x) > half - width and not BrokenVault.standing(gone, Vector2(signf(rib_x) * (half - 0.01), 0.0)):
			LapSpy_room_ceiling.lap("room_ceiling:2456")
			spans.clear()
	LapSpy_room_ceiling.lap("room_ceiling:2457")
	if hole.has_area() and rib_x + width * 0.5 > hole.position.x and rib_x - width * 0.5 < hole.end.x:
		LapSpy_room_ceiling.lap("room_ceiling:2458")
		var parted: Array[Vector2] = []
		LapSpy_room_ceiling.lap("room_ceiling:2459")
		for span: Vector2 in spans:
			LapSpy_room_ceiling.lap("room_ceiling:2460")
			if span.x < hole.position.y:
				LapSpy_room_ceiling.lap("room_ceiling:2461")
				parted.append(Vector2(span.x, minf(span.y, hole.position.y)))
			LapSpy_room_ceiling.lap("room_ceiling:2462")
			if span.y > hole.end.y:
				LapSpy_room_ceiling.lap("room_ceiling:2463")
				parted.append(Vector2(maxf(span.x, hole.end.y), span.y))
		LapSpy_room_ceiling.lap("room_ceiling:2464")
		spans = parted
	LapSpy_room_ceiling.lap("room_ceiling:2465")
	return spans

static func rib_course(span: Vector2, course: int) -> Vector2:
	LapSpy_room_ceiling.lap("room_ceiling:2468")
	var half := Grid.SIZE * 0.5
	LapSpy_room_ceiling.lap("room_ceiling:2469")
	var z0 := -half + Grid.SIZE * course / COURSES
	LapSpy_room_ceiling.lap("room_ceiling:2470")
	var z1 := -half + Grid.SIZE * (course + 1) / COURSES
	LapSpy_room_ceiling.lap("room_ceiling:2471")
	var run := Vector2(maxf(z0, span.x), minf(z1, span.y))
	LapSpy_room_ceiling.lap("room_ceiling:2472")
	return run if run.y - run.x >= 0.01 else Vector2.ZERO

static func bearing_height(plan: Dictionary, point: Vector3, vault: float) -> float:
	LapSpy_room_ceiling.lap("room_ceiling:2475")
	for station: float in DwarvenHall.interior_ribs(plan):
		LapSpy_room_ceiling.lap("room_ceiling:2476")
		if absf(point.x - station) >= 0.0001:
			LapSpy_room_ceiling.lap("room_ceiling:2477")
			continue
		LapSpy_room_ceiling.lap("room_ceiling:2478")
		var gone: Array[PackedVector2Array] = []
		LapSpy_room_ceiling.lap("room_ceiling:2479")
		if broken_stone(plan):
			LapSpy_room_ceiling.lap("room_ceiling:2480")
			gone = broken_gaps(plan)
		LapSpy_room_ceiling.lap("room_ceiling:2481")
		for span: Vector2 in rib_spans(plan, station, gone):
			LapSpy_room_ceiling.lap("room_ceiling:2482")
			for s: int in COURSES:
				LapSpy_room_ceiling.lap("room_ceiling:2483")
				var run := rib_course(span, s)
				LapSpy_room_ceiling.lap("room_ceiling:2484")
				if run == Vector2.ZERO or point.z < run.x or point.z > run.y:
					LapSpy_room_ceiling.lap("room_ceiling:2485")
					continue
				LapSpy_room_ceiling.lap("room_ceiling:2486")
				var share := (point.z - run.x) / (run.y - run.x)
				LapSpy_room_ceiling.lap("room_ceiling:2487")
				return lerpf(vault_height(plan, run.x), vault_height(plan, run.y), share) - RIB_RECESS - rib_depth(plan)
	LapSpy_room_ceiling.lap("room_ceiling:2488")
	return vault


static func course_height(plan: Dictionary, across: float) -> float:
	LapSpy_room_ceiling.lap("room_ceiling:2492")
	var half: float = Grid.SIZE / 2.0
	LapSpy_room_ceiling.lap("room_ceiling:2493")
	var width: float = Grid.SIZE / COURSES
	LapSpy_room_ceiling.lap("room_ceiling:2494")
	var course: int = clampi(floori((across + half) / width), 0, COURSES - 1)
	LapSpy_room_ceiling.lap("room_ceiling:2495")
	var z0: float = -half + width * course
	LapSpy_room_ceiling.lap("room_ceiling:2496")
	return lerpf(vault_height(plan, z0), vault_height(plan, z0 + width), (across - z0) / width)

static func hewn_block(surface: SurfaceTool, piece: Rect2, z0: float, h0: float, z1: float, h1: float,
		shade: float, uv: Vector2) -> void:
	LapSpy_room_ceiling.lap("room_ceiling:2500")
	var a := lerpf(h0, h1, (piece.position.y - z0) / (z1 - z0))
	LapSpy_room_ceiling.lap("room_ceiling:2501")
	var b := lerpf(h0, h1, (piece.end.y - z0) / (z1 - z0))
	LapSpy_room_ceiling.lap("room_ceiling:2502")
	var ring: Array[Vector3] = [Vector3(piece.position.x, a, piece.position.y), Vector3(piece.end.x, a, piece.position.y),
		Vector3(piece.end.x, b, piece.end.y), Vector3(piece.position.x, b, piece.end.y)]
	LapSpy_room_ceiling.lap("room_ceiling:2504")
	var cut := Vector3(piece.get_center().x + (shade - 0.93) * piece.size.x, (a + b) * 0.5 - 0.085, piece.get_center().y)
	LapSpy_room_ceiling.lap("room_ceiling:2505")
	for i: int in 4:
		LapSpy_room_ceiling.lap("room_ceiling:2506")
		triangle(surface, ring[i], ring[(i + 1) % 4], cut, Vector3.DOWN, Color(shade, shade, shade), uv)

static func build_vault(surface: SurfaceTool, plan: Dictionary, uv: Vector2, stone: SurfaceTool = null) -> void:
	LapSpy_room_ceiling.lap("room_ceiling:2509")
	var hole: Rect2 = plan["hole"]
	LapSpy_room_ceiling.lap("room_ceiling:2510")
	var gaps: Array[Rect2] = left_out(plan)
	LapSpy_room_ceiling.lap("room_ceiling:2511")
	var half: float = Grid.SIZE / 2.0
	LapSpy_room_ceiling.lap("room_ceiling:2512")
	var plain: bool = bool(look_row(str(plan.get("look", ""))).get("plain", false))
	LapSpy_room_ceiling.lap("room_ceiling:2513")
	var picture: bool = not str(plan.get("picture", "")).is_empty()
	LapSpy_room_ceiling.lap("room_ceiling:2514")
	var carved := bool(plan.get("dwarven", false))
	LapSpy_room_ceiling.lap("room_ceiling:2515")
	var block: float = Grid.SIZE / 6.0 if carved else 2.0
	LapSpy_room_ceiling.lap("room_ceiling:2516")
	var joint: float = 0.028 if carved else 0.05
	LapSpy_room_ceiling.lap("room_ceiling:2517")
	var seed: int = int(plan["variant"]) * 104729 + 3
	LapSpy_room_ceiling.lap("room_ceiling:2518")
	var bed := Color(0.55, 0.55, 0.55)
	LapSpy_room_ceiling.lap("room_ceiling:2519")
	var edge: float = float(plan["edge"])
	LapSpy_room_ceiling.lap("room_ceiling:2520")
	var crown: float = maxf(vault_height(plan, 0.0), maxf(vault_height(plan, -half), vault_height(plan, half)))
	LapSpy_room_ceiling.lap("room_ceiling:2521")
	var broken: bool = broken_stone(plan)
	LapSpy_room_ceiling.lap("room_ceiling:2522")
	var gone: Array[PackedVector2Array] = []
	LapSpy_room_ceiling.lap("room_ceiling:2523")
	if broken:
		LapSpy_room_ceiling.lap("room_ceiling:2524")
		gone = broken_gaps(plan)
		LapSpy_room_ceiling.lap("room_ceiling:2525")
		build_broken(surface, stone if stone != null else surface, plan, uv, stone != null, gone)
		LapSpy_room_ceiling.lap("room_ceiling:2526")
		if stone != null:
			LapSpy_room_ceiling.lap("room_ceiling:2527")
			surface = stone
	elif stone != null or picture:
		LapSpy_room_ceiling.lap("room_ceiling:2529")
		for course: int in range(COURSES):
			LapSpy_room_ceiling.lap("room_ceiling:2530")
			var z0: float = -half + Grid.SIZE * course / COURSES
			LapSpy_room_ceiling.lap("room_ceiling:2531")
			var z1: float = -half + Grid.SIZE * (course + 1) / COURSES
			LapSpy_room_ceiling.lap("room_ceiling:2532")
			for piece: Rect2 in pieces_of(-half, half, z0, z1, across(gaps, z0, z1)):
				LapSpy_room_ceiling.lap("room_ceiling:2533")
				strip(surface, piece, z0, vault_height(plan, z0), z1, vault_height(plan, z1), Color.WHITE, uv)
		LapSpy_room_ceiling.lap("room_ceiling:2534")
		if stone != null:
			LapSpy_room_ceiling.lap("room_ceiling:2535")
			surface = stone
	LapSpy_room_ceiling.lap("room_ceiling:2536")
	for course: int in range(COURSES if stone == null and not picture and not broken else 0):
		LapSpy_room_ceiling.lap("room_ceiling:2537")
		var z0: float = -half + Grid.SIZE * course / COURSES
		LapSpy_room_ceiling.lap("room_ceiling:2538")
		var z1: float = -half + Grid.SIZE * (course + 1) / COURSES
		LapSpy_room_ceiling.lap("room_ceiling:2539")
		var h0: float = vault_height(plan, z0)
		LapSpy_room_ceiling.lap("room_ceiling:2540")
		var h1: float = vault_height(plan, z1)
		LapSpy_room_ceiling.lap("room_ceiling:2541")
		var stagger: float = block / 2.0 if course % 2 == 1 else 0.0
		LapSpy_room_ceiling.lap("room_ceiling:2542")
		var x: float = -half - stagger
		LapSpy_room_ceiling.lap("room_ceiling:2543")
		var index: int = 0
		LapSpy_room_ceiling.lap("room_ceiling:2544")
		var near: Array[Rect2] = across(gaps, z0, z1)
		LapSpy_room_ceiling.lap("room_ceiling:2545")
		while x < half:
			LapSpy_room_ceiling.lap("room_ceiling:2546")
			var x0: float = maxf(x, -half)
			LapSpy_room_ceiling.lap("room_ceiling:2547")
			var x1: float = minf(x + block, half)
			LapSpy_room_ceiling.lap("room_ceiling:2548")
			x += block
			LapSpy_room_ceiling.lap("room_ceiling:2549")
			index += 1
			LapSpy_room_ceiling.lap("room_ceiling:2550")
			if x1 - x0 < 0.05:
				LapSpy_room_ceiling.lap("room_ceiling:2551")
				continue
			LapSpy_room_ceiling.lap("room_ceiling:2552")
			for piece: Rect2 in pieces_of(x0, x1, z0, z1, near):
				LapSpy_room_ceiling.lap("room_ceiling:2553")
				strip(surface, piece, z0, h0 + 0.05, z1, h1 + 0.05, bed, uv)
			LapSpy_room_ceiling.lap("room_ceiling:2554")
			var shade: float = 0.84 + 0.18 * (lattice(seed, course, index) * 0.5 + 0.5)
			LapSpy_room_ceiling.lap("room_ceiling:2555")
			var sink: float = (0.13 if carved else 0.03) * (lattice(seed + 1, course, index) * 0.5 + 0.5)
			LapSpy_room_ceiling.lap("room_ceiling:2556")
			var bz0: float = z0 + joint
			LapSpy_room_ceiling.lap("room_ceiling:2557")
			var bz1: float = z1 - joint
			LapSpy_room_ceiling.lap("room_ceiling:2558")
			var bh0: float = vault_height(plan, bz0) - sink
			LapSpy_room_ceiling.lap("room_ceiling:2559")
			var bh1: float = vault_height(plan, bz1) - sink
			LapSpy_room_ceiling.lap("room_ceiling:2560")
			for piece: Rect2 in pieces_of(x0 + joint, x1 - joint, bz0, bz1, near):
				LapSpy_room_ceiling.lap("room_ceiling:2561")
				if carved:
					LapSpy_room_ceiling.lap("room_ceiling:2562")
					hewn_block(surface, piece, bz0, bh0, bz1, bh1, shade, uv)
				else:
					LapSpy_room_ceiling.lap("room_ceiling:2564")
					strip(surface, piece, bz0, bh0, bz1, bh1, Color(shade, shade, shade), uv)
	LapSpy_room_ceiling.lap("room_ceiling:2565")
	var end_colour := Color(0.78, 0.78, 0.78)
	LapSpy_room_ceiling.lap("room_ceiling:2566")
	var through: Array = plan.get("through", [])
	LapSpy_room_ceiling.lap("room_ceiling:2567")
	for side: int in [0, 2]:
		LapSpy_room_ceiling.lap("room_ceiling:2568")
		var shaft := Vector2(hole.position.y, hole.end.y) if hole_touches(hole, side) else Vector2.ZERO
		LapSpy_room_ceiling.lap("room_ceiling:2569")
		var state: String = side_of(plan, side)
		LapSpy_room_ceiling.lap("room_ceiling:2570")
		if state == OPEN and side < through.size() and bool(through[side]):
			LapSpy_room_ceiling.lap("room_ceiling:2571")
			continue
		LapSpy_room_ceiling.lap("room_ceiling:2572")
		var end: float = -half if side == 0 else half
		LapSpy_room_ceiling.lap("room_ceiling:2573")
		var low: float = edge - (NOTCH_DEEP if broken else 0.3) if state == WALL else edge
		LapSpy_room_ceiling.lap("room_ceiling:2574")
		for s: int in range(COURSES):
			LapSpy_room_ceiling.lap("room_ceiling:2575")
			var z0: float = -half + Grid.SIZE * s / COURSES
			LapSpy_room_ceiling.lap("room_ceiling:2576")
			var z1: float = -half + Grid.SIZE * (s + 1) / COURSES
			LapSpy_room_ceiling.lap("room_ceiling:2577")
			var marks: PackedFloat32Array = [z0, (z0 + z1) / 2.0, z1] if broken else PackedFloat32Array([z0, z1])
			LapSpy_room_ceiling.lap("room_ceiling:2578")
			for cut: float in [shaft.x, shaft.y]:
				LapSpy_room_ceiling.lap("room_ceiling:2579")
				if cut > z0 + 0.01 and cut < z1 - 0.01:
					LapSpy_room_ceiling.lap("room_ceiling:2580")
					marks.append(cut)
			LapSpy_room_ceiling.lap("room_ceiling:2581")
			marks.sort()
			LapSpy_room_ceiling.lap("room_ceiling:2582")
			for m: int in range(marks.size() - 1):
				LapSpy_room_ceiling.lap("room_ceiling:2583")
				var za: float = marks[m]
				LapSpy_room_ceiling.lap("room_ceiling:2584")
				var zb: float = marks[m + 1]
				LapSpy_room_ceiling.lap("room_ceiling:2585")
				if broken and not BrokenVault.standing(gone, Vector2(end * 0.999, (za + zb) / 2.0)):
					LapSpy_room_ceiling.lap("room_ceiling:2586")
					continue
				LapSpy_room_ceiling.lap("room_ceiling:2587")
				var toward := Vector3(-signf(end), 0.0, 0.0)
				LapSpy_room_ceiling.lap("room_ceiling:2588")
				if (za + zb) / 2.0 > shaft.x and (za + zb) / 2.0 < shaft.y:
					LapSpy_room_ceiling.lap("room_ceiling:2589")
					under_shaft(surface, plan, end, low, Vector2(za, zb), toward, end_colour, uv)
					LapSpy_room_ceiling.lap("room_ceiling:2590")
					continue
				LapSpy_room_ceiling.lap("room_ceiling:2591")
				quad(surface, Vector3(end, low, za), Vector3(end, low, zb), Vector3(end, vault_height(plan, zb) + 0.05, zb),
					Vector3(end, vault_height(plan, za) + 0.05, za), toward, end_colour, uv)
	LapSpy_room_ceiling.lap("room_ceiling:2593")
	if broken:
		LapSpy_room_ceiling.lap("room_ceiling:2594")
		close_notches(surface, plan, uv, gone, end_colour)
	LapSpy_room_ceiling.lap("room_ceiling:2595")
	for side: int in range(4):
		LapSpy_room_ceiling.lap("room_ceiling:2596")
		if side_of(plan, side) != MOUTH:
			LapSpy_room_ceiling.lap("room_ceiling:2597")
			continue
		LapSpy_room_ceiling.lap("room_ceiling:2598")
		var line: Array[Vector3] = []
		LapSpy_room_ceiling.lap("room_ceiling:2599")
		for k: int in range(COURSES + 1):
			LapSpy_room_ceiling.lap("room_ceiling:2600")
			line.append(on_side(side, -half + Grid.SIZE * k / COURSES, edge))
		LapSpy_room_ceiling.lap("room_ceiling:2601")
		face_side(surface, plan, side, line, crown + FACE_OVER, end_colour, uv)
	LapSpy_room_ceiling.lap("room_ceiling:2602")
	if plain:
		LapSpy_room_ceiling.lap("room_ceiling:2603")
		if hole.has_area():
			LapSpy_room_ceiling.lap("room_ceiling:2604")
			add_shaft(surface, plan, vault_feet(plan, hole), end_colour, uv)
		LapSpy_room_ceiling.lap("room_ceiling:2605")
		return
	LapSpy_room_ceiling.lap("room_ceiling:2606")
	var width := rib_width(plan)
	LapSpy_room_ceiling.lap("room_ceiling:2607")
	var depth := rib_depth(plan)
	LapSpy_room_ceiling.lap("room_ceiling:2608")
	var rib_colour := Color(0.97, 0.97, 0.97)
	LapSpy_room_ceiling.lap("room_ceiling:2609")
	var ribs: Array[float] = [-half + width / 2.0, half - width / 2.0]
	LapSpy_room_ceiling.lap("room_ceiling:2610")
	var interior := DwarvenHall.interior_ribs(plan)
	LapSpy_room_ceiling.lap("room_ceiling:2611")
	ribs.append_array(interior)
	LapSpy_room_ceiling.lap("room_ceiling:2612")
	for rib_x: float in ribs:
		LapSpy_room_ceiling.lap("room_ceiling:2613")
		if carved:
			LapSpy_room_ceiling.lap("room_ceiling:2614")
			if bool(plan.get("ruby", false)) and not hole.has_area() and rib_x in interior:
				LapSpy_room_ceiling.lap("room_ceiling:2615")
				var apex := Vector3(rib_x, vault_height(plan, 0.0) - depth - RIB_RECESS, 0.0)
				LapSpy_room_ceiling.lap("room_ceiling:2616")
				surface.set_uv(uv)
				LapSpy_room_ceiling.lap("room_ceiling:2617")
				DwarvenHall.block(surface, apex, Vector3(width + 0.2, 0.62, 0.72), 0.74)
				LapSpy_room_ceiling.lap("room_ceiling:2618")
				for normal: Vector3 in [Vector3.LEFT, Vector3.RIGHT]:
					LapSpy_room_ceiling.lap("room_ceiling:2619")
					DwarvenHall.ruby(surface, apex + normal * (width * 0.5 + 0.1) - Vector3.UP * 0.29, normal, 0.58, 0.54)
			LapSpy_room_ceiling.lap("room_ceiling:2620")
			for side: int in [1, 3]:
				LapSpy_room_ceiling.lap("room_ceiling:2621")
				if not DwarvenHall.bears(plan, side):
					LapSpy_room_ceiling.lap("room_ceiling:2622")
					continue
				LapSpy_room_ceiling.lap("room_ceiling:2623")
				var hand := -1.0 if side == 1 else 1.0
				LapSpy_room_ceiling.lap("room_ceiling:2624")
				var y := vault_height(plan, hand * half) - depth - RIB_RECESS
				LapSpy_room_ceiling.lap("room_ceiling:2625")
				var inner := hand * (half - 1.25)
				LapSpy_room_ceiling.lap("room_ceiling:2626")
				var lift := course_height(plan, inner) - vault_height(plan, hand * half)
				LapSpy_room_ceiling.lap("room_ceiling:2627")
				if lift > 0.001:
					LapSpy_room_ceiling.lap("room_ceiling:2628")
					var left := Vector3(rib_x - width * 0.5, y, inner)
					LapSpy_room_ceiling.lap("room_ceiling:2629")
					var right := left + Vector3.RIGHT * width
					LapSpy_room_ceiling.lap("room_ceiling:2630")
					var up := Vector3.UP * lift
					LapSpy_room_ceiling.lap("room_ceiling:2631")
					var back := Vector3.BACK * hand * 1.25
					LapSpy_room_ceiling.lap("room_ceiling:2632")
					quad(surface, left, right, right + up, left + up, -back, rib_colour, uv)
					LapSpy_room_ceiling.lap("room_ceiling:2633")
					triangle(surface, left, left + up, left + back, Vector3.LEFT, rib_colour * 0.9, uv)
					LapSpy_room_ceiling.lap("room_ceiling:2634")
					triangle(surface, right, right + up, right + back, Vector3.RIGHT, rib_colour * 0.9, uv)
				LapSpy_room_ceiling.lap("room_ceiling:2635")
				var stand := DwarvenHall.pier_foot(plan, side, rib_x) if rib_x in interior else NAN
				LapSpy_room_ceiling.lap("room_ceiling:2636")
				if not is_nan(stand):
					LapSpy_room_ceiling.lap("room_ceiling:2637")
					var projection := half - DwarvenHall.PIER_FACE
					LapSpy_room_ceiling.lap("room_ceiling:2638")
					var foot := Vector3(rib_x, stand, hand * (half - projection * 0.5))
					LapSpy_room_ceiling.lap("room_ceiling:2639")
					surface.set_uv(uv)
					LapSpy_room_ceiling.lap("room_ceiling:2640")
					DwarvenHall.support(surface, foot, y - 0.64 - stand, DwarvenHall.PILASTER_WIDTH, projection, true, Vector3.FORWARD * hand)
					LapSpy_room_ceiling.lap("room_ceiling:2641")
					if bool(plan.get("ruby", false)):
						LapSpy_room_ceiling.lap("room_ceiling:2642")
						var collar := DwarvenHall.end_height(y - 0.64 - stand)
						LapSpy_room_ceiling.lap("room_ceiling:2643")
						var jewel := foot + Vector3.UP * collar + Vector3.FORWARD * hand * projection * 0.36
						LapSpy_room_ceiling.lap("room_ceiling:2644")
						DwarvenHall.ruby(surface, jewel, Vector3.FORWARD * hand, y - 0.64 - stand - 2.0 * collar, 0.45)
				LapSpy_room_ceiling.lap("room_ceiling:2645")
				for tier: int in 3:
					LapSpy_room_ceiling.lap("room_ceiling:2646")
					var reach := 1.25 - tier * 0.22
					LapSpy_room_ceiling.lap("room_ceiling:2647")
					var span := minf(width + 0.36 - tier * 0.1, 2.0 * (half - absf(rib_x)))
					LapSpy_room_ceiling.lap("room_ceiling:2648")
					var centre := Vector3(rib_x, y - 0.105 - tier * 0.22, hand * (half - reach * 0.5))
					LapSpy_room_ceiling.lap("room_ceiling:2649")
					surface.set_uv(uv)
					LapSpy_room_ceiling.lap("room_ceiling:2650")
					DwarvenHall.block(surface, centre, Vector3(span, 0.22, reach), 0.93 - tier * 0.08)
		LapSpy_room_ceiling.lap("room_ceiling:2651")
		var l: float = rib_x - width / 2.0
		LapSpy_room_ceiling.lap("room_ceiling:2652")
		var r: float = rib_x + width / 2.0
		LapSpy_room_ceiling.lap("room_ceiling:2653")
		var spans := rib_spans(plan, rib_x, gone)
		LapSpy_room_ceiling.lap("room_ceiling:2654")
		for s: int in range(COURSES):
			LapSpy_room_ceiling.lap("room_ceiling:2655")
			for span: Vector2 in spans:
				LapSpy_room_ceiling.lap("room_ceiling:2656")
				var run := rib_course(span, s)
				LapSpy_room_ceiling.lap("room_ceiling:2657")
				if run == Vector2.ZERO:
					LapSpy_room_ceiling.lap("room_ceiling:2658")
					continue
				LapSpy_room_ceiling.lap("room_ceiling:2659")
				var h0: float = vault_height(plan, run.x) - RIB_RECESS
				LapSpy_room_ceiling.lap("room_ceiling:2660")
				var h1: float = vault_height(plan, run.y) - RIB_RECESS
				LapSpy_room_ceiling.lap("room_ceiling:2661")
				quad(surface, Vector3(l, h0 - depth, run.x), Vector3(r, h0 - depth, run.x),
					Vector3(r, h1 - depth, run.y), Vector3(l, h1 - depth, run.y), Vector3.DOWN, rib_colour, uv)
				LapSpy_room_ceiling.lap("room_ceiling:2663")
				quad(surface, Vector3(l, h0, run.x), Vector3(l, h0 - depth, run.x),
					Vector3(l, h1 - depth, run.y), Vector3(l, h1, run.y), Vector3.LEFT, rib_colour * 0.9, uv)
				LapSpy_room_ceiling.lap("room_ceiling:2665")
				quad(surface, Vector3(r, h0, run.x), Vector3(r, h0 - depth, run.x),
					Vector3(r, h1 - depth, run.y), Vector3(r, h1, run.y), Vector3.RIGHT, rib_colour * 0.9, uv)
				LapSpy_room_ceiling.lap("room_ceiling:2667")
				for end: int in range(2):
					LapSpy_room_ceiling.lap("room_ceiling:2668")
					var at: float = run[end]
					LapSpy_room_ceiling.lap("room_ceiling:2669")
					if absf(at) < half - 0.01 and is_equal_approx(at, span[end]):
						LapSpy_room_ceiling.lap("room_ceiling:2670")
						var h: float = vault_height(plan, at) - RIB_RECESS
						LapSpy_room_ceiling.lap("room_ceiling:2671")
						quad(surface, Vector3(l, h, at), Vector3(r, h, at), Vector3(r, h - depth, at),
							Vector3(l, h - depth, at), Vector3.BACK if end == 1 else Vector3.FORWARD, rib_colour * 0.85, uv)
	LapSpy_room_ceiling.lap("room_ceiling:2673")
	add_springing_ribs(surface, plan, uv, width, depth, rib_colour, gone)
	LapSpy_room_ceiling.lap("room_ceiling:2674")
	if hole.has_area():
		LapSpy_room_ceiling.lap("room_ceiling:2675")
		add_shaft(surface, plan, vault_feet(plan, hole), end_colour, uv)

const NOTCH_DEEP: float = 1.3

static func close_notches(surface: SurfaceTool, plan: Dictionary, uv: Vector2, gone: Array[PackedVector2Array], colour: Color) -> void:
	LapSpy_room_ceiling.lap("room_ceiling:2680")
	var half: float = Grid.SIZE / 2.0
	LapSpy_room_ceiling.lap("room_ceiling:2681")
	var edge: float = float(plan["edge"])
	LapSpy_room_ceiling.lap("room_ceiling:2682")
	var rows: Array[Array] = BrokenVault.by_row(int(plan["variant"]) % BUILT_VARIANTS, gone)
	LapSpy_room_ceiling.lap("room_ceiling:2683")
	for side: int in [1, 3]:
		LapSpy_room_ceiling.lap("room_ceiling:2684")
		if side_of(plan, side) != WALL:
			LapSpy_room_ceiling.lap("room_ceiling:2685")
			continue
		LapSpy_room_ceiling.lap("room_ceiling:2686")
		var at: float = (half - 0.04) * (-1.0 if side == 1 else 1.0)
		LapSpy_room_ceiling.lap("room_ceiling:2687")
		var opened: Array[Vector2] = []
		LapSpy_room_ceiling.lap("room_ceiling:2688")
		for gap: PackedVector2Array in rows[0 if side == 1 else BrokenVault.ROWS - 1]:
			LapSpy_room_ceiling.lap("room_ceiling:2689")
			opened.append(Vector2(gap[0].x, gap[1].x) if side == 1 else Vector2(gap[3].x, gap[2].x))
		LapSpy_room_ceiling.lap("room_ceiling:2690")
		for held: Vector2 in runs_less(Vector2(-half, half), opened):
			LapSpy_room_ceiling.lap("room_ceiling:2691")
			for span: Vector2 in side_spans(plan["hole"], side):
				LapSpy_room_ceiling.lap("room_ceiling:2692")
				var a: float = maxf(held.x, span.x)
				LapSpy_room_ceiling.lap("room_ceiling:2693")
				var b: float = minf(held.y, span.y)
				LapSpy_room_ceiling.lap("room_ceiling:2694")
				if b - a > 0.01:
					LapSpy_room_ceiling.lap("room_ceiling:2695")
					quad(surface, Vector3(a, edge - NOTCH_DEEP, at), Vector3(b, edge - NOTCH_DEEP, at), Vector3(b, edge + 0.05, at),
						Vector3(a, edge + 0.05, at), Vector3(0.0, 0.0, -signf(at)), colour, uv)

static func add_springing_ribs(surface: SurfaceTool, plan: Dictionary, uv: Vector2, width: float, depth: float,
		colour: Color, gone: Array[PackedVector2Array] = []) -> void:
	LapSpy_room_ceiling.lap("room_ceiling:2700")
	var half: float = Grid.SIZE / 2.0
	LapSpy_room_ceiling.lap("room_ceiling:2701")
	var hole: Rect2 = plan["hole"]
	LapSpy_room_ceiling.lap("room_ceiling:2702")
	var edge: float = float(plan["edge"])
	LapSpy_room_ceiling.lap("room_ceiling:2703")
	var low: float = edge - depth
	LapSpy_room_ceiling.lap("room_ceiling:2704")
	var reach: float = width * 0.8
	LapSpy_room_ceiling.lap("room_ceiling:2705")
	var haunch: float = reach + width
	LapSpy_room_ceiling.lap("room_ceiling:2706")
	for side: int in [1, 3]:
		LapSpy_room_ceiling.lap("room_ceiling:2707")
		if side_of(plan, side) != OPEN or side_runs_on(plan, side) or GradedHall.springs(plan, side):
			LapSpy_room_ceiling.lap("room_ceiling:2708")
			continue
		LapSpy_room_ceiling.lap("room_ceiling:2709")
		var outer: float = -half if side == 1 else half
		LapSpy_room_ceiling.lap("room_ceiling:2710")
		var inner: float = outer - signf(outer) * reach
		LapSpy_room_ceiling.lap("room_ceiling:2711")
		var far: float = outer - signf(outer) * haunch
		LapSpy_room_ceiling.lap("room_ceiling:2712")
		var top: float = vault_height(plan, far) + 0.02
		LapSpy_room_ceiling.lap("room_ceiling:2713")
		var inward := Vector3(0.0, 0.0, -signf(outer))
		LapSpy_room_ceiling.lap("room_ceiling:2714")
		var spans: Array[Vector2] = side_spans(hole, side)
		LapSpy_room_ceiling.lap("room_ceiling:2715")
		if not gone.is_empty():
			LapSpy_room_ceiling.lap("room_ceiling:2716")
			var held: Array[Vector2] = []
			LapSpy_room_ceiling.lap("room_ceiling:2717")
			for run: Vector2 in BrokenVault.held_runs(gone, Vector2(-half, outer * 0.9), Vector2(half, outer * 0.9), Vector2.ZERO):
				LapSpy_room_ceiling.lap("room_ceiling:2718")
				for span: Vector2 in spans:
					LapSpy_room_ceiling.lap("room_ceiling:2719")
					var shared := Vector2(maxf(span.x, run.x - half), minf(span.y, run.y - half))
					LapSpy_room_ceiling.lap("room_ceiling:2720")
					if shared.y - shared.x > 0.01:
						LapSpy_room_ceiling.lap("room_ceiling:2721")
						held.append(shared)
			LapSpy_room_ceiling.lap("room_ceiling:2722")
			spans = held
		LapSpy_room_ceiling.lap("room_ceiling:2723")
		for span: Vector2 in spans:
			LapSpy_room_ceiling.lap("room_ceiling:2724")
			var a: float = span.x
			LapSpy_room_ceiling.lap("room_ceiling:2725")
			var b: float = span.y
			LapSpy_room_ceiling.lap("room_ceiling:2726")
			quad(surface, Vector3(a, low, outer), Vector3(b, low, outer), Vector3(b, low, inner), Vector3(a, low, inner),
				Vector3.DOWN, colour, uv)
			LapSpy_room_ceiling.lap("room_ceiling:2728")
			quad(surface, Vector3(a, low, inner), Vector3(b, low, inner), Vector3(b, top, far), Vector3(a, top, far),
				inward + Vector3.DOWN, colour * 0.92, uv)
			LapSpy_room_ceiling.lap("room_ceiling:2730")
			quad(surface, Vector3(a, low, outer), Vector3(b, low, outer), Vector3(b, edge, outer), Vector3(a, edge, outer),
				-inward, colour * 0.9, uv)
			LapSpy_room_ceiling.lap("room_ceiling:2732")
			for end: float in [a, b]:
				LapSpy_room_ceiling.lap("room_ceiling:2733")
				var toward := Vector3(signf(end - (a + b) / 2.0), 0.0, 0.0)
				LapSpy_room_ceiling.lap("room_ceiling:2734")
				quad(surface, Vector3(end, low, outer), Vector3(end, low, inner), Vector3(end, top, far),
					Vector3(end, edge, outer), toward, colour * 0.85, uv)

static func under_shaft(surface: SurfaceTool, plan: Dictionary, end: float, low: float, run: Vector2, toward: Vector3, colour: Color, uv: Vector2) -> void:
	LapSpy_room_ceiling.lap("room_ceiling:2738")
	var from: float = course_height(plan, run.x) - SHAFT_FOOT
	LapSpy_room_ceiling.lap("room_ceiling:2739")
	var to: float = course_height(plan, run.y) - SHAFT_FOOT
	LapSpy_room_ceiling.lap("room_ceiling:2740")
	if maxf(from, to) <= low:
		LapSpy_room_ceiling.lap("room_ceiling:2741")
		return
	LapSpy_room_ceiling.lap("room_ceiling:2742")
	if minf(from, to) < low:
		LapSpy_room_ceiling.lap("room_ceiling:2743")
		var meets: float = lerpf(run.x, run.y, (low - from) / (to - from))
		LapSpy_room_ceiling.lap("room_ceiling:2744")
		run = Vector2(meets, run.y) if from < low else Vector2(run.x, meets)
	LapSpy_room_ceiling.lap("room_ceiling:2745")
	quad(surface, Vector3(end, low, run.x), Vector3(end, low, run.y), Vector3(end, maxf(to, low), run.y),
		Vector3(end, maxf(from, low), run.x), toward, colour, uv)

static func vault_feet(plan: Dictionary, hole: Rect2) -> Array[Array]:
	LapSpy_room_ceiling.lap("room_ceiling:2749")
	var half: float = Grid.SIZE / 2.0
	LapSpy_room_ceiling.lap("room_ceiling:2750")
	var width: float = Grid.SIZE / COURSES
	LapSpy_room_ceiling.lap("room_ceiling:2751")
	var across: PackedFloat32Array = [hole.position.y]
	LapSpy_room_ceiling.lap("room_ceiling:2752")
	for k: int in range(1, COURSES):
		LapSpy_room_ceiling.lap("room_ceiling:2753")
		var at: float = -half + width * k
		LapSpy_room_ceiling.lap("room_ceiling:2754")
		if at > hole.position.y + 0.01 and at < hole.end.y - 0.01:
			LapSpy_room_ceiling.lap("room_ceiling:2755")
			across.append(at)
	LapSpy_room_ceiling.lap("room_ceiling:2756")
	across.append(hole.end.y)
	LapSpy_room_ceiling.lap("room_ceiling:2757")
	var feet: Array[Array] = []
	LapSpy_room_ceiling.lap("room_ceiling:2758")
	for side: int in range(4):
		LapSpy_room_ceiling.lap("room_ceiling:2759")
		var foot: Array[Vector3] = []
		LapSpy_room_ceiling.lap("room_ceiling:2760")
		if side % 2 == 0:
			LapSpy_room_ceiling.lap("room_ceiling:2761")
			var x: float = hole.position.x if side == 0 else hole.end.x
			LapSpy_room_ceiling.lap("room_ceiling:2762")
			for z: float in across:
				LapSpy_room_ceiling.lap("room_ceiling:2763")
				foot.append(Vector3(x, course_height(plan, z), z))
		else:
			LapSpy_room_ceiling.lap("room_ceiling:2765")
			var z: float = hole.position.y if side == 1 else hole.end.y
			LapSpy_room_ceiling.lap("room_ceiling:2766")
			var h: float = course_height(plan, z)
			LapSpy_room_ceiling.lap("room_ceiling:2767")
			foot.append(Vector3(hole.position.x, h, z))
			LapSpy_room_ceiling.lap("room_ceiling:2768")
			foot.append(Vector3(hole.end.x, h, z))
		LapSpy_room_ceiling.lap("room_ceiling:2769")
		feet.append(foot)
	LapSpy_room_ceiling.lap("room_ceiling:2770")
	return feet

static func strip(surface: SurfaceTool, piece: Rect2, z0: float, h0: float, z1: float, h1: float,
		colour: Color, uv: Vector2) -> void:
	LapSpy_room_ceiling.lap("room_ceiling:2774")
	var a: float = lerpf(h0, h1, (piece.position.y - z0) / (z1 - z0))
	LapSpy_room_ceiling.lap("room_ceiling:2775")
	var b: float = lerpf(h0, h1, (piece.end.y - z0) / (z1 - z0))
	LapSpy_room_ceiling.lap("room_ceiling:2776")
	quad(surface, Vector3(piece.position.x, a, piece.position.y), Vector3(piece.end.x, a, piece.position.y),
		Vector3(piece.end.x, b, piece.end.y), Vector3(piece.position.x, b, piece.end.y), Vector3.DOWN, colour, uv)

static func build_timber(surface: SurfaceTool, plan: Dictionary) -> void:
	LapSpy_room_ceiling.lap("room_ceiling:2780")
	var hole: Rect2 = plan["hole"]
	LapSpy_room_ceiling.lap("room_ceiling:2781")
	var half: float = Grid.SIZE / 2.0
	LapSpy_room_ceiling.lap("room_ceiling:2782")
	var edge: float = float(plan["edge"])
	LapSpy_room_ceiling.lap("room_ceiling:2783")
	var seed: int = int(plan["variant"]) * 6007 + 11
	LapSpy_room_ceiling.lap("room_ceiling:2784")
	var board_colour: Color = plan.get("board", BOARD)
	LapSpy_room_ceiling.lap("room_ceiling:2785")
	var beam_colour: Color = plan.get("beam", BEAM)
	LapSpy_room_ceiling.lap("room_ceiling:2786")
	var gaps: Array[Rect2] = left_out(plan)
	LapSpy_room_ceiling.lap("room_ceiling:2787")
	var width := float(Grid.SIZE) / PLANKS
	LapSpy_room_ceiling.lap("room_ceiling:2788")
	var length := 8.0
	LapSpy_room_ceiling.lap("room_ceiling:2789")
	var gap := 0.006
	LapSpy_room_ceiling.lap("room_ceiling:2790")
	for p: int in range(PLANKS):
		LapSpy_room_ceiling.lap("room_ceiling:2791")
		var z0: float = -half + p * width
		LapSpy_room_ceiling.lap("room_ceiling:2792")
		var z1: float = z0 + width
		LapSpy_room_ceiling.lap("room_ceiling:2793")
		var stagger := 2.0 + 4.0 * posmod(p + int(plan["variant"]), 2)
		LapSpy_room_ceiling.lap("room_ceiling:2794")
		var x: float = -half - stagger
		LapSpy_room_ceiling.lap("room_ceiling:2795")
		var index: int = 0
		LapSpy_room_ceiling.lap("room_ceiling:2796")
		var near: Array[Rect2] = across(gaps, z0, z1)
		LapSpy_room_ceiling.lap("room_ceiling:2797")
		while x < half:
			LapSpy_room_ceiling.lap("room_ceiling:2798")
			var x0: float = maxf(x, -half)
			LapSpy_room_ceiling.lap("room_ceiling:2799")
			var x1: float = minf(x + length, half)
			LapSpy_room_ceiling.lap("room_ceiling:2800")
			x += length
			LapSpy_room_ceiling.lap("room_ceiling:2801")
			index += 1
			LapSpy_room_ceiling.lap("room_ceiling:2802")
			if x1 - x0 < 0.05:
				LapSpy_room_ceiling.lap("room_ceiling:2803")
				continue
			LapSpy_room_ceiling.lap("room_ceiling:2804")
			for piece: Rect2 in pieces_of(x0, x1, z0, z1, near):
				LapSpy_room_ceiling.lap("room_ceiling:2805")
				strip(surface, piece, z0, edge + 0.03, z1, edge + 0.03, GAP, Vector2.ZERO)
			LapSpy_room_ceiling.lap("room_ceiling:2806")
			var shade: float = 0.82 + 0.26 * (lattice(seed, p, index) * 0.5 + 0.5)
			LapSpy_room_ceiling.lap("room_ceiling:2807")
			for piece: Rect2 in pieces_of(x0 + gap, x1 - gap, z0 + gap, z1 - gap, near):
				LapSpy_room_ceiling.lap("room_ceiling:2808")
				strip(surface, piece, z0, edge, z1, edge, board_colour * shade, Vector2.RIGHT)
	LapSpy_room_ceiling.lap("room_ceiling:2809")
	var beam_width: float = 0.42
	LapSpy_room_ceiling.lap("room_ceiling:2810")
	var beam_depth: float = 0.48
	LapSpy_room_ceiling.lap("room_ceiling:2811")
	for beam: int in range(4):
		LapSpy_room_ceiling.lap("room_ceiling:2812")
		var bx: float = -6.0 + beam * 4.0
		LapSpy_room_ceiling.lap("room_ceiling:2813")
		var l: float = bx - beam_width / 2.0
		LapSpy_room_ceiling.lap("room_ceiling:2814")
		var r: float = bx + beam_width / 2.0
		LapSpy_room_ceiling.lap("room_ceiling:2815")
		var shade: float = 0.85 + 0.2 * (lattice(seed + 1, beam, 0) * 0.5 + 0.5)
		LapSpy_room_ceiling.lap("room_ceiling:2816")
		var colour: Color = beam_colour * shade
		LapSpy_room_ceiling.lap("room_ceiling:2817")
		var bottom: float = edge - beam_depth
		LapSpy_room_ceiling.lap("room_ceiling:2818")
		var crossed: bool = hole.has_area() and r > hole.position.x and l < hole.end.x
		LapSpy_room_ceiling.lap("room_ceiling:2819")
		for s: int in range(16):
			LapSpy_room_ceiling.lap("room_ceiling:2820")
			var z0: float = -half + s
			LapSpy_room_ceiling.lap("room_ceiling:2821")
			var z1: float = z0 + 1.0
			LapSpy_room_ceiling.lap("room_ceiling:2822")
			var runs: Array[Vector2] = [Vector2(z0, z1)]
			LapSpy_room_ceiling.lap("room_ceiling:2823")
			if crossed:
				LapSpy_room_ceiling.lap("room_ceiling:2824")
				runs.clear()
				LapSpy_room_ceiling.lap("room_ceiling:2825")
				if z0 < hole.position.y:
					LapSpy_room_ceiling.lap("room_ceiling:2826")
					runs.append(Vector2(z0, minf(z1, hole.position.y)))
				LapSpy_room_ceiling.lap("room_ceiling:2827")
				if z1 > hole.end.y:
					LapSpy_room_ceiling.lap("room_ceiling:2828")
					runs.append(Vector2(maxf(z0, hole.end.y), z1))
			LapSpy_room_ceiling.lap("room_ceiling:2829")
			for run: Vector2 in runs:
				LapSpy_room_ceiling.lap("room_ceiling:2830")
				if run.y - run.x < 0.01:
					LapSpy_room_ceiling.lap("room_ceiling:2831")
					continue
				LapSpy_room_ceiling.lap("room_ceiling:2832")
				quad(surface, Vector3(l, bottom, run.x), Vector3(r, bottom, run.x),
					Vector3(r, bottom, run.y), Vector3(l, bottom, run.y), Vector3.DOWN, colour, Vector2.ZERO)
				LapSpy_room_ceiling.lap("room_ceiling:2834")
				quad(surface, Vector3(l, edge, run.x), Vector3(l, bottom, run.x),
					Vector3(l, bottom, run.y), Vector3(l, edge, run.y), Vector3.LEFT, colour * 0.85, Vector2.ZERO)
				LapSpy_room_ceiling.lap("room_ceiling:2836")
				quad(surface, Vector3(r, edge, run.x), Vector3(r, bottom, run.x),
					Vector3(r, bottom, run.y), Vector3(r, edge, run.y), Vector3.RIGHT, colour * 0.85, Vector2.ZERO)
				LapSpy_room_ceiling.lap("room_ceiling:2838")
				for cut: float in [run.x, run.y]:
					LapSpy_room_ceiling.lap("room_ceiling:2839")
					var at_hole: bool = crossed and (is_equal_approx(cut, hole.position.y) or is_equal_approx(cut, hole.end.y))
					LapSpy_room_ceiling.lap("room_ceiling:2840")
					var at_side: bool = absf(cut) >= half - 0.01
					LapSpy_room_ceiling.lap("room_ceiling:2841")
					if at_side and not at_hole and side_runs_on(plan, 1 if cut < 0.0 else 3):
						LapSpy_room_ceiling.lap("room_ceiling:2842")
						continue
					LapSpy_room_ceiling.lap("room_ceiling:2843")
					if at_hole or at_side:
						LapSpy_room_ceiling.lap("room_ceiling:2844")
						var toward: Vector3 = Vector3.BACK if (at_hole and is_equal_approx(cut, hole.position.y)) \
							or (not at_hole and cut > 0.0) else Vector3.FORWARD
						LapSpy_room_ceiling.lap("room_ceiling:2846")
						quad(surface, Vector3(l, edge, cut), Vector3(r, edge, cut), Vector3(r, bottom, cut),
							Vector3(l, bottom, cut), toward, colour * 0.75, Vector2.ZERO)
	LapSpy_room_ceiling.lap("room_ceiling:2848")
	for side: int in range(4):
		LapSpy_room_ceiling.lap("room_ceiling:2849")
		if side_of(plan, side) != MOUTH:
			LapSpy_room_ceiling.lap("room_ceiling:2850")
			continue
		LapSpy_room_ceiling.lap("room_ceiling:2851")
		for span: Vector2 in side_spans(hole, side):
			LapSpy_room_ceiling.lap("room_ceiling:2852")
			var a: Vector3 = on_side(side, span.x, edge - 0.25)
			LapSpy_room_ceiling.lap("room_ceiling:2853")
			var b: Vector3 = on_side(side, span.y, edge - 0.25)
			LapSpy_room_ceiling.lap("room_ceiling:2854")
			var up := Vector3.UP * 0.6
			LapSpy_room_ceiling.lap("room_ceiling:2855")
			quad(surface, a, b, b + up, a + up, NORMALS[side], beam_colour * 0.9, Vector2.ZERO)
			LapSpy_room_ceiling.lap("room_ceiling:2856")
			quad(surface, a, b, b + up, a + up, -NORMALS[side], beam_colour * 0.8, Vector2.ZERO)
	LapSpy_room_ceiling.lap("room_ceiling:2857")
	if hole.has_area():
		LapSpy_room_ceiling.lap("room_ceiling:2858")
		var feet: Array[Array] = []
		LapSpy_room_ceiling.lap("room_ceiling:2859")
		for side: int in range(4):
			LapSpy_room_ceiling.lap("room_ceiling:2860")
			var fixed: float = [hole.position.x, hole.position.y, hole.end.x, hole.end.y][side]
			LapSpy_room_ceiling.lap("room_ceiling:2861")
			var foot: Array[Vector3] = []
			LapSpy_room_ceiling.lap("room_ceiling:2862")
			if side % 2 == 0:
				LapSpy_room_ceiling.lap("room_ceiling:2863")
				foot.append(Vector3(fixed, edge, hole.position.y))
				LapSpy_room_ceiling.lap("room_ceiling:2864")
				foot.append(Vector3(fixed, edge, hole.end.y))
			else:
				LapSpy_room_ceiling.lap("room_ceiling:2866")
				foot.append(Vector3(hole.position.x, edge, fixed))
				LapSpy_room_ceiling.lap("room_ceiling:2867")
				foot.append(Vector3(hole.end.x, edge, fixed))
			LapSpy_room_ceiling.lap("room_ceiling:2868")
			feet.append(foot)
		LapSpy_room_ceiling.lap("room_ceiling:2869")
		add_shaft(surface, plan, feet, board_colour * 1.2, Vector2.ZERO)
