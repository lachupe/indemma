class_name ObjectVariety
extends RefCounted
## The map-variety kinds RoomObjectView builds (the map-variety plan, package 1, and TODO 3.10's small kinds): what the
## prose names that no kind drew, the shops' trades, the dressing of guilds, barracks, temples and libraries. Moved out
## of RoomObjectView (R5 of docs/tasks/optimize/PLAN.md); each builder takes the view it builds in as `view`.

## A rod from one point to another: a pole, a stave, a bow's limb.
static func rod(view: RoomObjectView, a: Vector3, b: Vector3, radius: float, surface: Material) -> MeshInstance3D:
	var segment: MeshInstance3D = view.cylinder((a + b) / 2, radius, a.distance_to(b), surface)
	segment.quaternion = Quaternion(Vector3.UP, (b - a).normalized())
	return segment

## A loaf of bread, long side along X.
static func loaf(view: RoomObjectView, point: Vector3, size: float = 0.1) -> void:
	var crust: StandardMaterial3D = view.material(Color(0.7, 0.47, 0.25))
	var body: MeshInstance3D = view.sphere(point, size, crust)
	body.scale = Vector3(1.7, 0.75, 1.0)

## A fish hanging by its tail, head down.
static func fish(view: RoomObjectView, point: Vector3, size: float, scales: StandardMaterial3D) -> void:
	var body: MeshInstance3D = view.sphere(point, size, scales)
	body.scale = Vector3(0.45, 2.1, 1.0)
	var tail: MeshInstance3D = view.box(point + Vector3.UP * size * 2.2, Vector3(0.02, size * 1.1, size * 1.4), scales)
	tail.rotation.x = PI / 4

## Two uprights and a rail across them at `top`, against the wall behind.
static func rail_frame(view: RoomObjectView, half: float, top: float) -> void:
	for x: float in [-half, half]:
		view.box(Vector3(x, top / 2, -0.1), Vector3(0.07, top, 0.07), view.wood)
	view.box(Vector3(0, top - 0.06, -0.08), Vector3(half * 2 + 0.1, 0.06, 0.06), view.wood)

## A frame of open shelves against the wall behind, `levels` of them; returns the shelves' heights.
static func shelf_frame(view: RoomObjectView, width: float, levels: int, depth: float = 0.34) -> Array[float]:
	var heights: Array[float] = []
	var top: float = 0.3 + levels * 0.42
	for x: float in [-width / 2, width / 2]:
		view.box(Vector3(x, top / 2, 0), Vector3(0.06, top, depth), view.wood)
	view.box(Vector3(0, top / 2, -depth / 2 + 0.015), Vector3(width, top, 0.03), view.wood)
	for level: int in range(levels):
		var height: float = 0.25 + level * 0.42
		view.box(Vector3(0, height, 0), Vector3(width, 0.04, depth), view.wood)
		heights.append(height + 0.02)
	view.box(Vector3(0, top, 0), Vector3(width + 0.06, 0.05, depth + 0.04), view.wood)
	return heights

## A heap of fallen stone: broken blocks and chips tumbled together, the largest underneath.
static func build_rubble(view: RoomObjectView) -> void:
	var shades: Array[StandardMaterial3D] = [view.material(Color(0.5, 0.49, 0.45)), view.material(Color(0.41, 0.4, 0.37)), view.material(Color(0.57, 0.55, 0.5))]
	var blocks: Array[Vector4] = [Vector4(-0.3, 0.2, 0.1, 0.5), Vector4(0.35, 0.16, -0.25, 0.42), Vector4(0.05, 0.46, -0.05, 0.36),
		Vector4(0.6, 0.1, 0.35, 0.26), Vector4(-0.7, 0.09, -0.4, 0.24), Vector4(-0.1, 0.08, 0.6, 0.2), Vector4(0.3, 0.06, 0.65, 0.14),
		Vector4(-0.55, 0.06, 0.5, 0.16), Vector4(0.75, 0.05, -0.55, 0.13)]
	for i: int in range(blocks.size()):
		var b: Vector4 = blocks[i]
		var piece: MeshInstance3D = view.box(Vector3(b.x, b.y, b.z), Vector3(b.w * 1.25, b.w * 0.75, b.w), shades[i % shades.size()])
		piece.rotation = Vector3(0.35 * float(i % 3) - 0.35, float(i) * 1.1, 0.3 * float((i + 1) % 3) - 0.3)

## Bulrushes at the water's edge: tall stalks each topped with a brown seed head, and a few blades.
static func build_cattails(view: RoomObjectView) -> void:
	var stalk: StandardMaterial3D = view.material(Color(0.36, 0.44, 0.22))
	var head: StandardMaterial3D = view.material(Color(0.36, 0.22, 0.12))
	for i: int in range(7):
		var angle: float = i * 2.39
		var reach: float = 0.08 + (i % 3) * 0.12
		var base := Vector3(cos(angle) * reach, 0, sin(angle) * reach)
		var tall: float = 1.1 + (i * 5 % 4) * 0.13
		view.cylinder(base + Vector3.UP * tall / 2, 0.012, tall, stalk)
		view.cylinder(base + Vector3.UP * (tall - 0.14), 0.035, 0.22, head)
	for i: int in range(5):
		var blade: MeshInstance3D = view.box(Vector3(cos(i * 1.7) * 0.18, 0.38, sin(i * 1.7) * 0.18), Vector3(0.035, 0.76, 0.008), stalk)
		blade.rotation = Vector3(0.0, i * 1.7, 0.22 if i % 2 == 0 else -0.22)

## A clump of heather: low, dense cushions of dark green under a haze of purple bloom.
static func build_heather(view: RoomObjectView) -> void:
	var leaf: StandardMaterial3D = view.material(Color(0.25, 0.3, 0.18))
	var bloom: StandardMaterial3D = view.material(Color(0.52, 0.3, 0.52))
	for i: int in range(3):
		var point := Vector3(cos(i * 2.1) * 0.24, 0, sin(i * 2.1) * 0.24)
		view.crown(point + Vector3.UP * 0.12, 0.32 - i * 0.04, leaf, Vector3(1.0, 0.55, 1.0))
		view.crown(point + Vector3.UP * 0.23, 0.27 - i * 0.04, bloom, Vector3(1.0, 0.35, 1.0))

## Gorse or furze: a spiny dark mound starred with yellow flowers.
static func build_gorse(view: RoomObjectView) -> void:
	var spines: StandardMaterial3D = view.material(Color(0.2, 0.3, 0.16))
	var bloom: StandardMaterial3D = view.material(Color(0.9, 0.75, 0.18))
	for i: int in range(5):
		var angle: float = i * 1.26
		view.cylinder(Vector3(cos(angle) * 0.22, 0.34, sin(angle) * 0.22), 0.2, 0.68, spines, 0.0)
	view.crown(Vector3(0, 0.3, 0), 0.36, spines, Vector3(1.0, 0.8, 1.0))
	for i: int in range(10):
		var angle: float = i * 2.4
		view.sphere(Vector3(cos(angle) * 0.32, 0.3 + (i % 3) * 0.13, sin(angle) * 0.32), 0.045, bloom)

## A cluster of crystals growing out of the rock, points outward, in the colour the words gave them
## and lit from within where they glow. Ore (`ore`, `copper`, `gold`, `silver`, `iron`, `mithril`)
## is a lump of rock shot through with bright veins instead.
static func build_crystals(view: RoomObjectView, variant: String) -> void:
	var rock: StandardMaterial3D = view.material(Color(0.38, 0.37, 0.36))
	var base: MeshInstance3D = view.sphere(Vector3(0, 0.08, 0), 0.45, rock)
	base.scale = Vector3(1.0, 0.45, 0.9)
	if variant in ["ore", "copper", "gold", "golden", "silver", "iron", "mithril"]:
		var tones: Dictionary = {"copper": Color(0.72, 0.42, 0.22), "gold": Color(0.85, 0.68, 0.25), "golden": Color(0.85, 0.68, 0.25),
			"silver": Color(0.8, 0.82, 0.85), "mithril": Color(0.82, 0.88, 0.95), "iron": Color(0.45, 0.35, 0.3)}
		var vein_tone: Color = tones.get(variant, Color(0.78, 0.7, 0.45))
		var vein: StandardMaterial3D = view.material(vein_tone, 0.35, 0, 0.8)
		var lump: MeshInstance3D = view.sphere(Vector3(0, 0.42, -0.05), 0.42, rock)
		lump.scale = Vector3(1.1, 0.9, 0.85)
		for i: int in range(6):
			var streak: MeshInstance3D = view.box(Vector3(cos(i * 1.05) * 0.32, 0.3 + (i % 3) * 0.15, sin(i * 1.05) * 0.28),
				Vector3(0.34, 0.035, 0.05), vein)
			streak.rotation = Vector3(0.0, -i * 1.05, 0.3 * (i % 2) - 0.15)
		return
	var colours: Dictionary = {"black": Color(0.14, 0.13, 0.16), "smoky": Color(0.3, 0.28, 0.3), "blue": Color(0.4, 0.55, 0.85),
		"azure": Color(0.35, 0.6, 0.9), "indigo": Color(0.3, 0.3, 0.7), "purple": Color(0.55, 0.35, 0.75),
		"amethyst": Color(0.58, 0.36, 0.78), "violet": Color(0.55, 0.35, 0.78), "green": Color(0.35, 0.7, 0.45),
		"red": Color(0.75, 0.2, 0.22), "rose": Color(0.85, 0.6, 0.65), "white": Color(0.88, 0.9, 0.92)}
	var tone: Color = colours.get(variant, Color(0.72, 0.82, 0.9))
	var glass: StandardMaterial3D = view.material(Color(0.62, 0.86, 0.82), 0.2, 0, 0.0, Color(0.35, 0.72, 0.66)) \
		if variant == "glowing" else view.material(tone, 0.2, 0, 0.0, tone * 0.12)
	for i: int in range(8):
		var angle: float = i * 2.39
		var lean: float = 0.0 if i == 0 else 0.3 + (i % 3) * 0.14
		var height: float = 1.25 if i == 0 else 0.45 + (i * 3 % 5) * 0.13
		var radius: float = 0.13 if i == 0 else 0.06 + (i % 3) * 0.025
		var shape: CylinderMesh = view.shapes.cylinder(radius, radius * 0.2, height, 6, 1)
		var pivot := Node3D.new()
		pivot.position = Vector3(cos(angle) * 0.16, 0.1, sin(angle) * 0.16) if i > 0 else Vector3(0, 0.1, 0)
		pivot.rotation = Vector3(sin(angle) * lean, 0.0, -cos(angle) * lean)
		view.add_child(pivot)
		var prism := MeshInstance3D.new()
		prism.mesh = shape
		prism.material_override = glass
		prism.position = Vector3.UP * height / 2
		pivot.add_child(prism)

## A rack of tools against the wall behind: two posts and rails, and a shovel, a rake, a saw and a
## hammer hung from pegs.
static func build_tool_rack(view: RoomObjectView) -> void:
	for x: float in [-0.62, 0.62]:
		view.box(Vector3(x, 0.9, -0.1), Vector3(0.08, 1.8, 0.08), view.wood)
	view.box(Vector3(0, 1.62, -0.07), Vector3(1.4, 0.08, 0.06), view.wood)
	view.box(Vector3(0, 0.5, -0.08), Vector3(1.4, 0.06, 0.05), view.wood)
	# The shovel, blade down.
	view.cylinder(Vector3(-0.4, 1.0, 0.0), 0.022, 1.2, view.wood)
	view.box(Vector3(-0.4, 0.33, 0.0), Vector3(0.22, 0.28, 0.025), view.iron)
	# The rake, head up.
	view.cylinder(Vector3(-0.1, 0.95, 0.0), 0.02, 1.25, view.wood)
	view.box(Vector3(-0.1, 1.56, 0.02), Vector3(0.36, 0.04, 0.04), view.iron)
	for i: int in range(6):
		view.box(Vector3(-0.25 + i * 0.06, 1.5, 0.04), Vector3(0.014, 0.1, 0.014), view.iron)
	# The saw, and the hammer beside it.
	view.box(Vector3(0.2, 1.2, 0.0), Vector3(0.13, 0.55, 0.01), view.iron)
	view.box(Vector3(0.2, 1.52, 0.0), Vector3(0.12, 0.13, 0.04), view.wood)
	view.cylinder(Vector3(0.45, 1.3, 0.0), 0.018, 0.4, view.wood)
	view.box(Vector3(0.45, 1.1, 0.0), Vector3(0.16, 0.06, 0.06), view.iron)

## A butcher's block, thick and scarred, a cleaver standing in it; behind it hams and a side of
## meat hung from hooks on a rail.
static func build_butcher_block(view: RoomObjectView) -> void:
	var block_wood: StandardMaterial3D = view.material(Color(0.46, 0.33, 0.2))
	var meat: StandardMaterial3D = view.material(Color(0.56, 0.2, 0.17))
	var fat: StandardMaterial3D = view.material(Color(0.86, 0.78, 0.66))
	view.box(Vector3(0, 0.45, 0.22), Vector3(0.9, 0.9, 0.62), block_wood)
	view.box(Vector3(0, 0.905, 0.22), Vector3(0.84, 0.015, 0.56), view.material(Color(0.52, 0.3, 0.22)))
	view.box(Vector3(0.12, 1.0, 0.24), Vector3(0.24, 0.18, 0.012), view.iron)
	var grip: MeshInstance3D = view.cylinder(Vector3(0.33, 1.06, 0.24), 0.022, 0.2, view.wood)
	grip.rotation.z = PI / 2
	rail_frame(view, 0.72, 2.0)
	for i: int in range(3):
		var x: float = -0.45 + i * 0.45
		view.box(Vector3(x, 1.86, -0.08), Vector3(0.02, 0.12, 0.02), view.iron)
		view.mesh(view.shapes.capsule(0.12 + (i % 2) * 0.03, 0.46 + (i % 2) * 0.12), Vector3(x, 1.55 - (i % 2) * 0.06, -0.06), meat)
		view.sphere(Vector3(x, 1.34 - (i % 2) * 0.1, -0.06), 0.07, fat)

## A baker's oven: a domed clay oven on a brick base, its mouth glowing, loaves cooling beside it.
static func build_bread_oven(view: RoomObjectView) -> void:
	var brick: StandardMaterial3D = view.material(Color(0.55, 0.36, 0.26))
	var clay: StandardMaterial3D = view.material(Color(0.62, 0.48, 0.36))
	view.box(Vector3(0, 0.4, 0.0), Vector3(1.5, 0.8, 1.1), brick)
	var dome: MeshInstance3D = view.sphere(Vector3(0, 0.82, -0.05), 0.62, clay)
	dome.scale = Vector3(1.0, 0.8, 0.85)
	view.cylinder(Vector3(0.3, 1.45, -0.3), 0.09, 0.55, brick)
	view.box(Vector3(0, 0.98, 0.49), Vector3(0.42, 0.3, 0.06), view.material(Color(0.08, 0.05, 0.04)))
	view.embers(Vector3(0, 0.86, 0.42), 0.16)
	view.flame(Vector3(0, 0.97, 0.44), 0.06, 0.14, "hearth")
	for i: int in range(3):
		loaf(view, Vector3(0.52, 0.86, 0.1 + i * 0.16), 0.08)
		loaf(view, Vector3(-0.52, 0.86, 0.1 + i * 0.16), 0.08)

## A baker's rack: open shelves stacked with loaves and rolls.
static func build_bread_shelf(view: RoomObjectView) -> void:
	for height: float in shelf_frame(view, 1.4, 4, 0.4):
		for i: int in range(5):
			loaf(view, Vector3(-0.52 + i * 0.26, height + 0.06, 0.03 * (i % 2)), 0.075 + (i % 3) * 0.012)

## A greengrocer's baskets along the wall, heaped with apples, cabbages, turnips and plums.
static func build_produce(view: RoomObjectView) -> void:
	var wicker: StandardMaterial3D = view.material(Color(0.62, 0.48, 0.28))
	var fruit: Array[Color] = [Color(0.7, 0.18, 0.15), Color(0.45, 0.6, 0.25), Color(0.85, 0.72, 0.4), Color(0.45, 0.25, 0.42)]
	for i: int in range(4):
		var x: float = -0.72 + i * 0.48
		view.cylinder(Vector3(x, 0.17, 0.0), 0.22, 0.34, wicker, 0.18)
		var tone: StandardMaterial3D = view.material(fruit[i])
		var size: float = 0.065 + (i % 2) * 0.03
		view.sphere(Vector3(x, 0.42, 0.0), size, tone)
		for j: int in range(6):
			view.sphere(Vector3(x + cos(j * 1.05) * 0.11, 0.36, sin(j * 1.05) * 0.11), size, tone)

## A fishmonger's rack: fish hung by the tail from two rails, and a tub of ice below.
static func build_fish_rack(view: RoomObjectView) -> void:
	var scales: StandardMaterial3D = view.material(Color(0.6, 0.64, 0.66), 0.4, 0, 0.35)
	rail_frame(view, 0.68, 1.75)
	view.box(Vector3(0, 1.15, -0.08), Vector3(1.4, 0.05, 0.05), view.wood)
	for row: float in [1.62, 1.1]:
		for i: int in range(5):
			fish(view, Vector3(-0.5 + i * 0.25, row - 0.28, -0.04), 0.07 + (i % 2) * 0.015, scales)
	view.cylinder(Vector3(0.0, 0.2, 0.2), 0.34, 0.4, view.wood)
	view.cylinder(Vector3(0.0, 0.405, 0.2), 0.3, 0.02, view.material(Color(0.84, 0.9, 0.92)))
	for i: int in range(3):
		var laid: MeshInstance3D = view.sphere(Vector3(-0.12 + i * 0.12, 0.44, 0.2), 0.06, scales)
		laid.scale = Vector3(0.5, 0.45, 2.0)

## A tailor's bolts of cloth: a frame of shelves, each holding rolls of a different colour, ends to
## the room.
static func build_cloth_bolts(view: RoomObjectView) -> void:
	var tints: Array[Color] = [Color(0.55, 0.18, 0.16), Color(0.2, 0.3, 0.55), Color(0.78, 0.72, 0.55), Color(0.28, 0.45, 0.28),
		Color(0.5, 0.35, 0.55), Color(0.82, 0.8, 0.76), Color(0.6, 0.45, 0.2), Color(0.25, 0.25, 0.28)]
	var heights: Array[float] = shelf_frame(view, 1.5, 3, 0.4)
	for level: int in range(heights.size()):
		for i: int in range(5):
			var roll: MeshInstance3D = view.cylinder(Vector3(-0.56 + i * 0.28, heights[level] + 0.12, 0.02), 0.115, 0.38,
				view.material(tints[(level * 5 + i * 3) % tints.size()]))
			roll.rotation.x = PI / 2

## A tailor's dummy: a padded torso on a stand, a half-made garment pinned over it.
static func build_dress_form(view: RoomObjectView) -> void:
	var padding: StandardMaterial3D = view.material(Color(0.8, 0.75, 0.62))
	var cloth: StandardMaterial3D = view.material(Color(0.32, 0.36, 0.56))
	for i: int in range(3):
		var angle: float = i * TAU / 3
		rod(view, Vector3(0, 0.45, 0), Vector3(cos(angle) * 0.3, 0.0, sin(angle) * 0.3), 0.02, view.wood)
	view.cylinder(Vector3(0, 0.75, 0), 0.025, 0.7, view.wood)
	var body: MeshInstance3D = view.mesh(view.shapes.capsule(0.2, 0.64), Vector3(0, 1.38, 0), padding)
	body.scale = Vector3(1.0, 1.0, 0.72)
	var skirt: MeshInstance3D = view.cylinder(Vector3(0, 1.2, 0), 0.23, 0.42, cloth, 0.19)
	skirt.scale = Vector3(1.0, 1.0, 0.78)
	view.sphere(Vector3(0, 1.76, 0), 0.05, view.wood)

## A jeweller's display case: a table-high cabinet with a glass top, rings and stones glinting on
## dark cloth inside.
static func build_jewel_case(view: RoomObjectView) -> void:
	var dark_wood: StandardMaterial3D = view.material(Color(0.28, 0.18, 0.12))
	view.box(Vector3(0, 0.42, 0.0), Vector3(1.3, 0.84, 0.6), dark_wood)
	view.box(Vector3(0, 0.85, 0.0), Vector3(1.2, 0.02, 0.5), view.material(Color(0.2, 0.08, 0.14)))
	var gold: StandardMaterial3D = view.material(Color(0.85, 0.68, 0.28), 0.3, 0, 0.8)
	var stones: Array[Color] = [Color(0.8, 0.12, 0.15), Color(0.15, 0.6, 0.3), Color(0.2, 0.35, 0.85), Color(0.92, 0.92, 0.95)]
	for i: int in range(8):
		var gem: StandardMaterial3D = view.material(stones[i % stones.size()], 0.1, 0, 0.0, stones[i % stones.size()] * 0.25)
		view.sphere(Vector3(-0.5 + i * 0.14, 0.885, 0.1 * (i % 2) - 0.05), 0.03, gem)
	for i: int in range(3):
		view.mesh(view.shapes.torus(0.025, 0.04), Vector3(-0.35 + i * 0.35, 0.87, 0.16), gold)
	var glass: StandardMaterial3D = view.material(Color(0.8, 0.88, 0.92, 0.22), 0.85, MaterialLibrary.ALPHA)
	view.box(Vector3(0, 0.97, 0.0), Vector3(1.3, 0.22, 0.6), glass)
	for x: float in [-0.64, 0.64]:
		view.box(Vector3(x, 0.97, 0.0), Vector3(0.03, 0.22, 0.6), dark_wood)

## A hide stretched to dry on a frame of poles, laced at the corners, and a pair of boots at its foot.
static func build_hide_frame(view: RoomObjectView) -> void:
	rod(view, Vector3(-0.55, 0.0, 0.05), Vector3(-0.5, 1.75, -0.08), 0.03, view.wood)
	rod(view, Vector3(0.55, 0.0, 0.05), Vector3(0.5, 1.75, -0.08), 0.03, view.wood)
	view.box(Vector3(0, 1.58, -0.06), Vector3(1.2, 0.05, 0.05), view.wood)
	view.box(Vector3(0, 0.3, 0.0), Vector3(1.2, 0.05, 0.05), view.wood)
	var hide: MeshInstance3D = view.box(Vector3(0, 0.95, -0.03), Vector3(0.82, 1.06, 0.025), view.material(Color(0.52, 0.37, 0.24)))
	hide.rotation.z = 0.05
	var lacing: StandardMaterial3D = view.material(Color(0.3, 0.22, 0.14))
	for corner: Vector2 in [Vector2(-0.43, 1.5), Vector2(0.43, 1.5), Vector2(-0.43, 0.4), Vector2(0.43, 0.4)]:
		rod(view, Vector3(corner.x, corner.y, -0.03), Vector3(corner.x * 1.18, corner.y + (0.08 if corner.y > 1.0 else -0.1), -0.05), 0.008, lacing)
	var leather: StandardMaterial3D = view.material(Color(0.32, 0.2, 0.12))
	for x: float in [0.72, 0.88]:
		view.box(Vector3(x, 0.05, 0.28), Vector3(0.12, 0.1, 0.27), leather)
		view.cylinder(Vector3(x, 0.24, 0.22), 0.06, 0.34, leather)

## An apothecary's shelves: jars, flasks and stoppered bottles of every colour in rows.
static func build_apothecary_shelf(view: RoomObjectView) -> void:
	var tints: Array[Color] = [Color(0.35, 0.55, 0.3), Color(0.55, 0.25, 0.2), Color(0.3, 0.35, 0.6), Color(0.75, 0.62, 0.3),
		Color(0.5, 0.3, 0.55), Color(0.82, 0.8, 0.72)]
	var cork: StandardMaterial3D = view.material(Color(0.55, 0.42, 0.28))
	var heights: Array[float] = shelf_frame(view, 1.4, 4, 0.32)
	for level: int in range(heights.size()):
		for i: int in range(6):
			var x: float = -0.56 + i * 0.22
			var tone: StandardMaterial3D = view.material(tints[(level * 2 + i) % tints.size()])
			if (level + i) % 2 == 0:
				view.cylinder(Vector3(x, heights[level] + 0.1, 0.02), 0.07, 0.2, tone)
				view.cylinder(Vector3(x, heights[level] + 0.215, 0.02), 0.06, 0.03, cork)
			else:
				view.sphere(Vector3(x, heights[level] + 0.08, 0.02), 0.075, tone)
				view.cylinder(Vector3(x, heights[level] + 0.19, 0.02), 0.022, 0.1, tone)
				view.cylinder(Vector3(x, heights[level] + 0.25, 0.02), 0.025, 0.03, cork)

## Herbs hung to dry: bunches tied upside down along a rail, and two jars below. Pipe-weed
## (`pipeweed`) hangs in broad brown leaves.
static func build_drying_herbs(view: RoomObjectView, variant: String) -> void:
	rail_frame(view, 0.72, 1.9)
	var twine: StandardMaterial3D = view.material(Color(0.6, 0.52, 0.36))
	for i: int in range(7):
		var x: float = -0.6 + i * 0.2
		view.box(Vector3(x, 1.76, -0.06), Vector3(0.012, 0.1, 0.012), twine)
		if variant == "pipeweed":
			var leaf_tone: StandardMaterial3D = view.material(Color(0.52, 0.38, 0.18) if i % 2 == 0 else Color(0.6, 0.48, 0.22))
			for j: int in range(3):
				var leaf: MeshInstance3D = view.box(Vector3(x + (j - 1) * 0.03, 1.5, -0.05), Vector3(0.12, 0.44, 0.01), leaf_tone)
				leaf.rotation = Vector3(0.0, (j - 1) * 0.5, (j - 1) * 0.15)
		else:
			var green: StandardMaterial3D = view.material(Color(0.3 + (i % 3) * 0.05, 0.42 + (i % 2) * 0.06, 0.22))
			var bunch: MeshInstance3D = view.cylinder(Vector3(x, 1.52, -0.05), 0.08, 0.36, green, 0.02)
			bunch.rotation.x = PI
	var clay: StandardMaterial3D = view.material(Color(0.6, 0.45, 0.32))
	view.cylinder(Vector3(-0.3, 0.15, 0.12), 0.12, 0.3, clay)
	view.cylinder(Vector3(0.1, 0.12, 0.15), 0.1, 0.24, clay)

## A locksmith's board of keys: a plank on the wall hung with keys of every size, and a padlock.
static func build_key_rack(view: RoomObjectView) -> void:
	view.box(Vector3(0, 1.5, -0.12), Vector3(0.9, 0.62, 0.04), view.wood)
	var brass: StandardMaterial3D = view.material(Color(0.72, 0.6, 0.32), 0.85, 0, 0.6)
	for row: int in range(3):
		for i: int in range(5):
			var point := Vector3(-0.32 + i * 0.16, 1.72 - row * 0.2, -0.09)
			var metal: StandardMaterial3D = brass if (row + i) % 2 == 0 else view.iron
			var bow: MeshInstance3D = view.mesh(view.shapes.torus(0.015, 0.028), point, metal)
			bow.rotation.x = PI / 2
			view.box(point + Vector3(0, -0.07, 0), Vector3(0.012, 0.1, 0.012), metal)
			view.box(point + Vector3(0.012, -0.11, 0), Vector3(0.02, 0.025, 0.01), metal)
	view.box(Vector3(0.3, 1.08, -0.08), Vector3(0.1, 0.1, 0.05), view.iron)
	var hoop: MeshInstance3D = view.mesh(view.shapes.torus(0.03, 0.045), Vector3(0.3, 1.14, -0.08), view.iron)
	hoop.rotation.x = PI / 2

## A bowyer's rack: bows standing in a frame, strung and bent, and a quiver of arrows beside it.
static func build_bow_rack(view: RoomObjectView) -> void:
	view.box(Vector3(0, 0.08, -0.05), Vector3(1.3, 0.06, 0.2), view.wood)
	view.box(Vector3(0, 1.45, -0.1), Vector3(1.3, 0.06, 0.06), view.wood)
	for x: float in [-0.65, 0.65]:
		view.box(Vector3(x, 0.75, -0.1), Vector3(0.06, 1.5, 0.06), view.wood)
	var yew: StandardMaterial3D = view.material(Color(0.55, 0.38, 0.2))
	var string: StandardMaterial3D = view.material(Color(0.85, 0.82, 0.72))
	for b: int in range(4):
		var x: float = -0.45 + b * 0.3
		var points: Array[Vector3] = []
		for k: int in range(6):
			var t: float = k / 5.0
			points.append(Vector3(x, 0.12 + t * 1.6, -0.02 + sin(t * PI) * 0.16))
		for k: int in range(5):
			rod(view, points[k], points[k + 1], 0.018, yew)
		rod(view, points[0], points[5], 0.004, string)
	var leather: StandardMaterial3D = view.material(Color(0.36, 0.23, 0.14))
	var quiver: MeshInstance3D = view.cylinder(Vector3(0.85, 0.35, 0.1), 0.1, 0.7, leather, 0.08)
	quiver.rotation.z = -0.12
	var fletching: StandardMaterial3D = view.material(Color(0.75, 0.72, 0.66))
	for i: int in range(5):
		var top := Vector3(0.8 + (i % 3) * 0.04, 0.82 + (i % 2) * 0.05, 0.06 + float(i / 3) * 0.06)
		rod(view, Vector3(0.86, 0.3, 0.1), top, 0.008, view.wood)
		view.box(top + Vector3(0, -0.05, 0), Vector3(0.012, 0.08, 0.035), fletching)

## A brewer's vat: a great barrel lying on a cradle, hooped with iron, with a tap in its head and a
## bucket under it.
static func build_vat(view: RoomObjectView) -> void:
	var body: MeshInstance3D = view.cylinder(Vector3(0, 0.78, 0.0), 0.62, 1.3, view.wood)
	body.rotation.x = PI / 2
	for z: float in [-0.55, -0.18, 0.18, 0.55]:
		var hoop: MeshInstance3D = view.cylinder(Vector3(0, 0.78, z), 0.635, 0.06, view.iron)
		hoop.rotation.x = PI / 2
	for z: float in [-0.4, 0.4]:
		view.box(Vector3(0, 0.1, z), Vector3(1.2, 0.2, 0.14), view.wood)
	var tap: MeshInstance3D = view.cylinder(Vector3(0, 0.45, 0.72), 0.03, 0.16, view.iron)
	tap.rotation.x = PI / 2
	view.box(Vector3(0, 0.4, 0.79), Vector3(0.04, 0.08, 0.04), view.iron)
	view.cylinder(Vector3(0, 0.09, 0.82), 0.12, 0.18, view.wood, 0.1)

## A mason's yard: squared blocks of stone stacked and ready, a smaller one set aside, the chips of
## the work round them.
static func build_stone_blocks(view: RoomObjectView) -> void:
	var dressed: StandardMaterial3D = view.material(Color(0.62, 0.6, 0.55))
	var centres: Array[Vector3] = [Vector3(-0.45, 0.225, -0.2), Vector3(0.4, 0.225, -0.25), Vector3(-0.05, 0.66, -0.22), Vector3(0.6, 0.2, 0.55)]
	var sizes: Array[Vector3] = [Vector3(0.8, 0.45, 0.5), Vector3(0.8, 0.45, 0.5), Vector3(0.75, 0.42, 0.5), Vector3(0.6, 0.4, 0.45)]
	var turns: Array[float] = [0.05, -0.08, 0.12, 0.5]
	for i: int in range(centres.size()):
		var block_view: MeshInstance3D = view.box(centres[i], sizes[i], dressed if i % 2 == 0 else view.stone)
		block_view.rotation.y = turns[i]
	for i: int in range(7):
		var chip: MeshInstance3D = view.box(Vector3(-0.6 + i * 0.2, 0.03, 0.5 + (i % 3) * 0.12), Vector3(0.08, 0.05, 0.06), dressed)
		chip.rotation.y = i * 0.8

## A practice dummy: a post on a crossed foot, a crossbar for arms, a straw-stuffed sack for a body,
## a sack head, and a battered wooden shield strapped on.
static func build_training_dummy(view: RoomObjectView) -> void:
	var burlap: StandardMaterial3D = view.material(Color(0.64, 0.54, 0.35))
	var straw: StandardMaterial3D = view.material(Color(0.8, 0.7, 0.38))
	for turn: float in [0.0, PI / 2]:
		var foot: MeshInstance3D = view.box(Vector3(0, 0.05, 0), Vector3(0.8, 0.1, 0.12), view.wood)
		foot.rotation.y = turn
	view.cylinder(Vector3(0, 0.9, 0), 0.06, 1.8, view.wood)
	view.mesh(view.shapes.capsule(0.22, 0.78), Vector3(0, 1.2, 0), burlap)
	view.box(Vector3(0, 1.42, 0), Vector3(1.1, 0.07, 0.07), view.wood)
	view.sphere(Vector3(0, 1.76, 0), 0.16, burlap)
	for i: int in range(4):
		var tuft: MeshInstance3D = view.box(Vector3(-0.1 + i * 0.07, 1.05 + (i % 2) * 0.2, 0.2), Vector3(0.015, 0.14, 0.015), straw)
		tuft.rotation.z = 0.5 * (i % 2) - 0.25
	var shield: MeshInstance3D = view.cylinder(Vector3(0.3, 1.18, 0.2), 0.22, 0.04, view.material(Color(0.45, 0.32, 0.2)))
	shield.rotation = Vector3(PI / 2, 0.0, 0.0)
	view.sphere(Vector3(0.3, 1.18, 0.23), 0.05, view.iron)

## A lectern: a post on a foot, a sloping desk, and a great book lying open on it by a candle.
static func build_lectern(view: RoomObjectView) -> void:
	view.box(Vector3(0, 0.04, 0), Vector3(0.5, 0.08, 0.4), view.wood)
	view.cylinder(Vector3(0, 0.55, 0), 0.07, 1.0, view.wood)
	var desk := Node3D.new()
	desk.position = Vector3(0, 1.1, 0)
	desk.rotation.x = 0.45
	view.add_child(desk)
	var parts: Array[MeshInstance3D] = [view.box(Vector3.ZERO, Vector3(0.62, 0.05, 0.46), view.wood),
		view.box(Vector3(0, 0.035, 0), Vector3(0.56, 0.02, 0.38), view.material(Color(0.42, 0.14, 0.12))),
		view.box(Vector3(-0.13, 0.055, 0), Vector3(0.25, 0.025, 0.35), view.material(Color(0.88, 0.84, 0.72))),
		view.box(Vector3(0.13, 0.055, 0), Vector3(0.25, 0.025, 0.35), view.material(Color(0.9, 0.86, 0.74)))]
	for part: MeshInstance3D in parts:
		view.remove_child(part)
		desk.add_child(part)
	view.cylinder(Vector3(0.36, 1.2, -0.1), 0.025, 0.14, view.material(Color(0.92, 0.88, 0.75)))
	view.flame(Vector3(0.36, 1.31, -0.1), 0.015, 0.05, "candle")

## A rack of pigeonholes, rolled scrolls in each with their ends to the room.
static func build_scroll_rack(view: RoomObjectView) -> void:
	var parchment: StandardMaterial3D = view.material(Color(0.85, 0.78, 0.6))
	var seal: StandardMaterial3D = view.material(Color(0.6, 0.12, 0.1))
	view.box(Vector3(0, 0.85, -0.16), Vector3(1.3, 1.7, 0.03), view.wood)
	for x: int in range(6):
		view.box(Vector3(-0.63 + x * 0.252, 0.85, 0), Vector3(0.04, 1.7, 0.34), view.wood)
	for y: int in range(5):
		view.box(Vector3(0, 0.02 + y * 0.42, 0), Vector3(1.3, 0.04, 0.34), view.wood)
	for row: int in range(4):
		for col: int in range(5):
			for k: int in range(1 + (row + col) % 3):
				var roll: MeshInstance3D = view.cylinder(Vector3(-0.505 + col * 0.252 + (k - 1) * 0.07, 0.1 + row * 0.42 + (k % 2) * 0.06, 0.02),
					0.035, 0.3, parchment)
				roll.rotation.x = PI / 2
			if (row * 5 + col) % 4 == 1:
				view.sphere(Vector3(-0.505 + col * 0.252, 0.12 + row * 0.42, 0.18), 0.02, seal)

## A tall iron candle-stand: a three-legged foot, a stem, and a ring of lit candles.
static func build_candle_stand(view: RoomObjectView) -> void:
	var wax: StandardMaterial3D = view.material(Color(0.92, 0.88, 0.75))
	for i: int in range(3):
		var angle: float = i * TAU / 3
		rod(view, Vector3(0, 0.3, 0), Vector3(cos(angle) * 0.28, 0.0, sin(angle) * 0.28), 0.02, view.iron)
	view.cylinder(Vector3(0, 0.85, 0), 0.03, 1.4, view.iron)
	view.cylinder(Vector3(0, 1.56, 0), 0.3, 0.03, view.iron)
	for i: int in range(5):
		var angle: float = i * TAU / 5
		var at := Vector3(cos(angle) * 0.24, 1.66, sin(angle) * 0.24)
		view.cylinder(at, 0.03, 0.18, wax)
		view.flame(at + Vector3.UP * 0.13, 0.018, 0.06, "candle")

## Two rows of pews, a seat and a back each, facing the room's middle.
static func build_pews(view: RoomObjectView) -> void:
	for z: float in [-0.5, 0.55]:
		view.box(Vector3(0, 0.45, z), Vector3(1.8, 0.07, 0.4), view.wood)
		view.box(Vector3(0, 0.75, z - 0.2), Vector3(1.8, 0.55, 0.06), view.wood)
		for x: float in [-0.88, 0.88]:
			view.box(Vector3(x, 0.45, z - 0.02), Vector3(0.06, 0.9, 0.46), view.wood)

## A soldiers' bunk: two beds one over the other in a timber frame, with a blanket on each and a
## ladder at the foot.
static func build_bunk(view: RoomObjectView) -> void:
	var blanket: StandardMaterial3D = view.material(Color(0.4, 0.34, 0.28))
	var linen: StandardMaterial3D = view.material(Color(0.76, 0.72, 0.62))
	for x: float in [-0.5, 0.5]:
		for z: float in [-0.95, 0.95]:
			view.box(Vector3(x, 0.95, z), Vector3(0.08, 1.9, 0.08), view.wood)
	for level: float in [0.3, 1.25]:
		view.box(Vector3(0, level, 0), Vector3(1.05, 0.12, 1.95), view.wood)
		view.box(Vector3(0, level + 0.1, 0.03), Vector3(0.92, 0.1, 1.8), linen)
		view.box(Vector3(0, level + 0.17, 0.25), Vector3(0.93, 0.05, 1.25), blanket)
	for i: int in range(4):
		view.box(Vector3(0.3, 0.45 + i * 0.28, 0.99), Vector3(0.3, 0.04, 0.04), view.wood)

## A mine cart (TODO 3.10): an open wooden tub bound in iron on four small flanged wheels, its length along Z.
## `rails`: at the end of a short run of iron rails on sleepers, the wheels on the rails, as the MUME mine cart
## "stands here on the end of a pair of iron rails". `loaded`: heaped with ore. `wrecked`: a wheel gone and the cart
## on its side.
static func build_mine_cart(view: RoomObjectView, variant: String) -> void:
	var lift: float = 0.0
	if variant == "rails":
		for x: float in [-0.34, 0.34]:
			view.box(Vector3(x, 0.035, 0.0), Vector3(0.06, 0.07, 2.4), view.iron)
		for i: int in range(6):
			view.box(Vector3(0.0, 0.02, -1.05 + i * 0.42), Vector3(0.95, 0.04, 0.16), view.wood)
		lift = 0.07
	var body := Node3D.new()
	view.add_child(body)
	var strap: StandardMaterial3D = view.iron
	var parts: Array[MeshInstance3D] = []
	# The tub, a little wider at the top than at its floor, as mine tubs are.
	parts.append(view.box(Vector3(0, 0.36, 0), Vector3(0.66, 0.06, 0.98), view.wood))
	for x: float in [-1.0, 1.0]:
		var side: MeshInstance3D = view.box(Vector3(x * 0.37, 0.62, 0), Vector3(0.06, 0.5, 1.08), view.wood)
		side.rotation.z = -x * 0.12
		parts.append(side)
	for z: float in [-1.0, 1.0]:
		var end: MeshInstance3D = view.box(Vector3(0, 0.62, z * 0.52), Vector3(0.8, 0.5, 0.06), view.wood)
		end.rotation.x = z * 0.12
		parts.append(end)
	# Iron bands round the top and the middle, and the corner straps.
	for height: float in [0.5, 0.84]:
		var reach: float = 0.36 + (height - 0.36) * 0.12
		for x: float in [-1.0, 1.0]:
			var band: MeshInstance3D = view.box(Vector3(x * (reach + 0.04), height, 0), Vector3(0.03, 0.05, 1.12), strap)
			band.rotation.z = -x * 0.12
			parts.append(band)
		for z: float in [-1.0, 1.0]:
			var band: MeshInstance3D = view.box(Vector3(0, height, z * (reach + 0.19)), Vector3(0.84, 0.05, 0.03), strap)
			band.rotation.x = z * 0.12
			parts.append(band)
	# Under it, two axles and four wheels; a wrecked cart has lost one.
	for z: float in [-0.32, 0.32]:
		var axle: MeshInstance3D = view.cylinder(Vector3(0, 0.2, z), 0.035, 0.78, strap)
		axle.rotation.z = PI / 2
		parts.append(axle)
		for x: float in [-0.34, 0.34]:
			if variant == "wrecked" and x > 0.0 and z > 0.0:
				continue
			var wheel: MeshInstance3D = view.cylinder(Vector3(x, 0.2, z), 0.2, 0.06, strap)
			wheel.rotation.z = PI / 2
			parts.append(wheel)
			var flange: MeshInstance3D = view.cylinder(Vector3(x - signf(x) * 0.035, 0.2, z), 0.23, 0.02, strap)
			flange.rotation.z = PI / 2
			parts.append(flange)
	if variant == "loaded":
		var heap: MeshInstance3D = view.sphere(Vector3(0, 0.8, 0), 0.4, view.material(Color(0.4, 0.34, 0.3)))
		heap.scale = Vector3(0.85, 0.42, 1.2)
		parts.append(heap)
	for part: MeshInstance3D in parts:
		part.reparent(body, false)
	body.position.y = lift
	if variant == "wrecked":
		# Over on its side, with the lost wheel lying beside it.
		body.rotation = Vector3(0.0, 0.0, PI / 2 - 0.12)
		body.position.x = 0.25
		settle(body)
		view.cylinder(Vector3(0.5, 0.03, 0.6), 0.2, 0.06, strap)

## Lifts a node built under this view so that the lowest of its meshes rests on the floor.
static func settle(node: Node3D) -> void:
	var lowest: float = INF
	for child: Node in node.find_children("*", "MeshInstance3D", true, false):
		var drawn := child as MeshInstance3D
		var box_in_view: AABB = (node.transform * drawn.transform) * drawn.get_aabb()
		lowest = minf(lowest, box_in_view.position.y)
	if lowest < INF:
		node.position.y -= lowest

## A cauldron on three short legs (TODO 3.10): an iron pot, round below, with a rolled rim, two ring handles and
## something dark in it; its underside stands high enough for a fire to burn under it (build_cauldron_fire()).
static func build_cauldron(view: RoomObjectView) -> void:
	var pot_iron: StandardMaterial3D = view.material(Color(0.16, 0.16, 0.17), 0.6, MaterialLibrary.CULL_OFF, 0.4)
	var bowl: MeshInstance3D = view.mesh(view.shapes.sphere(0.42, 0.42, -1, -1, true), Vector3(0, 0.7, 0), pot_iron)
	# The hemisphere's dome is up; turned over it is the pot's belly, open at the top.
	bowl.rotation.x = PI
	bowl.scale = Vector3(1.0, 0.9, 1.0)
	var wall: MeshInstance3D = view.cylinder(Vector3(0, 0.76, 0), 0.42, 0.12, pot_iron, 0.4)
	wall.name = "Wall"
	view.cylinder(Vector3(0, 0.83, 0), 0.43, 0.035, pot_iron)
	# The stew, a little below the rim.
	view.cylinder(Vector3(0, 0.78, 0), 0.39, 0.02, view.material(Color(0.24, 0.2, 0.12)))
	for i: int in range(3):
		var angle: float = i * TAU / 3 + PI / 6
		var top := Vector3(cos(angle) * 0.3, 0.5, sin(angle) * 0.3)
		var foot := Vector3(cos(angle) * 0.4, 0.0, sin(angle) * 0.4)
		rod(view, top, foot, 0.035, pot_iron)
		view.sphere(foot + Vector3(0, 0.03, 0), 0.05, pot_iron)
	for x: float in [-1.0, 1.0]:
		var ring: MeshInstance3D = view.mesh(view.shapes.torus(0.05, 0.075, 12, 6), Vector3(x * 0.45, 0.8, 0), pot_iron)
		ring.rotation.x = PI / 2

## The fire under a cauldron (TODO 3.10), for the appearance `fire` only: a ring of stones, two logs, embers and a
## low flame between the legs. Any other appearance builds nothing, so the kind's cauldron stands cold.
static func build_cauldron_fire(view: RoomObjectView, variant: String) -> void:
	if variant != "fire":
		return
	for i: int in range(9):
		var angle: float = i * TAU / 9 + 0.2
		view.sphere(Vector3(cos(angle) * 0.62, 0.06, sin(angle) * 0.62), 0.09, view.stone)
	for turn: float in [0.5, -0.8]:
		var log_view: MeshInstance3D = view.box(Vector3(0, 0.07, 0), Vector3(0.5, 0.1, 0.1), view.wood)
		log_view.rotation = Vector3(0.0, turn, 0.0)
	view.embers(Vector3(0, 0.06, 0), 0.24)
	var fire: FireView = FireView.make("campfire", 0.42, 0.42)
	fire.position = Vector3(0, 0.08, 0)
	view.add_child(fire)

## A clothesline (TODO 3.10): two posts with a cross-piece each and a sagging line between them along Z, washing
## pegged on it -- a sheet, shirts, a cloth -- in faded colours.
static func build_clothesline(view: RoomObjectView) -> void:
	var span: float = 1.25
	var top: float = 1.8
	for z: float in [-span, span]:
		view.box(Vector3(0, top * 0.5, z), Vector3(0.09, top, 0.09), view.wood)
		view.box(Vector3(0, top - 0.06, z), Vector3(0.5, 0.06, 0.07), view.wood)
	var rope: StandardMaterial3D = view.material(Color(0.7, 0.64, 0.5))
	var sag: float = 0.12
	var line_at: Callable = func(z: float) -> float: return top - 0.08 - sag * (1.0 - (z * z) / (span * span))
	for i: int in range(6):
		var z0: float = -span + i * span / 3.0
		var z1: float = z0 + span / 3.0
		for x: float in [-0.2, 0.2]:
			var y0: float = line_at.call(z0)
			var y1: float = line_at.call(z1)
			rod(view, Vector3(x, y0, z0), Vector3(x, y1, z1), 0.008, rope)
	# The washing: on the near line a sheet and a shirt, on the far one two cloths.
	var washing: Array[Array] = [
		[0.2, -0.6, 0.9, 0.85, Color(0.86, 0.84, 0.78)],
		[0.2, 0.55, 0.5, 0.55, Color(0.42, 0.5, 0.62)],
		[-0.2, -0.05, 0.45, 0.6, Color(0.7, 0.6, 0.4)],
		[-0.2, 0.8, 0.35, 0.45, Color(0.6, 0.32, 0.28)],
	]
	for item: Array in washing:
		var x: float = item[0]
		var z: float = item[1]
		var wide: float = item[2]
		var tall: float = item[3]
		var cloth_tone: Color = item[4]
		var cloth: StandardMaterial3D = view.material(cloth_tone, 0.85, MaterialLibrary.CULL_OFF)
		var line_y: float = line_at.call(z)
		var hung: MeshInstance3D = view.box(Vector3(x, line_y - tall * 0.5, z), Vector3(0.015, tall, wide), cloth)
		hung.rotation.x = 0.04 * signf(z)

## A carved band on a wall (TODO 3.10): a dressed stone panel 2.4 wide, its face at the wall prop's slot and its back
## sunk 0.9 into the wall or the rock face behind it, between a fillet above and below, and carved in low relief.
## The appearance picks the carving: dwarvish geometry by default (lozenges between squares, two scored lines),
## `figures` a row of five bearded figures with axes, `runes` a line of cut strokes. Stone a shade lighter than the
## panel, and nothing standing more than 0.07 proud of it, so that it reads as the wall's own, not as a thing on it.
static func build_wall_relief(view: RoomObjectView, variant: String) -> void:
	var dressed: StandardMaterial3D = view.material(Color(0.46, 0.45, 0.42))
	var raised: StandardMaterial3D = view.material(Color(0.55, 0.54, 0.5))
	var width: float = 2.4
	var middle: float = 1.7
	var tall: float = 0.55 if variant == "runes" else 0.9
	view.box(Vector3(0, middle, -0.45), Vector3(width, tall, 0.9), dressed)
	for y: float in [middle - tall / 2 + 0.03, middle + tall / 2 - 0.03]:
		view.box(Vector3(0, y, 0.02), Vector3(width + 0.1, 0.07, 0.06), raised)
	match variant:
		"figures":
			for i: int in range(5):
				var x: float = -0.96 + i * 0.48
				var foot: float = middle - tall / 2 + 0.08
				view.box(Vector3(x, foot + 0.17, 0.015), Vector3(0.2, 0.34, 0.035), raised)
				view.box(Vector3(x, foot + 0.41, 0.015), Vector3(0.12, 0.13, 0.035), raised)
				view.box(Vector3(x, foot + 0.3, 0.035), Vector3(0.1, 0.14, 0.02), raised)
				var haft: MeshInstance3D = view.box(Vector3(x + 0.13, foot + 0.3, 0.02), Vector3(0.025, 0.42, 0.03), raised)
				haft.rotation.z = -0.25
				view.box(Vector3(x + 0.19, foot + 0.48, 0.02), Vector3(0.1, 0.09, 0.03), raised)
		"runes":
			for i: int in range(10):
				var x: float = -1.04 + i * 0.23
				view.box(Vector3(x, middle, 0.01), Vector3(0.025, 0.24, 0.025), raised)
				var twig: MeshInstance3D = view.box(Vector3(x + 0.05, middle + (0.05 if i % 2 else -0.04), 0.01), Vector3(0.022, 0.13, 0.025), raised)
				twig.rotation.z = 0.7 if i % 3 else -0.7
		_:
			for i: int in range(7):
				var lozenge: MeshInstance3D = view.box(Vector3(-1.02 + i * 0.34, middle, 0.015), Vector3(0.2, 0.2, 0.035), raised)
				lozenge.rotation.z = PI / 4
				if i < 6:
					view.box(Vector3(-0.85 + i * 0.34, middle, 0.01), Vector3(0.07, 0.07, 0.03), raised)
			for y: float in [middle - 0.25, middle + 0.25]:
				view.box(Vector3(0, y, 0.005), Vector3(width - 0.1, 0.025, 0.02), raised)

## Webbed cocoons (TODO 3.10), the spiders' larder beside the cobweb: by default three man-sized silk-wrapped bundles
## (1.0 to 1.3 long, so that they read in a dark forest) hanging at
## different heights on threads from a tangle of web 3.2 up (a ceiling, a branch); `ground` three lying on the floor in
## loose strands, one burst open; `eggs` a clump of pale egg-sacs glued in a web sheet on the floor, and one hanging.
static func build_cocoon(view: RoomObjectView, variant: String) -> void:
	var silk: StandardMaterial3D = view.material(Color(0.8, 0.78, 0.72))
	var old: StandardMaterial3D = view.material(Color(0.6, 0.58, 0.52))
	var thread: StandardMaterial3D = view.material(Color(0.88, 0.88, 0.85, 0.45), 0.85, MaterialLibrary.ALPHA | MaterialLibrary.CULL_OFF)
	var top: float = 3.2
	match variant:
		"ground":
			for item: Array in [[Vector3(-0.2, 0.0, -0.1), 0.3, silk], [Vector3(0.25, 0.0, 0.15), -0.6, old], [Vector3(-0.05, 0.0, 0.32), 1.3, old]]:
				var at: Vector3 = item[0]
				var wrap: Material = item[2]
				var body: Node3D = bundle(view, at + Vector3(0, 0.14, 0), 0.14, 0.6, wrap)
				body.rotation = Vector3(PI / 2, TypedRead.num_of(item[1]), 0)
			view.box(Vector3(-0.05, 0.12, 0.32), Vector3(0.12, 0.05, 0.2), view.material(Color(0.25, 0.2, 0.16)))
			for angle: float in [0.2, 1.4, 2.6]:
				var strand: MeshInstance3D = view.box(Vector3(0, 0.02, 0), Vector3(1.0, 0.01, 0.02), thread)
				strand.rotation.y = angle
		"eggs":
			var sheet: MeshInstance3D = view.box(Vector3(0, 0.45, -0.2), Vector3(0.9, 0.9, 0.01), thread)
			sheet.rotation.y = 0.2
			var sacs: Array[Vector4] = [Vector4(0, 0.2, 0, 0.2), Vector4(0.25, 0.16, 0.08, 0.16), Vector4(-0.22, 0.15, 0.1, 0.15),
				Vector4(0.1, 0.46, -0.08, 0.17), Vector4(-0.12, 0.42, -0.1, 0.14), Vector4(0.05, 0.12, 0.28, 0.12)]
			for sac: Vector4 in sacs:
				var egg: MeshInstance3D = view.sphere(Vector3(sac.x, sac.y, sac.z), sac.w, silk if int(sac.y * 100) % 2 == 0 else old)
				egg.scale = Vector3(1.0, 0.85, 1.0)
			bundle(view, Vector3(0.2, 1.9, 0.1), 0.16, 0.36, silk)
			rod(view, Vector3(0.2, 2.08, 0.1), Vector3(0.2, top, 0.1), 0.006, thread)
		_:
			for item: Array in [[Vector3(-0.3, 1.95, -0.2), 1.2, silk], [Vector3(0.3, 2.35, 0.0), 1.0, old], [Vector3(0.0, 2.05, 0.32), 1.3, silk]]:
				var at: Vector3 = item[0]
				var length: float = item[1]
				var wrap: Material = item[2]
				var body: Node3D = bundle(view, at, 0.26, length, wrap)
				body.rotation.z = 0.08 * signf(at.x)
				rod(view, at + Vector3(0, length / 2, 0), Vector3(at.x * 0.4, top, at.z * 0.4), 0.006, thread)
	if variant != "ground":
		# The tangle the threads hang from.
		for angle: float in [0.0, 1.1, 2.2]:
			var strand: MeshInstance3D = view.box(Vector3(0, top, 0), Vector3(0.9, 0.01, 0.02), thread)
			strand.rotation.y = angle

## The cocoons' stand-in while spiders are drawn as ladybirds (SpiderComfort, FEAT.10): those hanging are strands of ivy
## from the same height; those on the floor (`ground`, `eggs`) a low patch of pale mist.
static func build_cocoon_comfort(view: RoomObjectView, variant: String) -> void:
	if variant in ["ground", "eggs"]:
		var mist: StandardMaterial3D = view.material(SpiderComfort.MIST_COLOUR, 1.0, MaterialLibrary.ALPHA | MaterialLibrary.CULL_OFF)
		for puff: Vector4 in [Vector4(-0.2, 0.1, -0.1, 0.42), Vector4(0.25, 0.08, 0.15, 0.36), Vector4(0.0, 0.12, 0.3, 0.3)]:
			var cloud: MeshInstance3D = view.sphere(Vector3(puff.x, puff.y, puff.z), puff.w, mist)
			cloud.scale = Vector3(1.0, 0.35, 1.0)
		return
	var leaf: StandardMaterial3D = view.material(SpiderComfort.VINE_COLOUR)
	var top: float = 3.2
	for item: Array in [[Vector3(-0.3, 0.0, -0.2), 1.6], [Vector3(0.3, 0.0, 0.0), 1.1], [Vector3(0.0, 0.0, 0.32), 1.4], [Vector3(0.15, 0.0, -0.3), 0.9]]:
		var at: Vector3 = item[0]
		var length: float = item[1]
		view.cylinder(Vector3(at.x, top - length / 2, at.z), 0.02, length, leaf)
		view.sphere(Vector3(at.x, top - length, at.z), 0.07, leaf)

## One silk-wrapped bundle standing along Y at `at`: a stretched sphere with two wraps of thread round it.
static func bundle(view: RoomObjectView, at: Vector3, radius: float, length: float, surface: Material) -> Node3D:
	var body: MeshInstance3D = view.sphere(Vector3.ZERO, radius, surface)
	body.scale = Vector3(1.0, length / (radius * 2.0), 1.0)
	var holder := Node3D.new()
	holder.position = at
	view.remove_child(body)
	holder.add_child(body)
	for y: float in [-0.2, 0.15]:
		var wrap: MeshInstance3D = view.cylinder(Vector3(0, y * length, 0), radius * 0.92, 0.02, surface)
		view.remove_child(wrap)
		holder.add_child(wrap)
	view.add_child(holder)
	return holder

## A drawbridge (TODO 3.10), lowered: the wooden bridge's plank deck, walked on at the floor's level as any deck, left
## as it is, and dressed on it and beside it -- four iron straps along the planks, just proud of them, and a hinge beam at the gate end,
## flush with the deck; a timber kerb along either edge instead of a rail, open where `openings` say; at the gate end (the deck's east or north
## end, its local +X) a stone pier either side of the deck, outside it, with a pulley on top; and a chain from each
## pulley down to a ring on the deck's edge near its far end. `rotten` (the Decaying Drawbridge) has lost one chain:
## a length dangles from its pulley and a stub lies by its ring. Nothing stands over the walk but the chains along
## its edges, and nothing across the ways in at either end.
static func build_drawbridge(view: RoomObjectView, variant: String) -> void:
	view.set_meta(ObjectBridges.WIDTH_META, ObjectBridges.DECK_WIDTH)
	ObjectBridges.build_plank_deck(view, ObjectBridges.DECK_LENGTH, ObjectBridges.DECK_WIDTH, LandCodecs.DECK_THICKNESS)
	var strap: StandardMaterial3D = view.material(Color(0.17, 0.18, 0.19), 0.85, 0, 0.6)
	var half: float = ObjectBridges.DECK_WIDTH / 2
	var gate: float = ObjectBridges.DECK_LENGTH / 2
	# The straps at the same shares of the deck's width at any width (4.2 and 1.4 off the middle of the 12 it was).
	for share: float in [-0.35, -0.12, 0.12, 0.35]:
		view.box(Vector3(0, ObjectBridges.UNDER_WALK / 2, share * ObjectBridges.DECK_WIDTH), Vector3(ObjectBridges.DECK_LENGTH - 0.2, ObjectBridges.UNDER_WALK, 0.14), strap)
	var hinge: MeshInstance3D = view.cylinder(Vector3(gate - 0.25, -0.08, 0), 0.12, ObjectBridges.DECK_WIDTH, strap)
	hinge.rotation.x = PI / 2
	var kerb: StandardMaterial3D = view.material(Color(0.3, 0.22, 0.14))
	for side: float in [-1.0, 1.0]:
		for run: Vector2 in ObjectBridges.rail_runs(view, side * (half - 0.15)):
			view.box(Vector3((run.x + run.y) / 2, 0.1, side * (half - 0.15)), Vector3(run.y - run.x, 0.2, 0.3), kerb)
		var pier_z: float = side * (half + 0.5)
		view.box(Vector3(gate - 0.5, 2.2, pier_z), Vector3(0.9, 4.4, 0.9), view.stone)
		var pulley: MeshInstance3D = view.cylinder(Vector3(gate - 1.0, 4.1, pier_z), 0.22, 0.12, strap)
		pulley.rotation.x = PI / 2
		var top := Vector3(gate - 1.0, 4.1, side * (half - 0.05))
		var ring := Vector3(-gate + 1.5, 0.25, side * (half - 0.15))
		view.box(ring - Vector3(0, 0.12, 0), Vector3(0.3, 0.1, 0.3), strap)
		if variant == "rotten" and side > 0.0:
			chain(view, top, top + Vector3(-0.2, -2.2, 0), strap)
			chain(view, ring, ring + Vector3(1.2, -0.2, 0.0), strap)
		else:
			chain(view, top, ring, strap)

## A chain from `a` to `b`: a thin iron rod with a link every 0.45 along it, alternately turned.
static func chain(view: RoomObjectView, a: Vector3, b: Vector3, surface: Material) -> void:
	rod(view, a, b, 0.025, surface)
	var length: float = a.distance_to(b)
	var along: Vector3 = (b - a).normalized()
	var links: int = int(length / 0.45)
	for i: int in range(links):
		var link: MeshInstance3D = view.box(a.lerp(b, (i + 0.5) / links), Vector3(0.05, 0.16, 0.1), surface)
		link.basis = Basis(Quaternion(Vector3.UP, along)) * Basis(Vector3.UP, PI / 2 * (i % 2))

## A big bird's nest on the ground or a ledge (TODO Y.13, the readings' `nest`): a ring of grey-brown sticks round a
## dark hollow of twigs and down, a few sticks poking out across it. No eggs, no bird: the bird is the crowd's.
static func build_nest(view: RoomObjectView) -> void:
	var sticks: StandardMaterial3D = view.material(Color(0.36, 0.3, 0.22))
	var dry: StandardMaterial3D = view.material(Color(0.45, 0.39, 0.29))
	var ring: MeshInstance3D = view.mesh(view.shapes.torus(0.24, 0.5), Vector3(0, 0.1, 0), sticks)
	ring.scale = Vector3(1.0, 1.6, 0.9)
	view.cylinder(Vector3(0, 0.05, 0), 0.32, 0.06, view.material(Color(0.24, 0.2, 0.15)))
	for i: int in range(9):
		var angle: float = i * 0.7
		var reach: float = 0.36 + (i % 3) * 0.06
		var a := Vector3(cos(angle) * reach, 0.06 + (i % 2) * 0.1, sin(angle) * reach * 0.9)
		var b := Vector3(cos(angle + 1.9) * reach, 0.12 + ((i + 1) % 2) * 0.08, sin(angle + 1.9) * reach * 0.9)
		rod(view, a * 1.25, b * 1.25, 0.018, dry if i % 2 == 0 else sticks)

## Still water lying in a hollow of the floor (TODO Y.13, the readings' `pool` and `pond`): three overlapping flat discs
## so its shore wanders, a darker ring of wet ground round it and a few stones at its edge. `frozen` is grey ice,
## `murky` the brown-green of stagnant water. Flat colour, not the water shader: a pool this size has no current.
static func build_pool(view: RoomObjectView, variant: String) -> void:
	var water: Color = Color(0.2, 0.28, 0.3)
	if variant == "frozen":
		water = Color(0.62, 0.67, 0.68)
	elif variant == "murky":
		water = Color(0.22, 0.24, 0.17)
	var surface: StandardMaterial3D = view.material(water, 0.12 if variant != "frozen" else 0.5)
	var wet: StandardMaterial3D = view.material(Color(0.2, 0.18, 0.14))
	var lobes: Array[Vector4] = [Vector4(0, 0, 0, 1.0), Vector4(0.55, 0, 0.3, 0.7), Vector4(-0.45, 0, -0.35, 0.75)]
	for lobe: Vector4 in lobes:
		var shore: MeshInstance3D = view.cylinder(Vector3(lobe.x, 0.012, lobe.z), lobe.w + 0.14, 0.02, wet)
		shore.scale = Vector3(1.0, 1.0, 0.8)
		# the water's top the clearance (ObjectBridges.WALK_CLEAR, FloorClear's) over the shore's (0.022), never in its plane (FIX.571)
		var face: MeshInstance3D = view.cylinder(Vector3(lobe.x, 0.03, lobe.z), lobe.w, 0.03, surface)
		face.scale = Vector3(1.0, 1.0, 0.8)
	for i: int in range(6):
		var angle: float = i * 1.13 + 0.4
		var stone_view: MeshInstance3D = view.sphere(Vector3(cos(angle) * 1.12, 0.04, sin(angle) * 0.9), 0.09 + (i % 3) * 0.03, view.stone)
		stone_view.scale = Vector3(1.2, 0.55, 1.0)

## Roots breaking the ground (TODO Y.13, the readings' `roots`): thick dark arcs humped out of the earth and running
## back into it, and one gnarled end sticking up.
static func build_roots(view: RoomObjectView) -> void:
	var bark: StandardMaterial3D = view.material(Color(0.3, 0.24, 0.17))
	var arcs: Array[Vector4] = [Vector4(0, 0, 0, 0.55), Vector4(0.45, 0.2, 1.1, 0.42), Vector4(-0.4, -0.3, -0.6, 0.48),
		Vector4(0.2, -0.5, 2.3, 0.35)]
	for arc: Vector4 in arcs:
		var holder := Node3D.new()
		holder.position = Vector3(arc.x, -arc.w * 0.55, arc.y)
		holder.rotation = Vector3(PI / 2, arc.z, 0.0)
		view.add_child(holder)
		var ring := MeshInstance3D.new()
		ring.mesh = view.shapes.torus(arc.w - 0.09, arc.w)
		ring.material_override = bark
		holder.add_child(ring)
	rod(view, Vector3(-0.15, 0.0, 0.35), Vector3(-0.3, 0.32, 0.5), 0.05, bark)

## Rope (TODO Y.13, the readings' `rope`): a coil of hemp on the floor by the wall behind it; `hanging`, a length hung
## from an iron peg in that wall down to a few turns lying at its foot (ropes dangling from a beam, a noose, a rope
## tied off at a drop).
static func build_rope(view: RoomObjectView, variant: String) -> void:
	var hemp: StandardMaterial3D = view.material(Color(0.5, 0.44, 0.32))
	var coil_at := Vector3(0.0, 0.0, 0.1)
	if variant == "hanging":
		view.box(Vector3(0, 2.2, -0.05), Vector3(0.06, 0.06, 0.16), view.iron)
		rod(view, Vector3(0, 2.22, 0.02), Vector3(0.02, 0.2, 0.06), 0.022, hemp)
		coil_at = Vector3(0.12, 0.0, 0.2)
	for i: int in range(3):
		var turn: MeshInstance3D = view.mesh(view.shapes.torus(0.13 - i * 0.015, 0.18 - i * 0.015), coil_at + Vector3(0, 0.025 + i * 0.045, 0), hemp)
		turn.scale = Vector3(1.0, 0.8, 1.0)

## An iron stove against the wall behind it (TODO Y.13, the readings' `stove`): a black box on four stub legs, its
## door and a plate on top, a flue pipe up the wall.
static func build_stove(view: RoomObjectView) -> void:
	var black: StandardMaterial3D = view.material(Color(0.16, 0.16, 0.16), 0.7, 0, 0.3)
	view.box(Vector3(0, 0.5, 0), Vector3(0.8, 0.6, 0.6), black)
	view.box(Vector3(0, 0.82, 0), Vector3(0.86, 0.04, 0.66), black)
	for x: float in [-0.34, 0.34]:
		for z: float in [-0.24, 0.24]:
			view.box(Vector3(x, 0.1, z), Vector3(0.07, 0.2, 0.07), black)
	view.box(Vector3(-0.1, 0.48, 0.305), Vector3(0.36, 0.3, 0.02), view.iron)
	view.box(Vector3(0.12, 0.48, 0.32), Vector3(0.04, 0.04, 0.03), view.material(Color(0.35, 0.33, 0.3)))
	view.cylinder(Vector3(0.22, 1.5, -0.18), 0.07, 1.36, black)

## A lever set in the wall behind it (TODO Y.13, the readings' `lever`): an iron plate at waist height with a slot, a
## wooden handle standing up out of it and an iron knob on its end.
static func build_wall_lever(view: RoomObjectView) -> void:
	view.box(Vector3(0, 1.0, -0.03), Vector3(0.3, 0.46, 0.06), view.iron)
	view.box(Vector3(0, 1.0, 0.0), Vector3(0.05, 0.3, 0.02), view.material(Color(0.08, 0.08, 0.08)))
	var handle: MeshInstance3D = view.cylinder(Vector3(0, 1.17, 0.12), 0.03, 0.42, view.wood)
	handle.rotation.x = 0.55
	view.sphere(Vector3(0, 1.35, 0.23), 0.06, view.iron)
