# tier: fast
extends "res://tests/test_support.gd"

# The action model, not wired (TODO 8.13 step 1, docs/current/session-and-protocol.md, "Action rules"): ActionModel over the real rules
# file, with ActionFacts built by hand and a clock the test steps. No node, no scene, no map, no link.
#
#   - every state row: facts that make it true give that row's answer for each of its actions, and taking any one
#     of its facts away (or saying the opposite) gives another; nothing said blocks nothing;
#   - every outcome row: never the answer before MUME spoke, and the row MUME's line is known by after;
#   - the three findings: bashed holds the commands (status, reason, the end line, the seconds left), assist in a
#     fight is blocked with MUME's line, lead while riding is available;
#   - the user's answers: no Stand while bashed, Stand once the bash has ended and the position is sitting; a
#     noride room ahead is a warning that offers lead and is still sent;
#   - the override: a verified block is refused, a second press within a second is let through, a later one is
#     not; an unverified block, a held one, a useless answer, walking and flee are sent at once;
#   - learning from a refusal: set by MUME's line, cleared by a fact changing and by its 30 seconds; the report
#     of a wrong block as a line, kept and written to the file;
#   - an unknown action is available and unverified; an action always available says why;
#   - `changed` fires once per real change and not at all when nothing changed;
#   - ActionFacts.from() out of plain dictionaries.
#
#   ./run.sh --headless --script tests/action_model_smoke.gd

var REPORT_PATH: String = test_path("action_model_smoke_reports.log")

var failed: bool = false
var clock_now: float = 100.0
var model: ActionModel
var heard_changes: Array[PackedStringArray] = []

func _initialize() -> void:
	call_deferred("run")

func fresh() -> ActionModel:
	var made := ActionModel.new()
	made.clock = func() -> float: return clock_now
	made.report_path = REPORT_PATH
	check(made.load_rules(), "the rules load")
	return made

func run() -> void:
	model = fresh()
	row_checks()
	outcome_checks()
	finding_checks()
	override_checks()
	refusal_checks()
	unknown_checks()
	changed_checks()
	facts_checks()
	if failed:
		print("action model smoke FAILED")
		end_test(1)
		return
	print("action model smoke OK")
	end_test(0)

# -- Facts by hand --------------------------------------------------------------------------------------------

## Facts and a target that make `when` hold, for a move north where the row reads the way ahead; `but` is the
## one fact to say otherwise (the opposite for a yes or no, nothing for a word or a set).
func made_for(when: Dictionary, kinds: Dictionary, but: String = "") -> Array:
	var facts := ActionFacts.new()
	var target: Dictionary = {}
	for name: String in when:
		var kind: Dictionary = kinds[name]
		var of_target: bool = str(kind.get("of", "")) == "target"
		var key: String = name.trim_prefix("target_")
		var first: String = str(ActionModel.one_or_many(when[name])[0])
		match str(kind["type"]):
			"flag":
				var said: bool = bool(when[name]) != (name == but)
				if of_target:
					target[key] = said
				else:
					facts.set(name, ActionFacts.YES if said else ActionFacts.NO)
			"word":
				var word: String = "" if name == but else first
				if of_target:
					target[key] = word
				else:
					facts.set(name, word)
			"set":
				var flags: PackedStringArray = [] if name == but else PackedStringArray([first])
				if name == "ahead":
					target["ahead"] = flags
				else:
					facts.set(name, flags)
	return [facts, target]

func row_checks() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ActionModel.RULES_PATH))
	var kinds: Dictionary = data["facts"]
	var nothing := ActionFacts.new()
	var states: int = 0
	for row: Dictionary in model.rules():
		if str(row["kind"]) != "state":
			continue
		states += 1
		var id: String = str(row["id"])
		var when: Dictionary = row["when"]
		for action: String in row["actions"]:
			var asked: StringName = &"kill" if action == "*" else StringName(action)
			var made: Array = made_for(when, kinds)
			var found: Dictionary = model.state_of(asked, made[0], made[1])
			check(found["rule"] == id, "%s holds for %s on its facts (got '%s')" % [id, asked, found["rule"]])
			check(found["status"] == row["status"] and found["reason"] == row["words"] and found["verified"] == row["verified"]
				and found["source"] == row["source"] and found["held"] == bool(row.get("held", false)),
				"%s: the answer carries the row's status, words, source and verified" % id)
			for name: String in when:
				var other: Array = made_for(when, kinds, name)
				check(model.state_of(asked, other[0], other[1])["rule"] != id, "%s does not hold for %s without %s" % [id, asked, name])
			if not when.is_empty():
				var bare: Dictionary = model.state_of(asked, nothing)
				check(bare["rule"] != id and bare["status"] == "available", "%s: nothing said blocks nothing for %s" % [id, asked])
	check(states > 100, "the state rows were evaluated (%d)" % states)

func outcome_checks() -> void:
	var outcomes: int = 0
	for row: Dictionary in model.rules():
		if str(row["kind"]) != "outcome":
			continue
		outcomes += 1
		var id: String = str(row["id"])
		var line: String = str((row["mume"] as Array)[0]).replace("*", "A trained horse (my)")
		for action: String in row["actions"]:
			var one: ActionModel = fresh()
			var facts := ActionFacts.new()
			check(one.state_of(StringName(action), facts)["rule"] != id, "%s is never the answer before MUME spoke" % id)
			var learnt: Dictionary = one.refused(StringName(action), line, facts)
			check(learnt["rule"] == id and learnt["status"] == row["status"], "%s is known by its line for %s (got '%s')" % [id, action, learnt["rule"]])
			var after: Dictionary = one.state_of(StringName(action), facts)
			if str(row["status"]) == "available":
				check(after["status"] == "available" and not after["learnt"], "%s: an outcome to try again blocks nothing" % id)
			else:
				check(after["rule"] == id and after["status"] == row["status"] and after["reason"] == row["words"]
					and after["mume"] == line and after["learnt"], "%s: the action is %s in MUME's words" % [id, row["status"]])
	check(outcomes > 15, "the outcome rows were evaluated (%d)" % outcomes)

# -- The findings and the answers -----------------------------------------------------------------------------

func finding_checks() -> void:
	var one: ActionModel = fresh()
	var facts := ActionFacts.new()
	facts.position = "fighting"
	facts.fighting = ActionFacts.YES
	facts.pinned = ActionFacts.YES
	one.update(facts)
	# 1. Bashed delays: by MUME's text, until the end line.
	check(one.state_of(&"bash", null, {"kind": "creature", "engaged": true})["status"] == "available", "a bash at the opponent is available in a fight")
	check(one.heard("A cave troll sends you sprawling with a powerful bash."), "the bash line begins the state")
	check(one.active_states() == PackedStringArray(["bashed"]), "bashed runs")
	clock_now += 2.0
	var kill: Dictionary = one.state_of(&"attack", null, {"kind": "creature"})
	check(kill["status"] == "blocked" and kill["held"] and kill["reason"] == "Bashed" and kill["rule"] == "bashed.held"
		and kill["until"] == "Your head stops stinging.", "bashed: kill is blocked, held, 'Bashed', until the end line")
	check(is_equal_approx(float(kill["seconds_left"]), 4.7), "bashed: 4.7 s left of 6.7 after 2 (got %s)" % kill["seconds_left"])
	var flee: Dictionary = one.state_of(&"flee")
	check(flee["status"] == "blocked" and flee["held"] and flee["reason"] == "Will flee" and flee["mume"] == "You will attempt to flee!",
		"bashed: a flee is held and will be tried")
	check(one.may_send(&"flee"), "bashed: the flee is sent, MUME keeps it")
	# The user's answer 2: no Stand while bashed, even with the position saying sitting.
	facts = facts.copy()
	facts.position = "sitting"
	one.update(facts)
	var stand: Dictionary = one.state_of(&"stand")
	check(stand["status"] == "blocked" and stand["held"] and stand["rule"] == "bashed.held", "no Stand while bashed, though sitting")
	check(one.heard("Your head stops stinging."), "the end line ends the state")
	check(one.active_states().is_empty(), "bashed is over")
	stand = one.state_of(&"stand")
	check(stand["status"] == "available" and stand["rule"] == "stand.down" and stand["reason"] == "Stand up",
		"Stand once the bash has ended and the position really is sitting")
	check(one.state_of(&"flee")["rule"] == "pos.sitting", "sitting in a fight: the flee is blocked until the character stands")
	facts = facts.copy()
	facts.position = "fighting"
	one.update(facts)
	stand = one.state_of(&"stand")
	check(stand["status"] == "useless" and stand["mume"] == "Do you not consider fighting as standing?", "standing in the fight after a bash: Stand is useless")
	# A bash whose end line never comes runs out by itself.
	one.heard("A cave troll sends you sprawling with a powerful bash.")
	clock_now += 8.9
	check(one.state_of(&"stand")["rule"] == "bashed.held", "still bashed at 8.9 s without the end line")
	clock_now += 0.2
	check(one.state_of(&"stand")["rule"] == "stand.fighting", "the state runs out after its expire seconds")
	# Char.Vitals' own flag does the same.
	facts = facts.copy()
	facts.bashed = ActionFacts.YES
	check(one.state_of(&"rescue", facts, {"kind": "ally", "attacked": true})["rule"] == "bashed.held", "the bashed fact holds a rescue too")
	# A scheduled flee.
	one.heard("You will attempt to flee!")
	check(one.state_of(&"flee")["status"] == "useless" and one.state_of(&"flee")["reason"] == "Fleeing…", "a flee scheduled: another is useless")
	one.heard("You flee head over heels.")
	check(one.state_of(&"flee")["rule"] == "flee.fighting", "the flee's result ends it")

	# 2. Assist while fighting is blocked with MUME's line.
	var assist: Dictionary = one.state_of(&"assist", null, {"kind": "ally", "fighting": true})
	check(assist["status"] == "blocked" and assist["verified"] and assist["mume"] == "No way! You are fighting for your life!"
		and assist["reason"] == "Fighting already" and str(assist["source"]).contains("log-2005.09.15-21.01.17.txt:25441"),
		"assist in a fight is blocked with MUME's line and its source")
	var idle := ActionFacts.new()
	idle.position = "standing"
	idle.fighting = ActionFacts.NO
	check(one.state_of(&"assist", idle, {"kind": "ally", "fighting": true})["rule"] == "assist.ok", "assist is available out of a fight")

	# 3. Lead while riding is available.
	var rider := ActionFacts.new()
	rider.position = "standing"
	rider.fighting = ActionFacts.NO
	rider.riding = ActionFacts.YES
	var lead: Dictionary = one.state_of(&"lead", rider)
	check(lead["status"] == "available" and lead["verified"] and lead["rule"] == "lead.riding" and lead["reason"] == "Dismount and lead",
		"lead while riding is available: it dismounts and leads")
	rider.fighting = ActionFacts.YES
	check(one.state_of(&"lead", rider)["status"] == "blocked", "lead in a fight is blocked")
	check(one.state_of(&"dismount", rider)["status"] == "available", "riding in a fight: dismount stays what it was, no rule against the fight")
	# The noride room ahead: a warning, with lead offered, and still sent.
	rider.fighting = ActionFacts.NO
	rider.exits = {"north": PackedStringArray(["noride"]), "east": PackedStringArray()}
	var north: Dictionary = one.state_of(&"move.north", rider)
	# Step 3 (2026-10-01): the flag comes with MMapper.Map.Position, so the row is checked and needs nothing more.
	check(north["rule"] == "move.noride" and north["status"] == "blocked" and north["verified"] and north["needs"] == ""
		and north["offer"] == "lead", "riding north into a noride room: a block that offers lead")
	check(one.state_of(&"move.east", rider)["status"] == "available", "riding east is free")
	check(one.may_send(&"move.north", -1.0, {}, rider), "walking is always sent")
	rider.riding = ActionFacts.NO
	check(one.state_of(&"move.north", rider)["rule"] != "move.noride", "on foot the noride room is no matter")
	# A slot is a cast, unless its target says what it holds.
	var caster := ActionFacts.new()
	caster.position = "resting"
	caster.mana = 10.0
	check(one.state_of(&"slot.2", caster)["rule"] == "cast.resting", "a slot is a cast: resting blocks it")
	check(one.state_of(&"slot.2", caster, {"action": "bash"})["rule"] == "pos.resting", "a slot that holds bash goes by bash's rules")
	caster.position = "standing"
	check(one.state_of(&"slot.1", caster, {"known": true, "mana_cost": 30})["rule"] == "cast.mana", "ten mana for a spell of thirty: no mana")
	check(one.state_of(&"slot.1", caster, {"known": true, "mana_cost": 8})["rule"] == "skill.known", "ten mana for a spell of eight: available")

# -- The override ----------------------------------------------------------------------------------------------

func override_checks() -> void:
	var one: ActionModel = fresh()
	var facts := ActionFacts.new()
	facts.position = "fighting"
	facts.fighting = ActionFacts.YES
	one.update(facts)
	one.watch(&"assist", {"kind": "ally", "fighting": true})
	check(not one.may_send(&"assist", 10.0), "a verified block is not sent")
	check(one.may_send(&"assist", 10.9), "a second press within a second is sent anyway")
	check(not one.may_send(&"assist", 12.5), "a press later than a second is a first press again")
	# Was: a useless, verified answer (this rescue) is not sent. Since step 2's correction a useless answer is no
	# block and is sent at once; that another action's press does not count is checked on a blocked one (ride).
	check(one.state_of(&"rescue", null, {"kind": "ally", "attacked": false})["status"] == "useless"
		and one.may_send(&"rescue", 12.6, {"kind": "ally", "attacked": false}), "a useless answer is sent on the first press")
	check(one.state_of(&"ride")["status"] == "blocked" and not one.may_send(&"ride", 12.6), "another action's press does not count: blocked and verified, not sent")
	check(one.may_send(&"assist", 13.0), "and the second press of the first is sent")
	clock_now = 500.0
	check(not one.may_send(&"assist"), "the clock is asked when no time is given")
	clock_now = 500.5
	check(one.may_send(&"assist"), "half a second later it is sent")
	clock_now = 600.0
	# Unverified: a warning, sent at once. Available: sent.
	var down := ActionFacts.new()
	down.position = "stunned"
	check(one.state_of(&"attack", down, {"kind": "creature"})["status"] == "blocked" and one.may_send(&"attack", -1.0, {"kind": "creature"}, down),
		"an unverified block is a warning: sent")
	var idle := ActionFacts.new()
	idle.fighting = ActionFacts.NO
	check(one.may_send(&"assist", -1.0, {"kind": "ally", "fighting": true}, idle), "an available action is sent")
	check(is_equal_approx(one.override_seconds, 1.0) and is_equal_approx(one.refusal_seconds, 30.0), "the model's own rules come from the file")

# -- Learning from a refusal ----------------------------------------------------------------------------------

func refusal_checks() -> void:
	var one: ActionModel = fresh()
	if FileAccess.file_exists(REPORT_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(REPORT_PATH))
	var facts := ActionFacts.new()
	facts.position = "standing"
	facts.fighting = ActionFacts.NO
	one.update(facts)
	var target: Dictionary = {"kind": "ally", "fighting": true}
	one.watch(&"assist", target)
	check(one.state_of(&"assist")["status"] == "available", "assist is available by the rules")
	# A line no row knows: blocked in MUME's own words.
	var line: String = "You cannot do that here, the spirits forbid it."
	var learnt: Dictionary = one.refused(&"assist", line)
	check(learnt["rule"] == "" and learnt["status"] == "blocked", "a line no row knows is a block")
	var after: Dictionary = one.state_of(&"assist")
	check(after["status"] == "blocked" and after["reason"] == line and after["mume"] == line and after["learnt"] and after["verified"],
		"the action is blocked with MUME's own words")
	check(one.contradictions.size() == 1 and one.contradictions[0]["action"] == "assist" and one.contradictions[0]["rule"] == "assist.ok",
		"the contradiction is counted with the rule that said available")
	check(not one.may_send(&"assist", 10.0) and one.may_send(&"assist", 10.5), "a learnt block is overridden like a verified one")
	# The report.
	var report: String = one.report_wrong_block(&"assist")
	check(report.begins_with("[action-rules] wrong block? action=assist") and report.contains(line) and report.contains("fighting=no")
		and report.contains("position=standing"), "the report is one line with the action, MUME's line and the facts: %s" % report)
	check(one.reports.size() == 1 and FileAccess.get_file_as_string(REPORT_PATH).strip_edges() == report, "the report is kept and written to the file")
	one.report_wrong_block(&"flee")
	check(FileAccess.get_file_as_string(REPORT_PATH).strip_edges().split("\n").size() == 2, "a second report is appended")
	# The same facts again change nothing; a fact changing clears it.
	one.update(facts.copy())
	check(one.state_of(&"assist")["learnt"], "the same facts: the refusal stands")
	var moved: ActionFacts = facts.copy()
	moved.riding = ActionFacts.YES
	one.update(moved)
	check(one.state_of(&"assist")["status"] == "available" and not one.state_of(&"assist")["learnt"], "a fact changed: the rules decide again")
	one.update(facts.copy())
	check(one.state_of(&"assist")["status"] == "available", "and going back does not bring the refusal back")
	# An "already" line a row knows makes it useless, in the row's words; 30 seconds end it.
	learnt = one.refused(&"stand", "You are already standing.")
	check(learnt["rule"] == "stand.standing" and one.state_of(&"stand")["status"] == "useless" and one.state_of(&"stand")["learnt"],
		"an 'already' line makes the action useless")
	clock_now += 29.0
	one.tick()
	check(one.state_of(&"stand")["learnt"], "the refusal stands at 29 s")
	clock_now += 1.5
	check(not one.state_of(&"stand")["learnt"], "and is gone after 30 s")
	# A timed state beginning is a fact changing.
	one.refused(&"assist", line)
	one.heard("A cave troll sends you sprawling with a powerful bash.")
	check(one.state_of(&"assist")["rule"] == "bashed.held", "a state beginning clears a refusal")

func unknown_checks() -> void:
	var facts := ActionFacts.new()
	facts.position = "fighting"
	facts.fighting = ActionFacts.YES
	var found: Dictionary = model.state_of(&"juggle", facts)
	check(found["status"] == "available" and not found["verified"] and found["rule"] == "" and str(found["source"]).begins_with("unverified"),
		"an unknown action is available and unverified")
	check(not model.has_rules(&"juggle") and model.may_send(&"juggle", -1.0, {}, facts), "and it is sent")
	found = model.state_of(&"target.next", facts)
	check(found["status"] == "available" and found["verified"] and found["rule"] == "always" and not str(found["source"]).is_empty(),
		"an action always available says why")
	facts.position = "dead"
	check(model.state_of(&"call.flee", facts)["status"] == "available", "an always-available action is not blocked by the every-action rows")
	check(model.state_of(&"juggle", facts)["rule"] == "helpless.dead", "an unknown action is still blocked for the dead")
	check(model.resolve(&"attack") == "kill" and model.resolve(&"move.north") == "move" and model.resolve(&"order.assist") == "order"
		and model.resolve(&"mood.next") == "change.mood" and model.resolve(&"slot.3") == "cast", "the key table's ids resolve to the rules' actions")

# -- The signal ------------------------------------------------------------------------------------------------

func changed_checks() -> void:
	var one: ActionModel = fresh()
	heard_changes.clear()
	one.changed.connect(func(actions: PackedStringArray) -> void: heard_changes.append(actions))
	var facts := ActionFacts.new()
	facts.position = "standing"
	facts.fighting = ActionFacts.NO
	one.update(facts)
	one.watch(&"assist", {"kind": "ally", "fighting": true})
	one.watch(&"stand")
	one.watch(&"flee")
	check(heard_changes.is_empty(), "watching says nothing")
	one.update(facts.copy())
	check(heard_changes.is_empty(), "the same facts: no signal")
	var hurt: ActionFacts = facts.copy()
	hurt.hit_points = 12.0
	hurt.hidden = ActionFacts.YES
	one.update(hurt)
	check(heard_changes.is_empty(), "facts that change no watched answer: no signal")
	var fight: ActionFacts = facts.copy()
	fight.position = "fighting"
	fight.fighting = ActionFacts.YES
	one.update(fight)
	check(heard_changes.size() == 1, "one change of the facts: one signal (got %d)" % heard_changes.size())
	var named: PackedStringArray = heard_changes[0] if not heard_changes.is_empty() else PackedStringArray()
	named.sort()
	check(named == PackedStringArray(["assist", "flee", "stand"]), "it names the watched actions whose answer changed: %s" % ", ".join(named))
	one.update(fight.copy())
	check(heard_changes.size() == 1, "no second signal for the same facts")
	one.heard("A cave troll sends you sprawling with a powerful bash.")
	check(heard_changes.size() == 2 and heard_changes[1].size() == 3, "a bash changes all three, in one signal")
	one.heard("A line that is nothing.")
	one.tick()
	check(heard_changes.size() == 2, "a line of no state, and time that ends nothing: no signal")
	clock_now += 20.0
	one.tick()
	check(heard_changes.size() == 3, "the state running out is a change")
	one.refused(&"flee", "You try to flee, but cannot!")
	check(heard_changes.size() == 4 and heard_changes[3] == PackedStringArray(["flee"]), "a refusal learnt is a change of that action")
	one.unwatch(&"flee")
	clock_now += 40.0
	one.tick()
	check(heard_changes.size() == 4, "an action no longer watched says nothing")

# -- The builder -----------------------------------------------------------------------------------------------

func facts_checks() -> void:
	var facts: ActionFacts = ActionFacts.from({
		"vitals": {"position": "Fighting", "opponent": "a cave troll", "bashed": false, "ride": true, "hp": 40, "wimpy": 50.0, "mana": 12, "mp": 0, "mood": "Brave"},
		"modes": {"hidden": null, "sneak": "S", "climb": "", "mood": "berserk"},
		"room": {"attackers": 2, "ally_fighting": true},
		"group": {"members": 3, "leader_here": false},
		"followers": [{"kind": "mount", "here": true, "state": "following"}, {"kind": "charmie", "here": false, "state": "following"},
			{"kind": "charmie", "here": true, "state": "lost"}],
		"affects": ["Silence", "armour"],
		"place": {"flags": ["INDOORS", "city"], "exits": {"north": ["noride", "door_closed"]}, "dark": false},
	})
	check(facts.position == "fighting" and facts.mood == "berserk", "the words are lower case, the modes' mood wins")
	check(facts.fighting == ActionFacts.YES and facts.pinned == ActionFacts.YES and facts.bashed == ActionFacts.NO
		and facts.riding == ActionFacts.YES, "the fight, the pin, bashed and riding")
	check(facts.slept == ActionFacts.UNSAID and facts.waiting == ActionFacts.UNSAID and facts.swimming == ActionFacts.UNSAID
		and facts.sun == ActionFacts.UNSAID, "what was not said stays unsaid")
	check(facts.at_wimpy == ActionFacts.YES and facts.exhausted == ActionFacts.YES and is_equal_approx(facts.mana, 12.0), "the wimpy, the moves, the mana")
	check(facts.hidden == ActionFacts.NO and facts.sneaking == ActionFacts.YES and facts.climbing == ActionFacts.NO, "the modes")
	check(facts.in_group == ActionFacts.YES and facts.leader_here == ActionFacts.NO and facts.ally_fighting == ActionFacts.YES, "the group")
	check(facts.leading == ActionFacts.YES and facts.mount_here == ActionFacts.YES and facts.followers == ActionFacts.YES
		and facts.followers_here == ActionFacts.NO, "a led mount here, a follower elsewhere, a lost one not counted")
	check(facts.silenced == ActionFacts.YES and facts.dark == ActionFacts.NO, "the effects and the light")
	check(facts.place == PackedStringArray(["city", "indoors"]) and facts.ahead("north") == PackedStringArray(["door_closed", "noride"])
		and facts.ahead("west").is_empty(), "the place and the exits")
	check(facts.signature() == facts.copy().signature() and facts.said().contains("riding=yes"), "a copy has the same signature")
	var other: ActionFacts = facts.copy()
	other.hit_points = 1.0
	check(other.signature() == facts.signature(), "a figure alone does not change the signature")
	other.exits["north"] = PackedStringArray()
	check(other.signature() != facts.signature(), "an exit's flags do")
	var empty: ActionFacts = ActionFacts.from({})
	check(empty.fighting == ActionFacts.UNSAID and empty.position == "" and empty.leading == ActionFacts.UNSAID, "nothing given: nothing said")
	check(ActionFacts.from({"vitals": {"position": "standing", "opponent": null}}).fighting == ActionFacts.NO, "an opponent of null is: not fighting")
	# The whole way: riding, no fight, flee at once; berserk: no flee.
	check(model.state_of(&"flee", facts)["rule"] == "flee.berserk", "berserk: no flee")
	check(model.state_of(&"move.north", facts)["rule"] == "move.pinned", "pinned: no walking")
