# tier: fast
extends "res://tests/test_support.gd"

# The character's troubles as the live flags tell them (EffectBubbles, src/runtime/hud/effect_bubbles.gd), synthetic: the
# class alone, with a CharVitals, a CharSheet and a GroupState fed their packages by hand (receive(), no link).
# It was a row of bubbles in the band's right corner; since 2026-10-02 it draws nothing and is the source the
# effects strip reads its troubles from (tests/effects_strip_smoke.gd has the words on the status line, their
# order there, their colour, the strip's timed refresh and the effects CharAffects adds). The checks that were
# about the bubbles' nodes (which node, its colour, its tooltip, the row's visibility) ask the source the same
# question instead: which trouble is on (shown()), and where it came from (current()). Here:
#   - each source and which one wins: the player's own Group member, then Char.Vitals, then the last stat's words,
#     each named in what current() says; another member's affects are not the player's; a "no" from the group
#     stands against a "yes" further down;
#   - up, down and up again;
#   - freshness: a stat's words count only while younger than StatsBar.STALE, and a new stat brings them back;
#     the source's line says how old; out of the game nothing is on, at once;
#   - the wounds: counted, listed, from the newer of stat and info, gone when the newest says none;
#   - order and number: EFFECTS' order with the wounds last whichever came up first, all eight at once, one
#     word per trouble whatever says it;
#   - hungry and thirsty from MMapper.Char.Needs (CharSheet.needs, FIX.188): up over the group's login
#     false, down on false; a newer group change and a newer stat decide;
#   - the edges: nothing bound, null parts, words and keys it does not know, values of the wrong type, forty
#     wounds, the sheet and the group cleared, nothing left behind at the end.
#
#   ./run.sh --headless --script tests/effect_bubbles_smoke.gd

const ALL: Array = ["Hungry", "Thirsty", "Blind", "Poisoned", "Bleeding", "Snared", "Asleep"]

var failed: bool = false
var playing: bool = true
var vitals: CharVitals
var sheet: CharSheet
var group: GroupState

func orphans() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

func in_game() -> bool:
	return playing

## The words of the troubles that are on, in the source's order.
func shown(row: EffectBubbles) -> Array:
	return row.shown()

## Where a trouble that is on came from, as the source says it.
func tip(row: EffectBubbles, key: String) -> String:
	return str(row.current().get(key, "(not on)"))

## Whether anything is on.
func any(row: EffectBubbles) -> bool:
	return not row.current().is_empty()

## A fresh source bound to fresh state.
func fresh_row() -> EffectBubbles:
	for old: Node in [vitals, sheet, group]:
		if old != null:
			old.free()
	vitals = CharVitals.new()
	sheet = CharSheet.new()
	group = GroupState.new()
	var row := EffectBubbles.new()
	row.bind(vitals, sheet, group, SessionGate.playing_when(in_game))
	return row

## Makes the last `part` of the sheet `seconds` old.
func age_sheet(part: String, seconds: float) -> void:
	sheet.received_at[part] = sheet.now() - seconds

func run() -> void:
	await settle(2)
	var orphans_before: int = orphans()

	# -- Nothing bound, nothing to show --
	var bare := EffectBubbles.new()
	await settle(2)
	check(not any(bare) and bare.shown().is_empty(),
		"bound to nothing: nothing on, no error")
	bare.bind(null, null, null, SessionGate.playing_when(in_game))
	check(not any(bare) and bare.wound_list().is_empty() and bare.own_member().is_empty(),
		"in the game with no vitals, sheet or group: still nothing, no error")
	bare = null

	var row: EffectBubbles = fresh_row()
	check(not any(row) and shown(row).is_empty() and row is RefCounted,
		"nothing troubles the character: nothing on; the source is no node and draws nothing")

	# -- From the player's own Group member; up, down, up --
	group.receive("Group.Set", [
		{"id": 1, "name": "Tester", "type": "you", "hungry": true, "blind": false},
		{"id": 2, "name": "Friend", "type": "ally", "poison": true, "thirsty": true},
	])
	check(any(row) and shown(row) == ["Hungry"], "hungry from the player's own member, and nobody else's poison: %s" % [shown(row)])
	check(tip(row, "hungry") == "Hungry (from group (GMCP))", "its line names the source: %s" % tip(row, "hungry"))
	check(row.live("hungry") == [1, "group (GMCP)"] and row.live("blind") == [0, "group (GMCP)"] and row.live("poison") == [-1, ""]
		and row.word_of("hungry") == "Hungry",
		"what the live sources say of a flag: yes, no, or nothing said (the strip's rule for an effect CharAffects lists too)")
	group.receive("Group.Update", {"id": 1, "hungry": false})
	check(not any(row) and shown(row).is_empty(), "the affect down: nothing on")
	group.receive("Group.Update", {"id": 1, "hungry": true})
	check(any(row) and shown(row) == ["Hungry"], "up again: the same word")
	group.receive("Group.Set", [{"id": 1, "name": "Tester", "type": "You", "hungry": true}])
	check(shown(row) == ["Hungry"], "the member's type is read whatever its case")
	group.receive("Group.Set", [{"id": 2, "name": "Friend", "type": "ally", "hungry": true}])
	check(not any(row), "a group without the player's own member says nothing")

	# -- From Char.Vitals --
	vitals.receive("Char.Vitals", {"blind": true, "slept": 1, "snared": false, "poison": 0})
	check(shown(row) == ["Blind", "Asleep"], "blind and asleep from Char.Vitals, a boolean or a number: %s" % [shown(row)])
	check(tip(row, "blind") == "Blind (from Char.Vitals)" and tip(row, "slept") == "Asleep (from Char.Vitals)",
		"named as the source: %s" % tip(row, "blind"))
	group.receive("Group.Set", [{"id": 1, "type": "you", "blind": false}])
	check(shown(row) == ["Asleep"], "the group's no stands against Char.Vitals' yes: the livest source first: %s" % [shown(row)])
	vitals.receive("Char.Vitals", {"slept": false})
	check(not any(row) and row.live("slept") == [0, "Char.Vitals"], "and Char.Vitals' own no takes it down")

	# -- From the last stat, while it is fresh --
	row = fresh_row()
	sheet.receive("MMapper.Char.Stat", {"ob": 60, "condition": ["Thirsty ", "hungry", "hunger"],
		"affects": ["poison", "bleeding", "entangled", "sanctuary", 5, null, "armour"]})
	check(shown(row) == ["Hungry", "Thirsty", "Poisoned", "Bleeding", "Snared"],
		"the stat's words, whatever their case, and none for a word it does not know: %s" % [shown(row)])
	check(row.current().size() == 5, "hungry said twice (hungry, hunger) is one trouble: %d" % row.current().size())
	check(tip(row, "thirsty") == "Thirsty (from your last stat, 0 s ago)", "its line says it is from the stat and how old: %s" % tip(row, "thirsty"))
	age_sheet("stat", 599.0)
	check(shown(row).size() == 5 and tip(row, "thirsty") == "Thirsty (from your last stat, 9 min ago)",
		"just under the limit it still counts, and the age is said: %s" % tip(row, "thirsty"))
	age_sheet("stat", StatsBar.STALE + 1.0)
	check(not any(row) and shown(row).is_empty(), "an old stat's words no longer count: nothing says when they end")
	sheet.receive("MMapper.Char.Stat", {"condition": ["thirsty"], "affects": []})
	check(shown(row) == ["Thirsty"] and tip(row, "thirsty").ends_with("0 s ago)"),
		"a new stat brings back what it says: %s" % [shown(row)])
	group.receive("Group.Set", [{"id": 1, "type": "you", "thirsty": false, "hungry": "yes"}])
	check(not any(row), "the group's no stands against the stat's word too, and a value that is not yes or no says nothing")
	group.receive("Group.Set", [{"id": 1, "type": "you", "thirsty": true}])
	vitals.receive("Char.Vitals", {"thirsty": true})
	check(shown(row) == ["Thirsty"] and row.current().size() == 1 and tip(row, "thirsty") == "Thirsty (from group (GMCP))",
		"said by all three, it is one trouble, the group's")
	sheet.receive("MMapper.Char.Stat", {"condition": "thirsty", "affects": {"blind": true}})
	group.clear()
	vitals.receive("Char.Vitals", {"thirsty": false})
	check(not any(row), "a stat whose lists are not lists says nothing, and raises no error")

	# -- The wounds --
	sheet.receive("MMapper.Char.Stat", {"wounds": "none"})
	check(not any(row), "wounds that are not a list are none")
	sheet.receive("MMapper.Char.Stat", {"wounds": ["a light wound at the head (clean)", "a deep wound at the leg (clean)"]})
	check(shown(row) == ["Wounds 2"], "the wounds are counted: %s" % [shown(row)])
	check(tip(row, "wounds") == "Wounds (from your last stat, 0 s ago):\n- a light wound at the head (clean)\n- a deep wound at the leg (clean)",
		"and each listed, with where it came from: %s" % tip(row, "wounds"))
	age_sheet("stat", 30.0)
	sheet.receive("MMapper.Char.Score", {"wounds": ["a deep wound at the leg (clean)"]})
	check(shown(row) == ["Wounds 1"] and tip(row, "wounds").begins_with("Wounds (from your last info, 0 s ago):"),
		"a newer info wins over the stat: %s / %s" % [shown(row), tip(row, "wounds")])
	age_sheet("score", 60.0)
	check(shown(row) == ["Wounds 2"] and tip(row, "wounds").begins_with("Wounds (from your last stat, 30 s ago):"),
		"and the stat again where it is the newer: %s" % tip(row, "wounds"))
	age_sheet("stat", StatsBar.STALE + 100.0)
	age_sheet("score", StatsBar.STALE + 200.0)
	check(shown(row) == ["Wounds 2"] and tip(row, "wounds").begins_with("Wounds (from your last stat, 11 min ago):"),
		"old wounds stay, with their age: only a new stat can say they healed: %s" % tip(row, "wounds"))
	sheet.receive("MMapper.Char.Stat", {"wounds": []})
	check(not any(row), "the newest stat says no wounds: the word goes, whatever the older info said")
	var many: Array = []
	for i: int in range(40):
		many.append("wound %d" % i)
	sheet.receive("MMapper.Char.Stat", {"wounds": many})
	check(shown(row) == ["Wounds 40"] and tip(row, "wounds").count("\n- ") == 40, "forty wounds are forty, each listed")
	sheet.receive("MMapper.Char.Stat", {"wounds": [3, null, {"where": "arm"}]})
	check(shown(row) == ["Wounds 3"] and tip(row, "wounds").count("\n- ") == 3, "wounds that are not text are still counted, without an error")

	# -- Order, and all at once --
	row = fresh_row()
	sheet.receive("MMapper.Char.Stat", {"wounds": ["a", "b", "c"]})
	vitals.receive("Char.Vitals", {"slept": true})
	group.receive("Group.Set", [{"id": 1, "type": "you", "poison": true}])
	vitals.receive("Char.Vitals", {"hungry": true})
	check(shown(row) == ["Hungry", "Poisoned", "Asleep", "Wounds 3"],
		"the source keeps its own order, whichever trouble came up first: %s" % [shown(row)])
	group.receive("Group.Set", [{"id": 1, "type": "you", "hungry": true, "thirsty": true, "blind": true, "poison": true,
		"wound": true, "snared": true, "slept": true, "bashed": true, "frog": true}])
	check(shown(row) == ALL + ["Wounds 3"], "all seven and the wounds at once, in order, and nothing for a key it does not know: %s" % [shown(row)])
	check(row.current().size() == 8, "eight troubles")
	for i: int in range(20):
		row.current()
	check(row.current().size() == 8 and shown(row) == ALL + ["Wounds 3"], "asked twenty times more: the same eight, no duplicate")
	check(row.current().keys() == ["hungry", "thirsty", "blind", "poison", "wound", "snared", "slept", "wounds"],
		"each under its key: %s" % [row.current().keys()])

	# -- Leaving the game --
	playing = false
	check(not any(row) and shown(row).is_empty(), "out of the game nothing is on, at once")
	playing = true
	check(shown(row) == ALL + ["Wounds 3"], "back in the game: all of them (the strip's own timer shows them again: tests/effects_strip_smoke.gd)")
	group.receive("Group.Update", {"id": 1, "blind": false})
	check(not "Blind" in shown(row), "an affect that goes down is no longer on")
	check(shown(row) == ["Hungry", "Thirsty", "Poisoned", "Bleeding", "Snared", "Asleep", "Wounds 3"], "the others stay, in order")

	# -- The link going away --
	sheet.clear()
	check(not "Wounds 3" in shown(row) and shown(row).size() == 6, "the sheet forgotten: the wounds go: %s" % [shown(row)])
	group.clear()
	check(shown(row) == ["Hungry", "Asleep"] and tip(row, "slept") == "Asleep (from Char.Vitals)",
		"the group gone: what Char.Vitals said earlier shows again: %s" % [shown(row)])
	vitals.vitals.clear()
	check(not any(row) and shown(row).is_empty(), "and with nothing said anywhere, nothing is on")

	# -- FIX.188: hunger and thirst from MMapper.Char.Needs (CharSheet.needs) --
	row = fresh_row()
	group.receive("Group.Set", [{"id": 1, "type": "you", "hungry": false, "thirsty": false}])
	check(not any(row), "Group's login: not hungry, not thirsty")
	sheet.receive(Protocol.MMAPPER_CHAR_NEEDS, {"hungry": true})
	check(shown(row) == ["Hungry"] and tip(row, "hungry") == "Hungry (from MUME's lines)",
		"\"You begin to feel hungry.\": on over the group's login false, named as from MUME's lines: %s" % [shown(row)])
	sheet.receive(Protocol.MMAPPER_CHAR_NEEDS, {"thirsty": true})
	check(shown(row) == ["Hungry", "Thirsty"], "\"You are thirsty.\" without MMapper's rule: on by its words: %s" % [shown(row)])
	sheet.receive(Protocol.MMAPPER_CHAR_NEEDS, {"hungry": false})
	check(shown(row) == ["Thirsty"] and row.live("hungry") == [0, "MUME's lines"], "Char.Needs hungry false ends the hunger: %s" % [shown(row)])
	sheet.receive(Protocol.MMAPPER_CHAR_NEEDS, {"hungry": true})
	sheet.receive(Protocol.MMAPPER_CHAR_NEEDS, {"hungry": false})
	check(shown(row) == ["Thirsty"], "hungry up then down again ends it")
	# A change of the group's member after the line is newer than it: it counts.
	sheet.needs.told["thirsty"]["at"] = sheet.now() - 5.0
	group.receive("Group.Update", {"id": 1, "thirsty": true})
	group.receive("Group.Update", {"id": 1, "thirsty": false})
	check(shown(row).is_empty() and row.live("thirsty") == [0, "group (GMCP)"],
		"the group's member changing thirsty after the line: the group's newer no wins: %s" % [shown(row)])
	sheet.receive(Protocol.MMAPPER_CHAR_NEEDS, {"thirsty": true})
	sheet.needs.told["thirsty"]["at"] = sheet.now() + 1.0
	check(shown(row) == ["Thirsty"], "and a line after that change wins again")
	# A stat newer than the line that lists the condition decides.
	row = fresh_row()
	group.receive("Group.Set", [{"id": 1, "type": "you", "hungry": false, "thirsty": false}])
	sheet.receive(Protocol.MMAPPER_CHAR_NEEDS, {"thirsty": true})
	check(shown(row) == ["Thirsty"], "thirsty from the line")
	# The group's login a minute ago, the line half a minute ago, then the stats.
	row.group_changed_at["thirsty"] = sheet.now() - 60.0
	sheet.needs.told["thirsty"]["at"] = sheet.now() - 30.0
	sheet.receive("MMapper.Char.Stat", {"condition": [], "affects": []})
	check(shown(row).is_empty(), "a newer stat whose condition lacks thirsty takes it down: %s" % [shown(row)])
	sheet.receive("MMapper.Char.Stat", {"condition": ["thirsty"], "affects": []})
	check(shown(row) == ["Thirsty"] and tip(row, "thirsty").begins_with("Thirsty (from your last stat"), "and one that lists it keeps it, from stat: %s %s" % [shown(row), tip(row, "thirsty")])
	sheet.receive(Protocol.MMAPPER_CHAR_NEEDS, {"hungry": false})
	check(shown(row) == ["Thirsty"], "hungry false does not end thirst: %s" % [shown(row)])
	sheet.clear()
	check(sheet.needs.told.is_empty() and not any(row), "the sheet cleared (the link gone): the needs are forgotten")

	# -- ARCH.8 slice 3: MMapper.Char.Needs is the only source --
	var gated := CharNeeds.new()
	gated.receive(Protocol.MMAPPER_LOG_LINE, {"plain": "You are hungry.", "rule": "d.s.hunger"})
	gated.receive(Protocol.MMAPPER_CHAR_COMMAND, {"action": "eat", "successes": 1.0})
	check(gated.state("hungry") == -1, "Log.Line and Char.Command are not read for the needs")
	gated.receive(Protocol.MMAPPER_CHAR_NEEDS, {"hungry": false, "thirsty": true})
	check(gated.state("hungry") == 0 and gated.state("thirsty") == 1, "Char.Needs sets both")
	gated.receive(Protocol.MMAPPER_CHAR_NEEDS, {"thirsty": false})
	check(gated.state("hungry") == 0 and gated.state("thirsty") == 0, "a need the package leaves out keeps what it was")
	gated.clear()
	check(gated.state("thirsty") == -1, "cleared: nothing said")

	# -- Nothing left behind --
	row = null
	for node: Node in [vitals, sheet, group]:
		node.free()
	vitals = null
	sheet = null
	group = null
	await settle(3)
	check(orphans() == orphans_before, "no node is left over: %d orphans, %d before" % [orphans(), orphans_before])

	if not failed:
		print("PASS: the troubles' source: each source and which wins, up and down, freshness, wounds, order, all at once, the edges")
	end_test(1 if failed else 0)
