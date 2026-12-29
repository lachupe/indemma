# tier: map own
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const TOWN := &"space:fornost-erain"
const CASTLE := &"space:minas-brethil"

var app: MapExplorer
var window: MapWindow
var failed := false
var entered: Dictionary[String, bool] = {}
var restored: Dictionary[String, bool] = {}
var joined := false
var visits := 0
var exits := 0
var shells := 0
var fronts := 0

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
	if not await await_until(func() -> bool: return not app.loading, 300.0, "load Fornost"):
		return
	check(app.catalogue != null, "the explorer loaded the map")
	if app.catalogue == null:
		end_test(1)
		return
	window = app.window
	joined = app.layout.frame_of("116915") == TOWN
	if joined:
		for id: String in ["3773", "3777", "95150", "95151", "110128"]:
			check(BakedRooms.look_sky(app.catalogue, id) == BakedRooms.ROOFED, "surface building roofed " + id)
			check(not window.buildings.key_of(id).is_empty(), "surface building has a lid " + id)
	else:
		print("fornost_lids previous layout, repeat on the combined bake for the two halls and home fixes")
	var frames: Dictionary[StringName, Array] = {}
	for id: String in app.catalogue.room_table.ids():
		var frame := app.layout.frame_of(id)
		if not SpaceRead.within(app.layout, frame, TOWN) and not SpaceRead.within(app.layout, frame, CASTLE):
			continue
		if app.layout.undrawn(id) or BakedRooms.deathtrap(app.catalogue, id):
			continue
		if not frames.has(frame):
			frames[frame] = [] as Array[String]
		frames[frame].append(id)
	check(frames.has(TOWN), "Fornost has playable rooms")
	for frame: StringName in frames:
		var rooms: Array[String] = []
		rooms.assign(frames[frame])
		rooms.sort_custom(func(a: String, b: String) -> bool: return app.layout.storey_of(a) < app.layout.storey_of(b))
		for id: String in rooms:
			if not await visit(id):
				end_test(1)
				return
		print("fornost_lids ", frame, " visited ", rooms.size())
	check(not entered.is_empty() and not restored.is_empty() and exits > 0, "entered and left houses with rendered roofs")
	print("fornost_lids visits=", visits, " lids entered=", entered.size(), " restored=", restored.size(), " neighbour exits=", exits, " shells=", shells, " home fronts=", fronts)
	end_test(1 if failed else 0)

func arrive(id: String, relocate: bool) -> bool:
	if not app.navigator.request_room(id, relocate):
		check(false, "could not enter " + app.layout.room_name(id))
		return false
	window.settle_now()
	if not await await_window(window, window.settled):
		return false
	await process_frame
	window.fade_walls(app.rig.camera, app.rig.focus)
	check(window.current == id and window.view_of(id) != null, "room drawn on arrival " + id)
	for roof: MapRoof in window.roofing.roofs.values():
		var opened := window.roofing.over_body(roof) or (window.roofing.stands_in_detail(roof) and roof.holds(id))
		check_state(roof, opened, id)
	for local: LocalSpaceRoot in window.local_spaces.space_roots.values():
		if local.shell != null:
			check(local.shell.visible != local.under_shell(id), "shell of %s at %s" % [local.space, id])
		for roof: MapRoof in local.roofs.values():
			check_state(roof, window.roofing.over_body(roof) or roof.holds(id), id)
	return true

func check_state(roof: MapRoof, opened: bool, id: String) -> void:
	var where := "%s at %s" % [roof.anchor_id, id]
	if roof.keeps_inside:
		check(roof.visible, "interior model remains in place " + where)
	elif roof.turf_front.is_empty():
		check(roof.visible != opened, "lid %s open=%s" % [where, opened])
	else:
		check(roof.visible and roof.taken_inside == opened, "turf front " + where)
		for piece: MeshInstance3D in roof.pieces:
			check(piece.visible == (not opened or roof.label_of(piece) in MapRoof.FRONT_PARTS), "turf piece " + where)

func visit(id: String) -> bool:
	if not await arrive(id, true):
		return false
	visits += 1
	for space: StringName in SpaceRead.fronts_from(app.layout, id):
		var record := app.layout.space(space)
		if SpaceSchema.legend_house(record) and not LegendHouse.garden_home(record):
			check_front(space, record)
	if BakedRooms.look_sky(app.catalogue, id) != BakedRooms.ROOFED and window.buildings.key_of(id).is_empty():
		return true
	var local: LocalSpaceRoot = window.local_spaces.space_roots.get(app.layout.space_of(id))
	if local != null and local.shell != null:
		check(not local.shell.visible, "shell opens for " + id)
		shells += 1
		return true
	var key := window.buildings.key_of(id)
	# The two excavated apartments have ceilings under the earth, with no freestanding roof.
	if id in ["113535", "113536"]:
		check(app.layout.storey_of(id) < 0 and key.is_empty(), "buried apartment " + id)
		check_ceiling(id)
		return true
	# On the previous bake these two houses had no roof record. Exercise the covering that exists there.
	if not joined and key.is_empty() and id in ["95151", "110128"]:
		check_ceiling(id)
		return true
	check(not key.is_empty(), "roofed room has a building " + app.layout.room_name(id))
	var roof := window.lid_of(id)
	check(roof != null, "roof stands over " + app.layout.room_name(id))
	if roof == null:
		return true
	check(roof.holds(id), "lid %s includes %s" % [roof.anchor_id, id])
	check(not roof.pieces.is_empty(), "roof has geometry over " + app.layout.room_name(id))
	check_state(roof, true, id)
	entered[key] = true
	var next := next_door(id, roof)
	if next.is_empty():
		return true
	exits += 1
	if not await arrive(next, false):
		return false
	var closed := window.lid_of(id)
	check(closed != null and not closed.pieces.is_empty(), "lid of %s returned when leaving for %s" % [id, next])
	if closed != null:
		check_state(closed, false, next)
		restored[key] = true
	return true

func check_ceiling(id: String) -> void:
	var view := window.view_of(id)
	if view == null:
		return # arrive already checked this
	if view.has_meta(CaveRoomField.SHELL):
		check(CaveRoomField.of_room(app.catalogue, id) != null, "rock shell over " + id)
		return
	var was_visible := view.ceiling != null and view.ceiling.visible
	view.set_ceiling(true)
	check(view.ceiling != null and view.ceiling.visible and view.ceiling.mesh != null, "ceiling drawn over " + id)
	view.set_ceiling(false)
	check(view.ceiling != null and not view.ceiling.visible, "ceiling opens over " + id)
	view.set_ceiling(was_visible)

func next_door(id: String, roof: MapRoof) -> String:
	for direction: String in Grid.SIDES:
		for to: String in app.catalogue.room_table.leads(id, direction):
			if not app.catalogue.drawn(to) or BakedRooms.deathtrap(app.catalogue, to) or roof.holds(to):
				continue
			if app.layout.frame_of(to) == app.layout.frame_of(id) and app.layout.storey_of(to) == app.layout.storey_of(id):
				return to
	return ""

func check_front(space: StringName, record: Dictionary) -> void:
	var local: LocalSpaceRoot = window.local_spaces.space_roots.get(space)
	check(local != null, "legend home stands at the street " + str(space))
	if local == null:
		return
	var entrance := SpaceSchema.front_into(record)
	var plan := HouseKitRoofs.known_plan(app.catalogue, entrance)
	if HouseKitRoofs.fits(app.layout, entrance, plan) and TypedRead.arr(plan, "placements").is_empty():
		return
	check(not local.roofs.is_empty(), "legend home has a lid " + str(space))
	for roof: MapRoof in local.roofs.values():
		check(not roof.pieces.is_empty(), "legend home has geometry " + str(space))
		for member: String in LegendHouse.home_rooms(record, entrance):
			check(roof.holds(member), "legend home %s includes %s" % [space, member])
			local.update_lids(app.rig.camera, app.rig.focus, false, member)
			check_state(roof, true, member)
			local.update_lids(app.rig.camera, app.rig.focus, false, window.current)
			check_state(roof, false, window.current)
		local.update_lids(app.rig.camera, app.rig.focus, window.transparent_walls, window.current, window.wall_fade.over_rooms)
		fronts += 1
