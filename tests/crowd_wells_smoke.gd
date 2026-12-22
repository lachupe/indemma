# tier: fast
extends "res://tests/test_support.gd"

const ROOMS: Dictionary = {
	"1": {"cell": Vector3i(0, 0, 0), "terrain": "INDOORS", "name": "A Wide Hall", "exits": {"up": "2", "down": "3", "east": "4"}},
	"2": {"cell": Vector3i(0, 0, 1), "terrain": "INDOORS", "name": "A Loft", "exits": {"down": "1"}},
	"3": {"cell": Vector3i(0, 0, -1), "terrain": "INDOORS", "name": "A Cellar", "exits": {"up": "1"}},
	"4": {"cell": Vector3i(1, 0, 0), "terrain": "FIELD", "name": "A Meadow", "exits": {"west": "1", "down": "5"}},
	"5": {"cell": Vector3i(1, 0, -1), "terrain": "CAVERN", "name": "A Den", "exits": {"up": "4"}},
}
const CROWDED: Dictionary = {"1": 2, "4": 1}
const NAMES: Array[String] = ["a goblin", "an orc", "a wolf", "a troll", "a dwarf", "a hobbit"]
const COUNTS: Array[int] = [3, 10, 30]
const BODY_RADIUS: float = 0.2
const MIDDLE: Rect2 = Rect2(-2.5, -2.5, 5.0, 5.0)

var failed: bool = false
var app: MapExplorer
var link: OfflineLink = detached_link()

func run() -> void:
	var map: MapCatalogue = made_up_catalogue(ROOMS)
	var overlay := MapOverlay.new()
	bake_made_up(map, overlay)
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	app.link.free()
	app.link = link
	root.add_child(app)
	current_scene = app
	await process_frame
	app.catalogue = map
	app.overlay = overlay
	app.window.configure(map, overlay, "1")
	for id: String in CROWDED:
		await check_room(id, CROWDED[id])
	print("crowd wells smoke " + ("FAILED" if failed else "OK"))
	end_test(1 if failed else 0)

func check_room(id: String, ways: int) -> void:
	link.feed([[Protocol.ROOM_CHARS_SET, []]])
	app.navigator.confirm_room(id, true)
	await settle(20)
	app.window.settle_now()
	await settle()
	var view: MapRoomView = app.window.view_of(id)
	check(view != null and app.body_view.body_room == id, "room %s is drawn with the body in it" % id)
	if view == null:
		return
	check(view.vertical_exits.size() == ways, "room %s has its ways up and down: %s" % [id, view.vertical_exits])
	var wells: Array[Rect2] = RoomExits.stairwells(view)
	check(wells.size() >= ways, "room %s keeps a well for each of them: %s" % [id, wells])
	view.kept_clear.append(MIDDLE)
	var faced: Array[Rect2] = wells.slice(0, ways)
	faced.append(MIDDLE)
	for count: int in COUNTS:
		fill(count)
		check(app.occupants.views.size() == count, "room %s holds %d figures: %d" % [id, count, app.occupants.views.size()])
		for well: Rect2 in faced:
			for from_eyes: bool in [false, true]:
				var where: String = "room %s, %d figures, %s, facing the well %s" % [id, count, "from the eyes" if from_eyes else "on the map", well]
				crowd_keeps_out_of_wells(view, well, from_eyes, where)
				crowd_laid_before_its_room(view, well, from_eyes, where)

func fill(count: int) -> void:
	var crowd: Array = []
	for index: int in range(count):
		crowd.append({"id": 41 + index, "name": NAMES[index % NAMES.size()], "type": "npc", "position": "standing"})
	link.feed([[Protocol.ROOM_CHARS_SET, crowd]])

func crowd_keeps_out_of_wells(view: MapRoomView, well: Rect2, from_eyes: bool, where: String) -> void:
	lay(view, view, well, from_eyes)
	var inside: PackedStringArray = in_wells(view)
	check(inside.is_empty(), "%s: nobody stands in a well: %s" % [where, inside])

func crowd_laid_before_its_room(view: MapRoomView, well: Rect2, from_eyes: bool, where: String) -> void:
	lay(view, null, well, from_eyes)
	if well == MIDDLE:
		check(not in_wells(view).is_empty(), "%s: laid with no view of the room, someone stands in a well" % where)
	check(app.walker.floor_rect(view.id) == app.occupants.room_rect, "%s: the floor is the same once the room is dressed" % where)
	app.navigator.room_dressed(view.id)
	var inside: PackedStringArray = in_wells(view)
	check(inside.is_empty(), "%s: once the room is dressed nobody stands in a well: %s" % [where, inside])

func lay(view: MapRoomView, ground: MapRoomView, well: Rect2, from_eyes: bool) -> void:
	var middle: Vector3 = view.to_global(Vector3(well.get_center().x, 0.0, well.get_center().y))
	var back: Vector3 = view.global_position - middle
	back.y = 0.0
	back = back.normalized() if back.length() > 0.5 else Vector3.BACK
	var viewer: Vector3 = middle + back * RoomOccupants.FIRST_DEPTH * app.occupants.room_scale
	app.occupants.ground_view = ground
	app.occupants.set_viewer(viewer, -back, true, app.walker.floor_rect(view.id), [], -back, from_eyes)

func in_wells(view: MapRoomView) -> PackedStringArray:
	var found: PackedStringArray = []
	for id: int in app.occupants.views:
		var mob: Dictionary = app.occupants.mob_of(id)
		var at: Vector3 = view.to_local(app.occupants.world_of(app.occupants.stand_point(id, mob)))
		if RoomExits.in_stairwell(view, at, BODY_RADIUS):
			found.append("%s %d at %s" % [mob.get("name", ""), id, at])
	return found
