class_name NatureMeshes
extends NatureKit

static func cached(piece: String) -> bool:
	return ModelMeshes.has(MESH_KEY + piece)

static func mesh(piece: String) -> Mesh:
	var found: Mesh = ModelMeshes.found(MESH_KEY + piece)
	if found != null:
		return found
	var path: String = path_of(piece)
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	return ModelMeshes.of(MESH_KEY + piece, _make_mesh.bind(piece, path))

static func _make_mesh(piece: String, path: String) -> Mesh:
	var barrier: bool = barrier_piece(piece)
	var load_label: StringName = &"kit.load.barrier" if barrier else &"kit.load"
	var mesh_label: StringName = &"kit.mesh.barrier" if barrier else &"kit.mesh"
	var scene: PackedScene = KitLoad.scene(path, load_label)
	FrameBudget.begin(mesh_label, path)
	var bytes: int = GpuReadback.gpu_bytes()
	var found: Mesh = from_scene(scene, making_entry(piece))
	GpuReadback.charge(mesh_label, GpuReadback.gpu_bytes() - bytes)
	FrameBudget.end(mesh_label)
	return found

static func forget_made() -> void:
	ModelMeshes.forget(MADE_KEY)

static func follow_kit(kit: String) -> void:
	ModelMeshes.follow(MADE_KEY, kit)

static func from_scene(scene: PackedScene, entry: Dictionary, lod_scenes: Dictionary = {}) -> Mesh:
	if scene == null:
		return null
	var node: Node3D = scene.instantiate()
	var found: Mesh = null
	if str(entry.get("pack", "")) == "emaceart":
		for child: Node in node.find_children("*_" + TownKit.DETAIL, "MeshInstance3D", true, false):
			found = (child as MeshInstance3D).mesh
			break
	else:
		found = merged_mesh(GemLeaves.body_of(node, entry))
	node.free()
	if found != null and bool(entry.get("centre", false)): found = centred(found)
	if found != null and bool(entry.get("rock", false)): found = as_rock(found, str(entry.get("pack", "")), float(entry.get("tone", 1.0)))
	if found != null and KitLoad.is_stand_in(scene):
		return found
	if found != null and entry.has("lod"):
		found = bush_mesh(found, entry, lod_scenes)
	elif found != null:
		found = KitDarken.of(found, entry)
	return FarTree.with_far(found) if found != null and FarTree.wanted(entry) else found

const BUSH_LOD_ERROR: float = 0.012
const BUSH_FORM: String = "bush_form"
const BUSH_LEAF_PATCHES: Array[Vector2] = [Vector2(0.06, 0.008), Vector2(0.29, 0.009), Vector2(0.37, 0.008),
	Vector2(0.45, 0.011), Vector2(0.66, 0.008), Vector2(0.74, 0.010), Vector2(0.82, 0.012)]

static func making_entry(piece: String) -> Dictionary:
	var entry: Dictionary = entry_of(piece)
	if not entry.has("lod"):
		return entry
	entry = entry.duplicate()
	entry["light"] = GraphicsSettings.live_barrier_detail() == "light"
	return entry

const FAR: StringName = &"far_copy"
static func bush_mesh(full: Mesh, entry: Dictionary, lod_scenes: Dictionary = {}) -> Mesh:
	var form: Dictionary = entry.get(BUSH_FORM, {})
	var material := full.surface_get_material(0) as StandardMaterial3D
	if material != null and (entry.has("albedo") or entry.has("saturation") or entry.has("gain") or not form.is_empty()):
		material = material.duplicate() as StandardMaterial3D
		material.albedo_color *= Color(str(entry.get("albedo", "ffffff"))) * float(entry.get("gain", 1.0))
		if entry.has("saturation"):
			material.set_meta(Palette.SATURATION_META, float(entry["saturation"]))
		if not form.is_empty():
			material.roughness = 1.0
			material.vertex_color_use_as_albedo = true
	var lod_path: String = str(entry["lod"])
	var far_path: String = lod_path.replace("_Lod.", "_Far.")
	var reduced: Mesh = geometry_of_scene(lod_scenes.get(lod_path) as PackedScene) if lod_scenes.has(lod_path) else geometry_of(lod_path)
	var far: Mesh = geometry_of_scene(lod_scenes.get(far_path) as PackedScene) if lod_scenes.has(far_path) else geometry_of(far_path)
	if not form.is_empty():
		return shaped_bush_mesh(full, reduced, far, entry, form, material)
	var levels: Array[Mesh] = []
	var base: Mesh = full
	if reduced != null and (bool(entry.get("reduced", false)) or bool(entry.get("light", false))):
		base = reduced
	elif reduced != null:
		levels.append(reduced)
	if far != null:
		levels.append(far)
	var result: ArrayMesh = with_lod(base, levels, material, 1 if base == full else 2)
	if far != null:
		var alone := ArrayMesh.new()
		GpuReadback.add_surface(alone, Mesh.PRIMITIVE_TRIANGLES, GpuReadback.arrays(far, 0))
		alone.surface_set_material(0, material)
		result.set_meta(FAR, alone)
	return result

static func shaped_bush_mesh(full: Mesh, reduced: Mesh, far: Mesh, entry: Dictionary, form: Dictionary,
		material: StandardMaterial3D) -> ArrayMesh:
	var frame: AABB = full.get_aabb()
	var textured: bool = material != null and material.albedo_texture != null
	var use_full: bool = reduced == null or not (bool(entry.get("reduced", false)) or bool(entry.get("light", false)))
	var full_arrays: Array = []
	if use_full:
		full_arrays = shaped_bush_arrays(GpuReadback.arrays(full, 0), form, frame, textured)
	var reduced_arrays: Array = []
	var reduced_height: float = 0.0
	if reduced != null:
		reduced_height = reduced.get_aabb().size.y
		reduced_arrays = shaped_bush_arrays(GpuReadback.arrays(reduced, 0), form, frame, false)
	var far_arrays: Array = []
	if far != null:
		far_arrays = shaped_bush_arrays(GpuReadback.arrays(far, 0), form, frame, false)
	var levels: Array = []
	var base: Array = full_arrays
	var step: int = 1
	var height: float = frame.size.y
	if not reduced_arrays.is_empty() and not use_full:
		base = reduced_arrays
		step = 2
		height = reduced_height
	elif not reduced_arrays.is_empty():
		levels.append(reduced_arrays)
	if not far_arrays.is_empty():
		levels.append(far_arrays)
	var result: ArrayMesh = with_lod_arrays(base, levels, material, step, height)
	if not far_arrays.is_empty():
		var alone := ArrayMesh.new()
		GpuReadback.add_surface(alone, Mesh.PRIMITIVE_TRIANGLES, far_arrays)
		alone.surface_set_material(0, material)
		result.set_meta(FAR, alone)
	return result

static func shaped_bush_arrays(arrays: Array, form: Dictionary, frame: AABB, with_leaves: bool) -> Array:
	var result: Array = arrays.duplicate(true)
	result[Mesh.ARRAY_TEX_UV2] = null
	var points: PackedVector3Array = result[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = result[Mesh.ARRAY_NORMAL] if result[Mesh.ARRAY_NORMAL] is PackedVector3Array else PackedVector3Array()
	if normals.size() != points.size():
		normals = filled(null, Mesh.ARRAY_NORMAL, points.size())
	var tangents: PackedFloat32Array = result[Mesh.ARRAY_TANGENT] if result[Mesh.ARRAY_TANGENT] is PackedFloat32Array else PackedFloat32Array()
	if tangents.size() != points.size() * 4:
		tangents = filled(null, Mesh.ARRAY_TANGENT, points.size())
	var uvs: PackedVector2Array = result[Mesh.ARRAY_TEX_UV] if result[Mesh.ARRAY_TEX_UV] is PackedVector2Array else PackedVector2Array()
	if uvs.size() != points.size():
		uvs = filled(null, Mesh.ARRAY_TEX_UV, points.size())
	var colours := PackedColorArray()
	colours.resize(points.size())
	var order: PackedInt32Array = result[Mesh.ARRAY_INDEX] if result[Mesh.ARRAY_INDEX] is PackedInt32Array \
		else PackedInt32Array(range(points.size()))
	var base_y: float = frame.position.y
	var height: float = maxf(frame.size.y, 0.0001)
	var centre := Vector2(frame.position.x + frame.size.x * 0.5, frame.position.z + frame.size.z * 0.5)
	var rx: float = maxf(frame.size.x * 0.5, 0.0001)
	var rz: float = maxf(frame.size.z * 0.5, 0.0001)
	var turn: float = float(form.get("turn", 0.0))
	var lobes: int = maxi(int(form.get("lobes", 4)), 1)
	var ridges: int = maxi(int(form.get("ridges", lobes + 2)), 2)
	var swell: float = float(form.get("swell", 0.08))
	var ripple: float = float(form.get("ripple", 0.03))
	var lift: float = float(form.get("lift", 0.05))
	var lean: float = float(form.get("lean", 0.04))
	var side: float = float(form.get("side", 0.0))
	var drift_dir := Vector2(cos(side), sin(side))
	var core_count: int = points.size()
	for i: int in range(core_count):
		var p: Vector3 = points[i]
		var rel := Vector2(p.x - centre.x, p.z - centre.y)
		var u := Vector2(rel.x / rx, rel.y / rz)
		var angle: float = atan2(u.y, u.x)
		var raw_h: float = (p.y - base_y) / height
		var h: float = clampf(raw_h, 0.0, 1.0)
		var main: float = cos(float(lobes) * angle + turn)
		var fine: float = cos(float(ridges) * angle + turn * 1.7 + 0.6)
		var ground: float = smoothstep(0.05, 0.42, h)
		var radial: float = 1.0 + (swell * main + ripple * fine) * ground
		var crown: float = smoothstep(0.10, 0.82, h)
		var vertical: float = 1.0 + lift * (0.55 + 0.45 * (0.65 * cos(float(lobes) * angle + turn + 0.9) + 0.35 * fine)) * crown
		var drift := drift_dir * lean * smoothstep(0.08, 0.78, h) * (0.65 + 0.35 * main)
		var moved: Vector2 = u * radial + drift
		points[i] = Vector3(centre.x + moved.x * rx, base_y + raw_h * height * vertical, centre.y + moved.y * rz)
		var n: Vector3 = normals[i]
		var adjusted := Vector3(n.x / radial, n.y / maxf(vertical, 0.5), n.z / radial)
		normals[i] = adjusted.normalized() if adjusted.length_squared() > 1e-12 else n.normalized()
		var t := Vector3(tangents[i * 4] * radial, tangents[i * 4 + 1] * vertical, tangents[i * 4 + 2] * radial)
		t -= normals[i] * t.dot(normals[i])
		t = t.normalized() if t.length_squared() > 1e-12 else Vector3.RIGHT
		tangents[i * 4] = t.x
		tangents[i * 4 + 1] = t.y
		tangents[i * 4 + 2] = t.z
		colours[i] = bush_colour(h, angle, form)
	result[Mesh.ARRAY_VERTEX] = points
	result[Mesh.ARRAY_NORMAL] = normals
	result[Mesh.ARRAY_TANGENT] = tangents
	result[Mesh.ARRAY_TEX_UV] = uvs
	result[Mesh.ARRAY_COLOR] = colours
	result[Mesh.ARRAY_INDEX] = order
	if with_leaves:
		result = add_bush_sprays(result, form, frame, core_count)
	return result

static func bush_colour(h: float, angle: float, form: Dictionary) -> Color:
	var turn: float = float(form.get("turn", 0.0))
	var patch: float = 0.5 + 0.5 * sin(angle * 3.0 + turn * 1.3 + h * 5.5 + sin(angle * 2.0 - turn) * 0.8)
	var shade: float = 0.88 + 0.12 * patch
	var low := Color(0.68, 0.76, 0.64)
	var high := Color(1.0, 0.95, 0.74)
	var c: Color = low.lerp(high, smoothstep(0.04, 0.94, h))
	return Color(c.r * shade, c.g * shade, c.b * shade, 1.0)

static func bush_wave(value: float) -> float:
	return fposmod(sin(value * 12.9898 + 4.1414) * 43758.5453, 1.0)

static func add_bush_sprays(result: Array, form: Dictionary, frame: AABB, core_count: int) -> Array:
	var points: PackedVector3Array = result[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = result[Mesh.ARRAY_NORMAL]
	var tangents: PackedFloat32Array = result[Mesh.ARRAY_TANGENT]
	var uvs: PackedVector2Array = result[Mesh.ARRAY_TEX_UV]
	var colours: PackedColorArray = result[Mesh.ARRAY_COLOR]
	var order: PackedInt32Array = result[Mesh.ARRAY_INDEX]
	var base_y: float = frame.position.y
	var height: float = maxf(frame.size.y, 0.0001)
	var centre := Vector2(frame.position.x + frame.size.x * 0.5, frame.position.z + frame.size.z * 0.5)
	var rx: float = maxf(frame.size.x * 0.5, 0.0001)
	var rz: float = maxf(frame.size.z * 0.5, 0.0001)
	var seed: int = int(form.get("seed", 1))
	var turn: float = float(form.get("turn", 0.0))
	var sprays: int = maxi(int(form.get("sprays", 0)), 0)
	var per_spray: int = maxi(int(form.get("leaves", 0)), 0)
	if sprays <= 0 or per_spray <= 0:
		return result
	var sectors: int = maxi((sprays + 1) / 2, 1)
	var sector_dirs := PackedVector2Array()
	var sector_targets := PackedFloat32Array()
	sector_dirs.resize(sectors)
	sector_targets.resize(sectors)
	for sector: int in range(sectors):
		var sector_angle: float = turn + TAU * (float(sector) + 0.5) / float(sectors)
		sector_dirs[sector] = Vector2(cos(sector_angle), sin(sector_angle))
		sector_targets[sector] = 0.45 + 0.13 * bush_wave(float(sector) * 1.3 + float(seed) * 2.0)
	var best_upper := PackedFloat32Array()
	var best_side := PackedFloat32Array()
	best_upper.resize(sectors)
	best_side.resize(sectors)
	best_upper.fill(-INF)
	best_side.fill(-INF)
	var anchor_upper := PackedInt32Array()
	var anchor_side := PackedInt32Array()
	anchor_upper.resize(sectors)
	anchor_side.resize(sectors)
	anchor_upper.fill(-1)
	anchor_side.fill(-1)
	for i: int in range(core_count):
		var p: Vector3 = points[i]
		var rel := Vector2(p.x - centre.x, p.z - centre.y)
		var u := Vector2(rel.x / rx, rel.y / rz)
		var angle: float = atan2(u.y, u.x)
		var sector: int = int(floor(fposmod(angle - turn, TAU) / TAU * float(sectors))) % sectors
		var radius: float = maxf(u.length(), 0.0001)
		var toward: float = (u / radius).dot(sector_dirs[sector])
		var h: float = clampf((p.y - base_y) / height, 0.0, 1.0)
		var upper_score: float = toward * 0.8 + radius * 0.35 + h * 1.4
		if upper_score > best_upper[sector]:
			best_upper[sector] = upper_score
			anchor_upper[sector] = i
		var side_score: float = toward * 1.1 + radius * 0.8 - absf(h - sector_targets[sector]) * 1.2
		if side_score > best_side[sector]:
			best_side[sector] = side_score
			anchor_side[sector] = i
	for s: int in range(sprays):
		var upper: bool = s % 2 == 0
		var az: float = turn + TAU * (float(s) + 0.35 * sin(float(s) * 1.7 + float(seed))) / float(maxi(sprays, 1))
		var sector: int = (s / 2) % sectors
		var anchor_index: int = anchor_upper[sector] if upper else anchor_side[sector]
		if anchor_index < 0:
			continue
		var anchor: Vector3 = points[anchor_index]
		for l: int in range(per_spray):
			var key: int = s * 7 + l * 3 + seed
			var a: float = bush_wave(float(key) * 1.37)
			var b: float = bush_wave(float(key) * 2.11 + 9.0)
			var c: float = bush_wave(float(key) * 3.17 + 21.0)
			var spread: float = lerpf(-0.75, 0.75, a)
			var yaw: float = az + spread * (0.95 if upper else 0.70)
			var tilt: float = 0.50 + 0.65 * b if upper else 0.05 + 0.45 * b
			var length: float = height * (lerpf(0.08, 0.125, c) * 1.05 if upper else lerpf(0.085, 0.13, c))
			var dir := Vector3(cos(yaw) * cos(tilt), sin(tilt), sin(yaw) * cos(tilt)).normalized()
			var root: Vector3 = anchor - dir * (height * 0.01)
			var tip: Vector3 = root + dir * length
			var width: float = length * lerpf(0.26, 0.38, b)
			var side_axis := dir.cross(Vector3.UP).normalized()
			var flat_normal := side_axis.cross(dir).normalized()
			var roll: float = lerpf(-0.9, 0.9, bush_wave(float(key) * 4.71 + 17.0))
			var side_vec: Vector3 = (side_axis * cos(roll) + flat_normal * sin(roll)).normalized()
			var mid: Vector3 = root + dir * (length * 0.36)
			var wing_left: Vector3 = mid - side_vec * (width * 0.5)
			var wing_right: Vector3 = mid + side_vec * (width * 0.5)
			var normal_raw: Vector3 = (wing_right - root).cross(tip - root) + (tip - root).cross(wing_left - root)
			var face_normal: Vector3 = normal_raw.normalized() if normal_raw.length_squared() > 1e-16 else Vector3.UP
			var tangent: Vector3 = dir - face_normal * dir.dot(face_normal)
			tangent = tangent.normalized() if tangent.length_squared() > 1e-12 else Vector3.RIGHT
			var patch_index: int = int(bush_wave(float(key) * 4.23 + 5.0) * float(BUSH_LEAF_PATCHES.size())) % BUSH_LEAF_PATCHES.size()
			var patch: Vector2 = BUSH_LEAF_PATCHES[patch_index]
			var u0: float = patch.x
			var v0: float = patch.y
			var uw: float = 0.05
			var vh: float = 0.035
			var uv_root := Vector2(u0 + uw * 0.5, v0 + vh)
			var uv_right := Vector2(u0 + uw, v0 + vh * 0.55)
			var uv_tip := Vector2(u0 + uw * 0.5, v0)
			var uv_left := Vector2(u0, v0 + vh * 0.55)
			var root_tone: float = lerpf(0.88, 0.98, bush_wave(float(key) * 7.73 + 11.0))
			var tip_tone: float = lerpf(0.90, 1.0, bush_wave(float(key) * 6.31 + 3.0))
			var root_colour := Color(0.66 * root_tone, 0.72 * root_tone, 0.58 * root_tone)
			var tip_colour := Color(0.98 * tip_tone, 0.93 * tip_tone, 0.72 * tip_tone)
			var mid_colour: Color = root_colour.lerp(tip_colour, 0.45)
			var first: int = points.size()
			for side_index: int in range(2):
				var side_normal: Vector3 = face_normal if side_index == 0 else -face_normal
				points.append(root)
				points.append(wing_right)
				points.append(tip)
				points.append(wing_left)
				normals.append(side_normal)
				normals.append(side_normal)
				normals.append(side_normal)
				normals.append(side_normal)
				uvs.append(uv_root)
				uvs.append(uv_right)
				uvs.append(uv_tip)
				uvs.append(uv_left)
				colours.append(root_colour)
				colours.append(mid_colour)
				colours.append(tip_colour)
				colours.append(mid_colour)
				for _vertex: int in range(4):
					tangents.append_array([tangent.x, tangent.y, tangent.z, 1.0])
			order.append(first)
			order.append(first + 2)
			order.append(first + 1)
			order.append(first)
			order.append(first + 3)
			order.append(first + 2)
			order.append(first + 4)
			order.append(first + 5)
			order.append(first + 6)
			order.append(first + 4)
			order.append(first + 6)
			order.append(first + 7)
	result[Mesh.ARRAY_VERTEX] = points
	result[Mesh.ARRAY_NORMAL] = normals
	result[Mesh.ARRAY_TANGENT] = tangents
	result[Mesh.ARRAY_TEX_UV] = uvs
	result[Mesh.ARRAY_COLOR] = colours
	result[Mesh.ARRAY_INDEX] = order
	return result

static func geometry_of_scene(scene: PackedScene) -> Mesh:
	if scene == null or KitLoad.is_stand_in(scene):
		return null
	var node: Node3D = scene.instantiate()
	var found: Mesh = merged_mesh(node)
	node.free()
	return found

static func geometry_of(path: String) -> Mesh:
	if not ResourceLoader.exists(path):
		return null
	return geometry_of_scene(KitLoad.scene(path, &"kit.load"))

const LOD_ATTRIBUTES: Array[int] = [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2,
	Mesh.ARRAY_COLOR]
static func with_lod(full: Mesh, levels: Array[Mesh], material: Material, step: int = 1) -> ArrayMesh:
	var whole: Array = GpuReadback.arrays(full, 0)
	var parts: Array = []
	for level: Mesh in levels:
		parts.append(GpuReadback.arrays(level, 0))
	return with_lod_arrays(whole, parts, material, step, full.get_aabb().size.y)

static func with_lod_arrays(full: Array, levels: Array, material: Material, step: int = 1, height: float = 0.0) -> ArrayMesh:
	var whole: Array = full.duplicate(true)
	for kind: int in range(Mesh.ARRAY_MAX):
		if not kind in LOD_ATTRIBUTES and kind != Mesh.ARRAY_INDEX:
			whole[kind] = null
	var first: int = (whole[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	if whole[Mesh.ARRAY_INDEX] == null:
		whole[Mesh.ARRAY_INDEX] = PackedInt32Array(range(first))
	var lods: Dictionary = {}
	if height <= 0.0:
		var points: PackedVector3Array = whole[Mesh.ARRAY_VERTEX]
		if not points.is_empty():
			var box := AABB(points[0], Vector3.ZERO)
			for point: Vector3 in points:
				box = box.expand(point)
			height = box.size.y
	var key: float = height * BUSH_LOD_ERROR * step
	for part: Array in levels:
		var offset: int = (whole[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		var extra: int = (part[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		for kind: int in LOD_ATTRIBUTES:
			if whole[kind] != null:
				whole[kind] = whole[kind] + filled(part[kind], kind, extra)
		var coarse := PackedInt32Array()
		var theirs: PackedInt32Array = part[Mesh.ARRAY_INDEX] if part[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(extra))
		for index: int in theirs:
			coarse.append(offset + index)
		lods[key] = coarse
		key *= 3.0
	var result := ArrayMesh.new()
	GpuReadback.add_surface(result, Mesh.PRIMITIVE_TRIANGLES, whole, [], lods)
	result.surface_set_material(0, material)
	return result

static func filled(given: Variant, kind: int, count: int) -> Variant:
	if given != null:
		return given
	match kind:
		Mesh.ARRAY_TANGENT:
			var tangents := PackedFloat32Array()
			for i: int in range(count):
				tangents.append_array([1.0, 0.0, 0.0, 1.0])
			return tangents
		Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2:
			var uvs := PackedVector2Array()
			uvs.resize(count)
			return uvs
		Mesh.ARRAY_COLOR:
			var colours := PackedColorArray()
			colours.resize(count)
			colours.fill(Color.WHITE)
			return colours
	var normals := PackedVector3Array()
	normals.resize(count)
	normals.fill(Vector3.UP)
	return normals

static func adopt(meshes: Dictionary, crowns: Dictionary, clumps: Dictionary) -> int:
	var taken: int = 0
	for piece: String in meshes:
		taken += 1 if ModelMeshes.adopt(MESH_KEY + piece, meshes[piece]) else 0
	for piece: String in crowns:
		taken += 1 if ModelMeshes.adopt(CROWN_KEY + piece, crowns[piece]) else 0
	for name: String in clumps:
		taken += 1 if ModelMeshes.adopt(CLUMP_KEY + name, clumps[name]) else 0
	return taken

static func crown_cached(piece: String) -> bool:
	return ModelMeshes.has(CROWN_KEY + piece)

static func clump_cached(name: String) -> bool:
	return ModelMeshes.has(CLUMP_KEY + name)

static func barrier_piece(piece: String) -> bool:
	return piece in barrier_pieces()

static func barrier_pieces() -> Array[String]:
	var found: Array[String] = []
	var pools: Array = [BANK_ROCKS, HEDGE_PLANTS, HEDGE_CROWNS, [ModelSet.LEAF_CROWN] if has(ModelSet.LEAF_CROWN) else [], FOOT_STONES]
	for accent: String in RoomBorders.ACCENTS:
		pools.append((RoomBorders.ACCENTS[accent] as Dictionary)["pieces"])
	for name: String in HEDGE_MASSES:
		pools.append((HEDGE_MASSES[name] as Array).map(func(part: Array) -> String: return part[0]))
	for pool: Array in pools:
		for piece: Variant in pool:
			if not str(piece) in found:
				found.append(str(piece))
	return found

static func all_pieces() -> Array[String]:
	var found: Array[String] = []
	var seen: Dictionary[String, bool] = {}
	for piece: String in barrier_pieces():
		if not seen.has(piece):
			seen[piece] = true
			found.append(piece)
	for piece: Variant in PIECES.keys():
		var name: String = str(piece)
		if not seen.has(name):
			seen[name] = true
			found.append(name)
	for piece: Variant in ImportedPieces.names():
		var name: String = str(piece)
		if not seen.has(name):
			seen[name] = true
			found.append(name)
	return found

static func centred(whole: Mesh) -> Mesh:
	var bounds: AABB = whole.get_aabb()
	var shift := Vector3(-bounds.get_center().x, -bounds.position.y, -bounds.get_center().z)
	var result := ArrayMesh.new()
	for surface: int in range(whole.get_surface_count()):
		var arrays: Array = GpuReadback.arrays(whole, surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for i: int in range(vertices.size()):
			vertices[i] += shift
		arrays[Mesh.ARRAY_VERTEX] = vertices
		GpuReadback.add_surface(result, whole.surface_get_primitive_type(surface), arrays)
		result.surface_set_material(surface, whole.surface_get_material(surface))
	return result

static func as_rock(whole: Mesh, pack: String, tone: float = 1.0) -> Mesh:
	var copy: Mesh = GpuReadback.copy(whole)
	for surface: int in range(copy.get_surface_count()):
		var source := whole.surface_get_material(surface) as StandardMaterial3D
		if pack == "emaceart":
			source = TownKit.source_material()
		if source == null or source.albedo_texture == null:
			continue
		var rock := source.duplicate() as StandardMaterial3D
		rock.set_meta("detail", Palette.DETAIL_ROCK)
		rock.albedo_color = Color(rock.albedo_color * tone, rock.albedo_color.a)
		copy.surface_set_material(surface, rock)
	return copy

const TRUNK_BAND: float = 0.25
const TRUNKS: StringName = &"trunk_bands"

static func trunk_at(piece: String, height: float) -> Vector2:
	var model: Mesh = mesh(piece)
	if model == null:
		return Vector2.INF
	var band: int = maxi(0, int((height - model.get_aabb().position.y) / TRUNK_BAND))
	var kept: Dictionary = model.get_meta(TRUNKS, {})
	if kept.has(band):
		return kept[band]
	var found := Vector2.INF
	if model.get_surface_count() > 0:
		var points := PackedVector3Array()
		for surface: int in range(model.get_surface_count()):
			var arrays: Array = GpuReadback.arrays(model, surface)
			if arrays.size() > Mesh.ARRAY_VERTEX and arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array:
				points.append_array(arrays[Mesh.ARRAY_VERTEX])
		var box: AABB = model.get_aabb()
		var reach: float = maxf(box.size.x, box.size.z) * 0.12
		var middle := Vector2.INF
		for step: int in range(band + 1):
			var low: float = box.position.y + step * TRUNK_BAND
			var sum := Vector2.ZERO
			var count: int = 0
			for point: Vector3 in points:
				if point.y < low or point.y >= low + TRUNK_BAND:
					continue
				var flat := Vector2(point.x, point.z)
				if middle != Vector2.INF and flat.distance_to(middle) > reach:
					continue
				sum += flat
				count += 1
			if count > 0:
				middle = sum / float(count)
		found = middle
	kept[band] = found
	model.set_meta(TRUNKS, kept)
	return found

static func crown(piece: String) -> Mesh:
	return ModelMeshes.of(CROWN_KEY + piece, _make_crown.bind(piece))

static func _make_crown(piece: String) -> Mesh:
	var whole: Mesh = mesh(ModelSet.crown_source(piece))
	if whole == null:
		return null
	FrameBudget.begin(&"kit.mesh.barrier")
	var leaves: Mesh = NatureMeshes.crown_of_model(whole, piece)
	FrameBudget.end(&"kit.mesh.barrier")
	return leaves

static func crown_of(whole: Mesh) -> Mesh:
	for surface: int in range(whole.get_surface_count()):
		var material := whole.surface_get_material(surface) as StandardMaterial3D
		if material == null or not material.resource_name.begins_with("leafs"):
			continue
		var arrays: Array = GpuReadback.arrays(whole, surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var bounds := AABB(vertices[0], Vector3.ZERO)
		for vertex: Vector3 in vertices:
			bounds = bounds.expand(vertex)
		var shift := Vector3(-bounds.get_center().x, -bounds.position.y, -bounds.get_center().z)
		for i: int in range(vertices.size()):
			vertices[i] += shift
		arrays[Mesh.ARRAY_VERTEX] = vertices
		var leaves := ArrayMesh.new()
		GpuReadback.add_surface(leaves, whole.surface_get_primitive_type(surface), arrays)
		leaves.surface_set_material(0, material)
		return leaves
	return null

static func clump(name: String) -> Mesh:
	return ModelMeshes.of(CLUMP_KEY + name, _make_clump.bind(name))

static func _make_clump(name: String) -> Mesh:
	var parts: Array = HEDGE_MASSES.get(name, [])
	if parts.is_empty():
		return null
	var leaves: Dictionary = {}
	for part: Array in parts:
		var piece: String = part[0]
		leaves[piece] = crown(piece) if piece in HEDGE_CROWNS else mesh(piece)
	FrameBudget.begin(&"kit.mesh.barrier")
	var result: Mesh = clump_of(name, leaves)
	FrameBudget.end(&"kit.mesh.barrier")
	return result

static func clump_of(name: String, leaves_of: Dictionary) -> Mesh:
	var parts: Array = HEDGE_MASSES.get(name, [])
	if parts.is_empty():
		return null
	var base: StandardMaterial3D = null
	var far: bool = true
	for part: Array in parts:
		var leaves: Mesh = leaves_of.get(part[0])
		if leaves == null:
			return null
		var own := leaves.surface_get_material(0) as StandardMaterial3D
		if base == null or tone_light(own) > tone_light(base):
			base = own
		far = far and leaves.has_meta(FAR)
	var textured: bool = base != null and base.albedo_texture != null
	far = far and textured
	var built: Dictionary = {"vertices": PackedVector3Array(), "normals": PackedVector3Array(), "tangents": PackedFloat32Array(),
		"uvs": PackedVector2Array(), "colours": PackedColorArray()}
	var near: PackedInt32Array = PackedInt32Array()
	for part: Array in parts:
		near.append_array(add_part(built, leaves_of.get(part[0]), part, base, textured))
	var coarse := PackedInt32Array()
	if far:
		for part: Array in parts:
			coarse.append_array(add_part(built, (leaves_of.get(part[0]) as Mesh).get_meta(FAR), part, base, textured))
	var vertices: PackedVector3Array = built["vertices"]
	var bounds := AABB(vertices[0], Vector3.ZERO)
	for index: int in near:
		bounds = bounds.expand(vertices[index])
	var shift := Vector3(-bounds.get_center().x, -bounds.position.y, -bounds.get_center().z)
	for i: int in range(vertices.size()):
		vertices[i] += shift
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = built["normals"]
	arrays[Mesh.ARRAY_COLOR] = built["colours"]
	arrays[Mesh.ARRAY_INDEX] = near
	if textured:
		arrays[Mesh.ARRAY_TEX_UV] = built["uvs"]
		arrays[Mesh.ARRAY_TANGENT] = built["tangents"]
	var result := ArrayMesh.new()
	GpuReadback.add_surface(result, Mesh.PRIMITIVE_TRIANGLES, arrays, [], {bounds.size.y * BUSH_LOD_ERROR * 2.0: coarse} if far else {})
	result.surface_set_material(0, base)
	return result

static func add_part(built: Dictionary, leaves: Mesh, part: Array, base: StandardMaterial3D, textured: bool) -> PackedInt32Array:
	var arrays: Array = GpuReadback.arrays(leaves, 0)
	var place := Transform3D(Basis.from_euler(part[3]) * Basis.from_scale(part[2]), part[1])
	var turn: Basis = place.basis.inverse().transposed()
	var light: float = float(part[4])
	var tone: Color = Color(light, light, light) if textured \
		else part_tone(leaves.surface_get_material(0) as StandardMaterial3D, base, light)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var facing: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var vertices: PackedVector3Array = built["vertices"]
	var normals: PackedVector3Array = built["normals"]
	var colours: PackedColorArray = built["colours"]
	var first: int = vertices.size()
	for i: int in range(points.size()):
		vertices.append(place * points[i])
		normals.append((turn * facing[i]).normalized())
		colours.append(tone)
	built["vertices"] = vertices
	built["normals"] = normals
	built["colours"] = colours
	if textured:
		var uvs: PackedVector2Array = built["uvs"]
		uvs.append_array(filled(arrays[Mesh.ARRAY_TEX_UV], Mesh.ARRAY_TEX_UV, points.size()))
		built["uvs"] = uvs
		var tangents: PackedFloat32Array = built["tangents"]
		var along: PackedFloat32Array = filled(arrays[Mesh.ARRAY_TANGENT], Mesh.ARRAY_TANGENT, points.size())
		for i: int in range(points.size()):
			var t: Vector3 = (place.basis * Vector3(along[i * 4], along[i * 4 + 1], along[i * 4 + 2])).normalized()
			tangents.append_array([t.x, t.y, t.z, along[i * 4 + 3]])
		built["tangents"] = tangents
	var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(points.size()))
	var indices := PackedInt32Array()
	for index: int in order:
		indices.append(first + index)
	return indices

static func tone_light(material: StandardMaterial3D) -> float:
	if material == null:
		return 0.0
	if material.albedo_texture != null:
		return 1.0
	return Color(str(Palette.TONES.get(material.resource_name, "535c43"))).get_luminance()

static func part_tone(material: StandardMaterial3D, base: StandardMaterial3D, light: float) -> Color:
	var own := Color(str(Palette.TONES.get(material.resource_name if material != null else "", "535c43")))
	var theirs := Color(str(Palette.TONES.get(base.resource_name if base != null else "", "535c43")))
	return Color(clampf(own.r / maxf(theirs.r, 0.01) * light, 0.0, 1.0), clampf(own.g / maxf(theirs.g, 0.01) * light, 0.0, 1.0),
		clampf(own.b / maxf(theirs.b, 0.01) * light, 0.0, 1.0))

static func hedge_mesh(piece: String) -> Mesh:
	if HEDGE_MASSES.has(piece):
		return clump(piece)
	return crown(piece) if piece in HEDGE_CROWNS else mesh(piece)

static func merged_mesh(root: Node3D) -> Mesh:
	var parts: Array[MeshInstance3D] = []
	for child: Node in root.find_children("*", "MeshInstance3D", true, false):
		parts.append(child)
	if parts.is_empty():
		return null
	if parts.size() == 1 and relative_transform(parts[0], root).is_equal_approx(Transform3D.IDENTITY):
		return parts[0].mesh
	var merged := ArrayMesh.new()
	for part: MeshInstance3D in parts:
		var placement: Transform3D = relative_transform(part, root)
		for surface: int in range(part.mesh.get_surface_count()):
			var arrays: Array = GpuReadback.arrays(part.mesh, surface)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for i: int in range(vertices.size()):
				vertices[i] = placement * vertices[i]
			arrays[Mesh.ARRAY_VERTEX] = vertices
			if arrays[Mesh.ARRAY_NORMAL] != null:
				var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
				for i: int in range(normals.size()):
					normals[i] = (placement.basis * normals[i]).normalized()
				arrays[Mesh.ARRAY_NORMAL] = normals
			GpuReadback.add_surface(merged, part.mesh.surface_get_primitive_type(surface), arrays)
			merged.surface_set_material(merged.get_surface_count() - 1, part.mesh.surface_get_material(surface))
	return merged

static func relative_transform(node: Node3D, ancestor: Node3D) -> Transform3D:
	var result := Transform3D()
	var current: Node = node
	while current != null and current != ancestor:
		if current is Node3D:
			result = (current as Node3D).transform * result
		current = current.get_parent()
	return result

static func crown_of_model(whole: Mesh, piece: String) -> Mesh:
	var width: float = ModelSet.crown_width(piece)
	if width <= 0.0 or whole.get_surface_count() == 0:
		return NatureMeshes.crown_of(whole)
	var arrays: Array = GpuReadback.arrays(whole, 0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var box := AABB(points[0], Vector3.ZERO)
	for point: Vector3 in points:
		box = box.expand(point)
	var fit: float = width / maxf(maxf(box.size.x, box.size.z), 0.001)
	var foot := Vector3(box.get_center().x, box.position.y, box.get_center().z)
	for i: int in range(points.size()):
		points[i] = (points[i] - foot) * fit
	arrays[Mesh.ARRAY_VERTEX] = points
	var own := ArrayMesh.new()
	GpuReadback.add_surface(own, whole.surface_get_primitive_type(0), arrays)
	own.surface_set_material(0, whole.surface_get_material(0))
	return own
