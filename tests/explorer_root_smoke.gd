# tier: fast
extends "res://tests/test_support.gd"


var app: Node3D
var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	await settle()
	var attached: Dictionary = {}
	for feature: Node in app.features:
		check(feature.is_node_ready() and not attached.has(feature), "Feature ready and registered once: %s" % feature)
		attached[feature] = true
	check(app.contexts != null and app.contexts.ui.features == app.features, "the contexts hold the explorer's own feature list")
	check(app.keepers != null and app.keepers in app.context_providers and app.keepers.ctx == app.contexts, "the notables are bound to the contexts and offer room-menu items")
	check(app.occupants.appearance_hooks.has(app.keepers.appearance), "the notables hook the occupants' appearance")
	check(app.flag_sources.has(app.keepers.flag_words), "the notables add their words to a room's flags")
	check(app.trade_windows != null and app.trade_windows in app.features, "the trade windows are a feature")
	check(app.readers.trade == app.trade_windows.state, "the registry holds the trade state")
	check(app.readers.doors != null and app.readers.doors in app.features and app.readers.doors.get_script().resource_path == "res://src/runtime/features/door_state.gd", "the registry holds the door state")
	check(app.thing_card.containers in app.features, "the thing card's containers are a feature")
	if failed:
		end_test(1)
		return
	print("Explorer root smoke OK")
	end_test(0)
