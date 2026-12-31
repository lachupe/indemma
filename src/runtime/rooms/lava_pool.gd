class_name LavaPool
extends RefCounted
const LapSpy_lava_pool = preload("res://tools/lap_spy.gd")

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

static func named(catalogue: MapCatalogue, id: String) -> bool:
	LapSpy_lava_pool.lap("lava_pool:38")
	if catalogue == null or not catalogue.room_table.has(id):
		LapSpy_lava_pool.lap("lava_pool:39")
		return false
	LapSpy_lava_pool.lap("lava_pool:40")
	return _pattern().search(catalogue.room_table.name_of(id).to_lower()) != null

static func _pattern() -> RegEx:
	# Made as it is asked for: a pattern kept in a static would be one more static var (tests/architecture_smoke.gd).
	LapSpy_lava_pool.lap("lava_pool:44")
	return WordLists.rx("lava_pool.NAMES")

static func molten(surface: SurfaceTool, at: Vector3, heat: float) -> void:
	LapSpy_lava_pool.lap("lava_pool:47")
	surface.set_normal(Vector3.UP)
	LapSpy_lava_pool.lap("lava_pool:48")
	surface.set_color(Color(heat, heat, heat, 1.0))
	LapSpy_lava_pool.lap("lava_pool:49")
	surface.add_vertex(at)

static func sheet_of(surface: SurfaceTool) -> MeshInstance3D:
	LapSpy_lava_pool.lap("lava_pool:52")
	var sheet := MeshInstance3D.new()
	LapSpy_lava_pool.lap("lava_pool:53")
	sheet.name = SHEET
	LapSpy_lava_pool.lap("lava_pool:54")
	sheet.mesh = GpuReadback.shown(surface)
	LapSpy_lava_pool.lap("lava_pool:55")
	sheet.material_override = MaterialLibrary.shaded(LavaShader)
	LapSpy_lava_pool.lap("lava_pool:56")
	DrawReach.none(sheet)
	LapSpy_lava_pool.lap("lava_pool:57")
	return sheet

static func warm_drawn() -> Array[Dictionary]:
	LapSpy_lava_pool.lap("lava_pool:60")
	var surface := SurfaceTool.new()
	LapSpy_lava_pool.lap("lava_pool:61")
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_lava_pool.lap("lava_pool:62")
	for at: Vector3 in [Vector3.ZERO, Vector3.RIGHT, Vector3.BACK]:
		LapSpy_lava_pool.lap("lava_pool:63")
		molten(surface, at, 1.0)
	LapSpy_lava_pool.lap("lava_pool:64")
	return [{"piece": sheet_of(surface)}]

static func build(view: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay) -> bool:
	LapSpy_lava_pool.lap("lava_pool:67")
	if catalogue == null or view.miniature or not catalogue.room_table.has(view.id) or RoomGroundFrame.ground_node(view).has_node(SHEET):
		LapSpy_lava_pool.lap("lava_pool:68")
		return false
	LapSpy_lava_pool.lap("lava_pool:69")
	var pool: bool = named(catalogue, view.id)
	LapSpy_lava_pool.lap("lava_pool:70")
	var spanned: bool = not pool and view.bridge and BakedRooms.flag(catalogue, view.id, "over_lava")
	LapSpy_lava_pool.lap("lava_pool:71")
	if not pool and not spanned:
		LapSpy_lava_pool.lap("lava_pool:72")
		return false
	LapSpy_lava_pool.lap("lava_pool:73")
	var open: Array[bool] = [spanned, spanned, spanned, spanned]
	LapSpy_lava_pool.lap("lava_pool:74")
	if pool:
		LapSpy_lava_pool.lap("lava_pool:75")
		for side: int in range(4):
			LapSpy_lava_pool.lap("lava_pool:76")
			for other: Variant in catalogue.layout.beside(view.id, side):
				LapSpy_lava_pool.lap("lava_pool:77")
				open[side] = open[side] or named(catalogue, str(other))
	LapSpy_lava_pool.lap("lava_pool:78")
	var half: float = Grid.SIZE * 0.5
	LapSpy_lava_pool.lap("lava_pool:79")
	var surface := SurfaceTool.new()
	LapSpy_lava_pool.lap("lava_pool:80")
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_lava_pool.lap("lava_pool:81")
	var heats := PackedFloat32Array()
	LapSpy_lava_pool.lap("lava_pool:82")
	for j: int in range(GRID + 1):
		LapSpy_lava_pool.lap("lava_pool:83")
		for i: int in range(GRID + 1):
			LapSpy_lava_pool.lap("lava_pool:84")
			var inward: float = INF
			LapSpy_lava_pool.lap("lava_pool:85")
			if not open[0]: inward = minf(inward, float(i))
			LapSpy_lava_pool.lap("lava_pool:86")
			if not open[2]: inward = minf(inward, float(GRID - i))
			LapSpy_lava_pool.lap("lava_pool:87")
			if not open[1]: inward = minf(inward, float(j))
			LapSpy_lava_pool.lap("lava_pool:88")
			if not open[3]: inward = minf(inward, float(GRID - j))
			LapSpy_lava_pool.lap("lava_pool:89")
			heats.append(1.0 if inward == INF else clampf(inward / 2.0, 0.0, 1.0))
	LapSpy_lava_pool.lap("lava_pool:90")
	var level: float = UNDER_DECK if spanned else DrawnGround.in_room(view, Vector3.ZERO) + OVER_FLOOR
	LapSpy_lava_pool.lap("lava_pool:91")
	for j: int in range(GRID):
		LapSpy_lava_pool.lap("lava_pool:92")
		for i: int in range(GRID):
			LapSpy_lava_pool.lap("lava_pool:93")
			for corner: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
				LapSpy_lava_pool.lap("lava_pool:94")
				var at := Vector3(-half + Grid.SIZE * corner.x / GRID, level, -half + Grid.SIZE * corner.y / GRID)
				LapSpy_lava_pool.lap("lava_pool:95")
				molten(surface, at, heats[corner.y * (GRID + 1) + corner.x])
	LapSpy_lava_pool.lap("lava_pool:96")
	var sheet: MeshInstance3D = sheet_of(surface)
	LapSpy_lava_pool.lap("lava_pool:97")
	if view.sky == BakedRooms.UNDERGROUND:
		LapSpy_lava_pool.lap("lava_pool:98")
		sheet.layers = RenderLayers.ROCK_LAYER
	LapSpy_lava_pool.lap("lava_pool:99")
	RoomGroundFrame.ground_node(view).add_child(sheet)
	LapSpy_lava_pool.lap("lava_pool:100")
	if not view.has_node(GLOW):
		LapSpy_lava_pool.lap("lava_pool:101")
		var light := OmniLight3D.new()
		LapSpy_lava_pool.lap("lava_pool:102")
		light.name = GLOW
		LapSpy_lava_pool.lap("lava_pool:103")
		light.position = Vector3(0.0, level + GLOW_HEIGHT, 0.0)
		LapSpy_lava_pool.lap("lava_pool:104")
		light.light_color = GLOW_COLOR
		LapSpy_lava_pool.lap("lava_pool:105")
		light.omni_range = GLOW_RANGE
		LapSpy_lava_pool.lap("lava_pool:106")
		light.omni_attenuation = 1.1
		LapSpy_lava_pool.lap("lava_pool:107")
		light.light_specular = 0.0
		LapSpy_lava_pool.lap("lava_pool:108")
		light.shadow_enabled = false
		LapSpy_lava_pool.lap("lava_pool:109")
		light.light_energy = 0.0
		LapSpy_lava_pool.lap("lava_pool:110")
		light.visible = false
		LapSpy_lava_pool.lap("lava_pool:111")
		light.set_meta("energy", GLOW_ENERGY)
		LapSpy_lava_pool.lap("lava_pool:112")
		light.add_to_group(RenderLayers.LAMP_GROUP)
		LapSpy_lava_pool.lap("lava_pool:113")
		MapLighting.lamp_built()
		LapSpy_lava_pool.lap("lava_pool:114")
		view.add_child(light)
	LapSpy_lava_pool.lap("lava_pool:115")
	return true
