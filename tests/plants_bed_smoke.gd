# tier: fast
extends "res://tests/test_support.gd"

# A plant beds into sloping ground as a stone does; furniture and trees are set down (FIX.841; the coordinator, 2026-12-03: "a plant's base
# goes into sloping ground, as roots do"; a bush at 15257 stood 0.25 over its way's slope). A rule by kind (NatureKit.is_plant()), checked
# on the kinds' pieces, and the share of its height seat() lets each kind down (MapProps.sink_share()):
#
#   - bushes, hedges, grass, ferns, flowers, scrub, reeds are plants; trees, rocks and furniture are not;
#   - a plant sinks as far as a stone (SEAT_SINK.y), anything set down only SEAT_SINK.x.
#
#   ./run.sh --headless --script tests/plants_bed_smoke.gd

var failed: bool = false

func run() -> void:
	for piece: String in ["bush", "bush_large", "bush_thorn", "hedge_leaf_a", "grass_large", "ferns", "flower_red", "scrub_low", "reed", "tufts", "shrubs"]:
		check(NatureKit.is_plant(piece), "%s is a plant" % piece)
	for piece: String in ["tree_broadleaf", "fir_small", "rock_small", "boulder", "chair", "table", "barrel_wood", "planks", "stump", "log"]:
		check(not NatureKit.is_plant(piece), "%s is no plant" % piece)
	check(is_equal_approx(MapProps.sink_share(MapProps.BED_PLANT), MapProps.SEAT_SINK.y), "a plant sinks as far as a stone (%.2f)" % MapProps.SEAT_SINK.y)
	check(is_equal_approx(MapProps.sink_share(""), MapProps.SEAT_SINK.x), "a thing set down sinks %.2f of its height" % MapProps.SEAT_SINK.x)
	check(MapProps.sink_share(MapProps.BED_PLANT) > MapProps.sink_share(""), "a plant beds deeper than furniture")
	end_test(1 if failed else 0)
