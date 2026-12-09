class_name ObjectDwellings
extends RefCounted
## The dwellings RoomObjectView builds beside a room: a hut in its people's kind and a frontage (a barn, a stable, a
## house). Moved out of RoomObjectView (R5 of docs/tasks/optimize/PLAN.md); each builder takes the view it builds in as
## `view`.

## A hut seen beside a room (TODO Y.13, the readings' huts, data/props/rules.json `hut`): a small one-room dwelling
## standing with its back to the side and its door to the room, HUT_WIDTH across and HUT_DEPTH deep around its middle,
## in its people's kind (tools/props_bake.py hut_look()): `timber`, Men's wattle-and-daub hut under a steep thatch
## with a stone chimney; `round`, the Dunlendings' squat windowless round hut under a cone of hides; `stone`, a squat
## hut of fitted stone under a low slab roof; `lean_to`, a shelter of poles and hides against a back of stakes;
## `shire`, a timber shed under thatch with a round green door. `_ruined`: the roof fallen in and the walls broken.
## Muted earth, straw and grey wood (docs/current/assets-and-models.md, "The things database"), the stand-in until a generated model lands.
const HUT_WIDTH: float = 3.0
const HUT_DEPTH: float = 2.4

static func build_hut(view: RoomObjectView, variant: String) -> void:
	var ruined: bool = variant.ends_with("_ruined")
	var look: String = variant.trim_suffix("_ruined")
	var mud: StandardMaterial3D = view.material(Color("6e5a40"))
	var straw: StandardMaterial3D = view.material(Color("8f8160"), 0.95)
	var grey_wood: StandardMaterial3D = view.material(Color("6b655c"))
	var dark: StandardMaterial3D = view.material(Color("1e1a16"), 1.0)
	var rock: StandardMaterial3D = view.material(Color("6d6b64"), 0.95)
	match look:
		"round":
			var hide: StandardMaterial3D = view.material(Color("5a4b3c"), 0.95)
			view.cylinder(Vector3(0, 0.7, 0), 1.15, 1.4, mud)
			view.box(Vector3(0, 0.55, 1.13), Vector3(0.7, 1.1, 0.08), dark)
			if ruined:
				var slumped: MeshInstance3D = view.mesh(view.shapes.cylinder(1.15, 0.3, 0.7, 16), Vector3(0.05, 1.5, 0.0), hide)
				slumped.rotation = Vector3(0.12, 0.0, 0.15)
			else:
				view.mesh(view.shapes.cylinder(1.35, 0.08, 1.3, 16), Vector3(0, 2.05, 0), hide)
				view.cylinder(Vector3(0, 2.72, 0), 0.1, 0.06, dark)
		"stone":
			var slate: StandardMaterial3D = view.material(Color("4d4c48"), 0.95)
			if ruined:
				view.box(Vector3(0, 0.55, -0.95), Vector3(2.8, 1.1, 0.3), rock)
				view.box(Vector3(-1.25, 0.75, 0), Vector3(0.3, 1.5, 2.2), rock)
				view.box(Vector3(1.25, 0.35, 0.2), Vector3(0.3, 0.7, 1.8), rock)
				view.box(Vector3(-0.85, 0.45, 0.95), Vector3(1.1, 0.9, 0.3), rock)
				for i: int in range(5):
					var block: MeshInstance3D = view.sphere(Vector3(0.4 + (i % 3) * 0.3, 0.12, 0.3 - i * 0.25), 0.18, rock)
					block.scale = Vector3(1.3, 0.7, 1.0)
			else:
				view.box(Vector3(0, 0.8, 0), Vector3(2.8, 1.6, 2.2), rock)
				view.add_child(prism(1.5, 1.25, 1.6, 2.15, slate))
				view.box(Vector3(0, 0.65, 1.11), Vector3(0.75, 1.3, 0.04), dark)
				view.box(Vector3(0, 1.38, 1.13), Vector3(1.05, 0.16, 0.1), slate)
		"lean_to":
			var hide: StandardMaterial3D = view.material(Color("54483b"), 0.95)
			for i: int in range(9):
				var x: float = -1.3 + i * 0.325
				ObjectVariety.rod(view, Vector3(x, 0.0, -1.0), Vector3(x + 0.04, 1.9 + (i % 3) * 0.12, -1.02), 0.06, grey_wood)
			for x: float in [-1.3, 1.3]:
				ObjectVariety.rod(view, Vector3(x, 0.0, 1.0), Vector3(x, 1.0, 1.0), 0.06, grey_wood)
			var roof: MeshInstance3D = view.box(Vector3(0, 1.45 if not ruined else 1.2, 0.0), Vector3(2.9, 0.06, 2.25), hide)
			roof.rotation.x = 0.4 if not ruined else 0.62
			var flap: MeshInstance3D = view.box(Vector3(-1.4, 0.9, 0.0), Vector3(0.05, 1.2, 1.6), hide)
			flap.rotation.x = 0.35
		"shire":
			var timber: StandardMaterial3D = view.material(Color("7a5f40"))
			var green: StandardMaterial3D = view.material(Color("3f5a3a"))
			view.box(Vector3(0, 0.8, 0), Vector3(2.6, 1.6, 2.0), timber)
			if ruined:
				var fallen: MeshInstance3D = view.box(Vector3(0.2, 1.7, 0.1), Vector3(2.8, 0.12, 1.4), straw)
				fallen.rotation = Vector3(0.5, 0.0, 0.15)
			else:
				view.add_child(prism(1.45, 1.2, 1.55, 2.55, straw))
			var door: MeshInstance3D = view.mesh(view.shapes.cylinder(0.42, 0.42, 0.05, 16), Vector3(-0.4, 0.62, 1.02), green)
			door.rotation.x = PI / 2
			view.box(Vector3(-0.4, 0.31, 1.02), Vector3(0.84, 0.62, 0.05), green)
			view.sphere(Vector3(-0.4, 0.55, 1.06), 0.04, view.material(Color("8a7440"), 0.5, 0, 0.6))
			var window: MeshInstance3D = view.mesh(view.shapes.cylinder(0.22, 0.22, 0.04, 16), Vector3(0.65, 1.0, 1.01), dark)
			window.rotation.x = PI / 2
		_:
			# timber: wattle and daub between grey corner posts, a steep thatch, a stone chimney at one end.
			if ruined:
				view.box(Vector3(0, 0.75, -0.95), Vector3(2.7, 1.5, 0.2), mud)
				view.box(Vector3(-1.25, 0.6, 0), Vector3(0.2, 1.2, 2.1), mud)
				view.box(Vector3(1.25, 0.3, 0.1), Vector3(0.2, 0.6, 1.9), mud)
				var sagging: MeshInstance3D = view.box(Vector3(-0.3, 1.25, -0.35), Vector3(2.2, 0.1, 1.5), straw)
				sagging.rotation = Vector3(-0.55, 0.0, -0.2)
				ObjectVariety.rod(view, Vector3(-1.3, 1.5, -0.95), Vector3(0.9, 0.3, 0.9), 0.06, grey_wood)
				ObjectVariety.rod(view, Vector3(-1.3, 1.6, 0.0), Vector3(1.3, 0.55, 0.2), 0.05, grey_wood)
			else:
				view.box(Vector3(0, 0.85, 0), Vector3(2.7, 1.7, 2.1), mud)
				view.add_child(prism(1.55, 1.2, 1.65, 2.75, straw))
				view.box(Vector3(1.0, 1.55, -0.55), Vector3(0.45, 3.0, 0.45), rock)
			for corner: Vector2 in [Vector2(-1.35, -1.05), Vector2(1.35, -1.05), Vector2(-1.35, 1.05), Vector2(1.35, 1.05)]:
				var tall: float = 1.75 if not ruined or corner.y < 0.0 else 0.7
				view.box(Vector3(corner.x, tall / 2.0, corner.y), Vector3(0.16, tall, 0.16), grey_wood)
			view.box(Vector3(-0.3, 0.75, 1.06), Vector3(0.8, 1.5, 0.04), dark)

## A barn, a stable or a house seen beside a room (TODO Y.13, wire what's read package 5; data/props/rules.json `barn`,
## `stable`, `house`): the hut's frontage at a farm's size, its back to the side and its front (+Z) to the room, the
## stand-in where the town pack is not installed or the look has no pack piece. FRONTAGE_SIZE holds each one's width
## and depth around its middle. `timber`: plank or wattle walls between grey posts under thatch; `stone`: fieldstone
## under slate; `shire` (a house in the Shire only): whitewash and timber under thatch, a round green door and window;
## `_ruined`: the roof fallen in and the walls broken. Muted wood, straw, stone and earth.
const FRONTAGE_SIZE: Dictionary = {"barn": Vector2(5.0, 3.8), "stable": Vector2(4.4, 2.6), "house": Vector2(4.4, 3.4)}

static func build_frontage(view: RoomObjectView, what: String, variant: String) -> void:
	var ruined: bool = variant.ends_with("_ruined")
	# The Shire's hobbit-hole looks of a house stand as the Shire's built house (or its stone one) where their model is not installed.
	var look: String = {"shire_hole": "shire", "shire_stone": "stone"}.get(variant.trim_suffix("_ruined"), variant.trim_suffix("_ruined"))
	var size: Vector2 = FRONTAGE_SIZE.get(what, Vector2(4.4, 3.4))
	var w: float = size.x / 2.0
	var d: float = size.y / 2.0
	var planks: StandardMaterial3D = view.material(Color("6a5640"))
	var grey_wood: StandardMaterial3D = view.material(Color("5f5a52"))
	var straw: StandardMaterial3D = view.material(Color("8a7c5c"), 0.95)
	var rock: StandardMaterial3D = view.material(Color("6f6d66"), 0.95)
	var slate: StandardMaterial3D = view.material(Color("4b4a46"), 0.95)
	var dark: StandardMaterial3D = view.material(Color("1e1a16"), 1.0)
	var lime: StandardMaterial3D = view.material(Color("b9b29f"), 0.95)
	var stone_built: bool = look == "stone"
	var walls: StandardMaterial3D = rock if stone_built else (lime if look == "shire" else planks)
	var roof: StandardMaterial3D = slate if stone_built else straw
	var eaves: float = {"barn": 2.6, "stable": 2.1, "house": 2.2}.get(what, 2.2)
	var ridge: float = {"barn": 4.6, "stable": 2.9, "house": 3.8}.get(what, 3.8)
	if what == "stable":
		# Open to the room: a back wall and two ends, a lean roof from the back down to posts at the front, plank
		# stalls between.
		var back_h: float = eaves + 0.6 if not ruined else 1.1
		view.box(Vector3(0, back_h / 2.0, -d + 0.1), Vector3(size.x, back_h, 0.2), walls)
		for x: float in [-w + 0.1, w - 0.1]:
			view.box(Vector3(x, (eaves if not ruined else 0.9) / 2.0, 0), Vector3(0.2, eaves if not ruined else 0.9, size.y), walls)
		for i: int in range(4):
			var x: float = -w + 0.15 + i * (size.x - 0.3) / 3.0
			var tall: float = eaves if not ruined or i % 2 == 0 else 1.0
			view.box(Vector3(x, tall / 2.0, d - 0.1), Vector3(0.16, tall, 0.16), grey_wood)
		for i: int in range(1, 3):
			var x: float = -w + i * size.x / 3.0
			view.box(Vector3(x, 0.6, -0.2), Vector3(0.08, 1.2, size.y - 0.8), planks)
		if not ruined:
			var lean: MeshInstance3D = view.box(Vector3(0, (back_h + eaves) / 2.0, 0), Vector3(size.x + 0.3, 0.1, size.y + 0.4), roof)
			lean.rotation.x = atan2(back_h - eaves, size.y)
		else:
			var fallen: MeshInstance3D = view.box(Vector3(0.3, 0.7, 0.2), Vector3(size.x * 0.6, 0.1, size.y * 0.7), roof)
			fallen.rotation = Vector3(0.4, 0.0, 0.25)
		return
	if ruined:
		# The back and one end stand to half height, the other end low, the roof slumped inside.
		view.box(Vector3(0, eaves * 0.35, -d + 0.12), Vector3(size.x, eaves * 0.7, 0.24), walls)
		view.box(Vector3(-w + 0.12, eaves * 0.4, 0), Vector3(0.24, eaves * 0.8, size.y), walls)
		view.box(Vector3(w - 0.12, eaves * 0.15, 0.2), Vector3(0.24, eaves * 0.3, size.y - 0.4), walls)
		view.box(Vector3(-w * 0.5, eaves * 0.2, d - 0.12), Vector3(w * 0.9, eaves * 0.4, 0.24), walls)
		var slumped: MeshInstance3D = view.box(Vector3(-0.2, eaves * 0.55, -0.3), Vector3(size.x * 0.8, 0.1, size.y * 0.6), roof)
		slumped.rotation = Vector3(-0.5, 0.0, -0.18)
		ObjectVariety.rod(view, Vector3(-w, eaves * 0.8, -d + 0.2), Vector3(w * 0.6, 0.2, d * 0.6), 0.07, grey_wood)
		return
	view.box(Vector3(0, eaves / 2.0, 0), Vector3(size.x, eaves, size.y), walls)
	view.add_child(prism(w + 0.25, d + 0.3, eaves, ridge, roof))
	if not stone_built:
		for corner: Vector2 in [Vector2(-w, -d), Vector2(w, -d), Vector2(-w, d), Vector2(w, d)]:
			view.box(Vector3(corner.x, eaves / 2.0, corner.y), Vector3(0.18, eaves, 0.18), grey_wood)
	match what:
		"barn":
			# Great double doors in the middle of the front, a hay door above them.
			view.box(Vector3(0, 1.1, d + 0.03), Vector3(2.0, 2.2, 0.06), dark)
			view.box(Vector3(0, 1.1, d + 0.07), Vector3(0.08, 2.2, 0.04), grey_wood)
			ObjectVariety.rod(view, Vector3(-1.0, 0.1, d + 0.07), Vector3(0.0, 2.1, d + 0.07), 0.04, grey_wood)
			ObjectVariety.rod(view, Vector3(1.0, 0.1, d + 0.07), Vector3(0.0, 2.1, d + 0.07), 0.04, grey_wood)
			view.box(Vector3(0, eaves + 0.5, d * 0.5 + 0.03), Vector3(0.7, 0.6, 0.06), dark)
		"house":
			if look == "shire":
				# A round green door and a round window: the Shire's alone (data/props/rules.json `house`).
				var green: StandardMaterial3D = view.material(Color("3f5a3a"))
				var door: MeshInstance3D = view.mesh(view.shapes.cylinder(0.48, 0.48, 0.05, 16), Vector3(-0.6, 0.7, d + 0.03), green)
				door.rotation.x = PI / 2
				view.box(Vector3(-0.6, 0.35, d + 0.03), Vector3(0.96, 0.7, 0.05), green)
				var window: MeshInstance3D = view.mesh(view.shapes.cylinder(0.26, 0.26, 0.04, 16), Vector3(0.9, 1.2, d + 0.02), dark)
				window.rotation.x = PI / 2
			else:
				view.box(Vector3(-0.6, 0.85, d + 0.03), Vector3(0.85, 1.7, 0.05), dark)
				view.box(Vector3(0.95, 1.25, d + 0.02), Vector3(0.6, 0.5, 0.04), dark)
			# A chimney at one end, stone whatever the walls.
			view.box(Vector3(w - 0.5, (ridge + 0.4) / 2.0, -d * 0.4), Vector3(0.5, ridge + 0.4, 0.5), rock)

## A roof as a solid ridge along X: `half_x` either side, `half_z` either side of the ridge at its eaves (at `base`),
## the ridge at `top`. Its ends are the gables, closed. Flat-shaded triangles, built here (no primitive is a prism).
static func prism(half_x: float, half_z: float, base: float, top: float, surface: Material) -> MeshInstance3D:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var corners: Array[Vector3] = [Vector3(-half_x, base, half_z), Vector3(half_x, base, half_z), Vector3(half_x, top, 0.0),
		Vector3(-half_x, top, 0.0), Vector3(-half_x, base, -half_z), Vector3(half_x, base, -half_z)]
	# The front slope, the back slope, the two gables and the underside, each listed counter-clockwise seen from
	# outside and so added the other way round: Godot's front faces wind clockwise.
	for face: Array in [[0, 1, 2, 0, 2, 3], [5, 4, 3, 5, 3, 2], [4, 0, 3], [1, 5, 2], [0, 4, 5, 0, 5, 1]]:
		for index: int in range(face.size() - 1, -1, -1):
			tool.add_vertex(corners[face[index]])
	tool.generate_normals()
	var view := MeshInstance3D.new()
	view.mesh = GpuReadback.made(tool)
	view.material_override = surface
	return view
