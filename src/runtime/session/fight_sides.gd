class_name FightSides
extends RefCounted

signal changed

enum Whose { NOBODYS, OURS, ENEMYS }

const RULES_PATH: String = "res://data/ui/name_sides.json"
const SIDE_NEUTRAL: String = "neutral"
const COMPANY: PackedStringArray = ["ally", "self", "follower", "mount"]

var name_sides: Dictionary = {}
var side: String = ""
var database: MobDatabase

func load_rules(path: String = RULES_PATH) -> bool:
	var parsed: Variant = JsonFile.read(path)
	if not parsed is Dictionary:
		push_error("FightSides: %s cannot be read" % path)
		return false
	name_sides = TypedRead.dict(parsed as Dictionary, "sides")
	return true

func set_side(value: String) -> void:
	if value != side:
		side = value
		changed.emit()

static func kind_of(chars: RoomChars, group: GroupState, id: int) -> String:
	if chars == null or not chars.occupants.has(id):
		return ""
	var mob: Dictionary = chars.occupants[id]
	var kind: String = ActionFacts.member_kind(group, mob)
	if not kind.is_empty():
		return kind
	if group != null and group.own_figures(chars).has(id):
		return "follower"
	if chars.is_own_mount(id):
		return "mount"
	return "player" if RoomChars.is_player(mob) else "creature"

static func in_company(chars: RoomChars, group: GroupState, id: int) -> bool:
	return kind_of(chars, group, id) in COMPANY

func whose(chars: RoomChars, group: GroupState, id: int) -> Whose:
	if chars == null or not chars.occupants.has(id):
		return Whose.NOBODYS
	if in_company(chars, group, id):
		return Whose.OURS
	var mob: Dictionary = chars.occupants[id]
	if RoomChars.is_player(mob):
		return player_side(RoomChars.kind(mob).to_lower())
	return creature_side(str(mob.get("name", "")))

func with_us(chars: RoomChars, group: GroupState, id: int, opponent: int = -2) -> bool:
	return whose(chars, group, id) == Whose.OURS and id != opponent and not RoomChars.fights_you(chars.occupants[id])

static func player_side(type: String) -> Whose:
	match type:
		RoomChars.TYPE_ENEMY, "":
			return Whose.ENEMYS
		"ally":
			return Whose.OURS
	return Whose.NOBODYS

func creature_side(name: String) -> Whose:
	if side.is_empty():
		return Whose.NOBODYS
	var said: String = database.side_of(MobDatabase.key_of(name)) if database != null else ""
	if said.is_empty():
		said = named_side(pieces(name))
	if said.is_empty() or said == SIDE_NEUTRAL:
		return Whose.NOBODYS
	return Whose.OURS if said == side else Whose.ENEMYS

func named_side(words: PackedStringArray) -> String:
	var found: String = ""
	for one: String in name_sides:
		if not (name_sides[one] as Array).any(func(word: String) -> bool: return word in words):
			continue
		if not found.is_empty():
			return ""
		found = one
	return found

static func pieces(name: String) -> PackedStringArray:
	var found: PackedStringArray = []
	for word: String in RoomChars.name_words({"name": name}):
		found.append(word)
		if word.contains("-"):
			found.append_array(word.split("-", false))
	return found
