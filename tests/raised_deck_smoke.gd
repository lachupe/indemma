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
	await in_the_game(raised)
	await undiscovered_in_the_game(raised)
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
	var decks: Array[String] = []
	decks.assign(raised.values())
	for under: String in raised:
		var deck: String = raised[under]
		for body: String in [under, deck]:
			for regime: StringName in [ViewRegime.MAP, ViewRegime.THIRD, ViewRegime.EYES]:
				window.regime = regime
				var rooms: Array[String] = window.chosen_rooms(body)
				check(rooms.has(under), "%s is drawn from %s in the %s view" % [under, body, regime])
				check(rooms.has(deck) == (body == deck or regime == ViewRegime.EYES),
					"the deck %s over %s is drawn from the deck and from the eyes under it alone: %s, %s" % [deck, under, body, regime])
		window.regime = ViewRegime.EYES
		window.current = under
		window.look_far(DrawReach.far_cells("", true))
		check(window.far_rooms.has(deck), "the far view from %s has the deck %s" % [under, deck])
		for body: String in [under, deck]:
			for regime: StringName in [ViewRegime.MAP, ViewRegime.THIRD, ViewRegime.EYES]:
				window.regime = regime
				window.current = body
				window.look_far(DrawReach.far_cells("", true))
				var extra: Array[String] = window.chosen_rooms(body).filter(func(room: String) -> bool:
					return not StoreyRead.drawn_with(app.layout, room, body))
				for room: String in window.far_rooms:
					if not StoreyRead.drawn_with(app.layout, room, body) and room not in extra:
						extra.append(room)
				if regime != ViewRegime.EYES:
					check(extra.is_empty(), "the %s view from %s draws no room of a storey above: %s" % [regime, body, extra])
				for room: String in extra:
					check(room in decks and BakedRooms.look_sky(app.catalogue, room) == BakedRooms.OPEN,
						"the eyes at %s see open decks alone of the storey above, no interior: %s" % [body, room])
	window.current = ""
	window.free()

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
