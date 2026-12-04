# tier: map
extends "res://tests/test_support.gd"

# The character sheet (TODO 10.4, src/runtime/hud/character_sheet.gd and character_sheet_window.gd) in the
# explorer, with synthetic MMapper frames fed through a fake link as MMapper writes them (the same
# figures as tests/char_sheet_smoke.gd). P opens and closes it, each opening asking `info` once
# quietly (FEAT.30); Escape closes it,
# or first frees the pointer in the first-person view; letters do not walk while it is open. Each
# part shows what MMapper.Char.Stat, .Score, .Burden and .Level and GMCP said, "—" for what MUME
# never stated; each part's dot is hollow before its figures came, green, yellow and red as they
# age, and red once gear worn or a new mood has put them in doubt (CharSheet.mark_stale()).
# Refresh asks quietly. FEAT.503's rules: the stats lines are MUME's own lines, in its words and order (the text of
# the reply they came in); alignment, travel points, citizenships, the load and the practice sessions are seen without
# opening anything; the one fold-out holds the rest; the sheet has no other buttons (no ability sets); the practice
# row asks `prac` once, quietly, through KnownSkills.request(). Opening the inventory closes the sheet and the other
# way round.
#
#   ./run.sh --headless --script tests/character_sheet_smoke.gd -- --map=/path/to/arda.xml

const MapSource = preload("res://tests/map_source.gd")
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

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	link = OfflineLink.new()
	app.link.free()
	app.link = link
	root.add_child(app)
	current_scene = app
	await settle()
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	if app.catalogue == null:
		check(false, "the map loads")
		end_test(1)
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
	check(app.hud.sheet.is_ancestor_of(window) and app.hud.sheet.get_parent() == app.hud.popup_layer,
		"the window is the first tab of the one sheet, in the HUD's popup layer")
	check(app.hud.sheet.is_in_group(HudStyle.WINDOW_GROUP) and app.hud.sheet.tabs.get_tab_title(0) == "Character"
		and app.hud.sheet.head.is_ancestor_of(window.refresh_button),
		"one framed sheet: its ground, its tabs in the head, the page's Refresh beside them (FEAT.234)")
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
	check(window.part_text("stats").begins_with("Str:— Int:— Wis:—") and window.part_text("stats").contains("\nOB: —, DB: —, PB: —, Armour: —. Wimpy: —."),
		"the stats are dashes before a stat: %s" % window.part_text("stats"))
	check(window.part_text("burden") == "—", "the burden is a dash before info")
	for part: String in ["stats", "alignment", "travel", "welcome", "practice", "progress", "purse", "skills", "effects", "wounds", "burden", "who", "pools"]:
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
	# The rule: the stats lines are MUME's own, in its words and order: stat's two lines as the reply printed them.
	var stat_reply: PackedStringArray = str((JSON.parse_string(STAT_FRAME.trim_prefix("MMapper.Char.Stat ")) as Dictionary)["text"]).split("\n")
	check(window.stat_labels[1].text == stat_reply[0] and window.stat_labels[2].text == stat_reply[1],
		"stat's lines as MUME printed them: %s / %s" % [window.stat_labels[1].text, window.stat_labels[2].text])
	check(window.part_text("effects").contains("Affected by armour, shield"), "stat's affects")
	check(window.part_text("effects").contains("Condition —"), "a condition stat did not state is a dash")
	check(window.dot_state("stats") == "fresh", "the stats are green after a stat")
	check(window.part_text("purse") == "Gold 0 · Silver — · Copper —", "stat gives gold only: %s" % window.part_text("purse"))

	link.receive(INFO_FRAME)
	link.receive(BURDEN_FRAME)
	check(window.stat_labels[1].text == "OB: 93%, DB: 53%, PB: 93%, Armour: 77%. Wimpy: 315. Mood: wimpy.", "info's figures are newer: %s" % window.stat_labels[1].text)
	# info's line `Your base abilities are: Str:19 Int:18 Wis:16 Dex:13 Con:14 Wil:14 Per:12.`, its figures in its words.
	check(window.stat_labels[0].text == "Str:19 Int:18 Wis:16 Dex:13 Con:14 Wil:14 Per:12", "the abilities as MUME prints them: %s" % window.stat_labels[0].text)
	# No table of the other sets (the user): a set MUME gives anyway is kept, and the stats stay the current ones.
	link.receive('MMapper.Char.Abilities {"unmodified":{"con":18,"dex":15,"int":14,"per":10,"str":18,"wil":11,"wis":11}}')
	check(app.char_sheet.ability_set("unmodified").get("str") == 18.0 and window.stat_labels[0].text.begins_with("Str:19 "),
		"another set is kept, the stats show the current one")
	check(window.part_text("purse") == "Gold 262 · Silver 14 · Copper 59", "the purse")
	check(window.part_text("skills").contains("Speaking Westron") and window.part_text("skills").contains("Swim You will swim if necessary.")
		and window.part_text("skills").contains("Sneak —"), "language, swim, climb; sneak has no source yet: %s" % window.part_text("skills"))
	check(window.part_text("effects").begins_with("Affected by shield, strength"), "info's effects, the newer list: %s" % window.part_text("effects"))
	check(window.part_text("wounds") == "a light wound at the head (clean)", "wounds")
	check(window.part_text("burden") == "114 lb · Heavy, but we will manage...", "burden: %s" % window.part_text("burden"))
	check(window.part_text("progress").contains("Renown You have gained some renown") and window.part_text("progress").contains("(20 wp)"), "renown")
	# 11.11: the head of info's sheet has its part, and the languages theirs once `change language` listed them.
	link.receive('MMapper.Char.Score {"reply":"info","height":"five feet nine","weight":"eleven stone","perception":{"vision":40,"hearing":-31,"smell":-60},"alignment":"You are a well-meaning person.","welcome":["Fornost","Bree"],"war":"You are not known for any acts of war."}')
	var person: String = window.part_text("person")
	check(person.contains("Sex ") and person.contains("Age ") and person.contains("Alertness ")
		and person.contains("Height five feet nine · Weight eleven stone") and person.contains("Vision +40 · Hearing -31 · Smell -60")
		and person.contains("not known for any acts of war"), "the person part: %s" % person)
	check(window.alignment_label.text == "You are a well-meaning person." and window.part_text("welcome") == "Welcome in Fornost, Bree",
		"the alignment under the stats, the citizenships at a glance: %s / %s" % [window.alignment_label.text, window.part_text("welcome")])
	check(window.part_text("skills").contains("Languages —"), "no languages before `change language`")
	link.receive('MMapper.Char.Languages {"languages":[{"name":"Westron","knowledge":60,"speaking":true},{"name":"Khuzdul","knowledge":49,"speaking":false}],"speaking":"Westron"}')
	check(window.part_text("skills").contains("Languages ▸Westron 60, Khuzdul 49"), "the languages, the one spoken marked: %s" % window.part_text("skills"))
	check(window.button_for("change language") != null, "the skills part has a button that asks for the languages")

	link.receive(LEVEL_FRAME)
	var progress: String = window.part_text("progress")
	check(progress.contains("Level 56"), "the level: %s" % progress)
	check(progress.contains("XP 45,370,716 · 1,029,284 to level"), "xp from MMapper.Char.Level: %s" % progress)
	check(window.part_text("travel") == "Travel points 271,013 · 0 to level", "tp from MMapper.Char.Level: %s" % window.part_text("travel"))
	check(window.dot_state("progress") == "fresh", "progress is green")

	# A one-line score after an old stat does not make info's older OB newer.
	age_by(30.0)
	link.receive(STAT_FRAME)
	link.receive(SCORE_FRAME)
	check(window.stat_labels[1].text.begins_with("OB: 131%"), "the newest statement of a figure wins, not the newest section")

	# -- Dots age: green up to 2 minutes, yellow up to 10, red after --
	age_by(300.0)
	await settle(2)
	feature.refresh()
	check(window.dot_state("stats") == "aging", "five minutes: yellow (%s)" % window.dot_state("stats"))
	age_by(400.0)
	feature.refresh()
	check(window.dot_state("stats") == "stale" and window.dot_state("burden") == "stale", "twelve minutes: red")
	check(window.dot_state("who") == "fresh", "the live parts do not age")
	link.receive(STAT_FRAME)
	link.receive(INFO_FRAME)
	link.receive(BURDEN_FRAME)
	check(window.dot_state("stats") == "fresh" and window.dot_state("effects") == "fresh", "a new reply makes them green again")

	# -- mark_stale: gear worn or removed, a new mood, something picked up --
	link.receive('MMapper.Char.Item {"action":"wear","item":"a ruby ring","place":"right finger","slot":"finger","text":"You put a ruby ring on your right finger."}')
	check(window.dot_state("stats") == "stale" and window.dot_state("effects") == "stale", "wearing something puts the stats in doubt")
	check(window.dot_state("purse") == "fresh" and window.dot_state("burden") == "fresh", "but not the purse or the burden")
	link.receive(STAT_FRAME)
	link.receive(INFO_FRAME)
	check(window.dot_state("stats") == "fresh", "until MUME states it again")
	link.receive('MMapper.Char.Item {"action":"remove","item":"a ruby ring","text":"You stop using a ruby ring."}')
	check(window.dot_state("stats") == "stale", "removing it too")
	link.receive(STAT_FRAME)
	link.receive(INFO_FRAME)
	link.receive('Char.Vitals {"mood":"aggressive"}')
	check(window.dot_state("stats") == "stale", "a new mood puts OB, DB and PB in doubt")
	check(window.stat_labels[1].text.ends_with("Mood: aggressive."), "the mood is live: %s" % window.stat_labels[1].text)
	link.receive(STAT_FRAME)
	link.receive(INFO_FRAME)
	link.receive('Char.Vitals {"mood":"aggressive","hp":90}')
	check(window.dot_state("stats") == "fresh", "the same mood again is no change")
	link.receive('MMapper.Char.Item {"action":"get","item":"a copper penny","text":"You get a copper penny."}')
	check(window.dot_state("burden") == "stale" and window.dot_state("stats") == "fresh", "picking something up puts the burden in doubt")
	check(app.char_sheet.stale("burden") and not app.char_sheet.stale("stat") and app.char_sheet.stale("level"), "CharSheet.stale() agrees: in doubt, fresh, and old")

	# -- Refresh asks quietly --
	answer_quiet()
	sent_before = link.packages.size()
	window.button_for("info").pressed.emit()
	check(quiet_asked(sent_before) == ["info"] and link.sent.slice(sent_before).is_empty(), "Refresh sends `info` quietly: %s" % str(quiet_asked(sent_before)))
	check(window.status.visible and window.status.text.contains("info"), "the window says what was asked")
	check(window.refresh_button.has_meta(HudStyle.PENDING), "and its button waits for MUME (guide 6.1)")
	link.receive(SCORE_FRAME)
	check(not window.status.visible, "until the reply comes")
	check(not window.refresh_button.has_meta(HudStyle.PENDING), "the reply ends the wait")

	# -- The rules of FEAT.503 --
	# Seen without opening anything: the stats, the alignment, travel points, citizenships, the load, the practice.
	check(not window.more.visible, "the fold-out is closed")
	for part: String in ["stats", "alignment", "travel", "welcome", "burden", "practice"]:
		check((window.bodies[part] as Control).is_visible_in_tree() and not window.more.is_ancestor_of(window.bodies[part]),
			"%s is seen with the fold-out closed" % part)
	# The fold-out holds the rest, at once.
	for part: String in ["progress", "effects", "wounds", "person", "skills"]:
		check(window.more.is_ancestor_of(window.bodies[part]) and not (window.bodies[part] as Control).is_visible_in_tree(),
			"%s is in the fold-out" % part)
	window.more_button.toggled.emit(true)
	check(window.more.visible and (window.bodies["person"] as Control).is_visible_in_tree()
		and (window.bodies["skills"] as Control).is_visible_in_tree(), "one press opens the whole rest")
	window.more_button.toggled.emit(false)
	check(not window.more.visible, "and closes it")
	# No other buttons: Refresh, the practice row, the fold-out and Change language (in the fold-out), no ability sets.
	var names: Array[String] = []
	# The page's head actions (Refresh) stand in the sheet's head (FEAT.234), out of the page: counted with it.
	for found: Node in window.find_children("*", "Button", true, false) + [window.refresh_button]:
		names.append(str(found.name))
	names.sort()
	check(names == ["ChangelanguageButton", "MoreButton", "PracticeButton", "RefreshButton"], "no extra buttons: %s" % str(names))
	# The practice row: one click asks `prac` once, quietly, through KnownSkills.request(); the table answers it.
	var skills: KnownSkills = app.contexts.session.skills
	skills.playing = true
	answer_quiet()
	check(window.practice_button.text == "Ask MUME" and window.part_text("practice") == "Practice —", "no sessions known: %s" % window.practice_button.text)
	sent_before = link.packages.size()
	window.practice_button.pressed.emit()
	window.practice_button.pressed.emit()
	check(quiet_asked(sent_before) == ["prac"] and link.sent.slice(sent_before).is_empty(), "the click asks `prac` once, quietly: %s" % str(quiet_asked(sent_before)))
	check(window.practice_button.has_meta(HudStyle.PENDING), "the practice row waits for MUME")
	link.feed([[Protocol.MMAPPER_CHAR_SKILLS, {"sessionsLeft": 4, "complete": true, "paged": false, "rows": [{"name": "Bash", "knowledge": "Fair", "class": "Warrior"}]}]])
	answer_quiet()
	check(window.practice_button.text == "4 sessions left" and not window.practice_button.has_meta(HudStyle.PENDING),
		"the table answers it: %s" % window.practice_button.text)

	# -- Escape closes; P toggles; the menu toggles --
	await key(KEY_ESCAPE)
	check(not window.visible, "Escape closes the sheet")
	answer_quiet()
	sent_before = link.packages.size()
	await key(KEY_P)
	check(window.visible, "P opens it again")
	await key(KEY_P)
	check(not window.visible, "and P closes it")
	check(quiet_asked(sent_before) == ["info"], "each opening asks once, closing nothing: %s" % str(quiet_asked(sent_before)))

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
	feature.toggle()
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

	# -- The link goes: nothing known is claimed --
	app.char_sheet.clear()
	feature.open()
	check(window.stat_labels[1].text.begins_with("OB: —") and window.dot_state("stats") == "never", "cleared, the sheet is dashes again")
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
	bare.queue_free()

	if failed:
		print("character sheet smoke FAILED")
		end_test(1)
		return
	print("character sheet smoke OK")
	end_test(0)
