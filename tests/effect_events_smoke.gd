# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false
var link: OfflineLink

func _initialize() -> void: call_deferred("run")

func check_failed(condition: bool, message: String) -> void:
	check(condition, message)
	if not condition:
		failed = true

func run() -> void:
	link = OfflineLink.new()
	link.set_process(false)
	root.add_child(link)
	room_events()
	combat_events()
	watched_lines()
	link.free()
	end_test(1 if failed else 0)

func room_events() -> void:
	var feed := RoomEventFeed.new()
	root.add_child(feed)
	feed.listen(link)
	var heard: Array = []
	feed.travel.connect(func(phase: String, actor: String, target: String, detail: String, _e: Dictionary) -> void:
		heard.append(["travel", phase, actor, target, detail]))
	feed.created.connect(func(phase: String, actor: String, detail: String, _e: Dictionary) -> void:
		heard.append(["create", phase, actor, detail]))
	feed.stealth.connect(func(phase: String, actor: String, detail: String, _e: Dictionary) -> void:
		heard.append(["stealth", phase, actor, detail]))
	feed.ward.connect(func(phase: String, actor: String, detail: String, _e: Dictionary) -> void:
		heard.append(["ward", phase, actor, detail]))
	var golden: Variant = JSON.parse_string(FileAccess.get_file_as_string(
		"res://tests/fixtures/protocol_frames/MMapper.Room.Event.json"))
	check_failed(golden is Dictionary, "the golden MMapper.Room.Event frame is read")
	link.feed([[Protocol.MMAPPER_ROOM_EVENT, (golden as Dictionary).get("payload", {})]])
	link.feed([[Protocol.MMAPPER_ROOM_EVENT, {"kind": "create", "phase": "mushroom", "detail": "magic mushroom",
		"text": "A magic mushroom suddenly appears."}]])
	link.feed([[Protocol.MMAPPER_ROOM_EVENT, {"kind": "stealth", "phase": "sneak-move", "actor": "*an Elf*",
		"detail": "west", "text": "*an Elf* leaves west sneaking."}]])
	link.feed([[Protocol.MMAPPER_ROOM_EVENT, {"kind": "ward", "phase": "shatter", "actor": "Fesser",
		"detail": "icy ring", "text": "Fesser's icy ring shatters."}]])
	check_failed(heard == [["travel", "portal", "", "tzadyeomoo", "up"], ["create", "mushroom", "", "magic mushroom"],
		["stealth", "sneak-move", "*an Elf*", "west"], ["ward", "shatter", "Fesser", "icy ring"]],
		"each Room.Event kind comes out on its own signal with its fields: %s" % str(heard))
	link.feed([[Protocol.MMAPPER_ROOM_EVENT, {"kind": "travel", "phase": "teleported-twice", "text": "x"}]])
	link.feed([[Protocol.MMAPPER_ROOM_EVENT, {"kind": "weather", "phase": "rain", "text": "x"}]])
	check_failed(heard.size() == 4 and feed.unrouted == 2, "an unknown kind or phase is counted, not sent")
	feed.free()

func combat_events() -> void:
	var feed := CombatFeed.new()
	root.add_child(feed)
	feed.listen(link)
	var skills: Array = []
	var own: Array = []
	var heals: Array = []
	feed.skill.connect(func(phase: String, who: String, skill_name: String, _e: Dictionary) -> void:
		skills.append([phase, who, skill_name]))
	feed.own_cast.connect(func(phase: String, spell: String, _e: Dictionary) -> void: own.append([phase, spell]))
	feed.affect.connect(func(_who: String, effect: String, _phase: String, e: Dictionary) -> void:
		heals.append([effect, str(e.get("effect", ""))]))
	var casts: int = 0
	feed.cast.connect(func(_e: Dictionary) -> void: casts += 1)
	link.feed([[Protocol.MMAPPER_COMBAT_EVENT, {"kind": "skill", "phase": "started", "actor": "you", "detail": "hide",
		"text": "You attempt to hide yourself."}]])
	link.feed([[Protocol.MMAPPER_COMBAT_EVENT, {"kind": "skill", "phase": "done", "actor": "you", "detail": "hide",
		"text": ""}]])
	check_failed(skills == [["started", "you", "hide"], ["done", "you", "hide"]] and casts == 0,
		"a skill comes out on `skill`, never as a cast: %s" % str(skills))
	link.feed([[Protocol.MMAPPER_COMBAT_EVENT, {"kind": "cast", "phase": "started", "actor": "you",
		"detail": "cure critic", "text": "You start to concentrate..."}]])
	link.feed([[Protocol.MMAPPER_COMBAT_EVENT, {"kind": "cast", "phase": "done", "actor": "you",
		"detail": "cure critic", "text": ""}]])
	check_failed(own == [["started", "cure critic"], ["done", "cure critic"]],
		"the player's own spell is named on its start and its done: %s" % str(own))
	for strength: String in ["cure light", "cure serious", "cure critic", "heal"]:
		link.feed([[Protocol.MMAPPER_COMBAT_EVENT, {"kind": "affect", "phase": "up", "actor": "you", "detail": "heal",
			"effect": strength, "text": "-"}]])
	check_failed(heals == [["heal", "cure light"], ["heal", "cure serious"], ["heal", "cure critic"], ["heal", "heal"]],
		"the four heals arrive told apart: %s" % str(heals))
	link.feed([[Protocol.MMAPPER_COMBAT_EVENT, {"kind": "skill", "phase": "levitated", "detail": "hide", "text": "x"}]])
	check_failed(feed.unrouted == 1, "a skill of an unknown phase is counted")
	feed.free()

func watched_lines() -> void:
	var log := ImportantLog.new()
	root.add_child(log)
	log.clock = func() -> float: return 1.0
	log.listen(link)
	var watched: Array = []
	log.watch_line.connect(func(watch: String, entry: Dictionary) -> void: watched.append([watch, str(entry["plain"])]))
	link.feed([[Protocol.MMAPPER_LOG_LINE, {"seq": 1, "text": "[onsmiuxlha] A tower-guard opens the metaldoor.",
		"plain": "A tower-guard opens the metaldoor.", "priority": 2, "route": "watch", "tags": ["watch"],
		"about": "other", "rule": null, "watch": "onsmiuxlha"}]])
	link.feed([[Protocol.MMAPPER_LOG_LINE, {"seq": 2, "text": "Kili tells the group 'heal'", "plain": "Kili tells the group 'heal'",
		"priority": 10, "route": "screen", "tags": ["comm", "comm.gtell"], "about": "group", "rule": "d.gtell"}]])
	check_failed(watched == [["onsmiuxlha", "A tower-guard opens the metaldoor."]] and log.watched == 1,
		"a watched room's line is told with its name, the others are not: %s" % str(watched))
	log.free()
