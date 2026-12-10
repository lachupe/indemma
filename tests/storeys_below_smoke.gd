# tier: fast
extends "res://tests/test_support.gd"

# A space's word `below` (OverlaySchema.BELOW, StoreyRead.below_shown()): "shown", and while the body is in the space its
# storeys under the body's are drawn with it, down to its lowest, so that a shaft is seen down its void (the user on
# the chasm of Unqalome, 2026-10-07: "the lower rooms are not rendered at all, when you stand high above. Could we try
# to lift the limitation? May be as a flag for this instance?"). On two made-up caves of three storeys each in the
# game itself, one with the word and one without; needs no map.
#
#   ./run.sh --headless --script tests/storeys_below_smoke.gd
#
#   - the schema takes "shown" and "hidden" and refuses anything else, in a layer and in the found layer;
#   - the rule: which space shows what lies below, the storey its storeys are kept under and drawn down to;
#   - with the word, from the top storey the two under it are drawn at their own heights, no deathtrap among them;
#     from the middle one the top is not drawn and the bottom is; from the bottom it alone; the surround stays the
#     body's storey's;
#   - Discovery mode: a room of a lower storey not entered is not drawn;
#   - a press on the body's storey's floor picks the room of that storey, not the one under it;
#   - seen from below (2026-10-08): the room the falls stand over is under the open shaft and has no ceiling, a room
#     under a room keeps its own; through the character's eyes the storeys overhead are drawn too and none of them
#     shows a ceiling from under its floor; the backdrop in such a space is near black;
#   - without the word a storey under rock is drawn alone, as before, with the rock's backdrop.

const SpaceFixture = preload("res://tests/space_fixture.gd")
var failed: bool = false
var app: MapExplorer

func _initialize() -> void:
	call_deferred("run")

func add_room(map: MapCatalogue, id: String, cell: Vector3i, exits: Dictionary, name: String, fields: Dictionary = {}) -> void:
	var built: Dictionary = {}
	for direction: String in exits:
		built[direction] = {"flags": ["EXIT"], "outgoing": [str(exits[direction])], "door_name": "", "door_flags": [], "fields": {}}
	var all: Dictionary = {"terrain": ["CAVERN"]}
	all.merge(fields, true)
	map.index_room({"room_id": id, "server_id": "", "name": name, "attributes": {},
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": all, "exits": built})

## The rooms of one made-up cave, by a prefix, as cells of its own frame: a top storey of two rooms and a fall, a
## middle one of two rooms and a fall, a bottom one of four rooms, the third with nothing over it (rock), the fourth
## under the two falls (the floor of the shaft).
const CELLS: Dictionary = {"T1": [0, 0, 0], "T2": [1, 0, 0], "TD": [0, 1, 0], "M1": [0, 0, -1], "M2": [1, 0, -1], "MD": [0, 1, -1],
	"B1": [0, 0, -2], "B2": [1, 0, -2], "B3": [2, 0, -2],
	"B4": [0, 1, -2]}

## A road, and two caves of three storeys entered from it: "shaft", whose entry says `below: shown`, and "cave", which
## says nothing. Their rooms are s-T1 ... and c-T1 ...
func room_id(prefix: String, name: String) -> String:
	return str((100 if prefix == "s-" else 200) + CELLS.keys().find(name))

func made_up_map() -> MapCatalogue:
	var map := MapCatalogue.new()
	add_room(map, "1", Vector3i(0, 0, 0), {"east": room_id("s-", "T1"), "north": "2"}, "The Road", {"terrain": ["ROAD"]})
	add_room(map, "2", Vector3i(0, 20, 0), {"south": "1", "east": room_id("c-", "T1")}, "The Road North", {"terrain": ["ROAD"]})
	var positions: Dictionary = {}
	var spaces: Dictionary = {}
	for space: String in ["shaft", "cave"]:
		var p: String = "s-" if space == "shaft" else "c-"
		var base := Vector3i(10, 0 if space == "shaft" else 20, 0)
		var road: String = "1" if space == "shaft" else "2"
		var ways: Dictionary = {
			"T1": {"west": road, "east": room_id(p, "T2"), "north": room_id(p, "TD")}, "T2": {"west": room_id(p, "T1"), "down": room_id(p, "M2")}, "TD": {},
			"M1": {"east": room_id(p, "M2"), "down": room_id(p, "B1"), "north": room_id(p, "MD")}, "M2": {"west": room_id(p, "M1"), "up": room_id(p, "T2")}, "MD": {},
			"B1": {"up": room_id(p, "M1"), "east": room_id(p, "B2"), "north": room_id(p, "B4")}, "B2": {"west": room_id(p, "B1"), "east": room_id(p, "B3")}, "B3": {"west": room_id(p, "B2")},
			"B4": {"south": room_id(p, "B1")}}
		var rooms: Array[String] = []
		for name: String in CELLS:
			var at: Array = CELLS[name]
			var fields: Dictionary = {"loadflag": ["DEATHTRAP"]} if name.ends_with("D") else {}
			add_room(map, room_id(p, name), base + Vector3i(at[0], at[1], at[2]), ways[name], "%s %s" % [space, name], fields)
			positions[room_id(p, name)] = {"local": {"space": space, "at": at, "origin": "hand"}}
			rooms.append(room_id(p, name))
		var entry: Dictionary = {"rooms": rooms, "front": road + " east",
			"origin": "hand", "display": "instance", "name": space}
		if space == "shaft":
			entry["below"] = "shown"
		spaces[space] = entry
	LayoutSpaces.apply_spaces(map.layout, SpaceFixture.section(spaces), null, positions)
	return map

func frames(count: int) -> void:
	for frame: int in range(count):
		await process_frame

func settle_scene() -> void:
	await await_frames_until(func() -> bool: return app.window.drawn_whole())
	await frames(4)

func go(id: String) -> void:
	app.navigator.confirm_room(id, true)
	await settle_scene()

## The rooms the window draws, shown, sorted.
func drawn() -> Array[String]:
	var found: Array[String] = []
	for id: String in app.window.views:
		var view: Node3D = app.window.views[id]
		if view.visible and view.is_inside_tree():
			found.append(id)
	found.sort()
	return found

func names(prefix: String, rooms: Array) -> Array[String]:
	var found: Array[String] = []
	for name: Variant in rooms:
		found.append(room_id(prefix, str(name)))
	found.sort()
	return found

func run() -> void:
	check(OverlaySchema.space_error({"below": "shown"}).is_empty() and OverlaySchema.space_error({"below": "hidden"}).is_empty(),
		"A space's entry may say below: shown, or hidden")
	check(not OverlaySchema.space_error({"below": "yes"}).is_empty() and not OverlaySchema.space_error({"below": true}).is_empty()
		and not OverlaySchema.space_error({"below": 2}).is_empty(), "and nothing else: %s" % OverlaySchema.space_error({"below": "yes"}))
	check(OverlaySchema.found_space_error({"below": "shown"}).is_empty() and not OverlaySchema.found_space_error({"below": "all"}).is_empty(),
		"The found layer's entry too")
	check(not OverlaySchema.space_error({"belows": "shown"}).is_empty(), "A word no layer knows is still refused")

	var map: MapCatalogue = made_up_map()
	var layout: MapLayout = map.layout
	check(layout.frame_of(room_id("s-", "T1")) == &"shaft" and layout.frame_of(room_id("c-", "B3")) == &"cave" and layout.frame_of("1") == MapLayout.WORLD,
		"The two caves are instances, the road is the world's")
	check(layout.storey_of(room_id("s-", "T1")) - layout.storey_of(room_id("s-", "M1")) == 1 and layout.storey_of(room_id("s-", "M1")) - layout.storey_of(room_id("s-", "B1")) == 1,
		"Their rooms stand on three storeys: %d %d %d" % [layout.storey_of(room_id("s-", "T1")), layout.storey_of(room_id("s-", "M1")), layout.storey_of(room_id("s-", "B1"))])
	var top: int = layout.storey_of(room_id("s-", "T1"))
	var bottom: int = layout.storey_of(room_id("s-", "B1"))
	check(StoreyRead.below_shown(layout, &"shaft") and not StoreyRead.below_shown(layout, &"cave") and not StoreyRead.below_shown(layout, MapLayout.WORLD),
		"The shaft shows what lies below; the cave and the world do not")
	check(StoreyRead.lowest_storey(layout, &"shaft") == bottom, "The shaft's lowest storey is its bottom's (%d)" % bottom)

	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	var overlay := MapOverlay.new()
	app.catalogue = map
	app.overlay = overlay
	bake_made_up(map, overlay)
	app.window.configure(map, overlay, room_id("s-", "T1"))
	app.navigator.confirm_room(room_id("s-", "T1"), true)
	await settle_scene()
	var window: MapWindow = app.window
	check(SkyRule.on(map, overlay).sky(room_id("s-", "T1")) == SkyRule.UNDERGROUND and SkyRule.on(map, overlay).sky(room_id("c-", "T1")) == SkyRule.UNDERGROUND,
		"Both caves are under rock, where a storey was drawn alone")
	check(window.key_storey(room_id("s-", "T1")) == bottom and window.key_storey(room_id("s-", "M1")) == bottom and window.key_storey(room_id("s-", "B1")) == bottom
		and window.floor_storey(room_id("s-", "T1")) == bottom and window.floor_storey(room_id("s-", "M2")) == bottom,
		"Every storey of the shaft is kept under its lowest (%d) and drawn down to it" % window.key_storey(room_id("s-", "T1")))
	check(window.key_storey(room_id("c-", "T1")) == layout.storey_of(room_id("c-", "T1")) and window.floor_storey(room_id("c-", "T1")) == layout.storey_of(room_id("c-", "T1"))
		and window.key_storey(room_id("c-", "M1")) == layout.storey_of(room_id("c-", "M1")), "A storey of the cave is kept and drawn alone")
	check(window.surround_storey(room_id("s-", "T1")) == top and window.surround_storey(room_id("s-", "M1")) == top - 1 and window.surround_storey(room_id("c-", "M1")) == layout.storey_of(room_id("c-", "M1")),
		"The surround is the body's storey's in both")

	var all: Array[String] = names("s-", ["T1", "T2", "M1", "M2", "B1", "B2", "B3", "B4"])
	check(window.active_frame == &"shaft" and drawn() == all, "On the shaft's top the window draws the three storeys, and no fall: %s" % [drawn()])
	check(window.lowest_storey == bottom and window.surround.level == top, "down to the bottom (%d), the surround round the top storey (%d)" % [
		window.lowest_storey, window.surround.level])
	if window.views.has(room_id("s-", "M1")) and window.views.has(room_id("s-", "B1")):
		var heights: Array[float] = [(window.views[room_id("s-", "T1")] as Node3D).position.y, (window.views[room_id("s-", "M1")] as Node3D).position.y,
			(window.views[room_id("s-", "B1")] as Node3D).position.y]
		check(absf(heights[0] - heights[1] - Grid.LEVEL_HEIGHT) < 0.01 and absf(heights[1] - heights[2] - Grid.LEVEL_HEIGHT) < 0.01,
			"each a storey's height under the one over it: %s" % [heights])
		var picked: String = RectIndex.pick(layout, window.active_frame, (window.views[room_id("s-", "T1")] as Node3D).position, window.origin, room_id("s-", "T1"))
		check(picked == room_id("s-", "T1"), "A press on the top room's floor picks the top room: %s" % picked)
		print("  note: a press on the bottom room with nothing over it (no land in this test) picks '%s'" % RectIndex.pick(
			layout, window.active_frame, (window.views[room_id("s-", "B3")] as Node3D).position, window.origin, room_id("s-", "T1")))
	print("  count: %d room views drawn from the top, %d nodes under the window" % [drawn().size(), window.get_child_count()])

	await go(room_id("s-", "M1"))
	check(drawn() == names("s-", ["M1", "M2", "B1", "B2", "B3", "B4"]), "On the middle storey the top is not drawn, the bottom is: %s" % [drawn()])
	check(window.surround.level == top - 1 and window.drawn_storey == bottom, "the surround round the middle storey")
	await go(room_id("s-", "B1"))
	check(drawn() == names("s-", ["B1", "B2", "B3", "B4"]), "On the bottom it is drawn alone: %s" % [drawn()])
	check(StoreyRead.highest_storey(layout, &"shaft") == top, "The shaft's highest storey is its top's (%d)" % top)
	check(StoreyRead.open_above(layout, room_id("s-", "B4")) and not StoreyRead.open_above(layout, room_id("s-", "B1")) and not StoreyRead.open_above(layout, room_id("s-", "B3"))
		and not StoreyRead.open_above(layout, room_id("s-", "M1")) and not StoreyRead.open_above(layout, room_id("c-", "B4")),
		"Under the open shaft stands the room the two falls stand over: not one under a room, not one under rock, none in the cave without the word")
	check((window.views[room_id("s-", "B4")] as MapRoomView).open_over and not (window.views[room_id("s-", "B1")] as MapRoomView).open_over, "and its view knows")
	check(app.lighting.over_void, "In the shaft the light is the void's (MapLighting.over_void)")
	check(is_equal_approx(app.lighting.void_floor, layout.ground.stand_height(room_id("s-", "B1"))), "its dark begins under the body's floor: %.2f" % app.lighting.void_floor)
	check(((app.lighting.target(SkyRule.UNDERGROUND, app.lighting.outdoor()) as Dictionary)["background"] as Color).v < 0.08,
		"and what stands behind the rooms is near black, darker than the rock")
	app.camera_controller.set_first_person(true)
	await settle_scene()
	check(drawn() == all, "Through the eyes, from the bottom, the storeys overhead are drawn too: %s" % [drawn()])
	window.roofing.set_ceilings(true)
	await frames(4)
	var open_view: MapRoomView = window.views[room_id("s-", "B4")]
	var roofed_view: MapRoomView = window.views[room_id("s-", "B1")]
	check(open_view.ceiling == null, "The room under the open shaft has no ceiling")
	check(roofed_view.ceiling != null and roofed_view.ceiling.visible, "the room under a room keeps its own")
	var hung: Array[String] = []
	for id: String in [room_id("s-", "T1"), room_id("s-", "T2"), room_id("s-", "M1"), room_id("s-", "M2")]:
		var over: MapRoomView = window.views.get(id)
		if over == null or not over.overhead or (over.ceiling != null and over.ceiling.visible):
			hung.append(id)
	check(hung.is_empty(), "No room overhead shows a ceiling from under its floor: %s" % [hung])
	window.roofing.set_ceilings(false)
	app.camera_controller.set_first_person(false)
	await settle_scene()
	check(drawn() == names("s-", ["B1", "B2", "B3", "B4"]), "and with the map's camera again the bottom alone: %s" % [drawn()])
	await go(room_id("s-", "T2"))
	check(drawn() == all, "Back on the top the three storeys are drawn again: %s" % [drawn()])

	DiscoveryPolicy.of(map).enabled = true
	for seen: String in ["1", room_id("s-", "T1"), room_id("s-", "T2"), room_id("s-", "M2"), room_id("s-", "B1")]:
		DiscoveryPolicy.of(map).visit(seen)
	window.refresh(room_id("s-", "T2"))
	await settle_scene()
	check(drawn() == names("s-", ["T1", "T2", "M2", "B1"]), "With Discovery mode on only the rooms entered are drawn, on every storey: %s" % [drawn()])
	DiscoveryPolicy.of(map).enabled = false
	window.refresh(room_id("s-", "T2"))
	await settle_scene()
	check(drawn() == all, "and off, all again")

	await go(room_id("c-", "T1"))
	check(not app.lighting.over_void and ((app.lighting.target(SkyRule.UNDERGROUND, app.lighting.outdoor()) as Dictionary)["background"] as Color)
		.v >= CaveLight.BACKDROP.v - 0.001, "In the cave without the word the backdrop is no darker than the rock's, as before")
	check(window.active_frame == &"cave" and drawn() == names("c-", ["T1", "T2"]), "On the cave's top its storey is drawn alone: %s" % [drawn()])
	check(window.lowest_storey == layout.storey_of(room_id("c-", "T1")) and window.surround.level == layout.storey_of(room_id("c-", "T1"))
		and window.drawn_storey == layout.storey_of(room_id("c-", "T1")), "kept, drawn and surrounded as its own storey")
	await go(room_id("c-", "M1"))
	check(drawn() == names("c-", ["M1", "M2"]) and window.drawn_storey == layout.storey_of(room_id("c-", "M1")), "and its middle storey alone: %s" % [drawn()])

	print("Storeys below smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
