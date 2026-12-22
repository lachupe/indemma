# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false
var longest: int = 0
var slowest: String = ""

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var folder := DirAccess.open(HouseKitCrown.PLOT_FOLDER)
	check(folder != null, "the plot houses are shipped")
	for file: String in folder.get_files() if folder != null else PackedStringArray():
		if file.get_extension() == "json":
			check_design(HouseKitCrown.PLOT_FOLDER + file)
	print("the longest build of one plot house: %.1f ms, %s" % [longest / 1000.0, slowest])
	end_test(1 if failed else 0)

func check_design(path: String) -> void:
	var design := TypedRead.dict_of(JsonFile.fixed(path))
	var cells := TypedRead.arr(design, "rooms")
	var rooms: Array = range(1, cells.size() + 1).map(func(id: int) -> String: return str(id))
	var plan := HouseKitCrown.stood_on(rooms, design)
	check(TypedRead.arr(plan, "rooms") == rooms and TypedRead.arr(design, "rooms") == cells, path + " stands on its rooms and keeps its own cells")
	check(not TypedRead.dict(plan, "finish").is_empty() and TypedRead.num(plan, "wall_top") > 0.0, path + " has a finish and a wall's height")
	var frames := TypedRead.dict(plan, "frames")
	for i: int in rooms.size():
		check(frames.get(rooms[i], {}) == TypedRead.dict(design, "frames").get(cells[i], {}), path + " frames each side of its own room")
	for finish: String in ["lining", "material"]:
		check(HouseKitCrown.material_for(TypedRead.text(TypedRead.dict(plan, "finish"), finish)) != null, "%s: its %s is a material" % [path, finish])
	var roof := MapRoof.new()
	root.add_child(roof)
	var began := Time.get_ticks_usec()
	var drawn := HouseKitCrown.draw_plans(roof, path, [{"crown": plan, "shift": Vector3.ZERO}])
	var took := Time.get_ticks_usec() - began
	check(drawn and not roof.pieces.is_empty(), path + " is drawn")
	if took > longest:
		longest = took
		slowest = path.get_file()
	root.remove_child(roof)
	roof.free()
