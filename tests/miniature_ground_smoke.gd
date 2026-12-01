# tier: map
extends "res://tests/test_support.gd"

# The classes under the miniatures standing on the land (LayoutLand.standing_miniatures(); SettledLand.drawn_classes()).
# The user, 2026-10-11: "Miniatures often have a slight issue with this back terrain flowing into the rooms" (Inside the
# Gate, 13789, in the Dunland village slot A015) and "Same issue with the back texture in the room 13696 or west of it"
# (a pale sheet of land over the water at the Wooden Bridge, 13767, in A018).
#
# Since the height field's step 2b (docs/tasks/archive/height-field/SPEC.md section 2) the heights under a miniature are the
# grid's (the bake levels the footprint, tools/world_bake.py); this test's checks of the stamped heights (no land over a
# standing miniature's level inside its footprint, the land as drawn nowhere over its rooms, the texels round the
# footprints capped, LayoutLand.settled_heights() and edge_caps()) went with the stamping. What stays is the classes:
#
# - The ring round a footprint wanders: points the same distance off a side do not all ease alike.
# - With a map, loaded with its land: no forest or water in a standing miniature's drawn classes unless its own ground
#   is so; A015 (space:mume:10514720, 13789) is laid with FIELD, not its anchor's ford. Prints the census.
# - One ground: every room of a standing miniature on the world's storey 0 is in a cell the land owns, and none but a building lays a
#   plate of its own (one_ground()).
# - Discovery: A015 hidden (none of its rooms entered) shows the baked classes where it alone lays them; shown again, its
#   own (SettledLand.hide(), shown_classes()).
#
#   ./run.sh --headless --script tests/miniature_ground_smoke.gd -- --map=/path/to/arda.xml

const LandSignatures = preload("res://tools/land_signatures.gd")
const MapSource = preload("res://tests/map_source.gd")
const SettledLand = preload("res://src/shared/map/settled_land.gd")

## A room of the space (Inside the Gate), which finds it (space_holding()).
const A015_ROOM: String = "13789"

var failed: bool = false
## The spaces, found by those rooms once the map is loaded.
var a015_id: StringName

func run() -> void:
	wanders()
	ground_by_cell()
	var map_path: String = MapSource.require()
	if map_path.is_empty():
		print("miniature_ground_smoke: no --map, the synthetic checks alone")
		end_test(1 if failed else 0)
		return
	var world: Dictionary = LandSignatures.load_world(map_path, MapSource.layers())
	check(not world.has("error"), "The real map loads: %s" % world.get("error", ""))
	if world.has("error"):
		end_test(1)
		return
	var catalogue: MapCatalogue = world["catalogue"]
	var layout: MapLayout = catalogue.layout
	a015_id = space_holding(layout, A015_ROOM)
	check(layout.has_land(), "The world has its land")
	var land: SettledLand = LayoutLand.settled_land(layout)
	check(land != null, "The layout's land is a SettledLand")
	if land == null:
		end_test(1)
		return
	var classes: Image = land.call("drawn_classes")
	var per: int = int(land.surface.texels)
	var west: int = int(land.surface.west)
	var north: int = int(land.surface.north)
	var side: float = 1.0 / per
	var miniatures: Array[Dictionary] = LayoutLand.standing_miniatures(layout)
	# How many is the map's state (the hand moves places into instances: A018's Wooden Bridge went into the Dunland village, FIX.596):
	# the rule needs some, the count is printed (AGENTS.md Principle 2).
	check(not miniatures.is_empty(), "Miniatures stand on the land: %d" % miniatures.size())
	var wrong: Array[String] = []
	var by_space: Dictionary = {}
	for miniature: Dictionary in miniatures:
		var space: StringName = miniature["space"]
		by_space[space] = miniature
		var rect: Rect2 = miniature["rect"]
		var holes: Array[Rect2] = []
		for member: Variant in layout.space(space).get("members", []):
			if layout.rooms.has(str(member)) and layout.frame_of(str(member)) == MapLayout.WORLD:
				holes.append(layout.rect_of(str(member)))
		var texels: Rect2i = LayoutLand.texels_in(rect, per, west, north, classes.get_width(), classes.get_height())
		var terrain: String = str(miniature["terrain"])
		var forest_ok: bool = terrain in ["FOREST", "BRUSH"]
		var water_ok: bool = terrain in ["WATER", "SHALLOW", "RAPIDS", "UNDERWATER"]
		var bad: bool = false
		for j: int in range(texels.position.y, texels.end.y):
			for i: int in range(texels.position.x, texels.end.x):
				var kind: Color = classes.get_pixel(i, j)
				if (kind.r > 0.5 and not forest_ok) or (kind.b > 0.1 and not water_ok):
					bad = true
		if bad:
			wrong.append("%s (%s)" % [space, terrain])
	print("miniature_ground_smoke: %d miniatures standing on the land; a class not their own %d %s" % [miniatures.size(), wrong.size(), wrong.slice(0, 8)])
	check(wrong.is_empty(), "No forest or water under a standing miniature but its own: %s" % [wrong.slice(0, 8)])
	# A015, Inside the Gate (13789): its own ground, FIELD, not its anchor's ford.
	check(by_space.has(a015_id), "A015 stands on the land")
	if by_space.has(a015_id):
		check(str(by_space[a015_id]["terrain"]) == "FIELD", "A015 is laid with FIELD: %s" % by_space[a015_id]["terrain"])
		check(layout.space_of("13789") == a015_id, "13789 is A015's: %s" % layout.space_of("13789"))
	if by_space.has(a015_id):
		discovery(land, by_space[a015_id], classes)
	one_ground(layout)
	end_test(1 if failed else 0)

## One ground (review 2026-10-18 E1, E3, E4, E10): every room of a miniature standing on the land, on the world's storey 0, stands in a
## cell the land owns (the bake's terrace, tools/surface_bake.py owned_cells()); the land draws its floor (GroundHeight.land_holds()) and
## it lays no plate of its own, unless it is a building, whose floor the land gives way to. So no miniature floor lies over the land at
## the land's own height (the flicker at 4337) or as a raised square with straight sides (113003).
func one_ground(layout: MapLayout) -> void:
	if layout.ground == null or not layout.ground.owns_any():
		print("miniature_ground_smoke: no solved surface loaded, one_ground() not checked")
		return
	var rooms: int = 0
	var unowned: Array[String] = []
	var plated: Array[String] = []
	var lifted: int = 0
	var lifted_wrong: Array[String] = []
	var floating: Array[String] = []
	for space: StringName in SpaceNesting.space_ids(layout):
		if not LayoutLand.miniature_on_land(layout, space):
			continue
		for member: Variant in layout.space(space).get("members", []):
			var id: String = str(member)
			if not layout.rooms.has(id) or not layout.realised(id) or layout.frame_of(id) != MapLayout.WORLD or layout.storey_of(id) != 0:
				continue
			rooms += 1
			var cell: Vector3i = layout.cell_of(id)
			if not layout.ground.owns(Vector2i(cell.x, cell.y)):
				unowned.append(id)
			elif GroundHeight.lifted_off_land(layout, id):
				# A room lifted off the miniature's ground lays its own floor over the land, which runs on under it (MAPEDIT.121-122).
				lifted += 1
				if layout.ground.land_holds(id) or not layout.ground.land_draws(id):
					lifted_wrong.append(id)
			elif not GroundHeight.built_floor(layout, id) and not layout.ground.land_holds(id):
				plated.append(id)
			else:
				# On the miniature's ground: on the land drawn under it (the bake's level, FIX.366; MAPEDIT.120, MAPEDIT.124).
				var middle: Vector2 = layout.rect_of(id).get_center()
				var off: float = layout.ground.room_floor(id) - layout.ground.at(middle.x * Grid.SIZE, -middle.y * Grid.SIZE)
				if absf(off) > 0.25 and not GroundHeight.built_floor(layout, id):
					floating.append("%s %+.2f" % [id, off])
	print(("miniature_ground_smoke: one ground: %d rooms of standing miniatures, %d in cells the land does not own %s, %d open ones with a plate %s, "
		+ "%d lifted off the ground (%d held %s), %d open ones off the land under them %s")
		% [rooms, unowned.size(), unowned.slice(0, 8), plated.size(), plated.slice(0, 8), lifted, lifted_wrong.size(), lifted_wrong.slice(0, 8),
			floating.size(), floating.slice(0, 8)])
	check(rooms > 0, "Rooms of standing miniatures on the world's storey 0: %d" % rooms)
	check(unowned.is_empty(), "Every room of a standing miniature is in a cell the land owns: %s" % [unowned.slice(0, 8)])
	check(plated.is_empty(), "No open room of a standing miniature on its ground lays a plate over the land: %s" % [plated.slice(0, 8)])
	check(lifted_wrong.is_empty(), "Every lifted room lays its own floor, the land running on under it: %s" % [lifted_wrong.slice(0, 8)])

## Discovery: A015 hidden (none of its rooms entered) shows the bake's classes over its footprint and ring; shown again,
## its own (SettledLand.hide(), shown_classes()).
func discovery(land: SettledLand, a015: Dictionary, classes: Image) -> void:
	var surface: Object = land.get("surface")
	var baked: Image = surface.get("classes")
	var per: int = int(land.surface.texels)
	var box: Rect2i = LayoutLand.texels_in((a015["rect"] as Rect2).grow(LayoutLand.MINIATURE_CLASS_RING + LayoutLand.MINIATURE_WANDER),
		per, int(land.surface.west), int(land.surface.north), classes.get_width(), classes.get_height())
	var hiding: Dictionary[StringName, bool] = {a015_id: true}
	check(bool(land.call("hide", hiding)), "Hiding A015 changes the land shown")
	var shown_classes: Image = land.call("shown_classes")
	var class_off: int = 0
	for j: int in range(box.position.y, box.end.y):
		for i: int in range(box.position.x, box.end.x):
			var entries: Array = (land.get("_class_feet") as Dictionary).get(j * classes.get_width() + i, [])
			if entries.size() == 1 and land.call("footprints")[int(entries[0][0])]["space"] == a015_id \
					and not shown_classes.get_pixel(i, j).is_equal_approx(baked.get_pixel(i, j)):
				class_off += 1
	check(class_off == 0, "Undiscovered, the classes only A015 lays are the baked ones: %d differ" % class_off)
	var none: Dictionary[StringName, bool] = {}
	check(bool(land.call("hide", none)), "Showing A015 again changes the land shown")
	shown_classes = land.call("shown_classes")
	var off_drawn: int = 0
	for j: int in range(box.position.y, box.end.y):
		for i: int in range(box.position.x, box.end.x):
			if not shown_classes.get_pixel(i, j).is_equal_approx(classes.get_pixel(i, j)):
				off_drawn += 1
	check(off_drawn == 0, "Discovered, A015 shows its own ground: %d texels differ" % off_drawn)

## The ring's outer line wanders: at a fixed distance off a side, the share differs along it.
## FIX.662 (FEAT.216 point 2): a miniature's own ground is laid per cell, in the cells its rooms take on any storey
## (LayoutLand.cells_taken(), ground_cells()'s rule), never over its bounding box. An L-shaped house of three rooms in a box of
## 2 x 2 cells, a cellar under one of them and the fourth cell empty: the ground keeps the three, never the empty corner; a room
## of half a cell takes the cell it lies in, and one across a cell line both.
func ground_by_cell() -> void:
	var box: Array[Vector3i] = [Vector3i(10, 10, 0), Vector3i(11, 10, 0), Vector3i(10, 11, 0), Vector3i(11, 11, 0)]
	var rooms: Array[Rect2] = [Rect2(9.5, 9.5, 1.0, 1.0), Rect2(10.5, 9.5, 1.0, 1.0), Rect2(9.5, 10.5, 1.0, 1.0)]
	var cellar := Rect2(9.5, 9.5, 1.0, 1.0)
	var with_cellar: Array[Rect2] = rooms.duplicate()
	with_cellar.append(cellar)
	var kept: Array[Vector3i] = LayoutLand.cells_taken(box, with_cellar)
	check(kept == [Vector3i(10, 10, 0), Vector3i(11, 10, 0), Vector3i(10, 11, 0)], "An L-shaped house lays its ground in its three rooms' cells: %s" % [kept])
	check(not Vector3i(11, 11, 0) in kept, "The empty corner is the land's, no slab")
	check(LayoutLand.cells_taken(box, [cellar]) == [Vector3i(10, 10, 0)], "A cellar takes the cell of the room over it")
	check(LayoutLand.cells_taken(box, [Rect2(10.6, 10.6, 0.5, 0.5)]) == [Vector3i(11, 11, 0)], "A small room takes the cell it lies in")
	check(LayoutLand.cells_taken(box, [Rect2(10.25, 9.5, 0.5, 1.0)]) == [Vector3i(10, 10, 0), Vector3i(11, 10, 0)], "A room across a cell line takes both")

func wanders() -> void:
	var rect := Rect2(0.0, 0.0, 2.0, 1.0)
	var shares: Array[float] = []
	for k: int in range(16):
		shares.append(LayoutLand.miniature_share(rect, Vector2(k * 0.125, -0.5), LayoutLand.MINIATURE_CLASS_RING))
	check(shares.max() - shares.min() > 0.05, "The ring's line wanders along a side: %s" % [shares])
	check(LayoutLand.miniature_share(rect, Vector2(1.0, 0.5), LayoutLand.MINIATURE_CLASS_RING) == 0.0, "Inside the footprint the share is 0")
	check(LayoutLand.miniature_share(rect, Vector2(1.0, -1.5 - LayoutLand.MINIATURE_WANDER), LayoutLand.MINIATURE_CLASS_RING) == 1.0,
		"Past the ring the share is 1")
	check(SettledLand.ground_class("FOREST").r == 1.0 and SettledLand.ground_class("FIELD") == Color(0, 0, 0, 0),
		"A forest's footprint is wood, a field's nothing")
