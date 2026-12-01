class_name WaterCrash
extends RefCounted

# The crashing water at a fall's foot (the waterfall rework, MAPEDIT.108, proposal items 4 and 5 the user accepted: "spray scaled by
# height and width, a mist cloud over the pool of a big fall"; "a foam ring"): the pieces shaders/water_crash.gdshader draws, added to
# a fall's own SurfaceTool (WaterReaches' chunk meshes, the Waterfalls node's), so no particles and one shader kind for all of it.
#   - the foam: a flat ring on the pool, round the foot's middle, a little out from the curtain, as long as the fall is wide;
#   - the puffs: PUFFS_PER_WIDTH along the foot, more for a higher fall (PUFFS_MOST at the most), each as large as the drop asks;
#   - the cloud: over the pool of a big fall (CLOUD_DROP and CLOUD_WIDTH or more), one wide puff, low and slow.
# How strong all of it shows (strength()) grows with the drop and the width: a 10-wide 8-high fall throws a cloud over its pool,
# a 3-high stream's step a little foam and two wisps. Pure, but for the SurfaceTool it adds to.

## The foam ring's reach out from the foot (units), for each unit of drop, and its most; how far along the foot past the fall's ends.
const RING_OUT: float = 1.2
const RING_OUT_PER_DROP: float = 0.35
const RING_OUT_MOST: float = 5.0
const RING_PAST: float = 0.6
## How far over the pool's water the foam lies.
const RING_LIFT: float = 0.04
## Puffs: how many for each unit of width and of drop, the fewest and the most; their half size and rise (units) for a drop.
const PUFFS_PER_WIDTH: float = 0.4
const PUFFS_PER_DROP: float = 0.3
const PUFFS_LEAST: int = 2
const PUFFS_MOST: int = 10
const PUFF_SIZE: float = 0.8
const PUFF_SIZE_PER_DROP: float = 0.22
const PUFF_RISE: float = 0.8
const PUFF_RISE_PER_DROP: float = 0.25
## A big fall's cloud over its pool: from this drop and width.
const CLOUD_DROP: float = 5.0
const CLOUD_WIDTH: float = 6.0
## No mist under this drop (a cascade's foot foams, it throws no spray).
const MIST_DROP: float = 1.2

## How strong a fall's crash shows, 0.25 to 1: by the square root of its drop times its width (a 10-wide 8-high fall 1).
static func strength(drop: float, width: float) -> float:
	return clampf(sqrt(maxf(drop, 0.0) * maxf(width, 0.0)) / 8.0, 0.25, 1.0)

## How many puffs a fall throws.
static func puffs(drop: float, width: float) -> int:
	if drop < MIST_DROP:
		return 0
	return clampi(int(roundf(width * PUFFS_PER_WIDTH + drop * PUFFS_PER_DROP)), PUFFS_LEAST, PUFFS_MOST)

## Whether a fall has its cloud over the pool.
static func clouded(drop: float, width: float) -> bool:
	return drop >= CLOUD_DROP and width >= CLOUD_WIDTH

## The foam ring's reach out from the foot.
static func ring_out(drop: float) -> float:
	return minf(RING_OUT + RING_OUT_PER_DROP * maxf(drop, 0.0), RING_OUT_MOST)

## Adds a fall's crash to `tool` (begun as triangles, in the fall's frame): `foot` the middle of the curtain's foot at the pool's
## water level, `out` level and unit from the curtain towards the pool, `width` the fall's width there, `drop` its height, `salt` a
## whole number that seeds where its puffs stand. Returns how many pieces it added.
static func add(tool: SurfaceTool, foot: Vector3, out: Vector3, width: float, drop: float, salt: int) -> int:
	var along := Vector3(-out.z, 0.0, out.x)
	var strong: float = strength(drop, width)
	var reach: float = ring_out(drop)
	var half_long: float = width * 0.5 + RING_PAST + drop * 0.15
	var middle: Vector3 = foot + out * reach * 0.3 + Vector3.UP * RING_LIFT
	var pieces: int = 1
	# The foam: a quad of the ring's extent, its corners at (-1, -1) to (1, 1) of the ring (an ellipse in the shader).
	var corners: Array[Vector2] = [Vector2(-1.0, -1.0), Vector2(1.0, -1.0), Vector2(1.0, 1.0), Vector2(-1.0, 1.0)]
	var foam: Array[Vector3] = []
	for c: Vector2 in corners:
		foam.append(middle + along * c.x * half_long + out * c.y * reach)
	_quad(tool, foam, corners, Vector2(half_long, reach), Vector2(0.0, 0.0), ValueHash.cell(salt, 0), strong)
	var count: int = puffs(drop, width)
	var size: float = PUFF_SIZE + PUFF_SIZE_PER_DROP * drop
	var rise: float = PUFF_RISE + PUFF_RISE_PER_DROP * drop
	for k: int in range(count):
		var s: float = ValueHash.cell(salt, k + 1)
		var at: float = (float(k) + 0.5) / count - 0.5 + (s - 0.5) * 0.6 / count
		var centre: Vector3 = foot + along * at * width + out * reach * (0.2 + 0.5 * ValueHash.cell(salt, 50 + k)) + Vector3.UP * (0.2 + 0.4 * s) * size
		var half: float = size * (0.8 + 0.4 * ValueHash.cell(salt, 90 + k))
		_puff(tool, centre, half, rise, s, strong)
		pieces += 1
	if clouded(drop, width):
		# The cloud over the pool: wide, low and slow to rise, thinner than a puff.
		var cloud: Vector3 = foot + out * reach * 0.8 + Vector3.UP * drop * 0.3
		_puff(tool, cloud, maxf(width * 0.45, drop * 0.6), rise * 0.4, ValueHash.cell(salt, 99), strong * 0.7)
		pieces += 1
	return pieces

## One puff: four corners at its middle, each carrying its offset (units) in UV, faced to the camera by the shader.
static func _puff(tool: SurfaceTool, centre: Vector3, half: float, rise: float, seed: float, strong: float) -> void:
	var corners: Array[Vector2] = [Vector2(-1.0, -1.0), Vector2(1.0, -1.0), Vector2(1.0, 1.0), Vector2(-1.0, 1.0)]
	var at: Array[Vector3] = [centre, centre, centre, centre]
	_quad(tool, at, corners, Vector2(half, half), Vector2(1.0, rise), seed, strong)

static func _quad(tool: SurfaceTool, points: Array[Vector3], corners: Array[Vector2], offset: Vector2, kind: Vector2, seed: float,
		strong: float) -> void:
	for n: int in [0, 1, 2, 0, 2, 3]:
		var c: Vector2 = corners[n]
		tool.set_color(Color(c.x * 0.5 + 0.5, c.y * 0.5 + 0.5, seed, strong))
		tool.set_uv(Vector2(c.x * offset.x, c.y * offset.y))
		tool.set_uv2(kind)
		tool.set_normal(Vector3.UP)
		tool.add_vertex(points[n])
