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
var _regime: StringName = ViewRegime.MAP
var _formations := CaveFormationDraw.new()
var _secrets := CaveSecretDraw.new()
var _cells := CaveShellCells.new()
var _cells_for: int = -1

const TOP_SHADER: Shader = preload("res://src/runtime/world/shaders/cave_shell_top.gdshader")
const FLOOR: int = 0
const WALLS: int = 1
const TOP: int = 2
const HIGH: int = 3
const DARK: int = 4
const BED: int = 5
const BATCH_OF: Dictionary[String, int] = {"cave|floor": FLOOR, "cave|walls": WALLS, "cave|top": TOP, "cave|high": HIGH, "cave|dark": DARK, "cave|bed": BED}
const BED_SHARE: float = 0.6
const LOAD_REACH: float = 208.0
const ASKED_MOST: int = 4
const MOST_HOLES: int = 16
const TAKEN_A_FRAME: int = 2
const GROUND_DUST: Color = Color(0.56, 0.52, 0.47)
const GROUND_SHARE: float = 0.5
const GROUND_LIFT: float = 0.05
const CUT_RADIUS: float = 4.0
const THIRD_CUT_SHARE: float = 0.2
const CUT_RADIUS_MOST: float = 9.0

func _init() -> void:
	name = "CaveShellDraw"
	add_child(_formations)
	add_child(_secrets)

func follow(shells: TileStore, frame: String, storeys: Array[int], origin: Vector3i, here: Vector3, window: MapWindow) -> void:
	FrameBudget.begin(&"cave_shell")
	_regime = window.view_regime() if window != null else ViewRegime.MAP
	var inside: bool = _regime != ViewRegime.MAP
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
		ask_near(frame, storeys, here + Vector3(origin.x * Grid.SIZE, 0.0, -origin.y * Grid.SIZE))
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

func ask_near(frame: String, storeys: Array[int], at: Vector3) -> void:
	if _asked.size() >= ASKED_MOST:
		return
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
			if off.length() <= LOAD_REACH:
				wanted.append([off.length_squared(), key, cells[cell]])
	wanted.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	for row: Array in wanted.slice(0, ASKED_MOST - _asked.size()):
		_asked[row[1]] = true
		_jobs.run(&"cave_shell", _jobs.stamp(&"cave_shell"), CaveShellDraw.batches_of.bind(file, row[2]), take_up.bind(str(row[1])))

static func add_batch(mesh: ArrayMesh, arrays: Array) -> void:
	var format: int = 0
	for part: int in CUSTOM_PARTS:
		if arrays[Mesh.ARRAY_CUSTOM0 + part] != null:
			format |= Mesh.ARRAY_CUSTOM_RGBA8_UNORM << (Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT + part * Mesh.ARRAY_FORMAT_CUSTOM_BITS)
	GpuReadback.add_shown(mesh, Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, format)

static func warm_drawn() -> Array[Dictionary]:
	var store: TileStore = TileStore.read(BakeFolder.folder().path_join(TileStore.NAME))
	var shapes: Dictionary[String, bool] = {}
	var drawn: Array[Dictionary] = []
	for frame: String in store.frames:
		var storeys: Dictionary = (store.frames[frame] as Dictionary).get("storeys", {})
		for storey: String in storeys:
			var cells: Dictionary = storeys[storey]
			for cell: String in cells:
				for one: Array in batches_of(store, cells[cell]):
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
	return "%s|%s" % ["dark" if int(one[0]) == DARK else "rock", "".join(present)]

static func warm_piece(one: Array) -> MeshInstance3D:
	var mesh := ArrayMesh.new()
	add_batch(mesh, one[1])
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	if int(one[0]) == DARK:
		piece.material_override = CaveLight.lost_ceiling()
	else:
		var rock := ShaderMaterial.new()
		rock.shader = TOP_SHADER
		piece.material_override = rock
	return piece

static func batches_of(store: TileStore, row: Array) -> Array:
	var out: Array = []
	for one: Array in (store.tile_at(row).get(TileStore.GEOMETRY, {}) as Dictionary).get("batches", []):
		var batch: int = BATCH_OF.get(store.material_key(int(one[1])), -1)
		if batch < 0:
			store.fault("a batch of a material the cave shell does not draw")
			continue
		out.append([batch, one[2]])
	return out

static func meshes_of(batches: Array) -> Array:
	var seen := ArrayMesh.new()
	var within := ArrayMesh.new()
	var seen_batches := PackedInt32Array()
	var within_batches := PackedInt32Array()
	for one: Array in batches:
		var batch: int = one[0]
		var inside: bool = batch == HIGH or batch == DARK
		add_batch(within if inside else seen, one[1])
		(within_batches if inside else seen_batches).append(batch)
	return [[seen, seen_batches], [within, within_batches]]

func dress(meshes: Array, colour: String) -> void:
	for part: Array in meshes:
		var batches: PackedInt32Array = part[1]
		for surface: int in range(batches.size()):
			(part[0] as ArrayMesh).surface_set_material(surface, material_for(batches[surface], colour))

func take_up(batches: Variant, key: String) -> void:
	if not _asked.erase(key) or not batches is Array:
		return
	var frame: String = key.get_slice("|", 0)
	var meshes: Array = meshes_of(batches)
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
		_materials[key] = shell_rock(colour_of(colour) * BED_SHARE)
	return _materials[key]

func material_for(batch: int, colour: String) -> Material:
	match batch:
		FLOOR:
			return ground_of(colour)
		TOP:
			return top_of(colour)
		DARK:
			return dark_material()
		BED:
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
		if WayShape.arrow_only(anchor):
			continue
		if WayShape.shell_cut(anchor):
			continue
		var rect: Rect2 = RoomSpots.hole_rect(anchor).grow(WayShape.opening_margin())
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
		var ground: ShaderMaterial = shell_rock(colour_of(colour).lerp(GROUND_DUST, GROUND_SHARE))
		ground.set_shader_parameter("lift", GROUND_LIFT)
		_materials[key] = ground
	return _materials[key]

func shell_rock(base: Color) -> ShaderMaterial:
	var made: ShaderMaterial = RockMass.rock_material(base).duplicate() as ShaderMaterial
	made.shader = TOP_SHADER
	var arrays: Dictionary = stone_arrays(file.layers if file != null else [""])
	made.set_shader_parameter("rock_textured", not arrays.is_empty())
	for parameter: String in arrays:
		made.set_shader_parameter(parameter, arrays[parameter])
	return made

const CAVE_STONES: Dictionary[String, String] = {
	"stone_maps": "res://assets/mountain/cave_stones_albedo_height.png",
	"stone_normals": "res://assets/mountain/cave_stones_normals.png",
}
const CAVE_STONE_LAYERS: Array[String] = ["", "ice", "hewn", "earth", "mud", "wood", "bark", "web", "granite", "marble", "basalt",
	"limestone", "chalk", "sandstone", "slate", "obsidian"]
const CUSTOM_PARTS: int = 3

static func stone_arrays(layers: Array) -> Dictionary:
	if layers.size() > CAVE_STONE_LAYERS.size():
		return _flat("the cave file names %d surfaces, the game knows %d" % [layers.size(), CAVE_STONE_LAYERS.size()])
	for i: int in layers.size():
		if str(layers[i]) != CAVE_STONE_LAYERS[i]:
			return _flat("the cave file's surface %d is \"%s\", the game's \"%s\"" % [i, layers[i], CAVE_STONE_LAYERS[i]])
	var made: Dictionary = {}
	for parameter: String in CAVE_STONES:
		var path: String = CAVE_STONES[parameter]
		var array: TextureLayered = load(path) as TextureLayered if ResourceLoader.exists(path) else null
		if array == null:
			return _flat("%s is not imported (tools/store.sh pull, then an import)" % path)
		if array.get_layers() < layers.size():
			return _flat("%s holds %d surfaces, the cave file names %d (pull and import again)" % [path, array.get_layers(), layers.size()])
		made[parameter] = array
	return made


static func _flat(why: String) -> Dictionary:
	push_warning("CaveShellDraw: the caves are drawn in flat colour: " + why)
	return {}

func set_secret_cuts(cuts: PackedVector4Array) -> void:
	var held := PackedVector4Array(cuts)
	held.resize(CaveSecretDraw.MOST)
	for material: Material in _materials.values() + _tops.values():
		if material is ShaderMaterial and (material as ShaderMaterial).shader == TOP_SHADER:
			(material as ShaderMaterial).set_shader_parameter("secret_cuts", held)
			(material as ShaderMaterial).set_shader_parameter("secret_cut_count", cuts.size())

func dark_material() -> Material:
	if not _materials.has("#dark"):
		_materials["#dark"] = CaveLight.lost_ceiling()
	return _materials["#dark"]

func clear_to(focus: Vector3) -> void:
	for colour: String in _tops:
		_tops[colour].set_shader_parameter("cut_focus", focus)
	var camera: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	var radius: float = third_cut(camera.global_position.distance_to(focus)) if camera != null and _regime == ViewRegime.THIRD else 0.0
	for key: String in _materials:
		if key.begins_with("#"):
			continue
		var wall := _materials[key] as ShaderMaterial
		if wall != null:
			wall.set_shader_parameter("cut_focus", focus)
			wall.set_shader_parameter("cut_radius", radius)

static func third_cut(distance: float) -> float:
	return clampf(distance * THIRD_CUT_SHARE, CUT_RADIUS, CUT_RADIUS_MOST)

func top_of(colour: String) -> ShaderMaterial:
	if not _tops.has(colour):
		var top: ShaderMaterial = (material_of(colour) as ShaderMaterial).duplicate() as ShaderMaterial
		top.shader = TOP_SHADER
		top.set_shader_parameter("lift", 0.06)
		top.set_shader_parameter("cut_radius", CUT_RADIUS)
		_tops[colour] = top
	return _tops[colour]

func material_of(colour: String) -> Material:
	if not _materials.has(colour):
		_materials[colour] = shell_rock(colour_of(colour))
	return _materials[colour]

static func colour_of(look: String) -> Color:
	return Color.html(look)
