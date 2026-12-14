# tier: fast
extends "res://tests/test_support.gd"

const SeedMaps = preload("res://tests/seed_maps.gd")

# Where a load takes the spaces from (SpaceRulesLoad.for_load(), LayoutPipeline's "spaces" stage; docs/current/map-knowledge.md, "The found layer"),
# on the made-up map of tests/local_spaces_maps.gd, synthetic, with a found.json the found tool makes for
# it (tools/found_gd/steps/found_tool.gd: run, accept --all) and a layer of its own as the shipped spaces layer:
#
# - fresh, the stored spaces are read ("stored") and the layout is the rules' own: the same fingerprint as a load that
#   computes (Options.use_found off);
# - the map edited (another file, its hash another: ADR 0255, "We should never reference the map hash"): the stored spaces
#   still, quietly ("stored"), the same fingerprint; the header names no map;
# - a header made by other rules: the stored spaces still, said aloud ("rules changed");
# - no found layer: the rules' path, quietly;
# - the shipped layers stating a sky otherwise than found.json was made with: the stored spaces still, said aloud
#   ("layers changed", TODO 2.22: found.json is frozen base data), laid out as the stored load;
# - an edited layer stating one: the same by default; with Options.live_edits (the editor's relayout) the live area,
#   the rules' answer where the statement reaches and found.json's elsewhere, and the computed fingerprint with that
#   layer;
# - a hand's entry asking for a rules' space found.json does not hold: the stored spaces, its id said in `why`;
#   it and an own space whose rooms the map lacks are SpaceRulesLoad.unbound_entries() (FIX.660); `members` only on a rejection.
#
#   ./run.sh --headless --script tests/found_stale_smoke.gd

const FoundTool = preload("res://tools/found_gd/steps/found_tool.gd")
const LocalSpaces = preload("res://tests/local_spaces_maps.gd")

var failed: bool = false
var map_path: String = ""
var layer_path: String = ""

func run() -> void:
	var dir: String = test_path("found_stale_smoke")
	DirAccess.make_dir_recursive_absolute(dir)
	map_path = dir + "/map.xml"
	layer_path = dir + "/spaces.json"
	var found_path: String = dir + "/found.json"
	SeedMaps.write(map_path, LocalSpaces.made_up_map())
	check(AtomicFile.write_text(layer_path, OverlayIO.layout(OverlaySchema.empty())) == OK, "the spaces layer is written")
	var arguments: PackedStringArray = ["--map=" + map_path, "--found=" + found_path, "--spaces=" + layer_path,
		"--layers=" + layer_path, "--dir=" + dir + "/work"]
	var runner := FoundTool.new()
	runner.echo = false
	var ran: Dictionary = runner.main(arguments + PackedStringArray(["run"]))
	check(ran["code"] == FoundTool.DONE, "found run: %s %s" % [ran["out"], ran["err"]])
	var decider := FoundTool.new()
	decider.echo = false
	var parsed: Dictionary = decider.configure(arguments + PackedStringArray(["accept", "--all"]))
	var accepted: Dictionary = decider.decide("accept", (parsed["words"] as PackedStringArray).slice(1), parsed["options"])
	check(accepted["code"] == FoundTool.DONE, "found accept --all: %s %s" % [accepted["out"], accepted["err"]])
	var errors: Array[String] = []
	var written: Dictionary = FoundLayer.read(found_path, errors)
	check(errors.is_empty() and (written.get("spaces", {}) as Dictionary).size() >= 5, "found.json holds the made-up map's spaces: %s" % [errors])

	var computed: LayoutPipeline.LayoutResult = lay([found_path, layer_path], false)
	var want: String = LayoutPipeline.fingerprint(computed)
	check(not want.is_empty() and computed.rules.found_state.is_empty(), "a load told not to read found.json computes as before")

	# Fresh.
	var stored: LayoutPipeline.LayoutResult = lay([found_path, layer_path])
	check(state(stored) == "stored" and not warned(stored) and stored.rules.source == "found", "fresh, the stored spaces are read: %s" % [stored.rules.found_state])
	check(LayoutPipeline.fingerprint(stored) == want, "and lay out as the rules' own")

	# The map edited: another file (its hash another), the same rooms. No map hash anywhere (ADR 0255): the stored spaces apply.
	check(not (written["found"] as Dictionary).has("map"), "the header names no map: %s" % [written["found"]])
	var edited_map: String = dir + "/map-edited.xml"
	SeedMaps.write(edited_map, LocalSpaces.made_up_map(), "marker\n  type TEXT\n  class COMMENT\n  pos1 0 0 0\n  text edited\n")
	var kept_map: String = map_path
	map_path = edited_map
	var moved: LayoutPipeline.LayoutResult = lay([found_path, layer_path])
	map_path = kept_map
	check(state(moved) == "stored" and not warned(moved) and moved.rules.source == "found",
		"the map edited: the stored spaces still, quietly: %s" % [moved.rules.found_state])
	check(LayoutPipeline.fingerprint(moved) == want, "the same layout")
	check(MapOverlay.DEFAULTS[0] == FoundLayer.PATH, "found.json is the lowest of the shipped layers")

	# Made by other rules.
	var older: Dictionary = written.duplicate(true)
	(older["found"] as Dictionary)["rules"] = "0".repeat(32)
	var older_path: String = dir + "/found-older.json"
	check(FoundLayer.write(older_path, older) == OK, "a found.json of other rules is written")
	var stale: LayoutPipeline.LayoutResult = lay([older_path, layer_path])
	check(state(stale) == "rules changed" and warned(stale) and stale.rules.source == "found",
		"made by other rules, the stored spaces still, said aloud: %s" % [stale.rules.found_state])
	check(LayoutPipeline.fingerprint(stale) == want, "the same layout")

	# None.
	var none: LayoutPipeline.LayoutResult = lay([layer_path])
	check(state(none) == "computed" and not warned(none), "no found layer, the rules' path quietly: %s" % [none.rules.found_state])

	# A room of a space the rules found, and a sky stated over it.
	var room: String = ""
	for id: Variant in stored.rules.entries:
		var members: Array = stored.rules.entries[id].get("members", [])
		if not members.is_empty():
			room = str(members[0])
			break
	check(not room.is_empty(), "a room of a stored space: %s" % room)
	var said: Dictionary = OverlaySchema.empty()
	said["rooms"][room] = {"sky": "open"}
	var said_path: String = dir + "/said.json"
	check(AtomicFile.write_text(said_path, OverlayIO.layout(said)) == OK, "a layer stating a sky is written")
	var said_computed: String = LayoutPipeline.fingerprint(lay([found_path, layer_path, said_path], false, said_path))
	var frozen: LayoutPipeline.LayoutResult = lay([found_path, layer_path, said_path], true, said_path)
	check(state(frozen) == "layers changed" and warned(frozen) and frozen.rules.source == "found"
		and str(frozen.rules.found_state["why"]).begins_with("1 room stated otherwise"),
		"an edited layer stating a sky: the stored spaces, said aloud with its room count: %s" % [frozen.rules.found_state])
	check(LayoutPipeline.fingerprint(frozen) == want, "laid out as the stored load")
	var area: LayoutPipeline.LayoutResult = lay([found_path, layer_path, said_path], true, said_path, true)
	check(state(area) == "live area" and int(area.rules.found_state.get("rooms", 0)) == 1 and area.rules.source.begins_with("found+"),
		"with live_edits, an edited layer stating a sky: the live area, of one room: %s" % [area.rules.found_state])
	check(LayoutPipeline.fingerprint(area) == said_computed, "laid out as the rules lay it out with that layer")
	var shipped_said: LayoutPipeline.LayoutResult = lay([found_path, layer_path, said_path])
	check(state(shipped_said) == "layers changed" and warned(shipped_said) and shipped_said.rules.source == "found",
		"the shipped layers stating it (none edited): the stored spaces, said aloud: %s" % [shipped_said.rules.found_state])
	check(LayoutPipeline.fingerprint(shipped_said) == want, "laid out as the stored load")

	# A hand's entry asking for a rules' space found.json does not hold.
	var asked: Dictionary = OverlaySchema.empty()
	asked["spaces"]["cave:mume:999999"] = {"name": "Asked for"}
	var asked_path: String = dir + "/asked.json"
	check(AtomicFile.write_text(asked_path, OverlayIO.layout(asked)) == OK, "a layer asking for a space is written")
	var unheld: LayoutPipeline.LayoutResult = lay([found_path, layer_path, asked_path], true, asked_path)
	check(state(unheld) == "stored" and unheld.rules.source == "found" and str(unheld.rules.found_state["why"]).contains("cave:mume:999999")
		and unheld.rules.unheld == ["cave:mume:999999"],
		"a hand's entry for a space found.json lacks: the stored spaces, its id said: %s" % [unheld.rules.found_state])
	# A hand space entry that binds no room is named by unbound_entries() (FIX.660), which tools/place_by_hand.py check
	# fails on: the one asking for a space found.json lacks, and an own space whose rooms the map lacks; an own space with
	# a room of the map is not. `members` outside a rejection does not load (Farthing Lane's instance listed its rooms so).
	asked["spaces"]["space:gone-rooms"] = {"name": "Gone", "rooms": ["mume:999998", "mm:999996"]}
	asked["spaces"]["space:turned-down"] = {"state": "rejected", "members": ["mume:999997"]}
	var some_room: String = str(unheld.catalogue.rooms.keys()[0])
	asked["spaces"]["space:own-rooms"] = {"name": "Own", "rooms": [OverlayKeys.stable_key(unheld.catalogue, some_room)]}
	check(AtomicFile.write_text(asked_path, OverlayIO.layout(asked)) == OK, "a layer with unbound entries is written")
	var unbound_laid: LayoutPipeline.LayoutResult = lay([found_path, layer_path, asked_path], true, asked_path)
	var unbound: Array[String] = SpaceRulesLoad.unbound_entries(unbound_laid.overlay,
		SpaceRulesLoad.from_found(unbound_laid.overlay.found, unbound_laid.catalogue), unbound_laid.catalogue)
	check(unbound.size() == 2 and unbound[0].begins_with("cave:mume:999999:") and unbound[1].begins_with("space:gone-rooms:"),
		"the hand entries that bind no room are named, and only those: %s" % [unbound])
	check(not OverlaySchema.space_error({"display": "instance", "members": ["mume:1"]}).is_empty()
		and OverlaySchema.space_error({"state": "rejected", "members": ["mume:1"]}).is_empty(),
		"`members` is taken on a rejection only")
	print("Found stale smoke: %s (%d checks)" % ["FAILED" if failed else "ok", checks_run])
	end_test(1 if failed else 0)

## The made-up map laid out over `layers`, reading found.json or not, `edited` the edited layer ("" for none).
func lay(layers: Array[String], use_found: bool = true, edited: String = "", live_edits: bool = false) -> LayoutPipeline.LayoutResult:
	var options := LayoutPipeline.Options.new()
	options.use_found = use_found
	options.live_edits = live_edits
	options.edited_path = edited
	options.check_edits = false
	options.parallel = false
	var result: LayoutPipeline.LayoutResult = LayoutPipeline.load(map_path, layers, options)
	check(result.error.is_empty(), "the made-up map lays out: %s" % result.error)
	LayoutPipeline.commit(result)
	return result

func state(result: LayoutPipeline.LayoutResult) -> String:
	return str(result.rules.found_state.get("state", "")) if result.rules != null else ""

func warned(result: LayoutPipeline.LayoutResult) -> bool:
	return bool(result.rules.found_state.get("warn", false)) if result.rules != null else false
