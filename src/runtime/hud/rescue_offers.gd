class_name RescueOffers
extends RefCounted

const ASKED: String = "Rescue %s · asked"
const HURT: String = "Rescue %s · hurt"
const FOUGHT: String = "Rescue %s"
const RESCUE: String = "#rescue"
const WORST: String = "worst"

var asked_label: String = ""
var hurt_label: String = ""
var fought_label: String = ""
var asked_occupant: int = -1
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
	asked_occupant = id
	return label

func tick(hud: Hud) -> void:
	if hud == null or hud.target == null:
		return
	if pk_active():
		if not asked_label.is_empty():
			hud.quick.take(asked_label)
			asked_label = ""
		if not hurt_label.is_empty():
			hud.quick.take(hurt_label)
			hurt_label = ""
		offer_fought(hud, {})
		return
	offer_hurt(hud)
	offer_fought(hud, unasked(hud))

func offer_hurt(hud: Hud) -> void:
	var one: Dictionary = hud.target.saving if hud.target.save.visible else {}
	var label: String = "" if one.is_empty() else HURT % str(one["title"])
	if label == hurt_label and (label.is_empty() or hud.quick.entry_of(label) != null):
		return
	if label.is_empty():
		hud.quick.take(hurt_label)
	else:
		hud.quick.put(label, "%s %s" % [RESCUE, WORST], QuickButtons.PRIORITY_MOST - 1, INF, {}, hurt_label)
	hurt_label = label

func unasked(hud: Hud) -> Dictionary:
	if hud.target.gate == null or not hud.target.gate.playing():
		return {}
	var asked_stands: bool = hud.quick.entry_of(asked_label) != null
	var first: Dictionary = {}
	var kept: Dictionary = {}
	for one: Dictionary in hud.target.spared_now:
		if asked_stands and int(one["occupant"]) == asked_occupant:
			continue
		if FOUGHT % str(one["title"]) == fought_label:
			kept = one
		if first.is_empty():
			first = one
	if not kept.is_empty() and (bool(kept["attacked"]) or not bool(first["attacked"])):
		return kept
	return first

func offer_fought(hud: Hud, one: Dictionary) -> void:
	var label: String = "" if one.is_empty() else FOUGHT % str(one["title"])
	var line: String = "" if one.is_empty() else "%s %s" % [RESCUE, one["word"]]
	var stands: QuickButtons.Entry = hud.quick.entry_of(fought_label)
	if label == fought_label and (label.is_empty() or (stands != null and stands.command == line)):
		return
	if label.is_empty():
		hud.quick.take(fought_label)
	else:
		hud.quick.put(label, line, QuickButtons.PRIORITY_MOST - 2, INF, {}, fought_label)
	fought_label = label
