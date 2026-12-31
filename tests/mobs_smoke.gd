# tier: fast
extends "res://tests/test_support.gd"

# The mob database: one file holding what players wrote down and what this client saw, each
# fact under the source that gave it. Checks what is recorded of the creatures MUME shows, how a
# creature that changes its name mid-fight is filed, that a creature's tags are the strings it
# shows up with, how a look's reply becomes a description, how a line the importer could not name
# is read as the creature seen with it, how a body chosen by hand reaches the figure, and that a
# save keeps what the importer wrote -- even an import made while the explorer was running.
#
#   ./run.sh --headless --script tests/mobs_smoke.gd

class CountedDatabase extends MobDatabase:
	var reads: int = 0

	func read(file: String) -> Dictionary:
		reads += 1
		return super.read(file)

	var reindexed: int = 0

	func reindex() -> void:
		reindexed += 1
		super.reindex()

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

## A file as tools/import_mobs.py writes it.
func imported_file(level: String = "20") -> Dictionary:
	return {
		"about": "written by the importer",
		"schema": 2,
		"ratings": {"GO": "good"},
		"sources": {"mobs.yml": {"read": "2026-09-23"}},
		"mobs": {
			"renegade uruk": {"names": ["A renegade uruk"], "room": ["A renegade uruk stands here, sneering."],
				"sources": {"mobs.yml": [{"keywords": ["uruk"], "level": level, "name_from": "trophy"}]}},
			"dark wraith": {"names": ["A dark wraith"], "room": [], "sources": {"wiki": [{"family": "Undead", "ob": "GO"}]}},
			"line:a willow sways gently here": {"names": [], "room": ["A willow sways gently here."],
				"sources": {"mobs.yml": [{"level": "5"}]}},
		},
	}

func write(path: String, data: Dictionary) -> void:
	var handle := FileAccess.open(path, FileAccess.WRITE)
	handle.store_string(JsonFile.text(data))
	handle.close()

func repeated_sightings() -> void:
	var db := MobDatabase.new()
	db.persist = false
	var data: Dictionary = imported_file()
	data["mobs"]["line:a willow sways gently here"]["sources"]["mobs.yml"][0]["description"] = "Long branches."
	db.take_in(data)
	var changes: Array[String] = []
	db.changed.connect(func(key: String) -> void: changes.append(key))
	db.room = "mume:123"
	var mob: Dictionary = {"name": "a willow", "type": "npc", "desc": "A willow sways gently here.", "labels": ["w"]}
	db.record_seen(7, mob)
	var original: Dictionary = db.seen_of("willow")
	var saved: Dictionary = db.own_entry("willow")
	check(db.described("willow") and not db.described("unknown") and not db.described("dark wraith"), "only the imported line has a description")
	db.record_seen(8, mob)
	db.record_update(8, mob, PackedStringArray(["labels"]))
	check(changes == ["willow"] and is_same(original, db.seen_of("willow")), "an unchanged sighting retains its record and emits nothing")
	db.room = "mume:124"
	db.record_seen(8, mob)
	mob["name"] = "a crooked willow"
	db.record_update(8, mob, PackedStringArray(["name"]))
	check(changes == ["willow", "willow", "willow"] and db.described("crooked willow"), "a room and alias change both notify and still resolve the imported line")
	check(original["rooms"] == ["mume:123"] and saved["sources"]["seen"][0]["names"] == ["a willow"], "earlier save data stays isolated")
	check(db.seen_of("willow")["rooms"] == ["mume:123", "mume:124"], "both sightings stay in order")
	db.record_examined("dark wraith", "look wraith", "wraith", "A shade.\nA dark wraith is in an excellent condition.")
	check(db.described("dark wraith"), "a local examination counts")
	var current: Dictionary = db.seen_of("willow")
	var copy := current.duplicate(true)
	var started: int = Time.get_ticks_usec()
	var matches: int = 0
	for iteration: int in 200:
		var encoded: String = JSON.stringify(current)
		JsonFile.parse_quiet(encoded)
		if JSON.stringify(copy) == encoded and JSON.stringify(copy) == encoded:
			matches += 1
	var encoded_us: int = Time.get_ticks_usec() - started
	started = Time.get_ticks_usec()
	for iteration: int in 200:
		if current == copy:
			matches += 1
	var compared_us: int = Time.get_ticks_usec() - started
	check(matches == 400, "serialized and direct comparisons agree on repeated sightings")
	print("200 sighting comparisons: JSON %d us, direct %d us" % [encoded_us, compared_us])
	db.free()

func shipped_models(path: String) -> void:
	var db := CountedDatabase.new()
	db.persist = false
	db.local_path = path + ".own"
	db.made_for = MadeFor.new()
	root.add_child(db)
	var base: Dictionary = imported_file()
	base["mobs"]["dark wraith"]["model"] = {"archetype": "troll"}
	write(path, base)
	check(db.load_file(path), "read the shipped model")
	var before: int = db.reads
	db.unassign("dark wraith")
	db.room = "mume:123"
	db.record_seen(7, {"name": "a dark wraith", "type": "npc"})
	db.record_seen(8, {"name": "a willow", "type": "npc"})
	check(db.reads == before and not db.own_entry("willow").has("model"), "changed sightings need no disk reads or spurious model clears")
	check(db.save_file() == OK and db.load_file(path), "reload a cleared shipped model")
	var cleared: Dictionary = db.own_entry("dark wraith")
	check(cleared.has("model") and cleared["model"] == null, "a local removal still overrides the shipped model")
	write(path, imported_file())
	check(db.load_file(path) and not db.own_entry("dark wraith").has("model"), "reload replaces the shipped model index")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(db.own_file()))
	db.free()

func save_takes_in_only_what_is_new() -> void:
	var path: String = "user://mobs_smoke_news_%d.json" % OS.get_process_id()
	write(path, imported_file())
	var ours := CountedDatabase.new()
	var theirs := CountedDatabase.new()
	for db: CountedDatabase in [ours, theirs]:
		db.persist = false
		db.local_path = path.replace("_news_", "_news_own_")
		check(db.load_file(path), "both clients read the database")
	theirs.record_seen(1, {"id": 1, "name": "a small fox", "type": "npc"})
	theirs.record_update(1, {"id": 1, "name": "an angry fox", "type": "npc"}, PackedStringArray(["name"]))
	check(theirs.save_file() == OK, "the second client saves what it met")
	ours.record_seen(2, {"id": 2, "name": "a magpie", "type": "npc"})
	var before: int = ours.reindexed
	check(ours.save_file() == OK, "and this one what it met")
	check(ours.reindexed == before, "a finished save does not work out every name again: %d times" % (ours.reindexed - before))
	check(ours.primary("angry fox") == "small fox" and ours.primary("magpie") == "magpie", "the second client's creature is found by both its names, and our own")
	var names: Array[String] = ["small fox", "angry fox", "magpie"]
	for key: String in ours.imported:
		names.append(key)
		for shown: String in ours.imported[key]["names"]:
			names.append(MobDatabase.key_of(shown))
	var filed: Array = names.map(ours.primary)
	ours.reindex()
	check(filed == names.map(ours.primary), "and the names are those a full pass gives")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ours.own_file()))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	ours.free()
	theirs.free()

func splitting() -> void:
	var rows: Dictionary = JsonFile.read("res://tests/fixtures/examine_replies.json")
	check(Array(ThingWords.NEW + ThingWords.WELL + ThingWords.USED + ThingWords.WORN) == rows["wear"], "the wear words are the client's")
	for word: String in rows["wear"]:
		check(CreatureWords.unworn(["<held>   a mug (%s)" % word]) == ["<held>   a mug"], "a piece is filed without (%s)" % word)
	check(CreatureWords.unworn(["<held>   a lamp (glowing)"]) == ["<held>   a lamp (glowing)"], "another bracket stays")
	for row: Dictionary in rows["replies"]:
		var parts: Dictionary = CreatureWords.split(str(row["reply"]))
		check(parts["description"] == row["description"] and parts["condition"] == row["condition"] and parts["owner"] == row["owner"]
			and parts["equipment"] == row["equipment"], "%s splits: %s" % [row["label"], parts])
	for row: Dictionary in rows["owners"]:
		check(CreatureWords.names_owner(str(row["owner"]), PackedStringArray(row["names"]), row["another"]) == row["same"],
			"%s against %s is %s" % [row["owner"], row["names"], row["same"]])

func filing_and_updates() -> void:
	var path: String = "user://mobs_smoke_filing_%d.json" % OS.get_process_id()
	var own_path: String = "user://mobs_smoke_filing_own_%d.json" % OS.get_process_id()
	write(path, {"about": "shipped", "schema": 2, "mobs": {"innkeeper": {"names": ["An innkeeper"]}}})
	var db := MobDatabase.new()
	db.persist = false
	db.local_path = own_path
	db.made_for = MadeFor.new()
	check(db.load_file(path), "read the filing base")
	var chars := RoomChars.new()
	var told: Array = []
	db.learned.connect(func(key: String, entry: Dictionary) -> void: told.append([key, entry]))
	db.room = "mume:1"
	db.record_seen(1, {"name": "a man", "type": "npc", "desc": "A man stands here.", "flags": ["hidden"], "labels": ["m"]})
	db.save_file()
	db.room = "mume:2"
	db.record_seen(1, {"name": "a man", "type": "npc", "desc": "A man sits here.", "flags": ["opponent"], "labels": ["n"]})
	db.save_file()
	check(told.is_empty(), "a meeting, a new room, line, flag or label queues nothing: %s" % [told])
	check(db.seen_of("man")["rooms"] == ["mume:1", "mume:2"] and db.seen_of("man")["room"].size() == 2
		and not db.seen_of("man").has("flags") and not db.entry("man").has("flags"), "the local record grows, without flags")
	var innkeeper: String = "He keeps the inn.\nThe innkeeper is in an excellent condition.\nThe innkeeper is using:\n<worn on body>       a plain shirt"
	db.record_examined("man", "examine man", "man", innkeeper)
	db.save_file()
	check(not db.entry("man").has("description") and not db.entry("innkeeper").has("description") and told.is_empty()
		and db.looked_recently("man"), "another creature's reply is not filed under the asked one, and queues nothing")
	chars.occupants[2] = {"name": "the innkeeper", "type": "npc"}
	db.listen(chars)
	db.record_examined("man", "examine man", "man", innkeeper)
	db.record_examined("man", "examine man", "man", "The deepening gloom announces another sunset outside.")
	db.save_file()
	check(not db.entry("man").has("description") and db.entry("innkeeper").get("description") == "He keeps the inn."
		and not db.entry("innkeeper").get("keywords", []).has("man"), "it is filed under the creature it names, when that one is here")
	var sources: Dictionary = told[0][1]["sources"] if told.size() == 1 else {}
	check(told.size() == 1 and told[0][0] == "innkeeper" and sources.keys() == ["examined"]
		and sources["examined"][0]["description"] == "He keeps the inn." and not sources["examined"][0].has("looked_at")
		and sources["examined"][0]["equipment"] == ["<worn on body>       a plain shirt"],
		"the update holds the description alone and the equipment apart: %s" % [told])
	told.clear()
	var before: Dictionary = db.seen_of("innkeeper")
	var seen: Dictionary = before.duplicate(true)
	seen["keeper"] = {"provenance": "answered", "roles": {"mume:2": ["rent"]}}
	seen["rooms"] = ["mume:2"]
	db.store_seen("innkeeper", seen, before)
	db.save_file()
	check(told.size() == 1 and told[0][1]["sources"]["seen"] == [{"keeper": seen["keeper"]}], "a keeper is sent, alone of what was seen: %s" % [told])
	check(not FindsShare.outdated({"payload": {"store": "mobs", "key": "innkeeper", "entry": told[0][1] if told.size() == 1 else {}}}),
		"and an update of this shape goes out")
	check(FindsShare.outdated({"payload": {"store": "mobs", "key": "man", "entry": {"sources": {"seen": [{"rooms": ["mume:1"]}]}}}})
		and FindsShare.outdated({"payload": {"store": "mobs", "key": "man", "entry": {"sources": {"examined": [{"description": innkeeper}]}}}}),
		"one queued in the old shape does not")
	write(own_path, {"mobs": {
		"man": {"sources": {"examined": [{"description": innkeeper, "with": "examine man"}], "seen": [{"names": ["a man"], "flags": ["hidden"]}]}},
		"barman": {"sources": {"examined": [{"description": "He tends.\nA barman is in very bad shape.\nA barman is using:\n<held>   a mug"}]}},
		"cat": {"sources": {"examined": [{"description": "You are hungry."}]}},
		"dog": {"sources": {"examined": [{"description": "A dog.", "equipment": []}]}}}})
	check(db.load_file(path), "an own file of the old shape reads")
	check(not db.entry("man").has("description") and not db.entry("cat").has("description") and db.entry("dog")["description"] == "A dog."
		and db.entry("barman")["description"] == "He tends." and db.mobs["barman"]["examined"]["equipment"] == ["<held>   a mug"],
		"its descriptions are split by the same rule")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(own_path))
	db.free()
	chars.free()

func changing_details() -> void:
	var path: String = "user://mobs_smoke_details_%d.json" % OS.get_process_id()
	var own_path: String = "user://mobs_smoke_details_own_%d.json" % OS.get_process_id()
	write(path, {"about": "shipped", "schema": 2, "mobs": {"horse": {"names": ["A horse"]}, "man": {"sources": {"examined": [
		{"description": "Shipped text.", "equipment": [], "at": "2026-09-23", "with": "examine man"}]}}}})
	write(own_path, {"mobs": {
		"man": {"sources": {"examined": [{"description": "Half a reply", "looked_at": 5}]}},
		"old bear": {"sources": {"examined": [{"description": "A bear.\nThe old bear looks pretty hurt.", "equipment": []}]}}}})
	var db := MobDatabase.new()
	db.persist = false
	db.local_path = own_path
	db.made_for = MadeFor.new()
	check(db.load_file(path), "read the details base")
	check(db.entry("old bear").get("description") == "A bear.\nThe old bear looks pretty hurt.", "a record already split is not split again: %s" % [db.entry("old bear")])
	check(db.entry("man").get("description") == "Shipped text." and not db.own_entries.has("man"),
		"an unusable old examine goes whole and the shipped description shows: %s" % [db.entry("man")])
	var chars := RoomChars.new()
	db.listen(chars)
	var told: Array = []
	var lines: Array = []
	db.learned.connect(func(key: String, entry: Dictionary) -> void: told.append([key, entry]))
	db.noted.connect(func(text: String, _kind: String) -> void: lines.append(text))
	db.record_examined("man", "examine man", "man", "A man.\nA man is in good shape.")
	check(lines.size() == 1 and str(lines[0]).begins_with("Not filed:") and str(lines[0]).contains("A man is in good shape."),
		"a reply with no known condition line is logged: %s" % [lines])
	db.record_examined("docile horse", "examine horse", "horse", "A tame beast.\nA horse is in an excellent condition.")
	check(db.entry("docile horse").get("description") == "A tame beast.", "a renamed creature keeps the reply that calls it by its plain name")
	chars.occupants[3] = {"name": "a horse", "type": "npc"}
	db.record_examined("shy horse", "examine horse", "horse", "A wild beast.\nA horse is in an excellent condition.")
	check(not db.entry("shy horse").has("description") and db.entry("horse").get("description") == "A wild beast.",
		"and goes to that creature where one stands here")
	db.save_file()
	told.clear()
	var bare: String = "A cook at work.\nA cook is in an excellent condition."
	var dressed: String = bare + "\nA cook is using:\n<worn on body>       a white shirt (flawless)"
	db.record_examined("cook", "examine cook", "cook", bare)
	db.save_file()
	db.record_examined("cook", "examine cook", "cook", dressed)
	db.save_file()
	check(told.size() == 2 and told[1][1]["sources"]["examined"][0]["equipment"] == ["<worn on body>       a white shirt"],
		"the first equipment learned is sent with the description, without its wear: %s" % [told])
	told.clear()
	db.mobs["cook"]["examined"]["at"] = "2000-01-01"
	db.record_examined("cook", "examine 1.cook", "cook", "A cook at\nwork.\nA cook is in an excellent condition.\nA cook is using:\n<worn on body>       a red shirt (worn)")
	db.save_file()
	check(told.is_empty() and db.mobs["cook"]["examined"]["equipment"] == ["<worn on body>       a white shirt"]
		and db.entry("cook")["description"] == "A cook at work.",
		"other clothes, another day or other line breaks queue nothing and replace nothing: %s" % [told])
	db.room = "mume:9"
	for met: String in ["man", "cook"]:
		db.record_seen(9, {"name": "a " + met, "type": "npc", "desc": "A %s is here." % met, "flags": ["hidden"], "labels": ["folk"]})
		db.save_file()
		check(told.is_empty() and db.entry(met).get("rooms", []) == ["mume:9"],
			"meeting an examined %s in a new room is kept here and queues nothing: %s" % [met, told])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(own_path))
	db.free()
	chars.free()

func run() -> void:
	splitting()
	filing_and_updates()
	changing_details()
	repeated_sightings()
	save_takes_in_only_what_is_new()
	var path: String = "user://mobs_smoke_%d.json" % OS.get_process_id()
	shipped_models(path)
	write(path, imported_file())
	var link := OfflineLink.new()
	root.add_child(link)
	var chars := RoomChars.new()
	root.add_child(chars)
	chars.listen(link)
	var db := MobDatabase.new()
	db.persist = false
	db.made_for = MadeFor.new()
	root.add_child(db)
	check(db.load_file(path), "the database is read")
	db.listen(chars)
	db.room = "mume:123"

	check(MobDatabase.key_of("*Legolas*") == "legolas" and MobDatabase.key_of("The Gatekeeper.") == "gatekeeper"
		and MobDatabase.key_of("A  giant   rat") == "giant rat", "names reduce the way the importer reduces them")

	link.feed([["Room.Chars.Set", [
		{"id": 1, "name": "a renegade uruk", "type": "npc", "desc": "A renegade uruk stands here, sneering.",
			"labels": ["uruk"], "flags": ["aggressive"]},
		{"id": 2, "name": "*Gandalf*", "type": "ally"},
		{"id": 3, "name": "a magpie", "type": "npc"},
	]]])
	var uruk: Dictionary = db.entry("renegade uruk")
	check(bool(uruk.get("met", false)), "a creature met is marked so")
	check("A renegade uruk" in uruk["tags"] and "a renegade uruk" in uruk["tags"]
		and "A renegade uruk stands here, sneering." in uruk["tags"],
		"its tags are the strings it shows up with, written down and seen alike: %s" % str(uruk["tags"]))
	check(str(uruk["sources"]["mobs.yml"][0]["level"]) == "20", "what players wrote is in the same entry, under its source")
	check("uruk" in uruk["keywords"], "and so are the keywords they noted")
	check("uruk" in uruk.get("labels", []) and not uruk.has("flags"), "with MUME's own labels, and no passing flags")
	check(uruk.get("rooms", []) == ["mume:123"] and not str(uruk.get("first_seen", "")).is_empty(), "and where and since when it was met")
	check(db.entry("gandalf").is_empty(), "players are not filed")
	check(not bool(db.entry("dark wraith").get("met", true)) and db.entry("dark wraith")["sources"].has("wiki"),
		"a creature only written about is known, and known not to be met")

	# MUME relabels a creature mid-fight; it is the same creature under another description.
	link.feed([["Room.Chars.Update", {"id": 3, "name": "an angry magpie"}]])
	check(db.primary("angry magpie") == "magpie", "a rename is filed with the creature it renames")
	check("an angry magpie" in db.entry("angry magpie")["tags"], "and becomes one of its tags")

	# Meeting it again in the same room is nothing new, and writes nothing.
	var changes: Array[String] = []
	db.changed.connect(func(key: String) -> void: changes.append(key))
	link.feed([["Room.Chars.Set", [{"id": 5, "name": "a renegade uruk", "type": "npc",
		"desc": "A renegade uruk stands here, sneering."}]]])
	check(changes.is_empty(), "meeting the same creature in the same room again changes nothing: %s" % str(changes))
	db.room = "mume:124"
	link.feed([["Room.Chars.Set", [{"id": 6, "name": "a renegade uruk", "type": "npc"}]]])
	check(db.entry("renegade uruk")["rooms"] == ["mume:123", "mume:124"], "a new room is new")

	# What a typed command looks at.
	check(ExamineCapture.examine_target("look uruk") == {"word": "uruk", "index": 1}, "look <name>")
	check(ExamineCapture.examine_target("exa 2.orc") == {"word": "orc", "index": 2}, "examine with MUME's N. prefix")
	check(ExamineCapture.examine_target("l at uruk").get("word", "") == "uruk", "look at <name>")
	check(ExamineCapture.examine_target("look").is_empty() and ExamineCapture.examine_target("look north").is_empty(),
		"a look at the room or in a direction is not a look at anyone")
	check(ExamineCapture.examine_target("say look uruk").is_empty(), "nor is anything else that mentions looking")

	# A look at someone standing here is answered by everything up to MUME's next prompt. The word
	# is matched as a target's is (RoomChars.answers_to): the start of a name word, or only a whole one.
	var typed: String = "ur" if RoomChars.KEYWORD_PREFIXES else "uruk"
	if not RoomChars.KEYWORD_PREFIXES:
		db.command_sent("look ur")
		check(not db.examining(), "a part of a word finds nobody while MUME is taken to match whole words")
		# MUME answers every command with a prompt, and a look's reply begins after the prompts
		# of the commands sent before it (ExamineCapture).
		db.output_received("You do not see that here.\n* HP:Fine> ", "mud", true)
	db.command_sent("look " + typed)
	check(db.examining(), "a look at the uruk finds the creature")
	db.output_received("\u001b[1;37mA tall, scarred orc\u001b[0m with a notched blade.\r\n", "mud", false)
	db.output_received("A renegade uruk is in an excellent condition.\n* HP:Fine> ", "mud", true)
	uruk = db.entry("renegade uruk")
	check(str(uruk.get("description", "")) == "A tall, scarred orc with a notched blade.",
		"the reply, without colour, prompt or condition, is the description: %s" % str(uruk.get("description", "")))
	check(str(uruk["examined"]["with"]) == "look " + typed, "the command that showed it is kept")
	check(typed in uruk["keywords"] and not typed in uruk["tags"], "and the word it answered to is a keyword, not a tag")
	check(not db.examining(), "and the wait is over")
	db.command_sent("look gandalf")
	check(not db.examining(), "a look at a player is not recorded")
	db.output_received("Gandalf is here.\n* HP:Fine> ", "mud", true)
	db.command_sent("look dragon")
	check(not db.examining(), "nor a look at someone who is not here")
	db.output_received("You do not see that here.\n* HP:Fine> ", "mud", true)
	link.feed([["Room.Chars.Add", {"id": 7, "name": "a magpie", "type": "npc"}]])
	db.command_sent("look magpie")
	check(db.examining(), "a look at the magpie waits for its reply")
	db.output_received("MMapper says hello.\n", "mmapper", false)
	db.output_received("* HP:Fine> ", "mud", true)
	check(not db.entry("magpie").has("description"), "an empty reply records nothing, and MMapper's own words are no part of it")

	# A line the importer could not name is the creature seen showing up with it.
	link.feed([["Room.Chars.Add", {"id": 8, "name": "a willow", "type": "npc", "desc": "A willow sways gently here."}]])
	var willow: Dictionary = db.entry("willow")
	check(str(willow.get("sources", {}).get("mobs.yml", [{}])[0].get("level", "")) == "5",
		"what was written about its line is read as the willow's: %s" % str(willow))
	check("willow" in db.search("willow") and not "line:a willow sways gently here" in db.search("willow"),
		"and the search finds the willow once")
	check("dark wraith" in db.search("wraith"), "the search finds creatures known only from what was written")

	# A body chosen by hand reaches the figure in the room; Automatic gives it back.
	var occupants := RoomOccupants.new()
	root.add_child(occupants)
	occupants.database = db
	occupants.bind(chars)
	occupants.rebuild()
	var automatic: Dictionary = RoomOccupantsBodies.appearance_for(occupants, {"name": "a renegade uruk", "type": "npc"})
	check(str(automatic.get("archetype", "")) == "uruk" and not automatic.has("by_hand"), "by default the name decides")
	db.assign("renegade uruk", "troll")
	var chosen: Dictionary = RoomOccupantsBodies.appearance_for(occupants, {"name": "a renegade uruk", "type": "npc"})
	check(str(chosen.get("archetype", "")) == "troll" and bool(chosen.get("by_hand", false)), "a hand's choice wins")
	check(str(db.assignment("renegade uruk").get("by", "")) == "hand", "and says it was a hand's")
	# A body chosen for a line nobody could name reaches a mob seen with that line, whatever MUME calls it.
	db.assign("line:a willow sways gently here", "troll")
	var by_line: Dictionary = RoomOccupantsBodies.appearance_for(occupants,
		{"name": "a weeping willow", "type": "npc", "desc": "A willow sways gently here."})
	check(str(by_line.get("archetype", "")) == "troll" and bool(by_line.get("by_hand", false)),
		"a hand's choice for a room line reaches the mob seen with it: %s" % str(by_line))
	# Only the body is swapped: the figure keeps what the fight gave it.
	var before: EntityView = occupants.views[6]
	before.position = Vector3(3.0, 0.0, -4.0)
	before.marks.set_targeted(true)
	before.set_casting(true)
	before.set_pose("sitting")
	var old_body: Array[Node] = before.get_children().filter(func(child: Node) -> bool:
		return child != before.plate and child != before.marks.target_ring)
	RoomOccupantsBodies.refresh_appearance(occupants, "renegade uruk")
	var after: EntityView = occupants.views[6]
	check(after == before and after.position == Vector3(3.0, 0.0, -4.0), "the figure is drawn again where it stood")
	# The old body is freed, or back in the room's pool (RigPool), out from under the figure.
	check(old_body.all(func(child: Node) -> bool: return child.is_queued_for_deletion() or child.get_parent() != after),
		"with a new body")
	check(after.marks.target_ring != null and after.marks.target_ring.visible, "still wearing the target ring")
	check(after.casting and after._pose == "sit", "and still casting, sitting where it was")
	after.marks.set_chosen(true)
	RoomCorpses.show_as_thing(after, "a renegade uruk")
	check(not after.marks.target_ring.visible and not after.marks.chosen_ring.visible, "a corpse wears neither ring")
	check(RoomOccupantsBodies.appearance_for(occupants, {"name": "*Gandalf*", "type": "ally"}).get("by_hand", false) == false,
		"players are never given a creature's body")
	db.unassign("renegade uruk")
	check(str(RoomOccupantsBodies.appearance_for(occupants, {"name": "a renegade uruk", "type": "npc"}).get("archetype", "")) == "uruk",
		"and Automatic gives the decision back")
	db.assign("magpie", "", "res://assets/creatures/quaternius/animals-vol2/Eagle.fbx")

	# The importer runs again while the explorer is open. The client never writes the shipped file (FEAT.417, ADR 0175):
	# what it saw, examined and chose goes to its own file, only those parts of only those creatures.
	write(path, imported_file("21"))
	var shipped: String = FileAccess.get_file_as_string(path)
	var own_path: String = "user://mobs_smoke_own_%d.json" % OS.get_process_id()
	db.local_path = own_path
	check(db.save_file() == OK, "the database is written")
	check(FileAccess.get_file_as_string(path) == shipped, "the shipped file is left as the importer wrote it")
	var text: String = FileAccess.get_file_as_string(own_path)
	var saved: Dictionary = JSON.parse_string(text)
	var entry: Dictionary = saved["mobs"]["renegade uruk"]
	check(not entry.has("names") and not (entry["sources"] as Dictionary).has("mobs.yml"), "the own file holds none of the importer's parts")
	check(entry["sources"]["seen"][0]["names"] == ["a renegade uruk"], "what was seen is its own source")
	check(entry["sources"]["examined"][0]["description"] == uruk["description"], "and so is what examining showed")
	check(entry.get("model") == null, "a body given back to the catalogue is no model")
	check(str(saved["mobs"]["magpie"]["model"]["model"]) == "res://assets/creatures/quaternius/animals-vol2/Eagle.fbx",
		"a body chosen by hand is")
	check(not saved["mobs"].has("dark wraith"), "creatures this client never touched are not in it")
	check("\"schema\": 2" in text and not "2.0" in text, "whole numbers stay whole")
	check(text.begins_with("{\n \"about\""), "in the stores' layout: one space of indent, keys sorted")

	# Read back by another explorer, over the new import, everything is where it was.
	var copy := MobDatabase.new()
	copy.local_path = own_path
	check(copy.load_file(path), "the saved file reads")
	check(str(copy.entry("renegade uruk")["sources"]["mobs.yml"][0]["level"]) == "21", "the view follows the new import")
	check(copy.entry("renegade uruk").get("description", "") == uruk["description"], "with its descriptions")
	check(copy.primary("angry magpie") == "magpie", "its renames")
	check(copy.assignment("magpie").get("model", "") == "res://assets/creatures/quaternius/animals-vol2/Eagle.fbx", "and its choices")
	var again: String = FileAccess.get_file_as_string(own_path)
	check(copy.save_file() == OK and FileAccess.get_file_as_string(own_path) == again, "and writing it again changes nothing")
	copy.free()

	# An own file that cannot be read is not written over.
	var broken := FileAccess.open(own_path, FileAccess.WRITE)
	broken.store_string("{ not json")
	broken.close()
	check(db.save_file() != OK and FileAccess.get_file_as_string(own_path) == "{ not json", "a file that cannot be read is left alone")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(own_path))

	# MumeDB's gear (tools/merge_mumedb.py): each piece once, with the source that saw it, from every record.
	var geared := MobDatabase.new()
	geared.persist = false
	root.add_child(geared)
	geared.take_in({"mobs": {"dwarven captain": {"names": ["a dwarven captain", "the dwarven captain"], "room": [],
		"sources": {"mumedb": [
			{"level": "20", "gear": [{"slot": "wielded two-handed", "item": "a two-handed axe", "condition": "satisfactory",
				"key": "two-handed axe"}, {"slot": "worn as belt", "item": "a plain leather belt"}]},
			{"level": "18", "gear": [{"slot": "worn as belt", "item": "a plain leather belt"},
				{"slot": "wielded", "item": "a battle axe"}]}]}}}})
	var gear: Array[Dictionary] = geared.gear_of("dwarven captain")
	check(gear.size() == 3 and str(gear[0].get("key", "")) == "two-handed axe" and str(gear[0].get("source", "")) == "mumedb"
		and str(gear[2].get("item", "")) == "a battle axe", "a mob's gear is read from MumeDB, each piece once: %s" % str(gear))
	check(geared.gear_of("renegade uruk").is_empty(), "a mob nobody saw the gear of has none")
	geared.free()

	if failed:
		end_test(1)
		return
	print("mobs smoke OK")
	end_test(0)
