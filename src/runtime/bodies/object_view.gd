class_name RoomObjectView
extends Node3D

# Procedural appearance has no access to provenance, actions, or secret knowledge.
#
# Also the shapes for props that no asset pack supplies -- a well, a hearth, a bed, a
# lamp-post -- built from the same boxes and cylinders, so that a room the map furnishes
# from its own text is furnished whether or not a pack has a piece for the thing. Each is
# modelled with its front at local +Z, which is how MapProps turns it away from a wall.
var shape_kind: String
var appearance: String
var wood: StandardMaterial3D
var iron: StandardMaterial3D
var stone: StandardMaterial3D
## Where a bridge's parapet or rail is left open along an edge of its deck, each Vector3(from, to, edge) along
## the prop's X, the edge -1 or +1 across its Z: where a way down stands beside the deck and its landing is reached
## from it (PropSlots.deck_openings(), RoomWays.deck_mode()). Set before build().
var openings: Array[Vector3] = []
## A bridge that turns a corner in its room (FEAT.124, MAPEDIT.146: ways out on two sides that meet, Bridge over a Pool of
## Darkness 118677): 0 for a straight deck; +1 or -1 for an L, which comes in at the prop's -X edge and turns at the
## middle to leave by its +Z (+1) or -Z (-1) edge (ObjectBridges.build_turn(), PropSlots.span_slot()). Set before build().
var turn: int = 0
## Which of a kind's own variants this one is, the same for the same slot (MapProps.place()): a signpost's arms
## (SignKit.fingerpost()). Set before build().
var variety: int = 0
## The shared procedural shapes (MaterialLibrary.shapes(), TODO P.1 L1): every box, cylinder, sphere, capsule and torus
## of a piece is asked for here by its parameters, so equal pieces hold one mesh. A mesh from it is never changed.
var shapes: ShapeLibrary = MaterialLibrary.shapes()

## The shared material of this look (MaterialLibrary.standard()): the whole look is asked for here, since a
## material another piece holds is never changed afterwards. `flags` are MaterialLibrary.CULL_OFF, UNSHADED, ALPHA.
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

func cylinder(point: Vector3, radius: float, height: float, surface: Material, top: float = -1.0) -> MeshInstance3D:
	return mesh(shapes.cylinder(radius, radius if top < 0 else top, height, 16), point, surface)

func sphere(point: Vector3, radius: float, surface: Material) -> MeshInstance3D:
	return mesh(shapes.sphere(radius, radius * 2), point, surface)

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
			# A raised rim and inset water disk make a basin without imported art.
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
			for x: float in [-1.0, 1.0]:
				for z: float in [-0.32, 0.32]:
					box(Vector3(x, 0.4, z), Vector3(0.13, 0.8, 0.13), wood)
		"rug":
			box(Vector3(0, 0.025, 0), Vector3(3.3, 0.025, 2.0), material(Color(0.3, 0.23, 0.21)))
			# its field the clearance (ObjectBridges.WALK_CLEAR, FloorClear's) over the border's top (0.0375), never in its plane (FIX.571)
			box(Vector3(0, 0.0375 + (ObjectBridges.WALK_CLEAR + ObjectBridges.CLEAR_MARGIN) * 0.5, 0), Vector3(3.05, ObjectBridges.WALK_CLEAR + ObjectBridges.CLEAR_MARGIN, 1.75),
				material(Color(0.38, 0.3, 0.25)))
		"lever":
			box(Vector3.ZERO, Vector3(0.26, 0.4, 0.05), iron)
			var handle: MeshInstance3D = cylinder(Vector3(0, 0.04, 0.16), 0.035, 0.32, wood)
			handle.rotation.x = 0.7
			sphere(Vector3(0, 0.18, 0.26), 0.065, iron)
		"sign":
			box(Vector3.ZERO, Vector3(0.9, 0.32, 0.06), wood)
			# No invented door name or interaction badge.
		"fingerpost":
			SignKit.fingerpost(self, variety)
		"trade_sign":
			SignKit.trade_sign(self, variant)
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
		"corpse":
			var body: MeshInstance3D = mesh(shapes.capsule(0.23, 1.1), Vector3(0, 0.24, 0.15), material(Color(0.34, 0.3, 0.24)))
			body.rotation.x = PI / 2
			sphere(Vector3(0, 0.22, -0.57), 0.17, stone)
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
		"fountain_jet":
			build_fountain_jet()
		"windmill_tower":
			build_windmill_tower()
		"mill_shed":
			build_mill_shed()
		"beehive":
			build_beehive(variant)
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
		# From the map-variety plan, package 1 (docs/current/props-and-figures.md, "Where a prop stands"): what the prose names that
		# nothing drew, the trades of the shops, and the dressing of guilds, barracks, temples and
		# libraries.
		"rubble":
			ObjectVariety.build_rubble(self)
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
		"stone_blocks":
			ObjectVariety.build_stone_blocks(self)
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
		# TODO 3.10's small kinds (docs/current/props-and-figures.md, "Where a prop stands").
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
		"nest":
			ObjectVariety.build_nest(self)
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
	# Taller than the actors, with a high crown that leaves the ground readable.
	var dark: StandardMaterial3D = material(Color(0.18, 0.26, 0.13))
	var light: StandardMaterial3D = material(Color(0.28, 0.34, 0.16))
	branch(Vector3.ZERO, Vector3(0.15, 7.1, 0), 0.32)
	branch(Vector3(0.1, 4.3, 0), Vector3(-1.4, 7.4, 0.2), 0.18)
	branch(Vector3(0.1, 5.0, 0), Vector3(1.1, 8.0, 0.3), 0.16)
	crown(Vector3(-0.9, 7.3, 0), 1.7, dark, Vector3(1, 0.9, 1))
	crown(Vector3(0.8, 8.0, 0.4), 1.65, light)
	crown(Vector3(0, 9.1, -0.35), 1.45, dark)

func build_grove(variant: String) -> void:
	# A compact landscape symbol: several trees, not several gameplay entities.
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

## A flame (FireView) where the emissive cone that stood for one used to stand, `point` its middle,
## sized from the cone: a hearth's fire, a torch's or a candle's, by `kind`. The flame reaches a little
## higher and wider than the cone did, as a flame does.
func flame(point: Vector3, radius: float, height: float, kind: String = "torch") -> FireView:
	var fire: FireView = FireView.make(kind, radius * 2.8, height * 1.7)
	fire.position = point - Vector3.UP * height * 0.5
	add_child(fire)
	return fire

## The glowing bed of a fire, under its flame: a low mound of embers, emissive and unshaded.
func embers(point: Vector3, radius: float) -> void:
	var glow: StandardMaterial3D = material(Color(0.55, 0.16, 0.04), 0.85, MaterialLibrary.UNSHADED, 0.0, Color(0.8, 0.22, 0.04), 1.2)
	var bed: MeshInstance3D = sphere(point, radius, glow)
	bed.scale = Vector3(1.0, 0.28, 1.0)

## A stone ring with a winch over it.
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

## A figure on a plinth, all in stone.
func build_statue() -> void:
	box(Vector3(0, 0.3, 0), Vector3(0.95, 0.6, 0.95), stone)
	box(Vector3(0, 0.66, 0), Vector3(0.75, 0.12, 0.75), stone)
	mesh(shapes.capsule(0.22, 1.35), Vector3(0, 1.4, 0), stone)
	sphere(Vector3(0, 2.2, 0), 0.17, stone)
	for x: float in [-0.3, 0.3]:
		var arm: MeshInstance3D = cylinder(Vector3(x, 1.55, 0.05), 0.06, 0.7, stone)
		arm.rotation.z = -x * 0.9

## A fireplace: a stone surround against the wall behind it, with a fire in the opening.
func build_hearth() -> void:
	var soot: StandardMaterial3D = material(Color(0.42, 0.42, 0.4))
	box(Vector3(0, 0.8, -0.32), Vector3(1.7, 1.6, 0.3), soot)
	for x: float in [-0.68, 0.68]:
		box(Vector3(x, 0.55, -0.05), Vector3(0.34, 1.1, 0.5), soot)
	box(Vector3(0, 1.17, -0.03), Vector3(1.9, 0.16, 0.7), stone)
	box(Vector3(0, 0.02, 0.05), Vector3(1.5, 0.04, 0.9), soot)
	build_hearth_fire()

## The fire of a hearth alone: a log, its bed of embers and the flame, as they lie in the built hearth's opening. Stood
## by itself in the firebox of a hearth that is a model (the `hearth` kind, data/props/rules.json: the piece's `scale`,
## `dy` and `dz` fit it to the firebox), so the fire and what lights the room stay what they are with the built one.
func build_hearth_fire() -> void:
	var log_view: MeshInstance3D = box(Vector3(0, 0.12, -0.05), Vector3(0.7, 0.16, 0.16), wood)
	log_view.rotation.y = 0.25
	embers(Vector3(0, 0.08, -0.05), 0.3)
	flame(Vector3(0, 0.42, -0.05), 0.2, 0.62, "hearth")

## A wall torch in an iron bracket, at head height.
func build_torch() -> void:
	box(Vector3(0, 1.55, -0.05), Vector3(0.12, 0.2, 0.1), iron)
	var handle: MeshInstance3D = cylinder(Vector3(0, 1.7, 0.08), 0.03, 0.45, wood)
	handle.rotation.x = 0.35
	flame(Vector3(0, 2.02, 0.16), 0.09, 0.28)

## A lamp-post: an iron post with a lit lantern.
func build_lamp() -> void:
	cylinder(Vector3(0, 0.06, 0), 0.18, 0.12, iron)
	cylinder(Vector3(0, 1.3, 0), 0.05, 2.5, iron)
	box(Vector3(0, 2.65, 0), Vector3(0.26, 0.34, 0.26), iron)
	var glow: StandardMaterial3D = material(Color(1.0, 0.85, 0.5), 0.85, 0, 0.0, Color(0.9, 0.65, 0.25), 1.4)
	box(Vector3(0, 2.65, 0), Vector3(0.2, 0.26, 0.2), glow)
	box(Vector3(0, 2.86, 0), Vector3(0.32, 0.08, 0.32), iron)

## A bed with its head to the wall behind it.
func build_bed() -> void:
	box(Vector3(0, 0.22, 0), Vector3(1.05, 0.34, 2.0), wood)
	box(Vector3(0, 0.46, 0.05), Vector3(0.95, 0.14, 1.85), material(Color(0.78, 0.74, 0.62)))
	box(Vector3(0, 0.56, 0.25), Vector3(0.95, 0.06, 1.3), material(Color(0.45, 0.3, 0.28)))
	box(Vector3(0, 0.58, -0.72), Vector3(0.7, 0.12, 0.36), material(Color(0.9, 0.88, 0.8)))
	box(Vector3(0, 0.7, -1.0), Vector3(1.05, 0.85, 0.08), wood)
	box(Vector3(0, 0.5, 1.0), Vector3(1.05, 0.5, 0.08), wood)

## A bookshelf with its back to the wall behind it.
func build_shelf() -> void:
	for x: float in [-0.78, 0.78]:
		box(Vector3(x, 0.98, 0), Vector3(0.07, 1.96, 0.32), wood)
	box(Vector3(0, 0.98, -0.15), Vector3(1.6, 1.96, 0.03), wood)
	var tints: Array[Color] = [Color(0.5, 0.2, 0.15), Color(0.2, 0.3, 0.5), Color(0.55, 0.5, 0.3), Color(0.25, 0.4, 0.28)]
	for level: int in range(4):
		var height: float = 0.38 + level * 0.46
		box(Vector3(0, height, 0), Vector3(1.55, 0.05, 0.32), wood)
		var x: float = -0.62
		var i: int = level
		while x < 0.62:
			var width: float = 0.09 + (i % 3) * 0.03
			var tall: float = 0.28 + ((i * 7) % 4) * 0.03
			box(Vector3(x + width / 2, height + tall / 2 + 0.03, 0.0), Vector3(width, tall, 0.22), material(tints[i % tints.size()]))
			x += width + 0.015
			i += 1

## An altar: a stone block under a cloth, with candles.
func build_altar() -> void:
	box(Vector3(0, 0.45, 0), Vector3(1.4, 0.9, 0.7), stone)
	box(Vector3(0, 0.95, 0), Vector3(1.6, 0.1, 0.9), stone)
	box(Vector3(0, 1.02, 0), Vector3(1.5, 0.03, 0.62), material(Color(0.45, 0.12, 0.14)))
	for x: float in [-0.5, 0.5]:
		cylinder(Vector3(x, 1.18, 0), 0.035, 0.32, material(Color(0.9, 0.88, 0.78)))
		flame(Vector3(x, 1.4, 0), 0.03, 0.1, "candle")

## A heap of hay.
func build_hay() -> void:
	var straw: StandardMaterial3D = material(Color(0.74, 0.63, 0.3))
	var pile: MeshInstance3D = sphere(Vector3(0, 0.22, 0), 0.5, straw)
	pile.scale = Vector3(1.0, 0.55, 0.9)
	var side: MeshInstance3D = sphere(Vector3(0.35, 0.15, 0.2), 0.32, straw)
	side.scale = Vector3(1.0, 0.5, 1.0)
	var tuft: MeshInstance3D = sphere(Vector3(-0.3, 0.14, -0.25), 0.26, straw)
	tuft.scale = Vector3(1.0, 0.5, 1.0)

## A watering trough.
func build_trough() -> void:
	box(Vector3(0, 0.36, 0), Vector3(1.6, 0.42, 0.52), wood)
	box(Vector3(0, 0.53, 0), Vector3(1.48, 0.02, 0.4), material(Color(0.22, 0.42, 0.48)))
	for x: float in [-0.65, 0.65]:
		for z: float in [-0.18, 0.18]:
			box(Vector3(x, 0.09, z), Vector3(0.1, 0.18, 0.1), wood)

## A clump of flowers, in the colour the text gave them.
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

## A few mushrooms. Big and dark when the text called them huge, black or giant.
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

## A headstone with a rounded top.
func build_gravestone() -> void:
	box(Vector3(0, 0.4, 0), Vector3(0.5, 0.8, 0.12), stone)
	var top: MeshInstance3D = cylinder(Vector3(0, 0.8, 0), 0.25, 0.12, stone)
	top.rotation.x = PI / 2
	var mound: MeshInstance3D = sphere(Vector3(0, 0.02, 0.55), 0.42, material(Color(0.36, 0.3, 0.22)))
	mound.scale = Vector3(0.7, 0.25, 1.0)

## Old bones on the ground.
## With the words' skulls, skeletons or carcasses (`skull`): a skull or two among them, eyes to the
## room, and a ribcage.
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
	# A ribcage lying on its side: a spine and the ribs curving off it.
	var spine: MeshInstance3D = cylinder(Vector3(0.35, 0.05, -0.35), 0.03, 0.62, bone)
	spine.rotation = Vector3(PI / 2, 0.5, 0.0)
	for i: int in range(4):
		var ring: MeshInstance3D = mesh(shapes.torus(0.13 - i * 0.012, 0.155 - i * 0.012), Vector3(0.35, 0.12, -0.35) + Vector3(sin(0.5), 0, cos(0.5)) * (-0.2 + i * 0.13), bone)
		ring.rotation = Vector3(0.0, 0.5, PI / 2)
		ring.scale = Vector3(1.0, 1.0, 0.55)

## A skull on the ground: the cranium, a jaw, and the dark hollows of its eyes and nose, its face
## turned by `turn` from the prop's front.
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

## A small boat drawn up on the shore.
func build_boat() -> void:
	box(Vector3(0, 0.2, 0), Vector3(0.85, 0.36, 2.1), wood)
	var prow: MeshInstance3D = box(Vector3(0, 0.22, 1.25), Vector3(0.6, 0.36, 0.6), wood)
	prow.rotation.y = PI / 4
	box(Vector3(0, 0.4, 0), Vector3(0.65, 0.04, 1.95), material(Color(0.25, 0.17, 0.1)))
	for z: float in [-0.55, 0.45]:
		box(Vector3(0, 0.36, z), Vector3(0.8, 0.06, 0.2), wood)
	for x: float in [-0.44, 0.44]:
		box(Vector3(x, 0.4, 0), Vector3(0.06, 0.08, 2.1), wood)

## A two-wheeled cart.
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

## A mailbox on a post.
func build_mailbox() -> void:
	box(Vector3(0, 0.55, 0), Vector3(0.1, 1.1, 0.1), wood)
	box(Vector3(0, 1.25, 0), Vector3(0.3, 0.3, 0.46), iron)
	var lid: MeshInstance3D = cylinder(Vector3(0, 1.4, 0), 0.15, 0.46, iron)
	lid.rotation.x = PI / 2
	box(Vector3(0.18, 1.5, -0.1), Vector3(0.03, 0.22, 0.12), material(Color(0.75, 0.2, 0.15)))

## A weathered monolith standing alone: irregular, lichen-toned, taller than it is wide.
func build_standing_stone() -> void:
	var lichen: StandardMaterial3D = material(Color(0.46, 0.48, 0.42))
	var base: MeshInstance3D = box(Vector3(0.03, 0.55, 0), Vector3(0.42, 1.1, 0.3), lichen)
	base.rotation.y = 0.12
	var crown_block: MeshInstance3D = box(Vector3(-0.02, 1.2, 0.02), Vector3(0.3, 0.32, 0.22), lichen)
	crown_block.rotation.y = -0.08

## A wood-runged ladder propped flat against the wall behind it.
func build_ladder() -> void:
	for x: float in [-0.24, 0.24]:
		box(Vector3(x, 1.05, 0), Vector3(0.06, 2.1, 0.05), wood)
	for i: int in range(6):
		box(Vector3(0, 0.18 + i * 0.36, 0), Vector3(0.42, 0.05, 0.05), wood)

## A web strung corner to corner: more suggestion than substance, so it is translucent.
func build_cobweb() -> void:
	var silk: StandardMaterial3D = material(Color(0.85, 0.85, 0.82, 0.4), 0.85, MaterialLibrary.ALPHA)
	var sheet: MeshInstance3D = box(Vector3(0, 0.3, 0), Vector3(0.5, 0.5, 0.01), silk)
	sheet.rotation.z = PI / 4
	for angle: float in [0.5, -0.5]:
		var strand: MeshInstance3D = box(Vector3(0, 0.3, 0.01), Vector3(0.55, 0.015, 0.01), silk)
		strand.rotation.z = angle

## A framed picture hung flush against the wall behind it.
func build_wall_painting() -> void:
	box(Vector3(0, 1.5, -0.02), Vector3(0.62, 0.48, 0.03), wood)
	box(Vector3(0, 1.5, 0.0), Vector3(0.5, 0.36, 0.015), material(Color(0.4, 0.32, 0.22)))

## A raised stone coffin, lid included.
func build_sarcophagus() -> void:
	box(Vector3(0, 0.32, 0), Vector3(1.5, 0.55, 0.75), stone)
	box(Vector3(0, 0.62, 0), Vector3(1.6, 0.14, 0.85), stone)
	box(Vector3(0, 0.7, 0), Vector3(1.3, 0.03, 0.6), material(Color(0.42, 0.4, 0.36)))

## A few strands of ivy trailing down the wall behind it.
func build_vine() -> void:
	var leaf: StandardMaterial3D = material(Color(0.22, 0.34, 0.16))
	for i: int in range(4):
		var x: float = -0.24 + i * 0.16
		var length: float = 0.7 + (i % 3) * 0.25
		var strand: MeshInstance3D = cylinder(Vector3(x, 1.6 - length / 2, 0.02), 0.015, length, leaf)
		strand.rotation.x = 0.06 * (i - 1.5)

## The spout of a fountain whose basin is a pack piece: a column and its falling water.
func build_fountain_jet() -> void:
	# A fountain whose middle is a statue (the `fountain` kind's look "ulmo", data/props/rules.json): no post, the
	# water falls from round the statue's foot into the basin.
	if appearance == "ulmo":
		for i: int in range(6):
			var turn: float = i * PI / 3.0 + PI / 6.0
			cylinder(Vector3(cos(turn) * 1.15, 0.8, sin(turn) * 1.15), 0.03, 1.0, material(Color(0.36, 0.65, 0.68)))
		return
	cylinder(Vector3(0, 0.8, 0), 0.2, 1.1, stone, 0.13)
	cylinder(Vector3(0, 1.35, 0), 0.32, 0.1, stone)
	for i: int in range(4):
		var angle: float = i * PI / 2
		cylinder(Vector3(cos(angle) * 0.27, 0.84, sin(angle) * 0.27), 0.025, 0.93, material(Color(0.36, 0.65, 0.68)))

## A mill's tower, for the pack's sails to turn on: a tapering stone drum under a wooden cap,
## with a door on its front.
func build_windmill_tower() -> void:
	cylinder(Vector3(0, 1.8, 0), 1.1, 3.6, stone, 0.85)
	cylinder(Vector3(0, 3.9, 0), 1.0, 0.7, wood, 0.15)
	box(Vector3(0, 0.55, 1.0), Vector3(0.6, 1.1, 0.12), wood)

## A small timber mill-house beside a water-wheel: a box under a pitched roof.
func build_mill_shed() -> void:
	box(Vector3(0, 0.75, 0), Vector3(1.6, 1.5, 1.5), material(Color(0.42, 0.33, 0.22)))
	for x: float in [-0.42, 0.42]:
		var slope: MeshInstance3D = box(Vector3(x, 1.72, 0), Vector3(1.05, 0.08, 1.7), wood)
		slope.rotation.z = -x * 1.15
	box(Vector3(0, 0.45, 0.76), Vector3(0.5, 0.9, 0.05), wood)

## A straw skep: rings of straw narrowing to a dome, with the bees' door at the foot. Huge,
## giant or pyramidal when the text said so.
func build_beehive(variant: String) -> void:
	var straw: StandardMaterial3D = material(Color(0.72, 0.6, 0.3))
	var s: float = 2.2 if variant in ["huge", "giant", "pyramidal"] else 1.0
	for i: int in range(4):
		crown(Vector3(0, (0.14 + i * 0.2) * s, 0), (0.42 - i * 0.06) * s, straw, Vector3(1.0, 0.62, 1.0))
	box(Vector3(0, 0.16 * s, 0.36 * s), Vector3(0.12 * s, 0.09 * s, 0.06 * s), material(Color(0.15, 0.1, 0.06)))

## Two sets of irons bolted to the wall behind: a plate, a short hanging chain, a ring.
func build_shackles() -> void:
	for x: float in [-0.32, 0.32]:
		box(Vector3(x, 1.65, -0.03), Vector3(0.14, 0.14, 0.05), iron)
		for i: int in range(5):
			var flat: bool = i % 2 == 0
			box(Vector3(x, 1.5 - i * 0.13, 0.02), Vector3(0.09 if flat else 0.04, 0.14, 0.04 if flat else 0.09), iron)
		var cuff: MeshInstance3D = mesh(shapes.torus(0.05, 0.09), Vector3(x, 0.82, 0.03), iron)
		cuff.rotation.x = PI / 2

## Cones of dripstone rising from a cave floor. A room has no ceiling to hang stalactites
## from, so the text's stalactites stand here as stalagmites too. Crystal when the text said
## quartz or glittering, and lit from within when it said glowing.
func build_stalagmites(variant: String) -> void:
	var crystal: bool = variant in ["crystal", "quartz", "glittering", "glowing"]
	var rock: StandardMaterial3D = material(Color(0.62, 0.72, 0.8) if crystal else Color(0.62, 0.6, 0.56), 0.85, 0, 0.0,
		Color(0.25, 0.4, 0.5) if variant == "glowing" else Color.BLACK)
	var points: Array[Vector3] = [Vector3(0, 0, 0), Vector3(0.55, 0, 0.2), Vector3(-0.4, 0, 0.35), Vector3(0.15, 0, -0.5)]
	var heights: Array[float] = [1.5, 0.9, 1.9, 0.7]
	var radii: Array[float] = [0.3, 0.2, 0.34, 0.16]
	for i: int in range(points.size()):
		cylinder(points[i] + Vector3.UP * heights[i] / 2, radii[i], heights[i], rock, 0.03 if crystal else 0.0)

## A tall case clock against the wall behind it, face and pendulum to the room.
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

## A chessboard set out on a small table, ivory one side and ebony the other. Its dark squares stand the clearance (ObjectBridges.WALK_CLEAR, FloorClear's) over
## the board's top (0.78), never in its plane, where the two fought (FIX.571).
func build_chessboard() -> void:
	box(Vector3(0, 0.36, 0), Vector3(0.14, 0.72, 0.14), wood)
	box(Vector3(0, 0.75, 0), Vector3(0.92, 0.06, 0.92), material(Color(0.85, 0.8, 0.7)))
	var dark: StandardMaterial3D = material(Color(0.2, 0.18, 0.17))
	var square: float = ObjectBridges.WALK_CLEAR + ObjectBridges.CLEAR_MARGIN
	for row: int in range(8):
		for col: int in range(8):
			if (row + col) % 2 == 1:
				box(Vector3(-0.35 + col * 0.1, 0.78 + square * 0.5, -0.35 + row * 0.1), Vector3(0.1, square, 0.1), dark)
	var ivory: StandardMaterial3D = material(Color(0.92, 0.9, 0.82))
	var ebony: StandardMaterial3D = material(Color(0.12, 0.11, 0.1))
	for i: int in range(6):
		cylinder(Vector3(-0.3 + i * 0.12, 0.83, -0.35), 0.028, 0.09, ivory)
		cylinder(Vector3(-0.3 + i * 0.12, 0.83, 0.35), 0.028, 0.09, ebony)

## A body hanged from a beam against the wall behind it: rope, a limp form, and no more. Without `body` the rope alone
## (`hanged_rope`), over the Meshy hanged corpse that is the body since 2026-10-15 (data/props/rules.json `hanged`,
## MAPEDIT.18): its foot at the corpse's noose.
func build_hanged(rope: bool = true, body: bool = true) -> void:
	if rope:
		cylinder(Vector3(0, 2.6, 0), 0.02, 0.9, material(Color(0.55, 0.48, 0.32)))
	if not body:
		return
	mesh(shapes.capsule(0.19, 0.95), Vector3(0, 1.55, 0), material(Color(0.32, 0.29, 0.25)))
	sphere(Vector3(0, 2.12, 0.03), 0.14, material(Color(0.6, 0.55, 0.48)))
	for x: float in [-0.08, 0.08]:
		cylinder(Vector3(x, 0.85, 0), 0.06, 0.5, material(Color(0.3, 0.27, 0.23)))

## A body hanged where no wall stands (the kind's `standing`, TODO MAPEDIT.18): on a gibbet of its own, a post in a
## heap of stones with an arm and a brace, the body under the arm's end. A Hangman's Gallows (10965) and the dark
## forests' hanged had no wall to hang from.
func build_gibbet() -> void:
	var timber: StandardMaterial3D = material(Color(0.33, 0.25, 0.17))
	box(Vector3(-0.95, 1.6, 0.0), Vector3(0.18, 3.2, 0.18), timber)
	box(Vector3(-0.42, 3.13, 0.0), Vector3(1.3, 0.16, 0.16), timber)
	var brace: MeshInstance3D = box(Vector3(-0.66, 2.74, 0.0), Vector3(0.9, 0.1, 0.1), timber)
	brace.rotation.z = PI * 0.25
	for stone: Vector3 in [Vector3(-0.95, 0.12, 0.2), Vector3(-0.75, 0.1, -0.12), Vector3(-1.16, 0.1, -0.08)]:
		sphere(stone, 0.2, material(Color(0.42, 0.41, 0.38)))
	build_hanged()

## A scarecrow: a sack on a cross, straw for a head, a hat.
func build_scarecrow() -> void:
	cylinder(Vector3(0, 0.9, 0), 0.05, 1.8, wood)
	box(Vector3(0, 1.45, 0), Vector3(1.2, 0.06, 0.06), wood)
	box(Vector3(0, 1.22, 0), Vector3(0.5, 0.68, 0.3), material(Color(0.55, 0.45, 0.28)))
	sphere(Vector3(0, 1.75, 0), 0.17, material(Color(0.72, 0.6, 0.3)))
	cylinder(Vector3(0, 1.98, 0), 0.24, 0.2, material(Color(0.28, 0.22, 0.16)), 0.0)

## Whether this waterfront is the Elves' (MapRoomView.build_quay_edges(): the room's builders), set before building it.
var elven_waterfront: bool = false

## Draws itself again for the switch (ProfilesController.switch_spiders()): the web or the cocoons, or what stands in for them.
func apply_spider_comfort() -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	build(shape_kind, appearance)

