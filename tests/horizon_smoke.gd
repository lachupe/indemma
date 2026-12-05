# tier: map
extends "res://tests/test_support.gd"

# The horizon, phase 1 (docs/current/water-sky-weather.md, "The horizon"): data/landmarks.json with Ered Luin and Fornost, what a
# viewer sees from where, the shader's arithmetic, and the view built and shown by the explorer.
#
#   ./run.sh --headless --script tests/horizon_smoke.gd -- --map=/path/to/arda.xml
#
# Checked: the file parses; every landmark has provenance and quoted evidence or a hand note;
# every evidence room exists where the file says, holds the quoted sentence, and its stated
# direction agrees with its part within 45 degrees; the selection chooses Fornost's walls, city
# and keep from the Road to Fornost (116640), only the walls from the downs north of the gate
# (116725), nothing from inside Fornost or underground, and Ered Luin from 238, 586, 741 and 383;
# cells inside the window collapse; a fade of 0 leaves no height; nothing rises inside 200 units;
# and Ered Luin's ridge passes its acceptance rule -- every evidence room sees it within 30
# degrees of the stated direction and none stands nearer than 25 rooms.
#
# FIX.22, the land draws the distant map's rooms: in open country (4657) the land draws the rooms of level 0 not
# built in detail in their tiles' colours and roads, gives way only to those built in detail (the detail mask marks
# the character's room and not a room far off), and the tiles of level 0 are left undrawn; on the storey over the
# Mine Entrance (744) the ground floor's tiles are left undrawn and the land draws its rooms; under the rock of the
# dwarves' halls the tiles are drawn again. Natural roads: the offsets the land draws those rooms' roads by are where
# their floors' roads cross into the rooms beside them (MapTerrain.road_leaves()), some off their sides' middles.

const MapSource = preload("res://tests/map_source.gd")
const Landmarks = preload("res://src/runtime/map/horizon_landmarks.gd")
const View = preload("res://src/runtime/world/horizon_view.gd")
const LayoutOrder = preload("res://tests/layout_order_smoke.gd")
const PROVENANCE: Array[String] = ["derived", "described", "described direction, inferred position",
	"inferred (Tolkien)", "placed by hand"]

var failed: bool = false
var app: Node3D

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var data := Landmarks.new()
	check(data.load_file(), "data/landmarks.json parses: %s" % data.error)
	check_entries(data)
	check_arithmetic()
	check_distant_rects()
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	await settle()
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	var catalogue: MapCatalogue = app.catalogue
	var overlay: MapOverlay = app.overlay
	data.resolve(catalogue, overlay)
	check_evidence(data, catalogue)
	check_ridge(data, catalogue)
	check_inferred(data, catalogue)
	check_selection(data, catalogue, overlay)
	await check_view(catalogue)
	await check_land_draws_rooms(catalogue)
	if failed:
		push_error("horizon smoke failed")
		end_test(1)
	else:
		print("horizon smoke ok")
		end_test(0)

## The distant map draws each room as its rectangle (MapLayout.rect_of(), R2c): on a made-up street with a
## room a hand sized 2 by 1, its tile stands at the middle of both its cells, stretched over them, the
## batch's box takes in its far end, and a room of one cell keeps its tile a cell across at its cell. A
## float rectangle's pose (R2a's rect_of()) follows from the same arithmetic.
func check_distant_rects() -> void:
	var map := MapCatalogue.new()
	for x: int in range(4):
		var exits: Dictionary = {}
		if x > 0: exits["west"] = str(x)
		if x < 3: exits["east"] = str(x + 2)
		LayoutOrder.add_room(map, str(x + 1), Vector3i(x, 0, 0), "FIELD", exits)
	# Room 3 sized 2 by 1 over cells 2 and 3; room 4 moved out of cell 3 to (2, 2).
	LayoutSpaces.apply_spaces(map.layout, {}, null, {"3": {"size": {"cells": [2, 1], "grow": "ne"}}, "4": {"at": [2, 2, 0]}})
	var horizon := MapHorizon.new()
	horizon.build_level(map, MapOverlay.new(), "1", Vector3i.ZERO)
	var ok: bool = horizon.indices.has("3") and horizon.indices.has("1")
	check(ok, "R2c: the distant map holds the made-up street's rooms: %s" % [horizon.indices.keys()])
	if ok:
		var sized: Transform3D = horizon.transforms[horizon.indices["3"]]
		var single: Transform3D = horizon.transforms[horizon.indices["1"]]
		check(sized.origin.is_equal_approx(Vector3(2.5 * Grid.SIZE, 0.0, 0.0)) and sized.basis.get_scale().is_equal_approx(Vector3(2.0, 1.0, 1.0)),
			"R2c: the sized room's tile stands over both its cells: %s" % sized)
		check(single.origin.is_zero_approx() and single.basis == Basis.IDENTITY, "R2c: a room of one cell keeps its tile: %s" % single)
		check(horizon.maximum.x >= 3.5 * Grid.SIZE - 0.01 and is_equal_approx(GroundModel.half_extent(sized).x, Grid.SIZE),
			"R2c: and the batch's box takes in its far end: %s" % horizon.maximum)
	horizon.free()

## FIX.22: the land draws the rooms of level 0 that are not built in detail (WorldTerrain.paint_room(), update_detail()),
## and the tiles of level 0 are left undrawn wherever it does (MapHorizon.set_land_over()).
func check_land_draws_rooms(catalogue: MapCatalogue) -> void:
	var terrain: Node3D = app.world_terrain
	var horizon: MapHorizon = app.window.horizon
	var layout: MapLayout = catalogue.layout
	if app.world_surface == null or not app.world_surface.loaded:
		return
	app.navigator.confirm_room("4657", true)
	await settle(4)
	check(terrain.visible and terrain.rooms_drawn and horizon.land_over and horizon.layers == RenderLayers.UNDRAWN_LAYER and horizon.tiles.layers == RenderLayers.UNDRAWN_LAYER,
		"FIX.22: in open country the land draws the rooms of level 0 and their tiles are left undrawn: land %s, rooms %s, over %s, layers %d" % [
			terrain.visible, terrain.rooms_drawn, horizon.land_over, horizon.layers])
	var surface: Object = app.world_surface
	var grounds: Image = terrain.textures.grounds_texture.get_image() if terrain.textures.grounds_texture != null else null
	var roads: Image = terrain.textures.roads_texture.get_image() if terrain.textures.roads_texture != null else null
	check(grounds != null and roads != null and terrain.textures.detail_texture != null, "FIX.22: the land has the rooms' grounds, roads and the detail mask")
	if grounds == null or roads == null or terrain.textures.detail_texture == null:
		return
	# A room far off, one cell, with a road: its colour and its roads as its tile has them.
	var record: Dictionary = horizon.kept_level(0)
	var far: String = ""
	for id: String in horizon.rooms_on(catalogue, 0):
		if app.window.views.has(id) or layout.rect_of(id).size != Vector2.ONE or layout.cell_of(id).distance_to(layout.cell_of("4657")) < 60.0:
			continue
		if (record["roads"] as PackedColorArray)[int(record["indices"][id])] != Color(0, 0, 0, 0):
			far = id
			break
	check(not far.is_empty(), "FIX.22: a room with a road far from 4657 is found")
	if not far.is_empty():
		var cell: Vector3i = layout.cell_of(far)
		var texel := Vector2i(cell.x - surface.west, surface.north - cell.y)
		var tint: Color = (record["colours"] as PackedColorArray)[int(record["indices"][far])]
		var got: Color = grounds.get_pixelv(texel)
		var widths: Color = (record["roads"] as PackedColorArray)[int(record["indices"][far])]
		var road: Color = roads.get_pixelv(texel)
		var kind: int = roundi(got.a * 255.0 / terrain.ROOM_KIND_STEP) - 1
		check(absf(got.r - tint.r) < 0.01 and absf(got.g - tint.g) < 0.01 and absf(got.b - tint.b) < 0.01
			and kind == int(GroundEdges.TYPES.get(catalogue.field(far, "terrain", "FIELD"), 0)),
			"FIX.22: the land draws room %s far off in its tile's colour and kind: %s, tile %s" % [far, got, tint])
		var agree: bool = true
		for side: int in range(4):
			agree = agree and absf(road[side] * 255.0 / terrain.ROAD_STEP - widths[side]) < 0.1
		check(agree, "FIX.22: and its roads as its tile has them: %s, tile %s" % [road, widths])
	check_land_offsets(catalogue, terrain, record)
	# The detail mask: the character's room built in detail, a room far off not in the box.
	# The mask as last handed to the land: a texture's image read back headless is the one it was made with.
	var box: Vector4i = terrain.materials[0].get_shader_parameter("detail_box")
	var detail: Image = Image.create_from_data(box.z, box.w, false, Image.FORMAT_R8, terrain.textures.detail_bytes)
	var here: Vector3i = layout.cell_of("4657")
	var at := Vector2i((here.x - surface.west) * terrain.MASK_TEXELS, (surface.north - here.y) * terrain.MASK_TEXELS) - Vector2i(box.x, box.y)
	# A room whose ground the surface owns gives the land no hole: the land draws its ground (GroundHeight.land_draws(),
	# R2 1cad09b44 and root B of d77c00449). Only the rooms the land does not draw are built in detail over it.
	var surfaced: bool = layout.ground != null and layout.ground.owns_any()
	var inside: bool = at.x >= 0 and at.y >= 0 and at.x < box.z and at.y < box.w
	if surfaced and layout.ground.land_draws("4657"):
		check(inside and detail.get_pixelv(at).r < 0.5,
			"FIX.22: the land draws the character's room, whose ground the surface owns: no hole at texel %s of the box %s" % [at, box])
	else:
		check(inside and detail.get_pixelv(at).r > 0.5,
			"FIX.22: the land gives way to the character's room, built in detail: texel %s of the box %s" % [at, box])
	var marked: int = 0
	for y: int in range(detail.get_height()):
		for x: int in range(detail.get_width()):
			marked += 1 if detail.get_pixel(x, y).r > 0.5 else 0
	var built: int = 0
	var owned: int = 0
	for id: String in app.window.views:
		if layout.frame_of(id) == MapLayout.WORLD and layout.storey_of(id) == 0:
			if surfaced and layout.ground.land_draws(id):
				owned += 1
			else:
				built += 1
	check((marked > 0 or built == 0) and marked <= (built + 64) * terrain.MASK_TEXELS * terrain.MASK_TEXELS,
		"FIX.22: and to no more than the rooms built in detail the land does not draw and the footprints there: %d texels, %d rooms built (%d more the land draws)" % [
			marked, built, owned])
	await check_owned_footprint_no_hole(catalogue)
	# On the storey over the Mine Entrance the ground floor's tiles are left undrawn and the land draws its rooms.
	if catalogue.rooms.has("744") and layout.storey_of("744") > 0:
		app.navigator.confirm_room("744", true)
		await settle(4)
		check(horizon.level > 0 and terrain.rooms_drawn and horizon.ground_below.layers == RenderLayers.UNDRAWN_LAYER and horizon.layers == 1,
			"FIX.22: over the Mine Entrance the land draws the ground floor and its tiles are left undrawn, the storey's drawn: level %d, rooms %s, below %d, storey %d" % [
				horizon.level, terrain.rooms_drawn, horizon.ground_below.layers, horizon.layers])
	# Under the rock there is no land, and the tiles are drawn.
	app.navigator.confirm_room("0", true)
	await settle(4)
	check(not horizon.land_over and horizon.layers == 1 and horizon.tiles.layers == 1,
		"FIX.22: under the rock the tiles are drawn: over %s, layers %d" % [horizon.land_over, horizon.layers])

## A footprint the land owns (GroundEdges.land_owns_foot(): an entrance set between two rooms of the world, its cells theirs) cuts
## no hole in the land: the detail mask leaves its cells to the land, which draws them (MAPEDIT.1117, FIX.566: the sky showed as a
## flat dark square under the portal pieces between 12216 and 12193, 117421 and 117432). Every such footprint over a room the land
## draws, seen from each room of its cells.
func check_owned_footprint_no_hole(catalogue: MapCatalogue) -> void:
	var layout: MapLayout = catalogue.layout
	if layout.ground == null or not layout.ground.owns_any():
		return
	var claims: Dictionary = SpaceNesting.footprints(layout, MapLayout.WORLD)
	var by_space: Dictionary = {}
	for cell: Vector3i in claims:
		if cell.z == 0:
			(by_space.get_or_add(StringName(str(claims[cell])), []) as Array).append(cell)
	var seen: int = 0
	for space: StringName in by_space:
		if not GroundEdges.land_owns_foot(layout, space, by_space[space]):
			continue
		for from: Vector3i in by_space[space]:
			var drawn: Array[String] = []
			for id: String in layout.rooms_at(MapLayout.WORLD, from):
				if catalogue.rooms.has(id) and layout.ground.land_draws(id):
					drawn.append(id)
			if drawn.is_empty():
				continue
			seen += 1
			app.navigator.confirm_room(drawn[0], true)
			await settle(4)
			var terrain: Node3D = app.world_terrain
			var surface: Object = app.world_surface
			var box: Vector4i = terrain.materials[0].get_shader_parameter("detail_box")
			var detail: Image = Image.create_from_data(box.z, box.w, false, Image.FORMAT_R8, terrain.textures.detail_bytes)
			for cell: Vector3i in by_space[space]:
				var built: bool = false
				for id: String in layout.rooms_at(MapLayout.WORLD, cell):
					built = built or not layout.ground.land_draws(id)
				var at := Vector2i((cell.x - surface.west) * terrain.MASK_TEXELS + 1, (surface.north - cell.y) * terrain.MASK_TEXELS + 1) - Vector2i(box.x, box.y)
				if built or at.x < 0 or at.y < 0 or at.x >= box.z or at.y >= box.w:
					continue
				check(detail.get_pixelv(at).r < 0.5, "MAPEDIT.1117: %s, a footprint the land owns, cuts no hole at %s seen from %s" % [space, cell, drawn[0]])
			# and nothing of the land's cover grows through its piece's floor (FIX.566: grass through the farm piece by 117432)
			var foot: Rect2 = GroundEdges.footprint_rect(layout, space)
			for hook: Node in app.window.get_children():
				if foot.has_area() and hook.get_script() != null and str(hook.get_script().resource_path).ends_with("cover_clutter.gd"):
					var middle: Vector2 = foot.get_center()
					check(is_nan(float(hook.call("ground_for", app.window, Vector2(middle.x * Grid.SIZE, -middle.y * Grid.SIZE)))),
						"FIX.566: no cover stands on %s's piece (%s)" % [space, hook.get("layer")])
	check(seen > 0, "MAPEDIT.1117: the map has a footprint the land owns over a room the land draws")

## Natural roads (docs/current/map-layout.md, "Rooms as rectangles"): where the land draws a room of one
## cell with roads, its offsets beside room_roads (WorldTerrain.paint_offsets()) are where the room's floor has its roads
## cross into the rooms beside it -- MapTerrain.road_leaves()'s offset, OFFSET_STEP to a unit about OFFSET_ZERO -- so a
## road runs on across the window's edge; and some of them are off their sides' middles (MapLayout.crossing_shift()),
## where the land's roads all left at the middle before ("the distant map's roads step along the cell grid").
func check_land_offsets(catalogue: MapCatalogue, terrain: Node3D, record: Dictionary) -> void:
	var offsets: Image = terrain.textures.offsets_texture.get_image() if terrain.textures.offsets_texture != null else null
	var roads: Image = terrain.textures.roads_texture.get_image() if terrain.textures.roads_texture != null else null
	check(offsets != null and roads != null, "Natural roads: the land has its roads' offsets beside their widths")
	if offsets == null or roads == null:
		return
	var surface: Object = app.world_surface
	var layout: MapLayout = catalogue.layout
	var compared: int = 0
	var shifted: int = 0
	var wrong: Array[String] = []
	for id: String in app.window.horizon.rooms_on(catalogue, 0):
		if compared >= 400:
			break
		var index: int = int((record["indices"] as Dictionary).get(id, -1))
		if index < 0 or not RoomFacts.unit_room(layout, id) or (record["secret_roads"] as Dictionary).has(id):
			continue
		var widths: Color = (record["roads"] as PackedColorArray)[index]
		var cell: Vector3i = layout.cell_of(id)
		if widths == Color(0, 0, 0, 0) or not layout.rect_of(id).get_center().is_equal_approx(Vector2(cell.x, cell.y)):
			continue
		var texel := Vector2i(cell.x - surface.west, surface.north - cell.y)
		if roads.get_pixelv(texel) == Color(0, 0, 0, 0):
			continue
		compared += 1
		var got: Color = offsets.get_pixelv(texel)
		for side: int in range(4):
			if widths[side] <= 0.0:
				continue
			var offset: float = float(MapTerrain.road_leaves(catalogue, id, side)["offset"])
			var expected: int = clampi(roundi(offset * terrain.OFFSET_STEP) + terrain.OFFSET_ZERO, 0, 255)
			var value: int = roundi(got[side] * 255.0)
			shifted += 1 if expected != terrain.OFFSET_ZERO else 0
			if value != expected:
				wrong.append("%s side %d: %d, not %d" % [id, side, value, expected])
	check(compared > 0 and shifted > 0 and wrong.is_empty(),
		"Natural roads: the land's offsets of %d rooms' roads are where their floors' roads cross (%d off their sides' middles): %s" % [
			compared, shifted, wrong.slice(0, 10)])
	print("Natural roads: the land's offsets of %d rooms' roads agree with their floors', %d of them off their sides' middles" % [
		compared, shifted])

## Provenance and evidence, from the file alone.
func check_entries(data: Landmarks) -> void:
	var ids: Array[String] = []
	for landmark: Dictionary in data.landmarks:
		var id: String = str(landmark.get("id", ""))
		ids.append(id)
		check(str(landmark.get("provenance", "")) in PROVENANCE, "%s has a known provenance: %s" % [id, landmark.get("provenance")])
		var sentences: Array[Dictionary] = Landmarks.evidence_of(landmark)
		check(not sentences.is_empty() or not str(landmark.get("hand_note", "")).is_empty(), "%s quotes its evidence or carries a hand note" % id)
		for item: Dictionary in sentences:
			check(int(item.get("room", -1)) >= 0 and not str(item.get("text", "")).is_empty(), "%s: every evidence item names a room and quotes it" % id)
			if item.has("disagrees"):
				check(not str(item["disagrees"]).is_empty(), "%s: an evidence item that disagrees with the map says why" % id)
		for part: Dictionary in landmark.get("parts", []):
			check(float(part.get("height", 0.0)) > 0.0, "%s/%s has a height" % [id, part.get("id")])
			check(part.has("ridge") or part.has("line") or part.has("cells"), "%s/%s says where it stands" % [id, part.get("id")])
			for index: Variant in part.get("inferred_points", []):
				check(int(index) >= 0 and int(index) < (part.get("ridge", []) as Array).size(), "%s: inferred point %s is on the ridge" % [id, index])
		for group: Dictionary in landmark.get("visible_from", []):
			check(Landmarks.box_of(group.get("box", [])).position.x != INF, "%s: region '%s' has a box" % [id, group.get("from")])
			check(not (group.get("parts", []) as Array).is_empty(), "%s: region '%s' names the parts it sees" % [id, group.get("from")])
	check("ered_luin" in ids and "fornost" in ids, "phase 1 has Ered Luin and Fornost: %s" % [ids])
	var fornost: Dictionary = data.find_landmark("fornost")
	var names: Array[String] = []
	for part: Dictionary in fornost.get("parts", []):
		names.append(str(part.get("id", "")))
	check(names == ["gate_walls", "city", "keep"], "Fornost's walls, city and keep are separate parts: %s" % [names])
	check(bool(data.find_landmark("ered_luin").get("open", false)) and not bool(fornost.get("open", true)),
		"the range is seen from anywhere within sight, the ruin only from where its words are")

## Every evidence room exists where the file says, holds the sentence, and looks the right way.
func check_evidence(data: Landmarks, catalogue: MapCatalogue) -> void:
	for landmark: Dictionary in data.landmarks:
		var id: String = str(landmark.get("id", ""))
		var checks: Array[Dictionary] = []
		for part: Dictionary in landmark.get("parts", []):
			for item: Variant in part.get("evidence", []):
				checks.append({"item": item, "keys": ["%s/%s" % [id, part.get("id")]]})
		for group: Dictionary in landmark.get("visible_from", []):
			var keys: Array[String] = []
			for part_id: Variant in group.get("parts", []):
				keys.append("%s/%s" % [id, part_id])
			for item: Variant in group.get("evidence", []):
				checks.append({"item": item, "keys": keys})
		for entry: Dictionary in checks:
			var item: Dictionary = entry["item"]
			var room: String = str(int(item["room"]))
			check(catalogue.rooms.has(room), "%s: evidence room %s exists" % [id, room])
			if not catalogue.rooms.has(room):
				continue
			var cell: Vector3i = catalogue.coordinate(room)
			if item.get("at") is Array:
				check(Vector2i(int(item["at"][0]), int(item["at"][1])) == Vector2i(cell.x, cell.y), "%s: room %s stands at %s, as the file says" % [id, room, cell])
			var words: String = " ".join(catalogue.field(room, "description", "").split("\n")).replace("  ", " ")
			check(words.contains(str(item["text"])), "%s: room %s says what is quoted" % [id, room])
			var wanted: Array[float] = Landmarks.directions(str(item.get("direction", "")))
			if wanted.is_empty() or item.has("disagrees"):
				continue
			var agrees: bool = false
			for key: String in entry["keys"]:
				agrees = agrees or Landmarks.faces(data.find_part(key)["cells"], Vector2(cell.x, cell.y), wanted, 45.0)
			check(agrees, "%s: room %s sees its part within 45 degrees of %s" % [id, room, item.get("direction")])

## Ered Luin's ridge: every evidence room sees it within 30 degrees and none is nearer than 25.
func check_ridge(data: Landmarks, catalogue: MapCatalogue) -> void:
	var ridge: Dictionary = data.find_part("ered_luin/ridge")
	check(not ridge.is_empty(), "Ered Luin has a ridge")
	if ridge.is_empty():
		return
	var cells: PackedVector2Array = ridge["cells"]
	for item: Dictionary in Landmarks.evidence_of(data.find_landmark("ered_luin")):
		var at: Vector2 = Landmarks.evidence_cell(item, catalogue)
		var away: float = Landmarks.nearest(cells, at)
		check(away >= Landmarks.RIDGE_NEAREST, "no evidence room is nearer than 25 rooms to the ridge: %s at %.1f" % [item["room"], away])
		var wanted: Array[float] = Landmarks.directions(str(item.get("direction", "")))
		if not wanted.is_empty():
			check(Landmarks.faces(cells, at, wanted, Landmarks.RIDGE_TOLERANCE), "room %s sees the ridge within 30 degrees of %s" % [item["room"], item["direction"]])
	check(float(ridge["sight"]) > 60.0 and float(ridge["sight"]) < 120.0, "Ered Luin is seen from about its farthest evidence room and a quarter: %.1f rooms" % float(ridge["sight"]))

## Every ridge point past the level's edges is marked inferred.
func check_inferred(data: Landmarks, catalogue: MapCatalogue) -> void:
	var low := Vector2i(1 << 30, 1 << 30)
	var high := -low
	for cell: Vector3i in catalogue.cells:
		if cell.z == 0:
			low = low.min(Vector2i(cell.x, cell.y))
			high = high.max(Vector2i(cell.x, cell.y))
	var entry: Dictionary = data.find_part("ered_luin/ridge")["entry"]
	var inferred: Array = entry.get("inferred_points", [])
	var points: PackedVector2Array = Landmarks.points_of(entry["ridge"])
	var outside: int = 0
	for i: int in range(points.size()):
		var point: Vector2 = points[i]
		if point.x < low.x or point.y < low.y or point.x > high.x or point.y > high.y:
			outside += 1
			check(float(i) in inferred or i in inferred, "ridge point %d at %s lies past the level's edge and is marked inferred" % [i, point])
	check(outside > 0, "the ridge runs past the level's edge, where the level holds nothing of it")

func chosen_at(data: Landmarks, catalogue: MapCatalogue, overlay: MapOverlay, room: String) -> Dictionary[String, float]:
	var cell: Vector3i = catalogue.coordinate(room)
	return data.visible(Vector2(cell.x, cell.y), RoomSky.sky_of(catalogue, overlay, room) == RoomSky.OPEN)

func check_selection(data: Landmarks, catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var road: Dictionary[String, float] = chosen_at(data, catalogue, overlay, "116640")
	for key: String in ["fornost/gate_walls", "fornost/city", "fornost/keep"]:
		check(road.has(key), "the Road to Fornost (116640) sees %s: %s" % [key, road])
	check(not road.has("ered_luin/ridge"), "Fornost is far out of Ered Luin's sight: %s" % [road])
	var downs: Dictionary[String, float] = chosen_at(data, catalogue, overlay, "116725")
	check(downs.keys() == ["fornost/gate_walls"], "the downs north of the gate (116725) see only the walls: %s" % [downs])
	# Inside Fornost: the breach in the wall stands in the city and near the field west of it,
	# whose words see the city; the square below the castle stands in the keep's box.
	for room: String in ["3958", "3998"]:
		var inside: Dictionary[String, float] = chosen_at(data, catalogue, overlay, room)
		for key: String in inside:
			check(not key.begins_with("fornost/city") and not key.begins_with("fornost/keep"), "nothing of Fornost's city or keep is chosen from inside it (%s): %s" % [room, inside])
	# The city and the keep stand on Fornost's tile (FIX.308), the keep on the castle's west cell.
	check(not data.find_part("fornost/city").is_empty() and data.find_part("fornost/city")["cells"] == PackedVector2Array([Vector2(218, -28)]),
		"the city stands on the tile's east cell: %s" % [data.find_part("fornost/city").get("cells")])
	check(not data.find_part("fornost/keep").is_empty() and data.find_part("fornost/keep")["cells"] == PackedVector2Array([Vector2(217, -28)]),
		"the keep stands on the tile's west cell: %s" % [data.find_part("fornost/keep").get("cells")])
	for room: String in ["4006", "0"]:
		check(RoomSky.sky_of(catalogue, overlay, room) != RoomSky.OPEN, "room %s is under a roof or rock" % room)
		check(chosen_at(data, catalogue, overlay, room).is_empty(), "nothing is chosen from room %s, which is not under the open sky" % room)
	var vig: Vector3i = catalogue.coordinate("0")
	check(data.visible(Vector2(vig.x, vig.y), true).has("ered_luin/ridge"), "the dwarves' tunnels are within Ered Luin's sight: only the rock hides it there")
	for room: String in ["238", "586", "741", "383"]:
		var seen: Dictionary[String, float] = chosen_at(data, catalogue, overlay, room)
		check(is_equal_approx(float(seen.get("ered_luin/ridge", 0.0)), 1.0), "room %s sees Ered Luin in full: %s" % [room, seen])
	# The margin: three rooms outside a region the landmark has gone, and half way it is fading:
	# a room and a half past the south end of the Road to Fornost's box, the keep due north.
	var road_end: Rect2 = HorizonLandmarks.box_of([215, -62, 218, -30])
	var eased: float = float(data.visible(Vector2(217, road_end.position.y - 1.5), true).get("fornost/keep", 0.0))
	check(eased > 0.0 and eased < 1.0, "walking out of a region lowers its landmark over a few steps: %.2f" % eased)

func check_arithmetic() -> void:
	check(is_zero_approx(View.relief_height(160.0, 1000.0, 0.0)), "a fade of 0 leaves the relief no height")
	check(is_zero_approx(View.landmark_scale(30.0, 1000.0, 0.0)), "a fade of 0 leaves a landmark no height")
	check(is_zero_approx(View.fade_of(0.0, 1.0)) and is_zero_approx(View.fade_of(1.0, 0.25)) and is_zero_approx(View.fade_of(1.0, 0.0)),
		"the fade is nothing reading the map, under a roof and under rock")
	check(is_equal_approx(View.fade_of(1.0, 1.0), 1.0), "and whole under the open sky at room framing")
	for d: int in range(0, 200, 5):
		check(is_zero_approx(View.relief_height(300.0, float(d), 1.0)), "nothing of the relief rises %d units away" % d)
	check(View.relief_height(160.0, 900.0, 1.0) > 60.0, "a range stands well up past the ramp")
	for d: float in [300.0, 527.0, 1000.0, 3000.0]:
		check(View.relief_height(10000.0, d, 1.0) <= d * tan(View.MAX_ANGLE) + 0.01, "no height subtends more than 8 degrees at %d" % d)
		check(30.0 * View.landmark_scale(30.0, d, 1.0) <= d * tan(View.MAX_ANGLE) + 0.01, "no landmark does either at %d" % d)
	# Cells inside the window collapse, and so does anything nearer than 200 units.
	var centre := Vector2.ZERO
	check(View.collapsed(Vector2(0, 0), centre, Vector2(0, 0), 8), "the window's middle cell collapses")
	check(View.collapsed(Vector2(8 * 16, -8 * 16), centre, Vector2(0, 0), 8), "the window's corner cell collapses")
	check(not View.collapsed(Vector2(20 * 16, 0), centre, Vector2(0, 0), 8), "a cell well past the window stands")
	check(View.collapsed(Vector2(12 * 16, 0), centre, Vector2(0, 0), 8), "a cell past the window but nearer than 200 units collapses")
	check(Landmarks.in_window(Vector2(8, -8), Vector2.ZERO, 8) and not Landmarks.in_window(Vector2(9, 0), Vector2.ZERO, 8), "the window is eight rooms each way")

func check_view(catalogue: MapCatalogue) -> void:
	var view: View = app.horizon_view
	var started: int = Time.get_ticks_msec()
	while not view.built and Time.get_ticks_msec() - started < 30000:
		await process_frame
	check(view.built, "the horizon is built in the background once the map has loaded")
	var triangles: Dictionary = view.stats.get("triangles", {})
	var total: int = 0
	for key: String in triangles:
		total += int(triangles[key])
	print("horizon build: %s" % [view.stats])
	check(int(triangles.get("relief", 0)) > 500, "the relief holds Ered Luin: %s" % [triangles])
	for key: String in ["fornost/gate_walls", "fornost/city", "fornost/keep"]:
		check(int(triangles.get(key, 0)) > 0, "%s has a mesh" % key)
	check(total < 60000, "the horizon stays under the budget's 60k triangles: %d" % total)
	check(is_equal_approx(app.fps.camera.far, 12000.0), "the first-person far plane reaches the whole level: %.0f" % app.fps.camera.far)
	# Thirty rooms south of the gate, looking out of the character's eyes: the walls, the city and
	# the keep all stand beyond the window.
	app.navigator.confirm_room("116804", true)
	await settle(3)
	check(not view.visible, "the horizon is not drawn in the map view in phase 1")
	app.camera_controller.set_first_person(true)
	await settle(3)
	check(view.visible, "it is drawn in the first-person view")
	for key: String in ["fornost/gate_walls", "fornost/city", "fornost/keep"]:
		check(view.pieces.has(key) and view.pieces[key].visible, "%s stands on the horizon from 116804" % key)
	check(not view.relief.visible, "Ered Luin's relief is not drawn from Fornost's road")
	var drawn: int = 0
	for key: String in view.pieces:
		drawn += 1 if view.pieces[key].visible else 0
	check(drawn <= 20, "a handful of draw calls at most: %d" % drawn)
	# At the gate the walls, the city and the keep are all inside the window, whose own gate and
	# Fornost's tile stand for them.
	app.navigator.confirm_room("116640", true)
	await settle(2)
	for key: String in ["fornost/gate_walls", "fornost/city", "fornost/keep"]:
		check(view.chosen.has(key) and not view.drawn(key) and not view.pieces[key].visible, "at the gate %s is chosen but left to the window" % key)
	# In the Lhun valley Ered Luin's range is chosen, and underground nothing is. Where the rooms stand
	# on the land (the world surface, docs/current/ground-and-ways.md, "The land on screen") the horizon's ranges give way to the land's
	# own mountains, which are there at every distance; they are drawn only without it.
	app.navigator.confirm_room("586", true)
	await settle(2)
	var ridge_chosen: bool = false
	for key: String in view.chosen:
		ridge_chosen = ridge_chosen or key in view.stats.get("ridges", [])
	check(ridge_chosen, "Ered Luin's range is chosen from the Sloping Path (586)")
	check(view.relief.visible == view.ranges and view.ranges == not app.world_terrain.absolute,
		"and its relief stands only where the land does not stand for it: drawn %s, ranges %s" % [view.relief.visible, view.ranges])
	app.navigator.confirm_room("0", true)
	await settle(2)
	check(not view.relief.visible, "and nothing under the rock of the dwarves' halls")
	for key: String in view.pieces:
		check(not view.pieces[key].visible, "%s is not drawn underground" % key)
	app.camera_controller.set_first_person(false)
	await settle(2)
	check(not view.visible, "and it goes with the first-person view")
