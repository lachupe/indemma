# tier: map
extends "res://tests/test_support.gd"

# The river run under a bridge, played (MapLayout.place_under_bridges()), at the Nen-i-Sul bridge: Under the
# Nen-i-Sul Bridge (5375, WATER) stands in the cell of the Bridge over the Nen-i-Sul (5012), the deck two units
# over it. The user, there: "rendering char under the bridge is strange, he is barely visible", and "when coming
# up from under the bridge, the char is somehow under the bridge still".
#
#   - While the player is in the river the deck is seen through at WallFade.DECK_OPACITY and casts no shadow;
#     off it, it is solid again and casts its shadows as before.
#   - A swimmer under the deck floats ("float", MapExplorer.room_water()), lifted no higher and sunk no deeper than
#     in open water (EntityView.SWIM_DEPTH; FIX.228).
#   - Up the way out of the river the player stands on the deck, within 0.1 of its height, not in the water
#     under it (app.window.shaped.surface_at(), which picks the deck or the water by the height asked from); walked
#     onto the bridge from the road either side, the figure never dips to the water in the bridge's cell; and
#     down again it is in the river.
#
#   ./run.sh --headless --script tests/under_bridge_smoke.gd -- --map=/path/to/adra.xml
#
# On a map without these rooms it says so and passes.
#
# First, on made-up rooms (no map), the A-bridge-B case of the path rules (package P6, docs/current/ground-and-ways.md, "Trodden paths"): water
# A, a dry bridge with no river room under it, water B two cells on, an UNDER path. With MapLayout.paths_drawn on, the
# bridge's cell reads as the river's (LayoutLand.facing_in()), A's and B's channels run on into it (course_sides() 1.0
# towards it), the banks either side still meet the deck, and the bridge's own water is the river's channel at the
# river's level; off, all as before: the deck in its cell and a flat square sheet.

const MapSource = preload("res://tests/map_source.gd")
const LayoutOrder = preload("res://tests/layout_order_smoke.gd")
const RIVER: String = "5375"
const BRIDGE: String = "5012"
const WEST: String = "4995"
const EAST: String = "5024"

var failed: bool = false
var app: Node3D

func _initialize() -> void: call_deferred("run")

func settle_scene() -> void:
	await await_frames_until(func() -> bool: return app.window.drawn_whole())
	for frame: int in range(5):
		await process_frame

## Waits for the player's figure to stop, and returns the lowest height it walked at inside the bridge's square.
func walk_low() -> float:
	var centre: Vector3 = app.window.center(BRIDGE)
	var lowest: float = INF
	for frame: int in range(600):
		var at: Vector3 = app.actor.position
		if absf(at.x - centre.x) <= 7.5 and absf(at.z - centre.z) <= 7.5:
			lowest = minf(lowest, at.y)
		if app.actor.motion == null or not app.actor.motion.is_running():
			break
		await process_frame
	return lowest

## The deck's pieces: what update_bridge() fades, drawn through the palette or a plain material. Not its abutments,
## which stand beside the river and stay solid (BridgeAbutment).
func deck_pieces() -> Array[MeshInstance3D]:
	var found: Array[MeshInstance3D] = []
	var view: MapRoomView = app.window.views.get(BRIDGE, null)
	if view == null:
		return found
	for child: Node in view.find_children("*", "MeshInstance3D", true, false):
		if child.name != BridgeAbutment.NODE_NAME:
			found.append(child as MeshInstance3D)
	return found

## How see-through a faded piece is drawn: its palette twin's opacity, or a plain material's alpha.
static func opacity_of(piece: MeshInstance3D) -> float:
	var material: Material = piece.material_override
	for index: int in range(piece.get_surface_override_material_count()):
		if material == null:
			material = piece.get_surface_override_material(index)
	if material is ShaderMaterial:
		return float((material as ShaderMaterial).get_shader_parameter("opacity"))
	if material is BaseMaterial3D:
		return (material as BaseMaterial3D).albedo_color.a
	return 1.0

## The way between the river and the bridge: the stairs the words put "On the east bank of the river ... leading up
## to a side of the bridge" stand beside the deck on the east bank, not through it; its head on the deck is drawn in
## the cell, over the flight going down beside the deck, not out over the bank. A way down whose words name no hatch
## (On the Mighty Tree Bridge, 116166, to the Washed-Out River Crossing, 12034) is a ladder beside its deck, and a bank of
## scenery words (The Last Bridge, 5549: "On the eastern side of the river, the decaying remains of a small cluster
## of buildings") names no bank for its way.
func ways_checks() -> void:
	var layout: MapLayout = app.layout
	var catalogue: MapCatalogue = app.catalogue
	check(LayoutLand.bank_side(layout, RIVER) == 2, "The flight up from under the Nen-i-Sul bridge stands on the east bank: side %d" % LayoutLand.bank_side(layout, RIVER))
	var down: Dictionary = RoomLayout.placed_ways(catalogue, app.overlay, BRIDGE, []).get("down", {})
	var up: Dictionary = RoomLayout.placed_ways(catalogue, app.overlay, RIVER, []).get("up", {})
	check(str(down.get("way", "")) == "stairs" and bool(down.get("beside_deck", false)) and not bool(down.get("beneath", true))
		and int(down.get("border", -1)) == 2 and bool(up.get("beside_deck", false)),
		"Its stairs stand beside the deck, both ends: %s" % [down])
	var rect: Rect2 = RoomLayout.stairwell_rect("down", down)
	var half: float = ObjectBridges.DECK_WIDTH / 2.0
	check(rect.position.x >= 0.0 and rect.end.x <= 8.01 and (rect.position.y >= half - 0.01 or rect.end.y <= -half + 0.01)
		and absf(rect.position.y) <= 8.01 and absf(rect.end.y) <= 8.01,
		"between the deck's edge and the side of the cell, in the east half: %s" % rect)
	var mesher := RoomWaysBuilder.Mesher.new(false, Vector2.ZERO)
	var size: Vector2 = WayShape.size_of(down)
	RoomWaysBuilder.shape(mesher, "stairs", "down", size, "stone", "earth", false, down)
	var head: ArrayMesh = mesher.plain_mesh()
	var box: AABB = head.get_aabb() if head != null else AABB()
	# Adapted (step 2b): the head stood "inside the flight's width, down it, and deeper than 2 under the deck". The depth
	# (box.position.y < -2.0) was the deck's clearance over the river, which the old solver raised; the world is the
	# grid's since step 2b and the clearance is the bake's (step 3/4), so only the width and the run are held here.
	check(head != null and box.end.z <= size.y / 2.0 + 0.05 and box.position.z < -size.y / 2.0 + 1.0
		and absf(box.position.x) <= size.x / 2.0 + 0.05,
		"Its head's posts and rails stay inside the flight's width and run down it, not out past its back: %s" % box)
	if catalogue.rooms.has("116166") and catalogue.rooms.has("12034"):
		var drop: Dictionary = RoomLayout.placed_ways(catalogue, app.overlay, "116166", []).get("down", {})
		# FEAT.272 S4 (ADR 0228): through the deck only where the words name a hatch or a hole; else a ladder beside the deck.
		check(not drop.is_empty() and bool(drop.get("beside_deck", false)) and not bool(drop.get("beneath", true))
			and str((drop.get("support", {}) as Dictionary).get("kind", "")) == "deck",
			"A way down from a bridge whose words name no hatch is a ladder beside the deck: %s" % [drop])
	if catalogue.rooms.has("5549") and LayoutLand.under_bridge(layout, "5774") == "5549":
		check(LayoutLand.bank_side(layout, "5774") == 0, "Scenery words name no bank: The Last Bridge's way stands on side %d" % LayoutLand.bank_side(layout, "5774"))

## A covered bridge's roof (ObjectBridges.build_bridge_cover()) comes off while the character is on the deck, from
## above, and is back once they are off it, and stays on overhead in first person (WallFade.update_cover()): the
## Covered Bridge over a Confluence (117014) and the road north of it.
func covered_checks() -> void:
	var covered: String = "117014"
	if not app.catalogue.rooms.has(covered):
		print("under_bridge: no Covered Bridge over a Confluence on this map; its roof not checked")
		return
	var off: String = ""
	for other: String in ExitRule.of_room(app.catalogue.rooms, covered, "north") + ExitRule.of_room(app.catalogue.rooms, covered, "south"):
		off = other
	app.navigator.confirm_room(covered, true)
	await settle_scene()
	var view: MapRoomView = app.window.views.get(covered, null)
	var roof: Node3D = view.find_child(ObjectBridges.COVER_NODE, true, false) as Node3D if view != null else null
	check(roof != null, "The Covered Bridge over a Confluence has a roof")
	if roof == null:
		return
	check(not roof.visible, "and it is off while the character is on the deck")
	app.camera_controller.set_first_person(true)
	await settle_scene()
	check(roof.visible, "but overhead in first person")
	app.camera_controller.set_first_person(false)
	await settle_scene()
	check(not roof.visible, "and off again from above")
	if not off.is_empty():
		app.navigator.confirm_room(off, true)
		await settle_scene()
		check(is_instance_valid(roof) and roof.visible, "Off the bridge, on %s, the roof is back" % off)

## The bridge's own water, built as the view draws it: [the sheet's height under the deck, its `course`, its nine grounds].
func bridge_water(map: MapCatalogue, overlay: MapOverlay, id: String) -> Array:
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(map, overlay, id)
	var sheet: float = NAN
	var course: Variant = null
	var surface: MeshInstance3D = view.get_node_or_null("Ground/TerrainSurface")
	if surface != null and surface.mesh != null:
		sheet = -INF
		for point: Vector3 in surface.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			sheet = maxf(sheet, point.y + surface.position.y)
		course = (surface.material_override as ShaderMaterial).get_shader_parameter("course")
	var result: Array = [sheet, course, view.ground_across, view.bridge]
	view.free()
	return result

func made_up_under() -> void:
	var map := MapCatalogue.new()
	# The river runs west to east: water at x -1 .. 3 but the bridge at 1; fields north and south, the bridge's banks.
	LayoutOrder.add_room(map, "9", Vector3i(-1, 0, 0), "WATER", {"east": "10"})
	LayoutOrder.add_room(map, "10", Vector3i(0, 0, 0), "WATER", {"west": "9", "east": "12"})
	LayoutOrder.add_room(map, "11", Vector3i(1, 0, 0), "ROAD", {"north": "13", "south": "14"}, {}, "A Bridge")
	LayoutOrder.add_room(map, "12", Vector3i(2, 0, 0), "WATER", {"west": "10", "east": "19"})
	LayoutOrder.add_room(map, "19", Vector3i(3, 0, 0), "WATER", {"west": "12"})
	LayoutOrder.add_room(map, "13", Vector3i(1, 1, 0), "ROAD", {"south": "11"})
	LayoutOrder.add_room(map, "14", Vector3i(1, -1, 0), "ROAD", {"north": "11"})
	var k: int = 20
	for x: int in [-1, 0, 2, 3]:
		for y: int in [1, -1]:
			LayoutOrder.add_room(map, str(k), Vector3i(x, y, 0), "FIELD")
			k += 1
	var overlay: MapOverlay = LayoutOrder.empty_overlay()
	overlay.data["rooms"]["11"] = {"props": ["bridge"]}
	var layout: MapLayout = map.layout
	LayoutLand.set_land(layout, func(_x: int, _y: int) -> float: return 0.0)
	LayoutSpaces.apply_spaces(layout, {}, null, {})
	PathRules.find_all(layout, map, overlay, null)
	var record: PathRecord = layout.path_of("10", "east")
	check(record != null and record.kind == PathRecord.UNDER and record.pivot == "11", "A east to B is an UNDER path under the bridge: %s" % record)
	check(LayoutLand.river_under(layout, "11").is_empty(), "No river room is placed under the bridge")
	var bridge_cell: Array = layout.rooms_at(MapLayout.WORLD, layout.cell_of("11"))
	# Off: as before.
	layout.paths_drawn = false
	check(LayoutLand.waters_under(layout, "11").is_empty(), "Off, the bridge is registered for nobody")
	check(LayoutLand.facing_in(layout, "", bridge_cell) == "11", "Off, the bridge's cell is the bridge's ground")
	var a_off: Vector4 = MapTerrain.course_sides(map, overlay, "10")
	check(a_off[2] != 1.0, "Off, A's channel does not run on into the bridge's cell: %s" % a_off)
	var off: Array = bridge_water(map, overlay, "11")
	var beside: float = MapTerrain.water_beside(map, "11") - layout.ground.room_floor("11")
	var expected: float = minf(beside, -MapTerrain.BRIDGE_SHEET)
	check(off[3] and is_equal_approx(float(off[0]), expected) and (off[1] == null or off[1] == Vector4.ZERO) and (off[2] as PackedColorArray).is_empty(),
		"Off, the bridge lays a flat square sheet at %.2f with no course: %s" % [expected, off])
	# On: the channel runs through.
	layout.paths_drawn = true
	check(LayoutLand.waters_under(layout, "11") == ["10", "12"], "On, the bridge is registered over A and B: %s" % [LayoutLand.waters_under(layout, "11")])
	check(LayoutLand.facing_in(layout, "", bridge_cell) == "10", "On, the bridge's cell is the river's ground")
	check(LayoutLand.facing_in(layout, "10", bridge_cell) == "12" and LayoutLand.facing_in(layout, "12", bridge_cell) == "10",
		"On, A meets B in the bridge's cell and B meets A")
	check(LayoutLand.facing_in(layout, "13", bridge_cell) == "11" and LayoutLand.facing_in(layout, "14", bridge_cell) == "11",
		"On, the deck's road banks still meet the deck")
	check(GroundEdges.cell_room(layout, "10", 1, 0) == "10", "On, A's ground east is the river's: '%s'" % GroundEdges.cell_room(layout, "10", 1, 0))
	var a_on: Vector4 = MapTerrain.course_sides(map, overlay, "10")
	var b_on: Vector4 = MapTerrain.course_sides(map, overlay, "12")
	check(a_on[2] == 1.0 and b_on[0] == 1.0, "On, A's and B's channels open towards the bridge's cell: %s %s" % [a_on, b_on])
	var on: Array = bridge_water(map, overlay, "11")
	var grounds: PackedColorArray = on[2]
	check(on[3] and is_equal_approx(float(on[0]), expected), "On, the bridge's water lies at the river's level, %.2f: %.2f" % [expected, float(on[0])])
	check(on[1] is Vector4 and (on[1] as Vector4)[0] == 1.0 and (on[1] as Vector4)[2] == 1.0 and (on[1] as Vector4)[1] == 0.0,
		"On, it is the river's channel from A to B: %s" % [on[1]])
	check(grounds.size() == 9 and int(grounds[4].a + 0.5) - 1 in GroundEdges.WATER_TYPES, "On, its own ground is the river's: %s" % [grounds])
	print("under_bridge: made-up A-bridge-B: off sheet %.2f, on sheet %.2f course %s" % [float(off[0]), float(on[0]), on[1]])

func run() -> void:
	made_up_under()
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
	check(app.catalogue != null, "The map loads")
	if app.catalogue == null:
		end_test(1)
		return
	var layout: MapLayout = app.layout
	for id: String in [RIVER, BRIDGE, WEST, EAST]:
		if not app.catalogue.rooms.has(id):
			print("under_bridge: the Nen-i-Sul bridge is not on this map; not checked")
			end_test(0)
			return
	check(LayoutLand.under_bridge(layout, RIVER) == BRIDGE and layout.cell_of(RIVER) == layout.cell_of(BRIDGE),
		"Under the Nen-i-Sul Bridge stands in the bridge's cell, under it")
	var there: Array = layout.rooms_at(MapLayout.WORLD, layout.cell_of(BRIDGE))
	check(LayoutLand.facing_in(layout, "5002", there) == RIVER and LayoutLand.facing_in(layout, "4989", there) == RIVER and LayoutLand.facing_in(layout, "", there) == RIVER,
		"The water on the river's course either side, and the cell's own ground, are the river's")
	check(LayoutLand.facing_in(layout, WEST, there) == BRIDGE and LayoutLand.facing_in(layout, EAST, there) == BRIDGE, "and the road either side meets the deck")
	var deck: float = layout.ground.room_floor(BRIDGE)
	var water: float = layout.ground.room_floor(RIVER)
	# Cut (step 2b): "the deck stands BRIDGE_CLEARANCE over the river". It was the old solver's raise of the deck; a bridge
	# stands at the land of its cell now (no deck, dip or arch in the client) and the clearance is the bake's (step 3/4).
	print("under_bridge: the deck stands %.2f over the river" % (deck - water))
	ways_checks()

	# In the river under the deck.
	app.navigator.confirm_room(RIVER, true)
	await settle_scene()
	var centre: Vector3 = app.window.center(BRIDGE)
	check(absf(centre.y - deck) < 0.01 and absf(app.window.center(RIVER).y - water) < 0.01, "The deck and the river are drawn at their floors")
	var view: MapRoomView = app.window.views.get(BRIDGE, null)
	check(view != null and view.bridge, "The bridge is built, as a bridge")
	# Its parapet is open over the landing of the flight beside it, on the deck's edge on the landing's side.
	var decks: Array[Node] = view.find_children("*", "Node3D", true, false) if view != null else []
	var openings: Array[Vector3] = []
	for piece: Node in decks:
		if piece is RoomObjectView and (piece as RoomObjectView).shape_kind == "bridge":
			openings.assign((piece as RoomObjectView).openings)
	check(openings.size() == 1 and absf(openings[0].y - openings[0].x) < 3.0 and maxf(absf(openings[0].x), absf(openings[0].y)) > 6.0,
		"The deck's parapet is left open by the landing of the flight beside it, near the deck's end: %s" % [openings])
	check(view != null and bool(view.get_meta("deck_faded", false)), "Under it, its deck is seen through")
	var faded: int = 0
	var shadows: int = 0
	var opaque: int = 0
	for piece: MeshInstance3D in deck_pieces():
		if piece.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and piece.visible:
			shadows += 1
		if not piece.has_meta("solid_materials"):
			continue
		faded += 1
		if absf(opacity_of(piece) - WallFade.DECK_OPACITY) > 0.001:
			opaque += 1
	check(faded > 0, "Its pieces are faded: %d" % faded)
	check(opaque == 0, "all at the deck's opacity, %.2f: %d are not" % [WallFade.DECK_OPACITY, opaque])
	check(shadows == 0, "and nothing of it casts a shadow on the water or the swimmer: %d pieces do" % shadows)
	var abutments := view.get_node_or_null("Ground/" + BridgeAbutment.NODE_NAME) if view != null else null
	# Cut (step 2b): "its abutments, beside the swimmer, stay solid". The abutments close the banks' drop to the river at the
	# deck's ends; with the deck at the land of its cell there is no drop and none is built. The arch and its ends are the
	# bake's (step 3/4, tests/bridge_arch_smoke.gd).
	print("under_bridge: abutments %s" % ("built" if abutments != null else "not built"))
	# The swimmer under the deck.
	check(app.walker.room_water(RIVER) == "float" and app.actor.water == "float", "A swimmer under the deck floats: '%s'" % app.actor.water)
	check(app.walker.room_water("4989") == "swim", "and swims in the open river beside it")
	await create_timer(EntityView.FLOAT_SECONDS + 0.3).timeout
	var held: float = float(EntityView.SWIM_DEPTH["float_idle"]) * app.actor._height
	if app.actor.swims():
		check(absf(app.actor.float_offset - held) < 0.02,
			"treads water at the float's depth, %+.2f: %+.2f" % [held, app.actor.float_offset])
	else:
		print("under_bridge: the figure has no swimming clips here; its depth is not checked")
	# FIX.228: the swim clips float the drawn body at the surface, so a floater is neither sunk further than a swimmer in
	# the open river (it was "barely visible") nor lifted higher towards the deck.
	check(float(EntityView.SWIM_DEPTH["float_idle"]) <= float(EntityView.SWIM_DEPTH["swim_idle"]) + 0.001
		and float(EntityView.SWIM_DEPTH["float"]) >= float(EntityView.SWIM_DEPTH["swim"]) - 0.001
		and float(EntityView.SWIM_DEPTH["float"]) <= 0.001,
		"A floater is lifted no higher and sunk no deeper than a swimmer, idle and moving")
	# The ground under a point of the cell: the deck from the deck's height, the water from the river's.
	var middle := Vector3(centre.x, deck, centre.z)
	check(absf(app.window.shaped.surface_at(middle, deck) - deck) < 0.05, "From the deck the ground there is the deck")
	middle.y = water
	check(absf(app.window.shaped.surface_at(middle, water) - water) < 0.3, "and from the water, the river's floor")

	# Up the way out of the river, onto the deck.
	app.navigator.confirm_room(BRIDGE)
	await walk_low()
	await create_timer(0.3).timeout
	check(absf(app.actor.position.y - deck) < 0.1,
		"Come up from the river the player stands on the deck: %.2f against the deck's %.2f" % [app.actor.position.y, deck])
	check(absf(app.walker.stair_point(BRIDGE, "down").y - deck) < 0.1, "The way down leaves the deck at the deck's height")
	check(app.actor.water == "", "and is out of the water")
	await settle_scene()
	var restored: bool = view != null and is_instance_valid(view) and not bool(view.get_meta("deck_faded", false))
	var kept: int = 0
	var casting: int = 0
	for piece: MeshInstance3D in deck_pieces():
		if piece.has_meta("solid_materials") or piece.has_meta("solid_shadow"):
			kept += 1
		if piece.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			casting += 1
	check(restored and kept == 0, "On the deck it is solid again: %d pieces still faded" % kept)
	check(casting > 0, "and casts its shadows again")

	# Along the road, off the bridge and back onto it, from either side.
	for side: String in [WEST, EAST]:
		app.navigator.confirm_room(side)
		await walk_low()
		await create_timer(0.2).timeout
		app.navigator.confirm_room(BRIDGE)
		var lowest: float = await walk_low()
		check(lowest >= minf(deck, layout.ground.room_floor(side)) - 0.1,
			"Walked onto the bridge from %s, the figure stays on the deck in its cell: lowest %.2f, deck %.2f" % [side, lowest, deck])
		check(absf(app.actor.position.y - deck) < 0.1, "and stops on it: %.2f" % app.actor.position.y)

	# And down again, into the river.
	app.navigator.confirm_room(RIVER)
	await walk_low()
	await create_timer(0.5).timeout
	# The way's foot in the river room: since FIX.295 a room of water's stand is a rounded, wandering shape inside its box (the user at
	# 110836: "some squares"), and the way down off the deck lands 5.5 units off 5375's middle, on its bank 0.36 over the water in the
	# trial of 2026-10-26 (main's square box had water there). The figure stands on what is there: the water's sheet, or the bank.
	var river_view: Node = app.window.views.get(RIVER)
	var foot: Vector3 = river_view.to_local(app.actor.position) if river_view != null else Vector3.ZERO
	var stood: float = maxf(GroundHeight.in_room(river_view, foot), GroundHeight.swum_level(river_view, foot)) if river_view != null else NAN
	var stood_y: float = river_view.to_global(Vector3(foot.x, stood, foot.z)).y if river_view != null else NAN
	var off: Vector3 = app.actor.position - app.window.center(RIVER)
	check(absf(off.x) <= Grid.SIZE * 0.5 and absf(off.z) <= Grid.SIZE * 0.5, "Down again the player is under the bridge, in its cell: %s" % off)
	check(app.actor.position.y >= water - 0.1 and absf(app.actor.position.y - stood_y) < 0.1,
		"and stands on the river's water or its bank there: %.2f against %.2f (the water %.2f)" % [app.actor.position.y, stood_y, water])
	# Cut (step 2b): "floating under the deck" after the walk down. A floater is the swimmer under a deck standing clear
	# over the river (room_water() == "float" is still held above); with the deck at the land of its cell there is no
	# water under it to float in on today's data. The deck over the river returns with the bake (step 3/4).
	print("under_bridge: down again the actor is '%s'" % app.actor.water)
	check(view != null and is_instance_valid(view) and bool(view.get_meta("deck_faded", false)), "and the deck is seen through again")
	# Its abutments (BridgeAbutment): at the deck's ends the banks' ground dropped straight to the river, a bare face
	# (the user's bridge survey, 2026-09-30); a wall of masonry stands in front of each drop, from under the deck down
	# past the river's floor.
	# Cut (step 2b): "the Nen-i-Sul bridge stands on abutments, from under the deck down past the river's floor, at both
	# ends, within the deck's width". No drop at the deck's ends means no abutment (see above); the bake brings the
	# deck's height and the banks' bands in step 3/4.
	await covered_checks()
	print("PASS: under the Nen-i-Sul bridge: the deck seen through without shadows, the swimmer floating, the way up onto the deck and the road across it" if not failed else "FAIL: under the bridge")
	end_test(1 if failed else 0)
