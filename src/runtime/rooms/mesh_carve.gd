class_name MeshCarve
extends RefCounted
const LapSpy_mesh_carve = preload("res://tools/lap_spy.gd")

const EDGE: float = 1e-4
const LIP_SLANT: float = 0.2

const MASKED: int = 62

static func carve(mesh: Mesh, xform: Transform3D, volumes: Array[Array], splits: Array[Plane] = [], lip: float = 0.0) -> Mesh:
	LapSpy_mesh_carve.lap("mesh_carve:10")
	var carved: ArrayMesh = carve_surfaces(surfaces(mesh), xform, volumes, splits, lip)
	LapSpy_mesh_carve.lap("mesh_carve:11")
	return carved if carved != null else mesh

static func surfaces(mesh: Mesh) -> Array[Array]:
	LapSpy_mesh_carve.lap("mesh_carve:14")
	var found: Array[Array] = []
	LapSpy_mesh_carve.lap("mesh_carve:15")
	for surface: int in range(mesh.get_surface_count()):
		LapSpy_mesh_carve.lap("mesh_carve:16")
		var arrays: Array = GpuReadback.arrays(mesh, surface)
		LapSpy_mesh_carve.lap("mesh_carve:17")
		if arrays.is_empty() or not arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array:
			LapSpy_mesh_carve.lap("mesh_carve:18")
			continue
		LapSpy_mesh_carve.lap("mesh_carve:19")
		var made := mesh as ArrayMesh
		LapSpy_mesh_carve.lap("mesh_carve:20")
		found.append([arrays, made.surface_get_primitive_type(surface) if made != null else Mesh.PRIMITIVE_TRIANGLES,
			mesh.surface_get_material(surface), made.surface_get_name(surface) if made != null else ""])
	LapSpy_mesh_carve.lap("mesh_carve:22")
	return found

static func carve_surfaces(given: Array[Array], xform: Transform3D, volumes: Array[Array], splits: Array[Plane] = [], lip: float = 0.0) -> ArrayMesh:
	LapSpy_mesh_carve.lap("mesh_carve:25")
	var result := ArrayMesh.new()
	LapSpy_mesh_carve.lap("mesh_carve:26")
	for surface: Array in given:
		LapSpy_mesh_carve.lap("mesh_carve:27")
		var out: Array = surface[0]
		LapSpy_mesh_carve.lap("mesh_carve:28")
		var primitive: int = surface[1]
		LapSpy_mesh_carve.lap("mesh_carve:29")
		if primitive == Mesh.PRIMITIVE_TRIANGLES:
			LapSpy_mesh_carve.lap("mesh_carve:30")
			out = _carved(out, xform, volumes, splits, lip)
			LapSpy_mesh_carve.lap("mesh_carve:31")
			if (out[Mesh.ARRAY_INDEX] as PackedInt32Array).is_empty():
				LapSpy_mesh_carve.lap("mesh_carve:32")
				continue
		LapSpy_mesh_carve.lap("mesh_carve:33")
		GpuReadback.add_held(result, primitive, out)
		LapSpy_mesh_carve.lap("mesh_carve:34")
		var material: Material = surface[2]
		LapSpy_mesh_carve.lap("mesh_carve:35")
		if material != null:
			LapSpy_mesh_carve.lap("mesh_carve:36")
			result.surface_set_material(result.get_surface_count() - 1, material)
		LapSpy_mesh_carve.lap("mesh_carve:37")
		var surface_name: String = surface[3]
		LapSpy_mesh_carve.lap("mesh_carve:38")
		if not surface_name.is_empty():
			LapSpy_mesh_carve.lap("mesh_carve:39")
			result.surface_set_name(result.get_surface_count() - 1, surface_name)
	LapSpy_mesh_carve.lap("mesh_carve:40")
	return result if result.get_surface_count() > 0 else null

static func _carved(arrays: Array, xform: Transform3D, volumes: Array[Array], splits: Array[Plane], lip: float) -> Array:
	LapSpy_mesh_carve.lap("mesh_carve:43")
	var out: Array = arrays.duplicate(true)
	LapSpy_mesh_carve.lap("mesh_carve:44")
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	LapSpy_mesh_carve.lap("mesh_carve:45")
	var placed: PackedVector3Array = xform * vertices
	LapSpy_mesh_carve.lap("mesh_carve:46")
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] is PackedInt32Array else PackedInt32Array()
	LapSpy_mesh_carve.lap("mesh_carve:47")
	var indexed: bool = not indices.is_empty()
	LapSpy_mesh_carve.lap("mesh_carve:48")
	var count: int = indices.size() if indexed else vertices.size()
	LapSpy_mesh_carve.lap("mesh_carve:49")
	var kept := PackedInt32Array()
	LapSpy_mesh_carve.lap("mesh_carve:50")
	var channels: Array[int] = []
	LapSpy_mesh_carve.lap("mesh_carve:51")
	for channel: int in range(Mesh.ARRAY_MAX):
		LapSpy_mesh_carve.lap("mesh_carve:52")
		if channel != Mesh.ARRAY_INDEX and arrays[channel] != null:
			LapSpy_mesh_carve.lap("mesh_carve:53")
			channels.append(channel)
	LapSpy_mesh_carve.lap("mesh_carve:54")
	var masks: PackedInt64Array = _volume_masks(volumes)
	LapSpy_mesh_carve.lap("mesh_carve:55")
	var planes: Array[Plane] = _all_planes(volumes, splits)
	LapSpy_mesh_carve.lap("mesh_carve:56")
	var masked: bool = planes.size() <= MASKED
	LapSpy_mesh_carve.lap("mesh_carve:57")
	var of_volumes: int = 0
	LapSpy_mesh_carve.lap("mesh_carve:58")
	for mask: int in masks:
		LapSpy_mesh_carve.lap("mesh_carve:59")
		of_volumes |= mask
	LapSpy_mesh_carve.lap("mesh_carve:60")
	var sides: Array[PackedInt64Array] = _sides(placed, planes)
	LapSpy_mesh_carve.lap("mesh_carve:61")
	var over: PackedInt64Array = sides[0]
	LapSpy_mesh_carve.lap("mesh_carve:62")
	var under: PackedInt64Array = sides[1]
	LapSpy_mesh_carve.lap("mesh_carve:63")
	var near: PackedInt64Array = sides[2]
	LapSpy_mesh_carve.lap("mesh_carve:64")
	for i: int in range(0, count - 2, 3):
		LapSpy_mesh_carve.lap("mesh_carve:65")
		var ia: int = indices[i] if indexed else i
		LapSpy_mesh_carve.lap("mesh_carve:66")
		var ib: int = indices[i + 1] if indexed else i + 1
		LapSpy_mesh_carve.lap("mesh_carve:67")
		var ic: int = indices[i + 2] if indexed else i + 2
		LapSpy_mesh_carve.lap("mesh_carve:68")
		var da: Vector3 = placed[ia]
		LapSpy_mesh_carve.lap("mesh_carve:69")
		var db: Vector3 = placed[ib]
		LapSpy_mesh_carve.lap("mesh_carve:70")
		var dc: Vector3 = placed[ic]
		LapSpy_mesh_carve.lap("mesh_carve:71")
		if masked:
			LapSpy_mesh_carve.lap("mesh_carve:72")
			var some: int = over[ia] | over[ib] | over[ic]
			LapSpy_mesh_carve.lap("mesh_carve:73")
			var every: int = over[ia] & over[ib] & over[ic]
			LapSpy_mesh_carve.lap("mesh_carve:74")
			var crossed: bool = (some & (under[ia] | under[ib] | under[ic]) & ~of_volumes) != 0
			LapSpy_mesh_carve.lap("mesh_carve:75")
			var hidden: bool = false
			LapSpy_mesh_carve.lap("mesh_carve:76")
			for mask: int in masks:
				LapSpy_mesh_carve.lap("mesh_carve:77")
				if some & mask == mask:
					LapSpy_mesh_carve.lap("mesh_carve:78")
					crossed = true
					LapSpy_mesh_carve.lap("mesh_carve:79")
					hidden = hidden or every & mask == mask
			LapSpy_mesh_carve.lap("mesh_carve:80")
			if hidden:
				LapSpy_mesh_carve.lap("mesh_carve:81")
				continue
			LapSpy_mesh_carve.lap("mesh_carve:82")
			if not crossed:
				LapSpy_mesh_carve.lap("mesh_carve:83")
				if da.distance_squared_to(db) <= 1e-12 or db.distance_squared_to(dc) <= 1e-12 or dc.distance_squared_to(da) <= 1e-12:
					LapSpy_mesh_carve.lap("mesh_carve:84")
					continue
				LapSpy_mesh_carve.lap("mesh_carve:85")
				if (db - da).cross(dc - da).length() * 0.5 > 1e-10:
					LapSpy_mesh_carve.lap("mesh_carve:86")
					kept.append(ia)
					LapSpy_mesh_carve.lap("mesh_carve:87")
					kept.append(ib)
					LapSpy_mesh_carve.lap("mesh_carve:88")
					kept.append(ic)
				LapSpy_mesh_carve.lap("mesh_carve:89")
				if lip > 0.0 and ((near[ia] & near[ib]) | (near[ib] & near[ic]) | (near[ic] & near[ia])) & of_volumes != 0:
					LapSpy_mesh_carve.lap("mesh_carve:90")
					_turn_in(out, channels, kept, [ia, ib, ic], xform, volumes, (dc - da).cross(db - da).normalized() * lip)
				LapSpy_mesh_carve.lap("mesh_carve:91")
				continue
		LapSpy_mesh_carve.lap("mesh_carve:92")
		for polygon: Array in _pieces(volumes, splits, da, db, dc):
			LapSpy_mesh_carve.lap("mesh_carve:93")
			var cleaned: Array = _clean_polygon(polygon, da, db, dc)
			LapSpy_mesh_carve.lap("mesh_carve:94")
			if cleaned.size() < 3:
				LapSpy_mesh_carve.lap("mesh_carve:95")
				continue
			LapSpy_mesh_carve.lap("mesh_carve:96")
			var chain: Array[int] = []
			LapSpy_mesh_carve.lap("mesh_carve:97")
			for weights: Variant in cleaned:
				LapSpy_mesh_carve.lap("mesh_carve:98")
				chain.append(_vertex_index(out, arrays, channels, weights, ia, ib, ic, vertices[ia], vertices[ib], vertices[ic]))
			LapSpy_mesh_carve.lap("mesh_carve:99")
			for k: int in range(1, cleaned.size() - 1):
				LapSpy_mesh_carve.lap("mesh_carve:100")
				var w0: Vector3 = cleaned[0]
				LapSpy_mesh_carve.lap("mesh_carve:101")
				var w1: Vector3 = cleaned[k]
				LapSpy_mesh_carve.lap("mesh_carve:102")
				var w2: Vector3 = cleaned[k + 1]
				LapSpy_mesh_carve.lap("mesh_carve:103")
				if _weights_area(w0, w1, w2, da, db, dc) <= 1e-10:
					LapSpy_mesh_carve.lap("mesh_carve:104")
					continue
				LapSpy_mesh_carve.lap("mesh_carve:105")
				kept.append(chain[0])
				LapSpy_mesh_carve.lap("mesh_carve:106")
				kept.append(chain[k])
				LapSpy_mesh_carve.lap("mesh_carve:107")
				kept.append(chain[k + 1])
			LapSpy_mesh_carve.lap("mesh_carve:108")
			if lip > 0.0:
				LapSpy_mesh_carve.lap("mesh_carve:109")
				_turn_in(out, channels, kept, chain, xform, volumes, (dc - da).cross(db - da).normalized() * lip)
	LapSpy_mesh_carve.lap("mesh_carve:110")
	out[Mesh.ARRAY_INDEX] = kept
	LapSpy_mesh_carve.lap("mesh_carve:111")
	return out

static func _all_planes(volumes: Array[Array], splits: Array[Plane]) -> Array[Plane]:
	LapSpy_mesh_carve.lap("mesh_carve:114")
	var planes: Array[Plane] = []
	LapSpy_mesh_carve.lap("mesh_carve:115")
	for volume: Array in volumes:
		LapSpy_mesh_carve.lap("mesh_carve:116")
		for plane: Plane in volume:
			LapSpy_mesh_carve.lap("mesh_carve:117")
			planes.append(plane)
	LapSpy_mesh_carve.lap("mesh_carve:118")
	planes.append_array(splits)
	LapSpy_mesh_carve.lap("mesh_carve:119")
	return planes

static func _volume_masks(volumes: Array[Array]) -> PackedInt64Array:
	LapSpy_mesh_carve.lap("mesh_carve:122")
	var masks := PackedInt64Array()
	LapSpy_mesh_carve.lap("mesh_carve:123")
	var first: int = 0
	LapSpy_mesh_carve.lap("mesh_carve:124")
	for volume: Array in volumes:
		LapSpy_mesh_carve.lap("mesh_carve:125")
		masks.append(((1 << volume.size()) - 1) << first)
		LapSpy_mesh_carve.lap("mesh_carve:126")
		first += volume.size()
	LapSpy_mesh_carve.lap("mesh_carve:127")
	return masks

static func _sides(points: PackedVector3Array, planes: Array[Plane]) -> Array[PackedInt64Array]:
	LapSpy_mesh_carve.lap("mesh_carve:130")
	var over := PackedInt64Array()
	LapSpy_mesh_carve.lap("mesh_carve:131")
	var under := PackedInt64Array()
	LapSpy_mesh_carve.lap("mesh_carve:132")
	var near := PackedInt64Array()
	LapSpy_mesh_carve.lap("mesh_carve:133")
	over.resize(points.size())
	LapSpy_mesh_carve.lap("mesh_carve:134")
	under.resize(points.size())
	LapSpy_mesh_carve.lap("mesh_carve:135")
	near.resize(points.size())
	LapSpy_mesh_carve.lap("mesh_carve:136")
	for k: int in range(mini(planes.size(), MASKED)):
		LapSpy_mesh_carve.lap("mesh_carve:137")
		var plane: Plane = planes[k]
		LapSpy_mesh_carve.lap("mesh_carve:138")
		var bit: int = 1 << k
		LapSpy_mesh_carve.lap("mesh_carve:139")
		for i: int in range(points.size()):
			LapSpy_mesh_carve.lap("mesh_carve:140")
			var distance: float = plane.distance_to(points[i])
			LapSpy_mesh_carve.lap("mesh_carve:141")
			if distance > 0.0:
				LapSpy_mesh_carve.lap("mesh_carve:142")
				over[i] |= bit
			elif distance < 0.0:
				LapSpy_mesh_carve.lap("mesh_carve:144")
				under[i] |= bit
			LapSpy_mesh_carve.lap("mesh_carve:145")
			if absf(distance) <= EDGE:
				LapSpy_mesh_carve.lap("mesh_carve:146")
				near[i] |= bit
	LapSpy_mesh_carve.lap("mesh_carve:147")
	return [over, under, near]

static func _turn_in(out: Array, channels: Array[int], kept: PackedInt32Array, chain: Array[int], xform: Transform3D, volumes: Array[Array], depth: Vector3) -> void:
	LapSpy_mesh_carve.lap("mesh_carve:150")
	var vertices: PackedVector3Array = out[Mesh.ARRAY_VERTEX]
	LapSpy_mesh_carve.lap("mesh_carve:151")
	var points: Array[Vector3] = []
	LapSpy_mesh_carve.lap("mesh_carve:152")
	var middle := Vector3.ZERO
	LapSpy_mesh_carve.lap("mesh_carve:153")
	for index: int in chain:
		LapSpy_mesh_carve.lap("mesh_carve:154")
		points.append(xform * vertices[index])
		LapSpy_mesh_carve.lap("mesh_carve:155")
		middle += points[-1] / chain.size()
	LapSpy_mesh_carve.lap("mesh_carve:156")
	for volume: Array in volumes:
		LapSpy_mesh_carve.lap("mesh_carve:157")
		for plane: Plane in volume:
			LapSpy_mesh_carve.lap("mesh_carve:158")
			var inward: Vector3 = -depth.slide(plane.normal)
			LapSpy_mesh_carve.lap("mesh_carve:159")
			if plane.distance_to(middle) >= -EDGE or inward.length() < depth.length() * LIP_SLANT:
				LapSpy_mesh_carve.lap("mesh_carve:160")
				continue
			LapSpy_mesh_carve.lap("mesh_carve:161")
			inward = inward.normalized() * depth.length()
			LapSpy_mesh_carve.lap("mesh_carve:162")
			for i: int in range(chain.size()):
				LapSpy_mesh_carve.lap("mesh_carve:163")
				var j: int = (i + 1) % chain.size()
				LapSpy_mesh_carve.lap("mesh_carve:164")
				if _on_edge(points[i], points[j], plane, volume):
					LapSpy_mesh_carve.lap("mesh_carve:165")
					var strip: Array[int] = [chain[i], chain[j], _moved(out, channels, chain[j], xform, inward), _moved(out, channels, chain[i], xform, inward)]
					LapSpy_mesh_carve.lap("mesh_carve:166")
					if inward.cross(points[j] - points[i]).dot(plane.normal) < 0.0:
						LapSpy_mesh_carve.lap("mesh_carve:167")
						strip.reverse()
					LapSpy_mesh_carve.lap("mesh_carve:168")
					kept.append_array([strip[0], strip[1], strip[2], strip[0], strip[2], strip[3]])

static func _on_edge(a: Vector3, b: Vector3, plane: Plane, volume: Array) -> bool:
	LapSpy_mesh_carve.lap("mesh_carve:171")
	if absf(plane.distance_to(a)) > EDGE or absf(plane.distance_to(b)) > EDGE:
		LapSpy_mesh_carve.lap("mesh_carve:172")
		return false
	LapSpy_mesh_carve.lap("mesh_carve:173")
	return volume.all(func(other: Plane) -> bool: return other == plane or maxf(other.distance_to(a), other.distance_to(b)) > EDGE)

static func _moved(out: Array, channels: Array[int], index: int, xform: Transform3D, by: Vector3) -> int:
	LapSpy_mesh_carve.lap("mesh_carve:176")
	for channel: int in channels:
		LapSpy_mesh_carve.lap("mesh_carve:177")
		if channel != Mesh.ARRAY_VERTEX:
			LapSpy_mesh_carve.lap("mesh_carve:178")
			_append_channel(out, out, channel, index, index, index, Vector3.RIGHT)
	LapSpy_mesh_carve.lap("mesh_carve:179")
	var vertices: PackedVector3Array = out[Mesh.ARRAY_VERTEX]
	LapSpy_mesh_carve.lap("mesh_carve:180")
	vertices.append(vertices[index] + xform.basis.inverse() * by)
	LapSpy_mesh_carve.lap("mesh_carve:181")
	out[Mesh.ARRAY_VERTEX] = vertices
	LapSpy_mesh_carve.lap("mesh_carve:182")
	return vertices.size() - 1

static func _pieces(volumes: Array[Array], splits: Array[Plane], da: Vector3, db: Vector3, dc: Vector3) -> Array:
	LapSpy_mesh_carve.lap("mesh_carve:185")
	var pieces: Array = [[Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)]]
	LapSpy_mesh_carve.lap("mesh_carve:186")
	for volume: Array in volumes:
		LapSpy_mesh_carve.lap("mesh_carve:187")
		if volume.any(func(plane: Plane) -> bool: return _reach(plane, da, db, dc).y <= 0.0):
			LapSpy_mesh_carve.lap("mesh_carve:188")
			continue
		LapSpy_mesh_carve.lap("mesh_carve:189")
		var next: Array = []
		LapSpy_mesh_carve.lap("mesh_carve:190")
		for polygon: Array in pieces:
			LapSpy_mesh_carve.lap("mesh_carve:191")
			var remaining: Array = polygon
			LapSpy_mesh_carve.lap("mesh_carve:192")
			for plane: Plane in volume:
				LapSpy_mesh_carve.lap("mesh_carve:193")
				var cut: Array = _clip_polygon(remaining, plane, da, db, dc, false)
				LapSpy_mesh_carve.lap("mesh_carve:194")
				if cut.size() >= 3:
					LapSpy_mesh_carve.lap("mesh_carve:195")
					next.append(cut)
				LapSpy_mesh_carve.lap("mesh_carve:196")
				remaining = _clip_polygon(remaining, plane, da, db, dc, true)
				LapSpy_mesh_carve.lap("mesh_carve:197")
				if remaining.size() < 3:
					LapSpy_mesh_carve.lap("mesh_carve:198")
					break
		LapSpy_mesh_carve.lap("mesh_carve:199")
		pieces = next
		LapSpy_mesh_carve.lap("mesh_carve:200")
		if pieces.is_empty():
			LapSpy_mesh_carve.lap("mesh_carve:201")
			return pieces
	LapSpy_mesh_carve.lap("mesh_carve:202")
	for plane: Plane in splits:
		LapSpy_mesh_carve.lap("mesh_carve:203")
		var reach: Vector2 = _reach(plane, da, db, dc)
		LapSpy_mesh_carve.lap("mesh_carve:204")
		if reach.x >= 0.0 or reach.y <= 0.0:
			LapSpy_mesh_carve.lap("mesh_carve:205")
			continue
		LapSpy_mesh_carve.lap("mesh_carve:206")
		var next: Array = []
		LapSpy_mesh_carve.lap("mesh_carve:207")
		for polygon: Array in pieces:
			LapSpy_mesh_carve.lap("mesh_carve:208")
			for inside: bool in [false, true]:
				LapSpy_mesh_carve.lap("mesh_carve:209")
				var part: Array = _clip_polygon(polygon, plane, da, db, dc, inside)
				LapSpy_mesh_carve.lap("mesh_carve:210")
				if part.size() >= 3:
					LapSpy_mesh_carve.lap("mesh_carve:211")
					next.append(part)
		LapSpy_mesh_carve.lap("mesh_carve:212")
		pieces = next
	LapSpy_mesh_carve.lap("mesh_carve:213")
	return pieces

static func _reach(plane: Plane, da: Vector3, db: Vector3, dc: Vector3) -> Vector2:
	LapSpy_mesh_carve.lap("mesh_carve:216")
	var a: float = plane.distance_to(da)
	LapSpy_mesh_carve.lap("mesh_carve:217")
	var b: float = plane.distance_to(db)
	LapSpy_mesh_carve.lap("mesh_carve:218")
	var c: float = plane.distance_to(dc)
	LapSpy_mesh_carve.lap("mesh_carve:219")
	return Vector2(minf(a, minf(b, c)), maxf(a, maxf(b, c)))

static func _clip_polygon(polygon: Array, plane: Plane, da: Vector3, db: Vector3, dc: Vector3, inside: bool) -> Array:
	LapSpy_mesh_carve.lap("mesh_carve:222")
	var result: Array = []
	LapSpy_mesh_carve.lap("mesh_carve:223")
	if polygon.is_empty():
		LapSpy_mesh_carve.lap("mesh_carve:224")
		return result
	LapSpy_mesh_carve.lap("mesh_carve:225")
	var previous: Vector3 = polygon[polygon.size() - 1]
	LapSpy_mesh_carve.lap("mesh_carve:226")
	var previous_d: float = plane.distance_to(_deck_point(previous, da, db, dc))
	LapSpy_mesh_carve.lap("mesh_carve:227")
	var previous_in: bool = previous_d > 0.0 if inside else previous_d <= 0.0
	LapSpy_mesh_carve.lap("mesh_carve:228")
	for value: Variant in polygon:
		LapSpy_mesh_carve.lap("mesh_carve:229")
		var current: Vector3 = value
		LapSpy_mesh_carve.lap("mesh_carve:230")
		var distance: float = plane.distance_to(_deck_point(current, da, db, dc))
		LapSpy_mesh_carve.lap("mesh_carve:231")
		var within: bool = distance > 0.0 if inside else distance <= 0.0
		LapSpy_mesh_carve.lap("mesh_carve:232")
		if within:
			LapSpy_mesh_carve.lap("mesh_carve:233")
			if not previous_in:
				LapSpy_mesh_carve.lap("mesh_carve:234")
				var entering: float = previous_d / (previous_d - distance)
				LapSpy_mesh_carve.lap("mesh_carve:235")
				result.append(previous.lerp(current, entering))
			LapSpy_mesh_carve.lap("mesh_carve:236")
			result.append(current)
		elif previous_in:
			LapSpy_mesh_carve.lap("mesh_carve:238")
			var leaving: float = previous_d / (previous_d - distance)
			LapSpy_mesh_carve.lap("mesh_carve:239")
			result.append(previous.lerp(current, leaving))
		LapSpy_mesh_carve.lap("mesh_carve:240")
		previous = current
		LapSpy_mesh_carve.lap("mesh_carve:241")
		previous_d = distance
		LapSpy_mesh_carve.lap("mesh_carve:242")
		previous_in = within
	LapSpy_mesh_carve.lap("mesh_carve:243")
	return result

static func _deck_point(weights: Vector3, da: Vector3, db: Vector3, dc: Vector3) -> Vector3:
	LapSpy_mesh_carve.lap("mesh_carve:246")
	return da * weights.x + db * weights.y + dc * weights.z

static func _weights_area(w0: Vector3, w1: Vector3, w2: Vector3, da: Vector3, db: Vector3, dc: Vector3) -> float:
	LapSpy_mesh_carve.lap("mesh_carve:249")
	var a: Vector3 = _deck_point(w0, da, db, dc)
	LapSpy_mesh_carve.lap("mesh_carve:250")
	var b: Vector3 = _deck_point(w1, da, db, dc)
	LapSpy_mesh_carve.lap("mesh_carve:251")
	var c: Vector3 = _deck_point(w2, da, db, dc)
	LapSpy_mesh_carve.lap("mesh_carve:252")
	return (b - a).cross(c - a).length() * 0.5

static func _clean_polygon(polygon: Array, da: Vector3, db: Vector3, dc: Vector3) -> Array:
	LapSpy_mesh_carve.lap("mesh_carve:255")
	var result: Array = []
	LapSpy_mesh_carve.lap("mesh_carve:256")
	for value: Variant in polygon:
		LapSpy_mesh_carve.lap("mesh_carve:257")
		var weights: Vector3 = value
		LapSpy_mesh_carve.lap("mesh_carve:258")
		if result.is_empty() or _deck_point(result[result.size() - 1], da, db, dc).distance_squared_to(
				_deck_point(weights, da, db, dc)) > 1e-12:
			LapSpy_mesh_carve.lap("mesh_carve:260")
			result.append(weights)
	LapSpy_mesh_carve.lap("mesh_carve:261")
	if result.size() > 1 and _deck_point(result[0], da, db, dc).distance_squared_to(
			_deck_point(result[result.size() - 1], da, db, dc)) <= 1e-12:
		LapSpy_mesh_carve.lap("mesh_carve:263")
		result.pop_back()
	LapSpy_mesh_carve.lap("mesh_carve:264")
	return result

static func _vertex_index(out: Array, source: Array, channels: Array[int], value: Variant,
		ia: int, ib: int, ic: int, pa: Vector3, pb: Vector3, pc: Vector3) -> int:
	LapSpy_mesh_carve.lap("mesh_carve:268")
	var weights: Vector3 = value
	LapSpy_mesh_carve.lap("mesh_carve:269")
	if weights.x >= 1.0 - 1e-7 and absf(weights.y) <= 1e-7 and absf(weights.z) <= 1e-7:
		LapSpy_mesh_carve.lap("mesh_carve:270")
		return ia
	LapSpy_mesh_carve.lap("mesh_carve:271")
	if weights.y >= 1.0 - 1e-7 and absf(weights.x) <= 1e-7 and absf(weights.z) <= 1e-7:
		LapSpy_mesh_carve.lap("mesh_carve:272")
		return ib
	LapSpy_mesh_carve.lap("mesh_carve:273")
	if weights.z >= 1.0 - 1e-7 and absf(weights.x) <= 1e-7 and absf(weights.y) <= 1e-7:
		LapSpy_mesh_carve.lap("mesh_carve:274")
		return ic
	LapSpy_mesh_carve.lap("mesh_carve:275")
	var index: int = (out[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	LapSpy_mesh_carve.lap("mesh_carve:276")
	var vertices: PackedVector3Array = out[Mesh.ARRAY_VERTEX]
	LapSpy_mesh_carve.lap("mesh_carve:277")
	vertices.append(pa * weights.x + pb * weights.y + pc * weights.z)
	LapSpy_mesh_carve.lap("mesh_carve:278")
	out[Mesh.ARRAY_VERTEX] = vertices
	LapSpy_mesh_carve.lap("mesh_carve:279")
	for channel: int in channels:
		LapSpy_mesh_carve.lap("mesh_carve:280")
		if channel == Mesh.ARRAY_VERTEX:
			LapSpy_mesh_carve.lap("mesh_carve:281")
			continue
		LapSpy_mesh_carve.lap("mesh_carve:282")
		_append_channel(out, source, channel, ia, ib, ic, weights)
	LapSpy_mesh_carve.lap("mesh_carve:283")
	return index

static func _append_channel(out: Array, source: Array, channel: int, ia: int, ib: int, ic: int, weights: Vector3) -> void:
	LapSpy_mesh_carve.lap("mesh_carve:286")
	var given: Variant = source[channel]
	LapSpy_mesh_carve.lap("mesh_carve:287")
	match channel:
		Mesh.ARRAY_NORMAL:
			LapSpy_mesh_carve.lap("mesh_carve:289")
			var normals: PackedVector3Array = given
			LapSpy_mesh_carve.lap("mesh_carve:290")
			var blended: Vector3 = normals[ia] * weights.x + normals[ib] * weights.y + normals[ic] * weights.z
			LapSpy_mesh_carve.lap("mesh_carve:291")
			if blended.length_squared() > 1e-12:
				LapSpy_mesh_carve.lap("mesh_carve:292")
				blended = blended.normalized()
			LapSpy_mesh_carve.lap("mesh_carve:293")
			var normal_target: PackedVector3Array = out[channel]
			LapSpy_mesh_carve.lap("mesh_carve:294")
			normal_target.append(blended)
			LapSpy_mesh_carve.lap("mesh_carve:295")
			out[channel] = normal_target
		Mesh.ARRAY_TANGENT:
			LapSpy_mesh_carve.lap("mesh_carve:297")
			var tangents: PackedFloat32Array = given
			LapSpy_mesh_carve.lap("mesh_carve:298")
			var tangent_target: PackedFloat32Array = out[channel]
			LapSpy_mesh_carve.lap("mesh_carve:299")
			var start: int = tangent_target.size()
			LapSpy_mesh_carve.lap("mesh_carve:300")
			for component: int in range(4):
				LapSpy_mesh_carve.lap("mesh_carve:301")
				tangent_target.append(tangents[ia * 4 + component] * weights.x + tangents[ib * 4 + component] * weights.y
					+ tangents[ic * 4 + component] * weights.z)
			LapSpy_mesh_carve.lap("mesh_carve:303")
			var tangent := Vector3(tangent_target[start], tangent_target[start + 1], tangent_target[start + 2])
			LapSpy_mesh_carve.lap("mesh_carve:304")
			if tangent.length_squared() > 1e-12:
				LapSpy_mesh_carve.lap("mesh_carve:305")
				tangent = tangent.normalized()
				LapSpy_mesh_carve.lap("mesh_carve:306")
				tangent_target[start] = tangent.x
				LapSpy_mesh_carve.lap("mesh_carve:307")
				tangent_target[start + 1] = tangent.y
				LapSpy_mesh_carve.lap("mesh_carve:308")
				tangent_target[start + 2] = tangent.z
			LapSpy_mesh_carve.lap("mesh_carve:309")
			tangent_target[start + 3] = 1.0 if tangent_target[start + 3] >= 0.0 else -1.0
			LapSpy_mesh_carve.lap("mesh_carve:310")
			out[channel] = tangent_target
		Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2:
			LapSpy_mesh_carve.lap("mesh_carve:312")
			var uvs: PackedVector2Array = given
			LapSpy_mesh_carve.lap("mesh_carve:313")
			var uv_target: PackedVector2Array = out[channel]
			LapSpy_mesh_carve.lap("mesh_carve:314")
			uv_target.append(uvs[ia] * weights.x + uvs[ib] * weights.y + uvs[ic] * weights.z)
			LapSpy_mesh_carve.lap("mesh_carve:315")
			out[channel] = uv_target
		Mesh.ARRAY_COLOR:
			LapSpy_mesh_carve.lap("mesh_carve:317")
			var colours: PackedColorArray = given
			LapSpy_mesh_carve.lap("mesh_carve:318")
			var colour_target: PackedColorArray = out[channel]
			LapSpy_mesh_carve.lap("mesh_carve:319")
			var a: Color = colours[ia]
			LapSpy_mesh_carve.lap("mesh_carve:320")
			var b: Color = colours[ib]
			LapSpy_mesh_carve.lap("mesh_carve:321")
			var c: Color = colours[ic]
			LapSpy_mesh_carve.lap("mesh_carve:322")
			colour_target.append(Color(a.r * weights.x + b.r * weights.y + c.r * weights.z,
				a.g * weights.x + b.g * weights.y + c.g * weights.z,
				a.b * weights.x + b.b * weights.y + c.b * weights.z,
				a.a * weights.x + b.a * weights.y + c.a * weights.z))
			LapSpy_mesh_carve.lap("mesh_carve:326")
			out[channel] = colour_target
		_:
			LapSpy_mesh_carve.lap("mesh_carve:328")
			_append_other(out, source, channel, ia, ib, ic, weights)

static func _append_other(out: Array, source: Array, channel: int, ia: int, ib: int, ic: int, weights: Vector3) -> void:
	LapSpy_mesh_carve.lap("mesh_carve:331")
	var given: Variant = source[channel]
	LapSpy_mesh_carve.lap("mesh_carve:332")
	var count: int = (source[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	LapSpy_mesh_carve.lap("mesh_carve:333")
	var chosen: int = ia
	LapSpy_mesh_carve.lap("mesh_carve:334")
	if weights.y >= weights.x and weights.y >= weights.z:
		LapSpy_mesh_carve.lap("mesh_carve:335")
		chosen = ib
	elif weights.z >= weights.x and weights.z >= weights.y:
		LapSpy_mesh_carve.lap("mesh_carve:337")
		chosen = ic
	LapSpy_mesh_carve.lap("mesh_carve:338")
	if given is PackedFloat32Array:
		LapSpy_mesh_carve.lap("mesh_carve:339")
		var floats: PackedFloat32Array = given
		LapSpy_mesh_carve.lap("mesh_carve:340")
		var float_stride: int = floats.size() / count if count > 0 else 0
		LapSpy_mesh_carve.lap("mesh_carve:341")
		var float_target: PackedFloat32Array = out[channel]
		LapSpy_mesh_carve.lap("mesh_carve:342")
		for component: int in range(float_stride):
			LapSpy_mesh_carve.lap("mesh_carve:343")
			float_target.append(floats[ia * float_stride + component] * weights.x + floats[ib * float_stride + component] * weights.y
				+ floats[ic * float_stride + component] * weights.z)
		LapSpy_mesh_carve.lap("mesh_carve:345")
		out[channel] = float_target
	elif given is PackedInt32Array:
		LapSpy_mesh_carve.lap("mesh_carve:347")
		var ints: PackedInt32Array = given
		LapSpy_mesh_carve.lap("mesh_carve:348")
		var int_stride: int = ints.size() / count if count > 0 else 0
		LapSpy_mesh_carve.lap("mesh_carve:349")
		var int_target: PackedInt32Array = out[channel]
		LapSpy_mesh_carve.lap("mesh_carve:350")
		for component: int in range(int_stride):
			LapSpy_mesh_carve.lap("mesh_carve:351")
			int_target.append(ints[chosen * int_stride + component])
		LapSpy_mesh_carve.lap("mesh_carve:352")
		out[channel] = int_target
	elif given is PackedByteArray:
		LapSpy_mesh_carve.lap("mesh_carve:354")
		var bytes: PackedByteArray = given
		LapSpy_mesh_carve.lap("mesh_carve:355")
		var byte_stride: int = bytes.size() / count if count > 0 else 0
		LapSpy_mesh_carve.lap("mesh_carve:356")
		var byte_target: PackedByteArray = out[channel]
		LapSpy_mesh_carve.lap("mesh_carve:357")
		for component: int in range(byte_stride):
			LapSpy_mesh_carve.lap("mesh_carve:358")
			var blended: float = float(bytes[ia * byte_stride + component]) * weights.x + float(bytes[ib * byte_stride + component]) * weights.y
			LapSpy_mesh_carve.lap("mesh_carve:359")
			blended += float(bytes[ic * byte_stride + component]) * weights.z
			LapSpy_mesh_carve.lap("mesh_carve:360")
			byte_target.append(clampi(roundi(blended), 0, 255))
		LapSpy_mesh_carve.lap("mesh_carve:361")
		out[channel] = byte_target
