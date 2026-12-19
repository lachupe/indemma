# tier: fast
extends "res://tests/test_support.gd"

func run() -> void:
	floor_follows_the_surface()
	held_room_left_to_land_until_its_floor_draws()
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
