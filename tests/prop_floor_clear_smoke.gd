# tier: fast
extends "res://tests/test_support.gd"

# FIX.571: a prop's flat face lying flush with the floor fights it in the depth buffer (the user, 2026-11-20, round the White
# Platform with a Pavilion 105219: "All rooms around flicker actually"): the flower beds' ground patches, the fountain's and the
# pool's bases, the chessboard's squares on its board. The rule, for every prop kind in every look and every model its pieces may
# stand as, built as the game builds it (MapProps.place(), no map): no face lying flat (FloorClear.UP) lies within FloorClear.CLEAR of
# the floor the prop stands on (its holder's y 0), and no two faces lying flat of two of its pieces lie within it of each other over the same
# point, parallel to it and of another look (the squares on their board). Faces inside one model are the model's own and are not read against each other. Ratchet: 0 on the
# floor; between pieces BETWEEN_MOST, falling.
#
#   ./run.sh --headless --script tests/prop_floor_clear_smoke.gd

var failed: bool = false
## The grid two pieces' faces are read on against each other (units).
const STEP: float = 0.05
## Two faces this near parallel (the cosine of the angle between them) lie in one plane where they are near (as
## tests/deck_one_walk_smoke.gd): a leaf crossing another meets it along a line, which does not fight.
const PARALLEL: float = 0.998
## A face this near level (its normal's y) lies flat: FloorClear's own definition.
const UP: float = FloorClear.UP
## The props whose own pieces still fight each other (built shapes laid face to face: a barn's, a house's and a stable's boards at
## one height, a butcher's block, a fish rack, a vat, a tool rack, a hearth, a hanging rope; FIX.571 fixed the chessboard, the rug
## and the frozen pool). A ratchet: it only falls.
const BETWEEN_MOST: int = 14

func run() -> void:
	if not NatureKit.available():
		skip("the nature kit is not installed")
		return
	var kinds: Dictionary = PropNames.kind_rows()
	var on_floor: Array[String] = []
	var lifted_far: Array[String] = []
	var sunk: Array[String] = []
	var between: Array[String] = []
	var built: int = 0
	var names: Array = kinds.keys()
	names.sort()
	for kind: String in names:
		var spec: Dictionary = kinds[kind]
		if not FloorClear.applies(spec):
			continue    # a span's deck is the walk at the floor, held by ObjectBridges (FIX.525), not lifted
		var looks: Array = [""]
		looks.append_array((spec.get("appearances", {}) as Dictionary).keys())
		for look: String in looks:
			# every model a piece's `any` may stand, one variant at a time
			for variant: int in range(maxi(1, widest_any(spec))):
				var group := Node3D.new()
				root.add_child(group)
				var holder: Node3D = MapProps.place(group, pinned(spec, variant), look, {"position": Vector3.ZERO, "yaw": 0.0}, null)
				built += 1
				var name: String = "%s%s#%d" % [kind, ":" + look if not look.is_empty() else "", variant]
				# FloorClear raises a piece across the clearance's band at most (a flat face just under the floor comes up over it): a piece sunk on purpose (`dy` under 0: a pool, a spring, an
				# ice mound, a boat afloat) keeps its sink, never raised by it.
				for piece: Node in holder.find_children("*", "Node3D", true, false):
					if not piece.has_meta(FloorClear.LIFTED):
						continue
					var d: float = float(piece.get_meta(FloorClear.LIFTED))
					if d > 2.0 * (FloorClear.CLEAR + FloorClear.MARGIN) + 1e-4:
						lifted_far.append("%s/%s %.3f" % [name, piece.name, d])
					if (piece as Node3D).position.y - d < -0.05:
						sunk.append("%s %+.3f lifted %.3f" % [name, (piece as Node3D).position.y - d, d])
				var found: Array = fights_of(holder)
				if not (found[0] as Array).is_empty():
					on_floor.append("%s: %s" % [name, ", ".join((found[0] as Array).slice(0, 3))])
				if not (found[1] as Array).is_empty():
					between.append("%s: %s" % [name, ", ".join(found[1])])
				group.free()
	check(on_floor.is_empty(), "no prop's face lying flat lies within %.2f of its floor: %d props break it:\n  %s"
		% [FloorClear.CLEAR, on_floor.size(), "\n  ".join(on_floor)])
	check(lifted_far.is_empty(), "FloorClear raises no piece by more than twice its clearance (%.3f): %d pieces break it: %s"
		% [2.0 * (FloorClear.CLEAR + FloorClear.MARGIN), lifted_far.size(), lifted_far.slice(0, 10)])
	print("prop floor clear smoke: pieces sunk on purpose, their sink kept:\n  %s" % "\n  ".join(sunk))
	if not between.is_empty():
		print("prop floor clear smoke: two pieces of one prop fight in %d props (ratchet %d):\n  %s" % [between.size(), BETWEEN_MOST,
			"\n  ".join(between)])
	check(between.size() <= BETWEEN_MOST, "two pieces' faces of one prop fight in %d props, at most %d (a ratchet that only falls)"
		% [between.size(), BETWEEN_MOST])
	print("prop floor clear smoke: %d props built, %d on the floor, %d between pieces %s" % [built, on_floor.size(), between.size(),
		"FAILED" if failed else "OK"])
	end_test(1 if failed else 0)

## The longest `any` list anywhere in `spec` (its pieces' and its appearances').
func widest_any(spec: Variant) -> int:
	var most: int = 0
	if spec is Dictionary:
		for key: Variant in spec:
			var value: Variant = spec[key]
			if str(key) == "any" and value is Array:
				most = maxi(most, (value as Array).size())
			else:
				most = maxi(most, widest_any(value))
	elif spec is Array:
		for value: Variant in spec:
			most = maxi(most, widest_any(value))
	return most

## `spec` with every `any` list cut to its `variant`th model (wrapping), so that place() stands that one.
func pinned(spec: Variant, variant: int) -> Variant:
	if spec is Dictionary:
		var out: Dictionary = {}
		for key: Variant in spec:
			var value: Variant = spec[key]
			if str(key) == "any" and value is Array and not (value as Array).is_empty():
				out[key] = [PropLooks.model_name((value as Array)[variant % (value as Array).size()])]
			else:
				out[key] = pinned(value, variant)
		return out
	if spec is Array:
		var list: Array = []
		for value: Variant in spec:
			list.append(pinned(value, variant))
		return list
	return spec

## Where `holder`'s faces lying flat fight: [the floor's (y 0), another piece's].
func fights_of(holder: Node3D) -> Array:
	var out: Array[String] = []
	var between: Array[String] = []
	# {Vector2i: [[height, piece], ...]}
	var cells: Dictionary = {}
	var piece: int = 0
	for child: Node in holder.find_children("*", "MeshInstance3D", true, false):
		var drawn := child as MeshInstance3D
		if drawn.mesh == null or not drawn.is_visible_in_tree():
			continue
		piece += 1
		var xform: Transform3D = NatureMeshes.relative_transform(drawn, holder)
		var tris: PackedVector3Array = drawn.mesh.get_faces()
		var floor_faces: int = 0
		var look: String = look_of(drawn)
		for i: int in range(0, tris.size() - 2, 3):
			var a: Vector3 = xform * tris[i]
			var b: Vector3 = xform * tris[i + 1]
			var c: Vector3 = xform * tris[i + 2]
			var n: Vector3 = (c - a).cross(b - a)
			if n.length() < 1e-9 or n.normalized().y < UP:
				continue
			var top: float = maxf(a.y, maxf(b.y, c.y))
			if absf(top) < FloorClear.CLEAR:
				floor_faces += 1
			var x0: int = ceili(minf(a.x, minf(b.x, c.x)) / STEP)
			var x1: int = floori(maxf(a.x, maxf(b.x, c.x)) / STEP)
			var z0: int = ceili(minf(a.z, minf(b.z, c.z)) / STEP)
			var z1: int = floori(maxf(a.z, maxf(b.z, c.z)) / STEP)
			for gx: int in range(x0, x1 + 1):
				for gz: int in range(z0, z1 + 1):
					var h: float = height_in(a, b, c, Vector2(gx * STEP + 0.00131, gz * STEP + 0.00071))
					if is_nan(h):
						continue
					var key := Vector2i(gx, gz)
					if not cells.has(key):
						cells[key] = []
					cells[key].append([h, piece, n.normalized(), look])
		if floor_faces > 0:
			out.append("%d faces of %s on the floor" % [floor_faces, label_of(drawn)])
	var pairs: int = 0
	var first: String = ""
	for key: Vector2i in cells:
		var faces: Array = cells[key]
		for i: int in range(faces.size()):
			for j: int in range(i + 1, faces.size()):
				if faces[i][1] != faces[j][1] and absf(float(faces[i][0]) - float(faces[j][0])) < FloorClear.CLEAR \
						and (faces[i][2] as Vector3).dot(faces[j][2]) > PARALLEL and faces[i][3] != faces[j][3]:
					pairs += 1
					if first.is_empty():
						first = "(%.2f, %.2f) %.3f, %.3f" % [key.x * STEP, key.y * STEP, faces[i][0], faces[j][0]]
	if pairs > 0:
		between.append("%d points where two pieces' faces fight, e.g. %s" % [pairs, first])
	return [out, between]

## What `drawn` looks like (its material, by its colour where it is a plain one): two faces of one look at one height draw the same
## colour, and their fight does not show (the overlapping lobes of a built pool).
func look_of(drawn: MeshInstance3D) -> String:
	var material: Material = drawn.material_override
	if material == null:
		material = drawn.get_surface_override_material(0) if drawn.get_surface_override_material_count() > 0 else null
	if material == null and drawn.mesh.get_surface_count() > 0:
		material = drawn.mesh.surface_get_material(0)
	if material is BaseMaterial3D:
		return str((material as BaseMaterial3D).albedo_color)
	return str(material.get_instance_id()) if material != null else ""

func label_of(drawn: MeshInstance3D) -> String:
	var path: String = drawn.mesh.resource_path.get_file()
	return "%s(%s)" % [drawn.name, path if not path.is_empty() else drawn.mesh.get_class()]

## The height of triangle (a, b, c) over point p (x, z), NAN where p is not strictly inside it.
static func height_in(a: Vector3, b: Vector3, c: Vector3, p: Vector2) -> float:
	var v0 := Vector2(b.x - a.x, b.z - a.z)
	var v1 := Vector2(c.x - a.x, c.z - a.z)
	var v2 := Vector2(p.x - a.x, p.y - a.z)
	var den: float = v0.x * v1.y - v1.x * v0.y
	if absf(den) < 1e-9:
		return NAN
	var u: float = (v2.x * v1.y - v1.x * v2.y) / den
	var w: float = (v0.x * v2.y - v2.x * v0.y) / den
	if u <= 0.0 or w <= 0.0 or u + w >= 1.0:
		return NAN
	return a.y + u * (b.y - a.y) + w * (c.y - a.y)
