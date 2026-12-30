class_name RoomObjectView
extends Node3D

const COMPONENT_SIZE: StringName = &"prop_component_size"
const DETAIL_PIECE: float = 0.4
const READ_VARIETY: int = 1
const READ_TURN: int = 2
const READ_OPENINGS: int = 4
const READ_MODEL: int = 8
const READ_TOP: int = 16
const HANDED_MODEL: StringName = &"handed_model"
const KIND_MODELS: Dictionary[String, String] = {"trade_sign": SignKit.TRADE_MODEL, "warning": SignKit.WARNING_MODEL}

var shape_kind: String
var appearance: String
var wood: StandardMaterial3D
var iron: StandardMaterial3D
var stone: StandardMaterial3D
var read: int = 0
var openings: Array[Vector3] = []:
	get:
		read |= READ_OPENINGS
		return openings
var hang_top: float = 0.0:
	get:
		read |= READ_TOP
		return hang_top
var hang_clear: float = 0.0:
	get:
		read |= READ_TOP
		return hang_clear
var turn: int = 0:
	get:
		read |= READ_TURN
		return turn
var variety: int = 0:
	get:
		read |= READ_VARIETY
		return variety
var shapes: ShapeLibrary = MaterialLibrary.shapes()
var model: Mesh:
	get:
		read |= READ_MODEL
		return model
const COBWEB_HEIGHT: float = 1.6
const COBWEB_TOP: float = 2.1
const COBWEB_SHARE: float = 0.6
const COBWEB_ASPECT: float = 1.15
const VINE_TOP: float = 1.6
const VINE_LEAST: float = 0.3

func material(color: Color, roughness: float = 0.85, flags: int = 0, metallic: float = 0.0,
		emission: Color = Color.BLACK, emission_energy: float = 1.0) -> StandardMaterial3D:
	return MaterialLibrary.standard(color, roughness, flags, metallic, emission, emission_energy)

func mesh(shape: Mesh, point: Vector3, surface: Material) -> MeshInstance3D:
	var view := MeshInstance3D.new()
	view.mesh = shape
	view.material_override = surface
	view.position = point
	add_child(view)
	return view

func box(point: Vector3, size: Vector3, surface: Material) -> MeshInstance3D:
	return mesh(shapes.box(size), point, surface)

func box_batch(key: String, size: Vector3, points: PackedVector3Array, surface: Material) -> void:
	var shape: Mesh = shapes.built("object_boxes|" + key, joined_boxes.bind(size, points))
	var drawn: MeshInstance3D = mesh(shape, Vector3.ZERO, surface)
	drawn.set_meta(COMPONENT_SIZE, size)

func joined_boxes(size: Vector3, points: PackedVector3Array) -> Mesh:
	var shape: BoxMesh = shapes.box(size)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for point: Vector3 in points:
		GpuReadback.append(tool, shape, 0, Transform3D(Basis.IDENTITY, point))
	return GpuReadback.made(tool)

func cylinder(point: Vector3, radius: float, height: float, surface: Material, top: float = -1.0) -> MeshInstance3D:
	return mesh(shapes.cylinder(radius, radius if top < 0 else top, height, 16), point, surface)

func sphere(point: Vector3, radius: float, surface: Material) -> MeshInstance3D:
	return mesh(shapes.sphere(radius, radius * 2), point, surface)

static func warm_drawn() -> Array[Dictionary]:
	var rows: Dictionary = PropNames.kind_rows()
	var kinds: Dictionary[String, bool] = {}
	named_in(rows, kinds)
	var drawn: Array[Dictionary] = built(kinds)
	for row: Dictionary in rows.values():
		var looks: Dictionary = row.get("appearances", {})
		for look: String in looks:
			var own: Dictionary[String, bool] = {}
			named_in(looks[look], own)
			drawn.append_array(built(own, look))
	return drawn

static func built(kinds: Dictionary[String, bool], variant: String = "") -> Array[Dictionary]:
	var drawn: Array[Dictionary] = []
	for kind: String in kinds:
		var view := RoomObjectView.new()
		view.build(kind, variant)
		drawn.append({"piece": view})
	return drawn

static func named_in(value: Variant, into: Dictionary[String, bool]) -> void:
	if value is Dictionary:
		var table: Dictionary = value
		for key: Variant in table:
			var inner: Variant = table[key]
			if str(key) in ["procedural", "built"] and inner is String:
				into[str(inner)] = true
			else:
				named_in(inner, into)
	elif value is Array:
		var items: Array = value
		for inner: Variant in items:
			named_in(inner, into)

func build(kind: String, variant: String = "") -> void:
	shape_kind = kind
	appearance = variant
	wood = material(Color(0.36, 0.23, 0.12))
	iron = material(Color(0.2, 0.23, 0.25))
	stone = material(Color(0.52, 0.54, 0.5))
	match kind:
		"tree":
			build_landmark_tree()
		"grove":
			build_grove(variant)
		"rock":
			mesh(shapes.sphere(0.45, 0.7, 7, 3), Vector3(0, 0.19, 0), stone)
		"grass":
			var blades := SurfaceTool.new()
			blades.begin(Mesh.PRIMITIVE_TRIANGLES)
			for i: int in range(5):
				var angle: float = i * 2.4
				var base := Vector3(cos(angle) * 0.24, 0.025, sin(angle) * 0.24)
				var across := Vector3(cos(angle), 0, sin(angle)) * 0.06
				for point: Vector3 in [base - across, base + across, base + Vector3(0.1, 0.35 + (i % 2) * 0.12, 0.05)]:
					blades.add_vertex(point)
			blades.generate_normals()
			var foliage: StandardMaterial3D = material(Color(0.35, 0.43, 0.21), 0.85, MaterialLibrary.CULL_OFF)
			mesh(GpuReadback.made(blades), Vector3.ZERO, foliage)
		"fountain":
			cylinder(Vector3(0, 0.15, 0), 1.0, 0.3, stone)
			mesh(shapes.torus(0.78, 1.0), Vector3(0, 0.48, 0), stone)
			cylinder(Vector3(0, 0.34, 0), 0.88, 0.04, material(Color(0.22, 0.48, 0.52)))
			cylinder(Vector3(0, 0.8, 0), 0.2, 1.1, stone, 0.13)
			cylinder(Vector3(0, 1.35, 0), 0.32, 0.1, stone)
			for i: int in range(4):
				var angle: float = i * PI / 2
				cylinder(Vector3(cos(angle) * 0.27, 0.84, sin(angle) * 0.27), 0.025, 0.93, material(Color(0.36, 0.65, 0.68)))
		"chest":
			box(Vector3(0, 0.34, 0), Vector3(1.25, 0.64, 0.75), wood)
			box(Vector3(0, 0.69, 0), Vector3(1.3, 0.12, 0.8), wood)
			for x: float in [-0.42, 0.42]:
				box(Vector3(x, 0.4, 0.39), Vector3(0.08, 0.7, 0.025), iron)
				box(Vector3(x, 0.755, 0), Vector3(0.08, 0.015, 0.78), iron)
			box(Vector3(0, 0.58, 0.405), Vector3(0.15, 0.15, 0.04), iron)
		"bench":
			box(Vector3(0, 0.85, 0), Vector3(2.5, 0.16, 1), wood)
			var legs := PackedVector3Array()
			for x: float in [-1.0, 1.0]:
				for z: float in [-0.32, 0.32]:
					legs.append(Vector3(x, 0.4, z))
			box_batch("bench_legs", Vector3(0.13, 0.8, 0.13), legs, wood)
		"water_mosaic":
			build_water_mosaic()
		"rug":
			box(Vector3(0, 0.025, 0), Vector3(3.3, 0.025, 2.0), material(Color(0.3, 0.23, 0.21)))
			box(Vector3(0, 0.0375 + (ObjectBridges.WALK_CLEAR + ObjectBridges.CLEAR_MARGIN) * 0.5, 0), Vector3(3.05, ObjectBridges.WALK_CLEAR + ObjectBridges.CLEAR_MARGIN, 1.75),
				material(Color(0.38, 0.3, 0.25)))
		"lever":
			box(Vector3.ZERO, Vector3(0.26, 0.4, 0.05), iron)
			var handle: MeshInstance3D = cylinder(Vector3(0, 0.04, 0.16), 0.035, 0.32, wood)
			handle.rotation.x = 0.7
			sphere(Vector3(0, 0.18, 0.26), 0.065, iron)
		"sign":
			box(Vector3.ZERO, Vector3(0.9, 0.32, 0.06), wood)
		"fingerpost":
			SignKit.fingerpost(self, variety)
		"trade_sign":
			SignKit.trade_sign(self, variant)
		"warning":
			SignKit.warning_board(self, variant)
		"barrel":
			cylinder(Vector3(0, 0.48, 0), 0.38, 0.96, wood)
			for height: float in [0.18, 0.78]:
				cylinder(Vector3(0, height, 0), 0.395, 0.07, iron)
		"mob", "player":
			var actor := EntityView.new()
			add_child(actor)
			actor.configure(Color(0.47, 0.51, 0.43) if variant != "apron" else Color(0.49, 0.34, 0.22), "")
			if variant == "apron":
				box(Vector3(0, 0.72, 0.2), Vector3(0.35, 0.72, 0.04), material(Color(0.67, 0.59, 0.44)))
		"mount":
			box(Vector3(0, 1.0, 0), Vector3(0.65, 0.64, 1.28), wood)
			for x: float in [-0.23, 0.23]:
				for z: float in [-0.43, 0.43]:
					box(Vector3(x, 0.42, z), Vector3(0.14, 0.84, 0.14), wood)
			box(Vector3(0, 1.47, -0.46), Vector3(0.38, 0.7, 0.38), wood)
			box(Vector3(0, 1.76, -0.7), Vector3(0.4, 0.33, 0.52), wood)
			for x: float in [-0.12, 0.12]:
				box(Vector3(x, 1.98, -0.52), Vector3(0.09, 0.22, 0.1), wood)
			box(Vector3(0, 1.35, 0.12), Vector3(0.71, 0.1, 0.52), iron)
			box(Vector3(0, 0.78, 0.72), Vector3(0.11, 0.7, 0.1), iron)
		"campfire":
			for i: int in range(8):
				var angle: float = i * TAU / 8
				sphere(Vector3(cos(angle) * 0.49, 0.12, sin(angle) * 0.49), 0.11, stone)
			for turn: float in [0.6, -0.9, 2.1]:
				var log_view: MeshInstance3D = box(Vector3(0, 0.14, 0), Vector3(0.65, 0.16, 0.15), wood)
				log_view.rotation = Vector3(0.0, turn, 0.18)
			embers(Vector3(0, 0.1, 0), 0.3)
			var fire: FireView = FireView.make("campfire", 0.62, 0.95)
			fire.position = Vector3(0, 0.12, 0)
			add_child(fire)
		"ram":
			for x: float in [-0.63, 0.63]:
				box(Vector3(x, 0.9, 0), Vector3(0.12, 1.3, 2.7), wood)
				for z: float in [-1.1, 1.1]:
					var wheel: MeshInstance3D = cylinder(Vector3(x, 0.32, z), 0.3, 0.13, iron)
					wheel.rotation.z = PI / 2
			var beam: MeshInstance3D = cylinder(Vector3(0, 1.15, 0), 0.23, 3.1, wood)
			beam.rotation.x = PI / 2
			box(Vector3(0, 1.15, -1.5), Vector3(0.5, 0.5, 0.2), iron)
		"well":
			build_well()
		"statue":
			build_statue()
		"hearth":
			build_hearth()
		"hearth_fire":
			build_hearth_fire()
		"torch":
			build_torch()
		"lamp":
			build_lamp()
		"bed":
			build_bed()
		"shelf":
			build_shelf()
		"altar":
			build_altar()
		"hay":
			build_hay()
		"trough":
			build_trough()
		"flowers":
			build_flowers(variant)
		"mushrooms":
			build_mushrooms(variant)
		"gravestone":
			build_gravestone()
		"bones":
			build_bones(variant)
		"boat":
			build_boat()
		"cart":
			build_cart()
		"mailbox":
			build_mailbox()
		"standing_stone":
			build_standing_stone()
		"ladder":
			build_ladder()
		"cobweb":
			add_to_group(SpiderComfort.GROUP)
			if SpiderComfort.ladybirds:
				build_vine()
			else:
				build_cobweb()
		"wall_painting":
			build_wall_painting()
		"sarcophagus":
			build_sarcophagus()
		"vine":
			build_vine()
		"fountain_water":
			build_fountain_water()
		"windmill_tower":
			build_windmill_tower()
		"mill_shed":
			build_mill_shed()
		"shackles":
			build_shackles()
		"stalagmites":
			build_stalagmites(variant)
		"clock":
			build_clock()
		"chessboard":
			build_chessboard()
		"hanged":
			build_hanged()
		"hanged_rope":
			build_hanged(true, false)
		"hanged_gibbet":
			build_gibbet()
		"scarecrow":
			build_scarecrow()
		"bridge":
			ObjectBridges.build_bridge(self, variant)
		"bridge_cross":
			ObjectBridges.build_bridge_cross(self, variant)
		"archway":
			if variant == "growth":
				ObjectBridges.build_growth_arch(self)
			else:
				ObjectBridges.build_archway(self)
		"cattails":
			ObjectVariety.build_cattails(self)
		"heather":
			ObjectVariety.build_heather(self)
		"gorse":
			ObjectVariety.build_gorse(self)
		"crystals":
			ObjectVariety.build_crystals(self, variant)
		"tool_rack":
			ObjectVariety.build_tool_rack(self)
		"butcher_block":
			ObjectVariety.build_butcher_block(self)
		"bread_oven":
			ObjectVariety.build_bread_oven(self)
		"bread_shelf":
			ObjectVariety.build_bread_shelf(self)
		"produce":
			ObjectVariety.build_produce(self)
		"fish_rack":
			ObjectVariety.build_fish_rack(self)
		"cloth_bolts":
			ObjectVariety.build_cloth_bolts(self)
		"dress_form":
			ObjectVariety.build_dress_form(self)
		"jewel_case":
			ObjectVariety.build_jewel_case(self)
		"hide_frame":
			ObjectVariety.build_hide_frame(self)
		"apothecary_shelf":
			ObjectVariety.build_apothecary_shelf(self)
		"drying_herbs":
			ObjectVariety.build_drying_herbs(self, variant)
		"key_rack":
			ObjectVariety.build_key_rack(self)
		"bow_rack":
			ObjectVariety.build_bow_rack(self)
		"vat":
			ObjectVariety.build_vat(self)
		"training_dummy":
			ObjectVariety.build_training_dummy(self)
		"lectern":
			ObjectVariety.build_lectern(self)
		"scroll_rack":
			ObjectVariety.build_scroll_rack(self)
		"candle_stand":
			ObjectVariety.build_candle_stand(self)
		"pews":
			ObjectVariety.build_pews(self)
		"bunk":
			ObjectVariety.build_bunk(self)
		"mine_cart":
			ObjectVariety.build_mine_cart(self, variant)
		"cauldron":
			ObjectVariety.build_cauldron(self)
		"cauldron_fire":
			ObjectVariety.build_cauldron_fire(self, variant)
		"clothesline":
			ObjectVariety.build_clothesline(self)
		"wall_relief":
			ObjectVariety.build_wall_relief(self, variant)
		"cocoon":
			add_to_group(SpiderComfort.GROUP)
			if SpiderComfort.ladybirds:
				ObjectVariety.build_cocoon_comfort(self, variant)
			else:
				ObjectVariety.build_cocoon(self, variant)
		"drawbridge":
			ObjectVariety.build_drawbridge(self, variant)
		"pool":
			ObjectVariety.build_pool(self, variant)
		"roots":
			ObjectVariety.build_roots(self)
		"rope":
			ObjectVariety.build_rope(self, variant)
		"stove":
			ObjectVariety.build_stove(self)
		"wall_lever":
			ObjectVariety.build_wall_lever(self)
		"hut":
			ObjectDwellings.build_hut(self, variant)
		"frontage_barn", "frontage_stable", "frontage_house":
			ObjectDwellings.build_frontage(self, kind.trim_prefix("frontage_"), variant)
		_:
			for i: int in range(3):
				box(Vector3((i - 1) * 0.19, 0.11 + i * 0.025, (i % 2) * 0.17 - 0.08), Vector3(0.27, 0.22, 0.3), wood if i % 2 else stone)

func branch(a: Vector3, b: Vector3, radius: float) -> void:
	var segment: MeshInstance3D = cylinder((a + b) / 2, radius, a.distance_to(b), wood, radius * 0.55)
	segment.quaternion = Quaternion(Vector3.UP, (b - a).normalized())

func crown(point: Vector3, radius: float, surface: Material, stretch: Vector3 = Vector3.ONE) -> void:
	var view: MeshInstance3D = mesh(shapes.sphere(radius, radius * 2, 9, 5), point, surface)
	view.scale = stretch

func build_landmark_tree() -> void:
	var dark: StandardMaterial3D = material(Color(0.18, 0.26, 0.13))
	var light: StandardMaterial3D = material(Color(0.28, 0.34, 0.16))
	branch(Vector3.ZERO, Vector3(0.15, 7.1, 0), 0.32)
	branch(Vector3(0.1, 4.3, 0), Vector3(-1.4, 7.4, 0.2), 0.18)
	branch(Vector3(0.1, 5.0, 0), Vector3(1.1, 8.0, 0.3), 0.16)
	crown(Vector3(-0.9, 7.3, 0), 1.7, dark, Vector3(1, 0.9, 1))
	crown(Vector3(0.8, 8.0, 0.4), 1.65, light)
	crown(Vector3(0, 9.1, -0.35), 1.45, dark)

func build_grove(variant: String) -> void:
	var points: Array[Vector3] = [Vector3(-1.6, 0, -0.8), Vector3(-0.2, 0, -1.65), Vector3(1.65, 0, -0.55), Vector3(-1.2, 0, 1.15), Vector3(0.6, 0, 1.4)]
	for i: int in range(points.size()):
		var point: Vector3 = points[i]
		var height: float = 3.5 + (i * 3 % 5) * 0.55
		var foliage: StandardMaterial3D = material(Color(0.18 + i * 0.012, 0.26 + i * 0.013, 0.14))
		cylinder(point + Vector3.UP * height * 0.35, 0.11, height * 0.7, wood, 0.065)
		if variant == "pine":
			cylinder(point + Vector3.UP * height * 0.58, 0.85, height * 0.65, foliage, 0.0)
			cylinder(point + Vector3.UP * height * 0.79, 0.58, height * 0.52, foliage, 0.0)
		else:
			crown(point + Vector3.UP * height * 0.7, 0.85, foliage, Vector3(1, 1.25, 1))
			crown(point + Vector3(0.2, height * 0.93, 0.1), 0.65, foliage)

func flame(point: Vector3, radius: float, height: float, kind: String = "torch") -> FireView:
	var fire: FireView = FireView.make(kind, radius * 2.8, height * 1.7)
	fire.position = point - Vector3.UP * height * 0.5
	add_child(fire)
	return fire

func embers(point: Vector3, radius: float) -> void:
	var glow: StandardMaterial3D = material(Color(0.55, 0.16, 0.04), 0.85, MaterialLibrary.UNSHADED, 0.0, Color(0.8, 0.22, 0.04), 1.2)
	var bed: MeshInstance3D = sphere(point, radius, glow)
	bed.scale = Vector3(1.0, 0.28, 1.0)

func build_well() -> void:
	cylinder(Vector3(0, 0.42, 0), 0.8, 0.84, stone)
	cylinder(Vector3(0, 0.72, 0), 0.62, 0.3, material(Color(0.12, 0.22, 0.26)))
	for x: float in [-0.72, 0.72]:
		box(Vector3(x, 0.95, 0), Vector3(0.12, 1.9, 0.12), wood)
	var beam: MeshInstance3D = cylinder(Vector3(0, 1.82, 0), 0.06, 1.7, wood)
	beam.rotation.z = PI / 2
	box(Vector3(0, 1.5, 0), Vector3(0.03, 0.62, 0.03), iron)
	box(Vector3(0, 1.12, 0), Vector3(0.24, 0.24, 0.24), wood)
	box(Vector3(0, 1.98, 0), Vector3(1.9, 0.08, 0.7), wood)

func build_statue() -> void:
	box(Vector3(0, 0.3, 0), Vector3(0.95, 0.6, 0.95), stone)
	box(Vector3(0, 0.66, 0), Vector3(0.75, 0.12, 0.75), stone)
	mesh(shapes.capsule(0.22, 1.35), Vector3(0, 1.4, 0), stone)
	sphere(Vector3(0, 2.2, 0), 0.17, stone)
	for x: float in [-0.3, 0.3]:
		var arm: MeshInstance3D = cylinder(Vector3(x, 1.55, 0.05), 0.06, 0.7, stone)
		arm.rotation.z = -x * 0.9

func build_hearth() -> void:
	var soot: StandardMaterial3D = material(Color(0.42, 0.42, 0.4))
	box(Vector3(0, 0.8, -0.32), Vector3(1.7, 1.6, 0.3), soot)
	for x: float in [-0.68, 0.68]:
		box(Vector3(x, 0.55, -0.05), Vector3(0.34, 1.1, 0.5), soot)
	box(Vector3(0, 1.17, -0.03), Vector3(1.9, 0.16, 0.7), stone)
	box(Vector3(0, 0.02, 0.05), Vector3(1.5, 0.04, 0.9), soot)
	build_hearth_fire()

func build_hearth_fire() -> void:
	var log_view: MeshInstance3D = box(Vector3(0, 0.12, -0.05), Vector3(0.7, 0.16, 0.16), wood)
	log_view.rotation.y = 0.25
	embers(Vector3(0, 0.08, -0.05), 0.3)
	flame(Vector3(0, 0.42, -0.05), 0.2, 0.62, "hearth")

func build_torch() -> void:
	box(Vector3(0, 1.55, -0.05), Vector3(0.12, 0.2, 0.1), iron)
	var handle: MeshInstance3D = cylinder(Vector3(0, 1.7, 0.08), 0.03, 0.45, wood)
	handle.rotation.x = 0.35
	flame(Vector3(0, 2.02, 0.16), 0.09, 0.28)

func build_lamp() -> void:
	cylinder(Vector3(0, 0.06, 0), 0.18, 0.12, iron)
	cylinder(Vector3(0, 1.3, 0), 0.05, 2.5, iron)
	box(Vector3(0, 2.65, 0), Vector3(0.26, 0.34, 0.26), iron)
	var glow: StandardMaterial3D = material(Color(1.0, 0.85, 0.5), 0.85, 0, 0.0, Color(0.9, 0.65, 0.25), 1.4)
	box(Vector3(0, 2.65, 0), Vector3(0.2, 0.26, 0.2), glow)
	box(Vector3(0, 2.86, 0), Vector3(0.32, 0.08, 0.32), iron)

func build_bed() -> void:
	box(Vector3(0, 0.22, 0), Vector3(1.05, 0.34, 2.0), wood)
	box(Vector3(0, 0.46, 0.05), Vector3(0.95, 0.14, 1.85), material(Color(0.78, 0.74, 0.62)))
	box(Vector3(0, 0.56, 0.25), Vector3(0.95, 0.06, 1.3), material(Color(0.45, 0.3, 0.28)))
	box(Vector3(0, 0.58, -0.72), Vector3(0.7, 0.12, 0.36), material(Color(0.9, 0.88, 0.8)))
	box(Vector3(0, 0.7, -1.0), Vector3(1.05, 0.85, 0.08), wood)
	box(Vector3(0, 0.5, 1.0), Vector3(1.05, 0.5, 0.08), wood)

func build_shelf() -> void:
	box_batch("shelf_sides", Vector3(0.07, 1.96, 0.32), PackedVector3Array([Vector3(-0.78, 0.98, 0), Vector3(0.78, 0.98, 0)]), wood)
	box(Vector3(0, 0.98, -0.15), Vector3(1.6, 1.96, 0.03), wood)
	var tints: Array[Color] = [Color(0.5, 0.2, 0.15), Color(0.2, 0.3, 0.5), Color(0.55, 0.5, 0.3), Color(0.25, 0.4, 0.28)]
	var shelves := PackedVector3Array()
	var books: Dictionary[int, PackedVector3Array] = {}
	for level: int in range(4):
		var height: float = 0.38 + level * 0.46
		shelves.append(Vector3(0, height, 0))
		var x: float = -0.62
		var i: int = level
		while x < 0.62:
			var style: int = i % 12
			var book: Vector3 = book_size(style)
			if not books.has(style):
				books[style] = PackedVector3Array()
			books[style].append(Vector3(x + book.x / 2, height + book.y / 2 + 0.03, 0.0))
			x += book.x + 0.015
			i += 1
	box_batch("shelf_boards", Vector3(1.55, 0.05, 0.32), shelves, wood)
	for style: int in books:
		box_batch("shelf_books_" + str(style), book_size(style), books[style], material(tints[style % tints.size()]))

static func book_size(style: int) -> Vector3:
	return Vector3(0.09 + (style % 3) * 0.03, 0.28 + ((style * 7) % 4) * 0.03, 0.22)

func build_altar() -> void:
	box(Vector3(0, 0.45, 0), Vector3(1.4, 0.9, 0.7), stone)
	box(Vector3(0, 0.95, 0), Vector3(1.6, 0.1, 0.9), stone)
	box(Vector3(0, 1.02, 0), Vector3(1.5, 0.03, 0.62), material(Color(0.45, 0.12, 0.14)))
	for x: float in [-0.5, 0.5]:
		cylinder(Vector3(x, 1.18, 0), 0.035, 0.32, material(Color(0.9, 0.88, 0.78)))
		flame(Vector3(x, 1.4, 0), 0.03, 0.1, "candle")

func build_hay() -> void:
	var straw: StandardMaterial3D = material(Color(0.74, 0.63, 0.3))
	var pile: MeshInstance3D = sphere(Vector3(0, 0.22, 0), 0.5, straw)
	pile.scale = Vector3(1.0, 0.55, 0.9)
	var side: MeshInstance3D = sphere(Vector3(0.35, 0.15, 0.2), 0.32, straw)
	side.scale = Vector3(1.0, 0.5, 1.0)
	var tuft: MeshInstance3D = sphere(Vector3(-0.3, 0.14, -0.25), 0.26, straw)
	tuft.scale = Vector3(1.0, 0.5, 1.0)

func build_trough() -> void:
	box(Vector3(0, 0.36, 0), Vector3(1.6, 0.42, 0.52), wood)
	box(Vector3(0, 0.53, 0), Vector3(1.48, 0.02, 0.4), material(Color(0.22, 0.42, 0.48)))
	for x: float in [-0.65, 0.65]:
		for z: float in [-0.18, 0.18]:
			box(Vector3(x, 0.09, z), Vector3(0.1, 0.18, 0.1), wood)

func build_flowers(colour: String) -> void:
	var tints: Dictionary = {
		"yellow": Color(0.95, 0.85, 0.2), "golden": Color(0.9, 0.7, 0.15), "gold": Color(0.9, 0.7, 0.15),
		"white": Color(0.95, 0.95, 0.9), "blue": Color(0.3, 0.42, 0.9), "red": Color(0.85, 0.15, 0.15),
		"crimson": Color(0.7, 0.1, 0.15), "scarlet": Color(0.9, 0.2, 0.1), "purple": Color(0.55, 0.3, 0.75),
		"violet": Color(0.5, 0.3, 0.8), "pink": Color(0.9, 0.5, 0.65), "orange": Color(0.95, 0.55, 0.15),
	}
	var stem: StandardMaterial3D = material(Color(0.3, 0.5, 0.22))
	var mixed: Array[Color] = [Color(0.95, 0.85, 0.2), Color(0.9, 0.5, 0.65), Color(0.95, 0.95, 0.9), Color(0.3, 0.42, 0.9)]
	for i: int in range(9):
		var angle: float = i * 2.39996
		var reach: float = 0.12 + 0.34 * sqrt(float(i) / 9.0)
		var point := Vector3(cos(angle) * reach, 0, sin(angle) * reach)
		var height: float = 0.26 + (i % 3) * 0.07
		cylinder(point + Vector3.UP * height / 2, 0.014, height, stem)
		var tint: Color = tints.get(colour, mixed[i % mixed.size()])
		sphere(point + Vector3.UP * (height + 0.03), 0.06, material(tint))

func build_mushrooms(kind: String) -> void:
	var big: bool = kind in ["huge", "giant", "black"]
	var cap: Color = Color(0.62, 0.45, 0.3)
	if kind == "red":
		cap = Color(0.8, 0.15, 0.1)
	elif kind == "black":
		cap = Color(0.16, 0.14, 0.15)
	elif kind == "green" or kind == "glowing":
		cap = Color(0.45, 0.62, 0.32)
	var top: StandardMaterial3D = material(cap, 0.85, 0, 0.0, Color(0.3, 0.55, 0.25) if kind == "glowing" else Color.BLACK)
	var stalk: StandardMaterial3D = material(Color(0.88, 0.84, 0.72))
	var points: Array[Vector3] = [Vector3(0, 0, 0), Vector3(0.28, 0, 0.12), Vector3(-0.2, 0, 0.22), Vector3(0.05, 0, -0.27)]
	for i: int in range(points.size()):
		var size: float = (0.16 + (i % 2) * 0.06) * (2.4 if big else 1.0)
		var point: Vector3 = points[i] * (1.8 if big else 1.0)
		cylinder(point + Vector3.UP * size * 0.6, size * 0.28, size * 1.2, stalk)
		var head: MeshInstance3D = sphere(point + Vector3.UP * size * 1.25, size * 0.8, top)
		head.scale = Vector3(1.0, 0.55, 1.0)

func build_gravestone() -> void:
	box(Vector3(0, 0.4, 0), Vector3(0.5, 0.8, 0.12), stone)
	var top: MeshInstance3D = cylinder(Vector3(0, 0.8, 0), 0.25, 0.12, stone)
	top.rotation.x = PI / 2
	var mound: MeshInstance3D = sphere(Vector3(0, 0.02, 0.55), 0.42, material(Color(0.36, 0.3, 0.22)))
	mound.scale = Vector3(0.7, 0.25, 1.0)

func build_bones(variant: String = "") -> void:
	var bone: StandardMaterial3D = material(Color(0.86, 0.83, 0.74))
	for i: int in range(5):
		var angle: float = i * 1.3
		var shaft: MeshInstance3D = cylinder(Vector3(cos(angle) * 0.25, 0.03, sin(angle) * 0.25), 0.025, 0.38, bone)
		shaft.rotation = Vector3(PI / 2, angle + 0.6, 0.0)
	if variant != "skull":
		sphere(Vector3(0.12, 0.1, -0.1), 0.11, bone)
		return
	skull(Vector3(0.15, 0.0, 0.2), 0.0, bone)
	skull(Vector3(-0.42, 0.0, -0.25), 0.9, bone)
	var spine: MeshInstance3D = cylinder(Vector3(0.35, 0.05, -0.35), 0.03, 0.62, bone)
	spine.rotation = Vector3(PI / 2, 0.5, 0.0)
	for i: int in range(4):
		var ring: MeshInstance3D = mesh(shapes.torus(0.13 - i * 0.012, 0.155 - i * 0.012), Vector3(0.35, 0.12, -0.35) + Vector3(sin(0.5), 0, cos(0.5)) * (-0.2 + i * 0.13), bone)
		ring.rotation = Vector3(0.0, 0.5, PI / 2)
		ring.scale = Vector3(1.0, 1.0, 0.55)

func skull(point: Vector3, turn: float, bone: StandardMaterial3D) -> void:
	var hollow: StandardMaterial3D = material(Color(0.12, 0.1, 0.08))
	var holder := Node3D.new()
	holder.position = point
	holder.rotation.y = turn
	add_child(holder)
	var cranium := MeshInstance3D.new()
	cranium.mesh = shapes.sphere(0.15, 0.3)
	cranium.material_override = bone
	cranium.position = Vector3(0, 0.16, -0.02)
	cranium.scale = Vector3(0.9, 0.95, 1.1)
	holder.add_child(cranium)
	var jaw := MeshInstance3D.new()
	jaw.mesh = shapes.box(Vector3(0.18, 0.08, 0.14))
	jaw.material_override = bone
	jaw.position = Vector3(0, 0.05, 0.08)
	holder.add_child(jaw)
	for x: float in [-0.055, 0.055]:
		var eye := MeshInstance3D.new()
		eye.mesh = shapes.sphere(0.04, 0.08)
		eye.material_override = hollow
		eye.position = Vector3(x, 0.17, 0.125)
		holder.add_child(eye)
	var nose := MeshInstance3D.new()
	nose.mesh = shapes.box(Vector3(0.03, 0.05, 0.02))
	nose.material_override = hollow
	nose.position = Vector3(0, 0.1, 0.155)
	holder.add_child(nose)

func build_boat() -> void:
	box(Vector3(0, 0.2, 0), Vector3(0.85, 0.36, 2.1), wood)
	var prow: MeshInstance3D = box(Vector3(0, 0.22, 1.25), Vector3(0.6, 0.36, 0.6), wood)
	prow.rotation.y = PI / 4
	box(Vector3(0, 0.4, 0), Vector3(0.65, 0.04, 1.95), material(Color(0.25, 0.17, 0.1)))
	for z: float in [-0.55, 0.45]:
		box(Vector3(0, 0.36, z), Vector3(0.8, 0.06, 0.2), wood)
	for x: float in [-0.44, 0.44]:
		box(Vector3(x, 0.4, 0), Vector3(0.06, 0.08, 2.1), wood)

func build_cart() -> void:
	box(Vector3(0, 0.6, 0), Vector3(1.0, 0.12, 1.8), wood)
	for z: float in [-0.88, 0.88]:
		box(Vector3(0, 0.82, z), Vector3(1.0, 0.36, 0.06), wood)
	for x: float in [-0.5, 0.5]:
		box(Vector3(x, 0.82, 0), Vector3(0.06, 0.36, 1.8), wood)
		var wheel: MeshInstance3D = cylinder(Vector3(x * 1.15, 0.42, 0.1), 0.42, 0.1, iron)
		wheel.rotation.z = PI / 2
	for x: float in [-0.3, 0.3]:
		box(Vector3(x, 0.5, 1.5), Vector3(0.07, 0.07, 1.4), wood)

func build_mailbox() -> void:
	box(Vector3(0, 0.55, 0), Vector3(0.1, 1.1, 0.1), wood)
	box(Vector3(0, 1.25, 0), Vector3(0.3, 0.3, 0.46), iron)
	var lid: MeshInstance3D = cylinder(Vector3(0, 1.4, 0), 0.15, 0.46, iron)
	lid.rotation.x = PI / 2
	box(Vector3(0.18, 1.5, -0.1), Vector3(0.03, 0.22, 0.12), material(Color(0.75, 0.2, 0.15)))

func build_standing_stone() -> void:
	var lichen: StandardMaterial3D = material(Color(0.46, 0.48, 0.42))
	var base: MeshInstance3D = box(Vector3(0.03, 0.55, 0), Vector3(0.42, 1.1, 0.3), lichen)
	base.rotation.y = 0.12
	var crown_block: MeshInstance3D = box(Vector3(-0.02, 1.2, 0.02), Vector3(0.3, 0.32, 0.22), lichen)
	crown_block.rotation.y = -0.08

func build_ladder() -> void:
	for x: float in [-0.24, 0.24]:
		box(Vector3(x, 1.05, 0), Vector3(0.06, 2.1, 0.05), wood)
	for i: int in range(6):
		box(Vector3(0, 0.18 + i * 0.36, 0), Vector3(0.42, 0.05, 0.05), wood)

static func cobweb_height(top: float, clear: float) -> float:
	if top <= 0.0:
		return COBWEB_HEIGHT
	if clear > 0.0:
		return clampf(top - clear, 0.0, COBWEB_HEIGHT)
	return minf(COBWEB_HEIGHT, top * COBWEB_SHARE)

func build_cobweb() -> void:
	if model == null:
		return
	var box: AABB = model.get_aabb()
	var drawn := MeshInstance3D.new()
	drawn.mesh = model
	var top: float = hang_top if hang_top > 0.0 else COBWEB_TOP
	var height: float = cobweb_height(hang_top, hang_clear)
	drawn.scale = Vector3.ONE * height / box.size.y
	drawn.position = Vector3(-box.get_center().x * drawn.scale.x, top - box.end.y * drawn.scale.y, -box.position.z * drawn.scale.z)
	add_child(drawn)

func stand_model(height: float, at: Vector3 = Vector3.ZERO, tint: Color = Color.WHITE, turn: Vector3 = Vector3.ZERO,
		hang_top: float = -1.0) -> MeshInstance3D:
	var box: AABB = model.get_aabb()
	var drawn := MeshInstance3D.new()
	drawn.mesh = model
	drawn.rotation = turn
	drawn.scale = Vector3.ONE * height / box.size.y
	var foot := Vector3(box.get_center().x, box.position.y if hang_top < 0.0 else box.end.y, box.get_center().z)
	drawn.position = at - drawn.transform.basis * foot + Vector3(0.0, maxf(hang_top, 0.0), 0.0)
	if tint != Color.WHITE:
		for i: int in model.get_surface_count():
			var own := model.surface_get_material(i) as StandardMaterial3D
			if own != null:
				drawn.set_surface_override_material(i, MaterialLibrary.darkened(own, tint))
	add_child(drawn)
	return drawn

func build_wall_painting() -> void:
	box(Vector3(0, 1.5, -0.02), Vector3(0.62, 0.48, 0.03), wood)
	box(Vector3(0, 1.5, 0.0), Vector3(0.5, 0.36, 0.015), material(Color(0.4, 0.32, 0.22)))

func build_sarcophagus() -> void:
	box(Vector3(0, 0.32, 0), Vector3(1.5, 0.55, 0.75), stone)
	box(Vector3(0, 0.62, 0), Vector3(1.6, 0.14, 0.85), stone)
	box(Vector3(0, 0.7, 0), Vector3(1.3, 0.03, 0.6), material(Color(0.42, 0.4, 0.36)))

func build_vine() -> void:
	var leaf: StandardMaterial3D = material(Color(0.22, 0.34, 0.16))
	var top: float = hang_top if hang_top > 0.0 else VINE_TOP
	var fit: float = clampf((top - maxf(hang_clear, VINE_LEAST)) / (VINE_TOP - VINE_LEAST), 0.2, 1.0) if hang_top > 0.0 else 1.0
	for i: int in range(4):
		var x: float = -0.24 + i * 0.16
		var length: float = (0.7 + (i % 3) * 0.25) * fit
		var strand: MeshInstance3D = cylinder(Vector3(x, top - length / 2, 0.02), 0.015, length, leaf)
		strand.rotation.x = 0.06 * (i - 1.5)

func fountain_streams() -> Mesh:
	var flow := SurfaceTool.new()
	flow.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ripple: TorusMesh = shapes.torus(0.115, 0.135, 16, 5)
	for i: int in range(6):
		var angle: float = i * TAU / 6.0
		var out := Vector3(cos(angle), 0.0, sin(angle))
		var spout: Vector3 = out * 0.80 + Vector3.UP * 0.96
		var splash: Vector3 = out * 1.32 + Vector3.UP * 0.308
		var start: Vector3 = spout
		for step: int in range(1, 9):
			var t: float = step / 8.0
			var point: Vector3 = spout.lerp(splash, t) + Vector3.UP * (2.45 * t * (1.0 - t))
			var span: Vector3 = point - start
			var orientation := Basis(Quaternion(Vector3.UP, span.normalized()))
			var section: CylinderMesh = shapes.cylinder(0.036, 0.036, span.length() + 0.02, 6, 0)
			GpuReadback.append(flow, section, 0, Transform3D(orientation, (point + start) * 0.5))
			start = point
		GpuReadback.append(flow, ripple, 0, Transform3D(Basis.IDENTITY, start))
	return GpuReadback.made(flow)

func fountain_crystal() -> Mesh:
	var cut := SurfaceTool.new()
	cut.begin(Mesh.PRIMITIVE_TRIANGLES)
	cut.set_smooth_group(-1)
	var a := Vector3.RIGHT * 0.19
	for side: int in range(1, 9):
		var angle: float = side * TAU / 8.0
		var b := Vector3(cos(angle), 0.0, sin(angle)) * 0.19
		for point: Vector3 in [a, b, Vector3.UP * 0.32, b, a, Vector3.DOWN * 0.21]:
			cut.add_vertex(point)
		a = b
	cut.generate_normals()
	return GpuReadback.made(cut)

func build_fountain_water() -> void:
	var falling: StandardMaterial3D = material(Color(0.6, 0.8, 0.84), 0.2)
	if appearance == "ulmo":
		mesh(shapes.built("ulmo_streams", fountain_streams), Vector3.ZERO, falling)
		var crystal: StandardMaterial3D = material(Color(0.72, 0.95, 1.0, 0.72), 0.08, MaterialLibrary.ALPHA, 0.0, Color(0.56, 0.9, 1.0), 1.25)
		mesh(shapes.built("ulmo_crystal", fountain_crystal), Vector3(0, 1.19, 0.74), crystal)
		return
	var white: bool = appearance == "white_carved"
	var pool: Vector2 = Vector2(1.28, 0.7) if white else Vector2(1.18, 0.54)
	var bowl: Vector2 = Vector2(0.76, 1.88) if white else Vector2(0.52, 1.38)
	var finial: float = 2.45 if white else 1.74
	var water: StandardMaterial3D = material(Color(0.22, 0.48, 0.52), 0.15)
	for level: Vector2 in [pool, bowl]:
		cylinder(Vector3(0, level.y, 0), level.x, 0.02, water)
	var reach: float = bowl.x + 0.14
	var drop: float = bowl.y + 0.05 - pool.y
	for i: int in range(8):
		var turn: float = i * PI / 4.0
		cylinder(Vector3(cos(turn) * reach, pool.y + drop / 2.0, sin(turn) * reach), 0.028, drop, falling, 0.016)
	cylinder(Vector3(0, finial + 0.15, 0), 0.04, 0.3, falling, 0.015)

func build_windmill_tower() -> void:
	cylinder(Vector3(0, 1.8, 0), 1.1, 3.6, stone, 0.85)
	cylinder(Vector3(0, 3.9, 0), 1.0, 0.7, wood, 0.15)
	box(Vector3(0, 0.55, 1.0), Vector3(0.6, 1.1, 0.12), wood)

func build_mill_shed() -> void:
	box(Vector3(0, 0.75, 0), Vector3(1.6, 1.5, 1.5), material(Color(0.42, 0.33, 0.22)))
	for x: float in [-0.42, 0.42]:
		var slope: MeshInstance3D = box(Vector3(x, 1.72, 0), Vector3(1.05, 0.08, 1.7), wood)
		slope.rotation.z = -x * 1.15
	box(Vector3(0, 0.45, 0.76), Vector3(0.5, 0.9, 0.05), wood)

func build_shackles() -> void:
	for x: float in [-0.32, 0.32]:
		box(Vector3(x, 1.65, -0.03), Vector3(0.14, 0.14, 0.05), iron)
		for i: int in range(5):
			var flat: bool = i % 2 == 0
			box(Vector3(x, 1.5 - i * 0.13, 0.02), Vector3(0.09 if flat else 0.04, 0.14, 0.04 if flat else 0.09), iron)
		var cuff: MeshInstance3D = mesh(shapes.torus(0.05, 0.09), Vector3(x, 0.82, 0.03), iron)
		cuff.rotation.x = PI / 2

func build_stalagmites(variant: String) -> void:
	var crystal: bool = variant in ["crystal", "quartz", "glittering", "glowing"]
	var rock: StandardMaterial3D = material(Color(0.62, 0.72, 0.8) if crystal else Color(0.62, 0.6, 0.56), 0.85, 0, 0.0,
		Color(0.25, 0.4, 0.5) if variant == "glowing" else Color.BLACK)
	var points: Array[Vector3] = [Vector3(0, 0, 0), Vector3(0.55, 0, 0.2), Vector3(-0.4, 0, 0.35), Vector3(0.15, 0, -0.5)]
	var heights: Array[float] = [1.5, 0.9, 1.9, 0.7]
	var radii: Array[float] = [0.3, 0.2, 0.34, 0.16]
	for i: int in range(points.size()):
		cylinder(points[i] + Vector3.UP * heights[i] / 2, radii[i], heights[i], rock, 0.03 if crystal else 0.0)

func build_clock() -> void:
	box(Vector3(0, 1.05, 0), Vector3(0.5, 2.1, 0.32), wood)
	box(Vector3(0, 2.18, 0), Vector3(0.58, 0.08, 0.38), wood)
	var face: MeshInstance3D = cylinder(Vector3(0, 1.72, 0.165), 0.17, 0.02, material(Color(0.9, 0.86, 0.72)))
	face.rotation.x = PI / 2
	box(Vector3(0, 1.78, 0.18), Vector3(0.02, 0.13, 0.01), iron)
	box(Vector3(0.05, 1.73, 0.18), Vector3(0.1, 0.02, 0.01), iron)
	box(Vector3(0, 0.95, 0.165), Vector3(0.26, 0.9, 0.01), material(Color(0.2, 0.16, 0.12)))
	var bob: MeshInstance3D = cylinder(Vector3(0, 0.66, 0.175), 0.05, 0.015, material(Color(0.78, 0.66, 0.3)))
	bob.rotation.x = PI / 2

func build_chessboard() -> void:
	box(Vector3(0, 0.36, 0), Vector3(0.14, 0.72, 0.14), wood)
	box(Vector3(0, 0.75, 0), Vector3(0.92, 0.06, 0.92), material(Color(0.85, 0.8, 0.7)))
	var dark: StandardMaterial3D = material(Color(0.2, 0.18, 0.17))
	var square: float = ObjectBridges.WALK_CLEAR + ObjectBridges.CLEAR_MARGIN
	var squares := PackedVector3Array()
	for row: int in range(8):
		for col: int in range(8):
			if (row + col) % 2 == 1:
				squares.append(Vector3(-0.35 + col * 0.1, 0.78 + square * 0.5, -0.35 + row * 0.1))
	box_batch("chess_squares", Vector3(0.1, square, 0.1), squares, dark)
	var ivory: StandardMaterial3D = material(Color(0.92, 0.9, 0.82))
	var ebony: StandardMaterial3D = material(Color(0.12, 0.11, 0.1))
	for i: int in range(6):
		cylinder(Vector3(-0.3 + i * 0.12, 0.83, -0.35), 0.028, 0.09, ivory)
		cylinder(Vector3(-0.3 + i * 0.12, 0.83, 0.35), 0.028, 0.09, ebony)

func build_hanged(rope: bool = true, body: bool = true) -> void:
	if rope:
		cylinder(Vector3(0, 2.6, 0), 0.02, 0.9, material(Color(0.55, 0.48, 0.32)))
	if not body:
		return
	mesh(shapes.capsule(0.19, 0.95), Vector3(0, 1.55, 0), material(Color(0.32, 0.29, 0.25)))
	sphere(Vector3(0, 2.12, 0.03), 0.14, material(Color(0.6, 0.55, 0.48)))
	for x: float in [-0.08, 0.08]:
		cylinder(Vector3(x, 0.85, 0), 0.06, 0.5, material(Color(0.3, 0.27, 0.23)))

func build_gibbet() -> void:
	var timber: StandardMaterial3D = material(Color(0.33, 0.25, 0.17))
	box(Vector3(-0.95, 1.6, 0.0), Vector3(0.18, 3.2, 0.18), timber)
	box(Vector3(-0.42, 3.13, 0.0), Vector3(1.3, 0.16, 0.16), timber)
	var brace: MeshInstance3D = box(Vector3(-0.66, 2.74, 0.0), Vector3(0.9, 0.1, 0.1), timber)
	brace.rotation.z = PI * 0.25
	for stone: Vector3 in [Vector3(-0.95, 0.12, 0.2), Vector3(-0.75, 0.1, -0.12), Vector3(-1.16, 0.1, -0.08)]:
		sphere(stone, 0.2, material(Color(0.42, 0.41, 0.38)))
	build_hanged()

func build_scarecrow() -> void:
	cylinder(Vector3(0, 0.9, 0), 0.05, 1.8, wood)
	box(Vector3(0, 1.45, 0), Vector3(1.2, 0.06, 0.06), wood)
	box(Vector3(0, 1.22, 0), Vector3(0.5, 0.68, 0.3), material(Color(0.55, 0.45, 0.28)))
	sphere(Vector3(0, 1.75, 0), 0.17, material(Color(0.72, 0.6, 0.3)))
	cylinder(Vector3(0, 1.98, 0), 0.24, 0.2, material(Color(0.28, 0.22, 0.16)), 0.0)

var elven_waterfront: bool = false

func apply_spider_comfort() -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	build(shape_kind, appearance)


# A band of surf crosses a blue field inside a cream and ochre double border.
# Only upward faces, in one batch per stone. Gaps expose the existing tile floor.
func build_water_mosaic() -> void:
	var colours: Array[Color] = [Color("274855"), Color("488585"), Color("e1d6b3"), Color("b18c4f")]
	var layers: Array[SurfaceTool] = []
	for colour: Color in colours:
		var layer := SurfaceTool.new()
		layer.begin(Mesh.PRIMITIVE_TRIANGLES)
		layer.set_normal(Vector3.UP)
		layers.append(layer)
	var x_step := Vector3.RIGHT * 0.045
	var z_step := Vector3.BACK * 0.045
	for row: int in range(-15, 16):
		for col: int in range(-15, 16):
			var radius := Vector2(col, row).length()
			if radius > 15.5:
				continue
			var wave := roundi(1.7 * sin(col * 0.57))
			var stripe := posmod(row - wave, 6)
			var index := 0 if stripe < 3 else 1
			if radius >= 12.5:
				index = 3 if radius >= 13.5 and radius < 14.5 else 2
			elif stripe == 0:
				index = 2
			var centre := Vector3(col * 0.096, ObjectBridges.WALK_CLEAR + ObjectBridges.CLEAR_MARGIN, row * 0.096)
			var layer := layers[index]
			for point: Vector3 in [centre - x_step - z_step, centre + x_step - z_step, centre + x_step + z_step,
					centre - x_step - z_step, centre + x_step + z_step, centre - x_step + z_step]:
				layer.add_vertex(point)
	for index: int in layers.size():
		mesh(GpuReadback.made(layers[index]), Vector3.ZERO, material(colours[index], 0.56))
