# tier: fast
extends "res://tests/test_support.gd"

class CountingTerrain:
	extends "res://src/runtime/world/world_terrain.gd"

	var asked: int = 0

	func held_rooms() -> Dictionary[String, bool]:
		return {"1": true, "2": true}

	func floor_drawn(id: String) -> bool:
		asked += 1
		return super(id)

	func watch(of: MapWindow) -> void:
		_window = weakref(of)

	func find_a_secret() -> void:
		_secret_found("1", "down")

var failed: bool = false
var window: MapWindow
var terrain: CountingTerrain

func _initialize() -> void: call_deferred("run")

func add_room(map: MapCatalogue, id: String, cell: Vector3i) -> void:
	map.index_room({"room_id": id, "server_id": "", "name": "Room " + id, "attributes": {},
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": ["FIELD"]}, "exits": {}})

func floors() -> String:
	return terrain.held_floors_drawn()

func is_still(after: String) -> void:
	var said: String = floors()
	terrain.asked = 0
	var same: bool = true
	for k: int in range(5):
		same = same and floors() == said
	check(terrain.asked == 0 and same, "%s: settled floors are not asked again (%d asks in 5 frames)" % [after, terrain.asked])

func holes() -> int:
	terrain.follow_way_holes()
	return terrain.cuts_of(&"ways").size()

func floor_cuts() -> int:
	terrain.follow_way_holes()
	return terrain.cuts_of(&"floors").size()

func run() -> void:
	var map := MapCatalogue.new()
	var overlay := MapOverlay.new()
	add_room(map, "1", Vector3i(0, 0, 0))
	add_room(map, "2", Vector3i(1, 0, 0))
	bake_made_up(map, overlay)
	window = MapWindow.new()
	root.add_child(window)
	window.configure(map, overlay, "1")
	await await_frames_until(func() -> bool: return window.drawn_whole())
	window.set_process(false)
	terrain = CountingTerrain.new()
	root.add_child(terrain)
	terrain.set_process(false)
	terrain.watch(window)
	var view: MapRoomView = window.views["1"]
	var surface := view.ground.get_node_or_null(RoomAttach.GROUND_NODE) as Node3D
	check(surface != null and not surface.visibility_changed.get_connections().is_empty(), "A floor the window builds is watched")
	check(floors() == "1,2", "Both held floors draw (%s)" % floors())
	is_still("At the start")

	surface.visible = false
	check(floors() == "2", "A hidden floor is not drawn (%s)" % floors())
	surface.visible = true
	check(floors() == "1,2", "Shown again it is (%s)" % floors())
	view.ground.visible = false
	check(floors() == "2", "Nor one under a hidden ground (%s)" % floors())
	view.ground.visible = true
	view.visible = false
	check(floors() == "2", "Nor one of a hidden room (%s)" % floors())
	view.visible = true
	check(floors() == "1,2", "All shown again (%s)" % floors())
	window.erase_view("1")
	check(floors() == "2", "A room the window no longer draws has no floor drawn (%s)" % floors())
	window.show_view("1", view)
	check(floors() == "1,2", "A room drawn again has (%s)" % floors())
	is_still("After the floors changed")

	check(floor_cuts() == 2, "Each held floor that draws is cut from the land by its rectangle (%d)" % floor_cuts())
	surface.visible = false
	check(floor_cuts() == 1, "A hidden floor is cut no more (%d)" % floor_cuts())
	surface.visible = true
	check(floor_cuts() == 2, "Shown again it is (%d)" % floor_cuts())
	var set_before: int = int(terrain.stats.get("cuts_set_floors", 0))
	floor_cuts()
	floor_cuts()
	check(int(terrain.stats.get("cuts_set_floors", 0)) == set_before, "A settled window does not rebuild the floor cuts")
	var layout: MapLayout = window.catalogue.layout
	layout.version += 1
	floor_cuts()
	check(int(terrain.stats.get("cuts_set_floors", 0)) == set_before + 1, "A changed layout rebuilds the floor cuts without a view change")
	terrain.configure(null, window, [])
	var again: int = floor_cuts()
	check(again == 2, "Configured again over the same layout, the floors are cut again (%d)" % again)
	var ground: GroundHeight = layout.ground
	layout.ground = null
	layout.version += 1
	var groundless: int = floor_cuts()
	check(groundless == 0, "A layout without a ground cuts no floor (%d)" % groundless)
	layout.ground = ground
	layout.version += 1
	check(holes() == 0, "No way down is marked")
	LandHoles.mark(view, Transform3D.IDENTITY, {"way": "stairs"})
	check(holes() == 1, "A marked way down cuts the land (%d)" % holes())
	view.remove_meta(LandHoles.META)
	check(holes() == 1, "A settled window is not gathered from again")
	terrain.find_a_secret()
	check(holes() == 0, "A secret found gathers again")
	LandHoles.mark(view, Transform3D.IDENTITY, {"way": "stairs"})
	check(holes() == 1, "Marked again")
	window.erase_view("1")
	check(holes() == 0, "The room gone, its hole goes (%d)" % holes())
	window.show_view("1", view)
	check(holes() == 1, "The room back, its hole is back")
	LandHoles.forget(view)
	check(holes() == 0, "The mark dropped, the land is whole")
	LandHoles.mark(view, Transform3D.IDENTITY, {"way": "stairs"})
	check(holes() == 1, "Marked once more")
	view.remove_meta(LandHoles.META)
	window.origin += Vector3i(2, 0, 0)
	check(holes() == 0, "Another origin gathers again (%d)" % holes())

	var holder: Node = surface.get_parent()
	holder.remove_child(surface)
	check(floors() == "2", "A floor taken away is not drawn (%s)" % floors())
	is_still("With a floor taken away")
	holder.add_child(surface)
	check(floors() == "1,2", "A floor added later is drawn (%s)" % floors())
	print("Land idle smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
