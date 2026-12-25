class_name LandPlaceRooms
extends RefCounted

const SIDE: int = LandPlaceTile.SIDE
const WHOLE: int = LandPlaceTile.WHOLE
const LIT_SIDE: int = 19
const CELL_UNITS: int = int(Grid.SIZE)
const LIT: int = 1
const UNLIT: int = 2
const FAR_CAP: int = 255
const STRIP: int = 9
const KEEP: int = 128

static func cell_of(texel: int) -> int:
	return (texel + LandPlaceFile.APRON) / CELL_UNITS

static func states(owner: PackedByteArray, lit: PackedByteArray) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(SIDE * SIDE)
	for j: int in range(SIDE):
		var row: int = cell_of(j)
		for i: int in range(SIDE):
			var o: int = owner[j * SIDE + i]
			if o == 0:
				continue
			var said: int = o - 1
			out[j * SIDE + i] = LIT if lit[(row + said / 3) * LIT_SIDE + cell_of(i) + said % 3] == 1 else UNLIT
	return out

static func distances(state: PackedByteArray) -> PackedInt32Array:
	var d := PackedInt32Array()
	d.resize(SIDE * SIDE)
	for t: int in range(SIDE * SIDE):
		d[t] = 0 if state[t] == LIT else FAR_CAP
	for j: int in range(SIDE):
		for i: int in range(SIDE):
			var t: int = j * SIDE + i
			var best: int = d[t]
			if i > 0:
				best = mini(best, d[t - 1] + 3)
			if j > 0:
				best = mini(best, d[t - SIDE] + 3)
				if i > 0:
					best = mini(best, d[t - SIDE - 1] + 4)
				if i < SIDE - 1:
					best = mini(best, d[t - SIDE + 1] + 4)
			d[t] = best
	for j: int in range(SIDE - 1, -1, -1):
		for i: int in range(SIDE - 1, -1, -1):
			var t: int = j * SIDE + i
			var best: int = d[t]
			if i < SIDE - 1:
				best = mini(best, d[t + 1] + 3)
			if j < SIDE - 1:
				best = mini(best, d[t + SIDE] + 3)
				if i < SIDE - 1:
					best = mini(best, d[t + SIDE + 1] + 4)
				if i > 0:
					best = mini(best, d[t + SIDE - 1] + 4)
			d[t] = best
	return d

static func lay(tile: LandPlaceTile, body: PackedByteArray, lit: PackedByteArray) -> void:
	var state: PackedByteArray = states(body.slice(0, SIDE * SIDE), lit)
	if state.count(UNLIT) == 0:
		return
	var near_at: int = SIDE * SIDE
	var far_at: int = near_at + WHOLE * WHOLE * 3
	var keep := PackedByteArray()
	keep.resize(SIDE * SIDE)
	if state.count(LIT) > 0:
		var d: PackedInt32Array = distances(state)
		for t: int in range(SIDE * SIDE):
			if state[t] == UNLIT and d[t] < STRIP:
				keep[t] = (STRIP - d[t]) * KEEP / STRIP
	var far: PackedByteArray = tile.layers[LandPlaceTile.FAR]
	var whole: PackedByteArray = tile.whole
	for j: int in range(SIDE):
		for i: int in range(SIDE):
			var t: int = j * SIDE + i
			if state[t] != UNLIT:
				continue
			var k: int = keep[t]
			for c: int in range(3):
				far[t * 4 + c] = _mixed(far[t * 4 + c], body[far_at + t * 3 + c], k)
			for b: int in range(2):
				for a: int in range(2):
					var w: int = (2 * j + b) * WHOLE + 2 * i + a
					for c: int in range(3):
						whole[w * 4 + c] = _mixed(whole[w * 4 + c], body[near_at + w * 3 + c], k)

static func _mixed(base: int, plain: int, keep: int) -> int:
	return plain if keep == 0 else (plain * (256 - keep) + base * keep) >> 8
