class_name RescueOffers
extends RefCounted

const ASKED: String = "Rescue %s · asked"
const HURT: String = "Rescue %s · hurt"
const FOUGHT: String = "Rescue %s"
const RESCUE: String = "#rescue"
const WORST: String = "worst"
const MEMBER_KEY: String = "rescue:%d"
const STRANGER_KEY: String = "rescue:room:%d"
const KEY_PREFIX: String = "rescue:"
const MOST_SHOWN: int = 3
const ESCAPE: String = "Escape"
const ESCAPE_COMMAND: String = "escape"
const ESCAPE_KEY: String = "escape"

var asks: Dictionary[String, Dictionary] = {}
var pk_switch: PkSwitch = null
var shown_on: Hud = null

func bind_pk(switch: PkSwitch, hud: Hud) -> void:
	pk_switch = switch
	shown_on = hud
	if pk_switch != null:
		pk_switch.register(&"heard_rescue", _on_pk_changed)
	tick(hud)

func _on_pk_changed(_on: bool) -> void:
	tick(shown_on)

func pk_active() -> bool:
	return pk_switch != null and pk_switch.active()

static func command(bar: TargetBar, args: String) -> void:
	if bar == null:
		return
	var word: String = args.strip_edges()
	if word.is_empty():
		bar.key_rescue()
	elif word == WORST:
		bar.press_save()
	else:
		var member: int = bar.group.member_called(word) if bar.group != null else 0
		bar.request_rescue(word, member if member != 0 else -1, TargetBar.rescue_about())

static func chars_of(hud: Hud) -> RoomChars:
	if hud == null or hud.target == null or hud.target.targets == null:
		return null
	return hud.target.targets.chars

static func in_room(chars: RoomChars, name: String) -> int:
	var wanted: String = RoomOccupants.match_name(name)
	if chars == null or wanted.is_empty():
		return -1
	for id: int in chars.order:
		var given: String = RoomOccupants.who(chars.occupants.get(id, {}))
		if given == wanted or given.begins_with(wanted + " "):
			return id
	if wanted.contains(" "):
		return -1
	for id: int in chars.order:
		if chars.occupants.has(id) and RoomChars.answers_to(chars.occupants[id], wanted):
			return id
	return -1

func ally_here(hud: Hud, name: String) -> bool:
	var chars: RoomChars = chars_of(hud)
	var id: int = in_room(chars, name)
	return id >= 0 and hud.target.is_ally(chars.occupants[id])

func asked(hud: Hud, caller: String, named: String, seconds: float) -> void:
	if pk_active():
		return
	var chars: RoomChars = chars_of(hud)
	var id: int = in_room(chars, caller if named.is_empty() or named.to_lower() == "me" else named)
	if id < 0 or not hud.target.is_ally(chars.occupants[id]):
		return
	var word: String = chars.target_for(id)
	if word.is_empty():
		return
	var member: int = member_at(hud, chars, id)
	var key: String = MEMBER_KEY % member if member != 0 else STRANGER_KEY % id
	asks[key] = {"member": member, "occupant": id, "title": RoomChars.title(chars.occupants[id]), "word": word,
		"until": hud.group_calls().now() + seconds}
	tick(hud)

static func member_at(hud: Hud, chars: RoomChars, occupant: int) -> int:
	var group: GroupState = hud.target.group
	if group == null:
		return 0
	var own: int = group.own_figures(chars).get(occupant, 0)
	return own if own != 0 else group.member_called(str(chars.occupants[occupant].get("name", "")))

func tick(hud: Hud) -> void:
	if hud == null or hud.target == null:
		return
	var playing: bool = hud.target.gate != null and hud.target.gate.playing()
	var offering: bool = playing and not pk_active()
	if not offering:
		asks.clear()
	var wanted: Dictionary = wanted_now(hud) if offering else {}
	for entry: QuickButtons.Entry in hud.quick.entries.duplicate():
		if entry.owned and entry.key.begins_with(KEY_PREFIX) and not wanted.has(entry.key):
			hud.quick.take(entry.key)
	for key: String in wanted:
		offer(hud.quick, key, wanted[key])
	offer_escape(hud, offering)

func wanted_now(hud: Hud) -> Dictionary:
	var found: Dictionary = {}
	var chars: RoomChars = chars_of(hud)
	var at: float = hud.group_calls().now()
	for key: String in asks.keys():
		var one: Dictionary = asks[key]
		if at >= float(one["until"]):
			asks.erase(key)
			continue
		if not follow(hud, chars, one):
			asks.erase(key)
			continue
		found[key] = wish(ASKED, one, QuickButtons.PRIORITY_MOST)
	var saved: Dictionary = hud.target.saving if hud.target.save.visible else {}
	if not saved.is_empty() and not found.has(MEMBER_KEY % int(saved["id"])):
		found[MEMBER_KEY % int(saved["id"])] = wish(HURT, saved, QuickButtons.PRIORITY_MOST - 1)
	var holding: Array[Dictionary] = []
	var arriving: Array[Dictionary] = []
	for one: Dictionary in hud.target.rescuable_now:
		var key: String = MEMBER_KEY % int(one["id"])
		if not found.has(key):
			(holding if hud.quick.entry_of(key) != null else arriving).append(one)
	for one: Dictionary in holding + arriving:
		if found.size() >= MOST_SHOWN:
			break
		found[MEMBER_KEY % int(one["id"])] = wish(FOUGHT, one, QuickButtons.PRIORITY_RESCUE)
	return found

static func follow(hud: Hud, chars: RoomChars, one: Dictionary) -> bool:
	if chars == null:
		return false
	if not chars.occupants.has(int(one["occupant"])) and int(one["member"]) != 0:
		var own: Dictionary[int, int] = hud.target.group.own_figures(chars)
		for occupant: int in own:
			if own[occupant] == int(one["member"]):
				one["occupant"] = occupant
	if not chars.occupants.has(int(one["occupant"])):
		return false
	var word: String = chars.target_for(int(one["occupant"]))
	if not word.is_empty():
		one["word"] = word
	return true

static func wish(wording: String, one: Dictionary, priority: int) -> Dictionary:
	return {"label": wording % str(one["title"]), "line": "%s %s" % [RESCUE, one["word"]], "priority": priority}

static func offer(quick: QuickButtons, key: String, wanted: Dictionary) -> void:
	var priority: int = wanted["priority"]
	var old: QuickButtons.Entry = quick.entry_of(key)
	if old != null and old.label == wanted["label"] and old.command == wanted["line"] and old.priority == priority:
		return
	if old == null and quick.entries.size() >= QuickButtons.MOST and quick.ranked()[-1].priority >= priority:
		return
	quick.put(wanted["label"], wanted["line"], priority, INF, {}, key)

func offer_escape(hud: Hud, offering: bool) -> void:
	var old: QuickButtons.Entry = hud.quick.entry_of(ESCAPE_KEY)
	if not offering or not can_escape(hud.doors.facts()):
		if old != null and old.owned:
			hud.quick.take(ESCAPE_KEY)
		return
	if old == null and hud.quick.entries.size() < QuickButtons.MOST and hud.quick.entry_of(ESCAPE) == null:
		hud.quick.put(ESCAPE, ESCAPE_COMMAND, QuickButtons.PRIORITY_ESCAPE, INF, {}, ESCAPE_KEY)

static func can_escape(facts: ActionFacts) -> bool:
	return facts != null and facts.fighting == ActionFacts.YES and facts.pinned == ActionFacts.YES \
		and int(facts.requires([{"skill": "escape"}])["answer"]) == ActionFacts.YES
