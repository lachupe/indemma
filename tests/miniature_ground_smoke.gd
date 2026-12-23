# tier: map
# world: readonly
extends "res://tests/test_support.gd"


const MapSource = preload("res://tests/map_source.gd")

const A015_ROOM: String = "13789"
const OPEN_ROOM: String = "15599"
const CAVE_ROOM: String = "12916"

var failed: bool = false
var a015_id: StringName

## A room being built on the opened map (a finished one has let its catalogue go) asks the land for its rock (LandRock.under()), and a cave does not.
func rooms_take_the_lands_rock(world: BakedMapLoad.Loaded) -> void:
	for id: String in [OPEN_ROOM, CAVE_ROOM]:
		var view := MapRoomView.new()
		root.add_child(view)
		view.begin_build(world.catalogue, world.overlay, id)
		check(view.in_rock() == (id == CAVE_ROOM), "%s is the kind of room this check wants" % id)
		check((LandRock.under(view).a > 0.0) == (id == OPEN_ROOM), "%s takes the land's rock only under the sky: %s" % [id, LandRock.under(view)])
		view.free()

func run() -> void:
	wanders()
	ground_by_cell()
	var map_path: String = MapSource.require()
	if map_path.is_empty():
		print("miniature_ground_smoke: no --map, the synthetic checks alone")
		end_test(1 if failed else 0)
		return
	var world: BakedMapLoad.Loaded = open_baked_map(map_path)
	if not world.error.is_empty():
		end_test(1)
		return
	var catalogue: MapCatalogue = world.catalogue
	var layout: MapLayout = catalogue.layout
	a015_id = space_holding(layout, A015_ROOM)
	check(layout.has_land(), "The world has its land")
	rooms_take_the_lands_rock(world)
	var land: SettledLand = SettledLand.of(layout)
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
	check(not miniatures.is_empty(), "Miniatures stand on the land: %d" % miniatures.size())
	var wrong: Array[String] = []
	var by_space: Dictionary = {}
	for miniature: Dictionary in miniatures:
		var space: StringName = miniature["space"]
		by_space[space] = miniature
		var rect: Rect2 = miniature["rect"]
		var holes: Array[Rect2] = []
		for member: Variant in layout.space(space).get("members", []):
			if layout.room_table.has(str(member)) and layout.frame_of(str(member)) == MapLayout.WORLD:
				holes.append(layout.rect_of(str(member)))
		var texels: Rect2i = SettledLand.texels_in(rect, per, west, north, classes.get_width(), classes.get_height())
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
	check(by_space.has(a015_id), "A015 stands on the land")
	if by_space.has(a015_id):
		check(str(by_space[a015_id]["terrain"]) == "FIELD", "A015 is laid with FIELD: %s" % by_space[a015_id]["terrain"])
		check(layout.space_of("13789") == a015_id, "13789 is A015's: %s" % layout.space_of("13789"))
	if by_space.has(a015_id):
		discovery(land, by_space[a015_id], classes)
	one_ground(layout)
	end_test(1 if failed else 0)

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
	for space: StringName in SpaceRead.space_ids(layout):
		if not LayoutLand.miniature_on_land(layout, space):
			continue
		for member: Variant in layout.space(space).get("members", []):
			var id: String = str(member)
			if not layout.room_table.has(id) or not layout.realised(id) or layout.frame_of(id) != MapLayout.WORLD or layout.storey_of(id) != 0:
				continue
			rooms += 1
			var cell: Vector3i = layout.cell_of(id)
			if not layout.ground.owns(Vector2i(cell.x, cell.y)):
				unowned.append(id)
			elif GroundHeight.lifted_off_land(layout, id):
				lifted += 1
				if layout.ground.land_holds(id) or not layout.ground.land_draws(id):
					lifted_wrong.append(id)
			elif not GroundHeight.built_floor(layout, id) and not layout.ground.land_holds(id):
				plated.append(id)
			else:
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

func discovery(land: SettledLand, a015: Dictionary, classes: Image) -> void:
	var surface: Object = land.get("surface")
	var baked: Image = surface.get("classes")
	var per: int = int(land.surface.texels)
	var box: Rect2i = SettledLand.texels_in((a015["rect"] as Rect2).grow(SettledLand.MINIATURE_CLASS_RING + SettledLand.MINIATURE_WANDER),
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
		shares.append(SettledLand.miniature_share(rect, Vector2(k * 0.125, -0.5), SettledLand.MINIATURE_CLASS_RING))
	check(shares.max() - shares.min() > 0.05, "The ring's line wanders along a side: %s" % [shares])
	check(SettledLand.miniature_share(rect, Vector2(1.0, 0.5), SettledLand.MINIATURE_CLASS_RING) == 0.0, "Inside the footprint the share is 0")
	check(SettledLand.miniature_share(rect, Vector2(1.0, -1.5 - SettledLand.MINIATURE_WANDER), SettledLand.MINIATURE_CLASS_RING) == 1.0,
		"Past the ring the share is 1")
	check(SettledLand.ground_class("FOREST").r == 1.0 and SettledLand.ground_class("FIELD") == Color(0, 0, 0, 0),
		"A forest's footprint is wood, a field's nothing")
