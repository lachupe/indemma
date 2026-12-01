extends WindowHook

# What moves in a room's air, as its words say (TODO Y.12; archive: readings-proposals/ambience.md (git tag docs-archive-2026-10-21)): the `particles`
# {kind} of data/overlays/readings_ground.json (tools/readings_ground.py, from the readings' quoted rows).
#
# The kinds are the readers' words, which the tool sorts into a few drawn FAMILIES and writes as the entry's `family`
# (ARCH.26; data/vocab/ground_families.json, tools/readings_ground.py; this reads `family` only): drips falling from above, spray low over water, leaves (and blossoms, seeds, feathers) drifting down,
# embers rising, motes (pollen, spores, dust, glints) hanging in the air, snow and ash falling slowly. Rain is the
# weather's, smoke waits for a source model (Y.11 left it here), and bubbles, beams of light, auras and falling rocks
# are not drawn. Each a few soft dots (FireView's spot; its spark material for the embers), small, sparse and muted,
# so that nothing hides the room at play distance.
#
# The cost (an Intel iGPU): one CPUParticles3D per room, only for the MOST nearest the player within REACH, each at most
# AMOUNT_MOST dots, both by the Graphics dialog's small-prop detail (GraphicsSettings.live_prop_detail()), cut off past
# DRAWN; built again only when the window's rooms change (stale(), as the waterfalls). Hidden in the whole-map view
# (MapWindow.details_shown). Discovery mode: nothing for a room not entered.
#
# No class_name: MapWindow preloads it, as it does the maze mist.

## The drawn families: the dots' size, colours (start and end of a dot's life, sRGB with alpha), how many to a room,
## how long a dot lives, where in the room they start (the height, a share of the room's half width), how they move
## (the velocity's direction and speed, the gravity) and whether they glow (the embers).
const FAMILIES: Dictionary = {
	"drips": {"size": 0.07, "colours": [Color(0.70, 0.75, 0.78, 0.55), Color(0.70, 0.75, 0.78, 0.0)], "amount": 10,
		"life": 0.9, "height": 3.6, "spread": 0.45, "direction": Vector3.DOWN, "speed": [0.2, 0.6], "gravity": -9.0},
	"spray": {"size": 1.0, "colours": [Color(0.74, 0.77, 0.78, 0.18), Color(0.70, 0.73, 0.74, 0.0)], "amount": 8,
		"life": 2.0, "height": 0.2, "spread": 0.5, "direction": Vector3.UP, "speed": [0.4, 1.0], "gravity": -0.6},
	"leaves": {"size": 0.16, "colours": [Color(0.53, 0.38, 0.19, 0.9), Color(0.45, 0.31, 0.16, 0.0)], "amount": 8,
		"life": 7.0, "height": 5.0, "spread": 0.55, "direction": Vector3(0.4, -1.0, 0.2), "speed": [0.2, 0.5],
		"gravity": -0.35},
	"embers": {"size": 0.08, "colours": [Color(0.78, 0.42, 0.18, 0.8), Color(0.55, 0.22, 0.10, 0.0)], "amount": 8,
		"life": 2.4, "height": 0.4, "spread": 0.25, "direction": Vector3.UP, "speed": [0.6, 1.4], "gravity": 0.3,
		"glow": true},
	"motes": {"size": 0.07, "colours": [Color(0.80, 0.78, 0.62, 0.0), Color(0.80, 0.78, 0.62, 0.0)], "amount": 12,
		"life": 6.0, "height": 1.8, "spread": 0.5, "direction": Vector3(0.3, 0.2, 0.1), "speed": [0.05, 0.2],
		"gravity": 0.0, "peak": 0.4},
	"snow": {"size": 0.12, "colours": [Color(0.86, 0.87, 0.88, 0.75), Color(0.86, 0.87, 0.88, 0.0)], "amount": 16,
		"life": 6.0, "height": 5.5, "spread": 0.6, "direction": Vector3(0.2, -1.0, 0.1), "speed": [0.3, 0.6],
		"gravity": -0.25},
	"ash": {"size": 0.12, "colours": [Color(0.38, 0.37, 0.36, 0.7), Color(0.33, 0.32, 0.31, 0.0)], "amount": 10,
		"life": 6.0, "height": 5.0, "spread": 0.55, "direction": Vector3(0.2, -1.0, 0.1), "speed": [0.2, 0.5],
		"gravity": -0.2},
}
## By the Graphics dialog's small-prop detail: the most rooms with particles, how far from the player, and a share of
## each room's dots.
const DETAIL: Dictionary = {
	"near": {"rooms": 4, "reach": 45.0, "share": 0.5},
	"normal": {"rooms": 8, "reach": 60.0, "share": 1.0},
	"far": {"rooms": 12, "reach": 80.0, "share": 1.0},
}
## The most dots of a room, whatever its family, and how far away they are still drawn, in world units.
const AMOUNT_MOST: int = 16
const DRAWN: float = 55.0

var shown: bool = true
var detail: String = ""
## The rooms the last build gave particles, nearest first, each its CPUParticles3D; why the window's others got none.
var emitters: Dictionary[String, CPUParticles3D] = {}
var skipped: Dictionary[String, String] = {}
var build_count: int = 0

var _seen := WindowSeen.new()
var _detail_seen: String = ""
var _desired_seen: Array[String] = []
var _rooms: Array[String] = []
var _built: int = -1
## Every room's drawable particles, read once for the map and overlay: {"family", "kind"} by id.
var _entries: Dictionary[String, Dictionary] = {}
var _ramps: Dictionary[String, Gradient] = {}

func _init() -> void:
	name = "PlaceParticles"

func _process(_delta: float) -> void:
	FrameBudget.begin(&"place_particles")
	process_frame_work()
	FrameBudget.end()

func process_frame_work() -> void:
	var window: MapWindow = attached
	if window == null or window.catalogue == null:
		return
	if stale(window):
		rebuild()
	visible = shown and window.details_shown

static func entries_of(map: MapCatalogue, overlay: MapOverlay) -> Dictionary[String, Dictionary]:
	var found: Dictionary[String, Dictionary] = {}
	if map == null or overlay == null:
		return found
	var rooms: Dictionary = overlay.rooms()
	for id: Variant in rooms:
		var entry: Variant = rooms[id]
		if not entry is Dictionary or not (entry as Dictionary).get("particles") is Dictionary:
			continue
		var key: String = str(id)
		if not map.rooms.has(key):
			continue
		var kind: String = str(((entry as Dictionary)["particles"] as Dictionary).get("kind", ""))
		var family: String = str(((entry as Dictionary)["particles"] as Dictionary).get("family", ""))
		if FAMILIES.has(family):
			found[key] = {"family": family, "kind": kind}
	return found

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
		if rooms_of(window.desired) != _rooms:
			return true
		# The nearest matter where more stand in the window than are drawn.
		if _rooms.size() > emitters.size():
			return true
	return built_count(window) != _built

func rooms_of(desired: Array[String]) -> Array[String]:
	var found: Array[String] = []
	for id: String in desired:
		if _entries.has(id):
			found.append(id)
	return found

func built_count(window: MapWindow) -> int:
	var count: int = 0
	for id: String in _rooms:
		if window.views.has(id):
			count += 1
	return count

func rebuild() -> void:
	var window: MapWindow = attached
	if window == null or window.catalogue == null:
		return
	var moved: bool = window.catalogue.layout.version != _seen.version or window.active_frame != _seen.frame \
		or window.origin != _seen.origin
	if not is_same(window.catalogue, _seen.catalogue) or not is_same(window.overlay, _seen.overlay):
		_entries = entries_of(window.catalogue, window.overlay)
		moved = true
	var wanted: Dictionary = detail_now()
	if var_to_str(wanted) != _detail_seen:
		moved = true
	var policy: DiscoveryPolicy = window.catalogue.discovery
	_seen.take(window)
	_detail_seen = var_to_str(wanted)
	_desired_seen = window.desired
	_rooms = rooms_of(window.desired)
	skipped.clear()
	var here: Vector3 = window.center(window.current) if window.catalogue.rooms.has(window.current) else Vector3.ZERO
	var near: Array[String] = []
	for id: String in _rooms:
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
	var keep: Dictionary[String, CPUParticles3D] = {}
	for k: int in range(near.size()):
		var id: String = near[k]
		if k >= int(wanted["rooms"]):
			skipped[id] = "past the most rooms with particles"
			continue
		var emitter: CPUParticles3D = emitters.get(id)
		if emitter == null or moved:
			emitter = emitter_of(window, id, _entries[id], float(wanted["share"]))
			add_child(emitter)
		keep[id] = emitter
	for id: String in emitters:
		if not is_same(emitters[id], keep.get(id)):
			emitters[id].queue_free()
	emitters = keep
	_built = built_count(window)
	build_count += 1

## A room's dots: FireView's soft spot, its family's look, over the room's middle on its floor.
func emitter_of(window: MapWindow, id: String, entry: Dictionary, share: float) -> CPUParticles3D:
	var family: String = entry["family"]
	var spec: Dictionary = FAMILIES[family]
	var scale: float = window.drawn_scale(id)
	var placed: Transform3D = window.placement(id)
	var view: MapRoomView = window.views.get(id)
	var floor_y: float = window.to_local(Vector3(0.0, view.global_position.y + FigureWalk.offset_of(view), 0.0)).y \
		if view != null else placed.origin.y
	var half: float = Grid.SIZE * 0.5 * float(spec["spread"])
	var across: Vector3 = placed.basis * Vector3(half, 0.0, half)
	var dots := CPUParticles3D.new()
	dots.name = "Particles_" + family
	dots.amount = mini(AMOUNT_MOST, maxi(2, int(roundf(float(spec["amount"]) * share))))
	dots.lifetime = float(spec["life"])
	dots.preprocess = float(spec["life"])
	dots.randomness = 0.5
	dots.local_coords = false
	dots.position = Vector3(placed.origin.x, floor_y + float(spec["height"]) * scale, placed.origin.z)
	dots.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dots.emission_box_extents = Vector3(absf(across.x), 0.3 * scale, absf(across.z))
	dots.direction = spec["direction"]
	dots.spread = 25.0
	dots.initial_velocity_min = float(spec["speed"][0]) * scale
	dots.initial_velocity_max = float(spec["speed"][1]) * scale
	dots.gravity = Vector3(0.0, float(spec["gravity"]) * scale, 0.0)
	dots.damping_min = 0.0
	dots.damping_max = 0.2
	dots.scale_amount_min = 0.7
	dots.scale_amount_max = 1.3
	dots.color_ramp = ramp_of(family)
	dots.mesh = FireView.dot(float(spec["size"]) * scale)
	dots.material_override = FireView.spark_material() if bool(spec.get("glow", false)) else FireView.smoke_material()
	dots.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dots.visibility_range_end = DRAWN
	return dots

## A dot comes in from nothing and goes to nothing: its family's colours, faint (half as thick blended in linear space,
## as FireView's smoke and the waterfalls' spray).
func ramp_of(family: String) -> Gradient:
	if _ramps.has(family):
		return _ramps[family]
	var spec: Dictionary = FAMILIES[family]
	var start: Color = spec["colours"][0]
	var end: Color = spec["colours"][1]
	var thick: float = 1.0 if RenderPath.srgb_output() else 0.6
	var ramp := Gradient.new()
	var peak: float = float(spec.get("peak", start.a))
	ramp.set_color(0, Color(start.r, start.g, start.b, 0.0))
	ramp.set_color(1, Color(end.r, end.g, end.b, 0.0))
	ramp.add_point(0.15, Color(start.r, start.g, start.b, maxf(start.a, peak) * thick))
	ramp.add_point(0.7, Color(end.r, end.g, end.b, maxf(start.a, peak) * 0.6 * thick))
	_ramps[family] = ramp
	return ramp

## How many dots the last build gave the window, all rooms.
func dot_count() -> int:
	var count: int = 0
	for emitter: CPUParticles3D in emitters.values():
		count += emitter.amount
	return count
