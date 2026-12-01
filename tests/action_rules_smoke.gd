# tier: fast
extends "res://tests/test_support.gd"

# The action rules as data (TODO 8.13 step 0, docs/current/session-and-protocol.md, "Action rules"): data/ui/action_rules.json, read as
# a file and checked row by row. Synthetic: no map, no scene, no link.
#
#   - the file parses, and says its schema, its fact vocabulary, the model's own rules (the override, the report);
#   - every row has an id of its own, an action, a kind, a status, words of at most 40 characters, MUME's lines as
#     a list, and a source or "unverified"; `verified` is false exactly where the source says unverified, and a row
#     that needs MMapper is unverified;
#   - every condition is from the vocabulary: a known fact, a value of its kind; a fact of ActionFacts is a member
#     of it; an outcome row has no condition and a line to be known by;
#   - no two rows contradict: the same action and the same condition with another status;
#   - every timed state has its lines and a source, and the fact it sets is a yes-or-no fact;
#   - the user's answers of 2026-10-01 are in the rows they touch;
#   - every action the HUD asks the model about (the fight line's buttons, the cells, the orders) has a
#     rule, or is listed as always available on purpose.
#
#   ./run.sh --headless --script tests/action_rules_smoke.gd

const PATH: String = "res://data/ui/action_rules.json"
const WORDS_LIMIT: int = 40

var failed: bool = false
var data: Dictionary = {}
var rows: Array = []
var facts: Dictionary = {}

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	if file_checks():
		row_checks()
		contradiction_checks()
		state_checks()
		answer_checks()
		coverage_checks()
	if failed:
		print("action rules smoke FAILED")
		end_test(1)
		return
	print("action rules smoke OK: %d rows (%s), %d verified, %d unverified, %d timed states" % [rows.size(),
		", ".join(count_by("status")), count_of("verified", true), count_of("verified", false),
		(data["states"] as Array).size()])
	end_test(0)

func count_by(key: String) -> PackedStringArray:
	var counts: Dictionary = {}
	for row: Dictionary in rows:
		counts[row[key]] = int(counts.get(row[key], 0)) + 1
	var said: PackedStringArray = []
	for value: Variant in counts:
		said.append("%s %d" % [value, counts[value]])
	return said

func count_of(key: String, value: Variant) -> int:
	return rows.filter(func(row: Dictionary) -> bool: return row.get(key) == value).size()

func file_checks() -> bool:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	check(parsed is Dictionary, "%s parses as an object" % PATH)
	if not parsed is Dictionary:
		return false
	data = parsed
	check(int(data.get("schema", 0)) == 1, "schema 1")
	for section: String in ["rules", "states"]:
		check(data.get(section) is Array and not (data[section] as Array).is_empty(), "the file has %s" % section)
	for section: String in ["facts", "aliases", "always", "model"]:
		check(data.get(section) is Dictionary and not (data[section] as Dictionary).is_empty(), "the file has %s" % section)
	if failed:
		return false
	rows = data["rules"]
	facts = data["facts"]
	var model: Dictionary = data["model"]
	check(is_equal_approx(float(model.get("override_seconds", 0.0)), 1.0), "the override window is one second")
	check(not str(model.get("override", "")).is_empty(), "the override is a rule of the model, in words")
	check("move" in (model.get("always_send", []) as Array), "walking always sends")
	var report: Dictionary = model.get("report", {})
	check(str(report.get("file", "")).begins_with("user://") and not str(report.get("how", "")).is_empty(),
		"the report of a wrong block says where it goes")
	# The vocabulary: each fact has a kind; a fact that is not the target's is a member of ActionFacts.
	var bag := ActionFacts.new()
	var members: PackedStringArray = ActionFacts.names()
	for name: String in facts:
		var kind: Dictionary = facts[name]
		check(str(kind.get("type", "")) in ["flag", "word", "set"], "fact %s has a kind" % name)
		check(not str(kind.get("from", "")).is_empty(), "fact %s says where it comes from" % name)
		if str(kind.get("of", "")) != "target" and name != "ahead":
			check(name in members and name in bag, "fact %s is a member of ActionFacts" % name)
	for name: String in members:
		check(facts.has(name), "ActionFacts.%s is in the vocabulary" % name)
	return not failed

func row_checks() -> void:
	var ids: Dictionary = {}
	for row: Dictionary in rows:
		var id: String = str(row.get("id", ""))
		check(not id.is_empty() and not ids.has(id), "a row has an id of its own: '%s'" % id)
		ids[id] = true
		var actions: PackedStringArray = ActionModel.actions_of(row)
		check(not actions.is_empty() and not "" in actions, "%s: an action" % id)
		check(str(row.get("kind", "")) in ["state", "outcome"], "%s: a kind" % id)
		check(str(row.get("status", "")) in ActionModel.STATUSES, "%s: a status" % id)
		var words: String = str(row.get("words", ""))
		check(not words.is_empty() and words.length() <= WORDS_LIMIT, "%s: words, %d characters at most ('%s')" % [id, WORDS_LIMIT, words])
		check(row.get("mume") is Array, "%s: MUME's lines as a list" % id)
		var source: String = str(row.get("source", ""))
		check(not source.is_empty(), "%s: a source or 'unverified'" % id)
		check(row.get("verified") is bool and bool(row.get("verified")) == (not source.begins_with("unverified")),
			"%s: verified exactly when the source is not 'unverified'" % id)
		if row.has("needs"):
			check(not bool(row.get("verified")) and source.contains("needs " + str(row["needs"])), "%s: what needs %s is unverified" % [id, row["needs"]])
		if row.has("held"):
			check(str(row["status"]) == "blocked", "%s: only a block is held" % id)
		check(row.get("when") is Dictionary, "%s: a condition" % id)
		var when: Dictionary = row.get("when", {})
		if str(row.get("kind")) == "outcome":
			check(when.is_empty() and not (row["mume"] as Array).is_empty(), "%s: an outcome has no condition and a line" % id)
		for name: String in when:
			check(facts.has(name), "%s: '%s' is in the vocabulary" % [id, name])
			if not facts.has(name):
				continue
			var kind: Dictionary = facts[name]
			if str(kind["type"]) == "flag":
				check(when[name] is bool, "%s: %s is a yes or a no" % [id, name])
			else:
				var allowed: Array = kind.get("values", [])
				for value: String in ActionModel.one_or_many(when[name]):
					check(allowed.is_empty() or value in allowed, "%s: %s '%s' is a known value" % [id, name, value])

## The same action and the same condition must not give two statuses.
func contradiction_checks() -> void:
	var seen: Dictionary = {}
	for row: Dictionary in rows:
		if str(row["kind"]) != "state":
			continue
		for action: String in ActionModel.actions_of(row):
			var key: String = action + " " + JSON.stringify(row["when"], "", true)
			if seen.has(key):
				var other: Dictionary = seen[key]
				check(str(other["status"]) == str(row["status"]), "%s and %s contradict for %s" % [other["id"], row["id"], action])
				check(false, "%s repeats %s for %s" % [row["id"], other["id"], action])
			seen[key] = row
	check(not seen.is_empty(), "the state rows were compared")

func state_checks() -> void:
	var ids: Dictionary = {}
	for state: Dictionary in data["states"]:
		var id: String = str(state.get("id", ""))
		check(not id.is_empty() and not ids.has(id), "a timed state has an id of its own: '%s'" % id)
		ids[id] = true
		check(state.get("begins") is Array and state.get("ends") is Array, "%s: its begin and end lines" % id)
		var source: String = str(state.get("source", ""))
		check(not source.is_empty() and bool(state.get("verified")) == (not source.begins_with("unverified")), "%s: a source" % id)
		var fact: String = str(state.get("fact", ""))
		if not fact.is_empty():
			check(facts.has(fact) and str((facts[fact] as Dictionary)["type"]) == "flag", "%s sets a yes-or-no fact" % id)
			check(not (state["begins"] as Array).is_empty() and (not (state["ends"] as Array).is_empty() or float(state.get("expire", 0.0)) > 0.0),
				"%s, which sets a fact, begins and ends" % id)
	var bashed: Dictionary = (data["states"] as Array).filter(func(state: Dictionary) -> bool: return state["id"] == "bashed")[0]
	check("Your head stops stinging." in (bashed["ends"] as Array), "a bash ends with 'Your head stops stinging.'")
	check(is_equal_approx(float(bashed["seconds"]), 6.7), "a bash lasts 6.7 s by the logs")

func row_named(id: String) -> Dictionary:
	for row: Dictionary in rows:
		if str(row["id"]) == id:
			return row
	check(false, "the row %s exists" % id)
	return {"status": "", "verified": false, "when": {}, "source": "", "mume": [], "action": ""}

## The user's answers of 2026-10-01 and the three findings, in the rows they touch.
func answer_checks() -> void:
	var lead: Dictionary = row_named("lead.riding")
	check(lead["status"] == "available" and bool(lead["verified"]) and str(lead["source"]).contains("https://mume.org/help/lead"),
		"lead while riding is available, by the help page")
	var assist: Dictionary = row_named("assist.fighting")
	check(assist["status"] == "blocked" and "No way! You are fighting for your life!" in (assist["mume"] as Array),
		"assist while fighting is blocked with MUME's line")
	var bashed: Dictionary = row_named("bashed.held")
	check(bashed["status"] == "blocked" and bool(bashed.get("held", false)) and bashed.get("until") == "Your head stops stinging."
		and "stand" in (bashed["action"] as Array), "bashed holds the commands, stand among them, until the end line")
	check(rows.find(bashed) < rows.find(row_named("stand.down")), "no Stand while bashed: the bash row comes first")
	var noride: Dictionary = row_named("move.noride")
	# Step 3 (2026-10-01): MMapper.Map.Position carries the flag now, so the row no longer needs MMapper.
	check(bool(noride["verified"]) and not noride.has("needs") and noride.get("offer") == "lead"
		and "noride" in (facts["place"]["values"] as Array) and "move" in (data["model"]["always_send"] as Array),
		"moving into a noride room while riding: the flag is live (MMapper.Map.Position), it offers lead, and walking still sends")
	for row: Dictionary in rows:
		if "dismount" in ActionModel.actions_of(row) and str(row["id"]) != "bashed.held":
			check(not (row["when"] as Dictionary).has("fighting"), "riding in a fight is fine: %s does not go by the fight" % row["id"])
	check(row_named("flee.not_fighting")["status"] == "available" and bool(row_named("flee.not_fighting")["verified"]),
		"flee out of a fight is settled by the help page")
	var model: Dictionary = data["model"]
	check(str(model.get("armed", "")).contains("never") and str(model.get("doors", "")).contains("left out")
		and str(model.get("flee", "")).contains("at_wimpy"), "the model's rules carry the answers on armed assist, doors and flee")
	for row: Dictionary in rows:
		for action: String in ActionModel.actions_of(row):
			check(not action.contains("hidden"), "no rule on hidden doors (%s)" % row["id"])

## Every action the buttons ask the model about has a rule or is always available on purpose.
func coverage_checks() -> void:
	var model := ActionModel.new()
	model.load_data(data)
	var ids: PackedStringArray = []
	for id: StringName in TargetBar.COMMANDS:
		ids.append(String(id))
	for order: Dictionary in OrderBar.ORDERS:
		ids.append(String(OrderBar.action_of(str(order["key"]))))
	for number: int in range(1, FightKeys.SLOTS + 1):
		ids.append("slot.%d" % number)
	check(ids.size() > 20 and "attack" in ids and "order.assist" in ids and "slot.1" in ids,
		"the actions the buttons ask about were read (%d)" % ids.size())
	var bare: PackedStringArray = []
	for id: String in ids:
		if not model.has_rules(StringName(id)) and model.always_reason(StringName(id)).is_empty():
			bare.append(id)
	check(bare.is_empty(), "every action the buttons ask about has a rule or is always available on purpose; without: %s" % ", ".join(bare))
	for pattern: String in data["always"]:
		check(not str(data["always"][pattern]).is_empty(), "'%s' is always available for a reason" % pattern)
		check(not model.has_rules(StringName(pattern)), "'%s' is always available, so it has no rule" % pattern)
