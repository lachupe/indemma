class_name PropPrefabs
extends RefCounted

const VARIETIES: int = 8
const PART: String = "Prefab"
const NORMAL_STEP: float = 0.0001

class Prefab:
	extends RefCounted
	var parts: Array[MeshInstance3D] = []
	var whole: bool = false
	var place: Transform3D = Transform3D.IDENTITY
	var meta: Dictionary = {}
	var shape_kind: String = ""
	var appearance: String = ""
	var pieces: int = 0

static var _on: int = -1

var _prefabs: Dictionary[String, Prefab] = {}
var _reads: Dictionary[String, int] = {}
var preparing: bool = false
var made: int = 0
var made_late: int = 0
var laid: int = 0
var folded: int = 0
var pieces_folded: int = 0
var parts_made: int = 0
var bytes: int = 0
var _rooms: PackedStringArray = []
var _wanted: Dictionary[String, Array] = {}
var _to_make: Array = []
var instances: int = 0
var _kinds_seen: Dictionary[String, bool] = {}
var _models: Dictionary[String, bool] = {}
var _to_model: PackedStringArray = []
var models_made: int = 0
var _catalogue: WeakRef = null
var _overlay: MapOverlay = null

static func on() -> bool:
	if _on < 0:
		_on = 1 if PerformanceSwitches.live(PerformanceSwitches.PREPARE_PROPS) else 0
	return _on == 1

static func choose(value: bool) -> void:
	_on = 1 if value else 0

static func variety_of(seed: int) -> int:
	return posmod(seed, VARIETIES)

static func build(view: RoomObjectView, kind: String, appearance: String) -> void:
	if not on():
		view.build(kind, appearance)
		return
	MaterialLibrary.prefabs().shape(view, "%s|%s" % [kind, appearance], view.build.bind(kind, appearance))

func shape(view: RoomObjectView, base: String, make: Callable) -> void:
	if _reads.has(base):
		var known: Prefab = _prefabs.get(_keyed(base, view, _reads[base]))
		if known != null and known.whole:
			lay(view, known)
			laid += 1
			return
	view.read = 0
	make.call()
	_reads[base] = view.read
	var key: String = _keyed(base, view, view.read)
	var prefab: Prefab = _prefabs.get(key)
	if prefab == null:
		prefab = fold(view)
		_prefabs[key] = prefab
		made += 1
		if not preparing:
			made_late += 1
	else:
		swap(view, prefab)
	folded += 1

func size() -> int:
	return _prefabs.size()

func _keyed(base: String, view: RoomObjectView, reads: int) -> String:
	var key: String = base
	if reads & RoomObjectView.READ_VARIETY:
		key += "|v%d" % view.variety
	if reads & RoomObjectView.READ_TURN:
		key += "|t%d" % view.turn
	if reads & RoomObjectView.READ_OPENINGS:
		key += "|o%s" % str(view.openings)
	return key

func lay(view: RoomObjectView, prefab: Prefab) -> void:
	view.shape_kind = prefab.shape_kind
	view.appearance = prefab.appearance
	view.transform = prefab.place
	for key: StringName in prefab.meta:
		view.set_meta(key, prefab.meta[key])
	for part: MeshInstance3D in prefab.parts:
		view.add_child(_copy(part))

func swap(view: RoomObjectView, prefab: Prefab) -> void:
	var pieces: Array = []
	var gone: Array[Node] = []
	_gather(view, Transform3D.IDENTITY, pieces, gone)
	for node: Node in gone:
		node.get_parent().remove_child(node)
		node.free()
	for part: MeshInstance3D in prefab.parts:
		view.add_child(_copy(part))

func fold(view: RoomObjectView) -> Prefab:
	var prefab := Prefab.new()
	var pieces: Array = []
	var gone: Array[Node] = []
	_gather(view, Transform3D.IDENTITY, pieces, gone)
	var groups: Dictionary[String, Array] = {}
	var looks: Dictionary[String, Material] = {}
	var small: Dictionary[String, float] = {}
	for entry: Array in pieces:
		var piece: MeshInstance3D = entry[0]
		var place: Transform3D = entry[1]
		var component: Vector3 = piece.get_meta(RoomObjectView.COMPONENT_SIZE, Vector3.ZERO)
		var bounds: AABB = place * (AABB(Vector3.ZERO, component) if piece.has_meta(RoomObjectView.COMPONENT_SIZE) else piece.get_aabb())
		var across: float = maxf(bounds.size.x, maxf(bounds.size.y, bounds.size.z))
		var tiny: bool = across <= PropDetail.PIECE
		for surface: int in piece.mesh.get_surface_count():
			var look: Material = piece.material_override if piece.material_override != null else piece.mesh.surface_get_material(surface)
			var arrays: Array = GpuReadback.arrays(piece.mesh, surface)
			var group: String = "%d|%s|%d" % [look.get_instance_id() if look != null else 0, _format(arrays), int(tiny)]
			if not groups.has(group):
				groups[group] = []
				looks[group] = look
				if tiny:
					small[group] = 0.0
			groups[group].append([piece.mesh, surface, place, arrays])
			if tiny:
				small[group] = maxf(small[group], across)
	pieces_folded += pieces.size()
	prefab.pieces = pieces.size()
	for node: Node in gone:
		node.get_parent().remove_child(node)
		node.free()
	for group: String in groups:
		var part := MeshInstance3D.new()
		part.name = PART
		part.mesh = _merged(groups[group])
		part.material_override = looks[group]
		if small.has(group):
			part.set_meta(RoomObjectView.COMPONENT_SIZE, Vector3.ONE * small[group])
		prefab.parts.append(part)
		parts_made += 1
		bytes += _bytes(part.mesh)
	prefab.whole = view.get_child_count() == 0 and view.get_groups().is_empty()
	prefab.place = view.transform
	prefab.shape_kind = view.shape_kind
	prefab.appearance = view.appearance
	for key: StringName in view.get_meta_list():
		prefab.meta[key] = view.get_meta(key)
	for part: MeshInstance3D in prefab.parts:
		view.add_child(_copy(part))
	return prefab

func _copy(part: MeshInstance3D) -> MeshInstance3D:
	var drawn := MeshInstance3D.new()
	drawn.name = PART
	drawn.mesh = part.mesh
	drawn.material_override = part.material_override
	if part.has_meta(RoomObjectView.COMPONENT_SIZE):
		drawn.set_meta(RoomObjectView.COMPONENT_SIZE, part.get_meta(RoomObjectView.COMPONENT_SIZE))
	return drawn

static func _format(arrays: Array) -> String:
	var bits: String = ""
	for index: int in [Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_INDEX]:
		var value: Variant = arrays[index] if index < arrays.size() else null
		bits += "1" if value != null and not _empty(value) else "0"
	return bits

static func _empty(value: Variant) -> bool:
	if value is PackedVector3Array:
		var points: PackedVector3Array = value
		return points.is_empty()
	if value is PackedVector2Array:
		var spots: PackedVector2Array = value
		return spots.is_empty()
	if value is PackedColorArray:
		var colours: PackedColorArray = value
		return colours.is_empty()
	if value is PackedFloat32Array:
		var numbers: PackedFloat32Array = value
		return numbers.is_empty()
	if value is PackedInt32Array:
		var indices: PackedInt32Array = value
		return indices.is_empty()
	return true

static func _merged(entries: Array) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for entry: Array in entries:
		var shape: Mesh = entry[0]
		var surface: int = entry[1]
		var place: Transform3D = entry[2]
		var arrays: Array = entry[3]
		if _even(place.basis):
			GpuReadback.append(tool, shape, surface, place)
		else:
			tool.append_from(CpuMesh.new([_placed(arrays, place)] as Array[Array], PackedInt32Array([Mesh.PRIMITIVE_TRIANGLES])), 0, Transform3D.IDENTITY)
	return GpuReadback.made(tool)

static func _even(basis: Basis) -> bool:
	var x: float = basis.x.length()
	return absf(basis.y.length() - x) <= NORMAL_STEP * x and absf(basis.z.length() - x) <= NORMAL_STEP * x \
		and absf(basis.x.dot(basis.y)) <= NORMAL_STEP * x * x and absf(basis.x.dot(basis.z)) <= NORMAL_STEP * x * x \
		and absf(basis.y.dot(basis.z)) <= NORMAL_STEP * x * x

static func _placed(arrays: Array, place: Transform3D) -> Array:
	var moved: Array = arrays.duplicate()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	moved[Mesh.ARRAY_VERTEX] = place * points
	var turned := Transform3D(place.basis.inverse().transposed(), Vector3.ZERO)
	if arrays[Mesh.ARRAY_NORMAL] is PackedVector3Array:
		var given: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var normals: PackedVector3Array = turned * given
		for i: int in normals.size():
			normals[i] = normals[i].normalized()
		moved[Mesh.ARRAY_NORMAL] = normals
	if arrays[Mesh.ARRAY_TANGENT] is PackedFloat32Array:
		var given_tangents: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT]
		var tangents: PackedFloat32Array = given_tangents.duplicate()
		for i: int in range(0, tangents.size(), 4):
			var along: Vector3 = (place.basis * Vector3(tangents[i], tangents[i + 1], tangents[i + 2])).normalized()
			tangents[i] = along.x
			tangents[i + 1] = along.y
			tangents[i + 2] = along.z
		moved[Mesh.ARRAY_TANGENT] = tangents
	return moved

static func _bytes(mesh: Mesh) -> int:
	var total: int = 0
	for surface: int in mesh.get_surface_count():
		total += (mesh as ArrayMesh).surface_get_array_len(surface) * 48 + maxi((mesh as ArrayMesh).surface_get_array_index_len(surface), 0) * 4
	return total

func _gather(parent: Node, place: Transform3D, pieces: Array, gone: Array[Node]) -> void:
	for child: Node in parent.get_children():
		if not child is Node3D:
			continue
		var at: Transform3D = place * (child as Node3D).transform
		if _pure(child):
			_collect(child, at, pieces)
			gone.append(child)
		elif _container(child):
			_gather(child, at, pieces, gone)

func _collect(node: Node, place: Transform3D, pieces: Array) -> void:
	if node is MeshInstance3D:
		pieces.append([node, place])
	for child: Node in node.get_children():
		_collect(child, place * (child as Node3D).transform, pieces)

func _pure(node: Node) -> bool:
	if not (_piece(node) or _container(node)):
		return false
	for child: Node in node.get_children():
		if not _pure(child):
			return false
	return true

static func _plain(node: Node, kind: String) -> bool:
	if node.get_class() != kind or node.get_script() != null:
		return false
	for key: StringName in node.get_meta_list():
		if key != RoomObjectView.COMPONENT_SIZE:
			return false
	var spot := node as Node3D
	return spot.visible and not spot.top_level and spot.get_groups().is_empty() and spot.scene_file_path.is_empty() \
		and spot.transform.basis.determinant() > 0.0

static func _container(node: Node) -> bool:
	return _plain(node, "Node3D")

static func _piece(node: Node) -> bool:
	if not _plain(node, "MeshInstance3D"):
		return false
	var piece := node as MeshInstance3D
	var shape: Mesh = piece.mesh
	if shape == null or piece.skin != null or piece.material_overlay != null or piece.transparency != 0.0 \
			or piece.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_ON or piece.layers != 1 \
			or piece.visibility_range_begin != 0.0 or piece.visibility_range_end != 0.0 or piece.extra_cull_margin != 0.0 \
			or piece.lod_bias != 1.0 or piece.ignore_occlusion_culling:
		return false
	if not KitLoad.paths_of(shape).is_empty() or not GpuReadback.source_path(shape).is_empty() or not GpuReadback.at_hand(shape):
		return false
	for surface: int in shape.get_surface_count():
		if piece.get_surface_override_material(surface) != null:
			return false
		if shape is ArrayMesh and (shape as ArrayMesh).surface_get_primitive_type(surface) != Mesh.PRIMITIVE_TRIANGLES:
			return false
	return shape.get_surface_count() > 0

func plan(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	_rooms = PackedStringArray(catalogue.rooms.keys())
	_rooms.reverse()
	_catalogue = weakref(catalogue)
	_overlay = overlay

func planning() -> bool:
	return not _rooms.is_empty() or not _to_make.is_empty() or not _to_model.is_empty()

func prepare_some(until: int) -> bool:
	var held: Object = _catalogue.get_ref() if _catalogue != null else null
	var catalogue: MapCatalogue = held as MapCatalogue
	while not _rooms.is_empty() and catalogue != null and _overlay != null:
		_want_room(catalogue, _rooms[_rooms.size() - 1])
		_rooms.resize(_rooms.size() - 1)
		if _rooms.is_empty():
			for key: String in _wanted:
				_to_make.append(_wanted[key])
			_to_make.reverse()
			_to_model = PackedStringArray(_models.keys())
		if until >= 0 and Time.get_ticks_usec() >= until:
			return false
	_rooms.clear()
	preparing = true
	while not _to_make.is_empty():
		var wanted: Array = _to_make.pop_back()
		var view := RoomObjectView.new()
		var variety: int = wanted[2]
		view.variety = variety
		var base: String = "%s|%s" % [wanted[0], wanted[1]]
		shape(view, base, view.build.bind(str(wanted[0]), str(wanted[1])))
		view.free()
		var reads: int = _reads.get(base, 0)
		if variety == 0 and reads & RoomObjectView.READ_VARIETY:
			for other: int in range(VARIETIES - 1, 0, -1):
				_to_make.append([wanted[0], wanted[1], other])
		if until >= 0 and Time.get_ticks_usec() >= until:
			preparing = false
			return false
	preparing = false
	while not _to_model.is_empty():
		var model: String = _to_model[_to_model.size() - 1]
		_to_model.resize(_to_model.size() - 1)
		if NatureMeshes.mesh(model) != null:
			models_made += 1
		if until >= 0 and Time.get_ticks_usec() >= until:
			return false
	_overlay = null
	return true

func wanted() -> int:
	return _wanted.size()

func _want_room(catalogue: MapCatalogue, id: String) -> void:
	for item: Dictionary in _overlay.room_items(catalogue, id, false):
		var name: String = str(item.get("prop", ""))
		var spec: Dictionary = TypedRead.dict_of(PropNames.kinds().get(PropNames.kind_of(name), {}))
		if spec.is_empty():
			continue
		if not _kinds_seen.has(PropNames.kind_of(name)):
			_kinds_seen[PropNames.kind_of(name)] = true
			_name_models(spec)
		var looks: Array[String] = [PropNames.appearance_of(name)]
		for look: String in TypedRead.dict_of(spec.get("appearances", {})):
			if not look in looks:
				looks.append(look)
		for look: String in looks:
			for kind: String in procedural_of(spec, look):
				instances += int(look == looks[0])
				var key: String = "%s|%s" % [kind, look]
				if not _wanted.has(key):
					_wanted[key] = [kind, look, 0]

func _name_models(value: Variant) -> void:
	if value is Dictionary:
		var found: Dictionary = value
		for key: Variant in found:
			if str(key) == "piece" and found[key] is String and NatureKit.has(str(found[key])):
				_models[str(found[key])] = true
			elif str(key) == "any" and found[key] is Array:
				for model: Variant in TypedRead.arr_of(found[key]):
					var named: String = PropLooks.model_name(model)
					if NatureKit.has(named):
						_models[named] = true
			else:
				_name_models(found[key])
	elif value is Array:
		for each: Variant in TypedRead.arr_of(value):
			_name_models(each)

static func procedural_of(spec: Dictionary, appearance: String) -> Array[String]:
	var swaps: Dictionary = TypedRead.dict_of(TypedRead.dict_of(spec.get("appearances", {})).get(appearance, {}))
	var pieces: Array = TypedRead.arr_of(spec.get("pieces", []))
	if swaps.get("pieces") is Array:
		pieces = TypedRead.arr_of(swaps["pieces"])
		swaps = {}
	if swaps.get("add") is Array:
		pieces = pieces + TypedRead.arr_of(swaps["add"])
	var found: Array[String] = []
	for entry: Variant in pieces:
		if not entry is Dictionary:
			continue
		var given: Dictionary = entry
		var piece: Dictionary = given.duplicate()
		piece.merge(swaps, true)
		if swaps.get("of") is Dictionary:
			piece.merge(TypedRead.dict_of(TypedRead.dict_of(swaps["of"]).get(str(given.get("piece", "")), {})), true)
		if swaps.has("piece"):
			continue
		if piece.has("procedural") and not str(piece["procedural"]) in found:
			found.append(str(piece["procedural"]))
	return found

static func said() -> String:
	if not on():
		return ""
	var held: PropPrefabs = MaterialLibrary.prefabs()
	return "; %d prop prefabs, %d parts, %.1f MB (%d made late), %d prop models" % [held.size(), held.parts_made, held.bytes / 1048576.0, held.made_late, held.models_made]

func counts() -> Dictionary:
	return {"prefabs": size(), "wanted": _wanted.size(), "instances": instances, "made": made, "made_late": made_late, "laid": laid,
		"folded": folded, "pieces_folded": pieces_folded, "parts": parts_made, "mb": snappedf(bytes / 1048576.0, 0.01), "models": _models.size(), "models_made": models_made,
		"whole": _wholes()}

func _wholes() -> int:
	var found: int = 0
	for key: String in _prefabs:
		found += int(_prefabs[key].whole)
	return found
