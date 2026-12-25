class_name SightCone
extends RefCounted

# What stands between the map camera and the figure: the one test of it (FIX.672). The leaves (sight_cone.gdshaderinc's
# foliage_amount() is this rule written out; change one, change the other) and the lids (MapRoof.blocks()) both ask it, and
# SightClear sends the shaders its eye and radius. Pure geometry, in a layer both may use.
#
# A cone from the eye to the figure's middle, RADIUS wide at the figure, AT_EYE of that at the eye. It ends at the figure:
# nothing behind the figure and nothing off to the sides of the line is cleared (the user, 2026-11-27: "make it NOT remove
# the things behind the player figure and on the sides. Only the ones in the way between the camera and the player"). It was
# 8 wide at the figure and ran on 0.5 of that past it; now 6 and no further. Looked down on, the bake's side crowns, a tree
# room's leaves and a wood's trees stood over the room and hid it (MAPEDIT.877, 882-884).

## The figure's middle over its feet, at full size: the one point every test of what stands in the way aims at (the leaves,
## the lids, the palette-drawn things through SightClear's `sight_figure`, and a model's own triangles, ModelSight; FIX.808).
## The figure stands about 1.8 high, and a little more, for its arms and a weapon.
const MIDDLE: float = 0.85
## The cone's radius at the figure, in a room drawn at full size.
const RADIUS: float = 6.0
## The cone's radius at the eye, as a share of the radius at the figure: of the leaves' cone and of SightClear's alike.
const AT_EYE: float = 0.15
## The share of the reach inside which a leaf is wholly left out; from there to the reach, less and less.
const CORE: float = 0.6

## The figure's middle for a figure whose feet are at `feet`, in a room drawn at `scale`.
static func figure(feet: Vector3, scale: float = 1.0) -> Vector3:
	return feet + Vector3.UP * MIDDLE * scale

## The cone's radius the shaders are told (`foliage_line.w`) in a room drawn at `scale`; 0 in first person, where the crowns
## are the roof over the eyes.
static func radius(scale: float, first_person: bool) -> float:
	return 0.0 if first_person else RADIUS * scale

## The cone at `point` for an eye at `eye` looking at the figure's middle `figure`, with the cone `radius` wide at the figure
## (radius()): Vector2(distance of the point from the eye-to-figure line, the cone's reach there), or reach 0 when the point
## is outside it lengthwise: behind the eye, past the figure, or with the rule off.
static func cone_at(eye: Vector3, figure: Vector3, radius: float, point: Vector3) -> Vector2:
	var line: Vector3 = figure - eye
	var length: float = line.length()
	if radius <= 0.0 or length < 0.001:
		return Vector2(INF, 0.0)
	var along: float = (point - eye).dot(line) / length
	if along <= 0.0 or along >= length:
		return Vector2(INF, 0.0)
	var reach: float = radius * (AT_EYE + along / length)
	return Vector2((point - (eye + line * (along / length))).length(), reach)

## How much of a leaf at `point` is left out (0 to 1): 1 in the cone's core from the eye to the figure, 0 outside it, behind
## the eye, past the figure, or in first person.
static func amount(eye: Vector3, figure: Vector3, radius: float, point: Vector3) -> float:
	var cone: Vector2 = cone_at(eye, figure, radius, point)
	if cone.y <= 0.0:
		return 0.0
	return 1.0 - smoothstep(CORE * cone.y, cone.y, cone.x)

static func left_out(eye: Vector3, figure: Vector3, radius: float, point: Vector3, in_the_way: float) -> float:
	return amount(eye, figure, radius, point) * (1.0 - in_the_way)

const KNEE: float = 0.1
const PLATE: float = 0.5
const PLATE_STEP: float = 0.25
const NO_PLATE: float = -1.0e6

static func plate_step(height: float) -> float:
	return ceilf(height / PLATE_STEP - 0.001) * PLATE_STEP

static func plate_out(back_face: bool, faces_up: bool, height: float, plate_top: float) -> bool:
	return back_face and faces_up and height < plate_top

static func house_amount(eye: Vector3, figure: Vector3, radius: float, point: Vector3) -> float:
	return 0.0 if point.y < figure.y - KNEE * radius else amount(eye, figure, radius, point)

## Whether any of `box` (global, a lid) stands in the cone from the eye to the figure: the cone widened on the ground only
## (never up or down), tested along the line every couple of units, from the eye itself (a lid the camera is under or inside
## always counts) to the figure. A lid behind the figure or beside the cone is not in it (MapRoof.blocks()).
static func covers_box(eye: Vector3, figure: Vector3, radius: float, box: AABB) -> bool:
	var length: float = eye.distance_to(figure)
	if radius <= 0.0 or length < 0.001:
		return false
	var steps: int = clampi(ceili(length / 2.0), 2, 64)
	for step: int in range(steps + 1):
		var share: float = float(step) / steps
		var reach: float = radius * (AT_EYE + share)
		var widened := AABB(box.position - Vector3(reach, 0.0, reach), box.size + Vector3(reach, 0.0, reach) * 2.0)
		if widened.has_point(eye.lerp(figure, share)):
			return true
	return false

static func covers_span(eye: Vector3, figure: Vector3, radius: float, from: Vector3, to: Vector3) -> bool:
	if radius <= 0.0:
		return false
	var start := Vector2(eye.x, eye.z)
	var end := Vector2(figure.x, figure.z)
	var a := Vector2(from.x, from.z)
	var b := Vector2(to.x, to.z)
	var far: float = radius * (AT_EYE + 1.0)
	if start.distance_to(end) < 0.001:
		return Geometry2D.get_closest_point_to_segment(end, a, b).distance_to(end) <= far
	var across: Vector2 = (end - start).normalized().orthogonal()
	var near: float = radius * AT_EYE
	var outline := PackedVector2Array([start - across * near, start + across * near, end + across * far, end - across * far])
	if Geometry2D.is_point_in_polygon(a, outline) or Geometry2D.is_point_in_polygon(b, outline):
		return true
	for corner: int in range(outline.size()):
		if Geometry2D.segment_intersects_segment(a, b, outline[corner], outline[(corner + 1) % outline.size()]) != null:
			return true
	return false
