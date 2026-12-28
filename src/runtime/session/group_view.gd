class_name GroupView
extends Node

signal changed

const FIELD: String = "group_view"
const OLD_FIELD: String = "group_frames"
const CORE: StringName = &"core"
const SMALL: StringName = &"small"
const HIDDEN: StringName = &"hidden"
const NONE: StringName = &"none"
const WAITING: StringName = &"waiting"
const AUTO: StringName = &"auto"
const CHOICES: Array[StringName] = [AUTO, CORE, SMALL, HIDDEN]
const SHOWN: Array[StringName] = [CORE, SMALL]
const BY_HAND: StringName = &"hand"
const BY_CAPACITY: StringName = &"capacity"
const NEW_SHOW: String = "show"
const NEW_ASK: String = "ask"
const SIZES: PackedStringArray = ["small", "normal", "large"]
const STANDS: PackedStringArray = ["top", "left"]
const CORE_MOST: int = 8
const SHOWN_MOST: int = 40
const SCALES: Dictionary = {"small": 0.8, "normal": 1.0, "large": 1.25}
const STAND_TOP: String = "top"
const STAND_LEFT: String = "left"
const SHIPPED: Dictionary = {"schema": 1, "core_places": 4, "most_shown": 11, "size": "normal", "stands": "top",
	"new_members": NEW_SHOW, "members": [], "order": []}
const NO_FIT: int = 1 << 20

var state: GroupState = null
var store: ProfileStore = null
var profile: Dictionary = {}
var kept: Dictionary = clean({})
var fit_cards: int = NO_FIT
var fit_bars: int = NO_FIT


static func key_of(member_name: String) -> String:
	var key: String = ""
	for letter: String in member_name.strip_edges().to_lower():
		if letter.to_upper() != letter.to_lower():
			key += letter
	return key if key.length() >= 2 and key.length() <= 20 else ""


static func clean(raw: Dictionary) -> Dictionary:
	var out: Dictionary = SHIPPED.duplicate(true)
	out["core_places"] = clampi(TypedRead.int_val(raw.get("core_places", out["core_places"])), 0, CORE_MOST)
	out["most_shown"] = clampi(TypedRead.int_val(raw.get("most_shown", out["most_shown"])), int(out["core_places"]), SHOWN_MOST)
	if str(raw.get("size", "")) in SIZES:
		out["size"] = str(raw["size"])
	if str(raw.get("stands", "")) in STANDS:
		out["stands"] = str(raw["stands"])
	if str(raw.get("new_members", "")) in [NEW_SHOW, NEW_ASK]:
		out["new_members"] = str(raw["new_members"])
	var seen: PackedStringArray = []
	var members: Array[Dictionary] = []
	for entry: Variant in TypedRead.arr(raw, "members"):
		if not entry is Dictionary:
			continue
		var row: Dictionary = entry
		var key: String = key_of(str(row.get("name", "")))
		var chosen := StringName(str(row.get("as", "")))
		if key.is_empty() or key in seen or not chosen in CHOICES:
			continue
		seen.append(key)
		members.append({"name": str(row["name"]).strip_edges(), "as": String(chosen)})
	out["members"] = members
	var order: Array[String] = []
	for entry: Variant in TypedRead.arr(raw, "order"):
		var key: String = key_of(str(entry))
		if not key.is_empty() and not key in order:
			order.append(key)
	out["order"] = order
	return out


static func stored_of(settings: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	var rank: int = 0
	for row: Dictionary in settings["members"]:
		out[key_of(str(row["name"]))] = {"as": StringName(str(row["as"])), "rank": rank}
		rank += 1
	return out


static func arrange(members: Array[Dictionary], settings: Dictionary, cards: int = NO_FIT, bars: int = NO_FIT) -> Array[Dictionary]:
	var stored: Dictionary = stored_of(settings)
	var dragged: Array = settings["order"]
	var asking: bool = str(settings["new_members"]) == NEW_ASK
	var ranked: Array[Dictionary] = []
	var out: Array[Dictionary] = []
	var order: int = 0
	for member: Dictionary in members:
		var key: String = key_of(str(member.get("name", "")))
		var entry: Dictionary = stored.get(key, {}) if not key.is_empty() else {}
		var row: Dictionary = {"id": int(member.get("id", 0)), "name": str(member.get("name", "")), "tier": NONE, "place": -1,
			"by": BY_CAPACITY, "choice": entry.get("as", AUTO) if not entry.is_empty() else AUTO, "stored": not entry.is_empty()}
		out.append(row)
		if row["choice"] == HIDDEN:
			row["tier"] = HIDDEN
			row["by"] = BY_HAND
		elif entry.is_empty() and asking:
			row["tier"] = WAITING
		else:
			var at: int = dragged.find(key)
			var rank: int = at if at >= 0 else dragged.size() + int(entry.get("rank", stored.size() + order))
			ranked.append({"row": row, "rank": rank})
		order += 1
	ranked.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["rank"]) < int(b["rank"]))
	var rows: Array[Dictionary] = []
	for item: Dictionary in ranked:
		rows.append(item["row"])
	var most: int = int(settings["most_shown"])
	var core_most: int = mini(mini(int(settings["core_places"]), cards), most)
	var cores: int = give(rows.filter(func(row: Dictionary) -> bool: return row["choice"] != SMALL), CORE, core_most, 0)
	give(rows.filter(func(row: Dictionary) -> bool: return row["tier"] == NONE), SMALL, mini(bars, most - cores), cores)
	return out


static func give(rows: Array[Dictionary], tier: StringName, places: int, first_place: int) -> int:
	var given: int = 0
	for hand: bool in [true, false]:
		for row: Dictionary in rows:
			if given < places and (row["choice"] == tier) == hand:
				row["tier"] = tier
				row["by"] = BY_HAND if hand else BY_CAPACITY
				given += 1
	var place: int = first_place
	for row: Dictionary in rows:
		if row["tier"] == tier:
			row["place"] = place
			place += 1
	return given


static func shown_keys(rows: Array[Dictionary]) -> Array[String]:
	var placed: Array[Dictionary] = rows.filter(func(row: Dictionary) -> bool: return int(row["place"]) >= 0)
	placed.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["place"]) < int(b["place"]))
	var keys: Array[String] = []
	for row: Dictionary in placed:
		keys.append(key_of(str(row["name"])))
	return keys


static func order_with(order: Array, keys: Array[String]) -> Array[String]:
	var left: Array[String] = []
	for key: String in keys:
		if not key.is_empty() and not key in left:
			left.append(key)
	var moved: Array[String] = left.duplicate()
	var out: Array[String] = []
	for key: String in order:
		out.append(left.pop_front() if key in moved else key)
	out.append_array(left)
	return out


func open(with: ProfileStore, chosen: Dictionary) -> void:
	flush()
	store = with
	profile = chosen
	kept = clean(TypedRead.dict(profile, FIELD))
	changed.emit()


func watch(group: GroupState) -> void:
	state = group
	for heard: Signal in [group.member_joined, group.member_left, group.group_reset]:
		heard.connect(func(_a: Variant = null, _b: Variant = null) -> void: changed.emit())
	group.member_updated.connect(func(_id: int, _member: Dictionary, fields: PackedStringArray) -> void:
		if "name" in fields:
			changed.emit())


func settings() -> Dictionary:
	return kept.duplicate(true)


func players() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if state == null:
		return out
	for id: int in state.members:
		var member: Dictionary = state.members[id]
		if not GroupState.is_you(member) and not GroupState.is_npc(member):
			var row: Dictionary = member.duplicate()
			row["id"] = id
			out.append(row)
	return out


func arranged() -> Array[Dictionary]:
	return arrange(players(), kept, fit_cards, fit_bars)


func shown_as(id: int) -> StringName:
	for row: Dictionary in arranged():
		if int(row["id"]) == id:
			return row["tier"]
	return NONE


func is_group_shown(id: int) -> bool:
	return not shown_as(id) in [HIDDEN, WAITING]


func count(tier: StringName) -> int:
	var n: int = 0
	for row: Dictionary in arranged():
		if row["tier"] == tier:
			n += 1
	return n


func set_fit(cards: int, bars: int) -> bool:
	if cards == fit_cards and bars == fit_bars:
		return false
	fit_cards = cards
	fit_bars = bars
	changed.emit()
	return true


func scale() -> float:
	return float(SCALES[str(kept["size"])])


func across() -> bool:
	return str(kept["stands"]) == STAND_TOP


func asking() -> bool:
	return str(kept["new_members"]) == NEW_ASK


func choice_of(member_name: String) -> StringName:
	var key: String = key_of(member_name)
	for row: Dictionary in kept["members"]:
		if key_of(str(row["name"])) == key:
			return StringName(str(row["as"]))
	return AUTO


func stored(member_name: String) -> bool:
	var key: String = key_of(member_name)
	for row: Dictionary in kept["members"]:
		if key_of(str(row["name"])) == key:
			return true
	return false


func absent() -> Array[Dictionary]:
	var here: Dictionary = {}
	for row: Dictionary in players():
		here[key_of(str(row.get("name", "")))] = true
	var out: Array[Dictionary] = []
	for row: Dictionary in kept["members"]:
		if not here.has(key_of(str(row["name"]))):
			out.append(row.duplicate())
	return out


func map_marks() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if state == null:
		return out
	var tiers: Dictionary = {}
	for row: Dictionary in arranged():
		tiers[int(row["id"])] = row["tier"]
	for mark: Dictionary in state.map_marks():
		if not tiers.get(int(mark["id"]), NONE) in [HIDDEN, WAITING]:
			out.append(mark)
	return out


func choose(member_name: String, choice: StringName) -> void:
	var key: String = key_of(member_name)
	if key.is_empty() or not choice in CHOICES:
		return
	var members: Array = kept["members"]
	var asking: bool = str(kept["new_members"]) == NEW_ASK
	for index: int in range(members.size()):
		if key_of(str(members[index]["name"])) == key:
			if choice == AUTO and not asking:
				members.remove_at(index)
			else:
				members[index]["as"] = String(choice)
			write()
			return
	if choice == AUTO and not asking:
		return
	members.append({"name": member_name.strip_edges(), "as": String(choice)})
	write()


func enable(member_name: String) -> void:
	choose(member_name, AUTO)


func forget(member_name: String) -> void:
	var key: String = key_of(member_name)
	var members: Array = kept["members"]
	for index: int in range(members.size()):
		if key_of(str(members[index]["name"])) == key:
			members.remove_at(index)
			write()
			return


func move(member_name: String, choice: StringName, before_name: String = "") -> void:
	var key: String = key_of(member_name)
	if key.is_empty() or not choice in [CORE, SMALL, HIDDEN]:
		return
	var members: Array = kept["members"]
	for index: int in range(members.size()):
		if key_of(str(members[index]["name"])) == key:
			members.remove_at(index)
			break
	var at: int = members.size()
	var before: String = key_of(before_name)
	for index: int in range(members.size()):
		if not before.is_empty() and key_of(str(members[index]["name"])) == before:
			at = index
			break
	members.insert(at, {"name": member_name.strip_edges(), "as": String(choice)})
	write()


func reorder(member_name: String, onto_name: String) -> void:
	var key: String = key_of(member_name)
	var onto: String = key_of(onto_name)
	var keys: Array[String] = shown_keys(arranged())
	var to: int = keys.find(onto)
	if key.is_empty() or onto.is_empty() or key == onto or to < 0 or not key in keys:
		return
	var wanted: StringName = tier_of(onto_name)
	keys.erase(key)
	keys.insert(to, key)
	kept["order"] = order_with(kept["order"], keys)
	if tier_of(member_name) == wanted:
		write()
	else:
		choose(member_name, wanted)


func tier_of(member_name: String) -> StringName:
	var key: String = key_of(member_name)
	for row: Dictionary in arranged():
		if key_of(str(row["name"])) == key:
			return row["tier"]
	return NONE


func ordered() -> bool:
	return not (kept["order"] as Array).is_empty()


func reset_order() -> void:
	if ordered():
		kept["order"] = []
		write()


func set_value(key: String, value: Variant) -> void:
	var next: Dictionary = kept.duplicate(true)
	next[key] = value
	if key == "core_places":
		next["most_shown"] = maxi(int(next["most_shown"]), TypedRead.int_val(value))
	next = clean(next)
	if next == kept:
		return
	kept = next
	write()


func reset() -> void:
	kept = clean({})
	write()


func write() -> void:
	profile.erase(OLD_FIELD)
	if store != null:
		store.set_field(profile, FIELD, kept.duplicate(true))
	else:
		ProfileStore.put_field(profile, FIELD, kept.duplicate(true))
	changed.emit()


func flush() -> Error:
	return store.flush() if store != null else OK
