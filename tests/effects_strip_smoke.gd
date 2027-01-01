# tier: fast
extends "res://tests/test_support.gd"


const Answers = preload("res://tests/command_answer_support.gd")
const FIRST := preload("res://src/runtime/hud/target_bar.gd")
const AffectsFeed = preload("res://tests/affects_feed.gd")

const TABLE: Array = [
	{"name": "Armour", "knowledge": "Good", "class": "Magic User", "mana": 30, "casting": "Very short"},
	{"name": "Shield", "knowledge": "Good", "class": "Magic User", "mana": 31, "casting": "Very short"},
	{"name": "Bless", "knowledge": "Fair", "class": "Cleric", "mana": 12, "casting": "Short"},
	{"name": "Sanctuary", "knowledge": "Fair", "class": "Cleric", "mana": 40, "casting": "Short"},
	{"name": "Breath of briskness", "knowledge": "Good", "class": "Cleric", "mana": 25, "casting": "Short"},
	{"name": "Bash", "knowledge": "Fair", "class": "Warrior"}, {"name": "Kick", "knowledge": "Good", "class": "Warrior"}]

const LIGHT_WOUND: Dictionary = {"severity": "light", "location": "head", "state": "clean"}
const DEEP_WOUND: Dictionary = {"severity": "deep", "location": "leg", "state": "clean"}

var failed: bool = false
var playing: bool = true
var time: float = 100.0
var unix: float = 50000.0
var sent: Array[String] = []
var affects: CharAffects
var told: AffectsFeed
var vitals: CharVitals
var sheet: CharSheet
var group: GroupState
var known: KnownSkills
var spells: ActionButtons
var model: ActionModel
var facts: ActionFacts
var strip: EffectsStrip

func _initialize() -> void:
	call_deferred("run")

func in_game() -> bool:
	return playing

func colour(cell: Button) -> Color:
	return cell.get_theme_color("font_color")

func same(a: Color, b: Color) -> bool:
	return a.is_equal_approx(b)

func line(detail: String, phase: String) -> void:
	match phase:
		"up": told.up(detail)
		"refresh": told.refresh(detail)
		"down": told.down(detail)

func stat(listed: Array) -> void:
	told.stat(listed)

func pass_time(seconds: float) -> void:
	time += seconds
	unix += seconds
	strip.refresh()

func words() -> Array:
	return Array(strip.good_words())

func troubles() -> Array:
	return Array(strip.trouble_words())

func double_click() -> InputEventMouseButton:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.double_click = true
	return click

func cell(effect: String) -> Button:
	return strip.cells.get(effect)

func hint(effect: String) -> String:
	return KeyHints.hint_of(cell(effect))

func fresh_strip(width: float = 640.0) -> void:
	affects = CharAffects.new()
	affects.clock = func() -> float: return unix
	told = AffectsFeed.new(func(frame: Array) -> void: affects.receive(frame[0], frame[1]), func() -> float: return unix)
	vitals = CharVitals.new()
	sheet = CharSheet.new()
	group = GroupState.new()
	known = KnownSkills.new()
	known.take_table({"rows": TABLE, "complete": true})
	spells = ActionButtons.new("spells")
	spells.bind_skills(known)
	model = ActionModel.new()
	model.load_rules()
	model.clock = func() -> float: return time
	facts = ActionFacts.new()
	facts.mana = 100.0
	model.update(facts)
	sent = []
	strip = EffectsStrip.new()
	strip.icons = HudIcons.new()
	strip.clock = func() -> float: return time
	root.add_child(strip)
	strip.size = Vector2(width, Hud.STATUS_HEIGHT)
	strip.flags.bind(vitals, sheet, group, SessionGate.playing_when(in_game))
	strip.bind(affects, spells, func(text: String) -> bool:
		sent.append(text)
		return Answers.enrol(text), SessionGate.playing_when(in_game))
	strip.bind_actions(model)

func free_strip() -> void:
	strip.free()
	spells.free()
	for node: Node in [vitals, sheet, group, known]:
		node.free()
	affects = null
	model = null

func wound_icon_goes_with_the_wound() -> void:
	fresh_strip()
	told.publish()
	sheet.receive("MMapper.Char.Stat", {"affects": [], "wounds": ["a light wound at the head (clean)", "a deep wound at the leg (clean)"]})
	told.wounds([LIGHT_WOUND, DEEP_WOUND])
	check(troubles() == ["Wounds 2"], "a stat lists two wounds: one icon that counts them: %s" % [troubles()])
	var tip: String = (strip.trouble_cells["wounds"] as Button).tooltip_text
	check("Light wound, head: clean" in tip and "Deep wound, leg: clean" in tip, "its hover names each wound: %s" % tip)
	told.wounds([DEEP_WOUND])
	check(troubles() == ["Wounds 1"], "one of them ends: one is left: %s" % [troubles()])
	told.wounds([])
	check(troubles().is_empty() and not (strip.trouble_cells["wounds"] as Button).visible,
		"MMapper's list has no wound any more: its icon goes at once, whatever the last stat said: %s" % [troubles()])
	free_strip()

func every_icon_of_the_row_says_what_it_is() -> void:
	fresh_strip(2000.0)
	var row := CharacterEffects.new()
	row.source = strip
	row.icons = strip.icons
	row.size = Vector2(4000.0, 24.0)
	root.add_child(row)
	stat(["hunger", "thirst", "unable to quit"])
	row.refresh()
	check(row.cells.is_empty() and "No quit" in troubles(),
		"\"unable to quit\" is a lock among the troubles, no scroll in the row under the bars: %s / %s" % [row.cells.keys(), troubles()])
	var no_quit: Button = strip.trouble_cells.get("No quit") as Button
	check(no_quit != null and "cannot quit" in no_quit.tooltip_text, "its hover says in words what it is")
	var names: Array = affects.places.effects.keys().filter(func(name: String) -> bool:
		return affects.places.state_of(name) == MessagePlaces.FRAME)
	names.append("an effect nobody listed")
	stat(names)
	row.refresh()
	var wordless: PackedStringArray = []
	var faceless: PackedStringArray = []
	var parchment: Texture2D = load(ItemClassifier.ICON_FOLDER + "Parchment.png")
	for cell_of: Button in row.cells.values():
		if cell_of.tooltip_text.split("\n", false).size() < 2:
			wordless.append(cell_of.tooltip_text)
		if cell_of.icon == parchment or (cell_of.icon == null and cell_of.text.is_empty()):
			faceless.append(cell_of.tooltip_text)
	check(row.cells.size() == names.size() and wordless.is_empty(),
		"every one of the row's %d icons has its name and a line of what it is on hover: %s" % [row.cells.size(), wordless])
	check(faceless.is_empty(), "none is a scroll that stands for anything: its own picture or its letters: %s" % [faceless])
	row.free()
	free_strip()

func an_effect_stands_as_a_row_with_its_time() -> void:
	fresh_strip()
	strip.size = Vector2(300.0, 600.0)
	told.publish()
	line("shield", "up")
	line("armour", "up")
	line("dark aura", "up")
	pass_time(130.0)
	var shield: Button = cell("shield")
	var mark: EffectsStrip.Mark = strip.marks["shield"]
	check(shield.visible and mark.word == "2:10 / 26:00" and mark.mirrored and is_equal_approx(strip.row_rect(shield).end.x, strip.size.x),
		"a spell on the player stands at the right edge, its time on it against the usual time: %s" % mark.word)
	check((strip.marks["dark aura"] as EffectsStrip.Mark).word == "2:10", "no agreed usual time: only the time it has been on")
	pass_time(1.0)
	check(mark.word == "2:11 / 26:00", "it ticks up: %s" % mark.word)
	check(shield.tooltip_text.begins_with("Shield\n") and "Usually lasts 26:00 (community value)" in shield.tooltip_text and "On for 2 min" in shield.tooltip_text,
		"its tooltip has its name, the community's time and how long it is on: %s" % shield.tooltip_text)
	check("Can end early when you are hit" in cell("armour").tooltip_text and "No usual time known" in cell("dark aura").tooltip_text,
		"it says what can end early and what nobody has timed: %s / %s" % [cell("armour").tooltip_text, cell("dark aura").tooltip_text])
	var blinks: Array[int] = [0]
	shield.visibility_changed.connect(func() -> void: blinks[0] += 1)
	for _second: int in 3:
		pass_time(1.0)
	check(blinks[0] == 0, "the ticking leaves the row standing, so its tooltip can open: %d changes" % blinks[0])
	strip.size.x = 60.0
	check(mark.word.is_empty() and not strip.terse, "a time wider than the column leaves its icon alone and takes no other row's words")
	strip.size.x = 300.0
	check(mark.word == "2:14 / 26:00", "room again: its time is back: %s" % mark.word)
	check(shield.get_theme_stylebox("normal") is StyleBoxFlat and (shield.get_theme_stylebox("normal") as StyleBoxFlat).bg_color.a > 0.5,
		"a ground behind the time, as the troubles have, to read it over any view")
	stat(["armour", "shield", "dark aura", "bless", "noquit"])
	check(strip.row_rect(cell("dark aura")).position.y < strip.row_rect(shield).position.y and strip.row_rect(shield).position.y < strip.row_rect(cell("armour")).position.y,
		"the sooner it ends the nearer the foot; one of no known time on top")
	check(not cell("bless").visible and strip.state_of("bless") == "on", "a start nobody saw has no time to tell: it stays under the portrait only")
	var no_quit: Button = strip.trouble_cells["No quit"]
	check(is_equal_approx(strip.row_rect(no_quit).end.y, strip.size.y) and strip.rows_used == 4 and strip.row_rect(shield).end.y < strip.row_rect(no_quit).position.y,
		"the troubles stand at the foot, the good effects over them")
	strip.max_rows = 2
	strip.arrange()
	check(cell("armour").visible and not shield.visible and not cell("dark aura").visible, "the one that ends soonest keeps its row")
	check(no_quit.visible and strip.rows_used == 2 and not strip.more.visible and strip.folded_troubles.is_empty(),
		"short of room the good effects give way, never a trouble")
	strip.max_rows = 12
	line("tiredness", "up")
	pass_time(65.0)
	check((strip.trouble_marks["Tired"] as EffectsStrip.Mark).word == "1:05 / 5:30", "a trouble's row has its time too: %s" % (strip.trouble_marks["Tired"] as EffectsStrip.Mark).word)
	line("shield", "refresh")
	pass_time(120.0)
	check(mark.word == "2:00 / 26:00" and "On for 5 min\nRenewed 2 min ago\nAbout 24 min left" in shield.tooltip_text,
		"renewed: the row counts from the renewal and the tooltip says when that was: %s / %s" % [mark.word, shield.tooltip_text])
	vitals.character = "Tester"
	strip.profile = {"durations": {ProfileStore.tidy_name("Tester"): {"shield": [1000, 1200]}}}
	strip.refresh()
	check(mark.word == "2:00 / 18:20" and "Yours lasted 18:20 on average (last 2)" in shield.tooltip_text and "Usually lasts 26:00 (community value)" in shield.tooltip_text,
		"this character's own average is the usual time once measured; the tooltip has both: %s / %s" % [mark.word, shield.tooltip_text])
	strip.profile = {}
	vitals.character = ""
	line("shield", "down")
	check(not shield.visible, "it ends: its row goes")
	free_strip()

func rows_hold_their_order_while_the_clock_runs() -> void:
	fresh_strip()
	strip.size = Vector2(300.0, 600.0)
	told.publish()
	line("strength", "up")
	line("shield", "up")
	affects.clock = func() -> float:
		unix += 0.001
		return unix
	strip.refresh()
	check(strip.row_rect(cell("shield")).position.y < strip.row_rect(cell("strength")).position.y,
		"two that end together stand in the table's order, however the clock moves between two looks at it")
	free_strip()

func run() -> void:
	await settle(2)

	var bare := EffectsStrip.new()
	root.add_child(bare)
	bare.refresh()
	await settle(2)
	check(not bare.visible and bare.good_words().is_empty() and bare.trouble_words().is_empty() and bare.mouse_filter == Control.MOUSE_FILTER_IGNORE,
		"bound to nothing: hidden, no word, the pointer let through, no error")
	bare.free()

	wound_icon_goes_with_the_wound()
	every_icon_of_the_row_says_what_it_is()
	an_effect_stands_as_a_row_with_its_time()
	rows_hold_their_order_while_the_clock_runs()

	fresh_strip()
	check(strip.visible and words().is_empty() and troubles().is_empty() and not strip.unknown.visible and strip.rows_used == 0,
		"before anything is known of the effects: the troubles' column is empty, no dash (ADR 0191: no good spell is drawn here)")

	told.publish()
	line("armour", "up")
	check(words() == ["Armour"] and strip.state_of("armour") == "bright" and same(colour(cell("armour")), EffectsStrip.BRIGHT) and not strip.unknown.visible,
		"armour takes hold: its word, bright, and the dash gone: %s" % [words()])
	pass_time(EffectsStrip.BRIGHT_SECONDS - 0.1)
	check(strip.state_of("armour") == "bright", "still bright just under %.0f s" % EffectsStrip.BRIGHT_SECONDS)
	pass_time(0.2)
	check(strip.state_of("armour") == "on" and same(colour(cell("armour")), ModeLetters.colour(null, "on")) and not (strip.marks["armour"] as EffectsStrip.Mark).struck,
		"then on: the switches' green")
	pass_time(838.0)
	check(hint("armour") == "armour · on 14 min", "its hint says how long: %s" % hint("armour"))
	line("armour", "refresh")
	check(strip.state_of("armour") == "bright", "renewed: bright again")
	pass_time(EffectsStrip.BRIGHT_SECONDS + 0.1)
	check(strip.state_of("armour") == "on" and hint("armour") == "armour · on 14 min", "and green again; the hint counts from when it took hold: %s" % hint("armour"))
	check("On for 14 min" in strip.about_words("armour"), "a renewed effect's tooltip counts from its start too: %s" % strip.about_words("armour"))
	stat(["armour", "shield", "bless"])
	check(words() == ["Armour", "Shield", "Bless"] and strip.state_of("shield") == "on" and same(colour(cell("shield")), ModeLetters.colour(null, "on"))
		and same(colour(cell("shield")), colour(cell("armour"))),
		"what only stat told is on at once, never bright, in the same green as any (no \"half on\"): %s" % [words()])
	check(hint("shield") == "shield · from stat" and hint("armour") == "armour · on 14 min", "its hint says so: %s" % hint("shield"))

	line("sanctuary", "up")
	line("strength", "up")
	line("breath of briskness", "up")
	check(words() == ["Armour", "Shield", "Str", "Bless", "Sanct", "BoB"], "the table's words in the table's order, whichever came first: %s" % [words()])
	check(affects.table.keys().slice(0, 7) == ["armour", "shield", "strength", "bless", "sanctuary", "breath of briskness", "sense life"],
		"the table begins as the user named them: %s" % [affects.table.keys().slice(0, 7)])
	check(strip.cells.keys().all(func(effect: String) -> bool: return cell(effect).visible == (CharAffects.began_at(strip.entry_of(effect)) >= 0.0)),
		"a good spell has a row here exactly when its start was seen; the row under the portrait shows them all")
	var skills_table: Dictionary = spells.table
	var agree: PackedStringArray = []
	var long: PackedStringArray = []
	for effect: String in affects.table:
		var short: String = str((affects.table[effect] as Dictionary).get("short", ""))
		if skills_table.has(effect) and affects.kind_of(effect) == "good" and str(skills_table[effect].get("short", "")) != short:
			agree.append(effect)
		if short.length() > 8 or (short.is_empty() and bool((affects.table[effect] as Dictionary).get("strip", true))):
			long.append(effect)
	check(agree.is_empty() and long.is_empty() and not affects.look_of("armour").has("label"),
		"every entry has a word of at most 8 letters, a spell's the same as the slot buttons'; the monograms are gone: %s %s" % [agree, long])

	pass_time(5.0)
	line("sanctuary", "down")
	check(strip.state_of("sanctuary") == "faded" and same(colour(cell("sanctuary")), ModeLetters.colour(null, "partial")) and (strip.marks["sanctuary"] as EffectsStrip.Mark).struck
		and hint("sanctuary") == "sanctuary · faded", "sanctuary fades: warm, struck through, \"faded\" in its hint")
	pass_time(EffectsStrip.FADED_SECONDS - 0.1)
	check(strip.state_of("sanctuary") == "faded", "still so just under %.0f s" % EffectsStrip.FADED_SECONDS)
	pass_time(0.2)
	check(strip.state_of("sanctuary") == "off" and same(colour(cell("sanctuary")), ModeLetters.colour(null, "off")) and not (strip.marks["sanctuary"] as EffectsStrip.Mark).struck
		and hint("sanctuary") == "sanctuary · off", "then off: the switches' grey, no line through it")
	pass_time(3600.0)
	check(words() == ["Armour", "Shield", "Str", "Bless", "Sanct", "BoB"] and strip.state_of("sanctuary") == "off",
		"an hour later still in its place, grey: %s" % [words()])

	line("orkish draught", "up")
	stat(["armour", "shield", "bless", "strength", "breath of briskness", "orkish draught", "frobnication"])
	check(words() == ["Armour", "Shield", "Str", "Bless", "Sanct", "BoB", "Draught", "Frobnic"],
		"a draught among them, and a name the table does not know after them, its word made from its name: %s" % [words()])
	check(not strip.castable("orkish draught") and not strip.castable("strength") and not strip.castable("frobnication") and strip.castable("armour")
		and strip.castable("sanctuary"),
		"no cast on what is no spell, nor on a spell a whole prac table lacks (strength); armour and the grey sanctuary take one")
	line("orkish draught", "down")
	line("strength", "down")
	stat(["armour", "shield", "bless", "breath of briskness"])
	check(strip.state_of("orkish draught") == "faded" and strip.state_of("strength") == "faded" and strip.state_of("frobnication") == "faded",
		"they fade like any other")
	pass_time(EffectsStrip.FADED_SECONDS + 0.1)
	check(words() == ["Armour", "Shield", "Bless", "Sanct", "BoB"] and not strip.places.has("strength") and not strip.cells.has("orkish draught"),
		"and go after their %.0f s rather than staying grey: %s" % [EffectsStrip.FADED_SECONDS, words()])
	await settle(2)

	strip.press("armour")
	check(sent == ["cast 'armour'"] and strip.waiting("armour") and not strip.castable("armour") and cell("armour").modulate.is_equal_approx(HudStyle.fade(HudStyle.HELD_ALPHA)),
		"a click on a word that is on casts it: %s; the word is faded and deaf" % [sent])
	strip.press("armour")
	strip.on_cell_input("armour", double_click())
	cell("armour").pressed.emit()
	check(sent.size() == 1 and strip.card_of == "armour" and strip.card_text.text.begins_with("Armour\nA magical armour"),
		"a second cast sends nothing while it waits; a plain click opens the card, which names it: %s" % strip.card_text.text)
	strip.close_card()
	check(not cell("armour").disabled, "the waiting word is not disabled, so a click reaches it and opens its card")
	line("armour", "refresh")
	check(strip.waiting("armour"), "MUME's line for the spell, which may be another's cast, does not end the wait")
	Answers.answer(strip)
	strip.refresh()
	check(not strip.waiting("armour") and strip.castable("armour") and cell("armour").modulate == Color.WHITE and strip.state_of("armour") == "bright",
		"its own answer does: bright, and it takes a click again")
	cell("sanctuary").pressed.emit()
	check(sent == ["cast 'armour'"] and strip.card_of == "sanctuary" and strip.card_text.text.ends_with("Double-click to cast it again."),
		"a plain click casts nothing; the card says how: %s" % strip.card_text.text)
	strip.close_card()
	strip.on_cell_input("sanctuary", double_click())
	check(sent == ["cast 'armour'", "cast 'sanctuary'"] and strip.waiting("sanctuary") and strip.state_of("sanctuary") == "off",
		"a click on a grey word casts it, bare, on the character itself; nothing flips before MUME says so: %s" % [sent])
	Answers.answer(strip, CommandLine.UNCLEAR)
	check(not strip.waiting("sanctuary") and strip.castable("sanctuary"), "no clear answer: the wait is over")
	line("bless", "up")
	line("bless", "down")
	strip.press("bless")
	check(strip.state_of("bless") == "faded" and sent.back() == "cast 'bless'" and strip.waiting("bless"), "a click on a word just faded casts it: %s" % sent.back())
	Answers.answer(strip, CommandLine.REFUSED, "You lost your concentration!")
	check(not strip.waiting("bless"), "a cast MUME refuses ends the wait")
	var before: int = sent.size()
	stat(["armour", "shield", "strength"])
	strip.press("strength")
	check(sent.size() == before and not strip.castable("strength"), "known not to be known: no cast")
	known.take_table({"rows": TABLE, "complete": false})
	strip.refresh()
	strip.press("strength")
	check(sent.back() == "cast 'strength'" and sent.size() == before + 1, "not yet said (a table the pager cut): still pressable, MUME answers")
	Answers.answer(strip)
	playing = false
	strip.press("armour")
	playing = true
	check(sent.size() == before + 1, "nothing goes while no character is in the game")

	facts.mana = 5.0
	model.update(facts)
	var noticed: Array = []
	model.noticed.connect(func(action: StringName, answer: Dictionary) -> void: noticed.append([action, answer]))
	before = sent.size()
	strip.press("armour")
	check(sent.size() == before and not strip.waiting("armour") and noticed.size() == 1 and noticed[0][0] == &"slot.armour"
		and str(noticed[0][1]["line"]).begins_with("Alas, not enough mana flows through you..."),
		"no mana: the model stops the click under the slot's own action name, with MUME's words for the reason line: %s" % [noticed])
	strip.press("armour")
	check(sent.size() == before + 1 and sent.back() == "cast 'armour'", "the same click again within a second goes anyway")
	Answers.answer(strip)
	facts.mana = 100.0
	model.update(facts)

	check(affects.places.seconds_of("shield") == 1560.0 and affects.places.seconds_of("dark aura") < 0.0 and affects.places.seconds_of("hunger") < 0.0,
		"a cited community timing (shield 1560 s); none for a contested one (dark aura) nor an uncited one (hunger)")
	line("shield", "up")
	strip.refresh()
	var shield_mark: EffectsStrip.Mark = strip.marks["shield"]
	var hero_icons := CharacterEffects.new()
	hero_icons.source = strip
	hero_icons.size = Vector2(640, 32)
	root.add_child(hero_icons)
	hero_icons.refresh()
	var icon := hero_icons.cell_for("shield", false) as HudStyle.LiveTip
	var ring: CharacterEffects.StateMark = icon.get_node("StateMark")
	pass_time(70.0)
	hero_icons.refresh()
	check(icon.tooltip_text.ends_with("\nOn for 1 min\nAbout 24 min left (~ community-observed)"),
		"the avatar's tooltip says how long it has been on and about how long it lasts: %s" % icon.tooltip_text)
	var open_tip := icon.card_of(icon.tooltip_text)
	pass_time(120.0)
	hero_icons.refresh()
	check(open_tip.text.ends_with("\nOn for 3 min\nAbout 22 min left (~ community-observed)"), "an open tooltip counts on: %s" % open_tip.text)
	open_tip.free()
	check(strip.cells["shield"].tooltip_text == icon.tooltip_text, "the strip's cell says the same")
	line("armour", "up")
	line("dark aura", "up")
	strip.refresh()
	pass_time(120.0)
	check(strip.about_words("dark aura").ends_with("\nOn for 2 min"),
		"no known length: only how long it has been on: %s" % strip.about_words("dark aura"))
	strip.open_card("armour")
	var first_card: String = strip.card_text.text
	pass_time(120.0)
	check(strip.card.visible and strip.card_text.text != first_card, "an open card counts on: %s" % strip.card_text.text)
	strip.close_card()
	line("armour", "down")
	line("dark aura", "down")
	line("shield", "down")
	strip.refresh()
	line("shield", "up")
	strip.refresh()
	check(not ring.timer.is_empty() and not ring.timer.measured, "the avatar shows a community ring")
	check(is_equal_approx(shield_mark.left, 1.0) and not shield_mark.measured and not shield_mark.overrun,
		"a spell just up: a full ring, community-observed (dashed): %.3f" % shield_mark.left)
	pass_time(780.0)
	check(absf(shield_mark.left - 0.5) < 0.01 and strip.countdown_words("shield").ends_with("(~ community-observed)"),
		"half its cited time later, half a ring, said as community-observed: %s" % strip.countdown_words("shield"))
	pass_time(900.0)
	check(shield_mark.overrun and strip.countdown_words("shield") == "over its usual time", "past its time and no line yet: \"!\"")
	line("shield", "refresh")
	strip.refresh()
	check(not shield_mark.overrun and is_equal_approx(shield_mark.left, 1.0), "MUME's renew line wins and starts it again")
	check(strip.about_words("shield").ends_with("\nOn for 28 min\nRenewed 0 s ago\nAbout 26 min left (~ community-observed)"),
		"the tooltip says how long it is on in all, and what is left from the refresh, as the ring does: %s" % strip.about_words("shield"))
	vitals.character = "Tester"
	strip.profile = {"durations": {ProfileStore.tidy_name("Tester"): {"shield": [1000, 1200]}}}
	pass_time(550.0)
	check(shield_mark.measured and absf(shield_mark.left - 0.5) < 0.01 and strip.countdown_words("shield").ends_with("(measured)"),
		"this character's own lengths (1000 and 1200 s) win over the cited one: a solid ring, half gone: %s" % strip.countdown_words("shield"))
	hero_icons.refresh()
	check(ring.timer.measured and absf(ring.timer.left - 0.5) < 0.01, "avatar uses the same measured duration")
	check(strip.about_words("shield").ends_with("\nOn for 37 min\nRenewed 9 min ago\nAbout 9 min left (measured)"),
		"the tooltip says the measured time left, not the table's: %s" % strip.about_words("shield"))
	hero_icons.free()
	strip.profile = {}
	vitals.character = ""
	stat(["armour", "shield", "strength"])
	check(strip.countdown("strength").is_empty() and strip.marks["strength"].left < 0.0, "only stat listed it: no ring")
	check(strip.about_words("strength").ends_with("\n" + CharAffects.START_UNSEEN),
		"its start was not seen: said so, with no time: %s" % strip.about_words("strength"))
	line("shield", "down")
	strip.refresh()
	check(shield_mark.left < 0.0, "faded: no ring")

	strip.size = Vector2(300.0, 600.0)
	check(troubles().is_empty(), "no trouble yet")
	group.receive("Group.Set", [{"id": 1, "name": "Tester", "type": "you", "hungry": true}])
	strip.refresh()
	var hungry: Button = strip.trouble_cells["hungry"]
	var foot := func(control: Control) -> bool:
		var at: Rect2 = strip.row_rect(control)
		return is_equal_approx(at.end.x, strip.size.x) and is_equal_approx(at.end.y, strip.size.y) and is_equal_approx(at.size.y, Hud.STATUS_HEIGHT)
	check(troubles() == ["Hungry"] and hungry.visible and foot.call(hungry) and hungry.get_rect() == strip.row_rect(hungry) and strip.rows_used == 1,
		"hungry: at the column's foot, right-aligned, in place at once: %s" % hungry.get_rect())
	check(same(colour(hungry), EffectsStrip.BUBBLE) and KeyHints.hint_of(hungry).is_empty() and not hungry.tooltip_text.is_empty(),
		"it comes in bright; no hint for a word that is the whole name, and a tooltip (round 4): %s" % hungry.tooltip_text)
	var hungry_mark: EffectsStrip.Mark = strip.trouble_marks["hungry"]
	check(hungry_mark.word == "Hungry" and hungry_mark.ringed and hungry_mark.picture != null and hungry_mark.mirrored
		and is_equal_approx(hungry_mark.box().end.x, hungry.size.x - HudStyle.STATUS_PAD),
		"its picture, ringed as a trouble, at the screen's edge, its word left of it (the place table's `word`)")
	hungry.pressed.emit()
	check(strip.card_of == "hungry" and not strip.card_text.text.is_empty(), "a click opens its card: %s" % strip.card_text.text)
	strip.close_card()
	pass_time(EffectsStrip.BUBBLE_SECONDS * 0.5)
	check(same(colour(hungry), EffectsStrip.BUBBLE.lerp(ModeLetters.colour(null, "partial"), 0.5)), "half way it is half settled")
	pass_time(EffectsStrip.BUBBLE_SECONDS * 0.5 + 0.01)
	check(same(colour(hungry), ModeLetters.colour(null, "partial")) and not strip.settling(), "and then the switches' warm, no dimmer than any other trouble")
	stat(["armour", "shield", "strength", "tiredness", "noquit"])
	var no_quit: Button = strip.trouble_cells["No quit"]
	var tired: Button = strip.trouble_cells["Tired"]
	check(troubles() == ["Hungry", "Tired", "No quit"] and foot.call(no_quit)
		and is_equal_approx(strip.row_rect(tired).end.y, strip.row_rect(no_quit).position.y - EffectsStrip.ROW_GAP)
		and is_equal_approx(strip.row_rect(hungry).end.y, strip.row_rect(tired).position.y - EffectsStrip.ROW_GAP) and strip.rows_used == 3,
		"two come in: at the foot, and hungry moves up two rows: %s" % [troubles()])
	check(hungry.position.y > strip.row_rect(hungry).position.y + 0.5, "it slides there rather than jumping: at %.1f on its way to %.1f" % [hungry.position.y, strip.row_rect(hungry).position.y])
	await create_timer(EffectsStrip.SLIDE_SECONDS + 0.1).timeout
	check(hungry.get_rect() == strip.row_rect(hungry), "and is there once the move is over: %s" % hungry.get_rect())
	check(same(colour(tired), EffectsStrip.BUBBLE) and same(colour(hungry), ModeLetters.colour(null, "partial"))
		and KeyHints.hint_of(tired) == "tiredness" and KeyHints.hint_of(no_quit) == "noquit",
		"only what begins is bright; a short word's hint is its full name")
	pass_time(EffectsStrip.BUBBLE_SECONDS + 0.1)
	group.receive("Group.Set", [{"id": 1, "name": "Tester", "type": "you", "hungry": true, "thirsty": true, "blind": true, "poison": true,
		"wound": true, "snared": true, "slept": true}])
	told.wounds([LIGHT_WOUND, DEEP_WOUND])
	stat(["armour", "poison (type: venom)", "blindness", "sleep", "hunger", "thirst", "noquit", "novoid", "nosneak", "panic", "tiredness", "haggardness",
		"lethargy", "depression", "disorientation", "disease (type: flu)", "chill touch", "smother"])
	var all: Array = ["Hungry", "Tired", "No quit", "Thirsty", "Smother", "Chill", "Disease", "Dazed", "Despair", "Lethargy", "Haggard", "Panic",
		"Snared", "Asleep", "Blind", "Poisoned", "Bleeding", "Wounds 2"]
	check(troubles() == all, "those there first stay on top; the fifteen that came at once in the fixed order, the most pressing nearest the foot: %s" % [troubles()])
	var shown_words: Array = strip.troubles.map(func(trouble: Dictionary) -> String: return strip.shown_word(trouble))
	check(shown_words == ["Hungry", "", "", "Thirsty", "", "", "", "", "", "", "", "Panic", "Snared", "Asleep", "Blind", "Poisoned", "Bleeding", ""]
		and (strip.trouble_marks[strip.troubles.back()["key"]] as EffectsStrip.Mark).count == 2,
		"the words beside the icons are the important ones only; two light and deep wounds are an icon with a 2: %s" % [shown_words])
	told.wounds([LIGHT_WOUND, {"severity": "grievous", "location": "leg", "state": "clean"}])
	check(strip.shown_word(strip.troubles.back()) == "Wounds 2", "a grievous one among them: the word too: %s" % [strip.troubles.back()])
	check(strip.trouble_cells.size() == all.size() and KeyHints.hint_of(no_quit) == "noquit · novoid" and not "Nosneak" in troubles(),
		"one word where a flag and an effect say the same thing (blind and blindness), noquit and novoid one \"No quit\", nosneak never (it is Sneak's blocked)")
	strip.max_rows = 20
	strip.arrange()
	var stacked: bool = true
	var below: float = strip.size.y + EffectsStrip.ROW_GAP
	for index: int in range(strip.troubles.size() - 1, -1, -1):
		var at: Rect2 = strip.row_rect(strip.trouble_cells[strip.troubles[index]["key"]])
		stacked = (stacked and (strip.trouble_cells[strip.troubles[index]["key"]] as Button).visible and is_equal_approx(at.end.x, strip.size.x)
			and is_equal_approx(at.end.y, below - EffectsStrip.ROW_GAP) and at.size.x <= strip.size.x)
		below = at.position.y
	check(stacked and not strip.more.visible and strip.rows_used == 18 and is_equal_approx(strip.column_height(), 18 * HudStyle.HIT + 17 * EffectsStrip.ROW_GAP),
		"all eighteen, one a row from the foot up, right-aligned, none folded in %.0f px" % strip.size.y)
	pass_time(EffectsStrip.BUBBLE_SECONDS + 0.1)
	var warm: bool = true
	for key: String in strip.trouble_cells:
		warm = warm and same(colour(strip.trouble_cells[key]), ModeLetters.colour(null, "partial"))
	check(warm, "all in the one warm colour once settled")
	group.receive("Group.Set", [{"id": 1, "name": "Tester", "type": "you", "blind": false, "wound": true}])
	told.wounds([])
	stat(["blindness", "poison"])
	var poisoned: Button = strip.trouble_cells["poison"]
	check(troubles() == ["Poisoned", "Bleeding"] and strip.rows_used == 2 and is_equal_approx(strip.row_rect(poisoned).end.y, strip.size.y - HudStyle.HIT - EffectsStrip.ROW_GAP),
		"the group's no stands against the effect's yes (blind); the rows close up over the ones that ended: %s" % [troubles()])
	playing = false
	strip.refresh()
	check(not strip.visible and troubles().is_empty(), "out of the game: hidden, no trouble")
	group.receive("Group.Set", [{"id": 1, "name": "Tester", "type": "you", "hungry": true}])
	playing = true
	strip.refresh()
	check(strip.visible and troubles() == ["Hungry", "Blind", "Poisoned"] and same(colour(strip.trouble_cells["hungry"]), ModeLetters.colour(null, "partial")),
		"back in the game with a trouble on: its word is there, warm at once: nothing bubbles up that did not begin in sight: %s %s" % [troubles(), colour(strip.trouble_cells["hungry"])])
	group.receive("Group.Update", {"id": 1, "thirsty": true})
	check(await await_until(func() -> bool: return "Thirsty" in troubles(), 3.0, "the strip's timed refresh after a flag came up"),
		"a trouble that begins is picked up by the strip's own timer (%.2f s), unasked: %s" % [EffectsStrip.REFRESH_SECONDS, troubles()])
	check(troubles().back() == "Thirsty", "and it comes in at the foot, the newest: %s" % [troubles()])
	playing = false
	await settle(2)
	check(not strip.visible and troubles().is_empty(), "leaving the game hides the strip within a frame, not at the next timed refresh")
	playing = true
	strip.refresh()

	group.receive("Group.Set", [{"id": 1, "name": "Tester", "type": "you", "hungry": true, "thirsty": true}])
	var fourteen: Array = ["armour", "shield", "strength", "bless", "sanctuary", "breath of briskness", "sense life", "shroud", "detect magic",
		"night vision", "detect invisibility", "protection from evil", "battle glory", "watch room"]
	stat(fourteen + ["noquit", "poison"])
	check(troubles() == ["Hungry", "Thirsty", "Poisoned", "No quit"] and words().size() == 14 and strip.cells.values().all(func(button: Button) -> bool: return not button.visible),
		"fourteen good spells tracked for the portrait row, none drawn; four troubles in the column: %s" % [troubles()])
	strip.max_rows = 3
	strip.arrange()
	check(strip.more.visible and strip.more.text == "+2" and Array(strip.folded_troubles) == ["Hungry", "Thirsty"]
		and not (strip.trouble_cells["hungry"] as Button).visible and (strip.trouble_cells["poison"] as Button).visible and foot.call(strip.trouble_cells["No quit"])
		and is_equal_approx(strip.row_rect(strip.more).end.y, strip.row_rect(strip.trouble_cells["poison"]).position.y - EffectsStrip.ROW_GAP) and strip.rows_used == 3,
		"three rows: the two newest, and over them \"+2\" for the oldest: %s" % [strip.folded_troubles])
	check(KeyHints.hint_of(strip.more) == "Hungry, Thirsty" and strip.more.mouse_filter == Control.MOUSE_FILTER_IGNORE,
		"its hint names them; it takes no click: %s" % KeyHints.hint_of(strip.more))
	strip.size = Vector2(30.0, 600.0)
	check(strip.terse and (strip.trouble_marks[strip.troubles.back()["key"]] as EffectsStrip.Mark).word.is_empty(),
		"narrower than a word: the troubles stand as icons alone")
	strip.size = Vector2(300.0, 600.0)
	strip.max_rows = 12
	strip.arrange()
	check(not strip.more.visible and strip.folded_troubles.is_empty() and strip.rows_used == 4 and not strip.terse, "room again: all four, with their words")

	var store := ProfileStore.new(test_path("effects-strip-smoke"), false)
	var profile: Dictionary = store.create({"name": "Tester"})
	vitals.receive(Protocol.CHAR_STATUS_VARS, {"name": "tester"})
	strip.open_profile(store, profile)
	line("shield", "up")
	pass_time(600.0)
	line("shield", "down")
	var kept: Variant = (profile.get(EffectsStrip.DURATIONS_FIELD, {}) as Dictionary).get("Tester", {})
	check(kept is Dictionary and (kept as Dictionary).get("shield") == [600] and (kept as Dictionary).size() == 1,
		"shield lasted ten minutes from its line to its end: kept in the profile by character: %s" % [kept])
	for i: int in range(8):
		line("shield", "up")
		pass_time(60.0 + i)
		line("shield", "down")
	check(((profile[EffectsStrip.DURATIONS_FIELD]["Tester"]["shield"]) as Array) == [62, 63, 64, 65, 66, 67], "the last %d only" % EffectsStrip.DURATIONS_KEPT)
	affects.clear()
	check(words().is_empty() and strip.places.is_empty() and not strip.unknown.visible,
		"the character leaves the game: every place forgotten")
	affects.receive(Protocol.MMAPPER_CHAR_AFFECTS, {"affects": [{"name": "armour", "since": unix - 100.0, "source": "line"}, {"name": "bless", "source": "stat"}]})
	check(words() == ["Armour", "Bless"] and strip.state_of("armour") == "on", "MMapper's list as it first arrives is no news: on, not bright")
	affects.receive(Protocol.MMAPPER_CHAR_AFFECTS, {"affects": [{"name": "armour", "since": unix - 100.0, "refreshed": unix, "source": "line"}, {"name": "bless", "source": "stat"},
		{"name": "shield", "since": unix, "source": "line"}]})
	check(strip.state_of("armour") == "bright" and strip.state_of("shield") == "bright" and strip.state_of("bless") == "on",
		"a renewal and a new spell in its next list are: bright")
	affects.receive(Protocol.MMAPPER_CHAR_AFFECTS, {"affects": []})
	check(words() == ["Armour", "Shield", "Bless"] and strip.state_of("armour") == "faded" and not strip.unknown.visible,
		"an empty list that is known: the words fade and stay, no dash")
	await settle(2)
	var children: int = strip.get_child_count()
	for i: int in range(20):
		strip.refresh()
	await settle(2)
	check(strip.get_child_count() == children, "twenty refreshes later nothing has piled up: %d children" % children)
	free_strip()
	await settle(2)

	root.size = Vector2i(1280, 800)
	var app: Node3D = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	var link := OfflineLink.new()
	app.link.free()
	app.link = link
	root.add_child(app)
	await settle(5)
	var hud: Hud = app.hud
	var effects: EffectsStrip = hud.effects
	var begun: float = app.char_sheet.affects.now() - 100.0
	link.feed([ProtocolFrames.char_affects([{"name": "armour", "since": begun, "source": "line"}])])
	await settle(2)
	check(not effects.visible and app.char_sheet.affects.has("armour"), "before a character is in the game: tracked, not shown")
	link.feed([ProtocolFrames.char_status_vars({"name": "Tester", "level": 10})])
	link.feed([ProtocolFrames.char_vitals({"hp": 90, "maxhp": 100, "mana": 40, "maxmana": 50, "mp": 80, "maxmp": 90, "hidden": false})])
	link.feed([ProtocolFrames.char_stat({"ob": 60, "db": 42, "pb": 55, "affects": ["armour", "noquit", "hunger", "stored spell armour"], "condition": ["hungry"]}),
		ProtocolFrames.char_affects([{"name": "armour", "since": begun, "source": "line"}, {"name": "noquit", "source": "stat"}, {"name": "hunger", "source": "stat"}])])
	check(await await_until(func() -> bool: return effects.visible, 3.0, "the strip after entering the game"), "in the game: the strip shows by itself")
	await settle(3)
	check(Array(effects.good_words()) == ["Armour"] and Array(effects.trouble_words()) == ["Hungry", "No quit"],
		"MMapper's list and a stat through the link: armour, and hunger and noquit among the troubles: %s / %s" % [effects.good_words(), effects.trouble_words()])
	hud.frame_effects.refresh()
	var icons: Control = hud.frame_effects
	check(icons.visible and icons.get_parent() == hud.frame and is_equal_approx(icons.position.x, hud.frame.effects_rect().position.x)
		and icons.position.x > hud.frame.portrait.get_rect().end.x
		and is_equal_approx(icons.get_rect().end.x, hud.frame.hp.get_rect().end.x)
		and icons.position.y > hud.frame.xp.get_rect().end.y and icons.get_rect().end.y <= hud.frame.size.y,
		"a second effects view stands under the bars, right of the avatar, spanning to the bars' right edge: %s" % icons.get_rect())
	check(icons.cells.has("good:armour") and not icons.cells.has("bad:hungry") and not icons.cells.has("bad:No quit"),
		"ADR 0191: the row under the portrait holds the good effects only; the troubles have their column")
	check((icons.cells["good:armour"] as Button).icon != null, "the armour icon is an imported texture")
	var blinks: Array[int] = [0]
	var blinked := func() -> void: blinks[0] += 1
	(icons.cells["good:armour"] as Button).visibility_changed.connect(blinked)
	for _turn: int in 3:
		hud.frame_effects.refresh()
	check(blinks[0] == 0, "a redraw leaves the icon standing, so its tooltip can open: %d changes" % blinks[0])
	(icons.cells["good:armour"] as Button).visibility_changed.disconnect(blinked)
	link.feed([ProtocolFrames.session_state()])
	var icon_mark: int = link.sent.size()
	(icons.cells["good:armour"] as Button).pressed.emit()
	check(link.sent.slice(icon_mark) == ["cast 'armour'"] and effects.waiting("armour")
		and (icons.cells["good:armour"] as Button).disabled, "the icon uses the lower strip's command and pending state")
	Answers.answer(effects)
	link.feed([ProtocolFrames.char_affects([{"name": "armour", "since": begun, "refreshed": begun + 60.0, "source": "line"}, {"name": "noquit", "source": "stat"}, {"name": "hunger", "source": "stat"}])])
	icons.refresh()
	check(not (icons.cells["good:armour"] as Button).disabled, "the answer enables both views again")
	var console: ConsolePanel = app.console
	var modes: ModeLetters = hud.modes
	var at: Rect2 = effects.get_global_rect()
	var right_edge: float = hud.right_edge(hud.screen)
	var column_top: float = at.end.y - effects.column_height()
	check(effects.get_parent() == hud.status_corner.rows and is_equal_approx(at.end.x, right_edge)
		and is_equal_approx(at.end.y, hud.variables.get_global_rect().position.y - StatusCorner.GROUP_GAP)
		and is_equal_approx(hud.stats.get_global_rect().end.x, right_edge) and at.position.y >= hud.map_corner.end.y + Hud.MARGIN - 0.5
		and at.position.x >= console.get_rect().end.x and effects.rows_used == 3
		and hud.notices.get_global_rect().end.y <= column_top + 0.5,
		"the troubles' column stands right-aligned just above the Stats header and below the minimap; the notices stand over its two rows and the row of armour: %s" % at)
	var console_at: Rect2 = console.get_global_rect()
	var in_row := func() -> bool:
		var flags: Rect2 = modes.get_global_rect()
		return console.is_ancestor_of(modes) and console_at.encloses(flags) and flags.end.x <= console.input.get_global_rect().position.x + 0.5
	check(not (modes.buttons["H"] as Button).visible and in_row.call(),
		"and the switches stand in the command row, inside the console, left of the input: %s in %s" % [modes.get_global_rect(), console_at])
	var modes_x: float = modes.get_global_rect().position.x
	var quit_at: Rect2 = (effects.trouble_cells["No quit"] as Button).get_global_rect()
	var stats_at: Rect2 = hud.stats.get_global_rect()
	link.feed([ProtocolFrames.char_vitals({"hidden": true})])
	modes.refresh()
	await settle(3)
	check((modes.buttons["H"] as Button).visible and effects.get_global_rect() == at and (effects.trouble_cells["No quit"] as Button).get_global_rect() == quit_at
		and hud.stats.get_global_rect() == stats_at and is_equal_approx(modes.get_global_rect().position.x, modes_x) and in_row.call(),
		"Hidden appears and nothing moves: the column, No quit and the figures where they were, the switches still at the command row's left: %s, %s, %s" % [
			modes.get_global_rect(), effects.get_global_rect(), hud.stats.get_global_rect()])
	link.feed([ProtocolFrames.char_vitals({"hidden": false})])
	modes.refresh()

	var mark: int = link.sent.size()
	var point: Vector2 = root.get_final_transform() * quit_at.get_center()
	var down := InputEventMouseButton.new()
	down.position = point
	down.global_position = point
	down.button_index = MOUSE_BUTTON_LEFT
	down.button_mask = MOUSE_BUTTON_MASK_LEFT
	down.pressed = true
	Input.parse_input_event(down)
	await settle(1)
	var up: InputEventMouseButton = down.duplicate()
	up.button_mask = 0
	up.pressed = false
	Input.parse_input_event(up)
	await settle(2)
	var over := InputEventMouseMotion.new()
	over.position = point
	over.global_position = point
	Input.parse_input_event(over)
	await settle(2)
	check(root.gui_get_hovered_control() == effects.trouble_cells["No quit"] and not (effects.trouble_cells["No quit"] as Button).tooltip_text.is_empty(),
		"hovering No quit reaches its cell, which has a tooltip: %s" % [root.gui_get_hovered_control()])
	check(link.sent.slice(mark).is_empty() and effects.card_of == "No quit",
		"a click on a trouble opens its card and sends nothing: %s" % [link.sent.slice(mark)])
	var again: InputEventMouseButton = down.duplicate()
	again.double_click = true
	Input.parse_input_event(again)
	await settle(1)
	Input.parse_input_event(up)
	await settle(2)
	check(link.sent.slice(mark).is_empty(), "a double click on a trouble casts nothing: %s" % [link.sent.slice(mark)])
	effects.close_card()
	hud.hints.set_shown(true)
	hud.hints.settle()
	check(Array(hud.hints.texts()).any(func(text: String) -> bool: return text.begins_with("armour · on ")) and "noquit" in hud.hints.texts(), "its hint among the HUD's while Alt is held: %s" % [hud.hints.texts()])
	hud.hints.set_shown(false)

	var named: Array = hud.base.get_children().map(func(child: Node) -> String: return str(child.name))
	check(hud.get("corner") == null and not "AffectsRow" in named and not "EffectBubbles" in named,
		"the band has no right corner of its own (StatusCorner holds the lower right); no affects row, no bubbles")
	var group_at := func() -> Vector2: return Vector2(maxf(hud.frame.get_rect().end.x, hud.room_panel_rect().end.x) + Hud.REGION_GAP, hud.below_line(hud.top_strip.get_rect().end.y + Hud.EDGE_PAD))
	check(hud.group.position == group_at.call(),
		"the group right of the player's frame, under the top status row, with an effect on the character: %s beside %s" % [hud.group.position, hud.frame.get_rect()])

	var narrow := preload("res://src/runtime/hud/character_effects.gd").new()
	narrow.source = effects
	narrow.size = Vector2(25, 100)
	root.add_child(narrow)
	narrow.refresh()
	check(not "No quit" in narrow.left_out and not "hungry" in narrow.left_out and not narrow.cells.has("bad:hungry"),
		"a narrow icon view lists no trouble: %s" % [narrow.left_out])
	narrow.queue_free()
	hud.layout(Vector2(1280, 720))
	check(hud.group.position == group_at.call() and hud.frame_effects.get_rect().end.y <= hud.frame.size.y,
		"the frame holds all its icon rows, and the group stays beside it: %s beside %s" % [hud.group.position, hud.frame.get_rect()])

	link.feed([[Protocol.MMAPPER_CHAR_SKILLS, {"sessionsLeft": 0, "complete": true, "paged": false, "rows": TABLE + [
		{"name": "Rescue", "knowledge": "Fair", "class": "Warrior"}, {"name": "Escape", "knowledge": "Fair", "class": "Thief"},
		{"name": "Cure serious", "knowledge": "Fair", "class": "Cleric", "mana": 20}, {"name": "Magic missile", "knowledge": "Fair", "class": "Magic User", "mana": 3}]}]])
	link.feed([ProtocolFrames.room_chars_set([
		{"id": 7, "name": "a big orc", "type": "npc", "position": "resting"},
		{"id": 8, "name": "a big orc", "type": "npc", "fighting": "you"}])])
	link.feed([ProtocolFrames.group_set([{"id": 2, "name": "Gandalf", "type": "ally"}, {"id": 1, "name": "Tester", "type": "you", "hungry": true, "thirsty": true}])])
	link.feed([ProtocolFrames.char_vitals({"opponent": "a big orc", "opponent-hits": "hurt", "position": "fighting", "buffer": "Gandalf", "buffer-hits": "wounded"})])
	await settle(6)
	hud.layout(Vector2(1280.0, 800.0))
	await settle(2)
	var row: Rect2 = hud.fight_row.get_global_rect()
	var band: Rect2 = hud.bars.get_global_rect()
	print("at 1280: the fight row %s (skills %.0f, line %.0f, spells %.0f) in the band %s; the strip %s" % [row, hud.skill_buttons.size.x,
		hud.target.size.x, hud.spell_buttons.size.x, band, effects.get_global_rect()])
	check(hud.fight_row.visible and hud.target.buffer.visible, "at 1280 logical the fullest fight row shows, its line with the buffer")
	check(hud.skill_buttons.buttons.size() == hud.skill_buttons.places and hud.spell_buttons.buttons.size() == hud.spell_buttons.places,
		"at 1280 logical both rows of the fight row are full: skills %d of %d, spells %d of %d" % [hud.skill_buttons.buttons.size(),
		hud.skill_buttons.places, hud.spell_buttons.buttons.size(), hud.spell_buttons.places])
	check(row.position.x >= band.position.x - 0.5 and row.end.x <= band.end.x + 0.5 and row.size.x >= hud.fight_row.get_combined_minimum_size().x - 0.5,
		"at 1280 logical the fullest fight row is whole and inside the band: %s in %s, least %s" % [row, band, hud.fight_row.get_combined_minimum_size()])
	check(hud.target.get_global_rect().end.x <= row.end.x + 0.5 and hud.target.get_global_rect().end.y <= hud.cell_row.get_global_rect().position.y + 0.5,
		"at 1280 logical the line stands over the cells and inside the row: %s over %s" % [hud.target.get_global_rect(), hud.cell_row.get_global_rect()])
	var centre: float = clampf(640.0, band.position.x + row.size.x * 0.5, band.end.x - row.size.x * 0.5)
	check(absf(row.get_center().x - centre) < 0.5 and not row.intersects(effects.get_global_rect())
		and not row.intersects(hud.stats.get_global_rect()) and not row.intersects(hud.modes.get_global_rect())
		and not row.intersects(console.get_rect()) and not row.intersects(hud.info.get_rect()),
		"centred as far as the band allows, with nothing in the corner to give way to, clear of the lower right, the log and the room: %s" % row)
	link.feed([ProtocolFrames.room_chars_set([])])

	link.feed([[Protocol.MMAPPER_CHAR_AFFECTS, {"affects": [{"name": "bless", "since": 100, "source": "line"}]}]])
	check(Array(effects.good_words()) == ["Armour", "Bless"] and effects.state_of("armour") == "faded" and effects.state_of("bless") == "bright" and app.char_sheet.affects.from_package,
		"MMapper's next list takes over: bless, new in it, bright, armour, which it does not list, faded: %s" % [effects.good_words()])
	link.feed([ProtocolFrames.group_set([{"bashed": false, "blind": false, "hungry": false, "id": 1.0, "poison": false, "sanctuary": false,
		"slept": false, "snared": false, "thirsty": false, "type": "you", "waiting": false, "wound": false}])])
	link.feed([[Protocol.MMAPPER_CHAR_AFFECTS, {"affects": []}]])
	effects.refresh()
	check(not "Hungry" in Array(effects.trouble_words()) and not "Thirsty" in Array(effects.trouble_words()),
		"the group's own member says not hungry, not thirsty: neither shows: %s" % [effects.trouble_words()])
	link.feed([ProtocolFrames.char_needs({"hungry": true, "thirsty": false})])
	link.feed([ProtocolFrames.char_needs({"hungry": true, "thirsty": true})])
	effects.refresh()
	check(Array(effects.trouble_words()).slice(0, 2) == ["Hungry", "Thirsty"],
		"Char.Needs hungry and thirsty after Group's login false and an empty MMapper list: both in the strip, first: %s" % [effects.trouble_words()])
	link.feed([ProtocolFrames.char_needs({"hungry": false, "thirsty": true})])
	effects.refresh()
	check(not "Hungry" in Array(effects.trouble_words()) and "Thirsty" in Array(effects.trouble_words()),
		"eating ends the hunger, the thirst stays: %s" % [effects.trouble_words()])
	link.feed([ProtocolFrames.char_needs({"hungry": false, "thirsty": false})])
	effects.refresh()
	check(not "Hungry" in Array(effects.trouble_words()) and not "Thirsty" in Array(effects.trouble_words()),
		"and drinking the thirst: %s" % [effects.trouble_words()])

	link.feed([ProtocolFrames.session_state({"role": "driving", "upstream": "connected", "game": "rented", "echo": true})])
	await settle(3)
	check(not effects.visible and effects.places.is_empty() and app.char_sheet.affects.list().is_empty() and not app.char_sheet.affects.from_package,
		"the character leaves the game: the strip hides, its places and the effects are forgotten")
	app.queue_free()
	await settle(2)

	if not failed:
		print("PASS: the effects strip: the states by the clock, the words and their order, clicks and the model's gate, hints, the troubles' column (ADR 0191), +N, its place, the corner empty")
	end_test(1 if failed else 0)
