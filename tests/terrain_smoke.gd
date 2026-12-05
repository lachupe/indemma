# tier: map timeout=1200
extends "res://tests/test_support.gd"

const CaptureDir = preload("res://tests/capture_dir.gd")
const MapSource = preload("res://tests/map_source.gd")
const MapElevation = preload("res://src/shared/map/height/map_elevation.gd")
const WorldTerrain = preload("res://src/runtime/world/world_terrain.gd")
const WorldSurface = preload("res://src/shared/map/world_surface.gd")
const LayoutOrder = preload("res://tests/layout_order_smoke.gd")
var failed: bool = false
var app: Node3D
## The window's radius in the sections that read one room and the rooms beside it (run()).
const SECTION_RADIUS: int = 2
## When the section being run began (lap()).
var lap_started: int = Time.get_ticks_msec()

func _initialize() -> void: call_deferred("run")
## Prints the seconds the section just run took. The test is many sections in one Godot, and its log could not say
## which of them a long frame belonged to (the test audit of 2026-10-08: one frame of 106 s, one of 34 s).
func lap(what: String) -> void:
	var now: int = Time.get_ticks_msec()
	print("terrain_smoke: %s: %.1f s" % [what, (now - lap_started) / 1000.0])
	lap_started = now

func settle_scene() -> void:
	# What the window's frames would stream in, done at once (MapWindow.settle_now()); the frames are left for the rest.
	app.window.settle_now()
	if await await_frames_until(func() -> bool: return app.window.drawn_whole()):
		return
	check(false, "Detail generation settled")

func capture(path: String) -> void:
	await create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)

func keypad(physical: Key, logical: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = physical
	event.keycode = logical
	event.pressed = true
	Input.parse_input_event(event)
	await process_frame
	event.pressed = false
	Input.parse_input_event(event)
	# Flushed before returning. A keypad arrow still buffered as held would stop a text field
	# that gains focus next from entering edit mode, and a field outside edit mode takes no
	# keys, so the keypad would rightly move instead of typing.
	await process_frame

## Where a stairwell's geometry actually reaches, which is the thing that matters and is
## the same question whether it is built from boxes or from one flight out of a pack.
func vertical_extent(node: Node3D) -> AABB:
	var box := AABB()
	var first: bool = true
	for child: Node in node.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = child
		var world: AABB = node.global_transform.affine_inverse() * (mesh.global_transform * mesh.get_aabb())
		box = world if first else box.merge(world)
		first = false
	return box

## The hill room with the most hill country round it, which is where the ground should rise most.
func hill_room() -> String:
	var best: String = ""
	var score: int = -1
	var ids: Array = app.catalogue.rooms.keys()
	ids.sort()
	for id: String in ids:
		if app.catalogue.field(id, "terrain", "") != "HILLS" or app.catalogue.field(id, "area", "") != "Eregion":
			continue
		var cell: Vector3i = app.catalogue.coordinate(id)
		var hills: int = 0
		for dx: int in range(-1, 2):
			for dy: int in range(-1, 2):
				for other: String in app.catalogue.cells.get(cell + Vector3i(dx, dy, 0), []):
					if app.catalogue.field(other, "terrain", "") == "HILLS":
						hills += 1
		if hills > score:
			score = hills
			best = id
	return best

## Where a field meets a wood the two grounds run into each other along a wandering line (MapTerrain
## .cell_grounds(), terrain.gdshader's blended_ground()): each room is told the grounds of the eight
## cells round it, in the colour each room lays its own in, and the ground shader gets them; a town or
## water keeps its edge, and a cell with no room in it takes no part.
func check_ground_edges() -> void:
	var field: String = ""
	var wood: String = ""
	var side: int = -1
	var ids: Array = app.catalogue.rooms.keys()
	ids.sort()
	for id: String in ids:
		if app.catalogue.field(id, "terrain", "") != "FIELD" or app.layout.frame_of(id) != MapLayout.WORLD \
				or GroundEdges.cell_grounds(app.catalogue, app.overlay, id).is_empty():
			continue
		for s: int in range(4):
			for other: String in app.layout.beside(id, s):
				if app.catalogue.field(other, "terrain", "") == "FOREST" and not GroundEdges.blend_ground(app.catalogue, app.overlay, other).is_empty():
					field = id
					wood = other
					side = s
			if not field.is_empty(): break
		if not field.is_empty(): break
	check(not field.is_empty(), "The map has a field beside a wood")
	if field.is_empty():
		return
	# The cell across each side, in the nine: west 3, north 1, east 5, south 7.
	var across: int = [3, 1, 5, 7][side]
	var cells: PackedColorArray = GroundEdges.cell_grounds(app.catalogue, app.overlay, field)
	var wood_colour: Color = GroundEdges.ground_colour(app.catalogue, app.overlay, wood)
	check(cells.size() == 9 and is_equal_approx(cells[across].a, float(GroundEdges.TYPES["FOREST"] + 1)),
		"The field is told the wood's ground across its side: %s" % str(cells))
	check(cells.size() == 9 and Color(cells[across], 1.0).is_equal_approx(Color(wood_colour, 1.0)),
		"in the colour the wood lays it in")
	var back: PackedColorArray = GroundEdges.cell_grounds(app.catalogue, app.overlay, wood)
	check(back.size() == 9 and back[8 - across] == cells[4] and back[4] == cells[across],
		"and the wood is told the same two grounds, the other way round")
	app.navigator.confirm_room(field, true)
	await settle_scene()
	var view: MapRoomView = app.window.views.get(field, null)
	var floor_view: MeshInstance3D = view.get_node_or_null("Ground/TerrainSurface") if view != null else null
	# A field the surface owns lays no plate (R2 a7b6aba2c/1cad09b44): the land draws its ground and blends it into the
	# wood's by the cover map (cover.bin), not the room's shader.
	if view != null and view.surfaced:
		check(floor_view == null, "The field %s the surface owns lays no floor of its own: the land draws and blends it" % field)
	else:
		check(floor_view != null, "The field has a ground")
	if floor_view != null:
		var material := floor_view.material_override as ShaderMaterial
		check(bool(material.get_shader_parameter("cell_blend")) and (material.get_shader_parameter("cell_grounds") as PackedColorArray).size() == 9,
			"and its ground shader blends it into the wood's")
	# A room whose ground is paving keeps a clean edge; a cell with no room in it takes no part.
	for id: String in ids:
		if app.catalogue.field(id, "terrain", "") == "CITY":
			check(GroundEdges.cell_grounds(app.catalogue, app.overlay, id).is_empty(), "A street keeps its edge: %s" % id)
			break
	for id: String in ids:
		var nine: PackedColorArray = GroundEdges.cell_grounds(app.catalogue, app.overlay, id)
		if nine.is_empty() or app.layout.frame_of(id) != MapLayout.WORLD:
			continue
		var middle: Vector3i = app.layout.cell_of(id)
		var empty: int = -1
		for k: int in range(9):
			if app.layout.rooms_at(MapLayout.WORLD, middle + Vector3i(k % 3 - 1, -(k / 3 - 1), 0)).is_empty():
				empty = k
				break
		if empty >= 0:
			check(nine[empty].a == 0.0, "A cell with no room takes no part in %s's blend" % id)
			break

## Where a marsh and a river meet the fields and the land round them (GroundEdges.cell_grounds(),
## terrain.gdshader's land_blend() and water_field()), on the Rushock Bog: the bog and the Water blend with
## the grounds round them as the fields do, a river's bank is the land across it, lit as that land's slope
## running on down to the water, and a room of land beside water alone keeps its own ground. A marsh slopes
## with the land (MapElevation.water_level()), a river beside a bridge keeps its level instead of climbing
## to the deck, a floor where its ground gives way to the land has a copy under it for the slit it leaves,
## and a floor opens only under a miniature standing on it. The land and the distant map are lit as the
## rooms' ground is (MapLighting.flat_light()), in the rooms' own colours (WorldTerrain.palette_for()).
func check_wet_ground() -> void:
	var catalogue: MapCatalogue = app.catalogue
	for id: String in ["2396", "2397", "2398", "2399", "18128"]:
		if not catalogue.rooms.has(id):
			print("wet ground: the Rushock Bog is not on this map; not checked")
			return
	var bog: PackedColorArray = GroundEdges.cell_grounds(catalogue, app.overlay, "2397")
	check(bog.size() == 9 and is_equal_approx(bog[4].a, float(GroundEdges.TYPES["SHALLOW"] + 1) + 0.4 * GroundEdges.marshiness(catalogue, "2397")),
		"The bog is told its own ground as shallows with its marsh share: %s" % str(bog))
	check(bog.size() == 9 and int(bog[1].a + 0.5) - 1 == GroundEdges.TYPES["WATER"], "and the Water across its north side")
	var river: PackedColorArray = GroundEdges.cell_grounds(catalogue, app.overlay, "2398")
	var kinds: Array[int] = []
	for cell: Color in river:
		kinds.append(int(cell.a + 0.5) - 1 if cell.a >= 0.5 else -1)
	check(kinds.size() == 9 and kinds[1] == int(GroundEdges.TYPES.get("FIELD", 0)) and kinds[7] == GroundEdges.TYPES["SHALLOW"],
		"The Water blends into the field and the bog along its banks: %s" % str(kinds))
	check(MapTerrain.water_round(river) and MapTerrain.water_round(bog), "and both know there is open water round them")
	check(GroundEdges.cell_grounds(catalogue, app.overlay, "18129").is_empty(),
		"A field with only the river beside it keeps its own ground: the river draws the bank")
	var layout: MapLayout = app.layout
	check(not MapElevation.water_level(layout, "2397") and MapElevation.water_level(layout, "2399"),
		"A marsh slopes with the land; the river keeps its level")
	# Cut (step 2b): "A field meets the bog beside it halfway, not the whole way down" read MapElevation.controls() of the
	# field 18128, the half step the second solver gave a room beside a lower one. The world solves nothing now (controls()
	# is empty on the world's storey 0, every floor is the grid's), so there is no easing to measure; the land's own
	# height is continuous across the two rooms by construction (GroundHeight).
	app.navigator.confirm_room("2397", true)
	await settle_scene()
	for id: String in ["2396", "2398"]:
		var view: MapRoomView = app.window.views.get(id, null)
		var surface: MeshInstance3D = view.get_node_or_null("Ground/TerrainSurface") if view != null else null
		check(surface != null, "%s has a ground" % id)
		if surface == null:
			continue
		var material := surface.material_override as ShaderMaterial
		var sides: Vector4 = material.get_shader_parameter("land_sides")
		check(sides.x > 0.5, "%s gives way to the land on its west side along the wandering line: %s" % [id, str(sides)])
		var points: PackedVector3Array = surface.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var copied: bool = false
		for point: Vector3 in points:
			copied = copied or point.is_equal_approx(points[0] - Vector3(0.0, 0.32, 0.0))
		# R.3 P3: the slit the land leaves under the floor's wandering edge is closed by the soil skirt hung from that edge
		# (SoilSkirt), not by a copy of the floor laid 0.32 under it (tests/soil_skirt_smoke.gd).
		check(not copied, "and its floor lays no copy of itself under it: the soil skirt closes the slit the land leaves")
		var skirt: MeshInstance3D = view.get_node_or_null("Ground/" + SoilSkirt.NAME) as MeshInstance3D
		check(skirt == null or skirt.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
			"and its soil skirt, where it has one, casts no shadow")
		# Cut (step 2b): "The river's north bank is lit as the field's slope running down to it" (bank_slopes.y > 0.05). The
		# bank slope was read off the field's relief (MapTerrain.bank_profile(), TerrainFacts.relief_of()), which is empty for
		# a whole-cell room on the world's storey 0 (its floor is the grid's), so the slope is 0 there. Open question for the
		# bank lighting if the grid's slope across a river should still light the bank (report of tests g4).
	# The Water beside the Bridge over the Water runs on into the river under it, not up to the deck.
	if catalogue.rooms.has("2465") and catalogue.rooms.has("2434") and layout.cell_of("2434") == layout.cell_of("2466"):
		var beside: PackedFloat32Array = MapElevation.controls(catalogue, "2465")
		check(beside.is_empty() or absf(beside[3]) < 0.5,
			"The water beside the bridge keeps its level, not the deck's %.1f: %s" % [layout.ground.room_floor("2434") - layout.ground.room_floor("2465"), str(beside)])
	# A floor opens under a miniature standing on it, and not over one under it: A Riverbank's smial.
	if catalogue.rooms.has("18121"):
		check(MapTerrain.inner_floors(catalogue, "18121").is_empty(), "A Riverbank's floor stays whole over the smial under it")
	for id: String in catalogue.rooms:
		var holes: Array[Rect2] = MapTerrain.inner_floors(catalogue, id)
		if holes.is_empty():
			continue
		var inside: bool = true
		for hole: Rect2 in holes:
			inside = inside and Rect2(-8.1, -8.1, 16.2, 16.2).encloses(hole)
		check(inside, "The floor of %s opens only within itself, under the miniature on it: %s" % [id, str(holes)])
		break
	# The land lit as the rooms are, in their colours.
	for frame: int in range(3):
		await process_frame
	var light: Dictionary = app.lighting.flat_light()
	var environment: Environment = app.lighting.environment
	var ambient: Color = environment.ambient_light_color.srgb_to_linear() * environment.ambient_light_energy
	check((light["ambient"] as Vector3).is_equal_approx(Vector3(ambient.r, ambient.g, ambient.b)), "The land's light is the rooms' ambient light")
	# Forward+ and Mobile light a room in one pass: the land never adds the sun's apart (world_surface.gdshaderinc).
	check(RenderPath.srgb_output() or is_zero_approx(float(light["split"])),
		"On %s the sun is not drawn in a pass of its own: split %s" % [RenderPath.method(), str(light["split"])])
	if not app.world_terrain.materials.is_empty() and app.world_terrain.visible:
		var land: ShaderMaterial = app.world_terrain.materials[0]
		check(is_equal_approx(float(land.get_shader_parameter("lit_share")), 1.0) and (land.get_shader_parameter("lit_ambient") as Vector3).is_equal_approx(light["ambient"]),
			"and the land is drawn in it")
	# One slope light for a room's shaped ground and for the land beside it (the review of 2026-09-30, T6): both
	# shaders shade a slope by slope_light.gdshaderinc and keep no light of their own, and the land takes the sun on
	# the slope's own normal, as the renderer lights a room's. What the two draw is measured off screen by
	# tools/slope_light_probe.gd, which no headless run can do.
	# (The floor's shader is its body, terrain_body.gdshaderinc, which terrain.gdshader and its cliff variant include.)
	for path: String in ["res://src/runtime/world/shaders/terrain_body.gdshaderinc", "res://src/runtime/world/shaders/world_terrain.gdshader"]:
		var code: String = (load(path) as ShaderInclude).code if path.ends_with("inc") else (load(path) as Shader).code
		check(not code.contains("vec3(-0.55") and not code.contains("shade_from"), "%s keeps no slope light of its own" % path.get_file())
	var land_code: String = (load("res://src/runtime/world/shaders/world_terrain.gdshader") as Shader).code
	check(not land_code.contains("lit_as_rooms(color, vec3(0.0, 1.0, 0.0))"), "The land takes the sun on its slope's own normal, as a room's slope does")
	var field_patch: Dictionary = app.overlay.data.get("terrain", {}).get("FIELD", {})
	if field_patch.has("ground_color"):
		check((WorldTerrain.palette_for(app.overlay)["grass_color"] as Color).is_equal_approx(Color(str(field_patch["ground_color"]))),
			"The land's grass is a field's own colour")
	print("wet ground: bog %s, river %s, bank slopes %s" % [str(bog[4]), str(kinds), str(MapTerrain.bank_slopes(catalogue, app.window.views.get("2398")))])

## A room's nine controls (MapElevation.controls()), zeros where its ground is level.
func nine(id: String) -> PackedFloat32Array:
	var lift: PackedFloat32Array = MapElevation.controls(app.catalogue, id)
	if lift.size() < 9:
		lift = PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
	return lift

## How far apart two rooms' grounds stand where they meet, at the middle of the side they share and at its two
## ends, in world units: the most of the three. `side` is `id`'s, with `other` across it.
func side_gap(id: String, side: int, other: String) -> float:
	var layout: MapLayout = app.layout
	var ours: PackedFloat32Array = nine(id)
	var theirs: PackedFloat32Array = nine(other)
	var facing: int = (side + 2) % 4
	# The corners at the ends of each side, west to east along north and south, north to south along west and
	# east, in the nine's order after the sides: NW 5, NE 6, SE 7, SW 8.
	var ends: Array = [[5, 8], [5, 6], [6, 7], [8, 7]]
	var gap: float = absf(layout.ground.room_floor(id) + ours[1 + side] - layout.ground.room_floor(other) - theirs[1 + facing])
	for k: int in range(2):
		gap = maxf(gap, absf(layout.ground.room_floor(id) + ours[int(ends[side][k])] - layout.ground.room_floor(other) - theirs[int(ends[facing][k])]))
	return gap

## The river run under a bridge (MapLayout.place_under_bridges()) meets the water on its course either side of it
## without a step, whether that water is open or shallows (MapLayout.facing_in()). At the Nen-i-Sul bridge the
## ford south of it (5002, shallows) took the deck, the first room of the bridge's cell, for its neighbour and
## climbed 1.97 to meet it where the river's side stayed at the water, 2.0 under the deck ("water flowing up is
## still present"); the bend north of it (4989) drew the deck's ground, a road's taken for grass, as a bank across
## its water under the deck, and lit it as a slope; and with no FLOW exit on the river the land ran the water under
## the deck north, back towards the river's source (4979, north-west of the bridge), and the bend into its bank.
func check_under_bridge() -> void:
	var layout: MapLayout = app.layout
	var catalogue: MapCatalogue = app.catalogue
	var rivers: int = 0
	var met: int = 0
	var worst: float = 0.0
	var worst_at: String = ""
	for id: String in catalogue.rooms:
		if LayoutLand.under_bridge(layout, id).is_empty():
			continue
		rivers += 1
		var bank: int = LayoutLand.bank_side(layout, id)
		for side: int in [(bank + 1) % 4, (bank + 3) % 4]:
			for other: String in layout.beside(id, side):
				if not layout.water(other):
					continue
				met += 1
				var gap: float = side_gap(id, side, other)
				if gap > worst:
					worst = gap
					worst_at = "%s-%s" % [id, other]
				break
	check(rivers > 0 and met > 0, "The map has rivers run under bridges, with water on their courses: %d, %d" % [rivers, met])
	# Cut (step 2b): "Every river under a bridge meets the water either side of it on its course without a step" read the
	# second solver's easing (MapElevation.controls() of the rooms either side, side_gap()) and the place_under_bridges()
	# settle. Both are gone: nothing in the world is eased and the river under a bridge is settled by the bake
	# (tools/world_bake.py settle_surface(), step 3), which has its own check there. On today's coarse data the river
	# stands on its land. `worst` is not asserted.
	for id: String in ["5375", "5012", "5002", "4989"]:
		if not catalogue.rooms.has(id):
			print("under a bridge: the Nen-i-Sul bridge is not on this map; not checked")
			return
	check(LayoutLand.under_bridge(layout, "5375") == "5012", "Under the Nen-i-Sul Bridge runs under the bridge")
	# Cut (step 2b): "The ford's water meets the river under the deck at the river's level" and "No step along the river's
	# sides with the water north and south of it" were the same easing (side_gap() over MapElevation.controls()), and the
	# deck level (floor_of("5012")): the settle is the bake's now (step 3), not the client's.
	var water_kind: int = GroundEdges.TYPES["WATER"]
	var bend: PackedColorArray = GroundEdges.cell_grounds(catalogue, app.overlay, "4989")
	var shallows: PackedColorArray = GroundEdges.cell_grounds(catalogue, app.overlay, "5002")
	check(bend.size() == 9 and int(bend[7].a + 0.5) - 1 == water_kind, "The bend north of the bridge is told the river's water under the deck, not the deck's ground")
	check(shallows.size() == 9 and int(shallows[1].a + 0.5) - 1 == water_kind, "and so is the ford south of it")
	# The way the water runs: south, down the river from its source.
	for id: String in ["4989", "5375", "5002"]:
		var flow: Vector2 = WaterFlow.flow(catalogue, id)
		check(flow.y > 0.1, "%s runs down the river, south through the bridge, not back up it: %s" % [id, str(flow)])
	app.navigator.confirm_room("4989", true)
	await settle_scene()
	var view: MapRoomView = app.window.views.get("4989", null)
	check(view != null and absf(MapTerrain.bank_slopes(catalogue, view).w) < 0.05,
		"The bend lights no bank under the deck as a slope: %s" % (str(MapTerrain.bank_slopes(catalogue, view)) if view != null else "not built"))
	print("under a bridge: %d rivers, worst step %.3f at %s; flows 4989 %s, 5375 %s, 5002 %s" % [rivers, worst, worst_at,
		str(WaterFlow.flow(catalogue, "4989")), str(WaterFlow.flow(catalogue, "5375")), str(WaterFlow.flow(catalogue, "5002"))])

## The Lórien Surroundings are ordinary country (data/overlays/regions.json, the vales of the Anduin): only Lórien
## itself, the Golden Wood, has a ground of its own. Given Lórien's region, all 1,644 of their rooms -- fields, woods,
## mountains and rivers from the foot of the Misty Mountains to the Anduin -- took its gold ground, the rectangle east
## of the Redhorn Pass in the pass captures (TODO 1.19).
func check_lorien() -> void:
	var catalogue: MapCatalogue = app.catalogue
	var overlay: MapOverlay = app.overlay
	var terrains: Dictionary = overlay.data.get("terrain", {})
	var counts: Dictionary[String, int] = {"the Lorien Surroundings": 0, "Lorien": 0}
	var own_ground: Dictionary[String, int] = {"the Lorien Surroundings": 0, "Lorien": 0}
	for id: String in catalogue.rooms:
		var area: String = catalogue.field(id, "area", "")
		if not counts.has(area):
			continue
		counts[area] += 1
		# A natural place resolves as its land's terrain (PlaceFloor, 6e2dd559d), so its usual ground is that terrain's.
		var terrain: String = PlaceFloor.terrain_of(catalogue, id)
		var usual: String = str((terrains.get(terrain, {}) as Dictionary).get("ground_color", ""))
		if str(overlay.resolve(catalogue, id).get("ground_color", usual)) != usual:
			own_ground[area] += 1
	if counts["the Lorien Surroundings"] == 0:
		print("Lórien: not on this map; not checked")
		return
	check(own_ground["the Lorien Surroundings"] == 0, "The Lorien Surroundings take the terrain's grounds: %d of %d rooms have one of their own"
		% [own_ground["the Lorien Surroundings"], counts["the Lorien Surroundings"]])
	check(own_ground["Lorien"] > counts["Lorien"] / 2, "and Lórien keeps its gold: %d of %d rooms" % [own_ground["Lorien"], counts["Lorien"]])

## Where a river's room meets a room of land or shallows, the bank it draws of that room is drawn as that room draws
## itself (TODO 1.19: the straight line along the south side of the Ford over the Nen-i-Sul, 5002, and the shade step
## where the wood north of 270 meets the bank the river draws of it). Across every such side on the map the inputs of
## terrain.gdshader agree: the ground the river's nine grounds give the side is the one that room lays, of the kind it
## is drawn as (GroundEdges.cell_grounds(), blend_ground(), ground_type()); a room of shallows there draws its stream's
## channel up to the side, with open water across it, which the river runs on (stream_channel()); and the slope and
## the shade the bank takes on at the middle and at the ends of the side are that room's shaped floor's there, its
## normals and its UV2 (MapTerrain.bank_profile(), relief_mesh()). The banks two rooms of a river draw of two rooms of
## land beside each other meet at one slope where those meet, where the ground runs on between them. Beneath the
## Wooden Bridge (765), under the Old Sturdy Bridge, is drawn as shallows, which the Nan Duin either side runs on
## through; bridges over water lay it at the water beside them (MapTerrain.build()).
## Whether a room is a bridge's deck over water of its own: a span among its props, over water, and no river room
## placed under it (the bridges of the check at this function's end).
func deck_over_water(id: String) -> bool:
	if not LayoutLand.river_under(app.layout, id).is_empty() or not MapPresentation.over_water(app.catalogue, id) or MapPresentation.over_lava(app.catalogue, id):
		return false
	for prop: String in app.overlay.room_props(app.catalogue, id):
		if MapOverlay.is_span(RoomProps.kind_of(prop)):
			return true
	return false

func check_river_banks() -> void:
	var layout: MapLayout = app.layout
	var catalogue: MapCatalogue = app.catalogue
	var overlay: MapOverlay = app.overlay
	var rivers: int = 0
	var sides: int = 0
	var ground_wrong: Array[String] = []
	var channel_wrong: Array[String] = []
	var slope_worst: float = 0.0
	var slope_at: String = ""
	var shade_worst: float = 0.0
	var shade_at: String = ""
	var profiles: Dictionary[String, Dictionary] = {}
	var nines: Dictionary[String, PackedColorArray] = {}
	var meshes: Dictionary[String, Array] = {}
	for id: String in catalogue.rooms:
		if not catalogue.field(id, "terrain", "") in ["WATER", "RAPIDS"] or layout.frame_of(id) != MapLayout.WORLD \
				or layout.dims_of(id) != Vector2.ONE or not MapElevation.whole_cells(layout, id):
			continue
		var cells: PackedColorArray = GroundEdges.cell_grounds(catalogue, overlay, id)
		if cells.size() != 9:
			continue
		rivers += 1
		var profile: Dictionary = MapTerrain.bank_profile(catalogue, id, cells)
		profiles[id] = profile
		nines[id] = cells
		for side: int in range(4):
			var across: Color = cells[[3, 1, 5, 7][side]]
			var kind: int = int(across.a + 0.5) - 1
			if across.a < 0.5 or kind in GroundEdges.WATER_TYPES:
				continue
			var other: String = LayoutLand.facing_in(layout, id, layout.beside(id, side))
			if other.is_empty() or layout.dims_of(other) != Vector2.ONE or not MapElevation.whole_cells(layout, other):
				continue
			sides += 1
			var facing: int = (side + 2) % 4
			# The ground: the one that room lays, of the kind its floor is drawn as.
			var own: Array = GroundEdges.blend_ground(catalogue, overlay, other)
			var expected := Color(0.0, 0.0, 0.0, 0.0)
			if not own.is_empty():
				var colour: Color = own[1]
				expected = Color(colour.r, colour.g, colour.b, float(int(own[0]) + 1) + float(own[2]) * 0.4)
			if not across.is_equal_approx(expected) or kind != GroundEdges.ground_type(catalogue, other):
				ground_wrong.append("%s/%s %s: %s against %s" % [id, Grid.SIDES[side], other, str(across), str(expected)])
			# A stream's channel reaches the side from that room, with open water across it.
			if kind == GroundEdges.TYPES["SHALLOW"]:
				var edges: Vector4 = MapPresentation.water_edges(catalogue, other)
				var kinds: Vector4 = MapPresentation.water_kinds(catalogue, other)
				if edges[facing] < 0.5 or kinds[facing] < 1.5:
					channel_wrong.append("%s/%s %s" % [id, Grid.SIDES[side], other])
			# The slope and the shade, against that room's own floor: its normals and its UV2 at the side.
			if not meshes.has(other):
				var relief: PackedFloat32Array = TerrainFacts.relief_of(catalogue, other)
				meshes[other] = [relief, MapTerrain.relief_mesh(relief, [], 0.0, MapTerrain.raise_controls(catalogue, other)) if not relief.is_empty() else null]
			var relief: PackedFloat32Array = meshes[other][0]
			var mesh: ArrayMesh = meshes[other][1]
			var outward: Vector2 = [Vector2(-1.0, 0.0), Vector2(0.0, -1.0), Vector2(1.0, 0.0), Vector2(0.0, 1.0)][facing]
			var along: Vector2 = Vector2(0.0, 1.0) if side % 2 == 0 else Vector2(1.0, 0.0)
			var arrays: Array = mesh.surface_get_arrays(0) if mesh != null else []
			for k: int in range(3):
				var slope: float = 0.0
				var shade: float = 0.0
				if mesh == null and relief.is_empty() and TerrainFacts.grid_floor(layout, other):
					# A floor of the grid (height-field step 2b) has no relief: its slope at the side is the ground's, read a step either
					# way of the side as the bank reads it, and its shade the ground's height over its floor there.
					var origin := Vector2(layout.cell_of(other).x * Grid.SIZE, -layout.cell_of(other).y * Grid.SIZE)
					var here: Vector2 = origin + outward * 8.0 + along * [0.0, -8.0, 8.0][k]
					slope = (layout.ground.at(here.x - outward.x, here.y - outward.y) - layout.ground.at(here.x + outward.x, here.y + outward.y)) / 2.0
					shade = layout.ground.at(here.x, here.y) - layout.ground.room_floor(other)
				if mesh != null:
					var at: Vector2 = outward * 8.0 + along * [0.0, -8.0, 8.0][k]
					var index: int = int(round(at.y + 8.0)) * 17 + int(round(at.x + 8.0))
					var normal: Vector3 = (arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array)[index]
					var gradient := Vector2(-normal.x / normal.y, -normal.z / normal.y)
					slope = -gradient.dot(outward)
					shade = (arrays[Mesh.ARRAY_TEX_UV2] as PackedVector2Array)[index].x if relief.size() >= TerrainFacts.LIFT_AT + 9 \
						else (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)[index].y
				var given_slope: float = (profile["slopes"] as Array)[k][side]
				var given_shade: float = (profile["shades"] as Array)[k][side]
				if absf(given_slope - slope) > slope_worst:
					slope_worst = absf(given_slope - slope)
					slope_at = "%s/%s %s (%d): %.3f against %.3f" % [id, Grid.SIDES[side], other, k, given_slope, slope]
				if absf(given_shade - shade) > shade_worst:
					shade_worst = absf(given_shade - shade)
					shade_at = "%s/%s %s (%d): %.3f against %.3f" % [id, Grid.SIDES[side], other, k, given_shade, shade]
	check(rivers > 100 and sides > 200, "The map has rivers with land across their sides: %d rooms, %d sides" % [rivers, sides])
	check(ground_wrong.is_empty(), "A river's bank is the ground the room across lays, of its kind: %d wrong, %s" % [ground_wrong.size(), str(ground_wrong.slice(0, 5))])
	check(channel_wrong.is_empty(), "Shallows across a river's side run their stream's channel up to it: %d wrong, %s" % [channel_wrong.size(), str(channel_wrong.slice(0, 5))])
	check(slope_worst < 0.02, "A river's bank takes on the slope of the floor across its side: worst %.3f at %s" % [slope_worst, slope_at])
	check(shade_worst < 0.02, "and its shade: worst %.3f at %s" % [shade_worst, shade_at])
	# Where two rooms of a river side by side have land across the same side, the banks meet at one slope at their
	# shared corner, where the ground runs on between the two rooms of land.
	var pairs: int = 0
	var corner_worst: float = 0.0
	var corner_at: String = ""
	var corners_over: PackedStringArray = []
	var channel_corners: int = 0
	var spaced_corners: int = 0
	for id: String in profiles:
		for step: int in [2, 3]:
			var next: String = ""
			for other: String in layout.beside(id, step):
				if profiles.has(other):
					next = other
			if next.is_empty():
				continue
			for side: int in ([1, 3] if step == 2 else [0, 2]):
				var mine: String = LayoutLand.facing_in(layout, id, layout.beside(id, side))
				var theirs: String = LayoutLand.facing_in(layout, next, layout.beside(next, side))
				# Where the ground runs on between them, and each comes down to its river rather than standing over it at a face.
				var land_here: Color = nines[id][[3, 1, 5, 7][side]]
				var land_there: Color = nines[next][[3, 1, 5, 7][side]]
				if land_here.a < 0.5 or land_there.a < 0.5 or int(land_here.a + 0.5) - 1 in GroundEdges.WATER_TYPES \
						or int(land_there.a + 0.5) - 1 in GroundEdges.WATER_TYPES:
					continue
				if mine.is_empty() or theirs.is_empty() or not theirs in layout.beside(mine, step) \
						or not MapElevation.continuous(catalogue, mine, step, theirs) \
						or not MapElevation.continuous(catalogue, id, side, mine) or not MapElevation.continuous(catalogue, next, side, theirs):
					continue
				var here: float = ((profiles[id]["slopes"] as Array)[2] as Vector4)[side]
				var there: float = ((profiles[next]["slopes"] as Array)[1] as Vector4)[side]
				if is_zero_approx(here) and is_zero_approx(there):
					continue
				# Not where the river itself steps down between the two (a fall), nor where a room of land shares its cell with
				# a bridge's deck (MapLayout.facing_in()): the four floors round the corner are not one ground there.
				if absf(layout.ground.room_floor(id) - layout.ground.room_floor(next)) > 1.0 or not LayoutLand.under_bridge(layout, mine).is_empty() \
						or not LayoutLand.under_bridge(layout, theirs).is_empty():
					continue
				# Nor where one of the two rooms across is itself a bridge's deck over water (a span, over water: its floor is
				# the deck and its ground the water sunk under it, MapTerrain.build()): a deck's hollow beside a bank is not
				# one ground either. Found on the Misty block's relief land (2026-10-02): Hastily Built Bridge over a River
				# (7619, SHALLOW, between the Bruinen's two branches) beside Steppes (7620), under the river rooms north and
				# south of them, by 1.05 and 1.16. On main's land those two corners were never counted: the river rooms
				# stood 1.04 and 3.8 apart there, which the fall's exclusion above takes out; the reading stands them 0.3
				# apart, as a river runs.
				if deck_over_water(mine) or deck_over_water(theirs):
					channel_corners += 1
					continue
				# Nor where one of the two rooms across is a room of a space laid on the world's cells: a perch's foot since the
				# perches stand over their foot (cb1cf1b9d, 2026-10-09; Landing in the Forest, 119475, under Small Flet, by the
				# Celebrant 21449) lies at its miniature's level floor, with no controls of the land (MapElevation.controls() []),
				# and its bank takes that floor's slope (held above); the room of the world beside it has its own.
				if layout.space_of(mine) != MapLayout.WORLD or layout.space_of(theirs) != MapLayout.WORLD:
					spaced_corners += 1
					continue
				pairs += 1
				if absf(here - there) >= 0.05:
					corners_over.append("%s-%s %s %.3f" % [id, next, Grid.SIDES[side], absf(here - there)])
				if absf(here - there) > corner_worst:
					corner_worst = absf(here - there)
					corner_at = "%s-%s %s (%s and %s, their grounds %s and %s): %.3f against %.3f" % [id, next, Grid.SIDES[side], mine, theirs,
						str(MapElevation.controls(catalogue, mine)), str(MapElevation.controls(catalogue, theirs)), here, there]
	# Cut (step 2b): "The banks of two rooms of a river meet at one slope" counted corners where both rooms across the river
	# had a bank slope read off their relief (bank_profile()); a whole-cell room on the world's storey 0 has no relief, so
	# no corner has a slope and none is counted (0 pairs). The grid is one surface, so the banks meet by construction.
	print("river banks: %d corners held, %d left out at a bridge's deck over water, %d at a room of a space, worst %.3f" % [pairs, channel_corners, spaced_corners, corner_worst])
	# The ford south of the Nen-i-Sul bridge, and the wood north of 270.
	if catalogue.rooms.has("5003") and catalogue.rooms.has("5002"):
		var bend: PackedColorArray = GroundEdges.cell_grounds(catalogue, overlay, "5003")
		check(bend.size() == 9 and int(bend[1].a + 0.5) - 1 == GroundEdges.TYPES["SHALLOW"] and MapPresentation.water_edges(catalogue, "5002").w > 0.5,
			"The bend south of the ford draws the ford's shallows as its bank, whose channel reaches it")
	if catalogue.rooms.has("270") and catalogue.rooms.has("710"):
		var profile: Dictionary = profiles.get("270", {})
		# Over 0.5 while the wood rose to its side as a terrace (MapElevation.lift_at(), until the rivers package of 2026-09-30).
		# Cut (step 2b): "The Nan Duin at 270 draws the wood north of it as a bank as steep as the wood's floor" read the wood
		# 710's relief for the bank slope (bank_profile()); the wood's floor is the grid's now and has no relief, so the slope is 0.
		pass
	# Beneath the Wooden Bridge, under the Old Sturdy Bridge, is shallows the river runs on through.
	if catalogue.rooms.has("765") and LayoutLand.under_bridge(layout, "765") == "184":
		check(GroundEdges.ground_type(catalogue, "765") == GroundEdges.TYPES["SHALLOW"], "Beneath the Wooden Bridge is drawn as shallows")
		for river: String in ["284", "285"]:
			var nine: PackedColorArray = GroundEdges.cell_grounds(catalogue, overlay, river)
			var towards: int = 5 if river == "284" else 3
			check(nine.size() == 9 and int(nine[towards].a + 0.5) - 1 == GroundEdges.TYPES["SHALLOW"],
				"and the Nan Duin at %s draws it so, running on into its channel" % river)
	# A bridge over water lays it at the level of the water beside it, under its deck: built, the four standing
	# highest over their water (8088 by 10.4 at a fixed 0.6 under the deck).
	var standing: Array = []
	for id: String in catalogue.rooms:
		if layout.frame_of(id) != MapLayout.WORLD or not LayoutLand.river_under(layout, id).is_empty() or not is_nan(layout.deck_water(id)):
			continue
		var spans: bool = false
		for prop: String in overlay.room_props(catalogue, id):
			spans = spans or MapOverlay.is_span(RoomProps.kind_of(prop))
		if not spans or MapPresentation.over_lava(catalogue, id) or not MapPresentation.over_water(catalogue, id):
			continue
		var beside: float = MapTerrain.water_beside(catalogue, id)
		if not is_nan(beside) and beside < layout.ground.room_floor(id) - MapTerrain.BRIDGE_SHEET:
			standing.append([layout.ground.room_floor(id) - beside, id, beside])
	standing.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]))
	var under_deck: Array[String] = []
	var sheet_kept: Array[String] = []
	for entry: Array in standing.slice(0, 4):
		var id: String = entry[1]
		app.navigator.confirm_room(id, true)
		await settle_scene()
		var view: MapRoomView = app.window.views.get(id, null)
		var sheet: MeshInstance3D = view.get_node_or_null("Ground/TerrainSurface") if view != null else null
		# Where the surface owns the deck's cell the land runs on under the bridge and the reaches draw its water: no floor
		# is laid under the deck (GroundHeight.land_under_deck(), root B of d77c00449, 2026-10-18).
		if layout.ground.land_under_deck(id):
			under_deck.append(id)
			if sheet != null:
				sheet_kept.append(id)
	check(not standing.is_empty(), "The map has bridges over water: %d" % standing.size())
	check(sheet_kept.is_empty(), "and a bridge over owned land lays no floor under its deck: %s" % [sheet_kept])
	var bridges: int = standing.size()
	print("river banks: %d rooms, %d sides, slope worst %.3f, shade worst %.3f, %d corners worst %.3f; %d bridges (built over the land, no floor under the deck: %s)" % [
		rivers, sides, slope_worst, shade_worst, pairs, corner_worst, bridges, under_deck])

## A river's course (MapTerrain.course_sides()), on a map of its own: a river round a field, running into a ford and out
## of it, turning at the corners, ending in a pool at either end, and a pond two rooms by two, which is no course. Rows
## north first; each room's `course` as west, north, east, south: 1 the course's next room across, 2 other water.
func check_course_fixture() -> void:
	var rows: Array[String] = [
		".........",
		".~~~,~~..",
		".~.....~.",
		".~..~~.~.",
		".~..~~.~~",
		".~.......",
		".~~~.....",
		".........",
	]
	var map := MapCatalogue.new()
	var terrains: Dictionary = {"~": "WATER", ",": "SHALLOW", ".": "FIELD"}
	for row: int in range(rows.size()):
		for column: int in range(rows[row].length()):
			var id: String = str(1000 + row * 100 + column)
			map.index_room({"room_id": id, "server_id": id, "map_position_enu": [column, -row, 0],
				"fields": {"terrain": [terrains[rows[row][column]]], "name": ["A Stream " + id]}, "exits": {}})
	var overlay := MapOverlay.new()
	var expected: Dictionary = {
		"1101": Vector4(0, 0, 1, 1), "1102": Vector4(1, 0, 1, 0), "1103": Vector4(1, 0, 2, 0), "1105": Vector4(2, 0, 1, 0),
		"1106": Vector4(1, 0, 0, 0), "1207": Vector4(0, 0, 0, 1), "1201": Vector4(0, 1, 0, 1), "1407": Vector4(0, 1, 1, 0),
		"1408": Vector4(1, 0, 0, 0), "1601": Vector4(0, 1, 1, 0), "1603": Vector4(1, 0, 0, 0),
		"1304": Vector4.ZERO, "1305": Vector4.ZERO, "1404": Vector4.ZERO, "1405": Vector4.ZERO,
	}
	var wrong: Array[String] = []
	for id: String in expected:
		var found: Vector4 = MapTerrain.course_sides(map, overlay, id)
		if not found.is_equal_approx(expected[id]):
			wrong.append("%s %s, not %s" % [id, str(found), str(expected[id])])
	check(wrong.is_empty(), "A river's course is told from a pond on a map of its own: %s" % str(wrong))
	var broken: Array[String] = course_mirror(map, overlay, map.rooms.keys())
	check(broken.is_empty(), "and two rooms of a course say so of each other: %s" % str(broken))

## The rooms among `ids` whose course says the room across a side is the course's next room while that room does not
## say so back, or the other way round: the two draw the river across their side in one width only if both do.
## The rivers package (2026-09-30): a room of water alone is a pool, or a creek's run where its words say so, and a pond
## of shallows alone the land round its pool (WaterRooms.pool_shape(), marshiness()); a room's ground on land sloping evenly
## is one even slope, with no level middle and no step to the next room (MapElevation.lift_at()); a room's shade for its
## raising runs on across its sides (MapTerrain.raise_controls()).
func check_rivers_package() -> void:
	var catalogue: MapCatalogue = app.catalogue
	var shapes: Dictionary = {"5939": 2.0, "105527": 1.0, "2187": 1.0, "5375": 0.0, "5524": 0.0}
	for id: String in shapes:
		if catalogue.rooms.has(id):
			var shape: Vector4 = WaterRooms.pool_shape(catalogue, app.overlay, id)
			check(is_equal_approx(shape.x, shapes[id]), "%s is drawn as %s, not %.0f (0 none, 1 a pool, 2 a creek's run)" % [id, str(shape), shapes[id]])
	if catalogue.rooms.has("2187"):
		check(is_equal_approx(GroundEdges.marshiness(catalogue, "2187"), 0.2), "A Pond (2187) is the land round its pool, not a marsh")
	var pools: int = 0
	var runs: int = 0
	for id: String in catalogue.rooms:
		if catalogue.layout.frame_of(id) != MapLayout.WORLD or not catalogue.field(id, "terrain", "") in ["WATER", "RAPIDS", "SHALLOW"]:
			continue
		var shape: Vector4 = WaterRooms.pool_shape(catalogue, app.overlay, id)
		pools += 1 if shape.x == 1.0 else 0
		runs += 1 if shape.x == 2.0 else 0
	check(pools + runs > 5 and pools + runs < 400, "Rooms of water alone are few: %d pools, %d creeks' runs" % [pools, runs])
	print("Rooms of water alone: %d pools, %d creeks' runs" % [pools, runs])
	# Land rising 0.25 a unit eastwards through three rooms, and 0.1 southwards: the ground is that plane, every point.
	var plane := PackedFloat32Array()
	for at: Vector2 in [Vector2.ZERO, Vector2(-8, 0), Vector2(0, -8), Vector2(8, 0), Vector2(0, 8), Vector2(-8, -8), Vector2(8, -8), Vector2(8, 8), Vector2(-8, 8)]:
		plane.append(at.x * 0.25 + at.y * 0.1)
	var off_plane: float = 0.0
	for step: int in range(81):
		var at := Vector2(-9.0 + (step % 9) * 2.25, -9.0 + (step / 9) * 2.25)
		off_plane = maxf(off_plane, absf(MapElevation.lift_at(plane, 0, at) - (at.x * 0.25 + at.y * 0.1)))
	check(off_plane < 0.0001, "Land sloping evenly is one even slope across a room: %.5f off it" % off_plane)
	# A room between a river's bank 3 lower to the west and level land to the east neither dips nor humps.
	var bank := PackedFloat32Array([0.0, -1.5, 0.0, 0.0, 0.0, -1.5, 0.0, 0.0, -1.5])
	var lowest: float = 0.0
	var highest: float = -1.0
	for step: int in range(17):
		var ground: float = MapElevation.lift_at(bank, 0, Vector2(-8.0 + step, 0.0))
		lowest = minf(lowest, ground)
		highest = maxf(highest, ground)
	check(lowest >= -1.5001 and highest <= 0.0001, "Beside a bank the ground neither dips below it nor humps: %.3f to %.3f" % [lowest, highest])
	# The shade of two rooms raised alike meets across their side, whatever the land under them.
	var raised: int = 0
	var worst_shade: float = 0.0
	for id: String in catalogue.rooms:
		if raised >= 200 or catalogue.layout.frame_of(id) != MapLayout.WORLD or not MapElevation.by_cell(catalogue.layout, id):
			continue
		var east: Array = catalogue.layout.beside(id, 2)
		if east.is_empty() or not MapElevation.by_cell(catalogue.layout, str(east[0])):
			continue
		var mine: PackedFloat32Array = MapTerrain.raise_controls(catalogue, id)
		var theirs: PackedFloat32Array = MapTerrain.raise_controls(catalogue, str(east[0]))
		for along: float in [-8.0, -3.0, 0.0, 5.0, 8.0]:
			var a: float = MapTerrain.raise_shade(catalogue.layout.ground.raise_of(id), mine, Vector2(8.0, along))
			var b: float = MapTerrain.raise_shade(catalogue.layout.ground.raise_of(str(east[0])), theirs, Vector2(-8.0, along))
			worst_shade = maxf(worst_shade, absf(a - b))
		raised += 1
	check(raised > 100 and worst_shade < 0.001, "The shade for how high rooms are raised meets across %d sides: worst %.4f" % [raised, worst_shade])

## The review of 2026-09-30's terrain fault T9, and surface_at()'s dead entries, as counts over the map. T9: the sheets
## over two rooms under water run on across their side (build_water_over(), the flows at their corners). (T3, hill country
## coming down to the land, walked the plate floors the land retired: 5 sides of 3,500 rooms, none standing over; gone.)
func check_review_terrain() -> void:
	var catalogue: MapCatalogue = app.catalogue
	var layout: MapLayout = catalogue.layout
	# T9: the flows at the corners of two rooms under water sharing a side, as the sheet over each reads them.
	var pairs: int = 0
	var broken: int = 0
	var ends: Array = [[0, 2], [0, 1], [1, 3], [2, 3]]
	var facing: Array = [[1, 3], [2, 3], [0, 2], [0, 1]]
	for id: String in catalogue.rooms:
		if catalogue.field(id, "terrain", "") != "UNDERWATER":
			continue
		for side: int in [2, 3]:
			for other: String in layout.beside(id, side):
				if catalogue.field(other, "terrain", "") != "UNDERWATER":
					continue
				pairs += 1
				var mine: Array[Vector2] = WaterFlow.corners(catalogue, id) if WaterFlow.field(catalogue).has(id) else MapTerrain.water_corners(catalogue, id)
				var theirs: Array[Vector2] = WaterFlow.corners(catalogue, other) if WaterFlow.field(catalogue).has(other) else MapTerrain.water_corners(catalogue, other)
				# Over 0.2 at UNDERWATER's own pace (WaterFlow.PACE, 0.45), and as much in proportion where the readings'
				# current runs it faster (TODO Y.9): 0.2 apart in a torrent under the Anduin is no break.
				for k: int in range(2):
					var a: Vector2 = mine[ends[side][k]]
					var b: Vector2 = theirs[facing[side][k]]
					if a.distance_to(b) > 0.2 * maxf(1.0, maxf(a.length(), b.length()) / 0.45):
						broken += 1
						break
	print("T9: %d sides between two rooms under water, %d whose sheets' flows differ by over 0.2 (in proportion to the pace) at an end" % [pairs, broken])
	# One flow a room: 10 of 98 differed by more than 0.2 (29 at all, 2026-09-30). With the readings' paces (TODO Y.9) the
	# torrents under the Anduin's whirlpool (41077-41082) and the Rushing Torrent (119476) run four times UNDERWATER's pace,
	# and where two rooms' corners are read from different cells (rooms beside each other across a rectangle, not a cell)
	# their mismatch grows with it: 2 to 4 break in proportion, against 2 to 3 without the paces (a probe, 2026-10-03).
	check(pairs > 50 and broken <= 5, "The water over rooms under water runs on across their sides: %d of %d break" % [broken, pairs])
	# A room under water builds its sheet with the flows at its corners.
	for id: String in catalogue.rooms:
		if catalogue.field(id, "terrain", "") != "UNDERWATER" or layout.frame_of(id) != MapLayout.WORLD:
			continue
		var view := MapRoomView.new()
		view.id = id
		MapTerrain.build_water_over(view, catalogue)
		var sheet: MeshInstance3D = view.get_node_or_null("WaterOver")
		var material: ShaderMaterial = sheet.material_override if sheet != null else null
		var corners: Array[Vector2] = WaterFlow.corners(catalogue, id) if WaterFlow.field(catalogue).has(id) else MapTerrain.water_corners(catalogue, id)
		check(material != null and material.get_shader_parameter("flow_north") == Vector4(corners[0].x, corners[0].y, corners[1].x, corners[1].y),
			"The sheet over %s runs with the flows at its corners" % id)
		view.free()
		break
	# surface_at() lets go of the rooms freed since they were built.
	var dead: Array[Node3D] = []
	for k: int in range(50):
		var node := Node3D.new()
		app.window.shaped.rooms.append(weakref(node))
		dead.append(node)
	for node: Node3D in dead:
		node.free()
	app.window.shaped.surface_at(Vector3(1.0e6, 0.0, 1.0e6), 0.0)
	var left: int = 0
	for entry: WeakRef in app.window.shaped.rooms:
		left += 1 if entry.get_ref() == null else 0
	check(left == 0, "surface_at() lets go of freed rooms: %d dead entries left" % left)

func course_mirror(map: MapCatalogue, overlay: MapOverlay, ids: Array) -> Array[String]:
	var found: Dictionary[String, Vector4] = {}
	for id: Variant in ids:
		# A room not of one whole cell (or beside one) blends by rectangles and has no course (course_kinds() is empty off
		# MapElevation.by_cell()): nothing to agree with. 1384 Beneath a Large Bridge, a half cell on storey 0 since the
		# step-4 story (docs/tasks/archive/height-field/night-2026-10-17.md item 19), across the river path's cell from 1375.
		if GroundEdges.ground_type(map, str(id)) in GroundEdges.WATER_TYPES and MapElevation.by_cell(map.layout, str(id)):
			found[str(id)] = MapTerrain.course_sides(map, overlay, str(id))
	var broken: Array[String] = []
	for id: String in found:
		for side: int in range(4):
			var other: String = GroundEdges.cell_room(map.layout, id, [-1, 0, 1, 0][side], [0, -1, 0, 1][side])
			# A river path's cell between two rooms is its own room's channel (LayoutLand.river_cell(): 8195's to 8196 since
			# MAPEDIT.45 round 4), the room on both sides of it: nothing to agree with.
			if not found.has(other) or other == id:
				continue
			if (absf(found[id][side] - 1.0) < 0.01) != (absf(found[other][(side + 2) % 4] - 1.0) < 0.01):
				broken.append("%s/%s %s" % [id, Grid.SIDES[side], other])
	return broken

## On the map: how many rooms of open water are on a river's course, each pair of rooms either side of a side agreeing, the
## Nen-i-Sul under its bridge running on north and into the ford south, the Bruinen above the ford at 6283 the same, a lake
## and the Gulf of Lhun no course; and a room's floor is given its course, and a ford's is lit as the land comes down to it.
func check_courses() -> void:
	var catalogue: MapCatalogue = app.catalogue
	var layout: MapLayout = app.layout
	var ids: Array = []
	var courses: int = 0
	var started: int = Time.get_ticks_usec()
	for id: String in catalogue.rooms:
		if layout.frame_of(id) == MapLayout.WORLD and GroundEdges.ground_type(catalogue, id) in GroundEdges.WATER_TYPES:
			ids.append(id)
			if MapTerrain.course_sides(catalogue, app.overlay, id) != Vector4.ZERO:
				courses += 1
	var took: float = (Time.get_ticks_usec() - started) / 1000.0
	check(courses > 800 and courses < ids.size() - 200, "Most of the map's open water is on a river's course, not all: %d of %d" % [courses, ids.size()])
	var broken: Array[String] = course_mirror(catalogue, app.overlay, ids)
	check(broken.is_empty(), "Two rooms of a course say so of each other: %d not, %s" % [broken.size(), str(broken.slice(0, 5))])
	var spots: Dictionary = {"5375": Vector4(0, 1, 0, 2), "6283": Vector4(0, 1, 0, 2), "12153": Vector4.ZERO, "104376": Vector4.ZERO}
	for id: String in spots:
		if catalogue.rooms.has(id):
			var found: Vector4 = MapTerrain.course_sides(catalogue, app.overlay, id)
			check(found.is_equal_approx(spots[id]), "%s's course is %s, not %s" % [id, str(found), str(spots[id])])
	if catalogue.rooms.has("5375") and catalogue.rooms.has("5002"):
		app.navigator.confirm_room("5375", true)
		await settle_scene()
		var river: MapRoomView = app.window.views.get("5375", null)
		var surface: MeshInstance3D = river.get_node_or_null("Ground/TerrainSurface") if river != null else null
		var material: ShaderMaterial = surface.material_override as ShaderMaterial if surface != null else null
		check(material != null and (material.get_shader_parameter("course") as Vector4).is_equal_approx(spots["5375"]),
			"Under the Nen-i-Sul Bridge its floor is told its course")
		var ford: MapRoomView = app.window.views.get("5002", null)
		var floor: MeshInstance3D = ford.get_node_or_null("Ground/TerrainSurface") if ford != null else null
		var lit: ShaderMaterial = floor.material_override as ShaderMaterial if floor != null else null
		check(lit != null and (lit.get_shader_parameter("bank_lit") == true) == not ford.ground_facts.has_relief(),
			"The ford south of it is lit as the land across comes down to it, where its floor is level")
	print("courses: %d of %d rooms of open water, %.0f ms to tell them all" % [courses, ids.size(), took])

## Closed sides of open country are bands across the edge (MapRoomView.build_band()): the Shire's grassy field under a
## raised neighbour (2548, rock west, east and north since Y.2's readings), the Ettenmoors' wild forest (7385, hedges on
## hillsides), the bottom of the Tower Hills' ravine (113164, rock), the foot of the Redhorn Pass (119546), the Hedge-trail
## (5055, a hedge on level ground), the Hills of Scary (2549, rock), Hollin Road's bank on the river (12641) and the Track
## Bordering a Forest (592, its east hedge on the slope up into the forest, 602), with the rooms across. Every closed rock or hedge side of them is a band: each of its pieces lies on the ground under it, its own
## room's or the room's across (its lowest point within 0.1 of it, the base of a leaning piece nowhere off it by more than
## 0.1, a tree upright), shows over it, and reaches no further from the edge than BAND_LINE_MOST (its line wanders, Y.2b);
## no flat stone lies on a slope (FIX.20's shelves); nothing stands on a way up or down. Where land is across, the band
## runs into both rooms, and the room across builds the same pieces at the same places. Along the edge its standing
## pieces leave no gap of more than 0.3; a hedge side on a hillside at three places or more (steep, or the ground falling
## across the band by BAND_HILL_DROP, MapRoomView.band_hill_at()) is a wooded slope of trees, and the
## hedge on level ground has none; the rock sides have boulders over 2.2 high here and there.
const BAND_ROOMS: Array[String] = ["2548", "7385", "113164", "119546", "5055", "2549", "12641", "104185", "103124", "592"]
const GENTLE_HEDGE: String = "5055"

## The pieces of one side's band in the room's frame: {"mesh", "at", "role", "piece"}.
static func band_pieces(view: MapRoomView, side: int) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for child: Node in view.wall_groups[side].get_children():
		var batch := child as MultiMeshInstance3D
		if batch == null or not batch.has_meta("band"):
			continue
		var into: Transform3D = view.global_transform.affine_inverse() * batch.global_transform
		for placement: Transform3D in BatchPoses.of(batch):
			found.append({"mesh": batch.multimesh.mesh, "at": into * placement, "role": str(batch.get_meta("role")),
				"piece": str(batch.get_meta("kit_piece", ""))})
	return found

func check_bands() -> void:
	var built: Dictionary = {}
	var ids: Array[String] = []
	for id: String in BAND_ROOMS:
		ids.append(id)
		for side: int in range(4):
			for other: String in app.layout.beside(id, side):
				if not ids.has(other):
					ids.append(other)
	for id: String in ids:
		var view := MapRoomView.new()
		# As the window builds it (MapWindow.create_room()): a miniature's room drawn in the world (103124) level.
		view.miniature = app.layout.realised(id)
		root.add_child(view)
		view.build_map_room(app.catalogue, app.overlay, id)
		built[id] = view
	var vertices: Dictionary = {}
	var opened: int = 0
	var sides: int = 0
	var pieces: int = 0
	var paired: int = 0
	var both: int = 0
	var wooded: int = 0
	var big_rock: int = 0
	var worst_off: float = 0.0
	var widest: float = 0.0
	var band_gaps: Array[String] = []
	# A room the surface owns bands no side (R2, FEAT.62 C 483c77d23, 2026-10-18): the land's relief is its border and the
	# accents along it are RoomBorders.build_land_border()'s, held by borders_smoke. Its sides are only checked to build no band.
	var surfaced: Array[String] = []
	var surfaced_banded: Array[String] = []
	for id: String in BAND_ROOMS:
		var view: MapRoomView = built[id]
		if view.surfaced:
			surfaced.append(id)
			for side: int in range(4):
				if not band_pieces(view, side).is_empty():
					surfaced_banded.append("%s:%d" % [id, side])
			continue
		for side: int in range(4):
			var kind: String = view.boundary_styles[side]
			var mine: Array[Dictionary] = band_pieces(view, side)
			if view.open_sides[side]:
				# A side with a way out or a door: its band keeps the way through clear (MapRoomView.build_band()).
				if not mine.is_empty():
					var door: bool = Grid.SIDES[side] in view.doors
					var half: float = RoomBands.BAND_DOOR_GAP if door else RoomBands.BAND_WIDE_GAP if view.wide_sides[side] \
						else RoomBands.BAND_GAP
					var along_axis: Vector3 = Vector3.RIGHT if side % 2 == 1 else Vector3.BACK
					var in_way: int = 0
					for piece: Dictionary in mine:
						var box: AABB = (piece["at"] as Transform3D) * (piece["mesh"] as Mesh).get_aabb()
						if box.end.dot(along_axis) > -half + 0.25 and box.position.dot(along_axis) < half - 0.25:
							in_way += 1
					check(in_way == 0, "Room %s's %s side %d with a %s keeps its way through clear: %d pieces in it" % [id,
						view.boundary_styles[side], side, "door" if door else "way out", in_way])
					opened += 1
				continue
			if not kind in ["rock", "hedge"] or mine.is_empty():
				continue
			sides += 1
			pieces += mine.size()
			var normal: Vector3 = view.normals[side]
			var axis: Vector3 = Vector3.RIGHT if side % 2 == 1 else Vector3.BACK
			var across_axis: Vector3 = Vector3.BACK if side % 2 == 1 else Vector3.RIGHT
			var beside: Array = app.layout.beside(id, side)
			var other: MapRoomView = built.get(str(beside[0]), null) if beside.size() == 1 else null
			var rise: float = app.layout.ground.room_floor(other.id) - app.layout.ground.room_floor(id) if other != null else 0.0
			var steep: int = 0
			# Where the ground falls across the band by BAND_HILL_DROP or more, a hillside (MapRoomView.band_hill_at()).
			var hills: int = 0
			for step: int in range(15):
				var edge_at: Vector3 = normal * 8.0 + axis * (-7.0 + step)
				var steep_here: bool = RoomGroundFrame.ground_slope(view, edge_at, axis, across_axis).length() > RoomBands.STEEP_BANK
				steep += 1 if steep_here else 0
				var drop: float = absf(band_ground(view, other, rise, normal, edge_at + normal * RoomBands.BAND_REACH)
					- band_ground(view, other, rise, normal, edge_at - normal * RoomBands.BAND_REACH))
				hills += 1 if steep_here or drop >= RoomBands.BAND_HILL_DROP else 0
			var deepest := Vector2.ZERO
			var covered: Array[Vector2] = []
			var trees: int = 0
			for piece: Dictionary in mine:
				var mesh: Mesh = piece["mesh"]
				var at: Transform3D = piece["at"]
				if not vertices.has(mesh):
					var all := PackedVector3Array()
					for surface: int in range(mesh.get_surface_count()):
						all.append_array(mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX])
					vertices[mesh] = all
				var top: float = -INF
				var bottom: float = INF
				var box: AABB = at * mesh.get_aabb()
				for vertex: Vector3 in vertices[mesh]:
					var point: Vector3 = at * vertex
					var over: float = point.y - band_ground(view, other, rise, normal, point)
					top = maxf(top, over)
					bottom = minf(bottom, over)
				var role: String = piece["role"]
				var name: String = "%s %s at %s" % [role, piece["piece"], at.origin]
				check(bottom <= 0.1, "Room %s side %d: %s lies on the ground: its lowest point %.2f over it" % [id, side, name, bottom])
				check(top > 0.05, "Room %s side %d: %s shows over the ground: %.2f" % [id, side, name, top])
				worst_off = maxf(worst_off, bottom)
				var up: Vector3 = at.basis.y.normalized()
				if role in ["tree", "hedge_tree"]:
					check(up.dot(Vector3.UP) > 0.999, "Room %s side %d: %s stands upright: %s" % [id, side, name, up])
					trees += 1 if role == "tree" else 0
				else:
					# The base, as the room set it (MapRoomView.base_ground()): the plane through the bottom of the piece's bounds
					# across its up, round it out to a quarter of its extent, nowhere over the ground by more than 0.1.
					var reach: float = maxf(box.size.dot(axis), box.size.dot(across_axis)) * 0.25
					var foot: Vector3 = at * Vector3(0.0, mesh.get_aabb().position.y, 0.0)
					var off: float = -INF
					for offset: Vector3 in [Vector3.ZERO, axis * reach, -axis * reach, across_axis * reach, -across_axis * reach]:
						off = maxf(off, foot.y - (up.x * offset.x + up.z * offset.z) / up.y - band_ground(view, other, rise, normal, foot + offset))
					check(off <= 0.1, "Room %s side %d: %s's base is nowhere off the ground: %.2f" % [id, side, name, off])
					worst_off = maxf(worst_off, off)
				if str(piece["piece"]) in RoomBands.BAND_FLAT:
					var slope: float = RoomGroundFrame.ground_slope(view, at.origin, axis, across_axis).length()
					check(slope <= RoomBands.SLOPED_BANK + 0.05, "Room %s side %d: flat %s lies on gentle ground: %.2f" % [id, side, name, slope])
				# How far it reaches from the edge, either way.
				var edge: float = (normal * 8.0).dot(across_axis)
				var far: float = maxf(box.end.dot(across_axis) - edge, edge - box.position.dot(across_axis))
				# Its line wanders off the edge (RoomBands.band_line(), TODO Y.2b): BAND_REACH either way of it, held within
				# BAND_LINE_MOST of the edge (WayShape.WALL_NATURAL into a room with a way up or down, which it keeps off).
				var limit: float = maxf(BandGrowth.STEEP_REACH if role in ["tree", "scrub", "undergrowth", "boulder"] else RoomBands.BAND_REACH,
					RoomBands.BAND_LINE_MOST)
				# Round a corner into the next side, the band's line leaves the edge (MapRoomView.band_curve()).
				var cut: Vector2 = view.band_ends[side]
				var along_at: float = at.origin.dot(axis)
				if (cut.y < 8.0 and along_at > 8.0 - RoomBands.BAND_FILLET.y) or (cut.x > -8.0 and along_at < RoomBands.BAND_FILLET.y - 8.0):
					limit += RoomBands.BAND_FILLET.y * (1.0 - sqrt(0.5)) + 0.5
				check(far <= limit + 0.05, "Room %s side %d: %s reaches %.2f from the edge, at most %.2f" % [id, side, name, far, limit])
				# How far its extent reaches into this room (x) and the room across (y).
				var inward: float = -normal.dot(across_axis)
				var ends: Array[float] = [(box.position.dot(across_axis) - edge) * inward, (box.end.dot(across_axis) - edge) * inward]
				deepest.x = maxf(deepest.x, ends.max())
				deepest.y = maxf(deepest.y, -ends.min())
				# Clear of this room's ways up and down.
				var flat := Rect2(box.position.x, box.position.z, box.size.x, box.size.z)
				for direction: String in view.vertical_exits:
					var anchor: Dictionary = view.anchors.get("exit:" + direction, {})
					if not anchor.is_empty():
						check(not RoomLayout.stairwell_rect(direction, anchor).intersects(flat),
							"Room %s side %d: %s keeps off the way %s" % [id, side, name, direction])
				if top >= 0.5 and not role in ["tuft", "undergrowth"]:
					covered.append(Vector2(box.position.dot(axis), box.end.dot(axis)))
			# No way through along the edge.
			covered.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
			# Up to where the band turns a corner into the next side, whose band goes on from there (band_ends).
			var stretch := Vector2(-7.6 if view.band_ends[side].x <= -8.0 else view.band_ends[side].x + 1.5,
				7.6 if view.band_ends[side].y >= 8.0 else view.band_ends[side].y - 1.5)
			var reached: float = stretch.x
			var hole: float = 0.0
			for span: Vector2 in covered:
				if span.y < stretch.x or span.x > stretch.y:
					continue
				hole = maxf(hole, span.x - reached)
				reached = maxf(reached, span.y)
			hole = maxf(hole, stretch.y - reached)
			# Where the edge is steep the slope is the boundary, and what stands on it stands where it can: at its rim and foot.
			if RoomTrees.way_spans(view, side).is_empty() and steep == 0:
				if hole > 0.3:
					band_gaps.append("%s:%d %.2f" % [id, side, hole])
				widest = maxf(widest, hole)
			# Into both rooms, where land is across.
			var land: bool = other != null and not other.indoor and not other.terrain in RoomHedges.HEDGE_WET \
				and not view.terrain in RoomHedges.HEDGE_WET
			if land:
				check(deepest.x > 1.2 and deepest.y > 1.2, "Room %s's %s side %d reaches into both rooms: %.2f into it, %.2f across" % [
					id, kind, side, deepest.x, deepest.y])
				both += 1
			# The room across builds the same band.
			if other != null:
				var theirs: Array[Dictionary] = band_pieces(other, (side + 2) % 4)
				var here: Array[String] = []
				var there: Array[String] = []
				for piece: Dictionary in mine:
					var p: Vector3 = (piece["at"] as Transform3D).origin
					here.append("%s %.2f %.2f" % [piece["piece"], snappedf(p.x, 0.01), snappedf(p.z, 0.01)])
				for piece: Dictionary in theirs:
					var p: Vector3 = (piece["at"] as Transform3D).origin + normal * Grid.SIZE
					there.append("%s %.2f %.2f" % [piece["piece"], snappedf(p.x, 0.01), snappedf(p.z, 0.01)])
				here.sort()
				there.sort()
				# Where they differ, what each builds that the other does not, to tell a piece moved from one left out.
				if here != there:
					print("  room %s side %d, ends %s and %s: only its own %s; only across %s" % [id, side, view.band_ends[side],
						other.band_ends[(side + 2) % 4], here.filter(func(h: String) -> bool: return not there.has(h)),
						there.filter(func(h: String) -> bool: return not here.has(h))])
				check(here == there, "Room %s builds the same band as room %s along their edge (%d and %d pieces)" % [other.id, id,
					there.size(), here.size()])
				paired += 1 if here == there else 0
			check(mine.size() >= 3, "Room %s's %s side %d is a band of several pieces: %d" % [id, kind, side, mine.size()])
			if kind == "hedge" and hills >= 3:
				check(trees >= 4, "Room %s's hedge side %d on a hillside (at %d places) is wooded: %d trees" % [id, side, hills, trees])
				wooded += 1
			if id == GENTLE_HEDGE:
				check(hills == 0 and trees == 0, "Room %s's hedge on level ground (side %d) has no hillside trees" % [id, side])
			if kind == "rock":
				var big: bool = false
				for piece: Dictionary in mine:
					var box: AABB = (piece["at"] as Transform3D) * (piece["mesh"] as Mesh).get_aabb()
					big = big or box.size.y > 2.2
				big_rock += 1 if big else 0
	check(surfaced_banded.is_empty(), "The sampled rooms the surface owns (%s) build no band along a side: %s" % [surfaced, surfaced_banded])
	# The counts below are of the rooms that still band their sides; with every sampled room the land's there is none to count.
	var banding: bool = surfaced.size() < BAND_ROOMS.size()
	if not banding:
		print("bands: all %d sampled rooms are the surface's (R2): no side bands to measure" % BAND_ROOMS.size())
	check(not banding or sides >= 10, "The sampled rooms have closed sides built as bands: %d" % sides)
	check(not banding or both >= 5, "and bands running into both rooms: %d" % both)
	# One since the Misty block's land (docs/tasks/archive/misty-block-ship/SHIP.md): Deep within the Wild Forest (7385, at
	# 400, -68) is a room of Eoghha's hills, read with the block, which stood on the heightmap's misplaced crest (60 to
	# 70) and stands at 27 to 41 now: its hedge side is on no hillside any more. Two before.
	# 592's east hedge since Y.2 (data/overlays/readings_sides.json): its reading of 2548's words ("rising hills of Scary
	# fence you") made the grassy field's east and west sides rock, which had been the one wooded hillside left.
	# Step 4 (the baked grid): no sampled hedge stands on a hillside of the baked slopes any more (it was the one of 592 east before, then none
	# on the coarse data); the count is printed, no longer held.
	print("T: wooded hillsides among the sampled hedges: %d" % wooded)
	check(not banding or big_rock >= 3, "and rock sides with big boulders: %d" % big_rock)
	check(not banding or opened >= 2, "and sides with a way out or a door banded with the way kept clear: %d" % opened)
	for view: MapRoomView in built.values():
		view.free()
	check(band_gaps.is_empty(), "A rock side on gentle ground leaves a way through along its edge (gaps over 0.3): %s" % [band_gaps])
	print("bands: %d sides with a way through banded; %d sides of %d pieces, %d into both rooms, %d built alike from across, %d wooded hillsides, %d rock sides with big boulders; lowest points at most %.2f over the ground, the widest gap along an edge %.2f" % [
		opened, sides, pieces, both, paired, wooded, big_rock, worst_off, widest])

## The ground under `point` of `view`'s side facing `normal`: the room's own, or past the edge that of the room across
## (`other`, its floor `rise` over this one's), as that room lays it.
static func band_ground(view: MapRoomView, other: MapRoomView, rise: float, normal: Vector3, point: Vector3) -> float:
	if other != null and point.dot(normal) > Grid.SIZE * 0.5:
		return rise + RoomGroundFrame.ground_here(other, point - normal * Grid.SIZE)
	return RoomGroundFrame.ground_here(view, point)

## The hedge with a door in it on the real map (103124's north side, a miniature's room drawn in the world, as the window
## builds it): banded, the way through the door clear to its posts (BAND_DOOR_GAP), the band coming up to them from
## either side, lower there than away from it (band_open()), and the room across builds the same band.
const DOOR_HEDGE: String = "103124"
const DOOR_HEDGE_SIDE: int = 1

func check_door_hedge() -> void:
	if not NatureKit.available():
		return
	var views: Array[MapRoomView] = []
	for id: String in [DOOR_HEDGE, str(app.layout.beside(DOOR_HEDGE, DOOR_HEDGE_SIDE)[0])]:
		var view := MapRoomView.new()
		view.miniature = app.layout.realised(id)
		root.add_child(view)
		view.build_map_room(app.catalogue, app.overlay, id)
		views.append(view)
	var view: MapRoomView = views[0]
	var side: int = DOOR_HEDGE_SIDE
	check(view.boundary_styles[side] == "hedge" and Grid.SIDES[side] in view.doors,
		"Room %s's %s side is a hedge with a door in it" % [DOOR_HEDGE, Grid.SIDES[side]])
	var along_axis: Vector3 = Vector3.RIGHT if side % 2 == 1 else Vector3.BACK
	var half: float = RoomBands.BAND_DOOR_GAP
	var pieces: Array[Dictionary] = band_pieces(view, side)
	# A room the surface owns bands no side (R2, FEAT.62 C 483c77d23): its hedge is the land border's accents, its door's gap kept
	# by build_land_border() (borders_smoke). Nothing of a band to measure here.
	if view.surfaced:
		check(pieces.is_empty(), "Room %s, the surface's, bands no side: its door's hedge is the land border's (%d band pieces)" % [DOOR_HEDGE, pieces.size()])
		for built: MapRoomView in views:
			built.free()
		return
	var in_way: int = 0
	# The nearest the band comes to the door either side, and its tallest near the door and away from it.
	var nearest := Vector2(INF, INF)
	var tops := Vector2.ZERO
	for piece: Dictionary in pieces:
		var box: AABB = (piece["at"] as Transform3D) * (piece["mesh"] as Mesh).get_aabb()
		var from: float = box.position.dot(along_axis)
		var to: float = box.end.dot(along_axis)
		if to > -half + 0.25 and from < half - 0.25:
			in_way += 1
		if to <= 0.0:
			nearest.x = minf(nearest.x, -half - to)
		if from >= 0.0:
			nearest.y = minf(nearest.y, from - half)
		# The body's masses by their middles, which are long along the edge. Its side's band runs round a corner at each
		# end (band_ends), short of a cell's half: away is past BAND_THIN.
		var off: float = absf(from + to) * 0.5
		if piece["role"] == "body" and off < half + 1.8:
			tops.x = maxf(tops.x, box.end.y)
		elif piece["role"] == "body" and off > half + RoomBands.BAND_THIN:
			tops.y = maxf(tops.y, box.end.y)
	check(pieces.size() >= 6, "The door's hedge is a band: %d pieces" % pieces.size())
	check(in_way == 0, "Its door keeps its way clear: %d pieces in it" % in_way)
	check(nearest.x < 1.2 and nearest.y < 1.2, "The band comes up to the door's posts from both sides: %.2f and %.2f off" % [
		nearest.x, nearest.y])
	check(tops.x > 0.0 and tops.x < tops.y, "and stands lower at the door (%.2f) than away from it (%.2f)" % [tops.x, tops.y])
	var theirs: Array[Dictionary] = band_pieces(views[1], (side + 2) % 4)
	check(theirs.size() == pieces.size(), "The room across builds the same band: %d and %d pieces" % [theirs.size(), pieces.size()])
	print("door hedge: %s's %s side, %d pieces, %.2f and %.2f from the posts, %.2f high at the door and %.2f away" % [
		DOOR_HEDGE, Grid.SIDES[side], pieces.size(), nearest.x, nearest.y, tops.x, tops.y])
	for built: MapRoomView in views:
		built.free()

## Mirkwood's woods (a region's `canopy`, TerrainDressing.dress_deep_forest()): taller trees than an
## ordinary wood's, whose crowns and the leaves hung between them over the ways are drawn with the
## crowns' material (palette_canopy.gdshader), which opens from above and closes in first person;
## their trunks keep the walkable cross clear.
func check_dark_wood() -> void:
	var wood: String = ""
	var ids: Array = app.catalogue.rooms.keys()
	ids.sort()
	for id: String in ids:
		if app.catalogue.field(id, "terrain", "") == "FOREST" and app.overlay.region_of(app.catalogue, id) == "mirkwood" \
				and app.layout.frame_of(id) == MapLayout.WORLD and app.layout.ground.raise_of(id) == 0.0:
			wood = id
			break
	check(not wood.is_empty(), "The map has a wood in Mirkwood")
	if wood.is_empty():
		return
	app.navigator.confirm_room(wood, true)
	await settle_scene()
	var view: MapRoomView = app.window.views.get(wood, null)
	check(view != null, "and it is built")
	if view == null:
		return
	var tallest: float = 0.0
	var crowned: bool = true
	var trees: int = 0
	for child: Node in view.get_children():
		var batch := child as MultiMeshInstance3D
		if batch == null or not (String(batch.name).begins_with("Terrain_tree_") or NatureKit.is_kit_tree(String(batch.name).trim_prefix("Terrain_"))):
			continue   # the classic trees or the trial's (own materials: no canopy check)
		var mesh: Mesh = batch.multimesh.mesh
		for surface: int in range(mesh.get_surface_count() if String(batch.name).begins_with("Terrain_tree_") else 0):
			var material := mesh.surface_get_material(surface) as ShaderMaterial
			crowned = crowned and material != null and material.shader == Palette.CANOPY_SHADER
		if batch.name == "Terrain_tree_crown":
			continue
		# The placements the batch was made from: the headless renderer keeps no instance transforms.
		for pose: Transform3D in BatchPoses.of(batch):
			trees += 1
			tallest = maxf(tallest, pose.basis.get_scale().y * mesh.get_aabb().size.y)
	check(trees >= 12, "Mirkwood's trees stand close: %d in the room" % trees)
	check(tallest > TerrainDressing.MAX_TREE_HEIGHT, "and taller than an ordinary wood's: %.1f" % tallest)
	check(crowned, "Their crowns are drawn with the crowns' material, which opens from above")
	# What the playground last told the shaders (the headless renderer keeps no shader globals).
	app.camera_controller.set_first_person(false)
	for frame: int in range(3): await process_frame
	check(float(app.get("_canopy_open")) > 0.3, "Looked down on, the crowns open: %.2f" % float(app.get("_canopy_open")))
	app.camera_controller.set_first_person(true)
	for frame: int in range(3): await process_frame
	check(is_zero_approx(float(app.get("_canopy_open"))), "and in first person they are a solid roof")
	app.camera_controller.set_first_person(false)
	print("dark wood: room %s, %d trees up to %.1f tall" % [wood, trees, tallest])
	await check_up_a_tree()

## A room up a tree (RoomFacts.up_a_tree(): the readings' layer) keeps its square, with planks for its floor: Lethorien's Tree House and its limb and alcove, but not a
## forest whose words speak of its branches, nor the ground beneath Lorien's flets.
func check_up_a_tree() -> void:
	if not app.catalogue.rooms.has("17221"):
		print("up a tree: Lethorien's Tree House is not on this map; not checked")
		return
	var said: Array = []
	for id: String in ["17221", "17804", "17805"]:
		said.append(RoomFacts.up_a_tree(app.catalogue, app.overlay, id))
	var beneath: String = ""
	var forest: String = ""
	for id: String in app.catalogue.rooms:
		var name: String = str(app.catalogue.rooms[id]["name"])
		if beneath.is_empty() and name.begins_with("Beneath the Flets"):
			beneath = id
		if forest.is_empty() and name == "Dense Forest" and "branches" in MapPresentation.room_text(app.catalogue, id):
			forest = id
	check(said == [true, true, true], "The tree house, its limb and its alcove are up a tree: %s" % [said])
	check((beneath.is_empty() or not RoomFacts.up_a_tree(app.catalogue, app.overlay, beneath))
		and (forest.is_empty() or not RoomFacts.up_a_tree(app.catalogue, app.overlay, forest)),
		"and neither the ground beneath the flets nor a wood speaking of its branches is")
	app.navigator.confirm_room("17221", true)
	await settle_scene()
	var view: MapRoomView = app.window.views.get("17221", null)
	check(view != null and view.aloft and view.has_node("Deck"), "Up a tree the room stands on planks")
	if view == null:
		return
	# One drawer per side: leaves and limb are the bake's where SidePieces.drawer_of() says `bake`, the view's own only where it says `aloft`.
	var own: int = 0
	for piece: Node in view.wall_groups[2].get_children():
		own += 1 if piece is MeshInstance3D and TreeLeaves.is_crown((piece as MeshInstance3D).mesh) else 0
	var drawer: String = SidePieces.drawer_of(app.catalogue, app.overlay, "17221", 2)
	check((own == 0) == (drawer == "bake") and drawer in ["bake", "aloft"], "and its east side builds leaves only where no one else draws them: %d clumps, %s" % [own, drawer])
	# Drawn on its level, it stands in the tree all the same (TODO 2.15): trunks up through the deck into the crown.
	check_tree_drawn(view, 0.0, "Lethorien's Tree House")
	await check_raised_tree()

## TODO 2.15: a room raised up a tree is drawn as the tree (MapRoomView.build_tree()), not as a block of earth
## raised a storey: Up in a Tree (1119), a storey over the ground beside At a Large Tree (884), stands on a trunk
## from the forest floor under it, with no face under it from either room; MapElevation's `tree` kind puts only a
## tree's top up a tree (the readings' layer, RoomFacts.up_a_tree()), not a wood on a rise nor the Crown of Weathertop.
func check_raised_tree() -> void:
	var tops: Array = []
	var ground: Array = []
	# Step 2b: only the tops that are up a tree without being raised (the world raises nothing now); 78823 was a tree's top
	# up a tree because the solver raised it a storey (kind `tree`), which it no longer does.
	for id: String in ["762", "114154", "10351"]:
		if app.catalogue.rooms.has(id):
			tops.append(RoomFacts.stands_aloft(app.catalogue, app.overlay, id))
	for id: String in ["4951", "613", "111542", "20943", "101929"]:
		if app.catalogue.rooms.has(id):
			ground.append(RoomFacts.stands_aloft(app.catalogue, app.overlay, id))
	check(not tops.has(false) and not ground.has(true),
		"A tree's top raised up a tree is up a tree, and a wood or a hill raised as a tree's is not: %s %s" % [tops, ground])
	await check_climbed_tree()
	if not app.catalogue.rooms.has("1119"):
		print("up a tree: Up in a Tree (1119) is not on this map; not checked")
		return
	app.navigator.confirm_room("1119", true)
	await settle_scene()
	var up: MapRoomView = app.window.views.get("1119", null)
	check(up != null and up.aloft, "Up in a Tree is up a tree")
	if up == null:
		return
	var drop: float = app.layout.ground.raise_of("1119")
	# Cut (step 2b): "and raised a storey over the ground" (drop > 3): the world raises no room, Up in a Tree stands on its
	# land (elevation 0); the tree house is drawn as the tree on its land, which check_tree_drawn() still checks.
	check_tree_drawn(up, drop, "Up in a Tree")
	var faces: int = 0
	for view: MapRoomView in [up, app.window.views.get("884", null)]:
		if view == null:
			continue
		for side: int in range(4):
			for child: Node in view.wall_groups[side].get_children():
				faces += 1 if child.name == "Face" else 0
	check(faces == 0, "and no face of earth or leaves stands under it, from it or from the room beside: %d" % faces)
	var floor_under := up.get_node_or_null("Ground/TreeGround") as MeshInstance3D
	var tree := up.get_node_or_null("Tree") as MeshInstance3D
	# Cut (step 2b): "its trunk stands on the forest floor under it, where the land is" measured the floor under the room against
	# the storey it was raised by (-drop * 0.5); with drop 0 there is no storey between room and forest floor.
	if tree != null:
		print("up a tree: 1119 raised %.2f, its tree from %.2f to %.2f, %d faces" % [drop, tree.mesh.get_aabb().position.y, tree.mesh.get_aabb().end.y, faces])

## A forest room reached by a way up from a forest room is up a tree whatever its name says (the user, 2026-09-30;
## MapRoomView.climbed_into_tree()): A Sinister Junction (106307), webs over branches, the Webbed Platform (108066)
## and the Top of a Massive Oak Tree (113498); not where the name says the land rising (Atop a Large Crest, 6459; On
## Top of a Cliff, 108016) or the forest's own ground (Tangled Brambles, 112451), nor At the Base of a Large Tree
## (2202). A Sinister Junction is drawn as the tree.
func check_climbed_tree() -> void:
	if not app.catalogue.rooms.has("106307"):
		print("up a tree: A Sinister Junction (106307) is not on this map; not checked")
		return
	var climbed: Array = []
	for id: String in ["106307", "108066", "113498"]:
		if app.catalogue.rooms.has(id):
			climbed.append(RoomFacts.climbed_into_tree(app.catalogue, id)
				and RoomFacts.stands_aloft(app.catalogue, app.overlay, id))
	var ground: Array = []
	for id: String in ["6459", "108016", "112451", "2202"]:
		if app.catalogue.rooms.has(id):
			ground.append(RoomFacts.stands_aloft(app.catalogue, app.overlay, id))
	check(not climbed.has(false) and not ground.has(true),
		"A forest room reached by a way up from the forest is up a tree, a crest, a cliff or brambles are not: %s %s"
			% [climbed, ground])
	# The shipped hand entries (data/overlays/readings.json, `up_a_tree`) win over the rules: the Camouflaged
	# Hideout (112362), the rule's but an orcs' lookout on a hill, stays on the ground; Heavy Vegetation (106098),
	# a tangled platform over the floor that the name filter turns away, is up a tree.
	if app.catalogue.rooms.has("112362") and app.catalogue.rooms.has("106098"):
		check(RoomFacts.climbed_into_tree(app.catalogue, "112362")
			and RoomFacts.said_up_a_tree(app.overlay, "112362") == false
			and not RoomFacts.stands_aloft(app.catalogue, app.overlay, "112362"),
			"The Camouflaged Hideout, which the way up would put up a tree, stays on its hill by hand")
		check(not RoomFacts.climbed_into_tree(app.catalogue, "106098")
			and RoomFacts.said_up_a_tree(app.overlay, "106098") == true
			and RoomFacts.stands_aloft(app.catalogue, app.overlay, "106098"),
			"Heavy Vegetation, which its name keeps on the ground, is up a tree by hand")
		var entry: Dictionary = app.overlay.room_entry("106098")
		entry.erase("up_a_tree")
		var kept: Dictionary = app.overlay.room_entry("106098")
		app.overlay.set_room_entry("106098", entry)
		check(not RoomFacts.stands_aloft(app.catalogue, app.overlay, "106098"),
			"and without the hand entry Heavy Vegetation is the rules' again, on the ground")
		app.overlay.set_room_entry("106098", kept)
	else:
		print("up a tree: the hand entries' rooms (112362, 106098) are not on this map; not checked")
	app.navigator.confirm_room("106307", true)
	await settle_scene()
	var view: MapRoomView = app.window.views.get("106307", null)
	check(view != null and view.aloft and view.has_node("Deck"), "A Sinister Junction stands on planks")
	if view != null:
		check_tree_drawn(view, maxf(app.layout.ground.raise_of("106307"), 0.0), "A Sinister Junction")
	if app.catalogue.rooms.has("106098"):
		app.navigator.confirm_room("106098", true)
		await settle_scene()
		var platform: MapRoomView = app.window.views.get("106098", null)
		check(platform != null and platform.aloft and platform.has_node("Deck"), "Heavy Vegetation stands on planks, by hand")
		print("up a tree by hand: Heavy Vegetation (106098) %s, the Camouflaged Hideout (112362) %s" % [
			"aloft" if platform != null and platform.aloft else "on the ground",
			"aloft" if RoomFacts.stands_aloft(app.catalogue, app.overlay, "112362") else "on the ground"])

## A room up a tree drawn as the tree: its wood reaching from `drop` under the deck (the ground under it) up into
## the crown, the crown there in the crowns' material that opens when the camera looks down (nobody on the deck is
## hidden), and no bough or trunk in a way up or down.
func check_tree_drawn(view: MapRoomView, drop: float, label: String) -> void:
	var tree := view.get_node_or_null("Tree") as MeshInstance3D
	var crown := view.get_node_or_null("TreeCrown") as MultiMeshInstance3D
	check(tree != null and crown != null and crown.multimesh.instance_count >= 10, "%s: a tree round it and a crown over it" % label)
	if tree == null or crown == null:
		return
	var box: AABB = tree.mesh.get_aabb()
	check(box.position.y <= -drop - 0.2 and box.end.y >= MapRoomView.TREE_CROWN,
		"%s: its wood reaches from the ground %.1f under the deck into the crown: %.1f to %.1f" % [label, drop, box.position.y, box.end.y])
	var material := crown.multimesh.mesh.surface_get_material(0) as ShaderMaterial
	check(material != null and material.shader == Palette.CANOPY_SHADER and crown.get_meta("overhead", false),
		"%s: its crown opens when the camera looks down" % label)
	var in_way: int = 0
	for point: Vector3 in tree.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		in_way += 1 if RoomExits.in_stairwell(view, point, 0.0) else 0
	check(not view.vertical_exits.is_empty() and in_way == 0,
		"%s: no bough or trunk stands in its ways up or down (%s): %d points" % [label, view.vertical_exits, in_way])

# The dark wood's edge going on past its last room (the skirt's test, check_wood_edge()) moved to
# tests/forest_filler_smoke.gd with the forest band that retired the skirt (TODO 2.13, 2026-10-11).

## Snow on the land (the user's "bring snow back", 2026-10-21): a room the land holds (GroundHeight.land_holds()) lays
## no floor of its own since Ground part D, so the snow, frost, ice and wet GroundCover believes of it lie on the land:
## GroundCover lays them on the land's map (cover_land, one texel a room), and the land's shader reads that map through
## the one lookup the props' dusting uses (ground_cover.gdshaderinc). A room with a floor of its own keeps its floor's
## `cover` and nothing on the land's map; and the land's map holds nothing once the cover is gone.
func check_land_cover() -> void:
	var cover: GroundCover = app.ground_cover
	# The maps are laid round the body when GroundCover next eases the floors.
	cover.advance(GroundCover.TICK)
	var held: String = ""
	var plated: String = ""
	var ids: Array = app.window.views.keys()
	ids.sort()
	var counts: Array[int] = [0, 0, 0]
	# The land's map is a texel a column: a room with a floor of its own over or under one the land holds shares its texel.
	var land_columns: Dictionary = {}
	for id: String in ids:
		if cover.land_holds(id):
			var at: Vector3i = app.layout.cell_of(id)
			land_columns[Vector2i(at.x, at.y)] = true
	for id: String in ids:
		var view: MapRoomView = app.window.views[id]
		if view == null or view.sky != RoomSky.OPEN:
			continue
		counts[0] += 1
		counts[1] += 1 if cover.land_holds(id) else 0
		if cover.texel_of(id).x < 0:
			continue
		counts[2] += 1
		if held.is_empty() and cover.land_holds(id) and GroundCover.floor_material(view) == null:
			held = id
		elif plated.is_empty() and not cover.land_holds(id) and GroundCover.floor_material(view) != null \
				and not land_columns.has(Vector2i(app.layout.cell_of(id).x, app.layout.cell_of(id).y)):
			plated = id
	check(not held.is_empty(), "The window has an open room the land holds, within the cover map: %d open, %d of them the land's, %d on the map (body %s)" % [
		counts[0], counts[1], counts[2], cover.body_room])
	if held.is_empty():
		return
	cover.set_preview(Vector4(1.0, 0.6, 0.0, 0.3))
	for step: int in range(40):
		cover.advance(0.25)
	var laid: Vector4 = cover.land_cover(held)
	check(laid.x > 0.95 and laid.y > 0.5 and laid.w > 0.2,
		"A room the land holds with snow in GroundCover has it on the land's map: %s (believed %s)" % [laid, cover.estimate(held)])
	check(cover.map_texel(held).a > 0.95, "and on the cover map, for what stands in it: %s" % cover.map_texel(held))
	if not plated.is_empty():
		var floored: Variant = GroundCover.floor_material(app.window.views[plated]).get_shader_parameter("cover")
		check(cover.land_cover(plated) == Vector4.ZERO and floored is Vector4 and (floored as Vector4).x > 0.95,
			"A room with a floor of its own (%s) keeps the snow on its floor, none on the land's map: %s, %s" % [plated,
			cover.land_cover(plated), floored])
	check(ProjectSettings.has_setting("shader_globals/cover_land"), "The land's map is a global shader parameter, cover_land")
	if not app.world_terrain.materials.is_empty():
		check(app.world_terrain.materials[0].shader.resource_path == "res://src/runtime/world/shaders/world_terrain.gdshader",
			"and the land is drawn with that shader")
	cover.stop_preview()
	for step: int in range(80):
		cover.advance(0.25)
	check(cover.land_cover(held) == Vector4.ZERO, "Once it is gone the land's map is bare: %s" % cover.land_cover(held))

## Hill country is shaped ground: a hill room rises, its edges meet its neighbours' without a
## step, the middle where people stand stays level, and what stands in the room stands on it.
func check_relief() -> void:
	var hill: String = hill_room()
	check(not hill.is_empty(), "The map has hill country to shape")
	if hill.is_empty():
		return
	app.navigator.confirm_room(hill, true)
	await settle_scene()
	var room: MapRoomView = app.window.views[hill]
	check(room.ground_facts.has_relief(), "A hill room among hills has shaped ground")
	var surface: MeshInstance3D = room.get_node_or_null("Ground/TerrainSurface") as MeshInstance3D
	var highest: float = 0.0
	if room.surfaced:
		# A room the surface owns lays no plate: the land draws its ground (GroundHeight.land_holds(), R2 a7b6aba2c/1cad09b44,
		# and d77c00449's "the surface owns all ground"). Its rise is the land's, read below through in_room().
		check(surface == null, "A hill room the surface owns lays no floor of its own: the land draws it")
	else:
		for vertex: Vector3 in surface.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			highest = maxf(highest, vertex.y)
		# 0.8 while each room rose to its sides as a terrace (MapElevation.lift_at(), until the rivers package of 2026-09-30).
		check(highest > 0.5, "and it is not flat (rises %.2f)" % highest)
	# Step 2b: the hill room stands on the grid (GroundHeight), with no hills of its own and no lift, so the old
	# "level middle, gentle rings" premise (hill_height() zero near the middle, a terrace under it) is gone; what is
	# checked now is that the floor people stand on follows the ground function at the places they stand (the 19x19
	# lattice of at(), so within a few cm between its points).
	check(TerrainFacts.relief_of(app.catalogue, hill).is_empty(), "A hill room of the world's storey 0 has no relief of its own: its floor is the grid's")
	var origin: Vector3i = app.layout.cell_of(hill)
	var floor_y: float = app.layout.ground.room_floor(hill)
	for ring: float in [0.0, 2.4, 4.2]:
		for step: int in range(12):
			var angle: float = TAU * step / 12.0
			var spot := Vector3(sin(angle) * ring, 0.0, cos(angle) * ring)
			var ground: float = GroundHeight.in_room(room, spot)
			var land: float = app.layout.ground.at(origin.x * Grid.SIZE + spot.x, -origin.y * Grid.SIZE + spot.z) - floor_y
			check(absf(ground - land) < 0.1,
				"People stand on the ground function in a hill room (%s at %.2f, the land %.2f)" % [str(spot), ground, land])
	# The world-space lookup (GroundField.surface(), R.3 P1; MapTerrain.ground_at() until it went) finds the room's ground.
	var probe: Vector3 = room.global_position + Vector3(6.5, 0.0, 6.5)
	var looked: Dictionary = GroundField.new(app.catalogue, null, app.window.views, Callable(), app.window.shaped).surface(probe.x, probe.z, probe.y)
	check(str(looked.get("room", "")) == room.id and absf(float(looked.get("ground_y", NAN))
		- (room.global_position.y + GroundHeight.in_room(room, Vector3(6.5, 0.0, 6.5)))) < 0.001,
		"The world-space lookup finds the room's ground: %s" % [looked])
	# The ground meets every shaped neighbour's along the edge they share, and a level neighbour's
	# at its level: in the world's heights, each room's ground over its own floor, which stands on the
	# land (the world surface).
	var met: int = 0
	var cell: Vector3i = app.catalogue.coordinate(hill)
	for side: int in range(4):
		for other: String in app.catalogue.cells.get(cell + Grid.OFFSETS[side], []):
			if not app.window.views.has(other):
				continue
			var beside: MapRoomView = app.window.views[other]
			var normal: Vector3 = [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK][side]
			var along: Vector3 = Vector3(-normal.z, 0.0, normal.x)
			var worst: float = 0.0
			for step: int in range(33):
				var t: float = -8.0 + step * 0.5
				var mine: float = room.global_position.y + GroundHeight.in_room(room, normal * 8.0 + along * t)
				var theirs: float = beside.global_position.y + GroundHeight.in_room(beside, -normal * 8.0 + along * t)
				worst = maxf(worst, absf(mine - theirs))
			check(worst < 0.001, "Ground meets room %s's along the %s edge (worst step %.3f)" % [other, Grid.SIDES[side], worst])
			if beside.ground_facts.has_relief():
				met += 1
	check(met > 0, "At least one neighbouring hill room is shaped too, and they meet")
	# Scattered pieces stand on the ground: none floats above it, none is buried under it.
	var stood: int = 0
	for child: Node in room.get_children():
		var batch := child as MultiMeshInstance3D
		if batch == null or not String(batch.name).begins_with("Terrain_"):
			continue
		for pose: Transform3D in BatchPoses.of(batch):
			# The ground as drawn (the grid's floor for a storey-0 room, step 2b), not the relief function, which is empty there.
			var ground: float = GroundHeight.in_room(room, Vector3(pose.origin.x, 0.0, pose.origin.z))
			check(pose.origin.y <= ground + 0.001, "%s does not float above the ground" % batch.name)
			check(pose.origin.y >= ground - 1.6, "%s is not buried in it" % batch.name)
			stood += 1
	check(stood > 0, "The hill room has something standing on it")
	# And so do its props, wherever a rule or a hand put them.
	if room.has_node("Props"):
		for holder: Node in room.get_node("Props").find_children("*", "Node3D", false, false):
			var prop := holder as Node3D
			# A tree plants its root flare a little way into the ground (the kit trees); any other prop stands on it. On a
			# slope a prop is let down to the lowest ground under its footprint (MapProps.seat()), so its foot is held to that
			# ground, not to the ground under its origin, which a steeper land (a release's landform) leaves above it.
			var planted: float = 0.25 if prop.name.begins_with("tree") else 0.001
			var lowest: float = GroundHeight.in_room(room, prop.position)
			var extent: AABB = prop.get_meta("extent", AABB())
			var centre: Vector3 = extent.get_center()
			var size: float = maxf(prop.scale.x, 0.01)
			var reach_x: float = clampf(extent.size.x * 0.5 * MapProps.SEAT_EDGE, 0.05, MapProps.SEAT_REACH / size)
			var reach_z: float = clampf(extent.size.z * 0.5 * MapProps.SEAT_EDGE, 0.05, MapProps.SEAT_REACH / size)
			for dx: float in [-1.0, 0.0, 1.0]:
				for dz: float in [-1.0, 0.0, 1.0]:
					var at: Vector3 = prop.position + prop.basis * Vector3(centre.x + dx * reach_x, 0.0, centre.z + dz * reach_z)
					lowest = minf(lowest, GroundHeight.in_room(room, Vector3(at.x, 0.0, at.z)))
			check(prop.position.y > lowest - planted,
				"Prop %s is not sunk under the lowest ground of its footprint (y %.3f, lowest ground %.3f)" % [prop.name, prop.position.y, lowest])
	# Level where it has to be: a street, and a room with a way down. No hills of its own; where a room
	# is raised off its level or stands beside a raised one (MapElevation) its floor slopes to meet the
	# floor beside it, and only that.
	for id: String in app.window.views:
		var view: MapRoomView = app.window.views[id]
		if view.terrain in ["CITY", "INDOORS", "WATER", "TUNNEL", "CAVERN"] or not view.vertical_exits.is_empty():
			var shaped: PackedFloat32Array = view.ground_facts.relief
			var hills: bool = false
			for index: int in range(2, mini(11, shaped.size())):
				hills = hills or shaped[index] > 0.0
			# Step 2b: a whole-cell room on the world's storey 0 has no relief of its own (its floor is the grid's), only the
			# flat_relief() stub for its land cells; it used to be asked for a lift (size >= LIFT_AT + 9), which the world no
			# longer has (nothing is raised), so only the hills are asserted.
			check(not hills, "Room %s (%s) stays level: it has no hills of its own" % [id, view.terrain])
	print("relief: hill room %s rises %.2f, meets %d shaped neighbours, %d pieces on it" % [hill, highest, met, stood])

## The land gives way to rooms' rectangles texel by texel (R2c, docs/current/map-layout.md, "Rooms as rectangles"): on a made-up
## street with a room a hand sized 2 by 1, a small surface of its own and no map. The sized room's whole
## rectangle is masked, both its cells, not only its own; a room of one cell has its cell's texels, as the
## mask's cells always were; a float rectangle (R2a's, which rect_of() will give) the texels whose middles
## it holds; the land under a rectangle is the mean of its texels; and the bake lays the land under a
## sized room's rectangle by the same rule (tools/world_bake.py --check).
func check_rect_mask() -> void:
	var map := MapCatalogue.new()
	for x: int in range(4):
		var exits: Dictionary = {}
		if x > 0: exits["west"] = str(x)
		if x < 3: exits["east"] = str(x + 2)
		LayoutOrder.add_room(map, str(x + 1), Vector3i(x, 0, 0), "FIELD", exits)
	# Room 2 at cell 1 sized 2 by 1 over cells 1 and 2; room 3 moved out of cell 2 to (1, 3).
	var positions: Dictionary = {"2": {"size": {"cells": [2, 1], "grow": "ne"}}, "3": {"at": [1, 3, 0]}}
	var layout: MapLayout = map.layout
	LayoutSpaces.apply_spaces(layout, {}, null, positions)
	check(layout.size_of("2") == Vector2i(2, 1) and layout.rect_of("2") == Rect2(0.5, -0.5, 2.0, 1.0),
		"R2c: room 2 is sized 2 by 1: %s %s" % [layout.size_of("2"), layout.rect_of("2")])
	var surface := WorldSurface.new()
	surface.loaded = true
	surface.west = -2
	surface.east = 5
	surface.south = -2
	surface.north = 4
	surface.width = 8
	surface.height = 7
	surface.texels = 2
	surface.heights = Image.create(surface.width * 2, surface.height * 2, false, Image.FORMAT_RF)
	for j: int in range(surface.height * 2):
		for i: int in range(surface.width * 2):
			surface.heights.set_pixel(i, j, Color(float(i), 0, 0))
	var terrain := WorldTerrain.new()
	terrain.surface = surface
	var t: int = WorldTerrain.MASK_TEXELS
	var stride: int = surface.width * t
	var bytes := PackedByteArray()
	bytes.resize(stride * surface.height * t)
	var marked_cell := func(cell: Vector2i) -> int:
		var count: int = 0
		for dj: int in range(t):
			for di: int in range(t):
				count += 1 if bytes[((surface.north - cell.y) * t + dj) * stride + (cell.x - surface.west) * t + di] > 0 else 0
		return count
	check(terrain.mark_rect(bytes, layout.rect_of("2")) == 2 * t * t, "R2c: the sized room marks %d texels, both cells'" % [2 * t * t])
	check(marked_cell.call(Vector2i(1, 0)) == t * t and marked_cell.call(Vector2i(2, 0)) == t * t,
		"R2c: the sized room's whole rectangle is masked, its own cell and the one east of it")
	check(marked_cell.call(Vector2i(0, 0)) == 0 and marked_cell.call(Vector2i(3, 0)) == 0 and marked_cell.call(Vector2i(1, 1)) == 0,
		"R2c: and nothing round it")
	check(terrain.mark_rect(bytes, layout.rect_of("1")) == t * t and marked_cell.call(Vector2i(0, 0)) == t * t,
		"R2c: a room of one cell marks its cell's texels")
	check(terrain.mark_rect(bytes, layout.rect_of("2")) == 0, "R2c: marking again adds nothing")
	# A float rectangle, as R2a's rect_of() may give: 1.5 by 0.5 cells from (2.5, 1.5), cells 3 and half
	# of 4 east, the northern half of row 2 north.
	var float_rect := Rect2(2.5, 1.5, 1.5, 0.5)
	var texels: Rect2i = terrain.texels_of(float_rect, t)
	check(texels.size == Vector2i(3, 1) if t == 2 else texels.has_area(), "R2c: a float rectangle 1.5 by 0.5 holds %s texels' middles" % texels)
	check(terrain.texels_of(Rect2(40.0, 40.0, 1.0, 1.0), t).size == Vector2i.ZERO, "R2c: a rectangle outside the box holds none")
	# A portal's footprint that meets the land along its line is marked apart (FOOTPRINT_MARK), for the land's shader to
	# round its hole's corners as the footprint's ground rounds them (GroundEdges.from_land()).
	var foot := PackedByteArray()
	foot.resize(bytes.size())
	check(terrain.mark_rect(foot, Rect2(0.5, 0.5, 2.0, 2.0), {}, WorldTerrain.FOOTPRINT_MARK) == 4 * t * t
		and foot.count(WorldTerrain.FOOTPRINT_MARK) == 4 * t * t and foot.count(255) == 0, "A blending footprint's hole is marked apart")
	var sides := Vector4(1.0, 1.0, 0.0, 0.0)
	check(is_equal_approx(GroundEdges.from_land(sides, Vector2(-8.0, 0.0)), 0.0) and is_equal_approx(GroundEdges.from_land(sides, Vector2(0.0, 0.0)), 8.0)
		and is_equal_approx(GroundEdges.from_land(sides, Vector2(4.0, 4.0)), 12.0),
		"A footprint's ground is as far from the land as from its nearest side the land lies across")
	check(GroundEdges.from_land(sides, Vector2(-6.0, -6.0)) < 0.0 and GroundEdges.from_land(sides, Vector2(-4.0, -7.0)) < 1.0,
		"and round the corner between two such sides, nearer: the corner is rounded off, no square (%.2f, %.2f)" % [
			GroundEdges.from_land(sides, Vector2(-6.0, -6.0)), GroundEdges.from_land(sides, Vector2(-4.0, -7.0))])
	check(is_equal_approx(GroundEdges.LAND_ROUND, 16.0 / t), "rounded by a texel of the mask, as the land rounds its hole")
	# The land under a rectangle: the mean of the heights' texels in it (each texel's height is its column).
	var own: float = terrain.height_under(layout.rect_of("1"))
	var under: float = terrain.height_under(layout.rect_of("2"))
	check(is_equal_approx(own, surface.height_at(0, 0)), "R2c: the land under a room of a cell is its cell's: %.2f" % own)
	check(is_equal_approx(under, (surface.height_at(1, 0) + surface.height_at(2, 0)) / 2.0),
		"R2c: under the sized room, the mean over both its cells: %.2f" % under)
	terrain.free()
	# The bake's rectangles' texels are tests/test_bake_rules.py's (check_rects).

## On the map: the mask is the cells' at MASK_TEXELS a cell -- every block of a cell's texels alike, and
## the cells marked those a room of the level or a footprint stands in (MapLayout.cells_under()), as they
## were before the mask went to texels. A cell a room of the world's frame holds only part of (a room sized to less
## than whole cells) is marked texel by texel (check_rect_mask()), so its block need not be alike: since FIX.70
## (55dadd41, 2026-10-04) the Gulf of Lhun's room 104383 holds the north half of cell (61, -75) and the watery cave's
## portal footprint the south half, its texels a room's 255 and a footprint's FOOTPRINT_MARK. Such a cell is counted
## marked when any of its texels is, and its texels apart.
## A footprint's hole is its own rectangle (R5b, GroundRaster add_footprint_rect()), marked in a texel only where the
## rectangle covers the texel whole, while MapLayout claims every cell the rectangle overlaps. A cell a footprint holds
## so little of that it covers none of the cell's texels whole, with no room in it, is counted as the rooms' partial
## cells are (any texel) and expected unmarked: since 30446b51e (2026-10-09, Durin's Tower its own place) the tower's
## turret, tower:hand:durins-tower, is 11 across in the middle of cell (377, -159), which covers no texel whole at 2 a
## cell.
## How many of a cell's texels (t a cell each way) a rectangle covers whole, as the mask counts them (GroundRaster.cover_bits()).
func _whole_texels(rect: Rect2, cell: Vector3i, t: int) -> int:
	var side: float = 1.0 / t
	var whole: int = 0
	for dj: int in range(t):
		for di: int in range(t):
			var texel := Rect2(cell.x - 0.5 + di * side, cell.y + 0.5 - (dj + 1) * side, side, side)
			whole += 1 if GroundRaster.cover_bits(rect, texel) == GroundRaster.COVER_ALL else 0
	return whole

func check_mask_cells() -> void:
	var terrain: WorldTerrain = app.world_terrain
	var surface: WorldSurface = terrain.surface
	if surface == null or not surface.loaded or not terrain.visible:
		return
	var layout: MapLayout = app.layout
	var t: int = WorldTerrain.MASK_TEXELS
	var stride: int = surface.width * t
	var bytes: PackedByteArray = terrain._mask_base
	var expected: Dictionary = {}
	for id: String in app.window.horizon.rooms_on(app.catalogue, terrain.level):
		for cell: Vector3i in layout.cells_under(id):
			if surface.contains(cell.x, cell.y):
				expected[Vector2i(cell.x, cell.y)] = true
	# A miniature standing on the land (GroundEdges.stands_on_land(), FIX.18) cuts no footprint: its rooms, of less
	# than a cell, cut their own rectangles, and the land runs on over the rest. Its cells are left out of the count.
	# Since 2026-10-18 two more cut none: a footprint whose cells the land owns (GroundEdges.land_owns_foot(), 7efe0761e: the land
	# is its ground) and a miniature lying under the land (GroundEdges.under_land(), 780e56101). Their cells are left out too.
	var on_land: Dictionary = {}
	var claims: Dictionary = SpaceNesting.footprints(layout, MapLayout.WORLD)
	var by_space: Dictionary = {}
	for cell: Vector3i in claims:
		if cell.z == 0:
			var space := StringName(str(claims[cell]))
			if not by_space.has(space):
				by_space[space] = []
			(by_space[space] as Array).append(cell)
	var uncut: Dictionary = {}
	for space: StringName in by_space:
		if GroundEdges.land_owns_foot(layout, space, by_space[space]) or GroundEdges.under_land(layout, space, by_space[space]):
			uncut[space] = true
	for cell: Vector3i in claims:
		if cell.z != terrain.level or not surface.contains(cell.x, cell.y):
			continue
		if GroundEdges.stands_on_land(layout, StringName(str(claims[cell]))) or uncut.has(StringName(str(claims[cell]))):
			on_land[Vector2i(cell.x, cell.y)] = true
			expected.erase(Vector2i(cell.x, cell.y))
		else:
			expected[Vector2i(cell.x, cell.y)] = true
	# The cells a room of the level holds only part of: marked texel by texel.
	var partly: Dictionary = {}
	# And the cells a footprint holds only part of (R5b): marked texel by texel, a texel where the rectangle covers it whole.
	for cell: Vector3i in claims:
		var flat := Vector2i(cell.x, cell.y)
		if cell.z != terrain.level or not surface.contains(cell.x, cell.y) or on_land.has(flat):
			continue
		var rect: Rect2 = GroundEdges.footprint_rect(layout, StringName(str(claims[cell])))
		if not rect.has_area() or rect.encloses(Rect2(cell.x - 0.5, cell.y - 0.5, 1.0, 1.0).grow(-0.001)):
			continue
		var side: float = 1.0 / t
		var whole: int = 0
		for dj: int in range(t):
			for di: int in range(t):
				var texel := Rect2(cell.x - 0.5 + di * side, cell.y + 0.5 - (dj + 1) * side, side, side)
				# Whole as the raster tells it, by its sixteen points (GroundRaster.cover_bits()): patch:mume:778446's
				# footprint, 0.875 across in the middle of cell (444, -48), holds all sixteen of the cell's south-west
				# texel, the points on its west and south edges counted in, without enclosing the texel.
				whole += 1 if GroundRaster.cover_bits(rect, texel) == GroundRaster.COVER_ALL else 0
		if whole < t * t and layout.rooms_at(MapLayout.WORLD, cell).is_empty():
			# Some of its texels whole: marked, texel by texel. None: unmarked, counted as the rooms' partial cells are.
			partly[flat] = true
			if whole == 0:
				expected.erase(flat)
	var footprint_partly: Dictionary = partly.duplicate()
	var holds_whole: Dictionary = {}
	var small_rooms: Dictionary = {}
	for id: String in app.window.horizon.rooms_on(app.catalogue, terrain.level):
		if layout.frame_of(id) == MapLayout.WORLD and not MapElevation.whole_cells(layout, id):
			var rect: Rect2 = layout.rect_of(id)
			for cell: Vector3i in layout.cells_under(id):
				var flat := Vector2i(cell.x, cell.y)
				partly[flat] = true
				# R2e (mark_rect()): a texel is marked only where rectangles cover it whole, so a room too small to
				# cover any texel of its cell whole (Hidden Perch 8193 at 0.375 since MAPEDIT.127, A Copse 6984 at
				# MAPEDIT.152's quarter cell, 118738) marks none and the land keeps the cell: expected unmarked,
				# unless a room or footprint of the cell covers a texel whole.
				if _whole_texels(rect, cell, t) > 0:
					holds_whole[flat] = true
				else:
					small_rooms[flat] = true
	for flat: Vector2i in small_rooms:
		# Rooms together may cover a texel whole that none covers alone: only a cell with this one room is judged here.
		if not holds_whole.has(flat) and not footprint_partly.has(flat) \
				and layout.rooms_at(MapLayout.WORLD, Vector3i(flat.x, flat.y, terrain.level)).size() == 1:
			expected.erase(flat)
	var uneven: int = 0
	var wrong: int = 0
	var marked: int = 0
	var partly_uneven: int = 0
	var wrong_cells: Array = []
	for j: int in range(surface.height):
		for i: int in range(surface.width):
			var cell := Vector2i(surface.west + i, surface.north - j)
			if on_land.has(cell):
				continue
			var first: int = bytes[j * t * stride + i * t]
			var any: bool = false
			var odd: int = 0
			for dj: int in range(t):
				for di: int in range(t):
					var value: int = bytes[(j * t + dj) * stride + i * t + di]
					odd += 1 if value != first else 0
					any = any or value > 0
			if partly.has(cell):
				partly_uneven += odd
			else:
				uneven += odd
			var is_marked: bool = any if partly.has(cell) else first > 0
			marked += 1 if is_marked else 0
			if is_marked != expected.has(cell):
				wrong += 1
				var held: Array = []
				for room: Variant in layout.rooms_at(MapLayout.WORLD, Vector3i(cell.x, cell.y, terrain.level)):
					held.append(str(room))
				wrong_cells.append("cell %s rooms %s claim %s expected %s found %s" % [cell, held, claims.get(Vector3i(cell.x, cell.y, terrain.level), "none"), expected.has(cell), is_marked])
	check(bytes.size() == stride * surface.height * t and uneven == 0 and wrong == 0 and marked == expected.size(),
		"R2c: the mask at %d texels a cell is the rooms' cells, as before: %d uneven, %d wrong, %d of %d cells (%d on the land; %d cells held in part, %d texels apart there)" % [
			t, uneven, wrong, marked, expected.size(), on_land.size(), partly.size(), partly_uneven])
	for line: String in wrong_cells:
		print("R2c wrong: ", line)
	print("R2c mask: %d cells, %d texels, %s ms" % [terrain.takeup.mask_cells, terrain.takeup.mask_texels, terrain.stats.get("mask_ms")])

func run() -> void:
	var fixture := MapCatalogue.new()
	fixture.index_room({"room_id": "10", "server_id": "100", "map_position_enu": [0, 0, 0], "fields": {"terrain": ["ROAD"]}, "exits": {"east": {"flags": ["EXIT", "DOOR"], "outgoing": ["11"]}}})
	fixture.index_room({"room_id": "11", "server_id": "101", "map_position_enu": [1, 0, 0], "fields": {"terrain": ["ROAD"]}, "exits": {"west": {"flags": ["EXIT"], "outgoing": ["10"]}}})
	var custom := MapOverlay.new()
	# The made-up map and overlay below are rewritten in place (an exit's flags, `custom.data`), which the room data
	# cache (RoomDataCache, MapLayout.data_cache) cannot see: its stamp follows the layout's, the overlay's
	# (forget_resolved()) and Discovery's counts of changes, never a hand writing a catalogue's rooms or an overlay's
	# data. With "fast rooms" on by default (f0503e3b, 2026-10-10) MapPresentation.boundary() answered "10"'s sides as
	# first asked, a door's hedge after the door was gone ("Connected outdoor rooms stay open") and the hedge after the
	# hand's overrides ("Per-side overrides compose with terrain profile"). The rules are asked afresh each time.
	fixture.layout.data_cache = null
	check(MapPresentation.road(fixture, custom, "10", "east")["classification"] == "road", "ROAD-to-ROAD link needs no extra ROAD flag")
	check_rect_mask()
	# A nameless door between two rooms under the open sky in the country, with no words about the way, is what the
	# land grows (MapPresentation.door_look(), docs/current/room-rendering.md, "Doors", 2026-10-07): a hedge with the door in it, no longer
	# "a gate in a wall" of dressed stone standing in the open. What these two guarded stays: the door has something
	# round it, not open floor, and the room across, whose own exit back has no door, builds the same side with the
	# same doorway.
	var door_near: Dictionary = MapPresentation.boundary(fixture, custom, "10", 2)
	var door_far: Dictionary = MapPresentation.boundary(fixture, custom, "11", 0)
	check(door_near["kind"] == "hedge" and bool(door_near["door"]) and bool(door_near["opening"]),
		"Outdoor door has the land's growth round it, not open floor: %s" % [door_near])
	check(door_far["kind"] == door_near["kind"] and bool(door_far["door"]) and bool(door_far["opening"])
		and MapPresentation.door_look(fixture, custom, "10", 2) == MapPresentation.door_look(fixture, custom, "11", 0),
		"Shared doorway survives from either side, the same side and the same look: %s, %s" % [door_far, door_near])
	# In a town the door keeps its wall (TODO FIX.65): the same pair as streets, on a map of its own.
	var town := MapCatalogue.new()
	town.index_room({"room_id": "10", "server_id": "100", "map_position_enu": [0, 0, 0], "fields": {"terrain": ["CITY"]}, "exits": {"east": {"flags": ["EXIT", "DOOR"], "outgoing": ["11"]}}})
	town.index_room({"room_id": "11", "server_id": "101", "map_position_enu": [1, 0, 0], "fields": {"terrain": ["CITY"]}, "exits": {"west": {"flags": ["EXIT"], "outgoing": ["10"]}}})
	check(MapPresentation.boundary(town, custom, "10", 2)["kind"] == "stone" and MapPresentation.boundary(town, custom, "11", 0)["kind"] == "stone",
		"A town's door has its stone wall, from either side")
	fixture.rooms["10"]["exits"]["east"]["flags"] = ["EXIT"]
	check(MapPresentation.boundary(fixture, custom, "10", 2)["kind"] == "none", "Connected outdoor rooms stay open")
	custom.data["terrain"]["ROAD"] = {"boundaries": {"north": "stone"}, "road_style": "gravel"}
	# Schema 2 keys overrides by the map file's own room id, not by the server id.
	custom.data["rooms"]["10"] = {"boundaries": {"south": "rock"}, "road_style": "paved"}
	check(MapPresentation.boundary(fixture, custom, "10", 1)["kind"] == "stone" and MapPresentation.boundary(fixture, custom, "10", 3)["kind"] == "rock", "Per-side overrides compose with terrain profile")
	var edge_a: Dictionary = MapPresentation.roads(fixture, custom, "10")["east"]
	var edge_b: Dictionary = MapPresentation.roads(fixture, custom, "11")["west"]
	check(is_equal_approx(edge_a["edge_width"], edge_b["edge_width"]), "Road surface changes retain matching shared width")
	lap("the made-up maps' road and boundary checks, check_rect_mask")
	check_course_fixture()
	lap("check_course_fixture")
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
	check(app.catalogue != null, "Full map loaded")
	if app.catalogue == null: end_test(1); return
	lap("the map load")
	await settle_scene()
	lap("the first settle")
	# The map's first rooms are the Blue Mountains city's, a local space of its own now: the distant
	# map is checked from a room of the world.
	app.navigator.confirm_room("90", true)
	await settle_scene()
	check_mask_cells()
	lap("room 90, check_mask_cells")
	var expected_level: int = 0
	var remote_on_level: String = ""
	for id: String in app.catalogue.rooms:
		var cell: Vector3i = app.layout.cell_of(id)
		# The world's distant map leaves out the rooms a local space holds (docs/current/map-layout.md, "Drawing a space",
		# "The distant map and the minimap"): they are drawn with their space. Levels as the layout stands
		# the rooms: a river under a bridge is on its bridge's storey.
		# A miniature's loft or cellar stands on its ground floor's storey and has no tile of its own (R3).
		if cell.z == app.layout.cell_of(app.body_view.current).z and app.layout.frame_of(id) == MapLayout.WORLD \
				and not app.layout.deathtrap(id) and app.layout.storey_in_space(id) == 0:
			expected_level += 1
			if absi(cell.x - app.catalogue.coordinate(app.body_view.current).x) > 250 or absi(cell.y - app.catalogue.coordinate(app.body_view.current).y) > 250:
				remote_on_level = id
	check(app.window.horizon.indices.size() == expected_level, "Every mapped room on the current level is drawn")
	check(not remote_on_level.is_empty() and app.window.horizon.indices.has(remote_on_level), "Terrain exists beyond the former 500x500 boundary")
	check(app.window.horizon.multimesh.instance_count == app.window.horizon.indices.size(), "Distant geometry is one instanced batch")
	check(app.window.views.size() <= app.window.limit, "Detailed scene residency stays bounded")
	# One check for the level's 21,000 rooms, naming the first off it (a check a room before: 21,200 of the test's 24,128).
	var off_level: PackedStringArray = []
	for id: String in app.window.horizon.indices:
		if app.layout.cell_of(id).z != app.window.horizon.level:
			off_level.append(id)
	check(off_level.is_empty(), "Distant layer contains the current level only: %d of %d rooms off it, the first %s" % [
		off_level.size(), app.window.horizon.indices.size(), off_level.slice(0, 8)])
	var window_side: int = app.window.radius * 2 + 1
	check(app.window.limit >= window_side * window_side, "Detailed area is %dx%d cells" % [window_side, window_side])
	var unbuilt: PackedStringArray = []
	var wanted: int = 0
	for id: String in app.catalogue.rooms:
		var delta: Vector3i = app.catalogue.coordinate(id) - app.catalogue.coordinate(app.body_view.current)
		# A room a local space holds is built with its space, not in the world's window; a miniature's, a
		# rectangle of the world, where its miniature is drawn (MapLayout.realise(), R3), not in its MMapper cell.
		if delta.z == 0 and absi(delta.x) <= app.window.radius and absi(delta.y) <= app.window.radius \
				and app.layout.frame_of(id) == MapLayout.WORLD and not app.layout.realised(id) and not app.layout.deathtrap(id):
			wanted += 1
			if not app.window.views.has(id):
				unbuilt.append(id)
	check(wanted > 0 and unbuilt.is_empty(), "Every available room in the larger detail area is built: %d of %d not, the first %s" % [
		unbuilt.size(), wanted, unbuilt.slice(0, 8)])
	var overlapping: PackedStringArray = []
	for id: String in app.window.views:
		if not app.window.horizon.hidden_ids.has(id):
			overlapping.append(id)
	check(not app.window.views.is_empty() and overlapping.is_empty(), "Detailed floors replace distant instances without overlap: %d of %d not, the first %s" % [
		overlapping.size(), app.window.views.size(), overlapping.slice(0, 8)])
	var outdoor_wall: bool = false
	var door_wall: bool = false
	for id: String in app.catalogue.rooms:
		if MapPresentation.is_indoor(app.catalogue, app.overlay, id): continue
		for side: int in range(4):
			var b: Dictionary = MapPresentation.boundary(app.catalogue, app.overlay, id, side)
			if b["kind"] != "none" and not b["opening"]: outdoor_wall = true
			if b["door"] and b["kind"] == "stone": door_wall = true
		if outdoor_wall and door_wall: break
	check(outdoor_wall and door_wall, "Outdoor blocked edges and door walls survive outdoor classification")
	lap("the level's rooms, the detail area, outdoor walls")
	app.navigator.confirm_room("90", true)
	await settle_scene()
	# A forest room batches its trees under the semantic name of whichever tree the room's
	# variant calls for, rather than a fixed "trunk" group.
	var wood: String = ""
	for child: Node in app.window.views["90"].get_children():   # the classic trees or the kit's (the tree trial, always on since PERF.35)
		if child is MultiMeshInstance3D and (str(child.name).trim_prefix("Terrain_") in NatureKit.FOREST_TREES or NatureKit.is_kit_tree(str(child.name).trim_prefix("Terrain_"))):
			wood = str(child.name)
			break
	check(not wood.is_empty(), "Forest has deterministic batched vegetation")
	if wood.is_empty():
		end_test(1)
		return
	var expected: Transform3D = app.window.views["90"].get_node(wood).multimesh.get_instance_transform(0)
	app.window.reload_visuals()
	check(app.window.views["90"].get_node(wood).multimesh.get_instance_transform(0).is_equal_approx(expected), "Terrain dressing stable across rebuilds")
	var trail: Dictionary = MapPresentation.road(app.catalogue, app.overlay, "90", "south")
	check(not trail.is_empty() and trail["classification"] == "trail", "Non-ROAD terrain with ROAD exit is a trail")
	var styles: Dictionary[String, bool] = {}
	for id: String in app.catalogue.rooms:
		for direction: String in MapPresentation.SIDES:
			var road: Dictionary = MapPresentation.road(app.catalogue, app.overlay, id, direction)
			if not road.is_empty(): styles[road["style"]] = true
		if styles.size() == 4: break
	check(styles.size() == 4, "Trail, dirt, gravel and paving all available on the real map")
	check(OverlaySchema.patch_error({"boundaries": {"north": "stone"}, "road_style": "paved"}).is_empty(), "New overlay presentation fields accepted")
	check(not OverlaySchema.patch_error({"boundaries": {"oops": "stone"}}).is_empty(), "Invalid boundary direction rejected")
	check(not OverlaySchema.patch_error({"region": "shire", "variant": 2, "vegetation": 1.5}).is_empty() == false, "Regional fields accepted")
	check(not OverlaySchema.patch_error({"variant": 99}).is_empty(), "Variant outside the supported range rejected")
	lap("the forest's dressing, road styles, the schema")
	app.navigator.confirm_room("1", true)
	await process_frame
	app.results.focus_mode = Control.FOCUS_ALL
	app.results.grab_focus()
	await keypad(KEY_KP_6, KEY_RIGHT)
	check(app.body_view.current == "5", "Keypad moves even when a menu control has focus (Num Lock off)")
	await keypad(KEY_KP_4, KEY_KP_4)
	check(app.body_view.current == "1", "Keypad moves with Num Lock on")
	await keypad(KEY_KP_7, KEY_HOME)
	check(app.body_view.current == "69", "Physical keypad Home means up")
	var down: MapRoomView = app.window.views["69"]
	check(down.has_node("Ground/Descent") and "down" in down.vertical_exits, "Down uses a separate below-floor stairwell")
	var floor_mesh: ArrayMesh = down.get_node("Ground/TerrainSurface").mesh
	var vertices: PackedVector3Array = floor_mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	# The middle of the hole where the way down was placed (RoomLayout.resolve()), not a fixed corner: the default
	# spot moved from the near south-west corner to the far north-west one.
	var well: Vector2 = RoomLayout.hole_rect(down.anchors["exit:down"]).get_center()
	var spanning: int = 0
	for triangle: int in range(0, vertices.size(), 3):
		var polygon := PackedVector2Array()
		for index: int in range(triangle, triangle + 3): polygon.append(Vector2(vertices[index].x, vertices[index].z))
		spanning += 1 if Geometry2D.is_point_in_polygon(well, polygon) else 0
	check(vertices.size() >= 3 and spanning == 0, "No floor triangle spans the descending stairwell: %d of %d do" % [spanning, vertices.size() / 3])
	check(vertical_extent(down.get_node("Ground/Descent")).position.y < -0.1, "Descending treads are below floor")
	await keypad(KEY_KP_1, KEY_END)
	check(app.body_view.current == "1", "Physical keypad End means down")
	check(vertical_extent(app.window.views["1"].get_node("Ground/Ascent")).end.y > 0.1, "Ascending steps are above floor")
	var exits: PopupMenu = app.hud.menu.popup_of("Minimap/Map")
	exits.popup(Rect2i(380, 100, 320, 200))
	await process_frame
	await keypad(KEY_KP_6, KEY_RIGHT)
	check(app.body_view.current == "5", "Open dropdown does not capture physical movement keypad")
	exits.hide()
	app.navigator.confirm_room("1", true)
	app.search.grab_focus()
	await keypad(KEY_KP_6, KEY_KP_6)
	check(app.body_view.current == "1", "Explicit text editing keeps keypad input")
	app.search.release_focus()
	app.results.focus_mode = Control.FOCUS_NONE
	lap("the keypad and the stairwells")
	# From the world, where the distant map is the level's (the rooms above are the city's space).
	app.navigator.confirm_room("90", true)
	await settle_scene()
	var old_batch: MultiMesh = app.window.horizon.multimesh
	app.navigator.confirm_room(remote_on_level, true)
	check(app.window.horizon.multimesh == old_batch, "Same-level teleports reuse whole-level terrain")
	check(app.window.horizon.hidden_ids.has(remote_on_level), "Remote arrival replaces distant floor")
	var other_level: String = ""
	for id: String in app.catalogue.rooms:
		if app.layout.cell_of(id).z != app.window.horizon.level and app.layout.frame_of(id) == MapLayout.WORLD and not app.layout.deathtrap(id):
			other_level = id
			break
	check(not other_level.is_empty(), "Map has another level to test")
	app.navigator.confirm_room(other_level, true)
	check(app.window.horizon.multimesh != old_batch, "Level changes replace the terrain batch")
	var other_count: int = 0
	for id: String in app.catalogue.rooms:
		if app.layout.cell_of(id).z == app.layout.cell_of(other_level).z and app.layout.frame_of(id) == MapLayout.WORLD and not app.layout.deathtrap(id) \
				and app.layout.storey_in_space(id) == 0:
			other_count += 1
	check(app.window.horizon.indices.size() == other_count, "All terrain on the destination level is included")
	var ref: String = ""
	for id: String in app.catalogue.rooms:
		if app.catalogue.coordinate(id).distance_to(app.catalogue.coordinate("1")) > 500:
			ref = id
			break
	check(not ref.is_empty(), "Remote relocation sample")
	app.navigator.confirm_room(ref, true)
	check(app.window.horizon.level == app.catalogue.coordinate(ref).z and app.window.horizon.indices.has(ref), "Teleport selects the destination level terrain")
	check(app.window.horizon.hidden_ids.has(ref), "Destination detail overrides distant tile immediately")
	lap("teleports and levels")
	await check_relief()
	check_land_cover()
	lap("check_relief, check_land_cover")
	# From here on each section reads the room it goes to and the rooms beside it, never the window's reach (the
	# checks of the window itself, and check_relief()'s pass over every room built, are above): a window of 5 by 5
	# cells for the game's 17 by 17. The eleven windows built below were 8-10 s each at the game's radius, 100 s of
	# the test's 185 in one frame (2026-10-08, by the sections' seconds printed here).
	var game_radius: int = app.window.radius
	app.window.radius = SECTION_RADIUS
	await check_ground_edges()
	lap("check_ground_edges")
	await check_wet_ground()
	lap("check_wet_ground")
	await check_under_bridge()
	lap("check_under_bridge")
	await check_river_banks()
	lap("check_river_banks")
	await check_courses()
	lap("check_courses")
	check_rivers_package()
	lap("check_rivers_package")
	check_review_terrain()
	lap("check_review_terrain")
	check_lorien()
	lap("check_lorien")
	await check_dark_wood()
	lap("check_dark_wood")
	check_bands()
	lap("check_bands")
	check_door_hedge()
	lap("check_door_hedge")
	app.window.radius = game_radius
	if "--capture" in OS.get_cmdline_user_args(): # only with --capture (off screen; no tier passes it)
		app.navigator.confirm_room("90", true)
		await settle_scene()
		app.camera_controller.focus_room()
		await capture(CaptureDir.path("terrain-forest.png"))
		app.camera_controller.overview()
		await capture(CaptureDir.path("map-whole-level.png"))
		for id: String in ["164", "84", "359", "1", "69"]:
			app.navigator.confirm_room(id, true)
			app.camera_controller.focus_room()
			await settle_scene()
			await capture(CaptureDir.path("terrain-" + id + ".png"))
	print("PASS: terrain boundaries, road styles, stable detail, whole-level terrain and full-window detail, up/down geometry, GUI keypad routing" if not failed else "FAIL: terrain checks")
	end_test(1 if failed else 0)
