# tier: fast
extends "res://tests/test_support.gd"

const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const WorldTerrainScript = preload("res://src/runtime/world/world_terrain.gd")
const TERRAINS: Array[String] = ["MOUNTAINS", "HILLS", "FIELD", "FOREST", "MOUNTAINS"]
const AREAS: Array[String] = ["Peaks", "Red Pass", "Fields"]
const WEST: int = -20
const NORTH: int = 30
const WIDE: int = 70
const DEEP: int = 60

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	checks_run += 1
	if not condition:
		failed = true
		push_error(message)

func run() -> void:
	var folder: String = ProjectSettings.globalize_path(test_path("land_inputs_port"))
	DirAccess.make_dir_recursive_absolute(folder)
	var overlay := MapOverlay.new()
	overlay.data["terrain"] = {"FIELD": {"ground_color": "666b5a"}, "SHALLOW": {"ground_color": "56615c"}, "FOREST": {"ground_color": "4b5245"}}
	overlay.data["regions"] = {"high": {"land": {"rock": "5d6064", "strata_dip": 0.6}}, "red": {"land": {"rock": "8a5a4a"}}}
	overlay.data["areas"] = {"Peaks": {"region": "high"}, "Red Pass": {"region": "red", "land": {"strata_dip": 1.7}}, "Fields": {}}
	overlay.data["rooms"] = {"7": {"land": {"rock": "334455"}}, "11": {"region": "red"}}
	var map := MapCatalogue.new()
	var random := RandomNumberGenerator.new()
	random.seed = 11
	var rooms: Array = []
	for n: int in range(500):
		var cell := Vector3i(WEST + random.randi_range(0, WIDE - 1), NORTH - random.randi_range(0, DEEP - 1), 0)
		var terrain: String = TERRAINS[random.randi_range(0, TERRAINS.size() - 1)]
		var area: String = AREAS[random.randi_range(0, AREAS.size() - 1)]
		map.index_room({"room_id": str(n), "server_id": "", "name": "Room %d" % n, "attributes": {"area": area},
			"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": [terrain], "area": [area]}, "exits": {}})
		rooms.append({"id": str(n), "x": cell.x, "y": cell.y, "terrain": terrain, "area": area})
	var ranges: Array = [{"area": "Red Pass", "summits": [{"at": [10.0, 10.0], "radius": 3.5}]}]
	var spots: Array[Dictionary] = [{"at": [30.5, 0.0], "rock": "6c6e72", "whole": 3.0, "reach": 8.0}]
	var plates: Array = [[1.5, 1.5, 3.5, 2.5], [0.25, 0.0, 0.75, 1.0], [-4.5, 6.5, -3.5, 8.5]]
	var source: Dictionary = {"box": {"west": WEST, "north": NORTH, "wide": WIDE, "deep": DEEP}, "rooms": rooms, "ranges": ranges,
		"spots": spots, "plates": plates, "overlay": {"terrain": overlay.data["terrain"], "regions": overlay.data["regions"],
		"areas": overlay.data["areas"], "rooms": overlay.data["rooms"]}}
	var file := FileAccess.open(folder.path_join("in.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(source))
	file.close()
	var printed: Array = []
	var code: int = OS.execute("python3", [ProjectSettings.globalize_path("res://tests/land_inputs_port.py"), folder.path_join("in.json"), folder], printed, true)
	check(code == 0, "tests/land_inputs_port.py ran (exit %d) %s" % [code, printed])
	if code != 0:
		end_test(1)
		return
	var surface := WorldSurfaceScript.new()
	surface.west = WEST
	surface.north = NORTH
	surface.width = WIDE
	surface.height = DEEP
	var python: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(folder.path_join("python.json")))
	var palette: Dictionary = WorldTerrainScript.palette_for(overlay)
	for key: String in palette:
		var theirs: Array = python["palette"][key]
		var ours: Color = palette[key]
		check(absf(ours.r - float(theirs[0])) < 1e-6 and absf(ours.g - float(theirs[1])) < 1e-6 and absf(ours.b - float(theirs[2])) < 1e-6,
			"palette %s: GDScript %s, Python %s" % [key, ours, theirs])
	var country: PackedByteArray = WorldTerrainScript.country_image(map, surface).get_data()
	compare(country, FileAccess.get_file_as_bytes(folder.path_join("country.bin")), 0, "country")
	compare(region_rock_with_spots(map, overlay, surface, palette["rock_color"], ranges, spots), FileAccess.get_file_as_bytes(folder.path_join("rock.bin")), 0, "region rock")
	var plate_rects: Dictionary[String, Rect2] = {}
	for n: int in range(plates.size()):
		var p: Array = plates[n]
		plate_rects[str(n)] = Rect2(p[0], p[1], p[2] - p[0], p[3] - p[1])
	var cut: Array = WorldTerrainScript.plate_cut(plate_rects)
	var whole: Array = (cut[0] as Dictionary).keys().map(func(at: Vector2i) -> Vector2i: return at)
	whole.sort()
	var python_whole: Array = (python["whole"] as Array).map(func(at: Array) -> Vector2i: return Vector2i(int(at[0]), int(at[1])))
	check(whole == python_whole, "plate cut whole cells: GDScript %s, Python %s" % [whole, python["whole"]])
	check((cut[1] as Array).size() == (python["partial"] as Array).size(), "plate cut partial rects")
	print("Land inputs port smoke: %s" % ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func region_rock_with_spots(map: MapCatalogue, overlay: MapOverlay, surface: WorldSurfaceScript, rock: Color, ranges: Array,
		spots: Array[Dictionary]) -> PackedByteArray:
	var image: Image = RegionRock.region_rock_image(map, overlay, surface, rock, ranges)
	RegionRock.paint_spots(image, WEST, NORTH, spots)
	return image.get_data()

func compare(ours: PackedByteArray, theirs: PackedByteArray, tolerance: int, name: String) -> void:
	check(ours.size() == theirs.size(), "%s: GDScript %d bytes, Python %d" % [name, ours.size(), theirs.size()])
	if ours.size() != theirs.size():
		return
	var worst: int = 0
	var differ: int = 0
	for n: int in range(ours.size()):
		var gap: int = absi(ours[n] - theirs[n])
		worst = maxi(worst, gap)
		differ += 1 if gap > 0 else 0
	check(worst <= tolerance, "%s: %d bytes differ, the most by %d (tolerance %d)" % [name, differ, worst, tolerance])
	print("  %s: %d of %d bytes differ, the most by %d" % [name, differ, ours.size(), worst])
