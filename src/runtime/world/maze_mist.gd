extends WindowHook

# A thin, see-through mist along the edges of the maze's rooms (TODO 3.2; the user's choice,
# 2026-09-30, widened 2026-10-01): every room of adra.xml with at least one RANDOM exit (109 of them: the
# 77 that lead at random on all four sides, in the Old Forest, Woody End, the Midgewater Marshes,
# Fangorn's Mazework and a few more, and 32 with one to three random exits).
#
# Mist over a room would hide the map, so it lies only along the room's sides, and only along those
# whose exit is RANDOM (a room with one random exit has mist on that side alone; a random up or down
# exit adds none: no room of adra.xml has only those, and a sheet over the room would hide it): a ridge of two
# sheets leaning against each other over each side, thickest along the side and fading to nothing a
# little way into the room and out of it, so the middle of every room stays clear and readable. A
# side two mist rooms both draw is drawn once and fainter (INNER); any other side, towards a room
# without mist on that side or none, at full strength. It drifts slowly (a shader with
# time) and is unshaded, depth-write off; the Compatibility renderer has no fog volumes.
#
# FIX.902 (fact way.random_fog): this is the one fog at a RANDOM exit, a way to a room not across its side as much as any;
# the way keeps its open side and its arrow (RoomExits.way_marker()), which draw no fog of their own.
#
# Discovery mode: a room not entered (DiscoveryPolicy.mapped()) has no mist, and counts as no maze
# room for its neighbour, whose side towards it is then a boundary.
#
# It is cheap: one mesh for the window's maze rooms, built again only when the window's rooms change,
# a maze room of it is built in detail (whose ground the ridge then follows), or what was discovered
# changes. Hidden in the whole-map view with the rooms (MapWindow.details_shown).
#
# The misty places (TODO Y.11; archive: readings-proposals/ambience.md (git tag docs-archive-2026-10-21), its last section, the user's "Yes, ground
# sheets", 2026-10-04): the same ridges, in a mesh and a material of their own, along the sides of every room whose
# overlay gives it a `mist` {density, sides} (data/overlays/readings_mist.json, tools/readings_mist.py) and that stands
# under the open sky: "all" its four sides, "water" those where it or the room across is water, a list those named.
# A side two misty rooms share is drawn once and fainter (INNER), as in the maze; a side the maze draws is the maze's.
# They are fainter than the maze's (the density, light 0.15 and thick 0.3 against the maze's OPACITY 0.32), never the
# weather's global fog (MapLighting.apply_fog(): one fog for the whole view, which hides the map), and they add no
# darkening. Their strength follows the daylight MapLighting eases (gone at night, where grey over a dark map would
# smear), goes while the weather's own fog is on (two fogs are mush), and is the player's Game > Ground mist
# (MapLighting.ground_mist: on, faint or off; off builds nothing): place_fade().
#
# No class_name: MapWindow preloads it.

## The mist's colour, and how much of it shows at its thickest along a boundary side.
const COLOUR := Color(0.83, 0.86, 0.87)
## The maze's mist is magic, not weather: a cold, faintly violet grey that shimmers slowly between that and a paler
## blue, so a side of random exits reads apart from a place's plain mist at a glance ("the magic random exits fog
## looks almost identical to the 'just fog'", the user, 2026-10-10). Muted, as the world's colours are; the place mist
## keeps COLOUR and no shimmer.
const MAGIC_COLOUR := Color(0.74, 0.74, 0.88)
const MAGIC_GLINT := Color(0.80, 0.88, 0.95)
const MAGIC_SHIMMER: float = 1.0
## Fainter since FEAT.93 (the user, 2026-10-23: "make it fainter and wandering instead of straight along the cell sides").
const OPACITY: float = 0.32
## How strong a side shared by two maze rooms is, against a boundary side's 1.
const INNER: float = 0.35
## How far the ridge reaches either side of the room's side, and how high its crest stands, in room
## units at full size (a room is Grid.SIZE across, a character about 3.9 tall as drawn: the mist
## is thickest about the waist, 0.55 of the crest, and reaches the chest and a little above).
const REACH: float = 2.0
const CREST: float = 3.6
## How far below the side's ground the ridge's feet go, so that a slope does not show them.
const SINK: float = 0.3
## How many pieces a side is cut into, so that the ridge follows the ground along it and wanders.
const PIECES: int = 16
## How far the ridge wanders off the straight side (units at full size), and how much its crest and reach vary along it,
## as shares: mist lying along a straight cell edge read as a grid of glass, and its ridges round a maze's rooms as
## rectangles (FEAT.93). PATCHY: how much of its strength comes and goes along the side, in patches.
const WANDER: float = 2.1
const PATCHY: float = 0.7
const CREST_VARY: float = 0.4
const REACH_VARY: float = 0.3
## How far each ridge runs on past either end of its side, fading out over twice that: the ridges of
## two sides in a line cross-fade into one, and a ridge that turns a corner or stops fades softly
## instead of ending in a hard cut (its triangular end showed as a seam in first person).
const OVERLAP: float = 3.0
## How fast the mist drifts.
const DRIFT: float = 0.18
## The sides, their outward normals in a room's own frame, and the half-side along each.
const NORMALS: Array[Vector3] = [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK]
## The place mist's fade with the hour (MapLighting.hours daylight, 0 at night to 1 by day): gone below NIGHT_GONE,
## whole from DAY_FULL. And with the weather's fog (MapLighting.mix fog, light fog 0.55, dense 1): gone from FOG_GONE.
const NIGHT_GONE: float = 0.1
const DAY_FULL: float = 0.6
const FOG_GONE: float = 0.55
## The place mist thins near the camera (readability over atmosphere: nothing may veil the view at play distance):
## NEAR_LEAST of itself within NEAR_FROM world units of the camera, whole from NEAR_TO. The maze's mist keeps its look
## (its shader's near_to 0 leaves it whole).
const NEAR_FROM: float = 4.0
const NEAR_TO: float = 16.0
const NEAR_LEAST: float = 0.2

var shown: bool = true
## What the last build drew: each side {"rooms", "boundary", "from", "to"}, the rooms it belongs to and
## its two ends in the window.
var sides: Array[Dictionary] = []
var build_count: int = 0
var mesh_instance := MeshInstance3D.new()

var _mesh := ArrayMesh.new()
var _material := ShaderMaterial.new()
## What the mist was built for (compare ExitLines.stale()).
var _seen := WindowSeen.new()
var _desired: Array[String] = []
var _desired_seen: Array[String] = []
## The window's maze rooms entered, and how many of them were built in detail at the build.
var _rooms: Array[String] = []
var _built: int = -1
## Which of a room's four sides (Grid.SIDES order) have a RANDOM exit, worked out once for the map.
var _maze: Dictionary[String, Array] = {}

## The misty places' sheets (TODO Y.11): what the last build drew, each side as `sides`' plus its "density".
var place_sides: Array[Dictionary] = []
var place_instance := MeshInstance3D.new()
## Where the hour, the weather's fog and the player's Game > Ground mist are read from (bound by the load,
## StartupWatch); without it the place mist is drawn as by a clear day, at full strength.
var lighting: MapLighting = null
var _place_mesh := ArrayMesh.new()
var _place_material: ShaderMaterial
## The window's misty rooms at the build, whether the setting let them be built, and the opacity last set.
var _place_rooms: Array[String] = []
var _place_on: bool = true
var _fade: float = -1.0
## Each room's place mist, worked out once for the map and overlay (place_mist()).
var _mist: Dictionary[String, Dictionary] = {}

static var _shader: Shader

func _init() -> void:
	name = "MazeMist"
	mesh_instance.name = "Mist"
	mesh_instance.mesh = _mesh
	mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh_instance.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER
	_material.shader = _shader
	_material.set_shader_parameter("colour", MAGIC_COLOUR)
	_material.set_shader_parameter("glint", MAGIC_GLINT)
	_material.set_shader_parameter("shimmer", MAGIC_SHIMMER)
	_material.set_shader_parameter("opacity", OPACITY)
	_material.set_shader_parameter("drift", DRIFT)
	_material.set_shader_parameter("overlap", OVERLAP / Grid.SIZE)
	mesh_instance.material_override = _material
	mesh_instance.visible = false
	add_child(mesh_instance)
	place_instance.name = "PlaceMist"
	place_instance.mesh = _place_mesh
	place_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	place_instance.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	# The same shader; its opacity is the fade, each side's own strength (density) in its vertex colours.
	_place_material = _material.duplicate() as ShaderMaterial
	_place_material.set_shader_parameter("colour", COLOUR)
	_place_material.set_shader_parameter("shimmer", 0.0)
	_place_material.set_shader_parameter("opacity", 0.0)
	_place_material.set_shader_parameter("near_from", NEAR_FROM)
	_place_material.set_shader_parameter("near_to", NEAR_TO)
	_place_material.set_shader_parameter("near_least", NEAR_LEAST)
	place_instance.material_override = _place_material
	place_instance.visible = false
	add_child(place_instance)

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(_delta: float) -> void:
	FrameBudget.begin(&"maze_mist")
	process_frame_work(_delta)
	FrameBudget.end()

func process_frame_work(_delta: float) -> void:
	var window: MapWindow = attached
	if window == null or window.catalogue == null:
		return
	if stale(window):
		rebuild()
	mesh_instance.visible = shown and window.details_shown and not sides.is_empty()
	var fade: float = place_fade_now()
	if absf(fade - _fade) > 0.002 or (fade == 0.0) != (_fade == 0.0):
		_fade = fade
		_place_material.set_shader_parameter("opacity", fade)
	place_instance.visible = shown and window.details_shown and not place_sides.is_empty() and _fade > 0.0

## Which of a room's four sides (Grid.SIDES order: west, north, east, south) have a RANDOM exit.
static func random_sides(map: MapCatalogue, id: String) -> Array[bool]:
	var found: Array[bool] = [false, false, false, false]
	if not map.rooms.has(id):
		return found
	var exits: Dictionary = map.rooms[id].get("exits", {})
	for side: int in range(Grid.SIDES.size()):
		found[side] = "RANDOM" in (exits.get(Grid.SIDES[side], {}) as Dictionary).get("flags", [])
	return found

## Whether a room of `map` has a RANDOM exit on any side: a maze room, which gets mist.
static func has_random(map: MapCatalogue, id: String) -> bool:
	return random_sides(map, id).has(true)

## Whether a room of `map` leads at random on all four sides.
static func random_all_round(map: MapCatalogue, id: String) -> bool:
	return not random_sides(map, id).has(false)

func is_maze(id: String) -> bool:
	return sides_random(id).has(true)

## How strong the place mist shows, 0 to 1: by the daylight (gone at night), the weather's fog (gone in it) and the
## player's setting.
static func place_fade(daylight: float, fog: float, setting: float) -> float:
	return smoothstep(NIGHT_GONE, DAY_FULL, daylight) * (1.0 - smoothstep(0.0, FOG_GONE, fog)) * clampf(setting, 0.0, 1.0)

## place_fade() as MapLighting has the hour, the weather and the setting now.
func place_fade_now() -> float:
	if lighting == null:
		return place_fade(1.0, 0.0, 1.0)
	return place_fade(float(lighting.hours.get("daylight", 1.0)), float(lighting.mix.get("fog", 0.0)), lighting.ground_mist_scale())

## Whether the player's setting lets the place mist be built at all.
func place_allowed() -> bool:
	return lighting == null or lighting.ground_mist_scale() > 0.0

## A room's place mist: its overlay's `mist` {density, sides} where it stands under the open sky (none under a roof
## or rock, as for gloom: MapLighting.gloom_of()), else nothing.
static func mist_of(map: MapCatalogue, overlay: MapOverlay, id: String) -> Dictionary:
	if overlay == null or not map.rooms.has(id):
		return {}
	var mist: Variant = overlay.resolve(map, id).get("mist")
	if not mist is Dictionary or float((mist as Dictionary).get("density", 0.0)) <= 0.0:
		return {}
	if RoomSky.look_sky_of(map, overlay, id) != RoomSky.OPEN:
		return {}
	return mist

## Which of a room's four sides (Grid.SIDES order) its place mist lies along, by its `sides`: "all" every side,
## "water" those where the room itself or one across is water, a list the sides it names.
static func mist_sides(map: MapCatalogue, id: String, wanted: Variant) -> Array[bool]:
	var found: Array[bool] = [false, false, false, false]
	for side: int in range(Grid.SIDES.size()):
		if wanted is Array:
			found[side] = Grid.SIDES[side] in (wanted as Array)
		elif str(wanted) == "water":
			found[side] = is_water(map, id)
			for across: Variant in map.layout.beside(id, side):
				found[side] = found[side] or is_water(map, str(across))
		else:
			found[side] = true
	return found

static func is_water(map: MapCatalogue, id: String) -> bool:
	return map.rooms.has(id) and map.field(id, "terrain", "FIELD") in RoomWays.WATER_TERRAINS

## The room's place mist, worked out once for the map and overlay.
func place_mist(id: String) -> Dictionary:
	if not _mist.has(id):
		_mist[id] = mist_of(_seen.catalogue, _seen.overlay, id)
	return _mist[id]

## The room's random sides, worked out once.
func sides_random(id: String) -> Array:
	if not _maze.has(id):
		_maze[id] = random_sides(_seen.catalogue, id)
	return _maze[id]

## Whether the window has changed since the mist was built: another map, overlay, layout, frame or
## origin, what was discovered, other rooms, or another of its maze rooms built in detail.
func stale(window: MapWindow) -> bool:
	if _seen.differs(window):
		return true
	if place_allowed() != _place_on:
		return true
	if not is_same(window.desired, _desired_seen):
		_desired_seen = window.desired
		if window.desired != _desired:
			return true
	return built_count(window) != _built

func built_count(window: MapWindow) -> int:
	var count: int = 0
	for id: String in _rooms:
		if window.views.has(id):
			count += 1
	for id: String in _place_rooms:
		if window.views.has(id):
			count += 1
	return count

## Builds the mist for the window's maze rooms as the window stands now.
func rebuild() -> void:
	var window: MapWindow = attached
	if window == null or window.catalogue == null:
		return
	if not is_same(window.catalogue, _seen.catalogue):
		_maze.clear()
	if not is_same(window.catalogue, _seen.catalogue) or not is_same(window.overlay, _seen.overlay):
		_mist.clear()
	_seen.take(window)
	_desired_seen = window.desired
	_desired = window.desired.duplicate()
	var policy: DiscoveryPolicy = window.catalogue.discovery
	_rooms.clear()
	_place_rooms.clear()
	_place_on = place_allowed()
	for id: String in window.desired:
		if not policy.mapped(id):
			continue
		if is_maze(id):
			_rooms.append(id)
		if _place_on and not place_mist(id).is_empty():
			_place_rooms.append(id)
	_built = built_count(window)
	sides.clear()
	# Every random side of every maze room, by where its middle stands, so that a side two rooms share is one.
	var by_middle: Dictionary[Vector3i, Dictionary] = {}
	for id: String in _rooms:
		var place: Transform3D = window.placement(id)
		var random: Array = sides_random(id)
		for side: int in range(NORMALS.size()):
			if not random[side]:
				continue
			var normal: Vector3 = NORMALS[side]
			var along := Vector3(-normal.z, 0.0, normal.x)
			var half: float = Grid.SIZE * 0.5
			var from: Vector3 = place * (normal * half - along * half)
			var to: Vector3 = place * (normal * half + along * half)
			var key := Vector3i(((from + to) * 2.0).round())
			if by_middle.has(key):
				var shared: Dictionary = by_middle[key]
				(shared["rooms"] as Array).append(id)
				shared["boundary"] = false
				continue
			var entry: Dictionary = {"rooms": [id], "boundary": true, "from": from, "to": to, "side": side}
			by_middle[key] = entry
			sides.append(entry)
	# The misty places' sides the same way, but for those the maze already draws.
	place_sides.clear()
	var by_middle_place: Dictionary[Vector3i, Dictionary] = {}
	for id: String in _place_rooms:
		var place: Transform3D = window.placement(id)
		var mist: Dictionary = place_mist(id)
		var density: float = clampf(float(mist.get("density", 0.0)), 0.0, 0.5)
		var wanted: Array[bool] = mist_sides(_seen.catalogue, id, mist.get("sides", "all"))
		var random: Array = sides_random(id)
		for side: int in range(NORMALS.size()):
			if not wanted[side] or random[side]:
				continue
			var normal: Vector3 = NORMALS[side]
			var along := Vector3(-normal.z, 0.0, normal.x)
			var half: float = Grid.SIZE * 0.5
			var from: Vector3 = place * (normal * half - along * half)
			var to: Vector3 = place * (normal * half + along * half)
			var key := Vector3i(((from + to) * 2.0).round())
			if by_middle.has(key):
				continue
			if by_middle_place.has(key):
				var shared: Dictionary = by_middle_place[key]
				(shared["rooms"] as Array).append(id)
				shared["boundary"] = false
				shared["density"] = maxf(float(shared["density"]), density)
				shared["crest"] = maxf(float(shared["crest"]), place_crest(density))
				continue
			var entry: Dictionary = {"rooms": [id], "boundary": true, "from": from, "to": to, "side": side, "density": density,
				"crest": place_crest(density)}
			by_middle_place[key] = entry
			place_sides.append(entry)
	draw(window)
	draw_sides(window, place_sides, _place_mesh)
	build_count += 1

## A misty place's ridge stands taller the thicker its words make the mist (FEAT.91 package 12, ADVICE-DRAWING.md 2.7: taller
## sheets for the mist words, no FogVolume, which Mobile and Compatibility lack): CREST at no density, PLACE_TALL times it more at
## a thick place's PLACE_THICK ("thick fog in the valleys": a wall of mist over a figure's head, 7.2 units), a light mist's half way.
const PLACE_TALL: float = 1.0
const PLACE_THICK: float = 0.3

static func place_crest(density: float) -> float:
	return CREST * (1.0 + PLACE_TALL * clampf(density / PLACE_THICK, 0.0, 1.0))

## The ridges of every side in one mesh: along each side PIECES pieces, each two leaning quads.
func draw(window: MapWindow) -> void:
	draw_sides(window, sides, _mesh)

## The ridges of `entries` into `mesh`, each side's strength (its "density", 1 for the maze's, times INNER for a
## side shared) in its vertex colours' alpha.
func draw_sides(window: MapWindow, entries: Array[Dictionary], mesh: ArrayMesh) -> void:
	mesh.clear_surfaces()
	if entries.is_empty():
		return
	var points := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colours := PackedColorArray()
	var indices := PackedInt32Array()
	for entry: Dictionary in entries:
		var id: String = (entry["rooms"] as Array)[0]
		var scale: float = window.drawn_scale(id)
		var place: Transform3D = window.placement(id)
		var view: MapRoomView = window.views.get(id)
		var normal: Vector3 = NORMALS[int(entry["side"])]
		var along := Vector3(-normal.z, 0.0, normal.x)
		var out: Vector3 = place.basis * normal
		out.y = 0.0
		out = out.normalized()
		var strength: float = float(entry.get("density", 1.0)) * (1.0 if bool(entry["boundary"]) else INNER)
		var half: float = Grid.SIZE * 0.5
		var first: int = points.size()
		var past: float = OVERLAP / Grid.SIZE
		for step: int in range(PIECES + 1):
			# The side's length as 0..1, run on by `past` at either end (the shader fades the ends).
			var share: float = lerpf(-past, 1.0 + past, float(step) / PIECES)
			var local: Vector3 = normal * half + along * lerpf(-half, half, share)
			var on_side: Vector3 = normal * half + along * lerpf(-half, half, clampf(share, 0.0, 1.0))
			var ground: float = GroundHeight.in_room(view, on_side) * scale if view != null else 0.0
			var edge: Vector3 = place * local + Vector3.UP * ground
			# Wandering by where the point stands, so a side is drawn the same from either room.
			var wobble: Vector3 = wobble_at(edge)
			edge += out * wobble.x * WANDER * scale
			var crest: float = float(entry.get("crest", CREST)) * (1.0 + wobble.y * CREST_VARY) * scale
			var reach: float = REACH * (1.0 + wobble.z * REACH_VARY) * scale
			# Thicker and thinner in patches along the side, the same from either room (a slower wobble of the same point).
			var patch: float = 0.5 + 0.5 * wobble_at(edge * 0.45 + Vector3(31.0, 0.0, 17.0)).x
			var here: float = strength * (1.0 - PATCHY + PATCHY * smoothstep(0.15, 0.85, patch))
			var feet: Vector3 = Vector3.DOWN * SINK * scale
			points.append_array([edge + out * reach + feet, edge + Vector3.UP * crest, edge - out * reach + feet])
			uvs.append_array([Vector2(share, 0.0), Vector2(share, 1.0), Vector2(share, 0.0)])
			for corner: int in range(3):
				colours.append(Color(1.0, 1.0, 1.0, here))
		for step: int in range(PIECES):
			var a: int = first + step * 3
			var b: int = a + 3
			# The outer sheet (feet outside to crest) and the inner one (crest to feet inside).
			indices.append_array([a, b, a + 1, a + 1, b, b + 1, a + 1, b + 1, a + 2, a + 2, b + 1, b + 2])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colours
	arrays[Mesh.ARRAY_INDEX] = indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)

## Three smooth values in -1..1 for a point on the ground, the same wherever it is asked from.
static func wobble_at(point: Vector3) -> Vector3:
	var x: float = point.x * 0.37
	var z: float = point.z * 0.37
	return Vector3(sin(x * 1.3 + z * 0.7) * 0.6 + sin(x * 0.45 - z * 1.9 + 1.7) * 0.4,
		sin(x * 0.9 - z * 1.1 + 0.4) * 0.5 + sin(x * 2.1 + z * 0.35 + 2.9) * 0.5,
		sin(x * 1.7 + z * 1.4 + 4.1))

## The sides drawn for a room.
func sides_of(id: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for entry: Dictionary in sides:
		if id in (entry["rooms"] as Array):
			found.append(entry)
	return found

## The place mist's sides drawn for a room.
func place_sides_of(id: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for entry: Dictionary in place_sides:
		if id in (entry["rooms"] as Array):
			found.append(entry)
	return found

## Thickest halfway up each sheet, nothing at the feet or the crest; broken up by two layers of value noise in
## world space drifting slowly apart, and breathing a little.
const SHADER: String = """shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled, fog_disabled;
#include "res://src/runtime/world/shaders/colour_space.gdshaderinc"

uniform vec4 colour : source_color = vec4(0.83, 0.86, 0.87, 1.0);
uniform float opacity = 0.5;
uniform float drift = 0.18;
// How far a ridge runs past its side's ends, as a share of the side (UV.x runs -overlap..1+overlap).
uniform float overlap = 0.19;
// Thinner near the camera: the place mist's; near_to 0 (the maze's) leaves it whole.
uniform float near_from = 0.0;
uniform float near_to = 0.0;
uniform float near_least = 1.0;
// The maze's magic: how far the colour wanders towards glint, slowly and in patches (0, the place mist's, leaves it).
uniform vec4 glint : source_color = vec4(0.83, 0.86, 0.87, 1.0);
uniform float shimmer = 0.0;

varying vec3 world;

#include "res://src/runtime/world/shaders/hash_noise.gdshaderinc"

float noise(vec2 p) {
	ivec2 i = ivec2(floor(p));
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(cell_hash(i), cell_hash(i + ivec2(1, 0)), f.x), mix(cell_hash(i + ivec2(0, 1)), cell_hash(i + ivec2(1, 1)), f.x), f.y);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float t = TIME * drift;
	vec2 p = world.xz * 0.2 + vec2(0.0, world.y * 0.35);
	float n = noise(p + vec2(t, t * 0.6)) * 0.6 + noise(p * 2.3 - vec2(t * 1.3, -t * 0.7)) * 0.4;
	float breath = 0.85 + 0.15 * sin(TIME * 0.4 + world.x * 0.05);
	// Nothing at the feet and nothing at the crest, so that no line of the ridge shows; nothing yet
	// where the sheet goes into the ground (about UV.y 0.17 on level ground), so no cut line shows there.
	float rise = smoothstep(0.2, 0.55, UV.y) * (1.0 - smoothstep(0.55, 1.0, UV.y));
	// Nothing at either end: from the run-on's tip to as far past the side's end on the side, so two
	// ridges in a line add up to one and a ridge that ends or turns a corner fades out softly.
	float ends = smoothstep(0.0, 1.0, (UV.x + overlap) / (2.0 * overlap))
		* smoothstep(0.0, 1.0, (1.0 + overlap - UV.x) / (2.0 * overlap));
	float wander = shimmer * smoothstep(0.3, 0.9, noise(p * 0.7 + vec2(-t * 2.1, t * 1.7)))
		* (0.6 + 0.4 * sin(TIME * 0.9 + world.z * 0.11));
	ALBEDO = to_output(srgb_in(mix(colour.rgb, glint.rgb, wander)));
	float near = near_to > near_from
		? mix(near_least, 1.0, smoothstep(near_from, near_to, distance(world, CAMERA_POSITION_WORLD))) : 1.0;
	ALPHA = clamp(opacity * COLOR.a * rise * ends * breath * near * smoothstep(0.2, 0.75, n), 0.0, 1.0);
}
"""
