# tier: fast
extends "res://tests/unknown_house_smoke.gd"

const SKIES: Dictionary[String, String] = {"street": BakedRooms.OPEN, "hall": BakedRooms.ROOFED, "wing": BakedRooms.ROOFED, "loft": BakedRooms.ROOFED,
	"walk": BakedRooms.OPEN, "cave": BakedRooms.UNDERGROUND, "den": BakedRooms.UNDERGROUND, "cellar": BakedRooms.ROOFED}
const CELLS: Dictionary[String, Vector3i] = {"street": Vector3i(0, 1, 0), "hall": Vector3i(0, 0, 0), "wing": Vector3i(1, 0, 0), "loft": Vector3i(0, 0, 1),
	"walk": Vector3i(2, 1, 1), "cave": Vector3i(-1, 1, 1), "den": Vector3i(-1, 0, 0), "cellar": Vector3i(1, 0, -1)}

func run() -> void:
	storeys_from_the_eyes()
	unknown_storeys()
	roofs_of_every_storey()
	storeys_of_a_small_place()
	print("storeys_above_smoke: %s" % ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func two_storeys(house: Array[String] = ["hall", "wing", "loft"]) -> MapCatalogue:
	var rooms: Dictionary[String, Vector3i] = {}
	rooms.assign(CELLS)
	var map := town_of(rooms, ["hall", "wing", "loft", "cellar"], {"hall": {"rooms": house}})
	var rows := {}
	for id: String in SKIES:
		rows[id] = {"sky": SKIES[id], "look_sky": SKIES[id]}
	BakedFixture.room_rows(map, rows)
	map.layout.buildings["clusters"]["hall"]["capped"] = [true, false, false] as Array[bool]
	return map

func window_at(map: MapCatalogue, body: String, regime: StringName) -> MapWindow:
	var window := MapWindow.new()
	window.catalogue = map
	window.overlay = LayoutOrder.empty_overlay()
	window.buildings = BuildingIndex.new()
	window.buildings.configure(map)
	window.regime = regime
	window.current = body
	window.active_frame = map.layout.frame_of(body)
	window.horizon.level = window.shown_storey(body)
	window.lowest_storey = window.floor_storey(body)
	window.look_from(body)
	window.look_far(DrawReach.far_cells("", true))
	return window

func check_seen(map: MapCatalogue, body: String, regime: StringName, seen: Array[String], hidden: Array[String], said: String) -> void:
	var window := window_at(map, body, regime)
	var rooms := window.chosen_rooms(body)
	for room: String in seen:
		check(rooms.has(room) and window.far_rooms.has(room), "%s: %s is drawn from %s" % [said, room, body])
	for room: String in hidden:
		check(not rooms.has(room) and not window.far_rooms.has(room), "%s: %s is not drawn from %s" % [said, room, body])
	window.free()

func storeys_from_the_eyes() -> void:
	var map := two_storeys()
	for regime: StringName in [ViewRegime.MAP, ViewRegime.THIRD]:
		check_seen(map, "street", regime, ["hall"], ["loft", "walk", "cave"], "the %s view is cut at the body's storey" % regime)
	check_seen(map, "street", ViewRegime.EYES, ["hall", "loft", "walk"], ["cave"], "the eyes see what stands above, no cave in the rock above")
	check_seen(map, "hall", ViewRegime.EYES, ["loft", "walk"], ["cave"], "the eyes in a house see what stands above")
	check_seen(map, "den", ViewRegime.EYES, ["hall"], ["loft", "walk", "cave"], "the eyes under rock see their own storey")
	check_seen(map, "loft", ViewRegime.EYES, ["walk"], [], "the eyes upstairs see their own storey")

func unknown_storeys() -> void:
	var map := two_storeys()
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	policy.visit("street")
	check_seen(map, "street", ViewRegime.EYES, [], ["loft", "walk"], "nobody has been upstairs")
	policy.visit("walk")
	check_seen(map, "street", ViewRegime.EYES, ["walk"], ["loft"], "the wall walk has been visited")

func open_rooms(cluster: Dictionary) -> Array[String]:
	var found: Array[String] = []
	var capped := TypedRead.arr(cluster, "capped")
	var rooms := TypedRead.arr(cluster, "rooms")
	for at: int in rooms.size():
		if not TypedRead.flag_of(capped[at]):
			found.append(str(rooms[at]))
	return found

func roofs_of_every_storey() -> void:
	var map := two_storeys()
	var window := window_at(map, "street", ViewRegime.EYES)
	var wanted := window.roofing.keys_wanted()
	check(wanted.has("hall") and wanted.has("hall@0"), "the house and its lower wing each want a roof: %s" % [wanted.keys()])
	check_eq(open_rooms(window.roofing.lid_cluster("hall")), ["loft"] as Array[String], "the house's roof is on its upper room")
	check_eq(open_rooms(window.roofing.lid_cluster("hall@0")), ["wing"] as Array[String], "its lower wing has its own, open where the upper room stands")
	check(window.roofing.resident("hall@0"), "the wing's roof stays while it is looked at")
	window.free()
	window = window_at(map, "street", ViewRegime.MAP)
	check(not window.roofing.keys_wanted().has("hall@0") and not window.roofing.resident("hall@0"), "from above the house has one roof")
	check_eq(open_rooms(window.roofing.lid_cluster("hall")), ["hall", "wing"] as Array[String], "and that is on the storey drawn")
	window.free()
	window = downstairs_known(two_storeys())
	check(window.far_houses.has("loft") and window.roofing.keys_wanted().has("hall@0"), "a house that is known stands whole, its unknown upper room too")
	check_eq(open_rooms(window.roofing.lid_cluster("hall")), ["loft"] as Array[String], "and has its roof up there")
	window.free()
	window = downstairs_known(two_storeys(["hall", "wing"]))
	check(not window.far_houses.has("loft") and not window.roofing.keys_wanted().has("hall@0"), "an unknown upper room of nobody's house does not stand")
	check_eq(open_rooms(window.roofing.lid_cluster("hall")), ["hall", "wing"] as Array[String], "and leaves no hole in the roof below")
	window.free()

func downstairs_known(map: MapCatalogue) -> MapWindow:
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	for room: String in ["street", "hall", "wing", "walk"]:
		policy.visit(room)
	return window_at(map, "street", ViewRegime.EYES)

func storeys_of_a_small_place() -> void:
	var map := two_storeys()
	map.layout.lifted.subs.assign({"hall": 0, "loft": 1, "cave": 1, "cellar": -1})
	for asked: Array in [["street", false, ["hall"]], ["street", true, ["hall", "loft"]], ["hall", false, ["hall"]], ["loft", false, ["hall", "loft", "cave"]],
			["hall", true, ["hall", "loft"]], ["cellar", false, ["cellar"]], ["cellar", true, ["cellar"]]]:
		var sight := StoreyRead.Sight.new(str(asked[0]), bool(asked[1]))
		var seen := ["hall", "loft", "cave", "cellar"].filter(func(room: String) -> bool: return sight.shows(map.layout, room))
		check_eq(seen, asked[2], "the storeys seen from %s, looking %s" % [asked[0], "up" if asked[1] else "from above"])
