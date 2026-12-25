# tier: fast
extends "res://tests/test_support.gd"

# The mob database's sides and the friend guard reading them (data/mobs/mobs.json: side, race, aggro_group,
# do_not_anger, written by tools/mob_sides.py; src/runtime/session/friend_rules.gd). With a small database of the
# test's own: the fields load and the accessors answer, absent meaning unknown; a figure of the room carries
# them; and FriendRules.judge() goes by them before any guess from the name: the other side's guard is a
# target whatever its name, one's own side's garrison is not to be angered with the group's label as the
# reason, an own-side mob is a friend, a neutral one nobody's, and a mob the database says nothing of is
# still judged by the words of its name. Saving the client's own parts keeps the fields in the file. Then
# the shipped database: every value is an allowed one, every group has its label, and the Dark Tower's
# garrison is not to be angered by a player of the Shadow. Synthetic: no map, no link.
#
#   ./run.sh --headless --script tests/friend_sides_smoke.gd

## The test's own folder. One per process: every test run shares one user:// (~/.local/share/indemma-tests), and
## two sessions running the fast tier at once ran this test twice over one folder, each wiping the other's files
## (the flake of 2026-10-01: "MUME naming Bn moves the keys to Bn's profile", "There is already a profile called
## Gjurza"). Not a constant for that reason, though it is used as one.
var ROOT: String = "user://friend_sides_smoke-%d" % OS.get_process_id()

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	DirAccess.make_dir_recursive_absolute(ROOT)
	var path: String = ROOT.path_join("mobs.json")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify({"about": "test", "schema": 2, "sources": {},
		"aggro_groups": {"dark-tower": {"label": "the Dark Tower's garrison", "side": "shadow"}, "bree-watch": {"label": "Bree's watch", "side": "free"}},
		"mobs": {
			"fortress guard": {"names": ["A fortress guard"], "room": [], "sources": {"sides": {"side": "hand", "aggro_group": "hand", "do_not_anger": "hand", "race": "name"}},
				"side": "shadow", "race": "orc", "aggro_group": "dark-tower", "do_not_anger": true},
			"bree guard": {"names": ["A Bree guard"], "room": [], "sources": {}, "side": "free", "race": "man", "aggro_group": "bree-watch", "do_not_anger": true},
			"snaga": {"names": ["A snaga"], "room": [], "sources": {}, "side": "shadow", "race": "orc"},
			"grey wolf": {"names": ["A grey wolf"], "room": [], "sources": {}, "side": "neutral", "race": "wolf"},
			"smuggler": {"names": ["A smuggler"], "room": [], "sources": {}, "race": "man"},
			"odd one": {"names": ["An odd one"], "room": [], "sources": {}, "side": "sideways"},
			"tower guard": {"names": ["A man of the Tower guard"], "room": [], "sources": {}}}}))
	file.close()
	var db := MobDatabase.new()
	db.persist = false
	root.add_child(db)
	check(db.load_file(path), "the database is read")
	# The fields, and absent for unknown.
	check(db.side_of("fortress guard") == "shadow" and db.race_of("fortress guard") == "orc" and db.aggro_group_of("fortress guard") == "dark-tower"
		and db.do_not_anger("fortress guard") and db.group_label("dark-tower") == "the Dark Tower's garrison",
		"a mob's side, race, aggro group and do-not-anger load, and its group's label")
	check(db.side_of("smuggler") == "" and db.race_of("smuggler") == "man" and db.aggro_group_of("smuggler") == "" and not db.do_not_anger("smuggler")
		and db.side_of("nobody at all") == "" and db.group_label("") == "" and db.group_label("no such") == "no such",
		"what the file does not say is unknown, not guessed")
	check(db.side_of("odd one") == "", "a side that is none of the three is no side")
	check(db.side_of(MobDatabase.key_of("A fortress guard")) == "shadow", "by the name Room.Chars gives, article and all")
	# A figure of the room carries them.
	var friends := FriendRules.new()
	check(friends.load_rules(), "the shipped rules are read")
	friends.database = db
	var guard: Dictionary = friends.sides_of({"name": "A fortress guard", "type": "npc"})
	check(guard == {"side": "shadow", "aggro_group": "dark-tower", "group_label": "the Dark Tower's garrison", "do_not_anger": true},
		"a figure carries what the database says of it: %s" % guard)
	check(friends.sides_of({"name": "A smuggler", "type": "npc"}).is_empty() and friends.sides_of({"name": "Gandalf", "type": "ally"}).is_empty(),
		"and nothing where it says nothing, or of a player")
	# The verdicts.
	var orc_guard: Dictionary = {"name": "A fortress guard", "kind": "creature", "type": "npc", "flags": []}
	orc_guard.merge(guard)
	var as_shadow: Dictionary = FriendRules.judge(orc_guard, friends.rules, "shadow", {})
	check(as_shadow["verdict"] == FriendRules.ANGER and as_shadow["reason"] == "the Dark Tower's garrison",
		"to a player of the Shadow the Dark Tower's guard is not to be angered, and the reason is the garrison: %s" % as_shadow)
	var as_free: Dictionary = FriendRules.judge(orc_guard, friends.rules, "free", {})
	check(as_free["verdict"] == "" and as_free["reason"] == "other side", "to a player of the Free Peoples it is a target, guard or not: %s" % as_free)
	check(FriendRules.judge(orc_guard, friends.rules, "", {})["verdict"] == FriendRules.ANGER, "with the player's side unknown the careful verdict stands")
	var bree: Dictionary = {"name": "A Bree guard", "kind": "creature", "type": "npc"}
	bree.merge(friends.sides_of(bree))
	check(FriendRules.judge(bree, friends.rules, "free", {}) == {"verdict": FriendRules.ANGER, "reason": "Bree's watch", "title": RoomChars.title({"name": "A Bree guard"})}
		and FriendRules.judge(bree, friends.rules, "shadow", {})["verdict"] == "", "a free town's watch: not to be angered by the Free, a target to the Shadow")
	var snaga: Dictionary = {"name": "A snaga", "kind": "creature", "type": "npc"}
	snaga.merge(friends.sides_of(snaga))
	check(FriendRules.judge(snaga, friends.rules, "shadow", {}) == {"verdict": FriendRules.FRIEND, "reason": "your side", "title": RoomChars.title({"name": "A snaga"})}
		and FriendRules.judge(snaga, friends.rules, "free", {})["verdict"] == "", "an own-side mob with no crowd behind it is a friend; the other side's a target")
	var wolf: Dictionary = {"name": "A grey wolf", "kind": "creature", "type": "npc"}
	wolf.merge(friends.sides_of(wolf))
	check(FriendRules.judge(wolf, friends.rules, "free", {})["verdict"] == "" and FriendRules.judge(wolf, friends.rules, "shadow", {})["verdict"] == "",
		"a neutral mob is nobody's friend")
	# The order: the fight, the hand list and the group still come first.
	var fighting: Dictionary = orc_guard.duplicate()
	fighting["engaged"] = true
	check(FriendRules.judge(fighting, friends.rules, "shadow", {})["verdict"] == "", "the one already fighting the player is neither, garrison or not")
	check(FriendRules.judge(orc_guard, friends.rules, "shadow", {FriendRules.hand_key("A fortress guard"): FriendRules.FOE})["verdict"] == "",
		"the hand list's word comes before the database's")
	var pet: Dictionary = wolf.duplicate()
	pet["kind"] = "follower"
	check(FriendRules.judge(pet, friends.rules, "free", {})["verdict"] == FriendRules.FRIEND, "a follower is a friend whatever the database says of its kind")
	# The fallback: a mob the database says nothing of is judged by its name, as before.
	var tower: Dictionary = {"name": "a man of the Tower guard", "kind": "creature", "type": "npc"}
	tower.merge(friends.sides_of(tower))
	check(friends.sides_of(tower).is_empty() and FriendRules.judge(tower, friends.rules, "free", {})["verdict"] == FriendRules.ANGER,
		"a mob the database says nothing of is still judged by the words of its name")
	# The database's word overrides the name's: a "guard" of the other side is no reason to hold back.
	var named: Dictionary = {"name": "a man of the Tower guard", "kind": "creature", "type": "npc", "side": "shadow"}
	check(FriendRules.judge(named, friends.rules, "free", {})["verdict"] == "", "and where the database names the other side, the name's 'guard' does not spare it")
	var chars := RoomChars.new()
	chars.apply_set([
		{"id": 10, "name": "A Bree guard", "type": "npc"}, {"id": 11, "name": "A fortress guard", "type": "npc"},
		{"id": 12, "name": "A snaga", "type": "npc"}, {"id": 13, "name": "A grey wolf", "type": "npc"},
		{"id": 14, "name": "A smuggler", "type": "npc"}, {"id": 15, "name": "An elven scout", "type": "npc"},
		{"id": 16, "name": "An orc scout", "type": "npc"}, {"id": 17, "name": "A pedlar", "type": "npc"},
		{"id": 20, "name": "Gandalf", "type": "ally"}, {"id": 21, "name": "Kazadoe", "type": "enemy"},
		{"id": 22, "name": "Wanderer", "type": "neutral"}])
	friends.set_side("free")
	var free_sees: Array[FriendRules.Whose] = [FriendRules.Whose.OURS, FriendRules.Whose.ENEMYS, FriendRules.Whose.ENEMYS, FriendRules.Whose.NOBODYS,
		FriendRules.Whose.NOBODYS, FriendRules.Whose.OURS, FriendRules.Whose.ENEMYS, FriendRules.Whose.NOBODYS,
		FriendRules.Whose.OURS, FriendRules.Whose.ENEMYS, FriendRules.Whose.NOBODYS]
	var told: Array[FriendRules.Whose] = []
	for id: int in [10, 11, 12, 13, 14, 15, 16, 17, 20, 21, 22]:
		told.append(friends.whose(chars, null, id))
	check(told == free_sees, "to a player of the Free: own guard, the other side's guard and mob, a neutral mob, one the database does not know, an elven and an orcish name, a pedlar, an ally, an enemy and a neutral player: %s" % [told])
	check(friends.verdict_of(chars, null, 10)["verdict"] == FriendRules.ANGER and friends.whose(chars, null, 10) == FriendRules.Whose.OURS,
		"a guard of our own side who is not to be angered is still of our side")
	check(friends.whose(chars, null, 99) == FriendRules.Whose.NOBODYS, "nobody in the room is nobody's")
	friends.hand[FriendRules.hand_key("A pedlar")] = FriendRules.FOE
	check(friends.whose(chars, null, 17) == FriendRules.Whose.ENEMYS, "a marked foe is the other side's")
	friends.hand.clear()
	friends.set_side("shadow")
	check(friends.whose(chars, null, 12) == FriendRules.Whose.OURS and friends.whose(chars, null, 11) == FriendRules.Whose.OURS
		and friends.whose(chars, null, 10) == FriendRules.Whose.ENEMYS and friends.whose(chars, null, 16) == FriendRules.Whose.OURS
		and friends.whose(chars, null, 15) == FriendRules.Whose.ENEMYS and friends.whose(chars, null, 13) == FriendRules.Whose.NOBODYS,
		"to a player of the Shadow the sides turn round, the neutral wolf stays nobody's")
	friends.set_side("")
	check(friends.whose(chars, null, 12) == FriendRules.Whose.NOBODYS and friends.whose(chars, null, 21) == FriendRules.Whose.ENEMYS,
		"with the player's side unknown, no mob is anybody's, an enemy player is still the enemy")
	chars.free()
	# The client's save never touches the shipped file (FEAT.417, ADR 0175): its own parts go to its own file.
	var before: String = FileAccess.get_file_as_string(path)
	db.local_path = ROOT.path_join("own.json")
	db.mobs["snaga"] = {"seen": {"names": ["A snaga"], "first_seen": "2026-10-01"}}
	db.touch("snaga")
	check(db.save_file() == OK, "the client's own parts are saved")
	var kept: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(db.local_path))
	check(FileAccess.get_file_as_string(path) == before and kept["mobs"]["snaga"]["sources"].has("seen") and not kept["mobs"]["snaga"].has("race"),
		"into its own file, the sides and groups left in the shipped one")
	db.persist = false
	db.queue_free()
	await shipped()
	for name: String in DirAccess.get_files_at(ROOT):
		DirAccess.remove_absolute(ROOT.path_join(name))
	DirAccess.remove_absolute(ROOT)
	if not failed:
		print("PASS: the mob database's side, race, aggro group and do-not-anger load, absent meaning unknown; a figure carries them and the friend guard goes by them before the name: the other side's guard a target, one's own garrison not to be angered with its label as the reason, an own-side mob a friend, a neutral nobody's, the name's words only where the database is silent; a save leaves them in the shipped file; the shipped database's values are all allowed ones")
	end_test(1 if failed else 0)

func shipped() -> void:
	var db := MobDatabase.new()
	db.persist = false
	root.add_child(db)
	check(db.load_file(MobDatabase.DEFAULT_PATH), "the shipped database is read")
	var sided: int = 0
	var raced: int = 0
	var grouped: int = 0
	var careful: int = 0
	var wrong: PackedStringArray = []
	for key: String in db.imported:
		var entry: Dictionary = db.imported[key]
		if entry.has("side"):
			sided += 1
			if str(entry["side"]) not in MobDatabase.SIDES:
				wrong.append("%s: side %s" % [key, entry["side"]])
		if entry.has("race"):
			raced += 1
			if str(entry["race"]) != str(entry["race"]).to_lower() or str(entry["race"]).is_empty():
				wrong.append("%s: race %s" % [key, entry["race"]])
		if entry.has("aggro_group"):
			grouped += 1
			if not db.aggro_groups.has(str(entry["aggro_group"])) or str((db.aggro_groups[str(entry["aggro_group"])] as Dictionary).get("label", "")).is_empty():
				wrong.append("%s: group %s has no label" % [key, entry["aggro_group"]])
		if entry.has("do_not_anger"):
			careful += 1
			if entry["do_not_anger"] != true:
				wrong.append("%s: do_not_anger %s" % [key, entry["do_not_anger"]])
		var how: Variant = (entry.get("sources", {}) as Dictionary).get("sides", {})
		for field: String in MobDatabase.SIDE_FIELDS:
			if entry.has(field) and (not how is Dictionary or str((how as Dictionary).get(field, "")).is_empty()):
				wrong.append("%s: %s has no source" % [key, field])
	check(wrong.is_empty(), "every value in the shipped database is an allowed one, with its source: %s" % [wrong.slice(0, 8)])
	check(sided >= 200 and raced >= 400 and grouped >= 5 and careful >= 10,
		"the shipped database says a side of %d mobs, a race of %d, a group of %d and do-not-anger of %d, of %d" % [sided, raced, grouped, careful, db.imported.size()])
	print("  the shipped database: side %d, race %d, aggro group %d, do not anger %d, of %d mobs; %d groups" % [sided, raced, grouped, careful, db.imported.size(), db.aggro_groups.size()])
	db.queue_free()
	await process_frame
