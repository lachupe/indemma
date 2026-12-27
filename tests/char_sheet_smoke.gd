# tier: fast
extends "res://tests/test_support.gd"

# MMapper.Char.Stat, .Score and .Burden -- the figures MMapper reads off MUME's replies to `stat`,
# `score` and `info` -- fed through a MumeLink as MMapper writes them (the Burden frame is the one
# MMapper's TestFrontend::charSheetTest checks byte for byte; the others carry the figures of the
# same log replies), and checked where the client consumes them: CharSheet keeps each package with
# its time (the burden is there once), CharVitals.wimpy() reads its own, and the player's frame marks
# wimpy on the hit-point bar. Synthetic: no map, no MMapper.
#
#   ./run.sh --headless --script tests/char_sheet_smoke.gd


const STAT_FRAME: String = ('MMapper.Char.Stat {"affects":[],"alert":"normal","armour":0,"db":24,'
	+ '"gold":0,"mood":"wimpy","neededTp":0,"neededXp":1108995,"ob":131,"pb":0,'
	+ '"text":"OB: 131%, DB: 24%, PB: 0%, Armour: 0%. Wimpy: 111. Mood: wimpy.\\n'
	+ 'Needed: 1,108,995 xp, 0 tp. Gold: 0. Alert: normal.","wimpy":111,"wounds":[]}')

const INFO_FRAME: String = ('MMapper.Char.Score {"abilities":{"con":14,"dex":13,"int":18,"per":12,'
	+ '"str":19,"wil":14,"wis":16},"armour":77,"climb":"You will try to climb even under unsafe '
	+ 'conditions.","copper":59,"db":53,"effects":["shield","strength"],"gold":262,"hp":318,'
	+ '"language":"Westron","mana":81,"maxhp":318,"maxmana":117,"maxmp":135,"mood":"wimpy",'
	+ '"mp":135,"neededTp":0,"neededXp":813903,"ob":93,"pb":93,"renown":"You have gained some '
	+ 'renown in battles against the minions of the Dark Lord.","reply":"info","silver":14,'
	+ '"swim":"You will swim if necessary.","text":"...","tp":301832,"wimpy":315,'
	+ '"wounds":["a light wound at the head (clean)"],"wp":20,"xp":49186097}')

const SCORE_FRAME: String = ('MMapper.Char.Score {"hp":523,"mana":53,"maxhp":523,"maxmana":53,'
	+ '"maxmp":155,"mp":155,"reply":"score","text":"523/523 hits, 53/53 mana, and 155/155 moves."}')

const BURDEN_FRAME: String = ('MMapper.Char.Burden {"pounds":114,"text":"Your equipment weighs one '
	+ 'hundred fourteen pounds. Heavy, but we will manage...",'
	+ '"word":"Heavy, but we will manage..."}')

## A link that never opens a socket.
var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	sheet_checks()
	cut_checks()
	consumer_checks()
	frame_checks()
	if failed:
		print("char sheet smoke FAILED")
		end_test(1)
		return
	print("char sheet smoke OK")
	end_test(0)

func cut_checks() -> void:
	var link := detached_link()
	var sheet := CharSheet.new()
	sheet.listen(link)
	link.receive('MMapper.Char.Stat {"affects":["armour","strength"],"gold":5,"ob":131,"wimpy":111,"wounds":["a scratch"]}')
	link.receive('MMapper.Char.Stat {"affects":["armour"],"complete":false,"ob":90,"wounds":[]}')
	var stat: Dictionary = sheet.section("stat")
	check(int(stat["ob"]) == 90 and int(stat["gold"]) == 5, "a stat cut at the pager brings its new figures and keeps the others")
	check((stat["affects"] as Array).size() == 2 and (stat["wounds"] as Array).size() == 1 and not stat.has("complete"),
		"and ends no effect and heals no wound")
	link.receive('MMapper.Char.Stat {"affects":["armour"],"ob":91,"wounds":[]}')
	stat = sheet.section("stat")
	check((stat["affects"] as Array).size() == 1 and not stat.has("gold"), "the next whole stat replaces it")
	link.receive('MMapper.Char.Languages {"languages":[{"name":"Westron","knowledge":60,"speaking":true},'
		+ '{"name":"Orkish","knowledge":100,"speaking":false}],"speaking":"Westron"}')
	link.receive('MMapper.Char.Languages {"complete":false,"languages":[{"name":"Westron","knowledge":60,"speaking":true}],"speaking":"Westron"}')
	check(sheet.languages().size() == 2, "a cut table of languages forgets none")
	link.free()
	sheet.free()

func sheet_checks() -> void:
	check(MumeLink.MODULES.has("MMapper.Char 1"), "the client subscribes to MMapper.Char")
	var link := detached_link()
	var sheet := CharSheet.new()
	sheet.listen(link)
	var changes: Array[String] = []
	sheet.changed.connect(func(which: String) -> void: changes.append(which))

	check(sheet.value("ob") == null, "nothing is known before a reply")
	check(sheet.age("stat") < 0.0, "a section never received has no age")

	link.receive(STAT_FRAME)
	check(changes == ["stat"], "a Stat changes the stat section")
	check(int(sheet.value("ob")) == 131 and int(sheet.value("wimpy")) == 111, "stat's figures")
	check(int(sheet.value("neededXp")) == 1108995, "numbers arrive as numbers")
	check(sheet.value("affects") is Array and (sheet.value("affects") as Array).is_empty(),
		"an empty affects list is known and empty")
	check(sheet.value("silver") == null, "a figure stat does not state stays unknown")
	check(sheet.age("stat") >= 0.0 and sheet.age("stat") < 5.0, "the section has an age")

	link.receive(INFO_FRAME)
	check(changes == ["stat", "score"], "a Score changes the score section")
	check(int(sheet.value("ob")) == 93, "the newest reply wins where two state a figure")
	check(int(sheet.section("stat")["ob"]) == 131, "and each section keeps its own")
	check(int(sheet.value("abilities")["str"]) == 19, "abilities")
	check(int(sheet.value("silver")) == 14 and str(sheet.value("language")) == "Westron", "info's figures")
	check(sheet.value("wounds") == ["a light wound at the head (clean)"], "wounds, as MUME words them")

	link.receive(SCORE_FRAME)
	var score: Dictionary = sheet.section("score")
	check(int(score["hp"]) == 523 and int(score["maxmana"]) == 53, "a one-line score refreshes the pools")
	check(int(score["xp"]) == 49186097 and score["effects"] == ["shield", "strength"],
		"without dropping what info said")
	check(int(sheet.received["score"]) == 2, "both Scores are counted")

	var tied := CharSheet.new()
	tied.clock = func() -> float: return 7.0
	tied.receive(Protocol.MMAPPER_CHAR_STAT, {"ob": 1})
	tied.receive(Protocol.MMAPPER_CHAR_SCORE, {"ob": 2, "db": 3})
	tied.receive(Protocol.MMAPPER_CHAR_STAT, {"ob": 4})
	tied.receive(Protocol.MMAPPER_CHAR_SCORE, {"hp": 5})
	check(tied.value("ob") == 4 and tied.value("db") == 3, "arrival order wins per field within a millisecond")
	tied.free()
	link.receive(BURDEN_FRAME)
	check(int(sheet.section("burden")["pounds"]) == 114, "the burden")
	check(str(sheet.value("word")) == "Heavy, but we will manage...", "and MUME's word for it")

	var before: int = changes.size()
	link.receive('MMapper.Char.Item {"action":"wear","text":"x"}')
	link.receive('MMapper.Char.Stat [1,2]')
	check(changes.size() == before, "other packages and malformed payloads are ignored")

	sheet.clear()
	check(sheet.value("ob") == null and sheet.age("stat") < 0.0, "clear() forgets everything")
	check(changes.back() == "", "and says so")
	link.free()
	sheet.free()

func consumer_checks() -> void:
	var link := detached_link()
	var sheet := CharSheet.new()
	sheet.listen(link)
	var vitals := CharVitals.new()
	vitals.listen(link)
	vitals.sheet = sheet
	var ticks: Array[int] = [0]
	vitals.vitals_changed.connect(func() -> void: ticks[0] += 1)

	check(sheet.section("burden").is_empty(), "no burden before MMapper publishes one")
	check(vitals.wimpy() < 0.0, "no wimpy before a stat")

	link.receive(BURDEN_FRAME)
	var burden: Dictionary = sheet.section("burden")
	check(int(burden.get("pounds", -1)) == 114, "CharSheet's burden section gives the pounds")
	check(str(burden.get("word", "")) == "Heavy, but we will manage...", "and MUME's word")

	link.receive(STAT_FRAME)
	check(is_equal_approx(vitals.wimpy(), 111.0), "CharVitals.wimpy() from stat")
	check(ticks[0] == 1, "a new wimpy is a vitals change")
	link.receive(SCORE_FRAME)
	check(is_equal_approx(vitals.wimpy(), 111.0), "a score without wimpy leaves it")
	check(ticks[0] == 2 and vitals.figures("hp") == "523/523" and vitals.figures("mana") == "53/53"
		and vitals.figures("mp") == "155/155", "score updates the three avatar pools in one signal")
	link.receive(INFO_FRAME)
	check(is_equal_approx(vitals.wimpy(), 315.0), "info's flee threshold replaces it")

	sheet.clear()
	check(sheet.section("burden").is_empty(), "the burden goes with the link")
	vitals.clear()
	check(vitals.wimpy() < 0.0, "and so does wimpy")
	link.free()
	sheet.free()
	vitals.free()

func frame_checks() -> void:
	var link := detached_link()
	var vitals := CharVitals.new()
	var sheet := CharSheet.new()
	vitals.sheet = sheet
	sheet.listen(link)
	vitals.listen(link)
	var frame := UnitFrame.new()
	link.receive('Char.Vitals {"hp":300,"maxhp":400}')
	frame.show_vitals(vitals)
	check(frame.wimpy < 0.0 and frame.hp.marker < 0.0, "no mark before a stat")
	link.receive(STAT_FRAME)
	frame.show_vitals(vitals)
	check(is_equal_approx(frame.wimpy, 111.0), "the frame takes wimpy from CharVitals")
	check(is_equal_approx(frame.hp.marker, 111.0 / 400.0), "and marks it on the hit-point bar")
	link.receive('MMapper.Char.Stat {"affects":[],"wimpy":0,"wounds":[]}')
	frame.show_vitals(vitals)
	check(frame.hp.marker < 0.0, "fighting to the death leaves no mark")
	link.free()
	sheet.free()
	vitals.free()
	frame.free()
