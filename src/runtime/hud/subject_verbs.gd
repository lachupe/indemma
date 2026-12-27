class_name SubjectVerbs
extends RefCounted

# What can be asked of one subject of the room, as one list for the two places that show it: the thing card
# (ThingCard) and the right-click room menu (RoomMenu.add_figure_items(), the container's entries). Both take
# their entries from here, so that they cannot drift (the user, 2026-10-02: "Examine, ask / say / tell. I guess it
# should be about the same with right click on a figure."). docs/current/hud-and-input.md, "Room card, thing card and examine dialog".
#
# A verb is plain data:
#   id        which one it is (&"examine", &"follow", &"mark.friend", &"get_item")
#   text      the word on the button and in the menu
#   kind      SEND: a press sends `command` to MUME, once the action model allows it;
#             LINE: a press puts `command` on the command line, the caret after it, and sends nothing;
#             MARK: a press writes `mark` to the player's own list of friends and sends nothing;
#             and, of a keeper's (keeper(), docs/current/hud-and-input.md, "Room card, thing card and examine dialog"):
#             WINDOW: a press opens the window of the keeper's role `command` ("shopkeeper"), which asks as it
#             always did; REQUEST: a press asks MMapper for the trade `command` ("inn.offer", "inn.rent"), which
#             holds the conversation with MUME
#   command   what goes to MUME or onto the line ("examine 2.orc", "tell Gandalf ")
#   action    for a SEND, a WINDOW and a REQUEST, the name the action model is asked by (data/ui/action_rules.json)
#   enabled   whether a press does anything now
#   hint      what a press does, for the Alt hint
# and, by its kind: `offer` (a Follow or Protect offer of FollowersState.bond_offers(), taken through
# GroupFrames.do_offer()), `mark` (the word FriendRules.mark() takes, CLEAR for the entry that clears) or `item`
# (which thing of a looked-into container a Get is for). A keeper's verbs carry `role` (true).
#
# Nothing here sends, and nothing reads the session: whoever asks hands in what is known.


const SEND: StringName = &"send"
const LINE: StringName = &"line"
const MARK: StringName = &"mark"
const WINDOW: StringName = &"window"
const REQUEST: StringName = &"request"
## The keepers' roles (RoomSpots.ROLES), and for the two whose verb opens a window: the verb's id, its word, its
## hint and the name the action model is asked by (opening the window asks MUME for the list, or the table).
const INNKEEPER: String = "innkeeper"
const ROLE_WINDOWS: Dictionary[String, Array] = {
	"shopkeeper": [&"trade", "Trade", "opens the shop", &"list"],
	"guildmaster": [&"practise", "Practise", "opens the guild", &"practise"],
}
const RENT_HINT: String = "asks the price first: offer"
const RENT_NOW_HINT: String = "rents, and leaves the game: rent"
## The `mark` of the entry that takes a mark away (or, with none, overrules the rules' own verdict).
const CLEAR: String = "clear"
## What the hint of a verb that cannot name its subject says.
const NO_WORD: String = "no sure word for it"
const LINE_HINT: String = "types: %s"
const MARK_HINT: String = "your own list: nothing is sent"
## The containers' verbs, each with what it sends (the container's target in place of %s) and the name the action
## model is asked by.
const CONTAINER: Dictionary[StringName, Array] = {
	&"look_in": ["Look in", "look in %s", &"look"], &"examine": ["Examine", "examine %s", &"look"],
	&"open": ["Open", "open %s", &"open"], &"close": ["Close", "close %s", &"close"],
	&"unlock": ["Unlock", "unlock %s", &"unlock"], &"pick": ["Pick the lock", "pick %s", &"pick"],
	&"lock": ["Lock", "lock %s", &"lock"], &"get_all": ["Get everything", "get all %s", &"get"],
}
## A fixture's verbs by the item data's names (data/items/categories.json `verbs`): the word, what is sent, the action model's name.
const FIXTURE_VERBS: Dictionary[StringName, Array] = {
	&"pray": ["Pray", "pray %s", &"pray"], &"pull": ["Pull", "pull %s", &"pull"], &"push": ["Push", "push %s", &"push"],
	&"board": ["Read", "look %s", &"look"], &"mail": ["Check mail", "check", &"look"],
	&"read": ["Read", "read %s", &"look"], &"drink": ["Drink", "drink %s", &"drink"],
	&"look_in": ["Look in", "look in %s", &"look"], &"open": ["Open", "open %s", &"open"], &"close": ["Close", "close %s", &"close"],
}
## FEAT.187 (MUME's help, docs/references/mume-object-commands-audit.md; decided by Fable, 2026-11-12, user asleep): what
## changes the world for good comes last, `late` (after a line in the room menu, on a row of its own on the card): a
## corpse is dragged or buried (drag.txt, bury.txt; Burn, which destroys what it holds, and the race-bound verbs left out),
## a movable container emptied on the ground (empty.txt names sack, barrel, quiver, skin; EMPTIES adds their like: bag,
## cask, keg, pouch, backpack, basket; never a fixed chest, sarcophagus, rack or table, until tried live).
const LATE: Dictionary[StringName, Array] = {&"drag": ["Drag", "drag %s", &"drag"], &"bury": ["Bury", "bury %s", &"bury"],
	&"empty": ["Empty", "empty %s", &"empty"]}
const EMPTIES: Array[String] = ["sack", "bag", "barrel", "cask", "keg", "quiver", "skin", "waterskin", "pouch", "backpack", "basket"]
## A light source on the ground is lit and put out where it lies (light.txt); by the item's category, never its words.
const LIGHTS: Dictionary[StringName, Array] = {&"light": ["Light", "light %s", &"light"], &"snuff": ["Snuff", "snuff %s", &"snuff"]}
## The most Gets of a looked-into container's things the room menu lists; the card lists them all (Fable).
const MENU_GETS: int = 3
## A corpse's own verb, after Examine (FIX.29, the user, 2026-10-03: the corpse's menu and card had no Butcher). MUME
## says whether it can be done (no knife, already butchered): the action model knows the first.
const CORPSE: Dictionary[StringName, Array] = {&"butcher": ["Butcher", "butcher %s", &"butcher"]}
## Containers with nothing to open, unlock or pick: only Look in, Examine and Get everything are offered.
const NEVER_CLOSED: Array[String] = ["corpse", "remains", "skeleton", "rack", "peg", "bookshelf", "quiver",
	"cart", "basket"]
## The most a Get for one thing of a container says of it.
const ITEM_CHARS: int = 56

static func verb(id: StringName, text: String, kind: StringName, command: String, enabled: bool, hint: String = "",
		action: StringName = &"") -> Dictionary:
	return {"id": id, "text": text, "kind": kind, "command": command, "action": action, "enabled": enabled,
		"hint": hint if not hint.is_empty() else command}

## A keeper's verbs by his roles, which stand first on his card and in the menu on him (figure()'s `first`):
## Trade for a shopkeeper and Practise for a guildmaster, each opening the role's window; for an innkeeper one rent
## button in one place (FIX.241, the user 2026-10-17: "first rent makes a proposal, how much it will cost, then you
## can rename the button to rent now"): "Rent", which asks the inn's price (`inn.offer`), and once the price its press
## asked has come (`inn["armed"]`) the same button as "Rent now", which rents (`inn.rent`); off while the price or the
## renting is awaited (`inn["asking"]`, `inn["renting"]`). `why` is why nothing may be asked of a keeper now
## (TradeState.refusal()'s words: observing, a fight, a pass phrase being typed, an MMapper that does not trade),
## or "": with a reason every one of them is off.
static func keeper(roles: Array[String], inn: Dictionary = {}, why: String = "") -> Array[Dictionary]:
	var verbs: Array[Dictionary] = []
	var free: bool = why.is_empty()
	for role: String in ROLE_WINDOWS:
		if role in roles:
			var words: Array = ROLE_WINDOWS[role]
			verbs.append(verb(words[0], words[1], WINDOW, role, free, words[2], words[3]))
	if INNKEEPER in roles:
		var waiting: bool = bool(inn.get("asking", false)) or bool(inn.get("renting", false))
		if bool(inn.get("armed", false)) and bool(inn.get("priced", false)):
			verbs.append(verb(&"rent", "Rent now", REQUEST, "inn.rent", free and not waiting, RENT_NOW_HINT, &"rent"))
		else:
			verbs.append(verb(&"rent", "Rent", REQUEST, "inn.offer", free and not waiting, RENT_HINT, &"offer"))
	for one: Dictionary in verbs:
		one["role"] = true
	return verbs

## A mount's verbs (FEAT.58 decision 9, the user 2026-10-17: "mounts -> lead, ride"): Lead and Ride, by `target`, the
## word that addresses exactly it; off with no sure word or while only observing. They stand after a keeper's verbs
## (figure()'s `first`). Whether a creature is a mount is the mob database's (MobDatabase.is_mount()), never its name.
static func mount(target: String, driving: bool = true) -> Array[Dictionary]:
	var named: bool = driving and not target.is_empty()
	var hint: String = "" if not target.is_empty() else NO_WORD
	return [verb(&"lead", "Lead", SEND, "lead " + target, named, hint, &"lead"),
		verb(&"ride", "Ride", SEND, "ride " + target, named, hint, &"ride")]

static func abandon(driving: bool = true) -> Dictionary:
	return verb(&"abandon", "Abandon", SEND, "abandon", driving, "the mount stops following you", &"abandon")

static func track_target(target: String) -> String:
	var word: String = target.strip_edges()
	if word.is_empty():
		return ""
	var dot: int = word.find(".")
	if dot > 0 and word.left(dot).is_valid_int():
		return word.substr(dot + 1)
	return word

static func figure(mob: Dictionary, target: String, offers: Array[Dictionary], marked: String, ruled: String,
		driving: bool = true, first: Array[Dictionary] = []) -> Array[Dictionary]:
	var verbs: Array[Dictionary] = first.duplicate()
	var named: bool = driving and not target.is_empty()
	verbs.append(verb(&"examine", "Examine", SEND, "examine " + target, named, "" if not target.is_empty() else NO_WORD, &"look"))
	if RoomChars.is_player(mob):
		var words: PackedStringArray = RoomChars.bare_name(mob).split(" ", false)
		var tell: String = "tell %s " % words[0] if not words.is_empty() else ""
		verbs.append(verb(&"tell", "Tell", LINE, tell, driving and not tell.is_empty(), LINE_HINT % tell.strip_edges()))
		if RoomChars.goes_by_own_name(mob):
			verbs.append(verb(&"whois", "Whois", SEND, "whois " + words[0], driving))
	else:
		verbs.append(verb(&"ask", "Ask", LINE, "ask %s " % target, named, LINE_HINT % ("ask " + target) if not target.is_empty() else NO_WORD))
	verbs.append(verb(&"say", "Say", LINE, "say ", driving, LINE_HINT % "say"))
	verbs.append(verb(&"nod", "Nod", SEND, "nod " + target, named, "" if not target.is_empty() else NO_WORD, &"nod"))
	for offer: Dictionary in offers:
		var kind: String = str(offer["kind"])
		var bond := verb(StringName(kind), str(offer["label"]), SEND, str(offer["command"]), driving and not bool(offer["waiting"]), "",
			&"follow" if kind in [FollowersState.FOLLOW, FollowersState.UNFOLLOW] else (&"abandon" if kind == FollowersState.ABANDON else &"protect"))
		bond["offer"] = offer
		verbs.append(bond)
	verbs.append(verb(&"group", "Group", SEND, GroupState.room_add_command(target), named, "" if not target.is_empty() else NO_WORD, &"group"))
	var track_word: String = track_target(target)
	verbs.append(verb(&"track", "Track", SEND, "track " + track_word, named and not track_word.is_empty(), "" if not track_word.is_empty() else NO_WORD, &"track"))
	var marks: Array = [[&"mark.friend", "Mark as friend", FriendRules.FRIEND, marked != FriendRules.FRIEND],
		[&"mark.anger", "Do not anger", FriendRules.ANGER, marked != FriendRules.ANGER],
		[&"mark.clear", "Clear mark" if not marked.is_empty() or ruled.is_empty() else "Not a friend", CLEAR,
			not marked.is_empty() or not ruled.is_empty()]]
	for mark: Array in marks:
		var entry := verb(mark[0], mark[1], MARK, "", mark[3], MARK_HINT)
		if mark[0] != &"mark.friend":
			entry["hint"] = ""
		entry["mark"] = mark[2]
		verbs.append(entry)
	return verbs

## A plain thing's verbs: Examine and Get, by `target`, the word a command names it by (LootRows.plain_target()), and for
## a light source (`category` "light", ItemClassifier) Light and Snuff. Where no word is sure (MMapper gave the thing no
## name, or another thing answers to the same word) nothing is sent: Examine and Get put their verb on the command line.
static func thing(target: String, driving: bool = true, fixture: Dictionary = {}, category: String = "") -> Array[Dictionary]:
	# A fixture is looked at and used, never taken (FIX.349): Examine, then what its kind allows (the item data's `verbs`).
	if bool(fixture.get("fixture", false)):
		var used: Array[Dictionary] = []
		var examine: Array[Dictionary] = thing(target, driving)
		used.append(examine[0])
		for id: Variant in fixture.get("verbs", []):
			var words: Array = FIXTURE_VERBS.get(StringName(str(id)), [])
			if words.is_empty():
				continue
			var tmpl: String = str(words[1])
			if target.is_empty():
				var line_cmd: String = tmpl % "" if tmpl.contains("%s") else tmpl
				used.append(verb(StringName(str(id)), str(words[0]), LINE, line_cmd, driving, LINE_HINT % tmpl.trim_suffix(" %s") + " · " + NO_WORD))
			else:
				var send_cmd: String = tmpl % target if tmpl.contains("%s") else tmpl
				used.append(verb(StringName(str(id)), str(words[0]), SEND, send_cmd, driving, "", words[2]))
		return used
	if target.is_empty():
		return [verb(&"examine", "Examine", LINE, "examine ", driving, LINE_HINT % "examine" + " · " + NO_WORD),
			verb(&"get", "Get", LINE, pick_up(""), driving, LINE_HINT % "get" + " · " + NO_WORD)]
	var plain: Array[Dictionary] = [verb(&"examine", "Examine", SEND, "examine " + target, driving, "", &"look"),
		verb(&"get", "Get", SEND, pick_up(target), driving, "", &"get")]
	if category == "light":
		for id: StringName in LIGHTS:
			plain.append(verb(id, LIGHTS[id][0], SEND, str(LIGHTS[id][1]) % target, driving, "", LIGHTS[id][2]))
	return plain

## A container's verbs (a corpse is one), in the room menu's order: Look in, Examine, then for a corpse Butcher, for
## one that can be shut Open, Close, Unlock, Pick the lock and Lock, then Get everything, and once it has been looked into (`looked`,
## RoomContents.looked_into()) a Get for each thing it held. Each is there whatever is known, and off where what is
## known makes it pointless (`object`'s state as MMapper has it); a Get is off where the listing cannot say which
## of several namesakes a number would reach (item_target()). `target` is what a command names the container by.
static func container(object: Dictionary, looked: Dictionary, target: String, classifier: ItemClassifier,
		driving: bool = true) -> Array[Dictionary]:
	var state: Variant = object.get("state", {})
	var known: Dictionary = state if state is Dictionary else {}
	var open: Variant = known.get("open")
	var locked: Variant = known.get("locked")
	var items: Array = looked.get("items", [])
	var pointless: Dictionary[StringName, bool] = {
		&"look_in": open == false, &"examine": false,
		&"open": open == true or locked == true, &"close": open == false,
		&"unlock": locked == false or open == true,
		&"pick": locked == false or open == true or known.get("pickproof") == true,
		&"lock": locked == true or open == true,
		&"get_all": open == false or known.get("empty") == true or (looked.has("items") and items.is_empty()),
	}
	var keyword: String = str(object.get("keyword", "")) if object.get("keyword") != null else ""
	var named: bool = driving and not target.is_empty()
	var verbs: Array[Dictionary] = []
	for id: StringName in CONTAINER:
		if keyword in NEVER_CLOSED and id in [&"open", &"close", &"unlock", &"pick", &"lock"]:
			continue
		var words: Array = CONTAINER[id]
		verbs.append(verb(id, words[0], SEND, get_all_from(target) if id == &"get_all" else str(words[1]) % target, named and not pointless[id], "" if not target.is_empty() else NO_WORD,
			words[2]))
		if id == &"examine" and is_corpse(object):
			for own: StringName in CORPSE:
				var said: Array = CORPSE[own]
				verbs.append(verb(own, said[0], SEND, str(said[1]) % target, named, "" if not target.is_empty() else NO_WORD, said[2]))
	for i: int in range(items.size()):
		var item: Dictionary = items[i]
		var label: String = str(item.get("text", "")) if not str(item.get("text", "")).is_empty() else str(item.get("name", ""))
		var what: String = item_target(looked, i, classifier)
		var get := verb(&"get_item", "Get " + label.left(ITEM_CHARS), SEND, take_from(what, target),
			named and open != false and not what.is_empty(), "" if not what.is_empty() and not target.is_empty() else NO_WORD, &"get")
		get["item"] = i
		verbs.append(get)
	var late: Array[StringName] = []
	if is_corpse(object):
		late = [&"drag", &"bury"]
	elif keyword in EMPTIES:
		late = [&"empty"]
	for id: StringName in late:
		var off: bool = id == &"empty" and (open == false or known.get("empty") == true)
		var last := verb(id, LATE[id][0], SEND, str(LATE[id][1]) % target, named and not off, "" if not target.is_empty() else NO_WORD, LATE[id][2])
		last["late"] = true
		verbs.append(last)
	return verbs

## Whether the room's object is a corpse: MMapper's keyword for it, or MUME's name for it.
static func is_corpse(object: Dictionary) -> bool:
	var keyword: Variant = object.get("keyword")
	if keyword is String and keyword == "corpse":
		return true
	for field: String in ["name", "line"]:
		var said: Variant = object.get(field)
		if said is String and "corpse" in (said as String).to_lower():
			return true
	return false

## `get <what> <container>`: one thing out of a container, a worn or carried bag ("equipment.backpack") or one in the
## room ("2.corpse"). The one builder of a take out of a container: the room menu and card, the inventory window's drags
## out of any container tab (InventoryModel.command_for()), FIX.819.
static func take_from(what: String, container: String) -> String:
	return "" if what.is_empty() or container.is_empty() else "get %s %s" % [what, container]

## `get <what>`: one thing off the floor ("2.sword"), the floor's case of take_from(): the room menu and card, the
## inventory's Ground drawer, the ground loot dialog. With no word, "get " for the command line to finish (nothing sent).
static func pick_up(what: String) -> String:
	return "get " + what

## `get all`: everything off the floor (the ground loot dialog's Grab all), the floor's case of get_all_from().
static func pick_up_all() -> String:
	return pick_up("all")

## `get all <container>`, or `get all.<word> <container>` for every thing answering to one keyword: the room menu's Get
## everything and the inventory window's Get all, for a bag or a corpse alike (FIX.819).
static func get_all_from(container: String, word: String = "") -> String:
	if container.is_empty():
		return ""
	return "get all%s %s" % ["" if word.is_empty() else "." + word, container]

## What a get names the thing at `i` of a listing by: its keyword, numbered among the things listed that answer to
## it ("2.scroll"), as MUME counts. Empty where a grouped listing (look in, which may reorder) holds several that
## answer to it, so a number could reach the wrong one; a separate listing (examine) or one whose layout is not known
## numbers them. The one rule of the room menu and the inventory window's container tabs (InventoryModel.command_for()).
static func item_target(looked: Dictionary, i: int, classifier: ItemClassifier) -> String:
	var items: Array = looked.get("items", [])
	if i < 0 or i >= items.size() or classifier == null:
		return ""
	var item: Dictionary = items[i]
	var word: String = classifier.keyword(str(item.get("name", "")), int(item.get("count", 1)))
	if word.is_empty():
		return ""
	if str(looked.get("listingMode", "unknown")) == "grouped":
		var answering: int = 0
		for other: Variant in items:
			if other is Dictionary and classifier.answers(str((other as Dictionary).get("name", "")), word):
				answering += 1
		if answering > 1:
			return ""
	return classifier.target_in(items, i) if classifier.sure_in(items, word, looked.get("unplaced", [])) else ""

## The verbs on a card's or a menu's first part, and those of its second (the marks): [[...], [...]].
static func parted(verbs: Array[Dictionary]) -> Array:
	var first: Array[Dictionary] = []
	var marks: Array[Dictionary] = []
	for one: Dictionary in verbs:
		if one["kind"] == MARK:
			marks.append(one)
		else:
			first.append(one)
	return [first, marks]

## The verbs in the rows a card shows them in: a keeper's role's, the others that send or type, the `late` ones (what
## changes the world for good), the marks; a row nothing stands in is left out.
static func rows(verbs: Array[Dictionary]) -> Array:
	var parts: Array = parted(verbs)
	var role: Array[Dictionary] = []
	var others: Array[Dictionary] = []
	var late: Array[Dictionary] = []
	for one: Dictionary in parts[0]:
		if bool(one.get("role", false)):
			role.append(one)
		elif bool(one.get("late", false)):
			late.append(one)
		else:
			others.append(one)
	return [role, others, late, parts[1]].filter(func(part: Array) -> bool: return not part.is_empty())

## The verbs as they read, for comparing the two places: "Examine", or "(Open)" for one that is off.
static func read(verbs: Array[Dictionary]) -> PackedStringArray:
	var words: PackedStringArray = []
	for one: Dictionary in verbs:
		words.append(str(one["text"]) if bool(one["enabled"]) else "(%s)" % one["text"])
	return words
