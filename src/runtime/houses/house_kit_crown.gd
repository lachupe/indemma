class_name HouseKitCrown
extends RefCounted

const PATH: String = "res://data/house_kit/bree_crowns.json"
const MATERIALS_PATH: String = "res://data/house_kit/materials.json"
const RELIEF_SHADER: Shader = preload("res://src/runtime/houses/shaders/house_relief.gdshader")

static var _loaded: bool = false
static var _crowns: Dictionary = {}
static var _spec: Dictionary = {}
static var _layer_index: Dictionary = {}
static var _albedo: TextureLayered = null
static var _normals: TextureLayered = null
static var _mats: Dictionary = {}


static func _as_float(v: Variant, fallback: float = 0.0) -> float:
	if v is float:
		var fv: float = v
		return fv
	if v is int:
		var iv: int = v
		return float(iv)
	return fallback


static func _as_int(v: Variant, fallback: int = 0) -> int:
	if v is int:
		var iv: int = v
		return iv
	if v is float:
		var fv: float = v
		return int(fv)
	return fallback


static func _as_vec3(v: Variant) -> Vector3:
	if v is Array:
		var a: Array = v
		if a.size() >= 3:
			return Vector3(_as_float(a[0]), _as_float(a[1]), _as_float(a[2]))
	return Vector3.ZERO


static func _ensure() -> void:
	if _loaded:
		return
	_loaded = true
	if FileAccess.file_exists(PATH):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if parsed is Dictionary:
			var root: Dictionary = parsed
			var table: Variant = root.get("crowns")
			if table is Dictionary:
				_crowns = table
	if FileAccess.file_exists(MATERIALS_PATH):
		var mp: Variant = JSON.parse_string(FileAccess.get_file_as_string(MATERIALS_PATH))
		if mp is Dictionary:
			_spec = mp
			var layers_v: Variant = _spec.get("layers")
			if layers_v is Array:
				var layers: Array = layers_v
				for i: int in range(layers.size()):
					var item: Variant = layers[i]
					if item is Dictionary:
						var d: Dictionary = item
						_layer_index[str(d.get("id", ""))] = i
			var pack_v: Variant = _spec.get("pack")
			if pack_v is Dictionary:
				var pack: Dictionary = pack_v
				var folder: String = "res://" + str(pack.get("folder", "assets/house_materials"))
				var a_path: String = folder + "/" + str(pack.get("albedo", "house_albedo_height.webp"))
				var n_path: String = folder + "/" + str(pack.get("normals", "house_normal_rough.webp"))
				_albedo = _load_atlas(a_path)
				_normals = _load_atlas(n_path)


static func _load_atlas(path: String) -> TextureLayered:
	if not ResourceLoader.exists(path):
		return null
	var res: Resource = ResourceLoader.load(path)
	if res is TextureLayered:
		var ready: TextureLayered = res
		return ready
	return null


static func _material_for(kind: String, painted: String) -> Material:
	var cache_key: String = kind + "|" + painted
	if _mats.has(cache_key):
		var cached: Variant = _mats.get(cache_key)
		if cached is Material:
			return cached
	var table_v: Variant = _spec.get("materials")
	var entry: Dictionary = {}
	if table_v is Dictionary:
		var table: Dictionary = table_v
		var ev: Variant = table.get(kind)
		if ev is Dictionary:
			entry = ev
	var layer_name: String = str(entry.get("layer", ""))
	if _albedo != null and _normals != null and _layer_index.has(layer_name):
		var mat := ShaderMaterial.new()
		mat.shader = RELIEF_SHADER
		mat.set_shader_parameter("albedo_height", _albedo)
		mat.set_shader_parameter("normal_rough", _normals)
		mat.set_shader_parameter("layer", float(_as_float(_layer_index.get(layer_name, 0))))
		mat.set_shader_parameter("metres", _as_float(entry.get("metres", 2.0), 2.0))
		var base_tint := Color(str(entry.get("tint", "ffffff")))
		var tint: Color = Color(painted) if not painted.is_empty() else base_tint
		mat.set_shader_parameter("tint", tint)
		mat.set_shader_parameter("rough", _as_float(entry.get("rough", 0.9), 0.9))
		mat.set_shader_parameter("bump", _as_float(entry.get("bump", 1.0), 1.0))
		mat.set_shader_parameter("painted_coat", 0.72 if not painted.is_empty() else 0.0)
		_mats[cache_key] = mat
		return mat
	var col_str: String = painted if not painted.is_empty() else str(entry.get("colour", entry.get("tint", "8a857c")))
	var std: Material = MaterialLibrary.standard(Color(col_str))
	_mats[cache_key] = std
	return std


static func _hull_mesh(points_v: Variant, faces_v: Variant) -> Mesh:
	if not points_v is Array or not faces_v is Array:
		return BoxMesh.new()
	var points_arr: Array = points_v
	var faces_arr: Array = faces_v
	var at: Array[Vector3] = []
	var centre := Vector3.ZERO
	for pv: Variant in points_arr:
		var pt: Vector3 = _as_vec3(pv)
		at.append(pt)
		centre += pt
	centre /= maxf(1.0, float(at.size()))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for fv: Variant in faces_arr:
		if not fv is Array:
			continue
		var face: Array = fv
		if face.size() < 3:
			continue
		var mid := Vector3.ZERO
		for iv: Variant in face:
			mid += at[_as_int(iv)]
		mid /= float(face.size())
		var first: Vector3 = at[_as_int(face[0])]
		for k: int in range(1, face.size() - 1):
			var b: Vector3 = at[_as_int(face[k])]
			var c: Vector3 = at[_as_int(face[k + 1])]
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


static func _shape_mesh(p: Dictionary, size: Vector3) -> Mesh:
	var kind: String = str(p.get("shape", "box"))
	if kind == "hull":
		return _hull_mesh(p.get("points"), p.get("faces"))
	var apex: float = _as_float(p.get("apex", 0.5), 0.5)
	if kind == "cylinder" or kind == "frustum":
		var cyl := CylinderMesh.new()
		cyl.height = size.y
		cyl.bottom_radius = size.x * 0.5
		cyl.top_radius = size.x * 0.5 * (apex if kind == "frustum" else 1.0)
		cyl.radial_segments = 12
		return cyl
	if kind == "prism":
		var prism := PrismMesh.new()
		prism.size = size
		prism.left_to_right = apex
		return prism
	var box := BoxMesh.new()
	box.size = size
	return box


static func has_plan(anchor_id: String) -> bool:
	_ensure()
	return _crowns.has(anchor_id)


static func build(roof: Node3D, anchor_id: String) -> bool:
	_ensure()
	if not _crowns.has(anchor_id):
		return false
	var raw: Variant = _crowns.get(anchor_id)
	if not raw is Dictionary:
		return false
	var src: Dictionary = raw
	var placements_v: Variant = src.get("placements")
	if not placements_v is Array:
		return false
	var placements: Array = placements_v
	var holder := Node3D.new()
	holder.name = "HouseKitCrown"
	holder.position = Vector3(0.0, 0.15, 0.0)
	roof.add_child(holder)
	var is_old: bool = src.get("old", false) == true
	var bounds := AABB()
	var first: bool = true
	var map_roof := roof as MapRoof
	for item: Variant in placements:
		if not item is Dictionary:
			continue
		var p: Dictionary = item
		var sz: Vector3 = _as_vec3(p.get("size"))
		var kind: String = str(p.get("shape", "box"))
		if kind != "hull" and (sz.x <= 0.001 or sz.y <= 0.001 or sz.z <= 0.001):
			continue
		var node := MeshInstance3D.new()
		node.mesh = _shape_mesh(p, sz)
		var mat: Material = _material_for(str(p.get("material", "plaster")), str(p.get("colour", "")))
		node.material_override = mat
		node.set_meta("opaque_material", mat)
		node.set_instance_shader_parameter("house_shade", 0.0)
		node.set_instance_shader_parameter("house_age", 0.55 if is_old else 0.15)
		node.rotation = Vector3(
			deg_to_rad(_as_float(p.get("pitch", 0.0))),
			deg_to_rad(_as_float(p.get("yaw", 0.0))),
			deg_to_rad(_as_float(p.get("roll", 0.0))),
		)
		node.position = _as_vec3(p.get("origin"))
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		holder.add_child(node)
		var b: AABB = node.transform * node.get_aabb()
		bounds = b if first else bounds.merge(b)
		first = false
		if map_roof != null:
			map_roof.pieces.append(node)
	if map_roof != null:
		map_roof.extent = bounds
	return true
