# tier: map own
extends "res://tests/test_support.gd"

# The live area (docs/current/map-knowledge.md, "The found layer"): a hand's layer over the shipped ones that
# states what the space rules read is laid out as the rules lay it out, found.json giving the rest. With --map:
#
# - a layer stating `building: false` on the Prancing Pony's rooms and the open sky over one room of a cave found.json
#   holds: the load reads the live area ("live area"), of fewer than SpaceRulesLoad.LIVE_AREA_LIMIT rooms, takes the rules'
#   answer for a few spaces only and found.json's for the others, and lays the map out exactly as a load that computes
#   every space with that layer (the fingerprint after commit(), and every space laid out);
# - the statement reaches something: the cave is not what found.json says;
# - a sky stated over a whole terrain (FOREST) is too many rooms: the rules' path ("computed"), laid out as computed.
#
#   ./run.sh --headless --script tests/found_live_area_smoke.gd -- --map=/path/to/arda.xml

const MapSource = preload("res://tests/map_source.gd")
const Equivalence = preload("res://tests/found_equivalence_smoke.gd")

var failed: bool = false

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	var catalogue := MapCatalogue.new()
	check(catalogue.load_map(map_path), "the map reads")
	var shipped := MapOverlay.new()
	check(OverlayMerge.load_files(shipped, MapSource.layers(), catalogue, false), "the shipped layers read: " + shipped.error)
	var stored: SpaceRules = SpaceRulesLoad.from_found(shipped.found, catalogue)
	check(not stored.entries.is_empty(), "found.json holds the map's spaces: %d" % stored.entries.size())
	var pony: Array[String] = []
	for id: String in catalogue.room_table.ids():
		if catalogue.room_table.name_of(id).contains("Prancing Pony"):
			pony.append(id)
	var cave_id: StringName = &""
	var cave_room: String = ""
	for id: StringName in stored.entries:
		var entry: Dictionary = stored.entries[id]
		if entry.get("rule") == "cave" and (entry.get("members", []) as Array).size() >= 4:
			cave_id = id
			cave_room = str(entry["members"][1])
			break
	check(not pony.is_empty() and not cave_room.is_empty(), "the Prancing Pony's rooms (%d) and a cave's room (%s of %s)" % [pony.size(), cave_room, cave_id])
	var said: Dictionary = OverlaySchema.empty()
	for id: String in pony:
		said["rooms"][id] = {"building": false}
	said["rooms"][cave_room] = {"sky": "open"}
	var said_path: String = test_path("found_live_area.json")
	check(AtomicFile.write_text(said_path, OverlayIO.layout(said)) == OK, "the hand's layer is written")
	var layers: Array[String] = MapSource.layers(said_path)

	var computed: LayoutPipeline.LayoutResult = lay(map_path, layers, false)
	var area: LayoutPipeline.LayoutResult = lay(map_path, layers, true)
	var state: Dictionary = area.rules.found_state
	check(state.get("state") == "live area" and int(state.get("rooms", 0)) == pony.size() + 1 and int(state.get("rooms", 0)) < SpaceRulesLoad.LIVE_AREA_LIMIT,
		"the live area, of the rooms stated: %s" % [state])
	var taken: int = int(state.get("spaces", -1))
	check(taken > 0 and taken < stored.entries.size(), "the rules' answer for the spaces of the rooms stated, found.json's for the other %d: %s" % [stored.entries.size() - taken, taken])
	check(LayoutPipeline.fingerprint(area) == LayoutPipeline.fingerprint(computed), "laid out as the rules lay it out with the layer")
	var different: Array[String] = []
	for id: StringName in SpaceRead.space_ids(computed.layout):
		if var_to_str(Equivalence.without_scores(computed.layout.space(id))) != var_to_str(Equivalence.without_scores(area.layout.space(id))):
			different.append(str(id))
	check(different.is_empty() and SpaceRead.space_ids(computed.layout) == SpaceRead.space_ids(area.layout),
		"every space laid out is equal: %s" % [different.slice(0, 10)])
	var now: Dictionary = computed.rules.entries.get(cave_id, {})
	check(now.is_empty() or not SpaceRulesLoad.same_space(stored.entries[cave_id], now), "the open sky reaches the cave %s" % cave_id)

	# A terrain's sky: too many rooms.
	var wide: Dictionary = OverlaySchema.empty()
	wide["terrain"]["FOREST"] = {"sky": "roofed"}
	var wide_path: String = test_path("found_live_area_wide.json")
	check(AtomicFile.write_text(wide_path, OverlayIO.layout(wide)) == OK, "a terrain's layer is written")
	var wide_layers: Array[String] = MapSource.layers(wide_path)
	var whole: LayoutPipeline.LayoutResult = lay(map_path, wide_layers, true)
	check(whole.rules.found_state.get("state") == "computed" and str(whole.rules.found_state.get("why", "")).contains("over"),
		"a terrain's sky is too many rooms: the rules' path: %s" % [whole.rules.found_state])
	check(LayoutPipeline.fingerprint(whole) == LayoutPipeline.fingerprint(lay(map_path, wide_layers, false)), "laid out as computed")
	print("Found live area smoke: %s (%d checks)" % ["FAILED" if failed else "ok", checks_run])
	end_test(1 if failed else 0)

func lay(map_path: String, layers: Array[String], use_found: bool) -> LayoutPipeline.LayoutResult:
	var options := LayoutPipeline.Options.new()
	options.edited_path = layers[layers.size() - 1]
	options.use_found = use_found
	# The live area is the editor's relayout's only (TODO 2.22); a plain load reads found.json's answers.
	options.live_edits = true
	options.check_edits = false
	var result: LayoutPipeline.LayoutResult = LayoutPipeline.load(map_path, layers, options)
	check(result.error.is_empty(), "the map lays out: %s" % result.error)
	LayoutPipeline.commit(result)
	return result
