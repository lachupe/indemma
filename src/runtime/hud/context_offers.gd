class_name ContextOffers
extends RefCounted

const ESCAPE: String = "Escape"
const ESCAPE_NEEDS: Array[Dictionary] = [{"skill": "escape"}]
const ESCAPE_PRIORITY: int = QuickButtons.PRIORITY_USUAL + 1
const DOOR_PRIORITIES: Dictionary[String, int] = {"open": 4, "close": 4, "unlock": 4, "call": 3, "say_open": 3, "pick": 2, "lock": 1}

class Offer:
	var label: String = ""
	var command: String = ""
	var priority: int = 0

	func _init(shown: String, line: String, rank: int) -> void:
		label = shown
		command = line
		priority = rank

var pk_switch: PkSwitch = null
var shown_on: Hud = null
var stood: Dictionary[String, QuickButtons.Entry] = {}
var _wanted: Array[Offer] = []
var _seen: String = ""

func bind_pk(switch: PkSwitch, hud: Hud) -> void:
	pk_switch = switch
	shown_on = hud
	if pk_switch != null:
		pk_switch.register(&"context_offers", _on_pk_changed)
	tick(hud)

func _on_pk_changed(_on: bool) -> void:
	tick(shown_on)

func pk_active() -> bool:
	return pk_switch != null and pk_switch.active()

func wanted(hud: Hud) -> Array[Offer]:
	var found: Array[Offer] = []
	if pk_active() or not hud.doors.playing() or hud.doors.facts() == null:
		return found
	var facts: ActionFacts = hud.doors.facts()
	if facts.fighting == ActionFacts.YES and facts.pinned == ActionFacts.YES and int(facts.requires(ESCAPE_NEEDS)["answer"]) == ActionFacts.YES:
		found.append(Offer.new(ESCAPE, "escape", ESCAPE_PRIORITY))
	for one: Dictionary in hud.doors.offered():
		found.append(Offer.new(str(one["label"]), str(one["command"]), DOOR_PRIORITIES[str(one["key"])]))
	return found

func tick(hud: Hud) -> void:
	if hud == null or hud.doors == null:
		return
	var model: ActionModel = hud.doors.model
	var seen: String = "|".join(PackedStringArray([str(pk_active()), str(hud.doors.playing()), str(model.revision if model != null else -1),
		hud.doors.selection_text(), str(hud.doors.guards_here())]))
	if seen != _seen:
		_seen = seen
		_wanted = wanted(hud)
		drop_gone(hud)
	for offer: Offer in _wanted:
		stand(hud, offer)

func drop_gone(hud: Hud) -> void:
	for label: String in stood.keys():
		var entry: QuickButtons.Entry = stood[label]
		if _wanted.any(func(offer: Offer) -> bool: return offer.label == label and offer.command == entry.command):
			continue
		stood.erase(label)
		if hud.quick.entry_of(label) == entry:
			hud.quick.take(label)

func stand(hud: Hud, offer: Offer) -> void:
	if hud.quick.entry_of(offer.label) != null:
		return
	if hud.quick.entries.size() >= QuickButtons.MOST and hud.quick.standing()[-1].priority >= offer.priority:
		return
	if hud.quick.put(offer.label, offer.command, offer.priority):
		stood[offer.label] = hud.quick.entry_of(offer.label)
