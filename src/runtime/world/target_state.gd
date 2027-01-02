class_name TargetState
extends RefCounted


const TARGET: int = -2
const LOST_QUIET: float = 2.0
const ATTACK_VERB: String = "kill"
const NO_TARGET_WORDS: String = "No target: Tab or right click"
const CHANGED_WORDS: String = "The room just changed · press again"
const TARGET_LABELS: PackedStringArray = ["a", "b", "c"]
const LABEL_WORDS_PATH: String = "res://data/ui/label_words.json"
const KIND_NONE: StringName = &""
const KIND_SELF: StringName = &"self"
const KIND_FIGURE: StringName = &"figure"
const KIND_ROOM_ITEM: StringName = &"room_item"
const KIND_INVENTORY: StringName = &"inventory"
const KIND_EQUIPMENT: StringName = &"equipment"
const KIND_CONTAINER_ITEM: StringName = &"container_item"
const KIND_DOOR: StringName = &"door"

signal aim_refused(words: String)
signal picked(old: int, id: int)
signal shown_changed(old: int, id: int)
signal selection_changed(info: Dictionary)
signal target_changed
signal fight_changed

var shown: int = -1
var selected: int = -1
var selection: Dictionary = {}
var target_kind: StringName = KIND_NONE
var target_object: Dictionary = {}
var target_at: float = -INF
var own_pick: bool = false
var lost: bool = false:
	set(value):
		if value != lost:
			lost = value
			fight_changed.emit()
var aimed: Dictionary = {}
var label_press: CommandPress = null
var label_word: String = ""
var label_id: int = -1
var label_words: PackedStringArray = PackedStringArray(JsonFile.fixed(LABEL_WORDS_PATH))
var _last_word: String = ""
var pick_clock: Callable = func() -> float: return Time.get_ticks_msec() / 1000.0
var _quiet_since: float = -1.0

var chars: RoomChars:
	set(value):
		if is_instance_valid(chars):
			chars.people_changed.disconnect(_told)
			chars.people_drawn.disconnect(_told)
		chars = value
		if chars != null:
			chars.people_changed.connect(_told)
			chars.people_drawn.connect(_told)
		fight_changed.emit()
var vitals: CharVitals:
	set(value):
		if is_instance_valid(vitals):
			vitals.vitals_changed.disconnect(_told)
			vitals.status_changed.disconnect(_told)
			vitals.character_named.disconnect(_told)
		vitals = value
		if vitals != null:
			vitals.vitals_changed.connect(_told)
			vitals.status_changed.connect(_told)
			vitals.character_named.connect(_told)
		fight_changed.emit()
var occupants: RoomOccupants
var sides: FightSides:
	set(value):
		if is_instance_valid(sides):
			sides.changed.disconnect(_told)
		sides = value
		if sides != null:
			sides.changed.connect(_told)
		fight_changed.emit()
var group: GroupState:
	set(value):
		if is_instance_valid(group):
			group.member_joined.disconnect(_told)
			group.member_updated.disconnect(_told)
			group.member_left.disconnect(_told)
			group.group_reset.disconnect(_told)
			group.departure_changed.disconnect(_told)
		group = value
		if group != null:
			group.member_joined.connect(_told)
			group.member_updated.connect(_told)
			group.member_left.connect(_told)
			group.group_reset.connect(_told)
			group.departure_changed.connect(_told)
		fight_changed.emit()
var feed: CombatFeed
var actor: EntityView
var player_words: Callable = Callable()

func pick_now() -> float:
	return float(pick_clock.call())

func _init() -> void:
	picked.connect(_told)
	target_changed.connect(_told)
	selection_changed.connect(_told)

func _told(_first: Variant = null, _second: Variant = null, _third: Variant = null) -> void:
	fight_changed.emit()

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
	var had_object: bool = target_kind != KIND_NONE and target_kind != KIND_FIGURE
	target_kind = KIND_FIGURE if id >= 0 else KIND_NONE
	target_object = {}
	target_at = pick_now() if id >= 0 else -INF
	if id == selected:
		fight_changed.emit()
		if had_object:
			target_changed.emit()
		return
	var old: int = selected
	selected = id
	aimed = {}
	picked.emit(old, id)
	target_changed.emit()
	track_aim()

func target_thing(kind: StringName, info: Dictionary) -> void:
	if kind == KIND_NONE:
		select(-1)
		return
	if kind == KIND_FIGURE:
		select(TypedRead.int_of(info, "id", -1))
		return
	var old: int = selected
	selected = -1
	own_pick = true
	lost = false
	aimed = {}
	target_kind = kind
	target_object = info.duplicate(true)
	target_object["kind"] = kind
	target_at = pick_now()
	if old != -1:
		picked.emit(old, -1)
	target_changed.emit()

func show(id: int) -> void:
	var old: int = shown
	var prev_kind: StringName = StringName(str(selection.get("kind", "")))
	shown = id
	if id >= 0:
		selection = {
			"kind": KIND_FIGURE,
			"id": id,
			"title": title_of(id),
			"word": chars.exact_for(id) if chars != null else "",
			"at": pick_now(),
		}
	elif prev_kind == KIND_FIGURE:
		selection = {}
	if id != old:
		shown_changed.emit(old, id)
	if id != old or prev_kind != StringName(str(selection.get("kind", ""))):
		selection_changed.emit(selection)
	fight_changed.emit()

func select_self() -> void:
	var old: int = shown
	shown = -1
	selection = {"kind": KIND_SELF, "id": -1, "title": "self", "word": "", "at": pick_now()}
	if old != -1:
		shown_changed.emit(old, -1)
	selection_changed.emit(selection)

func select_thing(kind: StringName, info: Dictionary) -> void:
	if kind == KIND_NONE:
		clear_selection()
		return
	if kind == KIND_SELF:
		select_self()
		return
	if kind == KIND_FIGURE:
		show(TypedRead.int_of(info, "id", -1))
		return
	var old: int = shown
	shown = -1
	selection = info.duplicate(true)
	selection["kind"] = kind
	selection["at"] = pick_now()
	if old != -1:
		shown_changed.emit(old, -1)
	selection_changed.emit(selection)

func clear_selection() -> void:
	var old: int = shown
	var had: bool = not selection.is_empty()
	shown = -1
	selection = {}
	if old != -1:
		shown_changed.emit(old, -1)
	if had or old != -1:
		selection_changed.emit(selection)

func on_room_changed() -> void:
	var raw_sel_kind: StringName = StringName(str(selection.get("kind", "")))
	if raw_sel_kind in [KIND_FIGURE, KIND_ROOM_ITEM, KIND_DOOR] or shown >= 0:
		clear_selection()
	if target_kind in [KIND_ROOM_ITEM, KIND_DOOR]:
		target_kind = KIND_NONE
		target_object = {}
		target_at = -INF
		target_changed.emit()

func shown_id() -> int:
	return shown if shown >= 0 and chars != null and chars.occupants.has(shown) else -1

func selection_kind() -> StringName:
	if selection.is_empty():
		return KIND_NONE
	var kind: StringName = StringName(str(selection.get("kind", "")))
	if kind == KIND_FIGURE and shown_id() < 0:
		return KIND_NONE
	return kind

func selection_word() -> String:
	var kind: StringName = selection_kind()
	if kind == KIND_NONE or kind == KIND_SELF:
		return ""
	if kind == KIND_FIGURE:
		var id: int = shown_id()
		return chars.exact_for(id) if chars != null and id >= 0 else ""
	return TypedRead.text(selection, "word")

func selection_title() -> String:
	var kind: StringName = selection_kind()
	if kind == KIND_NONE:
		return ""
	if kind == KIND_SELF:
		return "self"
	if kind == KIND_FIGURE:
		return title_of(shown_id())
	var title: String = TypedRead.text(selection, "title")
	return title if not title.is_empty() else TypedRead.text(selection, "word")

func selection_is_object() -> bool:
	return selection_kind() in [KIND_ROOM_ITEM, KIND_INVENTORY, KIND_EQUIPMENT, KIND_CONTAINER_ITEM]

func selection_is_door() -> bool:
	return selection_kind() == KIND_DOOR

func selection_container() -> String:
	return TypedRead.text(selection, "container") if selection_kind() == KIND_CONTAINER_ITEM else ""

func selection_thing_index() -> int:
	return TypedRead.int_of(selection, "thing", -1) if selection_kind() == KIND_ROOM_ITEM else -1

func selection_dir() -> String:
	return TypedRead.text(selection, "dir") if selection_kind() == KIND_DOOR else ""

func selection_at() -> float:
	return float(selection.get("at", -INF))

func is_ally_id(id: int) -> bool:
	if id < 0 or chars == null or not chars.occupants.has(id):
		return false
	var opp: int = opponent_id()
	return ActionFacts.about(chars, group, id, opp)["kind"] in ["ally", "follower", "self"] \
		or (sides != null and sides.with_us(chars, group, id, opp))

func selection_is_ally() -> bool:
	return selection_kind() == KIND_FIGURE and is_ally_id(shown_id())

func target_is_object() -> bool:
	return target_kind in [KIND_ROOM_ITEM, KIND_INVENTORY, KIND_EQUIPMENT]

func target_is_door() -> bool:
	return target_kind == KIND_DOOR

func target_thing_index() -> int:
	return TypedRead.int_of(target_object, "thing", -1) if target_kind == KIND_ROOM_ITEM else -1

func target_dir() -> String:
	return TypedRead.text(target_object, "dir") if target_kind == KIND_DOOR else ""

static func qualify_word(kind: StringName, raw: String) -> String:
	var clean: String = raw.strip_edges()
	if clean.is_empty():
		return ""
	if clean.begins_with("inventory.") or clean.begins_with("equipment.") or clean.begins_with("room.") or " " in clean:
		return clean
	if kind == KIND_ROOM_ITEM:
		return "room." + clean
	if kind == KIND_INVENTORY:
		return "inventory." + clean
	if kind == KIND_EQUIPMENT:
		return "equipment." + clean
	return clean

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
	if target_kind != KIND_NONE and target_kind != KIND_FIGURE:
		return -1
	if selected >= 0 and chars != null and chars.occupants.has(selected):
		return selected
	return -1 if lost else opponent_id()

func title_of(id: int) -> String:
	if id >= 0 and chars != null and chars.occupants.has(id):
		return RoomChars.title(chars.occupants[id])
	return ""

func target_title() -> String:
	if target_kind != KIND_NONE and target_kind != KIND_FIGURE:
		var obj_title: String = TypedRead.text(target_object, "title")
		return obj_title if not obj_title.is_empty() else TypedRead.text(target_object, "word")
	var title: String = title_of(target_id())
	if title.is_empty() and not lost and vitals != null:
		return RoomChars.title({"name": vitals.opponent()}) if not vitals.opponent().is_empty() else ""
	return title

func target_word() -> String:
	if target_kind != KIND_NONE and target_kind != KIND_FIGURE:
		return TypedRead.text(target_object, "word")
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
	if id == TARGET and target_kind != KIND_NONE and target_kind != KIND_FIGURE:
		return false
	var at: int = target_id() if id == TARGET else id
	if at < 0:
		if lost:
			aim_refused.emit(NO_TARGET_WORDS)
		return lost
	if aim_unsure(at):
		aim_refused.emit(CHANGED_WORDS)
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
		if chars != null and chars.labelled(label) < 0 and not (label_waits() and label_word == label):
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
		if word == _last_word or chars == null or chars.labelled(word) >= 0 or (label_waits() and label_word == word):
			continue
		if not chars.occupants.values().any(func(mob: Dictionary) -> bool: return RoomChars.answers_to(mob, word)):
			free.append(word)
	_last_word = "" if free.is_empty() else free[randi() % free.size()]
	return _last_word

func label_asked(command: String, press: CommandPress, id: int = target_id()) -> void:
	var words: PackedStringArray = command.split(" ", false)
	if words.size() == 3 and id >= 0:
		label_press = press
		label_word = words[2]
		label_id = id

func label_waits() -> bool:
	return label_press != null and label_press.waits()

func label_waiting() -> bool:
	if label_press == null:
		return false
	var on: int = chars.labelled(label_word) if chars != null else -1
	if on < 0 and label_press.waits():
		return true
	if on >= 0 and on != label_id:
		aim_refused.emit("Label %s went to %s" % [label_word, RoomChars.title(chars.occupants[on])])
	label_press = null
	return false

func command(verb: String) -> String:
	var word: String = target_word()
	return verb if word.is_empty() else "%s %s" % [verb, word]
