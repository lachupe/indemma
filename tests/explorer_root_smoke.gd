# tier: map
extends "res://tests/test_support.gd"

# The explorer's composition root (src/runtime/app/explorer_root.gd, ARCH.17 part 4, ARCH.5 part 3): the features are added in one
# fixed order, each bound to the typed contexts before its _ready(), and the wiring between them is in place. The order is
# the one MapExplorer._ready() had before the root took the block over (recorded on main first); a feature that moves
# changes what each _ready() finds already wired.
#
#   ./run.sh --headless --script tests/explorer_root_smoke.gd

const EXPECTED_ORDER: PackedStringArray = [
	"res://src/runtime/session/char_modes.gd",
	"res://src/runtime/features/notable_mobs.gd",
	"res://src/runtime/audio/sound_engine.gd",
	"res://src/runtime/features/fight_hooks.gd",
	"res://src/runtime/features/container_view.gd",
	"res://src/runtime/session/room_contents.gd",
	"res://src/runtime/hud/inventory.gd",
	"res://src/runtime/session/char_items.gd",
	"res://src/runtime/hud/character_sheet.gd",
	"res://src/runtime/hud/skills_list.gd",
	"res://src/runtime/hud/trade_windows.gd",
	"res://src/runtime/features/door_state.gd",
	"res://src/runtime/features/far_ways.gd",
	"res://src/runtime/hud/live_capture.gd",
	"res://src/runtime/features/finds_share.gd",
	"res://src/runtime/hud/guide/guide.gd",
	"res://src/runtime/hud/group_asks.gd",
	"res://src/runtime/features/demo_entry.gd",
]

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
	var order := PackedStringArray()
	for feature: Node in app.features:
		order.append(feature.get_script().resource_path)
	if "--record" in OS.get_cmdline_user_args():
		print("ORDER: ", order)
	check(order == EXPECTED_ORDER, "the features were added in the recorded order: %s" % [order])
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
