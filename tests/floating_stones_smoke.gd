# tier: fast
extends "res://tests/test_support.gd"

# The seating rule of a side's rocks against a face (FIX.299; the user at 261 The Nan Duin, 2026-10-26: "there are floating
# stones"), no map:
#   rule     RoomBorders.against_a_face(): a face rising through a rock's footprint (more than FACE_SHARE of its height, as steep
#            as FACE_STEEP) is found from its middle, flat ground, a hillside and a drop's edge are not;
#   bank     a lip's rocks laid along the foot of a bank face rising inside the room (build_rock_run(), as 261's south side over
#            the river) stand off the face: none of them astride it or hanging by the census's own measure
#            (tools/floating_stones_census.gd off_the_land()), and the side keeps rocks, stepped in onto the bank.
#
#   ./run.sh --headless --script tests/floating_stones_smoke.gd

const Census = preload("res://tools/floating_stones_census.gd")

var failed: bool = false

## A bank: flat at 0 to `foot` (z, the room's south), then a face rising `rise` a unit to `top`.
static func bank(foot: float, rise: float, top: float) -> Callable:
	return func(at: Vector3) -> float: return clampf((at.z - foot) * rise, 0.0, top)

func run() -> void:
	var flat: Callable = func(_at: Vector3) -> float: return 0.0
	var hill: Callable = func(at: Vector3) -> float: return at.z * 0.6
	var drop: Callable = func(at: Vector3) -> float: return 0.0 if at.z < 1.0 else -8.0
	var face: Callable = bank(1.0, 6.0, 8.0)
	check(not RoomBorders.against_a_face(flat, Vector3.ZERO, 1.5, 2.5), "flat ground: no face")
	check(not RoomBorders.against_a_face(hill, Vector3.ZERO, 1.5, 2.5), "a hillside of 0.6 rising 0.9 under a rock 2.5 high: no face")
	check(not RoomBorders.against_a_face(drop, Vector3.ZERO, 1.5, 2.5), "a drop's edge is over_an_edge()'s, no face")
	check(RoomBorders.against_a_face(face, Vector3.ZERO, 1.5, 2.5), "a face rising a unit off the middle of a rock 1.5 in half width: a face")
	check(not RoomBorders.against_a_face(face, Vector3(0.0, 0.0, -2.0), 1.5, 2.5), "the same rock 3 units off the face's foot: none")
	check(not RoomBorders.on_a_face(face, Vector3.ZERO), "on_a_face() alone missed it (the cause at 261)")
	# A lip along the south side of a room whose bank face rises 2 to 3 units in from the side (261 over the river).
	var view := MapRoomView.new()
	root.add_child(view)
	var holder := Node3D.new()
	view.add_child(holder)
	var stood: int = 0
	var off: PackedStringArray = []
	for n: int in range(24):
		for child: Node in holder.get_children():
			child.free()
		var site := BorderSite.new()
		site.kind = "natural"
		site.side = 3
		site.normal = Vector3(0.0, 0.0, 1.0)
		site.line = Vector3(0.0, 0.0, Grid.SIZE * 0.5)
		site.accent = "lip"
		site.key = "bank%d" % n
		site.cover = Vector2(-Grid.SIZE, Grid.SIZE)
		var foot: float = Grid.SIZE * 0.5 - 2.0 - 0.05 * n
		site.ground = bank(foot, 5.0, 8.0)
		var batch := BarrierBatch.new(holder, 3)
		stood += RoomBorders.build_rock_run(view, batch, site, false)
		batch.commit()
		for piece: Dictionary in BarrierBatch.pieces_under(holder):
			var shape: MultiMeshInstance3D = piece["batch"]
			var place: Transform3D = piece["place"]
			var box: AABB = place * shape.multimesh.mesh.get_aabb()
			var verdict: Vector2 = Census.off_the_land(site.ground, box, place.origin, Census.foot_radius(place, shape.multimesh.mesh.get_aabb()))
			if verdict != Vector2.ZERO:
				off.append("%s at %.1f,%.1f: %s" % [site.key, box.get_center().x, box.get_center().z, verdict])
	check(off.is_empty(), "no rock of a lip along a bank's foot stands astride its face or hangs: %s" % [off])
	check(stood >= 24 * 6, "the side keeps its rocks, stepped in onto the bank: %d" % stood)
	view.free()
	if not failed:
		print("PASS: floating stones: a face through a rock's footprint is found; a lip along a bank's foot stands off its face")
	end_test(1 if failed else 0)
