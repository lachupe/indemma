# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false
var link: OfflineLink
var feed: ImportantLog
var lines: Array[Dictionary] = []
var availability: Array[bool] = []

func _initialize() -> void: call_deferred("run")

func run() -> void:
	link = OfflineLink.new()
	link.set_process(false)
	feed = ImportantLog.new()
	root.add_child(link)
	root.add_child(feed)
	link.set_process(false)
	feed.clock = func() -> float: return 1234.5
	feed.listen(link)
	feed.line_added.connect(func(entry: Dictionary) -> void: lines.append(entry))
	feed.availability_changed.connect(func(on: bool) -> void: availability.append(on))
	check_available()
	check_own_group_tell_before_any_other()
	check_lines()
	check_dropped_packages()
	link.free()
	feed.free()
	end_test(1 if failed else 0)

func check_available() -> void:
	check(not feed.available(), "not available before any Session.State")
	link.feed([[Protocol.MMAPPER_SESSION_STATE, {"role": "driving", "quiet": 1}]])
	check(not feed.available(), "not available while Session.State has no `log`")
	link.feed([[Protocol.MMAPPER_SESSION_STATE, {"role": "driving", "log": 1.0}]])
	check(feed.available() and feed.version == 1, "available once Session.State says log: 1")
	link.set_state("connected")
	link.set_state("disconnected")
	check(not feed.available(), "not available after the link went")
	link.feed([[Protocol.MMAPPER_SESSION_STATE, {"role": "driving", "log": 1}]])
	check(availability == [true, false, true], "availability_changed told each change: %s" % str(availability))

func check_own_group_tell_before_any_other() -> void:
	var fresh := ImportantLog.new()
	root.add_child(fresh)
	fresh.add_local_group_tell("You tell the group 'here'")
	var text: String = str(fresh.entries()[0]["text"])
	check(AnsiText.coloured(text) == AnsiText.coloured("\u001b[32mYou tell the group 'here'\u001b[0m"),
		"the player's own group tell has MUME's tell colour before any other group tell was heard: %s" % text)
	fresh.free()

func check_lines() -> void:
	var line: Dictionary = {"seq": 812.0, "text": "\u001b[32mKili tells the group 'heal'\u001b[0m",
		"plain": "Kili tells the group 'heal'", "priority": 10.0, "route": "screen", "tags": ["comm", "comm.gtell"],
		"about": "group", "rule": "d.gtell"}
	link.feed([[Protocol.MMAPPER_LOG_LINE, line]])
	check(lines.size() == 1 and str(lines[0]["plain"]) == "Kili tells the group 'heal'" and lines[0]["route"] == "screen"
		and lines[0]["rule"] == "d.gtell", "a Line is emitted with its fields as received")
	check(float(lines[0].get("received", 0.0)) == 1234.5, "a Line carries its received time")
	check(feed.entries().size() == 1 and not line.has("received"), "the Line is kept, the payload itself untouched")
	link.feed([[Protocol.MMAPPER_LOG_LINE, "not a dictionary"]])
	check(feed.entries().size() == 1, "a malformed Line is dropped")
	for at: int in range(1100):
		link.feed([[Protocol.MMAPPER_LOG_LINE, {"seq": 1000 + at, "plain": "line %d" % at, "priority": 2}]])
	var kept: Array[Dictionary] = feed.entries()
	check(kept.size() == ImportantLog.LIMIT, "the ring keeps %d lines (%d)" % [ImportantLog.LIMIT, kept.size()])
	check(str(kept[0]["plain"]) == "line 100" and str(kept[-1]["plain"]) == "line 1099",
		"the oldest went first: %s .. %s" % [kept[0]["plain"], kept[-1]["plain"]])
	check(feed.received == 1101 and lines.size() == 1101, "every Line was emitted")

func check_dropped_packages() -> void:
	link.feed([[Protocol.MMAPPER_LOG_RULES, {"version": 1, "user": [], "disabled": [], "defaults": 312}]])
	link.feed([[Protocol.MMAPPER_LOG_EXPLAINED, {"text": "x", "priority": 2}]])
	link.feed([[Protocol.MMAPPER_LOG_RULE_SAVED, {"requestId": "r99", "ok": true}]])
	check(feed.ignored_packages == 3 and feed.entries().size() == ImportantLog.LIMIT, "the packages that answered the rule requests are read and dropped")
