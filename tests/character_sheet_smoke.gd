# tier: fast
extends "res://tests/test_support.gd"

const SmallWorld = preload("res://tests/small_world.gd")
const SheetScript = preload("res://src/runtime/hud/character_sheet.gd")

const STAT_FRAME: String = ('MMapper.Char.Stat {"affects":["armour","shield"],"alert":"normal","armour":0,"db":24,'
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

const LEVEL_FRAME: String = ('MMapper.Char.Level {"level":56,"neededTp":0,"neededXp":1029284,"tp":271013,'
	+ '"text":"MMXP 56 45370716 1029284 271013 0","xp":45370716}')

var app: Node3D
var link: OfflineLink
var feature: SheetScript
var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

## The texts of the MMapper.Input.Quiet packages sent since the `from`th package.
func quiet_asked(from: int) -> Array:
	var texts: Array = []
	for one: Array in link.packages.slice(from):
		if one[0] == Protocol.MMAPPER_INPUT_QUIET:
			texts.append((one[1] as Dictionary).get("text"))
	return texts

## MMapper's reply to the quiet command that is out, if one is.
func answer_quiet() -> void:
	var out: Dictionary = app.contexts.session.quiet.out
	if not out.is_empty():
		link.feed([[Protocol.MMAPPER_INPUT_REPLY, {"id": out["id"], "text": out["text"], "status": "done", "reason": "", "lines": [], "paged": false, "complete": true}]])

func key(code: Key) -> void:
	var down := InputEventKey.new()
	down.keycode = code
	down.physical_keycode = code
	down.pressed = true
	Input.parse_input_event(down)
	await settle(2)
	var up: InputEventKey = down.duplicate()
	up.pressed = false
	Input.parse_input_event(up)
	await settle(1)

## Makes every figure the sheet holds `seconds` older.
func age_by(seconds: float) -> void:
	var sheet: CharSheet = app.char_sheet
	for part: String in sheet.stated_at:
		var times: Dictionary = sheet.stated_at[part]
		for figure: Variant in times:
			times[figure] = float(times[figure]) - seconds
		sheet.received_at[part] = float(sheet.received_at[part]) - seconds

func marked_reads(quiet: QuietRead) -> void:
	var gate: SessionGate = quiet.gate
	var old_attached: bool = link.attached
	var old_driving: bool = link.driving
	link.attached = true
	link.driving = true
	var sink := CommandSink.over(link)
	var blocked: Dictionary[String, bool] = {"fight":false, "trade":false, "pager":false}
	quiet.gate = SessionGate.new()
	quiet.gate.sink_source = func() -> CommandSink: return sink
	quiet.gate.room_fight_source = func() -> bool: return blocked["fight"]
	quiet.gate.trade_source = func() -> bool: return blocked["trade"]
	quiet.gate.answered_source = func() -> bool: return not blocked["pager"]
	quiet.quiet = 2
	var model: CharSheet = app.char_sheet
	var vitals: CharVitals = app.vitals
	var prior: Callable = model.clock
	var prior_read: Callable = quiet.clock
	var prior_vitals: Callable = vitals.clock
	var at: Array[float] = [1000000.0]
	model.clock = func() -> float: return at[0]
	quiet.clock = model.clock
	vitals.clock = model.clock
	quiet.gate.clock = model.clock
	quiet.gate.vitals_source = func() -> CharVitals: return vitals
	quiet.tick()
	answer_quiet()
	at[0] += 1.0
	quiet.tick()
	link.receive(INFO_FRAME)
	link.receive('Char.Vitals {"hp":121,"maxhp":175,"mana":33,"maxmana":50,"mp":45,"maxmp":99,"position":"standing"}')
	var first: int = link.packages.size()
	feature.open()
	check(quiet_asked(first).is_empty(), "a recent manual info satisfies the full read")
	at[0] += 3.0
	feature.poll(300000)
	check(quiet_asked(first).is_empty(), "automatic refresh pauses after five idle minutes")
	feature.poll(0)
	check(quiet_asked(first) == ["info"] and (link.packages.back()[1] as Dictionary).get("sheet") == true, "version two asks for the missing fields")
	if quiet.out.is_empty():
		feature.close()
		model.clock = prior
		quiet.clock = prior_read
		vitals.clock = prior_vitals
		quiet.gate = gate
		link.attached = old_attached
		link.driving = old_driving
		return
	var request: String = quiet.out["id"]
	link.receive('Char.Vitals {"hp":121,"maxmp":101}')
	link.receive('MMapper.Char.Stat {"armour":98,"ob":101}')
	var values: Dictionary = {"armour":12, "hp":90, "maxhp":190, "mana":40, "maxmana":80, "mp":66, "maxmp":100, "ob":88, "db":91, "pb":12,
		"citizen":"Bree", "warFame":"known (5)", "playedHours":123}
	var reply: Dictionary = {"id":"old", "text":"info", "status":"done", "complete":true, "lines":[], "sheet":values}
	link.feed([[Protocol.MMAPPER_INPUT_REPLY, reply]])
	check(model.value("citizen") == null and not quiet.out.is_empty(), "a different request cannot claim the sheet")
	reply["id"] = request
	link.feed([[Protocol.MMAPPER_INPUT_REPLY, reply]])
	check(model.value("armour") == 98 and model.value("ob") == 101 and model.value("db") == 91, "manual figures win individually")
	check(vitals.hit_points() == 121 and vitals.max_hit_points() == 175, "a repeated GMCP value protects its pair")
	check(vitals.vitals.get("mp") == 45 and vitals.vitals.get("maxmp") == 101, "a maximum alone protects its pair")
	check(vitals.vitals.get("mana") == 40 and vitals.vitals.get("maxmana") == 80, "untouched vital pairs update")
	check(feature.window.part_text("person").contains("Citizenship Bree") and feature.window.part_text("person").contains("War fame known (5)")
		and feature.window.part_text("progress").contains("Hours played 123"), "the marked fields keep distinct names")
	feature.close()
	first = link.packages.size()
	feature.open()
	feature.poll(0)
	check(quiet_asked(first).is_empty(), "fresh reopen skips both reads")
	at[0] += 3.0
	link.receive('Char.Vitals {"position":"sitting"}')
	link.receive('Char.Vitals {"mood":"wimpy"}')
	at[0] += 0.3
	feature.poll(0)
	check(quiet_asked(first).is_empty(), "posture and mood wait for the rest of the burst")
	at[0] += 0.3
	link.receive(STAT_FRAME)
	feature.poll(0)
	check(quiet_asked(first).is_empty(), "a matching stat satisfies the scheduled bonus refresh")
	at[0] += 10.0
	feature.poll(0)
	check(quiet_asked(first) == ["info"], "the visible sheet polls after ten seconds")
	answer_quiet()
	at[0] += 10.0
	feature.poll(0)
	answer_quiet()
	at[0] += 10.0
	feature.poll(0)
	check(quiet_asked(first).size() == 2, "two replies without fields stop automatic polling")
	feature.close()
	feature.open()
	answer_quiet()
	link.receive(INFO_FRAME)
	first = link.packages.size()
	link.receive('MMapper.Char.Item {"action":"wear","item":"a ring"}')
	link.receive('Char.Vitals {"position":"standing"}')
	at[0] += 3.0
	feature.poll(0)
	feature.poll(0)
	check(quiet_asked(first) == ["info"] and not (link.packages.back()[1] as Dictionary).has("sheet"), "gear and posture coalesce into one full read")
	link.receive(INFO_FRAME)
	answer_quiet()
	link.receive('MMapper.Char.Item {"action":"get","item":"a coin"}')
	link.receive(INFO_FRAME)
	check(feature.full_due(), "plain info without weight cannot answer a pending burden read")
	link.receive(BURDEN_FRAME)
	check(not feature.full_due(), "the burden alone satisfies that remaining need")
	link.receive('MMapper.Char.Affects {"affects":[{"name":"armour","source":"line"}]}')
	check(feature.full_due(), "a change of affect requests a complete sheet")
	link.receive(INFO_FRAME)
	check(not feature.full_due(), "manual info covers the affected abilities and bonuses")
	for refused: bool in [false, true]:
		feature.close()
		feature.open()
		first = link.packages.size()
		link.receive('Char.Vitals {"position":"%s"}' % ("sitting" if not refused else "standing"))
		for attempt: int in range(3):
			at[0] += 3.0
			quiet.tick()
			feature.poll(0)
			if not quiet.out.is_empty():
				var response: Dictionary = {"id":quiet.out["id"], "text":"info", "status":"done", "complete":true, "lines":[], "sheet":{"citizen":"Bree"}}
				if refused:
					response = {"id":quiet.out["id"], "text":"info", "status":"refused", "complete":false, "lines":[], "reason":"not idle"}
				link.feed([[Protocol.MMAPPER_INPUT_REPLY, response]])
		check(quiet_asked(first).size() == 2 and not quiet.waiting_for("info"), "two incomplete or refused updates pause retries, refused=%s" % refused)
	feature.close()
	feature.open()
	first = link.packages.size()
	link.receive('Char.Vitals {"position":"sitting"}')
	for attempt: int in range(4):
		at[0] += 3.0
		quiet.tick()
		feature.poll(0)
		check(quiet_asked(first).size() == attempt + 1, "a refusal because of a fight does not stop the open sheet, ask %d" % (attempt + 1))
		if not quiet.out.is_empty():
			link.feed([[Protocol.MMAPPER_INPUT_REPLY, {"id": quiet.out["id"], "text": "info", "status": "refused", "complete": false,
				"lines": [], "reason": "fight"}]])
	link.receive(INFO_FRAME)
	feature.close()
	model.clear()
	link.receive('MMapper.Char.Score {"reply":"info","swim":"enabled"}')
	check(model.last_info == -INF, "a standalone swim toggle is not a full sheet")
	link.receive(INFO_FRAME)
	at[0] += 31.0
	quiet.gate.in_game = true
	quiet.gate.chars_known = true
	blocked["fight"] = true
	blocked["trade"] = true
	first = link.packages.size()
	link.receive('Char.Vitals {"position":"sleeping"}')
	feature.open()
	link.receive(STAT_FRAME)
	link.receive('MMapper.Char.Score {"reply":"info","climb":"enabled"}')
	check(quiet.holds("info") and quiet_asked(first).is_empty(), "stat and climb leave overdue full read behind the gate")
	blocked["fight"] = false
	blocked["pager"] = true
	at[0] += 6.0
	quiet.tick()
	check(quiet_asked(first).is_empty(), "unanswered input holds the read")
	blocked["pager"] = false
	blocked["trade"] = true
	at[0] += 6.0
	quiet.tick()
	check(quiet_asked(first).is_empty(), "trade holds the read")
	blocked["trade"] = false
	quiet.tick()
	check(quiet_asked(first) == ["info"] and not quiet.out.has("sheet"), "the overdue read leaves once, after trade")
	link.receive(INFO_FRAME)
	answer_quiet()
	at[0] += 11.0
	feature.poll(0)
	check(quiet.out.has("sheet"), "compact update is in flight")
	feature.ask("info")
	feature.ask("info")
	feature.close()
	check(quiet.queue.size() == 1, "one explicit full read stays behind a marked read after close")
	answer_quiet()
	quiet.tick()
	check(quiet.out.is_empty(), "the explicit read waits for settling")
	at[0] += 1.0
	quiet.tick()
	check(quiet_asked(first) == ["info", "info", "info"] and not quiet.out.has("sheet"), "one plain refresh follows the compact read")
	answer_quiet()
	first = link.packages.size()
	at[0] += 11.0
	feature.poll(300000)
	blocked["fight"] = true
	feature.poll(0)
	blocked["fight"] = false
	at[0] += 6.0
	quiet.quiet = 1
	feature.poll(0)
	quiet.quiet = 2
	link.receive('Char.Vitals {"hp":121,"maxhp":175,"mana":33,"maxmana":50,"mp":45,"maxmp":99}')
	feature.poll(0)
	check(quiet_asked(first).is_empty(), "closed sheet skips idle, legacy combat and fresh vitals")
	at[0] += 10.1
	quiet.quiet = 3
	blocked["fight"] = true
	feature.poll(0)
	feature.poll(0)
	check(quiet_asked(first) == ["info"] and quiet.out.has("sheet"), "one marked refresh for stale avatar in combat with sheet closed")
	blocked["fight"] = false
	if quiet.out.has("sheet"):
		link.receive('MMapper.Char.Score {"reply":"score","hp":77,"maxhp":175}')
		reply["id"] = quiet.out["id"]
		link.feed([[Protocol.MMAPPER_INPUT_REPLY, reply]])
		check(vitals.hit_points() == 77 and vitals.vitals.get("mp") == 66, "new score protects HP while moves update")
	at[0] += 9.0
	feature.poll(0)
	check(quiet_asked(first).size() == 1, "no early background retry")
	at[0] += 31.0
	first = link.packages.size()
	quiet.ask("inventory")
	blocked["fight"] = true
	feature.open()
	check(quiet_asked(first) == ["inventory"] and quiet.waiting_for("info") and not quiet.holds("info"), "the opened sheet's read waits for the reply in flight, not held as automatic")
	answer_quiet()
	at[0] += 6.0
	quiet.tick()
	check(quiet_asked(first) == ["inventory", "info"], "opening the sheet asks in a fight: %s" % [quiet_asked(first)])
	blocked["fight"] = false
	quiet.stop()
	feature.poll(0)
	check(not quiet.waiting_for("info") and quiet_asked(first).size() == 2, "disconnect stops further sheet reads")
	feature.close()
	link.attached = old_attached
	link.driving = old_driving
	quiet.gate = gate
	quiet.clock = prior_read
	vitals.clock = prior_vitals
	model.clock = prior

func run() -> void:
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	link = OfflineLink.new()
	app.link.free()
	app.link = link
	root.add_child(app)
	current_scene = app
	await settle()
	if not await SmallWorld.load_into(self, app):
		return
	app.navigator.confirm_room("1", true)
	await settle()

	# -- The feature, its window and its menu entry --
	for node: Node in app.features:
		if node is SheetScript:
			feature = node
	check(feature != null and feature.ctx == app.contexts, "the sheet joins the explorer as a feature, given its contexts")
	if feature == null:
		end_test(1)
		return
	var window: Control = feature.window
	check(app.hud.popup_layer.is_ancestor_of(window) and app.hud.windows.taken.has(window),
		"the window stands standalone in the HUD's popup layer")
	check(window.is_in_group(HudStyle.WINDOW_GROUP) and window.head.is_ancestor_of(window.refresh_button)
		and window.head.get_parent().get_parent() == window,
		"standalone framed window: its ground, head, and Refresh button beside it")
	check(not window.visible, "closed to begin with")
	var game_menu: PopupMenu = app.hud.menu.popup_of("Character")
	var entry: int = -1
	for index: int in range(game_menu.item_count):
		if game_menu.get_item_text(index).begins_with("Character sheet"):
			entry = index
	check(entry >= 0 and EdgeMenu.key_shown(game_menu, entry) == "P", "Character > Character sheet (P) is in the menu, its key in the key column")
	check(window.button_for("info") == window.refresh_button and window.refresh_button.focus_mode == Control.FOCUS_NONE
		and window.refresh_button.mouse_filter == Control.MOUSE_FILTER_STOP, "Refresh takes the pointer, never the keys")
	check(window.button_for("stat") == null and window.button_for("score") == null, "no Stat or Score buttons (FEAT.30)")
	var quiet: QuietRead = app.contexts.session.quiet
	settle_reads_at_once(quiet)
	check(quiet != null, "the session context carries the quiet reader")

	# -- Not in the game: opening asks nothing, and says so --
	quiet.playing = false
	feature.open()
	check(feature.sent.is_empty() and window.status.text.begins_with("Not asked"), "out of the game nothing is asked: %s" % window.status.text)
	feature.close()
	quiet.playing = true
	quiet.quiet = 1

	# -- P opens it and asks for the Info sheet once; unknown figures are dashes, dots hollow --
	var sent_before: int = link.packages.size()
	await key(KEY_P)
	check(window.visible, "P opens the sheet")
	check(quiet_asked(sent_before) == ["info"] and link.sent.slice(sent_before).is_empty(), "opening asks for `info` once, as a quiet command: %s" % str(quiet_asked(sent_before)))
	check(feature.sent == ["info"], "the feature counts it")
	check(window.part_text("fight").begins_with("OB —  DB —  PB —  Armour —"), "OB and the rest are dashes before a stat: %s" % window.part_text("fight"))
	check(window.part_text("abilities").contains("Str —"), "abilities are dashes before info")
	check(not window.compare_button.button_pressed and not window.abilities_details.visible
		and not (window.cells["dex:unaffected"] as Control).visible,
		"comparison ability rows start collapsed behind details toggle")
	answer_quiet()
	var quiet_before: int = link.packages.size()
	var typed_before: int = link.sent.size()
	var counted: int = feature.sent.size()
	window.compare_button.button_pressed = true
	window.compare_button.pressed.emit()
	await settle()
	for _turn: int in 5:
		answer_quiet()
		await settle()
	check(quiet_asked(quiet_before) == ["info MMAB unmodified %b", "info MMAB unaffected %G", "info MMAB reference %B"],
		"opening the details asks for the three other ability sets: %s" % str(quiet_asked(quiet_before)))
	check(link.sent.slice(typed_before) == ["train status"],
		"and for the training choices, as a command MUME answers in the game text: %s" % str(link.sent.slice(typed_before)))
	feature.sent.resize(counted)
	typed_before = link.sent.size()
	quiet_before = link.packages.size()
	check(window.abilities_details.visible and (window.cells["dex:unaffected"] as Control).visible
		and window.copy_all_button.is_visible_in_tree(),
		"toggling details reveals comparison ability rows and Copy all button")
	window.compare_button.button_pressed = false
	window.compare_button.pressed.emit()
	await settle()
	check(not window.abilities_details.visible and not (window.cells["dex:unaffected"] as Control).visible,
		"toggling details again collapses comparison rows")
	check(link.sent.size() == typed_before and quiet_asked(quiet_before).is_empty(), "and closing them asks nothing")
	check(int(CharSheet.age_stage({"years": 36}, "Dwarf", "")["stage"]) == 1, "a Dwarf of 36 is in his 1st age")
	check(int(CharSheet.age_stage({"years": 196}, "Man", "Dúnadan")["stage"]) == 8, "a Dúnadan of 196 is ancient")
	check(int(CharSheet.age_stage({"years": 41}, "Man", "Eriadorian")["stage"]) == 4, "a Man of 41 is in the 4th age")
	check(CharSheet.age_stage({"years": 41}, "Elf", "").is_empty(), "an elf of unknown kindred has no age shown")
	check(window.part_text("burden") == "—", "the burden is a dash before info")
	for part: String in ["fight", "abilities", "progress", "purse", "skills", "effects", "wounds", "burden", "who", "pools"]:
		check(window.dot_state(part) == "never", "%s's dot is hollow before anything came" % part)

	# -- Letters stay off the world while it is open --
	var room_before: String = app.body_view.current
	sent_before = link.sent.size()
	await key(KEY_W)
	await key(KEY_D)
	check(link.sent.size() == sent_before and app.body_view.current == room_before, "letters do not walk while the sheet is open")
	check(window.visible, "and do not close it")

	# -- Values from the packages, as they arrive --
	link.receive('Char.StatusVars {"name":"Tester","race":"Dwarf","level":56}')
	link.receive('Char.Vitals {"hp":94,"maxhp":120,"hp-string":"hurt","mana":30,"maxmana":60,"mp":44,"maxmp":44,"mood":"wimpy","position":"standing"}')
	check(window.part_text("who").begins_with("Tester\nRace Dwarf · Level 56"), "who: %s" % window.part_text("who"))
	check(window.part_text("pools").contains("Hit points 94/120 · Hurt"), "pools, live: %s" % window.part_text("pools"))
	check(window.dot_state("who") == "fresh" and window.dot_state("pools") == "fresh", "the live parts are green once GMCP spoke")

	link.receive(STAT_FRAME)
	check(window.part_text("fight").contains("OB 131%  DB 24%  PB 0%  Armour 0%"), "stat's figures: %s" % window.part_text("fight"))
	check(window.part_text("fight").contains("flees below 111 hp"), "wimpy")
	check(window.part_text("fight").contains("Affected by armour, shield"), "stat's affects")
	check(window.part_text("fight").contains("Condition —"), "a condition stat did not state is a dash")
	check(window.dot_state("fight") == "fresh", "the fight is green after a stat")
	check(window.part_text("purse") == "Gold 0 · Silver — · Copper —", "stat gives gold only: %s" % window.part_text("purse"))

	link.receive(INFO_FRAME)
	link.receive(BURDEN_FRAME)
	check(window.part_text("fight").contains("OB 93%") and window.part_text("fight").contains("flees below 315 hp"), "info's figures are newer")
	check(window.part_text("abilities").begins_with("Str 19 — — —\nInt 18 — — —") and window.part_text("abilities").ends_with("Per 12 — — —"),
		"abilities, the other sets dashes until asked: %s" % window.part_text("abilities"))
	check(window.set_dots["unmodified"].state == "never", "an unasked set's dot is hollow")
	link.receive('MMapper.Char.Abilities {"unmodified":{"con":18,"dex":15,"int":14,"per":10,"str":18,"wil":11,"wis":11}}')
	link.receive('MMapper.Char.Abilities {"unaffected":{"con":16,"dex":10,"int":14,"per":6,"str":16,"wil":11,"wis":15}}')
	check(window.part_text("abilities").begins_with("Str 19 18 16 —") and window.part_text("abilities").ends_with("Per 12 10 6 —"),
		"each set fills its column, the others kept: %s" % window.part_text("abilities"))
	check(window.cells["dex:unaffected"].text == "10" and window.set_dots["unaffected"].state == "fresh"
		and window.set_dots["reference"].state == "never", "the grid and its dots")
	check(window.part_text("purse") == "Gold 262 · Silver 14 · Copper 59", "the purse")
	check(window.part_text("skills").contains("Speaking Westron") and window.part_text("skills").contains("Swim You will swim if necessary.")
		and window.part_text("skills").contains("Sneak —"), "language, swim, climb; sneak has no source yet: %s" % window.part_text("skills"))
	check(window.part_text("effects") == "shield, strength", "effects")
	check(window.part_text("wounds") == "a light wound at the head (clean)", "wounds")
	check(window.part_text("burden") == "114 lb · Heavy, but we will manage...", "burden: %s" % window.part_text("burden"))
	check(window.part_text("progress").contains("Renown You have gained some renown") and window.part_text("progress").contains("(20 wp)"), "renown")
	# 11.11: the head of info's sheet has its part, and the languages theirs once `change language` listed them.
	link.receive('MMapper.Char.Score {"reply":"info","height":"five feet nine","weight":"eleven stone","perception":{"vision":40,"hearing":-31,"smell":-60},"alignment":"You are a well-meaning person.","welcome":["Fornost","Bree"],"war":"You are not known for any acts of war."}')
	var person: String = window.part_text("person")
	check(person.contains("Sex ") and person.contains("Age ") and person.contains("Alertness ")
		and person.contains("Height five feet nine · Weight eleven stone") and person.contains("Vision +40 · Hearing -31 · Smell -60")
		and person.contains("You are a well-meaning person.") and person.contains("Welcome in Fornost, Bree")
		and person.contains("not known for any acts of war"), "the person part: %s" % person)
	check(window.part_text("skills").contains("Languages —"), "no languages before `change language`")
	link.receive('MMapper.Char.Languages {"languages":[{"name":"Westron","knowledge":60,"speaking":true},{"name":"Khuzdul","knowledge":49,"speaking":false}],"speaking":"Westron"}')
	check(window.part_text("skills").contains("Languages ▸Westron 60, Khuzdul 49"), "the languages, the one spoken marked: %s" % window.part_text("skills"))
	check(window.button_for("change language") != null, "the skills part has a button that asks for the languages")

	link.receive(LEVEL_FRAME)
	var progress: String = window.part_text("progress")
	check(progress.contains("Level 56"), "the level: %s" % progress)
	check(progress.contains("XP 45,370,716 · 1,029,284 to level"), "xp from MMapper.Char.Level: %s" % progress)
	check(progress.contains("TP 271,013 · 0 to level"), "tp from MMapper.Char.Level: %s" % progress)
	check(window.dot_state("progress") == "fresh", "progress is green")

	app.loading_panel.linger = 0.0
	while app.loading_panel.visible:
		await settle(1)
	check(WindowPlace.top_band() == 0.0, "the loading line has gone before the page is measured: %s" % WindowPlace.top_band())
	var prev_size: Vector2i = root.size
	link.receive('MMapper.Char.Score {"playedHours":123,"warFame":"known (5)","citizen":"Bree"}')
	root.size = Vector2i(1280, 800)
	app.hud.layout(Vector2(1280, 800))
	app.hud.windows.place(window)
	await settle(3)
	var sheet_scroll := window.find_child("ScrollBody", true, false) as ScrollContainer
	check(sheet_scroll != null and not sheet_scroll.get_v_scroll_bar().visible,
		"at 1280x800 with full data the character sheet fits on one page without vertical scrolling: page %s, content %s" % [
			sheet_scroll.size.y, sheet_scroll.get_child(0).get_combined_minimum_size().y])
	check(sheet_scroll != null and sheet_scroll.get_child(0).get_combined_minimum_size().x <= sheet_scroll.size.x + 1.0,
		"at 1280x800 character sheet columns fit within scroll body horizontally: %s in %s" % [
			sheet_scroll.get_child(0).get_combined_minimum_size(), sheet_scroll.size])
	check(window.get_global_rect().end.y >= app.hud.window_floor() - Hud.MARGIN - 1.0,
		"at 1280x800 the character sheet extends to the bottom floor: %s" % window.get_global_rect())
	feature.set_process(false)
	window.show_progress("xp", 999999999999, 888888888888, 0.5, 999)
	await settle(2)
	feature.set_process(true)
	var xp_meter: Meter = window.meters["xp"]
	check(xp_meter.tooltip_text.contains("999,999,999,999") and xp_meter.figures.custom_minimum_size.x <= 190.5
		and sheet_scroll.get_child(0).get_combined_minimum_size().x <= sheet_scroll.size.x + 1.0,
		"long progress totals cap figure width with a full-value tooltip: %s (%s)" % [xp_meter.tooltip_text, xp_meter.figures.custom_minimum_size])
	app.hud.layout(Vector2(860, 800))
	app.hud.windows.place(window)
	check(window.columns.vertical
		and sheet_scroll.get_child(0).get_combined_minimum_size().x <= window.size.x - HudStyle.WINDOW_MARGIN * 2.0 + 1.0,
		"at 860x800 narrow layout columns fold without clipping: %s in window %s" % [
			sheet_scroll.get_child(0).get_combined_minimum_size(), window.size])
	root.size = prev_size
	app.hud.layout(Vector2(prev_size))
	app.hud.windows.place(window)
	await settle(2)

	# A one-line score after an old stat does not make info's older OB newer.
	age_by(30.0)
	link.receive(STAT_FRAME)
	link.receive(SCORE_FRAME)
	check(window.part_text("fight").contains("OB 131%"), "the newest statement of a figure wins, not the newest section")

	# -- Dots age: green up to 2 minutes, yellow up to 10, red after --
	age_by(300.0)
	await settle(2)
	feature.refresh()
	check(window.dot_state("fight") == "aging", "five minutes: yellow (%s)" % window.dot_state("fight"))
	age_by(400.0)
	feature.refresh()
	check(window.dot_state("fight") == "stale" and window.dot_state("burden") == "stale", "twelve minutes: red")
	check(window.dot_state("who") == "fresh", "the live parts do not age")
	link.receive(STAT_FRAME)
	link.receive(INFO_FRAME)
	link.receive(BURDEN_FRAME)
	check(window.dot_state("fight") == "fresh" and window.dot_state("abilities") == "fresh", "a new reply makes them green again")

	# -- mark_stale: gear worn or removed, a new mood, something picked up --
	link.receive('MMapper.Char.Item {"action":"wear","item":"a ruby ring","place":"right finger","slot":"finger","text":"You put a ruby ring on your right finger."}')
	check(window.dot_state("fight") == "stale" and window.dot_state("abilities") == "stale", "wearing something puts the fight in doubt")
	check(window.dot_state("purse") == "fresh" and window.dot_state("burden") == "fresh", "but not the purse or the burden")
	link.receive(STAT_FRAME)
	link.receive(INFO_FRAME)
	check(window.dot_state("fight") == "fresh", "until MUME states it again")
	link.receive('MMapper.Char.Item {"action":"remove","item":"a ruby ring","text":"You stop using a ruby ring."}')
	check(window.dot_state("fight") == "stale", "removing it too")
	link.receive(STAT_FRAME)
	link.receive(INFO_FRAME)
	link.receive('Char.Vitals {"mood":"aggressive"}')
	check(window.dot_state("fight") == "stale", "a new mood puts OB, DB and PB in doubt")
	check(window.part_text("fight").contains("Mood aggressive"), "the mood is live")
	link.receive(STAT_FRAME)
	link.receive(INFO_FRAME)
	link.receive('Char.Vitals {"mood":"aggressive","hp":90}')
	check(window.dot_state("fight") == "fresh", "the same mood again is no change")
	link.receive('MMapper.Char.Item {"action":"get","item":"a copper penny","text":"You get a copper penny."}')
	check(window.dot_state("burden") == "stale" and window.dot_state("fight") == "fresh", "picking something up puts the burden in doubt")
	check(app.char_sheet.stale("burden") and not app.char_sheet.stale("stat") and app.char_sheet.stale("level"), "CharSheet.stale() agrees: in doubt, fresh, and old")

	# -- Refresh and the set buttons ask quietly, each once MMapper has answered the one before --
	var asked: Array[String] = ["info", "info MMAB unmodified %b", "info MMAB unaffected %G", "info MMAB reference %B"]
	for command: String in asked:
		answer_quiet()
		sent_before = link.packages.size()
		window.button_for(command).pressed.emit()
		check(quiet_asked(sent_before) == [command] and link.sent.slice(sent_before).is_empty(), "a button sends `%s`: %s" % [command, str(quiet_asked(sent_before))])
		var shown_lines: PackedStringArray = app.console.all_lines()
		var last: String = shown_lines[shown_lines.size() - 1] if not shown_lines.is_empty() else ""
		check(not last.contains("> " + command), "and is not echoed")
	check(feature.sent.slice(1) == asked, "the feature counts them: %s" % str(feature.sent))
	check(window.status.visible and window.status.text.contains("info MMAB reference"), "the window says what was asked")
	check(CommandButton.awaits(window.button_for("info MMAB reference %B")), "and its button waits for MUME (guide 6.1)")
	link.receive(SCORE_FRAME)
	check(not window.status.visible, "until the reply comes")
	answer_quiet()
	check(not CommandButton.awaits(window.button_for("info MMAB reference %B")), "the reply ends the wait")
	link.driving = false
	feature.ask("info")
	check(window.status.text == "Not asked: %s" % CommandSink.OBSERVING, "a read that cannot go says the true reason: %s" % window.status.text)
	link.driving = true
	window.say("")

	# -- Escape closes; P toggles; the menu toggles --
	await key(KEY_ESCAPE)
	check(not window.visible, "Escape closes the sheet")
	answer_quiet()
	sent_before = link.packages.size()
	await key(KEY_P)
	check(window.visible, "P opens it again")
	await key(KEY_P)
	check(not window.visible, "and P closes it")
	check(quiet_asked(sent_before) == ["info"], "the pickup left the burden stale, reopening asks once: %s" % str(quiet_asked(sent_before)))

	# -- One dialog at a time: the inventory and the sheet close each other --
	var inventory: Node = null
	for one: Node in app.contexts.ui.features:
		if one.name == "Inventory":
			inventory = one
	check(inventory != null, "the inventory is a feature")
	if inventory != null:
		feature.open()
		inventory.call("open")
		check(bool(inventory.call("is_open")) and not window.visible, "opening the inventory closes the sheet")
		feature.open()
		check(window.visible and not bool(inventory.call("is_open")), "opening the sheet closes the inventory")
		feature.close()
	app.hud.menu.popup_of("Character").id_pressed.emit(game_menu.get_item_id(entry))
	await settle()
	check(window.visible, "Character > Character sheet opens it")
	app.hud.menu.windows.toggle("sheet")
	check(not window.visible, "and toggles it")

	# -- In the first-person view Escape frees the pointer first --
	app.camera_controller.set_first_person(true)
	await settle()
	if app.first_person:
		app.camera_controller.look.set_looking(true)
		await key(KEY_P)
		check(window.visible and app.camera_controller.look.looking, "P opens the sheet without taking the pointer from the eyes")
		await key(KEY_ESCAPE)
		check(window.visible and not app.camera_controller.look.looking, "Escape frees the pointer, leaving the sheet open")
		await key(KEY_ESCAPE)
		check(not window.visible, "and the next Escape closes it")
		app.camera_controller.set_first_person(false)
		await settle()
	else:
		check(false, "the first-person view could not be entered")

	link.receive('MMapper.Char.Score {"reply":"info","age":{"years":56,"months":0,"days":0}}')
	feature.open()
	check(window.age_gauge.visible and window.age_gauge.words.text == "2nd age" and is_equal_approx(window.age_gauge.share, 0.5),
		"the sheet draws the age of a Dwarf of 56: %s %s" % [window.age_gauge.words.text, window.age_gauge.share])
	feature.close()
	answer_quiet()

	# -- The link goes: nothing known is claimed --
	app.char_sheet.clear()
	feature.open()
	check(window.part_text("fight").begins_with("OB —") and window.dot_state("fight") == "never", "cleared, the sheet is dashes again")
	feature.close()

	# -- The rule: the sheet's width is its size class's, never its data's (the 2026-12-03 verdict) --
	var bare: Control = load("res://src/runtime/hud/character_sheet_window.gd").new()
	root.add_child(bare)
	bare.fit_width(1000.0)
	bare.visible = true
	await settle()
	var empty_width: float = bare.get_combined_minimum_size().x
	bare.freshness_line.text = "Out of date: Purse, Abilities, Languages and skills, Person, Progress, Fight, Vitals"
	bare.freshness_line.visible = true
	bare.purse_money.set_coins(26200, 1400, 5900)
	(bare.meters["xp"] as Meter).set_value(45370716.0, 46400000.0, "1,029,284 to level 57 and a long word after it")
	for id: String in bare.values:
		for shown: Label in (bare.values[id] as Dictionary).values():
			shown.text = "a long value that a filled sheet shows, longer than any column of the sheet has room for"
	await settle()
	check(is_equal_approx(bare.get_combined_minimum_size().x, empty_width),
		"the sheet's width does not follow its data: %s filled, %s empty" % [bare.get_combined_minimum_size().x, empty_width])
	# Drawn: the purse's last coin stands clear of the scroll bar, by the theme's gap (FIX.857 point 7).
	var body: ScrollContainer = bare.find_child("ScrollBody", true, false) as ScrollContainer
	body.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
	await settle()
	var bar: VScrollBar = body.get_v_scroll_bar()
	var coin_end: float = bare.purse_money.get_global_rect().end.x
	check(bar.visible and coin_end <= bar.get_global_rect().position.x - float(UiTheme.metric("margins.scroll_bar")) + 0.5,
		"the purse ends %s, the scroll bar starts %s: clear of it by the gap" % [coin_end, bar.get_global_rect().position.x])
	bare.queue_free()

	answer_quiet()
	var gate: SessionGate = quiet.gate
	quiet.gate = SessionGate.new()
	feature.open()
	check(quiet.waiting_for("info"), "the sheet waits while the gate is closed")
	feature.close()
	check(not quiet.waiting_for("info"), "closing drops the held opening request")
	quiet.gate = gate
	quiet.ask("stat")
	feature.open()
	check(quiet.waiting_for("info"), "the opening request waits behind another read")
	feature.close()
	check(quiet.waiting_for("stat") and not quiet.waiting_for("info"), "closing leaves other readers alone")
	var refresh: Button = feature.window.refresh_button
	var clean := func() -> bool: return not CommandButton.awaits(refresh) and CommandButton.joined(refresh).mark.outcome != CommandPress.Outcome.UNCLEAR
	var after_queued: bool = clean.call()
	answer_quiet()
	quiet.tick()
	feature.open()
	feature.close()
	check(after_queued and clean.call(), "a read the closed sheet dropped leaves no question mark and no wait on Refresh")
	answer_quiet()
	marked_reads(quiet)

	if failed:
		print("character sheet smoke FAILED")
		end_test(1)
		return
	print("character sheet smoke OK")
	end_test(0)
