# tier: map
extends "res://tests/test_support.gd"

# The two seas (FEAT.54). The user, 2026-10-16: "Do we have shader & waves & blue tint to the gulf in grey havens
# already? If not, tackle this.", then of River Lhun 104394: "There is no way to tell, where a person can go and where
# cannot. I need deep blue water to the west of this room (and all similar rooms), with strong waves". Nothing is
# rendered: how the seas look and move is the user's to see.
#
# Without a map:
# - A room of the sea, which can be entered, is GroundKinds.SEA_COLOUR, a muted slate blue (blue over green over red, HSV
#   saturation 0.25 to 0.5, no darker than the grey 3e4f57 it was) with a calm swell: MapTerrain.SEA_COLOUR, the
#   defaults of terrain_body.gdshaderinc's sea_color and water_surface.gdshader's sea_color (the see-through floor of a
#   room of the sea, the Shallow Gulf over the Sunken Wreck), both reading sea_waves(..., SEA_CALM).
# - The water where no room stands, which cannot be entered, is GroundKinds.DEEP_SEA_COLOUR, a deeper and bluer blue (more
#   saturated, of about the same hue, and no darker to the eye than the old grey) with strong waves: the world's sea
#   (land_inputs.bin's palette deep_sea_color, world_terrain.gdshader's deep_sea_color) and an instance's surround
#   (GroundKinds.DEEP_SEA_COLOUR, sea_surround.gdshader), both reading sea_waves(..., SEA_STRONG).
# - The waves: sea_waves() takes a strength; the caps (SEA_CAP) are paler than both seas and of their blue; every sea
#   reads them at the world position with TIME; the surround has a room's mottle, grain and matt light.
# - The world's lakes are not the sea: the bake's mask (data/world/sea_mask.bin, made from this classes.bin) is
#   set on the gulf's water and not on Lake Evendim's or the Sea of Rhûn's, and the world's shader draws a lake in its
#   grey (water_color) with a calm swell.
# - What is not the sea stays as it was: the rivers' colour (PALETTE river_color 4a5c62), the marsh's wet ground
#   (PALETTE water_color 3e4f57, world_terrain's water_color default), and the sheet over a room under water keeps its
#   own water unless open_sea is set.
#
# With --map, the Gulf of Lhun: The Gulf of Lhun (104383), Amidst Rough Waters (104381) and River Lhun (104394, the
# user's room: FIX.112 made the Lhun's rooms at the gulf the sea's) are rooms of the sea (MapTerrain.sea_look()) and
# their ground's material takes SEA_COLOUR with open_sea 1 (set_sea()); the Brandywine (3054), inland water, is no room
# of the sea (open_sea 0). River Lhun 104361-104364 (MAPEDIT.2, the river mouth) open west on the sea (104364 south too)
# and are rooms of the sea. Lake Evendim is found through Annuminas's castle (3986) beside it: water within 40 cells, and
# none of it in the sea's mask (no cell is pinned: the land moves, FIX.303).
#
#   ./run.sh --headless --script tests/sea_colour_smoke.gd -- --map=$(tools/store_paths.py map)

const MapReportTool = preload("res://tools/map_report.gd")
const MapSource = preload("res://tests/map_source.gd")
const WorldSurface = preload("res://src/shared/map/world_surface.gd")
const WaterReachesScript = preload("res://src/runtime/world/water_reaches.gd")
## The grey the sea was before FEAT.54: the blue may not be darker.
const OLD_SEA := Color("3e4f57")
const SEA_ROOMS: Array[String] = ["104383", "104381", "104394"]
const RIVER_ROOM: String = "3054"
## Lake Evendim, through the room beside it: Annuminas's castle, and how far its water may lie and how much there is.
const LAKE_ROOM: String = "3986"
const LAKE_REACH: int = 40
const LAKE_CELLS: int = 100
## River Lhun at the mouth, along the west bank (MAPEDIT.2).
const MOUTH_ROOMS: Array[String] = ["104361", "104362", "104363", "104364"]

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	colour_checks()
	shader_checks()
	mask_checks()
	var map_path: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="):
			map_path = argument.trim_prefix("--map=")
	if not map_path.is_empty():
		gulf_checks(map_path)
	print("sea_colour_smoke: %s" % ("FAILED" if failed else "passed"))
	end_test(1 if failed else 0)

func colour_checks() -> void:
	var sea: Color = GroundKinds.SEA_COLOUR
	var deep: Color = GroundKinds.DEEP_SEA_COLOUR
	check(MapTerrain.SEA_COLOUR == sea, "a room of the sea takes the sea's colour: %s" % MapTerrain.SEA_COLOUR.to_html(false))
	check(GroundKinds.DEEP_SEA_COLOUR == deep, "an instance's surround lays the deep sea's colour: %s" % GroundKinds.DEEP_SEA_COLOUR.to_html(false))
	var surround := SurroundSea.sea_material() as ShaderMaterial
	check(surround != null and surround.shader == SurroundSea.SEA_SHADER, "the surround's sea is drawn by sea_surround.gdshader")
	check(sea.b > sea.g and sea.g > sea.r, "a room's sea is blue: %s" % sea.to_html(false))
	check(sea.s >= 0.25 and sea.s <= 0.5, "a room's sea is a muted blue: saturation %.2f" % sea.s)
	check(sea.get_luminance() >= OLD_SEA.get_luminance(), "a room's sea is no darker than the grey it was: %.3f, %.3f"
			% [sea.get_luminance(), OLD_SEA.get_luminance()])
	check(deep.b > deep.g and deep.g > deep.r and deep.s > sea.s + 0.1 and absf(deep.h - sea.h) < 0.05,
			"the deep sea is a deeper, bluer blue than a room's: %s against %s" % [deep.to_html(false), sea.to_html(false)])
	check(deep.get_luminance() >= OLD_SEA.get_luminance() - 0.01, "the deep sea is no darker to the eye than the old grey: %.3f"
			% deep.get_luminance())

func shader_checks() -> void:
	var water: String = source("res://src/runtime/world/shaders/water.gdshaderinc")
	var body: String = source("res://src/runtime/world/shaders/terrain_body.gdshaderinc")
	var world: String = source("res://src/runtime/world/shaders/world_terrain_body.gdshaderinc")
	var land: String = source("res://src/runtime/world/shaders/land_vertex.gdshaderinc")
	var sheet: String = source("res://src/runtime/world/shaders/water_surface.gdshader")
	var surround: String = source("res://src/runtime/world/shaders/sea_surround.gdshader")
	var cap: Color = vec3_of(water, "const vec3 SEA_CAP = vec3(")
	check(cap.get_luminance() > GroundKinds.SEA_COLOUR.get_luminance() and cap.b >= cap.g and cap.g >= cap.r,
			"the caps are paler than the sea and of its blue: %s" % cap)
	var defaults: Array = [[body, "uniform vec3 sea_color : source_color = vec3(", GroundKinds.SEA_COLOUR, "terrain_body's sea_color"],
		[sheet, "uniform vec3 sea_color : source_color = vec3(", GroundKinds.SEA_COLOUR, "water_surface's sea_color"],
		[world, "uniform vec3 deep_sea_color : source_color = vec3(", GroundKinds.DEEP_SEA_COLOUR, "world_terrain's deep_sea_color"],
		[surround, "uniform vec3 sea_color : source_color = vec3(", GroundKinds.DEEP_SEA_COLOUR, "sea_surround's sea_color"],
		[land, "uniform vec3 water_color : source_color = vec3(", OLD_SEA, "world_terrain's water_color (the marsh's)"]]
	for each: Array in defaults:
		var written: Color = vec3_of(each[0], each[1])
		check(near(written, each[2]), "%s default is %s: %s" % [each[3], (each[2] as Color).to_html(false), written])
	var reach: String = source("res://src/runtime/world/shaders/water_reach.gdshader")
	var reach_sea: Color = vec3_of(reach, "uniform vec3 sea_color : source_color = vec3(")
	check(near(reach_sea, GroundKinds.SEA_COLOUR), "water_reach's sea_color default is a room of the sea's: %s" % reach_sea)
	var reaches: Node3D = WaterReachesScript.new()
	var set_colour: Variant = (reaches.get("material") as ShaderMaterial).get_shader_parameter("sea_color")
	check(set_colour is Color and near(set_colour as Color, GroundKinds.SEA_COLOUR), "WaterReaches sets the sea's colour: %s" % [set_colour])
	reaches.free()

## The sea apart from the lakes (bake/sea.py): the mask is made from the shipped classes, set on the gulf's water
## (beside the Lhun's rooms: sea_beside_checks()) and not on the Sea of Rhûn's; Lake Evendim's is lake_checks().
func mask_checks() -> void:
	var surface := WorldSurface.new()
	check(surface.load_file(), "the world surface loads: %s" % surface.error)
	check(surface.sea_mask != null and surface.sea_mask_current,
			"the sea's mask is there and made from this classes.bin (else: bake again, the mask is a stage of the bake)")
	if surface.sea_mask == null:
		return
	for each: Array in [["the Sea of Rhûn", Vector2i(871, -176), false]]:
		var cell: Vector2i = each[1]
		var texel := Vector2i((cell.x - surface.west) * surface.texels, (surface.north - cell.y) * surface.texels)
		var water: bool = surface.classes.get_pixelv(texel).b >= 0.9
		var sea: bool = surface.sea_mask.get_pixelv(texel).r > 0.5
		check(water and sea == bool(each[2]), "%s is %s: water %s, mask %s" % [each[0], "the sea" if each[2] else "a lake, not the sea",
				water, sea])

## Lake Evendim is a lake, not the sea, found through a room beside it and not a cell of the grid, which moves with the land
## (FIX.303's warp moved it; the test's hard-coded cell stopped being water). No room stands on the lake: Annuminas's
## castle (3986, "On the Castle's Drawbridge") is the nearest, the lake lying to its west. The rule: water in the shipped
## classes within LAKE_REACH cells of the room, enough of it to be a lake, and none of it in the sea's mask.
func lake_checks(catalogue: MapCatalogue) -> void:
	var surface := WorldSurface.new()
	if not surface.load_file() or surface.sea_mask == null:
		check(false, "the world surface and its sea mask load for the lake: %s" % surface.error)
		return
	check(catalogue.rooms.has(LAKE_ROOM), "Annuminas's castle %s (beside Lake Evendim) is on the map" % LAKE_ROOM)
	if not catalogue.rooms.has(LAKE_ROOM):
		return
	var at: Vector3i = catalogue.layout.cell_of(LAKE_ROOM)
	var water: int = 0
	var sea: int = 0
	for dy: int in range(-LAKE_REACH, LAKE_REACH + 1):
		for dx: int in range(-LAKE_REACH, LAKE_REACH + 1):
			var texel := Vector2i((at.x + dx - surface.west) * surface.texels, (surface.north - (at.y + dy)) * surface.texels)
			if texel.x < 0 or texel.y < 0 or texel.x >= surface.classes.get_width() or texel.y >= surface.classes.get_height():
				continue
			if surface.classes.get_pixelv(texel).b >= 0.9:
				water += 1
				if surface.sea_mask.get_pixelv(texel).r > 0.5:
					sea += 1
	check(water >= LAKE_CELLS, "Lake Evendim has water within %d cells of %s %s: %d cells (at least %d)" % [LAKE_REACH, LAKE_ROOM,
			catalogue.rooms[LAKE_ROOM].get("name", "?"), water, LAKE_CELLS])
	check(sea == 0, "Lake Evendim is a lake, not the sea: %d of its %d water cells in the sea's mask" % [sea, water])

## The sea beside the Lhun's last rooms, read through the rooms and not a pinned cell of the grid, which moves with the land and the
## map (FIX.676: the pinned (59, -64) sat on Arda's shore line, 15.5, and tipped to land when the map of 2026-11-25 nudged it). The
## user's FEAT.54 wish, "deep blue water to the west of this room", is held where Arda's coast allows (the user, 2026-11-27: "lets
## accept the arda coast"): the cell west of River Lhun 104394 and of the mouth's 104364 is water in the sea's mask, so the rooms'
## west sides meet the sea and no seam of land runs between them (the user: a seam back at the Lhun points here first); and The
## Gulf of Lhun 104383's own cell is the sea. Arda's land a cell or two further west stays.
func sea_beside_checks(catalogue: MapCatalogue) -> void:
	var surface := WorldSurface.new()
	if not surface.load_file() or surface.sea_mask == null:
		check(false, "the world surface and its sea mask load for the gulf: %s" % surface.error)
		return
	for each: Array in [["104394", Vector2i(-1, 0), "west of"], ["104364", Vector2i(-1, 0), "west of"], ["104383", Vector2i.ZERO, "at"]]:
		var id: String = each[0]
		check(catalogue.rooms.has(id), "%s is on the map" % id)
		if not catalogue.rooms.has(id):
			continue
		var at: Vector3i = catalogue.layout.cell_of(id)
		var cell := Vector2i(at.x, at.y) + (each[1] as Vector2i)
		var texel := Vector2i((cell.x - surface.west) * surface.texels, (surface.north - cell.y) * surface.texels)
		var water: bool = surface.classes.get_pixelv(texel).b >= 0.9
		var sea: bool = surface.sea_mask.get_pixelv(texel).r > 0.5
		check(water and sea, "%s %s %s (cell %s) is the sea: water %s, mask %s" % [each[2], id, catalogue.rooms[id].get("name", "?"),
				cell, water, sea])

func palette_checks(catalogue: MapCatalogue) -> void:
	var inputs: LandInputsFile = LandInputsFile.open(BakeFolder.of_map(catalogue))
	if inputs == null:
		check(false, "the map's release has its land inputs")
		return
	var world: Color = inputs.palette["deep_sea_color"]
	check(world.is_equal_approx(GroundKinds.DEEP_SEA_COLOUR), "the world's sea is the deep sea's colour: %s, %s"
			% [world.to_html(false), GroundKinds.DEEP_SEA_COLOUR.to_html(false)])
	var river: Color = inputs.palette["river_color"]
	check(river.get_luminance() < GroundKinds.SEA_COLOUR.get_luminance(), "the rivers are the water's deep colour, darker than a room's sea: %s"
			% river.to_html(false))
	var water: Color = inputs.palette["water_color"]
	check(water.to_html(false) == "3e4f57", "the marsh's wet ground keeps its colour: %s" % water.to_html(false))

func gulf_checks(map_path: String) -> void:
	var loaded: Dictionary = MapReportTool.load_map(map_path, MapSource.stack(MapSource.overlays(OS.get_cmdline_user_args())))
	if loaded.has("error"):
		check(false, "the map loads: %s" % loaded["error"])
		return
	var catalogue: MapCatalogue = loaded["catalogue"]
	var overlay: MapOverlay = loaded["overlay"]
	palette_checks(catalogue)
	lake_checks(catalogue)
	sea_beside_checks(catalogue)
	for id: String in SEA_ROOMS + [RIVER_ROOM]:
		var sea: bool = id != RIVER_ROOM
		check(MapTerrain.sea_look(catalogue, id, overlay) == sea, "%s %s is %s room of the sea"
				% [id, catalogue.rooms.get(id, {}).get("name", "?"), "a" if sea else "no"])
		var room := MapRoomView.new()
		room.id = id
		room.terrain = str(catalogue.field(id, "terrain", ""))
		room.sky = SkyRule.on(catalogue, overlay).sky(id)
		room._overlay = overlay
		var material := ShaderMaterial.new()
		material.shader = MapTerrain.GROUND_SHADER
		MapTerrain.set_sea(material, room, catalogue)
		check(float(material.get_shader_parameter("open_sea")) == (1.0 if sea else 0.0), "%s's ground has open_sea %d"
				% [id, 1 if sea else 0])
		if sea:
			var colour: Variant = material.get_shader_parameter("sea_color")
			check(colour is Color and (colour as Color) == GroundKinds.SEA_COLOUR, "%s's ground takes the sea's colour: %s" % [id, colour])
		room.free()
	# MAPEDIT.2, the river mouth (the user, 2026-10-16: "room 104364, 104363, 104361 - the need the same gulf treatement,
	# to get rid of the rocky edge to the west"; 104362 between them): their west sides open on the sea, 104364's south
	# as before, and so they are rooms of the sea.
	for id: String in MOUTH_ROOMS:
		var sides: Array[String] = GroundKinds.sea_sides(overlay.resolve(catalogue, id))
		check("west" in sides and (id != "104364" or "south" in sides) and MapTerrain.sea_look(catalogue, id, overlay),
				"%s opens west on the sea and is a room of the sea: %s" % [id, sides])

func source(path: String) -> String:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		check(false, "%s reads" % path)
		return ""
	return file.get_as_text()

## The colour of a `vec3(r, g, b)` written straight after `start` in `text` (black when not there).
func vec3_of(text: String, start: String) -> Color:
	var at: int = text.find(start)
	if at < 0:
		check(false, "found: %s" % start)
		return Color.BLACK
	var parts: PackedStringArray = text.substr(at + start.length(), text.find(")", at) - at - start.length()).split(",")
	return Color(parts[0].to_float(), parts[1].to_float(), parts[2].to_float())

## Whether a shader's three-decimal default stands for `colour`.
func near(written: Color, colour: Color) -> bool:
	return absf(written.r - colour.r) < 0.003 and absf(written.g - colour.g) < 0.003 and absf(written.b - colour.b) < 0.003
