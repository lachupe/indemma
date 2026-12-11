class_name WaterSheet
extends RefCounted

# Which reaches' water runs into one sheet (the water track, S3). The bake decides the water's sheet and which steps are falls once
# (bake/water/water_verdict.py) and ships them: the sheet's height at every water point and at the dry points beside the water is
# water_sheet.bin (WorldSurface.sheet_height_at()), and water.json marks each step `fall` (and lists the curtains as `falls`). The client
# works out neither. What is left here is only the joining of the reaches by those marks, so that a quad's corners and a figure's stand
# take the heights of the one sheet they belong to: reaches joined by a step that is no fall are one sheet, a fall parts them.
# Pure: arrays in, arrays out; WaterReaches, WorldSurface and the water smokes call it.

## The group of each reach (index by reach id, 0 unused): reaches joined by a step the bake did not mark a fall are one sheet.
static func groups(reaches: int, steps: Array) -> PackedInt32Array:
	var parent := PackedInt32Array()
	parent.resize(reaches + 1)
	for r: int in range(reaches + 1):
		parent[r] = r
	for step: Variant in steps:
		var s: Dictionary = step
		var a: int = int(s.get("upper", 0))
		var b: int = int(s.get("lower", 0))
		if a <= 0 or b <= 0 or a > reaches or b > reaches or bool(s.get("fall", false)):
			continue
		var ra: int = _root(parent, a)
		var rb: int = _root(parent, b)
		if ra != rb:
			parent[maxi(ra, rb)] = mini(ra, rb)
	for r: int in range(reaches + 1):
		parent[r] = _root(parent, r)
	return parent

static func _root(parent: PackedInt32Array, r: int) -> int:
	while parent[r] != r:
		parent[r] = parent[parent[r]]
		r = parent[r]
	return r

## The pairs of reaches a fall stands between (Vector2i(lower id, higher id) -> true): their water never runs into one sheet, even
## where the two are of one group by another way round.
static func apart(steps: Array) -> Dictionary:
	var pairs: Dictionary = {}
	for step: Variant in steps:
		if bool((step as Dictionary).get("fall", false)):
			var a: int = int((step as Dictionary).get("upper", 0))
			var b: int = int((step as Dictionary).get("lower", 0))
			pairs[Vector2i(mini(a, b), maxi(a, b))] = true
	return pairs

## How many reaches each group has (by the group's id).
static func group_sizes(group: PackedInt32Array) -> PackedInt32Array:
	var sizes := PackedInt32Array()
	sizes.resize(group.size())
	for r: int in range(1, group.size()):
		sizes[group[r]] += 1
	return sizes

## Whether the water of reaches r and q runs into one sheet.
static func joined(r: int, q: int, group: PackedInt32Array, parted: Dictionary) -> bool:
	return r == q or (group[r] == group[q] and not parted.has(Vector2i(mini(r, q), maxi(r, q))))
