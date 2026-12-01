class_name CaveShellDraw
extends Node3D
## Draws the bake's cave shells (CaveShellFile) of the frame the window shows, one node a tile, loaded round the player on a worker. SideDraw owns it.
## Walls and ceiling face into the cave, so from the map camera the near wall and the ceiling are not drawn; the rim and cap face up.

var file: CaveShellFile = null
## Tiles built, by "frame|storey|tx,tz": a node holding a "map" mesh and an "inside" mesh.
var _built: Dictionary[String, Node3D] = {}
## Tiles asked of a worker and not taken up yet.
var _asked: Dictionary[String, bool] = {}
var _jobs := JobQueue.new()
var _shown: Array = []
var _holes_for: Array = []
var _materials: Dictionary[String, Material] = {}
## The surfaces' texture arrays (stone_arrays()), by the list of layers they were made for: shared by every shell drawn.
static var _stones: Dictionary[String, Dictionary] = {}
var _tops: Dictionary[String, ShaderMaterial] = {}
var _inside: bool = false
var _formations := CaveFormationDraw.new()
var _secrets := CaveSecretDraw.new()
var _cells := CaveShellCells.new()
var _cells_for: int = -1

const TOP_SHADER: Shader = preload("res://src/runtime/world/shaders/cave_shell_top.gdshader")
## The batches of a tile (bake/cave_shell/packing.py). HIGH and DARK are seen only from inside (first person): the map view
## keeps the low rock top, however high the cave.
const FLOOR: int = 0
const WALLS: int = 1
const TOP: int = 2
const HIGH: int = 3
const DARK: int = 4
const BED: int = 5
## How much of its rock's colour the bed under the solid rock keeps: what shows where the top is cut away.
const BED_SHARE: float = 0.6
## How far round the player tiles are loaded, in units: past the far side of an enormous cavern's view.
const LOAD_REACH: float = 208.0
## Tiles on their way at once, and taken up a frame.
const ASKED_MOST: int = 4
## The floor holes one material holds (cave_shell_top.gdshader), and how far past a way's footprint a hole runs.
const MOST_HOLES: int = 16
const HOLE_MARGIN: float = 0.1
const TAKEN_A_FRAME: int = 2
## The ground is the rock worn to dust: paler than its walls, so the floor reads from the map camera.
const GROUND_DUST: Color = Color(0.56, 0.52, 0.47)
const GROUND_SHARE: float = 0.5
const GROUND_LIFT: float = 0.05
## A ceiling lost in darkness.
const UNSEEN: Color = Color(0.012, 0.011, 0.012)
## Units round the line from the camera to the figure where the rock's top is left out.
const CUT_RADIUS: float = 4.0

func _init() -> void:
	name = "CaveShellDraw"
	add_child(_formations)
	add_child(_secrets)

## Shows the shell of `frame`'s `storeys`, placed for the window's `origin`, and has the tiles round `here` (window space) loaded.
func follow(shells: CaveShellFile, frame: String, storeys: Array[int], origin: Vector3i, inside: bool, here: Vector3, window: MapWindow = null) -> void:
	FrameBudget.begin(&"cave_shell")
	_jobs.poll(TAKEN_A_FRAME)
	var changed: bool = shells != file
	if changed:
		for key: String in _built.keys() + _asked.keys():
			forget(key.get_slice("|", 0))   # the tiles of another file's shell (a map read again) go with it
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

## Each built tile shown or hidden, and placed for the window.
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

## Asks a worker for the nearest tiles not loaded yet, on the storeys drawn.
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
		_jobs.run(&"cave_shell", _jobs.stamp(&"cave_shell"), file.batches_of.bind(row[2]), take_up.bind(str(row[1])))

## A tile's batches, on the main thread: one mesh of what the map camera sees, one of what only the inside sees.
func take_up(batches: Variant, key: String) -> void:
	if not _asked.erase(key) or not batches is Array:
		return
	var frame: String = key.get_slice("|", 0)
	var colour: String = file.look_of(frame)
	var seen := ArrayMesh.new()
	var within := ArrayMesh.new()
	for row: Array in (batches as Array):
		var batch: int = row[0]
		var mesh: ArrayMesh = within if batch == HIGH or batch == DARK else seen
		CaveShellFile.add_batch(mesh, row[1])
		mesh.surface_set_material(mesh.get_surface_count() - 1, material_for(batch, colour))
	var node := Node3D.new()
	node.name = "Shell_%d" % _built.size()
	for layer: Array in [["map", seen], ["inside", within]]:
		if (layer[1] as ArrayMesh).get_surface_count() == 0:
			continue
		var part := MeshInstance3D.new()
		part.name = layer[0]
		part.mesh = layer[1]
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		part.set_instance_shader_parameter(&"shell_storey", float(key.get_slice("|", 1)))
		node.add_child(part)
	_built[key] = node
	show_inside(node)
	add_child(node)
	place(key)
	_cells_for = -1

## With Discovery mode on, the rock of the rooms the map would not build left out (CaveShellCells), under `catalogue`'s rule as it stands.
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

## The frame cache let `frame` go: its tiles go with it, and what is on its way for it is dropped when it arrives.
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

## Cuts the shell's floor where the rooms drawn have a way down the bake did not cut (a hand's place, a way over the ground, a hidden way found):
## the way's own footprint, nearest `here` first.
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
		if view.room_build != null and view.room_build.catalogue.discovery != null \
				and view.room_build.catalogue.discovery.secret_unknown(view.room_build.catalogue, view.id, "down"):
			continue   # a hidden way down: the floor stays whole
		var anchor: Dictionary = view.anchors["exit:down"]
		if RoomWays.arrow_only(anchor):
			continue
		if RoomLayout.baked(anchor) and not file.way_hidden(view.id, "down"):
			continue   # the bake cut this way's shaft through the shell (ADR 0185); a hidden way's floor is whole in the file, so found, it is cut here
		var rect: Rect2 = RoomLayout.hole_rect(anchor).grow(HOLE_MARGIN)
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

## The ground: the place's rock, trodden.
func ground_of(colour: String) -> Material:
	var key: String = "#ground " + colour
	if not _materials.has(key):
		var ground: ShaderMaterial = shell_rock(colour_of(colour).lerp(GROUND_DUST, GROUND_SHARE))   # with the holes ways down are cut in (cut_holes())
		ground.set_shader_parameter("lift", GROUND_LIFT)
		_materials[key] = ground
	return _materials[key]

## The shell's rock tinted `base`: the rock's material (RockMass.rock_material()) on the shell's shader, so that a found secret can be cut
## out of it, with every surface the file names in its texture arrays (stone_arrays(), FEAT.453): each point picks its own by its layer bytes.
func shell_rock(base: Color) -> ShaderMaterial:
	var made: ShaderMaterial = RockMass.rock_material(base).duplicate() as ShaderMaterial
	made.shader = TOP_SHADER
	var arrays: Dictionary = stone_arrays(file.layers if file != null else [""])
	made.set_shader_parameter("rock_textured", not arrays.is_empty())
	for parameter: String in arrays:
		made.set_shader_parameter(parameter, arrays[parameter])
	return made

## The pictures of the surfaces `layers` names (RockMass.maps_of(): "" the land's rock), as one texture array a shader parameter
## ("stone_maps", "stone_normals"), a slice a layer in their order; made once a list. A surface whose pictures are not installed takes the
## land's rock's; {} where not even those are (the shell is then the palette's flat colour, as before the mountain pack).
static func stone_arrays(layers: Array) -> Dictionary:
	var key: String = "|".join(PackedStringArray(layers.map(func(l: Variant) -> String: return str(l))))
	if _stones.has(key):
		return _stones[key]
	var rock: Dictionary = RockMass.maps_of("")
	var made: Dictionary = {}
	if not rock.is_empty():
		for parameter: String in ["rock_map", "rock_normals"]:
			var images: Array[Image] = []
			for layer: Variant in layers:
				var maps: Dictionary = RockMass.maps_of(str(layer)) if not str(layer).is_empty() else rock
				var texture: Texture2D = (maps if not maps.is_empty() else rock)[parameter]
				images.append(slice_of(texture, (rock[parameter] as Texture2D).get_size()))
			var array := Texture2DArray.new()
			if array.create_from_images(images) == OK:
				made["stone_maps" if parameter == "rock_map" else "stone_normals"] = array
		if made.size() < 2:
			made.clear()
	_stones[key] = made
	return made

## A picture as a slice of a texture array: RGBA8 at `size`, with mipmaps, as every slice must be the same.
static func slice_of(texture: Texture2D, size: Vector2i) -> Image:
	var image: Image = texture.get_image()
	if image.is_compressed():
		image.decompress()
	if image.get_format() != Image.FORMAT_RGBA8:
		image.convert(Image.FORMAT_RGBA8)
	if Vector2i(image.get_size()) != size:
		image.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
	if not image.has_mipmaps():
		image.generate_mipmaps()
	return image

## Where found secrets stand in for the rock, in the world: (min x, min z, max x, max z) each.
func set_secret_cuts(cuts: PackedVector4Array) -> void:
	var held := PackedVector4Array(cuts)
	held.resize(CaveSecretDraw.MOST)
	for material: Material in _materials.values() + _tops.values():
		if material is ShaderMaterial and (material as ShaderMaterial).shader == TOP_SHADER:
			(material as ShaderMaterial).set_shader_parameter("secret_cuts", held)
			(material as ShaderMaterial).set_shader_parameter("secret_cut_count", cuts.size())

func dark_material() -> Material:
	if not _materials.has("#dark"):
		_materials["#dark"] = MaterialLibrary.standard(UNSEEN, 1.0, MaterialLibrary.UNSHADED)
	return _materials["#dark"]

## Keeps the figure in sight from above: the rock's top is left out between the camera and `focus` (global).
func clear_to(focus: Vector3) -> void:
	for colour: String in _tops:
		_tops[colour].set_shader_parameter("cut_focus", focus)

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

## The colour of a look (CaveShellFile.look_of()).
static func colour_of(look: String) -> Color:
	return Color.html(look)
