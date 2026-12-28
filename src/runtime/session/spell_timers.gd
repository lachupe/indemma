class_name SpellTimers
extends RefCounted

var clock := SessionClock.new()
var stored: Array[Dictionary] = []
var blinds: Dictionary[String, float] = {}
var charms: Dictionary[String, float] = {}
var sanct: Dictionary[int, Dictionary] = {}
var group: GroupState
var limits: Dictionary = TypedRead.dict(TypedRead.dict_of(JsonFile.read(MessagePlaces.TIMINGS_PATH)), "timers")

func watch(feed: CombatFeed, members: GroupState, room: RoomChars) -> void:
	group = members
	feed.stored.connect(on_store)
	feed.cast.connect(on_cast)
	feed.afflicted.connect(on_harm)
	feed.affect.connect(on_affect)
	feed.death.connect(on_death)
	room.occupants_reset.connect(clear_room)
	room.occupant_removed.connect(on_removed)
	group.member_updated.connect(on_member)
	group.member_left.connect(on_left)
	group.following.changed.connect(reconcile_charms)

func reconcile_charms() -> void:
	if charms.is_empty():
		return
	for entry: Dictionary in group.following.list():
		if entry.get("state") in [FollowersState.LEFT, FollowersState.DEAD]:
			charms.erase(RoomChars.bare_name(entry).to_lower())

func clear_room() -> void:
	blinds.clear()

func clear() -> void:
	stored.clear()
	blinds.clear()
	charms.clear()
	sanct.clear()

func duration(key: String, field: String = "seconds") -> float:
	return TypedRead.num(TypedRead.dict(limits, key), field, -1.0)

func on_store(phase: String, spell: String) -> void:
	match phase:
		"up":
			stored.append({"name": spell.to_lower(), "at": clock.seconds()})
		"down":
			if not stored.is_empty():
				stored.pop_front()
		"broken":
			for entry: Dictionary in stored:
				entry.at = -1.0

func on_cast(event: Dictionary) -> void:
	if TypedRead.text(event, "effect") != "stored" or TypedRead.text(event, "phase") != "started" or not CombatFeed.is_you(str(event.get("actor", ""))):
		return
	var spell: String = TypedRead.text(event, "detail").to_lower()
	if spell.is_empty() or spell == "stored":
		if not stored.is_empty():
			stored.pop_back()
			for entry: Dictionary in stored:
				entry.name = ""
				entry.at = -1.0
		return
	for candidate: String in [spell, ""]:
		for i: int in range(stored.size() - 1, -1, -1):
			if stored[i].name == candidate:
				stored.remove_at(i)
				return

func reconcile(list: Array) -> void:
	var remaining: Array[String] = []
	for value: Variant in list:
		if not value is String:
			return
		var text: String = str(value).strip_edges().to_lower()
		if text.begins_with(CharAffects.NOT_AN_EFFECT + " "):
			remaining.append(text.trim_prefix(CharAffects.NOT_AN_EFFECT + " ").strip_edges())
	var counts: Dictionary[String, int] = {}
	for entry: Dictionary in stored:
		counts[entry.name] = counts.get(entry.name, 0) + 1
	var kept: Array[Dictionary] = []
	for entry: Dictionary in stored:
		if entry.name in remaining:
			if counts[entry.name] > remaining.count(entry.name):
				entry.at = -1.0
			counts[entry.name] -= 1
			remaining.erase(entry.name)
			kept.append(entry)
	for name: String in remaining:
		kept.append({"name": name, "at": -1.0})
	stored = kept

func on_harm(who: String, state: String, _event: Dictionary) -> void:
	if state == "blind" and not who.is_empty() and not CombatFeed.is_you(who):
		blinds[who] = clock.seconds()

func on_affect(who: String, effect: String, phase: String, _event: Dictionary) -> void:
	if who.is_empty() or CombatFeed.is_you(who):
		return
	if effect in ["blind", "blindness"] and phase == "down":
		blinds.erase(who)
	if effect == "charm":
		who = RoomChars.bare_name({"name": who}).to_lower()
		if phase == "down":
			charms.erase(who)
		elif phase in ["up", "refresh"]:
			charms[who] = clock.seconds()
	if effect != "sanctuary" or group == null:
		return
	var ids: Array[int] = []
	for id: int in group.members:
		var member: Dictionary = group.members[id]
		if not GroupState.is_you(member) and RoomChars.bare_name(member).to_lower() == RoomChars.bare_name({"name": who}).to_lower():
			ids.append(id)
	if ids.size() == 1:
		if phase == "down":
			sanct.erase(ids[0])
		else:
			sanct[ids[0]] = {"name": group.members[ids[0]].get("name"), "at": clock.seconds()}

func on_member(id: int, member: Dictionary, changed: PackedStringArray) -> void:
	if "name" in changed or ("sanctuary" in changed and (not TypedRead.flag(member, "sanctuary")
			or (sanct.has(id) and clock.seconds() - float(sanct[id].at) > 5.0))):
		sanct.erase(id)

func on_left(id: int, _member: Dictionary) -> void:
	sanct.erase(id)

func on_removed(_id: int, mob: Dictionary) -> void:
	for who: String in blinds.keys():
		if RoomChars.bare_name({"name": who}).to_lower() == RoomChars.bare_name(mob).to_lower():
			blinds.erase(who)

func on_death(event: Dictionary) -> void:
	var who: String = TypedRead.text(event, "actor")
	if CombatFeed.is_you(who):
		clear()
	else:
		on_removed(-1, {"name": who})
		charms.erase(RoomChars.bare_name({"name": who}).to_lower())

static func span(seconds: float) -> String:
	var total: int = maxi(0, ceili(seconds))
	return "%d:%02d" % [floori(total / 60.0), total % 60]

static func estimate(seconds: float) -> String:
	return "~" + span(seconds) if seconds > 0 else "overdue"

func sanctuary(id: int, seconds: float) -> String:
	if not is_instance_valid(group) or not group.members.has(id):
		return ""
	var member: Dictionary = group.members[id]
	if not TypedRead.flag(member, "sanctuary") or GroupState.is_you(member):
		return ""
	var observed: Dictionary = sanct.get(id, {})
	if seconds <= 0 or observed.is_empty() or observed.name != member.get("name"):
		return "active"
	return estimate(seconds - (clock.seconds() - float(observed.at)))

func others(seconds: float) -> PackedStringArray:
	var rows: PackedStringArray = []
	var at: float = clock.seconds()
	if is_instance_valid(group):
		for id: int in group.members:
			var text: String = sanctuary(id, seconds)
			if not text.is_empty():
				rows.append("Sanctuary · %s  %s" % [RoomChars.bare_name(group.members[id]), text])
	for who: String in blinds.keys():
		var left: float = duration("blinded target") - (at - blinds[who])
		if left > 0:
			rows.append("Blind · %s  %s" % [who, estimate(left)])
		else:
			blinds.erase(who)
	for who: String in charms.keys():
		var age: float = at - charms[who]
		if age < duration("follower", "most_seconds"):
			rows.append("Charm · %s  %s elapsed" % [who, span(age)])
		else:
			charms.erase(who)
	for entry: Dictionary in stored:
		var label: String = entry.name if not str(entry.name).is_empty() else "unknown spell"
		var left: float = duration("stored spell") - (at - float(entry.at))
		rows.append("Stored · %s  %s" % [label, estimate(left) if entry.at >= 0 and duration("stored spell") > 0 else "time unknown"])
	return rows
