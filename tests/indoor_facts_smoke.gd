# tier: map
extends "res://tests/test_support.gd"

# The action model is told when the player's room is indoors (the user's inn, 2026-10-02: the smart panel offered
# "Ride · your mount is here" under a roof). SessionController.update_facts() hands `place` {"flags": ["indoors"]}
# down for a room MapPresentation.is_indoor() calls indoors, and nothing for one outdoors; the ranking's row
# calm.ride and the rules' indoor rows read it. With the map: an indoor room and an outdoor one are looked up in
# it, the body is put in each, and the model's facts are read.
#
#   ./run.sh --headless --script tests/indoor_facts_smoke.gd -- --map=/path/to/arda.xml

const MapSource = preload("res://tests/map_source.gd")

var app: Node3D
var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

## The first room of the map that is, or is not, indoors.
func first_room(indoors: bool) -> String:
	for id: String in app.catalogue.room_table.ids():
		if MapPresentation.is_indoor(app.catalogue, app.overlay, id) == indoors:
			return id
	return ""

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	await settle(4)
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	var inside: String = first_room(true)
	var outside: String = first_room(false)
	check(not inside.is_empty() and not outside.is_empty(), "the map has a room indoors and one outdoors")
	var session: SessionController = app.session_controller
	app.navigator.confirm_room(inside, true)
	await settle(4)
	check(session.room_indoors(), "the session calls room %s indoors" % inside)
	session.update_facts()
	check("indoors" in session.actions._facts.place, "and the model's facts carry the flag: %s" % [session.actions._facts.place])
	app.navigator.confirm_room(outside, true)
	await settle(4)
	check(not session.room_indoors(), "room %s is outdoors" % outside)
	session.update_facts()
	check(not "indoors" in session.actions._facts.place, "and the flag is gone: %s" % [session.actions._facts.place])
	print("indoor facts smoke %s" % ("FAILED" if failed else "OK"))
	end_test(1 if failed else 0)
