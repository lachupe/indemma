# tier: fast
extends "res://tests/test_support.gd"

# Place actions (TODO 8.13 step 6, docs/current/session-and-protocol.md, "Place actions and doors"), synthetic. First the data and
# its evaluation alone (PlaceActions over ActionFacts made by hand), then a HUD alone under the root, as
# tests/door_row_smoke.gd builds it: the door row's lit button and the smart panel's row 11.
#
#   - `requires` is three-valued: a spell, a skill, an item, mana, a position, each yes, no or not known;
#   - the two worked examples as shipped: the Unqalome ice doors by their server ids ("Melt the ice", burning hands
#     with the exact command the user typed, fireball where only fireball is known, both listed where both are; not
#     offered without the spell or the mana; gone once the door is molten or open), and the rock on a blocked door
#     (at hand: `use rock exit east`; in a container: "Get rock", `get rock backpack`; absent: nothing);
#   - the user's layer: an entry added there is picked up, replaces the shipped one of its id, or takes it away;
#     several commands in one entry are refused; a door's name with nothing saying how it is known is dropped;
#   - on the HUD: the door row shows the offer lit, MUME's refusal of an Open makes the door iced with no MMapper
#     package, the strip's first cell is the place action, never while somebody is on the character;
#   - one press sends one command, and nothing is sent without a press.
#
#   ./run.sh --headless --script tests/place_actions_smoke.gd

const DoorStateScript = preload("res://src/runtime/features/door_state.gd")
const CharItemsScript = preload("res://src/runtime/session/char_items.gd")
const BACKROOM: String = "5988992"
const ICE_MOUND: String = "9049025"
var USER_FILE: String = test_path("place_actions_test.json")
const ICE_LINE: String = "The ice layer is too thick and prevents you from reaching it."
const BLOCKED_LINE: String = "That's impossible, I'm afraid."
const MAGE: Array = [{"name": "burning hands", "knowledge": "Good", "mana": 15}, {"name": "fireball", "knowledge": "Fair", "mana": 40}]
const ROCK: Dictionary = {"name": "a twisted rock fragment"}

var failed: bool = false
var sent: Array[String] = []
var playing: bool = true
var clock_now: float = 1000.0
var room: String = "100"
var local: String = "100"
var exits: Dictionary = {}
var door_maps: Dictionary[String, MapCatalogue] = {}

var hud: Hud
var console: ConsolePanel
var vitals: CharVitals
var modes: CharModes
var sheet: CharSheet
var chars: RoomChars
var group: GroupState
var feed: CombatFeed
var director: CombatDirector
var model: ActionModel
var doors: DoorStateScript
var skills: KnownSkills
var items: CharItemsScript
var row: DoorRow
var panel: SmartPanel
var strip: QuickStrip

func _initialize() -> void:
	call_deferred("run")

func record(text: String) -> bool:
	sent.append(text)
	return true

func run() -> void:
	root.size = Vector2i(1600, 900)
	the_requires()
	the_ice_doors()
	the_rock()
	the_users_layer()
	build()
	await settle(3)
	say(Protocol.CHAR_STATUS_VARS, {"name": "Tester", "level": 30})
	say(Protocol.CHAR_VITALS, {"hp": 80, "maxhp": 100, "mp": 80, "maxmp": 100, "mana": 60, "maxmana": 100, "mood": "normal",
		"position": "standing", "opponent": null, "ride": false})
	await settle(2)
	on_the_row()
	on_the_panel()
	the_rock_on_the_row()
	hud.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(USER_FILE))
	await settle(3)
	if failed:
		end_test(1)
		return
	print("PASS: place actions: requires three-valued, the Unqalome ice doors (burning hands, fireball, the exact commands, gone when molten or open), the rock at hand, in a container and absent, the user's layer, the door row's lit button, the panel's row 11 and never the first cell while pinned, one command a press")
	end_test(0)

# -- The data and its evaluation alone ----------------------------------------------------------------------------

func facts_of(parts: Dictionary) -> ActionFacts:
	var facts: ActionFacts = ActionFacts.from({"vitals": parts.get("vitals", {"position": "standing", "mana": 60, "opponent": null})})
	if parts.has("skills"):
		var table := KnownSkills.new()
		table.receive(Protocol.MMAPPER_CHAR_SKILLS, {"rows": parts["skills"], "complete": bool(parts.get("whole", true))})
		facts.take_skills(table)
		table.free()
	if parts.has("inventory") or parts.has("containers"):
		facts.take_items(parts.get("inventory", []) as Array, parts.get("worn", []) as Array, parts.get("containers", {}) as Dictionary,
			bool(parts.get("listed", true)))
	facts.room_keys = PackedStringArray(parts.get("room_keys", []) as Array)
	facts.take_doors(parts.get("doors", []) as Array)
	return facts

func the_requires() -> void:
	var nothing: ActionFacts = facts_of({"vitals": {}})
	var mage: ActionFacts = facts_of({"skills": MAGE})
	var cut: ActionFacts = facts_of({"skills": [{"name": "bash", "knowledge": "Fair"}], "whole": false})
	check(nothing.meets({"spell": "burning hands"}) == ActionFacts.UNSAID and mage.meets({"spell": "burning hands"}) == ActionFacts.YES
		and mage.meets({"skill": "bash"}) == ActionFacts.NO and cut.meets({"skill": "pick"}) == ActionFacts.UNSAID
		and cut.meets({"skill": "bash"}) == ActionFacts.YES and mage.meets({"spell": ["armour", "fireball"]}) == ActionFacts.YES,
		"a spell or a skill: yes in the table, no out of a whole one, not known with no table or one the pager cut")
	check(mage.meets({"mana": 30}) == ActionFacts.YES and mage.meets({"mana": 90}) == ActionFacts.NO and nothing.meets({"mana": 30}) == ActionFacts.UNSAID
		and mage.meets({"mana": "spell"}, "fireball") == ActionFacts.YES and mage.meets({"mana": "spell"}, "armour") == ActionFacts.UNSAID,
		"mana: against Char.Vitals, a spell's cost from the table; not known where either is missing")
	var carrying: ActionFacts = facts_of({"inventory": [ROCK]})
	var packed: ActionFacts = facts_of({"inventory": [{"name": "a leather backpack"}],
		"containers": {"backpack": {"keyword": "backpack", "where": "carried", "items": [ROCK]}, "chest": {"keyword": "chest", "where": "here", "items": [{"name": "a rock"}]}}})
	var empty: ActionFacts = facts_of({"inventory": [{"name": "a rocking horse"}]})
	check(carrying.meets({"item": "rock"}) == ActionFacts.YES and packed.meets({"item": "rock"}) == ActionFacts.NO
		and packed.meets({"item": "rock", "in": "container"}) == ActionFacts.YES and carrying.meets({"item": "rock", "in": "container"}) == ActionFacts.NO
		and empty.meets({"item": "rock"}) == ActionFacts.NO and nothing.meets({"item": "rock"}) == ActionFacts.UNSAID
		and packed.item_where("rock") == "backpack", "an item: at hand, in a carried container (not one in the room), absent, or not known before the inventory was listed")
	var resting: ActionFacts = facts_of({"vitals": {"position": "resting", "opponent": "an orc"}})
	check(mage.meets({"position": "standing"}) == ActionFacts.YES and resting.meets({"position": "standing"}) == ActionFacts.NO
		and nothing.meets({"position": "standing"}) == ActionFacts.UNSAID and mage.meets({"not": "fighting"}) == ActionFacts.YES
		and resting.meets({"not": "fighting"}) == ActionFacts.NO and nothing.meets({"class": "mage"}) == ActionFacts.UNSAID,
		"a position, a fact that must not hold, a class nobody named: each three-valued")
	var both: Dictionary = mage.requires([{"spell": "burning hands"}, {"mana": "spell"}, {"item": "rock"}])
	var lacks: Dictionary = facts_of({"skills": [{"name": "bash", "knowledge": "Fair"}]}).requires([{"spell": "burning hands"}, {"mana": "spell"}])
	check(int(both["answer"]) == ActionFacts.UNSAID and both["unknown"] == PackedStringArray(["rock"]) and str(both["spell"]) == "burning hands"
		and int(lacks["answer"]) == ActionFacts.NO and lacks["lacking"] == PackedStringArray(["burning hands"]),
		"a list: no where one is a no, not known where one is not known, and it says which: %s %s" % [both, lacks])

func backroom(state: String, known: Array, mana: float = 60.0) -> ActionFacts:
	return facts_of({"vitals": {"position": "standing", "mana": mana, "opponent": null}, "skills": known, "room_keys": ["mume:" + BACKROOM, "60227"],
		"doors": [{"dir": "west", "name": "", "state": state}]})

func the_ice_doors() -> void:
	var places := PlaceActions.new()
	places.load_all(PlaceActions.SHIPPED, "user://no_such_file.json")
	check(places.problems.is_empty() and places.entries.size() >= 3 and not places.entry_of("unqalome.backroom.ice").is_empty(),
		"the shipped file loads clean: %d entries %s" % [places.entries.size(), places.problems])
	for entry: Dictionary in places.entries:
		var where: Dictionary = entry["where"]
		check(not where.has("door") or str(where.get("door_from", "")) in PlaceActions.NAME_SOURCES, "%s: a door's name says how it is known" % entry["id"])
		check(not (entry.get("source", []) as Array).is_empty() and entry.has("added"), "%s has its source and who added it" % entry["id"])
	var iced: Array[Dictionary] = places.offers(backroom("iced", MAGE), "west")
	check(iced.size() == 1 and str(iced[0]["label"]) == "Melt the ice" and str(iced[0]["command"]) == "cast 'burning hands' door"
		and bool(iced[0]["sure"]) and iced[0]["also"] == PackedStringArray(["cast 'fireball' door"]),
		"the Backroom, iced, both spells known and mana: Melt the ice, burning hands first, fireball listed: %s" % [iced])
	var fire: Array[Dictionary] = places.offers(backroom("iced", [MAGE[1]]), "west")
	check(fire.size() == 1 and str(fire[0]["command"]) == "cast 'fireball' door" and bool(fire[0]["sure"]) and (fire[0]["also"] as PackedStringArray).is_empty(),
		"only fireball known: fireball's command: %s" % [fire])
	check(places.offers(backroom("iced", [{"name": "bash", "knowledge": "Fair"}]), "west").is_empty(), "neither spell known: not offered")
	check(places.offers(backroom("iced", MAGE, 5.0), "west").is_empty(), "no mana for either: not offered")
	var thin: Array[Dictionary] = places.offers(backroom("iced", MAGE, 20.0), "west")
	check(thin.size() == 1 and str(thin[0]["command"]) == "cast 'burning hands' door" and (thin[0]["also"] as PackedStringArray).is_empty(),
		"mana for burning hands only: fireball is not listed")
	check(places.offers(backroom("molten", MAGE), "west").is_empty() and places.offers(backroom("open", MAGE), "west").is_empty(),
		"the ice molten, or the door open: gone")
	var shut: Array[Dictionary] = places.offers(backroom("closed", MAGE), "west")
	check(shut.size() == 1 and not bool(shut[0]["sure"]), "a door merely shut may be iced for all MUME said: offered, not lit")
	check(places.offers(backroom("locked", MAGE), "west").is_empty(), "a door known to be locked is not iced: not offered")
	var unknown: Array[Dictionary] = places.offers(facts_of({"room_keys": ["mume:" + BACKROOM], "doors": [{"dir": "west", "state": "iced"}]}), "west")
	check(unknown.size() == 1 and not bool(unknown[0]["sure"]) and not (unknown[0]["needs"] as PackedStringArray).is_empty(),
		"no `prac` table yet: offered with what is not known, not lit: %s" % [unknown[0]["needs"] if not unknown.is_empty() else []])
	# The other door, by its own room and its own name; and neither anywhere else.
	var mound: ActionFacts = facts_of({"skills": MAGE, "room_keys": ["mume:" + ICE_MOUND], "doors": [{"dir": "down", "state": "iced"}]})
	var down: Array[Dictionary] = places.offers(mound, "down")
	check(down.size() == 1 and str(down[0]["command"]) == "cast 'burning hands' stonedoor" and str(down[0]["dir"]) == "down",
		"the Ice Mound's door down is `stonedoor`, as the user typed it: %s" % [down])
	check(places.offers(facts_of({"skills": MAGE, "room_keys": ["mume:1"], "doors": [{"dir": "west", "state": "iced"}]}), "west").is_empty(),
		"another room's iced door has no such action")
	# The room's own entry is about its own exit, whichever door the row is on.
	var two: ActionFacts = facts_of({"skills": MAGE, "room_keys": ["mume:" + BACKROOM], "doors": [{"dir": "east", "state": "closed"}, {"dir": "west", "state": "iced"}]})
	check(str(places.offers(two, "east")[0]["dir"]) == "west", "a room's own entry names its exit itself")

func blocked(parts: Dictionary, name: String = "") -> ActionFacts:
	parts["doors"] = [{"dir": "east", "name": name, "state": "blocked"}]
	parts["room_keys"] = ["mume:777"]
	return facts_of(parts)

func the_rock() -> void:
	var places := PlaceActions.new()
	places.load_all(PlaceActions.SHIPPED, "user://no_such_file.json")
	var hand: Array[Dictionary] = places.offers(blocked({"inventory": [ROCK]}), "east")
	check(hand.size() == 1 and str(hand[0]["label"]) == "Use rock" and str(hand[0]["command"]) == "use rock exit east" and bool(hand[0]["sure"]),
		"a blocked door, the rock in the inventory: Use rock, `use rock exit east`: %s" % [hand])
	check(str(places.offers(blocked({"inventory": [ROCK]}, "gate"), "east")[0]["command"]) == "use rock gate east", "a named door by its name")
	var packed: Array[Dictionary] = places.offers(blocked({"inventory": [{"name": "a leather backpack"}],
		"containers": {"backpack": {"keyword": "backpack", "where": "carried", "items": [ROCK]}}}), "east")
	check(packed.size() == 1 and str(packed[0]["label"]) == "Get rock" and str(packed[0]["command"]) == "get rock backpack",
		"the rock in the backpack: the offer is Get rock, one command: %s" % [packed])
	check(places.offers(blocked({"inventory": [{"name": "a torch"}]}), "east").is_empty(), "no rock: not offered")
	check(places.offers(blocked({}), "east").is_empty(), "the inventory not listed yet: a general entry is not offered on a guess")
	var shut: ActionFacts = facts_of({"inventory": [ROCK], "room_keys": ["mume:777"], "doors": [{"dir": "east", "state": "closed"}]})
	check(places.offers(shut, "east").is_empty() and places.offers(shut, "east", {"east": "blocked"}).size() == 1,
		"a door merely shut is not known to be blocked; one MUME just called impossible is")
	check(places.offers(facts_of({"inventory": [ROCK], "room_keys": ["mume:777"]}), "").is_empty(), "no door, no rock action")

func the_users_layer() -> void:
	var file := FileAccess.open(USER_FILE, FileAccess.WRITE)
	file.store_string(JSON.stringify({"schema": 1, "actions": [
		{"id": "moria.icewall", "where": {"room": "mume:4242", "exit": "north", "door": "icewall"}, "label": "Break the wall",
			"command": "cast 'break door' $door $dir", "requires": [{"spell": "break door"}], "source": ["mine"], "added": {"by": "me", "on": "2026-10-01"}},
		{"id": "any.blocked-door.rock", "disabled": true},
		{"id": "unqalome.backroom.ice", "where": {"room": "mume:" + BACKROOM, "exit": "west"}, "label": "Burn it", "command": "cast 'burning hands' $door $dir",
			"requires": [{"spell": "burning hands"}], "when": [{"door": "iced"}]},
		{"id": "three", "where": {"any_room": true}, "label": "Rock", "commands": ["get rock backpack", "use rock $door", "get rock"]},
	]}))
	file.close()
	var places := PlaceActions.new()
	places.load_all(PlaceActions.SHIPPED, USER_FILE)
	var wall: ActionFacts = facts_of({"skills": [{"name": "break door", "knowledge": "Good", "mana": 50}], "room_keys": ["mume:4242"]})
	var found: Array[Dictionary] = places.offers(wall, "")
	check(found.size() == 1 and str(found[0]["command"]) == "cast 'break door' icewall north" and str(found[0]["layer"]) == "user",
		"an entry of the user's layer is picked up, its door's name his own word: %s" % [found])
	check(places.entry_of("any.blocked-door.rock").is_empty() and places.offers(blocked({"inventory": [ROCK]}), "east").is_empty(),
		"the user's layer takes a shipped entry away")
	var burnt: Array[Dictionary] = places.offers(backroom("iced", MAGE), "west")
	check(burnt.size() == 1 and str(burnt[0]["label"]) == "Burn it" and str(burnt[0]["command"]) == "cast 'burning hands' exit west"
		and str(places.entry_of("unqalome.backroom.ice")["verified"]) == "unverified", "and replaces one of the same id; without a source it is unverified")
	check(places.entry_of("three").is_empty() and "three: one press sends one command, not 3" in places.problems,
		"three commands in one entry are refused: %s" % [places.problems])
	var lone := PlaceActions.new()
	check(lone.add({"id": "x", "where": {"room": "mume:1", "exit": "east", "door": "secretpanel"}, "label": "X", "command": "open $door"}, "shipped")
		and not (lone.entry_of("x")["where"] as Dictionary).has("door") and lone.problems.size() == 1,
		"a shipped entry's door name with nothing saying how it is known is dropped: %s" % [lone.problems])

# -- On the HUD ---------------------------------------------------------------------------------------------------

func say(package: String, payload: Variant) -> void:
	for reader: Node in [vitals, modes, sheet, chars, group, feed, skills, items]:
		reader.call("receive", package, payload)
	doors.on_package(package, payload)
	tell()

func door_map() -> MapCatalogue:
	var key: String = JSON.stringify(exits)
	if not door_maps.has(key):
		var map := MapCatalogue.new()
		map.index_room({"room_id": "here", "server_id": "", "name": "Here", "map_position_enu": [0, 0, 0], "fields": {"terrain": ["FIELD"]},
			"exits": exits.duplicate(true)})
		BakedFixture.rooms(map)
		DiscoveryPolicy.of(map).enabled = true
		door_maps[key] = map
	return door_maps[key]

func map_doors() -> Array:
	var map: MapCatalogue = door_map()
	var found: Array = []
	for direction: String in MapDoorWord.offered_ways(map, "here", DiscoveryOptions.DOOR_NAMES_FOUND):
		var word: String = MapDoorWord.word(map, "here", direction, DiscoveryOptions.DOOR_NAMES_FOUND)
		found.append({"dir": direction, "name": "" if word == MapDoorWord.ANY_DOOR else word, "flags": []})
	return found

func tell() -> void:
	model.update(ActionFacts.gather(vitals, modes, chars, group, sheet.affects, {"room": local, "skills": skills,
		"doors": doors.doors_for(map_doors(), room), "room_keys": ["mume:" + room, local],
		"items": {"inventory": items.inventory, "equipment": items.equipment, "containers": items.containers, "known": items.inventory_known}}))
	look()

func first_words() -> String:
	return str(strip.shown[0].get("words", "")) if strip.visible else ""

func look() -> void:
	row.refresh()
	hud.target.refresh()
	panel.refresh()
	strip.refresh()
	row.refresh()

func enter(id: String, map_id: String, map_exits: Dictionary, info_exits: Dictionary) -> void:
	room = id
	local = map_id
	exits = map_exits
	say(Protocol.ROOM_INFO, {"id": int(id), "exits": info_exits})

func click(button: Button) -> Array[String]:
	sent.clear()
	button.pressed.emit()
	look()
	return sent.duplicate()

func build() -> void:
	hud = Hud.new()
	root.add_child(hud)
	console = ConsolePanel.new()
	hud.attach(console, [])
	vitals = CharVitals.new()
	modes = CharModes.new()
	sheet = CharSheet.new()
	chars = RoomChars.new()
	group = GroupState.new()
	feed = CombatFeed.new()
	director = CombatDirector.new()
	doors = DoorStateScript.new()
	skills = KnownSkills.new()
	items = CharItemsScript.new()
	for node: Node in [vitals, modes, sheet, chars, group, feed, director, doors, skills, items]:
		hud.add_child(node)
	director.feed = feed
	director.vitals = vitals
	director.chars = chars
	director.group = group
	var now: Callable = func() -> float: return clock_now
	chars.clock = now
	director.targets.pick_clock = now
	row = hud.doors
	panel = hud.smart
	strip = hud.strip
	hud.bind_bars(director.targets, vitals, sheet, modes, group, record, SessionGate.playing_when(func() -> bool: return playing))
	model = ActionModel.new()
	model.clock = now
	model.report_path = test_path("place_actions_reports.log")
	model.load_rules()
	hud.bind_actions(model, SessionGate.playing_when(func() -> bool: return playing))
	hud.notice().clock = now

func lit(button: Button) -> bool:
	return button.get_theme_stylebox("normal") == row._styles["lit"]

const WEST_DOOR: Dictionary = {"west": {"flags": ["DOOR", "SPECIAL"], "door_flags": [], "door_name": ""}}

func on_the_row() -> void:
	say(Protocol.MMAPPER_CHAR_SKILLS, {"rows": MAGE, "complete": true})
	enter(BACKROOM, "60227", WEST_DOOR, {"w": {"flags": ["closed"]}})
	var place: Button = row.place_buttons[0]
	check(not row.visible, "the door's actions wait for the player to open them")
	row.toggle_actions()
	check(row.visible and row.which.text == "west · exit" and place.visible and place.text == "Melt the ice ?" and not lit(place),
		"the Backroom, its door merely shut: the row has Melt the ice, dim with \"?\": \"%s\"" % place.text)
	check(first_words() != "Melt the ice", "and the panel does not offer what is not known to apply: \"%s\"" % first_words())
	check(sent.is_empty(), "nothing was sent by showing it")
	# MUME's refusal of the Open, as MMapper.Char.Refused, says the door is iced.
	check(click(row.buttons["open"]) == ["open exit west"], "Open is sent")
	model.refused_event({"action": "open", "dir": "w", "reason": "door-iced", "text": ICE_LINE})
	look()
	check(lit(place) and place.text == "Melt the ice" and row.which.text == "west · exit · iced",
		"MUME's \"%s\" is learnt: the door is iced, Melt the ice lit" % ICE_LINE)
	clock_now += 2.0
	check(click(place) == ["cast 'burning hands' door"] and KeyHints.hint_of(place).contains("cast 'fireball' door"),
		"its press sends the one command the user typed, and its hint lists fireball")
	clock_now += 40.0
	model.tick()
	# With MMapper.Room.Door: the state as MUME printed it.
	say(Protocol.MMAPPER_ROOM_DOOR, {"doors": [{"dir": "west", "state": "iced"}]})
	check(lit(place) and row.which.text == "west · exit · iced", "MMapper.Room.Door says iced: lit with no refusal needed")
	say(Protocol.MMAPPER_ROOM_DOOR, {"doors": [{"dir": "west", "state": "molten"}]})
	check(not place.visible and row.which.text == "west · exit · molten", "the ice molten: the action is gone")
	say(Protocol.MMAPPER_ROOM_DOOR, {"doors": [{"dir": "west", "state": "iced"}]})

func on_the_panel() -> void:
	check(first_words() == "Melt the ice" and str(strip.shown[0].get("why", "")) == "cast 'burning hands' door",
		"the panel's row 11: the first cell is the place action, with its command: \"%s\" / \"%s\"" % [first_words(), strip.shown[0].get("why", "")])
	clock_now += 10.0
	var went: Array[String] = click(strip.cells[0])
	check(went == ["cast 'burning hands' door"] and panel.sends == 1, "a click on it sends the one command, through the door row's own press: %s" % [went])
	clock_now += 10.0
	look()
	# Somebody on the character: never the first cell, only an alternative.
	say(Protocol.ROOM_CHARS_SET, [{"id": 7, "name": "an orc", "type": "npc", "fighting": "you"}])
	say(Protocol.CHAR_VITALS, {"hp": 80, "maxhp": 100, "mp": 80, "maxmp": 100, "mana": 60, "maxmana": 100, "position": "fighting", "opponent": "an orc"})
	var alts: Array[String] = []
	for index: int in range(1, QuickStrip.CELLS):
		if strip.visible and strip.cells[index].visible:
			alts.append(str(strip.shown[index]["words"]))
	check(model.current_facts().pinned == ActionFacts.YES and first_words() != "Melt the ice" and "Melt the ice" in alts,
		"pinned, it is never the first cell, only an alternative: \"%s\" %s" % [first_words(), alts])
	check(lit(row.place_buttons[0]), "the row still shows it lit")
	say(Protocol.ROOM_CHARS_SET, [])
	say(Protocol.CHAR_VITALS, {"hp": 80, "maxhp": 100, "mp": 80, "maxmp": 100, "mana": 60, "maxmana": 100, "position": "standing", "opponent": null})
	# Out of mana: no offer anywhere.
	say(Protocol.CHAR_VITALS, {"hp": 80, "maxhp": 100, "mp": 80, "maxmp": 100, "mana": 5, "maxmana": 100, "position": "standing", "opponent": null})
	check(not row.place_buttons[0].visible and first_words() != "Melt the ice", "out of mana: not offered")
	say(Protocol.CHAR_VITALS, {"hp": 80, "maxhp": 100, "mp": 80, "maxmp": 100, "mana": 60, "maxmana": 100, "position": "standing", "opponent": null})

func the_rock_on_the_row() -> void:
	enter("777", "777", {"east": {"flags": ["DOOR"], "door_flags": [], "door_name": "gate"}}, {"e": {"name": "gate", "flags": ["closed"]}})
	say(Protocol.MMAPPER_CHAR_INVENTORY, {"items": [ROCK, {"name": "a leather backpack"}]})
	var place: Button = row.place_buttons[0]
	check(not place.visible, "a door merely shut: no rock offered")
	clock_now += 5.0
	click(row.buttons["open"])
	model.refused_event({"action": "open", "dir": "e", "reason": "door-blocked", "text": BLOCKED_LINE})
	look()
	check(place.visible and place.text == "Use rock" and lit(place) and row.which.text == "east · gate · blocked",
		"MUME's \"%s\" after an Open: the door is blocked, Use rock lit" % BLOCKED_LINE)
	clock_now += 2.0
	check(click(place) == ["use rock gate east"], "one press, one command: use rock gate east")
	# The rock in the backpack: the offer is to get it.
	say(Protocol.MMAPPER_CHAR_INVENTORY, {"items": [{"name": "a leather backpack"}]})
	say(Protocol.MMAPPER_CHAR_CONTAINER, {"keyword": "backpack", "where": "carried", "items": [ROCK]})
	check(place.visible and place.text == "Get rock", "the rock in the backpack: Get rock")
	clock_now += 2.0
	check(click(place) == ["get rock backpack"], "one press: get rock backpack")
	say(Protocol.MMAPPER_CHAR_CONTAINER, {"keyword": "backpack", "where": "carried", "items": []})
	check(not place.visible, "no rock anywhere: nothing offered")
	sent.clear()
	clock_now += 60.0
	model.tick()
	look()
	check(sent.is_empty(), "and nothing was sent but by the presses")
