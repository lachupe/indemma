class_name LavaPool
extends RefCounted

# Lava (the user, 2026-10-09: "Pools of lava are dangerous, but not deathtraps. All deathtrap rooms are marked by
# mmapper. That is certain. Btw, lava is not red or glowing, gotta fix that."). A room that IS lava -- its name says a
# pool, a lake or a pit of lava or magma (the eight Pools of Lava of Moria's Great Hall) -- was drawn as its terrain's
# cave floor, dark; a bridge over lava (MapPresentation.over_lava()) had the water's look run red under it, lit by the
# room alone, which under rock is nothing. Such a room is not a deathtrap: only a room MMapper flags DEATHTRAP is
# (MapPresentation.is_deathtrap()), and nothing here leaves a room undrawn.
#
# build() lays a sheet of molten rock over the floor (res://src/runtime/world/shaders/lava.gdshader: unshaded, so it glows in
# the dark; crust towards the sides the pool ends at) and hangs a low red light over it, a room lamp like the others
# (RenderLayers.LAMP_GROUP: MapLighting fades it by distance from the body), which reaches the walls, the ceiling
# and anyone standing by. A room whose words only NAME lava somewhere near ("light from the pools of lava") is not
# lava; where the readings give it a lamp of the kind `lava` (RoomLamps) that is its light.

const LavaShader: Shader = preload("res://src/runtime/world/shaders/lava.gdshader")

# A room's name that says the room is lava.
# (the list: data/vocab/room_words.json, "lava_pool.NAMES")
## The sheet's name in the room's ground, and the light's in the room.
const SHEET: String = "Lava"
const GLOW: String = "LavaGlow"
## How far over the floor's level the sheet lies, and how far under a bridge's deck (the drop MapTerrain lays the red
## water at there, a little over it).
const OVER_FLOOR: float = 0.16
const UNDER_DECK: float = -2.4
## The light: its strength, colour, reach and height over the sheet. It reaches a room and a half, so the walls and
## the ceiling of the rooms beside a pool are red on the pool's side.
const GLOW_ENERGY: float = 2.4
const GLOW_COLOR := Color(1.0, 0.36, 0.14)
const GLOW_RANGE: float = 22.0
const GLOW_HEIGHT: float = 1.6
## How many points across a room's sheet.
const GRID: int = 8

## Whether a room is lava by its name (NAMES).
static func named(catalogue: MapCatalogue, id: String) -> bool:
	if catalogue == null or not catalogue.rooms.has(id):
		return false
	return _pattern().search(str(catalogue.rooms[id].get("name", "")).to_lower()) != null

static func _pattern() -> RegEx:
	# Made as it is asked for: a pattern kept in a static would be one more static var (tests/architecture_smoke.gd).
	return WordLists.rx("lava_pool.NAMES")

## Lays the lava of a room that is lava, or of a bridge over lava, and lights it. Whether it did. Not in a miniature,
## whose rooms are too small for a light each; called once the room's ground is laid, before it is put on its layers.
static func molten(surface: SurfaceTool, at: Vector3, heat: float) -> void:
	surface.set_normal(Vector3.UP)
	surface.set_color(Color(heat, heat, heat, 1.0))
	surface.add_vertex(at)

static func sheet_of(surface: SurfaceTool) -> MeshInstance3D:
	var sheet := MeshInstance3D.new()
	sheet.name = SHEET
	sheet.mesh = GpuReadback.shown(surface)
	sheet.material_override = MaterialLibrary.shaded(LavaShader)
	DrawReach.none(sheet)
	return sheet

static func warm_drawn() -> Array[Dictionary]:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for at: Vector3 in [Vector3.ZERO, Vector3.RIGHT, Vector3.BACK]:
		molten(surface, at, 1.0)
	return [{"piece": sheet_of(surface)}]

static func build(view: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay) -> bool:
	if catalogue == null or view.miniature or not catalogue.rooms.has(view.id) or RoomGroundFrame.ground_node(view).has_node(SHEET):
		return false
	var pool: bool = named(catalogue, view.id)
	var spanned: bool = not pool and view.bridge and BakedRooms.flag(catalogue, view.id, "over_lava")
	if not pool and not spanned:
		return false
	# Molten up to a side another room of lava lies across; crust at the others (the rim), and all of it under a bridge.
	var open: Array[bool] = [spanned, spanned, spanned, spanned]
	if pool:
		for side: int in range(4):
			for other: Variant in catalogue.layout.beside(view.id, side):
				open[side] = open[side] or named(catalogue, str(other))
	var half: float = Grid.SIZE * 0.5
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	# The sheet's points stand as close as the floor it lies on is known (FIX.746): a cave field's own step (CaveRoomField.STEP), so
	# that no step of the shell's floor between two points leaves the lava floating over it or sunk under it; else GRID.
	var cells: int = int(roundf(Grid.SIZE / CaveRoomField.STEP)) if not spanned and CaveRoomField.of(view) != null else GRID
	var heats := PackedFloat32Array()
	for j: int in range(cells + 1):
		for i: int in range(cells + 1):
			# How far in from the nearest rim, as a share of two points' width.
			var inward: float = INF
			if not open[0]: inward = minf(inward, float(i))
			if not open[2]: inward = minf(inward, float(cells - i))
			if not open[1]: inward = minf(inward, float(j))
			if not open[3]: inward = minf(inward, float(cells - j))
			# Rising over the outer quarter of the room: the shader stops the lava along a wandering line inside it.
			heats.append(1.0 if inward == INF else clampf(inward * GRID / cells / 2.0, 0.0, 1.0))
	var level: float = UNDER_DECK if spanned else OVER_FLOOR
	for j: int in range(cells):
		for i: int in range(cells):
			for corner: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
				var at := Vector3(-half + Grid.SIZE * corner.x / cells, 0.0, -half + Grid.SIZE * corner.y / cells)
				at.y = level + (0.0 if spanned else DrawnGround.in_room(view, at))
				molten(surface, at, heats[corner.y * (cells + 1) + corner.x])
	var sheet: MeshInstance3D = sheet_of(surface)
	# Its layer before it is in the tree (RenderLayers.UNDRAWN_LAYER says why).
	if view.sky == BakedRooms.UNDERGROUND:
		sheet.layers = RenderLayers.ROCK_LAYER
	RoomGroundFrame.ground_node(view).add_child(sheet)
	if not view.has_node(GLOW):
		var light := OmniLight3D.new()
		light.name = GLOW
		light.position = Vector3(0.0, level + GLOW_HEIGHT + (0.0 if spanned else DrawnGround.in_room(view, Vector3.ZERO)), 0.0)
		light.light_color = GLOW_COLOR
		light.omni_range = GLOW_RANGE
		light.omni_attenuation = 1.1
		light.light_specular = 0.0
		light.shadow_enabled = false
		# Out until MapLighting gives it its share, as a lamp is (MapRoomView.build_lamp()).
		light.light_energy = 0.0
		light.visible = false
		light.set_meta("energy", GLOW_ENERGY)
		light.add_to_group(RenderLayers.LAMP_GROUP)
		MapLighting.lamp_built()
		view.add_child(light)
	return true
