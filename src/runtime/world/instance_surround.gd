class_name InstanceSurround
extends Node3D

# What stands round the rooms of an instance (TODO 1.16, docs/current/world-streaming.md, "The instance surround"; formerly "What surrounds an
# instance"). An instance -- a space drawn as a model outside and in its own frame inside -- hides the
# world while the body is in it, and nothing stood in for it: past the rooms the view ran into the flat
# backdrop, near black under a roof. This is a surround made for the storey the body is on, when the
# window takes that storey up, from each room's own sky (MapLighting.sky_of()), not the instance's:
#
#   open     the ground of the land the instance is entered from (its front room's ground colour and
#            its neighbours' in the world, in patches, with dry earth here and there and a sparse cover
#            of tufts near the rooms, drawn round what the camera looks at), level with the floors, rolling
#            a little further out and fading into the distance fog;
#   roofed   the same outside ground, which is what the doors and windows look out on;
#   under    rock round the rooms, earthy and dark but lit by the ambient light as the rooms are: a
#            broken face a step out from each room that stands at the walls' height, and past it rock
#            rising in ledges and bumps, a little higher the further out, shaded face by face in the
#            colour of the cave kit's walls (the look of RockMass, the rock of a cave drawn in place)
#            and its grain. Never over a room, so the orbit camera looks down into the rooms as into
#            holes in rock, and in first person a way out with nothing beyond shows a rock face.
#
# The instance's way out -- the side of its entrance the front room stands beyond -- keeps a room's worth
# of the front room's ground past it, so that through a cave's mouth the land outside is seen, not rock.
#
#   sea      (only for a frame with no land of the bake's) beside open water, beyond a waterfront's water sides or a sea edge (FIX.69): a
#            sheet at sea_level() over a bed. A frame with a land (FEAT.231) has ground and water from FrameLand; the surround keeps its rock.
#
# Where rooms of different skies meet in one instance (Moria's halls with a room or two under the open
# sky) each point takes the sky of the rooms nearest it, the line between them made to wander by noise
# and blended over a band, so rock falls to ground along a wandering line and never a cell's edge.
#
# The mesh is made on tiles a room across: fine (FINE apart) within FINE_REACH of a room, where the rock's
# face and ledges want it, MID further out and COARSE far off, a tile's edge along a coarser neighbour
# following that neighbour's points so that no crack opens between them; the rooms' rectangles (and the
# footprints of the spaces standing in the frame) are cut out. Round it the skirt, a ring out to SKIRT
# past it, level with the body's rim for ground and rising a little outward for rock, which the distance
# fog takes (MapLighting in an instance fogs by depth past the focus). Rock and ground are two meshes: the
# rock on the rock's layer (MapLighting.ROCK_LAYER), which the sun outside leaves to the rock's own light
# at a cave's mouth. The mesh is made on a worker thread (the body does not wait for it: Moria's biggest
# storey took about 210 ms at once on the main thread) and kept for going back to (CACHE_MOST storeys). The
# worker's job goes through the surround's own JobQueue (_jobs), polled in _process, one result a frame; a new
# storey or instance moves the queue's stamp, so a mesh still being made for the one left is dropped when it
# is done, never waited for (the review of 2026-09-30: that wait was up to 88 ms of Moria's steps).
# Where the rock stands between the camera and what it looks at -- a low orbit -- it turns see-through
# for a moment, as a cave's rock does (LocalSpaceRoot.update_lids()).

const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")

## A tile of the mesh is a room across, and is the bucket rooms are found by.
const TILE: float = 16.0
## How far apart the mesh's points are near the rooms, a little further out, and far off; and how far
## from a room a tile is drawn fine or mid.
const FINE: float = 4.0
const MID: float = 8.0
const COARSE: float = 16.0
const FINE_REACH: float = 10.0
const MID_REACH: float = 44.0
## How far past the rooms the body of the surround reaches, and the skirt past that.
const MARGIN: float = 64.0
const SKIRT: float = 3000.0
## How dark the skirt's far edge is against its rim, for depth.
const SKIRT_FAR: float = 0.8
## Where the skirt's rings stand, as shares of SKIRT out from the body's rim.
const SKIRT_RINGS: Array[float] = [0.0, 0.004, 0.008, 0.016, 0.032, 0.064, 0.128, 0.256, 0.512, 1.0]
## How much the rock's skirt rises per unit out, so that a line of sight out of a long hall meets rock
## (or the fog) rather than slipping over a flat rim into the backdrop -- the dark band once seen past a
## doorway -- and the most it rises.
const SKIRT_RISE: float = 0.05
const SKIRT_RISE_MOST: float = 60.0
## The rock's face: how far out from a room's edge it takes to stand at the walls' height, clear of the
## tops of the cave kit's walls (RockMass.EDGE); how much it rises further out per unit and at most; how
## far its bumps (broad) and grain (fine) break it; and the height of its ledges.
const FACE: float = 4.0
const ROCK_EDGE: float = 4.45
const ROCK_RISE: float = 0.08
const ROCK_RISE_MOST: float = 14.0
const ROCK_ROUGH: float = 1.5
const ROCK_FINE: float = 0.5
const LEDGE: float = 1.4
## How far under the floor the surround stands inside a room's rectangle, where the floor hides it.
const FOOT: float = 0.5
## How the floors of the rooms round a point are weighed for the height the rock stands on there (SurroundField.sample()): by
## one over the distance to the room plus BASE_NEAR, to the power 1.5. At a room's edge that room's floor decides (a
## room sixteen off counts for a thousandth of it), midway between two rooms it is halfway between them.
const BASE_NEAR: float = 0.15
## How far from a room the nearest room's own floor still has a say over the blend of the floors round (SurroundField.sample()).
const EDGE_HOLD: float = 1.5
## How near a room on a slope its floor is read at its edge (further off its middle's height does: it counts for
## little there), and how far from its middle its edge is read, a little inside it.
const TILT_REACH: float = 12.0
## The rock by a room whose ceiling is out of sight: from how far over that room's floor it goes dark and where it is
## as dark as it gets, how much of its colour is left there, and how far from the room that holds and is gone.
const DARK_FROM := Vector2(2.4, 6.5)
const DARK_LEFT: float = 0.12
const DARK_REACH := Vector2(10.0, 26.0)
const TILT_HALF: float = Grid.SIZE * 0.5 - 0.05
const GROUND_SINK: float = 0.06
## The ground's roll far out, and how far out from the rooms it stays level.
const GROUND_ROLL: float = 1.6
const GROUND_FLAT: float = 24.0
## How far past a cave's way out its ground reaches before the rock closes round it.
const WAY_REACH: float = 28.0
## The band over which rock gives way to ground, and how far the line between them wanders.
const BLEND: float = 6.0
## A vast place's envelope (TODO FEAT.29, a hole's "reach"): how much its reach wanders along the face (natural edges
## wander), and how dark its rock stands, beyond sight.
const ENVELOPE_WANDER: float = 0.18
const ENVELOPE_DIM: float = 0.22
const WANDER: float = 10.0
## The rock where nothing better is known: an earthy brown-grey, never the backdrop's black.
const ROCK_EARTH := Color(0.34, 0.30, 0.26)
## Bare dry earth in patches on the ground, and trodden round the rooms.
const DRY_EARTH := Color(0.45, 0.40, 0.31)
## A place's earthworks (earthworks_of(), SurroundField.earthworks()), in the window's units: how far either side of its line
## the bank stands at its top and how far it slopes off past that; the same for the fosse's floor and sides; how far
## from a room either has fallen back to the ground's own. The bank's turf is the green earth wall's (RoomPlinths'
## EARTH_WALL_TINT as its slab is shaded); the fosse's brink grass and its floor dark earth in shadow.
const BANK_HALF: float = 8.0
const BANK_SLOPE: float = 6.0
const FOSSE_HALF: float = 4.0
const FOSSE_SLOPE: float = 5.0
const EDGE_REACH: float = 3.0
const BANK_TURF := Color(0.46, 0.53, 0.30)
const FOSSE_BRINK := Color(0.33, 0.45, 0.22)
const FOSSE_FLOOR := Color(0.15, 0.16, 0.11)
## The light the faces are shaded by as they are made, over and above the scene's: underground the rock
## has the ambient light alone, which lights every face alike, and it read as a haze of flat facets.
const FACE_LIGHT := Vector3(-0.45, 0.8, -0.4)
const CAP_HOLD_MS: int = 600
## A room that looks out (the hand field `looks_out`): which way each side faces in the window (y south),
## the wedge its opening leaves open -- the cosine of half its angle, about 60 degrees in all, and how far
## behind the side its point stands, as a share of the half side, so that at the side it is most of the
## side wide --, the lip of ledge left before the side, how far the rock and ground fall away in the wedge,
## and how far under the floor the world seen through it stands.
const SIDE_FACING: Dictionary = {"north": Vector2(0, -1), "east": Vector2(1, 0), "south": Vector2(0, 1), "west": Vector2(-1, 0)}
const WEDGE_COS: float = 0.866
const WEDGE_BACK: float = 1.4
const LIP: float = 2.0
const WEDGE_DROP: float = 30.0
const VIEW_DROP: float = 32.0
## A room that looks out all round (`looks_out` side "all": a roof high over its land, the Roof of Elostirion): the
## ledge left past its sides before the surround falls away, all round rather than in a wedge; and the world seen past
## it stands with the front room's ground at the floor of the instance's entrance, so the roof stands at its true height.
const ROUND_LIP: float = 0.5
## What a round view takes from the world's materials to stand its tiles and ranges on the land's heights (WorldTerrain
## binds the same to the distant map and the horizon; world_surface.gdshaderinc).
const LAND_UNIFORMS: Array[String] = ["world_height", "world_box", "world_origin", "world_classes", "world_sea_mask",
	"world_country", "noise_map"]
const TileShader: Shader = preload("res://src/runtime/world/shaders/horizon.gdshader")
const ReliefShader: Shader = preload("res://src/runtime/world/shaders/horizon_relief.gdshader")
## How many surrounds are kept for going back to, the least lately used dropped first: more than the frames the
## window's cache usually keeps (FrameCache), which tells when it lets one go (forget()).
const CACHE_MOST: int = 16
## The surround's jobs in its JobQueue.
const JOB_OWNER: StringName = &"surround"

const OPEN: String = RoomSky.OPEN
const ROOFED: String = RoomSky.ROOFED
const UNDERGROUND: String = RoomSky.UNDERGROUND

## Whether the mesh is made on a worker thread; false makes it at once (the tests).
static var threaded: bool = true
## The surrounds made, by what they were made from, and the order they were made in.
static var _made: Dictionary[String, Dictionary] = {}
static var _made_order: Array[String] = []

var frame: StringName = &""
var level: int = 0
## What the surround stands for (follow()): the frame, the storey, the layout, the window's origin and the
## discoveries. Cleared from outside (MapWindow, when an overlay is taken up) to have it made again, which
## also forgets what was gathered.
var key: String = "":
	set(value):
		if value.is_empty():
			_gathered.clear()
			_gathered_order.clear()
			_preparing = {}
		key = value
## What was gathered for each storey (build()), by its key: the rooms and their skies, the rooms that look
## out and the mesh's own key, so that going back to a storey whose mesh is kept takes it up without asking
## every room again (37 ms for Moria's biggest storey, headless).
var _gathered: Dictionary[String, Dictionary] = {}
var _gathered_order: Array[String] = []
## The rooms the surround was made round, each with its sky, and how many of each sky.
var kinds: Dictionary[String, String] = {}
var counts: Dictionary[String, int] = {}
## The ground colour of the land the instance is entered from, and the rock's.
var ground_color := Color(0.42, 0.45, 0.34)
var rock_color := ROCK_EARTH
## Everything drawn: the rock and the ground meshes and the tufts, under one node.
var body: Node3D
## The instance sea (FIX.69): its sheet, its level, the field it was made from; and the tufts drawn near the rooms.
var waters: SurroundSea
var tufts: SurroundCover
var rock: MeshInstance3D
var ground: MeshInstance3D
## The rooms' own hand entries that look out (MapOverlay "looks_out"), by room, and the view of the world
## seen through each one's opening (add_views()).
var looking_out: Dictionary[String, Dictionary] = {}
var views: Dictionary[String, Node3D] = {}
## The window the surround was made for, the map, and the world terrain WorldTerrain.configure() sets for each window (null: no land).
var map_window: MapWindow
var _catalogue: MapCatalogue
var terrain: Node
## How long the last build took, and what it made.
var stats: Dictionary = {}
var faded: bool = false
## Whether a mesh is being made on a worker for what the surround stands for now (one made for a storey left
## does not count: it is dropped when done).
var building: bool:
	get:
		return _jobs.busy(JOB_OWNER)
## The worker's jobs. Owned here for now (package 1.7); later the typed contexts hand one shared queue round.
var _jobs := JobQueue.new()
var _clear_at: int = 0
var _materials: Dictionary = {}
## The highest point of each tile, for telling whether the rock stands between the camera and the focus.
var _tops := PackedFloat32Array()
var _grid_origin := Vector2.ZERO
var _columns: int = 0
var _rows: int = 0

func _init() -> void:
	name = "InstanceSurround"
	visible = false
	waters = SurroundSea.new(self)
	tufts = SurroundCover.new(self)

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(_delta: float) -> void:
	FrameBudget.begin(&"surround")
	process_frame_work(_delta)
	FrameBudget.end()

func process_frame_work(_delta: float) -> void:
	update_views()
	# One mesh a frame at most, as before: there is only ever one wanted.
	_jobs.poll(1)

## Leaving the tree (the window freed on a map load): the workers' jobs are waited for, since a task never waited
## for stays in WorkerThreadPool for good; nothing is taken up.
func _exit_tree() -> void:
	_jobs.drain()

## Waits for a mesh being made, and takes it up. The tests only: in play the mesh is taken up by _process.
func finish() -> void:
	_jobs.drain()
	_jobs.poll(1 << 30)

## Lets the mesh being made go on without it: a new storey or instance is made or taken up in its place at once,
## and the mesh is dropped when done. build() and restore() once waited for it and took it up first, only to clear
## it: up to 88 ms of the step (the review of 2026-09-30, Moria's steps at 158-255 ms).
func abandon() -> void:
	_jobs.bump(JOB_OWNER)

## After a step: made again when the window draws another instance or storey of one, or the layout or
## what has been discovered changed; hidden in the world.
func follow(catalogue: MapCatalogue, overlay: MapOverlay, window: MapWindow, id: String) -> void:
	if catalogue == null or catalogue.layout == null or window.active_frame == MapLayout.WORLD or not catalogue.rooms.has(id):
		visible = false
		return
	# The lowest storey the window draws with the body there: its own, or the town's under its wall walk (FIX.71,
	# MapWindow.floor_storey()), whose ground the wall stands on; the body's own in a space that shows its storeys
	# below (MapWindow.surround_storey()).
	var storey: int = window.surround_storey(id)
	var wanted: String = key_of(catalogue, window, window.active_frame, storey)
	if wanted != key:
		key = wanted
		var known: Dictionary = _gathered.get(wanted, {})
		if not known.is_empty() and _made.has(str(known["job"]["cache"])):
			used(_gathered_order, wanted)   # the last to go of those kept (the least lately used drop, not the oldest made)
			used(_made_order, str(known["job"]["cache"]))
			restore(known, catalogue, window)
		else:
			build(catalogue, overlay, window, window.active_frame, storey)
	visible = window.details_shown   # a cave shell's place too: the field leaves the shell's rock to the shell (SurroundField.shell_at())

## Moves `name` to the end of an order of keys: the last to be dropped.
static func used(order: Array[String], name: String) -> void:
	var at: int = order.find(name)
	if at >= 0 and at < order.size() - 1:
		order.remove_at(at)
		order.append(name)

## The window's cache let a frame's storey go (FrameCache.released): what was gathered for it goes too, so that
## the surrounds kept are those of the frames kept. The one standing is left: it is the frame drawn's.
func forget(space: StringName, storey: int) -> void:
	for name: String in _gathered.keys():
		var known: Dictionary = _gathered[name]
		if name != key and known.get("frame") == space and int(known.get("level", 0)) == storey:
			_gathered.erase(name)
			_gathered_order.erase(name)

## The outermost instance a frame is part of, whose front room stands in the world.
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

## The ground of the land round an instance's way in: the ground colour of the room its main way is entered from
## (MapLayout.front_way()), or its terrain's.
static func front_ground(catalogue: MapCatalogue, overlay: MapOverlay, space: StringName) -> Color:
	var front_room: String = str(catalogue.layout.front_way(outer_space(catalogue.layout, space)).get("room", ""))
	if not catalogue.rooms.has(front_room):
		return Color(str(MapRoomView.COLORS["FIELD"]))
	return room_ground(catalogue, overlay, front_room)

## The ground a room of the world stands on, as its own entry or its terrain gives it.
static func room_ground(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> Color:
	var country: String = catalogue.field(id, "terrain", "FIELD")
	var resolved: Dictionary = overlay.resolve(catalogue, id) if overlay != null else {}
	return Color(str(resolved.get("ground_color", MapRoomView.COLORS.get(country, MapRoomView.COLORS["FIELD"]))))

## The land round the front room, as the world has it: the front room's ground first, then the grounds of the
## rooms of the world within a few cells of it, most common first (roads and towns left for the country
## beside them where there is any), and the share of them that is green country, for the tufts.
static func front_land(catalogue: MapCatalogue, overlay: MapOverlay, space: StringName) -> Dictionary:
	var layout: MapLayout = catalogue.layout
	var front_room: String = str(layout.front_way(outer_space(layout, space)).get("room", ""))
	var first: Color = front_ground(catalogue, overlay, space)
	var grounds: Array[Color] = [first]
	var green: float = 0.5
	if catalogue.rooms.has(front_room) and layout.frame_of(front_room) == MapLayout.WORLD:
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

## The rock of the storey: the colour of the cave kit's wall of the most common kind of rock among its
## rooms under rock, brought into the room's palette as the walls are (Palette), and pulled a little
## towards earth.
static func rock_of(catalogue: MapCatalogue, overlay: MapOverlay, rooms: Array[String]) -> Color:
	var families: Dictionary[String, int] = {}
	var patches: Dictionary[String, Dictionary] = {}
	for id: String in rooms:
		var patch: Dictionary = overlay.resolve(catalogue, id) if overlay != null else {}
		var family: String = str(patch.get("masonry", CaveRule.default_family(catalogue.field(id, "terrain", "CAVERN"))))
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

## The colour of the cave kit's wall at the texel RoomCeiling.swatch() draws a made rock with.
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

## Makes the surround for the rooms of `space` on `storey`, as the window places them: from what was gathered ahead for
## them where that was (prepare()), and gathered here otherwise.
func build(catalogue: MapCatalogue, overlay: MapOverlay, window: MapWindow, space: StringName, storey: int) -> void:
	var started: int = Time.get_ticks_usec()
	abandon()
	clear()
	map_window = window
	_catalogue = catalogue
	frame = space
	level = storey
	var known: Dictionary = _gathered.get(key, {})
	if known.is_empty() or not known.has("holes"):
		# What is being gathered ahead for this very storey is run to its end here; anything else is gathered whole.
		var state: Dictionary = _preparing if not _preparing.is_empty() and _preparing["key"] == key \
			else gather_begin(catalogue, overlay, window, space, storey, key)
		_preparing = {}
		gather_some(state, -1)
		known = gather_end(state)
		if not known.is_empty():
			remember(key, known)
	if known.is_empty():
		return
	kinds.assign(known["kinds"])
	counts.assign(known["counts"])
	looking_out.assign(known["looking_out"])
	ground_color = known["ground"]
	rock_color = known["rock"]
	var job: Dictionary = (known["job"] as Dictionary).duplicate()
	job["started"] = started
	job["gathered"] = (Time.get_ticks_usec() - started) / 1000.0
	if _made.has(str(job["cache"])):
		take({}, job)
	elif threaded:
		# The arrays and meshes on the worker (SurroundMesh.make_all(), static, of what is bound to it); the nodes in take().
		_jobs.run(JOB_OWNER, _jobs.stamp(JOB_OWNER), SurroundMesh.work_of(known), _take_made.bind(job))
	else:
		take(SurroundMesh.work_of(known).call(), job)
	if building:
		stats = {"rooms_ms": job["gathered"], "rooms": kinds.size(), "skies": counts.duplicate(), "building": true}

## What follow() keeps a storey's surround under: the frame, the storey, the layout, the window's origin, the
## discoveries and the map.
static func key_of(catalogue: MapCatalogue, window: MapWindow, space: StringName, storey: int) -> String:
	return "%s|%d|%d|%s|%d|%d" % [space, storey, catalogue.layout.version, window.origin,
		catalogue.discovery.map_revision if catalogue.discovery.enabled else -1, catalogue.get_instance_id()]

## Keeps what was gathered for a storey under its key, the least lately used dropped past CACHE_MOST.
func remember(name: String, known: Dictionary) -> void:
	if not _gathered.has(name):
		_gathered_order.append(name)
	_gathered[name] = known
	while _gathered_order.size() > CACHE_MOST:
		_gathered.erase(_gathered_order.pop_front())

# --- The gather, in slices (TODO P.13 stage 2, D) ------------------------------------------------------------------
# Asking every room of a storey its sky and its place was 19-31 ms of the step that first entered an instance (37 ms
# for Moria's biggest storey). It is a loop over the storey's rooms on the main thread -- the rooms' skies and the
# overlay's entries are read through caches that are the main thread's -- so it is not a worker's; but it need not be
# the step's: the window asks for the storeys within the body's reach ahead (prepare()), the loop runs a slice a frame
# (prepare_some()), and its mesh is made on a worker and kept (_made) before the body is there. follow() then takes it
# up as it takes a storey it has stood in (restore()).

## What is being gathered ahead (gather_begin()'s state), or nothing.
var _preparing: Dictionary = {}
const AHEAD_OWNER: StringName = &"surround.ahead"
## How many storeys were gathered ahead, and how many of their meshes were kept: for the tests and the probes.
var prepared: int = 0
var prepared_made: int = 0

## Begins gathering `space`'s `storey` ahead, unless it is gathered, standing or being gathered already. Whether it
## began. Main thread; nothing of the surround that stands is touched.
func prepare(catalogue: MapCatalogue, overlay: MapOverlay, window: MapWindow, space: StringName, storey: int) -> bool:
	if catalogue == null or catalogue.layout == null or space == MapLayout.WORLD or not _preparing.is_empty():
		return false
	var wanted: String = key_of(catalogue, window, space, storey)
	if wanted == key or _gathered.has(wanted):
		return false
	_preparing = gather_begin(catalogue, overlay, window, space, storey, wanted)
	return true

## Whether a storey is being gathered ahead.
func preparing() -> bool:
	return not _preparing.is_empty()

## Gathers some more of the storey being gathered ahead, until `until` (microseconds); once it is gathered whole it is
## kept (remember()) and its mesh asked of a worker, to be kept when made. Whether anything is still to gather.
func prepare_some(until: int) -> bool:
	if _preparing.is_empty():
		return false
	var state: Dictionary = _preparing
	# The layout, the origin or the discoveries moved on meanwhile: it is nobody's.
	if key_of(state["catalogue"], state["window"], state["space"], int(state["storey"])) != str(state["key"]):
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

## A mesh made ahead (prepare_some()): kept, for the storey's first follow() to take up.
func _keep_made(made: Variant, cache: String) -> void:
	if made is Dictionary and not (made as Dictionary).is_empty() and not _made.has(cache):
		keep(made, cache)
		prepared_made += 1

## The state of a gather: the storey's rooms, and what has been found of them so far.
static func gather_begin(catalogue: MapCatalogue, overlay: MapOverlay, window: MapWindow, space: StringName, storey: int,
		name: String) -> Dictionary:
	var holes: Array[Dictionary] = []
	var under: Array[String] = []
	var wedges: Array[Dictionary] = []
	return {"key": name, "catalogue": catalogue, "overlay": overlay, "window": window, "space": space, "storey": storey,
		"origin": window.origin, "rooms": SpaceNesting.members_at(catalogue.layout, space, storey), "at": 0, "holes": holes,
		"under": under, "wedges": wedges, "kinds": {}, "counts": {}, "looking_out": {}, "seeds": [], "has_sea": false, "land": FrameLandFile.has(space)}

## The holes: every room of the storey that is drawn, with its sky. Until `until` (microseconds; -1 for all of them).
## Whether every room has been asked.
static func gather_some(state: Dictionary, until: int) -> bool:
	var catalogue: MapCatalogue = state["catalogue"]
	var overlay: MapOverlay = state["overlay"]
	var layout: MapLayout = catalogue.layout
	var space: StringName = state["space"]
	var origin: Vector3i = state["origin"]
	var rooms: Array = state["rooms"]
	var holes: Array[Dictionary] = state["holes"]
	var under: Array[String] = state["under"]
	var wedges: Array[Dictionary] = state["wedges"]
	var kinds: Dictionary = state["kinds"]
	var counts: Dictionary = state["counts"]
	var looking_out: Dictionary = state["looking_out"]
	var at: int = state["at"]
	while at < rooms.size():
		var id: String = rooms[at]
		at += 1
		if catalogue.drawn(id):
			var sky: String = RoomSky.look_sky_of(catalogue, overlay, id)
			kinds[id] = sky
			counts[sky] = counts.get(sky, 0) + 1
			if sky == UNDERGROUND:
				under.append(id)
			var rect: Rect2 = SurroundMesh.window_rect(layout.rect_of(id), origin)
			# As the window places it while it draws the storey's frame (MapWindow.placement()).
			var floor_y: float = RectIndex.room_transform(layout, id, space, origin).origin.y
			var hole: Dictionary = {"rect": rect, "floor": floor_y, "sky": sky}
			# A room on a slope (its ground runs to its neighbours' floors, MapElevation.controls()): its relief, so that
			# the rock beside it follows its edge (SurroundField.sample()).
			# Asked only of a room beside one on another height: the relief costs a quarter of a millisecond a room.
			var apart: bool = false
			if layout.has_elevation() and RoomFacts.unit_room(layout, id):
				var own: float = layout.ground.raise_of(id)
				var cell: Vector3i = layout.cell_of(id)
				# The eight cells round it: a room at a corner bends the floor's corner too (MapElevation.corner_height()).
				for dy: int in range(-1, 2):
					for dx: int in range(-1, 2):
						if dx == 0 and dy == 0:
							continue
						for other: Variant in layout.rooms_at(space, cell + Vector3i(dx, dy, 0)):
							apart = apart or absf(layout.ground.raise_of(str(other)) - own) > 0.02
			if apart:
				var relief: PackedFloat32Array = TerrainFacts.relief_of(catalogue, id, false)
				if relief.size() >= TerrainFacts.LIFT_AT + 9:
					var tilted: bool = false
					for k: int in range(9):
						tilted = tilted or absf(relief[TerrainFacts.LIFT_AT + k]) > 0.02
					if tilted:
						hole["relief"] = relief
			if not bool(state["land"]) and SeaLevel.open_water(catalogue, id, sky):
				hole["sea"] = true
				state["has_sea"] = true
			holes.append(hole)
			if overlay != null:
				var resolved: Dictionary = overlay.resolve(catalogue, id)
				# A room whose ceiling is out of sight (RoomCeiling's `unseen`): the rock round it goes dark with height as
				# its walls do (SurroundField.sample()), or it stood lighter than the dark over the room and framed it.
				if resolved.get("ceiling_unseen") == true and not (resolved.get("ceiling_rise") is float or resolved.get("ceiling_rise") is int):
					hole["dark"] = true
				# A room of a vast place (its `envelope`, TODO FEAT.29): the rock's face stands at the envelope's reach
				# past its rectangle, not FACE, and PlaceEnvelope's floor and dark lie between (SurroundField.sample()).
				var envelope: Variant = resolved.get("envelope")
				if envelope is Dictionary and OverlaySchema.finite_number((envelope as Dictionary).get("reach")):
					hole["reach"] = float(envelope["reach"])
					# Per side: a near wall's rock at the room's edge, a rim's or an open side's at the reach; and the
					# blocked passage mouths pressed into a wall (PlaceEnvelope.side_reaches(), recesses_of()).
					hole["side_reach"] = PlaceEnvelope.side_reaches(envelope, float(envelope["reach"]))
					hole["recesses"] = PlaceEnvelope.recesses_of(rect, envelope)
				# The sea beyond a waterfront's water sides and beyond a side read as a sea edge: a room's worth of it
				# a lip out, which the surround's sea runs on from (not cut; dropped in gather_end() where a room stands).
				# Only from a room under the open sky: an underground or roofed waterfront (By the Stinking Pool 4015,
				# Tharbad's A Landing 11653, a cave's Landing 110036) has its water inside, at its landing
				# (MapPresentation.inside_landing(), FIX.73's second step: "no sea outside").
				var fronts: Array[String] = SeaLevel.front_sides(resolved)
				var seas: Array[String] = []
				if sky == OPEN and not bool(state["land"]):
					seas = SeaLevel.sea_sides(resolved)
				elif SeaLevel.is_ship(layout, space) and not SeaLevel.is_wreck(layout, space):
					# A ship's rooms under its deck (FIX.77: Below Decks, 95615 and 95624) are the inside of a hull that
					# lies in the sea: the sea at the deck's level runs right round them (SeaLevel.sea_level()'s ship
					# storeys), not the bare land the frame's surround stood for a storey with no waterfront.
					seas = SeaLevel.SIDES.duplicate()
					fronts = seas
				for side: String in seas:
					var front: bool = side in fronts
					(state["seeds"] as Array).append({"rect": SurroundSea.sea_seed(rect, side, SeaLevel.SEA_FRONT_LIP if front else SeaLevel.SEA_LIP),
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

## The plates (GroundHeight.plate_rect(), in cells of the frame) of the rooms of space `claimed` that stand in `cell` of `frame`, realised
## there (a miniature's rooms drawn as rectangles of the frame it is entered from): what the footprint's cell is cut by in a frame with a
## land (footprint_cut()).
static func standing_plates(layout: MapLayout, frame: StringName, cell: Vector3i, claimed: StringName) -> Array[Rect2]:
	var found: Array[Rect2] = []
	for id: String in layout.rooms_at(frame, cell):
		if layout.realised(id) and layout.space_of(id) == claimed:
			var plate: Rect2 = layout.ground.plate_rect(id)
			if plate.has_area():
				found.append(plate)
	return found

## What the ground round a footprint's cell gives way to there, in cells of the frame: the whole cell where the footprint lays its own
## ground (no `plates`: a frame without a land, or a space none of whose rooms stands in the cell's storey), else only its rooms' plates
## inside the cell (FIX.893: the Prancing Pony's door room, 117079, drawn in Bree's frame over [243.23, 243.9], left the rest of its
## footprint's cell 244 cut with nothing drawn in it, a flat blue hole; the ground runs on there now).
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

## A storey gathered whole (gather_some()), as it is kept (remember()): the cells of the spaces standing in the frame,
## the way out, the colours, and what its mesh is made from ("holes", "look", "seed") and kept by ("job"."cache").
## Nothing for a storey with nothing to cut out.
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
	# The cells the footprints of the spaces standing in the frame take that are known, which have a ground of their own; in a frame with a
	# land, where a footprint lays none (LocalSpaceRoot.build_ground()), only its rooms' plates there (footprint_cut(), FIX.893).
	var claims: Dictionary = SpaceNesting.footprints(layout, space)
	for cell: Vector3i in claims:
		if cell.z == storey and catalogue.discovery.space_drawn(catalogue, StringName(str(claims[cell]))):
			var rect: Rect2 = SurroundMesh.window_rect(RectIndex.cell_rect(cell), origin)
			if SeaLevel.is_ship(layout, StringName(str(claims[cell]))):
				# A ship's mooring (FIX.74) is sea, which its hull floats on: no ground of its own.
				(state["seeds"] as Array).append({"rect": rect, "floor": RectIndex.units(cell - origin).y, "sky": OPEN,
					"sea": true, "virtual": true})
				state["has_sea"] = true
				continue
			var standing: Array[Rect2] = []
			if bool(state["land"]):
				standing = standing_plates(layout, space, cell, StringName(str(claims[cell])))
			for cut: Rect2 in footprint_cut(cell, standing):
				holes.append({"rect": SurroundMesh.window_rect(cut, origin), "floor": RectIndex.units(cell - origin).y, "sky": ""})
	# Durin's Chimney (MAPEDIT.22): the open shaft round its tower, on the storeys of its levels (ChimneyLevels.pocket()).
	holes.append_array(ChimneyLevels.holes_for(catalogue, space, storey, origin))
	if holes.is_empty():
		return {}
	var way: Dictionary = way_out(catalogue, overlay, window, space, storey, holes)
	if not way.is_empty():
		holes.append(way)
	var rock: Color = rock_of(catalogue, overlay, state["under"])
	var look: Dictionary = {"rock": rock, "grounds": land["grounds"], "green": land["green"], "wedges": state["wedges"]}
	# A place's earthworks shape its ground (FIX.212: Caras Galadhon's green wall and its fosse).
	var works: Dictionary = SurroundMesh.earthworks_of(catalogue, space, storey, origin)
	if not works.is_empty():
		look["earthworks"] = works
	# A frame with a land (FEAT.231): its rock keeps under the land's rooms and water (FIX.449, SurroundField.cap_at()); cap_of() here, not on the worker.
	if bool(state["land"]) and not FrameLandFile.shared().cap_of(space).is_empty(): look["land_cap"] = {"frame": str(space), "origin": origin}
	# A frame the cave shell draws: the bake's plane of who owns the rock (FIX.652 option C, SurroundField.shell_at()); here, not on the worker.
	if not FrameLandFile.shared().shell_plane(space).is_empty(): look["shell_plane"] = {"frame": str(space), "origin": origin}
	# The instance sea (FIX.69): the seeds no room stands on, and the frame's sea level in the window.
	if bool(state["has_sea"]) and not bool(state["land"]):
		var level: float = SeaLevel.sea_level(catalogue, space, storey, overlay)
		if not is_nan(level):
			for seed: Dictionary in state["seeds"]:
				var free: bool = true
				for hole: Dictionary in holes:
					# A front's seed reaches SEA_FRONT_LIP under its own room: only a room standing in it drops it.
					if not bool(hole.get("virtual", false)) and (hole["rect"] as Rect2).grow(-0.01).intersects((seed["rect"] as Rect2).grow(-0.2)):
						free = false
						break
				if free:
					holes.append(seed)
			look["sea_y"] = level - RectIndex.units(origin).y
	var seed: int = hash(str(space))
	var job: Dictionary = {"cache": "%d|%s|%s" % [seed, look, holes.hash()], "views": views_of(catalogue, window, space, state["wedges"]), "frame_land": state["land"], "grounds": land["grounds"], "storey": int(state["storey"]), "floors": FrameLand.floors_of(holes) if bool(state["land"]) else []}
	# A wreck's hold (MAPEDIT.6) lies under the sea: the ground round it is the sea bed, stones on it and no grass, and the
	# sea's surface is overhead, seen from under it (under_sea(), made in take()).
	if SeaLevel.is_wreck(layout, space):
		look["green"] = 0.0
		var level: float = SeaLevel.sea_level(catalogue, space, storey, overlay)
		if not is_nan(level):
			var bounds := Rect2()
			for hole: Dictionary in holes:
				bounds = hole["rect"] if bounds.size == Vector2.ZERO else bounds.merge(hole["rect"])
			job["under_sea"] = {"y": level - RectIndex.units(origin).y, "rect": bounds}
		job["cache"] = "%d|%s|%s" % [seed, look, holes.hash()]
	# The land's values for the worker (SurroundMesh.make_all()), its meshes kept with the surround's under the cache.
	var land_values: Dictionary = SurroundMesh.land_values(space, origin, land["grounds"], storey, job["floors"]) if bool(state["land"]) else {}
	job["cache"] += "|land %s" % [land_values.get("key", "")]
	return {"job": job, "frame": space, "level": storey, "kinds": state["kinds"], "counts": state["counts"], "land": land_values,
		"looking_out": (state["looking_out"] as Dictionary).duplicate(true), "ground": land["grounds"][0], "rock": rock,
		"holes": holes, "look": look, "seed": seed}

## Takes up a mesh made on a worker (JobQueue.poll(), the main thread), if it is still the one wanted.
func _take_made(made: Variant, job: Dictionary) -> void:
	take(made if made is Dictionary else {}, job)

## Takes up a storey gathered before whose mesh is kept, as it was gathered.
func restore(known: Dictionary, catalogue: MapCatalogue, window: MapWindow) -> void:
	var started: int = Time.get_ticks_usec()
	abandon()
	clear()
	map_window = window
	_catalogue = catalogue
	frame = known["frame"]
	level = known["level"]
	kinds.assign(known["kinds"])
	counts.assign(known["counts"])
	looking_out.assign(known["looking_out"])
	ground_color = known["ground"]
	rock_color = known["rock"]
	var job: Dictionary = (known["job"] as Dictionary).duplicate()
	job["started"] = started
	job["gathered"] = 0.0
	take({}, job)

## The instance's way out on this storey: a room's worth of the front room's own ground past its entrance, on
## the side its exit to the front room leaves by, where no room of the storey stands. Not cut out, and no
## room: the ground the surround lays there, level with the entrance's floor. Only on the entrance's own storey
## (FIX.724: on any other the plate stood over the void, at the entrance's height, with nothing under it).
static func way_out(catalogue: MapCatalogue, overlay: MapOverlay, window: MapWindow, space: StringName, storey: int,
		holes: Array[Dictionary]) -> Dictionary:
	var layout: MapLayout = catalogue.layout
	var front: Dictionary = layout.front_way(space)
	var front_room: String = str(front.get("room", ""))
	var entrance: String = str(front.get("to", ""))
	if not catalogue.rooms.has(front_room) or not catalogue.drawn(entrance) or layout.frame_of(entrance) != space:
		return {}
	# The storey as the surround gathers its rooms (SpaceNesting.members_at()).
	if RectIndex.authored_cell(layout, entrance).z != storey:
		return {}
	var sides: Array[String] = ["west", "north", "east", "south"]
	var steps: Array[Vector2] = [Vector2(-1, 0), Vector2(0, -1), Vector2(1, 0), Vector2(0, 1)]
	var rect: Rect2 = SurroundMesh.window_rect(layout.rect_of(entrance), window.origin)
	for side: int in range(4):
		if not front_room in ExitRule.of_room(catalogue.rooms, entrance, sides[side]):
			continue
		var there := Rect2(rect.position + steps[side] * TILE, Vector2(TILE, TILE))
		if side % 2 == 0:
			there = Rect2(Vector2(rect.position.x + (rect.size.x if side == 2 else -TILE), rect.position.y), Vector2(TILE, rect.size.y))
		else:
			there = Rect2(Vector2(rect.position.x, rect.position.y + (rect.size.y if side == 3 else -TILE)), Vector2(rect.size.x, TILE))
		for hole: Dictionary in holes:
			if (hole["rect"] as Rect2).grow(-0.01).intersects(there):
				return {}
		var sky: String = RoomSky.look_sky_of(catalogue, overlay, front_room)
		return {"rect": there, "floor": RectIndex.room_transform(layout, entrance, space, window.origin).origin.y,
			"sky": OPEN if sky == UNDERGROUND else sky, "virtual": true}
	return {}

## The wedge a room's opening leaves open on `side`: its point behind the side, which way it faces, the
## middle of the side and the room's floor, in the window.
## Side "all": the room's rectangle all round (its half size), the point and the middle at its centre.
static func wedge_of(id: String, rect: Rect2, floor_y: float, side: String) -> Dictionary:
	if side == "all":
		var centre: Vector2 = rect.get_center()
		return {"room": id, "apex": centre, "facing": Vector2.ZERO, "side": centre, "floor": floor_y, "half": rect.size * 0.5}
	var facing: Vector2 = SIDE_FACING[side]
	var half_side: float = (rect.size.y if facing.x != 0.0 else rect.size.x) * 0.5
	var half_depth: float = (rect.size.x if facing.x != 0.0 else rect.size.y) * 0.5
	var middle: Vector2 = rect.get_center() + facing * half_depth
	return {"room": id, "apex": middle - facing * half_side * WEDGE_BACK, "facing": facing, "side": middle, "floor": floor_y}

## Where the world is seen from through each opening: the instance's outermost front room stands at a place
## of the world, and the world's level 0 (MapHorizon's kept batch, in the window as the world frame draws
## it) is moved by the shift that takes the front room's tile to just past the opening, VIEW_DROP under its
## floor: what lies that way from the front room lies that way past the opening. The batch is flat, so the
## front room's own land height is where the whole of it stands. Nothing where the front room is not a room of
## the world.
static func views_of(catalogue: MapCatalogue, window: MapWindow, space: StringName, wedges: Array[Dictionary]) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var layout: MapLayout = catalogue.layout
	var front_room: String = str(layout.front_way(outer_space(layout, space)).get("room", ""))
	if wedges.is_empty() or not catalogue.rooms.has(front_room) or layout.frame_of(front_room) != MapLayout.WORLD:
		return found
	var at: Vector3 = MapHorizon.room_pose(layout, front_room, window.origin).origin
	var cell: Vector3i = catalogue.coordinate(front_room)
	for wedge: Dictionary in wedges:
		var side: Vector2 = wedge["side"]
		var facing: Vector2 = wedge["facing"]
		var place := Vector3(side.x + facing.x * (LIP + TILE), float(wedge["floor"]) - VIEW_DROP, side.y + facing.y * (LIP + TILE))
		if wedge.has("half"):
			place = round_place(catalogue, window, space, wedge)
		found.append({"room": wedge["room"], "shift": place - at, "wedge": wedge, "front_room": front_room, "cell": Vector2(cell.x, cell.y),
			"ground": place.y})
	return found

## Where the front room's tile goes for a room that looks out all round: the instance stands in the world a step from its
## front room, the way its entrance's exit to the front room leaves by, so the front room goes that step from the room's middle,
## the instance's own tile under the room; and the front room's ground at the entrance's floor, so the room stands as high
## over the land as it stands over its entrance. Without an entrance in the frame, VIEW_DROP under the room's floor.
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
		if front_room in ExitRule.of_room(catalogue.rooms, entrance, side):
			var step: Vector2 = SIDE_FACING[side]
			place += Vector3(step.x, 0.0, step.y) * TILE
			break
	return place

## The views through the openings: under a node each, shifted as views_of() says, the world's kept batch
## of rooms and footprints and, where the horizon is built (in both modes, as HorizonView),
## the ranges and landmarks seen from the front room; each drawn only inside its wedge, past the lip, so that
## it is never seen through the rock nor from another room, and hidden while the rock is see-through.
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
		tiles.shader = wedge_shader(TileShader, "world_point")
		if tiles.shader == null:
			continue
		# The front room's ground under the batch, so that past the map's last rooms the land goes on into the
		# fog rather than ending in a hard edge over the void. Only seen through the wedge: everywhere else
		# the rock stands over it, and the view is hidden while the rock is see-through.
		var land := MeshInstance3D.new()
		land.name = "Land"
		var plane := ShapeLibrary.make_plane(Vector2(SKIRT * 2.0, SKIRT * 2.0))
		land.mesh = plane
		var earth := StandardMaterial3D.new()
		earth.albedo_color = ground_color
		earth.roughness = 1.0
		land.material_override = earth
		land.layers = RenderLayers.OUTSIDE_LAYER
		land.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(land)
		# A round view stands on the land's heights (stand_on_land()): its land plane at the sea's level, under the valleys.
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
				var part := MultiMeshInstance3D.new()
				part.name = "World"
				part.multimesh = batch
				part.material_override = tiles
				part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				node.add_child(part)
		if horizon == null or not bool(horizon.get("built")):
			continue
		var relief := ShaderMaterial.new()
		relief.shader = wedge_shader(ReliefShader, "world.xz")
		if relief.shader == null:
			continue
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
		# The ranges and landmarks seen from the front room, as HorizonView chooses them for a room there.
		var holder := Node3D.new()
		holder.name = "Horizon"
		holder.position = (horizon as Node3D).position
		node.add_child(holder)
		var landmarks: Object = horizon.get("landmarks")
		var chosen: Dictionary = landmarks.call("visible", entry["cell"], true) if bool(landmarks.get("resolved")) else {}
		var ridges: Array = (horizon.get("stats") as Dictionary).get("ridges", [])
		# What the hand says is seen from the room besides (`looks_out`'s `sees`, landmark ids of data/landmarks.json): a
		# high place sees what no room at its foot names (the Roof of Elostirion, Ered Luin over the Gulf of Lhun).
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
		# The ranges, which the world leaves to its own land where the rooms stand on it (HorizonView.ranges): a round
		# view has no such land, so it draws them.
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
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			holder.add_child(part)

## The land's height under a view's front room (WorldTerrain.height_under()), 0 where no land is loaded.
func front_height(entry: Dictionary) -> float:
	if terrain == null or terrain.get("surface") == null or not bool(terrain.get("surface").get("loaded")):
		return 0.0
	return float(terrain.call("height_under", _catalogue.layout.rect_of(str(entry["front_room"]))))

## A round view's material stands what it draws on the land's heights, as the world's distant map does: the world's
## height images, read where each point stood before the view's shift (land_origin()), lifted by its height over the
## front room's, at every distance, so the front room's tile keeps the entrance's floor and the hills and mountains round it
## rise and fall from there. Nothing where the world has no land loaded.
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

## The world's origin for a view shifted by `land_shift`: a point drawn at p stood at p - shift, so its cell is read there
## (world_uv(): x over the cell size plus the origin, y less it).
static func land_origin(material: ShaderMaterial) -> Vector2:
	var source: ShaderMaterial = material.get_meta("land_source")
	var shift: Vector3 = material.get_meta("land_shift")
	var origin: Vector2 = source.get_shader_parameter("world_origin")
	return origin - Vector2(shift.x, -shift.z) / Grid.SIZE

## The wedge a view is drawn in, in the world's coordinates.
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

static var _wedge_shaders: Dictionary[String, Shader] = {}

## A shader of the distant map's or the horizon's, drawing only inside a wedge: the same code with a test
## at the top of its fragment, so that it keeps to what they draw as they change.
static func wedge_shader(source: Shader, point: String) -> Shader:
	var key: String = source.resource_path
	if _wedge_shaders.has(key):
		return _wedge_shaders[key]
	var test: String = """uniform vec2 wedge_apex = vec2(0.0);
uniform vec2 wedge_side = vec2(0.0);
uniform vec2 wedge_facing = vec2(1.0, 0.0);
uniform float wedge_cos = 0.866;
uniform float wedge_lip = 2.0;
uniform vec2 wedge_half = vec2(0.0);
// Drawn only past the lip of a room's opening and inside its wedge (InstanceSurround, looks_out); for a room that
// looks out all round (wedge_half set), only past the lip all round its rectangle.
bool outside_wedge(vec2 p) {
	if (wedge_half.x > 0.0) {
		return length(max(abs(p - wedge_apex) - wedge_half, vec2(0.0))) < wedge_lip;
	}
	vec2 v = p - wedge_apex;
	return dot(p - wedge_side, wedge_facing) < wedge_lip || dot(v, wedge_facing) < wedge_cos * length(v);
}
void fragment() {
	if (outside_wedge(%s)) {
		discard;
	}""" % point
	var shader := Shader.new()
	if source.code.count("void fragment() {") != 1:
		# Unpatched, the view would show through the rock: none is drawn (add_views() checks).
		push_warning("InstanceSurround: %s has no single fragment() to clip to a wedge; no view is drawn" % key)
		return null
	shader.code = source.code.replace("void fragment() {", test)
	_wedge_shaders[key] = shader
	return shader

## Each frame the views are drawn: their light, as the distant map's and the horizon's are lit (MapLighting,
## HorizonView.update_light()), but for the open sky whatever the room's own sky.
func update_views() -> void:
	if views.is_empty() or map_window == null or not visible:
		return
	var parent: Node = map_window.get_parent()
	var lighting: MapLighting = parent.get("lighting") as MapLighting if parent != null else null
	if lighting == null:
		return
	var tint: Color = lighting.tint()
	var values: Dictionary = lighting.dome.values
	for node: Node3D in views.values():
		var tiles: ShaderMaterial = node.get_meta("tiles", null)
		if tiles != null:
			tiles.set_shader_parameter("sky_tint", Vector3(tint.r, tint.g, tint.b))
		var relief: ShaderMaterial = node.get_meta("relief_view", null)
		# A round view follows the world's origin as the window moves it.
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

func clear() -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	views.clear()
	body = null
	rock = null
	ground = null
	waters.clear()
	kinds.clear()
	counts.clear()
	looking_out.clear()
	stats = {}
	_tops = PackedFloat32Array()
	tufts.clear()

## Keeps a mesh made (make()'s arrays) under what it was made from, the least lately used dropped past CACHE_MOST:
## the meshes of its arrays and what take() reads beside them. Main thread.
static func keep(made: Dictionary, cache: String) -> Dictionary:
	var kept: Dictionary = {"rock": made["meshes"]["rock"], "ground": made["meshes"]["ground"], "cover": made["cover"],
		"tops": made["tops"], "grid_origin": made["grid_origin"], "columns": made["columns"], "rows": made["rows"],
		"vertices": made["vertices"], "rock_points": made["rock"], "ground_points": made["ground"], "make_ms": made["ms"],
		"tiles": made["tiles"], "sea": made["meshes"]["sea"], "sea_y": made.get("sea_y", NAN),
		"field": made.get("field", null), "land": made["meshes"]["land"]}
	_made[cache] = kept
	_made_order.append(cache)
	while _made_order.size() > CACHE_MOST:
		_made.erase(_made_order.pop_front())
	return kept

## Takes up a mesh made (or kept): the meshes, the tufts, the tiles' tops.
func take(made: Dictionary, job: Dictionary) -> void:
	var taking: int = Time.get_ticks_usec()
	var cache: String = str(job.get("cache", ""))
	var kept: Dictionary = _made.get(cache, {})
	if kept.is_empty():
		if made.is_empty():
			return
		kept = keep(made, cache)
	_tops = kept["tops"]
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
		rock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rock.layers = RenderLayers.ROCK_LAYER
		body.add_child(rock)
	if bool(job.get("frame_land", false)):
		FrameLand.add_to(body, kept.get("land", {}), FrameLandFile.shared(), frame, looks["ground"])
	elif kept["ground"] != null:
		ground = MeshInstance3D.new()
		ground.name = "Ground"
		ground.mesh = kept["ground"]
		ground.material_override = looks["ground"]
		ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Lit as the open sky lights it, whatever the character stands under (MapLighting.apply_outside()).
		ground.layers = RenderLayers.OUTSIDE_LAYER
		body.add_child(ground)
	waters.take(kept, job)
	tufts.add_cover({} if bool(job.get("frame_land", false)) else kept["cover"])
	add_views(job.get("views", []))
	faded = false
	var started: int = int(job.get("started", Time.get_ticks_usec()))
	# On the main thread: gathering the rooms (rooms_ms) and taking the mesh up (take_ms); make_ms on the worker.
	stats = {"ms": (Time.get_ticks_usec() - started) / 1000.0, "rooms_ms": job.get("gathered", 0.0), "make_ms": kept["make_ms"],
		"take_ms": (Time.get_ticks_usec() - taking) / 1000.0,
		"kept": made.is_empty(), "vertices": kept["vertices"], "tiles": kept["tiles"], "rooms": kinds.size(), "tufts": tufts.tuft_count,
		"skies": counts.duplicate(), "rock": kept["rock_points"], "ground": kept["ground_points"]}

## The materials: the palette's shader with the rock's grain for the rock, plain for the ground, both
## taking their colour from the mesh's own; and each one's see-through twin.
func materials() -> Dictionary:
	if _materials.is_empty():
		var stone: ShaderMaterial = Palette.shade(null, Color.WHITE, 1.0, 0.0, Palette.DETAIL_ROCK)
		var earth: ShaderMaterial = Palette.shade(null, Color.WHITE, 1.0, 0.0, Palette.DETAIL_NONE)
		_materials = {"rock": stone, "ground": earth, "rock_faded": Palette.faded(stone), "ground_faded": Palette.faded(earth)}
	return _materials

## The surround's height at a point of the window -- the top of the tile it is on -- or -INF off it.
func height_at(at: Vector2) -> float:
	if _tops.is_empty():
		return -INF
	var column: int = floori((at.x - _grid_origin.x) / TILE)
	var row: int = floori((at.y - _grid_origin.y) / TILE)
	if column < 0 or row < 0 or column >= _columns or row >= _rows:
		return -INF
	return _tops[row * _columns + column]

## Turns the rock see-through while it stands between the camera and what it looks at, and holds it so
## a moment after, as a cave's rock is (LocalSpaceRoot.update_lids()). In first person the eye is in the
## room and nothing of the surround is between. Also keeps the tufts round the focus (fill_cover()).
func update_view(camera: Camera3D, focus: Vector3, see_through: bool) -> void:
	if body == null or not visible:
		return
	if not tufts.batches.is_empty():
		if not is_finite(tufts.filled_at.x) or Vector2(focus.x - tufts.filled_at.x, focus.z - tufts.filled_at.z).length() > SurroundCover.TUFT_STEP:
			tufts.fill_cover(focus)
		for material: ShaderMaterial in tufts.tuft_materials:
			material.set_shader_parameter("tuft_focus", focus)
	var eye: Vector3 = camera.get_camera_transform().origin
	var blocking: bool = false
	if see_through:
		var length: float = Vector2(eye.x - focus.x, eye.z - focus.z).length()
		var samples: int = clampi(ceili(length / MID), 1, 64)
		# From a room's size past the focus -- the room the body is in is a hole -- out towards the eye.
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
			ground.material_override = looks["ground_faded" if fade else "ground"]
		for node: Node3D in views.values():
			node.visible = not fade
