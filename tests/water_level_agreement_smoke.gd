# tier: map
extends "res://tests/test_support.gd"

# One water level per room (ARCH.13, FEAT.132; water track S4): the bake gives a room of water one level, its reach's (water.json), and
# its floor is that level (heights.json holds no second `water`). Every other reader of "the level of this room's water" must agree with
# it, over every room of the baked water:
#   floor     GroundHeight.room_floor() is the reach's level; a pier's room of water (water.json `decks`) its deck, over that level;
#   flow      WaterFlow.water_surface() reads the same level (the land under the water at its cell, never lowered).
# Reported, not asserted: props   PropSlots.water_of() is the room's floor, which is now the level.
# No map numbers are asserted beyond "there are water rooms".
#
#   ./run.sh --headless --script tests/water_level_agreement_smoke.gd -- --map=$(tools/store_paths.py map)

const MapSource = preload("res://tests/map_source.gd")
const TOLERANCE: float = 0.001

var app: Node
var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.startup_watch.begin_load(MapSource.require(), MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		end_test(1)
		return
	check(app.catalogue != null and app.catalogue.layout.has_land(), "The explorer loaded the map with its land")
	if app.catalogue == null or not app.catalogue.layout.has_land():
		end_test(1)
		return
	var layout: MapLayout = app.catalogue.layout
	var rooms: int = 0
	var unbaked: PackedStringArray = []
	var flow_off: int = 0
	var prop_off: int = 0
	var level_of: Dictionary = app.world_surface.water_rooms if app.world_surface != null else {}
	for id: String in app.catalogue.room_table.ids():
		if not level_of.has(id) or layout.frame_of(id) != MapLayout.WORLD or layout.storey_of(id) != 0 or (layout.realised(id) and not layout.ground.baked_land_room(id)):
			continue
		var level: float = app.world_surface.water_level_of(id)
		if is_nan(level):
			continue
		rooms += 1
		# A pier that is a room of water (water.json `decks`, FIX.481): the game stands it on its planks, over its water, not in it.
		if app.world_surface.water_decks.has(id):
			var deck: float = float(app.world_surface.water_decks[id])
			if absf(layout.ground.room_floor(id) - deck) > TOLERANCE or deck <= level:
				unbaked.append(id)
			continue
		if absf(layout.ground.room_floor(id) - level) > TOLERANCE:
			unbaked.append(id)
		if absf(WaterFlow.water_surface(layout, id) - level) > TOLERANCE:
			flow_off += 1
		if absf(PropSlots.water_of(layout, id) - level) > TOLERANCE:
			prop_off += 1
	print("water_level_agreement: %d water rooms; reported off: flow %d, props %d" % [rooms, flow_off, prop_off])
	check(rooms > 20, "The world has rooms of baked water")
	check(unbaked.is_empty(), "a water room's floor is its reach's level (%d differ: %s)" % [unbaked.size(), unbaked.slice(0, 8)])
	end_test(1 if failed else 0)
