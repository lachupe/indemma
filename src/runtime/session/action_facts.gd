class_name ActionFacts
extends RefCounted

# The facts the action rules are decided from (TODO 8.13, docs/current/session-and-protocol.md, "Action rules"): a plain typed
# bag, with nothing of the HUD, the world or the app in it. ActionModel reads it; a test fills one by hand; the
# app layer fills one with from() out of what CharVitals, CharModes, RoomChars, GroupState, FollowersState,
# CharAffects and the map say, each time one of them changes.
#
# Every yes-or-no fact has three values, as CharVitals.flag() has: YES, NO, and UNSAID while nobody has said. A
# rule holds only on what was said, so a fact left UNSAID never blocks anything. A word fact is "" while unsaid.
#
# The names are the vocabulary of data/ui/action_rules.json (its `facts`); tests/action_rules_smoke.gd checks that
# each of them is a member here. Facts about the target of one action (target_kind, known, item, ...) are not
# here: they go to ActionModel.state_of() as its `target`.
#
# gather() fills one from the session's own stores and about() says what is known of a figure of the room as an
# action's target (step 2, 2026-10-01): the one place both are put together, for the app (SessionController, on the
# stores' signals) and for the controls that ask about the figure picked. What they leave unsaid is listed there.

const YES: int = 1
const NO: int = 0
const UNSAID: int = -1

const DIRECTIONS: PackedStringArray = ["north", "east", "south", "west", "up", "down"]
## The one letter MMapper's packages name a side by (Map.Position `exits`, Char.Refused `dir`, Room.Door `dir`).
const LETTERS: Dictionary[String, String] = {"n": "north", "e": "east", "s": "south", "w": "west", "u": "up", "d": "down"}
## What an exit's flags say where the room behind it takes no mounts, and the body's room's `place` where it
## takes none itself.
const NORIDE: String = "noride"

## MUME's word for how the character stands (Char.Vitals `position`): standing, fighting, sitting, resting,
## sleeping, stunned, incapacitated, dying, dead.
var position: String = ""
## Char.Vitals `mood`, lower case: wimpy, prudent, normal, brave, aggressive, berserk.
var mood: String = ""
## Char.StatusVars `race`, lower case.
var race: String = ""

## In a fight: the character has an opponent.
var fighting: int = UNSAID
## Somebody fights the character (the buffer): it cannot walk away.
var pinned: int = UNSAID
var bashed: int = UNSAID
## Asleep by a spell.
var slept: int = UNSAID
## A delayed command is running.
var waiting: int = UNSAID
var riding: int = UNSAID
## A mount follows the character.
var leading: int = UNSAID
## A mount the character may take is in the room.
var mount_here: int = UNSAID
var hidden: int = UNSAID
var sneaking: int = UNSAID
var climbing: int = UNSAID
var swimming: int = UNSAID
## A flee is scheduled ("You will attempt to flee!").
var fleeing: int = UNSAID
var silenced: int = UNSAID
## Out of moves.
var exhausted: int = UNSAID
var mount_exhausted: int = UNSAID
## The hit points are at or under the wimpy.
var at_wimpy: int = UNSAID
var in_group: int = UNSAID
var leader_here: int = UNSAID
## A member of the group, in the room, is fighting.
var ally_fighting: int = UNSAID
## A charmie or a summoned creature follows the character; and whether one is in the room.
var followers: int = UNSAID
var followers_here: int = UNSAID
## No light to see by.
var dark: int = UNSAID
## An orc or a troll in daylight.
var sun: int = UNSAID

## The body's room, lower case: indoors, city, water, underwater, fog, peaceful, no_flee.
var place: PackedStringArray = []
## Direction -> what is known of the exit that way and the room behind it (a PackedStringArray, lower case):
## noride, no_exit, door_closed, climb, swim, deep_water, ice, guarded, and a door's no_pick, no_bash, no_break,
## no_block.
var exits: Dictionary = {}

## The figures behind at_wimpy, exhausted and a spell's mana; -1 while unknown.
var hit_points: float = -1.0
var wimpy: float = -1.0
var mana: float = -1.0
var moves: float = -1.0

# What the smart panel's ranking reads beside the rules' facts (step 4; data/ui/smart_panel.json). No rule asks
# them, so they are not among names() and not in the signature: a refusal learnt does not end on them.
## Every pool MUME gave with its maximum is at RESTED_SHARE or more; and one of them is under TIRED_SHARE.
var rested: int = UNSAID
var tired: int = UNSAID
## An enemy player is in the room; and anybody in the room is in a fight (both only once Room.Chars listed anyone).
var enemy_here: int = UNSAID
var room_fight: int = UNSAID
## The room the body stands in, as the app names it ("" while unknown): an armed action ends when it changes.
var room: String = ""

const RESTED_SHARE: float = 0.9
const TIRED_SHARE: float = 0.5
const PANEL_FACTS: PackedStringArray = ["rested", "tired", "enemy_here", "room_fight", "room"]

# What the door row and a place action's `requires` read (step 6; docs/current/session-and-protocol.md, "Place actions and doors"). Not among names()
# either: the doors' states are in `exits` as door_<state>, which the rules and the signature do read.
## The skills and spells known, by name in lower case: {knowledge (MUME's word), mana (-1: not given)}. Said once a
## `prac` table came (MMapper.Char.Skills, KnownSkills); whole when the pager did not cut it.
var skills: Dictionary = {}
var skills_said: bool = false
var skills_whole: bool = false
## What is carried: {name, where}, `where` being "inventory", "worn", or the keyword of the container it lies in
## ("backpack"). Said once MUME listed the inventory.
var items: Array[Dictionary] = []
var items_said: bool = false
## The doors of the body's room the client may name, in the order of DIRECTIONS: {dir, name ("" where none is
## known: MUME's `exit` then), state (DoorState.STATES), named_by ("map", "mume", "typed")}. Never a hidden door
## the player has not named himself.
var doors: Array[Dictionary] = []
## The names the body's room goes by in the place actions' data: "mume:<server id>", and the map's own id.
var room_keys: PackedStringArray = []
## Char.StatusVars' level (-1: not said), and the class the player chose for the profile ("": none; MUME has no
## class of its own, docs/current/session-and-protocol.md, "Action rules").
var level: int = -1
var char_class: String = ""
const DOOR_FACTS: PackedStringArray = ["skills", "skills_said", "skills_whole", "items", "items_said", "doors",
	"room_keys", "level", "char_class"]

# Riding (step 3; the user, 2026-10-01: "only entering a noride room is a problem"): what Indemma's own map says of
# riding into the body's room and into the room behind each exit (the rooms' `ridable` field, RIDABLE, NOT_RIDABLE or
# none; MMapper no longer sends it, ADR 0169). Plain data; an exit whose room takes
# no mounts also carries `noride` among its flags (`exits`), which the rules and the signature read, and a room
# that takes none has `noride` in `place`.
## Whether the body's room may be ridden in: YES, NO, or UNSAID.
var ridable: int = UNSAID
## Direction -> whether the room that way may be ridden into (YES, NO, UNSAID); only the exits the map has.
var exit_ridable: Dictionary = {}
const RIDE_FACTS: PackedStringArray = ["ridable", "exit_ridable"]
## Where a carried thing is at hand: usable as it is.
const AT_HAND: PackedStringArray = ["inventory", "worn"]

## A yes-or-no value as a fact: a bool, or a number (non-zero is yes); anything else is UNSAID.
static func tri(said: Variant) -> int:
	if said is bool:
		return YES if said else NO
	if said is int or said is float:
		var number: float = float(said)
		return UNSAID if number < 0.0 else (YES if number != 0.0 else NO)
	return UNSAID

static func word(said: Variant) -> String:
	return (said as String).strip_edges().to_lower() if said is String else ""

## The direction a side's letter or word names ("e", "East" -> "east"); "" for anything else.
static func direction_word(said: Variant) -> String:
	var lower: String = word(said)
	return lower if lower in DIRECTIONS else str(LETTERS.get(lower, ""))

static func figure(said: Variant) -> float:
	return float(said) if said is int or said is float else -1.0

static func words(said: Variant) -> PackedStringArray:
	var found: PackedStringArray = []
	if said is PackedStringArray or said is Array:
		for one: Variant in said:
			var text: String = str(one).strip_edges().to_lower()
			if not text.is_empty() and not text in found:
				found.append(text)
	found.sort()
	return found

## The facts out of plain data, every part optional and every key of a part optional (left out: not said):
##
##   vitals     Char.Vitals as received (CharVitals.vitals): position, opponent, bashed, slept, waiting, ride, mood,
##              hp, mana, mp; and `wimpy`, the threshold in hit points (CharVitals.wimpy()), `race`
##   modes      Char.Vitals' mode keys (CharModes.values): ride, hidden, sneak, climb, swim, mood;
##              `mount_exhausted` as a yes or no
##   room       what Room.Chars says, counted by the caller: pinned (or attackers, a count), ally_fighting,
##              mount_here, leader_here
##   group      in_group (or members, a count), leader_here, ally_fighting
##   followers  MMapper.Char.Followers' entries (FollowersState.list()): kind, here, state
##   affects    the names of the effects on the character (an empty list says: none)
##   place      flags (the room's), exits (direction -> flags), dark, sun
static func from(parts: Dictionary) -> ActionFacts:
	var facts := ActionFacts.new()
	facts.take_vitals(parts.get("vitals", {}) as Dictionary)
	facts.take_modes(parts.get("modes", {}) as Dictionary)
	facts.take_room(parts.get("room", {}) as Dictionary)
	facts.take_group(parts.get("group", {}) as Dictionary)
	if parts.has("followers"):
		facts.take_followers(parts["followers"] as Array)
	if parts.has("affects"):
		facts.take_affects(words(parts["affects"]))
	facts.take_place(parts.get("place", {}) as Dictionary)
	return facts

## The facts out of the session's stores, any of them null for "nothing said". `extra` is what the layers above
## hand down as plain data: `dead` (the player's figure lies dead by the fight's own reading), `place` (take_place()'s
## part: the room's flags, its exits', dark, sun), `room` (the room the body stands in, any text that names it),
## `riding` (what the map says of riding in the body's room and the rooms round it: take_riding()'s {here, ways}).
##
## Filled: position, mood, race, fighting, bashed, slept, waiting, riding, at_wimpy, exhausted and the figures
## (Char.Vitals, Char.StatusVars, the wimpy); riding, hidden, sneaking, climbing, swimming (CharModes); pinned,
## ally_fighting, and mount_here only as a yes (Room.Chars with the group); in_group; leading, followers,
## followers_here (FollowersState, once it lists anyone); silenced (CharAffects, once it knows the effects).
## Left unsaid, so that their rules stay unverified or available: fleeing (the model's timed state says it),
## mount_exhausted, leader_here, dark, sun, place and the exits unless `extra` brings them, and mount_here as a no.
static func gather(vitals: CharVitals, modes: CharModes, chars: RoomChars, group: GroupState, affects: CharAffects,
		extra: Dictionary = {}) -> ActionFacts:
	var parts: Dictionary = {}
	if vitals != null and not vitals.vitals.is_empty():
		var said: Dictionary = vitals.vitals.duplicate()
		if vitals.wimpy() >= 0.0:
			said["wimpy"] = vitals.wimpy()
		said["race"] = vitals.status.get("race")
		if bool(extra.get("dead", false)):
			said["position"] = "dead"
		parts["vitals"] = said
	if modes != null:
		parts["modes"] = modes.values
	if chars != null and vitals != null and not vitals.vitals.is_empty():
		# Nobody listed at all says nothing of who is on the player: Room.Chars may not have arrived.
		var room: Dictionary = {"ally_fighting": false}
		if not chars.occupants.is_empty():
			room["attackers"] = 0
			room["enemy_here"] = false
			room["room_fight"] = false
		for id: int in chars.occupants:
			var mob: Dictionary = chars.occupants[id]
			if RoomChars.fights_you(mob):
				room["attackers"] = int(room["attackers"]) + 1
			if RoomChars.in_combat(mob):
				room["room_fight"] = true
			if RoomChars.is_player(mob) and RoomChars.kind(mob) == RoomChars.TYPE_ENEMY:
				room["enemy_here"] = true
			if group != null and RoomChars.in_combat(mob) and member_kind(group, mob) == "ally":
				room["ally_fighting"] = true
		if chars.own_mount() >= 0:
			room["mount_here"] = true
		parts["room"] = room
	if group != null:
		parts["group"] = {"members": group.members.size()}
		var entries: Array[Dictionary] = []
		if group.following != null:
			entries = group.following.list()
		if not entries.is_empty():
			parts["followers"] = entries
	if affects != null and affects.known:
		var names: PackedStringArray = []
		for entry: Dictionary in affects.list():
			names.append(str(entry["name"]))
		parts["affects"] = names
	if extra.get("place") is Dictionary:
		parts["place"] = extra["place"]
	var facts: ActionFacts = from(parts)
	facts.room = str(extra.get("room", ""))
	# Step 3: whether the room and the rooms round it take mounts, before the doors' flags are added to the exits'.
	if extra.get("riding") is Dictionary:
		var riding: Dictionary = extra["riding"]
		facts.take_riding(str(riding.get("here", "")), riding.get("ways", {}) if riding.get("ways") is Dictionary else {})
	# Step 6: what the door row and the place actions read. Each part is plain data or a store of this layer.
	if vitals != null:
		facts.level = vitals.level()
	facts.char_class = word(extra.get("class"))
	facts.room_keys = words_in_order(extra.get("room_keys"))
	if extra.get("skills") is KnownSkills:
		facts.take_skills(extra["skills"] as KnownSkills)
	if extra.get("items") is Dictionary:
		var carried: Dictionary = extra["items"]
		facts.take_items(carried.get("inventory", []) as Array, carried.get("equipment", []) as Array,
			carried.get("containers", {}) as Dictionary, bool(carried.get("known", false)))
	if extra.get("doors") is Array:
		facts.take_doors(extra["doors"] as Array)
	return facts

static func words_in_order(said: Variant) -> PackedStringArray:
	var found: PackedStringArray = []
	if said is PackedStringArray or said is Array:
		for one: Variant in said:
			if not str(one).is_empty():
				found.append(str(one))
	return found

## The `prac` table (KnownSkills).
func take_skills(known: KnownSkills) -> void:
	skills = known.rows.duplicate(true)
	skills_said = known.known
	skills_whole = known.whole

## What is carried, as CharItems keeps it: the inventory and the equipment as lists of {name}, the containers
## listed so far as key -> {keyword, items}; `known` once MUME listed the inventory.
func take_items(inventory: Array, equipment: Array, containers: Dictionary, known: bool) -> void:
	items = []
	items_said = known
	for item: Variant in inventory:
		if item is Dictionary:
			items.append({"name": str((item as Dictionary).get("name", "")).to_lower(), "where": "inventory"})
	for item: Variant in equipment:
		if item is Dictionary:
			items.append({"name": str((item as Dictionary).get("name", "")).to_lower(), "where": "worn"})
	for key: Variant in containers:
		var listing: Dictionary = containers[key] if containers[key] is Dictionary else {}
		var keyword: String = str(listing.get("keyword", "")).to_lower()
		# Only a container the character carries: one in the room has a place of its own ("room", "ground").
		if keyword.is_empty() or str(listing.get("where", "")).to_lower() in ["room", "ground", "here"]:
			continue
		for item: Variant in listing.get("items", []) as Array:
			if item is Dictionary:
				items.append({"name": str((item as Dictionary).get("name", "")).to_lower(), "where": keyword})

## The doors of the body's room ({dir, name, state, named_by}), kept in the order of DIRECTIONS; each door's state
## is also a flag of its exit, door_<state>, for the rules (`ahead`: door_closed, door_locked, door_iced, ...).
func take_doors(given: Array) -> void:
	doors = []
	for direction: String in DIRECTIONS:
		for one: Variant in given:
			if one is Dictionary and word((one as Dictionary).get("dir")) == direction:
				var door: Dictionary = {"dir": direction, "name": word((one as Dictionary).get("name")),
					"state": word((one as Dictionary).get("state")), "named_by": word((one as Dictionary).get("named_by"))}
				if str(door["state"]).is_empty():
					door["state"] = "unknown"
				doors.append(door)
				var flags: PackedStringArray = ahead(direction).duplicate()
				for extra_flag: Variant in (one as Dictionary).get("flags", []) as Array:
					if not word(str(extra_flag)) in flags:
						flags.append(word(str(extra_flag)))
				if str(door["state"]) != "unknown":
					flags.append("door_" + str(door["state"]))
				flags.sort()
				exits[direction] = flags
				break

## The door that way, or {}.
func door(direction: String) -> Dictionary:
	for one: Dictionary in doors:
		if str(one["dir"]) == direction:
			return one
	return {}

# -- `requires`: yes, no, or not known (docs/current/session-and-protocol.md, "Place actions and doors") ----------------------------------------------

## Whether the character knows the skill or spell (any of a list): YES, NO, or UNSAID while no `prac` table came
## or the pager cut it.
func knows(wanted: Variant) -> int:
	for one: String in ActionModel.one_or_many(wanted):
		if skills.has(one.strip_edges().to_lower()):
			return YES
	return NO if skills_said and skills_whole else UNSAID

## The first of the names the character knows, "" for none.
func known_of(wanted: Variant) -> String:
	for one: String in ActionModel.one_or_many(wanted):
		if skills.has(one.strip_edges().to_lower()):
			return one.strip_edges().to_lower()
	return ""

## Where a thing whose name has the word is carried: "inventory" or "worn" (at hand), a container's keyword, or
## "" for nowhere known.
func item_where(item: String) -> String:
	var wanted: String = item.strip_edges().to_lower()
	var inside: String = ""
	for one: Dictionary in items:
		if wanted in str(one["name"]).replace("-", " ").split(" ", false):
			if str(one["where"]) in AT_HAND:
				return str(one["where"])
			if inside.is_empty():
				inside = str(one["where"])
	return inside

## One typed entry of a `requires` list: YES, NO, or UNSAID. `spell` is the spell a {"mana": "spell"} is the cost of.
##   {"spell": name or [names]} / {"skill": ...}    in the `prac` table
##   {"item": word}                                 carried at hand (the inventory, or worn);
##   {"item": word, "in": "container"}              lying in a container whose listing is known
##   {"mana": N or "spell"} / {"moves": N}          Char.Vitals has at least that much
##   {"position": word or [words]}                  Char.Vitals `position`
##   {"not": fact} / {"fact": fact}                 a yes-or-no fact of this bag (fighting, riding, ...)
##   {"race": [..]} / {"level": N} / {"class": [..]}
func meets(entry: Dictionary, spell: String = "") -> int:
	if entry.has("spell") or entry.has("skill"):
		return knows(entry.get("spell", entry.get("skill")))
	if entry.has("item"):
		var at: String = item_where(str(entry["item"]))
		var in_pack: bool = str(entry.get("in", "hand")) == "container"
		if at.is_empty():
			return NO if items_said else UNSAID
		return YES if (at in AT_HAND) != in_pack else NO
	if entry.has("mana"):
		var cost: float = figure(entry["mana"])
		if entry["mana"] is String:
			cost = float((skills.get(spell, {}) as Dictionary).get("mana", -1.0))
		return UNSAID if cost < 0.0 or mana < 0.0 else (YES if mana >= cost else NO)
	if entry.has("moves"):
		return UNSAID if moves < 0.0 else (YES if moves >= figure(entry["moves"]) else NO)
	if entry.has("position"):
		return UNSAID if position.is_empty() else (YES if position in ActionModel.one_or_many(entry["position"]) else NO)
	if entry.has("not") or entry.has("fact"):
		var name: String = str(entry.get("not", entry.get("fact")))
		var said_flag: int = tri(get(name)) if name in names() else UNSAID
		if said_flag == UNSAID:
			return UNSAID
		return YES if (said_flag == YES) == entry.has("fact") else NO
	if entry.has("race"):
		return UNSAID if race.is_empty() else (YES if race in words(ActionModel.one_or_many(entry["race"])) else NO)
	if entry.has("level"):
		return UNSAID if level < 0 else (YES if level >= int(figure(entry["level"])) else NO)
	if entry.has("class"):
		return UNSAID if char_class.is_empty() else (YES if char_class in words(ActionModel.one_or_many(entry["class"])) else NO)
	return UNSAID

## A whole `requires` list: {answer (NO when any entry is a no; else UNSAID when any is not known; else YES),
## lacking (the entries that are a no, in words: "burning hands", "rock"), unknown (those not known), spell (the
## spell the list names that the character knows, else the first it names), container (the keyword of the
## container a {"item", "in": "container"} was found in)}.
func requires(entries: Array) -> Dictionary:
	var found: Dictionary = {"answer": YES, "spell": "", "container": ""}
	var lacking: PackedStringArray = []
	var unknown: PackedStringArray = []
	for one: Variant in entries:
		if one is Dictionary and (one as Dictionary).has("spell"):
			var named: PackedStringArray = ActionModel.one_or_many((one as Dictionary)["spell"])
			found["spell"] = known_of(named) if not known_of(named).is_empty() else (named[0].to_lower() if not named.is_empty() else "")
	for one: Variant in entries:
		if not one is Dictionary:
			continue
		var entry: Dictionary = one
		var said_now: int = meets(entry, str(found["spell"]))
		if entry.has("item") and said_now == YES and str(entry.get("in", "")) == "container":
			found["container"] = item_where(str(entry["item"]))
		if said_now == NO:
			lacking.append(entry_words(entry))
			found["answer"] = NO
		elif said_now == UNSAID:
			unknown.append(entry_words(entry))
			if int(found["answer"]) == YES:
				found["answer"] = UNSAID
	found["lacking"] = lacking
	found["unknown"] = unknown
	return found

## A `requires` entry in a few words, for "needs burning hands".
static func entry_words(entry: Dictionary) -> String:
	for key: String in ["spell", "skill", "item", "position", "race", "class"]:
		if entry.has(key):
			return " or ".join(ActionModel.one_or_many(entry[key]))
	for key: String in ["mana", "moves", "level", "not", "fact"]:
		if entry.has(key):
			return "%s%s" % ["not " if key == "not" else ("" if key == "fact" else key + " "), str(entry[key])]
	return "?"

## What a figure of the room is to the player's group: "ally" for a member who is a player, "follower" for a
## creature of it, "self" for the player's own entry, "" for nobody of the group.
static func member_kind(group: GroupState, mob: Dictionary) -> String:
	var wanted: String = RoomChars.bare_name(mob).to_lower()
	if group == null or wanted.is_empty():
		return ""
	for id: int in group.members:
		var member: Dictionary = group.members[id]
		if RoomChars.bare_name(member).to_lower() == wanted:
			if str(member.get("type", "")).to_lower() == "you":
				return "self"
			return "follower" if GroupState.is_npc(member) else "ally"
	return ""

## What is known of the figure `id` of the room as an action's target (ActionModel.state_of()'s `target`): `id`,
## `kind` (none for no figure; ally, follower, self by the group; mount for the player's own; player; creature),
## `fighting` (it is in a fight), and with `opponent` (the Room.Chars id of whoever the player fights, -1 for
## nobody, -2 for not known) `opponent` and `engaged`. `attacked` is only ever said as a yes (someone in the room
## fights it): Room.Chars may lag, and a rescue is not held back on its silence. `bashed`, `known`, `item` and the
## mana are left unsaid: the slots' list is a placeholder, not the character's.
##
## `friend` and `anger` (step 2b) say whether an attack on it is to be stopped, with `title`, its name for the
## words ("Friend: Gandalf"): FriendRules' verdict where `friends` is given, else only what the group says (a
## member, a follower, the player's own mount). Neither holds of one the player is already fighting.
static func about(chars: RoomChars, group: GroupState, id: int, opponent: int = -2, friends: FriendRules = null) -> Dictionary:
	if chars == null or id < 0 or not chars.occupants.has(id):
		return {"kind": "none"}
	var mob: Dictionary = chars.occupants[id]
	var kind: String = member_kind(group, mob)
	if kind.is_empty():
		kind = "mount" if chars.is_own_mount(id) else ("player" if RoomChars.is_player(mob) else "creature")
	var found: Dictionary = {"id": id, "kind": kind, "fighting": RoomChars.in_combat(mob), "title": RoomChars.title(mob)}
	var verdict: String = ""
	if friends != null:
		verdict = str(friends.verdict_of(chars, group, id, opponent)["verdict"])
	elif kind in ["ally", "follower", "mount", "self"] and not RoomChars.fights_you(mob) and id != opponent:
		verdict = FriendRules.FRIEND
	found["friend"] = verdict == FriendRules.FRIEND
	found["anger"] = verdict == FriendRules.ANGER
	if opponent >= -1:
		found["opponent"] = id == opponent
		found["engaged"] = id == opponent or RoomChars.fights_you(mob)
	var name: String = RoomChars.bare_name(mob).to_lower()
	for other: int in chars.occupants:
		var aim: Variant = chars.occupants[other].get("fighting")
		if other != id and (((aim is float or aim is int) and int(aim) == id) \
				or (aim is String and not name.is_empty() and RoomChars.bare_name({"name": aim}).to_lower() == name)):
			found["attacked"] = true
			break
	return found

func take_vitals(vitals: Dictionary) -> void:
	if vitals.is_empty():
		return
	position = word(vitals.get("position"))
	mood = word(vitals.get("mood"))
	race = word(vitals.get("race"))
	# Char.Vitals names the opponent or says null: a frame that carries the key has said.
	if vitals.has("opponent"):
		fighting = NO if word(vitals["opponent"]).is_empty() else YES
	elif position == "fighting":
		fighting = YES
	bashed = tri(vitals.get("bashed"))
	slept = tri(vitals.get("slept"))
	waiting = tri(vitals.get("waiting"))
	riding = tri(vitals.get("ride"))
	if riding == UNSAID:
		riding = tri(vitals.get("riding"))
	hit_points = figure(vitals.get("hp"))
	wimpy = figure(vitals.get("wimpy"))
	mana = figure(vitals.get("mana"))
	moves = figure(vitals.get("mp"))
	if hit_points >= 0.0 and wimpy >= 0.0:
		at_wimpy = YES if hit_points <= wimpy else NO
	if moves >= 0.0:
		exhausted = YES if moves <= 0.0 else NO
	# How full the pools are, of those MUME gave with a maximum: rested with every one nearly full, tired with one
	# under half.
	var least: float = INF
	for pool: Array in [["hp", "maxhp"], ["mana", "maxmana"], ["mp", "maxmp"]]:
		var most: float = figure(vitals.get(pool[1]))
		if figure(vitals.get(pool[0])) >= 0.0 and most > 0.0:
			least = minf(least, figure(vitals.get(pool[0])) / most)
	if least != INF:
		rested = YES if least >= RESTED_SHARE else NO
		tired = YES if least < TIRED_SHARE else NO

func take_modes(modes: Dictionary) -> void:
	for key: String in ["ride", "hidden", "sneak", "climb", "swim"]:
		if not modes.has(key):
			continue
		var said: int = mode_flag(modes[key])
		match key:
			"ride": riding = said
			"hidden": hidden = said
			# "s" is sneaking switched on but not possible just now: still the mode.
			"sneak": sneaking = said
			"climb": climbing = said
			"swim": swimming = said
	if modes.has("mood") and not word(modes["mood"]).is_empty():
		mood = word(modes["mood"])
	if modes.has("mount_exhausted"):
		mount_exhausted = tri(modes["mount_exhausted"])

## A mode key's value as CharModes reads it: null and "" are no, a letter or true is yes.
static func mode_flag(said: Variant) -> int:
	if said is String:
		return NO if (said as String).is_empty() else YES
	if said == null:
		return NO
	return tri(said)

func take_room(room: Dictionary) -> void:
	if room.has("pinned"):
		pinned = tri(room["pinned"])
	elif room.has("attackers"):
		pinned = YES if int(room["attackers"]) > 0 else NO
	if room.has("ally_fighting"):
		ally_fighting = tri(room["ally_fighting"])
	if room.has("mount_here"):
		mount_here = tri(room["mount_here"])
	if room.has("leader_here"):
		leader_here = tri(room["leader_here"])
	if room.has("enemy_here"):
		enemy_here = tri(room["enemy_here"])
	if room.has("room_fight"):
		room_fight = tri(room["room_fight"])

func take_group(group: Dictionary) -> void:
	if group.has("in_group"):
		in_group = tri(group["in_group"])
	elif group.has("members"):
		in_group = YES if int(group["members"]) > 1 else NO
	if group.has("leader_here"):
		leader_here = tri(group["leader_here"])
	if group.has("ally_fighting"):
		ally_fighting = tri(group["ally_fighting"])

## MMapper.Char.Followers' entries: a mount that follows is led; anything else that follows is a follower.
func take_followers(entries: Array) -> void:
	leading = NO
	followers = NO
	followers_here = NO
	for one: Variant in entries:
		if not one is Dictionary:
			continue
		var entry: Dictionary = one
		if word(entry.get("state", "following")) != "following":
			continue
		if word(entry.get("kind")) == "mount":
			leading = YES
			if tri(entry.get("here")) == YES:
				mount_here = YES
		else:
			followers = YES
			if tri(entry.get("here")) == YES:
				followers_here = YES

func take_affects(names: PackedStringArray) -> void:
	silenced = YES if "silence" in names or "silenced" in names else NO

func take_place(given: Dictionary) -> void:
	if given.has("flags"):
		place = words(given["flags"])
	if given.has("exits") and given["exits"] is Dictionary:
		exits = {}
		for direction: Variant in given["exits"]:
			exits[word(str(direction))] = words(given["exits"][direction])
	if given.has("dark"):
		dark = tri(given["dark"])
	if given.has("sun"):
		sun = tri(given["sun"])

## The map's word on riding (MapCatalogue's `ridable` field: "RIDABLE", "NOT_RIDABLE", "" for none) for the room the
## body stands in, `here`, and for the room behind each of its exits, `ways` (direction -> word). A room that takes no
## mounts puts `noride` in `place`; an exit into one puts it among that exit's flags.
func take_riding(here: String, ways: Dictionary) -> void:
	ridable = riding_word(here)
	if ridable == NO and not NORIDE in place:
		place.append(NORIDE)
		place.sort()
	exit_ridable = {}
	for key: Variant in ways:
		var direction: String = direction_word(str(key))
		if direction.is_empty():
			continue
		exit_ridable[direction] = riding_word(str(ways[key]))
		if int(exit_ridable[direction]) == NO and not NORIDE in ahead(direction):
			var flags: PackedStringArray = ahead(direction).duplicate()
			flags.append(NORIDE)
			flags.sort()
			exits[direction] = flags

## The map's `ridable` word as a fact: RIDABLE is YES, NOT_RIDABLE is NO, anything else UNSAID.
static func riding_word(said: String) -> int:
	match said:
		"RIDABLE":
			return YES
		"NOT_RIDABLE":
			return NO
	return UNSAID

## The flags of the exit that way and the room behind it; empty while nothing is known.
func ahead(direction: String) -> PackedStringArray:
	var found: Variant = exits.get(direction)
	return found as PackedStringArray if found is PackedStringArray else words(found)

## The names of the members a rule may ask for (the rules' `facts` that are not the target's, `ahead` aside).
static func names() -> PackedStringArray:
	return ["position", "mood", "race", "fighting", "pinned", "bashed", "slept", "waiting", "riding", "leading",
		"mount_here", "hidden", "sneaking", "climbing", "swimming", "fleeing", "silenced", "exhausted",
		"mount_exhausted", "at_wimpy", "in_group", "leader_here", "ally_fighting", "followers", "followers_here",
		"dark", "sun", "place"]

## Everything a rule can read, as one text: two bags with the same signature give the same answers. The figures
## are left out (at_wimpy and exhausted carry what the rules read of them), so a hit point lost changes nothing.
func signature() -> String:
	var parts: PackedStringArray = []
	for name: String in names():
		var value: Variant = get(name)
		parts.append("%s=%s" % [name, ",".join(value as PackedStringArray) if value is PackedStringArray else str(value)])
	var directions: Array = exits.keys()
	directions.sort()
	for direction: Variant in directions:
		parts.append("%s>%s" % [direction, ",".join(ahead(str(direction)))])
	return ";".join(parts)

## The facts that were said, for the report line: `fighting=yes pinned=no position=resting`.
func said() -> String:
	var parts: PackedStringArray = []
	for name: String in names():
		var value: Variant = get(name)
		if value is int:
			if int(value) != UNSAID:
				parts.append("%s=%s" % [name, "yes" if int(value) == YES else "no"])
		elif value is String:
			if not (value as String).is_empty():
				parts.append("%s=%s" % [name, value])
		elif value is PackedStringArray and not (value as PackedStringArray).is_empty():
			parts.append("%s=%s" % [name, ",".join(value as PackedStringArray)])
	return " ".join(parts)

func copy() -> ActionFacts:
	var made := ActionFacts.new()
	for name: String in names():
		made.set(name, get(name))
	made.place = place.duplicate()
	made.exits = exits.duplicate(true)
	made.hit_points = hit_points
	made.wimpy = wimpy
	made.mana = mana
	made.moves = moves
	for name: String in PANEL_FACTS:
		made.set(name, get(name))
	for name: String in DOOR_FACTS:
		made.set(name, get(name))
	made.ridable = ridable
	made.exit_ridable = exit_ridable.duplicate()
	made.skills = skills.duplicate(true)
	made.items = items.duplicate(true)
	made.doors = doors.duplicate(true)
	return made

func engaged() -> bool:
	return fighting == YES or pinned == YES
