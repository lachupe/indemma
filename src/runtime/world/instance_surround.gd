class_name InstanceSurround
extends Node3D


const Filler = preload("res://src/runtime/world/map_filler.gd")
const WaterReachesScript = preload("res://src/runtime/world/water_reaches.gd")
const GROVE_MODELS: Dictionary[String, String] = {"pine": "trees_1119_pine", "oak": "trees_1119_broad_oak", "beech": "trees_1119_beech"}
const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")

const TILE: float = 16.0
const FINE: float = 4.0
const MID: float = 8.0
const COARSE: float = 16.0
const FINE_REACH: float = 10.0
const MID_REACH: float = 44.0
const MARGIN: float = 64.0
const SKIRT: float = 3000.0
const SKIRT_FAR: float = 0.8
const SKIRT_RINGS: Array[float] = [0.0, 0.004, 0.008, 0.016, 0.032, 0.064, 0.128, 0.256, 0.512, 1.0]
const SKIRT_RISE: float = 0.05
const SKIRT_RISE_MOST: float = 60.0
const FACE: float = 4.0
const ROCK_EDGE: float = 4.45
const ROCK_RISE: float = 0.08
const ROCK_RISE_MOST: float = 14.0
const ROCK_ROUGH: float = 1.5
const ROCK_FINE: float = 0.5
const LEDGE: float = 1.4
const FOOT: float = 0.5
const BASE_NEAR: float = 0.15
const EDGE_HOLD: float = 1.5
const TILT_REACH: float = 12.0
const DARK_FROM := Vector2(2.4, 6.5)
const DARK_LEFT: float = 0.12
const DARK_REACH := Vector2(10.0, 26.0)
const TILT_HALF: float = Grid.SIZE * 0.5 - 0.05
const GROUND_ROLL: float = 1.6
const GROUND_FLAT: float = 24.0
const WAY_REACH: float = 28.0
const BLEND: float = 6.0
const ENVELOPE_WANDER: float = 0.18
const ENVELOPE_DIM: float = 0.22
const WANDER: float = 10.0
const ROCK_EARTH := Color(0.34, 0.30, 0.26)
const DRY_EARTH := Color(0.45, 0.40, 0.31)
const BANK_HALF: float = 8.0
const BANK_SLOPE: float = 6.0
const FOSSE_HALF: float = 4.0
const FOSSE_SLOPE: float = 5.0
const EDGE_REACH: float = 3.0
const BANK_TURF := Color(0.46, 0.53, 0.30)
const FOSSE_BRINK := Color(0.33, 0.45, 0.22)
const FOSSE_FLOOR := Color(0.15, 0.16, 0.11)
const FACE_LIGHT := Vector3(-0.45, 0.8, -0.4)
const CAP_HOLD_MS: int = 600
const FIND_COVER: float = 0.3
const SIDE_FACING: Dictionary = {"north": Vector2(0, -1), "east": Vector2(1, 0), "south": Vector2(0, 1), "west": Vector2(-1, 0)}
const WEDGE_COS: float = 0.866
const WEDGE_BACK: float = 1.4
const LIP: float = 2.0
const WEDGE_DROP: float = 30.0
const VIEW_DROP: float = 32.0
const ROUND_LIP: float = 0.5
const LAND_UNIFORMS: Array[String] = ["world_height", "world_box", "world_origin", "noise_map"]
const TileShader: Shader = preload("res://src/runtime/world/shaders/horizon.gdshader")
const ReliefShader: Shader = preload("res://src/runtime/world/shaders/horizon_relief.gdshader")
const TILE_WEDGE_SHADER: Shader = preload("res://src/runtime/world/shaders/horizon_wedge.gdshader")
const RELIEF_WEDGE_SHADER: Shader = preload("res://src/runtime/world/shaders/horizon_relief_wedge.gdshader")
const FRAME_SOIL := preload("res://src/runtime/world/shaders/frame_soil.gdshader")
const WAY_ROAD_UNDER: float = 1.0
const WAY_ROAD_LOOKS: Dictionary = {
	"paved": Vector4(CoverCodecs.LAYER_FLAGSTONES, 3.4, 0.12, 0.81),
}

static func warm_drawn() -> Array[Dictionary]:
	var faces := SurroundFaces.new()
	faces.triangle(Vector3.ZERO, Vector3.RIGHT, Vector3.BACK, Color.WHITE, Color.WHITE, Color.WHITE, Vector3.UP, Vector3.UP, Vector3.UP)
	var soil := MeshInstance3D.new()
	soil.mesh = faces.mesh()
	soil.material_override = MaterialLibrary.shaded(FRAME_SOIL)
	return [{"material": MaterialLibrary.shaded(TILE_WEDGE_SHADER), "on": [TileShader.resource_path]},
		{"material": MaterialLibrary.shaded(RELIEF_WEDGE_SHADER), "on": [ReliefShader.resource_path]}, {"piece": soil}]

const CACHE_MOST: int = 16
const JOB_OWNER: StringName = &"surround"

const OPEN: String = BakedRooms.OPEN
const ROOFED: String = BakedRooms.ROOFED
const UNDERGROUND: String = BakedRooms.UNDERGROUND

static var threaded: bool = DisplayServer.get_name() != "headless"
static var _made: Dictionary[String, Dictionary] = {}
static var _made_order: Array[String] = []

var frame: StringName = &""
var level: int = 0
var key: String = "":
	set(value):
		if value.is_empty():
			_gathered.clear()
			_gathered_order.clear()
			_preparing = {}
			_known = {}
		key = value
var _gathered: Dictionary[String, Dictionary] = {}
var _gathered_order: Array[String] = []
var kinds: Dictionary[String, String] = {}
var counts: Dictionary[String, int] = {}
var ground_color := Color(0.42, 0.45, 0.34)
var rock_color := ROCK_EARTH
var body: Node3D
var waters: SurroundSea
var tufts: SurroundCover
var city: MallornCity
var rock: MeshInstance3D
var ground: MeshInstance3D
var exposed_soil: ShaderMaterial
var looking_out: Dictionary[String, Dictionary] = {}
var views: Dictionary[String, Node3D] = {}
var map_window: MapWindow
var _catalogue: MapCatalogue
var terrain: Node
var land_inputs: LandInputsFile
var stats: Dictionary = {}
var faded: bool = false
var building: bool:
	get:
		return _jobs.busy(JOB_OWNER)
var _jobs := JobQueue.new()
var _known: Dictionary = {}
var _drawn: String = ""
var _drawn_revision: int = -1
var _over: Dictionary = {}
var _clear_at: int = 0
var _materials: Dictionary = {}
var _tops := PackedFloat32Array()
var _grid_origin := Vector2.ZERO
var _columns: int = 0
var _rows: int = 0

func _init() -> void:
	name = "InstanceSurround"
	visible = false
	waters = SurroundSea.new(self)
	tufts = SurroundCover.new(self)
	city = MallornCity.new()
	city.name = "City"
	add_child(city)

func _process(_delta: float) -> void:
	FrameBudget.begin(&"surround")
	process_frame_work(_delta)
	FrameBudget.end()

func process_frame_work(_delta: float) -> void:
	update_views()
	follow_floors()
	_jobs.poll(1)
	show_outside()

func show_outside() -> void:
	if body == null or map_window == null:
		return
	var parent: Node = map_window.get_parent()
	var lighting: MapLighting = parent.get("lighting") as MapLighting if parent != null else null
	var seen: bool = lighting == null or not lighting.raised_view() or counts.get(OPEN, 0) > 0 or counts.get(BakedRooms.ROOFED, 0) > 0 \
		or not SurroundMesh.shelled(FrameLandFile.of(_catalogue), frame, level)
	for part: Node in body.get_children():
		if part != rock:
			(part as Node3D).visible = seen

func follow_floors() -> void:
	if not visible or map_window == null or _catalogue == null or map_window.catalogue != _catalogue or frame != map_window.active_frame:
		return
	if held_in(map_window, frame).is_empty() or key_of(_catalogue, map_window, frame, level) == key:
		return
	follow(_catalogue, map_window.overlay, map_window, map_window.current)

func _exit_tree() -> void:
	_jobs.drain()

func finish() -> void:
	while _jobs.pending() > 0:
		_jobs.drain()
		_jobs.poll(1 << 30)
	city.finish()

func abandon() -> void:
	_jobs.bump(JOB_OWNER)

func current_land() -> Dictionary:
	return TypedRead.dict(TypedRead.dict(_gathered, key), "land")

func current_holes() -> Array:
	return TypedRead.dict(_gathered, key).get("holes", [])

func holds_hole_left_to_land(id: String) -> bool:
	var known: Dictionary = _gathered.get(key, {})
	var rect: Rect2 = SurroundMesh.window_rect(_catalogue.layout.rect_of(id), map_window.origin)
	for hole: Dictionary in known.get("holes", []):
		if bool(hole.get("left_to_land", false)) and (hole["rect"] as Rect2).is_equal_approx(rect):
			return true
	return false

func follow(catalogue: MapCatalogue, overlay: MapOverlay, window: MapWindow, id: String) -> void:
	if catalogue == null or catalogue.layout == null or window.active_frame == MapLayout.WORLD or not catalogue.room_table.has(id):
		visible = false
		return
	var storey: int = window.surround_storey(id)
	var place: String = place_key(catalogue, window, window.active_frame, storey)
	var wanted: String = "%s%s" % [place, seen_key(catalogue, window, window.active_frame, storey)]
	if wanted != key:
		if not key.begins_with(place):
			abandon()
			clear()
			_known = {}
		elif body != null and hides_a_find(_over, _drawn_revision):
			clear_drawn()
		key = wanted
		var known: Dictionary = _gathered.get(wanted, {})
		if not known.is_empty() and _made.has(str(known["job"]["cache"])):
			used(_gathered_order, wanted)
			used(_made_order, str(known["job"]["cache"]))
			restore(known, catalogue, window)
		else:
			build(catalogue, overlay, window, window.active_frame, storey)
	visible = window.details_shown

static func used(order: Array[String], name: String) -> void:
	var at: int = order.find(name)
	if at >= 0 and at < order.size() - 1:
		order.remove_at(at)
		order.append(name)

func forget(space: StringName, storey: int) -> void:
	for name: String in _gathered.keys():
		var known: Dictionary = _gathered[name]
		if name != key and known.get("frame") == space and int(known.get("level", 0)) == storey:
			_gathered.erase(name)
			_gathered_order.erase(name)

static func outer_space(layout: MapLayout, space: StringName) -> StringName:
	var up: StringName = space
	var steps: int = 0
	while steps < 16:
		var parent: StringName = layout.parent_of(up)
		if parent == MapLayout.WORLD or layout.space(parent).is_empty():
			return up
		up = parent
		steps += 1
	return up

static func front_ground(catalogue: MapCatalogue, overlay: MapOverlay, space: StringName) -> Color:
	var front_room: String = str(catalogue.layout.front_way(outer_space(catalogue.layout, space)).get("room", ""))
	if not catalogue.room_table.has(front_room):
		return Color(Vocab.ground_colour("FIELD"))
	return room_ground(catalogue, overlay, front_room)

static func room_ground(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> Color:
	var country: String = catalogue.field(id, "terrain", "FIELD")
	var resolved: Dictionary = overlay.resolve(catalogue, id) if overlay != null else {}
	return Color(str(resolved.get("ground_color", Vocab.ground_colours().get(country, Vocab.ground_colour("FIELD")))))

static func front_land(catalogue: MapCatalogue, overlay: MapOverlay, space: StringName) -> Dictionary:
	var layout: MapLayout = catalogue.layout
	var front_room: String = str(layout.front_way(outer_space(layout, space)).get("room", ""))
	var first: Color = front_ground(catalogue, overlay, space)
	var grounds: Array[Color] = [first]
	var green: float = 0.5
	if catalogue.room_table.has(front_room) and layout.frame_of(front_room) == MapLayout.WORLD:
		var tally: Dictionary[String, int] = {}
		var leafy: int = 0
		var total: int = 0
		for id: String in RectIndex.near(layout, front_room, 3, 40):
			if layout.frame_of(id) != MapLayout.WORLD or not catalogue.drawn(id):
				continue
			var country: String = catalogue.field(id, "terrain", "FIELD")
			total += 1
			if country in ["FIELD", "FOREST", "BRUSH", "HILLS"]:
				leafy += 1
			if country in Vocab.terrain("surround_skipped"):
				continue
			var colour: String = room_ground(catalogue, overlay, id).to_html(false)
			tally[colour] = tally.get(colour, 0) + 1
		var ranked: Array = tally.keys()
		ranked.sort_custom(func(a: String, b: String) -> bool: return tally[a] > tally[b])
		for colour: String in ranked.slice(0, 3):
			if not Color(colour).is_equal_approx(first):
				grounds.append(Color(colour))
		if total > 0:
			green = float(leafy) / total
	return {"grounds": grounds, "green": green}

static func rock_of(catalogue: MapCatalogue, overlay: MapOverlay, rooms: Array[String]) -> Color:
	var families: Dictionary[String, int] = {}
	var patches: Dictionary[String, Dictionary] = {}
	for id: String in rooms:
		var patch: Dictionary = overlay.resolve(catalogue, id) if overlay != null else {}
		var family: String = BakedRooms.word(catalogue, id, "masonry")
		families[family] = families.get(family, 0) + 1
		if not patches.has(family):
			patches[family] = patch
	if families.is_empty():
		return ROCK_EARTH
	var best: String = families.keys()[0]
	for family: String in families:
		if families[family] > families[best]:
			best = family
	var colours: Array = Palette.for_room(patches[best])
	var texel: Color = swatch_colour(best)
	var brightness: float = texel.r * 0.2126 + texel.g * 0.7152 + texel.b * 0.0722
	var muted: Color = Color(brightness, brightness, brightness).lerp(texel, float(colours[1]))
	var tinted := Color(muted.r * colours[0].r, muted.g * colours[0].g, muted.b * colours[0].b)
	return tinted.lerp(ROCK_EARTH, 0.35)

static var _swatch_colours: Dictionary[String, Color] = {}

static func swatch_colour(family: String) -> Color:
	if _swatch_colours.has(family):
		return _swatch_colours[family]
	var found := Color(0.5, 0.47, 0.43)
	var wall: Mesh = CaveKit.mesh("wall", family)
	if wall != null and wall.get_surface_count() > 0:
		var source := wall.surface_get_material(0) as StandardMaterial3D
		if source != null:
			found = source.albedo_color
			if source.albedo_texture != null:
				var image: Image = GpuReadback.image(source.albedo_texture)
				if image != null and not image.is_empty():
					if image.is_compressed():
						image.decompress()
					var at: Vector2 = RoomCeiling.swatch(family)
					var pixel := Vector2i(clampi(int(at.x * image.get_width()), 0, image.get_width() - 1),
						clampi(int(at.y * image.get_height()), 0, image.get_height() - 1))
					var texel: Color = image.get_pixelv(pixel)
					found = Color(texel.r * found.r, texel.g * found.g, texel.b * found.b)
	_swatch_colours[family] = found
	return found

func build(catalogue: MapCatalogue, overlay: MapOverlay, window: MapWindow, space: StringName, storey: int) -> void:
	var started: int = Time.get_ticks_usec()
	map_window = window
	_catalogue = catalogue
	frame = space
	level = storey
	var known: Dictionary = _gathered.get(key, {})
	if known.is_empty() and ways_alone_differ(catalogue):
		known = other_ways(_known, catalogue, window)
		remember(key, known)
		if _preparing.get("key", "") == key:
			_preparing = {}
	if known.is_empty() or not known.has("holes"):
		var state: Dictionary = _preparing if not _preparing.is_empty() and _preparing["key"] == key \
			else gather_begin(catalogue, overlay, window, space, storey, key)
		_preparing = {}
		gather_some(state, -1)
		known = gather_end(state)
		if not known.is_empty():
			remember(key, known)
	if known.is_empty():
		abandon()
		clear()
		return
	adopt(known)
	make_known(started, (Time.get_ticks_usec() - started) / 1000.0)
	if building:
		stats = {"rooms_ms": (Time.get_ticks_usec() - started) / 1000.0, "rooms": kinds.size(), "skies": counts.duplicate(), "building": true}

func adopt(known: Dictionary) -> void:
	_known = known
	kinds.assign(known["kinds"])
	counts.assign(known["counts"])
	looking_out.assign(known["looking_out"])
	ground_color = known["ground"]
	rock_color = known["rock"]

func make_known(started: int, gathered: float) -> void:
	var job: Dictionary = TypedRead.dict(_known, "job").duplicate()
	job["key"] = key
	job["discovered"] = _known["discovered"]
	job["started"] = started
	job["gathered"] = gathered
	if _made.has(str(job["cache"])):
		take({}, job)
	elif not threaded:
		take(SurroundMesh.work_of(_known).call(), job)
	elif not building:
		_jobs.run(JOB_OWNER, _jobs.stamp(JOB_OWNER), SurroundMesh.work_of(_known), _take_made.bind(job))

static func land_level(window: MapWindow, space: StringName, storey: int) -> int:
	return maxi(storey, window.hillside_top) if window.active_frame == space else storey

static func grade_rooms(window: MapWindow, space: StringName, storey: int) -> Array[String]:
	if window.active_frame == space and window.surround_level == storey:
		return window.grade_doors
	return [] as Array[String]

static func open_rock(window: MapWindow, space: StringName, storey: int) -> Array[String]:
	if window.active_frame != space or window.surround_level != storey:
		return [] as Array[String]
	return window.sight_rooms.filter(func(id: String) -> bool: return id not in window.grade_doors)

static func key_of(catalogue: MapCatalogue, window: MapWindow, space: StringName, storey: int, entered: String = "") -> String:
	return "%s%s" % [place_key(catalogue, window, space, storey, entered), seen_key(catalogue, window, space, storey, entered)]

static func seen_key(catalogue: MapCatalogue, window: MapWindow, space: StringName, storey: int, entered: String = "") -> String:
	return "%d|%s" % [discovered(catalogue), ways_in_sight(catalogue, window, space, storey, entered)]

static func discovered(catalogue: MapCatalogue) -> int:
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	return policy.map_revision if policy.enabled else -1

static func seen_from(window: MapWindow, entered: String) -> String:
	return window.current if entered.is_empty() else entered

static func place_key(catalogue: MapCatalogue, window: MapWindow, space: StringName, storey: int, entered: String = "") -> String:
	return "%s|%d|%d|%d|%s|%d|%s|%s|%s|%s|" % [space, storey, land_level(window, space, storey), catalogue.layout.version, window.origin,
		catalogue.get_instance_id(),
		body_place(catalogue.layout, space, seen_from(window, entered)), ",".join(left_to_land(window, space).keys()),
		",".join(grade_rooms(window, space, storey)), ",".join(open_rock(window, space, storey))]

func remember(name: String, known: Dictionary) -> void:
	if not _gathered.has(name):
		_gathered_order.append(name)
	_gathered[name] = known
	while _gathered_order.size() > CACHE_MOST:
		_gathered.erase(_gathered_order.pop_front())


var _preparing: Dictionary = {}
const AHEAD_OWNER: StringName = &"surround.ahead"
var prepared: int = 0
var prepared_made: int = 0

func prepare(catalogue: MapCatalogue, overlay: MapOverlay, window: MapWindow, space: StringName, storey: int, entered: String = "") -> bool:
	if catalogue == null or catalogue.layout == null or space == MapLayout.WORLD or not _preparing.is_empty():
		return false
	var wanted: String = key_of(catalogue, window, space, storey, entered)
	if wanted == key or _gathered.has(wanted):
		return false
	_preparing = gather_begin(catalogue, overlay, window, space, storey, wanted, entered)
	return true

func preparing() -> bool:
	return not _preparing.is_empty()

func prepare_some(until: int) -> bool:
	if _preparing.is_empty():
		return false
	var state: Dictionary = _preparing
	if key_of(state["catalogue"], state["window"], state["space"], int(state["storey"]), str(state["entered"])) != str(state["key"]):
		_preparing = {}
		return false
	if not gather_some(state, until):
		return true
	_preparing = {}
	var known: Dictionary = gather_end(state)
	if known.is_empty():
		return false
	remember(str(state["key"]), known)
	prepared += 1
	var cache: String = str(known["job"]["cache"])
	if not _made.has(cache):
		if threaded:
			_jobs.run(AHEAD_OWNER, _jobs.stamp(AHEAD_OWNER), SurroundMesh.work_of(known), _keep_made.bind(cache))
		else:
			_keep_made(SurroundMesh.work_of(known).call(), cache)
	return false

func _keep_made(made: Variant, cache: String) -> void:
	if made is Dictionary and not (made as Dictionary).is_empty() and not _made.has(cache):
		keep(made, cache)
		prepared_made += 1

static func gather_begin(catalogue: MapCatalogue, overlay: MapOverlay, window: MapWindow, space: StringName, storey: int,
		name: String, entered: String = "") -> Dictionary:
	var state: Dictionary = gather_state(catalogue, overlay, space, storey, window.origin, name, body_place(catalogue.layout, space, seen_from(window, entered)),
		left_to_land(window, space))
	var rooms: Array[String] = state["rooms"]
	var doors := grade_rooms(window, space, storey).duplicate()
	for id: String in doors:
		if id not in rooms:
			rooms.append(id)
	state["grade_doors"] = doors
	state["open_rock"] = open_rock(window, space, storey)
	state["window"] = window
	state["entered"] = entered
	state["sight"] = DiscoveryPolicy.of(catalogue).sight_revision
	state["discovered"] = discovered(catalogue)
	state["land_level"] = land_level(window, space, storey)
	return state

static func gather_state(catalogue: MapCatalogue, overlay: MapOverlay, space: StringName, storey: int, origin: Vector3i, name: String,
		inside: StringName, left: Dictionary[String, bool]) -> Dictionary:
	var holes: Array[Dictionary] = []
	var under: Array[String] = []
	var wedges: Array[Dictionary] = []
	var wells: Array[Rect2] = MallornFrames.cuts(space, origin)
	return {"key": name, "catalogue": catalogue, "overlay": overlay, "space": space, "storey": storey,
		"origin": origin, "rooms": SpaceRead.members_at(catalogue.layout, space, storey), "at": 0, "holes": holes, "wells": wells,
		"under": under, "wedges": wedges, "kinds": {}, "counts": {}, "looking_out": {}, "seeds": [], "has_sea": false, "land": FrameLandFile.has(catalogue, space),
		"inside": inside, "left": left}

static func gather_some(state: Dictionary, until: int) -> bool:
	var catalogue: MapCatalogue = state["catalogue"]
	var overlay: MapOverlay = state["overlay"]
	var layout: MapLayout = catalogue.layout
	var space: StringName = state["space"]
	var origin: Vector3i = state["origin"]
	var rooms: Array = state["rooms"]
	var sockets := BuildingIndex.resolved(catalogue, "sockets")
	var houses := BuildingIndex.standing(catalogue)
	var holes: Array[Dictionary] = state["holes"]
	var under: Array[String] = state["under"]
	var wedges: Array[Dictionary] = state["wedges"]
	var kinds: Dictionary = state["kinds"]
	var counts: Dictionary = state["counts"]
	var looking_out: Dictionary = state["looking_out"]
	var lands: FrameLandFile = FrameLandFile.of(catalogue)
	var at: int = state["at"]
	while at < rooms.size():
		var id: String = rooms[at]
		at += 1
		var known := catalogue.drawn(id)
		if known or houses.has(id):
			var sky: String = BakedRooms.look_sky(catalogue, id)
			if known:
				kinds[id] = sky
				counts[sky] = counts.get(sky, 0) + 1
				if sky == UNDERGROUND:
					under.append(id)
			var rect: Rect2 = SurroundMesh.window_rect(layout.rect_of(id), origin)
			var floor_y: float = RectIndex.room_transform(layout, id, space, origin).origin.y
			var hole: Dictionary = {"rect": rect, "floor": floor_y, "sky": sky}
			if bool(state["land"]) and BakedRooms.flag(catalogue, id, "bridge"):
				var axis := RoomFloor.dry_span(catalogue, id)
				if axis != Vector2.ZERO:
					hole["dry_dike"] = axis
			if bool(state["land"]) and lands.dike_under(space, id):
				hole["over_dike"] = true
			if land_lays_floor(state, lands, id, layout.rect_of(id)):
				hole["left_to_land"] = true
			var apart: bool = false
			if layout.has_elevation() and MapLayout.unit_room(layout, id):
				var own: float = layout.ground.raise_of(id)
				var cell: Vector3i = layout.cell_of(id)
				for dy: int in range(-1, 2):
					for dx: int in range(-1, 2):
						if dx == 0 and dy == 0:
							continue
						for other: Variant in layout.rooms_at(space, cell + Vector3i(dx, dy, 0)):
							apart = apart or absf(layout.ground.raise_of(str(other)) - own) > 0.02
			if apart:
				var relief: PackedFloat32Array = catalogue.layout.ground.plain_relief(id)
				if relief.size() >= ReliefMaths.LIFT_AT + 9:
					var tilted: bool = false
					for k: int in range(9):
						tilted = tilted or absf(relief[ReliefMaths.LIFT_AT + k]) > 0.02
					if tilted:
						hole["relief"] = relief
			if bool(state["land"]) and not hole.has("dry_dike") and not BakedRooms.flag(catalogue, id, "bridge"):
				if sockets.has(id) or (sky == ROOFED and not hole.has("relief") and not BakedRooms.flag(catalogue, id, "aloft")):
					hole["socket"] = true
					hole["storey"] = layout.storey_of(id)
			if bool(state["land"]):
				var drawn: Array[PackedFloat32Array] = RoomFloor.drawn_relief(catalogue, id)
				if not drawn.is_empty():
					hole["drawn_relief"] = drawn
			if bool(state["land"]) and known and overlay != null:
				var doorways: Array[Dictionary] = LandDoorways.of(catalogue, id, rect, floor_y)
				if not doorways.is_empty():
					hole["doorways"] = doorways
			if not bool(state["land"]) and BakedRooms.flag(catalogue, id, "open_water"):
				hole["sea"] = true
				state["has_sea"] = true
			holes.append(hole)
			var resolved: Dictionary = overlay.resolve(catalogue, id) if overlay != null and known else {}
			if known and bool(state["land"]):
				(state["wells"] as Array[Rect2]).append_array(LandHoles.room_well(catalogue, id, int(state["storey"]), origin, resolved))
				if BridgeCatalogue.over_chasm(catalogue, id):
					(state["wells"] as Array[Rect2]).append(rect)
			if overlay != null and known:
				if resolved.get("ceiling_unseen") == true and not (resolved.get("ceiling_rise") is float or resolved.get("ceiling_rise") is int):
					hole["dark"] = true
				var envelope: Variant = resolved.get("envelope")
				if envelope is Dictionary and OverlaySchema.finite_number((envelope as Dictionary).get("reach")):
					hole["reach"] = float(envelope["reach"])
					hole["side_reach"] = PlaceEnvelope.side_reaches(envelope, float(envelope["reach"]))
					hole["recesses"] = PlaceEnvelope.recesses_of(rect, envelope)
				var fronts: Array[String] = GroundKinds.front_sides(resolved)
				var seas: Array[String] = []
				if sky == OPEN and not bool(state["land"]):
					seas = GroundKinds.sea_sides(resolved)
				elif SpaceRead.is_ship(layout, space) and not SpaceRead.is_wreck(layout, space):
					seas = GroundKinds.SEA_SIDES.duplicate()
					fronts = seas
				for side: String in seas:
					var front: bool = side in fronts
					(state["seeds"] as Array).append({"rect": SurroundSea.sea_seed(rect, side, GroundKinds.SEA_FRONT_LIP if front else GroundKinds.SEA_LIP),
						"floor": floor_y, "sky": OPEN, "sea": true, "front": front, "virtual": true})
					state["has_sea"] = true
				var out: Variant = resolved.get("looks_out", null)
				if out is Dictionary and (SIDE_FACING.has(str(out.get("side", ""))) or str(out.get("side", "")) == "all"):
					looking_out[id] = out
					wedges.append(wedge_of(id, rect, floor_y, str(out["side"])))
		if until >= 0 and (at & 7) == 0 and Time.get_ticks_usec() >= until:
			break
	state["at"] = at
	return at >= rooms.size()

static func claimed_cut(layout: MapLayout, frame: StringName, cell: Vector3i, claimed: StringName, inside: StringName,
		left: Dictionary[String, bool]) -> Array[Rect2]:
	var record: Dictionary = layout.space(claimed)
	if LocalSpaceRoot.shelled(layout, record, str(record.get("display", ""))) and not SpaceRead.within(layout, inside, claimed):
		return [] as Array[Rect2]
	var plates: Array[Rect2] = []
	var kept: bool = false
	for id: String in layout.rooms_at(frame, cell):
		if not layout.realised(id) or layout.space_of(id) != claimed:
			continue
		var plate: Rect2 = layout.ground.plate_rect(id)
		if not plate.has_area():
			continue
		if left.has(id):
			kept = true
		else:
			plates.append(plate)
	if kept and plates.is_empty():
		return [] as Array[Rect2]
	return footprint_cut(cell, plates)

static func held_in(window: MapWindow, space: StringName) -> Dictionary[String, bool]:
	var inputs: LandInputsFile = window.surround.land_inputs
	if inputs == null:
		var none: Dictionary[String, bool] = {}
		return none
	return inputs.held_in(space)

static func land_lays_floor(state: Dictionary, lands: FrameLandFile, id: String, rect: Rect2) -> bool:
	var space: StringName = state["space"]
	return TypedRead.dict(state, "left").has(id) or (TypedRead.flag(state, "land") and (lands.banked_room(space, id, rect) or lands.beach_room(space, id)))

static func left_to_land(window: MapWindow, space: StringName) -> Dictionary[String, bool]:
	var held: Dictionary[String, bool] = held_in(window, space)
	var left: Dictionary[String, bool] = {}
	for id: String in held:
		if GroundTextures.left_to_land(false, held, id, window.floor_drawn):
			left[id] = true
	return left

static func body_place(layout: MapLayout, frame: StringName, current: String) -> StringName:
	if not layout.room_table.has(current):
		return &""
	var place: StringName = layout.space_of(current)
	var steps: int = 0
	while place != MapLayout.WORLD and steps < 64:
		var parent: StringName = layout.parent_of(place)
		if parent == frame:
			return place
		place = parent
		steps += 1
	return &""

static func footprint_cut(cell: Vector3i, plates: Array[Rect2]) -> Array[Rect2]:
	var square: Rect2 = RectIndex.cell_rect(cell)
	if plates.is_empty():
		return [square] as Array[Rect2]
	var cuts: Array[Rect2] = []
	for plate: Rect2 in plates:
		var part: Rect2 = plate.intersection(square)
		if part.has_area():
			cuts.append(part)
	return cuts

static func land_of(state: Dictionary, grounds: Array, floors: Array) -> Dictionary:
	if not bool(state["land"]):
		return {}
	var shown := TypedRead.int_of(state, "land_level", TypedRead.int_of(state, "storey"))
	return SurroundMesh.land_values(state["catalogue"], state["space"], state["origin"], grounds, shown, floors, state["wells"], state.get("overlay") as MapOverlay)

static func job_floors(state: Dictionary, holes: Array[Dictionary]) -> Array:
	if not bool(state["land"]):
		return []
	var floors := FrameLand.floors_of(holes)
	var catalogue: MapCatalogue = state["catalogue"]
	var layout := catalogue.layout
	var space: StringName = state["space"]
	var storey: int = state["storey"]
	var hill := TypedRead.dict(TypedRead.dict(layout.space(space), "entry"), "hillside")
	if not hill.has("storey") or TypedRead.int_of(hill, "storey") != storey:
		return floors
	var origin: Vector3i = state["origin"]
	var left: Dictionary[String, bool] = state["left"]
	var doors := TypedRead.arr(state, "grade_doors")
	for id: String in SpaceRead.members_of(layout, space):
		if RectIndex.authored_cell(layout, id).z == storey or left.has(id) or id in doors or not catalogue.drawn(id):
			continue
		if layout.frame_of(id) != space or StoreyRead.standing_hill(layout, id).is_empty():
			continue
		var drawn := RoomFloor.drawn_relief(catalogue, id)
		if drawn.is_empty():
			continue
		var plot := {"rect": SurroundMesh.window_rect(layout.rect_of(id), origin),
			"floor": RectIndex.room_transform(layout, id, space, origin).origin.y, "drawn_relief": drawn}
		if FrameLand.slopes(plot):
			floors.append(plot)
	return floors

static func gather_end(state: Dictionary) -> Dictionary:
	var catalogue: MapCatalogue = state["catalogue"]
	var overlay: MapOverlay = state["overlay"]
	var window: MapWindow = state["window"]
	var layout: MapLayout = catalogue.layout
	var space: StringName = state["space"]
	var storey: int = state["storey"]
	var origin: Vector3i = state["origin"]
	var holes: Array[Dictionary] = state["holes"]
	var land: Dictionary = front_land(catalogue, overlay, space)
	var claims: Dictionary = SpaceRead.footprints(layout, space)
	for cell: Vector3i in claims:
		if cell.z == storey and DiscoveryPolicy.of(catalogue).space_drawn(catalogue, StringName(str(claims[cell]))):
			var rect: Rect2 = SurroundMesh.window_rect(RectIndex.cell_rect(cell), origin)
			if SpaceRead.is_ship(layout, StringName(str(claims[cell]))):
				(state["seeds"] as Array).append({"rect": rect, "floor": RectIndex.units(cell - origin).y, "sky": OPEN,
					"sea": true, "virtual": true})
				state["has_sea"] = true
				continue
			var cuts: Array[Rect2] = claimed_cut(layout, space, cell, StringName(str(claims[cell])), state["inside"], state["left"]) if bool(state["land"]) \
				else footprint_cut(cell, [] as Array[Rect2])
			var stands: float = RectIndex.footprint_transform(layout, StringName(str(claims[cell]))).origin.y - RectIndex.units(origin).y
			for cut: Rect2 in cuts:
				holes.append({"rect": SurroundMesh.window_rect(cut, origin), "floor": stands, "sky": ""})
	holes.append_array(ChimneyLevels.holes_for(catalogue, space, storey, origin))
	for id: String in TypedRead.arr(state, "open_rock"):
		holes.append({"rect": SurroundMesh.window_rect(layout.rect_of(id), origin), "floor": RectIndex.units(Vector3i(0, 0, storey) - origin).y,
			"sky": UNDERGROUND, "void": true})
	if holes.is_empty():
		return {}
	var own_holes: int = holes.size()
	holes.append_array(way_tiles(catalogue, window, space, storey, holes, ways_in_sight(catalogue, window, space, storey, str(state["entered"]))))
	var way_holes: int = holes.size() - own_holes
	var rock: Color = rock_of(catalogue, overlay, state["under"])
	var look: Dictionary = {"rock": rock, "grounds": land["grounds"], "green": land["green"], "wedges": state["wedges"]}
	var works: Dictionary = SurroundMesh.earthworks_of(catalogue, space, storey, origin)
	if not works.is_empty():
		look["earthworks"] = works
	var frame_land: FrameLandFile = FrameLandFile.of(catalogue)
	if bool(state["land"]):
		look["land_cap"] = {"file": frame_land, "frame": str(space), "origin": origin, "storey": storey}
	if SurroundMesh.shelled(frame_land, space, storey):
		look["shell_plane"] = {"file": frame_land, "frame": str(space), "storey": storey, "origin": origin,
			"closed": closed_cells(catalogue, window, space, storey)}
	if bool(state["has_sea"]) and not bool(state["land"]):
		var level: float = SeaRead.sea_level(catalogue.layout, space, storey)
		if not is_nan(level):
			for seed: Dictionary in state["seeds"]:
				var free: bool = true
				for hole: Dictionary in holes:
					if not bool(hole.get("virtual", false)) and (hole["rect"] as Rect2).grow(-0.01).intersects((seed["rect"] as Rect2).grow(-0.2)):
						free = false
						break
				if free:
					holes.append(seed)
			look["sea_y"] = level - RectIndex.units(origin).y
	look["relief"] = layout.ground
	look["way_land"] = WayLand.of(catalogue, window, space, storey, ways_in_sight(catalogue, window, space, storey, str(state["entered"])))
	var seed: int = hash(str(space))
	var job := {"views": views_of(catalogue, window, space, state["wedges"]),
		"frame_land": state["land"], "grounds": land["grounds"], "storey": storey, "floors": job_floors(state, holes)}
	if SpaceRead.is_wreck(layout, space):
		look["green"] = 0.0
		var level: float = SeaRead.sea_level(catalogue.layout, space, storey)
		if not is_nan(level):
			var bounds := Rect2()
			for hole: Dictionary in holes:
				bounds = hole["rect"] if bounds.size == Vector2.ZERO else bounds.merge(hole["rect"])
			job["under_sea"] = {"y": level - RectIndex.units(origin).y, "rect": bounds}
	var land_values: Dictionary = land_of(state, land["grounds"], job["floors"])
	job["cache"] = cache_of(seed, look, holes, land_values)
	return {"job": job, "frame": space, "level": storey, "kinds": state["kinds"], "counts": state["counts"], "land": land_values,
		"looking_out": (state["looking_out"] as Dictionary).duplicate(true), "ground": land["grounds"][0], "rock": rock,
		"holes": holes, "own_holes": own_holes, "way_holes": way_holes, "look": look, "seed": seed, "sight": state["sight"],
		"discovered": state["discovered"]}

static func cache_of(seed: int, look: Dictionary, holes: Array[Dictionary], land: Dictionary) -> String:
	return "%d|%s|%s|land %s" % [seed, look, holes.hash(), land.get("key", "")]

func ways_alone_differ(catalogue: MapCatalogue) -> bool:
	return not _known.is_empty() and _known["sight"] == DiscoveryPolicy.of(catalogue).sight_revision \
		and _known["discovered"] == discovered(catalogue) \
		and not TypedRead.dict(_known, "job").has("under_sea")

static func other_ways(known: Dictionary, catalogue: MapCatalogue, window: MapWindow) -> Dictionary:
	var theirs: Array[Dictionary] = known["holes"]
	var own: int = known["own_holes"]
	var holes: Array[Dictionary] = theirs.slice(0, own)
	var space: StringName = known["frame"]
	var storey: int = known["level"]
	holes.append_array(way_tiles(catalogue, window, space, storey, holes, ways_in_sight(catalogue, window, space, storey)))
	var way_holes: int = holes.size() - own
	holes.append_array(theirs.slice(own + int(known["way_holes"])))
	var other: Dictionary = known.duplicate()
	other["holes"] = holes
	other["way_holes"] = way_holes
	var job: Dictionary = (known["job"] as Dictionary).duplicate()
	var look: Dictionary = (known["look"] as Dictionary).duplicate()
	look["way_land"] = WayLand.of(catalogue, window, space, storey, ways_in_sight(catalogue, window, space, storey))
	other["look"] = look
	job["cache"] = cache_of(int(known["seed"]), look, holes, known["land"])
	other["job"] = job
	return other

func _take_made(made: Variant, job: Dictionary) -> void:
	var results: Dictionary = made if made is Dictionary else {}
	if job["key"] == key or worth_showing(results, job):
		take(results, job)
	elif not results.is_empty():
		keep(results, str(job["cache"]))
	if _drawn != key and not key.is_empty():
		make_known(Time.get_ticks_usec(), 0.0)

func worth_showing(made: Dictionary, job: Dictionary) -> bool:
	if made.is_empty() or (body != null and int(job["discovered"]) <= _drawn_revision):
		return false
	return not hides_a_find(made["over"], int(job["discovered"]))

func hides_a_find(over: Dictionary, since: int) -> bool:
	if since == discovered(_catalogue):
		return false
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(_catalogue)
	if since < policy.configured_at:
		return true
	var layout: MapLayout = _catalogue.layout
	for change: Array in policy.changes_since(since):
		var id: String = str(change[2])
		if str(change[1]) != "visit" or layout.frame_of(id) != frame or layout.storey_of(id) != level:
			continue
		var top: float = RectIndex.room_transform(layout, id, frame, map_window.origin).origin.y + FIND_COVER
		if SurroundMesh.stands_over(over, SurroundMesh.window_rect(layout.rect_of(id), map_window.origin), top):
			return true
	return false

func restore(known: Dictionary, catalogue: MapCatalogue, window: MapWindow) -> void:
	map_window = window
	_catalogue = catalogue
	frame = known["frame"]
	level = known["level"]
	adopt(known)
	make_known(Time.get_ticks_usec(), 0.0)

static func ways_in_sight(catalogue: MapCatalogue, window: MapWindow, space: StringName, storey: int, entered: String = "") -> Array:
	var land: FrameLandFile = FrameLandFile.of(catalogue)
	var ways := land.way_out_cells(space).filter(func(way: Array) -> bool: return not CaveSecretFaces.closes(catalogue, str(way[0]), str(way[1])))
	var layout: MapLayout = catalogue.layout
	var from: String = seen_from(window, entered)
	if ways.is_empty() or not layout.room_table.has(from) or layout.frame_of(from) != space or not SurroundMesh.shelled(land, space, storey):
		return ways
	var here: Vector2 = SurroundMesh.window_rect(layout.rect_of(from), window.origin).get_center()
	return ways.filter(func(way: Array) -> bool:
		return layout.room_table.has(str(way[0])) and mouth_in_sight(here, SurroundMesh.window_rect(layout.rect_of(str(way[0])), window.origin), str(way[1])))

static func closed_cells(catalogue: MapCatalogue, window: MapWindow, space: StringName, storey: int) -> Array[Rect2]:
	var none: Array[Dictionary] = []
	var closed := FrameLandFile.of(catalogue).way_out_cells(space).filter(func(way: Array) -> bool:
		return CaveSecretFaces.closes(catalogue, str(way[0]), str(way[1])))
	var cells: Array[Rect2] = []
	for tile: Dictionary in way_tiles(catalogue, window, space, storey, none, closed):
		cells.append(tile["rect"])
	return cells

static func mouth_in_sight(here: Vector2, room: Rect2, side: String) -> bool:
	if not SIDE_FACING.has(side):
		return false
	var facing: Vector2 = SIDE_FACING[side]
	var off: Vector2 = here - room.get_center()
	return absf(facing.cross(off)) < absf(facing.cross(room.size)) * 0.5 and facing.dot(off) < absf(facing.dot(room.size)) * 0.5

static func way_tiles(catalogue: MapCatalogue, window: MapWindow, space: StringName, storey: int, holes: Array[Dictionary],
		ways: Array) -> Array[Dictionary]:
	var layout: MapLayout = catalogue.layout
	var tiles: Array[Dictionary] = []
	for way: Variant in ways:
		var room: String = str((way as Array)[0])
		var side: String = str((way as Array)[1])
		if not catalogue.drawn(room) or layout.frame_of(room) != space or not SIDE_FACING.has(side):
			continue
		if RectIndex.authored_cell(layout, room).z != storey:
			continue
		var rect: Rect2 = SurroundMesh.window_rect(layout.rect_of(room), window.origin)
		var there: Rect2
		match side:
			"west": there = Rect2(Vector2(rect.position.x - TILE, rect.position.y), Vector2(TILE, rect.size.y))
			"east": there = Rect2(Vector2(rect.end.x, rect.position.y), Vector2(TILE, rect.size.y))
			"north": there = Rect2(Vector2(rect.position.x, rect.position.y - TILE), Vector2(rect.size.x, TILE))
			_: there = Rect2(Vector2(rect.position.x, rect.end.y), Vector2(rect.size.x, TILE))
		var covered: bool = false
		for hole: Dictionary in holes:
			covered = covered or (hole["rect"] as Rect2).grow(-0.01).intersects(there)
		if not covered:
			tiles.append({"rect": there, "floor": RectIndex.room_transform(layout, room, space, window.origin).origin.y, "sky": OPEN, "virtual": true})
	return tiles

static func wedge_of(id: String, rect: Rect2, floor_y: float, side: String) -> Dictionary:
	if side == "all":
		var centre: Vector2 = rect.get_center()
		return {"room": id, "apex": centre, "facing": Vector2.ZERO, "side": centre, "floor": floor_y, "half": rect.size * 0.5}
	var facing: Vector2 = SIDE_FACING[side]
	var half_side: float = (rect.size.y if facing.x != 0.0 else rect.size.x) * 0.5
	var half_depth: float = (rect.size.x if facing.x != 0.0 else rect.size.y) * 0.5
	var middle: Vector2 = rect.get_center() + facing * half_depth
	return {"room": id, "apex": middle - facing * half_side * WEDGE_BACK, "facing": facing, "side": middle, "floor": floor_y}

static func views_of(catalogue: MapCatalogue, window: MapWindow, space: StringName, wedges: Array[Dictionary]) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var layout: MapLayout = catalogue.layout
	var front_room: String = str(layout.front_way(outer_space(layout, space)).get("room", ""))
	if wedges.is_empty() or not catalogue.room_table.has(front_room) or layout.frame_of(front_room) != MapLayout.WORLD:
		return found
	var at: Vector3 = MapHorizon.room_pose(layout, front_room, window.origin).origin
	var cell: Vector3i = catalogue.room_table.coordinate(front_room)
	for wedge: Dictionary in wedges:
		var side: Vector2 = wedge["side"]
		var facing: Vector2 = wedge["facing"]
		var place := Vector3(side.x + facing.x * (LIP + TILE), float(wedge["floor"]) - VIEW_DROP, side.y + facing.y * (LIP + TILE))
		if wedge.has("half"):
			place = round_place(catalogue, window, space, wedge)
		found.append({"room": wedge["room"], "shift": place - at, "wedge": wedge, "front_room": front_room, "cell": Vector2(cell.x, cell.y),
			"ground": place.y})
	return found

static func round_place(catalogue: MapCatalogue, window: MapWindow, space: StringName, wedge: Dictionary) -> Vector3:
	var layout: MapLayout = catalogue.layout
	var front: Dictionary = layout.front_way(outer_space(layout, space))
	var front_room: String = str(front.get("room", ""))
	var entrance: String = str(front.get("to", ""))
	var middle: Vector2 = wedge["side"]
	var place := Vector3(middle.x, float(wedge["floor"]) - VIEW_DROP, middle.y)
	if not catalogue.drawn(entrance) or layout.frame_of(entrance) != space:
		return place
	place.y = RectIndex.room_transform(layout, entrance, space, window.origin).origin.y
	for side: String in SIDE_FACING:
		if front_room in catalogue.room_table.leads(entrance, side):
			var step: Vector2 = SIDE_FACING[side]
			place += Vector3(step.x, 0.0, step.y) * TILE
			break
	return place

func add_views(wanted: Array) -> void:
	if wanted.is_empty() or map_window == null:
		return
	var ground: Dictionary = map_window.horizon.world_ground(_catalogue)
	var parent: Node = map_window.get_parent()
	var horizon: Node = parent.get("horizon_view") as Node if parent != null else null
	for entry: Dictionary in wanted:
		var room: String = entry["room"]
		var node := Node3D.new()
		node.name = "LooksOut_" + room.validate_node_name()
		node.position = entry["shift"]
		node.set_meta("evidence", "the hand entry looks_out of %s: the world seen from the front room %s" % [room, entry["front_room"]])
		add_child(node)
		views[room] = node
		var wedge: Dictionary = entry["wedge"]
		var tiles := ShaderMaterial.new()
		tiles.shader = TILE_WEDGE_SHADER
		var land := MeshInstance3D.new()
		land.name = "Land"
		var plane := ShapeLibrary.make_plane(Vector2(SKIRT * 2.0, SKIRT * 2.0))
		land.mesh = plane
		land.material_override = MaterialLibrary.standard(ground_color, 1.0)
		land.layers = RenderLayers.OUTSIDE_LAYER
		DrawReach.none(land)
		node.add_child(land)
		var sunk: float = front_height(entry) if wedge.has("half") else 0.0
		land.global_position = global_transform * Vector3((entry["wedge"]["side"] as Vector2).x, float(entry["ground"]) - 0.4 - sunk,
			(entry["wedge"]["side"] as Vector2).y)
		for name: String in ["darkness", "world_on", "lit_share"]:
			tiles.set_shader_parameter(name, 0.0)
		tiles.set_shader_parameter("reach", 1.0e6)
		set_wedge(tiles, wedge)
		if wedge.has("half"):
			stand_on_land(tiles, map_window.horizon.material, entry)
		node.set_meta("tiles", tiles)
		for batch: Variant in [ground.get("multimesh"), ground.get("tiles")]:
			if batch is MultiMesh:
				var part: MultiMeshInstance3D = DrawReach.batch(batch as MultiMesh, 1.0)
				part.name = "World"
				part.material_override = tiles
				DrawReach.none(part)
				node.add_child(part)
		if horizon == null or not bool(horizon.get("built")):
			continue
		var relief := ShaderMaterial.new()
		relief.shader = RELIEF_WEDGE_SHADER
		var source: ShaderMaterial = horizon.get("material")
		for name: String in ["ramp_near", "ramp_far", "max_angle", "haze_distance", "haze_cap", "base", "shade"]:
			relief.set_shader_parameter(name, source.get_shader_parameter(name))
		relief.set_shader_parameter("window_center", Vector2(1.0e7, 1.0e7))
		relief.set_shader_parameter("window_half", 0.0)
		relief.set_shader_parameter("world_on", 0.0)
		set_wedge(relief, wedge)
		if wedge.has("half"):
			stand_on_land(relief, horizon.get("material"), entry)
		node.set_meta("relief_view", relief)
		var holder := Node3D.new()
		holder.name = "Horizon"
		holder.position = (horizon as Node3D).position
		node.add_child(holder)
		var landmarks: Object = horizon.get("landmarks")
		var chosen: Dictionary = landmarks.call("visible", entry["cell"], true) if bool(landmarks.get("resolved")) else {}
		var ridges: Array = (horizon.get("stats") as Dictionary).get("ridges", [])
		var sees: Variant = (looking_out.get(room, {}) as Dictionary).get("sees", [])
		if sees is Array:
			for key: String in ridges + (horizon.get("pieces") as Dictionary).keys():
				if key.get_slice("/", 0) in sees:
					chosen[key] = 1.0
		var strength: float = 0.0
		for key: String in chosen:
			if key in ridges:
				strength = maxf(strength, float(chosen[key]))
		var pieces: Dictionary = horizon.get("pieces")
		var shown: Array[Array] = []
		if strength > 0.0 and (bool(horizon.get("ranges")) or wedge.has("half")):
			shown.append([(horizon.get("relief") as MeshInstance3D).mesh, strength])
		for key: String in chosen:
			if pieces.has(key) and not key in ridges:
				shown.append([(pieces[key] as MeshInstance3D).mesh, float(chosen[key])])
		for item: Array in shown:
			if item[0] == null:
				continue
			var part := MeshInstance3D.new()
			part.mesh = item[0]
			part.scale = Vector3(1.0, maxf(float(item[1]), 0.001), 1.0)
			part.material_override = relief
			DrawReach.none(part)
			holder.add_child(part)

func front_height(entry: Dictionary) -> float:
	if terrain == null or terrain.get("surface") == null or not bool(terrain.get("surface").get("loaded")):
		return 0.0
	return float(terrain.call("height_under", _catalogue.layout.rect_of(str(entry["front_room"]))))

func stand_on_land(material: ShaderMaterial, source: ShaderMaterial, entry: Dictionary) -> void:
	if source == null or source.get_shader_parameter("world_height") == null:
		return
	for name: String in LAND_UNIFORMS:
		var value: Variant = source.get_shader_parameter(name)
		if value != null:
			material.set_shader_parameter(name, value)
	material.set_meta("land_source", source)
	material.set_meta("land_shift", entry["shift"])
	material.set_shader_parameter("world_origin", land_origin(material))
	material.set_shader_parameter("world_on", 1.0)
	material.set_shader_parameter("world_focus_height", front_height(entry))
	material.set_shader_parameter("world_ramp_near", 0.0)
	material.set_shader_parameter("world_ramp_far", 0.0)

static func land_origin(material: ShaderMaterial) -> Vector2:
	var source: ShaderMaterial = material.get_meta("land_source")
	var shift: Vector3 = material.get_meta("land_shift")
	var origin: Vector2 = source.get_shader_parameter("world_origin")
	return origin - Vector2(shift.x, -shift.z) / Grid.SIZE

func set_wedge(material: ShaderMaterial, wedge: Dictionary) -> void:
	var apex: Vector2 = wedge["apex"]
	var side: Vector2 = wedge["side"]
	var place: Transform3D = global_transform if is_inside_tree() else Transform3D.IDENTITY
	var global_apex: Vector3 = place * Vector3(apex.x, 0.0, apex.y)
	var global_side: Vector3 = place * Vector3(side.x, 0.0, side.y)
	material.set_shader_parameter("wedge_apex", Vector2(global_apex.x, global_apex.z))
	material.set_shader_parameter("wedge_side", Vector2(global_side.x, global_side.z))
	material.set_shader_parameter("wedge_facing", wedge["facing"])
	material.set_shader_parameter("wedge_cos", WEDGE_COS)
	material.set_shader_parameter("wedge_lip", ROUND_LIP if wedge.has("half") else LIP + 3.0)
	material.set_shader_parameter("wedge_half", wedge.get("half", Vector2.ZERO))

func update_views() -> void:
	if (views.is_empty() and not city.visible) or map_window == null or not visible:
		return
	var parent: Node = map_window.get_parent()
	var lighting: MapLighting = parent.get("lighting") as MapLighting if parent != null else null
	if lighting == null:
		return
	city.haze(lighting.sky_view.get("horizon", SkyModel.DAY_HORIZON) as Color)
	var tint: Color = lighting.tint()
	var values: Dictionary = lighting.dome.values
	for node: Node3D in views.values():
		var tiles: ShaderMaterial = TypedRead.meta(node, &"tiles")
		if tiles != null:
			tiles.set_shader_parameter("sky_tint", Vector3(tint.r, tint.g, tint.b))
		var relief: ShaderMaterial = TypedRead.meta(node, &"relief_view")
		for material: ShaderMaterial in [tiles, relief]:
			if material != null and material.has_meta("land_source"):
				material.set_shader_parameter("world_origin", land_origin(material))
		if relief == null:
			continue
		relief.set_shader_parameter("fade", clampf(lighting.closeness(), 0.0, 1.0))
		relief.set_shader_parameter("sky_tint", Vector3(tint.r, tint.g, tint.b))
		relief.set_shader_parameter("horizon_color", values.get("horizon_color", lighting.shown.get("horizon", SkyModel.DAY_HORIZON)))
		relief.set_shader_parameter("glow_color", values.get("glow_color", SkyModel.WARM_HORIZON))
		relief.set_shader_parameter("glow", float(values.get("glow", 0.0)))
		relief.set_shader_parameter("cloud_light", values.get("cloud_light", Color(0.92, 0.93, 0.95)))
		relief.set_shader_parameter("cloud", float(lighting.mix.get("cloud", 0.0)))
		relief.set_shader_parameter("sun_direction", lighting.dome.sun_direction)
		relief.set_shader_parameter("daylight", float(lighting.hours.get("daylight", 1.0)))

static func land_made(land_key: String) -> Dictionary:
	for kept: Dictionary in _made.values():
		if kept["land_key"] == land_key:
			return kept["land"]
	return {}

func clear() -> void:
	clear_drawn()
	kinds.clear()
	counts.clear()
	looking_out.clear()
	stats = {}

func clear_drawn() -> void:
	_drawn = ""
	for child: Node in get_children():
		if child == city:
			continue
		remove_child(child)
		child.queue_free()
	views.clear()
	body = null
	rock = null
	ground = null
	exposed_soil = null
	waters.clear()
	_tops = PackedFloat32Array()
	_over = {}
	tufts.clear()

static func keep(made: Dictionary, cache: String) -> Dictionary:
	var kept: Dictionary = {"rock": made["meshes"]["rock"], "ground": made["meshes"]["ground"], "cover": made["cover"],
		"tops": made["tops"], "over": made["over"], "grid_origin": made["grid_origin"], "columns": made["columns"], "rows": made["rows"],
		"vertices": made["vertices"], "rock_points": made["rock"], "ground_points": made["ground"], "make_ms": made["ms"],
		"tiles": made["tiles"], "sea": made["meshes"]["sea"], "sea_y": made.get("sea_y", NAN),
		"field": made.get("field", null), "land": made["meshes"]["land"], "land_key": made["land_key"],
		"way_land": made["meshes"]["way_land"], "way_water": made["meshes"]["way_water"],
		"way_trees": made["way_trees"]}
	_made[cache] = kept
	_made_order.erase(cache)
	_made_order.append(cache)
	while _made_order.size() > CACHE_MOST:
		_made.erase(_made_order.pop_front())
	return kept

func take(made: Dictionary, job: Dictionary) -> void:
	var taking: int = Time.get_ticks_usec()
	clear_drawn()
	_drawn = str(job["key"])
	_drawn_revision = int(job["discovered"])
	var cache: String = str(job.get("cache", ""))
	var kept: Dictionary = _made.get(cache, {})
	if kept.is_empty():
		if made.is_empty():
			return
		kept = keep(made, cache)
	_tops = kept["tops"]
	_over = kept["over"]
	_grid_origin = kept["grid_origin"]
	_columns = kept["columns"]
	_rows = kept["rows"]
	body = Node3D.new()
	body.name = "Body"
	body.set_meta("evidence", "the instance's rooms' skies (MapLighting.sky_of()) round the storey drawn")
	add_child(body)
	var looks: Dictionary = materials()
	if kept["rock"] != null:
		rock = MeshInstance3D.new()
		rock.name = "Rock"
		rock.mesh = kept["rock"]
		rock.material_override = looks["rock"]
		DrawReach.none(rock)
		rock.layers = RenderLayers.OUTSIDE_LAYER
		body.add_child(rock)
	if bool(job.get("frame_land", false)):
		FrameLand.add_to(body, kept.get("land", {}), FrameLandFile.of(_catalogue), frame, frame_material(looks["ground"]))
		plant_groves(TypedRead.dict(TypedRead.dict(kept, "land"), "trees"))
	elif kept["ground"] != null:
		ground = MeshInstance3D.new()
		ground.name = "Ground"
		ground.mesh = kept["ground"]
		exposed_soil = frame_material(looks["ground"])
		ground.material_override = exposed_soil
		DrawReach.none(ground)
		ground.layers = RenderLayers.OUTSIDE_LAYER
		body.add_child(ground)
	if kept["way_land"] != null:
		var beyond := MeshInstance3D.new()
		beyond.name = "WayLand"
		beyond.mesh = kept["way_land"]
		beyond.material_override = frame_material(looks["ground"], true)
		DrawReach.none(beyond)
		beyond.layers = RenderLayers.OUTSIDE_LAYER
		body.add_child(beyond)
	plant_groves(TypedRead.dict(kept, "way_trees"))
	if kept["way_water"] != null:
		var sheet := MeshInstance3D.new()
		sheet.name = "WayWater"
		sheet.mesh = kept["way_water"]
		sheet.material_override = WaterReachesScript.dressed(sheet, MaterialLibrary.fresh())
		DrawReach.none(sheet)
		sheet.layers = RenderLayers.OUTSIDE_LAYER
		body.add_child(sheet)
	city.follow(frame, map_window.origin, _catalogue, threaded)
	waters.take(kept, job)
	tufts.add_cover({} if bool(job.get("frame_land", false)) else kept["cover"])
	add_views(job.get("views", []))
	faded = false
	show_outside()
	var started: int = int(job.get("started", Time.get_ticks_usec()))
	stats = {"ms": (Time.get_ticks_usec() - started) / 1000.0, "rooms_ms": job.get("gathered", 0.0), "make_ms": kept["make_ms"],
		"take_ms": (Time.get_ticks_usec() - taking) / 1000.0,
		"kept": made.is_empty(), "vertices": kept["vertices"], "tiles": kept["tiles"], "rooms": kinds.size(), "tufts": tufts.tuft_count,
		"skies": counts.duplicate(), "rock": kept["rock_points"], "ground": kept["ground_points"]}

func plant_groves(trees: Dictionary) -> void:
	for species: String in trees:
		var piece: String = GROVE_MODELS[species]
		var mesh := Filler.dressed(piece, "", {}, false)
		var chunks: Dictionary[Vector2i, Array] = {}
		var scale_by := NatureKit.scale_for(piece, 1.0)
		for tree: Transform3D in TypedRead.arr(trees, species):
			var chunk := Vector2i((Vector2(tree.origin.x, tree.origin.z) / (Grid.SIZE * 5.0)).floor())
			if not chunks.has(chunk):
				chunks[chunk] = []
			chunks[chunk].append(Transform3D(tree.basis.scaled(Vector3.ONE * scale_by), tree.origin))
		for chunk: Vector2i in chunks:
			var poses: Array[Transform3D] = []
			poses.assign(chunks[chunk])
			var batch := MultiMesh.new()
			batch.transform_format = MultiMesh.TRANSFORM_3D
			batch.mesh = mesh
			batch.instance_count = poses.size()
			var largest := 0.0
			for index: int in poses.size():
				largest = maxf(largest, poses[index].basis.y.length())
				batch.set_instance_transform(index, poses[index])
			var layer := DrawReach.batch(batch, largest)
			layer.name = "Grove_%s_%d_%d" % [species, chunk.x, chunk.y]
			layer.layers = RenderLayers.OUTSIDE_LAYER
			layer.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
			DrawReach.tree(layer)
			body.add_child(layer)

func frame_material(fallback: ShaderMaterial, rocky: bool = false) -> ShaderMaterial:
	if _catalogue == null or RenderPath.method() == "gl_compatibility":
		return fallback
	var maps := TypedRead.dict_of(_catalogue.derived_get(RoomAttach.FLOOR_MAPS, GroundProducer.LAND))
	if not maps.has("gs_albedo_map"):
		return fallback
	var active := current_land()
	var origin: Vector3i = active.get("origin", map_window.origin if map_window != null else Vector3i.ZERO)
	var cover: ImageTexture
	var corner := Vector2.ZERO
	var scale_uv := 0.0
	var roads: Array[PackedColorArray] = []
	if not active.is_empty():
		var file: FrameLandFile = active["file"]
		roads = way_roads(_catalogue, file, frame, origin)
		var plane := file.cover_plane(frame)
		if not plane.is_empty():
			var info := file.entry(frame)
			var per := int(file.header.get("per", 8))
			var image := Image.create_from_data(int(info["wide"]) * per, int(info["deep"]) * per, false, Image.FORMAT_R8, plane)
			cover = ImageTexture.create_from_image(image)
			corner = Vector2(FrameLand.window_x(info, per, origin, 0), FrameLand.window_z(info, per, origin, 0))
			scale_uv = float(per) / Grid.SIZE
	return MaterialLibrary.of_shader(FRAME_SOIL, {
		"frame_cover": cover, "cover_scale": scale_uv, "cover_corner": corner,
		"gravel_sample": RoomAttach.floor_sample(CoverCodecs.LAYER_GRAVEL),
		"rock_sample": RoomAttach.floor_sample(CoverCodecs.LAYER_ROCK),
		"sand_sample": RoomAttach.floor_sample(CoverCodecs.LAYER_SAND),
		"use_texture": false, "gs_albedo_map": maps["gs_albedo_map"],
		"grass_sample": RoomAttach.floor_sample(CoverCodecs.LAYER_GRASS_SHORT),
		"soil_sample": RoomAttach.floor_sample(CoverCodecs.LAYER_WORN_GROUND),
		"soil_origin": Vector2(origin.x, -origin.y) * Grid.SIZE,
		"way_roads": road_texture(roads), "way_road_count": roads.size(), "rock_by_alpha": rocky,
	})

static func way_roads(catalogue: MapCatalogue, file: FrameLandFile, space: StringName, origin: Vector3i) -> Array[PackedColorArray]:
	var found: Array[PackedColorArray] = []
	var info := file.entry(space)
	if info.is_empty():
		return found
	var per := int(file.header.get("per", 8))
	var first := Vector2(FrameLand.window_x(info, per, origin, 0), FrameLand.window_z(info, per, origin, 0))
	var last := Vector2(FrameLand.window_x(info, per, origin, int(info["wide"]) * per),
		FrameLand.window_z(info, per, origin, int(info["deep"]) * per))
	var layout: MapLayout = catalogue.layout
	var knowledge: WayKnowledge = DiscoveryPolicy.of(catalogue)
	for way: Variant in file.way_out_cells(space):
		var room: String = str((way as Array)[0])
		var side: String = str((way as Array)[1])
		if not catalogue.drawn(room) or layout.frame_of(room) != space:
			continue
		for far: String in catalogue.known_targets(room, side):
			var road := TypedRead.dict_of(KnownWays.roads(catalogue, far, knowledge).get(ExitRule.BACK.get(side, "")))
			var style: String = str(road.get("style", ""))
			if not WAY_ROAD_LOOKS.has(style):
				continue
			var strip := way_strip(SurroundMesh.window_rect(layout.rect_of(room), origin), side,
				TypedRead.num(road, "width"), first, last, TypedRead.num(road, "offset"))
			if strip.has_area():
				var look: Vector4 = WAY_ROAD_LOOKS[style]
				var sample := RoomAttach.floor_sample(int(look.x))
				found.append(PackedColorArray([Color(strip.position.x, strip.position.y, strip.end.x, strip.end.y),
					Color(sample.x, sample.y, sample.z, sample.w), Color(look.y, look.z, look.w, 0.0)]))
				break
	return found

static func way_strip(room: Rect2, side: String, width: float, first: Vector2, last: Vector2, offset: float = 0.0) -> Rect2:
	var middle := room.get_center()
	if side == "north" or side == "south":
		middle.x += offset
	else:
		middle.y -= offset
	var from := Vector2(middle.x - width * 0.5, middle.y - width * 0.5)
	var to := Vector2(middle.x + width * 0.5, middle.y + width * 0.5)
	match side:
		"north":
			from.y = first.y
			to.y = room.position.y + WAY_ROAD_UNDER
		"south":
			from.y = room.end.y - WAY_ROAD_UNDER
			to.y = last.y
		"west":
			from.x = first.x
			to.x = room.position.x + WAY_ROAD_UNDER
		"east":
			from.x = room.end.x - WAY_ROAD_UNDER
			to.x = last.x
		_:
			return Rect2()
	return Rect2(from, to - from)

static func road_texture(roads: Array[PackedColorArray]) -> ImageTexture:
	if roads.is_empty():
		return null
	var image := Image.create_empty(roads.size(), 3, false, Image.FORMAT_RGBAF)
	for column: int in range(roads.size()):
		for row: int in range(3):
			image.set_pixel(column, row, roads[column][row])
	return ImageTexture.create_from_image(image)

func materials() -> Dictionary:
	if _materials.is_empty():
		var stone: ShaderMaterial = Palette.shade(null, Color.WHITE, 1.0, 0.0, Palette.DETAIL_ROCK)
		var earth: ShaderMaterial = Palette.shade(null, Color.WHITE, 1.0, 0.0, Palette.DETAIL_NONE)
		_materials = {"rock": stone, "ground": earth, "rock_faded": Palette.faded(stone), "ground_faded": Palette.faded(earth)}
	return _materials

func height_at(at: Vector2) -> float:
	if _tops.is_empty():
		return -INF
	var column: int = floori((at.x - _grid_origin.x) / TILE)
	var row: int = floori((at.y - _grid_origin.y) / TILE)
	if column < 0 or row < 0 or column >= _columns or row >= _rows:
		return -INF
	return _tops[row * _columns + column]

func update_view(camera: Camera3D, focus: Vector3, see_through: bool) -> void:
	if body == null or not visible:
		return
	if not tufts.batches.is_empty():
		if not is_finite(tufts.filled_at.x) or Vector2(focus.x - tufts.filled_at.x, focus.z - tufts.filled_at.z).length() > SurroundCover.TUFT_STEP:
			tufts.fill_cover(focus)
		for material: ShaderMaterial in tufts.tuft_materials:
			material.set_shader_parameter("tuft_focus", focus)
		show_outside()
	var eye: Vector3 = camera.get_camera_transform().origin
	var blocking: bool = false
	if see_through:
		var length: float = Vector2(eye.x - focus.x, eye.z - focus.z).length()
		var samples: int = clampi(ceili(length / MID), 1, 64)
		for index: int in range(1, samples + 1):
			var point: Vector3 = focus.lerp(eye, float(index) / samples)
			if Vector2(point.x - focus.x, point.z - focus.z).length() < Grid.SIZE * 0.75:
				continue
			if point.y < height_at(Vector2(point.x, point.z)):
				blocking = true
				break
	var now: int = Time.get_ticks_msec()
	if blocking:
		_clear_at = now + CAP_HOLD_MS
	var fade: bool = blocking or (faded and now < _clear_at)
	if fade != faded:
		faded = fade
		var looks: Dictionary = materials()
		if rock != null:
			rock.material_override = looks["rock_faded" if fade else "rock"]
		if ground != null:
			ground.material_override = looks["ground_faded"] if fade else exposed_soil
		for node: Node3D in views.values():
			node.visible = not fade
