extends RefCounted


const DEBUG_COLOURS: Dictionary[String, String] = {
	"exterior": "e3d3a8", "interior": "6f9ccc", "frame": "5a3d2b", "solid": "8c8c8c", "cutaway": "b0482e",
	"detail": "f0c020", "clear": "30e0e0", "reserve": "e040c0", "leaf": "2f8f3f", "furnishing": "c07830",
	"art": "b8a070",
}
const CLEAN_COLOURS: Dictionary[String, String] = {
	"plaster": "e8dfcc", "rubble": "9a948a", "timber": "4a3526", "plank": "6a4a30", "glass": "3a4a58", "boards": "8a6a48",
	"stone": "8f8f8a", "shingle": "6b4a3a", "ridge": "5a3a2c", "lead": "707880", "paint": "c8a040", "iron": "303030",
	"oak": "7a5a38", "earth": "6f7a5c", "rock": "5a5650", "thatch": "b09a5c", "slate": "4c5058",
}
const STREET_COLOURS: Dictionary[String, String] = {
	"lane": "8a7f6a", "alley": "7a705c", "cross": "8a7f6a", "wide": "9a8f78", "square": "a89c82", "slope": "7d7461", "narrow": "6f6655",
}
const LOT_COLOURS: Dictionary[String, String] = {
	"playable": "5f8a4f", "miniature": "7a8f3f", "instance_entrance": "3f8a8f", "placeholder": "8a5f8f",
	"walkable_outer_house": "8a7f3f", "underground_hall": "6a5a44",
}
const RING_HEIGHTS: Dictionary[String, float] = {"town_wall": 6.0, "palisade": 3.0, "castle_wall": 12.0}
const TINTED: Array[String] = ["plaster", "timber", "plank", "boards", "shingle", "oak", "thatch", "slate"]
const RING_COLOUR: String = "6a6560"
const GATE_WIDTH: float = 6.0
const SEE_THROUGH: Array[String] = ["clear", "reserve"]
const MINIATURE_SKIP: Array[String] = ["interior", "furnishing", "detail", "leaf", "clear", "reserve", "anchor"]
const ROLES: Array[String] = ["instance_entrance", "miniature", "placeholder"]
const DUMP_ARGS: Array[String] = ["-m", "tools.house_lab", "dump", "--town", "--out"]
const EXTRA: StringName = &"extra"
const GROUND_COLOUR: String = "6f7a5c"
const PICTURE_DIR: String = "res://assets/murals/%s.jpg"
const PICTURE_NODE: StringName = &"Picture"
const PICTURE_LIFT: float = 0.002


static func vec(value: Variant) -> Vector3:
	var a: Array = value as Array
	return Vector3(float(a[0]), float(a[1]), float(a[2]))


static func ensure_dump(path: String = "") -> String:
	if not path.is_empty():
		return path
	var target: String = ProjectSettings.globalize_path("user://house_lab_town.json")
	var command: String = "cd '%s' && python3 %s '%s'" % [ProjectSettings.globalize_path("res://"), " ".join(DUMP_ARGS), target]
	var output: Array = []
	if OS.execute("sh", ["-c", command], output, true) != 0:
		push_error("house lab: the town dump failed: %s" % str(output))
		return ""
	return target


static func load_dump(path: String) -> Dictionary:
	if path.is_empty() or not FileAccess.file_exists(path):
		push_error("house lab: no town dump at '%s'" % path)
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed as Dictionary if parsed is Dictionary else {}


static func door_foot(doc: Dictionary) -> Vector3:
	return vec(doc["door_foot"])


static func colour_of(role: String, kind: String, clean: bool, tint: float = 0.0) -> Color:
	var by_material: bool = clean or role == "cutaway"
	if not by_material:
		return Color(DEBUG_COLOURS.get(role, "ff00ff"))
	var base := Color(CLEAN_COLOURS.get(kind, "ff00ff"))
	if not kind in TINTED:
		return base
	return base.lightened(tint) if tint >= 0.0 else base.darkened(-tint)


static func material(role: String, kind: String, clean: bool, tint: float = 0.0) -> Material:
	var made: Material = MaterialLibrary.standard(colour_of(role, kind, clean, tint))
	return MaterialLibrary.see_through(made, 0.3) if role in SEE_THROUGH else made


static func shape(kind: String, size: Vector3, apex: float) -> Mesh:
	if kind == "cylinder" or kind == "frustum":
		var round := CylinderMesh.new()
		round.height = size.y
		round.bottom_radius = size.x / 2.0
		round.top_radius = size.x / 2.0 * (apex if kind == "frustum" else 1.0)
		round.radial_segments = 16
		return round
	if kind == "prism":
		var prism := PrismMesh.new()
		prism.size = size
		prism.left_to_right = apex
		return prism
	var box := BoxMesh.new()
	box.size = size
	return box


static var pictures: Dictionary[String, Texture2D] = {}


static func picture_texture(name: String) -> Texture2D:
	if pictures.has(name):
		return pictures[name]
	var path: String = PICTURE_DIR % name
	var texture: Texture2D = null
	if FileAccess.file_exists(path):
		var image: Image = Image.load_from_file(ProjectSettings.globalize_path(path))
		if image != null and not image.is_empty():
			image.generate_mipmaps()
			texture = ImageTexture.create_from_image(image)
	pictures[name] = texture
	return texture


static func hang_picture(panel: MeshInstance3D, p: Dictionary) -> void:
	var name: String = str(p.get("picture", ""))
	var texture: Texture2D = picture_texture(name) if name != "" else null
	if texture == null:
		return
	var size: Vector3 = vec(p["size"])
	var facing: float = signf(float(p.get("facing", 1.0)))
	var quad := QuadMesh.new()
	quad.size = Vector2(size.x, size.y)
	var face := MeshInstance3D.new()
	face.name = PICTURE_NODE
	face.mesh = quad
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = texture
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	face.material_override = paint
	face.position = Vector3(0.0, 0.0, facing * (size.z / 2.0 + PICTURE_LIFT))
	face.rotation = Vector3(0.0, 0.0 if facing > 0.0 else PI, 0.0)
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	panel.add_child(face)


static func hull(points: Array, faces: Array) -> Mesh:
	var at: Array[Vector3] = []
	var centre := Vector3.ZERO
	for p: Variant in points:
		at.append(vec(p))
		centre += vec(p)
	centre /= maxf(1.0, float(at.size()))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for entry: Variant in faces:
		var face: Array = entry as Array
		var mid := Vector3.ZERO
		for i: Variant in face:
			mid += at[int(i)]
		mid /= float(face.size())
		var first: Vector3 = at[int(face[0])]
		for k: int in range(1, face.size() - 1):
			var b: Vector3 = at[int(face[k])]
			var c: Vector3 = at[int(face[k + 1])]
			var normal: Vector3 = (b - first).cross(c - first)
			if normal.length() < 1e-9:
				continue
			normal = normal.normalized()
			var outward: bool = normal.dot(mid - centre) > 0.0
			if not outward:
				normal = -normal
			tool.set_normal(normal)
			tool.add_vertex(first)
			tool.set_normal(normal)
			tool.add_vertex(c if outward else b)
			tool.set_normal(normal)
			tool.add_vertex(b if outward else c)
	return tool.commit()


static func fill(house: Node3D, doc: Dictionary, options: Dictionary) -> AABB:
	var clean: bool = bool(options.get("clean", false))
	var roof_off: bool = bool(options.get("roof_off", false))
	var underside: bool = bool(options.get("underside", false))
	var section: bool = bool(options.get("section", false))
	var skip: Array = options.get("skip_roles", []) as Array
	var tint: float = float((doc.get("inputs", {}) as Dictionary).get("tint", 0.0))
	var bounds := AABB()
	var first: bool = true
	for entry: Variant in doc["placements"] as Array:
		var p: Dictionary = entry as Dictionary
		var role: String = str(p["role"])
		if role == "anchor" or (clean and role in SEE_THROUGH) or role in skip:
			continue
		if roof_off and str(p.get("group", "")) == "lid":
			continue
		if underside and str(p.get("group", "")) != "lid":
			continue
		var node := MeshInstance3D.new()
		node.mesh = hull(p["points"] as Array, p["faces"] as Array) if str(p["shape"]) == "hull" else shape(str(p["shape"]), vec(p["size"]), float(p.get("apex", 0.5)))
		var painted: String = str(p.get("colour", ""))
		node.material_override = MaterialLibrary.standard(Color(painted)) if painted != "" else material(role, str(p.get("material", "")), clean, tint)
		node.rotation = Vector3(deg_to_rad(float(p["pitch"])), deg_to_rad(float(p["yaw"])), deg_to_rad(float(p.get("roll", 0.0))))
		node.position = vec(p["origin"])
		hang_picture(node, p)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if role in SEE_THROUGH else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if role in SEE_THROUGH:
			node.set_meta(EXTRA, true)
		house.add_child(node)
		var box: AABB = node.transform * node.get_aabb()
		bounds = box if first else bounds.merge(box)
		first = false
	if section:
		var cut: float = bounds.get_center().z
		for child: Node in house.get_children():
			var mesh := child as MeshInstance3D
			if mesh != null and mesh.position.z > cut:
				house.remove_child(mesh)
				mesh.free()
	if not clean and not bool(options.get("bare", false)):
		for entry: Variant in doc["markers"] as Array:
			marker(house, entry as Dictionary)
		for entry: Variant in doc["sockets"] as Array:
			dot(house, vec((entry as Dictionary)["at"]), 0.35, Color("ffe000"))
	return bounds


static func marker(house: Node3D, m: Dictionary) -> void:
	var kind: String = str(m["kind"])
	if kind == "joint":
		dot(house, vec(m["at"]), 0.18, Color("101010"))
	elif kind == "pivot":
		dot(house, vec(m["at"]), 0.5, Color("ff2020"))
	elif kind == "axes":
		var at: Vector3 = vec(m["at"])
		var turn := Basis(Vector3.UP, deg_to_rad(float(m["yaw"])))
		bar(house, at, turn * Vector3.RIGHT * 2.0, Color("ff3030"))
		bar(house, at, Vector3.UP * 2.0, Color("30c030"))
		bar(house, at, turn * Vector3.BACK * 2.0, Color("3050ff"))


static func dot(house: Node3D, at: Vector3, radius: float, colour: Color) -> void:
	var node := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = radius
	ball.height = radius * 2.0
	node.mesh = ball
	node.material_override = MaterialLibrary.standard(colour)
	node.position = at
	node.set_meta(EXTRA, true)
	house.add_child(node)


static func bar(house: Node3D, at: Vector3, reach: Vector3, colour: Color) -> void:
	var node := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.12, 0.12, reach.length())
	node.mesh = box
	node.material_override = MaterialLibrary.standard(colour)
	node.set_meta(EXTRA, true)
	house.add_child(node)
	node.look_at_from_position(at + reach * 0.5, at + reach, Vector3.UP if absf(reach.normalized().y) < 0.9 else Vector3.RIGHT)


static func slab(parent: Node3D, name: String, x0: float, z0: float, x1: float, z1: float, top: float, height: float, colour: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = name
	var box := BoxMesh.new()
	box.size = Vector3(x1 - x0, height, z1 - z0)
	node.mesh = box
	node.material_override = MaterialLibrary.standard(colour)
	node.position = Vector3((x0 + x1) * 0.5, top - height * 0.5, (z0 + z1) * 0.5)
	parent.add_child(node)
	return node


static func ring_sides(ring: Dictionary) -> Array:
	var r: Array = ring["rect"] as Array
	var x0: float = float(r[0])
	var z0: float = float(r[1])
	var x1: float = float(r[2])
	var z1: float = float(r[3])
	var sides: Array = [[x0, z0, x1, z0, true], [x0, z1, x1, z1, true], [x0, z0, x0, z1, false], [x1, z0, x1, z1, false]]
	var out: Array = []
	for side: Array in sides:
		var along_x: bool = bool(side[4])
		var fixed: float = float(side[1]) if along_x else float(side[0])
		var lo: float = float(side[0]) if along_x else float(side[1])
		var hi: float = float(side[2]) if along_x else float(side[3])
		var cuts: Array[float] = []
		for gate: Variant in ring["gates"] as Array:
			var g: Array = gate as Array
			var on: float = float(g[1]) if along_x else float(g[0])
			var across: float = float(g[0]) if along_x else float(g[1])
			if absf(on - fixed) < 0.01 and across >= lo and across <= hi:
				cuts.append(across)
		cuts.sort()
		var cursor: float = lo
		for cut: float in cuts:
			if cut - GATE_WIDTH * 0.5 > cursor:
				out.append([along_x, fixed, cursor, cut - GATE_WIDTH * 0.5])
			cursor = maxf(cursor, cut + GATE_WIDTH * 0.5)
		if hi > cursor:
			out.append([along_x, fixed, cursor, hi])
	return out


static func build_ground(world: Node3D, dump: Dictionary) -> void:
	var plate := Node3D.new()
	plate.name = "Ground"
	world.add_child(plate)
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for s: Variant in dump["streets"] as Array:
		var r: Array = (s as Dictionary)["rect"] as Array
		lo = Vector2(minf(lo.x, float(r[0])), minf(lo.y, float(r[1])))
		hi = Vector2(maxf(hi.x, float(r[2])), maxf(hi.y, float(r[3])))
	for h: Variant in dump["houses"] as Array:
		var e: Array = (h as Dictionary)["extent"] as Array
		lo = Vector2(minf(lo.x, float(e[0])), minf(lo.y, float(e[1])))
		hi = Vector2(maxf(hi.x, float(e[2])), maxf(hi.y, float(e[3])))
	for s: Variant in dump["streets"] as Array:
		var d: Dictionary = s as Dictionary
		var r: Array = d["rect"] as Array
		slab(plate, "Street_" + str(d["key"]), float(r[0]), float(r[1]), float(r[2]), float(r[3]), 0.0, 0.1, Color(STREET_COLOURS.get(str(d["kind"]), "8a7f6a")))
	for l: Variant in dump["lots"] as Array:
		var d: Dictionary = l as Dictionary
		var r: Array = d["rect"] as Array
		slab(plate, "Lot_" + str(d["key"]), float(r[0]), float(r[1]), float(r[2]), float(r[3]), -0.02, 0.1, Color(LOT_COLOURS.get(str(d["role"]), "5f8a4f")))
	var c: Array = dump["camp"] as Array
	slab(plate, "Camp", float(c[0]), float(c[1]), float(c[2]), float(c[3]), 0.04, 0.1, Color("7a5f3f"))
	for ring: Variant in dump["rings"] as Array:
		var rd: Dictionary = ring as Dictionary
		var tall: float = RING_HEIGHTS.get(str(rd["kind"]), 4.0)
		var half: float = float(rd["thick"]) * 0.5
		var i: int = 0
		for side: Array in ring_sides(rd):
			var fixed: float = float(side[1])
			var from: float = float(side[2])
			var to: float = float(side[3])
			if bool(side[0]):
				slab(plate, "Ring_%s_%d" % [rd["key"], i], from, fixed - half, to, fixed + half, tall, tall, Color(RING_COLOUR))
			else:
				slab(plate, "Ring_%s_%d" % [rd["key"], i], fixed - half, from, fixed + half, to, tall, tall, Color(RING_COLOUR))
			i += 1
	for p: Variant in dump["props"] as Array:
		var d: Dictionary = p as Dictionary
		var x: float = float(d["x"])
		var z: float = float(d["z"])
		var rad: float = float(d["radius"])
		slab(plate, "Prop_" + str(d["key"]), x - rad, z - rad, x + rad, z + rad, 3.0, 3.0, Color("c0a040"))
	var land := MeshInstance3D.new()
	land.name = "Land"
	var box := BoxMesh.new()
	box.size = Vector3(hi.x - lo.x + 400.0, 0.2, hi.y - lo.y + 400.0)
	land.mesh = box
	land.material_override = MaterialLibrary.standard(Color(GROUND_COLOUR))
	land.position = Vector3((lo.x + hi.x) * 0.5, -0.15, (lo.y + hi.y) * 0.5)
	plate.add_child(land)


static func house_nodes(world: Node3D, dump: Dictionary, options: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for entry: Variant in dump["houses"] as Array:
		var h: Dictionary = entry as Dictionary
		var node := Node3D.new()
		node.name = "House_" + str(h["key"])
		node.transform = Transform3D(Basis.IDENTITY, vec(h["origin"]))
		world.add_child(node)
		out[str(h["key"])] = node
		draw_role(node, h, str(h["role"]), options)
	return out


static func scaled(near: Transform3D, door: Vector3, factor: float) -> Transform3D:
	var foot: Vector3 = near * door
	return Transform3D(near.basis.scaled(Vector3.ONE * factor), foot + (near.origin - foot) * factor)


static func silhouette(h: Dictionary) -> AABB:
	var scratch := Node3D.new()
	var box: AABB = fill(scratch, h, {"bare": true, "skip_roles": MINIATURE_SKIP})
	scratch.free()
	return box


static func body_box(node: Node3D) -> AABB:
	var out := AABB()
	var first: bool = true
	for child: Node in node.get_children():
		var mesh := child as MeshInstance3D
		if mesh == null or mesh.has_meta(EXTRA):
			continue
		var box: AABB = mesh.transform * mesh.get_aabb()
		out = box if first else out.merge(box)
		first = false
	return out


static func draw_role(node: Node3D, h: Dictionary, role: String, options: Dictionary) -> AABB:
	for child: Node in node.get_children():
		node.remove_child(child)
		child.free()
	var solid: AABB = silhouette(h)
	if role == "placeholder":
		var mesh := MeshInstance3D.new()
		mesh.name = "Silhouette"
		var box := BoxMesh.new()
		box.size = solid.size
		mesh.mesh = box
		mesh.material_override = MaterialLibrary.standard(Color(LOT_COLOURS["placeholder"]))
		mesh.position = solid.get_center()
		node.add_child(mesh)
		return solid
	var opts: Dictionary = options.duplicate()
	if role == "miniature":
		opts["skip_roles"] = MINIATURE_SKIP
	if bool(options.get("far", false)):
		opts["bare"] = true
		fill(node, {"placements": h["far"], "markers": [], "sockets": [], "inputs": h["inputs"]}, opts)
	else:
		fill(node, h, opts)
	if role == "instance_entrance":
		dot(node, door_foot(h) + Vector3.UP * 3.5, 0.6, Color("30e060"))
	return solid
