class_name ViewRegime
extends RefCounted
## What the camera is, for what is drawn (FIX.796 step 2): one value on the window (MapWindow.view_regime()), set by the camera
## controller alone (CameraController.follow_regime()) from the camera's tilt and its height over what it looks at, never from
## the first-person switch by a drawer. Before, every drawer asked "first person?" and gave everything else the map camera's set:
## the free third-person camera (FIX.558), low behind the figure at wall height, got the cave shell made for a camera looking
## down -- the near walls culled from behind, no ceiling, the rock's cap edge-on, the backdrop between (REQ-33 at 112302, Rough
## Fork: "breaks if i look at it in third person. But it is ok in FPS"). tests/test_view_regime.py forbids the old switches.
##
##   MAP    the orbit camera looking down on the rooms: the low rock top, its cut round the figure, no ceilings.
##   THIRD  the orbit camera looking across: the cave's inside set (high walls, ceiling, dark), what stands between the eye and
##          the figure cut away (CaveShellDraw.clear_to(), the walls and ceiling too, wider the further the eye).
##   EYES   the character's own eyes: the inside set and the ceilings, nothing cut.

const MAP: StringName = &"map"
const THIRD: StringName = &"third"
const EYES: StringName = &"eyes"

## Under this tilt (radians down from level) the orbit camera looks across the rooms rather than down on them: the high view
## stands at 0.8 as made (CameraController.PRESETS), third person at 0.27, a covered third person no lower than 0.25.
const ACROSS_TILT: float = 0.6
## And an eye lower than this over what it looks at (units) stands among the walls at any tilt: a storey and a half.
const LOW_EYE: float = Grid.LEVEL_HEIGHT * 1.5

## The regime of a camera: the character's eyes (`eyes`), or an orbit camera tilted `tilt` radians down at `distance` units
## from what it looks at.
static func of(eyes: bool, tilt: float, distance: float) -> StringName:
	if eyes:
		return EYES
	if tilt < ACROSS_TILT or distance * sin(tilt) < LOW_EYE:
		return THIRD
	return MAP
