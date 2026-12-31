# tier: map
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")

var failed: bool = false
var app: MapExplorer

func _initialize() -> void:
	run.call_deferred()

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
	var raised: Dictionary[String, String] = raised_decks()
	check(not raised.is_empty(), "the map has a deck a storey over the room it spans")
	choice(raised)
	undiscovered(raised)
	every_place()
	await in_the_game(raised)
	await undiscovered_in_the_game(raised)
	await towers_from_outside()
	end_test(1 if failed else 0)

func raised_decks() -> Dictionary[String, String]:
	var found: Dictionary[String, String] = {}
	for under: String in app.catalogue.room_table.ids():
		var deck: String = app.layout.ground.deck_over(under)
		if not deck.is_empty() and app.layout.storey_in_space(deck) > app.layout.storey_in_space(under):
			found[under] = deck
	return found

func choice(raised: Dictionary[String, String]) -> void:
	var window := MapWindow.new()
	window.catalogue = app.catalogue
	window.overlay = app.overlay
	for under: String in raised:
		var deck: String = raised[under]
		for body: String in [under, deck]:
			for regime: StringName in [ViewRegime.MAP, ViewRegime.THIRD, ViewRegime.EYES]:
				window.regime = regime
				var rooms: Array[String] = window.chosen_rooms(body)
				check(rooms.has(under), "%s is drawn from %s in the %s view" % [under, body, regime])
				check(rooms.has(deck) == (body == deck or regime == ViewRegime.EYES),
					"the deck %s over %s is drawn from the deck and from the eyes under it alone: %s, %s" % [deck, under, body, regime])
		stand(window, under, ViewRegime.EYES)
		check(window.far_rooms.has(deck), "the far view from %s has the deck %s" % [under, deck])
	window.current = ""
	window.free()

func stand(window: MapWindow, body: String, regime: StringName) -> void:
	window.regime = regime
	window.current = body
	window.active_frame = app.layout.frame_of(body)
	window.horizon.level = window.shown_storey(body)
	window.lowest_storey = window.floor_storey(body)
	window.look_from(body)
	window.look_far(DrawReach.far_cells("", true))

func bodies_below() -> Dictionary[String, Array]:
	var found: Dictionary[String, Array] = {}
	for room: String in app.catalogue.room_table.ids():
		var frame: StringName = app.layout.frame_of(room)
		var above: int = app.layout.storey_of(room)
		if frame == MapLayout.WORLD and above <= 0 or app.layout.undrawn(room) or StoreyRead.below_shown(app.layout, frame):
			continue
		for body: String in app.layout.taken_by(app.layout.rect_of(room).grow(1.5), frame, above - 1, [room]):
			if BakedRooms.look_sky(app.catalogue, body) != BakedRooms.UNDERGROUND and not app.layout.undrawn(body):
				var key: String = "%s|%d" % [frame, above]
				if not found.has(key):
					found[key] = [body, room]
				break
	return found

func every_place() -> void:
	var window := MapWindow.new()
	window.catalogue = app.catalogue
	window.overlay = app.overlay
	window.buildings = app.window.buildings
	var layout: MapLayout = app.layout
	var places := bodies_below()
	check(not places.is_empty(), "the map has places of several storeys")
	var most: int = 0
	for key: String in places:
		var body: String = places[key][0]
		var above: String = places[key][1]
		stand(window, body, ViewRegime.EYES)
		var rooms: Array[String] = window.chosen_rooms(body)
		most = maxi(most, rooms.size())
		var own: int = window.shown_storey(body)
		var rock: bool = BakedRooms.look_sky(app.catalogue, above) == BakedRooms.UNDERGROUND and not window.on_hill(body)
		if layout.storey_of(above) > own:
			check(window.far_rooms.has(above) != rock, "%s stands over %s in the eyes' view, unless it is rock (%s)" % [above, body, rock])
		roofed(window, body)
		stand(window, body, ViewRegime.THIRD)
		check(window.eyes_top == Vector3i.MIN.z and window.house_top() == own, "the view from behind %s is cut at the body's storey" % body)
	print("places of several storeys: %d, most rooms chosen at once: %d" % [places.size(), most])
	window.current = ""
	window.free()

func roofed(window: MapWindow, body: String) -> void:
	var wanted: Dictionary[String, bool] = window.roofing.keys_wanted()
	var seen := window.lids_seen()
	for key: String in wanted:
		if BuildingIndex.is_wing(key) or window.roofing.lid_cluster(key).is_empty():
			continue
		var house := window.buildings.building(key)
		var under: Dictionary[Vector3i, bool] = {}
		for one: String in wanted:
			if BuildingIndex.house_of(one) == key:
				for cell: Vector3i in TypedRead.arr(window.roofing.lid_cluster(one), "cells"):
					under[cell] = true
		var capped := TypedRead.arr(house, "capped")
		for at: int in TypedRead.arr(house, "cells").size():
			var cell: Vector3i = house["cells"][at]
			var room := str(house["rooms"][at])
			if house.has("shared_lid") or cell.z < window.lowest_storey or TypedRead.flag_of(capped[at]) or not seen.shows(app.layout, room) or layout_parts(house, cell.z) > 1:
				continue
			check(under.has(cell), "the storey of %s in the house %s has its roof, seen from %s" % [room, key, body])

func layout_parts(house: Dictionary, storey: int) -> int:
	var rects: Array[Rect2] = []
	for at: int in TypedRead.arr(house, "cells").size():
		if (house["cells"][at] as Vector3i).z == storey:
			rects.append(app.layout.rect_of(str(house["rooms"][at])))
	return BuildingIndex.footprint_groups(rects).size()

func towers() -> Dictionary[String, String]:
	var found: Dictionary[String, String] = {}
	for room: String in app.layout.lifted.subs:
		var space: StringName = app.layout.space_of(room)
		var outside: String = str(app.layout.front_way(space).get("room", ""))
		if app.layout.lifted.subs[room] == 1 and app.layout.frame_of(room) == MapLayout.WORLD and BakedRooms.look_sky(app.catalogue, room) == BakedRooms.ROOFED \
				and app.layout.frame_of(outside) == MapLayout.WORLD and not app.layout.realised(outside) and BakedRooms.look_sky(app.catalogue, outside) == BakedRooms.OPEN:
			found[outside] = room
			if found.size() == 3:
				break
	return found

func towers_from_outside() -> void:
	var found := towers()
	check(not found.is_empty(), "the open land has small buildings with an upper room")
	for outside: String in found:
		var upper: String = found[outside]
		app.navigator.confirm_room(outside, true)
		await settle_scene()
		check(not deck_stands(upper), "from above, the upper room %s is cut away" % upper)
		app.camera_controller.set_first_person(true)
		await settle_scene()
		check(deck_stands(upper), "through the eyes at %s the upper room %s stands" % [outside, upper])
		var root: LocalSpaceRoot = app.window.space_root(app.layout.space_of(upper))
		check(root != null and (root.shell != null or root.natural or root.lids_waiting.is_empty()
			and (root.buildings.key_of(upper).is_empty() or root.roofs.values().any(func(lid: MapRoof) -> bool: return upper in lid.rooms))),
			"and has its roof")
		app.camera_controller.set_first_person(false)
		await settle_scene()
		check(not deck_stands(upper), "leaving the eyes cuts the upper room %s away again" % upper)

func know_only(room: String) -> DiscoveryPolicy:
	var policy := DiscoveryPolicy.of(app.catalogue)
	policy.visited.clear()
	policy.seen.clear()
	policy.enabled = true
	policy.visit(room)
	return policy

func know_all(held: Dictionary[String, bool]) -> void:
	var policy := DiscoveryPolicy.of(app.catalogue)
	policy.enabled = false
	policy.seen.clear()
	policy.visited.assign(held)

func undiscovered(raised: Dictionary[String, String]) -> void:
	var held: Dictionary[String, bool] = DiscoveryPolicy.of(app.catalogue).visited.duplicate()
	var window := MapWindow.new()
	window.catalogue = app.catalogue
	window.overlay = app.overlay
	window.regime = ViewRegime.EYES
	for under: String in raised:
		var deck: String = raised[under]
		var policy := know_only(under)
		window.current = under
		window.look_far(DrawReach.far_cells("", true))
		check(window.chosen_rooms(under) == ([under] as Array[String]) and not window.far_rooms.has(deck),
			"with Discovery mode on the deck %s nobody has entered stays out of the eyes at %s" % [deck, under])
		policy.visit(deck)
		window.look_far(DrawReach.far_cells("", true))
		check(window.chosen_rooms(under).has(deck) and window.far_rooms.has(deck), "once entered, the deck %s is seen from %s" % [deck, under])
	know_all(held)
	window.current = ""
	window.free()

func settle_scene() -> void:
	await await_frames_until(func() -> bool: return app.window.drawn_whole())
	for frame: int in range(5):
		await process_frame

func deck_stands(deck: String) -> bool:
	var view: MapRoomView = app.window.views.get(deck)
	return view != null and view.is_visible_in_tree()

func in_the_game(raised: Dictionary[String, String]) -> void:
	for under: String in raised:
		var deck: String = raised[under]
		app.navigator.confirm_room(under, true)
		await settle_scene()
		var floor_y: float = app.window.center(under).y
		check(not deck_stands(deck), "from above, the deck %s is cut away over %s" % [deck, under])
		app.camera_controller.set_first_person(true)
		await settle_scene()
		check(deck_stands(deck), "through the eyes at %s the deck %s stands overhead" % [under, deck])
		check(absf(app.window.center(under).y - floor_y) < 0.01 and absf(app.actor.position.y - floor_y) < 1.0,
			"the figure stays on the floor of %s, not on the deck" % under)
		app.navigator.confirm_room(deck, true)
		await settle_scene()
		check(deck_stands(deck), "the deck %s stands under the figure on it" % deck)
		app.navigator.confirm_room(under, true)
		await settle_scene()
		check(deck_stands(deck), "back down at %s the deck %s still stands" % [under, deck])
		app.camera_controller.set_first_person(false)
		await settle_scene()
		check(not deck_stands(deck), "leaving the eyes at %s cuts the deck %s away again" % [under, deck])

func undiscovered_in_the_game(raised: Dictionary[String, String]) -> void:
	var held: Dictionary[String, bool] = DiscoveryPolicy.of(app.catalogue).visited.duplicate()
	for under: String in raised:
		var deck: String = raised[under]
		app.navigator.confirm_room(under, true)
		var policy := know_only(under)
		app.window.refresh(under)
		await settle_scene()
		app.camera_controller.set_first_person(true)
		await settle_scene()
		check(policy.enabled and not app.catalogue.drawn(deck) and not deck_stands(deck),
			"with Discovery mode on, first person at %s does not give away the deck %s" % [under, deck])
		policy.visit(deck)
		app.window.refresh(under)
		await settle_scene()
		check(deck_stands(deck), "once entered, the deck %s stands over the eyes at %s" % [deck, under])
		app.camera_controller.set_first_person(false)
		know_all(held)
		app.window.refresh(under)
		await settle_scene()
