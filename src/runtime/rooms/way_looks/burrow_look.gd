class_name WayBurrowLook
extends RefCounted
## WayObject's look of a leaf "burrow" (a burrow, a den, a dirtclump): the old BurrowDoor, brought back inside the one drawer
## (FIX.794 slice 2d). Only WayObject's looks (WayLooks) call it.

## The colour of the earth a burrow is dug in (build()), authored in sRGB.
const BURROW_EARTH := Color(0.22, 0.2, 0.14)
## The dark of a burrow's mouth: unlit, so that it stays a hole at noon.
## The colour of the roots over a burrow's mouth.
const BURROW_ROOT := Color(0.2, 0.15, 0.1)

## A door that is the mouth of a hole in the ground (the record's leaf "burrow": a burrow, a den, a dirtclump): a low mound
## of earth across the gap, lumpy and no two alike, with a dark half-ellipse mouth on each face set back under a few
## roots, and its brush over it, the two halves of a door of growth kept low (WayGrowthLook.hang_growth_leaves()). Opened, the brush
## turns aside and the mouth shows. The mound and the mouths stand, only the brush is a leaf. Seeded by the edge, so
## both rooms building the side build the same.
static func build(view: MapRoomView, holder: Node3D, turn: Transform3D, side: int, _leaf: Vector2) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = (view.edge_key(side) + ":burrow").hash()
	var ground: float = RoomDoors.ground_at(view, holder, turn, Vector3.ZERO)
	var size := Vector3(rng.randf_range(1.6, 1.9), rng.randf_range(0.75, 0.9), rng.randf_range(0.75, 0.85))
	var mound := MeshInstance3D.new()
	mound.name = "BurrowMound"
	mound.mesh = WayBurrowLook.lumpy_dome(rng.randi())
	var earth: ShaderMaterial = Palette.shade(null, BURROW_EARTH, 1.0, 0.0, Palette.DETAIL_ROCK)
	mound.material_override = earth
	mound.set_meta("opaque_material", earth)
	mound.transform = turn * Transform3D(Basis.from_scale(size), Vector3(0.0, ground - 0.08, 0.0))
	holder.add_child(mound)
	var root_wood: ShaderMaterial = Palette.shade(null, BURROW_ROOT, 1.0, 0.0, Palette.DETAIL_NONE)
	var hole_mesh := SphereMesh.new()
	hole_mesh.radial_segments = 14
	hole_mesh.rings = 7
	# The mouth's dark, its rim tinted by the earth round it (OpeningDark), fitting the ellipsoid the face leaves showing.
	var dark: ShaderMaterial = OpeningDark.volume(hole_mesh, Vector3.BACK, BURROW_EARTH)
	var root_mesh := ShapeLibrary.make_cylinder(0.07, 0.045, 1.0, 5, 1)
	for face: float in [-1.0, 1.0]:
		# The mouth: a dark ellipsoid set into the mound's face at its foot, a little off the middle, of which the
		# ground and the earth leave a half-ellipse showing.
		var across: float = rng.randf_range(-0.12, 0.12)
		var hole := MeshInstance3D.new()
		hole.name = "BurrowMouth"
		hole.mesh = hole_mesh
		hole.material_override = dark
		hole.set_meta("opaque_material", dark)
		var mouth := Vector3(rng.randf_range(0.45, 0.55), rng.randf_range(0.4, 0.48), 0.3)
		var at := Vector3(across, ground, face * (size.z - 0.25))
		hole.transform = turn * Transform3D(Basis.from_scale(mouth * 2.0), at)
		holder.add_child(hole, true)
		# Roots over it, from the earth above the mouth down past its sides, bent at random.
		for i: int in range(3):
			var root := MeshInstance3D.new()
			root.name = "BurrowRoot"
			root.mesh = root_mesh
			root.material_override = root_wood
			root.set_meta("opaque_material", root_wood)
			# Lying near flat across the top of the mouth, as roots hang over a hole dug under them.
			var lean := Basis(Vector3.BACK, rng.randf_range(1.2, 1.45) * (1.0 if i % 2 == 0 else -1.0)) \
				* Basis(Vector3.RIGHT, face * rng.randf_range(0.1, 0.35))
			var length: float = rng.randf_range(0.7, 1.1)
			var spot := Vector3(across + rng.randf_range(-0.3, 0.3), ground + mouth.y * rng.randf_range(0.85, 1.1),
				face * (size.z - 0.2 - rng.randf_range(0.0, 0.08)))
			root.transform = turn * Transform3D(lean * Basis.from_scale(Vector3(1.0, length, 1.0)), spot)
			holder.add_child(root, true)
	# The brush over it: low, taller than the mound and as deep, so that shut the mouths are behind it and the mound
	# shows either side; opened it parts and leaves the middle clear, as a door of growth does.
	# A hedgerow's body, not its scrub: the scrub's low band hid inside the mound.
	WayGrowthLook.hang_growth_leaves(view, holder, turn, 2.6, 1.4, 0.75, 1.5, side, 1.4, NatureKit.HEDGE_BODY)

## A dome of radius one standing on the origin, its surface pushed in and out a little at random (seeded by `seed`):
## a mound of earth, not a half ball. The same seed gives the same dome.
static func lumpy_dome(seed: int) -> Mesh:
	var dome := ShapeLibrary.make_sphere(1.0, 1.0, 14, 5, true)
	var arrays: Array = dome.get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var noise := FastNoiseLite.new()
	noise.seed = seed
	noise.frequency = 1.3
	for i: int in range(points.size()):
		var point: Vector3 = points[i]
		if point.y < 0.001:
			# The rim stays on the ground; only its outline wanders.
			var reach: float = 1.0 + 0.16 * noise.get_noise_2d(point.x * 2.0, point.z * 2.0)
			points[i] = Vector3(point.x * reach, 0.0, point.z * reach)
			continue
		points[i] = point * (1.0 + 0.25 * noise.get_noise_3dv(point * 2.0))
	arrays[Mesh.ARRAY_VERTEX] = points
	var tool := SurfaceTool.new()
	tool.create_from_arrays(arrays)
	tool.generate_normals()
	return GpuReadback.made(tool)
