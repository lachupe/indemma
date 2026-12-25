class_name BarrierOpening
extends RefCounted

const BUILT: Array[String] = ["gate", "gateway", "stile", "cleft", "ford"]
const NATURAL: Array[String] = ["cleft", "ford"]
const FLANK_ROOM: float = 1.7
const FLANK_RISE: float = 0.4
const OFF_LINE: float = 1.1
const STEP_HIGH: float = 0.35


const ROAD_MARGIN: float = 0.3
static func clear(key: String, road: float = 0.0) -> Vector2:
	var gap: Vector2 = GrowthBarrier.exit_gap(key)
	var half: float = maxf(gap.y, road * 0.5 + ROAD_MARGIN)
	return Vector2(-half, half)

static func road_on(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int) -> float:
	if catalogue == null or overlay == null or not catalogue.room_table.has(id):
		return 0.0
	var widths: Color = catalogue.layout.room_rows.tile_ground(id)[2]
	var width: float = widths[side]
	return width if width > 0.0 else 0.0

const SCREEN_ROOM: float = 0.8
static func run_gap(kind: String, key: String, fallback: float, road: float = 0.0) -> float:
	if kind == "hidden":
		return clear(key, road).y + SCREEN_ROOM
	if not kind in BUILT and kind != "arch":
		return fallback
	return clear(key, road).y + FLANK_ROOM

static func plan(kind: String, key: String, run_tall: float, road: float = 0.0) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not kind in BUILT:
		return out
	var rng := RandomNumberGenerator.new()
	rng.seed = (key + ":opening:" + kind).hash()
	var way: Vector2 = clear(key, road)
	var flank: float = run_tall + FLANK_RISE
	match kind:
		"gate":
			var at: float = rng.randf_range(1.8, 2.3)
			for s: float in [-1.0, 1.0]:
				out.append(_piece("post", "post", s * (way.y + 0.13), at, flank + rng.randf_range(0.1, 0.3), 0.0, Vector2.ZERO))
				out.append(_piece("bush_large", "flank", s * (way.y + rng.randf_range(0.9, 1.3)), at + rng.randf_range(-0.3, 0.4),
					flank + rng.randf_range(0.0, 0.4), rng.randf_range(0.0, TAU), Vector2.ZERO))
			out.append(_piece("gate", "leaf", way.y, at, 1.3, rng.randf_range(0.95, 1.35), Vector2.ZERO))
		"gateway":
			var at: float = rng.randf_range(1.6, 2.1)
			for s: float in [-1.0, 1.0]:
				out.append(_piece("post", "post", s * (way.y + 0.15), at, flank + rng.randf_range(0.2, 0.45), 0.0,
					Vector2(rng.randf_range(-0.03, 0.03), rng.randf_range(-0.03, 0.03))))
				var stone := _piece("rock_flat", "scree", s * (way.y + 0.15 + rng.randf_range(0.05, 0.35)), at + rng.randf_range(0.3, 0.6),
					rng.randf_range(0.2, 0.3), rng.randf_range(0.0, TAU), Vector2.ZERO)
				stone["flat"] = true
				out.append(stone)
		"stile":
			var at: float = rng.randf_range(1.7, 2.2)
			for s: float in [-1.0, 1.0]:
				out.append(_piece("rock_tall", "flank", s * (way.y + 0.35), at + rng.randf_range(-0.15, 0.15), flank + rng.randf_range(0.3, 0.7),
					rng.randf_range(0.0, TAU), Vector2(s * rng.randf_range(0.02, 0.07), rng.randf_range(-0.04, 0.04))))
			var step := _piece("rock_flat", "step", rng.randf_range(-0.4, 0.4), at, rng.randf_range(0.22, 0.3), rng.randf_range(0.0, TAU), Vector2.ZERO)
			step["flat"] = true
			out.append(step)
		"cleft":
			var big: float = -1.0 if rng.randf() < 0.5 else 1.0
			for s: float in [-1.0, 1.0]:
				var tall: float = flank + (rng.randf_range(0.9, 1.5) if s == big else rng.randf_range(0.3, 0.7))
				var piece: String = "rock_tall" if s == big else ("outcrop" if rng.randf() < 0.5 else "outcrop_b")
				out.append(_piece(piece, "flank", s * (way.y + rng.randf_range(0.8, 1.3)), rng.randf_range(1.6, 2.8), tall,
					rng.randf_range(0.0, TAU), Vector2(-s * rng.randf_range(0.08, 0.2), rng.randf_range(-0.08, 0.08))))
				for i: int in range(rng.randi_range(2, 3)):
					var stone := _piece("cobble_b" if rng.randf() < 0.5 else "rock", "scree", s * (way.y + rng.randf_range(0.1, 0.9)),
						rng.randf_range(1.2, 3.2), rng.randf_range(0.2, 0.5), rng.randf_range(0.0, TAU), Vector2.ZERO)
					stone["flat"] = true
					out.append(stone)
		"ford":
			var count: int = rng.randi_range(4, 6)
			var along: float = rng.randf_range(-0.4, 0.4)
			for i: int in range(count):
				along = clampf(along + rng.randf_range(-0.45, 0.45), way.x + 0.5, way.y - 0.5)
				var depth: float = lerpf(4.6, OFF_LINE + 0.1, float(i) / float(count - 1)) + rng.randf_range(-0.2, 0.2)
				var stone := _piece("rock_flat", "step", along, maxf(depth, OFF_LINE), rng.randf_range(0.14, 0.26), rng.randf_range(0.0, TAU),
					Vector2.ZERO)
				stone["flat"] = true
				out.append(stone)
			for s: float in [-1.0, 1.0]:
				for i: int in range(rng.randi_range(2, 3)):
					out.append(_piece("reed", "reed", s * (way.y + rng.randf_range(0.3, 1.6)), rng.randf_range(OFF_LINE + 0.2, 3.0),
						rng.randf_range(0.8, 1.3), rng.randf_range(0.0, TAU), Vector2(rng.randf_range(-0.12, 0.12), rng.randf_range(-0.12, 0.12))))
	return out

static func _piece(piece: String, role: String, along: float, depth: float, tall: float, yaw: float, tilt: Vector2) -> Dictionary:
	return {"piece": piece, "role": role, "along": along, "in": maxf(depth, OFF_LINE), "tall": tall, "yaw": yaw, "tilt": tilt, "flat": false}

const TIMBER := RoomDoors.GATE_TIMBER

static func made_mesh(piece: String, width: float = 2.8) -> Mesh:
	if piece == "post":
		return ModelMeshes.of("barrier_opening:post", _post_mesh)
	var key: String = "barrier_opening:%s:%.1f" % [piece, width]
	return MaterialLibrary.shapes().built(key, func() -> Mesh:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_material(MaterialLibrary.standard(TIMBER))
		GpuReadback.append(tool, WayObject.gate_mesh(width, 1.2), 0, Transform3D.IDENTITY)
		tool.generate_normals()
		return GpuReadback.made(tool))

static func _post_mesh() -> Mesh:
	var source: Mesh = NatureMeshes.mesh("house_gate_post")
	if source == null or source.get_surface_count() == 0:
		var fallback := SurfaceTool.new()
		fallback.begin(Mesh.PRIMITIVE_TRIANGLES)
		fallback.set_material(HouseScans.material_for("timber"))
		GpuReadback.append(fallback, BoxMesh.new(), 0, Transform3D(Basis.from_scale(Vector3(0.26, 1.0, 0.26)), Vector3(0.0, 0.5, 0.0)))
		fallback.generate_normals()
		return GpuReadback.made(fallback)
	var box: AABB = source.get_aabb()
	var sx: float = 0.26 / maxf(box.size.x, 0.001)
	var sy: float = 1.0 / maxf(box.size.y, 0.001)
	var sz: float = 0.26 / maxf(box.size.z, 0.001)
	var xform := Transform3D(Basis.from_scale(Vector3(sx, sy, sz)), Vector3(0.0, -box.position.y * sy, 0.0))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(HouseScans.material_for("timber"))
	for surface: int in range(source.get_surface_count()):
		GpuReadback.append(tool, source, surface, xform)
	return GpuReadback.made(tool)

const KIT_PIECES: Array[String] = ["bush_large", "rock_tall", "rock_flat", "outcrop", "outcrop_b", "cobble_b", "rock", "reed"]

static func opening_site(view: MapRoomView, site: BorderSite, kind: String) -> void:
	site.opened = kind
	site.road = road_on(view._catalogue, view._overlay, view.id, site.side)
	site.run_tall = (site.spec["tall"] as Vector2).y if site.spec.has("tall") else 0.0
	site.gap = run_gap(kind, site.key, site.gap, site.road)
	if not kind in BUILT:
		return
	var way: Vector2 = clear(site.key, site.road)
	site.meshes["opening:post"] = made_mesh("post")
	site.meshes["opening:gate"] = made_mesh("gate", 2.0 * way.y - 0.1)
	for name: String in KIT_PIECES:
		if not site.meshes.has(name):
			site.meshes[name] = NatureMeshes.mesh(name)
			site.sizes[name] = [NatureKit.height_of(name), NatureMeshes.drawn_radius_of(name)]

static func plan_site(site: BorderSite) -> int:
	var kind: String = site.opened
	var plan_of: Array[Dictionary] = plan(kind, site.key, site.run_tall, site.road)
	if plan_of.is_empty():
		return 0
	var normal: Vector3 = site.normal
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var along_dir: Vector3 = tangent * (tangent.x + tangent.z)
	var inward: Vector3 = -normal
	var node := Node3D.new()
	var stood: int = 0
	for piece: Dictionary in plan_of:
		var along: float = piece["along"]
		if along < site.cover.x or along > site.cover.y:
			continue
		var name: String = piece["piece"]
		var made: bool = name in ["post", "gate"]
		var mesh: Mesh = site.mesh("opening:" + name if made else name)
		if mesh == null:
			continue
		var tall: float = piece["tall"]
		var tilt: Vector2 = piece["tilt"]
		RoomBorders.scratch(node)
		var basis := Basis.IDENTITY
		if name == "gate":
			var turn: float = float(piece["yaw"])
			var reach: Vector3 = (-along_dir * cos(turn) + inward * sin(turn)).normalized()
			var x_axis: Vector3 = -reach
			basis = Basis(x_axis, Vector3.UP, x_axis.cross(Vector3.UP))
		elif made:
			basis = Basis.from_scale(Vector3(1.0, tall, 1.0))
		else:
			var s: float = site.scale_for(name, tall)
			basis = Basis(Vector3.UP.cross(along_dir), tilt.x) * Basis(Vector3.UP.cross(inward), tilt.y) \
				* Basis(Vector3.UP, float(piece["yaw"])) * Basis.from_scale(Vector3.ONE * s)
		node.basis = basis
		node.position = site.line + along_dir * along + inward * float(piece["in"])
		var radius: float = 0.3 if made else site.radius_of(name) * site.scale_for(name, tall)
		if site.in_kept_clear(node.position, radius + RoomBorders.ACCENT_CLEAR) or RoomBorders.on_a_face(site.ground, node.position):
			continue
		var role: String = piece["role"]
		var sink: float = -0.2 if made else (-0.3 * tall if bool(piece["flat"]) else -0.15 * tall)
		var where: Placement.Spot = Placement.spot(site.ground, Vector2.INF, sink)
		where.lean = role in ["scree", "step", "reed"]
		Placement.place(node, where, Placement.Footing.SLOPE)
		var rock: bool = role in ["flank", "scree"] and kind in ["cleft", "stile"]
		var tone: Color = RoomBorders.bank_tone_of(site.wet, site.key, stood) if kind in ["cleft", "stile"] and not made else Color.WHITE
		RoomBorders._lay(site, node, mesh, RoomBorders.WHITE_SHADE if made else int(absi(site.key.hash()) + stood) % site.shades,
			tone, "opening_" + kind, false, rock)
		stood += 1
	node.free()
	return stood
