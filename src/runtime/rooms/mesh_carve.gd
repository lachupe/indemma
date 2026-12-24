class_name MeshCarve
extends RefCounted

const EDGE: float = 1e-4
const LIP_SLANT: float = 0.2

const MASKED: int = 62

static var carvings: int = 0

static func carve(mesh: Mesh, xform: Transform3D, volumes: Array[Array], splits: Array[Plane] = [], lip: float = 0.0) -> Mesh:
	var carved: ArrayMesh = carve_surfaces(surfaces(mesh), xform, volumes, splits, lip)
	return carved if carved != null else mesh

static func surfaces(mesh: Mesh) -> Array[Array]:
	var found: Array[Array] = []
	for surface: int in range(mesh.get_surface_count()):
		var arrays: Array = GpuReadback.arrays(mesh, surface)
		if arrays.is_empty() or not arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array:
			continue
		var made := mesh as ArrayMesh
		found.append([arrays, made.surface_get_primitive_type(surface) if made != null else Mesh.PRIMITIVE_TRIANGLES,
			mesh.surface_get_material(surface), made.surface_get_name(surface) if made != null else ""])
	return found

static func carve_surfaces(given: Array[Array], xform: Transform3D, volumes: Array[Array], splits: Array[Plane] = [], lip: float = 0.0) -> ArrayMesh:
	carvings += 1
	var result := ArrayMesh.new()
	for surface: Array in given:
		var out: Array = surface[0]
		var primitive: int = surface[1]
		if primitive == Mesh.PRIMITIVE_TRIANGLES:
			out = _carved(out, xform, volumes, splits, lip)
			if (out[Mesh.ARRAY_INDEX] as PackedInt32Array).is_empty():
				continue
		GpuReadback.add_held(result, primitive, out)
		var material: Material = surface[2]
		if material != null:
			result.surface_set_material(result.get_surface_count() - 1, material)
		var surface_name: String = surface[3]
		if not surface_name.is_empty():
			result.surface_set_name(result.get_surface_count() - 1, surface_name)
	return result if result.get_surface_count() > 0 else null

static func _carved(arrays: Array, xform: Transform3D, volumes: Array[Array], splits: Array[Plane], lip: float) -> Array:
	var out: Array = arrays.duplicate(true)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var placed: PackedVector3Array = xform * vertices
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] is PackedInt32Array else PackedInt32Array()
	var indexed: bool = not indices.is_empty()
	var count: int = indices.size() if indexed else vertices.size()
	var kept := PackedInt32Array()
	var channels: Array[int] = []
	for channel: int in range(Mesh.ARRAY_MAX):
		if channel != Mesh.ARRAY_INDEX and arrays[channel] != null:
			channels.append(channel)
	var masks: PackedInt64Array = _volume_masks(volumes)
	var planes: Array[Plane] = _all_planes(volumes, splits)
	var masked: bool = planes.size() <= MASKED
	var of_volumes: int = 0
	for mask: int in masks:
		of_volumes |= mask
	var sides: Array[PackedInt64Array] = _sides(placed, planes)
	var over: PackedInt64Array = sides[0]
	var under: PackedInt64Array = sides[1]
	var near: PackedInt64Array = sides[2]
	for i: int in range(0, count - 2, 3):
		var ia: int = indices[i] if indexed else i
		var ib: int = indices[i + 1] if indexed else i + 1
		var ic: int = indices[i + 2] if indexed else i + 2
		var da: Vector3 = placed[ia]
		var db: Vector3 = placed[ib]
		var dc: Vector3 = placed[ic]
		if masked:
			var some: int = over[ia] | over[ib] | over[ic]
			var every: int = over[ia] & over[ib] & over[ic]
			var crossed: bool = (some & (under[ia] | under[ib] | under[ic]) & ~of_volumes) != 0
			var hidden: bool = false
			for mask: int in masks:
				if some & mask == mask:
					crossed = true
					hidden = hidden or every & mask == mask
			if hidden:
				continue
			if not crossed:
				if da.distance_squared_to(db) <= 1e-12 or db.distance_squared_to(dc) <= 1e-12 or dc.distance_squared_to(da) <= 1e-12:
					continue
				if (db - da).cross(dc - da).length() * 0.5 > 1e-10:
					kept.append(ia)
					kept.append(ib)
					kept.append(ic)
				if lip > 0.0 and ((near[ia] & near[ib]) | (near[ib] & near[ic]) | (near[ic] & near[ia])) & of_volumes != 0:
					_turn_in(out, channels, kept, [ia, ib, ic], xform, volumes, (dc - da).cross(db - da).normalized() * lip)
				continue
		for polygon: Array in _pieces(volumes, splits, da, db, dc):
			var cleaned: Array = _clean_polygon(polygon, da, db, dc)
			if cleaned.size() < 3:
				continue
			var chain: Array[int] = []
			for weights: Variant in cleaned:
				chain.append(_vertex_index(out, arrays, channels, weights, ia, ib, ic, vertices[ia], vertices[ib], vertices[ic]))
			for k: int in range(1, cleaned.size() - 1):
				var w0: Vector3 = cleaned[0]
				var w1: Vector3 = cleaned[k]
				var w2: Vector3 = cleaned[k + 1]
				if _weights_area(w0, w1, w2, da, db, dc) <= 1e-10:
					continue
				kept.append(chain[0])
				kept.append(chain[k])
				kept.append(chain[k + 1])
			if lip > 0.0:
				_turn_in(out, channels, kept, chain, xform, volumes, (dc - da).cross(db - da).normalized() * lip)
	out[Mesh.ARRAY_INDEX] = kept
	return out

static func _all_planes(volumes: Array[Array], splits: Array[Plane]) -> Array[Plane]:
	var planes: Array[Plane] = []
	for volume: Array in volumes:
		for plane: Plane in volume:
			planes.append(plane)
	planes.append_array(splits)
	return planes

static func _volume_masks(volumes: Array[Array]) -> PackedInt64Array:
	var masks := PackedInt64Array()
	var first: int = 0
	for volume: Array in volumes:
		masks.append(((1 << volume.size()) - 1) << first)
		first += volume.size()
	return masks

static func _sides(points: PackedVector3Array, planes: Array[Plane]) -> Array[PackedInt64Array]:
	var over := PackedInt64Array()
	var under := PackedInt64Array()
	var near := PackedInt64Array()
	over.resize(points.size())
	under.resize(points.size())
	near.resize(points.size())
	for k: int in range(mini(planes.size(), MASKED)):
		var plane: Plane = planes[k]
		var bit: int = 1 << k
		for i: int in range(points.size()):
			var distance: float = plane.distance_to(points[i])
			if distance > 0.0:
				over[i] |= bit
			elif distance < 0.0:
				under[i] |= bit
			if absf(distance) <= EDGE:
				near[i] |= bit
	return [over, under, near]

static func _turn_in(out: Array, channels: Array[int], kept: PackedInt32Array, chain: Array[int], xform: Transform3D, volumes: Array[Array], depth: Vector3) -> void:
	var vertices: PackedVector3Array = out[Mesh.ARRAY_VERTEX]
	var points: Array[Vector3] = []
	var middle := Vector3.ZERO
	for index: int in chain:
		points.append(xform * vertices[index])
		middle += points[-1] / chain.size()
	for volume: Array in volumes:
		for plane: Plane in volume:
			var inward: Vector3 = -depth.slide(plane.normal)
			if plane.distance_to(middle) >= -EDGE or inward.length() < depth.length() * LIP_SLANT:
				continue
			inward = inward.normalized() * depth.length()
			for i: int in range(chain.size()):
				var j: int = (i + 1) % chain.size()
				if _on_edge(points[i], points[j], plane, volume):
					var strip: Array[int] = [chain[i], chain[j], _moved(out, channels, chain[j], xform, inward), _moved(out, channels, chain[i], xform, inward)]
					if inward.cross(points[j] - points[i]).dot(plane.normal) < 0.0:
						strip.reverse()
					kept.append_array([strip[0], strip[1], strip[2], strip[0], strip[2], strip[3]])

static func _on_edge(a: Vector3, b: Vector3, plane: Plane, volume: Array) -> bool:
	if absf(plane.distance_to(a)) > EDGE or absf(plane.distance_to(b)) > EDGE:
		return false
	return volume.all(func(other: Plane) -> bool: return other == plane or maxf(other.distance_to(a), other.distance_to(b)) > EDGE)

static func _moved(out: Array, channels: Array[int], index: int, xform: Transform3D, by: Vector3) -> int:
	for channel: int in channels:
		if channel != Mesh.ARRAY_VERTEX:
			_append_channel(out, out, channel, index, index, index, Vector3.RIGHT)
	var vertices: PackedVector3Array = out[Mesh.ARRAY_VERTEX]
	vertices.append(vertices[index] + xform.basis.inverse() * by)
	out[Mesh.ARRAY_VERTEX] = vertices
	return vertices.size() - 1

static func _pieces(volumes: Array[Array], splits: Array[Plane], da: Vector3, db: Vector3, dc: Vector3) -> Array:
	var pieces: Array = [[Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)]]
	for volume: Array in volumes:
		if volume.any(func(plane: Plane) -> bool: return _reach(plane, da, db, dc).y <= 0.0):
			continue
		var next: Array = []
		for polygon: Array in pieces:
			var remaining: Array = polygon
			for plane: Plane in volume:
				var cut: Array = _clip_polygon(remaining, plane, da, db, dc, false)
				if cut.size() >= 3:
					next.append(cut)
				remaining = _clip_polygon(remaining, plane, da, db, dc, true)
				if remaining.size() < 3:
					break
		pieces = next
		if pieces.is_empty():
			return pieces
	for plane: Plane in splits:
		var reach: Vector2 = _reach(plane, da, db, dc)
		if reach.x >= 0.0 or reach.y <= 0.0:
			continue
		var next: Array = []
		for polygon: Array in pieces:
			for inside: bool in [false, true]:
				var part: Array = _clip_polygon(polygon, plane, da, db, dc, inside)
				if part.size() >= 3:
					next.append(part)
		pieces = next
	return pieces

static func _reach(plane: Plane, da: Vector3, db: Vector3, dc: Vector3) -> Vector2:
	var a: float = plane.distance_to(da)
	var b: float = plane.distance_to(db)
	var c: float = plane.distance_to(dc)
	return Vector2(minf(a, minf(b, c)), maxf(a, maxf(b, c)))

static func _clip_polygon(polygon: Array, plane: Plane, da: Vector3, db: Vector3, dc: Vector3, inside: bool) -> Array:
	var result: Array = []
	if polygon.is_empty():
		return result
	var previous: Vector3 = polygon[polygon.size() - 1]
	var previous_d: float = plane.distance_to(_deck_point(previous, da, db, dc))
	var previous_in: bool = previous_d > 0.0 if inside else previous_d <= 0.0
	for value: Variant in polygon:
		var current: Vector3 = value
		var distance: float = plane.distance_to(_deck_point(current, da, db, dc))
		var within: bool = distance > 0.0 if inside else distance <= 0.0
		if within:
			if not previous_in:
				var entering: float = previous_d / (previous_d - distance)
				result.append(previous.lerp(current, entering))
			result.append(current)
		elif previous_in:
			var leaving: float = previous_d / (previous_d - distance)
			result.append(previous.lerp(current, leaving))
		previous = current
		previous_d = distance
		previous_in = within
	return result

static func _deck_point(weights: Vector3, da: Vector3, db: Vector3, dc: Vector3) -> Vector3:
	return da * weights.x + db * weights.y + dc * weights.z

static func _weights_area(w0: Vector3, w1: Vector3, w2: Vector3, da: Vector3, db: Vector3, dc: Vector3) -> float:
	var a: Vector3 = _deck_point(w0, da, db, dc)
	var b: Vector3 = _deck_point(w1, da, db, dc)
	var c: Vector3 = _deck_point(w2, da, db, dc)
	return (b - a).cross(c - a).length() * 0.5

static func _clean_polygon(polygon: Array, da: Vector3, db: Vector3, dc: Vector3) -> Array:
	var result: Array = []
	for value: Variant in polygon:
		var weights: Vector3 = value
		if result.is_empty() or _deck_point(result[result.size() - 1], da, db, dc).distance_squared_to(
				_deck_point(weights, da, db, dc)) > 1e-12:
			result.append(weights)
	if result.size() > 1 and _deck_point(result[0], da, db, dc).distance_squared_to(
			_deck_point(result[result.size() - 1], da, db, dc)) <= 1e-12:
		result.pop_back()
	return result

static func _vertex_index(out: Array, source: Array, channels: Array[int], value: Variant,
		ia: int, ib: int, ic: int, pa: Vector3, pb: Vector3, pc: Vector3) -> int:
	var weights: Vector3 = value
	if weights.x >= 1.0 - 1e-7 and absf(weights.y) <= 1e-7 and absf(weights.z) <= 1e-7:
		return ia
	if weights.y >= 1.0 - 1e-7 and absf(weights.x) <= 1e-7 and absf(weights.z) <= 1e-7:
		return ib
	if weights.z >= 1.0 - 1e-7 and absf(weights.x) <= 1e-7 and absf(weights.y) <= 1e-7:
		return ic
	var index: int = (out[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var vertices: PackedVector3Array = out[Mesh.ARRAY_VERTEX]
	vertices.append(pa * weights.x + pb * weights.y + pc * weights.z)
	out[Mesh.ARRAY_VERTEX] = vertices
	for channel: int in channels:
		if channel == Mesh.ARRAY_VERTEX:
			continue
		_append_channel(out, source, channel, ia, ib, ic, weights)
	return index

static func _append_channel(out: Array, source: Array, channel: int, ia: int, ib: int, ic: int, weights: Vector3) -> void:
	var given: Variant = source[channel]
	match channel:
		Mesh.ARRAY_NORMAL:
			var normals: PackedVector3Array = given
			var blended: Vector3 = normals[ia] * weights.x + normals[ib] * weights.y + normals[ic] * weights.z
			if blended.length_squared() > 1e-12:
				blended = blended.normalized()
			var normal_target: PackedVector3Array = out[channel]
			normal_target.append(blended)
			out[channel] = normal_target
		Mesh.ARRAY_TANGENT:
			var tangents: PackedFloat32Array = given
			var tangent_target: PackedFloat32Array = out[channel]
			var start: int = tangent_target.size()
			for component: int in range(4):
				tangent_target.append(tangents[ia * 4 + component] * weights.x + tangents[ib * 4 + component] * weights.y
					+ tangents[ic * 4 + component] * weights.z)
			var tangent := Vector3(tangent_target[start], tangent_target[start + 1], tangent_target[start + 2])
			if tangent.length_squared() > 1e-12:
				tangent = tangent.normalized()
				tangent_target[start] = tangent.x
				tangent_target[start + 1] = tangent.y
				tangent_target[start + 2] = tangent.z
			tangent_target[start + 3] = 1.0 if tangent_target[start + 3] >= 0.0 else -1.0
			out[channel] = tangent_target
		Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2:
			var uvs: PackedVector2Array = given
			var uv_target: PackedVector2Array = out[channel]
			uv_target.append(uvs[ia] * weights.x + uvs[ib] * weights.y + uvs[ic] * weights.z)
			out[channel] = uv_target
		Mesh.ARRAY_COLOR:
			var colours: PackedColorArray = given
			var colour_target: PackedColorArray = out[channel]
			var a: Color = colours[ia]
			var b: Color = colours[ib]
			var c: Color = colours[ic]
			colour_target.append(Color(a.r * weights.x + b.r * weights.y + c.r * weights.z,
				a.g * weights.x + b.g * weights.y + c.g * weights.z,
				a.b * weights.x + b.b * weights.y + c.b * weights.z,
				a.a * weights.x + b.a * weights.y + c.a * weights.z))
			out[channel] = colour_target
		_:
			_append_other(out, source, channel, ia, ib, ic, weights)

static func _append_other(out: Array, source: Array, channel: int, ia: int, ib: int, ic: int, weights: Vector3) -> void:
	var given: Variant = source[channel]
	var count: int = (source[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var chosen: int = ia
	if weights.y >= weights.x and weights.y >= weights.z:
		chosen = ib
	elif weights.z >= weights.x and weights.z >= weights.y:
		chosen = ic
	if given is PackedFloat32Array:
		var floats: PackedFloat32Array = given
		var float_stride: int = floats.size() / count if count > 0 else 0
		var float_target: PackedFloat32Array = out[channel]
		for component: int in range(float_stride):
			float_target.append(floats[ia * float_stride + component] * weights.x + floats[ib * float_stride + component] * weights.y
				+ floats[ic * float_stride + component] * weights.z)
		out[channel] = float_target
	elif given is PackedInt32Array:
		var ints: PackedInt32Array = given
		var int_stride: int = ints.size() / count if count > 0 else 0
		var int_target: PackedInt32Array = out[channel]
		for component: int in range(int_stride):
			int_target.append(ints[chosen * int_stride + component])
		out[channel] = int_target
	elif given is PackedByteArray:
		var bytes: PackedByteArray = given
		var byte_stride: int = bytes.size() / count if count > 0 else 0
		var byte_target: PackedByteArray = out[channel]
		for component: int in range(byte_stride):
			var blended: float = float(bytes[ia * byte_stride + component]) * weights.x + float(bytes[ib * byte_stride + component]) * weights.y
			blended += float(bytes[ic * byte_stride + component]) * weights.z
			byte_target.append(clampi(roundi(blended), 0, 255))
		out[channel] = byte_target
