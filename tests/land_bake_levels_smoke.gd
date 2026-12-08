# tier: fast
extends "res://tests/test_support.gd"

const LandBakeScript = preload("res://src/runtime/world/land_bake.gd")
const LandRingsScript = preload("res://src/runtime/world/land_rings.gd")

var failed: bool = false

func run() -> void:
	var units: Array[float] = LandBakeScript.LEVEL_UNITS
	var previous := PackedInt32Array()
	for ring: int in range(LandRingsScript.LEVELS):
		var inner: float = LandRingsScript.inner_half(ring)
		var slots: PackedInt32Array = LandBakeScript.slots_for(inner)
		check_eq(slots.size(), LandBakeScript.SLOTS, "ring %d reads %d levels" % [ring, LandBakeScript.SLOTS])
		var rising: bool = true
		for slot: int in range(1, slots.size()):
			rising = rising and slots[slot] == mini(slots[slot - 1] + 1, units.size() - 1)
		check(rising, "ring %d's levels rise one by one, the coarsest repeated where none is left: %s" % [ring, slots])
		var first: int = slots[0]
		var reaches: bool = units[first] * 0.5 > inner or first == units.size() - 1
		var finest: bool = first == 0 or units[first - 1] * 0.5 <= inner
		check(reaches and finest, "ring %d's first level is the finest whose square reaches past its hole (%.0f): %s" % [ring, inner, slots])
		if not previous.is_empty():
			check(slots.has(previous[previous.size() - 1]), "ring %d reads ring %d's coarsest level where they meet: %s, %s" % [ring, ring - 1, slots, previous])
		previous = slots
	for detail: String in LandBakeScript.DETAIL_TEXELS:
		var texels: int = LandBakeScript.DETAIL_TEXELS[detail]
		for index: int in range(units.size()):
			check_eq(LandBakeScript.level_chunks(index, texels) * LandBakeScript.CHUNK, LandBakeScript.level_texels(index, texels),
				"level %d at %s: its chunks fill its texture, none past its edge" % [index, detail])
			var across: int = LandBakeScript.chunk_subdivisions(index, texels) + 1
			check(across <= LandBakeScript.CHUNK, "level %d at %s: its bake grid has no more vertices across a chunk (%d) than texels (%d)" % [index, detail, across, LandBakeScript.CHUNK])
			var spacing: float = LandBakeScript.level_spacing(index, texels)
			var ring_spacing: bool = false
			for ring: int in range(LandRingsScript.LEVELS):
				ring_spacing = ring_spacing or is_equal_approx(LandRingsScript.spacing(ring), spacing)
			check(ring_spacing and spacing >= LandBakeScript.level_texel(index, texels) - 1e-6,
				"level %d at %s reads its slope at a ring's spacing no finer than its texel (%.2f, texel %.3f)" % [index, detail, spacing, LandBakeScript.level_texel(index, texels)])
	var order: Array[int] = LandBakeScript.bake_order(units.size())
	var seen: Dictionary[int, bool] = {}
	for index: int in order:
		seen[index] = true
	check(seen.size() == units.size() and order.size() == units.size(), "every level is baked in turn: %s" % [order])
	check(order[0] == LandBakeScript.NEAR_LEVELS - 1, "ring 0's coarsest level is baked first: %s" % [order])
	var far_after: bool = true
	for k: int in range(order.size()):
		if order[k] >= LandBakeScript.NEAR_LEVELS:
			for later: int in range(k + 1, order.size()):
				far_after = far_after and order[later] >= LandBakeScript.NEAR_LEVELS
	check(far_after, "the far levels are baked after ring 0's: %s" % [order])
	print("land_bake_levels_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)
