class_name Grid
extends RefCounted

# The map's integer grid as Indemma lays it out: how wide a cell is, how high a level, and the four
# sides in the order every per-side array uses. A leaf with no imports, so that the model's rules
# can read the grid without pulling in the room view (docs/current/architecture.md, "Core services").
#
# These are copies of MapRoomView's constants, which stay the ones in use until package 1.3 makes
# them aliases of these; tests/grid_smoke.gd keeps the two equal until then.

## The width of a grid cell in world units.
const SIZE: float = 16.0
## The height of one map level in world units.
const LEVEL_HEIGHT: float = 4.6
const FIGURE_HEIGHT: float = 1.7
## The four sides, in the order of every per-side array.
const SIDES: Array[String] = ["west", "north", "east", "south"]
## The grid step to the neighbour on each side, in the order of SIDES (MMapper's y points north).
const OFFSETS: Array[Vector3i] = [Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(1, 0, 0), Vector3i(0, -1, 0)]
