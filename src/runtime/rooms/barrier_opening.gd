class_name BarrierOpening
extends RefCounted
const LapSpy_barrier_opening = preload("res://tools/lap_spy.gd")

const BUILT: Array[String] = ["gate", "gateway", "stile", "cleft", "ford"]
const NATURAL: Array[String] = ["cleft", "ford"]
const FLANK_ROOM: float = 1.7
const FLANK_RISE: float = 0.4
const OFF_LINE: float = 1.1
const STEP_HIGH: float = 0.35


const ROAD_MARGIN: float = 0.3
static func clear(key: String, road: float = 0.0) -> Vector2:
	LapSpy_barrier_opening.lap("barrier_opening:14")
	var gap: Vector2 = GrowthBarrier.exit_gap(key)
	LapSpy_barrier_opening.lap("barrier_opening:15")
	var half: float = maxf(gap.y, road * 0.5 + ROAD_MARGIN)
	LapSpy_barrier_opening.lap("barrier_opening:16")
	return Vector2(-half, half)

static func road_on(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int) -> float:
	LapSpy_barrier_opening.lap("barrier_opening:19")
	if catalogue == null or overlay == null or not catalogue.room_table.has(id):
		LapSpy_barrier_opening.lap("barrier_opening:20")
		return 0.0
	LapSpy_barrier_opening.lap("barrier_opening:21")
	var widths: Color = catalogue.layout.room_rows.tile_ground(id)[2]
	LapSpy_barrier_opening.lap("barrier_opening:22")
	var width: float = widths[side]
	LapSpy_barrier_opening.lap("barrier_opening:23")
	return width if width > 0.0 else 0.0

const SCREEN_ROOM: float = 0.8
static func run_gap(kind: String, key: String, fallback: float, road: float = 0.0) -> float:
	LapSpy_barrier_opening.lap("barrier_opening:27")
	if kind == "hidden":
		LapSpy_barrier_opening.lap("barrier_opening:28")
		return clear(key, road).y + SCREEN_ROOM
	LapSpy_barrier_opening.lap("barrier_opening:29")
	if not kind in BUILT and kind != "arch":
		LapSpy_barrier_opening.lap("barrier_opening:30")
		return fallback
	LapSpy_barrier_opening.lap("barrier_opening:31")
	return clear(key, road).y + FLANK_ROOM

static func plan(kind: String, key: String, run_tall: float, road: float = 0.0) -> Array[Dictionary]:
	LapSpy_barrier_opening.lap("barrier_opening:34")
	var out: Array[Dictionary] = []
	LapSpy_barrier_opening.lap("barrier_opening:35")
	if not kind in BUILT:
		LapSpy_barrier_opening.lap("barrier_opening:36")
		return out
	LapSpy_barrier_opening.lap("barrier_opening:37")
	var rng := RandomNumberGenerator.new()
	LapSpy_barrier_opening.lap("barrier_opening:38")
	rng.seed = (key + ":opening:" + kind).hash()
	LapSpy_barrier_opening.lap("barrier_opening:39")
	var way: Vector2 = clear(key, road)
	LapSpy_barrier_opening.lap("barrier_opening:40")
	var flank: float = run_tall + FLANK_RISE
	LapSpy_barrier_opening.lap("barrier_opening:41")
	match kind:
		"gate":
			LapSpy_barrier_opening.lap("barrier_opening:43")
			var at: float = rng.randf_range(1.8, 2.3)
			LapSpy_barrier_opening.lap("barrier_opening:44")
			for s: float in [-1.0, 1.0]:
				LapSpy_barrier_opening.lap("barrier_opening:45")
				out.append(_piece("post", "post", s * (way.y + 0.13), at, flank + rng.randf_range(0.1, 0.3), 0.0, Vector2.ZERO))
				LapSpy_barrier_opening.lap("barrier_opening:46")
				out.append(_piece("bush_large", "flank", s * (way.y + rng.randf_range(0.9, 1.3)), at + rng.randf_range(-0.3, 0.4),
					flank + rng.randf_range(0.0, 0.4), rng.randf_range(0.0, TAU), Vector2.ZERO))
			LapSpy_barrier_opening.lap("barrier_opening:48")
			out.append(_piece("gate", "leaf", way.y, at, 1.3, rng.randf_range(0.95, 1.35), Vector2.ZERO))
		"gateway":
			LapSpy_barrier_opening.lap("barrier_opening:50")
			var at: float = rng.randf_range(1.6, 2.1)
			LapSpy_barrier_opening.lap("barrier_opening:51")
			for s: float in [-1.0, 1.0]:
				LapSpy_barrier_opening.lap("barrier_opening:52")
				out.append(_piece("post", "post", s * (way.y + 0.15), at, flank + rng.randf_range(0.2, 0.45), 0.0,
					Vector2(rng.randf_range(-0.03, 0.03), rng.randf_range(-0.03, 0.03))))
				LapSpy_barrier_opening.lap("barrier_opening:54")
				var stone := _piece("rock_flat", "scree", s * (way.y + 0.15 + rng.randf_range(0.05, 0.35)), at + rng.randf_range(0.3, 0.6),
					rng.randf_range(0.2, 0.3), rng.randf_range(0.0, TAU), Vector2.ZERO)
				LapSpy_barrier_opening.lap("barrier_opening:56")
				stone["flat"] = true
				LapSpy_barrier_opening.lap("barrier_opening:57")
				out.append(stone)
		"stile":
			LapSpy_barrier_opening.lap("barrier_opening:59")
			var at: float = rng.randf_range(1.7, 2.2)
			LapSpy_barrier_opening.lap("barrier_opening:60")
			for s: float in [-1.0, 1.0]:
				LapSpy_barrier_opening.lap("barrier_opening:61")
				out.append(_piece("rock_tall", "flank", s * (way.y + 0.35), at + rng.randf_range(-0.15, 0.15), flank + rng.randf_range(0.3, 0.7),
					rng.randf_range(0.0, TAU), Vector2(s * rng.randf_range(0.02, 0.07), rng.randf_range(-0.04, 0.04))))
			LapSpy_barrier_opening.lap("barrier_opening:63")
			var step := _piece("rock_flat", "step", rng.randf_range(-0.4, 0.4), at, rng.randf_range(0.22, 0.3), rng.randf_range(0.0, TAU), Vector2.ZERO)
			LapSpy_barrier_opening.lap("barrier_opening:64")
			step["flat"] = true
			LapSpy_barrier_opening.lap("barrier_opening:65")
			out.append(step)
		"cleft":
			LapSpy_barrier_opening.lap("barrier_opening:67")
			var big: float = -1.0 if rng.randf() < 0.5 else 1.0
			LapSpy_barrier_opening.lap("barrier_opening:68")
			for s: float in [-1.0, 1.0]:
				LapSpy_barrier_opening.lap("barrier_opening:69")
				var tall: float = flank + (rng.randf_range(0.9, 1.5) if s == big else rng.randf_range(0.3, 0.7))
				LapSpy_barrier_opening.lap("barrier_opening:70")
				var piece: String = "rock_tall" if s == big else ("outcrop" if rng.randf() < 0.5 else "outcrop_b")
				LapSpy_barrier_opening.lap("barrier_opening:71")
				out.append(_piece(piece, "flank", s * (way.y + rng.randf_range(0.8, 1.3)), rng.randf_range(1.6, 2.8), tall,
					rng.randf_range(0.0, TAU), Vector2(-s * rng.randf_range(0.08, 0.2), rng.randf_range(-0.08, 0.08))))
				LapSpy_barrier_opening.lap("barrier_opening:73")
				for i: int in range(rng.randi_range(2, 3)):
					LapSpy_barrier_opening.lap("barrier_opening:74")
					var stone := _piece("cobble_b" if rng.randf() < 0.5 else "rock", "scree", s * (way.y + rng.randf_range(0.1, 0.9)),
						rng.randf_range(1.2, 3.2), rng.randf_range(0.2, 0.5), rng.randf_range(0.0, TAU), Vector2.ZERO)
					LapSpy_barrier_opening.lap("barrier_opening:76")
					stone["flat"] = true
					LapSpy_barrier_opening.lap("barrier_opening:77")
					out.append(stone)
		"ford":
			LapSpy_barrier_opening.lap("barrier_opening:79")
			var count: int = rng.randi_range(4, 6)
			LapSpy_barrier_opening.lap("barrier_opening:80")
			var along: float = rng.randf_range(-0.4, 0.4)
			LapSpy_barrier_opening.lap("barrier_opening:81")
			for i: int in range(count):
				LapSpy_barrier_opening.lap("barrier_opening:82")
				along = clampf(along + rng.randf_range(-0.45, 0.45), way.x + 0.5, way.y - 0.5)
				LapSpy_barrier_opening.lap("barrier_opening:83")
				var depth: float = lerpf(4.6, OFF_LINE + 0.1, float(i) / float(count - 1)) + rng.randf_range(-0.2, 0.2)
				LapSpy_barrier_opening.lap("barrier_opening:84")
				var stone := _piece("rock_flat", "step", along, maxf(depth, OFF_LINE), rng.randf_range(0.14, 0.26), rng.randf_range(0.0, TAU),
					Vector2.ZERO)
				LapSpy_barrier_opening.lap("barrier_opening:86")
				stone["flat"] = true
				LapSpy_barrier_opening.lap("barrier_opening:87")
				out.append(stone)
			LapSpy_barrier_opening.lap("barrier_opening:88")
			for s: float in [-1.0, 1.0]:
				LapSpy_barrier_opening.lap("barrier_opening:89")
				for i: int in range(rng.randi_range(2, 3)):
					LapSpy_barrier_opening.lap("barrier_opening:90")
					out.append(_piece("reed", "reed", s * (way.y + rng.randf_range(0.3, 1.6)), rng.randf_range(OFF_LINE + 0.2, 3.0),
						rng.randf_range(0.8, 1.3), rng.randf_range(0.0, TAU), Vector2(rng.randf_range(-0.12, 0.12), rng.randf_range(-0.12, 0.12))))
	LapSpy_barrier_opening.lap("barrier_opening:92")
	return out

static func _piece(piece: String, role: String, along: float, depth: float, tall: float, yaw: float, tilt: Vector2) -> Dictionary:
	LapSpy_barrier_opening.lap("barrier_opening:95")
	return {"piece": piece, "role": role, "along": along, "in": maxf(depth, OFF_LINE), "tall": tall, "yaw": yaw, "tilt": tilt, "flat": false}

const TIMBER := RoomDoors.GATE_TIMBER

static func made_mesh(piece: String, width: float = 2.8) -> Mesh:
	LapSpy_barrier_opening.lap("barrier_opening:100")
	if piece == "post":
		LapSpy_barrier_opening.lap("barrier_opening:101")
		return ModelMeshes.of("barrier_opening:post", _post_mesh)
	LapSpy_barrier_opening.lap("barrier_opening:102")
	var key: String = "barrier_opening:%s:%.1f" % [piece, width]
	LapSpy_barrier_opening.lap("barrier_opening:103")
	return MaterialLibrary.shapes().built(key, func() -> Mesh:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_material(MaterialLibrary.standard(TIMBER))
		GpuReadback.append(tool, WayObject.gate_mesh(width, 1.2), 0, Transform3D.IDENTITY)
		tool.generate_normals()
		return GpuReadback.made(tool))

static func _post_mesh() -> Mesh:
	LapSpy_barrier_opening.lap("barrier_opening:112")
	var source: Mesh = NatureMeshes.mesh("house_gate_post")
	LapSpy_barrier_opening.lap("barrier_opening:113")
	if source == null or source.get_surface_count() == 0:
		LapSpy_barrier_opening.lap("barrier_opening:114")
		var fallback := SurfaceTool.new()
		LapSpy_barrier_opening.lap("barrier_opening:115")
		fallback.begin(Mesh.PRIMITIVE_TRIANGLES)
		LapSpy_barrier_opening.lap("barrier_opening:116")
		fallback.set_material(HouseScans.shared_for("timber"))
		LapSpy_barrier_opening.lap("barrier_opening:117")
		GpuReadback.append(fallback, BoxMesh.new(), 0, Transform3D(Basis.from_scale(Vector3(0.26, 1.0, 0.26)), Vector3(0.0, 0.5, 0.0)))
		LapSpy_barrier_opening.lap("barrier_opening:118")
		fallback.generate_normals()
		LapSpy_barrier_opening.lap("barrier_opening:119")
		return GpuReadback.made(fallback)
	LapSpy_barrier_opening.lap("barrier_opening:120")
	var box: AABB = source.get_aabb()
	LapSpy_barrier_opening.lap("barrier_opening:121")
	var sx: float = 0.26 / maxf(box.size.x, 0.001)
	LapSpy_barrier_opening.lap("barrier_opening:122")
	var sy: float = 1.0 / maxf(box.size.y, 0.001)
	LapSpy_barrier_opening.lap("barrier_opening:123")
	var sz: float = 0.26 / maxf(box.size.z, 0.001)
	LapSpy_barrier_opening.lap("barrier_opening:124")
	var xform := Transform3D(Basis.from_scale(Vector3(sx, sy, sz)), Vector3(0.0, -box.position.y * sy, 0.0))
	LapSpy_barrier_opening.lap("barrier_opening:125")
	var tool := SurfaceTool.new()
	LapSpy_barrier_opening.lap("barrier_opening:126")
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_barrier_opening.lap("barrier_opening:127")
	tool.set_material(HouseScans.shared_for("timber"))
	LapSpy_barrier_opening.lap("barrier_opening:128")
	for surface: int in range(source.get_surface_count()):
		LapSpy_barrier_opening.lap("barrier_opening:129")
		GpuReadback.append(tool, source, surface, xform)
	LapSpy_barrier_opening.lap("barrier_opening:130")
	return GpuReadback.made(tool)

const KIT_PIECES: Array[String] = ["bush_large", "rock_tall", "rock_flat", "outcrop", "outcrop_b", "cobble_b", "rock", "reed"]

static func opening_site(view: MapRoomView, site: BorderSite, kind: String) -> void:
	LapSpy_barrier_opening.lap("barrier_opening:135")
	site.opened = kind
	LapSpy_barrier_opening.lap("barrier_opening:136")
	site.road = road_on(view._catalogue, view._overlay, view.id, site.side)
	LapSpy_barrier_opening.lap("barrier_opening:137")
	site.run_tall = (site.spec["tall"] as Vector2).y if site.spec.has("tall") else 0.0
	LapSpy_barrier_opening.lap("barrier_opening:138")
	site.gap = run_gap(kind, site.key, site.gap, site.road)
	LapSpy_barrier_opening.lap("barrier_opening:139")
	if not kind in BUILT:
		LapSpy_barrier_opening.lap("barrier_opening:140")
		return
	LapSpy_barrier_opening.lap("barrier_opening:141")
	var way: Vector2 = clear(site.key, site.road)
	LapSpy_barrier_opening.lap("barrier_opening:142")
	site.meshes["opening:post"] = made_mesh("post")
	LapSpy_barrier_opening.lap("barrier_opening:143")
	site.meshes["opening:gate"] = made_mesh("gate", 2.0 * way.y - 0.1)
	LapSpy_barrier_opening.lap("barrier_opening:144")
	for name: String in KIT_PIECES:
		LapSpy_barrier_opening.lap("barrier_opening:145")
		if not site.meshes.has(name):
			LapSpy_barrier_opening.lap("barrier_opening:146")
			site.meshes[name] = NatureMeshes.mesh(name)
			LapSpy_barrier_opening.lap("barrier_opening:147")
			site.sizes[name] = [NatureKit.height_of(name), NatureMeshes.drawn_radius_of(name)]

static func plan_site(site: BorderSite) -> int:
	LapSpy_barrier_opening.lap("barrier_opening:150")
	var kind: String = site.opened
	LapSpy_barrier_opening.lap("barrier_opening:151")
	var plan_of: Array[Dictionary] = plan(kind, site.key, site.run_tall, site.road)
	LapSpy_barrier_opening.lap("barrier_opening:152")
	if plan_of.is_empty():
		LapSpy_barrier_opening.lap("barrier_opening:153")
		return 0
	LapSpy_barrier_opening.lap("barrier_opening:154")
	var normal: Vector3 = site.normal
	LapSpy_barrier_opening.lap("barrier_opening:155")
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	LapSpy_barrier_opening.lap("barrier_opening:156")
	var along_dir: Vector3 = tangent * (tangent.x + tangent.z)
	LapSpy_barrier_opening.lap("barrier_opening:157")
	var inward: Vector3 = -normal
	LapSpy_barrier_opening.lap("barrier_opening:158")
	var node := Node3D.new()
	LapSpy_barrier_opening.lap("barrier_opening:159")
	var stood: int = 0
	LapSpy_barrier_opening.lap("barrier_opening:160")
	for piece: Dictionary in plan_of:
		LapSpy_barrier_opening.lap("barrier_opening:161")
		var along: float = piece["along"]
		LapSpy_barrier_opening.lap("barrier_opening:162")
		if along < site.cover.x or along > site.cover.y:
			LapSpy_barrier_opening.lap("barrier_opening:163")
			continue
		LapSpy_barrier_opening.lap("barrier_opening:164")
		var name: String = piece["piece"]
		LapSpy_barrier_opening.lap("barrier_opening:165")
		var made: bool = name in ["post", "gate"]
		LapSpy_barrier_opening.lap("barrier_opening:166")
		var mesh: Mesh = site.mesh("opening:" + name if made else name)
		LapSpy_barrier_opening.lap("barrier_opening:167")
		if mesh == null:
			LapSpy_barrier_opening.lap("barrier_opening:168")
			continue
		LapSpy_barrier_opening.lap("barrier_opening:169")
		var tall: float = piece["tall"]
		LapSpy_barrier_opening.lap("barrier_opening:170")
		var tilt: Vector2 = piece["tilt"]
		LapSpy_barrier_opening.lap("barrier_opening:171")
		RoomBorders.scratch(node)
		LapSpy_barrier_opening.lap("barrier_opening:172")
		var basis := Basis.IDENTITY
		LapSpy_barrier_opening.lap("barrier_opening:173")
		if name == "gate":
			LapSpy_barrier_opening.lap("barrier_opening:174")
			var turn: float = float(piece["yaw"])
			LapSpy_barrier_opening.lap("barrier_opening:175")
			var reach: Vector3 = (-along_dir * cos(turn) + inward * sin(turn)).normalized()
			LapSpy_barrier_opening.lap("barrier_opening:176")
			var x_axis: Vector3 = -reach
			LapSpy_barrier_opening.lap("barrier_opening:177")
			basis = Basis(x_axis, Vector3.UP, x_axis.cross(Vector3.UP))
		elif made:
			LapSpy_barrier_opening.lap("barrier_opening:179")
			basis = Basis.from_scale(Vector3(1.0, tall, 1.0))
		else:
			LapSpy_barrier_opening.lap("barrier_opening:181")
			var s: float = site.scale_for(name, tall)
			LapSpy_barrier_opening.lap("barrier_opening:182")
			basis = Basis(Vector3.UP.cross(along_dir), tilt.x) * Basis(Vector3.UP.cross(inward), tilt.y) \
				* Basis(Vector3.UP, float(piece["yaw"])) * Basis.from_scale(Vector3.ONE * s)
		LapSpy_barrier_opening.lap("barrier_opening:184")
		node.basis = basis
		LapSpy_barrier_opening.lap("barrier_opening:185")
		node.position = site.line + along_dir * along + inward * float(piece["in"])
		LapSpy_barrier_opening.lap("barrier_opening:186")
		var radius: float = 0.3 if made else site.radius_of(name) * site.scale_for(name, tall)
		LapSpy_barrier_opening.lap("barrier_opening:187")
		if site.in_kept_clear(node.position, radius + RoomBorders.ACCENT_CLEAR) or RoomBorders.on_a_face(site.ground, node.position):
			LapSpy_barrier_opening.lap("barrier_opening:188")
			continue
		LapSpy_barrier_opening.lap("barrier_opening:189")
		var role: String = piece["role"]
		LapSpy_barrier_opening.lap("barrier_opening:190")
		var sink: float = -0.2 if made else (-0.3 * tall if bool(piece["flat"]) else -0.15 * tall)
		LapSpy_barrier_opening.lap("barrier_opening:191")
		var where: Placement.Spot = Placement.spot(site.ground, Vector2.INF, sink)
		LapSpy_barrier_opening.lap("barrier_opening:192")
		where.lean = role in ["scree", "step", "reed"]
		LapSpy_barrier_opening.lap("barrier_opening:193")
		Placement.place(node, where, Placement.Footing.SLOPE)
		LapSpy_barrier_opening.lap("barrier_opening:194")
		var rock: bool = role in ["flank", "scree"] and kind in ["cleft", "stile"]
		LapSpy_barrier_opening.lap("barrier_opening:195")
		var tone: Color = RoomBorders.bank_tone_of(site.wet, site.key, stood) if kind in ["cleft", "stile"] and not made else Color.WHITE
		LapSpy_barrier_opening.lap("barrier_opening:196")
		RoomBorders._lay(site, node, mesh, RoomBorders.WHITE_SHADE if made else int(absi(site.key.hash()) + stood) % site.shades,
			tone, "opening_" + kind, false, rock)
		LapSpy_barrier_opening.lap("barrier_opening:198")
		stood += 1
	LapSpy_barrier_opening.lap("barrier_opening:199")
	node.free()
	LapSpy_barrier_opening.lap("barrier_opening:200")
	return stood
