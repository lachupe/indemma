class_name FriendRules
extends RefCounted

# Who is a friend, and whom not to anger (TODO 8.13 step 2b, docs/current/session-and-protocol.md, "Friend guard and exact targets"). The user,
# 2026-10-01: "It is easy to hit your friends or same-side mobs with Tab and spamming hit", and "it would be stupid
# to get the whole fortress of the Dark Tower aggro on you mid-fight".
#
# Plain data in, a verdict with its reason out (judge()): a figure as a dictionary, the shipped rules
# (data/ui/friends.json), the player's side and the character's own hand list. Nothing here sends anything, and
# nothing above the session is named: whoever owns the stores says what the side is and hands the list down.
#
#     verdict   FRIEND, ANGER or "" (neither: a target like any other)
#     reason    the short words: "group", "follower", "your mount", "your side", "guard", "shopkeeper", "marked"
#     title     the figure's name as its nameplate has it
#
# The first that holds decides:
#   1. the one already fighting the player is neither: the anger is there, and the fight is on;
#   2. the hand list (the profile's `friends`, by the name without its article): "friend", "anger", or "foe" for
#      never a friend, whatever follows;
#   3. the group's members, the followers (certain or by their place among creatures that are all the player's),
#      the player's own mount: friends;
#   4. a player by MUME's own word (Room.Chars `type`): the file's `players` (an ally is a friend, an enemy is not);
#   5. an NPC by what the mob database says of it (data/mobs/mobs.json: `side`, `aggro_group`, `do_not_anger`,
#      written by tools/mob_sides.py): of the other side, a target like any other, whatever its name; one whose
#      anger brings a crowd or is costly, not to be angered, the reason its group's label ("the Dark Tower's
#      garrison": the user, "it would be stupid to get the whole fortress of the Dark Tower aggro on you"); a
#      keeper by the database's flags (the file's `flags`: shop, guild, rent); of the player's own side, a friend;
#      neutral, nobody's;
#   6. only an NPC the database says nothing of: by the words of its name (the file's `npcs` rows with
#      `side_words`), a guess.
# Somebody nothing speaks of is nobody's friend: unknown is not a friend.
#
# What the two verdicts do is not here: the action rules block an attack on either until a deliberate second press
# (data/ui/action_rules.json, rows friend and anger). Since 2026-10-03 Tab lands on both like on anybody
# (TargetState.tab_target(); the user: "let tab iterate everyone, for now").

## A verdict may have changed: the side, the hand list.
signal changed
## A mark was made or taken away by hand (mark()): whoever keeps the list writes it.
signal marked

const RULES_PATH: String = "res://data/ui/friends.json"
const FRIEND: String = "friend"
const ANGER: String = "anger"
## The hand list's word for "never a friend".
const FOE: String = "foe"
## The mob database's word for a mob of no side.
const SIDE_NEUTRAL: String = "neutral"
const HAND_WORDS: PackedStringArray = [FRIEND, ANGER, FOE]
## The words of each verdict before the figure's name, on a button and on the notice line.
const WORDS: Dictionary = {FRIEND: "Friend", ANGER: "Do not anger"}
## The words of each verdict after a name: "Careful: man is Fortress guard (do not anger)".
const SMALL_WORDS: Dictionary = {FRIEND: "friend", ANGER: "do not anger"}

## The shipped rules (data/ui/friends.json).
var rules: Dictionary = {}
## The player's side as data/races.json names it ("free", "shadow"), or "" while it is not known.
var side: String = ""
## The character's hand list: name (no article, lower case) -> "friend" | "anger" | "foe".
var hand: Dictionary = {}
## The mob database, for an NPC's flags; null for none.
var database: MobDatabase

func load_rules(path: String = RULES_PATH) -> bool:
	var parsed: Variant = JsonFile.read(path)
	if not parsed is Dictionary:
		push_error("FriendRules: %s cannot be read" % path)
		return false
	rules = parsed
	return true

func set_side(value: String) -> void:
	if value != side:
		side = value
		changed.emit()

## The name a figure goes by in the hand list.
static func hand_key(name: String) -> String:
	return RoomChars.bare_name({"name": name}).to_lower()

# -- The verdict ----------------------------------------------------------------------------------------------

## The verdict on a figure given as plain data:
##   name      as Room.Chars has it
##   kind      ally, follower, self, mount (the group's and the player's own), player, creature
##   type      Room.Chars' `type` (npc, ally, enemy, neutral), "" where MUME gave none
##   engaged   whether it and the player fight each other
##   flags     the mob database's flags of it (shop, guild, rent, ...)
##   side, aggro_group, do_not_anger, group_label    what the mob database says of it, each absent where it
##             says nothing (MobDatabase.SIDE_FIELDS; the label is the group's words for a reason)
static func judge(figure: Dictionary, shipped: Dictionary, own_side: String, list: Dictionary) -> Dictionary:
	var name: String = str(figure.get("name", ""))
	var title: String = RoomChars.title({"name": name})
	if bool(figure.get("engaged", false)):
		return _verdict("", "fighting you", title)
	var marked: String = str(list.get(hand_key(name), ""))
	if marked in HAND_WORDS:
		return _verdict("" if marked == FOE else marked, "marked", title)
	match str(figure.get("kind", "")):
		"ally", "self": return _verdict(FRIEND, "group", title)
		"follower": return _verdict(FRIEND, "follower", title)
		"mount": return _verdict(FRIEND, "your mount", title)
	var type: String = str(figure.get("type", "")).to_lower()
	if not type.is_empty() and type != RoomChars.TYPE_NPC:
		return _from(shipped.get("players", {}), type, title)
	if str(figure.get("kind", "")) == "player":
		# A player MUME gave no type for: nothing is known, and unknown is no friend.
		return _verdict("", "", title)
	# What the mob database says comes before any guess from the name.
	var mob_side: String = str(figure.get("side", ""))
	var other_side: bool = not mob_side.is_empty() and mob_side != SIDE_NEUTRAL and not own_side.is_empty() and mob_side != own_side
	if other_side:
		# The enemy's guard is no friend and nobody to spare, whatever its name says.
		return _verdict("", "other side", title)
	var group: String = str(figure.get("aggro_group", ""))
	if bool(figure.get("do_not_anger", false)) or not group.is_empty():
		var label: String = str(figure.get("group_label", ""))
		return _verdict(ANGER, label if not label.is_empty() else (group if not group.is_empty() else "do not anger"), title)
	var by_flag: Dictionary = shipped.get("flags", {}) as Dictionary
	for flag: Variant in figure.get("flags", []):
		if by_flag.has(str(flag)):
			return _from(by_flag, str(flag), title)
	if not mob_side.is_empty():
		if mob_side == own_side:
			return _verdict(FRIEND, "your side", title)
		if mob_side == SIDE_NEUTRAL:
			# An animal, a plant, the dead: the database knows it, and it is nobody's.
			return _verdict("", "", title)
	var words: PackedStringArray = pieces(name)
	var sided: String = sided_of(words, shipped.get("side_words", {}) as Dictionary, own_side)
	for one: Variant in shipped.get("npcs", []):
		var row: Dictionary = one
		if not sided in (row.get("sided", []) as Array):
			continue
		if _any(words, row.get("not", []) as Array):
			continue
		var wanted: Array = row.get("words", []) as Array
		if wanted.is_empty() or _any(words, wanted):
			return _verdict(str(row.get("verdict", "")), str(row.get("reason", "")), title)
	return _verdict("", "", title)

static func _verdict(verdict: String, reason: String, title: String) -> Dictionary:
	return {"verdict": verdict, "reason": reason, "title": title}

static func _from(table: Variant, key: String, title: String) -> Dictionary:
	var row: Variant = (table as Dictionary).get(key) if table is Dictionary else null
	if not row is Dictionary:
		return _verdict("", "", title)
	return _verdict(str((row as Dictionary).get("verdict", "")), str((row as Dictionary).get("reason", "")), title)

static func _any(words: PackedStringArray, wanted: Array) -> bool:
	for word: Variant in wanted:
		if str(word).to_lower() in words:
			return true
	return false

## The words of a name, lower case, with the pieces of every hyphenated one: "an orc-guard" is orc-guard, orc, guard.
static func pieces(name: String) -> PackedStringArray:
	var found: PackedStringArray = []
	for word: String in RoomChars.name_words({"name": name}):
		found.append(word)
		if word.contains("-"):
			for piece: String in word.split("-", false):
				found.append(piece)
	return found

## Whose a name says the NPC is: "own" (a word of the player's side and none of another), "other" (the reverse),
## "unsided" (neither, both, or the player's side not known).
static func sided_of(words: PackedStringArray, side_words: Dictionary, own_side: String) -> String:
	var own: bool = false
	var other: bool = false
	for one: Variant in side_words:
		if _any(words, side_words[one] as Array):
			if str(one) == own_side:
				own = true
			else:
				other = true
	if own_side.is_empty() or own == other:
		return "unsided"
	return "own" if own else "other"

# -- A figure of the room -------------------------------------------------------------------------------------

## A figure of the room as judge() takes it. `opponent` is the Room.Chars id of whoever the player fights (-1 for
## nobody, -2 for not known).
func figure(chars: RoomChars, group: GroupState, id: int, opponent: int = -2) -> Dictionary:
	if chars == null or not chars.occupants.has(id):
		return {}
	var mob: Dictionary = chars.occupants[id]
	var kind: String = ActionFacts.member_kind(group, mob)
	if kind.is_empty() and group != null and group.own_figures(chars).has(id):
		# A follower the group does not list by this name, known by its label or its place.
		kind = "follower"
	if kind.is_empty():
		kind = "mount" if chars.is_own_mount(id) else ("player" if RoomChars.is_player(mob) else "creature")
	var type: String = RoomChars.kind(mob)
	if type.is_empty() and RoomChars.is_player(mob):
		# Asterisks and no type: MUME wraps the names of enemies' players in them.
		type = RoomChars.TYPE_ENEMY
	var about: Dictionary = {"name": str(mob.get("name", "")), "kind": kind, "type": type,
		"engaged": RoomChars.fights_you(mob) or (opponent >= 0 and id == opponent), "flags": flags_of(mob)}
	about.merge(sides_of(mob))
	return about

## The verdict on the figure `id` of the room: {verdict, reason, title}; an empty verdict for nobody.
func verdict_of(chars: RoomChars, group: GroupState, id: int, opponent: int = -2) -> Dictionary:
	var about: Dictionary = figure(chars, group, id, opponent)
	if about.is_empty():
		return _verdict("", "", "")
	return judge(about, rules, side, hand)

enum Whose { NOBODYS, OURS, ENEMYS }

func whose(chars: RoomChars, group: GroupState, id: int) -> Whose:
	var about: Dictionary = figure(chars, group, id)
	if about.is_empty():
		return Whose.NOBODYS
	about["engaged"] = false
	if str(judge(about, rules, side, hand)["verdict"]) == FRIEND:
		return Whose.OURS
	var type: String = str(about["type"]).to_lower()
	if mark_of(str(about["name"])) == FOE or type == RoomChars.TYPE_ENEMY:
		return Whose.ENEMYS
	if side.is_empty() or (not type.is_empty() and type != RoomChars.TYPE_NPC):
		return Whose.NOBODYS
	var said: String = str(about.get("side", ""))
	if said.is_empty():
		match sided_of(pieces(str(about["name"])), rules.get("side_words", {}) as Dictionary, side):
			"own":
				return Whose.OURS
			"other":
				return Whose.ENEMYS
		return Whose.NOBODYS
	if said == SIDE_NEUTRAL:
		return Whose.NOBODYS
	return Whose.OURS if said == side else Whose.ENEMYS

## Whether the figure is a friend or one not to be angered: an `N.keyword` one off must not land on it
## (TargetState.aim_beside_friend()). Tab no longer steps over it (2026-10-03).
func spared(chars: RoomChars, group: GroupState, id: int, opponent: int = -2) -> bool:
	return not str(verdict_of(chars, group, id, opponent)["verdict"]).is_empty()

## "Friend: Gandalf", "Do not anger: Fortress guard", or "" for a verdict that is neither.
static func words_of(found: Dictionary) -> String:
	var verdict: String = str(found.get("verdict", ""))
	return "%s: %s" % [WORDS[verdict], found.get("title", "")] if WORDS.has(verdict) else ""

## What the mob database says of a creature's side and whose anger it brings, as judge() takes it: `side`,
## `aggro_group` with its `group_label`, `do_not_anger`, each only where the database says it. Nothing of a player.
func sides_of(mob: Dictionary) -> Dictionary:
	var found: Dictionary = {}
	if database == null or RoomChars.is_player(mob):
		return found
	var key: String = MobDatabase.key_of(str(mob.get("name", "")))
	var said: String = database.side_of(key)
	if not said.is_empty():
		found["side"] = said
	var group: String = database.aggro_group_of(key)
	if not group.is_empty():
		found["aggro_group"] = group
		found["group_label"] = database.group_label(group)
	if database.do_not_anger(key):
		found["do_not_anger"] = true
	return found

## The mob database's flags of a creature (mobs.yml's: shop, guild, rent, sanc, mount, quest), or none.
func flags_of(mob: Dictionary) -> PackedStringArray:
	var found: PackedStringArray = []
	if database == null or RoomChars.is_player(mob):
		return found
	var key: String = database.filed_under(MobDatabase.key_of(str(mob.get("name", ""))))
	var sources: Variant = (database.imported.get(key, {}) as Dictionary).get("sources", {})
	if not sources is Dictionary:
		return found
	var records: Variant = (sources as Dictionary).get("mobs.yml", [])
	for record: Variant in (records if records is Array else [records]):
		if record is Dictionary:
			for flag: Variant in (record as Dictionary).get("flags", []):
				if not str(flag) in found:
					found.append(str(flag))
	return found

# -- The hand list --------------------------------------------------------------------------------------------

## What the hand list says of a name: "friend", "anger", "foe", or "".
func mark_of(name: String) -> String:
	var said: String = str(hand.get(hand_key(name), ""))
	return said if said in HAND_WORDS else ""

## The verdict the rules alone give a figure, the hand list aside.
func unmarked_verdict(chars: RoomChars, group: GroupState, id: int) -> String:
	var about: Dictionary = figure(chars, group, id)
	return str(judge(about, rules, side, {})["verdict"]) if not about.is_empty() else ""

## Marks a name by hand ("friend", "anger", "foe"), or takes its mark away (""). The list is the profile's own
## dictionary: whoever handed it down saves it on `changed`.
func mark(name: String, word: String) -> void:
	var key: String = hand_key(name)
	if key.is_empty():
		return
	if word in HAND_WORDS:
		hand[key] = word
	else:
		hand.erase(key)
	marked.emit()
	changed.emit()

# -- A typed attack -------------------------------------------------------------------------------------------

## The target word of a typed line that is a plain attack ("k man", "hit 2.man", "bash guard"), or "": the file's
## `typed` has each verb with the fewest letters MUME takes it by. A cast is left alone: a spell may be a help.
func typed_target(text: String) -> String:
	var words: PackedStringArray = text.strip_edges().to_lower().split(" ", false)
	if words.size() != 2:
		return ""
	var verbs: Dictionary = rules.get("typed", {}) as Dictionary
	for verb: Variant in verbs:
		if str(verb).begins_with(words[0]) and words[0].length() >= int(verbs[verb]):
			return words[1]
	return ""

## The figure a typed target word means: the one carrying it as a label, else the N-th answering to `N.word`, else
## the first answering to the bare word; -1 for nobody.
static func typed_figure(chars: RoomChars, word: String) -> int:
	if chars == null or word.is_empty():
		return -1
	var labelled: int = chars.labelled(word)
	if labelled >= 0:
		return labelled
	var dot: int = word.find(".")
	if dot > 0 and word.substr(0, dot).is_valid_int():
		return chars.nth_answering(word.substr(dot + 1), word.substr(0, dot).to_int())
	return chars.nth_answering(word, 1)

## "Careful: man is Fortress guard (do not anger)" for a typed attack whose word means a friend or one not to be
## angered; "" for any other line.
func typed_warning(text: String, chars: RoomChars, group: GroupState, opponent: int = -2) -> String:
	var word: String = typed_target(text)
	var id: int = typed_figure(chars, word)
	if id < 0:
		return ""
	var found: Dictionary = verdict_of(chars, group, id, opponent)
	var verdict: String = str(found["verdict"])
	if not SMALL_WORDS.has(verdict):
		return ""
	return "Careful: %s is %s (%s)" % [word, found["title"], SMALL_WORDS[verdict]]
