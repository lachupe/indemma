class_name DressingSite
extends RefCounted
const LapSpy_dressing_site = preload("res://tools/lap_spy.gd")

const OWN_COLOURS: String = ":own-colours"
const FEATURE_COLOURS: String = ":features-v1"
const CLOSERS: String = ":closers-v1"
const STAMP_LENGTH: int = 24
const SIDE_NORMALS: Array[Vector3] = [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK]
const THICKET_FLOOR_STEP: float = 0.75
const WOOD_FLOOR_STEP: float = 1.1
const MARSH_REEDS := Vector2(8.0, 22.0)
const MARSH_STONES := Vector2(7.0, 1.0)

var id: String = ""
var key: String = ""
var name: String = ""
var words: String = ""
var terrain: String = ""
var patch: Dictionary = {}
var variant: int = 0
var region: String = ""
var density: float = 1.0
var biome_density: float = 0.0
var mood: String = ""
var species: String = ""
var canopy_tier: StringName = Canopy.NONE
var stand: String = ""
var under: String = ""
var bare: bool = false
var saplings: bool = false
var deep: bool = false
var wood: bool = false
var tree_raised: bool = false
var border_open: Array = []
var closed: Array[int] = []
var sides: Array[Dictionary] = []
var normals: Array[Vector3] = SIDE_NORMALS
var area: ActiveArea = null
var play_area: ActiveArea = null
var roads: Dictionary = {}
var wells: Array[Rect2] = []
var kept_clear: Array[Rect2] = []
var keep_outs: DressingKeepOuts = null
var side_edge: SideFalloff.Room = null
var side: SideDressing.Wood = SideDressing.Wood.new()
var massif: bool = false
var slope_sides: Array[int] = []
var marsh: float = 0.0
var bare_rock: bool = false
var rock_top: bool = false
var gnarled: bool = false
var one_tree: bool = false
var miniature: bool = false
var features: Array[Dictionary] = []
var face_rises := Vector4.ZERO
var dial: Dictionary = {}
var on_dial: bool = false
var relief := PackedFloat32Array()
var edge := PackedFloat32Array()
var relief_scale: float = 1.0
var land: bool = false
var land_frozen: GroundHeight = null
var land_placed: Transform3D = Transform3D.IDENTITY
var read_box: Array[float] = [-1.0]
var ground: Callable = Callable()
var heights: Callable = Callable()
var light: bool = false
var input: Dictionary = {}

var counted: Array = []
var fixed: Array = []
var drawn: Array[Dictionary] = []
var asked: int = -1
var stood: int = -1

static func of(catalogue: MapCatalogue, overlay: MapOverlay, room: String, facts: RoomGroundFacts, kit_light: bool) -> DressingSite:
	LapSpy_dressing_site.lap("dressing_site:77")
	var site := DressingSite.new()
	LapSpy_dressing_site.lap("dressing_site:78")
	var layout: MapLayout = catalogue.layout
	LapSpy_dressing_site.lap("dressing_site:79")
	site.id = room
	LapSpy_dressing_site.lap("dressing_site:80")
	site.key = OverlayKeys.stable_key(catalogue, room)
	LapSpy_dressing_site.lap("dressing_site:81")
	site.name = catalogue.room_table.name_of(room)
	LapSpy_dressing_site.lap("dressing_site:82")
	site.terrain = BakedRooms.word(catalogue, room, "floor_terrain")
	LapSpy_dressing_site.lap("dressing_site:83")
	site.patch = overlay.resolve(catalogue, room) if overlay != null else {}
	LapSpy_dressing_site.lap("dressing_site:84")
	site.variant = TerrainPlacing.variant_of(catalogue, room, site.terrain, site.patch)
	LapSpy_dressing_site.lap("dressing_site:85")
	site.region = overlay.region_of(catalogue, room) if overlay != null else ""
	LapSpy_dressing_site.lap("dressing_site:86")
	site.density = clampf(float(site.patch.get("vegetation", 1.0)), 0.0, 4.0)
	LapSpy_dressing_site.lap("dressing_site:87")
	site.biome_density = BakedRooms.number(catalogue, room, "biome_density")
	LapSpy_dressing_site.lap("dressing_site:88")
	site.miniature = layout.realised(room)
	LapSpy_dressing_site.lap("dressing_site:89")
	site.light = kit_light
	LapSpy_dressing_site.lap("dressing_site:90")
	site.tree_raised = raised_tree(layout, room)
	LapSpy_dressing_site.lap("dressing_site:91")
	site.set_growth(catalogue)
	LapSpy_dressing_site.lap("dressing_site:92")
	if site.wood or site.has_stand():
		LapSpy_dressing_site.lap("dressing_site:93")
		site.mood = NatureKit.room_mood(catalogue, room)
		LapSpy_dressing_site.lap("dressing_site:94")
		site.species = TreeSpecies.room_species(catalogue, room)
	LapSpy_dressing_site.lap("dressing_site:95")
	if site.terrain == "BRUSH":
		LapSpy_dressing_site.lap("dressing_site:96")
		site.words = RoomWords.joined(catalogue, room)
	LapSpy_dressing_site.lap("dressing_site:97")
	var all_ways := WayKnowledge.new()
	LapSpy_dressing_site.lap("dressing_site:98")
	var all_sides: Array[Dictionary] = BakedRooms.all_side_facts(catalogue, room)
	LapSpy_dressing_site.lap("dressing_site:99")
	if site.terrain in TerrainPlacing.BORDER_TERRAINS:
		LapSpy_dressing_site.lap("dressing_site:100")
		site.border_open = TerrainPlacing.open_sides_of(catalogue, room, all_ways)
		LapSpy_dressing_site.lap("dressing_site:101")
		site.side_edge = SideFalloff.room_of(catalogue, room)
	LapSpy_dressing_site.lap("dressing_site:102")
	site.closed = CanopyStand.closed_sides(catalogue, room, all_ways)
	LapSpy_dressing_site.lap("dressing_site:103")
	site.sides = all_sides
	LapSpy_dressing_site.lap("dressing_site:104")
	site.roads = facts.road_lines
	LapSpy_dressing_site.lap("dressing_site:105")
	site.relief = facts.relief
	LapSpy_dressing_site.lap("dressing_site:106")
	site.edge = facts.land_edge
	LapSpy_dressing_site.lap("dressing_site:107")
	site.relief_scale = facts.relief_scale
	LapSpy_dressing_site.lap("dressing_site:108")
	var vertical: Array[String] = []
	LapSpy_dressing_site.lap("dressing_site:109")
	var anchors: Dictionary = anchors_of(catalogue, overlay, room, vertical)
	LapSpy_dressing_site.lap("dressing_site:110")
	site.kept_clear = KeptClear.of(catalogue, room, site.miniature, vertical, anchors)
	LapSpy_dressing_site.lap("dressing_site:111")
	site.wells = KeptClear.wells(vertical, anchors, site.kept_clear)
	LapSpy_dressing_site.lap("dressing_site:112")
	var zone: Dictionary = PlayZone.of(catalogue, room)
	LapSpy_dressing_site.lap("dressing_site:113")
	site.play_area = play_area_of(catalogue, room, zone, anchors, site.roads, site.terrain, all_sides)
	LapSpy_dressing_site.lap("dressing_site:114")
	site.area = site.play_area.laid()
	LapSpy_dressing_site.lap("dressing_site:115")
	site.keep_outs = DressingKeepOuts.of(catalogue, room, site.kept_clear, site.roads, site.relief_scale)
	LapSpy_dressing_site.lap("dressing_site:116")
	if site.terrain == "HILLS" or site.terrain == "MOUNTAINS":
		LapSpy_dressing_site.lap("dressing_site:117")
		site.massif = layout.ground != null and not layout.ground.massif_style(room).is_empty()
		LapSpy_dressing_site.lap("dressing_site:118")
		for side_index: int in range(4):
			LapSpy_dressing_site.lap("dressing_site:119")
			if str(BakedEdges.side_style_of(BakedEdges.side_facts_on(catalogue, room, side_index, []), "rock").get("kind", "")) == "scree":
				LapSpy_dressing_site.lap("dressing_site:120")
				site.slope_sides.append(side_index)
	LapSpy_dressing_site.lap("dressing_site:121")
	if site.terrain == "SHALLOW":
		LapSpy_dressing_site.lap("dressing_site:122")
		site.marsh = layout.ground.marshiness(room)
	LapSpy_dressing_site.lap("dressing_site:123")
	site.bare_rock = TerrainPlacing.clean_top(site.name) or RoomGround.is_marsh(catalogue, room)
	LapSpy_dressing_site.lap("dressing_site:124")
	site.rock_top = TerrainPlacing.words_rock_is_a_top(catalogue, room)
	LapSpy_dressing_site.lap("dressing_site:125")
	site.gnarled = BakedRooms.flag(catalogue, room, "gnarled")
	LapSpy_dressing_site.lap("dressing_site:126")
	site.one_tree = BakedRooms.flag(catalogue, room, "one_tree")
	LapSpy_dressing_site.lap("dressing_site:127")
	site.dial = DistanceDial.numbers(catalogue)
	LapSpy_dressing_site.lap("dressing_site:128")
	site.on_dial = dialled(catalogue, room, site.dial, site.miniature, site.terrain)
	LapSpy_dressing_site.lap("dressing_site:129")
	site.land = layout.ground.surfaced(room) and layout.ground.has_land()
	LapSpy_dressing_site.lap("dressing_site:130")
	var sample_faces: bool = not site.miniature and layout.ground.has_land() and (site.land or layout.frame_of(room) == MapLayout.WORLD)
	LapSpy_dressing_site.lap("dressing_site:131")
	var placed: Transform3D = RectIndex.room_transform(layout, room) if site.land or sample_faces else Transform3D.IDENTITY
	LapSpy_dressing_site.lap("dressing_site:132")
	if site.land:
		LapSpy_dressing_site.lap("dressing_site:133")
		var frozen: GroundHeight = layout.ground.frozen()
		LapSpy_dressing_site.lap("dressing_site:134")
		var read_ground: Callable = LandPoints.land_through(frozen, Vector3i.ZERO, placed)
		LapSpy_dressing_site.lap("dressing_site:135")
		var read_heights: Callable = LandPoints.land_heights(frozen, Vector3i.ZERO, placed)
		LapSpy_dressing_site.lap("dressing_site:136")
		var box: Array[float] = site.read_box
		LapSpy_dressing_site.lap("dressing_site:137")
		site.ground = func(local: Vector3) -> float:
			LapSpy_dressing_site.lap("dressing_site:138")
			box[0] = maxf(box[0], maxf(absf(local.x), absf(local.z)))
			LapSpy_dressing_site.lap("dressing_site:139")
			return float(read_ground.call(local))
		LapSpy_dressing_site.lap("dressing_site:140")
		site.heights = func(points: PackedVector3Array) -> PackedFloat64Array:
			LapSpy_dressing_site.lap("dressing_site:141")
			var most: float = box[0]
			LapSpy_dressing_site.lap("dressing_site:142")
			for point: Vector3 in points:
				LapSpy_dressing_site.lap("dressing_site:143")
				most = maxf(most, maxf(absf(point.x), absf(point.z)))
			LapSpy_dressing_site.lap("dressing_site:144")
			box[0] = most
			LapSpy_dressing_site.lap("dressing_site:145")
			return read_heights.call(points)
		LapSpy_dressing_site.lap("dressing_site:146")
		site.land_frozen = frozen
		LapSpy_dressing_site.lap("dressing_site:147")
		site.land_placed = placed
	else:
		LapSpy_dressing_site.lap("dressing_site:149")
		var relief_now: PackedFloat32Array = site.relief
		LapSpy_dressing_site.lap("dressing_site:150")
		var edge_now: PackedFloat32Array = site.edge
		LapSpy_dressing_site.lap("dressing_site:151")
		var scale_now: float = site.relief_scale
		LapSpy_dressing_site.lap("dressing_site:152")
		site.ground = func(local: Vector3) -> float:
			LapSpy_dressing_site.lap("dressing_site:153")
			return GroundHeight.room_ground_at(relief_now, edge_now, Vector2(local.x, local.z) * scale_now) if not relief_now.is_empty() else 0.0
	LapSpy_dressing_site.lap("dressing_site:154")
	if sample_faces:
		LapSpy_dressing_site.lap("dressing_site:155")
		var face_ground: Callable = site.ground if site.land else LandPoints.land_through(layout.ground.frozen(), Vector3i.ZERO, placed)
		LapSpy_dressing_site.lap("dressing_site:156")
		site.face_rises = FeatureDressing.face_rises(face_ground)
	LapSpy_dressing_site.lap("dressing_site:157")
	site.features = FeatureDressing.entries_for(catalogue, overlay, room, site.terrain, site.relief.is_empty())
	LapSpy_dressing_site.lap("dressing_site:158")
	site.input = {"id": room, "name": site.name, "terrain": site.terrain, "patch": site.patch, "region": site.region,
		"stand": site.stand, "under": site.under, "bare_growth": site.bare, "saplings": site.saplings, "biome": site.biome_density, "mood": site.mood, "species": site.species, "tier": site.canopy_tier, "raised": site.tree_raised,
		"open": site.border_open, "closed": site.closed, "sides": all_sides, "zone": zone, "player": anchors.get("spot:player", {}),
		"vertical": vertical, "roads": site.roads, "wells": site.wells, "cut": site.keep_outs.cut, "roofed": site.keep_outs.roofed, "roofed_spans": site.keep_outs.roofed_spans, "floor": site.keep_outs.floor_height,
		"middle": site.keep_outs.middle, "clearing": site.keep_outs.clearing, "massif": site.massif, "slopes": site.slope_sides, "marsh": site.marsh,
		"bare": site.bare_rock, "top": site.rock_top, "gnarled": site.gnarled, "one": site.one_tree, "miniature": site.miniature,
		"features": site.features, "faces": site.face_rises, "dial": site.dial, "on_dial": site.on_dial, "relief": site.relief,
		"edge": site.edge, "scale": site.relief_scale, "land": site.land,
		"falloff": side_facts(site.side_edge), "light": kit_light}
	LapSpy_dressing_site.lap("dressing_site:167")
	if site.land or sample_faces:
		LapSpy_dressing_site.lap("dressing_site:168")
		site.input["placed"] = placed
	LapSpy_dressing_site.lap("dressing_site:169")
	if not site.words.is_empty():
		LapSpy_dressing_site.lap("dressing_site:170")
		site.input["brush"] = [TerrainPlacing.brush_look(site.words), TerrainPlacing.brush_amount(site.words)]
	LapSpy_dressing_site.lap("dressing_site:171")
	return site

static func anchors_of(catalogue: MapCatalogue, overlay: MapOverlay, room: String, vertical: Array[String]) -> Dictionary:
	LapSpy_dressing_site.lap("dressing_site:174")
	for direction: String in ["up", "down"]:
		LapSpy_dressing_site.lap("dressing_site:175")
		if BakedRooms.visible(catalogue, room, direction) and not catalogue.vertical_way_hidden(room, direction):
			LapSpy_dressing_site.lap("dressing_site:176")
			vertical.append(direction)
	LapSpy_dressing_site.lap("dressing_site:177")
	var anchors: Dictionary = RoomAnchors.resolve(catalogue, overlay, room, vertical)
	LapSpy_dressing_site.lap("dressing_site:178")
	for direction: String in vertical.duplicate():
		LapSpy_dressing_site.lap("dressing_site:179")
		if not anchors.has("exit:" + direction):
			LapSpy_dressing_site.lap("dressing_site:180")
			vertical.erase(direction)
	LapSpy_dressing_site.lap("dressing_site:181")
	return anchors

static func play_area_of(catalogue: MapCatalogue, room: String, zone: Dictionary, anchors: Dictionary, roads: Dictionary,
		floor_terrain: String, all_sides: Array[Dictionary] = []) -> ActiveArea:
	LapSpy_dressing_site.lap("dressing_site:185")
	var room_sides: Array[Dictionary] = all_sides if all_sides.size() == 4 else BakedRooms.all_side_facts(catalogue, room)
	LapSpy_dressing_site.lap("dressing_site:186")
	return ActiveArea.of_room(zone, anchors, roads, room_sides, BakedRooms.indoor(catalogue, room) and floor_terrain == "INDOORS", catalogue, room)

static func laid_of(catalogue: MapCatalogue, room: String, look: Dictionary, kit_light: bool) -> DressingSite:
	LapSpy_dressing_site.lap("dressing_site:189")
	var site := DressingSite.new()
	LapSpy_dressing_site.lap("dressing_site:190")
	var layout: MapLayout = catalogue.layout
	LapSpy_dressing_site.lap("dressing_site:191")
	site.id = room
	LapSpy_dressing_site.lap("dressing_site:192")
	site.key = OverlayKeys.stable_key(catalogue, room)
	LapSpy_dressing_site.lap("dressing_site:193")
	site.terrain = BakedRooms.word(catalogue, room, "floor_terrain")
	LapSpy_dressing_site.lap("dressing_site:194")
	site.patch = look
	LapSpy_dressing_site.lap("dressing_site:195")
	site.light = kit_light
	LapSpy_dressing_site.lap("dressing_site:196")
	site.tree_raised = raised_tree(layout, room)
	LapSpy_dressing_site.lap("dressing_site:197")
	site.set_growth(catalogue)
	LapSpy_dressing_site.lap("dressing_site:198")
	site.dial = DistanceDial.numbers(catalogue)
	LapSpy_dressing_site.lap("dressing_site:199")
	return site

static func raised_tree(layout: MapLayout, room: String) -> bool:
	LapSpy_dressing_site.lap("dressing_site:202")
	return layout.ground.raise_of(room) > ElevationRead.SAME and str(layout.elevation_record(room).get("kind", "")) == "tree"

static func growth_of(layout: MapLayout, room: String) -> Dictionary:
	LapSpy_dressing_site.lap("dressing_site:205")
	if layout.ground.land.surface == null:
		LapSpy_dressing_site.lap("dressing_site:206")
		return {}
	LapSpy_dressing_site.lap("dressing_site:207")
	var cover: Dictionary = layout.ground.land.surface.surface_info.get("cover", {})
	LapSpy_dressing_site.lap("dressing_site:208")
	return cover.get("growth", {}).get(room, {})

func set_growth(catalogue: MapCatalogue) -> void:
	LapSpy_dressing_site.lap("dressing_site:211")
	stand = ""
	LapSpy_dressing_site.lap("dressing_site:212")
	under = ""
	LapSpy_dressing_site.lap("dressing_site:213")
	bare = false
	LapSpy_dressing_site.lap("dressing_site:214")
	saplings = false
	LapSpy_dressing_site.lap("dressing_site:215")
	var layout: MapLayout = catalogue.layout
	LapSpy_dressing_site.lap("dressing_site:216")
	if layout.ground.land.surface != null and terrain in TerrainPlacing.BORDER_TERRAINS and not tree_raised and not BakedRooms.indoor(catalogue, id):
		LapSpy_dressing_site.lap("dressing_site:217")
		var growth: Dictionary = growth_of(layout, id)
		LapSpy_dressing_site.lap("dressing_site:218")
		stand = str(growth.get("stand", ""))
		LapSpy_dressing_site.lap("dressing_site:219")
		under = str(growth.get("under", ""))
		LapSpy_dressing_site.lap("dressing_site:220")
		bare = bool(growth.get("bare", false))
		LapSpy_dressing_site.lap("dressing_site:221")
		saplings = bool(growth.get("saplings", false))
	LapSpy_dressing_site.lap("dressing_site:222")
	var allow_canopy: bool = not tree_raised and stand in ["", "deep"]
	LapSpy_dressing_site.lap("dressing_site:223")
	deep = allow_canopy and float(patch.get("canopy", 0.0)) > 0.0 \
		and (terrain in TerrainPlacing.DEEP_TERRAINS or (stand == "deep" and (terrain == "HILLS" or terrain == "MOUNTAINS")))
	LapSpy_dressing_site.lap("dressing_site:225")
	canopy_tier = BakedRooms.canopy(catalogue, id) if allow_canopy and not deep else Canopy.NONE
	LapSpy_dressing_site.lap("dressing_site:226")
	if not stand.is_empty() and canopy_tier == Canopy.LONE:
		LapSpy_dressing_site.lap("dressing_site:227")
		canopy_tier = Canopy.NONE
	LapSpy_dressing_site.lap("dressing_site:228")
	wood = deep or canopy_tier == Canopy.CLOSED or canopy_tier == Canopy.SHADED

func has_stand() -> bool:
	LapSpy_dressing_site.lap("dressing_site:231")
	return terrain == "FOREST" if stand.is_empty() else stand != "none"

static func dialled(catalogue: MapCatalogue, room: String, numbers: Dictionary, small: bool, floor_terrain: String) -> bool:
	LapSpy_dressing_site.lap("dressing_site:234")
	return DistanceDial.on(numbers) and not small and catalogue.layout != null and catalogue.layout.frame_of(room) == MapLayout.WORLD \
		and floor_terrain != "INDOORS"

static func cell_bounds(placed: Transform3D, half_extent: float) -> PackedFloat32Array:
	LapSpy_dressing_site.lap("dressing_site:238")
	var world := PackedVector3Array([
		placed * Vector3(-half_extent, 0.0, -half_extent),
		placed * Vector3(half_extent, 0.0, -half_extent),
		placed * Vector3(-half_extent, 0.0, half_extent),
		placed * Vector3(half_extent, 0.0, half_extent),
	])
	LapSpy_dressing_site.lap("dressing_site:244")
	var min_e: float = INF
	LapSpy_dressing_site.lap("dressing_site:245")
	var max_e: float = -INF
	LapSpy_dressing_site.lap("dressing_site:246")
	var min_n: float = INF
	LapSpy_dressing_site.lap("dressing_site:247")
	var max_n: float = -INF
	LapSpy_dressing_site.lap("dressing_site:248")
	for at: Vector3 in world:
		LapSpy_dressing_site.lap("dressing_site:249")
		var e: float = at.x / Grid.SIZE
		LapSpy_dressing_site.lap("dressing_site:250")
		var n: float = -at.z / Grid.SIZE
		LapSpy_dressing_site.lap("dressing_site:251")
		min_e = minf(min_e, e)
		LapSpy_dressing_site.lap("dressing_site:252")
		max_e = maxf(max_e, e)
		LapSpy_dressing_site.lap("dressing_site:253")
		min_n = minf(min_n, n)
		LapSpy_dressing_site.lap("dressing_site:254")
		max_n = maxf(max_n, n)
	LapSpy_dressing_site.lap("dressing_site:255")
	return PackedFloat32Array([min_e, max_e, min_n, max_n])

static func land_window(frozen: GroundHeight, placed: Transform3D, half_extent: float) -> Rect2i:
	LapSpy_dressing_site.lap("dressing_site:258")
	var gl: GroundLand = frozen.land
	LapSpy_dressing_site.lap("dressing_site:259")
	if gl.source != GroundHeight.Source.FINE or half_extent < 0.0:
		LapSpy_dressing_site.lap("dressing_site:260")
		return Rect2i()
	LapSpy_dressing_site.lap("dressing_site:261")
	var bounds: PackedFloat32Array = cell_bounds(placed, half_extent)
	LapSpy_dressing_site.lap("dressing_site:262")
	var half: float = 0.5
	LapSpy_dressing_site.lap("dressing_site:263")
	var west_line: float = gl.west - half
	LapSpy_dressing_site.lap("dressing_site:264")
	var east_line: float = gl.west + gl.wide - half
	LapSpy_dressing_site.lap("dressing_site:265")
	var north_line: float = gl.north + half
	LapSpy_dressing_site.lap("dressing_site:266")
	var south_line: float = gl.north - gl.deep + 1 - half
	LapSpy_dressing_site.lap("dressing_site:267")
	var lo_e: float = maxf(bounds[0], west_line)
	LapSpy_dressing_site.lap("dressing_site:268")
	var hi_e: float = minf(bounds[1], east_line)
	LapSpy_dressing_site.lap("dressing_site:269")
	var lo_n: float = maxf(bounds[2], south_line)
	LapSpy_dressing_site.lap("dressing_site:270")
	var hi_n: float = minf(bounds[3], north_line)
	LapSpy_dressing_site.lap("dressing_site:271")
	if lo_e > hi_e or lo_n > hi_n:
		LapSpy_dressing_site.lap("dressing_site:272")
		return Rect2i()
	LapSpy_dressing_site.lap("dressing_site:273")
	var per: float = float(gl.per)
	LapSpy_dressing_site.lap("dressing_site:274")
	var p0 := Vector2((lo_e - west_line) * per - 0.5, (north_line - hi_n) * per - 0.5)
	LapSpy_dressing_site.lap("dressing_site:275")
	var p1 := Vector2((hi_e - west_line) * per - 0.5, (north_line - lo_n) * per - 0.5)
	LapSpy_dressing_site.lap("dressing_site:276")
	var last := Vector2i(gl.wide * gl.per - 1, gl.deep * gl.per - 1)
	LapSpy_dressing_site.lap("dressing_site:277")
	var from: Vector2i = Vector2i(p0.floor()).clamp(Vector2i.ZERO, last)
	LapSpy_dressing_site.lap("dressing_site:278")
	var to: Vector2i = (Vector2i(p1.floor()) + Vector2i.ONE).clamp(Vector2i.ZERO, last)
	LapSpy_dressing_site.lap("dressing_site:279")
	return Rect2i(from, to - from + Vector2i.ONE)

static func land_digest(frozen: GroundHeight, placed: Transform3D, half_extent: float) -> PackedByteArray:
	LapSpy_dressing_site.lap("dressing_site:282")
	var gl: GroundLand = frozen.land
	LapSpy_dressing_site.lap("dressing_site:283")
	if gl.source == GroundHeight.Source.NONE or half_extent < 0.0:
		LapSpy_dressing_site.lap("dressing_site:284")
		return PackedByteArray()
	LapSpy_dressing_site.lap("dressing_site:285")
	var context := HashingContext.new()
	LapSpy_dressing_site.lap("dressing_site:286")
	context.start(HashingContext.HASH_SHA256)
	LapSpy_dressing_site.lap("dressing_site:287")
	if gl.source == GroundHeight.Source.FINE:
		LapSpy_dressing_site.lap("dressing_site:288")
		var window: Rect2i = land_window(frozen, placed, half_extent)
		LapSpy_dressing_site.lap("dressing_site:289")
		context.update(var_to_bytes([GroundHeight.Source.FINE, window.position, window.size, gl.west, gl.north, gl.wide, gl.deep, gl.per]))
		LapSpy_dressing_site.lap("dressing_site:290")
		if window.has_area():
			LapSpy_dressing_site.lap("dressing_site:291")
			var piece: Image = gl.image.get_region(window)
			LapSpy_dressing_site.lap("dressing_site:292")
			piece.convert(Image.FORMAT_RF)
			LapSpy_dressing_site.lap("dressing_site:293")
			context.update(piece.get_data())
			LapSpy_dressing_site.lap("dressing_site:294")
			if gl.cuts != null:
				LapSpy_dressing_site.lap("dressing_site:295")
				var cut_rect: Rect2i = window.intersection(Rect2i(Vector2i.ZERO, gl.cuts.get_size()))
				LapSpy_dressing_site.lap("dressing_site:296")
				context.update(var_to_bytes([gl.cuts.get_size(), cut_rect.position, cut_rect.size]))
				LapSpy_dressing_site.lap("dressing_site:297")
				if cut_rect.has_area():
					LapSpy_dressing_site.lap("dressing_site:298")
					var cut_piece: Image = gl.cuts.get_region(cut_rect)
					LapSpy_dressing_site.lap("dressing_site:299")
					cut_piece.convert(Image.FORMAT_R8)
					LapSpy_dressing_site.lap("dressing_site:300")
					context.update(cut_piece.get_data())
		LapSpy_dressing_site.lap("dressing_site:301")
		return context.finish()
	LapSpy_dressing_site.lap("dressing_site:302")
	var bounds: PackedFloat32Array = cell_bounds(placed, half_extent)
	LapSpy_dressing_site.lap("dressing_site:303")
	var i0: int = floori(bounds[0])
	LapSpy_dressing_site.lap("dressing_site:304")
	var i1: int = floori(bounds[1]) + 1
	LapSpy_dressing_site.lap("dressing_site:305")
	var j0: int = floori(bounds[2])
	LapSpy_dressing_site.lap("dressing_site:306")
	var j1: int = floori(bounds[3]) + 1
	LapSpy_dressing_site.lap("dressing_site:307")
	var vals := PackedFloat32Array()
	LapSpy_dressing_site.lap("dressing_site:308")
	for j: int in range(j0, j1 + 1):
		LapSpy_dressing_site.lap("dressing_site:309")
		for i: int in range(i0, i1 + 1):
			LapSpy_dressing_site.lap("dressing_site:310")
			vals.append(float(gl.sampler.call(i, j)))
	LapSpy_dressing_site.lap("dressing_site:311")
	context.update(var_to_bytes([GroundHeight.Source.SAMPLER, i0, j0, i1, j1]))
	LapSpy_dressing_site.lap("dressing_site:312")
	context.update(vals.to_byte_array())
	LapSpy_dressing_site.lap("dressing_site:313")
	return context.finish()

static func stored_reach(stored_stamp: String) -> Variant:
	LapSpy_dressing_site.lap("dressing_site:316")
	var sep: int = stored_stamp.find(":")
	LapSpy_dressing_site.lap("dressing_site:317")
	if sep <= 0:
		LapSpy_dressing_site.lap("dressing_site:318")
		return null
	LapSpy_dressing_site.lap("dressing_site:319")
	var prefix: String = stored_stamp.substr(0, sep)
	LapSpy_dressing_site.lap("dressing_site:320")
	if prefix == "none":
		LapSpy_dressing_site.lap("dressing_site:321")
		return -1
	LapSpy_dressing_site.lap("dressing_site:322")
	if not prefix.is_valid_int():
		LapSpy_dressing_site.lap("dressing_site:323")
		return null
	LapSpy_dressing_site.lap("dressing_site:324")
	var val: int = int(prefix)
	LapSpy_dressing_site.lap("dressing_site:325")
	return val if val >= 0 else null

static func side_facts(room_edge: SideFalloff.Room) -> Array:
	LapSpy_dressing_site.lap("dressing_site:328")
	if room_edge == null:
		LapSpy_dressing_site.lap("dressing_site:329")
		return []
	LapSpy_dressing_site.lap("dressing_site:330")
	return [room_edge.middle, room_edge.west, room_edge.north, room_edge.band, room_edge.facing]

func stamp_at(reach_mm: int) -> String:
	LapSpy_dressing_site.lap("dressing_site:333")
	var reach_text: String = "none" if reach_mm < 0 else str(reach_mm)
	LapSpy_dressing_site.lap("dressing_site:334")
	var context := HashingContext.new()
	LapSpy_dressing_site.lap("dressing_site:335")
	context.start(HashingContext.HASH_SHA256)
	LapSpy_dressing_site.lap("dressing_site:336")
	context.update(var_to_bytes(input))
	LapSpy_dressing_site.lap("dressing_site:337")
	if land and land_frozen != null and reach_mm >= 0:
		LapSpy_dressing_site.lap("dressing_site:338")
		context.update(land_digest(land_frozen, land_placed, float(reach_mm) / 1000.0))
	LapSpy_dressing_site.lap("dressing_site:339")
	var digest: String = context.finish().hex_encode().substr(0, STAMP_LENGTH)
	LapSpy_dressing_site.lap("dressing_site:340")
	return reach_text + ":" + digest if land and land_frozen != null else digest

func stamp() -> String:
	LapSpy_dressing_site.lap("dressing_site:343")
	return stamp_at(-1 if read_box[0] < 0.0 else ceili(read_box[0] * 1000.0))

func relight(kit_light: bool) -> void:
	LapSpy_dressing_site.lap("dressing_site:346")
	light = kit_light
	LapSpy_dressing_site.lap("dressing_site:347")
	input["light"] = kit_light

func kit_word() -> String:
	LapSpy_dressing_site.lap("dressing_site:350")
	return "light" if light else "full"

func place() -> Dictionary:
	LapSpy_dressing_site.lap("dressing_site:353")
	read_box[0] = -1.0
	LapSpy_dressing_site.lap("dressing_site:354")
	side = SideDressing.Wood.new()
	LapSpy_dressing_site.lap("dressing_site:355")
	side.edge = side_edge
	LapSpy_dressing_site.lap("dressing_site:356")
	side.light = light
	LapSpy_dressing_site.lap("dressing_site:357")
	counted = []
	LapSpy_dressing_site.lap("dressing_site:358")
	fixed = []
	LapSpy_dressing_site.lap("dressing_site:359")
	drawn = []
	LapSpy_dressing_site.lap("dressing_site:360")
	asked = -1
	LapSpy_dressing_site.lap("dressing_site:361")
	stood = -1
	LapSpy_dressing_site.lap("dressing_site:362")
	var rng := RandomNumberGenerator.new()
	LapSpy_dressing_site.lap("dressing_site:363")
	rng.seed = (key + ":terrain-v1").hash()
	LapSpy_dressing_site.lap("dressing_site:364")
	var groups: Dictionary[String, Array] = {}
	LapSpy_dressing_site.lap("dressing_site:365")
	TerrainPlacing.accent_draws(patch, rng, area, roads, light)
	LapSpy_dressing_site.lap("dressing_site:366")
	var positions: Array[Vector3] = []
	LapSpy_dressing_site.lap("dressing_site:367")
	for i: int in range(64):
		LapSpy_dressing_site.lap("dressing_site:368")
		var point: Vector3 = TerrainPlacing.lean_point(border_open, rng, 6.7)
		LapSpy_dressing_site.lap("dressing_site:369")
		if KeptClear.in_wells(wells, point, 0.0):
			LapSpy_dressing_site.lap("dressing_site:370")
			continue
		LapSpy_dressing_site.lap("dressing_site:371")
		positions.append(point)
	LapSpy_dressing_site.lap("dressing_site:372")
	var tree_scale: float = float(patch.get("tree_scale", 0.8))
	LapSpy_dressing_site.lap("dressing_site:373")
	if deep or (has_stand() and not wood):
		LapSpy_dressing_site.lap("dressing_site:374")
		SideDressing.wood_sides(self)
	LapSpy_dressing_site.lap("dressing_site:375")
	if deep:
		LapSpy_dressing_site.lap("dressing_site:376")
		TerrainPlacing.dress_deep_forest(groups, self, rng, patch)
	elif wood:
		LapSpy_dressing_site.lap("dressing_site:378")
		CanopyStand.dress(groups, self, rng, canopy_tier)
	elif has_stand():
		LapSpy_dressing_site.lap("dressing_site:380")
		TerrainPlacing.dress_forest(groups, self, rng, density, tree_scale)
	LapSpy_dressing_site.lap("dressing_site:381")
	match terrain if not wood or (deep and (terrain == "HILLS" or terrain == "MOUNTAINS")) else "":
		"FOREST":
			LapSpy_dressing_site.lap("dressing_site:383")
			if stand == "none":
				LapSpy_dressing_site.lap("dressing_site:384")
				TerrainPlacing.dress_field(groups, self, rng, density, false)
		"FIELD", "ROAD":
			LapSpy_dressing_site.lap("dressing_site:386")
			TerrainPlacing.dress_field(groups, self, rng, density, terrain == "ROAD")
		"BRUSH":
			LapSpy_dressing_site.lap("dressing_site:388")
			TerrainPlacing.dress_brush(groups, self, rng, density)
		"HILLS", "MOUNTAINS":
			LapSpy_dressing_site.lap("dressing_site:390")
			TerrainPlacing.dress_high_country(groups, self, rng, positions, density, massif, slope_sides)
		"SHALLOW":
			LapSpy_dressing_site.lap("dressing_site:392")
			dress_shallow(groups, rng, positions)
		"RAPIDS":
			LapSpy_dressing_site.lap("dressing_site:394")
			var big: Array[String] = TerrainPlacing.pool_or(NatureKit.pick("water_big", rng, 2), ["rock"])
			LapSpy_dressing_site.lap("dressing_site:395")
			var small: Array[String] = TerrainPlacing.pool_or(NatureKit.pick("water", rng, 2), ["rock_small"])
			LapSpy_dressing_site.lap("dressing_site:396")
			for i: int in range(mini(10, positions.size())):
				LapSpy_dressing_site.lap("dressing_site:397")
				TerrainPlacing.strew(groups, self, big[i % big.size()] if i < 6 else small[i % small.size()], positions[i] + Vector3.UP * 0.05,
					rng.randf_range(0.6, 1.2) if i < 6 else rng.randf_range(0.3, 0.55), rng.randf_range(0, TAU))
		"UNDERWATER":
			LapSpy_dressing_site.lap("dressing_site:400")
			for i: int in range(mini(8, positions.size())):
				LapSpy_dressing_site.lap("dressing_site:401")
				var tall: float = 0.3 * rng.randf_range(0.7, 1.3)
				LapSpy_dressing_site.lap("dressing_site:402")
				TerrainPlacing.plant(groups, self, NatureKit.ordinary_reed(tall, light), positions[i], tall, rng.randf_range(0, TAU))
	LapSpy_dressing_site.lap("dressing_site:403")
	if canopy_tier == Canopy.LONE:
		LapSpy_dressing_site.lap("dressing_site:404")
		CanopyStand.dress(groups, self, rng, canopy_tier)
	LapSpy_dressing_site.lap("dressing_site:405")
	SideDressing.dress(groups, self)
	LapSpy_dressing_site.lap("dressing_site:406")
	if not under.is_empty():
		LapSpy_dressing_site.lap("dressing_site:407")
		dress_under(groups, rng)
	elif stand == "deep":
		LapSpy_dressing_site.lap("dressing_site:409")
		rng.seed = (key + ":floor-v1").hash()
		LapSpy_dressing_site.lap("dressing_site:410")
		TerrainPlacing.floor_growth(groups, self, rng, WOOD_FLOOR_STEP)
	LapSpy_dressing_site.lap("dressing_site:411")
	if saplings:
		LapSpy_dressing_site.lap("dressing_site:412")
		rng.seed = (key + ":saplings-v1").hash()
		LapSpy_dressing_site.lap("dressing_site:413")
		TerrainPlacing.sapling_fill(groups, self, rng)
	LapSpy_dressing_site.lap("dressing_site:414")
	if bare_rock:
		LapSpy_dressing_site.lap("dressing_site:415")
		TerrainPlacing.drop_rocks(groups, light)
	LapSpy_dressing_site.lap("dressing_site:416")
	var feature_groups: Dictionary[String, Array] = {}
	LapSpy_dressing_site.lap("dressing_site:417")
	if FeatureDressing.dress(feature_groups, self) <= 0 or rock_top and TerrainPlacing.drop_rocks(feature_groups, light) <= 0:
		LapSpy_dressing_site.lap("dressing_site:418")
		feature_groups = {}
	LapSpy_dressing_site.lap("dressing_site:419")
	var own: DressingPlan = DressingPlan.of(self, groups, OWN_COLOURS, false)
	LapSpy_dressing_site.lap("dressing_site:420")
	var feature_plan: DressingPlan = DressingPlan.of(self, feature_groups, FEATURE_COLOURS, true) if not feature_groups.is_empty() else null
	LapSpy_dressing_site.lap("dressing_site:421")
	return {"own": own, "features": feature_plan}

func dress_under(groups: Dictionary[String, Array], rng: RandomNumberGenerator) -> void:
	LapSpy_dressing_site.lap("dressing_site:424")
	for piece: String in groups.keys():
		LapSpy_dressing_site.lap("dressing_site:425")
		if (bare and NatureKit.is_plant(piece, light)) or piece.begins_with("bush") or piece in ["plant", "fern"]:
			LapSpy_dressing_site.lap("dressing_site:426")
			groups.erase(piece)
	LapSpy_dressing_site.lap("dressing_site:427")
	if under == "none":
		LapSpy_dressing_site.lap("dressing_site:428")
		return
	LapSpy_dressing_site.lap("dressing_site:429")
	rng.seed = (key + ":under-v1").hash()
	LapSpy_dressing_site.lap("dressing_site:430")
	var shrubs: Array = NatureKit.UNDERGROWTH["shrubs"]
	LapSpy_dressing_site.lap("dressing_site:431")
	if under == "whole":
		LapSpy_dressing_site.lap("dressing_site:432")
		TerrainPlacing.scatter(groups, self, rng, 36, shrubs, 1.1)
		LapSpy_dressing_site.lap("dressing_site:433")
		TerrainPlacing.floor_growth(groups, self, rng, THICKET_FLOOR_STEP)
	else:
		LapSpy_dressing_site.lap("dressing_site:435")
		for i: int in range(3 if under == "patches" else 1):
			LapSpy_dressing_site.lap("dressing_site:436")
			TerrainPlacing.thicket(groups, self, rng, TerrainPlacing.lean_point(border_open, rng, 5.5), 1.8, 5, shrubs, 0.9)

func dress_shallow(groups: Dictionary[String, Array], rng: RandomNumberGenerator, positions: Array[Vector3]) -> void:
	LapSpy_dressing_site.lap("dressing_site:439")
	var reeds: int = int(round(lerpf(MARSH_REEDS.x, MARSH_REEDS.y, marsh)))
	LapSpy_dressing_site.lap("dressing_site:440")
	var stones: int = int(round(lerpf(MARSH_STONES.x, MARSH_STONES.y, marsh)))
	LapSpy_dressing_site.lap("dressing_site:441")
	var bed: Array[String] = TerrainPlacing.pool_or(NatureKit.pick("water", rng, 3), ["rock_small"])
	LapSpy_dressing_site.lap("dressing_site:442")
	for i: int in range(mini(reeds + stones, positions.size())):
		LapSpy_dressing_site.lap("dressing_site:443")
		var size: float = rng.randf_range(0.7, 1.35)
		LapSpy_dressing_site.lap("dressing_site:444")
		if i < reeds:
			LapSpy_dressing_site.lap("dressing_site:445")
			TerrainPlacing.plant(groups, self, NatureKit.ordinary_reed(0.45 * size, light), positions[i], 0.45 * size, rng.randf_range(0, TAU))
		else:
			LapSpy_dressing_site.lap("dressing_site:447")
			TerrainPlacing.strew(groups, self, bed[i % bed.size()], positions[i] + Vector3.UP * 0.02, 0.5 * size, rng.randf_range(0, TAU))
	LapSpy_dressing_site.lap("dressing_site:448")
	if marsh > 0.5:
		LapSpy_dressing_site.lap("dressing_site:449")
		TerrainPlacing.scatter(groups, self, rng, rng.randi_range(3, 6), NatureKit.UNDERGROWTH["tufts"], 0.3)
		LapSpy_dressing_site.lap("dressing_site:450")
		TerrainPlacing.reed_beds(groups, self, rng, marsh)

func closers_rng() -> RandomNumberGenerator:
	LapSpy_dressing_site.lap("dressing_site:453")
	var rng := RandomNumberGenerator.new()
	LapSpy_dressing_site.lap("dressing_site:454")
	rng.seed = (key + CLOSERS).hash()
	LapSpy_dressing_site.lap("dressing_site:455")
	return rng

static func warm() -> DressingSite:
	LapSpy_dressing_site.lap("dressing_site:458")
	var site := DressingSite.new()
	LapSpy_dressing_site.lap("dressing_site:459")
	site.id = "warm"
	LapSpy_dressing_site.lap("dressing_site:460")
	site.key = "warm:dressing"
	LapSpy_dressing_site.lap("dressing_site:461")
	site.terrain = "FOREST"
	LapSpy_dressing_site.lap("dressing_site:462")
	site.dial = DistanceDial.numbers()
	LapSpy_dressing_site.lap("dressing_site:463")
	site.on_dial = DistanceDial.on(site.dial)
	LapSpy_dressing_site.lap("dressing_site:464")
	site.play_area = ActiveArea.outdoor(Vector3.ZERO, ActiveArea.every_side())
	LapSpy_dressing_site.lap("dressing_site:465")
	site.area = site.play_area
	LapSpy_dressing_site.lap("dressing_site:466")
	site.keep_outs = DressingKeepOuts.new()
	LapSpy_dressing_site.lap("dressing_site:467")
	var hills := PackedFloat32Array()
	LapSpy_dressing_site.lap("dressing_site:468")
	hills.resize(ReliefMaths.LIFT_AT + 10)
	LapSpy_dressing_site.lap("dressing_site:469")
	hills.fill(0.2)
	LapSpy_dressing_site.lap("dressing_site:470")
	site.relief = hills
	LapSpy_dressing_site.lap("dressing_site:471")
	return site
