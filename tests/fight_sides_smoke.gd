# tier: fast
extends "res://tests/test_support.gd"

# Which side somebody in the room is on (src/runtime/session/fight_sides.gd): the group, a follower and the own mount
# are ours; a player goes by MUME's word; a creature by the mob database's side (data/mobs/mobs.json, written by
# tools/mob_sides.py), and where that says nothing by the words of its name (data/ui/name_sides.json); unknown is
# nobody's. Then the shipped database: every side and race is an allowed one with its source. No map, no link.
#
#   ./run.sh --headless --script tests/fight_sides_smoke.gd

const OURS := FightSides.Whose.OURS
const ENEMYS := FightSides.Whose.ENEMYS
const NOBODYS := FightSides.Whose.NOBODYS

var ROOT: String = "user://fight_sides_smoke-%d" % OS.get_process_id()
var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	DirAccess.make_dir_recursive_absolute(ROOT)
	var path: String = ROOT.path_join("mobs.json")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify({"about": "test", "schema": 2, "sources": {},
		"mobs": {
			"fortress guard": {"names": ["A fortress guard"], "room": [], "sources": {"sides": {"side": "hand", "race": "name"}}, "side": "shadow", "race": "orc"},
			"bree guard": {"names": ["A Bree guard"], "room": [], "sources": {}, "side": "free", "race": "man"},
			"snaga": {"names": ["A snaga"], "room": [], "sources": {}, "side": "shadow", "race": "orc"},
			"grey wolf": {"names": ["A grey wolf"], "room": [], "sources": {}, "side": "neutral", "race": "wolf"},
			"tame orc": {"names": ["A tame orc"], "room": [], "sources": {}, "side": "neutral", "race": "orc"},
			"smuggler": {"names": ["A smuggler"], "room": [], "sources": {}, "race": "man"},
			"odd one": {"names": ["An odd one"], "room": [], "sources": {}, "side": "sideways"}}}))
	file.close()
	var db := MobDatabase.new()
	db.persist = false
	root.add_child(db)
	check(db.load_file(path), "the database is read")
	check(db.side_of("fortress guard") == "shadow" and db.race_of("fortress guard") == "orc", "a mob's side and race load")
	check(db.side_of("smuggler") == "" and db.race_of("smuggler") == "man" and db.side_of("nobody at all") == "", "what the file does not say is unknown, not guessed")
	check(db.side_of("odd one") == "", "a side that is none of the three is no side")
	check(db.side_of(MobDatabase.key_of("A fortress guard")) == "shadow", "by the name Room.Chars gives, article and all")
	the_sides(db)
	the_company()
	own_parts(db, path)
	db.queue_free()
	await shipped()
	for name: String in DirAccess.get_files_at(ROOT):
		DirAccess.remove_absolute(ROOT.path_join(name))
	DirAccess.remove_absolute(ROOT)
	if not failed:
		print("PASS: everybody in the room is ours, the enemy's or nobody's: company first, then MUME's word of a player, the database's side, the words of a name")
	end_test(1 if failed else 0)

func the_sides(db: MobDatabase) -> void:
	var sides := FightSides.new()
	check(sides.load_rules(), "the shipped side words are read")
	sides.database = db
	var told: Array[int] = [0]
	sides.changed.connect(func() -> void: told[0] += 1)
	var chars := RoomChars.new()
	chars.apply_set([
		{"id": 10, "name": "A Bree guard", "type": "npc"}, {"id": 11, "name": "A fortress guard", "type": "npc"},
		{"id": 12, "name": "A snaga", "type": "npc"}, {"id": 13, "name": "A grey wolf", "type": "npc"},
		{"id": 14, "name": "A smuggler", "type": "npc"}, {"id": 15, "name": "An elven scout", "type": "npc"},
		{"id": 16, "name": "An orc-scout", "type": "npc"}, {"id": 17, "name": "A pedlar", "type": "npc"},
		{"id": 18, "name": "A tame orc", "type": "npc"},
		{"id": 20, "name": "Gandalf", "type": "ally"}, {"id": 21, "name": "Kazadoe", "type": "enemy"},
		{"id": 22, "name": "Wanderer", "type": "neutral"}, {"id": 23, "name": "*Stolb*"}])
	var wanted: Dictionary[String, Dictionary] = {
		"free": {10: OURS, 11: ENEMYS, 12: ENEMYS, 13: NOBODYS, 14: NOBODYS, 15: OURS, 16: ENEMYS, 17: NOBODYS, 18: NOBODYS},
		"shadow": {10: ENEMYS, 11: OURS, 12: OURS, 13: NOBODYS, 14: NOBODYS, 15: ENEMYS, 16: OURS, 17: NOBODYS, 18: NOBODYS},
		"": {10: NOBODYS, 11: NOBODYS, 12: NOBODYS, 13: NOBODYS, 14: NOBODYS, 15: NOBODYS, 16: NOBODYS, 17: NOBODYS, 18: NOBODYS}}
	for side: String in wanted:
		sides.set_side(side)
		for id: int in wanted[side]:
			check(sides.whose(chars, null, id) == wanted[side][id], "to a player of '%s', %s: %d" % [side, chars.occupants[id]["name"], sides.whose(chars, null, id)])
		check(sides.whose(chars, null, 20) == OURS and sides.whose(chars, null, 21) == ENEMYS and sides.whose(chars, null, 22) == NOBODYS
			and sides.whose(chars, null, 23) == ENEMYS, "a player by MUME's word, whatever side ('%s') is known: an ally, an enemy, a neutral, one MUME gave no type" % side)
	sides.set_side("")
	check(told[0] == 3, "a new side is told once: %d" % told[0])
	check(sides.whose(chars, null, 99) == NOBODYS and sides.whose(null, null, 10) == NOBODYS, "nobody in the room is nobody's")
	sides.set_side("free")
	check(sides.with_us(chars, null, 10) and sides.with_us(chars, null, 20) and not sides.with_us(chars, null, 12) and not sides.with_us(chars, null, 13),
		"one of our side is with us, the enemy's and nobody's are not")
	chars.apply_update({"id": 10, "fighting": "you"})
	check(not sides.with_us(chars, null, 10) and not sides.with_us(chars, null, 20, 20) and not sides.with_us(chars, null, 99),
		"nor is one fighting the player, the one the player fights, or one not here")
	chars.free()

func the_company() -> void:
	var sides := FightSides.new()
	sides.load_rules()
	sides.set_side("free")
	var group := GroupState.new()
	group.receive("Group.Set", [{"id": 1, "name": "Tester", "type": "you"}, {"id": 2, "name": "Stolb", "type": "ally"},
		{"id": 3, "name": "an orc", "type": "npc", "label": "one"}])
	var chars := RoomChars.new()
	chars.apply_set([{"id": 30, "name": "*Stolb*", "type": "enemy"}, {"id": 31, "name": "an orc", "type": "npc", "labels": ["one"]},
		{"id": 32, "name": "an orc-horse", "type": "npc", "riding": "you"}, {"id": 33, "name": "an orc scout", "type": "npc"}])
	for id: int in [30, 31, 32]:
		check(FightSides.in_company(chars, group, id) and sides.whose(chars, group, id) == OURS,
			"the group, a follower and the own mount are ours whatever their name or type: %s" % chars.occupants[id]["name"])
	check(not FightSides.in_company(chars, group, 33) and sides.whose(chars, group, 33) == ENEMYS, "another orc is not")
	chars.free()
	group.free()

func own_parts(db: MobDatabase, path: String) -> void:
	var before: String = FileAccess.get_file_as_string(path)
	db.local_path = ROOT.path_join("own.json")
	db.mobs["snaga"] = {"seen": {"names": ["A snaga"], "first_seen": "2026-10-01"}}
	db.touch("snaga")
	check(db.save_file() == OK, "the client's own parts are saved")
	var kept: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(db.local_path))
	check(FileAccess.get_file_as_string(path) == before and kept["mobs"]["snaga"]["sources"].has("seen") and not kept["mobs"]["snaga"].has("race"),
		"into its own file, the sides left in the shipped one")

func shipped() -> void:
	var db := MobDatabase.new()
	db.persist = false
	root.add_child(db)
	check(db.load_file(MobDatabase.DEFAULT_PATH), "the shipped database is read")
	var sided: int = 0
	var raced: int = 0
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
		var how: Variant = (entry.get("sources", {}) as Dictionary).get("sides", {})
		for field: String in MobDatabase.SIDE_FIELDS:
			if entry.has(field) and (not how is Dictionary or str((how as Dictionary).get(field, "")).is_empty()):
				wrong.append("%s: %s has no source" % [key, field])
	check(wrong.is_empty(), "every value in the shipped database is an allowed one, with its source: %s" % [wrong.slice(0, 8)])
	check(sided >= 200 and raced >= 400, "the shipped database says a side of %d mobs and a race of %d, of %d" % [sided, raced, db.imported.size()])
	db.queue_free()
	await process_frame
