# tier: fast
extends "res://tests/test_support.gd"

const CEILING: int = 32
const SHORT: float = 0.005
const RADII: Array[float] = [0.015, 0.04, 0.11, 0.3, 0.62, 1.7]
const UNNAMED_BY_THE_RULES: Array[String] = ["apothecary_shelf", "bones", "bread_oven", "butcher_block", "campfire", "fish_rack",
	"gibbet", "hay", "produce", "roots", "scroll_rack", "shackles", "training_dummy"]

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	check_unnamed()
	for wanted: PackedStringArray in built_kinds():
		measure(wanted[0], wanted[1])
	end_test(0)

func built_kinds() -> Array[PackedStringArray]:
	var seen: Dictionary[String, PackedStringArray] = {}
	var kinds: Dictionary = PropNames.kind_rows()
	for name: String in kinds:
		var spec: Dictionary = TypedRead.dict_of(kinds[name])
		var looks: Array[String] = [""]
		for look: String in TypedRead.dict_of(spec.get("appearances", {})):
			looks.append(look)
		for look: String in looks:
			for kind: String in PropsAhead.procedural_of(spec, look):
				seen["%s|%s" % [kind, look]] = PackedStringArray([kind, look])
	var stand_ins: Dictionary[String, bool] = {}
	RoomObjectView.named_in(PropNames.kind_rows(), stand_ins)
	for kind: String in stand_ins:
		if not seen.keys().any(func(key: String) -> bool: return key.begins_with(kind + "|")):
			seen[kind + "|"] = PackedStringArray([kind, ""])
	seen["cauldron_fire|fire"] = PackedStringArray(["cauldron_fire", "fire"])
	for kind: String in UNNAMED_BY_THE_RULES:
		seen[kind + "|"] = PackedStringArray([kind, ""])
	var found: Array[PackedStringArray] = []
	var keys: Array[String] = seen.keys()
	keys.sort()
	for key: String in keys:
		found.append(seen[key])
	return found

func measure(kind: String, look: String) -> void:
	var view := RoomObjectView.new()
	MapProps.hand_model(view, kind)
	view.build(kind, look)
	var triangles: int = 0
	var rounds: int = 0
	var box := AABB()
	var first: bool = true
	for node: Node in view.find_children("*", "MeshInstance3D", true, false):
		var piece: MeshInstance3D = node as MeshInstance3D
		if piece.mesh == null:
			continue
		var held: int = piece.mesh.get_faces().size() / 3
		triangles += held
		var placed: AABB = piece.transform * piece.mesh.get_aabb()
		box = placed if first else box.merge(placed)
		first = false
		if piece.mesh is SphereMesh or piece.mesh is TorusMesh or piece.mesh is CapsuleMesh:
			rounds += held
			judge(kind, look, piece.mesh)
	if rounds > 0:
		print("ROUND %s|%s\t%d\t%d\t%.4f %.4f %.4f\t%.4f %.4f %.4f" % [kind, look, triangles, rounds,
			box.position.x, box.position.y, box.position.z, box.size.x, box.size.y, box.size.z])
	view.free()

func judge(kind: String, look: String, mesh: Mesh) -> void:
	var sphere := mesh as SphereMesh
	var torus := mesh as TorusMesh
	var most: int = sphere.radial_segments if sphere != null else maxi(torus.rings, torus.ring_segments) if torus != null \
		else (mesh as CapsuleMesh).radial_segments
	check(most <= CEILING, "%s|%s: a round shape has %d segments" % [kind, look, most])

func check_unnamed() -> void:
	var library: ShapeLibrary = MaterialLibrary.shapes()
	var small: float = RADII[0]
	var large: float = RADII[-2]
	check(library.sphere(small, small * 2.0).radial_segments < library.sphere(large, large * 2.0).radial_segments
		and library.capsule(small, small * 4.0).radial_segments < library.capsule(large, large * 4.0).radial_segments
		and library.torus(small * 0.7, small).rings < library.torus(large * 0.7, large).rings,
		"a small ball, capsule and ring hold fewer segments than large ones")
	for radius: float in RADII:
		var ball: SphereMesh = library.sphere(radius, radius * 2.0)
		spans("ball", ball, ball.radial_segments, radius, radius * 2.0)
		var bowl: SphereMesh = library.sphere(radius, radius, -1, -1, true)
		spans("half ball", bowl, bowl.radial_segments, radius, radius)
		var capsule: CapsuleMesh = library.capsule(radius, radius * 4.0)
		spans("capsule", capsule, capsule.radial_segments, radius, radius * 4.0)
		var cylinder: CylinderMesh = library.cylinder(radius, radius, radius)
		spans("cylinder", cylinder, cylinder.radial_segments, radius, radius)
		var ring: TorusMesh = library.torus(radius * 0.7, radius)
		spans("ring", ring, maxi(ring.rings, ring.ring_segments), radius, radius * 0.3)

func spans(what: String, mesh: Mesh, segments: int, radius: float, high: float) -> void:
	var size: Vector3 = mesh.get_aabb().size
	check(segments <= CEILING, "a %s of radius %.3f has %d segments" % [what, radius, segments])
	check(absf(size.x - radius * 2.0) <= SHORT and absf(size.z - radius * 2.0) <= SHORT and absf(size.y - high) <= SHORT,
		"a %s of radius %.3f spans %s, not %.4f across and %.4f high" % [what, radius, size, radius * 2.0, high])
