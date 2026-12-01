class_name ThirdPersonCamera
extends RefCounted

# The third-person camera's own numbers against the land, in one place (FEAT.309 point 1's job A; the user, 2026-11-17:
# "Aggressively zooms out on movements and aggressively zooms in as soon as there is some object pushing it inside,
# blocking the view. Like up to 0.5m away from the person"; and at 118008, a cliff behind: scrolling out did nothing).
# The orbit rig (OrbitRig) was made for the high view, where the camera looks down past what stands round the figure;
# low behind it, the same rules threw the camera about.
#
# One rule against the land (FIX.558; the user, 2026-11-18: "I would expect I can lower the camera to have a view upwards
# the slope the char is going", and "It should be possible to zoom in almost to the char and rotate around ... the angles
# should also be almost free"): the camera may stand anywhere its own spot and its line to the figure are clear of the
# land. It is never lifted and the tilt has no floor over the ground: the player tilts it down to PITCH_LEAST, under the
# figure's level, looking up (up a slope walked up, the camera below on the slope behind); where that spot or the line is
# in the land, the land moves it IN along its own line (OrbitRig.kept() with `low`), as near as FROM off what it looks at.
# The wheel comes in to CLOSEST, about a body length off the figure, where every tilt is the player's.
#
#   - What stands in the line and can be cleared from sight (SightClear: trees, bushes, posts, walls, the rocks of a
#     side) moves the camera no way: it is left out, at every tilt of third person (SightClear.radius_for()). Only the
#     land itself (the ground's heights and the rock that stands as land: cliffs, a cave's rock) moves it.
#   - Gently while walking: what the land asks of the line is taken only once it has asked for it a while (IN_HOLD,
#     OUT_HOLD: no pumping past a row of hillocks), eased (IN_RATE, OUT_RATE) and no faster than the speeds below;
#     meanwhile the land's cut clears the line (WorldTerrain.look() with CUT_UNDER, CUT_FROM, CUT_FULL). The player's own
#     turn, tilt or zoom is answered without the hold, and an eye that would stand in the ground is moved in at once.
#   - The wheel stops at the wall: while the land holds the camera in, zooming out grows no number the eye does not
#     follow (OrbitRig.wheel()).

## The lowest the player tilts third person, radians down from level: under the figure's level, looking up at it (the
## camera low on the slope behind, looking up the slope ahead). Where that spot is in the ground the camera comes in.
const PITCH_LEAST: float = -0.9
## The closest the wheel takes third person, a camera size at full size: about a body length (2 units) off the figure.
const CLOSEST: float = 1.5
## How far over the land the eye and its line are kept, at full size (the high view's OrbitRig.KEEP_CLEAR is 0.7), and how
## near what it looks at the land is read from and the camera comes in to.
const CLEAR: float = 0.3
const FROM: float = 0.25
## The land's cut along the line of sight in third person (world_terrain.gdshader's `cut_under`, `cut_away`): land is cut
## only where it rises over the line from the figure's middle (SightClear.MIDDLE) to the eye, to CUT_UNDER under it at
## the most (the high view's 1.6, a low line's ground lay inside it and the cut opened the plain ground in front of the
## camera), from CUT_FROM off the figure, wholly from CUT_FULL (the high view's 4 and 10: a crest just behind the figure
## was never cut).
const CUT_UNDER: float = 0.3
const CUT_FROM: float = 1.0
const CUT_FULL: float = 2.5

## Sets the land's cut on `material` (WorldTerrain.look()'s `low`): third person's, or the high view's (the shader's own).
static func cut(material: ShaderMaterial, low: bool) -> void:
	material.set_shader_parameter("cut_under", CUT_UNDER if low else 1.6)
	material.set_shader_parameter("cut_away", Vector2(CUT_FROM, CUT_FULL) if low else Vector2(4.0, 10.0))

## How long, in seconds, the land must keep asking for more (a lift, a move in) before the low camera takes it, and for
## less before it gives it back. Meanwhile the land's own cut along the line of sight clears it (WorldTerrain.look()).
const IN_HOLD: float = 0.3
const OUT_HOLD: float = 1.0
## How it eases to what was taken: the share of what is left a second, and the fastest it goes, a second, as a share of
## the distance (the move in) and radians (the lift: third person is never lifted, but a lift the high view had is
## given back so, the view mode changed).
const IN_RATE: float = 4.0
const OUT_RATE: float = 2.5
const IN_SPEED: float = 0.6
const OUT_SPEED: float = 0.55
const LIFT_IN_SPEED: float = 0.9
const LIFT_OUT_SPEED: float = 0.4
## Within this much of the share, or radians of the lift, the land is taken to ask for what the camera has.
const SAME: float = 0.02
