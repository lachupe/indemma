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
var _zero_for: float = NAN
var _cuts := PackedVector4Array()
var _cut_storeys := PackedFloat32Array()
var _floor_maps: Dictionary = {}

const LAID_SHADER: Shader = preload("res://src/runtime/world/shaders/cave_shell_floor.gdshader")
const LAID_FLOOR: String = "#ground laid "
const BED_SHARE: float = 0.6
const LOAD_REACH: float = 208.0
const ASKED_MOST: int = 4
const UNCUT: String = " uncut"
const MOST_HOLES: int = 16
const TAKEN_A_FRAME: int = 2
const GROUND_DUST: Color = Color(0.56, 0.52, 0.47)
const GROUND_SHARE: float = 0.5
const GROUND_LIFT: float = 0.05
const PARAPET_HIGH: float = 0.9
const PARAPET_BAY: float = 1.4
const PARAPET_POST: float = 0.25
const PARAPET_BALUSTER: float = 0.14
const PARAPET_COPING := Vector2(0.14, 0.3)
const PARAPET_PARTS: Dictionary[String, String] = {"post": "stair-newel", "coping": "stair-cheek"}
const PARAPET_FOLDER: String = "res://assets/house_parts/dwarven/"
const POOL_WATER := Color(0.2, 0.28, 0.3)
const POOL_GLOSS: float = 0.12

func _init() -> void:
	name = "CaveShellDraw"
	add_child(_formations)
	add_child(_secrets)

func follow(shells: TileStore, frame: String, own: Array[int], origin: Vector3i, here: Vector3, window: MapWindow) -> void:
	FrameBudget.begin(&"cave_shell")
	var storeys: Array[int] = own
	if window != null and not window.sight_storeys.is_empty():
		var extra_storeys: Array[int] = window.sight_storeys
		if window.wall_fade != null and window.catalogue != null:
			extra_storeys = window.wall_fade.shown_sight_storeys(window.catalogue.layout, window.sight_rooms, window.sight_storeys)
		storeys = own + extra_storeys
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
		stand_parapets(frame, storeys)
		stand_pools(frame, storeys)
	_formations.follow(file, frame, storeys, origin, inside, here + Vector3(origin.x * Grid.SIZE, 0.0, -origin.y * Grid.SIZE), window)
	_secrets.follow(self, frame, own, origin, inside, here + Vector3(origin.x * Grid.SIZE, 0.0, -origin.y * Grid.SIZE), window)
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

func stand_parapets(frame: String, storeys: Array[int]) -> void:
	var rows: Dictionary = TypedRead.dict(file.frames[frame], "parapets")
	for storey: int in storeys:
		var key: String = "%s|%d|parapet" % [frame, storey]
		if _built.has(key) or not rows.has(str(storey)):
			continue
		var post: Mesh = parapet_part("post")
		var coping: Mesh = parapet_part("coping")
		if post == null or coping == null or ModelMeshes.is_stand_in(post) or ModelMeshes.is_stand_in(coping):
			return
		var stones: Array[Transform3D] = []
		var copings: Array[Transform3D] = []
		for line: Variant in TypedRead.arr(rows, str(storey)):
			var points := PackedVector3Array()
			for point: Variant in TypedRead.arr_of(line):
				var at: Array = TypedRead.arr_of(point)
				points.append(Vector3(TypedRead.num_of(at[0]), TypedRead.num_of(at[1]), TypedRead.num_of(at[2])))
			parapet_places(points, post.get_aabb(), coping.get_aabb(), stones, copings)
		var node := Node3D.new()
		node.name = "Parapet_%d" % storey
		node.add_child(parapet_run(post, stones))
		node.add_child(parapet_run(coping, copings))
		_built[key] = node
		add_child(node)
		place(key)

func stand_pools(frame: String, storeys: Array[int]) -> void:
	var rows: Dictionary = TypedRead.dict(file.frames[frame], "pools")
	for storey: int in storeys:
		var key: String = "%s|%d|pool" % [frame, storey]
		if _built.has(key) or not rows.has(str(storey)):
			continue
		var node := Node3D.new()
		node.name = "Pools_%d" % storey
		for ring: Array in TypedRead.arr(rows, str(storey)):
			var points := PackedVector3Array()
			for point: Array in ring:
				points.append(Vector3(float(point[0]), float(point[1]), float(point[2])))
			var face := MeshInstance3D.new()
			face.mesh = pool_face(points)
			face.material_override = MaterialLibrary.standard(POOL_WATER, POOL_GLOSS)
			node.add_child(face)
		_built[key] = node
		add_child(node)
		place(key)

static func pool_face(ring: PackedVector3Array) -> ArrayMesh:
	var middle := Vector3.ZERO
	for point: Vector3 in ring:
		middle += point / ring.size()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	for at: int in ring.size():
		for point: Vector3 in [middle, ring[(at + 1) % ring.size()], ring[at]]:
			tool.add_vertex(point)
	return GpuReadback.shown(tool)

static func parapet_part(part: String) -> Mesh:
	return CaveKit.loaded("dwarven/" + PARAPET_PARTS[part], PARAPET_FOLDER + PARAPET_PARTS[part] + ".glb")

static func parapet_run(mesh: Mesh, places: Array[Transform3D]) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = places.size()
	for at: int in places.size():
		many.set_instance_transform(at, places[at])
	return DrawReach.batch(many, FarLevels.bias_of(places))

static func parapet_posts(line: PackedVector3Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	var length: float = 0.0
	for at: int in range(1, line.size()):
		length += line[at - 1].distance_to(line[at])
	if length <= 0.0:
		return out
	var bays: int = maxi(ceili(length / PARAPET_BAY), 1)
	var passed: float = 0.0
	var from: int = 1
	for post: int in bays + 1:
		var want: float = length * post / bays
		while from < line.size() - 1 and passed + line[from - 1].distance_to(line[from]) < want:
			passed += line[from - 1].distance_to(line[from])
			from += 1
		var step: float = line[from - 1].distance_to(line[from])
		out.append(line[from - 1].lerp(line[from], clampf((want - passed) / step, 0.0, 1.0) if step > 0.0 else 0.0))
	return out

static func parapet_places(line: PackedVector3Array, post: AABB, coping: AABB, stones: Array[Transform3D], copings: Array[Transform3D]) -> void:
	var posts: PackedVector3Array = parapet_posts(line)
	var under: float = PARAPET_HIGH - PARAPET_COPING.x
	for at: int in posts.size() - 1:
		var run: Vector3 = posts[at + 1] - posts[at]
		var along: Vector3 = run.normalized()
		var middle: Vector3 = posts[at].lerp(posts[at + 1], 0.5)
		if at == 0:
			stones.append(fitted(post, posts[0], Vector3(PARAPET_POST, PARAPET_HIGH, PARAPET_POST), along))
		stones.append(fitted(post, posts[at + 1], Vector3(PARAPET_POST, PARAPET_HIGH, PARAPET_POST), along))
		stones.append(fitted(post, middle, Vector3(PARAPET_BALUSTER, under, PARAPET_BALUSTER), along))
		copings.append(fitted(coping, middle + Vector3.UP * under, Vector3(run.length(), PARAPET_COPING.x, PARAPET_COPING.y), along))

static func fitted(box: AABB, foot: Vector3, size: Vector3, along: Vector3) -> Transform3D:
	var side: Vector3 = along.cross(Vector3.UP).normalized()
	var basis := Basis(along * (size.x / box.size.x), Vector3.UP * (size.y / box.size.y), side * (size.z / box.size.z))
	return Transform3D(basis, foot - basis * Vector3(box.get_center().x, box.position.y, box.get_center().z))

func settled() -> bool:
	return _asked.is_empty()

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
	var drawn: String = "dark" if int(one[0]) == CaveShellMeshes.DARK else "rock" if CaveShellMeshes.laid_of(int(one[0])).is_empty() else "laid"
	return "%s|%s" % [drawn, "".join(present)]

static func warm_piece(one: Array) -> MeshInstance3D:
	var mesh := ArrayMesh.new()
	CaveShellMeshes.add_batch(mesh, one[1])
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	if int(one[0]) == CaveShellMeshes.DARK:
		piece.material_override = CaveLight.lost_ceiling()
	elif not CaveShellMeshes.laid_of(int(one[0])).is_empty():
		piece.material_override = laid_floor(CaveShellMeshes.laid_of(int(one[0])))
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
		part.layers |= RenderLayers.PAINTED_ROCK_LAYER
		DrawReach.none(part)
		part.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		node.add_child(part)
	_built[key] = node
	show_inside(node)
	add_child(node)
	place(key)
	_cells_for = -1

func follow_cells(catalogue: MapCatalogue, own: Array[int] = [], seen: Array[String] = [], hidden: Array[String] = []) -> void:
	var materials: Array = _materials.values() + _tops.values() + [_formations.material()]
	var origin: Vector3i = _shown[2] if not _shown.is_empty() else Vector3i.ZERO
	give_floor_maps(TypedRead.dict_of(catalogue.derived_get(RoomAttach.FLOOR_MAPS, GroundProducer.LAND)) if catalogue != null else {})
	var zero: float = to_global(Vector3(0.0, -origin.z * Grid.LEVEL_HEIGHT, 0.0)).y if is_inside_tree() else -origin.z * Grid.LEVEL_HEIGHT
	if not _cells.follow(file, str(_shown[0]) if not _shown.is_empty() else "", catalogue, _inside, own, seen, hidden) and materials.size() == _cells_for and zero == _zero_for:
		return
	_cells_for = materials.size()
	_zero_for = zero
	for material: Material in materials:
		_cells.apply(material)
		var shader := material as ShaderMaterial
		if shader != null:
			shader.set_shader_parameter(&"shell_levels", Vector2(zero, Grid.LEVEL_HEIGHT))

func bed_of(colour: String) -> Material:
	var key: String = "#bed " + colour
	if not _materials.has(key):
		keep(_materials, key, RockMass.shell_rock(colour_of(colour) * BED_SHARE, stone_layers()))
	return _materials[key]

func end_dark_of(colour: String) -> Material:
	var key: String = colour + " end"
	if not _materials.has(key):
		var end: ShaderMaterial = (material_of(colour) as ShaderMaterial).duplicate() as ShaderMaterial
		CaveLight.lose_face(end)
		keep(_materials, key, end)
	return _materials[key]

static func laid_floor(floor: String) -> ShaderMaterial:
	var made := MaterialLibrary.of_shader(LAID_SHADER, FloorSlots.inputs_for(FloorSlots.laid_inputs(floor), null)) as ShaderMaterial
	made.set_shader_parameter("map_origin", Vector2.ZERO)
	made.set_shader_parameter("room_scale", Vector2.ONE)
	return made

func laid_of(floor: String, colour: String) -> ShaderMaterial:
	var key: String = LAID_FLOOR + floor + (UNCUT if UNCUT in colour else "")
	if not _materials.has(key):
		var made: ShaderMaterial = laid_floor(floor)
		for name: Variant in _floor_maps:
			made.set_shader_parameter(StringName(str(name)), _floor_maps[name])
		keep(_materials, key, made)
	return _materials[key] as ShaderMaterial

func give_floor_maps(maps: Dictionary) -> void:
	if is_same(maps, _floor_maps) or maps.is_empty():
		return
	_floor_maps = maps
	for key: String in _materials:
		if key.begins_with(LAID_FLOOR):
			for name: Variant in maps:
				(_materials[key] as ShaderMaterial).set_shader_parameter(StringName(str(name)), maps[name])

func material_for(batch: int, colour: String) -> Material:
	var laid: String = CaveShellMeshes.laid_of(batch)
	if not laid.is_empty():
		return laid_of(laid, colour)
	match batch:
		CaveShellMeshes.FLOOR:
			return ground_of(colour)
		CaveShellMeshes.TOP:
			return top_of(colour)
		CaveShellMeshes.DARK:
			return dark_material()
		CaveShellMeshes.BED:
			return bed_of(colour)
		CaveShellMeshes.END, CaveShellMeshes.END_HIGH:
			return end_dark_of(colour)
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

func cut_holes(views: Dictionary, here: Vector3, map: MapCatalogue, views_serial: int) -> void:
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(map)
	var asked: Array = [map.get_instance_id(), policy.enabled, policy.map_revision] if policy != null else []
	var seen: Array = [views_serial, views.size(), _shown, _materials.size(), asked]
	if seen == _holes_for:
		return
	_holes_for = seen.duplicate(true)
	var found: Array = []
	for key: Variant in views:
		var view: MapRoomView = views[key] as MapRoomView
		if view == null or not view.is_inside_tree() or file == null or not file.owns(view.id) or not view.anchors.has("exit:down"):
			continue
		if policy == null or not map.room_table.has(view.id) or policy.way_unknown(map, view.id, "down"):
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
		keep(_materials, key, ground)
	return _materials[key]

func stone_layers() -> Array:
	return file.layers if file != null else [""]

static func pictures() -> PackedStringArray:
	return PackedStringArray(RockMass.CAVE_STONES.values())

func set_secret_cuts(cuts: PackedVector4Array, storeys: PackedFloat32Array) -> void:
	_cuts = cuts.duplicate()
	_cut_storeys = storeys.duplicate()
	for held_by: Dictionary in [_materials, _tops]:
		for key: String in held_by:
			give_cuts(key, held_by[key])

func keep(held_by: Dictionary, key: String, material: Material) -> void:
	held_by[key] = material
	give_cuts(key, material)

func give_cuts(key: String, material: Material) -> void:
	var rock := material as ShaderMaterial
	if UNCUT in key or rock == null or not rock.shader in [RockMass.SHELL_SHADER, LAID_SHADER]:
		return
	var held := _cuts.duplicate()
	held.resize(CaveSecretDraw.MOST)
	var on := _cut_storeys.duplicate()
	on.resize(CaveSecretDraw.MOST)
	rock.set_shader_parameter("secret_cuts", held)
	rock.set_shader_parameter("secret_cut_storeys", on)
	rock.set_shader_parameter("secret_cut_count", _cuts.size())

func dark_material() -> Material:
	if not _materials.has("#dark"):
		keep(_materials, "#dark", CaveLight.lost_ceiling())
	return _materials["#dark"]

static func low_for(seen_from: StringName) -> float:
	return 1.0 if seen_from == ViewRegime.MAP else 0.0

func clear_to(focus: Vector3) -> void:
	for colour: String in _tops:
		_tops[colour].set_shader_parameter("cut_focus", focus)
	var camera: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	var radius: float = SightCone.Cave.third_radius(camera.global_position.distance_to(focus)) if camera != null and regime == ViewRegime.THIRD else 0.0
	var on_map: bool = regime == ViewRegime.MAP
	for key: String in _materials:
		if key.begins_with("#"):
			continue
		var wall := _materials[key] as ShaderMaterial
		if wall != null:
			wall.set_shader_parameter("cut_focus", focus)
			wall.set_shader_parameter("cut_radius", SightCone.Cave.RADIUS if on_map else radius)
			wall.set_shader_parameter("cut_near_only", on_map)
	RenderingServer.global_shader_parameter_set("shell_low", low_for(regime))
	RenderingServer.global_shader_parameter_set("held_cut_focus", focus)
	RenderingServer.global_shader_parameter_set("held_cut_radius", radius if regime == ViewRegime.THIRD else SightCone.Cave.RADIUS)

func top_of(colour: String) -> ShaderMaterial:
	if not _tops.has(colour):
		var top: ShaderMaterial = (material_of(colour) as ShaderMaterial).duplicate() as ShaderMaterial
		top.shader = RockMass.SHELL_SHADER
		top.set_shader_parameter("lift", 0.06)
		top.set_shader_parameter("cut_radius", SightCone.Cave.RADIUS)
		top.set_shader_parameter("cut_near_only", false)
		keep(_tops, colour, top)
	return _tops[colour]

func material_of(colour: String) -> Material:
	if not _materials.has(colour):
		keep(_materials, colour, RockMass.shell_rock(colour_of(colour), stone_layers()))
	return _materials[colour]

static func colour_of(look: String) -> Color:
	return Color.html(look.get_slice(" ", 0))
