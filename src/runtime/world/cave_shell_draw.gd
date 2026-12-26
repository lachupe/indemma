class_name CaveShellDraw
extends Node3D

var file: TileStore = null
var _built: Dictionary[String, Node3D] = {}
var _asked: Dictionary[String, bool] = {}
var _jobs := JobQueue.new()
var _shown: Array = []
var _holes_for: Array = []
var _materials: Dictionary[String, Material] = {}
var _tops: Dictionary[String, ShaderMaterial] = {}
var _inside: bool = false
var regime: StringName = ViewRegime.MAP
var _formations := CaveFormationDraw.new()
var _secrets := CaveSecretDraw.new()
var _cells := CaveShellCells.new()
var _cells_for: int = -1

const BED_SHARE: float = 0.6
const LOAD_REACH: float = 208.0
const ASKED_MOST: int = 4
const MOST_HOLES: int = 16
const TAKEN_A_FRAME: int = 2
const GROUND_DUST: Color = Color(0.56, 0.52, 0.47)
const GROUND_SHARE: float = 0.5
const GROUND_LIFT: float = 0.05

func _init() -> void:
	name = "CaveShellDraw"
	add_child(_formations)
	add_child(_secrets)

func follow(shells: TileStore, frame: String, storeys: Array[int], origin: Vector3i, here: Vector3, window: MapWindow) -> void:
	FrameBudget.begin(&"cave_shell")
	regime = window.view_regime() if window != null else ViewRegime.MAP
	var inside: bool = regime != ViewRegime.MAP
	_jobs.poll(TAKEN_A_FRAME)
	var changed: bool = shells != file
	if changed:
		for key: String in _built.keys() + _asked.keys():
			forget(key.get_slice("|", 0))
	file = shells
	if inside != _inside:
		_inside = inside
		for key: String in _built:
			show_inside(_built[key])
	var state: Array = [frame, storeys, origin]
	if changed or state != _shown:
		_shown = state.duplicate(true)
		place_all()
	if file != null and file.frames.has(frame):
		var fill: RoomFill = RoomFill.of(window.catalogue) if window != null and window.catalogue != null else null
		ask_near(frame, storeys, here + Vector3(origin.x * Grid.SIZE, 0.0, -origin.y * Grid.SIZE), fill if fill != null and fill.shells == file else null)
	_formations.follow(file, frame, storeys, origin, inside, here + Vector3(origin.x * Grid.SIZE, 0.0, -origin.y * Grid.SIZE), window)
	_secrets.follow(self, frame, storeys, origin, inside, here + Vector3(origin.x * Grid.SIZE, 0.0, -origin.y * Grid.SIZE), window)
	FrameBudget.end()

func place_all() -> void:
	for key: String in _built:
		place(key)

func place(key: String) -> void:
	var cut: PackedStringArray = key.split("|")
	var storey: int = int(cut[1])
	var storeys: Array[int] = _shown[1]
	var origin: Vector3i = _shown[2]
	_built[key].visible = cut[0] == str(_shown[0]) and storey in storeys
	_built[key].position = Vector3(-origin.x * Grid.SIZE, (storey - origin.z) * Grid.LEVEL_HEIGHT, origin.y * Grid.SIZE)

func ask_near(frame: String, storeys: Array[int], at: Vector3, fill: RoomFill = null) -> void:
	var rows: Dictionary = file.frames[frame]["storeys"]
	var wanted: Array = []
	for storey: int in storeys:
		var cells: Dictionary = rows.get(str(storey), {})
		for cell: String in cells:
			var key: String = "%s|%d|%s" % [frame, storey, cell]
			if _built.has(key) or _asked.has(key):
				continue
			var tx: int = cell.get_slice(",", 0).to_int()
			var tz: int = cell.get_slice(",", 1).to_int()
			var off := Vector2(maxf(maxf(tx * file.tile - at.x, at.x - (tx + 1) * file.tile), 0.0),
				maxf(maxf(tz * file.tile - at.z, at.z - (tz + 1) * file.tile), 0.0))
			if off.length() > LOAD_REACH:
				continue
			var ready: Array = fill.shell_meshes(key) if fill != null else []
			if not ready.is_empty():
				attach(ready, key)
			else:
				wanted.append([off.length_squared(), key, cells[cell]])
	if _asked.size() >= ASKED_MOST:
		return
	wanted.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	for row: Array in wanted.slice(0, ASKED_MOST - _asked.size()):
		_asked[row[1]] = true
		_jobs.run(&"cave_shell", _jobs.stamp(&"cave_shell"), CaveShellMeshes.batches_of.bind(file, row[2]), take_up.bind(str(row[1])))

static func warm_drawn() -> Array[Dictionary]:
	var store: TileStore = TileStore.read(BakeFolder.folder().path_join(TileStore.NAME))
	var shapes: Dictionary[String, bool] = {}
	var drawn: Array[Dictionary] = []
	for frame: String in store.frames:
		var storeys: Dictionary = (store.frames[frame] as Dictionary).get("storeys", {})
		for storey: String in storeys:
			var cells: Dictionary = storeys[storey]
			for cell: String in cells:
				for one: Array in CaveShellMeshes.batches_of(store, cells[cell]):
					var shape: String = shape_of(one)
					if shapes.has(shape):
						continue
					shapes[shape] = true
					drawn.append({"piece": warm_piece(one)})
	return drawn

static func shape_of(one: Array) -> String:
	var arrays: Array = one[1]
	var present := PackedStringArray()
	for slot: int in arrays.size():
		present.append("1" if arrays[slot] != null else "0")
	return "%s|%s" % ["dark" if int(one[0]) == CaveShellMeshes.DARK else "rock", "".join(present)]

static func warm_piece(one: Array) -> MeshInstance3D:
	var mesh := ArrayMesh.new()
	CaveShellMeshes.add_batch(mesh, one[1])
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	if int(one[0]) == CaveShellMeshes.DARK:
		piece.material_override = CaveLight.lost_ceiling()
	else:
		piece.material_override = MaterialLibrary.shaded(RockMass.SHELL_SHADER)
	return piece

func dress(meshes: Array, colour: String) -> void:
	for part: Array in meshes:
		var batches: PackedInt32Array = part[1]
		for surface: int in range(batches.size()):
			(part[0] as ArrayMesh).surface_set_material(surface, material_for(batches[surface], colour))

func take_up(batches: Variant, key: String) -> void:
	if not _asked.erase(key) or not batches is Array:
		return
	attach(CaveShellMeshes.meshes_of(batches), key)

func attach(meshes: Array, key: String) -> void:
	var frame: String = key.get_slice("|", 0)
	dress(meshes, file.look_of(frame))
	var node := Node3D.new()
	node.name = "Shell_%d" % _built.size()
	for layer: Array in [["map", meshes[0][0]], ["inside", meshes[1][0]]]:
		if (layer[1] as ArrayMesh).get_surface_count() == 0:
			continue
		var part := MeshInstance3D.new()
		part.name = layer[0]
		part.mesh = layer[1]
		DrawReach.none(part)
		part.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		part.set_instance_shader_parameter(&"shell_storey", float(key.get_slice("|", 1)))
		node.add_child(part)
	_built[key] = node
	show_inside(node)
	add_child(node)
	place(key)
	_cells_for = -1

func follow_cells(catalogue: MapCatalogue) -> void:
	var materials: Array = _materials.values() + _tops.values() + [_formations.material()]
	if not _cells.follow(file, str(_shown[0]) if not _shown.is_empty() else "", catalogue, _inside) and materials.size() == _cells_for:
		return
	_cells_for = materials.size()
	for material: Material in materials:
		_cells.apply(material)

func bed_of(colour: String) -> Material:
	var key: String = "#bed " + colour
	if not _materials.has(key):
		_materials[key] = RockMass.shell_rock(colour_of(colour) * BED_SHARE, stone_layers())
	return _materials[key]

func material_for(batch: int, colour: String) -> Material:
	match batch:
		CaveShellMeshes.FLOOR:
			return ground_of(colour)
		CaveShellMeshes.TOP:
			return top_of(colour)
		CaveShellMeshes.DARK:
			return dark_material()
		CaveShellMeshes.BED:
			return bed_of(colour)
	return material_of(colour)

func forget(frame: String) -> void:
	_formations.forget(frame)
	_secrets.forget(frame)
	for key: String in _asked.keys():
		if key.get_slice("|", 0) == frame:
			_asked.erase(key)
	for key: String in _built.keys():
		if key.get_slice("|", 0) == frame:
			_built[key].queue_free()
			_built.erase(key)

func _exit_tree() -> void:
	_jobs.drain(false)

func show_inside(node: Node3D) -> void:
	var layer: Node3D = node.get_node_or_null("inside") as Node3D
	if layer != null:
		layer.visible = _inside

func cut_holes(views: Dictionary, here: Vector3) -> void:
	var seen: Array = [views.size(), _shown, _materials.size()]
	if seen == _holes_for:
		return
	_holes_for = seen.duplicate(true)
	var found: Array = []
	for key: Variant in views:
		var view: MapRoomView = views[key] as MapRoomView
		if view == null or not view.is_inside_tree() or file == null or not file.owns(view.id) or not view.anchors.has("exit:down"):
			continue
		if view.room_build != null and DiscoveryPolicy.of(view.room_build.catalogue).way_unknown(view.room_build.catalogue, view.id, "down"):
			continue
		var anchor: Dictionary = view.anchors["exit:down"]
		if not WayShape.has_down_opening(anchor):
			continue
		if WayShape.shell_cut(anchor):
			continue
		var hole: Rect2 = RoomSpots.hole_rect(anchor)
		if not hole.has_area():
			continue
		var rect: Rect2 = hole.grow(WayShape.opening_margin())
		var a: Vector3 = view.to_global(Vector3(rect.position.x, 0.0, rect.position.y))
		var b: Vector3 = view.to_global(Vector3(rect.end.x, 0.0, rect.end.y))
		found.append([a.distance_squared_to(here), Vector4(minf(a.x, b.x), minf(a.z, b.z), maxf(a.x, b.x), maxf(a.z, b.z))])
	found.sort_custom(func(p: Array, q: Array) -> bool: return float(p[0]) < float(q[0]))
	var holes := PackedVector4Array()
	holes.resize(MOST_HOLES)
	for at: int in range(mini(found.size(), MOST_HOLES)):
		holes[at] = found[at][1]
	for name: String in _materials:
		if name.begins_with("#ground"):
			(_materials[name] as ShaderMaterial).set_shader_parameter("floor_holes", holes)
			(_materials[name] as ShaderMaterial).set_shader_parameter("floor_hole_count", mini(found.size(), MOST_HOLES))

func ground_of(colour: String) -> Material:
	var key: String = "#ground " + colour
	if not _materials.has(key):
		var ground: ShaderMaterial = RockMass.shell_rock(colour_of(colour).lerp(GROUND_DUST, GROUND_SHARE), stone_layers())
		ground.set_shader_parameter("lift", GROUND_LIFT)
		_materials[key] = ground
	return _materials[key]

func stone_layers() -> Array:
	return file.layers if file != null else [""]

static func pictures() -> PackedStringArray:
	return PackedStringArray(RockMass.CAVE_STONES.values())

func set_secret_cuts(cuts: PackedVector4Array) -> void:
	var held := PackedVector4Array(cuts)
	held.resize(CaveSecretDraw.MOST)
	for material: Material in _materials.values() + _tops.values():
		if material is ShaderMaterial and (material as ShaderMaterial).shader == RockMass.SHELL_SHADER:
			(material as ShaderMaterial).set_shader_parameter("secret_cuts", held)
			(material as ShaderMaterial).set_shader_parameter("secret_cut_count", cuts.size())

func dark_material() -> Material:
	if not _materials.has("#dark"):
		_materials["#dark"] = CaveLight.lost_ceiling()
	return _materials["#dark"]

var tmp_at := Transform3D.IDENTITY
var tmp_still: int = 0

func tmp_probe(focus: Vector3) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	if camera == null:
		return
	if not camera.global_transform.is_equal_approx(tmp_at):
		tmp_at = camera.global_transform
		tmp_still = 0
		return
	tmp_still += 1
	if tmp_still != 45:
		return
	print("tmp1786 view cam ", camera.global_position, " focus ", focus, " size ", get_viewport().get_visible_rect().size)
	var spots: Array[Vector2] = [Vector2(545, 521), Vector2(600, 490), Vector2(680, 452), Vector2(710, 443), Vector2(704, 253), Vector2(705, 262)]
	var shapes: Array[Node] = get_tree().root.find_children("*", "GeometryInstance3D", true, false)
	for spot: Vector2 in spots:
		var from: Vector3 = camera.project_ray_origin(spot)
		var way: Vector3 = camera.project_ray_normal(spot)
		var hits: Array = []
		for node: Node in shapes:
			var shape := node as GeometryInstance3D
			if not shape.is_visible_in_tree():
				continue
			var mesh: Mesh = (shape as MeshInstance3D).mesh if shape is MeshInstance3D else null
			var back: Transform3D = shape.global_transform.affine_inverse()
			var at: Vector3 = back * from
			var to: Vector3 = back.basis * way
			if shape.get_aabb().intersects_ray(at, to) == null:
				continue
			if mesh == null:
				hits.append([0.0, "%s %s (no triangles read)" % [shape.get_class(), shape.get_path()]])
				continue
			for surface: int in mesh.get_surface_count():
				var arrays: Array = mesh.surface_get_arrays(surface)
				var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
				var count: int = order.size() if not order.is_empty() else points.size()
				for first: int in range(0, count - 2, 3):
					var a: Vector3 = points[order[first] if not order.is_empty() else first]
					var b: Vector3 = points[order[first + 1] if not order.is_empty() else first + 1]
					var c: Vector3 = points[order[first + 2] if not order.is_empty() else first + 2]
					var met: Variant = Geometry3D.ray_intersects_triangle(at, to, a, b, c)
					if met == null:
						continue
					var world: Vector3 = shape.global_transform * (met as Vector3)
					var material: Material = shape.material_override if shape.material_override != null else mesh.surface_get_material(surface)
					var named: String = ""
					for key: String in _materials:
						if _materials[key] == material:
							named = "wall-set " + key
					for key: String in _tops:
						if _tops[key] == material:
							named = "top " + key
					var normal: Vector3 = (shape.global_transform.basis * (c - a).cross(b - a)).normalized()
					var line: Vector3 = focus - from
					var along: float = (world - from).dot(line) / line.length()
					var off: float = (world - (from + line * (along / line.length()))).length()
					hits.append([from.distance_to(world), "%s %s surface %d %s front %s normal %s at %s tri %s %s %s along %.2f off %.2f len %.2f" % [shape.name,
						shape.get_parent().name, surface, named, normal.dot(way) < 0.0, normal.snappedf(0.01), world.snappedf(0.01),
						(shape.global_transform * a).snappedf(0.01), (shape.global_transform * b).snappedf(0.01), (shape.global_transform * c).snappedf(0.01),
						along, off, line.length()]])
		hits.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) < float(y[0]))
		for hit: Array in hits.slice(0, 7):
			print("tmp1786 ", spot, " d %.2f " % float(hit[0]), hit[1])

func clear_to(focus: Vector3) -> void:
	tmp_probe(focus)
	for colour: String in _tops:
		_tops[colour].set_shader_parameter("cut_focus", focus)
	var camera: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	var radius: float = SightCone.Cave.third_radius(camera.global_position.distance_to(focus)) if camera != null and regime == ViewRegime.THIRD else 0.0
	for key: String in _materials:
		if key.begins_with("#"):
			continue
		var wall := _materials[key] as ShaderMaterial
		if wall != null:
			wall.set_shader_parameter("cut_focus", focus)
			wall.set_shader_parameter("cut_radius", radius)
	RenderingServer.global_shader_parameter_set("held_cut_focus", focus)
	RenderingServer.global_shader_parameter_set("held_cut_radius", radius if regime == ViewRegime.THIRD else SightCone.Cave.RADIUS)

func top_of(colour: String) -> ShaderMaterial:
	if not _tops.has(colour):
		var top: ShaderMaterial = (material_of(colour) as ShaderMaterial).duplicate() as ShaderMaterial
		top.shader = RockMass.SHELL_SHADER
		top.set_shader_parameter("lift", 0.06)
		top.set_shader_parameter("cut_radius", SightCone.Cave.RADIUS)
		_tops[colour] = top
	return _tops[colour]

func material_of(colour: String) -> Material:
	if not _materials.has(colour):
		_materials[colour] = RockMass.shell_rock(colour_of(colour), stone_layers())
	return _materials[colour]

static func colour_of(look: String) -> Color:
	return Color.html(look)
