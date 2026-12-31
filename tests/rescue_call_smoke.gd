# tier: fast
extends "res://tests/test_support.gd"

const Answers = preload("res://tests/command_answer_support.gd")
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
const COOK: int = 61
const M_GANDALF: int = 2
const M_SAM: int = 3

func _initialize() -> void:
	call_deferred("run")

func record(text: String) -> bool:
	sent.append(text)
	Answers.enrol(text)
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
	await click_quick(quick, label)
	return sent.duplicate()

func tap(label: String) -> Array[String]:
	await settle(4)
	sent.clear()
	var at: int = quick.labels().find(label)
	if at >= 0:
		quick.buttons[at].pressed.emit()
	return sent.duplicate()

func rest() -> void:
	await settle(4)
	later(0.0)
	later(QuickButtons.TAKEOVER_REST + 0.1)
	await settle(2)

func later(seconds: float) -> void:
	clock_now += seconds
	quick.advance(seconds)
	calls.offers.tick(hud)

func number_of(label: String) -> int:
	var entry: QuickButtons.Entry = quick.entry_of(label)
	return entry.number if entry != null else 0

func rescue_lines() -> Array[String]:
	var out: Array[String] = []
	for entry: QuickButtons.Entry in quick.standing():
		if entry.command.begins_with(RescueOffers.RESCUE):
			out.append(entry.command)
	return out

func room_list() -> Array:
	return [
		{"id": GANDALF, "name": "*Gandalf*", "type": "ally", "position": "standing"},
		{"id": SAM, "name": "*Sam*", "type": "ally", "position": "standing"},
		{"id": TIPP, "name": "*Tipp*", "type": "ally", "position": "standing"},
		{"id": BOROMIR, "name": "*Boromir*", "type": "ally", "position": "standing"},
		{"id": GRISH, "name": "*Grishnakh*", "type": "enemy", "position": "standing"},
		{"id": ORC, "name": "an orc", "type": "npc", "position": "standing"},
		{"id": ORC2, "name": "a snaga", "type": "npc", "position": "standing"},
	]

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
	say("Room.Chars.Set", room_list())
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
	await places()
	await crowded()
	await players()
	await gone()
	await own_numbers()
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
	check(await click("Rescue Sam · asked") == ["rescue sam"], "one click sends exactly `rescue sam`: %s" % [sent])
	check((await click("Rescue Sam · asked")).is_empty(), "and waits for MUME's answer: %s" % [sent])
	Answers.answer(bar)
	later(GroupCalls.BANNER_SECONDS + 0.1)
	check(asked().is_empty(), "the pill lasts the banner's seconds: %s" % [labels()])
	heard("Gandalf says 'resc Tipp'")
	check(asked() == ["Rescue Tipp · asked"] and calls.banner_text() == "Gandalf: RESCUE Tipp", "resc Tipp from a member: %s, \"%s\"" % [labels(), calls.banner_text()])
	check(await click("Rescue Tipp · asked") == ["rescue tipp"], "sends `rescue tipp`: %s" % [sent])
	Answers.answer(bar)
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
	check(labels() == ["Rescue Sam · hurt", "Rescue Gandalf · asked"], "both side by side, Sam's place kept: %s" % [labels()])
	check(sent.is_empty(), "still nothing sent: %s" % [sent])
	check(await click("Rescue Sam · hurt") == ["rescue sam"], "the hurt one sends `rescue sam`: %s" % [sent])
	check((await click("Rescue Gandalf · asked")).is_empty(), "one rescue waits for MUME's answer at a time: %s" % [sent])
	Answers.answer(bar)
	say("Group.Update", {"id": M_SAM, "hp-string": "fine"})
	await settle(2)
	check(not labels().has("Rescue Sam · hurt"), "gone when nobody is in danger: %s" % [labels()])
	later(GroupCalls.BANNER_SECONDS + 0.1)
	Answers.answer(bar)
	await settle(2)
	check(labels() == ["Rescue Sam"], "fought but not low: a plain rescue: %s" % [labels()])
	sent.clear()
	check(await click("Rescue Sam") == ["rescue sam"], "which sends `rescue sam`: %s" % [sent])
	Answers.answer(bar)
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
	check(bar.fought_searches == before + 1 and bar.rescuable_now.is_empty(),
		"a changed `fighting` shows on the next refresh: %d searches, %s" % [bar.fought_searches - before, bar.rescuable_now])
	say("Room.Chars.Update", {"id": ORC, "fighting": SAM})
	check(bar.rescuable_now.size() == 1 and bar.saving.is_empty(), "fought and not low: %s, %s" % [bar.rescuable_now, bar.saving])
	before = bar.fought_searches
	say("Group.Update", {"id": M_SAM, "hp-string": "bad"})
	check(bar.fought_searches == before + 1 and int(bar.saving.get("id", -1)) == M_SAM,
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
	check(number_of("Rescue Sam") > 0 and number_of("Rescue Gandalf") > 0 and in_numbers() and labels().size() == 2,
		"each fighting member has a button of his own, drawn by number: %s" % [quick.listing()])
	say("Room.Chars.Update", {"id": ORC2, "fighting": "you"})
	await settle(2)
	check(labels() == ["Rescue Sam"], "and Sam again: %s" % [labels()])

func in_numbers() -> bool:
	var numbers: Array[int] = []
	for label: String in quick.drawn_labels():
		numbers.append(number_of(label))
	var sorted: Array[int] = numbers.duplicate()
	sorted.sort()
	return numbers == sorted

func alone() -> void:
	Answers.answer(bar)
	say("Group.Update", {"id": M_SAM, "hp-string": "fine"})
	say("Group.Update", {"id": M_GANDALF, "hp-string": "fine"})
	say("Room.Chars.Set", room_list())
	say("Room.Chars.Update", {"id": ORC2, "fighting": "you"})
	later(GroupCalls.BANNER_SECONDS + TargetBar.SAVE_HOLD + 0.1)
	quick.clear()
	await settle(2)

func places() -> void:
	var narrow: Vector2i = root.size
	var narrow_scale: float = root.content_scale_factor
	root.size = Vector2i(1920, 1080)
	UiScale.refresh(root)
	await alone()
	say("Room.Chars.Update", {"id": SAM, "fighting": ORC})
	await settle(2)
	say("Room.Chars.Update", {"id": ORC2, "fighting": GANDALF})
	await settle(2)
	check(labels() == ["Rescue Sam", "Rescue Gandalf"], "Gandalf's comes and Sam's keeps its place: %s" % [labels()])
	say("Group.Update", {"id": M_SAM, "hp-string": "bad"})
	say("Room.Chars.Update", {"id": ORC, "fighting": SAM})
	await settle(2)
	check(labels() == ["Rescue Sam · hurt", "Rescue Gandalf"], "hurt, in the same place: %s" % [labels()])
	heard("Gandalf says 'resc'")
	await settle(2)
	check(labels() == ["Rescue Sam · hurt", "Rescue Gandalf · asked"], "the asked one ranks first and is drawn by its number: %s" % [labels()])
	later(5.0)
	heard("Sam says 'resc'")
	await settle(2)
	check(labels() == ["Rescue Sam · asked", "Rescue Gandalf"], "Sam asks, in the same place: %s" % [labels()])

	await alone()
	say("Room.Chars.Update", {"id": SAM, "fighting": ORC})
	say("Room.Chars.Update", {"id": ORC2, "fighting": GANDALF})
	await settle(2)
	Answers.answer(bar)
	var first: String = quick.labels()[0]
	var second: String = quick.labels()[1]
	check((await tap(second)).is_empty() and quick.buttons[1].modulate.a < 1.0, "a button just appeared takes no click and looks at rest: %s" % [sent])
	await rest()
	check(quick.buttons[1].modulate.a == 1.0, "and then looks as any other")
	check(quick.buttons.all(func(button: Button) -> bool: return button.visible), "both offers are drawn: %s" % [quick.labels()])
	var places_of: Array[float] = [quick.buttons[0].get_global_rect().position.x]
	var word: String = "rescue " + second.get_slice(" ", 1).to_lower()
	say("Room.Chars.Update", {"id": SAM if first == "Rescue Sam" else GANDALF, "fighting": null})
	say("Room.Chars.Update", {"id": ORC if first == "Rescue Sam" else ORC2, "fighting": null})
	check((await tap(second)).is_empty(), "the other left and it moved under the pointer: a click sends nothing: %s" % [sent])
	check(quick.labels() == [second] and quick.buttons[0].get_global_rect().position.x != places_of[0], "%s moved: %s" % [second, quick.labels()])
	await rest()
	check(await tap(second) == [word], "after the rest it sends its own member: %s" % [sent])
	Answers.answer(bar)

	await alone()
	say("Room.Chars.Update", {"id": SAM, "fighting": ORC})
	await rest()
	var number: int = number_of("Rescue Sam")
	var away: Array = room_list().filter(func(one: Dictionary) -> bool: return int(one["id"]) != SAM)
	say("Room.Chars.Set", away)
	await settle(2)
	check(number_of("Rescue Sam") == 0, "Sam leaves: his button goes: %s" % [labels()])
	quick.put("Own", "look")
	check(number_of("Own") != number, "a #quick button takes another number than the rescue's while one is free: %s" % [quick.listing()])
	quick.put("Door", "open door", QuickButtons.PRIORITY_SPARE, INF, {}, "door:test")
	check(number_of("Door") != number, "so does a door's: %s" % [quick.listing()])
	say("Room.Chars.Set", room_list())
	say("Room.Chars.Update", {"id": SAM, "fighting": ORC})
	await settle(2)
	check(number_of("Rescue Sam") == number and (await tap("Rescue Sam")).is_empty(), "back, he has his number; the new button rests: %s" % [quick.listing()])
	await rest()
	check(await tap("Rescue Sam") == ["rescue sam"], "and then sends: %s" % [sent])

	await alone()
	var twin: int = 26
	say("Group.Add", {"id": 4, "name": "Sam Cotton", "type": "ally", "mapid": 100, "hp-string": "fine"})
	say("Room.Chars.Set", room_list() + [{"id": twin, "name": "*Sam Cotton*", "type": "ally", "position": "standing"}])
	say("Room.Chars.Update", {"id": SAM, "fighting": ORC})
	say("Room.Chars.Update", {"id": twin, "fighting": ORC})
	await rest()
	var lines: Array[String] = rescue_lines()
	check(lines.size() == 2 and lines[0] != lines[1], "two of one first word: two buttons with words of their own: %s" % [quick.listing()])
	for index: int in range(mini(2, lines.size())):
		Answers.answer(bar)
		check(await click(quick.labels()[index]) == [lines[index].trim_prefix("#")], "button %d sends its own member: %s of %s" % [index, sent, lines])
	say("Group.Remove", 4)
	root.size = narrow
	root.content_scale_factor = narrow_scale
	await settle(4)

func crowded() -> void:
	await alone()
	for index: int in range(QuickButtons.MOST):
		quick.put("b%d" % index, "look", QuickButtons.PRIORITY_LEAST)
	say("Room.Chars.Update", {"id": SAM, "fighting": ORC})
	await settle(2)
	check(number_of("Rescue Sam") == 0 and quick.entry_of("b0") != null, "a plain rescue pushes out no #quick button: %s" % [quick.listing()])
	quick.take("b0")
	quick.put("Door", "open door", QuickButtons.PRIORITY_SPARE, INF, {}, "door:test")
	calls.offers.tick(hud)
	check(number_of("Rescue Sam") > 0 and quick.entry_of("Door") == null, "it does push out a door's: %s" % [quick.listing()])
	quick.put("b0", "look", QuickButtons.PRIORITY_LEAST)
	check(number_of("Rescue Sam") == 0, "and the player's next button takes the place back: %s" % [quick.listing()])
	quick.take("b0")
	quick.put(RescueOffers.ESCAPE, "flee", QuickButtons.PRIORITY_ESCAPE, INF, {}, RescueOffers.ESCAPE_KEY)
	calls.offers.tick(hud)
	check(number_of("Rescue Sam") > 0 and quick.entry_of(RescueOffers.ESCAPE) == null, "and Escape: %s" % [quick.listing()])
	quick.put("b0", "look", QuickButtons.PRIORITY_LEAST)
	say("Group.Update", {"id": M_SAM, "hp-string": "bad"})
	say("Room.Chars.Update", {"id": ORC, "fighting": SAM})
	calls.offers.tick(hud)
	check(number_of("Rescue Sam · hurt") > 0, "a hurt one still takes a place from a full bar: %s" % [quick.listing()])

func players() -> void:
	await alone()
	say("Room.Chars.Update", {"id": GRISH, "fighting": SAM})
	await settle(2)
	check(labels().is_empty(), "a player is on Sam: no plain button: %s" % [labels()])
	heard("Sam says 'resc'")
	await settle(2)
	check(labels() == ["Rescue Sam · asked"], "he asks: the button shows: %s" % [labels()])
	later(GroupCalls.BANNER_SECONDS + 0.1)
	say("Group.Update", {"id": M_SAM, "hp-string": "bad"})
	await settle(2)
	check(labels() == ["Rescue Sam · hurt"], "low, the button shows: %s" % [labels()])
	say("Group.Update", {"id": M_SAM, "hp-string": "fine"})
	say("Room.Chars.Update", {"id": GRISH, "fighting": null})
	later(TargetBar.SAVE_HOLD + 0.1)
	say("Room.Chars.Update", {"id": SAM, "fighting": GRISH})
	await settle(2)
	check(labels().is_empty(), "Sam fights a player: no plain button: %s" % [labels()])
	say("Room.Chars.Update", {"id": SAM, "fighting": ORC})
	await settle(2)
	check(labels() == ["Rescue Sam"], "a mob: the plain button: %s" % [labels()])

func gone() -> void:
	await alone()
	heard("Sam says 'resc'")
	await settle(2)
	check(labels() == ["Rescue Sam · asked"], "Sam asks: %s" % [labels()])
	say("Room.Chars.Set", room_list().filter(func(one: Dictionary) -> bool: return int(one["id"]) != SAM))
	calls.offers.tick(hud)
	check(labels().is_empty(), "he leaves the room: the button goes at once: %s" % [labels()])
	say("Room.Chars.Set", room_list())
	await settle(2)
	check(labels().is_empty(), "and his old word is not kept: %s" % [labels()])
	say("Room.Chars.Update", {"id": SAM, "fighting": ORC})
	later(GroupCalls.BANNER_SECONDS + 0.1)
	await settle(2)

func own_numbers() -> void:
	Answers.answer(bar)
	quick.clear()
	await settle(2)
	var sam: int = number_of("Rescue Sam")
	say("Group.Update", {"id": M_SAM, "hp-string": "bad"})
	say("Room.Chars.Update", {"id": ORC, "fighting": SAM})
	await settle(2)
	check(sam > 0 and number_of("Rescue Sam · hurt") == sam, "plain to hurt keeps Sam's number %d: %s" % [sam, quick.listing()])
	heard("Sam says 'resc'")
	check(number_of("Rescue Sam · asked") == sam, "hurt to asked keeps it: %s" % [quick.listing()])
	later(GroupCalls.BANNER_SECONDS + 0.1)
	check(number_of("Rescue Sam · hurt") == sam, "and back to hurt: %s" % [quick.listing()])
	say("Group.Update", {"id": M_GANDALF, "hp-string": "dying"})
	say("Room.Chars.Update", {"id": ORC2, "fighting": GANDALF})
	later(TargetBar.SAVE_HOLD + 0.1)
	await settle(2)
	var gandalf: int = number_of("Rescue Gandalf · hurt")
	check(gandalf > 0 and gandalf != sam and number_of("Rescue Sam") == sam,
		"Gandalf worse off: a button of his own, Sam keeps his: %s" % [quick.listing()])
	Answers.answer(bar)
	check(await click("Rescue Sam") == ["rescue sam"], "Sam's button still sends his word: %s" % [sent])
	check("#rescue worst" not in rescue_lines() and rescue_lines().size() == 2, "no button sends `#rescue worst`: %s" % [rescue_lines()])
	Answers.answer(bar)
	say("Group.Update", {"id": M_SAM, "hp-string": "fine"})
	say("Room.Chars.Update", {"id": ORC, "fighting": null})
	say("Room.Chars.Update", {"id": SAM, "fighting": null})
	await settle(2)
	check(number_of("Rescue Sam") == 0, "nothing on Sam: his button is gone: %s" % [quick.listing()])
	sent.clear()
	quick.press_number(sam)
	check(sent.is_empty() and number_of("Rescue Gandalf · hurt") == gandalf, "his old number sends nothing: %s" % [sent])
	say("Group.Update", {"id": M_GANDALF, "hp-string": "fine"})
	say("Room.Chars.Update", {"id": ORC2, "fighting": "you"})
	say("Room.Chars.Update", {"id": SAM, "fighting": ORC})
	await settle(2)
	quick.clear()
	await settle(2)
	for index: int in range(QuickButtons.MOST - 1):
		quick.put("b%d" % index, "look", QuickButtons.PRIORITY_SPARE)
	var only: int = number_of("Rescue Sam")
	say("Room.Chars.Update", {"id": SAM, "fighting": null})
	say("Room.Chars.Update", {"id": ORC2, "fighting": GANDALF})
	calls.offers.tick(hud)
	await settle(2)
	Answers.answer(bar)
	sent.clear()
	quick.press_number(number_of("Rescue Gandalf"))
	check(sent.is_empty() and number_of("Rescue Gandalf") == only, "a taken number rests: %s, Sam had %d: %s" % [sent, only, quick.listing()])
	later(QuickButtons.TAKEOVER_REST)
	quick.press_number(number_of("Rescue Gandalf"))
	check(sent == ["rescue gandalf"], "and then presses the new button: %s" % [sent])
	Answers.answer(bar)
	quick.clear()
	say("Room.Chars.Update", {"id": ORC2, "fighting": "you"})
	say("Room.Chars.Update", {"id": SAM, "fighting": ORC})
	await settle(2)
	var held: int = number_of("Rescue Sam")
	var cook: Array = [{"id": COOK, "name": "Sam Gamgee", "type": "npc", "position": "standing"}]
	say("Room.Chars.Set", cook + room_list())
	say("Room.Chars.Update", {"id": SAM, "fighting": ORC})
	await settle(2)
	check(held > 0 and number_of("Rescue Sam") == held and rescue_lines() == ["#rescue 2.sam"],
		"his word changes, the number stays: %s" % [quick.listing()])
	say("Room.Chars.Set", room_list())
	say("Room.Chars.Update", {"id": ORC2, "fighting": "you"})
	say("Room.Chars.Update", {"id": SAM, "fighting": ORC})
	await settle(2)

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
	check(bar.rescuable_now.is_empty() and labels().is_empty(), "no rescue skill: no button: %s" % [labels()])
	await learnt([{"name": "rescue", "knowledge": "Fair"}])
	check(labels() == ["Rescue Sam"], "rescue learnt: the button again: %s" % [labels()])

func learnt(rows: Array) -> void:
	if not rows.is_empty():
		skills.receive(Protocol.MMAPPER_CHAR_SKILLS, {"rows": rows, "complete": true})
	model.update(ActionFacts.gather(vitals, modes, chars, group, sheet.affects, {"skills": skills}))
	bar.refresh()
	await settle(2)
