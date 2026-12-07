# tier: parked
extends "res://tests/test_support.gd"

# MapLayout.seat_vertical() with the ways worked out ahead of it (prepare_vertical(), package 1.12): the spaces entered
# by a way up or down stand exactly as when it works them out itself, and ways that no longer stand for the layout are
# not taken. With --map:
#
# - the map loaded twice by LayoutPipeline.load() on a thread; the first committed as the game does (seat_vertical()
#   working the ways out), the second seated with prepare_vertical()'s ways: the two have the same fingerprint
#   (LayoutPipeline.fingerprint()) and the same count of spaces whose ways meet;
# - every prepared space's ways equal vertical_ways() asked alone, without the pass's shared cache of
#   RoomLayout.placed_ways();
# - ways prepared before a seating are refused after it (the layout's count of changes moved on), and so are ways
#   prepared before a room's overlay entry was changed in place: the hand's new place for the anchor's way is what the
#   space then stands at, as without prepared ways; with Discovery mode on nothing is prepared;
# - the times of the two ways of working the ways out, and of the key's hash of the overlay, are printed;
# - LayoutPipeline.relayout() with Options.prepare_vertical (package 1.12c), on a thread while the main thread asks the
#   ways of the catalogue's own layout meanwhile, as the overlay reloaded from disk runs: commit() takes its ways, and
#   the fingerprint and the count of ways that meet are a relayout's without them;
# - prepare_vertical() of a layout that is not the catalogue's reads that layout alone: with the catalogue's layout
#   swapped for an empty one meanwhile, its ways are those prepared for it on the relayout's thread.
#
# Without --map it says so and passes.
#
#   ./run.sh --headless --script tests/seat_vertical_smoke.gd -- --map=/path/to/arda.xml

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var map_path: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="):
			map_path = argument.trim_prefix("--map=")
	if map_path.is_empty():
		print("  no --map: nothing to seat")
	else:
		check_map(map_path)
	print("Seat vertical smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

## LayoutPipeline.load() on a thread, as the loader runs it; not committed.
func load_on_thread(map_path: String) -> LayoutPipeline.LayoutResult:
	var worker := Thread.new()
	worker.start(func() -> LayoutPipeline.LayoutResult: return LayoutPipeline.load(map_path, []))
	return worker.wait_to_finish()

## How many of the layout's spaces have their two ways one over the other.
func meeting(layout: MapLayout) -> int:
	var met: int = 0
	for id: StringName in SpaceRead.space_ids(layout):
		if bool(layout.space(id).get("ways_meet", false)):
			met += 1
	return met

func check_map(map_path: String) -> void:
	var first: LayoutPipeline.LayoutResult = load_on_thread(map_path)
	check(first.error.is_empty(), "the first load reads %s %s" % [map_path, first.error])
	if not first.error.is_empty():
		return
	var started: int = Time.get_ticks_usec()
	LayoutPipeline.commit(first)
	print("  seated as the game does in %.0f ms" % ((Time.get_ticks_usec() - started) / 1000.0))
	var expected_print: String = LayoutPipeline.fingerprint(first)
	var expected_met: int = meeting(first.layout)
	# The second load, its ways worked out ahead of the seating.
	var second: LayoutPipeline.LayoutResult = load_on_thread(map_path)
	check(second.error.is_empty(), "the second load reads the map")
	if not second.error.is_empty():
		return
	var catalogue: MapCatalogue = second.catalogue
	var overlay: MapOverlay = second.overlay
	var layout: MapLayout = second.layout
	started = Time.get_ticks_usec()
	var prepared: Dictionary = Storeys.prepare_vertical(catalogue, overlay)
	var prepare_ms: float = (Time.get_ticks_usec() - started) / 1000.0
	var seating: Array[StringName] = Storeys.vertical_seating(layout)
	check(not prepared.is_empty() and (prepared["ways"] as Dictionary).size() == seating.size() and seating.size() >= 150,
		"prepare_vertical() works out the ways of every space entered up or down (%d)" % seating.size())
	# Each space's ways as vertical_ways() gives them asked alone, with no cache shared between spaces: the way spots,
	# which is what the seat reads of them (Storeys.place_vertical()), to the bit.
	started = Time.get_ticks_usec()
	var differ: Array[String] = []
	for id: StringName in seating:
		var alone: Dictionary = Storeys.vertical_ways(catalogue, overlay, layout.space(id))
		if Storeys.spots_text({"ways": {id: alone}}) != Storeys.spots_text({"ways": {id: (prepared["ways"] as Dictionary)[id]}}):
			differ.append(str(id))
	var alone_ms: float = (Time.get_ticks_usec() - started) / 1000.0
	check(differ.is_empty(), "the prepared ways equal each space's asked alone: %s" % [differ.slice(0, 8)])
	started = Time.get_ticks_usec()
	var said: int = overlay.data.hash()
	print("  ways prepared in %.0f ms (cold), asked alone again in %.0f ms (warm); the overlay's hash %.1f ms (%d)" % [
		prepare_ms, alone_ms, (Time.get_ticks_usec() - started) / 1000.0, said])
	var met: int = LayoutSeat.seat_vertical(layout, catalogue, overlay, prepared)
	check(bool(prepared.get("used", false)), "seat_vertical() takes the prepared ways (%.0f ms)" % layout.seat_ms)
	check(met == expected_met and meeting(layout) == expected_met,
		"as many ways meet as when it works them out itself: %d, %d" % [met, expected_met])
	var seated_print: String = LayoutPipeline.fingerprint(second)
	check(seated_print == expected_print, "the fingerprints are equal: %s" % seated_print.left(16))
	# Seated since: the same ways are refused, and seating again changes nothing.
	met = LayoutSeat.seat_vertical(layout, catalogue, overlay, prepared)
	check(not bool(prepared["used"]) and met == expected_met and LayoutPipeline.fingerprint(second) == expected_print,
		"ways prepared before a seating are refused after it, and seating again changes nothing")
	# Each seated space's front Portal is where and what it stands as now (FEAT.105: the Portals listed again).
	var stale_fronts: Array[String] = []
	for id: StringName in seating:
		var front: Dictionary = layout.front_portal(id)
		var fit: Dictionary = layout.space(id).get("front_fit", {})
		var look: String = SpaceEntries.front_look(layout.space(id))
		if not front.is_empty() and (not (front["at"] as Vector2).is_equal_approx(fit.get("at", Vector2.INF)) or str(front["look"]) != look):
			stale_fronts.append("%s %s %s / %s %s" % [id, front["at"], front["look"], fit.get("at"), look])
	check(stale_fronts.is_empty(), "every seated space's front Portal stands at its seat, drawn as the space is: %s" % [stale_fronts.slice(0, 5)])
	# A room's overlay entry changed in place after the ways were prepared: refused. A hand's `exit:` place said live (the
	# editor) takes effect at the next bake, which puts it into the way record (FIX.795 step 2: WayRules' hand branch, its
	# test tests/way_placement_smoke.gd, "A way up placed by hand"); until then the space stays where the record seats it.
	var fresh: Dictionary = Storeys.prepare_vertical(catalogue, overlay)
	# Any seated space without a fit of its own: the hand's way goes onto its anchor's entry, beside what the entry
	# holds (the readings' layer gives most rooms one), and the entry as it was comes back after. No map state is needed.
	var moved: StringName = &""
	for id: StringName in seating:
		var record: Dictionary = layout.space(id)
		var own: Dictionary = SpaceSchema.said_fit(record["entry"])
		if bool(record["seated"]) and not (own.has("cell_at") or own.has("at")):
			moved = id
			break
	check(moved != &"", "a seated space without a fit of its own: %s" % moved)
	if moved == &"":
		return
	var record: Dictionary = layout.space(moved)
	var anchor: String = SpaceSchema.front_room(record)
	var way: String = SpaceSchema.front_stair(record)
	var was: Vector2 = LayoutPlacement.fit_in_units(record)["at"]
	var recorded: Dictionary = Storeys.vertical_ways(catalogue, overlay, record)
	var spot: Array = [-2.5, -3.5]
	var rooms: Dictionary = overlay.data["rooms"]
	var kept: Variant = rooms.get(anchor)
	var placed: Dictionary = (kept as Dictionary).duplicate(true) if kept is Dictionary else {}
	var places: Dictionary = placed.get("place", {})
	places["exit:" + way] = {"at": spot}
	placed["place"] = places
	rooms[anchor] = placed
	overlay.forget_resolved()
	check(not Storeys.prepared_holds(layout, catalogue, overlay, fresh, seating), "ways prepared before the overlay changed do not hold")
	LayoutSeat.seat_vertical(layout, catalogue, overlay, fresh)
	var now: Vector2 = LayoutPlacement.fit_in_units(layout.space(moved))["at"]
	var asked: Dictionary = Storeys.vertical_ways(catalogue, overlay, layout.space(moved))
	check(not bool(fresh["used"]) and now.is_equal_approx(was)
		and Storeys.spots_text({"ways": {moved: recorded}}) == Storeys.spots_text({"ways": {moved: asked}})
		and LayoutPipeline.fingerprint(second) == expected_print,
		"%s stays where its way record seats it with a hand's live exit place %s (taken at the next bake): %s -> %s" % [moved, spot, was, now])
	if kept == null:
		rooms.erase(anchor)
	else:
		rooms[anchor] = kept
	overlay.forget_resolved()
	LayoutSeat.seat_vertical(layout, catalogue, overlay)
	check(LayoutPipeline.fingerprint(second) == expected_print, "the entry taken back, the layout is as it was")
	# Discovery mode on: its hidden exits are the main thread's, so nothing is prepared and nothing prepared holds.
	var before: Dictionary = Storeys.prepare_vertical(catalogue, overlay)
	DiscoveryPolicy.of(catalogue).enabled = true
	check(Storeys.prepare_vertical(catalogue, overlay).is_empty() and not Storeys.prepared_holds(layout, catalogue, overlay, before, seating),
		"with Discovery mode on nothing is prepared, and ways prepared before do not hold")
	DiscoveryPolicy.of(catalogue).enabled = false
	check_relayout(second, expected_print, expected_met)

## LayoutPipeline.relayout() of `loaded` on a thread, as MapExplorer.take_overlay_laid_out() runs it, not committed.
## While it runs the main thread asks the ways of the catalogue's own layout, over and over, as the window may.
func relayout_on_thread(loaded: LayoutPipeline.LayoutResult, prepare: bool) -> LayoutPipeline.LayoutResult:
	var opts := LayoutPipeline.Options.new()
	opts.share_from = loaded.catalogue.layout
	opts.check_edits = false
	opts.prepare_vertical = prepare
	LayoutPipeline.warm()
	var worker := Thread.new()
	worker.start(func() -> LayoutPipeline.LayoutResult: return LayoutPipeline.relayout(loaded.catalogue, loaded.overlay, opts))
	var old: MapLayout = loaded.catalogue.layout
	var seating: Array[StringName] = Storeys.vertical_seating(old)
	var asked: int = 0
	while worker.is_alive():
		Storeys.resolve_vertical(old, loaded.catalogue, loaded.overlay, seating.slice(asked % seating.size(), asked % seating.size() + 20))
		asked += 20
	print("  the main thread asked %d spaces' ways of the old layout meanwhile" % asked)
	return worker.wait_to_finish()

func check_relayout(loaded: LayoutPipeline.LayoutResult, expected_print: String, expected_met: int) -> void:
	var catalogue: MapCatalogue = loaded.catalogue
	var overlay: MapOverlay = loaded.overlay
	var plain: LayoutPipeline.LayoutResult = relayout_on_thread(loaded, false)
	check(plain.error.is_empty() and plain.vertical.is_empty(), "relayout() works no ways out unless asked")
	var started: int = Time.get_ticks_usec()
	LayoutPipeline.commit(plain)
	var plain_ms: float = (Time.get_ticks_usec() - started) / 1000.0
	var plain_print: String = LayoutPipeline.fingerprint(plain)
	var plain_met: int = meeting(plain.layout)
	check(plain_print == expected_print and plain_met == expected_met,
		"a relayout without the ways has the load's fingerprint and its ways meeting (%d)" % plain_met)
	var ahead: LayoutPipeline.LayoutResult = relayout_on_thread(loaded, true)
	check(ahead.error.is_empty() and not ahead.vertical.is_empty() and catalogue.layout == plain.layout,
		"relayout() works the ways out when asked, the catalogue's layout left as it was (%d ms)" % int(ahead.timings.get("seat_ms", -1)))
	# For the decoy below: the ways of the new layout while it is not the catalogue's.
	var ways: Dictionary = (ahead.vertical.get("ways", {}) as Dictionary).duplicate(true)
	var swapped: MapLayout = catalogue.layout
	catalogue.layout = MapLayout.new(catalogue)
	var decoy: Dictionary = Storeys.prepare_vertical(catalogue, overlay, ahead.layout)
	catalogue.layout = swapped
	check(not ways.is_empty() and decoy.get("ways", {}) == ways,
		"prepare_vertical() of a layout not the catalogue's reads that layout, not the catalogue's (%d spaces)" % ways.size())
	started = Time.get_ticks_usec()
	LayoutPipeline.commit(ahead)
	var ahead_ms: float = (Time.get_ticks_usec() - started) / 1000.0
	check(bool(ahead.vertical.get("used", false)), "commit() takes the ways relayout() worked out")
	check(LayoutPipeline.fingerprint(ahead) == plain_print and meeting(ahead.layout) == plain_met,
		"with them, the same fingerprint and as many ways meet (%d)" % meeting(ahead.layout))
	print("  commit() after relayout(): %.0f ms without the ways, %.0f ms with them" % [plain_ms, ahead_ms])
