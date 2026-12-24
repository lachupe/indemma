class_name BridgeModel
extends RefCounted

const LOOK: String = "model:"
const BOARDWALK := "mud_boardwalk"
const Boardwalk = preload("res://src/runtime/rooms/mud_boardwalk.gd")
const HIGH := "high_masonry_span"
const HighBridge = preload("res://src/runtime/rooms/high_bridge.gd")
const SINK: float = 0.03
const WALK: String = "walk"
const CORNER_PIECES: Array[String] = ["ks2_dwarven_causeway_corner", "dwarven_causeway_bend"]
const JUNCTION_PIECES: Array[String] = ["dwarven_causeway_tee"]
const FIT_ARCH: String = "arch_span"
const PROFILE: StringName = &"bridge_road_profile"
const INTERVALS := 32
const ROAD_SHARE := 0.95
const FIT_SCALE: String = "model_scale"
const FIT_YAW: String = "model_yaw"
const FIT_SLOT: String = "model_fit"
const NODE: String = "BridgeModelDeck"
const OPENINGS: StringName = &"deck_openings"

static func piece_of(look: String) -> String:
	return look.trim_prefix(LOOK) if look.begins_with(LOOK) else ""

static func owns(holder: Node) -> bool:
	return holder != null and holder.get_node_or_null(NODE) != null

static func stands(appearance: String, slot: Dictionary) -> bool:
	var turn: int = int(slot.get("turn", 0))
	var piece: String = piece_of(appearance)
	if (turn != 0) != (piece in CORNER_PIECES):
		return false
	if piece in JUNCTION_PIECES and arms_of(TypedRead.arr(slot, "openings")).size() != 1:
		return false
	if not piece.is_empty():
		if piece in [HIGH, BOARDWALK]:
			return true
		return NatureMeshes.mesh(piece) != null and not walk_of(piece).is_empty()
	return appearance == "rope" and (slot.get("openings", []) as Array).is_empty() and NatureMeshes.mesh(RopeBridgeModel.PIECE) != null

static func stand(appearance: String, holder: Node3D, turn: int = 0, fit: Dictionary = {}) -> Node3D:
	if piece_of(appearance).is_empty():
		return RopeBridgeModel.make()
	var deck: Node3D = make_corner(piece_of(appearance), turn) if piece_of(appearance) in CORNER_PIECES \
			else make_junction(piece_of(appearance), TypedRead.arr(fit, "openings")) if piece_of(appearance) in JUNCTION_PIECES \
			else make(piece_of(appearance), float(fit.get(FIT_SCALE, 1.0)), deg_to_rad(float(fit.get(FIT_YAW, 0.0))), bool(fit.get(FIT_ARCH, false)), float(fit.get("bed_drop", 0.0)), TypedRead.arr(fit, "landings"), TypedRead.arr(fit, "openings"))
	holder.set_meta(ObjectBridges.WIDTH_META, deck.get_meta(ObjectBridges.WIDTH_META))
	holder.set_meta(OPENINGS, TypedRead.arr(fit, "openings"))
	if deck.has_meta(ObjectBridges.RECT_META):
		holder.set_meta(ObjectBridges.RECT_META, deck.get_meta(ObjectBridges.RECT_META))
	else:
		holder.remove_meta(ObjectBridges.RECT_META)
	return deck

static func walk_of(piece: String) -> Dictionary:
	var walk: Variant = ImportedPieces.row(piece).get(WALK, {})
	return walk if walk is Dictionary else {}

static func make(piece: String, grown: float = 1.0, yaw: float = 0.0, arch := false, bed_drop := 0.0, landings: Array = [], openings: Array = []) -> Node3D:
	if piece in [HIGH, BOARDWALK]:
		var span := Node3D.new()
		span.name = NODE
		span.set_meta(OPENINGS, openings)
		var drop := maxf(Grid.LEVEL_HEIGHT, bed_drop) + BridgeAbutment.FOOT
		if piece == BOARDWALK:
			Boardwalk.build(span, drop, landings)
		else:
			HighBridge.build(span, drop)
		return span
	var mesh: Mesh = NatureMeshes.mesh(piece)
	var walk: Dictionary = walk_of(piece)
	if mesh == null or walk.is_empty():
		return null
	var box: AABB = mesh.get_aabb()
	var drawn := MeshInstance3D.new()
	drawn.name = "BridgeModel"
	drawn.mesh = mesh
	var along_z: bool = box.size.z > box.size.x
	var along_axis: Vector3 = Vector3.BACK if along_z else Vector3.RIGHT
	var across_axis: Vector3 = Vector3.RIGHT if along_z else Vector3.BACK
	drawn.rotation.y = (PI / 2 if along_z else 0.0) + yaw
	drawn.scale = Vector3.ONE * grown
	var deck := Node3D.new()
	var profile := road_profile(mesh) if arch and grown == 1.0 and yaw == 0.0 else PackedFloat32Array()
	var seat: float
	if profile.is_empty():
		seat = (box.position.y + TypedRead.num(walk, "top")) * grown
	else:
		var factor := ObjectBridges.DECK_LENGTH / (ROAD_SHARE * maxf(box.size.x, box.size.z))
		drawn.scale = Vector3(1, 1, factor) if along_z else Vector3(factor, 1, 1)
		seat = (profile[0] + profile[-1]) * 0.5
		profile = profile.duplicate()
		for i: int in profile.size():
			profile[i] -= seat
		deck.set_meta(PROFILE, profile)
	var road: Vector3 = drawn.transform.basis * (box.get_center() + across_axis * TypedRead.num(walk, "across"))
	drawn.position = Vector3(-road.x, -seat - SINK, -road.z)
	var width: float = TypedRead.num(walk, "width") * grown
	if not openings.is_empty():
		drawn.mesh = clip_openings(mesh, drawn.transform, DeckSpans.edge_openings(openings, width), width)
	deck.name = NODE
	deck.add_child(drawn)
	DeckSpans.build_arms(deck, str(DeckArms.MODEL_LOOKS.get(piece, "stone")), openings, width)
	deck.set_meta(OPENINGS, openings)
	var level: Array = walk.get("level", []) as Array
	deck.set_meta(ObjectBridges.WIDTH_META, width)
	if level.size() == 2:
		var from: float = (drawn.transform.basis * (along_axis * float(level[0]))).x
		var to: float = (drawn.transform.basis * (along_axis * float(level[1]))).x
		deck.set_meta(ObjectBridges.RECT_META, Rect2(minf(from, to), -width / 2.0, absf(to - from), width))
	return deck

static func arms_of(openings: Array) -> Array[Vector3]:
	var arms: Array[Vector3] = []
	for row: Vector3 in openings:
		if DeckSpans.is_arm(row):
			arms.append(row)
	return arms

static func make_junction(piece: String, openings: Array) -> Node3D:
	var mesh: Mesh = NatureMeshes.mesh(piece)
	var arms: Array[Vector3] = arms_of(openings)
	if mesh == null or arms.size() != 1:
		return null
	var drawn := MeshInstance3D.new()
	drawn.name = "BridgeModel"
	drawn.mesh = mesh
	drawn.rotation.y = 0.0 if arms[0].z > 0.0 else PI
	drawn.position = Vector3(0, -(mesh.get_aabb().position.y + TypedRead.num(walk_of(piece), "top")) - SINK, 0)
	var deck := Node3D.new()
	deck.name = NODE
	deck.add_child(drawn)
	deck.set_meta(ObjectBridges.WIDTH_META, TypedRead.num(walk_of(piece), "width"))
	deck.set_meta(OPENINGS, openings)
	return deck

static func make_corner(piece: String, turn: int) -> Node3D:
	var mesh: Mesh = NatureMeshes.mesh(piece)
	if mesh == null:
		return null
	var drawn := MeshInstance3D.new()
	drawn.name = "BridgeModel"
	drawn.mesh = mesh
	if turn < 0:
		drawn.scale = Vector3(1, 1, -1)
	drawn.position = Vector3(0, -(mesh.get_aabb().position.y + TypedRead.num(walk_of(piece), "top")) - SINK, 0)
	var deck := Node3D.new()
	deck.name = NODE
	deck.add_child(drawn)
	deck.set_meta(ObjectBridges.WIDTH_META, WayShape.deck_width())
	deck.set_meta(OPENINGS, [])
	return deck

static func clip_openings(mesh: Mesh, xform: Transform3D, openings: Array, width: float) -> Mesh:
	var result := ArrayMesh.new()
	var limit: float = width * 0.5 - 0.05
	for surface: int in range(mesh.get_surface_count()):
		var arrays: Array = GpuReadback.arrays(mesh, surface)
		if arrays.is_empty() or not arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array:
			continue
		var primitive: int = Mesh.PRIMITIVE_TRIANGLES
		if mesh is ArrayMesh:
			primitive = (mesh as ArrayMesh).surface_get_primitive_type(surface)
		var out: Array = arrays
		if primitive == Mesh.PRIMITIVE_TRIANGLES and not openings.is_empty():
			out = arrays.duplicate(true)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] is PackedInt32Array else PackedInt32Array()
			var count: int = indices.size() if not indices.is_empty() else vertices.size()
			var kept := PackedInt32Array()
			var channels: Array[int] = []
			for channel: int in range(Mesh.ARRAY_MAX):
				if channel != Mesh.ARRAY_INDEX and arrays[channel] != null:
					channels.append(channel)
			for i: int in range(0, count - 2, 3):
				var ia: int = indices[i] if not indices.is_empty() else i
				var ib: int = indices[i + 1] if not indices.is_empty() else i + 1
				var ic: int = indices[i + 2] if not indices.is_empty() else i + 2
				var pa: Vector3 = vertices[ia]
				var pb: Vector3 = vertices[ib]
				var pc: Vector3 = vertices[ic]
				var da: Vector3 = xform * pa
				var db: Vector3 = xform * pb
				var dc: Vector3 = xform * pc
				var pieces: Array = [[Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)]]
				for opening: Variant in openings:
					var row: Vector3 = opening
					var side: float = signf(row.z)
					var next: Array = []
					for polygon: Array in pieces:
						var remaining: Array = polygon
						for plane: int in range(4):
							var cut: Array = _clip_polygon(remaining, plane, row, side, limit, da, db, dc, false)
							if cut.size() >= 3:
								next.append(cut)
							remaining = _clip_polygon(remaining, plane, row, side, limit, da, db, dc, true)
							if remaining.size() < 3:
								break
					pieces = next
					if pieces.is_empty():
						break
				for polygon: Array in pieces:
					var cleaned: Array = _clean_polygon(polygon, da, db, dc)
					if cleaned.size() < 3:
						continue
					var chain: Array[int] = []
					for weights: Variant in cleaned:
						chain.append(_vertex_index(out, arrays, channels, weights, ia, ib, ic, pa, pb, pc))
					for k: int in range(1, cleaned.size() - 1):
						var w0: Vector3 = cleaned[0]
						var w1: Vector3 = cleaned[k]
						var w2: Vector3 = cleaned[k + 1]
						if _weights_area(w0, w1, w2, da, db, dc) <= 1e-10:
							continue
						kept.append(chain[0])
						kept.append(chain[k])
						kept.append(chain[k + 1])
			if kept.is_empty():
				continue
			out[Mesh.ARRAY_INDEX] = kept
		GpuReadback.add_held(result, primitive, out)
		var material: Material = mesh.surface_get_material(surface)
		if material != null:
			result.surface_set_material(result.get_surface_count() - 1, material)
		if mesh is ArrayMesh:
			var surface_name: String = (mesh as ArrayMesh).surface_get_name(surface)
			if not surface_name.is_empty():
				result.surface_set_name(result.get_surface_count() - 1, surface_name)
	return result if result.get_surface_count() > 0 else mesh

static func _clip_polygon(polygon: Array, plane: int, opening: Vector3, side: float, limit: float,
		da: Vector3, db: Vector3, dc: Vector3, inside: bool) -> Array:
	var result: Array = []
	if polygon.is_empty():
		return result
	var previous: Vector3 = polygon[polygon.size() - 1]
	var previous_d: float = _plane_distance(_deck_point(previous, da, db, dc), plane, opening, side, limit)
	var previous_in: bool = previous_d > 0.0 if inside else previous_d <= 0.0
	for value: Variant in polygon:
		var current: Vector3 = value
		var distance: float = _plane_distance(_deck_point(current, da, db, dc), plane, opening, side, limit)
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

static func _plane_distance(point: Vector3, plane: int, opening: Vector3, side: float, limit: float) -> float:
	match plane:
		0:
			return point.x - opening.x
		1:
			return opening.y - point.x
		2:
			return point.z * side - limit
		_:
			return point.y + 0.6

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

static func road_profile(mesh: Mesh) -> PackedFloat32Array:
	if mesh.has_meta(PROFILE):
		return mesh.get_meta(PROFILE)
	var box := mesh.get_aabb()
	var axis := Vector3.RIGHT if box.size.x >= box.size.z else Vector3.BACK
	var extent := maxf(box.size.x, box.size.z) * ROAD_SHARE
	var profile := PackedFloat32Array()
	profile.resize(INTERVALS + 1)
	var triangles := GpuReadback.triangles(mesh)
	var up := Vector3.UP * (box.size.y + 1.0)
	for k: int in profile.size():
		var centre := box.get_center() + axis * (extent * (float(k) / INTERVALS - 0.5))
		var hit := triangles.intersect_segment(centre + up, centre - up)
		if hit.is_empty():
			profile.clear()
			break
		var point: Vector3 = hit["position"]
		profile[k] = point.y
	if not profile.is_empty() and (absf(profile[0] - profile[-1]) > SINK or profile[INTERVALS >> 1] <= maxf(profile[0], profile[-1])):
		profile.clear()
	mesh.set_meta(PROFILE, profile)
	return profile
