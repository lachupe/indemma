# tier: fast
extends "res://tests/test_support.gd"

const CENSUS: String = "res://tests/fixtures/reactions_census.json"
const SHOWN: Dictionary[String, String] = {
	"comm.tell": "comms", "comm.gtell": "comms", "comm.say": "comms", "comm.yell": "comms", "comm.shout": "comms",
	"comm.narrate": "comms", "comm.song": "comms", "comm.pray": "comms", "comm.emote": "comms", "comm.social": "comms",
	"comm.watched": "comms", "comm.tell.floating": "float", "comm.gtell.floating": "float", "log.screen": "float", "map.zone.found": "card", "news.unread": "card",
	"call.flee.leader": "banner", "call.flee.member": "line", "call.rescue.leader": "banner", "call.rescue.member": "line",
	"call.disengage.leader": "banner", "call.disengage.member": "line", "call.go.leader": "banner", "call.go.member": "line",
	"call.wait.leader": "banner", "call.wait.member": "line", "call.ride.leader": "banner", "call.ride.member": "line",
	"combat.flee.escaped": "float", "combat.flee.attempt": "float", "combat.charm.attempt": "float", "room.ambush": "float",
	"session.void": "toast", "session.rent_confiscated": "toast",
}
const TOLD: Dictionary[String, Array] = {
	"fight.flee.failed": ["", "#e0876a"], "fight.engaged": ["", "#e0876a"], "fight.death.you": ["", "#e0876a"],
	"fight.death.other": ["", "#e0876a"], "fight.death.cry": ["", "#e0876a"], "fight.line": ["combat", ""],
	"group.list": ["group", ""], "group.joined": ["group", ""], "group.left": ["group", ""], "group.changed": ["group", ""],
	"creature.seen": ["", ""], "creature.updated": ["", ""], "creature.saved": ["", ""], "creature.examined": ["", ""], "creature.model": ["", ""],
	"scout.done": ["", "#7f956a"], "scout.left": ["", "#7f956a"], "moment.achievement.record": ["info", "#c4a000"],
	"moment.secret.record": ["info", "#a8bc92"], "link.connecting": ["", ""], "link.connected": ["", ""], "link.lost": ["", "#ef2929"],
	"map.unplaced": ["", "#c4a000"], "link.old": ["", "#c4a000"], "link.away": ["", "#888a85"],
}
const NEVER_RAISED: Array[String] = ["death lost", "experience got", "achievement lost", "secret lost"]
const ALERTED: Array[String] = ["moment.death.got", "moment.level.lost", "room.ambush", "combat.charm.attempt", "session.void", "session.rent_confiscated"]

var failed: bool = false
var notes: Array[String] = []
var rung: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func engine() -> CommandEngine:
	var made := CommandEngine.new()
	made.said.connect(func(text: String, _bad: bool) -> void: notes.append(text))
	return made

func typed(made: CommandEngine, line: String) -> void:
	notes.clear()
	made.run_typed(line)

func said() -> String:
	return "\n".join(notes)

func run() -> void:
	shipped_values()
	before_binding()
	overrides()
	switched_off()
	layers_of_rows()
	refusals()
	built_once()
	pages()
	shown_places()
	told_by_id()
	calls()
	speech()
	notices()
	table()
	if not failed:
		print("PASS: the shipped reactions and the player's overrides")
	end_test(1 if failed else 0)

func shipped_values() -> void:
	var made: Reactions = ReactionRules.shipped()
	var census: Dictionary = TypedRead.dict_of(JsonFile.fixed(CENSUS))
	var sounds: Dictionary = TypedRead.dict(census, "sounds")
	for event: String in sounds:
		if event != "ui.alert":
			check_eq(made.sound_of(event), str(sounds[event]), "the sound of " + event)
	var places := MessagePlaces.new()
	check(places.load_file(MessagePlaces.PATH), "the effects are read")
	var effects: Dictionary = TypedRead.dict(census, "effects")
	check(effects.size() == places.effects.size() and not effects.is_empty(), "every effect is in the census")
	for effect: String in effects:
		var phases: Dictionary = TypedRead.dict(effects, effect)
		for phase: String in phases:
			var moment: String = "%s %s" % [effect, phase]
			var id: String = places.reaction_id(effect, phase)
			if moment in NEVER_RAISED:
				check(not made.names(id), "no line for a moment nothing raises: " + moment)
			else:
				check_eq(made.answer(id).zone, str(phases[phase]), moment)
	for id: String in SHOWN:
		check_eq(made.answer(id).zone, SHOWN[id], "the place of " + id)
	for id: String in ALERTED:
		check_eq(made.sound_of(id), "ui.alert", "the alert of " + id)
	var seen: Array[String] = []
	for id: String in made.shipped_ids():
		check(id not in seen, "one line an id: " + id)
		seen.append(id)
		var answer: Reactions.Answer = made.answer(id)
		check(answer.zone in Reactions.ZONES and not answer.off and answer.level == -1 and (answer.colour.is_empty() or TOLD.has(id)), "a plain answer: " + id)
		check(sounds.has(id) or SHOWN.has(id) or TOLD.has(id) or id.begins_with("effect.") or id.begins_with("moment."), "in the census: " + id)
		check(Reactions.GROUPS.has(id.get_slice(".", 0)), "in a named group: " + id)
	var catalogue: SoundCatalogue = SoundCatalogue.shipped()
	for id: String in seen:
		var sound: String = made.sound_of(id)
		check(sound.is_empty() or catalogue.heard_on(id) == sound, "a sound the catalogue has: %s %s" % [id, sound])

func before_binding() -> void:
	var hud := Hud.new()
	root.add_child(hud)
	var feed := CommsFeed.new(ReactionRules.shipped())
	root.add_child(feed)
	var catalogue: SoundCatalogue = SoundCatalogue.shipped()
	var zones := ZoneController.new(null, ZoneBook.load_from())
	check(hud.notices.reactions == hud.reactions and hud.messages.reactions == hud.reactions, "a HUD hands its one table on")
	for table_now: Reactions in [hud.reactions, feed.reactions, catalogue.reactions, zones.unbound]:
		check(table_now.waits(), "an owner made reads no rules before it is asked")
	check(hud.reactions.home_of("comm.tell") == "comms" and hud.reactions.home_of("t.g2") == "log", "asked unbound, it knows the shipped places")
	check(feed.reactions.answer("comm.say").zone == "comms" and catalogue.heard_on("blow.hit.slash") == "fight.hit.slash"
		and zones.unbound.answer("map.zone.found").zone == "card", "as every owner does")
	var made: CommandEngine = engine()
	typed(made, "#reaction comm.tell zone=toast")
	hud.bind_reactions(made.reactions, null, feed)
	check(hud.notices.reactions == made.reactions and hud.messages.reactions == made.reactions and feed.reactions == made.reactions,
		"bound, all ask the engine's")
	check(hud.reactions.answer("comm.tell").zone == "toast" and hud.reactions.home_of("comm.tell") == "comms", "a moved line keeps its home")
	hud.queue_free()
	feed.queue_free()
	zones.notice.free()

func overrides() -> void:
	var made: CommandEngine = engine()
	var table_now: Reactions = made.reactions
	typed(made, "#reaction moment.death.got colour=red")
	var answer: Reactions.Answer = table_now.answer("moment.death.got")
	check(answer.zone == "change" and answer.sound == "ui.alert" and answer.colour == LineFates.PALETTE["red"],
		"a field the line does not name stays shipped")
	typed(made, "#reaction moment.death zone=toast")
	check_eq(table_now.answer("moment.death.got").zone, "toast", "a shorter id of the player's speaks for the longer shipped one")
	typed(made, "#reaction moment.death.got zone=banner")
	check_eq(table_now.answer("moment.death.got").zone, "banner", "the exact id wins within a file")
	made.character = InputProfile.new("Bn")
	typed(made, "#reaction -char moment.death zone=float")
	check_eq(table_now.answer("moment.death.got").zone, "float", "the character's file wins over the core's")
	made.character = InputProfile.new("")
	check_eq(table_now.answer("moment.death.got").zone, "banner", "another character does not inherit it")
	check_eq(ReactionRules.shipped().answer("moment.death.got").zone, "change", "the shipped answers are left as they are")

func switched_off() -> void:
	var made: CommandEngine = engine()
	typed(made, "#reaction blow.hit off")
	check(made.reactions.sound_of("blow.hit.slash").is_empty() and made.reactions.sound_of("blow.hit").is_empty(), "a family switched off is silent")
	check(not made.reactions.sound_of("blow.hard").is_empty(), "its neighbour is not")
	typed(made, "#reaction blow.hit.slash on")
	check(made.reactions.sound_of("blow.hit.slash") == "fight.hit.slash" and made.reactions.sound_of("blow.hit.pierce").is_empty(),
		"one of the family switched on again: %s" % made.reactions.sound_of("blow.hit.slash"))
	typed(made, "#unreaction blow.hit")
	check_eq(made.reactions.sound_of("blow.hit"), "fight.hit.crush", "#unreaction brings the shipped one back")
	typed(made, "#reaction -call.flee.leader")
	check(made.reactions.answer("call.flee.leader").off, "#reaction -ID switches a shipped one off: " + said())
	typed(made, "#reaction +call.flee.leader")
	check_eq(made.reactions.answer("call.flee.leader").zone, "banner", "and #reaction +ID on")
	check(not made.core.actions.has("reaction call.flee.leader"), "with no line left behind")
	typed(made, "#reaction moment.level.lost off")
	var answer: Reactions.Answer = made.reactions.answer("moment.level.lost")
	check(answer.off and answer.zone == "none" and answer.sound.is_empty() and answer.level == 0, "off has no place, sound or level")

func layers_of_rows() -> void:
	var made: CommandEngine = engine()
	typed(made, "#reaction >mine call.go.leader zone=toast")
	check_eq(made.reactions.answer("call.go.leader").zone, "toast", "a labelled line counts")
	typed(made, "#reaction -mine")
	check_eq(made.reactions.answer("call.go.leader").zone, "banner", "switched off, the shipped one stands")
	typed(made, "#reaction +mine")
	check_eq(made.reactions.answer("call.go.leader").zone, "toast", "and on again")
	var known: Reactions = ReactionRules.of_text("#reaction a.b zone=toast sound=x\n#reaction a.b.c sound=off")
	check(known.answer("a.b.c").zone == "toast" and known.answer("a.b.c").sound.is_empty(), "a longer id changes only what it names")
	check(known.answer("a.bc").zone == "none" and known.answer("a").zone == "none" and known.answer("").zone == "none",
		"a word that only begins alike, a shorter and an empty id have no answer")
	check(known.names("a.b.c") and not known.names("a.b.d"), "names() is exact")

func refusals() -> void:
	var made: CommandEngine = engine()
	for line: String in ["#reaction call.flee zone=nowhere", "#reaction call.flee level=11", "#reaction Call.flee zone=toast", "#reaction call.flee loud",
			"#reaction call..flee zone=toast"]:
		typed(made, line)
		check(made.core.actions.is_empty() and not notes.is_empty(), "refused: %s: %s" % [line, said()])
	typed(made, "#reaction own.kind zone=toast")
	check(made.core.actions.has("reaction own.kind"), "an id the client does not ship is allowed, MMapper has more")
	var native: RefCounted = LineFates.make_engine()
	check(native != null, "the line engine is built")
	if native == null:
		return
	for id: String in ["a.b", "a.b_c.9", "a", "", "A.b", "a.", ".a", "a..b", "9.a", "a.B", "a b.c", "a_1.b", "_a.b"]:
		check_eq(LineFates.is_kind_id(id), bool(native.call(&"is_kind_id", id)), "the same form as the library's: '%s'" % id)

func built_once() -> void:
	var made: CommandEngine = engine()
	made.reactions.answer("blow.hit")
	var builds: int = made.actions_builds
	var first: Reactions.Answer = made.reactions.answer("blow.hit.slash")
	for turn: int in range(50):
		made.reactions.answer("blow.hit.slash")
	check(made.actions_builds == builds and made.reactions.answer("blow.hit.slash") == first, "answers are built once per change of the rules")
	typed(made, "#reaction blow.hit.slash sound=off")
	check(made.reactions.sound_of("blow.hit.slash").is_empty() and made.actions_builds == builds + 1, "and again after one")

func pages() -> void:
	var made: CommandEngine = engine()
	typed(made, "#reaction")
	check(said().contains("call — ") and said().contains("flee") and said().contains("effect — "), "#reaction lists the shipped groups: " + said())
	typed(made, "#help reaction")
	check(said().contains("#reaction ID off") and said().contains("moment — "), "#help reaction shows them too")
	typed(made, "#reaction call.flee.leader zone=toast")
	typed(made, "#reaction call")
	check(said().contains("call.flee.leader zone=toast (core)") and said().contains("call.flee.member zone=line (system)"),
		"a group page says whose each line is: " + said())
	check(made.core.actions.size() == 1, "and writes nothing")
	typed(made, "#reaction")
	check(said().contains("1. call.flee.leader zone=toast") and not said().contains("2. "), "the numbered list holds the player's only: " + said())

func hud_with(made: CommandEngine) -> Hud:
	var hud := Hud.new()
	root.add_child(hud)
	hud.reactions = made.reactions
	return hud

func shown_places() -> void:
	var hud: Hud = hud_with(engine())
	var said_in_comms: Array[String] = []
	hud.reaction_places.comms = func(words: String) -> void: said_in_comms.append(words)
	for zone: String in Reactions.ZONES:
		hud.reaction_places.show(zone, "to " + zone)
	hud.reaction_places.show("toast", "  ")
	var toasts: Array[String] = []
	for line: Dictionary in hud.highlight_notice.lines:
		toasts.append(str(line["text"]))
	check(toasts == ["to toast", "to card"], "toast, and card for want of one, beside the frame: %s" % [toasts])
	check(hud.group_calls().banner.text == "to banner" and hud.group_calls().line.text == "to line", "banner and line")
	check(hud.notices.lines.size() == 1 and hud.messages.lines() == PackedStringArray(["to float"]) and said_in_comms == ["to comms"],
		"change, float and comms: %s %s" % [hud.messages.lines(), said_in_comms])
	hud.queue_free()

func told_by_id() -> void:
	var made: CommandEngine = engine()
	var hud: Hud = hud_with(made)
	var console := ConsolePanel.new()
	hud.attach(console, [])
	hud.reaction_places.console = console
	var before := ConsolePanel.new()
	root.add_child(before)
	for id: String in TOLD:
		var place: String = str(TOLD[id][0])
		var colour: String = str(TOLD[id][1])
		var words: String = "News of " + id if place.is_empty() else "\u001b[33mNews\u001b[0m of " + id
		if place.is_empty():
			before.write_notice(words, colour)
		else:
			before.write_to(place, words, colour)
		hud.reaction_places.tell(words, id)
		for tab: String in ["main", "info", "combat", "group", "comms", "log"]:
			check(console.lines_of(tab) == before.lines_of(tab), "%s is written in %s as it was: %s" % [id, tab, console.lines_of(tab)])
	check(hud.highlight_notice.lines.is_empty(), "and nowhere else")
	for id: String in TOLD:
		typed(made, "#reaction %s off" % id)
		hud.reaction_places.tell("Hidden " + id, id)
		for tab: String in ["main", "info", "combat", "group"]:
			check("\n".join(console.lines_of(tab)).contains("Hidden " + id) == (id == "link.lost" and tab in ["main", "info"]),
				"off hides all but the lost link: %s in %s" % [id, tab])
	typed(made, "#reaction link.lost zone=toast")
	hud.reaction_places.tell("Gone now", "link.lost")
	check(hud.highlight_notice.lines.size() == 1 and not "\n".join(console.lines_of("main")).contains("Gone now"), "a lost link may be moved")
	hud.queue_free()
	before.queue_free()

func calls() -> void:
	var made: CommandEngine = engine()
	var hud: Hud = hud_with(made)
	var group: GroupCalls = hud.group_calls()
	made.reactions.rang.connect(func(sound: String) -> void: rung.append(sound))
	var call_now: Dictionary = {"who": "Sam", "call": "flee", "word": "FLEE", "direction": "", "named": "", "leader": true}
	var id: String = GroupCalls.reaction_id(call_now)
	check_eq(id, "call.flee.leader", "a call has an id")
	group.show_call(call_now, made.reactions.answer(id))
	check(not group.banner_text().is_empty() and group.line_text().is_empty() and rung.is_empty(), "a leader's call is the banner")
	group.banner.text = ""
	typed(made, "#reaction call.flee zone=toast sound=ui.alert")
	group.show_call(call_now, made.reactions.answer(id))
	check(group.banner.text.is_empty() and hud.highlight_notice.lines.size() == 1 and rung == ["ui.alert"], "moved beside the frame with a sound")
	typed(made, "#reaction call.flee off")
	rung.clear()
	group.show_call(call_now, made.reactions.answer(id))
	check(group.banner.text.is_empty() and hud.highlight_notice.lines.size() == 1 and rung.is_empty(), "off shows and sounds nowhere")
	hud.queue_free()

func spoken(tag: String, text: String) -> Dictionary:
	return {"tag": tag, "category": "communication", "text": text, "children": [{"tag": "player", "text": "Kili"}]}

func speech() -> void:
	var made: CommandEngine = engine()
	var feed := CommsFeed.new(ReactionRules.shipped())
	root.add_child(feed)
	feed.reactions = made.reactions
	feed.on_speech(spoken("say", "Kili says 'one'"))
	typed(made, "#reaction comm.say off")
	feed.on_speech(spoken("say", "Kili says 'two'"))
	feed.on_speech(spoken("yell", "Kili yells 'three'"))
	check_eq(feed.messages_for("room").size(), 1, "speech switched off is not in Comms")
	check_eq(feed.messages_for("yell").size(), 1, "other speech is")
	typed(made, "#reaction comm.tell off")
	feed.on_speech(spoken("tell", "Kili tells you 'four'"))
	check(feed.messages_for("tell").is_empty() and feed.last_tell_speaker == "Kili", "the last teller is known even so")
	for tag: String in CommsFeed.TAG_TO_CHANNEL:
		check(CommsFeed.kind_of_element(spoken(tag, "Kili says 'x'")) in CommsFeed.KINDS, "a kind for " + tag)
	check_eq(CommsFeed.kind_of_element(spoken("tell", "Kili tells the group 'x'")), "comm.gtell", "a group tell by its words")
	feed.free()
	var hud: Hud = hud_with(made)
	hud.messages.speech(spoken("tell", "Kili tells you 'five'"))
	check(hud.messages.lines().is_empty(), "a tell switched off does not float either")
	typed(made, "#unreaction comm.tell")
	hud.messages.speech(spoken("tell", "Kili tells you 'six'"))
	check_eq(hud.messages.lines().size(), 1, "a shipped tell floats")
	typed(made, "#reaction comm.tell.floating off")
	hud.messages.speech(spoken("tell", "Kili tells you 'seven'"))
	check(hud.messages.lines().size() == 1 and made.reactions.answer("comm.tell").zone == "comms", "the floating one alone switched off")
	hud.queue_free()

func notices() -> void:
	var made: CommandEngine = engine()
	var affects := CharAffects.new()
	var shown := EffectNotices.new()
	root.add_child(shown)
	shown.reactions = made.reactions
	var elsewhere: Array[String] = []
	shown.bind(affects, HudIcons.new(), null, null, func(zone: String, _words: String, _colour: String) -> void: elsewhere.append(zone))
	rung.clear()
	made.reactions.rang.connect(func(sound: String) -> void: rung.append(sound))
	shown.tell("armour", MessagePlaces.LOST)
	shown.tell("bless", MessagePlaces.GOT)
	shown.tell("hunger", MessagePlaces.GOT)
	check(elsewhere == ["toast"] and shown.lines.size() == 1 and rung == ["spell.lost.armour"], "armour lost sounds beside the frame, bless is silent in the fading lines: %s %s" % [elsewhere, rung])
	shown.tell("death", MessagePlaces.GOT)
	check(rung == ["spell.lost.armour", "ui.alert"] and shown.lines.size() == 2, "a death sounds: %s" % [rung])
	typed(made, "#reaction effect.spell.lost off")
	typed(made, "#reaction moment.death off")
	shown.tell("armour", MessagePlaces.LOST)
	shown.tell("bless", MessagePlaces.LOST)
	shown.tell("death", MessagePlaces.GOT)
	check(elsewhere == ["toast"] and rung == ["spell.lost.armour", "ui.alert"] and shown.lines.size() == 2, "switched off neither shows nor sounds")
	typed(made, "#reaction effect.spell.got.bless zone=banner")
	shown.tell("bless", MessagePlaces.GOT)
	check(elsewhere == ["toast", "banner"], "one spell by its name: %s" % [elsewhere])
	shown.free()

func table() -> void:
	var made: CommandEngine = engine()
	var rules := LogRulesTable.new()
	rules.engine = made
	root.add_child(rules)
	rules.refresh()
	check(rules.rows().is_empty(), "All shows the player's own rules")
	rules.show_filter("reaction")
	check(rules.rows().size() == made.reactions.shipped_ids().size() and rules.rows().all(Reactions.is_system), "Reactions shows the shipped ones as system")
	rules.edit_reaction(row_of(rules, "moment.death.got"))
	check(rules.editor.visible and rules.editor_field.text == "zone=change sound=ui.alert", "Edit opens its fields: " + rules.editor_field.text)
	rules.editor_field.text = "zone=nowhere"
	rules.save_reaction()
	check(rules.editor_said.visible and made.core.actions.is_empty(), "a wrong place is said and not saved")
	rules.editor_field.text = "zone=toast sound=ui.alert"
	rules.save_reaction()
	check(not rules.editor.visible and made.core.actions.has("reaction moment.death.got"), "Save writes a line of the player's")
	var row: Dictionary = made.core.actions.get("reaction moment.death.got", {})
	check(row.get("zone") == "toast" and not row.has("sound"), "with only what changed: %s" % [row])
	check_eq(row_of(rules, "moment.death.got")["layer"], "core", "the row is the player's now")
	rules.edit_reaction(row_of(rules, "moment.death.got"))
	rules.editor_field.text = "zone=change sound=ui.alert"
	rules.save_reaction()
	check(made.core.actions.is_empty() and made.reactions.answer("moment.death.got").zone == "change", "set back as shipped, the line is gone: %s" % [made.core.actions])
	check(made.set_key_on("reaction map.zone.found", false) and made.reactions.answer("map.zone.found").off, "its On box switches a shipped one off")
	check(made.set_key_on("reaction map.zone.found", true) and made.reactions.answer("map.zone.found").zone == "card", "and on")
	set_back_over_core(made, rules)
	edited_off(made, rules)
	rules.free()

func set_back_over_core(made: CommandEngine, rules: LogRulesTable) -> void:
	typed(made, "#reaction moment.death.got zone=toast")
	made.character = InputProfile.new("Bn")
	typed(made, "#reaction -char moment.death.got zone=banner")
	save_as(rules, "moment.death.got", "zone=change sound=ui.alert")
	check_eq(made.reactions.answer("moment.death.got").zone, "change", "the shipped place is written where core names another")
	var row: Dictionary = made.character.actions.get("reaction moment.death.got", {})
	check(row.get("zone") == "change" and not row.has("sound"), "and only that: %s" % [row])
	save_as(rules, "moment.death.got", "zone=toast sound=ui.alert")
	check(made.character.actions.is_empty() and made.reactions.answer("moment.death.got").zone == "toast", "set to core's, the character's line is gone")
	typed(made, "#reaction moment.death.got off")
	typed(made, "#reaction -char moment.death.got zone=banner")
	save_as(rules, "moment.death.got", "zone=change sound=ui.alert")
	check(made.reactions.answer("moment.death.got").zone == "change", "and it is on again over a core line that switches it off")
	typed(made, "#unreaction -char moment.death.got")
	typed(made, "#unreaction moment.death.got")
	typed(made, "#reaction call.flee zone=toast")
	save_as(rules, "call.flee.leader", "zone=banner")
	check_eq(made.reactions.answer("call.flee.leader").zone, "banner", "over a line for a shorter id in the same file too")

func edited_off(made: CommandEngine, rules: LogRulesTable) -> void:
	typed(made, "#reaction >-quiet call.assist zone=toast")
	rules.refresh()
	for fields: String in ["zone=banner", "zone=toast"]:
		var at: int = rules.rows().find_custom(func(row: Dictionary) -> bool: return str(row["label"]) == "quiet")
		check(at >= 0, "a reaction that is off is listed")
		if at < 0:
			return
		rules.edit_reaction(rules.rows()[at])
		rules.editor_field.text = fields
		rules.save_reaction()
		var kept: Dictionary = made.core.actions.get(">quiet", {})
		check(kept.get("on") == false and "zone=" + str(kept.get("zone")) == fields, "an edit of a reaction that is off leaves it off: %s" % [kept])
	typed(made, "#reaction >- moment.death.got zone=toast")
	save_as(rules, "moment.death.got", "zone=banner")
	var plain: Dictionary = made.core.actions.get("reaction moment.death.got", {})
	check(plain.get("on") == false and plain.get("zone") == "banner", "one without a label too: %s" % [plain])

func save_as(rules: LogRulesTable, id: String, fields: String) -> void:
	rules.edit_reaction(row_of(rules, id))
	rules.editor_field.text = fields
	rules.save_reaction()

func row_of(rules: LogRulesTable, id: String) -> Dictionary:
	for row: Dictionary in rules.rows():
		if row["pattern"] == id:
			return row
	check(false, "a row for " + id)
	return {"layer": ""}
