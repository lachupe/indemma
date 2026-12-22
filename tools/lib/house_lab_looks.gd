extends RefCounted


const LOOKS: Array[String] = ["debug", "clean", "a", "b", "c", "d"]
const TEXTURED: Array[String] = ["a", "b", "c", "d"]
const RELIEF: Array[String] = ["b", "c", "d"]
const KIT_FILES: Dictionary[String, String] = {
	"thatch_eave": "res://assets/wallkits/eaves/eaves-thatch.glb",
	"ashlar": "res://assets/wallkits/numenorean/wall.glb",
	"ashlar_half": "res://assets/wallkits/numenorean/wall-half.glb",
	"stone_wall": "res://assets/wallkits/mannish/wall.glb",
	"stone_wall_half": "res://assets/wallkits/mannish/wall-half.glb",
	"door_leaf": "res://assets/wallkits/mannish/door-leaf.glb",
	"iron_gate": "res://assets/wallkits/mannish/gate-leaf-iron.glb",
}
const DATA: String = "res://data/house_kit/materials.json"
const PLAIN: Shader = preload("res://src/runtime/houses/shaders/house_plain.gdshader")
const RELIEF_SHADER: Shader = preload("res://src/runtime/houses/shaders/house_relief.gdshader")
const MARK_SHADER: Shader = preload("res://src/runtime/houses/shaders/house_mark.gdshader")
const MARK_META: StringName = &"mark_rule"
const COMPASS: Array[String] = ["north", "south", "east", "west"]
const CHUNK: float = 4.0
const FACE_GAP: float = 0.05
const DEPTH: float = 0.5
const VARIANTS: int = 4
const PIXELS: int = 128
const WEAR_HEIGHT: float = 2.0
const FOOT_BAND: float = 0.9
const MOSS_BAND: float = 1.4
const EAVE_BAND: float = 1.2
const STREAK_BAND: float = 2.2
const SOOT_BAND: float = 2.5

static var _doc: Dictionary = {}
static var _albedo: TextureLayered = null
static var _normals: TextureLayered = null
static var _warned: bool = false
static var _textures: Dictionary = {}
static var _kit_cache: Dictionary = {}


static func _first_mesh(node: Node) -> Mesh:
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		return (node as MeshInstance3D).mesh
	for child: Node in node.get_children():
		var found: Mesh = _first_mesh(child)
		if found != null:
			return found
	return null


static func kit_mesh(part: String, kind: String, family: String) -> Dictionary:
	var slot: String = ""
	if part == "thatch_eave":
		slot = "thatch_eave"
	elif part in ["ashlar", "ashlar_half"]:
		slot = part
	elif part in ["wall", "wall_half"] and kind == "stone":
		slot = "stone_" + part
	elif part == "door_leaf":
		slot = "iron_gate" if family == "castle" else "door_leaf"
	if slot.is_empty():
		return {}
	if _kit_cache.has(slot):
		return _kit_cache[slot] as Dictionary
	var path: String = KIT_FILES.get(slot, "")
	if path.is_empty() or not ResourceLoader.exists(path):
		_kit_cache[slot] = {}
		return {}
	var packed := load(path) as PackedScene
	if packed == null:
		_kit_cache[slot] = {}
		return {}
	var inst: Node = packed.instantiate()
	var mesh: Mesh = _first_mesh(inst)
	inst.free()
	if mesh == null:
		_kit_cache[slot] = {}
		return {}
	var box: AABB = mesh.get_aabb()
	var entry: Dictionary = {"mesh": mesh, "box": box} if box.size.x > 0.01 and box.size.y > 0.01 and box.size.z > 0.01 else {}
	_kit_cache[slot] = entry
	return entry


static func doc() -> Dictionary:
	if _doc.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA))
		_doc = parsed as Dictionary if parsed is Dictionary else {}
	return _doc


static func next_look(look: String) -> String:
	return LOOKS[(LOOKS.find(look) + 1) % LOOKS.size()]


static func has_pack() -> bool:
	if _albedo != null:
		return true
	var pack: Dictionary = doc()["pack"] as Dictionary
	var folder: String = "res://" + str(pack["folder"]) + "/"
	var albedo: String = folder + str(pack["albedo"])
	var normals: String = folder + str(pack["normals"])
	if ResourceLoader.exists(albedo) and ResourceLoader.exists(normals):
		_albedo = load(albedo) as TextureLayered
		_normals = load(normals) as TextureLayered
	if _albedo == null and not _warned:
		_warned = true
		push_warning("house lab: no house material pack at %s (tools/store_check.py pull house_materials); textured looks fall back to clean colours" % folder)
	return _albedo != null


static func material(kind: String, look: String, painted: String = "") -> Material:
	var entry: Dictionary = (doc()["materials"] as Dictionary).get(kind, {}) as Dictionary
	if entry.is_empty():
		return null
	if not entry.has("layer"):
		return MaterialLibrary.standard(Color(painted) if painted != "" else Color(str(entry["colour"])), float(entry["rough"]), 0, float(entry["metal"]))
	if not has_pack():
		return null
	var layer_id: String = str(entry["layer"])
	var tint_col: Color = Color(painted) if painted != "" else Color(str(entry["tint"]))
	var coat: float = 0.85 if painted != "" and kind in ["plank", "timber", "boards"] else 0.0
	var layers: Array = doc()["layers"] as Array
	var index: int = -1
	for i: int in range(layers.size()):
		if str((layers[i] as Dictionary)["id"]) == layer_id:
			index = i
	return MaterialLibrary.shaded_with(RELIEF_SHADER if look in RELIEF else PLAIN, {
		"albedo_height": _albedo, "normal_rough": _normals, "layer": float(index), "metres": float(entry["metres"]),
		"tint": tint_col, "rough": float(entry["rough"]), "bump": float(entry["bump"]), "painted_coat": coat,
	})


static func textured(node: MeshInstance3D) -> bool:
	var made := node.material_override as ShaderMaterial
	return made != null and made.shader == RELIEF_SHADER


static func age(house: Dictionary) -> float:
	var variation: Dictionary = house.get("variation", {}) as Dictionary
	var name: String = str(house.get("key", house.get("fixture", ""))) + ":" + str(variation.get("seed", 0))
	var base: float = float(posmod(hash(name), 1000)) / 999.0
	if bool((house.get("inputs", {}) as Dictionary).get("old", false)):
		return 0.75 + 0.25 * base
	return base


static func dress(node: MeshInstance3D, house: Dictionary) -> void:
	if not textured(node):
		return
	node.set_instance_shader_parameter(&"house_shade", float((house.get("inputs", {}) as Dictionary).get("tint", 0.0)))
	node.set_instance_shader_parameter(&"house_age", age(house))


static func underground(house: Dictionary) -> bool:
	return str(house.get("role", "")) == "underground_hall"


static func _v(value: Variant) -> Vector3:
	var a: Array = value as Array
	return Vector3(float(a[0]), float(a[1]), float(a[2]))


static func _tail(key: String) -> String:
	return key.get_slice("/", key.get_slice_count("/") - 1)


static func _opening(key: String) -> String:
	return key.substr(0, key.rfind("/"))


static func _normal(p: Dictionary) -> Vector3:
	var yaw: float = deg_to_rad(float(p["yaw"]))
	return Vector3(sin(yaw), 0.0, cos(yaw)).snapped(Vector3.ONE * 0.001)


static func _along(face: Vector3) -> Vector3:
	return Vector3(face.z, 0.0, -face.x)


static func _flat(p: Dictionary) -> bool:
	return str(p["shape"]) == "box" and absf(float(p["pitch"])) < 0.1 and absf(float(p.get("roll", 0.0))) < 0.1


static func _wall(p: Dictionary, below: bool) -> bool:
	if not _flat(p):
		return false
	var key: String = str(p["key"])
	if below:
		return str(p["role"]) == "interior" and _tail(key) == "interior" and key.get_slice("-", 0) in COMPASS and not key.get_slice("/", 0).contains("|")
	return str(p["role"]) == "exterior"


static func facades(house: Dictionary) -> Array[Dictionary]:
	var below: bool = underground(house)
	var found: Dictionary = {}
	for entry: Variant in house["placements"] as Array:
		var p: Dictionary = entry as Dictionary
		if not _wall(p, below):
			continue
		var face: Vector3 = _normal(p) * (-1.0 if below else 1.0)
		var at: Vector3 = _v(p["origin"])
		var size: Vector3 = _v(p["size"])
		var plane: float = at.dot(face) + size.z * 0.5
		var along: Vector3 = _along(face)
		var id: String = "%s|%d" % [str(face), roundi(plane * 10.0)]
		var lo: float = at.dot(along) - size.x * 0.5
		var hi: float = at.dot(along) + size.x * 0.5
		var f: Dictionary = found.get(id, {"face": face, "plane": plane, "lo": lo, "hi": hi, "bottom": at.y - size.y * 0.5,
				"top": at.y + size.y * 0.5, "pieces": []}) as Dictionary
		f["lo"] = minf(float(f["lo"]), lo)
		f["hi"] = maxf(float(f["hi"]), hi)
		f["bottom"] = minf(float(f["bottom"]), at.y - size.y * 0.5)
		f["top"] = maxf(float(f["top"]), at.y + size.y * 0.5)
		(f["pieces"] as Array).append(p)
		found[id] = f
	var out: Array[Dictionary] = []
	for id: String in found:
		out.append(found[id] as Dictionary)
	return out


static func _point(f: Dictionary, along: float, y: float) -> Vector3:
	var face: Vector3 = f["face"]
	return face * float(f["plane"]) + _along(face) * along + Vector3.UP * y


static func _on(facades_: Array[Dictionary], p: Dictionary) -> Dictionary:
	var at: Vector3 = _v(p["origin"])
	var size: Vector3 = _v(p["size"])
	var best: Dictionary = {}
	var gap: float = INF
	for f: Dictionary in facades_:
		var face: Vector3 = f["face"]
		if absf(absf(face.dot(_normal(p))) - 1.0) > 0.01:
			continue
		var along: float = at.dot(_along(face))
		if along < float(f["lo"]) - 0.5 or along > float(f["hi"]) + 0.5:
			continue
		var d: float = absf(at.dot(face) + size.z * 0.5 - float(f["plane"]))
		if d < 1.0 and d < gap:
			gap = d
			best = f
	return best


static func _mark(rule: String, at: Vector3, face: Vector3, width: float, height: float, variant: int, depth: float = DEPTH,
		fade: float = 0.4) -> Dictionary:
	var along: Vector3 = _along(face)
	var basis := Basis(along, face, along.cross(face))
	return {"rule": rule, "at": at + face * FACE_GAP, "basis": basis, "size": Vector3(width, depth, height), "variant": posmod(variant, VARIANTS),
			"fade": fade}


static func _band(out: Array[Dictionary], rule: String, f: Dictionary, bottom: float, top: float, seed: int, every: int = 1) -> void:
	var lo: float = float(f["lo"])
	var hi: float = float(f["hi"])
	var count: int = maxi(1, ceili((hi - lo) / CHUNK))
	var step: float = (hi - lo) / count
	for i: int in range(count):
		if posmod(seed + i, every) != 0:
			continue
		var mid: float = lo + step * (i + 0.5)
		out.append(_mark(rule, _point(f, mid, (bottom + top) * 0.5), f["face"], step + 0.1, top - bottom, seed + i))


static func _seed(f: Dictionary) -> int:
	return roundi(float(f["plane"]) * 7.0 + float(f["lo"]) * 3.0)


# A roof field is a hull: it eaves a front it slopes down to and runs along.
static func _hull_eaves(p: Dictionary, face: Vector3, lo: float, hi: float) -> bool:
	var points: Array[Vector3] = []
	for entry: Variant in p.get("points", []) as Array:
		points.append(_v(p["origin"]) + _v(entry))
	var sloped: bool = false
	for entry: Variant in p.get("faces", []) as Array:
		var corner: Array = entry as Array
		var a: Vector3 = points[int(corner[0])]
		var n: Vector3 = (points[int(corner[1])] - a).cross(points[int(corner[2])] - a).normalized()
		n *= signf(n.y)
		var level := Vector3(n.x, 0.0, n.z)
		if n.y > 0.1 and level.length() / n.y >= 0.087 and level.normalized().dot(face) >= 0.9:
			sloped = true
	if not sloped:
		return false
	var along: Vector3 = _along(face)
	var from: float = INF
	var to: float = -INF
	for point: Vector3 in points:
		from = minf(from, point.dot(along))
		to = maxf(to, point.dot(along))
	return to > lo and from < hi


static func _eaved(house: Dictionary, f: Dictionary) -> bool:
	var face: Vector3 = f["face"]
	for entry: Variant in house["placements"] as Array:
		var p: Dictionary = entry as Dictionary
		if str(p.get("group", "")) != "lid":
			continue
		if str(p["shape"]) == "hull":
			if str(p["part"]) == "roof_plane" and _hull_eaves(p, face, float(f["lo"]), float(f["hi"])):
				return true
			continue
		if absf(float(p["pitch"])) < 5.0 or str(p["shape"]) != "box":
			continue
		if _normal(p).dot(face) < 0.9:
			continue
		var at: Vector3 = _v(p["origin"])
		var reach: float = _v(p["size"]).x * 0.5
		var along: float = at.dot(_along(face))
		if along + reach > float(f["lo"]) and along - reach < float(f["hi"]):
			return true
	return false


static func marks(house: Dictionary) -> Array[Dictionary]:
	var rules: Dictionary = doc()["marks"] as Dictionary
	var below: bool = underground(house)
	var fronts: Array[Dictionary] = facades(house)
	var out: Array[Dictionary] = []
	var old: float = age(house)
	for f: Dictionary in fronts:
		var face: Vector3 = f["face"]
		var bottom: float = maxf(float(f["bottom"]), 0.0)
		var top: float = float(f["top"])
		_band(out, "foot_damp", f, bottom - 0.05, bottom + FOOT_BAND, _seed(f))
		if below:
			_band(out, "seep_streak", f, top - STREAK_BAND * 1.3, top, _seed(f), 2)
			continue
		if face.z < -0.7:
			_band(out, "north_moss", f, bottom - 0.05, bottom + MOSS_BAND, _seed(f) + 1)
		if _eaved(house, f):
			_band(out, "eave_shade", f, top - EAVE_BAND, top + 0.1, _seed(f) + 2)
			_band(out, "eave_streak", f, top - STREAK_BAND, top - 0.2, _seed(f) + 3, 2)
	_inside_corners(out, fronts)
	if not below:
		_corners(out, house, fronts)
	var crack: Dictionary = rules["lintel_crack"] as Dictionary
	var plaster: Dictionary = {}
	for entry: Variant in house["placements"] as Array:
		var p: Dictionary = entry as Dictionary
		var key: String = str(p["key"])
		var tail: String = _tail(key)
		var at: Vector3 = _v(p["origin"])
		var size: Vector3 = _v(p["size"])
		if tail == "chimney" and str(p["role"]) != "anchor":
			for turn: int in range(4):
				var side := Vector3(sin(turn * PI * 0.5), 0.0, cos(turn * PI * 0.5)).snapped(Vector3.ONE * 0.001)
				var reach: float = size.x * 0.5 if absf(side.x) > 0.5 else size.z * 0.5
				var top: float = at.y + size.y * 0.5
				out.append(_mark("chimney_soot", at + side * reach + Vector3.UP * (top - SOOT_BAND * 0.5 - at.y), side,
						(size.z if absf(side.x) > 0.5 else size.x) + 0.1, SOOT_BAND, turn))
			continue
		if below or str(p["role"]) == "anchor":
			continue
		if str(p["material"]) in ["stone", "rubble"] and str(p["role"]) == "solid" and at.y - size.y * 0.5 <= 0.2 \
				and not key.begins_with("floor/") and _flat(p):
			var north := Vector3(0.0, 0.0, -1.0)
			var tall: float = minf(size.y, 0.8)
			out.append(_mark("footing_moss", at + north * size.z * 0.5 + Vector3.UP * (tall * 0.5 - size.y * 0.5), north, size.x + 0.1, tall, hash(key)))
		var front: Dictionary = _on(fronts, p) if tail in ["sill", "lintel", "jamb-left", "jamb-right"] else {}
		if front.is_empty():
			if str(p["role"]) == "exterior" and str(p["material"]) == "plaster":
				plaster[p] = _on(fronts, p)
			continue
		var face: Vector3 = front["face"]
		var along: float = at.dot(_along(face))
		var span: float = size.x
		if tail == "sill":
			var top: float = at.y + size.y * 0.5
			var drop: float = minf(top, 1.6)
			out.append(_mark("sill_streak", _point(front, along, top - drop * 0.5), face, span + 0.2, drop, hash(key)))
		elif tail == "lintel" and _plastered(front):
			if old < float(crack["age"]) and span < float(crack["span"]):
				continue
			var side: float = -1.0 if posmod(hash(key), 2) == 0 else 1.0
			var jamb: float = _jamb_width(house, key)
			var y: float = at.y - size.y * 0.5
			out.append(_mark("lintel_crack", _point(front, along + side * (span * 0.5 + jamb + 0.5), y + 0.45), face, 1.0, 1.1,
					0 if side < 0.0 else 1))
		elif tail.begins_with("jamb") and _door(house, _opening(key)):
			out.append(_mark("jamb_wear", _point(front, along, 1.0), face, size.x + 0.2, 1.2, hash(key), size.z + 0.6, 0.0))
	if not below:
		_patch(out, plaster)
	return out


static func _plastered(f: Dictionary) -> bool:
	for p: Variant in f["pieces"] as Array:
		if str((p as Dictionary)["material"]) == "plaster":
			return true
	return false


static func _jamb_width(house: Dictionary, opening: String) -> float:
	var stem: String = _opening(opening)
	for entry: Variant in house["placements"] as Array:
		var p: Dictionary = entry as Dictionary
		if str(p["key"]) == stem + "/jamb-left":
			return _v(p["size"]).x
	return 0.0


static func _door(house: Dictionary, opening: String) -> bool:
	for entry: Variant in house["placements"] as Array:
		var key: String = str((entry as Dictionary)["key"])
		if key.begins_with(opening + "/") and _tail(key) in ["threshold", "leaf"]:
			return true
	return false


static func _patch(out: Array[Dictionary], plaster: Dictionary) -> void:
	var best: Dictionary = {}
	var score := Vector2(INF, INF)
	for entry: Variant in plaster:
		var p: Dictionary = entry as Dictionary
		var f: Dictionary = plaster[p] as Dictionary
		if f.is_empty():
			continue
		var face: Vector3 = f["face"]
		var mine := Vector2(snappedf(face.z, 0.1), -_v(p["size"]).x)
		if mine < score:
			score = mine
			best = p
	if best.is_empty():
		return
	var f: Dictionary = plaster[best] as Dictionary
	var width: float = minf(1.6, _v(best["size"]).x - 0.3)
	if width < 0.6:
		return
	out.append(_mark("damp_patch", _point(f, _v(best["origin"]).dot(_along(f["face"])), 1.5), f["face"], width, 1.1, hash(str(best["key"]))))


static func _inside_corners(out: Array[Dictionary], fronts: Array[Dictionary]) -> void:
	for i: int in range(fronts.size()):
		for j: int in range(i + 1, fronts.size()):
			var a: Dictionary = fronts[i]
			var b: Dictionary = fronts[j]
			var fa: Vector3 = a["face"]
			var fb: Vector3 = b["face"]
			if absf(fa.dot(fb)) > 0.01:
				continue
			var corner: Vector3 = fa * float(a["plane"]) + fb * float(b["plane"])
			if not _reaches(a, corner) or not _reaches(b, corner):
				continue
			if _centre(a).dot(fb) - corner.dot(fb) <= 0.5 or _centre(b).dot(fa) - corner.dot(fa) <= 0.5:
				continue
			var out_dir: Vector3 = (fa + fb).normalized()
			var bottom: float = maxf(maxf(float(a["bottom"]), float(b["bottom"])), 0.0)
			var top: float = minf(float(a["top"]), float(b["top"]))
			out.append(_mark("inside_corner", corner + Vector3.UP * (bottom + top) * 0.5, out_dir, 1.7, top - bottom,
					roundi(corner.x + corner.z), 1.6, 0.0))


static func _reaches(f: Dictionary, corner: Vector3) -> bool:
	var along: float = corner.dot(_along(f["face"]))
	return along > float(f["lo"]) - 1.0 and along < float(f["hi"]) + 1.0


static func _centre(f: Dictionary) -> Vector3:
	return _point(f, (float(f["lo"]) + float(f["hi"])) * 0.5, 0.0)


static func _corners(out: Array[Dictionary], house: Dictionary, fronts: Array[Dictionary]) -> void:
	for entry: Variant in house["placements"] as Array:
		var p: Dictionary = entry as Dictionary
		if not str(p["key"]).begins_with("post/vertex/") or str(p["role"]) == "anchor":
			continue
		var at: Vector3 = _v(p["origin"])
		var size: Vector3 = _v(p["size"])
		var ends: Array[Vector3] = []
		for f: Dictionary in fronts:
			var face: Vector3 = f["face"]
			var along: float = at.dot(_along(face))
			var near: bool = absf(along - float(f["lo"])) < 1.5 or absf(along - float(f["hi"])) < 1.5
			if near and absf(at.dot(face) - float(f["plane"])) < 1.5 and not face in ends:
				ends.append(face)
		if ends.size() != 2 or absf(ends[0].dot(ends[1])) > 0.01:
			continue
		var out_dir: Vector3 = (ends[0] + ends[1]).normalized()
		var reach: float = Vector2(size.x, size.z).length() * 0.5
		var bottom: float = at.y - size.y * 0.5
		out.append(_mark("corner_wear", Vector3(at.x, bottom + WEAR_HEIGHT * 0.5, at.z) + out_dir * reach, out_dir, 1.0, WEAR_HEIGHT,
				hash(str(p["key"])), 1.4, 0.0))


static func place(house: Node3D, record: Dictionary) -> void:
	var rules: Dictionary = doc()["marks"] as Dictionary
	var decals: bool = RenderingServer.get_current_rendering_method() != "gl_compatibility"
	for m: Dictionary in marks(record):
		var rule: Dictionary = rules[m["rule"]] as Dictionary
		var kind: String = str(rule["kind"])
		var tint := Color(str(rule["colour"]), float(rule["strength"]))
		var picture: Texture2D = texture(kind, int(m["variant"]))
		var size: Vector3 = m["size"]
		var spot := Transform3D(m["basis"] as Basis, m["at"] as Vector3)
		var node: Node3D
		if decals:
			var decal := Decal.new()
			decal.size = size
			decal.texture_albedo = picture
			decal.modulate = tint
			decal.normal_fade = float(m["fade"])
			decal.upper_fade = 0.05
			decal.lower_fade = 0.05
			node = decal
		else:
			var sheet := MeshInstance3D.new()
			var quad := QuadMesh.new()
			quad.size = Vector2(size.x, size.z)
			sheet.mesh = quad
			sheet.material_override = MaterialLibrary.shaded_with(MARK_SHADER, {"mark": picture, "colour": tint})
			sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			sheet.set_meta(&"extra", true)
			spot.basis = Basis((m["basis"] as Basis).x, -(m["basis"] as Basis).z, (m["basis"] as Basis).y)
			node = sheet
		node.transform = spot
		node.set_meta(MARK_META, str(m["rule"]))
		node.name = "Mark_%s_%d" % [str(m["rule"]), house.get_child_count()]
		house.add_child(node)


static func texture(kind: String, variant: int) -> Texture2D:
	var id: String = "%s/%d" % [kind, variant]
	if not _textures.has(id):
		var image := Image.create_empty(PIXELS, PIXELS, false, Image.FORMAT_RGBA8)
		for y: int in range(PIXELS):
			for x: int in range(PIXELS):
				var a: float = clampf(alpha(kind, (x + 0.5) / PIXELS, (y + 0.5) / PIXELS, variant), 0.0, 1.0)
				image.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
		image.generate_mipmaps()
		_textures[id] = ImageTexture.create_from_image(image)
	return _textures[id] as Texture2D


static func _hash(x: float, y: float, seed: int) -> float:
	return fposmod(sin(x * 127.1 + y * 311.7 + seed * 74.7) * 43758.5453, 1.0)


static func noise(x: float, y: float, seed: int) -> float:
	var ix: float = floorf(x)
	var iy: float = floorf(y)
	var fx: float = x - ix
	var fy: float = y - iy
	var ux: float = fx * fx * (3.0 - 2.0 * fx)
	var uy: float = fy * fy * (3.0 - 2.0 * fy)
	return lerpf(lerpf(_hash(ix, iy, seed), _hash(ix + 1.0, iy, seed), ux), lerpf(_hash(ix, iy + 1.0, seed), _hash(ix + 1.0, iy + 1.0, seed), ux), uy)


static func fbm(x: float, y: float, seed: int) -> float:
	return noise(x, y, seed) * 0.55 + noise(x * 2.1, y * 2.1, seed + 7) * 0.3 + noise(x * 4.3, y * 4.3, seed + 13) * 0.15


static func alpha(kind: String, u: float, v: float, seed: int) -> float:
	var sides: float = smoothstep(0.0, 0.12, u) * smoothstep(1.0, 0.88, u)
	match kind:
		"streak":
			var lines: float = pow(noise(u * 16.0, 0.0, seed), 2.0)
			var run: float = 0.35 + 0.65 * noise(u * 9.0, 3.0, seed + 3)
			return lines * sides * pow(1.0 - v, 1.2) * smoothstep(1.0, 1.0 - run, v) * (0.75 + 0.25 * fbm(u * 8.0, v * 3.0, seed)) * 1.6
		"band":
			var edge: float = 0.35 + 0.3 * fbm(u * 6.0, 0.0, seed)
			return smoothstep(edge, edge + 0.25, v) * (0.6 + 0.4 * fbm(u * 10.0, v * 5.0, seed + 1)) * sides
		"soot":
			return pow(1.0 - v, 1.6) * (0.55 + 0.45 * fbm(u * 5.0, v * 4.0, seed)) * sides
		"moss":
			var grow: float = fbm(u * 6.0, v * 6.0, seed) + v * 0.45 - 0.35
			return smoothstep(0.3, 0.55, grow) * sides
		"wear":
			var centre: float = 1.0 - absf(u - 0.5) * 2.0
			return pow(centre, 1.5) * smoothstep(0.35, 0.65, fbm(u * 8.0, v * 10.0, seed)) * smoothstep(0.0, 0.15, v) * smoothstep(1.0, 0.8, v)
		"shade":
			var middle: float = 1.0 - absf(u - 0.5) * 2.0
			return pow(middle, 2.0) * (0.8 + 0.2 * fbm(u * 4.0, v * 6.0, seed))
		"eave":
			return pow(1.0 - v, 2.0) * (0.85 + 0.15 * fbm(u * 6.0, v * 3.0, seed)) * sides
		"crack":
			var run: float = u if seed % 2 == 1 else 1.0 - u
			var line: float = 1.0 - run * 0.85 - 0.08 + (noise(run * 14.0, 0.0, seed + 5) - 0.5) * 0.12
			var width: float = 0.012 + 0.01 * (1.0 - run)
			return (1.0 - smoothstep(width * 0.5, width, absf(v - line))) * smoothstep(1.0, 0.75, run)
		"patch":
			var dx: float = absf(u - 0.5) * 2.0
			var dy: float = absf(v - 0.5) * 2.0
			var edge: float = 0.8 + 0.12 * (fbm(u * 7.0, v * 7.0, seed) - 0.5)
			return (1.0 - smoothstep(edge - 0.06, edge, maxf(dx, dy))) * (0.85 + 0.15 * fbm(u * 12.0, v * 12.0, seed + 2))
	return 0.0
