# tier: fast
extends "res://tests/test_support.gd"

# A way down's opening stands where the BAKE decided (FIX.518, FIX.606, block B10 step a): the plate's `openings` record (surface.json,
# bake/vertical_ways.py: {"down": [east, north, r]}, units from the room's middle) is read by RoomGround.opening_of(), and the game never
# searches the plate for a spot. A made-up plate and entries: the record is read as it stands, a plate with none gives null, and the
# record's opening lies on the plate it was written for (RoomGround.opening_on(), the check the bake's records satisfy where the plate holds one).

var failed: bool = false

func run() -> void:
	check(RoomGround.HOLE_REACH >= RoomLayout.HOLE.size.length() * 0.5 - 0.01, "HOLE_REACH covers the opening at any facing: %.2f" % RoomGround.HOLE_REACH)
	var radii := PackedFloat32Array()
	for k: int in range(PlateRim.BEARINGS):
		radii.append(5.0 + 1.5 * cos(TAU * k / PlateRim.BEARINGS))      # wider to the east, narrower to the west
	var entry: Dictionary = {"rim": Array(radii), "c": [0.05, -0.03], "middle": [0.0, 0.0], "openings": {"down": [1.5, 0.5, 2.65]}}
	var spot: Variant = RoomGround.opening_of(entry)
	check(spot is Vector2 and (spot as Vector2).is_equal_approx(Vector2(1.5, 0.5)), "The bake's spot is read as written: %s" % [spot])
	var plate: Dictionary = RoomGround.plate_from(entry, Vector2.ZERO)
	check(spot is Vector2 and RoomGround.opening_on(plate, spot as Vector2), "The recorded opening lies on the plate, HOLE_MARGIN inside its rim")
	check(RoomGround.opening_of({"rim": Array(radii), "c": [0.0, 0.0]}) == null, "A plate with no record gives none: the game does not look for a spot")
	check(RoomGround.opening_of({"openings": {"up": [1.0, 1.0, 2.65]}}) == null, "Only a way down has a record")
	check(RoomGround.opening_of({"openings": {"down": [1.0]}}) == null, "A short record gives none")
	end_test(1 if failed else 0)
