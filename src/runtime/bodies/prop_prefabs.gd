class_name PropPrefabs
extends RefCounted

const VARIETIES: int = 8
const PART: String = "Prefab"
const NORMAL_STEP: float = 0.0001

class Part:
	extends RefCounted
	var mesh: Mesh
	var look: Material
	var small: float = -1.0
	var handed: bool = false
	var place: Transform3D = Transform3D.IDENTITY

class Prefab:
	extends RefCounted
	var parts: Array[Part] = []
	var whole: bool = false
	var place: Transform3D = Transform3D.IDENTITY
	var meta: Dictionary = {}
	var shape_kind: String = ""
	var appearance: String = ""
	var pieces: int = 0

class StagedPart:
	extends RefCounted
	var entries: Array = []
	var look: Material
	var small: float = -1.0
	var built: Array = []
	var tops: PackedFloat32Array = PackedFloat32Array()

class StagedPrefab:
	extends RefCounted
	var key: String = ""
	var prefab: Prefab
	var staged_parts: Array[StagedPart] = []
	var handed_count: int = 0

const HELD: String = "prop_prefabs"

var enabled: int = -1
var _prefabs: Dictionary[String, Prefab] = {}
var _reads: Dictionary[String, int] = {}
var preparing: bool = false
var made: int = 0
var made_late: int = 0
var tops_made: int = 0
var tops_late: int = 0
var laid: int = 0
var folded: int = 0
var pieces_folded: int = 0
var parts_made: int = 0
var bytes: int = 0

static func held() -> PropPrefabs:
	var found := MaterialLibrary.held(HELD) as PropPrefabs
	if found == null:
		found = PropPrefabs.new()
		MaterialLibrary.hold(HELD, found)
	return found

static func on() -> bool:
	var prefabs: PropPrefabs = held()
	if prefabs.enabled < 0:
		prefabs.enabled = 1 if PerformanceSwitches.live(PerformanceSwitches.PREPARE_PROPS) else 0
	return prefabs.enabled == 1

static func choose(value: bool) -> void:
	held().enabled = 1 if value else 0

static func variety_of(seed: int) -> int:
	return posmod(seed, VARIETIES)

static func build(view: RoomObjectView, kind: String, appearance: String) -> void:
	if not on():
		view.build(kind, appearance)
		return
	held().shape(view, "%s|%s" % [kind, appearance], view.build.bind(kind, appearance))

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

func note_tops() -> void:
	tops_made += 1
	if not preparing:
		tops_late += 1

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
	if reads & RoomObjectView.READ_MODEL:
		key += "|m%d" % _model_state(view.model)
	if reads & RoomObjectView.READ_TOP:
		key += "|h%d|c%d" % [roundi(view.hang_top * 20.0), roundi(view.hang_clear * 20.0)]
	return key

static func _model_state(model: Mesh) -> int:
	return 0 if model == null else 1 if KitLoad.is_stand_in(model) else 2

func lay(view: RoomObjectView, prefab: Prefab) -> void:
	view.shape_kind = prefab.shape_kind
	view.appearance = prefab.appearance
	view.transform = prefab.place
	for key: StringName in prefab.meta:
		view.set_meta(key, prefab.meta[key])
	for part: Part in prefab.parts:
		view.add_child(_drawn(part, view))

func swap(view: RoomObjectView, prefab: Prefab) -> void:
	var pieces: Array = []
	var gone: Array[Node] = []
	_gather(view, Transform3D.IDENTITY, pieces, gone)
	for node: Node in gone:
		node.get_parent().remove_child(node)
		node.free()
	for part: Part in prefab.parts:
		view.add_child(_drawn(part, view))

func has_key(key: String) -> bool:
	return _prefabs.has(key)

func record_reads(base: String, view: RoomObjectView) -> String:
	_reads[base] = view.read
	return _keyed(base, view, view.read)

func stage_fold(key: String, view: RoomObjectView) -> StagedPrefab:
	var staged := StagedPrefab.new()
	staged.key = key
	var prefab := Prefab.new()
	staged.prefab = prefab
	var pieces: Array = []
	var gone: Array[Node] = []
	_gather(view, Transform3D.IDENTITY, pieces, gone)
	var groups: Dictionary[String, Array] = {}
	var looks: Dictionary[String, Material] = {}
	var small: Dictionary[String, float] = {}
	for entry: Array in pieces:
		var piece: MeshInstance3D = entry[0]
		var place: Transform3D = entry[1]
		if piece.has_meta(RoomObjectView.HANDED_MODEL):
			var handed := Part.new()
			handed.handed = true
			handed.place = place
			prefab.parts.append(handed)
			staged.handed_count += 1
			continue
		var component: Vector3 = piece.get_meta(RoomObjectView.COMPONENT_SIZE, Vector3.ZERO)
		var bounds: AABB = place * (AABB(Vector3.ZERO, component) if piece.has_meta(RoomObjectView.COMPONENT_SIZE) else piece.get_aabb())
		var across: float = maxf(bounds.size.x, maxf(bounds.size.y, bounds.size.z))
		var tiny: bool = across <= RoomObjectView.DETAIL_PIECE
		for surface: int in piece.mesh.get_surface_count():
			var look: Material = piece.material_override if piece.material_override != null else piece.mesh.surface_get_material(surface)
			var arrays: Array = GpuReadback.source_arrays(piece.mesh, surface)
			var group: String = "%d|%s|%d" % [look.get_instance_id() if look != null else 0, _format(arrays), int(tiny)]
			if not groups.has(group):
				groups[group] = []
				looks[group] = look
				if tiny:
					small[group] = 0.0
			groups[group].append([null, surface, place, arrays])
			if tiny:
				small[group] = maxf(small[group], across)
	prefab.pieces = pieces.size()
	for node: Node in gone:
		node.get_parent().remove_child(node)
		node.free()
	for group: String in groups:
		var sp := StagedPart.new()
		sp.entries = groups[group]
		sp.look = looks[group]
		sp.small = small.get(group, -1.0)
		staged.staged_parts.append(sp)
	prefab.whole = view.get_child_count() == 0 and view.get_groups().is_empty()
	prefab.place = view.transform
	prefab.shape_kind = view.shape_kind
	prefab.appearance = view.appearance
	for meta_key: StringName in view.get_meta_list():
		prefab.meta[meta_key] = view.get_meta(meta_key)
	return staged

func commit_staged(staged: StagedPrefab, on_mesh: Callable = Callable()) -> void:
	if _prefabs.has(staged.key):
		return
	var prefab: Prefab = staged.prefab
	pieces_folded += prefab.pieces
	parts_made += staged.handed_count
	for sp: StagedPart in staged.staged_parts:
		var mesh := ArrayMesh.new()
		GpuReadback.add_held_owned(mesh, Mesh.PRIMITIVE_TRIANGLES, sp.built)
		if on_mesh.is_valid():
			on_mesh.call(mesh, sp.tops)
		var part := Part.new()
		part.mesh = mesh
		part.look = sp.look
		part.small = sp.small
		prefab.parts.append(part)
		parts_made += 1
		bytes += _bytes(mesh)
	_prefabs[staged.key] = prefab
	made += 1
	folded += 1

func fold(view: RoomObjectView) -> Prefab:
	var staged: StagedPrefab = stage_fold("", view)
	var prefab: Prefab = staged.prefab
	pieces_folded += prefab.pieces
	parts_made += staged.handed_count
	for sp: StagedPart in staged.staged_parts:
		var part := Part.new()
		part.mesh = _merged(sp.entries)
		part.look = sp.look
		part.small = sp.small
		prefab.parts.append(part)
		parts_made += 1
		bytes += _bytes(part.mesh)
	for part: Part in prefab.parts:
		view.add_child(_drawn(part, view))
	return prefab

func _drawn(part: Part, view: RoomObjectView) -> MeshInstance3D:
	var drawn := MeshInstance3D.new()
	drawn.name = PART
	drawn.mesh = view.model if part.handed else part.mesh
	drawn.transform = part.place
	drawn.material_override = part.look
	if part.small >= 0.0:
		drawn.set_meta(RoomObjectView.COMPONENT_SIZE, Vector3.ONE * part.small)
	return drawn

static func merged_by_look(parts: Array[Array]) -> Array[Array]:
	var groups: Dictionary[String, Array] = {}
	var firsts: Dictionary[String, Array] = {}
	var merged: Array[Array] = []
	for part: Array in parts:
		var drawn: Mesh = part[0]
		if not KitLoad.paths_of(drawn).is_empty():
			merged.append(part)
			continue
		var place: Transform3D = part[1]
		var look: Material = part[2]
		for surface: int in drawn.get_surface_count():
			var arrays: Array = GpuReadback.source_arrays(drawn, surface)
			var group: String = "%d|%s" % [look.get_instance_id(), _format(arrays)]
			if not groups.has(group):
				groups[group] = []
				firsts[group] = part
			groups[group].append([drawn, surface, place, arrays])
	for group: String in groups:
		var first: Array = firsts[group]
		var look: Material = first[2]
		var label: String = first[3]
		merged.append([_merged(groups[group]), Transform3D.IDENTITY, look, label])
	return merged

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

static func merged_arrays(entries: Array) -> Array:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for entry: Array in entries:
		var place: Transform3D = entry[2]
		var arrays: Array = entry[3]
		if _even(place.basis):
			GpuReadback.append_arrays(tool, arrays, place)
		else:
			GpuReadback.append_arrays(tool, _placed(arrays, place), Transform3D.IDENTITY)
	return tool.commit_to_arrays()

static func _merged(entries: Array) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	GpuReadback.add_held_owned(mesh, Mesh.PRIMITIVE_TRIANGLES, merged_arrays(entries))
	return mesh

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
		if key != RoomObjectView.COMPONENT_SIZE and key != RoomObjectView.HANDED_MODEL:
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
	if not piece.has_meta(RoomObjectView.HANDED_MODEL) and (not KitLoad.paths_of(shape).is_empty()
			or not GpuReadback.source_path(shape).is_empty() or not GpuReadback.at_hand(shape)):
		return false
	for surface: int in shape.get_surface_count():
		if piece.get_surface_override_material(surface) != null:
			return false
		if shape is ArrayMesh and (shape as ArrayMesh).surface_get_primitive_type(surface) != Mesh.PRIMITIVE_TRIANGLES:
			return false
	return shape.get_surface_count() > 0

func counts() -> Dictionary:
	return {"prefabs": size(), "made": made, "made_late": made_late, "tops_made": tops_made, "tops_late": tops_late, "laid": laid, "folded": folded, "pieces_folded": pieces_folded,
		"parts": parts_made, "mb": snappedf(bytes / 1048576.0, 0.01), "whole": _wholes()}

func reads_variety(base: String) -> bool:
	var reads: int = _reads.get(base, 0)
	return reads & RoomObjectView.READ_VARIETY != 0

func _wholes() -> int:
	var found: int = 0
	for key: String in _prefabs:
		found += int(_prefabs[key].whole)
	return found
