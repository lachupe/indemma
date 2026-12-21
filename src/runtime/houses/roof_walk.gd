class_name RoofWalk
extends RefCounted

const PLANS := "res://data/house_kit/roof_walks.json"
const HALF := Grid.SIZE * 0.5
const RADIAL := 32
const CAP := 2.4
const PITCH := 1.65
const WOOD := Color("eee3cf")
const TILE := Color("e6e1d9")

static func profile(catalogue: MapCatalogue, id: String) -> String:
	if catalogue == null or catalogue.layout == null or not catalogue.rooms.has(id) or catalogue.layout.storey_of(id) < 1:
		return ""
	return TypedRead.text(TypedRead.dict_of(JsonFile.fixed(PLANS)), catalogue.stable_key(id))

static func on_beam(kind: String, local: Vector3) -> bool:
	return kind == "saddle" and local.x >= HALF and local.x <= HALF + Grid.SIZE and absf(local.z) <= 0.455

static func height(kind: String, local: Vector3) -> float:
	if kind == "planks" or kind == "air" or kind.is_empty():
		return 0.0
	if kind == "tower":
		var radius := Vector2(local.x, local.z).length()
		return PITCH * clampf((HALF - radius) / (HALF - CAP), 0.0, 1.0)
	var rise := 2.45 if kind == "high" else PITCH
	return rise * clampf(1.0 - maxf(absf(local.x), absf(local.z)) / HALF, 0.0, 1.0)

static func build(view: MapRoomView) -> void:
	var kind := view.roof_walk
	if kind == "air":
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if kind == "tower":
		tower(view, st)
	elif kind == "planks":
		for i: int in range(40):
			var centre := Vector3(0, -0.09, (i - 19.5) * 0.4)
			var shade := WOOD.lightened(float((i * 13) % 7) * 0.012)
			GroundWayBuilder.box(st, centre, Vector3.BACK, Vector3(Grid.SIZE, 0.18, 0.398), shade)
	else:
		var tiles := SurfaceTool.new()
		tiles.begin(Mesh.PRIMITIVE_TRIANGLES)
		hip(tiles, st, kind)
		skin(view, tiles, "Slates", "slate")
		if kind == "saddle":
			for side: float in [-1.0, 1.0]:
				GroundWayBuilder.box(st, Vector3(Grid.SIZE, -0.2, side * 0.23), Vector3.RIGHT,
						Vector3(0.45, 0.4, Grid.SIZE), WOOD)
	skin(view, st, "RoofWalk", "oak")

static func skin(view: MapRoomView, st: SurfaceTool, label: String, finish: String) -> void:
	st.generate_normals()
	var surface := MeshInstance3D.new()
	surface.name = label
	surface.mesh = GpuReadback.made(st)
	surface.material_override = HouseKitCrown.material_for(finish)
	view.add_child(surface)

static func tower(view: MapRoomView, st: SurfaceTool) -> void:
	for side: float in [-0.48, 0.48]:
		GroundWayBuilder.box(st, Vector3(side, -Grid.LEVEL_HEIGHT * 0.5, HALF + 0.12), Vector3.BACK,
				Vector3(0.12, Grid.LEVEL_HEIGHT + 0.4, 0.14), WOOD)
	for rung: int in range(14):
		var y := -Grid.LEVEL_HEIGHT + (rung + 1) * Grid.LEVEL_HEIGHT / 15.0
		GroundWayBuilder.box(st, Vector3(0, y, HALF + 0.12), Vector3.BACK, Vector3(1.0, 0.09, 0.13), WOOD)
	var drum := MeshInstance3D.new()
	drum.name = "BrickDrum"
	drum.mesh = ShapeLibrary.make_cylinder(HALF, HALF, Grid.LEVEL_HEIGHT, RADIAL, 1)
	drum.position.y = -Grid.LEVEL_HEIGHT * 0.5
	drum.material_override = HouseKitCrown.material_for("red_brick")
	view.add_child(drum)
	var slope := MeshInstance3D.new()
	slope.name = "BrickCap"
	slope.mesh = ShapeLibrary.make_cylinder(HALF, CAP, PITCH, RADIAL, 1)
	slope.position.y = PITCH * 0.5
	slope.material_override = HouseKitCrown.material_for("red_brick")
	view.add_child(slope)
	for i: int in range(16):
		var z := (i - 7.5) * CAP / 8.0
		var span := 2.0 * sqrt(CAP * CAP - z * z)
		GroundWayBuilder.box(st, Vector3(0, PITCH - 0.04, z), Vector3.BACK,
				Vector3(span, 0.1, CAP / 8.0 - 0.008), WOOD.darkened(float(i % 4) * 0.05))

static func hip(st: SurfaceTool, trim: SurfaceTool, kind: String) -> void:
	for outward: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		var across := outward.cross(Vector3.UP)
		for row: int in range(20):
			var r := HALF - 0.4 * row
			var a := (outward - across) * r
			var b := (outward + across) * r
			var c := (outward + across) * (r - 0.4)
			var d := (outward - across) * (r - 0.4)
			a.y = height(kind, a)
			b.y = a.y
			c.y = height(kind, c)
			d.y = c.y
			var tint := TILE.lightened(float((row * 17) % 5) * 0.015)
			GroundWayBuilder.facet(st, a, b, c, Vector3.UP, tint)
			GroundWayBuilder.facet(st, a, c, d, Vector3.UP, tint)
		GroundWayBuilder.box(trim, outward * (HALF - 0.1) - Vector3.UP * 0.12, across,
				Vector3(0.2, 0.24, Grid.SIZE), WOOD)

static func route(first: String, last: String, a: Vector3, b: Vector3) -> PackedVector3Array:
	var points := PackedVector3Array()
	if first.is_empty() or last.is_empty() or first == "air" or last == "air":
		return points
	var delta := b - a
	var distance := Vector2(delta.x, delta.z).length()
	var cross_street := (first == "saddle" and last == "east") or (first == "east" and last == "saddle")
	var climb := (first == "east" and last == "tower") or (first == "tower" and last == "east")
	var expected := Grid.SIZE * (2 if cross_street else 1)
	if absf(distance - expected) > 0.01 or absf(delta.x * delta.z) > 0.01:
		return points
	if absf(absf(delta.y) - (Grid.LEVEL_HEIGHT if climb else 0.0)) > 0.02:
		return points
	var axis := Vector3(delta.x, 0.0, delta.z).normalized()
	for i: int in range(1, 17):
		var at := a + axis * (HALF * i / 16.0)
		points.append(at + Vector3.UP * height(first, at - a))
	for i: int in range(17):
		var at := b - axis * (HALF * (16 - i) / 16.0)
		points.append(at + Vector3.UP * height(last, at - b))
	return points
