extends WindowHook

const PlaceRime = preload("res://src/runtime/world/place_rime.gd")

# What lies on a room's ground, as its words say (TODO Y.12; archive: readings-proposals/ambience.md (git tag docs-archive-2026-10-21)): the `ground_cover`
# {kind, amount} of data/overlays/readings_ground.json (tools/readings_ground.py, from the readings' quoted rows).
#
# The kinds are the readers' own words (snow, fallen_leaves, mud, puddles, "moss_on_boulders", "rocks_washed_ashore"
# ...); the tool sorts each into one of a few drawn FAMILIES and writes it as the entry's `family` (ARCH.26: the words
# are data/vocab/ground_families.json, read by tools/readings_ground.py alone); a kind on a wall, a cage or a trunk, or
# a mark (tracks, ruts, cobwebs, scratches), has none and is not drawn. This reads `family` only. Two looks:
#   - patches: soft flat blobs lying on the drawn ground, tilted with it, their rims fading to nothing and wandering
#     (no straight line): snow, frost, puddles, mud, slime, ash, earth, dust, blood, moss, filth;
#   - bits: small things strewn over it: fallen leaves and needles, stones and rubble, bones, twigs, dry grass.
# Strewn by a hash of the room and the piece (stable, no randomness at run time) over a round area a little past the
# room's middle, never in rows nor in the square of its cell, and each piece stands on the ground found under it
# (GroundField.surface(), asked near the room's floor; the room's floor where none is found). The amount scales it, on the one
# amount scale (PiecePlacer.of_ground(), FEAT.306 step 2b): "thin" half, "patches" fewer, "deep" more. The colours are muted, earthy; nothing glows.
#
# The cost (an Intel iGPU): one MultiMesh per family for the whole window, so a dozen draws at most; built only for
# the window's rooms nearest the player (MOST_ROOMS within REACH, both by the Graphics dialog's small-prop detail,
# GraphicsSettings.live_prop_detail()), again only when they change (stale(), as the waterfalls), and a room's pieces
# measured once while the layout stands (_pieces). No shadows. Hidden in the whole-map view with the rooms
# (MapWindow.details_shown). Discovery mode: nothing for a room not entered. No cover in a room of water.
#
# No class_name: MapWindow preloads it, as it does the maze mist.

## The drawn families: "look" patch or bit, the colours (one picked per piece by its hash), the size range in units at
## full size, how many to a room at the normal amount, and for a patch its material's roughness and opacity.
const FAMILIES: Dictionary = {
	"snow": {"look": "patch", "colours": [Color(0.84, 0.85, 0.86), Color(0.80, 0.82, 0.84)], "size": [1.6, 3.2], "count": 9, "rough": 0.9, "alpha": 0.33},
	"frost": {"look": "rime", "colours": [Color(0.76, 0.80, 0.83), Color(0.72, 0.77, 0.80)], "size": [2.2, 4.2], "count": 7},
	"puddle": {"look": "patch", "colours": [Color(0.24, 0.27, 0.29), Color(0.28, 0.30, 0.31)], "size": [0.9, 2.0], "count": 5, "rough": 0.12, "alpha": 0.75},
	"mud": {"look": "patch", "colours": [Color(0.27, 0.22, 0.17), Color(0.31, 0.25, 0.19)], "size": [1.2, 2.6], "count": 7, "rough": 0.6, "alpha": 0.85},
	"slime": {"look": "patch", "colours": [Color(0.29, 0.31, 0.24), Color(0.25, 0.27, 0.22)], "size": [0.7, 1.6], "count": 5, "rough": 0.3, "alpha": 0.7},
	"ash": {"look": "patch", "colours": [Color(0.21, 0.20, 0.19), Color(0.26, 0.25, 0.24)], "size": [1.2, 2.6], "count": 7, "rough": 1.0, "alpha": 0.55},
	"earth": {"look": "patch", "colours": [Color(0.41, 0.33, 0.25), Color(0.36, 0.29, 0.22)], "size": [1.2, 2.6], "count": 6, "rough": 1.0, "alpha": 0.75},
	"dust": {"look": "patch", "colours": [Color(0.62, 0.57, 0.48), Color(0.57, 0.53, 0.45)], "size": [1.2, 2.6], "count": 6, "rough": 1.0, "alpha": 0.55},
	"blood": {"look": "patch", "colours": [Color(0.29, 0.12, 0.10), Color(0.24, 0.11, 0.09)], "size": [0.4, 1.0], "count": 4, "rough": 0.5, "alpha": 0.8},
	"moss": {"look": "patch", "colours": [Color(0.29, 0.34, 0.21), Color(0.33, 0.37, 0.24)], "size": [0.9, 2.0], "count": 7, "rough": 1.0, "alpha": 0.8},
	"filth": {"look": "patch", "colours": [Color(0.30, 0.26, 0.20), Color(0.27, 0.24, 0.20)], "size": [0.6, 1.4], "count": 5, "rough": 0.8, "alpha": 0.8},
	"leaves": {"look": "bit", "shape": "leaf", "colours": [Color(0.45, 0.31, 0.16), Color(0.53, 0.39, 0.19), Color(0.38, 0.28, 0.18), Color(0.48, 0.36, 0.22), Color(0.40, 0.36, 0.20)], "size": [0.22, 0.34], "count": 40},
	"stones": {"look": "bit", "shape": "stone", "colours": [Color(0.42, 0.41, 0.38), Color(0.49, 0.47, 0.43), Color(0.35, 0.34, 0.32)], "size": [0.18, 0.55], "count": 18},
	"bones": {"look": "bit", "shape": "stick", "colours": [Color(0.74, 0.71, 0.62), Color(0.66, 0.63, 0.55)], "size": [0.3, 0.6], "count": 8},
	"twigs": {"look": "bit", "shape": "stick", "colours": [Color(0.32, 0.25, 0.17), Color(0.38, 0.30, 0.21)], "size": [0.5, 1.1], "count": 14},
	"grass": {"look": "bit", "shape": "blade", "colours": [Color(0.58, 0.52, 0.34), Color(0.52, 0.47, 0.31)], "size": [0.4, 0.7], "count": 36},
}
## How far from a room's middle its pieces lie, as a share of its half width: a round area a little past the sides'
## middles and short of the corners, so the cover's outline is neither the cell's square nor a straight line.
const SPREAD: float = 1.05
## How far from a room's floor the ground found under a piece may be and still be its ground (a bank, a slope);
## further, the piece is left out (a cliff's foot, another storey).
const FLOOR_REACH: float = 1.6
## By the Graphics dialog's small-prop detail: the most rooms covered, how far from the player, and a share of the
## pieces. "near" is the Laptop preset's.
const DETAIL: Dictionary = {
	"near": {"rooms": 20, "reach": 70.0, "share": 0.6},
	"normal": {"rooms": 36, "reach": 110.0, "share": 1.0},
	"far": {"rooms": 60, "reach": 160.0, "share": 1.0},
}
## The most pieces of a family in the window, whatever the rooms (the iGPU's cap).
const MOST_PER_FAMILY: int = 1500
const RIME_USEC: int = 4000
const RIME_SPILL: float = 4.0
const RIME_ON_ICE: float = 0.55

var shown: bool = true
## A detail word of DETAIL's to use in place of the Graphics dialog's (tests); "" reads the dialog's.
var detail: String = ""
## The family drawn, its MultiMeshInstance3D, by family.
var layers: Dictionary[String, MultiMeshInstance3D] = {}
## The rooms the last build covered, nearest first, and why the window's others with an entry got none, by room id.
var covered: Array[String] = []
var skipped: Dictionary[String, String] = {}
var build_count: int = 0
var rime: MeshInstance3D

var _drapes: Dictionary[String, PlaceRime] = {}
var _rimed: Dictionary[String, Array] = {}
var _rime_drawn: Array[String] = []
var _rime_pending: bool = false
var _lacked: Dictionary[String, Array] = {}
var _outdated: Dictionary[String, bool] = {}
var _seen := WindowSeen.new()
var _detail_seen: String = ""
var _desired_seen: Array[String] = []
var _cover_rooms: Array[String] = []
var _built: int = -1
## Every room's drawable cover, read once for the map and overlay: {"family", "amount", "kind"} by id.
var _entries: Dictionary[String, Dictionary] = {}
## A room's pieces as measured while the layout stands: by id, an Array of [family, Transform3D, Color].
var _pieces: Dictionary[String, Array] = {}

func _init() -> void:
	name = "PlaceCover"

func _process(_delta: float) -> void:
	FrameBudget.begin(&"place_cover")
	process_frame_work()
	FrameBudget.end()

func process_frame_work() -> void:
	var window: MapWindow = attached
	if window == null or window.catalogue == null:
		return
	drop_outdated_rime(window)
	if stale(window):
		rebuild()
	elif _rime_pending:
		lay_rime()
	visible = shown and window.details_shown

static func entries_of(map: MapCatalogue, overlay: MapOverlay) -> Dictionary[String, Dictionary]:
	var found: Dictionary[String, Dictionary] = {}
	if map == null or overlay == null:
		return found
	var rooms: Dictionary = overlay.rooms()
	for id: Variant in rooms:
		var entry: Variant = rooms[id]
		if not entry is Dictionary or not (entry as Dictionary).get("ground_cover") is Dictionary:
			continue
		var key: String = str(id)
		if not map.room_table.has(key) or Vocab.has_terrain("water_and_under", BakedRooms.water_terrain(map, key, "FIELD")):
			continue
		var cover: Dictionary = (entry as Dictionary)["ground_cover"]
		var family: String = str(cover.get("family", ""))
		if FAMILIES.has(family):
			found[key] = {"family": family, "amount": str(cover.get("amount", "")), "kind": str(cover.get("kind", ""))}
	return found

## The detail in force: the test's, or the Graphics dialog's small-prop detail.
func detail_now() -> Dictionary:
	var word: String = detail if DETAIL.has(detail) else GraphicsSettings.live_prop_detail()
	return DETAIL.get(word, DETAIL["normal"])

func stale(window: MapWindow) -> bool:
	if _seen.differs(window):
		return true
	if var_to_str(detail_now()) != _detail_seen:
		return true
	if not is_same(window.desired, _desired_seen):
		_desired_seen = window.desired
		if cover_rooms_of(window.desired) != _cover_rooms:
			return true
	return built_count(window) != _built

func cover_rooms_of(desired: Array[String]) -> Array[String]:
	var found: Array[String] = []
	for id: String in desired:
		if _entries.has(id):
			found.append(id)
	return found

func built_count(window: MapWindow) -> int:
	var count: int = 0
	for id: String in _cover_rooms:
		if window.views.has(id):
			count += 1
	return count

func rebuild() -> void:
	var window: MapWindow = attached
	if window == null or window.catalogue == null:
		return
	var probe_a: int = Time.get_ticks_usec()
	WorldRows.probe_main_wait = 0
	WorldRows.probe_main_rows = 0
	if not is_same(window.catalogue, _seen.catalogue) or not is_same(window.overlay, _seen.overlay):
		_entries = entries_of(window.catalogue, window.overlay)
		forget_pieces()
	var probe_b: int = Time.get_ticks_usec()
	var probe_w: int = WorldRows.probe_main_wait
	var probe_n: int = WorldRows.probe_main_rows
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(window.catalogue)
	if window.catalogue.layout.version != _seen.version or window.active_frame != _seen.frame or window.origin != _seen.origin:
		forget_pieces()
	var wanted: Dictionary = detail_now()
	if var_to_str(wanted) != _detail_seen:
		forget_pieces()
	_seen.take(window)
	_detail_seen = var_to_str(wanted)
	_desired_seen = window.desired
	_cover_rooms = cover_rooms_of(window.desired)
	covered.clear()
	skipped.clear()
	var here: Vector3 = window.center(window.current) if window.catalogue.room_table.has(window.current) else Vector3.ZERO
	var near: Array[String] = []
	for id: String in _cover_rooms:
		if not policy.mapped(id):
			skipped[id] = "not entered"
		elif not window.views.has(id):
			skipped[id] = "not built in detail"
		elif window.center(id).distance_to(here) > float(wanted["reach"]):
			skipped[id] = "past the reach"
		else:
			near.append(id)
	near.sort_custom(func(a: String, b: String) -> bool:
		return window.center(a).distance_squared_to(here) < window.center(b).distance_squared_to(here))
	var probe_c: int = Time.get_ticks_usec()
	var field := FigureWalk.over_rooms(window)
	var probe_d: int = Time.get_ticks_usec()
	var by_family: Dictionary[String, Array] = {}
	for k: int in range(near.size()):
		var id: String = near[k]
		if k >= int(wanted["rooms"]):
			skipped[id] = "past the most rooms covered"
			continue
		if not _pieces.has(id):
			_pieces[id] = pieces_of(window, field, id, _entries[id], float(wanted["share"]))
		covered.append(id)
		for piece: Array in _pieces[id]:
			var family: String = piece[0]
			if not by_family.has(family):
				by_family[family] = []
			if by_family[family].size() < MOST_PER_FAMILY:
				by_family[family].append(piece)
	var probe_e: int = Time.get_ticks_usec()
	draw(by_family)
	if Time.get_ticks_usec() - probe_a > 50000:
		print("COVER at_us=%d entries_us=%d (lock_us=%d rows=%d) rooms_us=%d field_us=%d pieces_us=%d draw_us=%d near=%d lock_us=%d rows=%d" % [probe_a, probe_b - probe_a, probe_w, probe_n,
			probe_c - probe_b, probe_d - probe_c, probe_e - probe_d, Time.get_ticks_usec() - probe_e, near.size(), WorldRows.probe_main_wait, WorldRows.probe_main_rows])
	_rime_pending = true
	_built = built_count(window)
	build_count += 1

func forget_pieces() -> void:
	_pieces.clear()
	_drapes.clear()
	_rimed.clear()
	_lacked.clear()
	_outdated.clear()
	_rime_drawn = [""]
	if rime != null:
		rime.visible = false

func lay_rime() -> void:
	var window: MapWindow = attached
	if window == null or window.catalogue == null:
		return
	var field: GroundField = null
	var until: int = Time.get_ticks_usec() + mini(RIME_USEC, FrameBudget.left_now(&"place_cover"))
	var done: Array[String] = []
	var rooms: Array[Array] = []
	var stepped: bool = false
	var waiting: bool = false
	for id: String in covered:
		if str(FAMILIES[_entries[id]["family"]]["look"]) != "rime":
			continue
		if not stepped and (not _rimed.has(id) or _outdated.has(id)):
			if not _drapes.has(id):
				var reached: Array[String] = reached_by(window, id)
				if reached.any(func(other: String) -> bool: return window.coming(other)):
					waiting = true
				else:
					var on_ice: bool = str(_entries[id]["kind"]).split("_").has("ice")
					_lacked[id] = reached.filter(func(other: String) -> bool: return not window.standing(other))
					_drapes[id] = PlaceRime.new(_pieces[id], RIME_ON_ICE if on_ice else 1.0)
					stepped = true
			elif not _drapes[id].read_whole():
				if field == null:
					field = FigureWalk.over_rooms(window)
				var ground := func(x: float, z: float, near_y: float) -> float:
					return ground_at(window, field, Vector3(x, near_y, z), near_y)
				_drapes[id].read(ground, until)
				stepped = true
			else:
				_rimed[id] = _drapes[id].arrays(SurfaceRank.offset(SurfaceRank.Layer.COVER) * window.drawn_scale(id))
				_drapes.erase(id)
				_outdated.erase(id)
				_rime_drawn = [""]
				stepped = true
		if _rimed.has(id):
			done.append(id)
			rooms.append(_rimed[id])
	_rime_pending = stepped or waiting
	if done != _rime_drawn:
		_rime_drawn = done
		draw_rime(rooms)

func reached_by(window: MapWindow, id: String) -> Array[String]:
	var layout: MapLayout = window.catalogue.layout
	var dims: Vector2 = layout.dims_of(id)
	var radius: float = maxf(dims.x, dims.y) * 0.5 + RIME_SPILL / Grid.SIZE
	var found: Array[String] = []
	for level: int in window.levels_drawn(id):
		found.append_array(RectIndex.near_point(layout, layout.centre_of(id), radius, window.active_frame, level))
	found.erase(id)
	return found

func drop_outdated_rime(window: MapWindow) -> void:
	for id: String in _lacked.keys():
		if _lacked[id].any(func(other: String) -> bool: return window.standing(other)):
			_lacked.erase(id)
			_drapes.erase(id)
			_outdated[id] = true
			_rime_pending = true

func draw_rime(rooms: Array[Array]) -> void:
	if rime == null:
		if rooms.is_empty():
			return
		rime = PlaceRime.instance()
		add_child(rime)
	rime.mesh = PlaceRime.mesh_of(rooms)
	rime.visible = rime.mesh.get_surface_count() > 0

## A whole number hash of a room, a piece and a salt, 0 to 1 (no sine hash).
static func hashed(id: String, piece: int, salt: int) -> float:
	return ValueHash.cell(id.hash(), piece, salt)

## A room's pieces: [family, transform in the window's space, colour], strewn over its round area by hashed() and
## stood on the ground found under each.
func pieces_of(window: MapWindow, field: GroundField, id: String, entry: Dictionary, share: float) -> Array:
	var family: String = entry["family"]
	var spec: Dictionary = FAMILIES[family]
	var amount: Array = PiecePlacer.of_ground(str(entry.get("amount", "")))   # the count's and size's factors (one amount scale)
	var count: int = maxi(1, int(roundf(float(spec["count"]) * float(amount[0]) * share)))
	var placed: Transform3D = window.placement(id)
	var scale: float = window.drawn_scale(id)
	var view: MapRoomView = window.views.get(id)
	var floor_y: float = window.to_local(Vector3(0.0, view.global_position.y + FigureWalk.offset_of(view), 0.0)).y \
		if view != null else placed.origin.y
	var colours: Array = spec["colours"]
	var size: Array = spec["size"]
	var patch: bool = spec["look"] == "patch"
	var found: Array = []
	var half: float = Grid.SIZE * 0.5
	for n: int in range(count):
		# Area-even over a disc (the square root), a golden-angle turn with a hashed wobble: no rows, no square.
		var radius: float = sqrt((float(n) + hashed(id, n, 1)) / float(count)) * half * SPREAD
		var angle: float = float(n) * 2.39996 + hashed(id, n, 2) * 1.2
		var local := Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)
		if maxf(absf(local.x), absf(local.z)) > half * 0.97:
			local *= half * 0.97 / maxf(absf(local.x), absf(local.z))
		var at: Vector3 = placed * local
		var ground: float = ground_at(window, field, at, floor_y)
		if is_nan(ground):
			continue
		var across: float = lerpf(float(size[0]), float(size[1]), hashed(id, n, 3)) * float(amount[1]) * scale
		var turn: float = hashed(id, n, 4) * TAU
		var up := Vector3.UP
		if patch:
			# Tilted with the ground under it: two more readings, a little east and north.
			var step: float = maxf(across * 0.5, 0.4)
			var east: float = ground_at(window, field, at + Vector3(step, 0.0, 0.0), ground)
			var north: float = ground_at(window, field, at + Vector3(0.0, 0.0, -step), ground)
			if not is_nan(east) and not is_nan(north):
				up = Vector3(-(east - ground) / step, 1.0, (north - ground) / step).normalized()
		var basis := Basis(Vector3.UP, turn)
		if up != Vector3.UP:
			var axis: Vector3 = Vector3.UP.cross(up)
			if axis.length() > 0.0001:
				basis = Basis(axis.normalized(), Vector3.UP.angle_to(up)) * basis
		var stretch: float = lerpf(0.7, 1.3, hashed(id, n, 5))
		var colour: Color = colours[int(hashed(id, n, 6) * colours.size()) % colours.size()]
		var lift: float = SurfaceRank.offset(SurfaceRank.Layer.COVER) * scale
		if spec["look"] == "rime":
			basis = basis.scaled_local(Vector3(across * stretch, 1.0, across / stretch))
		elif patch:
			basis = basis.scaled_local(Vector3(across * stretch, 1.0, across / stretch))
			colour.a = float(spec["alpha"]) * lerpf(0.75, 1.0, hashed(id, n, 7))
			lift += 0.004 * n
		else:
			match str(spec["shape"]):
				"stone":
					basis = basis.scaled_local(Vector3(across * stretch, across * 0.55, across / stretch))
					lift = -across * 0.15
				"stick":
					basis = Basis(Vector3.UP, turn).scaled_local(Vector3(across, across * 0.09, across * 0.09))
					lift = across * 0.03
				_:
					basis = basis.scaled_local(Vector3(across, 1.0, across * (0.5 if spec["shape"] == "leaf" else 0.15)))
		found.append([family, Transform3D(basis, Vector3(at.x, ground + lift, at.z)), colour])
	return found

## The drawn ground at a point of the window, asked near `near_y` (a room's floor): NAN where what is found there is
## further than FLOOR_REACH from it; `near_y` itself where nothing is found (a room not yet shaped).
func ground_at(window: MapWindow, field: GroundField, at: Vector3, near_y: float) -> float:
	var world: Vector3 = window.to_global(Vector3(at.x, near_y, at.z))
	var found: Dictionary = field.surface(world.x, world.z, world.y, false)
	var y: float = float(found.get("ground_y", NAN))
	if is_nan(y):
		return near_y
	var local: float = window.to_local(Vector3(world.x, y, world.z)).y
	return local if absf(local - near_y) <= FLOOR_REACH else NAN

## One MultiMesh per family, its pieces as `by_family` holds them; a family with none hidden.
func draw(by_family: Dictionary[String, Array]) -> void:
	for family: String in FAMILIES:
		if str(FAMILIES[family]["look"]) == "rime":
			continue
		var pieces: Array = by_family.get(family, [])
		var layer: MultiMeshInstance3D = layers.get(family)
		if pieces.is_empty():
			if layer != null:
				layer.multimesh.instance_count = 0
				layer.visible = false
			continue
		if layer == null:
			layer = make_layer(family)
			layers[family] = layer
		var multi: MultiMesh = layer.multimesh
		multi.instance_count = 0
		multi.instance_count = pieces.size()
		for k: int in range(pieces.size()):
			multi.set_instance_transform(k, pieces[k][1])
			multi.set_instance_color(k, pieces[k][2])
		layer.visible = true

func make_layer(family: String) -> MultiMeshInstance3D:
	var layer: MultiMeshInstance3D = layer_of(family)
	add_child(layer)
	return layer

static func warm_drawn() -> Array[Dictionary]:
	var drawn: Array[Dictionary] = []
	for family: String in FAMILIES:
		if str(FAMILIES[family]["look"]) != "rime":
			drawn.append({"piece": layer_of(family)})
			continue
		var sample: MeshInstance3D = PlaceRime.instance()
		sample.mesh = mesh_of(PackedVector3Array([Vector3.ZERO, Vector3.RIGHT, Vector3.BACK]),
			PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP]),
			PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE]), PackedInt32Array([0, 1, 2]))
		drawn.append({"piece": sample})
	return drawn

static func layer_of(family: String) -> MultiMeshInstance3D:
	var spec: Dictionary = FAMILIES[family]
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	var layer: MultiMeshInstance3D = DrawReach.batch(multi, 1.0)
	layer.name = family.capitalize().replace(" ", "")
	DrawReach.none(layer)
	layer.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	if spec["look"] == "patch":
		multi.mesh = patch_mesh()
		layer.material_override = MaterialLibrary.standard(Color.WHITE, float(spec["rough"]),
			MaterialLibrary.ALPHA | MaterialLibrary.VERTEX_COLOURS)
	else:
		multi.mesh = bit_mesh(str(spec["shape"]))
		layer.material_override = MaterialLibrary.standard(Color.WHITE, 0.95,
			MaterialLibrary.VERTEX_COLOURS | MaterialLibrary.CULL_OFF)
	return layer

## A unit blob (about 1 across) whose rim wanders and fades to nothing: a whole middle, a ring at 0.8, the rim at 0.
static func patch_mesh() -> ArrayMesh:
	const RIM: int = 14
	var points := PackedVector3Array([Vector3.ZERO])
	var colours := PackedColorArray([Color(1, 1, 1, 1)])
	for ring: int in range(2):
		for k: int in range(RIM):
			var angle: float = TAU * float(k) / RIM
			var wander: float = 0.78 + 0.22 * hashed("patch", k, ring + 11) + 0.08 * sin(angle * 3.0)
			var radius: float = (0.3 if ring == 0 else 0.5) * wander
			points.append(Vector3(cos(angle) * radius, 0.0, sin(angle) * radius))
			colours.append(Color(1, 1, 1, 0.8 if ring == 0 else 0.0))
	var indices := PackedInt32Array()
	for k: int in range(RIM):
		var a: int = 1 + k
		var b: int = 1 + (k + 1) % RIM
		indices.append_array([0, a, b])
		indices.append_array([a, a + RIM, b, b, a + RIM, b + RIM])
	var normals := PackedVector3Array()
	normals.resize(points.size())
	normals.fill(Vector3.UP)
	return mesh_of(points, normals, colours, indices)

## A unit bit: a "leaf" or "blade" a flat four-pointed lozenge, a "stone" a low lump, a "stick" a thin bar along x.
static func bit_mesh(shape: String) -> Mesh:
	match shape:
		"stone":
			var lump := ShapeLibrary.make_sphere(0.5, 1.0, 6, 3)
			return lump
		"stick":
			var bar := ShapeLibrary.make_box(Vector3.ONE)
			return bar
	var points := PackedVector3Array([Vector3(-0.5, 0.0, 0.0), Vector3(0.0, 0.0, -0.5), Vector3(0.5, 0.0, 0.0),
		Vector3(0.0, 0.0, 0.5)])
	var normals := PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP])
	var colours := PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE])
	return mesh_of(points, normals, colours, PackedInt32Array([0, 1, 2, 0, 2, 3]))

static func mesh_of(points: PackedVector3Array, normals: PackedVector3Array, colours: PackedColorArray,
		indices: PackedInt32Array) -> ArrayMesh:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colours
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	GpuReadback.add_shown(mesh, Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

## How many pieces the last build laid, all families.
func piece_count() -> int:
	var count: int = 0
	for layer: MultiMeshInstance3D in layers.values():
		count += layer.multimesh.instance_count
	for id: String in _rime_drawn:
		count += (_pieces.get(id, []) as Array).size()
	return count

## The pieces the last build laid for a room.
func pieces_for(id: String) -> Array:
	return _pieces.get(id, []) if id in covered else []
