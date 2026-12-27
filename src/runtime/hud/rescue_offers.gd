class_name RescueOffers
extends RefCounted

const ASKED: String = "Rescue %s · asked"
const HURT: String = "Rescue %s · hurt"
const HIT: String = "Rescue %s · hit"
const RESCUE: String = "#rescue"
const WORST: String = "worst"

var asked_label: String = ""
var hurt_label: String = ""
var hit_label: String = ""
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

func asked(hud: Hud, caller: String, named: String, seconds: float) -> String:
	if pk_active():
		return ""
	var chars: RoomChars = chars_of(hud)
	var id: int = in_room(chars, caller if named.is_empty() or named.to_lower() == "me" else named)
	if id < 0 or not hud.target.is_ally(chars.occupants[id]):
		return ""
	var word: String = chars.target_for(id)
	if word.is_empty():
		return ""
	var label: String = ASKED % RoomChars.title(chars.occupants[id])
	if not asked_label.is_empty() and asked_label != label:
		hud.quick.take(asked_label)
	hud.quick.put(label, "%s %s" % [RESCUE, word], QuickButtons.PRIORITY_MOST, seconds)
	asked_label = label
	return label

func tick(hud: Hud) -> void:
	if hud == null or hud.target == null:
		return
	var off: bool = pk_active()
	if off and not asked_label.is_empty():
		hud.quick.take(asked_label)
		asked_label = ""
	var hurt: Dictionary = hud.target.saving if hud.target.save.visible and not off else {}
	hurt_label = stand(hud, hurt_label, "" if hurt.is_empty() else HURT % str(hurt["title"]), "%s %s" % [RESCUE, WORST], QuickButtons.PRIORITY_MOST - 1)
	var hit: Dictionary = {} if off else hud.target.fought
	if not hit.is_empty() and hud.quick.entry_of(ASKED % str(hit["title"])) != null:
		hit = {}
	hit_label = stand(hud, hit_label, "" if hit.is_empty() else HIT % str(hit["title"]), "%s %s" % [RESCUE, hit.get("word", "")], QuickButtons.PRIORITY_MOST - 2)

static func stand(hud: Hud, before: String, label: String, command_line: String, priority: int) -> String:
	if label.is_empty():
		if not before.is_empty():
			hud.quick.take(before)
		return ""
	var entry: QuickButtons.Entry = hud.quick.entry_of(label)
	if label != before or entry == null or entry.command != command_line:
		hud.quick.put(label, command_line, priority, INF, {}, before)
	return label
