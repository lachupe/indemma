# tier: map own
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")

var app: MapExplorer
var window: MapWindow
var left_on: Array[String] = []

func run() -> void:
	var path := real_map_path()
	if path.is_empty():
		return
	InstanceSurround.threaded = false
	app = load("res://scenes/world.tscn").instantiate() as MapExplorer
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.startup_watch.begin_load(path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "load the map"):
		return
	window = app.window
	var houses := parted_houses()
	var names: Array[String] = []
	names.assign(houses.keys())
	names.sort()
	for name: String in names:
		if not await visit(name, houses[name]):
			end_test(1)
			return
	print("one_house_cutaway houses=", names.size(), " with a lid left on=", left_on.size(), " ", left_on)
	check(names.size() > 0, "some house a hand calls one roof stands under more than one lid")
	check(left_on.is_empty(), "the lids of one house come off together (one_roof): %s" % [left_on])
	end_test(0)

func parted_houses() -> Dictionary[String, Array]:
	var houses: Dictionary[String, Array] = {}
	for id: String in app.catalogue.room_table.ids():
		var key := window.buildings.key_of(id)
		if key.is_empty():
			continue
		var space := app.layout.space_of(id)
		var said: Variant = TypedRead.dict(app.layout.space(space), "entry").get("one_roof", false)
		var names: Array[String] = []
		if said is Array:
			for group: Array in said:
				if id in group:
					names.append("%s %s" % [space, group[0]])
		elif said:
			names.append(str(space))
		for name: String in names:
			if not houses.has(name):
				houses[name] = []
			if not houses[name].any(func(other: String) -> bool: return window.buildings.key_of(other) == key):
				houses[name].append(id)
	for name: String in houses.keys():
		if houses[name].size() < 2:
			houses.erase(name)
	return houses

func visit(name: String, rooms: Array) -> bool:
	var body: String = rooms[0]
	if not app.navigator.request_room(body, true):
		check(false, "could not enter " + app.layout.room_name(body))
		return false
	window.settle_now()
	if not await await_window(window, window.settled):
		return false
	await process_frame
	window.fade_walls(app.rig.camera, app.rig.focus)
	var lids: Array[MapRoof] = []
	lids.append_array(window.roofing.roofs.values())
	for local: LocalSpaceRoot in window.local_spaces.space_roots.values():
		lids.append_array(local.roofs.values())
	for id: String in [body, "5580", "5588", "5704", "5579"]:
		if name.ends_with("fortress"):
			print("probe %s space %s frame %s key %s baked %s rooms %s entry %s" % [id, app.layout.space_of(id), app.layout.frame_of(id), window.buildings.key_of(id),
				TypedRead.text(TypedRead.dict(app.layout.buildings, "keys"), id), TypedRead.arr(BuildingIndex.cluster_of(app.catalogue, id), "rooms").slice(0, 6),
				TypedRead.dict(app.layout.space(app.layout.space_of(id)), "entry").get("one_roof", "none")])
	for key: String in window.roofing.roofs:
		var r: MapRoof = window.roofing.roofs[key]
		if rooms.any(func(id: String) -> bool: return r.holds(id)) and name.ends_with("fortress"):
			print("probe wlid %s key %s detail %s over %s one %s rooms %s current %s" % [r.anchor_id, key, window.roofing.stands_in_detail(r), window.roofing.over_body(r),
				BuildingIndex.of_one_house(window.catalogue, window.current, r.rooms), r.rooms.slice(0, 6), window.current])
	for local: LocalSpaceRoot in window.local_spaces.space_roots.values():
		for r: MapRoof in local.roofs.values():
			if rooms.any(func(id: String) -> bool: return r.holds(id)) and name.ends_with("fortress"):
				print("probe llid %s local %s one %s rooms %s" % [r.anchor_id, local.space, BuildingIndex.of_one_house(app.catalogue, window.current, r.rooms), r.rooms.slice(0, 6)])
	for lid: MapRoof in lids:
		if lid.keeps_inside or not rooms.any(func(id: String) -> bool: return lid.holds(id)):
			continue
		var opened: bool = lid.taken_inside if lid.walls_stand() or not lid.turf_front.is_empty() else not lid.visible
		if not opened:
			left_on.append("%s: %s with the body in %s" % [name, lid.anchor_id, body])
	return true
