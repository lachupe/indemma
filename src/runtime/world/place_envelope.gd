class_name PlaceEnvelope
extends WindowHook

const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")
const MazeMistScript = preload("res://src/runtime/world/maze_mist.gd")
const DarkShader: Shader = preload("res://src/runtime/world/shaders/envelope_dark.gdshader")

# The envelope of a vast place (TODO FEAT.29, phase 2: "bigger than the room"; docs/tasks/backlog/features/FEAT.29.md,
# "Design decision" and "Phase 2 prototype"). The walkable rectangles stay as MMapper and the layout have them; what
# grows is what is seen round them: a room's `envelope` (OverlaySchema "envelope", data/overlays/places_envelopes.json
# written by tools/place_envelopes.py) names its place, a preset, how far the place reaches past the rectangle, what
# each of its outer sides is (`sides`: a near wall, a rim, a drop, open), its dressing, mist and a glow. For each place,
# over its rooms that are drawn (MapCatalogue.drawn(): Discovery leaves a room not entered out, walled, and builds
# nothing for it), on the storeys the window draws, this lays:
#
#   - a floor apron past the rectangles, to each side's reach (directional_reach(): a near wall's at the room's edge,
#     where the surround's rock stands, curved and broken; a rim's and an open side's at the place's reach), its vertex
#     colour fading from the floor's colour to RoomCeiling.UNSEEN_DARK at the reach. Along a rim the walkable floor runs
#     on a ragged rim's width (RIM, its outline wandering), then broken ground: bumps and a rougher, darker tone. No fog
#     volume, nothing of the global fog: it works on Compatibility. A hole is cut for every drawn room's rectangle, and
#     the apron stops BLEND short of every room not of the place (own_ground()), so it lies round the place's own rooms;
#   - a trodden track across the walkable floor between the room's ways out, a little darker and smoother;
#   - the dressing, in capped MultiMesh batches (one a mesh: NatureKit's rock, CaveKit's rubble, CaveKit's pillar as
#     stalagmites), each piece darkened by its distance, left out far from the camera: past a rim, uneven clumps of
#     rubble and stalagmites (TerrainDressing.stalagmites()) with gaps that do not line up; in each blocked passage mouth
#     (a wall's `recesses`, pressed into the surround's rock by recess_depth()) a heap of rubble before a dark back;
#   - mist veils along the rims (maze_mist.gd's ridge of two sheets and its shader: unshaded, drifting, no fog volume),
#     where the place's words name mist;
#   - one dark over the whole place where its ceiling is out of sight: a canopy of black, unshaded, out of the fog,
#     coming down into the rock past the reach, shown with the ceilings (WindowRoofs.ceilings); the rooms' own unseen
#     sheets and veils give way to it (RoomCeiling.build()), so no straight seam shows between rooms;
#   - at most one light, the place's glow (a dragon's lair, lava), in RenderLayers.LAMP_GROUP as a room lamp is.
#
# The sides between two drawn rooms of one place, and a room's outer sides with no way out, are open floor at draw time
# (MapRoomView.open_to_envelope()); the grid, the exits, the layout and the editor never see it. The meshes and places
# are made on a worker (the JobQueue pattern of InstanceSurround) from a plan gathered on the main thread, again when
# the layout, the frame, the origin, the storeys drawn or what has been discovered change (DiscoveryPolicy.map_revision).
# It watches the window itself, as the place cover does.

## The apron's lattice step: the rooms' rectangles lie on its lines, so a hole is cut exactly.
const STEP: float = 2.0
## How far over the floor the apron lies, and the track over it.
const LIFT: float = 0.02
const TRACK_LIFT: float = 0.06
## How far a far side's reach wanders, as a share of it.
const WANDER: float = 0.2
## A near wall's reach: less than 0, so the rock's face (InstanceSurround.FACE) already stands at the room's edge; how
## far either way it wanders; a recess (a blocked passage mouth): its half width and how deep it goes into the rock.
const WALL_REACH: float = -3.0
const WALL_WANDER: float = 1.5
const RECESS_HALF: float = 1.8
const RECESS_DEPTH: float = 4.5
## Over how many units along the outline the reaches of two rooms blend (say_of()).
const SOFT: float = 4.0
## A rim's walkable width past the rectangle, and how far its ragged outline wanders either way; how high the broken
## ground past it heaves.
const RIM: float = 3.5
const RIM_WANDER: float = 1.6
const BROKEN: float = 0.45
## How far a chasm's apron drops by its reach.
const DROP: float = 18.0
## The most dressing pieces a place holds, all batches together (an Intel iGPU's share).
const DRESSING_MOST: int = 96
## How far from the camera the dressing is drawn.
const DRESSING_EYE_FAR: float = 320.0
## The rock pieces (SurroundCover.STONES) a boulder and a heap's stones are drawn with.
const ROCK_PIECE: String = "rock_small_a"
const ROCK_COLOUR := Color(0.34, 0.31, 0.28)
const PILLAR_COLOUR := Color(0.40, 0.37, 0.33)
const RUBBLE_COLOUR := Color(0.37, 0.34, 0.30)
## Clumps past a rim a side, pieces in a clump; boulders and stalagmites scattered by a room without a rim.
const CLUMPS_PER_SIDE: int = 7
const BOULDERS_PER_ROOM: int = 5
const STALAGMITES_PER_ROOM: int = 7
## The trodden track: its half width, and how much darker than the floor at its middle.
const TRACK_HALF: float = 1.7
const TRACK_SHADE: float = 0.78
const TRACK_ALPHA: float = 0.55
## The dark overhead: its height over the floor, from how far out it comes down, and how far under the floor it ends;
## how far its fall wanders out and in, and how far it heaves up and down, so that where it meets the rock's top it
## cuts no line parallel to the rooms (the user's second look, 2026-10-16: straight lines in the dark).
const CANOPY_TOP: float = 10.0
const CANOPY_STEP: float = 4.0
const CANOPY_UNDER: float = 3.0
const CANOPY_WANDER: float = 9.0
const CANOPY_HEAVE: float = 1.4
## The rock over a wall the place keeps (a door, a way out to a room not of it; brows_of()): how far over the floor its
## ragged foot hangs and how far that wanders, how far in front of the side's line it stands at its foot and leans back
## at its top, how rough its face is, how far past the side's ends it runs, and the step of its lattice.
const BROW_FOOT: float = 3.95
const BROW_FOOT_WANDER: float = 0.4
const BROW_OUT: float = 1.5
const BROW_BACK: float = 1.2
const BROW_ROUGH: float = 0.45
const BROW_PAST: float = 2.5
const BROW_STEP: float = 1.0
## The mouths' dark backs: how many points round their ragged outline, and how far it wanders.
const BACK_POINTS: int = 11
const BACK_RAGGED: float = 0.18
## The mist veils: their colour, strength, and how far past a rim's ends they run (maze_mist.gd's OVERLAP).
const MIST_COLOUR := Color(0.62, 0.58, 0.56)
const MIST_OPACITY: float = 0.42
const MIST_PIECES: int = 10
## The glow: its strength at strength 1 (LavaPool.GLOW_ENERGY's), its height over the floor and how far past the reach
## it lights.
const GLOW_ENERGY: float = 2.4
const GLOW_HEIGHT: float = 2.5
const GLOW_PAST: float = 8.0
const GLOW_NAME: String = "EnvelopeGlow"
const JOB_OWNER: StringName = &"place_envelope"
## How far short of a room not of the place the apron stops (InstanceSurround.BLEND, where its rock rises round that room).
const BLEND: float = InstanceSurround.BLEND
## The window's sides (Grid.SIDES: west, north, east, south) outward in the window's x and z (z south).
const SIDE_NORMALS: Array[Vector2] = [Vector2(-1.0, 0.0), Vector2(0.0, -1.0), Vector2(1.0, 0.0), Vector2(0.0, 1.0)]

var shown: bool = true
## Made on a worker; false makes it at once (the tests).
var threaded: bool = true
## By place: the plan the standing envelope was made from ({"rooms", "holes", "reach", ...}), and what make() gave.
var plans: Dictionary[String, Dictionary] = {}
var made: Dictionary[String, Dictionary] = {}
## By place: its apron, its dressing batches, its glow, its canopy, its mist and its track.
var aprons: Dictionary[String, MeshInstance3D] = {}
var dressings: Dictionary[String, Array] = {}
var glows: Dictionary[String, OmniLight3D] = {}
var canopies: Dictionary[String, MeshInstance3D] = {}
var mists: Dictionary[String, MeshInstance3D] = {}
var tracks: Dictionary[String, MeshInstance3D] = {}
## By place: the rock over the walls its rooms keep (brows_of()), shown with the ceilings as the canopy is.
var brows: Dictionary[String, MeshInstance3D] = {}
var build_count: int = 0

var _jobs := JobQueue.new()
var _catalogue: MapCatalogue
var _overlay: MapOverlay
var _version: int = -1
var _frame: StringName = &""
var _origin := Vector3i.ZERO
var _storeys := Vector2i(0, 0)
var _discovered: int = -1
var _discovery_on: bool = false
## Every room's envelope, read once for the map and overlay, by room id.
var _entries: Dictionary[String, Dictionary] = {}
## The mist's shader: maze_mist.gd's, its defaults the place's (mist_material()).
var _mist_shader: Shader

func _init() -> void:
	name = "PlaceEnvelope"

func _process(_delta: float) -> void:
	FrameBudget.begin(&"place_envelope")
	process_frame_work()
	FrameBudget.end()

func process_frame_work() -> void:
	_jobs.poll(1)
	var window: MapWindow = attached
	if window == null or window.catalogue == null:
		return
	if stale(window):
		rebuild()
	visible = shown and window.details_shown
	# The dark overhead with the ceilings (shown in the eyes' regime, MapWindow.set_view_regime()), never over the orbit camera's view.
	for place: String in canopies:
		canopies[place].visible = window.ceilings_shown()
	for place: String in brows:
		brows[place].visible = window.ceilings_shown()

func _exit_tree() -> void:
	_jobs.drain()

## Waits for the envelopes being made and takes them up. The tests only.
func finish() -> void:
	_jobs.drain()
	_jobs.poll(1 << 30)

## Every room's envelope in the overlay, by room id.
static func entries_of(map: MapCatalogue, overlay: MapOverlay) -> Dictionary[String, Dictionary]:
	var found: Dictionary[String, Dictionary] = {}
	if map == null or overlay == null:
		return found
	var rooms: Dictionary = overlay.rooms()
	for id: Variant in rooms:
		var entry: Variant = rooms[id]
		if not entry is Dictionary or not (entry as Dictionary).get("envelope") is Dictionary:
			continue
		var envelope: Dictionary = (entry as Dictionary)["envelope"]
		if map.rooms.has(str(id)) and OverlaySchema.valid_envelope(envelope):
			found[str(id)] = envelope
	return found

func stale(window: MapWindow) -> bool:
	if not is_same(window.catalogue, _catalogue) or not is_same(window.overlay, _overlay):
		return true
	var policy: DiscoveryPolicy = window.catalogue.discovery
	return window.catalogue.layout.version != _version or window.active_frame != _frame or window.origin != _origin \
		or Vector2i(window.lowest_storey, window.drawn_storey) != _storeys or policy.map_revision != _discovered \
		or policy.enabled != _discovery_on

## Gathers the places of the window's frame as it stands, and has their envelopes made.
func rebuild() -> void:
	var window: MapWindow = attached
	if window == null or window.catalogue == null:
		return
	if not is_same(window.catalogue, _catalogue) or not is_same(window.overlay, _overlay):
		_entries = entries_of(window.catalogue, window.overlay)
	var policy: DiscoveryPolicy = window.catalogue.discovery
	_catalogue = window.catalogue
	_overlay = window.overlay
	_version = window.catalogue.layout.version
	_frame = window.active_frame
	_origin = window.origin
	_storeys = Vector2i(window.lowest_storey, window.drawn_storey)
	_discovered = policy.map_revision
	_discovery_on = policy.enabled
	var wanted: Dictionary[String, Dictionary] = gather(window.catalogue, window.overlay, _entries, _frame, _origin,
		_storeys.x, _storeys.y)
	_jobs.bump(JOB_OWNER)
	clear()
	plans = wanted
	build_count += 1
	for place: String in wanted:
		var plan: Dictionary = wanted[place]
		if threaded:
			_jobs.run(JOB_OWNER, _jobs.stamp(JOB_OWNER), PlaceEnvelopeShell.make.bind(plan), take.bind(place, plan))
		else:
			take(PlaceEnvelopeShell.make(plan), place, plan)

## Takes away what stands.
func clear() -> void:
	for node: Node in get_children():
		remove_child(node)
		node.queue_free()
	aprons.clear()
	dressings.clear()
	glows.clear()
	canopies.clear()
	mists.clear()
	tracks.clear()
	brows.clear()
	plans.clear()
	made.clear()

# --- The sides ---------------------------------------------------------------------------------------------------

## A room's reach by side (west, north, east, south): a near wall's WALL_REACH, a rim's, a drop's or an open side's the
## place's; a side the envelope does not say (toward another room of the place, a way out) the least of those it says,
## so that round a corner the walls go on (none said: the place's).
static func side_reaches(envelope: Dictionary, reach: float) -> PackedFloat32Array:
	var out := PackedFloat32Array([reach, reach, reach, reach])
	var sides: Dictionary = envelope["sides"] if envelope.get("sides") is Dictionary else {}
	var said: Array[bool] = [false, false, false, false]
	var least: float = INF
	for side: int in range(4):
		var entry: Variant = sides.get(Grid.SIDES[side])
		if entry is Dictionary:
			said[side] = true
			if str((entry as Dictionary).get("edge", "")) == "wall":
				out[side] = WALL_REACH
			least = minf(least, out[side])
	if least < INF:
		for side: int in range(4):
			if not said[side]:
				out[side] = least
	return out

## How much each room of a place has a say in its reach at a point (summing to 1): the room nearest the point, and a
## room beside it as far as it is near that room's nearest point on the outline (SOFT), so that along the outline the
## reach eases from one room's to the next over a few units: where a near wall meets a far side the rock curves back
## out, never a straight end of wall, and far out the nearest room's reach holds (a point far south of one room is
## nearly as near its neighbour's corner, which a blend by distance alone let in).
static func say_of(rects: Array[Rect2], at: Vector2) -> PackedFloat32Array:
	var weights := PackedFloat32Array()
	weights.resize(rects.size())
	if rects.is_empty():
		return weights
	var owner: int = 0
	var least: float = INF
	for index: int in range(rects.size()):
		var distance: float = SurroundMesh.signed_distance(at, rects[index])
		if distance < least:
			least = distance
			owner = index
	var rect: Rect2 = rects[owner]
	var on := Vector2(clampf(at.x, rect.position.x, rect.end.x), clampf(at.y, rect.position.y, rect.end.y))
	var total: float = 0.0
	for index: int in range(rects.size()):
		weights[index] = 1.0 if index == owner else exp(-maxf(SurroundMesh.signed_distance(on, rects[index]), 0.0) / SOFT)
		total += weights[index]
	for index: int in range(rects.size()):
		weights[index] /= total
	return weights

## How much of each side (west, north, east, south) a point outside a rectangle is toward, summing to 1: by the way
## from the rectangle's nearest point to it, so that past a corner the two sides blend and a near wall bends round to a
## far side's reach. On or in the rectangle, the nearest side's alone.
static func direction_weights(rect: Rect2, at: Vector2) -> PackedFloat32Array:
	var weights := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
	var nearest_point := Vector2(clampf(at.x, rect.position.x, rect.end.x), clampf(at.y, rect.position.y, rect.end.y))
	var off: Vector2 = at - nearest_point
	if off.length_squared() < 0.0001:
		var gaps: Array[float] = [at.x - rect.position.x, at.y - rect.position.y, rect.end.x - at.x, rect.end.y - at.y]
		var least: int = 0
		for side: int in range(1, 4):
			if gaps[side] < gaps[least]:
				least = side
		weights[least] = 1.0
		return weights
	var way: Vector2 = off.normalized()
	var total: float = 0.0
	for side: int in range(4):
		var share: float = maxf(way.dot(SIDE_NORMALS[side]), 0.0)
		weights[side] = share * share
		total += weights[side]
	for side: int in range(4):
		weights[side] /= maxf(total, 0.0001)
	return weights

## A room's reach toward a point: its sides' reaches blended by direction_weights().
static func directional_reach(rect: Rect2, reaches: PackedFloat32Array, at: Vector2) -> float:
	var weights: PackedFloat32Array = direction_weights(rect, at)
	var reach: float = 0.0
	for side: int in range(4):
		reach += weights[side] * reaches[side]
	return reach

## The blocked passage mouths of a room's near walls (a side's `recesses`), in the window: for each, its middle on the
## side and its outward normal, a PackedVector2Array of two. Spread along the side, a little off even spacing.
static func recesses_of(rect: Rect2, envelope: Dictionary) -> Array[PackedVector2Array]:
	var found: Array[PackedVector2Array] = []
	var sides: Dictionary = envelope["sides"] if envelope.get("sides") is Dictionary else {}
	for side: int in range(4):
		var entry: Variant = sides.get(Grid.SIDES[side])
		if not entry is Dictionary or str((entry as Dictionary).get("edge", "")) != "wall":
			continue
		var count: int = int((entry as Dictionary).get("recesses", 0))
		var normal: Vector2 = SIDE_NORMALS[side]
		var tangent := Vector2(-normal.y, normal.x)
		var middle: Vector2 = rect.get_center() + Vector2(normal.x * rect.size.x, normal.y * rect.size.y) * 0.5
		var length: float = rect.size.y if side % 2 == 0 else rect.size.x
		var seed: int = hash("%d|%d|%d" % [roundi(rect.position.x), roundi(rect.position.y), side])
		for k: int in range(count):
			var share: float = (float(k) + 0.5 + (hashed(seed, k, 1) - 0.5) * 0.45) / float(count)
			found.append(PackedVector2Array([middle + tangent * (share - 0.5) * (length - RECESS_HALF * 2.0), normal]))
	return found

## How much deeper a recess sets the rock's face back at a point (0 away from it): RECESS_DEPTH across its width,
## easing out at its sides and past its back.
static func recess_depth(middle: Vector2, normal: Vector2, at: Vector2) -> float:
	var off: Vector2 = at - middle
	var along: float = off.dot(normal)
	var lateral: float = absf(off.dot(Vector2(-normal.y, normal.x)))
	if along < -RECESS_DEPTH or lateral > RECESS_HALF:
		return 0.0
	return RECESS_DEPTH * (1.0 - smoothstep(RECESS_HALF * 0.55, RECESS_HALF, lateral)) \
		* (1.0 - smoothstep(RECESS_DEPTH + 1.0, RECESS_DEPTH + 3.0, along))

## How much of a room's way toward a point is a rim (0 to 1), by direction_weights().
static func rim_share(member: Dictionary, at: Vector2) -> float:
	var weights: PackedFloat32Array = direction_weights(member["rect"], at)
	var edges: PackedStringArray = member["edges"]
	var share: float = 0.0
	for side: int in range(4):
		if edges[side] == "rim":
			share += weights[side]
	return share

# --- The plan ----------------------------------------------------------------------------------------------------

## The places to draw in a frame: by place, its drawn rooms on the storeys drawn, with what make() needs, all of it
## values (it is bound to a worker). Main thread.
static func gather(catalogue: MapCatalogue, overlay: MapOverlay, entries: Dictionary[String, Dictionary], frame: StringName,
		origin: Vector3i, lowest: int, highest: int) -> Dictionary[String, Dictionary]:
	var layout: MapLayout = catalogue.layout
	var by_place: Dictionary[String, Array] = {}
	var ids: Array = entries.keys()
	ids.sort()
	for id: Variant in ids:
		var room: String = str(id)
		if not catalogue.drawn(room) or layout.frame_of(room) != frame:
			continue
		var storey: int = layout.storey_of(room)
		if storey < lowest or storey > highest:
			continue
		var place: String = "%s@%d" % [entries[room]["place"], storey]
		if not by_place.has(place):
			by_place[place] = []
		by_place[place].append(room)
	var plans_made: Dictionary[String, Dictionary] = {}
	for place: String in by_place:
		var rooms: Array = by_place[place]
		var first: Dictionary = entries[str(rooms[0])]
		var reach: float = float(first["reach"])
		var group: Array[Dictionary] = []
		var cells := Rect2()
		var under: bool = true
		var unseen: bool = true
		var mist: bool = false
		var glow: Dictionary = {}
		for room: Variant in rooms:
			var id: String = str(room)
			var envelope: Dictionary = entries[id]
			reach = maxf(reach, float(envelope["reach"]))
			var rect: Rect2 = layout.rect_of(id)
			cells = rect if group.is_empty() else cells.merge(rect)
			var floor_y: float = RectIndex.room_transform(layout, id, frame, origin).origin.y
			var window_rect: Rect2 = SurroundMesh.window_rect(rect, origin)
			var edges := PackedStringArray(["", "", "", ""])
			var sides: Dictionary = envelope["sides"] if envelope.get("sides") is Dictionary else {}
			for side: int in range(4):
				var entry: Variant = sides.get(Grid.SIDES[side])
				edges[side] = str((entry as Dictionary).get("edge", "")) if entry is Dictionary else ""
			# The ways out by a side (to any room), for the trodden track.
			var ways := PackedInt32Array()
			var exits: Dictionary = catalogue.exits_of(id)
			for side: int in range(4):
				if MapPresentation.visible_exit(exits.get(Grid.SIDES[side], {})):
					ways.append(side)
			# The sides the room keeps its wall on (kept_side()), for the rock over them.
			var kept := PackedInt32Array()
			for side: int in range(4):
				if kept_side(catalogue, overlay, id, side, str(envelope["place"])):
					kept.append(side)
			group.append({"id": id, "rect": window_rect, "floor": floor_y,
				"colour": InstanceSurround.room_ground(catalogue, overlay, id), "dressing": (envelope.get("dressing", []) as Array).duplicate(),
				"pitch": float(envelope.get("pitch", 8.0)), "reaches": side_reaches(envelope, float(envelope["reach"])),
				"edges": edges, "recesses": recesses_of(window_rect, envelope), "ways": ways, "kept": kept})
			under = under and RoomSky.look_sky_of(catalogue, overlay, id) == RoomSky.UNDERGROUND
			unseen = unseen and overlay.resolve(catalogue, id).get("ceiling_unseen") == true
			mist = mist or bool(envelope.get("mist", false))
			# At most one light a place: the first room's glow (the rooms by id).
			if glow.is_empty() and envelope.get("glow") is Dictionary:
				glow = (envelope["glow"] as Dictionary).duplicate()
				glow["room"] = id
				glow["rect"] = window_rect
				glow["floor"] = floor_y
		# Every drawn room whose rectangle the apron may reach, of the place or not: a hole each.
		var holes: Array[Rect2] = []
		var margin: int = ceili(reach * (1.0 + WANDER) / Grid.SIZE) + 2
		var storey: int = layout.storey_of(str(rooms[0]))
		var seen: Dictionary[String, bool] = {}
		for y: int in range(floori(cells.position.y) - margin, ceili(cells.end.y) + margin + 1):
			for x: int in range(floori(cells.position.x) - margin, ceili(cells.end.x) + margin + 1):
				for other: Variant in layout.rooms_at(frame, Vector3i(x, y, storey)):
					var other_id: String = str(other)
					if seen.has(other_id) or not catalogue.drawn(other_id):
						continue
					seen[other_id] = true
					holes.append(SurroundMesh.window_rect(layout.rect_of(other_id), origin))
		# The rooms not of the place: the apron stops short of them (BLEND), so it lies round the place's own rooms only.
		var others: Array[Rect2] = []
		var own: Dictionary[String, bool] = {}
		for member: Dictionary in group:
			own[str(member["id"])] = true
		for other_id: String in seen:
			if not own.has(other_id):
				others.append(SurroundMesh.window_rect(layout.rect_of(other_id), origin))
		for member: Dictionary in group:
			if not seen.has(str(member["id"])):
				holes.append(member["rect"])
		plans_made[place] = PlaceEnvelopeShell.fit({"place": str(first["place"]), "preset": str(first["preset"]), "edge": str(first["edge"]),
			"reach": reach, "group": group, "holes": holes, "others": others, "under": under, "glow": glow,
			"unseen": unseen, "mist": mist, "far_wall": frame != MapLayout.WORLD, "seed": hash(str(first["place"]))}, catalogue, frame, rooms, origin)
	return plans_made

## Whether a room of a place keeps its wall on a side (MapRoomView.open_to_envelope()'s rule, read again here): a side
## with a door, a way out with nobody across, or toward a room not of the place or not drawn, built as anything but
## open floor. The rock over it
## (brows_of()) hides the wall's top in the dark. Main thread.
static func kept_side(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, place: String) -> bool:
	var boundary: Dictionary = MapPresentation.boundary(catalogue, overlay, id, side)
	if str(boundary.get("kind", "none")) == "none":
		return false
	if bool(boundary.get("door", false)):
		return true
	var across: Array = catalogue.layout.beside(id, side)
	if across.is_empty():
		# Nobody across: a way out keeps its side (a cave's mouth); with none the floor runs on into the apron.
		return bool(boundary.get("opening", false))
	for other: Variant in across:
		var envelope: Variant = overlay.resolve(catalogue, str(other)).get("envelope")
		if not catalogue.drawn(str(other)) or not envelope is Dictionary or str((envelope as Dictionary).get("place", "")) != place:
			return true
	return false

## How far a point is outside the nearest of the group's rectangles (less than 0 inside), and that room's index.
static func nearest(group: Array[Dictionary], at: Vector2) -> Vector2:
	var best: float = INF
	var which: int = 0
	for index: int in range(group.size()):
		var distance: float = SurroundMesh.signed_distance(at, group[index]["rect"])
		if distance < best:
			best = distance
			which = index
	return Vector2(best, which)

## How far a point is outside the nearest room not of the place, INF with none.
static func apart(others: Array[Rect2], at: Vector2) -> float:
	var best: float = INF
	for rect: Rect2 in others:
		best = minf(best, SurroundMesh.signed_distance(at, rect))
	return best

## Whether a point lies in the place's own surroundings: nearer the place's rooms than any other room, and BLEND from
## every other room.
static func own_ground(group: Array[Dictionary], others: Array[Rect2], at: Vector2) -> bool:
	var other: float = apart(others, at)
	return other >= BLEND and other >= nearest(group, at).x

## A whole number hash of a place, a piece and a salt, 0 to 1 (no sine hash).
static func hashed(seed: int, piece: int, salt: int) -> float:
	var h: int = (seed * 1597334677 ^ (piece * 381201581) ^ (salt * 265443576)) & 0xFFFFFFFF
	h = ((h >> 16) ^ h) * 0x45d9f3b & 0xFFFFFFFF
	h = ((h >> 16) ^ h) & 0xFFFFFFFF
	return float(h % 100000) / 100000.0

## The noise a place's outlines wander by.
static func noise_of(plan: Dictionary) -> FastNoiseLite:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.seed = int(plan["seed"])
	noise.frequency = 1.0 / 23.0
	return noise

## Where a point stands to the place: Vector4(how far outside the nearest room, that room's reach toward it -- a far
## side's wandering by WANDER, a wall's by WALL_WANDER --, the room's index, the rim's walkable width there (0 where
## no rim)).
static func reach_toward(plan: Dictionary, group: Array[Dictionary], noise: FastNoiseLite, at: Vector2) -> Vector4:
	var near: Vector2 = nearest(group, at)
	var member: Dictionary = group[int(near.y)]
	var rects: Array[Rect2] = []
	for other: Dictionary in group:
		rects.append(other["rect"])
	var say: PackedFloat32Array = say_of(rects, at)
	var reach: float = 0.0
	for index: int in range(group.size()):
		if say[index] > 0.001:
			reach += say[index] * directional_reach(group[index]["rect"], group[index]["reaches"], at)
	if reach > 0.0:
		reach *= 1.0 + WANDER * noise.get_noise_2d(at.x, at.y)
	else:
		reach += WALL_WANDER * noise.get_noise_2d(at.x * 3.0 + 40.0, at.y * 3.0)
	var rim: float = 0.0
	var share: float = rim_share(member, at)
	if share > 0.0:
		rim = (RIM + RIM_WANDER * noise.get_noise_2d(at.x * 2.7 - 90.0, at.y * 2.7 + 31.0)) * share
	return Vector4(near.x, reach, near.y, rim)

# --- The making, a worker's (no Node, no resource of the scene) ------------------------------------------------------

## The apron, the track, the canopy, the mist, the recesses' backs and the dressing of a place, as arrays and places.
static func make(plan: Dictionary) -> Dictionary:
	var group: Array[Dictionary] = []
	group.assign(plan["group"])
	var holes: Array[Rect2] = []
	holes.assign(plan["holes"])
	var others: Array[Rect2] = []
	others.assign(plan.get("others", []))
	var reach: float = plan["reach"]
	var noise: FastNoiseLite = noise_of(plan)
	var bounds: Rect2 = group[0]["rect"]
	for member: Dictionary in group:
		bounds = bounds.merge(member["rect"])
	bounds = bounds.grow(reach * (1.0 + WANDER) + STEP * 2.0)
	var start := Vector2(floorf(bounds.position.x / STEP) * STEP, floorf(bounds.position.y / STEP) * STEP)
	var columns: int = ceili((bounds.end.x - start.x) / STEP)
	var rows: int = ceili((bounds.end.y - start.y) / STEP)
	var drop: bool = str(plan["edge"]) == "drop"
	# Each lattice point once: its height, colour, and how far it stands past its room's reach (> 1 past it).
	var heights := PackedFloat32Array()
	var colours := PackedColorArray()
	var past := PackedFloat32Array()
	heights.resize((columns + 1) * (rows + 1))
	colours.resize((columns + 1) * (rows + 1))
	past.resize((columns + 1) * (rows + 1))
	for j: int in range(rows + 1):
		for i: int in range(columns + 1):
			var at: Vector2 = start + Vector2(i, j) * STEP
			var where: Vector4 = reach_toward(plan, group, noise, at)
			var member: Dictionary = group[int(where.z)]
			var out: float = maxf(where.x, 0.0)
			var rim: float = where.w
			var share: float = 1.0
			if where.y > 0.0:
				share = clampf(maxf(out - rim, 0.0) / maxf(where.y - rim, 0.5), 0.0, 1.0)
			var floor_colour: Color = member["colour"]
			var height: float = float(member["floor"]) + LIFT
			if rim > 0.0 and out > rim:
				# Broken ground past the rim: heaves and a rougher, darker tone.
				var heave: float = smoothstep(rim, rim + 2.5, out)
				height += BROKEN * heave * absf(noise.get_noise_2d(at.x * 5.0, at.y * 5.0))
				floor_colour = floor_colour * (0.82 + 0.12 * noise.get_noise_2d(at.x * 7.0 + 13.0, at.y * 7.0))
			var colour: Color = floor_colour.lerp(RoomCeiling.UNSEEN_DARK, smoothstep(0.0, 1.0, share))
			if share >= 1.0:
				colour = RoomCeiling.UNSEEN_DARK
			colour.a = 1.0
			if drop:
				height -= DROP * smoothstep(0.25, 1.0, share)
			colours[j * (columns + 1) + i] = colour
			heights[j * (columns + 1) + i] = height
			past[j * (columns + 1) + i] = out - maxf(where.y, 0.0)
	var points := PackedVector3Array()
	var tints := PackedColorArray()
	var normals := PackedVector3Array()
	for j: int in range(rows):
		for i: int in range(columns):
			var centre: Vector2 = start + (Vector2(i, j) + Vector2(0.5, 0.5)) * STEP
			var a: int = j * (columns + 1) + i
			var corners: Array[int] = [a, a + 1, a + columns + 2, a + columns + 1]
			# Past the reach on every corner (a near wall's under the rock that stands there), or not the place's own.
			var beyond: bool = true
			for k: int in corners:
				beyond = beyond and past[k] > STEP
			if beyond or not own_ground(group, others, centre):
				continue
			var held: bool = false
			for hole: Rect2 in holes:
				if centre.x > hole.position.x and centre.x < hole.end.x and centre.y > hole.position.y and centre.y < hole.end.y:
					held = true
					break
			if held:
				continue
			var spots: Array[Vector3] = []
			for k: int in range(4):
				var index: int = corners[k]
				var spot: Vector2 = start + Vector2(index % (columns + 1), index / (columns + 1)) * STEP
				spots.append(Vector3(spot.x, heights[index], spot.y))
			# Wound to face up, as the surround's faces are; split on one diagonal or the other by a hash, so that
			# the colour's fade shows no rows of parallel diagonals.
			var split: Array = [[0, 1, 2], [0, 2, 3]] if hashed(int(plan["seed"]), j * 7919 + i, 31) < 0.5 else [[0, 1, 3], [1, 2, 3]]
			for tri: Array in split:
				for k: int in tri:
					points.append(spots[k])
					tints.append(colours[corners[k]])
					normals.append(Vector3.UP)
	var result: Dictionary = {"points": points, "colours": tints, "normals": normals}
	result.merge(dressing_of(plan, group, holes, others, noise))
	result["track"] = track_of(group, noise)
	result["mist"] = mist_of(plan, group, others, noise) if bool(plan.get("mist", false)) else {}
	result["canopy"] = canopy_of(plan, group, noise) if bool(plan.get("unseen", false)) else {}
	result["brows"] = brows_of(plan, group, noise) if bool(plan.get("unseen", false)) else {}
	return result

## The dressing's places: {"pieces": {"rock": [[Transform3D, Color, kind], ...], "rubble": [...], "pillar": [...]},
## "backs": the recesses' dark backs (arrays)}, DRESSING_MOST pieces at most in all. A piece's kind: "clump" (past a
## rim), "recess" (in a blocked passage mouth) or "scatter" (boulders and stalagmites of a room with no rim).
static func dressing_of(plan: Dictionary, group: Array[Dictionary], holes: Array[Rect2], others: Array[Rect2], noise: FastNoiseLite) -> Dictionary:
	var pieces: Dictionary = {"rock": [], "rubble": [], "pillar": [], "grown": []}
	var wanted: Array[Array] = []
	var seed: int = plan["seed"]
	var back_points := PackedVector3Array()
	for index: int in range(group.size()):
		var member: Dictionary = group[index]
		# The blocked passage mouths: a heap of rubble and stones in each, before its dark back.
		var mouths: Array = member["recesses"]
		for k: int in range(mouths.size()):
			var mouth: PackedVector2Array = mouths[k]
			var tangent := Vector2(-mouth[1].y, mouth[1].x)
			for stone: int in range(6):
				var along: float = lerpf(0.4, 2.6, hashed(seed + index, k * 17 + stone, 7))
				var aside: float = (hashed(seed + index, k * 17 + stone, 8) - 0.5) * RECESS_HALF * 1.4
				var at: Vector2 = mouth[0] + mouth[1] * along + tangent * aside
				var size: float = lerpf(0.5, 1.2, hashed(seed + index, k * 17 + stone, 9))
				var batch: String = "rubble" if stone % 2 == 0 else "rock"
				var basis := Basis(Vector3.UP, hashed(seed + index, k * 17 + stone, 10) * TAU) \
					.scaled(Vector3(size * 0.45, size, size * 0.45) if batch == "rubble" else Vector3(size, size * 0.8, size))
				wanted.append([batch, Transform3D(basis, Vector3(at.x, 0.03, at.y)), index, "recess"])
			# Its dark back: a ragged arch standing in the rock at the recess's back, black, a mouth's height (back_of()).
			var back: Vector2 = mouth[0] + mouth[1] * (RECESS_DEPTH + WALL_REACH + 1.2)
			back_points.append_array(back_of(back, tangent, float(member["floor"]), seed + index * 31 + k))
		var dressing: Array = member["dressing"]
		var edges: PackedStringArray = member["edges"]
		var rect: Rect2 = member["rect"]
		if edges.has("rim"):
			# Past a rim: clumps of rubble and stalagmites along it, uneven, with gaps that do not line up.
			for side: int in range(4):
				if edges[side] != "rim":
					continue
				var normal: Vector2 = SIDE_NORMALS[side]
				var tangent := Vector2(-normal.y, normal.x)
				var middle: Vector2 = rect.get_center() + Vector2(normal.x * rect.size.x, normal.y * rect.size.y) * 0.5
				var length: float = rect.size.y if side % 2 == 0 else rect.size.x
				for clump: int in range(CLUMPS_PER_SIDE):
					var salt: int = side * 101 + clump
					if hashed(seed + index, salt, 1) < 0.25:
						continue
					var at: Vector2 = middle + tangent * (hashed(seed + index, salt, 2) - 0.5) * (length + 10.0) \
						+ normal * (RIM + RIM_WANDER + 1.0 + hashed(seed + index, salt, 3) * float(plan["reach"]) * 0.45)
					var rng := RandomNumberGenerator.new()
					rng.seed = seed + index * 7919 + salt
					if "stalagmite" in dressing:
						for place: Transform3D in TerrainDressing.stalagmites(rng, RoomArea.plain()):
							var spot: Vector3 = place.origin * 0.4
							wanted.append(["grown", Transform3D(place.basis.scaled(Vector3.ONE * 1.3), Vector3(at.x + spot.x, 0.0, at.y + spot.z)), index, "clump"])
					if "rubble" in dressing:
						for stone: int in range(2 + rng.randi() % 3):
							var spread := Vector2(rng.randf_range(-2.2, 2.2), rng.randf_range(-2.2, 2.2))
							var size: float = rng.randf_range(0.5, 1.1)
							var batch: String = "rubble" if stone % 2 == 0 else "rock"
							var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(size * 0.45, size, size * 0.45)
								if batch == "rubble" else Vector3(size, size * 0.7, size))
							wanted.append([batch, Transform3D(basis, Vector3(at.x + spread.x, 0.03, at.y + spread.y)), index, "clump"])
		else:
			if "boulder" in dressing:
				for place: Array in scattered(plan, group, index, holes, noise, BOULDERS_PER_ROOM, 11, Vector2(1.4, 2.8), Vector2(0.6, 1.0)):
					wanted.append(["rock", place[0], index, "scatter"])
			if "stalagmite" in dressing:
				for place: Array in scattered(plan, group, index, holes, noise, STALAGMITES_PER_ROOM, 23, Vector2(0.5, 1.0), Vector2(0.8, 1.6)):
					wanted.append(["grown", place[0], index, "scatter"])
		if "pillar_row" in dressing:
			for place: Array in pillar_row(plan, group, index, holes):
				wanted.append(["pillar", place[0], index, "scatter"])
	var count: int = 0
	for piece: Array in wanted:
		if count >= DRESSING_MOST:
			break
		var place: Transform3D = piece[1]
		var at := Vector2(place.origin.x, place.origin.z)
		if not clear_of(holes, at, 0.6):
			continue
		if str(piece[3]) != "recess" and not own_ground(group, others, at):
			continue
		# A clump stands past its own room's rim, nearest that room, never on another's walkable floor.
		if str(piece[3]) == "clump":
			var where: Vector4 = reach_toward(plan, group, noise, at)
			if int(where.z) != int(piece[2]) or where.w <= 0.0 or where.x < where.w + 1.0:
				continue
		var out: float = maxf(nearest(group, at).x, 0.0)
		var batch: String = piece[0]
		var base: Color = PILLAR_COLOUR if batch in ["pillar", "grown"] else RUBBLE_COLOUR if batch == "rubble" else ROCK_COLOUR
		var colour: Color = base.lerp(RoomCeiling.UNSEEN_DARK, smoothstep(0.0, float(plan["reach"]), out))
		colour.a = 1.0
		place.origin.y += float(group[int(piece[2])]["floor"])
		(pieces[batch] as Array).append([place, colour, piece[3]])
		count += 1
	return {"pieces": pieces, "backs": back_points}

## A blocked passage mouth's dark back: a fan of triangles from the middle of its foot round a ragged arch (no straight
## edge but its foot, under the floor), RECESS_HALF wide and about a mouth's height, its outline wandering by
## BACK_RAGGED, at `back` across `tangent`. Arrays (vertices).
static func back_of(back: Vector2, tangent: Vector2, floor_y: float, seed: int) -> PackedVector3Array:
	var outline: Array[Vector3] = []
	var tall: float = lerpf(2.7, 3.4, hashed(seed, 0, 42))
	for k: int in range(BACK_POINTS):
		var turn: float = PI * float(k) / float(BACK_POINTS - 1)
		var rough: float = 1.0 + BACK_RAGGED * (hashed(seed, k, 41) * 2.0 - 1.0)
		var across: float = cos(turn) * RECESS_HALF * 0.95 * rough
		# Its feet under the floor.
		var up: float = -0.3 if k == 0 or k == BACK_POINTS - 1 else sin(turn) * tall * rough
		var at: Vector2 = back + tangent * across
		outline.append(Vector3(at.x, floor_y + up, at.y))
	var foot := Vector3(back.x, floor_y - 0.3, back.y)
	var points := PackedVector3Array()
	for k: int in range(BACK_POINTS - 1):
		points.append_array([foot, outline[k], outline[k + 1]])
	return points

## Whether a point is clear of every room by `room`.
static func clear_of(holes: Array[Rect2], at: Vector2, room: float) -> bool:
	for hole: Rect2 in holes:
		if hole.grow(room).has_point(at):
			return false
	return true

## Pieces scattered round a room within its reach, clear of every room.
static func scattered(plan: Dictionary, group: Array[Dictionary], index: int, holes: Array[Rect2], noise: FastNoiseLite,
		how_many: int, salt: int, sizes: Vector2, tall: Vector2) -> Array[Array]:
	var found: Array[Array] = []
	var rect: Rect2 = group[index]["rect"]
	var seed: int = int(plan["seed"]) + index * 101 + salt
	for k: int in range(how_many * 4):
		if found.size() >= how_many:
			break
		var at: Vector2 = rect.get_center() + Vector2(hashed(seed, k, 1) - 0.5, hashed(seed, k, 2) - 0.5) * (rect.size + Vector2.ONE * float(plan["reach"]) * 2.0)
		var where: Vector4 = reach_toward(plan, group, noise, at)
		if int(where.z) != index or where.x < 3.0 or where.x > where.y * 0.8 or not clear_of(holes, at, 2.0):
			continue
		var size: float = lerpf(sizes.x, sizes.y, hashed(seed, k, 3))
		var basis := Basis(Vector3.UP, hashed(seed, k, 4) * TAU).scaled(Vector3(size, size * lerpf(tall.x, tall.y, hashed(seed, k, 5)), size))
		found.append([Transform3D(basis, Vector3(at.x, 0.0, at.y))])
	return found

## A hall's rows of pillars: along the room's sides a pitch out, a pillar a pitch apart, clear of every room.
static func pillar_row(plan: Dictionary, group: Array[Dictionary], index: int, holes: Array[Rect2]) -> Array[Array]:
	var found: Array[Array] = []
	var rect: Rect2 = group[index]["rect"]
	var pitch: float = group[index]["pitch"]
	var ring: Rect2 = rect.grow(pitch)
	var edges: Array[Array] = [[ring.position, Vector2(ring.end.x, ring.position.y)], [Vector2(ring.end.x, ring.position.y), ring.end],
		[ring.end, Vector2(ring.position.x, ring.end.y)], [Vector2(ring.position.x, ring.end.y), ring.position]]
	for edge: Array in edges:
		var from: Vector2 = edge[0]
		var to: Vector2 = edge[1]
		var length: float = from.distance_to(to)
		var along: float = 0.0
		while along < length:
			var at: Vector2 = from.lerp(to, along / length)
			along += pitch
			if int(nearest(group, at).y) == index and clear_of(holes, at, 1.5):
				found.append([Transform3D(Basis(), Vector3(at.x, 0.0, at.y))])
	return found

## The trodden track across each room: from its middle to the middle of each side it has a way out by, a ribbon a
## little darker than the floor, fading at its edges, wandering a little. Arrays (vertices, colours).
static func track_of(group: Array[Dictionary], noise: FastNoiseLite) -> Dictionary:
	var points := PackedVector3Array()
	var colours := PackedColorArray()
	for member: Dictionary in group:
		var rect: Rect2 = member["rect"]
		var middle: Vector2 = rect.get_center()
		var y: float = float(member["floor"]) + TRACK_LIFT
		var dark: Color = (member["colour"] as Color) * TRACK_SHADE
		for side: int in member["ways"]:
			var normal: Vector2 = SIDE_NORMALS[side]
			var end: Vector2 = middle + Vector2(normal.x * rect.size.x, normal.y * rect.size.y) * 0.5
			var across := Vector2(-normal.y, normal.x)
			var pieces: int = 6
			for k: int in range(pieces):
				var a: Vector2 = middle.lerp(end, float(k) / pieces)
				var b: Vector2 = middle.lerp(end, float(k + 1) / pieces)
				var wa: float = noise.get_noise_2d(a.x * 4.0, a.y * 4.0) * 0.6
				var wb: float = noise.get_noise_2d(b.x * 4.0, b.y * 4.0) * 0.6
				# Three strips across: an edge fading in, the middle, an edge fading out.
				var lanes: Array[float] = [-TRACK_HALF, -TRACK_HALF * 0.4, TRACK_HALF * 0.4, TRACK_HALF]
				var alphas: Array[float] = [0.0, TRACK_ALPHA, TRACK_ALPHA, 0.0]
				for lane: int in range(3):
					var a0: Vector2 = a + across * (lanes[lane] + wa)
					var a1: Vector2 = a + across * (lanes[lane + 1] + wa)
					var b0: Vector2 = b + across * (lanes[lane] + wb)
					var b1: Vector2 = b + across * (lanes[lane + 1] + wb)
					var c0 := Color(dark, alphas[lane])
					var c1 := Color(dark, alphas[lane + 1])
					var quad: Array[Vector3] = [Vector3(a0.x, y, a0.y), Vector3(b0.x, y, b0.y), Vector3(b1.x, y, b1.y), Vector3(a1.x, y, a1.y)]
					var tones: Array[Color] = [c0, c0, c1, c1]
					# Wound to face up whichever way the strip runs.
					var up: bool = (quad[1] - quad[0]).cross(quad[2] - quad[0]).y <= 0.0
					var order: Array[int] = [0, 1, 2, 0, 2, 3]
					if not up:
						order = [0, 2, 1, 0, 3, 2]
					for k2: int in order:
						points.append(quad[k2])
						colours.append(tones[k2])
	return {"points": points, "colours": colours}

## The mist veils along the rims: a ridge of two sheets (maze_mist.gd's) along each rim side at the rim's outline, run
## past its ends to fade. Arrays (vertices, uvs, colours, indices) and the sides drawn, [room, side] each.
static func mist_of(plan: Dictionary, group: Array[Dictionary], others: Array[Rect2], noise: FastNoiseLite) -> Dictionary:
	var points := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colours := PackedColorArray()
	var indices := PackedInt32Array()
	var drawn: Array = []
	for index: int in range(group.size()):
		var member: Dictionary = group[index]
		var edges: PackedStringArray = member["edges"]
		var rect: Rect2 = member["rect"]
		for side: int in range(4):
			if edges[side] != "rim":
				continue
			drawn.append([str(member["id"]), Grid.SIDES[side]])
			var normal: Vector2 = SIDE_NORMALS[side]
			var tangent := Vector2(-normal.y, normal.x)
			var middle: Vector2 = rect.get_center() + Vector2(normal.x * rect.size.x, normal.y * rect.size.y) * 0.5
			var length: float = rect.size.y if side % 2 == 0 else rect.size.x
			var over: float = MazeMistScript.OVERLAP / length
			var first: int = points.size()
			for step: int in range(MIST_PIECES + 1):
				var share: float = lerpf(-over, 1.0 + over, float(step) / MIST_PIECES)
				var on: Vector2 = middle + tangent * (share - 0.5) * length
				var rim: float = RIM + RIM_WANDER * noise.get_noise_2d(on.x * 2.7 - 90.0, on.y * 2.7 + 31.0)
				var edge: Vector2 = on + normal * rim
				var wobble: Vector3 = MazeMistScript.wobble_at(Vector3(edge.x, 0.0, edge.y))
				edge += normal * wobble.x * MazeMistScript.WANDER
				var ground: float = float(member["floor"])
				var crest: float = MazeMistScript.CREST * (1.0 + wobble.y * MazeMistScript.CREST_VARY)
				var reach: float = MazeMistScript.REACH * (1.0 + wobble.z * MazeMistScript.REACH_VARY) * 1.4
				var out := Vector3(normal.x, 0.0, normal.y)
				var foot: Vector3 = Vector3(edge.x, ground - MazeMistScript.SINK, edge.y)
				points.append_array([foot + out * reach, Vector3(edge.x, ground + crest, edge.y), foot - out * reach])
				uvs.append_array([Vector2(share, 0.0), Vector2(share, 1.0), Vector2(share, 0.0)])
				for corner: int in range(3):
					colours.append(Color(1.0, 1.0, 1.0, 1.0))
			for step: int in range(MIST_PIECES):
				var a: int = first + step * 3
				var b: int = a + 3
				indices.append_array([a, b, a + 1, a + 1, b, b + 1, a + 1, b + 1, a + 2, a + 2, b + 1, b + 2])
	return {"points": points, "uvs": uvs, "colours": colours, "indices": indices, "sides": drawn}

## The canopy's height at a point: CANOPY_TOP over the floor, coming down from `fall_from` to `fall_to` out of the
## place's rooms to CANOPY_UNDER under it; how far out is reckoned wanders by CANOPY_WANDER, and it heaves by
## CANOPY_HEAVE, so that no line where it meets the rock runs straight along a room. Level over the rooms.
static func canopy_height(group: Array[Dictionary], noise: FastNoiseLite, at: Vector2, floor_y: float, fall_from: float,
		fall_to: float) -> float:
	var out: float = maxf(nearest(group, at).x, 0.0)
	var away: float = smoothstep(0.0, fall_from, out)
	out += CANOPY_WANDER * noise.get_noise_2d(at.x * 0.9 + 211.0, at.y * 0.9 - 37.0) * away
	var heave: float = CANOPY_HEAVE * noise.get_noise_2d(at.x * 2.1 - 7.0, at.y * 2.1 + 151.0) * away
	return floor_y + lerpf(CANOPY_TOP, -CANOPY_UNDER, smoothstep(fall_from, fall_to, out)) + heave

## The rock over each wall the place's rooms keep (a door, a way out to a room not of the place: kept_side()): with the
## rooms' unseen ceilings and their veils gone (RoomCeiling.build()), such a wall stood lit to its straight top under
## the black (the user's second look, 2026-10-16). A face of natural rock in front of its upper part instead: its foot
## ragged over the wall's top and a mouth's hole (BROW_FOOT, wandering), rough, leaning back into the canopy, its rock's
## colour going dark upward, running BROW_PAST past the side's ends and coming down there into the floor's dark, so
## that it shows no straight edge. Arrays (vertices, normals, colours) and the sides drawn, [room, side] each.
static func brows_of(plan: Dictionary, group: Array[Dictionary], noise: FastNoiseLite) -> Dictionary:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colours := PackedColorArray()
	var drawn: Array = []
	for member: Dictionary in group:
		var rect: Rect2 = member["rect"]
		var floor_y: float = member["floor"]
		for side: int in (member.get("kept", PackedInt32Array()) as PackedInt32Array):
			drawn.append([str(member["id"]), Grid.SIDES[side]])
			var normal: Vector2 = SIDE_NORMALS[side]
			var tangent := Vector2(-normal.y, normal.x)
			var middle: Vector2 = rect.get_center() + Vector2(normal.x * rect.size.x, normal.y * rect.size.y) * 0.5
			var half: float = (rect.size.y if side % 2 == 0 else rect.size.x) * 0.5 + BROW_PAST
			var columns: int = ceili(half * 2.0 / BROW_STEP)
			var top: float = CANOPY_TOP + 1.5
			var rows: int = ceili((top - BROW_FOOT) / BROW_STEP) + 1
			var lattice: Array[Vector3] = []
			var tones: Array[Color] = []
			for row: int in range(rows + 1):
				for column: int in range(columns + 1):
					var along: float = -half + half * 2.0 * float(column) / float(columns)
					var on: Vector2 = middle + tangent * along
					# Its foot: ragged, and coming down at the ends, past the side, into the floor's dark.
					var end: float = smoothstep(half - BROW_PAST - 0.5, half, absf(along))
					var foot: float = BROW_FOOT + BROW_FOOT_WANDER * noise.get_noise_2d(on.x * 4.0 + 5.0, on.y * 4.0) \
						- end * (BROW_FOOT + 0.5)
					var share: float = float(row) / float(rows)
					var height: float = lerpf(foot, top, share * share)
					var lean: float = lerpf(-BROW_OUT, BROW_BACK, smoothstep(0.0, 1.0, share))
					var rough: float = BROW_ROUGH * noise.get_noise_2d(on.x * 5.0 - 61.0 + on.y * 2.0, height * 5.0)
					var at: Vector2 = on + normal * (lean + rough)
					lattice.append(Vector3(at.x, floor_y + height, at.y))
					var tone: Color = ROCK_COLOUR * (0.62 + 0.12 * noise.get_noise_2d(on.x * 7.0 + on.y, height * 7.0))
					tone = tone.lerp(RoomCeiling.UNSEEN_DARK, smoothstep(foot + 0.6, foot + 4.5, height))
					tone.a = 1.0
					tones.append(tone)
			var inward := Vector3(-normal.x, 0.35, -normal.y).normalized()
			for row: int in range(rows):
				for column: int in range(columns):
					var a: int = row * (columns + 1) + column
					var quad: Array[int] = [a, a + 1, a + columns + 2, a + columns + 1]
					for k: int in [0, 1, 2, 0, 2, 3]:
						points.append(lattice[quad[k]])
						normals.append(inward)
						colours.append(tones[quad[k]])
	return {"points": points, "normals": normals, "colours": colours, "sides": drawn}

## The one dark over a place whose ceiling is out of sight: a sheet CANOPY_TOP over the floor across the place, coming
## down past the reach to CANOPY_UNDER under the floor, into the surround's rock, so that nothing past it is seen from
## inside (the instance's sky, the surround's far rings). Arrays (vertices); its colour is its material's, black.
static func canopy_of(plan: Dictionary, group: Array[Dictionary], noise: FastNoiseLite) -> Dictionary:
	var reach: float = plan["reach"]
	var floor_y: float = 0.0
	var bounds: Rect2 = group[0]["rect"]
	for member: Dictionary in group:
		bounds = bounds.merge(member["rect"])
		floor_y += float(member["floor"])
	floor_y /= float(group.size())
	var fall_from: float = reach * 0.5
	var fall_to: float = reach * (1.0 + WANDER) + InstanceSurround.FACE + 14.0
	bounds = bounds.grow(fall_to + CANOPY_STEP)
	var start := Vector2(floorf(bounds.position.x / CANOPY_STEP) * CANOPY_STEP, floorf(bounds.position.y / CANOPY_STEP) * CANOPY_STEP)
	var columns: int = ceili((bounds.end.x - start.x) / CANOPY_STEP)
	var rows: int = ceili((bounds.end.y - start.y) / CANOPY_STEP)
	var heights := PackedFloat32Array()
	heights.resize((columns + 1) * (rows + 1))
	for j: int in range(rows + 1):
		for i: int in range(columns + 1):
			var at: Vector2 = start + Vector2(i, j) * CANOPY_STEP
			heights[j * (columns + 1) + i] = canopy_height(group, noise, at, floor_y, fall_from, fall_to)
	var points := PackedVector3Array()
	for j: int in range(rows):
		for i: int in range(columns):
			var a: int = j * (columns + 1) + i
			var corners: Array[int] = [a, a + 1, a + columns + 2, a + columns + 1]
			var spots: Array[Vector3] = []
			for index: int in corners:
				var spot: Vector2 = start + Vector2(index % (columns + 1), index / (columns + 1)) * CANOPY_STEP
				spots.append(Vector3(spot.x, heights[index], spot.y))
			for tri: Array in [[0, 2, 1], [0, 3, 2]]:
				for k: int in tri:
					points.append(spots[k])
	return {"points": points}

# --- Taking up, the main thread's ---------------------------------------------------------------------------------

## Takes up a place's envelope made on a worker: its apron, track, batches, recesses, mist, canopy and glow.
func take(result_made: Variant, place: String, plan: Dictionary) -> void:
	if not result_made is Dictionary or not plans.has(place):
		return
	var result: Dictionary = result_made
	made[place] = result
	var holder := Node3D.new()
	holder.name = "Place_" + place.validate_node_name()
	holder.set_meta("evidence", "the envelope of %s (data/overlays/places_envelopes.json): rooms %s" % [plan["place"],
		(plan["group"] as Array).map(func(member: Dictionary) -> String: return str(member["id"]))])
	add_child(holder)
	var under: bool = bool(plan["under"])
	var points: PackedVector3Array = result["points"]
	if not points.is_empty():
		var apron: MeshInstance3D = mesh_node("Apron", points, result["normals"], result["colours"],
			MaterialLibrary.standard(Color.WHITE, 1.0, MaterialLibrary.VERTEX_COLOURS), under)
		holder.add_child(apron)
		aprons[place] = apron
	var track: Dictionary = result.get("track", {})
	if not (track.get("points", PackedVector3Array()) as PackedVector3Array).is_empty():
		var ups := PackedVector3Array()
		ups.resize((track["points"] as PackedVector3Array).size())
		ups.fill(Vector3.UP)
		var trodden: MeshInstance3D = mesh_node("Track", track["points"], ups, track["colours"],
			MaterialLibrary.standard(Color.WHITE, 1.0, MaterialLibrary.VERTEX_COLOURS | MaterialLibrary.ALPHA), under)
		holder.add_child(trodden)
		tracks[place] = trodden
	var backs: PackedVector3Array = result.get("backs", PackedVector3Array())
	if not backs.is_empty():
		# The rim of each fan (back_of(): its foot, then two points of its outline): 0 at the foot, 1 on the outline (OpeningDark.fan()).
		var dark := PackedColorArray()
		for i: int in range(backs.size()):
			dark.append(Color.BLACK if i % 3 == 0 else Color.WHITE)
		var ups := PackedVector3Array()
		ups.resize(backs.size())
		ups.fill(Vector3.UP)
		holder.add_child(mesh_node("RecessBacks", backs, ups, dark,
			OpeningDark.fan(), under))
	var batches: Array = []
	var pieces: Dictionary = result["pieces"]
	for batch: String in ["rock", "rubble", "pillar", "grown"]:
		var placed: Array = pieces.get(batch, [])
		if placed.is_empty():
			continue
		var node: MultiMeshInstance3D = batch_of(batch, placed, under)
		holder.add_child(node)
		batches.append(node)
	dressings[place] = batches
	var mist: Dictionary = result.get("mist", {})
	if not (mist.get("points", PackedVector3Array()) as PackedVector3Array).is_empty():
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = mist["points"]
		arrays[Mesh.ARRAY_TEX_UV] = mist["uvs"]
		arrays[Mesh.ARRAY_COLOR] = mist["colours"]
		arrays[Mesh.ARRAY_INDEX] = mist["indices"]
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var veils := MeshInstance3D.new()
		veils.name = "Mist"
		veils.mesh = mesh
		veils.material_override = PlaceEnvelopeShell.hot_material(self) if PlaceEnvelopeShell.hot(plan) else mist_material()
		veils.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		veils.set_meta("sides", mist["sides"])
		holder.add_child(veils)
		mists[place] = veils
	var canopy: Dictionary = result.get("canopy", {})
	if not (canopy.get("points", PackedVector3Array()) as PackedVector3Array).is_empty():
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = canopy["points"]
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var dark := MeshInstance3D.new()
		dark.name = "Canopy"
		dark.mesh = mesh
		dark.material_override = canopy_material()
		dark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var window: MapWindow = attached
		dark.visible = window != null and window.ceilings_shown()
		holder.add_child(dark)
		canopies[place] = dark
	var brow: Dictionary = result.get("brows", {})
	if not (brow.get("points", PackedVector3Array()) as PackedVector3Array).is_empty():
		var rock: MeshInstance3D = mesh_node("Brows", brow["points"], brow["normals"], brow["colours"],
			MaterialLibrary.standard(Color.WHITE, 1.0, MaterialLibrary.VERTEX_COLOURS | MaterialLibrary.CULL_OFF), under)
		rock.set_meta("sides", brow["sides"])
		var shown_by: MapWindow = attached
		rock.visible = shown_by != null and shown_by.ceilings_shown()
		holder.add_child(rock)
		brows[place] = rock
	var glow: Dictionary = plan["glow"]
	if not glow.is_empty():
		var light: OmniLight3D = PlaceEnvelopeShell.lit(glow_of(glow, float(plan["reach"])), glow)
		holder.add_child(light)
		glows[place] = light
		MapLighting.lamp_built()

## A mesh of triangles in its vertices' colours.
static func mesh_node(label: String, points: PackedVector3Array, normals: PackedVector3Array, colours: PackedColorArray,
		material: Material, under: bool) -> MeshInstance3D:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colours
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = mesh
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if under:
		node.layers = RenderLayers.ROCK_LAYER
	return node

## The mist's material: maze_mist.gd's shader (drifting, unshaded, out of the fog), its defaults the place's colour and
## strength, thinner near the camera as the place mist is; shared through MaterialLibrary.shaded(), so its look is all
## in the shader's code.
func mist_material() -> Material:
	if _mist_shader == null:
		_mist_shader = Shader.new()
		_mist_shader.code = MazeMistScript.SHADER \
			.replace("uniform vec4 colour : source_color = vec4(0.83, 0.86, 0.87, 1.0);",
				"uniform vec4 colour : source_color = vec4(%.3f, %.3f, %.3f, 1.0);" % [MIST_COLOUR.r, MIST_COLOUR.g, MIST_COLOUR.b]) \
			.replace("uniform float opacity = 0.5;", "uniform float opacity = %.3f;" % MIST_OPACITY) \
			.replace("uniform float overlap = 0.19;", "uniform float overlap = %.3f;" % (MazeMistScript.OVERLAP / Grid.SIZE)) \
			.replace("uniform float near_from = 0.0;", "uniform float near_from = %.3f;" % MazeMistScript.NEAR_FROM) \
			.replace("uniform float near_to = 0.0;", "uniform float near_to = %.3f;" % MazeMistScript.NEAR_TO) \
			.replace("uniform float near_least = 1.0;", "uniform float near_least = %.3f;" % MazeMistScript.NEAR_LEAST)
	return MaterialLibrary.shaded(_mist_shader)

## The canopy's material: envelope_dark.gdshader, black, unshaded, both faces, out of the fog.
static func canopy_material() -> Material:
	return MaterialLibrary.shaded(DarkShader)

## One batch of dressing: its pieces' places and colours, in one MultiMesh, left out far from the camera.
static func batch_of(batch: String, placed: Array, under: bool) -> MultiMeshInstance3D:
	var mesh: Mesh = null
	match batch:
		"rock":
			mesh = NatureKit.mesh(ROCK_PIECE)
		"rubble":
			mesh = CaveKit.mesh("rubble", CaveKit.DEFAULT_FAMILY)
		_:
			mesh = CaveFormations.or_stand_in(batch)
	if mesh == null:
		# Without the packs (a bare checkout): a plain stand-in of the same rough size.
		if batch in ["pillar", "grown"]:
			var spike := ShapeLibrary.make_prism(Vector3(1.4, 3.0, 1.4))
			mesh = spike
		else:
			var lump := ShapeLibrary.make_box(Vector3(1.2, 0.8, 1.0))
			mesh = lump
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = mesh
	multimesh.instance_count = placed.size()
	for index: int in range(placed.size()):
		multimesh.set_instance_transform(index, placed[index][0])
		multimesh.set_instance_color(index, placed[index][1])
	var node := MultiMeshInstance3D.new()
	node.name = "Dressing_" + batch
	node.multimesh = multimesh
	node.material_override = MaterialLibrary.standard(Color.WHITE, 1.0, MaterialLibrary.VERTEX_COLOURS)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = DRESSING_EYE_FAR
	node.visibility_range_end_margin = 16.0
	if under:
		node.layers = RenderLayers.ROCK_LAYER
	return node

## The place's one light: its glow, over its room's floor where the entry puts it, out until MapLighting gives it its
## share (a room lamp's way, LavaPool's glow).
static func glow_of(glow: Dictionary, reach: float) -> OmniLight3D:
	var rect: Rect2 = glow["rect"]
	var at: Vector2 = rect.get_center()
	var toward: String = str(glow.get("at", "middle"))
	if toward != "middle" and toward != "below":
		var way := Vector2.ZERO
		way.x = 1.0 if toward.contains("east") else (-1.0 if toward.contains("west") else 0.0)
		way.y = -1.0 if toward.contains("north") else (1.0 if toward.contains("south") else 0.0)
		at += way * rect.size * 0.35
	var light := OmniLight3D.new()
	light.name = GLOW_NAME
	light.position = Vector3(at.x, float(glow["floor"]) + (0.4 if toward == "below" else GLOW_HEIGHT), at.y)
	light.light_color = Color(str(glow["color"]))
	light.omni_range = maxf(rect.size.x, rect.size.y) * 0.5 + reach + GLOW_PAST
	light.omni_attenuation = 1.1
	light.light_specular = 0.0
	light.shadow_enabled = false
	light.light_energy = 0.0
	light.visible = false
	light.set_meta("energy", GLOW_ENERGY * float(glow.get("strength", 1.0)))
	light.set_meta("evidence", "the envelope's glow of room %s" % glow["room"])
	light.add_to_group(RenderLayers.LAMP_GROUP)
	return light

## How many dressing pieces stand, all places together.
func piece_count() -> int:
	var count: int = 0
	for place: String in dressings:
		for node: Variant in dressings[place]:
			count += (node as MultiMeshInstance3D).multimesh.instance_count
	return count
