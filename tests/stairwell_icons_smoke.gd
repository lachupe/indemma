# tier: map
extends "res://tests/test_support.gd"

# FIX.518 (the user, 2026-11-14: "all exits down into an instance are broken right now. All are replaced by default rocks and a black
# circle standing vertically"): what stands at the stairwell of a space entered by a way up or down is the head of a stair or the rim
# of a shaft (LocalSpaceRoot.stairwell_model(), STAIRWELL_ICONS), never the space's own outside -- a hand's icon "cave" for a cave
# instance entered by a way down drew PortalIcon's cave mouth, a rock heap with its dark opening upright, over the floor's hole.
# A hand's own choice among the two stands; a model a hand stands there goes by `stairwell_model`, not the icon. One exception, by rule
# (FIX.636, Fable 2026-11-25): a cave entered by a way UP out of a river is its mouth on the bank side (BankMouth), never a shaft in the water.
#
#   ./run.sh --headless --script tests/stairwell_icons_smoke.gd -- --map=$(tools/store_paths.py map)
# Without --map only the rule's half runs.

const MapReportTool = preload("res://tools/map_report.gd")
const MapSource = preload("res://tests/map_source.gd")

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var cave_by_hand: Dictionary = {"icon": "cave", "icon_by": "hand"}
	check_eq(LocalSpaceRoot.stairwell_model(cave_by_hand, "hole"), "shaft", "a hand's cave entered by a hole down: a shaft's rim")
	check_eq(LocalSpaceRoot.stairwell_model(cave_by_hand, "slope"), "stair", "a hand's cave entered by a slope down: a stair's head")
	check_eq(LocalSpaceRoot.stairwell_model({"icon": "door", "icon_by": "hand"}, "trapdoor"), "shaft", "a hand's door over a trapdoor: a shaft's rim")
	check_eq(LocalSpaceRoot.stairwell_model({"icon": "cave", "icon_by": "rule"}, ""), "shaft", "no kind of way and a cave icon: a shaft's rim")
	check_eq(LocalSpaceRoot.stairwell_model({"icon": "stair", "icon_by": "hand"}, "climb"), "stair", "a hand's stair over a climb stands")
	check_eq(LocalSpaceRoot.stairwell_model({"icon": "shaft", "icon_by": "rule"}, "stairs"), "stair", "the rules' guess gives way to the room's own way")
	var map_path: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="):
			map_path = argument.trim_prefix("--map=")
	if not map_path.is_empty():
		map_checks(map_path)
	print("Stairwell icons smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

## Every space of the map entered by a way up or down (MapLayout.front_way()), a legend's home's hatch aside: its stairwell model is
## one of STAIRWELL_ICONS, the hand's icon whatever it is.
func map_checks(map_path: String) -> void:
	var loaded: Dictionary = MapReportTool.load_map(map_path, MapSource.layers())
	if loaded.has("error"):
		check(false, str(loaded["error"]))
		return
	var catalogue: MapCatalogue = loaded["catalogue"]
	var overlay: MapOverlay = loaded["overlay"]
	var vertical: int = 0
	var banks: int = 0
	var wrong: Array[String] = []
	for id: StringName in SpaceNesting.space_ids(catalogue.layout):
		var record: Dictionary = catalogue.layout.space(id)
		if LocalSpaceRoot.vertical_of(catalogue.layout.front_way(id)).is_empty() or LayoutPlacement.door_only(record):
			continue
		vertical += 1
		var model: String = LocalSpaceRoot.stairwell_model_of(catalogue, overlay, record)
		var front: Dictionary = catalogue.layout.front_way(id)
		var bank: bool = model == "cave" and not BankMouth.way_of(catalogue, id, record, front).is_empty()
		banks += int(bank)
		check(not bank or str(front.get("dir", "")) == "up", "%s: only a way up out of a river is a bank mouth, never a way down (FIX.518)" % id)
		if not model in LocalSpaceRoot.STAIRWELL_ICONS and not bank:
			wrong.append("%s (%s by %s: %s)" % [id, record.get("icon", ""), record.get("icon_by", ""), model])
	print("  %d spaces entered by a way up or down (%d caves up out of a river at their bank); %d drawn otherwise than a stair's head or a shaft's rim" % [vertical, banks, wrong.size()])
	check(vertical > 100, "the map has its spaces entered by a way up or down (%d)" % vertical)
	check(wrong.is_empty(), "every way up or down into a space stands as a stair's head or a shaft's rim: %s" % [wrong.slice(0, 8)])
