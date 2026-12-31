class_name WaterSheet
extends RefCounted
const LapSpy_water_sheet = preload("res://tools/lap_spy.gd")

# Which reaches' water runs into one sheet (the water track, S3). The bake decides the water's sheet and which steps are falls once
# (bake/water/water_verdict.py) and ships them: the sheet's height at every water point and at the dry points beside the water is
# water_sheet.bin (WorldSurface.sheet_height_at()), and water.json marks each step `fall` (and lists the curtains as `falls`). The client
# works out neither. What is left here is only the joining of the reaches by those marks, so that a quad's corners and a figure's stand
# take the heights of the one sheet they belong to: reaches joined by a step that is no fall are one sheet, a fall parts them.
# Pure: arrays in, arrays out; WaterReaches, WorldSurface and the water smokes call it.

## The group of each reach (index by reach id, 0 unused): reaches joined by a step the bake did not mark a fall are one sheet.
static func groups(reaches: int, steps: Array) -> PackedInt32Array:
	LapSpy_water_sheet.lap("water_sheet:13")
	var parent := PackedInt32Array()
	LapSpy_water_sheet.lap("water_sheet:14")
	parent.resize(reaches + 1)
	LapSpy_water_sheet.lap("water_sheet:15")
	for r: int in range(reaches + 1):
		LapSpy_water_sheet.lap("water_sheet:16")
		parent[r] = r
	LapSpy_water_sheet.lap("water_sheet:17")
	for step: Variant in steps:
		LapSpy_water_sheet.lap("water_sheet:18")
		var s: Dictionary = step
		LapSpy_water_sheet.lap("water_sheet:19")
		var a: int = int(s.get("upper", 0))
		LapSpy_water_sheet.lap("water_sheet:20")
		var b: int = int(s.get("lower", 0))
		LapSpy_water_sheet.lap("water_sheet:21")
		if a <= 0 or b <= 0 or a > reaches or b > reaches or bool(s.get("fall", false)):
			LapSpy_water_sheet.lap("water_sheet:22")
			continue
		LapSpy_water_sheet.lap("water_sheet:23")
		var ra: int = _root(parent, a)
		LapSpy_water_sheet.lap("water_sheet:24")
		var rb: int = _root(parent, b)
		LapSpy_water_sheet.lap("water_sheet:25")
		if ra != rb:
			LapSpy_water_sheet.lap("water_sheet:26")
			parent[maxi(ra, rb)] = mini(ra, rb)
	LapSpy_water_sheet.lap("water_sheet:27")
	for r: int in range(reaches + 1):
		LapSpy_water_sheet.lap("water_sheet:28")
		parent[r] = _root(parent, r)
	LapSpy_water_sheet.lap("water_sheet:29")
	return parent

static func _root(parent: PackedInt32Array, r: int) -> int:
	LapSpy_water_sheet.lap("water_sheet:32")
	while parent[r] != r:
		LapSpy_water_sheet.lap("water_sheet:33")
		parent[r] = parent[parent[r]]
		LapSpy_water_sheet.lap("water_sheet:34")
		r = parent[r]
	LapSpy_water_sheet.lap("water_sheet:35")
	return r

## The pairs of reaches a fall stands between (Vector2i(lower id, higher id) -> true): their water never runs into one sheet, even
## where the two are of one group by another way round.
static func apart(steps: Array) -> Dictionary:
	LapSpy_water_sheet.lap("water_sheet:40")
	var pairs: Dictionary = {}
	LapSpy_water_sheet.lap("water_sheet:41")
	for step: Variant in steps:
		LapSpy_water_sheet.lap("water_sheet:42")
		if bool((step as Dictionary).get("fall", false)):
			LapSpy_water_sheet.lap("water_sheet:43")
			var a: int = int((step as Dictionary).get("upper", 0))
			LapSpy_water_sheet.lap("water_sheet:44")
			var b: int = int((step as Dictionary).get("lower", 0))
			LapSpy_water_sheet.lap("water_sheet:45")
			pairs[Vector2i(mini(a, b), maxi(a, b))] = true
	LapSpy_water_sheet.lap("water_sheet:46")
	return pairs

## How many reaches each group has (by the group's id).
static func group_sizes(group: PackedInt32Array) -> PackedInt32Array:
	LapSpy_water_sheet.lap("water_sheet:50")
	var sizes := PackedInt32Array()
	LapSpy_water_sheet.lap("water_sheet:51")
	sizes.resize(group.size())
	LapSpy_water_sheet.lap("water_sheet:52")
	for r: int in range(1, group.size()):
		LapSpy_water_sheet.lap("water_sheet:53")
		sizes[group[r]] += 1
	LapSpy_water_sheet.lap("water_sheet:54")
	return sizes

## Whether the water of reaches r and q runs into one sheet.
static func joined(r: int, q: int, group: PackedInt32Array, parted: Dictionary) -> bool:
	LapSpy_water_sheet.lap("water_sheet:58")
	return r == q or (group[r] == group[q] and not parted.has(Vector2i(mini(r, q), maxi(r, q))))
