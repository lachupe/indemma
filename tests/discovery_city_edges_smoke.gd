# tier: map
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")

const GUILD_STREET: String = "3896"
const GUILD: String = "3898"
const SOUTH: int = 3

var app: Node
var failed: bool = false

func _initialize() -> void: call_deferred("run")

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

	check(policy.building_drawn(map, frame, south), "With the mode off the house's footprint counts as drawn")
	await show(street)
	check(style(street, side) == "stone", "With the mode off %s's %s side is a wall too, not open onto the house's footprint (%s)" % [
		street, Grid.SIDES[side], style(street, side)])

	var mume_key: Dictionary = {}
	for server: String in map.room_table.servers():
		mume_key[map.room_table.by_server(server)] = "mume:" + server
	var rooms: Dictionary = {}
	for id: String in [street, GUILD_STREET, GUILD, "3897", "3895"]:
		if mume_key.has(id):
			rooms[mume_key[id]] = {"src": "live"}
		elif map.room_table.has(id):
			rooms["local:" + id] = {"src": "live", "fp": DiscoveryPolicy.fingerprint(map, id)}
	policy.configure(map, {"rooms": rooms}, true)
	check(policy.drawn(street) and policy.drawn(GUILD), "The street and the guild are drawn")
	var front := layout.front_way(house)
	var stands := house in HouseReach.places_beside(map, street) and (SpaceRead.house_model(layout, house) or not policy.way_unknown(map, TypedRead.text(front, "room"), TypedRead.text(front, "dir")))
	check_eq(policy.space_drawn(map, house), stands, "The house beside the street stands though nobody was at its door, unless that is a secret")
	check_eq(policy.building_drawn(map, frame, south), stands, "Its footprint counts as a building with it")
	check(RoomFloor.inner_floors(map, GUILD, DiscoveryPolicy.of(map)).is_empty(), "The guild's floor is whole")
	await show(street)
	check(style(street, side) == "stone", "%s's %s side is a wall, not open onto the land (%s)" % [street, Grid.SIDES[side], style(street, side)])
	var street_view: MapRoomView = app.window.view_of(street)
	check(street_view != null and (stands or not street_view.building_sides[side]), "No building is counted across the street's side while none stands there")
	await show(GUILD)
	var guild_view: MapRoomView = app.window.view_of(GUILD)
	print("the guild's sides with the mode on: ", guild_view.boundary_styles if guild_view != null else "(not built)")

	var house_rooms: Array[String] = []
	house_rooms.assign(layout.space(house).get("members", []))
	var anchor: String = SpaceSchema.front_room(layout.space(house))
	var asked: Array[String] = house_rooms.duplicate()
	if not anchor.is_empty():
		asked = [anchor]
	var named: Array[String] = DiscoveryNeighbours.spaces_beside(map, asked)
	check(street in named, "Entering the house's anchor names the street %s to be built again (%s)" % [street, named])
	for id: Variant in house_rooms:
		if mume_key.has(str(id)):
			rooms[mume_key[str(id)]] = {"src": "live"}
		else:
			rooms["local:" + str(id)] = {"src": "live", "fp": DiscoveryPolicy.fingerprint(map, str(id))}
	policy.configure(map, {"rooms": rooms}, true)
	check(RoomFloor.inner_floors(map, GUILD, DiscoveryPolicy.of(map)).is_empty(), "With the house entered the guild's floor stays whole")
	policy.configure(map, {}, false)
	end_test(0)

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
