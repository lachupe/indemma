class_name TargetState
extends RefCounted


const TARGET: int = -2
const LOST_QUIET: float = 2.0
const LABEL_WAIT: float = 5.0
const ATTACK_VERB: String = "kill"
const NO_TARGET_WORDS: String = "No target: Tab or click"
const CHANGED_WORDS: String = "The room just changed · press again"
const TARGET_LABELS: PackedStringArray = ["a", "b", "c"]
const LABEL_WORDS_PATH: String = "res://data/combat/label_words.json"

signal aim_refused(words: String)
signal picked(old: int, id: int)
signal shown_changed(old: int, id: int)

var shown: int = -1
var selected: int = -1
var own_pick: bool = false
var lost: bool = false
var aimed: Dictionary = {}
var label_pending: Dictionary = {}
var label_words: PackedStringArray = PackedStringArray(JSON.parse_string(FileAccess.get_file_as_string(LABEL_WORDS_PATH)))
var _last_word: String = ""
var pick_clock: Callable = func() -> float: return Time.get_ticks_msec() / 1000.0
var _quiet_since: float = -1.0

var chars: RoomChars
var vitals: CharVitals
var occupants: RoomOccupants
var friends: FriendRules
var group: GroupState
var feed: CombatFeed
var actor: EntityView
var player_words: Callable = Callable()

func pick_now() -> float:
	return float(pick_clock.call())

func state_words() -> String:
	return str(player_words.call()) if player_words.is_valid() else ""

func opponent_id() -> int:
	if vitals == null or not vitals.engaged():
		return -1
	if occupants == null:
		var wanted: String = RoomChars.bare_name({"name": vitals.opponent()}).to_lower()
		for id: int in (chars.order if chars != null else ([] as Array[int])):
			if RoomChars.fights_you(chars.occupants[id]) and RoomChars.bare_name(chars.occupants[id]).to_lower() == wanted:
				return id
		return -1
	return occupants.id_named(vitals.opponent(), func(mob: Dictionary) -> bool:
		return RoomChars.fights_you(mob), true)

func attackers() -> int:
	var count: int = 0
	if chars == null:
		return 0
	for id: int in chars.occupants:
		if RoomChars.fights_you(chars.occupants[id]):
			count += 1
	return count

func select(id: int, by_user: bool = true) -> void:
	_pick(id, by_user and id >= 0, lost and not by_user and id >= 0)

func _pick(id: int, own: bool, now_lost: bool) -> void:
	lost = now_lost
	own_pick = own
	if id == selected:
		return
	var old: int = selected
	selected = id
	aimed = {}
	picked.emit(old, id)
	track_aim()

func show(id: int) -> void:
	if id == shown:
		return
	var old: int = shown
	shown = id
	shown_changed.emit(old, id)

func shown_id() -> int:
	return shown if shown >= 0 and chars != null and chars.occupants.has(shown) else -1

func drop_pick() -> void:
	_pick(-1, false, own_pick)

func settle_pick() -> void:
	if not lost:
		_quiet_since = -1.0
		return
	if vitals != null and vitals.engaged():
		_quiet_since = -1.0
	elif _quiet_since < 0.0:
		_quiet_since = pick_now()
	elif pick_now() - _quiet_since >= LOST_QUIET:
		lost = false

func tab_target(id: int) -> bool:
	return chars != null and chars.occupants.has(id) and not chars.is_own_mount(id) and drawn(id)

func drawn(id: int) -> bool:
	return occupants == null or occupants.view_of(id) != null

func of_kind(id: int, word: String) -> bool:
	return RoomChars.keyword(chars.occupants[id]) == word

func has_targets() -> bool:
	if chars == null:
		return false
	for id: int in chars.occupants:
		if tab_target(id):
			return true
	return false

func cycle(step: int = 1, allies: bool = false) -> void:
	if chars == null:
		return
	if allies:
		step_through(step, func(id: int) -> bool:
			return drawn(id) and not chars.is_own_mount(id) \
				and str((chars.occupants.get(id, {}) as Dictionary).get("type", "")) == RoomChars.TYPE_ALLY)
		return
	if selected < 0 or not chars.occupants.has(selected):
		var opponent: int = opponent_id()
		if opponent >= 0 and tab_target(opponent):
			select(opponent)
		elif not step_through(step, tab_target):
			select(-1)
		return
	var word: String = RoomChars.keyword(chars.occupants[selected])
	if not step_through(step, func(id: int) -> bool:
			return tab_target(id) and of_kind(id, word)):
		cycle_kind(step)

func cycle_kind(step: int = 1) -> void:
	if chars == null:
		return
	var word: String = RoomChars.keyword(chars.occupants[selected]) if chars.occupants.has(selected) else ""
	step_through(step, func(id: int) -> bool:
		return tab_target(id) and (word.is_empty() or not of_kind(id, word)))

func cycle_friends(step: int = 1) -> void:
	if chars == null or friends == null:
		return
	step_through(step, func(id: int) -> bool:
		return drawn(id) and not chars.is_own_mount(id) \
			and str(friends.verdict_of(chars, group, id, opponent_id())["verdict"]) == FriendRules.FRIEND)

func step_through(step: int, wanted: Callable) -> bool:
	var order: Array[int] = chars.order
	var count: int = order.size()
	if count == 0:
		return false
	var at: int = order.find(selected)
	var way: int = 1 if step >= 0 else -1
	if at < 0:
		at = -1 if way > 0 else count
	for offset: int in range(1, count + 1):
		var id: int = order[posmod(at + way * offset, count)]
		if id != selected and bool(wanted.call(id)):
			select(id)
			return true
	return false

func select_label(label: String) -> bool:
	var id: int = chars.labelled(label) if chars != null else -1
	if id < 0:
		return false
	select(id)
	return true

func target_id() -> int:
	if selected >= 0 and chars != null and chars.occupants.has(selected):
		return selected
	return -1 if lost else opponent_id()

func title_of(id: int) -> String:
	if id >= 0 and chars != null and chars.occupants.has(id):
		return RoomChars.title(chars.occupants[id])
	return ""

func target_title() -> String:
	var title: String = title_of(target_id())
	if title.is_empty() and not lost and vitals != null:
		return RoomChars.title({"name": vitals.opponent()}) if not vitals.opponent().is_empty() else ""
	return title

func target_word() -> String:
	var id: int = target_id()
	return chars.exact_for(id) if chars != null and id >= 0 else ""

func track_aim() -> void:
	var id: int = target_id()
	var words: String = chars.exact_for(id) if chars != null and id >= 0 else ""
	if id < 0:
		aimed = {}
		return
	if int(aimed.get("id", -1)) != id:
		aimed = {"id": id, "words": words, "at": -INF}
	elif str(aimed["words"]) != words:
		var labelled: bool = not chars.label_for(id).is_empty()
		aimed = {"id": id, "words": words, "at": -INF if labelled else pick_now()}

func aim_unsure(id: int = TARGET) -> bool:
	var at: int = target_id() if id == TARGET else id
	if at < 0 or chars == null or not chars.occupants.has(at) or not chars.label_for(at).is_empty():
		return false
	if at == target_id():
		track_aim()
		if pick_now() - float(aimed.get("at", -INF)) < RoomChars.SETTLE_SECONDS:
			return true
	return not chars.order_certain(RoomChars.keyword(chars.occupants[at]))

func aim_held(id: int = TARGET) -> bool:
	var at: int = target_id() if id == TARGET else id
	if at < 0:
		if lost:
			aim_refused.emit(NO_TARGET_WORDS)
		return lost
	if aim_unsure(at):
		aim_refused.emit(CHANGED_WORDS)
		return true
	return false

func aim_beside_friend() -> bool:
	var id: int = target_id()
	if id < 0 or chars == null or friends == null or not chars.label_for(id).is_empty():
		return false
	for other: int in chars.answering(RoomChars.keyword(chars.occupants[id])):
		if other != id and friends.spared(chars, group, other, opponent_id()):
			return true
	return false

func room_labels() -> Dictionary[String, int]:
	var found: Dictionary[String, int] = {}
	if chars == null:
		return found
	for label: String in TARGET_LABELS:
		var id: int = chars.labelled(label)
		if id >= 0:
			found[label] = id
	return found

func free_label() -> String:
	for label: String in TARGET_LABELS:
		if chars != null and chars.labelled(label) < 0 and str(label_pending.get("label", "")) != label:
			return label
	return ""

func label_command() -> String:
	var id: int = target_id()
	if id < 0 or chars == null or not RoomChars.labels_of(chars.occupants[id]).is_empty():
		return ""
	return label_line(id, free_label())

func label_line(id: int, label: String) -> String:
	if chars == null or label.is_empty() or not chars.occupants.has(id):
		return ""
	var word: String = chars.target_for(id)
	return "label %s %s" % [word, label] if not word.is_empty() else ""

func fresh_word() -> String:
	var free: PackedStringArray = []
	for word: String in label_words:
		if word == _last_word or chars == null or chars.labelled(word) >= 0 or str(label_pending.get("label", "")) == word:
			continue
		if not chars.occupants.values().any(func(mob: Dictionary) -> bool: return RoomChars.answers_to(mob, word)):
			free.append(word)
	_last_word = "" if free.is_empty() else free[randi() % free.size()]
	return _last_word

func label_asked(command: String, id: int = target_id()) -> void:
	var words: PackedStringArray = command.split(" ", false)
	if words.size() == 3 and id >= 0:
		label_pending = {"id": id, "label": words[2], "at": pick_now()}

func label_waiting() -> bool:
	if label_pending.is_empty():
		return false
	var label: String = str(label_pending["label"])
	var on: int = chars.labelled(label) if chars != null else -1
	if on >= 0 or pick_now() - float(label_pending["at"]) > LABEL_WAIT:
		if on >= 0 and on != int(label_pending["id"]):
			aim_refused.emit("Label %s went to %s" % [label, RoomChars.title(chars.occupants[on])])
		label_pending = {}
		return false
	return true

func command(verb: String) -> String:
	var word: String = target_word()
	return verb if word.is_empty() else "%s %s" % [verb, word]
