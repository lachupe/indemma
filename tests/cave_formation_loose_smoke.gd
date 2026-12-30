# tier: fast
extends "res://tests/test_support.gd"

# A loose stone of a cave room (CaveFormations LOOSE: the stones, the rim stones at the lip of a way down) lies on the floor and
# grows from nothing, so it is drawn in the rock's own colour; its vertices never take the root tone of cave_formation.gdshader,
# which is the dark foot of a formation grown from the floor. Made-up room, one piece of each kind. Needs no map.
#
#   ./run.sh --headless --script tests/cave_formation_loose_smoke.gd

const KINDS: Array[String] = ["stones", "rim_stones", "stalagmite_stout"]

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var shapes: Array = []
	var pieces := PackedByteArray()
	for at: int in range(KINDS.size()):
		shapes.append(CaveFormations.make(KINDS[at]))
		var one := PackedByteArray()
		one.resize(CaveRoomField.PIECE)
		one[0] = at
		one.encode_s16(2, at * 4 * int(CaveRoomField.FLOOR_STEPS))
		one[8] = int(CaveFormations.SCALE_STEPS)
		one[9] = int(CaveFormations.SCALE_STEPS)
		pieces.append_array(one)
	var sets: Array = CaveFormationDraw.assemble([["room", 0, 0, 0, pieces]], {}, shapes, Color(0.45, 0.4, 0.35))
	var low: Array = sets[0]
	var colours: PackedColorArray = low[4]
	var counts: Array[int] = []
	for kind: String in KINDS:
		counts.append((CaveFormations.make(kind)[0] as PackedVector3Array).size())
	check_eq(colours.size(), counts[0] + counts[1] + counts[2], "the three pieces stand in the room")
	var first: int = 0
	for at: int in range(KINDS.size()):
		var least: float = 1.0
		for k: int in range(first, first + counts[at]):
			least = minf(least, colours[k].a)
		if KINDS[at] in CaveFormations.LOOSE:
			check_eq(least, 1.0, "%s: no vertex takes the root tone" % KINDS[at])
		else:
			check(least < 0.01, "%s: a grown piece keeps its dark root at the foot" % KINDS[at])
		first += counts[at]
	for kind: String in CaveFormations.LOOSE:
		var uvs: PackedVector2Array = CaveFormations.make(kind)[5]
		var blank: bool = not uvs.is_empty()
		for uv: Vector2 in uvs:
			blank = blank and uv.x > 0.75 and uv.y > 0.75
		check(blank, "%s: its picture lies in the blank cell" % kind)
	for kind: String in CaveFormations.MODELS:
		check_eq(int(CaveFormations.MODELS[kind][1]) != CaveFormations.BLANK, true, "%s: a model's cell is not the blank cell" % kind)
	for kind: String in CaveFormations.SHAPES:
		fronts_out(kind, CaveFormations.stand_in(kind))
	end_test(0)

func fronts_out(kind: String, shape: Array) -> void:
	var points: PackedVector3Array = shape[0]
	var normals: PackedVector3Array = shape[1]
	var indices: PackedInt32Array = shape[2]
	var drawn: int = 0
	var inward: int = 0
	for at: int in range(0, indices.size(), 3):
		var a: Vector3 = points[indices[at]]
		var front: Vector3 = (points[indices[at + 2]] - a).cross(points[indices[at + 1]] - a)
		if front.length() < 0.000001:
			continue
		drawn += 1
		if front.dot(normals[indices[at]] + normals[indices[at + 1]] + normals[indices[at + 2]]) <= 0.0:
			inward += 1
	check(drawn > 0 and inward == 0, "%s: every triangle shows the side its normals point to: %d of %d face inward" % [kind, inward, drawn])
