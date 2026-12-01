class_name SightClear
extends RefCounted

# What stands between the map camera and the figure, cleared (FEAT.291). At the landscape view's low tilt a near tree, a
# bush or a wall of the room's dressing stood in front of the figure and filled the frame (the "combe low near blocked"
# picture of 2026-11-16); looked down on, as the room view does, little ever did. One rule for everything drawn with the
# palette (palette.gdshaderinc's sight_cleared(), which every opaque palette shader calls): a fragment inside the cone
# from the eye to the figure -- what covers the figure on the screen -- is left out, by a screen-door pattern at its
# edge, so that it stays in the opaque pass and the Compatibility renderer draws it the same way (a fragment left out
# hides it; nothing is drawn see-through). The land is not palette-drawn: it has its own cut (WorldTerrain.look()).
#
# This is the shader's rule written out, for the explorer that sets it and the test that holds it
# (tests/landscape_view_rules_smoke.gd): change one, change the other.

## The figure's middle over its feet, at full size (the shaders' `sight_figure`), and the cone's radius there: the
## figure stands about 1.8 high, and a little more, for its arms and a weapon.
const MIDDLE: float = 0.85
const RADIUS: float = 1.6
## The cone's radius at the eye, as a share of RADIUS: what stands just in front of the lens and covers the figure.
const AT_EYE: float = 0.15
## The share of the radius inside which everything is left out; from there to the radius, less and less.
const CORE: float = 0.75
## How far in front of the figure, as a share of the radius, nothing is left out: its own body, and what it holds.
const SPARE: float = 0.35
## The camera's tilt below which the rule is on in full, and above which it is off (radians down from level): the
## landscape view's tilts, and not the room view's 0.8, where the camera looks down past what stands round the figure.
const FULL_BELOW: float = 0.55
const OFF_ABOVE: float = 0.8

## The leaves' rule, and the test of what stands between the camera and the figure that the lids share, are SightCone's.

## The radius the shaders are told (`sight_line.w`) for a camera looking down at `tilt` radians, in a room drawn at
## `scale`; 0 in first person, where the eyes are the figure's. In `third` person in full at every tilt: there the camera
## moves for the land only (ThirdPersonCamera), so what else stands in the line is always left out (FIX.558: tilted up
## past FULL_BELOW a tree in the line was neither left out nor avoided).
static func radius_for(tilt: float, scale: float, first_person: bool, third: bool = false) -> float:
	if first_person:
		return 0.0
	if third:
		return RADIUS * scale
	return RADIUS * scale * (1.0 - smoothstep(FULL_BELOW, OFF_ABOVE, tilt))

## How much of what stands at `point` is left out (0 to 1) for an eye at `eye` looking at the figure's middle `figure`,
## with the cone `radius` wide at the figure (radius_for()): 1 in the core of the cone, from the eye to SPARE short of
## the figure; 0 outside the cone, behind the eye, past the figure, or with the rule off.
static func amount(eye: Vector3, figure: Vector3, radius: float, point: Vector3) -> float:
	var line: Vector3 = figure - eye
	var length: float = line.length()
	if radius <= 0.0 or length < 0.001:
		return 0.0
	var along: float = (point - eye).dot(line) / length
	if along <= 0.0 or along >= length - SPARE * radius:
		return 0.0
	var reach: float = radius * (AT_EYE + along / length)
	var off: float = (point - (eye + line * (along / length))).length()
	return 1.0 - smoothstep(CORE * reach, reach, off)

## The eye and the cone's width (`sight_line`) and the figure's middle (`sight_figure`) last sent to the shaders.
var _line := Vector4(INF, INF, INF, INF)
var _figure := Vector3(INF, INF, INF)
## The eye and the leaves' cone (`foliage_line`) last sent.
var _foliage := Vector4(INF, INF, INF, INF)

## Tells the palette shaders, each frame, where the eye looking through `camera` is and where the figure whose feet are
## at `feet` has its middle, in a room drawn at `scale`; none of it in first person. The eye as drawn: the node moved by
## its offsets (the map camera's v_offset lifts the view off the panels by several units, and the line from the node
## itself missed what stands in front of the figure). Sent only when it changed.
func send(camera: Camera3D, feet: Vector3, scale: float, first_person: bool, third: bool = false) -> void:
	var tilt: float = asin(clampf(camera.global_basis.z.y, -1.0, 1.0))
	var eye: Vector3 = camera.global_position + camera.global_basis.x * camera.h_offset + camera.global_basis.y * camera.v_offset
	var line := Vector4(eye.x, eye.y, eye.z, radius_for(tilt, scale, first_person, third))
	if not line.is_equal_approx(_line):
		_line = line
		RenderingServer.global_shader_parameter_set("sight_line", line)
	var leaves := Vector4(eye.x, eye.y, eye.z, SightCone.radius(scale, first_person))
	if not leaves.is_equal_approx(_foliage):
		_foliage = leaves
		RenderingServer.global_shader_parameter_set("foliage_line", leaves)
	var middle: Vector3 = feet + Vector3.UP * MIDDLE * scale
	if not middle.is_equal_approx(_figure):
		_figure = middle
		RenderingServer.global_shader_parameter_set("sight_figure", middle)
