extends SceneTree

# Builds the plain silhouettes under assets/creatures/silhouettes.
#
# A creature the catalogue knows but has no model for -- a snake, a goat, a tree, a golem -- is
# drawn as one of these instead of as a person. Each is a handful of primitives in the rough
# shape of its kind, in dull colours, facing +Z like the packs' animals, and EntityView sizes it
# to the archetype's height like any other model. They are placeholders that say what kind of
# thing stands there; a real model with one of the archetype's model words replaces them.
#
# Run it headlessly, from the project folder, after changing a shape here:
#   ./run.sh --headless --script tools/make_silhouettes.gd

const OUT: String = "res://assets/creatures/silhouettes"

const HIDE: Color = Color("#8a8174")
const FEATHER: Color = Color("#7a7064")
const DARK: Color = Color("#4f4a45")
const CHITIN: Color = Color("#3f3b36")
const SCALE: Color = Color("#5f6650")
const FISH: Color = Color("#6f7f86")
const BARK: Color = Color("#5e4c38")
const LEAF: Color = Color("#5a6a48")
const STONE: Color = Color("#8d8a82")
const MIST: Color = Color("#c3c8cb")

var _root: Node3D
var _materials: Dictionary[Color, StandardMaterial3D] = {}

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var shapes: Dictionary[String, Callable] = {
		"quadruped": quadruped, "lowbeast": lowbeast, "serpent": serpent, "fish": fish,
		"fowl": fowl, "bat": bat, "swarm": swarm, "crawler": crawler, "tree": tree, "bush": bush,
		"dragon": dragon, "golem": golem, "demon": demon, "mound": mound, "cloud": cloud,
	}
	var failed: int = 0
	for shape: String in shapes:
		_root = Node3D.new()
		_root.name = shape.capitalize().replace(" ", "")
		shapes[shape].call()
		for node: Node in _root.find_children("*", "", true, false):
			node.owner = _root
		var packed := PackedScene.new()
		var path: String = OUT.path_join(shape + ".tscn")
		if packed.pack(_root) != OK or ResourceSaver.save(packed, path) != OK:
			push_error("could not save %s" % path)
			failed += 1
		else:
			print("saved ", path)
		_root.free()
	quit(1 if failed > 0 else 0)

func material(colour: Color) -> StandardMaterial3D:
	if not _materials.has(colour):
		var made := StandardMaterial3D.new()
		made.albedo_color = colour
		made.roughness = 0.95
		_materials[colour] = made
	return _materials[colour]

## One primitive of the silhouette: `turn` in degrees, `size` a scale on the mesh.
func part(mesh: PrimitiveMesh, colour: Color, at: Vector3, turn: Vector3 = Vector3.ZERO,
		size: Vector3 = Vector3.ONE) -> void:
	mesh.material = material(colour)
	var node := MeshInstance3D.new()
	node.name = "Part%d" % _root.get_child_count()
	node.mesh = mesh
	node.position = at
	node.rotation_degrees = turn
	node.scale = size
	_root.add_child(node)

func ball(radius: float) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 16
	mesh.rings = 8
	return mesh

func rod(bottom: float, top: float, length: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = bottom
	mesh.top_radius = top
	mesh.height = length
	mesh.radial_segments = 10
	return mesh

func pill(radius: float, length: float) -> CapsuleMesh:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = length
	mesh.radial_segments = 16
	mesh.rings = 6
	return mesh

func block(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh

## Four legs, a level body, a neck and a head: sheep, goats, cats without a model.
func quadruped() -> void:
	part(pill(0.22, 1.0), HIDE, Vector3(0, 0.62, 0), Vector3(90, 0, 0))
	for x: float in [-0.13, 0.13]:
		for z: float in [-0.32, 0.32]:
			part(rod(0.05, 0.06, 0.5), HIDE, Vector3(x, 0.25, z))
	part(rod(0.09, 0.07, 0.4), HIDE, Vector3(0, 0.84, 0.44), Vector3(35, 0, 0))
	part(ball(0.13), HIDE, Vector3(0, 1.0, 0.6), Vector3.ZERO, Vector3(0.9, 0.9, 1.4))
	part(rod(0.04, 0.02, 0.35), HIDE, Vector3(0, 0.55, -0.6), Vector3(-50, 0, 0))

## Low and wide on splayed legs, with a long tail: lizards, frogs, tortoises.
func lowbeast() -> void:
	part(ball(0.5), SCALE, Vector3(0, 0.14, 0), Vector3.ZERO, Vector3(0.5, 0.26, 0.9))
	part(ball(0.5), SCALE, Vector3(0, 0.15, 0.5), Vector3.ZERO, Vector3(0.22, 0.14, 0.3))
	for x: float in [-0.2, 0.2]:
		for z: float in [-0.22, 0.22]:
			part(rod(0.03, 0.035, 0.2), SCALE, Vector3(x, 0.07, z), Vector3(0, 0, 50.0 if x > 0 else -50.0))
	part(rod(0.06, 0.005, 0.5), SCALE, Vector3(0, 0.08, -0.62), Vector3(-90, 0, 0))

## Coiled on the ground with its head raised.
func serpent() -> void:
	var coil := TorusMesh.new()
	coil.inner_radius = 0.12
	coil.outer_radius = 0.3
	part(coil, SCALE, Vector3(0, 0.09, 0))
	var upper := TorusMesh.new()
	upper.inner_radius = 0.08
	upper.outer_radius = 0.22
	part(upper, SCALE, Vector3(0, 0.2, 0))
	part(rod(0.06, 0.05, 0.35), SCALE, Vector3(0, 0.38, 0.15), Vector3(20, 0, 0))
	part(ball(0.5), SCALE, Vector3(0, 0.56, 0.24), Vector3.ZERO, Vector3(0.18, 0.13, 0.28))

## A deep body with a tail fin and a fin on its back.
func fish() -> void:
	part(ball(0.5), FISH, Vector3(0, 0.25, 0), Vector3.ZERO, Vector3(0.3, 0.45, 1.0))
	part(block(Vector3(0.03, 0.35, 0.25)), FISH, Vector3(0, 0.25, -0.58))
	part(block(Vector3(0.02, 0.15, 0.25)), FISH, Vector3(0, 0.5, -0.05), Vector3(-20, 0, 0))

## A ground bird on two legs: ducks, geese, hens, herons.
func fowl() -> void:
	part(ball(0.5), FEATHER, Vector3(0, 0.5, 0), Vector3.ZERO, Vector3(0.35, 0.35, 0.55))
	part(rod(0.05, 0.04, 0.3), FEATHER, Vector3(0, 0.78, 0.2), Vector3(20, 0, 0))
	part(ball(0.08), FEATHER, Vector3(0, 0.95, 0.26))
	part(rod(0.03, 0.0, 0.12), DARK, Vector3(0, 0.94, 0.37), Vector3(90, 0, 0))
	part(block(Vector3(0.2, 0.04, 0.2)), FEATHER, Vector3(0, 0.56, -0.3), Vector3(-20, 0, 0))
	for x: float in [-0.08, 0.08]:
		part(rod(0.02, 0.02, 0.35), DARK, Vector3(x, 0.17, 0))

## A small body between two wide, thin wings. The catalogue lifts it off the floor.
func bat() -> void:
	part(pill(0.1, 0.36), DARK, Vector3(0, 0.12, 0), Vector3(90, 0, 0))
	part(ball(0.07), DARK, Vector3(0, 0.15, 0.2))
	for x: float in [-1.0, 1.0]:
		part(block(Vector3(0.6, 0.02, 0.3)), DARK, Vector3(x * 0.38, 0.16, -0.02), Vector3(0, 0, x * 15.0))
		part(rod(0.02, 0.0, 0.08), DARK, Vector3(x * 0.04, 0.23, 0.2))

## A loose cloud of small dark specks: flies, bees, midges, a mosquito swarm.
func swarm() -> void:
	var specks: Array[Vector3] = [Vector3(0, 0.2, 0), Vector3(0.18, 0.35, 0.1), Vector3(-0.15, 0.42, -0.08),
		Vector3(0.05, 0.55, 0.18), Vector3(-0.2, 0.62, 0.12), Vector3(0.2, 0.7, -0.15),
		Vector3(0.0, 0.82, -0.05), Vector3(-0.08, 0.3, 0.22), Vector3(0.12, 0.9, 0.1)]
	for index: int in specks.size():
		part(ball(0.035 + 0.01 * (index % 3)), CHITIN, specks[index])

## A beetle on six legs: beetles, ants, crawling things.
func crawler() -> void:
	part(ball(0.5), CHITIN, Vector3(0, 0.12, 0), Vector3.ZERO, Vector3(0.3, 0.16, 0.45))
	part(ball(0.5), CHITIN, Vector3(0, 0.1, 0.26), Vector3.ZERO, Vector3(0.14, 0.1, 0.12))
	for x: float in [-1.0, 1.0]:
		for z: float in [-0.12, 0.0, 0.12]:
			part(rod(0.012, 0.012, 0.2), CHITIN, Vector3(x * 0.17, 0.06, z), Vector3(0, 0, x * 60.0))

## A trunk and a rounded crown: trees, huorns, ents without a model.
func tree() -> void:
	part(rod(0.18, 0.12, 1.2), BARK, Vector3(0, 0.6, 0))
	part(rod(0.05, 0.03, 0.5), BARK, Vector3(0.18, 1.1, 0), Vector3(0, 0, -45))
	part(ball(0.5), LEAF, Vector3(0, 1.5, 0))
	part(ball(0.38), LEAF, Vector3(0.32, 1.3, 0.1))
	part(ball(0.35), LEAF, Vector3(-0.26, 1.34, -0.15))

## A low clump: shrubs, brambles, fungi.
func bush() -> void:
	part(ball(0.35), LEAF, Vector3(0, 0.3, 0))
	part(ball(0.28), LEAF, Vector3(0.3, 0.25, 0.05))
	part(ball(0.26), LEAF, Vector3(-0.25, 0.24, -0.1))
	part(ball(0.22), LEAF, Vector3(0.05, 0.5, 0.1))

## A great four-legged body, a long neck and tail, and wings held up.
func dragon() -> void:
	part(pill(0.45, 2.0), SCALE, Vector3(0, 1.1, 0), Vector3(90, 0, 0))
	for x: float in [-0.3, 0.3]:
		for z: float in [-0.6, 0.6]:
			part(rod(0.11, 0.13, 0.9), SCALE, Vector3(x, 0.45, z))
	part(rod(0.22, 0.15, 1.0), SCALE, Vector3(0, 1.7, 1.1), Vector3(40, 0, 0))
	part(block(Vector3(0.3, 0.25, 0.55)), SCALE, Vector3(0, 2.1, 1.55))
	part(rod(0.25, 0.02, 1.6), SCALE, Vector3(0, 0.9, -1.6), Vector3(-75, 0, 0))
	for x: float in [-1.0, 1.0]:
		part(block(Vector3(1.4, 0.03, 0.9)), DARK, Vector3(x * 0.9, 1.9, 0.1), Vector3(0, 0, x * 25.0))

## A figure of blocks: golems, statues, guardians.
func golem() -> void:
	for x: float in [-0.16, 0.16]:
		part(block(Vector3(0.22, 0.8, 0.25)), STONE, Vector3(x, 0.4, 0))
	part(block(Vector3(0.7, 0.8, 0.4)), STONE, Vector3(0, 1.2, 0))
	part(block(Vector3(0.3, 0.3, 0.3)), STONE, Vector3(0, 1.8, 0))
	for x: float in [-0.47, 0.47]:
		part(block(Vector3(0.2, 0.85, 0.22)), STONE, Vector3(x, 1.15, 0))

## A heavy horned shape with wings behind it, for a demon with no model.
func demon() -> void:
	part(pill(0.3, 1.1), DARK, Vector3(0, 1.25, 0))
	for x: float in [-0.16, 0.16]:
		part(pill(0.12, 0.9), DARK, Vector3(x, 0.45, 0))
	for x: float in [-1.0, 1.0]:
		part(pill(0.1, 0.9), DARK, Vector3(x * 0.42, 1.2, 0), Vector3(0, 0, x * 10.0))
		part(rod(0.04, 0.0, 0.25), DARK, Vector3(x * 0.1, 2.12, 0.02), Vector3(0, 0, -x * 25.0))
		part(block(Vector3(0.9, 1.0, 0.03)), DARK, Vector3(x * 0.55, 1.6, -0.25), Vector3(0, x * 25.0, 0))
	part(ball(0.17), DARK, Vector3(0, 1.95, 0))

## A low mass with a few limbs reaching up: tentacled and shapeless beasts.
func mound() -> void:
	part(ball(0.5), DARK, Vector3(0, 0.25, 0), Vector3.ZERO, Vector3(1.0, 0.5, 1.0))
	for index: int in 5:
		var angle: float = TAU * index / 5.0
		var out := Vector3(sin(angle), 0, cos(angle))
		part(rod(0.07, 0.02, 0.6), DARK, out * 0.4 + Vector3(0, 0.45, 0),
			Vector3(cos(angle) * 30.0, 0, -sin(angle) * 30.0))

## A pale drift of mist.
func cloud() -> void:
	part(ball(0.3), MIST, Vector3(0, 0.42, 0))
	part(ball(0.25), MIST, Vector3(0.28, 0.5, 0.05))
	part(ball(0.22), MIST, Vector3(-0.26, 0.48, -0.08))
	part(ball(0.28), MIST, Vector3(0.05, 0.68, -0.05))
