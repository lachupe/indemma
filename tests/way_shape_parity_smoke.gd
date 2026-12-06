# tier: fast
extends "res://tests/test_support.gd"

const KINDS: Array = [null, "", "lift"]
const SIZES: Array = [null, [1.0, 1.0], [2.6, 3.4], [0.7, 6.2]]
const FACINGS: Array = [null, 0.0, 90.0, 180.0, 270.0, 37.5, -112.25]
const SPOTS: Array = [null, [0.0, 0.0], [3.25, -2.5], [1.5, 4.0, 0.6], [-6.1, 0.3, -1.7]]
const EXTRAS: Array = [{}, {"facing_way": "arrow"}]
const LOCAL := Vector3(1.0, 0.5, -2.0)
const OFFSETS := Rect2(0.3, 0.1, 1.7, 0.9)

var failed: bool = false

func run() -> void:
	var anchors: Array = made_up()
	var path: String = test_path("way_shape_parity.json")
	JsonFile.write(path, anchors)
	var printed: Array = []
	var code: int = OS.execute("python3", [ProjectSettings.globalize_path("res://tools/ways_parity.py"), "shapes",
		ProjectSettings.globalize_path(path)], printed)
	check(code == 0, "bake/ways/shape.py answers the made-up anchors: %s" % [printed])
	var parsed: Variant = JSON.parse_string(str(printed[0])) if code == 0 else null
	var theirs: Array = []
	if parsed is Array:
		theirs = parsed
	check(theirs.size() == anchors.size(), "One answer an anchor, %d asked" % [anchors.size()])
	if failed:
		end_test(1)
		return
	var apart: PackedStringArray = PackedStringArray()
	for i: int in range(anchors.size()):
		var anchor: Dictionary = anchors[i]
		var ours: Dictionary = values(anchor)
		var answer: Dictionary = theirs[i]
		for name: String in ours:
			if str(answer.get(name, "")) != str(ours[name]) and apart.size() < 12:
				apart.append("%s of %s: WayShape %s, Python %s" % [name, anchor, ours[name], answer.get(name, "none")])
	check(apart.is_empty(), "A shape is the same number in the game and in the Python rules, bit for bit: %s" % ["\n".join(apart)])
	check(not WayShape.kinds().is_empty() and WayShape.size("stairs").y > 0.0 and WayShape.deck_width() > 0.0 and WayShape.stair_most() > Grid.LEVEL_HEIGHT,
		"WayShape answers from the table: kinds, a size, the deck's width, the highest stair")
	end_test(1 if failed else 0)

func made_up() -> Array:
	var anchors: Array = []
	for kind: Variant in KINDS + Array(WayShape.kinds()):
		for size: Variant in SIZES:
			for facing: Variant in FACINGS:
				for at: Variant in SPOTS:
					for extra: Dictionary in EXTRAS:
						var anchor: Dictionary = extra.duplicate()
						if kind != null:
							anchor["way"] = kind
						if size != null:
							anchor["size"] = size
						if facing != null:
							anchor["facing"] = facing
						if at != null:
							anchor["at"] = at
						anchors.append(anchor)
	return anchors

func values(anchor: Dictionary) -> Dictionary:
	var out: Dictionary = {"arrow_only": bits([1.0 if WayShape.arrow_only(anchor) else 0.0])}
	var size: Vector2 = WayShape.size_of(anchor)
	var spot: Vector3 = WayShape.point(anchor)
	var mouth: Vector3 = WayShape.mouth(anchor)
	out["size_of"] = bits([size.x, size.y])
	out["footprint"] = rect_bits(WayShape.footprint(anchor))
	out["hole"] = rect_bits(WayShape.hole(anchor))
	out["mouth"] = bits([mouth.x, mouth.y, mouth.z])
	out["point"] = bits([spot.x, spot.y, spot.z])
	for direction: String in ["up", "down"]:
		var turn: float = WayShape.exit_turn(direction, anchor)
		var inside: Vector3 = WayShape.in_room(direction, anchor, LOCAL)
		out["exit_turn " + direction] = bits([turn])
		out["in_room " + direction] = bits([inside.x, inside.y, inside.z])
		out["stairwell_rect " + direction] = rect_bits(WayShape.stairwell_rect(direction, anchor))
		out["turned_rect " + direction] = rect_bits(WayShape.turned_rect(OFFSETS, spot, turn))
	return out

func rect_bits(rect: Rect2) -> String:
	return bits([rect.position.x, rect.position.y, rect.size.x, rect.size.y])

func bits(numbers: Array) -> String:
	var held := PackedByteArray()
	held.resize(numbers.size() * 8)
	for i: int in range(numbers.size()):
		held.encode_double(i * 8, float(numbers[i]))
	return held.hex_encode()
