# tier: fast
extends "res://tests/test_support.gd"

# FIX.922 review F3: the contract between the opening a leaf is sized from (DoorwayOpenings.of(), the table tools/doorway_openings.py measured)
# and the doorway piece that is drawn. Over EVERY file KitFace.doorway() can name -- the packs' gate and rock mouth, every wall kit's gate,
# gate_open and gate_rock and its gate's variants (the ruins' broken gates, bake/side_pieces/side_kits.py door_mesh()), every wall look's gate
# ("look/<look>/gate": WallPieces.mesh(), its model where DoorwayOpenings.look_models() lists one, else built) -- the opening is known (an unknown
# piece would fall back to the folk's door: the edge bake stops on it, KitFace.doorway_problems()) and agrees with rays cast through the mesh
# that is drawn: open just inside its jambs and under its crown, closed just beyond them, within MEASURE (the table's step and rounding).
# The jambs are measured from the piece's middle, as the table's are. A kit whose gate is shut by its own doors is measured on its open
# twin (gate-open), as the table is.
#
#   ./run.sh --headless --script tests/doorway_openings_smoke.gd

## Within this of the table: its step (0.05) and rounding, and the half-step a ray grid lands off a jamb.
const MEASURE: float = 0.1

var failed: bool = false

func _initialize() -> void: call_deferred("run")

## Whether any triangle of `faces` lies across the point (x, y), along z.
func covered(faces: PackedVector3Array, x: float, y: float) -> bool:
	for i: int in range(0, faces.size(), 3):
		if Geometry3D.ray_intersects_triangle(Vector3(x, y, -50.0), Vector3.BACK, faces[i], faces[i + 1], faces[i + 2]) != null:
			return true
	return false

## Every doorway file KitFace.doorway() can name, file (as the edge records it) -> the res:// path of the mesh that is drawn for it ("" for a
## look's: WallPieces draws it).
func doorway_files() -> Dictionary:
	var files: Dictionary = {}
	for family: String in WallKits.packs():
		for piece: String in ["gate", "gate_rock"]:       # KitFace.way_piece(): a pack names no gate_open
			var path: String = WallKits.CAVE_ROOT % [str(WallKits.packs()[family]), str(WallKits.way_files()[piece])]
			if ResourceLoader.exists(path):
				files["%s/%s" % [WallKits.packs()[family], WallKits.way_files()[piece]]] = path
	for kit: String in WallKits.kits():
		var paths: Array[String] = []
		for piece: String in WallKits.way_files():
			if WallKits.has_piece(kit, piece):
				paths.append(WallKits.path_of(kit, piece))
		for variant: Variant in WallKits.variants_of(kit, "gate"):
			paths.append(WallKits.kit_path(str(variant)))
		for path: String in paths:
			files[path.trim_prefix("res://assets/").trim_suffix(".glb").simplify_path()] = path
	for look: String in MaterialRule.PIECE_LOOKS:
		files["look/%s/gate" % look] = ""
	return files

func run() -> void:
	var files: Dictionary = doorway_files()
	var measured: int = 0
	for file: String in files:
		var opening: Dictionary = DoorwayOpenings.of(file)
		check(not opening.is_empty(), "%s: a doorway piece KitFace.doorway() can name has a measured opening (tools/doorway_openings.py)" % file)
		if opening.is_empty():
			continue
		var path: String = str(files[file])
		var mesh: Mesh = null
		if file.begins_with("look/"):
			mesh = WallPieces.mesh("gate", file.get_slice("/", 1))
		elif ResourceLoader.exists(path):
			mesh = CaveKit.loaded("doorway_contract/" + file, path)
			var twin: String = path.replace("/gate.glb", "/gate-open.glb")
			if mesh != null and twin != path and ResourceLoader.exists(twin) and covered(mesh.get_faces(), mesh.get_aabb().get_center().x, 1.0):
				mesh = CaveKit.loaded("doorway_contract/" + file + "-open", twin)      # shut by its own doors: the table measured the open twin
		check(mesh != null, "%s: its drawn mesh is there" % file)
		if mesh == null:
			continue
		measured += 1
		agrees(file, mesh, opening)
	check(measured >= 10, "The contract measured the doorway pieces: %d of %d" % [measured, files.size()])
	print("PASS: doorway openings, %d pieces measured against their table rows" % measured if not failed else "FAIL: doorway openings")
	end_test(1 if failed else 0)

## The drawn mesh `mesh` of doorway file `file` against its table row `opening`: open just inside the jambs and under the crown (an open
## piece, no lintel, has no crown), closed just beyond the jambs and over the crown; its depth the row's.
func agrees(file: String, mesh: Mesh, opening: Dictionary) -> void:
	var faces: PackedVector3Array = mesh.get_faces()
	var box: AABB = mesh.get_aabb()
	var middle: float = box.get_center().x
	var half: float = float(opening["width"]) * 0.5
	var top: float = float(opening["height"])       # measured in the model's own frame, as the leaf stands on its foot
	var low: float = box.position.y + minf(1.0, float(opening["height"]) * 0.3)
	for x: float in [-1.0, 1.0]:
		check(not covered(faces, middle + x * (half - MEASURE), low), "%s is open inside its jambs (%s)" % [file, opening])
		check(covered(faces, middle + x * (half + MEASURE), low), "%s is closed just beyond its jambs (%s)" % [file, opening])
	check(not covered(faces, middle, top - MEASURE), "%s is open under its crown (%s, foot %.2f)" % [file, opening, box.position.y])
	if str(opening["shape"]) != DoorwayOpenings.OPEN:
		check(covered(faces, middle, top + MEASURE), "%s is closed just over its crown (%s, foot %.2f)" % [file, opening, box.position.y])
	check(absf(box.size.z - float(opening["depth"])) < MEASURE, "%s: the opening's depth is the piece's: %.2f, %s" % [file, box.size.z, opening])
