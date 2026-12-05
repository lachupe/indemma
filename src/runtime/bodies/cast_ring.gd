class_name CastRing
extends Node3D

# The delayed-action ring: a small ring beside the name of whoever is concentrating on a spell or a
# timed skill (docs/current/session-and-protocol.md, "Delayed actions and interruption"; TODO 8.3).
#
# It fills while the action runs, fills up and flashes once as the action goes off, and shatters
# red when it is broken. MMapper reports MUME's spinner for the player's own action, one `cast`
# `step` about every quarter second, and each step moves the ring on by one notch (step()). MUME
# never says how many steps an action takes, so a step cannot be a fixed share of the ring: it
# fills toward an asymptote instead, each step closing a fixed part of the gap that is left --
# three quarters full after MEDIAN_STEPS (the median cast of 2.2 s, about nine steps), nearly
# full, never quite, as a long one goes on, and full only in the flash. Arcs of a fixed number
# would claim a total (a short cast would go off with half of them dark) or start over once lit,
# which reads as a second cast. A ring without steps -- someone else's cast, or a player who has
# the spinner off -- runs indeterminate along the same curve by the clock, so both look alike and a
# stepped ring only differs in that it moves with MUME and stops when MUME stops.
#
# Like the nameplate it keeps one size on screen at any zoom, fades out with the plate when the
# camera is pulled back to read the map, and is drawn through walls, since whoever casts is in the
# player's own room. It stands on the nameplate's line, just left of the name, rather than above it:
# above the name is where the words of a blow, "Dead" and a social's icon rise, and the ring would
# sit under all of them. A figure with no name shown gets it over the head instead. While the camera
# looks out of the caster's own eyes -- the player's, in first person -- it circles the crosshair,
# a little larger and as thin: just above the crosshair it sat over the head of whoever the player
# looked at and read as theirs.
#
# CombatDirector owns the rings, one per caster, and says when each starts, steps and ends; the
# ring only draws itself and follows its figure. Once it is over it plays its ending and frees
# itself; a figure that is gone takes its ring with it (clear()).

## The ring's diameter on screen, in pixels, and the gap between it and the name.
## A delayed action nobody reported the end of is given up on after this. The logs put nine
## casts in ten under seven seconds.
const CAST_TIMEOUT: float = 8.0
const RING_PIXELS: float = 14.0
const NAME_GAP_PIXELS: float = 5.0
## The ring's diameter in first person, round the crosshair (CrosshairMark.SIZE, 18 across): clear of
## it, and below the player's own words, which float about forty pixels up
## (CombatDirector.EYE_WORDS_ABOVE at EYE_WORDS_AHEAD).
const EYE_RING_PIXELS: float = 30.0
## The line's half width and its dark edge's, in pixels, at either size.
const LINE_PIXELS: float = 1.05
const EDGE_PIXELS: float = 1.8
## How far ahead of the eyes the first-person ring is placed, in room units.
const EYE_AHEAD: float = 2.0
## The median time from "You start to concentrate..." to the spell going off, in the timed logs.
const MEDIAN_CAST: float = 2.2
## MUME's spinner turns about every quarter second (the powwow movies, 250 ms apart), so the median
## cast is about this many steps; a stepped ring is MEDIAN_SHARE full after them.
const STEP_SECONDS: float = 0.25
const MEDIAN_STEPS: float = MEDIAN_CAST / STEP_SECONDS
## How full the indeterminate ring is at MEDIAN_CAST, and the most it ever fills before the action
## goes off: nearly full reads as "any moment", full is kept for the flash.
const MEDIAN_SHARE: float = 0.75
const MOST: float = 0.96
## How long each ending plays.
const FLASH_SECONDS: float = 0.4
const SHATTER_SECONDS: float = 0.6
const FADE_SECONDS: float = 0.25
## The colours: a muted parchment arc on a faint track, a dark edge for grass and snow alike, a pale
## gold for the flash and a dull red for the shards.
const ARC := Color(0.86, 0.8, 0.62, 0.92)
const TRACK := Color(0.86, 0.8, 0.62, 0.24)
const EDGE := Color(0.04, 0.05, 0.07, 0.6)
const FLASH := Color(1.0, 0.95, 0.8, 1.0)
const BROKEN := Color(0.78, 0.29, 0.24, 0.95)
## The quad spans this many ring radii across, leaving room for the flash to swell and the shards to
## fly. The shader's SPAN is the same.
const SPAN: float = 4.0

const SHADER_CODE: String = """
shader_type spatial;
render_mode unshaded, depth_test_disabled, cull_disabled, shadows_disabled;
#include "res://src/runtime/world/shaders/colour_space.gdshaderinc"

uniform float progress = 0.0;
uniform vec4 arc : source_color = vec4(0.86, 0.8, 0.62, 0.92);
uniform vec4 track : source_color = vec4(0.86, 0.8, 0.62, 0.24);
uniform vec4 edge : source_color = vec4(0.04, 0.05, 0.07, 0.6);
uniform vec4 flash_colour : source_color = vec4(1.0, 0.95, 0.8, 1.0);
uniform float flash = 0.0;
uniform float swell = 0.0;
uniform float shatter = 0.0;
uniform float fade = 1.0;
uniform float line = 0.15;
uniform float edge_line = 0.26;

const float SPAN = 4.0;

float band(float r, float half_width) {
	float aa = max(fwidth(r), 0.0001);
	return 1.0 - smoothstep(half_width - aa, half_width + aa, abs(r - 1.0));
}

void fragment() {
	vec2 p = (UV - 0.5) * SPAN;
	p.y = -p.y;
	float lit = 0.0;
	float dim = 0.0;
	float rim = 0.0;
	if (shatter > 0.0) {
		// Eight shards fly apart and drop.
		for (int i = 0; i < 8; i++) {
			float fi = float(i);
			float mid = (fi + 0.5) / 8.0 * TAU;
			float kick = 0.55 + 0.45 * fract(sin(fi * 12.9898) * 43758.5453);
			vec2 off = vec2(sin(mid), cos(mid)) * shatter * kick - vec2(0.0, shatter * shatter * 0.7);
			vec2 q = p - off;
			float a = fract(atan(q.x, q.y) / TAU);
			float inside = step(fi / 8.0 + 0.015, a) * step(a, (fi + 1.0) / 8.0 - 0.015);
			lit = max(lit, inside * band(length(q), line));
			rim = max(rim, inside * band(length(q), edge_line));
		}
	} else {
		float r = length(p) / (1.0 + 0.45 * swell);
		float a = fract(atan(p.x, p.y) / TAU);
		float on = step(a, progress);
		lit = band(r, line) * on;
		dim = band(r, line) * (1.0 - on);
		rim = band(r, edge_line);
	}
	vec4 colour = mix(vec4(srgb_in(arc.rgb), arc.a), vec4(srgb_in(flash_colour.rgb), flash_colour.a), flash * 0.7);
	float front = lit * colour.a + dim * track.a;
	vec3 front_rgb = lit * colour.a * colour.rgb + dim * track.a * srgb_in(track.rgb);
	float back = rim * edge.a * (1.0 - flash);
	float alpha = front + back * (1.0 - front);
	vec3 rgb = (front_rgb + srgb_in(edge.rgb) * back * (1.0 - front)) / max(alpha, 0.0001);
	ALBEDO = to_output(rgb);
	ALPHA = clamp(alpha * fade, 0.0, 1.0);
}
"""

static var _shader: Shader

## The figure whose action this is.
var view: EntityView
## holding while the action runs; done, broken or fading while its ending plays.
var state: String = "holding"
## Spinner steps reported so far; none means indeterminate.
var steps: int = 0
## How much a stepped ring shows: it never goes back, so a first step that comes late does not
## empty what the clock had already filled.
var _stepped: float = 0.0
## Seconds since the action started, and since its ending began.
var age: float = 0.0
var ending: float = 0.0
## How far through its ending the ring is, 0 to 1: the flash, the shatter or the fade.
var finish: float = 0.0

var _mesh := MeshInstance3D.new()
var _material := ShaderMaterial.new()

func _init() -> void:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER_CODE
	_material.shader = _shader
	_material.render_priority = 2
	var quad := ShapeLibrary.make_quad(Vector2.ONE)
	_mesh.mesh = quad
	_mesh.material_override = _material
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mesh)
	_apply()

## A ring for `figure`, added under `parent` (CombatDirector) and placed at once.
static func raise(parent: Node, figure: EntityView) -> CastRing:
	var ring := CastRing.new()
	ring.view = figure
	parent.add_child(ring)
	ring.follow()
	return ring

## One step of MUME's spinner: the ring moves on one notch toward full.
func step() -> void:
	if state == "holding":
		if steps == 0:
			_stepped = indeterminate(age)
		steps += 1
		_stepped = maxf(_stepped, stepped(steps))
		_apply()

## How much of the ring is lit while the action runs.
func progress() -> float:
	if steps > 0:
		return _stepped
	return indeterminate(age)

## The stepped ring's share after `count` spinner steps: MEDIAN_SHARE after MEDIAN_STEPS, each step
## closing the same part of what is left, never over MOST.
static func stepped(count: int) -> float:
	return _toward_most(float(count), MEDIAN_STEPS)

## The indeterminate ring's share after `seconds`: MEDIAN_SHARE at MEDIAN_CAST, never over MOST.
static func indeterminate(seconds: float) -> float:
	return _toward_most(seconds, MEDIAN_CAST)

static func _toward_most(amount: float, median: float) -> float:
	var tau: float = median / log(1.0 / (1.0 - MEDIAN_SHARE))
	return minf(1.0 - exp(-maxf(amount, 0.0) / tau), MOST)

## The action went off: the ring fills and flashes.
func complete() -> void:
	_end("done")

## The action was broken: the ring shatters red.
func shatter() -> void:
	_end("broken")

## The action is over without going off or being seen broken (nobody said, the victim was gone, the
## caster died): the ring fades.
func dismiss() -> void:
	_end("fading")

## Gone at once: the figure left, or the link did.
func clear() -> void:
	state = "gone"
	queue_free()

func ended() -> bool:
	return state != "holding"

func _end(how: String) -> void:
	if state != "holding":
		return
	state = how
	ending = 0.0
	_apply()

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(delta: float) -> void:
	FrameBudget.begin(&"bodies.cast_ring")
	process_frame_work(delta)
	FrameBudget.end(&"bodies.cast_ring")

func process_frame_work(delta: float) -> void:
	if not is_instance_valid(view) or not view.is_inside_tree():
		clear()
		return
	if state == "holding":
		age += delta
	else:
		ending += delta
		var length: float = FLASH_SECONDS if state == "done" else (SHATTER_SECONDS if state == "broken" else FADE_SECONDS)
		finish = clampf(ending / length, 0.0, 1.0)
		if ending >= length:
			queue_free()
			return
	follow()
	_apply()

## Stands the ring where it belongs for the camera looking now, facing it, at its size on screen.
func follow() -> void:
	if not is_inside_tree() or not is_instance_valid(view):
		return
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		global_position = view.plate.global_position if view.plate.is_inside_tree() else view.global_position
		return
	var fade: float = 1.0
	var at: Vector3
	var per_pixel: float
	var diameter: float = RING_PIXELS
	if view.first_person:
		# Out of the caster's own eyes: round the crosshair, turning with the view.
		per_pixel = pixel_size(camera, EYE_AHEAD)
		diameter = EYE_RING_PIXELS
		at = camera.global_position - camera.global_transform.basis.z * EYE_AHEAD
	else:
		var plate: Nameplate = view.plate
		var anchor: Vector3 = plate.global_position if plate.is_inside_tree() else view.global_position
		var distance: float = camera.global_position.distance_to(anchor)
		per_pixel = pixel_size(camera, distance)
		fade = 1.0 - clampf((distance - Nameplate.FADE_NEAR) / (Nameplate.FADE_FAR - Nameplate.FADE_NEAR), 0.0, 1.0)
		var name_pixels: float = name_width(plate) / maxf(per_pixel, 0.00001)
		if name_pixels > 0.0 and plate.is_visible_in_tree():
			var right: Vector3 = camera.global_transform.basis.x
			at = anchor - right * (name_pixels * 0.5 + NAME_GAP_PIXELS + RING_PIXELS * 0.5) * per_pixel
		else:
			at = anchor
		if not view.is_visible_in_tree():
			fade = 0.0
	global_position = at
	var across: float = diameter * 0.5 * SPAN * per_pixel
	_material.set_shader_parameter("line", LINE_PIXELS / (diameter * 0.5))
	_material.set_shader_parameter("edge_line", EDGE_PIXELS / (diameter * 0.5))
	global_basis = camera.global_transform.basis.orthonormalized().scaled(Vector3.ONE * maxf(across, 0.0001))
	visible = fade > 0.02
	_material.set_shader_parameter("fade", fade * _ending_alpha())

## Room units per screen pixel at `distance` from `camera`, in either projection.
static func pixel_size(camera: Camera3D, distance: float) -> float:
	var height: float = float(camera.get_viewport().get_visible_rect().size.y)
	if height < 1.0:
		return 0.01
	if camera.projection == Camera3D.PROJECTION_ORTHOGONAL:
		return camera.size / height
	return 2.0 * tan(deg_to_rad(camera.fov) / 2.0) * distance / height

## The width of the name on a plate, in room units as the plate is scaled now; 0 with no name.
static func name_width(plate: Nameplate) -> float:
	var text: String = plate.label.text
	if text.is_empty():
		return 0.0
	var font: Font = plate.label.font if plate.label.font != null else ThemeDB.fallback_font
	if font == null:
		return 0.0
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, plate.label.font_size).x
	return width * plate.label.pixel_size * plate.scale.x

func _ending_alpha() -> float:
	match state:
		"done": return 1.0 - finish * finish
		"broken": return 1.0 - finish
		"fading": return 1.0 - finish
	return 1.0

func _apply() -> void:
	var lit: float = progress()
	var flash: float = 0.0
	var swell: float = 0.0
	var shards: float = 0.0
	var colour: Color = ARC
	match state:
		"done":
			lit = 1.0
			# Full and bright at once, then swelling a little as it fades.
			flash = 1.0 - finish
			swell = finish
		"broken":
			colour = BROKEN
			shards = 0.08 + finish * 0.9
	_material.set_shader_parameter("progress", lit)
	_material.set_shader_parameter("arc", colour)
	_material.set_shader_parameter("track", TRACK)
	_material.set_shader_parameter("edge", EDGE)
	_material.set_shader_parameter("flash_colour", FLASH)
	_material.set_shader_parameter("flash", clampf(flash, 0.0, 1.0))
	_material.set_shader_parameter("swell", swell)
	_material.set_shader_parameter("shatter", shards)

## The shader's current value of a parameter, for the checks.
func parameter(name: String) -> Variant:
	return _material.get_shader_parameter(name)
