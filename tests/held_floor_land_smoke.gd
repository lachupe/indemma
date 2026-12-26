# tier: fast
extends "res://tests/test_support.gd"

const WorldTerrainScript = preload("res://src/runtime/world/world_terrain.gd")

func run() -> void:
	floor_follows_the_surface()
	held_room_left_to_land_until_its_floor_draws()
	held_room_cut_exactly_once_its_floor_draws()
	one_storey_land_lies_under_a_hidden_floor()
	cut_land_stands_behind_an_underground_side()
	land_inputs_of_another_version_refused()
	land_inputs_name_the_held_rooms()
	end_test(1 if failed else 0)

var failed: bool = false

func floor_follows_the_surface() -> void:
	var view := MapRoomView.new()
	get_root().add_child(view)
	check(not view.floor_drawn(), "A room with no ground draws no floor")
	view.ground = Node3D.new()
	view.ground.name = "Ground"
	view.add_child(view.ground)
	var surface := MeshInstance3D.new()
	surface.name = RoomAttach.GROUND_NODE
	view.ground.add_child(surface)
	check(view.floor_drawn(), "A shown ground with its surface draws the floor")
	surface.visible = false
	check(not view.floor_drawn(), "A shown ground whose surface is hidden (a floor seen through to the cellar) draws no floor")
	surface.visible = true
	view.ground.visible = false
	check(not view.floor_drawn(), "A hidden ground (under a standing house model) draws no floor")
	view.free()

func held_room_left_to_land_until_its_floor_draws() -> void:
	var held: Dictionary[String, bool] = {"7": true}
	var none: Callable = func(_id: String) -> bool: return false
	var all: Callable = func(_id: String) -> bool: return true
	check(GroundTextures.left_to_land(false, held, "7", none), "A held room whose floor is not drawn is left to the land")
	check(not GroundTextures.left_to_land(false, held, "7", all), "A held room whose floor draws is cut from the land")
	check(not GroundTextures.left_to_land(false, held, "8", none), "A room not held is cut whether or not its floor draws")
	check(GroundTextures.left_to_land(true, held, "8", all), "A room the land draws is the land's")

func held_room_cut_exactly_once_its_floor_draws() -> void:
	var held: Dictionary[String, bool] = {"7": true, "8": true, "9": true}
	var rects: Dictionary = {"7": Rect2(247.5, -172.25, 0.625, 0.5), "8": Rect2(10.0, 20.0, 0.25, 0.25), "9": Rect2(3.0, 3.0, 1.0, 1.0)}
	var rect_of: Callable = func(id: String) -> Rect2: return rects[id]
	var no_land: Callable = func(_id: String) -> bool: return false
	var land_of_nine: Callable = func(id: String) -> bool: return id == "9"
	var none: Callable = func(_id: String) -> bool: return false
	var all: Callable = func(_id: String) -> bool: return true
	var seven: Callable = func(id: String) -> bool: return id == "7"
	check(WorldTerrainScript.floor_cuts(held, no_land, none, rect_of).is_empty(), "No held room is cut from the land while no floor draws")
	var cuts: Array[Rect2] = WorldTerrainScript.floor_cuts(held, no_land, seven, rect_of)
	check(cuts.size() == 1 and cuts[0] == rects["7"], "A held room whose floor draws is cut from the land by its own rectangle: %s" % [cuts])
	cuts = WorldTerrainScript.floor_cuts(held, land_of_nine, all, rect_of)
	check(cuts.size() == 2 and not cuts.has(rects["9"]), "A held room the land draws stays the land's, as the mask leaves it: %s" % [cuts])
	var bytes := PackedByteArray()
	bytes.resize(4 * GroundRaster.MASK_TEXELS * 4 * GroundRaster.MASK_TEXELS)
	var rect := Rect2(0.0, -0.25, 0.625, 0.5)
	GroundRaster.mark_in(bytes, rect, {}, -1, 2, 4, 4)
	check(bytes.count(0) == bytes.size(), "A room of 10 by 8 in a cell of 16 covers no whole mask texel, so the mask alone cuts nothing of it")

func one_storey_land() -> FrameLandFile:
	var land := FrameLandFile.new()
	var count: int = 32
	land.header = {"per": 4, "frames": {"space:yard": {"west": 0, "north": 0, "wide": 2, "deep": 1, "offset": 0, "count": count,
		"base": 0.0, "storeys": [0, 0], "bodies": []}}}
	land.body.resize(6 * count)
	for k: int in range(count):
		land.body[2 * count + k] = FrameLandFile.ROOM
	land.loaded = true
	return land

func land_levels(land: FrameLandFile, rect: Rect2, holes: Array[Dictionary]) -> Array[float]:
	var ground: Array = FrameLand.make(land, &"space:yard", Vector3i.ZERO, [Color.WHITE], 0, FrameLand.floors_of(holes))["ground"]
	var points: PackedVector3Array = ground[0]
	var normals: PackedVector3Array = ground[1]
	var levels: Array[float] = []
	for j: int in range(5):
		for i: int in range(5):
			var at: Vector2 = rect.position + rect.size * Vector2(i + 0.37, j + 0.37) / 5.0
			var level: float = NAN
			for k: int in range(0, points.size(), 3):
				if normals[k].y > 0.5 and Geometry2D.point_is_inside_triangle(at, Vector2(points[k].x, points[k].z),
						Vector2(points[k + 1].x, points[k + 1].z), Vector2(points[k + 2].x, points[k + 2].z)):
					level = points[k].y
					break
			levels.append(level)
	return levels

func one_storey_land_lies_under_a_hidden_floor() -> void:
	var land: FrameLandFile = one_storey_land()
	var held: Dictionary[String, bool] = {"8": true}
	var hut := Rect2(-0.5 * Grid.SIZE, -0.5 * Grid.SIZE, Grid.SIZE, Grid.SIZE)
	var own: float = SurfaceRank.offset(SurfaceRank.Layer.FRAME_LAND)
	var sunk: float = -1.0
	for drawn: bool in [false, true]:
		var floor_drawn: Callable = func(_id: String) -> bool: return drawn
		var holes: Array[Dictionary] = [{"rect": hut, "floor": sunk, "socket": true, "storey": 0,
			"left_to_land": GroundTextures.left_to_land(false, held, "8", floor_drawn)}]
		var wanted: float = own + (sunk if drawn else 0.0)
		var levels: Array[float] = land_levels(land, hut, holes)
		check(levels.all(func(level: float) -> bool: return is_equal_approx(level, wanted)),
			"A one-storey frame's land fills the cell under a house model, at its own height while the floor is hidden, under the floor once it draws (drawn %s): %s"
				% [drawn, levels])
	for k: int in range(32):
		land.body[64 + k] = FrameLandFile.ROCK
	var none: Array[Dictionary] = []
	check(land_levels(land, hut, none).all(func(level: float) -> bool: return is_nan(level)), "Rock leaves the cell with no land")

func walls_at(land: FrameLandFile, hole: Dictionary, x: float, z: float, y: float, others: Array[Dictionary] = []) -> bool:
	var holes: Array[Dictionary] = [hole]
	holes.append_array(others)
	var ground: Array = FrameLand.make(land, &"space:yard", Vector3i.ZERO, [Color.WHITE], 0, FrameLand.floors_of(holes))["ground"]
	var points: PackedVector3Array = ground[0]
	var normals: PackedVector3Array = ground[1]
	for k: int in range(0, points.size(), 3):
		if absf(normals[k].x) > 0.5 and is_equal_approx(points[k].x, x) and Geometry2D.point_is_inside_triangle(Vector2(z, y),
				Vector2(points[k].z, points[k].y), Vector2(points[k + 1].z, points[k + 1].y), Vector2(points[k + 2].z, points[k + 2].y)):
			return true
	return false

func cut_land_stands_behind_an_underground_side() -> void:
	var land: FrameLandFile = one_storey_land()
	for k: int in range(32):
		land.body.encode_s16(2 * k, 1000)
		land.body[64 + k] = FrameLandFile.ROCK
		land.body.encode_s8(160 + k, 1)
	var room := Rect2(0.0, -4.0, 8.0, 8.0)
	var deep: Dictionary = {"rect": room, "floor": -4.6, "sky": BakedRooms.UNDERGROUND}
	for z: float in [-2.3, 1.7]:
		check(not walls_at(land, deep, room.end.x, z, -2.1), "No step of the cut land stands on an underground room's side (z %.1f)" % z)
		check(walls_at(land, deep, room.end.x + 4.0, z, -2.1), "The cut land's step stands one point behind the side (z %.1f)" % z)
		check(walls_at(land, deep, room.position.x - 4.0, z, -2.1), "The same behind the other side (z %.1f)" % z)
	var house: Dictionary = {"rect": room, "floor": -4.6}
	check(walls_at(land, house, room.end.x, 1.7, -2.1), "A room not under the ground keeps the step on its side")
	var door: Dictionary = deep.duplicate()
	door["doorways"] = [{"axis": 0, "plane": room.end.x, "from": -3.0, "to": -1.0, "low": -4.6, "high": -2.0}]
	check(not walls_at(land, door, room.end.x, -2.3, -3.1) and not walls_at(land, door, room.end.x + 4.0, -2.3, -3.1),
		"No land stands in the doorway's opening")
	check(walls_at(land, door, room.end.x, -2.3, -1.1), "Over the doorway the step stays on the side")
	for k: int in range(32):
		land.body[64 + k] = FrameLandFile.OPEN
		land.body.encode_s8(160 + k, 0)
	check(walls_at(land, deep, room.end.x, 1.7, -2.1), "Land that is not cut away keeps its height beside the room")
	var higher: Dictionary = {"rect": Rect2(room.end.x, room.position.y, 8.0, 8.0), "floor": -1.6, "sky": BakedRooms.UNDERGROUND}
	check(not walls_at(land, deep, room.end.x, 1.7, -3.1, [higher]), "No step up to a higher room's floor stands on the underground room's side")
	check(walls_at(land, deep, room.end.x + 4.0, 1.7, -3.1, [higher]), "The step up to the higher floor stands one point behind the side")

func write_inputs(folder: String, value: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	var file := FileAccess.open_compressed(folder.path_join(LandInputsFile.FILE), FileAccess.WRITE, FileAccess.COMPRESSION_DEFLATE)
	file.store_var(value)
	file.close()

func one_cell(version: int) -> Dictionary:
	return {"format": LandInputsFile.FORMAT, "version": version, "box": Rect2(0, 0, 1, 1), "palette": {}, "plate_cuts": [],
		"held_rooms": {"": ["7"], "space:yard": ["8"]}, "country": PackedByteArray([0]), "rock": PackedByteArray(), "owned": PackedByteArray([255])}

func land_inputs_of_another_version_refused() -> void:
	var folder: String = test_path("land_inputs_old")
	write_inputs(folder, one_cell(LandInputsFile.VERSION - 1))
	var why: String = LandInputsFile.new().read_in(folder)
	check(not why.is_empty() and why.contains("bake it again"), "A land inputs file of another version is refused with a message: %s" % why)
	var missing: String = LandInputsFile.new().read_in(test_path("land_inputs_none"))
	check(not missing.is_empty(), "A missing land inputs file is refused: %s" % missing)

func land_inputs_name_the_held_rooms() -> void:
	var folder: String = test_path("land_inputs_now")
	write_inputs(folder, one_cell(LandInputsFile.VERSION))
	var inputs := LandInputsFile.new()
	var why: String = inputs.read_in(folder)
	check(why.is_empty(), "This version's land inputs open: %s" % why)
	var world: Dictionary[String, bool] = inputs.held_in(MapLayout.WORLD)
	var yard: Dictionary[String, bool] = inputs.held_in(&"space:yard")
	check(world.has("7") and world.size() == 1, "The world's held rooms read back: %s" % world)
	check(yard.has("8") and yard.size() == 1, "A frame's held rooms read back for that frame: %s" % yard)
	check(inputs.held_in(&"space:none").is_empty(), "A frame the bake holds no room of holds none")
