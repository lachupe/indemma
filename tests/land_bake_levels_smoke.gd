# tier: fast
extends "res://tests/test_support.gd"

const LandBakeScript = preload("res://src/runtime/world/land_bake.gd")
const LandRingsScript = preload("res://src/runtime/world/land_rings.gd")

var failed: bool = false

func run() -> void:
	var units: Array[float] = LandBakeScript.LEVEL_UNITS
	for ring: int in range(LandRingsScript.LEVELS):
		var inner: float = LandRingsScript.inner_half(ring)
		var slots: PackedInt32Array = LandBakeScript.slots_for(inner)
		check_eq(slots.size(), LandBakeScript.SLOTS, "ring %d names %d slots" % [ring, LandBakeScript.SLOTS])
		var used: Array[int] = []
		var tail: bool = true
		for slot: int in range(slots.size()):
			if slots[slot] >= 0:
				tail = tail and used.size() == slot
				used.append(slots[slot])
		var rising: bool = tail
		for k: int in range(1, used.size()):
			rising = rising and used[k] == used[k - 1] + 1
		check(rising, "ring %d's near levels rise one by one, the empty slots last: %s" % [ring, slots])
		if not used.is_empty():
			check(units[used[0]] * 0.5 > inner and (used[0] == 0 or units[used[0] - 1] * 0.5 <= inner),
				"ring %d's first level is the finest whose square reaches past its hole (%.0f): %s" % [ring, inner, slots])
		for index: int in range(units.size()):
			check(used.has(index) == (units[index] * 0.5 > inner and index < (used[0] if not used.is_empty() else 0) + LandBakeScript.SLOTS),
				"ring %d reads every near level reaching past its hole, up to %d: %s" % [ring, LandBakeScript.SLOTS, slots])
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
	check_eq(units.size(), LandBakeScript.NEAR_LEVELS, "LandBake holds the near levels only; the far ones are shipped")
	print("land_bake_levels_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)
