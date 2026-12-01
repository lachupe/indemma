# tier: fast
extends "res://tests/test_support.gd"

# The distance dial's STRUCTURE class (FEAT.297: DistanceDial.structure_at(), BuildingFront.dial_class(), sized(), structure_t(),
# hold_structures()), synthetic, no map: the rules, for any numbers in data/render/distance_dial.json.
#   - Which models are on it: a house, a hut, a chapel and a house model on its pad are; a tower, a dark tower, a gate, a town, a door
#     in rock are not (they keep their size), nor anything cut into the land or standing in a miniature's room.
#   - Near is the bake's size: at t = 0 the factor is 1; it never rises with t, is never over 1 (never taller than near) and never
#     under the class's size_far; with the dial off it is 1.
#   - The door stays put: a building sized at any factor keeps its door's foot where it stood, so the land laid to the door's
#     floor meets it at every t, and its top never rises over its near top.
#   - The building the figure is in or beside is near, at any zoom; a building far off is drawn at the far size; a model off the dial
#     (a tower) never changes; the near transform is taken again when something stands the model anew.
#
#   ./run.sh --headless --script tests/structure_dial_smoke.gd

var failed: bool = false

func run() -> void:
	class_rule()
	size_rule(DistanceDial.numbers())
	size_rule(DistanceDial.with("classes", {"structure": {"size_far": 0.3, "count_far": 1.0}}))
	door_rule()
	await follow_rule()
	print("Structure dial smoke: %d checks" % checks_run)
	end_test(1 if failed else 0)

func class_rule() -> void:
	for piece: String in ["house", "hut", "chapel"]:
		check_eq(BuildingFront.dial_class(piece, false, false, false), DistanceDial.STRUCTURE, "a %s's front is a structure" % piece)
		check_eq(BuildingFront.dial_class(piece, false, true, false), DistanceDial.OFF, "a %s cut into the land keeps its size" % piece)
		check_eq(BuildingFront.dial_class(piece, false, false, true), DistanceDial.OFF, "a %s in a miniature's room keeps its frame's scale" % piece)
	for piece: String in ["tower", "dark_tower", "gate", "town", "rockdoor", ""]:
		check_eq(BuildingFront.dial_class(piece, false, false, false), DistanceDial.OFF, "a front of piece '%s' keeps its size" % piece)
	check_eq(BuildingFront.dial_class("", true, false, false), DistanceDial.STRUCTURE, "a house model on its pad is a structure")
	check_eq(DistanceDial.NAMES.get(DistanceDial.STRUCTURE, ""), "structure", "the class has its name in the data file")

func size_rule(dial: Dictionary) -> void:
	var far: float = DistanceDial.size_far(dial, DistanceDial.STRUCTURE)
	check(far > 0.0 and far < 1.0, "the numbers shrink a building far off: size_far %.2f" % far)
	check_eq(DistanceDial.structure_at(dial, 0.0), 1.0, "near is the bake's size")
	var last: float = INF
	var fine: bool = true
	for step: int in range(0, 41):
		var t: float = step / 40.0
		var factor: float = DistanceDial.structure_at(dial, t)
		fine = fine and factor <= 1.0 and factor >= far - 0.0001 and factor <= last + 0.0001
		last = factor
	check(fine, "the factor never rises with t, never over 1 nor under size_far %.2f" % far)
	check(is_equal_approx(DistanceDial.structure_at(dial, 1.0), far), "at t = 1 a building is at size_far")
	var off: Dictionary = dial.duplicate(true)
	off["on"] = false
	check_eq(DistanceDial.structure_at(off, 1.0), 1.0, "the dial off leaves a building at its size")

func door_rule() -> void:
	# a model 6 wide, 5 tall, 4 deep, its door on its -Z face, stood turned and scaled down to its row
	var box := AABB(Vector3(-3.0, 0.0, -2.0), Vector3(6.0, 5.0, 4.0))
	var door := Vector3(box.get_center().x, box.position.y, box.position.z)
	var stood := Transform3D(Basis(Vector3.UP, 0.7).scaled(Vector3.ONE * 0.8), Vector3(12.0, 3.0, -5.0))
	var mark: Array = [stood, door, 1.0]
	var fine: bool = true
	var low: bool = true
	var near_top: float = (stood * Vector3(0.0, box.end.y, 0.0)).y
	for factor: float in [1.0, 0.9, 0.7, 0.56, 0.3]:
		var at: Transform3D = BuildingFront.sized(mark, factor)
		fine = fine and (at * door).is_equal_approx(stood * door)
		low = low and (at * Vector3(0.0, box.end.y, 0.0)).y <= near_top + 0.0001
	check(fine, "the door's foot stays where it stood at every size")
	check(low, "a building's top never rises over its near top")
	check(BuildingFront.sized(mark, 1.0).is_equal_approx(stood), "at 1 the building stands as stood")

func follow_rule() -> void:
	var dial: Dictionary = DistanceDial.numbers()
	var house := made_root("100", Vector3(200.0, 0.0, 0.0))
	var tower := made_root("101", Vector3(-200.0, 0.0, 0.0))
	var stood: Transform3D = house.icon.transform
	house.icon.set_meta(BuildingFront.STRUCTURE_META, [stood, Vector3.ZERO, 1.0])
	var tower_stood: Transform3D = tower.icon.transform
	await process_frame
	var roots: Array = [house, tower]
	BuildingFront.hold_structures(roots, dial, Vector3.ZERO, 1.0, "999")
	var far: float = DistanceDial.size_far(dial, DistanceDial.STRUCTURE)
	check(is_equal_approx(house.icon.transform.basis.get_scale().x, stood.basis.get_scale().x * far), "a building far off is at the far size")
	check(house.icon.transform.origin.is_equal_approx(stood.origin), "it is sized about its door")
	check(tower.icon.transform.is_equal_approx(tower_stood), "a model off the dial (a tower) never changes")
	BuildingFront.hold_structures(roots, dial, Vector3.ZERO, 1.0, "100")
	check(house.icon.transform.is_equal_approx(stood), "the building beside the figure is near, zoomed out too")
	check_eq(BuildingFront.structure_t(dial, house, Vector3(200.0, 0.0, 0.0), Vector3.ZERO, 0.0, "999"), 1.0, "far off by distance alone t is 1")
	var moved := Transform3D(Basis.IDENTITY, Vector3(210.0, 1.0, 4.0))
	house.icon.transform = moved
	BuildingFront.hold_structures(roots, dial, Vector3.ZERO, 0.0, "100")
	check(house.icon.transform.is_equal_approx(moved), "a model stood anew is its new near transform")
	house.queue_free()
	tower.queue_free()

## A space root entered from room `outside`, its icon at `at`.
func made_root(outside: String, at: Vector3) -> LocalSpaceRoot:
	var made := LocalSpaceRoot.new()
	made.entry = {"room": outside, "dir": "north"}
	made.space = StringName("space-" + outside)
	root.add_child(made)
	made.icon = PortalIcon.new()
	made.add_child(made.icon)
	made.icon.transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.9), at)
	return made
