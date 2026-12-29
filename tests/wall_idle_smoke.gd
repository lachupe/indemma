# tier: fast
extends "res://tests/test_support.gd"

class CountingLayout:
	extends "res://src/shared/map/map_layout.gd"

	var asked: int = 0
	var decked: String = ""

	func _init(map: MapCatalogue) -> void:
		super(map)

	func ground_record(id: String) -> Dictionary:
		var record: Dictionary = super(id)
		if id != decked:
			return record
		var with_deck: Dictionary = record.duplicate()
		with_deck["dk"] = "3"
		return with_deck

	func taken_by(rect: Rect2, frame: StringName, storey: int, except: Array = [], lift: float = NAN) -> Array[String]:
		asked += 1
		return super(rect, frame, storey, except, lift)

var failed: bool = false
var window: MapWindow
var camera: Camera3D
var layout: CountingLayout

func _initialize() -> void: call_deferred("run")

func add_room(map: MapCatalogue, id: String, cell: Vector3i) -> void:
	map.index_room({"room_id": id, "server_id": "", "name": "Room " + id, "attributes": {},
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": ["FIELD"]}, "exits": {}})

func walls() -> void:
	window.wall_fade.update_walls(camera, Vector3.ZERO)

func asks_of(count: int) -> int:
	layout.asked = 0
	for k: int in range(count):
		walls()
	return layout.asked

func cut(id: String) -> bool:
	var view: MapRoomView = window.views.get(id)
	return view != null and window.wall_fade.cut_rooms.has(id) and bool(view.get_meta("storey_cut", false))

func settled_is_still(after: String) -> void:
	walls()
	walls()
	var asked: int = asks_of(5)
	check(asked == 0, "%s: a settled scene asks the layout nothing (%d asks in 5 frames)" % [after, asked])

func run() -> void:
	var map := MapCatalogue.new()
	layout = CountingLayout.new(map)
	map.layout = layout
	var overlay := MapOverlay.new()
	add_room(map, "1", Vector3i(0, 0, 0))
	add_room(map, "2", Vector3i(1, 0, 0))
	add_room(map, "3", Vector3i(0, 0, 1))
	bake_made_up(map, overlay)
	check(map.layout == layout, "The counting layout is the map's")
	window = MapWindow.new()
	root.add_child(window)
	window.configure(map, overlay, "1")
	await await_frames_until(func() -> bool: return window.drawn_whole())
	camera = Camera3D.new()
	root.add_child(camera)
	camera.position = Vector3(0.0, 40.0, 30.0)
	camera.look_at(Vector3.ZERO)
	camera.current = true
	if window.views.has("3"):
		window.retire(window.views["3"])
		window.erase_view("3")
	await settle(60)
	var serial: int = window.views_serial
	layout.asked = 0
	for k: int in range(30):
		await process_frame
		walls()
	check(window.views_serial == serial, "A settled window that runs counts no change to its rooms (%d, then %d)" % [serial, window.views_serial])
	window.set_process(false)
	walls()
	check(window.views.has("1") and not cut("1"), "With nothing above, the lower room is whole")
	var wall := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(1.0, 30.0, 1.0)
	wall.mesh = box
	wall.material_override = Palette.shade(null, Color(0.4, 0.4, 0.4), 0.0)
	window.views["1"].add_child(wall)

	var upper: MapRoomView = window.make_view("3", window.active_frame)
	upper.visible = true
	window.show_view("3", upper)
	walls()
	check(cut("1"), "A room drawn above cuts the one below (%s)" % window.wall_fade.cut_rooms)
	settled_is_still("With a room above")

	upper.visible = false
	walls()
	check(not cut("1"), "The room above hidden, the one below is whole again")
	upper.visible = true
	walls()
	check(cut("1"), "Shown again, it cuts again")

	layout.asked = 0
	window.set_rung(window.views["1"], RoomRung.PROPS if window.views["1"].rung != RoomRung.PROPS else RoomRung.SHELL)
	walls()
	check(layout.asked > 0 and cut("1"), "A room built at another rung is cut again")
	settled_is_still("After another rung")

	var low: MapRoomView = window.views["1"]
	var cut_y: float = window.wall_fade.cut_rooms["1"]
	check(WallFade.is_cut_applied(wall, cut_y), "The room's wall is cut at the floor above (%.2f)" % cut_y)
	PieceSurfaces.clear_storey_cut(wall)
	window.wall_fade.fade_again()
	var passed: int = low.fade_pass
	layout.asked = 0
	walls()
	check(low.fade_pass != passed, "The room is in the new fade pass")
	check(layout.asked > 0, "A room faded again has its cut worked out again")
	check(cut("1") and WallFade.is_cut_applied(wall, cut_y), "and its wall cut again")
	settled_is_still("After the walls were faded again")

	layout.decked = "2"
	walls()
	check(window.wall_fade.over_rooms.is_empty(), "No deck over the body's room")
	window.current = "2"
	walls()
	check(window.wall_fade.over_rooms.has("3") and bool(upper.get_meta("deck_faded", false)), "The body under a deck, the deck is seen through")
	upper.set_meta("deck_faded", false)
	WallFade.fade_all(upper, false)
	walls()
	check(bool(upper.get_meta("deck_faded", false)), "A deck made solid again is seen through again")
	window.current = "1"
	walls()
	check(window.wall_fade.over_rooms.is_empty() and not bool(upper.get_meta("deck_faded", false)), "The body out from under it, the deck is solid")
	settled_is_still("After the body moved")

	layout.asked = 0
	layout.version += 1
	walls()
	check(layout.asked > 0, "Another layout version works the cuts out again")
	settled_is_still("After another layout version")

	layout.asked = 0
	layout.places.version += 1
	walls()
	check(layout.asked > 0, "Rooms placed again work the cuts out again")
	settled_is_still("After the rooms were placed again")

	window.erase_view("3")
	window.retire(upper)
	walls()
	check(not cut("1") and not bool(window.views["1"].get_meta("storey_cut", false)), "The room above gone, the one below is whole")
	settled_is_still("With nothing above")
	print("Wall idle smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
