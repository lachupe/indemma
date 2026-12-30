class_name Silhouettes
extends RefCounted

const PREFIX: String = CreatureCatalogue.SILHOUETTE_PREFIX
const SHAPES: PackedStringArray = ["man", "elf", "dwarf", "hobbit", "orc", "troll", "mount", "quadruped", "hound", "bird",
	"fowl", "bat", "serpent", "fish", "swarm", "crawler", "lowbeast", "dragon", "demon", "golem", "tree", "bush", "mound",
	"cloud"]
const TINT: StringName = &"tint"

static func path_of(shape: String) -> String:
	return PREFIX + shape

static func is_path(path: String) -> bool:
	return path.begins_with(PREFIX)

static func shape_of(path: String) -> String:
	return path.trim_prefix(PREFIX) if is_path(path) else ""

static func mesh(shape: String) -> Mesh:
	if not shape in SHAPES:
		return null
	return MaterialLibrary.shapes().built("silhouette:" + shape, func() -> Mesh: return _make(shape))

static func facts(shape: String) -> Dictionary:
	var made: Mesh = mesh(shape)
	return (made as StandInMesh.Shape).facts if made != null else {}

static func scene(shape: String) -> PackedScene:
	var made: Mesh = mesh(shape)
	if made == null:
		return null
	var root := Node3D.new()
	root.name = shape.to_pascal_case()
	var drawn := MeshInstance3D.new()
	drawn.name = "Shape"
	drawn.mesh = made
	root.add_child(drawn)
	drawn.owner = root
	var packed := PackedScene.new()
	packed.pack(root)
	root.free()
	return packed

static func paint(body: Node, tint: Color) -> void:
	for node: Node in body.find_children("*", "MeshInstance3D", true, false):
		var drawn := node as MeshInstance3D
		var own: Material = drawn.material_override if drawn.material_override != null else drawn.mesh.surface_get_material(0)
		drawn.material_override = Palette.with_values(own as ShaderMaterial, {TINT: tint})

static func _make(shape: String) -> Mesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = ("silhouette:" + shape).hash()
	var tris := PackedVector3Array()
	var saddle := Vector3.INF
	match shape:
		"man": _figure(tris, 0.9, Vector3(0.21, 0.33, 0.12), 0.12, 0.34, 0.0, 0.0)
		"elf": _figure(tris, 1.02, Vector3(0.17, 0.32, 0.1), 0.11, 0.36, 0.0, 0.0)
		"dwarf":
			_figure(tris, 0.42, Vector3(0.3, 0.32, 0.19), 0.13, 0.28, 0.0, 0.0)
			_box(tris, Vector3(0.0, 0.98, 0.17), Vector3(0.12, 0.14, 0.04), Basis(Vector3.RIGHT, -0.25))
		"hobbit":
			_figure(tris, 0.4, Vector3(0.2, 0.22, 0.15), 0.17, 0.2, 0.0, 0.0)
			StandInMesh.blob(tris, rng, Vector3(0.24, 0.24, 0.2), 0.0, 1, -1.0, Vector3(0.0, 0.62, 0.02))
		"orc": _figure(tris, 0.72, Vector3(0.25, 0.3, 0.15), 0.15, 0.44, 0.35, 0.06)
		"troll": _figure(tris, 0.8, Vector3(0.48, 0.55, 0.3), 0.11, 0.62, 0.25, 0.0)
		"mount": saddle = _mount(tris)
		"quadruped": _quadruped(tris)
		"hound": _hound(tris)
		"bird": _bird(tris, rng)
		"fowl": _fowl(tris, rng)
		"bat": _bat(tris, rng)
		"serpent": _serpent(tris, rng)
		"fish": _fish(tris, rng)
		"swarm": _swarm(tris, rng)
		"crawler": _crawler(tris, rng)
		"lowbeast": _lowbeast(tris, rng)
		"dragon": _dragon(tris, rng)
		"demon": _demon(tris)
		"golem": _golem(tris)
		"tree": _tree(tris, rng)
		"bush": _bush(tris, rng)
		"mound": _mound(tris, rng)
		"cloud": _cloud(tris, rng)
	return _finish(shape, tris, saddle)

static func _finish(shape: String, tris: PackedVector3Array, saddle: Vector3) -> Mesh:
	var low := Vector3(INF, INF, INF)
	var high := Vector3(-INF, -INF, -INF)
	for p: Vector3 in tris:
		low = low.min(p)
		high = high.max(p)
	var shift := Vector3((low.x + high.x) * 0.5, low.y, (low.z + high.z) * 0.5)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	for p: Vector3 in tris:
		tool.set_color(Color.WHITE)
		tool.add_vertex(p - shift)
	tool.generate_normals()
	tool.set_material(StandInMesh.material())
	var made := StandInMesh.Shape.new()
	GpuReadback.made(tool, made)
	made.facts = {"shape": shape, "extent": high - low, "triangles": tris.size() / 3}
	if saddle != Vector3.INF:
		made.facts["saddle"] = saddle - shift
	return made

static func _box(tris: PackedVector3Array, at: Vector3, half: Vector3, turn: Basis = Basis.IDENTITY) -> void:
	var c: Array[Vector3] = []
	for i: int in range(8):
		var s := Vector3(1.0 if i & 1 else -1.0, 1.0 if i & 2 else -1.0, 1.0 if i & 4 else -1.0)
		c.append(at + turn * (s * half))
	for f: Array in [[0, 1, 3, 2], [4, 5, 7, 6], [0, 1, 5, 4], [2, 3, 7, 6], [0, 2, 6, 4], [1, 3, 7, 5]]:
		StandInMesh.quad(tris, c[f[0]], c[f[1]], c[f[2]], c[f[3]], at)

static func _figure(tris: PackedVector3Array, leg: float, trunk: Vector3, head: float, arm: float, stoop: float,
		jaw: float) -> void:
	var hip_x: float = trunk.x * 0.5
	for side: float in [-1.0, 1.0]:
		_box(tris, Vector3(side * hip_x, leg * 0.5, 0.0), Vector3(trunk.x * 0.4, leg * 0.5, trunk.z * 0.8))
	var lean := Basis(Vector3.RIGHT, stoop)
	var waist := Vector3(0.0, leg, 0.0)
	var trunk_mid: Vector3 = waist + lean * Vector3(0.0, trunk.y, 0.0)
	_box(tris, trunk_mid, trunk, lean)
	var neck: Vector3 = waist + lean * Vector3(0.0, trunk.y * 2.0, 0.0)
	_box(tris, neck + lean * Vector3(0.0, head, 0.0), Vector3(head + jaw, head, head), lean)
	for side: float in [-1.0, 1.0]:
		var shoulder: Vector3 = neck + Vector3(side * (trunk.x + 0.06), -0.04, 0.0)
		_box(tris, shoulder + Vector3(0.0, -arm, 0.0), Vector3(0.055 + trunk.x * 0.12, arm, 0.06 + trunk.z * 0.15),
			Basis(Vector3.BACK, side * 0.08))

static func _legs(tris: PackedVector3Array, width: float, length: float, height: float, radius: float) -> void:
	for x: float in [-width, width]:
		for z: float in [-length, length]:
			StandInMesh.rod(tris, Vector3(x, 0.0, z), Vector3(x, height, z), radius, radius * 1.2, 5)

static func _mount(tris: PackedVector3Array) -> Vector3:
	_legs(tris, 0.17, 0.5, 1.05, 0.06)
	_box(tris, Vector3(0.0, 1.25, 0.0), Vector3(0.24, 0.24, 0.72))
	StandInMesh.rod(tris, Vector3(0.0, 1.35, 0.6), Vector3(0.0, 1.95, 0.95), 0.15, 0.1, 6)
	_box(tris, Vector3(0.0, 2.0, 1.12), Vector3(0.09, 0.1, 0.26), Basis(Vector3.RIGHT, 0.5))
	StandInMesh.rod(tris, Vector3(0.0, 1.35, -0.72), Vector3(0.0, 0.7, -0.95), 0.07, 0.03, 5)
	_box(tris, Vector3(0.0, 1.5, 0.0), Vector3(0.27, 0.025, 0.22))
	return Vector3(0.0, 1.525, 0.0)

static func _quadruped(tris: PackedVector3Array) -> void:
	_legs(tris, 0.13, 0.32, 0.5, 0.05)
	_box(tris, Vector3(0.0, 0.62, 0.0), Vector3(0.2, 0.18, 0.5))
	StandInMesh.rod(tris, Vector3(0.0, 0.7, 0.42), Vector3(0.0, 0.95, 0.58), 0.09, 0.07, 5)
	_box(tris, Vector3(0.0, 1.0, 0.66), Vector3(0.1, 0.1, 0.16))
	StandInMesh.rod(tris, Vector3(0.0, 0.7, -0.5), Vector3(0.0, 0.42, -0.72), 0.04, 0.02, 4)

static func _hound(tris: PackedVector3Array) -> void:
	_legs(tris, 0.1, 0.3, 0.32, 0.04)
	_box(tris, Vector3(0.0, 0.42, 0.0), Vector3(0.13, 0.12, 0.42))
	_box(tris, Vector3(0.0, 0.58, 0.48), Vector3(0.1, 0.1, 0.12))
	StandInMesh.rod(tris, Vector3(0.0, 0.56, 0.58), Vector3(0.0, 0.52, 0.78), 0.06, 0.0, 4)
	for x: float in [-0.06, 0.06]:
		StandInMesh.rod(tris, Vector3(x, 0.66, 0.46), Vector3(x, 0.78, 0.44), 0.035, 0.0, 3)
	StandInMesh.rod(tris, Vector3(0.0, 0.5, -0.42), Vector3(0.0, 0.42, -0.78), 0.04, 0.015, 4)

static func _bird(tris: PackedVector3Array, rng: RandomNumberGenerator) -> void:
	StandInMesh.blob(tris, rng, Vector3(0.14, 0.13, 0.3), 0.0, 1, -1.0, Vector3(0.0, 0.2, 0.0))
	_box(tris, Vector3(0.0, 0.26, 0.3), Vector3(0.08, 0.08, 0.08))
	StandInMesh.rod(tris, Vector3(0.0, 0.25, 0.37), Vector3(0.0, 0.23, 0.46), 0.03, 0.0, 4)
	for side: float in [-1.0, 1.0]:
		_box(tris, Vector3(side * 0.42, 0.26, 0.02), Vector3(0.32, 0.015, 0.14), Basis(Vector3.BACK, side * 0.18))
	_box(tris, Vector3(0.0, 0.2, -0.36), Vector3(0.1, 0.012, 0.1))

static func _fowl(tris: PackedVector3Array, rng: RandomNumberGenerator) -> void:
	StandInMesh.blob(tris, rng, Vector3(0.18, 0.18, 0.28), 0.0, 1, -1.0, Vector3(0.0, 0.5, 0.0))
	StandInMesh.rod(tris, Vector3(0.0, 0.62, 0.16), Vector3(0.0, 0.88, 0.24), 0.05, 0.04, 5)
	_box(tris, Vector3(0.0, 0.94, 0.27), Vector3(0.06, 0.06, 0.07))
	StandInMesh.rod(tris, Vector3(0.0, 0.93, 0.33), Vector3(0.0, 0.92, 0.42), 0.025, 0.0, 4)
	_box(tris, Vector3(0.0, 0.58, -0.3), Vector3(0.1, 0.02, 0.1), Basis(Vector3.RIGHT, 0.35))
	for x: float in [-0.08, 0.08]:
		StandInMesh.rod(tris, Vector3(x, 0.0, 0.0), Vector3(x, 0.36, 0.0), 0.02, 0.02, 4)

static func _bat(tris: PackedVector3Array, rng: RandomNumberGenerator) -> void:
	StandInMesh.blob(tris, rng, Vector3(0.09, 0.09, 0.18), 0.0, 1, -1.0, Vector3(0.0, 0.12, 0.0))
	_box(tris, Vector3(0.0, 0.15, 0.2), Vector3(0.06, 0.06, 0.06))
	for side: float in [-1.0, 1.0]:
		_box(tris, Vector3(side * 0.38, 0.16, -0.02), Vector3(0.3, 0.01, 0.15), Basis(Vector3.BACK, side * 0.26))
		StandInMesh.rod(tris, Vector3(side * 0.04, 0.2, 0.2), Vector3(side * 0.05, 0.28, 0.2), 0.02, 0.0, 3)

static func _serpent(tris: PackedVector3Array, rng: RandomNumberGenerator) -> void:
	for ring: Vector3 in [Vector3(0.3, 0.09, 0.11), Vector3(0.21, 0.2, 0.08)]:
		var steps: int = 8
		for i: int in range(steps):
			var a0: float = TAU * float(i) / float(steps)
			var a1: float = TAU * float(i + 1) / float(steps)
			StandInMesh.rod(tris, Vector3(cos(a0) * ring.x, ring.y, sin(a0) * ring.x),
				Vector3(cos(a1) * ring.x, ring.y, sin(a1) * ring.x), ring.z, ring.z, 5)
	StandInMesh.rod(tris, Vector3(0.0, 0.25, 0.1), Vector3(0.0, 0.52, 0.2), 0.06, 0.05, 5)
	StandInMesh.blob(tris, rng, Vector3(0.09, 0.065, 0.14), 0.0, 0, -1.0, Vector3(0.0, 0.56, 0.26))

static func _fish(tris: PackedVector3Array, rng: RandomNumberGenerator) -> void:
	StandInMesh.blob(tris, rng, Vector3(0.15, 0.22, 0.5), 0.0, 1, -1.0, Vector3(0.0, 0.25, 0.0))
	_box(tris, Vector3(0.0, 0.25, -0.58), Vector3(0.015, 0.17, 0.12))
	_box(tris, Vector3(0.0, 0.5, -0.05), Vector3(0.01, 0.08, 0.12), Basis(Vector3.RIGHT, 0.35))

static func _swarm(tris: PackedVector3Array, rng: RandomNumberGenerator) -> void:
	var specks: Array[Vector3] = [Vector3(0, 0.2, 0), Vector3(0.18, 0.35, 0.1), Vector3(-0.15, 0.42, -0.08),
		Vector3(0.05, 0.55, 0.18), Vector3(-0.2, 0.62, 0.12), Vector3(0.2, 0.7, -0.15),
		Vector3(0.0, 0.82, -0.05), Vector3(-0.08, 0.3, 0.22), Vector3(0.12, 0.9, 0.1)]
	for index: int in specks.size():
		var r: float = 0.035 + 0.01 * float(index % 3)
		StandInMesh.blob(tris, rng, Vector3(r, r, r), 0.0, 0, -1.0, specks[index])

static func _crawler(tris: PackedVector3Array, rng: RandomNumberGenerator) -> void:
	StandInMesh.blob(tris, rng, Vector3(0.15, 0.08, 0.22), 0.0, 1, -1.0, Vector3(0.0, 0.12, 0.0))
	StandInMesh.blob(tris, rng, Vector3(0.07, 0.05, 0.06), 0.0, 0, -1.0, Vector3(0.0, 0.1, 0.26))
	for side: float in [-1.0, 1.0]:
		for z: float in [-0.12, 0.0, 0.12]:
			StandInMesh.rod(tris, Vector3(side * 0.1, 0.1, z), Vector3(side * 0.26, 0.0, z + 0.02), 0.012, 0.01, 3)

static func _lowbeast(tris: PackedVector3Array, rng: RandomNumberGenerator) -> void:
	StandInMesh.blob(tris, rng, Vector3(0.25, 0.13, 0.45), 0.0, 1, -1.0, Vector3(0.0, 0.14, 0.0))
	StandInMesh.blob(tris, rng, Vector3(0.11, 0.07, 0.15), 0.0, 0, -1.0, Vector3(0.0, 0.15, 0.5))
	for x: float in [-0.2, 0.2]:
		for z: float in [-0.22, 0.22]:
			StandInMesh.rod(tris, Vector3(x * 0.6, 0.1, z), Vector3(x * 1.3, 0.0, z), 0.03, 0.035, 4)
	StandInMesh.rod(tris, Vector3(0.0, 0.1, -0.4), Vector3(0.0, 0.04, -0.85), 0.06, 0.005, 4)

static func _dragon(tris: PackedVector3Array, rng: RandomNumberGenerator) -> void:
	_legs(tris, 0.3, 0.6, 0.9, 0.12)
	StandInMesh.blob(tris, rng, Vector3(0.45, 0.45, 1.0), 0.0, 1, -1.0, Vector3(0.0, 1.1, 0.0))
	StandInMesh.rod(tris, Vector3(0.0, 1.3, 0.8), Vector3(0.0, 2.0, 1.4), 0.22, 0.15, 6)
	_box(tris, Vector3(0.0, 2.1, 1.6), Vector3(0.15, 0.13, 0.28))
	StandInMesh.rod(tris, Vector3(0.0, 1.0, -0.9), Vector3(0.0, 0.3, -2.4), 0.25, 0.02, 6)
	for side: float in [-1.0, 1.0]:
		_box(tris, Vector3(side * 0.9, 1.9, 0.1), Vector3(0.7, 0.015, 0.45), Basis(Vector3.BACK, side * 0.44))

static func _demon(tris: PackedVector3Array) -> void:
	_figure(tris, 0.85, Vector3(0.3, 0.42, 0.2), 0.16, 0.42, 0.15, 0.04)
	for side: float in [-1.0, 1.0]:
		StandInMesh.rod(tris, Vector3(side * 0.1, 2.05, 0.05), Vector3(side * 0.22, 2.3, 0.0), 0.04, 0.0, 4)
		_box(tris, Vector3(side * 0.55, 1.6, -0.3), Vector3(0.45, 0.5, 0.015), Basis(Vector3.UP, side * 0.44))
	StandInMesh.rod(tris, Vector3(0.0, 0.9, -0.15), Vector3(0.0, 0.2, -0.7), 0.05, 0.01, 4)

static func _golem(tris: PackedVector3Array) -> void:
	for x: float in [-0.16, 0.16]:
		_box(tris, Vector3(x, 0.4, 0.0), Vector3(0.11, 0.4, 0.125))
	_box(tris, Vector3(0.0, 1.2, 0.0), Vector3(0.35, 0.4, 0.2))
	_box(tris, Vector3(0.0, 1.75, 0.0), Vector3(0.15, 0.15, 0.15))
	for x: float in [-0.47, 0.47]:
		_box(tris, Vector3(x, 1.15, 0.0), Vector3(0.1, 0.425, 0.11))

static func _tree(tris: PackedVector3Array, rng: RandomNumberGenerator) -> void:
	StandInMesh.rod(tris, Vector3.ZERO, Vector3(0.0, 1.2, 0.0), 0.18, 0.12, 6)
	StandInMesh.rod(tris, Vector3(0.05, 0.95, 0.0), Vector3(0.35, 1.3, 0.0), 0.05, 0.03, 4)
	StandInMesh.blob(tris, rng, Vector3(0.5, 0.5, 0.5), 0.1, 1, -1.0, Vector3(0.0, 1.5, 0.0))
	StandInMesh.blob(tris, rng, Vector3(0.38, 0.38, 0.38), 0.1, 0, -1.0, Vector3(0.32, 1.3, 0.1))
	StandInMesh.blob(tris, rng, Vector3(0.35, 0.35, 0.35), 0.1, 0, -1.0, Vector3(-0.26, 1.34, -0.15))

static func _bush(tris: PackedVector3Array, rng: RandomNumberGenerator) -> void:
	StandInMesh.blob(tris, rng, Vector3(0.35, 0.35, 0.35), 0.1, 1, -0.6, Vector3(0.0, 0.3, 0.0))
	StandInMesh.blob(tris, rng, Vector3(0.28, 0.28, 0.28), 0.1, 0, -0.8, Vector3(0.3, 0.25, 0.05))
	StandInMesh.blob(tris, rng, Vector3(0.26, 0.26, 0.26), 0.1, 0, -0.8, Vector3(-0.25, 0.24, -0.1))

static func _mound(tris: PackedVector3Array, rng: RandomNumberGenerator) -> void:
	StandInMesh.blob(tris, rng, Vector3(0.5, 0.25, 0.5), 0.1, 1, -0.2, Vector3(0.0, 0.25, 0.0))
	for index: int in 5:
		var angle: float = TAU * index / 5.0
		var out := Vector3(sin(angle), 0.0, cos(angle))
		StandInMesh.rod(tris, out * 0.3 + Vector3(0.0, 0.3, 0.0), out * 0.55 + Vector3(0.0, 0.75, 0.0), 0.07, 0.02, 4)

static func _cloud(tris: PackedVector3Array, rng: RandomNumberGenerator) -> void:
	StandInMesh.blob(tris, rng, Vector3(0.3, 0.3, 0.3), 0.1, 1, -1.0, Vector3(0.0, 0.42, 0.0))
	StandInMesh.blob(tris, rng, Vector3(0.25, 0.25, 0.25), 0.1, 0, -1.0, Vector3(0.28, 0.5, 0.05))
	StandInMesh.blob(tris, rng, Vector3(0.22, 0.22, 0.22), 0.1, 0, -1.0, Vector3(-0.26, 0.48, -0.08))
	StandInMesh.blob(tris, rng, Vector3(0.28, 0.28, 0.28), 0.1, 0, -1.0, Vector3(0.05, 0.68, -0.05))
