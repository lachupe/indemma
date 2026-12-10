# tier: map
# world: readonly
extends "res://tests/test_support.gd"
const ReadonlyWorld = preload("res://tests/readonly_world.gd")

const MapSource = preload("res://tests/map_source.gd")
const WayKit = preload("res://tests/way_kit_smoke.gd")
const COLONNADE: String = "37275"

var failed: bool = false

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	var result: LayoutPipeline.LayoutResult = ReadonlyWorld.laid(map_path)
	check(result.error.is_empty(), "The map loads: %s" % result.error)
	if not result.error.is_empty():
		end_test(1)
		return
	var map: MapCatalogue = result.catalogue
	if not map.rooms.has(COLONNADE):
		skip("the map holds no White Colonnade")
		return
	var hall := MapWindow.new()
	hall.radius = 2
	root.add_child(hall)
	hall.configure(map, result.overlay, COLONNADE)
	hall.build_all_pending()
	hall.update_boundaries()
	var colonnade: MapRoomView = hall.views.get(COLONNADE)
	var pillars: Array[Node] = colonnade.get_node("Props").find_children("*", "MeshInstance3D", true, false) if colonnade != null and colonnade.get_node_or_null("Props") != null else []
	check(not pillars.is_empty(), "The White Colonnade has its columns")
	for node: Node in pillars:
		var pillar := node as MeshInstance3D
		var stone: Color = colonnade.wall_rock(colonnade.masonry)
		var of_kit: bool = not colonnade.wall_kit.is_empty() and not CaveKit.kit_of(pillar.mesh).is_empty()
		var worn: Material = pillar.material_override if pillar.material_override != null else pillar.get_surface_override_material(0)
		var drawn: Color = WayKit.drawn_of(pillar.mesh, worn)
		check((of_kit and WayKit.brightness(drawn) > 0.3 and WayKit.apart(drawn, stone) < 0.12) or (WayKit.apart(drawn, stone) < 0.004 and WayKit.brightness(stone) > 0.3),
			"A column of the White Colonnade comes out in the hall's stone %s: %s (the hall's own kit's pillar: %s)" % [stone, drawn, of_kit])
	hall.free()
	if failed:
		end_test(1)
		return
	print("PASS: the White Colonnade's columns come out in the hall's stone")
	end_test(0)
