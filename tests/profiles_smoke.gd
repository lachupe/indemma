# tier: map
extends "res://tests/test_support.gd"

# Player profiles: where they are kept, what they know of the map, the screen that picks or makes
# one, and what playing one changes.
#
# The store keeps each profile in a folder of its own under a root with an index beside them,
# names them as MUME does, refuses a second profile of the same name and moves a deleted one
# aside instead of erasing it. The knowledge keeps each room the body stood in under MUME's id,
# or the map's id with a fingerprint where MUME gave none, says whether it was a live visit or an
# offline step, and saves a minute after a change (sooner at a quiet moment). Neither writes anything while told not to
# keep state. In the whole app, a test run shows no profile screen; opened, the screen puts the
# overlay editor away and keeps every key off the world, makes a profile from what is filled in
# and gives the player that body -- a Meshy figure animated from the library, with every
# pose. A visit is live only where MUME's Room.Info and MMapper's position agree, offline only for
# the explorer's own step, and nothing for a relocation or a bare position; the session's report
# of the character is kept only for the profile's own character, and only while MUME is attached.
# A female character is offered the women's bodies first and a male one the men's; a profile whose
# name is not the character's names the character in its own field; the default bodies are the
# catalogue's townsfolk, and the Medieval Woman's sword is hidden wherever she is built.
#
#   ./run.sh --headless --script tests/profiles_smoke.gd -- --map=/path/to/arda.xml
#
# Everything is written under throwaway roots in user://, removed again at the end.

const MapSource = preload("res://tests/map_source.gd")
const Store = preload("res://src/runtime/profile/profile_store.gd")
const Knowledge = preload("res://src/runtime/profile/profile_knowledge.gd")
const Races = preload("res://src/runtime/profile/profile_races.gd")
const Screen = preload("res://src/runtime/hud/profile_screen.gd")

const POSES: Array[String] = ["idle", "walk", "run", "sit", "sleep", "combat", "cast", "die"]

var failed: bool = false
var app: Node3D
var roots: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func send(code: Key, unicode: int = 0, physical: Key = KEY_NONE, ctrl: bool = false) -> void:
	var down := InputEventKey.new()
	down.keycode = code
	down.ctrl_pressed = ctrl
	down.physical_keycode = physical if physical != KEY_NONE else code
	down.unicode = unicode
	down.pressed = true
	Input.parse_input_event(down)
	await settle(2)
	var up: InputEventKey = down.duplicate()
	up.pressed = false
	Input.parse_input_event(up)
	await settle(1)

## A root nobody else uses, emptied first.
func throwaway(label: String) -> String:
	var path: String = "user://profiles-smoke-%s-%d" % [label, OS.get_process_id()]
	remove_tree(path)
	roots.append(path)
	return path

static func remove_tree(path: String) -> void:
	var directory := DirAccess.open(path)
	if directory == null:
		return
	directory.include_hidden = true
	for sub: String in directory.get_directories():
		remove_tree(path.path_join(sub))
	for file: String in directory.get_files():
		DirAccess.remove_absolute(path.path_join(file))
	DirAccess.remove_absolute(path)

func run() -> void:
	store_checks()
	await knowledge_checks()
	races_checks()
	await arm_checks(Races.new())
	var map_path: String = MapSource.require()
	if map_path.is_empty():
		finish()
		return
	await app_checks(map_path)
	finish()

func finish() -> void:
	for path: String in roots:
		remove_tree(path)
	if failed:
		end_test(1)
		return
	print("PASS: profiles are stored, named, validated and moved aside on delete; map progress is recorded live from Room.Info and offline for steps, never for relocations or bare positions, with a debounced save and nothing written when state is not kept; the profile screen builds, puts the editor away, blocks keys and creates a profile; only the profile's own character is observed; a profile gives the player a retargeted Meshy body with every pose; bodies follow the character's sex, a profile can name its MUME character, the default bodies are the townsfolk and the Healer wears no cross")
	end_test(0)

# -- The store ------------------------------------------------------------------------------

func store_checks() -> void:
	check(Store.tidy_name("  bROGA ") == "Broga", "a name is written as MUME writes it")
	check(Store.slug_of("Broga") == "broga", "the slug is the name, small")
	var root: String = throwaway("store")
	var store := Store.new(root, true)
	check(store.list().is_empty(), "a new root has no profiles")
	check(not store.name_problem("").is_empty(), "an empty name is refused")
	check(not store.name_problem("B").is_empty(), "a one-letter name is refused")
	check(not store.name_problem("Bro9").is_empty(), "a name with a digit is refused")
	check(not store.name_problem("Bro ga").is_empty(), "a name with a space is refused")
	check(not store.name_problem("Abcdefghijklmnopqrstu").is_empty(), "a name over twenty letters is refused")
	check(store.name_problem("Broga").is_empty(), "a plain MUME name is accepted")
	var made: Dictionary = store.create({"name": "broga", "sex": "male", "side": "free", "race": "man",
		"subrace": "rohir", "class": "warrior", "model": "res://assets/creatures/meshy/players/Man_Warrior_Male_Meshy.glb"})
	check(str(made.get("slug", "")) == "broga", "create gives the profile its slug")
	check(str(made.get("name", "")) == "Broga", "create keeps the tidy name")
	check(str(made.get("mode", "")) == "cartographer", "a new profile plays the full map")
	check(FileAccess.file_exists(root.path_join("broga/profile.json")), "the profile is written to its own folder")
	check(FileAccess.file_exists(root.path_join("index.json")), "the index is written")
	check(not store.name_problem("BROGA").is_empty(), "a second profile of the same name is refused")
	check(store.create({"name": "Broga"}).is_empty() and not store.error.is_empty(), "create refuses a taken name and says why")
	var second: Dictionary = store.create({"name": "Ashnak", "side": "shadow", "race": "orc", "class": "scout"})
	second["last_used"] = int(made.get("last_used", 0)) + 100
	store.save_profile(second)
	# A key this code does not know (a later schema's, a hand edit) survives touch, update_identity and save_profile.
	var rich: Dictionary = again_probe(store, "broga")
	check(str(rich.get("avatar_id", "")) == "kept-id" and str(rich.get("future_key", "")) == "kept", "saving a profile keeps the keys it does not know: " + str(rich.keys()))
	var again := Store.new(root, true)
	var rows: Array[Dictionary] = again.list()
	check(rows.size() == 2, "both profiles are listed after reading the root again")
	check(not rows.is_empty() and str(rows[0].get("slug", "")) == "ashnak", "the profile played last is listed first")
	var loaded: Dictionary = again.load_profile("broga")
	check(str(loaded.get("race", "")) == "man" and str(loaded.get("subrace", "")) == "rohir", "a profile reads back as written")
	check(typeof(loaded.get("created")) == TYPE_INT, "times read back as whole numbers")
	check(loaded.get("observed") is Dictionary and loaded.get("prefs") is Dictionary, "the profile has its observed and prefs sections")
	check(again.delete("ashnak") == OK, "a profile can be deleted")
	check(not DirAccess.dir_exists_absolute(root.path_join("ashnak")), "a deleted profile's folder leaves the root")
	var moved: PackedStringArray = DirAccess.get_directories_at(root.path_join(".deleted"))
	check(moved.size() == 1 and moved[0].begins_with("ashnak-"), "a deleted profile's folder is kept under .deleted")
	check(FileAccess.file_exists(root.path_join(".deleted").path_join(moved[0] if not moved.is_empty() else "x").path_join("profile.json")),
		"a deleted profile keeps its file")
	check(again.list().size() == 1 and again.last_slug() == "broga", "the index forgets a deleted profile")
	DirAccess.remove_absolute(root.path_join("index.json"))
	check(Store.new(root, true).list().size() == 1, "without an index the folders say which profiles there are")
	# Nothing at all is written while state is not kept.
	var off_root: String = throwaway("off")
	var off := Store.new(off_root, false)
	var unsaved: Dictionary = off.create({"name": "Nobody", "race": "hobbit"})
	check(not unsaved.is_empty() and off.list().size() == 1, "a store that keeps nothing still lists what it made")
	check(not off.load_profile("nobody").is_empty(), "and can load it back from memory")
	check(not DirAccess.dir_exists_absolute(off_root), "a store that keeps nothing writes nothing")

## Writes unknown keys into `slug`'s file, then touches, edits identity and saves; returns what a fresh store reads.
func again_probe(store: Store, slug: String) -> Dictionary:
	var profile: Dictionary = store.load_profile(slug)
	profile["avatar_id"] = "kept-id"
	profile["future_key"] = "kept"
	store.save_profile(profile)
	var fresh := Store.new(store.root, true)
	fresh.touch(fresh.load_profile(slug))
	fresh.update_identity(slug, {"mode": "explorer"})
	return Store.new(store.root, true).load_profile(slug)

# -- The knowledge --------------------------------------------------------------------------

## A catalogue of three rooms, two with MUME ids and one without.
static func small_catalogue() -> MapCatalogue:
	var catalogue := MapCatalogue.new()
	for row: Array in [["10", "123", "A Room"], ["11", "", "A Room Nobody Numbered"], ["12", "124", "Another Room"]]:
		catalogue.rooms[str(row[0])] = {"room_id": row[0], "server_id": row[1], "name": row[2],
			"attributes": {}, "fields": {"description": ["Words about %s." % row[2]]}, "exits": {}}
	return catalogue

func knowledge_checks() -> void:
	var catalogue: MapCatalogue = small_catalogue()
	var root: String = throwaway("knowledge")
	var folder: String = root.path_join("broga")
	var knowledge := Knowledge.new()
	root_add(knowledge)
	knowledge.open(folder, true)
	var entry: Dictionary = knowledge.record_visit(catalogue, "10", "offline", 1000)
	check(knowledge.room("mume:123").get("src") == "offline", "a room with a MUME id is kept under it")
	check(int(entry.get("visits", 0)) == 1 and int(entry.get("first", 0)) == 1000, "the first visit is counted and dated")
	knowledge.record_visit(catalogue, "10", "live", 2000)
	check(knowledge.room("mume:123").get("src") == "live", "a live visit makes the room live")
	check(int(knowledge.room("mume:123").get("visits", 0)) == 2 and int(knowledge.room("mume:123").get("last", 0)) == 2000,
		"visits are counted and the last is dated")
	knowledge.record_visit(catalogue, "10", "offline", 3000)
	check(knowledge.room("mume:123").get("src") == "live", "an offline visit never takes a live room back")
	knowledge.record_visit(catalogue, "11", "offline")
	var local: Dictionary = knowledge.room("local:11")
	check(not local.is_empty(), "a room without a MUME id is kept under its map id")
	check(str(local.get("fp", "")).length() == 12, "and carries a fingerprint of its words")
	check(str(local.get("fp", "")) == DiscoveryPolicy.fingerprint(catalogue, "11"), "the fingerprint is of the room's name and description")
	check(not knowledge.room("mume:123").has("fp"), "a room with a MUME id needs no fingerprint")
	check(not FileAccess.file_exists(folder.path_join("knowledge.json")), "the knowledge is not written at once")
	check(knowledge.saver.due_ms - Time.get_ticks_msec() > Knowledge.SAVE_DELAY_MS - 5000, "the save is due a minute after the change")
	knowledge.saver.due_ms = Time.get_ticks_msec() # The minute has passed (IoQueue.DB_SAVE_INTERVAL_MS).
	var waited: int = 0
	while not FileAccess.file_exists(folder.path_join("knowledge.json")) and waited < 300:
		await process_frame
		waited += 1
		if waited % 30 == 0:
			await create_timer(0.25).timeout
	check(FileAccess.file_exists(folder.path_join("knowledge.json")), "the knowledge is written once its minute is up")
	check(not knowledge.dirty, "and is no longer waiting to be written")
	var reread := Knowledge.new()
	root_add(reread)
	reread.open(folder, true)
	check(reread.room_count() == 2 and reread.room("mume:123").get("src") == "live", "the knowledge reads back as written")
	# Written at once when asked, as on quitting or switching profiles.
	reread.record_visit(catalogue, "12", "offline")
	check(reread.flush() == OK, "a flush writes at once")
	var third := Knowledge.new()
	root_add(third)
	third.open(folder, true)
	check(third.room_count() == 3, "what a flush wrote is there to read")
	# Nothing is written while state is not kept.
	var off_folder: String = throwaway("knowledge-off").path_join("nobody")
	var off := Knowledge.new()
	root_add(off)
	off.open(off_folder, false)
	off.record_visit(catalogue, "10", "live")
	off.flush()
	check(off.room_count() == 1, "knowledge that is not kept is still recorded in memory")
	check(not DirAccess.dir_exists_absolute(off_folder), "knowledge that is not kept writes nothing")
	for node: Node in [knowledge, reread, third, off]:
		node.queue_free()
	await settle(2)

func root_add(node: Node) -> void:
	root.add_child(node)

# -- The race table -------------------------------------------------------------------------

func races_checks() -> void:
	var races := Races.new()
	check(races.error.is_empty(), "the race table loads: " + races.error)
	check(races.races_of("free").size() == 5 and races.races_of("shadow").size() == 3, "five races of the Free Peoples and three of the Shadow")
	for entry: Dictionary in races.races:
		var id: String = str(entry.get("id", ""))
		check(races.bodies(id).size() == (entry.get("bodies", []) as Array).size() + (entry.get("female_bodies", []) as Array).size(),
			"every body listed for %s is installed" % id)
	# Since 2026-10-09 every race's bodies are its own Meshy warrior, a man and a woman (TODO A.18, assets/creatures/meshy/
	# players), and the Quaternius townsfolk; no Meshy body is offered to a player any more.
	for id: String in ["man", "elf", "half-elf", "hobbit", "dwarf", "orc", "troll", "numenorean"]:
		for job: String in ["", "warrior", "mage", "healer", "scout", "ranger"]:
			for path: String in races.bodies(id, job):
				check(ResourceLoader.exists(path), "%s %s is offered an installed body: %s" % [id, job, path])
		check(Array(races.bodies(id, "", "male")).any(func(path: String) -> bool: return "/players/" in path and "_Male_" in path),
			"%s has its own man's body" % id)
		check(Array(races.bodies(id, "", "female")).any(func(path: String) -> bool: return "/players/" in path and "_Female_" in path),
			"%s has its own woman's body" % id)
	# Each class its own type first (TODO A.14, 2026-10-09): a mage or healer the caster, a scout or ranger the scout, a
	# warrior the warrior; trolls have no casters or scouts.
	for id: String in ["man", "elf", "half-elf", "hobbit", "dwarf", "orc", "numenorean"]:
		for pair: Array in [["mage", "_Caster_"], ["healer", "_Caster_"], ["scout", "_Scout_"], ["ranger", "_Scout_"], ["warrior", "_Warrior_"]]:
			for sex: String in ["male", "female"]:
				var first: String = races.bodies(id, str(pair[0]), sex)[0]
				check(str(pair[1]) in first, "a %s %s %s is offered the %s body first: %s" % [sex, id, pair[0], pair[1], first])
	# A parked body (FEAT.110: replaced by a new one, its files kept for other uses) is never offered to a player.
	for entry: Dictionary in races.races:
		var offered: PackedStringArray = races.bodies(str(entry.get("id", "")))
		for parked: Variant in entry.get("parked_bodies", []):
			check(not races.body_path(str(parked)) in offered, "%s's parked %s is not offered" % [entry.get("id", ""), str(parked).get_file()])
	check(is_equal_approx(races.height("troll"), 2.30) and is_equal_approx(races.height("hobbit"), 1.10), "races stand at their heights")
	check(races.race_for_mume("Cave Troll") == "troll" and races.race_for_mume("Black Numenorean") == "numenorean",
		"MUME's words name the races")
	check(races.mume_fits("orc", "Tarkhnarb Orc") and not races.mume_fits("elf", "Orc"), "MUME's word fits its own race only")
	check(str(races.start_room("free").get("room", "")) == "mume:4489332", "the Free Peoples start in the Halls of Awaiting")
	check(str(races.start_room("shadow").get("room", "")) == "mume:13527665", "the Shadow starts beneath Barad-dur")
	sex_checks(races)
	default_body_checks()
	parked_use_checks(races)

## A retargeted body keeps its arms (FEAT.110 review, 2026-10-25, the user: "somehow all tripo models have very short
## hands"): the retarget hands over rotations only, so in the idle each player body's shoulder-to-wrist length is its
## rest length, within ARM_KEPT -- one body of each rig: Tripo's Unreal-named, Tripo's Mixamo-named, Meshy's, the
## Modular people's. The short arms were the models' own: the T-pose pictures they were made from had them shortened to
## fit a tall canvas (tools/player_bodies.py proportions). A body whose shoulder-to-wrist length at rest is under
## ARM_SHORT of its head joint's height over its ankle (a real adult's about 0.37; the Meshy bodies 0.30 to 0.41, the
## first Tripo ones 0.24 to 0.29) is named, a warning, not a failure: it waits for a new model.
const ARM_KEPT: float = 0.03
const ARM_SHORT: float = 0.30
const ARM_RIGS: Array[String] = ["upperarm_twist_01_l", "mixamorig_LeftForeArm", "LeftForeArm", "Index1.L"]

func arm_checks(races: Races) -> void:
	var tried: Dictionary = {}
	var seen: Dictionary = {}
	var short: PackedStringArray = []
	for entry: Dictionary in races.races:
		for path: String in races.bodies(str(entry.get("id", ""))):
			if seen.has(path):
				continue
			seen[path] = true
			var body := RetargetedBody.new()
			root.add_child(body)
			if not body.build(path):
				body.queue_free()
				continue
			var skeleton: Skeleton3D = body.target_skeleton
			var rig: String = ""
			var raw: Node3D = (load(path) as PackedScene).instantiate()
			var raw_skeleton: Skeleton3D = RetargetedBody.first_skeleton(raw)
			for name: String in ARM_RIGS:
				if raw_skeleton != null and raw_skeleton.find_bone(name) >= 0:
					rig = name
					break
			raw.free()
			var bones: Array[int] = [skeleton.find_bone("LeftUpperArm"), skeleton.find_bone("LeftLowerArm"), skeleton.find_bone("LeftHand")]
			var head: int = skeleton.find_bone("Head")
			var foot: int = skeleton.find_bone("LeftFoot")
			if bones.has(-1) or head < 0 or foot < 0:
				body.queue_free()
				continue
			var rest: float = arm_length(skeleton, bones, true)
			var tall: float = skeleton.get_bone_global_rest(head).origin.y - skeleton.get_bone_global_rest(foot).origin.y
			if tall > 0.0 and rest / tall < ARM_SHORT:
				short.append("%s %.2f" % [path.get_file().get_basename(), rest / tall])
			if not rig.is_empty() and not tried.has(rig):
				tried[rig] = true
				body.play("Idle")
				for frame: int in range(8):
					await process_frame
				var posed: float = arm_length(skeleton, bones, false)
				check(absf(posed / rest - 1.0) < ARM_KEPT, "%s (%s rig) keeps its arm length in the idle: %.3f of its rest"
					% [path.get_file(), rig, posed / rest])
			body.queue_free()
	check(tried.size() >= 3, "the arm length is checked on each rig the player bodies have: %s" % [tried.keys()])
	if not short.is_empty():
		print("WARN: player bodies whose arms are short of %.2f of the head's height in their own rest (new models wanted): %s"
			% [ARM_SHORT, ", ".join(short)])

static func arm_length(skeleton: Skeleton3D, bones: Array[int], at_rest: bool) -> float:
	var points: Array[Vector3] = []
	for bone: int in bones:
		points.append(skeleton.get_bone_global_rest(bone).origin if at_rest else skeleton.get_bone_global_pose(bone).origin)
	return points[0].distance_to(points[1]) + points[1].distance_to(points[2])

## The parked bodies are reused (FEAT.110, 2026-10-25, the user: "make sure old bodies are still in the pool and reused"):
## each is a named NPC's -- a hand's model in mobs.json, a notable's, or a zone's -- or listed in races.json's
## 'parked_unused' with its reason, never both; none is one of the townsfolk. Since 2026-10-27 (the user: "use all of the
## old parked bodies") they also go to common, unnamed mobs of their race and sex, so the old named-NPC-only rule is gone.
func parked_use_checks(races: Races) -> void:
	var table: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Races.TABLE_PATH))
	var unused: Dictionary = table.get("parked_unused", {})
	var notables: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string("res://data/mobs/notables.json")) as Dictionary).get("notables", {})
	var mobs: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string("res://data/mobs/mobs.json")) as Dictionary).get("mobs", {})
	var zones: String = FileAccess.get_file_as_string("res://data/mobs/zone_models.json")
	var pinned: Dictionary = {}
	for key: String in notables:
		for model: Variant in (notables[key] as Dictionary).get("models", []):
			pinned[str(model)] = "notable " + key
	for key: String in mobs:
		var choice: Variant = (mobs[key] as Dictionary).get("model")
		if choice is Dictionary and (choice as Dictionary).has("model"):
			pinned[str((choice as Dictionary)["model"])] = "mob " + key
	var parked: Dictionary = {}
	for entry: Dictionary in races.races:
		for relative: Variant in entry.get("parked_bodies", []):
			parked[races.body_path(str(relative))] = true
	for path: String in parked:
		var used: bool = pinned.has(path) or ('"%s"' % path) in zones
		var reason: String = str(unused.get(path, ""))
		check(used != not reason.is_empty(), "parked %s is a named NPC's or listed unused with a reason, not both (pinned: %s)"
			% [path.get_file(), str(pinned.get(path, "zone" if used else "no"))])
		check(not "townsfolk" in CreatureCatalogue.tokens_of(path), "parked %s is none of the townsfolk" % path.get_file())
	for path: Variant in unused:
		check(parked.has(str(path)), "parked_unused names a parked body: %s" % str(path).get_file())

## Bodies by sex: a female character is offered the women's bodies first and a male one the
## men's, each followed by the rest; a race with no woman's body gives both the same list and says
## why in the data. Existing profiles keep loading with the bodies they were made with.
func sex_checks(races: Races) -> void:
	for entry: Dictionary in races.races:
		var id: String = str(entry.get("id", ""))
		var listed: Array = (entry.get("bodies", []) as Array) + (entry.get("female_bodies", []) as Array)
		var missing: PackedStringArray = []
		for relative: Variant in listed:
			if not ResourceLoader.exists(races.body_path(str(relative))):
				missing.append(str(relative))
		check(missing.is_empty(), "every body listed for %s is installed; missing %s" % [id, ", ".join(missing)])
		var men: PackedStringArray = races.installed(entry.get("bodies", []))
		var women: PackedStringArray = races.installed(entry.get("female_bodies", []))
		var as_male: PackedStringArray = races.bodies(id, "", "male")
		var as_female: PackedStringArray = races.bodies(id, "", "female")
		check(as_male.size() == men.size() + women.size() and as_female.size() == as_male.size(),
			"every body of %s stays within reach whatever the sex" % id)
		if women.is_empty():
			check(as_male == as_female, "%s, with no woman's body, offers both sexes the same" % id)
			check(not str(entry.get("female_note", "")).is_empty(), "%s says in the data why it has no woman's body" % id)
			continue
		var first_women: PackedStringArray = as_female.slice(0, women.size())
		var first_men: PackedStringArray = as_male.slice(0, men.size())
		check(Array(first_women).all(func(path: String) -> bool: return path in women), "a female %s is offered the women's bodies first: %s" % [id, str(first_women)])
		check(Array(first_men).all(func(path: String) -> bool: return path in men), "a male %s is offered the men's bodies first: %s" % [id, str(first_men)])
	for id: String in ["man", "half-elf", "elf", "hobbit", "dwarf", "orc", "troll", "numenorean"]:
		check(races.has_female_bodies(id), "%s has women's bodies" % id)
		var first: String = races.bodies(id, "", "female")[0]
		check(first.contains("_Female_") or first.ends_with("/Medieval_Woman.gltf") or first.ends_with("/Traveller_Female.glb") or first.ends_with("/Witch.glb"),
			"a %s woman is first offered a woman's body: %s" % [id, first])
	check(races.bodies("dwarf", "warrior", "female") != races.bodies("dwarf", "warrior", "male"), "a dwarf woman has a body of her own")
	check(races.bodies("hobbit", "")[0].contains("Hobbit_Warrior_") or races.bodies("hobbit", "")[0].ends_with("/Farmer.glb"), "a hobbit is first offered a hobbit's body: " + races.bodies("hobbit", "")[0])

## The default body pool is the catalogue's plain townsfolk, and the Medieval Woman's sword is hidden
## wherever she is built, not only where the catalogue dresses her.
func default_body_checks() -> void:
	var catalogue := CreatureCatalogue.load_default()
	var pool: PackedStringArray = []
	for body: String in EntityView.MODELS:
		pool.append(EntityView.MODEL_ROOT + body)
	var townsfolk: PackedStringArray = catalogue.fallback_models.duplicate()
	pool.sort()
	townsfolk.sort()
	check(pool == townsfolk, "EntityView's default bodies are the catalogue's townsfolk: %s against %s" % [str(pool), str(townsfolk)])
	var figure := EntityView.new()
	root.add_child(figure)
	figure.configure_creature({"model": "res://assets/creatures/quaternius/people/Medieval_Woman.gltf", "height": 1.7}, "")
	var crosses: Array[MeshInstance3D] = []
	var shown: int = 0
	for node: Node in figure.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh != null and CreatureCatalogue.names_any(mesh, ["Sword"]):
			crosses.append(mesh)
		elif mesh.visible and mesh.mesh != null:
			shown += 1
	check(not crosses.is_empty(), "the Medieval Woman carries a sword mesh to hide")
	check(crosses.all(func(mesh: MeshInstance3D) -> bool: return not mesh.visible), "her sword is hidden when EntityView builds her")
	check(shown > 0, "the rest of her is drawn")
	var plain := EntityView.new()
	root.add_child(plain)
	plain.configure(Color.WHITE, "", "Somebody")
	check(not plain.find_children("*", "RetargetedBody", true, false).is_empty(), "a default body is still a retargeted figure")
	figure.queue_free()
	plain.queue_free()

# -- The app --------------------------------------------------------------------------------

func app_checks(map_path: String) -> void:
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	var link := OfflineLink.new()
	app.link.free()
	app.link = link
	root.add_child(app)
	await settle()
	check(app.profiles != null and app.knowledge != null, "the app has a profile store and knowledge")
	check(app.profile.is_empty(), "a test run plays no profile")
	check(app.profile_screen == null, "a test run shows no profile screen")
	check(not app.profiles.persist and not app.knowledge.persist, "a test run keeps no profile state")
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	if app.catalogue == null:
		check(false, "the map loads")
		return
	app.navigator.confirm_room("1", true)
	await settle(5)
	check(app.knowledge.room_count() == 0, "with no profile nothing is recorded")

	# The screen, over a store of its own that does keep what it makes.
	var root_path: String = throwaway("app")
	app.profiles = Store.new(root_path, true)
	app.profiles_controller.open_profiles()
	await settle(3)
	var screen: Screen = app.profile_screen
	check(screen != null and screen.visible, "the profile screen opens")
	check(app.hud.popup_layer != null and app.hud.popup_layer.layer > app.hud.top.layer, "it stands on a layer above the minimap")
	check(screen.creation.visible and not screen.picker.visible, "with no profiles it opens on a new one")
	check(not screen.back_button.visible, "with no profiles there is nothing to go back to")
	check(screen.create_button.disabled, "Create waits for a name")
	check(not screen.discovery.mode.disabled and not screen.discovery.enabled(), "the full map is chosen and discovery is offered")

	# Keys stay off the world while it is open.
	var room_before: String = app.body_view.body_room
	screen.name_field.release_focus()
	await send(KEY_W, 119)
	await send(KEY_KP_8, 0, KEY_KP_8)
	await send(KEY_T, 0, KEY_NONE, true)
	await send(KEY_ENTER)
	check(link.sent.is_empty(), "no movement key reaches the game while the screen is open")
	check(app.body_view.body_room == room_before, "the body stays where it is")
	check(not app.console.expanded, "no hotkey acts while the screen is open")
	check(not app.console.is_typing(), "Enter does not go to the command line")
	screen.name_field.grab_focus()
	screen.name_field.edit()
	await settle(2)
	for letter: String in "wasd":
		await send(OS.find_keycode_from_string(letter.to_upper()), letter.unicode_at(0))
	await send(KEY_KP_4, 0, KEY_KP_4)
	check(app.input_controller.editing_field(), "the name field counts as a field being typed into")
	check(link.sent.is_empty(), "typing a name moves nobody")
	check(screen.name_field.text == "wasd", "the letters go into the name, and the keypad does not: '%s'" % screen.name_field.text)
	# Enter on a name that cannot be used leaves the field taking keys, to put the name right.
	screen.name_field.text = "bo2"
	screen.name_field.caret_column = 3
	screen.validate()
	await send(KEY_ENTER)
	check(screen.visible and screen.name_field.is_editing(), "Enter on a name that cannot be used keeps the field being typed into")
	await send(KEY_BACKSPACE)
	await send(KEY_X, 120)
	check(screen.name_field.text == "box", "and the name can be put right: '%s'" % screen.name_field.text)

	screen.name_field.text = "T1"
	screen.validate()
	check(screen.create_button.disabled, "a name with a digit cannot be created")
	check(screen.problem.get_parent() == screen.create_button.get_parent() and not screen.problem.text.is_empty()
		and screen.problem.get_index() < screen.create_button.get_index(),
		"why Create is greyed stands in the foot, left of the buttons (FIX.772 P3): %s" % screen.problem.text)
	screen.name_field.text = "testa"
	screen.validate()
	check(not screen.create_button.disabled, "a valid name can be created")
	check(screen.pick("side", "free") and screen.pick("race", "elf") and screen.pick("subrace", "noldo"), "the side, race and subrace can be chosen")
	check(screen.pick("class", "mage"), "the class can be chosen")
	check(ResourceLoader.exists(screen.chosen_body()), "an elf mage is offered an installed body: " + screen.chosen_body())
	screen.step_body(1)
	check(screen.body_index == 1, "the body steps on")
	screen.step_body(-1)
	check(screen.preview_body != null and screen.preview_body.get_parent() == screen.preview_viewport, "the chosen body stands in the preview")
	screen.create_button.pressed.emit()
	await settle(3)
	check(not screen.visible, "Create closes the screen")
	check(str(app.profile.get("name", "")) == "Testa", "the new profile is played")
	check(FileAccess.file_exists(root_path.path_join("testa/profile.json")), "the new profile is stored")
	var stored: Dictionary = app.profiles.load_profile("testa")
	check(str(stored.get("race", "")) == "elf" and str(stored.get("subrace", "")) == "noldo" and str(stored.get("class", "")) == "mage",
		"the stored profile has what was chosen")
	check(not str(stored.get("model", "")).is_empty() and ResourceLoader.exists(str(stored.get("model", ""))), "the stored profile has the chosen body: " + str(stored.get("model", "")))
	body_checks(app.actor, "the player")
	body_checks(app.ghost, "the ghost")
	check(app.ghost.spirit, "the ghost is still drawn as a spirit")
	check(app.get_window().title.ends_with("Testa"), "the window's title names the profile")

	# The guard lifts once the screen is closed.
	await send(KEY_W, 119)
	check(link.sent == ["north"], "movement keys go to the game again once the screen is closed")
	link.sent.clear()

	# Reopened, it lists the profiles, and Enter continues with the one being played.
	app.profiles_controller.open_profiles()
	await settle(2)
	check(screen.visible and screen.picker.visible, "reopened, the screen lists the profiles")
	check(screen.cancel_button.visible and screen.delete_button.disabled, "the profile being played can be closed back to, not deleted")
	# FEAT.436: Continue alone in the foot; Edit and Move aside… by the selected profile; New profile… at the list's head.
	check(screen.continue_button.get_parent().get_children().filter(func(c: Node) -> bool: return c is Button).size() == 1
		and screen.selection_row.is_ancestor_of(screen.delete_button) and screen.selection_row.is_ancestor_of(screen.edit_button)
		and screen.delete_button.text == "Move aside…" and screen.selection_label.text.ends_with("(playing now)"),
		"the foot holds Continue alone; the selection's row names it, with Edit and Move aside…: %s" % screen.selection_label.text)
	screen.ask_delete()
	check(not screen.confirm_row.visible, "the profile being played is not moved aside")
	await send(KEY_ENTER)
	check(not screen.visible and str(app.profile.get("slug", "")) == "testa", "Enter continues with the chosen profile")

	# The overlay editor, which hears its keys before the screen does, is put away when it opens:
	# Delete removes nothing behind it, and Escape closes the screen, not the editor's selection.
	app.document.toggle_editor()
	await settle(3)
	var edit_room: String = ""
	var edit_item: String = ""
	var edit_items: int = 0
	for candidate: String in app.window.views.keys():
		for entry: Dictionary in app.editor.items(str(candidate)):
			var item_id: String = str(entry.get("id", ""))
			if not item_id.is_empty() and app.editor.holder_for(str(candidate), item_id) != null:
				edit_room = str(candidate)
				edit_item = item_id
				break
		if not edit_item.is_empty():
			break
	check(app.editor.enabled and not edit_item.is_empty(), "the editor is on with a prop to select")
	if not edit_item.is_empty():
		app.editor.select(edit_room, edit_item)
		edit_items = app.editor.items(edit_room).size()
	var had_undo: bool = app.editor.history.has_undo()
	app.profiles_controller.open_profiles()
	await settle(3)
	check(screen.visible and not app.editor.enabled, "opening the profile screen puts the editor away")
	await send(KEY_DELETE)
	check(app.editor.items(edit_room).size() == edit_items and app.editor.history.has_undo() == had_undo and not app.editor.dirty,
		"Delete removes no prop behind the screen")
	await send(KEY_ESCAPE)
	check(not screen.visible, "Escape closes the screen")

	# What a run starts with, by its command line.
	app.profiles_controller.choose_profile_at_start(PackedStringArray(["--no-profile"]))
	check(not screen.visible, "--no-profile asks for nothing")
	app.profile = {}
	app.profiles_controller.choose_profile_at_start(PackedStringArray(["--profile=TESTA"]))
	check(not screen.visible and str(app.profile.get("slug", "")) == "testa", "--profile= plays the profile it names")
	# Since TODO 11.10 (the user's decision of 2026-10-04) a start that names no profile, or one that is not there,
	# asks on the start window (Log in or Play offline), not on the profile screen.
	var start: StartController = app.start_controller
	app.profiles_controller.choose_profile_at_start(PackedStringArray(["--profile=Nobody"]))
	check(start.screen.visible and not screen.visible, "a profile that is not there: the start window asks")
	check("Nobody" in str(app.contexts.ui.notice()), "and the notice says it was not found")
	start.screen.close()
	app.start_view_mode = CameraController.FIRST_PERSON
	app.profiles_controller.choose_profile_at_start(PackedStringArray())
	check(start.screen.visible, "with nothing named the start window asks")
	check(app.profiles_controller.loader_view_mode == CameraController.FIRST_PERSON and app.start_view_mode.is_empty(),
		"the view the user settings asked for is kept aside for the file while the start window holds the start")
	start.screen.close()
	start.probe.stop()
	app.profiles_controller.apply_profile(app.profiles.load_profile("testa"))
	check(app.profiles_controller.loader_view_mode == null, "once a profile is played the file follows its view again")
	# Without a race table no profile can be made, and the start does not ask for one.
	var table: Races = app.race_table
	app.race_table = Races.new("")
	var playing: Dictionary = app.profile
	app.profile = {}
	app.profiles_controller.choose_profile_at_start(PackedStringArray())
	check(not screen.visible and not start.screen.visible and "No profile" in str(app.contexts.ui.notice()),
		"with no race table the run starts without a profile, and says why")
	app.race_table = table
	app.profile = playing
	var bare := Screen.new()
	root.add_child(bare)
	bare.bind(Store.new(throwaway("bare"), false), Races.new(""))
	bare.open()
	bare.name_field.text = "Somebody"
	bare.validate()
	check(bare.create_button.disabled and "race" in bare.problem.text.to_lower(),
		"a screen with no race table says so rather than blaming a body: '%s'" % bare.problem.text)
	bare.queue_free()

	# Visits: offline while no session is attached to MUME, live once MMapper says where the body is.
	var offline_target: String = ""
	for direction: String in ["north", "east", "south", "west", "up", "down"]:
		var targets: Array[String] = ExitRule.of_room(app.catalogue.rooms, app.body_view.body_room, direction)
		if targets.size() == 1 and not MapPresentation.is_deathtrap(app.catalogue, targets[0]):
			offline_target = targets[0]
			break
	check(not offline_target.is_empty(), "the start room has a way out")
	app.navigator.request_room(offline_target)
	await settle(2)
	var offline_key: String = Knowledge.key_of(app.catalogue, offline_target)
	check(app.knowledge.room(offline_key).get("src") == "offline", "an explorer's step is an offline visit")
	# A relocation -- search, Go to this room, the room menu -- is no visit at all.
	var far: String = str(app.catalogue.server_ids.get("377071", ""))
	check(not far.is_empty() and app.navigator.request_room(far, true), "the explorer can be relocated to Rivendell")
	await settle(2)
	check(app.knowledge.room("mume:377071").is_empty(), "a relocation records no visit")
	# Attached to MUME, a position on its own -- what _map goto sends -- is not a visit either.
	app.vitals.character = "Testa" # Visit evidence must belong to the profile's character.
	link.session_state_changed.emit({"upstream": "connected", "role": "driving", "echo": true})
	link.position_changed.emit({"serverId": 4489332, "name": "Halls of Awaiting"})
	await settle(3)
	var halls: String = str(app.catalogue.server_ids.get("4489332", ""))
	check(app.body_view.body_room == halls, "MMapper's position moves the body")
	check(app.knowledge.room("mume:4489332").is_empty(), "a position without MUME's Room.Info records nothing")
	# MUME's Room.Info for the room the body already stands in pairs with the position before it.
	link.package_received.emit("Room.Info", {"id": 4489332, "name": "Halls of Awaiting"})
	await settle(2)
	check(app.knowledge.room("mume:4489332").get("src") == "live", "MUME's Room.Info for the confirmed room makes it a live visit")
	var unmapped: int = 1
	while app.catalogue.server_ids.has(str(unmapped)):
		unmapped += 1
	var said_before: int = app.console.all_lines().size()
	link.package_received.emit("Room.Info", {"id": unmapped, "name": "Unmapped Hall", "desc": "Tapestries cover the cavern walls.",
		"terrain": "city", "exits": {"n": {"id": 1}, "e": {"name": "gate", "flags": ["door", "closed"]}}})
	link.package_received.emit("Room.Chars.Set", [{"id": 31, "name": "a grey spirit", "type": "npc"}])
	link.package_received.emit("MMapper.Room.Contents", {"serverId": unmapped, "seen": true, "objects": [
		{"index": 0, "line": "A bowl of pale dew stands here.", "name": null, "count": 1, "container": false, "keyword": null,
			"target": null, "state": {}}]})
	link.position_changed.emit({"serverId": unmapped, "name": "Unmapped Hall"})
	await settle(2)
	var said: String = "\n".join(app.console.all_lines().slice(said_before))
	check(not app.body_view.body_confirmed and "Unmapped Hall" in said and "not in the loaded map" in said,
		"a room the map lacks unplaces the body and says so: '%s'" % said)
	var card: InfoBar = app.hud.info
	check(card.title.text == "Unmapped Hall" and card.title.tooltip_text == "Tapestries cover the cavern walls.",
		"the room card names the room MUME is in and gives its description: '%s' / '%s'" % [card.title.text, card.title.tooltip_text])
	check("north" in card.exits_text() and "east" in card.exits_text(), "the room card lists MUME's exits: '%s'" % card.exits_text())
	check("grey spirit" in card.present_text() and "pale dew" in card.present_text(),
		"the room card lists MUME's people and things: '%s'" % card.present_text())
	# Room.Info, then the position after it: a live arrival, counted once however often it is repeated.
	var next_room: String = ""
	for direction: String in ["north", "east", "south", "west", "up", "down"]:
		for target: String in ExitRule.of_room(app.catalogue.rooms, halls, direction):
			if not str(app.catalogue.rooms[target].get("server_id", "")).is_empty():
				next_room = target
				break
		if not next_room.is_empty():
			break
	check(not next_room.is_empty(), "the Halls of Awaiting lead to a room with a MUME id")
	if not next_room.is_empty():
		var next_id: int = int(str(app.catalogue.rooms[next_room]["server_id"]))
		var next_key: String = "mume:%d" % next_id
		for i: int in range(2):
			link.package_received.emit("Room.Info", {"id": next_id})
			link.position_changed.emit({"serverId": next_id})
			await settle(2)
		check(app.body_view.body_room == next_room and app.knowledge.room(next_key).get("src") == "live", "Room.Info then the position is a live visit")
		check(int(app.knowledge.room(next_key).get("visits", 0)) == 1, "a repeated Room.Info for the same room is not another visit: %d" % int(app.knowledge.room(next_key).get("visits", 0)))
	# Confirmed in the room the explorer had already put the body in: no step, but MUME's arrival
	# there makes it a live visit.
	var bree: String = str(app.catalogue.server_ids.get("15496063", ""))
	check(not bree.is_empty() and app.navigator.request_room(bree, true), "the explorer can be relocated to Bree")
	await settle(2)
	check(app.knowledge.room("mume:15496063").is_empty(), "the relocation itself records nothing")
	link.package_received.emit("Room.Info", {"id": 15496063})
	link.position_changed.emit({"serverId": 15496063})
	await settle(2)
	check(app.body_view.body_room == bree and app.knowledge.room("mume:15496063").get("src") == "live",
		"the room the body already stood in becomes live once MUME puts the character there: %s" % str(app.knowledge.room("mume:15496063")))
	link.session_state_changed.emit({"upstream": "disconnected", "role": "driving", "echo": true})
	link.package_received.emit("Room.Info", {"id": 13527665})
	link.position_changed.emit({"serverId": 13527665, "name": "In a Dungeon beneath Barad-dur"})
	await settle(3)
	check(app.knowledge.room("mume:13527665").is_empty(),
		"a position MMapper gives while not connected to MUME records nothing, whatever came before it")
	app.knowledge.flush()
	check(not FileAccess.file_exists(root_path.path_join("testa/knowledge.json")), "a test run writes no knowledge")

	var own_observed: Dictionary = app.profile.get("observed", {}).duplicate(true)
	var own_name: String = str(app.profile.get("name", ""))
	app.vitals.character = ""
	link.package_received.emit("Char.StatusVars", {"name": "Grishka", "race": "Troll", "subrace": "Cave Troll", "level": 5})
	await settle(3)
	check(app.profile.get("observed", {}) == own_observed and str(app.profile.get("name", "")) == own_name,
		"nothing is kept or changed while MUME is not attached")
	link.session_state_changed.emit({"upstream": "connected", "role": "driving", "echo": true})
	await settle(3)
	var grishka: Dictionary = app.profiles.find_character("Grishka")
	check(str(app.profile.get("name", "")) == "Grishka" and not grishka.is_empty(),
		"a character MUME names that has no profile gets one, and it is played: %s" % str(app.profile.get("name", "")))
	check(str(grishka.get("race", "")) == "troll" and str(grishka.get("side", "")) == str(app.race_table.race("troll").get("side", ""))
		and str(grishka.get("subrace", "")) == "cave", "made from MUME's race, its side and subrace: %s" % str(grishka))
	check(str(app.profile.get("model", "")) in app.race_table.bodies("troll") or app.race_table.bodies("troll").is_empty(),
		"with a body of its race: %s" % str(app.profile.get("model", "")))
	link.package_received.emit("Char.StatusVars", {"name": "Testa", "race": "Troll", "subrace": "Cave Troll", "level": 5})
	await settle(3)
	var observed: Dictionary = app.profile.get("observed", {})
	check(str(app.profile.get("name", "")) == "Testa" and str(observed.get("name", "")) == "Testa" and int(observed.get("level", 0)) == 5,
		"another character named plays its own profile, and its report is kept: %s" % str(observed))
	check(str(app.profile.get("race", "")) == "troll" and str(app.profiles.load_profile("testa").get("race", "")) == "troll",
		"what MUME says of the race replaces what the profile was given offline")
	check(str(app.profile.get("model", "")) in app.race_table.bodies("troll") or app.race_table.bodies("troll").is_empty(),
		"and its body follows the race")
	# Once the game has gone, what CharVitals still remembers is written into no other profile, nor
	# is it when MMapper replays it to a client attaching again.
	link.link_state_changed.emit("disconnected")
	await settle(2)
	check(app.mume_upstream.is_empty(), "a closed link forgets MUME's side of the session")
	var other: Dictionary = app.profiles.create({"name": "Othera", "side": "free", "race": "man", "class": "warrior",
		"model": "res://assets/creatures/meshy/players/Man_Warrior_Male_Meshy.glb"})
	check(not other.is_empty(), "a second profile can be made: " + app.profiles.error)
	app.profiles_controller.apply_profile(other)
	await settle(2)
	check(unobserved(),
		"a profile chosen after the game has gone takes nothing from the last session")
	link.session_state_changed.emit({"upstream": "connected", "role": "driving", "echo": true})
	await settle(3)
	check(unobserved(),
		"a character reported before this profile was chosen is not written into it")
	link.session_state_changed.emit({"upstream": "disconnected", "role": "driving", "echo": true})
	await character_checks(link)

	# A profile set directly, as other tests may, with a body no longer installed.
	app.profiles_controller.apply_profile({"slug": "direct", "name": "Direct", "race": "dwarf", "class": "warrior", "model": "res://nowhere.fbx",
		"prefs": {"first_person": false}})
	await settle(2)
	body_checks(app.actor, "a dwarf whose body is missing")
	var dwarf: Array[Node] = app.actor.find_children("*", "RetargetedBody", true, false)
	if not dwarf.is_empty():
		var body: Node3D = dwarf[0]
		var tall: float = BodyModel.measure(body).size.y * body.scale.y
		check(absf(tall - 1.25) < 0.15, "the player stands at the race's height: %.2f" % tall)
	await move_aside_checks()
	await discard_checks()
	app.queue_free()

## FIX.776 P5: Back/Cancel or Escape asks once before dropping a changed form; an unchanged form goes at once.
func discard_checks() -> void:
	var screen: Screen = app.profile_screen
	app.profiles_controller.open_profiles()
	await settle(2)
	screen.show_creation()
	await settle(2)
	screen.back()
	check(not screen.creation.visible, "an unchanged form goes at once")
	screen.show_creation()
	await settle(2)
	screen.name_field.text = "Somebody"
	screen.back()
	check(screen.creation.visible and screen.back_button.text == Screen.DISCARD_WORDS and screen.problem.text == Screen.DISCARD_LINE,
		"a changed form asks once before Back drops it")
	screen.back()
	check(not screen.creation.visible, "the second press drops it")
	screen.close()
	await settle(3)

## FIX.772 P1: "Move X aside?" acts on X, never on what is selected when it is confirmed; it closes when the selection
## moves; Enter is not Continue while it asks.
func move_aside_checks() -> void:
	var screen: Screen = app.profile_screen
	app.profiles_controller.open_profiles()
	await settle(2)
	var at_a: int = -1
	var at_o: int = -1
	for row: int in screen.list.item_count:
		screen.list.select(row)
		if screen.selected_slug() == "testa":
			at_a = row
		elif screen.selected_slug() == "othera":
			at_o = row
	check(at_a >= 0 and at_o >= 0, "two profiles to move aside: %d, %d" % [at_a, at_o])
	if at_a < 0 or at_o < 0:
		return
	screen.list.select(at_o)
	screen.list.item_selected.emit(at_o)
	screen.ask_delete()
	check(screen.asking_delete() and screen.asked_slug == "othera", "Move aside… asks about the selected profile")
	check(screen.confirm_no.has_focus(), "the keyboard goes to Keep it while the question is up")
	await send(KEY_ENTER)
	check(screen.visible and app.profiles.row("othera").has("name"), "Enter does not Continue, and moves nothing aside: it keeps it")
	screen.ask_delete()
	screen.list.select(at_a)
	screen.list.item_selected.emit(at_a)
	check(not screen.asking_delete(), "selecting another profile closes the question about the first")
	screen.ask_delete()
	screen.list.select(at_o) # moved without the list's signal: the confirmation must still act on testa
	screen.delete_selected()
	check(not app.profiles.row("testa").has("name") and app.profiles.row("othera").has("name"),
		"confirming moves aside the profile it named, not the one selected since")
	screen.close()
	await settle(3)

## The creation view's optional Character field: a profile whose name is not the MUME character's
## names the character there, and the session's report of that character is then kept as its own.
## A female character is offered the women's bodies first, and the Healer's cross stays hidden on
## the preview and on the player. A profile made before bodies had a sex keeps its body.
func character_checks(link: OfflineLink) -> void:
	var screen: Screen = app.profile_screen
	app.profiles_controller.open_profiles()
	await settle(2)
	screen.show_creation()
	await settle(2)
	screen.name_field.text = "br0g"
	screen.validate()
	check(screen.create_button.disabled and "Letters" in screen.problem.text, "the name follows MUME's rules: '%s'" % screen.problem.text)
	screen.name_field.grab_focus()
	screen.name_field.edit()
	screen.name_field.caret_column = screen.name_field.text.length()
	await settle(2)
	check(app.input_controller.editing_field(), "the Name field counts as a field being typed into")
	await send(KEY_W, 119)
	check(link.sent.is_empty() and screen.name_field.text == "br0gw", "typing into it moves nobody: '%s'" % screen.name_field.text)
	screen.name_field.text = "brog"
	screen.validate()
	check(not screen.create_button.disabled, "a valid name can be created: '%s'" % screen.problem.text)
	check(screen.pick("side", "free") and screen.pick("race", "man") and screen.pick("class", "healer"), "a healer of Men can be chosen")
	check(not screen.chosen_body().ends_with("/Healer.fbx"), "a man healer is offered a man's body first: " + screen.chosen_body())
	check(screen.pick("sex", "female"), "the sex can be chosen")
	check((screen.chosen_body().contains("_Female_") or screen.chosen_body().ends_with("/Medieval_Woman.gltf") or screen.chosen_body().ends_with("/Traveller_Female.glb") or screen.chosen_body().ends_with("/Witch.glb")), "a woman healer is offered a woman's body first: " + screen.chosen_body())
	var women: PackedStringArray = app.race_table.installed(app.race_table.race("man").get("female_bodies", []))
	check(Array(screen.bodies.slice(0, women.size())).all(func(path: String) -> bool: return path in women),
		"the women's bodies come first for a woman")
	check(screen.preview_body != null and not shows_cross(screen.preview_body), "the preview's Healer wears no cross")
	check(not screen.values().has("character"), "a profile has one name: the character's in MUME")
	screen.create_button.pressed.emit()
	await settle(3)
	check(str(app.profile.get("name", "")) == "Brog" and not app.profile.has("character"),
		"the profile's name is the character's, as MUME writes it: %s" % str(app.profile.get("name", "")))
	var drawn: String = str(app.profile.get("model", ""))
	check(str(app.profile.get("sex", "")) == "female" and (drawn.contains("_Female_") or drawn.ends_with("/Medieval_Woman.gltf") or drawn.ends_with("/Traveller_Female.glb") or drawn.ends_with("/Witch.glb")), "the profile is a woman drawn as a woman: " + drawn)
	check(not shows_cross(app.actor), "the player's Healer wears no cross")
	link.package_received.emit("Char.StatusVars", {"name": "Brog", "race": "Man", "subrace": "Eriadorian", "level": 7})
	await settle(2)
	link.session_state_changed.emit({"upstream": "connected", "role": "driving", "echo": true})
	await settle(3)
	var observed: Dictionary = app.profile.get("observed", {})
	check(str(observed.get("name", "")) == "Brog" and int(observed.get("level", 0)) == 7,
		"the character's report is kept: %s" % str(observed))
	check(str(app.profile.get("race", "")) == "man" and str(app.profile.get("sex", "")) == "female", "a race that fits and the sex chosen here stay")
	link.session_state_changed.emit({"upstream": "disconnected", "role": "driving", "echo": true})
	check(app.profiles.create({"name": "x", "race": "man", "class": "warrior"}).is_empty(),
		"the store refuses a name MUME could not have")
	var old: Dictionary = {"name": "Profc", "character": "Brogson", "race": "man"}
	check(ProfileStore.one_name(old) and old["name"] == "Brogson" and not old.has("character"),
		"a profile kept with another character's name takes that name")
	var same: Dictionary = {"name": "Profd", "character": "", "race": "man"}
	check(ProfileStore.one_name(same) and same["name"] == "Profd" and not same.has("character"),
		"and one kept with none keeps its own")
	# A profile made before bodies had a sex, with no sex or character in it, is played as it was.
	app.profiles_controller.apply_profile({"slug": "olda", "name": "Olda", "race": "man", "class": "healer",
		"model": "res://assets/creatures/quaternius/people/Medieval_Woman.gltf", "prefs": {"first_person": false}})
	await settle(2)
	body_checks(app.actor, "an older profile's body")
	check(not shows_cross(app.actor), "and its Medieval Woman carries no sword of her own")

## Whether any mesh of the figure called Cross is drawn.
func shows_cross(figure: Node) -> bool:
	for node: Node in figure.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.visible and mesh.mesh != null and CreatureCatalogue.names_any(mesh, ["Sword"]) and not mesh.get_parent() is BoneAttachment3D:
			return true
	return false

## Whether the profile being played has taken nothing from a session: no character, and nothing
## observed of one.
func unobserved() -> bool:
	var observed: Variant = app.profile.get("observed", {})
	var seen: String = str((observed as Dictionary).get("name", "")) if observed is Dictionary else ""
	return seen.is_empty()

## The figure is a Meshy body on the library's animations, not a Kenney character, and has
## a clip for every pose.
func body_checks(figure: EntityView, who: String) -> void:
	var retargeted: Array[Node] = figure.find_children("*", "RetargetedBody", true, false)
	check(not retargeted.is_empty(), "%s has a retargeted body" % who)
	var kenney: bool = false
	for node: Node in figure.find_children("*", "", true, false):
		if not node.scene_file_path.is_empty() and node.scene_file_path.begins_with("res://assets/characters/"):
			kenney = true
	check(not kenney, "%s is not a Kenney character" % who)
	var missing: PackedStringArray = []
	for pose: String in POSES:
		if not figure.clips.has(pose):
			missing.append(pose)
	check(missing.is_empty(), "%s has a clip for every pose; missing %s" % [who, ", ".join(missing)])
