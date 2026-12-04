# tier: map
extends "res://tests/test_support.gd"

# The proof of R.4's landing 4 (docs/current/map-knowledge.md, "The found layer"): a load that reads the spaces from the shipped
# found.json lays the real map out exactly as one that computes them (LayoutPipeline.Options.use_found off, the rules
# run through SpaceRulesLoad.derive() as before). With --map, on the shipped layers and again with a hand's layer that
# differs from them by one moved room laid over them (HAND, hand over stored; the shipped layers hold the user's
# Hobbiton since 2026-10-02, so its old fixture says nothing they do not):
#
# - the stored load says it read found.json ("stored") and the computed one that it did not;
# - LayoutPipeline.fingerprint() is equal after commit(): every room's frame, cell, floor, raising, deck and transform,
#   every space's parent, display and frame transform;
# - every space laid out is equal, field by field, its record as MapLayout keeps it (the rules' `scores` aside, which
#   found.json does not keep and nothing past the rules reads);
# - the rules' layer the layout keeps (MapLayout.derived) holds the same spaces but the ones a shipped layer turns down
#   (found.json leaves those out), each equal but its scores;
# - the hand's checks (stale changes, dead positions) are equal, and so is the map report (tools/map_report.gd's
#   measures, every count and list), but for the line saying where the rules' spaces came from.
# - TODO 2.22: every space id of the computed load is a found.json id or a fresh one found.json never retired
#   (SpaceRulesLoad.derive() adopts found.json's ids), and the hand's positions applied over a moved base
#   (LayoutResult.base_moved) are the same on both paths.
#
# Landing 5's part, the rule's moves (L-4's detached groups, L-2's rivers under their bridges) and the rooms of water a
# deck may stand in, read from found.json's `rooms`:
#
# - on the shipped layers the stored load takes the moves from found.json (LayoutResult.moves "stored", none refused),
#   and with the hand's layer, which states a position, works them out live where the load asks for it
#   (Options.live_edits, the editor's relayout since TODO 2.22: "live");
# - the moves (every room a hand or the rule moved, why, in the same order), the rivers under their bridges and the
#   decks are equal on both paths, each run;
# - the guard: a stored move or river that does not start where the rule found it (its `was` changed, its bridge
#   taken by another river) is refused, the rule works the moves out, and the layout is the computed one again.
#
# Landing 6's part, the placement answers (each space's fit beside its anchor; a way's spots are the way records', which
# the file keeps no copy of), read from the bake folder's found_land.json (FoundLayer.stored_placements()), "in full":
#
# - an answers file made as the tool makes it (FoundLayer.placements() of the computed load, FoundLayer.land_file(), given as
#   Options.found_land) is read ("stored"), and every load here works the ways out ahead as the game does
#   (Options.prepare_vertical) and is committed;
# - the stored load lays the map out exactly as the computed one: the fingerprint, every space field by field, the fit
#   answers, every way spot to the bit, the rules' layer, the hand's checks and the map report;
# - with the hand's layer laid over, the placements are worked out live; with the shipped bake folder's
#   found_land.json they are "stored", else "computed";
# - the guard: a stored fit whose `was` no longer holds is searched again, and
#   the layout is the computed one.
#
# Without --map it fails: there is nothing to compare.
#
#   ./run.sh --headless --script tests/found_equivalence_smoke.gd -- --map=/path/to/arda.xml

const MapSource = preload("res://tests/map_source.gd")
const HAND: String = "res://tests/fixtures/hobbiton_moved.json"

var failed: bool = false

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	var shipped: LayoutPipeline.LayoutResult = compare(map_path, "the shipped layers", MapSource.layers(), "stored")
	compare(map_path, "a hand's moved room over them", MapSource.layers(HAND), "live", true)
	if shipped != null:
		guard(shipped)
	placements(map_path)
	print("Found equivalence smoke: %s (%d checks)" % ["FAILED" if failed else "ok", checks_run])
	end_test(1 if failed else 0)

func compare(map_path: String, label: String, layers: Array[String], moves: String, live: bool = false) -> LayoutPipeline.LayoutResult:
	# The two loads side by side on worker threads (2026-10-13: the test took ~6 minutes), committed here in turn.
	var both: Array = lay_beside([[layers, false, false, live], [layers, true, false, live]], map_path)
	var computed: LayoutPipeline.LayoutResult = both[0]
	var stored: LayoutPipeline.LayoutResult = both[1]
	if computed == null or stored == null:
		return null
	# One set of ids (TODO 2.22): the computed load's are found.json's, or fresh ones it never retired.
	var stored_ids: Dictionary = stored.overlay.found.get("spaces", {})
	var retired: Dictionary = {}
	for id: Variant in stored.overlay.found.get("retired", []):
		retired[SpaceIds.bound_space_id(str(id), stored.catalogue)] = true
	var foreign: Array[String] = []
	for id: StringName in computed.rules.entries:
		if not stored_ids.has(str(id)) and retired.has(str(id)):
			foreign.append(str(id))
	check(foreign.is_empty() and not computed.rules.adopted.is_empty(), "%s: the computed load's ids are found.json's, or fresh and not retired: %s" % [
		label, foreign.slice(0, 10)])
	check(var_to_str(stored.base_moved) == var_to_str(computed.base_moved),
		"%s: the hand's positions applied over a moved base are the same on both paths (%d)" % [label, computed.base_moved.size()])
	var state: String = str(stored.rules.found_state.get("state", ""))
	check(state == "stored" and stored.rules.source == "found", "%s: the spaces are read from found.json: %s" % [label, stored.rules.found_state])
	check(computed.rules.source != "found", "%s: and computed when told not to (%s)" % [label, computed.rules.source])
	check(LayoutPipeline.fingerprint(stored) == LayoutPipeline.fingerprint(computed), "%s: the layout's fingerprint is equal" % label)
	var ids: Array[StringName] = SpaceNesting.space_ids(computed.layout)
	check(ids == SpaceNesting.space_ids(stored.layout), "%s: the same %d spaces are laid out" % [label, ids.size()])
	var different: Array[String] = []
	for id: StringName in ids:
		if signature(computed.layout.space(id)) != signature(stored.layout.space(id)):
			different.append(str(id))
	check(different.is_empty(), "%s: every space laid out is equal, field by field: %s" % [label, different.slice(0, 10)])
	var rejected: Array[StringName] = computed.layout.rejected
	var unequal: Array[String] = []
	for id: StringName in computed.layout.derived:
		if not stored.layout.derived.has(id):
			if not id in rejected:
				unequal.append("%s missing" % id)
		elif signature(computed.layout.derived[id]) != signature(stored.layout.derived[id]):
			unequal.append(str(id))
	for id: StringName in stored.layout.derived:
		if not computed.layout.derived.has(id):
			unequal.append("%s extra" % id)
	check(unequal.is_empty(), "%s: the rules' layer is the rules' own but the spaces turned down: %s" % [label, unequal.slice(0, 10)])
	check(var_to_str(stored.stale) == var_to_str(computed.stale) and var_to_str(stored.dead) == var_to_str(computed.dead),
		"%s: the hand's checks are equal (%d stale, %d dead)" % [label, computed.stale.size(), computed.dead.size()])
	var report_computed: String = JSON.stringify(MapMeasures.measure(computed.catalogue, computed.layout, computed.overlay), "", true)
	var report_stored: String = JSON.stringify(MapMeasures.measure(stored.catalogue, stored.layout, stored.overlay), "", true)
	check(report_computed == report_stored, "%s: the map report is equal" % label)
	# Landing 5: the rule's moves.
	check(str(stored.moves.get("state", "")) == moves and not stored.layout.found_moves.has("refused"),
		"%s: the rule's moves are %s (%s)" % [label, moves, stored.moves])
	check(str(computed.moves.get("state", "")) == "computed", "%s: and worked out when told not to read found.json" % label)
	# Landing 6: the placements, stored only where the bake folder holds a found_land.json for this map.
	var with_land: bool = not stored.overlay.found_land.is_empty()
	var placed: String = "live" if moves == "live" else ("stored" if with_land else "computed")
	check(str(stored.placed.get("state", "")) == placed and str(computed.placed.get("state", "")) == "computed",
		"%s: the placements are %s (%s)" % [label, placed, stored.placed])
	if moves == "stored":
		check(not (stored.layout.found_moves.get("detached", []) as Array).is_empty() and not (stored.layout.found_moves.get("under", {}) as Dictionary).is_empty(),
			"%s: found.json holds %d moves of L-4 and %d rivers under their bridges" % [label, (stored.layout.found_moves.get("detached", []) as Array).size(),
				(stored.layout.found_moves.get("under", {}) as Dictionary).size()])
	same_moves(computed, stored, label)
	return stored

## The moves (in order, and why), the rivers under their bridges and the decks of two layouts are equal.
func same_moves(want: LayoutPipeline.LayoutResult, got: LayoutPipeline.LayoutResult, label: String) -> void:
	check(var_to_str(want.layout.places.moved) == var_to_str(got.layout.places.moved), "%s: every room a hand or the rule moved, why and in what order, is equal (%d)" % [
		label, want.layout.places.moved.size()])
	check(var_to_str(want.layout.land.under) == var_to_str(got.layout.land.under), "%s: the rivers under their bridges are equal (%d)" % [label, want.layout.land.under.size()])
	# The decks alone: their water (`_deck_water`) went with bake2's bridges (the land runs on under a deck, the reaches draw its water).
	check(var_to_str(want.layout.land.decks) == var_to_str(got.layout.land.decks),
		"%s: the decks are equal (%d)" % [label, want.layout.land.decks.size()])

## The guard (RoomPositions.stored_detached_holds(), LayoutLand.stored_under_holds()): `shipped` laid out again with a
## found.json whose first stored move, then whose first river, no longer fits the layout: refused, worked out, the same.
func guard(shipped: LayoutPipeline.LayoutResult) -> void:
	var want: String = LayoutPipeline.fingerprint(shipped)
	var kept: Dictionary = shipped.overlay.found
	for rule: String in [RoomPositions.DETACHED_RULE, RoomPositions.UNDER_RULE]:
		var found: Dictionary = kept.duplicate(true)
		var rooms: Dictionary = found["rooms"]
		var ids: Array = rooms.keys()
		ids.sort()
		var other: String = ""
		for id: Variant in ids:
			var position: Variant = (rooms[id] as Dictionary).get("position")
			if not position is Dictionary or str(position.get("rule", "")) != rule:
				continue
			if rule == RoomPositions.DETACHED_RULE:
				# Found where it does not stand: the rule found it a cell east.
				var was: Array = position["was"]
				position["was"] = [int(was[0]) + 1, int(was[1]), int(was[2]) if was.size() > 2 else 0]
				break
			# Two rivers under one bridge.
			if other.is_empty():
				other = str(rooms[id]["found"]["under"]["bridge"])
				continue
			rooms[id]["found"]["under"]["bridge"] = other
			break
		shipped.overlay.found = found
		var options := LayoutPipeline.Options.new()
		options.check_edits = false
		var again: LayoutPipeline.LayoutResult = LayoutPipeline.relayout(shipped.catalogue, shipped.overlay, options)
		shipped.overlay.found = kept
		LayoutPipeline.commit(again)
		var refused: String = "detached" if rule == RoomPositions.DETACHED_RULE else "under"
		check(str(again.moves.get("state", "")) == "stored" and str(again.layout.found_moves.get("refused", "")) == refused,
			"a stored %s that does not fit the layout is refused: %s %s" % [rule, again.moves, again.layout.found_moves.get("refused", "")])
		check(LayoutPipeline.fingerprint(again) == want, "and the rule works the moves out: the layout is the computed one (%s)" % rule)
		same_moves(shipped, again, "refused " + rule)

## Landing 6: a found file with the placement answers, made as the tool makes them from the computed load, read in the
## shipped found.json's place; the stored load lays the map out as the computed one, and the guard.
func placements(map_path: String) -> void:
	var computed: LayoutPipeline.LayoutResult = lay(map_path, MapSource.layers(), false, true)
	if computed == null:
		return
	var catalogue: MapCatalogue = computed.catalogue
	var answers: Dictionary = FoundLayer.placements(computed.layout,
		func(id: String) -> String: return OverlayKeys.portable_space_id(SpaceIds.bound_space_id(id, catalogue), catalogue))
	var land: Dictionary = FoundLayer.land_file(answers, FoundLayer.placement_inputs(computed.overlay.data), "test", catalogue.source_hash)
	var counted: Dictionary = {"fit": 0}
	for id: Variant in land["spaces"]:
		var placed: Variant = land["spaces"][id]
		if placed is Dictionary:
			counted[str(placed["by"])] = int(counted.get(str(placed["by"]), 0)) + 1
	# A way's spots have one place, the way records (fact way.vertical): the answers file keeps no copy of them.
	check(int(counted["fit"]) > 0 and counted.size() == 1,
		"the answers file takes the fits and nothing else, no way's spot: %s (of %d answers)" % [counted, answers.size()])
	var stored: LayoutPipeline.LayoutResult = lay_from(map_path, land)
	if stored == null:
		return
	check(str(stored.placed.get("state", "")) == "stored" and str(computed.placed.get("state", "")) == "computed",
		"the placements are read from the file (%s), and worked out when told not to (%s)" % [stored.placed, computed.placed])
	same_layout(computed, stored, "the placements stored")
	check(var_to_str(stored.layout.fit_answers) == var_to_str(computed.layout.fit_answers),
		"every fit answer is the search's (%d)" % computed.layout.fit_answers.size())
	var want: Dictionary = computed.vertical.get("ways", {})
	var got: Dictionary = stored.vertical.get("ways", {})
	var astray: Array[String] = []
	for id: Variant in want:
		for end: String in ["outside", "inside"]:
			var a: Array = ((want[id] as Dictionary).get(end, {}) as Dictionary).get("at", [])
			var b: Array = ((got.get(id, {}) as Dictionary).get(end, {}) as Dictionary).get("at", [])
			if a.size() != b.size() or (not a.is_empty() and (float(a[0]) != float(b[0]) or float(a[1]) != float(b[1]))):
				astray.append("%s %s" % [id, end])
	check(astray.is_empty() and want.size() == got.size(), "every way spot of the %d spaces seated is the computed one to the bit: %s" % [want.size(), astray.slice(0, 10)])
	check(bool(stored.vertical.get("used", false)), "commit() seats with the ways worked out ahead")
	print("  the ways ahead: computed %d ms, stored %d ms; the spaces: computed %d ms, stored %d ms" % [computed.timings.get("seat_ms", -1),
		stored.timings.get("seat_ms", -1), computed.timings.get("spaces_ms", -1), stored.timings.get("spaces_ms", -1)])
	# The guard: the first fit's anchor found a cell east.
	var broken: Dictionary = land.duplicate(true)
	var ids: Array = (broken["spaces"] as Dictionary).keys()
	ids.sort()
	var done: Dictionary = {}
	for id: Variant in ids:
		var placed: Variant = broken["spaces"][id]
		if not placed is Dictionary or done.has(placed["by"]):
			continue
		if placed["by"] == "fit" and (placed["fit"] as Array).size() == 4:
			placed["was"]["front"][0] = int(placed["was"]["front"][0]) + 1
			done["fit"] = id
	check(done.size() == 1, "the guard breaks a fit: %s" % done)
	var guarded: LayoutPipeline.LayoutResult = lay_from(map_path, broken)
	if guarded != null:
		check(str(guarded.placed.get("state", "")) == "stored", "the broken file is read too (%s)" % guarded.placed)
		check(LayoutPipeline.fingerprint(guarded) == LayoutPipeline.fingerprint(computed)
			and var_to_str(guarded.layout.fit_answers) == var_to_str(computed.layout.fit_answers),
			"an answer that does not hold is searched again: the layout is the computed one")

## The map laid out over the shipped layers with the answers file `land` given, the ways worked out ahead, and committed.
func lay_from(map_path: String, land: Dictionary) -> LayoutPipeline.LayoutResult:
	return lay(map_path, MapSource.layers(), true, true, false, land)

## Two layouts are equal as compare() checks them: the fingerprint, every space, the rules' layer, the hand's checks and
## the map report.
func same_layout(want: LayoutPipeline.LayoutResult, got: LayoutPipeline.LayoutResult, label: String) -> void:
	check(LayoutPipeline.fingerprint(got) == LayoutPipeline.fingerprint(want), "%s: the layout's fingerprint is equal" % label)
	var ids: Array[StringName] = SpaceNesting.space_ids(want.layout)
	check(ids == SpaceNesting.space_ids(got.layout), "%s: the same %d spaces are laid out" % [label, ids.size()])
	var different: Array[String] = []
	for id: StringName in ids:
		if signature(want.layout.space(id)) != signature(got.layout.space(id)):
			different.append(str(id))
	check(different.is_empty(), "%s: every space laid out is equal, field by field: %s" % [label, different.slice(0, 10)])
	var unequal: Array[String] = []
	for id: StringName in want.layout.derived:
		if got.layout.derived.has(id) and signature(want.layout.derived[id]) != signature(got.layout.derived[id]):
			unequal.append(str(id))
	check(unequal.is_empty(), "%s: the rules' layer is equal: %s" % [label, unequal.slice(0, 10)])
	check(var_to_str(got.stale) == var_to_str(want.stale) and var_to_str(got.dead) == var_to_str(want.dead), "%s: the hand's checks are equal" % label)
	var report_want: String = JSON.stringify(MapMeasures.measure(want.catalogue, want.layout, want.overlay), "", true)
	var report_got: String = JSON.stringify(MapMeasures.measure(got.catalogue, got.layout, got.overlay), "", true)
	check(report_want == report_got, "%s: the map report is equal" % label)

## The map laid out over `layers`, as the map report loads it (the last layer the edited one), reading found.json or
## not, and committed.
func lay(map_path: String, layers: Array[String], use_found: bool, prepare: bool = false, live: bool = false, land: Dictionary = {}) -> LayoutPipeline.LayoutResult:
	return committed(loaded(map_path, layers, use_found, prepare, live, land))

## lay()'s load, on any thread.
static func loaded(map_path: String, layers: Array[String], use_found: bool, prepare: bool = false, live: bool = false, land: Dictionary = {}) -> LayoutPipeline.LayoutResult:
	var options := LayoutPipeline.Options.new()
	options.found_land = land
	options.live_edits = live
	options.edited_path = layers[layers.size() - 1]
	options.use_found = use_found
	options.prepare_vertical = prepare
	return LayoutPipeline.load(map_path, layers, options)

## lay() for each of `calls` ([layers, use_found, prepare, live]) at once, each loaded on a worker thread and then
## committed here in their order; null for one that failed. Through Workers.start() under one key (FIX.855): the key's
## first load runs alone and the others start once it has finished, so that no two threads run the load's code for the
## first time at once (godot#124010: two first parses side by side crashed this test with signal 11 in
## MapCatalogue.read_nodes() now and then); the later calls of this test then run side by side, warm.
const LOAD_KEY: String = "found_equivalence_smoke load"

func lay_beside(calls: Array, map_path: String) -> Array:
	LayoutPipeline.warm()
	var outs: Array = []
	outs.resize(calls.size())
	var tasks: Array[int] = []
	for i: int in calls.size():
		var call: Array = calls[i]
		var work: Callable = func() -> void:
			outs[i] = loaded(map_path, call[0], call[1], call[2], call[3])
		var task: int = Workers.start(work, LOAD_KEY, false, "found_equivalence_smoke load")
		if task == -1:
			Workers.wait_first(LOAD_KEY)
			task = Workers.start(work, LOAD_KEY, false, "found_equivalence_smoke load")
		tasks.append(task)
	for task: int in tasks:
		Workers.wait(task, LOAD_KEY)
		Workers.forget(task)
	var done: Array = []
	for out: Variant in outs:
		done.append(committed(out))
	return done

## A load checked and made its catalogue's (main thread), or null where it failed.
func committed(result: LayoutPipeline.LayoutResult) -> LayoutPipeline.LayoutResult:
	check(result.error.is_empty(), "the map lays out: %s" % result.error)
	if not result.error.is_empty():
		return null
	LayoutPipeline.commit(result)
	return result

## A space's record as text, its `scores` left out wherever they stand.
func signature(record: Dictionary) -> String:
	return var_to_str(without_scores(record))

static func without_scores(value: Variant) -> Variant:
	if value is Dictionary:
		var copy: Dictionary = {}
		for key: Variant in value:
			if str(key) != "scores":
				copy[key] = without_scores(value[key])
		return copy
	if value is Array:
		return (value as Array).map(func(item: Variant) -> Variant: return without_scores(item))
	return value
