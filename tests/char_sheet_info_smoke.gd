# tier: fast
extends "res://tests/test_support.gd"

# The head of `info`'s sheet in MMapper.Char.Score (TODO 10.4; MMapper from 2026-10-02 on): sex, race, age,
# played, session, name, title, level, height, weight, perception, alertness, alignment, welcome, war.
# LIVE_FRAME is the message for the user's live `info` of 2026-10-02 (Idwar, level 2), verbatim as MMapper's
# side wrote it down (docs/specs/mmapper_frontend_protocol_spec.md has the same one with a shorter `text`),
# line breaks between the fields included: the names are read exactly as the JSON has them, which is what
# this guards (the inn dialog read snake_case where MMapper sent camelCase). Checked: every accessor of
# CharSheet on it; a score that has none of the fields; a one-line `score` and a second
# `info` merged over it; fields of the wrong kind; which alertness wins; the freshness marks; and the two
# plain lines the sheet's window shows. Synthetic: no map, no MMapper.
#
#   ./run.sh --headless --script tests/char_sheet_info_smoke.gd

const WindowScript = preload("res://src/runtime/hud/character_sheet_window.gd")

const LIVE_FRAME: String = r"""MMapper.Char.Score {"abilities":{"con":16,"dex":17,"int":11,"per":15,"str":18,"wil":15,"wis":9},
 "age":{"months":6,"years":19},"alertness":"normal",
 "alignment":"You are a well-meaning person, always glad to help your friends.",
 "armour":19,"copper":70,"db":-24,"effects":[],"height":"five feet nine","hp":52,
 "language":"Westron","level":2,"mana":64,"maxhp":52,"maxmana":64,"maxmp":126,"mood":"wimpy",
 "mp":126,"name":"Idwar","neededTp":59,"neededXp":1522,"ob":20,"pb":26,
 "perception":{"hearing":-31,"smell":-60,"vision":40},"played":"4 hours","race":"Eriadorian",
 "renown":"You are not known for any acts of war.","reply":"info","session":"10 mins",
 "sex":"male","silver":3,"text":"You are a male Eriadorian.\nYou are 19 years and 6 months old.\n...\nYou are speaking Westron.",
 "title":"the Man Adventurer","tp":241,"war":"You are not known for any acts of war.",
 "weight":"eleven stone and eleven pounds","welcome":["Fornost"],"wimpy":13,"wounds":[],"xp":1478}"""

## Every name the head of the sheet comes under, as the JSON has it.
const HEAD_KEYS: PackedStringArray = ["sex", "race", "age", "played", "session", "name", "title", "level",
	"height", "weight", "perception", "alertness", "alignment", "welcome", "war"]

## A Score of the figures only (tests/char_sheet_smoke.gd's frame).
const BARE_FRAME: String = ('MMapper.Char.Score {"abilities":{"con":14,"dex":13,"int":18,"per":12,'
	+ '"str":19,"wil":14,"wis":16},"armour":77,"copper":59,"db":53,"effects":["shield","strength"],"gold":262,'
	+ '"hp":318,"language":"Westron","mana":81,"maxhp":318,"maxmana":117,"maxmp":135,"mood":"wimpy",'
	+ '"mp":135,"neededTp":0,"neededXp":813903,"ob":93,"pb":93,"renown":"You have gained some '
	+ 'renown in battles against the minions of the Dark Lord.","reply":"info","silver":14,'
	+ '"text":"...","tp":301832,"wimpy":315,"wounds":[],"wp":20,"xp":49186097}')

const SCORE_FRAME: String = ('MMapper.Char.Score {"hp":40,"mana":64,"maxhp":52,"maxmana":64,'
	+ '"maxmp":126,"mp":100,"reply":"score","text":"40/52 hits, 64/64 mana, and 100/126 moves."}')

## An old character's sheet, as the spec's old wordings give it: days in the age, no session, no title,
## several places, war points (so no `war`).
const ELDER_FRAME: String = ('MMapper.Char.Score {"age":{"days":29,"months":11,"years":55},"level":26,'
	+ '"name":"Sardar","perception":{"hearing":-24,"smell":-24,"vision":0},"played":"2 months, 21 days and 17 hours",'
	+ '"race":"Black Numenorean","renown":"You have gained some renown.","reply":"info","sex":"female",'
	+ '"welcome":["Bree","the Blue Mountains"],"wp":20,"xp":5}')

const STAT_FRAME: String = 'MMapper.Char.Stat {"affects":[],"alert":"paranoid","ob":7,"wounds":[]}'

## A link that never opens a socket.
var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	live_checks()
	bare_checks()
	merge_checks()
	alertness_checks()
	freshness_checks()
	window_checks()
	if failed:
		print("char sheet info smoke FAILED")
		end_test(1)
		return
	print("char sheet info smoke OK")
	end_test(0)

## Makes everything the sheet (and the modes) heard `seconds` older.
func age_by(sheet: CharSheet, seconds: float, modes: CharModes = null) -> void:
	for part: String in sheet.stated_at:
		var times: Dictionary = sheet.stated_at[part]
		for key: Variant in times:
			times[key] = float(times[key]) - seconds
	for part: String in sheet.received_at:
		sheet.received_at[part] = float(sheet.received_at[part]) - seconds
	if modes != null:
		for key: String in modes.received_at:
			modes.received_at[key] = float(modes.received_at[key]) - seconds

func live_checks() -> void:
	var link := detached_link()
	var sheet := CharSheet.new()
	sheet.listen(link)
	check(sheet.who().is_empty() and sheet.progress().is_empty() and sheet.senses().is_empty()
		and sheet.alignment().is_empty() and sheet.welcome().is_empty(), "nothing before a reply")

	link.receive(LIVE_FRAME)
	check(int(sheet.received["score"]) == 1, "the live frame parses and is a Score")
	var score: Dictionary = sheet.section("score")
	for key: String in HEAD_KEYS:
		check(score.has(key), "the frame has `%s` under that name" % key)

	var who: Dictionary = sheet.who()
	check(who.get("name") == "Idwar", "name: %s" % who)
	check(who.get("title") == "the Man Adventurer", "title: %s" % who)
	check(who.get("level") is int and who.get("level") == 2, "level, a whole number: %s" % who)
	check(who.get("sex") == "male" and who.get("race") == "Eriadorian", "sex and race: %s" % who)
	check(who.get("age") == {"years": 19, "months": 6}, "age, without the days MUME did not state: %s" % who)
	check(who.get("height") == "five feet nine", "height: %s" % who)
	check(who.get("weight") == "eleven stone and eleven pounds", "weight: %s" % who)
	check(who.get("language") == "Westron", "language: %s" % who)
	check(who.size() == 9, "and nothing else: %s" % who)
	check(CharSheet.age_words(who.get("age")) == "19 years, 6 months", "the age in words: %s" % CharSheet.age_words(who.get("age")))

	check(sheet.progress() == {"played": "4 hours", "session": "10 mins",
		"war": "You are not known for any acts of war."}, "progress: %s" % sheet.progress())
	var senses: Dictionary = sheet.senses()
	check(senses.get("perception") == {"vision": 40, "hearing": -31, "smell": -60}, "perception, signed: %s" % senses)
	check(senses.get("alertness") == "normal" and senses.get("alertness_from") == "info", "alertness from info: %s" % senses)
	check(sheet.alignment() == "You are a well-meaning person, always glad to help your friends.",
		"alignment: %s" % sheet.alignment())
	check(sheet.welcome() == PackedStringArray(["Fornost"]), "welcome: %s" % sheet.welcome())

	# The figures the sheet already read are as before.
	check(int(sheet.value("ob")) == 20 and int(sheet.value("db")) == -24 and int(sheet.value("neededXp")) == 1522
		and int(sheet.value("abilities")["str"]) == 18 and int(sheet.value("silver")) == 3, "the figures, as before")
	check(sheet.value("gold") == null and sheet.value("wp") == null, "what the paste did not state stays unknown")

	sheet.clear()
	check(sheet.who().is_empty() and sheet.senses().is_empty() and sheet.welcome().is_empty(), "clear() forgets the head")
	link.free()
	sheet.free()

func bare_checks() -> void:
	var link := detached_link()
	var sheet := CharSheet.new()
	sheet.listen(link)
	link.receive(BARE_FRAME)
	check(sheet.who() == {"language": "Westron"}, "a score without the head: only the language of who(): %s" % sheet.who())
	check(sheet.progress().is_empty(), "no played, session or war: %s" % sheet.progress())
	check(sheet.senses().is_empty(), "no senses: %s" % sheet.senses())
	check(sheet.alignment() == "" and sheet.welcome().is_empty(), "no alignment, no welcome")
	check(CharSheet.age_words(sheet.who().get("age")) == "", "no age in words")
	check(sheet.age_of(PackedStringArray(["played", "session", "war"])) < 0.0, "and their dot is hollow")
	check(int(sheet.value("ob")) == 93 and str(sheet.value("renown")).begins_with("You have gained"), "its figures are read as before")

	# Fields of another kind than the spec's are left out, not guessed at.
	link.receive('MMapper.Char.Score {"age":"old","level":"two","perception":[1,2,3],"welcome":"Fornost",'
		+ '"name":7,"alignment":{},"alertness":null,"reply":"info"}')
	check(sheet.who() == {"language": "Westron"}, "wrong kinds are not read: %s" % sheet.who())
	check(sheet.senses().is_empty() and sheet.alignment() == "" and sheet.welcome().is_empty(), "nor the others")
	# The inn dialog's trap: other spellings of the names are not the names.
	link.receive('MMapper.Char.Score {"Sex":"male","time_played":"4 hours","Perception":{"vision":1},"reply":"info"}')
	check(not sheet.who().has("sex") and sheet.progress().is_empty() and sheet.senses().is_empty(), "other spellings are not read")
	link.free()
	sheet.free()

func merge_checks() -> void:
	var link := detached_link()
	var sheet := CharSheet.new()
	sheet.listen(link)
	link.receive(LIVE_FRAME)
	link.receive(SCORE_FRAME)
	check(int(sheet.value("hp")) == 40, "a one-line score refreshes the pools")
	check(sheet.who().get("name") == "Idwar" and sheet.welcome().size() == 1
		and sheet.senses().get("perception", {}).get("vision") == 40, "and leaves the head standing")

	link.receive(ELDER_FRAME)
	var who: Dictionary = sheet.who()
	check(who.get("age") == {"years": 55, "months": 11, "days": 29}, "a newer sheet's age, days and all: %s" % who)
	check(CharSheet.age_words(who.get("age")) == "55 years, 11 months, 29 days", "in words")
	check(who.get("name") == "Sardar" and who.get("race") == "Black Numenorean" and who.get("level") == 26, "its name, race and level")
	check(sheet.welcome() == PackedStringArray(["Bree", "the Blue Mountains"]), "welcome is replaced whole: %s" % sheet.welcome())
	check(sheet.senses().get("perception") == {"vision": 0, "hearing": -24, "smell": -24}, "and so is the perception")
	# MMapper's replay cache merges the same way: what the newer sheet does not state keeps its older value.
	check(who.get("title") == "the Man Adventurer" and sheet.progress().get("session") == "10 mins",
		"a field the newer sheet does not state keeps its value, as every Score field does")

	link.receive('MMapper.Char.Score {"age":{"years":1,"months":1},"reply":"info"}')
	check(sheet.who().get("age") == {"years": 1, "months": 1}, "an age without days drops the older days")
	check(CharSheet.age_words(sheet.who().get("age")) == "1 year, 1 month", "one of each is singular")

	# MMapper.Char.Level states the level too: the newest statement is who()'s.
	link.receive('MMapper.Char.Level {"level":27,"xp":10,"neededXp":5,"tp":1,"neededTp":0}')
	check(sheet.who().get("level") == 27, "a newer Char.Level is the level: %s" % sheet.who())
	link.free()
	sheet.free()

func alertness_checks() -> void:
	var link := detached_link()
	var sheet := CharSheet.new()
	sheet.listen(link)
	var modes := CharModes.new()
	modes.listen(link)

	link.receive(STAT_FRAME)
	check(sheet.senses(modes) == {"alertness": "paranoid", "alertness_from": "stat"}, "stat's `alert` alone: %s" % sheet.senses(modes))
	age_by(sheet, 60.0, modes)
	link.receive(LIVE_FRAME)
	check(sheet.senses(modes).get("alertness") == "normal" and sheet.senses(modes).get("alertness_from") == "info",
		"a later info wins over stat: %s" % sheet.senses(modes))
	age_by(sheet, 60.0, modes)
	link.receive(STAT_FRAME)
	check(sheet.senses(modes).get("alertness") == "paranoid" and sheet.senses(modes).get("alertness_from") == "stat",
		"a later stat wins over info: %s" % sheet.senses(modes))
	age_by(sheet, 60.0, modes)
	link.receive('Char.Vitals {"alertness":"Careful"}')
	check(sheet.senses(modes).get("alertness") == "careful" and sheet.senses(modes).get("alertness_from") == "vitals",
		"a later Char.Vitals wins over both, in lower case: %s" % sheet.senses(modes))
	check(sheet.senses().get("alertness") == "paranoid", "without the modes, the sheet's own newest")
	age_by(sheet, 60.0, modes)
	link.receive(LIVE_FRAME)
	check(sheet.senses(modes).get("alertness") == "normal" and sheet.senses(modes).get("alertness_from") == "info",
		"and an info after it wins again: %s" % sheet.senses(modes))
	link.receive('Char.Vitals {"alertness":"Paranoid"}')
	check(sheet.senses(modes).get("alertness_from") == "vitals", "said at the same moment, GMCP's is taken")
	check(sheet.senses(modes).get("perception") == {"vision": 40, "hearing": -31, "smell": -60}, "the perception beside it")
	link.free()
	sheet.free()
	modes.free()

func freshness_checks() -> void:
	var link := detached_link()
	var sheet := CharSheet.new()
	sheet.listen(link)
	var head := PackedStringArray(["sex", "race", "age", "name", "title", "height", "weight"])
	var senses := PackedStringArray(["perception", "alertness"])
	check(CharSheet.dot(sheet.age_of(head)) == "never", "hollow before info")
	link.receive(LIVE_FRAME)
	check(CharSheet.dot(sheet.age_of(head)) == "fresh" and CharSheet.dot(sheet.age_of(senses)) == "fresh", "green after info")
	age_by(sheet, 300.0)
	link.receive(SCORE_FRAME)
	check(sheet.key_age("hp") < 5.0 and sheet.key_age("sex") >= 300.0, "a one-line score restates the pools, not the head")
	check(CharSheet.dot(sheet.age_of(head)) == "aging", "five minutes: yellow")
	age_by(sheet, 400.0)
	check(CharSheet.dot(sheet.age_of(head)) == "stale" and CharSheet.dot(sheet.age_of(["welcome"])) == "stale", "twelve: red")
	link.receive(LIVE_FRAME)
	check(CharSheet.dot(sheet.age_of(head)) == "fresh", "a new info makes them green again")
	sheet.mark_stale("", ["perception"])
	check(sheet.doubtful("perception") and CharSheet.dot(sheet.age_of(senses)) == "stale", "doubt reaches the new figures")
	check(CharSheet.dot(sheet.age_of(head)) == "fresh", "and only those named")
	check(sheet.senses().get("perception", {}).get("smell") == -60, "a doubted figure is still what MUME said")
	link.receive(LIVE_FRAME)
	check(not sheet.doubtful("perception") and CharSheet.dot(sheet.age_of(senses)) == "fresh", "until MUME states it again")
	link.free()
	sheet.free()

## The head of the sheet in the window (FEAT.30): the title in Who, the rest one line each under Person.
func window_checks() -> void:
	var link := detached_link()
	var sheet := CharSheet.new()
	sheet.listen(link)
	var window: PanelContainer = WindowScript.new()
	window.show_sheet(sheet, null, {})
	check(window.part_text("who").ends_with("Title —"), "dashes before info: %s" % window.part_text("who"))
	check(window.part_text("person").begins_with("Sex — · Race —\nAge —"), "dashes before info: %s" % window.part_text("person"))
	check(window.part_text("progress").ends_with("Played — · Session —"), "dashes before info: %s" % window.part_text("progress"))
	link.receive(LIVE_FRAME)
	window.show_sheet(sheet, null, {})
	check(window.part_text("who").ends_with("Title the Man Adventurer"), "who: %s" % window.part_text("who"))
	check(window.part_text("person").begins_with("Sex male · Race ") and window.part_text("person").contains("Age 19 years, 6 months"),
		"person: %s" % window.part_text("person"))
	check(window.part_text("who").contains("Level 2"), "the level from the sheet where GMCP gave none: %s" % window.part_text("who"))
	check(window.part_text("progress").ends_with("Played 4 hours · Session 10 mins"), "progress: %s" % window.part_text("progress"))
	check(window.part_text("progress").contains("Renown You are not known for any acts of war."), "the renown line, as before")
	link.free()
	sheet.free()
	window.free()
