# tier: fast
extends "res://tests/test_support.gd"

# Each zone's body models, recorded from play and made ready ahead (ZoneModels, ZonePreload, RigPool.warm();
# TODO P.5; archive: perf/figures-2026-10-02.md (git tag docs-archive-2026-10-21), "The zone's models ahead").
#
#     ./run.sh --headless --script tests/zone_models_smoke.gd
#
# No map is needed. The store, with plain strings for models:
# - A sighting adds its model to the zone with a count and the day; a second raises the count and the day; the
#   entry before is not changed in place (the writer's thread may hold it).
# - A save and a reload give the same; a save on the store's own thread too.
# - Two files merged: counts add, the newer day wins, what only one has is kept.
# - The seed is read under the play data and never written: ranked() puts the models seen lately first, the most
#   seen first, then the others seen more than once, and leaves the rare ones out (or puts them last).
# The seed's tool (tools/zone_models.gd build()), on a made-up map of four rooms: a mob's room line in a room's
# saved contents, a MOB infomark and a room a mob was seen in each put the mob's model in the room's zone.
# The preload, in a made-up room with the pool spreading as the game has it (skipped where the character packs
# are not installed):
# - Nothing is made ready in a frame that is not quiet, nor in the frame the body's room changes and the two after.
# - The zone's models are made ready most seen first, the rare one not at all, and a figure of one then has its
#   body in the call it comes with. The figure is filed under its zone; a player is not.
# - Leaving the zone frees the bodies no figure took; entering it again builds nothing.
# - The zones within reach add their best models after the body's zone's.
# - The caps: no more warm bodies than the pool's `warm_most` and `total`, a model past them made ready all the same.
# - The room freed, nothing is left and the engine reported nothing.

const ORC: String = "res://assets/creatures/meshy/Orc_Warrior_Meshy.glb"
const HUNTER: String = "res://assets/creatures/meshy/players/Man_Scout_Male_Meshy.glb"
const WOMAN: String = "res://assets/creatures/quaternius/people/Medieval_Woman.gltf"
## A four-legged body: the Quaternius husky (the pack's wolf is a clip source only since FEAT.399).
const WOLF: String = "res://assets/creatures/quaternius/animals/Husky.gltf"
const KING: String = "res://assets/creatures/none/King.gltf"
## This run's own folder under user:// (test_path()), removed when the test ends.
var folder: String = ""
const NORTH := Vector3(0.0, 0.0, -1.0)
const LOOKS: Dictionary = {"orc": ORC, "hunter": HUNTER, "woman": WOMAN, "wolf": WOLF}
const ZONE_OF: Dictionary = {"a1": "A", "a2": "A", "b1": "B", "c1": "C"}
const SeedTool = preload("res://tools/zone_models.gd")

class EngineErrors extends Logger:
	var count: int = 0
	var first: PackedStringArray = []
	var lock := Mutex.new()

	func _log_error(_function: String, _file: String, _line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type != ERROR_TYPE_ERROR:
			return
		lock.lock()
		count += 1
		if first.size() < 6:
			first.append(rationale if not rationale.is_empty() else code)
		lock.unlock()

var errors := EngineErrors.new()
var failures: int = 0
## Where the made-up body is, and whether the frames are quiet.
var here: String = ""
var still: bool = true
var reach: Reach = null

func _initialize() -> void:
	OS.add_logger(errors)
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	checks_run += 1
	if not condition:
		failures += 1
		printerr("FAILED: " + message)

func frames(count: int) -> void:
	for _frame: int in range(count):
		await process_frame

static func looks_of(mob: Dictionary, _identity: String) -> Dictionary:
	var name: String = str(mob.get("name", ""))
	for word: String in LOOKS:
		if word in name:
			return {"model": LOOKS[word], "height": 1.6}
	return {}

static func mob(id: int, name: String, type: String = "npc") -> Dictionary:
	return {"id": id, "name": name, "type": type, "position": "standing"}

static func list(values: Array) -> Array[String]:
	var typed: Array[String] = []
	typed.assign(values)
	return typed

static func bodied(view: EntityView) -> bool:
	return view != null and view.model != null and view.plate.get_parent() == view

func store_at(file: String) -> ZoneModels:
	var store := ZoneModels.new()
	store.path = ""
	store.local_path = file
	return store

func run() -> void:
	folder = test_path("zone_models_smoke")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	check_store()
	check_seed_tool()
	var installed: bool = true
	for path: String in [ORC, HUNTER, WOMAN, WOLF]:
		installed = installed and ResourceLoader.exists(path)
	if installed:
		await check_preload()
	else:
		print("zone models smoke: the character packs are not installed, the preload is not checked")
	check(errors.count == 0, "the engine reported nothing (%d: %s)" % [errors.count, " | ".join(errors.first)])
	OS.remove_logger(errors)
	if failures > 0:
		printerr("zone models smoke: %d checks failed" % failures)
		end_test(1)
		return
	print("zone models smoke OK: sightings counted and dated, saved, merged, the seed under them; the zone's models made ready in quiet frames, in order, within the caps, once")
	end_test(0)

# -- The store ---------------------------------------------------------------------------------------

func check_store() -> void:
	var a_path: String = folder.path_join("a.json")
	var b_path: String = folder.path_join("b.json")
	var seed_path: String = folder.path_join("seed.json")
	var store: ZoneModels = store_at(a_path)
	check(store.load_file(), "a store with no file yet loads empty")
	store.saw("Bree", ORC, "2026-10-01")
	var before: Dictionary = store.entries["Bree"]
	store.saw("Bree", ORC, "2026-10-02")
	check(int(store.seen("Bree", ORC).get("count", 0)) == 2 and str(store.seen("Bree", ORC).get("seen", "")) == "2026-10-02",
		"a sighting adds its model to the zone, a second raises the count and the day (%s)" % str(store.seen("Bree", ORC)))
	check(int((before["models"] as Dictionary)[ORC]["count"]) == 1, "the entry before is not changed in place")
	for _again: int in range(3):
		store.saw("Bree", ORC, "2026-10-02")
	store.saw("Bree", WOLF, "2026-08-01")
	store.saw("", ORC)
	store.saw("Bree", "")
	check(store.entries.size() == 1 and (store.entries["Bree"]["models"] as Dictionary).size() == 2,
		"a sighting with no zone or no model is nothing")
	check(str(store.seen("Bree", WOLF).get("seen", "")) == "2026-08-01", "each model its own day")
	check(store.dirty, "a sighting makes the store dirty")
	check(store.save_file() == OK and FileAccess.file_exists(a_path), "the store is saved (%s)" % store.error)
	var again: ZoneModels = store_at(a_path)
	# (A number read from JSON is a float: compared as written.)
	check(again.load_file() and JSON.stringify(JsonFile.whole_numbers(again.entries), "", true)
		== JSON.stringify(JsonFile.whole_numbers(store.entries), "", true), "and read again as it was")
	again.saw("Moria", WOLF, "2026-10-02")
	again.save_in_background()
	again.finish_writing()
	var third: ZoneModels = store_at(a_path)
	third.load_file()
	check(third.entries.has("Moria") and int(third.seen("Bree", ORC).get("count", 0)) == 5,
		"a save on the store's own thread writes the same file")
	again.free()
	third.free()

	# Another machine's file.
	var other: ZoneModels = store_at(b_path)
	for _n: int in range(3):
		other.saw("Bree", ORC, "2026-09-15")
	other.saw("Bree", HUNTER, "2026-09-20")
	other.saw("Fangorn", WOLF, "2026-09-01")
	other.saw("Bree", WOLF, "2026-08-20")
	other.save_file()
	other.free()
	var zones_before: Dictionary = store.entries.duplicate(true)
	check(store.merge_file(b_path) == 2, "another machine's file is taken in")
	check(int(store.seen("Bree", ORC).get("count", 0)) == 8 and str(store.seen("Bree", ORC).get("seen", "")) == "2026-10-02",
		"merged: the counts add and the newer day stays (%s)" % str(store.seen("Bree", ORC)))
	check(int(store.seen("Bree", WOLF).get("count", 0)) == 2 and str(store.seen("Bree", WOLF).get("seen", "")) == "2026-08-20",
		"merged: the other's newer day is taken (%s)" % str(store.seen("Bree", WOLF)))
	check(int(store.seen("Bree", HUNTER).get("count", 0)) == 1 and store.entries.has("Fangorn"),
		"merged: a model and a zone only the other has are kept")
	check(int((zones_before["Bree"]["models"] as Dictionary)[ORC]["count"]) == 5, "merged() changes neither of the two")
	var mirrored: Dictionary = ZoneModels.merged(JsonStore.read_store(b_path, ZoneModels.SECTION)[ZoneModels.SECTION], zones_before)
	check(int(mirrored["Bree"]["models"][ORC]["count"]) == 8 and str(mirrored["Bree"]["models"][ORC]["seen"]) == "2026-10-02"
		and mirrored.has("Fangorn"), "merged the other way round gives the same counts and days")

	# The seed under the play data.
	var seed_text: String = JSON.stringify({"about": "a test's seed", "schema": 1, "generated": {"by": "a test"}, "zones": {
		"Bree": {"models": {HUNTER: {"count": 6, "mobs": ["a hunter"]}, WOMAN: {"count": 1}, KING: {"count": 3}}},
		"Moria": {"models": {ORC: {"count": 40}}}}})
	AtomicFile.write_text(seed_path, seed_text)
	check(store.load_seed(seed_path) and store.seeded.size() == 2 and str(store.seed_provenance.get("by", "")) == "a test",
		"the seed is read, with what it says of itself")
	# Play: ORC 8 times (2 Oct), HUNTER once (20 Sep), WOLF twice (20 Aug). Seed: HUNTER 6 rooms, KING 3, WOMAN 1.
	var ranked: Array[String] = store.ranked("Bree", "2026-10-03")
	check(ranked == list([ORC, HUNTER, KING, WOLF]),
		"ranked: those seen lately first, the most seen first, then the others by how often in all; the rare one left out (%s)" % str(ranked))
	ranked = store.ranked("Bree", "2026-10-03", true)
	check(ranked.size() == 5 and ranked[4] == WOMAN, "ranked with the rare ones: they come last (%s)" % str(ranked))
	ranked = store.ranked("Bree", "2026-12-24")
	check(ranked == list([ORC, HUNTER, KING, WOLF]),
		"ranked months later: nothing is recent, the order is by play's count and the seed's rooms together (%s)" % str(ranked))
	check(store.ranked("Moria", "2026-10-03") == list([ORC]) and store.ranked("Nowhere").is_empty(),
		"a zone only the seed knows is ranked from the seed, an unknown one is empty")
	check("Moria" in store.zones() and "Fangorn" in store.zones(), "the zones are play's and the seed's")
	store.save_file()
	var written: Dictionary = JsonStore.read_store(a_path, ZoneModels.SECTION)
	check(not (written[ZoneModels.SECTION]["Bree"]["models"] as Dictionary).has(KING),
		"the seed is not written into the play file")
	check(FileAccess.get_file_as_string(seed_path) == seed_text, "and the seed's own file is left as it was")
	check(ZoneModels.day_number("2026-10-02") - ZoneModels.day_number("2026-09-02") == 30 and ZoneModels.day_number("") == -1,
		"days are counted between dates")
	store.persist = false
	store.free()

# -- The seed's tool -----------------------------------------------------------------------------------

func check_seed_tool() -> void:
	var catalogue := MapCatalogue.new()
	var rooms: Dictionary = {
		"1": ["101", "the Vale", "A notice hangs here.\nA grey wolf is here, snarling.\n"],
		"2": ["102", "the Vale", "A grey wolf is here, snarling.\nAn orc stands here.\n"],
		"3": ["103", "Moria", ""],
		"4": ["", "", "A grey wolf is here, snarling.\n"],
	}
	for id: String in rooms:
		var fields: Dictionary = {}
		if not str(rooms[id][1]).is_empty():
			fields["area"] = [rooms[id][1]]
		if not str(rooms[id][2]).is_empty():
			fields["contents"] = [rooms[id][2]]
		catalogue.room_table.add(room_record(id, {"room_id": id, "server_id": rooms[id][0], "name": "Room " + id, "fields": fields, "exits": {}}))
		if not str(rooms[id][0]).is_empty():
			catalogue.room_table.set_server(id, rooms[id][0])
	catalogue.mob_marks["3"] = PackedStringArray(["Balrog", "Nobody Known"])
	var mobs: Dictionary = {
		"grey wolf": {"names": ["A grey wolf"], "room": ["A grey wolf is here, snarling."], "sources": {}},
		"orc": {"names": [], "room": [], "sources": {"seen": [{"names": ["orc"], "room": ["An orc stands here."], "rooms": ["mume:103", "mume:999"]}]}},
		"balrog": {"names": ["The Balrog"], "room": [], "sources": {}},
	}
	var asked: Array[String] = []
	var resolve: Callable = func(name: String, _line: String, _room: String) -> String:
		asked.append(name)
		return WOLF if "wolf" in name else ORC if "orc" in name else KING
	var data: Dictionary = SeedTool.build(catalogue, mobs, resolve)
	var zones: Dictionary = data[ZoneModels.SECTION]
	check(zones.size() == 2 and zones.has("the Vale") and zones.has("Moria"), "the seed: a zone for each area with a mob (%s)" % str(zones.keys()))
	var vale: Dictionary = zones.get("the Vale", {}).get("models", {})
	check(int(vale.get(WOLF, {}).get("count", 0)) == 2 and int(vale.get(ORC, {}).get("count", 0)) == 1,
		"the seed: a model's count is the zone's rooms its mobs' lines stand in (%s)" % str(vale))
	check(str(vale.get(WOLF, {}).get("mobs", [])) == str(["a grey wolf"]), "the seed: the mobs are named as Room.Chars names them (%s)" % str(vale.get(WOLF, {})))
	var moria: Dictionary = zones.get("Moria", {}).get("models", {})
	check(int(moria.get(ORC, {}).get("count", 0)) == 1 and int(moria.get(KING, {}).get("count", 0)) == 1 and moria.size() == 2,
		"the seed: a room a mob was seen in and a MOB infomark the database knows count, an unknown mark does not (%s)" % str(moria))
	var made: Dictionary = data["generated"]
	check(int(made["lines_read"]) == 5 and int(made["lines_matched"]) == 4 and int(made["lines_without_area"]) == 1
		and int(made["marks_used"]) == 1 and int(made["seen_rooms_used"]) == 1 and int(made["mobs_placed"]) == 3,
		"the seed says what it was made from (%s)" % str(made))
	check("the Balrog" in asked and not "The Balrog" in asked, "a name is resolved with its article in lower case")
	# What the tool writes is what the store reads.
	var seed_path: String = folder.path_join("seed.json")
	AtomicFile.write_text(seed_path, JsonFile.text(data))
	var store := ZoneModels.new()
	check(store.load_seed(seed_path) and int(store.seeded["the Vale"][WOLF]) == 2, "the store reads the tool's file")
	store.free()
	if FileAccess.file_exists(ZoneModels.SEED_PATH):
		var shipped := ZoneModels.new()
		check(shipped.load_seed() and shipped.seeded.size() > 10 and not str(shipped.seed_provenance.get("map_sha256", "")).is_empty(),
			"the shipped seed is read, with its provenance (%d zones)" % shipped.seeded.size())
		shipped.free()

# -- The preload ---------------------------------------------------------------------------------------

func room(models: ZoneModels) -> RoomOccupants:
	var chars := RoomChars.new()
	var occupants := RoomOccupants.new()
	occupants.appearance_hooks.append(looks_of)
	root.add_child(occupants)
	occupants.bind(chars)
	occupants.set_viewer(Vector3(0.0, 0.0, 5.0), NORTH, true, Rect2(-8.0, -8.0, 16.0, 16.0), [], NORTH, false)
	occupants.rigs.spread = true
	occupants.add_child(models)
	occupants.zones.bind(models, func() -> String: return here, func(id: String) -> String: return str(ZONE_OF.get(id, "")),
		func() -> Reach: return reach)
	occupants.zones.quiet_override = func() -> bool: return still
	return occupants

func close(occupants: RoomOccupants) -> void:
	var chars: RoomChars = occupants.chars
	occupants.queue_free()
	await frames(2)
	chars.free()

static func seeded_store() -> ZoneModels:
	var models := ZoneModels.new()
	models.persist = false
	models.seeded = {"A": {ORC: 5, WOLF: 3, HUNTER: 2, WOMAN: 1}, "B": {WOMAN: 4, ORC: 9}}
	return models

## Waits until the pool has nothing of a zone's left to make ready; the frames it took.
func warmed(pool: RigPool) -> int:
	var waited: int = 0
	while pool.warming() and waited < 900:
		await process_frame
		waited += 1
	return waited

func check_preload() -> void:
	await frames(2)
	var nodes: float = Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	var orphans: float = Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	var models: ZoneModels = seeded_store()
	var occupants: RoomOccupants = room(models)
	var pool: RigPool = occupants.rigs
	var zones: ZonePreload = occupants.zones

	# -- Never in a frame that is not quiet ----------------------------------------------------------
	still = false
	here = "a1"
	await frames(6)
	check(zones.zone == "A", "the body's zone is its room's (%s)" % zones.zone)
	check(pool.built == 0 and pool.warm_steps == 0 and zones.listed.is_empty(),
		"nothing is listed or made ready in frames that are not quiet (%d built, %d steps)" % [pool.built, pool.warm_steps])
	still = true
	var waited: int = 0
	var first_step: int = -1
	while pool.warmed < 1 and waited < 900:
		await process_frame
		waited += 1
		if first_step < 0 and pool.warm_steps > 0:
			first_step = waited
	check(zones.listed == list([ORC, WOLF, HUNTER]), "the zone's models are listed most seen first, the rare one left out (%s)" % str(zones.listed))
	check(pool.warmed == 1 and pool.held(ORC) == 1 and pool.held(WOLF) == 0 and pool.held(HUNTER) == 0,
		"the most seen is made ready first (%d orc, %d wolf, %d hunter)" % [pool.held(ORC), pool.held(WOLF), pool.held(HUNTER)])
	check(first_step > 0 and first_step < waited and pool.warm_steps >= 2, "over frames, not in one (%d)" % waited)

	# -- Never in a step -----------------------------------------------------------------------------
	here = "a2"
	var steps: int = pool.warm_steps
	var built: int = pool.built
	await frames(ZonePreload.HOLD_FRAMES)
	check(pool.warm_steps == steps and pool.built == built,
		"nothing is made ready in the frame the body's room changes nor the %d after (%d steps then, %d now)" % [ZonePreload.HOLD_FRAMES, steps, pool.warm_steps])
	await warmed(pool)
	check(pool.warmed == 3 and pool.built == 3 and pool.held() == 3 and pool.ahead() == 3,
		"then the rest: a body of each of the zone's three kept warm (%d made, %d kept)" % [pool.warmed, pool.held()])
	check(pool.held(WOMAN) == 0 and pool.first_use(WOMAN), "the rare model is not made ready")
	check(zones.lists == 1, "a step inside the zone lists nothing anew (%d lists)" % zones.lists)

	# -- A figure of the zone's comes ----------------------------------------------------------------
	var chars: RoomChars = occupants.chars
	chars.apply_add(mob(1, "an orc"))
	check(bodied(occupants.views.get(1)), "a figure of a model made ready has its body in the call")
	check(pool.built == 3 and pool.reused == 1 and pool.ahead() == 2, "and it is the warm one (%d built, %d taken, %d still the zone's)"
		% [pool.built, pool.reused, pool.ahead()])
	check(int(models.seen("A", ORC).get("count", 0)) == 1 and str(models.seen("A", ORC).get("seen", "")) == JsonStore.today(),
		"the figure is filed under the room's zone with today's date (%s)" % str(models.seen("A", ORC)))
	chars.apply_add(mob(2, "Beleg the hunter", "player"))
	await frames(3)
	check(models.seen("A", HUNTER).is_empty(), "a player is not filed")
	chars.apply_remove(2)
	await frames(3)

	# -- Leaving the zone, and coming back -----------------------------------------------------------
	here = "c1"
	await frames(ZonePreload.HOLD_FRAMES + 3)
	check(zones.zone == "C" and zones.listed.is_empty(), "a zone with no models lists none (%s)" % str(zones.listed))
	check(pool.let_go >= 1 and pool.held(WOLF) == 0 and pool.ahead() == 0,
		"leaving the zone frees the warm bodies no figure took (%d freed, %d wolves kept)" % [pool.let_go, pool.held(WOLF)])
	check(bodied(occupants.views.get(1)), "the figure in the room keeps its body")
	built = pool.built
	steps = pool.warm_steps
	var made: int = pool.warmed
	here = "a1"
	await frames(ZonePreload.HOLD_FRAMES + 12)
	check(zones.listed.size() == 3 and not pool.warming(), "the zone entered again is listed again")
	check(pool.built == built and pool.warm_steps == steps and pool.warmed == made,
		"and builds nothing the second time (%d built then, %d now; %d steps then, %d now)" % [built, pool.built, steps, pool.warm_steps])

	# -- The zones within reach ----------------------------------------------------------------------
	reach = Reach.new()
	reach.rooms = list(["a1", "a2", "b1"])
	reach.searches = 1
	await frames(4)
	await warmed(pool)
	check(zones.near == list(["B"]), "the zones of the rooms within reach, the body's own aside (%s)" % str(zones.near))
	check(zones.listed == list([ORC, WOLF, HUNTER, WOMAN]), "their best models come after the body's zone's (%s)" % str(zones.listed))
	check(pool.held(WOMAN) == 1 and pool.built == built + 1, "and are made ready (%d built)" % pool.built)
	reach = null
	await frames(4)
	check(zones.near.is_empty() and pool.held(WOMAN) == 0, "the reach gone, its zone's warm body is freed")
	await close(occupants)
	await frames(3)
	check(pool.held() == 0, "the room freed, the pool is empty (%d)" % pool.held())
	pool = null
	zones = null

	# -- The caps ------------------------------------------------------------------------------------
	models = seeded_store()
	occupants = room(models)
	pool = occupants.rigs
	pool.warm_most = 2
	here = "a2"
	# A figure waiting comes before the zone's models: the one in the making is set aside for the figure's.
	waited = 0
	while not bool(pool._making.get("ahead", false)) and waited < 60:
		await process_frame
		waited += 1
	check(bool(pool._making.get("ahead", false)) and pool.warmed == 0, "a zone's model is in the making (%d frames)" % waited)
	chars = occupants.chars
	chars.apply_add(mob(5, "a woman"))
	check(not bodied(occupants.views.get(5)), "a figure of a model not made ready waits, as before")
	waited = 0
	while not bodied(occupants.views.get(5)) and waited < 900:
		await process_frame
		waited += 1
	check(bodied(occupants.views.get(5)) and pool.warmed == 0,
		"and its model is made before the zone's, which is set aside (%d frames, %d of the zone's made)" % [waited, pool.warmed])
	chars.apply_remove(5)
	await warmed(pool)
	check(pool.warmed == 3 and pool.ahead() == 2,
		"then the zone's: no more warm bodies than the pool's share for them (%d made ready, %d the zone's)" % [pool.warmed, pool.ahead()])
	check(pool.held(HUNTER) == 0 and not pool.first_use(HUNTER), "the model past it is made ready all the same, its body not kept")
	await close(occupants)
	await frames(3)
	check(pool.held() == 0, "the second room freed, its pool is empty (%d)" % pool.held())
	models = seeded_store()
	occupants = room(models)
	pool = occupants.rigs
	pool.total = 1
	here = "a1"
	await frames(ZonePreload.HOLD_FRAMES + 2)
	await warmed(pool)
	check(pool.warmed == 3 and pool.held() == 1 and not pool.first_use(WOLF),
		"the pool's total holds: every model made ready, one body kept (%d made, %d kept)" % [pool.warmed, pool.held()])
	await close(occupants)
	await frames(3)
	pool = null
	occupants = null
	models = null
	var nodes_after: float = Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	var orphans_after: float = Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	check(nodes_after <= nodes, "no node is left behind (%d nodes before, %d after)" % [int(nodes), int(nodes_after)])
	check(orphans_after <= orphans, "no orphan is left behind (%d before, %d after)" % [int(orphans), int(orphans_after)])
