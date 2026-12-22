# tier: fast
extends "res://tests/test_support.gd"

const AT: float = 1765454153.0

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func words(notices: EffectNotices) -> Array:
	return notices.lines.map(func(line: Dictionary) -> String: return EffectNotices.words_of(line))

func feed(link: MumeLink, frames: Array) -> void:
	for frame: Array in frames:
		link.package_received.emit(str(frame[0]), frame[1])

func log_line(plain: String, rule: Variant, tags: Array, about: String) -> Array:
	return ["MMapper.Log.Line", {"about": about, "plain": plain, "priority": 4.0, "route": "log", "rule": rule,
		"tags": tags, "text": plain + "\r\n"}]

func run() -> void:
	var link := MumeLink.new()
	var vitals := CharVitals.new()
	vitals.listen(link)
	var fight := CombatFeed.new()
	fight.listen(link)
	var moments := CharMoments.new()
	moments.clock = func() -> float: return AT
	moments.watch(vitals, fight)
	var notices := EffectNotices.new()
	root.add_child(notices)
	notices.size = Vector2(400.0, 200.0)
	var alerts: Array[String] = []
	notices.bind(CharAffects.new(), HudIcons.new(), null, null, func(_zone: String, text: String, _colour: String) -> void: alerts.append(text))
	notices.follow_moments(moments)

	feed(link, [
		["Char.StatusVars", {"fullname": "Idwar the Man Adventurer", "level": 3.0, "name": "Idwar", "next-level-xp": 7000.0}],
		["Char.Vitals", {"hp": 40.0, "maxhp": 52.0, "xp": 3988.0}],
		["MMapper.Char.Level", {"level": 3.0, "neededTp": 94.0, "neededXp": 3012.0, "text": "MMXP 3 3988 3012 506 94", "tp": 506.0, "xp": 3988.0}],
	])
	check(notices.lines.is_empty(), "coming into the game is a snapshot: no news: %s" % [words(notices)])

	feed(link, [
		log_line("You're stunned and will probably die soon if no one helps you.", null, ["text"], "other"),
		["Char.Vitals", {"hp": 5.0, "maxhp": 52.0, "opponent": null, "position": "resting", "xp": 2991.0}],
		log_line("Ouch! You lose a level!", "d.s.level", ["text"], "other"),
		["MMapper.Combat.Event", {"actor": "you", "kind": "death", "text": "You are dead! Sorry..."}],
		["MMapper.Char.Refused", {"reason": "helpless", "text": "You are dead! Sorry..."}],
		log_line("You are dead! Sorry...", "d.t.g0024", ["combat", "combat.death", "refused"], "you"),
	])
	check_eq(words(notices), ["997 experience lost", "You are dead"], "the experience fall and the death reach the notices")
	check(bool(notices.lines.back()["critical"]), "the death is a critical line")
	check(alerts.is_empty(), "and a line, not only an alert beside the frame: %s" % [alerts])
	check_eq(vitals.level(), 3, "the level-loss line alone moves no level: MUME's figures do")

	feed(link, [["MMapper.Char.Level", {"level": 2.0, "neededTp": 0.0, "neededXp": 9.0, "text": "MMXP 2 2991 9 591 0", "tp": 591.0, "xp": 2991.0}]])
	check_eq(vitals.level(), 2, "MUME's reply at the experience now is the level")
	check_eq(words(notices), ["997 experience lost", "You are dead", "Level lost: now 2"], "the level lost reaches the notices")
	check(bool(notices.lines.back()["critical"]), "a level lost is a critical line")
	for line: Dictionary in notices.lines:
		check_eq(float(line["at"]), AT, "%s carries its time" % EffectNotices.words_of(line))
	notices.advance(EffectNotices.DRIFT_SECONDS)
	var row: Vector2 = Vector2(4.0, notices.size.y - 4.0)
	check_eq(notices.get_tooltip(row), "Level lost: now 2\n%s" % ConsolePanel.clock_text(AT), "its tooltip says when")

	notices.lines.clear()
	feed(link, [
		["Char.Vitals", {"xp": 7100.0}],
		["Char.StatusVars", {"level": 3.0, "next-level-xp": 9000.0}],
	])
	check_eq(words(notices), ["Level gained: now 3"], "a level gained reaches the notices, the experience rising says nothing")

	notices.lines.clear()
	feed(link, [
		["Char.StatusVars", {"name": "Otherone", "level": 30.0}],
		["Char.Vitals", {"xp": 50.0}],
	])
	check(notices.lines.is_empty(), "another character is a snapshot, no level lost: %s" % [words(notices)])

	notices.lines.clear()
	vitals.clear()
	feed(link, [
		["Char.StatusVars", {"name": "Idwar", "level": 2.0}],
		["Char.Vitals", {"xp": 2991.0}],
	])
	check(notices.lines.is_empty(), "a session forgotten and begun again is a snapshot: %s" % [words(notices)])

	notices.free()
	fight.free()
	vitals.free()
	link.free()
	await settle()
	if failed:
		end_test(1)
		return
	print("PASS: a death, a level lost or gained and experience lost reach the change notices from MMapper's death event and MUME's level and experience, each with its time; snapshots say nothing")
	end_test(0)
