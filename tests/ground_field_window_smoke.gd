# tier: fast
extends "res://tests/test_support.gd"

const LandBakeScript = preload("res://src/runtime/world/land_bake.gd")
const FIELD_TILE: int = 256
const CELL: int = 16

var failed: bool = false

func run() -> void:
	var units: float = LandBakeScript.LEVEL_UNITS[LandBakeScript.NEAR_LEVELS - 1]
	for detail: String in LandBakeScript.DETAIL_TEXELS:
		var texels: int = LandBakeScript.DETAIL_TEXELS[detail]
		var step: float = units * float(LandBakeScript.CHUNK) / float(texels)
		var worst: int = 0
		for k: int in range(-200, 200):
			for cells: int in range(FIELD_TILE / CELL):
				var needed: int = GroundFieldWindow.tiles_needed(float(k) * step, units, GroundFieldWindow.REACH, float(cells * CELL), FIELD_TILE)
				worst = maxi(worst, needed)
		check(worst <= GroundFieldWindow.RING, "Land detail %s: level %d at a lattice origin needs %d field tiles an axis, the ring holds %d" % [
			detail, LandBakeScript.NEAR_LEVELS - 1, worst, GroundFieldWindow.RING])
	for detail: String in LandBakeScript.DETAIL_TEXELS:
		var step: float = units * float(LandBakeScript.CHUNK) / float(LandBakeScript.DETAIL_TEXELS[detail])
		for k: int in range(-40, 40):
			var origin: float = float(k) * step
			var first: int = GroundFieldWindow.tile_span(origin, origin, 0.0, GroundFieldWindow.REACH, FIELD_TILE).x
			var span: Vector2i = GroundFieldWindow.tile_span(origin, origin + units, 0.0, GroundFieldWindow.REACH, FIELD_TILE)
			check(span.x == first and span.y < first + GroundFieldWindow.RING, "the ring anchored on the level's origin holds the level (%s, %f)" % [detail, origin])
	end_test(1 if failed else 0)
