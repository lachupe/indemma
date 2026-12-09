# tier: fast
extends "res://tests/test_support.gd"

# A loose arch faces the way it stands on (ArchBearing; the user, 2026-11-05): the bearing rule on synthetic exits.
#
#   ./run.sh --headless --script tests/arch_bearing_smoke.gd

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	check(RoomProps.load_rules(), "The prop rules load: " + RoomProps.error)
	check_arch_bearing()
	end_test(1 if failed else 0)

## A loose arch faces the way it stands on (ArchBearing.way_bearing(); the user, 2026-11-05): a rule on synthetic exits, with
## its negations: off the middle toward a side with an exit it takes that side's axis, toward a side without one it
## falls back to the exits' axis; in the middle the axis with more exits, a ROAD breaking a tie; and every arch kind is
## marked along_way.
func check_arch_bearing() -> void:
	var way := func(flags: Array = ["EXIT"]) -> Dictionary:
		return {"outgoing": ["1"], "flags": flags}
	var east_west: Dictionary = {"east": way.call(), "west": way.call()}
	var cross: Dictionary = {"north": way.call(), "south": way.call(), "east": way.call(["EXIT", "ROAD"]), "west": way.call(["EXIT", "ROAD"])}
	check(ArchBearing.way_bearing(east_west, Vector3.ZERO) == 90.0, "An arch in the middle of an east-west way lies along it")
	check(ArchBearing.way_bearing({"north": way.call(), "south": way.call()}, Vector3.ZERO) == 0.0, "... and of a north-south way along that")
	check(ArchBearing.way_bearing(cross, Vector3.ZERO) == 90.0, "At a crossing the road's axis wins the tie")
	check(ArchBearing.way_bearing({"north": way.call(), "east": way.call()}, Vector3(5.0, 0.0, 0.0)) == 90.0,
		"Off the middle toward an exit (east) it stands on that way")
	check(ArchBearing.way_bearing({"north": way.call(), "south": way.call(), "east": way.call()}, Vector3(0.0, 0.0, -5.0)) == 0.0,
		"Toward the north exit it lies north-south")
	check(ArchBearing.way_bearing(east_west, Vector3(0.0, 0.0, -5.0)) == 90.0, "Toward a side with no exit it keeps the exits' axis")
	for kind: String in ["archway", "opening_grown_arch_living", "opening_grown_arch_dead", "opening_root_arch"]:
		check(bool((PropNames.kinds().get(kind, {}) as Dictionary).get("along_way", false)), "Arch kind %s faces its way" % kind)
