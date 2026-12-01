# tier: fast
extends "res://tests/test_support.gd"

# The prioritised Log's session side (ImportantLog; the spec's section 37). Synthetic: a link never opened, handed
# MMapper's packages by hand, and a recorder for what goes out. No map, no MUME, no MMapper.
#   - available() is false until MMapper.Session.State says `log` >= 1, and false again when the link goes;
#   - MMapper.Log.Line is kept with its received time and emitted; only the last 1000 are kept;
#   - Rules, Explained and RuleSaved reach their signals as received;
#   - explain(), set_rule() and delete_rule() send the spec's payloads, with requestIds that RuleSaved answers;
#   - a rule without a whole priority 0-10, or with neither text nor tags, is not sent;
#   - an observer's request refused with the session's `read-only` error is a failed rule_saved.
#
#   ./run.sh --headless --script tests/important_log_smoke.gd        (no map)

var failed: bool = false
var link: OfflineLink
var feed: ImportantLog
var packages: Array = []
var lines: Array[Dictionary] = []
var rules_heard: Array[Dictionary] = []
var explained_heard: Array[Dictionary] = []
var saved_heard: Array[Dictionary] = []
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
	feed.send_package = func(package: String, payload: Variant) -> void: packages.append([package, payload])
	feed.listen(link)
	feed.line_added.connect(func(entry: Dictionary) -> void: lines.append(entry))
	feed.rules_changed.connect(func(rules: Dictionary) -> void: rules_heard.append(rules))
	feed.explained.connect(func(fields: Dictionary) -> void: explained_heard.append(fields))
	feed.rule_saved.connect(func(fields: Dictionary) -> void: saved_heard.append(fields))
	feed.availability_changed.connect(func(on: bool) -> void: availability.append(on))
	check_available()
	check_lines()
	check_packages_in()
	check_requests()
	check_read_only()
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

## A payload as it arrives off the wire: through JSON, whole numbers as floats.
func wire(payload: Variant) -> Variant:
	return JSON.parse_string(JSON.stringify(payload))

func check_packages_in() -> void:
	var rules: Dictionary = {"version": 1, "file": "/tmp/MMapper-log-rules.json", "disabled": ["d.ok"], "defaults": 312,
		"inactive": [{"id": "d.swim", "reason": "when.swimming"}],
		"user": [{"id": "u17", "text": "<N> pats you on the head.", "priority": 1, "created": "2026-10-10T21:04:00Z"}]}
	link.feed([[Protocol.MMAPPER_LOG_RULES, rules]])
	check(rules_heard.size() == 1 and feed.rules() == wire(rules), "Rules is kept and emitted")
	check(int(feed.user_rule("u17").get("priority", -1)) == 1 and feed.user_rule("u99").is_empty(), "user_rule() finds by id")
	var explained: Dictionary = {"text": "Kili pats you on the head.", "template": "<N> pats you on the head.",
		"tags": ["text"], "names": ["Kili"], "priority": 2, "rule": null}
	link.feed([[Protocol.MMAPPER_LOG_EXPLAINED, explained]])
	check(explained_heard.size() == 1 and explained_heard[0] == wire(explained), "Explained is emitted as received")
	link.feed([[Protocol.MMAPPER_LOG_RULE_SAVED, {"requestId": "r99", "ok": true, "id": "u18", "samplePriority": 1}]])
	check(saved_heard.size() == 1 and saved_heard[0]["id"] == "u18", "RuleSaved is emitted as received")
	saved_heard.clear()

func check_requests() -> void:
	packages.clear()
	feed.explain("  Kili pats you on the head.  ")
	check(packages.size() == 1 and packages[0][0] == Protocol.MMAPPER_LOG_EXPLAIN
		and packages[0][1] == {"text": "Kili pats you on the head."}, "explain() sends {text}: %s" % str(packages))
	feed.explain("   ")
	check(packages.size() == 1, "an empty line is not explained")
	packages.clear()
	var id: String = feed.set_rule({"text": "<N> pats you on the head.", "priority": 1}, "Kili pats you on the head.")
	check(not id.is_empty() and packages.size() == 1 and packages[0][0] == Protocol.MMAPPER_LOG_SET_RULE,
		"set_rule() sends SetRule and returns its requestId (%s)" % id)
	check(packages[0][1] == {"requestId": id, "rule": {"text": "<N> pats you on the head.", "priority": 1},
		"sample": "Kili pats you on the head."}, "SetRule's payload is the spec's: %s" % str(packages[0][1]))
	var other: String = feed.set_rule({"tags": ["comm.say"], "priority": 6, "route": "screen", "id": "u3"})
	check(other != id and not other.is_empty() and not (packages[1][1] as Dictionary).has("sample"),
		"a rule without a sample has no `sample`, and a new requestId")
	var deleted: String = feed.delete_rule("u17")
	check(packages.size() == 3 and packages[2][0] == Protocol.MMAPPER_LOG_DELETE_RULE
		and packages[2][1] == {"requestId": deleted, "id": "u17"}, "delete_rule() sends {requestId, id}: %s" % str(packages[2]))
	check(feed.delete_rule("") == "" and packages.size() == 3, "no id, nothing deleted")
	for bad: Dictionary in [{"text": "x", "priority": 11}, {"text": "x", "priority": -1}, {"text": "x", "priority": 2.5},
			{"text": "x"}, {"priority": 3}, {"text": "  ", "tags": [], "priority": 3}, {"text": "x", "priority": "3"},
			{"text": "x", "priority": 3, "route": "loud"}]:
		check(feed.set_rule(bad) == "" and not ImportantLog.validate(bad).is_empty(), "not sent: %s (%s)" % [str(bad), ImportantLog.validate(bad)])
	check(packages.size() == 3, "no invalid rule went out")
	check(ImportantLog.validate({"text": "x", "priority": 0.0}).is_empty() and ImportantLog.validate({"tags": ["a"], "priority": 10}).is_empty(),
		"priority 0 (as JSON's float) and 10 are valid")
	link.feed([[Protocol.MMAPPER_LOG_RULE_SAVED, {"requestId": id, "ok": true, "id": "u18", "samplePriority": 1}]])
	check(saved_heard.size() == 1 and saved_heard[0]["requestId"] == id, "RuleSaved answers set_rule()'s requestId")
	saved_heard.clear()

func check_read_only() -> void:
	# `other` and `deleted` still wait; the oldest is refused.
	link.feed([[Protocol.MMAPPER_SESSION_ERROR, {"code": "read-only", "message": "observing"}]])
	check(saved_heard.size() == 1 and saved_heard[0]["ok"] == false and saved_heard[0]["error"] == "read-only"
		and saved_heard[0]["requestId"] == "r2", "a read-only error fails the oldest waiting request: %s" % str(saved_heard))
	link.feed([[Protocol.MMAPPER_SESSION_ERROR, {"code": "busy"}]])
	check(saved_heard.size() == 1, "another error answers no request")
	var unlinked := ImportantLog.new()
	check(unlinked.set_rule({"text": "x", "priority": 1}) == "", "without a link nothing is sent")
	unlinked.free()
