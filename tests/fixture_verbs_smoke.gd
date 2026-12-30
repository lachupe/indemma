# tier: fast
extends "res://tests/test_support.gd"

# FIX.349: a fixture of a room (a notice board, a fountain, a sarcophagus, a fireplace) is examined and used by its kind, never got: the verbs
# SubjectVerbs.thing() gives it, from the fixture data (data/items/fixtures.json, FixedObjects). Split out of thing_card_smoke.gd, which may not grow.
# FEAT.187: the help's verbs on things of the room (late ones last, a light lit where it lies); FEAT.189: a prop is tied to the
# fixture its evidence names, never by a kind's name, and what can be taken stays loot.
#
#   ./run.sh --headless --script tests/fixture_verbs_smoke.gd

const ContainerView = preload("res://src/runtime/features/container_view.gd")
const CharItemsScript = preload("res://src/runtime/session/char_items.gd")

var failed: bool = false

func run() -> void:
	check_verbs()
	check_without()
	check_late()
	check_ties()
	end_test(1 if failed else 0)

func read(verbs: Array[Dictionary]) -> PackedStringArray:
	return SubjectVerbs.read(verbs)

func check_verbs() -> void:
	# FIX.349: a fixture is examined and used by its kind, never got.
	var board: Array[Dictionary] = SubjectVerbs.thing("board", true, {"fixture": true, "verbs": ["board"]})
	check(read(board) == PackedStringArray(["Examine", "Read"]) and board[1]["command"] == "look board" and board[1]["kind"] == SubjectVerbs.SEND,
		"a notice board: Examine and Read (look board), no Get: %s" % [read(board)])
	var sign_verbs: Array[Dictionary] = SubjectVerbs.thing("sign", true, {"fixture": true, "verbs": ["read"]})
	check(read(sign_verbs) == PackedStringArray(["Examine", "Read"]) and sign_verbs[1]["command"] == "read sign",
		"a sign reads with read sign: %s" % [read(sign_verbs)])
	var mail_verbs: Array[Dictionary] = SubjectVerbs.thing("mailbox", true, {"fixture": true, "verbs": ["mail"]})
	check(read(mail_verbs) == PackedStringArray(["Examine", "Check mail"]) and mail_verbs[1]["command"] == "check",
		"a mailbox checks mail with check: %s" % [read(mail_verbs)])
	check(read(SubjectVerbs.thing("fountain", true, {"fixture": true, "verbs": ["drink"]})) == PackedStringArray(["Examine", "Drink"])
		and read(SubjectVerbs.thing("sarcophagus", true, {"fixture": true, "verbs": ["look_in", "open", "close"]})) == PackedStringArray(["Examine", "Look in", "Open", "Close"])
		and read(SubjectVerbs.thing("fireplace", true, {"fixture": true, "verbs": []})) == PackedStringArray(["Examine"]),
		"a fountain drinks, a sarcophagus opens, a fireplace is only examined")
	check(read(SubjectVerbs.thing("", true, {"fixture": true, "verbs": ["read"]}))[1] == "Read" and SubjectVerbs.thing("", true, {"fixture": true, "verbs": ["read"]})[1]["kind"] == SubjectVerbs.LINE,
		"a fixture with no sure word goes to the command line")
	var fixed := FixedObjects.new()
	for kind: String in ["a bulletin board", "a marble fountain", "a stone sarcophagus", "a weapon rack", "a water barrel"]:
		var said: Dictionary = fixed.kind_named(kind)
		check(not said.is_empty() and (not (said.get("verbs", []) as Array).is_empty() or said.get("container") == true), "the fixture data gives %s its verbs or makes it a container: %s" % [kind, str(said)])
	check_kinds(fixed)

## What stays is no entry of the room card, the ground list or the loot rows (FIX.349).
func check_without() -> void:
	var fixed := FixedObjects.new()
	var other := FixedObjects.new()
	check(is_same(fixed.kind_named("a bulletin board"), other.kind_named("a bulletin board")), "two readers share the parsed data files: they are not read again for each")
	var here: Array[Dictionary] = [{"line": "A large bulletin board, entitled \"Board of the Free Peoples\", is mounted here.", "name": "a large bulletin board"},
		{"line": "A short sword lies here.", "name": "a short sword"}, {"line": "There is some snow on the ground.", "name": null}]
	var kept: Array[Dictionary] = fixed.without(here)
	check(kept.size() == 1 and str(kept[0]["name"]) == "a short sword", "the ground and loot lists keep only what can be taken: %s" % [kept])
	check(not fixed.is_fixed({"line": "An aged silver flask lies forgotten by the well.", "name": "an aged silver flask"}),
		"a thing MMapper names as a known item is an item whatever its line reads like (the user: items read very differently on the ground)")
	# FIX.465: items.json (from mumedb) files fixtures as carried; a line of the curated list is fixed all the same.
	var well: Dictionary = {"line": "A circular stone well has been built here.", "name": "a stone well"}
	check(fixed.is_fixed(well) and fixed.without([well, {"line": "A large stone fireplace with a roaring fire warms the room.", "name": "a fireplace"}]).is_empty(),
		"a curated fixed line is never offered as loot, even where items.json lists its name")
	var sign: Dictionary = {"line": "A wooden direction sign is here.", "name": null}
	check(fixed.is_fixed(sign) and not fixed.is_inert(sign) and fixed.kind_named("a wooden direction sign").get("verbs", []) == ["read"],
		"a sign is fixed (no loot), stays on the room card and is read: signs come and go, so they are live lines, not baked")
	var card: Array[Dictionary] = fixed.without_inert(here)
	check(card.size() == 2 and str(card[0]["name"]) == "a large bulletin board" and str(card[1]["name"]) == "a short sword",
		"the room card keeps what can be acted on (a board is read) and drops the inert (snow): %s" % [card])
	check(fixed.is_inert({"line": "There is some snow on the ground.", "name": null}) and not fixed.is_inert({"line": "A marble fountain stands here.", "name": "a marble fountain"})
		and not fixed.is_inert({"line": "A wooden chest stands in the corner.", "name": "a wooden chest", "container": true}), "snow is inert, a fountain is not, a container is not fixed")

	var keeper: Dictionary = {"line": "One of the strong town gatekeepers is standing here.", "name": null}
	check(fixed.is_fixed(keeper) and fixed.without([keeper]).is_empty() and not fixed.is_inert(keeper),
		"a person MMapper did not match to Room.Chars is no loot, and stays on the room card")
	check(not fixed.is_fixed({"line": "A broken spear is lying here.", "name": null}) and not fixed.is_fixed({"line": "A shield is standing here.", "name": "a shield"}),
		"a thing that lies, or one MUME names as an object, is still loot")

## A container opens like a chest; a water source is drunk from and fills the drink containers carried (the user, 2026-11-03).
func check_kinds(fixed: FixedObjects) -> void:
	var sorter: ItemClassifier = SessionReaders.bare_classifier()
	var nothing: CharItemsScript = CharItemsScript.new()
	var carried: CharItemsScript = CharItemsScript.new()
	carried.classifier = sorter
	var rack: Array[Dictionary] = FixtureVerbs.verbs({"line": "A weapon rack stands against the wall.", "name": "a weapon rack"}, "rack", fixed.kind_named("a weapon rack"), nothing, sorter, true)
	check(read(rack).has("Open") and read(rack).has("Pick the lock") and read(rack).has("Get everything") and not read(rack).has("Get"), "a rack is a container: opened, locked, picked, emptied: %s" % [read(rack)])
	carried.on_inventory({"owner": "you", "items": [{"name": "a leather waterskin"}, {"name": "a short sword"}]})
	var well: Array[Dictionary] = FixtureVerbs.verbs({"line": "A well stands here.", "name": "a well"}, "well", fixed.kind_named("a well"), carried, sorter, true)
	check(read(well).has("Drink") and read(well).has("Fill waterskin") and not read(well).has("Fill sword"), "a well is drunk from and fills the waterskin, not the sword: %s" % [read(well)])
	check(read(FixtureVerbs.verbs({"line": "A well stands here.", "name": "a well"}, "well", fixed.kind_named("a well"), nothing, sorter, true)) == PackedStringArray(["Examine", "Drink"]), "with nothing to fill, a well is only examined and drunk from")
	var pour: Dictionary = {}
	for one: Dictionary in well:
		if one["id"] == &"fill":
			pour = one
	check(str(pour.get("command", "")) == "pour well waterskin", "filling is `pour <source> <container>`, as MUME's help says (not `fill`): %s" % [pour.get("command")])
	carried.on_inventory({"owner": "you", "items": [{"name": "a leather waterskin"}, {"name": "an old waterskin"}]})
	check(fills(carried, fixed, sorter) == ["pour well waterskin", "pour well 2.waterskin"], "two waterskins are two Fills, each for its own: %s" % [fills(carried, fixed, sorter)])
	carried.on_equipment({"owner": "you", "items": [{"name": "a water skin", "slot": "belt"}]})
	check(fills(carried, fixed, sorter) == ["pour well waterskin", "pour well 2.waterskin", "pour well equipment.skin"], "a skin on the belt is filled too: %s" % [fills(carried, fixed, sorter)])
	carried.on_equipment({"owner": "you", "items": []})
	carried.on_item({"action": "get", "item": "a short sword"})
	check(fills(carried, fixed, sorter).is_empty(), "what shares a word is not offered until the inventory was read again: %s" % [fills(carried, fixed, sorter)])
	var desk: Array[Dictionary] = FixtureVerbs.verbs({"line": "A heavy desk, made of solid oak, stands here.", "name": "a heavy desk"}, "desk", fixed.kind_named("a heavy desk"), nothing, sorter, true)
	check(read(desk).has("Look in") and read(desk).has("Get everything"), "a desk and a table are containers: what lies on them is looked at and taken (the user): %s" % [read(desk)])
	for word: String in ["a bronze lever", "a stone crank", "a plug"]:
		check(read(FixtureVerbs.verbs({"line": "x", "name": word}, "x", fixed.kind_named(word), nothing, sorter, true)).has("Pull") and read(FixtureVerbs.verbs({"line": "x", "name": word}, "x", fixed.kind_named(word), nothing, sorter, true)).has("Push"), "%s is pulled or pushed (the user: levers are very important)" % word)
	check(not fixed.is_fixed_name("a rusty pickaxe with a broken handle"), "a pickaxe with a broken handle is loot, not a lever")
	var altar: Array[Dictionary] = FixtureVerbs.verbs({"line": "An ancient black altar stands in the centre of the room.", "name": "an ancient black altar"}, "altar", fixed.kind_named("an ancient black altar"), nothing, sorter, true)
	check(read(altar) == PackedStringArray(["Examine", "Pray"]) and altar[1]["command"] == "pray altar", "an altar is prayed at (MUME's help, dark_oath.txt: pray altar; the dark races use it): %s" % [read(altar)])
	var lever: Array[Dictionary] = FixtureVerbs.verbs({"line": "A lever is set in the wall.", "name": "a lever"}, "lever", fixed.kind_named("a lever"), nothing, sorter, true)
	check(read(lever) == PackedStringArray(["Examine", "Pull", "Push"]) and lever[1]["command"] == "pull lever", "a lever is pulled or pushed (MUME's help: pull lever, push stone): %s" % [read(lever)])
	nothing.free()
	carried.free()

func fills(carried: CharItemsScript, fixed: FixedObjects, sorter: ItemClassifier) -> Array:
	return FixtureVerbs.verbs({"line": "A well stands here.", "name": "a well"}, "well", fixed.kind_named("a well"), carried, sorter, true).filter(
		func(verb: Dictionary) -> bool: return verb["id"] == &"fill").map(func(verb: Dictionary) -> String: return verb["command"])


## FEAT.187 (decided by Fable, 2026-11-12): what changes the world for good comes last and is marked so; a light on the ground is lit.
func check_late() -> void:
	var sorter: ItemClassifier = SessionReaders.bare_classifier()
	var corpse: Array[Dictionary] = SubjectVerbs.container({"line": "The corpse of an orc is lying here.", "keyword": "corpse"}, {}, "corpse", sorter)
	check(read(corpse).slice(-2) == PackedStringArray(["Drag", "Bury"]) and bool(corpse[-1].get("late", false)) and corpse[-2]["command"] == "drag corpse"
		and not read(corpse).has("Burn"), "a corpse is dragged and buried last, never burnt from a menu: %s" % [read(corpse)])
	var sack: Array[Dictionary] = SubjectVerbs.container({"line": "A sack lies here.", "keyword": "sack", "state": {"open": true}}, {}, "sack", sorter)
	check(read(sack)[-1] == "Empty" and sack[-1]["command"] == "empty sack" and bool(sack[-1]["late"]), "a sack is emptied on the ground, last: %s" % [read(sack)])
	check(read(SubjectVerbs.container({"line": "A sack lies here.", "keyword": "sack", "state": {"open": false}}, {}, "sack", sorter))[-1] == "(Empty)", "a closed sack is not emptied")
	check(not read(SubjectVerbs.container({"line": "A chest.", "keyword": "chest"}, {}, "chest", sorter)).has("Empty"), "a fixed chest is not emptied (empty.txt names movable ones)")
	var rows: Array = SubjectVerbs.rows(corpse)
	check(rows.size() == 2 and read(rows[1]) == PackedStringArray(["Drag", "Bury"]), "the card puts them on a row of their own")
	var looked: Dictionary = {"listingMode": "separate", "items": [{"name": "a sword", "text": "a sword"}, {"name": "a shield", "text": "a shield"},
		{"name": "a helmet", "text": "a helmet"}, {"name": "a ring", "text": "a ring"}, {"name": "a cloak", "text": "a cloak"}]}
	var menu: Array = ContainerView.menu_entries(sorter, {"line": "The corpse of an orc is lying here.", "keyword": "corpse"}, looked, "corpse")
	var gets: int = 0
	for entry: Array in menu:
		gets += 1 if str(entry[0]).begins_with("Get a") else 0
	check(gets == SubjectVerbs.MENU_GETS and str(menu[-3][0]) == "-" and str(menu[-1][0]) == "Bury", "the menu keeps to the first Gets and puts the late verbs after a line: %s" % [menu])
	check(read(SubjectVerbs.thing("lantern", true, {}, "light")) == PackedStringArray(["Examine", "Get", "Light", "Snuff"])
		and read(SubjectVerbs.thing("sword", true, {}, "weapon")) == PackedStringArray(["Examine", "Get"]), "a light source on the ground is lit and snuffed, a sword is not")

## FEAT.189: the tie is the prop's evidence (its contents line) and the fixture data; takable and inert things are not tied.
func check_ties() -> void:
	var fixed := FixedObjects.new()
	var well_line: String = "A deep well is here."
	var skeleton_line: String = "A skeleton lies in the dust."
	var props: Array[Node3D] = []
	for line: String in [skeleton_line, well_line, "There is some snow on the ground.", "A lone signpost stands by the road.", "A notice"]:
		var prop := Node3D.new()
		# Both forms the props rules write: the bake's fill ("contents: " and the line as saved), RoomProps' (the line as RoomWords has it).
		prop.set_meta("evidence", "contents: " + line if props.size() % 2 == 0 else RoomWords.normalize(line))
		props.append(prop)
	# A place reading quotes the line's first words, or words from within it (FIX.465: the Well in Fornost).
	props[4].set_meta("evidence", "reading: notice \"A large bulletin board, entitled\" (large bulletin board; mounted on the wall) [rr-7]")
	var inner := Node3D.new()
	inner.set_meta("evidence", "reading: well \"circular stone well\" (circular stone well; at the street's edge) [rr-7]")
	var only: Array[Node3D] = [inner]
	var none: Array[Node3D] = []
	check(FixtureTies.matching_prop(only, none, "A circular stone well has been built here.") == inner,
		"a reading quoting words from within the line ties it")
	inner.free()
	var objects: Array = [{"index": 0, "line": skeleton_line, "name": "a skeleton"}, {"index": 1, "line": well_line, "name": "a deep well"},
		{"index": 2, "line": "There is some snow on the ground.", "name": null}, {"index": 3, "line": "A bronze lever is set here.", "name": "a bronze lever"},
		{"index": 4, "line": "A large bulletin board, entitled \"Chronicles\", is mounted here.", "name": "a large bulletin board"}]
	var used: Array[Node3D] = []
	var tied: Array[Dictionary] = FixtureTies.tie(objects, props, used, fixed, "1")
	check(tied.size() == 2 and int(tied[0]["index"]) == 1 and tied[0]["node"] == props[1] and bool(tied[0]["fixture"]) and int(props[1].get_meta("container_index")) == 1
		and int(tied[1]["index"]) == 4 and tied[1]["node"] == props[4],
		"the well (its line) and the board (a reading's quote of it) are tied; the skeleton stays loot, the snow is inert, the lever has no prop: %s" % [tied])
	check(FixtureTies.tie(objects, props, used, fixed, "1").is_empty(), "a prop is tied once")
	var verbs: Array[Dictionary] = SubjectVerbs.thing("", true, {"fixture": true, "verbs": ["drink"]})
	var menu: Array = FixtureTies.menu_entries(objects[1], verbs, ContainerView.ID_ITEMS)
	check(str(menu[0][0]) == "-" and menu[2][1] == ContainerView.ID_ITEMS + 1 and not bool(menu[2][2]), "the menu has the card's verbs, as the card has them: %s" % [menu])
	for prop: Node3D in props:
		prop.free()
