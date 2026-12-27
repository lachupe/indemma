# tier: fast
extends "res://tests/test_support.gd"

const Keys = preload("res://tests/hud_keys_support.gd")

var failed: bool = false
var sent: Array[String] = []
var playing: bool = true
var clock_now: float = 100.0

var hud: Hud
var vitals: CharVitals
var modes: CharModes
var sheet: CharSheet
var chars: RoomChars
var group: GroupState
var feed: CombatFeed
var director: CombatDirector
var occupants: RoomOccupants
var pk: PkSwitch
var intel: SkillIntelState
var dialogs: TextDialogs
var bar: TargetBar
var calls: GroupCalls
var quick: QuickButtons

const GANDALF: int = 21
const SAM: int = 22
const TIPP: int = 23
const GRISH: int = 25
const ORC: int = 51
const ORC2: int = 52
const M_GANDALF: int = 2
const M_SAM: int = 3

func _initialize() -> void:
	run.call_deferred()

func record(text: String) -> bool:
	sent.append(text)
	return true

func say(package: String, payload: Variant) -> void:
	vitals.receive(package, payload)
	modes.receive(package, payload)
	sheet.receive(package, payload)
	chars.receive(package, payload)
	group.receive(package, payload)
	feed.receive(package, payload)
	bar.refresh()
	calls.offers.tick(hud)

func heard(text: String, tag: String = "say") -> void:
	calls.speech({"tag": tag, "category": "communication", "text": text})

func asked() -> Array[String]:
	var out: Array[String] = []
	for label: String in quick.labels():
		if label.ends_with("· asked"):
			out.append(label)
	return out

func hurt() -> Array[String]:
	var out: Array[String] = []
	for label: String in quick.labels():
		if label.ends_with("· hurt"):
			out.append(label)
	return out

func hit() -> Array[String]:
	var out: Array[String] = []
	for label: String in quick.labels():
		if label.ends_with("· hit"):
			out.append(label)
	return out

func run_rescue(args: String) -> Array[String]:
	sent.clear()
	bar.pending.clear()
	Keys.dispatch(hud, "#rescue" if args.is_empty() else "#rescue " + args)
	return sent.duplicate()

func build() -> void:
	hud = Hud.new()
	root.add_child(hud)
	hud.attach(ConsolePanel.new(), [])
	vitals = CharVitals.new()
	modes = CharModes.new()
	sheet = CharSheet.new()
	chars = RoomChars.new()
	group = GroupState.new()
	feed = CombatFeed.new()
	director = CombatDirector.new()
	occupants = RoomOccupants.new()
	pk = PkSwitch.new()
	for node: Node in [vitals, modes, sheet, chars, group, feed, director, occupants]:
		hud.add_child(node)
	occupants.bind(chars)
	director.bind(feed, vitals, chars, occupants, null)
	CombatGroup.bind_group(director, group)
	pk.watch(vitals, chars)
	bar = hud.target
	hud.group.watch(group)
	var in_game: Callable = func() -> bool: return playing
	hud.bind_bars(director.targets, vitals, sheet, modes, group, record, SessionGate.playing_when(in_game))
	calls = hud.group_calls()
	calls.bind(hud.bindings, group, record, SessionGate.playing_when(in_game))
	calls.clock = func() -> float: return clock_now
	hud.bind_pk(pk)
	intel = SkillIntelState.new()
	var readers := SessionReaders.new()
	readers.pk_switch = pk
	readers.skill_intel = intel
	var contexts := Contexts.new()
	contexts.ui.hud = hud
	contexts.session.readers = readers
	dialogs = TextDialogs.new()
	dialogs.bind_contexts(contexts)
	hud.add_child(dialogs)
	quick = hud.quick
	quick.set_process(false)
	quick.run = func(command: String, _values: Dictionary) -> void: Keys.dispatch(hud, command)
	say("Char.Vitals", {"hp": 100, "maxhp": 100, "mana": 50, "maxmana": 50, "mp": 90, "maxmp": 90})
	say("Group.Set", [
		{"id": 1, "name": "Tester", "type": "you", "mapid": 100, "hp-string": "fine"},
		{"id": M_GANDALF, "name": "Gandalf", "type": "ally", "mapid": 100, "leader": true, "hp-string": "fine"},
		{"id": M_SAM, "name": "Sam", "type": "ally", "mapid": 100, "hp-string": "bad"},
	])
	say("Room.Chars.Set", [
		{"id": GANDALF, "name": "*Gandalf*", "type": "ally", "position": "standing"},
		{"id": SAM, "name": "*Sam*", "type": "ally", "position": "standing"},
		{"id": TIPP, "name": "*Tipp*", "type": "ally", "position": "standing"},
		{"id": GRISH, "name": "*Grishnakh*", "type": "enemy", "position": "standing"},
		{"id": ORC, "name": "an orc", "type": "npc", "position": "standing"},
		{"id": ORC2, "name": "a snaga", "type": "npc", "position": "standing"},
	])
	say("Room.Chars.Update", {"id": ORC, "fighting": SAM})
	say("Room.Chars.Update", {"id": ORC2, "fighting": "you"})
	say("Char.Vitals", {"opponent": "a snaga", "opponent-hits": "hurt", "buffer": "you"})
	await settle(4)

func run() -> void:
	root.size = Vector2i(1366, 768)
	await build()
	await manual_toggle_and_helpers()
	await player_fight_auto_switch()
	hud.queue_free()
	await settle(2)
	await session_end_frees_the_switch()
	print("pk switch smoke " + ("FAILED" if failed else "OK"))
	end_test(1 if failed else 0)

func manual_toggle_and_helpers() -> void:
	var registered: Array[StringName] = pk.registered_features()
	check(&"save_pick" in registered and &"heard_rescue" in registered and &"pursue_helper" in registered,
		"client-computed helpers register with PkSwitch: %s" % [registered])
	check(not pk.active() and hud.pk_pill != null and not hud.pk_pill.visible, "PK switch starts off and HUD indicator is hidden")
	check(bar.save.visible and hurt() == ["Rescue Sam · hurt"], "PK off: Save pick and hurt quick button show: %s" % [quick.labels()])
	check(run_rescue("worst") == ["rescue sam"], "PK off: #rescue worst picks Sam: %s" % [sent])
	heard("Gandalf says 'resc Tipp'")
	check(asked() == ["Rescue Tipp · asked"], "PK off: heard rescue call raises asked button: %s" % [quick.labels()])
	intel.hunting_changed.emit(true, {"target": "an orc", "direction": "north"})
	check(dialogs.track_pill.visible, "PK off: TrackPill pursue helper shows while hunting")

	var reply_on: PkSwitch.Reply = pk.run_command("on")
	hud.layout()
	await settle(2)
	check(not reply_on.bad and pk.active() and pk.manual and hud.pk_pill.visible and hud.pk_pill.text == PkPill.LABEL,
		"#pk on turns PK active and shows PK pill")
	check(hud.pk_pill.size.x >= HudStyle.HIT - 0.5 and hud.pk_pill.size.y >= HudStyle.HIT - 0.5,
		"PK pill meets 24x24 hit target floor: %s" % [hud.pk_pill.size])
	check(hud.pk_pill.tooltip_text == PkPill.TOOLTIP_MANUAL, "manual PK pill shows manual tooltip: %s" % hud.pk_pill.tooltip_text)
	check(not dialogs.track_pill.visible, "PK on: TrackPill pursue helper is suppressed")
	check(not bar.save.visible and bar.saving.is_empty(), "PK on: Save button hidden and candidate cleared")
	check(bar.fought.is_empty() and hit().is_empty(), "PK on: a member merely hit is not offered: %s" % [quick.labels()])
	check(hurt().is_empty() and asked().is_empty(), "PK on: hurt and asked quick buttons cleared: %s" % [quick.labels()])
	check(run_rescue("worst") == ["rescue"], "PK on: #rescue worst falls back to bare rescue: %s" % [sent])
	heard("Sam says 'resc'")
	check(asked().is_empty(), "PK on: heard rescue call is suppressed: %s" % [quick.labels()])

	hud.pk_pill.pressed.emit()
	check(not pk.active() and not hud.pk_pill.visible, "clicking PK pill toggles manual PK off and hides pill")
	check(dialogs.track_pill.visible, "PK off again: TrackPill pursue helper restores")
	check(bar.save.visible and hurt() == ["Rescue Sam · hurt"], "PK off again: Save pick returns: %s" % [quick.labels()])
	check(run_rescue("worst") == ["rescue sam"], "PK off again: #rescue worst picks Sam again: %s" % [sent])

	var reply_bad: PkSwitch.Reply = pk.run_command("invalid")
	check(reply_bad.bad, "unknown #pk argument reports error")

func player_fight_auto_switch() -> void:
	check(not pk.auto and not pk.active(), "NPC fight does not trigger PK auto switch")
	say("Room.Chars.Update", {"id": GRISH, "fighting": "you"})
	say("Char.Vitals", {"opponent": "*Grishnakh*", "opponent-hits": "fine", "buffer": "you"})
	hud.layout()
	await settle(2)
	check(pk.auto and pk.active() and hud.pk_pill.visible, "player fight turns PK auto on and shows HUD pill")
	check(hud.pk_pill.tooltip_text == PkPill.TOOLTIP_AUTO, "auto PK pill shows auto tooltip: %s" % hud.pk_pill.tooltip_text)
	check(not dialogs.track_pill.visible, "player fight suppresses TrackPill pursue helper")
	check(not bar.save.visible and hurt().is_empty(), "player fight hides Save pick and hurt button")
	check(run_rescue("worst") == ["rescue"], "player fight: #rescue worst falls back to bare rescue: %s" % [sent])
	clock_now += 10.0
	heard("Sam says 'resc'")
	check(asked().is_empty(), "player fight suppresses heard-call rescue pill: %s" % [quick.labels()])
	pk.run_command("off")
	check(pk.active() and pk.auto, "#pk off keeps PK active while player fight continues")

	say("Room.Chars.Update", {"id": GRISH, "fighting": null})
	say("Char.Vitals", {"opponent": "", "opponent-hits": "", "buffer": ""})
	check(not pk.auto and not pk.active() and not hud.pk_pill.visible, "ending player fight turns PK auto off and hides HUD pill")
	check(dialogs.track_pill.visible, "after player fight ends, TrackPill pursue helper restores")
	check(bar.save.visible and hurt() == ["Rescue Sam · hurt"], "after player fight ends, Save pick returns: %s" % [quick.labels()])

	say("Room.Chars.Update", {"id": GRISH, "fighting": "you"})
	check(pk.auto and pk.active(), "Room.Chars-only fights_you triggers PK auto without Char.Vitals opponent")
	say("Room.Chars.Update", {"id": GRISH, "fighting": null})
	check(not pk.auto and not pk.active(), "clearing Room.Chars fights_you turns PK auto off")

	say("Char.Vitals", {"opponent": "Grishnakh", "opponent-hits": "fine", "buffer": "you"})
	check(pk.auto and pk.active(), "non-starred Char.Vitals opponent matching a Room.Chars player triggers PK auto")
	say("Char.Vitals", {"opponent": "", "opponent-hits": "", "buffer": ""})
	check(not pk.auto and not pk.active(), "clearing non-starred player opponent turns PK auto off")

	say("Char.Vitals", {"opponent": "*an Elf*", "opponent-hits": "fine", "buffer": "you"})
	check(pk.auto and pk.active(), "asterisk player opponent in Char.Vitals triggers PK auto")
	say("Char.Vitals", {"opponent": "", "opponent-hits": "", "buffer": ""})
	check(not pk.auto and not pk.active(), "clearing Char.Vitals opponent turns PK auto off")

	say("Group.Update", {"id": M_SAM, "hp-string": "fine"})
	check(hit() == ["Rescue Sam · hit"], "a member hit by a creature is offered with PK off: %s" % [quick.labels()])
	pk.run_command("on")
	check(hit().is_empty() and bar.fought.is_empty(), "#pk on takes the hit offer away: %s" % [quick.labels()])
	pk.run_command("off")
	check(hit() == ["Rescue Sam · hit"], "#pk off brings it back: %s" % [quick.labels()])
	say("Room.Chars.Update", {"id": ORC, "fighting": null})
	say("Room.Chars.Update", {"id": GRISH, "fighting": SAM})
	check(not pk.active() and hit().is_empty(), "a member hit by an enemy player is a player fight: no offer: %s" % [quick.labels()])
	say("Room.Chars.Update", {"id": GRISH, "fighting": null})

	pk.set_manual(true)
	pk.forget()
	check(not pk.active() and not hud.pk_pill.visible, "forget clears PK switch state")

func session_end_frees_the_switch() -> void:
	var kept: Array[int] = [0]
	check(not PkSwitch.holds_nothing(func() -> void: kept[0] += 1), "the switch refuses a lambda")
	check(not PkSwitch.holds_nothing(say.bind(null)), "the switch refuses a bound Callable")
	check(PkSwitch.holds_nothing(build), "the switch takes a plain method")
	var held: Dictionary[String, WeakRef] = await session_built_and_dropped()
	await settle(3)
	for what: String in held:
		check(held[what].get_ref() == null, "the session ended: the %s is freed" % what)

func session_built_and_dropped() -> Dictionary[String, WeakRef]:
	var host := Node.new()
	root.add_child(host)
	var readers := SessionReaders.build(ReactionRules.shipped())
	for member: Object in readers.members():
		if member is Node:
			host.add_child(member as Node)
	var screen := Hud.new()
	host.add_child(screen)
	screen.attach(ConsolePanel.new(), [])
	screen.bind_pk(readers.pk_switch)
	var contexts := Contexts.new()
	contexts.ui.hud = screen
	contexts.session.readers = readers
	var texts := TextDialogs.new()
	texts.bind_contexts(contexts)
	screen.add_child(texts)
	await settle(2)
	var registered: Array[StringName] = readers.pk_switch.registered_features()
	check(registered.size() == 4, "the session's HUD registers its four PK features: %s" % [registered])
	for feature: StringName in readers.pk_switch.features:
		check(PkSwitch.holds_nothing(readers.pk_switch.features[feature]), "%s registers a plain method" % feature)
	var held: Dictionary[String, WeakRef] = {
		"readers": weakref(readers),
		"PK switch": weakref(readers.pk_switch),
		"rescue offers": weakref(screen.group_calls().offers),
	}
	host.queue_free()
	return held
