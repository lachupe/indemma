class_name BandKit
extends RefCounted
## A band's kit and batches (RoomBands.build_band()): the tokens its body names its materials by and the materials made of
## them on the main thread, the kit's table a body on a worker reads (kit_mesh(), kit_fill()), and the batches a body's
## pieces are drawn in (band_flush()), a classic tree swapped for the kit's while the kit-trees trial is on. Moved out of
## RoomBands (R4 of docs/tasks/optimize/PLAN.md).

## The roles of a band's trees: while the kit-trees trial is on they are the kit's (band_kit_tree()), and their shadow
## follows Game > Graphics… > Tree shadows (band_flush(), NatureKit.cast_tree_shadow()).
const BAND_TREE_ROLES: Array[String] = ["tree", "outlier_tree", "hedge_tree"]
## How much wider than the classic tree it stands for a kit tree may be drawn (band_kit_tree()): the band's body made
## room for the classic tree's crown (band_fit(), its reach), and the kit's oaks are nearly as wide as tall.
const KIT_TREE_WIDER: float = 1.25

## The tokens a band's body names its materials by (band_piece()): the body may run on a worker thread
## (RoomPlans.work()), where no material is made or looked up (Palette and the rooms' remembered materials are the main
## thread's); band_material() makes the material of a token on the main thread.
static func token_hedge(mesh: Mesh, shade: int) -> Array:
	return [TOKEN_HEDGE, mesh, shade]

static func token_shaded(mesh: Mesh, shade: int, tone: Color = Color.WHITE) -> Array:
	return [TOKEN_SHADED, mesh, shade, tone]

static func token_kit(mesh: Mesh) -> Array:
	return [TOKEN_KIT, mesh]

## The ground's own colour `tone`, flat (a bank's mound strip, SideKindBands.bank()): as a plinth's top is laid
## (RoomPlinths), its shading from the strip's vertex colours.
static func token_ground(tone: Color) -> Array:
	return [TOKEN_GROUND, tone]

const TOKEN_HEDGE: int = 0
const TOKEN_SHADED: int = 1
const TOKEN_KIT: int = 2
const TOKEN_GROUND: int = 3

## The material of a token, in `view`'s colours: what the body's call made before it named tokens
## (RoomHedges.hedge_material(), MapRoomView.shaded_material(), kit_material()). Main thread.
static func band_material(view: MapRoomView, token: Variant) -> Material:
	if token == null:
		return null
	var parts: Array = token
	match int(parts[0]):
		TOKEN_HEDGE:
			return RoomHedges.hedge_material(view, parts[1], int(parts[2]))
		TOKEN_SHADED:
			return view.shaded_material(parts[1], int(parts[2]), parts[3])
		TOKEN_GROUND:
			return Palette.shade(null, parts[1], view.kit_saturation, 0.0, Palette.DETAIL_NONE)
	return view.kit_material(parts[1])

## The kit's meshes and lists as a band's body asks for them: from the table ctx "kit" (RoomPlans.kit, shared by every
## room of a window and filled as the main thread's bodies ask; a table of its own for a room built with no window),
## so that a body on a worker thread reads a copy of the table and never NatureKit's own remembered meshes, which the
## main thread fills as it goes. A body on a worker (ctx "frozen") that asks for what its copy does not hold gets
## nothing and says so (kit_missed()): the table is filled with what it lacked and the band made again (RoomPlans.finish()).
static func kit_mesh(ctx: Dictionary, piece: String) -> Mesh:
	var kit: Dictionary = ctx["kit"]
	var key: String = "m:" + piece
	if kit.has(key):
		return kit[key]
	if bool(ctx["frozen"]):
		kit_missed(ctx, key, piece)
		return null
	var found: Mesh = NatureKit.mesh(piece)
	kit[key] = found
	return found

static func kit_hedge(ctx: Dictionary, piece: String) -> Mesh:
	var kit: Dictionary = ctx["kit"]
	var key: String = "h:" + piece
	if kit.has(key):
		return kit[key]
	if bool(ctx["frozen"]):
		kit_missed(ctx, key, piece)
		return null
	var found: Mesh = NatureKit.hedge_mesh(piece)
	kit[key] = found
	return found

static func kit_present(ctx: Dictionary, pieces: Array[String]) -> Array[String]:
	var kit: Dictionary = ctx["kit"]
	var key: String = "p:%d" % pieces.hash()
	if kit.has(key):
		return kit[key]
	if bool(ctx["frozen"]):
		kit_missed(ctx, key, pieces)
		return NONE_PRESENT
	var found: Array[String] = NatureKit.present(pieces)
	kit[key] = found
	return found

static func kit_pool(ctx: Dictionary, name: String) -> Array[String]:
	var kit: Dictionary = ctx["kit"]
	var key: String = "o:" + name
	if kit.has(key):
		return kit[key]
	if bool(ctx["frozen"]):
		kit_missed(ctx, key, name)
		return NONE_PRESENT
	var found: Array[String] = NatureKit.pool(name)
	kit[key] = found
	return found

const NONE_PRESENT: Array[String] = []

## A body on a worker asked its copy of the kit's table for `key` and it was not there: said in ctx "out" ("missed",
## and what was asked under "missing": key to the piece, the list or the pool's name), for kit_fill().
static func kit_missed(ctx: Dictionary, key: String, asked: Variant) -> void:
	var out: Dictionary = ctx["out"]
	out["missed"] = true
	if not out.has("missing"):
		out["missing"] = {}
	(out["missing"] as Dictionary)[key] = asked

## Puts into the kit's table what a body on a worker missed (kit_missed()), from NatureKit. Main thread.
static func kit_fill(kit: Dictionary, missing: Dictionary) -> void:
	for key: String in missing:
		if kit.has(key):
			continue
		match key.left(2):
			"m:":
				kit[key] = NatureKit.mesh(str(missing[key]))
			"h:":
				kit[key] = NatureKit.hedge_mesh(str(missing[key]))
			"p:":
				var pieces: Array[String] = []
				pieces.assign(missing[key])
				kit[key] = NatureKit.present(pieces)
			"o:":
				kit[key] = NatureKit.pool(str(missing[key]))

## A tree a band's body laid (band_add()), as the kit's while the kit-trees trial is on (`looks`, NatureKit.trial_looks();
## the user, 2026-10-21: every tree swapped, not only the woods' own -- in Fangorn, 20700, the bands' classic cones and
## crowns stood beside the woods' kit trees): the kit's tree of its look (NatureKit.trial_swap()), one for each classic
## kind on a band, so the band's batches are as many as before; a conifer or fir too (as a kit broadleaf). Swapped here, after the body, so GDScript's body and the C++ one (BandBodies) stay
## the same bit for bit. It stands where the classic tree stood, on the same foot and turned the same way, as tall, or
## lower where its crown would be over KIT_TREE_WIDER as wide as the classic one's; in its own colours (no hedge's leaf
## colour hides a kit tree's trunk). `add` itself where nothing swaps.
static func band_kit_tree(ctx: Dictionary, looks: Dictionary, add: Array) -> Array:
	var piece: String = add[0]
	var look: String = NatureKit.classic_look(piece)
	var found: Array = looks.get(look, [])
	if found.is_empty():
		return add
	var kit: String = str(found[posmod((str(ctx["key"]) + ":" + piece).hash(), found.size())])
	var mesh: Mesh = NatureKit.mesh(kit)
	var own: Mesh = add[2]
	if mesh == null or own == null:
		return add
	var placement: Transform3D = add[4]
	var was: AABB = own.get_aabb()
	var bounds: AABB = mesh.get_aabb()
	var foot: Vector3 = placement * Vector3(was.get_center().x, was.position.y, was.get_center().z)
	var tall: float = (placement.basis * Vector3(0.0, was.size.y, 0.0)).length()
	var wide: float = maxf((placement.basis * Vector3(was.size.x, 0.0, 0.0)).length(), (placement.basis * Vector3(0.0, 0.0, was.size.z)).length())
	var scale: float = minf(tall / maxf(bounds.size.y, 0.001), wide * KIT_TREE_WIDER / maxf(maxf(bounds.size.x, bounds.size.z), 0.001))
	var basis: Basis = placement.basis.orthonormalized().scaled_local(Vector3.ONE * scale)
	var origin: Vector3 = foot - basis * Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z)
	return [kit, add[1], mesh, null, Transform3D(basis, origin), add[5]]

## A band's batches into the side's wall group (build_band()), from the pieces its body laid (ctx "out"."adds"): one
## batch a piece, role, material and whether it casts a shadow, in the order each first came. `at`: where among the wall
## group's children the batches go, for a band whose body was made after the rest of the side was built
## (RoomPlans.finish()); -1 at the end, where a band built at once puts them. Main thread.
static func band_flush(view: MapRoomView, surface: Node3D, ctx: Dictionary, at: int = -1) -> void:
	var batches: Dictionary = {}
	var looks: Dictionary = NatureKit.trial_looks()
	for add: Array in (ctx["out"] as Dictionary)["adds"]:
		if not looks.is_empty() and str(add[1]) in BAND_TREE_ROLES:
			add = band_kit_tree(ctx, looks, add)
		var material: Material = band_material(view, add[3])
		var key: String = "%s|%s|%d|%s" % [add[0], add[1], material.get_instance_id() if material != null else 0, add[5]]
		if not batches.has(key):
			var placed: Array[Transform3D] = []
			# A tree in its own colours, trunk and leaves: the room's copy of its mesh (TerrainDressing.toned_mesh()).
			batches[key] = {"piece": add[0], "role": add[1], "mesh": add[2] if material != null else TerrainDressing.toned_mesh(view, add[2]),
				"material": material, "shadow": add[5], "placements": placed}
		(batches[key]["placements"] as Array[Transform3D]).append(add[4])
	var count: int = 0
	for name: String in batches:
		var entry: Dictionary = batches[name]
		var placements: Array[Transform3D] = entry["placements"]
		var instances := MultiMesh.new()
		instances.transform_format = MultiMesh.TRANSFORM_3D
		instances.mesh = entry["mesh"]
		instances.instance_count = placements.size()
		for i: int in range(placements.size()):
			instances.set_instance_transform(i, placements[i])
		var batch := MultiMeshInstance3D.new()
		batch.name = "Band%d_%s" % [count, entry["piece"]]
		count += 1
		batch.multimesh = instances
		var material: Material = entry["material"]
		if material != null:
			batch.material_override = material
			batch.set_meta("opaque_material", material)
		else:
			# A tree in its own colours, trunk and leaves (TerrainDressing.toned_mesh()): hidden while the side fades.
			batch.set_meta("fade_hides", true)
		batch.set_meta("band", ctx["kind"])
		# The finer kind it is drawn as (TODO Y.10), "" for its kind's own band.
		batch.set_meta("style", ctx.get("style", ""))
		batch.set_meta("role", entry["role"])
		batch.set_meta("kit_piece", entry["piece"])
		BatchPoses.keep(batch, placements)
		# Which edge's band it is, for tests/band_line_smoke.gd: its side in the frame of the side being built and the
		# edge's key, the same in both rooms.
		batch.set_meta("band_side", ctx["side"])
		batch.set_meta("band_key", ctx["key"])
		batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if bool(entry["shadow"]) \
			else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if str(entry["role"]) in BAND_TREE_ROLES:
			NatureKit.cast_tree_shadow(batch)
		surface.add_child(batch)
		if at >= 0:
			surface.move_child(batch, at + count - 1)
	# The strips a body laid as ground of their own (a bank's mound, SideKindBands.bank()): a mesh each, made here on the
	# main thread from the arrays the body worked out, casting no shadow (it is ground, as low as the floor's own relief).
	for strip: Dictionary in (ctx["out"] as Dictionary).get("strips", []):
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var points: PackedVector3Array = strip["points"]
		var colours: PackedColorArray = strip["colours"]
		for i: int in range(points.size()):
			tool.set_color(colours[i])
			tool.add_vertex(points[i])
		for index: int in strip["indices"]:
			tool.add_index(index)
		tool.generate_normals()
		var shown := MeshInstance3D.new()
		# Named as ground (the ground audit's piece_class() passes it over): it is no vertical boundary piece.
		shown.name = "Terrain_band_%s%d" % [strip["role"], count]
		count += 1
		shown.mesh = tool.commit()
		var material: Material = band_material(view, strip["material"])
		shown.material_override = material
		shown.set_meta("opaque_material", material)
		shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shown.set_meta("band", ctx["kind"])
		shown.set_meta("style", ctx.get("style", ""))
		shown.set_meta("role", strip["role"])
		shown.set_meta("kit_piece", "")
		# Its ridge, a placement a unit or so apart along it, for tests/side_kinds_smoke.gd's measure of its line.
		BatchPoses.keep(shown, strip["ridge"])
		shown.set_meta("band_side", ctx["side"])
		shown.set_meta("band_key", ctx["key"])
		surface.add_child(shown)
		if at >= 0:
			surface.move_child(shown, at + count - 1)
