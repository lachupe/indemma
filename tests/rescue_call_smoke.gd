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
var bar: TargetBar
var calls: GroupCalls
var quick: QuickButtons
var model: ActionModel
var skills: KnownSkills

const GANDALF: int = 21
const SAM: int = 22
const TIPP: int = 23
const BOROMIR: int = 24
const GRISH: int = 25
const ORC: int = 51
const ORC2: int = 52
const M_GANDALF: int = 2
const M_SAM: int = 3

func _initialize() -> void:
	call_deferred("run")

func record(text: String) -> bool:
	sent.append(text)
	return true

func say(package: String, payload: Variant) -> void:
	for reader: Node in [vitals, modes, sheet, chars, group, feed]:
		reader.call("receive", package, payload)
	bar.refresh()

func heard(text: String, tag: String = "say") -> void:
	calls.speech({"tag": tag, "category": "communication", "text": text})

func labels() -> Array[String]:
	return quick.labels()

func asked() -> Array[String]:
	var out: Array[String] = []
	for label: String in quick.labels():
		if label.ends_with("· asked"):
			out.append(label)
	return out

func click(label: String) -> Array[String]:
	sent.clear()
	var at: int = quick.labels().find(label)
	if at >= 0:
		quick.buttons[at].pressed.emit()
	return sent.duplicate()

func later(seconds: float) -> void:
	clock_now += seconds
	quick.advance(seconds)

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
	for node: Node in [vitals, modes, sheet, chars, group, feed, director, occupants]:
		hud.add_child(node)
	occupants.bind(chars)
	director.bind(feed, vitals, chars, occupants, null)
	CombatGroup.bind_group(director, group)
	bar = hud.target
	hud.group.watch(group)
	var in_game: Callable = func() -> bool: return playing
	hud.bind_bars(director.targets, vitals, sheet, modes, group, record, SessionGate.playing_when(in_game))
	calls = hud.group_calls()
	calls.bind(hud.bindings, group, record, SessionGate.playing_when(in_game))
	calls.clock = func() -> float: return clock_now
	quick = hud.quick
	quick.set_process(false)
	quick.run = func(command: String, _values: Dictionary) -> void: Keys.dispatch(hud, command)
	say("Char.Vitals", {"hp": 100, "maxhp": 100, "mana": 50, "maxmana": 50, "mp": 90, "maxmp": 90})
	say("Group.Set", [
		{"id": 1, "name": "Tester", "type": "you", "mapid": 100, "hp-string": "fine"},
		{"id": M_GANDALF, "name": "Gandalf", "type": "ally", "mapid": 100, "leader": true, "hp-string": "fine"},
		{"id": M_SAM, "name": "Sam", "type": "ally", "mapid": 100, "hp-string": "fine"},
	])
	say("Room.Chars.Set", [
		{"id": GANDALF, "name": "*Gandalf*", "type": "ally", "position": "standing"},
		{"id": SAM, "name": "*Sam*", "type": "ally", "position": "standing"},
		{"id": TIPP, "name": "*Tipp*", "type": "ally", "position": "standing"},
		{"id": BOROMIR, "name": "*Boromir*", "type": "ally", "position": "standing"},
		{"id": GRISH, "name": "*Grishnakh*", "type": "enemy", "position": "standing"},
		{"id": ORC, "name": "an orc", "type": "npc", "position": "standing"},
		{"id": ORC2, "name": "a snaga", "type": "npc", "position": "standing"},
	])
	say("Room.Chars.Update", {"id": ORC2, "fighting": "you"})
	say("Char.Vitals", {"opponent": "a snaga", "opponent-hits": "hurt", "buffer": "you"})
	await settle(4)

func run() -> void:
	root.size = Vector2i(1366, 768)
	await build()
	await asking()
	await hurting()
	await searching()
	await fighting()
	await skilled()
	hud.queue_free()
	await settle(2)
	print("rescue call smoke " + ("FAILED" if failed else "OK"))
	end_test(1 if failed else 0)

func asking() -> void:
	sent.clear()
	heard("Sam says 'resc'")
	check(asked() == ["Rescue Sam · asked"] and calls.line_text() == "Sam: RESCUE", "a member's resc: %s, \"%s\"" % [labels(), calls.line_text()])
	check(sent.is_empty(), "hearing sends nothing: %s" % [sent])
	check(click("Rescue Sam · asked") == ["rescue sam"], "one click sends exactly `rescue sam`: %s" % [sent])
	check(click("Rescue Sam · asked").is_empty(), "and waits for MUME's answer: %s" % [sent])
	bar.pending.clear()
	later(GroupCalls.BANNER_SECONDS + 0.1)
	check(asked().is_empty(), "the pill lasts the banner's seconds: %s" % [labels()])
	heard("Gandalf says 'resc Tipp'")
	check(asked() == ["Rescue Tipp · asked"] and calls.banner_text() == "Gandalf: RESCUE Tipp", "resc Tipp from a member: %s, \"%s\"" % [labels(), calls.banner_text()])
	check(click("Rescue Tipp · asked") == ["rescue tipp"], "sends `rescue tipp`: %s" % [sent])
	bar.pending.clear()
	later(5.0)
	heard("Gandalf tells you 'rescue me'", "tell")
	check(asked() == ["Rescue Gandalf · asked"], "rescue me: %s" % [labels()])
	later(5.0)
	heard("Boromir says 'resc'")
	check(asked() == ["Rescue Boromir · asked"], "an ally of the same side in the room: %s" % [labels()])
	later(5.0)
	for text: String in ["Grishnakh says 'resc'", "Bilbo says 'resc'", "Gandalf says 'resc Grishnakh'", "Gandalf says 'resc Bilbo'",
			"Gandalf says 'flee Tipp'", "Gandalf says 'resc the troll'", "Boromir says 'flee'", "Gandalf says 'resc me?'"]:
		heard(text)
		check(asked().is_empty(), "\"%s\" offers nothing: %s" % [text, labels()])
	later(5.0)
	sent.clear()
	heard("Boromir says 'flee'")
	check(calls.line_text().is_empty() and calls.banner_text().is_empty(), "a stranger's other call is not shown")
	check(sent.is_empty(), "nothing sent without a click: %s" % [sent])

func hurting() -> void:
	sent.clear()
	say("Group.Update", {"id": M_SAM, "hp-string": "bad"})
	say("Room.Chars.Update", {"id": ORC, "fighting": SAM})
	await settle(2)
	check(bar.save.visible and labels().has("Rescue Sam · hurt"), "Save's pick is on the quick panel: %s" % [labels()])
	heard("Gandalf says 'resc'")
	check(labels() == ["Rescue Gandalf · asked", "Rescue Sam · hurt"], "both side by side, the asked one first: %s" % [labels()])
	check(sent.is_empty(), "still nothing sent: %s" % [sent])
	check(click("Rescue Sam · hurt") == ["rescue sam"], "the hurt one sends `rescue sam`: %s" % [sent])
	check(click("Rescue Gandalf · asked").is_empty(), "one rescue waits for MUME's answer at a time: %s" % [sent])
	bar.pending.clear()
	say("Group.Update", {"id": M_SAM, "hp-string": "fine"})
	await settle(2)
	check(not labels().has("Rescue Sam · hurt"), "gone when nobody is in danger: %s" % [labels()])
	later(GroupCalls.BANNER_SECONDS + 0.1)
	bar.pending.clear()
	await settle(2)
	check(labels() == ["Rescue Sam"], "fought but not low: a plain rescue: %s" % [labels()])
	sent.clear()
	check(click("Rescue Sam") == ["rescue sam"], "which sends `rescue sam`: %s" % [sent])
	bar.pending.clear()
	heard("Sam says 'resc'")
	await settle(2)
	check(labels() == ["Rescue Sam · asked"], "never a second button for one member: %s" % [labels()])
	later(GroupCalls.BANNER_SECONDS + 0.1)
	await settle(2)
	check(labels() == ["Rescue Sam"], "and the plain one returns: %s" % [labels()])
	say("Group.Update", {"id": M_SAM, "hp-string": "bad"})
	await settle(2)
	check(labels() == ["Rescue Sam · hurt"], "low, he has the hurt one alone: %s" % [labels()])
	say("Group.Update", {"id": M_SAM, "hp-string": "fine"})
	var pk := PkSwitch.new()
	hud.bind_pk(pk)
	pk.set_manual(true)
	await settle(2)
	check(labels().is_empty(), "PK takes every rescue button: %s" % [labels()])
	pk.set_manual(false)
	await settle(2)
	check(labels() == ["Rescue Sam"], "and they return: %s" % [labels()])
	say("Room.Chars.Update", {"id": ORC, "fighting": null})
	await settle(2)
	check(labels().is_empty(), "nobody fights him: no button: %s" % [labels()])

func searching() -> void:
	say("Room.Chars.Update", {"id": ORC, "fighting": SAM})
	await settle(2)
	var before: int = bar.fought_searches
	for count: int in range(5):
		bar.refresh()
	check(bar.fought_searches == before, "nothing changed, nothing searched: %d after %d" % [bar.fought_searches, before])
	say("Room.Chars.Update", {"id": ORC, "fighting": null})
	check(bar.fought_searches == before + 1 and bar.spared_now.is_empty(),
		"a changed `fighting` shows on the next refresh: %d searches, %s" % [bar.fought_searches - before, bar.spared_now])
	say("Room.Chars.Update", {"id": ORC, "fighting": SAM})
	check(bar.spared_now.size() == 1 and bar.saving.is_empty(), "fought and not low: %s, %s" % [bar.spared_now, bar.saving])
	before = bar.fought_searches
	say("Group.Update", {"id": M_SAM, "hp-string": "bad"})
	check(bar.fought_searches == before + 1 and int(bar.saving.get("id", -1)) == M_SAM and bar.spared_now.is_empty(),
		"a changed `hp-string` shows on the next refresh, in one search: %d, %s" % [bar.fought_searches - before, bar.saving])

func fighting() -> void:
	say("Group.Update", {"id": M_SAM, "hp-string": "fine"})
	say("Room.Chars.Update", {"id": ORC, "fighting": null})
	await settle(2)
	check(labels().is_empty(), "nobody fights: no button: %s" % [labels()])
	say("Room.Chars.Update", {"id": SAM, "fighting": ORC})
	await settle(2)
	check(labels() == ["Rescue Sam"], "Sam fights and nobody is on him: a button: %s" % [labels()])
	say("Group.Update", {"id": M_SAM, "hp-string": "bad"})
	await settle(2)
	check(bar.saving.is_empty() and labels() == ["Rescue Sam"], "low with nobody on him: the plain one, no hurt one: %s" % [labels()])
	say("Group.Update", {"id": M_SAM, "hp-string": "fine"})
	say("Room.Chars.Update", {"id": ORC2, "fighting": GANDALF})
	await settle(2)
	check(labels() == ["Rescue Gandalf"], "one somebody fights comes before one who only fights: %s" % [labels()])
	say("Room.Chars.Update", {"id": ORC2, "fighting": "you"})
	await settle(2)
	check(labels() == ["Rescue Sam"], "and Sam again: %s" % [labels()])

func skilled() -> void:
	skills = KnownSkills.new()
	hud.add_child(skills)
	model = ActionModel.new()
	model.clock = func() -> float: return clock_now
	model.report_path = test_path("rescue_call_reports.log")
	model.load_rules()
	hud.bind_actions(model, SessionGate.playing_when(func() -> bool: return playing))
	await learnt([])
	check(labels() == ["Rescue Sam"], "the skills not read: the button shows: %s" % [labels()])
	await learnt([{"name": "bash", "knowledge": "Fair"}])
	check(bar.spared_now.is_empty() and labels().is_empty(), "no rescue skill: no button: %s" % [labels()])
	await learnt([{"name": "rescue", "knowledge": "Fair"}])
	check(labels() == ["Rescue Sam"], "rescue learnt: the button again: %s" % [labels()])

func learnt(rows: Array) -> void:
	if not rows.is_empty():
		skills.receive(Protocol.MMAPPER_CHAR_SKILLS, {"rows": rows, "complete": true})
	model.update(ActionFacts.gather(vitals, modes, chars, group, sheet.affects, {"skills": skills}))
	bar.refresh()
	await settle(2)
