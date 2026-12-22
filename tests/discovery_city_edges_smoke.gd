# tier: map
extends "res://tests/test_support.gd"

# What a city room shows, with Discovery mode on, where the building beside it is not drawn yet (TODO FIX.38, FIX.39;
# the user's live test of 2026-10-03 in Fornost):
#
# - A town's street with no way to one side, whose cell there is the footprint of a house not found yet: the side
#   opened onto that footprint for the house's own walls to close it (RoomDoors.open_to_footprint()) and counted a
#   building there (MapRoomView.neighbouring_building()); with the house undrawn the street stood open onto the land. It
#   now keeps its own closed side, a wall, until the house is drawn. Until 2026-10-11 this was Guild Street (map 3896)
#   south onto the library (nook:map:3917); since FIX.135 (819214295, merged in 1d2112b29, farm-and-directions: the
#   user, "Fornost's small houses at full size") the library and the Guild of Warriors are drawn in place in Fornost's
#   frame with no miniature left there, so the street is the first town room by id that still faces such a footprint
#   (find_case(); FIX.161). Guild Street's south side is no longer checked: the half of it no room of the library
#   covers is the frame's ground by design since FIX.66b (381e5d7d2, RoomSides.open_to_unclaimed()).
# - Fornost as it now is: Guild Street's south cell holds the library's rooms drawn in place, no footprint; the Guild of
#   Warriors (map 3898) is a room of the town, its house (house:mume:2111468, rejected by hand) no space at all; its
#   floor, cut where a miniature's rooms stood until 2026-10-03 (RoomFloor.inner_floors()), is whole in both modes.
# - When a room of that house or its anchor is found, the rooms walled against it are named to be built again
#   (DiscoveryNeighbours.spaces_beside()).
#
# With the mode off the side is a wall as well: since FIX.57 a town's room never opens a side with no way out onto a
# miniature's footprint (RoomDoors.open_to_footprint()), drawn or not.
#
#   ./run.sh --headless --script tests/discovery_city_edges_smoke.gd -- --map=$(tools/store_paths.py map)

const MapSource = preload("res://tests/map_source.gd")

const GUILD_STREET: String = "3896"
const GUILD: String = "3898"
const SOUTH: int = 3

var app: Node
var failed: bool = false

func _initialize() -> void: call_deferred("run")

## The first town room by id (CITY) with no way to a side whose cell there, in its own frame, no room takes and the
## footprint of a miniature claims, a miniature that is not the room's own and is not entered from it:
## [room, side, cell, space], or [] for none.
func find_case(map: MapCatalogue) -> Array:
	var layout: MapLayout = map.layout
	var ids: Array = map.room_table.ids()
	ids.sort_custom(func(a: String, b: String) -> bool: return int(a) < int(b))
	for id: String in ids:
		if map.field(id, "terrain", "") != "CITY" or not map.drawn(id):
			continue
		var frame: StringName = layout.frame_of(id)
		var claims: Dictionary = SpaceRead.footprints(layout, frame)
		var exits: Dictionary = map.exits_of(id)
		for side: int in range(4):
			if MapPresentation.visible_exit(exits.get(Grid.SIDES[side], {})):
				continue
			var cell: Vector3i = layout.cell_of(id) + Grid.OFFSETS[side]
			var claim: Variant = claims.get(cell)
			if claim == null or not layout.rooms_at(frame, cell).is_empty():
				continue
			var record: Dictionary = layout.space(StringName(str(claim)))
			if str(record.get("display", "")) != "miniature" or SpaceSchema.front_room(record) == id \
					or id in (record.get("members", []) as Array):
				continue
			return [id, side, cell, StringName(str(claim))]
	return []

func run() -> void:
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	var map: MapCatalogue = app.catalogue
	if map == null or not map.room_table.has(GUILD_STREET) or not map.room_table.has(GUILD):
		skip("the map has no Guild Street or Guild of Warriors of Fornost")
		return
	var layout: MapLayout = map.layout
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(map)

	# Fornost as FIX.135 (1d2112b29) draws it: no footprint south of Guild Street, the guild a room of the town.
	var fornost: StringName = layout.frame_of(GUILD_STREET)
	var library_cell: Vector3i = layout.cell_of(GUILD_STREET) + Grid.OFFSETS[SOUTH]
	check(SpaceRead.footprints(layout, fornost).get(library_cell) == null and not layout.rooms_at(fornost, library_cell).is_empty(),
		"Guild Street's south cell holds the library's rooms drawn in place, no footprint: %s" % [layout.rooms_at(fornost, library_cell)])
	check(layout.frame_of(GUILD) == fornost, "The Guild of Warriors is a room of Fornost's frame (%s)" % [layout.frame_of(GUILD)])
	policy.configure(map, {}, false)
	check(RoomFloor.inner_floors(map, GUILD, DiscoveryPolicy.of(map)).is_empty(), "With the mode off the guild's floor is whole")

	var case: Array = find_case(map)
	check(not case.is_empty(), "Some town room faces, on a side with no way out, the footprint of a miniature not its own")
	if case.is_empty():
		end_test(1)
		return
	var street: String = case[0]
	var side: int = case[1]
	var south: Vector3i = case[2]
	var house: StringName = case[3]
	var frame: StringName = layout.frame_of(street)
	print("The street: %s (%s), its %s side onto %s at %s" % [street, map.room_table.name_of(street), Grid.SIDES[side], house, south])

	# The mode off: the building is drawn, the side is a wall.
	check(policy.building_drawn(map, frame, south), "With the mode off the house's footprint counts as drawn")
	await show(street)
	# A town's side with no way out is never open, footprint or not (FIX.57): a wall in both modes.
	check(style(street, side) == "stone", "With the mode off %s's %s side is a wall too, not open onto the house's footprint (%s)" % [
		street, Grid.SIDES[side], style(street, side)])

	# The mode on, the street and Guild Street and the guild entered, nothing of the house.
	# Knowledge keys by MUME's id, as a profile keeps them (DiscoveryPolicy.resolve_key()).
	var mume_key: Dictionary = {}
	for server: String in map.room_table.servers():
		mume_key[map.room_table.by_server(server)] = "mume:" + server
	var rooms: Dictionary = {}
	# A room with no MUME id is kept by its map id and fingerprint, as a live step into it keeps it: the street find_case()
	# picks may have none (Rivendell's Balcony Overlooking Rivendell, 96873, on adra.xml of 2026-10-21).
	for id: String in [street, GUILD_STREET, GUILD, "3897", "3895"]:
		if mume_key.has(id):
			rooms[mume_key[id]] = {"src": "live"}
		elif map.room_table.has(id):
			rooms["local:" + id] = {"src": "live", "fp": DiscoveryPolicy.fingerprint(map, id)}
	policy.configure(map, {"rooms": rooms}, true)
	check(policy.drawn(street) and policy.drawn(GUILD), "The street and the guild are drawn")
	check(not policy.space_drawn(map, house), "The house beside the street is not drawn")
	check(not policy.building_drawn(map, frame, south), "Its footprint does not count as a building drawn")
	check(RoomFloor.inner_floors(map, GUILD, DiscoveryPolicy.of(map)).is_empty(), "The guild's floor is whole")
	await show(street)
	check(style(street, side) == "stone", "%s's %s side is a wall, not open onto the land (%s)" % [street, Grid.SIDES[side], style(street, side)])
	var street_view: MapRoomView = app.window.view_of(street)
	check(street_view != null and not street_view.building_sides[side], "No building is counted across the street's side")
	await show(GUILD)
	var guild_view: MapRoomView = app.window.view_of(GUILD)
	print("the guild's sides with the mode on: ", guild_view.boundary_styles if guild_view != null else "(not built)")

	# Finding the rooms names what follows them.
	var house_rooms: Array[String] = []
	house_rooms.assign(layout.space(house).get("members", []))
	var anchor: String = SpaceSchema.front_room(layout.space(house))
	var asked: Array[String] = house_rooms.duplicate()
	if not anchor.is_empty():
		asked = [anchor]
	var named: Array[String] = DiscoveryNeighbours.spaces_beside(map, asked)
	check(street in named, "Entering the house's anchor names the street %s to be built again (%s)" % [street, named])
	# Entering the house, all of it: still nothing cuts the guild's floor.
	for id: Variant in house_rooms:
		if mume_key.has(str(id)):
			rooms[mume_key[str(id)]] = {"src": "live"}
		else:
			# A room with no MUME id is kept by its map id and fingerprint, as a live step into it keeps it.
			rooms["local:" + str(id)] = {"src": "live", "fp": DiscoveryPolicy.fingerprint(map, str(id))}
	policy.configure(map, {"rooms": rooms}, true)
	check(RoomFloor.inner_floors(map, GUILD, DiscoveryPolicy.of(map)).is_empty(), "With the house entered the guild's floor stays whole")
	policy.configure(map, {}, false)
	end_test(0)

## The window built round `id` afresh, as Discovery mode's full refresh builds it.
func show(id: String) -> void:
	app.navigator.confirm_room(id, true)
	app.window.reload_visuals(true)
	for i: int in range(20):
		await process_frame

func style(id: String, side: int) -> String:
	var view: MapRoomView = app.window.view_of(id)
	if view == null or view.boundary_styles.size() <= side:
		return "(not built)"
	return view.boundary_styles[side]
